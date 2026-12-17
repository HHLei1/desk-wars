extends Node

const BUTTONS := {
	"pause":[Vector2(72,49),39,"暂停"],
	"cycle":[Vector2(1198,272),45,"切枪"],
	"reload":[Vector2(1084,303),45,"换弹"],
	"slash":[Vector2(961,366),46,"剪刀"],
	"fire":[Vector2(1112,454),82,"开火"],
	"jump":[Vector2(1210,586),53,"跳跃"],
	"dash":[Vector2(1075,627),49,"冲刺"],
	"skill":[Vector2(940,555),51,"技能"]
}
var mode := 0
var assist := true
var detected := DisplayServer.is_touchscreen_available()
var move_finger := -1
var look_finger := -1
var fire_finger := -1
var origin := Vector2.ZERO
var pressed := {}
var dismissed := false
@onready var hud = get_parent()

func enabled() -> bool:
	return mode==1 or (mode==0 and detected)

func reset() -> void:
	move_finger = -1
	look_finger = -1
	fire_finger = -1
	pressed.clear()
	if is_instance_valid(hud.player):
		hud.player.touch_move = Vector2.ZERO
		hud.player.touch_fire = false
		hud.player.actions.clear()

func portrait() -> bool:
	var size := get_window().size
	return not dismissed and size.y>size.x and (enabled() or OS.has_feature("web"))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		detected = true
		if portrait() and event.pressed and absf(event.position.y-161)<36:
			dismissed = true
			get_viewport().set_input_as_handled()
			return
	if hud.mode!="play" or not enabled():
		return
	var p = hud.player
	if event is InputEventScreenTouch:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
		var id: int = event.index
		if not event.pressed:
			pressed.erase(id)
			if id==move_finger:
				move_finger = -1
				p.touch_move = Vector2.ZERO
			if id==look_finger:
				look_finger = -1
			if id==fire_finger:
				fire_finger = -1
				p.touch_fire = false
			return
		for key in BUTTONS:
			var info: Array = BUTTONS[key]
			if event.position.distance_to(info[0])<=info[1]+4:
				pressed[id] = key
				if key=="pause":
					hud.action.emit("pause",0)
				elif key=="fire":
					if fire_finger<0:
						fire_finger = id
						p.touch_fire = true
						p.actions.fire = true
				else:
					p.actions[key] = true
				return
		if event.position.x<640:
			if move_finger<0:
				move_finger = id
				origin = event.position
		elif look_finger<0:
			look_finger = id
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if event.index==move_finger:
			var v: Vector2 = (event.position-origin).limit_length(91.)/91.
			p.touch_move = v.normalized()*maxf(0.,(v.length()-.12)/.88)
		elif event.index==look_finger or event.index==fire_finger:
			p.touch_look(event.relative,assist)

func paint() -> void:
	if hud.mode=="play" and enabled():
		for key in BUTTONS:
			if key=="reload" and hud.player.slot==2:
				continue
			var item: Array = BUTTONS[key]
			var at: Vector2 = item[0]
			var r: float = item[1]
			var held: bool = key in pressed.values()
			var fill: Color = hud.R if key=="fire" else (hud.Y if key=="skill" else hud.W)
			hud.draw_circle(at+Vector2(2,4),r+3,hud.K,true,-1,true)
			hud.draw_circle(at,r,hud.K,true,-1,true)
			hud.draw_circle(at,r-4,hud.Y if held else Color(fill,.89),true,-1,true)
			var label: String = "斩击" if key=="fire" and hud.player.slot==2 else item[2]
			hud.words(label,at.x,at.y,34 if key=="fire" else 23,hud.K,0,true)
		var center := origin if move_finger>=0 else Vector2(188,439)
		hud.draw_circle(center,93,Color(1,1,1,.23))
		hud.draw_arc(center,93,0,TAU,64,hud.K,6,true)
		var knob: Vector2 = center+hud.player.touch_move*70
		hud.draw_circle(knob,39,hud.K)
		hud.draw_circle(knob,34,hud.Y)
	if portrait():
		hud.panel(Rect2(307,131,666,60),hud.Y)
		hud.words("建议横屏游玩，瞄准更顺手！（点击关闭）",640,161,26)
