extends Node2D

const Hunt = preload("res://simulation/hunt.gd")
var options := preload("res://preferences.gd").new()
var settings := preload("res://ui/settings.gd").new()
var profile_path := ""
var campaign := preload("res://campaign.gd").new()
var camp := preload("res://camp_flow.gd").new()
var config: Dictionary
var equipment
var loadout := preload("res://ui/loadout.gd").new()
var shrine_forge := preload("res://ui/shrine_forge.gd").new()
var roster: Array = []
var choice := 0
var memory := preload("res://simulation/boss_memory.gd").new()
var events := preload("res://simulation/event_bus.gd").new()
var chart := preload("res://ui/world_map.gd").new()
var travelling := false
var trial := 0
var practice := -1
var intro := 0
var hunt: Hunt
var started := false
var mouse_aimed := false
const Stages = preload("res://simulation/stages.gd")
var stages: Stages
var menu := true
const Training = preload("res://simulation/training.gd")
var course: Training
var lessons: Dictionary
var ending_ticks := 0
var pressed := {}
var bindings := {}
var suspended := false

func _ready() -> void:
	config = JSON.parse_string(FileAccess.get_file_as_string("res://data/hunt.json"))
	var visual: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/oasis.json"))
	lessons = JSON.parse_string(FileAccess.get_file_as_string("res://data/training.json"))
	visual.menu.training = lessons.name
	var resources := {}
	for item in JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json")):
		if item.get("source_only",false):
			continue
		var asset := load(item.path)
		if not asset:
			push_error("Missing asset: " + item.path)
			get_tree().quit(1)
			return
		resources[item.id] = asset
	$Oasis.setup(resources, config.arena, visual,config.advanced.pit.radius)
	events.on_damage_number.connect($Oasis.damage_popups.spawn)
	$Sound.setup(resources, visual.get("audio_jitter",{}))
	install_actions()
	$HUD.setup(config,resources,visual)
	equipment = preload("res://equipment.gd").new("user://sunscar_styles.cfg" if get_tree().current_scene == self else "")
	loadout.build($HUD.layer,equipment,resources)
	shrine_forge.build($HUD.layer)
	shrine_forge.upgraded.connect(_on_shrine_upgraded)
	shrine_forge.closed.connect(_on_shrine_closed)
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	world.events = JSON.parse_string(FileAccess.get_file_as_string("res://data/events.json"))
	world.relics.fang = world.events.legend
	world.builds = JSON.parse_string(FileAccess.get_file_as_string("res://data/builds.json"))
	world.relics.merge(world.builds.relics)
	for id in world.builds.relics:
		world.events.upgrade[id] = 3
		world.events.benefits[id] = "Add 3 damage to direct hits."
	var challenger: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/matriarch.json"))
	var mire: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/leviathan.json"))
	var wing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cinderwing.json"))
	var blight: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/blight_stalker.json"))
	var titan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skybreaker_titan.json"))
	var dusk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dusk_talon.json"))
	var bellower: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/bone_bellower.json"))
	var brine: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/brineback.json"))
	var kiln: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kilnfang.json"))
	world.apexes = {kiln.id:kiln,brine.id:brine,bellower.id:bellower,dusk.id:dusk,titan.id:titan,blight.id:blight,wing.id:wing,mire.id:mire,challenger.id:challenger}
	world.hidden = JSON.parse_string(FileAccess.get_file_as_string("res://data/void_regent.json"))
	chart.build($HUD.layer,resources,world)
	chart.depart.connect(enter_region)
	chart.leave.connect(home)
	chart.retreat.connect(abandon)
	$HUD.cover.map_requested.connect(world_map)
	$HUD.cover.loadout_requested.connect(open_loadout)
	loadout.closed.connect(close_loadout)
	loadout.applied.connect(equip)
	var boss: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sun_eater.json"))
	config.ecology = JSON.parse_string(FileAccess.get_file_as_string("res://data/ecology.json"))
	config.frill = config.enemy
	roster = [config.enemy] + config.rivals + config.ecology.encounters + world.apexes.values() + [boss]
	$HUD.cover.build_phases(boss)
	$HUD.cover.practice_requested.connect(start_practice)
	$HUD.cover.quarry.cycle.connect(select_enemy)
	$HUD.cover.start_requested.connect(reset)
	$HUD.cover.training_requested.connect(start_training)
	$HUD.cover.exit_requested.connect(get_tree().quit)
	$HUD.home_requested.connect(home)
	$HUD.retry_requested.connect(next_hunt)
	var live := get_tree().current_scene==self and not "--smoke" in OS.get_cmdline_user_args() and not "--capture" in OS.get_cmdline_user_args()
	camp.setup(self,resources,"user://sunscar_v1." if live else profile_path)
	options.setup(self)
	settings.setup(self,resources)
	$HUD.cover.settings_requested.connect(settings.open)
	for button in $HUD.layer.find_children("*","BaseButton",true,false):
		button.pressed.connect($Sound.click)
	if get_tree().current_scene == self and not "--capture" in OS.get_cmdline_user_args():
		enable_stages()
	home()
	print("SUNSCAR_BOOT_OK")
	if "--smoke" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit()
	elif "--capture" in OS.get_cmdline_user_args():
		settings.open()
		intro = 0
		render()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image == null or image.get_size() != Vector2i(960, 540):
			get_tree().quit(1)
			return
		var saved: int = image.save_png("res://qa/m13.png")
		for voice in $Sound.voices.values():
			voice.stop()
		OS.delay_msec(210)
		get_tree().quit(saved)

