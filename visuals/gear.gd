extends RefCounted
const SEA := Color("72ebd4")
const FIRE := Color("fa6326")
const HONEY := Color("ffce7f")
const DARK := Color("301528")

static func animate(t, h, foot: Vector2) -> void:
	var def: Dictionary = h.kit.weapon
	var kind: String = h.kit.ability.kind
	var side := -1.0 if t.flip else 1.0
	var heading: float = t.facing.angle()
	var angle := heading
	var reverse := false
	t.trail = false
	var progress := minf(1.0,float(h.age)/maxi(1,h.duration))
	var bias: float = {"slam":-0.65,"bleed":-0.42,"lob":-1.04,"slash":-0.55}[kind]
	match h.action:
		"spin":
			angle += TAU*(h.age-h.spear.spin.windup)/h.duration
			t.trail = true
		"spear","counter":
			var draw := smoothstep(0.0,1.0,progress)
			angle += side*lerpf(bias,-2.48 if kind != "bleed" else -1.45,draw)
		"recover":
			var speed := smoothstep(0.0,1.0,progress)
			var turn := 0.53 if kind == "slam" else (0.38 if kind == "slash" else -0.04)
			if kind == "bleed":
				turn = -0.87 if h.last_move == h.spear.moves[1] else 0.63
			if kind == "lob":
				turn = -0.22
			angle += side*lerpf(turn,bias,speed)
			t.trail = h.age < t.cfg.trailed_ticks
		"dodge":
			angle += PI+side*0.25
		"execute":
			angle += side*(-1.7 if h.age < h.data.advanced.execute.contact else 0.21)
		_:
			angle += side*bias
			reverse = kind == "bleed"
	if reverse:
		angle += PI+side*0.59
	var ray := Vector2.from_angle(angle)
	ray.y *= 0.83
	var reach: float = def.length*(1.0-def.grip)
	t.tip = t.grip+ray*reach
	var other: Array = t.cast.other[t.row][t.col]
	t.offhand = kind == "bleed" and other[0] > 0
	if t.offhand:
		var local := Vector2((other[0]-156.5)*side,other[1]-t.cast.anchors[t.row][t.col])
		t.second = foot+local.rotated(t.lean)*float(t.cast.hunter_size)/313.0
		var off: float = heading-side*0.51 if reverse else angle+side*2.65
		t.second_tip = t.second+Vector2.from_angle(off)*reach

func draw_weapon(c, grip: Vector2, tip: Vector2, tint: Color) -> void:
	var def: Dictionary = c.h.kit.weapon
	var length := grip.distance_to(tip)/(1.0-float(def.grip))
	c.draw_set_transform(grip,(tip-grip).angle())
	c.draw_texture_rect(c.art[def.art],Rect2(-def.grip*length,-length/6,length,length/3),false,tint)
	c.draw_set_transform(Vector2.ZERO)

func armed(c,t,foot: Vector2) -> void:
	var size: float = c.cfg.cast.hunter_size
	var behind: bool = t.tip.y < t.grip.y-20 and (t.grip.x-foot.x)*(t.tip.x-t.grip.x)<0
	if behind:
		draw_weapon(c,t.grip,t.tip,t.tint)
	if t.offhand:
		draw_weapon(c,t.second,t.second_tip,t.tint)
	c.body(t,foot,size)
	if not behind:
		draw_weapon(c,t.grip,t.tip,t.tint)
		c.weapon.fingers(c,t.grip,t.row,t.col,t.cast[t.hand_slot][t.row][t.col],size,t.lean,t.flip,t.tint)
	if t.offhand:
		c.weapon.fingers(c,t.second,t.row,t.col,t.cast.other[t.row][t.col],size,t.lean,t.flip,t.tint)

func preview(c, foot: Vector2, size: float) -> void:
	var cast: Dictionary = c.cfg.cast
	var def: Dictionary = c.h.kit.weapon
	var origin := Vector2(156.5,cast.anchors[1][0])
	var front: Array = cast.forward_hand
	var back: Array = cast.grips[1][0]
	var a := foot+(Vector2(back[0],back[1])-origin)*size/313
	var b := foot+(Vector2(front[0],front[1])-origin)*size/313
	var reach: float = def.length*(1-def.grip)*size/cast.hunter_size
	var tilt: float = {"braced":-1.21,"crossed":-0.66,"raised":-1.14,"swept":-0.88}[def.stance]
	if def.id == "twins":
		draw_weapon(c,a,a+Vector2.from_angle(2.81)*reach,Color.WHITE)
		c.weapon.fingers(c,a,1,0,back,size,0,false,Color.WHITE)
	draw_weapon(c,b,b+Vector2.from_angle(tilt)*reach,Color.WHITE)
	c.weapon.fingers(c,b,1,0,front,size,0,false,Color.WHITE)

