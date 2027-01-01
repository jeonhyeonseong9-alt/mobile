extends "res://scripts/paint.gd"

func _draw():
	draw_garden(get_parent().g)

func draw_garden(g):
	backdrop()
	terraces(g)
	# Layered stone path, each edge follows the same center line as the enemies.
	for layer in [[4,61,"#38572567"],[0,59,"#967652"],[0,56,"#fff3c9"],[0,49,"#c99863"],[0,45,"#e9bd83"]]:
		var prev = g.road[0]
		for p in g.road:
			if p.d > 0:
				stroke(prev.x,prev.y+layer[0],p.x,p.y+layer[0],layer[2],layer[1])
			disc(p.x,p.y+layer[0],layer[1]*0.5,layer[2])
			prev = p
	var tile = {"d":0,"seg":1,"x":0,"y":0}
	for i in range(1, int(g.length_px/32)):
		tile.d = i*32
		g.locate(tile)
		var x = tile.x
		var y = tile.y
		var a = g.road[tile.seg-1]
		var b = g.road[tile.seg]
		var u = (b.x-a.x)/(b.d-a.d)
		var v = (b.y-a.y)/(b.d-a.d)
		stroke(x-24*v,y+24*u,x-29*v,y+29*u,"#b6935d",1.6)
		stroke(x+24*v,y-24*u,x+29*v,y-29*u,"#b6935d",1.6)
		var dy = sin(i*19)*15
		oval(x+dy*v,y-dy*u,3.6,1.8,"#d5a46b")
		oval(x+dy*v+5,y-dy*u+3,1.8,1.2,"#ffda9f")
		if i%5 == 3 and i*32 < g.length_px-45:
			for sign_i in [-1,1]:
				stroke(x-u*5+v*6*sign_i,y-v*5-u*6*sign_i,x+u*2,y+v*2,"#fff1bf",3.4)
	# Spawn portal
	oval(78,215,35,13,"#60435366")
	disc(78,197,34,"#56365f")
	disc(78,197,31,"#b278df")
	disc(78,197,26,"#362551")
	ring(78,197,21,"#7847b3",5)
	ring(78,197,15,"#ae7ada",3)
	diamond(78,197,11,"#f7ceff")
	for i in range(8):
		diamond(78+cos(i*PI/4)*30,197+sin(i*PI/4)*30,4,GOLD)
	# Crystal pedestal
	oval(81,714,36,11,"#38572577")
	panel(49,692,64,24,8,INK)
	panel(51,691,60,18,6,GOLD)
	panel(55,688,52,16,6,"#5f79bf",WHITE,2)
	poly([53,666,81,649,109,666,102,689,81,704,60,689],INK)
	poly([57,667,81,653,105,667,99,687,81,700,63,687],GOLD)
	poly([61,669,81,658,101,669,96,685,81,696,66,685],"#2677c1")
	poly([61,669,81,658,81,696,66,685],"#4ccfe9")
	star(81,676,12,WHITE)

func terraces(g):
	# Low stone walls and stairways separate three planting terraces.
	for i in range(3):
		var b = g.BEDS[i]
		var x = b[0]-29
		var y = b[1]-22
		var w = b[2]-x+29
		var h = b[3]-y+14
		panel(x+3,y+14,w+4,h,20,"#41623969")
		panel(x,y+9,w,h,18,"#79694f")
		panel(x,y+6,w,h,18,"#b49b78")
		for j in range(1,int(w/24)):
			stroke(x+24*j,y+h-1,x+24*j,y+h+8,"#837459",1.4)
		panel(x,y,w,h,18,"#8bbf60","#f7e6ad",4)
		panel(x+6,y+5,w-12,h-13,14,"#a4d574")
		for j in range(17):
			oval(x+20+j*(w-40)/16,y+16+abs(sin(j*13+i))*30,4,1.3,"#d8e99088")
		var sx = x+60+i*61
		for j in range(3):
			panel(sx-j*2,y+h-6+j*5,45+j*4,8,2,"#88765f")
			panel(sx-j*2,y+h-7+j*5,45+j*4,6,2,"#f6e3b3","#c5aa80",1)
		for a in [x+11,x+w-11]:
			bush(a,y+10,i)
			bush(a,y+h-5,i+1)
	# Lily pond and a small garden fountain occupy the recesses beyond the turns.
	oval(492,602,32,58,"#47614685")
	oval(489,595,31,58,"#e3ce98")
	oval(489,595,27,53,"#438da1")
	oval(490,599,25,46,"#62cace")
	for j in range(4):
		oval(489+sin(j*4)*12,563+j*22,9,5,"#369372")
		oval(489+sin(j*4)*12,561+j*22,8,5,"#95dc86")
		diamond(490+sin(j*4)*12,557+j*22,4,"#ffdaeb")
	fountain(50,459)
	fountain(491,285)
	for a in [82,325]:
		oval(a+45,135,64,16,"#44663388")
		panel(a-9,115,109,31,13,"#9e8463")
		panel(a-9,112,109,30,13,"#fee8b9")
		for j in range(5):
			bush(a+j*22,124+sin(j*2)*4,j)
	for j in range(4):
		oval(221+j*27,129+sin(j*3)*9,10,5,"#628f4877")
		oval(220+j*27,127+sin(j*3)*9,10,5,"#e5dcaa")

func fountain(x,y):
	oval(x+4,y+12,29,16,"#4d633c70")
	oval(x,y+6,27,17,"#ac8867")
	oval(x,y,27,17,"#ffebbc")
	oval(x,y,22,13,"#54b9d0")
	oval(x,y,14,7,"#bdf3ee")
	panel(x-6,y-23,12,24,4,"#f8db9a")
	oval(x,y-20,17,8,"#b18c68")
	oval(x,y-23,17,7,"#fff1cc")
	oval(x,y-24,13,5,"#6dcbd8")
	for side in [-1,1]:
		stroke(x+side*12,y-23,x+side*16,y,"#baf6fa",3)
		oval(x+side*16,y,5,2,"#e5ffff")
	disc(x,y-31,7,"#edd18d")
	disc(x-2,y-33,3,WHITE)

func bush(x,y,k):
	oval(x+2,y+4,16,10,"#375e48")
	for i in range(6):
		var xx = x+cos(i*3.6)*10
		var yy = y+sin(i*3.6)*6
		disc(xx,yy,7,"#33845c")
		disc(xx,yy-3,6,"#74b948")
		var petal = "#fff6ca"
		if k%2 == 1:
			petal = "#a3bdff"
		disc(xx,yy-3,3.7,petal)
		disc(xx,yy-4,1.6,"#ffe582")
