import 'package:flutter/material.dart';
import 'package:neo_messaging_app/widgets/loading_indicator.dart';

class LoadingScreen extends StatelessWidget {
  final String? loadingText;
  const LoadingScreen({super.key, this.loadingText});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: MyLoadingIndicator(text: loadingText ?? 'Loading...'),
      ),
    );
  }
}
