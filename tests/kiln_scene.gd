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
	for i in 10:
		key(KEY_LEFT)
		await tick()
	check(cover.apex_selected and cover.quarry.title.text=="KILNFANG","select with ten left presses")
	check("SMELTING" in cover.phase_buttons[1].caption,"current practice labels")
	key(KEY_ENTER)
	await tick(48)
	check(game.intro>0 and hud.apex.headline.text=="KILNFANG" and game.hunt.ticks==0,"title freezes encounter")
	check(sound.music==sound.voices.anvil and sound.music.playing and sound.music.stream.loop_end==176400,"eight second percussion loop")
	check(game.hunt.terrain.region.art=="cinder","quick fight at Cinder Steps")
	key(KEY_ENTER)
	await tick()
	check(not game.started and hud.apex.hp.text.contains("1690"),"skip intro and fresh HP")
	key(KEY_Q)
	await tick()
	game.started = true
	await tick(42)
	var e = game.hunt.enemy
	var f = e.apex.fuse
	check(e.mode=="windup" and "LURE" in hud.apex.action.text,"tracking prompt")
	check(game.hunt.target_locked and f.marks.size()==1,"target locked")
	check(arena.sheet(7)==arena.art.kiln and arena.atlas_row(7)==0,"dedicated atlas")
	check("MINI-BOSS" in hud.apex.badge.text,"mini-boss badge")
	game.hunt.pos = e.pos-Vector2(125,0)
	await tick(e.left-40)
	check("DASH OUT" in hud.apex.action.text,"lock warning")
	game.hunt.pos = game.hunt.center-Vector2(140,0)
	await tick(e.left+1)
	check(e.mode=="stunned" and "BACKFIRE" in hud.apex.action.text,"backfire")
	e.hp = 900
	await tick(10)
	check(e.apex.phase==1 and "LAVA RISING" in hud.apex.action.text,"intermission")
	await tick(71)
	e.hp = 0
	await tick()
	check(not hud.end_box.visible and not hud.apex.visible,"collapse before victory")
	await tick(90)
	check(hud.end_box.visible and hud.retry.caption!="WORLD MAP","quick victory")
	key(KEY_R)
	await tick()
	check(game.intro>0 and game.hunt.enemy.hp==1690 and not game.hunt.enemy.apex.fuse.marks,"retry restores arena")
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
		check(is_equal_approx(b.radius,b.cfg.phases[i].ring),"practice ring")
		game.started = true
		await tick(45)
		check(b.current==b.cfg.phases[i].sequence.front() and b.fuse.marks.size()==1,"practice brand")
		if i==0:
			await tick(game.hunt.enemy.left+1)
			check(game.hunt.hp<100 and b.fuse.flash>0,"blast hit")
		key(KEY_ESCAPE)
		await tick()
	key(KEY_RIGHT)
	await tick()
	key(KEY_ENTER)
	await tick()
	check(sound.music==sound.voices.tideline and not sound.voices.anvil.playing,"return to Brineback score")
	key(KEY_ESCAPE)
	await tick()
	var chart = game.chart
	var r = chart.route
	r.build.toggle(r,"blood")
	r.build.toggle(r,"chase")
	r.choices.assign([0,1,0])
	game.world_map()
	for i in 4:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = chart.painter.node(chart,3,i)+Vector2(95,0)
		chart._gui_input(click)
		check(chart.lane==i,"select path by label "+str(i))
	key(KEY_DOWN)
	await tick()
	key(KEY_UP)
	await tick()
	check(chart.lane==3 and r.current().paths[3][0]=="Glass Kiln","bonus path")
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="kilnfang","trail launch")
	key(KEY_ENTER)
	await tick()
	game.started = true
	game.hunt.enemy.hp = 310
	await tick(120)
	check("DOUBLE FORGE" in hud.apex.nameplate.text,"vow finale")
	game.hunt.enemy.hp = 0
	await tick(89)
	check(hud.retry.caption=="WORLD MAP" and r.choices==[0,1,0,3],"route result")
	key(KEY_R)
	await tick()
	check(chart.visible and r.current().art=="canopy","next stop")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," Kiln scene checks, ",failed," failed")
	if not failed:
		print("M11I_SCENE_OK")
	quit(1 if failed else 0)
