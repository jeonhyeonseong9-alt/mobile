extends SceneTree

var finished := 0

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var gallery := preload("res://assets/garden_enemies/Preview.tscn").instantiate()
	root.add_child(gallery)
	assert(gallery.models.size() == 8)
	for actor in gallery.models:
		actor.death_finished.connect(count_death)
		actor.play(&"reset")
		var anchor: Vector2 = actor.position
		var pose: Node2D = actor.get_child(0)
		assert(pose.get_child_count() == 6)
		assert(actor.PIVOTS[actor.species].size() == 12)
		for part in pose.get_children():
			assert(part.position + part.offset == Vector2(-100, -184))
		var sheet: Image = pose.get_child(3).texture.get_image()
		for part in pose.get_children():
			if part.visible:
				assert(sheet.get_region(Rect2i(part.region_rect)).get_used_rect().has_area())
		actor.play(&"move")
		actor._process(0.12)
		assert(pose.get_child(2).rotation != 0.0)
		actor.play(&"hit")
		actor._process(0.08)
		assert(pose.modulate.g < 1)
		actor.speed_scale = 0
		var frozen: Transform2D = pose.transform
		actor._process(0.2)
		assert(pose.transform == frozen)
		actor.speed_scale = 2
		actor._process(0.1)
		assert(pose.modulate == Color.WHITE)
		actor.play(&"death")
		actor.play(&"move")
		actor._process(0.23)
		assert(not actor.is_processing() and pose.modulate.a == 0)
		assert(actor.position == anchor)
	assert(finished == 8)
	gallery.show_action(&"idle")
	for actor in gallery.models:
		assert(actor.is_processing() and actor.get_child(0).modulate == Color.WHITE)
	print("Garden gallery OK: 4 species, 8 instances")
	quit()

func count_death() -> void:
	finished += 1
