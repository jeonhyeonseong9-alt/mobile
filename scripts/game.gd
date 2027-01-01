extends "res://scripts/paint.gd"

const Battle = preload("res://scripts/battle.gd")
@export_group("전투 테스트")
## 새 전투에서 사용할 마력. 앨리스 소환에 최소 300이 필요합니다.
@export_range(300, 9999, 10) var starting_mana: int = 520
## 시작할 교시. 처음부터 플레이하려면 1로 설정하세요.
@export_range(1, 15, 1) var starting_wave: int = 1
## 시작 시 전투 배속
@export_range(1, 2, 1) var starting_speed: int = 1

var g = Battle.new()
var sound = preload("res://scripts/sound.gd").new()

func _ready():
	super()
	add_child(sound)
	apply_settings()

func apply_settings():
	g.mana = starting_mana
	g.wave = starting_wave - 1
	g.speed = starting_speed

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
			tap(414,796)

func restart():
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
		var a = g.time*3.6+u.id*1.42
		var elapsed = g.BOOK[u.kind][u.lv][3]-u.cool
		var kick = maxf(0,1-elapsed/0.32)*cos(elapsed*6)
		var casting = sin(u.cast*PI/0.76)
		oval(x+2,y+18,25,7,"#263a4580")
		oval(x,y+16,19,5,"#ffe897b0")
		if u.cast > 0:
			var radius = (1-u.cast/0.8)*g.BOOK[u.kind][u.lv][2]
			disc(x,y,radius,"#73cfff32")
			ring(x,y,radius,ICE,2.8)
			for j in range(12):
				var theta = j*PI/6
				stroke(x+radius*cos(theta),y+radius*sin(theta),x+radius*0.86*cos(theta),y+radius*0.86*sin(theta),WHITE,2.4)
		if u.kind == 0:
			alice_pose(x,y,u.face,a,kick,casting)
		else:
			lumi(x,y-2+sin(a)*2,0.84+kick*0.11,u.face,a)
		if u.flash > 0:
			for j in range(5):
				diamond(x+cos(j*1.23)*32,y-50+u.flash*100+sin(j*1.2)*10,6,GOLD)
		panel(x+9,y+13,19,16,6,INK,GOLD,1)
		txt(str(u.lv),x+18,y+20,11)
		if u.clock > 0:
			panel(x-23,y+24,30,3,1,INK)
			panel(x-23,y+24,maxf(1,(1-u.clock/6)*30),3,1,ICE)
	for c in g.cards:
		disc(c.x,c.y,13,"#ffe79970")
		if c.kind == 0:
			panel(c.x-7,c.y-10,14,20,3,WHITE,"#955531",1.5)
			diamond(c.x,c.y,5,"#de3c56")
		else:
			disc(c.x,c.y,8,"#347fbc")
			disc(c.x,c.y,6,ICE)
			disc(c.x-2,c.y-2,2,WHITE)
	for s in g.sparks:
		var cy = s.y-14-s.age*56
		txt(str(s.value),s.x+1,cy+1.5,16,INK)
		txt(str(s.value),s.x,cy,16,WHITE)
	if g.hurt > 0:
		ring(81,663,65-75*g.hurt,"#ff5467",5)
	hud()
	if g.paused or g.phase == "won" or g.phase == "lost":
		overlay()

func alice_pose(x,y,face,a,kick,casting):
	# Parent indices are returned by joint(). The wrist inherits the sleeve motion,
	# then the watch swings separately from the grip. Feet stay rooted.
	rig_begin(x,y,0.123,face)
	var spine = joint(0,258,337,0.028*sin(a)-0.066*kick)
	var head = joint(spine,267,247,0.039*sin(a-0.6)-0.08*casting)
	var hair = joint(head,150,249,0.15*sin(a-1.2)+kick*0.16)
	var skirt = joint(spine,260,314,0.043*sin(a-0.5))
	var sleeve = joint(spine,208,289,0.072*sin(a)-0.08*kick+0.38*casting)
	var watch = joint(sleeve,120,310,0.25*sin(a-0.85)-0.39*casting)
	var hand = joint(spine,314,285,0.075*sin(a)+0.32*kick-0.22*casting)
	var fan = joint(hand,427,225,0.12*sin(a-1)-0.34*kick)
	part(0,"feet",[151,405,205,397,310,393,363,500,353,512,117,512,151,442])
	part(hair,"tail",[6,211,117,220,147,239,149,265,102,280,74,324,5,313])
	part(skirt,"skirt",[248,292,284,300,373,398,334,444,286,433,270,426,174,414,155,404,141,358,183,343])
	part(head,"head",[78,0,352,0,358,204,350,241,330,255,301,246,244,242,221,261,137,261,100,231])
	part(sleeve,"sleeve",[91,276,175,266,232,289,214,313,170,347,141,344,137,314,106,315,91,312])
	part(watch,"watch",[8,322,96,306,99,313,123,317,131,306,143,324,144,348,160,384,150,443,122,477,12,476])
	part(hand,"hand",[294,275,377,240,399,239,417,229,455,230,461,266,405,274,379,350,301,306])
	part(fan,"cards",[360,140,498,139,506,239,451,234,425,219,402,230,377,228,360,201])
	part(spine,"body",[175,274,236,242,303,242,338,256,301,296,282,331,237,322,223,309])


