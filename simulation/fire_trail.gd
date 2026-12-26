extends RefCounted
## Segments live in world coordinates, shared by telegraphs and damage checks.
var cfg: Dictionary
var preview: Array[PackedVector2Array] = []
var fires: Array[Dictionary] = []
var next_hit := 0
var quenched := 0

func _init(info: Dictionary) -> void:
	cfg = info

func lock(h,e,cross: bool) -> void:
	preview.clear()
	preview.append(PackedVector2Array([e.pos,e.target]))
	if cross:
		var normal: Vector2 = e.face.orthogonal()*float(cfg.span)
		preview.append(PackedVector2Array([h.constrain(e.target-normal),h.constrain(e.target+normal)]))

func land(h) -> void:
	if h.markers.has("parry"):
		h.mark("quenched")
		quenched = 42
	else:
		for segment in preview:
			fires.append({"line":segment,"start":h.ticks+int(cfg.delay),"end":h.ticks+int(cfg.delay+cfg.duration)})
		h.mark("kindle")
	preview.clear()

func clear() -> void:
	preview.clear()
	fires.clear()
	quenched = 0

func tick(h,e) -> void:
	quenched = maxi(0,quenched-1)
	if e.mode not in ["windup","leap"]:
		preview.clear()
	while fires and h.ticks >= fires[0].end:
		fires.pop_front()
	var cue := false
	for fire in fires:
		if h.ticks == fire.start and not cue:
			h.cues.append("hiss")
			cue = true
		if h.ticks < fire.start or h.ticks < next_hit:
			continue
		var line: PackedVector2Array = fire.line
		var near := Geometry2D.get_closest_point_to_segment(h.pos,line[0],line[1])
		if h.pos.distance_squared_to(near) > cfg.width*cfg.width:
			continue
		var result: String = h.receive(int(cfg.damage),near.direction_to(h.pos),false,true)
		if result in ["hit","shield"]:
			next_hit = h.ticks+int(cfg.interval)
			h.mark("burn",h.pos)
		elif result == "dodge":
			next_hit = h.ticks+maxi(1,int(h.player.invulnerable)-h.age)
		break
