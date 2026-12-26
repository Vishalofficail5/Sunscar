extends RefCounted
## One cached strip for the crown, fruiting bodies and tail. Anchors in atlas pixels.
const INK := Color("211832")
const VIOLET := Color("673875")
const ACID := Color("cbff51")
const ICE := Color("f6ffd1")
const HEAD := [Vector2(223,61),Vector2(228,78),Vector2(223,76),Vector2(222,44)]
const SIDE := [Vector2(154,92),Vector2(159,96),Vector2(155,94),Vector2(157,79)]
const TAIL := [Vector2(37,91),Vector2(38,91),Vector2(33,90),Vector2(32,67)]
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

func barb(c,p: Vector2,tip: Vector2,width: float) -> void:
	var side := (tip-p).normalized().orthogonal()*width
	var ridge := p.lerp(tip,0.53)+side*0.76
	var outline := PackedVector2Array([p-side,p+side,ridge,tip,p-side])
	c.draw_colored_polygon(outline.slice(0,4),VIOLET)
	c.draw_colored_polygon(PackedVector2Array([p,ridge,tip,p-side]),Color("56237e"))
	c.draw_polyline(outline,INK,3.6,true)
	c.draw_line(p+side*0.6,ridge,Color("b477b4"),3,true)
	c.draw_polyline(PackedVector2Array([p+side,ridge,tip]),Color("f8c6e7"),1.25,true)
	c.draw_line(p,tip,Color("b4d75c"),1.5,true)
	for t in [0.18,0.35,0.52]:
		var v := p.lerp(tip,t)
		c.draw_line(v,v-side*(1.0-t)*0.86,Color("381d50"),1.8,true)

func pearl(c,p: Vector2,r: float) -> void:
	c.draw_circle(p,r+2,INK)
	c.draw_circle(p,r,VIOLET)
	c.draw_arc(p,r-1,3.2,5.38,16,Color("bb80bd"),2,true)
	c.draw_arc(p,r-3,0.3,2.5,13,Color("3a1945"),3,true)
	var q := p-Vector2.ONE*r*0.07
	c.draw_circle(q,r*0.75,Color("251a3d"))
	for i in 10:
		var k := i*0.1
		var v := q-Vector2.ONE*k*r*0.16
		var shine := Color("6da032").lerp(ACID,sqrt(k))
		c.draw_circle(v,r*(0.64-k*0.48),shine)
	c.draw_circle(q-Vector2.ONE*r*0.24,r*0.17,ICE)
	c.draw_circle(q+Vector2(r*0.36,0),1.2,ICE)

func bake(c) -> void:
	c.draw_set_transform(Vector2(128,128),0,Vector2(2,2))
	for i in 4:
		var base := Vector2(i*13-22,3)
		barb(c,base,base+Vector2(i*18-33,-[28,48,45,25][i]),9)
	c.draw_arc(Vector2(0,-31),40,0.89,2.25,18,INK,11,true)
	c.draw_arc(Vector2(0,-31),40,0.89,2.25,18,ACID,3,true)
	pearl(c,Vector2(0,4),9)
	c.draw_set_transform(Vector2(384,128),-0.18,Vector2(1.85,1.85))
	for i in 8:
		var ray := Vector2.from_angle(i*TAU/8+0.15)
		barb(c,ray*19,ray*(39+5*sin(i*7.4)),9)
	pearl(c,Vector2(-15,5),11)
	pearl(c,Vector2(14,10),14)
	pearl(c,Vector2(2,-10),17)
	c.draw_set_transform(Vector2(640,128),0,Vector2(2,2))
	for i in 3:
		barb(c,Vector2(2,0),Vector2(-40+i*19,-13-i*17),11)
	pearl(c,Vector2.ZERO,10)

func gear(c,col: int) -> void:
	var parts = c.h.enemy.apex.parts
	if parts.horn:
		stamp(c,HEAD[col],0)
	if parts.plate:
		stamp(c,SIDE[col],1)
	if parts.tail:
		stamp(c,TAIL[col],2)

func stamp(c,p: Vector2,index: int) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2(64,64),Vector2(128,128)),Rect2(index*256,0,256,256))

func warning(c,h) -> void:
	var e = h.enemy
	if e.mode != "windup" or e.cfg.attack.kind != "snare":
		return
	var progress := 1.0-float(e.left)/float(e.cfg.attack.windup)
	var r: float = e.cfg.attack.radius
	var edge := ACID if e.left > e.cfg.rise_lead else ICE
	for p in e.apex.snare.pods:
		c.draw_set_transform(c.screen(p),0,Vector2(1,c.projection))
		c.draw_circle(Vector2.ZERO,r,Color("6009798c"))
		c.draw_set_transform(Vector2.ZERO)
	for p in e.apex.snare.pods:
		c.draw_set_transform(c.screen(p),0,Vector2(1,c.projection))
		c.draw_arc(Vector2.ZERO,r,0,TAU,64,INK,13,true)
		c.draw_arc(Vector2.ZERO,r,0,TAU,64,Color("ffcd73"),6,true)
		c.draw_arc(Vector2.ZERO,r-9,-PI/2,TAU*progress-PI/2,64,edge,6,true)
		for i in 16:
			var ray := Vector2.from_angle(i*TAU/16+progress*0.5)
			var side := ray.orthogonal()*8
			var root := ray*r
			c.draw_colored_polygon(PackedVector2Array([root-side,root+side,root-ray*21]),INK)
			c.draw_line(root,root-ray*13,edge,4,true)
		var chain: Vector2 = h.pos-p
		if chain.length_squared() > 1.0:
			c.draw_line(Vector2.ZERO,chain,INK,9,true)
			c.draw_dashed_line(Vector2.ZERO,chain,ACID,4,10)
		pearl(c,Vector2.ZERO,14)
		c.draw_set_transform(Vector2.ZERO)
