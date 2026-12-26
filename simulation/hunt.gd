extends RefCounted
## Positions are on a flat ground plane. Presentation alone foreshortens Y.
const Predator = preload("res://simulation/predator.gd")
const DT := 1.0 / 60.0
var data: Dictionary
var player: Dictionary
var spear: Dictionary
var enemy: Predator
var foes: Array[Predator] = []
const Ecology = preload("res://simulation/ecology.gd")
var ecology: Ecology
const Terrain = preload("res://simulation/terrain.gd")
var terrain: Terrain
const Challenge = preload("res://simulation/challenge.gd")
var challenge: Challenge
const Powers = preload("res://simulation/powers.gd")
var powers: Powers
var center: Vector2
var bounds: Vector2
var pos: Vector2
var velocity := Vector2.ZERO
var target_locked := false
var aim := Vector2.RIGHT
var locked := Vector2.RIGHT
var hp: int
var ticks := 0
const Stages = preload("res://simulation/stages.gd")
const Ally = preload("res://simulation/ally.gd")
var ally: Ally
const Boons = preload("res://simulation/boons.gd")
var boons: Boons
var materials := 0
var healing := 0
var saved := false
var wet := false

func restore(fraction: float) -> void:
	var before := hp
	hp = mini(int(player.health),hp+roundi(player.health*fraction))
	var healed := hp - before
	if healed > 0:
		emit_dmg(pos,healed,"heal","")

var result := ""
var action := "idle"
var age := 0
var duration := 0
var combo := 0
var combo_left := 0
var dodge_cd := 0
var spin_cd := 0
var counter_left := 0
var grace := 0
var score := 0
var dealt := 0
var taken := 0
var chain := 0
var last_move: Dictionary = {}
var feedback := ""
var notice_left := 0
var cues: Array[String] = []
var shake := Vector2.ZERO
var stop_time := 0.0
var slow := 0
var credit := 0.0
var pending := {}
var commands := preload("res://simulation/commands.gd").new()
var markers := {}
var damage_events: Array[Dictionary] = []
var weapon_damage_mult := 1.0
var training := false
const DEFAULT_MAX_HP_CAP: int = 300
const DEFAULT_TEETH_MULT_PER_LEVEL: float = 0.15
const HEAVY_WEIGHT_THRESHOLD: float = 0.7
const Advanced = preload("res://simulation/advanced.gd")
var advanced: Advanced
const Kit = preload("res://simulation/kit.gd")
var kit: Kit

# These transient events belong to one fixed tick, including any hitstop after it.
func mark(tag: String, payload: Variant = true) -> void:
	markers[tag] = payload

func emit_dmg(world_pos: Vector2, amount: int, kind: String, label: String = "") -> void:
	if amount <= 0:
		return
	damage_events.append({"pos":world_pos,"amount":amount,"kind":kind,"label":label})

func pair(values: Array) -> Vector2:
	return Vector2(values[0], values[1])

func _init(config: Dictionary, hunt_seed: int, weapon := {}, style := {}) -> void:
	data = config
	advanced = Advanced.new(data.advanced)
	advanced.fury = int(data.get("start_fury",0))
	player = data.hunter.duplicate()
	if data.has("bonus_hp"):
		player.health = mini(int(data.get("max_hp_cap",DEFAULT_MAX_HP_CAP)),int(player.health)+int(data.bonus_hp))
	kit = Kit.new(weapon,style)
	var levels: Variant = data.get("weapon_levels",{})
	if levels is Dictionary:
		var wid: String = str(kit.weapon.get("id","spear"))
		var lv: int = maxi(0,int((levels as Dictionary).get(wid,0)))
		weapon_damage_mult = 1.0 + float(lv)*float(data.get("teeth_mult_per_level",DEFAULT_TEETH_MULT_PER_LEVEL))
	spear = weapon.get("timing",data.spear)
	center = pair(data.arena.center)
	bounds = pair(data.arena.bounds)
	pos = pair(data.arena.hunter_spawn)
	hp = int(player.health)
	if data.has("build"):
		powers = Powers.new(data.build)
	if data.has("region"):
		terrain = Terrain.new(self)
	if data.enemy.has("members"):
		ecology = Ecology.new(self,hunt_seed)
	else:
		enemy = Predator.new(data.enemy, pair(data.arena.enemy_spawn), hunt_seed)
		foes.append(enemy)
	if data.has("event"):
		challenge = Challenge.new(self,data.event,hunt_seed)
	if enemy:
		var facing := pos.direction_to(enemy.pos)
		if facing.length_squared() > 0.001:
			aim = facing
			locked = facing
	if data.has("ally") and enemy:
		var off: Array = data.ally.get("offset",[-135,90])
		ally = Ally.new(data.ally,constrain(pos+pair(off)))
	if data.has("boons"):
		boons = Boons.new()
		boons.import_ids(data.boons)
	if powers and enemy.apex and "chase" in powers.vows:
		enemy.apex.cfg = enemy.apex.cfg.duplicate(true)
		enemy.apex.cfg.speed *= powers.cfg.vows[1].speed
	if enemy.apex and enemy.cfg.has("theft"):
		if not powers:
			powers = Powers.new({"cfg":data.world.builds,"items":{},"mask":"","vows":[]})
		enemy.apex.theft = enemy.apex.Theft.new(self,enemy.cfg.theft)
	if data.has("boss_wound"):
		enemy.hp = roundi(enemy.cfg.health*(1.0-data.boss_wound))

