extends Control
## Shrine-only weapon damage forge overlay powered by Dinosaur Teeth.

const W = preload("res://ui/widgets.gd")
const WeaponStats = preload("res://ui/weapon_stats.gd")

const CANVAS_SIZE := Vector2(1600, 900)
const OUTER_RECT := Rect2(110, 44, 1380, 812)
const INNER_RECT := Rect2(118, 52, 1364, 796)
const TITLE_RECT := Rect2(390, 68, 820, 62)
const CREST_Y: float = 99.0
const CREST_OFFSET_X: float = 450.0
const CREST_RADIUS: float = 22.0
const INFO_RECT := Rect2(160, 140, 1280, 44)
const SELECT_LABEL_RECT := Rect2(160, 198, 1280, 28)
const CARDS_ROW_X: float = 160.0
const CARDS_ROW_Y: float = 232.0
const CARDS_ROW_WIDTH: float = 1280.0
const CARD_HEIGHT: float = 110.0
const CARD_MAX_WIDTH: float = 280.0
const CARD_GAP: float = 14.0
const PANEL_RECT := Rect2(160, 368, 1280, 290)
const PANEL_DIVIDER_Y: float = 456.0
const STAT_START_Y: float = 472.0
const STAT_ROW_STEP: float = 34.0
const STAT_LABEL_X: float = 280.0
const STAT_LABEL_W: float = 260.0
const STAT_CUR_X: float = 550.0
const STAT_CUR_W: float = 160.0
const STAT_ARROW_X: float = 720.0
const STAT_ARROW_W: float = 70.0
const STAT_NEXT_X: float = 800.0
const STAT_NEXT_W: float = 160.0
const PIPS_START_X: float = 990.0
const PIPS_Y: float = 516.0
const PIP_WIDTH: float = 34.0
const PIP_HEIGHT: float = 18.0
const PIP_GAP: float = 6.0
const PIPS_MAX_WIDTH: float = 394.0
const NOTICE_RECT := Rect2(160, 672, 1280, 38)
const CLOSE_RECT := Rect2(380, 724, 330, 68)
const FORGE_RECT := Rect2(740, 724, 480, 68)
const LEGEND_RECT := Rect2(160, 804, 1280, 32)

const BACKDROP_COLOR := Color("120d19e8")
const OUTER_FILL := Color("1c131cf2")
const INNER_RIM := Color("6e4d35")
const INFO_FILL := Color("281a24")
const INFO_RIM := Color("8f6542")
const PANEL_FILL := Color("231722")
const PANEL_RIM := Color("a67246")
const CARD_IDLE_FILL := Color("241820")
const CARD_ACTIVE_FILL := Color("402431")
const CARD_SELECTED_FILL := Color("143637")
const CARD_IDLE_RIM := Color("83573e")
const PIP_EMPTY_FILL := Color("3a2936")
const PIP_EMPTY_RIM := Color("6e4d35")
const SECONDARY_TEXT := Color("d8c8a8")
const WARN_TEXT := Color("ff9e70")
const DISABLED_MODULATE := Color(1.0, 1.0, 1.0, 0.45)

const DEFAULT_UPGRADE_COST: int = 2
const DEFAULT_MAX_LEVEL: int = 5
const DEFAULT_MULT_PER_LEVEL: float = 0.15
const DEFAULT_BASE_HP: int = 100
const DEFAULT_MAX_HP_CAP: int = 300

signal upgraded(weapon_id: String)
signal closed

var stages = null
var equipment = null
var fallback_spear: Dictionary = {}
var unlocked_indices: Array[int] = []
var selected_pos: int = 0
var cards: Array[Button] = []

var teeth_header: Label
var cost_header: Label
var hp_header: Label
var weapon_title: Label
var weapon_skill: Label
var stat_rows: Array[Dictionary] = []
var footer_stats: Label
var notice_label: Label
var close_button: W.Choice
var forge_button: W.Choice
var pips_canvas: Control

var status_message: String = ""
var status_color: Color = W.GOLD


