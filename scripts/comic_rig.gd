extends Node3D

const BLACK := Color("17132c")
const WHITE := Color("fff9dc")
const STEEL := Color("92bbdf")
const GOLD := Color("ffb617")
const RED := Color("ed1635")
const BLUE := Color("1556dc")
var materials := {}
var outline := 0.022
var first_person := false

func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var key := str(color, glow)
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/comic_toon.gdshader")
		mat.set_shader_parameter("paint",color)
		mat.set_shader_parameter("glow",glow)
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://shaders/comic_outline.gdshader")
		ink.set_shader_parameter("width",outline)
		mat.next_pass = ink
		materials[key] = mat
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	mesh.material = materials[key]
	if first_person:
		piece.layers = 2
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	piece.position = at
	return piece

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent,mesh,at,color,glow)

func tube(parent: Node3D, at: Vector3, radius: float, h: float, color: Color, top := -1.0, sides := 16, glow := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.height = h
	mesh.radial_segments = sides
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0 else top
	return part(parent,mesh,at,color,glow)

func ball(parent: Node3D, at: Vector3, r: float, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = 2*r
	mesh.radial_segments = 16
	mesh.rings = 8
	return part(parent,mesh,at,color,glow)

func ring(parent: Node3D, at: Vector3, r: float, wire: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = r+wire
	mesh.inner_radius = r-wire
	mesh.rings = 24
	mesh.ring_segments = 8
	return part(parent,mesh,at,color)

func light(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position = at
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_energy = energy
	return lamp
