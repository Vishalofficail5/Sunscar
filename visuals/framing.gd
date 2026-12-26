extends RefCounted

const VIEWPORT := Vector2(1600.0, 900.0)
const MID := VIEWPORT * 0.5
const DEFAULT_REST := 1.065
const DEFAULT_NEAR := 1.145
const DEFAULT_IMPACT := 0.018
const DEFAULT_LEAD := 0.098
const DEFAULT_LEAD_Y := 0.68
const DEFAULT_FOLLOW := 0.085
const DEFAULT_DEADZONE := 28.0
const DEFAULT_TRAUMA_DECAY := 0.045
const DEFAULT_TRAUMA_HIT := 0.42
const DEFAULT_TRAUMA_HEAVY := 0.85
const DEFAULT_MAX_SHAKE := 18.0
const DEFAULT_SHAKE_FREQ := 2.7
const DEFAULT_SHAKE_SWAY := 0.35
const DEFAULT_ZOOM_DAMP := 0.084
const DEFAULT_KICK_DECAY := 0.86
const DEFAULT_IMPACT_THRESHOLD := 7.0
const DEFAULT_HIT_THRESHOLD := 2.0
const DEFAULT_FOCUS_WEIGHT := 0.36
const DEFAULT_FOCUS_OFFSET_Y := -38.0
const DEFAULT_NEAR_MIN := 220.0
const DEFAULT_NEAR_MAX := 840.0
const DEFAULT_FIT_WIDTH := 1398.0
const DEFAULT_FIT_HEIGHT := 609.0
const DEFAULT_OVERSCAN := Vector2(9.0, 5.0)
const DEFAULT_SAFE_MIN := Vector2(100.0, 178.0)
const DEFAULT_SAFE_MAX := Vector2(1500.0, 788.0)

var focus := MID
var magnification := 1.0
var kick := 0.0
var trauma := 0.0
var last_shake := 0.0
var shake_dir := Vector2.RIGHT
var frame := 0
var origin := Vector2.ZERO

static func _vec(cfg: Dictionary, key: String, fallback: Vector2) -> Vector2:
	var raw = cfg.get(key, null)
	if raw is Vector2:
		return raw
	if raw is Array and raw.size() >= 2:
		return Vector2(float(raw[0]), float(raw[1]))
	return fallback

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + maxf(0.0, amount), 0.0, 1.0)

func update(h, a: Vector2, b: Vector2, cfg: Dictionary) -> void:
	frame += 1
	var lead := float(cfg.get("lead", DEFAULT_LEAD))
	var lead_y := float(cfg.get("lead_y", DEFAULT_LEAD_Y))
	var look: Vector2 = h.velocity * Vector2(lead, lead * lead_y)
	var focus_weight := float(cfg.get("focus_weight", DEFAULT_FOCUS_WEIGHT))
	var focus_offset_y := float(cfg.get("focus_offset_y", DEFAULT_FOCUS_OFFSET_Y))
	var desired := a.lerp(b, focus_weight) + look + Vector2(0.0, focus_offset_y)

	# Central deadzone prevents micro-jitter; smooth damping engages cleanly at the rim.
	var delta_focus := desired - focus
	var deadzone := maxf(0.0, float(cfg.get("deadzone", DEFAULT_DEADZONE)))
	if delta_focus.length() > deadzone:
		var follow := float(cfg.get("follow", DEFAULT_FOLLOW))
		var target := desired - delta_focus.normalized() * deadzone
		focus = focus.lerp(target, follow)

	var near_min := float(cfg.get("near_min", DEFAULT_NEAR_MIN))
	var near_max := float(cfg.get("near_max", DEFAULT_NEAR_MAX))
	var near := 1.0 - smoothstep(near_min, near_max, a.distance_to(b))

	var impact_threshold := float(cfg.get("impact_threshold", DEFAULT_IMPACT_THRESHOLD))
	var hit_threshold := float(cfg.get("hit_threshold", DEFAULT_HIT_THRESHOLD))
	var trauma_hit := float(cfg.get("trauma_hit", DEFAULT_TRAUMA_HIT))
	var trauma_heavy := float(cfg.get("trauma_heavy", DEFAULT_TRAUMA_HEAVY))
	var trauma_decay := maxf(0.0, float(cfg.get("trauma_decay", DEFAULT_TRAUMA_DECAY)))
	var max_shake := maxf(0.0, float(cfg.get("max_shake", DEFAULT_MAX_SHAKE)))
	var shake_freq := float(cfg.get("shake_freq", DEFAULT_SHAKE_FREQ))
	var shake_sway := float(cfg.get("shake_sway", DEFAULT_SHAKE_SWAY))
	var impact := float(cfg.get("impact", DEFAULT_IMPACT))
	var kick_decay := float(cfg.get("kick_decay", cfg.get("shake", DEFAULT_KICK_DECAY)))

	var shake_len: float = h.shake.length()
	if shake_len > 0.0:
		shake_dir = h.shake / shake_len
	if shake_len > impact_threshold:
		if shake_len >= last_shake:
			trauma = clampf(maxf(trauma, trauma_heavy), 0.0, 1.0)
		kick = impact
	elif shake_len > hit_threshold and shake_len > last_shake:
		trauma = clampf(maxf(trauma, trauma_hit), 0.0, 1.0)
	last_shake = shake_len

	trauma = maxf(0.0, trauma - trauma_decay)
	kick *= kick_decay

	var rest_zoom := float(cfg.get("rest", DEFAULT_REST))
	var near_zoom := float(cfg.get("near", DEFAULT_NEAR))
	var zoom_damp := float(cfg.get("zoom_damp", DEFAULT_ZOOM_DAMP))
	magnification = lerpf(magnification, lerpf(rest_zoom, near_zoom, near), zoom_damp)

	# A very wide split takes priority over the impact zoom.
	var spread := (a - b).abs().max(Vector2.ONE)
	var fit_width := float(cfg.get("fit_width", DEFAULT_FIT_WIDTH))
	var fit_height := float(cfg.get("fit_height", DEFAULT_FIT_HEIGHT))
	var ceiling := minf(fit_width / spread.x, fit_height / spread.y)
	magnification = minf(magnification, ceiling)
	kick = minf(kick, maxf(0.0, ceiling - magnification))

	var z := zoom()
	var power := trauma * trauma
	var phase := float(frame) * shake_freq
	var shake := (shake_dir * cos(phase) + shake_dir.orthogonal() * sin(phase) * shake_sway) * (power * max_shake)
	var wanted := MID - focus * z + shake

	# Intersect the overscanned painting and both actors' safe framing regions.
	var overscan := _vec(cfg, "overscan", DEFAULT_OVERSCAN)
	var safe_min := _vec(cfg, "safe_min", DEFAULT_SAFE_MIN)
	var safe_max := _vec(cfg, "safe_max", DEFAULT_SAFE_MAX)
	var low := VIEWPORT - (VIEWPORT + overscan) * z
	var high := overscan * z
	low = low.max(safe_min - a.min(b) * z)
	high = high.min(safe_max - a.max(b) * z)
	origin = wanted.clamp(low, high)

func zoom() -> float:
	return magnification + kick
