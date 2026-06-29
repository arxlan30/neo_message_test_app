import 'dart:async';

import 'package:flutter/material.dart';
import 'package:neo_protocol/neo_protocol.dart';

import 'transport/aoa_host_transport.dart';

void main() {
  runApp(const AndroidModemApp());
}

class AndroidModemApp extends StatelessWidget {
  const AndroidModemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neo Android Modem',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const ModemHomePage(),
    );
  }
}

class ModemHomePage extends StatefulWidget {
  const ModemHomePage({super.key});

  @override
  State<ModemHomePage> createState() => _ModemHomePageState();
}

class _ModemHomePageState extends State<ModemHomePage> {
  final _serverUrlController =
      TextEditingController(text: 'http://192.168.100.6:8080');
  final _hostController = TextEditingController(text: '192.168.100.6');
  final _portController = TextEditingController(text: '8008');

  ModemBridge? _bridge;
  TransportState _aoaState = TransportState.disconnected;
  bool _upstreamConnected = false;
  bool _useFraming = true;
  bool _useTcpPoc = false;
  final List<String> _logs = [];

  StreamSubscription<TransportState>? _aoaSub;

  @override
  void initState() {
    super.initState();
    _initBridge();
  }

  Future<void> _initBridge() async {
    _bridge = _createBridge();
    _bridge!.onLog = _onLog;
    _aoaSub = _bridge!.transport.connectionState.listen((state) {
      setState(() => _aoaState = state);
    });
    await _bridge!.startListening();
  }

  ModemBridge _createBridge() {
    if (_useTcpPoc) {
      return ModemBridge(
        upstreamMode: ModemUpstreamMode.tcpPoc,
        host: _hostController.text.trim(),
        port: int.tryParse(_portController.text.trim()) ?? 8008,
        transport: AoaHostTransport(),
        useFraming: _useFraming,
      );
    }
    return ModemBridge(
      upstreamMode: ModemUpstreamMode.http,
      serverBaseUrl: _serverUrlController.text.trim(),
      transport: AoaHostTransport(),
      useFraming: _useFraming,
    );
  }

  void _onLog(String msg) {
    setState(() {
      _logs.insert(0, msg);
      if (_logs.length > 80) _logs.removeLast();
    });
  }

  @override
  void dispose() {
    _aoaSub?.cancel();
    _serverUrlController.dispose();
    _hostController.dispose();
    _portController.dispose();
    unawaited(_bridge?.dispose());
    super.dispose();
  }

  Future<void> _startBridge() async {
    await _bridge?.dispose();
    _bridge = _createBridge();
    _bridge!.onLog = _onLog;
    _aoaSub?.cancel();
    _aoaSub = _bridge!.transport.connectionState.listen((state) {
      setState(() => _aoaState = state);
    });

    try {
      await _bridge!.startBridge();
      setState(() => _upstreamConnected = _bridge!.upstreamConnected);
    } catch (e) {
      setState(() {
        _logs.insert(0, 'Error: $e');
        _upstreamConnected = false;
      });
    }
  }

  Future<void> _stopBridge() async {
    await _bridge?.stop();
    setState(() => _upstreamConnected = false);
  }

  @override
  Widget build(BuildContext context) {
    final bridgeWarning =
        _aoaState == TransportState.connected && !_upstreamConnected;

    return Scaffold(
      appBar: AppBar(title: const Text('Neo Android Modem')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusRow(label: 'AOA', value: _aoaState.name),
            _StatusRow(
              label: 'Server',
              value: _upstreamConnected ? 'bridging' : 'not bridging',
            ),
            if (bridgeWarning)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'NEO is on USB but bridge is OFF — login/chat will fail until you tap Start bridge.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            const SizedBox(height: 8),
            if (!_useTcpPoc)
              TextField(
                controller: _serverUrlController,
                decoration: const InputDecoration(
                  labelText: 'Neo server URL (production HTTP API)',
                  hintText: 'http://192.168.x.x:8080',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.url,
              ),
            if (_useTcpPoc) ...[
              TextField(
                controller: _hostController,
                decoration: const InputDecoration(
                  labelText: 'TCP host (dev POC only)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _portController,
                decoration: const InputDecoration(
                  labelText: 'TCP port',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
            SwitchListTile(
              title: const Text('Use TCP dev POC server'),
              subtitle: const Text(
                'Off = real Neo HTTP server (/send, /chat). '
                'On = tcp_gateway_server.py dummy data.',
              ),
              value: _useTcpPoc,
              onChanged: _upstreamConnected
                  ? null
                  : (v) => setState(() => _useTcpPoc = v),
            ),
            SwitchListTile(
              title: const Text('Neo frame protocol'),
              subtitle: const Text(
                'Required for NEO app login/chat (NEO\\x01 + gateway JSON).',
              ),
              value: _useFraming,
              onChanged: _upstreamConnected
                  ? null
                  : (v) => setState(() => _useFraming = v),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _startBridge,
                    child: const Text('Start bridge'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _stopBridge,
                    child: const Text('Stop'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Log', style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(
              child: ListView.builder(
                itemCount: _logs.length,
                itemBuilder: (_, i) => Text(
                  _logs[i],
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const Text(
              'NEO phone → this phone (USB OTG) → internet → your Neo server.\n'
              'Set server URL to the same address you used before AOA (port 8080).',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
