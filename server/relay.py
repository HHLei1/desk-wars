"""Run with python3 server/relay.py. Rooms live until their last socket closes."""
import asyncio
import base64
import hashlib
import json
import secrets
import struct

rooms = {}
LIMIT = 32768
GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


def send(writer, data, op=1):
    payload = json.dumps(data, ensure_ascii=False, allow_nan=False).encode() if op == 1 else data
    n = len(payload)
    header = bytes([128 + op, n]) if n < 126 else struct.pack("!BBH", 128 + op, 126, n)
    if writer.transport.get_write_buffer_size() > 262144:
        writer.close()
    elif not writer.is_closing():
        writer.write(header + payload)


class Room:
    def __init__(self, code):
        self.code = code
        self.clients = {}
        self.serial = 0
        self.started = False

    def configure(self, msg):
        self.mode = "pvp" if msg.get("mode") == "pvp" else "coop"
        self.level = int(msg.get("level") == 1)

    def publish(self, joined=None):
        info = dict(t="room", room=self.code, host=next(iter(self.clients)),
                    mode=self.mode, level=self.level,
                    peers=[peer for _, peer in self.clients.values()])
        if joined:
            send(self.clients[joined][0], dict(info, t="joined", id=joined))
        for writer, _ in self.clients.values():
            send(writer, info)

    def handle(self, uid, msg):
        host = uid == next(iter(self.clients))
        kind = msg.get("t")
        if kind == "config" and host and not self.started:
            self.configure(msg)
            self.publish()
        elif kind == "hero" and not self.started:
            self.clients[uid][1].update(profile(uid, msg))
            self.publish()
        elif kind == "relay" and isinstance(msg.get("data"), dict):
            data = msg["data"]
            if data.get("k") == "start":
                if not host or self.started or msg.get("to"):
                    return
                self.started = True
            packet = {"t": "relay", "from": uid, "data": data}
            for dest, (writer, _) in self.clients.items():
                if dest != uid and msg.get("to", 0) in (0, dest):
                    send(writer, packet)


def profile(uid, msg):
    name = "".join(str(msg.get("name", "")).split())[:10]
    return dict(id=uid, name=name or "文具侠", hero=int(msg.get("hero") == 1))


async def handshake(reader, writer):
    raw = await asyncio.wait_for(reader.readuntil(b"\r\n\r\n"), 8)
    request, *lines = raw.decode("latin1").split("\r\n")
    headers = {k.lower(): v.strip() for k, _, v in (line.partition(":") for line in lines)}
    key = headers.get("sec-websocket-key", "")
    if (not request.startswith("GET ") or headers.get("upgrade", "").lower() != "websocket"
            or "upgrade" not in headers.get("connection", "").lower()
            or headers.get("sec-websocket-version") != "13"
            or len(base64.b64decode(key, validate=True)) != 16):
        writer.write(b"HTTP/1.1 400 Bad Request\r\n\r\n")
        return False
    accept = base64.b64encode(hashlib.sha1((key + GUID).encode()).digest())
    writer.write(b"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n"
                 b"Connection: Upgrade\r\nSec-WebSocket-Accept: " + accept + b"\r\n\r\n")
    return True


async def messages(reader, writer):
    read = reader.readexactly
    parts = None
    while True:
        await asyncio.wait_for(writer.drain(), 10)
        try:
            header = await asyncio.wait_for(read(2), 35)
        except asyncio.TimeoutError:
            send(writer, b"", 9)
            header = await asyncio.wait_for(read(2), 15)
        a, b = header
        op, n = a & 15, b & 127
        if a & 112 or not b & 128 or (op >= 8 and (n > 125 or not a & 128)):
            raise ValueError()
        if n >= 126:
            minimum = 126 if n == 126 else 65536
            n = int.from_bytes(await read(2 if n == 126 else 8), "big")
            if n < minimum:
                raise ValueError()
        if n > LIMIT:
            send(writer, b"\x03\xf1", 8)
            return
        mask = await read(4)
        body = bytes(v ^ mask[i % 4] for i, v in enumerate(await read(n)))
        if op == 8:
            if n == 1:
                raise ValueError()
            body[2:].decode()
            send(writer, body, 8)
            return
        if op == 9:
            send(writer, body, 10)
            continue
        if op == 10:
            continue
        if op == 1 and parts is None:
            parts = bytearray()
        elif op != 0 or parts is None:
            raise ValueError()
        parts.extend(body)
        if len(parts) > LIMIT:
            raise ValueError()
        if a & 128:
            msg = json.loads(parts.decode())
            parts = None
            if isinstance(msg, dict):
                yield msg


async def client(reader, writer):
    room = None
    try:
        if not await handshake(reader, writer):
            return
        async for msg in messages(reader, writer):
            if room:
                room.handle(uid, msg)
                continue
            if msg.get("t") == "create" and len(rooms) < 9000:
                code = str(1000 + secrets.randbelow(9000))
                while code in rooms:
                    code = str(1000 + secrets.randbelow(9000))
                candidate = Room(code)
                candidate.configure(msg)
            else:
                candidate = rooms.get(str(msg.get("room"))) if msg.get("t") == "join" else None
            if not candidate or candidate.started or len(candidate.clients) >= 4:
                send(writer, dict(t="error", message="房间不存在、已满或已开战"))
                continue
            uid = candidate.serial + 1
            peer = profile(uid, msg)
            rooms[candidate.code] = room = candidate
            room.serial = uid
            room.clients[uid] = writer, peer
            room.publish(uid)
    except (OSError, asyncio.IncompleteReadError, asyncio.TimeoutError):
        pass
    except (ValueError, asyncio.LimitOverrunError, RecursionError, OverflowError):
        send(writer, b"\x03\xea", 8)
    finally:
        if room:
            del room.clients[uid]
            if room.clients:
                room.publish()
            else:
                del rooms[room.code]
        writer.close()


async def main():
    server = await asyncio.start_server(client, "0.0.0.0", 8787)
    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    asyncio.run(main())
