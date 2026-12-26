extends SceneTree
var arena: TextureRect
var game
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	for key in ProjectSettings.get_property_list():
		var id: String = key.name
		if "angle" in id or "compatibility/driver" in id or "vsync" in id or "intel" in id:
			print(id," ",str(ProjectSettings.get_setting(id)).left(100))
	arena = TextureRect.new()
	arena.texture = load("res://assets/sunscar.png")
	arena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arena.size = Vector2(1600,900)
	root.add_child(arena)
	for mode in ["bare","arena","menu","combat","no_scene","no_hud"]:
		arena.visible = mode=="arena"
		match mode:
			"menu":
				game = load("res://main.tscn").instantiate()
				root.add_child(game)
			"combat":
				game.reset()
			"no_scene":
				game.get_node("Oasis").hide()
			"no_hud":
				game.get_node("Oasis").show()
				game.get_node("HUD").hide()
		for i in 6:
			await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		for i in 26:
			await RenderingServer.frame_post_draw
		print(mode," ms ",snappedf((Time.get_ticks_usec()-start)/26000.0,0.01)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
