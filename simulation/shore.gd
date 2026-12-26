extends RefCounted
## Lock the threatened surface, never the hunter's coordinates.
var cfg: Dictionary
var active := false
var charged_water := false
var reverse := false
var second := false
var crossed := 0
var caught := false
var reward := 0
var flash := 0
var impact := Vector2.ZERO
var guide := Vector2.ZERO
var duration := 0

func _init(settings: Dictionary) -> void:
	cfg = settings

func clear() -> void:
	active = false
	reverse = false
	second = false
	crossed = 0
	caught = false
	reward = 0
	flash = 0

func safe(h) -> bool:
	return h.terrain.wet(h.pos)!=charged_water

func destination(h,e) -> Vector2:
	# Give one nearby suggestion. Any part of the uncharged surface works.
	var best := INF
	var goal: Vector2 = h.center
	var limit := minf(1.0,e.apex.radius)-0.045
	var margin := 22.0 if charged_water else -22.0
	for step in range(120,1000,24):
		if step>best:
			break
		for i in 24:
			var p: Vector2 = h.pos+Vector2.from_angle(i*TAU/24)*step
			var edge: float = ((p-h.center)/h.bounds).length()
			if edge>limit or p.distance_to(e.pos)<e.cfg.body+30:
				continue
			var water := false
			for pool in h.terrain.water:
				if p.distance_to(pool)<=h.terrain.water_radius+margin:
					water = true
					break
			if water==charged_water:
				continue
			var delta: Vector2 = p-h.pos
			var cost := step+edge*32.0+absf(delta.y)*0.32
			if delta.y<0 and absf(delta.x)<85:
				cost += 80
			for rock in h.terrain.rocks:
				if not rock.used and rock.pos.distance_to(p)<96:
					cost += 90
			for strike in h.terrain.strikes:
				if strike.at>h.ticks and strike.pos.distance_to(p)<strike.radius+44:
					cost += 180
			if cost<best:
				goal = p
				best = cost
	return goal

func lock(h,e,double_strike: bool) -> void:
	clear()
	active = true
	reverse = double_strike
	charged_water = h.terrain.wet(h.pos)
	duration = e.left
	guide = destination(h,e)

func tick(h,e) -> void:
	reward = maxi(0,reward-1)
	flash = maxi(0,flash-1)
	if active and e.mode!="windup":
		clear()
	if active and not safe(h):
		for strike in h.terrain.strikes:
			if strike.start==h.ticks and strike.pos.distance_to(guide)<strike.radius+44:
				guide = destination(h,e)
				break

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
	flash = 12
	impact = h.pos
	if safe(h):
		crossed += 1
		h.mark("crossed")
		if h.terrain.wet(e.pos)==charged_water:
			caught = true
			impact = e.pos
			h.kit.bonus(h,int(cfg.backlash),"Backlash",e)
			h.mark("backlash",e.pos)
			h.cues.append("shatter")
	else:
		h.receive(int(attack.damage),e.face,false,true)
	h.mark("land",impact)
	h.cues.append("clack")
	if reverse and not second and e.hp>0 and not e.apex.incoming(e):
		second = true
		charged_water = not charged_water
		e.left = int(cfg.delay)
		duration = e.left
		guide = destination(h,e)
		return
	active = false
	if caught and crossed==(2 if reverse else 1):
		e.mode = "stunned"
		e.left = int(cfg.stun)
		reward = e.left
	else:
		e.mode = "recover"
		e.left = int(attack.rest)+e.jitter()
