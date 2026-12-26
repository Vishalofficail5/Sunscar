extends SceneTree
var game
var checks := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func key(code: Key) -> void:
	for down in [true,false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		Input.flush_buffered_events()

func check(ok: bool, desc: String) -> void:
	checks += 1
	if ok:
		print("PASS ",desc)
	else:
		push_error(desc)
		failed += 1

func tick(n := 1) -> void:
	for i in n:
		game._physics_process(1.0/60.0)
	await process_frame

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var hud = game.get_node("HUD")
	var sound = game.get_node("Sound")
	var world = game.get_node("Oasis")
	key(KEY_LEFT)
	await tick()
	check(game.choice == game.roster.size()-1 and hud.cover.apex_selected,"left selects the Apex from initial menu")
	key(KEY_ENTER)
	await tick(50)
	check(game.intro > 0 and hud.apex.titles.visible and not hud.fight.visible,"title intro hides normal HUD")
	check(game.hunt.ticks == 0 and world.scale.x > 1.2,"intro camera moves without spending time")
	check(sound.music.playing and sound.music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD,"boss layer loops")
	key(KEY_ENTER)
	await tick()
	check(not game.intro and not game.started and game.hunt.ticks == 0,"intro skips without queuing attack")
	check(hud.apex.visible and not hud.theirs.visible and hud.apex.hp.text.contains("2250"),"boss bar replaces rival plate")
	key(KEY_ESCAPE)
	await tick()
	check(game.menu and not hud.apex.visible,"Escape returns to selector")
	hud.cover.training.grab_focus()
	key(KEY_ENTER)
	await tick()
	check(hud.cover.drills.visible and hud.cover.phase_buttons[0].has_focus(),"practice selection opens")
	key(KEY_ESCAPE)
	await tick()
	check(hud.cover.choices.visible and not hud.cover.drills.visible,"Escape backs out of practice menu")
	for phase in 3:
		hud.cover.training.grab_focus()
		key(KEY_ENTER)
		await tick()
		hud.cover.phase_buttons[phase].grab_focus()
		key(KEY_ENTER)
		await tick()
		var e = game.hunt.enemy
		check(e.apex.practice and e.apex.phase == phase and not game.intro and not game.started,"practice choice "+str(phase))
		key(KEY_Q)
		key(KEY_T)
		await tick(68)
		check(game.started and e.mode == "windup" and hud.apex.action.text != "","first warning appears "+str(phase))
		key(KEY_R)
		await tick()
		check(game.hunt.ticks == 0 and game.hunt.enemy.apex.phase == phase and not game.hunt.target_locked,"R preserves phase and clears lock")
		key(KEY_ESCAPE)
		await tick()
		check(game.menu and game.practice == -1,"practice exit")
	key(KEY_ENTER)
	await tick(165)
	check(not game.started and game.hunt.ticks == 0 and not game.intro,"natural intro completes without advancing fight")
	game.started = true
	var h = game.hunt
	var e = h.enemy
	for phase in [1,2]:
		e.hp = roundi(e.cfg.phases[phase].at*e.cfg.health)
		await tick()
		check(e.mode == "transition" and world.rival.state == "phase","transition pose "+str(phase))
		await tick(34)
		check(not hud.apex.action.text.is_empty(),"transition warning")
		await tick(35)
		check(e.apex.phase == phase and e.mode == "approach","phase advances")
	await tick(30)
	check(e.apex.spots.size() == 6 and "DODGE" in hud.apex.action.text,"black sun marks six hazards")
	await tick(55)
	check(e.apex.spots.is_empty(),"hazards resolve")
	e.hp = 1
	e.mode = "recover"
	e.left = 100
	h.pos = e.pos - Vector2(131,0)
	h.action = "idle"
	h.target_locked = true
	game.pressed.attack = true
	await tick(12)
	check(h.result == "Hunt complete" and not hud.end_box.visible and world.rival.state == "death","defeat held before result")
	await tick(70)
	check(hud.end_box.visible and hud.verdict.text == "APEX SLAIN" and not hud.apex.visible,"Apex result after collapse")
	key(KEY_R)
	await tick()
	check(game.intro > 0 and game.hunt.enemy.hp == 2250 and game.hunt.enemy.apex.fossils.is_empty(),"normal retry restores full boss")
	key(KEY_ESCAPE)
	await tick()
	key(KEY_RIGHT)
	await tick()
	key(KEY_ENTER)
	await tick()
	check(not game.hunt.enemy.apex and hud.theirs.visible and not hud.apex.visible,"return to ordinary hunt")
	game.queue_free()
	await process_frame
	OS.delay_msec(190)
	print(checks," boss scene checks, ",failed," failed")
	if not failed:
		print("M5_SCENE_OK")
	quit(1 if failed else 0)
