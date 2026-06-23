import 'package:flutter/material.dart';
import 'package:neo_mac/app_config.dart';
import 'package:neo_mac/chat_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════
// PLATFORM TOGGLE — comment one line, uncomment the other before building:
//
//   macOS  → flutter run -d macos
//   Android → flutter run -d <device-id>
// ═══════════════════════════════════════════════════════════════════════════

// const AppRole kAppRole = AppRole.host; // macOS — USB host, connects to Android
const AppRole kAppRole = AppRole.accessory; // Android — AOA accessory, waits for Mac

void main() {
  runApp(MyApp(role: kAppRole));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.role});

  final AppRole role;

  @override
  Widget build(BuildContext context) {
    final isHost = role == AppRole.host;
    return MaterialApp(
      title: isHost ? 'AOA Chat (Mac)' : 'AOA Chat (Android)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: ChatScreen(role: role),
    );
  }
}
