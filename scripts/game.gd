extends "res://scripts/paint.gd"

const Battle = preload("res://scripts/battle.gd")
var g = Battle.new()
var sound = preload("res://scripts/sound.gd").new()

func _ready():
	super()
	add_child(sound)

func _process(delta):
	g.advance(delta)
	if not g.muted:
		for cue in g.cues:
			sound.play_cue(cue)
	g.cues.clear()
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
			tap(420,884)

func restart():
	var quiet = g.muted
	g = Battle.new()
	g.muted = quiet

func tap(x,y):
	if x < 0 or x >= 540 or y < 0 or y >= 960:
		return
	if g.paused:
		if y >= 454 and y <= 519 and x >= 118 and x <= 422:
			g.paused = false
		elif y >= 537 and y <= 600 and x >= 118 and x <= 422:
			restart()
		elif y >= 380 and y <= 442 and x >= 118 and x <= 422:
			g.muted = not g.muted
		elif x > 460 and y < 96:
			g.paused = false
		return
	if g.phase == "reward":
		if y >= 393 and y <= 578:
			if x >= 63 and x <= 261:
				g.choose(0)
			elif x >= 279 and x <= 477:
				g.choose(1)
		return
	if g.phase == "won" or g.phase == "lost":
		if y >= 534 and y <= 607 and x >= 117 and x <= 423:
			restart()
		return
	if y < 96:
		if x >= 460:
			g.paused = true
		elif x >= 380:
			g.speed = 3-g.speed
		return
	if y > 818 and y < 943:
		if x > 302 and x < 523:
			if g.phase == "prepare":
				g.start()
			elif g.can_move:
				g.moving = not g.moving
			else:
				g.inspected = not g.inspected
		elif x <= 302:
			g.inspected = not g.inspected
		return
	for i in range(g.PADS.size()):
		var p = g.PADS[i]
		if g.dist(x,y,p[0],p[1]) < 54:
			if g.phase == "prepare" or g.moving:
				g.deploy(i)
			elif g.slot == i:
				g.inspected = not g.inspected
			return

func _draw():
	paint_game()

func paint_game():
	var p = g.PADS[g.slot]
	var x = p[0]
	var y = p[1]
	if g.phase == "prepare" or g.inspected or g.moving:
		disc(x,y,g.reach,"#5bd5ff2d")
		ring(x,y,g.reach,"#f8fffbaa",2.2)
		ring(x,y,g.reach-3,"#4bafc8ad",1.4)
	if g.phase == "prepare" or g.moving:
		for i in range(g.PADS.size()):
			if i != g.slot:
				var pad = g.PADS[i]
				platform(pad[0],pad[1])
	if g.pulse > 0:
		var radius = (1-g.pulse/0.75)*g.reach
		disc(x,y,radius,"#97f9ff33")
		ring(x,y,radius,ICE,3)
		ring(x,y,radius*0.93,"#f6fffe",1.5)
		for i in range(12):
			var a = i*PI/6
			stroke(x+cos(a)*radius*0.83,y+sin(a)*radius*0.83,x+cos(a)*radius*0.92,y+sin(a)*radius*0.92,WHITE,3)
	for e in g.enemies:
		slime(e)
	oval(x,y+30,40,11,"#32497660")
	oval(x,y+28,35,8,"#f7fff584")
	var kick = maxf(0,g.reload-g.interval+0.15)*35
	picture(x-kick*g.facing,y-11+sin(g.time*4)*2-kick*0.5,107,g.facing < 0)
	if g.pulse > 0:
		clock_icon(x,y-60,17)
	for c in g.cards:
		disc(c.x,c.y,16,"#ffe79970")
		panel(c.x-8,c.y-11,16,22,3,WHITE,"#955531",1.5)
		diamond(c.x,c.y,6,"#de3c56")
	for s in g.sparks:
		var cy = s.y-19-s.age*58
		if s.age < 0.2:
			for i in range(5):
				var a = 1.25664*i
				diamond(s.x+cos(a)*(11+s.age*108),s.y+15+sin(a)*(11+s.age*108),5-s.age*16,WHITE)
		txt(str(s.value),s.x+1,cy+1.6,18,INK)
		txt(str(s.value),s.x,cy,18,WHITE)
	if g.hurt > 0:
		ring(81,678,65-75*g.hurt,"#ff5467",5)
	hud()
	if g.paused or g.phase == "reward" or g.phase == "won" or g.phase == "lost":
		overlay()

func platform(x,y):
	oval(x,y+9,34,22,"#38542655")
	oval(x,y+5,32,22,"#a48552")
	oval(x,y+1,32,22,"#fff2c7")
	oval(x,y+1,27,18,"#d3ad68")
	oval(x,y+1,25,16,"#faf2cb")
	var dy = 2*sin(g.time*3.6)
	disc(x,y-6+dy,15,"#396473")
	disc(x,y-8+dy,15,"#318982")
	panel(x-9,y-10+dy,18,4,2,WHITE)
	panel(x-2,y-17+dy,4,18,2,WHITE)

func slime(e):
	var x = e.x
	var y = e.y-3
	var r = 20.0
	var fill = "#57cce7"
	var shade = "#388ada"
	var outline = "#284e85"
	if g.wave == 1:
		fill = "#b597fe"
		shade = "#895cd5"
		outline = "#412987"
	if g.wave == 2:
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

