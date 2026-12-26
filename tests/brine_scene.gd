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
	for i in 9:
		key(KEY_LEFT)
		await tick()
	check(cover.apex_selected and cover.quarry.title.text=="BRINEBACK","select with nine left presses")
	check("RISING TIDE" in cover.phase_buttons[1].caption,"current practice labels")
	key(KEY_ENTER)
	await tick(48)
	check(game.intro>0 and hud.apex.headline.text=="BRINEBACK" and game.hunt.ticks==0,"title freezes encounter")
	check(sound.music==sound.voices.tideline and sound.music.playing and sound.music.stream.loop_end==176400,"eight second percussion loop")
	check(game.hunt.terrain.region.art=="tangle","quick fight at Tanglewater")
	key(KEY_ENTER)
	await tick()
	check(not game.started and hud.apex.hp.text.contains("1520"),"skip intro and fresh HP")
	key(KEY_Q)
	await tick()
	game.started = true
	await tick(42)
	var e = game.hunt.enemy
	var tide = e.apex.tide
	check(e.mode=="windup" and "GET TO DRY LAND" in hud.apex.action.text,"charged water cue")
	check(game.hunt.target_locked and tide.active,"target locked")
	check(arena.sheet(6)==arena.art.brine and arena.atlas_row(6)==0,"dedicated atlas")
	check("MINI-BOSS" in hud.apex.badge.text,"mini-boss badge")
	check(arena.screen(tide.guide).distance_to(arena.screen(game.hunt.pos))>95,"clear marker at spawn")
	game.hunt.pos = tide.guide
	await tick()
	check("STAY ON DRY LAND" in hud.apex.action.text,"safe cue")
	await tick(e.left+1)
	check(e.mode=="stunned" and "BACKLASH" in hud.apex.action.text,"opening after crossing")
	e.hp = 900
	await tick(10)
	check(e.apex.phase==1 and "RISING TIDE" in hud.apex.action.text,"intermission")
	await tick(71)
	e.hp = 0
	await tick()
	check(not hud.end_box.visible and not hud.apex.visible,"collapse before victory")
	await tick(90)
	check(hud.end_box.visible and hud.retry.caption!="WORLD MAP","quick victory")
	key(KEY_R)
	await tick()
	check(game.intro>0 and game.hunt.enemy.hp==1520 and not game.hunt.enemy.apex.tide.active,"retry restores arena")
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
		check(b.current==b.cfg.phases[i].sequence.front() and b.tide.active,"practice tide")
		if i==0:
			await tick(game.hunt.enemy.left+1)
			check(game.hunt.hp<100 and b.tide.flash>0,"water hit")
		key(KEY_ESCAPE)
		await tick()
	key(KEY_RIGHT)
	await tick()
	key(KEY_ENTER)
	await tick()
	check(sound.music==sound.voices.bonebeat and not sound.voices.tideline.playing,"return to Bone Bellower score")
	key(KEY_ESCAPE)
	await tick()
	var chart = game.chart
	var r = chart.route
	r.build.toggle(r,"blood")
	r.build.toggle(r,"chase")
	r.choices.assign([0,1])
	game.world_map()
	for i in 4:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = chart.painter.node(chart,2,i)+Vector2(95,0)
		chart._gui_input(click)
		check(chart.lane==i,"select path by label "+str(i))
	key(KEY_DOWN)
	await tick()
	key(KEY_UP)
	await tick()
	check(chart.lane==3 and r.current().paths[3][0]=="Salt Marsh","bonus path")
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="brineback","trail launch")
	key(KEY_ENTER)
	await tick()
	game.started = true
	game.hunt.enemy.hp = 310
	await tick(120)
	check("RIP CURRENT" in hud.apex.nameplate.text,"vow finale")
	game.hunt.enemy.hp = 0
	await tick(89)
	check(hud.retry.caption=="WORLD MAP" and r.choices==[0,1,3],"route result")
	key(KEY_R)
	await tick()
	check(chart.visible and r.current().art=="cinder","next stop")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," Brine scene checks, ",failed," failed")
	if not failed:
		print("M11H_SCENE_OK")
	quit(1 if failed else 0)
