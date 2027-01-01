extends SceneTree
# Eggs, box, party, growth and saving. Uses its own save file.
const Catalog = preload("res://scripts/catalog.gd")
const Profile = preload("res://scripts/profile.gd")
const Battle = preload("res://scripts/battle.gd")
const PATH = "user://test_progress.json"
var failures = 0

func check(ok, what):
	if not ok:
		failures += 1
		push_error(what)

func _initialize():
	run.call_deferred()

func wipe():
	for end in ["",".bak",".broken",".tmp"]:
		DirAccess.remove_absolute(PATH+end)

func fresh():
	wipe()
	var p = Profile.new(PATH)
	p.rng.seed = 7
	p.load_game()
	return p

func write(text):
	var f = FileAccess.open(PATH,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func check_data():
	var order = Catalog.rarities().map(func(r): return r.id)
	var lowest = {}
	for egg in Catalog.eggs():
		var ids = egg.weights.keys()
		var ranks = ids.map(func(id): return order.find(id))
		check(not ranks.has(-1),"known rarity in "+egg.id)
		for i in range(1,ids.size()):
			check(ranks[i] > ranks[i-1] and egg.weights[ids[i]] < egg.weights[ids[i-1]],"weights fall from the lowest rarity: "+egg.id)
		lowest[egg.id] = ranks[0]
		check(not Catalog.odds(egg.id).is_empty(),"egg can hatch: "+egg.id)
	check(lowest.common == 0 and lowest.rare == 0 and lowest.epic == 1 and lowest.legendary == 2,"lowest candidate drops from the epic egg on")
	check(not Catalog.egg("common").weights.has("legendary"),"low egg excludes top companions")
	for region in Catalog.table("regions").regions:
		for id in region.egg_weights:
			check(not Catalog.egg(id).is_empty(),"region egg exists")
	for c in Catalog.companions():
		check(order.has(c.rarity),"rarity of "+c.id)
		check(c.has("scene") or c.has("look"),"drawing of "+c.id)
		for path in c.get("portraits",[]):
			check(ResourceLoader.exists(path),"portrait of "+c.id)
	var g = Catalog.growth()
	check(g.max_level.size() == g.stages.size() and g.evolve_cost.size() == g.stages.size()-1,"growth table lengths")

func check_eggs():
	var p = fresh()
	check(p.box.size() == 2 and p.party.size() == 2 and p.egg_total() == 1,"starting collection")
	check(p.hatch("legendary").is_empty(),"no egg, no hatch")
	p.eggs = {"epic":4000}
	var seen = {}
	var blood = 0
	for i in 4000:
		# Skip the disk write that hatch() makes.
		var id = Catalog.draw(Catalog.odds("epic"),p.rng)
		seen[id] = seen.get(id,0)+1
	check(not seen.has("common"),"excluded rarity never appears")
	for id in seen:
		check(absf(seen[id]/4000.0-Catalog.odds("epic")[id]) < 0.03,"hatch rate "+id)
	p.eggs = {"rare":150}
	for i in 150:
		var e = p.hatch("rare")
		blood += int(e.variant == "blood")
		check(e.level == 1 and e.stage == 0 and p.power_scale(e) == 1.0,"same base stats from any egg")
	check(p.egg_total() == 0 and p.box.size() == 152,"eggs become companions")
	check(blood > 0 and blood < 30,"variant roll")
	var before = p.sand
	var total = 0
	for wave in 15:
		var gain = p.grant_wave("garden",wave)
		total += gain.sand
		check((gain.egg != "") == (wave+1 in [3,5,10,15]),"egg wave "+str(wave+1))
	check(p.sand == before+total and p.egg_total() == 4,"wave rewards")

func check_party():
	var p = fresh()
	var second = p.add_companion("alice")
	check(p.toggle_party(second.uid) != "" and p.party.size() == 2,"one slot per companion")
	for id in ["slime","fox"]:
		check(p.toggle_party(p.add_companion(id).uid) == "","add "+id)
	check(p.toggle_party(p.add_companion("skeleton").uid) != "" and p.party.size() == 4,"party is full")
	for uid in p.party.duplicate():
		p.toggle_party(uid)
	check(p.party.size() == 1,"last companion stays")

func check_growth():
	var p = fresh()
	var e = p.box[0]
	check(not p.level_up(e) and e.level == 1,"no sand")
	p.sand = 1000000
	while p.level_up(e):
		pass
	check(e.level == 10 and p.sand == 1000000-630,"level cap and cost")
	for stage in 3:
		check(p.evolve(e),"evolve")
		check(not p.evolve(e),"needs the next cap")
		while p.level_up(e):
			pass
	check(e.stage == 3 and e.level == 40 and not p.evolve(e),"final stage")
	p.box[1].stage = 2
	p.add_companion("lumi").stage = 1
	check(p.bonuses().start_mana == 60 and p.bonuses().mana_per_second == 2,"owned effects, copies count once")
	check(p.battle_party()[0].levels[0].power == roundi(10*p.power_scale(e)),"growth reaches the battle")
	check(Catalog.companion("alice").levels[0].power == 10,"table untouched")
	var b = Battle.new(p.battle_party(),2)
	b.deploy(90,280)
	b.start()
	var mana = b.mana
	for i in 61:
		b.tick(b.STEP)
	check(b.mana-mana >= 2,"mana per second")

func check_save():
	var p = fresh()
	p.sand = 777
	p.hatch("common")
	p.toggle_party(p.party[1])
	p.level_up(p.box[0])
	var q = Profile.new(PATH)
	q.load_game()
	check(q.sand == p.sand and q.box == p.box and q.party == p.party and q.eggs == p.eggs and q.next_uid == p.next_uid,"round trip")
	# Damaged main file: recover from the backup and keep the damaged copy.
	write('{"version":1,"sand":')
	q = Profile.new(PATH)
	q.load_game()
	check(q.box.size() == 3 and q.recovered != "" and FileAccess.file_exists(PATH+".broken"),"backup recovery")
	wipe()
	write("garbage")
	q.load_game()
	check(q.box.size() == 2 and q.recovered != "","start over when nothing is readable")
	wipe()
	write(JSON.stringify({"version":99,"box":[],"eggs":{},"party":[]}))
	q.load_game()
	check(FileAccess.get_file_as_string(PATH+".broken").contains("99"),"newer save is preserved")
	wipe()
	write(JSON.stringify({"version":1,"sand":-5,"eggs":{"common":"x"},"next_uid":1,"party":[9,3,3,4],
		"box":[7,{"uid":3,"id":"alice","level":999,"stage":9},{"uid":4,"id":"removed","level":2},{"uid":3,"id":"lumi"}]}))
	q.load_game()
	check(q.sand == 0 and q.box.size() == 2 and q.owned().size() == 1 and q.party == [3] and q.box[0].level == 40 and q.next_uid == 5,"invalid values are repaired")

func touch(x,y,down):
	var t = InputEventScreenTouch.new()
	t.pressed = down
	t.position = root.get_final_transform()*Vector2(x,y)
	Input.parse_input_event(t)
	Input.flush_buffered_events()

func tap(x,y):
	touch(x,y,true)
	await process_frame
	touch(x,y,false)
	await process_frame

func press(s,title):
	for b in s.hub.find_children("*","Button",true,false):
		if b.text.begins_with(title) and not b.disabled and not b.is_queued_for_deletion():
			var c = b.get_global_rect().get_center()
			await tap(c.x,c.y)
			await process_frame
			return
	check(false,"button "+title)

func check_screens():
	wipe()
	var s = load("res://main.tscn").instantiate()
	s.save_path = PATH
	root.add_child(s)
	await process_frame
	await process_frame
	check(s.hub.visible,"starts at the school")
	await press(s,"부화 1")
	check(s.hub.view == "eggs","egg tab by touch")
	# The tab is also called 부화, so press the egg row directly.
	s.hub.hatch("common")
	check(s.profile.box.size() == 3 and s.profile.egg_total() == 0,"hatch on screen")
	await press(s,"보관함")
	check(s.hub.view == "box","box tab")
	await press(s,"성장")
	check(s.hub.view == "detail","detail")
	s.profile.sand = 500
	s.hub.refresh()
	await process_frame
	await press(s,"성장")
	check(s.profile.find(s.hub.focus).level == 2,"grow on screen")
	await press(s,"편성")
	for id in ["fox","skeleton","slime"]:
		if s.profile.party.size() < 4 and not s.profile.party.any(func(u): return s.profile.find(u).id == id):
			s.profile.toggle_party(s.profile.add_companion(id).uid)
	await press(s,"출발")
	check(s.hub.view == "home","home tab")
	s.hub.game.enter_battle()
	await process_frame
	check(not s.hub.visible and s.g.roster.size() == 4,"battle with four companions")
	await tap(2*(13+514*0.375),1780)
	check(s.g.pick == 1,"second of four cards by touch")
	s.tap(200,880)
	s.g.mana = 9999
	for i in 4:
		s.g.ready_unit(i)
		s.g.deploy(s.g.cells[i].x,s.g.cells[i].y)
	check(s.g.units.size() == 4 and s.players.size() == 1,"only Alice uses the rig")
	s.g.dismiss()
	s.g.start()
	for i in 20:
		s.g.advance(0.2)
	await process_frame
	s.g.paused = true
	# One touch must leave the battle without also pressing something in the hub.
	await tap(540,1300)
	check(s.hub.visible and s.hub.view == "home" and s.players.is_empty(),"leave by touch")
	s.enter_battle()
	s.g.phase = "play"
	s.g.wave = 2
	s.g.sent = s.g.total()
	s.g.tick(s.g.STEP)
	check(s.earned.eggs == 1 and s.profile.egg_total() == 1,"egg from a cleared wave")
	var q = Profile.new(PATH)
	q.load_game()
	check(q.egg_total() == 1 and q.box.size() == s.profile.box.size(),"reward already saved")
	s.queue_free()
	await process_frame

func run():
	check_data()
	check_eggs()
	check_party()
	check_growth()
	check_save()
	await check_screens()
	wipe()
	print("Progress failures ",failures)
	quit(1 if failures else 0)
