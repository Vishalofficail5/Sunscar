extends Control
const W = preload("res://ui/widgets.gd")
signal cycle(step: int)
var title: Label
var advice: Label
var index := 0
var total := 4

func build(parent: Control) -> void:
	parent.add_child(self)
	position = Vector2(704,738)
	size = Vector2(760,120)
	title = W.label(self,Rect2(91,12,578,40),25,"",W.GOLD,3,0.9)
	advice = W.label(self,Rect2(69,53,622,30),19,"",W.BONE)
	for side in [-1,1]:
		var button := Button.new()
		button.position = Vector2(7 if side < 0 else 668,8)
		button.size = Vector2(85,100)
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(cycle.emit.bind(side))
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)
		add_child(button)

func show_choice(config: Dictionary, choice: int, count: int) -> void:
	index = choice
	total = count
	title.text = config.name.to_upper()
	advice.text = config.advice
	queue_redraw()

func _draw() -> void:
	W.Ornament.plaque(self,Rect2(0,5,760,116),Color("1e1114a5"),Color("371922"))
	W.Ornament.plaque(self,Rect2(0,0,760,116),Color("281923ef"),W.GOLD,21)
	for side in [-1,1]:
		var p := Vector2(380+side*331,56)
		var ink := W.SEA if get_local_mouse_position().distance_to(p)<53 else W.GOLD
		draw_polyline(PackedVector2Array([p+Vector2(-side*7,-13),p+Vector2(side*6,0),p+Vector2(-side*7,13)]),ink,4,true)
		draw_line(p-Vector2(side*23,24),p-Vector2(side*23,-24),Color("af7946"),1.4,true)
	for i in total:
		var p := Vector2(380+(i-(total-1)*0.5)*22,96)
		var r := 6 if index == i else 4
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),W.GOLD if index == i else Color("946144"))
