import 'dart:async';
import 'dart:typed_data';

import 'transport_state.dart';

/// Low-level byte pipe between NEO and a modem host over AOA (or any future link).
///
/// Implementations:
/// - NEO side: [AoaAccessoryTransport] (platform channel → Kotlin UsbAccessory)
/// - Modem side: [AoaHostTransport] (platform channel → Kotlin/libusb/IOKit)
abstract class Transport {
  /// Current connection state. Emits whenever the link changes.
  Stream<TransportState> get connectionState;

  /// Raw bytes received from the peer (unframed USB bulk reads).
  Stream<Uint8List> get receive;

  /// Whether the transport considers itself connected and ready for I/O.
  bool get isConnected;

  /// Opens the underlying link (USB accessory, AOA bulk endpoints, etc.).
  Future<void> connect();

  /// Writes raw bytes to the peer.
  ///
  /// Callers that need framing should use [FramedTransport] instead of calling
  /// this directly with application payloads.
  Future<void> send(Uint8List data);

  /// Closes the link and releases native resources.
  Future<void> disconnect();

  /// Releases stream subscriptions and native handles.
  Future<void> dispose();
}

/// Optional mixin for transports that support automatic reconnection.
abstract class ReconnectingTransport extends Transport {
  /// Attempts to reconnect with exponential backoff.
  ///
  /// Returns when connected or when [maxAttempts] is exhausted.
  Future<void> reconnect({
    int maxAttempts = 5,
    Duration initialDelay = const Duration(seconds: 1),
  });
}
