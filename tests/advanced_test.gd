extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
var config: Dictionary
var failed := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("PASS ",label)
	else:
		failed += 1
		push_error(label)

func fresh(index := -1) -> Hunt:
	var data := config.duplicate()
	if index >= 0:
		data.enemy = config.rivals[index]
	var h := Hunt.new(data,8721)
	h.pos = h.center
	h.enemy.pos = h.pos+Vector2.RIGHT*118
	h.enemy.left = 5000
	return h

func wait_ticks(h: Hunt,n: int, move := Vector2.ZERO) -> void:
	for i in n:
		h.step({"move":move})

func defense() -> void:
	var h := fresh()
	h.step({"spin":true})
	h.receive(30,Vector2.LEFT,false)
	check(h.enemy.poise == 72 and h.advanced.fury == 34,"parry builds Fury and breaks poise")
	h.step({"attack":true})
	wait_ticks(h,h.duration)
	check(h.enemy.poise == 22 and h.advanced.fury == 64,"counter drains poise and grants Fury")
	h.step({"dodge":true})
	h.receive(20,Vector2.LEFT,false)
	check(h.advanced.fury == 88,"perfect dodge fills meter")
	h.age = 7
	h.receive(20,Vector2.LEFT,false)
	check(h.advanced.fury == 100,"normal dodge and cap")
	h.step({"fury":true})
	check(h.advanced.fury == 0 and h.advanced.burst == 330,"Fury activation spends meter")
	var hp := h.enemy.hp
	h.strike(20,Vector2.RIGHT,0,0.3,"Test")
	check(h.enemy.hp == hp-33,"burst boosts attack")
	wait_ticks(h,330)
	h.step({"fury":true})
	check(not h.advanced.burst,"Fury expires and rejects empty activation")
	h = fresh()
	h.hp = 61
	h.enemy.poise = 14
	h.step({"attack":true})
	wait_ticks(h,3)
	check(h.enemy.mode == "stagger" and h.advanced.can_execute(h),"a real spear hit breaks poise")
	h.step({"execute":true})
	check(h.action == "execute" and h.receive(50,Vector2.RIGHT,false) == "guard","execution has invulnerability")
	wait_ticks(h,11)
	check(h.enemy.hp > 0 and h.hp == 61,"execution waits for contact")
	h.step({})
	check(h.result == "Hunt complete" and h.hp == 75 and h.advanced.executions == 1,"takedown and small heal on contact")
	h = fresh()
	h.advanced.drain(h,200)
	h.pos.x -= 200
	h.step({"execute":true})
	check(h.action == "idle","distant execution refused")
	wait_ticks(h,115)
	check(h.enemy.poise == 110 and h.enemy.mode == "approach","missed stagger window restores poise")

func threats() -> void:
	for index in [0,1,2]:
		for dodge in [false,true]:
			var h := fresh(index)
			var e := h.enemy
			e.left = 0
			if index != 1:
				e.pos.x += 220
			h.step({})
			var spot := e.target
			check(e.mode == "windup" and e.left == e.cfg.attack.windup,e.cfg.name+" first locks its warning")
			wait_ticks(h,e.left+int(e.cfg.attack.travel),Vector2.UP if dodge else Vector2.ZERO)
			check(e.target == spot and e.mode == "recover",e.cfg.name+" commits to warning then recovers")
			var expected := 100 if dodge else 100-int(e.cfg.attack.damage)
			check(h.hp == expected,e.cfg.name+(" sidestep avoids contact" if dodge else " hits once in zone"))
	for attack in ["front","flank","pierce"]:
		var h := fresh(1)
		if attack == "flank":
			h.enemy.face = Vector2.RIGHT
			h.enemy.mode = "recover"
		h.step({"attack":true,"held":true})
		if attack == "pierce":
			for i in 27:
				h.step({"held":true})
			h.step({})
		else:
			wait_ticks(h,3)
		var light_dmg: int = int(h.spear.moves[0].damage)
		var heavy_dmg: int = int(h.spear.heavy.damage)
		var front_dmg: int = maxi(1, roundi(float(light_dmg) * float(h.enemy.cfg.armor.fraction)))
		var damage: int = {"front": front_dmg, "flank": light_dmg, "pierce": heavy_dmg}[attack]
		check(h.enemy.hp == 385-damage,"Stonehorn armor "+attack)

