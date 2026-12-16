extends Node3D

const Models := preload("res://scripts/models.gd")
var materials := {}

func light(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	parent.add_child(lamp)
	lamp.position = at
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_energy = energy
	return lamp
