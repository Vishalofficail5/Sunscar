extends Control
const W = preload("res://ui/widgets.gd")
const Trail = preload("res://simulation/route.gd")
var painter := preload("res://ui/trail_art.gd").new()
var route: Trail
var art: Dictionary
var lane := 0
var room := ""
var confirm := ""
var go: Button
var back: Button
var reroll: Button
var visit_event: Button
var build_btn: Button
var build_panel := preload("res://ui/builds.gd").new()
var panel := preload("res://ui/events.gd").new()
var secrets := {}
signal checkpoint
signal restarted(fresh,daily: bool)
signal depart(index: int)
signal leave
signal retreat
var paused := false

func build(layer: Control, resources: Dictionary, data: Dictionary) -> void:
	art = resources
	route = Trail.new(data,int(data.seed))
	size = layer.size
	layer.add_child(self)
	go = W.Choice.new(self,Rect2(1203,662,330,66),"Enter hunt",accept,true)
	back = W.Choice.new(self,Rect2(1203,753,330,54),"Main menu",close)
	reroll = W.Choice.new(self,Rect2(1289,44,256,54),"New seed",restart.bind(true))
	secrets.scout = W.Choice.new(self,Rect2(783,44,230,54),"Hidden vault",visit.bind("scout"))
	secrets.storm = W.Choice.new(self,Rect2(1023,44,245,54),"Relic chamber",visit.bind("storm"))
	visit_event = W.Choice.new(self,Rect2(533,44,240,54),"Events",open_events,true)
	build_btn = W.Choice.new(self,Rect2(881,834,281,50),"B   Build",open_build)
	build_panel.build(self,art)
	build_panel.finished.connect(after_event)
	panel.build(self,art)
	panel.finished.connect(after_event)
	hide()

func open_build() -> void:
	if not build_btn.visible:
		return
	for item in [go,back,reroll,visit_event,secrets.scout,secrets.storm,build_btn]:
		item.hide()
	build_panel.open(route)

func open_events() -> void:
	panel.open(route)
	if panel.visible:
		for item in [go,back,reroll,visit_event,secrets.scout,secrets.storm,build_btn]:
			item.hide()

func after_event(fight: bool) -> void:
	if fight:
		depart.emit(lane)
	else:
		checkpoint.emit()
		lane = mini(lane,route.current().paths.size()-1)
		refresh()

func pause_hunt() -> void:
	paused = true
	lane = route.lane
	room = ""
	confirm = ""
	show()
	refresh()

func open_map() -> void:
	paused = false
	show()
	room = ""
	confirm = ""
	lane = 0
	refresh()

func refresh() -> void:
	go.show()
	back.show()
	var modal := room != "" or confirm != ""
	reroll.visible = not modal and not paused
	build_btn.visible = not modal and not paused and not route.ended
	build_btn.caption = "B   BUILD   /   %d" % route.build.queue.size() if route.build.queue else "B   BUILD"
	build_btn.primary = not route.build.queue.is_empty()
	build_btn.queue_redraw()
	var stops := route.events.available(route)
	visit_event.visible = not modal and not paused and not stops.is_empty()
	visit_event.caption = "V   EVENTS   %d" % stops.size()
	visit_event.queue_redraw()
	for key in secrets:
		secrets[key].visible = key in route.secrets and not modal and not paused
	go.caption = "RETRY SEED" if route.ended else "ENTER HUNT"
	if room:
		go.caption = "TAKE RELIC"
	if confirm:
		go.caption = "START OVER"
	back.caption = "BACK" if modal else "MAIN MENU"
	if paused:
		go.caption = "RESUME"
		back.caption = "END RUN" if confirm else "RETREAT"
	go.grab_focus()
	go.queue_redraw()
	back.queue_redraw()
	queue_redraw()

func visit(key: String) -> void:
	if key in route.secrets:
		room = key
		refresh()

func restart(new_seed: bool) -> void:
	if (route.turn>0 or route.build.fought or route.relics or route.build.vows or route.build.mask) and not route.ended and not confirm:
		confirm = "new" if new_seed else "same"
		refresh()
		return
	start_route(route.seed_id+int(new_seed),route.daily and not new_seed)

func start_route(seed_id: int,daily: bool) -> void:
	route = Trail.new(route.cfg,seed_id,route)
	restarted.emit(route,daily)
	checkpoint.emit()
	open_map()

func accept() -> void:
	if paused:
		paused = false
		hide()
	elif room:
		route.claim(room)
		checkpoint.emit()
		room = ""
		refresh()
	elif confirm or route.ended:
		restart(confirm == "new")
	else:
		depart.emit(lane)

func close() -> void:
	if paused:
		if confirm:
			retreat.emit()
		else:
			confirm = "retreat"
			refresh()
	elif room or confirm:
		room = ""
		confirm = ""
		refresh()
	else:
		hide()
		leave.emit()

