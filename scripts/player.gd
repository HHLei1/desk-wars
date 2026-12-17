extends CharacterBody3D

signal defeated
signal impact
const ComicText := preload("res://scripts/comic_popup.gd")
const STAPLE_SPREAD := .129
const Shot := preload("res://scripts/projectile.gd")
var camera := Camera3D.new()
var rig := preload("res://scripts/viewmodel.gd").new()
var slot := 0
var fire_time := 0.0
var reload_time := 0.0
var reload_length := 1.0
var slash_time := 0.0
var dash_time := 0.0
var dash_cooldown := 0.0
var skill_time := 0.0
var guard := 0.0
var immunity := 0.0
var coyote := 0.0
var buffer := 0.0
var dash_dir := Vector3.ZERO
var recoil := 0.0
var bob := 0.0
var hit_time := 0.0
var critical := false
var damage_time := 0.0
var damage_angle := 0.0
var shake := 0.0
var slowed := false
var foam_time := 0.
var touch_move := Vector2.ZERO
var touch_fire := false
var actions := {}
var menu := false
var wait_release := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	camera.position.y = 1.48
	camera.fov = 50
	camera.near = 0.018
	camera.add_child(rig)
	add_child(camera)
	camera.make_current()

func _unhandled_input(event: InputEvent) -> void:
	if menu or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		rotate_y(-event.relative.x*GameState.sensitivity)
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*GameState.sensitivity,-1.48,1.48)
	if event.is_action_pressed("cycle"):
		switch((slot+1)%3)

func switch(next: int) -> void:
	if slot != next:
		slot = next
		rig.reset_action()
		rig.pose(slot,bob,0.,slash_time)
		reload_time = 0
		recoil = 0.6
		AudioManager.play("click")

func _physics_process(dt: float) -> void:
	camera.position.y = move_toward(camera.position.y,.72 if NetManager.downed else 1.48,dt*3)
	if GameState.hp <= 0 or menu:
		actions.clear()
		velocity = Vector3(0,velocity.y-25*dt,0)
		move_and_slide()
		if GameState.hp>0:
			immunity -= dt
			guard = maxf(0.,guard-dt)
		return
	play_frame(dt)
	actions.clear()

func play_frame(dt: float) -> void:
	if actions.has("cycle"):
		switch((slot+1)%3)
	fire_time -= dt
	dash_cooldown -= dt
	dash_time -= dt
	skill_time -= dt
	slash_time -= dt
	immunity -= dt
	hit_time -= dt
	damage_time -= dt
	recoil = move_toward(recoil,0,dt*7)
	shake = move_toward(shake,0,dt*0.7)
	camera.h_offset = randf_range(-shake,shake)
	camera.v_offset = randf_range(-shake,shake)
	if guard > 0:
		guard -= dt
		if guard <= 0:
			for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
				if position.distance_to(enemy.position)<6:
					enemy.call("repel",position.direction_to(enemy.position)*19)
	move(dt)
	rig.update(dt,slot,bob,maxf(0.,reload_time/reload_length),slash_time,guard>0)
	if pressed("pencil"):
		switch(0)
	if pressed("stapler"):
		switch(1)
	if pressed("scissors"):
		switch(2)
	if pressed("slash") and slash_time <= 0:
		slash()
	if reload_time > 0:
		reload_time -= dt
		if reload_time <= 0:
			GameState.ammo[slot] = GameState.capacity(slot)
		return
	if slash_time>0.32:
		return
	wait_release = wait_release and Input.is_action_pressed("shoot")
	var trigger := touch_fire or actions.has("fire")
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or not NetManager.game.hud.touch.enabled():
		trigger = trigger or (Input.is_action_pressed("shoot") if slot == 0 else pressed("shoot"))
	if slot == 2:
		if trigger and not wait_release and slash_time <= 0:
			slash()
		return
	if pressed("reload") or GameState.ammo[slot] == 0:
		if GameState.ammo[slot]<GameState.capacity(slot):
			reload_length = GameState.GUNS[slot][5]/(1.35 if GameState.sticker == GameState.QUICK else 1.0)
			reload_time = reload_length
			AudioManager.play("reload")
			return
	if trigger and not wait_release and fire_time <= 0:
		if GameState.ammo[slot]>0:
			fire()
		elif pressed("shoot"):
			AudioManager.play("click")

