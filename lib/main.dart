import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
Keyimport 'package:neo_messaging_app/features/chat_app_ui/chat_main_page.dart';
import 'package:neo_messaging_app/services/state_service.dart';

import 'features/contacts/screens/contact_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return  MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Neo App',
      theme: ThemeData(
        /// Color scheme.
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 107, 185, 249),
        ),

        /// Whether to use Material Design 3.
        useMaterial3: true,

        /// App bar theme.
        appBarTheme: const AppBarTheme(
          elevation: 2,
          toolbarHeight: 50,
          titleTextStyle: TextStyle(fontSize: 16, color: Colors.black54),
          iconTheme: IconThemeData(size: 20),
        ),

        /// Text theme.
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontSize: 30),
          displayMedium: TextStyle(fontSize: 25),
          displaySmall: TextStyle(fontSize: 20),
          labelLarge: TextStyle(fontSize: 13),
          labelMedium: TextStyle(fontSize: 12),
          labelSmall: TextStyle(fontSize: 11),
          headlineLarge: TextStyle(fontSize: 30),
          headlineMedium: TextStyle(fontSize: 25),
          headlineSmall: TextStyle(fontSize: 20),
          titleLarge: TextStyle(fontSize: 17),
          titleMedium: TextStyle(fontSize: 15),
          titleSmall: TextStyle(fontSize: 13),
          bodyLarge: TextStyle(fontSize: 13),
          bodyMedium: TextStyle(fontSize: 12),
          bodySmall: TextStyle(fontSize: 10),
        ),

        /// ListTile theme.
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
          horizontalTitleGap: 8,
          dense: true,
          subtitleTextStyle: TextStyle(color: Colors.black54, fontSize: 5),
        ),

        /// Icon theme.
        iconTheme: const IconThemeData(size: 20),

        /// Input decoration theme.
        inputDecorationTheme: InputDecorationTheme(
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5.0),
          ),
        ),

        /// Outlined button theme.
        outlinedButtonTheme: const OutlinedButtonThemeData(
          style: ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(5),
                ),
              ),
            ),
          ),
        ),

        /// Elevated button theme.
        elevatedButtonTheme: const ElevatedButtonThemeData(
          style: ButtonStyle(
            elevation: WidgetStatePropertyAll(1),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(5),
                ),
              ),
            ),
          ),
        ),

        /// floating action button theme.
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          shape: CircleBorder(),
          foregroundColor: Colors.white,
          backgroundColor: Color.fromARGB(255, 80, 134, 161),
        ),
      ),
      home: const MyHomePage(title: 'Neo Home Page (Demo)'),
      navigatorKey: StateService.navigatorKey,

    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body:
      // ContactListScreen(),

      ChatPage(),

    );
  }
}