func enable_stages() -> void:
	stages = Stages.new()
	var live := get_tree().current_scene==self and not "--smoke" in OS.get_cmdline_user_args() and not "--capture" in OS.get_cmdline_user_args()
	if live:
		stages.bind_save("user://sunscar_route.json")
	loadout.bind_progression(stages, config.spear)
	if not roster.has(chart.route.cfg.hidden):
		roster.append(chart.route.cfg.hidden)
	var cover = $HUD.cover
	cover.quarry.hide()
	cover.world_button.hide()
	cover.camp_button.hide()
	cover.start.position.y = cover.world_button.position.y-16

func install_actions() -> void:
	for key in config.controls:
		var name_id: String = "hunt_" + key
		var value: String = config.controls[key]
		bindings[key] = name_id
		if InputMap.has_action(name_id):
			InputMap.erase_action(name_id)
		InputMap.add_action(name_id)
		if value.begins_with("Mouse"):
			var button := InputEventMouseButton.new()
			button.button_index = int(value.trim_prefix("Mouse")) as MouseButton
			InputMap.action_add_event(name_id, button)
		else:
			var button := InputEventKey.new()
			button.physical_keycode = OS.find_keycode_from_string(value)
			InputMap.action_add_event(name_id, button)

func open_loadout() -> void:
	$HUD.cover.hide()
	loadout.open()

func _on_shrine_upgraded(_weapon_id: String) -> void:
	if not stages or not hunt:
		return
	hunt.data.teeth = stages.teeth
	hunt.data.weapon_levels = stages.weapon_levels.duplicate()
	hunt.weapon_damage_mult = stages.weapon_damage_mult(str(hunt.kit.weapon.get("id", "spear")))
	$HUD.teeth_count = stages.teeth
	$Sound.play_cue("rise")

func _on_shrine_closed() -> void:
	shrine_forge.hide()
	pressed.clear()

func close_loadout() -> void:
	loadout.hide()
	$HUD.cover.show_home()

func equip() -> void:
	campaign.save(self)
	close_loadout()
	new_hunt()

func select_enemy(step: int) -> void:
	if not menu or $HUD.cover.guide.visible or $HUD.cover.drills.visible:
		return
	if stages:
		choice = roster.find_custom(func(e): return e.get("id") == stages.cfg.bosses[stages.index])
		$HUD.cover.offer_practice(false)
		new_hunt()
		return
	choice = posmod(choice+step,roster.size())
	$HUD.cover.offer_practice(roster[choice].has("phases"))
	if roster[choice].has("phases"):
		$HUD.cover.phase_names(roster[choice])
	$HUD.cover.quarry.show_choice(roster[choice],choice,roster.size())
	new_hunt()

func start_practice(phase: int) -> void:
	practice = phase
	reset()

func abandon() -> void:
	hunt.result = "Retreated"
	chart.route.resolve(hunt)
	campaign.conclude(self)
	world_map()

func world_map() -> void:
	travelling = false
	menu = true
	$Sound.silence()
	$Sound.scene("menu")
	$HUD.show_menu()
	$HUD.cover.hide()
	chart.open_map()

