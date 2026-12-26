extends "res://tests/apex_scene.gd"

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var hud = game.get_node("HUD")
	var sound = game.get_node("Sound")
	var cover = hud.cover
	key(KEY_LEFT)
	await tick()
	key(KEY_LEFT)
	await tick()
	check(cover.apex_selected and cover.quarry.title.text=="TWIN-HORN MATRIARCH","selector")
	check("FAULT LINE" in cover.phase_buttons[1].caption,"phase labels")
	key(KEY_ENTER)
	await tick(50)
	check(hud.apex.headline.text==game.hunt.enemy.cfg.title and game.intro>0,"title")
	check(sound.music==sound.voices.footfall and sound.music.playing and sound.music.stream.loop_end==176400,"dedicated drum loop")
	check(game.hunt.terrain.region.art=="ribfall","quick hunt in gorge")
	key(KEY_ENTER)
	await tick()
	check(game.hunt.ticks==0 and not game.intro,"skip title")
	game.started = true
	await tick(41)
	check(game.hunt.enemy.mode=="windup" and "HORN DRIVE" in hud.apex.action.text,"charge shown")
	game.hunt.enemy.apex.parries = 6
	game.hunt.enemy.hp = 0
	await tick()
	check(game.memory.profiles.matriarch.parries==6 and not hud.end_box.visible,"memory stored once before collapse")
	await tick(83)
	check(hud.verdict.text=="APEX SLAIN" and hud.retry.caption!="WORLD MAP","quick result")
	key(KEY_R)
	await tick()
	check(game.hunt.enemy.apex.current=="delayed","profile changes rematch")
	key(KEY_ESCAPE)
	await tick()
	for i in 3:
		cover.training.grab_focus()
		key(KEY_ENTER)
		await tick()
		cover.phase_buttons[i].grab_focus()
		key(KEY_ENTER)
		await tick()
		var e = game.hunt.enemy
		check(e.apex.practice and e.apex.phase==i and game.intro==0,"practice "+str(i))
		game.started = true
		await tick(44)
		check(e.apex.current==e.cfg.phases[i].sequence[0],"practice ignores memory")
		if i==1:
			check("PARRY AT IMPACT" in hud.apex.action.text,"parry instruction")
			await tick(e.left-6)
			check("PARRY NOW" in hud.apex.action.text,"defensive window")
		key(KEY_ESCAPE)
		await tick()
	key(KEY_RIGHT)
	await tick()
	check("HIGH SUN" in cover.phase_buttons[0].caption,"other Apex names restored")
	key(KEY_ENTER)
	await tick()
	check(sound.music==sound.voices.eclipse and not sound.voices.footfall.playing,"music switches")
	key(KEY_ESCAPE)
	await tick()
	var board = game.chart
	var r = board.route
	r.build.toggle(r,"blood")
	r.build.toggle(r,"chase")
	r.choices.append(0)
	game.world_map()
	key(KEY_UP)
	await tick()
	key(KEY_UP)
	await tick()
	check(board.lane==2,"reverse to bonus gate")
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="matriarch","gate launches Matriarch")
	check(game.hunt.enemy.cfg.phases.back().name=="Aftershock","vow variant")
	key(KEY_ENTER)
	await tick()
	game.started = true
	game.hunt.enemy.hp = 0
	await tick(88)
	check(hud.retry.caption=="WORLD MAP" and r.choices==[0,2],"map result resumes trail")
	key(KEY_R)
	await tick()
	check(board.visible and r.current().name=="Tanglewater","return to next stop")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," gate scene checks, ",failed," failed")
	if not failed:
		print("M11A_SCENE_OK")
	quit(1 if failed else 0)
