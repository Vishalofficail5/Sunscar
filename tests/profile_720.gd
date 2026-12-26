extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.enable_stages()
	print(RenderingServer.get_video_adapter_name(), " ", DisplayServer.window_get_size())
	for stage in ["sun_eater","path","matriarch"]:
		g.stages.on_path = stage == "path"
		g.stages.index = g.stages.cfg.bosses.find("matriarch" if stage == "path" else stage)
		g.reset()
		g.intro = 0
		g.started = true
		var h = g.hunt
		var samples: Array[int] = []
		var last := Time.get_ticks_usec()
		var memory := 0
		for frame in 300:
			h.hp = h.player.health
			h.advance({"move":Vector2.RIGHT if stage=="path" else h.pos.direction_to(h.enemy.pos),
				"aim":h.pos.direction_to(h.enemy.pos),"attack":frame%18==0})
			g.render()
			await process_frame
			var now := Time.get_ticks_usec()
			if frame == 59:
				memory = OS.get_static_memory_usage()
			if frame >= 60:
				samples.append(now-last)
			last = now
		samples.sort()
		print("%s %.1f FPS p95 %.2f ms static %.1f MiB delta %.2f MiB peak %.1f MiB" % [
			stage,240000000.0/samples.reduce(func(a,b):return a+b),samples[227]/1000.0,
			OS.get_static_memory_usage()/1048576.0,(OS.get_static_memory_usage()-memory)/1048576.0,
			OS.get_static_memory_peak_usage()/1048576.0])
	quit()