func enter_region(lane: int) -> void:
	if chart.route.ended or chart.route.lane>=0 or lane<0 or lane>=chart.route.current().paths.size():
		return
	campaign.begin(self,lane)
	var selected := chart.route.enter(config,roster.back(),lane)
	if selected.is_empty():
		return
	chart.hide()
	menu = false
	travelling = true
	practice = -1
	$HUD.show_fight()
	new_hunt(selected)

func next_hunt() -> void:
	if hunt.data.has("heal"):
		if not hunt.result:
			return
		if hunt.data.get("finale",false) and hunt.result == "Hunt complete":
			home()
			return
		stages.checkpoint = stages.checkpoint or hunt.saved
		stages.finish(hunt)
		reset()
		return
	if campaign.rush>=0:
		camp.advance_rush()
	elif travelling:
		world_map()
	else:
		reset()

func unlock_regent() -> void:
	campaign.state.regent = true
	var boss: Dictionary = chart.route.cfg.hidden
	if not roster.has(boss):
		roster.insert(1,boss)
		if choice>0:
			choice += 1

func home() -> void:
	if stages and hunt and hunt.data.get("finale",false) and hunt.result == "Hunt complete":
		var path := stages.save_path
		stages = Stages.new()
		stages.save_path = path
		if not path.is_empty() and FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	$Sound.scene("menu")
	campaign.rush = -1
	$Oasis.ghost = Vector2.ZERO
	if shrine_forge.visible:
		shrine_forge.hide()
	travelling = false
	chart.hide()
	practice = -1
	intro = 0
	menu = true
	$HUD.show_menu()
	select_enemy(0)

func reset() -> void:
	mouse_aimed = false
	menu = false
	$HUD.show_fight()
	if roster[choice].get("late",false):
		trial += 1
	new_hunt()

func start_training() -> void:
	menu = false
	$HUD.show_fight()
	course = Training.new(lessons)
	practice_stage(0)

func practice_stage(stage: int) -> void:
	var keep_lock := hunt != null and hunt.training and hunt.target_locked
	hunt = course.prepare(config,stage)
	hunt.target_locked = keep_lock
	ending_ticks = 0
	pressed.clear()
	$Sound.silence()
	$Sound.scene("training")
	started = true
	render()

func new_hunt(room := {}) -> void:
	$Oasis.ghost = Vector2.ZERO
	course = null
	ending_ticks = 0
	var selected: Dictionary = config.duplicate() if room.is_empty() else room
	if room.is_empty():
		selected.enemy = roster[choice]
		if stages and not menu:
			stages.prepare(selected,roster)
	if selected.enemy.has("phases") and not selected.has("region"):
		selected.arena = selected.arena.duplicate()
		selected.arena.seconds = selected.enemy.seconds
		if selected.enemy.has("sanctum"):
			selected.world = chart.route.cfg
			selected.quick = true
			selected.storm = false
			selected.region = selected.world.biomes.back().duplicate(true)
			selected.region.merge(selected.enemy.sanctum,true)
			selected.arena.title = selected.region.name
			selected.arena.bounds = selected.region.bounds
			selected.advanced = config.advanced.duplicate(true)
			selected.advanced.pit.locations = selected.region.tar
		if selected.enemy.has("branch"):
			selected.world = chart.route.cfg
			selected.quick = true
			selected.storm = false
			for stage in chart.route.stages:
				if stage.art == selected.enemy.branch.region:
					selected.region = stage.duplicate()
					selected.region.boss = true
					selected.arena.title = stage.name
					selected.arena.bounds = stage.bounds
					selected.advanced = config.advanced.duplicate(true)
					selected.advanced.pit.locations = stage.get("tar",[])
					break
	if selected.enemy.has("phases") and not menu and practice < 0 and not selected.has("event"):
		if not (travelling and chart.route.daily):
			selected.enemy = memory.adapt(selected.enemy)
	equipment.reward = ""
	var hunt_seed := int(selected.arena.seed)
	if selected.enemy.get("late",false):
		hunt_seed += maxi(0,trial-1)
	hunt = Hunt.new(selected, hunt_seed,equipment.catalog.weapons[equipment.weapon],equipment.catalog.styles[equipment.style])
	if travelling:
		hunt.hp = chart.route.hp
	if selected.has("heal"):
		hunt.saved = stages.checkpoint
		hunt.materials = stages.stock if stages.on_path else maxi(stages.stock,int(stages.cfg.heal.get("boss_min",0)))
		if stages.life:
			hunt.hp = stages.life
		$HUD.teeth_count = stages.teeth
		$HUD.max_hp_cap = int(stages.cfg.progression.max_hp)
		$HUD.forge_cost = int(stages.cfg.progression.teeth.cost)
		if selected.has("path") and (stages.last_hp_gain > 0 or stages.last_teeth_drop > 0):
			var parts := PackedStringArray()
			if stages.last_hp_gain > 0:
				parts.append("+%d MAX HP" % stages.last_hp_gain)
			if stages.last_teeth_drop > 0:
				parts.append("+%d DINOSAUR TEETH" % stages.last_teeth_drop)
			$HUD.reward_banner_text = "   ·   ".join(parts)
			$HUD.reward_banner_ticks = 270
			stages.last_hp_gain = 0
			stages.last_teeth_drop = 0
	if not menu and practice<0:
		var known: int = campaign.state.seen.size()
		campaign.meet(hunt)
		if known!=campaign.state.seen.size():
			campaign.save(self)
	started = false
	pressed.clear()
	$Sound.silence()
	intro = 0
	if not menu:
		$Sound.scene("boss" if hunt.enemy.apex else "fight")
	if not menu and hunt.enemy.apex:
		if practice >= 0:
			hunt.enemy.apex.rehearse(hunt.enemy,practice,hunt)
		else:
			intro = int(hunt.enemy.cfg.intro)
			$Sound.play_cue(hunt.enemy.cfg.phase_cue)
		$Sound.score(hunt.enemy.cfg.layer,hunt.enemy.apex.phase)
	render()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		suspended = true
		pressed.clear()
		if hunt:
			hunt.commands.clear()
			hunt.pending.clear()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		suspended = false

