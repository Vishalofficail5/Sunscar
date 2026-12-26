extends RefCounted
## Stamps share a texture and draw consecutively so the 2D renderer can batch them.
const INK := Color("351725")
const OCHRE := Color("ffa745")
const BONE := Color("fff1c2")
const SEA := Color("82f3d6")
var prints: Array = []
var scars: Array = []
var broken: Array[Vector2] = []
var last := -1
var step := 0
var spear := preload("res://visuals/spear.gd").new()

func stamp(queue: Array, p: Vector2, size: Vector2, ink: Color) -> void:
	if queue.size() >= 192:
		queue.pop_front()
	queue.append([Rect2(p-size,size*2),ink])

func advance(c, h, hero, rival) -> void:
	if last == h.ticks or h.training:
		return
	last = h.ticks
	if hero.footfall:
		step = 1-step
		var p: Vector2 = c.screen(h.pos)+Vector2(0,step*9-4)
		stamp(prints,p,Vector2(9,5),Color("78351d91"))
	if rival.footfall and h.enemy.mode != "leap":
		var p: Vector2 = c.screen(h.enemy.pos)
		for i in 3:
			stamp(prints,p+Vector2(5,i*5-5),Vector2(11,4),Color("6e321989"))
		stamp(prints,p+Vector2(-4,1),Vector2(12,9),Color("75311485"))
	if h.markers.has("slam") or h.markers.has("pin"):
		var radial: Vector2 = (h.enemy.pos-h.center)/h.bounds
		var index := roundi(radial.angle()*24/TAU)
		var rim: Vector2 = h.center+Vector2.from_angle(index*TAU/24)*h.bounds
		if not broken.has(rim):
			broken.append(rim)
			for j in 3:
				var p: Vector2 = c.screen(rim)+Vector2.from_angle(2.1*j)*Vector2(31,17)
				for k in 8:
					var q := p+Vector2.from_angle(j*2.4)*k*2.5
					var r := Vector2(6,5) if k in [0,7] else Vector2(4,3)
					stamp(scars,q+Vector2.DOWN*2,r*1.25,INK)
					stamp(scars,q,r,BONE)
	if h.markers.has("land") or h.markers.has("slam") or h.markers.has("pit") or h.markers.has("pin") or h.markers.has("execute") or h.markers.has("returned"):
		var p: Vector2 = c.screen(h.markers.get("land",h.enemy.pos))
		stamp(scars,p,Vector2(78,49),Color("5d271ebf"))
		for i in 11:
			var a := Vector2.from_angle(i*2.4)*Vector2(52,34)*(0.5+0.05*i)
			var chip := Vector2(3+i%6,2+i%3)
			stamp(scars,p+a+Vector2.DOWN*2,chip*1.5,Color("592623ca"))
			stamp(scars,p+a,chip,BONE if i%3 else Color("c25c2b"))
	if h.markers.has("impact") and h.markers.impact.weight > 0.7:
		stamp(scars,c.screen(h.markers.impact.point),Vector2(40,25),Color("a04424a0"))

func ground(c, h) -> void:
	for batch in [prints,scars]:
		for piece in batch:
			c.draw_texture_rect(c.art.falloff,piece[0],false,piece[1])
	if h.training:
		return
	for i in 24:
		var radial := Vector2.from_angle(i*TAU/24)
		var rim: Vector2 = h.center+radial*h.bounds
		var size := 1.0-smoothstep(195,370,minf(rim.distance_to(h.pos),rim.distance_to(h.enemy.pos)))
		if rim in broken or size < 0.1:
			continue
		var p: Vector2 = c.screen(rim)
		var out := (radial*Vector2(1,0.68)).normalized()
		c.draw_set_transform(p,out.angle(),Vector2.ONE*size)
		c.draw_texture_rect_region(c.hazards,Rect2(-88,-88,176,176),Rect2(316,40,176,176))
		c.draw_set_transform(Vector2.ZERO)
	for pit in h.advanced.pits:
		var center: Vector2 = c.screen(pit)
		c.draw_texture_rect_region(c.hazards,Rect2(center-Vector2(150,128),Vector2(300,256)),Rect2(0,0,300,256))
		for i in 3:
			var k := fposmod(c.air.t*0.6+i*0.39,1.0)
			c.air.haze(c,center+Vector2.from_angle(2.3*i)*Vector2(29,20),Vector2(11,5)*k,Color(1,0.82,0.53,1-k))
	if h.advanced.burst:
		c.air.haze(c,c.screen(h.pos),Vector2(97,52),Color("ff6222cf"))
		for i in 6:
			var a: float = h.ticks*0.05+i*TAU/6
			var p: Vector2 = c.screen(h.pos)+Vector2.from_angle(a)*Vector2(37,21)
			c.draw_line(p,p+Vector2(3,-10-7*sin(a*3)),BONE,3,true)
	for actor in h.foes:
		if actor.hp > 0:
			footprint(c,actor)

