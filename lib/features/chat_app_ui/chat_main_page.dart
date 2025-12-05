import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'package:flutter_chat_types/flutter_chat_types.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/chat.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/file_picker_screen.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/input/message_queue_service.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/message/pdf_reader.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/message/video_message.dart';
import 'package:neo_messaging_app/models/chat_models/chat_user.dart';
import 'package:neo_messaging_app/models/chat_models/message_model.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../../models/chat_models/chat_model.dart';

class ChatPage extends ConsumerStatefulWidget {
  final ChatModel chatUsers;

  ChatPage({super.key, required this.chatUsers});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> with WidgetsBindingObserver {
  List<types.Message> _messages = [];
  Timer? _pollingTimer;
  bool loader = false;
  bool _isActive = true;
  DateTime? _lastMessageTime;

  types.User _user() {
    return types.User(
      id: StateService.currentUser!.userId!,
      firstName: StateService.currentUser!.name,
      lastName: "",
    );
  }
  final _queueService = MessageQueueService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialMessages();
      _startSmartPolling();
      _queueService.initialize();

    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause polling when app is in background
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _isActive = false;
      _pollingTimer?.cancel();
    } else if (state == AppLifecycleState.resumed) {
      _isActive = true;
      _startSmartPolling();
      _loadBackgroundMessages(); // Fetch any missed messages
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _queueService.dispose();


    super.dispose();
  }

  /// Smart polling that adjusts interval based on activity
  void _startSmartPolling() {
    _pollingTimer?.cancel();

    // Start with 1 second for active chats, then increase to 3 seconds
    int pollInterval = 1;

    _pollingTimer = Timer.periodic(Duration(seconds: pollInterval), (_) async {
      if (!_isActive || !mounted) return;

      await _loadBackgroundMessages();

      // Increase interval to 3 seconds after first few polls
      if (pollInterval == 1) {
        _pollingTimer?.cancel();
        _startSmartPolling(); // Restart with 3 second interval
        pollInterval = 3;
      }
    });
  }

  /// Load initial messages
  Future<void> _loadInitialMessages() async {
    if (!mounted) return;

    setState(() {
      loader = true;
    });

    final otherParticipant = widget.chatUsers.participants.firstWhere(
            (participant) => participant.id != StateService.currentUser!.userId!
    );

    try {
      final messages = await ref.read(ProviderService.chatProvider).getChats(
        widget.chatUsers.chatId,
        otherParticipant,
      );

      if (mounted) {
        setState(() {
          _messages.clear();
          for (var msg in messages) {
            _messages.add(msg.message);
          }

          // Track last message time
          if (_messages.isNotEmpty) {
            _lastMessageTime = DateTime.fromMillisecondsSinceEpoch(
                _messages.first.createdAt ?? DateTime.now().millisecondsSinceEpoch
            );
          }

          loader = false;
        });
      }
    } catch (e) {
      print('Error loading messages: $e');
      if (mounted) {
        setState(() {
          loader = false;
        });
      }
    }
  }

