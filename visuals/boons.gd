extends RefCounted
## Presentation layer for Boss-Slayer weapon auras and world burst VFX.
## Stateless drawing helpers using foreshortened ground projection.

const MIN_SEGMENT_LEN_SQ: float = 4.0
const DEFAULT_PROJECTION: float = 0.68
const ANIM_SPEED_RAD: float = 0.19
const BODY_LIFT_Y: float = -48.0

const ID_FLAME_EDGE: String = "flame_edge"
const ID_STORM_ARC: String = "storm_arc"
const ID_VENOM_EDGE: String = "venom_edge"
const ID_SOLAR_WRATH: String = "solar_wrath"

const COLOR_FLAME_DEFAULT: Color = Color("ff6b2b")
const COLOR_FLAME_MID: Color = Color("ffa63b")
const COLOR_FLAME_CORE: Color = Color("fff0b8")
const COLOR_STORM_DEFAULT: Color = Color("5aeaff")
const COLOR_STORM_CORE: Color = Color("ebffff")
const COLOR_VENOM_DEFAULT: Color = Color("a8ff4f")
const COLOR_VENOM_DEEP: Color = Color("43a81e")
const COLOR_SOLAR_DEFAULT: Color = Color("ffd95e")
const COLOR_SOLAR_CORE: Color = Color("fff7d1")
const COLOR_SHOCK_CORE: Color = Color("fff9e8")

const AURA_START_T: float = 0.25
const AURA_END_T: float = 1.0
const AURA_FLAME_SEGMENTS: int = 8
const AURA_FLAME_GLOW_WIDTH: float = 14.0
const AURA_FLAME_CORE_WIDTH: float = 5.5
const AURA_FLAME_WAVE_AMP: float = 9.0
const AURA_FLAME_WAVE_FREQ: float = 7.4
const AURA_FLAME_LICK_BASE: float = 6.0
const AURA_FLAME_LICK_VAR: float = 9.0
const AURA_FLAME_TIP_GLOW: float = 18.0
const AURA_FLAME_TIP_CORE: float = 7.5
const AURA_FLAME_OUTER_ALPHA: float = 0.34
const AURA_FLAME_MID_ALPHA: float = 0.68
const AURA_FLAME_CORE_ALPHA: float = 0.90

const AURA_STORM_SEGMENTS: int = 6
const AURA_STORM_JITTER: float = 11.0
const AURA_STORM_GLOW_WIDTH: float = 7.5
const AURA_STORM_CORE_WIDTH: float = 2.4
const AURA_STORM_GLOW_ALPHA: float = 0.56
const AURA_STORM_CORE_ALPHA: float = 0.96
const AURA_STORM_TIP_SPARK: float = 12.0
const AURA_STORM_STEP_SEED: float = 3.7

const AURA_VENOM_GLOW_WIDTH: float = 11.0
const AURA_VENOM_CORE_WIDTH: float = 3.6
const AURA_VENOM_GLOW_ALPHA: float = 0.36
const AURA_VENOM_CORE_ALPHA: float = 0.85
const AURA_VENOM_DRIP_COUNT: int = 3
const AURA_VENOM_DRIP_FALL: float = 24.0
const AURA_VENOM_DRIP_RADIUS: float = 3.6
const AURA_VENOM_DRIP_PHASE_STEP: float = 0.33
const AURA_VENOM_DRIP_RATE: float = 0.04

const AURA_SOLAR_GLOW_WIDTH: float = 18.0
const AURA_SOLAR_CORE_WIDTH: float = 5.0
const AURA_SOLAR_GLOW_ALPHA: float = 0.38
const AURA_SOLAR_CORE_ALPHA: float = 0.92
const AURA_SOLAR_RAY_COUNT: int = 6
const AURA_SOLAR_RAY_INNER: float = 8.0
const AURA_SOLAR_RAY_OUTER: float = 25.0
const AURA_SOLAR_RAY_PULSE: float = 7.0
const AURA_SOLAR_RAY_WIDTH: float = 3.0
const AURA_SOLAR_HALO_RADIUS: float = 22.0
const AURA_SOLAR_HALO_ALPHA: float = 0.28
const AURA_SOLAR_MOTE_COUNT: int = 3
const AURA_SOLAR_MOTE_RADIUS: float = 3.2
const AURA_SOLAR_MOTE_ORBIT: float = 14.0
const AURA_SOLAR_MOTE_SPEED: float = 1.6