func disk(c, pos: Vector2, radius: float, tint: Color, fill: float) -> void:
	c.draw_set_transform(c.screen(pos),0,Vector2(1,c.projection))
	c.draw_circle(Vector2.ZERO,radius,Color(tint,fill))
	c.draw_arc(Vector2.ZERO,radius,0,TAU,42,Color(DARK,tint.a),5,true)
	c.draw_arc(Vector2.ZERO,radius,0,TAU,42,tint,2.5,true)
	c.draw_set_transform(Vector2.ZERO)

func ground(c,h) -> void:
	var k = h.kit
	if k.armor:
		disk(c,h.pos,45,Color("cdbbff"),0.26)
	if k.slam:
		var t: float = k.slam.left/17.0
		disk(c,k.slam.pos,k.slam.radius,Color(HONEY,t),t*0.22)
	if k.explosion:
		var t: float = k.explosion.left/14.0
		disk(c,k.explosion.pos,k.explosion.radius,Color(HONEY,t),t*0.34)
	if k.ability.kind == "lob" and h.action == "spear":
		var move: Dictionary = h.spear.heavy if h.age >= h.spear.charge_ticks else h.spear.moves[h.combo]
		var pos: Vector2 = h.constrain(h.pos+h.aim*minf(k.distance,move.reach))
		disk(c,pos,k.ability.blast if move == h.spear.heavy else k.ability.radius,SEA,0.13)
	for stone in k.stones:
		disk(c,stone.target,stone.radius,HONEY,0.17)
	if h.powers:
		for pool in h.powers.pools:
			disk(c,pool.pos,h.powers.rules.fire_radius,SEA,0.47)
		for e in h.foes:
			if e.rooted and e.hp > 0 and not e.buried():
				var p: Vector2 = c.screen(e.pos)
				for i in 6:
					var base := p+Vector2(i*16-40,6)
					c.draw_polyline(PackedVector2Array([base,base+Vector2(-6,-14),base+Vector2(5,-29)]),Color("36512c"),7,true)
					c.draw_line(base,base+Vector2(-6,-14),Color("d5f36a"),3,true)
	for emb in k.embers:
		c.air.haze(c,c.screen(emb.pos),Vector2(61,39),Color("e04c19bc"))
		c.air.haze(c,c.screen(emb.pos)-Vector2(0,7),Vector2(16,24+9*sin(h.ticks*0.32+emb.left*0.2)),HONEY)
	for fire in k.fires:
		disk(c,fire.pos,h.advanced.cfg.pit.radius,FIRE,0.58)
		for j in 11:
			var p: Vector2 = c.screen(fire.pos)+Vector2.from_angle(2.4*j)*Vector2(50,24)
			c.air.haze(c,p,Vector2(18,24+9*cos(h.ticks*0.27+j)),HONEY)
	if k.spirit:
		var shade: Vector2 = c.screen(k.spirit.pos)
		var aim: Vector2 = k.spirit.dir
		var struck: bool = k.spirit.age >= k.style.delay
		var color := Color(0.32,1,0.91,0.61)
		c.cell(1,2 if struck else 1,shade,aim.x<0,c.cfg.cast.hunter_size,color)
		var point := shade+Vector2(0,-62)
		var angle := (aim*Vector2(1,c.projection)).angle()
		c.draw_set_transform(point,angle)
		var length: float = k.style.reach if struck else 108
		c.draw_texture_rect(c.art.spear,Rect2(-31,-15,length+31,30),false,color)
		c.draw_set_transform(Vector2.ZERO)

func airborne(c,h) -> void:
	var k = h.kit
	for stone in k.stones:
		var t: float = float(stone.age)/k.ability.flight
		var p: Vector2 = c.screen(stone.from.lerp(stone.target,t))
		c.air.haze(c,p,Vector2(22,10),Color("471525a1"))
		p.y -= 80*(1-t)+sin(t*PI)*125
		c.air.haze(c,p,Vector2(41,41),FIRE)
		c.draw_circle(p,12,DARK)
		c.draw_circle(p,9,FIRE)
		c.draw_circle(p+Vector2(-2,-2),5,HONEY)
	for blade in k.blades:
		var p: Vector2 = c.screen(blade.pos)-Vector2(0,61)
		c.air.haze(c,p,Vector2(49,49),Color("ffad419a"))
		c.draw_set_transform(p,blade.age*0.55)
		c.draw_arc(Vector2.ZERO,31,-1.4,2.3,18,HONEY,3,true)
		c.draw_texture_rect(c.art.twins,Rect2(-43,-14,86,28),false)
		c.draw_set_transform(Vector2.ZERO)
