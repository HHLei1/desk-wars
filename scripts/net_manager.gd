extends Node

const Shot := preload("res://scripts/projectile.gd")
const Pickup := preload("res://scripts/pickup.gd")
const Remote := preload("res://scripts/remote_player.gd")
const SPAWNS := [Vector3(0,.1,28), Vector3(0,.1,-28), Vector3(22,.1,5), Vector3(-22,.1,-5)]
var game
var socket: WebSocketPeer
var request := {}
var timeout := 0.
var url := "ws://127.0.0.1:8787"
var invite := ""
var nickname := "文具侠-%04d" % (randi()%10000)
var status := "未连接"
var room := ""
var peers := {}
var host := 0
var uid := 0
var mode := "coop"
var level := 0
var active := false
var avatars := {}
var enemies := {}
var serial := 0
var state_due := 0.
var snap_due := 0.
var clock_due := 0.
var remaining := 180.
var pickup_due := 0.
var supplies := []
var downed := false
var revive := {}
var respawn := 0.
var scores := {}
var feed := []
var feed_time := 0.

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if FileAccess.file_exists("user://relay.cfg") and cfg.load("user://relay.cfg") == OK:
		url = cfg.get_value("room","url",url)
		nickname = cfg.get_value("room","name",nickname)
	if OS.has_feature("web"):
		var configured: String = JavaScriptBridge.eval("window.DESK_WARS_WS || ''")
		if configured != "":
			url = configured
		invite = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('room') || ''")

func connect_room(code: String, hero: int, save := true) -> void:
	leave()
	if not (url.begins_with("ws://") or url.begins_with("wss://")) or url.get_slice("://",1).is_empty():
		status = "请输入有效的服务器地址"
		return
	socket = WebSocketPeer.new()
	if socket.connect_to_url(url) != OK:
		leave("连接失败")
		return
	status = "正在连接…"
	timeout = 10.
	request = {t="create" if code.is_empty() else "join", room=code, name=nickname, hero=hero, mode=mode, level=level}
	if save:
		var cfg := ConfigFile.new()
		cfg.set_value("room","url",url)
		cfg.set_value("room","name",nickname)
		cfg.save("user://relay.cfg")

func leave(reason := "未连接") -> void:
	if socket:
		socket.close()
		socket.poll()
	socket = null
	room = ""
	uid = 0
	host = 0
	active = false
	downed = false
	status = reason
	peers.clear()
	avatars.clear()
	enemies.clear()
	supplies.clear()
	request.clear()

func send(packet: Dictionary) -> void:
	if socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(packet))

func relay(data: Dictionary, to := 0) -> void:
	if active:
		send({t="relay",to=to,data=data})

func _process(dt: float) -> void:
	if not socket:
		return
	socket.poll()
	if room.is_empty():
		timeout -= dt
		if timeout <= 0.:
			disconnected("连接超时")
			return
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		disconnected("连接已断开")
		return
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN and not request.is_empty():
		send(request)
		request.clear()
	while socket and socket.get_available_packet_count():
		var json := JSON.new()
		if json.parse(socket.get_packet().get_string_from_utf8()) == OK and json.data is Dictionary:
			receive(json.data)
	if active and game.hud.mode in ["play","pause"]:
		tick(dt)

func disconnected(reason: String) -> void:
	leave(reason)
	game.clear_world()
	game.screen("lobby")

func receive(packet: Dictionary) -> void:
	match packet.get("t"):
		"error":
			disconnected(str(packet.message))
		"joined","room":
			if packet.t == "joined":
				uid = int(packet.id)
				room = packet.room
				status = "已连接"
				game.screen("room")
			host = int(packet.host)
			mode = packet.mode
			if not active:
				level = int(packet.level)
			peers.clear()
			for peer in packet.peers:
				peers[int(peer.id)] = peer
			for id in avatars.keys():
				if not peers.has(id):
					avatars[id].queue_free()
					avatars.erase(id)
					revive.erase(id)
					scores.erase(id)
			if active and uid == host and mode == "coop":
				for mob in enemies.values():
					mob.puppet = false
				if enemies.is_empty() and game.delay <= 0:
					game.delay = 1.15
		"relay":
			var sender := int(packet.from)
			if peers.has(sender) and packet.data is Dictionary:
				dispatch(sender,packet.data)

func start() -> void:
	if uid != host or room.is_empty() or active:
		return
	var data := {k="start", mode=mode, level=level, seed=randi()}
	send({t="relay",to=0,data=data})
	begin(data)

