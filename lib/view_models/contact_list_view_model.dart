import 'dart:convert';
import 'dart:developer';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/models/request_model.dart';
import 'package:neo_messaging_app/services/state_service.dart';

import '../models/chat_models/chat_model.dart';
import '../models/chat_models/message_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../widgets/snack_bar.dart';

class ContactsViewmodel extends BaseViewModel {
  List<User> contacts = [];
  bool loading = false;
  bool loadedOnce = false;

  Future<void> loadContacts({bool showError = true}) async {
    if (loading) return;
    loading = true;
    setState();

    try {
      final response = await ApiService.getOrSendChatData(
        body: RequestModel(
          requestType: RequestType.get,
          sender: ChatParticipant(
            id: StateService.currentUser!.userId!,
            name: StateService.currentUser!.name!,
            image: StateService.currentUser!.image!,
          ),
          dataType: DataType.contacts,
        ),
      );

      if (response.body != 'false' && response.body.isNotEmpty) {
        final list = jsonDecode(response.body) as List<dynamic>;
        contacts = list.map((m) => User.fromJson(m as Map<String, dynamic>)).toList();
      } else {
        contacts = [];
      }
      loadedOnce = true;
    } catch (e) {
      log(e.toString());
      if (showError) {
        snackBar('Could not load contacts', 'Error', ContentType.failure);
      }
    } finally {
      loading = false;
      setState();
    }
  }

  Future<void> refreshContacts() => loadContacts();

  Future<List<MessageModel>> getSingleChat(ChatParticipant receiver) async {
    try {
      final response = await ApiService.getOrSendChatData(
        body: RequestModel(
          requestType: RequestType.get,
          receiver: receiver,
          sender: ChatParticipant(
            id: StateService.currentUser!.userId!,
            name: StateService.currentUser!.name!,
            image: StateService.currentUser!.image!,
          ),
          dataType: DataType.chat,
          chatId: '',
        ),
      );

      if (response.body != 'false' && response.body.toString() != 'null') {
        final chatList = jsonDecode(response.body) as List<dynamic>;
        return chatList
            .map((m) => MessageModel.fromMap(m as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      log(e.toString());
      snackBar('Error loading chat', 'Error', ContentType.failure);
      return [];
    }
  }

  @override
  void callDispose() {}

  @override
  void callInitState() {}
}
