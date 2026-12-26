extends Control
const W = preload("res://ui/widgets.gd")
var camp_button: Button
signal camp_requested
signal settings_requested
signal start_requested
var key_labels := []
signal map_requested
var world_button: Button
signal loadout_requested
var outfitter: Button
signal training_requested
signal practice_requested(phase: int)
signal exit_requested
var drills := Control.new()
var phase_buttons: Array[Button] = []
var apex_selected := false
var normal_training: String
var choices := Control.new()
var quarry := preload("res://ui/quarry.gd").new()
var guide := Control.new()
var start: Button
var training: Button
var controls: Button
var back: Button
var shade := GradientTexture2D.new()

func setup(menu: Dictionary, keys: Dictionary) -> void:
	size = Vector2(1600,900)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0,0.26,0.42,0.63,1])
	grad.colors = PackedColorArray([Color("170f1bfa"),Color("211420f2"),Color("231623a6"),Color("37132609"),Color("3c1b300c")])
	shade.gradient = grad
	shade.width = 512
	shade.height = 2
	add_child(choices)
	add_child(guide)
	add_child(drills)
	drills.size = size
	drills.hide()
	normal_training = menu.training
	choices.size = size
	guide.size = size
	quarry.build(choices)
	W.label(choices,Rect2(32,209,654,154),110,menu.title,W.BONE,4,1.7)
	W.label(choices,Rect2(54,362,610,42),20,menu.kicker,W.GOLD,6,0.5)
	start = W.Choice.new(choices,Rect2(152,439,414,67),menu.start,start_requested.emit,true)
	world_button = W.Choice.new(choices,Rect2(152,512,414,47),"World Map",map_requested.emit)
	outfitter = W.Choice.new(choices,Rect2(152,565,414,47),"Loadout",loadout_requested.emit)
	training = W.Choice.new(choices,Rect2(152,618,414,47),menu.training,open_training)
	controls = W.Choice.new(choices,Rect2(152,671,414,47),menu.guide,show_guide)
	W.Choice.new(choices,Rect2(152,724,246,47),"F1   Settings",settings_requested.emit)
	W.Choice.new(choices,Rect2(408,724,158,47),menu.quit,exit_requested.emit)
	camp_button = W.Choice.new(choices,Rect2(152,800,414,55),"C   /   Hunter's camp",camp_requested.emit,true)
	W.label(guide,Rect2(52,194,614,82),46,menu.guide.to_upper(),W.BONE,4,1.1)
	var rows := [
		[keys.up+keys.left+keys.down+keys.right,"Move"],
		["Mouse","Aim weapon"],
		[keys.lock+" / "+keys.cycle,"Lock target  /  cycle in packs"],
		[keys.attack,"Strike  /  hold to charge"],
		[keys.spin,"Spin  /  parry  /  reflect"],
		[keys.dodge,"Dodge"],
		[keys.attack,"Counter when prompted"],
		[keys.toss,"Spear only  /  throw to pin"],
		[keys.dodge,"Dash to retrieve spear"],
		[keys.execute,"Execute staggered prey"],
		[keys.fury,"Activate full Fury"],
		[keys.retry,"Retry after the hunt"],
		[keys.exit,"Exit the hunt"]]
	for i in rows.size():
		var y := 270+i*32
		key_labels.append(W.label(guide,Rect2(69,y,187,32),19,rows[i][0],W.GOLD,1,0.8))
		var explanation := W.label(guide,Rect2(262,y,387,32),20,rows[i][1])
		explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	back = W.Choice.new(guide,Rect2(152,697,414,62),menu.back,hide_guide,true)
	guide.hide()
	start.grab_focus()

func rebind(keys: Dictionary) -> void:
	var labels := [" ".join([keys.up,keys.left,keys.down,keys.right]),"Mouse",keys.lock+" / "+keys.cycle,keys.attack,keys.spin,keys.dodge,keys.attack,keys.toss,keys.dodge,keys.execute,keys.fury,keys.retry,keys.exit]
	if labels[0].length()>14:
		labels[0] = "F1 / Controls"
	for i in labels.size():
		key_labels[i].text = labels[i]

func phase_names(cfg: Dictionary) -> void:
	for i in phase_buttons.size():
		var button = phase_buttons[i]
		button.visible = i < cfg.phases.size()
		if button.visible:
			button.caption = "%02d    /    %s" % [i+1,cfg.phases[i].name.to_upper()]
			button.queue_redraw()

func build_phases(cfg: Dictionary) -> void:
	W.label(drills,Rect2(28,233,666,72),42,"BOSS PRACTICE",W.BONE,3,1.1)
	W.label(drills,Rect2(24,313,670,44),19,"Choose your starting phase",W.GOLD,1)
	for i in cfg.phases.size():
		var text := "%02d    /    %s" % [i+1,cfg.phases[i].name]
		phase_buttons.append(W.Choice.new(drills,Rect2(136,389+79*i,446,64),text,practice_requested.emit.bind(i)))
	W.Choice.new(drills,Rect2(136,645,446,62),"Back",close_training)

func offer_practice(enabled: bool) -> void:
	apex_selected = enabled
	training.caption = "BOSS PRACTICE" if enabled else normal_training.to_upper()
	training.queue_redraw()

func open_training() -> void:
	if not apex_selected:
		training_requested.emit()
		return
	choices.hide()
	drills.show()
	phase_buttons[0].grab_focus()

func close_training() -> void:
	drills.hide()
	choices.show()
	training.grab_focus()

func show_guide() -> void:
	choices.hide()
	guide.show()
	back.grab_focus()

func hide_guide() -> void:
	guide.hide()
	choices.show()
	controls.grab_focus()

func show_home() -> void:
	drills.hide()
	show()
	guide.hide()
	choices.show()
	start.grab_focus()

func _draw() -> void:
	draw_texture_rect(shade,Rect2(0,0,1600,900),false)
	var origin := Vector2(359,138)
	W.crest(self,origin,62,W.GOLD)
	for side in [-1.0,1.0]:
		var ray := Vector2(side,0)
		draw_line(origin+ray*77,origin+ray*213,W.GOLD,1.5,true)
		draw_line(origin+ray*86+Vector2.DOWN*5,origin+ray*179+Vector2.DOWN*5,Color("ab735190"),1.2,true)
		draw_colored_polygon(PackedVector2Array([origin+ray*220,origin+ray*229+Vector2.UP*5,origin+ray*238,origin+ray*229+Vector2.DOWN*5]),W.GOLD)
		for i in 5:
			var p := Vector2(359 + side*(21 + i*17),791)
			draw_line(p-Vector2(3,4),p+Vector2(3,4),Color("b6814a"),2,true)
	draw_circle(Vector2(359,791),5,W.GOLD)
