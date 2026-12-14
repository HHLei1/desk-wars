# AGENTS.md — Desk Wars v2: Online Multiplayer (Co-op & PvP) + Mobile Touch + Web Export Spec

## Overview
Build on top of the existing **true 3D Spider-Verse Desk Wars** Godot 4.3+ codebase (preserve ALL existing 3D viewmodels, 3D articulated enemies, Spider-Verse cel/halftone/outline shaders, golden-hour & dusk lighting, and 100% Simplified Chinese UI!).

Add 4 major production-ready capabilities:
1. **Online Multiplayer — Co-op (2-4 players) AND PvP (2-4 players)** via Godot 4 native `WebSocketPeer` + 4-digit room code lobby.
2. **True 3D Remote Player Avatars** (`scripts/remote_player.gd`) rendered with the same Spider-Verse 3D comic aesthetic (2B Pencil / Eraser characters holding 3D weapons, Chinese nameplate, HP bar, revive prompt, stepped 12fps animation, shadows, PvP hitboxes).
3. **Full Mobile Touch Controls + Aim Assist** (`scripts/touch_controls.gd`) with true multi-touch tracking (`event.index`), floating left joystick, right-screen touch-look + fire-and-drag aiming, comic-styled action buttons, top Pause button, portrait-mode landscape hint, and subtle aim assist.
4. **WebGL2 (`gl_compatibility`) & Mobile Performance Optimization + Static Web Export Readiness** (`export_presets.cfg`, `server/relay.py`, `server/cloudflare-worker/`).

---

## 1. Multiplayer Architecture (`scripts/net_manager.gd`, Autoload `NetManager`)
- **Transport**: Native `WebSocketPeer` (works identically on macOS/Windows desktop AND HTML5/WebGL browser!).
- **Default Relay URL**:
  - On Web (`OS.has_feature("web")`), check `JavaScriptBridge.eval("window.DESK_WARS_WS || ''")` first; if empty, fall back to a configurable field in the Lobby UI (defaulting to `ws://127.0.0.1:8787` on desktop and saved/editable in UI).
  - Also support `?room=4821` URL query parameter on Web (`JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('room') || ''")`) so friends can click a shared link and auto-fill the room code!
- **Room Protocol (JSON over WebSocket text frames)**:
  - Client -> Relay:
    - `{"t":"create","name":"...","hero":0,"mode":"coop","level":0}` -> Relay replies `{"t":"joined","room":"4821","id":1,"host":1,"mode":"coop","level":0,"peers":[...]}`
    - `{"t":"join","room":"4821","name":"...","hero":0}` -> Relay replies `{"t":"joined",...}` and broadcasts `{"t":"room","room":"4821","host":1,"mode":"coop","level":0,"peers":[...]}` to all peers in room.
    - `{"t":"config","mode":"coop"|"pvp","level":0|1}` (host updates lobby settings -> broadcast `room`)
    - `{"t":"hero","hero":0|1,"name":"..."}` (peer updates character/name -> broadcast `room`)
    - `{"t":"relay","to":0,"data":{...}}` (`to: 0` broadcasts to all OTHER peers in room; `to: <id>` sends to specific peer; relay injects `"from": <sender_id>`).
    - If host disconnects, relay promotes next peer to host and broadcasts updated `room`.
