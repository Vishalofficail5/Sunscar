extends RefCounted
## Presentation layer for the Harewarden ally sprite, grounded shadow, slash arc, and badge.

const AllySim = preload("res://simulation/ally.gd")

const CELL_WIDTH: float = 313.0
const CELL_HEIGHT: float = 313.0
const CELL_STRIDE: float = 314.0
const ANCHOR_Y_PX: float = 284.0
const ANCHOR_Y_RATIO: float = ANCHOR_Y_PX / CELL_HEIGHT
const DEFAULT_SIZE: float = 168.0
const FRAME_MIN: int = 0
const FRAME_MAX: int = 3

const SHADOW_RADIUS_SCALE: float = 0.34
const SHADOW_COLOR: Color = Color(0.08, 0.03, 0.10, 0.42)
const RING_RADIUS_SCALE: float = 0.27
const RING_SEGMENTS: int = 36
const RING_OUTER_WIDTH: float = 5.0
const RING_INNER_WIDTH: float = 2.4
const RING_OUTER_COLOR: Color = Color(0.16, 0.08, 0.16, 0.70)
const RING_TEAL: Color = Color(0.36, 0.94, 0.80, 0.68)
const RING_AMBER: Color = Color(1.0, 0.72, 0.30, 0.82)

const TINT_IDLE: Color = Color.WHITE
const TINT_WINDUP: Color = Color(1.05, 0.97, 0.88, 1.0)
const TINT_SLASH: Color = Color(1.08, 1.00, 0.90, 1.0)
const TINT_STAGGER: Color = Color(0.92, 0.84, 0.90, 1.0)

const WINDUP_GLOW_COLOR: Color = Color(1.0, 0.72, 0.28, 0.26)
const WINDUP_GLOW_RADIUS_SCALE: float = 0.24
const WINDUP_GLOW_OFFSET_Y: float = -0.62

const SLASH_RADIUS_SCALE: float = 0.56
const SLASH_CENTER_X_SCALE: float = 0.18
const SLASH_CENTER_Y_SCALE: float = -0.34
const SLASH_START_ANGLE: float = -1.08
const SLASH_END_ANGLE: float = 0.62
const SLASH_SEGMENTS: int = 18
const SLASH_GLOW_WIDTH: float = 16.0
const SLASH_CORE_WIDTH: float = 6.5
const SLASH_MIN_WIDTH_FACTOR: float = 0.45
const SLASH_WIDTH_SPAN: float = 0.55
const DEFAULT_SLASH_TICKS: float = 16.0
const SLASH_GLOW_COLOR: Color = Color(1.0, 0.68, 0.20, 0.46)
const SLASH_CORE_COLOR: Color = Color(1.0, 0.90, 0.56, 0.94)

const BADGE_TEXT: String = "ALLY"
const BADGE_FONT_SIZE: int = 12
const BADGE_WIDTH: float = 48.0
const BADGE_HEIGHT: float = 19.0
const BADGE_OFFSET_Y_SCALE: float = 0.96
const BADGE_BORDER_WIDTH: float = 1.5
const BADGE_TEXT_BASELINE_OFFSET: float = 13.5
const BADGE_BG: Color = Color(0.11, 0.07, 0.14, 0.80)
const BADGE_BORDER: Color = Color(1.0, 0.73, 0.32, 0.85)
const BADGE_TEXT_COLOR: Color = Color("fff1bf")


static func draw_shadow(c, ally) -> void:
	if c == null or ally == null:
		return
	var foot: Vector2 = c.screen(ally.pos)
	var proj: float = float(c.projection)
	var size: float = float(ally.cfg.get("size", DEFAULT_SIZE))
	var active: bool = ally.state == AllySim.State.WINDUP or ally.state == AllySim.State.SLASH
	var ring_color: Color = RING_AMBER if active else RING_TEAL

	c.draw_set_transform(foot, 0.0, Vector2(1.0, proj))
	c.draw_circle(Vector2.ZERO, size * SHADOW_RADIUS_SCALE, SHADOW_COLOR)
	c.draw_arc(Vector2.ZERO, size * RING_RADIUS_SCALE, 0.0, TAU, RING_SEGMENTS, RING_OUTER_COLOR, RING_OUTER_WIDTH, true)
	c.draw_arc(Vector2.ZERO, size * RING_RADIUS_SCALE, 0.0, TAU, RING_SEGMENTS, ring_color, RING_INNER_WIDTH, true)
	c.draw_set_transform(Vector2.ZERO)