const RING_SEGMENTS: int = 40
const SMALL_RING_SEGMENTS: int = 24
const BOLT_SEGMENTS: int = 7
const BOLT_JITTER_SCALE: float = 0.14
const BOLT_GLOW_WIDTH: float = 10.0
const BOLT_CORE_WIDTH: float = 3.2
const CLEAVE_HEIGHT: float = 360.0
const CLEAVE_SEGMENTS: int = 8
const CLEAVE_JITTER: float = 26.0
const CLEAVE_GLOW_WIDTH: float = 22.0
const CLEAVE_CORE_WIDTH: float = 7.5
const NOVA_SPARK_COUNT: int = 10
const NOVA_GLOW_WIDTH: float = 14.0
const NOVA_MID_WIDTH: float = 6.5
const NOVA_CORE_WIDTH: float = 2.8
const SHOCK_TICK_COUNT: int = 12
const SHOCK_GLOW_WIDTH: float = 11.0
const SHOCK_CORE_WIDTH: float = 3.6
const PHOENIX_PLUME_COUNT: int = 7
const PHOENIX_PLUME_HEIGHT: float = 42.0
const SIPHON_SEGMENTS: int = 10
const SIPHON_ARC_LIFT: float = 48.0
const SIPHON_GLOW_WIDTH: float = 9.0
const SIPHON_CORE_WIDTH: float = 3.2
const DOT_PUFF_COUNT: int = 3
const DOT_PUFF_RISE: float = 52.0
const DOT_PUFF_RADIUS: float = 7.5
const MIN_RADIUS_FLOOR: float = 8.0
const RING_EXPAND_BASE: float = 0.24
const RING_EXPAND_SPAN: float = 0.76
const RING_FILL_ALPHA: float = 0.20


static func draw_weapon_aura(c, hero, boons) -> void:
	if c == null or hero == null or boons == null:
		return
	if boons.unlocked == null or boons.unlocked.is_empty():
		return
	var grip: Vector2 = hero.grip
	var tip: Vector2 = hero.tip
	var span: Vector2 = tip - grip
	if span.length_squared() < MIN_SEGMENT_LEN_SQ:
		return
	var start: Vector2 = grip.lerp(tip, AURA_START_T)
	var normal: Vector2 = span.normalized().orthogonal()
	var phase: float = float(boons.time_ticks) * ANIM_SPEED_RAD

	if boons.has(ID_SOLAR_WRATH):
		_draw_solar_aura(c, start, tip, normal, phase, _boon_color(boons, ID_SOLAR_WRATH, COLOR_SOLAR_DEFAULT))
	if boons.has(ID_FLAME_EDGE):
		_draw_flame_aura(c, start, tip, normal, phase, _boon_color(boons, ID_FLAME_EDGE, COLOR_FLAME_DEFAULT))
	if boons.has(ID_VENOM_EDGE):
		_draw_venom_aura(c, start, tip, phase, _boon_color(boons, ID_VENOM_EDGE, COLOR_VENOM_DEFAULT))
	if boons.has(ID_STORM_ARC):
		_draw_storm_aura(c, start, tip, normal, float(boons.time_ticks), _boon_color(boons, ID_STORM_ARC, COLOR_STORM_DEFAULT))


