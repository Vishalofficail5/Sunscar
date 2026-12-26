extends Control
const W = preload("res://ui/widgets.gd")
signal finished(fight: bool)
var route
var art: Dictionary
var rooms: Array
var tab := 0
var relic := 0
var pending := -1
var buttons := []
var tabs := []
var target: Button
var cancel: Button
var submit: Button

func build(parent: Control, assets: Dictionary) -> void:
	art = assets
	size = parent.size
	parent.add_child(self)
	for i in 2:
		tabs.append(W.Choice.new(self,Rect2(74+i*351,43,334,58),"",select.bind(i)))
	for i in 4:
		buttons.append(W.Choice.new(self,Rect2(596,293+i*95,274,64),"",choose.bind(i)))
	target = W.Choice.new(self,Rect2(596,706,400,58),"",cycle)
	submit = W.Choice.new(self,Rect2(596,565,319,64),"Confirm",commit,true)
	cancel = W.Choice.new(self,Rect2(1222,774,282,58),"Map",close)
	hide()

func open(trail) -> void:
	rooms = trail.events.available(trail)
	if not rooms:
		return
	route = trail
	relic = 0
	show()
	select(0)

func selected() -> String:
	return route.relics[relic] if route.relics else ""

func select(index: int) -> void:
	tab = index
	pending = -1
	var room: Dictionary = rooms[tab]
	for i in tabs.size():
		tabs[i].visible = i < rooms.size()
		if tabs[i].visible:
			tabs[i].caption = rooms[i].name.to_upper()
			tabs[i].primary = i == tab
			tabs[i].queue_redraw()
	target.visible = false
	submit.hide()
	cancel.caption = "BACK TO MAP"
	cancel.queue_redraw()
	var focus: Button = cancel
	for i in buttons.size():
		var btn: Button = buttons[i]
		btn.visible = i < room.options.size()
		if not btn.visible:
			continue
		var opt: Dictionary = room.options[i]
		if opt.has("target") and route.relics:
			target.show()
			target.caption = "RELIC   /   "+route.cfg.relics[selected()].name.to_upper()
			target.queue_redraw()
		btn.caption = opt.name.to_upper()
		btn.disabled = route.events.reason(route,opt,selected()) != ""
		btn.modulate = Color("887d80") if btn.disabled else Color.WHITE
		btn.queue_redraw()
		if not btn.disabled and focus == cancel:
			focus = btn
	focus.grab_focus()
	queue_redraw()

func cycle() -> void:
	relic = (relic+1)%route.relics.size()
	select(tab)
	target.grab_focus()

func choose(index: int) -> void:
	pending = index
	for btn in buttons+tabs:
		btn.hide()
	target.hide()
	submit.show()
	cancel.caption = "CANCEL"
	cancel.queue_redraw()
	submit.grab_focus()
	queue_redraw()

func commit() -> void:
	if pending < 0:
		return
	if not route.events.choose(route,rooms[tab].id,pending,selected()):
		select(tab)
		return
	pending = -1
	hide()
	finished.emit(not route.events.active.is_empty())

func close() -> void:
	if pending >= 0:
		select(tab)
		return
	hide()
	finished.emit(false)

func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		close()
		return true
	if pending < 0 and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		select((tab+1)%rooms.size())
		return true
	if pending < 0 and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T and target.visible:
		cycle()
		return true
	return false

func line_at(x: int, y: int, s: String, fs: int, color: Color, width := 910) -> void:
	var font := ThemeDB.fallback_font
	while fs > 15 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > width:
		fs -= 1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,fs,color)

