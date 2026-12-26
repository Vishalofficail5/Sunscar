extends RefCounted
## The locked target is shared by the warning graphic and the damage test.
const Apex = preload("res://simulation/apex.gd")
var apex: Apex
var alert := false
var scatter := 0
var rage := 0
var lure := Vector2.ZERO
var rammed: Array = []
var dead := false
var adaptive := false
var streak := 0
var repeated := ""
var guard := 0
var hits_left := 0
var evade_dir := Vector2.ZERO
var pattern_index := 0
var release_tick := -1
var broken := false
var bleed := 0
var bleed_left := 0
var bleed_next := 0
var burn_cd := 0
var heat := 0
var rooted := 0
var barb := 0
var damp := false
var mud_until := 0
var replay_index := 0
var replay_tick := 0

func echo_step(h) -> void:
	var frames: Array = cfg.tape
	var swing := false
	replay_tick += 1
	if frames:
		if replay_tick > frames[-1].at+12:
			replay_tick = 1
			replay_index = 0
		while replay_index < frames.size() and frames[replay_index].at <= replay_tick:
			swing = swing or frames[replay_index].strike
			replay_index += 1
		var frame: Dictionary = frames[maxi(0,replay_index-1)]
		var dest: Vector2 = h.constrain(h.center+(frame.pos-h.center)*Vector2(-1,1))
		pos = pos.move_toward(dest,13.0 if frame.dodge else 5.4)
		moving = true
	face = pos.direction_to(h.pos)
	if left == 0 and (swing or h.ticks-release_tick >= 100):
		lock_attack(h,"windup","clack")

var wall_ready := false

func buried() -> bool:
	return mode == "windup" and cfg.attack.kind == "erupt"

func lift() -> float:
	if mode != "leap":
		return 0.0
	return float(cfg.attack.get("height",87))*sin(PI*float(left)/cfg.attack.travel)

func rejects(h, label: String) -> bool:
	if mode == "leap" and cfg.attack.get("wake",false) and lift()>58:
		return true
	if buried() or mode == "evade":
		return true
	if label == "Execution":
		return false
	if mode == "parry":
		h.cues.append("clack")
		h.impact(-face,0.35,"Parried")
		if pos.distance_to(h.pos) <= cfg.attack.range:
			lock_attack(h,"windup","rise")
			hits_left = int(cfg.attack.hits)
		else:
			mode = "approach"
			left = int(cfg.recovery)
		return true
	if not h.data.has("ecology"):
		return false
	var rule: Dictionary = h.data.ecology.adapt
	if not adaptive and not (apex and not apex.practice and apex.phase+1 >= rule.boss_phase):
		return false
	if guard and label == repeated:
		h.impact(-face,0.25,"Vary your attack")
		h.cues.append("clack")
		return true
	streak = streak+1 if repeated == label else 1
	repeated = label
	guard = 0
	if streak >= rule.after:
		streak = 0
		guard = int(rule.guard)
		h.kit.show("Guard  /  Change moves")
	return false

func duel(h, a: Dictionary) -> void:
	match mode:
		"approach":
			face = pos.direction_to(h.pos)
			if pos.distance_to(h.pos) > a.range:
				pos = pos.move_toward(h.pos,cfg.speed/60.0)
				moving = true
			elif left == 0:
				mode = "parry"
				left = int(a.parry)
				h.cues.append("clack")
		"parry":
			if left == 0:
				mode = "evade"
				left = int(a.dodge)
				evade_dir = face.orthogonal() * (-1 if rng.randi()%2 else 1)
		"evade":
			pos = h.constrain(pos+evade_dir*float(a.stride))
			moving = true
			if left == 0:
				if pos.distance_to(h.pos) > a.range+a.lunge:
					mode = "approach"
					return
				hits_left = int(a.hits)
				lock_attack(h,"windup","rise")
		"windup":
			if left:
				return
			release_tick = h.ticks
			h.mark("release",a.kind)
			h.mark("land",target)
			pos = pos.move_toward(target,minf(a.lunge,maxf(0,pos.distance_to(target)-cfg.body)))
			if target.distance_to(h.pos) <= a.radius:
				h.receive(int(a.damage),face,false)
				if mode != "windup":
					return
			hits_left -= 1
			if hits_left and pos.distance_to(h.pos) <= a.range:
				lock_attack(h,"windup","clack")
			else:
				mode = "recover"
				left = int(cfg.recovery)

var cfg: Dictionary
var pos: Vector2
var hp: int
var poise: int
var origin := Vector2.ZERO
var connected := false
var mode := "approach"
var left := 0
var ranged_cd := 0
var target := Vector2.ZERO
var face := Vector2.LEFT
var push := Vector2.ZERO
var flash := 0
var moving := false
var shot := false
var returned := false
var orb := Vector2.ZERO
var direction := Vector2.ZERO
var rng := RandomNumberGenerator.new()

func _init(data: Dictionary, start: Vector2, hunt_seed: int) -> void:
	cfg = data
	if data.has("phases"):
		cfg = data.duplicate(true)
		apex = Apex.new(data)
		apex.pattern(self)
	pos = start
	hp = int(cfg.health)
	poise = int(cfg.poise)
	rng.seed = hunt_seed
	left = int(cfg.first_delay) + jitter()

func jitter() -> int:
	return rng.randi_range(0, int(cfg.variance))

func windup() -> int:
	if cfg.has("attack"):
		return int(cfg.attack.windup)
	return int(cfg.bite_windup if mode == "bite" else cfg.spit_windup)

func stun() -> void:
	if mode in ["pinned","carrying","stagger"]:
		return
	mode = "stunned"
	left = int(cfg.stun)

