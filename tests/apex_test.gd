extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
var data: Dictionary
var failed := 0
var checks := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if ok:
		print("PASS ",title)
	else:
		push_error(title)
		failed += 1

func fresh() -> Hunt:
	return Hunt.new(data,8721)

func parts() -> void:
	for index in 3:
		var h := fresh()
		var e := h.enemy
		var boss := e.apex
		e.pos = h.center
		e.face = Vector2.LEFT
		e.mode = "recover"
		e.left = 600
		var dir: Vector2 = [Vector2.RIGHT,Vector2.LEFT,Vector2.UP][index]
		h.pos = e.pos-dir*144
		var part: Dictionary = data.enemy.parts[index]
		var id: String = part.changes.keys()[0]
		var slot: int = boss.cfg.phases[0].sequence.find(id)
		boss.cursor = slot
		boss.pattern(e)
		var old: Dictionary = e.cfg.attack
		check(old == boss.cfg.attacks[id],"original attack "+id)
		h.step({"attack":true,"aim":dir})
		for i in 18:
			h.step({})
		check(boss.parts[part.id] == part.hits,"light hits leave "+part.id+" intact")
		for n in int(part.hits):
			h.step({"attack":true,"aim":dir,"held":true})
			for i in 27:
				h.step({"held":true})
			h.step({})
			check(boss.parts[part.id] == int(part.hits)-n-1,"charged "+part.zone+" hit")
			for i in 23:
				h.step({})
		check(boss.fossils == [part.fossil] and not boss.parts[part.id],"rare drop for "+part.name)
		boss.pattern(e)
		check(e.cfg.attack == boss.cfg.attacks[part.changes[id]] and e.cfg.attack.damage < old.damage,
			"break changes the selected move "+id)
		# Re-hit the same zone before approach turns the boss to face the hunter.
		boss.hit(h,dir,h.spear.heavy.name)
		check(boss.fossils == [part.fossil] and boss.parts[part.id] == 0,"no duplicate drops")
		h.pos = e.pos-dir*minf(144,e.cfg.attack.range-4)
		e.mode = "approach"
		e.left = 0
		h.step({})
		check(e.mode == "windup" and e.left == e.cfg.attack.windup,"replacement is telegraphed")
		if index == 2:
			check(boss.spots.size() == 1,"broken mantle removes side bursts")
		check(fresh().enemy.apex.resolve(id) == id,"no state leaks into retry")

func phases() -> void:
	var h := fresh()
	var e := h.enemy
	var b := e.apex
	e.hp = roundi(e.cfg.health*0.68)
	h.step({})
	check(e.mode == "transition" and b.phase == 1 and h.markers.has("phase"),"phase two threshold")
	var before := e.hp
	h.strike(100,Vector2.RIGHT,0,1,"Test")
	check(e.hp == before,"transition cannot be skipped with damage")
	h.pos = h.center+Vector2(600,0)
	for i in int(e.cfg.transition):
		h.step({})
	check(is_equal_approx(b.radius,0.83) and h.hp == 100,"safe shrink telegraph")
	e.left = 600
	for i in int(e.cfg.arena.warning)-1:
		h.step({})
	check(h.hp == 100,"rim grace period")
	h.step({})
	check(h.hp == 91 and h.markers.has("burn"),"outside ring burns")
	h.pos = h.center
	h.step({})
	check(b.outside == 0,"returning to safety clears burn timer")
	e.hp = roundi(e.cfg.health*0.34)
	for i in range(int(e.cfg.transition)+14):
		h.step({})
	check(b.phase == 2 and is_equal_approx(b.radius,0.68) and b.spots.size() == 6,"eclipse locks six hazards")
	var locked := b.spots.duplicate()
	h.step({"move":Vector2.LEFT})
	check(b.spots == locked,"solar spots stay fixed")
	h.pos = b.spots[0]
	e.left = 1
	h.step({})
	check(h.markers.has("solar") and h.hp == 65 and b.spots.is_empty(),"solar detonation hits once")
	h = fresh()
	e = h.enemy
	h.pos = e.pos-Vector2(120,0)
	h.advanced.drain(h,220)
	h.step({"execute":true})
	for i in int(h.data.advanced.execute.contact):
		h.step({})
	check(e.hp == e.cfg.health-e.cfg.execute_damage and h.result == "","boss execution deals bounded damage")
	h = fresh()
	e = h.enemy
	h.pos = e.pos-Vector2(120,0)
	h.step({"toss":true})
	for i in 25:
		h.step({})
	check(h.advanced.weapon == "ground" and e.mode != "pinned","heavy boss rejects wall pin")
	for i in 3:
		h = fresh()
		h.enemy.apex.rehearse(h.enemy,i)
		check(h.enemy.apex.phase == i and h.enemy.hp == roundi(h.enemy.cfg.health*h.enemy.cfg.phases[i].at),"practice phase "+str(i+1))
	h = fresh()
	for i in 4000:
		h.step({})
		if h.result:
			break
	check(h.result == "Hunter fallen","unattended hunter can lose")

func scripted() -> Array:
	var h := fresh()
	var e := h.enemy
	var b := e.apex
	var trace := []
	var seen := {}
	var releases := {}
	for i in 12000:
		var dir := h.pos.direction_to(e.pos)
		var dist := h.pos.distance_to(e.pos)
		var move := dir if dist > 148 else Vector2.ZERO
		if ((h.pos-h.center)/h.bounds).length() > b.radius-0.08:
			move = h.pos.direction_to(h.center)
		var guard := false
		var dodge := false
		var attack: Dictionary = e.cfg.attack
		if e.mode == "windup" and e.left <= 4:
			dodge = attack.kind == "flare"
			guard = not dodge and attack.kind != "pounce"
		if e.mode == "leap" and e.left <= 4:
			guard = true
		if e.mode == "rush" and dist < 140:
			guard = true
		var swing := (h.can_counter() or (dist <= 230 and h.action == "idle")) and e.mode != "transition"
		h.advance({"aim":dir,"move":move,"attack":swing,"held":h.action == "spear" and h.age < 27,
			"spin":guard,"dodge":dodge,"execute":h.advanced.can_execute(h),"fury":true})
		seen[b.phase] = true
		if h.markers.has("release"):
			releases[b.phase] = true
		if i%10 == 0:
			trace.append([e.hp,h.hp,h.pos,e.pos,e.mode,b.phase,e.poise])
		if h.result:
			break
	print("Run ",h.result," hp ",h.hp," boss ",e.hp," phases ",seen.size()," ticks ",h.ticks," fossils ",b.fossils," attacks ",releases.keys())
	trace.append([h.result,seen.size(),h.ticks,b.fossils])
	return trace

func _initialize() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	data.enemy = JSON.parse_string(FileAccess.get_file_as_string("res://data/sun_eater.json"))
	data.arena.seconds = data.enemy.seconds
	parts()
	phases()
	var run := scripted()
	check(run.back()[0] == "Hunt complete" and run.back()[1] == 3,"scripted full win across all phases")
	check(run == scripted(),"seeded boss fight repeats")
	print(checks," apex checks, ",failed," failed")
	if not failed:
		print("M5_APEX_OK")
	quit(1 if failed else 0)
