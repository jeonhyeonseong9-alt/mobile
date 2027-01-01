extends Node2D

const ALICE = preload("res://assets/alice.webp")
const GARDEN = preload("res://assets/garden.webp")
const INK = "#1e264b"
const GOLD = "#ffda82"
const WHITE = "#fff8e4"
const ICE = "#84f6ff"
const SUB = "#c2d1ee"

var regular = SystemFont.new()
var bold = SystemFont.new()
var panels = {}

func _ready():
	regular.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Noto Sans KR","Apple SD Gothic Neo","sans-serif"])
	bold.font_names = regular.font_names
	bold.font_weight = 700

func panel(x,y,w,h,r,fill,edge="",width=0):
	var key = str(r,fill,edge,width)
	if not panels.has(key):
		var style = StyleBoxFlat.new()
		style.set_corner_radius_all(r)
		style.bg_color = Color(fill)
		if width > 0:
			style.border_color = Color(edge)
			style.set_border_width_all(width)
		panels[key] = style
	draw_style_box(panels[key],Rect2(x,y,w,h))

func disc(x,y,r,col):
	draw_circle(Vector2(x,y),r,Color(col),true,-1,true)

func oval(x,y,rx,ry,col):
	draw_set_transform(Vector2(x,y),0,Vector2(rx/float(ry),1))
	disc(0,0,ry,col)
	draw_set_transform(Vector2.ZERO)

func ring(x,y,r,col,w):
	draw_arc(Vector2(x,y),r,0,TAU,80,Color(col),w,true)

func stroke(x1,y1,x2,y2,col,w):
	draw_line(Vector2(x1,y1),Vector2(x2,y2),Color(col),w,true)

func poly(coords,col):
	var pts = PackedVector2Array()
	for i in range(0,coords.size(),2):
		pts.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(pts,Color(col))
	draw_polyline(pts+PackedVector2Array([pts[0]]),Color(col),0.6,true)

func txt(s,x,y,size,col=WHITE,strong=true):
	var f = bold if strong else regular
	var center = Vector2(x,y+(f.get_ascent(size)-f.get_descent(size))*0.5)
	var pos = center-Vector2(f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2.0,0)
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(col))

func picture(x,y,side,mirror=false):
	draw_set_transform(Vector2(x,y),0.0,Vector2(-1 if mirror else 1,1))
	draw_texture_rect(ALICE,Rect2(-side/2.0,-side/2.0,side,side),false)
	draw_set_transform(Vector2.ZERO)

func backdrop():
	draw_texture_rect(GARDEN,Rect2(0,25,540,740),false)

func diamond(x,y,r,col):
	poly([x,y-r,x+r*0.75,y,x,y+r,x-r*0.75,y],col)

func star(x,y,r,col):
	var pts = []
	for i in range(10):
		var a = PI*i/5-PI*0.5
		var t = r
		if i%2 == 1:
			t *= 0.48
		pts.append(x+cos(a)*t)
		pts.append(y+sin(a)*t)
	poly(pts,col)

func heart(x,y,r,col):
	disc(x-r*0.44,y-r*0.23,r*0.56,col)
	disc(x+r*0.44,y-r*0.23,r*0.56,col)
	poly([x-r*0.9,y+r*0.1,x,y+r,x+r*0.9,y+r*0.1,x,y-r*0.22],col)

func clock_icon(x,y,r):
	disc(x,y,r,"#553855")
	disc(x,y,r-2,GOLD)
	disc(x,y,r-5,WHITE)
	stroke(x,y,x-r*0.42,y-r*0.36,INK,2.5)
	stroke(x,y,x+r*0.3,y-r*0.47,INK,2.5)
	disc(x,y,2.1,INK)

# Indexed cutout mesh: source coordinates are the bind pose in alice.webp.
# Each joint inherits the transform of its parent. Cache UVs and triangles once.
var meshes = {}
var joints = []
func rig_begin(x,y,scale_factor,face):
	joints = [Transform2D(0,Vector2(x,y)).scaled_local(Vector2(face*scale_factor,scale_factor)).translated_local(Vector2(-256,-315))]

func joint(parent,x,y,angle):
	var pivot = Vector2(x,y)
	joints.append(joints[parent].translated_local(pivot).rotated_local(angle).translated_local(-pivot))
	return joints.size()-1

func part(j,tag,coords):
	if not meshes.has(tag):
		var pts = PackedVector2Array()
		var uv = PackedVector2Array()
		for i in range(0,coords.size(),2):
			var v = Vector2(coords[i],coords[i+1])
			pts.append(v)
			uv.append(v/512.0)
		meshes[tag] = [pts,uv,Geometry2D.triangulate_polygon(pts)]
	var m = meshes[tag]
	draw_set_transform_matrix(joints[j])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),m[2],m[0],PackedColorArray([Color.WHITE]),m[1],PackedInt32Array(),PackedFloat32Array(),ALICE.get_rid())
	draw_set_transform_matrix(Transform2D.IDENTITY)
