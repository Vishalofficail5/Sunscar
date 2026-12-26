extends SceneTree
const Route = preload("res://simulation/route.gd")
const Hunt = preload("res://simulation/hunt.gd")
var world: Dictionary
var base: Dictionary
var gear: Dictionary
var boss: Dictionary
var count := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if ok:
		print("PASS ",label)
	else:
		failed += 1
		push_error(label)

func load_data(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func at_stage(stage: int) -> Route:
	var r := Route.new(world,8721)
	r.choices.resize(stage)
	return r

func enter(r: Route) -> Hunt:
	var d := r.enter(base,boss,0)
	var h := Hunt.new(d,int(d.arena.seed),gear.weapons[0],gear.styles[0])
	h.hp = r.hp
	return h

func command(h: Hunt) -> Dictionary:
	var e := h.enemy
	var dir := h.pos.direction_to(e.pos)
	var dist := h.pos.distance_to(e.pos)
	var defend := e.shot and not e.returned and h.pos.distance_to(e.orb) < 85
	if h.challenge.cfg.fight == "reflect":
		return {"spin":defend,"aim":dir}
	var move := dir if dist > 146 else Vector2.ZERO
	if h.challenge.cfg.fight == "bonfire":
		var back := h.pos.direction_to(h.center)
		if e.hp == 0 or h.pos.distance_to(h.center) > h.challenge.radius-30:
			move = back if h.pos.distance_to(h.center) > 42 else Vector2.ZERO
	if h.challenge.cfg.fight == "stampede":
		if h.challenge.lanes:
			var safe := 40.0
			for row in h.challenge.cfg.rows:
				if h.challenge.lanes.all(func(a): return a.y != row):
					safe = row
			move = Vector2(0,clampf((safe-h.pos.y)/18,-1,1))
		else:
			move = Vector2.ZERO
	defend = defend or (e.mode in ["leap","bite"] and e.left <= 4) or (e.mode == "rush" and dist < 150)
	if e.mode == "windup" and e.left <= 4 and e.cfg.attack.kind not in ["charge","pounce"]:
		defend = true
	return {"aim":dir,"move":move,"attack":e.hp > 0 and (h.can_counter() or (dist <= 230 and h.action == "idle")),
		"held":h.action == "spear" and h.age < 27,"spin":defend,"execute":h.advanced.can_execute(h),"fury":true}

func play(stage: int, id: String, index: int) -> Array:
	var r := at_stage(stage)
	var ledger := r.events
	check(ledger.choose(r,id,index),"eligible "+id+str(index))
	var h := enter(r)
	var kind: String = h.challenge.cfg.fight
	for i in 4000:
		h.advance(command(h))
		if h.result:
			break
	print(kind," ",h.result," ticks ",h.ticks," hp ",h.hp)
	check(h.result == "Hunt complete",kind+" scripted success")
	r.resolve(h)
	check(r.turn == 1 and not r.ended and r.choices.size() == stage and r.hp == h.hp,"advance a single side turn")
	check(not ledger.choose(r,id,index),"no duplicate payout")
	match kind:
		"bonfire":
			check(h.foes.size() == 3 and h.challenge.radius == 138 and h.challenge.fuel > 0,"fire shrinks through two reinforcements")
			check(ledger.amber == 3 and ledger.teeth == 1,"survival reward")
		"stampede":
			check(h.challenge.wave == 6 and ledger.teeth == 3,"six herd waves complete")
		"ambush":
			check(h.enemy.hp == 1800 and ledger.wounded == 0.2,"20 percent withdrawal")
			r.choices.resize(6)
			var finale := enter(r)
			check(finale.enemy.hp == 1800 and finale.enemy.cfg.health == 2250 and boss.health == 2250,"wound carries into finale only")
		_:
			check(r.relics == ["fang"] and world.relics.fang.rarity == "Legendary","shrine relic "+kind)
			var next := enter(r)
			var before := next.enemy.hp
			next.strike(10,Vector2.RIGHT,0,0,"Thrust")
			check(before-next.enemy.hp == 22,"Dawn Fang adds direct damage")
	return [h.result,h.ticks,h.hp,h.score,ledger.amber,ledger.teeth,h.challenge.reflected]

func failures() -> void:
	var r := at_stage(0)
	check(not r.events.choose(r,"carver",0),"wrong region denied")
	r.events.choose(r,"bonfire",0)
	var h := enter(r)
	h.pos = h.center+Vector2.RIGHT*590
	h.grace = 900
	for i in 360:
		h.step({})
	r.resolve(h)
	check(h.result == "Flame lost" and not r.events.amber and not r.ended,"abandoned fire loses reward")
	r = at_stage(1)
	r.events.choose(r,"canyon",0)
	h = enter(r)
	var task := h.challenge
	h.ticks = task.next
	task.herd(h)
	check(task.lanes.size() == 2 and task.lanes[0].y != task.lanes[1].y,"one safe lane remains")
	h.pos = Vector2(800,task.lanes[0].y+task.cfg.width)
	h.ticks = task.lanes[0].start-1
	task.herd(h)
	check(h.hp == 100,"no damage during warning")
	h.ticks += 31
	task.herd(h)
	check(h.hp == 74,"footprint includes marked edge")
	h.grace = 0
	task.herd(h)
	check(h.hp == 74,"one collision per herd lane")
	r = at_stage(2)
	r.events.choose(r,"shrine",2)
	h = enter(r)
	h.receive(2,Vector2.LEFT,false)
	h.step({})
	r.resolve(h)
	check(not r.relics and r.hp == 98 and not r.ended and h.result == "Trial failed","no-hit failure keeps wound and trail")
	r = at_stage(2)
	r.events.choose(r,"shrine",0)
	h = enter(r)
	h.ticks = 899
	h.step({})
	r.resolve(h)
	check(h.result == "Time expired" and not r.relics and not r.ended,"speed timeout")
	r = at_stage(3)
	r.events.choose(r,"ambush",0)
	h = enter(r)
	h.ticks = 2099
	h.step({})
	r.resolve(h)
	check(r.events.wounded == 0 and r.events.teeth == 0,"no partial wound for timeout")

func services() -> void:
	var r := at_stage(1)
	r.hp = 14
	check(not r.events.choose(r,"orchard",0) and not r.turn,"reject lethal cost atomically")
	r.hp = 57
	check(r.events.choose(r,"orchard",0) and r.hp == 43 and r.events.amber == 4,"orchard HP for amber")
	r = at_stage(1)
	r.hp = 60
	check(r.events.choose(r,"orchard",1) and r.hp == 90 and r.events.cursed,"sap carries curse")
	var h := enter(r)
	h.receive(20,Vector2.LEFT,false)
	var before := h.enemy.hp
	h.strike(20,Vector2.RIGHT,0,0,"Thrust")
	check(h.hp == 63 and h.enemy.hp == before-23,"debt increases outgoing and incoming damage")
	r = at_stage(3)
	check(not r.events.choose(r,"carver",2),"insufficient funds")
	r.events.teeth = 3
	r.events.cursed = true
	check(r.events.choose(r,"carver",1) and not r.events.cursed and r.events.teeth == 1,"purge debt")
	r = at_stage(3)
	r.events.amber = 5
	r.hp = 61
	check(r.events.choose(r,"carver",2) and r.hp == 96 and r.events.amber == 2,"roast meat")
	r = at_stage(3)
	r.events.amber = 4
	r.events.teeth = 3
	check(r.events.choose(r,"carver",3) and r.hp == 80 and r.choices.count(-1) == 3,"paid shortcut skips three regions")
	check(enter(r).enemy.apex != null,"shortcut goes to Apex")
	r = at_stage(3)
	r.events.amber = 4
	r.events.teeth = 3
	r.relics.append("scout")
	check(r.events.choose(r,"carver",0,"scout") and r.revealed(5) and r.events.amber == 1 and r.events.teeth == 2,"carver upgrades sight")
	r = at_stage(4)
	r.hp = 49
	check(r.events.choose(r,"camp",0) and r.hp == 74,"camp heals once")
	r = at_stage(4)
	r.relics.append("storm")
	check(r.events.choose(r,"camp",1,"storm") and enter(r).terrain.cfg.relics.storm.amount == 54 and world.relics.storm.amount == 34,"camp upgrades only carried relic")
	r = at_stage(4)
	r.relics.append("fang")
	r.hp = 20
	check(r.events.choose(r,"camp",2,"fang") and r.events.cursed and r.hp == 65 and not r.relics,"camp trade")
	r = at_stage(5)
	r.hp = 44
	r.events.teeth = 4
	check(r.events.choose(r,"ledge",0) and r.hp == 66 and not r.events.teeth,"ledge tribute")
	r = at_stage(5)
	check(r.events.choose(r,"ledge",1) and r.events.cursed and r.score == 750,"ledge blood oath")
	r = at_stage(5)
	r.relics.append("storm")
	check(r.events.choose(r,"ledge",2,"storm") and r.score == 1200 and not r.relics,"sell charm")

func _initialize() -> void:
	world = load_data("world")
	world.events = load_data("events")
	world.relics.fang = world.events.legend
	base = load_data("hunt")
	base.ecology = load_data("ecology")
	base.frill = base.enemy
	gear = load_data("loadout")
	boss = load_data("sun_eater")
	for args in [[0,"bonfire",0],[1,"canyon",0],[2,"shrine",0],[2,"shrine",1],[2,"shrine",2],[3,"ambush",0]]:
		check(play.callv(args) == play.callv(args),"deterministic event "+str(args))
	failures()
	services()
	print(count," event checks, ",failed," failed")
	if not failed:
		print("M9_EVENTS_OK")
	quit(1 if failed else 0)
