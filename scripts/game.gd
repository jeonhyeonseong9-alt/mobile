extends "res://scripts/paint.gd"

const Battle = preload("res://scripts/battle.gd")
@export_group("전투 테스트")
## 새 전투에서 사용할 마력. 앨리스 소환에 최소 300이 필요합니다.
@export_range(300, 9999, 10) var starting_mana: int = 520
## 시작할 교시. 처음부터 플레이하려면 1로 설정하세요.
@export_range(1, 15, 1) var starting_wave: int = 1
## 시작 시 전투 배속
@export_range(1, 2, 1) var starting_speed: int = 1

const ALICE_SCENE = preload("res://assets/alice_rig/Alice.tscn")
const RIG_SCALE = 63.0 / 512.0
var players: Dictionary[int, AnimationPlayer] = {}
var foreground = preload("res://scripts/foreground.gd").new()
var g = Battle.new()
var sound = preload("res://scripts/sound.gd").new()

func _ready():
	super()
	add_child(sound)
	# The rig's sprites use absolute Z indices 0 through 7.
	foreground.z_index = 8
	add_child(foreground)
	apply_settings()

func apply_settings():
	g.mana = starting_mana
	g.wave = starting_wave - 1
	g.speed = starting_speed
	foreground.g = g
	g.deployed.connect(_on_deployed)
	g.sold.connect(_on_sold)
	g.action.connect(_on_action)
	g.stepped.connect(_advance_rigs)

func _on_deployed(u):
	if u.kind != 0:
		return
	var rig := ALICE_SCENE.instantiate() as Node2D
	rig.position = Vector2(u.x, u.y + 14)
	rig.scale = Vector2.ONE * RIG_SCALE
	var player: AnimationPlayer = rig.get_node("AnimationPlayer")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	players[u.id] = player
	add_child(rig)
	player.advance(0)

func _on_sold(id: int):
	if players.has(id):
		var rig := players[id].get_parent()
		rig.hide()
		rig.queue_free()
		players.erase(id)

func _on_action(u, clip: StringName):
	if not players.has(u.id):
		return
	var player := players[u.id]
	player.get_parent().scale = Vector2(u.face, 1) * RIG_SCALE
	# A card can launch on the same tick as the watch skill.
	if player.current_animation != &"skill":
		player.play(clip)
		player.advance(0)

func _advance_rigs(dt: float):
	for player in players.values():
		player.advance(dt)

func _process(delta):
	g.advance(delta)
	if not g.muted:
		for cue in g.cues:
			sound.play_cue(cue)
	g.cues.clear()
	foreground.queue_redraw()
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and g != null and g.phase == "play":
		g.paused = true

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		tap(event.position.x/2.0,event.position.y/2.0)
	elif event is InputEventScreenTouch and event.index == 0 and event.pressed:
		tap(event.position.x/2.0,event.position.y/2.0)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			tap(493,52)
		if event.keycode == KEY_SPACE:
			tap(414,796)

func restart():
	for id in players.keys():
		_on_sold(id)
	var quiet = g.muted
	g = Battle.new()
	g.muted = quiet
	apply_settings()

func tap(x,y):
	if x < 0 or x >= 540 or y < 0 or y >= 960:
		return
	if g.paused:
		if y >= 454 and y <= 519:
			g.paused = false
		elif y >= 537 and y <= 600:
			restart()
		elif y >= 380 and y <= 442:
			g.muted = not g.muted
		elif x > 460 and y < 96:
			g.paused = false
		return
	if g.phase == "won" or g.phase == "lost":
		if y >= 534 and y <= 607:
			restart()
		return
	if y < 100:
		if x >= 460:
			g.paused = true
		elif x >= 384:
			g.speed = 3-g.speed
		return
	if y >= 765:
		if y < 824:
			if x >= 326 and g.phase == "prepare":
				g.start()
			elif g.selected >= 0 or g.pick >= 0:
				g.dismiss()
		elif g.selected >= 0:
			if x < 246:
				g.dismiss()
			elif x < 362:
				g.sell()
			elif g.sale:
				g.sale = false
			else:
				g.upgrade()
		else:
			g.ready_unit(0 if x < 270 else 1)
		return
	var index = g.occupant(g.cell_at(x,y))
	if index >= 0:
		g.dismiss()
		g.selected = index
	elif g.pick >= 0:
		g.deploy(x,y)
	else:
		g.dismiss()

