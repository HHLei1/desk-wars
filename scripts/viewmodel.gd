extends "res://scripts/comic_rig.gd"

var guns: Array[Node3D] = []
var tips: Array[Node3D] = []
var clicker: Node3D
var jaw: Node3D
var blades: Array[Node3D] = []
var muzzle: OmniLight3D
var guard: OmniLight3D
var clock := 0.
var tick := -1
var kick := 0.

func _ready() -> void:
	scale = Vector3.ONE*.235
	for id in Models.WEAPONS:
		guns.append(Models.mount(self,id,materials,true))
	for i in 2:
		tips.append(guns[i].find_child("Muzzle",true,false))
	clicker = guns[0].find_child("Clicker",true,false)
	jaw = guns[1].find_child("Jaw",true,false)
	for id in ["BladeL","BladeR"]:
		blades.append(guns[2].find_child(id,true,false))

	muzzle = light(self,Vector3.ZERO,Color("ff9b32"),5.,0.)
	guard = light(self,Vector3(-.8,.2,-1),Color("45faff"),4.,0.)
	guard.light_cull_mask = 1
	var key := light(self,Vector3(-.55,.52,-.41),Color("fff3cd"),.75,.007)
	key.light_cull_mask = 2
	pose(0,0,0,0)

func fire(slot: int) -> Vector3:
	kick = 1.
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
	guard.light_energy = 1.5 if shield else 0.
	muzzle.light_energy = maxf(0.,muzzle.light_energy-dt*58.)
	if slash>.32 or tick != floori(clock*12.) or not guns[2 if slash>.32 else slot].visible:
		tick = floori(clock*12.)
		pose(slot,bob,reload_fraction,slash)
		kick = maxf(0.,kick-.65)

func pose(slot: int,bob: float,reload_fraction: float,slash: float) -> void:
	for i in 3:
		guns[i].visible = i==(2 if slash>.32 else slot)
	var root := guns[slot]
	var tilt := sin(PI*reload_fraction)
	root.position = Vector3(.516+.013*sin(bob)-tilt*.14,-.151+.009*cos(2*bob),-1.46+kick*.044)
	root.rotation = Vector3(.071+kick*.12+tilt*.26,.615+tilt*.52,-.04-tilt*.83)
	if slot==1:
		root.position += Vector3(.021,-.026,-.07)
		root.rotation += Vector3(-.052,.055,.04)
	clicker.position.z = tilt*.121-kick*.036
	jaw.rotation.x = .083*(1.-kick)+tilt*.91
	var t := clampf((.65-slash)/.33,0.,1.)
	guns[2].position = Vector3(.42-.82*t,-.23+.155*sin(t*PI),-1.245)
	guns[2].basis = Basis(Vector3.BACK,1.55*t-.68)*Basis(Vector3.RIGHT,.82)
	for i in 2:
		blades[i].rotation.y = (-1 if i else 1)*lerpf(.39,.002,smoothstep(.48,.69,t))
