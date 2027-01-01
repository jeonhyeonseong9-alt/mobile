extends RefCounted
# Read-only access to the tables in res://data.

static var tables := {}

static func table(file: String) -> Dictionary:
	if not tables.has(file):
		tables[file] = load("res://data/%s.json" % file).data
	return tables[file]

static func find(rows: Array, id) -> Dictionary:
	for row in rows:
		if row.id == id:
			return row
	return {}

static func companions() -> Array:
	return table("companions").companions

static func companion(id) -> Dictionary:
	return find(companions(), id)

static func rarities() -> Array:
	return table("eggs").rarities

static func rarity(id) -> Dictionary:
	return find(rarities(), id)

static func eggs() -> Array:
	return table("eggs").eggs

static func egg(id) -> Dictionary:
	return find(eggs(), id)

static func variants() -> Array:
	return table("eggs").variants

static func region(id) -> Dictionary:
	return find(table("regions").regions, id)

static func growth() -> Dictionary:
	return table("growth")

# Chance of each rarity from an egg. Rarities without a companion are left out.
static func odds(egg_id) -> Dictionary:
	var weights: Dictionary = egg(egg_id).weights
	var result := {}
	var total := 0.0
	for id in weights:
		if weights[id] > 0 and companions().any(func(c): return c.rarity == id):
			result[id] = weights[id]
			total += weights[id]
	for id in result:
		result[id] /= total
	return result

static func draw(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for id in weights:
		total += weights[id]
	var roll := rng.randf()*total
	var last := ""
	for id in weights:
		if weights[id] <= 0:
			continue
		last = id
		roll -= weights[id]
		if roll < 0:
			break
	return last

# Battle copy of a companion, with permanent growth applied to its power only.
static func battle_unit(id, scale := 1.0, flat := 0) -> Dictionary:
	var unit: Dictionary = companion(id).duplicate(true)
	for level in unit.levels:
		level.power = roundi(level.power*scale)+flat
		level.cost = int(level.cost)
		level.range = int(level.range)
	unit.limit = int(unit.limit)
	return unit