func emblem(kind: String,p: Vector2) -> void:
	draw_texture_rect(art.falloff,Rect2(p-Vector2.ONE*205,Vector2.ONE*410),false,Color("fca65283"))
	draw_circle(p,132,Color("211524ee"))
	draw_arc(p,129,0,TAU,80,W.GOLD,3,true)
	draw_arc(p,119,0,TAU,80,Color("96613d"),2,true)
	for i in 24:
		var v := Vector2.from_angle(i*TAU/24)
		draw_line(p+v*135,p+v*(148 if i%3 == 0 else 141),W.GOLD,4,true)
	if kind == "sun":
		W.crest(self,p,96,W.GOLD)
	elif kind == "horn":
		for side in [-1,1]:
			var pts := PackedVector2Array()
			for q in [Vector2(0,60),Vector2(62,35),Vector2(93,-23),Vector2(83,-72),Vector2(65,-21),Vector2(37,0),Vector2(0,-5)]:
				pts.append(p+q*Vector2(side,1))
			draw_colored_polygon(pts,W.BONE)
			draw_line(pts[1],pts[5],W.GOLD,9,true)
		W.crest(self,p+Vector2(0,22),31,W.DARK)
	else:
		for i in 3:
			var k := 1.0-i*0.26
			var q := p+Vector2(0,19*i)
			var color := [Color("cd4625"),Color("ff932d"),W.BONE][i] as Color
			draw_circle(q+Vector2.DOWN*22*k,58*k,color)
			var top := q+Vector2(16 if kind == "fire" else 0,-96)*k
			draw_colored_polygon(PackedVector2Array([q+Vector2(-55,6)*k,top,q+Vector2(54,6)*k]),color)
		if kind == "fire":
			for side in [-1,1]:
				draw_line(p+Vector2(-72,73+side*12),p+Vector2(72,73-side*12),W.GOLD,10,true)

func description(opt: Dictionary) -> String:
	if opt.get("target") == "upgrade" and selected():
		return route.events.cfg.benefits[selected()]
	return opt.text

func price(opt: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in opt.get("cost",{}):
		parts.append("%d %s" % [opt.cost[key],"tooth" if key == "teeth" and opt.cost[key] == 1 else key])
	var why: String = route.events.reason(route,opt,selected())
	if why:
		parts.append(why)
	return "    /    ".join(parts)

func _draw() -> void:
	var room: Dictionary = rooms[tab]
	var bg = art[route.current().art]
	draw_texture_rect(bg,Rect2(0,0,1600,900),false,Color("624252"))
	draw_rect(Rect2(0,0,1600,900),Color("170e1cc9"))
	W.Ornament.plaque(self,Rect2(66,133,1468,726),Color("221520fa"),W.GOLD,24)
	draw_texture_rect_region(bg,Rect2(88,154,444,680),Rect2(0,0,bg.get_width()*0.37,bg.get_height()),Color("956363"))
	draw_rect(Rect2(88,154,444,680),Color("200f1e75"))
	emblem(room.sigil,Vector2(310,438))
	draw_line(Vector2(544,157),Vector2(544,834),Color("a77649"),2,true)
	line_at(815,81,"%d HP     /     %d AMBER     /     %d TEETH     /     %s" % [route.hp,route.events.amber,route.events.teeth,"BLOOD DEBT" if route.events.cursed else "NO CURSE"],21,W.GOLD,685)
	line_at(596,208,room.name.to_upper(),39,W.BONE)
	line_at(596,254,room.intro,21,W.GOLD)
	if pending >= 0:
		var opt: Dictionary = room.options[pending]
		line_at(596,355,opt.name+"   /   "+(route.cfg.relics[selected()].name if opt.has("target") else "Confirm choice"),31,W.SEA)
		line_at(596,406,description(opt),25,W.BONE)
		line_at(596,450,price(opt),21,W.GOLD)
		line_at(596,503,"This uses the room. Falling or retreating ends the run." if opt.has("fight") else "This uses the room and advances the wandering elite.",21,W.GOLD)
	else:
		for i in room.options.size():
			var opt: Dictionary = room.options[i]
			line_at(902,322+95*i,description(opt),21,W.BONE,600)
			line_at(902,350+95*i,price(opt),17,W.GOLD,600)
		if target.visible:
			line_at(1020,743,"T   /   Change relic",19,W.SEA)
	line_at(596,813,"Blood Debt   /   Deal 15% more. Take 35% more.",18,Color("ffa685"),590)
