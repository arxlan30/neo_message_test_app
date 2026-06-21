import 'dart:async';
import 'dart:typed_data';

import 'package:neo_protocol/neo_protocol.dart';

/// In-memory transport for unit tests and local development.
class InMemoryTransport implements Transport {
  InMemoryTransport({InMemoryTransport? peer}) {
    if (peer != null) {
      _wirePeers(this, peer);
    }
  }

  static void _wirePeers(InMemoryTransport a, InMemoryTransport b) {
    a._peer = b;
    b._peer = a;
  }

  InMemoryTransport? _peer;
  final StreamController<TransportState> _stateController =
      StreamController<TransportState>.broadcast();
  final StreamController<Uint8List> _receiveController =
      StreamController<Uint8List>.broadcast();

  TransportState _state = TransportState.disconnected;

  @override
  Stream<TransportState> get connectionState => _stateController.stream;

  @override
  Stream<Uint8List> get receive => _receiveController.stream;

  @override
  bool get isConnected => _state == TransportState.connected;

  @override
  Future<void> connect() async {
    _setState(TransportState.connecting);
    await Future<void>.delayed(Duration.zero);
    _setState(TransportState.connected);
  }

  @override
  Future<void> send(Uint8List data) async {
    if (!isConnected) {
      throw StateError('InMemoryTransport is not connected');
    }
    _peer?._receiveController.add(Uint8List.fromList(data));
  }

  @override
  Future<void> disconnect() async {
    _setState(TransportState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _stateController.close();
    await _receiveController.close();
  }

  void simulateLoss() => _setState(TransportState.lost);

  void _setState(TransportState state) {
    _state = state;
    _stateController.add(state);
  }
}

/// Creates a connected pair of in-memory transports.
(InMemoryTransport, InMemoryTransport) createInMemoryTransportPair() {
  final a = InMemoryTransport();
  final b = InMemoryTransport();
  InMemoryTransport._wirePeers(a, b);
  return (a, b);
}
