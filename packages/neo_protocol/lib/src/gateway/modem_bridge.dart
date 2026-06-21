import 'dart:async';
import 'dart:typed_data';

import '../framing/frame_types.dart';
import '../framing/neo_frame.dart';
import '../transport/framed_transport.dart';
import '../transport/transport.dart';
import '../transport/transport_connection.dart';
import '../transport/transport_state.dart';
import 'gateway_envelope.dart';
import 'http_upstream_bridge.dart';
import 'tcp_upstream_bridge.dart';

/// How the modem reaches the remote server.
enum ModemUpstreamMode {
  /// Production: HTTP REST (`http://host:8080/send`, `/chat`, …).
  http,

  /// Dev only: raw TCP to [tcp_gateway_server.py] POC.
  tcpPoc,
}

/// Relays bytes between NEO (AOA) and an upstream server.
class ModemBridge {
  ModemBridge({
    required Transport transport,
    this.useFraming = true,
    this.upstreamMode = ModemUpstreamMode.http,
    String? serverBaseUrl,
    String? host,
    int? port,
  })  : _transport = transport,
        _serverBaseUrl = serverBaseUrl ?? 'http://127.0.0.1:8080',
        _host = host ?? '127.0.0.1',
        _port = port ?? 8008;

  final Transport _transport;
  final bool useFraming;
  final ModemUpstreamMode upstreamMode;
  final String _serverBaseUrl;
  final String _host;
  final int _port;

  FramedTransport? _framed;
  HttpUpstreamBridge? _httpUpstream;
  TcpUpstreamBridge? _tcpUpstream;
  StreamSubscription<TransportState>? _stateSub;
  StreamSubscription<NeoFrame>? _frameSub;
  StreamSubscription<Uint8List>? _rawSub;

  final _upstreamRxBuffer = BytesBuilder(copy: false);
  var _droppedDataFrames = 0;

  TransportState aoaState = TransportState.disconnected;
  bool upstreamConnected = false;

  void Function(String message)? onLog;

  Transport get transport => _transport;

  bool get bridgeActive => upstreamConnected;

  String get upstreamLabel => upstreamMode == ModemUpstreamMode.http
      ? _serverBaseUrl
      : '$_host:$_port (TCP POC)';

  Future<void> startListening() async {
    _stateSub ??= _transport.connectionState.listen((state) {
      aoaState = state;
      _log('AOA: ${state.name}');
      if (state == TransportState.connected && useFraming && !upstreamConnected) {
        _log(
          'NEO linked over USB. Tap Start bridge to forward to $upstreamLabel',
        );
      }
    });
    await _transport.connect();
    if (useFraming) {
      _ensureFramedLayer();
    }
  }

  Future<void> startBridge() async {
    await startListening();

    if (!_transport.isConnected) {
      _log('Waiting for NEO USB connection…');
      await _transport.waitUntilConnected(
        timeout: const Duration(seconds: 60),
      );
    }

    await _connectUpstream();
  }

  Future<void> _connectUpstream() async {
    if (upstreamConnected) {
      _log('Upstream already active');
      return;
    }

    void forwardToNeo(Uint8List payload) async {
      if (useFraming) {
        _log('Server → NEO (${payload.length}B)');
        await _framed?.sendPayload(payload: payload);
      } else {
        await _transport.send(payload);
      }
    }

    if (upstreamMode == ModemUpstreamMode.http) {
      _httpUpstream ??= HttpUpstreamBridge(baseUrl: _serverBaseUrl);
      _httpUpstream!.onPayloadFromUpstream = forwardToNeo;
      await _httpUpstream!.connectUpstream();
    } else {
      _tcpUpstream ??= TcpUpstreamBridge(host: _host, port: _port);
      _tcpUpstream!.onPayloadFromUpstream = (payload) async {
        if (useFraming) {
          for (final complete in _extractCompleteEnvelopes(payload)) {
            _log('TCP → NEO (${complete.length}B)');
            await _framed?.sendPayload(payload: complete);
          }
        } else {
          await _transport.send(payload);
        }
      };
      _rawSub ??= _transport.receive.listen((data) async {
        await _tcpUpstream?.onPayloadFromNeo(data);
      });
      await _tcpUpstream!.connectUpstream();
    }

    if (useFraming) {
      _ensureFramedLayer();
    }

    upstreamConnected = true;
    _log('Bridging NEO ↔ $upstreamLabel (${useFraming ? "framed" : "raw"})');
  }

  void _ensureFramedLayer() {
    _framed ??= FramedTransport(_transport);
    _frameSub ??= _framed!.frames.listen((frame) async {
      if (frame.type == FrameType.ping) {
        await _framed?.sendFrame(
          NeoFrame(type: FrameType.pong, payload: _empty),
        );
        return;
      }

      if (frame.type != FrameType.data) return;

      if (!upstreamConnected) {
        _droppedDataFrames++;
        if (_droppedDataFrames <= 3 || _droppedDataFrames % 10 == 0) {
          _log(
            'Dropping NEO data frame (${frame.payload.length}B): '
            'bridge not started — tap Start bridge',
          );
        }
        return;
      }

      _log('NEO → server (${frame.payload.length}B)');
      if (_httpUpstream != null) {
        await _httpUpstream!.onPayloadFromNeo(frame.payload);
      } else {
        await _tcpUpstream?.onPayloadFromNeo(frame.payload);
      }
    });
  }

  Iterable<Uint8List> _extractCompleteEnvelopes(Uint8List chunk) {
    _upstreamRxBuffer.add(chunk);
    final results = <Uint8List>[];

    while (true) {
      final data = _upstreamRxBuffer.toBytes();
      if (data.isEmpty) break;

      final envelope = GatewayEnvelope.tryDecode(data);
      if (envelope != null) {
        results.add(data);
        _upstreamRxBuffer.clear();
        continue;
      }
      break;
    }

    if (_upstreamRxBuffer.length > 1024 * 1024) {
      _upstreamRxBuffer.clear();
    }

    return results;
  }

  Future<void> stop() async {
    await _rawSub?.cancel();
    _rawSub = null;
    await _httpUpstream?.dispose();
    _httpUpstream = null;
    await _tcpUpstream?.dispose();
    _tcpUpstream = null;
    upstreamConnected = false;
    _upstreamRxBuffer.clear();
    _droppedDataFrames = 0;
    _log('Bridge stopped (AOA link unchanged)');
  }

  Future<void> dispose() async {
    await stop();
    await _frameSub?.cancel();
    _frameSub = null;
    await _stateSub?.cancel();
    if (_framed != null) {
      await _framed!.dispose();
      _framed = null;
    } else {
      await _transport.dispose();
    }
  }

  void _log(String message) => onLog?.call(message);

  static final Uint8List _empty = Uint8List(0);
}
