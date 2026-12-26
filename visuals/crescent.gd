extends RefCounted
## Bake the three detachable fittings and reuse the actual disc during flight.
const INK := Color("220f28")
const GOLD := Color("ffcd72")
const BRASS := Color("a04b27")
const SEA := Color("55f1cd")
const BONE := Color("fff8cf")
const JADE := Color("075663")
const HEAD := [Vector2(257,100),Vector2(256,114),Vector2(249,107),Vector2(246,98)]
const FLANK := [Vector2(153,139),Vector2(152,149),Vector2(151,143),Vector2(148,125)]
const TIP := [Vector2(51,87),Vector2(51,89),Vector2(49,89),Vector2(48,68)]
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

func hub(c,r: float) -> void:
	for pair in [[1,INK],[0.9,GOLD],[0.8,BRASS],[0.65,INK],[0.52,JADE],[0.38,SEA]]:
		c.draw_circle(Vector2.ZERO,r*pair[0],pair[1])
	c.draw_circle(-Vector2.ONE*r*0.16,r*0.14,BONE)

func feather(c,tip: Vector2,w: float) -> void:
	var side := tip.normalized().orthogonal()*w
	var l := tip*0.45+side
	var r := tip*0.33-side
	c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,l,tip,r]),JADE)
	c.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,l,tip]),SEA)
	c.draw_polyline(PackedVector2Array([Vector2.ZERO,l,tip,r,Vector2.ZERO]),INK,4,true)
	c.draw_polyline(PackedVector2Array([l,tip,r]),GOLD,1.6,true)
	c.draw_line(Vector2.ZERO,tip,BONE,1.4,true)
	for i in 3:
		var p := tip*(0.27+i*0.14)
		c.draw_line(p,p+side*0.55-tip*0.06,JADE,1.6,true)

func bake(c) -> void:
	c.draw_set_transform(Vector2(128,128),0,Vector2(2,2))
	for i in 3:
		var a := TAU*i/3
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for j in 17:
			var t := j/16.0
			var ray := Vector2.from_angle(a+t*1.87)
			outer.append(ray*(22+25*t+11*sin(t*PI)))
			inner.append(ray*(12+35*t*t))
		inner.reverse()
		var shape := outer+inner.slice(1)
		c.draw_colored_polygon(shape,JADE)
		c.draw_polyline(outer,INK,9,true)
		c.draw_polyline(outer,BONE,5,true)
		c.draw_polyline(inner,INK,6,true)
		c.draw_polyline(inner,GOLD,2,true)
		c.draw_arc(Vector2.ZERO,26,a+0.48,a+1.2,12,SEA,3,true)
	hub(c,20)
	c.draw_set_transform(Vector2(384,128),0,Vector2(2,2))
	for i in 5:
		feather(c,Vector2.LEFT.rotated(-0.31+i*0.35)*(56-abs(i-2)*6),10)
	hub(c,12)
	c.draw_set_transform(Vector2(640,128),0,Vector2(2,2))
	feather(c,Vector2(-42,-31),10)
	feather(c,Vector2(-15,-47),9)
	var rim := PackedVector2Array([Vector2(-12,2),Vector2(2,-11),Vector2(38,16),Vector2(46,34),Vector2(27,19),Vector2(-12,2)])
	c.draw_colored_polygon(rim.slice(0,5),BRASS)
	c.draw_polyline(rim,INK,5,true)
	c.draw_polyline(rim,GOLD,2,true)
	c.draw_line(Vector2.ZERO,Vector2(38,16),BONE,3,true)
	hub(c,9)

func stamp(c,p: Vector2,size: float,index: int) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(index*256,0,256,256))

func gear(c,col: int) -> void:
	var b = c.h.enemy.apex
	if b.parts.horn:
		stamp(c,HEAD[col],103,2)
	if b.parts.tail:
		stamp(c,TIP[col],127,1)
	if b.parts.plate and not b.disc.blades:
		stamp(c,FLANK[col],110,0)

func warning(c,h) -> void:
	var e = h.enemy
	var d = e.apex.disc
	if not d.ends or d.reflected:
		return
	var r: float = e.cfg.attack.radius
	var color := SEA if d.inbound else GOLD
	c.draw_set_transform(c.screen(d.origin),0,Vector2(1,c.projection))
	for endpoint in d.ends:
		var v: Vector2 = endpoint-d.origin
		if v.length_squared()<1:
			continue
		var axis := v.normalized()
		var side := axis.orthogonal()
		c.draw_line(Vector2.ZERO,v,Color("9a193864"),r*2)
		for s in [-1,1]:
			var offset: Vector2 = side*r*s
			c.draw_line(offset,v+offset,INK,7,true)
			c.draw_line(offset,v+offset,color,3,true)
		c.draw_circle(v,r,Color("56143680"))
		c.draw_arc(v,r,0,TAU,36,INK,7,true)
		c.draw_arc(v,r,0,TAU,36,color,3,true)
		if e.mode=="windup":
			c.draw_arc(v,r-10,-PI/2,TAU*(1.0-float(e.left)/e.cfg.attack.windup)-PI/2,32,BONE,5,true)
		var forward := -axis if d.inbound else axis
		for j in int(v.length()/94):
			var p := axis*(53+j*94)
			var arrow := PackedVector2Array([p+side*13,p+forward*15,p-side*13])
			c.draw_polyline(arrow,INK,9,true)
			c.draw_polyline(arrow,color,4,true)
	c.draw_set_transform(Vector2.ZERO)

func air(c,h) -> void:
	var d = h.enemy.apex.disc
	for i in d.blades.size():
		var ground: Vector2 = c.screen(d.blades[i])
		c.draw_set_transform(ground,0,Vector2(1,0.36))
		c.draw_circle(Vector2.ZERO,27,Color("18062280"))
		c.draw_set_transform(Vector2.ZERO)
		var p := ground-Vector2(0,34)
		var axis: Vector2 = d.origin.direction_to(d.ends[i])
		if d.reflected:
			axis = d.blades[i].direction_to(h.enemy.pos)
		elif d.inbound:
			axis = -axis
		var ink := SEA if d.reflected else GOLD
		c.draw_line(p,p-axis*69,Color(ink,0.53),12,true)
		c.air.haze(c,p,Vector2(57,57),Color(ink,0.78))
		c.draw_set_transform(p,h.ticks*0.34)
		stamp(c,Vector2.ZERO,98,0)
		c.draw_set_transform(Vector2.ZERO)
