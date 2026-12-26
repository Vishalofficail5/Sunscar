extends RefCounted
## A fresh timeline, part table and hazard clock for each boss encounter.
var cfg: Dictionary
var phase := 0
var cursor := 0
var parts: Dictionary = {}
var fossils: Array[String] = []
var replacements := {}
var practice := false
var radius := 1.1
var outside := 0
var spots: Array[Vector2] = []
var current := ""
var broken_notice := ""
var notice_left := 0
const Theft = preload("res://simulation/relic_theft.gd")
var theft: Theft
const FireTrail = preload("res://simulation/fire_trail.gd")
var wake: FireTrail
const Snare = preload("res://simulation/snare.gd")
var snare: Snare
const LightningRod = preload("res://simulation/lightning_rod.gd")
var rod: LightningRod
const Blade = preload("res://simulation/moon_blade.gd")
var disc: Blade
const Roar = preload("res://simulation/roar.gd")
var wave: Roar
const Shore = preload("res://simulation/shore.gd")
var tide: Shore
const Orbit = preload("res://simulation/orbit.gd")
var orbit: Orbit
const Brand = preload("res://simulation/brand.gd")
var fuse: Brand
var phase_ticks: Array[int] = []
var parries := 0
var dodges := 0

func _init(data: Dictionary) -> void:
	cfg = data
	if cfg.has("fuse"):
		fuse = Brand.new(cfg.fuse)
	if cfg.has("orbit"):
		orbit = Orbit.new(cfg.orbit)
	if cfg.has("tide"):
		tide = Shore.new(cfg.tide)
	if cfg.has("wave"):
		wave = Roar.new(cfg.wave)
	if cfg.has("disc"):
		disc = Blade.new(cfg.disc)
	if cfg.has("rod"):
		rod = LightningRod.new(cfg.rod)
	if cfg.has("snare"):
		snare = Snare.new(cfg.snare)
	if cfg.has("wake"):
		wake = FireTrail.new(cfg.wake)
	for part in cfg.parts:
		parts[part.id] = int(part.hits)
	for slot in cfg.phases:
		phase_ticks.append(0)
	radius = cfg.phases[0].ring

func rehearse(e, start: int, h = null) -> void:
	practice = true
	phase = clampi(start,0,cfg.phases.size()-1)
	if h and cfg.arena.has("flood"):
		h.terrain.water_radius = float(cfg.arena.flood[phase])
	if theft and phase >= theft.phase and h:
		theft.take(h)
	e.hp = roundi(cfg.health*cfg.phases[phase].at)
	radius = cfg.phases[phase].ring

func part_at(e, direction: Vector2) -> Dictionary:
	var arc := absf(rad_to_deg(e.face.angle_to(-direction)))
	if arc <= cfg.parts[0].angle:
		return cfg.parts[0]
	if arc >= cfg.parts[1].angle:
		return cfg.parts[1]
	return cfg.parts[2]

func resolve(id: String) -> String:
	return replacements.get(id,id)

func hit(h, dir: Vector2, name: String) -> void:
	if name != h.spear.heavy.name:
		return
	var part := part_at(h.enemy,dir)
	if parts[part.id] <= 0:
		return
	parts[part.id] -= 1
	if parts[part.id] == 0:
		replacements.merge(part.changes,true)
		fossils.append(part.fossil)
		h.mark("break",part.id)
		h.cues.append(cfg.break_cue)
		broken_notice = "%s broken   +   %s" % [part.name,part.fossil]
		notice_left = 89

func pattern(e) -> void:
	var stage: Dictionary = cfg.phases[phase]
	var sequence: Array = stage.sequence
	current = resolve(sequence[cursor % sequence.size()])
	e.cfg.attack = cfg.attacks[current]
	e.cfg.speed = cfg.speed*stage.speed
	e.cfg.recovery = e.cfg.attack.rest

func incoming(e) -> bool:
	return phase+1 < cfg.phases.size() and e.hp <= roundi(cfg.health*cfg.phases[phase+1].at)

func new_phase(h,e) -> void:
	phase += 1
	if orbit:
		orbit.clear()
	if fuse:
		fuse.clear()
	if tide:
		tide.clear()
	if wave:
		wave.clear()
	if disc:
		disc.clear()
	if rod:
		rod.clear()
	if snare:
		snare.clear()
	if wake:
		wake.clear()
	cursor = 0
	spots.clear()
	outside = 0
	e.mode = "transition"
	e.left = int(cfg.transition)
	e.poise = int(cfg.poise)
	e.push = Vector2.ZERO
	if theft and phase == theft.phase:
		theft.take(h)
	h.mark("phase",phase)
	h.cues.append(cfg.phase_cue)
	h.counter_left = 0

