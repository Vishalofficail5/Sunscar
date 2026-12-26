extends "res://tests/events_test.gd"
## Exercise the production route, actor and reward paths with a repeatable trail.

func room(items: Array, stage := 0) -> Hunt:
	var r := at_stage(stage)
	r.elite = Vector2i(-1,-1)
	r.relics.assign(items)
	var h := enter(r)
	for i in h.foes.size():
		var e = h.foes[i]
		e.pos = h.pos + Vector2(95+i*94,0)
		e.mode = "approach"
		e.left = 70
	return h

func strike(h: Hunt, label := "") -> int:
	var before := h.enemy.hp
	h.strike(10,Vector2.RIGHT,0,0,label if label else h.spear.heavy.name,0)
	return before-h.enemy.hp

func parry(h: Hunt, age := 1) -> String:
	h.action = "spin"
	h.age = age
	return h.receive(20,Vector2.LEFT,false)

func draft() -> void:
	var r := at_stage(0)
	var b = r.build
	for id in world.builds.relics:
		var item: Dictionary = world.relics[id]
		check(item.has_all(["trigger","effect","text","rarity","tags"]) and item.tags.size()>0,"metadata "+id)
	var cards: Array = b.offer(r).duplicate()
	check(cards.size()==3 and cards[0]=="fire" and cards[1]!=cards[2],"three choices with local spirit")
	var other := at_stage(0)
	check(cards == other.build.offer(other) and cards == b.offer(r),"repeatable draft")
	check(not b.pick(r,-1) and b.pick(r,0) and not b.pick(r,1) and r.relics==["fire"],"one pick")
	var h := enter(r)
	h.result = "Hunt complete"
	r.resolve(h)
	check(b.offer(r).size()==3 and "fire" not in b.offer(r),"win adds a unique draft")
	r.relics.assign(["fire","sky","coal","river","slip","hook"])
	check(not b.pick(r,1) and b.slots(r)==6,"full pack")
	check(not b.fuse(r,"fire","sky"),"no raw fusion")
	r.events.amber = 4
	check(b.forge(r,"fire") and not b.forge(r,"fire") and b.forge(r,"sky") and r.events.amber==0,"anvil cost once")
	check(not b.fuse(r,"fire","fire") and b.fuse(r,"fire","sky") and b.slots(r)==5,"fused slot")
	check(not b.fuse(r,"sky","fire") and enter(r).powers.ash,"paired effects retained")

func synergies() -> void:
	for ids in [[],["sky"],["fire"],["fire","sky"]]:
		var h := room(ids,2)
		var neighbor = h.foes[1]
		var before: int = neighbor.hp
		strike(h)
		check((neighbor.hp<before)==(ids.size()==2),"instant lightning only with both spirits "+str(ids))
		check((not h.kit.embers.is_empty())==("fire" in ids),"heavy ignition "+str(ids))
		if ids==["sky"]:
			strike(h)
			strike(h)
			check(neighbor.hp<before,"storm alone arcs on third hit")
	for ids in [[],["river"],["mountain"],["river","mountain"]]:
		var h := room(ids)
		h.enemy.pos = h.pos + Vector2(74,0)
		h.begin("dodge",14,Vector2.RIGHT)
		h.powers.tick(h)
		check((h.enemy.rooted>0)==(ids.size()==2),"mudslide needs both spirits "+str(ids))
		if ids==["river"]:
			check(h.enemy.damp,"current slows without rooting")
		if ids.size()==2:
			var start := h.enemy.pos
			h.pos.x -= 107
			h.step({})
			check(h.enemy.pos==start,"root actually stops pursuit")

func effects() -> void:
	var h := room(["mirror","mountain","fork"],2)
	h.spin_cd = 100
	var hp := h.enemy.hp
	var side: int = h.foes[1].hp
	check(parry(h)=="parry" and h.spin_cd==0,"mirror resets spin on parry")
	check(h.enemy.hp<hp and h.foes[1].hp<side and h.terrain.arcs.size()>0,"quake and fork hit pack")
	h = room(["coal","slip","moss"])
	h.begin("dodge",14,Vector2.RIGHT)
	check(not h.kit.embers.is_empty(),"coal dodge")
	h.dodge_cd = 50
	strike(h)
	check(h.dodge_cd==0 and h.enemy.rooted>0,"charged spur and briar")
	h = room(["hook","wheel"])
	var x := h.enemy.pos.x
	h.begin("spin",30,Vector2.RIGHT)
	check(h.enemy.pos.x<x and h.kit.embers.size()>=6,"spin pull and ring")
	h = room(["echo","fangs"],2)
	side = h.foes[1].hp
	strike(h,h.spear.counter.name)
	check(h.foes[1].hp<side,"counter wave")
	strike(h)
	strike(h)
	check(h.enemy.barb>0,"barb on third blow")
	h = room(["stone"])
	strike(h,"Execution")
	check(h.powers.shield==1,"execution grants protection")
	h = room(["idol"])
	check(strike(h)>10,"idol empowers hits")
	h.receive(20,Vector2.LEFT,false)
	check(h.hp==68,"idol increases risk")
	h = room(["ash"],2)
	side = h.foes[1].hp
	strike(h)
	check(h.hp==92 and h.foes[1].hp<side,"sacrifice trades HP for eruption")

