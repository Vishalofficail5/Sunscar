extends RefCounted
const Route = preload("res://simulation/stages.gd")
const STONE := Color("343046")
const LIGHT := Color("ffe29c")

var origin := -99999
var theme := ""
var coast := PackedVector2Array()
var uv := PackedVector2Array()
var props: Array[Vector2] = []
var edge: Color
var glow: Color
var deep: Color
var bake_vp: SubViewport
var bake_canvas: Node2D
var bake_env

func rebuild(c,p: Dictionary,x0: int) -> void:
	origin = x0
	theme = p.theme
	deep = Color(p.colors[1])
	edge = Color(p.colors[2])
	glow = Color(p.colors[3])
	props.clear()
	coast.clear()
	uv.clear()
	var rng := RandomNumberGenerator.new()
	for side in [-1,1]:
		for i in 56:
			var x := x0+40*(i if side == -1 else 55-i)
			rng.seed = abs(x+5000*side)
			var span := Route.width(p,x)+47+rng.randf_range(0,21)
			var v: Vector2 = c.screen(Route.position(p,[x,side*span]))
			coast.append(v)
			uv.append(Vector2(0.2+float(x)/10000,0.52+(v.y-450)/2550))
			if x%80 == 0:
				props.append(v+Vector2(rng.randf_range(-20,20),side*rng.randf_range(8,46)))
	coast.append(coast[0])
	uv.append(uv[0])
	bake_env = c
	if not bake_vp:
		bake_vp = SubViewport.new()
		bake_vp.size = Vector2i(2200,1200)
		bake_vp.disable_3d = true
		bake_vp.transparent_bg = false
		bake_canvas = Node2D.new()
		bake_canvas.draw.connect(paint_cached.bind(bake_canvas,p))
		bake_vp.add_child(bake_canvas)
		c.add_child(bake_vp)
	else:
		bake_canvas.draw.disconnect(bake_canvas.draw.get_connections()[0].callable)
		bake_canvas.draw.connect(paint_cached.bind(bake_canvas,p))
	bake_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	bake_canvas.queue_redraw()

func paint_cached(canvas: Node2D, p: Dictionary) -> void:
	var off := Vector2(-origin,150)
	canvas.draw_rect(Rect2(0,0,2200,1200),deep)
	canvas.draw_set_transform(off)
	for layer in [[138,Color(edge,0.16)],[84,Color(edge,0.28)],[56,edge],[42,STONE],[24,edge.darkened(0.4)],[8,glow]]:
		canvas.draw_polyline(coast,layer[1],layer[0],true)
	canvas.draw_polygon(coast,PackedColorArray([Color(p.colors[0])]),uv,bake_env.art[p.art])
	if theme == "void":
		canvas.draw_colored_polygon(coast,Color("3d318e99"))
	for a in props:
		var side := -1 if a.y < bake_env.screen(Route.position(p,[a.x,0])).y else 1
		decor(canvas,a,side,posmod(roundi(a.x/80)*31+side*17,23))
	canvas.draw_set_transform(Vector2.ZERO)

func ground(c) -> void:
	var h = c.h
	var p: Dictionary = h.data.path
	var is_web := OS.has_feature("web")
	var step := 240 if is_web else 160
	var x0 := floori((h.pos.x-960)/step)*step
	if x0 != origin or theme != p.theme:
		rebuild(c,p,x0)
	var tex: Texture2D = bake_vp.get_texture()
	if tex:
		c.draw_texture(tex,Vector2(x0,-150))
	var motes := 16 if is_web else 48
	for i in motes:
		var x := x0+posmod(i*173-x0,2160)
		var y := (i*419)%1300-200
		var a := Vector2(x+8*sin(c.air.t+i),y)
		if theme in ["void","wing","grove","kiln"]:
			c.draw_circle(a+Vector2.UP*25*sin(c.air.t+i),1+i%4,Color(glow,0.54))
		else:
			c.draw_line(a,a+Vector2(18+(i%7)*6,0),Color(glow,0.21),2)
	var fall: Vector2 = c.screen(Route.position(p,p.falls))
	var shrine: Vector2 = c.screen(Route.position(p,p.shrine))
	var gate: Vector2 = c.screen(Route.position(p,p.gate))
	var blue := Color("66e9ff") if not h.wet else Color("5495a5")
	for j in 9:
		var rock := fall+Vector2(64*cos(j*PI/8),-58-83*sin(j*PI/8))
		var shade := STONE.lerp(edge,0.25)
		c.draw_circle(rock,36,shade.darkened(0.35))
		c.draw_circle(rock+Vector2(-3,-6),31,shade)
		c.draw_arc(rock,31,3.4,5.1,12,shade.lightened(0.34),5,true)
	c.draw_set_transform(fall,0,Vector2(1,0.57))
	c.draw_circle(Vector2.ZERO,79,Color(blue,0.48))
	c.draw_circle(Vector2.ZERO,66,blue.darkened(0.25))
	c.draw_arc(Vector2.ZERO,58+sin(c.air.t*4)*6,0,TAU,40,blue,3,true)
	c.draw_set_transform(Vector2.ZERO)
	for i in 10:
		var a := fall+Vector2(i*8-36,-140+absf(i-4.5)*2)
		c.draw_line(a,fall+Vector2(i*11-49,0),blue.darkened(0.05*(i%4)),13)
		var b := a+Vector2(0,(h.ticks*4+i*37)%135)
		c.draw_line(b,b+Vector2(0,22),Color("e9ffffaf"),4)
		c.draw_circle(fall+Vector2(i*11-49,sin(c.air.t*6+i)*6),11,Color("dfffffbf"))
	label(c,fall+Vector2(0,-181),"SPENT" if h.wet else "WATERFALL")
	var shrine_tex: Texture2D = c.art.get("shrine")
	if shrine_tex:
		var sw := 148.0
		var sh := sw*shrine_tex.get_height()/shrine_tex.get_width()
		var aura := Color("60ffd055") if h.saved else Color("ffbd5948")
		c.draw_set_transform(shrine,0,Vector2(1,0.52))
		c.draw_circle(Vector2.ZERO,66,aura)
		c.draw_arc(Vector2.ZERO,56+sin(c.air.t*3.5)*4,0,TAU,36,Color("60ffd0") if h.saved else LIGHT,2.5,true)
		c.draw_set_transform(Vector2.ZERO)
		c.draw_texture_rect(shrine_tex,Rect2(shrine.x-sw*0.5,shrine.y-sh*0.92,sw,sh),false,Color("b9fff0") if h.saved else Color.WHITE)
		var near_shrine: bool = h.pos.distance_to(Route.position(p,p.shrine)) <= float(h.data.get("shrine_radius",p.touch))
		var shrine_text: String
		if near_shrine:
			shrine_text = "SAVED · [E] FORGE WEAPONS" if h.saved else "SHRINE · HEAL & [E] FORGE"
		else:
			shrine_text = "SAVED · HP FULL" if h.saved else "SHRINE · HEAL & FORGE"
		label(c,shrine-Vector2(0,sh+6),shrine_text)
	var gate_tex: Texture2D = c.art.get("boss_gate")
	if gate_tex:
		var gw := 288.0
		var gh := gw*gate_tex.get_height()/gate_tex.get_width()
		c.draw_set_transform(gate,0,Vector2(1,0.48))
		c.draw_circle(Vector2.ZERO,130,Color("ff8b3840"))
		c.draw_arc(Vector2.ZERO,118+sin(c.air.t*3.0)*5,0,TAU,42,Color("ffbd59"),3,true)
		c.draw_set_transform(Vector2.ZERO)
		c.draw_texture_rect(gate_tex,Rect2(gate.x-gw*0.5,gate.y-gh*0.94,gw,gh),false)
		label(c,gate-Vector2(0,gh+4),"BOSS GATE")

