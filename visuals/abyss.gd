extends RefCounted
## Fin, pearl lure and bioluminescent gills anchored in the four supplied frill poses.
const INK := Color("100e2d")
const BLUE := Color("19245c")
const VIOLET := Color("6054c4")
const IRIS := Color("af99ff")
const FOAM := Color("9dffed")
const SEA := Color("1dbdc8")
const PEARL := Color("fffbe4")
const HEAD := [Vector2(224,67),Vector2(231,78),Vector2(229,80),Vector2(227,66)]
const GILL := [Vector2(158,111),Vector2(165,122),Vector2(163,118),Vector2(162,110)]
const END := [Vector2(27,82),Vector2(32,82),Vector2(31,84),Vector2(32,67)]
var texture: Texture2D

func cache(c) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(1024,512)
	page.disable_3d = true
	page.transparent_bg = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(bake.bind(painter))
	page.add_child(painter)
	c.add_child(page)
	texture = page.get_texture()

func fin(c,root: Vector2,tip: Vector2,width: float) -> void:
	var axis := tip-root
	var side := axis.orthogonal().normalized()*width
	var bend := root+axis*0.42
	var points := PackedVector2Array([root-side*0.6,bend-side*0.7,tip,bend+side*0.46,root+side])
	c.draw_colored_polygon(points,BLUE)
	c.draw_colored_polygon(PackedVector2Array([root,bend-side*0.47,tip,bend]),VIOLET)
	points.append(points[0])
	c.draw_polyline(points,INK,4,true)
	c.draw_polyline(points,SEA,1.8,true)
	c.draw_polyline(PackedVector2Array([root,bend,tip]),IRIS,1.8,true)
	c.draw_line(tip,tip-axis*0.26,FOAM,2,true)
	c.draw_circle(bend+side*0.38,1.8,PEARL)

func bake(c) -> void:
	c.draw_set_transform(Vector2(256,256),0,Vector2.ONE*2)
	for i in 13:
		var ray := Vector2.UP.rotated(-1.72+float(i)*0.22)
		var tip := ray*(111 if i%2==0 else 94)+ray.orthogonal()*14
		fin(c,ray*41,tip,15)
	c.draw_set_transform(Vector2(640,128),0,Vector2.ONE*2)
	for i in 5:
		var ray := Vector2.LEFT.rotated(-0.77+i*0.39)
		fin(c,Vector2.ZERO,ray*(60 if i%2==0 else 45),10)
	c.draw_set_transform(Vector2(896,128),0,Vector2.ONE*2)
	for i in 4:
		var p := Vector2(11,-i*9+23)
		fin(c,p,p+Vector2(-54,20-14*i),10)
	c.draw_set_transform(Vector2(640,384),0,Vector2.ONE*2)
	for j in 3:
		var root := Vector2(-j*9,j*4)
		fin(c,root,root+Vector2(31-j*15,-50+j*7),9)
	c.draw_set_transform(Vector2(896,384),0,Vector2.ONE*2)
	for band in [[59,Color("5feaff13")],[40,Color("5bedff33")],[24,Color("a8d8ff66")],[14,INK],[12,FOAM],[9,VIOLET],[7,IRIS]]:
		c.draw_circle(Vector2.ZERO,band[0],band[1])
	c.draw_circle(Vector2(-2,-2),4,PEARL)
	c.draw_set_transform(Vector2.ZERO)

func tile(c,p: Vector2,x: int,y: int,tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*64,Vector2.ONE*128),Rect2(x,y,256,256),tint)

func fins(c,col: int,death: float) -> void:
	var b = c.h.enemy.apex
	var tint := Color(1,1,1,1-death)
	if b.parts.plate:
		c.draw_texture_rect_region(texture,Rect2(GILL[col]-Vector2.ONE*128,Vector2.ONE*256),Rect2(0,0,512,512),tint)
	if b.parts.tail:
		tile(c,END[col],512,0,tint)

func lure(c,col: int) -> void:
	var b = c.h.enemy.apex
	var root: Vector2 = HEAD[col]
	if b.parts.plate:
		tile(c,GILL[col],768,0)
	if b.parts.horn:
		tile(c,root+Vector2(5,5),512,256)
	var glow: bool = b.theft != null and b.theft.stolen
	var pulse := sin(float(c.h.ticks)*0.10)
	var path := PackedVector2Array()
	for j in 17:
		var u := float(j)/16
		path.append(root+Vector2(67*u,-28*u-40*sin(PI*u)+u*pulse*5))
	c.draw_polyline(path,INK,7,true)
	c.draw_polyline(path,FOAM,2.5,true)
	tile(c,path[-1],768,256,Color("ffae74") if glow else Color.WHITE)
	if glow:
		c.draw_arc(path[-1],17+2*pulse,0,TAU,22,Color("ffe16d"),2.2,true)
		c.draw_circle(path[-1],6,Color("fff290"))
	for i in 3:
		var p: Vector2 = GILL[col]+Vector2(-19-i*11,29+sin(i*1.9)*7)
		c.draw_circle(p,4.5,INK)
		c.draw_circle(p,3.0,FOAM)

func vortex(c,r: float,progress: float) -> void:
	c.draw_circle(Vector2.ZERO,r,Color("141032c7"))
	c.draw_circle(Vector2.ZERO,r*0.64,Color("202073af"))
	c.draw_arc(Vector2.ZERO,r,0,TAU,72,INK,11,true)
	c.draw_arc(Vector2.ZERO,r,0,TAU,72,Color("ff965d"),5,true)
	c.draw_arc(Vector2.ZERO,r,-PI/2,-PI/2+progress*TAU,72,PEARL,6,true)
	for i in 4:
		var line := PackedVector2Array()
		for j in range(24):
			var u := float(j)/23
			line.append(Vector2.from_angle(i*PI/2+progress*6+u*2.4)*r*(0.93-u*0.82))
		c.draw_polyline(line,SEA,7,true)
		c.draw_polyline(line,FOAM,2,true)
	c.draw_circle(Vector2.ZERO,r*0.21,INK)
	c.draw_arc(Vector2.ZERO,maxf(1,r*(1-progress)),0,TAU,60,IRIS,3,true)
