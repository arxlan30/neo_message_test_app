# Neo TCP Gateway (POC)

Python proof-of-concept server for modem bridge testing. Speaks **GatewayEnvelope** JSON over TCP.

## Run

```bash
# From repo root (Python 3.8+ required, no extra packages)
python docs/tools/tcp_gateway_server.py --host 0.0.0.0 --port 8008
```

On Windows PowerShell:

```powershell
python docs\tools\tcp_gateway_server.py --host 0.0.0.0 --port 8008
```

Find your laptop LAN IP (`ipconfig` / `ifconfig`) and enter it in the modem app TCP host field.

## What it handles

| Path | Purpose |
|------|---------|
| `/send` | Login (`neo_id`, `pin`) → mock user map |
| `/chat` | Conversations, contacts, messages |
| `/uploadChat` | Media upload ack |
| `/media` | Returns tiny PNG (base64) |
| `/receive` | Empty response |

Non-JSON bytes are **echoed** (raw AOA test mode).

## TODO

Replace with production backend server when API is defined.
