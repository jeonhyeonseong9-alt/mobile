extends RefCounted
# Everything the player keeps between battles: eggs, companions, party, currency.

const Catalog = preload("res://scripts/catalog.gd")
const VERSION = 1

var path := "user://save.json"
var rng := RandomNumberGenerator.new()
var sand := 0
var crystal := 0
var eggs := {}
# One entry per hatched companion: uid, id, level, stage, variant, egg.
var box := []
var party := []
var next_uid := 1
var save_failed := false
var recovered := ""

func _init(save_path := "user://save.json"):
	path = save_path
	rng.randomize()

func reset():
	var start: Dictionary = Catalog.growth().start
	sand = int(start.sand)
	crystal = int(start.crystal)
	eggs = {}
	for id in start.eggs:
		eggs[id] = int(start.eggs[id])
	box = []
	party = []
	next_uid = 1
	for id in start.companions:
		party.append(add_companion(id).uid)

func add_companion(id: String, variant := "", egg := "") -> Dictionary:
	var entry := {"uid":next_uid,"id":id,"level":1,"stage":0,"variant":variant,"egg":egg}
	next_uid += 1
	box.append(entry)
	return entry

# Companions removed from the data stay in the save but are not shown.
func owned() -> Array:
	return box.filter(func(e): return not Catalog.companion(e.id).is_empty())

func find(uid) -> Dictionary:
	for e in box:
		if e.uid == uid:
			return e
	return {}

# --- Eggs

func egg_total() -> int:
	var n := 0
	for row in Catalog.eggs():
		n += eggs.get(row.id,0)
	return n

func grant_wave(region_id: String, wave: int) -> Dictionary:
	var region := Catalog.region(region_id)
	var gain := {"sand":int(region.sand_base+region.sand_per_wave*wave),"crystal":0,"egg":""}
	# JSON numbers are floats, so compare as floats.
	if region.egg_waves.has(float(wave+1)):
		gain.egg = Catalog.draw(region.egg_weights,rng)
		eggs[gain.egg] = eggs.get(gain.egg,0)+1
	if region.crystal_waves.has(float(wave+1)) and rng.randf() < region.crystal_chance:
		gain.crystal = 1
	sand += gain.sand
	crystal += gain.crystal
	save_game()
	return gain

func hatch(egg_id: String) -> Dictionary:
	if eggs.get(egg_id,0) <= 0:
		return {}
	var rarity := Catalog.draw(Catalog.odds(egg_id),rng)
	if rarity == "":
		return {}
	var pool := Catalog.companions().filter(func(c): return c.rarity == rarity)
	var variant := ""
	var roll := rng.randf()
	for v in Catalog.variants():
		roll -= v.chance
		if roll < 0:
			variant = v.id
			break
	eggs[egg_id] -= 1
	var entry := add_companion(pool[rng.randi_range(0,pool.size()-1)].id,variant,egg_id)
	save_game()
	return entry

# --- Party

func party_size() -> int:
	return int(Catalog.growth().party_size)

# Returns why the change was refused, or "" when it was made.
func toggle_party(uid) -> String:
	if party.has(uid):
		if party.size() == 1:
			return "동료가 한 명은 있어야 해요"
		party.erase(uid)
	else:
		for other in party:
			if find(other).id == find(uid).id:
				return "같은 동료가 이미 편성되어 있어요"
		if party.size() >= party_size():
			return "편성 자리가 가득 찼어요"
		party.append(uid)
	save_game()
	return ""

# --- Growth

func max_level(entry) -> int:
	return int(Catalog.growth().max_level[entry.stage])

func last_stage() -> int:
	return Catalog.growth().stages.size()-1

func level_cost(entry) -> int:
	var g := Catalog.growth()
	return int(g.level_cost_base+g.level_cost_step*entry.level)

func can_level(entry) -> bool:
	return entry.level < max_level(entry) and sand >= level_cost(entry)

func level_up(entry) -> bool:
	if not can_level(entry):
		return false
	sand -= level_cost(entry)
	entry.level += 1
	save_game()
	return true

func evolve_cost(entry) -> Dictionary:
	var cost: Dictionary = Catalog.growth().evolve_cost[entry.stage]
	return {"sand":int(cost.get("sand",0)),"crystal":int(cost.get("crystal",0))}

