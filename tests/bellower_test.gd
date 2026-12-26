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
	r.choices.append(0)
	return r

func enter(r: Route) -> Hunt:
	var d := r.enter(data,read("sun_eater"),3)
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

func follow_gap(h: Hunt) -> void:
	var w := h.enemy.apex.wave
	var goal := w.origin+w.axis*minf(280,w.origin.distance_to(h.pos))
	for i in 200:
		var move := h.pos.direction_to(goal) if h.pos.distance_to(goal)>11 else Vector2.ZERO
		h.step({"move":move})
		if h.markers.has("threaded") or not w.active:
			break

func waves() -> void:
	var h := cast()
	var e := h.enemy
	var w := e.apex.wave
	var axis := w.axis
	check(e.left==59 and w.active and not w.inside(h.pos),"initial warning demands movement")
	check(w.inside(e.pos+axis.rotated(w.half-0.001)*170),"inside edge")
	check(not w.inside(e.pos+axis.rotated(w.half+0.001)*170),"outside edge")
	follow_gap(h)
	check(axis==w.axis and h.hp==100 and e.mode=="stunned" and e.left==86,"walk into locked opening")
	for i in 86:
		h.step({})
	check(e.mode=="approach" and not w.reward,"stun expiry")
	h = cast()
	e = h.enemy
	for i in 59:
		h.step({})
	check(e.mode=="pulse" and h.markers.has("release") and h.hp==100,"wave launches without contact")
	for i in 20:
		h.step({})
	check(h.hp==100,"wave has not arrived")
	h.step({"spin":true})
	check(h.hp==84 and e.mode=="recover","spin cannot stop wave")
	for i in 30:
		h.step({})
	check(h.hp==84,"single hit per pulse")
	h = cast()
	for i in 76:
		h.step({})
	for i in 8:
		h.step({"dodge":i==0,"move":Vector2.RIGHT})
	check(h.hp==100 and h.enemy.apex.dodges==1 and h.enemy.mode=="recover","dodge without stun")
	h = cast()
	e = h.enemy
	e.apex.hit(h,Vector2.UP,h.spear.heavy.name)
	h.step({})
	check(e.mode=="stunned" and not e.apex.wave.active and h.markers.has("interrupted"),"drum break interrupts")
	for id in ["roar","peal","crack"]:
		check(e.apex.resolve(id)=="spark","break disables "+id)
	h = cast()
	for i in 65:
		h.step({})
	e = h.enemy
	e.hp = 800
	h.step({})
	check(e.mode=="transition" and not e.apex.wave.active,"transition cancels wave")
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(e.apex.radius,0.87),"rockfall closes")
	h.pos = h.center+h.bounds*Vector2(0.95,0)
	e.left = 200
	for i in int(e.cfg.arena.warning)-1:
		h.step({})
	check(h.hp==100,"rim grace")
	h.step({})
	check(h.markers.has("burn") and h.hp==92,"rockfall damage")
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","idle defeat")
	var mem := Memory.new()
	mem.remember(h)
	check(mem.profiles.bone_bellower.deaths==1,"defeat recorded")
	mem.profiles.bone_bellower.parries = 6
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="delayed","parry response")
	mem.profiles.bone_bellower = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide","dodge response")
	mem.profiles.bone_bellower.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeated losses restore opener")

func branches() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==4 and r.current().paths[3][0]=="Echo Vault" and r.current().paths[2][1]=="matriarch","optional route")
		check(r.stages.back().paths==[["The Sun Eater"]],"final Oasis unchanged")
		var h := enter(r)
		var e := h.enemy
		var b := e.apex
		check(b.current==("lance" if tier else "roar"),"first move tier "+str(tier))
		check(h.terrain.traps.size()==(1 if tier>=2 else 0),"Vow hazards")
		e.hp = 345
		for i in 116:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.70 if tier>=2 else 0.75),"last ring tier "+str(tier))
		e.mode = "approach"
		e.left = 0
		h.pos = h.center
		b.cursor = b.cfg.phases[2].sequence.find("crack")
		h.step({})
		var w := b.wave
		check(w.active and w.echo==(tier>=2),"echo tier")
		h.terrain.traps.clear()
		h.terrain.strikes.clear()
		if tier<2:
			follow_gap(h)
			check(e.mode=="stunned","single opening")
			continue
		var first := w.axis
		follow_gap(h)
		check(w.passed==1 and w.second and e.left==53 and e.mode=="windup","second warning")
		check(w.axis!=first and not w.inside(h.pos),"new aim for echo")
		if tier==2:
			follow_gap(h)
			check(w.passed==2 and e.mode=="stunned","thread both to stun")
		else:
			var hp := h.hp
			for i in 100:
				h.step({})
				if not w.active:
					break
			check(h.hp<hp and e.mode=="recover","partial echo gives no stun")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("bone_bellower")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"bone_bellower":data.enemy,"matriarch":read("matriarch")}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[1].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	waves()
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
	check(journey.current().art=="tangle" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Bellower checks, ",failed," failed")
	if not failed:
		print("M11G_BOSS_OK")
	quit(1 if failed else 0)
