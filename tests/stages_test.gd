extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.enable_stages()
	g.home()
	g.reset()
	assert(g.hunt.enemy.cfg.id == "dusk_talon")
	assert(g.hunt.enemy.cfg.health < 1400 and g.hunt.aim.x > 0.5 and g.hunt.materials == 2)
	g.hunt.hp = 0
	g.hunt.step({})
	g.next_hunt()
	assert(g.hunt.hp == 100 and g.hunt.materials == 2)
	g.hunt.materials = 0
	g.hunt.enemy.hp = 0
	g.hunt.step({})
	g.next_hunt()
	var h = g.hunt
	assert(h.materials == 3)
	var p = h.data.path
	assert(h.foes.size()==5)
	var origin = h.pos
	var old = h.enemy.pos
	h.step({})
	assert(h.enemy.pos != old)
	h.pos = h.enemy.pos-Vector2(295,0)
	for i in 135:
		h.step({})
	assert(h.hp < 100)
	h.hp = 0
	h.step({})
	g.next_hunt()
	h = g.hunt
	assert(h.pos == origin)
	for e in h.foes:
		h.enemy = e
		h.strike(99,Vector2.RIGHT,0,0.1,"Thrust")
		assert(e.hp > 0)
		h.strike(99,Vector2.RIGHT,0,0.1,"Thrust")
		h.step({})
	assert(h.materials == 3 and not h.result)
	h.hp = 30
	h.step({"heal":true})
	for i in 46:
		h.step({})
	assert(h.hp == 30 and h.materials == 2)
	h.step({})
	assert(h.hp == 30 + roundi(h.player.health * 0.35) and h.materials == 2)
	var healed_once: int = h.hp
	h.step({"heal":true})
	h.receive(10,Vector2.RIGHT,false)
	assert(h.hp == healed_once - 10 and h.healing)
	for i in 47:
		h.step({})
	assert(h.hp == healed_once - 10 + roundi(h.player.health * 0.35) and h.materials == 1)
	h.hp = 35
	h.pos = h.Stages.position(p,p.falls)
	h.step({})
	assert(h.hp == mini(int(h.player.health), 35 + roundi(h.player.health * p.restore)))
	h.hp = 40
	h.step({})
	assert(h.hp == 40)
	g.render()
	await process_frame
	await process_frame
	if "--pass-preview" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://qa/pass.png")
	h.pos = h.Stages.position(p,p.shrine)
	h.step({})
	assert(h.saved and int(h.player.health) == 125 and h.hp == int(h.player.health))
	g.render()
	await process_frame
	await process_frame
	if "--pass-preview" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://qa/pass-gate.png")
	h.pos = h.Stages.position(p,p.gate)
	h.step({})
	g.next_hunt()
	assert(g.hunt.enemy.cfg.id == "bone_bellower" and g.hunt.materials == 2)
	assert(g.hunt.enemy.cfg.health > 1800 and g.hunt.boons != null and g.hunt.boons.has("flame_edge"))
	g.hunt.hp = 0
	g.hunt.step({})
	g.next_hunt()
	h = g.hunt
	assert(h.pos == h.Stages.position(p,p.shrine) and not h.wet and not h.materials)
	assert(h.foes.all(func(e): return e.hp > 0))
	assert(not g.get_node("HUD").cover.quarry.visible)
	var order = g.stages.cfg.bosses
	assert(order.size() == 11)
	for i in range(1,order.size()):
		h = g.hunt
		assert(h.data.has("path") and h.foes.size()==5)
		p = h.data.path
		check_runner(h)
		assert(p.name == g.stages.cfg.passes[order[i]].name)
		for point in [p.start,p.falls,p.shrine,p.gate]+p.spawns:
			var pos = h.Stages.position(p,point)
			assert(h.constrain(pos).is_equal_approx(pos))
		g.render()
		await process_frame
		h.pos = h.Stages.position(p,p.falls)
		h.hp = 30
		h.step({})
		assert(h.wet and h.hp == mini(int(h.player.health), 30 + roundi(h.player.health * p.restore)))
		h.pos = h.Stages.position(p,p.start)
		if i > 1:
			assert(not h.saved and h.pos == h.Stages.position(p,p.start))
		h.pos = h.Stages.position(p,p.shrine)
		h.step({})
		assert(h.saved)
		h.pos = h.Stages.position(p,p.gate)
		h.step({})
		g.next_hunt()
		h = g.hunt
		assert(h.enemy.cfg.id == order[i] and h.data.finale == (i == order.size()-1))
		g.intro = 0
		h.step({})
		g.render()
		await process_frame
		h.enemy.hp = 0
		h.step({})
		g.render()
		g.next_hunt()
	assert(g.menu and g.stages.index == 0)
	var save_file := "user://_test_route.json"
	var st_a = preload("res://simulation/stages.gd").new()
	st_a.bind_save(save_file)
	st_a.index = 3
	st_a.on_path = true
	st_a.checkpoint = true
	st_a.stock = 2
	st_a.life = 77
	st_a.bonus_hp = 75
	st_a.teeth = 4
	st_a.weapon_levels = {"spear": 2}
	st_a.save_state()
	var st_b = preload("res://simulation/stages.gd").new()
	st_b.bind_save(save_file)
	assert(st_b.index == 3 and st_b.on_path and st_b.checkpoint and st_b.stock == 2 and st_b.life == 77)
	assert(st_b.bonus_hp == 75 and st_b.teeth == 4 and st_b.weapon_level("spear") == 2)
	st_b.index = order.size()
	st_b.save_state()
	assert(not FileAccess.file_exists(save_file))
	print("PASS_OK")
	quit()

func check_runner(source) -> void:
	var h = preload("res://simulation/hunt.gd").new(source.data,8721)
	h.foes.resize(1)
	var e = h.enemy
	var moves := {}
	var hurt := false
	var p = h.data.path
	assert(e.cfg.crest == p.theme)
	for tick in 540:
		if e.mode == "approach":
			h.pos = h.constrain(e.pos+Vector2(91,0))
		h.hp = 100
		h.step({})
		if e.release_tick == h.ticks:
			moves[e.pattern_index] = true
		hurt = hurt or h.hp < 100
		if hurt and moves.size() == e.cfg.pattern.size():
			break
	assert(hurt and moves.size() == e.cfg.pattern.size(),e.cfg.name)
	e.mode = "approach"
	for i in 3:
		h.strike(19,Vector2.RIGHT,0,0.1,"Thrust")
		if i == 0:
			assert(e.hp > 0)
	h.step({})
	assert(e.hp == 0 and h.materials == 1,e.cfg.name)
