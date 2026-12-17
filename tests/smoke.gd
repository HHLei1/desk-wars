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
func shot(id: String,frames := 4) -> void:
	await wait_frames(frames)
	if DisplayServer.get_name()!="headless":
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		var dir := ProjectSettings.globalize_path("res://tmp_shots/")
		if RenderingServer.get_rendering_device()==null:
			dir += "gl_compatibility/"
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
	for i in 2:
		assert(game.player.rig.tips[i].position.z<-.5)
	await key(KEY_R)
	assert(game.player.reload_time>0)
	await key(KEY_2)
	assert(game.player.slot==1 and game.player.rig.guns[1].visible)
	await shot("stapler_combat")
	await wait_frames(4)
	Input.action_press("shoot")
	await wait_frames(3)
	Input.action_release("shoot")
	assert(GameState.ammo[1]==5 and game.player.rig.muzzle.light_energy>0)
	await wait_frames(15)
	var weapon := game.player.rig
	var pump_rest: Transform3D = weapon.rest_transforms[weapon.pump]
	var palm_rest: Transform3D = weapon.rest_transforms[weapon.hands[1]]
	var rack := weapon.pump.position-pump_rest.origin
	assert(rack.z>.1 and rack.is_equal_approx(weapon.hands[1].position-palm_rest.origin))
	await wait_frames(19)
	await key(KEY_F)
	assert(game.player.slash_time>0 and game.player.rig.guns[2].visible)
	await shot("snip_combat")
	assert(absf(game.player.rig.blades[0].rotation.y)>.3)
	while game.player.slash_time>.341:
		await wait_frames(1)
	assert(absf(game.player.rig.blades[0].rotation.y)<.09)
	await key(KEY_ESCAPE)
	assert(game.hud.mode=="pause")
	await shot("pause")
	await click(Vector2(750,470))
	assert(GameState.ammo[0]==24)
	await check_combat()
	await check_upgrades()
	await check_attacks()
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
				game.player.fire()
				await shot("ref_compare",2)
				await wait_frames(29)
				await shot("level1_combat")
				game.player.camera.rotation.x = 0
				game.player.rotation.y = 0
				await wait_frames(18)
			if level==1 and wave==2:
				var elapsed := 0
				while not game.hud.boss.airborne and elapsed<220:
					await wait_frames(1)
					elapsed += 1
				assert(game.hud.boss.rush>0)
				await shot("level2_boss")
				game.player.guard=15.0
				await wait_frames(480-elapsed)
				assert(seen.has("slam") and seen.has("bell") and seen.has("gear"))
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
	assert(GameState.ammo_text(0)=="23/∞")
	hero.slash()
	assert(game.remaining==4)
	await wait_frames(24)
	assert(GameState.hp==93 and GameState.ammo==[23,6])
	hero.position = Vector3(9,0.02,-6)
	await wait_frames(5)
	assert(hero.slowed)
	game.command("restart",0)
	await wait_frames(5)
	assert(GameState.hp==100 and GameState.crits==0 and GameState.kills==0)

