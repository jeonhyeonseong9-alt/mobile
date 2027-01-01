@tool
extends Node2D
## Visual only. The parent controls path movement, direction and removal.
signal death_finished

enum Species { SPROUT, BRIAR, MOSS, KEEPER }
@export var species: Species = Species.SPROUT
@export_range(0.0, 5.0) var speed_scale := 1.0

const SHEET := preload("res://assets/garden_enemies/garden.svg")
const PERIOD := [0.69, 0.46, 1.16, 1.38]
const PIVOTS := [
	[0,0, 0,0, 96,69, 100,180, 113,122, 73,68],
	[137,155, 76,155, 91,90, 100,149, 112,113, 102,78],
	[138,155, 61,155, 49,134, 95,145, 122,126, 86,87],
	[128,155, 73,155, 100,102, 100,143, 100,100, 100,63]
]
var _parts: Array[Sprite2D] = []
var _pose := Node2D.new()
var _phase := 0.0
var _hit := 0.0
var _death := -1.0
var _moving := false

func _ready() -> void:
	add_child(_pose)
	var points: Array = PIVOTS[species]
	for i in 6:
		var part := Sprite2D.new()
		_pose.add_child(part)
		_parts.append(part)
		part.texture = SHEET
		part.region_enabled = true
		part.region_rect = Rect2(200 * i, 200 * species, 200, 200)
		part.region_filter_clip_enabled = true
		part.centered = false
		part.offset = -Vector2(points[i * 2], points[i * 2 + 1])
		part.position = -part.offset - Vector2(100, 184)
		part.visible = species != Species.SPROUT or i >= 2
	_draw_pose()
	set_process(not Engine.is_editor_hint())

func play(action: StringName) -> void:
	if action == &"reset":
		_phase = 0.0
		_hit = 0.0
		_death = -1.0
		_moving = false
		set_process(true)
	elif _death >= 0.0:
		return
	elif action == &"move" or action == &"idle":
		_moving = action == &"move"
	elif action == &"hit":
		_hit = 0.16
	elif action == &"death":
		_death = 0.0
		_hit = 0.0
	_draw_pose()

func _process(delta: float) -> void:
	var dt := delta * speed_scale
	if dt <= 0.0 or _death >= 0.44:
		return
	if _death >= 0.0:
		_death = minf(0.44, _death + dt)
	else:
		_phase = fmod(_phase + dt * TAU / (PERIOD[species] if _moving else 2.3), TAU)
		_hit = maxf(0.0, _hit - dt)
	_draw_pose()
	if _death >= 0.44:
		set_process(false)
		death_finished.emit()

func _draw_pose() -> void:
	var wave := sin(_phase)
	var step := wave if _moving else 0.0
	var jump := maxf(0, step)
	var bump := sin(PI * _hit / 0.16)
	var fall := maxf(0, _death / 0.44)
	var lift := 0.0
	var stretch := wave * 0.014
	var tilt := 0.0
	var sway := 0.0
	for i in 6:
		var part := _parts[i]
		part.position = -part.offset - Vector2(100, 184)
		part.rotation = 0.0
	if species == Species.SPROUT:
		lift = 22 * jump
		stretch += step * 0.115
		_parts[2].rotation = 0.13 * wave + 0.24 * step
		_parts[4].position.y += 2 * wave
		_parts[5].position.y -= 2 * wave
	elif species == Species.BRIAR:
		lift = 30 * jump
		stretch += 0.05 * step
		_parts[0].rotation = -step * 0.48
		_parts[1].rotation = step * 0.52
		_parts[2].rotation = -0.15 * wave
		tilt = -0.08 * step
		sway = -0.19 * wave
	else:
		var heavy := species == Species.KEEPER
		for i in 2:
			var sign_x := 1.0 if i == 0 else -1.0
			_parts[i].position.x += sign_x * step * 9
			if _moving:
				_parts[i].position.y -= maxf(0, sign_x * cos(_phase)) * 9
		_parts[2].rotation = step * (0.09 if heavy else 0.16)
		_parts[3].rotation = step * 0.035
		tilt = wave * 0.035
		if heavy:
			_parts[2].position.y += 3.0 * wave
			_parts[4].position.y += 2.0 * wave
		else:
			_parts[4].position.x += 3 * wave
			_parts[5].rotation = step * 0.035
	_parts[4].rotation = tilt
	if species == Species.BRIAR or species == Species.KEEPER:
		_parts[5].position = _parts[4].position + (_parts[5].position - _parts[4].position).rotated(tilt)
		_parts[5].rotation = tilt + sway
	_pose.position = Vector2(-9 * bump, -lift * (1 - fall) - 14 * sin(PI * fall))
	_pose.rotation = -0.07 * bump - 0.34 * fall
	_pose.scale = Vector2(1 - stretch + bump * 0.08, 1 + stretch - bump * 0.1) * (1 - fall * fall)
	_pose.modulate = Color(1.0, 1 - 0.48 * _hit / 0.16, 1 - 0.55 * _hit / 0.16, 1 - fall)
