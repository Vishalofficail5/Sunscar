extends RefCounted
## Permanent changes to the trail only happen when a room is resolved.
const Build = preload("res://simulation/build.gd")
var build: Build
var cfg: Dictionary
const Events = preload("res://simulation/events.gd")
var events: Events
var seed_id: int
var rng := RandomNumberGenerator.new()
var stages: Array[Dictionary] = []
var choices: Array[int] = []
var relics: Array[String] = []
var secrets: Array[String] = []
var elite := Vector2i.ZERO
var hp := 100
var score := 0
var turn := 0
var lane := -1
var ended := false
var won := false
var daily := false
var provisions := {}

func _init(world: Dictionary, number: int, previous = null) -> void:
	if world.has("builds"):
		build = Build.new(world.builds,number,previous)
	cfg = world
	events = Events.new(world.get("events",{}))
	seed_id = number
	rng.seed = number
	for region in world.biomes:
		var entry: Dictionary = region.duplicate(true)
		if rng.randi()%2:
			entry.paths.reverse()
		# Keep existing path indices as new encounters join the front of the roster.
		var gates: Array = world.get("apexes",{}).keys()
		gates.reverse()
		for id in gates:
			var gate: Dictionary = world.apexes[id].branch
			if gate.region == entry.art and not entry.get("boss",false):
				entry.paths.append([gate.name,id])
		entry.seed_id = rng.randi()
		stages.append(entry)
	elite = Vector2i(1,rng.randi_range(0,1))

func current() -> Dictionary:
	return stages[mini(choices.size(),stages.size()-1)]

func revealed(stage: int) -> bool:
	var reach := int(cfg.relics.scout.amount)+int(events.upgrades.get("scout",0)) if "scout" in relics else 0
	return stage <= choices.size()+reach

func travel() -> void:
	turn += 1
	var step := choices.size()
	if step >= stages.size()-1:
		elite = Vector2i(-1,-1)
	elif step == elite.x:
		elite.y = 1-elite.y
	else:
		elite = Vector2i(step,rng.randi_range(0,1))

func claim(id: String) -> bool:
	if id not in secrets or ended or lane >= 0:
		return false
	secrets.erase(id)
	relics.append(id)
	travel()
	return true

func enter(base: Dictionary, boss: Dictionary, index: int) -> Dictionary:
	var d := room_data(base,boss,index)
	if d and build:
		build.apply(self,d)
		if provisions:
			d.bonus_damage = int(d.get("bonus_damage",0))+int(provisions.damage)
			d.start_fury = provisions.fury
			d.hunter = d.hunter.duplicate()
			d.hunter.speed *= provisions.speed
	return d

func room_data(base: Dictionary, boss: Dictionary, index: int) -> Dictionary:
	var b := current()
	if ended or lane >= 0 or index < 0 or index >= b.paths.size():
		return {}
	lane = index
	if not events.active:
		secrets.clear()
	events.message = ""
	var d := base.duplicate()
	d.arena = base.arena.duplicate()
	d.arena.bounds = b.bounds
	d.arena.title = b.name
	d.arena.seed = int(b.seed_id)+index
	d.advanced = base.advanced.duplicate(true)
	d.advanced.pit.locations = b.get("tar",[])
	d.world = cfg
	d.region = b
	d.storm = "storm" in relics
	events.apply(self,d,boss)
	if events.active:
		return d
	if b.get("boss",false):
		d.enemy = cfg.hidden if b.get("true_final",false) else boss
		d.arena.seconds = d.enemy.seconds
		return d
	var path: Array = b.paths[index]
	if cfg.get("apexes",{}).has(path[1]):
		d.enemy = cfg.apexes[path[1]]
		d.arena.seconds = d.enemy.seconds
		d.region = b.duplicate()
		d.region.boss = true
		return d
	var members := []
	for i in range(1,path.size()):
		var slot: Dictionary = cfg.spawns[i-1].duplicate(true)
		slot.species = path[i]
		if slot.species == "Dunefin" and b.has("water"):
			slot.at = b.water.back()
		slot.health = cfg.vitality[path[i]]
		slot.flags = []
		if b.get("armor",false) and i == 1:
			slot.flags.append("armored")
		if b.get("elite",false) and i == 1:
			slot.flags.append("fast")
			slot.flags.append("explosive")
		members.append(slot)
	if elite == Vector2i(choices.size(),index):
		members.append(cfg.wandering)
	d.enemy = {"name":path[0],"members":members,"late":choices.size() >= cfg.late}
	return d

func resolve(h) -> void:
	if lane < 0 or not h.result or ended:
		return
	if build:
		build.resolve(self,h)
	hp = h.hp
	score += h.score
	var side := not events.active.is_empty()
	events.settle(self,h)
	if side:
		return
	if h.result != "Hunt complete":
		ended = true
		lane = -1
		return
	# The final region has a second encounter under a Vow. Only change this run's map.
	if current().get("boss",false) and cfg.has("hidden") and build and build.vows \
			and h.enemy.cfg.id=="sun_eater" and h.enemy.apex.fossils:
		var final := current().duplicate(true)
		final.merge(cfg.hidden.sanctum.duplicate(true),true)
		stages[-1] = final
		lane = -1
		secrets.clear()
		if "blood" not in build.vows:
			hp = int(h.data.hunter.health)
		travel()
		return
	choices.append(lane)
	lane = -1
	won = choices.size() == stages.size()
	ended = won
	if not won:
		if not h.enemy.apex and h.terrain.opened and "scout" not in relics and "scout" not in secrets:
			secrets.append("scout")
		if not h.terrain.hurt and "storm" not in relics and "storm" not in secrets:
			secrets.append("storm")
	travel()
