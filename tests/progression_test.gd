extends SceneTree
## Headless verification for HP cap, Dinosaur Teeth drops, Shrine-only upgrades,
## pooled floating damage numbers, EventBus wiring, and Twin-Horn Matriarch balance.

const Stages = preload("res://simulation/stages.gd")
const Hunt = preload("res://simulation/hunt.gd")
const EventBus = preload("res://simulation/event_bus.gd")
const DamageNumbers = preload("res://visuals/damage_numbers.gd")

var failures: int = 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)


func _initialize() -> void:
	_test_hp_progression_and_teeth()
	_test_balance_matriarch()
	_test_damage_numbers_pool_and_events()
	if failures > 0:
		printerr("PROGRESSION_TESTS_FAILED: %d" % failures)
		quit(1)
	else:
		print("PROGRESSION_TESTS_OK")
		quit(0)


func _test_hp_progression_and_teeth() -> void:
	var st := Stages.new()
	var base_hp: int = int(st.cfg.progression.base_hp)
	var max_hp: int = int(st.cfg.progression.max_hp)
	var step_hp: int = int(st.cfg.progression.hp_per_boss)
	_check(base_hp == 100 and step_hp == 25 and max_hp == 300, "progression HP constants 100/+25/300")
	_check(st.effective_max_hp() == 100, "start max HP == 100")

	var test_rng := RandomNumberGenerator.new()
	test_rng.seed = 42
	var seen := {}
	for _i in range(250):
		var drop: int = st.roll_teeth(test_rng)
		_check(drop >= 1 and drop <= 5, "teeth drop within 1..5 (got %d)" % drop)
		seen[drop] = true
	_check(seen.has(1) and seen.has(5), "weighted drop produces both 1 (<2) and 5 (max)")

	var hunt_cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	hunt_cfg.heal = st.cfg.heal
	hunt_cfg.boons = []
	for boss_i in range(st.cfg.bosses.size()):
		var h := Hunt.new(hunt_cfg, 8721)
		h.result = "Hunt complete"
		h.hp = 50
		st.on_path = false
		st.index = boss_i
		st.finish(h)
		var expected_max: int = mini(300, 100 + (boss_i + 1) * 25)
		_check(st.effective_max_hp() == expected_max, "after boss %d max HP == %d (got %d)" % [boss_i + 1, expected_max, st.effective_max_hp()])
		_check(st.last_teeth_drop >= 1 and st.last_teeth_drop <= 5, "boss %d awards 1..5 teeth" % (boss_i + 1))

	# Shrine-only upgrade checks
	st.teeth = 1
	st.weapon_levels.clear()
	_check(not st.can_upgrade_weapon("spear", true), "cannot upgrade with < 2 teeth at shrine")
	_check(not st.upgrade_weapon("spear", true), "upgrade rejected with 1 tooth")
	st.teeth = 4
	_check(not st.can_upgrade_weapon("spear", false), "cannot upgrade away from shrine even with 4 teeth")
	_check(not st.upgrade_weapon("spear", false), "upgrade rejected outside shrine")
	_check(st.teeth == 4, "rejected upgrade keeps teeth")
	_check(st.can_upgrade_weapon("spear", true), "can upgrade at shrine with 4 teeth")
	_check(st.upgrade_weapon("spear", true), "upgrade succeeds at shrine")
	_check(st.teeth == 2 and st.weapon_level("spear") == 1, "upgrade spends 2 teeth and raises level to 1")
	_check(is_equal_approx(st.weapon_damage_mult("spear"), 1.15), "level 1 weapon damage mult == 1.15")


func _test_balance_matriarch() -> void:
	var st := Stages.new()
	var hunt_cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	var mat_cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/matriarch.json"))
	st.index = 4 # matriarch
	st.on_path = false
	st.bonus_hp = 100
	var room: Dictionary = hunt_cfg.duplicate(true)
	st.prepare(room, [mat_cfg])
	var mat: Dictionary = room.enemy
	var h := Hunt.new(room, 8721)
	_check(int(h.player.health) == 200, "player enters Twin-Horn Matriarch with 200 HP (got %d)" % int(h.player.health))
	_check(int(mat.health) <= 3400 and int(mat.health) >= 2400, "Matriarch HP balanced (%d)" % int(mat.health))
	_check(int(mat.poise) <= 400, "Matriarch poise balanced (%d)" % int(mat.poise))
	var thunder_dmg: int = int(mat.attacks.thunder.damage)
	_check(thunder_dmg <= 45, "Matriarch thunder max dmg fair (%d)" % thunder_dmg)
	var min_rest: int = int(mat.attacks.collapse.rest)
	_check(min_rest >= 30, "Matriarch minimum rest window >= 30 ticks (%d)" % min_rest)


func _test_damage_numbers_pool_and_events() -> void:
	var oasis: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/oasis.json"))
	var pool := DamageNumbers.new(oasis.get("damage_numbers", {}))
	_check(pool.capacity() == 48 and pool.active_count() == 0, "damage number pool pre-allocated at 48")
	var bus := EventBus.new()
	bus.on_damage_number.connect(pool.spawn)

	var hunt_cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	hunt_cfg.bonus_hp = 25
	hunt_cfg.max_hp_cap = 300
	hunt_cfg.weapon_levels = {"spear": 2}
	hunt_cfg.teeth_mult_per_level = 0.15
	var h := Hunt.new(hunt_cfg, 5)
	_check(int(h.player.health) == 125 and is_equal_approx(h.weapon_damage_mult, 1.30), "hunt applies bonus HP and weapon upgrade mult")
	h.enemy.pos = h.pos + Vector2(110.0, 0.0)
	h.enemy.mode = "recover"
	h.enemy.left = 200
	h.step({"attack": true})
	for _i in range(3):
		h.step({})
		bus.emit_from_hunt(h)
	_check(pool.active_count() == 1, "strike spawns floating damage number via EventBus (got %d)" % pool.active_count())
	var expected_hit: int = roundi(int(hunt_cfg.spear.moves[0].damage) * 1.30)
	_check(h.enemy.hp == 345 - expected_hit, "upgraded strike applies 1.30x multiplier (%d -> %d)" % [expected_hit, 345 - h.enemy.hp])
	h.restore(0.5)
	h.hp = 50
	h.step({})
	bus.emit_from_hunt(h)
	h.restore(0.5)
	h.ticks += 1
	bus.emit_from_hunt(h)
	_check(pool.active_count() >= 2, "heal spawns floating +HP popup via EventBus")
	for _i in range(80):
		pool.step(1.0 / 60.0)
	_check(pool.active_count() == 0, "popups expire back into pool after lifetime")
