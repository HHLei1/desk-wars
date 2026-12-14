extends Node

const K := Color("111111")
const W := Color("fffdf5")
const Y := Color("ffd43b")
const B := Color("1d63ed")
const R := Color("ff3b30")
const S := Color("89b5ce")
const D := Color("283558")
const O := Color("ed8425")
var cache := {}
var img: Image

func panel(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = K
	box.set_border_width_all(4)
	box.shadow_color = K
	box.shadow_size = 1
	box.shadow_offset = Vector2(5,5)
	return box

func texture(id: String) -> Texture2D:
	if cache.has(id):
		return cache[id]
	var path := "res://assets/sprites/" + id + ".png"
	if ResourceLoader.exists(path):
		cache[id] = load(path)
	else:
		img = Image.create(512,512,false,Image.FORMAT_RGBA8)
		if id.begins_with("weapon"):
			weapon(id)
		elif id.begins_with("portrait"):
			portrait(id)
		elif id.begins_with("enemy"):
			enemy(id)
		else:
			item(id)
		cache[id] = ImageTexture.create_from_image(img)
	return cache[id]

# Draw in 256-unit design coordinates, rasterized at double resolution.
func disc(x: float,y: float,r: float,c: Color) -> void:
	for h in range(-int(r*2),int(r*2)+1):
		var half := int(sqrt(maxf(0,4*r*r-h*h)))
		img.fill_rect(Rect2i(int(x*2)-half,int(y*2)+h,2*half+1,1),c)

func stroke(a: Vector2,b: Vector2,c: Color,w: float) -> void:
	var steps := ceili(a.distance_to(b))
	for i in steps+1:
		var p := a.lerp(b,float(i)/maxi(1,steps))
		disc(p.x,p.y,w/2,c)

func poly(c: Color,coords: Array,w: float=5) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	for h in 512:
		var y := h*0.5
		var xs: Array[int] = []
		for i in points.size():
			var a := points[i-1]
			var b := points[i]
			if (a.y > y) != (b.y > y):
				xs.append(roundi(2*lerpf(a.x,b.x,(y-a.y)/(b.y-a.y))))
		xs.sort()
		for j in range(0,xs.size(),2):
			img.fill_rect(Rect2i(xs[j],h,xs[j+1]-xs[j]+1,1),c)
	if w > 0:
		for i in points.size():
			stroke(points[i-1],points[i],K,w)

func ring(x: int,y: int,r: int,c: Color) -> void:
	disc(x,y,r,K)
	disc(x,y,r-5,c)

func face(y: int,mood: String="") -> void:
	for side in [-1,1]:
		var x: int = 128+side*32
		ring(x,y,23,W)
		disc(x-side*6,y+2,9,K)
		disc(x-side*8,y-2,3,W)
		stroke(Vector2(128+side*6,y-8),Vector2(128+side*61,y-29),K,12)
	if mood.ends_with("low"):
		poly(B,[191,y+6,204,y+27,199,y+36,187,y+35,183,y+26],3)
		ring(126,y+38,13,K)
	elif mood.ends_with("hurt") or mood.is_empty():
		poly(W,[91,y+38,151,y+24,167,y+45,99,y+53])
		for i in 3:
			stroke(Vector2(108+i*16,y+35-i*4),Vector2(114+i*16,y+50-i*2),K,3)
	else:
		poly(W,[95,y+32,161,y+26,146,y+49,120,y+51])

func portrait(id: String) -> void:
	if id.contains("pencil"):
		poly(Y,[61,255,61,86,123,6,193,86,193,255],8)
		poly(O,[63,88,83,94,83,255,63,255],0)
		poly(Color("ffcc93"),[61,86,123,6,193,86,158,78,133,92,99,78])
		poly(K,[103,33,123,6,148,34])
		poly(W,[162,89,174,92,174,239,162,241],0)
	else:
		poly(W,[47,230,55,53,172,28,210,58,209,233],8)
		poly(S,[172,31,210,58,209,233,177,223])
		poly(R,[47,201,209,180,209,249,47,251])
		poly(Y,[64,215,153,202,151,218,64,232],0)
	face(132,id)

func enemy(id: String) -> void:
	match id:
		"enemy_sticky":
			poly(O,[30,40,211,31,236,209,53,238],7)
			poly(Y,[18,31,216,17,232,152,175,218,37,223],8)
			poly(W,[175,218,166,159,232,152])
			for i in 5:
				stroke(Vector2(47+i*10,206),Vector2(59+i*10,185),O,4)
			face(101)
		"enemy_compass":
			for side in [-1,1]:
				poly(S,[115,89,141,90,144+side*96,250,126+side*74,204],6)
				stroke(Vector2(128+side*42,157),Vector2(128+side*81,221),K,5)
			stroke(Vector2(61,163),Vector2(199,163),K,9)
			poly(B,[111,9,145,9,145,67,111,67])
			ring(128,88,73,D)
			ring(128,86,64,B)
			face(79)
		"enemy_sniper":
			poly(W,[85,22,162,22,176,192,131,251,87,194],7)
			poly(R,[78,15,170,15,174,66,190,67,190,158,166,158,161,70,78,70])
			poly(R,[89,145,171,145,176,192,89,192])
			ring(117,97,56,D)
			ring(117,97,43,R)
			disc(105,82,11,W)
			stroke(Vector2(54,97),Vector2(180,97),K,4)
			stroke(Vector2(117,42),Vector2(117,155),K,4)
			disc(117,97,7,Y)
		"enemy_boss":
			for x in [9,177]:
				poly(D,[x+12,124,x+59,126,x+69,241,x,241],8)
				poly(R,[x,145,x+67,145,x+65,191,x,191])
			poly(D,[24,60,231,60,222,186,37,186],9)
			poly(O,[14,34,238,24,242,73,17,82],8)
			poly(Y,[27,43,224,34,224,44,27,55],0)
			for x in [39,210]:
				ring(x,61,10,S)
			face(113)

func weapon(id: String) -> void:
	if id.contains("scissors"):
		var gap := 46 if id.ends_with("open") else 12
		for side in [-1,1]:
			var x: int = 179-side*38
			var y: int = 180+side*38
			poly(S,[16+side*gap,26-side*gap,128,91,x,y,92,127],6)
			ring(x,y,37,R)
			ring(x,y,23,D)
		ring(115,113,13,Y)
		return
	if id.ends_with("pencil"):
		poly(K,[6,12,46,37,37,47])
		poly(S,[24,25,77,39,43,80],5)
		poly(Y,[53,83,83,46,265,171,199,261],8)
		poly(O,[58,85,77,78,243,214,205,253],0)
		poly(W,[92,60,99,62,220,144,209,149],0)
		poly(D,[43,83,78,39,131,72,83,121],6)
		for i in 5:
			stroke(Vector2(55+i*8,85+i*7),Vector2(83+i*8,49+i*6),S,4)
		poly(S,[130,107,145,90,224,142,206,156,155,112,146,122])
		poly(R,[177,231,246,159,286,196,225,274],8)
	else:
		poly(S,[12,109,80,89,259,163,201,250,14,138],8)
		poly(K,[27,116,78,111,204,170,163,191])
		poly(W,[22,57,82,52,121,118,34,90],6)
		poly(R,[8,43,72,19,231,83,266,187,194,222,92,104,12,78],8)
		poly(Color("aa1831"),[8,43,166,111,194,222,92,104,12,78])
		poly(W,[33,42,70,29,196,79,154,88],0)
		ring(199,141,21,S)
		stroke(Vector2(191,148),Vector2(206,134),K,4)
	poly(D,[74,163,91,145,135,178,125,198,185,246,180,271,103,258,66,205],7)
	poly(B,[73,201,96,181,164,239,152,252,103,245],3)

func item(id: String) -> void:
	if id == "tape":
		ring(120,127,102,Y)
		ring(120,127,53,D)
		disc(120,127,37,Color.TRANSPARENT)
		poly(W,[119,125,237,125,237,224,119,224],7)
		stroke(Vector2(178,145),Vector2(178,206),R,19)
		stroke(Vector2(147,175),Vector2(209,175),R,19)
	else:
		poly(B,[18,75,234,75,234,212,18,212],9)
		poly(S,[13,49,240,49,240,94,13,94],7)
		for x in [66,112,158]:
			poly(Y,[x,187,x,135,x+14,114,x+28,135,x+28,187])
