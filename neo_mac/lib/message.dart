// lib/models/message.dart
// Shared message model for AOA Chat

enum MessageType { text, file }
enum MessageSender { me, other }

class ChatMessage {
  final String id;
  final String content;       // text content or file name
  final MessageType type;
  final MessageSender sender;
  final DateTime timestamp;
  final int? fileSize;        // bytes, for file messages
  final String? filePath;     // local path after received/sent

  ChatMessage({
    required this.id,
    required this.content,
    required this.type,
    required this.sender,
    required this.timestamp,
    this.fileSize,
    this.filePath,
  });

// Wire protocol: prefix byte + payload
// 0x01 = text message   → UTF-8 string
// 0x02 = file start     → JSON header {name, size}
// 0x03 = file chunk     → raw bytes
// 0x04 = file end       → empty (signals transfer done)
// 0x05 = heartbeat      → empty
}