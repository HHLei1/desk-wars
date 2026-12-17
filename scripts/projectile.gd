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

var style := ""
var tick := 0.
var reach := 7.

func launch(enemy: Node3D,player: CharacterBody3D,initial: Vector3,power: float,pattern: String) -> void:
	source = enemy
	target = player
	damage = power
	style = pattern
	add_to_group("attack_"+style)
	velocity = initial
	shock = style in ["bell","electric","slam","bite"]
	if shock:
		reach = 3.2 if style=="bite" else (10. if style=="bell" else 7.)
		life = reach/11.
	if DisplayServer.get_name()=="headless":
		return
	match style:
		"paper":
			for i in 4:
				var wing := Node3D.new()
				add_child(wing)
				wing.rotation.y = i*PI/2
				var fold := strip(wing,Vector3(.11,0,.035),Vector3(.25,.034,.109),Color("ffba00"))
				fold.rotation.y = .54
				strip(wing,Vector3(.09,.019,0),Vector3(.18,.012,.048),Color("fff9a9"))
		"gear":
			hoop(.21,Color.GOLD)
			for i in 5:
				strip(self,Vector3.ZERO,Vector3(.54,.065,.063),Color("f49116")).rotation.y = i*PI/5.
		"foam":
			for i in [-1,0,1]:
				var can := CylinderMesh.new()
				can.height = .37 if i==0 else .04
				can.top_radius = .14
				can.bottom_radius = .14
				var part := MeshInstance3D.new()
				part.mesh = can
				add_child(part)
				part.position.y = i*.19
				colorize(part,Color("dd0923") if i==0 else Color.SILVER)
		"ink":
			look_at(position+velocity,Vector3.RIGHT if absf(velocity.normalized().y)>.99 else Vector3.UP)
			lead(self,-.27,.54,.074,Color("fb0021"),true)
		_:
			hoop(1.,Color.CYAN if style=="electric" else (Color.GOLD if style=="bell" else Color("ff6031")))

func hoop(radius: float,color: Color) -> void:
	var visual := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius*.82
	torus.outer_radius = radius
	visual.mesh = torus
	add_child(visual)
	colorize(visual,color)

func splash(point: Vector3,normal: Vector3) -> void:
	position = point+normal*.046
	style = "puddle"
	add_to_group("attack_puddle")
	life = 3.4
	if DisplayServer.get_name()=="headless":
		return
	for child in get_children():
		child.queue_free()
	basis = Basis.IDENTITY
	var pool := MeshInstance3D.new()
	pool.mesh = CylinderMesh.new()
	add_child(pool)
	pool.scale = Vector3(2.25,.039,2.25)
	colorize(pool,Color("ec5530"))
	if absf(normal.y)>.01:
		basis = Basis(Quaternion(Vector3.UP,normal))
	sparks(get_parent(),point,Color("fff28c"),0)
	preload("res://scripts/comic_popup.gd").pop(get_parent(),point+Vector3.UP,"噗哧！")

