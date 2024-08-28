import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/features/home_screen/chat_screen.dart';
import 'package:neo_messaging_app/services/provider_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final viewModel = ref.watch(ProviderService.homeScreenProvider);

      return Scaffold(
          body: viewModel.screens[viewModel.selectedIndex],
          bottomNavigationBar: BottomNavigationBar(
            onTap: viewModel.onItemTapped,
            selectedItemColor: Colors.red,
            currentIndex: viewModel.selectedIndex,
            unselectedItemColor: Colors.grey.shade600,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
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
          ));
    });
  }
}