func footprint(c, e) -> void:
	if e.cfg.has("armor") and not e.broken and e.mode not in ["stagger","stunned","pinned","carrying"]:
		var half := deg_to_rad(e.cfg.armor.arc*0.5)
		var a: float = e.face.angle()
		c.draw_set_transform(c.screen(e.pos),0,Vector2(1,c.projection))
		c.draw_arc(Vector2.ZERO,80,a-half,a+half,28,INK,9,true)
		c.draw_arc(Vector2.ZERO,80,a-half,a+half,28,BONE,5,true)
		for i in 5:
			var v := Vector2.from_angle(a-half+i*half/2)
			c.draw_line(v*77,v*86,INK,3,true)
		c.draw_set_transform(Vector2.ZERO)
	if e.mode in ["windup","leap","rush"] and e.cfg.attack.kind not in ["flare","quake","snare","bolt","disc","wave","tide","orbit","fuse"]:
		signal_attack(c,e,e.cfg.attack)

# Bake static geometry once while the title is showing. Reuse the atlas on retry.
class Paint extends Node2D:
	var air
	var projection: float

func cache(c, radius: float) -> Texture2D:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(512,256)
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := Paint.new()
	canvas.set_meta("painter",self)
	canvas.air = c.air
	canvas.projection = c.projection
	canvas.draw.connect(paint.bind(canvas,radius))
	viewport.add_child(canvas)
	c.add_child(viewport)
	return viewport.get_texture()

func paint(canvas: Paint, radius: float) -> void:
	tar(canvas,Vector2(150,128),radius)
	canvas.draw_set_transform(Vector2(404,128))
	canvas.air.haze(canvas,Vector2(18,0),Vector2(68,52),Color("733320cf"))
	tusk(canvas,Vector2(16,-13),Vector2(-1,0.2),34)
	tusk(canvas,Vector2(16,13),Vector2(-1,-0.2),43)
	for i in 3:
		var p := Vector2(24,16*(i-1))
		var shape := PackedVector2Array([p+Vector2(-11,-6),p+Vector2(-4,-12),p+Vector2(12,-6),p+Vector2(10,7),p+Vector2(-6,11),p+Vector2(-12,4)])
		canvas.draw_colored_polygon(shape,Color("874328"))
		canvas.draw_colored_polygon(shape.slice(0,4),Color("e69248"))
		canvas.draw_line(shape[1],shape[2],Color("ffca6b"),1.8,true)
	canvas.draw_set_transform(Vector2.ZERO)

func tusk(c, p: Vector2, dir: Vector2, size: float) -> void:
	var side := dir.orthogonal()*size*0.19
	var tip := p+dir*size+side*0.48
	var bend := p+dir*size*0.43
	var edge := PackedVector2Array([p-side,bend-side*0.63,tip,bend+side*0.72,p+side,p-side])
	c.draw_polyline(edge,INK,4,true)
	c.draw_colored_polygon(edge.slice(0,5),Color("f2c079"))
	c.draw_colored_polygon(PackedVector2Array([p,bend,tip,bend+side*0.72,p+side]),Color("fff3bd"))
	c.draw_line(p-side,p+side,Color("80402b"),5,true)