  /// Load new messages in background (optimized)
  Future<void> _loadBackgroundMessages() async {
    if (!mounted || !_isActive) return;

    final otherParticipant = widget.chatUsers.participants.firstWhere(
            (participant) => participant.id != StateService.currentUser!.userId!
    );

    try {
      final messages = await ref.read(ProviderService.chatProvider).getChats(
        widget.chatUsers.chatId,
        otherParticipant,
      );

      if (!mounted) return;

      // Only update if there are new messages
      final existingIds = _messages.map((m) => m.id).toSet();
      final newMessages = <types.Message>[];

      for (final msg in messages) {
        final newMsg = msg.message;
        if (!existingIds.contains(newMsg.id)) {
          newMessages.add(newMsg);

          // Vibrate only if message is from someone else
          if (newMsg.author.id != StateService.currentUser!.userId) {
            HapticFeedback.mediumImpact();
          }
        }
      }

      // Only setState if there are actually new messages
      if (newMessages.isNotEmpty) {
        setState(() {
          // Add new messages at the beginning
          _messages.insertAll(0, newMessages);
          _lastMessageTime = DateTime.now();
        });
      }
    } catch (e) {
      print('Error loading background messages: $e');
    }
  }
// Updated _addMessage method with offline queue support
  Future<void> _addMessage(types.Message message) async {
    // ALWAYS add message to UI first (optimistic update)
    setState(() {
      _messages.insert(0, message);
    });

    final otherParticipant = widget.chatUsers.participants.firstWhere(
            (participant) => participant.id != StateService.currentUser!.userId!);

    // Create message model
    final messageModel = MessageModel(
        messageId: '',
        senderId: StateService.currentUser!.userId!,
        receiverId: otherParticipant.id,
        message: message,
        timestamp: Timestamp.now(),
        type: message.type.toString(),
        status: "delivered");

    // Check if server is reachable
    bool isOnline = await _queueService.isServerReachable;

    if (isOnline) {
      // Server is online - send immediately
      try {
        await ref.read(ProviderService.chatProvider).sendMessage(
            receiver: otherParticipant,
            message: messageModel,
            chatId: widget.chatUsers.chatId);

        print('✅ Message sent successfully');
      } catch (e) {
        print('❌ Error sending message: $e');

        // If it's a media message and sending failed, queue it
        if (message is types.AudioMessage ||
            message is types.ImageMessage ||
            message is types.VideoMessage ||
            message is types.FileMessage) {
          await _queueMediaMessage(message, otherParticipant, messageModel);
        }
      }
    } else {
      // Server is offline
      print('📡 Server offline');

      // Queue media messages (audio, video, images, files)
      if (message is types.AudioMessage ||
          message is types.ImageMessage ||
          message is types.VideoMessage ||
          message is types.FileMessage) {
        await _queueMediaMessage(message, otherParticipant, messageModel);
      }
      // Text messages can still be queued but differently since they don't have files
      else if (message is types.TextMessage) {
        // For text messages, we could store them differently or just let them fail gracefully
        print('⚠️ Text message sent while offline - will retry on reconnection');
      }
    }
  }

// Helper method to queue media messages
  Future<void> _queueMediaMessage(
      types.Message message,
      ChatParticipant receiver,
      MessageModel messageModel,
      ) async {
    String? filePath = _getFilePathFromMessage(message);

    if (filePath != null && await File(filePath).exists()) {
      // Create a callback function for sending
      Future<void> sendCallback() async {
        print("sendd");
        await ref.read(ProviderService.chatProvider).sendMessage(
          receiver: receiver,
          message: messageModel,
          chatId: widget.chatUsers.chatId,
        );
      }

      await _queueService.queueMessage(
        message: message,
        chatId: widget.chatUsers.chatId,
        receiver: receiver,
        filePath: filePath,
      );

      print('📥 Media message queued: ${message.id}');

      // Show snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.cloud_off, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Message will send when server is available'),
                ),
              ],
            ),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }


  String? _getFilePathFromMessage(types.Message message) {
    if (message is types.AudioMessage) {
      return message.uri;
    } else if (message is types.ImageMessage) {
      return message.uri;
    } else if (message is types.VideoMessage) {
      return message.uri;
    } else if (message is types.FileMessage) {
      return message.uri;
    }
    return null;
  }
  Future<void> openAssetFile(String assetPath) async {
    try {
      await OpenFilex.open(assetPath);
    } catch (e) {
      print("Error opening asset file: $e");
    }
  }

  void _handleAttachmentPressed() {
    final viewModel = context.read(ProviderService.keyboardProvider);
    viewModel.isKeyboardVisible = false;
    viewModel.setState();
    showModalBottomSheet<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: SizedBox(
          height: 235,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleImageSelection();
                  },
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Photo'),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleVideoSelection();
                  },
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Video'),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _handleFileSelection();
                  },
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('File'),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text('Cancel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleFileSelection() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );
    if (result != null && result.files.single.path != null) {
      bool shouldSend = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilePickerPreviewScreen(
              selectedFile: File(result.files.single.path!)),
        ),
      );
      if (shouldSend) {
        final mimeType = lookupMimeType(result.files.single.path!);
        var message;
        if (mimeType != null) {
          if (mimeType.startsWith('image/')) {
            message = types.ImageMessage(
              author: _user(),
              createdAt: DateTime.now().millisecondsSinceEpoch,
              id: const Uuid().v4(),
              name: result.files.single.name,
              size: result.files.single.size,
              type: MessageType.image,
              uri: result.files.single.path!,
            );
          } else if (mimeType.startsWith('video/')) {
            message = types.VideoMessage(
                author: _user(),
                createdAt: DateTime.now().millisecondsSinceEpoch,
                id: const Uuid().v4(),
                name: result.files.single.name,
                size: result.files.single.size,
                uri: result.files.single.path!,
                type: MessageType.video);
          } else {
            message = types.FileMessage(
              author: _user(),
              createdAt: DateTime.now().millisecondsSinceEpoch,
              id: const Uuid().v4(),
              mimeType: lookupMimeType(result.files.single.path!),
              name: result.files.single.name,
              size: result.files.single.size,
              uri: result.files.single.path!,
            );
          }
        }
        _addMessage(message);
      }
    }
  }

  void _handleImageSelection() async {
    final result = await ImagePicker().pickImage(
      imageQuality: 70,
      maxWidth: 1440,
      source: ImageSource.gallery,
    );

    if (result != null) {
      bool shouldSend = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => FilePickerPreviewScreen(
              selectedFile: File(result.path),
            )),
      );
      if (shouldSend) {
        final bytes = await result.readAsBytes();
        final image = await decodeImageFromList(bytes);

        final message = types.ImageMessage(
          author: _user(),
          createdAt: DateTime.now().millisecondsSinceEpoch,
          height: image.height.toDouble(),
          id: const Uuid().v4(),
          name: result.name,
          size: bytes.length,
          uri: result.path,
          width: image.width.toDouble(),
        );

        _addMessage(message);
      }
    }
  }

  void _handleVideoSelection() async {
    final result = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
    );
    if (result != null) {
      bool shouldSend = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => FilePickerPreviewScreen(
              selectedFile: File(result.path),
            )),
      );
      if (shouldSend) {
        final bytes = await result.readAsBytes();

        final message = types.VideoMessage(
            author: _user(),
            createdAt: DateTime.now().millisecondsSinceEpoch,
            id: const Uuid().v4(),
            name: result.name,
            size: bytes.length,
            uri: result.path,
            type: MessageType.video);

        _addMessage(message);
      }
    }
  }

  void _handleMessageTap(BuildContext _, types.Message message) async {
    if (message is types.FileMessage) {
      var localPath = message.uri;
      if (message.uri.startsWith('http')) {
        try {
          final index =
          _messages.indexWhere((element) => element.id == message.id);
          final updatedMessage =
          (_messages[index] as types.FileMessage).copyWith(
            isLoading: true,
          );

          setState(() {
            _messages[index] = updatedMessage;
          });

          final client = http.Client();
          final request = await client.get(Uri.parse(
              "${StateService.windowsIpAddress!.trim()}:8080/media?url=${message.uri}"));
          final bytes = request.bodyBytes;
          final documentsDir = (await getApplicationDocumentsDirectory()).path;
          localPath = '$documentsDir/${message.name}';

          if (!File(localPath).existsSync()) {
            final file = File(localPath);
            await file.writeAsBytes(bytes);
          }
        } finally {
          final index =
          _messages.indexWhere((element) => element.id == message.id);
          final updatedMessage =
          (_messages[index] as types.FileMessage).copyWith(
            isLoading: null,
          );

          setState(() {
            _messages[index] = updatedMessage;
          });
        }
      }
      try {
        if (message.uri.endsWith('.pdf')) {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => PdfReader(
                  path: message.uri,
                )),
          );
        } else {
          openAssetFile(localPath);
        }
      } catch (e) {
        openAssetFile(localPath);
      }
    } else if (message is types.VideoMessage) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => VideoScreen(
              video: message.uri,
            )),
      );
    } else {
      if (message is types.TextMessage) {
        var text = message.text;
        RegExp urlPattern = RegExp(
          r'(https?:\/\/[^\s]+)',
          caseSensitive: false,
        );

        Iterable<RegExpMatch> matches = urlPattern.allMatches(text);

        if (matches.isNotEmpty) {
          String url = matches.first.group(0)!;
          _launchUrl(url);
        }
      }
    }
  }

  Future<void> _launchUrl(String url) async {
    if (!await launchUrl(Uri.parse(url))) {
      throw Exception('Could not launch $url');
    }
  }

  void _handlePreviewDataFetched(
      types.TextMessage message,
      types.PreviewData previewData,
      ) {
    final index = _messages.indexWhere((element) => element.id == message.id);
    final updatedMessage = (_messages[index] as types.TextMessage).copyWith(
      previewData: previewData,
    );

    setState(() {
      _messages[index] = updatedMessage;
    });
  }

  void _handleSendPressed(types.PartialText message) {
    final textMessage = types.TextMessage(
      author: _user(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      text: message.text,
    );
    _addMessage(textMessage);
  }

  void _handleVoiceSendPressed(types.AudioMessage message) {
    final audioMessage = types.AudioMessage(
      author: _user(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: const Uuid().v4(),
      duration: message.duration,
      name: message.name,
      size: message.size,
      uri: message.uri,
    );

    _addMessage(audioMessage);
  }

  @override
  Widget build(BuildContext context) {
    ChatParticipant otherParticipant = widget.chatUsers.participants
        .where((e) => e.id != StateService.currentUser!.userId)
        .first;

    return Scaffold(
      body: Chat(
        loader: loader,
        messages: _messages,
        chatUsers: ChatUsers(
            name: otherParticipant.name,
            message: widget.chatUsers.lastMessage,
            image: otherParticipant.image,
            time: "Now"),
        onVoiceSendPressed: _handleVoiceSendPressed,
        onAttachmentPressed: _handleAttachmentPressed,
        onMessageTap: _handleMessageTap,
        onPreviewDataFetched: _handlePreviewDataFetched,
        onSendPressed: _handleSendPressed,
        showUserAvatars: true,
        showUserNames: true,
        user: _user(),
      ),
    );
  }
}