func decor(c,a: Vector2,side: int,n: int) -> void:
	var size := 80.0+n*4
	if n in [1,4,7,10,14,15,17,22] and theme not in ["sun","grove","reef"]:
		c.draw_circle(a,16,edge.darkened(0.5))
		c.draw_circle(a+Vector2(-3,-4),12,edge)
		c.draw_circle(a+Vector2(16,5),7,glow.darkened(0.3))
		return
	var b := a+Vector2(0,side*size*0.33)
	var up := Vector2.UP
	var right := Vector2.RIGHT
	if theme in ["sun","grove","reef"] and n%3 != 0:
		c.draw_texture_rect(bake_env.art.palm,Rect2(b-Vector2.ONE*size/2,Vector2.ONE*size),false,Color.WHITE if theme=="sun" else Color("89ecbf"))
		for j in 4:
			c.draw_circle(a+Vector2(j*8,6*sin(j+n)),6,Color("f55638") if theme=="sun" else glow)
	if theme in ["ribs","horns","sun"] and (theme!="sun" or n%5==0):
		var ivory := Color("ffe7b7") if theme!="horns" else Color("c99b65")
		var start := a+Vector2(0,22 if side<0 else 56)
		var sign_x := -1 if n%2==0 and theme=="horns" else side
		var last := start
		for i in 8:
			var t := (i+1)/8.0
			var tip := start+Vector2(sign_x*68*t*t,-size*0.83*t)
			var w := (1-t)*25+4
			c.draw_line(last,tip,STONE,w+5,true)
			c.draw_circle(last,w*0.5,ivory)
			c.draw_line(last,tip,ivory,w,true)
			c.draw_line(last-right*w*0.23,tip-right*w*0.23,ivory.lightened(0.6),w*0.25,true)
			last = tip
		if theme=="horns" and n%4==0:
			bake_env.regions.ruins(c,b,false,3)
	elif theme in ["grove","mire","reef"]:
		if n%4==0:
			bake_env.regions.ruins(c,b,theme!="reef",2+n%3)
		elif theme=="mire" or n%3==0:
			for j in 5:
				bake_env.regions.shard(c,b,Vector2((j-2)*25,-47-(j*n)%56),right*14,glow.darkened(0.18))
			c.draw_circle(b+up*45,9,glow)
	elif theme=="void":
		if n%3==0:
			var center := b+up*18
			c.draw_circle(center,38,Color("171331"))
			for r in [27,38,46]:
				c.draw_arc(center,r,n,n+5.5,32,glow,2,true)
			c.draw_circle(center,8,glow)
		else:
			bake_env.regions.shard(c,b+up*12,up*size*0.46,right*21,edge)
	elif theme in ["storm","kiln","wing"]:
		var stone := Color("607fb3") if theme=="storm" else Color("663247")
		if theme=="kiln":
			c.draw_circle(b,39,stone.darkened(0.5))
		for j in 3:
			var foot := b+right*(j-1)*24
			var lean := (j-1)*24 if theme!="wing" else 66
			var spike := Vector2(lean,-size*(0.38 if j!=1 else 0.65))
			bake_env.regions.shard(c,foot,spike,right*25,stone if j!=1 else edge)
			c.draw_line(foot,foot+spike*0.72,glow,2,true)
		if theme=="storm" and n%4==0:
			bake_env.regions.bolt(c,b+up*size*0.6,b+up*size*1.5+right*36)

func label(c,at: Vector2,words: String) -> void:
	var font := ThemeDB.fallback_font
	at.x -= font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x/2
	c.draw_string_outline(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,21,7,STONE)
	c.draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,21,LIGHT)
