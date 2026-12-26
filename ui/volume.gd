extends Control
const W = preload("res://ui/widgets.gd")
var key: String
var value := 0
var drag := false
signal changed(id: String,level: int)

func _init(parent: Control,id: String,y: int) -> void:
	parent.add_child(self)
	key = id
	position = Vector2(992,y)
	size = Vector2(443,65)
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func adjust(n: int) -> void:
	value = clampi(n,0,100)
	changed.emit(key,value)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		drag = event.pressed
		grab_focus()
		accept_event()
	elif event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true):
		adjust(value+(5 if event.is_action_pressed("ui_right",true) else -5))
		accept_event()
	if drag and (event is InputEventMouseMotion or event is InputEventMouseButton):
		adjust(roundi((event.position.x-21)/3.18))
		accept_event()

func _draw() -> void:
	var ink := W.BONE if has_focus() else W.GOLD
	if has_focus():
		W.Ornament.plaque(self,Rect2(Vector2.ZERO,size),Color("452633"),W.GOLD)
	var p := Vector2(21,32)
	var q := p+Vector2(value*3.18,0)
	draw_line(p,p+Vector2(318,0),Color("674951"),9)
	draw_line(p,q,W.SEA,8)
	draw_circle(q,13,W.DARK)
	draw_circle(q,10,ink)
	draw_string(ThemeDB.fallback_font,Vector2(350,40),str(value)+"%",HORIZONTAL_ALIGNMENT_CENTER,85,22,ink)
