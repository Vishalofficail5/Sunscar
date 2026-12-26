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
	r.choices.assign([0,1,0])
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

func brands() -> void:
	var h := cast()
	var e := h.enemy
	var f := e.apex.fuse
	check(f.marks==[h.pos] and not f.locked,"initial target")
	for i in 84:
		h.step({"move":Vector2.RIGHT})
	check(f.locked and f.covers(e.pos) and h.markers.has("brand_lock"),"bait follows until lock")
	var p := f.marks[0]
	for i in 41:
		h.step({"move":Vector2.LEFT,"dodge":i==0})
	check(f.marks[0]==p and h.hp==100 and e.hp==1608,"dash out after lock")
	check(e.mode=="stunned" and e.left==82 and h.markers.has("backfire"),"stunned by own blast")
	for i in 82:
		h.step({})
	check(e.mode=="approach" and not f.reward and not f.marks,"expiry")
	h = cast()
	for i in 124:
		h.step({})
	check(h.hp==100,"windup safe")
	h.step({"spin":true})
	check(h.hp==82 and h.enemy.mode=="recover","spin cannot guard fire")
	h = cast()
	h.enemy.left = 1
	h.step({"dodge":true})
	check(h.hp==100 and h.enemy.apex.dodges==1,"last tick dodge")
	h = cast()
	e = h.enemy
	e.apex.hit(h,Vector2.UP,h.spear.heavy.name)
	h.step({})
	check(e.mode=="stunned" and not e.apex.fuse.marks,"core interrupts charge")
	for id in ["brand","melt","forge"]:
		check(e.apex.resolve(id)=="spark","break disables "+id)
	h = cast()
	e = h.enemy
	e.hp = 900
	h.step({})
	check(e.mode=="transition" and not e.apex.fuse.marks,"transition cancels pending strike")
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(e.apex.radius,0.85),"lava closes")
	h.pos = h.center+h.bounds*Vector2(0.95,0)
	e.left = 200
	for i in int(e.cfg.arena.warning)-1:
		h.step({})
	check(h.hp==100,"rim grace")
	h.step({})
	check(h.markers.has("burn") and h.hp==91,"lava damage")
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","idle defeat")
	var mem := Memory.new()
	mem.remember(h)
	check(mem.profiles.kilnfang.deaths==1,"defeat recorded")
	mem.profiles.kilnfang.parries = 6
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="delayed","parry response")
	mem.profiles.kilnfang = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide","dodge response")
	mem.profiles.kilnfang.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeated losses restore opener")

func branches() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==4 and r.current().paths[3][0]=="Glass Kiln" and r.current().paths[2][1]=="cinderwing","optional route")
		check(r.stages.back().paths==[["The Sun Eater"]],"final Oasis unchanged")
		var h := enter(r)
		var e := h.enemy
		var b := e.apex
		check(b.current==("lance" if tier else "brand"),"first move tier "+str(tier))
		check(h.terrain.traps.size()==(4 if tier>=2 else 3),"Vow hazards")
		e.hp = 345
		for i in 120:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.68 if tier>=2 else 0.74),"last ring tier "+str(tier))
		e.mode = "approach"
		e.left = 0
		h.pos = h.center
		b.cursor = b.cfg.phases[2].sequence.find("forge")
		h.step({})
		var f := b.fuse
		check(f.marks.size()==(2 if tier>=2 else 1),"double forge tier")
		h.terrain.traps.clear()
		h.terrain.strikes.clear()
		if tier>=2:
			var origin := h.pos
			for i in 15:
				h.step({"move":Vector2.DOWN})
			check(f.marks[1]==origin and f.marks[0]!=origin,"first mark anchored")
			h.pos = origin
			h.velocity = Vector2.ZERO
			e.left = 1
			var hp := h.hp
			h.step({})
			check(hp-h.hp==24,"overlap only hits once")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("kilnfang")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"kilnfang":data.enemy,"cinderwing":read("cinderwing")}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[3].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	brands()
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
	check(journey.current().art=="canopy" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Kiln checks, ",failed," failed")
	if not failed:
		print("M11I_BOSS_OK")
	quit(1 if failed else 0)
