extends SceneTree
## Headless unit test for Boss-Slayer weapon powers / elemental boons system.

const Hunt = preload("res://simulation/hunt.gd")
const Predator = preload("res://simulation/predator.gd")
const Boons = preload("res://simulation/boons.gd")
const BoonsVisual = preload("res://visuals/boons.gd")

const HUNT_CONFIG_PATH: String = "res://data/hunt.json"
const BOSS_MAPPING: Dictionary = {
	"dusk_talon": "flame_edge",
	"bone_bellower": "bone_shatter",
	"brineback": "storm_arc",
	"kilnfang": "ember_nova",
	"matriarch": "iron_guard",
	"leviathan": "siphon_fang",
	"cinderwing": "phoenix_dash",
	"blight_stalker": "venom_edge",
	"skybreaker_titan": "thunder_cleave",
	"sun_eater": "solar_wrath",
}


func _initialize() -> void:
	var failures: Array[String] = []

	var hunt_cfg: Dictionary = _load_dict(HUNT_CONFIG_PATH)
	if hunt_cfg.is_empty():
		printerr("FAIL: could not parse hunt.json")
		quit(1)
		return

	_test_catalog_and_unlock(failures)
	_test_flame_edge(failures, hunt_cfg)
	_test_bone_shatter(failures, hunt_cfg)
	_test_storm_arc(failures, hunt_cfg)
	_test_ember_nova(failures, hunt_cfg)
	_test_iron_guard(failures)
	_test_siphon_fang(failures, hunt_cfg)
	_test_phoenix_dash(failures, hunt_cfg)
	_test_venom_edge(failures, hunt_cfg)
	_test_thunder_cleave(failures, hunt_cfg)
	_test_solar_wrath(failures)
	_test_reset_and_persistence(failures, hunt_cfg)
	_test_visuals(failures)

	if failures.is_empty():
		print("BOONS_TESTS_OK")
		quit(0)
	else:
		for msg in failures:
			printerr("FAIL: " + msg)
		quit(1)


func _load_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return (parsed as Dictionary).duplicate(true) if parsed is Dictionary else {}


func _make_hunt(hunt_cfg: Dictionary) -> Hunt:
	var cfg: Dictionary = hunt_cfg.duplicate(true)
	var h := Hunt.new(cfg, int(cfg["arena"]["seed"]))
	h.enemy.hp = 1000
	return h


func _make_extra_foe(hunt_cfg: Dictionary, pos: Vector2, hp_val: int = 300) -> Predator:
	var enemy_cfg: Dictionary = (hunt_cfg["enemy"] as Dictionary).duplicate(true)
	enemy_cfg["health"] = hp_val
	var foe := Predator.new(enemy_cfg, pos, 17)
	foe.hp = hp_val
	return foe


func _count_bursts(boons: Boons, kind: String) -> int:
	var count: int = 0
	for b in boons.bursts:
		if str(b.get("kind", "")) == kind:
			count += 1
	return count


func _test_catalog_and_unlock(failures: Array[String]) -> void:
	var boons := Boons.new()
	_check(failures, boons.defs.size() == 10, "expected exactly 10 boons in data/boons.json")
	_check(failures, boons.badge_text().is_empty(), "empty badge_text when no boons unlocked")
	for boss_id in BOSS_MAPPING.keys():
		var expected_id: String = str(BOSS_MAPPING[boss_id])
		var got: Dictionary = boons.unlock_for_boss(str(boss_id))
		_check(failures, str(got.get("id", "")) == expected_id, "boss %s should unlock %s" % [boss_id, expected_id])
		_check(failures, boons.has(expected_id), "boons.has(%s) should be true" % expected_id)
		var dup: Dictionary = boons.unlock_for_boss(str(boss_id))
		_check(failures, dup.is_empty(), "duplicate unlock for %s should return empty dict" % boss_id)
	_check(failures, boons.unlocked.size() == 10, "no duplicate unlocks allowed")
	_check(failures, boons.names().size() == 10, "names() should return all 10 names")
	_check(failures, boons.unlock_for_boss("void_regent").is_empty(), "unmapped boss should return empty dict")
	var badge: String = boons.badge_text()
	_check(failures, badge.begins_with("POWERS: "), "badge_text should begin with POWERS: ")
	_check(failures, badge.contains("FLAME") and badge.contains("SOLAR"), "badge_text should contain unlocked icons")


