extends Label3D

static func pop(world: Node,at: Vector3,word: String,color: Color=Color("ffd43b")) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tag := Label3D.new()
	tag.text = word
	tag.font_size = 64
	tag.outline_size = 22
	tag.outline_modulate = Color.BLACK
	tag.modulate = color
	tag.pixel_size = 0.009
	tag.no_depth_test = true
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.5
	bold.variation_transform = Transform2D(Vector2(1,0),Vector2(-0.2,1),Vector2.ZERO)
	tag.font = bold
	world.add_child(tag)
	tag.position = at
	tag.global_basis = tag.get_viewport().get_camera_3d().global_basis
	tag.rotate_object_local(Vector3.BACK,randf_range(-0.28,0.28))
	tag.scale = Vector3.ONE*0.12
	var tween := tag.create_tween().set_parallel()
	tween.tween_property(tag,"scale",Vector3.ONE,0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(tag,"position:y",at.y+0.85,0.56)
	tween.tween_property(tag,"modulate:a",0.0,0.24).set_delay(0.32)
	tween.chain().tween_callback(tag.queue_free)
