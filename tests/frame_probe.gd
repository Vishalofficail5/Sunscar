extends SceneTree
## Optional real-renderer probe. The offline logic suite never starts a display.
var game
var canyon := "--canyon" in OS.get_cmdline_user_args()
var world := canyon or "--world" in OS.get_cmdline_user_args()
var apex := "--apex" in OS.get_cmdline_user_args()
var frames: Array[float] = []
var last := 0
var calls := 0.0

func _initialize() -> void:
	call_deferred("measure")

func trail_probe() -> void:
	game.chart.restart(false)
	if canyon:
		game.chart.route.choices.resize(1)
		game.chart.route.events.choose(game.chart.route,"canyon",0)
	else:
		game.chart.route.choices.resize(4)
		game.chart.route.elite = Vector2i(4,0)
	if "--builds" in OS.get_cmdline_user_args():
		game.chart.route.relics.assign(["fire","sky","river","mountain","coal","fork"])
	game.enter_region(0)

func play_tick() -> void:
	if game.hunt.result:
		if world:
			game.chart.route.ended = true
			trail_probe()
		else:
			game.reset()
		game.intro = 0
		game.started = true
	var h = game.hunt
	var offset: Vector2 = h.enemy.pos - h.pos
	var lateral := offset.normalized().orthogonal()
	var move := offset.normalized() if offset.length()>125 else lateral
	var danger: bool = h.enemy.mode == "bite" and h.enemy.left < 5
	h.advance({"aim":offset.normalized(),"move":move,"spin":danger,
		"attack":h.ticks%16==0,"dodge":h.ticks%123==61})
	h.cues.clear()
	game.render()

func measure() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var args := OS.get_cmdline_user_args()
	game.options.values.quality = 0 if "--low" in args else (1 if "--medium" in args else 2)
	game.options.apply()
	print("QUALITY ",game.options.values.quality)
	if "--sling" in OS.get_cmdline_user_args():
		game.equipment.choose(3,0)
		game.new_hunt()
	if apex:
		var slot := -1
		for flag in ["--gate","--mire","--wing","--blight","--titan","--dusk","--bellower","--brine","--kiln"]:
			if flag in OS.get_cmdline_user_args():
				slot = {"--gate":-2,"--mire":-3,"--wing":-4,"--blight":-5,"--titan":-6,"--dusk":-7,"--bellower":-8,"--brine":-9,"--kiln":-10}[flag]
		if "--regent" in OS.get_cmdline_user_args():
			game.unlock_regent()
			slot = 1
		game.select_enemy(slot)
	elif "--pack" in OS.get_cmdline_user_args():
		game.select_enemy(5)
	print("PROBE ",DisplayServer.window_get_size()," ",RenderingServer.get_video_adapter_name())
	for phase in ["menu","fight"]:
		if phase == "fight":
			if world:
				trail_probe()
			elif apex:
				game.start_practice(2)
			else:
				game.reset()
			game.started = true
			physics_frame.connect(play_tick)
		else:
			physics_frame.connect(game.render)
		frames.clear()
		calls = 0
		var count := 150 if phase == "menu" else 420
		for i in count+45:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			if i >= 45:
				frames.append((now-last)/1000.0)
				calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			last = now
		frames.sort()
		print("%s n=%d fps=%.1f median=%.2fms p95=%.2fms max=%.1fms calls=%.0f" %
			[phase,count,1000.0*count/frames.reduce(func(a,b): return a+b),frames[count/2],
			frames[int(count*0.95)],frames.back(),calls/count])
		if phase == "menu":
			physics_frame.disconnect(game.render)
		else:
			physics_frame.disconnect(play_tick)
	game.queue_free()
	await process_frame
	OS.delay_msec(180)
	print("PROBE_OK")
	quit()
