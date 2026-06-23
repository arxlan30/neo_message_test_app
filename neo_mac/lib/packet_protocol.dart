/// Shared wire protocol between macOS host and Android accessory.

class PacketType {
  static const int text = 0x01;
  static const int fileStart = 0x02;
  static const int fileChunk = 0x03;
  static const int fileEnd = 0x04;
  static const int heartbeat = 0x05;
  static const int ack = 0x06;
}

class AoaEvent {
  final String type;
  final dynamic data;
  AoaEvent(this.type, this.data);
}
