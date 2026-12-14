extends Label3D

static func lettering(weight: int = 800) -> FontVariation:
	var face := SystemFont.new()
	face.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "STHeiti", "Heiti SC", "Microsoft YaHei", "Noto Sans CJK SC"])
	face.font_weight = weight
	var variation := FontVariation.new()
	variation.base_font = face
	variation.fallbacks = [ThemeDB.fallback_font]
	return variation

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
	var bold := lettering()
	bold.variation_embolden = 0.65
	bold.variation_transform = Transform2D(Vector2(1,0),Vector2(-0.2,1),Vector2.ZERO)
	tag.font = bold
	world.add_child(tag)
	tag.position = at
	var camera := tag.get_viewport().get_camera_3d()
	tag.global_basis = camera.global_basis
	tag.pixel_size *= minf(1.,camera.global_position.distance_to(tag.global_position)/4.)
	tag.rotate_object_local(Vector3.BACK,randf_range(-0.28,0.28))
	tag.scale = Vector3.ONE*0.12
	var tween := tag.create_tween().set_parallel()
	tween.tween_property(tag,"scale",Vector3.ONE,0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(tag,"position:y",at.y+0.85,0.56)
	tween.tween_property(tag,"modulate:a",0.0,0.24).set_delay(0.32)
	tween.chain().tween_callback(tag.queue_free)
