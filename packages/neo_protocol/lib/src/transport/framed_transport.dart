import 'dart:async';
import 'dart:typed_data';

import '../framing/frame_codec.dart';
import '../framing/frame_types.dart';
import '../framing/neo_frame.dart';
import 'transport.dart';
import 'transport_state.dart';

/// Adds Neo frame encoding/decoding on top of a raw [Transport].
///
/// This is the primary API for application and modem-gateway code.
class FramedTransport {
  FramedTransport(this._transport) {
    _subscription = _transport.receive.listen(
      _onRawBytes,
      onError: _frameController.addError,
    );
  }

  final Transport _transport;
  final FrameCodec _codec = FrameCodec();
  final StreamController<NeoFrame> _frameController =
      StreamController<NeoFrame>.broadcast();

  StreamSubscription<Uint8List>? _subscription;

  /// Decoded frames from the peer.
  Stream<NeoFrame> get frames => _frameController.stream;

  /// Proxies the underlying transport connection state.
  Stream<TransportState> get connectionState => _transport.connectionState;

  bool get isConnected => _transport.isConnected;

  Future<void> connect() => _transport.connect();

  Future<void> disconnect() => _transport.disconnect();

  /// Sends a single framed message.
  Future<void> sendFrame(NeoFrame frame) async {
    await _transport.send(_codec.encode(frame));
  }

  /// Sends a payload, automatically chunking when it exceeds [FrameCodec.maxPayloadLength].
  Future<void> sendPayload({
    FrameType type = FrameType.data,
    required Uint8List payload,
  }) async {
    for (final encoded in _codec.encodeLarge(type, payload)) {
      await _transport.send(encoded);
    }
  }

  /// Sends a keep-alive [FrameType.ping] and waits for [FrameType.pong].
  Future<bool> ping({Duration timeout = const Duration(seconds: 5)}) async {
    final completer = Completer<bool>();
    late StreamSubscription<NeoFrame> sub;

    sub = frames.listen((frame) {
      if (frame.type == FrameType.pong && !completer.isCompleted) {
        completer.complete(true);
        sub.cancel();
      }
    });

    await sendFrame(NeoFrame(type: FrameType.ping, payload: _emptyPayload));

    try {
      return await completer.future.timeout(timeout, onTimeout: () {
        sub.cancel();
        return false;
      });
    } finally {
      await sub.cancel();
    }
  }

  void _onRawBytes(Uint8List chunk) {
    try {
      for (final frame in _codec.decode(chunk)) {
        _frameController.add(frame);
      }
    } catch (error, stackTrace) {
      _frameController.addError(error, stackTrace);
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _frameController.close();
    _codec.reset();
    await _transport.dispose();
  }

  static final Uint8List _emptyPayload = Uint8List(0);
}

/// Reassembles [FrameType.chunk] sequences into a single payload stream.
///
/// Useful when the modem forwards large TCP payloads from the proof-of-concept
/// server through AOA.
class ChunkAssembler {
  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();

  BytesBuilder? _current;
  bool _inChunkSequence = false;

  /// Complete reassembled payloads.
  Stream<Uint8List> get payloads => _controller.stream;

  /// Feed decoded frames; emits when [FrameType.chunkEnd] arrives.
  void add(NeoFrame frame) {
    switch (frame.type) {
      case FrameType.data:
        if (!_inChunkSequence) {
          _controller.add(frame.payload);
        }
      case FrameType.chunk:
        _inChunkSequence = true;
        _current ??= BytesBuilder(copy: false);
        // First chunk frame may be a 1-byte logical type marker from [FrameCodec.encodeLarge].
        if (_current!.length == 0 &&
            frame.payload.length == 1 &&
            FrameType.fromValue(frame.payload[0]) != null) {
          break;
        }
        _current!.add(frame.payload);
      case FrameType.chunkEnd:
        if (_current != null) {
          _controller.add(_current!.toBytes());
          _current = null;
        }
        _inChunkSequence = false;
      case FrameType.ping:
      case FrameType.pong:
        break;
    }
  }

  void reset() {
    _current = null;
    _inChunkSequence = false;
  }

  Future<void> dispose() => _controller.close();
}
