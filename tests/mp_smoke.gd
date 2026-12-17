extends Node

# Start server/relay.py first. Each match launches a second, independent Godot client.
@onready var game = $DeskWars
@onready var net = NetManager
var deadline := 0
var phase := "大厅"

func _process(_dt: float) -> void:
	if Time.get_ticks_msec()>deadline:
		push_error("测试超时 "+phase+" "+net.status)
		get_tree().quit(1)

func wait_for(condition: Callable,step: String) -> void:
	phase = step
	while not condition.call():
		await get_tree().process_frame
	print(step)

func delay(seconds: float) -> void:
	await get_tree().create_timer(seconds,true).timeout

func shot(id: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await delay(.15)
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	var path := ProjectSettings.globalize_path("res://tmp_shots/")
	DirAccess.make_dir_recursive_absolute(path)
	assert(get_viewport().get_texture().get_image().save_png(path+id+".png")==OK)

func finger(id: int,point: Vector2,down := true) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.pressed = down
	event.position = point
	get_viewport().push_input(event,true)

func drag(id: int,point: Vector2,motion: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	event.relative = motion
	get_viewport().push_input(event,true)

func touch_test() -> void:
	game.command("start",0)
	await delay(.15)
	finger(3,Vector2(171,489))
	drag(3,Vector2(171,411),Vector2(0,-78))
	finger(6,Vector2(715,282))
	drag(6,Vector2(741,288),Vector2(26,6))
	var yaw: float = game.player.rotation.y
	assert(yaw<0 and game.player.touch_move.y<-.6)
	finger(8,Vector2(1112,454))
	drag(8,Vector2(1080,454),Vector2(-32,0))
	assert(game.player.rotation.y>yaw and game.player.touch_fire)
	await delay(.14)
	assert(GameState.ammo[0]<24 and GameState.ammo_text(0).ends_with("/∞"))
	await shot("touch_hud")
	for id in [3,6,8]:
		finger(id,Vector2.ZERO,false)
	assert(game.player.touch_move==Vector2.ZERO and not game.player.touch_fire)
	for expected in [1,2,0,1,2]:
		finger(4,Vector2(1198,272))
		finger(4,Vector2.ZERO,false)
		await delay(.05)
		assert(game.player.slot==expected)
	finger(8,Vector2(1112,454))
	await delay(.06)
	assert(game.player.slash_time>0)
	finger(8,Vector2.ZERO,false)
	finger(2,Vector2(72,49))
	assert(game.hud.mode=="pause")
	game.hud.activate("assist",0)
	assert(not game.hud.touch.assist)
	game.hud.touch.mode = 2
	game.command("title",0)
	print("多指移动、转向、开火、暂停通过")

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	deadline = Time.get_ticks_msec()+45000
	game.manage_window_input = false
	net.url = "ws://127.0.0.1:8787"
	var args := OS.get_cmdline_user_args()
	if args.size():
		await guest(args[0])
		return
	game.screen("lobby")
	game.hud.nick.text = "铅笔队长"
	game.hud.address.text = net.url
	await shot("lobby")
	await touch_test()
	for kind in ["coop","pvp"]:
		net.mode = kind
		net.level = 0
		net.nickname = "铅笔队长"
		net.connect_room("",0,false)
		await wait_for(func(): return game.hud.mode=="room","创建"+kind)
		assert(net.room.length()==4 and net.uid==net.host)
		var pid := OS.create_process(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"tests/mp_smoke.tscn","--",net.room])
		assert(pid>0)
		await wait_for(func(): return net.peers.size()==2,"队友加入")
		await shot("room")
		game.hud.activate("battle",0)
		var ally = net.avatars[2]
		if kind=="coop":
			var start := Time.get_ticks_msec()
			await wait_for(func(): return ally.downed,"队友倒地")
			start = Time.get_ticks_msec()
			await wait_for(func(): return game.remaining==4,"客机命中击杀")
			await wait_for(func(): return net.revive.has(2) and net.revive[2][1]>.5,"救援进度")
			await wait_for(func(): return not ally.downed and absf(ally.hp-74.25)<.01,"恢复 55% 生命")
			assert(Time.get_ticks_msec()-start>=1700)
			var soda = net.enemies[3]
			soda.mark = game.player.position+Vector3.UP
			soda.charge(.4,Vector3.BACK)
			await delay(.84)
			net.stage("upgrade")
			await delay(.2)
			game.command("upgrade",0)
			await wait_for(func(): return game.remaining==10 and GameState.level==1,"共同升关")
			await delay(.4)
			net.stage("win")
		else:
			await wait_for(func(): return absf(ally.position.z-1.4)<.1,"对战分点出生与同步")
			await wait_for(func(): return ally.slot==2 and ally.slash>0 and (not ally.rig or ally.guns[2].visible),"剪刀装备与斩击同步")
			assert(ally.collision_layer==16 and net.supplies.size()==8)
			game.player.fire()
			await wait_for(func(): return ally.hp==91.,"对战爆头")
			await shot("pvp")
			for i in 3:
				await delay(.19)
				game.player.fire()
			await wait_for(func(): return net.feed.size()==1 and net.scores[1][0]==1,"击杀横幅")
			var start := Time.get_ticks_msec()
			await wait_for(func(): return ally.hp==0.,"对手阵亡")
			await wait_for(func(): return ally.hp==135. and ally.position.z<0,"满血重生")
			assert(Time.get_ticks_msec()-start>=2850)
			net.remaining = .2
			await wait_for(func(): return game.hud.mode=="board","排行榜")
			await shot("board")
		await wait_for(func(): return net.peers.size()==1,"客机退出")
		game.command("title",0)
	await delay(.2)
	print("Desk Wars multiplayer smoke passed")
	get_tree().quit()

func guest(code: String) -> void:
	net.nickname = "橡皮同学"
	net.connect_room(code,1,false)
	await wait_for(func(): return net.active,"加入战斗")
	if net.mode=="coop":
		await wait_for(func(): return net.enemies.size()==5,"五名敌人同步")
		var mob = net.enemies.values()[0]
		assert(mob.puppet)
		mob.take_hit(48,Vector3.ZERO,false,true)
		game.player.hurt(200,Vector3.ZERO)
		assert(net.downed)
		await wait_for(func(): return not net.downed,"队友救援")
		assert(GameState.hp==74.25)
		var soda = net.enemies[3]
		assert(soda.kind==soda.SODA and soda.puppet)
		await wait_for(func(): return soda.windup>0,"汽水炸弹预警同步")
		await wait_for(func(): return get_tree().has_group("attack_foam"),"汽水炸弹同步")
		await wait_for(func(): return GameState.level==1 and net.enemies.size()==10,"第二关同步")
		await wait_for(func(): return game.hud.mode=="win","合作通关")
	else:
		assert(game.player.position.z<0)
		# Stay outside the 4.5 m health magnet so a medkit cannot mask a headshot.
		game.player.position = Vector3(0,.05,1.4)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_3
		key.pressed = true
		Input.parse_input_event(key)
		await wait_for(func(): return game.player.slot==2,"切换剪刀")
		key = key.duplicate()
		key.pressed = false
		Input.parse_input_event(key)
		assert(game.player.slot==2)
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = true
		Input.parse_input_event(mouse)
		await wait_for(func(): return game.player.slash_time>0,"挥动剪刀")
		mouse = mouse.duplicate()
		mouse.pressed = false
		Input.parse_input_event(mouse)
		assert(game.player.slash_time>0)
		await wait_for(func(): return net.respawn>0,"重生倒计时")
		assert(net.feed.size()==1)
		await wait_for(func(): return GameState.hp==135,"对战重生")
		assert(GameState.ammo==[24,6] and GameState.ammo_text(1)=="6/∞")
		await wait_for(func(): return game.hud.mode=="board","对战结束")
		assert(net.scores[1][0]==1)
	game.command("title",0)
	await delay(.1)
	get_tree().quit()
