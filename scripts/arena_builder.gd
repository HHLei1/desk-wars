extends Node3D

const Models := preload("res://scripts/models.gd")
var rotor: Node3D
var finishes := {}

const PAPER := Color("fff2cd")
const DARK := Color("19203c")
var ramps := []
var markers: Array[Marker3D] = []
var grid := AStarGrid2D.new()
var lettering := preload("res://scripts/comic_popup.gd").lettering()

func shape(mesh: PrimitiveMesh,p: Vector3,mat: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	mesh.material = mat
	add_child(obj)
	obj.position = p
	return obj

func solid(p: Vector3,size: Vector3,block: bool=true,angle: float=0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var mesh := BoxShape3D.new()
	mesh.size = size
	collision.shape = mesh
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(collision)
	add_child(body)
	body.position = p
	body.rotation.x = angle
	if block:
		for x in range(ceili(p.x-size.x/2-0.55),floori(p.x+size.x/2+0.55)+1):
			for z in range(ceili(p.z-size.z/2-0.55),floori(p.z+size.z/2+0.55)+1):
				if grid.is_in_bounds(x,z):
					grid.set_point_solid(Vector2i(x,z))
	return body

func waypoint(p: Vector3,target: Vector3) -> Vector3:
	var start := Vector2i(roundi(p.x),roundi(p.z))
	var end := Vector2i(roundi(target.x),roundi(target.z))
	var path := grid.get_id_path(free_cell(start),free_cell(end))
	if path.size() < 2:
		return target
	return Vector3(path[1].x,p.y,path[1].y)

# The ground grid stays open below the high bridges. Once on an incline,
# follow its centre line and change lanes only at a cross bridge.
func upper_waypoint(p: Vector3,target: Vector3) -> Vector3:
	if p.y<DECK-.15:
		var best := INF
		var chosen := Vector3.ZERO
		for ramp in ramps:
			var foot: Vector3 = ramp[0]
			var top: Vector3 = ramp[1]
			var near := Geometry3D.get_closest_point_to_segment(p,foot,top)
			if p.distance_to(near)<1.3:
				return top+foot.direction_to(top)
			var cost := p.distance_to(foot)+top.distance_to(target)*.32
			if cost<best:
				best = cost
				chosen = foot
		return waypoint(p,chosen)
	var lane := LANE*signf(p.x)
	if absf(p.x)<4.6:
		return Vector3(signf(target.x)*LANE,DECK,0)
	if p.x*target.x<0 or absf(target.x)<3.5:
		if absf(p.z)>.65:
			return Vector3(lane,DECK,0)
		return Vector3(-lane,DECK,0)
	if absf(p.z-target.z)>2.:
		return Vector3(lane,DECK,target.z)
	return target

func free_cell(cell: Vector2i) -> Vector2i:
	for radius in 6:
		var best := INF
		var result := cell
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var test := cell + Vector2i(x,z)
				if grid.is_in_boundsv(test) and not grid.is_point_solid(test) and x*x+z*z < best:
					best = x*x+z*z
					result = test
		if best < INF:
			return result
	return Vector2i.ZERO

func model(id: String,p: Vector3,size := Vector3.ONE,yaw := 0.) -> Node3D:
	var obj := Models.mount(self,id,finishes)
	obj.position = p
	obj.scale = size
	obj.rotation.y = yaw
	return obj

func _process(dt: float) -> void:
	if rotor:
		rotor.rotate_z(dt*5.8)

func label(words: String,p: Vector3,unit: float,rot: Vector3=Vector3.ZERO) -> void:
	var tag := Label3D.new()
	tag.text = words
	tag.font = lettering
	tag.pixel_size = unit
	tag.font_size = 64
	tag.outline_size = 9
	tag.outline_modulate = DARK
	tag.modulate = PAPER
	tag.double_sided = false
	add_child(tag)
	tag.position = p
	tag.rotation = rot

func book(p: Vector3,size: Vector3,n: int,block: bool=true) -> void:
	solid(p,size,block)
	model("book"+str(posmod(n,3)),p,size/Vector3(6,1.2,4.5),.037*sin(p.x*3.+p.y*2.))

func ink(x: float,z: float) -> void:
	var area := Area3D.new()
	area.collision_layer = 8
	area.collision_mask = 2
	var collision := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 2.55
	disc.height = 0.35
	collision.shape = disc
	area.add_child(collision)
	area.add_to_group("ink")
	add_child(area)
	area.position = Vector3(x,0,z)
	model("ink",area.position)
	fill(area.position+Vector3.UP*.67,Color("337fff"),5.,2.6)

func holder(x: float,z: float) -> void:
	var p := Vector3(x,2,z)
	solid(p+Vector3.UP,Vector3(2.6,6,2.6))
	model("cup",Vector3(x,0,z),Vector3(1,.73,1))

const HALF_X := 26
const HALF_Z := 34
const DECK := 4.2
const LANE := 7.5
var supply_points := [Vector3(-19,.7,21),Vector3(19,.7,-21),Vector3(19,.7,14),Vector3(-19,.7,-14),
	Vector3(-LANE,4.95,0),Vector3(LANE,4.95,0),Vector3(LANE+1.9,4.95,19),Vector3(-LANE-1.9,4.95,-19)]

func spring(x: float,z: float) -> void:
	var pad := Area3D.new()
	pad.collision_layer = 8
	pad.collision_mask = 2
	var volume := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3,.64,3)
	volume.shape = box
	pad.add_child(volume)
	add_child(pad)
	pad.position = Vector3(x,.2,z)
	model("spring",Vector3(x,0,z))
	pad.body_entered.connect(func(body: Node3D):
		if body.has_method("bounce"):
			body.call("bounce")
	)

func walkway(a: Vector3,b: Vector3,width: float) -> void:
	# Endpoints describe the walkable top, including the flush ramp foot.
	var length := a.distance_to(b)
	var along := a.direction_to(b)
	var normal := along.cross(Vector3.UP).cross(along).normalized()
	if b.y<0:
		ramps.append([b,a])
		# Reserve the low portion against sideways entries from the ground.
		for i in range(2,8):
			var at := b-along*i
			for j in range(-2,3):
				var cell := at+along.cross(normal).normalized()*j
				grid.set_point_solid(Vector2i(roundi(cell.x),roundi(cell.z)))
	var frame := Basis(along,normal,along.cross(normal))
	var center := (a+b)*.5-normal*.09
	var body := solid(center,Vector3(length,.18,width),false)
	body.basis = frame
	model("ruler",center).basis = frame*Basis.from_scale(Vector3(length/9.,1,width/2.2))

func fortress(side: int,level: int) -> void:
	var x := side*LANE
	for z in [-19,0,19]:
		var width := 8. if z==-19 else 6.
		solid(Vector3(x,DECK/2,z),Vector3(width,DECK,6))
		for i in 4:
			var p := Vector3(x,(i+.5)*1.05,z)
			model("book"+str(posmod(i+z+level,3)),p,Vector3(1,.875,width/4.5),-side*PI/2+.032*sin(i*4.+side))
		if z:
			var sign_z := signf(z)
			walkway(Vector3(x,DECK,sign_z*3),Vector3(x,DECK,sign_z*16),3.4)
			walkway(Vector3(x,DECK,sign_z*22),Vector3(x,-.035,sign_z*31),3.6)
	walkway(Vector3(side*10.5,DECK,0),Vector3(side*20,-.035,0),3.8)
	spring(side*13.8,-19)
	spring(side*12.8,19)
	spring(side*3.6,6)
	ink(side*8,-7)
	holder(side*16,side*10)
	holder(side*21,-side*24)
	book(Vector3(side*16,.65,-side*11),Vector3(5,1.3,3),level)
	book(Vector3(side*3,.64,-27),Vector3(3,1.28,2.5),2)
	var box := Vector3(side*21,.7,side*18)
	solid(box,Vector3(5,1.4,2.6))
	model("podium",box)
	label("彩色粉笔",box+Vector3(0,0,1.32),.016)
	var rubber := Vector3(side*16,.74,side*24)
	solid(rubber,Vector3(4,1.48,2.6))
	model("rubber_box",rubber)

func build(level: int) -> void:
	classroom(level)
	grid.region = Rect2i(1-HALF_X,1-HALF_Z,2*HALF_X-1,2*HALF_Z-1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var size := Vector3(HALF_X*2,1,HALF_Z*2)
	solid(Vector3.DOWN*.5,size,false)
	model("desk",Vector3.DOWN*.5,size/Vector3(34,1,34))
	for side in [-1,1]:
		for axis in 2:
			var span := float(HALF_Z if axis else HALF_X)*2.
			var wall := Vector3(side*(HALF_X+.5),6,0) if axis else Vector3(0,6,side*(HALF_Z+.5))
			solid(wall,Vector3(1,12,span) if axis else Vector3(span,12,1),false)
			if (not axis and side==-1) or (axis and side==1):
				model("wall",wall-Vector3.UP*5.75,Vector3(.91,.5,span) if axis else Vector3(span,.5,.91))
				continue
			for i in 16:
				var unit := span/16.
				var h := 3.8+sin(i*1.42)*1.3
				var offset := (i-7.5)*unit
				var pos := Vector3(wall.x,h/2,offset) if axis else Vector3(offset,h/2,wall.z)
				var binding := model("book"+str(i%3),pos,Vector3(h,unit,1)/Vector3(6,1.2,4.5))
				binding.rotation = Vector3(0,PI/2 if axis else PI,PI/2)
		fortress(side,level)
		for x in [-23,-17,-12,-3,3,12,17,23]:
			var marker := Marker3D.new()
			add_child(marker)
			marker.position = Vector3(x,.1,side*31)
			markers.append(marker)
	walkway(Vector3(-4.5,DECK,0),Vector3(4.5,DECK,0),2.6)
	if level:
		model("board",Vector3(0,7,-35),Vector3.ONE*1.23)
		label("期 末 决 战",Vector3(0,9,-34.5),.052,Vector3(0,0,.045))
		label("今日考题     ２＋２＝５？     请订正！",Vector3(0,5,-34.5),.031)
		model("globe",Vector3(19,0,-14))
		solid(Vector3(19,2.5,-14),Vector3(3.5,5,3.5))
		walkway(Vector3(-3.5,DECK,-19),Vector3(3.5,DECK,-19),3.)
		ink(-7.5,12)
		ink(7.5,12)
	var case_pos := Vector3(0,.76,HALF_Z-.84)
	solid(case_pos,Vector3(9,1.52,1.68))
	model("case",case_pos)
	lighting(level)

func classroom(_level: int) -> void:
	# Models.mount disables casting on every wall mesh, including the slab
	# and ceiling. The window is separate so its Blinds still cast shadows.
	for side in [-1,1]:
		model("wall",Vector3(0,12,side*51),Vector3(98,48,1))
	model("wall",Vector3(-44,12,0),Vector3(1,48,102))
	model("wall",Vector3(32,-4,0),Vector3(1,8,102))
	model("wall",Vector3(0,-.65,0),Vector3(84,1,102))
	model("wall",Vector3(0,36,0),Vector3(96,1,102))
	model("window",Vector3(31,0,0),Vector3(2.52,1.81,1),-PI/2)
	model("posters",Vector3(-6,16,-50.25),Vector3.ONE*2.18)
	model("wall",Vector3(0,1,-42.5),Vector3(65,2,17))
	model("wall",Vector3(13,2.5,-40),Vector3(8,1,7))
	model("monitor",Vector3(-23,2,-44),Vector3.ONE*1.49,.85)
	model("keyboard",Vector3(-21,2.01,-36.4),Vector3(1.65,1.45,.53),.08)
	var fan := model("fan",Vector3(13,3,-40),Vector3.ONE*1.26,-.71)
	rotor = fan.find_child("FanBlades",true,false)
	model("soda_cup",Vector3(12,0,41),Vector3.ONE*1.6)
	for x in [-19,22]:
		model("speaker",Vector3(x,0,41),Vector3.ONE*2.2,PI)
	model("lamp",Vector3(-34,0,13),Vector3.ONE*1.36,PI)

func fill(at: Vector3,color: Color,reach: float,energy: float) -> void:
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = at
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_energy = energy

func spot(at: Vector3,target: Vector3,angle: float,energy: float) -> void:
	var lamp := SpotLight3D.new()
	add_child(lamp)
	lamp.position = at
	lamp.look_at(target)
	lamp.light_color = Color("ffbb66")
	lamp.light_energy = energy
	lamp.spot_range = 31
	lamp.spot_angle = angle
	lamp.spot_attenuation = .62
	lamp.shadow_enabled = true

func lighting(level: int) -> void:
	var env := WorldEnvironment.new()
	var film := Environment.new()
	env.environment = film
	add_child(env)
	film.background_mode = Environment.BG_COLOR
	film.background_color = Color("272451") if level else Color("ffa471")
	film.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	film.ambient_light_color = Color("8697fb") if level else Color("e0dafa")
	film.ambient_light_energy = .26 if level else .46
	film.tonemap_mode = Environment.TONE_MAPPER_ACES
	film.ssao_enabled = not (OS.has_feature("web") or OS.has_feature("mobile") or RenderingServer.get_rendering_device()==null)
	film.ssao_radius = .56
	film.ssao_intensity = 3.2
	film.ssao_light_affect = .38
	film.glow_enabled = true
	film.glow_intensity = .67
	film.fog_enabled = true
	film.fog_light_color = Color("494983") if level else Color("ffc183")
	film.fog_density = .007 if level else .0017
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38 if level else -23,66,0)
	sun.light_color = Color("77aeff") if level else Color("ffce92")
	sun.light_energy = .72 if level else 1.72
	sun.shadow_enabled = true
	sun.shadow_bias = .026
	sun.shadow_normal_bias = .62
	sun.shadow_blur = .84
	sun.directional_shadow_max_distance = 115 if OS.has_feature("web") or OS.has_feature("mobile") else 145
	sun.directional_shadow_pancake_size = 90
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = .23
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	if level:
		for x in [-12,0,12]:
			for z in [-13,6]:
				model("strip",Vector3(x,11,z))
				fill(Vector3(x,10,z),Color("70dbff"),18.,3.)
		spot(Vector3(-3,16,-22),Vector3(0,7,-34),37,16.)
		spot(Vector3(4,12,1),Vector3(0,0,-3),38,8.)
	else:
		desk_lamp()
	if DisplayServer.get_name() != "headless":
		dust(level)

func desk_lamp() -> void:
	spot(Vector3(-34,20,13),Vector3(-11,0,6),36,6.)
	fill(Vector3(7,7,-8),Color("ffb378"),26.,1.8)

	var shaft := ShaderMaterial.new()
	shaft.shader = preload("res://shaders/shaft.gdshader")
	for i in 8:
		var quad := QuadMesh.new()
		quad.size = Vector2(1.+(i%3)*2.,39)
		var ray := shape(quad,Vector3(9+i,7,-16+i*3),shaft)
		ray.rotation.z = -1.1
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dust(level: int) -> void:
	var motes := GPUParticles3D.new()
	motes.amount = 650 if OS.has_feature("web") or OS.has_feature("mobile") else 1150
	motes.lifetime = 9.
	motes.preprocess = 9.
	motes.visibility_aabb = AABB(Vector3(-30,-6,-38),Vector3(60,24,76))
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(26,5,34)
	drift.gravity = Vector3(.03,-.076,.021)
	drift.initial_velocity_min = .12
	drift.initial_velocity_max = .49
	drift.spread = 180
	drift.scale_min = .4
	drift.scale_max = 1.3
	motes.process_material = drift
	var speck := BoxMesh.new()
	speck.size = Vector3.ONE*.013
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color("aeefff") if level else Color("ffdb88")
	mat.emission_energy_multiplier = 2.
	speck.material = mat
	motes.draw_pass_1 = speck
	motes.position.y = 5
	add_child(motes)