func constrain(point: Vector2) -> Vector2:
	if data.has("path"):
		return Stages.limit(data.path,point)
	return center + ((point - center) / bounds).limit_length() * bounds

# Real-time effects never change the fixed simulation step or discard button edges.
func advance(input: Dictionary) -> void:
	if result != "":
		return
	for key in ["heal", "attack", "spin", "dodge", "execute", "toss", "fury"]:
		if input.get(key, false):
			pending[key] = true
	shake *= data.feel.shake_decay
	var frozen := minf(DT, stop_time)
	stop_time -= frozen
	credit += (DT - frozen) * (float(data.feel.slow_factor) if slow > 0 else 1.0)
	if slow > 0 and frozen == 0:
		slow -= 1
	if credit + 0.000001 >= DT:
		credit = maxf(0.0, credit - DT)
		pending.merge(input, false)
		step(pending)
		pending = {}

func step(input: Dictionary) -> void:
	if result != "":
		return
	markers.clear()
	damage_events.clear()
	ticks += 1
	age += 1
	dodge_cd = maxi(0, dodge_cd - 1)
	spin_cd = maxi(0, spin_cd - 1)
	counter_left = maxi(0, counter_left - 1)
	grace = maxi(0, grace - 1)
	notice_left = maxi(0, notice_left - 1)
	combo_left = maxi(0, combo_left - 1)
	if not combo_left and action != "spear":
		combo = 0
	if action not in ["spear", "counter", "toss", "brawl"] and age >= duration:
		action = "idle"
	var move: Vector2 = input.get("move", Vector2.ZERO)
	move = move.limit_length()
	var facing: Vector2 = input.get("aim", aim)
	if facing.length_squared() > 0.001:
		aim = facing.normalized()
	if powers:
		powers.tick(self)
	if input.get("heal",false) and materials and hp < player.health and not healing:
		materials -= 1
		var heal_ticks: int = maxi(0, int(data.heal.ticks))
		if heal_ticks == 0:
			restore(data.heal.fraction)
		else:
			healing = heal_ticks
			commands.clear()
	if healing:
		input = {}
		move = Vector2.ZERO
		healing -= 1
		if not healing:
			restore(data.heal.fraction)
	advanced.advance(self,input)
	if not healing:
		commands.choose(self,input,move)
	move_player(move)
	kit.tick(self,input)
	if terrain:
		terrain.advance(self)
	if ecology:
		ecology.deaths(self)
	if enemy.hp > 0 or challenge or data.has("path"):
		advanced.actions(self)
		attack_tick(input.get("held", false))
	var cleared := false
	if ecology:
		cleared = ecology.advance(self)
		if data.has("path"):
			cleared = Stages.visit(self)
	else:
		if enemy.hp > 0:
			tick_enemy()
		cleared = enemy.hp <= 0
	if ally:
		ally.step(self)
	if boons:
		if markers.get("begin","") == "dodge":
			boons.on_dodge(self)
		boons.tick(self)
	if training:
		return
	if powers:
		powers.record(self)
	if powers and hp <= 0:
		result = "Hunter fallen"
	elif challenge:
		result = challenge.finish(self,cleared)
	elif cleared and (hp > 0 or not ecology):
		result = "Hunt complete"
	elif hp <= 0:
		result = "Hunter fallen"
	elif not data.has("path") and ticks >= int(data.arena.seconds) * 60:
		result = "Time expired"
	if result != "":
		if enemy.apex and enemy.apex.theft and result == "Hunt complete":
			enemy.apex.theft.restore(self)
		for actor in foes:
			actor.shot = false

