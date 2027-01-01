extends RefCounted

# Coordinates in the 540 × 960 design space. The garden and combat share this route.
const PADS = [[155,283], [330,283], [210,453], [382,453], [155,616], [330,616]]
const COUNTS = [7, 10, 15]
const HEALTH = [18, 52, 51]
const SPEED = [81, 98, 108]
const SPAWN_GAP = [1.23, 1.03, 0.86]
const REACH = 177.0
const SKILL_PERIOD = 5.5
const SLOW_TIME = 2.6
const STEP = 1.0 / 60.0

var road = []
var length_px = 0.0
var enemies = []
var cards = []
var sparks = []
var cues = []
var phase = "prepare"
var paused = false
var muted = false
var slot = 0
var wave = 0
const MAX_LIFE = 3
var life = MAX_LIFE
var kills = 0
var escaped = 0
var sent = 0
var speed = 1
var power = 10
var interval = 0.52
var reach = REACH
var splash = false
var time = 0.0
var spawn_in = 0.0
var charge = 0.0
var reload = 0.0
var pulse = 0.0
var hurt = 0.0
var facing = 1
var reserve = 0.0
var placed = false
var moving = false
var can_move = true
var inspected = false
var upgrades = []

func _init():
	point(78, 199)
	point(399, 199)
	bend(399, 252, -90, 90)
	point(452, 314)
	bend(399, 314, 0, 90)
	point(141, 367)
	bend(141, 420, -90, -90)
	point(88, 483)
	bend(141, 483, 180, -90)
	point(399, 536)
	bend(399, 589, -90, 90)
	point(452, 643)
	bend(399, 643, 0, 90)
	point(81, 696)

func point(x, y):
	if road.size() > 0:
		var last = road.back()
		length_px += dist(x,y,last.x,last.y)
	road.append({"x":x, "y":y, "d":length_px})

func bend(x, y, first, sweep):
	for i in range(1,13):
		var a = (first + sweep*i/12.0)*PI/180.0
		point(x+53*cos(a), y+53*sin(a))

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

func deploy(index):
	if phase == "play" and moving and can_move and not paused and index >= 0 and index < PADS.size():
		if slot != index:
			slot = index
			can_move = false
			pulse = 0.0
			inspected = false
			cues.append("place")
		moving = false
	elif phase == "prepare" and not paused and index >= 0 and index < PADS.size():
		slot = index
		placed = true
		facing = 1
		cues.append("place")

func start():
	if phase != "prepare" or paused:
		return
	placed = true
	phase = "play"
	can_move = true
	moving = false
	sent = 0
	spawn_in = 0.0
	reload = 0.0
	charge = 0.0
	inspected = false
	cues.append("start")

func choose(index):
	if phase != "reward" or paused or index < 0 or index > 1:
		return
	if wave == 0:
		if index == 0:
			power += 7
			upgrades.append("강화 카드")
		else:
			splash = true
			upgrades.append("별빛 폭발")
	else:
		if index == 0:
			interval *= 0.72
			upgrades.append("속사")
		else:
			reach += 56
			upgrades.append("먼 시야")
	wave += 1
	phase = "prepare"
	charge = 0.0
	sent = 0
	cues.append("place")

func spawn():
	var boss = wave == 2 and sent == COUNTS[wave]-1
	var hp = HEALTH[wave]
	var pace = SPEED[wave]
	if boss:
		hp = 210
		pace = 69
	var e = {"x":78.0,"y":199.0,"hp":hp,"maxhp":hp,"speed":pace,"d":0.0,"seg":1,
			"slow":0.0,"hit":0.0,"boss":boss,"id":sent,"reserved":0}
	enemies.append(e)
	sent += 1
	spawn_in += SPAWN_GAP[wave]

func can_reach(e):
	var p = PADS[slot]
	return dist(p[0],p[1],e.x,e.y) <= reach

# Prefer enemies closest to the exit. Don't waste a shot if a lethal card is in flight.
func target():
	var best = null
	for e in enemies:
		if e.hp > e.reserved and can_reach(e):
			if best == null or e.d > best.d:
				best = e
	return best

func attack():
	if reload > 0.0 and charge > 0.0:
		return
	var aim = target()
	if aim == null:
		return
	if charge <= 0.0:
		for e in enemies:
			if can_reach(e):
				e.slow = SLOW_TIME
		charge = SKILL_PERIOD
		pulse = 0.72
		cues.append("skill")
	if reload <= 0.0:
		var p = PADS[slot]
		facing = 1
		if aim.x < p[0]:
			facing = -1
		cards.append({"x":p[0]+facing*30, "y":p[1]-16, "aim":aim})
		aim.reserved += power
		reload = interval
		cues.append("throw")

func damage(e, amount):
	if e.hp <= 0:
		return
	e.hp -= amount
	e.hit = 0.16
	sparks.append({"x":e.x, "y":e.y-18, "age":0.0, "value":amount})
	if e.hp <= 0:
		kills += 1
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
			e.reserved -= power
			damage(e,power)
			if splash:
				for other in enemies:
					if other.id != e.id and dist(e.x,e.y,other.x,other.y) < 112:
						damage(other,7)
			cards.remove_at(i)
		else:
			c.x += (e.x-c.x)*650*dt/d
			c.y += (e.y-c.y)*650*dt/d

# Keep game time independent of device frame rate and playback speed.
func advance(seconds):
	if paused or moving:
		return
	reserve += minf(seconds,0.25)*speed
	while reserve >= STEP:
		reserve -= STEP
		tick(STEP)

func tick(dt):
	time += dt
	pulse = maxf(0,pulse-dt)
	hurt = maxf(0,hurt-dt)
	for i in range(sparks.size()-1,-1,-1):
		sparks[i].age += dt
		if sparks[i].age >= 0.47:
			sparks.remove_at(i)
	if phase != "play":
		return
	reload = maxf(0,reload-dt)
	charge = maxf(0,charge-dt)
	spawn_in -= dt
	if sent < COUNTS[wave] and spawn_in <= 0:
		spawn()
	for e in enemies:
		e.hit = maxf(0,e.hit-dt)
		var pace = e.speed
		if e.slow > 0:
			pace *= 0.36
		e.slow = maxf(0,e.slow-dt)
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
	attack()
	fly(dt)
	for i in range(enemies.size()-1,-1,-1):
		if enemies[i].hp <= 0:
			enemies.remove_at(i)
	if enemies.is_empty() and sent == COUNTS[wave]:
		cards.clear()
		pulse = 0.0
		phase = "reward"
		if wave == COUNTS.size()-1:
			phase = "won"
		cues.append("win")