func _draw():
	paint_game()

func paint_game():
	if g.selected >= 0:
		var chosen = g.units[g.selected]
		var reach = g.BOOK[chosen.kind][chosen.lv][2]
		disc(chosen.x,chosen.y,reach,"#5487e437")
		ring(chosen.x,chosen.y,reach,"#f6ffffdf",2)
	for e in g.enemies:
		slime(e)
	for c in g.cells:
		var index = g.occupant(c.id)
		if index < 0:
			continue
		var u = g.units[index]
		var x = u.x
		var y = u.y-4
		if index == g.selected:
			panel(x-31,y-23,62,54,3,"#ffed8535","#fff0a2",2.5)
		oval(x+2,y+18,25,7,"#263a4580")
		oval(x,y+16,19,5,"#ffe897b0")
		if u.cast > 0:
			var radius = (1-u.cast/0.8)*g.BOOK[u.kind][u.lv][2]
			disc(x,y,radius,"#73cfff32")
			ring(x,y,radius,ICE,2.8)
			for j in range(12):
				var theta = j*PI/6
				stroke(x+radius*cos(theta),y+radius*sin(theta),x+radius*0.86*cos(theta),y+radius*0.86*sin(theta),WHITE,2.4)
		if u.kind == 1:
			var a = g.time*3.6+u.id*1.42
			var elapsed = g.BOOK[u.kind][u.lv][3]-u.cool
			var kick = maxf(0,1-elapsed/0.32)*cos(elapsed*6)
			lumi(x,y-2+sin(a)*2,0.84+kick*0.11,u.face,a)

func slime(e):
	var x = e.x
	var y = e.y-3
	var r = 20.0
	var fill = "#57cce7"
	var shade = "#388ada"
	var outline = "#284e85"
	if g.wave%3 == 1:
		fill = "#b597fe"
		shade = "#895cd5"
		outline = "#412987"
	if g.wave%3 == 2:
		fill = "#fa91ac"
		shade = "#df5681"
		outline = "#862f64"
	if e.boss:
		r = 29.0
	if e.hit > 0.09:
		fill = WHITE
	var hop = abs(sin(g.time*5+e.id))*4
	oval(x,y+r*0.7,r*1.1,r*0.35,"#683f4b59")
	y -= hop
	if e.slow > 0:
		disc(x,y,r+5,"#88edff66")
		ring(x,y,r+5,ICE,2.7)
	oval(x,y,r,r*0.9,outline)
	oval(x,y,r-2,r*0.9-2,shade)
	oval(x,y-r*0.18,r*0.86,r*0.63,fill)
	oval(x-r*0.33,y-r*0.51,r*0.23,r*0.12,"#ffffffb5")
	for side in [-1,1]:
		oval(x+side*r*0.34,y,2.3,4.1,INK)
		oval(x+side*r*0.53,y+5,3,1.6,"#ffb1af")
	stroke(x-2.2,y+4,x+2.2,y+4,INK,1.8)
	if e.boss:
		poly([x-12,y-22,x-16,y-37,x-6,y-32,x,y-42,x+7,y-32,x+16,y-37,x+12,y-22],"#8d493a")
		poly([x-10,y-24,x-13,y-34,x-5,y-29,x,y-39,x+6,y-29,x+13,y-34,x+10,y-24],GOLD)
		diamond(x,y-29,4,"#ed4553")
		y -= 12
	panel(x-r,y-r-12,r*2,6,3,INK)
	panel(x-r+1,y-r-11,maxf(1,(r*2-2)*e.hp/e.maxhp),4,2,"#77f09a")
	if e.slow > 0:
		clock_icon(x+r-1,y-r-10,8)
