extends RefCounted
## Boss-slayer weapon powers / elemental boons simulation state.
## Data-driven via res://data/boons.json; decoupled from rendering nodes.

const CONFIG_PATH: String = "res://data/boons.json"
const EXECUTION_MOVE: String = "Execution"

const ID_FLAME_EDGE: String = "flame_edge"
const ID_BONE_SHATTER: String = "bone_shatter"
const ID_STORM_ARC: String = "storm_arc"
const ID_EMBER_NOVA: String = "ember_nova"
const ID_IRON_GUARD: String = "iron_guard"
const ID_SIPHON_FANG: String = "siphon_fang"
const ID_PHOENIX_DASH: String = "phoenix_dash"
const ID_VENOM_EDGE: String = "venom_edge"
const ID_THUNDER_CLEAVE: String = "thunder_cleave"
const ID_SOLAR_WRATH: String = "solar_wrath"

const FALLBACK_COLOR: String = "ffe2a0"
const FALLBACK_BADGE_PREFIX: String = "POWERS: "
const FALLBACK_BADGE_SEP: String = " · "
const FALLBACK_FLASH_TICKS: int = 3
const FALLBACK_BURST_TICKS: int = 18
const FALLBACK_DOT_TICKS: int = 12
const FALLBACK_DOT_RADIUS: float = 44.0
const FALLBACK_ARC_HIT_RADIUS: float = 52.0
const FALLBACK_CHAIN_JUMPS: int = 3
const FALLBACK_SIPHON_RADIUS: float = 68.0

var cfg: Dictionary = {}
var defs: Dictionary = {}
var boss_to_id: Dictionary = {}
var fx_cfg: Dictionary = {}

var unlocked: Array[String] = []
var burns: Array[Dictionary] = []
var poisons: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var arc_cd: int = 0
var combo_hits: int = 0
var last_event: String = ""
var time_ticks: int = 0


func _init(config_path: String = CONFIG_PATH) -> void:
	_load_config(config_path)


