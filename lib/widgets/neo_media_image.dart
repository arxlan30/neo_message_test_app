import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:neo_messaging_app/services/media_url_service.dart';
import 'package:neo_messaging_app/services/state_service.dart';

/// Loads chat media through the AOA gateway (replaces HTTP IP URLs).
class NeoMediaImage extends StatelessWidget {
  const NeoMediaImage({
    super.key,
    required this.remotePath,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  final String remotePath;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    if (StateService.isLocalPath(remotePath)) {
      return _wrap(Image.file(File(remotePath), fit: fit, width: width, height: height));
    }

    return FutureBuilder<String>(
      future: MediaUrlService.resolve(StateService.mediaUrl(remotePath)),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _wrap(const Center(child: CircularProgressIndicator(strokeWidth: 2)));
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return _wrap(const Icon(Icons.broken_image));
        }
        final url = snapshot.data!;
        if (url.startsWith('file://') || (!url.startsWith('http') && File(url).existsSync())) {
          final path = url.startsWith('file://') ? Uri.parse(url).path : url;
          return _wrap(Image.file(File(path), fit: fit, width: width, height: height));
        }
        return _wrap(CachedNetworkImage(
          imageUrl: url,
          fit: fit,
          width: width,
          height: height,
          placeholder: (_, __) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          errorWidget: (_, __, ___) => const Icon(Icons.error),
        ));
      },
    );
  }

  Widget _wrap(Widget child) {
    if (borderRadius == null) return child;
    return ClipRRect(borderRadius: borderRadius!, child: child);
  }
}

/// Resolves a remote media path to a local file or HTTP URL for players.
Future<String> resolveNeoMediaPath(String remotePath) async {
  if (StateService.isLocalPath(remotePath)) return remotePath;
  return MediaUrlService.resolve(StateService.mediaUrl(remotePath));
}
