extends "res://tests/apex_test.gd"
const Route = preload("res://simulation/route.gd")
const Memory = preload("res://simulation/boss_memory.gd")
var world: Dictionary
var last: Hunt
var trail_fight := false
var journey: Route

func read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func fresh() -> Hunt:
	if trail_fight:
		journey = trail(["fire","sky"])
		var d := journey.enter(data,read("sun_eater"),2)
		var gear := read("loadout")
		last = Hunt.new(d,int(d.arena.seed),gear.weapons[0],gear.styles[0])
		return last
	last = Hunt.new(data,8721)
	return last

func trail(items: Array, tier := 0) -> Route:
	var r := Route.new(world,8721)
	for i in tier:
		r.build.toggle(r,world.builds.vows[i].id)
	r.choices.assign([0,1])
	r.relics.assign(items)
	return r

func dive(r: Route) -> Hunt:
	var d := r.enter(data,read("sun_eater"),2)
	return Hunt.new(d,int(d.arena.seed))

func phase_two(h: Hunt) -> void:
	h.enemy.hp = int(h.enemy.cfg.health*0.68)
	h.step({})

func whirlpool() -> void:
	var h := fresh()
	var e := h.enemy
	e.left = 0
	h.step({})
	var center := h.pos
	check(e.mode=="windup" and e.apex.spots==[center],"locks a single pool")
	h.pos += Vector2(90,0)
	for i in 24:
		h.step({})
	check(h.pos.x<center.x+60 and e.target==center,"current pulls toward the original lock")
	for i in e.left:
		h.step({})
	check(h.hp==77 and e.apex.spots.is_empty(),"one burst with no residual damage")
	h = fresh()
	e = h.enemy
	e.left = 0
	h.step({})
	for i in e.left:
		h.step({"dodge":i==20,"move":Vector2.UP if i>=20 else Vector2.ZERO})
	check(h.hp==100 and h.pos.distance_to(e.target)>e.cfg.attack.radius,"dash leaves the current")
	var point := h.terrain.water[0]+Vector2.LEFT*175
	check(not h.terrain.wet(point),"initial shoreline")
	phase_two(h)
	for i in 35:
		h.step({})
	check(h.terrain.water_radius>153 and h.terrain.water_radius<185,"flood during transition")
	for i in 36:
		h.step({})
	check(h.terrain.wet(point) and h.terrain.water_radius==185,"rapids spread in phase two")
	h.enemy.hp = 550
	for i in 72:
		h.step({})
	check(h.terrain.water_radius==213 and h.enemy.apex.radius<0.7,"last refuge")
	check(world.water.radius==153 and fresh().terrain.water_radius==153,"retry resets flood")
	h = fresh()
	for i in 4200:
		h.step({})
		if h.result:
			break
	check(h.result=="Hunter fallen","idle loss")

func theft() -> void:
	var r := trail(["fire","sky","scout"])
	r.events.upgrades = {"fire":3,"sky":3}
	var h := dive(r)
	var b := h.enemy.apex
	check(h.powers.ash and h.data.bonus_damage==6 and b.theft.id=="sky","select latest combat relic")
	phase_two(h)
	check(b.theft.stolen and h.markers.get("stolen")=="sky","only at phase change")
	check(h.data.bonus_damage==3 and not h.powers.ash and not h.powers.items.has("sky"),"upgrade and duo disabled")
	check(h.powers.items.has("fire") and r.relics==["fire","sky","scout"],"other effects and ownership preserved")
	h.enemy.hp = 0
	h.step({})
	check(b.theft.returned and h.markers.get("restored")=="sky" and h.powers.ash and h.data.bonus_damage==6,"victory restores duo and damage")
	r.resolve(h)
	check(r.choices==[0,1,2] and r.relics==["fire","sky","scout"] and r.current().art=="cinder","return exactly once and advance")
	h = fresh()
	check(h.enemy.apex.theft.loan and h.powers.items.has("slip"),"quick loan")
	h.dodge_cd = 29
	h.powers.hit(h,h.spear.heavy.name)
	check(h.dodge_cd==0,"spur resets dodge before theft")
	phase_two(h)
	h.dodge_cd = 29
	h.powers.hit(h,h.spear.heavy.name)
	check(h.dodge_cd==29,"stolen spur no longer resets dodge")
	r = trail(["fangs"])
	h = dive(r)
	h.enemy.barb = 61
	phase_two(h)
	h.step({})
	check(h.enemy.barb==0,"bleed stops when barb leaves")
	h.hp = 0
	h.step({})
	r.resolve(h)
	check(r.ended and not h.enemy.apex.theft.returned and r.relics==["fangs"],"loss gives no false recovery or deletion")
	r = trail(["fang"])
	r.events.upgrades.fang = 8
	h = dive(r)
	check(h.data.bonus_damage==20,"upgraded fang")
	phase_two(h)
	check(h.data.bonus_damage==0,"legendary fang suspended")
	r = trail(["storm"])
	h = dive(r)
	phase_two(h)
	check(not h.data.storm,"storm tooth suspended")
	h.enemy.hp = 0
	h.step({})
	check(h.data.storm,"storm tooth restored")
	r = trail(["scout"])
	h = dive(r)
	check(h.enemy.apex.theft.loan and r.relics==["scout"],"map-only inventory gets a temporary spur")

