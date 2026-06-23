import 'dart:convert';
import 'dart:developer';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/services/local_notifications.dart';
import 'package:neo_messaging_app/services/local_storage.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:path/path.dart';

import '../models/chat_models/chat_model.dart';
import '../models/request_model.dart';
import '../services/api_service.dart';
import '../services/state_service.dart';
import '../widgets/snack_bar.dart';

class ConversationChatViewModel extends BaseViewModel {
  List<ChatModel> conversations = [];
  bool loader = false;
  List<ChatModel> filteredChatUsers = [];
  bool usbCheck = true;
  bool connectionResponse = true;

  checkconnection(BuildContext context) async {
    if (ConnectionSession.showReconnectButton) {
      usbCheck = await context
          .read(ProviderService.connectionProvider)
          .checkUsbDevices();
      if (!usbCheck) {
        connectionResponse = false;
      }
    } else if (ConnectionSession.isIosDirectInternet) {
      usbCheck = true;
      connectionResponse = await ApiService.isConnectionAvailable();
    } else {
      usbCheck = true;
      connectionResponse = await ApiService.isConnectionAvailable();
    }
    setState();
  }

  Future<void> getChatsConversation(BuildContext context) async {
    try {
      loader = true;
      setState();
      // usbCheck = await context
      //     .read(ProviderService.connectionProvider)
      //     .checkUsbDevices();
      // if (!usbCheck) {
      //   connectionResponse = false;
      // }
      final response = await ApiService.getOrSendChatData(
        body: RequestModel(
          requestType: RequestType.get,
          sender: ChatParticipant(
              id: StateService.currentUser!.userId!,
              name: StateService.currentUser!.name!,
              image: StateService.currentUser!.image!),
          dataType: DataType.conversation,
        ),
      );

      if (response.body != "false") {
        final List<dynamic> userJsonList = jsonDecode(response.body) ?? [];
        final conversation =
            userJsonList.map((userMap) => ChatModel.fromMap(userMap)).toList();

        final file = await ChatStorage.localFile;
        if (await file.exists()) {
          await ChatStorage.deleteAllChatConversations();
          await ChatStorage.writeChatConversations(conversation);
        } else {
          await ChatStorage.writeChatConversations(conversation);
        }
        conversations = await ChatStorage.readChatConversations();

        // if (conversation.isNotEmpty) {
        //   if (conversation[0].unreadCount[StateService.currentUser!.userId]! >
        //       0) {
        //     print("ob2ject");
        //
        //     await LocalNotification.instance.showNotification("test", "test");
        //   }
        // }
      } else {
        conversations = [];
      }
      loader = false;

      setState();
    } catch (e) {
      loader = false;
      usbCheck = await context
          .read(ProviderService.connectionProvider)
          .checkUsbDevices();
      if (!usbCheck) {
        connectionResponse = false;
      }
      log(e.toString());
      // snackBar("Error occurred try again & check your connection", "Error",
      //     ContentType.failure);
      // conversations = [];
      setState();
    }
  }

  void filterSearchResults(String query) {
    List<ChatModel> dummySearchList = [];
    dummySearchList.addAll(conversations);
    if (query.isNotEmpty) {
      List<ChatModel> dummyListData = [];
      for (var item in dummySearchList) {
        if (item.participants
            .where((e) => e.id != StateService.currentUser!.userId)
            .first
            .name
            .toLowerCase()
            .contains(query.toLowerCase())) {
          dummyListData.add(item);
        }
      }
      filteredChatUsers = dummyListData;
      setState();

      return;
    } else {
      filteredChatUsers = conversations;
      setState();
    }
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
