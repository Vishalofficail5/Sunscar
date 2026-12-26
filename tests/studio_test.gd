extends SceneTree
## Fast headless studio architecture verification suite.

const EventBus = preload("res://simulation/event_bus.gd")
const FSM = preload("res://simulation/fsm.gd")
const Framing = preload("res://visuals/framing.gd")
const Equipment = preload("res://equipment.gd")

var failures: int = 0


class MockEnemy extends RefCounted:
	var cfg: Dictionary = {"id": "dusk_talon", "name": "Dusk Talon"}
	var hp: int = 100
	var mode: String = "approach"
	var left: int = 0
	var moving: bool = false
	var apex = null


class MockHunt extends RefCounted:
	var ticks: int = 0
	var markers: Dictionary = {}
	var action: String = "idle"
	var age: int = 0
	var duration: int = 0
	var velocity: Vector2 = Vector2.ZERO
	var shake: Vector2 = Vector2.ZERO
	var hp: int = 100
	var dealt: int = 0
	var taken: int = 0
	var player: Dictionary = {"health": 100}
	var last_move: Dictionary = {"damage": 25, "weight": 0.8}
	var enemy: MockEnemy = MockEnemy.new()
	var foes: Array = []
	var training: bool = false
	var result: String = ""

	func _init() -> void:
		foes.append(enemy)