func trials() -> void:
	var r := at_stage(0)
	check(not r.build.toggle(r,"bone"),"locked mask")
	var h := enter(r)
	parry(h)
	parry(h)
	h.result = "Hunt complete"
	r.resolve(h)
	var s := Route.new(world,811,r)
	check(s.build.toggle(s,"bone"),"flawless unlock persists between trails")
	h = enter(s)
	check(h.hp==1 and h.powers.shield==2 and strike(h)==20,"bone tradeoff")
	for i in 2:
		h.grace = 0
		check(h.receive(20,Vector2.LEFT,false)=="shield" and h.hp==1,"shield absorbs hit")
	for i in 359:
		h.powers.tick(h)
	check(h.powers.shield==0,"shield waits six seconds")
	h.powers.tick(h)
	check(h.powers.shield==1,"one charge returns")
	s = Route.new(world,811,r)
	check(s.build.toggle(s,"hunter"),"parry feat unlock")
	h = enter(s)
	check(parry(h,12)=="parry" and strike(h,h.spear.counter.name)==20,"long parry with stronger counter")
	h.begin("dodge",14,Vector2.LEFT)
	check(h.receive(20,Vector2.RIGHT,false)=="hit","hunter loses invulnerability")
	r = at_stage(0)
	check(r.build.toggle(r,"blood"),"equip vow")
	h = enter(r)
	h.receive(20,Vector2.LEFT,false)
	check(h.hp==73 and h.data.advanced.execute.heal==0,"blood damage and healing lock")
	h.score = 100
	h.result = "Hunt complete"
	r.resolve(h)
	check(r.score==140 and not r.build.toggle(r,"blood"),"bonus and vow locked")
	r.choices.resize(4)
	check(not r.events.choose(r,"camp",0),"no healing at camp")
	r = at_stage(0)
	for id in ["blood","chase","dusk"]:
		r.build.toggle(r,id)
	r.choices.resize(6)
	h = enter(r)
	check(h.enemy.cfg.attack.name=="Sun Lance","tier one lunge")
	check(h.terrain.traps.size()>0,"tier two hazard")
	h.enemy.apex.cursor = 1
	h.enemy.apex.pattern(h.enemy)
	check(h.enemy.cfg.attack.get("count",0)==8,"tier three volley")
	check(enter(at_stage(6)).enemy.cfg.attack.name!="Sun Lance" and base.advanced.execute.heal>0,"clean base data")

func stacking() -> void:
	var plain := enter(at_stage(0))
	var previous := at_stage(0)
	previous.relics.assign(["storm"])
	var history := enter(previous)
	history.step({})
	history.result = "Hunt complete"
	previous.resolve(history)
	var r := Route.new(world,8721,previous)
	r.secrets.append("storm")
	check(r.build.haunting(r,"storm"),"can recover secret relic")
	var h := enter(r)
	h.result = "Hunt complete"
	r.resolve(h)
	check(r.relics==["storm"] and not r.claim("storm"),"reclaim closes duplicate secret")
	r = at_stage(0)
	r.build.toggle(r,"chase")
	r.build.toggle(r,"dusk")
	h = enter(r)
	check(h.enemy.cfg.speed>plain.enemy.cfg.speed,"wild pursuit increases speed")
	check(h.data.arena.seconds<plain.data.arena.seconds,"short day reduces time")
	check(h.terrain.traps.size()>plain.terrain.traps.size(),"second vow adds a hazard")
	h.score = 100
	h.result = "Hunt complete"
	r.resolve(h)
	check(r.score==155,"two score bonuses stack")
	r = Route.new(world,8721,previous)
	r.build.haunting(r,"storm")
	h = enter(r)
	h.result = "Time expired"
	r.resolve(h)
	check(r.relics.is_empty() and not r.build.haunting(r,"storm"),"failed echo gives no reward or retry")

func ghost() -> void:
	var r := at_stage(0)
	r.relics.assign(["fire","sky"])
	var h := enter(r)
	for i in 72:
		h.step({"move":Vector2.RIGHT,"attack":i%17==0})
	h.result = "Hunt complete"
	r.resolve(h)
	var s := Route.new(world,931,r)
	check(s.build.prior.tape.size()>=10 and not s.build.haunting(s,"hook"),"recorded run, owned gear only")
	check(s.build.haunting(s,"fire"),"accept ghost")
	h = enter(s)
	var start := h.enemy.pos
	var moved := false
	for i in 3600:
		h.step(command(h))
		moved = moved or h.enemy.pos!=start
		if h.result:
			break
	check(moved and h.result=="Hunt complete","defeat moving ghost "+h.result)
	s.resolve(h)
	check(s.relics==["fire"] and s.choices.is_empty() and not s.build.haunting(s,"sky"),"one reclaim without skipping a stage")

func _initialize() -> void:
	world = load_data("world")
	world.events = load_data("events")
	world.relics.fang = world.events.legend
	world.builds = load_data("builds")
	world.relics.merge(world.builds.relics)
	for id in world.builds.relics:
		world.events.upgrade[id] = 3
	base = load_data("hunt")
	base.frill = base.enemy
	base.ecology = load_data("ecology")
	gear = load_data("loadout")
	boss = load_data("sun_eater")
	draft()
	synergies()
	effects()
	trials()
	stacking()
	ghost()
	print(count," build checks, ",failed," failed")
	if not failed:
		print("M10_BUILD_OK")
	quit(1 if failed else 0)
