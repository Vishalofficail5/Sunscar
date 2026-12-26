extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
var data: Dictionary
var count := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failures += 1
		push_error("FAIL " + label)
	else:
		print("PASS ", label)

func fixture() -> Hunt:
	var h := Hunt.new(data, 5)
	h.enemy.pos = h.pos + Vector2(112, 0)
	h.enemy.mode = "recover"
	h.enemy.left = 2000
	return h

func wait_ticks(h: Hunt, n: int, input := {}) -> void:
	for i in n:
		h.step(input)

func incoming(action: String, delay: int) -> Hunt:
	var h := fixture()
	h.enemy.mode = "bite"
	h.enemy.target = h.pos
	h.enemy.left = delay + 1
	h.step({action: true, "move": Vector2.UP})
	wait_ticks(h, delay)
	return h

func defense() -> void:
	var h := incoming("spin", 8)
	check(h.hp == 100 and h.counter_left == 52 and h.enemy.mode == "stunned", "parry last tick")
	check(h.stop_time > 0.04 and h.slow > 0 and h.shake.length() > 0, "parry impact effects")
	h.advance({})
	check(h.ticks == 9, "hitstop freezes simulation")
	for i in 12:
		h.advance({})
	check(h.ticks > 9 and h.ticks < 16, "slow motion after freeze")
	h = incoming("spin", 2)
	h.advance({"attack":true})
	for i in 7:
		h.advance({})
	check(h.action == "counter", "counter click during parry hitstop survives")
	h = incoming("dodge", 1)
	h.step({"attack":true})
	check(h.action == "counter", "prompt immediately cancels perfect dodge")
	h = incoming("spin", 9)
	check(h.hp == 79 and not h.counter_left, "late spin fails")
	h = incoming("dodge", 5)
	check(h.hp == 100 and h.counter_left > 0, "perfect dodge opens counter")
	h = fixture()
	h.step({"dodge":true, "move":Vector2.UP})
	wait_ticks(h, 11)
	check(h.receive(21, Vector2.LEFT, false) == "dodge" and not h.counter_left, "last dodge iframe without perfect")
	h.step({})
	check(h.receive(21, Vector2.LEFT, false) == "hit" and h.hp == 79, "dodge expiry")
	h = incoming("spin", 2)
	wait_ticks(h, 50)
	var before_counter := h.enemy.hp
	h.step({"attack":true})
	check(h.action == "counter" and not h.counter_left, "consume last counter tick")
	wait_ticks(h, 5)
	check(h.enemy.hp == before_counter - int(data.spear.counter.damage) and h.action == "recover", "counter connects once")
	h = incoming("spin", 2)
	wait_ticks(h, 51)
	h.step({"attack":true})
	check(h.action == "spear", "counter deadline")
	h = fixture()
	h.step({"spin":true})
	wait_ticks(h, 20)
	h.step({"spin":true})
	check(h.action == "idle" and h.spin_cd > 0, "spin cooldown")

func spear_moves() -> void:
	var h := fixture()
	for slot in 3:
		var move: Dictionary = data.spear.moves[slot]
		var hp := h.enemy.hp
		h.step({"attack":true})
		wait_ticks(h, int(move.windup) - 1)
		check(h.enemy.hp == hp, "windup %d" % slot)
		h.step({})
		check(h.enemy.hp == hp - move.damage and h.action == "recover", "combo strike %d" % slot)
		if slot == 2:
			check(h.combo == 0 and h.enemy.push.length() > 15, "sweep resets and knocks back")
		wait_ticks(h, int(move.recovery) - 1, {"attack":true})
		check(h.action == "recover" and h.enemy.hp == hp - move.damage, "recovery %d" % slot)
	h = fixture()
	h.step({"attack":true})
	wait_ticks(h, 45)
	check(h.combo == 0, "combo expires")
	for age in [27, 28]:
		h = fixture()
		h.step({"attack":true,"held":true})
		wait_ticks(h, age - 1, {"held":true})
		check(h.enemy.hp == 345, "no damage while charging")
		h.step({})
		check(h.enemy.hp == (345 - int(data.spear.heavy.damage) if age == 28 else 345 - int(data.spear.moves[0].damage)), "charge threshold %d" % age)
	h = fixture()
	h.step({"attack":true,"aim":Vector2.LEFT})
	wait_ticks(h, 3)
	check(h.enemy.hp == 345, "mouse direction excludes target")
	h = fixture()
	h.step({"spin":true})
	wait_ticks(h, 6)
	check(h.enemy.hp == 345 - int(data.spear.spin.damage), "spin strike")

