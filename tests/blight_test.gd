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
	r.choices.assign([0,1,0,1])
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

func traps() -> void:
	var h := cast()
	var e := h.enemy
	var s := e.apex.snare
	check(e.mode=="windup" and e.left==78 and s.pods==[h.center],"trap locks original position")
	for i in 15:
		h.step({"move":Vector2.RIGHT})
	check(s.pods==[h.center] and h.pos!=h.center,"no tracking after lock")
	for i in 30:
		h.step({"move":Vector2.RIGHT})
		if h.markers.has("snapped"):
			break
	check(s.pods.is_empty() and e.mode=="stunned" and e.left==92 and h.hp==100,"walk clear to stun")
	for i in 92:
		h.step({})
	check(s.snapped==0 and e.mode=="approach","stun ends on time")
	h = cast()
	e = h.enemy
	s = e.apex.snare
	for i in 77:
		h.step({})
	check(h.hp==100 and e.left==1,"no premature snare")
	h.step({"spin":true})
	check(h.hp==81 and s.slow_left==110 and not s.pods,"single unguardable hit")
	e.left = 200
	for i in 32:
		h.step({"move":Vector2.RIGHT})
	check(is_equal_approx(h.velocity.length(),h.player.speed*0.55),"slow affects walking")
	for i in 78:
		h.step({})
	check(s.slow_left==0 and h.hp==81,"slow expires without further damage")
	h = cast()
	h.enemy.left = 1
	h.step({"dodge":true,"move":Vector2.RIGHT})
	check(h.markers.has("evade") and h.enemy.apex.snare.slow_left==0,"dodge prevents slow")
	h = cast()
	e = h.enemy
	e.apex.hit(h,Vector2.UP,h.spear.heavy.name)
	h.step({})
	check(e.mode=="stunned" and not e.apex.snare.pods,"pod break cancels active trap")
	for id in ["vine","coil","bloom"]:
		check(e.apex.resolve(id)=="seed","pod break weakens "+id)
	h = cast()
	e = h.enemy
	e.hp = 1500
	h.step({})
	check(e.mode=="transition" and not e.apex.snare.pods,"transition clears cast")
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(e.apex.radius,0.86),"fog advances")
	h.pos = h.center+h.bounds*Vector2(0.95,0)
	e.left = 200
	for i in int(e.cfg.arena.warning)-1:
		h.step({})
	check(h.hp==100,"fog grace")
	h.step({})
	check(h.markers.has("burn") and h.hp<100,"fog damage")
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","can lose")
	var mem := Memory.new()
	mem.remember(h)
	check(mem.profiles.blight_stalker.deaths==1,"defeat recorded")
	mem.profiles.blight_stalker.parries = 6
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="delayed","parry response")
	mem.profiles.blight_stalker = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide","dodge response")
	mem.profiles.blight_stalker.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeated losses restore opener")

func branches() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==3 and r.current().paths[2][0]=="Hush Grove","optional route")
		var h := enter(r)
		var e := h.enemy
		var b := e.apex
		check(b.current==("lance" if tier else "vine"),"first move tier "+str(tier))
		check(h.terrain.traps.size()==(4 if tier>=2 else 3),"canopy hazards")
		e.hp = 690
		for i in 139:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.64 if tier>=2 else 0.71),"last ring tier "+str(tier))
		e.mode = "approach"
		e.left = 0
		h.pos = h.center
		b.cursor = b.cfg.phases[2].sequence.find("bloom")
		h.step({})
		var pods := b.snare.pods
		check(pods.size()==(2 if tier>=2 else 1),"twin variant")
		if pods.size()==2:
			h.pos = h.center+Vector2(210,0)
			h.step({})
			check(e.mode=="windup","second circle still holds")
			h.pos = h.center
			e.left = 1
			var before := h.hp
			h.step({})
			check(before-h.hp==int(e.cfg.attack.damage) and b.snare.slow_left>0,"overlap hits once")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("blight_stalker")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"blight_stalker":data.enemy}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[4].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	traps()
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
	check(journey.current().art=="stormpeak" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Blight checks, ",failed," failed")
	if not failed:
		print("M11D_BOSS_OK")
	quit(1 if failed else 0)