func _load_config(config_path: String) -> void:
	cfg.clear()
	defs.clear()
	boss_to_id.clear()
	fx_cfg.clear()
	if config_path.is_empty() or not FileAccess.file_exists(config_path):
		return
	var raw_text: String = FileAccess.get_file_as_string(config_path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return
	cfg = (parsed as Dictionary).duplicate(true)
	var raw_fx: Variant = cfg.get("fx", {})
	if raw_fx is Dictionary:
		fx_cfg = raw_fx as Dictionary
	var raw_boons: Variant = cfg.get("boons", {})
	if raw_boons is Dictionary:
		var boon_map: Dictionary = raw_boons as Dictionary
		for key_variant in boon_map.keys():
			var boon_id: String = str(key_variant)
			var raw_entry: Variant = boon_map[key_variant]
			if not (raw_entry is Dictionary):
				continue
			var entry: Dictionary = (raw_entry as Dictionary).duplicate(true)
			entry["id"] = str(entry.get("id", boon_id))
			defs[boon_id] = entry
			var boss_id: String = str(entry.get("boss_id", ""))
			if not boss_id.is_empty():
				boss_to_id[boss_id] = boon_id


func unlock_for_boss(boss_id: String) -> Dictionary:
	var boon_id: String = str(boss_to_id.get(boss_id, ""))
	if boon_id.is_empty() or unlocked.has(boon_id):
		return {}
	unlocked.append(boon_id)
	var entry: Dictionary = _entry(boon_id)
	last_event = "Unlocked %s" % str(entry.get("name", boon_id))
	return entry.duplicate(true)


func has(id: String) -> bool:
	return unlocked.has(id)


func get_boon(id: String) -> Dictionary:
	var entry: Dictionary = _entry(id)
	return {} if entry.is_empty() else entry.duplicate(true)


func names() -> Array[String]:
	var result: Array[String] = []
	for boon_id in unlocked:
		var entry: Dictionary = _entry(boon_id)
		result.append(str(entry.get("name", boon_id)))
	return result


func primary_color() -> Color:
	var fallback: String = str(fx_cfg.get("default_color", FALLBACK_COLOR))
	if unlocked.is_empty():
		return Color(fallback)
	var latest_id: String = unlocked[unlocked.size() - 1]
	return _boon_color(latest_id)


func badge_text() -> String:
	if unlocked.is_empty():
		return ""
	var icons := PackedStringArray()
	for boon_id in unlocked:
		var entry: Dictionary = _entry(boon_id)
		icons.append(str(entry.get("icon", boon_id.to_upper())))
	var prefix: String = str(fx_cfg.get("badge_prefix", FALLBACK_BADGE_PREFIX))
	var sep: String = str(fx_cfg.get("badge_sep", FALLBACK_BADGE_SEP))
	return prefix + sep.join(icons)


func damage_multiplier() -> float:
	return _product_stat("damage_mult")


func poise_multiplier() -> float:
	return _product_stat("poise_mult")


func incoming_multiplier() -> float:
	return _product_stat("damage_taken_mult")


func counter_multiplier() -> float:
	return _product_stat("counter_mult")


func on_player_hit(h, target, move: Dictionary, is_heavy: bool, is_counter: bool) -> void:
	if h == null or target == null or unlocked.is_empty():
		return
	if not str(h.result).is_empty():
		return
	var move_name: String = str(move.get("name", ""))
	var is_execution: bool = move_name == EXECUTION_MOVE
	var target_pos: Vector2 = target.pos
	if not is_execution:
		combo_hits += 1

	if has(ID_FLAME_EDGE) and _is_hittable(target):
		_apply_burn(target)

	if has(ID_VENOM_EDGE) and _is_hittable(target):
		_apply_venom(target)

	if has(ID_BONE_SHATTER) and (is_heavy or is_counter):
		_trigger_bone_shatter(h, target, target_pos)

	if has(ID_STORM_ARC) and arc_cd <= 0:
		_trigger_storm_arc(h, target)

	if has(ID_EMBER_NOVA) and not is_execution:
		var nova_cfg: Dictionary = _sub_cfg(ID_EMBER_NOVA, "nova")
		var every: int = maxi(1, int(nova_cfg.get("every", 3)))
		if combo_hits % every == 0:
			_trigger_ember_nova(h, target, target_pos, nova_cfg)

	if has(ID_SIPHON_FANG) and (is_counter or is_execution):
		_trigger_siphon(h, target_pos)

	if has(ID_THUNDER_CLEAVE) and is_heavy:
		_trigger_thunder_cleave(h, target, target_pos)


func on_dodge(h) -> void:
	if h == null or not has(ID_PHOENIX_DASH):
		return
	if not str(h.result).is_empty():
		return
	var dash_cfg: Dictionary = _sub_cfg(ID_PHOENIX_DASH, "dash")
	var dmg: int = int(dash_cfg.get("damage", 0))
	var radius: float = float(dash_cfg.get("radius", 0.0))
	var life: int = int(dash_cfg.get("burst_ticks", _default_burst_ticks()))
	var origin: Vector2 = h.pos
	var targets: Array = _foes_in_radius(h, origin, radius, null)
	last_event = str(_entry(ID_PHOENIX_DASH).get("name", "Phoenix Dash"))
	for actor in targets:
		_deal_bonus(h, actor, dmg)
	_push_burst("phoenix", origin, radius, _boon_color(ID_PHOENIX_DASH), life)


func tick(h) -> void:
	time_ticks += 1
	arc_cd = maxi(0, arc_cd - 1)
	_tick_bursts()
	if h == null or not str(h.result).is_empty():
		return
	_tick_dots(h, burns, false)
	_tick_dots(h, poisons, true)


func reset_runtime() -> void:
	burns.clear()
	poisons.clear()
	bursts.clear()
	arc_cd = 0
	combo_hits = 0
	last_event = ""


func export_ids() -> Array:
	var exported: Array = []
	for boon_id in unlocked:
		exported.append(boon_id)
	return exported


func import_ids(ids: Array) -> void:
	unlocked.clear()
	for raw_id in ids:
		if not (raw_id is String):
			continue
		var boon_id: String = raw_id as String
		if defs.has(boon_id) and not unlocked.has(boon_id):
			unlocked.append(boon_id)
	reset_runtime()


func _entry(boon_id: String) -> Dictionary:
	var raw: Variant = defs.get(boon_id, {})
	return raw as Dictionary if raw is Dictionary else {}


func _sub_cfg(boon_id: String, key: String) -> Dictionary:
	var entry: Dictionary = _entry(boon_id)
	var raw: Variant = entry.get(key, {})
	return raw as Dictionary if raw is Dictionary else {}


func _boon_color(boon_id: String) -> Color:
	var fallback: String = str(fx_cfg.get("default_color", FALLBACK_COLOR))
	var entry: Dictionary = _entry(boon_id)
	return Color(str(entry.get("color", fallback)))


func _default_burst_ticks() -> int:
	return maxi(1, int(fx_cfg.get("default_burst_ticks", FALLBACK_BURST_TICKS)))


func _product_stat(stat_key: String) -> float:
	var total: float = 1.0
	for boon_id in unlocked:
		var entry: Dictionary = _entry(boon_id)
		total *= float(entry.get(stat_key, 1.0))
	return total


func _apply_burn(target) -> void:
	var burn_cfg: Dictionary = _sub_cfg(ID_FLAME_EDGE, "burn")
	var dmg: int = int(burn_cfg.get("damage", 0))
	var interval: int = maxi(1, int(burn_cfg.get("interval", 24)))
	var duration: int = maxi(1, int(burn_cfg.get("duration", 120)))
	var color: Color = _boon_color(ID_FLAME_EDGE)
	var found: Dictionary = _find_dot(burns, target)
	if not found.is_empty():
		found["left"] = duration
		found["damage"] = dmg
		found["interval"] = interval
	else:
		burns.append({
			"target": target,
			"damage": dmg,
			"interval": interval,
			"left": duration,
			"next": interval,
			"color": color,
		})
	var puff_radius: float = float(fx_cfg.get("flame_hit_radius", FALLBACK_DOT_RADIUS))
	var puff_ticks: int = int(fx_cfg.get("flame_hit_ticks", FALLBACK_DOT_TICKS))
	_push_burst("flame", target.pos, puff_radius, color, puff_ticks)
	last_event = str(_entry(ID_FLAME_EDGE).get("name", "Flame Edge"))


func _apply_venom(target) -> void:
	var venom_cfg: Dictionary = _sub_cfg(ID_VENOM_EDGE, "venom")
	var dmg: int = int(venom_cfg.get("damage", 0))
	var max_stacks: int = maxi(1, int(venom_cfg.get("max_stacks", 4)))
	var interval: int = maxi(1, int(venom_cfg.get("interval", 30)))
	var duration: int = maxi(1, int(venom_cfg.get("duration", 150)))
	var color: Color = _boon_color(ID_VENOM_EDGE)
	var stacks: int = 1
	var found: Dictionary = _find_dot(poisons, target)
	if not found.is_empty():
		stacks = mini(int(found.get("stacks", 1)) + 1, max_stacks)
		found["stacks"] = stacks
		found["left"] = duration
		found["damage"] = dmg
		found["interval"] = interval
		found["max_stacks"] = max_stacks
	else:
		poisons.append({
			"target": target,
			"damage": dmg,
			"stacks": stacks,
			"max_stacks": max_stacks,
			"interval": interval,
			"left": duration,
			"next": interval,
			"color": color,
		})
	var puff_radius: float = float(fx_cfg.get("venom_hit_radius", FALLBACK_DOT_RADIUS))
	var puff_ticks: int = int(fx_cfg.get("venom_hit_ticks", FALLBACK_DOT_TICKS))
	_push_burst("venom", target.pos, puff_radius, color, puff_ticks)
	last_event = "Venom ×%d" % stacks


func _trigger_bone_shatter(h, target, center: Vector2) -> void:
	var shock_cfg: Dictionary = _sub_cfg(ID_BONE_SHATTER, "shock")
	var dmg: int = int(shock_cfg.get("damage", 0))
	var radius: float = float(shock_cfg.get("radius", 0.0))
	var life: int = int(shock_cfg.get("burst_ticks", _default_burst_ticks()))
	var targets: Array = _foes_in_radius(h, center, radius, target)
	last_event = str(_entry(ID_BONE_SHATTER).get("name", "Bone Shatter"))
	for actor in targets:
		_deal_bonus(h, actor, dmg)
	_push_burst("shock", center, radius, _boon_color(ID_BONE_SHATTER), life)


func _trigger_storm_arc(h, target) -> void:
	var arc_cfg: Dictionary = _sub_cfg(ID_STORM_ARC, "arc")
	var dmg: int = int(arc_cfg.get("damage", 0))
	var radius: float = float(arc_cfg.get("radius", 0.0))
	var cooldown: int = maxi(0, int(arc_cfg.get("cooldown", 0)))
	var life: int = int(arc_cfg.get("burst_ticks", _default_burst_ticks()))
	var hit_radius: float = float(fx_cfg.get("arc_hit_radius", FALLBACK_ARC_HIT_RADIUS))
	var max_jumps: int = maxi(0, int(fx_cfg.get("chain_max_jumps", FALLBACK_CHAIN_JUMPS)))
	var color: Color = _boon_color(ID_STORM_ARC)

	arc_cd = cooldown
	last_event = str(_entry(ID_STORM_ARC).get("name", "Storm Arc"))
	var struck: Array = []
	var origin: Vector2 = target.pos
	if _is_hittable(target):
		_deal_bonus(h, target, dmg)
		struck.append(target)
		_push_arc_burst(h.pos, target.pos, hit_radius, color, life)

	var remaining_jumps: int = max_jumps
	while remaining_jumps > 0:
		var next_target: Variant = _find_nearest_unzapped(h, origin, radius, struck)
		if next_target == null:
			break
		_deal_bonus(h, next_target, dmg)
		struck.append(next_target)
		_push_arc_burst(origin, next_target.pos, hit_radius, color, life)
		origin = next_target.pos
		remaining_jumps -= 1


func _trigger_ember_nova(h, target, center: Vector2, nova_cfg: Dictionary) -> void:
	var dmg: int = int(nova_cfg.get("damage", 0))
	var radius: float = float(nova_cfg.get("radius", 0.0))
	var life: int = int(nova_cfg.get("burst_ticks", _default_burst_ticks()))
	var targets: Array = _foes_in_radius(h, center, radius, target)
	last_event = str(_entry(ID_EMBER_NOVA).get("name", "Ember Nova"))
	for actor in targets:
		_deal_bonus(h, actor, dmg)
	_push_burst("nova", center, radius, _boon_color(ID_EMBER_NOVA), life)


func _trigger_siphon(h, from_pos: Vector2) -> void:
	var siphon_cfg: Dictionary = _sub_cfg(ID_SIPHON_FANG, "siphon")
	var heal_amount: int = maxi(0, int(siphon_cfg.get("heal_amount", 0)))
	var radius: float = float(siphon_cfg.get("radius", fx_cfg.get("siphon_radius", FALLBACK_SIPHON_RADIUS)))
	var life: int = int(siphon_cfg.get("burst_ticks", _default_burst_ticks()))
	var max_hp: int = int(h.player.get("health", h.hp))
	var before_hp: int = int(h.hp)
	h.hp = mini(max_hp, before_hp + heal_amount)
	var healed: int = int(h.hp) - before_hp
	if healed > 0 and h.has_method("emit_dmg"):
		h.emit_dmg(h.pos, healed, "heal", "Siphon")
	bursts.append({
		"kind": "siphon",
		"pos": h.pos,
		"from": from_pos,
		"to": h.pos,
		"radius": radius,
		"color": _boon_color(ID_SIPHON_FANG),
		"age": 0,
		"life": maxi(1, life),
	})
	last_event = ("Siphon +%d" % healed) if healed > 0 else str(_entry(ID_SIPHON_FANG).get("name", "Siphon Fang"))


func _trigger_thunder_cleave(h, target, center: Vector2) -> void:
	var cleave_cfg: Dictionary = _sub_cfg(ID_THUNDER_CLEAVE, "cleave")
	var dmg: int = int(cleave_cfg.get("damage", 0))
	var radius: float = float(cleave_cfg.get("radius", 0.0))
	var life: int = int(cleave_cfg.get("burst_ticks", _default_burst_ticks()))
	var targets: Array = _foes_in_radius(h, center, radius, target)
	last_event = str(_entry(ID_THUNDER_CLEAVE).get("name", "Thunder Cleave"))
	for actor in targets:
		_deal_bonus(h, actor, dmg)
	_push_burst("cleave", center, radius, _boon_color(ID_THUNDER_CLEAVE), life)


func _tick_bursts() -> void:
	var fallback_life: int = _default_burst_ticks()
	for i in range(bursts.size() - 1, -1, -1):
		var burst: Dictionary = bursts[i]
		var next_age: int = int(burst.get("age", 0)) + 1
		burst["age"] = next_age
		if next_age >= int(burst.get("life", fallback_life)):
			bursts.remove_at(i)


func _tick_dots(h, pool: Array[Dictionary], is_venom: bool) -> void:
	var dot_radius: float = float(fx_cfg.get("dot_burst_radius", FALLBACK_DOT_RADIUS))
	var dot_ticks: int = int(fx_cfg.get("dot_burst_ticks", FALLBACK_DOT_TICKS))
	var kind: String = "venom" if is_venom else "flame"
	for i in range(pool.size() - 1, -1, -1):
		var entry: Dictionary = pool[i]
		var target: Variant = entry.get("target")
		if not _is_hittable(target):
			pool.remove_at(i)
			continue
		var left: int = int(entry.get("left", 0)) - 1
		var next_tick: int = int(entry.get("next", 1)) - 1
		entry["left"] = left
		if next_tick <= 0:
			var stacks: int = int(entry.get("stacks", 1)) if is_venom else 1
			var raw_dmg: int = int(entry.get("damage", 0)) * stacks
			last_event = "Venom" if is_venom else "Burn"
			var dealt_now: int = _deal_bonus(h, target, raw_dmg)
			if dealt_now > 0:
				var fallback_col: String = str(fx_cfg.get("default_color", FALLBACK_COLOR))
				var col: Color = entry.get("color", Color(fallback_col)) as Color
				_push_burst(kind, target.pos, dot_radius, col, dot_ticks)
			next_tick = maxi(1, int(entry.get("interval", 1)))
		entry["next"] = next_tick
		if left <= 0 or int(target.hp) <= 0:
			pool.remove_at(i)


func _find_dot(pool: Array[Dictionary], target) -> Dictionary:
	for entry in pool:
		if entry.get("target") == target:
			return entry
	return {}


func _foes_in_radius(h, center: Vector2, radius: float, fallback_target) -> Array:
	var result: Array = []
	var has_foes: bool = h.foes != null and not h.foes.is_empty()
	if has_foes:
		for actor in h.foes:
			if _is_hittable(actor) and center.distance_to(actor.pos) <= radius:
				result.append(actor)
	elif fallback_target != null and _is_hittable(fallback_target) and center.distance_to(fallback_target.pos) <= radius:
		result.append(fallback_target)
	return result


func _find_nearest_unzapped(h, origin: Vector2, radius: float, struck: Array) -> Variant:
	if h.foes == null or h.foes.is_empty():
		return null
	var nearest: Variant = null
	var best_dist: float = radius
	for actor in h.foes:
		if actor in struck or not _is_hittable(actor):
			continue
		var dist: float = origin.distance_to(actor.pos)
		if dist <= best_dist:
			best_dist = dist
			nearest = actor
	return nearest


func _is_hittable(actor) -> bool:
	if actor == null or int(actor.hp) <= 0:
		return false
	if actor.has_method("buried") and bool(actor.buried()):
		return false
	var mode_val: Variant = actor.get("mode")
	if mode_val is String:
		var mode_str: String = mode_val as String
		if mode_str == "transition" or mode_str == "evade":
			return false
	return true


func _deal_bonus(h, actor, raw_damage: int) -> int:
	if not _is_hittable(actor) or raw_damage <= 0:
		return 0
	var dmg: int = raw_damage
	if h.data is Dictionary and (h.data as Dictionary).has("path"):
		var path_cfg: Variant = (h.data as Dictionary)["path"]
		if path_cfg is Dictionary and (path_cfg as Dictionary).has("max_damage"):
			dmg = clampi(dmg, 0, int((path_cfg as Dictionary)["max_damage"]))
	var is_training: bool = bool(h.training)
	if is_training:
		dmg = mini(dmg, maxi(0, int(actor.hp) - 1))
	else:
		dmg = mini(dmg, int(actor.hp))
	if dmg <= 0:
		return 0
	actor.hp = maxi(1 if is_training else 0, int(actor.hp) - dmg)
	h.dealt = int(h.dealt) + dmg
	h.score = int(h.score) + dmg
	if h.has_method("emit_dmg"):
		h.emit_dmg(actor.pos, dmg, "boon", last_event)
	var flash_min: int = int(fx_cfg.get("flash_ticks", FALLBACK_FLASH_TICKS))
	actor.flash = maxi(int(actor.flash), flash_min)
	return dmg


func _push_burst(kind: String, pos: Vector2, radius: float, color: Color, life: int) -> void:
	bursts.append({
		"kind": kind,
		"pos": pos,
		"radius": radius,
		"color": color,
		"age": 0,
		"life": maxi(1, life),
	})


func _push_arc_burst(from_pos: Vector2, to_pos: Vector2, radius: float, color: Color, life: int) -> void:
	bursts.append({
		"kind": "arc",
		"pos": to_pos,
		"from": from_pos,
		"to": to_pos,
		"radius": radius,
		"color": color,
		"age": 0,
		"life": maxi(1, life),
	})