static func draw_world_fx(c, boons) -> void:
	if c == null or boons == null:
		return
	if boons.bursts == null or boons.bursts.is_empty():
		return
	var proj: float = float(c.projection) if c.get("projection") != null else DEFAULT_PROJECTION
	for burst_variant in boons.bursts:
		if not (burst_variant is Dictionary):
			continue
		var burst: Dictionary = burst_variant as Dictionary
		var kind: String = str(burst.get("kind", ""))
		var life: float = maxf(1.0, float(burst.get("life", 18)))
		var age: float = clampf(float(burst.get("age", 0)), 0.0, life)
		var progress: float = age / life
		var alpha: float = clampf(1.0 - progress, 0.0, 1.0)
		var radius: float = maxf(MIN_RADIUS_FLOOR, float(burst.get("radius", 48.0)))
		var color: Color = burst.get("color", COLOR_FLAME_DEFAULT) as Color
		var world_pos: Vector2 = burst.get("pos", Vector2.ZERO) as Vector2
		var foot: Vector2 = _screen_pos(c, world_pos)

		match kind:
			"nova":
				_draw_nova_fx(c, foot, proj, radius, progress, alpha, color)
			"shock":
				_draw_shock_fx(c, foot, proj, radius, progress, alpha, color)
			"phoenix":
				_draw_phoenix_fx(c, foot, proj, radius, progress, alpha, color)
			"arc":
				var from_pt: Vector2 = _screen_pos(c, burst.get("from", world_pos) as Vector2)
				var to_pt: Vector2 = _screen_pos(c, burst.get("to", world_pos) as Vector2)
				_draw_arc_fx(c, from_pt, to_pt, proj, radius, progress, alpha, color)
			"cleave":
				_draw_cleave_fx(c, foot, proj, radius, progress, alpha, color)
			"siphon":
				var src_pt: Vector2 = _screen_pos(c, burst.get("from", world_pos) as Vector2)
				var dst_pt: Vector2 = _screen_pos(c, burst.get("to", world_pos) as Vector2)
				_draw_siphon_fx(c, src_pt, dst_pt, proj, radius, progress, alpha, color)
			"flame":
				_draw_dot_fx(c, foot, proj, radius, progress, alpha, color, COLOR_FLAME_CORE)
			"venom":
				_draw_dot_fx(c, foot, proj, radius, progress, alpha, color, COLOR_VENOM_DEEP)


static func _draw_flame_aura(c, start: Vector2, tip: Vector2, normal: Vector2, phase: float, base: Color) -> void:
	c.draw_line(start, tip, Color(base.r, base.g, base.b, AURA_FLAME_OUTER_ALPHA), AURA_FLAME_GLOW_WIDTH, true)
	c.draw_line(start, tip, Color(COLOR_FLAME_MID.r, COLOR_FLAME_MID.g, COLOR_FLAME_MID.b, AURA_FLAME_MID_ALPHA), AURA_FLAME_CORE_WIDTH, true)
	var points := PackedVector2Array()
	for i in range(AURA_FLAME_SEGMENTS + 1):
		var frac: float = float(i) / float(AURA_FLAME_SEGMENTS)
		var base_pt: Vector2 = start.lerp(tip, frac)
		var taper: float = sin(PI * frac)
		var wave: float = sin(phase + frac * AURA_FLAME_WAVE_FREQ) * AURA_FLAME_WAVE_AMP * taper
		points.append(base_pt + normal * wave + Vector2(0.0, -taper * AURA_FLAME_LICK_BASE))
	c.draw_polyline(points, Color(COLOR_FLAME_CORE.r, COLOR_FLAME_CORE.g, COLOR_FLAME_CORE.b, AURA_FLAME_CORE_ALPHA), AURA_FLAME_CORE_WIDTH * 0.55, true)
	for i in range(1, AURA_FLAME_SEGMENTS, 2):
		var frac_l: float = float(i) / float(AURA_FLAME_SEGMENTS)
		var pt: Vector2 = start.lerp(tip, frac_l)
		var lick_h: float = AURA_FLAME_LICK_BASE + absf(sin(phase * 1.4 + frac_l * 5.0)) * AURA_FLAME_LICK_VAR
		c.draw_circle(pt + Vector2(0.0, -lick_h * 0.65), AURA_FLAME_CORE_WIDTH * (0.75 + 0.35 * sin(phase + i)), Color(base.r, base.g, base.b, AURA_FLAME_MID_ALPHA))
	c.draw_circle(tip, AURA_FLAME_TIP_GLOW, Color(base.r, base.g, base.b, AURA_FLAME_OUTER_ALPHA))
	c.draw_circle(tip, AURA_FLAME_TIP_CORE, Color(COLOR_FLAME_CORE.r, COLOR_FLAME_CORE.g, COLOR_FLAME_CORE.b, AURA_FLAME_CORE_ALPHA))


