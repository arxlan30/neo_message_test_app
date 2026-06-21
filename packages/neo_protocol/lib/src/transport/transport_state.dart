/// Connection lifecycle states for any [Transport] implementation.
enum TransportState {
  /// Initial state; no connection attempt has been made.
  disconnected,

  /// A connection attempt is in progress (AOA handshake, USB open, etc.).
  connecting,

  /// The transport is ready to send and receive framed data.
  connected,

  /// The link was lost unexpectedly (cable unplugged, I/O error).
  lost,

  /// A terminal failure occurred; [Transport.connect] may be retried.
  failed,
}

extension TransportStateX on TransportState {
  bool get isConnected => this == TransportState.connected;
  bool get isDisconnected => this == TransportState.disconnected;
}
