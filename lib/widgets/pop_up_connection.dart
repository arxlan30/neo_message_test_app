import 'package:flutter/material.dart';

void showNeoCodeDialog(BuildContext context, Function(String) onSubmit) {
  final TextEditingController codeController = TextEditingController();

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text(
          "Put the code for the NEO device connection",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: codeController,
          decoration: const InputDecoration(
            hintText: "Enter NEO code",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          FloatingActionButton.extended(
            onPressed: () {
              String code = codeController.text.trim();
              if (code.isNotEmpty) {
                onSubmit(code); // Return code to caller
                Navigator.of(context).pop(); // Close dialog
              } else {
                // Optional: show error
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Please enter the code")),
                );
              }
            },
            label: const Text(
              "Enter",
              style: TextStyle(color: Colors.white),
            ),
            icon: Icon(Icons.check, color: Colors.white),
            backgroundColor: Colors.red,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
        ],
      );
    },
  );
}