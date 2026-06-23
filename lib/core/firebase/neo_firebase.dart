import 'package:firebase_core/firebase_core.dart';
import 'package:neo_messaging_app/core/firebase/neo_firestore_config.dart';

/// Initializes Firebase for iOS USB-tether (direct internet) mode.
class NeoFirebase {
  NeoFirebase._();

  static Future<void> ensureInitialized() async {
    if (Firebase.apps.isNotEmpty) return;

    try {
      await Firebase.initializeApp();
      return;
    } catch (_) {
      // google-services.json missing or invalid — try dart-defines below.
    }

    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const messagingSenderId =
        String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');

    if (apiKey.isEmpty || appId.isEmpty || messagingSenderId.isEmpty) {
      throw StateError(
        'Firebase is not configured for direct-internet mode. '
        'Run: cd server && ./venv/bin/python fetch_google_services.py',
      );
    }

    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: messagingSenderId,
        projectId: NeoFirestoreConfig.projectId,
        storageBucket: NeoFirestoreConfig.storageBucket,
      ),
    );
  }
}
