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
var blade_rest: Array[Transform3D] = []
var blades: Array[Node3D] = []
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
	var body := Rig.Models.mount(rig,"pencil" if peer.hero==0 else "eraser",rig.materials)
	body.rotation.y = PI
	for side in ["L","R"]:
		legs.append(body.find_child("Leg"+side,true,false))
		arms.append(body.find_child("Arm"+side,true,false))
	for weapon_id in Rig.Models.WEAPONS:
		var gun := Rig.Models.mount(arms[1],weapon_id,rig.materials)
		for hand in gun.find_children("*Hand","Node3D",true,false):
			hand.hide()
		for fingers in gun.find_children("Digits*","Node3D",true,false):
			fingers.hide()
		gun.position = Vector3(.36,-.4,.73)
		gun.rotation.y = PI
		gun.scale = Vector3.ONE*1.17
		guns.append(gun)

	for blade_name in ["BladeL","BladeR"]:
		blades.append(guns[2].find_child(blade_name,true,false))
		blade_rest.append(blades.back().transform)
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
	slot = clampi(int(d.slot),0,2)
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
	arms[1].rotation.x = -pitch-kick*2.
	arms[1].rotation.y = sin(slash*7.5)*1.8
	for i in 2:
		var angle := .4*smoothstep(.1,.24,slash) if slash>0 else .18+.05*sin(age*5.)
		blades[i].transform = blade_rest[i].rotated_local(Vector3.UP,(-1 if i else 1)*angle)
	for i in 3:
		guns[i].visible = i==(2 if slash>0 else slot)

func hurt(power: float,origin: Vector3) -> void:
	NetManager.relay({k="hurt",dmg=power,p=NetManager.pack(origin)},uid)

func take_hit(amount: float,_force: Vector3,crit: bool,finisher: bool) -> void:
	var weapon := "剪刀斩" if finisher else ("订书霰弹" if NetManager.game.player.slot else "自动铅笔")
	NetManager.relay({k="hit_p",target=uid,dmg=amount,crit=crit,weapon=weapon,from=NetManager.pack(NetManager.game.player.position)},uid)
