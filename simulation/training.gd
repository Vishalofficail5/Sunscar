extends RefCounted
## Advance only on the same events that resolve the hunt. The regular encounter
## never loads practice actors or the isolated firestone exercise.
const Hunt = preload("res://simulation/hunt.gd")
var cfg: Dictionary
var index := 0
var lesson: Dictionary
var last_tick := 0
var travel := 0.0
var last_pos := Vector2.ZERO
var next := -1
var delay := 0
var message := ""
var fired := false
var stone := Vector2.ZERO
var direction := Vector2.ZERO
var thrown := false
var dodged := false
var strikes := 0

func _init(data: Dictionary) -> void:
	cfg = data

func prepare(data: Dictionary, stage: int) -> Hunt:
	index = stage
	lesson = cfg.lessons[index]
	next = -1
	delay = 0
	message = ""
	last_tick = 0
	travel = 0
	strikes = 0
	fired = false
	thrown = false
	dodged = false
	var h := Hunt.new(data,int(data.arena.seed))
	h.training = true
	h.pos = h.center - Vector2(lesson.range*0.5,0)
	last_pos = h.pos
	h.enemy.pos = h.pos + Vector2(lesson.range,0)
	h.enemy.mode = "practice"
	h.enemy.face = Vector2.LEFT
	stone = h.pos + h.pair(cfg.stone_offset)
	return h

func retry_stage() -> int:
	return index-1 if lesson.id == "counter" else index

func retry(hint: String) -> void:
	message = hint
	next = retry_stage()
	delay = int(cfg.retry_delay)

func succeed() -> void:
	message = "Well timed"
	next = index + 1
	delay = int(cfg.step_delay)

func update(h: Hunt) -> Hunt:
	if h.ticks == last_tick or h.result:
		return h
	last_tick = h.ticks
	var e := h.enemy
	if next >= 0:
		delay -= 1
		if delay <= 0:
			if next >= cfg.lessons.size():
				h.result = cfg.complete
			else:
				return prepare(h.data,next)
		return h
	if lesson.has("attack") and not fired and h.ticks >= cfg.lead:
		if lesson.attack == "bite" and h.pos.distance_to(e.pos) > e.cfg.bite_range:
			retry("Stay near Frillmaw for the bite.")
			return h
		fired = true
		e.lock_attack(h,lesson.attack,"clack" if lesson.attack == "bite" else "hiss")
	var m := h.markers
	var hit: Dictionary = m.get("contact",{})
	match lesson.id:
		"move":
			if h.action == "idle" and h.velocity.length() > 0:
				travel += last_pos.distance_to(h.pos)
			last_pos = h.pos
			if travel >= cfg.travel:
				succeed()
		"combo":
			if hit == h.spear.moves[strikes]:
				strikes += 1
			elif m.has("swing"):
				strikes = 1 if hit == h.spear.moves[0] else 0
			if strikes == 3:
				succeed()
			elif h.combo_left == 0:
				strikes = 0
			elif e.pos.distance_to(h.pos) > h.spear.moves[2].reach:
				retry("Close the distance and tap three times.")
		"charge":
			if hit == h.spear.heavy:
				succeed()
			elif m.has("swing"):
				retry("Face Frillmaw and wait for Release.")
		"dodge":
			if m.get("begin") == "dodge" and e.mode == "bite":
				dodged = true
			if m.has("release"):
				if dodged and (m.has("evade") or not e.in_bite(h.pos)):
					succeed()
				else:
					retry("Dodge inside the warning ring just before it fills.")
		"parry":
			if m.has("parry"):
				# Keep this exact fight and its live counter window.
				index += 1
				lesson = cfg.lessons[index]
			elif m.has("release"):
				retry("Spin later, just before impact." if h.action=="spin" else "Spin just before the inner ring reaches the edge.")
		"counter":
			if hit == h.spear.counter:
				succeed()
			elif h.counter_left == 0 and h.action != "counter":
				retry("Parry again, then strike as soon as the prompt appears.")
		"reflect":
			if m.has("returned"):
				succeed()
			elif fired and e.mode != "spit" and not e.shot:
				retry("Spin when the shot is about to touch you.")
		"stone":
			if not thrown and m.get("swing",{}) == h.spear.spin:
				if h.pos.distance_to(stone) > cfg.stone_radius:
					retry("Move closer to the firestone before spinning.")
				else:
					direction = h.locked
					thrown = true
			if thrown:
				stone += direction * float(cfg.speed)
				if stone.distance_to(e.pos) <= cfg.stone_hit:
					h.strike(58,direction,70,1.0,"Firestone")
					thrown = false
					succeed()
				elif stone.distance_to(h.center) > 640:
					retry("Point the spear at Frillmaw and spin again.")
	return h