func button(x,y,w,h,title,primary):
	var base = "#354679"
	var light = "#52659d"
	var edge = "#758aca"
	var font_col = WHITE
	if primary:
		base = "#b06c34"
		light = "#ffdb83"
		edge = "#fff0ba"
		font_col = "#462f3a"
	panel(x,y+5,w,h,16,base)
	panel(x,y,w,h,16,light,edge,2)
	txt(title,x+w*0.5,y+h*0.5-1,21,font_col)

func hud():
	panel(0,0,540,96,0,INK)
	panel(0,93,540,3,0,GOLD)
	txt("마법학교 정원",100,30,23)
	txt("WAVE  "+str(g.wave+1)+" / 3",81,65,17,GOLD)
	for i in range(3):
		var tone = "#4b5988"
		if i <= g.wave:
			tone = GOLD
		diamond(150+i*16,65,6,tone)
	panel(239,24,126,48,24,"#131c3e")
	heart(264,48,13,"#ff7085")
	txt(str(int(g.life))+" / "+str(g.MAX_LIFE),316,47,20)
	panel(381,20,71,56,15,"#354475","#5b70a9",1.5)
	txt(str(g.speed)+"×",416,47,23)
	panel(463,20,57,56,15,"#354475","#5b70a9",1.5)
	for i in [481,495]:
		panel(i,37,7,22,2,WHITE)
	panel(0,771,540,189,0,INK)
	panel(0,768,540,3,0,GOLD)
	panel(0,771,540,46,0,"#323f72")
	var hint = "＋ 발판을 눌러 앨리스의 위치를 바꿔 보세요"
	if g.placed:
		hint = "배치 완료   ·   원 안의 적을 자동 공격해요"
	if g.phase == "play":
		hint = "남은 적  %d    ·    누적 처치  %d" % [g.COUNTS[g.wave]-g.sent+g.enemies.size(),g.kills]
	if g.upgrades.size() > 0 and g.phase == "prepare":
		hint = "적용 중    "+ "  +  ".join(g.upgrades)
	if g.inspected:
		hint = "공격력 %d    ·    사거리 %d    ·    공격 간격 %.2f초" % [g.power,g.reach,g.interval]
	if g.moving:
		hint = "이동할 발판을 선택하세요   ·   전투 일시정지"
	txt(hint,270,793,17,WHITE)
	disc(65,881,47,"#465c98")
	ring(65,881,47,GOLD,2)
	picture(65,880,91)
	txt("앨리스",161,851,21)
	var skill = "회중시계  ·  준비"
	if g.charge > 0:
		skill = "회중시계  ·  %.1f초" % g.charge
	if g.pulse > 0:
		skill = "시간 감속 발동!"
	txt(skill,207,884,16,ICE)
	panel(127,905,158,9,4,"#111b37")
	panel(127,905,maxf(1,158*(1-g.charge/g.SKILL_PERIOD)),9,4,ICE)
	if g.phase == "play":
		var move_text = "재배치  ·  1회"
		if g.moving:
			move_text = "이동 취소"
		elif not g.can_move:
			move_text = "사거리 확인"
			if g.inspected:
				move_text = "사거리 숨기기"
		button(309,842,208,74,move_text,g.moving)
	else:
		button(309,842,208,74,"웨이브 시작  ▶",true)

func overlay():
	panel(0,0,540,960,0,"#101632ac")
	panel(39,274,462,370,25,"#131b3a")
	panel(39,267,462,370,25,INK,GOLD,3)
	star(270,269,29,GOLD)
	if g.paused:
		txt("일시정지",270,333,30)
		var mute_text = "효과음 켜짐"
		if g.muted:
			mute_text = "효과음 꺼짐"
		button(118,380,304,56,mute_text,false)
		button(118,454,304,62,"계속하기",true)
		button(118,537,304,59,"처음부터",false)
	elif g.phase == "reward":
		txt("웨이브 "+str(g.wave+1)+" 돌파!",270,322,27,GOLD)
		txt("이번 전투에서 사용할 강화를 골라 주세요",270,361,17)
		var names = ["강화 카드","별빛 폭발"]
		var desc = ["공격력  +7","주변 적에 피해 7"]
		if g.wave == 1:
			names = ["속사","먼 시야"]
			desc = ["공격 간격  28% 감소","사거리  +56"]
		for i in range(2):
			var x = 162+i*216
			panel(x-99,393,198,185,17,"#354779","#819bd7",2)
			if i == 0:
				diamond(x,437,25,"#ff8686")
				diamond(x,437,13,WHITE)
			else:
				star(x,437,27,ICE)
			txt(names[i],x,489,23,GOLD)
			txt(desc[i],x,534,17)
		txt("다음 웨이브 전에 재배치할 수 있어요",270,607,15,SUB)
	else:
		var title = "정원 방어 실패"
		if g.phase == "won":
			title = "정원을 지켰어요!"
		txt(title,270,333,29,GOLD)
		picture(270,423,117)
		var result_line = "처치 %d    ·    통과 %d    ·    남은 체력 %d" % [g.kills,g.escaped,g.life]
		txt(result_line,270,501,18)
		button(117,534,306,65,"다시 도전",true)