func move(dt: float) -> void:
	var input := Input.get_vector("left","right","forward","back")
	input = (input+touch_move).limit_length()
	var dir := basis*Vector3(input.x,0,input.y)
	var skill := pressed("skill") and skill_time <= 0
	if skill:
		skill_time = GameState.HEROES[GameState.hero][4]*(0.75 if GameState.sticker == GameState.FAST else 1.0)
		AudioManager.play("skill")
		if GameState.hero == 1:
			guard = 2.5
		else:
			immunity = 0.35
			if slot != 2:
				GameState.ammo[slot] = mini(GameState.capacity(slot),GameState.ammo[slot]+6)
	if (skill and GameState.hero == 0) or (pressed("dash") and dash_cooldown <= 0):
		dash_dir = dir.normalized() if input.length()>0 else -basis.z
		dash_time = 0.2 if skill else 0.15
		dash_cooldown = 0.9
		if not skill:
			AudioManager.play("skill")
	foam_time = maxf(0.,foam_time-dt)
	slowed = foam_time>0
	for area: Area3D in get_tree().get_nodes_in_group("ink"):
		if area.overlaps_body(self):
			slowed = true
	var speed: float = GameState.HEROES[GameState.hero][2]
	speed *= 1.18 if GameState.sticker == GameState.FAST else 1.0
	speed *= 0.65 if slowed else 1.0
	var motion := dash_dir*30 if dash_time>0 else dir*speed
	if dash_time<=0:
		for enemy in get_tree().get_nodes_in_group("enemy"):
			if enemy.is_queued_for_deletion() or absf(position.y-enemy.position.y)>enemy.height:
				continue
			var away: Vector3 = position-enemy.position
			away.y = 0
			var gap: float = away.length()-enemy.spacing()
			var outward := away.normalized()
			var limit := -gap*(12. if gap<0 else 1./dt)
			motion += outward*maxf(0.,limit-motion.dot(outward))
	velocity.x = motion.x
	velocity.z = motion.z
	coyote = 0.12 if is_on_floor() else coyote-dt
	buffer = 0.12 if pressed("jump") else buffer-dt
	velocity.y -= 25*dt
	if buffer>0 and coyote>0:
		velocity.y = 9.4
		coyote = 0
		buffer = 0
	move_and_slide()
	camera.fov = move_toward(camera.fov,70 if dash_time>0 else 50,dt*115)
	bob += dt*(12 if is_on_floor() and input.length()>0 else 2)

func fire() -> void:
	var gun: Array = GameState.GUNS[slot]
	GameState.ammo[slot] -= 1
	fire_time = 1.0/gun[3]/(1.15 if GameState.sticker == GameState.QUICK else 1.0)
	recoil = 1
	shake = 0.026 if slot == 0 else 0.072
	AudioManager.play(gun[0])
	var eye := camera.global_position
	var view := camera.global_basis
	var muzzle := rig.fire(slot)
	var forward := -view.z
	if (touch_fire or actions.has("fire")) and NetManager.game.hud.touch.assist:
		forward = aim(3.5)
	var count := 1 if slot == 0 else (8 if GameState.sticker == GameState.DOUBLE else 6)
	var hits := []
	var crit := false
	for i in count:
		var scatter := Vector2.ZERO if i == 0 else Vector2.from_angle(i*2.4)*sqrt(float(i)/count)*STAPLE_SPREAD
		var dir := (forward+view.x*scatter.x+view.y*scatter.y).normalized()
		var end := eye+dir*90
		var surface := 0
		var normal := Vector3.ZERO
		var result := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,end,21 if NetManager.pvp() else 5))
		if not result.is_empty():
			end = result.position
			normal = result.get("normal",Vector3.ZERO)
			var body: Node3D = result.collider
			surface = 2 if body.is_in_group(target_group()) else 1
			if body.is_in_group(target_group()) and not body.is_queued_for_deletion():
				var head := end.y-body.position.y > float(body.get("height"))*0.62
				crit = crit or head
				if head:
					GameState.crits += 1
				var power: float = gun[1]*(gun[2] if head else 1.0)
				body.call("take_hit",power*multiplier(),dir*(2 if slot == 0 else 5),head,false)
				hit_time = 0.16
		# A wall inside the viewmodel must never send a tracer back at the eye.
		if (end-muzzle).dot(forward)<=0:
			end = muzzle
		hits.append([NetManager.pack(end),surface,i*2.4,NetManager.pack(normal)])
	NetManager.relay({k="p_fire",slot=slot,a=NetManager.pack(muzzle),b=hits[0][0],hits=hits,sound=gun[0]})
	Shot.volley(get_parent(),muzzle,slot,hits)
	critical = crit
	if crit:
		impact.emit()
		AudioManager.play("crit")
	if slot or GameState.ammo[slot]%3 == 0:
		var sound := "砰！" if slot else ("咚！" if GameState.ammo[slot]%2 else "啪！")
		ComicText.pop(get_parent(),eye-view.z*4+view.x*.84+view.y*.27,sound)

