import 'dart:io';
import 'dart:convert';
import 'package:neo_messaging_app/models/chat_models/chat_model.dart';
import 'package:path_provider/path_provider.dart';

import '../models/chat_models/message_model.dart';

class ChatStorage {
  ChatStorage._();

  static List<ChatModel> conversations = [];

  static Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  // Get file
  static Future<File> get localFile async {
    final path = await _localPath;
    return File('$path/chat_data.json');
  }

  // Read data
  static Future<List<ChatModel>> readChatConversations() async {
    try {
      final file = await localFile;

      if (await file.exists()) {
        String contents = await file.readAsString();
        if (contents.isEmpty) return [];
        List<dynamic> jsonData = json.decode(contents);

        return jsonData.map((userMap) => ChatModel.fromMap(userMap)).toList();
      } else {
        return [];
      }
    } catch (e) {
      print("Error reading file: $e");
      return [];
    }
  }

  static Future<List<MessageModel>> readChatMessages(String chatID) async {
    try {
      final path = await _localPath;
      final file = File('$path/$chatID.json');
      if (await file.exists()) {
        String contents = await file.readAsString();
        if (contents.isEmpty) return [];
        List<dynamic> jsonData = json.decode(contents);

        return jsonData
            .map((userMap) => MessageModel.fromMap(userMap))
            .toList();
      } else {
        return [];
      }
    } catch (e) {
      print("Error reading file: $e");
      return [];
    }
  }

  // Write data (overwrites file)
  static Future<void> writeChatConversations(List<ChatModel> chats) async {
    final file = await localFile;
    String jsonString =
        json.encode(chats.map((chat) => chat.toJson()).toList());
    await file.writeAsString(jsonString);
  }

  static Future<void> writeChatMessages(List<MessageModel> messages) async {
    final file = await localFile;
    String jsonString =
        json.encode(messages.map((chat) => chat.toJson()).toList());
    await file.writeAsString(jsonString);
  }

  // Add new message
  static Future<void> addChatConversations(ChatModel newChat) async {
    List<ChatModel> chats = await readChatConversations();
    chats.add(newChat);
    await writeChatConversations(chats);
  }

  // Delete message by ID (or index)
  static Future<void> deleteChat(int index) async {
    List<ChatModel> chats = await readChatConversations();
    if (index >= 0 && index < chats.length) {
      chats.removeAt(index);
      await writeChatConversations(chats);
    }
  }

  static Future<void> deleteAllChatConversations() async {
    final file = await localFile;
    await file.writeAsString(json.encode([])); // Write an empty JSON array
  }

  static Future<void> deleteMessages(int index, String chatId) async {
    List<MessageModel> chats = await readChatMessages(chatId);
    if (index >= 0 && index < chats.length) {
      chats.removeAt(index);
      await writeChatMessages(chats);
    }
  }
}
