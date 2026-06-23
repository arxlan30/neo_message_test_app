import 'package:neo_messaging_app/core/connection/ios_connection_mode.dart';
import 'package:neo_messaging_app/core/connection/neo_modem_os.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists which modem/host OS the user selected for this session.
class ConnectionSession {
  ConnectionSession._();

  static const _osKey = 'neo_modem_os';
  static const _iosModeKey = 'neo_ios_connection_mode';

  static NeoModemOs? selectedOs;
  static IosConnectionMode? iosMode;

  static bool get isWindows => selectedOs == NeoModemOs.windows;

  static bool get isIos => selectedOs == NeoModemOs.ios;

  static bool get isIosDirectInternet =>
      isIos && iosMode == IosConnectionMode.usbTetherInternet;

  static bool get isIosModemIp => isIos && iosMode == IosConnectionMode.modemIp;

  static bool get isAoa => selectedOs?.usesAoa ?? false;

  /// Direct HTTP to host IP (Windows / iOS modem code) — not AOA gateway.
  static bool get usesDirectHttp => isWindows || isIosModemIp;

  /// NEO has internet (iOS USB tether) — Firestore/Storage directly, full media URLs.
  static bool get usesDirectInternet => isIosDirectInternet;

  /// Show reconnect FAB when USB/IP link to host can drop (Windows or iOS modem IP).
  static bool get showReconnectButton => isWindows || isIosModemIp;

  static String get hostUsbErrorMessage {
    switch (selectedOs) {
      case NeoModemOs.windows:
        return 'Connect your NEO device to your Windows laptop with USB-C.';
      case NeoModemOs.ios:
        return 'Connect your NEO device to your iPhone with USB-C.';
      default:
        return 'Reconnect USB to your host device.';
    }
  }

  static String get hostReconnectUsbMessage {
    switch (selectedOs) {
      case NeoModemOs.windows:
        return 'Connect NEO to your Windows laptop';
      case NeoModemOs.ios:
        return 'Connect NEO to your iPhone';
      default:
        return 'Reconnect USB to your host device';
    }
  }

  /// Call on every cold start — logout and force OS picker.
  static Future<void> resetForColdStart() async {
    StateService.currentUser = null;
    selectedOs = null;
    iosMode = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_osKey);
    await prefs.remove(_iosModeKey);
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    selectedOs = NeoModemOsX.fromStorage(prefs.getString(_osKey));
    iosMode = IosConnectionModeX.fromStorage(prefs.getString(_iosModeKey));
  }

  static Future<void> select(NeoModemOs os) async {
    selectedOs = os;
    if (os != NeoModemOs.ios) {
      iosMode = null;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_osKey, os.name);
    if (os != NeoModemOs.ios) {
      await prefs.remove(_iosModeKey);
    }
  }

  static Future<void> selectIosMode(IosConnectionMode mode) async {
    iosMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_iosModeKey, mode.name);
  }
}
