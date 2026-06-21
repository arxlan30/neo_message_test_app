import 'package:flutter/material.dart';

/// Compact refresh control for small NEO screens (~3.5").
class NeoRefreshButton extends StatelessWidget {
  const NeoRefreshButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.size = 20,
  });

  final VoidCallback onPressed;
  final bool loading;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      visualDensity: VisualDensity.compact,
      onPressed: loading ? null : onPressed,
      icon: loading
          ? SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey[600]),
            )
          : Icon(Icons.refresh, size: size, color: Colors.grey[700]),
      tooltip: 'Refresh',
    );
  }
}
