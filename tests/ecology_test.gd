extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
var data: Dictionary
var catalog: Dictionary
var checks := 0
var failed := 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)
	else:
		print("PASS ",message)

func read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func make(index: int, w := 0, seed_id := 8721) -> Hunt:
	var d := data.duplicate()
	d.enemy = d.ecology.encounters[index] if index >= 0 else read("sun_eater")
	return Hunt.new(d,seed_id,catalog.weapons[w],catalog.styles[0])

func tick(h: Hunt,n: int) -> void:
	for i in n:
		h.step({})

func stampede() -> void:
	var h := make(0)
	var grazer := h.foes[1]
	var fin := h.foes[2]
	check(h.foes.size() == 3 and not h.ecology.invasion,"three species, early invasion disabled")
	tick(h,51)
	check(grazer.pos == Vector2(850,81) and not grazer.alert,"grazes until attacked")
	check(h.enemy.mode == "windup" and h.enemy.target.y == 32,"charge locks straight lane")
	h.pos += Vector2.DOWN*198
	fin.pos = Vector2(711,32)
	tick(h,70)
	check(grazer.hp == 62 and grazer.alert,"one ram wakes and injures grazer")
	check(fin.buried() and fin.hp == 145,"burrow avoids charge")
	check(h.hp == 100 and fin.target == h.pos,"sidestep works, eruption locks on sand")
	h.pos += Vector2.LEFT*158
	tick(h,20)
	check(h.hp == 100 and fin.mode == "recover" and fin.pos == fin.target,"eruption leaves stationary opening")
	h = make(0)
	h.foes[2].pos = Vector2(780,32)
	h.foes[2].left = 300
	h.foes[1].pos = Vector2(821,201)
	tick(h,120)
	check(h.foes[2].hp == 59 and h.foes[1].hp == 148,"cross-species hit, outside-lane grazer safe")
	h = make(0)
	h.enemy.left = 350
	tick(h,144)
	check(h.hp == 69,"staying on eruption takes exactly one hit")

func pack() -> void:
	var h := make(1)
	tick(h,52)
	check(h.enemy.mode == "windup" and h.foes[1].mode == "approach","Alpha commits before flankers")
	check(h.foes[1].pos.y > h.pos.y and h.foes[2].pos.y < h.pos.y,"opposing flanks")
	var first := h.enemy
	h.ecology.cycle(h)
	check(h.target_locked and h.enemy == h.foes[1],"cycle locks next")
	h.enemy = first
	h.strike(250,Vector2.RIGHT,0,0.2,"Strike")
	var before := h.foes[1].pos.distance_to(h.pos)
	h.step({})
	check(h.enemy == h.foes[1] and h.result.is_empty(),"dead focus replaced without ending fight")
	check(h.ecology.alpha_down and h.foes[1].scatter and h.foes[2].scatter,"pack breaks")
	check(h.enemy.pos.distance_to(h.pos) > before,"survivor flees")
	tick(h,101)
	check(not h.foes[1].scatter and not h.foes[2].scatter,"morale loss temporary")
	h = make(1,2)
	h.foes[2].pos = Vector2(310,-179)
	h.kit.cut(h)
	h.ecology.cycle(h)
	tick(h,10)
	check(h.foes[0].bleed == 1 and h.enemy.bleed == 0,"bleed stays with victim across lock change")
	check(h.ecology.trails.size() == 1 and h.enemy.rage and not h.foes[2].rage,"only nearby scavenger enraged")
	var distance := h.enemy.pos.distance_to(h.enemy.lure)
	h.step({})
	check(distance-h.enemy.pos.distance_to(h.enemy.lure) > 5,"scent overrides flank at frenzy speed")
	h = make(1)
	h.receive(1,Vector2.LEFT,false)
	tick(h,10)
	check(h.ecology.trails[0].pos == h.pos and h.foes[1].rage,"hunter wounds attract pack")
	h.ticks += 201
	h.ecology.wound = 0
	h.ecology.blood(h)
	check(h.ecology.trails.is_empty(),"trail expires")

func strike(h: Hunt, label: String) -> bool:
	return h.strike(15,Vector2.RIGHT,0,0.1,label,0)

func elites() -> void:
	var h := make(2)
	var e := h.enemy
	check(e.cfg.speed > data.rivals[2].speed and e.cfg.recovery < data.rivals[2].recovery,"fast flag")
	strike(h,"Spin")
	check(e.hp == 350 and h.markers.has("armor"),"armored flag reduces frontal hit")
	strike(h,"Spin")
	check(e.guard == 0,"no early adaptation")
	strike(h,"Spin")
	check(e.guard > 0 and not strike(h,"Spin") and e.hp == 340,"three repeats block fourth")
	check(strike(h,"Thrust") and not e.guard and e.streak == 1,"different move breaks guard")
	for i in 2:
		strike(h,"Thrust")
	tick(h,81)
	check(strike(h,"Thrust"),"guard expires")
	h = make(-1)
	for i in 3:
		strike(h,"Spin")
	check(not h.enemy.guard,"early boss phase exempt")
	h.enemy.apex.phase = 2
	for i in 3:
		strike(h,"Spin")
	check(h.enemy.guard and not strike(h,"Spin"),"final boss phase adapts")
	for escape in [false,true]:
		h = make(2)
		h.pos = h.enemy.pos
		for actor in h.foes:
			actor.hp = 0
		h.step({})
		check(not h.result and h.ecology.blasts.size() == 1,"blast delays victory")
		tick(h,59)
		check(h.hp == 100 and not h.result,"whole warning respected")
		if escape:
			h.pos += Vector2.LEFT*166
		h.step({})
		check(h.result == "Hunt complete" and h.hp == (100 if escape else 63),"blast tests displayed radius")