func _test_flame_edge(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	var unlocked_cfg: Dictionary = boons.unlock_for_boss("dusk_talon")
	_check(failures, str(unlocked_cfg.get("id", "")) == "flame_edge", "dusk_talon unlocks flame_edge")
	_check(failures, boons.primary_color().is_equal_approx(Color("ff6b2b")), "primary_color matches flame_edge")

	var start_hp: int = h.enemy.hp
	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, boons.burns.size() == 1, "flame_edge hit applies 1 burn entry")
	_check(failures, h.enemy.hp == start_hp, "flame_edge initial application does not double-hit")

	for _i in range(23):
		boons.tick(h)
	_check(failures, h.enemy.hp == start_hp, "burn must not tick before tick 24")
	boons.tick(h)
	_check(failures, h.enemy.hp == start_hp - 6, "burn deals 6 damage at tick 24")
	_check(failures, h.dealt == 6 and h.score == 6, "burn updates h.dealt and h.score")

	for _i in range(96):
		boons.tick(h)
	_check(failures, h.enemy.hp == start_hp - 30, "burn deals 5 ticks * 6 = 30 damage over 120 ticks")
	_check(failures, boons.burns.is_empty(), "burn expires after 120 ticks")


func _test_bone_shatter(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	boons.unlock_for_boss("bone_bellower")
	_check(failures, is_equal_approx(boons.poise_multiplier(), 1.25), "bone_shatter poise_mult == 1.25")

	var start_hp: int = h.enemy.hp
	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, h.enemy.hp == start_hp and _count_bursts(boons, "shock") == 0, "light hit must not trigger bone_shatter")

	boons.on_player_hit(h, h.enemy, {"name": "Charged thrust"}, true, false)
	_check(failures, h.enemy.hp == start_hp - 14, "heavy hit deals 14 bone_shatter shock damage")
	_check(failures, _count_bursts(boons, "shock") == 1, "heavy hit spawns shock burst")

	boons.on_player_hit(h, h.enemy, {"name": "Counter"}, false, true)
	_check(failures, h.enemy.hp == start_hp - 28, "counter hit deals 14 bone_shatter shock damage")
	_check(failures, _count_bursts(boons, "shock") == 2, "counter hit spawns shock burst")


func _test_storm_arc(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var near_foe := _make_extra_foe(hunt_cfg, h.enemy.pos + Vector2(180.0, 0.0), 200)
	var far_foe := _make_extra_foe(hunt_cfg, h.enemy.pos + Vector2(0.0, 360.0), 200)
	h.foes.append(near_foe)
	h.foes.append(far_foe)

	var boons := Boons.new()
	boons.unlock_for_boss("brineback")
	var e_hp: int = h.enemy.hp
	var near_hp: int = near_foe.hp
	var far_hp: int = far_foe.hp

	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, h.enemy.hp == e_hp - 10, "storm_arc zaps primary target for 10")
	_check(failures, near_foe.hp == near_hp - 10, "storm_arc chains to nearby foe within 220px")
	_check(failures, far_foe.hp == far_hp, "storm_arc does not chain beyond 220px")
	_check(failures, boons.arc_cd == 36, "storm_arc starts 36-tick cooldown")
	_check(failures, _count_bursts(boons, "arc") >= 2, "storm_arc records arc burst segments")

	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, h.enemy.hp == e_hp - 10, "storm_arc respects active cooldown")

	for _i in range(36):
		boons.tick(h)
	_check(failures, boons.arc_cd == 0, "storm_arc cooldown decays to 0 after 36 ticks")
	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, h.enemy.hp == e_hp - 20, "storm_arc fires again after cooldown expires")


