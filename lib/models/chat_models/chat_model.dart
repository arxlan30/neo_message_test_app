import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String chatId;
  final List<ChatParticipant> participants;
  final List<String> participantIds;
  final String lastMessage;
  final Timestamp lastMessageTimestamp;
  final Map<String, int> unreadCount;

  ChatModel({
    required this.chatId,
    required this.participants,
    required this.participantIds,
    required this.lastMessage,
    required this.lastMessageTimestamp,
    required this.unreadCount,
  });

  factory ChatModel.fromMap(Map<String, dynamic> data) {
    return ChatModel(
      chatId: data['chatId'] ?? '',
      participants: (data['participants'] as List)
          .map((e) => ChatParticipant.fromMap(e as Map<String, dynamic>))
          .toList(),
      participantIds: List<String>.from(data['participantIds'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTimestamp:
      Timestamp.fromDate(DateTime.parse(data['lastMessageTimestamp'])),
      unreadCount: Map<String, int>.from(data['unreadCount'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "chatId": chatId,
      'participants': participants.map((e) => e.toJson()).toList(),
      'participantIds': participantIds,
      'lastMessage': lastMessage,
      'lastMessageTimestamp': lastMessageTimestamp.toDate().toIso8601String(),
      'unreadCount': unreadCount,
    };
  }
}

class ChatParticipant {
  final String id;
  final String name;
  final String image;

  ChatParticipant({
    required this.id,
    required this.name,
    required this.image,
  });

  factory ChatParticipant.fromMap(Map<String, dynamic> data) {
    return ChatParticipant(
      id: data['id'] ?? '',
      name: data['name'] ?? '',
      image: data['image'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
    };
  }
}