func terrain() -> void:
	var h := fresh()
	h.enemy.pos = h.center+Vector2(629,0)
	h.strike(10,Vector2.RIGHT,110,0.5,"Test")
	h.step({})
	check(h.markers.has("slam") and h.enemy.hp == 306 and h.enemy.mode == "stunned","wall slam damages and stuns")
	wait_ticks(h,5)
	check(h.enemy.hp == 306,"wall cannot tick repeated damage")
	h = fresh()
	h.enemy.pos = h.advanced.pits[0]-Vector2(89,0)
	h.strike(10,Vector2.RIGHT,110,0.5,"Test")
	h.step({})
	check(h.markers.has("pit") and h.enemy.hp == 293,"knockback into tar")
	h.pos = h.advanced.pits[1]
	wait_ticks(h,6,Vector2.RIGHT)
	check(h.velocity.length() < 200,"tar slows hunter")

func spear() -> void:
	var h := fresh()
	h.pos.x += 350
	h.enemy.pos.x += 350
	h.step({"toss":true})
	wait_ticks(h,12)
	check(h.advanced.weapon == "held","throw waits for windup")
	wait_ticks(h,20)
	check(h.advanced.weapon == "pinned" and h.enemy.mode == "pinned","throw carries prey to wall")
	var hp := h.enemy.hp
	h.step({"dodge":true,"move":Vector2.RIGHT})
	wait_ticks(h,13)
	check(h.advanced.weapon == "held" and h.enemy.hp == hp-72,"dash into pin retrieves spear and rips once")
	h = fresh()
	h.step({"toss":true,"aim":Vector2.LEFT})
	wait_ticks(h,46)
	check(h.advanced.weapon == "ground" and h.enemy.hp == 345,"miss drops spear at boundary")
	for i in 2:
		h.enemy.pos = h.pos+Vector2.RIGHT*115
		h.step({"attack":true,"aim":Vector2.RIGHT})
		wait_ticks(h,h.duration)
		check(h.last_move == h.data.advanced.unarmed[i] and h.markers.has("contact"),"unarmed strike "+str(i))
		wait_ticks(h,h.duration)
	h.pos = h.advanced.point+Vector2(140,0)
	h.step({"dodge":true,"move":Vector2.LEFT})
	wait_ticks(h,5)
	check(h.advanced.weapon == "held","dash over missed spear re-equips")
	h = fresh()
	h.step({"toss":true})
	wait_ticks(h,40)
	check(h.advanced.weapon == "ground" and h.enemy.mode == "stunned","open field hit cannot pin in midair")

func win(index: int) -> Array:
	var h := fresh(index)
	h.enemy.left = 10
	h.enemy.pos.x += 240
	var trace := []
	for tick in 4000:
		var dir := h.pos.direction_to(h.enemy.pos)
		var near := h.pos.distance_to(h.enemy.pos) < 179
		var defend := h.enemy.mode == "windup" and h.enemy.left < 5 and h.spin_cd == 0
		h.advance({"aim":dir,"move":Vector2.ZERO if near else dir,"spin":defend,
			"attack":near and h.action == "idle","held":h.action == "spear" and h.age < 27,
			"execute":h.advanced.can_execute(h),"fury":true})
		trace.append([h.pos,h.hp,h.enemy.pos,h.enemy.hp,h.enemy.mode,h.enemy.poise,h.advanced.fury])
		if h.result:
			break
	trace.append(h.result)
	return trace

func _initialize() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	defense()
	threats()
	terrain()
	spear()
	for i in 3:
		var run := win(i)
		check(run.back() == "Hunt complete","scripted victory "+config.rivals[i].name)
		check(run == win(i),"seeded replay "+config.rivals[i].name)
	print(checks," advanced checks, ",failed," failed")
	if not failed:
		print("M4_COMBAT_OK")
	quit(1 if failed else 0)