func _input(event: InputEvent) -> void:
	if not hunt or suspended:
		return
	if OS.has_feature("web") and (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch) and event.pressed:
		$Sound.unlock_web()
	if settings.visible:
		if settings.handle(event):
			get_viewport().set_input_as_handled()
		return
	if shrine_forge.visible:
		if shrine_forge.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and not menu:
		mouse_aimed = true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		$Oasis.debug_enabled = not $Oasis.debug_enabled
		$Oasis.queue_redraw()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F1,KEY_PAUSE]:
		settings.open(not menu)
		get_viewport().set_input_as_handled()
		return
	if not stages and camp.input(event):
		get_viewport().set_input_as_handled()
		return
	if camp.ui.visible:
		return
	if chart.visible:
		if chart.handle(event):
			get_viewport().set_input_as_handled()
		return
	if travelling and event.is_action_pressed(bindings.exit):
		get_viewport().set_input_as_handled()
		if hunt.result:
			world_map()
		else:
			chart.pause_hunt()
		return
	if menu:
		if loadout.visible:
			if event.is_action_pressed(bindings.exit):
				close_loadout()
				get_viewport().set_input_as_handled()
			return
		if $HUD.cover.drills.visible:
			if event.is_action_pressed(bindings.exit):
				$HUD.cover.close_training()
			return
		if not $HUD.cover.guide.visible and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
			select_enemy(-1 if event.is_action_pressed("ui_left") else 1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(bindings.exit):
			if $HUD.cover.guide.visible:
				$HUD.cover.hide_guide()
			else:
				get_tree().quit()
		return
	if (hunt.enemy.apex or hunt.ecology) and event.is_action_pressed(bindings.exit):
		home()
		return
	if intro > 0:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed(bindings.attack):
			intro = 0
			get_viewport().set_input_as_handled()
			render()
		return
	if practice >= 0 and event.is_action_pressed(bindings.retry):
		reset()
		return
	if course and event.is_action_pressed(bindings.exit):
		home()
		return
	if course and not hunt.result and event.is_action_pressed(bindings.retry):
		practice_stage(course.retry_stage())
		return
	if event.is_action_pressed(bindings.exit):
		get_tree().quit()
	elif hunt.result and event.is_action_pressed(bindings.retry):
		next_hunt()
	elif not hunt.result:
		if stages != null and Stages.at_shrine(hunt) and not hunt.advanced.can_execute(hunt) and event.is_action_pressed(bindings.execute):
			shrine_forge.open(stages, equipment, config.spear)
			get_viewport().set_input_as_handled()
			return
		if hunt.data.has("heal") and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == OS.find_keycode_from_string(hunt.data.heal.key):
			pressed.heal = true
			return
		if hunt.ecology and event.is_action_pressed(bindings.cycle):
			hunt.ecology.cycle(hunt)
			get_viewport().set_input_as_handled()
			render()
			return
		if event.is_action_pressed(bindings.lock):
			hunt.target_locked = not hunt.target_locked
			if not hunt.target_locked:
				mouse_aimed = true
			return
		for key in ["dodge", "attack", "spin", "execute", "toss", "fury"]:
			if key == "toss" and hunt.kit.ability.kind != "pin":
				continue
			if course and key in ["execute","toss","fury"]:
				continue
			if event.is_action_pressed(bindings[key]):
				pressed[key] = true

func _physics_process(_delta: float) -> void:
	if suspended or chart.visible or camp.ui.visible or settings.visible or shrine_forge.visible:
		return
	if not menu and not intro and not hunt.result and not options.step():
		return
	if $HUD.reward_banner_ticks > 0 and not menu and not intro:
		$HUD.reward_banner_ticks = maxi(0, $HUD.reward_banner_ticks - 1)
	if intro > 0:
		intro -= 1
		render()
		return
	if hunt.result:
		var delay: int = hunt.enemy.cfg.death if hunt.enemy.apex and hunt.enemy.hp <= 0 else $Oasis.cfg.motion.death_ticks
		if ending_ticks < delay:
			ending_ticks += 1
			if hunt.enemy.apex:
				render()
			else:
				$Oasis.present(hunt,false)
		elif hunt.data.has("heal") and not (hunt.data.get("finale",false) and hunt.result == "Hunt complete"):
			next_hunt()
		return
	if menu:
		render()
		return
	var move := Input.get_vector(bindings.left, bindings.right, bindings.up, bindings.down)
	var pointer: Vector2 = hunt.enemy.pos if hunt.target_locked else $Oasis.ground_mouse()
	var direction := hunt.pos.direction_to(pointer)
	if not started:
		started = not pressed.is_empty() or not move.is_zero_approx()
		if (started or mouse_aimed or hunt.target_locked) and not direction.is_zero_approx():
			hunt.aim = direction
		elif hunt.enemy and hunt.pos.distance_squared_to(hunt.enemy.pos) > 0.001:
			hunt.aim = hunt.pos.direction_to(hunt.enemy.pos)
	if started:
		var command := pressed.duplicate()
		command.move = move
		command.aim = direction
		command.distance = hunt.pos.distance_to(pointer)
		command.held = Input.is_action_pressed(bindings.attack)
		var previous_phase: int = hunt.enemy.apex.phase if hunt.enemy.apex else -1
		hunt.advance(command)
		events.emit_from_hunt(hunt)
		if hunt.data.has("path") and hunt.saved and not stages.checkpoint:
			stages.checkpoint = true
			stages.save_state()
		$Sound.feedback(hunt)
		campaign.track(self)
		equipment.observe(hunt)
		if travelling and hunt.result:
			chart.route.resolve(hunt)
			if chart.route.current().get("true_final",false):
				unlock_regent()
		if hunt.enemy.apex:
			if hunt.result:
				memory.remember(hunt)
				$Sound.score("")
				if hunt.enemy.hp <= 0:
					$Sound.play_cue(hunt.enemy.cfg.break_cue)
			elif hunt.enemy.apex.phase != previous_phase:
				$Sound.score(hunt.enemy.cfg.layer,hunt.enemy.apex.phase)
		if hunt.result:
			$Sound.scene("menu")
			campaign.conclude(self)
		if course:
			var updated := course.update(hunt)
			if updated != hunt:
				$Sound.silence()
				updated.target_locked = hunt.target_locked
				hunt = updated
		pressed.clear()
		for cue in hunt.cues:
			$Sound.play_cue(cue)
		hunt.cues.clear()
	render()

func render() -> void:
	$Oasis.intro = intro
	$HUD.intro = intro
	$HUD.ending = ending_ticks
	$Oasis.course = course
	$Oasis.present(hunt,menu)
	if loadout.visible or camp.ui.visible or shrine_forge.visible:
		return
	if stages:
		$HUD.teeth_count = stages.teeth
	$HUD.reward = equipment.reward
	$HUD.update_hunt(hunt,started,$Oasis.to_global($Oasis.screen(hunt.enemy.pos)),$Oasis.to_global($Oasis.screen(hunt.pos)),course)
	camp.present()
