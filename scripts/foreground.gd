extends "res://scripts/paint.gd"

var g
# Reward line on the result panel.
var reward = ""

func _draw():
	for u in g.units:
		var x = u.x
		var y = u.y-4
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
		var unit = g.roster[c.kind]
		if unit.shot == "card":
			panel(c.x-7,c.y-10,14,20,3,WHITE,"#955531",1.5)
			diamond(c.x,c.y,5,unit.color)
		else:
			disc(c.x,c.y,8,unit.color)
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
		hint = "빈 잔디 칸에 "+g.roster[g.pick].name+" 소환"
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
		summon_cards()
	# The middle binding would cross the second of three cards.
	if g.selected < 0 and g.roster.size() == 3:
		return
	for py in [839,869,900,930]:
		panel(262,py-4,16,8,4,"#886036")
		panel(262,py-4,16,5,2,GOLD)
	if g.selected >= 0:
		var u = g.units[g.selected]
		var stats = g.roster[u.kind].levels[u.lv]
		txt(g.roster[u.kind].name+"   "+str(u.lv)+"강   ·   "+stats.label,141,851,16,INK)
		var numbers = "공격 "+str(stats.power)+"    사거리 "+str(stats.range)+"    %.2f초" % stats.interval
		var next = "최대 강화"
		var cost = "MAX"
		var can = false
		if u.lv+1 < g.roster[u.kind].levels.size():
			var after = g.roster[u.kind].levels[u.lv+1]
			next = "다음   "+after.label
			numbers = "공격 "+str(stats.power)+"→"+str(after.power)+"   거리 "+str(stats.range)+"→"+str(after.range)
			cost = str(after.cost)
			can = after.cost <= g.mana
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

func summon_cards():
	var n = g.roster.size()
	for i in n:
		var unit = g.roster[i]
		var count = str(g.count(i))+"/"+str(unit.limit)
		var cost = str(unit.levels[0].cost)
		if n <= 2:
			var xx = 13+258*i
			if i == g.pick:
				panel(xx+3,828,250,115,9,"#fff7de","#38999f",3)
			disc(xx+52,884,39,"#485984")
			ring(xx+52,884,40,"#c29043",2)
			companion_icon(unit,xx+52,884,80)
			txt(unit.name+"  "+count,xx+167,855,19,INK)
			txt(unit.tag,xx+167,882,15,"#7d5747")
			diamond(xx+138,911,10,"#168ca5")
			txt(cost,xx+177,911,19,INK)
		else:
			var w = 514.0/n
			var cx = 13+w*(i+0.5)
			if i == g.pick:
				panel(cx-w*0.5+4,828,w-8,115,9,"#fff7de","#38999f",3)
			disc(cx,862,28,"#485984")
			ring(cx,862,29,"#c29043",2)
			companion_icon(unit,cx,862,56)
			txt(unit.name+" "+count,cx,903,14,INK)
			diamond(cx-22,926,8,"#168ca5")
			txt(cost,cx+6,926,17,INK)

func overlay():
	panel(0,0,540,960,0,"#101632ac")
	panel(39,274,462,445,25,"#131b3a")
	panel(39,267,462,445,25,INK,GOLD,3)
	star(270,269,29,GOLD)
	if g.paused:
		txt("일시정지",270,333,30)
		var mute_text = "효과음 켜짐"
		if g.muted:
			mute_text = "효과음 꺼짐"
		button(118,380,304,56,mute_text,false)
		button(118,454,304,62,"계속하기",true)
		button(118,537,304,59,"처음부터",false)
		button(118,618,304,59,"마법학교로",false)
	else:
		var title = "정원 방어 실패"
		if g.phase == "won":
			title = "정원을 지켰어요!"
		txt(title,270,333,29,GOLD)
		picture(270,423,117)
		var result_line = "처치 %d    ·    통과 %d    ·    남은 체력 %d" % [g.kills,g.escaped,g.life]
		txt(result_line,270,490,18)
		txt(reward,270,516,16,ICE)
		button(117,534,306,65,"다시 도전",true)
		button(118,618,304,59,"마법학교로",false)
