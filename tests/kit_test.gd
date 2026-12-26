extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
const Equipment = preload("res://equipment.gd")
var data: Dictionary
var catalog: Dictionary
var checks := 0
var failed := 0

func check(ok: bool, name: String) -> void:
	checks += 1
	if ok:
		print("PASS ",name)
	else:
		failed += 1
		push_error(name)

func fresh(w: int, s := 1, armored := false) -> Hunt:
	var cfg := data.duplicate()
	if armored:
		cfg.enemy = cfg.rivals[1]
	var h := Hunt.new(cfg,8721,catalog.weapons[w],catalog.styles[s])
	h.enemy.mode = "recover"
	h.enemy.left = 5000
	h.pos = h.center
	h.enemy.pos = h.pos+Vector2.RIGHT*120
	return h

func ticks(h: Hunt,n: int) -> void:
	for i in n:
		h.step({})

func release(h: Hunt,hold: bool) -> void:
	h.step({"attack":true,"held":hold})
	var n := int(h.spear.charge_ticks if hold else h.duration)
	for i in n-1:
		h.step({"held":hold})
	h.step({})

func timing() -> void:
	var types := {}
	var cues := {}
	for i in 4:
		var h := fresh(i)
		var def: Dictionary = catalog.weapons[i]
		var hp := h.enemy.hp
		var move: Dictionary = h.spear.moves[0]
		types[move.windup] = true
		cues[def.cue] = true
		h.step({"attack":true})
		ticks(h,int(move.windup)-1)
		check(h.enemy.hp == hp and not h.markers.has("swing"),def.id+" waits for contact")
		h.step({})
		check(h.markers.has("swing") and h.duration == move.recovery and def.cue in h.cues,def.id+" release and audio cue")
		if i == 3:
			check(h.enemy.hp == hp and h.kit.stones.size() == 1,"lob has travel time")
			ticks(h,int(def.ability.flight))
		check(h.enemy.hp == hp-int(move.damage) and h.markers.has("contact"),def.id+" deals timed damage")
		h = fresh(i)
		release(h,true)
		check(h.last_move == h.spear.heavy and h.age == 0,def.id+" charge threshold")
		h = fresh(i)
		h.step({"toss":true})
		check((h.action == "toss") == (i==0),def.id+" spear-only throw")
	check(types.size()==4 and cues.size()==4,"distinct first contact tick and sound per weapon")

func weapons() -> void:
	var h := fresh(1,1,true)
	h.enemy.pos = h.pos+Vector2(84,145)
	release(h,true)
	check(h.markers.has("slam_wave") and h.kit.broken,"slam reaches off-axis target and breaks armor")
	check(h.enemy.poise == 48,"high poise damage")
	ticks(h,30)
	h.enemy.pos = h.pos+Vector2(122,0)
	h.enemy.face = Vector2.LEFT
	var before := h.enemy.hp
	release(h,false)
	check(before-h.enemy.hp == int(catalog.weapons[1].timing.moves[0].damage),"broken guard stays open")
	h = fresh(1,1,true)
	h.enemy.pos = h.pos+Vector2(270,0)
	release(h,true)
	check(not h.kit.broken and h.enemy.hp == 385,"shockwave respects outer radius")
	h = fresh(2)
	for i in 6:
		h.enemy.pos = h.pos+Vector2(121,0)
		release(h,false)
		ticks(h,h.duration)
	check(h.kit.bleed == 5,"twin blades stack to cap")
	before = h.enemy.hp
	ticks(h,24)
	check(before-h.enemy.hp == 10,"bleed tick scales by count")
	ticks(h,124)
	check(h.kit.bleed == 0,"bleed expires")
	h = fresh(2)
	h.step({"spin":true})
	ticks(h,10)
	check(h.spin_cd > 0,"spin has cooldown")
	h.step({"dodge":true})
	check(h.action == "dodge" and h.spin_cd == 0,"twin dodge refreshes spin")
	h = fresh(3)
	var pit: Vector2 = h.advanced.pits[0]
	h.pos = pit+Vector2.RIGHT*261
	h.enemy.pos = pit+Vector2.DOWN*80
	h.step({"attack":true,"distance":261,"aim":Vector2.LEFT})
	for i in 6:
		h.step({"distance":261})
	check(h.kit.stones[0].target.is_equal_approx(pit),"ground aim fixes world target")
	ticks(h,17)
	check(h.enemy.hp == 345,"no early firestone damage")
	h.step({})
	var sling_dmg := int(catalog.weapons[3].timing.moves[0].damage)
	check(h.enemy.hp == 345 - sling_dmg and h.kit.fires.size()==1 and h.markers.has("ignite"),"area damage and tar ignition")
	h.enemy.pos = pit
	h.enemy.push = Vector2.ZERO
	h.step({})
	check(h.enemy.hp == 345 - sling_dmg - int(catalog.weapons[3].ability.damage),"burning tar hurts on entry")
	h.enemy.pos = h.center
	ticks(h,182)
	check(h.kit.fires.is_empty(),"tar fire expires")
	h = fresh(3)
	h.enemy.pos = h.pos+Vector2.RIGHT*330
	release(h,false)
	h.enemy.pos += Vector2.UP*125
	ticks(h,18)
	check(h.enemy.hp == 345,"firestone can miss a moving beast")

