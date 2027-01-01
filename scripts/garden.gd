extends "res://scripts/paint.gd"

func _draw():
	draw_garden(get_parent().g)

func draw_garden(g):
	backdrop()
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
	terraces(g)
	# Spawn portal
	oval(78,173,35,13,"#60435366")
	disc(78,155,34,"#56365f")
	disc(78,155,31,"#b278df")
	disc(78,155,26,"#362551")
	ring(78,155,21,"#7847b3",5)
	ring(78,155,15,"#ae7ada",3)
	diamond(78,155,11,"#f7ceff")
	for i in range(8):
		diamond(78+cos(i*PI/4)*30,155+sin(i*PI/4)*30,4,GOLD)
	# Crystal pedestal
	oval(81,699,36,11,"#38572577")
	panel(49,677,64,24,8,INK)
	panel(51,676,60,18,6,GOLD)
	panel(55,673,52,16,6,"#5f79bf",WHITE,2)
	poly([53,651,81,634,109,651,102,674,81,689,60,674],INK)
	poly([57,652,81,638,105,652,99,672,81,685,63,672],GOLD)
	poly([61,654,81,643,101,654,96,670,81,681,66,670],"#2677c1")
	poly([61,654,81,643,81,681,66,670],"#4ccfe9")
	star(81,661,12,WHITE)

func terraces(g):
	# Multi-level garden beds. Draw shadows first so shared seams stay flush.
	for c in g.cells:
		var x = c.x-32
		var y = c.y-28
		panel(x+6,y+23,66,56,3,"#40281841")
		panel(x+3,y+19,65,56,2,"#32251c64")
	for c in g.cells:
		var x = c.x-32
		var y = c.y-28
		var r = c.row
		var k = c.col
		if not g.raised(r,k+1):
			poly([x+64,y,x+69,y+6,x+69,y+71,x+64,y+75],"#694432")
		if not g.raised(r+1,k):
			panel(x,y+53,64,22,0,"#593927")
			panel(x+1,y+55,62,17,0,"#96623f")
			panel(x+1,y+61,62,7,0,"#ae7648")
			panel(x+1,y+55,62,5,0,"#70432d")
			for j in [14,46]:
				panel(x+j,y+59,2,8,0,"#7e4a2f")
				panel(x+j+3,y+61,10,2,0,"#ce9561")
			panel(x,y+54,64,4,0,"#456532")
			panel(x+5,y+55,9,4,2,"#567d3a")
			if (k+r)%3 == 1:
				for n in range(3):
					var vine = x+39+n*7
					var drop = 8+cos(n*4)*4
					stroke(vine,y+55,vine,y+55+drop,"#426338",2)
					oval(vine-2,y+55+drop,3,4,"#629538")
					oval(vine+2,y+54+drop,3,2,"#9bca58")
		var grass = "#9acc59"
		var glint = "#b3dd77"
		if (r+k)%2 == 1:
			grass = "#79b249"
			glint = "#92c95f"
		panel(x,y,64,56,0,grass)
		panel(x,y,64,2,0,glint)
		panel(x,y,2,56,0,glint)
		if not g.raised(r-1,k):
			panel(x,y,64,3,0,"#dbef8e")
		if not g.raised(r,k-1):
			panel(x,y,2,56,0,"#d8ec86")
		if not g.raised(r,k+1):
			panel(x+62,y,2,56,0,"#557c38")
		if not g.raised(r+1,k):
			panel(x,y+52,64,4,0,"#638c39")
		var dx = x+9+(k*11+r*21)%42
		var dy = y+10+(k*29+r*11)%34
		poly([dx,dy,dx-3,dy-5,dx+1,dy-2,dx+4,dy-6,dx+3,dy],glint)
	# Recessed fountain, flower beds and lily pond in non-playable pockets.
	fountain(206,220)
	fountain(270,619)
	for v in [[140,441],[397,443],[76,611]]:
		bush(v[0],v[1],1)
		bush(v[0]+9,v[1]+15,2)
	oval(510,610,22,57,"#916b42")
	oval(510,606,21,56,"#e3ce98")
	oval(510,606,18,52,"#438da1")
	oval(510,612,16,45,"#62cace")
	for j in range(4):
		oval(510+sin(j*5)*7,574+j*21,8,4,"#389567")
		diamond(510+sin(j*5)*7,570+j*21,4,"#ffe1ec")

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
