#!/usr/bin/env python3
"""
Neo TCP Gateway — proof-of-concept upstream server for modem bridge testing.

Receives GatewayEnvelope JSON (from NEO via modem framed mode) or raw bytes
(raw modem mode) and returns GatewayEnvelope responses.

Usage:
  python tcp_gateway_server.py --host 0.0.0.0 --port 8008

TODO(backend): Replace with production REST/database server.
"""

from __future__ import annotations

import argparse
import base64
import json
import logging
import socket
import sys
from typing import Any

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
log = logging.getLogger("neo-gateway")

# In-memory store for POC chat data
CONVERSATIONS: list[dict[str, Any]] = []
MESSAGES: dict[str, list[dict[str, Any]]] = {}


def try_parse_envelope(data: bytes) -> dict[str, Any] | None:
    try:
        text = data.decode("utf-8").strip()
        if not text.startswith("{"):
            return None
        return json.loads(text)
    except (UnicodeDecodeError, json.JSONDecodeError):
        return None


def response_envelope(req: dict[str, Any], **fields: Any) -> dict[str, Any]:
    out = {
        "id": req.get("id", "unknown"),
        "path": req.get("path", ""),
        "method": req.get("method", "POST"),
        "statusCode": fields.pop("statusCode", 200),
    }
    out.update(fields)
    return out


def handle_send(body: dict[str, Any]) -> dict[str, Any]:
    neo_id = body.get("neo_id", "")
    pin = body.get("pin", "")
    if not neo_id or not pin:
        return {"statusCode": 401, "textBody": "false", "error": "missing credentials"}

    # Legacy login parser expects: {key: value, key2: value2} string format
    user_map = (
        "{docId: poc-user-1, name: Neo Test User, neo_id: "
        + str(neo_id)
        + ", pin: "
        + str(pin)
        + ", image: , role: user, about: , network_name: poc, registered_by: self}"
    )
    return {"statusCode": 200, "textBody": user_map}


def handle_chat(body: dict[str, Any] | None) -> dict[str, Any]:
    if body is None:
        return {"statusCode": 400, "textBody": "false", "error": "missing body"}

    request_type = body.get("request_type", "get")
    data_type = body.get("data_type", "conversation")
    chat_id = body.get("chatId", "")

    if request_type == "get" and data_type == "conversation":
        return {"statusCode": 200, "textBody": json.dumps(CONVERSATIONS)}

    if request_type == "get" and data_type == "contacts":
        contacts = [
            {
                "docId": "contact-1",
                "name": "Alice",
                "neo_id": "alice001",
                "image": "",
                "pin": "",
                "role": "user",
            }
        ]
        return {"statusCode": 200, "textBody": json.dumps(contacts)}

    if request_type == "get" and data_type == "chat":
        msgs = MESSAGES.get(chat_id, [])
        return {"statusCode": 200, "textBody": json.dumps(msgs)}

    if request_type == "post" and data_type == "chat":
        msg = body.get("message")
        if msg and chat_id:
            MESSAGES.setdefault(chat_id, []).append(msg)
        return {"statusCode": 200, "textBody": json.dumps({"ok": True})}

    return {"statusCode": 200, "textBody": "[]"}


def handle_upload(body: dict[str, Any] | None) -> dict[str, Any]:
    if body is None:
        return {"statusCode": 400, "error": "missing upload body"}
    log.info("Upload received: file=%s", body.get("fileName", "?"))
    return {"statusCode": 200, "textBody": json.dumps({"ok": True})}


def handle_media(body: dict[str, Any] | None) -> dict[str, Any]:
    # 1x1 PNG
    tiny_png = base64.b64encode(
        bytes.fromhex(
            "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c489"
            "0000000a49444154789c6300010000050001000d0a2db40000000049454e44ae426082"
        )
    ).decode("ascii")
    return {"statusCode": 200, "base64Body": tiny_png}


def handle_envelope(envelope: dict[str, Any]) -> bytes:
    path = envelope.get("path", "")
    json_body = envelope.get("jsonBody") or {}

    log.info("Envelope %s %s id=%s", envelope.get("method"), path, envelope.get("id"))

    if path == "/send":
        result = handle_send(json_body)
    elif path == "/chat":
        result = handle_chat(json_body)
    elif path == "/uploadChat":
        result = handle_upload(json_body)
    elif path == "/media":
        result = handle_media(json_body)
    elif path == "/receive":
        result = {"statusCode": 200, "textBody": ""}
    elif path == "/health":
        result = {"statusCode": 200, "textBody": "ok"}
    else:
        result = {
            "statusCode": 404,
            "error": f"unknown path: {path}",
            "textBody": "false",
        }

    resp = response_envelope(envelope, **result)
    return json.dumps(resp).encode("utf-8")


def handle_client(conn: socket.socket, addr: tuple[str, int]) -> None:
    log.info("Client connected: %s:%s", addr[0], addr[1])
    buffer = b""

    try:
        while True:
            chunk = conn.recv(65536)
            if not chunk:
                break
            buffer += chunk

            envelope = try_parse_envelope(buffer)
            if envelope is not None:
                reply = handle_envelope(envelope)
                conn.sendall(reply)
                log.info(
                    "Sent response (%d bytes) for %s %s id=%s",
                    len(reply),
                    envelope.get("method"),
                    envelope.get("path"),
                    envelope.get("id"),
                )
                buffer = b""
            elif len(buffer) > 4 and not buffer.lstrip().startswith(b"{"):
                log.warning(
                    "Non-JSON data (%d bytes) — enable Neo frame protocol on modem",
                    len(buffer),
                )
                log.info("Raw echo %d bytes", len(buffer))
                conn.sendall(buffer)
                buffer = b""
            elif len(buffer) > 1024 * 1024:
                # Raw echo for non-JSON / AOA test screen
                log.info("Raw echo %d bytes", len(buffer))
                conn.sendall(buffer)
                buffer = b""
    except ConnectionResetError:
        pass
    finally:
        conn.close()
        log.info("Client disconnected: %s:%s", addr[0], addr[1])


def main() -> int:
    parser = argparse.ArgumentParser(description="Neo TCP gateway POC server")
    parser.add_argument("--host", default="0.0.0.0", help="Bind address")
    parser.add_argument("--port", type=int, default=8008, help="TCP port")
    args = parser.parse_args()

    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind((args.host, args.port))
    server.listen(8)

    log.info("Neo TCP gateway listening on %s:%d", args.host, args.port)
    log.info("Point modem app TCP host to this machine's LAN IP")
    log.info("Use framed mode on modem for chat; raw mode for AOA test echo")

    try:
        while True:
            conn, addr = server.accept()
            # Simple sequential handler (POC). Use threading for concurrent clients.
            handle_client(conn, addr)
    except KeyboardInterrupt:
        log.info("Shutting down")
    finally:
        server.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
