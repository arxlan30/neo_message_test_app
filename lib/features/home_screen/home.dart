import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/features/authentication/login_screen.dart';
import 'package:neo_messaging_app/features/home_screen/chat_screen.dart';
import 'package:neo_messaging_app/features/keyboard/virtual_keyboard_custom_layout_onex.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context
          .read(ProviderService.conversationChatProvider)
          .getChatsConversation();
      _timer = Timer.periodic(const Duration(seconds: 3), (_) {
        context
            .read(ProviderService.conversationChatProvider)
            .getChatsConversation();
      });
    });
    super.initState();
  }

  @override
  void dispose() {
    _timer?.cancel(); // stop timer when leaving screen
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final viewModel = ref.watch(ProviderService.homeScreenProvider);
      final keyBoardViewModel = ref.watch(ProviderService.keyboardProvider);

      return GestureDetector(
        onTap: () {
          keyBoardViewModel.isKeyboardVisible = false;
          keyBoardViewModel.setState();
        },
        child: Scaffold(
            body: viewModel.screens[viewModel.selectedIndex],
            bottomNavigationBar:
                // keyBoardViewModel.isKeyboardVisible
                //     ? SizedBox(
                //       height: 182,
                //       child: KeyboardAux(
                //         languageChangeCallback: () {
                //           keyBoardViewModel.showSelectionDialog();
                //         },
                //         onKeyPressFunction: (){
                //           viewModel.filterSearchResults(keyBoardViewModel.searchTextController.text);
                //         },
                //         focus: keyBoardViewModel.searchFocusNode,
                //         controller: keyBoardViewModel.controllerKeyboard,
                //         typeLayout: keyBoardViewModel.typeLayout,
                //         keyboardLanguage: keyBoardViewModel.userLanguage,
                //       ),
                //     )
                //     :
                BottomNavigationBar(
              onTap: (index) {
                viewModel.onItemTapped(index);
                if (index == 0) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    context
                        .read(ProviderService.conversationChatProvider)
                        .getChatsConversation();
                  });
                }
              },
              selectedItemColor: Colors.red,
              currentIndex: viewModel.selectedIndex,
              unselectedItemColor: Colors.grey.shade600,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w600),
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.message),
                  label: "Chats",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.contact_mail_rounded),
                  label: "Contacts",
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.account_box),
                  label: "Profile",
                ),
              ],
            )),
      );
    });
  }
}
