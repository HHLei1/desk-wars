extends Node

# Run with --fixed-fps 60. The test bypasses enemy HP to step through waves.
const TEST_DEVICE := 42
const Enemy := preload("res://scripts/enemy_base.gd")
const Main := preload("res://scripts/main.gd")
@onready var game: Main = $DeskWars
func _input(event: InputEvent) -> void:
	# A live mouse on the desktop must not steer the scripted camera.
	if event.device != TEST_DEVICE and event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()

func wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
func shot(id: String) -> void:
	await wait_frames(4)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var dir := ProjectSettings.globalize_path("res://tmp_shots/")
		DirAccess.make_dir_recursive_absolute(dir)
		var result := get_viewport().get_texture().get_image().save_png(dir+id+".png")
		assert(result == OK)
	print(id, " ",game.hud.mode, " ",game.remaining)
func click(point: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event,true)
		await wait_frames(3)

func key(code: Key) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await wait_frames(3)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	seed(12345)
	# Synthetic input must keep running when the test window loses focus.
	game.manage_window_input = false
	await shot("title")
	await click(Vector2(790,370))
	assert(game.hud.choice == 1)
	await click(Vector2(290,350))
	await click(Vector2(250,610))
	assert(game.hud.mode=="play")
	await wait_frames(12)
	await shot("opening")
	await wait_frames(1)
	var motion := InputEventMouseMotion.new()
	motion.device = TEST_DEVICE
	motion.relative = Vector2(12,0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_viewport().push_input(motion,true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if DisplayServer.get_name()!="headless":
		assert(absf(game.player.rotation.y)>0)
	await key(KEY_SPACE)
	assert(game.player.velocity.y>0)
	await key(KEY_SHIFT)
	assert(game.player.dash_time>0)
	await key(KEY_Q)
	assert(game.player.skill_time>0)
	Input.action_press("shoot")
	await wait_frames(8)
	Input.action_release("shoot")
	assert(GameState.ammo[0]<24)
	await key(KEY_R)
	assert(game.player.reload_time>0)
	await key(KEY_2)
	assert(game.player.slot==1 and game.player.rig.guns[1].visible)
	await shot("stapler")
	await wait_frames(4)
	Input.action_press("shoot")
	await wait_frames(3)
	Input.action_release("shoot")
	assert(GameState.ammo[1]==5 and game.player.rig.muzzle.light_energy>0)
	await key(KEY_F)
	assert(game.player.slash_time>0 and game.player.rig.guns[2].visible)
	await shot("snip")
	await key(KEY_ESCAPE)
	assert(game.hud.mode=="pause")
	await shot("pause")
	await click(Vector2(750,470))
	assert(GameState.ammo[0]==24)
	await check_combat()
	for level in 2:
		for wave in 3:
			assert(game.remaining == [[5,8,11],[10,12,1]][level][wave])
			print("Testing ",level," ",wave," ",game.remaining)
			await wait_frames(16)
			if level==0 and wave==0:
				# Look down the lane, then let the front runner close in.
				game.player.camera.rotation.x = -.107
				game.player.rotation.y = -.031
				await wait_frames(36)
				await shot("ref_compare")
				await wait_frames(29)
				await shot("level1_combat")
				game.player.camera.rotation.x = 0
				game.player.rotation.y = 0
				await wait_frames(18)
			if level==1 and wave==2:
				var elapsed := 0
				while game.hud.boss.position.distance_to(game.player.position)>8.1 and elapsed<160:
					await wait_frames(1)
					elapsed += 1
				assert(game.hud.boss.rush>0)
				await shot("level2_boss")
				game.player.guard=15.0
				await wait_frames(480-elapsed)
				assert(game.remaining>=3)
			for mob: Enemy in get_tree().get_nodes_in_group("enemy"):
				if DisplayServer.get_name()!="headless":
					assert(mob.model.torso and mob.model.frame>=0)
				mob.take_hit(800,Vector3.ZERO,true,true)
			await wait_frames(94)
		if level == 0:
			await shot("upgrade")
			assert(game.hud.mode=="upgrade")
			await click(Vector2(293,370))
			assert(GameState.sticker>=0)
			await shot("level2")
	await shot("results")
	assert(game.hud.mode=="win")
	game.command("start",1)
	await wait_frames(20)
	await key(KEY_E)
	assert(game.player.guard>0)
	game.player.guard=0.0
	game.player.hurt(300,Vector3.LEFT)
	await shot("loss")
	assert(game.hud.mode=="loss")
	game.command("title",0)
	await wait_frames(90)
	print("Desk Wars smoke test passed")
	get_tree().quit()

func check_combat() -> void:
	var hero := game.player
	var mob: Enemy = get_tree().get_first_node_in_group("enemy")
	mob.set_physics_process(false)
	mob.position = hero.position+Vector3.FORWARD*2.2
	await wait_frames(3)
	hero.fire()
	assert(mob.health==1 and GameState.crits==1)
	GameState.hp = 75
	GameState.stock.assign([40,12])
	hero.slash()
	assert(game.remaining==4)
	await wait_frames(24)
	assert(GameState.hp==93 and GameState.stock==[58,18])
	hero.position = Vector3(9,0.02,-6)
	await wait_frames(5)
	assert(hero.slowed)
	game.command("restart",0)
	await wait_frames(5)
	assert(GameState.hp==100 and GameState.crits==0 and GameState.kills==0)