func invasion() -> void:
	var h := make(2)
	check(h.ecology.invasion and make(2).ecology.invasion and not make(2,0,8722).ecology.invasion,"repeatable late invasion roll and miss")
	h.grace = 600
	tick(h,299)
	check(h.foes.size() == 2,"no early spawn")
	h.step({})
	check(h.foes.size() == 3 and h.foes.back().cfg.name == "Rival Hunter","mid-fight invasion")
	h.foes[0].hp = 0
	h.foes[1].hp = 0
	h.pos = h.center
	h.grace = 0
	var r := h.foes[2]
	r.pos = h.pos+Vector2.RIGHT*120
	r.left = 1
	h.step({})
	check(r.mode == "parry" and h.enemy == r,"visible parry stance")
	check(not strike(h,"Spin") and r.hp == 188 and r.mode == "windup","parry counters direct hit")
	tick(h,72)
	check(r.mode == "recover" and h.hp == 66,"three-hit combo respects player grace")
	r.mode = "parry"
	r.left = 1
	h.step({})
	var start := r.pos
	tick(h,5)
	check(r.mode == "evade" and r.pos != start and not strike(h,"Spin"),"unprovoked rival dodges with immunity")
	tick(h,8)
	check(r.mode == "windup" and r.target == h.pos,"dodge leads to fresh telegraph")
	h.action = "spin"
	h.age = 0
	r.left = 1
	h.step({})
	check(r.mode == "stunned" and h.counter_left,"counterplay interrupts combo")

func crowd() -> void:
	var h := make(1)
	h.foes[0].pos = h.pos+Vector2.RIGHT*114
	h.foes[1].pos = h.pos+Vector2.LEFT*105
	h.foes[2].pos = h.pos+Vector2.DOWN*157
	h.begin("spin",19,Vector2.RIGHT)
	h.age = int(h.spear.spin.windup)
	h.attack_tick(false)
	var spin_dmg: int = int(h.spear.spin.damage)
	check(h.foes[0].hp == 206 - spin_dmg and h.foes[1].hp == 88 - spin_dmg and h.foes[2].hp == 88,"spin affects both sides inside radius")
	check(h.enemy == h.foes[0],"area attack preserves selected target")
	h = make(0)
	h.foes[1].pos = h.pos+Vector2.RIGHT*72
	h.advanced.heading = Vector2.RIGHT
	h.advanced.point = h.pos
	h.advanced.weapon = "flight"
	h.advanced.fly(h)
	check(h.enemy == h.foes[1] and h.advanced.weapon == "carrying","thrown spear hits intervening body")
	h.ecology.cycle(h)
	check(h.enemy == h.foes[1],"Tab cannot transfer a carried victim")
	h.foes[1].hp = 0
	h.step({})
	check(h.advanced.weapon == "ground" and h.enemy != h.foes[1],"dead victim releases spear")
	h = make(2)
	h.hp = 1
	h.pos = h.enemy.pos
	for foe in h.foes:
		foe.hp = 0
	tick(h,61)
	check(h.result == "Hunter fallen","lethal final blast prevents victory")
	h = make(0,1)
	var p := h.pos+Vector2.RIGHT*float(h.kit.ability.reach)
	h.foes[1].pos = p
	h.foes[0].pos = p+Vector2.UP*69
	h.kit.swing(h,h.spear.heavy)
	check(h.foes[1].broken and not h.foes[0].broken and h.foes[0].hp < 245,"club hits cluster and breaks only armored foe")

func replay() -> Array:
	var h := make(1,3)
	for i in 3900:
		if h.result:
			break
		var dist := h.pos.distance_to(h.enemy.pos)
		var dir := h.pos.direction_to(h.enemy.pos)
		h.step({"aim":dir,"distance":dist,"attack":i%21==0,"move":dir if dist > 370 else -dir})
	return [h.result,h.ticks,h.score,h.hp]

func _initialize() -> void:
	data = read("hunt")
	data.frill = data.enemy
	data.ecology = read("ecology")
	catalog = read("loadout")
	stampede()
	pack()
	elites()
	invasion()
	crowd()
	var result := replay()
	print("REPLAY ",result)
	check(result == replay(),"identical inputs reproduce final state")
	check(result[0] == "Hunt complete","scripted pack win using player controls")
	print(checks," ecology checks, ",failed," failed")
	if not failed:
		print("M7_ECOLOGY_OK")
	quit(1 if failed else 0)
