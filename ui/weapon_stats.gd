extends RefCounted
## Pure stat calculation helper for weapon damage readouts and Shrine Forge previews.

const DEFAULT_MULT_PER_LEVEL: float = 0.15


static func mult_for_level(level: int, mult_per_level: float = DEFAULT_MULT_PER_LEVEL) -> float:
	return 1.0 + float(maxi(0, level)) * mult_per_level


static func summarize(
	weapon_def: Dictionary,
	fallback_spear: Dictionary,
	level: int = 0,
	mult_per_level: float = DEFAULT_MULT_PER_LEVEL
) -> Dictionary:
	var timing_raw: Variant = weapon_def.get("timing", fallback_spear)
	var timing: Dictionary = timing_raw if timing_raw is Dictionary else fallback_spear
	if timing.is_empty():
		timing = fallback_spear

	var moves_raw: Variant = timing.get("moves", [])
	var moves: Array = moves_raw if moves_raw is Array else []
	var heavy_raw: Variant = timing.get("heavy", {})
	var heavy: Dictionary = heavy_raw if heavy_raw is Dictionary else {}
	var counter_raw: Variant = timing.get("counter", {})
	var counter: Dictionary = counter_raw if counter_raw is Dictionary else {}
	var spin_raw: Variant = timing.get("spin", {})
	var spin: Dictionary = spin_raw if spin_raw is Dictionary else {}

	var first_move: Dictionary = moves[0] if moves.size() >= 1 and moves[0] is Dictionary else {}
	var combo_move: Dictionary = {}
	if moves.size() >= 3 and moves[2] is Dictionary:
		combo_move = moves[2]
	elif not moves.is_empty() and moves[moves.size() - 1] is Dictionary:
		combo_move = moves[moves.size() - 1]

	var safe_level: int = maxi(0, level)
	var mult: float = mult_for_level(safe_level, mult_per_level)
	var next_mult: float = mult_for_level(safe_level + 1, mult_per_level)

	var base_light: float = float(first_move.get("damage", 0))
	var base_combo: float = float(combo_move.get("damage", 0))
	var base_heavy: float = float(heavy.get("damage", 0))
	var base_counter: float = float(counter.get("damage", 0))
	var base_spin: float = float(spin.get("damage", 0))

	return {
		"id": str(weapon_def.get("id", "")),
		"name": str(weapon_def.get("name", "")),
		"pace": str(weapon_def.get("pace", "")),
		"skill": str(weapon_def.get("skill", "")),
		"level": safe_level,
		"bonus_pct": roundi((mult - 1.0) * 100.0),
		"light": roundi(base_light * mult),
		"combo": roundi(base_combo * mult),
		"heavy": roundi(base_heavy * mult),
		"counter": roundi(base_counter * mult),
		"spin": roundi(base_spin * mult),
		"poise": int(heavy.get("poise", 0)),
		"reach": int(heavy.get("reach", 0)),
		"windup": int(first_move.get("windup", 0)),
		"next_light": roundi(base_light * next_mult),
		"next_heavy": roundi(base_heavy * next_mult),
		"next_counter": roundi(base_counter * next_mult),
	}


static func has_stats(s: Dictionary) -> bool:
	return int(s.get("light", 0)) > 0 or int(s.get("heavy", 0)) > 0


static func format_tile(s: Dictionary) -> String:
	return "DMG %d  ·  HVY %d" % [int(s.get("light", 0)), int(s.get("heavy", 0))]


static func format_compact(s: Dictionary) -> String:
	var light: int = int(s.get("light", 0))
	var heavy: int = int(s.get("heavy", 0))
	var counter: int = int(s.get("counter", 0))
	var poise: int = int(s.get("poise", 0))
	var reach: int = int(s.get("reach", 0))
	var level: int = int(s.get("level", 0))
	var bonus_pct: int = int(s.get("bonus_pct", 0))
	var suffix: String = "  ·  LVL %d (+%d%%)" % [level, bonus_pct] if level > 0 else ""
	return "DMG %d  ·  HEAVY %d  ·  CTR %d  ·  POISE %d  ·  RNG %d%s" % [
		light,
		heavy,
		counter,
		poise,
		reach,
		suffix,
	]
