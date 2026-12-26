extends RefCounted
var cfg: Dictionary
var marks: Array[Vector2] = []
var locked := false
var flash := 0
var reward := 0
var radius := 0.0

func _init(data: Dictionary) -> void:
	cfg = data

func clear() -> void:
	marks.clear()
	locked = false
	flash = 0
	reward = 0

func lock(h,e,twin: bool) -> void:
	clear()
	radius = e.cfg.attack.radius
	marks.append(h.pos)
	if twin:
		marks.append(h.pos)

func tick(e) -> void:
	reward = maxi(0,reward-1)
	flash = maxi(0,flash-1)
	if marks and not flash and e.mode!="windup":
		marks.clear()

func covers(point: Vector2) -> bool:
	for p in marks:
		if p.distance_to(point)<=radius:
			return true
	return false

func advance(h,e,attack: Dictionary) -> void:
	if e.apex.parts[cfg.break_part]==0:
		clear()
		e.mode = "stunned"
		e.left = int(cfg.stun)
		h.mark("interrupted")
		return
	if not locked:
		marks[0] = h.pos
		if e.left<=attack.freeze:
			locked = true
			h.cues.append("clack")
			h.mark("brand_lock",h.pos)
	if e.left==e.cfg.rise_lead:
		h.cues.append("rise")
	if e.left>0:
		return
	h.mark("release","fuse")
	h.mark("solar",marks.duplicate())
	h.cues.append("crush")
	flash = 13
	if covers(h.pos):
		h.receive(int(attack.damage),e.face,false,true)
	if covers(e.pos):
		h.kit.bonus(h,int(cfg.damage),"Backfire",e)
		e.mode = "stunned"
		e.left = int(cfg.stun)
		reward = e.left
		h.mark("backfire")
	else:
		e.mode = "recover"
		e.left = int(attack.rest)+e.jitter()
