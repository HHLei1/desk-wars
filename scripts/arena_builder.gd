extends Node3D

const Models := preload("res://scripts/models.gd")
var rotor: Node3D
var finishes := {}

const PAPER := Color("fff2cd")
const DARK := Color("19203c")
var markers: Array[Marker3D] = []
var grid := AStarGrid2D.new()
var edge: int
var lettering := preload("res://scripts/comic_popup.gd").lettering()

func shape(mesh: PrimitiveMesh,p: Vector3,mat: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	mesh.material = mat
	add_child(obj)
	obj.position = p
	return obj

func solid(p: Vector3,size: Vector3,block: bool=true,angle: float=0.0) -> void:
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

func waypoint(p: Vector3,target: Vector3) -> Vector3:
	var start := Vector2i(roundi(p.x),roundi(p.z))
	var end := Vector2i(roundi(target.x),roundi(target.z))
	var path := grid.get_id_path(free_cell(start),free_cell(end))
	if path.size() < 2:
		return target
	return Vector3(path[1].x,p.y,path[1].y)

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

func bridge() -> void:
	var p := Vector3(0,2.31,0)
	solid(p,Vector3(9,.18,2.2),false)
	model("ruler",p).rotation.x = .195

func podium() -> void:
	model("board",Vector3(0,6,-19))
	label("期 末 决 战",Vector3(0,8,-18.6),.043,Vector3(0,0,.045))
	label("今日考题     ２＋２＝５？     请订正！",Vector3(0,5,-18.6),.023)
	label("∠ 60°",Vector3(12.3,8.55,-18.6),.016,Vector3(0,0,-.09))
	for side in [-1,1]:
		var ramp := Vector3(side*7,.97,4.7)
		solid(ramp,Vector3(3,.24,6),true,.35)
		var ruler := model("ruler",ramp,Vector3(6./9.,.24/.18,3./2.2))
		ruler.basis = Basis(Vector3.RIGHT,.35)*Basis(Vector3.UP,PI/2)*Basis.from_scale(ruler.scale)
		book(Vector3(side*7,1.05,0),Vector3(6,2.1,4),side+1)
		var case_pos := Vector3(side*4,.7,-8)
		solid(case_pos,Vector3(5,1.4,2.6))
		model("podium",case_pos)
		label("彩色粉笔",case_pos+Vector3(0,0,1.32),.016)
	model("globe",Vector3(13,0,-11))
	solid(Vector3(13,2.5,-11),Vector3(3.5,5,3.5))

func build(level: int) -> void:
	classroom(level)
	edge = 17+level*2
	grid.region = Rect2i(1-edge,1-edge,2*edge-1,2*edge-1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var size := Vector3(edge*2,1,edge*2)
	solid(Vector3.DOWN*0.5,size,false)
	model("desk",Vector3.DOWN*.5,size/Vector3(34,1,34))

	for side in [-1,1]:
		for axis in 2:
			var wall := Vector3(side*(edge+0.5),5,0) if axis else Vector3(0,5,side*(edge+0.5))
			solid(wall,Vector3(1,10,edge*2) if axis else Vector3(edge*2,10,1),false)
			# Keep a low lip along the sight lines to the monitor and window.
			if (not axis and side==-1) or (axis and side==1):
				if not level or axis:
					model("wall",wall-Vector3.UP*4.75,Vector3(.91,.5,edge*2) if axis else Vector3(edge*2,.5,.91))
				continue
			for i in 10:
				var unit := edge*.2
				var h := 3.8+sin(i*1.42)*1.3
				var offset := (i-4.5)*unit
				var pos := Vector3(wall.x,h/2,offset) if axis else Vector3(offset,h/2,wall.z)
				var volume := Vector3(h,unit,1)
				var binding := model("book"+str(i%3),pos,volume/Vector3(6,1.2,4.5))
				binding.rotation = Vector3(0,PI/2 if axis else PI,PI/2)

		holder(side*13,side*9)
		for i in 8:
			var marker := Marker3D.new()
			add_child(marker)
			marker.position = Vector3(-10.5+i*3,0.1,side*(edge-3))
			markers.append(marker)
	if level:
		podium()
	else:
		for side in [-1,1]:
			for i in 2:
				solid(Vector3(side*7,.6+i*1.2,0),Vector3(6,1.2,4.5))
			# Three slimmer volumes share the original platform footprint.
			for i in 3:
				var yaw: float = -side*PI/2+.049*sin(i*4.+side)
				model("book"+str(i),Vector3(side*7,.4+i*.8,0),Vector3(.75,2./3.,6./4.5),yaw)
			book(Vector3(side*7,0.59,3.6),Vector3(4,1.18,2.7),0)
			book(Vector3(side*3,0.64,-9),Vector3(4,1.28,2.5),2)
			ink(side*9,-side*6)
		bridge()
	# A zippered pencil case along the back edge.
	var case_pos := Vector3(0,0.76,edge-0.84)
	solid(case_pos,Vector3(9,1.52,1.68))
	model("case",case_pos)
	lighting(level)

func classroom(level: int) -> void:
	for side in [-1,1]:
		model("wall",Vector3(0,8,side*28),Vector3(62,32,1))
	model("wall",Vector3(-29,8,0),Vector3(1,32,56))
	model("wall",Vector3(21,-4,0),Vector3(1,8,56))
	model("wall",Vector3(0,-.65,0),Vector3(54,1,55))
	model("wall",Vector3(0,24,0),Vector3(60,1,60))
	model("window",Vector3(20.3,0,0),Vector3(1.41,1.21,1),-PI/2)
	model("posters",Vector3(-4,9.63,-27.25),Vector3.ONE*1.34)
	model("wall",Vector3(0,.65,-22.7),Vector3(41,1.3,11.4))
	model("wall",Vector3(8,1.62,-21),Vector3(5,.64,4))
	model("monitor",Vector3(-15,1.3,-23),Vector3.ONE*.89,.85)
	model("keyboard",Vector3(-14,1.31,-18.3),Vector3(1.03,.91,.37),.08)
	var fan := model("fan",Vector3(8,1.94,-21),Vector3.ONE*.76,-.71)
	rotor = fan.find_child("FanBlades",true,false)
	model("soda_cup",Vector3(8,0,22))
	model("speaker",Vector3(-12,0,22),Vector3.ONE*1.4,PI)
	model("speaker",Vector3(14,0,22),Vector3.ONE*1.4,PI)
	model("lamp",Vector3(-22,0,8),Vector3.ONE*.86,PI)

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
	sun.directional_shadow_max_distance = 42 if OS.has_feature("web") or OS.has_feature("mobile") else 58
	add_child(sun)
	if level:
		for x in [-12,0,12]:
			for z in [-13,6]:
				model("strip",Vector3(x,11,z))
				fill(Vector3(x,10,z),Color("70dbff"),18.,3.)
		spot(Vector3(-3,13,-7),Vector3(0,6,-18),37,16.)
		spot(Vector3(4,12,1),Vector3(0,0,-3),38,8.)
	else:
		desk_lamp()
	if DisplayServer.get_name() != "headless":
		dust(level)

func desk_lamp() -> void:
	spot(Vector3(-23,13,8),Vector3(-11,0,6),36,6.)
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
	motes.visibility_aabb = AABB(Vector3(-22,-6,-22),Vector3(44,24,44))
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	drift.emission_box_extents = Vector3(17,5,17)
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
