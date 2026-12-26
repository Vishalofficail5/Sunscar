extends RefCounted
## Fixed storage. Every object is reused and hitstop freezes its lifetime.
class Bit:
	var kind := ""
	var age := 0
	var life := 0
	var origin := Vector2.ZERO
	var velocity := Vector2.ZERO
	var radius := 0.0
	var ink := Color.WHITE

var quality := 2
var quiet := false
var pool: Array[Bit] = []
var tail: Array[Bit] = []
var cursor := 0
var tip_cursor := 0
var last_tick := -1
var rng := RandomNumberGenerator.new()
var last_tip := Vector2.ZERO
var length: int
var gravity: float

func _init(cfg: Dictionary) -> void:
	for i in int(cfg.effect_slots):
		pool.append(Bit.new())
	for i in int(cfg.trail_slots):
		tail.append(Bit.new())
	length = int(cfg.trail_ticks)
	gravity = cfg.drift
	rng.seed = 817

func emit(kind: String, p: Vector2, velocity: Vector2, life: int, size: float, ink: Color) -> void:
	if quiet and kind in ["spark","wave"]:
		return
	if quality==0 and kind in ["chip","dust","crack"]:
		return
	var bit := pool[cursor]
	cursor = (cursor + 1) % pool.size()
	bit.kind = kind
	bit.origin = p
	bit.velocity = velocity
	bit.life = life
	bit.age = 0
	bit.radius = size
	bit.ink = ink

func dust(foot: Vector2, count: int) -> void:
	for i in count:
		var v := Vector2(rng.randf_range(-1.5,1.5),rng.randf_range(-0.9,0.0))
		emit("dust",foot,v,15, rng.randf_range(9,20),Color("edbf80ac"))

func burst(p: Vector2, direction: Vector2, weight: float, ink: Color) -> void:
	for i in range(quality*2+roundi(weight*(quality+1)*2)):
		var ray := direction.rotated(rng.randf_range(-1.52,1.52))
		emit("spark",p-Vector2(0,54),ray*rng.randf_range(3,8),rng.randi_range(6,11),1.8,ink)
	if weight > 0.5:
		emit("wave",p,Vector2.ZERO,15,77*weight,ink)
	if weight >= 0.95:
		for i in 6:
			var ray := Vector2.from_angle(TAU*i/6+0.3)
			emit("crack",p,ray,21,rng.randf_range(40,72),Color("6c3427"))
			emit("chip",p,Vector2(ray.x*2.4,-rng.randf_range(1.2,2.4)),22,2.4,Color("8a4c2b"))

func advance(c, h, hunter, rival) -> void:
	if last_tick == h.ticks and not h.result:
		return
	for bit in pool:
		if bit.age < bit.life:
			bit.age += 1
	for segment in tail:
		if segment.age < segment.life:
			segment.age += 1
	if last_tick == h.ticks:
		return
	last_tick = h.ticks
	if hunter.trail and not last_tip.is_zero_approx():
		var segment := tail[tip_cursor]
		tip_cursor = (tip_cursor+1)%tail.size()
		segment.origin = last_tip
		segment.velocity = hunter.tip-last_tip
		segment.radius = 7 if h.action == "spin" else 4
		segment.age = 0
		segment.life = length
		segment.ink = Color("83edd0") if h.action == "spin" else Color("ffe2a0")
	last_tip = hunter.tip
	if hunter.footfall or h.markers.get("begin") == "dodge":
		dust(c.screen(h.pos),6 if h.action == "dodge" else 2)
	if rival.footfall:
		dust(c.screen(h.enemy.pos),3)
	for key in ["impact","wound"]:
		if h.markers.has(key):
			var hit: Dictionary = h.markers[key]
			burst(c.screen(hit.point),hit.direction,hit.weight,Color("ffebb1") if key=="impact" else Color("ff7046"))
	if h.markers.has("parry") or h.markers.has("reflect"):
		burst(c.screen(h.pos),hunter.facing,0.85,Color("90f9dd"))
	for tag in ["slam_wave","firestone"]:
		if h.markers.has(tag):
			burst(c.screen(h.markers[tag]),hunter.facing,1.0,Color("ffb23b") if tag == "firestone" else Color("ffeac1"))
	if h.markers.has("secondary"):
		burst(c.screen(h.markers.secondary),hunter.facing,0.25,Color("ffb266"))
	if h.markers.has("solar"):
		for point in h.markers.solar:
			var p: Vector2 = c.screen(point)
			emit("wave",p,Vector2.ZERO,18,h.enemy.cfg.attack.radius,Color("ffde7b"))
			for i in 8:
				emit("spark",p,Vector2(rng.randf_range(-5,5),rng.randf_range(-10,-2)),14,3,Color("ff7528"))
	if h.markers.has("break") or h.markers.has("phase"):
		burst(c.screen(h.enemy.pos),rival.facing,1.0,Color("ffbd45"))
	if h.markers.has("land"):
		burst(c.screen(h.markers.land),rival.facing,1.0,Color("ffe8aa"))
	if h.markers.has("fury"):
		burst(c.screen(h.pos),hunter.facing,1.0,Color("ffc658"))
	if h.markers.has("perfect"):
		emit("wave",c.screen(h.pos),Vector2.ZERO,13,52,Color("fdf2bf"))

func draw_ground(c) -> void:
	for bit in pool:
		if bit.age >= bit.life:
			continue
		var t := float(bit.age)/bit.life
		var ink := Color(bit.ink,(1-t)*bit.ink.a)
		match bit.kind:
			"dust":
				var p := bit.origin + bit.velocity*bit.age
				c.air.haze(c,p,Vector2(1,0.65)*bit.radius*(0.6+t),ink)
			"wave":
				c.draw_set_transform(bit.origin,0,Vector2(1,c.projection))
				c.draw_arc(Vector2.ZERO,15+bit.radius*sqrt(t),0,TAU,40,ink,3.2-t*2,true)
				c.draw_set_transform(Vector2.ZERO)
			"crack":
				var end := bit.velocity * bit.radius * minf(1.0,0.4+t*3)
				var mid := end*0.53 + bit.velocity.orthogonal()*6
				c.draw_set_transform(bit.origin,0,Vector2(1,c.projection))
				c.draw_polyline(PackedVector2Array([end*0.17,mid,end*0.66,end]),ink,2,true)
				c.draw_set_transform(Vector2.ZERO)
	for seg in tail:
		if seg.age >= seg.life or seg.velocity.length_squared() < 0.1:
			continue
		var strength := 1.0 - float(seg.age)/seg.life
		c.draw_line(seg.origin,seg.origin+seg.velocity,Color(seg.ink,0.52*strength),2+strength*seg.radius,true)
		c.draw_line(seg.origin,seg.origin+seg.velocity,Color(1,1,0.94,0.81*strength),1.8,true)

func draw_air(c) -> void:
	for bit in pool:
		if bit.age >= bit.life or bit.kind not in ["chip","spark"]:
			continue
		var t := float(bit.age)/bit.life
		var p := bit.origin + bit.velocity*bit.age
		var tint := Color(bit.ink,1.0-t*t)
		if bit.kind == "chip":
			p.y += gravity*bit.age*bit.age*0.5
			if p.y <= bit.origin.y:
				c.draw_circle(p,bit.radius,tint)
		else:
			c.draw_line(p,p+bit.velocity*(1.4-t),tint,bit.radius,true)
