extends "res://tests/apex_scene.gd"
const Slot = preload("res://save_slot.gd")
const Trail = preload("res://trail_save.gd")
var path := "user://verify12_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())+"."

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
	var m = game.campaign
	check(m.state.stock==[0,0,0,0] and m.slot.generation==0,"missing save starts empty")
	m.state.stock = [16,16,16,16]
	for i in 4:
		m.purchase(i)
		check(m.state.levels[i]==1,"purchase "+str(i))
	check(m.state.stock==[11,12,14,14],"exact prices")
	var balance: Array = m.state.stock.duplicate()
	m.purchase(3)
	check(m.state.stock==balance,"one meal")
	m.state.clear = true
	m.state.seen.Redcrest = true
	m.state.skulls["Void Regent"] = 1
	game.unlock_regent()
	game.equipment.earned.parry = true
	game.equipment.unlocked_weapons.twins = true
	game.equipment.choose(2,2)
	game.memory.profiles.test = {"deaths":2,"parries":4,"dodge_wins":0,"phase_ticks":[32]}
	game.chart.start_route(9347,false)
	var r = game.chart.route
	check(r.events.amber==1,"hut bonus")
	r.build.unlocked.bone = true
	r.build.toggle(r,"dusk")
	r.build.pick(r,0)
	r.build.prior = {"items":["fire"],"tape":[{"pos":Vector2(74,25),"at":1,"strike":true,"dodge":false}]}
	r.events.cursed = true
	r.events.spent.test = true
	r.choices.assign([0])
	r.travel()
	r.hp = 78
	r.score = 53
	r.secrets.append("storm")
	var rng_state: int = r.rng.state
	m.journal.totals.dealt = 89
	m.journal.tracks["room"] = PackedVector2Array([Vector2(18,22)])
	m.checkpoint(game)
	var expected: Dictionary = m.state.trail.duplicate(true)
	check(m.slot.generation>=2 and m.valid(m.state),"snapshot passes schema")
	await boot()
	m = game.campaign
	r = game.chart.route
	check(m.slot.generation>=2 and m.slot.notice=="","newest generation loaded")
	check(m.state.stock==balance and m.state.levels==[1,1,1,1] and m.state.clear,"upgrades and clear saved")
	check(m.state.seen.has("Redcrest") and game.roster[1].id=="void_regent","bestiary and unlock")
	check(game.equipment.earned.parry and game.equipment.weapon==2,"loadout and legacy styles")
	check(game.memory.profiles.has("test") and r.build.unlocked.get("bone",false),"memory and masks")
	check(r.rng.state==rng_state and r.seed_id==9347,"seed and RNG state")
	check(Trail.capture(r,m.journal)==expected,"exact route, tape and run totals")
	game.enter_region(0)
	check(game.hunt.hp==78 and game.hunt.advanced.fury==10,"room starts with saved HP and totem")
	check(game.hunt.data.bonus_damage>=2 and is_equal_approx(game.hunt.player.speed,364.0),"obelisk and meal")
	check(m.state.levels[3]==0,"meal consumed once")
	await boot()
	m = game.campaign
	r = game.chart.route
	check(r.lane==-1 and r.hp==78 and r.provisions.get("speed")==1.12,"quit mid-room resumes from entrance")
	m.state.stock[0] = 41
	m.save(game)
	m.state.stock[0] = 42
	m.save(game)
	var file: String = path+str(m.slot.active)
	var bad := FileAccess.open(file,FileAccess.WRITE)
	bad.store_string("SUNSCAR\n1\ntruncated")
	bad.close()
	await boot()
	m = game.campaign
	check(m.state.stock[0]==41 and "Backup" in m.slot.notice,"truncated newest restores previous")
	m.state.stock[0] = 43
	m.save(game)
	await boot()
	m = game.campaign
	check(m.state.stock[0]==43,"can save after repair")
	var invalid: Dictionary = m.state.duplicate(true)
	invalid.trail.build.queue.assign([999])
	m.slot.write(invalid)
	await boot()
	check("Backup" in game.campaign.slot.notice,"signed but invalid checkpoint rejected")
	for i in 2:
		bad = FileAccess.open(path+str(i),FileAccess.WRITE)
		bad.store_string("SUNSCAR\n1\nwrong\nzz")
		bad.close()
	await boot()
	check(game.campaign.slot.generation==0 and game.campaign.state.stock[0]==0,"both damaged start safe")
	bad = FileAccess.open(path+"1",FileAccess.WRITE)
	bad.store_string("SUNSCAR\n2\n"+("2\nabc").sha256_text()+"\nabc")
	bad.close()
	await boot()
	check(game.campaign.slot.newer and not game.campaign.slot.write({}),"future version read only")
	for i in 2:
		DirAccess.remove_absolute(path+str(i))
	game.queue_free()
	await process_frame
	print(checks," save checks, ",failed," failed")
	if not failed:
		print("M12_SAVE_OK")
	quit(1 if failed else 0)
