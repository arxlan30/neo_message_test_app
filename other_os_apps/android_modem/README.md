# Android Modem

Flutter Android app — USB **AOA host** that bridges NEO device traffic to a TCP upstream server.

## Prerequisites

- Flutter 3.5+ with Android SDK
- Android phone/tablet with **USB host (OTG)** support
- USB-C cable: NEO (accessory) → modem phone (host)

## Build & run

```bash
cd other_os_apps/android_modem
flutter pub get
flutter run
```

## Usage

1. Start TCP gateway on laptop: `python docs/tools/tcp_gateway_server.py --port 8008`
2. Connect NEO to modem phone via USB
3. Open modem app → set TCP host to laptop IP → **Start bridge**
4. Enable **Neo frame protocol** for chat (default ON)

## Native code

`android/app/src/main/kotlin/com/neo/modem/android_modem/MainActivity.kt` — full AOA handshake + bulk I/O.

## Channels

- `neo_aoa_host/methods`
- `neo_aoa_host/data`

See [docs/AOA_ARCHITECTURE.md](../../docs/AOA_ARCHITECTURE.md).
