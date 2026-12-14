extends CharacterBody3D

signal died(kind: int)
signal summon
const Arena := preload("res://scripts/arena_builder.gd")
const Player := preload("res://scripts/player.gd")
const ComicText := preload("res://scripts/comic_popup.gd")
const Shot := preload("res://scripts/projectile.gd")
const Pickup := preload("res://scripts/pickup.gd")
enum { NOTE, COMPASS, SNIPER, BOSS }
const DATA := [
	["sticky",45,5.4,10,1.75,0.53],["compass",75,6.8,18,2.05,0.49],
	["sniper",60,3.6,20,2.25,0.42],["boss",420,4.5,24,3.75,1.05]
]
var kind: int
var health: float
var height: float
var player: Player
var arena: Arena
var sprite: Sprite3D
var age := 0.0
var flash := 0.0
var cooldown := 0.0
var windup := 0.0
var rush := 0.0
var attack := 0
var locked: Vector3
var push := Vector3.ZERO
var route := Vector3.ZERO
var route_time := 0.0
var stuck := 0.0
var laser: MeshInstance3D

func setup(type: int,hero: Player,world: Arena) -> void:
	kind = type
	player = hero
	arena = world
	health = DATA[kind][1]
	height = DATA[kind][4]
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.height = height
	cylinder.radius = DATA[kind][5]
	shape.shape = cylinder
	shape.position.y = height/2
	add_child(shape)
	if DisplayServer.get_name() != "headless":
		sprite = Sprite3D.new()
		sprite.texture = ComicArtFactory.texture("enemy_"+DATA[kind][0])
		sprite.pixel_size = height/sprite.texture.get_height()
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.position.y = height/2
		add_child(sprite)
	add_to_group("enemy")
	age = randf()*3
	cooldown = randf_range(0.3,0.9)

func _physics_process(dt: float) -> void:
	if health <= 0:
		return
	age += dt
	flash -= dt
	cooldown -= dt
	route_time -= dt
	var offset := player.position-position
	var distance := offset.length()
	var forward := Vector3(offset.x,0,offset.z).normalized()
	var eye := position+Vector3.UP*height*0.63
	var aim := player.position+Vector3.UP*1.05
	var query := PhysicsRayQueryParameters3D.create(eye,aim,1)
	var clear := get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	var motion := Vector3.ZERO
	if rush>0:
		rush -= dt
		motion = locked*(23 if kind == COMPASS else 18)
		if distance < (1.35 if kind == COMPASS else 1.85) and clear:
			player.hurt(DATA[kind][3],position)
			rush = 0
		if rush <= 0 or is_on_wall():
			rush = 0
			if kind == BOSS:
				shoot(position+Vector3.UP*0.15,Vector3.ZERO,true)
				ComicText.pop(arena,eye,"BAM!")
				attack = 1
	elif windup>0:
		windup -= dt
		if kind == SNIPER:
			if not clear:
				windup = 0
				cooldown = 0.4
			else:
				if is_instance_valid(laser):
					laser.queue_free()
				laser = Shot.line(arena,eye,aim,Color("ff0022"),0.05)
				if windup<=0:
					shoot(eye,eye.direction_to(aim))
					cooldown = 1.65
		elif windup<=0:
			if kind == COMPASS or attack == 0:
				rush = 0.36 if kind == COMPASS else 0.61
			elif attack == 1:
				for i in range(-2,3):
					shoot(eye,eye.direction_to(aim).rotated(Vector3.UP,i*0.22))
				attack = 2
			else:
				summon.emit()
				attack = 0
			cooldown = 1.65
	else:
		var dir := forward
		if not clear or is_on_wall() or stuck>0.16:
			if route_time<=0:
				route = arena.waypoint(position,player.position)
				route_time = 0.16
			dir = Vector3(route.x-position.x,0,route.z-position.z).normalized()
		elif route_time > 0 and position.distance_to(route)>0.4:
			dir = Vector3(route.x-position.x,0,route.z-position.z).normalized()
		if clear:
			match kind:
				NOTE:
					if distance>2:
						dir = dir.rotated(Vector3.UP,0.16*sin(age*5))
					elif cooldown<=0 and is_on_floor():
						velocity.y = 4
					if distance<1.4 and cooldown<=0:
						player.hurt(10,position)
						cooldown = 1.05
					if distance<0.85:
						dir = Vector3.ZERO
				COMPASS:
					if distance<7 and cooldown<=0:
						charge(0.55,forward)
				SNIPER:
					if distance<=20 and cooldown<=0:
						charge(1.1,forward)
					if distance<20:
						dir = -forward if distance<12 else Vector3.ZERO
				BOSS:
					if cooldown<=0 and (attack!=0 or distance<12):
						charge(0.72,forward)
		motion = dir*float(DATA[kind][2])
		for other: Node3D in get_tree().get_nodes_in_group("enemy"):
			if other != self:
				var away := position-other.position
				away.y = 0
				if away.length()<1.32:
					motion += away.normalized()*(1.32-away.length())*6
		if is_on_floor() and (stuck>0.25 or (offset.y>0.65 and distance<4.8)):
			velocity.y = 11.6
			stuck = 0
	if windup>0:
		motion = Vector3.ZERO
	velocity.x = motion.x+push.x
	velocity.z = motion.z+push.z
	velocity.y -= 24*dt
	push = push.move_toward(Vector3.ZERO,dt*29)
	var before := position
	move_and_slide()
	stuck = stuck+dt if motion.length()>1 and position.distance_to(before)<dt*0.8 else 0.0
	if not is_instance_valid(sprite):
		return
	var step := sin(floor(age*12)*0.86)
	sprite.position.y = height/2+absf(step)*0.085
	sprite.scale = Vector3(1+step*0.046,1-step*0.04,1)
	sprite.modulate = Color(20,20,20) if flash>0 else (Color(2,0.48,0.4) if windup>0 and sin(age*36)>0 else Color.WHITE)

