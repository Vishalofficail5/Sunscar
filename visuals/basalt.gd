extends RefCounted
const INK := Color("1e1121")
const GOLD := Color("ffb541")
const FIRE := Color("ff5036")
const BONE := Color("ffffba")
const HEAD := [Vector2(220,61),Vector2(224,80),Vector2(219,78),Vector2(219,47)]
const SIDE := [Vector2(149,99),Vector2(155,105),Vector2(156,101),Vector2(155,88)]
const TIP := [Vector2(36,91),Vector2(36,93),Vector2(34,89),Vector2(30,66)]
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

func rock(c,p: Vector2,axis: Vector2,w: float) -> void:
	var s := axis.normalized().orthogonal()*w
	var q := p+axis
	var shape := PackedVector2Array([p-s,p+s,q+s*0.5,q-s*0.3,p-s])
	c.draw_colored_polygon(shape.slice(0,4),Color("382c47"))
	c.draw_colored_polygon(PackedVector2Array([p-s,q-s*0.3,p]),Color("812631"))
	c.draw_polyline(shape,INK,5,true)
	c.draw_polyline(shape,GOLD,1.6,true)
	c.draw_line(p,q,FIRE,3,true)
	c.draw_line(p,q,BONE,1,true)

func bake(c) -> void:
	c.draw_set_transform(Vector2(128,128),0,Vector2(2,2))
	for i in 8:
		var axis := Vector2.from_angle(i*PI/4)
		rock(c,axis*24,axis*24,10)
	for pair in [[33,INK],[30,GOLD],[27,INK],[22,FIRE],[17,Color("8f2c38")],[12,GOLD],[7,BONE]]:
		c.draw_circle(Vector2.ZERO,pair[0],pair[1])
	for i in 6:
		var ray := Vector2.from_angle(i*TAU/6)
		c.draw_line(ray*14,ray*27,INK,4,true)
	c.draw_set_transform(Vector2(384,128),0,Vector2(2,2))
	rock(c,Vector2(8,12),Vector2(-18,-45),22)
	rock(c,Vector2(1,-19),Vector2(-41,12),19)
	rock(c,Vector2(-8,-16),Vector2(34,-10),18)
	c.draw_set_transform(Vector2(640,128),0,Vector2(2,2))
	for i in 3:
		rock(c,Vector2(14*i-18,6),Vector2(22*i-25,-34-16*(i%2)),11)
	rock(c,Vector2(-28,2),Vector2(54,4),9)

func stamp(c,p: Vector2,size: float,index: int) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(index*256,0,256,256))

func gear(c,col: int) -> void:
	var b = c.h.enemy.apex
	if b.parts.horn:
		stamp(c,HEAD[col],114,2)
	if b.parts.tail:
		stamp(c,TIP[col],108,1)
	if b.parts.plate:
		stamp(c,SIDE[col],111,0)

func warning(c,h) -> void:
	var e = h.enemy
	var f = e.apex.fuse
	for i in f.marks.size():
		var r: float = f.radius
		var locked: bool = i==1 or f.locked
		var tint := FIRE if locked else Color("56f2ff")
		c.draw_set_transform(c.screen(f.marks[i]),0,Vector2(1,c.projection))
		c.draw_circle(Vector2.ZERO,r,Color("fff8989a") if f.flash else Color("6a152982"))
		c.draw_arc(Vector2.ZERO,r,0,TAU,56,INK,13,true)
		c.draw_arc(Vector2.ZERO,r,0,TAU,56,tint,7,true)
		if not f.flash:
			var scale: float = e.cfg.attack.freeze if f.locked else e.cfg.attack.windup-e.cfg.attack.freeze
			var left: float = e.left if f.locked else e.left-e.cfg.attack.freeze
			c.draw_arc(Vector2.ZERO,r-11,-PI/2,TAU*(1-left/scale)-PI/2,56,BONE,5,true)
		for j in 8:
			var axis := Vector2.from_angle(j*TAU/8+(0.0 if locked else h.ticks*0.015))
			var s := axis.orthogonal()*12
			var p := axis*r
			c.draw_colored_polygon(PackedVector2Array([p+s,p-s,p-axis*24]),INK)
			c.draw_line(p,p-axis*14,tint,5,true)
		c.draw_set_transform(Vector2.ZERO)
