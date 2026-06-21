import 'dart:io';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/chat_theme.dart';
import 'package:neo_messaging_app/widgets/neo_media_image.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../../../../services/state_service.dart';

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
      body: StateService.isLocalPath(path)
          ? SfPdfViewer.file(
              File(path),
            )
          : FutureBuilder<String>(
              future: resolveNeoMediaPath(path),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return const Center(child: Icon(Icons.error));
                }
                final resolved = snapshot.data!;
                if (resolved.startsWith('file://') ||
                    (!resolved.startsWith('http') && File(resolved).existsSync())) {
                  final filePath =
                      resolved.startsWith('file://') ? Uri.parse(resolved).path : resolved;
                  return SfPdfViewer.file(File(filePath));
                }
                return SfPdfViewer.network(resolved);
              },
            ),
    );
  }
}