static func draw(c, ally) -> void:
	if c == null or ally == null:
		return
	if not c.art.has(ally.atlas):
		return
	var tex: Texture2D = c.art[ally.atlas]
	if tex == null:
		return

	var foot: Vector2 = c.screen(ally.pos)
	var size: float = float(ally.cfg.get("size", DEFAULT_SIZE))
	var frame_idx: int = clampi(int(ally.frame), FRAME_MIN, FRAME_MAX)
	var region := Rect2(Vector2(float(frame_idx) * CELL_STRIDE, 0.0), Vector2(CELL_WIDTH, CELL_HEIGHT))
	var anchor_y: float = size * ANCHOR_Y_RATIO
	var x_axis := Vector2.LEFT if ally.flip else Vector2.RIGHT
	var tint: Color = _state_tint(ally.state)

	if ally.state == AllySim.State.WINDUP:
		c.draw_circle(foot + Vector2(0.0, size * WINDUP_GLOW_OFFSET_Y), size * WINDUP_GLOW_RADIUS_SCALE, WINDUP_GLOW_COLOR)

	c.draw_set_transform_matrix(Transform2D(x_axis, Vector2.DOWN, foot))
	c.draw_texture_rect_region(tex, Rect2(-size * 0.5, -anchor_y, size, size), region, tint, false, true)
	if ally.state == AllySim.State.SLASH:
		_draw_slash_arc(c, ally, size)
	c.draw_set_transform(Vector2.ZERO)

	_draw_badge(c, foot, size)


static func _state_tint(state: int) -> Color:
	match state:
		AllySim.State.WINDUP:
			return TINT_WINDUP
		AllySim.State.SLASH:
			return TINT_SLASH
		AllySim.State.STAGGER:
			return TINT_STAGGER
		_:
			return TINT_IDLE


static func _draw_slash_arc(c, ally, size: float) -> void:
	var slash_ticks: float = maxf(1.0, float(ally.cfg.get("slash_ticks", DEFAULT_SLASH_TICKS)))
	var progress: float = clampf(float(ally.timer) / slash_ticks, 0.0, 1.0)
	var width_scale: float = SLASH_MIN_WIDTH_FACTOR + SLASH_WIDTH_SPAN * progress
	var center := Vector2(size * SLASH_CENTER_X_SCALE, size * SLASH_CENTER_Y_SCALE)
	var radius: float = size * SLASH_RADIUS_SCALE
	var glow_col := Color(SLASH_GLOW_COLOR.r, SLASH_GLOW_COLOR.g, SLASH_GLOW_COLOR.b, SLASH_GLOW_COLOR.a * progress)
	var core_col := Color(SLASH_CORE_COLOR.r, SLASH_CORE_COLOR.g, SLASH_CORE_COLOR.b, SLASH_CORE_COLOR.a * progress)
	c.draw_arc(center, radius, SLASH_START_ANGLE, SLASH_END_ANGLE, SLASH_SEGMENTS, glow_col, SLASH_GLOW_WIDTH * width_scale, true)
	c.draw_arc(center, radius, SLASH_START_ANGLE, SLASH_END_ANGLE, SLASH_SEGMENTS, core_col, SLASH_CORE_WIDTH * width_scale, true)


static func _draw_badge(c, foot: Vector2, size: float) -> void:
	var top_left := foot + Vector2(-BADGE_WIDTH * 0.5, -size * BADGE_OFFSET_Y_SCALE - BADGE_HEIGHT)
	var badge_rect := Rect2(top_left, Vector2(BADGE_WIDTH, BADGE_HEIGHT))
	c.draw_rect(badge_rect, BADGE_BG, true)
	c.draw_rect(badge_rect, BADGE_BORDER, false, BADGE_BORDER_WIDTH)
	var font: Font = ThemeDB.fallback_font
	c.draw_string(
		font,
		top_left + Vector2(0.0, BADGE_TEXT_BASELINE_OFFSET),
		BADGE_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER,
		BADGE_WIDTH,
		BADGE_FONT_SIZE,
		BADGE_TEXT_COLOR
	)
