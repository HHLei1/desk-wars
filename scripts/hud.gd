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
var mode := ""
var player: Player
var boss: Enemy
var remaining := 0
var choice := 0
var options := [0,1,2,3,4,5]
var buttons: Array[Dictionary] = []
var font := FontVariation.new()
var heavy := FontVariation.new()
var lines := ColorRect.new()
var sliders: Array[HSlider] = []

func _ready() -> void:
	size = Vector2(1280,720)
	var cjk := SystemFont.new()
	cjk.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Heiti SC", "Microsoft YaHei", "Noto Sans CJK SC"])
	var cjk_bold := SystemFont.new()
	cjk_bold.font_names = cjk.font_names
	cjk_bold.font_weight = 800
	font.base_font = ThemeDB.fallback_font
	font.fallbacks = [cjk]
	font.variation_embolden = 0.65
	heavy.base_font = ThemeDB.fallback_font
	heavy.fallbacks = [cjk_bold]
	heavy.variation_embolden = 1.75
	heavy.variation_transform = Transform2D(Vector2(1,0),Vector2(-0.13,1),Vector2.ZERO)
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
	mode = next
	mouse_filter = Control.MOUSE_FILTER_IGNORE if mode=="play" else Control.MOUSE_FILTER_STOP
	buttons.clear()
	if mode == "upgrade":
		options.shuffle()
	for slider in sliders:
		slider.visible = mode == "pause"
	queue_redraw()

func _process(_dt: float) -> void:
	lines.visible = mode=="play" and player != null and player.dash_time>0
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for item in buttons:
			if item.rect.has_point(event.position):
				accept_event()
				if item.id != "quit":
					AudioManager.play("click")
				if item.id=="pick":
					choice = item.index
				else:
					action.emit(item.id,item.index)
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
		return
	if mode=="title" or mode=="help":
		background()
	else:
		draw_rect(Rect2(0,0,1280,720),Color("071630bb"))
	match mode:
		"title": title_page()
		"pause":
			panel(Rect2(354,91,572,536),W,10)
			words("TIME OUT!",640,162,62,Y,15,true)
			words("Mouse sensitivity",505,251,22)
			words("Master volume",505,317,22)
			button(Rect2(407,370,466,60),"RESUME","play",Y)
			button(Rect2(407,448,466,60),"RESTART LEVEL","restart")
			button(Rect2(407,526,466,60),"TITLE SCREEN","title")
		"help":
			panel(Rect2(230,56,820,606),W,10)
			words("FIELD NOTES",640,124,54,Y,12,true)
			var rows := [["W A S D  /  MOUSE","Move  /  Aim"],["SPACE  /  SHIFT","Jump  /  Dash"],["LMB  /  R","Fire  /  Reload"],["1   2  /  WHEEL","Switch weapon"],["F  /  RMB","Snip for health + ammo drops"],["Q  /  E","Character skill"],["ESC","Pause and settings"]]
			for i in rows.size():
				draw_line(Vector2(268,218+i*50),Vector2(1008,218+i*50),Color("adc6db"),2)
				words(rows[i][0],438,195+i*50,23,B)
				words(rows[i][1],777,195+i*50,22)
			button(Rect2(440,559,400,65),"BACK","title",Y)
		"upgrade": upgrades()
		"win","loss": results()

func title_page() -> void:
	draw_set_transform(Vector2(640,112),-0.055)
	words("DESK WARS",6,9,117,K,26,true)
	words("DESK WARS",0,0,117,Y,20,true)
	draw_set_transform(Vector2.ZERO)
	panel(Rect2(522,184,236,45),R)
	words("课 桌 大 战",640,205,25,W,2)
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
			words(("HP    " if j==0 else "SPD  ")+str(hero[j+1]),x+250,y,19)
			meter(Rect2(x+314,y-10,178,20),hero[j+1]/(135.0 if j==0 else 8.2),R if j==0 else B)
		words(hero[3]+"   /   "+str(hero[4])+"s",x+344,438,23,B,0,true)
		words(hero[5],x+263,483,20)
	button(Rect2(100,570,260,76),"CONTROLS","help")
	button(Rect2(388,564,504,88),"START BATTLE","start",Y,choice)
	button(Rect2(920,570,256,76),"QUIT","quit",R)

func upgrades() -> void:
	panel(Rect2(78,94,1124,520),W,10)
	for i in 13:
		draw_line(Vector2(89,139+i*37),Vector2(1190,139+i*37),Color("b4d6f5"),2)
	words("PICK ONE STICKER",640,173,57,Y,14,true)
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
	words("EXAM PASSED!" if win else "TRY AGAIN!",640,130,52,Y,12,true)
	var grade := "C"
	if win:
		grade = "S" if GameState.elapsed<180 and GameState.hp>=50 else ("A+" if GameState.hp>25 else "B")
	draw_set_transform(Vector2(827,294),-0.24)
	draw_circle(Vector2.ZERO,85,R,false,6,true)
	words(grade,0,0,77,R,0,true)
	draw_set_transform(Vector2.ZERO)
	var entries := ["Time     %02d:%02d"%[floori(GameState.elapsed/60),int(GameState.elapsed)%60],"Kills     "+str(GameState.kills),"Critical hits     "+str(GameState.crits),"Health     "+str(ceili(GameState.hp)),"Score     "+str(GameState.score)]
	for i in entries.size():
		words(entries[i],532,225+i*56,26)
		draw_line(Vector2(349,254+i*56),Vector2(698,254+i*56),Color("a3caea"),2)
	button(Rect2(342,539,283,67),"PLAY AGAIN","start",Y,choice)
	button(Rect2(650,539,283,67),"TITLE","title")

