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
	r.choices.assign([0,1])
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

func follow(h: Hunt) -> void:
	var t := h.enemy.apex.tide
	var goal := t.guide
	for i in int(h.enemy.left):
		var move := h.pos.direction_to(goal) if h.pos.distance_to(goal)>10 else Vector2.ZERO
		h.step({"move":move})

func tides() -> void:
	var h := cast()
	var e := h.enemy
	var t := e.apex.tide
	var guide := t.guide
	check(e.left==94 and t.active and t.charged_water,"wet start locks water")
	check(not h.terrain.wet(guide) and not t.safe(h),"dry marker")
	follow(h)
	check(guide==t.guide and h.hp==100 and e.hp==1448,"walk ashore and shock wet boss")
	check(e.mode=="stunned" and e.left==80 and h.markers.has("backlash"),"stun on backlash")
	for i in 80:
		h.step({})
	check(e.mode=="approach" and not t.reward and not t.flash,"stun expires")
	h = cast()
	t = h.enemy.apex.tide
	guide = t.guide
	h.terrain.warn(h,"lightning",guide)
	t.tick(h,h.enemy)
	check(t.guide.distance_to(guide)>=h.terrain.strikes[0].radius+44 and not h.terrain.wet(t.guide),"direct away from new lightning")
	h = cast()
	e = h.enemy
	for i in 93:
		h.step({})
	check(h.hp==100 and e.left==1,"no early hit")
	h.step({"spin":true})
	check(e.mode=="recover" and h.hp==83 and e.hp==1520,"spin does not stop salt shock")
	h = cast()
	h.enemy.left = 1
	h.step({"dodge":true,"move":Vector2.RIGHT})
	check(h.hp==100 and h.enemy.apex.dodges==1 and h.enemy.mode=="recover","dodge without backlash")
	h = fresh()
	e = h.enemy
	h.pos = h.center+Vector2(0,250)
	e.left = 0
	h.step({})
	t = e.apex.tide
	check(not t.charged_water and h.terrain.wet(t.guide),"dry start marks water safe")
	follow(h)
	check(h.hp==100 and e.hp==1520 and e.mode=="recover","shared shelter avoids both hits")
	h = cast()
	e = h.enemy
	e.apex.hit(h,Vector2.UP,h.spear.heavy.name)
	h.step({})
	check(e.mode=="stunned" and not e.apex.tide.active and h.markers.has("interrupted"),"shell interrupts charge")
	for id in ["current","flood","storm"]:
		check(e.apex.resolve(id)=="spark","break disables "+id)
	h = cast()
	e = h.enemy
	e.hp = 900
	h.step({})
	check(e.mode=="transition" and not e.apex.tide.active,"transition cancels pending strike")
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(e.apex.radius,0.90),"tide closes")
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
	check(mem.profiles.brineback.deaths==1,"defeat recorded")
	mem.profiles.brineback.parries = 6
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="delayed","parry response")
	mem.profiles.brineback = {"dodge_wins":2}
	check(mem.adapt(data.enemy).phases[0].sequence.front()=="wide","dodge response")
	mem.profiles.brineback.deaths = 3
	check(mem.adapt(data.enemy)==data.enemy,"repeated losses restore opener")

func branches() -> void:
	for tier in 4:
		var r := trail(tier)
		check(r.current().paths.size()==4 and r.current().paths[3][0]=="Salt Marsh" and r.current().paths[2][1]=="leviathan","optional route")
		check(r.stages.back().paths==[["The Sun Eater"]],"final Oasis unchanged")
		var h := enter(r)
		var e := h.enemy
		var b := e.apex
		check(b.current==("lance" if tier else "current"),"first move tier "+str(tier))
		check(h.terrain.traps.size()==(1 if tier>=2 else 0),"Vow hazards")
		e.hp = 345
		for i in 120:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.74 if tier>=2 else 0.80),"last ring tier "+str(tier))
		e.mode = "approach"
		e.left = 0
		h.pos = h.center
		b.cursor = b.cfg.phases[2].sequence.find("storm")
		h.step({})
		var t := b.tide
		check(t.active and t.reverse==(tier>=2) and h.terrain.water_radius==192,"reverse at high tier")
		if tier!=2:
			h.terrain.traps.clear()
			h.terrain.strikes.clear()
		follow(h)
		if tier<2:
			check(e.mode=="stunned" and t.crossed==1,"single tide")
			continue
		check(t.crossed==1 and t.second and e.left==75 and not t.charged_water,"reverse after wet strike")
		if tier==2:
			follow(h)
			check(t.crossed==2 and e.mode=="stunned","both crossings earn stun")
		else:
			var hp := h.hp
			for i in 75:
				h.step({})
			check(h.hp<hp and e.mode=="recover","partial reversal gives no stun")

func guides() -> void:
	for phase in 3:
		var h := fresh()
		var e := h.enemy
		e.apex.rehearse(e,phase,h)
		var t := e.apex.tide
		var valid := true
		for i in 24:
			for j in 5:
				h.pos = h.center+Vector2.from_angle(i*TAU/24)*h.bounds*minf(1,e.apex.radius)*j/4.0
				t.lock(h,e,false)
				valid = valid and h.terrain.wet(t.guide)!=t.charged_water
				valid = valid and ((t.guide-h.center)/h.bounds).length()<e.apex.radius
		check(valid,"reachable surface inside ring "+str(phase))

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("brineback")
	world = read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"brineback":data.enemy,"leviathan":read("leviathan")}
	gear = read("loadout")
	data.world = world
	data.region = world.biomes[2].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	tides()
	guides()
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
	check(journey.current().art=="cinder" and journey.events.amber==2+last.enemy.apex.fossils.size(),"progress and fossil bonus")
	print(checks," Brine checks, ",failed," failed")
	if not failed:
		print("M11H_BOSS_OK")
	quit(1 if failed else 0)
