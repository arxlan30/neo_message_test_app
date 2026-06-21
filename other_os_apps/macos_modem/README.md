# macOS Modem

Flutter macOS desktop app — USB **AOA host** bridging NEO to TCP upstream (same Dart UI as Android/Windows modems).

## Prerequisites

- Flutter 3.5+ with **macOS desktop** enabled
- Xcode + CocoaPods
- USB-C connection NEO → Mac

## Build & run

```bash
cd other_os_apps/macos_modem
flutter pub get
flutter run -d macos
```

Release:

```bash
flutter build macos --release
```

Output: `build/macos/Build/Products/Release/macos_modem.app`

## USB / AOA status

`macos/Runner/NeoAoaHostPlugin.swift` registers platform channels. Full **IOKit/libusb** bulk transfer is marked TODO — `connect` returns an error until implemented. TCP bridge UI and gateway testing work independently.

Entitlements include `com.apple.security.device.usb`.

## Channels

Same as Android/Windows: `neo_aoa_host/methods`, `neo_aoa_host/data`.

See [docs/AOA_ARCHITECTURE.md](../../docs/AOA_ARCHITECTURE.md).
