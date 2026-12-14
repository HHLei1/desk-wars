extends Node3D

var velocity: Vector3
var source: Node3D
var target: CharacterBody3D
var damage: float
var life := 4.0
var shock := false
var struck := false

static func colorize(obj: MeshInstance3D,c: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 2.0
	(obj.mesh as PrimitiveMesh).material = mat
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func line(world: Node,a: Vector3,b: Vector3,c: Color,duration: float=0.06) -> MeshInstance3D:
	if DisplayServer.get_name() == "headless":
		return null
	var beam := MeshInstance3D.new()
	var tube := BoxMesh.new()
	tube.size = Vector3(0.026,0.026,maxf(0.001,a.distance_to(b)))
	beam.mesh = tube
	colorize(beam,c)
	world.add_child(beam)
	beam.position = (a+b)*0.5
	if a.distance_squared_to(b)>0.0001:
		beam.look_at(b,Vector3.UP if absf(a.direction_to(b).y)<0.99 else Vector3.RIGHT)
	beam.create_tween().tween_interval(duration).finished.connect(beam.queue_free)
	return beam

func launch(enemy: Node3D,player: CharacterBody3D,dir: Vector3,power: float,ring: bool=false) -> void:
	source = enemy
	target = player
	damage = power
	shock = ring
	if shock:
		life = 0.65
	else:
		velocity = dir*(17 if power == 24 else 31)
	if DisplayServer.get_name() == "headless":
		return
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff922b") if shock else Color("ff3044")
	glow.omni_range = 7. if shock else 2.
	glow.light_energy = 4. if shock else .8
	add_child(glow)
	var visual := MeshInstance3D.new()
	if shock:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.84
		torus.outer_radius = 1.0
		visual.mesh = torus
	else:
		var ball := SphereMesh.new()
		ball.radius = 0.21 if power == 24 else 0.13
		ball.height = ball.radius*2
		visual.mesh = ball
	add_child(visual)
	colorize(visual,Color.WHITE if power == 24 else Color("ff1032"))

func _physics_process(dt: float) -> void:
	life -= dt
	if life <= 0:
		queue_free()
		return
	if shock:
		var radius := 0.6+(0.65-life)*10
		scale = Vector3(radius,1.6,radius)
		var delta_pos := target.position-position
		if not struck and absf(delta_pos.y)<0.55 and absf(delta_pos.length()-radius)<0.7:
			struck = true
			target.call("hurt",damage,position)
		return
	var next := position+velocity*dt
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position,next,3))
	if target.get("guard") > 0 and position.distance_to(target.position+Vector3.UP)<2.8:
		if is_instance_valid(source):
			source.call("take_hit",damage*0.5,-velocity.normalized()*3,false,false)
		queue_free()
	elif not hit.is_empty():
		if hit.collider == target:
			target.call("hurt",damage,position-velocity)
		queue_free()
	else:
		position = next
