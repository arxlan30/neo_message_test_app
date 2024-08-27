import 'package:flutter/material.dart';

/// Shows a Snackbar with [text].
void showSnackBar(BuildContext context, String text,
    {Duration duration = const Duration(seconds: 1)}) {
  final snackBar = SnackBar(
    content: Text(text),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(5),
    ),
    backgroundColor: Colors.black87,
    duration: duration,
  );
  ScaffoldMessenger.of(context).showSnackBar(snackBar);
}