static func _draw_storm_aura(c, start: Vector2, tip: Vector2, normal: Vector2, ticks: float, base: Color) -> void:
	var step_seed: float = floorf(ticks * 0.5) * AURA_STORM_STEP_SEED
	var points := PackedVector2Array()
	for i in range(AURA_STORM_SEGMENTS + 1):
		var frac: float = float(i) / float(AURA_STORM_SEGMENTS)
		var pt: Vector2 = start.lerp(tip, frac)
		if i > 0 and i < AURA_STORM_SEGMENTS:
			var j: float = sin(step_seed + float(i) * 4.31) * AURA_STORM_JITTER
			pt += normal * j
		points.append(pt)
	c.draw_polyline(points, Color(base.r, base.g, base.b, AURA_STORM_GLOW_ALPHA), AURA_STORM_GLOW_WIDTH, true)
	c.draw_polyline(points, Color(COLOR_STORM_CORE.r, COLOR_STORM_CORE.g, COLOR_STORM_CORE.b, AURA_STORM_CORE_ALPHA), AURA_STORM_CORE_WIDTH, true)
	var spark_r: float = AURA_STORM_TIP_SPARK * (0.7 + 0.3 * absf(sin(step_seed)))
	c.draw_circle(tip, spark_r, Color(base.r, base.g, base.b, AURA_STORM_GLOW_ALPHA * 0.65))
	c.draw_circle(tip, spark_r * 0.42, Color(COLOR_STORM_CORE.r, COLOR_STORM_CORE.g, COLOR_STORM_CORE.b, AURA_STORM_CORE_ALPHA))


static func _draw_venom_aura(c, start: Vector2, tip: Vector2, phase: float, base: Color) -> void:
	c.draw_line(start, tip, Color(COLOR_VENOM_DEEP.r, COLOR_VENOM_DEEP.g, COLOR_VENOM_DEEP.b, AURA_VENOM_GLOW_ALPHA), AURA_VENOM_GLOW_WIDTH, true)
	c.draw_line(start, tip, Color(base.r, base.g, base.b, AURA_VENOM_CORE_ALPHA), AURA_VENOM_CORE_WIDTH, true)
	for i in range(AURA_VENOM_DRIP_COUNT):
		var anchor_t: float = 0.32 + 0.30 * float(i)
		var fall_t: float = fposmod(phase * AURA_VENOM_DRIP_RATE + float(i) * AURA_VENOM_DRIP_PHASE_STEP, 1.0)
		var drop_pos: Vector2 = start.lerp(tip, anchor_t) + Vector2(0.0, fall_t * AURA_VENOM_DRIP_FALL)
		var drop_alpha: float = (1.0 - fall_t) * AURA_VENOM_CORE_ALPHA
		var drop_r: float = AURA_VENOM_DRIP_RADIUS * (1.0 - fall_t * 0.45)
		c.draw_circle(drop_pos, drop_r, Color(base.r, base.g, base.b, drop_alpha))


