extends RefCounted
## Each pulse locks its own origin and angular opening before the wave expands.
var cfg: Dictionary
var origin := Vector2.ZERO
var axis := Vector2.RIGHT
var half := 0.0
var radius := 0.0
var active := false
var echo := false
var second := false
var passed := 0
var duration := 0
var reward := 0

func _init(settings: Dictionary) -> void:
	cfg = settings

func clear() -> void:
	active = false
	echo = false
	second = false
	passed = 0
	radius = 0
	reward = 0

func aim(h,e) -> void:
	origin = e.pos
	var facing := origin.direction_to(h.pos)
	if facing.is_zero_approx():
		facing = Vector2.LEFT
	var turn := deg_to_rad(float(cfg.turn))
	var distance := origin.distance_to(h.pos)
	# Prefer the side with more room inside the safe ellipse.
	var a := facing.rotated(turn)
	var b := facing.rotated(-turn)
	var left: Vector2 = (origin+a*distance-h.center)/h.bounds
	var right: Vector2 = (origin+b*distance-h.center)/h.bounds
	axis = a if left.length_squared()<right.length_squared() else b
	half = deg_to_rad(float(e.cfg.attack.half))
	e.target = origin+axis*distance
	duration = e.left
	radius = 0
	active = true

func lock(h,e,repeat: bool) -> void:
	clear()
	echo = repeat
	aim(h,e)

func inside(pos: Vector2) -> bool:
	return active and pos!=origin and absf(axis.angle_to(pos-origin))<=half

func tick(e) -> void:
	reward = maxi(0,reward-1)
	if active and e.mode not in ["windup","pulse"]:
		clear()

func advance(h,e,attack: Dictionary) -> void:
	if e.apex.parts[cfg.break_part]==0:
		clear()
		e.mode = "stunned"
		e.left = int(cfg.stun)
		h.mark("interrupted")
		return
	if e.mode=="windup":
		if e.left==e.cfg.rise_lead:
			h.cues.append("rise")
		if e.left>0:
			return
		e.mode = "pulse"
		h.mark("release","wave")
		h.cues.append("roar")
		return
	radius += float(attack.speed)/60.0
	if radius<origin.distance_to(h.pos):
		return
	if inside(h.pos):
		passed += 1
		h.mark("threaded",h.pos)
		h.cues.append("clack")
	else:
		h.receive(int(attack.damage),origin.direction_to(h.pos),false,true)
		h.mark("land",h.pos)
	if echo and not second:
		second = true
		e.mode = "windup"
		e.left = int(cfg.delay)
		aim(h,e)
		return
	active = false
	if passed==(2 if echo else 1):
		e.mode = "stunned"
		e.left = int(cfg.stun)
		reward = e.left
		h.cues.append("shatter")
	else:
		e.mode = "recover"
		e.left = int(attack.rest)+e.jitter()
