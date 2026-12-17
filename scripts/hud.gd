extends Control

signal action(id: String,index: int)
const Player := preload("res://scripts/player.gd")
const Enemy := preload("res://scripts/enemy_base.gd")
const SPEED := preload("res://shaders/speed_lines.gdshader")
const K := Color("111111")
const W := Color("fffdf5")
const Y := Color("ffd43b")
const R := Color("ff3b30")
const B := Color("1d63ed")
const MID := Vector2(640,360)
var touch := preload("res://scripts/touch_controls.gd").new()
var nick := LineEdit.new()
var code := LineEdit.new()
var address := LineEdit.new()
var copied := 0.
var mode := ""
var player: Player
var boss: Enemy
var remaining := 0
var choice := 0
var options := [0,1,2,3,4,5]
var buttons: Array[Dictionary] = []
var font := FontVariation.new()
var heavy := FontVariation.new()
var post := MeshInstance3D.new()
var lines := ColorRect.new()
var sliders: Array[HSlider] = []

func _ready() -> void:
	size = Vector2(1280,720)
	var lettering := preload("res://scripts/comic_popup.gd")
	font = lettering.lettering(600)
	heavy = lettering.lettering()
	heavy.variation_embolden = .5
	heavy.variation_transform = Transform2D(Vector2(1,0),Vector2(-0.13,1),Vector2.ZERO)
	add_child(touch)
	field(nick,Rect2(251,182,352,63),NetManager.nickname,10)
	field(code,Rect2(663,403,183,69),NetManager.invite,4)
	code.placeholder_text = "四位房号"
	field(address,Rect2(330,556,633,57),NetManager.url,256)
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	if DisplayServer.get_name()!="headless":
		post.mesh = quad
	post.extra_cull_margin = 512.
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var effect := ShaderMaterial.new()
	effect.shader = preload("res://shaders/comic_post.gdshader")
	effect.render_priority = -120
	post.material_override = effect
	add_child(post)
	lines.size = size
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SPEED
	lines.material = mat
	add_child(lines)
	for i in 2:
		var slider := HSlider.new()
		slider.position = Vector2(632,238+i*66)
		slider.size = Vector2(208,32)
		slider.min_value = 0.0005 if i==0 else 0
		slider.max_value = 0.008 if i==0 else 1.0
		slider.step = 0.0001 if i==0 else 0.01
		slider.value = GameState.sensitivity if i==0 else GameState.volume
		slider.value_changed.connect(adjust.bind(i))
		slider.add_theme_stylebox_override("slider",ComicArtFactory.panel(B))
		add_child(slider)
		sliders.append(slider)

func adjust(value: float,index: int) -> void:
	if index == 0:
		GameState.sensitivity = value
	else:
		AudioManager.volume(value)

func show_mode(next: String) -> void:
	touch.reset()
	mode = next
	for field_node in [nick,code,address]:
		field_node.visible = mode=="lobby"
	mouse_filter = Control.MOUSE_FILTER_IGNORE if mode=="play" else Control.MOUSE_FILTER_STOP
	buttons.clear()
	if mode == "upgrade":
		options.shuffle()
	for slider in sliders:
		slider.visible = mode == "pause"
	queue_redraw()

func _process(_dt: float) -> void:
	copied -= _dt
	post.visible = mode=="play"
	if post.visible:
		post.material_override.set_shader_parameter("action",1. if player.dash_time>0 else maxf(player.recoil,player.damage_time*2.))
	lines.visible = mode=="play" and player != null and player.dash_time>0
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for item in buttons:
			if item.rect.has_point(event.position):
				accept_event()
				if item.id != "quit":
					AudioManager.play("click")
				activate(item.id,item.index)
				return

func panel(rect: Rect2,c: Color,shadow: int=5) -> void:
	if shadow>0:
		draw_rect(Rect2(rect.position+Vector2(shadow,shadow),rect.size),K)
	draw_rect(rect,K)
	draw_rect(rect.grow(-4),c)

