extends RefCounted
const Motion = preload("res://visuals/motion.gd")
const INK := Color("301622")
const GOLD := Color("ffd66a")
const MINT := Color("64ffdb")
const FIRE := Color("ff593f")
const VIOLET := Color("ed9bff")
var tracks := {}

func preview(c) -> void:
	var points := [Vector2(1310,666),Vector2(1120,369),Vector2(1420,310),Vector2(1490,482)]
	var sizes := [354,210,224,172]
	for i in [1,2,0,3]:
		if i >= c.h.foes.size():
			continue
		var e = c.h.foes[i]
		var foot: Vector2 = points[i]
		var size: int = sizes[i]
		var fin: bool = e.cfg.get("art") == "fin"
		c.shadow(e.cfg.pose,3,foot,true,size)
		if fin:
			fins(c,foot,true,size/161.0)
		c.cell(e.cfg.pose,3,foot,true,size,Color("75ecde") if fin else Color.WHITE)

func sample(c) -> void:
	for actor in c.h.foes:
		if not tracks.has(actor):
			tracks[actor] = Motion.new(true,c.cfg,c.projection)
		var track: Motion = tracks[actor]
		track.sample(c.h,c.screen(actor.pos),actor)
		if actor.cfg.has("crest") and actor.flash <= 0:
			track.tint *= Color(actor.cfg.tint)
		if actor.cfg.has("tape"):
			track.tint = Color("8acfffcd")
			track.col = 2 if track.contact else (1 if actor.mode == "windup" else 0)
		elif actor.cfg.get("art") == "corrupt":
			track.tint = Color("ff7bcc") if actor.mode != "evade" else Color("c89aff88")
			track.col = 2 if track.contact or actor.mode == "parry" else (1 if actor.mode == "windup" else 0)
		elif actor.cfg.get("art") == "fin":
			track.tint = Color("75ecde")
		elif actor.rage:
			track.tint = Color("ff9589")
		elif actor.cfg.get("grazer",false):
			track.tint = Color("ffc992")

func ground(c, covered: Array) -> void:
	var h = c.h
	for drop in h.ecology.trails:
		var p: Vector2 = c.screen(drop.pos)
		c.draw_circle(p,7,Color("861932ac"))
		c.draw_circle(p+Vector2(8,-4),3,Color("c02226ce"))
	for actor in h.foes:
		if actor.hp <= 0:
			continue
		if actor.mode in ["windup","bite","leap","rush"]:
			covered.append(c.screen(actor.target))
		if actor.buried():
			sand(c,actor)
			continue
		var p: Vector2 = c.screen(actor.pos)
		covered.append(p)
		var t: Motion = tracks[actor]
		c.shadow(t.row,t.col,p,t.flip,actor.cfg.size)
		if not h.result:
			c.warning(actor)
		if actor.mode == "parry" or actor.guard:
			c.draw_set_transform(p,0,Vector2(1,c.projection))
			c.draw_arc(Vector2.ZERO,84,0,TAU,42,INK,9,true)
			c.draw_arc(Vector2.ZERO,84,0,TAU,42,VIOLET,5,true)
			c.draw_set_transform(Vector2.ZERO)
	for blast in h.ecology.blasts:
		var b: Dictionary = h.ecology.rules.elite.blast
		var r: float = b.radius
		c.draw_set_transform(c.screen(blast.pos),0,Vector2(1,c.projection))
		c.draw_circle(Vector2.ZERO,r,Color("bd121780"))
		c.draw_arc(Vector2.ZERO,r,0,TAU,56,INK,9,true)
		c.draw_arc(Vector2.ZERO,r,0,TAU,56,GOLD,4,true)
		c.draw_arc(Vector2.ZERO,maxf(2,r*(1-blast.left/b.delay)),0,TAU,56,Color.WHITE,5,true)
		c.draw_set_transform(Vector2.ZERO)
		label(c,c.screen(blast.pos),"BLAST",GOLD)

func sand(c, actor) -> void:
	var p: Vector2 = c.screen(actor.target)
	var t: float = 1.0-float(actor.left)/actor.windup()
	for j in 10:
		var ray := Vector2.from_angle(j*2.4)
		var offset := ray*Vector2(60,39)*(1.0-t*0.63)
		var tip: Vector2 = p+offset
		c.draw_line(tip,tip+ray*20,INK,4,true)
		c.draw_line(tip+ray*20,tip+ray*27+ray.orthogonal()*9,INK,3,true)
		c.air.haze(c,tip,Vector2(29,23),Color("ffdf9297"))
	label(c,p+Vector2(0,109 if p.y < 640 else -145),"ERUPTION",GOLD)

func draw(c) -> void:
	var order := []
	for actor in c.h.foes:
		if actor.hp > 0 and not actor.buried():
			order.append(actor)
	order.sort_custom(func(a,b): return a.pos.y < b.pos.y)
	var drawn := false
	for actor in order:
		if not drawn and actor.pos.y > c.h.pos.y:
			c.hunter()
			drawn = true
		var foot: Vector2 = c.screen(actor.pos)
		if actor.cfg.get("art") == "fin":
			fins(c,foot,tracks[actor].flip)
		var track: Motion = tracks[actor]
		var alpha := track.tint.a
		if drawn and absf(foot.x-c.h.pos.x) < actor.cfg.body and actor.pos.y-c.h.pos.y < 145:
			track.tint.a *= 0.53
		if actor.cfg.has("crest"):
			plumage(c,actor,track,foot)
		c.draw_beast(actor,track)
		track.tint.a = alpha
		if c.h.terrain and actor.cfg.get("art") == "fin" and c.h.terrain.wet(actor.pos):
			c.air.haze(c,foot+Vector2.UP*20,Vector2(93,49),Color("137d84ef"))
			c.draw_set_transform(foot+Vector2.UP*18,0,Vector2(1,c.projection))
			c.draw_arc(Vector2.ZERO,70,0.05,PI,24,Color("c0fff2bc"),3,true)
			c.draw_set_transform(Vector2.ZERO)
	if not drawn:
		c.hunter()
	for actor in order:
		meter(c,actor)

