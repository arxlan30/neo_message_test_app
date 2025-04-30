import 'dart:convert';
import 'dart:developer';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import '../features/home_screen/home.dart';
import '../models/chat_models/chat_model.dart';
import '../models/chat_models/message_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../widgets/snack_bar.dart';

class ContactsViewmodel extends BaseViewModel {
  List<User> contacts = [];

  Future<List<User>> getContacts() async {
    try {
      final response = await ApiService.getOrSendChatData(
        ipAddress: '${StateService.windowsIpAddress!.trim()}:8080',
        body: RequestModel(
          requestType: RequestType.get,
          sender: ChatParticipant(
              id: StateService.currentUser!.userId!,
              name: StateService.currentUser!.name!,
              image: StateService.currentUser!.image!),
          dataType: DataType.contacts,
        ),
      );

      if (response.body != "false") {
        final List<dynamic> userJsonList = jsonDecode(response.body);
        final contacts =
            userJsonList.map((userMap) => User.fromJson(userMap)).toList();
        return contacts;
      } else {
        return [];
      }
    } catch (e) {
      log(e.toString());

      snackBar("Error occurred try again & check your connection", "Error",
          ContentType.failure);

      return []; // Return empty list on error
    }
  }

  Future<List<MessageModel>> getSingleChat(ChatParticipant receiver) async {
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
            chatId: ""),
      );

      if (response.body != "false" && response.body.toString() != "null") {
        final List<dynamic> chatList = jsonDecode(response.body);
        final chat = chatList
            .map((userMap) => MessageModel.fromMap(userMap))
            .toList();

        return chat;
      } else {
        return [];
      }
    } catch (e) {
      log(e.toString());
      snackBar("Error occurred try again & check your connection", "Error",
          ContentType.failure);
      return []; // Return empty list on error
    }
  }

  Map<String, dynamic> parseMapFromString(String input) {
    return Map.fromEntries(input
        .substring(1, input.length - 1) // remove { }
        .split(', ')
        .map((e) => e.split(': '))
        .map((parts) => MapEntry(parts[0], parts.length > 1 ? parts[1] : '')));
  }

  @override
  void callDispose() {
    // TODO: implement callDispose
  }

  @override
  void callInitState() {
    getContacts();
    // TODO: implement callInitState
  }
}
