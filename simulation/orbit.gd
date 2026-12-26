extends RefCounted
## Measure the hunter against a cast's fixed origin, even if a strike pushes the Regent.
var cfg: Dictionary
var center := Vector2.ZERO
var radius := 0.0
var half := 0.0
var duration := 0
var active := false
var binary := false
var second := false
var aligned := true
var reward := 0
var flash := 0

func _init(data: Dictionary) -> void:
	cfg = data

func clear() -> void:
	active = false
	second = false
	aligned = true
	reward = 0
	flash = 0

func lock(_h,e,repeat: bool) -> void:
	clear()
	active = true
	binary = repeat
	center = e.pos
	duration = e.left
	radius = e.cfg.attack.start
	half = e.cfg.attack.width*0.5

func inside(point: Vector2) -> bool:
	return absf(center.distance_to(point)-radius)<=half

func tick(e) -> void:
	reward = maxi(0,reward-1)
	flash = maxi(0,flash-1)
	if active and e.mode!="windup":
		clear()

func advance(h,e,attack: Dictionary) -> void:
	if not e.apex.parts[cfg.break_part]:
		clear()
		e.mode = "stunned"
		e.left = int(cfg.stun)
		h.mark("interrupted")
		return
	# Hold still for the last 18 ticks so the final position is readable.
	var progress := smoothstep(18.0,float(duration),float(e.left))
	radius = lerpf(attack.start,attack.finish,progress if second else 1.0-progress)
	if e.left==e.cfg.rise_lead:
		h.cues.append("rise")
	if e.left>0:
		return
	flash = 12
	h.mark("release",attack.kind)
	h.mark("land",h.pos)
	h.cues.append("clack")
	if not inside(h.pos):
		aligned = false
		h.receive(int(attack.damage),e.face,false,true)
	if binary and not second and h.hp>0:
		second = true
		duration = int(cfg.delay)
		e.left = duration
		return
	active = false
	if aligned:
		h.kit.bonus(h,int(cfg.backlash),"Alignment",e)
		h.mark("aligned",e.pos)
		h.cues.append("shatter")
		e.mode = "stunned"
		e.left = int(cfg.stun)
		reward = e.left
	else:
		e.mode = "recover"
		e.left = int(attack.rest)+e.jitter()
