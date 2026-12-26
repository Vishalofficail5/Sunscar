extends RefCounted
## One ledger per route. Only feats and the last recording cross the retry boundary.
var cfg: Dictionary
var unlocked := {}
var prior := {}
var recording: Array = []
var mask := ""
var vows: Array[String] = []
var pairs := {}
var queue: Array[int] = [0]
var cards: Array[String] = []
var fought := false
var ghost_used := false
var seed_id: int
var last := ""
var draws := 0

func _init(data: Dictionary, number: int, previous = null) -> void:
	cfg = data
	seed_id = number
	if previous:
		unlocked = previous.build.unlocked.duplicate()
		if previous.build.fought:
			prior = {"items":previous.relics.duplicate(),"tape":previous.build.recording.duplicate()}
		else:
			prior = previous.build.prior.duplicate(true)

func slots(r) -> int:
	var total := 0
	for id in r.relics:
		if id in cfg.relics:
			total += 1
	for a in pairs:
		if a in cfg.relics and pairs[a] in cfg.relics:
			total -= 1
	return total

func offer(r) -> Array[String]:
	if queue.is_empty():
		return []
	if cards.size() == 3 and cards.all(func(item): return item not in r.relics):
		return cards
	cards.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_id+queue[0]*173+draws*31
	var spirit: String = cfg.spirit[queue[0]]
	var other: Array = []
	for id in cfg.relics:
		if id in r.relics:
			continue
		if id == spirit:
			cards.append(id)
		elif cfg.relics[id].rarity != "Spirit":
			other.append(id)
	while cards.size() < 3 and other:
		cards.append(other.pop_at(rng.randi_range(0,other.size()-1)))
	return cards

func pick(r,index: int) -> bool:
	if r.ended or r.lane >= 0 or slots(r) >= cfg.capacity or index < 0 or index >= offer(r).size():
		return false
	var id := cards[index]
	r.relics.append(id)
	queue.pop_front()
	cards.clear()
	draws += 1
	last = "Taken   /   "+cfg.relics[id].name
	return true

func linked(id: String) -> bool:
	return pairs.has(id) or pairs.values().has(id)

func forge(r, id: String) -> bool:
	if r.ended or r.lane >= 0 or id not in r.relics or id in r.events.upgrades or r.events.amber < cfg.upgrade_cost:
		return false
	r.events.amber -= int(cfg.upgrade_cost)
	r.events.upgrades[id] = int(r.events.cfg.upgrade[id])
	last = "Upgraded   /   "+r.cfg.relics[id].name
	return true

func fuse(r,a: String,b: String) -> bool:
	if r.ended or r.lane >= 0 or a == b:
		return false
	for item in [a,b]:
		if item not in r.relics or item not in r.events.upgrades or linked(item):
			return false
	pairs[a] = b
	last = "Fusion complete   /   Both powers now share one slot"
	return true

func toggle(r,id: String) -> bool:
	if fought or r.ended or r.lane >= 0 or r.turn:
		return false
	for item in cfg.masks:
		if item.id == id and unlocked.get(id,false):
			mask = "" if mask == id else id
			r.hp = 1 if mask == "bone" else 100
			return true
	for vow in cfg.vows:
		if vow.id == id:
			if id in vows:
				vows.erase(id)
			else:
				vows.append(id)
			return true
	return false

func reclaimable(r) -> Array:
	var out := []
	for id in prior.get("items",[]):
		if id not in r.relics and (id not in cfg.relics or slots(r) < cfg.capacity):
			out.append(id)
	return out

func haunting(r,id: String) -> bool:
	if r.lane >= 0 or r.ended or ghost_used or r.events.active or id not in reclaimable(r):
		return false
	var member: Dictionary = cfg.ghost.duplicate(true)
	member.tape = prior.tape
	r.events.active = {"title":member.name,"name":"Reclaim","fight":"ghost","ticks":3600,
		"members":[member],"relic":id,"prize":r.cfg.relics[id].name}
	ghost_used = true
	return true

func apply(r,d: Dictionary) -> void:
	fought = true
	var items := {}
	for id in r.relics:
		if id in cfg.relics:
			items[id] = cfg.relics[id]
			d.bonus_damage += int(r.events.upgrades.get(id,0))
	d.build = {"cfg":cfg,"items":items,"vows":vows.duplicate(),"mask":mask}
	if d.enemy.has("theft"):
		d.build.carried = r.relics.duplicate()
		d.build.upgrades = r.events.upgrades.duplicate()
	if "dusk" in vows and not d.has("event"):
		d.arena.seconds = ceili(d.arena.seconds*cfg.vows[2].time)
	if "blood" in vows or mask == "bone":
		d.advanced.execute.heal = 0
	if mask:
		d.hunter = d.hunter.duplicate()
		if mask == "bone":
			d.hunter.health = 1
		else:
			d.hunter.invulnerable = 0
			d.hunter.parry = mini(int(d.hunter.spin_ticks),int(d.hunter.parry*cfg.masks[1].parry))
	if vows.size() >= 2 and not d.has("event"):
		d.region = d.region.duplicate(true)
		var traps: Array = d.region.get("traps",[])
		if not traps.any(func(a): return a[0] == "lightning"):
			traps.append(["lightning",0,0])
		else:
			traps.append(["vent",771,68])
		d.region.traps = traps
	if d.enemy.has("phases") and vows:
		d.enemy = d.enemy.duplicate(true)
		var moves: Dictionary = d.enemy.vow
		if vows.size() >= moves.variant.tier:
			d.enemy.phases.back().merge(moves.variant,true)
		for phase in d.enemy.phases:
			phase.sequence.push_front(moves.opener)
			if vows.size() == 3:
				phase.sequence.insert(1,moves.third)

func resolve(r,h) -> void:
	if not h.powers:
		return
	if h.powers.parries >= 2:
		unlocked.hunter = true
	if not h.challenge:
		if h.powers.tape:
			recording = h.powers.tape.duplicate()
		if h.result == "Hunt complete":
			if not h.terrain.hurt:
				unlocked.bone = true
			if r.choices.size()+1 < r.stages.size():
				queue.append(r.choices.size()+1)
				if h.enemy.apex:
					r.events.amber += h.enemy.apex.fossils.size()
	if not recording:
		recording = h.powers.tape.duplicate()
	var bonus := 0.0
	for entry in cfg.vows:
		if entry.id in vows:
			bonus += entry.extra
	h.score = roundi(h.score*(1.0+bonus))
