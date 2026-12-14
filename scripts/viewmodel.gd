extends "res://scripts/comic_rig.gd"

var guns: Array[Node3D] = []
var clicker: Node3D
var jaw: Node3D
var blades: Array[Node3D] = []
var muzzle: OmniLight3D
var guard: OmniLight3D
var clock := 0.
var tick := -1
var kick := 0.

func _ready() -> void:
	first_person = true
	outline = .004
	scale = Vector3.ONE*.235
	for i in 3:
		guns.append(joint(self,Vector3.ZERO))
	pencil(guns[0])
	stapler(guns[1])
	scissors(guns[2])
	muzzle = light(self,Vector3.ZERO,Color("ff9b32"),5.,0.)
	guard = light(self,Vector3(-.8,.2,-1),Color("45faff"),4.,0.)
	guard.light_cull_mask = 1
	var key := light(self,Vector3(-.55,.52,-.41),Color("fff3cd"),.75,.034)
	key.light_cull_mask = 2
	pose(0,0,0,0)

func hand(parent: Node3D,at: Vector3) -> void:
	var palm := joint(parent,at)
	ball(palm,Vector3(.046,-.066,0),.106,Color("283577")).scale.z = 1.31
	for i in 4:
		var finger := ball(palm,Vector3(-.061,-.049,i*.056-.084),.044,WHITE)
		finger.scale = Vector3(1.,1.48,.68)
	ball(palm,Vector3(.063,.011,.041),.052,WHITE).scale.z = 1.79
	tube(palm,Vector3(.081,-.164,.026),.108,.073,RED)
	tube(palm,Vector3(.115,-.29,.038),.103,.22,BLUE).rotation.z = .31

func barrel(parent: Node3D,z: float,r: float,h: float,c: Color,tip := -1.,sides := 16) -> MeshInstance3D:
	var piece := tube(parent,Vector3(0,0,z),r,h,c,tip,sides)
	piece.rotation.x = -PI/2
	return piece

func pencil(root: Node3D) -> void:
	barrel(root,.027,.078,.637,GOLD,-1,6)
	barrel(root,-.335,.069,.246,BLACK)
	for i in 11:
		barrel(root,-.446+i*.022,.073,.011,STEEL if i%5==0 else Color("435370"))
	barrel(root,-.524,.069,.139,STEEL,.019)
	barrel(root,-.622,.016,.069,BLACK)
	barrel(root,.255,.081,.027,BLACK)
	barrel(root,.31,.081,.079,STEEL)
	clicker = joint(root,Vector3.ZERO)
	barrel(clicker,.263,.042,.172,STEEL)
	barrel(clicker,.37,.056,.092,RED)
	box(root,Vector3(-.041,.078,.168),Vector3(.039,.014,.281),STEEL)
	box(root,Vector3(-.041,.065,.038),Vector3(.039,.026,.023),WHITE)
	for i in 3:
		barrel(root,-.159+i*.021,.079,.009,RED,-1,6)
	hand(root,Vector3(0,0,-.054))

func stapler(root: Node3D) -> void:
	box(root,Vector3(0,-.064,-.109),Vector3(.196,.05,.787),STEEL)
	box(root,Vector3(0,-.091,-.109),Vector3(.183,.021,.79),BLACK)
	box(root,Vector3(0,-.031,-.423),Vector3(.15,.018,.131),WHITE)
	jaw = joint(root,Vector3(0,.008,.233))
	box(jaw,Vector3(0,.061,-.327),Vector3(.205,.099,.761),RED)
	box(jaw,Vector3(0,.109,-.345),Vector3(.162,.028,.618),Color("ff3842"))
	box(jaw,Vector3(0,-.009,-.354),Vector3(.139,.055,.684),STEEL)
	for i in 12:
		box(jaw,Vector3(-.071,-.014,-.65+i*.026),Vector3(.008,.038,.012),WHITE)
	for i in 6:
		ring(root,Vector3(0,-.034+i*.015,.038),.045,.005,GOLD)
	tube(root,Vector3(0,.011,.227),.058,.224,BLACK).rotation.z = PI/2
	hand(root,Vector3(0,-.069,.034))

func scissors(root: Node3D) -> void:
	for side in [-1,1]:
		var blade := joint(root,Vector3(0,side*.013,0))
		blades.append(blade)
		var mesh := PrismMesh.new()
		mesh.size = Vector3(.091,.58,.021)
		mesh.left_to_right = .5+side*.41
		part(blade,mesh,Vector3(0,0,-.285),WHITE if side==1 else STEEL).rotation.x = -PI/2
		box(blade,Vector3(0,0,.067),Vector3(.046,.021,.15),STEEL)
		ring(blade,Vector3(0,0,.194),.079,.024,RED).scale.z = 1.23
	tube(root,Vector3.ZERO,.038,.061,GOLD)

func fire(slot: int) -> Vector3:
	kick = 1.
	tick = -1
	muzzle.position = guns[slot].transform * (Vector3(0,0,-.665) if slot==0 else Vector3(0,.08,-.55))
	muzzle.light_cull_mask = 1
	muzzle.light_energy = 5.
	return muzzle.global_position

func update(dt: float,slot: int,bob: float,reload_fraction: float,slash: float,shield: bool) -> void:
	clock += dt
	guard.light_energy = 1.5 if shield else 0.
	muzzle.light_energy = maxf(0.,muzzle.light_energy-dt*58.)
	if tick != floori(clock*12.) or not guns[2 if slash>.32 else slot].visible:
		tick = floori(clock*12.)
		pose(slot,bob,reload_fraction,slash)
		kick = maxf(0.,kick-.65)

func pose(slot: int,bob: float,reload_fraction: float,slash: float) -> void:
	for i in 3:
		guns[i].visible = i==(2 if slash>.32 else slot)
	var root := guns[slot]
	var tilt := sin(PI*reload_fraction)
	root.position = Vector3(.308+.013*sin(bob)-tilt*.14,-.213+.009*cos(2*bob),-.744+kick*.044)
	root.rotation = Vector3(.143+kick*.12+tilt*.26,.334+tilt*.52,-.12-tilt*.83)
	clicker.position.z = tilt*.121-kick*.036
	jaw.rotation.x = .142*(1.-kick)+tilt*.91
	var t := clampf((.65-slash)/.33,0.,1.)
	guns[2].position = Vector3(.38-.76*t,-.27+.21*sin(t*PI),-.78)
	guns[2].basis = Basis(Vector3.BACK,1.35*t-.43)*Basis(Vector3.RIGHT,1.13)
	for i in 2:
		blades[i].rotation.y = (1 if i else -1)*(.49 if t<.48 else .042)
