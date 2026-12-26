extends "res://tests/apex_scene.gd"

var path := "user://settings_test_"+str(Time.get_ticks_usec())+"."

func boot() -> void:
	if game:
		game.queue_free()
		await process_frame
	game = load("res://main.tscn").instantiate()
	game.profile_path = path
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false

func run() -> void:
	await boot()
	var s = game.settings
	var p = game.options
	var audio = game.get_node("Sound")
	var arena = game.get_node("Oasis")
	check(p.valid({"values":p.values,"keys":p.keys}),"defaults valid")
	check(audio.voices.brook.playing and audio.voices.grove.playing,"exploration layers")
	key(KEY_F1)
	await tick()
	check(s.visible and not s.paused and s.tabs[0].has_focus(),"settings from menu")
	s.change(0,1)
	s.change(1,1)
	s.change(2,1)
	s.change(3,1)
	s.change(4,1)
	key(KEY_2)
	await tick()
	check(s.page==1,"display shortcut")
	for i in 5:
		s.change(i,1)
	key(KEY_3)
	await tick()
	for i in 5:
		s.sliders[i].adjust(i*17)
		var bus := AudioServer.get_bus_index("Sunscar_"+p.MIX[i])
		check(bus>=0 and (AudioServer.is_bus_mute(bus) if i==0 else is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)),i*0.17)),"mix "+p.MIX[i])
	key(KEY_4)
	await tick()
	s.listen(4)
	key(KEY_Q)
	await tick()
	check(s.capture=="dodge" and "Already" in s.notice,"duplicate refused")
	key(KEY_Z)
	await tick()
	check(not s.capture and p.keys.dodge=="Z","keyboard remap")
	s.listen(7)
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_MIDDLE
	s.handle(mouse)
	check(p.keys.lock=="Mouse3","mouse remap")
	var expected: Dictionary = p.values.duplicate()
	var keys: Dictionary = p.keys.duplicate()
	s.dismiss(true)
	check(p.slot.generation==1 and not s.visible,"settings stored")
	check(arena.air.quality==0 and arena.air.quiet and arena.contrast and not arena.signs and arena.cfg.camera.shake==0,"reduced effects")
	await boot()
	s = game.settings
	p = game.options
	audio = game.get_node("Sound")
	arena = game.get_node("Oasis")
	for id in expected:
		check(p.values[id]==expected[id],"reloaded "+id)
	check(keys==game.config.controls and keys==p.keys,"all bindings restored")
	check(InputMap.action_get_events("hunt_dodge")[0].physical_keycode==KEY_Z,"restored input map")
	check(game.get_node("HUD").cover.key_labels[5].text=="Z","guide refreshed")
	s.open()
	s.defaults()
	s.defaults()
	s.dismiss(false)
	check(p.values==expected and p.keys==keys and AudioServer.is_bus_mute(AudioServer.get_bus_index("Sunscar_master")),"cancel restores mix and keys")
	game.reset()
	game.started = true
	await tick(20)
	check(game.hunt.ticks==10 and audio.voices.drums.playing,"half speed and combat layer")
	key(KEY_F1)
	await tick(15)
	check(s.visible and s.paused and game.hunt.ticks==10,"fight frozen")
	key(KEY_ESCAPE)
	await tick(2)
	check(not s.visible and game.hunt.ticks==11,"resume")
	key(KEY_Z)
	await tick(2)
	check(game.hunt.action=="dodge","remapped dodge during play")
	game.start_training()
	game.practice_stage(4)
	await tick(120)
	check(game.hunt.enemy.mode=="bite" and arena.signals.response(game.hunt.enemy)=="PARRY","training cue")
	game.hunt.enemy.mode = "spit"
	check(arena.signals.response(game.hunt.enemy)=="REFLECT","reflect cue")
	var malformed := {"keys":keys.duplicate(),"values":expected.duplicate()}
	malformed.values.speed = -4
	check(not p.valid(malformed),"bad speed rejected")
	s.open()
	s.defaults()
	check(p.values==expected,"reset confirmation")
	s.defaults()
	s.dismiss(true)
	check(p.values.speed==100 and game.config.controls.dodge=="Space","defaults applied")
	await boot()
	check(game.options.values==game.options.BASE and game.options.keys==game.options.factory,"reset survives reload")
	for i in 2:
		DirAccess.remove_absolute(path+"options."+str(i))
	game.queue_free()
	await process_frame
	print(checks," settings checks, ",failed," failed")
	if not failed:
		print("M13_SETTINGS_OK")
	quit(1 if failed else 0)
