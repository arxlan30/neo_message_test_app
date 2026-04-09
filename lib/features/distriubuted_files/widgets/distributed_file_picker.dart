import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/constants/app_colors.dart';
import 'package:neo_messaging_app/features/chat_app_ui/src/widgets/file_picker_screen.dart'
    as chat_picker;

class DistributedFilePicker extends StatelessWidget {
  final bool isDisabled;
  final ValueChanged<File> onFilePicked;

  const DistributedFilePicker({
    super.key,
    required this.isDisabled,
    required this.onFilePicked,
  });

  Future<void> _pickFile(BuildContext context) async {
    if (isDisabled) return;

    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null) return;

    final pickedPath = result.files.single.path;
    if (pickedPath == null) return;

    final file = File(pickedPath);

    // Preview first. Only continue if user confirms inside the preview screen.
    final bool? shouldSend = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => chat_picker.FilePickerPreviewScreen(
          selectedFile: file,
        ),
      ),
    );

    if (shouldSend == true) {
      onFilePicked(file);
      return;
    }

    // User cancelled preview; restart picking (as requested).
    if (!context.mounted) return;
    await _pickFile(context);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: isDisabled ? null : () => _pickFile(context),
        icon: const Icon(Icons.file_upload_outlined),
        label: const Text('Choose File'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          foregroundColor: AppColors.blueShade4,
          side: const BorderSide(color: AppColors.blueShade4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

