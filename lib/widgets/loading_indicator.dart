import 'package:flutter/material.dart';

/// Generic indicator to display in loading state.
/// Display a CircularProgressIndicator and an optional message.
class MyLoadingIndicator extends StatelessWidget {
  final String? text;
  const MyLoadingIndicator({super.key, this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(text ?? '', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
