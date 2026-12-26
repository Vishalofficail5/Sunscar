extends "res://tests/apex_test.gd"
const Route = preload("res://simulation/route.gd")
const Memory = preload("res://simulation/boss_memory.gd")
var world: Dictionary
var gear: Dictionary
var journey: Route
var last: Hunt
var playable := false

func read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func trail(vows: Array) -> Route:
	var r := Route.new(world,8721)
	for id in vows:
		r.build.toggle(r,id)
	r.choices.assign([0,1,0,1,0,1])
	return r

func fresh() -> Hunt:
	var d := journey.enter(data,read("sun_eater"),0) if journey else data
	if playable:
		last = Hunt.new(d,int(d.arena.seed) if journey else 8721,gear.weapons[0],gear.styles[0])
	else:
		last = Hunt.new(d,8721)
	if journey:
		last.hp = journey.hp
	return last

func cast(phase := 0,binary := false) -> Hunt:
	var h := fresh()
	var e := h.enemy
	e.pos = h.center
	e.apex.rehearse(e,phase,h)
	if binary:
		e.apex.cfg = e.apex.cfg.duplicate(true)
		e.apex.cfg.phases[phase].reverse = true
	e.left = 0
	h.step({})
	return h

func pulse(h: Hunt,align: bool) -> void:
	var o := h.enemy.apex.orbit
	for i in h.enemy.left:
		h.pos = o.center+Vector2.RIGHT*(o.radius if align else 55.0)
		h.step({})

func bands() -> void:
	for phase in 3:
		var h := cast(phase)
		var e := h.enemy
		var o := e.apex.orbit
		var attack: Dictionary = e.cfg.attack
		check(o.active and o.radius==attack.start,"start radius "+str(phase))
		var hp := e.hp
		pulse(h,true)
		check(o.radius==attack.finish and not o.active,"finish radius")
		check(e.mode=="stunned" and o.reward and e.hp<hp and h.hp==100,"alignment reward")
		check(o.inside(o.center+Vector2.RIGHT*(o.radius-o.half)) and o.inside(o.center+Vector2.RIGHT*(o.radius+o.half)),"edges safe")
		h = cast(phase)
		pulse(h,false)
		check(h.hp==100-attack.damage and h.enemy.mode=="recover","unsafe once")
	var t := cast(2,true)
	pulse(t,true)
	var orbit := t.enemy.apex.orbit
	check(orbit.active and orbit.second and t.enemy.left==orbit.cfg.delay and orbit.radius==292,"reverse on second beat")
	pulse(t,true)
	check(orbit.radius==139 and t.enemy.mode=="stunned" and t.hp==100,"both beats reward")
	t = cast(2,true)
	pulse(t,false)
	pulse(t,true)
	check(t.hp<100 and t.enemy.mode=="recover","cannot skip the first beat")
	t = cast()
	t.enemy.apex.parts.plate = 0
	t.step({})
	check(t.markers.has("interrupted") and not t.enemy.apex.orbit.active,"star break cancels")
	t = cast()
	t.enemy.hp = 1500
	t.step({})
	check(t.enemy.mode=="transition" and not t.enemy.apex.orbit.active,"phase change cancels")
	t = cast()
	t.enemy.left = 1
	t.pos = t.center+Vector2.LEFT*400
	t.step({"dodge":true,"move":Vector2.RIGHT})
	check(t.hp==100 and t.enemy.mode=="recover","dodge evades without reward")

func gates() -> void:
	for i in 5:
		journey = trail([[],["dusk"],["blood"],["chase","dusk"],["chase"]][i])
		journey.events.wounded = 0.12
		var h := fresh()
		if i!=1:
			h.enemy.apex.fossils.append("Sun horn")
		h.hp = 51
		h.score = 65
		h.result = "Hunter fallen" if i==4 else "Hunt complete"
		journey.resolve(h)
		var hidden: bool = journey.current().get("true_final",false)
		check(hidden==(i in [2,3]) and journey.ended!=hidden,"gate "+str(i))
		if hidden:
			check(journey.hp==(51 if i==2 else 100) and journey.lane==-1,"health and lane")
			check(not journey.events.available(journey) and not journey.secrets,"no extra events")
			var fight := fresh()
			check(fight.enemy.cfg.id=="void_regent" and fight.enemy.hp==2550,"no inherited wound")
			if i==3:
				check(fight.enemy.cfg.phases.back().name=="Binary stars","vow variant")
			fight.result = "Retreated"
			journey.resolve(fight)
			check(journey.ended and not journey.won,"retreat ends the run")
		else:
			check(journey.won==(i!=4),"normal ending or loss")
	journey = null
	check(not world.biomes.back().has("true_final"),"new map intact")
	var memory := Memory.new()
	for metric in ["parries","dodge_wins"]:
		memory.profiles.void_regent = {metric:6}
		check(memory.adapt(data.enemy).phases[0].sequence.front()==("delayed" if metric=="parries" else "wide"),"memory "+metric)
		memory.profiles.void_regent.deaths = 3
		check(memory.adapt(data.enemy)==data.enemy,"loss relief")

func finale() -> void:
	journey = trail(["dusk"])
	var first := scripted()
	check(first.back()[0]=="Hunt complete" and last.enemy.apex.fossils.size()>0,"Sun Eater win with fossil")
	journey.resolve(last)
	check(not journey.ended and journey.current().get("true_final",false),"secret revealed")
	if journey.ended:
		return
	var score := journey.score
	var win := scripted()
	check(win.back()[0]=="Hunt complete" and win.back()[1]==3 and last.enemy.cfg.id=="void_regent","full hidden win")
	journey.resolve(last)
	check(journey.won and journey.ended and journey.score==score+last.score,"true ending credits both hunts once")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("void_regent")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.hidden = data.enemy
	gear = read("loadout")
	data.world = world
	data.region = world.biomes.back().duplicate(true)
	data.region.merge(data.enemy.sanctum,true)
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = data.region.tar
	parts()
	bands()
	data.ecology = read("ecology")
	playable = true
	gates()
	var first := scripted()
	check(first.back()[0]=="Hunt complete" and first.back()[1]==3,"quick full win")
	check(first==scripted(),"seed repeats")
	finale()
	print(checks," Regent checks, ",failed," failed")
	if not failed:
		print("M11J_BOSS_OK")
	quit(1 if failed else 0)