func charge(seconds: float,dir: Vector3) -> void:
	windup = seconds
	locked = dir
	ComicText.pop(arena,position+Vector3.UP*height,"!",Color("ff3030"))
	AudioManager.play("alert")

func shoot(at: Vector3,dir: Vector3,ring: bool=false) -> void:
	var shot := Shot.new()
	arena.add_child(shot)
	shot.position = at
	shot.launch(self,player,dir,DATA[kind][3],ring)
	AudioManager.play("stapler" if kind == BOSS else "pencil")

func repel(force: Vector3) -> void:
	push = force
	rush = 0
	windup = 0

func take_hit(amount: float,force: Vector3,crit: bool,finisher: bool) -> void:
	if health<=0:
		return
	health -= amount
	flash = 0.09
	push = (push+force*(0.2 if kind==BOSS else 1.0)).limit_length(16)
	if crit and not has_meta("crit_frame"):
		ComicText.pop(arena,position+Vector3.UP*height,"CRIT!")
		set_meta("crit_frame",true)
		call_deferred("remove_meta","crit_frame")
	if health>0:
		return
	GameState.record_kill()
	AudioManager.play("poof")
	ComicText.pop(arena,position+Vector3.UP,"POOF!",Color.WHITE)
	for i in 2:
		if finisher or randf() < (0.28 if i==0 else 0.4):
			var item := Pickup.new()
			arena.add_child(item)
			item.position = position+Vector3(i-0.5,0.68,0)
			item.setup(player,i==0)
	if DisplayServer.get_name() != "headless":
		confetti()
	died.emit(kind)
	queue_free()

func confetti() -> void:
	for i in 14:
		var piece := MeshInstance3D.new()
		var paper := BoxMesh.new()
		paper.size = Vector3(0.13,0.21,0.035)
		piece.mesh = paper
		Shot.colorize(piece,[Color.WHITE,Color.GOLD,Color.TOMATO,Color.DEEP_SKY_BLUE][i%4])
		arena.add_child(piece)
		piece.position = position+Vector3.UP
		var end := piece.position+Vector3(randf_range(-1.5,1.5),randf_range(-0.9,1.8),randf_range(-1.5,1.5))
		var tween := piece.create_tween().set_parallel()
		tween.tween_property(piece,"position",end,0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece,"rotation",end,0.4)
		tween.tween_property(piece,"scale",Vector3.ZERO,0.24).set_delay(0.16)
		tween.chain().tween_callback(piece.queue_free)