func meter(rect: Rect2,fraction: float,c: Color) -> void:
	draw_rect(rect,K)
	var inner := rect.grow(-3)
	inner.size.x *= clampf(fraction,0,1)
	draw_rect(inner,c)

func combat() -> void:
	var p := player
	var hp := GameState.hp/GameState.max_hp()
	var hero: Array = GameState.HEROES[GameState.hero]
	var gun: String = GameState.GUNS[p.slot][0]
	var weapon := "weapon_"+gun
	var at := Vector2(748+sin(p.bob)*13,370+cos(p.bob*2)*6+p.recoil*54)
	if p.reload_time>0:
		at.y += 244*sin(PI*p.reload_time/p.reload_length)
	if p.slash_time>0.32:
		var t := (0.65-p.slash_time)/0.33
		weapon = "weapon_scissors_"+("open" if t<0.48 else "closed")
		at = Vector2(820-t*510,380-sin(t*PI)*198)
	elif p.recoil>0.53 and p.fire_time>0:
		burst(at+Vector2(26,29),94,K)
		burst(at+Vector2(26,29),82,Y)
		burst(at+Vector2(26,29),48,W)
	image(weapon,Rect2(at,Vector2(396,396)))
	if p.guard>0:
		for i in 9:
			draw_rect(Rect2(0,0,1280,720).grow(-i*8),Color(1,1,1,0.45-i*0.048),false,9)
		words("ERASE GUARD   %.1f"%p.guard,640,488,24,W,6)
	if p.damage_time>0:
		var a := p.damage_angle
		draw_arc(MID,88,a-0.55,a+0.55,24,R,10,true)
		draw_rect(Rect2(0,0,1280,720),Color(1,0,0,p.damage_time*2),false,48)
	for i in 4:
		var dir := Vector2.from_angle(i*PI/2)
		var gap := 7+10*p.recoil
		draw_line(MID+dir*gap,MID+dir*(gap+10),K,6)
		draw_line(MID+dir*gap,MID+dir*(gap+10),W,3)
		if p.hit_time>0:
			dir = dir.rotated(PI/4)
			draw_line(MID+dir*5,MID+dir*(27 if p.critical else 17),Y if p.critical else R,5)
	draw_circle(MID,4,K)
	draw_circle(MID,2,W)
	if p.reload_time>0:
		meter(Rect2(566,407,148,14),1-p.reload_time/p.reload_length,Y)
	elif p.slowed:
		words("INK!  −35%",640,429,21,W,6)
	panel(Rect2(393,16,494,53),W)
	var stage := "DESK FRONTLINE" if GameState.level==0 else "THE PODIUM"
	words("%s   /   WAVE %d / 3   /   %d LEFT"%[stage,GameState.wave+1,remaining],640,42,21,K,0,true)
	if boss != null:
		meter(Rect2(377,86,526,34),boss.health/420,R)
		words("CHALKBOARD CRUSHER",640,102,21,W,5,true)
	words("%06d"%GameState.score,1169,39,35,Y,9,true)
	if GameState.streak_time>0 and GameState.chain>1:
		words(["DOUBLE!","TRIPLE!","UNSTOPPABLE!"][mini(2,GameState.chain-2)],1147,88,25,W,6,true)
	if GameState.sticker>=0:
		flower(Vector2(1030,39),21)
		words(GameState.STICKERS[GameState.sticker][0],1155,127,19,Y,6)
	panel(Rect2(23,580,351,114),W)
	var portrait := "portrait_"+("pencil" if GameState.hero==0 else "eraser")
	portrait += "_hurt" if p.damage_time>0 else ("_low" if hp<0.3 else "")
	image(portrait,Rect2(22,564,119,125))
	meter(Rect2(147,599,211,34),hp,R)
	words("%d / %d"%[ceili(GameState.hp),GameState.max_hp()],252,615,21,W,5)
	panel(Rect2(145,645,213,37),Y if p.skill_time<=0 else B,2)
	words("[Q]  "+(hero[3] if p.skill_time<=0 else "%.1f s"%p.skill_time),252,663,19,K if p.skill_time<=0 else W)
	panel(Rect2(897,576,354,118),W)
	image("weapon_"+gun,Rect2(910,581,83,64))
	words("%02d"%GameState.ammo[p.slot],1065,614,54,B,0,true)
	words("/ %d"%GameState.stock[p.slot],1173,619,29)
	for i in 3:
		var active := i==(2 if p.slash_time>0.32 else p.slot)
		panel(Rect2(906+i*114,651,112,35),Y if active else W,1)
		words(["1  Pencil","2  Stapler","F  Snip"][i],962+i*114,668,17)
