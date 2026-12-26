extends RefCounted
## Cell coordinates on the four Frillmaw poses.
const INK := Color("2e1322")
const BONE := Color("ffedc1")
const HIDE := Color("984433")
const AMBER := Color("ffb64a")
const JADE := Color("61ffbf")
const HEAD := [Vector2(222,72),Vector2(228,83),Vector2(223,82),Vector2(225,69)]
const FLANK := [Vector2(126,138),Vector2(130,137),Vector2(129,132),Vector2(126,121)]
const TIP := [Vector2(35,83),Vector2(37,80),Vector2(36,82),Vector2(36,68)]
var texture: Texture2D

func cache(c) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(768,256)
	page.disable_3d = true
	page.transparent_bg = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(bake.bind(painter))
	page.add_child(painter)
	c.add_child(page)
	texture = page.get_texture()

func horn(c) -> void:
	for layer in 4:
		var prev := Vector2.ZERO
		for i in 44:
			var t := float(i)/43.0
			var p := Vector2.from_angle(1.18-t*5.85)*(38-28*t)-Vector2(15,34)
			var r := 14.0-12.5*t
			match layer:
				0: c.draw_circle(p,r+2,INK)
				1: c.draw_circle(p,r,Color("ae6039"))
				2: c.draw_circle(p-Vector2.ONE*r*0.21,r*0.76,BONE)
				3:
					if i%4==0 and i>0:
						var across := prev.direction_to(p).orthogonal()*r
						c.draw_line(p-across,p+across,Color("804030"),1.5,true)
			prev = p

func bake(c) -> void:
	c.draw_set_transform(Vector2(128,128),0,Vector2(2,2))
	for band in [[44,INK],[41,AMBER],[39,HIDE],[35,INK],[32,Color("f6cd91")],[29,Color("c0794e")],[24,HIDE],[18,INK]]:
		c.draw_circle(Vector2.ZERO,band[0],band[1])
	for i in 14:
		var ray := Vector2.from_angle(i*TAU/14)
		c.draw_circle(ray*38,3,INK)
		c.draw_circle(ray*38,1.9,BONE)
		c.draw_line(ray*30,ray.rotated(0.19)*35,BONE,1.8,true)
		c.draw_line(ray*30,ray.rotated(-0.19)*35,BONE,1.8,true)
	for i in 3:
		var axis := Vector2.from_angle(TAU*i/3)
		c.draw_line(axis*4,axis*12,BONE,4,true)
		c.draw_circle(axis*12,3,BONE)
	c.draw_circle(Vector2.ZERO,6,AMBER)
	c.draw_set_transform(Vector2(384,128),0,Vector2(2,2))
	for i in 4:
		var p := Vector2(12-16*i,-i*i*2)
		var r := 15-i*2
		c.draw_circle(p,r+2,INK)
		c.draw_circle(p,r,Color("b36433"))
		c.draw_circle(p-Vector2.ONE*2,r*0.8,BONE)
		c.draw_arc(p,r*0.72,-1.6,1.6,14,HIDE,2,true)
	c.draw_set_transform(Vector2(661,182),0,Vector2(2,2))
	horn(c)
	c.draw_arc(Vector2.ZERO,12,-PI,PI,24,INK,6,true)
	c.draw_circle(Vector2.ZERO,12,AMBER)
	c.draw_circle(Vector2.ZERO,9,HIDE)
	c.draw_circle(Vector2.ZERO,5,JADE)

func stamp(c,p: Vector2,size: float,index: int) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(index*256,0,256,256))

func gear(c,col: int) -> void:
	var b = c.h.enemy.apex
	if b.parts.horn:
		stamp(c,HEAD[col]+Vector2(-10,-27),119,2)
	if b.parts.tail:
		stamp(c,TIP[col],111,1)
	if b.parts.plate:
		stamp(c,FLANK[col],108,0)
		if b.wave.active:
			c.draw_arc(FLANK[col],24,0,TAU,32,JADE,3,true)

func warning(c,h) -> void:
	var e = h.enemy
	var w = e.apex.wave
	if not w.active:
		return
	var angle: float = w.axis.angle()
	var start: float = angle-w.half
	var finish: float = angle+w.half
	var reach := clampf(h.pos.distance_to(w.origin)+100,240,1450)
	var tip := PackedVector2Array([Vector2.ZERO])
	var origin: Vector2 = (w.origin-h.center)/h.bounds
	var limit := minf(1,e.apex.radius)
	if origin.length()>=limit:
		limit = 1.0
	for i in 17:
		var ray := Vector2.from_angle(lerpf(start,finish,i/16.0))
		var v: Vector2 = ray/h.bounds
		var a := v.length_squared()
		var b := origin.dot(v)
		var edge := (sqrt(maxf(0,b*b+a*(limit*limit-origin.length_squared())))-b)/a
		tip.append(ray*clampf(edge,1,reach))
	c.draw_set_transform(c.screen(w.origin),0,Vector2(1,c.projection))
	c.draw_colored_polygon(tip,Color("00885097"))
	for p in [tip[1],tip[17]]:
		c.draw_line(Vector2.ZERO,p,INK,9,true)
		c.draw_line(Vector2.ZERO,p,JADE,4,true)
	var inside: bool = w.inside(h.pos)
	for i in range(1,1+int(tip[9].length()/90)):
		var p: Vector2 = w.axis*90*i
		c.draw_circle(p,7,INK)
		c.draw_circle(p,4,BONE if inside else JADE)
	var r: float = w.radius
	if e.mode=="windup":
		r = 115
		c.draw_arc(Vector2.ZERO,r+12,finish,start+TAU,72,INK,8,true)
		c.draw_arc(Vector2.ZERO,r+12,finish,finish+(TAU-2*w.half)*(1.0-float(e.left)/w.duration),72,AMBER,5,true)
	else:
		c.draw_arc(Vector2.ZERO,r,finish,start+TAU,100,Color("b7253299"),37,true)
		if r>35:
			c.draw_arc(Vector2.ZERO,r-32,finish,start+TAU,88,Color("ffb45fb8"),6,true)
	c.draw_arc(Vector2.ZERO,r,finish,start+TAU,100,INK,18,true)
	c.draw_arc(Vector2.ZERO,r,finish,start+TAU,100,Color("ff5132"),12,true)
	c.draw_arc(Vector2.ZERO,r,finish,start+TAU,100,BONE,4,true)
	for side in [start,finish]:
		var end := Vector2.from_angle(side)*r
		c.draw_circle(end,12,INK)
		c.draw_circle(end,8,JADE)
	c.draw_set_transform(Vector2.ZERO)
