import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/services/state_service.dart';

void snackBar(String message, String title, ContentType type) {
  var snackBar = SnackBar(
    elevation: 0,
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    content: AwesomeSnackbarContent(
      title: title,
      message: message,
      contentType: type,
    ),
  );

  ScaffoldMessenger.of(StateService.context)
    ..hideCurrentSnackBar()
    ..showSnackBar(snackBar);
}
