import 'dart:async';
import 'dart:typed_data';

import '../framing/frame_types.dart';
import '../framing/neo_frame.dart';
import '../transport/framed_transport.dart';

/// Upper-layer bridge between AOA frames and an upstream protocol.
///
/// The modem app implements this to forward [FrameType.data] payloads to a
/// TCP socket, HTTP server, or future REST backend.
///
/// TODO(backend): Replace [TcpUpstreamBridge] proof-of-concept with a real
/// server gateway once the production backend API is defined.
abstract class UpstreamBridge {
  /// Called when a complete application payload arrives from NEO over AOA.
  Future<void> onPayloadFromNeo(Uint8List payload);

  /// Push a response payload back toward NEO (modem → accessory).
  Future<void> sendPayloadToNeo(Uint8List payload);

  /// Whether the upstream link (TCP/HTTP/etc.) is currently reachable.
  Future<bool> isUpstreamReachable();

  /// Opens the upstream connection.
  Future<void> connectUpstream();

  /// Closes the upstream connection.
  Future<void> disconnectUpstream();

  Future<void> dispose();
}

/// Bidirectional relay: NEO framed payloads ↔ upstream bridge.
class TransportRelay {
  TransportRelay({
    required FramedTransport framedTransport,
    required UpstreamBridge upstream,
  })  : _framed = framedTransport,
        _upstream = upstream {
    _chunkAssembler = ChunkAssembler();
    _frameSub = _framed.frames.listen(_onFrame);
  }

  final FramedTransport _framed;
  final UpstreamBridge _upstream;
  late final ChunkAssembler _chunkAssembler;
  StreamSubscription<NeoFrame>? _frameSub;

  Future<void> start() async {
    await _upstream.connectUpstream();
  }

  Future<void> stop() async {
    await _upstream.disconnectUpstream();
  }

  void _onFrame(NeoFrame frame) {
    switch (frame.type) {
      case FrameType.ping:
        unawaited(
          _framed.sendFrame(NeoFrame(type: FrameType.pong, payload: _emptyPayload)),
        );
      case FrameType.data:
        unawaited(_upstream.onPayloadFromNeo(frame.payload));
      case FrameType.chunk:
      case FrameType.chunkEnd:
        _chunkAssembler.add(frame);
        // ChunkAssembler emits via payloads stream — wire if needed for large msgs
      case FrameType.pong:
        break;
    }
  }

  Future<void> dispose() async {
    await _frameSub?.cancel();
    await _chunkAssembler.dispose();
    await _upstream.dispose();
  }

  static final Uint8List _emptyPayload = Uint8List(0);
}
