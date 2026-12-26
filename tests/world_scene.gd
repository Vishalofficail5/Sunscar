extends SceneTree
var game
var checks := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	checks += 1
	if ok:
		print("PASS ",detail)
	else:
		failed += 1
		push_error(detail)

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await process_frame

func click(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = root.get_final_transform()*p
	root.push_input(m)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = m.position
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
	var board = game.chart
	await click(ui.cover.world_button.get_global_rect().get_center())
	check(board.visible and board.go.has_focus(),"mouse opens trail")
	await key(KEY_DOWN)
	check(board.lane == 1 and game.choice == 0,"map navigation isolated")
	await click(board.painter.node(board,0,0))
	check(board.lane == 0,"pointer selects node")
	await key(KEY_ENTER)
	check(game.travelling and not board.visible and game.hunt.terrain != null,"keyboard enters hunt")
	await key(KEY_ESCAPE)
	var time: int = game.hunt.ticks
	game._physics_process(1.0/60)
	check(board.visible and board.paused and game.hunt.ticks == time,"Escape freezes room")
	await key(KEY_ESCAPE)
	check(not board.visible and game.travelling,"Escape resumes room")
	var r = board.route
	var h = game.hunt
	h.terrain.opened = true
	h.hp = 76
	game.started = true
	for e in h.foes:
		e.hp = 0
	game._physics_process(1.0/60)
	check(r.choices.size() == 1 and ui.end_box.visible and ui.retry.caption == "WORLD MAP","victory advances once")
	await key(KEY_R)
	check(board.visible and board.secrets.storm.visible and board.secrets.scout.visible,"both secrets available")
	await click(board.secrets.storm.get_global_rect().get_center())
	check(board.room == "storm","enter chamber")
	await key(KEY_ENTER)
	check(r.relics == ["storm"] and not board.secrets.storm.visible,"claim chamber relic once")
	await key(KEY_N)
	check(board.confirm == "new" and r.turn == 2,"reroll asks before dropping progress")
	await key(KEY_ESCAPE)
	check(not board.confirm and r.choices.size() == 1,"cancel reroll")
	await click(board.back.get_global_rect().get_center())
	check(game.menu and ui.cover.visible and not board.visible,"map to home")
	ui.cover.world_button.grab_focus()
	await key(KEY_ENTER)
	check(board.visible and board.route == r,"return to map keeps session")
	await click(board.go.get_global_rect().get_center())
	check(game.hunt.hp == 76 and game.hunt.data.storm and ui.region_name.text == "RIBFALL GORGE","health, map relic and biome HUD")
	await key(KEY_ESCAPE)
	await click(board.back.get_global_rect().get_center())
	check(board.confirm == "retreat" and not r.ended,"confirmation protects retreat")
	await click(board.back.get_global_rect().get_center())
	check(r.ended and not r.won and board.visible and not board.paused,"retreat ends trail")
	await key(KEY_ENTER)
	check(board.route.seed_id == r.seed_id and board.route.choices.is_empty() and board.route.hp == 100,"retry same seed")
	await key(KEY_N)
	check(board.route.seed_id != r.seed_id,"different seed")
	for i in range(2,7):
		board.route.choices.resize(i)
		game.enter_region(0)
		game.started = true
		game.intro = 0
		for t in 146:
			game.hunt.step({})
			game.render()
			if t%40 == 0:
				await process_frame
		check(game.hunt.data.region.art == r.stages[i].art and ui.region_name.text == r.stages[i].name.to_upper(),"stage rendered "+str(i))
		game.abandon()
		board.restart(false)
	game.queue_free()
	await process_frame
	# Allow the audio driver's final batch to release the Apex stream.
	OS.delay_msec(190)
	print(checks," trail scene checks, ",failed," failed")
	if not failed:
		print("M8_SCENE_OK")
	quit(1 if failed else 0)
