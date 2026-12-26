extends SceneTree
var game
var failures := 0
var total := 0

func check(ok: bool, title: String) -> void:
	total += 1
	if not ok:
		failures += 1
		push_error(title)
	else:
		print("PASS ",title)

func _initialize() -> void:
	call_deferred("run")

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func exercise(h, course) -> Dictionary:
	var input := {"aim":h.pos.direction_to(h.enemy.pos)}
	var e = h.enemy
	match course.lesson.id:
		"move":
			input.move = Vector2.UP
		"combo":
			input.attack = h.action=="idle" or (h.action=="recover" and h.age==h.duration-3)
		"charge":
			input.attack = h.ticks==0
			input.held = h.ticks <= h.spear.charge_ticks
		"dodge":
			input.dodge = e.mode=="bite" and e.left==4
			input.move = Vector2.UP if input.dodge else Vector2.ZERO
		"parry":
			input.spin = e.mode=="bite" and e.left==4
		"counter":
			input.attack = h.counter_left > 0
		"reflect":
			input.spin = e.shot and not e.returned and e.orb.distance_to(h.pos)<60
		"stone":
			input.spin = h.ticks==1
	return input

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var ui = game.get_node("HUD")
	game.suspended = false
	ui.cover.training.grab_focus()
	key(KEY_ENTER)
	await process_frame
	check(not game.menu and game.course != null and game.hunt.training,"menu opens training")
	if not game.course:
		quit(1)
		return
	game._physics_process(1.0/60)
	check(ui.instructions.visible and game.hunt.ticks==1,"training instructions visible")
	key(KEY_R)
	check(game.hunt.ticks==0 and game.course.index==0,"retry restores current lesson")
	key(KEY_ESCAPE)
	check(game.menu and game.course==null,"escape leaves training")
	game.start_training()
	game.practice_stage(4)
	var previous = game.hunt
	for i in 210:
		game._physics_process(1.0/60)
		if game.hunt != previous:
			break
	check(game.hunt != previous and game.course.lesson.id=="parry","missed bite repeats lesson")
	game.start_training()
	var sequence := []
	var fit := true
	var carried := false
	var counter_fight
	var armed := false
	for frame in 1800:
		var h = game.hunt
		var course = game.course
		var id: String = course.lesson.id
		if h.result:
			break
		if not id in sequence:
			sequence.append(id)
			if id=="parry":
				counter_fight = h
			if id=="counter":
				carried = counter_fight==h and h.counter_left>0
			await process_frame
		if course.thrown:
			armed = true
		var command := exercise(h,course) if course.next<0 else {}
		h.advance(command)
		h.cues.clear()
		game.hunt = course.update(h)
		game.render()
		fit = fit and ui.instruction.get_minimum_size().x <= 728
		if frame%12==0:
			await process_frame
	check(sequence==["move","combo","charge","dodge","parry","counter","reflect","stone"], "all eight lessons in order")
	check(carried,"counter retains actual parry and enemy")
	check(armed and game.hunt.result=="Training complete","aimed firestone finishes tutorial")
	check(ui.end_box.visible and ui.retry.caption=="BEGIN HUNT","completion offers real hunt")
	check(fit,"lesson labels fit virtual instruction area")
	ui.retry.grab_focus()
	key(KEY_ENTER)
	await process_frame
	check(not game.menu and not game.course and not game.hunt.training and not game.started and game.hunt.hp==100,"normal hunt starts clean")
	game.get_node("Sound").silence()
	OS.delay_msec(130)
	game.queue_free()
	await process_frame
	print(total," lesson checks, ",failures," failed")
	if failures==0:
		print("M3_TRAINING_OK")
	quit(1 if failures else 0)
