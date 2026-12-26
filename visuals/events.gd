extends RefCounted
const INK := Color("25151f")
const GOLD := Color("ffcc61")
const BONE := Color("fff0c4")

func ground(c,h) -> void:
	var task = h.challenge
	match task.cfg.fight:
		"bonfire":
			fire(c,h,task)
		"stampede":
			for lane in task.lanes:
				if h.ticks < lane.start:
					warning(c,h,lane)
				else:
					tracks(c,h,lane)

func fire(c,h,task) -> void:
	var center: Vector2 = c.screen(h.center)
	var hot: bool = h.pos.distance_to(h.center) > task.radius
	for actor in h.foes:
		if actor.hp > 0 and actor.pos.distance_to(h.center) < task.cfg.core and not actor.buried() and actor.mode != "leap":
			hot = true
	var t: float = h.ticks*0.09
	var glow := Color("ff6642") if hot else GOLD
	var rad: float = task.radius
	c.air.haze(c,center,Vector2(rad*1.3,rad*1.3*c.projection),Color(glow,0.45))
	c.draw_set_transform(center,0,Vector2(1,c.projection))
	c.draw_arc(Vector2.ZERO,rad,0,TAU,96,INK,9,true)
	c.draw_arc(Vector2.ZERO,rad,0,TAU,96,glow,5,true)
	c.draw_arc(Vector2.ZERO,task.cfg.core,0,TAU,54,INK,5,true)
	c.draw_arc(Vector2.ZERO,task.cfg.core,0,TAU*task.fuel/task.cfg.fuel,54,BONE,3,true)
	for i in 24:
		var v := Vector2.from_angle(i*TAU/24)
		var tip := v*(rad-21)
		var p := v*(rad-6)
		c.draw_colored_polygon(PackedVector2Array([p-v.orthogonal()*4,tip,p+v.orthogonal()*4]),glow)
	c.draw_set_transform(Vector2.ZERO)
	c.air.haze(c,center+Vector2.UP*31,Vector2(84,97),Color("ff641eae"))
	for i in 11:
		var p := center+Vector2.from_angle(i*TAU/11)*Vector2(39,21)
		c.draw_circle(p,11,INK)
		c.draw_circle(p+Vector2.UP*3,8,Color("946045"))
		c.draw_arc(p,8,PI,TAU,7,GOLD,2,true)
	for side in [-1,1]:
		var start := center+Vector2(-39,side*14)
		var end := center+Vector2(39,-side*14)
		c.draw_line(start,end,INK,15,true)
		c.draw_line(start,end,Color("b04a26"),9,true)
	for i in 6:
		var p := center+Vector2(17*sin(i*3.4),-5)
		var tip := p+Vector2(14*sin(t+i),-71+14*sin(t*1.4+i*3)+i*5)
		var ink := Color("ff621c") if i < 3 else (GOLD if i < 5 else BONE)
		c.draw_circle(p+Vector2.UP*12,17,ink)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-17,-14),tip,p+Vector2(17,-14)]),ink)
		c.draw_circle(tip+Vector2(10*sin(i+t),-fposmod(t*4+i*9,45)),2.4,GOLD)

func warning(c,h,lane: Dictionary) -> void:
	var w: float = h.challenge.cfg.width
	var t := 1.0-float(lane.start-h.ticks)/float(h.challenge.cfg.warning)
	var center: Vector2 = c.screen(Vector2(h.center.x,lane.y))
	c.draw_set_transform(center,0,Vector2(lane.dir,c.projection))
	c.draw_rect(Rect2(-810,-w,1620,w*2),Color(0.58,0.1,0.05,0.19+t*0.35))
	for side in [-1,1]:
		var y: float = side*w
		c.draw_line(Vector2(-810,y),Vector2(810,y),INK,9,true)
		c.draw_line(Vector2(-810,y),Vector2(810,y),GOLD,4,true)
		c.draw_line(Vector2(-810,y*(1-t)),Vector2(810,y*(1-t)),BONE,2,true)
	var strokes := PackedVector2Array()
	for i in 19:
		var x := -868.0+i*96+fposmod(t*230,96)
		strokes.append(Vector2(x,-31))
		strokes.append(Vector2(x+32,0))
		strokes.append(Vector2(x+32,0))
		strokes.append(Vector2(x,31))
	c.draw_multiline(strokes,INK,11,true)
	c.draw_multiline(strokes,BONE,5,true)
	c.draw_set_transform(Vector2.ZERO)

func tracks(c,h,lane: Dictionary) -> void:
	var width: float = h.challenge.cfg.width
	var depth: float = h.challenge.cfg.depth
	c.draw_set_transform(c.screen(Vector2(lane.x,lane.y)),0,Vector2(lane.dir,c.projection))
	for sign_y in [-1,1]:
		var y: float = sign_y*width
		var tip := Vector2(depth,y)
		var edge := PackedVector2Array([Vector2(-depth,y),tip,tip-Vector2(0,sign_y*24)])
		c.draw_polyline(edge,INK,8,true)
		c.draw_polyline(edge,GOLD,4,true)
		c.draw_dashed_line(tip,Vector2(1640,y),Color("ffdd8cb0"),3,27,true,true)
	c.draw_line(Vector2(depth,-width),Vector2(depth,width),Color("fff3d798"),3,true)
	c.draw_set_transform(Vector2.ZERO)

func crossing(c,h,front: bool) -> void:
	for lane in h.challenge.lanes:
		if h.ticks < lane.start or (lane.y > h.pos.y) != front:
			continue
		var p: Vector2 = c.screen(Vector2(lane.x,lane.y))
		var flip: bool = lane.dir < 0
		var pose := 1+int(h.ticks/5)%2
		for j in 5:
			var dust := p-Vector2(lane.dir*(60+j*27),j*6)
			c.air.haze(c,dust,Vector2(56,37),Color("f9b268ad"))
		c.shadow(6,pose,p,flip,162)
		c.cell(6,pose,p,flip,162,Color("ffcf99") if not front else Color("ffcf99cf"))
		c.draw_arc(p,44,0,PI,22,INK,7,true)
		c.draw_arc(p,44,0,PI,22,GOLD,3,true)
