extends SceneTree
var game
var checks := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS ",message)
	else:
		failed += 1
		push_error(message)

func key(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var hud = game.get_node("HUD")
	var world = game.get_node("Oasis")
	for i in 4:
		key(KEY_RIGHT)
	for index in 3:
		if index:
			key(KEY_RIGHT)
		await process_frame
		var room = game.config.ecology.encounters[index]
		check(hud.cover.quarry.title.text == room.name.to_upper(),"menu "+room.name)
		check(hud.cover.quarry.advice.size.x <= 622,"advice fits "+room.name)
		game.reset()
		var h = game.hunt
		check(world.pack.tracks.size() == room.members.size() and not game.started,"individual tracks "+room.name)
		key(KEY_TAB)
		check(h.target_locked and h.enemy == h.foes[1] and hud.theirs.title == h.enemy.cfg.name,"Tab follows actor "+room.name)
		key(KEY_Q)
		check(not h.target_locked,"unlock "+room.name)
		game.started = true
		h.grace = 1000
		for t in 340:
			h.step({})
			game.render()
			if t%20 == 0:
				await process_frame
		check(world.scale == Vector2.ONE and world.position == Vector2.ZERO,"whole arena "+room.name)
		if room.get("late",false):
			check(world.pack.tracks.size() == 3 and world.pack.tracks[h.foes[2]].row == 1,"Rival Hunter tracked after invasion")
			h.enemy = h.foes[2]
			game.render()
			await process_frame
			check(hud.theirs.pose == 1 and hud.theirs.sheet == world.art.cast,"corrupted hunter portrait")
			h.foes[0].hp = 0
			h.step({})
			game.render()
			await process_frame
			check(not h.ecology.blasts.is_empty() and not h.result,"blast warning keeps arena live")
		game.reset()
		check(game.hunt.foes.size() == room.members.size() and not game.hunt.target_locked and game.hunt.ecology.trails.is_empty(),"clean retry "+room.name)
		key(KEY_ESCAPE)
		check(game.menu and hud.cover.visible,"escape returns "+room.name)
	game.queue_free()
	await process_frame
	print(checks," pack scene checks, ",failed," failed")
	if not failed:
		print("M7_PACK_OK")
	quit(1 if failed else 0)