class WeaponCard extends Button:
	var weapon_def: Dictionary = {}
	var selected: bool = false
	var nameplate: Label
	var pace_label: Label
	var dmg_label: Label

	func build(parent: Control, pos: Vector2, card_size: Vector2, definition: Dictionary) -> void:
		weapon_def = definition
		position = pos
		size = card_size
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_mode = Control.FOCUS_ALL
		parent.add_child(self)
		nameplate = W.label(self, Rect2(6, 16, card_size.x - 12, 28), 17, str(definition.get("name", "")).to_upper(), W.BONE, 1, 0.9)
		pace_label = W.label(self, Rect2(6, 48, card_size.x - 12, 22), 14, "", W.GOLD, 1)
		dmg_label = W.label(self, Rect2(6, 74, card_size.x - 12, 22), 13, "", SECONDARY_TEXT, 1)
		for sig in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
			sig.connect(queue_redraw)

	func update_view(is_selected: bool, stats: Dictionary) -> void:
		selected = is_selected
		var level: int = int(stats.get("level", 0))
		var pace_text: String = str(weapon_def.get("pace", "")).to_upper()
		pace_label.text = "%s  ·  LV %d" % [pace_text, level] if level > 0 else pace_text
		pace_label.add_theme_color_override("font_color", W.SEA if level > 0 else W.GOLD)
		dmg_label.text = WeaponStats.format_tile(stats) if WeaponStats.has_stats(stats) else ""
		queue_redraw()

	func _draw() -> void:
		var active: bool = has_focus() or is_hovered()
		var edge: Color = W.SEA if selected else (W.GOLD if active else CARD_IDLE_RIM)
		var fill: Color = CARD_SELECTED_FILL if selected else (CARD_ACTIVE_FILL if active else CARD_IDLE_FILL)
		W.Ornament.plaque(self, Rect2(Vector2.ZERO, size), fill, edge, 14)
		if active:
			W.Ornament.plaque(self, Rect2(4, 4, size.x - 8, size.y - 8), Color.TRANSPARENT, W.BONE, 11)
		if selected:
			draw_circle(Vector2(size.x - 20, 20), 9, W.SEA)
			draw_polyline(PackedVector2Array([
				Vector2(size.x - 25, 20),
				Vector2(size.x - 21, 24),
				Vector2(size.x - 15, 16),
			]), W.DARK, 2.5, true)


func build(parent: Control) -> void:
	size = CANVAS_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(self)

	W.label(self, TITLE_RECT, 40, "SHRINE WEAPON FORGE", W.BONE, 4, 1.1)

	teeth_header = W.label(self, Rect2(INFO_RECT.position.x + 28, INFO_RECT.position.y, 380, INFO_RECT.size.y), 19, "", W.GOLD, 1, 0.9)
	teeth_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	cost_header = W.label(self, Rect2(INFO_RECT.position.x + 390, INFO_RECT.position.y, 500, INFO_RECT.size.y), 17, "", W.BONE, 1)

	hp_header = W.label(self, Rect2(INFO_RECT.end.x - 398, INFO_RECT.position.y, 370, INFO_RECT.size.y), 19, "", W.SEA, 1, 0.9)
	hp_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	W.label(self, SELECT_LABEL_RECT, 15, "SELECT AN UNLOCKED WEAPON", W.GOLD, 2)

	weapon_title = W.label(self, Rect2(PANEL_RECT.position.x + 30, PANEL_RECT.position.y + 14, PANEL_RECT.size.x - 60, 40), 28, "", W.BONE, 2, 1.0)
	weapon_skill = W.label(self, Rect2(PANEL_RECT.position.x + 30, PANEL_RECT.position.y + 54, PANEL_RECT.size.x - 60, 26), 16, "", W.GOLD, 1)

	var row_labels: Array[String] = ["LEVEL", "LIGHT DMG", "HEAVY DMG", "COUNTER DMG"]
	for i in row_labels.size():
		var ry: float = STAT_START_Y + float(i) * STAT_ROW_STEP
		var name_lbl: Label = W.label(self, Rect2(STAT_LABEL_X, ry, STAT_LABEL_W, 28), 18, row_labels[i], SECONDARY_TEXT, 1)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cur_lbl: Label = W.label(self, Rect2(STAT_CUR_X, ry, STAT_CUR_W, 28), 20, "", W.BONE, 1, 0.9)
		cur_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var arrow_lbl: Label = W.label(self, Rect2(STAT_ARROW_X, ry, STAT_ARROW_W, 28), 20, "→", W.GOLD, 0, 0.9)
		var next_lbl: Label = W.label(self, Rect2(STAT_NEXT_X, ry, STAT_NEXT_W, 28), 20, "", W.SEA, 1, 0.9)
		next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		stat_rows.append({
			"label": name_lbl,
			"cur": cur_lbl,
			"arrow": arrow_lbl,
			"next": next_lbl,
		})

	pips_canvas = Control.new()
	pips_canvas.position = Vector2(PIPS_START_X, PIPS_Y - 36.0)
	pips_canvas.size = Vector2(360.0, 96.0)
	pips_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips_canvas.draw.connect(_draw_level_pips)
	add_child(pips_canvas)

	footer_stats = W.label(self, Rect2(PANEL_RECT.position.x + 30, PANEL_RECT.end.y - 44, PANEL_RECT.size.x - 60, 32), 16, "", SECONDARY_TEXT, 1)
	notice_label = W.label(self, NOTICE_RECT, 18, "", W.GOLD, 1)

	close_button = W.Choice.new(self, CLOSE_RECT, "CLOSE  [ESC]", close)
	forge_button = W.Choice.new(self, FORGE_RECT, "FORGE +15% DMG  [2 TEETH]", _on_forge_pressed, true)

	W.label(self, LEGEND_RECT, 15, "ARROWS   Select Weapon        ENTER   Forge        ESC / E   Close", W.GOLD, 1)
	hide()


