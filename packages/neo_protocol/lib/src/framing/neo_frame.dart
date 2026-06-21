import 'dart:typed_data';

import 'frame_types.dart';

/// A single decoded Neo protocol frame.
class NeoFrame {
  const NeoFrame({
    required this.type,
    required this.payload,
  });

  final FrameType type;
  final Uint8List payload;

  bool get isEmpty => payload.isEmpty;

  @override
  String toString() =>
      'NeoFrame(type: ${type.name}, payloadLength: ${payload.length})';
}
