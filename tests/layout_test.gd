extends SceneTree
const W = preload("res://ui/widgets.gd")
## Use logical canvas bounds for layout and the physical viewport for pixel checks.
var game
var failures := 0
var screens := 0
var checks := 0
var surface: Viewport
var actual := Vector2i.ZERO
var capture := "--review" in OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("run")

func inspect(id: String,shot := "") -> void:
	await process_frame
	await process_frame
	screens += 1
	var seen := []
	for item in game.get_node("HUD").layer.find_children("*","Control",true,false):
		if not item.is_visible_in_tree():
			continue
		var caption := ""
		var width := 0.0
		var box: Rect2 = item.get_global_rect()
		var font: Font = item.get_theme_font("font")
		if item is Label and item.text:
			caption = item.text
			var size: int = item.get_theme_font_size("font_size")
			var text_size := font.get_multiline_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
			width = text_size.x
			box = Rect2(box.get_center()-text_size*0.5,text_size)
			if item.horizontal_alignment==HORIZONTAL_ALIGNMENT_LEFT:
				box.position.x = item.get_global_rect().position.x
			if text_size.y>item.size.y+2:
				failures += 1
				print("HEIGHT ",id," ",caption)
		elif item is W.Choice:
			caption = item.caption
			width = item.get_theme_default_font().get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,22 if item.primary else 19).x+65
		else:
			continue
		checks += 1
		if not Rect2(-1,-1,1602,902).encloses(box) or width>item.size.x+1:
			failures += 1
			print("BOUNDS ",id," ",caption," ",width,"/",item.size.x," ",box)
		if not game.settings.visible or game.settings.is_ancestor_of(item):
			for other in seen:
				if box.grow(-2).intersects(other[0].grow(-2)):
					print("OVERLAP ",id," ",caption," & ",other[1])
					failures += 1
			seen.append([box,caption])
	if DisplayServer.get_name()!="headless" and capture and shot!="":
		await RenderingServer.frame_post_draw
		var img := surface.get_texture().get_image()
		print("GL capture ",shot," ",img.get_size())
		if img.get_size()!=actual:
			failures += 1
		img.resize(960,540,Image.INTERPOLATE_LANCZOS)
		if img.save_png("res://qa/m13"+shot+".png")!=OK:
			failures += 1

func run() -> void:
	surface = root
	actual = DisplayServer.window_get_size()
	# On smaller displays the OS clamps larger windows. Render to a native GL texture instead.
	if "--1080" in OS.get_cmdline_user_args():
		actual = Vector2i(1920,1080)
		var target := SubViewport.new()
		target.size = actual
		target.size_2d_override = Vector2i(1600,900)
		target.size_2d_override_stretch = true
		target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(target)
		surface = target
	print("LAYOUT ",actual," ",RenderingServer.get_video_adapter_name())
	game = load("res://main.tscn").instantiate()
	surface.add_child(game)
	game.suspended = false
	game.set_physics_process(false)
	var hud = game.get_node("HUD")
	await inspect("Title","-menu" if actual.y==720 else "")
	hud.cover.show_guide()
	await inspect("Guide")
	hud.cover.hide_guide()
	game.settings.open()
	for i in 4:
		game.settings.choose(i)
		await inspect("Tab "+str(i),["-access","","-mix","-keys"][i] if actual.y==720 else "")
	game.settings.dismiss(false)
	var original: Dictionary = game.options.keys.duplicate()
	game.options.keys.merge({"lock":"Mouse3","cycle":"Mouse8","attack":"Backspace","spin":"PageDown",
		"dodge":"Mouse9","toss":"Insert","fury":"Delete","up":"Up","left":"Left","down":"Down","right":"Right"},true)
	game.options.apply()
	hud.cover.show_guide()
	await inspect("Remapped guide")
	hud.cover.hide_guide()
	game.start_training()
	await inspect("Remapped footwork")
	game.home()
	game.options.keys = original
	game.options.apply()
	game.camp.open()
	await inspect("Camp")
	game.camp.ui.close()
	game.world_map()
	await inspect("Trail")
	game.chart.open_build()
	await inspect("Build")
	game.chart.build_panel.close()
	game.home()
	game.open_loadout()
	await inspect("Gear")
	game.close_loadout()
	game.start_training()
	for i in 8:
		game.practice_stage(i)
		await inspect("Lesson "+str(i))
	game.home()
	game.options.values.contrast = 1
	game.options.apply()
	game.reset()
	game.started = true
	var h = game.hunt
	h.pos = h.center-Vector2(83,0)
	h.enemy.pos = h.center+Vector2(69,0)
	h.enemy.lock_attack(h,"bite","clack")
	h.enemy.left = 12
	game.render()
	await inspect("Bite","-fight" if actual.y==1080 else "")
	h.result = "Time expired"
	game.render()
	await inspect("Result")
	game.home()
	game.select_enemy(-1)
	game.reset()
	game.intro = 90
	game.render()
	await inspect("Intro")
	game.intro = 0
	game.started = true
	for i in 54:
		game._physics_process(1/60.0)
	await inspect("Apex","-boss" if actual.y==1080 else "")
	game.queue_free()
	await process_frame
	print(checks," layout checks, ",failures," failed across ",screens," screens")
	if failures==0:
		print("M13_LAYOUT_OK")
	quit(1 if failures else 0)