# Text coordinates use the center of the line rather than its baseline.
func words(value: String,x: float,y: float,px: int,c: Color=K,border: int=0,bold: bool=false) -> void:
	var f := heavy if bold else font
	var width := f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var p := Vector2(x-width/2,y+(f.get_ascent(px)-f.get_descent(px))*0.5).round()
	if border:
		draw_string_outline(f,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,border,K)
	draw_string(f,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func image(id: String,rect: Rect2) -> void:
	draw_texture_rect(ComicArtFactory.texture(id),rect,false)

func button(rect: Rect2,title: String,id: String,fill: Color=W,index: int=0) -> void:
	buttons.append({"rect":rect,"id":id,"index":index})
	var hover := rect.has_point(get_local_mouse_position())
	if hover:
		rect.position.y -= 4
	panel(rect,Y if hover else fill,9 if hover else 5)
	var p := rect.get_center()
	words(title,p.x,p.y,26,K,0,true)

func burst(center: Vector2,r: float,c: Color) -> void:
	var poly := PackedVector2Array()
	for i in 26:
		poly.append(center+Vector2.from_angle(i*PI/13)*r*(1.0 if i%2 else 0.55))
	draw_colored_polygon(poly,c)

func background() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("1249bb"))
	for i in 22:
		var angle := TAU*i/22
		var p := Vector2(640,310)
		draw_colored_polygon(PackedVector2Array([p,p+Vector2.from_angle(angle)*990,p+Vector2.from_angle(angle+0.13)*990]),B)
	for i in 80:
		for j in 12:
			var y := j*16
			draw_circle(Vector2(i*16,y),5-j*0.35,Color("19277689"))
			draw_circle(Vector2(i*16,720-y),5-j*0.35,Color("19277689"))

func _draw() -> void:
	buttons.clear()
	if mode == "play":
		combat()
		touch.paint()
		return
	if mode in ["title","help","room","lobby","board"]:
		background()
	else:
		draw_rect(Rect2(0,0,1280,720),Color("071630bb"))
	match mode:
		"title": title_page()
		"lobby": lobby()
		"room": waiting()
		"board": board()
		"pause":
			panel(Rect2(321,57,638,611),W,10)
			words("联机设置" if NetManager.active else "暂停休战！",640,124,57,Y,14,true)
			button(Rect2(348,348,282,55),"触控操作："+["自动","开启","关闭"][touch.mode],"touch")
			button(Rect2(646,348,282,55),"辅助瞄准："+("开启" if touch.assist else "关闭"),"assist")
			words("瞄准灵敏度",505,251,22)
			words("主音量",505,317,22)
			button(Rect2(354,438,282 if not NetManager.active else 572,68),"继续战斗","play",Y)
			if not NetManager.active:
				button(Rect2(654,438,272,68),"重开本关","restart")
			button(Rect2(354,536,572,68),"返回主菜单","title")
		"help":
			panel(Rect2(230,56,820,606),W,10)
			words("操作说明",640,124,54,Y,12,true)
			var rows := [["W A S D  /  鼠标","移动  /  瞄准"],["空格  /  Shift","跳跃  /  冲刺"],["鼠标左键  /  R","射击 / 换弹（无限备弹）"],["1、2、3 / 滚轮","切换武器（剪刀左键斩击）"],["F  /  鼠标右键","剪刀斩击杀必掉急救箱"],["Q  /  E","角色技能"],["Esc","暂停与设置"]]
			for i in rows.size():
				draw_line(Vector2(268,218+i*50),Vector2(1008,218+i*50),Color("adc6db"),2)
				words(rows[i][0],438,195+i*50,23,B)
				words(rows[i][1],777,195+i*50,22)
			button(Rect2(440,559,400,65),"返回","title",Y)
		"upgrade": upgrades()
		"win","loss": results()
	if mode=="title":
		touch.paint()

