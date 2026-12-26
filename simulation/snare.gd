extends RefCounted
## Centers are fixed at windup. Overlapping traps still resolve as a single hit.
var cfg: Dictionary
var pods: Array[Vector2] = []
var slow_left := 0
var snapped := 0

func _init(settings: Dictionary) -> void:
	cfg = settings

func clear() -> void:
	pods.clear()
	slow_left = 0
	snapped = 0

func lock(h,e,twin: bool) -> void:
	pods.assign([e.target])
	if twin:
		var axis: Vector2 = e.target.direction_to(h.center)
		if axis.is_zero_approx():
			axis = Vector2.RIGHT
		pods.append(h.constrain(e.target+axis*float(cfg.offset)))

func tick(e) -> void:
	slow_left = maxi(0,slow_left-1)
	snapped = maxi(0,snapped-1)
	if e.mode != "windup":
		pods.clear()

func advance(h,e,attack: Dictionary) -> void:
	if e.left == e.cfg.rise_lead:
		h.cues.append("rise")
	var broken: bool = e.apex.parts[cfg.break_part] == 0
	var caught := false
	for center in pods:
		if h.pos.distance_to(center) <= attack.radius:
			caught = true
			break
	if not broken and caught and e.left > 0:
		return
	pods.clear()
	h.mark("release",attack.kind)
	if broken or not caught:
		e.mode = "stunned"
		e.left = int(cfg.stun)
		snapped = e.left
		h.mark("snapped")
		h.cues.append("shatter")
		return
	e.mode = "recover"
	e.left = int(attack.rest)+e.jitter()
	h.mark("land",h.pos)
	if h.receive(int(attack.damage),e.face,false,true) == "hit":
		slow_left = int(cfg.duration)
