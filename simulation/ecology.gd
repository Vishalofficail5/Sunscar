extends RefCounted
## Encounter-local state. The roster order resolves simultaneous events and lock cycling.
const Predator = preload("res://simulation/predator.gd")
var rules: Dictionary
var room: Dictionary
var species := {}
var trails: Array[Dictionary] = []
var blasts: Array[Dictionary] = []
var wound := 0
var next_pounce := 0
var invasion := false
var seed_value: int
var alpha_down := false

func _init(h, seed_id: int) -> void:
	rules = h.data.ecology
	room = h.data.enemy
	seed_value = seed_id
	for entry in [h.data.frill] + h.data.rivals + rules.species:
		species[entry.name] = entry
	for member in room.members:
		spawn(h,member)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id+int(rules.invasion.seed_offset)
	invasion = room.get("late",false) and rng.randf() < rules.invasion.chance
	h.enemy = h.foes[0]

func spawn(h, member: Dictionary) -> void:
	var cfg: Dictionary = species[member.species].duplicate(true)
	cfg.merge(member,true)
	var flags: Array = cfg.get("flags",[])
	if "fast" in flags:
		cfg.speed *= rules.elite.speed
		cfg.recovery = ceili(cfg.recovery/rules.elite.speed)
	if "armored" in flags and not cfg.has("armor"):
		cfg.armor = rules.elite.armor
	if h.powers and "chase" in h.powers.vows:
		cfg.speed *= h.powers.cfg.vows[1].speed
	var actor := Predator.new(cfg,h.pair(cfg.at),seed_value+h.foes.size())
	actor.adaptive = room.get("late",false) and not flags.is_empty()
	h.foes.append(actor)

func cycle(h, automatic := false) -> void:
	if not automatic and (h.action in ["execute","counter"] or h.advanced.weapon in ["pinned","carrying"]):
		return
	var fallback = null
	var index: int = h.foes.find(h.enemy)
	for i in h.foes.size():
		var actor = h.foes[(index+i+1)%h.foes.size()]
		if actor.hp > 0 and actor.buried():
			fallback = actor
		if actor.hp > 0 and not actor.buried():
			h.enemy = actor
			if not automatic:
				h.target_locked = true
			return
	if automatic and fallback:
		h.enemy = fallback

func charge(h, source, start: Vector2, end: Vector2) -> void:
	for victim in h.foes:
		if victim.hp <= 0 or victim.buried() or victim.cfg.species == source.cfg.species or victim in source.rammed:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(victim.pos,start,end)
		if victim.pos.distance_to(closest) <= source.cfg.attack.radius:
			source.rammed.append(victim)
			victim.hp = maxi(0,victim.hp-int(rules.ram_damage))
			victim.flash = 6
			victim.stun()
			victim.alert = true
			h.mark("slam",victim.pos)
			h.cues.append("crush")
			h.kit.show("Stampede  %d" % rules.ram_damage)

func blood(h) -> void:
	var s: Dictionary = rules.scent
	while trails and trails.front().until <= h.ticks:
		trails.pop_front()
	if h.ticks % int(s.interval) == 0:
		if wound > 0:
			trails.append({"pos":h.pos,"until":h.ticks+s.life})
		for e in h.foes:
			if e.bleed_left and e.hp > 0:
				trails.append({"pos":e.pos,"until":h.ticks+s.life})
	wound = maxi(0,wound-1)
	for e in h.foes:
		if not e.cfg.get("scavenger",false) or e.hp <= 0:
			continue
		e.rage = maxi(0,e.rage-1)
		for i in range(trails.size()-1,-1,-1):
			if e.pos.distance_to(trails[i].pos) <= s.range:
				e.lure = trails[i].pos
				e.rage = int(rules.pack.rage)
				break

# A pack can surround a moving hunter, but only one member commits per spacing window.
func approach(h, e) -> bool:
	if e.cfg.get("grazer",false) and not e.alert:
		return true
	if e.scatter:
		e.scatter -= 1
		e.moving = true
		e.face = h.pos.direction_to(e.pos)
		e.pos = h.constrain(e.pos+e.face*float(e.cfg.speed)/60)
		return true
	if not (e.cfg.has("flank") or e.cfg.get("alpha",false)):
		return false
	var dest: Vector2 = h.pos
	var speed: float = e.cfg.speed
	if e.rage:
		speed *= rules.pack.frenzy
		if e.pos.distance_to(e.lure) > e.cfg.body:
			dest = e.lure
	elif not alpha_down:
		dest = h.constrain(dest+Vector2(0,e.cfg.get("flank",0)*rules.pack.flank))
	if not e.left and h.ticks >= next_pounce and h.pos.distance_to(e.pos) <= e.cfg.attack.range and (not e.rage or dest == h.pos):
		next_pounce = h.ticks+int(rules.pack.spacing)
		return false
	e.face = e.pos.direction_to(dest)
	e.pos = e.pos.move_toward(dest,speed/60)
	e.moving = true
	return true

func deaths(h) -> void:
	for e in h.foes:
		if e.hp > 0 or e.dead:
			continue
		e.dead = true
		if h.data.has("path"):
			h.materials = mini(int(h.data.heal.capacity),h.materials+int(h.data.heal.drop))
		e.shot = false
		if e == h.enemy and h.advanced.weapon in ["carrying","pinned"]:
			h.advanced.weapon = "ground"
		if "explosive" in e.cfg.get("flags",[]):
			blasts.append({"pos":e.pos,"left":int(rules.elite.blast.delay),"born":h.ticks})
			h.cues.append("hiss")
			h.kit.show("Blast!  Move out")
		if e.cfg.get("alpha",false):
			alpha_down = true
			h.kit.show("Alpha down  /  Pack scattered")
			for mate in h.foes:
				if mate.hp > 0 and mate.cfg.has("flank"):
					mate.scatter = int(rules.pack.scatter)
					if mate.mode in ["approach","windup"]:
						mate.mode = "approach"
						mate.left = 0
	if h.enemy.hp <= 0:
		if h.action == "execute" and h.age < h.data.advanced.execute.contact:
			h.begin("recover",8,h.locked)
		cycle(h,true)

func advance(h) -> bool:
	var b: Dictionary = rules.elite.blast
	for i in range(blasts.size()-1,-1,-1):
		var blast := blasts[i]
		blast.left = int(b.delay)-(h.ticks-blast.born)
		if blast.left == 0:
			blasts.remove_at(i)
			h.mark("land",blast.pos)
			h.cues.append("crush")
			if h.pos.distance_to(blast.pos) <= b.radius:
				h.receive(int(b.damage),blast.pos.direction_to(h.pos),false,true)
	deaths(h)
	blood(h)
	if invasion and h.ticks == rules.invasion.delay and h.foes.any(alive):
		spawn(h,rules.invasion)
		h.cues.append("roar")
		h.kit.show("Rival Hunter invades")
	var focus = h.enemy
	for actor in h.foes:
		if actor.hp <= 0:
			continue
		if h.data.has("path") and h.Stages.patrol(h,actor):
			continue
		h.enemy = actor
		h.tick_enemy()
		if actor.mode == "approach" and not actor.cfg.get("grazer",false):
			for other in h.foes:
				if other != actor and other.hp > 0 and not other.buried():
					var gap: float = (actor.cfg.body+other.cfg.body)*0.76
					if actor.pos.distance_to(other.pos) < gap:
						actor.pos = h.constrain(actor.pos+other.pos.direction_to(actor.pos)*3)
	h.enemy = focus
	deaths(h)
	return blasts.is_empty() and not h.foes.any(alive)

func alive(actor) -> bool:
	return actor.hp > 0
