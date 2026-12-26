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

func launch() -> Hunt:
	var h := fresh()
	var e := h.enemy
	e.left = 0
	h.step({})
	check(e.mode=="windup" and e.apex.current=="dive","dive lock")
	check(e.apex.wake.preview[0][0]==e.pos and e.apex.wake.preview[0][1]==h.pos,"locked from roost to hunter")
	for i in e.left:
		h.step({})
	check(e.mode=="leap" and is_zero_approx(e.lift()) and h.markers.has("release"),"takes flight on cue")
	return h

func landing() -> void:
	var h := launch()
	var e := h.enemy
	var wake := e.apex.wake
	for i in 21:
		h.step({})
	check(is_equal_approx(e.lift(),110.0) and not h.strike(100,Vector2.RIGHT,0,0,"Test"),"high flight clears ground strikes")
	for i in e.left-4:
		h.step({})
	h.step({"spin":true})
	for i in 3:
		h.step({})
	check(h.hp==100 and h.markers.has("quenched") and h.counter_left>0,"landing parry opens counter")
	check(not wake.preview and not wake.fires and wake.quenched>0,"parry prevents wake")
	h = launch()
	e = h.enemy
	for i in e.left:
		h.step({})
	check(h.hp==77 and e.apex.wake.fires.size()==1,"unopposed dive hits once and ignites")
	h = launch()
	e = h.enemy
	wake = e.apex.wake
	var lock := e.target
	for i in e.left:
		h.step({"move":Vector2.UP})
	check(h.hp==100 and lock==e.pos and h.markers.has("kindle"),"sidestep avoids locked landing")
	check(not wake.preview and wake.fires.size()==1,"unparried dive leaves a line")
	h.velocity = Vector2.ZERO
	h.pos = h.center
	e.left = 500
	for i in int(wake.cfg.delay)-1:
		h.step({})
	check(h.hp==100,"no early fire damage")
	h.step({})
	check(h.hp==87 and h.markers.has("burn"),"first damaging tick")
	for i in int(wake.cfg.interval)-1:
		h.step({})
	check(h.hp==87,"hit interval")
	h.step({})
	check(h.hp==74,"standing on line burns again")
	h.pos = h.center+Vector2.DOWN*87
	for i in int(wake.cfg.duration):
		h.step({})
	check(h.hp==74 and not wake.fires,"outside the line and timed expiry")
	h = launch()
	e = h.enemy
	for i in e.left:
		h.step({"move":Vector2.UP})
	e.left = 500
	h.pos = h.center+Vector2.UP*70
	h.velocity = Vector2.ZERO
	for i in 24:
		h.step({})
	h.step({"move":Vector2.DOWN,"dodge":true})
	for i in 14:
		h.step({})
	check(h.hp==100 and h.pos.y>h.center.y+70,"dash crosses active fire")
	e.hp = 1390
	h.step({})
	check(e.mode=="transition" and not e.apex.wake.fires,"transition extinguishes lines")

func lava() -> void:
	var h := fresh()
	var e := h.enemy
	e.left = 800
	h.pos = h.center+Vector2.RIGHT*h.bounds.x*0.96
	for i in 37:
		h.step({})
	check(h.hp==100,"no double damage from normal lava")
	h.step({})
	check(h.hp==89,"boss lava after grace")
	h.pos = h.center
	e.hp = 1460
	h.step({})
	for i in 34:
		h.step({})
	check(e.apex.radius<0.91 and e.apex.radius>0.80,"rising lava interpolates")
	for i in 34:
		h.step({})
	check(is_equal_approx(e.apex.radius,0.8),"phase two perimeter")
	e.hp = 720
	for i in 69:
		h.step({})
	check(is_equal_approx(e.apex.radius,0.69),"phase three perimeter")
	check(world.lava.edge==0.91,"normal Cinder Steps unchanged")
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","unattended loss")

func variants() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==3 and r.current().paths[2][0]=="Ash Roost","optional route")
		var h := enter(r)
		var b := h.enemy.apex
		check(b.current==("lance" if tier else "dive"),"opener "+str(tier))
		check(h.terrain.traps.size()==(4 if tier>=2 else 3),"vents and tier hazard")
		h.enemy.hp = 655
		for i in 139:
			h.step({})
		check(b.phase==2 and b.cfg.phases[2].name==("Caldera" if tier>=2 else "Firestorm"),"phase three tier "+str(tier))
		h.enemy.mode = "approach"
		h.enemy.left = 0
		b.cursor = b.cfg.phases[2].sequence.find("pyre")
		h.step({})
		check(b.wake.preview.size()==(2 if tier>=2 else 1),"crossfire preview")
		if tier>=2:
			var segment := b.wake.preview[1]
			check(absf((segment[1]-segment[0]).normalized().dot(h.enemy.face))<0.01,"perpendicular second trail")
			h.terrain.traps.clear()
			h.terrain.strikes.clear()
			for i in int(h.enemy.cfg.attack.windup+h.enemy.cfg.attack.travel):
				h.step({})
			check(b.wake.fires.size()==2,"two real trails on impact")
		if tier==3:
			check(b.cfg.phases[2].sequence[1]=="crown","third tier volley")
	var mem := Memory.new()
	mem.profiles.cinderwing = {"parries":6}
	var copy := data.duplicate()
	copy.enemy = mem.adapt(data.enemy)
	var h := Hunt.new(copy,8721)
	h.enemy.left = 0
	h.step({})
	for i in 45:
		h.step({})
	check(h.enemy.apex.current=="delayed" and h.markers.has("feint") and h.hp==100,"readable feint")
	mem.profiles.cinderwing = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide" and data.enemy.attacks.wide.radius>data.enemy.attacks.sweep.radius,"dodge adaptation")
	mem.profiles.cinderwing.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeat losses cancel opener")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("cinderwing")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"cinderwing":data.enemy}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[3].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	landing()
	lava()
	variants()
	data.ecology = read("ecology")
	playable = true
	var first := scripted()
	check(first.back()[0]=="Hunt complete" and first.back()[1]==3,"scripted win")
	check(first==scripted(),"same seed repeats")
	route_fight = true
	var win := scripted()
	check(win.back()[0]=="Hunt complete" and win.back()[1]==3,"world victory")
	journey.resolve(last)
	check(journey.current().art=="canopy" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Cinderwing checks, ",failed," failed")
	if not failed:
		print("M11C_BOSS_OK")
	quit(1 if failed else 0)
