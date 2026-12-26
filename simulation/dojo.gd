extends "res://simulation/training.gd"
## Repeat the real bite telegraph without advancing the tutorial or earning loot.
var landed := 0
var attempts := 0

func prepare(data: Dictionary,stage: int) -> Hunt:
	var d := data.duplicate()
	d.dojo = true
	d.enemy = data.frill.duplicate()
	d.enemy.name = "Practice totem"
	var h := super.prepare(d,stage)
	landed = 0
	attempts = 0
	return h

func update(h: Hunt) -> Hunt:
	if h.ticks==last_tick:
		return h
	last_tick = h.ticks
	var e := h.enemy
	e.pos = h.center+Vector2.RIGHT*65
	e.push = Vector2.ZERO
	if e.mode!="bite":
		e.mode = "practice"
	if h.ticks%120==45:
		e.lock_attack(h,"bite","clack")
		message = "Spin as the ring closes. Stay within reach."
	if h.markers.has("release"):
		attempts += 1
		if h.markers.has("parry"):
			landed += 1
			message = "Parried! Attack now to counter."
		else:
			message = "Missed. Wait until the last moment."
		h.hp = 100
	lesson.label = "Parry dojo    /    %d of %d" % [landed,attempts]
	return h
