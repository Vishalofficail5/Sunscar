extends RefCounted
## Shared actor track. Simulation markers drive contacts, never the render frame rate.
const Hunt = preload("res://simulation/hunt.gd")
var beast: bool
var cfg: Dictionary
var cast: Dictionary
var state := "idle"
var state_age := 0
var last_tick := -1
var facing := Vector2.RIGHT
var octant := 0
var flip := false
var row := 0
var col := 0
var previous := Vector2.ZERO
var planted := Vector2.ZERO
var stride := 0.0
var step := 0
var footfall := false
var lean := 0.0
var flutter := 0.0
var tint := Color.WHITE
var grip := Vector2.ZERO
var tip := Vector2.ZERO
var charged := false
var second := Vector2.ZERO
var offhand := false
var second_tip := Vector2.ZERO
var hand_slot := "grips"
var trail := false
var contact := false
var attack_tick := -100
var parry_tick := -100
var projection: float
var previous_pose := -1

func _init(is_beast: bool, visual: Dictionary, scale_y: float) -> void:
	beast = is_beast
	cfg = visual.motion
	cast = visual.cast
	projection = scale_y

func transition(next: String) -> void:
	if state != next:
		state_age = 0
		state = next
	else:
		state_age += 1

func sample(h: Hunt, foot: Vector2, actor: Hunt.Predator = null) -> void:
	footfall = false
	var fresh := last_tick != h.ticks
	if not fresh and not h.result and h.ticks > 0:
		return
	var e := actor if actor else h.enemy
	var ground := e.pos if beast else h.pos
	var distance := 0.0 if last_tick < 0 else ground.distance_to(previous)
	var moving := distance > 0.02 and (e.moving if beast else h.velocity.length() > 1)
	var dir := e.face if beast else (h.aim if h.action == "idle" else h.locked)
	if not dir.is_zero_approx():
		facing = dir.normalized()
	octant = posmod(roundi(facing.angle() * 4.0 / PI),8)
	if absf(facing.x) > 0.04:
		flip = facing.x < 0
	contact = fresh and h.markers.has("release" if beast else "swing")
	if beast and h.ecology:
		contact = fresh and h.ticks == e.release_tick
	if contact:
		attack_tick = h.ticks
	if fresh and (h.markers.has("parry") or h.markers.has("reflect")):
		parry_tick = h.ticks
	var length: float = cfg.beast_step if beast else cfg.hunter_step
	if moving:
		stride += distance
		if stride >= length:
			stride = fmod(stride,length)
			step = (step+1) % 4
			footfall = true
	else:
		stride = 0
		step = 0
	lean = 0
	tint = Color.WHITE
	var base := "walk" if moving else "idle"
	var life := e.hp if beast else h.hp
	if life <= 0:
		transition("death")
		var fall := smoothstep(0,e.cfg.death if beast and e.apex else cfg.death_ticks,state_age)
		lean = -1.23 * fall
		tint.a = 1.0 - 0.76 * fall
	elif beast:
		predator_pose(h,base,e)
	else:
		hunter_pose(h,base)
	if beast:
		lean += facing.y * 0.14
		if facing.y < -0.35:
			tint *= Color(0.95,0.95,1.0)
	if flip:
		lean = -lean
	var amplitude: float = cfg.tail_sway if beast else cfg.cloth_sway
	flutter = amplitude * sin(h.ticks*(0.13 if beast else 0.18)) * (1.0 if moving else 0.56)
	if not beast and col == 3:
		flutter = 0.0
	# Lock ground contact for each support phase. Airborne poses deliberately release it.
	var pose := row*8 + col*2 + int(flip)
	if not moving or footfall or previous_pose != pose or state in ["dodge","counter","knockback"]:
		planted = foot
	previous_pose = pose
	previous = ground
	last_tick = h.ticks
	if not beast:
		weapon(h,foot)

func predator_pose(h: Hunt, base: String, e: Hunt.Predator) -> void:
	var sign_x := -1.0 if flip else 1.0
	row = int(e.cfg.pose)
	col = int(cfg.beast_walk[step]) if base == "walk" else 0
	if e.mode == "transition":
		transition("phase")
		col = 3
		lean = -0.24*sin(PI*float(e.left)/e.cfg.transition)
		tint = Color(1.4,1.1,0.85)
	elif e.mode in ["rush","leap","pulse"]:
		transition("attack")
		col = 3
		lean = 0.13
	elif contact or (e.mode == "recover" and h.ticks-attack_tick < cfg.contact_ticks):
		transition("attack")
		col = 3
		lean = 0.13
	elif e.mode in ["bite","spit","windup"]:
		transition("anticipation")
		var duration: int = e.apex.wave.duration if e.apex and e.apex.wave and e.apex.wave.active else e.windup()
		if e.apex and e.apex.tide and e.apex.tide.active:
			duration = e.apex.tide.duration
		var phase := 1.0 - float(e.left)/duration
		col = 2 if phase > 1.0 - cfg.windup_fraction else 0
		lean = -0.18 * phase
		tint = Color.WHITE.lerp(Color("ffcb88"),phase * 0.6)
	elif e.mode in ["stunned","stagger","pinned","carrying"]:
		transition("stagger")
		lean = -0.12 + 0.05*sin(state_age*0.45)
		tint = Color(0.78,1.14,1.12)
	elif e.flash > 0 or e.push.length() > 0.65:
		transition("knockback" if e.push.length() > 0.65 else "hit")
		col = 1
		lean = sign_x * e.push.normalized().x * float(cfg.recoil)
	elif e.mode == "recover" and e.left <= e.cfg.recovery + e.cfg.variance:
		transition("recovery")
		lean = 0.12 * (1.0 - smoothstep(0,14,state_age))
	else:
		transition(base)
		lean = sin(h.ticks * 0.09) * 0.022 if base == "idle" else 0.045
	if e.apex:
		tint *= Color(e.cfg.get("tint","c4d7ff"))
	if e.flash > 0:
		tint = Color(1.58,1.34,1.13)

