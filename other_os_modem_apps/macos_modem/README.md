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
cd other_os_apps/macos_modem
./release/build_release.sh
```

This builds `macos_modem.app` and packages shareable artifacts under `build/release/`:

| File | Purpose |
|------|---------|
| `Neo-MacOS-Modem-<version>-<arch>.dmg` | Drag-to-Applications installer |
| `Neo-MacOS-Modem-<version>-<arch>.zip` | Portable `.app` archive |
| `SHA256SUMS.txt` | Checksums |
| `README.txt` | Install notes |

Manual build only:

```bash
flutter build macos --release
```

Output: `build/macos/Build/Products/Release/macos_modem.app`

## USB / AOA status

Full **IOKit AOA 2.0** host implementation (ported from `neo_mac/`):

- `macos/Runner/AoaUsbHostManager.swift` — USB enumerate, AOA handshake, bulk I/O
- `macos/Runner/NeoAoaHostPlugin.swift` — Flutter platform channels

Identity strings match `packages/neo_protocol` (`NeoMessaging` / `NeoOne` / `1.0`), same as the Android modem and NEO accessory filter.

Entitlements include `com.apple.security.device.usb`.

## Channels

Same as Android/Windows: `neo_aoa_host/methods`, `neo_aoa_host/data`.

See [docs/AOA_ARCHITECTURE.md](../../docs/AOA_ARCHITECTURE.md).
