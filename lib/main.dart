import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:media_kit/media_kit.dart';
import 'package:neo_messaging_app/features/connection/os_select_screen.dart';
import 'package:neo_messaging_app/services/local_notifications.dart';
import 'package:neo_messaging_app/services/state_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotification.instance.init();
  await LocalNotification.instance.requestNotificationPermission();
  MediaKit.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('batteryInfo');
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(320, 480),
      minTextAdapt: true,
      splitScreenMode: true,
      // Tuned for NEO ~3.5" display
      builder: (_, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Neo Messaging App',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color.fromARGB(255, 107, 185, 249),
            ),
            useMaterial3: true,
            appBarTheme: const AppBarTheme(
              elevation: 2,
              toolbarHeight: 50,
              titleTextStyle: TextStyle(fontSize: 16, color: Colors.black54),
              iconTheme: IconThemeData(size: 20),
            ),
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
            listTileTheme: const ListTileThemeData(
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
              horizontalTitleGap: 8,
              dense: true,
              subtitleTextStyle: TextStyle(color: Colors.black54, fontSize: 5),
            ),
            iconTheme: const IconThemeData(size: 20),
            inputDecorationTheme: InputDecorationTheme(
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.0),
              ),
            ),
            outlinedButtonTheme: const OutlinedButtonThemeData(
              style: ButtonStyle(
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(5)),
                  ),
                ),
              ),
            ),
            elevatedButtonTheme: const ElevatedButtonThemeData(
              style: ButtonStyle(
                elevation: WidgetStatePropertyAll(1),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(5)),
                  ),
                ),
              ),
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              shape: CircleBorder(),
              foregroundColor: Colors.white,
              backgroundColor: Color.fromARGB(255, 80, 134, 161),
            ),
          ),
          home: const OsSelectScreen(),
          navigatorKey: StateService.navigatorKey,
        );
      },
    );
  }
}
