extends "res://tests/apex_scene.gd"

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var hud = game.get_node("HUD")
	var cover = hud.cover
	var sound = game.get_node("Sound")
	var arena = game.get_node("Oasis")
	for i in 7:
		key(KEY_LEFT)
		await tick()
	check(cover.apex_selected and cover.quarry.title.text=="DUSK TALON","select with seven left presses")
	check("HIGH WIND" in cover.phase_buttons[1].caption,"current practice labels")
	key(KEY_ENTER)
	await tick(48)
	check(game.intro>0 and hud.apex.headline.text=="DUSK TALON" and game.hunt.ticks==0,"title freezes encounter")
	check(sound.music==sound.voices.crosswind and sound.music.playing and sound.music.stream.loop_end==176400,"eight second percussion loop")
	check(game.hunt.terrain.region.art=="arena","quick fight at Sunscar Oasis")
	key(KEY_ENTER)
	await tick()
	check(not game.started and hud.apex.hp.text.contains("1140"),"skip intro and fresh HP")
	key(KEY_Q)
	await tick()
	game.started = true
	await tick(42)
	var e = game.hunt.enemy
	check(e.mode=="windup" and "STEP ASIDE" in hud.apex.action.text,"lane prompt")
	check(game.hunt.target_locked and e.apex.disc.ends.size()==1,"target lock during throw")
	check(arena.sheet(5)==arena.art.dusk and arena.atlas_row(5)==0,"dedicated boss atlas")
	check("MINI-BOSS" in hud.apex.badge.text,"correct rank")
	await tick(e.left+26)
	check("SPIN NOW" in hud.apex.action.text and e.mode=="casting","spin cue")
	# The outbound hit pauses the fixed clock for hitstop.
	for frame in 45:
		if e.apex.disc.inbound:
			break
		await tick()
	check("RETURN PASS" in hud.apex.action.text and e.apex.disc.inbound,"return cue")
	e.hp = 690
	await tick(10)
	check(e.apex.phase==1 and "SANDSTORM" in hud.apex.action.text,"intermission")
	await tick(71)
	e.hp = 0
	await tick()
	check(not hud.end_box.visible and not hud.apex.visible,"collapse before victory")
	await tick(90)
	check(hud.end_box.visible and hud.retry.caption!="WORLD MAP","quick victory")
	key(KEY_R)
	await tick()
	check(game.intro>0 and game.hunt.enemy.hp==1140 and not game.hunt.enemy.apex.disc.ends,"retry restores arena")
	key(KEY_ESCAPE)
	await tick()
	for i in 3:
		cover.training.grab_focus()
		key(KEY_ENTER)
		await tick()
		cover.phase_buttons[i].grab_focus()
		key(KEY_ENTER)
		await tick()
		var b = game.hunt.enemy.apex
		check(b.practice and b.phase==i and not game.intro,"practice "+str(i))
		check(is_equal_approx(b.radius,b.cfg.phases[i].ring),"practice storm level")
		game.started = true
		await tick(45)
		check(b.current==b.cfg.phases[i].sequence.front() and b.disc.ends.size()==1,"practice blade")
		if i==0:
			await tick(game.hunt.enemy.left+1)
			check(game.hunt.enemy.mode=="casting" and b.disc.blades.size()==1,"live throw")
		key(KEY_ESCAPE)
		await tick()
	key(KEY_RIGHT)
	await tick()
	key(KEY_ENTER)
	await tick()
	check(sound.music==sound.voices.thunderhead and not sound.voices.crosswind.playing,"return to Skybreaker Titan score")
	key(KEY_ESCAPE)
	await tick()
	var chart = game.chart
	var r = chart.route
	r.build.toggle(r,"blood")
	r.build.toggle(r,"chase")
	game.world_map()
	key(KEY_UP)
	await tick()
	check(chart.lane==2 and r.current().paths[2][0]=="Talon Roost","bonus path")
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="dusk_talon","trail launch")
	key(KEY_ENTER)
	await tick()
	game.started = true
	game.hunt.enemy.hp = 310
	await tick(112)
	check("TWIN MOONS" in hud.apex.nameplate.text,"vow finale")
	game.hunt.enemy.hp = 0
	await tick(89)
	check(hud.retry.caption=="WORLD MAP" and r.choices==[2],"route result")
	key(KEY_R)
	await tick()
	check(chart.visible and r.current().art=="ribfall","next stop")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," Dusk scene checks, ",failed," failed")
	if not failed:
		print("M11F_SCENE_OK")
	quit(1 if failed else 0)