func tick_enemy() -> void:
	var start := enemy.pos
	var wading := terrain and enemy.mode == "approach" and (terrain.wet(start) or advanced.in_pit(start))
	enemy.tick(self)
	if wading and enemy.moving and enemy.mode == "approach":
		enemy.pos = start.lerp(enemy.pos,data.advanced.pit.slow if advanced.in_pit(start) else terrain.cfg.water.slow)
	if powers and enemy.mode == "approach" and enemy.moving:
		if enemy.rooted:
			enemy.pos = start
		elif enemy.damp:
			enemy.pos = start.lerp(enemy.pos,powers.rules.slow)
	if enemy.hp <= 0 or enemy.buried() or enemy.mode in ["leap","rush","evade"] or action in ["dodge","execute"]:
		return
	var radius := float(enemy.cfg.body)
	if pos.distance_to(enemy.pos) < radius:
		var normal := enemy.pos.direction_to(pos)
		if normal.is_zero_approx():
			normal = -aim
		pos = constrain(enemy.pos + normal * radius)
		if enemy.mode not in ["pinned","carrying"]:
			enemy.pos = constrain(pos - normal * radius)

func begin(kind: String, length: int, direction: Vector2) -> void:
	action = kind
	age = 0
	duration = length
	locked = direction
	mark("begin",kind)
	kit.begin(self,kind)
	if powers:
		powers.begin(self,kind)

func can_counter() -> bool:
	return advanced.weapon == "held" and counter_left > 0 and pos.distance_to(enemy.pos) <= spear.counter.reach + spear.counter.approach

func move_player(move: Vector2) -> void:
	if action == "execute":
		return
	if action == "dodge":
		velocity = Vector2.ZERO
		pos = constrain(pos + locked * float(player.dodge_speed) * DT)
	elif action == "counter" and age < duration:
		var travel := float(spear.counter.approach) / duration
		pos = constrain(pos.move_toward(enemy.pos, minf(travel, maxf(0, pos.distance_to(enemy.pos) - 105))))
		velocity = Vector2.ZERO
	else:
		var speed := float(player.speed)
		match action:
			"spear", "toss": speed *= spear.charge_speed
			"spin": speed *= data.feel.spin_speed
			"recover": speed *= spear.recovery_speed
			"hurt": speed = 0.0
		if enemy.apex and enemy.apex.snare and enemy.apex.snare.slow_left > 0:
			speed *= enemy.apex.snare.cfg.slow
		if terrain and terrain.wet(pos):
			speed *= terrain.cfg.water.slow
		if not training and advanced.in_pit(pos):
			speed *= data.advanced.pit.slow
		velocity = velocity.move_toward(move * speed, player.acceleration * DT)
		pos = constrain(pos + velocity * DT)

func attack_tick(held: bool) -> void:
	var move: Dictionary
	if action == "spear":
		locked = aim
		if held or age < duration:
			return
		var charged: bool = age >= spear.charge_ticks
		move = spear.heavy if charged else spear.moves[combo]
		combo = 0 if charged else (combo + 1) % 3
		combo_left = int(spear.combo_window)
	elif action == "brawl" and age >= duration:
		move = data.advanced.unarmed[advanced.unarmed]
		advanced.unarmed = 1-advanced.unarmed
	elif action == "spin" and age == int(spear.spin.windup):
		move = spear.spin
	elif action == "counter" and age == duration:
		move = spear.counter
		locked = pos.direction_to(enemy.pos)
	else:
		return
	mark("swing", move)
	last_move = move
	if action != "spin":
		begin("recover", int(move.recovery), locked)
	if kit.swing(self,move):
		return
	if terrain and move == spear.heavy:
		terrain.trigger(self,pos,move.reach,true,true)
	var focus := enemy
	for actor in foes:
		var offset := actor.pos - pos
		if actor.hp > 0 and offset.length() <= move.reach and (move.arc >= 360 or absf(locked.angle_to(offset)) <= deg_to_rad(move.arc * 0.5)):
			enemy = actor
			if strike(int(move.damage), offset.normalized(), move.push, move.weight, move.name,int(move.get("poise",9))):
				mark("contact",move)
				kit.cut(self)
	enemy = focus

func impact(direction: Vector2, weight: float, message: String) -> void:
	var f: Dictionary = data.feel
	stop_time = lerpf(f.stop_light, f.stop_heavy, weight)
	shake = direction * lerpf(f.shake_light, f.shake_heavy, weight)
	feedback = message
	notice_left = 25

