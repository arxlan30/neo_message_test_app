/// Host OS the user connects NEO to (modem / laptop).
enum NeoModemOs {
  windows,
  android,
  macos,
  ios,
}

extension NeoModemOsX on NeoModemOs {
  String get label {
    switch (this) {
      case NeoModemOs.windows:
        return 'Windows';
      case NeoModemOs.android:
        return 'Android';
      case NeoModemOs.macos:
        return 'macOS';
      case NeoModemOs.ios:
        return 'iOS';
    }
  }

  bool get usesAoa =>
      this == NeoModemOs.android || this == NeoModemOs.macos;

  bool get usesWindowsIp => this == NeoModemOs.windows;

  static NeoModemOs? fromStorage(String? value) {
    if (value == null) return null;
    for (final os in NeoModemOs.values) {
      if (os.name == value) return os;
    }
    return null;
  }
}
