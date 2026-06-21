# Neo Protocol

Shared transport and framing layer for Neo One AOA messaging.

## Purpose

This package separates **USB/AOA byte transport** from **application protocol** so that:

- The NEO device app speaks framed binary over AOA
- Modem apps (Android / Windows / macOS) relay payloads to an upstream link
- The upstream link can be swapped (TCP proof-of-concept today, HTTP/REST later)

## Layout

```
packages/neo_protocol/
  lib/
    neo_protocol.dart          # Barrel export
    src/
      constants/aoa_identity.dart
      framing/                 # NEO\x01 frame codec
      transport/               # Transport, FramedTransport, InMemoryTransport
      gateway/                 # UpstreamBridge, TcpUpstreamBridge (POC)
```

## Wire format

```
[ magic 4B: NEO\x01 ] [ type 1B ] [ length 4B LE ] [ payload ]
```

| Type       | Value | Purpose                          |
|------------|-------|----------------------------------|
| ping       | 0x01  | Keep-alive                       |
| pong       | 0x02  | Keep-alive response              |
| data       | 0x10  | Application payload (opaque)     |
| chunk      | 0x12  | Large payload fragment           |
| chunkEnd   | 0x13  | End of chunked transfer          |

Payload bytes are **opaque** to this layer. The modem decides whether to forward them to TCP, HTTP, etc.

## AOA identity

Must match on NEO accessory filter and all modem host handshake code:

```
manufacturer = NeoMessaging
model        = NeoOne
version      = 1.0
```

## Key types

- `Transport` — raw byte pipe (`connect`, `send`, `receive`, `disconnect`)
- `FramedTransport` — adds encode/decode on top of `Transport`
- `UpstreamBridge` — abstract modem-side upstream (TCP/HTTP TBD)
- `TcpUpstreamBridge` — **proof-of-concept only**; forwards to a TCP server

## TODO

- [ ] Replace `TcpUpstreamBridge` with production server gateway
- [ ] Integrate native AOA on NEO (accessory) and modem (host)
- [ ] Migrate NEO ViewModels from `ApiService` to `FramedTransport`

## Tests

```bash
cd packages/neo_protocol
dart pub get
dart test
```
