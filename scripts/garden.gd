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