func begin(data: Dictionary) -> void:
	active = true
	seed(int(data.seed))
	GameState.begin(int(peers[uid].hero))
	GameState.level = level
	scores.clear()
	for id in peers:
		scores[id] = [0,0]
	remaining = 180.
	feed.clear()
	pickup_due = 0.
	game.start_level()

func setup() -> void:
	avatars.clear()
	enemies.clear()
	supplies.clear()
	revive.clear()
	state_due = 0.
	snap_due = 0.
	clock_due = 0.
	downed = false
	respawn = 0.
	for id in peers:
		var index := peers.keys().find(id)
		var pos: Vector3 = SPAWNS[index] if mode == "pvp" else Vector3(index*1.65,.1,10)
		if id == uid:
			game.player.position = pos
			if mode == "pvp":
				game.player.look_at(Vector3(0,pos.y,0))
		else:
			var avatar := Remote.new()
			game.arena.add_child(avatar)
			avatar.setup(id,peers[id],pos,mode == "pvp")
			avatars[id] = avatar

func stage(next: String, sticker := -1) -> void:
	if active and uid == host:
		relay({k="stage",stage=next,sticker=sticker})
	if next == "next_level":
		level = 1
		GameState.hp = maxf(GameState.hp,GameState.max_hp()*.55 if downed else 0.)
		GameState.promote(sticker)
		game.start_level()
	else:
		if next != "upgrade":
			active = false
		game.screen(next)

func pvp() -> bool:
	return active and mode == "pvp"