func plumage(c,e,t,foot: Vector2) -> void:
	var key: String = e.cfg.crest
	var col := Color(e.cfg.tint)
	if e.mode == "leap":
		foot.y -= e.lift()
	c.draw_set_transform(foot,t.lean,Vector2(-1 if t.flip else 1,1)*e.cfg.size/140.0)
	var back := Vector2(-12,-48)
	match key:
		"ribs":
			for i in 4:
				var base := back+Vector2(10*i-16,4)
				c.regions.shard(c,base,Vector2(-14,-20-i*5),Vector2(6,0),col)
		"reef":
			for i in 5:
				var ray := Vector2.UP.rotated(-1.1+i*0.3)
				c.regions.shard(c,back,ray*46,ray.orthogonal()*11,col)
		"kiln":
			for i in 3:
				var p := back+Vector2(i*16-15,0)
				c.draw_circle(p,17,INK)
				c.draw_circle(p,14,Color("a33319"))
				c.draw_arc(p,11,PI,TAU,10,col,5,true)
		"horns":
			for x in [12,32]:
				c.regions.shard(c,Vector2(x,-38),Vector2(23,-51),Vector2(11,0),col)
		"mire":
			c.draw_arc(back,33,PI,TAU,24,INK,8,true)
			c.draw_arc(back,33,PI,TAU,24,col,4,true)
		"wing":
			for i in 5:
				var ray := Vector2(-64,-12-i*13).rotated(0.22*sin(e.left*0.35) if e.mode=="leap" else 0.0)
				c.regions.shard(c,back,ray,Vector2(2,15),col.lerp(GOLD,i*0.18))
		"grove":
			for i in 4:
				var p := back+Vector2(i*14-16,-18-12*(i%2))
				c.draw_line(back,p,INK,7)
				c.draw_circle(p,12,INK)
				c.draw_circle(p,9,col)
				c.draw_circle(p+Vector2(-3,-3),3,Color.WHITE)
		"storm":
			for i in 2:
				var p := back+Vector2(i*22,0)
				var bolt := PackedVector2Array([p,p+Vector2(-22,-26),p+Vector2(-6,-26),p+Vector2(-30,-54)])
				c.draw_polyline(bolt,INK,10,true)
				c.draw_polyline(bolt,col,5,true)
		"sun":
			for i in 9:
				var ray := Vector2.UP.rotated((i-4)*0.34)
				c.regions.shard(c,back,ray*43,ray.orthogonal()*11,col)
		"void":
			for i in 2:
				c.draw_arc(back,36+i*8,0,TAU,36,col,3,true)
			c.draw_circle(back+Vector2.UP*44,7,Color.WHITE)
	c.draw_set_transform(Vector2.ZERO)

func fins(c, foot: Vector2, flip: bool, factor := 1.0) -> void:
	c.draw_set_transform(foot,0,Vector2(-1 if flip else 1,1)*factor)
	for i in 4:
		var base := Vector2(-48+i*22,-49-i*5)
		var top := base+Vector2(-25,-53-i*9)
		var fin := PackedVector2Array([base,top,base+Vector2(34,0),base])
		c.draw_colored_polygon(fin,Color("206c73"))
		c.draw_polyline(fin,INK,6,true)
		c.draw_line(top,base+Vector2(15,-14),Color("83ffdc"),4,true)
		c.draw_line(top,top+Vector2(10,13),GOLD,4,true)
	c.draw_set_transform(Vector2.ZERO)

func label(c, p: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var at := p+Vector2(-90,6)
	c.draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_CENTER,180,18,7,INK)
	c.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_CENTER,180,18,color)

func meter(c,actor) -> void:
	var p: Vector2 = c.screen(actor.pos)+Vector2(0,19)
	if p.y > 729:
		p.y -= actor.cfg.size+29
	var ink := MINT if actor == c.h.enemy else GOLD
	c.draw_rect(Rect2(p-Vector2(46,5),Vector2(92,11)),INK)
	c.draw_rect(Rect2(p-Vector2(43,2),Vector2(86.0*actor.hp/actor.cfg.health,5)),ink)
	var tag := ""
	if actor.mode == "parry":
		tag = "PARRY"
		ink = VIOLET
	elif actor.guard:
		tag = "GUARD"
		ink = VIOLET
	elif actor.mode == "stagger":
		tag = "STAGGER"
	elif actor.scatter:
		tag = "FLEEING"
	elif actor.rage:
		tag = "FRENZY"
		ink = Color("ffab86")
	elif actor.cfg.get("alpha",false):
		tag = "ALPHA"
	elif actor.cfg.get("art") == "corrupt":
		tag = "FALLEN" if actor.cfg.has("tape") else "RIVAL"
		ink = VIOLET
	elif "explosive" in actor.cfg.get("flags",[]):
		tag = "VOLATILE"
	elif not actor.cfg.get("flags",[]).is_empty():
		tag = "ELITE"
	elif actor.cfg.get("grazer",false) and not actor.alert:
		tag = "GRAZER"
	if tag:
		label(c,p+Vector2(0,21),tag,ink)
