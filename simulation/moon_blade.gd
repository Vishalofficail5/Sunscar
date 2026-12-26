extends RefCounted
## Both the telegraph and swept collision use the endpoints chosen at windup.
var cfg: Dictionary
var origin := Vector2.ZERO
var ends: Array[Vector2] = []
var blades: Array[Vector2] = []
var progress := 0.0
var distance := 0.0
var inbound := false
var touched := false
var reflected := false
var reward := 0

func _init(settings: Dictionary) -> void:
	cfg = settings

func clear() -> void:
	ends.clear()
	blades.clear()
	inbound = false
	touched = false
	reflected = false
	progress = 0.0
	reward = 0

func endpoint(h,axis: Vector2) -> Vector2:
	# Clip the ray at the ellipse without rotating it away from the original aim.
	var p: Vector2 = (origin-h.center)/h.bounds
	var v: Vector2 = axis/h.bounds
	var b := p.dot(v)
	var a := v.length_squared()
	var edge := (sqrt(maxf(0,b*b+a*(1-p.length_squared())))-b)/a
	return origin+axis*minf(distance,maxf(0,edge))

func lock(h,e,fork: bool) -> void:
	clear()
	origin = e.pos
	var aim := origin.direction_to(e.target)
	if aim.is_zero_approx():
		aim = Vector2.RIGHT
	distance = origin.distance_to(e.target)+cfg.overshoot
	ends.append(endpoint(h,aim))
	if fork:
		var angle := deg_to_rad(float(cfg.angle))
		var turn := angle if aim.cross(h.center-origin)>=0 else -angle
		ends.append(endpoint(h,aim.rotated(turn)))
	distance = maxf(1,origin.distance_to(ends[0]))

func tick(e) -> void:
	reward = maxi(0,reward-1)
	if ends and e.mode not in ["windup","casting"]:
		clear()

func spin_window(h) -> bool:
	if reflected or touched or h.spin_cd>1 or h.action not in ["idle","spear","toss","recover"]:
		return false
	var attack: Dictionary = h.enemy.cfg.attack
	var next := minf(1,progress+float(attack.speed)*(h.player.parry-1)/(60.0*distance))
	for i in blades.size():
		var stop := ends[i].lerp(origin,next) if inbound else origin.lerp(ends[i],next)
		if blades[i]==stop:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(h.pos,blades[i],stop)
		if nearest.distance_to(h.pos)<=attack.radius:
			return true
	return false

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
		e.mode = "casting"
		for point in ends:
			blades.append(origin)
		h.mark("release","disc")
		h.cues.append("slice")
		return
	var stride := float(attack.speed)/60.0
	if reflected:
		blades[0] = blades[0].move_toward(e.pos,stride*1.65)
		if blades[0].distance_to(e.pos)<1:
			clear()
			h.kit.bonus(h,int(cfg.reflect),"Blade returned",e)
			h.mark("rebound",e.pos)
			h.cues.append("shatter")
			e.mode = "stunned"
			e.left = int(cfg.stun)
			reward = e.left
		return
	progress = minf(1,progress+stride/distance)
	for i in blades.size():
		var before := blades[i]
		blades[i] = ends[i].lerp(origin,progress) if inbound else origin.lerp(ends[i],progress)
		if touched or before==blades[i]:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(h.pos,before,blades[i])
		if nearest.distance_to(h.pos)>attack.radius:
			continue
		touched = true
		var result: String = h.receive(int(attack.damage),before.direction_to(blades[i]),true)
		if result=="reflect" and e.mode=="stagger":
			clear()
			h.kit.bonus(h,int(cfg.reflect),"Blade returned",e)
			h.mark("rebound",e.pos)
			return
		if result=="reflect" and e.mode=="casting":
			reflected = true
			blades.assign([nearest])
			return
	if progress<1:
		return
	if not inbound:
		inbound = true
		progress = 0
		touched = false
		h.mark("turnaround")
		h.cues.append("clack")
	else:
		clear()
		e.mode = "recover"
		e.left = int(attack.rest)+e.jitter()
