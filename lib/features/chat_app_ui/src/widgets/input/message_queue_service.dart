import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:neo_messaging_app/models/chat_models/chat_model.dart';
import 'package:neo_messaging_app/models/chat_models/chat_user.dart';
import 'package:neo_messaging_app/models/chat_models/message_model.dart';
import 'package:neo_messaging_app/services/api_service.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

/// Service to handle offline message queuing for USB tethering communication
class MessageQueueService {
  static final MessageQueueService _instance = MessageQueueService._internal();

  factory MessageQueueService() => _instance;

  MessageQueueService._internal();

  final List<PendingMessage> _messageQueue = [];
  Timer? _connectionCheckTimer;
  bool _isProcessing = false;
  bool _isServerReachable = false;

  // Callbacks for UI updates
  Function(int)? onQueueCountChanged;
  Function(bool)? onConnectionStatusChanged;

  /// Initialize the service and start monitoring server connection
  Future<void> initialize() async {
    await _loadQueueFromStorage();
    _startServerMonitoring();
  }

  /// Start monitoring server connection via USB tethering
  void _startServerMonitoring() {
    // Check server every 2 seconds
    _connectionCheckTimer = Timer.periodic(Duration(seconds: 2), (_) async {
      await _checkServerConnection();
    });

    // Initial check
    _checkServerConnection();
  }

  /// Check if server is reachable
  Future<void> _checkServerConnection() async {
    if (_isProcessing) return;

    try {
      final serverUrl = '${StateService.windowsIpAddress?.trim()}:8080';

      final response = await ApiService.isConnectionAvailable(
        serverUrl,
      );
      final wasReachable = _isServerReachable;
      _isServerReachable = response;

      // If connection just came back, process queue
      if (_isServerReachable && !wasReachable) {
        print('✅ Server connection restored!');
        onConnectionStatusChanged?.call(true);
        await processQueue();
      } else if (!_isServerReachable && wasReachable) {
        print('❌ Server connection lost');
        onConnectionStatusChanged?.call(false);
      }
    } catch (e) {
      if (_isServerReachable) {
        print('❌ Server connection lost: $e');
        onConnectionStatusChanged?.call(false);
      }
      _isServerReachable = false;
    }
  }

  /// Check if server is currently reachable
  bool get isServerReachable => _isServerReachable;

  /// Add message to queue (for offline sending)
  Future<String> queueMessage({
    required types.Message message,
    required String chatId,
    required ChatParticipant receiver,
    required String filePath,
  }) async {
    final queueId =
        'queue_${DateTime.now().millisecondsSinceEpoch}_${message.id}';

    final pendingMessage = PendingMessage(
      queueId: queueId,
      message: message,
      chatId: chatId,
      receiver: receiver,
      filePath: filePath,
      timestamp: DateTime.now(),
      retryCount: 0,
    );

    _messageQueue.add(pendingMessage);
    await _saveQueueToStorage();

    print(
        '📥 Message queued (ID: $queueId). Total in queue: ${_messageQueue.length}');
    onQueueCountChanged?.call(_messageQueue.length);

    // Try to send immediately if server is reachable
    if (_isServerReachable) {
      await processQueue();
    }

    return queueId;
  }

  /// Process all queued messages
  Future<void> processQueue() async {
    if (_isProcessing || _messageQueue.isEmpty || !_isServerReachable) {
      return;
    }

    _isProcessing = true;
    print('🔄 Processing ${_messageQueue.length} queued messages...');

    final messagesToRemove = <PendingMessage>[];

    for (final pendingMessage in List.from(_messageQueue)) {
      try {
        // Try to send the message
        final success = await _sendPendingMessage(pendingMessage);

        if (success) {
          messagesToRemove.add(pendingMessage);
          print('✅ Message sent: ${pendingMessage.queueId}');
        } else {
          // Increment retry count
          pendingMessage.retryCount++;

          // Remove if max retries reached (10 attempts)
          if (pendingMessage.retryCount > 10) {
            messagesToRemove.add(pendingMessage);
            print(
                '❌ Message failed after 10 retries: ${pendingMessage.queueId}');
          }
        }
      } catch (e) {
        print('❌ Error sending message: $e');
        pendingMessage.retryCount++;
      }

      // Small delay between sends
      await Future.delayed(Duration(milliseconds: 500));
    }

    // Remove successfully sent messages
    for (final msg in messagesToRemove) {
      _messageQueue.remove(msg);
    }

    await _saveQueueToStorage();
    onQueueCountChanged?.call(_messageQueue.length);

    _isProcessing = false;
    print('✅ Queue processing complete. Remaining: ${_messageQueue.length}');
  }

