extends SceneTree
const Hunt = preload("res://simulation/hunt.gd")
const Route = preload("res://simulation/route.gd")
var base: Dictionary
var world: Dictionary
var kit: Dictionary
var boss: Dictionary
var checks := 0
var failed := 0

func read(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+id+".json"))

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(detail)
	else:
		print("PASS ",detail)

func arena(index: int, weapon := 0, side := 0) -> Hunt:
	var r := Route.new(world,8721)
	for i in index:
		r.choices.append(0)
	var d := r.enter(base,boss,side)
	return Hunt.new(d,int(d.arena.seed),kit.weapons[weapon],kit.styles[0])

func paths() -> void:
	var r := Route.new(world,8721)
	check(r.stages == Route.new(world,8721).stages,"repeatable branches and seeds")
	check(r.stages != Route.new(world,8722).stages,"new seed changes trail")
	check(r.revealed(0) and not r.revealed(1),"fog blocks distant region")
	check(r.enter(base,boss,5).is_empty() and r.lane == -1,"invalid paths cannot start")
	var d := r.enter(base,boss,0)
	check(r.enter(base,boss,1).is_empty(),"single active room")
	var h := Hunt.new(d,1)
	h.receive(10,Vector2.LEFT,false)
	h.hp = 100
	h.terrain.opened = true
	h.result = "Hunt complete"
	var place := r.elite
	r.resolve(h)
	check(r.secrets == ["scout"],"healing cannot fake flawless")
	check(r.elite != place and r.turn == 1 and r.revealed(1),"clear reveals neighbors and moves elite")
	check(not r.revealed(2) and r.claim("scout") and r.revealed(2),"scout reveals additional region")
	check(not r.claim("scout") and r.turn == 2,"no duplicate claims")
	d = r.enter(base,boss,r.elite.y)
	check(d.enemy.members.back().name == "Wayfarer","wandering elite enters occupied room")
	h = Hunt.new(d,2)
	h.result = "Hunt complete"
	r.resolve(h)
	check(r.secrets == ["storm"] and r.claim("storm"),"flawless grants relic chamber")
	d = r.enter(base,boss,0)
	check(d.storm,"storm relic carried")
	h = Hunt.new(d,3)
	h.result = "Hunter fallen"
	r.resolve(h)
	check(r.ended and not r.won and r.enter(base,boss,0).is_empty(),"defeat stops traversal")
	for i in world.biomes.size():
		for j in world.biomes[i].paths.size():
			h = arena(i,0,j)
			var clear := h.pos.is_equal_approx(h.constrain(h.pos))
			for e in h.foes:
				clear = clear and e.pos.is_equal_approx(h.constrain(e.pos))
			check(clear and h.data.arena.title == world.biomes[i].name,"legal spawns %d / %d" % [i,j])

func heavy(h: Hunt, dir: Vector2) -> void:
	h.aim = dir
	h.begin("spear",3,dir)
	h.age = int(h.spear.charge_ticks)
	h.attack_tick(false)

func lob(h: Hunt, p: Vector2) -> void:
	h.locked = h.pos.direction_to(p)
	h.kit.distance = h.pos.distance_to(p)
	h.kit.swing(h,h.spear.moves[0])
	for j in int(h.kit.ability.flight):
		h.kit.update_stones(h)

func combos() -> void:
	var h := arena(0,3)
	var pit: Vector2 = h.advanced.pits.front()
	h.enemy.pos = pit
	lob(h,pit)
	var life := h.enemy.hp
	h.kit.update_fire(h)
	check(h.kit.fires.size() == 1 and h.enemy.hp < life,"firestone ignites tar and burns occupant")
	h.pos = pit
	h.velocity = Vector2.RIGHT*325
	h.move_player(Vector2.RIGHT)
	check(h.velocity.x < h.player.speed,"tar slow")
	h = arena(0,3)
	lob(h,h.terrain.wall)
	check(h.terrain.opened,"firestone opens cracked wall")
	h = arena(0)
	h.pos = h.terrain.wall+Vector2.DOWN*132
	heavy(h,Vector2.DOWN)
	check(not h.terrain.opened,"wrong direction misses vault")
	heavy(h,Vector2.UP)
	check(h.terrain.opened,"charged strike opens vault")
	h = arena(1)
	for rock in h.terrain.rocks:
		h.pos = rock.pos+Vector2.LEFT*154
		heavy(h,Vector2.RIGHT)
		var hit: Dictionary = h.terrain.strikes.back()
		check(hit.kind == rock.kind and rock.used,"charge triggers "+rock.kind)
		h.enemy.pos = rock.pos
		h.enemy.hp = 210
		h.foes[1].pos = rock.pos+Vector2.RIGHT*(hit.radius+1)
		life = h.foes[1].hp
		h.ticks = hit.at-1
		h.terrain.advance(h)
		check(h.enemy.hp == 210,"warning deals no damage")
		h.ticks += 1
		h.terrain.advance(h)
		check(h.enemy.hp == 210-hit.damage and h.foes[1].hp == life,"fall respects radius "+rock.kind)
		heavy(h,Vector2.RIGHT)
		check(h.terrain.strikes.back().at == h.ticks,"spent rock stays spent")
	h = arena(2)
	h.pos = h.terrain.water[0]
	h.velocity = Vector2.RIGHT*325
	h.move_player(Vector2.RIGHT)
	check(h.velocity.x < h.player.speed,"rapids slow movement")
	h.foes[0].pos = h.terrain.water[0]
	h.foes[1].pos = h.terrain.water[1]
	life = h.foes[1].hp
	h.strike(1,Vector2.RIGHT,0,0.1,"Thrust")
	check(h.foes[1].hp == life,"no lightning without relic")
	h.data.storm = true
	h.strike(1,Vector2.RIGHT,0,0.1,"Thrust")
	check(h.foes[1].hp == life-34 and h.terrain.arcs.size() == 1,"storm conducts through water")
	h.ticks += 1
	h.foes[1].pos = Vector2(400,231)
	h.strike(1,Vector2.RIGHT,0,0.1,"Thrust")
	check(h.foes[1].hp == life-34,"dry enemies avoid arc")

func hazards() -> void:
	var h := arena(3)
	h.pos = h.center+h.bounds*Vector2(0.90,0)
	h.terrain.advance(h)
	check(h.hp == 100,"inside lava rim safe")
	h.pos += Vector2.RIGHT*22
	h.enemy.pos = h.pos
	var life := h.enemy.hp
	h.terrain.advance(h)
	check(h.hp == 86 and h.enemy.hp == life,"lava burns hunter and spares Cinderjaw")
	for stage in [3,4,5]:
		h = arena(stage)
		for trap in h.terrain.traps:
			h.ticks = trap.next
			h.terrain.advance(h)
			var hit: Dictionary = h.terrain.strikes.back()
			check(hit.kind == trap.kind and hit.at > h.ticks,"marked ground "+trap.kind)
			h.pos = hit.pos+Vector2.RIGHT*(hit.radius+2)
			h.enemy.pos = hit.pos
			life = h.enemy.hp
			h.hp = 100
			h.ticks = hit.at
			h.terrain.advance(h)
			check(h.hp == 100 and h.enemy.hp < life,"fixed footprint "+trap.kind)

func _initialize() -> void:
	base = read("hunt")
	base.ecology = read("ecology")
	base.frill = base.enemy
	kit = read("loadout")
	world = read("world")
	boss = read("sun_eater")
	paths()
	combos()
	hazards()
	print(checks," world checks, ",failed," failed")
	if not failed:
		print("M8_WORLD_OK")
	quit(1 if failed else 0)
