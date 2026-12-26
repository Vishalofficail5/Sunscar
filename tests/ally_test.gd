extends SceneTree
## Headless unit test for Harewarden ally simulation and visual module safety.

const Hunt = preload("res://simulation/hunt.gd")
const Ally = preload("res://simulation/ally.gd")
const AllyVisual = preload("res://visuals/ally.gd")

const HUNT_CONFIG_PATH: String = "res://data/hunt.json"
const BOSS_CONFIG_PATH: String = "res://data/void_regent.json"
const MAX_SIM_TICKS: int = 240
const SPAWN_OFFSET: Vector2 = Vector2(-310.0, 36.0)


func _initialize() -> void:
	var failures: Array[String] = []

	var hunt_text: String = FileAccess.get_file_as_string(HUNT_CONFIG_PATH)
	var boss_text: String = FileAccess.get_file_as_string(BOSS_CONFIG_PATH)
	var raw_hunt: Variant = JSON.parse_string(hunt_text)
	var raw_boss: Variant = JSON.parse_string(boss_text)
	if not (raw_hunt is Dictionary) or not (raw_boss is Dictionary):
		printerr("FAIL: could not parse hunt.json or void_regent.json")
		quit(1)
		return
	var hunt_cfg: Dictionary = (raw_hunt as Dictionary).duplicate(true)
	var boss_cfg: Dictionary = raw_boss as Dictionary
	hunt_cfg["enemy"] = boss_cfg
	var h := Hunt.new(hunt_cfg, int(hunt_cfg["arena"]["seed"]))
	var start_hp: int = int(h.enemy.hp)
	var start_poise: int = int(h.enemy.poise)

	var ally_cfg: Dictionary = {
		"speed": 260.0,
		"attack_range": 185.0,
		"leash_range": 340.0,
		"windup_ticks": 20,
		"slash_ticks": 14,
		"recover_ticks": 24,
		"stagger_ticks": 12,
		"damage": 24,
		"poise_damage": 18,
		"size": 168.0,
		"atlas": "hare_warden",
		"name": "Harewarden",
	}

	var spawn: Vector2 = h.constrain(h.enemy.pos + SPAWN_OFFSET)
	var ally := Ally.new(ally_cfg, spawn)
	_check(failures, ally.state_label() == "IDLE", "initial state should be IDLE")
	_check(failures, ally.frame == 0, "initial frame should be 0")

	var seen_states: Dictionary = {ally.state_label(): true}
	var saw_windup_frame := false
	var saw_slash_frame := false
	var saw_recover_after_slash := false
	var saw_hit_marker := false
	var saw_flash := false
	var entered_slash := false

	for _tick in range(MAX_SIM_TICKS):
		h.markers.clear()
		ally.step(h)
		var label: String = ally.state_label()
		seen_states[label] = true
		if label == "WINDUP" and ally.frame == 1:
			saw_windup_frame = true
		if label == "SLASH":
			entered_slash = true
			if ally.frame == 2:
				saw_slash_frame = true
		if entered_slash and label == "RECOVER" and ally.frame == 0:
			saw_recover_after_slash = true
		if h.markers.has("ally_hit"):
			saw_hit_marker = true
			if int(h.enemy.flash) >= 4:
				saw_flash = true
		if saw_recover_after_slash and ally.total_damage > 0:
			break

	_check(failures, seen_states.has("APPROACH"), "ally should transition through APPROACH")
	_check(failures, seen_states.has("WINDUP"), "ally should transition through WINDUP")
	_check(failures, seen_states.has("SLASH"), "ally should transition through SLASH")
	_check(failures, seen_states.has("RECOVER"), "ally should transition through RECOVER")
	_check(failures, saw_windup_frame, "WINDUP must use frame 1")
	_check(failures, saw_slash_frame, "SLASH must use frame 2")
	_check(failures, saw_recover_after_slash, "RECOVER must use frame 0 after SLASH")
	_check(failures, saw_hit_marker, "SLASH should emit ally_hit marker")
	_check(failures, ally.total_damage == int(ally_cfg["damage"]), "ally should deal exactly one slash worth of damage per swing")
	_check(failures, int(h.enemy.hp) == start_hp - int(ally_cfg["damage"]), "boss hp should drop by slash damage")
	_check(failures, int(h.dealt) == int(ally_cfg["damage"]), "hunt.dealt should record ally damage")
	_check(failures, int(h.score) == int(ally_cfg["damage"]), "hunt.score should record ally damage")
	_check(failures, int(h.enemy.poise) == start_poise - int(ally_cfg["poise_damage"]), "boss poise should drop by poise_damage")
	_check(failures, saw_flash, "boss hit flash should be at least 4 on ally_hit")

	# Verify recovery returns to APPROACH cleanly.
	for _tick in range(int(ally_cfg["recover_ticks"]) + 2):
		ally.step(h)
		if ally.state_label() == "APPROACH":
			break
	_check(failures, ally.state_label() == "APPROACH", "RECOVER should return to APPROACH")

	# Verify stagger sets STAGGER + frame 3 and recovers back to APPROACH.
	ally.stagger()
	_check(failures, ally.state_label() == "STAGGER", "stagger() should enter STAGGER")
	_check(failures, ally.frame == 3, "stagger() should set frame == 3")
	var timer_before: int = ally.timer
	ally.stagger()
	_check(failures, ally.timer == timer_before, "stagger() should not reset while already staggered")
	for _tick in range(int(ally_cfg["stagger_ticks"])):
		ally.step(h)
	_check(failures, ally.state_label() == "APPROACH", "STAGGER should expire into APPROACH")

	# Verify ally does not act when hunt has a result or boss is defeated.
	var hp_snapshot: int = int(h.enemy.hp)
	h.result = "Hunt complete"
	var state_snapshot: String = ally.state_label()
	ally.step(h)
	_check(failures, ally.state_label() == state_snapshot and int(h.enemy.hp) == hp_snapshot, "ally should pause when hunt.result is set")

	# Verify default config fallback works with empty dictionary.
	var default_ally := Ally.new({}, Vector2.ZERO)
	_check(failures, default_ally.atlas == "hare_warden", "default atlas should be hare_warden")
	_check(failures, default_ally.name == "Harewarden", "default name should be Harewarden")
	_check(failures, float(default_ally.cfg["size"]) == 168.0, "default size should be 168.0")

	# Verify visual safe-guard when atlas is missing.
	var dummy_canvas := _DummyCanvas.new()
	AllyVisual.draw(dummy_canvas, default_ally)
	_check(failures, dummy_canvas.draw_calls == 0, "visual draw must return safely when atlas is missing")

	if failures.is_empty():
		print("ALLY_TESTS_OK")
		quit(0)
	else:
		for msg in failures:
			printerr("FAIL: " + msg)
		quit(1)


func _check(failures: Array[String], condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


class _DummyCanvas:
	var art: Dictionary = {}
	var projection: float = 0.68
	var draw_calls: int = 0

	func screen(p: Vector2) -> Vector2:
		return p
