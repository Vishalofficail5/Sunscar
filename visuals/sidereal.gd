extends RefCounted
const INK := Color("160e30")
const LILAC := Color("c699ff")
const SEA := Color("46ffdd")
const WHITE := Color("fff9e8")
const GOLD := Color("ffcd79")
const HEAD := [Vector2(257,100),Vector2(256,114),Vector2(249,107),Vector2(246,98)]
const FLANK := [Vector2(153,139),Vector2(152,149),Vector2(151,143),Vector2(148,125)]
const TIP := [Vector2(51,87),Vector2(51,89),Vector2(49,89),Vector2(48,68)]
var texture: Texture2D

func cache(c) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(1024,256)
	page.disable_3d = true
	page.transparent_bg = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(bake.bind(painter))
	page.add_child(painter)
	c.add_child(page)
	texture = page.get_texture()

func stamp(c,p: Vector2,size: float,index: int) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(index*256,0,256,256))

func star(c,p: Vector2,r: float,ink: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(p+Vector2.from_angle(i*PI/4)*r*(0.29 if i%2 else 1.0))
	c.draw_colored_polygon(points,ink)

func bake(c) -> void:
	var p := Vector2(128,128)
	for size in [120,108,86]:
		star(c,p,size,INK if size==120 else (GOLD if size==108 else LILAC))
	c.draw_circle(p,57,INK)
	c.draw_arc(p,52,0,TAU,40,WHITE,6,true)
	star(c,p,47,SEA)
	p.x += 256
	for i in 3:
		var q := p+Vector2(40*i-40,i*11-11)
		star(c,q,69-i*6,INK)
		star(c,q,57-i*6,SEA if i==0 else LILAC)
		star(c,q,33-i*4,WHITE)
	p.x += 256
	for i in 3:
		var q := p+Vector2((i-1)*53,abs(i-1)*15)
		var spike := PackedVector2Array([q+Vector2(-32,25),q+Vector2(53,-101),q+Vector2(27,49),q+Vector2(-32,25)])
		c.draw_colored_polygon(spike,GOLD)
		c.draw_polyline(spike,INK,10,true)
		c.draw_line(q+Vector2(-19,19),q+Vector2(39,-76),WHITE,7,true)
	star(c,p+Vector2(0,28),61,INK)
	star(c,p+Vector2(0,28),48,SEA)
	p.x += 256
	c.draw_circle(p,88,Color("110d30ee"))
	for r in [78,89,103]:
		c.draw_arc(p,r,0,TAU,96,INK,8,true)
		c.draw_arc(p,r,0,TAU,96,LILAC if r!=89 else WHITE,3,true)
	for i in 16:
		var v := Vector2.from_angle(i*TAU/16)
		var q := p+v*103
		var k := 24.0 if i%4==0 else 11.0
		star(c,q,k,INK)
		star(c,q,k*0.78,GOLD if i%4==0 else SEA)
		c.draw_circle(p+v*67,2,WHITE)

func halo(c,col: int,death: float) -> void:
	var b = c.h.enemy.apex
	var p: Vector2 = FLANK[col]-Vector2(15,44)
	stamp(c,p,(205+b.phase*21)*(1.0-death),3)

func gear(c,col: int) -> void:
	var b = c.h.enemy.apex
	if b.parts.horn:
		stamp(c,HEAD[col]-Vector2(18,16),98,2)
	if b.parts.tail:
		stamp(c,TIP[col],126,1)
	if b.parts.plate:
		stamp(c,FLANK[col],103,0)

func warning(c,h) -> void:
	var e = h.enemy
	var o = e.apex.orbit
	if not o.active and not o.flash:
		return
	c.draw_set_transform(c.screen(o.center),0,Vector2(1,c.projection))
	var outside: float = o.radius+o.half
	var inner: float = o.radius-o.half
	var safe: bool = o.inside(h.pos)
	var edge := WHITE if safe else SEA
	c.draw_circle(Vector2.ZERO,inner,Color("44153389"))
	c.draw_arc(Vector2.ZERO,o.radius,0,TAU,96,Color("067e77aa"),2*o.half)
	for r in [inner,outside]:
		c.draw_arc(Vector2.ZERO,r,0,TAU,96,INK,11,true)
		c.draw_arc(Vector2.ZERO,r,0,TAU,96,SEA,6,true)
	var progress: float = 1.0-float(e.left)/o.duration if o.active else 1.0
	c.draw_arc(Vector2.ZERO,outside,-PI/2,TAU*progress-PI/2,96,GOLD,7,true)
	for i in 12:
		var v := Vector2.from_angle(i*TAU/12)
		var p: Vector2 = v*o.radius
		star(c,p,18 if o.flash else 13,INK)
		star(c,p,14 if o.flash else 9,edge)
	c.draw_set_transform(Vector2.ZERO)
