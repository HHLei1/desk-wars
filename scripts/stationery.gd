extends "res://scripts/comic_rig.gd"

enum { NOTE, COMPASS, SNIPER, BOSS }
var kind: int
var torso: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var beacon: OmniLight3D
var frame := -1
var lit := false

func build(type: int) -> void:
	kind = type
	torso = joint(self,Vector3.ZERO)
	match kind:
		NOTE: sticky()
		COMPASS: compass()
		SNIPER: sniper()
		BOSS: crusher()

func face(y: float,z: float,s: float,angry := false) -> void:
	var mask := joint(torso,Vector3(0,y,z))
	mask.scale = Vector3.ONE*s
	for side in [-1,1]:
		var eye := ball(mask,Vector3(side*.207,0,0),.185,RED if angry else WHITE,4.0 if angry else .35)
		eye.scale = Vector3(1,.95,.52)
		ball(mask,Vector3(side*.165,-.014,.088),.069,WHITE if angry else BLACK).scale.y = 1.45
		ball(mask,Vector3(side*.165-.024,.025,.153),.023,WHITE,1.)
		box(mask,Vector3(side*.222,.147,.11),Vector3(.505,.105,.101),BLACK).rotation.z = side*.37
	for i in 5:
		box(mask,Vector3((i-2)*.075,-.26-.013*abs(i-2),.015),Vector3(.066,.088,.05),WHITE)

func sticky() -> void:
	# Layered pad with a curling lower lip and turned-up dog-ear.
	box(torso,Vector3(0,1.115,0),Vector3(1.14,1.03,.29),Color("ffe335"))
	box(torso,Vector3(0,1.535,.15),Vector3(1.14,.17,.024),GOLD)
	for i in 3:
		box(torso,Vector3(.115,.57-i*.064,.016+i*.044),Vector3(.91,.105,.29),Color("ffe335")).rotation.x = -.22-i*.24
	var fold := PrismMesh.new()
	fold.size = Vector3(.31,.31,.09)
	fold.left_to_right = 0
	part(torso,fold,Vector3(-.43,.64,.205),GOLD).rotation.z = -PI/2
	face(1.07,.16,1.)
	for side in [-1,1]:
		var arm := joint(torso,Vector3(side*.52,.93,0))
		arms.append(arm)
		box(arm,Vector3(side*.14,-.115,0),Vector3(.115,.42,.105),BLACK).rotation.z = side*.75
		ball(arm,Vector3(side*.29,-.23,.045),.157,WHITE)
		var leg := joint(torso,Vector3(side*.29,.48,0))
		legs.append(leg)
		tube(leg,Vector3(0,-.18,0),.068,.39,BLACK)
		ball(leg,Vector3(0,-.36,.058),.14,RED).scale = Vector3(1,.8,1.48)

func compass() -> void:
	for side in [-1,1]:
		var leg := joint(torso,Vector3(0,1.53,0))
		legs.append(leg)
		leg.rotation.z = side*.29
		box(leg,Vector3(0,-.62,0),Vector3(.159,1.24,.19),STEEL)
		box(leg,Vector3(0,-.7,.1),Vector3(.06,.65,.026),BLACK)
		tube(leg,Vector3(0,-1.1,0),.135,.2,BLUE)
		tube(leg,Vector3(0,-1.38,0),.008,.39,WHITE,.089)
	tube(torso,Vector3(0,1.56,0),.39,.42,BLUE).rotation.x = PI/2
	tube(torso,Vector3(0,1.96,0),.131,.33,GOLD)
	face(1.56,.216,.82)

func sniper() -> void:
	tube(torso,Vector3(0,1.08,0),.259,1.66,WHITE)
	tube(torso,Vector3(0,.26,0),.028,.45,STEEL,.25)
	tube(torso,Vector3(0,1.74,0),.299,.94,RED)
	tube(torso,Vector3(0,2.24,0),.178,.128,BLACK)
	for i in 4:
		tube(torso,Vector3(0,.48+i*.106,0),.27,.051,RED)
	box(torso,Vector3(.31,1.53,-.12),Vector3(.119,1.17,.13),STEEL)
	for i in 2:
		tube(torso,Vector3(0,1.52,.25+i*.17),.37-i*.07,.32,BLACK if i==0 else STEEL).rotation.x = PI/2
	ball(torso,Vector3(0,1.52,.575),.245,RED,4.).scale.z = .44
	ball(torso,Vector3(-.074,1.6,.668),.058,WHITE,2.)
	for side in [-1,1]:
		box(torso,Vector3(side*.19,1.78,.55),Vector3(.41,.075,.08),BLACK).rotation.z = side*.29
	beacon = light(torso,Vector3(0,1.52,.86),RED,3.,.65)

func crusher() -> void:
	outline = .035
	box(torso,Vector3(0,2.1,-.4),Vector3(2.46,2.97,.78),Color("a24c22"))
	box(torso,Vector3(0,2.1,.28),Vector3(2.32,2.72,.85),Color("284057"))
	for i in 11:
		box(torso,Vector3((i-5)*.201,2.1,.713),Vector3(.18,2.49,.092),Color("354968"))
	for y in [.82,3.43]:
		box(torso,Vector3(0,y,0),Vector3(2.54,.27,1.68),GOLD)
		for i in 6:
			ball(torso,Vector3(-1+i*.4,y,.849),.077,STEEL)
	face(2.31,.81,2.12,true)
	for side in [-1,1]:
		var arm := joint(torso,Vector3(side*1.44,2.74,0))
		arms.append(arm)
		ball(arm,Vector3.ZERO,.475,GOLD)
		tube(arm,Vector3(0,-.72,0),.29,1.21,STEEL)
		box(arm,Vector3(0,-1.38,0),Vector3(.96,1.05,1.08),BLACK)
		for i in 3:
			box(arm,Vector3((i-1)*.303,-1.43,.56),Vector3(.273,.69,.24),Color("b95a29"))
		box(arm,Vector3(0,-.93,0),Vector3(1,.22,1.15),GOLD)
		var leg := joint(torso,Vector3(side*.66,.82,0))
		legs.append(leg)
		tube(leg,Vector3(0,-.25,0),.32,.61,STEEL)
		box(leg,Vector3(0,-.56,.11),Vector3(.91,.51,1.21),BLACK)
	beacon = light(torso,Vector3(0,2.3,1.27),RED,3.,1.)

func pose(age: float,dir: Vector3,charging: bool,rushing: bool,hit: bool) -> void:
	if lit != hit:
		lit = hit
		for mat: ShaderMaterial in materials.values():
			mat.set_shader_parameter("flash",3. if hit else 0.)
	if frame == floori(age*12.):
		return
	frame = floori(age*12.)
	var t := floorf(age*12.)/12.
	var stride := sin(t*(6. if kind==BOSS else 11.))
	rotation.y = atan2(dir.x,dir.z)
	torso.position.y = absf(stride)*(.138 if kind==NOTE else .073)
	torso.rotation.z = stride*.055
	torso.rotation.x = .23 if charging else (.32 if rushing else .015)
	for i in legs.size():
		var swing := stride*(1 if i else -1)
		legs[i].rotation.x = -1.05 if charging and kind==COMPASS else swing*(.75 if kind==NOTE else .34)
		if i<arms.size():
			arms[i].rotation.x = -2.3 if charging else (-1.25 if rushing else -.29-swing*.56)
	if beacon:
		beacon.light_energy = 3.6 if charging else .65
