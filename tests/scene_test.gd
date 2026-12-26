extends SceneTree
var game
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		push_error("FAIL " + description)
		failures += 1
	else:
		print("PASS ", description)

func button(index: MouseButton, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = index
	click.pressed = down
	click.position = Vector2(1050,450)
	Input.parse_input_event(click)
	Input.flush_buffered_events()

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tick(n := 1) -> void:
	for i in n:
		game._physics_process(1.0/60)
	await process_frame

func run_checks() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	check(not game.started and game.hunt.ticks == 0, "idle on launch")
	var cover = game.get_node("HUD").cover
	check(game.menu and cover.visible and cover.start.has_focus(), "menu opens with keyboard focus")
	key(KEY_D,true)
	await tick(4)
	key(KEY_D,false)
	check(game.hunt.ticks == 0 and not game.started, "menu blocks combat")
	cover.controls.grab_focus()
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	await tick()
	check(cover.guide.visible and cover.back.has_focus(), "controls open by keyboard")
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	await tick()
	check(not cover.guide.visible and cover.controls.has_focus(), "escape returns to menu")
	cover.start.grab_focus()
	key(KEY_ENTER,true)
	key(KEY_ENTER,false)
	await tick()
	check(not game.menu and not game.started, "enter starts without spending a tick")
	var start: Vector2 = game.hunt.pos
	var enemy_start: Vector2 = game.hunt.enemy.pos
	key(KEY_Q,true)
	key(KEY_Q,false)
	await tick()
	check(game.hunt.target_locked and not game.started and game.hunt.ticks == 0, "Q locks without starting combat")
	game.hunt.enemy.pos = start + Vector2(-150,86)
	await tick()
	check(game.hunt.aim.is_equal_approx(start.direction_to(game.hunt.enemy.pos)), "lock follows moving enemy")
	check(game.get_node("HUD").lock_status.text.contains("LOCKED"), "HUD confirms target lock")
	key(KEY_Q,true)
	key(KEY_Q,false)
	var cursor: Vector2 = game.get_node("Oasis").ground_mouse()
	await tick()
	check(not game.hunt.target_locked and game.hunt.aim.is_equal_approx(start.direction_to(cursor)), "Q restores mouse aim")
	game.hunt.enemy.pos = enemy_start
	key(KEY_Q,true)
	key(KEY_Q,false)
	button(MOUSE_BUTTON_LEFT,true)
	await tick(10)
	var before_release: Vector2 = game.hunt.pos.direction_to(game.hunt.enemy.pos)
	check(game.hunt.locked.dot(before_release) > 0.99,"charge tracks enemy during lock")
	button(MOUSE_BUTTON_LEFT,false)
	game.reset()
	key(KEY_D, true)
	await tick(6)
	key(KEY_D, false)
	check(game.hunt.pos.x > start.x and game.started, "physical D starts hunt and moves")
	button(MOUSE_BUTTON_LEFT, true)
	await tick(30)
	check(game.hunt.action == "spear" and game.hunt.age >= 28, "hold Mouse1 to charge")
	button(MOUSE_BUTTON_LEFT, false)
	await tick()
	check(game.hunt.last_move.name == "Charged thrust", "release Mouse1")
	key(KEY_SPACE,true)
	await tick()
	key(KEY_SPACE,false)
	check(game.hunt.action == "dodge", "Space dodges")
	await tick(15)
	button(MOUSE_BUTTON_RIGHT,true)
	button(MOUSE_BUTTON_RIGHT,false)
	await tick()
	check(game.hunt.action == "spin", "Mouse2 spins")
	check(game.get_node("HUD").mine.value == game.hunt.hp, "HUD matches simulation")
	var e = game.hunt.enemy
	e.mode = "bite"
	e.left = 30
	e.target = game.hunt.pos
	await tick()
	e.mode = "spit"
	e.left = 22
	await tick(2)
	await tick(21)
	check(e.shot, "projectile created through game scene")
	key(KEY_Q,true)
	key(KEY_Q,false)
	game.hunt.hp = 0
	await tick()
	check(game.get_node("HUD").end_box.visible, "loss panel visible")
	key(KEY_R,true)
	key(KEY_R,false)
	await tick()
	check(not game.started and game.hunt.hp == 100 and not game.hunt.enemy.shot, "R restores encounter")
	check(not game.hunt.target_locked, "retry resets target lock")
	var ui = game.get_node("HUD")
	check(ui.hint.get_minimum_size().x <= 600 and ui.time.get_minimum_size().x <= 220, "basic HUD label width")
	print(checks, " scene checks, ", failures, " failed")
	if not failures:
		print("M1_SCENE_OK")
	# The audio driver drains commands on its own wall clock, even under --fixed-fps.
	OS.delay_msec(120)
	await process_frame
	game.queue_free()
	await process_frame
	quit(1 if failures else 0)
