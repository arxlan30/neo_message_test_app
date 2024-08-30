import 'package:flutter/material.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/features/home_screen/chat_screen.dart';

import '../features/contacts/screens/contact_list_screen.dart';
import '../features/home_screen/profile_screen.dart';
import '../models/chat_models/chat_user.dart';

class HomeScreenViewmodel extends BaseViewModel {
  int selectedIndex = 0;

  final List<Widget> screens = [
    ChatScreen(),
    const ContactListScreen(),
    ProfileScreen(),
  ];

  void onItemTapped(int index) {
    selectedIndex = index;
    setState();
  }

  @override
  void callDispose() {
    // TODO: implement callDispose
  }

  @override
  void callInitState() {
    filteredChatUsers = chatUsers;
  }

  List<ChatUsers> filteredChatUsers = [];

  void filterSearchResults(String query) {
    List<ChatUsers> dummySearchList = [];
    dummySearchList.addAll(chatUsers);
    if (query.isNotEmpty) {
      List<ChatUsers> dummyListData = [];
      dummySearchList.forEach((item) {
        if (item.name.toLowerCase().contains(query.toLowerCase())) {
          dummyListData.add(item);
        }
      });
      filteredChatUsers = dummyListData;
      setState();

      return;
    } else {
      filteredChatUsers = chatUsers;
      setState();

    }
  }
}
