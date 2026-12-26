extends RefCounted
## All radii and sampled points are in the ground plane, including the lava ellipse.
var cfg: Dictionary
var region: Dictionary
var wall: Vector2
var opened := false
var hurt := false
var water: Array[Vector2] = []
var water_radius := 0.0
var rocks: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var strikes: Array[Dictionary] = []
var arcs: Array[Dictionary] = []
var lava_cd := 0
var charged_tick := -1

func _init(h) -> void:
	cfg = h.data.world
	region = h.data.region
	water_radius = float(cfg.water.radius)
	wall = h.pair(cfg.wall)
	opened = region.get("boss",false)
	for pair in region.get("water",[]):
		water.append(h.pair(pair))
	for entry in h.data.enemy.get("arena",{}).get("rocks",region.get("rocks",[])):
		rocks.append({"kind":entry[0],"pos":Vector2(entry[1],entry[2]),"used":false})
	for entry in region.get("traps",[]):
		traps.append({"kind":entry[0],"pos":Vector2(entry[1],entry[2]),"next":63+traps.size()*52})

func wet(point: Vector2) -> bool:
	for pool in water:
		if pool.distance_to(point) <= water_radius:
			return true
	return false

func hot(h, point: Vector2) -> bool:
	return region.get("lava",false) and ((point-h.center)/h.bounds).length() >= cfg.lava.edge

func contains(h, point: Vector2, center: Vector2, radius: float, melee: bool) -> bool:
	var delta := point-center
	return delta.length() <= radius and (not melee or absf(h.locked.angle_to(delta)) <= deg_to_rad(h.spear.heavy.arc*0.5))

func trigger(h, center: Vector2, radius: float, heavy: bool, melee := false) -> void:
	if not opened and contains(h,wall,center,radius,melee):
		opened = true
		h.cues.append("shatter")
		h.kit.show("Hidden vault opened")
	if heavy:
		for rock in rocks:
			if not rock.used and contains(h,rock.pos,center,radius,melee):
				rock.used = true
				warn(h,rock.kind,rock.pos)

func warn(h, kind: String, point: Vector2) -> void:
	var info: Dictionary = cfg.traps[kind]
	strikes.append({"kind":kind,"pos":point,"radius":info.radius,"damage":info.damage,
		"start":h.ticks,"at":h.ticks+int(info.warning)})
	h.cues.append("rise")

func conduct(h, actor) -> void:
	if not h.data.storm or charged_tick == h.ticks or not wet(actor.pos):
		return
	charged_tick = h.ticks
	var start: Vector2 = actor.pos
	for target in h.foes:
		if target == actor or not exposed(target) or not wet(target.pos):
			continue
		h.kit.bonus(h,int(cfg.relics.storm.amount),"Storm Tooth",target)
		arcs.append({"from":start,"to":target.pos,"until":h.ticks+14})
		start = target.pos
		h.cues.append("clack")

func exposed(e) -> bool:
	return e.hp > 0 and not e.buried() and e.mode not in ["evade","leap","transition"]

func blast(h, strike: Dictionary) -> void:
	h.cues.append("crush")
	h.mark("land",strike.pos)
	if h.pos.distance_to(strike.pos) <= strike.radius:
		h.receive(int(strike.damage),strike.pos.direction_to(h.pos),false,true)
	for e in h.foes:
		if exposed(e) and e.pos.distance_to(strike.pos) <= strike.radius:
			h.kit.bonus(h,int(strike.damage),strike.kind.capitalize(),e)

func advance(h) -> void:
	while arcs and arcs[0].until <= h.ticks:
		arcs.pop_front()
	for trap in traps:
		if h.ticks == trap.next:
			var p: Vector2 = h.pos if trap.kind == "lightning" else trap.pos
			warn(h,trap.kind,p)
			trap.next += int(cfg.traps[trap.kind].period)
	for i in range(strikes.size()-1,-1,-1):
		var strike := strikes[i]
		if h.ticks == strike.at:
			blast(h,strike)
		elif h.ticks >= strike.at+13:
			strikes.remove_at(i)
	if h.enemy.apex and h.enemy.apex.cfg.arena.get("rising_lava",false):
		return
	if region.get("lava",false):
		lava_cd = maxi(0,lava_cd-1)
		if hot(h,h.pos) and not lava_cd:
			h.receive(int(cfg.lava.damage),h.pos.direction_to(h.center),false,true)
			lava_cd = int(cfg.lava.interval)
		for e in h.foes:
			e.heat = maxi(0,e.heat-1)
			if exposed(e) and hot(h,e.pos) and not e.heat and e.cfg.get("species") not in cfg.lava.immune:
				h.kit.bonus(h,int(cfg.lava.damage),"Lava",e)
				e.heat = int(cfg.lava.interval)
