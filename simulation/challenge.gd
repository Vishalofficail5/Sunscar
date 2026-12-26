extends RefCounted
var cfg: Dictionary
var radius := 0.0
var fuel := 0
var wave := 0
var reflected := 0
var goal_hp := 0
var rng := RandomNumberGenerator.new()
var lanes: Array[Dictionary] = []
var next := 0

func _init(h, entry: Dictionary, seed_id: int) -> void:
	cfg = entry
	rng.seed = seed_id
	h.terrain.opened = true
	radius = cfg.get("radius",0)
	fuel = int(cfg.get("fuel",0))
	next = int(cfg.get("first",0))
	if cfg.fight == "ambush":
		goal_hp = roundi(h.enemy.cfg.health*(1.0-cfg.wound))

func reward_text() -> String:
	match cfg.fight:
		"ghost": return "Reclaimed   /   "+cfg.prize
		"ambush": return "Apex wounded   /   +%d teeth" % cfg.teeth
		"bonfire","stampede": return "+%d amber   /   +%d teeth" % [cfg.amber,cfg.teeth]
	return "Legendary   /   Dawn Fang"

func prompt(h) -> String:
	match cfg.fight:
		"ghost": return "Defeat your echo   /   "+cfg.prize
		"ambush": return "Drive it off   /   %d damage left" % maxi(0,h.enemy.hp-goal_hp)
		"speed": return "Defeat Redcrest before time runs out"
		"flawless": return "Defeat Stonehorn without taking damage"
		"reflect": return "Spin to reflect venom   /   %d of %d" % [reflected,cfg.goal]
		"bonfire": return "Protect the fire   /   %d%% light" % ceili(100.0*fuel/cfg.fuel)
		"stampede": return "Stay clear of the striped lanes"
	return ""

func bonfire(h) -> void:
	radius = lerpf(cfg.radius,cfg.last,clampf(float(h.ticks)/cfg.ticks,0,1))
	var draining: bool = h.pos.distance_to(h.center) > radius
	for actor in h.foes:
		if actor.hp > 0 and not actor.buried() and actor.mode != "leap" and actor.pos.distance_to(h.center) < cfg.core:
			draining = true
	if draining:
		fuel = maxi(0,fuel-1)
	if wave < cfg.waves.size() and h.ticks == cfg.waves[wave].tick:
		h.ecology.spawn(h,cfg.waves[wave])
		wave += 1
		h.cues.append("roar")
		if h.enemy.hp <= 0:
			h.ecology.cycle(h,true)

func herd(h) -> void:
	if h.ticks == next:
		var safe := rng.randi_range(0,cfg.rows.size()-1)
		for i in cfg.rows.size():
			if i == safe:
				continue
			lanes.append({"y":cfg.rows[i],"dir":1 if (i+wave)%2 == 0 else -1,
				"start":next+cfg.warning,"hit":false,"x":0.0})
		wave += 1
		h.cues.append("rise")
		next += int(cfg.gap)
	for i in range(lanes.size()-1,-1,-1):
		var lane := lanes[i]
		var age: int = h.ticks-lane.start
		if age < 0:
			continue
		if age > cfg.travel:
			lanes.remove_at(i)
			continue
		if age == 0:
			h.cues.append("roar")
		lane.x = h.center.x+lane.dir*800.0*(2.0*age/cfg.travel-1)
		if not lane.hit and absf(h.pos.y-lane.y) <= cfg.width and absf(h.pos.x-lane.x) <= cfg.depth:
			lane.hit = true
			h.receive(int(cfg.damage),Vector2(lane.dir,0),false,true)

func finish(h, cleared: bool) -> String:
	if h.hp <= 0:
		return "Hunter fallen"
	var end: bool = h.ticks >= cfg.ticks
	match cfg.fight:
		"bonfire":
			bonfire(h)
			if fuel <= 0:
				return "Flame lost"
			return "Hunt complete" if end else ""
		"stampede":
			herd(h)
			if h.hp <= 0:
				return "Hunter fallen"
			return "Hunt complete" if end else ""
		"ambush":
			if h.enemy.hp <= goal_hp:
				h.enemy.hp = goal_hp
				return "Hunt complete"
		"reflect":
			if h.markers.has("reflect"):
				reflected += 1
			if reflected >= cfg.goal:
				return "Hunt complete"
			if cleared:
				return "Trial failed"
		"flawless","speed","ghost":
			if cfg.fight == "flawless" and h.terrain.hurt:
				return "Trial failed"
			if cleared:
				return "Hunt complete"
	return "Time expired" if end else ""
