extends RefCounted
## Single-slot, latest-intent buffer measured in simulation ticks. Freeze time is free.
var key := ""
var expires := -1
var direction := Vector2.ZERO

func clear() -> void:
	key = ""
	expires = -1

func choose(h, input: Dictionary, move: Vector2) -> void:
	var timing: Dictionary = h.data.timing
	if h.ticks > expires:
		clear()
	for button in ["execute","dodge","spin","toss","attack"]:
		if input.get(button,false):
			key = button
			expires = h.ticks + int(timing.buffer_ticks)
			direction = move.normalized() if not move.is_zero_approx() else h.aim
			break
	if key == "":
		return
	if h.advanced.begin(h,key):
		clear()
		return
	if key == "attack" and h.action not in ["hurt","execute"] and h.can_counter():
		h.counter_left = 0
		h.begin("counter",int(h.spear.counter.windup),h.pos.direction_to(h.enemy.pos))
	elif key == "attack" and h.action == "idle":
		h.begin("spear",int(h.spear.moves[h.combo].windup),h.aim)
	elif key == "spin" and h.spin_cd == 0 and can_defend(h, timing):
		h.begin("spin",int(h.player.spin_ticks),h.aim)
		h.spin_cd = int(h.player.spin_cooldown)
	elif key == "dodge" and h.dodge_cd == 0 and can_defend(h, timing):
		h.begin("dodge",int(h.player.dodge_ticks),direction)
		h.dodge_cd = int(h.player.dodge_cooldown)
	else:
		return
	clear()

func can_defend(h, timing: Dictionary) -> bool:
	match h.action:
		"idle", "spear", "toss": return true
		"recover": return h.age >= int(timing.recover_cancel)
		"spin": return key == "dodge" and h.age >= int(timing.spin_cancel)
		"dodge": return key == "spin" and h.age >= int(h.player.invulnerable)
	return false
