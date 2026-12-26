extends RefCounted
const W = preload("res://ui/widgets.gd")
const DARK := Color("100d19")
const WHITE := Color("fffdf1")
const AMBER := Color("ffdd52")

func edge(c,a: Vector2,b: Vector2) -> void:
	c.draw_line(a,b,DARK,10,true)
	c.draw_line(a,b,WHITE,4,true)

func ring(c,p: Vector2,r: float) -> void:
	c.draw_set_transform(c.screen(p),0,Vector2(1,c.projection))
	c.draw_arc(Vector2.ZERO,r,0,TAU,64,DARK,11,true)
	c.draw_arc(Vector2.ZERO,r,0,TAU,64,WHITE,5,true)
	for i in 12:
		var ray := Vector2.from_angle(TAU*i/12)
		edge(c,ray*(r-17),ray*(r-6))
	c.draw_set_transform(Vector2.ZERO)

func ground(c,h) -> void:
	if h.terrain:
		for strike in h.terrain.strikes:
			ring(c,strike.pos,strike.radius)
	for e in h.foes:
		if e.hp<=0:
			continue
		if e.mode=="bite":
			ring(c,e.target,e.cfg.bite_radius)
		if e.mode=="spit":
			c.draw_set_transform(c.screen(e.pos),0,Vector2(1,c.projection))
			for s in [-1,1]:
				var side: Vector2 = e.face.orthogonal()*e.cfg.shot_radius*s
				edge(c,side,side+e.face*1900)
			c.draw_set_transform(Vector2.ZERO)
		if e.mode not in ["windup","rush","leap"] or not e.cfg.has("attack"):
			continue
		var a: Dictionary = e.cfg.attack
		match a.kind:
			"charge":
				c.draw_set_transform(c.screen(e.pos),0,Vector2(1,c.projection))
				for signum in [-1,1]:
					var side: Vector2 = e.face.orthogonal()*a.radius*signum
					edge(c,side,e.target-e.pos+side)
				c.draw_set_transform(Vector2.ZERO)
				ring(c,e.target,a.radius)
			"pounce","erupt","sweep","gore","combo":
				ring(c,e.target,a.radius)
			"flare":
				for p in e.apex.spots:
					ring(c,p,a.radius)
			"orbit":
				var band = e.apex.orbit
				ring(c,band.center,band.radius+band.half)
				ring(c,band.center,band.radius-band.half)

func response(e) -> String:
	if e.mode=="spit" or e.mode=="windup" and e.cfg.attack.kind=="disc":
		return "REFLECT"
	if e.mode=="windup":
		match e.cfg.attack.kind:
			"quake": return "PARRY"
			"flare","snare","bolt","wave","tide","fuse","orbit": return "MOVE"
	return "PARRY"

func notices(c,h) -> void:
	var taken: Array[Rect2] = []
	for e in h.foes:
		if e.mode not in ["bite","spit","windup"] or e.hp<=0:
			continue
		var word := "DODGE" if c.course and c.course.lesson.id=="dodge" else response(e)
		var p: Vector2 = c.screen(e.pos)-Vector2(0,e.cfg.size*0.78+21)
		var bounds := Rect2(c.to_local(Vector2(82,193)),Vector2(1436,521)/c.scale)
		p = p.clamp(bounds.position,bounds.end)
		var box := Rect2(p-Vector2(69,19),Vector2(138,38))
		for other in taken:
			if box.intersects(other):
				box.position.y += 42
		if box.end.y>bounds.end.y+24:
			continue
		taken.append(box)
		var ink := WHITE if c.contrast else (AMBER if word=="MOVE" else W.SEA)
		W.Ornament.plaque(c,box,DARK,ink,9)
		var center := box.position+Vector2(21,18)
		if word=="PARRY":
			c.draw_polyline(PackedVector2Array([center+Vector2(0,-10),center+Vector2(10,0),center+Vector2(0,10),center-Vector2(10,0),center-Vector2(0,10)]),ink,3,true)
		elif word=="REFLECT":
			c.draw_arc(center,9,0,TAU,22,ink,3,true)
			c.draw_circle(center,3,ink)
		else:
			for x in [-6,3]:
				var pt := center+Vector2(x,0)
				c.draw_polyline(PackedVector2Array([pt+Vector2(-3,-8),pt+Vector2(4,0),pt+Vector2(-3,8)]),ink,3,true)
		c.draw_string(ThemeDB.fallback_font,center+Vector2(14,6),word,HORIZONTAL_ALIGNMENT_CENTER,96,18,WHITE)
		var start := box.position+Vector2(8,36)
		c.draw_line(start,start+Vector2(122*(1.0-float(e.left)/maxi(1,e.windup())),0),AMBER,4)
