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
	var chart = game.chart
	var r = chart.route
	var count: int = game.roster.size()
	check(not game.roster.has(r.cfg.hidden),"hidden at launch")
	r.build.toggle(r,"dusk")
	r.build.toggle(r,"chase")
	r.choices.assign([0,1,0,1,0,1])
	game.world_map()
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="sun_eater","original final room")
	key(KEY_ENTER)
	await tick()
	game.started = true
	game.hunt.enemy.apex.fossils.append("Sun horn")
	game.hunt.enemy.hp = 0
	await tick(98)
	check(hud.retry.caption=="WORLD MAP" and not r.ended,"secret route open")
	check(game.roster.size()==count+1 and game.roster[1].id=="void_regent","session unlock")
	check(game.roster.back().id=="sun_eater" and game.roster[-10].id=="kilnfang","existing shortcuts retained")
	key(KEY_R)
	await tick()
	check(chart.visible and r.current().true_final and not chart.visit_event.visible,"Starless Oasis map")
	key(KEY_ENTER)
	await tick(43)
	check(hud.apex.headline.text=="VOID REGENT" and game.hunt.ticks==0,"frozen intro")
	check("STARLESS OASIS" in hud.apex.caption.text,"secret destination")
	check(sound.music==sound.voices.umbra and sound.music.playing and sound.music.stream.loop_end==176400,"score")
	check(game.hunt.enemy.cfg.phases[2].name=="Binary stars","tier two finale")
	key(KEY_ENTER)
	await tick()
	check(hud.apex.hp.text.contains("2550") and "TRUE FINAL" in hud.apex.badge.text,"full HP and rank")
	game.started = true
	game.hunt.enemy.hp = 0
	await tick()
	check(not hud.end_box.visible and not hud.apex.visible,"defeat animation before result")
	await tick(94)
	check(r.ended and r.won and game.roster.size()==count+1,"no duplicate on victory")
	key(KEY_R)
	await tick()
	check(chart.visible and chart.go.caption=="RETRY SEED","true ending")
	key(KEY_ESCAPE)
	await tick()
	key(KEY_RIGHT)
	await tick()
	check(cover.apex_selected and cover.quarry.title.text=="VOID REGENT","quick selection")
	check("REDSHIFT" in cover.phase_buttons[1].caption,"practice labels")
	key(KEY_ENTER)
	await tick()
	key(KEY_ENTER)
	await tick()
	key(KEY_Q)
	await tick()
	game.started = true
	await tick(41)
	var e = game.hunt.enemy
	var band = e.apex.orbit
	check(game.hunt.target_locked and band.active,"target lock")
	check(arena.sheet(5)==arena.art.regent and arena.atlas_row(5)==0,"Regent atlas")
	check("MOVE IN" in hud.apex.action.text,"prompt outside")
	game.hunt.pos = band.center+Vector2.LEFT*198
	await tick()
	check("HOLD" in hud.apex.action.text,"prompt inside")
	await tick(e.left+1)
	check(e.mode=="stunned" and "ALIGNED" in hud.apex.action.text,"stun cue")
	key(KEY_ESCAPE)
	await tick()
	for i in 3:
		cover.training.grab_focus()
		key(KEY_ENTER)
		await tick()
		cover.phase_buttons[i].grab_focus()
		key(KEY_ENTER)
		await tick()
		var boss = game.hunt.enemy.apex
		check(boss.practice and boss.phase==i and not game.intro,"practice "+str(i))
		game.started = true
		await tick(45)
		check(boss.orbit.active and not boss.orbit.binary,"practice uses base timings")
		key(KEY_ESCAPE)
		await tick()
	chart.restart(false)
	check(not chart.route.current().get("true_final",false) and chart.route.stages.back().name=="Sunscar Oasis","reset restores trail")
	check(game.roster.size()==count+1,"session unlock retained")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," Regent scene checks, ",failed," failed")
	if not failed:
		print("M11J_SCENE_OK")
	quit(1 if failed else 0)
