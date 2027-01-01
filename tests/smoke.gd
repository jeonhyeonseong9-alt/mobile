extends SceneTree
# Run with godot --headless --script res://tests/smoke.gd
const Battle = preload("res://scripts/battle.gd")
var failures = 0
var peak = 0

func check(ok, message):
	if not ok:
		failures += 1
		push_error(message)

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.g.road.size() > 45 and scene.g.length_px > 1600, "invalid route")
	var t = InputEventScreenTouch.new()
	t.position = Vector2(660,566)
	t.pressed = true
	scene._input(t)
	check(scene.g.slot == 1, "touch must select pad 2")
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(840,1760)
	click.pressed = true
	scene._input(click)
	check(scene.g.phase == "play", "mouse start")
	scene.tap(409,55)
	check(scene.g.speed == 2, "speed button")
	scene.g.advance(0.2)
	check(scene.g.sent == 1 and scene.g.cards.is_empty(), "attacked outside range")
	scene.tap(492,49)
	var stamp = scene.g.time
	scene.g.advance(0.2)
	check(scene.g.time == stamp, "pause stops the simulation")
	await process_frame
	scene.tap(230,413)
	check(scene.g.muted, "mute toggle")
	scene.tap(226,481)
	scene.tap(424,888)
	stamp = scene.g.time
	scene.g.advance(0.2)
	check(scene.g.time == stamp and scene.g.moving, "tactical pause")
	scene.tap(155,283)
	scene.g.advance(0.04)
	check(scene.g.slot == 0 and not scene.g.can_move, "relocation")
	check(scene.g.charge > 0.0 and scene.g.reload > 0.0, "auto cast and shot")
	scene.tap(420,880)
	scene.tap(155,616)
	check(scene.g.slot == 0 and scene.g.inspected, "second move should fail")
	await process_frame
	scene.tap(495,44)
	scene.tap(200,564)
	check(scene.g.phase == "prepare" and scene.g.life == 3 and scene.g.time == 0 and scene.g.muted, "restart state")
	check(scene.g.enemies.is_empty() and scene.g.cards.is_empty() and scene.g.charge == 0, "restart must clear projectiles")
	# One slowed enemy moves at the original speed when the effect ends.
	var g = Battle.new()
	g.start()
	g.tick(g.STEP)
	var e = g.enemies.front()
	check(e.slow > 0 and g.cards.size()==1, "first tick trigger")
	g.reach = 0
	e.hp = 1000
	g.advance(0.1)
	check(e.d < 6, "slow inactive")
	for i in 180:
		g.tick(g.STEP)
	var d = e.d
	g.tick(g.STEP)
	check(e.slow == 0 and is_equal_approx(e.d-d,e.speed*g.STEP), "slow did not expire")
	g = Battle.new()
	g.start()
	g.spawn()
	g.spawn()
	g.enemies[1].d = 35
	g.locate(g.enemies[1])
	check(g.target().id == 1, "incorrect first target")
	g.enemies[1].reserved = g.enemies[1].hp
	check(g.target().id == 0, "incoming lethal shot")
	g.enemies[0].d = g.length_px-0.1
	g.tick(g.STEP)
	g.tick(g.STEP)
	check(g.life == 2 and g.escaped == 1, "enemy should only escape once")
	# Full matches through the button handlers, incl. loss, win, reward and restart.
	for winning in [true,false]:
		scene.restart()
		scene.tap(330,283)
		for wave in 3:
			scene.tap(427,875)
			check(scene.g.phase == "play" and scene.g.can_move,"wave start")
			var seen_last = false
			for i in 4000:
				scene.g.tick(scene.g.STEP)
				peak = maxi(peak,scene.g.enemies.size())
				if scene.g.phase != "play":
					break
				if scene.g.sent == scene.g.COUNTS[wave] and not scene.g.enemies.is_empty():
					seen_last = true
			check(seen_last, "ended wave on final spawn")
			await process_frame
			if wave < 2:
				check(scene.g.phase == "reward","wave reward missing")
				if winning:
					scene.tap(370 if wave == 0 else 150,445)
				else:
					scene.tap(150 if wave == 0 else 370,445)
				check(scene.g.phase == "prepare" and scene.g.upgrades.size()==wave+1, "upgrade not applied")
		if winning:
			check(scene.g.phase == "won" and scene.g.kills+scene.g.escaped==32,"win")
		else:
			check(scene.g.phase == "lost" and scene.g.life==0,"loss")
		scene.tap(213,568)
		check(scene.g.phase == "prepare" and scene.g.upgrades.is_empty(),"end restart")
	var first = []
	for pad in [0,4]:
		g = Battle.new()
		g.deploy(pad)
		g.start()
		for i in 1600:
			g.tick(g.STEP)
			if not g.cards.is_empty():
				first.append(g.time)
				break
	check(first.size()==2 and first[1] > first[0]+5, "placement must change first shot time")
	print("Godot smoke test | failures=",failures," peak=",peak," first shots=",first)
	quit(1 if failures else 0)
