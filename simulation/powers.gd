extends RefCounted
## Combat-local triggers. The route supplies a fresh snapshot on arena entry.
var items: Dictionary
var rules: Dictionary
var cfg: Dictionary
var mask: String
var vows: Array
var parries := 0
var hits := 0
var shield := 0
var recharge := 0
var ash := false
var mud := false
var pools: Array[Dictionary] = []
var tape: Array = []
var last_cost := -1
var last_pulse := -1

func _init(snapshot: Dictionary) -> void:
	items = snapshot.items.duplicate()
	cfg = snapshot.cfg
	rules = cfg.rules
	mask = snapshot.mask
	vows = snapshot.vows
	if mask == "bone":
		shield = int(cfg.masks[0].shield)
	refresh_duos()

func refresh_duos() -> void:
	ash = cfg.duos[0].requires.all(func(id): return id in items)
	mud = cfg.duos[1].requires.all(func(id): return id in items)

func damage(h,amount: int,label: String) -> int:
	var factor := 1.0
	if mask == "bone":
		factor *= cfg.masks[0].power
	if mask == "hunter" and label == h.spear.counter.name:
		factor *= cfg.masks[1].counter
	if "idol" in items:
		factor *= 1.0+items.idol.amount/100.0
	return roundi(amount*factor)

func incoming(amount: int,hazard: bool) -> int:
	var factor := 1.0
	if "blood" in vows and not hazard:
		factor *= cfg.vows[0].taken
	if "idol" in items:
		factor *= rules.idol_taken
	return ceili(amount*factor)

func block(h) -> bool:
	if shield <= 0:
		return false
	shield -= 1
	if mask == "bone" and recharge <= 0:
		recharge = int(cfg.masks[0].recharge)
	h.grace = int(h.player.grace_ticks)
	h.kit.show("Shield absorbed")
	h.cues.append("clack")
	return true

func ignite(h,p: Vector2,amount: int) -> void:
	var source := {"damage":amount,"radius":rules.fire_radius,"interval":27,"duration":rules.fire_life}
	h.kit.embers.append({"pos":p,"left":int(rules.fire_life),"source":source})
	h.kit.ignite(h,p,rules.fire_radius,source)

func zone(h,point: Vector2,amount: int,name: String,lightning := false,exclude = null) -> void:
	var from := point
	for e in h.foes:
		if e == exclude or not h.terrain.exposed(e):
			continue
		if e.pos.distance_to(from) > (rules.chain if lightning else rules.pulse):
			continue
		h.kit.bonus(h,amount,name,e)
		if lightning:
			h.terrain.arcs.append({"from":from,"to":e.pos,"until":h.ticks+15})
			from = e.pos
		elif not e.apex and e.mode == "approach":
			e.push += point.direction_to(e.pos)*6.0

func parry(h) -> void:
	parries += 1
	if "mirror" in items:
		h.spin_cd = 0
		h.kit.show("Spin ready")
	if "mountain" in items:
		zone(h,h.pos,items.mountain.amount,items.mountain.name)
	if "fork" in items:
		zone(h,h.pos,items.fork.amount,items.fork.name,true)

func begin(h,kind: String) -> void:
	if kind == "dodge":
		if "coal" in items:
			ignite(h,h.pos,items.coal.amount)
		if "river" in items:
			pools.append({"pos":h.pos,"until":h.ticks+int(items.river.amount)})
			if mud:
				h.kit.show(cfg.duos[1].name)
	if kind == "spin":
		if "hook" in items:
			for e in h.foes:
				if h.terrain.exposed(e) and not e.apex and e.mode == "approach" and e.pos.distance_to(h.pos) <= rules.pulse:
					e.pos = e.pos.move_toward(h.pos,items.hook.amount)
		if "wheel" in items:
			for i in 6:
				ignite(h,h.constrain(h.pos+Vector2.from_angle(i*TAU/6)*107),items.wheel.amount)

func hit(h,label: String) -> void:
	var e = h.enemy
	if label == "Execution":
		if "stone" in items:
			shield = maxi(1,shield)
			h.kit.show("Shield gained")
		return
	hits += 1
	if hits%3 == 0:
		if "sky" in items:
			zone(h,e.pos,items.sky.amount,items.sky.name,true,e)
		if "fangs" in items:
			e.barb = int(rules.bleed_time)
	if label == h.spear.counter.name and "echo" in items and last_pulse != h.ticks:
		last_pulse = h.ticks
		zone(h,h.pos,items.echo.amount,items.echo.name)
	if label != h.spear.heavy.name:
		return
	if "slip" in items:
		h.dodge_cd = 0
	if "moss" in items and not e.apex:
		e.rooted = int(items.moss.amount)
	if "fire" in items:
		ignite(h,e.pos,items.fire.amount)
		if ash:
			zone(h,e.pos,items.sky.amount,cfg.duos[0].name,true,e)
			h.kit.show(cfg.duos[0].name)
	if "ash" in items and last_cost != h.ticks:
		last_cost = h.ticks
		h.taken += mini(h.hp,int(rules.ash_cost))
		h.hp = maxi(0,h.hp-int(rules.ash_cost))
		h.terrain.hurt = true
		zone(h,e.pos,items.ash.amount,items.ash.name)
		h.kit.show("Idol   /   -%d HP" % rules.ash_cost)

func tick(h) -> void:
	if recharge > 0:
		recharge -= 1
		if recharge == 0:
			shield += 1
			if shield < cfg.masks[0].shield:
				recharge = int(cfg.masks[0].recharge)
			h.kit.show("Bone shield ready")
	while pools and pools[0].until <= h.ticks:
		pools.pop_front()
	for e in h.foes:
		e.rooted = maxi(0,e.rooted-1)
		e.damp = false
		if e.barb > 0:
			e.barb -= 1
			if e.barb%30 == 0:
				h.kit.bonus(h,items.fangs.amount,items.fangs.name,e)
		if not e.apex and h.terrain.exposed(e):
			for pool in pools:
				if pool.pos.distance_to(e.pos) <= rules.fire_radius:
					e.damp = true
					if mud and not e.mud_until:
						e.rooted = int(rules.root)
						e.mud_until = pool.until
		if e.mud_until <= h.ticks:
			e.mud_until = 0

func record(h) -> void:
	if h.ticks%6 == 1 or h.markers.has("swing"):
		tape.append({"at":h.ticks,"pos":h.pos,"strike":h.markers.has("swing"),"dodge":h.action == "dodge"})
