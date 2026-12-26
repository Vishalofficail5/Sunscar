extends "res://tests/apex_test.gd"
const Route = preload("res://simulation/route.gd")
const Memory = preload("res://simulation/boss_memory.gd")
var world: Dictionary
var gear: Dictionary
var journey: Route
var last: Hunt
var route_fight := false
var playable := false

func read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func trail(tier := 0) -> Route:
	var r := Route.new(world,8721)
	for i in tier:
		r.build.toggle(r,world.builds.vows[i].id)
	r.choices.assign([0,1,0,1,0])
	return r

func enter(r: Route) -> Hunt:
	var d := r.enter(data,read("sun_eater"),2)
	return Hunt.new(d,int(d.arena.seed),gear.weapons[0],gear.styles[0])

func fresh() -> Hunt:
	if route_fight:
		journey = trail()
		last = enter(journey)
	elif playable:
		last = Hunt.new(data,8721,gear.weapons[0],gear.styles[0])
	else:
		last = Hunt.new(data,8721)
		last.terrain.traps.clear()
	return last

func cast() -> Hunt:
	var h := fresh()
	h.pos = h.center
	h.enemy.left = 0
	h.step({})
	return h

func bolts() -> void:
	var h := cast()
	var e := h.enemy
	var rod := e.apex.rod
	var locked := rod.point
	check(rod.active and e.left==83 and e.target==locked,"blue rune and timer locked")
	for i in 82:
		h.step({"move":h.pos.direction_to(locked) if not rod.inside(h.pos) else Vector2.ZERO})
	check(rod.point==locked and rod.inside(h.pos) and h.hp==100 and e.hp==2470,"walk to fixed rune")
	h.step({})
	check(e.hp==2376 and e.mode=="stunned" and e.left==84 and h.hp==100,"return damage and stun")
	check(h.markers.has("grounded") and rod.destination==e.pos and rod.flash==15,"arc ends on Titan")
	for i in 84:
		h.step({})
	check(e.mode=="approach" and rod.flash==0 and rod.reward==0,"stun and arc expire")
	h = cast()
	e = h.enemy
	e.left = 1
	h.step({"spin":true})
	check(e.mode=="recover" and h.hp==77 and e.hp==2470,"outside takes one unguardable bolt")
	h = cast()
	h.enemy.left = 1
	h.step({"dodge":true,"move":Vector2.LEFT})
	check(h.hp==100 and h.markers.has("evade") and h.enemy.hp==2470,"dodge avoids damage only")
	h = cast()
	e = h.enemy
	e.apex.hit(h,Vector2.UP,h.spear.heavy.name)
	h.step({})
	check(e.mode=="stunned" and not e.apex.rod.active and h.markers.has("interrupted"),"coil break interrupts bolt")
	for id in ["strike","surge","tempest"]:
		check(e.apex.resolve(id)=="spark","coil disables "+id)
	h = cast()
	e = h.enemy
	e.hp = 1690
	h.step({})
	check(e.mode=="transition" and not e.apex.rod.active,"transition cancels rune")
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(e.apex.radius,0.85),"outer storm closes")
	h.pos = h.center+h.bounds*Vector2(0.95,0)
	e.left = 200
	for i in int(e.cfg.arena.warning)-1:
		h.step({})
	check(h.hp==100,"storm grace")
	h.step({})
	check(h.markers.has("burn") and h.hp==89,"wall damage")
	for i in 3:
		h = fresh()
		e = h.enemy
		e.apex.rehearse(e,i,h)
		rod = e.apex.rod
		e.apex.pattern(e)
		var reachable := true
		for j in 32:
			h.pos = h.center+Vector2.from_angle(TAU*j/32)*h.bounds*minf(1,e.apex.radius)
			e.pos = h.pos.move_toward(h.center,185)
			rod.lock(h,e,false)
			var norm := ((rod.point-h.center)/h.bounds).length()
			reachable = reachable and norm<=e.apex.radius and norm<=1 and rod.point.distance_to(h.pos)<=186
		check(reachable,"rune inside safe bounds phase "+str(i+1))
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","idle defeat")
	var mem := Memory.new()
	mem.remember(h)
	check(mem.profiles.skybreaker_titan.deaths==1,"defeat recorded")
	mem.profiles.skybreaker_titan.parries = 6
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="delayed","parry response")
	mem.profiles.skybreaker_titan = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide","dodge response")
	mem.profiles.skybreaker_titan.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeated losses restore opener")

