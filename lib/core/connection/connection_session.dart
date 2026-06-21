import 'package:neo_messaging_app/core/connection/neo_modem_os.dart';
import 'package:neo_messaging_app/services/state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists which modem/host OS the user selected for this session.
class ConnectionSession {
  ConnectionSession._();

  static const _osKey = 'neo_modem_os';

  static NeoModemOs? selectedOs;

  static bool get isWindows => selectedOs == NeoModemOs.windows;

  static bool get isAoa => selectedOs?.usesAoa ?? false;

  static bool get showWindowsReconnectButton => isWindows;

  /// Call on every cold start — logout and force OS picker.
  static Future<void> resetForColdStart() async {
    StateService.currentUser = null;
    selectedOs = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_osKey);
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    selectedOs = NeoModemOsX.fromStorage(prefs.getString(_osKey));
  }

  static Future<void> select(NeoModemOs os) async {
    selectedOs = os;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_osKey, os.name);
  }
}