func rim(h, e) -> void:
	var next: float = cfg.phases[phase].ring
	if cfg.arena.has("flood") and h.terrain:
		var flood: Array = cfg.arena.flood
		if e.mode == "transition":
			h.terrain.water_radius = lerpf(flood[phase-1],flood[phase],smoothstep(0,cfg.transition,cfg.transition-e.left))
		else:
			h.terrain.water_radius = flood[phase]
	if e.mode == "transition":
		var prev: float = cfg.phases[phase-1].ring
		radius = lerpf(prev,next,smoothstep(0,cfg.transition,cfg.transition-e.left))
		return
	radius = next
	if ((h.pos-h.center)/h.bounds).length() <= radius:
		outside = 0
		return
	outside += 1
	if outside >= cfg.arena.warning and (outside-int(cfg.arena.warning))%int(cfg.arena.interval) == 0:
		h.receive(int(cfg.arena.damage),h.center.direction_to(h.pos),false,true)
		h.mark("burn",h.pos)

func lock(h,e,attack: Dictionary) -> void:
	cursor += 1
	if attack.kind == "orbit":
		orbit.lock(h,e,cfg.phases[phase].get("reverse",false))
	if attack.kind == "fuse":
		fuse.lock(h,e,cfg.phases[phase].get("twin",false))
	if attack.kind == "tide":
		tide.lock(h,e,cfg.phases[phase].get("reverse",false))
	if attack.kind == "wave":
		wave.lock(h,e,cfg.phases[phase].get("echo",false))
	if attack.kind == "disc":
		disc.lock(h,e,cfg.phases[phase].get("fork",false))
	if attack.kind == "bolt":
		rod.lock(h,e,cfg.phases[phase].get("relay",false))
	if attack.kind == "snare":
		snare.lock(h,e,cfg.phases[phase].get("twin",false))
	spots.clear()
	if attack.get("wake",false):
		wake.lock(h,e,cfg.phases[phase].get("cross",false))
	if attack.kind == "sweep":
		e.target = e.pos
	if attack.kind != "flare":
		return
	spots.append(e.target)
	for i in range(1,int(attack.count)):
		var angle: float = e.face.angle()+PI*0.5+TAU*(i-1)/(attack.count-1)
		spots.append(h.constrain(e.target+Vector2.from_angle(angle)*float(attack.offset)))

func volley(h,e,attack: Dictionary) -> void:
	if e.left == cfg.rise_lead:
		h.cues.append("rise")
	if e.left > 0:
		if attack.has("pull") and h.action not in ["execute","dodge","counter"]:
			if h.pos.distance_to(e.target) <= attack.radius:
				h.pos = h.constrain(h.pos.move_toward(e.target,float(attack.pull)/60.0))
		return
	e.mode = "recover"
	e.left = int(attack.rest)+e.jitter()
	h.mark("release",attack.kind)
	h.mark("solar",spots.duplicate())
	for spot in spots:
		if h.pos.distance_to(spot) <= attack.radius:
			h.receive(int(attack.damage),e.face,false,true)
			break
	spots.clear()

func quake(h,e,attack: Dictionary) -> void:
	if e.left == cfg.rise_lead:
		h.cues.append("rise")
	if e.left:
		return
	e.mode = "recover"
	e.left = int(attack.rest)+e.jitter()
	h.mark("release",attack.kind)
	h.mark("land",h.pos)
	h.receive(int(attack.damage),e.face,false,false,true)

func tick(h,e) -> void:
	notice_left = maxi(0,notice_left-1)
	phase_ticks[phase] += 1
	if incoming(e) and e.mode != "transition":
		new_phase(h,e)
	rim(h,e)
	if orbit:
		orbit.tick(e)
	if fuse:
		fuse.tick(e)
	if tide:
		tide.tick(h,e)
	if wave:
		wave.tick(e)
	if disc:
		disc.tick(e)
	if rod:
		rod.tick(e)
	if snare:
		snare.tick(e)
	if wake:
		wake.tick(h,e)
	if e.mode == "transition":
		if not e.left:
			e.mode = "approach"
			e.left = 10
		return
	if e.mode in ["recover","stunned","stagger"]:
		spots.clear()
		if not e.left:
			if e.mode == "stagger":
				e.poise = int(cfg.poise)
			e.mode = "approach"
			e.left = e.jitter()
		return
	if e.mode == "approach":
		pattern(e)
	var attack: Dictionary = e.cfg.attack
	if attack.kind == "fuse" and e.mode=="windup":
		fuse.advance(h,e,attack)
		return
	if attack.kind == "orbit" and e.mode=="windup":
		orbit.advance(h,e,attack)
		return
	if attack.kind == "tide" and e.mode=="windup":
		tide.advance(h,e,attack)
		return
	if attack.kind == "wave" and e.mode in ["windup","pulse"]:
		wave.advance(h,e,attack)
		return
	if attack.kind == "disc" and e.mode in ["windup","casting"]:
		disc.advance(h,e,attack)
		return
	if e.mode == "windup":
		if e.left == attack.get("feint",-1):
			h.cues.append("clack")
			h.mark("feint")
		if attack.kind == "snare":
			snare.advance(h,e,attack)
			return
		if attack.kind == "bolt":
			rod.advance(h,e,attack)
			return
		if attack.kind == "quake":
			quake(h,e,attack)
			return
	if e.mode == "windup" and attack.kind == "flare":
		volley(h,e,attack)
		return
	var before: String = e.mode
	e.special(h,attack)
	if before == "leap" and e.mode != "leap" and attack.get("wake",false):
		wake.land(h)
	if before == "approach" and e.mode == "windup":
		lock(h,e,attack)
