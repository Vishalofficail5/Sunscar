extends "res://tests/apex_scene.gd"

func win() -> void:
	game.intro = 0
	game.started = true
	for e in game.hunt.foes:
		e.hp = 0
	await tick(103)

func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var m = game.campaign
	var panel = game.camp.ui
	var chart = game.chart
	var hud = game.get_node("HUD")
	key(KEY_C)
	await tick()
	check(panel.visible and not hud.cover.visible,"camp shortcut")
	panel.choose(3)
	check(m.rush==-1 and panel.visible,"locked rush")
	panel.buy(1)
	panel.buy(1)
	check(m.state.levels[1]==0,"insufficient supplies")
	key(KEY_4)
	await tick()
	check(panel.page==3 and panel.names[0]=="Practice totem","dojo tab")
	panel.activate()
	await tick(48)
	check(game.hunt.training and game.hunt.enemy.mode=="bite","totem bite")
	await tick(game.hunt.enemy.left-3)
	game.pressed.spin = true
	await tick(10)
	check(game.course.landed==1 and game.course.attempts==1,"timed parry")
	await tick(135)
	check(game.course.attempts==2 and not m.state.seen,"repeats and no rewards")
	key(KEY_ESCAPE)
	await tick()
	game.camp.open()
	panel.choose(2)
	await tick()
	var r = chart.route
	check(r.daily and r.seed_id==m.day and r.events.amber==0,"daily UTC")
	var stages: Array = r.stages.duplicate(true)
	game.enter_region(0)
	await tick(1)
	game.started = true
	await tick(15)
	await win()
	check(r.choices.size()==1 and m.state.stock==[1,1,1,1],"fast clear grants all supplies")
	check(m.journal.totals.rooms==1 and m.journal.totals.ticks==16,"run time once per tick")
	check(m.state.seen.size()>=1 and m.journal.tracks.values().front().size()==3,"track and bestiary")
	game.world_map()
	game.enter_region(0)
	game.hunt.ticks = 2800
	await win()
	check(m.state.stock==[1,1,1,1],"no speed drop for long fights")
	game.world_map()
	r.choices.assign([0,0,0,0,0,0])
	r.score = 155
	game.enter_region(0)
	await win()
	check(r.ended and r.won and m.state.clear and m.state.daily.size()==1,"first clear opens rush")
	check(m.state.skulls.get("The Sun Eater")==1 and m.state.last.bosses==1,"boss skull and totals")
	check(game.camp.stats.visible,"end panel summary")
	game.camp.summary()
	await tick()
	check(panel.visible and panel.page==5,"summary screen")
	panel.close()
	game.world_map()
	chart.restart(false)
	r = chart.route
	check(r.daily and r.stages==stages and r.seed_id==m.day,"repeat daily")
	game.enter_region(0)
	game.started = true
	await tick(6)
	check(game.get_node("Oasis").ghost!=Vector2.ZERO,"matching best trail shadow")
	game.abandon()
	check(m.state.daily.size()==1 and m.state.daily[0].score>=155,"lower score does not replace best")
	game.home()
	game.camp.open()
	panel.choose(3)
	check(m.rush==0 and not game.travelling,"standalone rush")
	for i in 6:
		check(game.hunt.enemy.cfg.id==m.cfg.rush[i] and game.hunt.hp==100,"rush order "+str(i))
		await win()
		if i<5:
			check(hud.retry.caption=="NEXT BOSS","continue rush")
			game.next_hunt()
	check(m.state.last.bosses==6 and m.state.last.won and m.state.last.mode=="Rush","six boss clear")
	game.next_hunt()
	check(game.menu and m.rush==-1,"rush exits")
	game.camp.open()
	panel.open(3)
	panel.cycle(1)
	panel.activate()
	await tick()
	check(hud.cover.drills.visible,"met boss opens phase picker")
	var skulls: Dictionary = m.state.skulls.duplicate()
	game.start_practice(1)
	await win()
	check(m.state.skulls==skulls,"practice does not grant trophies")
	game.home()
	game.camp.open()
	panel.choose(1)
	check(not chart.route.daily and not chart.route.build.unlocked.has("bone"),"normal trail after daily")
	var j = m.Journal.new()
	j.begin("demo",{})
	var h = game.Hunt.new(game.config,8721)
	h.strike(20,Vector2.RIGHT,0,1,"Test")
	h.receive(9,Vector2.LEFT,false,true)
	h.ticks = 1
	h.chain = 8
	h.markers = {"parry":true,"begin":"counter","reflect":true,"perfect":true,"execute":true}
	j.sample(h)
	j.sample(h)
	j.collect(["fire","sky","fire"])
	j.finish(h)
	check(j.totals.dealt==20 and j.totals.taken==9 and j.totals.chain==8,"damage and chain")
	for stat in ["counter","parry","reflect","perfect","execute","ticks"]:
		check(j.totals[stat]==1,"unique "+stat+" count")
	check(j.totals.relics==["fire","sky"],"relic history")
	game.camp.ui.open(4)
	panel.next.pressed.emit()
	panel.activate()
	check(panel.cursor==1 and not m.state.show_ghost,"daily records and ghost toggle")
	panel.hide()
	chart.route.turn = 1
	game.home()
	game.camp.open()
	panel.choose(2)
	check(panel.visible and not chart.route.daily,"replacement needs confirmation")
	panel.choose(2)
	check(chart.visible and chart.route.daily,"confirmed daily")
	game.queue_free()
	await process_frame
	OS.delay_msec(220)
	print(checks," camp checks, ",failed," failed")
	if not failed:
		print("M12_CAMP_OK")
	quit(1 if failed else 0)
