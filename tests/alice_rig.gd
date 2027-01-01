extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var preview := preload("res://assets/alice_rig/Preview.tscn").instantiate()
	root.add_child(preview)
	var alice := preview.get_node("Alice") as Node2D
	var player := alice.get_node("AnimationPlayer") as AnimationPlayer
	player.advance(0.0)
	assert(player.current_animation == "idle")
	var original := preload("res://assets/alice.webp").get_image()
	var result := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	var parts := alice.find_children("*", "Sprite2D", true, false)
	assert(parts.size() == 11)
	for part: Sprite2D in parts:
		var pixels := part.texture.get_image()
		var origin := Vector2i((alice.to_local(part.global_position) + part.offset).round()) + Vector2i(246, 504)
		for y in pixels.get_height():
			for x in pixels.get_width():
				var color := pixels.get_pixel(x, y)
				if color.a > 0:
					var point := origin + Vector2i(x, y)
					assert(result.get_pixelv(point).a == 0)
					result.set_pixelv(point, color)
	var mismatches := 0
	for y in 512:
		for x in 512:
			var pixel := original.get_pixel(x, y)
			var actual := result.get_pixel(x, y)
			if pixel.a != actual.a or (pixel.a > 0 and pixel != actual):
				mismatches += 1
	print("Pixel differences: ", mismatches)
	assert(mismatches == 0)
	for action in ["Attack", "Skill"]:
		preview.get_node(action).emit_signal("pressed")
		assert(player.current_animation == action.to_lower())
		player.advance(0.14)
		assert(absf(alice.get_node("Torso/CardArm").rotation) > 0.001)
		player.advance(1.0)
		player.advance(0.01)
		assert(player.current_animation == "idle")
	print("Alice rig OK")
	quit()
