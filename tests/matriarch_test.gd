extends "res://tests/apex_test.gd"
const Memory = preload("res://simulation/boss_memory.gd")
const Route = preload("res://simulation/route.gd")

func read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func warning(boss: Dictionary, move: String) -> Hunt:
	var config := data.duplicate()
	config.enemy = boss
	var h := Hunt.new(config,8721)
	var e := h.enemy
	e.apex.cursor = boss.phases[0].sequence.find(move)
	e.left = 0
	h.step({})
	check(e.mode=="windup" and e.apex.current==move,"lock "+move)
	return h

func defense() -> void:
	for button in ["spin","dodge","none"]:
		var h := warning(data.enemy,"quake")
		var e := h.enemy
		for i in int(e.cfg.attack.windup)-4:
			h.step({})
		check(h.hp==100 and e.left==4,"safe until quake impact")
		h.step({button:true,"move":Vector2.UP})
		for i in 3:
			h.step({})
		check(h.markers.has("release") and h.hp==(100 if button=="spin" else 72),"shock versus "+button)
		if button=="spin":
			check(e.apex.parries==1 and e.mode=="stunned" and h.counter_left>0,"quake opens counter")
		if button=="dodge":
			check(e.apex.dodges==0 and h.dodge_cd>0,"active dodge cannot phase through quake")
	var h := fresh()
	for i in 3000:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","loss without input")

func learning() -> void:
	var mem := Memory.new()
	var h := fresh()
	var b := h.enemy.apex
	b.phase_ticks.assign([113,121,130])
	b.parries = 6
	h.result = "Hunt complete"
	b.practice = true
	mem.remember(h)
	check(mem.profiles.is_empty(),"practice ignored")
	b.practice = false
	mem.remember(h)
	check(mem.profiles.matriarch.phase_ticks==[113,121,130],"phase durations saved in session")
	var sun := read("sun_eater")
	check(mem.adapt(sun)==sun,"profiles isolated")
	var adapted := mem.adapt(data.enemy)
	var attempt := warning(adapted,"delayed")
	var feints := 0
	for i in int(attempt.enemy.cfg.attack.windup):
		attempt.step({})
		if attempt.markers.has("feint") and attempt.hp==100:
			feints += 1
	check(feints==1 and attempt.hp==73,"one false beat before real impact")
	for i in 3:
		h.result = "Hunter fallen"
		mem.remember(h)
	check(mem.adapt(data.enemy)==data.enemy,"three losses cancel the extra attack")
	h = fresh()
	h.enemy.apex.dodges = 5
	h.result = "Hunt complete"
	mem = Memory.new()
	mem.remember(h)
	mem.remember(h)
	adapted = mem.adapt(data.enemy)
	check(adapted.phases[0].sequence.front()=="wide" and adapted.attacks.wide.radius>adapted.attacks.sweep.radius,"dodge wins add a wider sweep")
	check(data.enemy.phases[0].sequence.front()=="rush","adaptation leaves original data intact")
	mem.profiles.sun_eater = {"parries":9}
	check(mem.adapt(sun).phases[0].sequence.front()=="delayed","second profile uses its own opener")

func gate() -> void:
	var world := read("world")
	world.events = read("events")
	world.builds = read("builds")
	world.apexes = {"matriarch":data.enemy}
	for tier in 4:
		var r := Route.new(world,8721)
		for i in tier:
			r.build.toggle(r,world.builds.vows[i].id)
		r.choices.append(0)
		check(r.current().paths.size()==3 and r.current().paths[2][1]=="matriarch","two existing routes plus boss")
		var room := r.enter(data,read("sun_eater"),2)
		var h := Hunt.new(room,int(room.arena.seed))
		var b := h.enemy.apex
		check(b.cfg.id=="matriarch" and h.terrain.region.art=="ribfall","right encounter at tier "+str(tier))
		check(b.current==("lance" if tier else "rush"),"tier opener")
		h.enemy.hp = 580
		for i in 2*int(b.cfg.transition)+5:
			h.step({})
		check(b.phase==2 and is_equal_approx(b.radius,0.59 if tier>=2 else 0.67),"last arena at tier "+str(tier))
		if tier >= 2:
			check(b.cfg.phases[2].name=="Aftershock" and "thunder" in b.cfg.phases[2].sequence and h.terrain.traps.size()==1,"phase variant and extra hazard")
		if tier==3:
			check(b.cfg.phases[2].sequence[1]=="crown","third vow stacks with final variant")
		h.result = "Hunt complete"
		b.fossils.append("Jade rib")
		r.resolve(h)
		check(r.choices==[0,2] and r.events.amber==3 and r.build.queue.size()==2 and "scout" not in r.secrets,"gate progress, draft and bonus")
	check(data.enemy.phases.back().name=="Last stand","vow does not leak")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("matriarch")
	data.arena.seconds = data.enemy.seconds
	data.world = read("world")
	data.region = data.world.biomes[1].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.advanced.pit.locations = []
	parts()
	defense()
	learning()
	gate()
	var trace := scripted()
	check(trace.back()[0]=="Hunt complete" and trace.back()[1]==3,"beat all phases through fixed inputs")
	check(trace==scripted(),"repeated win has identical trace")
	print(checks," matriarch checks, ",failed," failed")
	if not failed:
		print("M11A_BOSS_OK")
	quit(1 if failed else 0)