func rematch() -> void:
	var memory := Memory.new()
	var h := fresh()
	h.enemy.apex.parries = 6
	h.result = "Hunt complete"
	memory.remember(h)
	var config := data.duplicate()
	config.enemy = memory.adapt(data.enemy)
	h = Hunt.new(config,8721)
	h.enemy.left = 0
	h.step({})
	check(h.enemy.apex.current=="delayed","earned feint")
	for i in 43:
		h.step({})
	check(h.markers.has("feint") and h.hp==100,"feint precedes impact")
	memory.profiles.leviathan = {"dodge_wins":2}
	var wide := memory.adapt(data.enemy)
	check(wide.phases[0].sequence.front()=="wide" and wide.attacks.wide.radius>wide.attacks.sweep.radius,"wide attack after dodge wins")
	memory.profiles.leviathan.deaths = 3
	check(memory.adapt(data.enemy)==data.enemy,"death protection")
	for tier in 4:
		var r := trail(["fire"],tier)
		check(r.current().paths.size()==3 and r.current().paths[2]==["Pearl Deep","leviathan"],"optional path")
		h = dive(r)
		var b := h.enemy.apex
		check(b.current==("lance" if tier else "vortex"),"vow opening")
		h.enemy.hp = 501
		for i in 148:
			h.step({})
		check(b.phase==2 and b.theft.stolen and b.cfg.phases[2].name==("Abyssal tide" if tier>=2 else "High tide"),"phase three variant "+str(tier))
		if tier>=2:
			check("abyss" in b.cfg.phases[2].sequence and h.terrain.traps.size()==1,"stronger current and lightning")
		if tier==3:
			check(b.cfg.phases[2].sequence[1]=="crown","tier three keeps crown")

func _initialize() -> void:
	data = read("hunt")
	data.enemy = read("leviathan")
	world = read("world")
	world.builds = read("builds")
	world.events = read("events")
	world.relics.fang = world.events.legend
	world.relics.merge(world.builds.relics)
	world.apexes = {"leviathan":data.enemy}
	data.world = world
	data.region = world.biomes[2].duplicate(true)
	data.region.boss = true
	data.storm = false
	data.arena.bounds = data.region.bounds
	data.arena.seconds = data.enemy.seconds
	data.advanced.pit.locations = []
	parts()
	whirlpool()
	theft()
	rematch()
	var first := scripted()
	check(first.back()[0]=="Hunt complete" and first.back()[1]==3,"full fight with fixed commands")
	check(last.enemy.apex.theft.returned and "slip" in last.powers.items,"real victory returns the loan")
	check(first==scripted(),"seeded victory repeats")
	trail_fight = true
	var route_win := scripted()
	check(route_win.back()[0]=="Hunt complete" and last.enemy.apex.theft.returned and last.powers.ash,"full route fight recovers Tempest Spirit")
	journey.resolve(last)
	check(journey.choices==[0,1,2] and journey.relics==["fire","sky"] and journey.events.amber==2+last.enemy.apex.fossils.size(),"victory keeps inventory, fossil rewards and route progress")
	print(checks," leviathan checks, ",failed," failed")
	if not failed:
		print("M11B_BOSS_OK")
	quit(1 if failed else 0)