func multiplier() -> float:
	return 1.25 if GameState.sticker == GameState.LEAD else 1.0

func slash() -> void:
	NetManager.relay({k="p_slash",p=NetManager.pack(position)})
	slash_time = 0.65
	rig.reset_action()
	rig.pose(slot,bob,0.,slash_time)
	Shot.cross_cut(rig.blades,.21)
	reload_time = 0
	AudioManager.play("snip")
	ComicText.pop(get_parent(),camera.global_position+camera.global_basis*Vector3(-1.55,.68,-3.2),"咔嚓！")
	for enemy: Node3D in get_tree().get_nodes_in_group(target_group()):
		if enemy.collision_layer == 0:
			continue
		var point := enemy.position+Vector3.UP*float(enemy.get("height"))*0.5
		var delta_pos := point-camera.global_position
		if delta_pos.length()>2.8+maxf(0.,float(enemy.get("height"))-2.25) or -camera.global_basis.z.dot(delta_pos.normalized())<0.42:
			continue
		var query := PhysicsRayQueryParameters3D.create(camera.global_position,point,1)
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			enemy.call("take_hit",48*multiplier(),delta_pos.normalized()*12,false,true)
			hit_time = 0.17
			critical = false

func hurt(power: float,from: Vector3,duel := false) -> void:
	if immunity>0 or guard>0 or GameState.hp<=0:
		return
	GameState.hp = maxf(0,GameState.hp-power)
	damage_time = 0.42
	if not duel:
		immunity = 0.18
	var local := to_local(from)
	damage_angle = atan2(local.z,local.x)
	shake = 0.13
	AudioManager.play("hurt")
	if GameState.hp <= 0:
		defeated.emit()

func pressed(key: String) -> bool:
	return actions.has(key) or Input.is_action_just_pressed(key)

func target_group() -> String:
	return "rival" if NetManager.pvp() else "enemy"

func aim(degrees: float) -> Vector3:
	var eye := camera.global_position
	var forward := -camera.global_basis.z
	var best := forward
	var limit := cos(deg_to_rad(degrees))
	for body: Node3D in get_tree().get_nodes_in_group(target_group()):
		if body.get("collision_layer")==0 or body.is_queued_for_deletion():
			continue
		var point := body.position+Vector3.UP*float(body.get("height"))*.59
		var direction := eye.direction_to(point)
		var alignment := forward.dot(direction)
		if alignment>limit:
			var ray := PhysicsRayQueryParameters3D.create(eye,point,1)
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				limit = alignment
				best = direction
	return best

func touch_look(motion: Vector2,assist: bool) -> void:
	var speed := GameState.sensitivity*1.55
	if assist:
		var target := aim(7.)
		if not target.is_equal_approx(-camera.global_basis.z):
			speed *= .74
			var pull := minf(.07,motion.length()*.006)
			rotation.y = lerp_angle(rotation.y,atan2(-target.x,-target.z),pull)
			camera.rotation.x = lerp_angle(camera.rotation.x,asin(target.y),pull)
	rotate_y(-motion.x*speed)
	camera.rotation.x = clampf(camera.rotation.x-motion.y*speed,-1.48,1.48)

func reset_life() -> void:
	foam_time = 0.
	guard = 0.
	dash_time = 0.
	dash_cooldown = 0.
	skill_time = 0.
	reload_time = 0.
	fire_time = 0.
	slash_time = 0.
	damage_time = 0.
	shake = 0.
	velocity = Vector3.ZERO

func bounce() -> void:
	if GameState.hp>0 and not menu and velocity.y<=1.:
		velocity.y = 17.
		buffer = 0.
		coyote = 0.
		AudioManager.play("bounce")
		ComicText.pop(get_parent(),camera.global_position-camera.global_basis.z*3,"弹！",Color("ff5981"))
