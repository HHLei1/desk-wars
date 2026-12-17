extends "res://scripts/comic_rig.gd"

enum { NOTE, BATTERY, SNIPER, BOSS, SODA, CLIP }
var kind: int
var torso: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var beacon: OmniLight3D
var frame := -1
var lit := false

var eyes: Array[Node3D] = []
var pupils: Array[Node3D] = []
var brows: Array[Node3D] = []
var rest: Array[Transform3D] = []
var jaw: Node3D
var phase: int
var hammer: Node3D
var punk := false
var spring: Node3D
var stomped := false
var eraser_boss := false

func build(type: int,serial: int) -> void:
	kind = type
	var skin: String = ["enemy_sticky_note","enemy_battery","sniper","boss_alarm_clock","enemy_soda_can","clip"][kind]
	# Both online peers see the same clock. Solo eraser runs get a matching boss.
	eraser_boss = type==BOSS and not NetManager.active and GameState.hero==1
	if eraser_boss:
		skin = "boss_eraser"
	punk = skin=="enemy_soda_can"
	torso = Models.mount(self,skin,materials)
	torso.scale = Vector3.ONE*float({"enemy_sticky_note":.87,"enemy_soda_can":.71,"clip":.81,"enemy_battery":.99,"sniper":1.,"boss_alarm_clock":.72,"boss_eraser":1.}[skin])
	spring = torso.find_child("Spring",true,false)
	phase = serial*17
	jaw = torso.find_child("Jaw",true,false)
	for side in ["L","R"]:
		eyes.append(torso.find_child("Eye"+side,true,false))
		pupils.append(torso.find_child("Pupil"+side,true,false))
		brows.append(torso.find_child("Brow"+side,true,false))
		rest.append(brows.back().transform)
		rest.append(pupils.back().transform)
		arms.append(torso.find_child("Arm"+side,true,false))
		legs.append(torso.find_child("Leg"+side,true,false))
	if kind==SNIPER or kind==BOSS:
		beacon = light(torso,Vector3(0,1.82,.88) if kind==SNIPER else Vector3(0,2.4,1.3),Color("ff2432"),3.,.65)
	hammer = torso.find_child("Clapper",true,false)

func puff(side: float) -> void:
	var dust := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffe3bb")
	ball.material = mat
	dust.mesh = ball
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().get_parent().add_child(dust)
	dust.global_position = global_transform*Vector3(side*.24,.09,-.29)
	dust.scale = Vector3(.29,.19,.19)
	var fade := dust.create_tween().set_parallel()
	fade.tween_property(dust,"scale",Vector3.ZERO,.32)
	fade.tween_property(dust,"position",dust.position+global_basis*Vector3(side*.31,.21,-.4),.32)
	fade.chain().tween_callback(dust.queue_free)

func pose(age: float,dir: Vector3,charging: bool,rushing: bool,hit: bool) -> void:
	if lit != hit:
		lit = hit
		for mat: ShaderMaterial in materials.values():
			mat.set_shader_parameter("flash",3. if hit else 0.)
	if frame == floori(age*12.):
		return
	frame = floori(age*12.)
	var t := floorf(age*12.)/12.
	expression(charging,rushing,hit)
	var stride := sin(t*(6. if kind==BOSS else 11.))
	if hammer:
		hammer.rotation.z = sin(t*21.)*(.61 if charging else .24)
	if punk and frame%3==0 and get_parent().velocity.length_squared()>1.:
		puff(signf(stride))
		if not stomped and global_position.distance_to(get_viewport().get_camera_3d().global_position)<10.8:
			stomped = true
			preload("res://scripts/comic_popup.gd").pop(get_parent().get_parent(),global_position+Vector3(.96,.87,0),"咚！")
	rotation.y = atan2(dir.x,dir.z)
	torso.position.y = absf(stride)*(.138 if kind==NOTE else .073)
	torso.rotation.z = stride*.055
	torso.rotation.x = .23 if charging else (.32 if rushing else .015)
	if charging and punk:
		torso.rotation.z += .16*sin(frame*2.)
		if frame%2==0:
			puff(1.)
	if charging and kind==BATTERY:
		preload("res://scripts/projectile.gd").sparks(get_parent().get_parent(),global_position+Vector3.UP,Color.CYAN,1)
	if spring:
		spring.scale.y = .38 if charging else (1.19 if rushing else 1.)
	if kind==CLIP:
		jaw.scale.y = 1.96 if rushing else (.26 if charging else .84)
	for i in legs.size():
		var swing := stride*(1 if i else -1)
		legs[i].rotation.x = -1.05 if charging and kind==BATTERY else swing*(.75 if kind==NOTE else .34)
		if i<arms.size():
			arms[i].rotation.x = -2.3 if charging else (-1.25 if rushing else -.61-swing*.86)
	if beacon:
		beacon.light_energy = 3.6 if charging else .65

func expression(charge: bool,roar: bool,hurt: bool) -> void:
	var beat := frame+phase
	var chatter := sin(beat*1.47)
	var dart := sin(floorf(beat/9.)*2.7)*.043
	for i in 2:
		var side := i*2.-1.
		var blink := (beat+i)%47<2 and not (charge or roar)
		eyes[i].scale.y = (1.32 if i else .16) if hurt else (.08 if blink else 1.)
		pupils[i].transform = rest[i*2+1]
		pupils[i].position.x += -side*.031 if charge else dart
		pupils[i].scale = Vector3.ONE*(.61 if charge or hurt else 1.)
		brows[i].transform = rest[i*2]
		brows[i].position.y += .164 if hurt else (-.069 if charge else (.083 if roar else chatter*.011))
		brows[i].rotation.z += side*(.33 if charge else (.21 if roar else 0.))
	jaw.scale.y = 1.67 if hurt else (1.84 if roar else (.69+.07*chatter if charge else 1.+.13*chatter))
	jaw.rotation.z = .26 if hurt else 0.
