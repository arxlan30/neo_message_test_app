import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:neo_protocol/neo_protocol.dart';

/// Proof-of-concept upstream bridge: forwards raw payloads to a TCP server.
///
/// Used by modem apps during development (e.g. Windows laptop at
/// `192.168.100.6:8008`).
///
/// TODO(backend): Replace this TCP proof-of-concept with the production
/// server gateway once the real backend API (HTTP or other) is defined.
class TcpUpstreamBridge implements UpstreamBridge {
  TcpUpstreamBridge({
    required this.host,
    required this.port,
  });

  final String host;
  final int port;

  Socket? _socket;
  StreamSubscription<Uint8List>? _socketSub;

  /// Called when bytes arrive from the TCP server — forward to NEO via AOA.
  void Function(Uint8List payload)? onPayloadFromUpstream;

  @override
  Future<void> connectUpstream() async {
    if (_socket != null) return;
    _socket = await Socket.connect(host, port, timeout: const Duration(seconds: 5));
    _socketSub = _socket!.listen(
      (data) => onPayloadFromUpstream?.call(Uint8List.fromList(data)),
      onError: (_) => disconnectUpstream(),
      onDone: () => disconnectUpstream(),
    );
  }

  @override
  Future<void> disconnectUpstream() async {
    await _socketSub?.cancel();
    _socketSub = null;
    await _socket?.close();
    _socket = null;
  }

  @override
  Future<bool> isUpstreamReachable() async {
    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 3),
      );
      await socket.close();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> onPayloadFromNeo(Uint8List payload) async {
    _socket?.add(payload);
    await _socket?.flush();
  }

  @override
  Future<void> sendPayloadToNeo(Uint8List payload) async {
    // Modem-side callers use onPayloadFromUpstream callback instead.
    onPayloadFromUpstream?.call(payload);
  }

  @override
  Future<void> dispose() async {
    onPayloadFromUpstream = null;
    await disconnectUpstream();
  }
}
