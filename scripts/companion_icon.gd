extends "res://scripts/paint.gd"
# Lets Control layouts show the same companion drawing as the battle.
var unit
var stage := 0
var side := 100.0

func _draw():
	disc(0,0,side*0.5,"#485984")
	ring(0,0,side*0.5,"#c29043",3)
	companion_icon(unit,0,0,side*0.94,stage)
