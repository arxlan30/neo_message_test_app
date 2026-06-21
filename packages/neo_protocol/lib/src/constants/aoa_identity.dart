/// Android Open Accessory identity strings.
///
/// These values must match exactly on:
/// - NEO accessory `accessory_filter.xml`
/// - Every modem host (Android / Windows / macOS) AOA handshake
class AoaIdentity {
  AoaIdentity._();

  static const String manufacturer = 'NeoMessaging';
  static const String model = 'NeoOne';
  static const String description = 'Neo One Messaging Accessory';
  static const String version = '1.0';
  static const String uri = '';
  static const String serial = '';

  /// Ordered list sent during AOA SEND_STRING control transfers.
  static const List<String> accessoryStrings = [
    manufacturer,
    model,
    description,
    version,
    uri,
    serial,
  ];

  /// Google vendor ID after successful AOA handshake.
  static const int googleVendorId = 0x18D1;

  /// Product IDs in accessory mode (with/without ADB).
  static const int accessoryProductId = 0x2D01;
  static const int accessoryProductIdAdb = 0x2D00;
}