static func _draw_solar_aura(c, start: Vector2, tip: Vector2, normal: Vector2, phase: float, base: Color) -> void:
	var pulse: float = 0.8 + 0.2 * sin(phase * 1.1)
	c.draw_line(start, tip, Color(base.r, base.g, base.b, AURA_SOLAR_GLOW_ALPHA * pulse), AURA_SOLAR_GLOW_WIDTH * pulse, true)
	c.draw_line(start, tip, Color(COLOR_SOLAR_CORE.r, COLOR_SOLAR_CORE.g, COLOR_SOLAR_CORE.b, AURA_SOLAR_CORE_ALPHA), AURA_SOLAR_CORE_WIDTH, true)
	c.draw_circle(tip, AURA_SOLAR_HALO_RADIUS * pulse, Color(base.r, base.g, base.b, AURA_SOLAR_HALO_ALPHA))
	for i in range(AURA_SOLAR_RAY_COUNT):
		var angle: float = phase * 0.45 + TAU * float(i) / float(AURA_SOLAR_RAY_COUNT)
		var dir: Vector2 = Vector2.from_angle(angle)
		var inner_pt: Vector2 = tip + dir * AURA_SOLAR_RAY_INNER
		var outer_len: float = AURA_SOLAR_RAY_OUTER + AURA_SOLAR_RAY_PULSE * sin(phase * 1.7 + float(i))
		var outer_pt: Vector2 = tip + dir * outer_len
		c.draw_line(inner_pt, outer_pt, Color(base.r, base.g, base.b, AURA_SOLAR_CORE_ALPHA * 0.72), AURA_SOLAR_RAY_WIDTH, true)
	for i in range(AURA_SOLAR_MOTE_COUNT):
		var frac: float = fposmod(0.2 + 0.34 * float(i) + phase * 0.08, 1.0)
		var orbit: float = sin(phase * AURA_SOLAR_MOTE_SPEED + float(i) * 2.1) * AURA_SOLAR_MOTE_ORBIT
		var mote_pt: Vector2 = start.lerp(tip, frac) + normal * orbit
		c.draw_circle(mote_pt, AURA_SOLAR_MOTE_RADIUS, Color(COLOR_SOLAR_CORE.r, COLOR_SOLAR_CORE.g, COLOR_SOLAR_CORE.b, AURA_SOLAR_CORE_ALPHA * 0.85))


static func _draw_nova_fx(c, foot: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color) -> void:
	var r: float = radius * (RING_EXPAND_BASE + RING_EXPAND_SPAN * sqrt(progress))
	c.draw_set_transform(foot, 0.0, Vector2(1.0, proj))
	c.draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, RING_FILL_ALPHA * alpha))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, RING_SEGMENTS, Color(color.r, color.g, color.b, alpha * 0.65), NOVA_GLOW_WIDTH * alpha, true)
	c.draw_arc(Vector2.ZERO, r * 0.94, 0.0, TAU, RING_SEGMENTS, Color(COLOR_FLAME_MID.r, COLOR_FLAME_MID.g, COLOR_FLAME_MID.b, alpha * 0.85), NOVA_MID_WIDTH * alpha, true)
	c.draw_arc(Vector2.ZERO, r * 0.86, 0.0, TAU, RING_SEGMENTS, Color(COLOR_FLAME_CORE.r, COLOR_FLAME_CORE.g, COLOR_FLAME_CORE.b, alpha), NOVA_CORE_WIDTH, true)
	for i in range(NOVA_SPARK_COUNT):
		var angle: float = TAU * float(i) / float(NOVA_SPARK_COUNT) + progress * 0.9
		var pt: Vector2 = Vector2.from_angle(angle) * r
		c.draw_circle(pt, NOVA_CORE_WIDTH * 1.9 * alpha, Color(COLOR_FLAME_CORE.r, COLOR_FLAME_CORE.g, COLOR_FLAME_CORE.b, alpha))
	c.draw_set_transform(Vector2.ZERO)


static func _draw_shock_fx(c, foot: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color) -> void:
	var r: float = radius * (RING_EXPAND_BASE + RING_EXPAND_SPAN * sqrt(progress))
	c.draw_set_transform(foot, 0.0, Vector2(1.0, proj))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, RING_SEGMENTS, Color(color.r, color.g, color.b, alpha * 0.85), SHOCK_GLOW_WIDTH * alpha, true)
	c.draw_arc(Vector2.ZERO, r * 0.92, 0.0, TAU, RING_SEGMENTS, Color(COLOR_SHOCK_CORE.r, COLOR_SHOCK_CORE.g, COLOR_SHOCK_CORE.b, alpha), SHOCK_CORE_WIDTH, true)
	for i in range(SHOCK_TICK_COUNT):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / float(SHOCK_TICK_COUNT))
		c.draw_line(dir * (r * 0.72), dir * (r * 1.08), Color(color.r, color.g, color.b, alpha * 0.85), SHOCK_CORE_WIDTH * alpha, true)
	c.draw_set_transform(Vector2.ZERO)


