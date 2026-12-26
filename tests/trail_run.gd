extends SceneTree
const Route = preload("res://simulation/route.gd")
const Hunt = preload("res://simulation/hunt.gd")

func read(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name+".json"))

func fight(h: Hunt) -> void:
	for i in 12000:
		var e := h.enemy
		var dir := h.pos.direction_to(e.pos)
		var dist := h.pos.distance_to(e.pos)
		var move := dir if dist > 148 else Vector2.ZERO
		if e.apex and ((h.pos-h.center)/h.bounds).length() > e.apex.radius-0.08:
			move = h.pos.direction_to(h.center)
		var guard := false
		var dodge := false
		for actor in h.foes:
			if not actor.hp:
				continue
			if actor.mode == "windup" and actor.left <= 4:
				if actor.cfg.attack.kind == "flare":
					dodge = true
				elif actor.cfg.attack.kind not in ["pounce","charge"]:
					guard = true
			if actor.mode in ["leap","bite"] and actor.left <= 4:
				guard = true
			if actor.mode == "rush" and actor.pos.distance_to(h.pos) < 140:
				guard = true
			if actor.shot and not actor.returned and actor.orb.distance_to(h.pos) < 84:
				guard = true
		for hit in h.terrain.strikes:
			if hit.at-h.ticks in [1,2,3,4] and h.pos.distance_to(hit.pos) <= hit.radius+12:
				dodge = true
		if h.ecology:
			for bomb in h.ecology.blasts:
				if h.pos.distance_to(bomb.pos) < 205:
					move = bomb.pos.direction_to(h.pos)
					dodge = bomb.left < 5
		var swing := (h.can_counter() or (dist <= 230 and h.action == "idle")) and e.mode != "transition"
		h.advance({"aim":dir,"move":move,"attack":swing,"held":h.action == "spear" and h.age < 27 and not e.guard,
			"spin":guard and not dodge,"dodge":dodge,"execute":h.advanced.can_execute(h),"fury":true})
		if h.result:
			return

func run(number: int) -> Array:
	var base := read("hunt")
	base.frill = base.enemy
	base.ecology = read("ecology")
	var boss := read("sun_eater")
	var kit := read("loadout")
	var trail := Route.new(read("world"),number)
	var trace := []
	for i in trail.stages.size():
		if "storm" in trail.secrets:
			trail.claim("storm")
		var lane := 0
		if trail.elite == Vector2i(i,0):
			lane = 1
		var data := trail.enter(base,boss,lane)
		var h := Hunt.new(data,int(data.arena.seed),kit.weapons[0],kit.styles[0])
		h.hp = trail.hp
		fight(h)
		trail.resolve(h)
		trace.append([i,lane,h.ticks,h.hp,h.result,h.score,trail.score])
		if trail.ended:
			break
	print("Seed ",number," ",trace)
	return [trace,trail.won]

func _initialize() -> void:
	var trace := run(8721)
	if trace[1] and trace == run(8721):
		print("2 traversal checks, 0 failed")
		print("M8_TRAIL_OK")
		quit()
	else:
		quit(1)
