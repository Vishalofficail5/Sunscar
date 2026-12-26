extends Button
const W = preload("res://ui/widgets.gd")
var item := {}
var action := ""
var footer := ""
var glow: Texture2D
var tint := W.GOLD
var active := false

func _init(parent, asset) -> void:
	glow = asset
	size = Vector2(432,550)
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(self)
	for event in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		event.connect(queue_redraw)

func set_item(data: Dictionary, verb: String, note := "", lit := false) -> void:
	item = data
	active = lit
	action = verb.to_upper()
	footer = note
	tint = Color({"Rare":"72ddda","Epic":"d0a6ff","Cursed":"ff8169","Spirit":"ffc96c","Vow":"ff996b",
		"Ancestral":"f0cb99"}.get(str(item.rarity).capitalize(),"edb460"))
	show()
	queue_redraw()

func text_line(y: float,s: String,fs: int,color: Color) -> void:
	var font := ThemeDB.fallback_font
	while fs > 14 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > 389:
		fs -= 1
	draw_string(font,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,color)

func wrapped_lines(s: String,y: int,fs: int,color: Color) -> void:
	var font := ThemeDB.fallback_font
	var line := ""
	for word in s.split(" "):
		var extended := line+" "+word
		if font.get_string_size(extended,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > 365:
			text_line(y,line,fs,color)
			y += fs+6
			line = word
		else:
			line = extended.strip_edges()
	text_line(y,line,fs,color)

func _draw() -> void:
	if item.is_empty():
		return
	var hot := has_focus() or is_hovered()
	var edge := W.BONE if hot else tint
	var ink := Color("201721")
	W.Ornament.plaque(self,Rect2(0,0,432,550),ink.lerp(tint,0.115 if hot else 0.035),edge,26)
	W.Ornament.plaque(self,Rect2(8,8,416,534),Color.TRANSPARENT,Color(edge,0.38),21)
	var p := Vector2(216,164)
	draw_texture_rect(glow,Rect2(19,12,394,302),false,Color(tint,0.35 if hot else 0.20))
	draw_circle(p,104,ink)
	draw_arc(p,104,0,TAU,80,tint,2,true)
	draw_arc(p,95,0,TAU,72,Color(tint,0.55),2,true)
	for i in 32:
		var ray := Vector2.from_angle(TAU*i/32)
		draw_line(p+ray*109,p+ray*(119 if i%4 == 0 else 113),tint,2,true)
	draw_set_transform(p)
	icon(item.get("icon","sun"))
	draw_set_transform(Vector2.ZERO)
	text_line(36,str(item.rarity).to_upper(),17,tint)
	text_line(320,item.name,33,W.BONE)
	text_line(352,"    /    ".join(item.get("tags",[])).to_upper(),16,tint)
	wrapped_lines(item.text,391,20,W.BONE)
	if footer:
		text_line(464,footer,16,W.SEA)
	var fill := edge if hot or active else Color(tint,0.09)
	W.Ornament.plaque(self,Rect2(27,481,378,47),fill,edge,10)
	text_line(512,action,19,ink if hot or active else edge)

func poly(points: Array,col: Color) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(Vector2(p[0],p[1]))
	draw_colored_polygon(pts,col)

func icon(id: String) -> void:
	var shade := tint.darkened(0.48)
	var bright := W.BONE
	var dark := W.DARK
	match id:
		"bolt":
			poly([[9,-80],[58,-80],[7,-13],[47,-13],[-45,79],[-15,10],[-55,10]],tint)
			poly([[9,-80],[33,-80],[-15,0],[-55,10]],bright)
			poly([[-15,0],[47,-13],[-45,79]],shade)
		"mountain":
			poly([[-79,47],[-26,-61],[8,-11],[34,-50],[79,47]],tint)
			poly([[-26,-61],[-6,46],[-65,47]],shade)
			poly([[-50,-12],[-26,-61],[2,-20],[-18,-27],[-25,-14],[-35,-28]],bright)
			poly([[34,-50],[36,48],[79,47]],shade)
		"wave":
			for i in 3:
				var y := i*38-38
				var pts := PackedVector2Array()
				for j in 32:
					pts.append(Vector2(-70+j*4.5,y+12*sin(j*0.22)))
				draw_polyline(pts,tint if i%2 else bright,11,true)
		"scale":
			poly([[-62,-49],[0,-73],[62,-49],[46,32],[0,78],[-46,32]],tint)
			poly([[0,-73],[62,-49],[46,32],[0,78]],shade)
			poly([[-38,-25],[0,-49],[37,-25],[0,47]],bright)
			poly([[-20,-20],[0,-32],[20,-20],[0,19]],shade)
		"claw":
			for i in 3:
				var x := i*32-34
				poly([[x-18,-52],[x+12,-62],[x+17,14],[x-22,65],[x-5,8]],tint)
				poly([[x+12,-62],[x+17,14],[x-22,65]],bright)
		"leaf":
			poly([[-48,57],[-47,-3],[-11,-43],[57,-66],[49,12],[7,52]],tint)
			poly([[-48,57],[57,-66],[49,12],[7,52]],shade)
			draw_line(Vector2(-57,70),Vector2(40,-44),bright,5,true)
		"skull","mask":
			poly([[-68,-20],[-48,-61],[0,-74],[48,-61],[68,-20],[56,22],[28,34],[20,67],[-20,67],[-28,34],[-56,22]],bright)
			poly([[0,-74],[48,-61],[68,-20],[56,22],[28,34],[20,67],[0,67]],tint)
			for side in [-1,1]:
				poly([[side*9,0],[side*55,-26],[side*39,11],[side*14,14]],dark)
				draw_line(Vector2(side*10,45),Vector2(side*10,70),dark,4,true)
			poly([[0,11],[9,33],[-9,33]],dark)
		"flame","drop":
			if id == "flame":
				poly([[-43,43],[-62,3],[-31,-45],[-29,-15],[9,-83],[47,-19],[57,24],[23,64],[-16,65]],tint)
			else:
				draw_circle(Vector2(0,19),49,tint)
				poly([[-46,3],[0,-80],[46,3]],tint)
			poly([[-29,34],[6,-29],[26,21],[15,54],[-14,56]],bright)
			poly([[-10,49],[4,13],[13,46],[4,64]],shade)
		_:
			W.crest(self,Vector2.ZERO,72,tint)
			draw_circle(Vector2.ZERO,19,bright)
