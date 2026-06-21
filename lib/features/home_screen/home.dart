import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/services/provider_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ProviderService.conversationChatProvider).getChatsConversation(context);
    });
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
          bottomNavigationBar: BottomNavigationBar(
            onTap: (index) {
              viewModel.onItemTapped(index);
              if (index == 0) {
                ref.read(ProviderService.conversationChatProvider).getChatsConversation(context);
              } else if (index == 1) {
                ref.read(ProviderService.contactsProvider).loadContacts(showError: false);
              }
            },
            selectedItemColor: Colors.red,
            currentIndex: viewModel.selectedIndex,
            unselectedItemColor: Colors.grey.shade600,
            selectedFontSize: 11,
            unselectedFontSize: 11,
            iconSize: 22,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.message), label: 'Chats'),
              BottomNavigationBarItem(
                icon: Icon(Icons.contact_mail_rounded),
                label: 'Contacts',
              ),
              BottomNavigationBarItem(icon: Icon(Icons.account_box), label: 'Profile'),
              BottomNavigationBarItem(icon: Icon(Icons.folder_shared), label: 'Files'),
            ],
          ),
        ),
      );
    });
  }
}