func lumi(x,y,s,face,a):
	var r = s*22
	for side in [-1,1]:
		oval(x+side*r,y-6+sin(a*3)*5,10,6,"#e8fff5")
		oval(x+side*r,y+3,7,4,"#a4ffed")
	disc(x,y,r+2,INK)
	disc(x,y,r,"#329fb9")
	oval(x,y-4,r-1,r-5,"#70eee2")
	oval(x-8,y-12,6,3,WHITE)
	for side in [-1,1]:
		oval(x+face*3+side*7,y,2.4,4,INK)
	oval(x-6,y-r-3,9,5,"#459451")
	oval(x+6,y-r-6,7,7,"#a8de6b")
	diamond(x,y+14,6,GOLD)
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
	panel(0,0,540,100,0,"#192344")
	panel(0,94,540,5,0,"#af783e")
	panel(0,94,540,2,0,GOLD)
	# Embroidered academy shield.
	poly([16,14,77,14,77,66,47,86,16,66],GOLD)
	poly([19,17,74,17,74,64,47,82,19,64],"#405797")
	star(47,44,21,GOLD)
	diamond(47,68,5,WHITE)
	txt("정원 실습",147,33,21)
	stroke(91,49,211,49,"#a0865e",1)
	diamond(214,49,4,GOLD)
	txt(str(g.wave+1)+"교시  /  15",152,65,16,GOLD)
	heart(254,33,11,"#ff7e91")
	txt(str(int(g.life))+" / 5",305,32,18)
	diamond(254,65,13,ICE)
	txt(str(g.mana),310,64,21,ICE)
	panel(385,20,66,55,16,"#354475","#627ab4",2)
	txt(str(g.speed)+"×",418,47,21)
	panel(463,20,57,55,16,"#354475","#627ab4",2)
	for i in [481,495]:
		panel(i,37,7,22,2,WHITE)
	# Ribbon above the spellbook
	panel(0,765,540,195,0,INK)
	panel(0,764,540,3,0,GOLD)
	var hint = "동료를 골라 소환하세요"
	if g.pick >= 0:
		hint = "빈 잔디 칸에 "+g.NAMES[g.pick]+" 소환"
	elif g.selected >= 0:
		hint = "‹  명단으로   ·   개별 강화"
	elif g.phase == "play":
		hint = "누적 처치  "+str(g.kills)+"   ·   동료를 눌러 강화"
	if g.sale:
		hint = "판매하면 강화 단계도 사라져요"
	if g.time < g.until:
		hint = g.notice
	txt(hint,164,793,17)
	if g.phase == "prepare":
		var caption = "전투 시작"
		if (g.wave+1)%5 == 0:
			caption = "보스전 시작"
		button(335,773,190,40,caption,true)
	else:
		txt("남은 적   "+str(g.total()-g.sent+g.enemies.size()),429,791,17,GOLD)
		panel(349,808,160,4,2,"#36487d")
		panel(349,808,maxf(1,160*(g.sent-g.enemies.size())/g.total()),4,2,ICE)
	panel(7,822,526,132,13,"#ac7341",GOLD,2)
	for i in range(2):
		var xx = 13+258*i
		panel(xx,825,256,122,9,"#ffedc7","#d8b67c",2)
		stroke(xx+12,936,xx+244,936,"#ddc190",1)
		if g.selected < 0:
			if i == g.pick:
				panel(xx+3,828,250,115,9,"#fff7de","#38999f",3)
			disc(xx+52,884,39,"#485984")
			ring(xx+52,884,40,"#c29043",2)
			if i == 0:
				picture(xx+52,884,80)
			else:
				lumi(xx+52,885,1,1,0)
			txt(g.NAMES[i]+"  "+str(g.count(i))+"/"+str(g.LIMITS[i]),xx+167,855,19,INK)
			var tag = "카드 마법"
			if i == 1:
				tag = "물의 정령"
			txt(tag,xx+167,882,15,"#7d5747")
			diamond(xx+138,911,10,"#168ca5")
			txt(str(g.BOOK[i][0][0]),xx+177,911,19,INK)
	for py in [839,869,900,930]:
		panel(262,py-4,16,8,4,"#886036")
		panel(262,py-4,16,5,2,GOLD)
	if g.selected >= 0:
		var u = g.units[g.selected]
		var stats = g.BOOK[u.kind][u.lv]
		txt(g.NAMES[u.kind]+"   "+str(u.lv)+"강   ·   "+stats[4],141,851,16,INK)
		var numbers = "공격 "+str(stats[1])+"    사거리 "+str(stats[2])+"    %.2f초" % stats[3]
		var next = "최대 강화"
		var cost = "MAX"
		var can = false
		if u.lv+1 < g.BOOK[u.kind].size():
			var after = g.BOOK[u.kind][u.lv+1]
			next = "다음   "+after[4]
			numbers = "공격 "+str(stats[1])+"→"+str(after[1])+"   거리 "+str(stats[2])+"→"+str(after[2])
			cost = str(after[0])
			can = after[0] <= g.mana
		txt(numbers,141,884,15,"#674436")
		txt(next,141,915,16,"#216874")
		panel(279,838,84,95,10,"#874356")
		var sell_label = "판매"
		if g.sale:
			sell_label = "확인"
		txt(sell_label,321,866,17)
		txt("+"+str(g.refund(u)),321,904,16,GOLD)
		var tone = "#566285"
		if can:
			tone = "#176e78"
		panel(371,838,148,95,10,tone)
		if g.sale:
			txt("취소",445,886,19)
		else:
			txt("주문 강화",445,865,18)
			diamond(397,904,8,ICE)
			txt(cost,445,904,21,ICE)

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
	else:
		var title = "정원 방어 실패"
		if g.phase == "won":
			title = "정원을 지켰어요!"
		txt(title,270,333,29,GOLD)
		picture(270,423,117)
		var result_line = "처치 %d    ·    통과 %d    ·    남은 체력 %d" % [g.kills,g.escaped,g.life]
		txt(result_line,270,501,18)
		button(117,534,306,65,"다시 도전",true)
