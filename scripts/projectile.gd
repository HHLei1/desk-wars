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

# Local -Z points along the flight path. The ends of the staple enter the
# surface first, leaving its bridge and part of each tine exposed.
static func strip(parent: Node3D,p: Vector3,size: Vector3,color: Color,metal := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	obj.mesh = box
	parent.add_child(obj)
	obj.position = p
	colorize(obj,color)
	if metal:
		var mat := box.material as StandardMaterial3D
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat.metallic = .68
		mat.roughness = .19
		mat.emission_energy_multiplier = .34
	return obj

static func lead(parent: Node3D,z: float,length: float,radius: float,color: Color,tip := false) -> void:
	var rod := CylinderMesh.new()
	rod.radial_segments = 10
	rod.rings = 1
	rod.height = length
	rod.bottom_radius = radius
	rod.top_radius = .002 if tip else radius
	var mesh := MeshInstance3D.new()
	mesh.mesh = rod
	mesh.rotation.x = -PI/2
	mesh.position.z = z
	parent.add_child(mesh)
	colorize(mesh,color)
	if not tip:
		var graphite := rod.material as StandardMaterial3D
		graphite.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		graphite.roughness = .27
		graphite.emission_energy_multiplier = .3

static func volley(world: Node3D,a: Vector3,slot: int,hits: Array) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for h in hits.slice(0,8):
		if not h is Array or h.size()!=4 or not h[0] is Array or h[0].size()!=3:
			continue
		var b := NetManager.vec(h[0])
		if a.distance_squared_to(b)<.0001:
			continue
		var obj := Node3D.new()
		world.add_child(obj)
		obj.position = a
		var dir := a.direction_to(b)
		obj.look_at(b,Vector3.RIGHT if absf(dir.y)>.99 else Vector3.UP)
		var tint := Color("fff3cd") if slot else Color("08eaff")
		var trail := Node3D.new()
		obj.add_child(trail)
		if slot:
			obj.rotate_object_local(Vector3.BACK,float(h[2]))
			strip(obj,Vector3(0,0,.135),Vector3(.32,.041,.044),Color.WHITE,true)
			for side in [-.14,.14]:
				strip(obj,Vector3(side,0,.04),Vector3(.04,.04,.215),Color("cde4ff"),true)
				strip(trail,Vector3(side,0,.36),Vector3(.009,.009,.42),Color("bddfff"))
		else:
			lead(obj,.33,.61,.034,Color("383748"))
			lead(obj,-.051,.16,.046,tint,true)
			lead(obj,.067,.048,.038,Color("b7cde5"))
			strip(trail,Vector3(0,0,1.17),Vector3(.026,.026,1.07),tint)
		var tween := obj.create_tween()
		tween.tween_property(obj,"position",b,clampf(a.distance_to(b)/(72. if slot else 110.),.075,.41))
		tween.tween_callback(trail.queue_free)
		if h[1]:
			tween.tween_callback(sparks.bind(world,b,tint,slot))
		if slot and h[1]==1 and h[3] is Array and h[3].size()==3:
			var normal := NetManager.vec(h[3])
			tween.tween_callback(embed.bind(obj,normal,float(h[2])))
			tween.tween_interval(1.8)
		elif slot and h[1]==2:
			tween.tween_property(obj,"position",b-dir*.8+Vector3.DOWN*.63,.23)
			tween.parallel().tween_property(obj,"rotation:x",obj.rotation.x+5.,.23)
		tween.tween_callback(obj.queue_free)

static func embed(obj: Node3D,normal: Vector3,roll: float) -> void:
	if normal.is_zero_approx():
		return
	obj.look_at(obj.position-normal,Vector3.RIGHT if absf(normal.y)>.99 else Vector3.UP)
	obj.rotate_object_local(Vector3.BACK,roll)

static func sparks(world: Node3D,p: Vector3,tint: Color,slot: int) -> void:
	for i in (3 if slot else 9):
		var dir := Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1)).normalized()
		var chip := strip(world,p,Vector3(.027,.027,.14),tint if slot or i%2 else Color("232034"))
		chip.look_at(p+dir,Vector3.RIGHT if absf(dir.y)>.99 else Vector3.UP)
		var fly := chip.create_tween().set_parallel()
		fly.tween_property(chip,"position",p+dir*.56,.16)
		fly.tween_property(chip,"scale",Vector3.ONE*.01,.16)
		fly.chain().tween_callback(chip.queue_free)

static func cross_cut(parent: Node3D,height := 0.) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for side in [-1,1]:
		var arc := MeshInstance3D.new()
		var ribbon := ImmediateMesh.new()
		var silver := StandardMaterial3D.new()
		silver.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		silver.cull_mode = BaseMaterial3D.CULL_DISABLED
		silver.vertex_color_use_as_albedo = true
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,silver)
		for i in 33:
			var x := i/16.-1.
			for edge in 2:
				ribbon.surface_set_color(Color.WHITE if edge else Color("87ceff"))
				ribbon.surface_add_vertex(Vector3(x*1.4,(.24+edge*.094)*(1.-x*x)-.22,x*x*.34))
		ribbon.surface_end()
		arc.mesh = ribbon
		parent.add_child(arc)
		arc.position = Vector3(0,height,-2.25)
		arc.rotation.z = side*.61
		arc.scale.x = .02
		var sweep := arc.create_tween()
		sweep.tween_property(arc,"scale:x",1.,.095)
		sweep.tween_property(arc,"scale:y",.01,.16)
		sweep.tween_callback(arc.queue_free)
