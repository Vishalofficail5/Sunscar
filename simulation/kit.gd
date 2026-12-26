extends RefCounted
## All projectiles, timers and ground effects are in fixed ticks and ground coordinates.
var weapon: Dictionary
var ability: Dictionary
var style: Dictionary
var distance := 0.0
var broken := false
var bleed := 0
var armor := 0
var stones: Array[Dictionary] = []
var blades: Array[Dictionary] = []
var spirit := {}
var embers: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var slam := {}
var explosion := {}
var event := ""
var event_left := 0

func _init(definition: Dictionary, path: Dictionary) -> void:
	weapon = definition
	ability = weapon.get("ability",{"kind":"pin"})
	style = path

func show(text: String) -> void:
	event = text
	event_left = 42

func parry() -> void:
	if style.get("id") == "stonehide":
		armor = int(style.duration)
		show("Stonehide")

func begin(h, kind: String) -> void:
	if kind == "dodge":
		if ability.kind == "bleed" and h.spin_cd > 0:
			h.spin_cd = 0
			show("Spin ready")
		if style.get("id") == "riptide":
			spirit = {"pos":h.pos,"dir":h.aim,"age":-1}

func swing(h, move: Dictionary) -> bool:
	if weapon.is_empty():
		return false
	h.cues.append(weapon.cue)
	var heavy: bool = move == h.spear.heavy
	if heavy and style.id == "sunfang":
		blades.append({"pos":h.pos,"dir":h.locked,"age":0,"back":false,"hit":[]})
	if move == h.spear.counter or move == h.spear.spin or move in h.data.advanced.unarmed:
		return false
	if ability.kind == "slam" and heavy:
		var point: Vector2 = h.constrain(h.pos+h.locked*float(ability.reach))
		slam = {"pos":point,"radius":ability.radius,"left":17}
		h.mark("slam_wave",point)
		if h.terrain:
			h.terrain.trigger(h,point,ability.radius,true)
		var focus = h.enemy
		for actor in h.foes:
			if actor.hp <= 0 or point.distance_to(actor.pos) > ability.radius:
				continue
			h.enemy = actor
			if h.strike(int(move.damage),h.pos.direction_to(actor.pos),move.push,move.weight,move.name,int(ability.poise)):
				h.mark("contact",move)
				if actor.cfg.has("armor") and not actor.broken:
					actor.broken = true
					broken = true
					h.cues.append("shatter")
					show("Armor broken")
		h.enemy = focus
		return true
	if ability.kind == "lob":
		var dest: Vector2 = h.constrain(h.pos+h.locked*clampf(distance,0,move.reach))
		stones.append({"from":h.pos,"target":dest,"move":move,"age":0,"radius":ability.blast if heavy else ability.radius})
		return true
	return false

func cut(h) -> void:
	if ability.kind != "bleed" or h.enemy.mode == "transition":
		return
	var e = h.enemy
	if e.bleed == 0:
		e.bleed_next = int(ability.interval)
	e.bleed = mini(e.bleed+1,int(ability.cap))
	e.bleed_left = int(ability.duration)
	bleed = e.bleed
	show("Bleed  ×%d" % bleed)

# Secondary damage can't overwrite primary contact, stop time or a queued knockback.
func bonus(h, amount: int, label: String, e) -> void:
	if e.buried() or e.mode == "evade" or e.hp <= 0 or e.mode == "transition":
		return
	var lost := mini(amount * (2 if h.powers and h.powers.mask == "bone" else 1),e.hp)
	h.dealt += lost
	e.hp -= lost
	h.score += lost
	h.mark("secondary",e.pos)
	h.emit_dmg(e.pos,lost,"boon",label)
	e.flash = maxi(e.flash,3)
	show("%s  %d" % [label,lost])

func ignite(h, p: Vector2, radius: float, source: Dictionary) -> void:
	for center in h.advanced.pits:
		if center.distance_to(p) > h.advanced.cfg.pit.radius+radius:
			continue
		var duration := int(source.burn if source.has("burn") else source.duration)
		var found := false
		for fire in fires:
			if fire.pos == center:
				fire.left = duration
				found = true
		if not found:
			fires.append({"tar":true,"pos":center,"left":duration,"source":source})
			h.mark("ignite",center)