func hunter_pose(h: Hunt, base: String) -> void:
	var rear := 2 if octant in [5,6,7] else 0
	row = rear + 1
	col = 0
	charged = false
	match h.action:
		"execute":
			transition("execution")
			col = 1 if h.age < h.data.advanced.execute.contact else 2
			lean = -0.2 if col == 1 else 0.21
		"brawl":
			transition("anticipation")
			col = 1 if h.advanced.unarmed == 0 else 0
		"toss":
			transition("anticipation")
			col = 1
			lean = -0.24
		"spear":
			charged = h.age >= h.spear.charge_ticks
			transition("charge" if h.age >= h.duration else ("combo" if h.combo else "anticipation"))
			col = 1
			lean = -0.1 - 0.085 * minf(1,float(h.age)/h.spear.charge_ticks)
		"recover":
			if contact or h.ticks-attack_tick < cfg.contact_ticks:
				transition("attack")
				col = 3 if h.last_move == h.data.advanced.unarmed[1] else 2
				lean = 0.12
			else:
				transition("recovery")
				lean = 0.08*(1.0-float(h.age)/h.duration)
		"counter":
			transition("counter")
			col = 1
			lean = 0.19
		"dodge":
			transition("dodge")
			row = rear
			col = 3
			tint.a = 0.65 if h.age < h.player.invulnerable else 1.0
			lean = 0.26
		"spin":
			transition("parry" if h.ticks-parry_tick < 4 else "spin")
			col = 2 if contact else 3
			lean = -0.09
		"hurt":
			transition("hit")
			lean = -0.21*(1.0-float(h.age)/h.duration)
			tint = Color(1.47,0.65,0.51)
		_:
			transition(base)
			if base == "walk":
				row = rear
				col = int(cfg.walk[step])
			else:
				lean = 0.016 * sin(h.ticks*0.075)
	if h.action == "idle" and base == "idle":
		match h.kit.weapon.get("stance","balanced"):
			"braced": lean += 0.073
			"swept": lean += 0.105
			"crossed": lean += 0.135
			"raised":
				row = rear
				lean -= 0.055
	elif h.action == "spear":
		match h.kit.ability.kind:
			"slam": lean -= 0.16
			"slash": lean -= 0.14
			"bleed":
				col = 0 if h.combo == 1 else 1
				lean += 0.17
			"lob": lean -= 0.09
	if h.grace > 0 and h.grace%6 < 3:
		tint.a *= 0.76

func weapon(h: Hunt, foot: Vector2) -> void:
	hand_slot = "grips"
	if h.kit.ability.kind in ["slam","lob","slash"] and row in [0,1] and col == 0:
		hand_slot = "other"
	var hold: Array = cast[hand_slot][row][col]
	var local := Vector2(hold[0]-156.5,hold[1]-cast.anchors[row][col])
	if flip:
		local.x = -local.x
	grip = foot + local.rotated(lean) * float(cast.hunter_size)/313.0
	if h.kit.ability.kind != "pin":
		preload("res://visuals/gear.gd").animate(self,h,foot)
		return
	var angle := facing.angle()
	var reach := 107.0
	trail = false
	match h.action:
		"execute":
			reach = 170 if h.age >= h.data.advanced.execute.contact else 70
		"spear", "counter", "toss":
			reach = 90 - 31 * minf(1,float(h.age)/h.duration)
			if h.combo == 2 and h.action == "spear":
				angle -= deg_to_rad(h.spear.moves[2].arc)*0.48
		"recover":
			var phase := float(h.age)/h.duration
			reach = lerpf(h.last_move.reach,107,smoothstep(0.15,1,phase))
			trail = h.age < cfg.trailed_ticks
			if h.last_move == h.spear.moves[2]:
				angle += deg_to_rad(h.last_move.arc)*0.5*sin(PI*phase)
		"spin":
			angle += TAU*(h.age - h.spear.spin.windup)/h.duration
			reach = h.spear.spin.reach
			trail = true
		"dodge":
			reach = 57
	tip = foot + Vector2(cos(angle),projection*sin(angle))*reach - Vector2(0,53)
	# Bring the shaft through the supporting fist for level idle aim.
	if h.advanced.weapon != "held":
		trail = false
	if row == 1 and col == 0 and h.action == "idle":
		var hand: Array = cast.forward_hand
		var offset := Vector2(hand[0]-hold[0],hand[1]-hold[1])
		if flip:
			offset.x *= -1
		offset = offset.rotated(lean)
		var level := grip.y + (tip.x-grip.x)*offset.y/offset.x
		tip.y = lerpf(level,tip.y,smoothstep(0.0,0.28,absf(facing.y)))
