import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_model.dart';

class StateService {
  StateService._();

  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static BuildContext get context => navigatorKey.currentState!.context;

  static ChangeNotifierProvider<T> createProvider<T extends ChangeNotifier>(
      T Function() create) {
    return ChangeNotifierProvider<T>((ref) => create());
  }

  static User? currentUser;
  static String? windowsIpAddress = "http://192.168.164.146";

  static void push({required Widget routeName}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => routeName),
    );
  }

  static void pushReplacement({required Widget routeName}) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => routeName),
    );
  }

  static void pop() {
    Navigator.pop(context);
  }
}

extension Context on BuildContext {
  T read<T>(ProviderBase<T> provider) {
    return ProviderScope.containerOf(this, listen: false).read(provider);
  }
}
