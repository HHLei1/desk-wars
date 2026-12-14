extends StaticBody3D

const Rig := preload("res://scripts/comic_rig.gd")
const Text := preload("res://scripts/comic_popup.gd")
var uid: int
var height := 1.85
var hp := 100.
var downed := false
var dest: Vector3
var yaw := 0.
var pitch := 0.
var slot := 0
var dash := false
var age := 0.
var kick := 0.
var slash := 0.
var rig: Rig
var legs := []
var arms := []
var guns := []
var bubble: MeshInstance3D
var tag: Label3D
var bar: Label3D
var nickname: String
var duel: bool

func setup(id: int,peer: Dictionary,pos: Vector3,pvp: bool) -> void:
	uid = id
	duel = pvp
	nickname = peer.name
	position = pos
	dest = pos
	hp = GameState.HEROES[int(peer.hero)][1]
	collision_layer = 16 if duel else 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .43
	capsule.height = height
	shape.shape = capsule
	shape.position.y = height/2
	add_child(shape)
	if duel:
		add_to_group("rival")
	if DisplayServer.get_name() == "headless":
		return
	rig = Rig.new()
	add_child(rig)
	rig.outline = .013
	if peer.hero == 0:
		rig.tube(rig,Vector3(0,.97,0),.39,1.12,Rig.GOLD,-1,6)
		rig.tube(rig,Vector3(0,.5,0),.4,.14,Rig.STEEL,-1,6)
		rig.tube(rig,Vector3(0,1.69,0),.39,.32,Color("ffe3aa"),.11,6)
		rig.tube(rig,Vector3(0,1.93,0),.12,.19,Rig.BLACK,0,6)
	else:
		rig.box(rig,Vector3(0,1.13,0),Vector3(.86,1.27,.64),Rig.WHITE)
		rig.box(rig,Vector3(0,.79,0),Vector3(.89,.6,.67),Rig.BLUE)
		rig.box(rig,Vector3(0,.93,0),Vector3(.9,.19,.68),Rig.RED)
	rig.box(rig,Vector3(0,1.14,-.35),Vector3(.16,.035,.035),Rig.BLACK).rotation.z = .18
	for side in [-1.,1.]:
		var eye := Vector3(side*.155,1.34,-.34)
		rig.ball(rig,eye,.135,Rig.WHITE).scale.z = .48
		rig.ball(rig,eye+Vector3(0,0,-.065),.052,Rig.BLACK)
		rig.box(rig,eye+Vector3(0,.106,-.061),Vector3(.28,.047,.05),Rig.BLACK).rotation.z = side*.26
		var leg := rig.joint(rig,Vector3(.21*side,.52,0))
		legs.append(leg)
		rig.tube(leg,Vector3(0,-.18,0),.071,.38,Rig.BLACK)
		rig.box(leg,Vector3(0,-.39,-.055),Vector3(.25,.2,.4),Rig.RED)
		rig.box(leg,Vector3(0,-.47,-.055),Vector3(.27,.069,.41),Rig.WHITE)
		var arm := rig.joint(rig,Vector3(side*.45,1.09,0))
		arms.append(arm)
		rig.ball(arm,Vector3.ZERO,.115,Rig.BLACK)
		rig.tube(arm,Vector3(0,-.19,-.17),.085,.49,Rig.BLACK).rotation.x = .78
		rig.ball(arm,Vector3(0,-.35,-.36),.145,Rig.WHITE)
	for i in 3:
		guns.append(rig.joint(arms[1],Vector3(0,-.29,-.46)))
	rig.tube(guns[0],Vector3.ZERO,.092,.87,Rig.GOLD,-1,6).rotation.x = PI/2
	rig.tube(guns[0],Vector3(0,0,-.52),.095,.2,Rig.BLACK,0,6).rotation.x = -PI/2
	rig.tube(guns[0],Vector3(0,0,.39),.1,.15,Rig.RED).rotation.x = PI/2
	rig.box(guns[1],Vector3.ZERO,Vector3(.21,.1,.73),Rig.BLACK)
	rig.box(guns[1],Vector3(0,.12,0),Vector3(.24,.15,.77),Rig.RED).rotation.x = .14
	for side in [-1.,1.]:
		rig.box(guns[2],Vector3(side*.1,0,-.32),Vector3(.09,.05,.69),Rig.STEEL).rotation.y = -side*.28
		rig.ring(guns[2],Vector3(side*.11,0,.11),.1,.035,Rig.RED)
	bubble = MeshInstance3D.new()
	bubble.mesh = SphereMesh.new()
	bubble.position.y = 1.
	bubble.scale = Vector3.ONE*2.5
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(.2,.8,1,.22)
	mat.emission_enabled = true
	mat.emission = Color(.05,.55,1)
	bubble.material_override = mat
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	add_child(bubble)
	tag = label(2.48)
	tag.text = nickname
	bar = label(2.18)

func label(y: float) -> Label3D:
	var node := Label3D.new()
	node.font = Text.lettering()
	node.font_size = 48
	node.pixel_size = .005
	node.outline_size = 14
	node.position.y = y
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(node)
	return node

func sync(d: Dictionary) -> void:
	dest = NetManager.vec(d.p)
	if dest.distance_to(position)>4.:
		position = dest
	yaw = d.yaw
	pitch = d.pitch
	slot = int(d.slot)
	hp = d.hp
	dash = d.dash
	downed = d.downed
	visible = not duel or hp>0
	collision_layer = 16 if duel and hp>0 else 0
	if rig:
		bubble.visible = d.guard
		tag.text = "救命！靠近拉起" if downed else nickname
		var fill := clampi(ceili(10.*hp/d.max_hp),0,10)
		bar.text = "▰".repeat(fill)+"▱".repeat(10-fill)
		bar.modulate = Color("ff4040") if duel else Color("60ffc2")

func _physics_process(dt: float) -> void:
	var walking := position.distance_to(dest)>.035
	position = position.lerp(dest,1.-exp(-22.*dt))
	rotation.y = lerp_angle(rotation.y,yaw,1.-exp(-24.*dt))
	if not rig:
		return
	age += dt
	kick = maxf(0.,kick-dt)
	slash = maxf(0.,slash-dt)
	if floori(age*12)==floori((age-dt)*12):
		return
	var step := sin(age*12.) if walking else 0.
	rig.position.y = -.35 if downed else absf(step)*.07
	rig.rotation.x = -1.1 if downed else (-.37 if dash else 0.)
	tag.modulate = Color(1,.2,.2,.75+.25*sin(age*9)) if downed else Color.WHITE
	for i in 2:
		legs[i].rotation.x = step*(.61 if i else -.61)
	arms[0].rotation.x = step*.48-.4
	arms[1].rotation.x = pitch+kick*2.
	arms[1].rotation.y = sin(slash*7.5)*1.8
	for i in 3:
		guns[i].visible = i==(2 if slash>0 else slot)

func hurt(power: float,origin: Vector3) -> void:
	NetManager.relay({k="hurt",dmg=power,p=NetManager.pack(origin)},uid)

func take_hit(amount: float,_force: Vector3,crit: bool,finisher: bool) -> void:
	var weapon := "剪刀斩" if finisher else ("订书机" if NetManager.game.player.slot else "自动铅笔")
	NetManager.relay({k="hit_p",target=uid,dmg=amount,crit=crit,weapon=weapon,from=NetManager.pack(NetManager.game.player.position)},uid)
