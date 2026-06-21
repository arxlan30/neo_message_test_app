import 'dart:async';

import 'dart:typed_data';



import '../framing/frame_types.dart';

import '../framing/neo_frame.dart';

import '../transport/framed_transport.dart';

import '../transport/transport_state.dart';

import 'gateway_envelope.dart';



/// Sends [GatewayEnvelope] requests over [FramedTransport] and matches responses.

class GatewayClient {

  GatewayClient(this._framed) {

    _frameSub = _framed.frames.listen(_onFrame);

  }



  final FramedTransport _framed;

  final Map<String, Completer<GatewayEnvelope>> _pending = {};

  final BytesBuilder _responseBuffer = BytesBuilder(copy: false);

  StreamSubscription<NeoFrame>? _frameSub;

  var _seq = 0;



  Stream<TransportState> get connectionState => _framed.connectionState;



  bool get isConnected => _framed.isConnected;



  Future<void> connect() => _framed.connect();



  /// USB-level ping/pong only (modem local). Use [probeServer] for end-to-end.

  Future<bool> ping({Duration timeout = const Duration(seconds: 5)}) {

    return _framed.ping(timeout: timeout);

  }



  /// Round-trip probe through modem bridge to upstream server.

  Future<bool> probeServer({Duration timeout = const Duration(seconds: 10)}) async {

    try {

      final id = nextId();

      final response = await request(

        GatewayEnvelope(

          id: id,

          path: GatewayPaths.health,

          method: 'GET',

        ),

      ).timeout(timeout);

      return response.statusCode == 200 && response.error == null;

    } catch (_) {

      return false;

    }

  }



  Future<GatewayEnvelope> request(GatewayEnvelope envelope) async {

    if (!_framed.isConnected) {

      throw StateError('GatewayClient: AOA transport not connected');

    }



    final completer = Completer<GatewayEnvelope>();

    _pending[envelope.id] = completer;



    await _framed.sendPayload(payload: envelope.toBytes());



    return completer.future.timeout(

      const Duration(seconds: 20),

      onTimeout: () {

        _pending.remove(envelope.id);

        throw TimeoutException('Gateway request timed out: ${envelope.path}');

      },

    );

  }



  Future<void> sendRawPayload(Uint8List payload, {FrameType type = FrameType.data}) {

    return _framed.sendPayload(type: type, payload: payload);

  }



  Stream<NeoFrame> get frames => _framed.frames;



  String nextId() => 'neo-${++_seq}-${DateTime.now().millisecondsSinceEpoch}';



  void _onFrame(NeoFrame frame) {

    if (frame.type != FrameType.data) return;



    _responseBuffer.add(frame.payload);

    final envelope = GatewayEnvelope.tryDecode(_responseBuffer.toBytes());

    if (envelope == null || !envelope.isResponse) return;



    _responseBuffer.clear();

    final completer = _pending.remove(envelope.id);

    completer?.complete(envelope);

  }



  Future<void> dispose() async {

    await _frameSub?.cancel();

    for (final c in _pending.values) {

      if (!c.isCompleted) {

        c.completeError(StateError('GatewayClient disposed'));

      }

    }

    _pending.clear();

    _responseBuffer.clear();

    await _framed.dispose();

  }

}

