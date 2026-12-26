extends RefCounted

var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json"))
var index := 0
var on_path := false
var checkpoint := false
var stock := 0
var life := 0
var boons: Array = []
var bonus_hp := 0
var teeth := 0
var last_teeth_drop := 0
var last_hp_gain := 0
var weapon_levels := {}
var rng := RandomNumberGenerator.new()
var save_path := ""
const Boons = preload("res://simulation/boons.gd")
const SAVE_VERSION: int = 3

func _init() -> void:
	rng.randomize()

func effective_max_hp(base_hp := -1) -> int:
	var prog: Dictionary = cfg.progression
	var base: int = int(prog.base_hp) if base_hp < 0 else base_hp
	return mini(int(prog.max_hp),base+bonus_hp)

func weapon_level(weapon_id: String) -> int:
	var max_lv: int = int(cfg.progression.teeth.max_level)
	return clampi(int(weapon_levels.get(weapon_id,0)),0,max_lv)

func weapon_damage_mult(weapon_id: String) -> float:
	var per_lv: float = float(cfg.progression.teeth.damage_mult_per_level)
	return 1.0 + float(weapon_level(weapon_id))*per_lv

func can_upgrade_weapon(weapon_id: String, at_shrine: bool) -> bool:
	if not at_shrine or weapon_id.is_empty():
		return false
	var t_cfg: Dictionary = cfg.progression.teeth
	return teeth >= int(t_cfg.cost) and weapon_level(weapon_id) < int(t_cfg.max_level)

func upgrade_weapon(weapon_id: String, at_shrine: bool) -> bool:
	if not can_upgrade_weapon(weapon_id,at_shrine):
		return false
	teeth -= int(cfg.progression.teeth.cost)
	weapon_levels[weapon_id] = weapon_level(weapon_id) + 1
	save_state()
	return true

func roll_teeth(custom_rng: RandomNumberGenerator = null) -> int:
	var t_cfg: Dictionary = cfg.progression.teeth
	var min_d: int = int(t_cfg.min_drop)
	var max_d: int = int(t_cfg.max_drop)
	var weights: Array = t_cfg.weights
	var count: int = maxi(1,max_d-min_d+1)
	var total := 0
	for i in count:
		total += maxi(0,int(weights[i])) if i < weights.size() else 0
	if total <= 0:
		return min_d
	var gen: RandomNumberGenerator = custom_rng if custom_rng != null else rng
	var pick: int = gen.randi_range(0,total-1)
	var acc := 0
	for i in count:
		acc += maxi(0,int(weights[i])) if i < weights.size() else 0
		if pick < acc:
			return min_d + i
	return max_d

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
	var prog: Dictionary = cfg.progression
	var max_bonus: int = maxi(0,int(prog.max_hp)-int(prog.base_hp))
	bonus_hp = clampi(int(parsed.get("bonus_hp",0)),0,max_bonus)
	teeth = maxi(0,int(parsed.get("teeth",0)))
	last_teeth_drop = maxi(0,int(parsed.get("last_teeth_drop",0)))
	last_hp_gain = maxi(0,int(parsed.get("last_hp_gain",0)))
	var saved_levels: Variant = parsed.get("weapon_levels",{})
	weapon_levels = {}
	if saved_levels is Dictionary:
		var max_lv: int = int(prog.teeth.max_level)
		var level_map: Dictionary = saved_levels
		for key_var in level_map.keys():
			weapon_levels[str(key_var)] = clampi(int(level_map[key_var]),0,max_lv)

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
	file.store_string(JSON.stringify({"version":SAVE_VERSION,"index":index,"on_path":on_path,"checkpoint":checkpoint,"stock":stock,"life":life,"boons":boons,"bonus_hp":bonus_hp,"teeth":teeth,"weapon_levels":weapon_levels,"last_teeth_drop":last_teeth_drop,"last_hp_gain":last_hp_gain}))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(save_path))

func finish(h) -> void:
	if h.result != "Hunt complete":
		life = 0
		stock = 0
		last_teeth_drop = 0
		last_hp_gain = 0
		on_path = index > 0
		save_state()
		return
	stock = h.materials
	life = h.hp
	if not on_path:
		var prog: Dictionary = cfg.progression
		var base_hp: int = int(prog.base_hp)
		var max_bonus: int = maxi(0,int(prog.max_hp)-base_hp)
		var prev_bonus: int = bonus_hp
		bonus_hp = mini(max_bonus,bonus_hp+int(prog.hp_per_boss))
		last_hp_gain = bonus_hp - prev_bonus
		life = mini(effective_max_hp(base_hp),int(h.hp)+last_hp_gain)
		last_teeth_drop = roll_teeth()
		teeth += last_teeth_drop
		var notes := PackedStringArray()
		if last_hp_gain > 0:
			notes.append("+%d MAX HP" % last_hp_gain)
		if last_teeth_drop > 0:
			notes.append("+%d TEETH" % last_teeth_drop)
		var cleared_boss: String = cfg.bosses[index]
		var reg := Boons.new()
		reg.import_ids(boons)
		var earned := reg.unlock_for_boss(cleared_boss)
		if not earned.is_empty():
			boons = reg.export_ids()
			notes.append("NEW POWER: "+str(earned.name).to_upper())
		if not notes.is_empty():
			h.kit.show(" · ".join(notes))
		stock = int(cfg.heal.get("boss_refill",cfg.heal.capacity))
		index += 1
		checkpoint = false
	on_path = not on_path
	save_state()

func prepare(room: Dictionary, roster: Array) -> void:
	var prog: Dictionary = cfg.progression
	var t_cfg: Dictionary = prog.teeth
	room.heal = cfg.heal
	room.boons = boons.duplicate()
	room.bonus_hp = bonus_hp
	room.max_hp_cap = int(prog.max_hp)
	room.weapon_levels = weapon_levels.duplicate()
	room.teeth = teeth
	room.teeth_cost = int(t_cfg.cost)
	room.teeth_mult_per_level = float(t_cfg.damage_mult_per_level)
	room.teeth_max_level = int(t_cfg.max_level)
	room.shrine_radius = float(t_cfg.shrine_radius)
	room.last_teeth_drop = last_teeth_drop
	room.last_hp_gain = last_hp_gain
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
		var min_rest_mult: float = float(cfg.get("min_rest_mult",0.72))
		for key in ["health","poise","damage","speed","rest"]:
			if tier.has(key) and scale.has(key):
				scale[key] = maxf(min_rest_mult,float(scale[key])+float(tier[key])*step)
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

static func at_shrine(h) -> bool:
	return h != null and h.data.has("path") and h.pos.distance_to(position(h.data.path,h.data.path.shrine)) <= float(h.data.get("shrine_radius",h.data.path.touch))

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
