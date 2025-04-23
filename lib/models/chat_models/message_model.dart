import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;

class MessageModel {
  final String messageId;
  final String senderId;
  final String receiverId;
  final types.Message message;
  final Timestamp timestamp;
  final String type; // "text", "image", "video"
  final String status; // "sent", "delivered", "read"

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.receiverId,
    required this.message,
    required this.timestamp,
    required this.type,
    required this.status,
  });

  // Convert Firestore document to MessageModel
  factory MessageModel.fromMap(Map<String, dynamic> data) {
    return MessageModel(
      messageId: data['messageId'] ?? "",
      senderId: data['senderId'],
      receiverId: data['receiverId'],
      message: types.Message.fromJson(data['message']),
      timestamp: Timestamp.fromDate(DateTime.parse(data['timestamp'])),
      type: data['type'] ?? 'text',
      status: data['status'] ?? 'sent',
    );
  }

  // Convert MessageModel to Firestore map
  Map<String, dynamic> toJson() {
    return {
      'senderId': senderId,
      'messageId': messageId,
      'receiverId': receiverId,
      'message': message.toJson(),
      'timestamp':  timestamp.toDate().toIso8601String(),
      'type': type,
      'status': status,
    };
  }

  // CopyWith method
  MessageModel copyWith({
    String? messageId,
    String? senderId,
    String? receiverId,
    types.Message? message,
    Timestamp? timestamp,
    String? type,
    String? status,
  }) {
    return MessageModel(
      messageId: messageId ?? this.messageId,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      status: status ?? this.status,
    );
  }
}
