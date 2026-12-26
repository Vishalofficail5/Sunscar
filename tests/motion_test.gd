extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
const Motion = preload("res://visuals/motion.gd")
const Impacts = preload("res://visuals/impacts.gd")
var config: Dictionary
var visual: Dictionary
var ok := 0
var failures := 0
var hero: Motion
var beast: Motion
var h: Hunt

func check(pass_test: bool, title: String) -> void:
	if pass_test:
		ok += 1
		print("PASS ", title)
	else:
		failures += 1
		push_error(title)

func screen(pos: Vector2) -> Vector2:
	return Vector2(pos.x,450 + pos.y*config.arena.projection)

func fixture() -> void:
	h = Hunt.new(config,8721)
	h.enemy.mode = "practice"
	h.enemy.pos = h.pos + Vector2(108,0)
	hero = Motion.new(false,visual,config.arena.projection)
	beast = Motion.new(true,visual,config.arena.projection)
	sample()

func sample() -> void:
	hero.sample(h,screen(h.pos))
	beast.sample(h,screen(h.enemy.pos))

func step(commands := {}) -> void:
	h.step(commands)
	sample()

func first_frame() -> void:
	for key in ["attack","spin","dodge"]:
		fixture()
		h.advance({key:true})
		sample()
		check(h.age == 0 and hero.state == {"attack":"anticipation","spin":"spin","dodge":"dodge"}[key],key+" accepted on first tick")
	fixture()
	step({"move":Vector2.UP})
	check(hero.state == "walk" and h.pos.y < 32, "movement pose on first tick")
	fixture()
	for i in 8:
		step({"aim":Vector2.from_angle(i*TAU/8)})
		check(hero.octant == i and hero.row == (3 if i in [5,6,7] else 1),"aim sector %d" % i)

func input_windows() -> void:
	fixture()
	step({"attack":true,"held":true})
	step({"dodge":true})
	for i in 5:
		step()
	check(h.enemy.hp == 345 and h.action == "dodge","cancel windup before contact")
	fixture()
	step({"spin":true})
	for i in 9:
		step({"dodge":i==5,"move":Vector2.UP})
	check(h.action == "spin","spin commitment before cancel gate")
	step()
	check(h.action == "dodge" and h.locked == Vector2.UP,"buffer preserves dodge direction at gate")
	fixture()
	step({"dodge":true})
	for i in 11:
		step({"spin":i==8})
	check(h.action == "dodge","spin waits for protected dodge ticks")
	step()
	check(h.action == "spin" and h.age == 0,"spin cancels dodge on first vulnerable tick")
	for delta in [6,7]:
		fixture()
		step({"attack":true})
		for i in 3:
			step()
		for i in range(1,11):
			step({"attack":i==10-delta})
		check(h.action == ("spear" if delta==6 else "idle"),"buffer age %d" % delta)
	fixture()
	step({"attack":true})
	for i in 3:
		step()
	h.advance({"dodge":true})
	var impact := hero.tip
	sample()
	check(h.ticks==4 and impact==hero.tip and hero.contact,"freeze holds the contact pose")
	for i in 6:
		h.advance({})
		sample()
		if h.ticks > 4:
			break
	check(h.action == "dodge" and h.ticks==5, "press survives hitstop without an extra tick")

func contacts() -> void:
	for id in ["first","second","sweep","heavy","counter","spin"]:
		fixture()
		var index := maxi(0,["first","second","sweep"].find(id))
		h.combo = index
		h.combo_left = 40
		if id == "counter":
			h.counter_left = 20
		var move: Dictionary = h.spear.moves[index] if id in ["first","second","sweep"] else h.spear[id]
		var due := int(h.spear.charge_ticks if id == "heavy" else move.windup)
		var good := true
		var hits := 0
		for age in range(due+5):
			var before := h.enemy.hp
			step({"attack":age==0 and id!="spin","spin":age==0 and id=="spin","held":id=="heavy" and age<due})
			var damage := before-h.enemy.hp
			good = good and (hero.contact == (age==due)) and (h.markers.has("contact") == (damage > 0))
			if damage:
				hits += 1
				good = good and damage == move.damage and age==due and hero.col == 2
				good = good and absf(hero.tip.x-screen(h.pos).x-move.reach)<0.01
		check(good and hits == 1,id+" pose, reach and damage tick agree")
	for kind in ["bite","spit"]:
		fixture()
		h.enemy.lock_attack(h,kind,"rise")
		var length := h.enemy.windup()
		var good := true
		for frame in range(1,length+1):
			step()
			if frame < length:
				good = good and beast.state == "anticipation" and h.hp == 100 and not h.enemy.shot
		check(good and beast.contact and beast.col==3 and (h.hp==79 if kind=="bite" else h.enemy.shot),kind+" release and attack frame agree")

func strides_and_pool() -> void:
	fixture()
	var holds := 0
	var stable := true
	for i in 48:
		var pin := hero.planted
		var col := hero.col
		var state := hero.state
		step({"move":Vector2.UP})
		if hero.state == state and col == hero.col:
			stable = stable and pin == hero.planted
			holds += 1
	check(stable and holds > 25,"hunter support point stays fixed between steps")
	fixture()
	h.enemy.pos = h.pos+Vector2(490,0)
	h.enemy.mode = "approach"
	h.enemy.left = 200
	stable = true
	holds = 0
	for i in 46:
		var pin := beast.planted
		var col := beast.col
		step()
		if not beast.footfall and beast.col == col:
			stable = stable and beast.planted == pin
			holds += 1
	check(stable and holds > 22,"predator support point stays fixed between steps")
	fixture()
	var fx := Impacts.new(visual.motion)
	fx.advance(self,h,hero,beast)
	for i in 5:
		step({"attack":i==0})
		fx.advance(self,h,hero,beast)
	check(fx.tip_cursor > 0 and fx.cursor > 0,"real strike emits trail and impact")
	var used := fx.cursor
	fx.advance(self,h,hero,beast)
	check(used==fx.cursor,"frozen tick never duplicates effects")
	for i in 200:
		fx.burst(Vector2.ZERO,Vector2.RIGHT,1,Color.WHITE)
	check(fx.pool.size()==visual.motion.effect_slots and fx.tail.size()==visual.motion.trail_slots,"effects remain bounded")
	h.enemy.hp=0
	step()
	for i in 26:
		sample()
	check(beast.state == "death" and beast.tint.a < 0.3,"defeat pose finishes while simulation is stopped")

func _initialize() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	visual = JSON.parse_string(FileAccess.get_file_as_string("res://data/oasis.json"))
	first_frame()
	input_windows()
	contacts()
	strides_and_pool()
	print(ok+failures," motion checks, ",failures," failed")
	if not failures:
		print("M3_MOTION_OK")
	quit(1 if failures else 0)