func update_stones(h) -> void:
	for i in range(stones.size()-1,-1,-1):
		var stone := stones[i]
		stone.age += 1
		if stone.age < ability.flight:
			continue
		stones.remove_at(i)
		explosion = {"pos":stone.target,"radius":stone.radius,"left":14}
		h.mark("firestone",stone.target)
		if h.terrain:
			h.terrain.trigger(h,stone.target,stone.radius,stone.move == h.spear.heavy)
		h.cues.append("crush")
		ignite(h,stone.target,stone.radius,ability)
		var focus = h.enemy
		for actor in h.foes:
			if actor.hp > 0 and actor.pos.distance_to(stone.target) <= stone.radius:
				h.enemy = actor
				var move: Dictionary = stone.move
				if h.strike(int(move.damage),stone.from.direction_to(actor.pos),move.push,move.weight,move.name,int(move.poise)):
					h.mark("contact",move)
		h.enemy = focus

func update_blades(h) -> void:
	for i in range(blades.size()-1,-1,-1):
		var blade := blades[i]
		blade.age += 1
		var old: Vector2 = blade.pos
		if blade.back:
			blade.pos = old.move_toward(h.pos,style.speed)
		else:
			blade.pos = old+blade.dir*style.speed
		for actor in h.foes:
			var close := Geometry2D.get_closest_point_to_segment(actor.pos,old,blade.pos)
			if actor not in blade.hit and close.distance_to(actor.pos) <= style.radius:
				bonus(h,int(style.damage),"Sunfang",actor)
				blade.hit.append(actor)
		if not blade.back and blade.age*style.speed >= style.range:
			blade.back = true
			blade.hit.clear()
		elif blade.back and (blade.pos == h.pos or blade.age > 120):
			blades.remove_at(i)

func update_fire(h) -> void:
	if style.id == "emberbrand" and h.action == "spin" and h.age%2 == 0:
		var ray: Vector2 = h.locked.rotated(TAU*(h.age-h.spear.spin.windup)/h.duration)
		var p: Vector2 = h.constrain(h.pos+ray*float(h.spear.spin.reach)*0.77)
		embers.append({"pos":p,"left":int(style.duration),"source":style})
		ignite(h,p,style.radius,style)
	for actor in h.foes:
		actor.burn_cd = maxi(0,actor.burn_cd-1)
	for pool in [fires,embers]:
		for i in range(pool.size()-1,-1,-1):
			var flame: Dictionary = pool[i]
			flame.left -= 1
			var radius: float = h.advanced.cfg.pit.radius if flame.has("tar") else flame.source.get("radius",h.advanced.cfg.pit.radius)
			for actor in h.foes:
				if not actor.burn_cd and actor.pos.distance_to(flame.pos) <= radius:
					bonus(h,int(flame.source.damage),"Burn",actor)
					actor.burn_cd = int(flame.source.interval)
			if flame.left <= 0:
				pool.remove_at(i)

func tick(h, input: Dictionary) -> void:
	if weapon.is_empty():
		return
	distance = input.get("distance",h.pos.distance_to(h.enemy.pos))
	event_left = maxi(0,event_left-1)
	armor = maxi(0,armor-1)
	for fx in [slam,explosion]:
		if fx:
			fx.left -= 1
			if fx.left == 0:
				fx.clear()
	for actor in h.foes:
		if actor.bleed_left > 0:
			actor.bleed_left -= 1
			actor.bleed_next -= 1
			if actor.bleed_next <= 0:
				bonus(h,int(ability.damage)*actor.bleed,"Bleed",actor)
				actor.bleed_next = int(ability.interval)
			if not actor.bleed_left:
				actor.bleed = 0
	bleed = h.enemy.bleed
	if spirit:
		spirit.age += 1
		if spirit.age == style.delay:
			var end: Vector2 = spirit.pos+spirit.dir*style.reach
			for actor in h.foes:
				if Geometry2D.get_closest_point_to_segment(actor.pos,spirit.pos,end).distance_to(actor.pos) <= style.radius:
					bonus(h,int(style.damage),"Riptide",actor)
		if spirit.age >= style.duration:
			spirit.clear()
	update_stones(h)
	update_blades(h)
	update_fire(h)
