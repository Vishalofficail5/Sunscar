extends "res://tests/events_scene.gd"

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var chart = game.chart
	var panel = chart.build_panel
	await click(game.get_node("HUD").cover.world_button)
	var r = chart.route
	check(chart.build_btn.visible,"open from map")
	await key(KEY_B)
	check(panel.visible and not chart.go.visible and panel.ids.size()==3,"three cards replace map controls")
	var id: String = panel.ids[0]
	await click(panel.cards[0])
	check(r.relics.is_empty(),"confirmation before pick")
	await click(panel.cards[0])
	check(r.relics==[id] and r.build.queue.is_empty(),"one mouse pick")
	await key(KEY_3)
	check(panel.visible,"masks tab")
	await click(panel.cards[0])
	check(r.build.mask=="","no early mask equip")
	await key(KEY_4)
	await click(panel.cards[0])
	await click(panel.cards[2])
	check(r.build.vows==["blood","dusk"],"vows stack by click")
	await click(panel.cards[0])
	check(r.build.vows==["dusk"],"remove only one vow")
	await key(KEY_ESCAPE)
	check(not panel.visible and chart.go.visible,"back to trail")
	r.relics.append("sky")
	r.events.amber = 4
	await click(chart.build_btn)
	await key(KEY_2)
	check(panel.visible and panel.ids.size()==2,"open anvil")
	await click(panel.cards[0])
	check(r.events.amber==4,"upgrade confirmation")
	await click(panel.cards[0])
	check(r.events.amber==2 and r.events.upgrades.has(id),"upgrade")
	await click(panel.combine)
	await click(panel.next)
	await click(panel.cards[0])
	await click(panel.cards[0])
	check(r.events.amber==0 and r.events.upgrades.has("sky"),"upgrade second")
	await click(panel.combine)
	check(r.build.slots(r)==1,"fuse by mouse")
	await key(KEY_ESCAPE)
	await click(chart.go)
	check(game.travelling and game.hunt.powers.ash and game.hunt.powers.vows.has("dusk"),"apply chosen rules")
	for i in 30:
		game.hunt.step({"move":Vector2.RIGHT})
	game.hunt.result = "Hunt complete"
	r.resolve(game.hunt)
	game.world_map()
	await key(KEY_N)
	check(chart.route==r,"restart requires confirmation")
	await key(KEY_ENTER)
	await key(KEY_B)
	await key(KEY_5)
	check(panel.visible and panel.ids.size()==2,"prior trail carried forward")
	await click(panel.cards[0])
	check(not game.travelling,"ghost confirmation")
	await click(panel.cards[0])
	check(game.travelling and game.hunt.challenge and game.hunt.challenge.cfg.fight=="ghost","enter ghost duel")
	game.queue_free()
	await process_frame
	OS.delay_msec(210)
	print(count," build scene checks, ",failed," failed")
	if not failed:
		print("M10_SCENE_OK")
	quit(1 if failed else 0)
