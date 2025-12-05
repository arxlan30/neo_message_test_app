import 'package:flutter/material.dart';

void showNeoCodeDialog(BuildContext context, Function(String) onSubmit) {
  final TextEditingController codeController = TextEditingController();

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (context) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Put the code for the NEO device connection",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 12),

              TextField(
                controller: codeController,
                decoration: const InputDecoration(
                  hintText: "Enter NEO code",
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),

              FloatingActionButton.extended(
                onPressed: () {
                  String code = codeController.text.trim();
                  if (code.isNotEmpty) {
                    onSubmit(code);
                    Navigator.of(context).pop();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Please enter the code")),
                    );
                  }
                },
                label: const Text(
                  "Enter",
                  style: TextStyle(color: Colors.white, fontSize: 12),
                ),
                icon: const Icon(Icons.check, color: Colors.white, size: 12),
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
