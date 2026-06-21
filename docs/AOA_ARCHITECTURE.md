# Neo One — AOA Messaging Architecture & Test Guide

Complete reference for the Neo One USB/AOA communication stack, modem apps, and end-to-end testing.

---

## Table of contents

1. [System overview](#1-system-overview)
2. [Repository layout](#2-repository-layout)
3. [Protocol layers](#3-protocol-layers)
4. [AOA handshake](#4-aoa-handshake)
5. [Message framing (NEO\\x01)](#5-message-framing-neox01)
6. [Gateway envelopes (chat/login)](#6-gateway-envelopes-chatlogin)
7. [Platform apps](#7-platform-apps)
8. [TCP gateway server (POC)](#8-tcp-gateway-server-poc)
9. [End-to-end test procedures](#9-end-to-end-test-procedures)
10. [Build & run commands](#10-build--run-commands)
11. [Troubleshooting](#11-troubleshooting)
12. [Roadmap & TODOs](#12-roadmap--todos)

---

## 1. System overview

Neo One has **no Wi‑Fi / mobile data**. Communication is **USB Type‑C only**, using **Android Open Accessory (AOA)** — not USB tethering or IP addresses.

```
┌──────────────────── NEO DEVICE ────────────────────┐
│  Chat UI / ViewModels                               │
│       ↓                                             │
│  ApiService → NeoCommunicationGateway               │
│       ↓                                             │
│  GatewayClient → FramedTransport                    │
│       ↓                                             │
│  AoaAccessoryTransport (Kotlin UsbAccessory)        │
└──────────────────────┬─────────────────────────────┘
                       │ USB AOA bulk
┌──────────────────────▼─────────────────────────────┐
│  MODEM HOST (Android / Windows / macOS app)        │
│  AoaHostTransport → FramedTransport (optional)     │
│       ↓                                             │
│  TcpUpstreamBridge → TCP socket                     │
└──────────────────────┬─────────────────────────────┘
                       │ Wi‑Fi / LAN (modem has network)
┌──────────────────────▼─────────────────────────────┐
│  TCP GATEWAY SERVER (laptop POC)                   │
│  docs/tools/tcp_gateway_server.py                  │
│  TODO: production backend                          │
└────────────────────────────────────────────────────┘
```

**Roles**

| Device | Role | Native API |
|--------|------|------------|
| NEO | USB **accessory** | `UsbManager.openAccessory()` |
| Modem | USB **host** | AOA control transfers + bulk IN/OUT |
| Laptop | TCP **upstream** | Python POC (future: REST API) |

---

## 2. Repository layout

```
neo_message_app_test/
├── lib/                          # NEO messaging app
│   ├── gateway/                  # NeoCommunicationGateway
│   ├── transport/                # AoaAccessoryTransport
│   ├── features/aoa/             # AOA test screen
│   └── services/api_service.dart # Facade → gateway
├── packages/neo_protocol/        # Shared framing + gateway
├── docs/
│   ├── AOA_ARCHITECTURE.md       # This file
│   └── tools/
│       ├── tcp_gateway_server.py # POC upstream server
│       └── README.md
└── other_os_apps/
    ├── android_modem/            # ✅ Full AOA host (Kotlin)
    ├── windows_modem/            # ✅ AOA host (libusb + WinUSB)
    └── macos_modem/              # ⚠️ AOA stub (IOKit TODO)
```

---

## 3. Protocol layers

| Layer | Package / path | Responsibility |
|-------|----------------|----------------|
| UI | `lib/features/` | Chat, contacts, login |
| Gateway | `lib/gateway/` | Login, chat, media via envelopes |
| Framing | `neo_protocol` | `NEO\x01` frames over USB |
| Transport | `lib/transport/` | Platform channels ↔ native USB |
| Native | `android/.../MainActivity.kt` | AOA accessory I/O |

Modem apps mirror the transport + framing layers on the **host** side.

---

## 4. AOA handshake

Performed by the **modem host only** (not NEO).

| Step | Control request | Value |
|------|-----------------|-------|
| 1 | `GET_PROTOCOL` | 51 |
| 2 | `SEND_STRING` × 6 | See identity below |
| 3 | `START_ACCESSORY` | 53 |

**Identity strings** (must match on NEO + all modems):

```
manufacturer = NeoMessaging
model        = NeoOne
description  = Neo One Messaging Accessory
version      = 1.0
```

After handshake, device re-enumerates as Google **VID `0x18D1`**, PID **`0x2D00`** / **`0x2D01`**.

NEO waits for `ACTION_USB_ACCESSORY_ATTACHED` and opens `ParcelFileDescriptor`.

---

## 5. Message framing (NEO\\x01)

Binary wire format between NEO and modem:

```
[ magic 4B: 4E 45 4F 01 ] [ type 1B ] [ length 4B LE ] [ payload ]
```

| Type | Value | Use |
|------|-------|-----|
| ping | 0x01 | Keep-alive |
| pong | 0x02 | Keep-alive reply |
| data | 0x10 | App payload (gateway JSON) |
| chunk | 0x12 | Large payload fragment |
| chunkEnd | 0x13 | End of chunked transfer |

**Modem app toggle**

- **Neo frame protocol ON** (default): encode/decode frames on USB; TCP sees raw JSON envelopes inside `data` payloads.
- **Neo frame protocol OFF**: raw byte passthrough (AOA test / echo only).

---

## 6. Gateway envelopes (chat/login)

Inside `FrameType.data`, chat uses JSON **GatewayEnvelope**:

```json
{
  "id": "neo-1-1710000000",
  "path": "/chat",
  "method": "POST",
  "jsonBody": { "request_type": "get", "data_type": "conversation", ... }
}
```

Response:

```json
{
  "id": "neo-1-1710000000",
  "path": "/chat",
  "statusCode": 200,
  "textBody": "[...]"
}
```

Paths (aligned with legacy IP API for migration):

| Path | Purpose |
|------|---------|
| `/send` | Login |
| `/chat` | Conversations, messages, contacts |
| `/uploadChat` | Media upload (base64 in JSON) |
| `/media` | Media fetch (base64 response) |

Defined in `packages/neo_protocol/lib/src/gateway/gateway_envelope.dart`.

---

## 7. Platform apps

### NEO messaging app (accessory)

| Item | Value |
|------|-------|
| Path | repo root |
| Entry | `ConnectScreen` → AOA connect → login → chat |
| Native | `android/.../com/message/neo/MainActivity.kt` |
| Channels | `neo_aoa/methods`, `neo_aoa/data` |
| Filter | `res/xml/accessory_filter.xml` |
| Debug | Connect screen → **AOA test / debug** |

```bash
flutter pub get
flutter run
```

### Android modem (recommended for USB testing)

| Item | Value |
|------|-------|
| Path | `other_os_apps/android_modem` |
| Native | Full AOA host Kotlin |
| Requires | USB OTG host phone |

```bash
cd other_os_apps/android_modem
flutter pub get
flutter run
```

### Windows modem

| Item | Value |
|------|-------|
| Path | `other_os_apps/windows_modem` |
| Native | C++ plugin `windows/neo_aoa_host/` |
| USB | Requires `libusb-1.0.dll` (see windows_modem README) |

```powershell
cd other_os_apps\windows_modem
flutter pub get
flutter run -d windows
```

### macOS modem

| Item | Value |
|------|-------|
| Path | `other_os_apps/macos_modem` |
| Native | Swift `NeoAoaHostPlugin.swift` |
| USB | IOKit/libusb TODO |

```bash
cd other_os_apps/macos_modem
flutter pub get
flutter run -d macos
```

All modems share:

- Platform channels: `neo_aoa_host/methods`, `neo_aoa_host/data`
- Dart: `ModemBridge`, `AoaHostTransport`
- Dependency: `packages/neo_protocol`

---

## 8. Servers

### Production server (Firebase) — use this for real login/chat

**Location:** `server/`

Real HTTP API on port **8080** connected to Firebase project `neoone-d3486`.

```powershell
cd server
.\run.ps1
```

Full step-by-step: **`server/README.md`**

The modem app forwards to `http://<laptop-ip>:8080` — it contains **no business logic**.

### TCP gateway server (POC — dev only)

**Location:** `docs/tools/tcp_gateway_server.py`

No dependencies beyond Python 3.8+.

```bash
python docs/tools/tcp_gateway_server.py --host 0.0.0.0 --port 8008
```

Returns **dummy data** for USB pipe testing. On the modem app, enable **Use TCP dev POC server**.

---

## 9. End-to-end test procedures

### Test A — AOA link only (no TCP)

1. Connect NEO → **Android modem** phone (USB OTG)
2. Run NEO app → **AOA test / debug**
3. Run modem app (bridge **not** required for link status)
4. Confirm NEO connect screen banner: **AOA connected**
5. Send test message from AOA test screen (framed mode)

### Test B — Raw TCP echo

1. Start gateway: `python docs/tools/tcp_gateway_server.py --port 8008`
2. Modem app: TCP host = laptop IP, port `8008`
3. Modem: **Neo frame protocol OFF**
4. Start bridge
5. NEO AOA test screen: send text → should echo in server log

### Test C — Full chat/login (gateway)

1. Start `tcp_gateway_server.py` on laptop
2. Modem: **Neo frame protocol ON** (default)
3. TCP host = laptop LAN IP, port `8008` → Start bridge
4. NEO app → **Connect via AOA**
5. Login with any credentials (POC accepts all)
6. Chat list / send message (POC stores messages in memory)

### Test D — Windows/macOS modem

Same as Test C, but run `windows_modem` or `macos_modem` on the host PC.

**Note:** Desktop USB AOA requires libusb/IOKit completion. Until then, use **Android modem** for real USB tests; use desktop modems for TCP/UI validation with simulated disconnect.

### Network checklist

| Check | How |
|-------|-----|
| Laptop IP | `ipconfig` (Windows) / `ifconfig` (macOS/Linux) |
| Same network | Modem device must reach laptop on LAN |
| Firewall | Allow inbound TCP **8008** on laptop |
| TCP reachable | `Test-NetConnection laptop_ip -Port 8008` (PowerShell) |

---

## 10. Build & run commands

### Shared protocol tests

```bash
cd packages/neo_protocol
dart pub get
dart test
```

### NEO app (accessory)

```bash
flutter pub get
flutter run
```

### Android modem

```bash
cd other_os_apps/android_modem
flutter pub get
flutter run
```

### Windows modem

```powershell
cd other_os_apps\windows_modem
flutter pub get
flutter run -d windows
# Release: flutter build windows --release
```

### macOS modem

```bash
cd other_os_apps/macos_modem
flutter pub get
flutter run -d macos
# Release: flutter build macos --release
```

### TCP gateway

```bash
python docs/tools/tcp_gateway_server.py --host 0.0.0.0 --port 8008
```

---

## 11. Troubleshooting

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| AOA stays "waiting" | Cable/host doesn't support OTG | Use Android phone as host, not NEO |
| AOA disconnects immediately | Identity mismatch | Verify `NeoMessaging`/`NeoOne`/`1.0` in filter + host |
| TCP upstream failed | Wrong IP / firewall | Check laptop IP, open port 8008 |
| Login returns false | Gateway not running / framing off | Start `tcp_gateway_server.py`, enable framing on modem |
| Chat empty responses | POC server reset | Restart gateway script |
| Windows USB error | libusb not installed | Copy `libusb-1.0.dll` next to exe (see windows README) |
| macOS USB error | IOKit not implemented | Use Android modem for USB until plugin completed |

**Logs**

- Modem app: on-screen log panel
- NEO: AOA test screen log
- Gateway server: terminal stdout
- Android: `adb logcat -s NeoAoaHost NeoAoaAccessory`

---

## 12. Roadmap & TODOs

| Item | Status |
|------|--------|
| `neo_protocol` package | ✅ Done |
| NEO AOA accessory (Kotlin) | ✅ Done |
| Android modem AOA host | ✅ Done |
| Chat migrated off IP | ✅ Done |
| AOA test screen | ✅ Done |
| TCP gateway POC script | ✅ Done |
| Windows modem app + stub | ✅ Done |
| macOS modem app + stub | ✅ Done |
| Windows libusb bulk I/O | ✅ Done (WinUSB/Zadig required) |
| macOS IOKit bulk I/O | 🔲 TODO |
| Production backend API | 🔲 TODO |

Search codebase for `TODO(backend)` and `TODO(aoa-native)` for remaining work.

---

## Quick reference — platform channels

| App | Method channel | Event channel |
|-----|----------------|---------------|
| NEO (accessory) | `neo_aoa/methods` | `neo_aoa/data` |
| Modem (host) | `neo_aoa_host/methods` | `neo_aoa_host/data` |

**Method calls (both sides):** `connect`, `sendData`, `disconnect`

**Callbacks (host):** `onAccessoryConnected`, `onAccessoryDisconnected`

**Callbacks (accessory):** `onConnected`, `onDisconnected`

---

*Last updated: reflects AOA migration — IP/tethering removed from chat path.*