func open(stage_ref, equipment_ref, spear_cfg: Dictionary) -> void:
	stages = stage_ref
	equipment = equipment_ref
	fallback_spear = spear_cfg
	status_message = ""
	status_color = W.GOLD
	_rebuild_cards()
	_refresh()
	show()
	if selected_pos >= 0 and selected_pos < cards.size():
		cards[selected_pos].grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


func handle_input(event: InputEvent) -> bool:
	if not visible:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		if code == KEY_ESCAPE or code == KEY_E:
			close()
			return true
		if code == KEY_LEFT:
			_cycle(-1)
			return true
		if code == KEY_RIGHT:
			_cycle(1)
			return true
		if code == KEY_ENTER or code == KEY_KP_ENTER:
			if close_button != null and close_button.has_focus():
				close()
				return true
			if forge_button != null and not forge_button.disabled:
				_on_forge_pressed()
			return true
	return false


func _rebuild_cards() -> void:
	for card in cards:
		card.queue_free()
	cards.clear()
	unlocked_indices.clear()
	selected_pos = 0
	if equipment == null:
		return

	var weapons: Array = equipment.catalog.weapons
	for i in weapons.size():
		if equipment.weapon_available(i):
			unlocked_indices.append(i)

	var equipped_idx: int = int(equipment.weapon)
	for pos in unlocked_indices.size():
		if unlocked_indices[pos] == equipped_idx:
			selected_pos = pos
			break

	var count: int = unlocked_indices.size()
	if count == 0:
		return
	var cw: float = minf(CARD_MAX_WIDTH, (CARDS_ROW_WIDTH - CARD_GAP * float(count - 1)) / float(count))
	var total_w: float = cw * float(count) + CARD_GAP * float(count - 1)
	var start_x: float = CARDS_ROW_X + (CARDS_ROW_WIDTH - total_w) * 0.5
	for pos in count:
		var weapon_def: Dictionary = weapons[unlocked_indices[pos]]
		var card := WeaponCard.new()
		card.build(self, Vector2(start_x + (cw + CARD_GAP) * float(pos), CARDS_ROW_Y), Vector2(cw, CARD_HEIGHT), weapon_def)
		card.pressed.connect(_select_pos.bind(pos))
		cards.append(card)


func _select_pos(pos: int) -> void:
	if pos < 0 or pos >= unlocked_indices.size():
		return
	selected_pos = pos
	status_message = ""
	_refresh()


func _cycle(delta: int) -> void:
	if unlocked_indices.is_empty():
		return
	selected_pos = posmod(selected_pos + delta, unlocked_indices.size())
	status_message = ""
	_refresh()
	if selected_pos >= 0 and selected_pos < cards.size():
		cards[selected_pos].grab_focus()


func _current_weapon_def() -> Dictionary:
	if equipment == null or unlocked_indices.is_empty():
		return {}
	var wi: int = unlocked_indices[clampi(selected_pos, 0, unlocked_indices.size() - 1)]
	return equipment.catalog.weapons[wi]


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
	return int(t_cfg["cost"]) if t_cfg.has("cost") else DEFAULT_UPGRADE_COST


func _stage_max_level() -> int:
	var t_cfg: Dictionary = _teeth_cfg()
	return int(t_cfg["max_level"]) if t_cfg.has("max_level") else DEFAULT_MAX_LEVEL


func _mult_per_level() -> float:
	var t_cfg: Dictionary = _teeth_cfg()
	return float(t_cfg["damage_mult_per_level"]) if t_cfg.has("damage_mult_per_level") else DEFAULT_MULT_PER_LEVEL


func _stage_max_hp() -> int:
	if stages == null:
		return DEFAULT_BASE_HP
	if stages.has_method("effective_max_hp"):
		return int(stages.effective_max_hp())
	var prog: Dictionary = _progression_cfg()
	var base: int = int(prog.get("base_hp", DEFAULT_BASE_HP))
	var raw_bonus: Variant = stages.get("bonus_hp")
	if raw_bonus != null:
		return mini(_stage_max_hp_cap(), base + int(raw_bonus))
	return base


