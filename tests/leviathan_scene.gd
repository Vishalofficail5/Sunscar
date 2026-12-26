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
	for i in 3:
		key(KEY_LEFT)
		await tick()
	check(cover.apex_selected and cover.quarry.title.text=="MIRE LEVIATHAN","select by three left presses")
	check("UNDERTOW" in cover.phase_buttons[1].caption,"phase selector labels")
	key(KEY_ENTER)
	await tick(45)
	check(game.intro>0 and hud.apex.headline.text=="MIRE LEVIATHAN","intro")
	check(sound.music==sound.voices.undertow and sound.music.playing and sound.music.stream.loop_end==176400,"eight second score")
	check(game.hunt.terrain.region.art=="tangle","quick biome")
	key(KEY_ENTER)
	await tick()
	check(not game.started and "RAPTOR SPUR" in hud.apex.relic.text,"loan label before combat")
	game.started = true
	await tick(45)
	check("DASH OUT" in hud.apex.action.text,"vortex cue")
	game.hunt.enemy.hp = 1300
	await tick()
	check("STOLEN" in hud.apex.action.text and "STOLEN" in hud.apex.relic.text,"theft announced")
	await tick(75)
	check("STOLEN" in hud.apex.relic.text,"theft persists after transition")
	game.hunt.enemy.hp = 0
	await tick()
	check(not hud.end_box.visible and game.hunt.enemy.apex.theft.returned,"restore on collapse")
	await tick(85)
	check(hud.end_box.visible and "recovered" in hud.earned.text and hud.retry.caption!="WORLD MAP","quick victory")
	key(KEY_R)
	await tick()
	check(game.hunt.enemy.hp==2050 and not game.hunt.enemy.apex.theft.stolen,"retry reset")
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
		check(b.theft.stolen==(i>0) and game.hunt.terrain.water_radius==b.cfg.arena.flood[i],"correct practice equipment and flood")
		key(KEY_ESCAPE)
		await tick()
	key(KEY_RIGHT)
	await tick()
	key(KEY_ENTER)
	await tick()
	check(sound.music==sound.voices.footfall and not sound.voices.undertow.playing,"switch layer")
	key(KEY_ENTER)
	await tick()
	check(not hud.apex.relic.visible,"no stale relic plaque")
	key(KEY_ESCAPE)
	await tick()
	var chart = game.chart
	var r = chart.route
	r.build.toggle(r,"blood")
	r.build.toggle(r,"chase")
	r.choices.assign([0,1])
	r.relics.assign(["fire","sky"])
	game.world_map()
	key(KEY_UP)
	await tick()
	key(KEY_UP)
	await tick()
	check(chart.lane==2 and r.current().paths[2][0]=="Pearl Deep","optional boss gate")
	key(KEY_ENTER)
	await tick()
	check(game.travelling and game.hunt.enemy.cfg.id=="leviathan","trail launch")
	key(KEY_ENTER)
	await tick()
	check("TEMPEST SPIRIT" in hud.apex.relic.text and game.hunt.powers.ash,"real relic selected")
	game.started = true
	game.hunt.enemy.hp = 551
	await tick(148)
	check("ABYSSAL TIDE" in hud.apex.nameplate.text and not game.hunt.powers.ash,"tier two and suspended synergy")
	game.hunt.enemy.hp = 0
	await tick(86)
	check(game.hunt.powers.ash and "Tempest Spirit" in hud.earned.text and hud.retry.caption=="WORLD MAP","reward screen")
	key(KEY_R)
	await tick()
	check(chart.visible and r.current().name=="Cinder Steps" and r.relics==["fire","sky"],"return to trail")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," leviathan scene checks, ",failed," failed")
	if not failed:
		print("M11B_SCENE_OK")
	quit(1 if failed else 0)
