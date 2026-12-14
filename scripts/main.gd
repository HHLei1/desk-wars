extends Node

const Arena := preload("res://scripts/arena_builder.gd")
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/enemy_base.gd")
const Hud := preload("res://scripts/hud.gd")
var arena: Arena
var player: Player
var hud: Hud
var remaining := 0
var delay := 0.0
var freeze := 0.0
var boss_down := false
var manage_window_input := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.action.connect(command)
	screen("title")

func screen(mode: String) -> void:
	get_tree().paused = mode != "play"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if manage_window_input and mode == "play" else Input.MOUSE_MODE_VISIBLE
	if mode == "play":
		player.wait_release = Input.is_action_pressed("shoot")
	hud.show_mode(mode)

func command(id: String,index: int) -> void:
	match id:
		"start":
			GameState.begin(index)
			start_level()
		"restart":
			start_level()
		"upgrade":
			GameState.promote(index)
			start_level()
		"title":
			clear_world()
			screen("title")
		"quit":
			get_tree().quit()
		_:
			screen(id)

func clear_world() -> void:
	Engine.time_scale = 1.0
	freeze = 0
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
	hud.boss = null
	hud.player = null

func start_level() -> void:
	clear_world()
	GameState.restore()
	arena = Arena.new()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	arena.build(GameState.level)
	player = Player.new()
	player.position = Vector3(0,0.05,10)
	arena.add_child(player)
	player.defeated.connect(lose)
	player.impact.connect(hitstop)
	hud.player = player
	boss_down = false
	screen("play")
	wave()

func wave() -> void:
	delay = 0
	var counts: Array = GameState.WAVES[GameState.level][GameState.wave]
	var points := arena.markers.duplicate()
	points.shuffle()
	remaining = 0
	for kind in 4:
		for i in int(counts[kind]):
			var pos: Vector3 = points.pop_back().position
			if GameState.level == 0 and GameState.wave == 0:
				pos = Vector3(-10+5*i,0.1,-5-absf(i-2)*2)
			elif kind == Enemy.BOSS:
				pos = Vector3(0,0.1,-10)
			spawn(kind,pos)

func spawn(kind: int,pos: Vector3) -> void:
	var mob := Enemy.new()
	mob.position = pos
	arena.add_child(mob)
	mob.setup(kind,player,arena)
	mob.died.connect(killed)
	mob.summon.connect(reinforce)
	if kind == Enemy.BOSS:
		hud.boss = mob
	remaining += 1
	hud.remaining = remaining

func reinforce() -> void:
	if not boss_down:
		for i in [2,6]:
			spawn(Enemy.NOTE,arena.markers[i].position)

func killed(kind: int) -> void:
	remaining -= 1
	hud.remaining = remaining
	hitstop()
	if kind == Enemy.BOSS:
		boss_down = true
		hud.boss = null
	if remaining == 0:
		delay = 1.15
		AudioManager.play("clear")

func hitstop() -> void:
	freeze = 0.03
	Engine.time_scale = 0.12

func lose() -> void:
	screen("loss")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		match hud.mode:
			"play": screen("pause")
			"pause": screen("play")
			"help": screen("title")

func _notification(what: int) -> void:
	if manage_window_input and what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud != null and hud.mode=="play":
		screen("pause")

func _process(dt: float) -> void:
	if freeze>0:
		freeze -= dt/Engine.time_scale
		if freeze<=0:
			Engine.time_scale = 1.0
	if hud.mode!="play":
		return
	GameState.elapsed += dt
	GameState.streak_time -= dt
	if delay>0:
		delay -= dt
		if delay<=0:
			if GameState.wave<2:
				GameState.wave += 1
				wave()
			else:
				screen("upgrade" if GameState.level == 0 else "win")
