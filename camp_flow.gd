extends RefCounted
const W = preload("res://ui/widgets.gd")
var g
var ui := preload("res://ui/camp.gd").new()
var hud
var stats: Button
var supplies: Label
var meta

func setup(game,resources: Dictionary,path: String) -> void:
	g = game
	hud = g.get_node("HUD")
	meta = g.campaign
	meta.setup(g,path)
	ui.setup(g,resources)
	ui.launch.connect(launch)
	hud.cover.camp_requested.connect(open)
	stats = W.Choice.new(hud.end_box,Rect2(603,660,394,58),"Run summary",summary)
	hud.end_box.move_child(stats,-2)
	supplies = W.label(hud.end_box,Rect2(446,204,708,44),23,"",W.SEA,1)
	supplies.add_theme_color_override("font_outline_color",W.DARK)
	supplies.add_theme_constant_override("outline_size",8)
	hud.end_box.move_child(supplies,-2)
	stats.hide()
	if meta.state.trail and not g.chart.route.ended:
		hud.cover.world_button.caption = "CONTINUE   /   WORLD MAP"

func open() -> void:
	hud.cover.hide()
	ui.results = false
	ui.open()

func summary() -> void:
	ui.results = true
	ui.open(5)

func input(event: InputEvent) -> bool:
	if ui.visible:
		if event.is_action_pressed("ui_cancel"):
			ui.close()
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode>=KEY_1 and event.keycode<=KEY_6:
			ui.open(event.keycode-KEY_1)
		else:
			return false
		return true
	if g.menu and hud.cover.choices.is_visible_in_tree() and event is InputEventKey and event.pressed and event.keycode==KEY_C:
		open()
		return true
	return false

func launch(id: String) -> void:
	ui.hide()
	g.home()
	match id:
		"continue","new","daily":
			if id!="continue":
				var r = g.chart.route
				var seed_id: int = meta.day if id=="daily" else (int(meta.world.seed) if r.daily else r.seed_id+1)
				g.chart.start_route(seed_id,id=="daily")
			g.world_map()
		"rush":
			if meta.state.clear:
				meta.series = meta.Journal.new()
				meta.rush = 0
				rush_room()
		"Practice totem":
			g.menu = false
			g.get_node("Oasis").ghost = Vector2.ZERO
			hud.show_fight()
			var config: Dictionary = g.lessons.duplicate(true)
			config.lessons = [{"id":"dojo","label":"Parry dojo","range":130,"hint":"Press {spin} just before the ring closes."}]
			g.course = preload("res://simulation/dojo.gd").new(config)
			g.practice_stage(0)
		_:
			var slot: int = g.roster.find(meta.entries[id])
			if slot>=0:
				g.select_enemy(slot-g.choice)
				if g.roster[slot].has("phases"):
					hud.cover.open_training()
				else:
					g.reset()

func rush_room() -> void:
	var id: String = meta.cfg.rush[meta.rush]
	g.choice = g.roster.find_custom(func(e): return e.get("id","")==id)
	g.practice = -1
	meta.series.begin(id,{})
	g.reset()

func advance_rush() -> void:
	if g.hunt.result=="Hunt complete" and meta.rush+1<meta.cfg.rush.size():
		meta.rush += 1
		rush_room()
	else:
		g.home()

func present() -> void:
	if not hud.end_box.visible:
		return
	var r = g.chart.route
	stats.visible = g.travelling and r.ended
	supplies.text = meta.notice if g.travelling else ""
	if meta.rush>=0:
		var more: bool = g.hunt.result=="Hunt complete" and meta.rush+1<meta.cfg.rush.size()
		stats.visible = not more
		hud.retry.caption = "NEXT BOSS" if more else "MAIN MENU"
		hud.retry.queue_redraw()
		hud.earned.text = "BOSS RUSH   /   %d of %d     •     %d points" % [meta.rush+1,meta.cfg.rush.size(),meta.series.totals.score]
