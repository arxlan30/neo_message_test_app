import 'dart:typed_data';

import 'frame_types.dart';
import 'neo_frame.dart';

/// Encodes and decodes Neo binary frames over a raw byte stream.
///
/// Wire format:
/// ```
/// [ magic 4B ] [ type 1B ] [ length 4B LE ] [ payload N B ]
/// magic = 0x4E 0x45 0x4F 0x01  ("NEO\x01")
/// ```
class FrameCodec {
  FrameCodec();

  static const List<int> magic = [0x4E, 0x45, 0x4F, 0x01];
  static const int headerLength = 9;

  /// Maximum payload size per frame (1 MiB).
  static const int maxPayloadLength = 1024 * 1024;

  final BytesBuilder _buffer = BytesBuilder(copy: false);

  /// Encodes a [NeoFrame] into bytes ready for [Transport.send].
  Uint8List encode(NeoFrame frame) {
    if (frame.payload.length > maxPayloadLength) {
      throw ArgumentError(
        'Payload length ${frame.payload.length} exceeds max $maxPayloadLength',
      );
    }

    final builder = BytesBuilder(copy: false);
    builder.add(magic);
    builder.add([frame.type.value]);
    builder.add(_u32Le(frame.payload.length));
    builder.add(frame.payload);
    return builder.toBytes();
  }

  /// Encodes a large payload, splitting into [FrameType.chunk] frames when
  /// needed and terminating with [FrameType.chunkEnd].
  ///
  /// Single-frame payloads use [type] directly (typically [FrameType.data]).
  List<Uint8List> encodeLarge(FrameType type, Uint8List payload) {
    if (payload.length <= maxPayloadLength) {
      return [encode(NeoFrame(type: type, payload: payload))];
    }

    final chunks = <Uint8List>[];
    var offset = 0;

    // Leading metadata frame carries the logical type as one byte.
    chunks.add(
      encode(
        NeoFrame(
          type: FrameType.chunk,
          payload: Uint8List.fromList([type.value]),
        ),
      ),
    );

    while (offset < payload.length) {
      final end = (offset + maxPayloadLength).clamp(0, payload.length);
      final slice = Uint8List.sublistView(payload, offset, end);
      chunks.add(encode(NeoFrame(type: FrameType.chunk, payload: slice)));
      offset = end;
    }

    chunks.add(encode(NeoFrame(type: FrameType.chunkEnd, payload: _emptyPayload)));
    return chunks;
  }

  /// Feeds raw bytes from [Transport.receive] and returns any complete frames.
  List<NeoFrame> decode(Uint8List chunk) {
    if (chunk.isNotEmpty) {
      _buffer.add(chunk);
    }

    final frames = <NeoFrame>[];
    final data = _buffer.toBytes();
    var offset = 0;

    while (true) {
      final frame = _tryReadFrame(data, offset);
      if (frame == null) break;
      frames.add(frame.frame);
      offset = frame.nextOffset;
    }

    _buffer.clear();
    if (offset < data.length) {
      _buffer.add(Uint8List.sublistView(data, offset));
    }

    return frames;
  }

  /// Resets the internal reassembly buffer.
  void reset() => _buffer.clear();

  _ReadResult? _tryReadFrame(Uint8List data, int offset) {
    if (data.length - offset < headerLength) return null;

    for (var i = 0; i < magic.length; i++) {
      if (data[offset + i] != magic[i]) {
        throw FormatException(
          'Invalid frame magic at offset $offset '
          '(expected NEO\\x01, got ${data.sublist(offset, offset + 4)})',
        );
      }
    }

    final typeValue = data[offset + 4];
    final type = FrameType.fromValue(typeValue);
    if (type == null) {
      throw FormatException('Unknown frame type: 0x${typeValue.toRadixString(16)}');
    }

    final payloadLength = _readU32Le(data, offset + 5);
    if (payloadLength < 0 || payloadLength > maxPayloadLength) {
      throw FormatException('Invalid payload length: $payloadLength');
    }

    final totalLength = headerLength + payloadLength;
    if (data.length - offset < totalLength) return null;

    final payloadStart = offset + headerLength;
    final payload = Uint8List.sublistView(
      data,
      payloadStart,
      payloadStart + payloadLength,
    );

    return _ReadResult(
      frame: NeoFrame(type: type, payload: payload),
      nextOffset: offset + totalLength,
    );
  }

  static Uint8List _u32Le(int value) {
    final bytes = ByteData(4);
    bytes.setUint32(0, value, Endian.little);
    return bytes.buffer.asUint8List();
  }

  static int _readU32Le(Uint8List data, int offset) {
    return ByteData.sublistView(data, offset, offset + 4)
        .getUint32(0, Endian.little);
  }

  static final Uint8List _emptyPayload = Uint8List(0);
}

class _ReadResult {
  const _ReadResult({required this.frame, required this.nextOffset});

  final NeoFrame frame;
  final int nextOffset;
}
