extends SceneTree
var game
var errors := 0
var count := 0

func _initialize() -> void:
	call_deferred("review")

func check(ok: bool, label: String) -> void:
	count += 1
	if ok:
		print("PASS ",label)
	else:
		errors += 1
		push_error(label)

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func tick(n := 1) -> void:
	for i in n:
		game._physics_process(1.0/60)
	await process_frame

func review() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var ui = game.get_node("HUD")
	var arena = game.get_node("Oasis")
	var selector = ui.cover.quarry
	for i in [1,2,3]:
		key(KEY_RIGHT)
		await tick()
		check(game.choice == i and game.menu and selector.title.text == game.config.rivals[i-1].name.to_upper(),"keyboard selection "+str(i))
		key(KEY_ENTER)
		await tick()
		var h = game.hunt
		check(not game.menu and not game.started and ui.theirs.maximum == h.enemy.hp and ui.theirs.title == h.enemy.cfg.name and arena.rival.row == i+4,"opponent art and HUD "+str(i))
		game.started = true
		h.pos = h.center
		h.enemy.pos = h.center+Vector2.RIGHT*137
		h.enemy.left = 1
		await tick()
		check(h.enemy.mode == "windup" and arena.rival.state == "anticipation","warning drawn "+str(i))
		await tick(h.enemy.left)
		await tick(5)
		game.reset()
		check(game.hunt.enemy.cfg.pose == i+4 and not game.started,"retry keeps choice "+str(i))
		game.home()
		await tick()
	for room in game.config.ecology.encounters + game.chart.route.cfg.apexes.values():
		selector.get_child(-1).pressed.emit()
	selector.get_child(-1).pressed.emit()
	await tick()
	check(game.choice == game.roster.size()-1 and game.hunt.enemy.apex != null,"selector reaches apex by button")
	selector.get_child(-1).pressed.emit()
	await tick()
	check(game.choice == 0,"selector wraps by button")
	game.reset()
	var h = game.hunt
	h.pos = Vector2(1140,40)
	h.enemy.pos = Vector2(1300,40)
	h.enemy.left = 5000
	key(KEY_Q)
	key(KEY_T)
	await tick(42)
	check(h.advanced.weapon == "pinned" and ui.prompt.visible and ui.prompt.text.contains("RIP OUT"),"throw key reaches pin and prompt")
	var field = arena.field
	check(field.broken.size() == 1,"pin leaves broken bone barricade")
	var n: int = field.scars.size()
	check(n > 0,"pin leaves persistent scars")
	await tick(8)
	check(field.scars.size() == n,"scars survive hitstop")
	key(KEY_SPACE)
	await tick(16)
	check(h.advanced.weapon == "held" and h.enemy.hp == 234,"Space rips out embedded spear")
	h.advanced.fury = 100
	key(KEY_F)
	await tick(9)
	check(h.advanced.burst > 0 and ui.skills.fury.text.contains("FURY"),"Fury binding and HUD")
	h.advanced.drain(h,500)
	await tick(2)
	check(ui.prompt.visible and "EXECUTE" in ui.prompt.text,"takedown prompt")
	key(KEY_E)
	await tick(3)
	check(h.action == "execute" and arena.hero.state == "execution","execution binding and pose")
	await tick(16)
	check(h.result == "Hunt complete" and ui.end_box.visible,"execution ends encounter")
	game.reset()
	check(arena.field.scars.is_empty() and arena.field.prints.is_empty() and arena.field.broken.is_empty(),"arena clears on retry")
	h = game.hunt
	h.enemy.mode = "practice"
	for i in 710:
		h.step({"move": Vector2.RIGHT if i%60 < 30 else Vector2.LEFT})
		game.render()
	check(arena.field.prints.size() > 50 and arena.field.prints.size() <= 192,"footprints persist with bounded storage")
	game.start_training()
	key(KEY_T)
	key(KEY_E)
	await tick()
	check(not ui.skills.visible and game.hunt.advanced.weapon == "held" and game.hunt.action == "idle","training remains isolated")
	game.queue_free()
	await process_frame
	OS.delay_msec(100)
	print(count," advanced scene checks, ",errors," failed")
	if not errors:
		print("M4_SCENE_OK")
	quit(1 if errors else 0)