static func _draw_phoenix_fx(c, foot: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color) -> void:
	var r: float = radius * (RING_EXPAND_BASE + RING_EXPAND_SPAN * sqrt(progress))
	c.draw_set_transform(foot, 0.0, Vector2(1.0, proj))
	c.draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, RING_FILL_ALPHA * 1.25 * alpha))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, RING_SEGMENTS, Color(color.r, color.g, color.b, alpha * 0.90), NOVA_GLOW_WIDTH * alpha, true)
	c.draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, RING_SEGMENTS, Color(COLOR_FLAME_CORE.r, COLOR_FLAME_CORE.g, COLOR_FLAME_CORE.b, alpha * 0.85), NOVA_CORE_WIDTH, true)
	c.draw_set_transform(Vector2.ZERO)
	for i in range(PHOENIX_PLUME_COUNT):
		var angle: float = TAU * float(i) / float(PHOENIX_PLUME_COUNT)
		var base_pt: Vector2 = foot + Vector2(cos(angle) * r * 0.65, sin(angle) * r * 0.65 * proj)
		var top_pt: Vector2 = base_pt + Vector2(0.0, -PHOENIX_PLUME_HEIGHT * (0.4 + progress))
		c.draw_line(base_pt, top_pt, Color(color.r, color.g, color.b, alpha * 0.80), NOVA_MID_WIDTH * alpha, true)
		c.draw_circle(top_pt, NOVA_CORE_WIDTH * 1.5 * alpha, Color(COLOR_FLAME_CORE.r, COLOR_FLAME_CORE.g, COLOR_FLAME_CORE.b, alpha))


static func _draw_arc_fx(c, from_pt: Vector2, to_pt: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color) -> void:
	var a: Vector2 = from_pt + Vector2(0.0, BODY_LIFT_Y)
	var b: Vector2 = to_pt + Vector2(0.0, BODY_LIFT_Y)
	var span: Vector2 = b - a
	var length: float = maxf(1.0, span.length())
	var normal: Vector2 = (span / length).orthogonal()
	var jitter_amp: float = minf(34.0, length * BOLT_JITTER_SCALE)
	var pts := PackedVector2Array()
	for i in range(BOLT_SEGMENTS + 1):
		var frac: float = float(i) / float(BOLT_SEGMENTS)
		var pt: Vector2 = a.lerp(b, frac)
		if i > 0 and i < BOLT_SEGMENTS:
			var offset: float = sin(float(i) * 5.7 + progress * 19.0) * jitter_amp
			pt += normal * offset
		pts.append(pt)
	c.draw_polyline(pts, Color(color.r, color.g, color.b, alpha * 0.78), BOLT_GLOW_WIDTH * alpha, true)
	c.draw_polyline(pts, Color(COLOR_STORM_CORE.r, COLOR_STORM_CORE.g, COLOR_STORM_CORE.b, alpha), BOLT_CORE_WIDTH, true)
	var ring_r: float = radius * (0.35 + 0.65 * progress)
	c.draw_set_transform(to_pt, 0.0, Vector2(1.0, proj))
	c.draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, SMALL_RING_SEGMENTS, Color(color.r, color.g, color.b, alpha * 0.85), BOLT_CORE_WIDTH * alpha + 1.0, true)
	c.draw_set_transform(Vector2.ZERO)


