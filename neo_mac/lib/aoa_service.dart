import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:neo_mac/packet_protocol.dart';
import 'package:path_provider/path_provider.dart';

/// Flutter bridge to native AOA USB on macOS (host) and Android (accessory).
/// Both platforms use the same method/event channel names.
class AoaService {
  static const _channel = MethodChannel('com.example.aoa_chat/usb');
  static const _eventChannel = EventChannel('com.example.aoa_chat/usb_events');

  final _eventController = StreamController<AoaEvent>.broadcast();
  Stream<AoaEvent> get events => _eventController.stream;

  String? _incomingFileName;
  int _incomingFileSize = 0;
  List<int> _incomingFileBytes = [];

  bool _connected = false;
  bool get isConnected => _connected;

  StreamSubscription? _nativeSub;

  void init() {
    _nativeSub = _eventChannel
        .receiveBroadcastStream()
        .listen(_handleNativeEvent, onError: _handleNativeError);
  }

  void _handleNativeEvent(dynamic raw) {
    if (raw is! Map) return;
    final type = raw['type'] as String? ?? '';
    final data = raw['data'];

    switch (type) {
      case 'connected':
        _connected = true;
        _eventController.add(AoaEvent('connected', null));
        break;
      case 'disconnected':
        _connected = false;
        _eventController.add(AoaEvent('disconnected', null));
        break;
      case 'data':
        if (data is Uint8List && data.isNotEmpty) {
          _parsePacket(data);
        }
        break;
      case 'error':
        _eventController.add(AoaEvent('error', data));
        break;
    }
  }

  void _handleNativeError(dynamic err) {
    _eventController.add(AoaEvent('error', err.toString()));
  }

  void _parsePacket(Uint8List packet) {
    final packetType = packet[0];
    final payload = packet.sublist(1);

    switch (packetType) {
      case PacketType.text:
        _eventController.add(AoaEvent('text', utf8.decode(payload)));
        break;
      case PacketType.fileStart:
        final header = jsonDecode(utf8.decode(payload)) as Map;
        _incomingFileName = header['name'] as String;
        _incomingFileSize = header['size'] as int;
        _incomingFileBytes = [];
        _eventController.add(AoaEvent('file_start', {
          'name': _incomingFileName,
          'size': _incomingFileSize,
        }));
        break;
      case PacketType.fileChunk:
        _incomingFileBytes.addAll(payload);
        final progress = _incomingFileBytes.length / _incomingFileSize;
        _eventController.add(AoaEvent('file_progress', {
          'name': _incomingFileName,
          'progress': progress.clamp(0.0, 1.0),
        }));
        break;
      case PacketType.fileEnd:
        _saveReceivedFile();
        break;
      case PacketType.heartbeat:
        break;
    }
  }

  Future<void> _saveReceivedFile() async {
    try {
      final dir = Platform.isMacOS
          ? (await getDownloadsDirectory() ??
              await getApplicationDocumentsDirectory())
          : await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/$_incomingFileName';
      await File(filePath).writeAsBytes(_incomingFileBytes);
      _eventController.add(AoaEvent('file_end', {
        'name': _incomingFileName,
        'path': filePath,
        'size': _incomingFileBytes.length,
      }));
    } catch (e) {
      _eventController.add(AoaEvent('error', 'Failed to save file: $e'));
    } finally {
      _incomingFileName = null;
      _incomingFileSize = 0;
      _incomingFileBytes = [];
    }
  }

  Future<bool> sendText(String text) async {
    try {
      final payload = utf8.encode(text);
      final packet = Uint8List(1 + payload.length);
      packet[0] = PacketType.text;
      packet.setRange(1, packet.length, payload);
      return await _sendRaw(packet);
    } catch (_) {
      return false;
    }
  }

  Future<bool> sendFile(String filePath) async {
    const chunkSize = 16 * 1024;
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final fileName = file.uri.pathSegments.last;

      final header = jsonEncode({'name': fileName, 'size': bytes.length});
      final headerBytes = utf8.encode(header);
      final startPacket = Uint8List(1 + headerBytes.length);
      startPacket[0] = PacketType.fileStart;
      startPacket.setRange(1, startPacket.length, headerBytes);
      if (!await _sendRaw(startPacket)) return false;

      int offset = 0;
      while (offset < bytes.length) {
        final end = (offset + chunkSize).clamp(0, bytes.length);
        final chunk = bytes.sublist(offset, end);
        final chunkPacket = Uint8List(1 + chunk.length);
        chunkPacket[0] = PacketType.fileChunk;
        chunkPacket.setRange(1, chunkPacket.length, chunk);
        if (!await _sendRaw(chunkPacket)) return false;
        offset = end;
        await Future.delayed(const Duration(milliseconds: 5));
      }

      final endPacket = Uint8List(1);
      endPacket[0] = PacketType.fileEnd;
      return await _sendRaw(endPacket);
    } catch (e) {
      _eventController.add(AoaEvent('error', 'Send file error: $e'));
      return false;
    }
  }

  Future<bool> _sendRaw(Uint8List data) async {
    try {
      final result = await _channel.invokeMethod<bool>('sendData', {
        'data': data,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<String> connectDevice() async {
    try {
      final result = await _channel.invokeMethod<String>('connectDevice');
      return result ?? 'Unknown result';
    } on PlatformException catch (e) {
      return 'Error: ${e.message}';
    }
  }

  Future<void> disconnect() async {
    try {
      await _channel.invokeMethod('disconnect');
    } catch (_) {}
    _connected = false;
  }

  void dispose() {
    _nativeSub?.cancel();
    _eventController.close();
  }
}
