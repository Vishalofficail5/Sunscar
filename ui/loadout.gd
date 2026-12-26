extends Control
const W = preload("res://ui/widgets.gd")
const WeaponStats = preload("res://ui/weapon_stats.gd")
const DEFAULT_UPGRADE_COST: int = 2
const DEFAULT_MULT_PER_LEVEL: float = 0.15
const TILE_WEAPON_HEIGHT: float = 216.0
const TILE_STYLE_HEIGHT: float = 112.0
const STAT_MUTED_COLOR := Color("aa9c97")
const STAT_TEXT_COLOR := Color("d8c8a8")
const WEAPON_ICON_Y: float = 72.0
const WEAPON_DIVIDER_Y: float = 126.0
const WEAPON_NAME_RECT := Rect2(4, 128, 0, 32)
const WEAPON_LINE_RECT := Rect2(5, 160, 0, 22)
const WEAPON_STAT_RECT := Rect2(5, 184, 0, 22)
const TEETH_LABEL_RECT := Rect2(1070, 117, 388, 39)
const WEAPON_TIP_RECT := Rect2(100, 398, 1400, 62)

signal applied
signal closed
var catalog
var stages = null
var fallback_spear: Dictionary = {}
var w := 0
var s := 0
var tiles: Array[Button] = []
var teeth_label: Label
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
	var stat_line: Label

	func build(parent: Control, definition: Dictionary, number: int, art: Dictionary, w_count := 4) -> void:
		data = definition
		weapon = number < w_count
		index = number if weapon else number-w_count
		var tw := (1316.0 - 14.0 * (w_count - 1)) / w_count if weapon else 316.0
		var gap := 14.0 if weapon else 17.0
		position = Vector2(142+(tw+gap)*index,176 if weapon else 527)
		size = Vector2(tw, TILE_WEAPON_HEIGHT if weapon else TILE_STYLE_HEIGHT)
		parent.add_child(self)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		if weapon:
			illustration = art[data.art]
			nameplate = W.label(self,Rect2(WEAPON_NAME_RECT.position.x, WEAPON_NAME_RECT.position.y, tw-8, WEAPON_NAME_RECT.size.y),19 if w_count > 4 else 21,str(data.name).to_upper(),W.BONE,1,0.9)
			line = W.label(self,Rect2(WEAPON_LINE_RECT.position.x, WEAPON_LINE_RECT.position.y, tw-10, WEAPON_LINE_RECT.size.y),14 if w_count > 4 else 15,"",W.GOLD,1)
			stat_line = W.label(self,Rect2(WEAPON_STAT_RECT.position.x, WEAPON_STAT_RECT.position.y, tw-10, WEAPON_STAT_RECT.size.y),13,"",STAT_TEXT_COLOR,1)
		else:
			nameplate = W.label(self,Rect2(4,24,tw-8,36),21,str(data.name).to_upper(),W.BONE,1,0.9)
			line = W.label(self,Rect2(5,61,tw-10,25),16,"",W.GOLD,1)
		for sig in [focus_entered,focus_exited,mouse_entered,mouse_exited]:
			sig.connect(queue_redraw)

	func refresh(chosen: bool, locked: bool, stats: Dictionary = {}) -> void:
		equipped = chosen
		sealed = locked
		if weapon:
			if sealed:
				line.text = "LOCKED"
				line.add_theme_color_override("font_color", STAT_MUTED_COLOR)
				stat_line.text = ""
				stat_line.visible = false
			else:
				var level: int = int(stats.get("level", 0))
				var pace_text: String = str(data.get("pace", "")).to_upper()
				line.text = "%s  ·  LV %d" % [pace_text, level] if level > 0 else pace_text
				line.add_theme_color_override("font_color", W.SEA if level > 0 else W.GOLD)
				if WeaponStats.has_stats(stats):
					stat_line.text = WeaponStats.format_tile(stats)
					stat_line.visible = true
				else:
					stat_line.text = ""
					stat_line.visible = false
		else:
			line.text = "LOCKED" if sealed else ("EQUIPPED" if equipped else "AVAILABLE")
			line.add_theme_color_override("font_color", STAT_MUTED_COLOR if sealed else W.GOLD)
		nameplate.modulate = STAT_MUTED_COLOR if locked else Color.WHITE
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
			draw_set_transform(Vector2(size.x*0.5, WEAPON_ICON_Y),-0.26)
			var rect := Rect2(-length/2,-height/2,length,height)
			if data.id == "twins":
				draw_texture_rect(illustration,Rect2(rect.position+Vector2(10,15),rect.size),false,Color("b7b9dc"))
				rect.position -= Vector2(10,15)
			draw_texture_rect(illustration,rect,false)
			draw_set_transform(Vector2.ZERO)
			draw_line(Vector2(size.x*0.18, WEAPON_DIVIDER_Y),Vector2(size.x*0.82, WEAPON_DIVIDER_Y),Color("835537"),1.5)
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
	teeth_label = W.label(self, TEETH_LABEL_RECT, 16, "", W.GOLD, 1)
	teeth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	W.label(self,Rect2(151,475,1298,39),19,"02     HUNTING STYLE",W.GOLD,3)
	weapon_tip = W.label(self, WEAPON_TIP_RECT, 19, "", W.BONE)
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

