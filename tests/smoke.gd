extends SceneTree
const Battle = preload("res://scripts/battle.gd")
var failures = 0
func check(ok, what):
	if not ok:
		failures += 1
		push_error(what)

func _initialize():
	run.call_deferred()

func check_alice(s):
	s.restart()
	s.tap(142,280)
	var u = s.g.units[0]
	var player: AnimationPlayer = s.players[u.id]
	var rig = player.get_parent()
	check(rig.scene_file_path == "res://assets/alice_rig/Alice.tscn", "art scene")
	check(rig.position == Vector2(u.x, u.y+14), "feet on shadow")
	check(player.current_animation == "idle", "idle after deployment")
	s.g.start()
	s.g.advance(s.g.STEP)
	check(player.current_animation == "attack", "attack on first shot")
	check(rig.scale.x < 0, "face left")
	s.g.advance(0.1)
	var at := player.current_animation_position
	s.tap(490,42)
	s.g.advance(0.1)
	check(player.current_animation_position == at, "freeze pose on pause")
	s.tap(200,480)
	s.tap(418,47)
	s.g.advance(0.1)
	check(is_equal_approx(player.current_animation_position-at,0.2), "double speed")
	s.g.advance(0.1)
	check(player.current_animation == "idle", "attack returns to idle")
	s.g.mana = 9999
	s.g.selected = 0
	for i in 5:
		s.g.upgrade()
	s.g.spawn()
	var target = s.g.enemies.back()
	target.x = u.x+30
	target.y = u.y
	target.d = 100
	u.cool = 0
	s.g.attack(u)
	check(rig.scale.x > 0, "face right")
	check(player.current_animation == "skill" and target.stop > 0, "watch takes priority over simultaneous shot")
	s.g.enemies.clear()
	s.g.cards.clear()
	s.g.phase = "prepare"
	s.g.advance(0.25)
	check(player.current_animation == "skill", "watch still playing")
	s.g.advance(0.25)
	check(player.current_animation == "idle", "watch returns to idle")
	s.tap(315,882)
	check(not rig.is_queued_for_deletion(), "sale confirmation retains rig")
	s.tap(315,882)
	check(s.players.is_empty() and rig.is_queued_for_deletion(), "sale releases rig")

func run():
	var s = load("res://main.tscn").instantiate()
	s.save_path = "user://test_smoke.json"
	for end in ["",".bak"]:
		DirAccess.remove_absolute(s.save_path+end)
	root.add_child(s)
	await process_frame
	s.enter_battle()
	check(s.g.cells.size()==31,"cell count")
	for c in s.g.cells:
		check(s.g.cell_at(c.x-31,c.y+27)==c.id,"tile bottom left")
		check(s.g.cell_at(c.x+31,c.y-27)==c.id,"tile top right")
		var probe=Battle.new()
		probe.deploy(c.x+19,c.y-11)
		check(probe.units[0].x==c.x and probe.units[0].y==c.y,"center snap")
		probe.ready_unit(1)
		probe.deploy(c.x,c.y)
		check(probe.mana==220 and probe.units.size()==1,"occupied cell should cost nothing")
	s.tap(206,217)
	s.tap(334,310)
	s.tap(246,155)
	check(s.g.units.is_empty(),"road blocked")
	var t = InputEventScreenTouch.new()
	t.pressed = true
	t.position = Vector2(630,560)
	s._input(t)
	await process_frame
	check(s.g.units.size()==1 and s.g.mana==220,"summon")
	s.g.ready_unit(1)
	s.tap(301,273)
	check(s.g.units.size()==2 and s.g.units[1].x==270,"adjacent cell")
	s.tap(302,273)
	check(s.g.selected==0,"boundary selection")
	s.restart()
	s.tap(315,280)
	s.tap(438,889)
	check(s.g.units[0].lv==1 and s.g.mana==10,"upgrade")
	s.tap(438,889)
	check(s.g.units[0].lv==1 and s.g.mana==10,"funds")
	s.tap(315,882)
	check(s.g.sale and s.g.units.size()==1,"confirm")
	s.tap(315,882)
	check(s.g.mana==367 and s.g.units.is_empty(),"refund")
	s.g.mana=20000
	for i in 5:
		s.g.ready_unit(i%2)
		s.g.deploy([315,198,285,456,155][i],[280,275,462,457,616][i])
	for k in 2:
		s.g.ready_unit(k)
		s.g.deploy(76,275)
	check(s.g.units.size()==5 and s.g.pick==-1,"limits")
	s.tap(420,790)
	s.tap(315,280)
	for i in 6:
		s.tap(435,875)
	check(s.g.units[0].lv==5 and s.g.units[2].lv==0,"independent ranks")
	s.g.advance(0.25)
	s.g.advance(0.25)
	s.g.advance(0.25)
	await process_frame
	check(s.players.size()==3,"three independent Alice rigs")
	s.tap(490,42)
	var at=s.g.time
	s.g.advance(0.2)
	check(s.g.time==at,"pause")
	s.tap(200,555)
	check(s.g.mana==520 and s.g.units.is_empty(),"restart")
	check(s.players.is_empty(),"restart clears rigs")
	check_alice(s)
	var g=Battle.new()
	g.deploy(90,280)
	g.start()
	g.tick(g.STEP)
	check(g.cards.size()==1 and g.enemies[0].slow==0,"basic attack")
	g.mana=9999
	g.selected=0
	for i in 5:
		g.upgrade()
	g.tick(g.STEP)
	check(g.enemies.front().stop>0,"time stop")
	for win in [false,true]:
		g=Battle.new()
		for wave in 15:
			for i in range(1 if not win else 5):
				if i>=g.units.size():
					g.ready_unit(i%2)
					g.deploy([314,228,200,331,455][i],[280,278,459,616,445][i])
				if i<g.units.size() and win:
					g.selected=i
					for j in 5:
						g.upgrade()
			g.start()
			for j in 5500:
				g.tick(g.STEP)
				if g.phase!="play":
					break
			if g.phase=="lost":
				break
		check((win and g.phase=="won") or (not win and g.phase=="lost"),"full playthrough")
		print(g.phase," wave ",g.wave+1," kills ",g.kills," HP ",g.life)
	s.starting_mana = 4200
	s.starting_wave = 5
	s.starting_speed = 2
	s.restart()
	check(s.g.mana == 4200 and s.g.wave == 4 and s.g.speed == 2, "inspector settings")
	print("Failures ",failures)
	quit(1 if failures else 0)