func _init() -> void:
	_test_event_bus()
	_test_fsm()
	_test_framing()
	_test_stages_data()
	_test_loadout_and_equipment()
	if failures > 0:
		printerr("STUDIO_TESTS_FAILED: %d failure(s)" % failures)
		quit(1)
	else:
		print("STUDIO_TESTS_OK")
		quit(0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: " + msg)


func _test_event_bus() -> void:
	var bus: EventBus = EventBus.new()
	var hits: Array = []
	var damages: Array = []
	var dodges: Array = []
	var parries: Array = [0]
	var reflects: Array = [0]
	var deaths: Array = []
	var heals: Array = []
	var states: Array = []

	bus.on_hit.connect(func(dmg: int, target: String, heavy: bool) -> void:
		hits.append({"dmg": dmg, "target": target, "heavy": heavy})
	)
	bus.on_damage.connect(func(amt: int, cur_hp: int, max_hp: int) -> void:
		damages.append({"amt": amt, "hp": cur_hp, "max_hp": max_hp})
	)
	bus.on_dodge.connect(func(perfect: bool) -> void:
		dodges.append(perfect)
	)
	bus.on_parry.connect(func() -> void:
		parries[0] = int(parries[0]) + 1
	)
	bus.on_reflect.connect(func() -> void:
		reflects[0] = int(reflects[0]) + 1
	)
	bus.on_death.connect(func(is_player: bool, id: String) -> void:
		deaths.append({"is_player": is_player, "id": id})
	)
	bus.on_heal.connect(func(amt: int, cur_hp: int) -> void:
		heals.append({"amt": amt, "hp": cur_hp})
	)
	bus.on_state_changed.connect(func(actor_id: String, old_s: String, new_s: String) -> void:
		states.append({"actor": actor_id, "old": old_s, "new": new_s})
	)

	var h: MockHunt = MockHunt.new()
	# Tick 1: baseline state registration
	h.ticks = 1
	bus.emit_from_hunt(h)

	# Tick 2: player hit + duplicate call on same tick must deduplicate
	h.ticks = 2
	h.action = "spear"
	h.age = 1
	h.duration = 5
	h.dealt = 25
	h.enemy.hp = 75
	h.markers = {"impact": {"weight": 0.85}}
	bus.emit_from_hunt(h)
	bus.emit_from_hunt(h)
	_check(hits.size() == 1, "on_hit deduplicated per tick (got %d)" % hits.size())
	if hits.size() == 1:
		var hit_ev: Dictionary = hits[0]
		_check(int(hit_ev["dmg"]) == 25, "on_hit damage == 25")
		_check(str(hit_ev["target"]) == "dusk_talon", "on_hit target == dusk_talon")
		_check(bool(hit_ev["heavy"]) == true, "on_hit heavy == true")
	_check(states.size() == 1, "on_state_changed emitted once for IDLE->WINDUP (got %d)" % states.size())
	if states.size() == 1:
		var st_ev: Dictionary = states[0]
		_check(str(st_ev["actor"]) == "player" and str(st_ev["old"]) == "IDLE" and str(st_ev["new"]) == "WINDUP", "on_state_changed player IDLE->WINDUP")

	# Tick 3: player takes damage
	h.ticks = 3
	h.action = "hurt"
	h.taken = 20
	h.hp = 80
	h.markers = {"wound": {"weight": 0.55}}
	bus.emit_from_hunt(h)
	bus.emit_from_hunt(h)
	_check(damages.size() == 1, "on_damage deduplicated per tick (got %d)" % damages.size())
	if damages.size() == 1:
		var dmg_ev: Dictionary = damages[0]
		_check(int(dmg_ev["amt"]) == 20 and int(dmg_ev["hp"]) == 80 and int(dmg_ev["max_hp"]) == 100, "on_damage payload")

	# Tick 4: perfect dodge + parry + reflect + heal
	h.ticks = 4
	h.hp = 95
	h.markers = {"evade": true, "perfect": true, "parry": true, "reflect": true}
	bus.emit_from_hunt(h)
	bus.emit_from_hunt(h)
	_check(dodges.size() == 1 and bool(dodges[0]) == true, "on_dodge(perfect=true) deduplicated")
	_check(int(parries[0]) == 1, "on_parry emitted once")
	_check(int(reflects[0]) == 1, "on_reflect emitted once")
	_check(heals.size() == 1 and int(heals[0]["amt"]) == 15, "on_heal emitted with amount 15")

	# Tick 5: enemy & player death emitted once each
	h.ticks = 5
	h.enemy.hp = 0
	h.hp = 0
	h.markers = {}
	bus.emit_from_hunt(h)
	h.ticks = 6
	bus.emit_from_hunt(h)
	_check(deaths.size() == 2, "on_death emitted once per actor (got %d)" % deaths.size())


func _test_fsm() -> void:
	var h: MockHunt = MockHunt.new()
	h.hp = 100
	h.action = "idle"
	h.velocity = Vector2.ZERO
	_check(FSM.player_state(h) == "IDLE", "player IDLE")
	h.velocity = Vector2(50.0, 0.0)
	_check(FSM.player_state(h) == "MOVE", "player MOVE")
	h.velocity = Vector2.ZERO
	h.action = "spear"
	h.age = 1
	h.duration = 5
	_check(FSM.player_state(h) == "WINDUP", "player WINDUP")
	h.age = 5
	_check(FSM.player_state(h) == "ATTACK", "player ATTACK")
	h.action = "recover"
	_check(FSM.player_state(h) == "RECOVERY", "player RECOVERY")
	h.action = "dodge"
	_check(FSM.player_state(h) == "DODGE", "player DODGE")
	h.action = "spin"
	_check(FSM.player_state(h) == "SPIN", "player SPIN")
	h.action = "counter"
	h.age = 1
	h.duration = 5
	_check(FSM.player_state(h) == "COUNTER", "player COUNTER")
	h.action = "execute"
	_check(FSM.player_state(h) == "EXECUTE", "player EXECUTE")
	h.action = "hurt"
	_check(FSM.player_state(h) == "HITSTUN", "player HITSTUN")
	h.hp = 0
	_check(FSM.player_state(h) == "DEAD", "player DEAD")

	var e: MockEnemy = MockEnemy.new()
	e.hp = 100
	e.mode = "approach"
	e.moving = false
	_check(FSM.enemy_state(e) == "IDLE", "enemy IDLE")
	e.moving = true
	_check(FSM.enemy_state(e) == "APPROACH", "enemy APPROACH")
	e.mode = "windup"
	e.left = 10
	_check(FSM.enemy_state(e) == "WINDUP", "enemy WINDUP")
	e.left = 0
	_check(FSM.enemy_state(e) == "ATTACK", "enemy ATTACK")
	e.mode = "rush"
	_check(FSM.enemy_state(e) == "ATTACK", "enemy ATTACK on rush")
	e.mode = "recover"
	_check(FSM.enemy_state(e) == "RECOVERY", "enemy RECOVERY")
	e.mode = "stunned"
	_check(FSM.enemy_state(e) == "STUNNED", "enemy STUNNED")
	e.hp = 0
	_check(FSM.enemy_state(e) == "DEAD", "enemy DEAD")

	_check(FSM.can_transition("IDLE", "MOVE"), "IDLE->MOVE valid")
	_check(FSM.can_transition("WINDUP", "ATTACK"), "WINDUP->ATTACK valid")
	_check(FSM.can_transition("ATTACK", "RECOVERY"), "ATTACK->RECOVERY valid")
	_check(FSM.can_transition("RECOVERY", "IDLE"), "RECOVERY->IDLE valid")
	_check(FSM.can_transition("APPROACH", "WINDUP"), "APPROACH->WINDUP valid")
	_check(FSM.can_transition("STUNNED", "APPROACH"), "STUNNED->APPROACH valid")
	_check(FSM.can_transition("IDLE", "DEAD"), "IDLE->DEAD valid")
	_check(not FSM.can_transition("DEAD", "IDLE"), "DEAD->IDLE invalid")
	_check(not FSM.can_transition("DEAD", "ATTACK"), "DEAD->ATTACK invalid")
	_check(not FSM.can_transition("EXECUTE", "WINDUP"), "EXECUTE->WINDUP invalid")
	_check(not FSM.can_transition("HITSTUN", "COUNTER"), "HITSTUN->COUNTER invalid")


func _test_framing() -> void:
	var raw_oasis: String = FileAccess.get_file_as_string("res://data/oasis.json")
	var oasis: Dictionary = JSON.parse_string(raw_oasis)
	var cam_cfg: Dictionary = oasis["camera"]
	var cam: Framing = Framing.new()
	var h: MockHunt = MockHunt.new()
	var a: Vector2 = Vector2(300.0, 320.0)
	var b: Vector2 = Vector2(1300.0, 580.0)

	if not ("trauma" in cam):
		_check(false, "framing.gd missing trauma property")
	else:
		h.shake = Vector2(18.0, 0.0)
		cam.update(h, a, b, cam_cfg)
		var risen: float = float(cam.get("trauma"))
		_check(risen > 0.0, "framing trauma rises on shake (got %f)" % risen)

		h.shake = Vector2(200.0, 200.0)
		for _i in range(20):
			cam.update(h, a, b, cam_cfg)
		var peaked: float = float(cam.get("trauma"))
		_check(peaked <= 1.0001 and peaked > 0.0, "framing trauma clamps to 1.0 (got %f)" % peaked)

		h.shake = Vector2.ZERO
		for _i in range(120):
			cam.update(h, a, b, cam_cfg)
		var decayed: float = float(cam.get("trauma"))
		_check(decayed < peaked and decayed >= 0.0, "framing trauma decays cleanly (%f -> %f)" % [peaked, decayed])

	# Verify camera origin clamping within bounds
	h.velocity = Vector2(2000.0, -2000.0)
	h.shake = Vector2(80.0, -80.0)
	cam.update(h, a, b, cam_cfg)
	var z: float = cam.zoom()
	var low: Vector2 = (Framing.MID * 2.0) - Vector2(1609.0, 905.0) * z
	var high: Vector2 = Vector2(9.0, 5.0) * z
	low = low.max(Vector2(100.0, 178.0) - a.min(b) * z)
	high = high.min(Vector2(1500.0, 788.0) - a.max(b) * z)
	_check(cam.origin.x >= low.x - 0.01 and cam.origin.x <= high.x + 0.01, "camera origin.x within bounds")
	_check(cam.origin.y >= low.y - 0.01 and cam.origin.y <= high.y + 0.01, "camera origin.y within bounds")


func _test_stages_data() -> void:
	var stages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stages.json"))
	var overrides: Dictionary = stages.get("difficulty_overrides", {})
	_check(overrides.has("dusk_talon"), "stages.json has dusk_talon difficulty override")
	if overrides.has("dusk_talon"):
		var dt: Dictionary = overrides["dusk_talon"]
		_check(is_equal_approx(float(dt.get("health", -1.0)), 1.0), "dusk_talon override health == 1.0")
	var heal_cfg: Dictionary = stages.get("heal", {})
	_check(int(heal_cfg.get("boss_refill", -1)) == 3, "stages.json heal.boss_refill == 3")


func _test_loadout_and_equipment() -> void:
	var loadout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/loadout.json"))
	var weapons: Array = loadout.get("weapons", [])
	_check(weapons.size() >= 2, "loadout.json lists multiple weapons")
	var eq: Equipment = Equipment.new("")
	var club_index: int = -1
	for i in range(weapons.size()):
		var entry: Dictionary = weapons[i]
		var wid: String = str(entry.get("id", ""))
		if wid == "spear":
			_check(eq.weapon_available(i), "spear unlocked at start")
		else:
			_check(entry.has("unlock_boss"), "non-spear weapon %s has unlock_boss" % wid)
			_check(not eq.weapon_available(i), "non-spear weapon %s locked at start" % wid)
		if wid == "club":
			club_index = i

	_check(club_index >= 0, "loadout.json defines club")
	var h: MockHunt = MockHunt.new()
	h.result = "Hunt complete"
	h.training = false
	h.enemy.cfg = {"id": "dusk_talon", "name": "Dusk Talon"}
	h.enemy.apex = null
	eq.observe(h)
	if club_index >= 0:
		_check(eq.weapon_available(club_index), "club unlocked after defeating dusk_talon")
