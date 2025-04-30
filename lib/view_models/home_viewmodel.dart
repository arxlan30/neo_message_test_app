import 'package:flutter/material.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/features/home_screen/chat_screen.dart';
import 'package:neo_messaging_app/services/provider_service.dart';

import '../features/contacts/screens/contact_list_screen.dart';
import '../features/home_screen/profile_screen.dart';
import '../models/chat_models/chat_user.dart';
import 'package:neo_messaging_app/services/state_service.dart';

class HomeScreenViewmodel extends BaseViewModel {
  int selectedIndex = 0;

  final List<Widget> screens = [
    ChatScreen(),
    ContactListScreen(),
    const ProfileScreen(),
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
  void callInitState() {}
}
