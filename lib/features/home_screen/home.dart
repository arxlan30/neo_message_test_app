import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';

class HomeScreen extends ConsumerStatefulWidget  {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(ProviderService.conversationChatProvider)
          .getChatsConversation(context);
      _timer = Timer.periodic(const Duration(seconds: 2), (_) {
        ref
            .read(ProviderService.conversationChatProvider)
            .checkconnection(context);
      });

      _timer = Timer.periodic(const Duration(seconds: 3), (_) {
        ref
            .read(ProviderService.conversationChatProvider)
            .getChatsConversation(context);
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
                        .getChatsConversation(context);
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
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.message),
                  label: "Chats",
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.contact_mail_rounded),
                  label: "Contacts",
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.account_box),
                  label: "Profile",
                ),
                BottomNavigationBarItem(
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.folder_shared),
                      Positioned(
                        right: -1,
                        top: -1,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                  label: "Files",
                ),
              ],
            )),
      );
    });
  }
}
