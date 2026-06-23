/// Which side of the AOA USB chat this build runs as.
///
/// - [host]: macOS app — scans for Android, performs AOA handshake, hosts chat.
/// - [accessory]: Android app — waits for Mac USB connection in AOA mode.
enum AppRole {
  host,
  accessory,
}
