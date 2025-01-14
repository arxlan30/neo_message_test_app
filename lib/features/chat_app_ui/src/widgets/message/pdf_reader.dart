import 'package:flutter/material.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/chat_theme.dart';
import 'package:pdfrx/pdfrx.dart';

class PdfReader extends StatelessWidget {
  final String path;

  PdfReader({required this.path});

  @override
  Widget build(BuildContext context) {
    print(path);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Pdf',
            style: TextStyle(
              color: primary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.5,
            )),
      ),
      body: PdfViewer.asset(
        "assets/pdf.pdf",
      ),
    );
  }
}