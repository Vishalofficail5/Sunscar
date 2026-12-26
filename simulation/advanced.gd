extends RefCounted
## Per-encounter mechanics. No rendering state or wall-clock timers.
var cfg: Dictionary
var fury := 0
var burst := 0
var weapon := "held"
var point := Vector2.ZERO
var heading := Vector2.RIGHT
var unarmed := 0
var carry := 0.0
var executions := 0
var pits: Array[Vector2] = []

func _init(data: Dictionary) -> void:
	cfg = data
	for pair in cfg.pit.locations:
		pits.append(Vector2(pair[0],pair[1]))

func in_pit(p: Vector2) -> bool:
	for center in pits:
		if p.distance_to(center) <= cfg.pit.radius:
			return true
	return false

func earn(h, kind: String) -> void:
	if not h.training and burst == 0:
		fury = mini(int(cfg.fury.maximum),fury+int(cfg.fury[kind]))

func advance(h, input: Dictionary) -> void:
	if h.training:
		return
	burst = maxi(0,burst-1)
	if input.get("fury",false) and fury >= cfg.fury.maximum and not burst:
		burst = int(cfg.fury.duration)
		fury = 0
		h.mark("fury")
		h.cues.append("rise")
		h.feedback = "Tribal Fury"
		h.notice_left = 34

func can_execute(h) -> bool:
	return not h.training and h.enemy.mode == "stagger" and h.pos.distance_to(h.enemy.pos) <= cfg.execute.range

func begin(h, button: String) -> bool:
	if h.training:
		return false
	if button == "execute" and can_execute(h) and h.action in ["idle","recover","spin","dodge","spear"]:
		h.begin("execute",int(cfg.execute.duration),h.pos.direction_to(h.enemy.pos))
		h.enemy.left = h.duration+1
		h.enemy.push = Vector2.ZERO
		h.velocity = Vector2.ZERO
		h.counter_left = 0
		return true
	if h.action != "idle":
		return false
	if button == "toss" and weapon == "held" and h.kit.ability.kind == "pin":
		h.begin("toss",int(cfg.throw.windup),h.aim)
		h.combo = 0
		return true
	if button == "attack" and weapon != "held":
		h.begin("brawl",int(cfg.unarmed[unarmed].windup),h.aim)
		return true
	return false

func actions(h) -> void:
	if h.training:
		return
	var e = h.enemy
	if h.action == "execute" and h.age == cfg.execute.contact:
		h.mark("swing",cfg.throw)
		h.mark("execute")
		executions += 1
		h.hp = mini(int(h.player.health),h.hp+int(cfg.execute.heal))
		var amount: int = mini(e.hp,int(e.cfg.execute_damage)) if e.apex else e.hp
		if e.apex and h.powers and h.powers.mask == "bone":
			amount *= 2
		h.strike(amount,h.locked,0,1.0,"Execution")
		h.cues.append("clack")
	if h.action == "toss":
		h.locked = h.aim
		if h.age >= h.duration:
			weapon = "flight"
			heading = h.locked
			point = h.pos
			h.mark("swing",cfg.throw)
			h.last_move = cfg.throw
			h.begin("recover",int(cfg.throw.recovery),heading)
			h.cues.append("hiss")
	if weapon == "flight":
		fly(h)
	elif weapon == "carrying":
		var dest: Vector2 = e.pos+heading*minf(carry,cfg.throw.speed)
		e.pos = h.constrain(dest)
		point = e.pos
		carry -= cfg.throw.speed
		if dest.distance_to(e.pos) > 0.01:
			weapon = "pinned"
			e.mode = "pinned"
			e.left = int(cfg.throw.hold)
			h.mark("pin",point)
			h.cues.append("clack")
			h.impact(heading,1.0,"Pinned")
		elif carry <= 0:
			weapon = "ground"
			e.mode = "stunned"
			e.left = int(e.cfg.stun)
	elif weapon == "pinned":
		point = e.pos
		if e.mode != "pinned" or e.left <= 1:
			weapon = "ground"
	if weapon in ["ground","pinned"] and h.action == "dodge" and h.pos.distance_to(point) <= cfg.throw.retrieve:
		var rip := weapon == "pinned"
		weapon = "held"
		unarmed = 0
		h.mark("retrieve")
		h.cues.append("clack")
		if rip:
			e.mode = "stunned"
			e.left = int(e.cfg.stun)
			h.strike(int(cfg.throw.rip),heading,0,1.0,"Rip out")
		else:
			h.feedback = "Spear recovered"
			h.notice_left = 24

