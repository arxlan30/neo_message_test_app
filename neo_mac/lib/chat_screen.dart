import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:neo_mac/app_config.dart';
import 'package:neo_mac/aoa_service.dart';
import 'package:neo_mac/message.dart';
import 'package:neo_mac/packet_protocol.dart';
import 'package:open_filex/open_filex.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.role});

  final AppRole role;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final AoaService _aoa = AoaService();
  final List<ChatMessage> _messages = [];
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  StreamSubscription? _sub;
  Timer? _retryTimer;

  bool _connected = false;
  bool _connecting = false;
  late String _statusText;

  String? _receivingFileName;
  double _receiveProgress = 0;

  bool get _isHost => widget.role == AppRole.host;

  @override
  void initState() {
    super.initState();
    _statusText = _isHost ? 'Not connected' : 'Waiting for Mac USB connection';
    _aoa.init();
    _sub = _aoa.events.listen(_onAoaEvent);

    if (!_isHost) {
      _startAccessoryListen();
    }
  }

  void _startAccessoryListen() {
    _tryConnectAccessory();
    _retryTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_connected && !_connecting && mounted) {
        _tryConnectAccessory();
      }
    });
  }

  Future<void> _tryConnectAccessory() async {
    if (_connected || _connecting) return;
    setState(() {
      _connecting = true;
      _statusText = 'Waiting for Mac — plug USB cable into Mac, then tap Connect USB on Mac app';
    });
    final result = await _aoa.connectDevice();
    if (!_connected && mounted) {
      setState(() {
        _connecting = false;
        if (!_connected) _statusText = result;
      });
    }
  }

  void _onAoaEvent(AoaEvent event) {
    setState(() {
      switch (event.type) {
        case 'connected':
          _connected = true;
          _connecting = false;
          _statusText = _isHost
              ? 'Connected to Android device'
              : 'Connected to Mac via AOA USB';
          _addSystemMessage(_isHost
              ? '✅ Android device connected via USB'
              : '✅ Mac connected via AOA USB');
          break;
        case 'disconnected':
          _connected = false;
          _statusText = _isHost ? 'Device disconnected' : 'Mac disconnected';
          _addSystemMessage('⚠️ Device disconnected');
          break;
        case 'text':
          _messages.add(ChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            content: event.data as String,
            type: MessageType.text,
            sender: MessageSender.other,
            timestamp: DateTime.now(),
          ));
          break;
        case 'file_start':
          final d = event.data as Map;
          _receivingFileName = d['name'];
          _receiveProgress = 0;
          _addSystemMessage(
              '📥 Receiving file: ${d['name']} (${_formatBytes(d['size'])})');
          break;
        case 'file_progress':
          final d = event.data as Map;
          _receiveProgress = d['progress'] as double;
          break;
        case 'file_end':
          final d = event.data as Map;
          _messages.add(ChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            content: d['name'] as String,
            type: MessageType.file,
            sender: MessageSender.other,
            timestamp: DateTime.now(),
            fileSize: d['size'] as int,
            filePath: d['path'] as String,
          ));
          _receivingFileName = null;
          _receiveProgress = 0;
          break;
        case 'error':
          _statusText = 'Error: ${event.data}';
          break;
      }
    });
    _scrollToBottom();
  }

  void _addSystemMessage(String text) {
    _messages.add(ChatMessage(
      id: 'sys_${DateTime.now().microsecondsSinceEpoch}',
      content: text,
      type: MessageType.text,
      sender: MessageSender.other,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _connect() async {
    setState(() {
      _connecting = true;
      _statusText = 'Scanning for Android device...';
    });
    final result = await _aoa.connectDevice();
    if (!_connected && mounted) {
      setState(() {
        _connecting = false;
        _statusText = result;
      });
    }
  }

  Future<void> _sendText() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || !_connected) return;
    _textCtrl.clear();

    final msg = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      content: text,
      type: MessageType.text,
      sender: MessageSender.me,
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(msg));
    _scrollToBottom();
    await _aoa.sendText(text);
  }

  Future<void> _sendFile() async {
    if (!_connected) return;
    final result = await FilePicker.platform.pickFiles(allowMultiple: false);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path;
    if (path == null) return;

    final file = File(path);
    final size = await file.length();
    final name = file.uri.pathSegments.last;

    final msg = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      content: name,
      type: MessageType.file,
      sender: MessageSender.me,
      timestamp: DateTime.now(),
      fileSize: size,
      filePath: path,
    );
    setState(() => _messages.add(msg));
    _scrollToBottom();

    final ok = await _aoa.sendFile(path);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File send failed')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _sub?.cancel();
    _aoa.dispose();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C1E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C2C2E),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_isHost ? 'AOA Chat (Mac)' : 'AOA Chat (Android)',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 17)),
            Text(_statusText,
                style: TextStyle(
                    color: _connected ? Colors.greenAccent : Colors.grey,
                    fontSize: 11)),
          ],
        ),
        actions: [
          if (_receivingFileName != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.download, color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 80,
                    child: LinearProgressIndicator(
                      value: _receiveProgress,
                      color: cs.primary,
                      backgroundColor: Colors.white24,
                    ),
                  ),
                ],
              ),
            ),
          if (_isHost && !_connected && !_connecting)
            TextButton.icon(
              icon: const Icon(Icons.usb, color: Colors.white),
              label: const Text('Connect USB',
                  style: TextStyle(color: Colors.white)),
              onPressed: _connect,
            ),
          if (!_isHost && !_connected && !_connecting)
            TextButton.icon(
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Retry',
                  style: TextStyle(color: Colors.white)),
              onPressed: _tryConnectAccessory,
            ),
          if (_connecting)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)),
            ),
          if (_connected)
            IconButton(
              icon: const Icon(Icons.link_off, color: Colors.redAccent),
              tooltip: 'Disconnect',
              onPressed: () async {
                await _aoa.disconnect();
                setState(() {
                  _connected = false;
                  _statusText = 'Disconnected';
                });
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    itemCount: _messages.length,
                    itemBuilder: (ctx, i) => _buildBubble(_messages[i]),
                  ),
          ),
          _buildInputBar(cs),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isHost ? Icons.usb_rounded : Icons.phone_android,
            size: 64,
            color: Colors.grey[700],
          ),
          const SizedBox(height: 16),
          Text(
            _isHost
                ? 'Connect your Android device via USB'
                : 'Connect phone to Mac via USB cable',
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _isHost
                  ? 'Then tap "Connect USB" above'
                  : '1. Open this app on Android\n2. Plug USB into Mac\n3. On Mac app tap "Connect USB"\n\nNo internet required — AOA only',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg) {
    final isMe = msg.sender == MessageSender.me;
    final isSystem = msg.content.startsWith('✅') ||
        msg.content.startsWith('⚠️') ||
        msg.content.startsWith('📥');

    if (isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(msg.content,
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF3A3A3C),
              child: Icon(
                _isHost ? Icons.android : Icons.computer,
                size: 16,
                color: _isHost ? Colors.greenAccent : Colors.blueAccent,
              ),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color:
                    isMe ? const Color(0xFF0A84FF) : const Color(0xFF3A3A3C),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMe ? 18 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 18),
                ),
              ),
              child: msg.type == MessageType.file
                  ? _buildFileBubble(msg, isMe)
                  : _buildTextBubble(msg),
            ),
          ),
          const SizedBox(width: 8),
          if (isMe)
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF0A84FF),
              child: Icon(
                _isHost ? Icons.computer : Icons.phone_android,
                size: 16,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextBubble(ChatMessage msg) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(msg.content,
            style: const TextStyle(color: Colors.white, fontSize: 14)),
        const SizedBox(height: 4),
        Text(
          DateFormat('HH:mm').format(msg.timestamp),
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }

  Widget _buildFileBubble(ChatMessage msg, bool isMe) {
    return InkWell(
      onTap: () {
        if (msg.filePath != null) OpenFilex.open(msg.filePath!);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.attach_file, color: Colors.white70, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(msg.content,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis),
                if (msg.fileSize != null)
                  Text(_formatBytes(msg.fileSize!),
                      style: const TextStyle(
                          color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (msg.filePath != null)
            const Icon(Icons.open_in_new, color: Colors.white54, size: 14),
        ],
      ),
    );
  }

  Widget _buildInputBar(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF2C2C2E),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.attach_file, color: Colors.white70),
            tooltip: 'Send File',
            onPressed: _connected ? _sendFile : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _textCtrl,
              enabled: _connected,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: _connected
                    ? 'Type a message...'
                    : 'Connect a device first',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF3A3A3C),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onSubmitted: (_) => _sendText(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            icon: const Icon(Icons.send_rounded),
            onPressed: _connected ? _sendText : null,
            style: IconButton.styleFrom(
              backgroundColor: cs.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
