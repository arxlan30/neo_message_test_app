import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;

import '../models/chat_models/chat_model.dart';
import '../models/chat_models/message_model.dart';
import '../models/request_model.dart';
import '../services/api_service.dart';
import '../services/local_storage.dart';
import '../services/state_service.dart';
import '../widgets/snack_bar.dart';

class ChatViewModel extends BaseViewModel {
  Future<List<MessageModel>> getChats(
      String chatID, ChatParticipant receiver) async {
    try {
      final response = await ApiService.getOrSendChatData(
        ipAddress: '${StateService.windowsIpAddress!.trim()}:8080',
        body: RequestModel(
            requestType: RequestType.get,
            receiver: receiver,
            sender: ChatParticipant(
                id: StateService.currentUser!.userId!,
                name: StateService.currentUser!.name!,
                image: StateService.currentUser!.image!),
            dataType: DataType.chat,
            chatId: chatID),
      );

      if (response.body != "false" && response.body.toString() != "null") {
        final List<dynamic> chatList = jsonDecode(response.body);
        final chat =
            chatList.map((userMap) => MessageModel.fromMap(userMap)).toList();


        List<ChatModel> conversations = await ChatStorage.readChatConversations();
        // conversations.where((e)=>e.chatId == chatID).first.;
        return chat;
      } else {
        return [];
      }
    } catch (e) {
      log(e.toString());
      // snackBar("Error occurred try again & check your connection", "Error",
      //     ContentType.failure);
      return []; // Return empty list on error
    }
  }

  Future<void> sendMessage(
      {required ChatParticipant receiver,
      required MessageModel message,
      required String chatId}) async {
    // try {
    if (message.message.type == types.MessageType.text) {
      await ApiService.getOrSendChatData(
        ipAddress: '${StateService.windowsIpAddress!.trim()}:8080',
        body: RequestModel(
          requestType: RequestType.post,
          sender: ChatParticipant(
              id: StateService.currentUser!.userId!,
              name: StateService.currentUser!.name!,
              image: StateService.currentUser!.image!),
          receiver: receiver,
          chatId: chatId,
          message: message,
          dataType: DataType.chat,
        ),
      );
    } else {
      print("loooooog");
      await ApiService.sendFileAndData(
        ipAddress: '${StateService.windowsIpAddress!.trim()}:8080',
        body: RequestModel(
          requestType: RequestType.post,
          sender: ChatParticipant(
              id: StateService.currentUser!.userId!,
              name: StateService.currentUser!.name!,
              image: StateService.currentUser!.image!),
          receiver: receiver,
          chatId: chatId,
          message: message,
          dataType: DataType.chat,
        ),
        file: File(getUriFromMessage(message.message)!),
      );
    }
    // } catch (e) {
    //   log(e.toString());
    //   snackBar("Error occurred try again & check your connection", "Error",
    //       ContentType.failure);
    // }
  }

  String? getUriFromMessage(types.Message message) {
    if (message is types.ImageMessage) {
      return message.uri;
    } else if (message is types.VideoMessage) {
      return message.uri;
    } else if (message is types.AudioMessage) {
      return message.uri;
    } else if (message is types.FileMessage) {
      return message.uri;
    }
    return null; // Not a media message
  }

  String formatChatDate(Timestamp timestamp) {
    final messageDate = timestamp.toDate();
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(Duration(days: 1));
    final messageDay =
        DateTime(messageDate.year, messageDate.month, messageDate.day);

    if (messageDay == today) {
      return 'Today';
    } else if (messageDay == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('d MMMM').format(messageDate); // e.g., 31 March
    }
  }

  @override
  void callDispose() {
    // TODO: implement callDispose
  }

  @override
  void callInitState() {
    // TODO: implement callInitState
  }
}