func strike(damage: int, direction: Vector2, push: float, weight: float, label: String, strain := 20) -> bool:
	if enemy.mode == "transition" or enemy.rejects(self,label):
		return false
	enemy.alert = true
	markers.erase("armor")
	if enemy.apex:
		enemy.apex.hit(self,direction,label)
		push *= enemy.cfg.push_scale
	if label != "Execution":
		damage += int(data.get("bonus_damage",0))
		if weapon_damage_mult != 1.0:
			damage = roundi(float(damage)*weapon_damage_mult)
		if powers:
			damage = powers.damage(self,damage,label)
		if data.has("debt"):
			damage = roundi(damage*data.debt.power)
		if boons:
			damage = roundi(damage*boons.damage_multiplier())
			if action == "counter":
				damage = roundi(damage*boons.counter_multiplier())
			strain = roundi(strain*boons.poise_multiplier())
	var move_name := label
	damage = advanced.modify(self,damage,direction,label)
	if markers.has("armor"):
		label = "Guard"
		strain = maxi(1,strain/4)
		push *= 0.25
	enemy.wall_ready = not data.has("path") and push >= data.advanced.wall.min_push
	if enemy.mode in ["pinned","carrying"]:
		push = 0
	if data.has("path"):
		damage = clampi(damage,int(data.path.min_damage),int(data.path.max_damage))
	var is_heavy: bool = weight >= HEAVY_WEIGHT_THRESHOLD
	mark("impact",{"point":enemy.pos,"direction":direction,"weight":weight,"damage":damage,"label":label,"heavy":is_heavy})
	var dmg_kind := "counter" if (action == "counter" or move_name == "Execution") else ("guard" if markers.has("armor") else ("heavy" if is_heavy else "hit"))
	emit_dmg(enemy.pos,damage,dmg_kind,label)
	dealt += mini(enemy.hp,damage)
	enemy.hp = maxi(1 if training else 0, enemy.hp - damage)
	if powers:
		powers.hit(self,move_name)
	if terrain:
		terrain.conduct(self,enemy)
	if boons:
		var is_heavy_move: bool = move_name == str(spear.heavy.get("name",""))
		var is_counter: bool = action == "counter" or move_name == "Execution"
		boons.on_player_hit(self,enemy,last_move,is_heavy_move,is_counter)
	advanced.drain(self,strain)
	enemy.flash = int(data.feel.flash_ticks)
	enemy.push = direction * push * (1.0 - float(data.feel.knock_decay))
	chain += 1
	score += damage * mini(chain, 5)
	impact(direction, weight, "%s  %d" % [label, damage])
	return true

func receive(damage: int, direction: Vector2, ranged: bool, hazard := false, pierce_dodge := false) -> String:
	if action == "execute":
		return "guard"
	if not hazard and action == "spin" and age < player.parry:
		if enemy.apex:
			enemy.apex.parries += 1
		mark("reflect" if ranged else "parry")
		kit.parry()
		if powers:
			powers.parry(self)
		counter_left = int(player.counter_window)
		slow = int(data.feel.slow_ticks)
		cues.append("clack")
		impact(-direction, 0.8, "Deflected" if ranged else "Parry")
		if not ranged:
			enemy.stun()
		advanced.earn(self,"parry")
		advanced.drain(self,int(data.advanced.execute.parry))
		return "reflect" if ranged else "parry"
	if not pierce_dodge and action == "dodge" and age < player.invulnerable:
		if enemy.apex:
			enemy.apex.dodges += 1
		advanced.earn(self,"perfect" if age < player.perfect else "evade")
		mark("evade")
		if age < player.perfect and not hazard:
			mark("perfect")
			counter_left = int(player.counter_window)
			feedback = "Perfect dodge"
			notice_left = 25
		return "dodge"
	if grace > 0 or action == "counter":
		return "guard"
	if powers:
		if powers.block(self):
			return "shield"
		damage = powers.incoming(damage,hazard)
	if data.has("debt"):
		damage = ceili(damage*data.debt.taken)
	if kit.armor:
		damage = ceili(damage*kit.style.fraction)
	if boons:
		damage = maxi(1,roundi(damage*boons.incoming_multiplier()))
	if ecology:
		ecology.wound = int(ecology.rules.scent.trail)
	if terrain:
		terrain.hurt = true
	mark("wound",{"point":pos,"direction":direction,"weight":0.55})
	commands.clear()
	taken += mini(hp,damage)
	hp = maxi(1 if training else 0, hp - damage)
	emit_dmg(pos,damage,"player_hit","")
	grace = int(player.grace_ticks)
	chain = 0
	combo = 0
	begin("hurt", int(player.hurt_ticks), aim)
	impact(direction, 0.7, "-%d HP" % damage)
	return "hit"
