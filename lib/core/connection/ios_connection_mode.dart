/// How NEO talks to the backend when the host is an iPhone.
enum IosConnectionMode {
  /// NEO uses internet from iPhone USB tethering; HTTP goes straight to the Neo server.
  usbTetherInternet,

  /// NEO uses the iPhone modem app IP / connection code (same flow as Windows).
  modemIp,
}

extension IosConnectionModeX on IosConnectionMode {
  static IosConnectionMode? fromStorage(String? value) {
    if (value == null) return null;
    for (final mode in IosConnectionMode.values) {
      if (mode.name == value) return mode;
    }
    return null;
  }
}
