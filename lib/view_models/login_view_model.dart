import 'dart:developer';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/home_screen/home.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../widgets/snack_bar.dart';

class LoginViewmodel extends BaseViewModel {
  final neoIdTextController = TextEditingController();
  final pinTextController = TextEditingController();

  Future<void> login({String neo_id = '', String pin = ''}) async {
    try {
      showDialog(
          context: StateService.context,
          builder: (context) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          });
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      final response = await ApiService.sendData(
          ipAddress: '${StateService.windowsIpAddress!.trim()}:8080',
          body: {
            'neo_id': neoIdTextController.text.isEmpty
                ? neo_id
                : neoIdTextController.text,
            'pin': pinTextController.text.isEmpty ? pin : pinTextController.text
          });
      if (response != "false") {
        StateService.pop();
        Map<String, dynamic> userMap = parseMapFromString(response);
        StateService.currentUser = User.fromJson(userMap);

        log(userMap.toString());

        setState();
        await prefs.setString(
            'neo_id',
            neoIdTextController.text.isEmpty
                ? neo_id
                : neoIdTextController.text);
        await prefs.setString('pin',
            pinTextController.text.isEmpty ? pin : pinTextController.text);

        StateService.pushReplacement(routeName: const HomeScreen());
      } else {
        StateService.pop();
        snackBar("Invalid email or password.", "Error", ContentType.failure);
      }
    } catch (e) {
      StateService.pop();

      snackBar("Error occurred try again & check your connection", "Error",
          ContentType.failure);
    }
  }

  Map<String, dynamic> parseMapFromString(String input) {
    return Map.fromEntries(input
        .substring(1, input.length - 1) // remove { }
        .split(', ')
        .map((e) => e.split(': '))
        .map((parts) => MapEntry(parts[0], parts.length > 1 ? parts[1] : '')));
  }

  @override
  void callDispose() {
    // TODO: implement callDispose
  }

  @override
  void callInitState() {
    // TODO: implement callInitState
  }
}