func pack(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func vec(a: Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func tick(dt: float) -> void:
	var p = game.player
	state_due -= dt
	if state_due <= 0:
		state_due = .05
		relay({k="p_state",p=pack(p.position),yaw=p.rotation.y,pitch=p.camera.rotation.x,
			hp=GameState.hp,max_hp=GameState.max_hp(),slot=clampi(p.slot,0,2),hero=GameState.hero,
			downed=downed,guard=p.guard>0,dash=p.dash_time>0,kills=scores[uid][0],deaths=scores[uid][1]})
	feed_time -= dt
	if feed_time <= 0 and feed:
		feed.pop_front()
		feed_time = 2.
	if pvp():
		remaining = maxf(0.,remaining-dt)
		if respawn > 0:
			respawn -= dt
			if respawn <= 0:
				reenter()
		pickup_due -= dt
		if pickup_due <= 0:
			pickup_due = 14.
			for item in supplies:
				if is_instance_valid(item):
					item.queue_free()
			supplies.clear()
			for i in game.arena.supply_points.size():
				var item := Pickup.new()
				game.arena.add_child(item)
				item.position = game.arena.supply_points[i]
				item.setup(p)
				supplies.append(item)
		if uid == host:
			clock_due -= dt
			if clock_due <= 0:
				relay({k="clock",time=remaining})
				clock_due = 1.
			if remaining <= 0 or scores[ranking()[0]][0] >= 10:
				relay({k="finish",rows=score_rows()})
				active = false
				game.screen("board")
	elif uid == host:
		check_team(dt)
		snap_due -= dt
		if snap_due <= 0:
			snap_due = 1./15.
			var rows := []
			for mob in enemies.values():
				rows.append(mob.snapshot())
			relay({k="e_snap",wave=GameState.wave,rem=game.remaining,list=rows,serial=serial})

func ranking() -> Array:
	var ids := scores.keys()
	ids.sort_custom(func(a,b): return scores[a][0] > scores[b][0])
	return ids

func score_rows() -> Array:
	var rows := []
	for id in ranking():
		rows.append([id,scores[id][0],scores[id][1]])
	return rows

func reenter() -> void:
	var best := -1.
	for pos: Vector3 in SPAWNS:
		var nearest := 100.
		for avatar in avatars.values():
			if avatar.hp > 0:
				nearest = minf(nearest,pos.distance_to(avatar.position))
		if nearest > best:
			best = nearest
			game.player.position = pos
	game.player.look_at(Vector3(0,.1,0))
	game.player.camera.rotation.x = 0
	game.player.reset_life()
	GameState.hp = GameState.max_hp()
	GameState.ammo.assign([24,6])

func check_team(dt: float) -> void:
	var living := []
	for id in peers:
		if not (downed if id==uid else avatars[id].downed):
			living.append(id)
	if living.is_empty():
		stage("loss")
		return
	for id in peers:
		if id in living:
			continue
		var body = game.player if id==uid else avatars[id]
		var helper := 0
		for other in living:
			var ally = game.player if other==uid else avatars[other]
			if body.position.distance_to(ally.position) <= 3.:
				helper = other
				break
		if helper == 0 and not revive.has(id):
			continue
		var elapsed := float(revive.get(id,[0,0])[1])+dt if helper else 0.
		if elapsed >= 2.:
			relay({k="revived",target=id})
			restore(id)
		elif state_due == .05:
			relay({k="progress",target=id,helper=helper,time=elapsed})
		if helper and elapsed < 2.:
			revive[id] = [helper,elapsed]
		else:
			revive.erase(id)

func restore(id: int) -> void:
	revive.erase(id)
	if id == uid:
		downed = false
		GameState.hp = GameState.max_hp()*.55
		game.player.immunity = 1.
	elif avatars.has(id):
		avatars[id].downed = false

func kill(data: Dictionary) -> void:
	var killer := int(data.killer)
	var victim := int(data.victim)
	if not scores.has(killer) or not scores.has(victim):
		return
	scores[killer][0] += 1
	scores[victim][1] += 1
	feed.append("%s [%s] 淘汰了 %s！"%[peers[killer].name,data.weapon,peers[victim].name])
	if feed.size()>3:
		feed.pop_front()
	feed_time = 5.

func dispatch(sender: int,d: Dictionary) -> void:
	var key: String = str(d.get("k",""))
	if key == "start" and sender == host and game.hud.mode == "room":
		begin(d)
		return
	if not active or not avatars.has(sender):
		return
	var avatar = avatars[sender]
	match key:
		"p_state":
			avatar.sync(d)
		"p_fire":
			if int(d.slot) not in [0,1]:
				return
			Shot.volley(game.arena,vec(d.a),int(d.slot),d.get("hits",[[d.b,0,0,[]]]))
			AudioManager.play("stapler" if d.slot else "pencil")
			avatar.kick = .18
		"p_slash":
			avatar.slash = .42
			if avatar.rig:
				Shot.cross_cut(avatar.blades,.32)
			AudioManager.play("snip")
		"hit_p":
			if pvp() and int(d.target)==uid and GameState.hp>0:
				game.player.hurt(clampf(d.dmg,0,48),vec(d.from),true)
				if GameState.hp <= 0:
					respawn = 3.
					var event := {k="pvp_kill",killer=sender,victim=uid,weapon=d.weapon,crit=d.crit}
					kill(event)
					relay(event)
		"pvp_kill":
			if pvp() and int(d.victim)==sender:
				kill(d)
		"hit_e":
			if uid == host and enemies.has(int(d.eid)) and not avatar.downed:
				var mob = enemies[int(d.eid)]
				if d.dmg == 0:
					mob.repel(vec(d.force).limit_length(19))
				else:
					mob.take_hit(clampf(d.dmg,0,60),vec(d.force).limit_length(12),d.crit,d.finisher)
		_:
			if sender == host:
				host_event(key,d)

func host_event(key: String,d: Dictionary) -> void:
	if pvp():
		if key == "clock":
			remaining = d.time
		elif key == "finish":
			for row in d.rows:
				if peers.has(int(row[0])):
					scores[int(row[0])] = [int(row[1]),int(row[2])]
			active = false
			game.screen("board")
		return
	match key:
		"hurt":
			game.player.hurt(d.dmg,vec(d.p))
		"progress":
			revive[int(d.target)] = [int(d.helper),float(d.time)]
		"revived":
			restore(int(d.target))
		"stage":
			stage(d.stage,int(d.sticker))
		"e_snap":
			serial = int(d.serial)
			GameState.wave = int(d.wave)
			var seen := {}
			for row in d.list:
				var id := int(row[0])
				seen[id] = true
				if not enemies.has(id):
					game.spawn(int(row[1]),Vector3(row[2],row[3],row[4]),id)
				enemies[id].sync(row)
			for id in enemies.keys():
				if not seen.has(id):
					enemies[id].queue_free()
					enemies.erase(id)
			game.remaining = int(d.rem)
			game.hud.remaining = game.remaining
		"e_die":
			if enemies.has(int(d.eid)):
				enemies[int(d.eid)].die(int(d.drops))
		"e_shot":
			var shot := Shot.new()
			game.arena.add_child(shot)
			shot.position = vec(d.p)
			shot.launch(enemies.get(int(d.eid)),game.player,vec(d.dir),d.dmg,d.style)
			AudioManager.play("stapler" if d.dmg==24 else "pencil")
