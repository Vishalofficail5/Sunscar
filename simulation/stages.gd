extends RefCounted

var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json"))
var index := 0
var on_path := false
var checkpoint := false
var stock := 0
var life := 0
var boons: Array = []
var save_path := ""
const Boons = preload("res://simulation/boons.gd")

func bind_save(path: String) -> void:
	save_path = path
	load_state()

func load_state() -> void:
	if save_path.is_empty() or not FileAccess.file_exists(save_path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (parsed is Dictionary):
		return
	var cap: int = cfg.bosses.size()
	index = clampi(int(parsed.get("index",0)),0,cap-1)
	on_path = bool(parsed.get("on_path",false)) and index > 0
	checkpoint = bool(parsed.get("checkpoint",false)) and on_path
	stock = clampi(int(parsed.get("stock",0)),0,int(cfg.heal.capacity))
	life = maxi(0,int(parsed.get("life",0)))
	var saved_boons = parsed.get("boons",[])
	boons = saved_boons.duplicate() if saved_boons is Array else []

func save_state() -> void:
	if save_path.is_empty():
		return
	if index >= cfg.bosses.size():
		if FileAccess.file_exists(save_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		return
	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if not file:
		return
	file.store_string(JSON.stringify({"version":2,"index":index,"on_path":on_path,"checkpoint":checkpoint,"stock":stock,"life":life,"boons":boons}))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(save_path))

func finish(h) -> void:
	if h.result != "Hunt complete":
		life = 0
		stock = 0
		on_path = index > 0
		save_state()
		return
	stock = h.materials
	life = h.hp
	if not on_path:
		var cleared_boss: String = cfg.bosses[index]
		var reg := Boons.new()
		reg.import_ids(boons)
		var earned := reg.unlock_for_boss(cleared_boss)
		if not earned.is_empty():
			boons = reg.export_ids()
			h.kit.show("NEW POWER: "+str(earned.name).to_upper())
		stock = int(cfg.heal.get("boss_refill",cfg.heal.capacity))
		index += 1
		checkpoint = false
	on_path = not on_path
	save_state()

func prepare(room: Dictionary, roster: Array) -> void:
	room.heal = cfg.heal
	room.boons = boons.duplicate()
	room.arena = room.arena.duplicate()
	if on_path:
		var p: Dictionary = cfg.path.duplicate()
		p.merge(cfg.passes[cfg.bosses[index]],true)
		room.path = p
		room.arena.title = p.name
		room.arena.hunter_spawn = point(p,p.shrine if checkpoint else p.start)
		room.advanced = room.advanced.duplicate(true)
		room.advanced.pit.locations = []
		var runner: Dictionary = cfg.runners[cfg.bosses[index]]
		room.enemy = {"name":runner.name,"members":[]}
		for spawn in p.spawns:
			var member: Dictionary = p.mini.duplicate(true)
			member.merge(runner,true)
			member.crest = p.theme
			member.attack = runner.pattern[0]
			member.at = point(p,spawn)
			room.enemy.members.append(member)
		return
	room.finale = index == cfg.bosses.size()-1
	if room.finale and cfg.has("ally"):
		room.ally = cfg.ally.duplicate(true)
	var id: String = cfg.bosses[index]
	for entry in roster:
		if entry.get("id") == id:
			room.enemy = entry.duplicate(true)
			break
	var boss: Dictionary = room.enemy
	var base: Dictionary = cfg.get("difficulty_overrides",{}).get(id,cfg.hard)
	var scale := base.duplicate()
	if not cfg.get("difficulty_overrides",{}).has(id) and cfg.has("tier_scale"):
		var tier: Dictionary = cfg.tier_scale
		var step := maxi(0,index-1)
		for key in ["health","poise","damage","speed","rest"]:
			if tier.has(key) and scale.has(key):
				scale[key] = maxf(0.35,float(scale[key])+float(tier[key])*step)
	for key in ["health","poise","speed"]:
		boss[key] = roundi(boss[key]*scale[key])
	for move in boss.attacks.values():
		for key in ["damage","rest"]:
			if move.has(key):
				move[key] = maxi(1,roundi(move[key]*scale[key]))

static func middle(p: Dictionary, x: float) -> float:
	return sample(p.curve,x/p.segment)

static func sample(values: Array, t: float) -> float:
	var i := clampi(floori(t),0,values.size()-2)
	return lerpf(values[i],values[i+1],smoothstep(0,1,t-i))

static func width(p: Dictionary,x: float) -> float:
	return sample(p.widths,x/p.segment)

static func point(p: Dictionary, loc: Array) -> Array:
	return [loc[0],middle(p,loc[0])+loc[1]]

static func position(p: Dictionary, loc: Array) -> Vector2:
	return Vector2(loc[0],middle(p,loc[0])+loc[1])

static func limit(p: Dictionary, v: Vector2) -> Vector2:
	v.x = clampf(v.x,0,p.end)
	var y := middle(p,v.x)
	var span := width(p,v.x)
	v.y = clampf(v.y,y-span,y+span)
	return v

static func patrol(h,e) -> bool:
	var p: Dictionary = h.data.path
	if e.mode != "approach" or e.pos.distance_to(h.pos) <= p.detect or e.flash > 0:
		return false
	var target: Vector2 = h.pair(e.cfg.at)
	target.x += p.patrol*e.cfg.get("side",1)
	if e.pos.distance_to(target) <= p.pace*h.DT:
		e.cfg.side = -e.cfg.get("side",1)
	e.face = e.pos.direction_to(target)
	e.moving = true
	e.pos = h.constrain(e.pos.move_toward(target,p.pace*h.DT))
	return true

static func visit(h) -> bool:
	var p: Dictionary = h.data.path
	if h.hp <= 0:
		return false
	if not h.wet and h.pos.distance_to(position(p,p.falls)) <= p.water_radius:
		h.wet = true
		h.restore(p.restore)
		h.kit.show("Waterfall used")
	if not h.saved and h.pos.distance_to(position(p,p.shrine)) <= p.touch:
		h.saved = true
		h.restore(float(p.get("shrine_restore",1.0)))
		h.kit.show("Shrine saved · HP full")
	return h.pos.distance_to(position(p,p.gate)) <= p.exit_radius