func in_bite(point: Vector2) -> bool:
	return point.distance_squared_to(target) <= cfg.bite_radius * cfg.bite_radius

func tick(hunt) -> void:
	guard = maxi(0,guard-1)
	flash = maxi(0, flash - 1)
	ranged_cd = maxi(0, ranged_cd - 1)
	moving = false
	hunt.advanced.displace(hunt,self)
	if shot:
		advance_shot(hunt)
	if hp <= 0 or hunt.hp <= 0:
		return
	left = maxi(0, left - 1)
	if apex:
		apex.tick(hunt,self)
		return
	if mode == "carrying":
		return
	if cfg.has("tape") and mode == "approach":
		echo_step(hunt)
		return
	if hunt.ecology and mode == "approach" and hunt.ecology.approach(hunt,self):
		return
	if cfg.has("attack") and cfg.attack.kind == "combo" and mode in ["approach","windup","parry","evade"]:
		duel(hunt,cfg.attack)
		return
	if cfg.has("attack") and mode in ["approach","windup","leap","rush"]:
		special(hunt,cfg.attack)
		return
	match mode:
		"approach":
			var distance := pos.distance_to(hunt.pos)
			face = pos.direction_to(hunt.pos)
			if left == 0 and distance <= cfg.bite_range:
				lock_attack(hunt, "bite", "clack")
			elif left == 0 and ranged_cd == 0 and not shot:
				lock_attack(hunt, "spit", "hiss")
			elif distance > cfg.stand_off:
				pos = pos.move_toward(hunt.pos, cfg.speed / 60.0)
				moving = true
		"bite", "spit":
			if left == int(cfg.rise_lead):
				hunt.cues.append("rise")
			if left == 0:
				release_tick = hunt.ticks
				hunt.mark("release",mode)
				var bite := mode == "bite"
				mode = "recover"
				left = int(cfg.recovery) + jitter()
				if bite:
					if in_bite(hunt.pos):
						hunt.receive(int(cfg.bite_damage), face, false)
				else:
					if cfg.has("pattern"):
						left = int(cfg.attack.get("rest",cfg.recovery))
						cfg.spit_damage = cfg.attack.damage
					direction = face
					orb = pos
					shot = true
					returned = false
					ranged_cd = int(cfg.range_cooldown)
		"recover", "stunned", "stagger", "pinned":
			if left == 0:
				if mode == "stagger":
					poise = int(cfg.poise)
				if mode == "recover" and cfg.has("pattern"):
					pattern_index = (pattern_index+1)%cfg.pattern.size()
					cfg.attack = cfg.pattern[pattern_index]
				mode = "approach"
				left = jitter()

func special(h, attack: Dictionary) -> void:
	if mode == "approach":
		face = pos.direction_to(h.pos)
		if pos.distance_to(h.pos) > attack.range:
			pos = pos.move_toward(h.pos,cfg.speed/60.0)
			moving = true
		elif left == 0:
			if attack.kind == "spit":
				if not shot:
					lock_attack(h,"spit","hiss")
				return
			lock_attack(h,"windup","clack")
			if attack.kind == "charge":
				target = h.constrain(pos+face*float(attack.distance))
		return
	if mode == "windup":
		if left == cfg.rise_lead:
			h.cues.append("rise")
		if left:
			return
		release_tick = h.ticks
		rammed.clear()
		if attack.kind == "erupt":
			pos = target
		h.mark("release",attack.kind)
		origin = pos
		connected = false
		if attack.travel > 0:
			mode = "rush" if attack.kind == "charge" else "leap"
			left = int(attack.travel)
			return
	if mode in ["leap","rush"]:
		var last := pos
		pos = origin.lerp(target,1.0-float(left)/attack.travel)
		moving = true
		if mode == "rush" and h.ecology:
			h.ecology.charge(h,self,last,pos)
		if mode == "rush" and not connected:
			var closest := Geometry2D.get_closest_point_to_segment(h.pos,last,pos)
			if closest.distance_to(h.pos) <= attack.radius:
				connected = true
				h.receive(int(attack.damage),face,false)
				if mode != "rush":
					return
		if left:
			return
	mode = "recover"
	left = int(attack.get("rest",cfg.recovery)) + jitter()
	if attack.kind != "charge":
		h.mark("land",target)
		if target.distance_to(h.pos) <= attack.radius:
			h.receive(int(attack.damage),face,false)

func lock_attack(hunt, kind: String, cue: String) -> void:
	mode = kind
	target = hunt.pos
	face = pos.direction_to(target)
	left = windup()
	if kind=="windup":
		match cfg.attack.kind:
			"flare","snare","bolt","wave","tide","fuse","orbit": cue = "alarm"
			"disc": cue = "hiss"
	hunt.cues.append(cue)

func advance_shot(hunt) -> void:
	var previous := orb
	orb += direction * float(cfg.return_speed if returned else cfg.shot_speed) / 60.0
	var victim: Vector2 = pos if returned else hunt.pos
	var closest := Geometry2D.get_closest_point_to_segment(victim, previous, orb)
	if closest.distance_to(victim) <= cfg.shot_radius:
		shot = false
		if returned:
			hunt.mark("returned")
			hunt.strike(int(cfg.return_damage), direction, 34.0, 0.75, "Reflected")
			stun()
		elif hunt.receive(int(cfg.spit_damage), direction, true) == "reflect":
			returned = true
			direction = orb.direction_to(pos)
			shot = true
	elif hunt.data.has("path"):
		if orb.distance_to(pos) > hunt.data.path.detect * 2:
			shot = false
	elif not Rect2(-50, -750, 1700, 1500).has_point(orb):
		shot = false