func styles() -> void:
	var h := fresh(0,0)
	h.enemy.pos = h.pos+Vector2.RIGHT*302
	release(h,true)
	check(h.kit.blades.size() == 1 and h.enemy.hp == 345,"Sunfang launches beyond spear reach")
	ticks(h,19)
	check(h.enemy.hp == 332,"outbound blade contact")
	ticks(h,23)
	check(h.enemy.hp == 319 and h.kit.blades.is_empty(),"return blade hits once and despawns")
	h = fresh(1,1)
	var spot := h.pos
	h.step({"dodge":true,"move":Vector2.DOWN,"aim":Vector2.RIGHT})
	ticks(h,int(h.kit.style.delay)-1)
	check(h.kit.spirit.pos == spot and h.pos != spot and h.enemy.hp == 345,"dodge leaves a delayed spirit")
	h.step({})
	check(h.enemy.hp == 317,"spirit thrust follows aim instead of movement")
	ticks(h,19)
	check(h.kit.spirit.is_empty(),"spirit cleanup")
	h = fresh(0,2)
	h.step({"spin":true})
	h.receive(20,Vector2.RIGHT,false)
	check(h.kit.armor == 240,"perfect parry grants temporary armor")
	h.enemy.left = 500
	ticks(h,28)
	h.receive(20,Vector2.RIGHT,false)
	check(h.hp == 90,"armor halves damage")
	ticks(h,220)
	h.receive(20,Vector2.RIGHT,false)
	check(h.hp == 70,"armor expires")
	h = fresh(0,3)
	h.enemy.pos = h.pos+Vector2.RIGHT*112
	h.step({"spin":true})
	ticks(h,8)
	check(h.kit.embers.size() >= 4 and h.enemy.hp < 345 - int(h.spear.spin.damage),"Emberbrand spin leaves damaging trail")
	ticks(h,140)
	check(h.kit.embers.is_empty(),"trail cleanup")
	h = fresh(0,3)
	h.pos = h.advanced.pits[1]-Vector2.RIGHT*105
	h.step({"spin":true})
	ticks(h,10)
	check(h.kit.fires.size() == 1,"Emberbrand ignites tar once")

func unlocks() -> void:
	var state := Equipment.new()
	check(state.available(0) and state.available(1) and not state.available(2) and not state.available(3),"two initial styles")
	state.choose(2,3)
	check(state.style == 0,"cannot equip locked style")
	var h := fresh(0)
	h.step({"spin":true})
	h.receive(8,Vector2.RIGHT,false)
	h.training = true
	state.observe(h)
	check(not state.available(2),"tutorial cannot unlock styles")
	h.training = false
	state.observe(h)
	check(state.available(2) and not state.available(3),"parry unlocks Stonehide")
	h.result = "Hunt complete"
	state.observe(h)
	state.choose(0,3)
	check(state.available(3) and state.style == 3,"victory unlocks Emberbrand")
	var file := "user://m6-test-"+str(Time.get_ticks_usec())+".cfg"
	var saved := Equipment.new(file)
	saved.observe(h)
	var loaded := Equipment.new(file)
	check(loaded.available(2) and loaded.available(3),"earned flags survive reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func _initialize() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	catalog = Equipment.new().catalog
	timing()
	weapons()
	styles()
	unlocks()
	print(checks," kit checks, ",failed," failed")
	if not failed:
		print("M6_KIT_OK")
	quit(1 if failed else 0)