  /// Send a pending message to the server
  Future<bool> _sendPendingMessage(PendingMessage pendingMessage) async {
    try {
      // Check if file still exists
      if (!await File(pendingMessage.filePath).exists()) {
        print('⚠️ File not found: ${pendingMessage.filePath}');
        return false;
      }

      final messageModel = MessageModel(
        messageId: '',
        senderId: StateService.currentUser!.userId!,
        receiverId: pendingMessage.receiver.id,
        message: pendingMessage.message,
        timestamp: Timestamp.now(),
        type: pendingMessage.message.type.toString(),
        status: "delivered",
      );

      // Dynamically import and use your API service
      // You'll need to adjust this import based on your project structure
      final response = await _sendFileToServer(
        pendingMessage.chatId,
        pendingMessage.receiver,
        messageModel,
        pendingMessage.filePath,
      );

      return response;
    } catch (e) {
      print('❌ Error in _sendPendingMessage: $e');
      return false;
    }
  }

  /// Send file to server using your API
  Future<bool> _sendFileToServer(
    String chatId,
    ChatParticipant receiver,
    MessageModel messageModel,
    String filePath,
  ) async {
    try {
      print("messageModel.type");
      print(messageModel.type);

      await StateService.context.read(ProviderService.chatProvider).sendMessage(
          receiver: receiver, message: messageModel, chatId: chatId);
      return true;
    } catch (e) {
      print('❌ Upload error: $e');
      return false;
    }
  }

  /// Save queue to local storage
  Future<void> _saveQueueToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueData = _messageQueue.map((msg) => msg.toJson()).toList();
      await prefs.setString('message_queue', jsonEncode(queueData));
    } catch (e) {
      print('Error saving queue to storage: $e');
    }
  }

  /// Load queue from local storage
  Future<void> _loadQueueFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueString = prefs.getString('message_queue');

      if (queueString != null) {
        final List<dynamic> queueData = jsonDecode(queueString);
        _messageQueue.clear();

        for (var data in queueData) {
          try {
            final pendingMessage = PendingMessage.fromJson(data);

            // Check if file still exists
            if (await File(pendingMessage.filePath).exists()) {
              _messageQueue.add(pendingMessage);
              print('📂 Loaded queued message: ${pendingMessage.queueId}');
            } else {
              print(
                  '⚠️ File not found for queued message: ${pendingMessage.queueId}');
            }
          } catch (e) {
            print('Error parsing queued message: $e');
          }
        }

        print('📋 Loaded ${_messageQueue.length} messages from storage');
        onQueueCountChanged?.call(_messageQueue.length);
      }
    } catch (e) {
      print('Error loading queue from storage: $e');
    }
  }

  /// Get number of pending messages
  int get pendingCount => _messageQueue.length;

  /// Get all pending messages for a specific chat
  List<PendingMessage> getPendingMessagesForChat(String chatId) {
    return _messageQueue.where((msg) => msg.chatId == chatId).toList();
  }

  /// Manually retry sending queued messages
  Future<void> retryQueue() async {
    await _checkServerConnection();
    if (_isServerReachable) {
      await processQueue();
    }
  }

  /// Remove a specific message from queue
  Future<void> removeFromQueue(String queueId) async {
    _messageQueue.removeWhere((msg) => msg.queueId == queueId);
    await _saveQueueToStorage();
    onQueueCountChanged?.call(_messageQueue.length);
  }

  /// Clear all pending messages
  Future<void> clearQueue() async {
    _messageQueue.clear();
    await _saveQueueToStorage();
    onQueueCountChanged?.call(0);
  }

  /// Dispose the service
  void dispose() {
    _connectionCheckTimer?.cancel();
  }
}

/// Model for pending messages
class PendingMessage {
  final String queueId;
  final types.Message message;
  final String chatId;
  final ChatParticipant receiver;
  final String filePath;
  final DateTime timestamp;
  int retryCount;

  PendingMessage({
    required this.queueId,
    required this.message,
    required this.chatId,
    required this.receiver,
    required this.filePath,
    required this.timestamp,
    this.retryCount = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'queueId': queueId,
      'messageId': message.id,
      'messageType': message.type.toString(),
      'chatId': chatId,
      'receiverId': receiver.id,
      'receiverName': receiver.name,
      'receiverImage': receiver.image,
      'filePath': filePath,
      'timestamp': timestamp.toIso8601String(),
      'retryCount': retryCount,
      'messageJson': message.toJson(),
    };
  }

  factory PendingMessage.fromJson(Map<String, dynamic> json) {
    return PendingMessage(
      queueId: json['queueId'],
      message: types.Message.fromJson(json['messageJson']),
      chatId: json['chatId'],
      receiver: ChatParticipant(
        id: json['receiverId'],
        name: json['receiverName'],
        image: json['receiverImage'],
      ),
      filePath: json['filePath'],
      timestamp: DateTime.parse(json['timestamp']),
      retryCount: json['retryCount'] ?? 0,
    );
  }
}