static func _draw_cleave_fx(c, foot: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color) -> void:
	var r: float = radius * (RING_EXPAND_BASE + RING_EXPAND_SPAN * sqrt(progress))
	c.draw_set_transform(foot, 0.0, Vector2(1.0, proj))
	c.draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, RING_FILL_ALPHA * 1.4 * alpha))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, RING_SEGMENTS, Color(color.r, color.g, color.b, alpha), SHOCK_GLOW_WIDTH * alpha, true)
	c.draw_arc(Vector2.ZERO, r * 0.72, 0.0, TAU, RING_SEGMENTS, Color(COLOR_STORM_CORE.r, COLOR_STORM_CORE.g, COLOR_STORM_CORE.b, alpha), BOLT_CORE_WIDTH, true)
	c.draw_set_transform(Vector2.ZERO)
	var sky_top: Vector2 = foot + Vector2(0.0, -CLEAVE_HEIGHT)
	var pts := PackedVector2Array()
	for i in range(CLEAVE_SEGMENTS + 1):
		var frac: float = float(i) / float(CLEAVE_SEGMENTS)
		var pt: Vector2 = sky_top.lerp(foot, frac)
		if i > 0 and i < CLEAVE_SEGMENTS:
			pt.x += sin(float(i) * 4.9 + progress * 11.0) * CLEAVE_JITTER * (1.0 - frac * 0.5)
		pts.append(pt)
	c.draw_polyline(pts, Color(color.r, color.g, color.b, alpha * 0.82), CLEAVE_GLOW_WIDTH * alpha, true)
	c.draw_polyline(pts, Color(COLOR_STORM_CORE.r, COLOR_STORM_CORE.g, COLOR_STORM_CORE.b, alpha), CLEAVE_CORE_WIDTH * alpha, true)


static func _draw_siphon_fx(c, from_pt: Vector2, to_pt: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color) -> void:
	var a: Vector2 = from_pt + Vector2(0.0, BODY_LIFT_Y)
	var b: Vector2 = to_pt + Vector2(0.0, BODY_LIFT_Y)
	var pts := PackedVector2Array()
	for i in range(SIPHON_SEGMENTS + 1):
		var frac: float = float(i) / float(SIPHON_SEGMENTS)
		var pt: Vector2 = a.lerp(b, frac)
		pt.y -= sin(PI * frac) * SIPHON_ARC_LIFT
		pts.append(pt)
	c.draw_polyline(pts, Color(color.r, color.g, color.b, alpha * 0.65), SIPHON_GLOW_WIDTH * alpha, true)
	c.draw_polyline(pts, Color(COLOR_STORM_CORE.r, COLOR_STORM_CORE.g, COLOR_STORM_CORE.b, alpha * 0.90), SIPHON_CORE_WIDTH, true)
	var r: float = radius * (0.45 + 0.55 * progress)
	c.draw_set_transform(to_pt, 0.0, Vector2(1.0, proj))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, SMALL_RING_SEGMENTS, Color(color.r, color.g, color.b, alpha * 0.92), SIPHON_CORE_WIDTH + 1.5, true)
	c.draw_set_transform(Vector2.ZERO)


static func _draw_dot_fx(c, foot: Vector2, proj: float, radius: float, progress: float, alpha: float, color: Color, accent: Color) -> void:
	var r: float = radius * (0.55 + 0.45 * progress)
	c.draw_set_transform(foot, 0.0, Vector2(1.0, proj))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, SMALL_RING_SEGMENTS, Color(color.r, color.g, color.b, alpha * 0.62), BOLT_CORE_WIDTH * alpha, true)
	c.draw_set_transform(Vector2.ZERO)
	for i in range(DOT_PUFF_COUNT):
		var spread_x: float = (float(i) - 1.0) * (radius * 0.34)
		var rise_y: float = BODY_LIFT_Y - progress * DOT_PUFF_RISE - float(i % 2) * 14.0
		var puff_pt: Vector2 = foot + Vector2(spread_x, rise_y)
		var puff_r: float = DOT_PUFF_RADIUS * (1.0 - progress * 0.45)
		c.draw_circle(puff_pt, puff_r, Color(color.r, color.g, color.b, alpha * 0.78))
		c.draw_circle(puff_pt, puff_r * 0.48, Color(accent.r, accent.g, accent.b, alpha * 0.85))


static func _boon_color(boons, boon_id: String, fallback: Color) -> Color:
	if boons.has_method("get_boon"):
		var entry: Dictionary = boons.get_boon(boon_id)
		var hex: String = str(entry.get("color", ""))
		if not hex.is_empty():
			return Color(hex)
	return fallback


static func _screen_pos(c, world_pos: Vector2) -> Vector2:
	if c.has_method("screen"):
		return c.screen(world_pos)
	return world_pos