func predator() -> void:
	var h := Hunt.new(data, 29)
	while h.enemy.mode != "spit" and h.ticks < 70:
		h.step({})
	check(h.enemy.mode == "spit" and "hiss" in h.cues, "spit telegraph")
	var locked := h.enemy.target
	wait_ticks(h, 44)
	check(h.enemy.shot and "rise" in h.cues and locked == h.pos, "windup and projectile")
	while h.enemy.shot and h.enemy.orb.distance_to(h.pos) > 50:
		h.step({})
	h.step({"spin":true})
	wait_ticks(h, 3)
	check(h.enemy.returned and h.hp == 100 and h.counter_left > 0, "shot reflected")
	wait_ticks(h, 28)
	check(h.enemy.hp == 291, "returned shot damages source")
	h = fixture()
	h.enemy.mode = "approach"
	h.enemy.left = 0
	h.step({})
	check(h.enemy.mode == "bite" and "clack" in h.cues, "bite cue")
	var target := h.enemy.target
	check(h.enemy.in_bite(target + Vector2(106, 0)) and not h.enemy.in_bite(target + Vector2(106.1, 0)), "warning boundary")
	wait_ticks(h, 37, {"move":Vector2.UP})
	check(h.enemy.target == target and h.hp == 100, "sidestep locked bite")
	h = fixture()
	wait_ticks(h, 180, {"move":Vector2(-1,-1)})
	check(is_equal_approx(((h.pos - h.center) / h.bounds).length(), 1.0), "movement and arena collision")
	h = fixture()
	wait_ticks(h, 30, {"move":Vector2.RIGHT})
	check(h.pos.distance_to(h.enemy.pos) >= 73.99, "body separation")
	h = Hunt.new(data, 9)
	wait_ticks(h, 2500)
	check(h.result == "Hunter fallen", "unattended hunt can be lost")
	h = fixture()
	h.ticks = 4499
	h.step({})
	check(h.result == "Time expired", "timer ends encounter")

func play(hunt_seed: int) -> Array:
	var h := Hunt.new(data, hunt_seed)
	var trace := []
	for frame in 1800:
		var offset := h.enemy.pos - h.pos
		var threat := h.enemy.mode == "bite" and h.enemy.left < 5
		var close_shot := h.enemy.shot and not h.enemy.returned and h.enemy.orb.distance_to(h.pos) < 64
		h.advance({"aim":offset, "move":offset.normalized() if offset.length() > 119 else Vector2.ZERO,
			"attack":true, "spin":threat or close_shot})
		trace.append([h.ticks,h.pos,h.hp,h.enemy.pos,h.enemy.hp,h.enemy.left,h.action,h.enemy.mode,h.score])
		if h.result:
			break
	trace.append(h.result)
	return trace

func _initialize() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	defense()
	spear_moves()
	predator()
	var first := play(8721)
	check(first.back() == "Hunt complete", "scripted victory through real-time clock")
	check(first == play(8721), "identical seed and commands repeat all frames")
	check(first != play(314), "seed changes enemy timing")
	print(count, " checks, ", failures, " failed")
	if failures == 0:
		print("M1_COMBAT_OK")
	quit(1 if failures else 0)