- **Game Sync Messages inside `data`**:
  - `start`: `{"k":"start","mode":"coop"|"pvp","level":0|1,"seed":12345}` — host starts match for everyone.
  - `p_state` (sent at ~20Hz): `{"k":"p_state","p":[x,y,z],"yaw":f,"pitch":f,"hp":f,"max_hp":f,"slot":0|1,"hero":0|1,"downed":bool,"guard":bool,"dash":bool,"kills":int,"deaths":int}`
  - `p_fire`: `{"k":"p_fire","slot":0|1,"a":[x,y,z],"b":[x,y,z],"sound":"pencil"|"stapler"}` — plays sound & tracer on remote clients.
  - `p_slash`: `{"k":"p_slash","p":[x,y,z]}` — plays scissor slash animation/SFX on remote avatar.
  - **Co-op Mode (`mode == "coop"`)**:
    - Host runs wave spawning, enemy AI, and authoritative enemy HP; broadcasts `e_snap` at ~15Hz: `{"k":"e_snap","wave":int,"rem":int,"list":[[eid,kind,x,y,z,yaw,hp,max_hp,flags],...]}` where `flags` encodes windup/flash/rush.
    - Host also broadcasts `e_shot` (sniper/boss projectile spawns) and `e_die` (confetti burst, `噗!` popup, pickup spawn) and `stage` (`upgrade` / `win` / `loss` / `next_level`).
    - Non-host clients render interpolated 3D enemies (`enemy_base.gd` supports `puppet` mode where `net_id` is synced from host snapshots instead of running local AI!), and when hitting an enemy locally, show immediate hitmarker/sound/popup AND send `{"k":"hit_e","eid":id,"dmg":f,"force":[x,y,z],"crit":bool,"finisher":bool}` to host!
    - **Co-op Downed & Revive**: When a player hits `0 HP` in Co-op, they enter `downed = true` (cannot shoot/move fast, camera lowers slightly, floating `救命！` indicator). Any living teammate within `3.0m` automatically revives them over `2.0s` (progress bar shown on both HUDs -> sends `{"k":"revived","target":id}` -> revived with 55% HP!). Match fails only if ALL players in the room are downed simultaneously.
    - When host advances to Level 2 (or after upgrade sticker choice), host starts Level 2 for all peers.
  - **PvP Mode (`mode == "pvp"`)**:
    - 2-4 players spawn at separated arena points on Level 1 (`课桌前线`) or Level 2 (`讲台高地`).
    - **Win Condition**: First to `10` kills OR highest kills when `180s` (3:00) timer expires.
    - Local bullets & scissors check `Layer 5` (`RemotePlayer`, bit 16, so raycast mask `1 | 4 | 16 = 21`) in PvP mode! On hit, send `{"k":"hit_p","target":peer_id,"dmg":f,"crit":bool,"weapon":"自动铅笔"|"订书机"|"剪刀斩","from":[x,y,z]}`.
    - Victim receives `hit_p`, applies damage (respecting Eraser Guard shield!), and if killed, increments attacker kill / broadcasts `{"k":"pvp_kill","killer":id,"victim":id,"weapon":"...","crit":bool}` -> shows comic killfeed banner (`玩家A [订书机] 淘汰了 玩家B!`) -> victim respawns after `3.0s` at farthest spawn point with full HP & ammo.
    - Periodic arena pickups (health tape + ammo box) respawn every `14s` in PvP!

---

## 2. Relay Server Implementations (`server/`)
1. `server/relay.py`: **Zero-dependency Python 3 standard-library (`asyncio`) RFC 6455 WebSocket room relay** on `0.0.0.0:8787` (so we can run automated 2-player Godot Co-op & PvP integration tests locally right away, and anyone can self-host with `python3 server/relay.py`!).
2. `server/cloudflare-worker/`: Ready-to-deploy **Cloudflare Worker + Durable Object** WebSocket room relay (`worker.js`, `wrangler.toml`, `README.md`) so the user can deploy a free, global, HTTPS/WSS (`wss://...`) room relay in 1 minute for their static website!

---

## 3. True 3D Remote Player (`scripts/remote_player.gd`)
- Builds a true 3D stylized Spider-Verse character (`2B 铅笔` yellow hexagonal pencil body with arms/legs/comic eyes, or `软胶橡皮` chunky white/red/blue eraser body with arms/legs/comic eyes) holding a 3D miniature pencil/stapler weapon, using `shaders/comic_toon.gdshader` + `comic_outline.gdshader` and 12fps stepped walk bob!
- Shows floating Chinese `Label3D` above head with player nickname + HP bar (and pulsing red `救命！靠近拉起` when downed in Co-op!).
- Shows glowing translucent Eraser Guard bubble when `guard == true`.
- Has a `StaticBody3D` / `CharacterBody3D` hitbox on `collision_layer = 16` (Layer 5: `RemotePlayer`) active during PvP so bullets/headshots/scissors register cleanly!

---

