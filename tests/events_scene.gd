extends SceneTree
var game
var count := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	count += 1
	if ok:
		print("PASS ",label)
	else:
		failed += 1
		push_error(label)

func key(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await process_frame

func click(btn: Button) -> void:
	var mouse := InputEventMouseMotion.new()
	mouse.position = root.get_final_transform()*btn.get_global_rect().get_center()
	root.push_input(mouse)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = mouse.position
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e)
	await process_frame

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var ui = game.get_node("HUD")
	var chart = game.chart
	var p = chart.panel
	var r = chart.route
	await click(ui.cover.world_button)
	check(chart.visit_event.visible and chart.go.has_focus(),"events optional on map")
	await key(KEY_V)
	check(p.visible and p.buttons[0].has_focus() and not chart.go.visible,"keyboard opens isolated list")
	await key(KEY_ENTER)
	check(p.submit.has_focus() and not r.events.active,"confirmation before spending")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	check(chart.go.visible and not p.visible and not r.events.spent,"cancel leaves event open")
	await click(chart.visit_event)
	await click(p.buttons[0])
	await click(p.submit)
	check(game.travelling and game.hunt.challenge.cfg.fight == "bonfire" and ui.objective.visible,"mouse starts event")
	game.started = true
	await key(KEY_ESCAPE)
	game._physics_process(1.0/60)
	check(chart.paused and game.hunt.ticks == 0 and not chart.visit_event.visible,"event pause freezes clock")
	await key(KEY_ESCAPE)
	var h = game.hunt
	h.ticks = 1079
	game._physics_process(1.0/60)
	check(ui.end_box.visible and ui.verdict.text == "EVENT COMPLETE" and r.events.amber == 3,"settlement reaches result screen")
	await key(KEY_R)
	check(not chart.visit_event.visible and r.choices.is_empty() and not r.ended,"no replay or skipped hunt")
	await key(KEY_ENTER)
	check(not game.hunt.challenge and not ui.objective.visible,"ordinary hunt unaffected")
	game.started = true
	for actor in game.hunt.foes:
		actor.hp = 0
	game._physics_process(1.0/60)
	await key(KEY_R)
	check(r.choices.size() == 1 and r.events.amber == 5 and r.events.teeth == 2,"trail income")
	await key(KEY_V)
	await key(KEY_RIGHT)
	check(p.rooms[p.tab].id == "orchard","switch events")
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	check(not p.visible and r.hp == 86 and r.events.amber == 9 and chart.visit_event.visible,"offering applies once")
	await key(KEY_V)
	check(p.rooms.size() == 1 and p.rooms[0].id == "canyon","only unused event remains")
	await key(KEY_ESCAPE)
	r.choices.resize(3)
	r.relics.assign(["scout","storm"])
	chart.refresh()
	await key(KEY_V)
	await key(KEY_RIGHT)
	check(p.buttons[1].disabled and p.buttons[3].disabled,"disabled purge and unaffordable shortcut")
	await key(KEY_T)
	check(p.selected() == "storm" and p.target.has_focus(),"keyboard changes target")
	await click(p.buttons[0])
	await click(p.submit)
	check(r.events.upgrades.has("storm") and r.events.teeth == 1 and r.events.amber == 6,"carver buys selected upgrade")
	await key(KEY_V)
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	check(game.intro > 0 and game.hunt.data.arena.seconds == 35,"ambush introduction keeps short timer")
	await key(KEY_ENTER)
	game.started = true
	game.hunt.enemy.hp = 1800
	game._physics_process(1.0/60)
	check(ui.verdict.text == "APEX DRIVEN OFF" and not r.ended,"ambush avoids death sequence")
	await key(KEY_R)
	await key(KEY_N)
	await key(KEY_ENTER)
	check(chart.route != r and not chart.route.events.spent and not chart.route.events.amber,"new trail resets ledger")
	game.queue_free()
	await process_frame
	OS.delay_msec(210)
	print(count," event scene checks, ",failed," failed")
	if not failed:
		print("M9_SCENE_OK")
	quit(1 if failed else 0)
