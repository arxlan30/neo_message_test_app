import 'package:flutter/material.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/features/home_screen/chat_screen.dart';
import '../features/contacts/screens/contact_list_screen.dart';
import '../features/home_screen/profile_screen.dart';
import '../features/distriubuted_files/received_files_screen.dart';

class HomeScreenViewmodel extends BaseViewModel {
  int selectedIndex = 0;

  final List<Widget> screens = [
    ChatScreen(),
    const ContactListScreen(),
    const ProfileScreen(),
    const DistributedFilesScreen(),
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