## 4. Mobile Touch Controls & Aim Assist (`scripts/touch_controls.gd`)
- Auto-enables on touchscreen (`DisplayServer.is_touchscreen_available()` or receiving any `InputEventScreenTouch`), AND adds a toggle in Pause Menu (`触控操作：自动 / 开启 / 关闭`) plus `辅助瞄准：开启 / 关闭`.
- **True Multi-Touch Handling** (track `move_finger: int = -1`, `look_finger: int = -1`, `fire_finger: int = -1`):
  - **Left half of screen**: Floating comic virtual joystick (`deadzone 0.12`, smooth `Vector2` fed into `player.touch_move`).
  - **Right half open area**: Drag to rotate camera (`yaw` / `pitch` scaled by sensitivity).
  - **Comic-styled Action Buttons (Bottom-Right & Top-Right)**:
    - Large red `开火` button: supports **hold to fire + drag finger while holding fire to aim simultaneously**!
    - `跳跃`, `剪刀`, `换弹`, `技能`, `冲刺`, `切枪` (clear Chinese labels, bold `#111111` borders, active press highlight).
    - Top-left small `暂停` button (replaces ESC on phones).
  - **Portrait Orientation Banner**: If viewport height > width on touch/web, display a friendly comic banner `建议横屏游玩，瞄准更顺手！（点击关闭）`.
- **Subtle Mobile Aim Assist (in `player.gd` when touch/aim_assist active)**:
  - Soft crosshair slowdown & gentle pull toward enemies/PvP targets within `7°` of screen center while aiming.
  - Gentle bullet magnetism within `3.5°` cone when firing via touch so mobile FPS feels snappy and fun.

---

## 5. Full Chinese Lobby & Multiplayer UI (`scripts/hud.gd`)
- Title screen buttons: `单人闯关` | `好友联机` | `操作说明` | `退出游戏` (hide `退出游戏` on Web since browsers cannot quit).
- **联机大厅 (`lobby` mode)**:
  - Nickname input (`LineEdit`, defaults to `文具侠-XXXX`), Character selector (`2B 铅笔` / `软胶橡皮`), Mode selector (`合作闯关` / `好友对战`), Map selector (`课桌前线` / `讲台高地`).
  - `创建房间` button & `房间号输入 + 加入房间` button.
  - Server address `LineEdit` (collapsible or compact bar at bottom: `联机服务器地址`, auto-populated from `window.DESK_WARS_WS` on Web or `ws://127.0.0.1:8787` locally, with live connection status badge).
- **房间等待页 (`room` mode)**:
  - Huge comic Room Code display (`房间号：4821`) + `复制链接 / 复制房间号` button!
  - List of joined players (up to 4 cards with portrait, nickname, role, host crown).
  - Host controls to switch mode (`合作闯关 / 好友对战`), switch map (`课桌前线 / 讲台高地`), and click `开始战斗！` (works even with 1 player for testing, or 2-4 players!).
- **In-Game Multiplayer HUD additions**:
  - Co-op: Teammate compact HP cards on left + Revive progress bar (`正在拉起队友...`) + Downed screen overlay (`已倒地！等待队友靠近拉起...`).
  - PvP: Top scoreboard (`第1名 6杀 ｜ 剩余 02:15 ｜ 目标 10杀`), right-side comic Killfeed (last 3 kills), 3-second Respawn countdown banner, and PvP Final Leaderboard screen!

---

## 6. WebGL2 (`gl_compatibility`) & Single-Thread Web Export Readiness
- Add `export_presets.cfg` configured for Godot 4.3 **Web** export:
  - `variant/thread_support=false` (single-threaded Web export — works on GitHub Pages, Cloudflare Pages, Vercel, Netlify, iOS Safari, Android Chrome, and WeChat WITHOUT COOP/COEP headers!)
  - `html/custom_html_shell` or clean `html/head_include` supporting responsive viewport (`user-scalable=no`, `touch-action: none`) and reading `window.DESK_WARS_WS` from `config.js` so the user can change the relay URL without re-exporting Godot!
- Ensure shaders (`comic_toon.gdshader`, `comic_outline.gdshader`, `comic_post.gdshader`, `shaft.gdshader`, `window.gdshader`, `speed_lines.gdshader`) compile cleanly under **BOTH `forward_plus` AND `gl_compatibility` (WebGL2)**! On `OS.has_feature("web")`, reduce dust particle count slightly and keep shadows crisp & performant for mobile GPUs.
- Keep `tests/smoke.gd` passing AND add `tests/mp_smoke.gd` + `tests/mp_smoke.tscn` that connects TWO clients to `server/relay.py` and verifies BOTH **Co-op room create/join/enemy sync/revive** AND **PvP room create/join/player damage/killfeed/respawn** AND **TouchControls input wiring** with ZERO errors!
