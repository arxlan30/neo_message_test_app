import 'dart:io';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:video_player/video_player.dart';

class FilePickerPreviewScreen extends StatefulWidget {
  final File selectedFile; // must come from chat attachment button
  const FilePickerPreviewScreen({Key? key, required this.selectedFile})
      : super(key: key);

  @override
  State<FilePickerPreviewScreen> createState() =>
      _FilePickerPreviewScreenState();
}

class _FilePickerPreviewScreenState extends State<FilePickerPreviewScreen> {
  String? _fileType;
  late final Player _player;
  late final VideoController _videoController;

  @override
  void initState() {
    super.initState();
    _checkFileType(widget.selectedFile);
  }

  void _checkFileType(File file) async {
    String extension = file.path.split('.').last.toLowerCase();

    if (["mp4", "mov", "avi", "mkv"].contains(extension)) {
      _fileType = "video";
      _player = Player(configuration: const PlayerConfiguration());
      _videoController = VideoController(_player);
      await _player.open(Media(file.uri.toString()));
    } else if (["jpg", "jpeg", "png", "gif", "webp"].contains(extension)) {
      _fileType = "image";
    } else if (extension == "pdf") {
      _fileType = "pdf";
    } else {
      _fileType = "other";
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Widget previewWidget() {
    if (_fileType == "image") {
      return InteractiveViewer(
        panEnabled: true, // allows panning
        minScale: 1.0,
        maxScale: 4.0, // maximum zoom
        child: Image.file(
          widget.selectedFile,
          fit: BoxFit.cover,
        ),
      );
    } else if (_fileType == "video") {
      return Video(
        controller: _videoController,
      );
    } else if (_fileType == "pdf") {
      return SfPdfViewer.file(widget.selectedFile);
    } else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.insert_drive_file, size: 80, color: Colors.grey),
          Text(widget.selectedFile.path.split('/').last),
        ],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, false), // return false
        ),
        title: const Text("Preview"),
        actions: [
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: () => Navigator.pop(context, true), // return true
          ),
        ],
      ),
      body: Center(
        child: previewWidget(),
      ),
    );
  }
}
