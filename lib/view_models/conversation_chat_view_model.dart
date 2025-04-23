import 'dart:convert';
import 'dart:developer';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';

import '../models/chat_models/chat_model.dart';
import '../models/request_model.dart';
import '../services/api_service.dart';
import '../services/state_service.dart';
import '../widgets/snack_bar.dart';

class ConversationChatViewModel extends BaseViewModel {
  Future<List<ChatModel>> getChatsConversation() async {
    try {
      final response = await ApiService.getOrSendChatData(
        ipAddress: '${StateService.windowsIpAddress!.trim()}:8080',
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
        final List<dynamic> userJsonList = jsonDecode(response.body);
        final conversations =
            userJsonList.map((userMap) => ChatModel.fromMap(userMap)).toList();

        return conversations;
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
