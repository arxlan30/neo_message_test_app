/// Neo wire-protocol frame types.
///
/// Payload semantics are intentionally generic so the modem side can later
/// bridge to TCP, HTTP, or a dedicated backend without changing the AOA layer.
enum FrameType {
  ping(0x01),
  pong(0x02),

  /// Application payload — interpretation is defined by the layer above
  /// [Transport] (e.g. raw TCP bytes, JSON envelope, etc.).
  data(0x10),

  /// Continuation chunk for payloads larger than [FrameCodec.maxPayloadLength].
  chunk(0x12),

  /// Marks the end of a chunked transfer.
  chunkEnd(0x13);

  const FrameType(this.value);

  final int value;

  static FrameType? fromValue(int value) {
    for (final type in FrameType.values) {
      if (type.value == value) return type;
    }
    return null;
  }
}
