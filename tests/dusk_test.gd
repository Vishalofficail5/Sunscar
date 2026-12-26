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

func launch() -> Hunt:
	var h := cast()
	for i in int(h.enemy.left):
		h.step({})
	return h

func blades() -> void:
	var h := cast()
	var e := h.enemy
	var d := e.apex.disc
	var end := d.ends[0]
	check(e.mode=="windup" and e.left==51 and end.x<h.pos.x,"warning extends beyond hunter")
	for i in 120:
		h.step({"move":Vector2.DOWN if i<28 else Vector2.ZERO})
		if i==27:
			check(d.ends[0]==end and not d.blades,"warning stays fixed")
	check(e.mode=="recover" and h.hp==100 and d.ends.is_empty(),"sidestep both passes")
	h = launch()
	e = h.enemy
	d = e.apex.disc
	check(e.mode=="casting" and d.blades==[d.origin],"blade starts at source")
	check(not d.spin_window(h),"no early prompt")
	var cue := false
	var turn := 0
	for i in 70:
		h.step({})
		if not cue and d.spin_window(h):
			cue = true
			h.spin_cd = 10
			check(not d.spin_window(h),"no prompt on cooldown")
			h.spin_cd = 0
		if h.markers.has("turnaround"):
			turn += 1
			check(d.inbound and d.blades[0].is_equal_approx(d.ends[0]),"turn exactly at marker")
	check(cue,"spin cue before impact")
	check(turn==1 and h.hp<=86 and e.mode=="recover","one round trip")
	h = launch()
	for i in 27:
		h.step({"dodge":i==11,"move":Vector2.RIGHT if i==11 else Vector2.ZERO})
	check(h.hp==100 and h.enemy.apex.dodges==1,"dodge outbound")
	for i in 43:
		h.step({})
	check(h.hp==86,"return can hit after dodge")
	h = launch()
	h.enemy.poise = 1
	for i in 17:
		h.step({"spin":i==11})
	check(h.enemy.mode=="stagger" and h.enemy.hp==1072 and not h.enemy.apex.disc.ends,"reflection preserves poise break")
	for back in [false,true]:
		h = launch()
		e = h.enemy
		d = e.apex.disc
		if back:
			h.pos.y += 90
			for i in 33:
				h.step({})
			h.pos = h.center
		for i in 60:
			h.step({"spin":i==(7 if back else 11)})
			if d.reflected:
				break
		check(d.reflected and h.markers.has("reflect"),"spin returns pass "+str(back))
		for i in 20:
			h.step({})
		check(e.hp==1072 and e.mode=="stunned" and h.hp==100 and not d.ends,"reflected impact "+str(back))
	h = launch()
	e = h.enemy
	e.apex.hit(h,Vector2.UP,h.spear.heavy.name)
	h.step({})
	check(e.mode=="stunned" and not e.apex.disc.blades and h.markers.has("interrupted"),"charged side interrupts blade")
	for id in ["cast","slice","reap"]:
		check(e.apex.resolve(id)=="spark","break disables "+id)
	h = launch()
	e = h.enemy
	e.hp = 700
	h.step({})
	check(e.mode=="transition" and not e.apex.disc.ends,"transition cancels flight")
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(e.apex.radius,0.89),"sandstorm closes")
	h.pos = h.center+h.bounds*Vector2(0.95,0)
	e.left = 200
	for i in int(e.cfg.arena.warning)-1:
		h.step({})
	check(h.hp==100,"rim grace")
	h.step({})
	check(h.markers.has("burn") and h.hp==93,"sand damage")
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","idle defeat")
	var mem := Memory.new()
	mem.remember(h)
	check(mem.profiles.dusk_talon.deaths==1,"defeat recorded")
	mem.profiles.dusk_talon.parries = 6
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="delayed","parry response")
	mem.profiles.dusk_talon = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide","dodge response")
	mem.profiles.dusk_talon.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeated losses restore opener")

func branches() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==3 and r.current().paths[2][0]=="Talon Roost","optional route")
		check(r.stages.back().paths==[["The Sun Eater"]],"final Oasis unchanged")
		var h := enter(r)
		var e := h.enemy
		var b := e.apex
		check(b.current==("lance" if tier else "cast"),"first move tier "+str(tier))
		check(h.terrain.traps.size()==(1 if tier>=2 else 0),"Vow hazards")
		e.hp = 345
		for i in 110:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.71 if tier>=2 else 0.77),"last ring tier "+str(tier))
		e.mode = "approach"
		e.left = 0
		h.pos = h.center
		b.cursor = b.cfg.phases[2].sequence.find("reap")
		h.step({})
		var d := b.disc
		check(d.ends.size()==(2 if tier>=2 else 1),"variant paths")
		for p in d.ends:
			check(((p-h.center)/h.bounds).length()<=1.00001,"ends clipped to bounds")
		if tier>=2:
			h.terrain.traps.clear()
			h.terrain.strikes.clear()
			h.pos = d.origin.lerp(d.ends[1],0.76)
			var before := h.hp
			for i in int(e.left)+int(d.distance*60/e.cfg.attack.speed)+1:
				h.step({})
			check(h.hp<before and d.inbound,"fork hits off-axis")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("dusk_talon")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"dusk_talon":data.enemy}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[0].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = data.region.tar
	parts()
	blades()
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
	check(journey.current().art=="ribfall" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Dusk checks, ",failed," failed")
	if not failed:
		print("M11F_BOSS_OK")
	quit(1 if failed else 0)
