import 'dart:async';

import 'dart:convert';

import 'dart:typed_data';



import 'package:flutter/material.dart';

import 'package:neo_messaging_app/services/api_service.dart';

import 'package:neo_protocol/neo_protocol.dart';

import 'package:neo_messaging_app/transport/neo_transport_service.dart';



/// Debug screen — send/receive raw or framed messages over AOA.

class AoaTestScreen extends StatefulWidget {

  const AoaTestScreen({super.key});



  @override

  State<AoaTestScreen> createState() => _AoaTestScreenState();

}



class _AoaTestScreenState extends State<AoaTestScreen> {

  final _service = NeoTransportService();

  final _textController = TextEditingController();

  final _log = <String>[];



  TransportState _state = TransportState.disconnected;

  bool _useFraming = true;

  StreamSubscription<TransportState>? _stateSub;

  StreamSubscription<NeoFrame>? _frameSub;

  StreamSubscription<Uint8List>? _rawSub;



  @override

  void initState() {

    super.initState();

    _connect();

  }



  Future<void> _connect() async {

    _stateSub = _service.rawTransport.connectionState.listen((s) {

      setState(() => _state = s);

      _addLog('State: ${s.name}');

    });



    await _service.rawTransport.connect();



    if (_useFraming) {

      _frameSub = _service.framedTransport.frames.listen((frame) {

        final text = frame.type == FrameType.data

            ? _tryDecodeUtf8(frame.payload)

            : frame.type.name;

        _addLog('RX frame [${frame.type.name}]: $text');

      });

    } else {

      _rawSub = _service.rawTransport.receive.listen((data) {

        _addLog('RX raw (${data.length}B): ${_tryDecodeUtf8(data)}');

      });

    }

  }



  String _tryDecodeUtf8(Uint8List data) {

    try {

      return utf8.decode(data);

    } catch (_) {

      return data.map((b) => b.toRadixString(16).padLeft(2, '0')).take(32).join(' ');

    }

  }



  void _addLog(String msg) {

    setState(() {

      _log.insert(0, '${DateTime.now().toIso8601String().substring(11, 19)} $msg');

      if (_log.length > 100) _log.removeLast();

    });

  }



  Future<void> _send() async {

    final text = _textController.text;

    if (text.isEmpty) return;



    final bytes = Uint8List.fromList(utf8.encode(text));

    try {

      if (_useFraming) {

        await _service.framedTransport.sendPayload(payload: bytes);

        _addLog('TX framed data (${bytes.length}B) — needs modem bridge for RX');

      } else {

        await _service.rawTransport.send(bytes);

        _addLog('TX raw (${bytes.length}B)');

      }

      _textController.clear();

    } catch (e) {

      _addLog('Send error: $e');

    }

  }



  Future<void> _ping() async {

    try {

      final ok = await _service.gateway.ping();

      _addLog('USB ping: ${ok ? "pong (modem local)" : "timeout"}');

    } catch (e) {

      _addLog('Ping error: $e');

    }

  }



  Future<void> _probeServer() async {

    try {

      final ok = await _service.gateway.probeServer();

      _addLog(

        ok

            ? 'Server probe OK (/health round-trip via modem)'

            : 'Server probe FAILED — Start bridge on modem + check TCP server',

      );

    } catch (e) {

      _addLog('Server probe error: $e');

    }

  }



  Future<void> _checkApiPath() async {

    try {

      final usb = await ApiService.isUsbLinked();

      final server = await ApiService.isConnectionAvailable();

      _addLog('ApiService USB=$usb server=$server');

    } catch (e) {

      _addLog('ApiService check error: $e');

    }

  }



  @override

  void dispose() {

    _stateSub?.cancel();

    _frameSub?.cancel();

    _rawSub?.cancel();

    _textController.dispose();

    super.dispose();

  }



  @override

  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(title: const Text('AOA Test')),

      body: Padding(

        padding: const EdgeInsets.all(12),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [

            Text('AOA: ${_state.name}', style: const TextStyle(fontWeight: FontWeight.bold)),

            const Text(

              'Ping = USB only. Server probe = full path to TCP server. '

              'TX data frames need modem bridge running to get RX.',

              style: TextStyle(fontSize: 11, color: Colors.grey),

            ),

            SwitchListTile(

              title: const Text('Neo frame protocol'),

              value: _useFraming,

              onChanged: null,

              subtitle: const Text('Restart screen to toggle'),

            ),

            Row(

              children: [

                Expanded(

                  child: TextField(

                    controller: _textController,

                    decoration: const InputDecoration(

                      labelText: 'Message',

                      border: OutlineInputBorder(),

                    ),

                  ),

                ),

                IconButton(onPressed: _send, icon: const Icon(Icons.send)),

                IconButton(onPressed: _ping, icon: const Icon(Icons.network_ping)),

              ],

            ),

            Row(

              children: [

                Expanded(

                  child: OutlinedButton(

                    onPressed: _probeServer,

                    child: const Text('Probe server (/health)'),

                  ),

                ),

                const SizedBox(width: 8),

                Expanded(

                  child: OutlinedButton(

                    onPressed: _checkApiPath,

                    child: const Text('Check ApiService'),

                  ),

                ),

              ],

            ),

            const Text('Log', style: TextStyle(fontWeight: FontWeight.w600)),

            Expanded(

              child: ListView.builder(

                itemCount: _log.length,

                itemBuilder: (_, i) => Text(_log[i], style: const TextStyle(fontSize: 11)),

              ),

            ),

          ],

        ),

      ),

    );

  }

}