func bind_progression(stage_ref, spear_cfg: Dictionary) -> void:
	stages = stage_ref
	fallback_spear = spear_cfg
	if not tiles.is_empty():
		refresh()

func open() -> void:
	w = catalog.weapon
	s = catalog.style
	show()
	refresh()
	tiles[w].grab_focus()

func _progression_cfg() -> Dictionary:
	if stages == null:
		return {}
	var cfg_raw: Variant = stages.get("cfg")
	if not (cfg_raw is Dictionary):
		return {}
	var cfg_dict: Dictionary = cfg_raw
	var prog_raw: Variant = cfg_dict.get("progression")
	return prog_raw if prog_raw is Dictionary else {}

func _teeth_cfg() -> Dictionary:
	var prog: Dictionary = _progression_cfg()
	var teeth_raw: Variant = prog.get("teeth")
	return teeth_raw if teeth_raw is Dictionary else {}

func _stage_teeth() -> int:
	if stages == null:
		return 0
	var raw_teeth: Variant = stages.get("teeth")
	return int(raw_teeth) if raw_teeth != null else 0

func _stage_cost() -> int:
	var t_cfg: Dictionary = _teeth_cfg()
	if t_cfg.has("cost"):
		return int(t_cfg["cost"])
	return DEFAULT_UPGRADE_COST

func _mult_per_level() -> float:
	var t_cfg: Dictionary = _teeth_cfg()
	if t_cfg.has("damage_mult_per_level"):
		return float(t_cfg["damage_mult_per_level"])
	return DEFAULT_MULT_PER_LEVEL

func _weapon_level(wid: String) -> int:
	if stages == null or wid.is_empty():
		return 0
	if stages.has_method("weapon_level"):
		return int(stages.weapon_level(wid))
	var levels_raw: Variant = stages.get("weapon_levels")
	if levels_raw is Dictionary:
		var levels_dict: Dictionary = levels_raw
		return int(levels_dict.get(wid, 0))
	return 0

func _weapon_summary(weapon_def: Dictionary) -> Dictionary:
	var wid: String = str(weapon_def.get("id", ""))
	return WeaponStats.summarize(weapon_def, fallback_spear, _weapon_level(wid), _mult_per_level())

func describe(i: int) -> void:
	var w_count: int = catalog.catalog.weapons.size()
	var wi := i if i >= 0 and i < w_count else w
	var a: Dictionary = catalog.catalog.weapons[wi]
	var n := i-w_count if i >= w_count else s
	var b: Dictionary = catalog.catalog.styles[n]
	if catalog.weapon_available(wi):
		var stats: Dictionary = _weapon_summary(a)
		var detail_line: String = str(a.skill) + "   /   " + str(a.tip)
		if WeaponStats.has_stats(stats):
			weapon_tip.text = WeaponStats.format_compact(stats) + "\n" + detail_line
		else:
			weapon_tip.text = detail_line
	else:
		weapon_tip.text = str(a.locked)
	style_tip.text = str(b.tip) if catalog.available(n) else str(b.locked)

func refresh() -> void:
	if teeth_label:
		teeth_label.text = "TEETH: %d   ·   FORGE AT SHRINES (%d)" % [_stage_teeth(), _stage_cost()] if stages != null else ""
	var w_count: int = catalog.catalog.weapons.size()
	for i in tiles.size():
		if i < w_count:
			var weapon_def: Dictionary = catalog.catalog.weapons[i]
			tiles[i].refresh(i == w, not catalog.weapon_available(i), _weapon_summary(weapon_def))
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
