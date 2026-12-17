extends RefCounted

const GRAIN := preload("res://assets/textures/grain.png")
const TOON := preload("res://shaders/comic_toon.gdshader")
const INK := preload("res://shaders/comic_outline.gdshader")
const WEAPONS := ["cannon","stapler","snips"]

# A cache belongs to one arena or actor, so hit flashes never bleed into other rigs.
static func mount(parent: Node3D,id: String,cache: Dictionary,hand := false) -> Node3D:
	var scene := load("res://assets/models/"+id+".glb") as PackedScene
	var root := scene.instantiate() as Node3D
	parent.add_child(root)
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		if hand:
			mesh.layers = 2
		if hand or mesh.name in ["Garden","Sky"] or id=="wall":
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var base := mesh.mesh.surface_get_material(i)
			var code := base.resource_name.trim_prefix("mat_")
			var key := id+code
			if not cache.has(key):
				cache[key] = finish_material(id,code,hand)
			mesh.set_surface_override_material(i,cache[key])
	return root

static func finish_material(id: String,code: String,hand: bool) -> Material:
	if code in ["336cc7","97cfe3"]:
		var shell := StandardMaterial3D.new()
		shell.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shell.albedo_color = Color(.62,.82,.95,.26) if hand else Color(.13,.41,.91,.64)
		shell.roughness = .21
		shell.rim_enabled = true
		return shell
	var mat := ShaderMaterial.new()
	mat.shader = TOON
	mat.set_shader_parameter("grain",GRAIN)
	mat.set_shader_parameter("paint",Color.from_string(code,Color.MAGENTA))
	mat.set_shader_parameter("oak",id=="desk")
	mat.set_shader_parameter("broad_surface",id in ["ruler","desk","wall"] or id.begins_with("book"))
	mat.set_shader_parameter("hand",hand)
	mat.set_shader_parameter("steel",code in ["bbb7c4","c6bfcc","b49874"])
	mat.set_shader_parameter("wear",id.begins_with("book") or id in ["ruler","posters","enemy_soda_can"] or (id=="cannon" and code=="ffb718"))
	if code in ["3565ff","bfffff","ff4725"]:
		mat.set_shader_parameter("glow",1.8)
	elif code=="fff4ba":
		mat.set_shader_parameter("glow",1.38)
	elif code in ["0876db","7ddfff"]:
		mat.set_shader_parameter("glow",.86)
	# Thin trim, page layers and ruler ticks need a lighter stroke than the covers.
	if id not in ["desk","wall","ink"] and code not in ["fff4ba","bfffff"]:
		var width := 2.05
		if hand:
			width = 3.15 if code=="fff3de" else 2.65
			if code in ["2156c6","39343c"]:
				width = 1.2
		elif id.begins_with("book"):
			width = 1.95 if code in ["237080","a42d49","244570"] else .42
		elif id=="ruler":
			width = .38 if code=="171321" else 1.9
		elif id in ["window","posters","keyboard","fan","board","strip","monitor"]:
			width = .65
		var outline := ShaderMaterial.new()
		outline.shader = INK
		outline.set_shader_parameter("pixels",width)
		mat.set_shader_parameter("edge_ink",clampf(width*.48,0.,1.))
		mat.next_pass = outline
	return mat
