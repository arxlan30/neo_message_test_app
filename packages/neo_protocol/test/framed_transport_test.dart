import 'dart:typed_data';

import 'package:neo_protocol/neo_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('FramedTransport over InMemoryTransport', () {
    test('ping/pong across linked transports', () async {
      final (neoRaw, modemRaw) = createInMemoryTransportPair();
      final neo = FramedTransport(neoRaw);
      final modem = FramedTransport(modemRaw);

      await neoRaw.connect();
      await modemRaw.connect();

      // Modem auto-responds to ping (same behavior as TransportRelay).
      final modemSub = modem.frames.listen((frame) async {
        if (frame.type == FrameType.ping) {
          await modem.sendFrame(NeoFrame(type: FrameType.pong, payload: _empty));
        }
      });

      final pongFuture = neo.frames.firstWhere(
        (frame) => frame.type == FrameType.pong,
      );

      await neo.sendFrame(NeoFrame(type: FrameType.ping, payload: _empty));

      final pong = await pongFuture.timeout(const Duration(seconds: 1));
      expect(pong.type, FrameType.pong);

      await modemSub.cancel();
      await neo.dispose();
      await modem.dispose();
    });

    test('data payload relay', () async {
      final (neoRaw, modemRaw) = createInMemoryTransportPair();
      final neo = FramedTransport(neoRaw);
      final modem = FramedTransport(modemRaw);

      await neoRaw.connect();
      await modemRaw.connect();

      final payload = Uint8List.fromList('hello neo'.codeUnits);
      final received = modem.frames.firstWhere((f) => f.type == FrameType.data);

      await neo.sendPayload(payload: payload);
      final frame = await received.timeout(const Duration(seconds: 1));

      expect(frame.payload, payload);

      await neo.dispose();
      await modem.dispose();
    });
  });
}

final _empty = Uint8List(0);
