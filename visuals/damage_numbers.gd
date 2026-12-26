extends RefCounted
## Object-pooled floating damage, heal, guard, boon, ally, and hazard numbers.
## Pure presentation layer: reads styling and physics from data/oasis.json.

class DamagePopup:
	var active: bool = false
	var world_pos: Vector2 = Vector2.ZERO
	var offset: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var age: float = 0.0
	var life: float = 0.85
	var text: String = ""
	var color: Color = Color.WHITE
	var font_size: int = 24
	var pop_scale: float = 1.42

const DEFAULT_POOL_SIZE: int = 48
const DEFAULT_LIFETIME: float = 0.85
const DEFAULT_RISE_SPEED: float = 72.0
const DEFAULT_GRAVITY: float = 92.0
const DEFAULT_SPREAD_X: float = 38.0
const DEFAULT_BASE_OFFSET_Y: float = -108.0
const DEFAULT_POP_DURATION: float = 0.14
const DEFAULT_POP_SCALE: float = 1.42
const DEFAULT_OUTLINE_SIZE: int = 6
const DEFAULT_FADE_START: float = 0.45
const DEFAULT_FONT_SIZE: int = 24
const DEFAULT_COLOR_HEX: String = "fff2c6"
const OUTLINE_COLOR: Color = Color("20121e")

var pool: Array[DamagePopup] = []
var cursor: int = 0
var pool_size: int = DEFAULT_POOL_SIZE
var lifetime: float = DEFAULT_LIFETIME
var rise_speed: float = DEFAULT_RISE_SPEED
var gravity: float = DEFAULT_GRAVITY
var spread_x: float = DEFAULT_SPREAD_X
var base_offset_y: float = DEFAULT_BASE_OFFSET_Y
var pop_duration: float = DEFAULT_POP_DURATION
var pop_scale: float = DEFAULT_POP_SCALE
var outline_size: int = DEFAULT_OUTLINE_SIZE
var fade_start: float = DEFAULT_FADE_START
var sizes: Dictionary = {}
var colors: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _init(cfg: Dictionary = {}) -> void:
	rng.randomize()
	configure(cfg)

func configure(cfg: Dictionary) -> void:
	pool_size = maxi(1, int(cfg.get("pool_size", DEFAULT_POOL_SIZE)))
	lifetime = maxf(0.05, float(cfg.get("lifetime", DEFAULT_LIFETIME)))
	rise_speed = float(cfg.get("rise_speed", DEFAULT_RISE_SPEED))
	gravity = float(cfg.get("gravity", DEFAULT_GRAVITY))
	spread_x = maxf(0.0, float(cfg.get("spread_x", DEFAULT_SPREAD_X)))
	base_offset_y = float(cfg.get("base_offset_y", DEFAULT_BASE_OFFSET_Y))
	pop_duration = maxf(0.0, float(cfg.get("pop_duration", DEFAULT_POP_DURATION)))
	pop_scale = maxf(0.5, float(cfg.get("pop_scale", DEFAULT_POP_SCALE)))
	outline_size = maxi(0, int(cfg.get("outline_size", DEFAULT_OUTLINE_SIZE)))
	fade_start = clampf(float(cfg.get("fade_start", DEFAULT_FADE_START)), 0.0, 0.99)
	var raw_sizes: Variant = cfg.get("sizes", {})
	sizes = (raw_sizes as Dictionary).duplicate() if raw_sizes is Dictionary else {}
	var raw_colors: Variant = cfg.get("colors", {})
	colors = (raw_colors as Dictionary).duplicate() if raw_colors is Dictionary else {}
	pool.clear()
	pool.resize(pool_size)
	for i in pool_size:
		var slot: DamagePopup = DamagePopup.new()
		slot.life = lifetime
		slot.pop_scale = pop_scale
		pool[i] = slot
	cursor = 0

func clear() -> void:
	for slot: DamagePopup in pool:
		slot.active = false
		slot.age = 0.0
	cursor = 0

