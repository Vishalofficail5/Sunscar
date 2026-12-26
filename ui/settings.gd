extends Control
const W = preload("res://ui/widgets.gd")
const Volume = preload("res://ui/volume.gd")
const TABS := ["Access","Display","Sound","Controls"]
const LABELS := {
	"speed":"Game speed","shake":"Camera shake","flash":"Reduce flashes","contrast":"High contrast","signs":"Attack symbols",
	"quality":"Detail preset","fullscreen":"Fullscreen","size":"Window size","fps":"Frame limit","vsync":"VSync",
	"master":"Master","music":"Music","combat":"Combat","environment":"Environment","ui":"Menu sounds"}
const HELP := [
	["Take more time to react","Timing windows slow with the fight.","The outer edge marks the hit area."],
	["Choose your detail level","Low trims dust, glints and impact sparks.","Attack warnings stay visible at every level."],
	["Hear the warning","A double clack means parry. Hiss means reflect.","Two low notes warn of an unguardable hit."],
	["Make the controls yours","Choose an action, then press a key or click.","Esc cancels a binding. F1 pauses a hunt."]]
var prefs
var tabs := []
var rows := []
var sliders := []
var shortcuts := []
var page := 0
var capture := ""
var notice := ""
var confirm := false
var old: Dictionary
var focus
var art: Dictionary
var paused := false
var exit: Button

func setup(g,assets: Dictionary) -> void:
	prefs = g.options
	art = assets
	size = Vector2(1600,900)
	g.get_node("HUD").layer.add_child(self)
	for i in 4:
		tabs.append(W.Choice.new(self,Rect2(75+i*365,132,354,60),TABS[i],choose.bind(i)))
	for i in 5:
		rows.append(W.Choice.new(self,Rect2(1000,247+i*88,433,61),"",change.bind(i,1)))
		var slider := Volume.new(self,prefs.MIX[i],247+i*88)
		slider.changed.connect(adjust)
		sliders.append(slider)
	for i in prefs.factory.size():
		shortcuts.append(W.Choice.new(self,Rect2(688+412*(i/7),222+(i%7)*67,395,54),"",listen.bind(i)))
	W.Choice.new(self,Rect2(80,783,346,62),"Reset defaults",defaults)
	W.Choice.new(self,Rect2(767,783,336,62),"Cancel",dismiss.bind(false))
	exit = W.Choice.new(self,Rect2(1128,783,385,62),"Apply",dismiss.bind(true),true)
	hide()

func open(from_fight := false) -> void:
	focus = get_viewport().gui_get_focus_owner()
	paused = from_fight
	old = {"keys":prefs.keys.duplicate(),"values":prefs.values.duplicate()}
	show()
	exit.caption = "APPLY AND RESUME" if paused else "SAVE SETTINGS"
	exit.queue_redraw()
	choose(0)

func dismiss(commit: bool) -> void:
	if commit:
		var display := false
		for id in ["size","fps","vsync","fullscreen"]:
			display = display or prefs.values[id]!=old.values[id]
		prefs.save(display)
		if prefs.slot.path and (prefs.slot.newer or "Save failed" in prefs.slot.notice):
			notice = prefs.slot.notice
			queue_redraw()
			return
	else:
		prefs.values = old.values
		prefs.keys = old.keys
		prefs.game.get_node("Sound").mix(prefs.values)
	capture = ""
	hide()
	if is_instance_valid(focus) and focus.is_visible_in_tree():
		focus.grab_focus()
	prefs.game.pressed.clear()

func defaults() -> void:
	if confirm:
		prefs.values = prefs.BASE.duplicate()
		prefs.keys = prefs.factory.duplicate()
		prefs.game.get_node("Sound").mix(prefs.values)
		notice = "Defaults restored. Save to keep them."
	else:
		notice = "Choose Reset defaults again to reset every tab."
	confirm = not confirm
	refresh()

func choose(i: int) -> void:
	page = i
	notice = prefs.slot.notice
	confirm = false
	capture = ""
	refresh()
	tabs[i].grab_focus()

func description(key: String) -> String:
	var v: int = prefs.values[key]
	match key:
		"speed","shake": return "%d%%" % v
		"size": return "%d × %d" % [v*16/9,v] if not prefs.values.fullscreen else "SCREEN SIZE"
		"quality": return ["LOW","MEDIUM","HIGH"][v]
		"fps": return "%d FPS" % v
	return "ON" if v else "OFF"