func check_upgrades() -> void:
	var hero := game.player
	var cast := get_tree().get_nodes_in_group("enemy")
	for mob: Enemy in cast:
		mob.set_physics_process(false)
	hero.position = Vector3(3.6,.05,6)
	await wait_frames(10)
	assert(hero.velocity.y>11.)
	await wait_frames(28)
	assert(hero.position.y>5.)
	hero.position = Vector3(0,.05,10)
	hero.velocity = Vector3.ZERO
	hero.camera.rotation.x = -.089
	game.spawn(Enemy.SNIPER,Vector3(17,0,-16))
	game.spawn(Enemy.BATTERY,Vector3(2,.05,4.7))
	game.spawn(Enemy.SNIPER,Vector3(4,.05,4.6))
	cast = get_tree().get_nodes_in_group("enemy")
	for i in cast.size():
		var mob: Enemy = cast[i]
		mob.set_physics_process(false)
		mob.position = Vector3((i-2)*1.69,0,5.4-absf(i-2)*.38) if i<3 else Vector3(17,0,-16)
		if i>=6:
			mob.position = Vector3((i-5)*1.69,0,5.4-(i-5)*.38)
		if mob.model.torso:
			mob.model.pose(3.,mob.position.direction_to(hero.position),i==1,i==2,false)
			assert(mob.model.jaw and mob.model.eyes.size()==2)
	await shot("faces",36)
	var kit := preload("res://scripts/pickup.gd").new()
	game.arena.add_child(kit)
	kit.setup(hero)
	kit.position = hero.position+Vector3(-.36,1.28,-1.9)
	await shot("medkit")
	kit.queue_free()
	for mob: Enemy in cast:
		mob.position = Vector3(17,0,-16)
	hero.position = Vector3(0,.05,10)
	hero.camera.rotation.x = -.09
	await key(KEY_1)
	for n in [0,1]:
		var id := "rifle" if n==0 else "shotgun"
		await shot(id+"_stance")
		GameState.ammo[n] -= 1
		await key(KEY_R)
		while hero.reload_time/hero.reload_length > (.465 if n==0 else .43):
			await wait_frames(1)
		await shot(id+"_reload",1)
		var rig := hero.rig
		var mag := rig.mags[n]
		assert(mag.transform != rig.rest_transforms[mag])
		while hero.reload_time>0:
			await wait_frames(1)
		await wait_frames(7)
		for part in [mag,rig.hands[n],rig.bolt,rig.cover,rig.pump]:
			assert(part.transform.is_equal_approx(rig.rest_transforms[part]))
		await key(KEY_2)
	# Look east into the blinds from the foot of the west ruler.
	var original := hero.transform
	var pitch := hero.camera.rotation.x
	hero.rotation.y = -PI/2-.027
	hero.camera.rotation.x = -.045
	hero.position = Vector3(-20.6,.02,.18)
	await shot("ruler_ramp_view",8)
	hero.position = Vector3(-16,1.8,0)
	await shot("ruler_ascent",8)
	hero.rotation.y = PI/2
	hero.camera.rotation.x = -.56
	await shot("ruler_descent",8)
	hero.transform = original
	hero.camera.rotation.x = pitch
	await key(KEY_3)
	assert(hero.slot==2 and hero.rig.guns[2].visible)
	await key(KEY_R)
	assert(hero.reload_time==0 and GameState.ammo_text(2)=="近战/∞")
	await shot("scissors_stance")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	Input.parse_input_event(mouse)
	await wait_frames(3)
	mouse.pressed = false
	Input.parse_input_event(mouse)
	assert(hero.slash_time>0)
	await shot("snip",6)
	await shot("pinch",6)
	await wait_frames(26)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for expected in [0,1,2,0]:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		get_viewport().push_input(wheel,true)
		await wait_frames(2)
		assert(hero.slot==expected)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hero.camera.rotation.x = -.29
	hero.switch(1)
	await shot("stapler",6)
	hero.fire()
	await wait_frames(9)
	hero.switch(0)
	hero.camera.rotation.x = -.21
	hero.fire()
	# Track the live projectile from the side to reveal its graphite shaft.
	var lens := Camera3D.new()
	game.arena.add_child(lens)
	lens.position = Vector3(-2.7,1.6,7.2)
	lens.look_at(Vector3(0,.6,6.1))
	lens.fov = 43
	lens.make_current()
	await shot("projectiles",2)
	hero.camera.make_current()
	lens.queue_free()
	hero.position = Vector3(7.5,.05,32)
	hero.camera.rotation.x = -.16
	hero.touch_move = Vector2.UP
	await wait_frames(106)
	hero.touch_move = Vector2.ZERO
	assert(hero.position.y>4. and hero.is_on_floor())
	await shot("high_ground")
	var runner: Enemy = cast[0]
	runner.position = Vector3(7.5,.05,31.5)
	runner.set_physics_process(true)
	await wait_frames(155)
	assert(runner.position.y>4.)
	assert(Vector2(runner.position.x-hero.position.x,runner.position.z-hero.position.z).length()>=1.88)
	var charger: Enemy = cast[6]
	charger.position = hero.position+Vector3.FORWARD*4
	charger.locked = Vector3.BACK
	charger.rush = .36
	charger.set_physics_process(true)
	await wait_frames(9)
	assert(charger.rush<=0 and charger.push.z<0.)
	assert(hero.position.distance_to(charger.position)>=1.89)
	game.command("restart",0)
	await wait_frames(5)

var seen := {}
func _physics_process(_dt: float) -> void:
	for style in ["paper","foam","puddle","bite","electric","ink","slam","bell","gear"]:
		var count := get_tree().get_node_count_in_group("attack_"+style)
		if count:
			seen[style] = maxi(seen.get(style,0),count)

func check_attacks() -> void:
	seen.clear()
	var hero := game.player
	hero.immunity = 10.
	for mob: Enemy in get_tree().get_nodes_in_group("enemy"):
		mob.set_physics_process(false)
	game.spawn(Enemy.SNIPER,Vector3(1,.05,-5))
	game.spawn(Enemy.BATTERY,Vector3(-3,.05,4))
	var cast := get_tree().get_nodes_in_group("enemy")
	for i in [0,1,2,5,6]:
		var mob: Enemy = cast[i]
		if i<3:
			mob.position = Vector3(i*2-2,.05,2)
		mob.set_physics_process(true)
		mob.mark = hero.position+Vector3.UP*1.05
		mob.charge(.25,mob.position.direction_to(hero.position))
	GameState.ammo[0] = 0
	await wait_frames(9)
	if DisplayServer.get_name()!="headless":
		assert(cast[1].model.spring.scale.y<.5)
	await wait_frames(84)
	print("Attack coverage ",seen)
	assert(GameState.ammo_text(0)=="24/∞")
	assert(seen.get("ink")==3 and seen.has("paper") and seen.has("bite") and seen.has("electric"))
	assert(seen.has("foam") and seen.has("puddle") and hero.slowed)
	GameState.sticker = GameState.DOUBLE
	hero.switch(1)
	GameState.ammo[1] = 0
	await wait_frames(85)
	assert(GameState.ammo_text(1)=="9/∞")
	GameState.sticker = -1
	game.command("restart",0)
	await wait_frames(5)
