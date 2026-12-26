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
	for i in 5:
		key(KEY_LEFT)
		await tick()
	check(cover.apex_selected and cover.quarry.title.text=="BLIGHT STALKER","select with five left presses")
	check("OVERGROWTH" in cover.phase_buttons[1].caption,"current practice labels")
	key(KEY_ENTER)
	await tick(48)
	check(game.intro>0 and hud.apex.headline.text=="BLIGHT STALKER" and game.hunt.ticks==0,"title freezes encounter")
	check(sound.music==sound.voices.nightbloom and sound.music.playing and sound.music.stream.loop_end==176400,"eight second percussion loop")
	check(game.hunt.terrain.region.art=="canopy","quick fight at Sunken Canopy")
	key(KEY_ENTER)
	await tick()
	check(not game.started and hud.apex.hp.text.contains("2290"),"skip intro and fresh HP")
	key(KEY_Q)
	await tick()
	game.started = true
	await tick(42)
	var e = game.hunt.enemy
	check(e.mode=="windup" and "DASH OUT" in hud.apex.action.text,"snare telegraph")
	check(game.hunt.target_locked and e.apex.snare.pods.size()==1,"target lock during snare")
	check(arena.sheet(7)==arena.art.blight and arena.atlas_row(7)==0,"dedicated boss atlas")
	game.hunt.pos = game.hunt.center
	await tick()
	check(e.mode=="stunned" and "STRIKE NOW" in hud.apex.action.text,"escape cue")
	e.hp = 1400
	await tick(10)
	check(e.apex.phase==1 and "SPORE FOG" in hud.apex.action.text,"intermission")
	await tick(71)
	e.hp = 0
	await tick()
	check(not hud.end_box.visible and not hud.apex.visible,"collapse before victory")
	await tick(90)
	check(hud.end_box.visible and hud.retry.caption!="WORLD MAP","quick victory")
	key(KEY_R)
	await tick()
	check(game.intro>0 and game.hunt.enemy.hp==2290 and not game.hunt.enemy.apex.snare.pods,"retry restores arena")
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
		check(is_equal_approx(b.radius,b.cfg.phases[i].ring),"practice fog level")
		game.started = true
		await tick(45)
		check(b.current==b.cfg.phases[i].sequence.front() and b.snare.pods.size()==1,"practice trap")
		if i==0:
			await tick(game.hunt.enemy.left+1)
			check("SLOWED" in hud.apex.action.text,"slow warning")
		key(KEY_ESCAPE)
		await tick()
	key(KEY_RIGHT)
	await tick()
	key(KEY_ENTER)
	await tick()
	check(sound.music==sound.voices.ashfall and not sound.voices.nightbloom.playing,"return to Cinderwing score")
	key(KEY_ESCAPE)
	await tick()
	var chart = game.chart
	var r = chart.route
	r.build.toggle(r,"blood")
	r.build.toggle(r,"chase")
	r.choices.assign([0,1,0,1])
	game.world_map()
	key(KEY_UP)
	await tick()
	check(chart.lane==2 and r.current().paths[2][0]=="Hush Grove","bonus path")
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="blight_stalker","trail launch")
	key(KEY_ENTER)
	await tick()
	game.started = true
	game.hunt.enemy.hp = 605
	await tick(147)
	check("TWISTED ROOTS" in hud.apex.nameplate.text,"vow finale")
	game.hunt.enemy.hp = 0
	await tick(89)
	check(hud.retry.caption=="WORLD MAP" and r.choices==[0,1,0,1,2],"route result")
	key(KEY_R)
	await tick()
	check(chart.visible and r.current().art=="stormpeak","next stop")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," Blight scene checks, ",failed," failed")
	if not failed:
		print("M11D_SCENE_OK")
	quit(1 if failed else 0)