func _stage_max_hp_cap() -> int:
	if stages == null:
		return DEFAULT_MAX_HP_CAP
	var prog: Dictionary = _progression_cfg()
	return int(prog["max_hp"]) if prog.has("max_hp") else DEFAULT_MAX_HP_CAP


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


func _can_upgrade(wid: String) -> bool:
	if stages == null or wid.is_empty():
		return false
	if stages.has_method("can_upgrade_weapon"):
		return bool(stages.can_upgrade_weapon(wid, true))
	return _stage_teeth() >= _stage_cost() and _weapon_level(wid) < _stage_max_level()


func _summarize_weapon(weapon_def: Dictionary) -> Dictionary:
	var wid: String = str(weapon_def.get("id", ""))
	return WeaponStats.summarize(weapon_def, fallback_spear, _weapon_level(wid), _mult_per_level())


func _on_forge_pressed() -> void:
	var w_def: Dictionary = _current_weapon_def()
	var wid: String = str(w_def.get("id", ""))
	if wid.is_empty() or not _can_upgrade(wid):
		return
	if stages == null or not stages.has_method("upgrade_weapon"):
		return
	var before_level: int = _weapon_level(wid)
	var before_teeth: int = _stage_teeth()
	stages.upgrade_weapon(wid, true)
	var after_level: int = _weapon_level(wid)
	if after_level > before_level or _stage_teeth() < before_teeth:
		var updated_stats: Dictionary = _summarize_weapon(w_def)
		status_message = "FORGED %s TO LEVEL %d  (+%d%% DMG)" % [
			str(updated_stats.get("name", wid)).to_upper(),
			after_level,
			int(updated_stats.get("bonus_pct", 0)),
		]
		status_color = W.SEA
		_refresh()
		upgraded.emit(wid)
	else:
		_refresh()


func _refresh() -> void:
	var teeth: int = _stage_teeth()
	var cost: int = _stage_cost()
	var max_level: int = _stage_max_level()
	var mult_pct: int = roundi(_mult_per_level() * 100.0)

	teeth_header.text = "DINOSAUR TEETH: %d" % teeth
	cost_header.text = "COST: %d TEETH / UPGRADE   (+%d%% DMG)" % [cost, mult_pct]
	hp_header.text = "MAX HP: %d / %d" % [_stage_max_hp(), _stage_max_hp_cap()]

	for pos in cards.size():
		var w_def: Dictionary = equipment.catalog.weapons[unlocked_indices[pos]]
		cards[pos].update_view(pos == selected_pos, _summarize_weapon(w_def))

	var current_def: Dictionary = _current_weapon_def()
	if current_def.is_empty():
		weapon_title.text = "NO WEAPONS UNLOCKED"
		weapon_skill.text = ""
		footer_stats.text = ""
		notice_label.text = ""
		forge_button.disabled = true
		forge_button.modulate = DISABLED_MODULATE
		forge_button.focus_mode = Control.FOCUS_NONE
		forge_button.mouse_default_cursor_shape = Control.CURSOR_ARROW
		return

	var s: Dictionary = _summarize_weapon(current_def)
	var wid: String = str(s.get("id", ""))
	var level: int = int(s.get("level", 0))
	var bonus_pct: int = int(s.get("bonus_pct", 0))
	var maxed: bool = level >= max_level
	var can_forge: bool = _can_upgrade(wid)

	weapon_title.text = str(s.get("name", "")).to_upper() + ("   (+%d%% DMG)" % bonus_pct if bonus_pct > 0 else "")
	weapon_skill.text = str(s.get("skill", "")).to_upper()

	var row_values: Array[Array] = [
		["%d / %d" % [level, max_level], "MAX" if maxed else "%d / %d" % [level + 1, max_level]],
		[str(int(s.get("light", 0))), "MAX" if maxed else str(int(s.get("next_light", 0)))],
		[str(int(s.get("heavy", 0))), "MAX" if maxed else str(int(s.get("next_heavy", 0)))],
		[str(int(s.get("counter", 0))), "MAX" if maxed else str(int(s.get("next_counter", 0)))],
	]
	for i in stat_rows.size():
		var row: Dictionary = stat_rows[i]
		var cur_lbl: Label = row["cur"]
		var arrow_lbl: Label = row["arrow"]
		var next_lbl: Label = row["next"]
		cur_lbl.text = str(row_values[i][0])
		next_lbl.text = str(row_values[i][1])
		arrow_lbl.visible = not maxed
		next_lbl.add_theme_color_override("font_color", W.GOLD if maxed else W.SEA)

	footer_stats.text = "POISE: %d   ·   RANGE: %d   ·   PACE: %s" % [
		int(s.get("poise", 0)),
		int(s.get("reach", 0)),
		str(s.get("pace", "")).to_upper(),
	]

	forge_button.caption = "FORGE +%d%% DMG  [%d TEETH]" % [mult_pct, cost]
	forge_button.disabled = not can_forge
	forge_button.modulate = Color.WHITE if can_forge else DISABLED_MODULATE
	forge_button.focus_mode = Control.FOCUS_ALL if can_forge else Control.FOCUS_NONE
	forge_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_forge else Control.CURSOR_ARROW
	forge_button.queue_redraw()

	if not status_message.is_empty():
		notice_label.text = status_message
		notice_label.add_theme_color_override("font_color", status_color)
	elif maxed:
		notice_label.text = "MAX UPGRADE REACHED"
		notice_label.add_theme_color_override("font_color", W.GOLD)
	elif teeth < cost:
		notice_label.text = "Need %d Dinosaur Teeth to upgrade (have %d). Defeat bosses to earn 1–5 teeth." % [cost, teeth]
		notice_label.add_theme_color_override("font_color", WARN_TEXT)
	else:
		notice_label.text = "Forging permanently boosts all damage for this weapon by +%d%%." % mult_pct
		notice_label.add_theme_color_override("font_color", W.GOLD)

	pips_canvas.queue_redraw()


