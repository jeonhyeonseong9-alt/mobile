extends RefCounted

signal deployed(unit)
signal sold(id: int)
signal action(unit, clip: StringName)
signal stepped(dt: float)
signal cleared(wave: int)

# Coordinates in the 540 × 960 design space. The garden and combat share this route.
const Catalog = preload("res://scripts/catalog.gd")
# Companions taken into this battle. units[].kind is an index into this list.
var roster = []
var mana_rate = 0.0
var mana_part = 0.0
# 1 = buildable high ground. Missing rows leave room for the lower road.
const GRID = [[1,1,0,1,1,1,0],[1,1,1,1,1,1,0],[0,0,0,0,0,0,0],[0,1,1,1,1,1,1],[0,0,1,1,1,0,1],[0,0,0,0,0,0,0],[1,1,1,1,1,1,0],[0,1,1,0,1,1,0]]
const TILE_W = 64
const TILE_H = 56
const LEFT = 46
const TOP = 189
var cells = []
const HEALTH = [15,28,45,69,88,120,159,210,262,318,396,475,570,680,825]
const MAX_LIFE = 5
const STEP = 1.0/60.0
var road = []
var length_px = 0.0
var enemies = []
var cards = []
var sparks = []
var cues = []
var phase = "prepare"
var paused = false
var muted = false
var wave = 0
var life = MAX_LIFE
var kills = 0
var escaped = 0
var sent = 0
var speed = 1
var time = 0.0
var spawn_in = 0.0
var hurt = 0.0
var reserve = 0.0
var units = []
var mana = 520
var pick = 0
var selected = -1
var sale = false
var notice = ""
var until = 0.0
var serial = 0

func _init(party = null, rate = 0.0):
	mana_rate = rate
	if party == null:
		party = []
		for id in Catalog.growth().start.companions:
			party.append(Catalog.battle_unit(id))
	roster = party
	for row in range(GRID.size()):
		for col in range(GRID[row].size()):
			if raised(row,col):
				cells.append({"x":LEFT+(col+0.5)*TILE_W,"y":TOP+(row+0.5)*TILE_H,"col":col,"row":row,"id":cells.size()})
	point(78,155)
	point(421,155)
	bend(421,196,-90,90)
	point(462,289)
	bend(421,289,0,90)
	point(119,330)
	bend(119,371,-90,-90)
	point(78,457)
	bend(119,457,180,-90)
	point(421,498)
	bend(421,539,-90,90)
	point(462,640)
	bend(421,640,0,90)
	point(81,681)

func raised(row,col):
	return row >= 0 and row < GRID.size() and col >= 0 and col < GRID[row].size() and GRID[row][col] == 1

func cell_at(x,y):
	for c in cells:
		if x >= c.x-TILE_W*0.5 and x < c.x+TILE_W*0.5 and y >= c.y-TILE_H*0.5 and y < c.y+TILE_H*0.5:
			return c.id
	return -1

func occupant(id):
	for i in range(units.size()):
		if units[i].cell == id:
			return i
	return -1

func point(x, y):
	if road.size() > 0:
		var last = road.back()
		length_px += dist(x,y,last.x,last.y)
	road.append({"x":x, "y":y, "d":length_px})

func bend(x, y, first, sweep):
	for i in range(1,13):
		var a = (first + sweep*i/12.0)*PI/180.0
		point(x+41*cos(a), y+41*sin(a))

func dist(x, y, tx, ty):
	return sqrt((x-tx)*(x-tx)+(y-ty)*(y-ty))

func locate(e):
	while e.seg < road.size()-1 and e.d > road[e.seg].d:
		e.seg += 1
	var a = road[e.seg-1]
	var b = road[e.seg]
	var t = clampf((e.d-a.d)/(b.d-a.d),0,1)
	e.x = a.x + (b.x-a.x)*t
	e.y = a.y + (b.y-a.y)*t

func count(kind):
	var n = 0
	for u in units:
		if u.kind == kind:
			n += 1
	return n

func message(s):
	notice = s
	until = time+1.6

func dismiss():
	selected = -1
	pick = -1
	sale = false
	until = 0

func ready_unit(kind):
	dismiss()
	if count(kind) >= roster[kind].limit:
		message("배치 한도에 도달했어요")
	elif mana < roster[kind].levels[0].cost:
		message("마력이 부족해요")
	else:
		pick = kind

func deploy(x,y):
	if pick < 0 or paused or phase == "won" or phase == "lost":
		return
	var cost = roster[pick].levels[0].cost
	if mana < cost or count(pick) >= roster[pick].limit:
		return
	var id = cell_at(x,y)
	if id < 0:
		message("체스판의 빈 잔디 칸을 선택하세요")
		return
	if occupant(id) >= 0:
		message("이미 배치된 칸이에요")
		return
	x = cells[id].x
	y = cells[id].y
	mana -= cost
	serial += 1
	units.append({"cell":id,"x":x,"y":y,"kind":pick,"id":serial,"lv":0,"spent":cost,"cool":0.0,"clock":0.0,"cast":0.0,"face":1,"flash":0.45})
	dismiss()
	selected = units.size()-1
	deployed.emit(units[selected])
	cues.append("place")

func upgrade():
	if selected < 0 or paused:
		return
	var u = units[selected]
	var levels = roster[u.kind].levels
	if u.lv+1 >= levels.size():
		return
	var cost = levels[u.lv+1].cost
	if cost > mana:
		message("마력 "+str(cost-mana)+" 부족")
		return
	mana -= cost
	u.spent += cost
	u.lv += 1
	u.flash = 0.55
	until = 0
	cues.append("skill")

func refund(u):
	return int(u.spent*0.7)