func refresh() -> void:
	for i in 4:
		tabs[i].primary = page==i
		tabs[i].queue_redraw()
	for i in 5:
		rows[i].visible = page<2
		sliders[i].visible = page==2
		if page<2:
			rows[i].caption = description(LABELS.keys()[i+5*page])
			rows[i].queue_redraw()
		sliders[i].value = prefs.values[sliders[i].key]
		sliders[i].queue_redraw()
	for i in shortcuts.size():
		var k: String = prefs.factory.keys()[i]
		shortcuts[i].visible = page==3
		shortcuts[i].caption = (k+"    /    "+("PRESS KEY" if capture==k else prefs.keys[k].left(12))).to_upper()
		shortcuts[i].primary = capture==k
		shortcuts[i].queue_redraw()
	queue_redraw()

func change(i: int,dir: int) -> void:
	var key: String = LABELS.keys()[i+5*page]
	if key=="size" and prefs.values.fullscreen:
		notice = "Turn fullscreen off to choose a window size."
	else:
		var list: Array = prefs.LEVELS[key]
		prefs.values[key] = list[posmod(list.find(prefs.values[key])+dir,list.size())]
		notice = ""
	confirm = false
	refresh()

func adjust(id: String,level: int) -> void:
	prefs.values[id] = level
	var sound = prefs.game.get_node("Sound")
	sound.mix(prefs.values)
	if id in ["ui","master"]:
		sound.click()
	elif id=="combat":
		sound.play_cue("clack")

func listen(i: int) -> void:
	capture = prefs.factory.keys()[i]
	notice = "Press a key or mouse button for "+capture+". Esc cancels."
	confirm = false
	refresh()

func handle(event: InputEvent) -> bool:
	if capture:
		if event.is_action_pressed("ui_cancel"):
			capture = ""
			notice = ""
		elif (event is InputEventKey or event is InputEventMouseButton) and event.pressed and not event.is_echo():
			notice = prefs.bind_event(capture,event)
			if not notice:
				capture = ""
		refresh()
		return true
	if event.is_action_pressed("ui_cancel"):
		dismiss(false)
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F1,KEY_PAUSE]:
			dismiss(false)
			return true
		if event.keycode>=KEY_1 and event.keycode<=KEY_4:
			choose(event.keycode-KEY_1)
			return true
		var i := rows.find(get_viewport().gui_get_focus_owner())
		if i>=0 and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			change(i,1 if event.keycode==KEY_RIGHT else -1)
			return true
	return false

func words(x: int,y: int,s: String,fs: int,color: Color,width: int) -> void:
	var font := ThemeDB.fallback_font
	while fs>15 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:
		fs -= 1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,fs,color)

func _draw() -> void:
	draw_texture_rect(art.arena,Rect2(0,0,1600,900),false,Color("482332"))
	draw_rect(Rect2(0,0,1600,900),Color("110c17bd"))
	W.crest(self,Vector2(111,70),37,W.GOLD)
	words(174,83,"PAUSED    /    SETTINGS" if paused else "SETTINGS",41,W.BONE,810)
	words(1066,77,"1 – 4   Tabs      /      Esc   Cancel",20,W.SEA,456)
	W.Ornament.plaque(self,Rect2(80,222,554,464),Color("211520f7"),W.GOLD)
	var area := Rect2(91,233,532,247)
	draw_texture_rect_region(art.arena,area,Rect2(0,0,1672,775),Color("af8777"))
	var high: bool = prefs.values.contrast==1
	var p := Vector2(341,380)
	draw_set_transform(p,0,Vector2(1,0.61))
	draw_circle(Vector2.ZERO,123,Color("241129ed" if high else "96302294"))
	for r in [123,84]:
		draw_arc(Vector2.ZERO,r,0,TAU,56,W.DARK,10,true)
		draw_arc(Vector2.ZERO,r,0,TAU,56,Color.WHITE if high else W.BONE,5,true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(art.cast,Rect2(247,257,169,169),Rect2(0,314,313,313))
	if prefs.values.signs:
		W.Ornament.plaque(self,Rect2(364,266,163,42),W.DARK,W.SEA)
		words(392,294,"◇  PARRY",20,W.BONE,125)
	words(112,535,HELP[page][0],29,W.GOLD,485)
	words(112,583,HELP[page][1],20,W.BONE,487)
	words(112,622,HELP[page][2],20,W.BONE,487)
	if page<3:
		for i in 5:
			var y := 235+88*i
			W.Ornament.plaque(self,Rect2(673,y,836,82),Color("201420ec"),Color("755444"))
			words(705,y+50,LABELS.values()[5*page+i],23,W.BONE,290)
	words(84,742,notice if notice else "Use Tab to focus a setting and the arrow keys to adjust it.",21,W.SEA,1430)