func _test_ember_nova(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	boons.unlock_for_boss("kilnfang")
	var start_hp: int = h.enemy.hp

	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	boons.on_player_hit(h, h.enemy, {"name": "Lunge"}, false, false)
	_check(failures, h.enemy.hp == start_hp and _count_bursts(boons, "nova") == 0, "ember_nova waits for 3rd hit")

	boons.on_player_hit(h, h.enemy, {"name": "Sweep"}, false, false)
	_check(failures, h.enemy.hp == start_hp - 20, "ember_nova erupts for 20 damage on 3rd hit")
	_check(failures, _count_bursts(boons, "nova") == 1, "ember_nova spawns nova burst")


func _test_iron_guard(failures: Array[String]) -> void:
	var boons := Boons.new()
	boons.unlock_for_boss("matriarch")
	_check(failures, is_equal_approx(boons.incoming_multiplier(), 0.82), "iron_guard incoming_mult == 0.82")
	_check(failures, is_equal_approx(boons.counter_multiplier(), 1.2), "iron_guard counter_mult == 1.20")


func _test_siphon_fang(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	boons.unlock_for_boss("leviathan")
	h.hp = 50

	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, h.hp == 50, "siphon_fang does not heal on regular hit")

	boons.on_player_hit(h, h.enemy, {"name": "Counter"}, false, true)
	_check(failures, h.hp == 58, "siphon_fang heals +8 on counter")
	_check(failures, _count_bursts(boons, "siphon") == 1, "siphon_fang spawns siphon burst")

	h.hp = int(h.player["health"]) - 3
	boons.on_player_hit(h, h.enemy, {"name": "Execution"}, false, false)
	_check(failures, h.hp == int(h.player["health"]), "siphon_fang heals on execution and caps at max HP")


func _test_phoenix_dash(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var far_foe := _make_extra_foe(hunt_cfg, h.pos + Vector2(260.0, 0.0), 200)
	h.enemy.pos = h.pos + Vector2(90.0, 0.0)
	h.foes.append(far_foe)
	var boons := Boons.new()
	boons.unlock_for_boss("cinderwing")

	var near_hp: int = h.enemy.hp
	var far_hp: int = far_foe.hp
	boons.on_dodge(h)
	_check(failures, h.enemy.hp == near_hp - 18, "phoenix_dash deals 18 damage within 125px")
	_check(failures, far_foe.hp == far_hp, "phoenix_dash spares foes beyond 125px")
	_check(failures, _count_bursts(boons, "phoenix") == 1, "phoenix_dash spawns phoenix burst")


func _test_venom_edge(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	boons.unlock_for_boss("blight_stalker")
	var start_hp: int = h.enemy.hp

	for _i in range(6):
		boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, boons.poisons.size() == 1, "venom_edge combines stacks into 1 entry per target")
	_check(failures, int(boons.poisons[0]["stacks"]) == 4, "venom_edge caps at 4 stacks")

	for _i in range(30):
		boons.tick(h)
	_check(failures, h.enemy.hp == start_hp - 16, "4 venom stacks deal 4*4=16 at tick 30")

	for _i in range(120):
		boons.tick(h)
	_check(failures, h.enemy.hp == start_hp - 80, "4 venom stacks deal 5*16=80 over 150 ticks")
	_check(failures, boons.poisons.is_empty(), "venom expires after 150 ticks")


func _test_thunder_cleave(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	boons.unlock_for_boss("skybreaker_titan")
	var start_hp: int = h.enemy.hp

	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, h.enemy.hp == start_hp and _count_bursts(boons, "cleave") == 0, "light hit ignores thunder_cleave")

	boons.on_player_hit(h, h.enemy, {"name": "Charged thrust"}, true, false)
	_check(failures, h.enemy.hp == start_hp - 30, "charged hit triggers 30 thunder_cleave damage")
	_check(failures, _count_bursts(boons, "cleave") == 1, "thunder_cleave spawns cleave burst")


func _test_solar_wrath(failures: Array[String]) -> void:
	var boons := Boons.new()
	boons.unlock_for_boss("sun_eater")
	_check(failures, is_equal_approx(boons.damage_multiplier(), 1.3), "solar_wrath damage_mult == 1.30")


func _test_reset_and_persistence(failures: Array[String], hunt_cfg: Dictionary) -> void:
	var h := _make_hunt(hunt_cfg)
	var boons := Boons.new()
	boons.unlock_for_boss("dusk_talon")
	boons.unlock_for_boss("brineback")
	boons.on_player_hit(h, h.enemy, {"name": "Thrust"}, false, false)
	_check(failures, not boons.burns.is_empty() and boons.arc_cd > 0 and boons.combo_hits == 1, "runtime state populated before reset")

	boons.reset_runtime()
	_check(failures, boons.burns.is_empty() and boons.poisons.is_empty() and boons.bursts.is_empty(), "reset_runtime clears DoTs and bursts")
	_check(failures, boons.arc_cd == 0 and boons.combo_hits == 0 and boons.last_event.is_empty(), "reset_runtime clears timers and last_event")
	_check(failures, boons.unlocked.size() == 2, "reset_runtime preserves unlocked boons")

	var exported: Array = boons.export_ids()
	var restored := Boons.new()
	var noisy: Array = exported.duplicate()
	noisy.append("nonexistent_boon")
	noisy.append(exported[0])
	restored.import_ids(noisy)
	_check(failures, restored.unlocked == boons.unlocked, "export/import roundtrip preserves order and filters invalid/duplicate IDs")
	_check(failures, restored.badge_text() == "POWERS: FLAME · BOLT", "badge_text matches spec format after import")


func _test_visuals(failures: Array[String]) -> void:
	var canvas := _DummyCanvas.new()
	var hero := _DummyHero.new()
	var boons := Boons.new()

	BoonsVisual.draw_weapon_aura(canvas, null, boons)
	BoonsVisual.draw_weapon_aura(canvas, hero, null)
	BoonsVisual.draw_world_fx(canvas, null)
	_check(failures, canvas.draw_calls == 0, "visual helpers safely no-op on null inputs")

	for boss_id in BOSS_MAPPING.keys():
		boons.unlock_for_boss(str(boss_id))
	boons.bursts.append({"kind": "nova", "pos": Vector2(800, 40), "radius": 165.0, "color": Color("ff9a2e"), "age": 4, "life": 22})
	boons.bursts.append({"kind": "shock", "pos": Vector2(820, 30), "radius": 135.0, "color": Color("f5e2b5"), "age": 3, "life": 20})
	boons.bursts.append({"kind": "phoenix", "pos": Vector2(760, 50), "radius": 125.0, "color": Color("ff5338"), "age": 5, "life": 20})
	boons.bursts.append({"kind": "arc", "pos": Vector2(900, 20), "from": Vector2(700, 20), "to": Vector2(900, 20), "radius": 52.0, "color": Color("5aeaff"), "age": 2, "life": 14})
	boons.bursts.append({"kind": "cleave", "pos": Vector2(850, 10), "radius": 115.0, "color": Color("8cbfff"), "age": 2, "life": 20})
	boons.bursts.append({"kind": "siphon", "pos": Vector2(700, 20), "from": Vector2(880, 20), "to": Vector2(700, 20), "radius": 68.0, "color": Color("58f2b5"), "age": 3, "life": 18})
	boons.bursts.append({"kind": "flame", "pos": Vector2(850, 10), "radius": 44.0, "color": Color("ff6b2b"), "age": 2, "life": 12})
	boons.bursts.append({"kind": "venom", "pos": Vector2(860, 25), "radius": 42.0, "color": Color("a8ff4f"), "age": 2, "life": 12})

	BoonsVisual.draw_weapon_aura(canvas, hero, boons)
	BoonsVisual.draw_world_fx(canvas, boons)
	_check(failures, canvas.draw_calls > 0, "visual helpers emit draw calls for active auras and bursts")
	_check(failures, canvas.last_transform_pos == Vector2.ZERO and canvas.last_transform_scale == Vector2.ONE, "visual helpers restore canvas transform")


func _check(failures: Array[String], condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


class _DummyHero:
	var grip: Vector2 = Vector2(540.0, 400.0)
	var tip: Vector2 = Vector2(690.0, 385.0)


class _DummyCanvas:
	var projection: float = 0.68
	var draw_calls: int = 0
	var last_transform_pos: Vector2 = Vector2.ZERO
	var last_transform_scale: Vector2 = Vector2.ONE

	func screen(p: Vector2) -> Vector2:
		return Vector2(p.x, 450.0 + p.y * projection)

	func draw_set_transform(pos: Vector2, _rot: float = 0.0, scl: Vector2 = Vector2.ONE) -> void:
		last_transform_pos = pos
		last_transform_scale = scl

	func draw_line(_a: Vector2, _b: Vector2, _col: Color, _width: float = -1.0, _aa: bool = false) -> void:
		draw_calls += 1

	func draw_polyline(_pts: PackedVector2Array, _col: Color, _width: float = -1.0, _aa: bool = false) -> void:
		draw_calls += 1

	func draw_circle(_center: Vector2, _radius: float, _col: Color) -> void:
		draw_calls += 1

	func draw_arc(_center: Vector2, _radius: float, _start: float, _end: float, _count: int, _col: Color, _width: float = -1.0, _aa: bool = false) -> void:
		draw_calls += 1
