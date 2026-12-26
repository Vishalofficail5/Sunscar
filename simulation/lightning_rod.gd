extends RefCounted
## A rune stays put for one strike. A relay chooses a fresh point after impact.
var cfg: Dictionary
var point := Vector2.ZERO
var radius := 0.0
var duration := 0
var active := false
var relay := false
var second := false
var returned := 0
var flash := 0
var source := Vector2.ZERO
var destination := Vector2.ZERO
var reward := 0

func _init(data: Dictionary) -> void:
	cfg = data

func clear() -> void:
	active = false
	relay = false
	second = false
	returned = 0
	flash = 0
	reward = 0

func place(h,e) -> void:
	# Prefer dry, reachable ground away from the Titan, the rim and pending blasts.
	var best := INF
	var inward: Vector2 = h.pos.direction_to(h.center)
	if inward.is_zero_approx():
		inward = Vector2.LEFT
	for i in 16:
		var p: Vector2 = h.pos+inward.rotated(i*TAU/16)*float(cfg.distance)
		var norm: float = ((p-h.center)/h.bounds).length()
		if norm > 1.0:
			continue
		var cost := norm*50.0+maxf(0,norm-e.apex.radius+0.09)*2400.0
		cost += maxf(0,248-p.distance_to(e.pos))*2
		if h.terrain:
			if h.terrain.wet(p):
				cost += 28
			for hazard in h.terrain.strikes:
				if hazard.at>h.ticks and p.distance_to(hazard.pos)<hazard.radius+radius:
					cost += 70
		if cost<best:
			point = p
			best = cost
	e.target = point
	duration = e.left
	active = true

func lock(h,e,chain: bool) -> void:
	clear()
	relay = chain
	radius = e.cfg.attack.radius
	place(h,e)

func tick(e) -> void:
	flash = maxi(0,flash-1)
	reward = maxi(0,reward-1)
	if e.mode != "windup":
		active = false

func inside(pos: Vector2) -> bool:
	return active and point.distance_squared_to(pos)<=radius*radius

func advance(h,e,attack: Dictionary) -> void:
	if e.apex.parts[cfg.break_part]==0:
		clear()
		e.mode = "stunned"
		e.left = int(cfg.stun)
		h.mark("interrupted")
		return
	if e.left==e.cfg.rise_lead:
		h.cues.append("rise")
	if e.left>0:
		return
	h.mark("release",attack.kind)
	flash = int(cfg.flash)
	source = point
	if inside(h.pos):
		returned += 1
		destination = e.pos
		h.kit.bonus(h,int(cfg.return_damage),"Grounded",e)
		h.cues.append("shatter")
		h.mark("grounded",point)
	else:
		destination = h.pos
		h.receive(int(attack.damage),e.face,false,true)
		h.cues.append("crush")
	h.mark("land",destination)
	active = false
	if relay and not second and e.hp>0 and not e.apex.incoming(e):
		second = true
		e.left = int(cfg.relay_ticks)
		place(h,e)
		return
	if returned==(2 if relay else 1):
		e.mode = "stunned"
		e.left = int(cfg.stun)
		reward = e.left
	else:
		e.mode = "recover"
		e.left = int(attack.rest)+e.jitter()
