extends RefCounted
## Stormglass, coil and fork are cached at double resolution. Coordinates use pose 6.
const INK := Color("091b36")
const DEEP := Color("103c70")
const SEA := Color("1b9ed0")
const SKY := Color("63eaff")
const ICE := Color("ebffff")
const COPPER := Color("a34f18")
const GOLD := Color("ffdc82")
const BROW := [Vector2(215,99),Vector2(213,110),Vector2(206,113),Vector2(202,73)]
const SIDE := [Vector2(124,123),Vector2(123,123),Vector2(117,123),Vector2(122,103)]
const SPUR := [Vector2(47,159),Vector2(43,129),Vector2(42,132),Vector2(38,130)]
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

func prism(c,p: Vector2,axis: Vector2,w: float) -> void:
	var tip := p+axis
	var side := axis.normalized().orthogonal()*w
	var foot := p-axis*0.19
	var l := p+side
	var r := p-side
	var facet := p+axis*0.19
	c.draw_colored_polygon(PackedVector2Array([l,tip,r,foot]),DEEP)
	c.draw_colored_polygon(PackedVector2Array([l,tip,facet]),SEA)
	c.draw_colored_polygon(PackedVector2Array([r,tip,facet]),Color("25548d"))
	c.draw_colored_polygon(PackedVector2Array([l,facet,r,foot]),COPPER)
	c.draw_polyline(PackedVector2Array([l,tip,r,foot,l]),INK,4,true)
	c.draw_polyline(PackedVector2Array([l,tip,r,foot,l]),GOLD,1.6,true)
	c.draw_polyline(PackedVector2Array([l,facet,r]),GOLD,2,true)
	c.draw_line(facet,tip,ICE,2,true)
	c.draw_line(facet.lerp(tip,0.3),tip,SKY,4,true)
	c.draw_line(facet,tip,ICE,1,true)
	c.draw_colored_polygon(PackedVector2Array([l,p,facet]),Color("d39642"))
	c.draw_colored_polygon(PackedVector2Array([r,p,foot]),Color("6c311d"))
	c.draw_line(l,foot,Color("f9c470"),1.2,true)
	for i in 3:
		var f := i*0.16+0.12
		c.draw_line(r.lerp(tip,f),facet.lerp(tip,f*0.79),Color("2c6997"),1,true)

func disc(c,p: Vector2,r: float) -> void:
	for layer in [[1,INK],[0.91,GOLD],[0.85,COPPER],[0.73,INK],[0.64,SEA],[0.5,DEEP]]:
		c.draw_circle(p,r*layer[0],layer[1])
	c.draw_arc(p,r*0.6,2.5,5.6,20,SKY,2,true)
	for i in 8:
		var ray := Vector2.from_angle(i*TAU/8)
		c.draw_line(p+ray*r*0.7,p+ray*r*0.94,GOLD,2,true)
	for i in 13:
		var t := i/13.0
		c.draw_circle(p-Vector2.ONE*r*t*0.11,r*(0.43-0.34*t),Color("196aaf").lerp(SKY,t))
	c.draw_circle(p-Vector2.ONE*r*0.13,r*0.1,ICE)

func bake(c) -> void:
	c.draw_set_transform(Vector2(256,360),0,Vector2(2,2))
	for i in range(-2,3):
		var ray := Vector2.UP.rotated(i*0.34)
		prism(c,ray*57,ray*(57-abs(i)*7),13)
	c.draw_set_transform(Vector2(640,128),0,Vector2(2,2))
	for i in 6:
		var ray := Vector2.from_angle(i*TAU/6)
		prism(c,ray*26,ray*15,8)
	disc(c,Vector2.ZERO,28)
	c.draw_set_transform(Vector2(896,128),0,Vector2(2,2))
	prism(c,Vector2(-6,0),Vector2(-40,-21),12)
	prism(c,Vector2(3,-5),Vector2(-21,-38),10)
	disc(c,Vector2.ZERO,14)
	c.draw_set_transform(Vector2(640,384),0,Vector2(2,2))
	prism(c,Vector2(0,-9),Vector2(11,-47),13)
	prism(c,Vector2(-10,0),Vector2(-36,-26),10)
	disc(c,Vector2.ZERO,13)

