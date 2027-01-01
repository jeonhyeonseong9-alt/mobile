extends Control
# Temporary school screens: home, eggs, companion box, party and growth.

const Catalog = preload("res://scripts/catalog.gd")
const Icon = preload("res://scripts/companion_icon.gd")
const NAVY = Color("#192344")
const INK = Color("#1e264b")
const GOLD = Color("#ffda82")
const CREAM = Color("#ffedc7")
const BROWN = Color("#7d5747")
const WHITE = Color("#fff8e4")
const TABS = [["home","출발"],["eggs","부화"],["box","보관함"],["party","편성"]]
const STATS = {"start_mana":"시작 마력 +%d","mana_per_second":"전투 중 초당 마력 +%d","power":"모든 동료 공격 +%d"}

var game
var profile
var view := "home"
var focus := -1
var hatched := -1
var header := Label.new()
var scroll := ScrollContainer.new()
var list := VBoxContainer.new()
var notice := Label.new()
var tabs := {}

func setup(owner_game):
	game = owner_game
	profile = game.profile
	size = Vector2(1080,1920)
	theme = make_theme()
	var back := ColorRect.new()
	back.color = NAVY
	back.size = size
	add_child(back)
	header.position = Vector2(40,30)
	header.size = Vector2(1000,110)
	header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color",GOLD)
	add_child(header)
	scroll.position = Vector2(40,160)
	scroll.size = Vector2(1000,1470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",24)
	scroll.add_child(list)
	notice.position = Vector2(40,1640)
	notice.size = Vector2(1000,70)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_color",GOLD)
	add_child(notice)
	var row := HBoxContainer.new()
	row.position = Vector2(40,1730)
	row.size = Vector2(1000,150)
	row.add_theme_constant_override("separation",16)
	add_child(row)
	for tab in TABS:
		var b := button(tab[1],open.bind(tab[0]))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.toggle_mode = true
		tabs[tab[0]] = b
		row.add_child(b)
	open("home")
	if profile.recovered != "":
		say(profile.recovered)

func make_theme() -> Theme:
	var t := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Noto Sans KR","Apple SD Gothic Neo","sans-serif"])
	font.font_weight = 700
	t.default_font = font
	t.default_font_size = 38
	t.set_color("font_color","Label",INK)
	for look in [["normal","#52659d","#758aca"],["hover","#5d71ad","#8ca0dc"],["pressed","#ffdb83","#fff0ba"],["hover_pressed","#ffdb83","#fff0ba"],["disabled","#8e8c93","#a7a4a8"]]:
		t.set_stylebox(look[0],"Button",box_style(look[1],look[2],20))
	t.set_stylebox("focus","Button",StyleBoxEmpty.new())
	for state in ["font_color","font_hover_color"]:
		t.set_color(state,"Button",WHITE)
	for state in ["font_pressed_color","font_hover_pressed_color"]:
		t.set_color(state,"Button",Color("#462f3a"))
	t.set_color("font_disabled_color","Button",Color("#dedbd6"))
	t.set_stylebox("panel","PanelContainer",box_style(CREAM,"#d8b67c",26))
	return t

func box_style(fill, edge, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(fill)
	s.border_color = Color(edge)
	s.set_border_width_all(4)
	s.set_corner_radius_all(24)
	s.set_content_margin_all(margin)
	return s

# --- Building blocks. PASS lets a drag that starts on a card scroll the list.

func button(title: String, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(190,110)
	b.disabled = not enabled
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	b.mouse_filter = MOUSE_FILTER_PASS
	b.pressed.connect(action)
	return b

func label(title: String, font_size := 38, color := INK) -> Label:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	return l

func card() -> HBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation",24)
	p.add_child(row)
	list.add_child(p)
	return row

func lines(row: Container, texts: Array):
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_PASS
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in texts:
		if t[0] != "":
			v.add_child(label(t[0],t[1],t[2]))
	row.add_child(v)

func portrait(row: Container, entry, side: float):
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(side,side)
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	holder.size_flags_vertical = SIZE_SHRINK_CENTER
	var icon := Icon.new()
	icon.unit = Catalog.companion(entry.id)
	icon.stage = entry.stage
	icon.side = side
	icon.position = Vector2(side,side)*0.5
	holder.add_child(icon)
	row.add_child(holder)

func title_of(entry) -> String:
	var text: String = Catalog.companion(entry.id).name
	if entry.variant != "":
		text += "  ["+variant_of(entry).name+"]"
	return text

func variant_of(entry) -> Dictionary:
	var v := Catalog.find(Catalog.variants(),entry.variant)
	return v if not v.is_empty() else {"name":entry.variant,"text":""}

func summary(entry) -> Array:
	var c := Catalog.companion(entry.id)
	var r := Catalog.rarity(c.rarity)
	return [[title_of(entry),42,INK],
		[r.name+"  ·  "+c.tag,32,Color(r.color).darkened(0.25)],
		["%s 진화  ·  Lv.%d / %d" % [Catalog.growth().stages[entry.stage],entry.level,profile.max_level(entry)] if entry.stage > 0 else "기본  ·  Lv.%d / %d" % [entry.level,profile.max_level(entry)],32,BROWN]]

func say(text: String):
	notice.text = text

func cue(id: String):
	if not game.g.muted:
		game.sound.play_cue(id)

# --- Navigation

func open(id: String):
	view = id
	hatched = -1
	say("")
	refresh()
	scroll.scroll_vertical = 0
	show()

func refresh():
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	header.text = "마법학교\n시간의 모래 %d   ·   변이의 결정 %d" % [profile.sand,profile.crystal]
	for id in tabs:
		tabs[id].set_pressed_no_signal(id == view or (view == "detail" and id == "box"))
	tabs.eggs.text = "부화 %d" % profile.egg_total() if profile.egg_total() > 0 else "부화"
	call("show_"+view)
	if profile.save_failed:
		say("저장하지 못했어요. 저장 공간을 확인하세요")

func show_home():
	var region := Catalog.region(game.region)
	var row := card()
	lines(row,[[region.name,48,INK],["정원을 지키고 시간의 모래와 알을 모으세요",32,BROWN],
		["알을 주는 교시   "+", ".join(region.egg_waves.map(func(n): return str(int(n)))),32,BROWN]])
	row.add_child(button("출발",game.enter_battle))
	list.add_child(label("편성한 동료",38,GOLD))
	for uid in profile.party:
		var entry: Dictionary = profile.find(uid)
		var line := card()
		portrait(line,entry,130)
		lines(line,summary(entry))
	var bonus: Dictionary = profile.bonuses()
	var active := []
	for stat in STATS:
		if bonus[stat] > 0:
			active.append(STATS[stat] % bonus[stat])
	list.add_child(label("보유 효과   "+("  ·  ".join(active) if active else "동료를 진화시키면 생겨요"),32,WHITE))

func show_eggs():
	if hatched >= 0:
		var entry: Dictionary = profile.find(hatched)
		list.add_child(label("새 동료가 태어났어요",42,GOLD))
		var row := card()
		portrait(row,entry,220)
		var text := summary(entry)
		if entry.variant != "":
			text.append([variant_of(entry).text,30,BROWN])
		lines(row,text)
		row.add_child(button("보기",open_detail.bind(hatched)))
	for egg in Catalog.eggs():
		var count: int = profile.eggs.get(egg.id,0)
		var odds := Catalog.odds(egg.id)
		var chances := []
		for id in odds:
			chances.append("%s %s%%" % [Catalog.rarity(id).name,String.num(odds[id]*100,1)])
		var row := card()
		lines(row,[["%s   ×%d" % [egg.name,count],42,INK],["  ·  ".join(chances),30,BROWN]])
		row.add_child(button("부화",hatch.bind(egg.id),count > 0))

func hatch(id: String):
	var entry: Dictionary = profile.hatch(id)
	if entry.is_empty():
		return
	hatched = entry.uid
	cue("win")
	refresh()
	scroll.scroll_vertical = 0

func sorted_box() -> Array:
	var rows: Array = profile.owned()
	var order := Catalog.rarities().map(func(r): return r.id)
	var rank := func(e): return order.find(Catalog.companion(e.id).rarity)*10000+e.stage*100+e.level
	rows.sort_custom(func(a,b): return rank.call(a) > rank.call(b) if rank.call(a) != rank.call(b) else a.uid < b.uid)
	return rows

func show_box():
	var rows := sorted_box()
	list.add_child(label("보관 중인 동료 %d" % rows.size(),38,GOLD))
	for entry in rows:
		var row := card()
		portrait(row,entry,150)
		var text := summary(entry)
		if profile.party.has(entry.uid):
			text.append(["편성 중",30,Color("#176e78")])
		lines(row,text)
		row.add_child(button("성장",open_detail.bind(entry.uid)))

func show_party():
	list.add_child(label("편성 %d / %d   ·   같은 동료는 한 자리만" % [profile.party.size(),profile.party_size()],38,GOLD))
	var rows := sorted_box()
	rows = rows.filter(func(e): return profile.party.has(e.uid))+rows.filter(func(e): return not profile.party.has(e.uid))
	for entry in rows:
		var row := card()
		portrait(row,entry,150)
		lines(row,summary(entry))
		row.add_child(button("빼기" if profile.party.has(entry.uid) else "편성",toggle.bind(entry.uid)))

func toggle(uid: int):
	var problem: String = profile.toggle_party(uid)
	say(problem)
	if problem == "":
		cue("place")
	refresh()

func open_detail(uid: int):
	focus = uid
	open("detail")

func show_detail():
	var entry: Dictionary = profile.find(focus)
	var c := Catalog.companion(entry.id)
	list.add_child(button("‹  보관함으로",open.bind("box")))
	var row := card()
	portrait(row,entry,260)
	var text := summary(entry)
	if entry.variant != "":
		text.append([variant_of(entry).text,30,BROWN])
	if entry.egg != "" and not Catalog.egg(entry.egg).is_empty():
		text.append([Catalog.egg(entry.egg).name+"에서 부화",30,BROWN])
	lines(row,text)
	var unit := Catalog.battle_unit(entry.id,profile.power_scale(entry))
	var first: Dictionary = unit.levels[0]
	lines(card(),[["소환 직후 능력",38,INK],
		["공격 %d  ·  사거리 %d  ·  공격 간격 %.2f초" % [first.power,first.range,first.interval],32,BROWN],
		["성장 배율 ×%.2f  ·  배치 한도 %d" % [profile.power_scale(entry),unit.limit],32,BROWN]])
	var effect: Dictionary = c.owned
	var now: int = int(effect.per_stage)*entry.stage
	lines(card(),[["보유 효과",38,INK],
		["현재   "+(STATS[effect.stat] % now if now > 0 else "없음"),32,BROWN],
		["진화할 때마다   "+STATS[effect.stat] % int(effect.per_stage),32,BROWN]])
	var grow := card()
	if profile.evolve_ready(entry):
		var cost: Dictionary = profile.evolve_cost(entry)
		var price := "시간의 모래 %d" % cost.sand
		if cost.crystal > 0:
			price += "  ·  변이의 결정 %d" % cost.crystal
		lines(grow,[[Catalog.growth().stages[entry.stage+1]+" 진화",38,INK],[price,32,BROWN]])
		grow.add_child(button("진화",grow_up.bind(true),profile.can_evolve(entry)))
	elif entry.level < profile.max_level(entry):
		lines(grow,[["레벨 올리기   Lv.%d → %d" % [entry.level,entry.level+1],38,INK],["시간의 모래 %d" % profile.level_cost(entry),32,BROWN]])
		grow.add_child(button("성장",grow_up.bind(false),profile.can_level(entry)))
	else:
		lines(grow,[["최대로 성장했어요",38,INK]])

func grow_up(evolving: bool):
	var entry: Dictionary = profile.find(focus)
	if profile.evolve(entry) if evolving else profile.level_up(entry):
		cue("win" if evolving else "skill")
		say("%s 진화 완료" % Catalog.growth().stages[entry.stage] if evolving else "")
	refresh()
