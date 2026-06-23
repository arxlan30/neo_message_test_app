# Neo One Messaging App

Flutter messaging app for the **Neo One** device. Connects to the internet through a **host device** (Windows laptop, Android phone, or macOS) over USB, then talks to a **backend server** (Firebase + Supabase).

**GitHub:** https://github.com/arxlan30/neo_message_test_app

---

## What this repo contains

| Part | Folder | Purpose |
|------|--------|---------|
| **NEO app** | repo root (`lib/`) | Main Flutter app on the Neo phone |
| **Backend server** | `server/` | Python API → Firebase Firestore + Supabase Storage |
| **Android modem** | `other_os_apps/android_modem/` | USB OTG bridge (Neo → internet) |
| **macOS modem** | `other_os_apps/macos_modem/` | Same bridge for macOS |
| **Shared protocol** | `packages/neo_protocol/` | AOA framing + gateway envelopes |
| **Dev TCP POC** | `docs/tools/tcp_gateway_server.py` | Dummy server for pipe testing only |

Windows uses your **existing Windows modem app** (IP-based, not in this repo).

---

## Architecture

```
Neo phone (this Flutter app)
    ↓ USB
Host device (Windows / Android / macOS modem)
    ↓ Wi‑Fi or mobile data
Laptop server (server/run.bat on port 8080)
    ↓
Firebase (users, chats) + Supabase (media files)
```

On app launch you pick the host OS:

- **Windows** → connection code + USB to laptop (IP `:8080`)
- **Android / macOS** → AOA USB to modem phone → server URL
- **iOS** → USB tether (direct Firestore/internet) or iPhone modem IP (same as Windows)

---

## Quick start

### 1. Backend server (laptop)

```powershell
cd server
.\run.bat
```

One-time setup: Python 3.10+, `server/firebase-service-account.json`, Supabase keys in `server/.env`.  
Full guide: **[server/README.md](server/README.md)**

### 2. NEO Flutter app

```powershell
fvm flutter pub get
fvm flutter run
```

Pick your host OS on the first screen, connect, then login.

### 3. Android modem (for Android/macOS path)

```powershell
cd other_os_apps/android_modem
fvm flutter pub get
fvm flutter run
```

- Server URL: `http://<laptop-ip>:8080`
- Neo frame protocol: **ON**
- TCP dev POC: **OFF**
- Tap **Start bridge** after USB connects

Details: **[docs/AOA_ARCHITECTURE.md](docs/AOA_ARCHITECTURE.md)**

---

## Project layout (app code)

```
lib/
  core/connection/          # Per-OS networking (Windows IP vs AOA)
  features/connection/      # OS picker + connect screens
  features/chat_app_ui/     # Chat UI
  services/api_service.dart # Routes to Windows or AOA transport
  server/                   # Production backend (separate folder)
```

---

## UI notes (small screen)

- Layout uses `ScreenUtil` with design size **320×480** (Neo ~3.5").
- **No background polling** — use the **refresh** icon on Chats, Contacts, and inside a chat.
- **Windows only:** red **Connect** button when USB drops (re-enter code).

---

## Secrets (do not commit)

These are in `.gitignore`:

- `server/.env`
- `server/firebase-service-account.json`
- Any API keys or service role tokens

Copy `server/.env.example` → `server/.env` and fill in locally.

---

## Push to GitHub

Repo: `https://github.com/arxlan30/neo_message_test_app.git`

From the project root (after reviewing secrets are not staged):

```powershell
git remote add origin https://github.com/arxlan30/neo_message_test_app.git
git branch -M main
git add .
git status
git commit -m "Neo messaging app with AOA, server, and OS-specific connect flows"
git push -u origin main
```

If `origin` already exists:

```powershell
git remote set-url origin https://github.com/arxlan30/neo_message_test_app.git
git push -u origin main
```

**Before pushing:** run `git status` and confirm no `.env` or `firebase-service-account.json` is listed.

---

## Requirements

- Flutter 3.5+ (this project uses [FVM](https://fvm.app))
- Python 3.10+ (server)
- Firebase project `neoone-d3486`
- Supabase bucket for chat media (e.g. `neo_test`)

---

## License / internal

Neo One / Neonebula internal project. Contact the repo owner for access.