func tar(c, p: Vector2, r: float) -> void:
	c.air.haze(c,p,Vector2(132,89),Color("77301bc5"))
	c.draw_set_transform(p,0,Vector2(1,c.projection))
	for i in 4:
		var edge := PackedVector2Array()
		for j in 44:
			var a := j*TAU/44
			edge.append(Vector2.from_angle(a)*(r+8-i*5+sin(a*7)*3+cos(a*13)*2))
		c.draw_colored_polygon(edge,[Color("b65b29"),Color("fad078"),Color("602733"),Color("321f2b")][i])
	c.air.haze(c,Vector2(-16,-21),Vector2(55,33),Color("9a575c90"))
	for j in 18:
		var v := Vector2.from_angle(j*2.4)*(20+j*2)
		var span := Vector2(2+3*sin(j*1.7),0.5)
		c.draw_line(v-span,v+span,Color("d7956780"),1.4,true)
	for i in 6:
		var a := i*2.4
		var v := Vector2.from_angle(a)*(21+i*5)
		var k := fposmod(c.air.t*0.4+i*0.43,1.0)
		c.draw_arc(v,4+k*10,0.25,5.2,16,Color(0.99,0.59,0.28,1-k),2,true)
		c.draw_line(v-Vector2(3,3),v+Vector2(4,-4),Color("c78c78"),1.6,true)
	for i in 19:
		var a := i*TAU/19+0.23
		var v := Vector2.from_angle(a)
		var p1 := v*(r+4+sin(i*2.3)*6)
		var s := (6.0+cos(i*4.3)*4)*v
		var t := s.orthogonal()*1.2
		c.draw_colored_polygon(PackedVector2Array([p1-s,p1-t,p1+s,p1+t]),Color("944225"))
		c.draw_colored_polygon(PackedVector2Array([p1-t,p1+s,p1+t*0.63,p1]),Color("efad56"))
		if i in [10,12,13]:
			tusk(c,p1,Vector2(0.3,-1).rotated(i*0.26-3.1),27 if i == 12 else 19)
	c.draw_set_transform(Vector2.ZERO)

func signal_attack(c, e, attack: Dictionary) -> void:
	var r: float = attack.radius
	var pct: float = 1.0-float(e.left)/e.windup() if e.mode == "windup" else 1.0
	var color := Color(0.73,0.08,0.02,0.24+0.22*pct)
	if attack.kind == "charge":
		c.draw_set_transform(c.screen(e.pos),0,Vector2(1,c.projection))
		var end: Vector2 = e.target-e.pos
		var side: Vector2 = e.face.orthogonal()*r
		if end.length()>1:
			c.draw_colored_polygon(PackedVector2Array([-side,side,end+side,end-side]),color)
			for edge in [side,-side]:
				c.draw_line(edge,end+edge,INK,6,true)
				c.draw_line(edge,end+edge,BONE,2,true)
			for j in int(end.length()/77):
				var tip: Vector2 = e.face*(j*77+57)
				var root: Vector2 = tip-e.face*20
				c.draw_polyline(PackedVector2Array([root-side*0.35,tip,root+side*0.35]),BONE,4,true)
		c.draw_circle(end,r,color)
		c.draw_arc(end,r,0,TAU,42,BONE,3,true)
	else:
		c.draw_set_transform(c.screen(e.target),0,Vector2(1,c.projection))
		c.draw_circle(Vector2.ZERO,r,color)
		c.draw_arc(Vector2.ZERO,r,0,TAU,50,INK,7,true)
		c.draw_arc(Vector2.ZERO,r,0,TAU,50,BONE,3,true)
		c.draw_arc(Vector2.ZERO,maxf(2,r*pct),0,TAU,50,BONE,4,true)
		for j in 8:
			var ray := Vector2.from_angle(j*TAU/8)
			c.draw_line(ray*(r-20),ray*(r-7),INK,4,true)
	c.draw_set_transform(Vector2.ZERO)

func loose_spear(c,h) -> void:
	var a = h.advanced
	if a.weapon == "held":
		return
	var p: Vector2 = c.screen(a.point)
	var dir: Vector2 = (a.heading*Vector2(1,c.projection)).normalized()
	if a.weapon == "ground":
		c.air.haze(c,p,Vector2(52,23),Color("54202cbf"))
		c.draw_arc(p,24,0,TAU,28,INK,6,true)
		c.draw_arc(p,24,0,TAU,28,SEA,3,true)
		dir = Vector2(0.42,0.91)
	else:
		p.y -= 58
	c.air.haze(c,p,Vector2(30,30),Color("88ffdcce"))
	spear.place(p-dir*125,p+dir*9,177)
	spear.draw_part(c,0,1,Color.WHITE)
