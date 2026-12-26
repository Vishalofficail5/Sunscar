extends RefCounted

const BONE := Color("fff0c8")
const GOLD := Color("edb460")
const DARK := Color("241720")
const SEA := Color("84e5cc")

static func label(parent: Control, rect: Rect2, size: int, text: String, color := BONE, tracking := 0, weight := 0.4) -> Label:
	var item := Label.new()
	item.position = rect.position
	item.size = rect.size
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_color_override("font_color", color)
	item.add_theme_font_size_override("font_size", size)
	var face := FontVariation.new()
	face.base_font = ThemeDB.fallback_font
	face.variation_embolden = weight
	face.spacing_glyph = tracking
	item.add_theme_font_override("font",face)
	item.text = text
	parent.add_child(item)
	return item

static func crest(c: CanvasItem, p: Vector2, r: float, gold: Color) -> void:
	c.draw_arc(p,r*0.49,0,TAU,48,gold,2.5,true)
	c.draw_arc(p,r*0.36,0,TAU,48,gold,1.5,true)
	for i in 12:
		var ray := Vector2.from_angle(i*PI/6)
		var side := ray.orthogonal() * r * 0.083
		var foot := p + ray*r*0.57
		var tip := p + ray*r*(1.08 if i%3 == 0 else 0.79)
		c.draw_colored_polygon(PackedVector2Array([foot+side,tip,foot-side,foot+ray*r*0.08]),gold)

class Ornament:
	static func plaque(c: CanvasItem, rect: Rect2, fill: Color, rim: Color, cut:=13.0) -> void:
		var a := rect.position
		var b := rect.end
		var polygon := PackedVector2Array([Vector2(a.x+cut,a.y),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),
			Vector2(b.x,b.y-cut),Vector2(b.x-cut,b.y),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),Vector2(a.x,a.y+cut)])
		c.draw_colored_polygon(polygon, fill)
		polygon.append(polygon[0])
		c.draw_polyline(polygon, rim, 1.8, true)

class Choice extends Button:
	var caption: String
	var primary := false

	func _init(parent: Control, rect: Rect2, title: String, handler: Callable, accent:=false) -> void:
		caption = title.to_upper()
		primary = accent
		position = rect.position
		size = rect.size
		focus_mode = FOCUS_ALL
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		pressed.connect(handler)
		parent.add_child(self)

	func _draw() -> void:
		var active := has_focus() or is_hovered()
		var down := is_pressed()
		var fill := Color("472333") if active else Color("271820ed")
		var border := BONE if active else Color("aa7846")
		if primary:
			fill = Color("ffd384") if active else Color("e6a457")
		if down:
			fill = fill.darkened(0.24)
		Ornament.plaque(self,Rect2(Vector2(0,4),size),Color("110c14ac"),Color("2d1b18"))
		Ornament.plaque(self,Rect2(Vector2.ZERO,size),fill,border)
		var ink := DARK if primary else BONE
		var mid := size.y*0.5
		for side in [-1.0,1.0]:
			var x: float = 27 if side < 0 else size.x-27
			draw_line(Vector2(x,mid-7), Vector2(x-side*6,mid),ink,2.0,true)
			draw_line(Vector2(x,mid+7), Vector2(x-side*6,mid),ink,2.0,true)
			if active:
				draw_circle(Vector2(x+side*7,mid),2.5,ink)
		var font := get_theme_default_font()
		var fs := 22 if primary else 19
		var pos := Vector2(0,mid+(font.get_ascent(fs)-font.get_descent(fs))*0.5 + (2 if down else 0))
		draw_string_outline(font,pos,caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,1,ink)
		draw_string(font,pos,caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,fs,ink)

class Health extends Control:
	const DEFAULT_TRAIL_DELAY := 0.22
	const DEFAULT_TRAIL_RATE := 2.6
	const TRAIL_SNAP_EPSILON := 0.2

	var value := 0
	var trail := 0.0
	var hold := 0.0
	var trail_delay := DEFAULT_TRAIL_DELAY
	var trail_rate := DEFAULT_TRAIL_RATE
	var maximum := 1
	var rival := false
	var pose := 4
	var sheet: Texture2D
	var title: String

	func _init(parent: Control, art: Texture2D, enemy: bool, caption: String, hp: int) -> void:
		rival = enemy
		title = caption
		sheet = art
		maximum = hp
		value = hp
		trail = float(hp)
		size = Vector2(388,90)
		position = Vector2(1184 if enemy else 28,22)
		mouse_filter = MOUSE_FILTER_IGNORE
		parent.add_child(self)

	func configure_trail(cfg: Dictionary) -> void:
		trail_delay = maxf(0.0, float(cfg.get("delay", DEFAULT_TRAIL_DELAY)))
		trail_rate = maxf(0.0, float(cfg.get("rate", DEFAULT_TRAIL_RATE)))

	func _process(delta: float) -> void:
		if trail < value:
			trail = float(value)
			hold = 0.0
			queue_redraw()
		elif trail > value:
			if hold > 0.0:
				hold = maxf(0.0, hold - delta)
			else:
				trail = maxf(float(value), lerpf(trail, float(value), 1.0 - exp(-delta * trail_rate)))
				if absf(trail - float(value)) < TRAIL_SNAP_EPSILON:
					trail = float(value)
			queue_redraw()

	func set_hp(v: int) -> void:
		if v < value:
			hold = trail_delay
		value = v
		queue_redraw()

	func _draw() -> void:
		var tint := Color("f6884b") if rival else SEA
		var icon := Vector2(344 if rival else 44,44)
		var x := 15.0 if rival else 92.0
		Ornament.plaque(self,Rect2(0 if rival else 28,6,360,75),Color("221520ee"),Color("b38050"),16)
		var font := get_theme_default_font()
		draw_string(font,Vector2(x,38),title.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,166,19,BONE)
		draw_string(font,Vector2(x,37),"%d / %d" % [value,maximum],HORIZONTAL_ALIGNMENT_RIGHT,280,17,tint)
		draw_rect(Rect2(x,49,280,16),Color("110d19"))
		var trail_w := 276.0*clampf(trail/maxf(1.0,maximum),0.0,1.0)
		if trail_w > 0.0:
			var ts := x+2+(276-trail_w if rival else 0.0)
			draw_rect(Rect2(ts,51,trail_w,12),Color("ffe2a4"))
		var width := 276.0*clampf(float(value)/maxf(1.0,maximum),0.0,1.0)
		var start := x+2+(276-width if rival else 0.0)
		if width > 0:
			draw_rect(Rect2(start,51,width,12),tint.darkened(0.21))
			draw_rect(Rect2(start,51,width,6),tint)
			draw_rect(Rect2(start,51,width,1.5),BONE)
		for i in range(1,5):
			draw_line(Vector2(x+i*56,50),Vector2(x+i*56-4,64),Color("21101e9c"),2,true)
		draw_circle(icon,45,DARK)
		draw_arc(icon,42,0,TAU,54,GOLD,3,true)
		draw_circle(icon,38,Color("63332a") if rival else Color("1b4b4b"))
		var crop := Rect2(181,1313,114,116) if rival else Rect2(128,8,132,130)
		if pose == 1:
			crop = Rect2(127,325,133,134)
		if pose > 4:
			crop = Rect2(175,(pose-5)*314+65,130,130)
		draw_set_transform(icon,0,Vector2(-1 if rival else 1,1))
		draw_texture_rect_region(sheet,Rect2(-31,-31,62,62),crop)
		draw_set_transform(Vector2.ZERO)