func _draw_level_pips() -> void:
	var current_def: Dictionary = _current_weapon_def()
	if current_def.is_empty():
		return
	var max_level: int = maxi(1, _stage_max_level())
	var level: int = _weapon_level(str(current_def.get("id", "")))
	var font: Font = get_theme_default_font()
	var pip_w: float = minf(PIP_WIDTH, (PIPS_MAX_WIDTH - float(max_level - 1) * PIP_GAP) / float(max_level))
	var total_w: float = float(max_level) * pip_w + float(max_level - 1) * PIP_GAP
	var caption: String = "FORGE LEVEL  %d / %d" % [level, max_level]
	pips_canvas.draw_string(font, Vector2(0, 18), caption, HORIZONTAL_ALIGNMENT_CENTER, total_w, 15, W.GOLD)
	for i in max_level:
		var px: float = float(i) * (pip_w + PIP_GAP)
		var rect := Rect2(px, 36.0, pip_w, PIP_HEIGHT)
		var fill: Color = PIP_EMPTY_FILL
		var rim: Color = PIP_EMPTY_RIM
		if i < level:
			fill = W.SEA
			rim = W.BONE
		elif i == level and level < max_level and _stage_teeth() >= _stage_cost():
			fill = Color("3a2b1d")
			rim = W.GOLD
		W.Ornament.plaque(pips_canvas, rect, fill, rim, 5.0)
	var mult_pct: int = roundi(_mult_per_level() * 100.0)
	var bonus_text: String = "+%d%% TOTAL DAMAGE" % (level * mult_pct)
	pips_canvas.draw_string(font, Vector2(0, 78), bonus_text, HORIZONTAL_ALIGNMENT_CENTER, total_w, 14, W.SEA if level > 0 else SECONDARY_TEXT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP_COLOR)
	W.Ornament.plaque(self, OUTER_RECT, OUTER_FILL, W.GOLD, 22.0)
	W.Ornament.plaque(self, INNER_RECT, Color.TRANSPARENT, INNER_RIM, 18.0)
	for side in [-1, 1]:
		var crest_pos := Vector2(CANVAS_SIZE.x * 0.5 + float(side) * CREST_OFFSET_X, CREST_Y)
		W.crest(self, crest_pos, CREST_RADIUS, W.GOLD)
		var line_start := crest_pos + Vector2(float(side) * 36.0, 0.0)
		var line_end := Vector2(OUTER_RECT.position.x + 36.0 if side < 0 else OUTER_RECT.end.x - 36.0, CREST_Y)
		draw_line(line_start, line_end, PANEL_RIM, 2.0, true)
	W.Ornament.plaque(self, INFO_RECT, INFO_FILL, INFO_RIM, 12.0)
	W.Ornament.plaque(self, PANEL_RECT, PANEL_FILL, PANEL_RIM, 18.0)
	draw_line(
		Vector2(PANEL_RECT.position.x + 48.0, PANEL_DIVIDER_Y),
		Vector2(PANEL_RECT.end.x - 48.0, PANEL_DIVIDER_Y),
		INNER_RIM,
		1.5,
		true
	)
