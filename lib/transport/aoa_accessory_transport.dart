import 'dart:async';

import 'package:flutter/services.dart';
import 'package:neo_protocol/neo_protocol.dart';

/// AOA accessory-side transport for the NEO device.
class AoaAccessoryTransport implements Transport, ReconnectingTransport {
  AoaAccessoryTransport({
    MethodChannel? methodChannel,
    EventChannel? eventChannel,
  })  : _methodChannel =
            methodChannel ?? const MethodChannel(_methodChannelName),
        _eventChannel = eventChannel ?? const EventChannel(_eventChannelName);

  static const _methodChannelName = 'neo_aoa/methods';
  static const _eventChannelName = 'neo_aoa/data';

  final MethodChannel _methodChannel;
  final EventChannel _eventChannel;

  final StreamController<TransportState> _stateController =
      StreamController<TransportState>.broadcast();
  final StreamController<Uint8List> _receiveController =
      StreamController<Uint8List>.broadcast();

  StreamSubscription<dynamic>? _dataSubscription;
  TransportState _state = TransportState.disconnected;
  bool _listening = false;

  @override
  Stream<TransportState> get connectionState => _stateController.stream;

  @override
  Stream<Uint8List> get receive => _receiveController.stream;

  @override
  bool get isConnected => _state == TransportState.connected;

  /// Starts listening for USB data and asks native to scan for accessory.
  @override
  Future<void> connect() async {
    _ensureListening();

    if (!isConnected) {
      _setState(TransportState.connecting);
    }

    try {
      await _methodChannel.invokeMethod<void>('connect');
    } on MissingPluginException {
      _setState(TransportState.disconnected);
    } on PlatformException catch (error) {
      _setState(TransportState.failed);
      throw StateError('AOA connect failed: ${error.message}');
    }
  }

  void _ensureListening() {
    if (_listening) return;
    _listening = true;

    _methodChannel.setMethodCallHandler(_onMethodCall);
    _dataSubscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is Uint8List) {
          _receiveController.add(event);
        } else if (event is List) {
          _receiveController.add(Uint8List.fromList(event.cast<int>()));
        }
      },
      onError: (_) => _setState(TransportState.failed),
    );
  }

  @override
  Future<void> send(Uint8List data) async {
    if (!isConnected) {
      throw StateError('AoaAccessoryTransport is not connected');
    }
    await _methodChannel.invokeMethod<void>('sendData', {'bytes': data});
  }

  @override
  Future<void> disconnect() async {
    try {
      await _methodChannel.invokeMethod<void>('disconnect');
    } on MissingPluginException {
      // Native not available (e.g. non-Android target).
    }
    _setState(TransportState.disconnected);
  }

  @override
  Future<void> reconnect({
    int maxAttempts = 5,
    Duration initialDelay = const Duration(seconds: 1),
  }) async {
    var delay = initialDelay;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      await disconnect();
      await Future<void>.delayed(delay);
      try {
        await connect();
        if (isConnected) return;
      } catch (_) {}
      delay *= 2;
    }
    _setState(TransportState.failed);
  }

  @override
  Future<void> dispose() async {
    await _dataSubscription?.cancel();
    _dataSubscription = null;
    _listening = false;
    _methodChannel.setMethodCallHandler(null);
    await disconnect();
    await _stateController.close();
    await _receiveController.close();
  }

  Future<void> _onMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onConnected':
        _setState(TransportState.connected);
      case 'onDisconnected':
        _setState(
          _state == TransportState.connected
              ? TransportState.lost
              : TransportState.disconnected,
        );
      default:
        break;
    }
  }

  void _setState(TransportState state) {
    _state = state;
    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }
}