func title_page() -> void:
	draw_set_transform(Vector2(640,112),-0.055)
	words("课桌大战",6,9,117,K,26,true)
	words("课桌大战",0,0,117,Y,20,true)
	draw_set_transform(Vector2.ZERO)
	panel(Rect2(522,184,236,45),R)
	words("教 室 大 乱 斗",640,205,25,W,2)
	for i in 2:
		var x := 100+i*550
		var rect := Rect2(x,270,526,250)
		var hero: Array = GameState.HEROES[i]
		buttons.append({"rect":rect,"id":"pick","index":i})
		var selected := choice==i
		panel(rect,Y if selected else W,9)
		if selected or rect.has_point(get_local_mouse_position()):
			draw_rect(rect.grow(6),W,false,3)
		burst(Vector2(x+98,378),94,W if selected else Y)
		image("portrait_"+("pencil" if i==0 else "eraser"),Rect2(x+12,288,175,164))
		words(hero[0],x+343,312,37,K,0,true)
		for j in 2:
			var y := 364+j*34
			words(("生命  " if j==0 else "速度  ")+str(hero[j+1]),x+250,y,19)
			meter(Rect2(x+314,y-10,178,20),hero[j+1]/(135.0 if j==0 else 8.2),R if j==0 else B)
		words(hero[3]+"   /   "+str(hero[4])+" 秒",x+344,438,23,B,0,true)
		words(hero[5],x+263,483,20)
	button(Rect2(100,566,287,81),"单人闯关","start",Y,choice)
	button(Rect2(408,566,287,81),"好友联机","lobby",Y)
	button(Rect2(716,566,232 if not OS.has_feature("web") else 460,81),"操作说明","help")
	if not OS.has_feature("web"):
		button(Rect2(969,566,207,81),"退出游戏","quit",R)

func upgrades() -> void:
	panel(Rect2(78,94,1124,520),W,10)
	for i in 13:
		draw_line(Vector2(89,139+i*37),Vector2(1190,139+i*37),Color("b4d6f5"),2)
	words("等待房主选择全队强化" if NetManager.active and NetManager.uid!=NetManager.host else "课间强化 · 三选一",640,173,57,Y,14,true)
	for i in 3:
		var index: int = options[i]
		var sticker: Array = GameState.STICKERS[index]
		var x := 290+i*350
		var rect := Rect2(x-155,254,310,284)
		buttons.append({"rect":rect,"id":"upgrade","index":index})
		panel(rect,Y if rect.has_point(get_local_mouse_position()) else W)
		flower(Vector2(x,323),48)
		words(sticker[0],x,397,29,K,0,true)
		var desc: PackedStringArray = sticker[1].split("\n")
		words(desc[0],x,450,21)
		words(desc[1],x,483,21)

func flower(p: Vector2,r: float) -> void:
	for i in 6:
		draw_circle(p+Vector2.from_angle(i*PI/3)*r*0.58,r*0.46,R)
	draw_circle(p,r*0.39,Y)

func results() -> void:
	panel(Rect2(291,59,698,600),W,10)
	var win := mode=="win"
	words("考试通过！" if win else "再接再厉！",640,130,52,Y,12,true)
	var grade := "丙"
	if win:
		grade = "优" if GameState.elapsed<180 and GameState.hp>=50 else ("甲" if GameState.hp>25 else "乙")
	draw_set_transform(Vector2(827,294),-0.24)
	draw_circle(Vector2.ZERO,85,R,false,6,true)
	words(grade,0,0,77,R,0,true)
	draw_set_transform(Vector2.ZERO)
	words("评定等级",827,414,26,R,0,true)
	var entries := ["通关用时     %02d:%02d"%[floori(GameState.elapsed/60),int(GameState.elapsed)%60],"总击杀数     "+str(GameState.kills),"暴击次数     "+str(GameState.crits),"剩余生命     "+str(ceili(GameState.hp)),"最终得分     "+str(GameState.score)]
	for i in entries.size():
		words(entries[i],532,225+i*56,26)
		draw_line(Vector2(349,254+i*56),Vector2(698,254+i*56),Color("a3caea"),2)
	if NetManager.room.is_empty():
		button(Rect2(342,539,283,67),"再战一局","start",Y,choice)
	else:
		words("联机结算",480,572,28,B)
	button(Rect2(650,539,283,67),"返回主菜单","title")

func meter(rect: Rect2,fraction: float,c: Color) -> void:
	draw_rect(rect,K)
	var inner := rect.grow(-3)
	inner.size.x *= clampf(fraction,0,1)
	draw_rect(inner,c)

