extends Node2D

const UNITS := [
	preload("res://assets/garden_enemies/SproutSlime.tscn"),
	preload("res://assets/garden_enemies/BriarRabbit.tscn"),
	preload("res://assets/garden_enemies/MossTurtle.tscn"),
	preload("res://assets/garden_enemies/GardenKeeper.tscn")
]
const LABELS := ["새싹 슬라임", "가시덩굴 토끼", "이끼 갑옷 거북이", "고대 정원지기"]
const WIDTHS := [40, 46, 50, 80]
var models: Array[Node] = []

func caption(value: String, center: Vector2, size: int) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.position = center - Vector2(240, 0)
	label.size.x = 480
	add_child(label)

func _ready() -> void:
	caption("정원 도감", Vector2(540, 75), 62)
	for i in 4:
		var pos := Vector2(285 + 510 * (i % 2), 590 + 495 * floori(i / 2.0))
		for small in [false, true]:
			var actor := UNITS[i].instantiate() as Node2D
			actor.position = Vector2(334 + i * 150, 1380) if small else pos
			actor.scale = Vector2.ONE * (WIDTHS[i] / 200.0 if small else 1.85)
			add_child(actor)
			models.append(actor)
			actor.play(&"move")
		caption(LABELS[i], pos + Vector2(0, 26), 40)
	var alice := preload("res://assets/alice_rig/Alice.tscn").instantiate()
	alice.position = Vector2(184, 1380)
	alice.scale = Vector2.ONE * (63.0 / 512.0)
	add_child(alice)
	caption("앨리스와 크기 비교", Vector2(540, 1410), 32)
	for i in 4:
		var button := Button.new()
		button.text = ["대기", "이동", "피격", "퇴장"][i]
		button.position = Vector2(46 + i * 252, 1590)
		button.size = Vector2(232, 132)
		button.add_theme_font_size_override("font_size", 40)
		button.pressed.connect(show_action.bind([&"idle", &"move", &"hit", &"death"][i]))
		add_child(button)

func show_action(action: StringName) -> void:
	for actor in models:
		if not actor.is_processing():
			actor.play(&"reset")
		actor.play(action)
