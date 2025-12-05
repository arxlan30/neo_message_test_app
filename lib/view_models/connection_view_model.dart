import 'dart:developer';

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:neo_messaging_app/architecture/base_view_model.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import '../features/home_screen/home.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../widgets/snack_bar.dart';

class ConnectionViewmodel extends BaseViewModel {
  final textController = TextEditingController();
  static const EventChannel _usbEventChannel = EventChannel('usb_connection');

  Future<bool> checkUsbDevices() async {
    final event = await _usbEventChannel.receiveBroadcastStream().first;
    if (event == true) {
      // print("USB device(s) connected!");
      return true;
    } else {
      print("No USB devices connected.");
      return false;
    }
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
