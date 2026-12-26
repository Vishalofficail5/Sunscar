extends SceneTree
## Headless geometry and content checks. These cannot verify the rendered image.
var checks := 0
var failed := 0

func verify(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(description)
	else:
		print("PASS ", description)

func _initialize() -> void:
	call_deferred("run_checks")

func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var pos := root.get_final_transform() * point
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event)

func check_assets() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	var ids := {}
	var valid := true
	var files := {}
	for item in list:
		valid = valid and not ids.has(item.id) and not item.licence.is_empty() and not item.origin.is_empty()
		ids[item.id] = true
		files[item.path] = true
		var resource = load(item.path)
		valid = valid and resource != null and item.frames > 0 and item.directions > 0
		if resource is Texture2D:
			valid = valid and resource.get_size() == Vector2(item.size[0],item.size[1])
		if resource is AudioStreamWAV:
			valid = valid and resource.mix_rate == item.size[0]
		if resource is Theme:
			valid = valid and FileAccess.get_file_as_bytes(item.path).size() == int(item.size)
	for folder in ["res://assets/","res://assets/audio/"]:
		for path in DirAccess.get_files_at(folder):
			if path.get_extension() in ["png","wav","tres"]:
				valid = valid and files.has(folder+path)
	verify(valid and ids.has("spear") and ids.has("sword") and ids.has("hare_warden") and ids.has("boss_gate") and ids.has("shrine") and ids.has("ruin_block") and ids.has("cracked_wall") and ids.has("spike_rock") and ids.has("camp_bg") and ids.has("rivals") and ids.has("eclipse") and ids.has("club") and ids.has("twins") and ids.has("sling") and ids.has("footfall") and ids.has("undertow") and ids.has("ashfall") and ids.has("nightbloom") and ids.has("blight") and ids.has("titan") and ids.has("thunderhead") and ids.has("dusk") and ids.has("crosswind") and ids.has("bellower") and ids.has("bonebeat") and ids.has("brine") and ids.has("tideline") and ids.has("kiln") and ids.has("anvil") and ids.has("regent") and ids.has("umbra") and ids.has("grove") and ids.has("drums") and ids.has("alarm") and ids.size() == 62,"all 62 assets registered, sized and loadable")
	var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for biome in regions.biomes:
		verify(ids.has(biome.art),"registered region "+biome.name)
	var ecology: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ecology.json"))
	var variants := {}
	for item in list:
		variants.merge(item.get("variants",{}))
	for entry in ecology.species:
		verify(variants.get(entry.art,-1) == entry.pose,"registered pose for "+entry.name)
	var sheet := Image.new()
	var decoded := sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/cast.png"))
	valid = decoded == OK
	for i in 20:
		var region := sheet.get_region(Rect2i(314*(i%4),314*(i/4),314,314)).get_used_rect()
		valid = valid and region.size.y > 200 and region.position.x > 0 and region.position.y > 0 and region.end.x < 313 and region.end.y < 313
	verify(valid,"20 framed poses with transparent gutters")
	var beasts := Image.new()
	valid = beasts.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/rivals.png")) == OK
	for i in 12:
		var rect := beasts.get_region(Rect2i(i%4*314,i/4*314,313,313)).get_used_rect()
		valid = valid and rect.size.y > 170 and rect.position.x > 0 and rect.end.x < 313
	verify(valid,"12 rival poses with transparent gutters")
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/oasis.json")).cast
	var aligned := true
	for row in 4:
		for col in 4:
			var point: Array = cast.grips[row][col]
			aligned = aligned and sheet.get_pixel(col*314+int(point[0]),row*314+int(point[1])).a > 0.9
	verify(aligned,"all 16 spear grips land on opaque pose pixels")
	var hand: Array = cast.forward_hand
	verify(sheet.get_pixel(int(hand[0]),314+int(hand[1])).a > 0.9 and absf(hand[1]-cast.grips[1][0][1]) < 10,
		"menu hands form a level two-handed grip")

func check_camera(world, h) -> void:
	var covered := true
	var framed := true
	var inverse := true
	for i in 32:
		h.pos = h.center + Vector2.from_angle(i*TAU/32) * h.bounds
		for j in 32:
			h.enemy.pos = h.center + Vector2.from_angle(j*TAU/32) * h.bounds
			h.shake = Vector2.from_angle(i+j)*9
			h.velocity = Vector2.from_angle(i)*325
			world.present(h,false)
			var view := Rect2(world.to_global(Vector2(-10,-6)),world.scale*Vector2(1620,912))
			covered = covered and view.encloses(Rect2(0,0,1600,900))
			for actor in [h.pos,h.enemy.pos]:
				var p: Vector2 = world.to_global(world.screen(actor))
				framed = framed and Rect2(99,177,1402,612).has_point(p)
				inverse = inverse and world.ground_at(p).distance_to(actor) < 0.001
	verify(covered,"arena covers viewport across 1024 edge pairs")
	verify(framed,"both fighters in bounds at maximum shake")
	verify(inverse,"pointer projection round trips under zoom and shake")
	h.pos = h.center
	h.enemy.pos = h.center + Vector2.DOWN * 92
	world.present(h,false)
	var behind: bool = world.hunter_first
	h.enemy.pos = h.center + Vector2.UP * 92
	world.present(h,false)
	verify(behind and not world.hunter_first,"depth reverses at ground crossing")

func sizes(ui: Control) -> bool:
	var ok := true
	for item in ui.find_children("*","Label",true,false):
		var label := item as Label
		var rect := label.get_global_rect()
		if not Rect2(0,0,1600,900).encloses(rect):
			print("Out of bounds ",label.text," ",rect)
			ok = false
	return ok

func run_checks() -> void:
	check_assets()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	game.suspended = false
	var ui = game.get_node("HUD")
	var world = game.get_node("Oasis")
	verify(sizes(ui.layer),"menu and control label bounds")
	click(ui.cover.start)
	await process_frame
	verify(not game.menu and not game.started, "mouse selects hunt without attacking")
	if game.menu:
		game.reset()
	check_camera(world,game.hunt)
	game.reset()
	game.hunt.counter_left = 30
	game.render()
	await process_frame
	verify(ui.prompt.visible and sizes(ui.layer),"counter and HUD label bounds")
	game.hunt.result = "Hunt complete"
	game.render()
	await process_frame
	verify(ui.end_box.visible and ui.retry.has_focus() and sizes(ui.layer),"victory panel layout and retry focus")
	click(ui.retry)
	await process_frame
	verify(not game.started and not game.hunt.result and ui.fight.visible,"mouse retry restores encounter")
	game.hunt.result = "Time expired"
	game.render()
	await process_frame
	click(ui.end_box.get_child(-1))
	await process_frame
	verify(game.menu and ui.cover.visible and ui.cover.start.has_focus(),"result returns to main menu")
	game.queue_free()
	await process_frame
	print(checks," presentation checks, ",failed," failed")
	if not failed:
		print("M2_LAYOUT_OK")
	quit(1 if failed else 0)
