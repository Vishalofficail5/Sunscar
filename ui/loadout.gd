extends Control
const W = preload("res://ui/widgets.gd")
signal applied
signal closed
var catalog
var w := 0
var s := 0
var tiles: Array[Button] = []
var weapon_tip: Label
var style_tip: Label
var confirm: Button
var cancel: Button

class Tile extends Button:
	var data: Dictionary
	var illustration: Texture2D
	var equipped := false
	var sealed := false
	var index: int
	var weapon: bool
	var nameplate: Label
	var line: Label

	func build(parent: Control, definition: Dictionary, number: int, art: Dictionary, w_count := 4) -> void:
		data = definition
		weapon = number < w_count
		index = number if weapon else number-w_count
		var tw := (1316.0 - 14.0 * (w_count - 1)) / w_count if weapon else 316.0
		var gap := 14.0 if weapon else 17.0
		position = Vector2(142+(tw+gap)*index,176 if weapon else 527)
		size = Vector2(tw,216 if weapon else 112)
		parent.add_child(self)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		if weapon:
			illustration = art[data.art]
		nameplate = W.label(self,Rect2(4,135 if weapon else 24,tw-8,36),19 if w_count > 4 and weapon else 21,data.name.to_upper(),W.BONE,1,0.9)
		line = W.label(self,Rect2(5,171 if weapon else 61,tw-10,25),15 if w_count > 4 and weapon else 16,"",W.GOLD,1)
		for sig in [focus_entered,focus_exited,mouse_entered,mouse_exited]:
			sig.connect(queue_redraw)

	func refresh(chosen: bool, locked: bool) -> void:
		equipped = chosen
		sealed = locked
		line.text = "LOCKED" if sealed else (data.pace.to_upper() if weapon else ("EQUIPPED" if equipped else "AVAILABLE"))
		nameplate.modulate = Color("aa9c97") if locked else Color.WHITE
		queue_redraw()

	func _draw() -> void:
		var active := has_focus() or is_hovered()
		var edge := W.SEA if equipped else (W.GOLD if active else Color("83573e"))
		var fill := Color("143637") if equipped else (Color("402431") if active else Color("241820"))
		W.Ornament.plaque(self,Rect2(Vector2.ZERO,size),fill,edge,18)
		if active:
			W.Ornament.plaque(self,Rect2(5,5,size.x-10,size.y-10),Color.TRANSPARENT,W.BONE,15)
		if equipped:
			draw_circle(Vector2(size.x-32,28),12,W.SEA)
			draw_polyline(PackedVector2Array([Vector2(size.x-38,28),Vector2(size.x-33,33),Vector2(size.x-25,23)]),W.DARK,3,true)
		if weapon:
			var max_len := size.x - 42.0
			var length := minf(210.0 if data.id == "twins" else 241.0, max_len)
			var height := length*illustration.get_height()/illustration.get_width()
			draw_set_transform(Vector2(size.x*0.5,79),-0.26)
			var rect := Rect2(-length/2,-height/2,length,height)
			if data.id == "twins":
				draw_texture_rect(illustration,Rect2(rect.position+Vector2(10,15),rect.size),false,Color("b7b9dc"))
				rect.position -= Vector2(10,15)
			draw_texture_rect(illustration,rect,false)
			draw_set_transform(Vector2.ZERO)
			draw_line(Vector2(size.x*0.2,132),Vector2(size.x*0.8,132),Color("835537"),1.5)
		else:
			var p := Vector2(39,55)
			var ink := Color("937b69") if sealed else Color(data.color)
			match data.id:
				"sunfang":
					W.crest(self,p,23,ink)
				"riptide":
					for j in 3:
						draw_arc(p+Vector2(0,j*7-12),14,0.2,3.8,28,ink,3,true)
				"stonehide":
					draw_polyline(PackedVector2Array([p+Vector2(-15,-11),p+Vector2(0,-17),p+Vector2(15,-11),p+Vector2(12,6),p+Vector2(0,18),p+Vector2(-12,6),p+Vector2(-15,-11)]),ink,3,true)
					draw_line(p+Vector2(0,-11),p+Vector2(0,11),ink,2,true)
				"emberbrand":
					draw_colored_polygon(PackedVector2Array([p+Vector2(0,-21),p+Vector2(15,6),p+Vector2(8,17),p+Vector2(0,9),p+Vector2(-6,17),p+Vector2(-13,4),p+Vector2(-8,-7),p+Vector2(-6,1)]),ink)

func build(parent: Control, state, art: Dictionary) -> void:
	catalog = state
	size = Vector2(1600,900)
	parent.add_child(self)
	W.label(self,Rect2(142,34,1316,75),46,"HUNTER LOADOUT",W.BONE,5,1.1)
	W.label(self,Rect2(151,117,1298,39),19,"01     CHOOSE A WEAPON",W.GOLD,3)
	W.label(self,Rect2(151,475,1298,39),19,"02     HUNTING STYLE",W.GOLD,3)
	weapon_tip = W.label(self,Rect2(100,402,1400,52),22,"",W.BONE)
	style_tip = W.label(self,Rect2(100,650,1400,51),22,"",W.BONE)
	var w_count: int = catalog.catalog.weapons.size()
	var total: int = w_count + catalog.catalog.styles.size()
	for i in total:
		var tile := Tile.new()
		tile.build(self,catalog.catalog.weapons[i] if i<w_count else catalog.catalog.styles[i-w_count],i,art,w_count)
		tile.pressed.connect(pick.bind(i))
		tile.focus_entered.connect(describe.bind(i))
		tile.mouse_entered.connect(describe.bind(i))
		tile.mouse_exited.connect(describe.bind(-1))
		tiles.append(tile)
	cancel = W.Choice.new(self,Rect2(424,745,304,73),"Back",closed.emit)
	confirm = W.Choice.new(self,Rect2(755,745,421,73),"Equip",commit,true)
	W.label(self,Rect2(120,836,1360,36),16,"ARROWS   Navigate        ENTER   Select        ESC   Cancel",W.GOLD,1)
	hide()

func open() -> void:
	w = catalog.weapon
	s = catalog.style
	show()
	refresh()
	tiles[w].grab_focus()

func describe(i: int) -> void:
	var w_count: int = catalog.catalog.weapons.size()
	var wi := i if i >= 0 and i < w_count else w
	var a: Dictionary = catalog.catalog.weapons[wi]
	var n := i-w_count if i >= w_count else s
	var b: Dictionary = catalog.catalog.styles[n]
	weapon_tip.text = (a.skill+"   /   "+a.tip) if catalog.weapon_available(wi) else a.locked
	style_tip.text = b.tip if catalog.available(n) else b.locked

func refresh() -> void:
	var w_count: int = catalog.catalog.weapons.size()
	for i in tiles.size():
		if i < w_count:
			tiles[i].refresh(i == w, not catalog.weapon_available(i))
		else:
			tiles[i].refresh(i == w_count+s, not catalog.available(i-w_count))
	describe(-1)

func pick(i: int) -> void:
	var w_count: int = catalog.catalog.weapons.size()
	if i < w_count:
		if catalog.weapon_available(i):
			w = i
		else:
			describe(i)
			return
	elif catalog.available(i-w_count):
		s = i-w_count
	else:
		describe(i)
		return
	refresh()

func commit() -> void:
	catalog.choose(w,s)
	applied.emit()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("120d19ed"))
	for side in [-1,1]:
		var p := Vector2(800+side*326,70)
		W.crest(self,p,25,W.GOLD)
		draw_line(p+Vector2(side*41,0),p+Vector2(side*326,0),Color("a67246"),2,true)
