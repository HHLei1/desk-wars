extends Node3D

const TOON := preload("res://shaders/comic_toon.gdshader")
const OUTLINE := preload("res://shaders/comic_outline.gdshader")
const COLORS := [Color("2258de"),Color("dc2143"),Color("00ad80")]
const TITLES := ["数学", "历史", "生物"]
const PAPER := Color("fff2cd")
const DARK := Color("19203c")
const GOLD := Color("ffbf28")
var markers: Array[Marker3D] = []
var grid := AStarGrid2D.new()
var edge: int
var paints := {}
var lettering := preload("res://scripts/comic_popup.gd").lettering()

func paint(color: Color, outlined: bool=true, wood: bool=false) -> ShaderMaterial:
	var key := str(color,outlined,wood)
	if paints.has(key):
		return paints[key]
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("paint",color)
	mat.set_shader_parameter("oak",wood)
	if outlined:
		var border := ShaderMaterial.new()
		border.shader = OUTLINE
		border.set_shader_parameter("width",0.048)
		mat.next_pass = border
	paints[key] = mat
	return mat

func shape(mesh: PrimitiveMesh,p: Vector3,mat: Material) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	mesh.material = mat
	add_child(obj)
	obj.position = p
	return obj

func box(p: Vector3,size: Vector3,c: Color,outline: bool=true,wood: bool=false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return shape(mesh,p,paint(c,outline,wood))

func cylinder(p: Vector3,r: float,h: float,c: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	return shape(mesh,p,paint(c))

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

func model(id: String,p: Vector3,size: Vector3) -> bool:
	var path := "res://assets/models/"+id+".glb"
	if not ResourceLoader.exists(path):
		return false
	var scene := load(path) as PackedScene
	var obj := scene.instantiate() as Node3D
	add_child(obj)
	obj.position = p
	obj.scale = size
	return true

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
	if model("textbook",p,size):
		return
	var color: Color = COLORS[n%3]
	box(p,size-Vector3(0.13,0.12,0.11),PAPER)
	for side in [-1,1]:
		box(p+Vector3(0,side*(size.y/2-0.055),0),Vector3(size.x,0.11,size.z),color)
	var front := p+Vector3(0,0,size.z/2)
	box(front,Vector3(size.x,size.y,0.12),color)
	for side in [-1,1]:
		box(front+Vector3(side*size.x*0.39,0,0.067),Vector3(0.14,size.y,0.02),GOLD,false)
	label(TITLES[n%3],front+Vector3(0,0,0.09),minf(size.y*0.012,size.x*0.002))
	label(TITLES[n%3],p+Vector3(0,size.y/2+0.02,0),size.x*0.0024,Vector3(-PI/2,0,0))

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
	cylinder(area.position,2.55,0.03,Color("23146d"))
	luminous(cylinder(area.position,2.61,.017,Color("3565ff")),1.7)
	fill(area.position+Vector3.UP*.67,Color("337fff"),5.,2.6)
	for i in 9:
		var radial := Vector3(cos(i*2.4),0,sin(i*2.4))
		cylinder(area.position+radial*2.25,0.4+i*0.055,0.028,DARK)
		cylinder(area.position+radial*3.25,0.12,0.025,DARK)
		if i%3 == 0:
			cylinder(area.position+radial*1.9,0.21,0.04,Color("5670bc")).scale.x = 2

func holder(x: float,z: float) -> void:
	var p := Vector3(x,2,z)
	solid(p+Vector3.UP,Vector3(2.6,6,2.6))
	if model("pencil_holder",p,Vector3(2.6,4,2.6)):
		return
	cylinder(p,1.3,4,COLORS[0])
	cylinder(p+Vector3.UP*1.91,1.37,0.2,GOLD)
	for i in 7:
		var a := i*TAU/7
		var stick := cylinder(p+Vector3(cos(a),2.5+i*0.19,sin(a)),0.21,5,COLORS[i%3] if i%2 else GOLD)
		stick.rotation.z = -cos(a)*0.18
		cylinder(stick.position+stick.basis.y*2.5,0.22,0.44,Color("ff8e9b")).rotation = stick.rotation

func bridge() -> void:
	var p := Vector3(0,2.31,0)
	var size := Vector3(9,0.18,2.2)
	solid(p,size,false)
	if model("ruler",p,size):
		return
	box(p,size,GOLD)
	for i in 45:
		var length := 0.86 if i%5 == 0 else 0.4
		box(Vector3(-4.4+i*0.2,2.41,1.1-length/2),Vector3(0.045,0.025,length),DARK,false)
		if i%5 == 0:
			label(str(i/5.0),Vector3(-4.4+i*0.2,2.44,-0.36),0.008,Vector3(-PI/2,0,0))

func podium() -> void:
	var p := Vector3(0,6,-19)
	if not model("chalkboard",p,Vector3(38,12,0.6)):
		box(p,Vector3(38,12,0.6),Color("11604f"))
		for y in [0.45,11.9]:
			box(Vector3(0,y,-18.6),Vector3(39,0.48,0.65),GOLD)
		label("期 末 决 战",Vector3(0,8,-18.6),0.043,Vector3(0,0,0.045))
		label("今日考题     ２＋２＝５？     请订正！",Vector3(0,5,-18.6),0.023)
		for i in 3:
			box(Vector3(9.5+(i-1)*.75,6.7 if i==1 else 8.,-18.6),Vector3(3,.084,.055),PAPER,false).rotation.z = (1-i)*PI/3
		label("∠ 60°",Vector3(12.3,8.55,-18.6),.016,Vector3(0,0,-.09))
		for i in 9:
			box(Vector3(-14+i*0.43,6+sin(i*0.6),-18.6),Vector3(0.6,0.06,0.05),PAPER,false).rotation.z = cos(i*0.6)
	for side in [-1,1]:
		var ramp := Vector3(side*7,0.97,4.7)
		solid(ramp,Vector3(3,0.24,6),true,0.35)
		box(ramp,Vector3(3,0.24,6),GOLD).rotation.x = 0.35
		book(Vector3(side*7,1.05,0),Vector3(6,2.1,4),side+1)
		var case_pos := Vector3(side*4,0.7,-8)
		solid(case_pos,Vector3(5,1.4,2.6))
		box(case_pos,Vector3(5,1.4,2.6),COLORS[0])
		label("彩色粉笔",case_pos+Vector3(0,0,1.32),0.016)
		for i in 9:
			cylinder(case_pos+Vector3(i*0.51-2,0.9,0),0.19,2,PAPER).rotation.x = PI/2
	var globe := SphereMesh.new()
	globe.radius = 2
	globe.height = 4
	shape(globe,Vector3(13,3,-11),paint(COLORS[0]))
	cylinder(Vector3(13,1,-11),0.44,2,GOLD)
	solid(Vector3(13,2.5,-11),Vector3(3.5,5,3.5))
	for i in 6:
		var patch := cylinder(Vector3(13+sin(i)*1.76,3+cos(i*4)*0.6,-11+cos(i)*1.76),0.75,0.38,COLORS[2])
		patch.rotation = Vector3(PI/2,i,0)

func build(level: int) -> void:
	classroom(level)
	edge = 17+level*2
	grid.region = Rect2i(1-edge,1-edge,2*edge-1,2*edge-1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var size := Vector3(edge*2,1,edge*2)
	solid(Vector3.DOWN*0.5,size,false)
	if not model("desk",Vector3.DOWN*0.5,size):
		box(Vector3.DOWN*0.5,size,Color("e7a35d"),true,true)
	for side in [-1,1]:
		for axis in 2:
			var wall := Vector3(side*(edge+0.5),5,0) if axis else Vector3(0,5,side*(edge+0.5))
			solid(wall,Vector3(1,10,edge*2) if axis else Vector3(edge*2,10,1),false)
			if level and not axis and side == -1:
				continue
			for i in 10:
				var unit := edge*0.2
				var h := 3.8+sin(i*1.42)*1.3
				var offset := (i-4.5)*unit
				var pos := Vector3(wall.x,h/2,offset) if axis else Vector3(offset,h/2,wall.z)
				var dims := Vector3(1,h,unit) if axis else Vector3(unit,h,1)
				box(pos,dims,COLORS[(i+axis)%3])
				for y in [0.4,h-0.55,h-0.32]:
					box(Vector3(pos.x,y,pos.z),Vector3(dims.x+0.05,0.11,dims.z+0.05),PAPER,false)
				var angle: float = -side*PI/2 if axis else (PI if side == 1 else 0.0)
				label(TITLES[(i+axis)%3],pos+Vector3(sin(angle),0,cos(angle))*0.54,0.009,Vector3(0,angle,0))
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
				book(Vector3(side*7,0.6+i*1.2,0),Vector3(6,1.2,4.5),i+side+1)
			book(Vector3(side*7,0.59,3.6),Vector3(4,1.18,2.7),side+1)
			book(Vector3(side*3,0.64,-9),Vector3(4,1.28,2.5),2)
			ink(side*9,-side*6)
		bridge()
	# A zippered pencil case along the back edge.
	var case_pos := Vector3(0,0.76,edge-0.84)
	solid(case_pos,Vector3(9,1.52,1.68))
	if not model("pencil_case",case_pos,Vector3(9,1.52,1.68)):
		box(case_pos,Vector3(9,1.52,1.68),Color("ef3750"))
		box(case_pos+Vector3(0,0.38,-0.86),Vector3(9,0.21,0.08),DARK)
		for i in 38:
			box(case_pos+Vector3(-4.42+i*0.235,0.38,-0.91),Vector3(0.12,0.15,0.04),PAPER,false)
		box(case_pos+Vector3(-3,0.1,-1),Vector3(0.34,0.74,0.13),GOLD).rotation.z = 0.23
	lighting(level)

# Oversized classroom scenery beyond the playable tabletop.
func classroom(level: int) -> void:
	var pane := ShaderMaterial.new()
	pane.shader = preload("res://shaders/window.gdshader")
	pane.set_shader_parameter("dusk",level==1)
	var wall := Color("8a77ae") if level else Color("e3906c")
	for side in [-1,1]:
		box(Vector3(side*44,14,0),Vector3(1,54,88),wall,false)
		box(Vector3(0,14,side*44),Vector3(88,54,1),wall,false)
		for i in 4:
			var x := -30+i*20
			var z: float = side*43.2
			box(Vector3(x,14,z),Vector3(18,24,0.35),DARK)
			box(Vector3(x,14,z-side*0.29),Vector3(17,23,0.3),Color("99dbff")).mesh.material = pane
			box(Vector3(x,14,z-side*0.56),Vector3(0.45,24,0.33),PAPER)
			box(Vector3(x,18,z-side*0.56),Vector3(18,0.43,0.33),PAPER)
			box(Vector3(x,25,z-side*0.6),Vector3(19,2,1.2),COLORS[0])
			box(Vector3(side*43,12,x),Vector3(0.4,16,14),COLORS[i%3])
			label(["勤","学","善","思"][i],Vector3(side*42.7,12,x),0.11,Vector3(0,-side*PI/2,0))
	box(Vector3(0,38,0),Vector3(90,1,90),PAPER)
	for x in [-22,0,22]:
		for z in [-25,0,25]:
			box(Vector3(x,36,z),Vector3(15,1,4),DARK)
			box(Vector3(x,35.4,z),Vector3(14,0.3,3),Color.WHITE)
	# Keep the surrounding room from eclipsing the tabletop sun.
	for child in get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func luminous(obj: MeshInstance3D,energy: float) -> void:
	var mat := obj.mesh.material.duplicate() as ShaderMaterial
	mat.set_shader_parameter("glow",energy)
	obj.mesh.material = mat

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
	film.ambient_light_color = Color("8697fb") if level else Color("adb3fa")
	film.ambient_light_energy = .26 if level else .37
	film.tonemap_mode = Environment.TONE_MAPPER_ACES
	film.glow_enabled = true
	film.glow_intensity = .67
	film.fog_enabled = true
	film.fog_light_color = Color("494983") if level else Color("ffc183")
	film.fog_density = .007 if level else .0036
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38 if level else -24,-121,0)
	sun.light_color = Color("77aeff") if level else Color("ffad64")
	sun.light_energy = .72 if level else 2.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42 if OS.has_feature("web") or OS.has_feature("mobile") else 58
	add_child(sun)
	if level:
		for x in [-12,0,12]:
			for z in [-13,6]:
				luminous(box(Vector3(x,11,z),Vector3(8,.18,.6),Color("bfffff")),4.)
				fill(Vector3(x,10,z),Color("70dbff"),18.,3.)
		spot(Vector3(-3,13,-7),Vector3(0,6,-18),37,16.)
		spot(Vector3(4,12,1),Vector3(0,0,-3),38,8.)
	else:
		desk_lamp()
	if DisplayServer.get_name() != "headless":
		dust(level)

func desk_lamp() -> void:
	cylinder(Vector3(15,.22,-13),1.81,.45,DARK)
	var elbow := Vector3(16,6,-13)
	var cap := Vector3(9,9,-13)
	for end: Vector3 in [Vector3(15,0,-13),cap]:
		for z in [-.39,.39]:
			var bar := box((elbow+end)/2+Vector3(0,0,z),Vector3(.28,end.distance_to(elbow),.24),DARK)
			bar.rotation.z = atan2(elbow.x-end.x,end.y-elbow.y)
		cylinder(end,.56,1.25,GOLD).rotation.x = PI/2
	cylinder(elbow,.58,1.31,GOLD).rotation.x = PI/2
	var shade := CylinderMesh.new()
	shade.bottom_radius = 2.25
	shade.top_radius = .68
	shade.height = 2.5
	var hood := shape(shade,cap,paint(Color("ee3724")))
	hood.rotation.z = -.52
	var bulb := cap-hood.basis.y*1.32
	var diffuser := cylinder(bulb,2.11,.12,Color("fff4ac"))
	diffuser.rotation = hood.rotation
	luminous(diffuser,4.)
	spot(bulb-hood.basis.y*.55,Vector3(3,0,-9),36,7.)
	var shaft := ShaderMaterial.new()
	shaft.shader = preload("res://shaders/shaft.gdshader")
	for i in 8:
		var quad := QuadMesh.new()
		quad.size = Vector2(1.+(i%3)*2.,39)
		var ray := shape(quad,Vector3(-9+i*2,7,-15+i*3),shaft)
		ray.rotation.z = 1.1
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
	speck.size = Vector3.ONE*.028
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color("aeefff") if level else Color("ffdb88")
	mat.emission_energy_multiplier = 2.
	speck.material = mat
	motes.draw_pass_1 = speck
	motes.position.y = 5
	add_child(motes)
