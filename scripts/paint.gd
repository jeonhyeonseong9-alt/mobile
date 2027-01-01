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
	# Large art is drawn small, so average its pixels instead of skipping them.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	# Rasterize at the size seen on screen. Enlarging small glyphs with the node scale blurs them.
	var zoom = maxf(1,absf(get_global_transform().get_scale().x))
	var px = roundi(size*zoom)
	var width = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var base = (f.get_ascent(px)-f.get_descent(px))*0.5
	draw_set_transform(Vector2(x,y),0,Vector2.ONE/zoom)
	draw_string(f,Vector2(-width*0.5,base),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(col))
	draw_set_transform(Vector2.ZERO)

func picture(x,y,side,mirror=false,tex=ALICE):
	draw_set_transform(Vector2(x,y),0.0,Vector2(-1 if mirror else 1,1))
	draw_texture_rect(tex,Rect2(-side/2.0,-side/2.0,side,side),false)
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

# Stand-in for companions without art: a colored token with the first letter of the name.
func token(x,y,s,face,mark,col):
	var r = s*22
	disc(x,y,r+2,INK)
	disc(x,y,r,col)
	oval(x-r*0.3,y-r*0.55,r*0.3,r*0.15,"#ffffff90")
	txt(mark,x+face*2,y+1,int(r*0.95))

# Whole companion inside a square of the given side.
func companion_icon(unit,x,y,side,stage=0):
	var portraits = unit.get("portraits",[])
	if not portraits.is_empty():
		# Later stages reuse the newest picture that exists.
		picture(x,y,side,false,load(portraits[mini(stage,portraits.size()-1)]))
	elif unit.look == "lumi":
		lumi(x,y+1,side/80.0,1,0)
	else:
		token(x,y,side/70.0,0,unit.mark,unit.color)

# Same picture with mipmaps, for art imported without them.
static var smooth_cache := {}
static func smooth(tex: Texture2D) -> Texture2D:
	if not smooth_cache.has(tex):
		var image := tex.get_image()
		if not image.has_mipmaps():
			# Transparent pixels are black; give them the edge color so outlines stay clean.
			image.fix_alpha_edges()
			image.generate_mipmaps()
		smooth_cache[tex] = ImageTexture.create_from_image(image)
	return smooth_cache[tex]
