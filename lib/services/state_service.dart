import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:neo_messaging_app/core/connection/connection_session.dart';
import 'package:neo_messaging_app/services/media_url_service.dart';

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

  /// Media URL or reference for chat widgets.
  static String mediaUrl(String remotePath) =>
      MediaUrlService.reference(remotePath);
  static String? windowsIpAddress = "";
  static String? windowsIpAddress2 = "";

  static void push({required Widget routeName}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => routeName),
    );
  }

  static bool isLocalPath(String path) {
    final uri = Uri.tryParse(path);

    return uri == null || uri.scheme.isEmpty || uri.scheme == 'file';
  }

  static void pushReplacement({required Widget routeName}) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => routeName),
      (route) => false,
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
