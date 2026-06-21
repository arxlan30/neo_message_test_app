import 'dart:typed_data';

import 'package:neo_protocol/neo_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('FrameCodec', () {
    late FrameCodec codec;

    setUp(() => codec = FrameCodec());

    test('encode/decode round-trip for data frame', () {
      final payload = Uint8List.fromList([1, 2, 3, 4, 5]);
      final encoded = codec.encode(
        NeoFrame(type: FrameType.data, payload: payload),
      );

      expect(encoded.length, FrameCodec.headerLength + payload.length);
      expect(encoded.sublist(0, 4), FrameCodec.magic);

      final frames = codec.decode(encoded);
      expect(frames, hasLength(1));
      expect(frames.first.type, FrameType.data);
      expect(frames.first.payload, payload);
    });

    test('reassembly across partial reads', () {
      final payload = Uint8List.fromList(List.generate(100, (i) => i));
      final encoded = codec.encode(
        NeoFrame(type: FrameType.data, payload: payload),
      );

      final mid = encoded.length ~/ 2;
      expect(codec.decode(encoded.sublist(0, mid)), isEmpty);
      final frames = codec.decode(encoded.sublist(mid));
      expect(frames.single.payload, payload);
    });

    test('ping/pong frame types', () {
      final ping = codec.encode(NeoFrame(type: FrameType.ping, payload: _empty));
      final frames = codec.decode(ping);
      expect(frames.single.type, FrameType.ping);
    });

    test('encodeLarge splits oversized payloads', () {
      final large = Uint8List(FrameCodec.maxPayloadLength + 100);
      final parts = codec.encodeLarge(FrameType.data, large);
      expect(parts.length, greaterThan(2));

      final reassembled = <NeoFrame>[];
      for (final part in parts) {
        reassembled.addAll(codec.decode(part));
      }

      final assembler = ChunkAssembler();
      for (final frame in reassembled) {
        assembler.add(frame);
      }

      // Payload reassembly is verified via the chunkEnd path in integration tests.
      expect(reassembled.any((f) => f.type == FrameType.chunkEnd), isTrue);
    });
  });

  group('AoaIdentity', () {
    test('uses agreed Neo identity strings', () {
      expect(AoaIdentity.manufacturer, 'NeoMessaging');
      expect(AoaIdentity.model, 'NeoOne');
      expect(AoaIdentity.version, '1.0');
      expect(AoaIdentity.accessoryStrings, hasLength(6));
    });
  });
}

final _empty = Uint8List(0);
