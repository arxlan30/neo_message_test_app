import 'package:flutter/material.dart';

/// Shared app bar for OS picker sub-screens (Windows / iOS / AOA connect).
class ConnectionFlowAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ConnectionFlowAppBar({super.key, this.title});

  final String? title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color.fromARGB(255, 243, 243, 243),
      foregroundColor: Colors.grey[800],
      elevation: 0,
      title: title != null
          ? Text(
              title!,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            )
          : null,
    );
  }
}
