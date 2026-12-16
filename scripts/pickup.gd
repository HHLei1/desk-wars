extends Area3D

var healing: bool
var player: CharacterBody3D
var age := 0.0
var sprite: Node3D

func setup(hero: CharacterBody3D,health: bool) -> void:
	player = hero
	healing = health
	collision_layer = 8
	collision_mask = 2
	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.65
	collider.shape = sphere
	add_child(collider)
	if DisplayServer.get_name() != "headless":
		sprite = preload("res://scripts/models.gd").mount(self,"tape" if health else "ammo",{})

	var light := OmniLight3D.new()
	light.light_color = Color("ffe55a") if health else Color("52dfff")
	light.omni_range = 1.5
	add_child(light)
	body_entered.connect(collect)

func _physics_process(dt: float) -> void:
	age += dt
	if is_instance_valid(sprite):
		sprite.rotate_y(dt*2.)
		sprite.position.y = 0.15*sin(age*5)
	if healing and GameState.hp>=GameState.max_hp():
		return
	if not healing and GameState.stock[0]>=180 and GameState.stock[1]>=60:
		return
	var dest := player.position+Vector3.UP*0.85
	if absf(dest.y-position.y)>2.3:
		return
	if position.distance_to(dest)<(9.0 if GameState.sticker == GameState.MAGNET else 4.5):
		position = position.move_toward(dest,dt*15)
		if position.distance_to(dest)<0.6:
			collect(player)

func collect(body: Node3D) -> void:
	if GameState.hp<=0 or body != player or is_queued_for_deletion():
		return
	if healing:
		if GameState.hp >= GameState.max_hp():
			return
		GameState.hp = minf(GameState.hp+18,GameState.max_hp())
	else:
		if GameState.stock[0]>=180 and GameState.stock[1]>=60:
			return
		GameState.stock[0] = mini(180,GameState.stock[0]+18)
		GameState.stock[1] = mini(60,GameState.stock[1]+6)
	AudioManager.play("click")
	queue_free()
