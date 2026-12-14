import { DurableObject } from "cloudflare:workers";

// Cloudflare Worker + Durable Object WebSocket Room Relay for Desk Wars (课桌大战)
// Protocol matches server/relay.py 100%.

function cleanProfile(uid, msg) {
  const raw = String(msg?.name ?? "").replace(/\s+/g, "").slice(0, 10);
  return {
    id: uid,
    name: raw || "文具侠",
    hero: msg?.hero === 1 ? 1 : 0,
  };
}

function safeSend(ws, obj) {
  try {
    ws.send(JSON.stringify(obj));
  } catch (_) {}
}

export class RoomHub extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.rooms = new Map();
  }

  async fetch(request) {
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("Desk Wars WebSocket Relay OK", {
        status: 200,
        headers: { "content-type": "text/plain; charset=utf-8" },
      });
    }
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    server.accept();
    this.handleSocket(server);
    return new Response(null, { status: 101, webSocket: client });
  }

  publish(room, joinedUid = null) {
    const host = room.clients.keys().next().value;
    const peers = Array.from(room.clients.values()).map((c) => c.peer);
    const info = {
      t: "room",
      room: room.code,
      host,
      mode: room.mode,
      level: room.level,
      peers,
    };
    if (joinedUid !== null) {
      const joinedClient = room.clients.get(joinedUid);
      if (joinedClient) {
        safeSend(joinedClient.ws, { ...info, t: "joined", id: joinedUid });
      }
    }
    for (const { ws } of room.clients.values()) {
      safeSend(ws, info);
    }
  }

  handleSocket(ws) {
    let room = null;
    let uid = 0;

    const cleanup = () => {
      if (!room) return;
      room.clients.delete(uid);
      if (room.clients.size > 0) {
        this.publish(room);
      } else {
        this.rooms.delete(room.code);
      }
      room = null;
      uid = 0;
    };

    ws.addEventListener("message", (event) => {
      if (typeof event.data !== "string" || event.data.length > 32768) return;
      let msg;
      try {
        msg = JSON.parse(event.data);
      } catch (_) {
        return;
      }
      if (!msg || typeof msg !== "object" || Array.isArray(msg)) return;

      if (room) {
        const host = uid === room.clients.keys().next().value;
        const kind = msg.t;
        if (kind === "config" && host && !room.started) {
          room.mode = msg.mode === "pvp" ? "pvp" : "coop";
          room.level = msg.level === 1 ? 1 : 0;
          this.publish(room);
        } else if (kind === "hero" && !room.started) {
          const entry = room.clients.get(uid);
          if (entry) {
            entry.peer = cleanProfile(uid, msg);
            this.publish(room);
          }
        } else if (kind === "relay" && msg.data && typeof msg.data === "object") {
          const data = msg.data;
          if (data.k === "start") {
            if (!host || room.started || msg.to) return;
            room.started = true;
          }
          const to = Number(msg.to || 0);
          const packet = { t: "relay", from: uid, data };
          for (const [dest, entry] of room.clients.entries()) {
            if (dest !== uid && (to === 0 || to === dest)) {
              safeSend(entry.ws, packet);
            }
          }
        }
        return;
      }

      let candidate = null;
      if (msg.t === "create" && this.rooms.size < 9000) {
        let code = String(1000 + Math.floor(Math.random() * 9000));
        while (this.rooms.has(code)) {
          code = String(1000 + Math.floor(Math.random() * 9000));
        }
        candidate = {
          code,
          mode: msg.mode === "pvp" ? "pvp" : "coop",
          level: msg.level === 1 ? 1 : 0,
          serial: 0,
          started: false,
          clients: new Map(),
        };
      } else if (msg.t === "join") {
        candidate = this.rooms.get(String(msg.room ?? "")) || null;
      }

      if (!candidate || candidate.started || candidate.clients.size >= 4) {
        safeSend(ws, { t: "error", message: "房间不存在、已满或已开战" });
        return;
      }

      uid = ++candidate.serial;
      const peer = cleanProfile(uid, msg);
      room = candidate;
      this.rooms.set(room.code, room);
      room.clients.set(uid, { ws, peer });
      this.publish(room, uid);
    });

    ws.addEventListener("close", cleanup);
    ws.addEventListener("error", cleanup);
  }
}

export default {
  async fetch(request, env) {
    const id = env.ROOM_HUB.idFromName("global-hub");
    const stub = env.ROOM_HUB.get(id);
    return stub.fetch(request);
  },
};
