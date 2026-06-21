import 'dart:async';

import 'transport.dart';
import 'transport_state.dart';

extension TransportConnectionWait on Transport {
  /// Opens the link and blocks until [isConnected] is true.
  ///
  /// [connectionState] is a broadcast stream and does not replay the last
  /// event, so do not rely on [Stream.firstWhere] alone after [connect].
  Future<void> waitUntilConnected({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await connect();
    if (isConnected) return;

    await connectionState
        .firstWhere(
          (s) =>
              s == TransportState.connected || s == TransportState.failed,
        )
        .timeout(
          timeout,
          onTimeout: () => throw TimeoutException(
            'Timed out waiting for transport connection',
          ),
        );

    if (!isConnected) {
      throw StateError('Transport connection failed');
    }
  }
}