func slant(x: float,y: float,w: float,h: float,c: Color) -> void:
	var d := h*.29
	draw_colored_polygon(PackedVector2Array([Vector2(x+d,y),Vector2(x+w+d,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)

func plaque(x: float,y: float,w: float,h: float) -> void:
	slant(x-3,y-3,w+6,h+6,K)
	slant(x-2,y-2,w+4,h+4,W)
	slant(x,y,w,h,Color("211b21"))

func droplet(at: Vector2) -> void:
	var cyan := Color("00edff")
	draw_set_transform(at)
	for i in 4:
		var radius := 21.-i*2.6
		var points := PackedVector2Array([Vector2(3,-radius*1.86)])
		for j in 29:
			points.append(Vector2.from_angle(-.54+j*.151)*radius)
		draw_colored_polygon(points,[K,W,K,cyan][i])
	draw_arc(Vector2(0,-2),9.,.44,2.57,20,K,3.4,true)
	draw_circle(Vector2(-5,-6),2.4,W)
	draw_set_transform(Vector2.ZERO)

func reticle(slot: int,kick: float) -> void:
	match slot:
		0:
			for i in 4:
				var dir := Vector2.from_angle(i*PI/2)
				var start := MID+dir*(7+10*kick)
				draw_line(start-dir,start+dir*11,K,6)
				draw_line(start,start+dir*10,W,3)
		1:
			# Project the pellet cone using the camera's vertical field of view.
			var radius := MID.y*Player.STAPLE_SPREAD/tan(deg_to_rad(player.camera.fov)*.5)+19*kick
			for side in [-1,1]:
				var angle: float = PI*.5*(1+side)
				draw_arc(MID,radius,angle-.36,angle+.36,36,K,8,true)
				draw_arc(MID,radius,angle-.34,angle+.34,36,W,4,true)
		2:
			for side in [-1,1]:
				var tip := MID+Vector2(side*2,-5)
				var heel := MID+Vector2(side*19,12)
				draw_line(tip,heel,K,7,true)
				draw_colored_polygon(PackedVector2Array([tip,heel,heel+Vector2(-side*6,0)]),W)
			return
	draw_circle(MID,4,K,true,-1,true)
	draw_circle(MID,2,W,true,-1,true)

func combat() -> void:
	var p := player
	var hp := GameState.hp/GameState.max_hp()
	var hero: Array = GameState.HEROES[GameState.hero]
	if p.guard>0:
		for i in 9:
			draw_rect(Rect2(0,0,1280,720).grow(-i*8),Color(1,1,1,0.45-i*0.048),false,9)
		words("擦除护盾   %.1f 秒"%p.guard,640,488,24,W,6)
	if p.damage_time>0:
		var a := p.damage_angle
		draw_arc(MID,88,a-0.55,a+0.55,24,R,10,true)
		draw_rect(Rect2(0,0,1280,720),Color(1,0,0,p.damage_time*2),false,48)
	reticle(2 if p.slash_time>.32 else p.slot,p.recoil)
	if p.hit_time>0:
		for i in 4:
			var dir := Vector2.from_angle(i*PI/2+PI/4)
			draw_line(MID+dir*5,MID+dir*(27 if p.critical else 17),Y if p.critical else R,5)
	if p.reload_time>0:
		meter(Rect2(566,407,148,14),1-p.reload_time/p.reload_length,Y)
	elif p.slowed:
		words("墨水减速  −35%",640,429,21,W,6)
	if NetManager.pvp():
		panel(Rect2(393,16,494,53),W)
	var stage := "第1关：课桌前线" if GameState.level==0 else "第2关：讲台高地"
	if NetManager.pvp():
		var t := ceili(NetManager.remaining)
		var rank := NetManager.ranking().find(NetManager.uid)+1
		words("第%d名  %d杀  ｜  剩余 %02d:%02d  ｜  目标 10杀"%[rank,NetManager.scores[NetManager.uid][0],floori(t/60.),t%60],640,42,22,K,0,true)
	else:
		words("%s  ｜  第 %d/3 波  ｜  剩余敌人：%d"%[stage,GameState.wave+1,remaining],640,23,16,W,4,true)
	if boss != null:
		meter(Rect2(377,86,526,34),boss.health/420,R)
		words("首领 · 黑板擦巨兽" if boss.model.eraser_boss else "首领 · 闹钟巨兽",640,102,21,W,5,true)
	if NetManager.active:
		online_hud()
	if not NetManager.pvp():
		words("%06d"%GameState.score,1206,24,22,Y,5,true)
	if GameState.streak_time>0 and GameState.chain>1:
		words(["双杀！","三杀！","势不可挡！"][mini(2,GameState.chain-2)],1147,88,25,W,6,true)
	if GameState.sticker>=0:
		flower(Vector2(1030,39),21)
		words(GameState.STICKERS[GameState.sticker][0],1155,127,19,Y,6)
	plaque(48,672,234,32)
	slant(87,678,132,20,Color("564c55"))
	if hp>0:
		slant(87,678,132*hp,20,Color("99eb00"))
		slant(91,678,132*hp,4,Color("baff1a"))
	words(str(ceili(GameState.hp)),252,687,24,W,2,true)
	var portrait := "portrait_"+("pencil" if GameState.hero==0 else "eraser")
	portrait += "_hurt" if p.damage_time>0 else ("_low" if hp<0.3 else "")
	draw_set_transform(Vector2(50,670),-.16)
	image(portrait,Rect2(-49,-42,98,78))
	draw_set_transform(Vector2.ZERO)
	slant(94,643,111,23,K)
	words("[Q] "+(hero[3] if p.skill_time<=0 else "%.1f 秒"%p.skill_time),153,654,14,Y if p.skill_time<=0 else W)
	var x := 550 if touch.enabled() else 1108
	plaque(x,669,143,35)
	words(GameState.ammo_text(p.slot),x+91,686,25,W,2,true)
	droplet(Vector2(x+20,688))
	if touch.enabled():
		return
	for i in 3:
		var active := i==(2 if p.slash_time>.32 else p.slot)
		slant(997+i*88,635,86,23,Y if active else K)
		words(["[1] 自动铅笔","[2] 订书霰弹","[3] 双刃剪刀"][i],1043+i*88,646,13,K if active else W)

func field(node: LineEdit,rect: Rect2,value: String,limit: int) -> void:
	node.position = rect.position
	node.size = rect.size
	node.max_length = limit
	node.text = value
	node.add_theme_font_override("font",font)
	node.add_theme_font_size_override("font_size",23)
	node.add_theme_color_override("font_color",K)
	node.add_theme_color_override("font_placeholder_color",Color("686877"))
	node.add_theme_color_override("caret_color",B)
	node.add_theme_stylebox_override("normal",ComicArtFactory.panel(W))
	add_child(node)

func activate(id: String,index: int) -> void:
	match id:
		"pick": choice = index
		"touch": touch.mode = (touch.mode+1)%3
		"assist": touch.assist = not touch.assist
		"hero":
			choice = 1-choice
			if mode=="room":
				NetManager.send({t="hero",hero=choice,name=NetManager.nickname})
		"map","mode":
			if mode=="room" and NetManager.uid!=NetManager.host:
				return
			if id=="map":
				NetManager.level = 1-NetManager.level
			else:
				NetManager.mode = "coop" if NetManager.mode=="pvp" else "pvp"
			if mode=="room":
				NetManager.send({t="config",level=NetManager.level,mode=NetManager.mode})
		"create","join":
			if id=="join" and (code.text.length()!=4 or not code.text.is_valid_int()):
				NetManager.status = "请输入四位房号"
				return
			NetManager.nickname = nick.text.strip_edges() if not nick.text.strip_edges().is_empty() else "文具侠"
			NetManager.url = address.text.strip_edges()
			NetManager.connect_room(code.text if id=="join" else "",choice)
		"copy":
			var value := NetManager.room
			if OS.has_feature("web"):
				value = str(JavaScriptBridge.eval("location.origin + location.pathname"))+"?room="+value
			DisplayServer.clipboard_set(value)
			copied = 1.5
		"battle": NetManager.start()
		_: action.emit(id,index)

func selectors(y: int) -> void:
	for i in 2:
		var x := 154+i*510
		var title: String = ("合作闯关" if NetManager.mode=="coop" else "好友对战") if i==0 else ["课桌前线","讲台高地"][NetManager.level]
		if mode=="room" and NetManager.uid!=NetManager.host:
			words(title,x+230,y+32,28,B,0,true)
		else:
			button(Rect2(x,y,458,64),"‹    "+title+"    ›","mode" if i==0 else "map")

func lobby() -> void:
	words("联机大厅",640,79,74,Y,16,true)
	button(Rect2(126,49,145,56),"返回","title")
	panel(Rect2(115,145,1050,507),W,11)
	words("昵称",202,213,25)
	button(Rect2(663,181,458,64),"‹    "+GameState.HEROES[choice][0]+"    ›","hero",Y)
	image("portrait_"+("pencil" if choice==0 else "eraser"),Rect2(699,171,83,78))
	selectors(277)
	draw_line(Vector2(154,372),Vector2(1121,372),K,4)
	button(Rect2(154,402,458,70),"创建房间","create",Y)
	button(Rect2(868,402,253,70),"加入房间","join",Y)
	words("合作守住三波攻势  /  对战率先拿下十杀",640,516,21,B)
	words("联机服务器地址",236,584,21)
	words(NetManager.status,1049,584,16,B if NetManager.socket else R)

func waiting() -> void:
	button(Rect2(101,49,166,58),"离开房间","title")
	words("房间号："+NetManager.room,640,80,66,Y,15,true)
	button(Rect2(972,49,206,58),"已复制" if copied>0 else ("复制链接" if OS.has_feature("web") else "复制房间号"),"copy")
	for i in 4:
		var x := 98+i*275
		panel(Rect2(x,166,253,258),W)
		if i>=NetManager.peers.size():
			words("等待加入…",x+126,294,23,B)
			continue
		var id: int = NetManager.peers.keys()[i]
		var peer: Dictionary = NetManager.peers[id]
		burst(Vector2(x+126,256),86,Y)
		image("portrait_"+("pencil" if peer.hero==0 else "eraser"),Rect2(x+53,179,146,138))
		words(peer.name,x+126,347,21,K,0,true)
		words(("♛ 房主" if id==NetManager.host else "队员")+" · "+GameState.HEROES[int(peer.hero)][0],x+126,389,21,B)
	selectors(453)
	button(Rect2(155,565,313,77),"切换角色","hero")
	if NetManager.uid==NetManager.host:
		button(Rect2(498,565,622,77),"开始战斗！","battle",Y)
	else:
		words("等待房主开始战斗…",800,603,34,W,7,true)

func online_hud() -> void:
	var y := 110
	if NetManager.pvp():
		for entry: String in NetManager.feed:
			var width := mini(580,font.get_string_size(entry,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+34)
			panel(Rect2(1252-width,y, width,41),Y,3)
			words(entry,1252-width*.5,y+20,18)
			y += 50
		if NetManager.respawn>0:
			words("%d 秒后重返战场"%ceili(NetManager.respawn),640,276,47,Y,12,true)
		return
	for id in NetManager.avatars:
		var ally = NetManager.avatars[id]
		panel(Rect2(24,y,253,57),W,3)
		words(ally.nickname+("  倒地" if ally.downed else ""),150,y+19,18)
		meter(Rect2(39,y+35,223,15),ally.hp/GameState.HEROES[int(NetManager.peers[id].hero)][1],R)
		y += 66
	if NetManager.downed:
		draw_rect(Rect2(0,0,1280,720),Color(.43,0,.03,.32))
		words("已倒地！等待队友靠近拉起…",640,245,36,Y,10,true)
	for id in NetManager.revive:
		var progress: Array = NetManager.revive[id]
		if progress[0] and NetManager.uid in [progress[0],id]:
			words("队友正在拉起你…" if id==NetManager.uid else "正在拉起队友…",640,455,24,W,6)
			meter(Rect2(450,480,380,22),progress[1]/2.,Y)
			break

func board() -> void:
	panel(Rect2(213,56,854,606),W,10)
	words("对战排行榜",640,138,65,Y,14,true)
	var y := 211
	for id in NetManager.ranking():
		panel(Rect2(270,y,740,68),Y if y==211 else W,3)
		words(NetManager.peers[id].name,459,y+34,27,K,0,true)
		words("%d 击杀   /   %d 阵亡"%NetManager.scores[id],828,y+34,25,B)
		y += 82
	button(Rect2(422,558,436,66),"返回主菜单","title",Y)