func evolve_ready(entry) -> bool:
	return entry.stage < last_stage() and entry.level >= max_level(entry)

func can_evolve(entry) -> bool:
	if not evolve_ready(entry):
		return false
	var cost := evolve_cost(entry)
	return sand >= cost.sand and crystal >= cost.crystal

func evolve(entry) -> bool:
	if not can_evolve(entry):
		return false
	var cost := evolve_cost(entry)
	sand -= cost.sand
	crystal -= cost.crystal
	entry.stage += 1
	save_game()
	return true

func power_scale(entry) -> float:
	var g := Catalog.growth()
	return 1.0+g.power_per_level*(entry.level-1)+g.power_per_stage*entry.stage

# Owned effects add up across companions. Copies of one companion count once, at the best stage.
func bonuses() -> Dictionary:
	var best := {}
	for e in owned():
		best[e.id] = maxi(best.get(e.id,0),e.stage)
	var sum := {"start_mana":0,"mana_per_second":0,"power":0}
	for id in best:
		var effect: Dictionary = Catalog.companion(id).owned
		sum[effect.stat] += int(effect.per_stage)*best[id]
	return sum

func battle_party() -> Array:
	var flat: int = bonuses().power
	var result := []
	for uid in party:
		var e := find(uid)
		result.append(Catalog.battle_unit(e.id,power_scale(e),flat))
	return result

# --- Save file

func save_game() -> bool:
	var text := JSON.stringify({"version":VERSION,"sand":sand,"crystal":crystal,"eggs":eggs,
		"box":box,"party":party,"next_uid":next_uid},"\t")
	save_failed = true
	# Write beside the save first, so a crash never leaves a half-written file in its place.
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file == null:
		return false
	var stored := file.store_string(text)
	file.close()
	if not stored:
		return false
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path,path+".bak")
	save_failed = DirAccess.rename_absolute(path+".tmp",path) != OK
	return not save_failed

func load_game():
	recovered = ""
	if apply(read(path)):
		return
	var damaged := FileAccess.file_exists(path)
	if damaged:
		# Keep the unreadable file for inspection instead of overwriting it.
		DirAccess.rename_absolute(path,path+".broken")
	if apply(read(path+".bak")):
		recovered = "백업에서 기록을 복구했어요"
	else:
		reset()
		if damaged:
			recovered = "기록을 읽지 못해 새로 시작해요"
	save_game()

func read(file_path: String):
	if not FileAccess.file_exists(file_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
		return null
	return json.data

static func number(value, fallback := 0) -> int:
	return int(value) if value is float or value is int else fallback

func apply(data) -> bool:
	if not data is Dictionary or number(data.get("version")) < 1 or number(data.get("version")) > VERSION:
		return false
	if not data.get("box") is Array or not data.get("eggs") is Dictionary or not data.get("party") is Array:
		return false
	sand = maxi(0,number(data.get("sand")))
	crystal = maxi(0,number(data.get("crystal")))
	eggs = {}
	for id in data.eggs:
		eggs[id] = maxi(0,number(data.eggs[id]))
	box = []
	next_uid = maxi(1,number(data.get("next_uid"),1))
	for row in data.box:
		if not row is Dictionary or not row.get("id") is String:
			continue
		var uid := number(row.get("uid"))
		if uid < 1 or not find(uid).is_empty():
			continue
		var stage := clampi(number(row.get("stage")),0,last_stage())
		var entry := {"uid":uid,"id":row.id,"stage":stage,"level":1,
			"variant":str(row.get("variant","")),"egg":str(row.get("egg",""))}
		entry.level = clampi(number(row.get("level"),1),1,max_level(entry))
		box.append(entry)
		next_uid = maxi(next_uid,uid+1)
	if owned().is_empty():
		return false
	party = []
	var used := []
	for value in data.party:
		var e := find(number(value))
		if e.is_empty() or Catalog.companion(e.id).is_empty() or used.has(e.id) or party.size() >= party_size():
			continue
		used.append(e.id)
		party.append(e.uid)
	if party.is_empty():
		party.append(owned()[0].uid)
	return true