func sell():
	if selected < 0 or paused:
		return
	if not sale:
		sale = true
		return
	mana += refund(units[selected])
	sold.emit(units[selected].id)
	units.remove_at(selected)
	dismiss()
	cues.append("place")

func total():
	return 6+wave

func start():
	if phase != "prepare" or paused:
		return
	if units.is_empty():
		message("먼저 동료를 배치하세요")
		return
	dismiss()
	phase = "play"
	sent = 0
	spawn_in = 0.0
	cues.append("start")

func spawn():
	var boss = (wave+1)%5 == 0 and sent == total()-1
	var hp = HEALTH[wave]
	var pace = 83+wave*3
	if boss:
		hp *= 4
		pace *= 0.62
	elif sent%4 == 3:
		pace *= 1.32
		hp = int(hp*0.78)
	serial += 1
	enemies.append({"x":78.0,"y":155.0,"hp":hp,"maxhp":hp,"speed":pace,"d":0.0,"seg":1,"slow":0.0,"stop":0.0,"hit":0.0,"boss":boss,"id":serial,"reserved":0})
	sent += 1
	spawn_in += 1.04-wave*0.029

func attack(u):
	if u.cool > 0 and u.clock > 0:
		return
	var stats = roster[u.kind].levels[u.lv]
	var targets = []
	var slow = stats.get("slow",0.0)
	var stop = stats.get("stop",0.0)
	var magic = slow > 0 or stop > 0
	if u.cool > 0 and not magic:
		return
	for e in enemies:
		if e.hp > e.reserved and dist(u.x,u.y,e.x,e.y) <= stats.range:
			var j = 0
			while j < targets.size() and targets[j].d > e.d:
				j += 1
			targets.insert(j,e)
	if targets.is_empty():
		return
	u.face = -1 if targets[0].x < u.x else 1
	if magic and u.clock <= 0:
		for e in targets:
			e.stop = maxf(e.stop,stop)
			e.slow = maxf(e.slow,slow)
		u.clock = 6.0
		u.cast = 0.76
		action.emit(u, &"skill")
		cues.append("skill")
	if u.cool > 0:
		return
	action.emit(u, &"attack")
	var shots = int(stats.get("shots",1))
	var radius = stats.get("radius",0)
	for i in range(mini(shots,targets.size())):
		var e = targets[i]
		e.reserved += stats.power
		cards.append({"x":u.x+u.face*26,"y":u.y-21,"aim":e,"kind":u.kind,"power":stats.power,"radius":radius})
	u.cool = stats.interval
	cues.append("throw")

func damage(e,amount):
	if e.hp <= 0:
		return
	e.hp -= amount
	e.hit = 0.14
	sparks.append({"x":e.x,"y":e.y-20,"age":0.0,"value":amount})
	if e.hp <= 0:
		kills += 1
		mana += 18+wave*2
		if e.boss:
			mana += 160
		cues.append("pop")

func fly(dt):
	for i in range(cards.size()-1,-1,-1):
		var c = cards[i]
		var e = c.aim
		if e.hp <= 0:
			cards.remove_at(i)
			continue
		var d = dist(c.x,c.y,e.x,e.y)
		if d <= 650*dt+6:
			e.reserved -= c.power
			damage(e,c.power)
			if c.radius > 0:
				for other in enemies:
					if other.id != e.id and dist(e.x,e.y,other.x,other.y) <= c.radius:
						damage(other,int(c.power*0.58))
			cards.remove_at(i)
		else:
			c.x += (e.x-c.x)*650*dt/d
			c.y += (e.y-c.y)*650*dt/d

func advance(seconds):
	if paused:
		return
	reserve += minf(seconds,0.25)*speed
	while reserve >= STEP:
		reserve -= STEP
		tick(STEP)

func tick(dt):
	time += dt
	stepped.emit(dt)
	hurt = maxf(0,hurt-dt)
	for u in units:
		u.flash = maxf(0,u.flash-dt)
	for i in range(sparks.size()-1,-1,-1):
		sparks[i].age += dt
		if sparks[i].age >= 0.43:
			sparks.remove_at(i)
	if phase != "play":
		return
	mana_part += mana_rate*dt
	mana += int(mana_part)
	mana_part -= int(mana_part)
	spawn_in -= dt
	if sent < total() and spawn_in <= 0:
		spawn()
	for e in enemies:
		e.hit = maxf(0,e.hit-dt)
		var pace = e.speed
		if e.slow > 0:
			pace *= 0.36
		if e.stop > 0:
			pace = 0
		e.slow = maxf(0,e.slow-dt)
		e.stop = maxf(0,e.stop-dt)
		e.d += pace*dt
		locate(e)
		if e.d >= length_px:
			e.hp = 0
			life = maxf(0,life-1)
			escaped += 1
			hurt = 0.4
			cues.append("hurt")
	if life <= 0:
		phase = "lost"
		cards.clear()
		return
	for u in units:
		u.cool = maxf(0,u.cool-dt)
		u.clock = maxf(0,u.clock-dt)
		u.cast = maxf(0,u.cast-dt)
		attack(u)
	fly(dt)
	for i in range(enemies.size()-1,-1,-1):
		if enemies[i].hp <= 0:
			enemies.remove_at(i)
	if enemies.is_empty() and sent == total():
		cards.clear()
		var finished = wave
		for u in units:
			u.cool = 0
			u.clock = 0
			u.cast = 0
		if wave == HEALTH.size()-1:
			phase = "won"
		else:
			var bonus = 140+wave*22
			mana += bonus
			wave += 1
			sent = 0
			phase = "prepare"
			message("방어 성공   ·   마력 +"+str(bonus))
		cues.append("win")
		cleared.emit(finished)
