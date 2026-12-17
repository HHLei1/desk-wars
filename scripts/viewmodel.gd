extends "res://scripts/comic_rig.gd"

var guns: Array[Node3D] = []
var tips: Array[Node3D] = []
var rest_transforms := {}
var hands: Array[Node3D] = []
var mags: Array[Node3D] = []
var loads: Array[Node3D] = []
var bolt: Node3D
var cover: Node3D
var pump: Node3D
var blades: Array[Node3D] = []
var muzzle: OmniLight3D
var guard: OmniLight3D
var clock := 0.
var tick := -1
var since_shot := 1.

func _ready() -> void:
	scale = Vector3.ONE*.235
	for id in Models.WEAPONS:
		guns.append(Models.mount(self,id,materials,true))
		var gun := guns.back() as Node3D
		rest_transforms[gun] = gun.transform
		for part in gun.find_children("*","Node3D",true,false):
			rest_transforms[part] = part.transform
	for i in 2:
		tips.append(guns[i].find_child("Muzzle",true,false))
		hands.append(guns[i].find_child("SupportHand",true,false))
		mags.append(guns[i].find_child("Mag",true,false))
		loads.append(mags[i].find_child("Load",true,false))
	bolt = guns[0].find_child("ChargeHandle",true,false)
	cover = guns[1].find_child("TopCover",true,false)
	pump = guns[1].find_child("Pump",true,false)
	for id in ["BladeL","BladeR"]:
		blades.append(guns[2].find_child(id,true,false))

	muzzle = light(self,Vector3.ZERO,Color("ff9b32"),5.,0.)
	guard = light(self,Vector3(-.8,.2,-1),Color("45faff"),4.,0.)
	guard.light_cull_mask = 1
	var key := light(self,Vector3(-.55,.52,-.41),Color("fff3cd"),.75,.007)
	key.light_cull_mask = 2
	pose(0,0,0,0)

func fire(slot: int) -> Vector3:
	since_shot = 0.
	tick = -1
	muzzle.global_position = tips[slot].global_position
	preload("res://scripts/projectile.gd").star(tips[slot],.135)
	muzzle.light_cull_mask = 1
	muzzle.light_energy = 5.
	return muzzle.global_position

func update(dt: float,slot: int,bob: float,reload_fraction: float,slash: float,shield: bool) -> void:
	# Camera projection offsets move the eye independently of its child nodes.
	var camera := get_parent() as Camera3D
	position = Vector3(camera.h_offset,camera.v_offset,0)
	clock += dt
	since_shot += dt
	guard.light_energy = 1.5 if shield else 0.
	muzzle.light_energy = maxf(0.,muzzle.light_energy-dt*58.)
	var frame := floori(clock*12.)
	if slash>.32 or reload_fraction>0 or since_shot<.55 or tick!=frame or not guns[slot].visible:
		tick = frame
		pose(slot,bob,reload_fraction,slash)

func reset_action() -> void:
	since_shot = 1.
	for payload in loads:
		payload.visible = true
	for part in rest_transforms:
		part.transform = rest_transforms[part]

# Offsets are in receiver space. Rotate around the authored origin, retaining
# the imported axes and scale even when an action is interrupted.
func offset(part: Node3D,delta: Vector3,turn := Basis.IDENTITY) -> void:
	var rest: Transform3D = rest_transforms[part]
	part.transform = Transform3D(turn*rest.basis,rest.origin+delta)

func pulse(t: float,a: float,b: float,c: float,d: float) -> float:
	return smoothstep(a,b,t)-smoothstep(c,d,t)

