extends SceneTree
var game
var tests := 0
var bad := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	tests += 1
	if ok:
		print("PASS ",label)
	else:
		push_error(label)
		bad += 1

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await process_frame

func click(button: Button) -> void:
	var pos := root.get_final_transform()*button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event)
	await process_frame

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var ui = game.get_node("HUD")
	var world = game.get_node("Oasis")
	var panel = game.loadout
	var state = game.equipment
	check(state.path.is_empty(),"tests never change player progression")
	ui.cover.outfitter.grab_focus()
	await key(KEY_ENTER)
	check(panel.visible and panel.tiles[0].has_focus(),"keyboard opens Loadout with equipped weapon focused")
	await key(KEY_RIGHT)
	await key(KEY_ENTER)
	check(panel.w == 0 and game.choice == 0,"locked weapon cannot be equipped with Enter")
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(panel.s == 1,"keyboard selects Riptide")
	await key(KEY_ESCAPE)
	check(game.menu and not panel.visible and state.weapon == 0 and state.style == 0,"Escape cancels staged loadout")
	await click(ui.cover.outfitter)
	check(state.weapon_available(0) and not state.weapon_available(1) and not state.weapon_available(4),"only spear unlocked at start")
	await click(panel.tiles[1])
	check(panel.w == 0 and panel.weapon_tip.text.contains("Dusk Talon"),"locked weapon explains requirement")
	for wid in state.unlocked_weapons:
		state.unlocked_weapons[wid] = true
	panel.refresh()
	await click(panel.tiles[7])
	check(panel.s == 0 and panel.style_tip.text.contains("Parry"),"locked style explains requirement")
	await click(panel.tiles[3])
	await click(panel.tiles[6])
	await click(panel.confirm)
	check(game.menu and ui.cover.start.has_focus() and state.weapon == 3 and state.style == 1,"mouse equips sling and Riptide")
	await key(KEY_ENTER)
	var h = game.hunt
	check(not game.menu and h.kit.weapon.id == "sling" and h.kit.style.id == "riptide","entered hunt has equipped kit")
	await key(KEY_T)
	game._physics_process(1.0/60.0)
	check(not game.started,"no spear throw with staff")
	await key(KEY_Q)
	h.enemy.pos = h.pos+Vector2.RIGHT*270
	h.enemy.mode = "recover"
	h.enemy.left = 600
	game.pressed.attack = true
	for i in 9:
		game._physics_process(1.0/60.0)
	check(h.kit.stones.size()==1 and h.kit.stones[0].target.is_equal_approx(h.enemy.pos),"Q locks firestone landing point")
	for i in 22:
		game._physics_process(1.0/60.0)
	check(h.enemy.hp == 345 - int(state.catalog.weapons[3].timing.moves[0].damage),"delayed staff projectile hit through scene")
	game.reset()
	check(game.hunt.kit.stones.is_empty() and game.hunt.kit.weapon.id == "sling","retry keeps choices and clears projectiles")
	game.start_training()
	check(game.hunt.kit.weapon.is_empty() and game.hunt.spear == game.config.spear,"spear tutorial remains isolated")
	game.home()
	game.select_enemy(-1)
	game.start_practice(2)
	game.hunt.mark("parry")
	game.hunt.result = "Hunt complete"
	state.observe(game.hunt)
	check(not state.available(2) and not state.available(3) and game.hunt.kit.weapon.id=="sling","practice equips kit without granting unlocks")
	game.home()
	game.select_enemy(1)
	game.reset()
	game.hunt.enemy.mode = "bite"
	game.hunt.enemy.left = 1
	game.hunt.enemy.target = game.hunt.pos
	game.pressed.spin = true
	game._physics_process(1.0/60)
	check(state.available(2),"melee parry earns Stonehide")
	game.hunt.enemy.hp = 0
	for i in 14:
		game._physics_process(1.0/60.0)
	check(state.available(3) and ui.earned.text.contains("Emberbrand"),"winning confirms unlock")
	game.home()
	await click(ui.cover.outfitter)
	check(not panel.tiles[7].sealed and not panel.tiles[8].sealed,"menu reflects both earned styles")
	panel.commit()
	var tips := {}
	var poses := {}
	for w in 5:
		for s in 4:
			state.choose(w,s)
			game.reset()
			var duel = game.hunt
			duel.enemy.mode = "recover"
			duel.enemy.left = 500
			duel.enemy.pos = duel.pos+Vector2.RIGHT*125
			duel.target_locked = true
			duel.step({"aim":Vector2.RIGHT})
			game.render()
			tips[world.hero.tip] = true
			poses[[world.hero.row,world.hero.col,world.hero.lean]] = true
			for n in int(duel.spear.charge_ticks)+1:
				duel.step({"attack":n==0,"held":n<duel.spear.charge_ticks,"aim":Vector2.RIGHT})
				game.render()
			await process_frame
			check(duel.kit.weapon == state.catalog.weapons[w] and duel.kit.style == state.catalog.styles[s] and
				duel.markers.has("swing") and world.hero.contact and duel.kit.weapon.cue in duel.cues,
				"charged contact, pose and sound for "+duel.kit.weapon.id+" / "+duel.kit.style.id)
			for n in 40:
				duel.step({"dodge":n==4,"spin":n==19,"move":Vector2.UP})
				game.render()
				if n in [6,18,25]:
					await process_frame
	check(tips.size()==5 and poses.size()==5,"distinct idle stances and weapon endpoints")
	game.queue_free()
	await process_frame
	OS.delay_msec(160)
	print(tests," loadout checks, ",bad," failed")
	if not bad:
		print("M6_LOADOUT_OK")
	quit(1 if bad else 0)