func branches() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==3 and r.current().paths[2][0]=="Cloud Altar","optional route")
		var h := enter(r)
		var e := h.enemy
		var b := e.apex
		check(b.current==("lance" if tier else "strike"),"first move tier "+str(tier))
		check(h.terrain.traps.size()==(2 if tier>=2 else 1),"storm hazards")
		e.hp = 690
		for i in 146:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.65 if tier>=2 else 0.70),"last ring tier "+str(tier))
		e.mode = "approach"
		e.left = 0
		h.pos = h.center
		b.cursor = b.cfg.phases[2].sequence.find("tempest")
		h.step({})
		var rod := b.rod
		check(rod.active and rod.relay==(tier>=2),"chain lightning variant")
		if tier<2:
			continue
		h.terrain.traps.clear()
		h.terrain.strikes.clear()
		var first := rod.point
		var hp := e.hp
		if tier==2:
			h.pos = first
		e.left = 1
		h.step({})
		check(rod.second and e.left==55 and rod.point.distance_to(first)>100,"second rune moves")
		var target := rod.point
		for i in 55:
			h.step({"move":h.pos.direction_to(target) if not rod.inside(h.pos) else Vector2.ZERO})
		if tier==2:
			check(e.mode=="stunned" and e.hp==hp-188 and rod.returned==2,"two returns stun")
		else:
			check(e.mode=="recover" and e.hp==hp-94 and rod.returned==1,"partial chain gives no stun")

func scripted() -> Array:
	var h := fresh()
	var e := h.enemy
	var b := e.apex
	var trace := []
	var seen := {}
	var releases := {}
	for i in 12000:
		var dir := h.pos.direction_to(e.pos)
		var dist := h.pos.distance_to(e.pos)
		var rod_on: bool = b.rod != null and b.rod.active
		var move := dir if dist > 148 else Vector2.ZERO
		if ((h.pos-h.center)/h.bounds).length() > b.radius-0.08:
			move = h.pos.direction_to(h.center)
		if rod_on:
			move = h.pos.direction_to(b.rod.point) if not b.rod.inside(h.pos) else Vector2.ZERO
		var guard := false
		var dodge := false
		var attack: Dictionary = e.cfg.attack
		if h.terrain:
			for st in h.terrain.strikes:
				if h.pos.distance_to(st.pos) <= float(st.radius) + 12.0:
					move = st.pos.direction_to(h.pos)
					if move.is_zero_approx():
						move = Vector2.UP
					if int(st.at) - h.ticks <= 6:
						dodge = true
					break
		if e.mode == "windup" and e.left <= 4:
			if rod_on:
				dodge = dodge or not b.rod.inside(h.pos)
			else:
				dodge = dodge or attack.kind == "flare"
				guard = not dodge and attack.kind != "pounce"
		if e.mode == "leap" and e.left <= 4:
			guard = true
		if e.mode == "rush" and dist < 140:
			guard = true
		var swing := (h.can_counter() or (dist <= 230 and h.action == "idle")) and e.mode != "transition" and not rod_on and not dodge
		h.advance({"aim":dir,"move":move,"attack":swing,"held":h.action == "spear" and h.age < 27 and not rod_on and not dodge,
			"spin":guard,"dodge":dodge,"execute":h.advanced.can_execute(h),"fury":true})
		seen[b.phase] = true
		if h.markers.has("release"):
			releases[b.phase] = true
		if i%10 == 0:
			trace.append([e.hp,h.hp,h.pos,e.pos,e.mode,b.phase,e.poise])
		if h.result:
			break
	print("Run ",h.result," hp ",h.hp," boss ",e.hp," phases ",seen.size()," ticks ",h.ticks," fossils ",b.fossils," attacks ",releases.keys())
	trace.append([h.result,seen.size(),h.ticks,b.fossils])
	return trace

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("skybreaker_titan")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"skybreaker_titan":data.enemy}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[5].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	bolts()
	branches()
	data.ecology = read("ecology")
	playable = true
	var first := scripted()
	check(first.back()[0]=="Hunt complete" and first.back()[1]==3,"scripted win")
	check(first==scripted(),"same seed repeats")
	route_fight = true
	var win := scripted()
	check(win.back()[0]=="Hunt complete" and win.back()[1]==3,"route win")
	journey.resolve(last)
	check(journey.current().art=="arena" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Titan checks, ",failed," failed")
	if not failed:
		print("M11E_BOSS_OK")
	quit(1 if failed else 0)