func _physics_process(dt: float) -> void:
	life -= dt
	if life<=0:
		queue_free()
		return
	if style=="puddle":
		tick -= dt
		var offset := to_local(target.position)
		if absf(offset.y)<.55 and offset.length()<2.25:
			target.set("foam_time",.22)
			if tick<=0:
				target.call("hurt",4.,position)
				tick = .58
		if DisplayServer.get_name()!="headless" and Engine.get_physics_frames()%7==0:
			var bubble := strip(self,Vector3(randf_range(-1.4,1.4),0,randf_range(-1.4,1.4)),Vector3.ONE*.095,Color.WHITE)
			var fizz := bubble.create_tween()
			fizz.tween_property(bubble,"position:y",.37,.29)
			fizz.tween_callback(bubble.queue_free)
		return
	if shock:
		var radius := reach-life*11.
		scale = Vector3(radius,1.6,radius)
		var delta_pos := target.position-position
		if not struck and absf(delta_pos.y)<.55 and absf(delta_pos.length()-radius)<.7:
			struck = true
			target.call("hurt",damage,position)
		return
	if style=="foam":
		velocity.y -= 18.*dt
		rotate_x(dt*8.)
	elif style!="ink":
		rotate_y(dt*17.)
	var next := position+velocity*dt
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position,next,1 if style=="foam" else 3))
	if style=="foam" and not hit.is_empty():
		if hit.normal.y>.55:
			splash(hit.position,hit.normal)
		else:
			velocity = velocity.bounce(hit.normal)*.32
			position = hit.position+hit.normal*.02
	elif style!="foam" and target.get("guard") > 0 and position.distance_to(target.position+Vector3.UP)<2.8:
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
			strip(obj,Vector3(0,0,-.47),Vector3(.32,.041,.044),Color.WHITE,true)
			for side in [-.14,.14]:
				strip(obj,Vector3(side,0,-.565),Vector3(.04,.04,.215),Color("cde4ff"),true)
				strip(trail,Vector3(side,0,-.23),Vector3(.009,.009,.42),Color("bddfff"))
		else:
			lead(obj,-1.405,.61,.034,Color("383748"))
			lead(obj,-1.79,.16,.046,tint,true)
			lead(obj,-1.67,.048,.038,Color("b7cde5"))
			strip(trail,Vector3(0,0,-.56),Vector3(.026,.026,1.07),tint)
		var tween := obj.create_tween()
		var length := .6 if slot else 1.87
		var stretch := minf(1.,a.distance_to(b)/length)
		obj.scale.z = stretch
		tween.tween_property(obj,"position",b-dir*length*stretch,clampf(a.distance_to(b)/(72. if slot else 110.),.075,.41))
		tween.tween_callback(trail.queue_free)
		if h[1]:
			tween.tween_callback(sparks.bind(world,b,tint,slot))
		if slot and h[1]==1 and h[3] is Array and h[3].size()==3:
			var normal := NetManager.vec(h[3])
			tween.tween_callback(embed.bind(obj,b,normal,float(h[2])))
			tween.tween_interval(1.8)
		elif slot and h[1]==2 and a.distance_to(b)>2.:
			tween.tween_property(obj,"position",b-dir*.8+Vector3.DOWN*.63,.23)
			tween.parallel().tween_property(obj,"rotation:x",obj.rotation.x+5.,.23)
		tween.tween_callback(obj.queue_free)

static func embed(obj: Node3D,point: Vector3,normal: Vector3,roll: float) -> void:
	if normal.is_zero_approx():
		return
	obj.position = point+normal*.6*obj.scale.z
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

static func ink_mesh(parent: Node3D) -> ImmediateMesh:
	var obj := MeshInstance3D.new()
	var mesh := ImmediateMesh.new()
	obj.mesh = mesh
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	obj.material_override = mat
	return mesh

static func star(parent: Node3D,radius: float,at := Vector3.ZERO) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var burst := Node3D.new()
	parent.add_child(burst)
	burst.position = at
	var mesh := ink_mesh(burst)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		mesh.surface_set_color(Color.WHITE)
		mesh.surface_add_vertex(Vector3.ZERO)
		for j in [i,i+1]:
			var r := .31 if j%2 else .85+.25*cos(j*2.)
			mesh.surface_set_color(Color.WHITE if j%2 else Color("ffbe00"))
			mesh.surface_add_vertex(Vector3.RIGHT.rotated(Vector3.BACK,j*PI/9.)*r*radius)
	mesh.surface_end()
	var pop := burst.create_tween()
	pop.tween_property(burst,"scale",Vector3.ONE*.02,.095).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pop.tween_callback(burst.queue_free)

static func cross_cut(blades: Array[Node3D],pinch: float) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 2:
		var wake := Node3D.new()
		blades[i].add_child(wake)
		var side := 1. if i else -1.
		var mesh := ink_mesh(wake)
		# Blade-local XZ plane, tapered rails around the outer cutting edge.
		for band in 3:
			mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for j in 25:
				var t := j/24.
				var bow := sin(PI*t)
				for edge in [band,band+1]:
					var x: float = .057*(1.-t)+bow*[.035,.045,.12,.13][edge]
					mesh.surface_set_color([Color.BLACK,Color.WHITE,Color.CYAN,Color.BLACK][edge] if band==1 else Color("16132a"))
					mesh.surface_add_vertex(Vector3(side*x,.016*side,-.05-.662*t))
			mesh.surface_end()
		var sweep := wake.create_tween()
		sweep.tween_interval(pinch)
		if i==0:
			sweep.tween_callback(pinch_flash.bind(blades[0]))
		sweep.tween_property(wake,"scale:x",.01,.073)
		sweep.tween_callback(wake.queue_free)

static func pinch_flash(blade: Node3D) -> void:
	star(blade,.16,Vector3(0,.039,-.44))
	var cut := strip(blade,Vector3(0,.038,-.37),Vector3(.022,.01,.66),Color("baffff"))
	var fade := cut.create_tween()
	fade.tween_property(cut,"scale:x",.01,.08)
	fade.tween_callback(cut.queue_free)