func pose(slot: int,bob: float,reload_fraction: float,slash: float) -> void:
	var active := 2 if slash>.32 else slot
	for i in 3:
		guns[i].visible = i==active
	if active==2:
		snips(bob,slash)
		return
	var t := 1.-reload_fraction
	var tilt := pulse(t,0.,.22,.8,1.)
	if active==0:
		var kick := 1.-smoothstep(0.,.145,since_shot)
		var at := Vector3(.415+.012*sin(bob),-.215+.008*cos(2*bob),-1.46+kick*.076)
		at += Vector3(-.18,.097,-.074)*tilt
		offset(guns[0],at,Basis.from_euler(Vector3(.071+kick*.034,.21+.55*tilt,-.04-.44*tilt)))
		rifle_reload(t,kick)
	else:
		var kick := 1.-smoothstep(0.,.29,since_shot)
		var at := Vector3(.407+.016*sin(bob),-.366+.011*cos(2*bob),-1.63+kick*.098)
		at += Vector3(-.19,.002,-.174)*tilt
		offset(guns[1],at,Basis.from_euler(Vector3(.032+kick*.136-.050*tilt,.22+.54*tilt,.025+.32*tilt)))
		shotgun_reload(t)

func rifle_reload(t: float,kick: float) -> void:
	var grip := pulse(t,.03,.2,.61,.76)
	var pull := pulse(t,.2,.37,.44,.61)
	var mag := Vector3(0,-.36,-.084)*pull
	mag += Vector3(-.105,-.08,0)*pulse(t,.31,.4,.42,.5)
	mag.y -= .45*pulse(t,.31,.396,.416,.506)
	loads[0].visible = t<.2 or t>=.4
	offset(mags[0],mag)
	var rack := pulse(t,.76,.816,.82,.876)
	var slide := Vector3.BACK*(rack*.094-kick*.036)
	offset(bolt,slide)
	var reach := pulse(t,.61,.76,.876,1.)
	var hand := mag+Vector3(0,-.17,.197)*grip
	hand += (Vector3(-.211,.108,.472)+slide)*reach
	hand.x -= .12*(pulse(t,.04,.105,.11,.2)+pulse(t,.88,.93,.94,1.))
	offset(hands[0],hand,Basis(Vector3.RIGHT,.23*grip))

func shotgun_reload(t: float) -> void:
	var hinge := Basis(Vector3.RIGHT,1.05*pulse(t,.12,.23,.72,.789))
	offset(cover,Vector3.ZERO,hinge)
	var lift := pulse(t,.3,.39,.53,.636)
	var mag := Vector3.UP*.165*lift+Vector3.LEFT*.29*pulse(t,.37,.449,.47,.56)
	mag.y -= .59*pulse(t,.415,.466,.472,.533)
	loads[1].visible = t<.27 or t>=.468
	offset(mags[1],mag)
	var stroke := pulse(t,.862,.926,.94,1.) if t<1. else pulse(since_shot,.145,.27,.31,.455)
	var rack := .142*stroke
	offset(pump,Vector3.BACK*rack)
	var reach := pulse(t,.0,.12,.789,.862)
	var grip := pulse(t,.23,.3,.636,.72)
	var lid := Vector3(0,.057,.224)+hinge*Vector3(-.173,.062,-.356)
	var target := lid.lerp(Vector3(-.151,.067,-.12)+mag,grip)
	var rest: Transform3D = rest_transforms[hands[1]]
	var delta := (target-rest.origin)*reach+Vector3.BACK*rack
	delta.x -= .127*(pulse(t,.0,.054,.058,.12)+pulse(t,.789,.82,.825,.862))
	offset(hands[1],delta,Basis(Vector3.BACK,-.68*reach))

func snips(bob: float,slash: float) -> void:
	var time := floorf(clock*12.)/12.
	var angle := .205-.127*pow(maxf(0.,sin(time*4.2)),4.)*absf(sin(time*13.))
	var at := Vector3(.436+.016*sin(1.36*bob),-.197+.012*cos(2.72*bob),-1.31)
	var roll := .33
	if slash>.32:
		var t := clampf((.65-slash)/.33,0.,1.)
		angle = lerpf(.39,.002,smoothstep(.48,.69,t))
		at = Vector3(.43-.836*t,-.213+.148*sin(t*PI),-1.245)
		roll = 1.55*t-.68
	elif slash>0.:
		var recover := smoothstep(.0,.32,slash)
		at = at.lerp(Vector3(-.406,-.213,-1.245),recover)
		roll = lerpf(roll,.87,recover)
		angle = lerpf(angle,.002,recover)
	offset(guns[2],at,Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,.82))
	for i in 2:
		offset(blades[i],Vector3.ZERO,Basis(Vector3.UP,(-1 if i else 1)*angle))