func crown(c,col: int,death: float) -> void:
	if c.h.enemy.apex.parts.horn and death<0.65:
		var base: Vector2 = BROW[col]-Vector2(28,-8)
		c.draw_texture_rect_region(texture,Rect2(base-Vector2(106,128),Vector2(212,200)),Rect2(0,0,512,512))

func gear(c,col: int) -> void:
	var b = c.h.enemy.apex
	if b.parts.tail:
		stamp(c,SPUR[col],Vector2(768,0))
	if b.parts.horn:
		stamp(c,BROW[col]-Vector2(14,30),Vector2(512,256))
	if b.parts.plate:
		stamp(c,SIDE[col],Vector2(512,0))
		if b.rod.active:
			var t: float = 1.0-float(c.h.enemy.left)/b.rod.duration
			c.draw_arc(SIDE[col],24,-PI/2,TAU*t-PI/2,40,ICE,4,true)

func stamp(c,p: Vector2,src: Vector2) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2(64,64),Vector2(128,128)),Rect2(src,Vector2(256,256)))

func warning(c,h) -> void:
	var e = h.enemy
	var rod = e.apex.rod
	if not rod.active or e.mode!="windup":
		return
	var r: float = rod.radius
	var t: float = 1.0-float(e.left)/rod.duration
	var lit := Color("71ffc9") if rod.inside(h.pos) else SKY
	var center: Vector2 = c.screen(rod.point)
	c.draw_set_transform(center,0,Vector2(1,c.projection))
	c.draw_circle(Vector2.ZERO,r,Color("053568d6"))
	c.draw_arc(Vector2.ZERO,r,0,TAU,48,INK,14,true)
	c.draw_arc(Vector2.ZERO,r,0,TAU,48,lit,7,true)
	c.draw_arc(Vector2.ZERO,r-11,-PI/2,TAU*t-PI/2,48,ICE,6,true)
	for i in 4:
		var axis := Vector2.from_angle(i*PI/2)
		var side := axis.orthogonal()*10
		c.draw_polyline(PackedVector2Array([axis*(r+20)+side,axis*(r+7),axis*(r+20)-side]),INK,10,true)
		c.draw_polyline(PackedVector2Array([axis*(r+20)+side,axis*(r+7),axis*(r+20)-side]),lit,5,true)
	var bolt := PackedVector2Array([Vector2(9,-50),Vector2(-28,5),Vector2(-4,5),Vector2(-13,50),Vector2(29,-9),Vector2(4,-9)])
	c.draw_colored_polygon(bolt,lit)
	c.draw_set_transform(Vector2.ZERO)
	if not rod.inside(h.pos):
		var p: Vector2 = c.screen(h.pos)
		var end := center.move_toward(p,r*0.81)
		c.draw_dashed_line(p,end,INK,8,10)
		c.draw_dashed_line(p,end,ICE,3,10)

func arc(c,h) -> void:
	var rod = h.enemy.apex.rod
	if not rod.flash:
		return
	var start: Vector2 = c.screen(rod.source)
	var end: Vector2 = c.screen(rod.destination)-Vector2(0,75)
	var line := PackedVector2Array()
	for i in 17:
		var p := start.lerp(end,i/16.0)
		if i>0 and i<16:
			p.y += sin(i*42.2+int(h.ticks/3))*24-50*sin(PI*i/16)
		line.append(p)
	var amount: float = float(rod.flash)/rod.cfg.flash
	c.draw_polyline(line,Color(SEA,amount*0.42),18,true)
	c.draw_polyline(line,Color(SKY,amount),8,true)
	c.draw_polyline(line,Color(ICE,amount),3,true)