func fly(h) -> void:
	var dest: Vector2 = point+heading*float(cfg.throw.speed)
	var next: Vector2 = h.constrain(dest)
	var e = null
	var nearest := INF
	for actor in h.foes:
		if actor.hp <= 0 or actor.buried() or actor.mode == "evade":
			continue
		var close := Geometry2D.get_closest_point_to_segment(actor.pos,point,next)
		if close.distance_to(actor.pos) <= cfg.throw.radius and point.distance_to(close) < nearest:
			e = actor
			nearest = point.distance_to(close)
	point = next
	if e:
		h.enemy = e
		if not h.strike(int(cfg.throw.damage),heading,0,cfg.throw.weight,cfg.throw.name) or e.hp <= 0:
			weapon = "ground"
			return
		if e.apex or e.mode == "stagger":
			weapon = "ground"
			return
		weapon = "carrying"
		e.mode = "carrying"
		e.push = Vector2.ZERO
		point = e.pos
		carry = cfg.throw.carry
	elif next.distance_to(dest) > 0.01:
		weapon = "ground"

func guarded(e, dir: Vector2) -> bool:
	if not e.cfg.has("armor") or e.mode in ["stagger","stunned","pinned","carrying"]:
		return false
	return e.face.dot(-dir) >= cos(deg_to_rad(e.cfg.armor.arc*0.5))

func modify(h, amount: int, dir: Vector2, label: String) -> int:
	if h.training or h.action == "execute":
		return amount
	if label == h.spear.counter.name:
		earn(h,"counter")
	if burst > 0:
		amount = roundi(amount*cfg.fury.power)
	if not h.enemy.broken and label != h.spear.heavy.name and guarded(h.enemy,dir):
		h.mark("armor")
		amount = maxi(1,roundi(amount*h.enemy.cfg.armor.fraction))
	return amount

func drain(h, amount: int) -> void:
	var e = h.enemy
	if h.training or e.hp <= 0 or e.mode in ["stagger","pinned","carrying","transition"]:
		return
	e.poise = maxi(0,e.poise-amount)
	if e.poise == 0:
		e.mode = "stagger"
		e.left = int(cfg.execute.stagger)
		h.mark("stagger")
		h.cues.append("clack")

func displace(h, e) -> void:
	if e.mode in ["pinned","carrying","transition"] or h.action == "execute":
		e.push = Vector2.ZERO
		return
	var desired: Vector2 = e.pos+e.push
	var was_inside := in_pit(e.pos)
	e.pos = h.constrain(desired)
	var speed: float = e.push.length()
	e.push *= h.data.feel.knock_decay
	if h.training or speed < cfg.wall.min_speed or not e.wall_ready:
		return
	var pit := not was_inside and in_pit(e.pos)
	if not pit and desired.distance_to(e.pos) < 0.01:
		return
	e.wall_ready = false
	var hazard: Dictionary = cfg.pit if pit else cfg.wall
	e.push = Vector2.ZERO
	h.dealt += mini(e.hp,int(hazard.damage))
	e.hp = maxi(0,e.hp-int(hazard.damage))
	h.score += int(hazard.damage)
	h.mark("pit" if pit else "slam",e.pos)
	h.emit_dmg(e.pos,int(hazard.damage),"hazard","Tar pit" if pit else "Wall slam")
	h.impact(h.pos.direction_to(e.pos),1.0,"Tar pit" if pit else "Wall slam")
	h.cues.append("clack")
	if e.mode != "stagger":
		e.mode = "stunned"
		e.left = int(hazard.stun)
	drain(h,int(hazard.damage))