func spawn(world_pos: Vector2, amount: int, kind: String, label: String = "") -> void:
	if pool.is_empty():
		return
	var slot: DamagePopup = pool[cursor]
	cursor = (cursor + 1) % pool.size()
	var formatted: String
	match kind:
		"heal":
			formatted = "+%d" % absi(amount)
		"player_hit":
			formatted = "-%d" % absi(amount)
		"heavy", "counter":
			formatted = "%d!" % amount
		"guard":
			formatted = "%d" % amount
		_:
			formatted = "%d" % amount
	if kind in ["boon", "hazard"] and not label.is_empty():
		formatted = "%d %s" % [amount, label]
	var size_val: int = int(sizes.get(kind, DEFAULT_FONT_SIZE))
	var color_hex: String = str(colors.get(kind, DEFAULT_COLOR_HEX))
	var jitter_x: float = rng.randf_range(-spread_x * 0.35, spread_x * 0.35)
	var jitter_y: float = rng.randf_range(-spread_x * 0.25, spread_x * 0.25)
	var vx: float = rng.randf_range(-spread_x, spread_x)
	var vy: float = -rise_speed * rng.randf_range(0.88, 1.16)
	slot.active = true
	slot.world_pos = world_pos
	slot.offset = Vector2(jitter_x, base_offset_y + jitter_y)
	slot.vel = Vector2(vx, vy)
	slot.age = 0.0
	slot.life = lifetime
	slot.text = formatted
	slot.color = Color(color_hex)
	slot.font_size = size_val
	slot.pop_scale = pop_scale

func step(delta: float) -> void:
	if delta <= 0.0:
		return
	for slot: DamagePopup in pool:
		if not slot.active:
			continue
		slot.age += delta
		if slot.age >= slot.life:
			slot.active = false
			continue
		slot.offset += slot.vel * delta
		slot.vel.y += gravity * delta

func draw(c) -> void:
	if c == null:
		return
	var font: Font = ThemeDB.fallback_font
	var drew_any: bool = false
	for slot: DamagePopup in pool:
		if not slot.active:
			continue
		drew_any = true
		var alpha: float = 1.0
		var fade_time: float = slot.life * fade_start
		if slot.age > fade_time and slot.life > fade_time:
			var ft: float = clampf((slot.age - fade_time) / (slot.life - fade_time), 0.0, 1.0)
			alpha = 1.0 - ft * ft
		var scale_val: float = 1.0
		if pop_duration > 0.0 and slot.age < pop_duration:
			var t: float = clampf(slot.age / pop_duration, 0.0, 1.0)
			var inv: float = t - 1.0
			var c1: float = 1.70158
			var c3: float = c1 + 1.0
			var eased: float = 1.0 + c3 * inv * inv * inv + c1 * inv * inv
			scale_val = maxf(0.25, lerpf(slot.pop_scale, 1.0, eased))
		var screen_pos: Vector2 = c.screen(slot.world_pos) + slot.offset
		var text_size: Vector2 = font.get_string_size(slot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, slot.font_size)
		var origin: Vector2 = Vector2(-text_size.x * 0.5, text_size.y * 0.25)
		var fill_col: Color = Color(slot.color, slot.color.a * alpha)
		var outline_col: Color = Color(OUTLINE_COLOR, alpha)
		c.draw_set_transform(screen_pos, 0.0, Vector2(scale_val, scale_val))
		if outline_size > 0:
			c.draw_string_outline(font, origin, slot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, slot.font_size, outline_size, outline_col)
		c.draw_string(font, origin, slot.text, HORIZONTAL_ALIGNMENT_LEFT, -1, slot.font_size, fill_col)
	if drew_any:
		c.draw_set_transform(Vector2.ZERO)

func active_count() -> int:
	var count: int = 0
	for slot: DamagePopup in pool:
		if slot.active:
			count += 1
	return count

func capacity() -> int:
	return pool.size()