func handle(event: InputEvent) -> bool:
	if build_panel.visible:
		return build_panel.handle(event)
	if panel.visible:
		return panel.handle(event)
	if event.is_action_pressed("ui_cancel"):
		if paused:
			accept()
		else:
			close()
		return true
	if paused or room or confirm:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_B:
				open_build()
				return true
			KEY_V:
				if visit_event.visible:
					open_events()
					return true
			KEY_R:
				restart(false)
				return true
			KEY_N:
				restart(true)
				return true
	if not route.ended and (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		var back_step := event.is_action_pressed("ui_up") or event.is_action_pressed("ui_left")
		lane = posmod(lane+(-1 if back_step else 1),route.current().paths.size())
		refresh()
		return true
	return false

func _gui_input(event: InputEvent) -> void:
	if panel.visible or build_panel.visible or paused or room or confirm or route.ended:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for k in route.current().paths.size():
			var p: Vector2 = painter.node(self,route.choices.size(),k)
			var hit := Rect2(p-Vector2(95,53),Vector2(190,135))
			if route.current().paths.size()==4:
				hit = Rect2(p-Vector2(38,33),Vector2(201,66))
			if hit.has_point(event.position):
				lane = k
				refresh()
				accept_event()
				return

func words(x: float,y: float,message: String,fs: int,ink: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,5,W.DARK)
	draw_string(font,Vector2(x,y),message,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,ink)

func _draw() -> void:
	var b := route.current()
	var modal := room != "" or confirm != ""
	var art_id: String = route.stages[route.choices.size()-1].art if room else b.art
	draw_texture_rect(art[art_id],Rect2(0,0,1600,900),false,Color("463449"))
	draw_rect(Rect2(0,0,1600,900),Color("130c1ac9"))
	W.crest(self,Vector2(92,70),43,W.GOLD)
	words(165,67,"DAILY HUNT" if route.daily else "THE HUNTING TRAIL",34,W.BONE)
	words(166,99,"SEED  %d     /     %d HP     /     %05d PTS" % [route.seed_id,route.hp,route.score],18,W.GOLD)
	if modal:
		chamber(art_id)
		return
	painter.chart(self)
	var ink := Color(b.accent)
	var path: Array = b.paths[lane]
	var label: String = path[0]
	var warning: String = b.hint
	var detail := "   +   ".join(path.slice(1))
	if b.get("boss",false):
		detail = "Apex hunt"
		if b.get("true_final",false):
			detail = "True final boss   /   Boss Practice unlocked"
		elif route.build.vows:
			warning = "Break a part and win under a Vow to reveal the hidden hunt."
	elif route.cfg.get("apexes",{}).has(path[1]):
		var apex: Dictionary = route.cfg.apexes[path[1]]
		detail = apex.get("rank","Apex")+"   /   "+apex.name+"   /   +1 amber per fossil"
		warning = apex.advice
	if route.elite == Vector2i(route.choices.size(),lane):
		detail += "   +   Wayfarer"
	if route.ended:
		label = "Trail complete" if route.won else "The trail ends"
		detail = "Cleared %d of %d hunts" % [route.choices.size()-route.choices.count(-1),route.stages.size()]
		if b.get("true_final",false):
			label = "The stars return" if route.won else "The Regent prevails"
			detail = "True final boss defeated" if route.won else "Sun Eater defeated"
		warning = "Retry this seed or start a new trail."
	W.Ornament.plaque(self,Rect2(48,604,1119,211),Color("20131ded"),ink)
	draw_texture_rect(art[art_id],Rect2(64,621,314,177),false,Color(b.tint))
	words(410,643,b.name.to_upper()+"    /    "+b.day.to_upper(),18,ink)
	words(410,692,label,36,W.BONE)
	words(410,733,detail,21,W.SEA)
	words(410,783,warning,20,W.BONE)
	var held := "%d relics   /   Tier %d   /   %s" % [route.relics.size(),route.build.vows.size(),route.build.mask.capitalize()+" mask" if route.build.mask else "No mask"]
	words(1207,625,held,16,W.SEA)
	words(1207,593,"%d amber   /   %d teeth%s" % [route.events.amber,route.events.teeth,"   /   Cursed" if route.events.cursed else ""],17,W.GOLD)
	if route.events.message and not paused:
		words(56,592,route.events.message,18,W.SEA)
	words(55,862,"Esc or Enter to resume" if paused else "Arrows   Select    /    Enter   Travel    /    Tab   Buttons    /    R   Restart",18,W.BONE)
	words(1204,862,"!    Wandering elite",19,Color("ff9572"))

func chamber(art_id: String) -> void:
	W.Ornament.plaque(self,Rect2(53,148,1494,414),W.DARK,W.GOLD)
	draw_texture_rect_region(art[art_id],Rect2(61,156,1478,398),Rect2(0,0,art[art_id].get_width(),art[art_id].get_height()*0.48),Color("97748f"))
	draw_texture_rect(art.falloff,Rect2(360,100,880,480),false,Color("231530df"))
	W.crest(self,Vector2(800,345),154,W.GOLD)
	if confirm:
		words(65,691,"Abandon this trail?",42,W.BONE)
		words(65,769,"Leaving ends this run and its relic effects.",25,W.GOLD)
	else:
		var item: Dictionary = route.cfg.relics[room]
		painter.text(self,Vector2(800,345),"EYE" if room == "scout" else "STORM",23,W.SEA)
		words(64,651,"HIDDEN VAULT" if room == "scout" else "FLAWLESS   /   RELIC CHAMBER",20,W.GOLD)
		words(64,716,item.name,44,W.BONE)
		words(64,769,item.text,25,W.SEA)
