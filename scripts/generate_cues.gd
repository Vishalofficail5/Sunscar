extends SceneTree
## Procedural indie-action sound synthesis: visceral combat impacts, warning cues,
## organic desert/water ambiences, and seamless tribal boss loops (22050 Hz 16-bit mono).

const RATE := 22050
const DT := 1.0 / 22050.0
const MAX_PEAK := 0.88
const HALF_PI := PI * 0.5

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/audio"))
	var only := OS.get_cmdline_user_args()
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	for entry in entries:
		if entry.category != "sound" or (only and "--" + entry.id not in only):
			continue
		var count := int(entry.size[1])
		var rng := RandomNumberGenerator.new()
		rng.seed = 513 + int(entry.id.hash() & 0x7fff)
		var buf := _render_cue(str(entry.id), count, rng)
		if buf.size() != count:
			push_error("Length mismatch for " + str(entry.id))
			quit(1)
			return
		var sound := AudioStreamWAV.new()
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		sound.mix_rate = RATE
		sound.data = _encode_s16(buf)
		if sound.save_to_wav(entry.path) != OK:
			push_error("Could not save " + entry.path)
			quit(1)
			return
	print("CUES_OK")
	quit()

# --- DSP Helpers ---

func _tanh(x: float) -> float:
	var c := clampf(x, -4.0, 4.0)
	var e := exp(2.0 * c)
	return (e - 1.0) / (e + 1.0)

func _sat(x: float, drive: float) -> float:
	if drive <= 0.001:
		return x
	return _tanh(x * drive) / _tanh(drive)

func _drop_phase(x: float, f_start: float, f_end: float, k: float) -> float:
	return TAU * (f_end * x + ((f_start - f_end) / k) * (1.0 - exp(-k * x)))

func _svf_f(fc: float) -> float:
	return clampf(2.0 * sin(PI * clampf(fc, 35.0, 4800.0) * DT), 0.008, 1.25)

func _remove_dc(buf: PackedFloat32Array) -> void:
	var n := buf.size()
	if n == 0:
		return
	var sum := 0.0
	for i in n:
		sum += buf[i]
	var mean := sum / float(n)
	for i in n:
		buf[i] -= mean

func _fade_edges(buf: PackedFloat32Array, in_ms: float, out_ms: float) -> void:
	var n := buf.size()
	var fi := mini(int(in_ms * 0.001 * RATE), n / 2)
	var fo := mini(int(out_ms * 0.001 * RATE), n / 2)
	for i in fi:
		var w := 0.5 - 0.5 * cos(PI * float(i) / float(maxi(fi, 1)))
		buf[i] *= w
	for i in fo:
		var w := 0.5 - 0.5 * cos(PI * float(i) / float(maxi(fo, 1)))
		buf[n - 1 - i] *= w

func _add_reflections(buf: PackedFloat32Array, delays_ms: Array, gains: Array, damp: float, wrap: bool = false) -> void:
	var n := buf.size()
	var src := buf.duplicate()
	var lp := 0.0
	for tap in delays_ms.size():
		var d := int(float(delays_ms[tap]) * 0.001 * RATE)
		var g := float(gains[tap])
		lp = 0.0
		if wrap:
			for i in n:
				var s := src[i]
				lp = lerpf(lp, s, damp)
				buf[(i + d) % n] += lp * g
		else:
			var limit := n - d
			for i in maxi(limit, 0):
				var s := src[i]
				lp = lerpf(lp, s, damp)
				buf[i + d] += lp * g

func _finish_loop(ext: PackedFloat32Array, count: int, fade_len: int, equal_power: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	for i in count:
		out[i] = ext[i]
	var fl := mini(fade_len, count / 4)
	for i in fl:
		var w := float(i) / float(fl)
		if equal_power:
			out[i] = ext[count + i] * cos(w * HALF_PI) + ext[i] * sin(w * HALF_PI)
		else:
			var s := 0.5 - 0.5 * cos(PI * w)
			out[i] = lerpf(ext[count + i], ext[i], s)
	return out

func _normalize(buf: PackedFloat32Array, target_peak: float, max_gain: float = 4.5) -> void:
	var peak := 0.0
	for s in buf:
		var a := absf(s)
		if a > peak:
			peak = a
	if peak < 1e-6:
		return
	var safe_target := minf(target_peak, MAX_PEAK)
	var gain := minf(safe_target / peak, max_gain)
	if peak * gain > MAX_PEAK:
		gain = MAX_PEAK / peak
	for i in buf.size():
		buf[i] *= gain

func _encode_s16(buf: PackedFloat32Array) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		var v := clampf(buf[i], -MAX_PEAK, MAX_PEAK)
		data.encode_s16(i * 2, int(round(v * 32767.0)))
	return data

# --- Percussion & Voice Primitives ---

func _kick_hit(x: float, f_start: float, f_end: float, drop_k: float, decay_k: float, click_amt: float, noise: float) -> float:
	if x < 0.0 or x > 0.35:
		return 0.0
	var env := exp(-decay_k * x) * smoothstep(0.0, 0.0018, x)
	var body := sin(_drop_phase(x, f_start, f_end, drop_k))
	var punch := 0.32 * sin(_drop_phase(x, f_start * 1.9, f_end * 1.8, drop_k * 1.35)) * exp(-decay_k * 1.8 * x)
	var click := noise * exp(-130.0 * x) * click_amt
	return (body + punch) * env + click

func _rim_hit(x: float, f1: float, f2: float, noise: float) -> float:
	if x < 0.0 or x > 0.09:
		return 0.0
	var env := exp(-62.0 * x) * smoothstep(0.0, 0.001, x)
	var tone := 0.55 * sin(TAU * f1 * x) + 0.35 * sin(TAU * f2 * x) * exp(-25.0 * x)
	return (tone + noise * 0.42 * exp(-110.0 * x)) * env

func _pluck_string(x: float, freq: float, bright: float, decay: float, noise: float) -> float:
	if x < 0.0 or x > 0.9:
		return 0.0
	var atk := smoothstep(0.0, 0.005, x)
	var s1 := sin(TAU * freq * x) * exp(-decay * x)
	var s2 := 0.42 * bright * sin(TAU * freq * 2.0 * x + 0.15) * exp(-decay * 1.45 * x)
	var s3 := 0.20 * bright * sin(TAU * freq * 3.005 * x) * exp(-decay * 2.1 * x)
	var s4 := 0.09 * bright * sin(TAU * freq * 4.01 * x) * exp(-decay * 2.9 * x)
	var pick := noise * 0.12 * bright * exp(-140.0 * x)
	return (s1 + s2 + s3 + s4 + pick) * atk

func _brass_tone(phase: float, brightness: float) -> float:
	var b := clampf(brightness, 0.15, 1.0)
	return (
		0.55 * sin(phase)
		+ 0.30 * b * sin(phase * 2.0 + 0.12)
		+ 0.18 * b * b * sin(phase * 3.0 - 0.08)
		+ 0.10 * b * b * sin(phase * 4.0 + 0.2)
		+ 0.05 * b * b * b * sin(phase * 5.0)
	)

# --- Master Cue Router ---

func _render_cue(id: String, count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	match id:
		"impact": return _sfx_impact(count, rng)
		"crush": return _sfx_crush(count, rng)
		"shatter": return _sfx_shatter(count, rng)
		"riposte": return _sfx_riposte(count, rng)
		"deflect": return _sfx_deflect(count, rng)
		"thrust": return _sfx_thrust(count, rng)
		"slice": return _sfx_slice(count, rng)
		"lob": return _sfx_lob(count, rng)
		"evade": return _sfx_evade(count, rng)
		"step": return _sfx_step(count, rng)
		"select": return _sfx_select(count, rng)
		"alarm": return _sfx_alarm(count, rng)
		"rise": return _sfx_rise(count, rng)
		"clack": return _sfx_clack(count, rng)
		"hiss": return _sfx_hiss(count, rng)
		"roar": return _sfx_roar(count, rng)
		"grove": return _loop_grove(count, rng)
		"drums": return _loop_drums(count, rng)
		"brook": return _loop_brook(count, rng)
		_: return _loop_boss(id, count, rng)

# --- Combat Hit & Action SFX ---

func _sfx_impact(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_cr := 0.0; var bp_cr := 0.0
	var lp_md := 0.0; var bp_md := 0.0
	var prev_n := 0.0
	var f_cr := _svf_f(2150.0)
	var f_md := _svf_f(480.0)
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		# Crisp mid-high crack transient
		lp_cr += f_cr * bp_cr
		var hp_cr := n - lp_cr - 0.65 * bp_cr
		bp_cr += f_cr * hp_cr
		# Meaty low-mid body slap
		lp_md += f_md * bp_md
		var hp_md := n - lp_md - 0.72 * bp_md
		bp_md += f_md * hp_md
		# Sub-bass punch 142 -> 38 Hz (phase-integrated)
		var sub := sin(_drop_phase(t, 142.0, 38.0, 34.0)) * exp(-16.0 * t) * smoothstep(0.0, 0.0018, t)
		# Mid-low armor/flesh weight so hits translate on small speakers
		var body := sin(_drop_phase(t, 265.0, 92.0, 40.0)) * exp(-25.0 * t) * smoothstep(0.0, 0.0015, t)
		var snap := (n - prev_n) * 0.24 * exp(-115.0 * t)
		prev_n = n
		var crack := bp_cr * 0.72 * exp(-62.0 * t)
		var meat := bp_md * 0.56 * exp(-29.0 * t)
		buf[i] = _sat(sub * 0.92 + body * 0.44 + crack + meat + snap, 2.35)
	_fade_edges(buf, 0.8, 4.5)
	_normalize(buf, 0.87)
	return buf

func _sfx_crush(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_cr := 0.0; var bp_cr := 0.0
	var lp_db := 0.0; var bp_db := 0.0
	var lp_rm := 0.0; var bp_rm := 0.0
	var f_cr := _svf_f(1650.0)
	var f_rm := _svf_f(210.0)
	var debris_times := [0.035, 0.072, 0.125, 0.19, 0.265, 0.34]
	var debris_freqs := [1450.0, 2300.0, 1180.0, 2650.0, 1750.0, 1320.0]
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		lp_cr += f_cr * bp_cr
		bp_cr += f_cr * (n - lp_cr - 0.65 * bp_cr)
		lp_rm += f_rm * bp_rm
		bp_rm += f_rm * (n - lp_rm - 0.55 * bp_rm)
		# Heavy earth-shaking sub drop 148 -> 34 Hz
		var sub := sin(_drop_phase(t, 148.0, 34.0, 18.0)) * exp(-6.8 * t) * smoothstep(0.0, 0.0025, t)
		var growl := sin(_drop_phase(t, 218.0, 52.0, 20.0)) * 0.45 * exp(-8.5 * t)
		var fifth := sin(_drop_phase(t, 108.0, 49.0, 14.0) + 0.5) * 0.24 * exp(-6.0 * t)
		# Main crunch impact
		var crunch := bp_cr * 0.85 * exp(-42.0 * t) + bp_rm * 0.78 * exp(-9.5 * t)
		# Staggered gravel / rock debris bursts
		var deb_env := 0.0
		var deb_fc := 1500.0
		for d in debris_times.size():
			var dx := t - float(debris_times[d])
			if dx >= 0.0 and dx < 0.08:
				var e := exp(-52.0 * dx) * (0.72 - 0.08 * float(d))
				if e > deb_env:
					deb_env = e
					deb_fc = float(debris_freqs[d])
		var f_db := _svf_f(deb_fc)
		lp_db += f_db * bp_db
		bp_db += f_db * (n - lp_db - 0.62 * bp_db)
		buf[i] = _sat(sub * 0.95 + growl + fifth + crunch + bp_db * deb_env * 0.65, 2.55)
	_add_reflections(buf, [23.0, 41.0, 67.0], [0.22, -0.14, 0.09], 0.38)
	_fade_edges(buf, 1.0, 18.0)
	_normalize(buf, 0.88)
	return buf

func _sfx_shatter(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_cr := 0.0; var bp_cr := 0.0
	var lp_hi := 0.0; var bp_hi := 0.0
	var f_cr := _svf_f(2400.0)
	var shard_t := [0.0, 0.018, 0.044, 0.075, 0.118, 0.168, 0.235]
	var shard_f := [1860.0, 2640.0, 1520.0, 3290.0, 2180.0, 3920.0, 2940.0]
	var shard_g := [0.28, 0.24, 0.22, 0.20, 0.17, 0.14, 0.11]
	var prev_n := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		lp_cr += f_cr * bp_cr
		bp_cr += f_cr * (n - lp_cr - 0.60 * bp_cr)
		var f_hi := _svf_f(lerpf(3900.0, 1450.0, u))
		lp_hi += f_hi * bp_hi
		bp_hi += f_hi * (n - lp_hi - 0.55 * bp_hi)
		# Heavy initial armor/shell fracture punch
		var sub := sin(_drop_phase(t, 140.0, 38.0, 28.0)) * exp(-18.0 * t) * smoothstep(0.0, 0.002, t)
		var crack := bp_cr * 0.72 * exp(-38.0 * t) + (n - prev_n) * 0.28 * exp(-65.0 * t)
		prev_n = n
		# Cascading crystalline/bone shards
		var shards := 0.0
		for k in shard_t.size():
			var x := t - float(shard_t[k])
			if x >= 0.0 and x < 0.30:
				var sf := float(shard_f[k])
				var se := exp(-(14.0 + 3.0 * float(k)) * x) * smoothstep(0.0, 0.002, x)
				shards += float(shard_g[k]) * (sin(TAU * sf * x) + 0.45 * sin(TAU * sf * 2.71 * x) * exp(-18.0 * x)) * se
		# Scattering grit noise
		var grit := bp_hi * 0.42 * exp(-4.8 * u) * (0.65 + 0.35 * sin(t * 95.0))
		buf[i] = _sat(sub * 0.78 + crack + shards + grit, 1.95)
	_add_reflections(buf, [19.0, 34.0, 56.0], [0.22, -0.15, 0.10], 0.55)
	_fade_edges(buf, 0.8, 22.0)
	_normalize(buf, 0.86)
	return buf

func _sfx_riposte(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_cr := 0.0; var bp_cr := 0.0
	var f_cr := _svf_f(2600.0)
	var rip_phase := 0.0
	var prev_n := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		lp_cr += f_cr * bp_cr
		bp_cr += f_cr * (n - lp_cr - 0.52 * bp_cr)
		# Punchy counter-hit sub drop
		var sub := sin(_drop_phase(t, 148.0, 42.0, 30.0)) * exp(-15.5 * t) * smoothstep(0.0, 0.0018, t)
		# Rising steel triumph rip
		var rf := 190.0 + 690.0 * pow(u, 0.78)
		rip_phase += TAU * rf * DT
		var rip := (sin(rip_phase) * 0.48 + sin(rip_phase * 2.0) * 0.24 + sin(rip_phase * 3.01) * 0.12) * exp(-7.2 * t) * smoothstep(0.0, 0.008, t)
		# Forged parry spark bloom
		var xs := maxf(t - 0.012, 0.0)
		var spark_env := exp(-10.5 * xs) * smoothstep(0.010, 0.018, t)
		var ping := (0.34 * sin(TAU * 1480.0 * xs) + 0.24 * sin(TAU * 2218.0 * xs) + 0.14 * sin(TAU * 3195.0 * xs) * exp(-12.0 * xs)) * spark_env
		var crack := bp_cr * 0.65 * exp(-46.0 * t) + (n - prev_n) * 0.22 * exp(-90.0 * t)
		prev_n = n
		buf[i] = _sat(sub * 0.85 + rip + ping + crack, 2.2)
	_add_reflections(buf, [17.0, 29.0, 48.0], [0.24, -0.16, 0.10], 0.52)
	_fade_edges(buf, 0.8, 16.0)
	_normalize(buf, 0.86)
	return buf

func _sfx_deflect(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_sp := 0.0; var bp_sp := 0.0
	var f_sp := _svf_f(3950.0)
	var prev_n := 0.0
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		lp_sp += f_sp * bp_sp
		bp_sp += f_sp * (n - lp_sp - 0.45 * bp_sp)
		# Heavy clang thump so parry has weight
		var sub := sin(_drop_phase(t, 138.0, 52.0, 38.0)) * exp(-28.0 * t) * smoothstep(0.0, 0.0015, t)
		# Rich inharmonic forged steel partials with staggered decays
		var steel := (
			0.36 * sin(TAU * 988.0 * t) * exp(-6.8 * t)
			+ 0.22 * sin(TAU * 995.5 * t) * exp(-7.2 * t)
			+ 0.30 * sin(TAU * 1480.0 * t) * exp(-9.2 * t)
			+ 0.21 * sin(TAU * 2195.0 * t) * exp(-13.5 * t)
			+ 0.15 * sin(TAU * 2875.0 * t) * exp(-19.0 * t)
			+ 0.10 * sin(TAU * 3740.0 * t) * exp(-27.0 * t)
		) * smoothstep(0.0, 0.0012, t)
		var spark := bp_sp * 0.58 * exp(-72.0 * t) + (n - prev_n) * 0.28 * exp(-110.0 * t)
		prev_n = n
		buf[i] = _sat(sub * 0.56 + steel + spark, 1.85)
	_add_reflections(buf, [18.0, 31.0, 53.0], [0.25, -0.17, 0.11], 0.58)
	_fade_edges(buf, 0.6, 22.0)
	_normalize(buf, 0.85)
	return buf

func _sfx_thrust(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0; var bp := 0.0
	var tip_phase := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		var fc := 1050.0 + 2450.0 * sin(PI * u) * (1.0 - 0.35 * u)
		var f := _svf_f(fc)
		lp += f * bp
		bp += f * (n - lp - 0.52 * bp)
		var whoosh_env := sin(PI * pow(u, 0.72)) * exp(-1.2 * u)
		# Crisp spear tip snap + shaft punch
		var xt := maxf(t - 0.010, 0.0)
		var sub := sin(_drop_phase(xt, 152.0, 44.0, 36.0)) * exp(-24.0 * xt) * smoothstep(0.008, 0.014, t)
		var tf := 1180.0 - 740.0 * u
		tip_phase += TAU * tf * DT
		var tip := (sin(tip_phase) * 0.28 + sin(tip_phase * 2.02) * 0.12) * exp(-16.0 * t) * whoosh_env
		buf[i] = _sat(bp * 0.88 * whoosh_env + sub * 0.72 + tip, 2.05)
	_fade_edges(buf, 1.0, 8.0)
	_normalize(buf, 0.80)
	return buf

func _sfx_slice(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0; var bp := 0.0
	var glint_phase := 0.0
	var prev_n := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		var f := _svf_f(lerpf(3900.0, 920.0, pow(u, 0.65)))
		lp += f * bp
		bp += f * (n - lp - 0.48 * bp)
		var env := sin(PI * pow(u, 0.58)) * exp(-0.9 * u)
		var gf := 1680.0 - 1120.0 * pow(u, 0.7)
		glint_phase += TAU * gf * DT
		var glint := (sin(glint_phase) * 0.34 + sin(glint_phase * 2.12) * 0.16 * exp(-12.0 * t)) * env
		var punch := sin(_drop_phase(t, 136.0, 54.0, 48.0)) * 0.48 * exp(-42.0 * t) * smoothstep(0.0, 0.0015, t)
		var air := (n - prev_n) * 0.24 * env
		prev_n = n
		buf[i] = _sat(bp * 0.85 * env + glint + punch + air, 1.9)
	_fade_edges(buf, 0.6, 6.0)
	_normalize(buf, 0.78)
	return buf

func _sfx_lob(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0; var bp := 0.0
	var ph := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		var f := _svf_f(680.0 + 1850.0 * sin(PI * u))
		lp += f * bp
		bp += f * (n - lp - 0.55 * bp)
		var env := sin(PI * pow(u, 0.75)) * exp(-0.8 * u)
		var freq := 135.0 + 290.0 * sin(PI * u * 0.85)
		ph += TAU * freq * DT
		var whip := sin(ph) * 0.44 * env
		var snap := bp * 0.65 * env + sin(_drop_phase(t, 125.0, 46.0, 32.0)) * 0.38 * exp(-28.0 * t)
		buf[i] = _sat(whip + snap, 1.65)
	_fade_edges(buf, 1.2, 10.0)
	_normalize(buf, 0.72)
	return buf

func _sfx_evade(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp1 := 0.0; var bp1 := 0.0
	var lp2 := 0.0; var bp2 := 0.0
	var ph := 0.0
	for i in count:
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		var f1 := _svf_f(lerpf(1250.0, 380.0, u))
		lp1 += f1 * bp1
		bp1 += f1 * (n - lp1 - 0.58 * bp1)
		var f2 := _svf_f(lerpf(2900.0, 1050.0, u))
		lp2 += f2 * bp2
		bp2 += f2 * (n - lp2 - 0.65 * bp2)
		var env := sin(PI * pow(u, 0.7))
		ph += TAU * lerpf(280.0, 95.0, u) * DT
		buf[i] = _sat((bp1 * 0.72 + bp2 * 0.42 + sin(ph) * 0.24) * env, 1.4)
	_fade_edges(buf, 2.0, 10.0)
	_normalize(buf, 0.66)
	return buf

func _sfx_step(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0; var bp := 0.0
	var f := _svf_f(1450.0)
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		lp += f * bp
		bp += f * (n - lp - 0.75 * bp)
		var thud := sin(_drop_phase(t, 118.0, 48.0, 48.0)) * 0.62 * exp(-38.0 * t)
		var scuff := bp * 0.55 * exp(-32.0 * t) * smoothstep(0.0, 0.008, t)
		buf[i] = _sat(thud + scuff, 1.45)
	_fade_edges(buf, 1.0, 8.0)
	_normalize(buf, 0.56)
	return buf

func _sfx_select(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		var body := (
			0.55 * sin(TAU * 660.0 * t) * exp(-24.0 * t)
			+ 0.32 * sin(TAU * 990.0 * t) * exp(-31.0 * t)
			+ 0.16 * sin(TAU * 1320.0 * t) * exp(-42.0 * t)
		) * smoothstep(0.0, 0.002, t)
		var tick := n * 0.14 * exp(-120.0 * t)
		buf[i] = _sat(body + tick, 1.3)
	_fade_edges(buf, 0.5, 8.0)
	_normalize(buf, 0.62)
	return buf

# --- Danger & Warning Cues ---

func _sfx_alarm(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp1 := 0.0; var bp1 := 0.0
	var lp_n := 0.0; var bp_n := 0.0
	var f_n := _svf_f(950.0)
	var ph1 := 0.0
	var ph2 := 0.0
	var ph3 := 0.0
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		var second := t >= 0.295
		var px := (t - 0.295) if second else t
		var plen := 0.285 if second else 0.275
		var env := 0.0
		if px >= 0.0 and px <= plen:
			var pu := px / plen
			env = smoothstep(0.0, 0.08, pu) * (1.0 - smoothstep(0.72, 1.0, pu)) * (1.08 if second else 0.96)
		# Urgent war-horn fundamental + dissonant tritone/minor-2nd tension
		var base_f := (146.8 if second else 138.6) * (1.0 + 0.025 * sin(t * 28.0))
		ph1 += TAU * base_f * DT
		ph2 += TAU * (base_f * 1.498) * DT # gritty fifth
		ph3 += TAU * (base_f * 1.062) * DT # sharp minor-2nd tension pulse
		var bright := 0.42 + 0.52 * env
		var horn := _brass_tone(ph1, bright) * 0.62 + _brass_tone(ph2, bright * 0.85) * 0.36 + sin(ph3) * 0.24
		# Sweeping brass filter + breath rasp
		var fc := 420.0 + 980.0 * env
		var f1 := _svf_f(fc)
		lp1 += f1 * bp1
		bp1 += f1 * (horn - lp1 - 0.68 * bp1)
		lp_n += f_n * bp_n
		bp_n += f_n * (n - lp_n - 0.58 * bp_n)
		var raw := (lp1 * 0.82 + bp1 * 0.38 + bp_n * 0.16) * env
		buf[i] = _sat(raw, 2.55)
	_add_reflections(buf, [24.0, 43.0], [0.20, -0.11], 0.42)
	_fade_edges(buf, 1.5, 16.0)
	_normalize(buf, 0.86)
	return buf

func _sfx_rise(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0; var bp := 0.0
	var lp_n := 0.0; var bp_n := 0.0
	var ph1 := 0.0
	var ph2 := 0.0
	for i in count:
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		var freq := 112.0 + 204.0 * pow(u, 1.15)
		ph1 += TAU * freq * DT
		ph2 += TAU * (freq * 1.014) * DT # warm detuned brass spread
		var bright := 0.25 + 0.72 * pow(u, 0.9)
		var brass := 0.60 * _brass_tone(ph1, bright) + 0.48 * _brass_tone(ph2, bright)
		var f := _svf_f(340.0 + 2350.0 * pow(u, 1.3))
		lp += f * bp
		bp += f * (brass - lp - 0.55 * bp)
		var fn := _svf_f(680.0 + 2400.0 * u)
		lp_n += fn * bp_n
		bp_n += fn * (n - lp_n - 0.55 * bp_n)
		var env := smoothstep(0.0, 0.18, u) * (0.28 + 0.72 * pow(u, 1.25))
		buf[i] = _sat((lp * 0.78 + bp * 0.34 + bp_n * 0.18) * env, 2.15)
	_fade_edges(buf, 2.0, 12.0)
	_normalize(buf, 0.83)
	return buf

func _sfx_clack(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp1 := 0.0; var bp1 := 0.0
	var lp2 := 0.0; var bp2 := 0.0
	for i in count:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		var second := t >= 0.082
		var x := (t - 0.082) if second else t
		var pitch_mul := 1.12 if second else 1.0
		var gain := 0.86 if second else 1.0
		var env := exp(-58.0 * x) * smoothstep(0.0, 0.001, x) * gain
		# Hollow bone/wood dual bandpass resonance
		var f1 := _svf_f(1120.0 * pitch_mul)
		lp1 += f1 * bp1
		bp1 += f1 * (n - lp1 - 0.42 * bp1)
		var f2 := _svf_f(2380.0 * pitch_mul)
		lp2 += f2 * bp2
		bp2 += f2 * (n - lp2 - 0.46 * bp2)
		var tone := (
			0.46 * sin(TAU * 1080.0 * pitch_mul * x)
			+ 0.34 * sin(TAU * 1840.0 * pitch_mul * x) * exp(-24.0 * x)
			+ 0.22 * sin(TAU * 2680.0 * pitch_mul * x) * exp(-42.0 * x)
			+ 0.30 * sin(_drop_phase(x, 340.0 * pitch_mul, 165.0, 75.0)) * exp(-35.0 * x)
		) * env
		var snap := (bp1 * 0.65 + bp2 * 0.55) * exp(-78.0 * x) * gain
		buf[i] = _sat(tone + snap, 1.75)
	_fade_edges(buf, 0.4, 8.0)
	_normalize(buf, 0.80)
	return buf

func _sfx_hiss(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp1 := 0.0; var bp1 := 0.0
	var lp_s := 0.0
	var wh_ph := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		# High-Q sweeping pressurized air resonance
		var f1 := _svf_f(780.0 + 2950.0 * pow(u, 0.92))
		lp1 += f1 * bp1
		bp1 += f1 * (n - lp1 - 0.38 * bp1)
		# Crisp high airy edge via 1-pole highpass
		lp_s = lerpf(lp_s, n, 0.35)
		var airy := (n - lp_s) * 0.42
		# Pressurized whistle core with faint air flutter
		var wf := (690.0 + 1120.0 * u) * (1.0 + 0.015 * sin(t * 78.0))
		wh_ph += TAU * wf * DT
		var whistle := sin(wh_ph) * 0.24 * (0.4 + 0.6 * u)
		var env := sin(PI * pow(u, 0.78)) * (0.35 + 0.85 * u)
		buf[i] = _sat((bp1 * 0.92 + airy + whistle) * env, 1.6)
	_fade_edges(buf, 2.0, 14.0)
	_normalize(buf, 0.76)
	return buf

func _sfx_roar(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp_f1 := 0.0; var bp_f1 := 0.0
	var lp_f2 := 0.0; var bp_f2 := 0.0
	var lp_ch := 0.0; var bp_ch := 0.0
	var ph1 := 0.0
	var ph2 := 0.0
	var sub_ph := 0.0
	for i in count:
		var t := float(i) * DT
		var u := float(i) / float(count)
		var n := rng.randf_range(-1.0, 1.0)
		var env := smoothstep(0.0, 0.09, u) * (1.0 - smoothstep(0.62, 1.0, u))
		var jaw := sin(PI * pow(u, 0.72))
		# Beast pitch contour: lunge up then drop into deep chest bellow
		var f_core := 88.0 + 26.0 * sin(PI * minf(u * 1.35, 1.0)) - 36.0 * u
		var rasp := 0.72 + 0.28 * sin(TAU * (29.0 + 13.0 * jaw) * t + 0.8 * sin(t * 11.0))
		ph1 += TAU * f_core * DT
		ph2 += TAU * (f_core * 1.032) * DT
		sub_ph += TAU * (f_core * 0.5) * DT
		var vocal := (_brass_tone(ph1, 0.72 * jaw + 0.22) * 0.55 + _brass_tone(ph2, 0.65 * jaw + 0.2) * 0.42 + sin(sub_ph) * 0.48) * rasp
		# Dual-formant throat/jaw noise sweep
		var ff1 := _svf_f(250.0 + 390.0 * jaw)
		lp_f1 += ff1 * bp_f1
		bp_f1 += ff1 * ((n * 0.7 + vocal * 0.55) - lp_f1 - 0.46 * bp_f1)
		var ff2 := _svf_f(720.0 + 880.0 * jaw)
		lp_f2 += ff2 * bp_f2
		bp_f2 += ff2 * (n - lp_f2 - 0.52 * bp_f2)
		# Deep chest resonance
		var fch := _svf_f(110.0 + 70.0 * jaw)
		lp_ch += fch * bp_ch
		bp_ch += fch * (vocal - lp_ch - 0.55 * bp_ch)
		var raw := (bp_ch * 0.85 + bp_f1 * 0.82 + bp_f2 * 0.34 * jaw + sin(sub_ph) * 0.32) * env
		buf[i] = _sat(raw, 2.45)
	_add_reflections(buf, [27.0, 49.0, 81.0, 127.0], [0.24, -0.17, 0.12, -0.07], 0.34)
	_fade_edges(buf, 8.0, 55.0)
	_normalize(buf, 0.87)
	return buf

# --- Ambient & Percussion Loops (8.0s seamless) ---

func _loop_grove(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var fade := 4410 # 0.20s smooth crossfade
	var total := count + fade
	var ext := PackedFloat32Array()
	ext.resize(total)
	var notes := [196.0, 294.0, 330.0, 247.0, 220.0, 196.0, 165.0, 147.0, 196.0, 247.0, 294.0, 392.0, 330.0, 294.0, 220.0, 165.0]
	var lp_w1 := 0.0; var bp_w1 := 0.0
	var lp_w2 := 0.0; var bp_w2 := 0.0
	var lp_sh := 0.0
	for i in total:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		var beat := int(t * 2.0) % 16
		var x := fmod(t, 0.5)
		var tone: float = notes[beat]
		# Warm plucked desert oud/lyre melody
		var string := _pluck_string(x, tone, 0.72, 6.2, n) * 0.34
		# Warm breathing harmonic fifth pad (frequencies divide cleanly into 8.0s)
		var swell := 0.55 + 0.45 * sin(TAU * t * 0.25 - HALF_PI)
		var pad := (
			0.17 * sin(TAU * 98.0 * t + 0.22 * sin(TAU * t * 0.25))
			+ 0.12 * sin(TAU * 147.0 * t + 0.18 * sin(TAU * t * 0.5))
			+ 0.055 * sin(TAU * 196.0 * t + 0.12 * sin(TAU * t * 0.25))
		) * (0.68 + 0.32 * swell)
		# Airy desert wind swells (layered slow sweeping bandpass noise)
		var wf1 := _svf_f(280.0 + 360.0 * (0.5 + 0.5 * sin(TAU * t * 0.125)))
		lp_w1 += wf1 * bp_w1
		bp_w1 += wf1 * (n - lp_w1 - 0.62 * bp_w1)
		var wf2 := _svf_f(620.0 + 460.0 * (0.5 + 0.5 * sin(TAU * t * 0.25 + 1.4)))
		lp_w2 += wf2 * bp_w2
		bp_w2 += wf2 * (n - lp_w2 - 0.68 * bp_w2)
		var wind := (bp_w1 * 0.24 + bp_w2 * 0.11) * (0.55 + 0.45 * swell)
		# Soft sand shaker whisper on offbeats
		lp_sh = lerpf(lp_sh, n, 0.32)
		var sstep := int(t * 4.0) % 8
		var sx := fmod(t, 0.25)
		var sh_g := 0.032 if (sstep % 2 == 1) else 0.014
		var shaker := (n - lp_sh) * sh_g * exp(-42.0 * sx)
		ext[i] = _sat(pad + string + wind + shaker, 1.25)
	_add_reflections(ext, [47.0, 93.0, 151.0], [0.18, 0.11, 0.07], 0.36, true)
	var out := _finish_loop(ext, count, fade, false)
	_remove_dc(out)
	_normalize(out, 0.54, 3.0)
	return out

func _loop_drums(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var fade := 660 # 30ms transient-safe circular crossfade
	var total := count + fade
	var ext := PackedFloat32Array()
	ext.resize(total)
	var notes := [196.0, 294.0, 330.0, 247.0, 220.0, 196.0, 165.0, 147.0, 196.0, 247.0, 294.0, 392.0, 330.0, 294.0, 220.0, 165.0]
	var kick_pat := [1.0, 0.0, 0.32, 0.82, 0.65, 0.0, 0.90, 0.28, 1.0, 0.25, 0.0, 0.78, 0.62, 0.30, 0.88, 0.42]
	var rim_pat := [0.0, 0.28, 0.58, 0.0, 0.0, 0.48, 0.0, 0.62, 0.0, 0.34, 0.68, 0.0, 0.0, 0.52, 0.0, 0.74]
	var sh_pat := [0.55, 0.24, 0.42, 0.28, 0.50, 0.22, 0.62, 0.34]
	var lp_sh := 0.0
	for i in total:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		var b16 := int(t * 4.0) % 16
		var x16 := fmod(t, 0.25)
		var b8 := int(t * 2.0) % 16
		var x8 := fmod(t, 0.5)
		# Tribal frame-drum kick
		var ka: float = kick_pat[b16]
		var kick := ka * _kick_hit(x16, 126.0, 48.0, 42.0, 14.5, 0.16, n) * 0.72
		# Crisp woody rim snap
		var ra: float = rim_pat[b16]
		var rim := ra * _rim_hit(x16, 620.0, 1180.0, n) * 0.38
		# Swung muted 16th-note shaker groove
		lp_sh = lerpf(lp_sh, n, 0.42)
		var sh_x := fmod(t, 0.125)
		var sh_a: float = sh_pat[int(t * 8.0) % 8]
		var shaker := (n - lp_sh) * sh_a * 0.14 * exp(-58.0 * sh_x)
		# Plucked rhythmic ostinato + warm driving bass
		var string := _pluck_string(x8, notes[b8], 0.90, 7.2, n) * 0.26
		var bass_p := 0.65 + 0.35 * exp(-8.0 * x8)
		var bass := (0.14 * sin(TAU * 98.0 * t + 0.28 * sin(TAU * t * 0.25)) + 0.06 * sin(TAU * 147.0 * t)) * bass_p
		ext[i] = _sat(kick + rim + shaker + string + bass, 1.85)
	_add_reflections(ext, [29.0, 61.0], [0.14, 0.08], 0.38, true)
	var out := _finish_loop(ext, count, fade, false)
	_remove_dc(out)
	_normalize(out, 0.80, 3.0)
	return out

func _loop_brook(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var fade := 13230 # 0.60s equal-power crossfade for invisible water seam
	var total := count + fade
	var ext := PackedFloat32Array()
	ext.resize(total)
	# Pre-generate sparse organic droplet/bubble events across the loop
	var drop_count := 38
	var drop_t := PackedFloat32Array(); drop_t.resize(drop_count)
	var drop_f := PackedFloat32Array(); drop_f.resize(drop_count)
	var drop_g := PackedFloat32Array(); drop_g.resize(drop_count)
	var drop_d := PackedFloat32Array(); drop_d.resize(drop_count)
	for k in drop_count:
		drop_t[k] = rng.randf_range(0.0, float(total) * DT)
		drop_f[k] = rng.randf_range(440.0, 1280.0)
		drop_g[k] = rng.randf_range(0.035, 0.085)
		drop_d[k] = rng.randf_range(28.0, 56.0)
	var lp_bed := 0.0; var bp_bed := 0.0
	var lp_mid := 0.0; var bp_mid := 0.0
	var lp_hi := 0.0
	var di := 0
	var drop_list := []
	for k in drop_count:
		drop_list.append([drop_t[k], drop_f[k], drop_g[k], drop_d[k]])
	drop_list.sort_custom(func(a, b): return a[0] < b[0])
	var active := []
	for i in total:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		# Gentle stream bed (low-mid filtered organic flow)
		var w1 := 0.55 + 0.45 * sin(TAU * t * 0.25)
		var w2 := 0.55 + 0.45 * sin(TAU * t * 0.375 + 1.8)
		var fb := _svf_f(280.0 + 170.0 * w1)
		lp_bed += fb * bp_bed
		bp_bed += fb * (n - lp_bed - 0.68 * bp_bed)
		# Shimmering babble mid layer
		var fm := _svf_f(780.0 + 520.0 * w2)
		lp_mid += fm * bp_mid
		bp_mid += fm * (n - lp_mid - 0.58 * bp_mid)
		# Airy water mist high layer
		lp_hi = lerpf(lp_hi, n, 0.22)
		var mist := (n - lp_hi) * 0.045 * (0.65 + 0.35 * w1)
		# Activate scheduled bubbles
		while di < drop_list.size() and float(drop_list[di][0]) <= t:
			active.append(drop_list[di])
			di += 1
		var bubbles := 0.0
		var ai := active.size() - 1
		while ai >= 0:
			var d = active[ai]
			var dt_e := t - float(d[0])
			if dt_e > 0.14:
				active.remove_at(ai)
			else:
				var f0 := float(d[1])
				var dec := float(d[3])
				var ph := TAU * (f0 * dt_e + 0.42 * f0 * dt_e * dt_e * 6.0)
				bubbles += sin(ph) * float(d[2]) * exp(-dec * dt_e) * smoothstep(0.0, 0.004, dt_e)
			ai -= 1
		ext[i] = lp_bed * 0.48 + bp_bed * 0.26 + bp_mid * 0.22 * (0.6 + 0.4 * w2) + mist + bubbles
	var out := _finish_loop(ext, count, fade, true)
	_remove_dc(out)
	_normalize(out, 0.42, 3.0)
	return out

# --- Boss Music Loops (8.0s seamless, distinct identity per boss) ---

func _loop_boss(id: String, count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var fade := 660 # 30ms transient-safe circular crossfade
	var total := count + fade
	var ext := PackedFloat32Array()
	ext.resize(total)

	# Defaults tuned per boss identity
	var beats := [1.0, 0.0, 0.35, 0.62, 0.0, 0.65, 0.5, 0.28, 1.0, 0.4, 0.0, 0.55, 0.7, 0.0, 0.28, 0.0]
	var keys := [392.0, 294.0, 247.0, 196.0, 294.0, 330.0, 494.0, 440.0, 392.0, 370.0, 294.0, 247.0, 196.0, 247.0, 294.0, 370.0]
	var key_step := 0.5
	var f_start := 118.0
	var f_end := 49.0
	var drop_k := 36.0
	var kick_dec := 15.0
	var drone_f := 49.0
	var voice := "chime" # chime, anvil, shell, horn, reed, bell, flute, titan
	var target := 0.78
	var drive := 1.75
	var sh_gain := 0.11

	match id:
		"umbra":
			beats = [1.0, 0.0, 0.35, 0.62, 0.0, 0.65, 0.5, 0.28, 1.0, 0.4, 0.0, 0.55, 0.7, 0.0, 0.28, 0.0]
			keys = [392.0, 294.0, 247.0, 196.0, 294.0, 330.0, 494.0, 440.0, 392.0, 370.0, 294.0, 247.0, 196.0, 247.0, 294.0, 370.0]
			f_start = 122.0; f_end = 49.0; drone_f = 49.0; voice = "chime"; sh_gain = 0.11
		"anvil":
			beats = [1.0, 0.0, 0.35, 0.62, 0.0, 0.65, 0.5, 0.28, 1.0, 0.4, 0.0, 0.55, 0.7, 0.0, 0.28, 0.0]
			keys = [196.0, 392.0, 196.0, 233.0, 294.0, 196.0, 392.0, 294.0, 233.0, 466.0, 196.0, 294.0, 196.0, 349.0, 294.0, 233.0]
			f_start = 126.0; f_end = 47.0; drone_f = 49.0; voice = "anvil"; drive = 2.05; target = 0.80
		"tideline":
			beats = [1.0, 0.0, 0.0, 0.58, 0.0, 0.65, 0.8, 0.0, 1.0, 0.4, 0.0, 0.55, 0.0, 0.4, 0.67, 0.0]
			keys = [220.0, 330.0, 294.0, 220.0, 196.0, 247.0, 294.0, 330.0, 440.0, 330.0, 294.0, 247.0, 220.0, 196.0, 165.0, 196.0]
			f_start = 132.0; f_end = 56.0; drone_f = 55.0; voice = "shell"; sh_gain = 0.12
		"bonebeat":
			beats = [1.0, 0.0, 0.42, 0.0, 0.88, 0.43, 0.0, 0.69, 1.0, 0.0, 0.0, 0.39, 0.83, 0.0, 0.47, 0.6]
			keys = [98.0, 73.5, 110.0, 82.5]; key_step = 2.0
			f_start = 118.0; f_end = 46.0; drone_f = 49.0; voice = "horn"; drive = 1.95
		"crosswind":
			beats = [1.0, 0.0, 0.32, 0.65, 0.0, 0.0, 0.81, 0.32, 0.0, 0.63, 0.23, 0.0, 0.9, 0.0, 0.0, 0.35]
			keys = [330.0, 392.0, 494.0, 440.0, 330.0, 294.0, 247.0, 294.0, 330.0, 494.0, 587.0, 494.0, 440.0, 392.0, 330.0, 247.0]
			f_start = 128.0; f_end = 55.0; drone_f = 55.0; voice = "reed"; sh_gain = 0.14
		"thunderhead":
			beats = [1.0, 0.0, 0.45, 0.7, 0.0, 0.36, 0.72, 0.0, 1.0, 0.0, 0.4, 0.0, 0.78, 0.48, 0.0, 0.5]
			keys = [294.0, 220.0, 147.0, 165.0, 294.0, 330.0, 220.0, 147.0]; key_step = 1.0
			f_start = 116.0; f_end = 41.0; kick_dec = 12.5; drone_f = 49.0; voice = "bell"; drive = 2.05; target = 0.80
		"nightbloom":
			beats = [0.8, 0.43, 0.0, 0.23, 0.0, 0.0, 0.66, 0.0, 0.77, 0.4, 0.0, 0.0, 0.27, 0.0, 0.0, 0.0]
			keys = [294.0, 220.0, 247.0, 165.0, 294.0, 330.0, 220.0, 196.0]; key_step = 1.0
			f_start = 114.0; f_end = 48.0; kick_dec = 16.0; drone_f = 55.0; voice = "flute"; sh_gain = 0.09
		"ashfall":
			beats = [1.0, 0.0, 0.56, 0.75, 0.0, 0.68, 0.3, 0.0, 1.0, 0.0, 0.56, 0.75, 0.0, 0.68, 0.3, 0.0]
			keys = [196.0, 294.0, 247.0, 330.0, 196.0, 294.0, 392.0, 370.0, 165.0, 247.0, 294.0, 330.0, 147.0, 220.0, 247.0, 185.0]
			f_start = 124.0; f_end = 47.0; drone_f = 49.0; voice = "horn"; drive = 2.0
		"undertow":
			beats = [0.9, 0.0, 0.0, 0.55, 0.0, 0.38, 0.0, 0.0, 0.9, 0.0, 0.0, 0.55, 0.0, 0.38, 0.0, 0.0]
			keys = [330.0, 294.0, 220.0, 165.0, 247.0, 220.0, 196.0, 147.0]; key_step = 1.0
			f_start = 108.0; f_end = 43.0; kick_dec = 12.5; drone_f = 55.0; voice = "horn"; sh_gain = 0.07
		"footfall":
			beats = [1.0, 0.0, 0.44, 0.0, 0.8, 0.0, 0.0, 0.38, 0.0, 0.0, 0.72, 0.0, 0.43, 0.0, 0.0, 0.0]
			keys = [98.0, 110.0, 147.0, 98.0]; key_step = 2.0
			f_start = 124.0; f_end = 38.0; drop_k = 28.0; kick_dec = 11.5; drone_f = 49.0; voice = "titan"; drive = 2.1; target = 0.80
		"eclipse":
			beats = [1.0, 0.0, 0.0, 0.62, 0.0, 0.0, 0.62, 0.0, 1.0, 0.0, 0.0, 0.62, 0.0, 0.0, 0.62, 0.0]
			keys = [220.0, 165.0, 196.0, 147.0]; key_step = 2.0
			f_start = 126.0; f_end = 46.0; kick_dec = 13.5; drone_f = 55.0; voice = "flute"; drive = 1.9; sh_gain = 0.12

	var lp_sh := 0.0
	var lp_th := 0.0
	var kcount := keys.size()
	for i in total:
		var t := float(i) * DT
		var n := rng.randf_range(-1.0, 1.0)
		var b16 := int(t * 4.0) % 16
		var x16 := fmod(t, 0.25)
		var ba: float = beats[b16]

		# Punchy tribal kick/tom
		var drum := ba * _kick_hit(x16, f_start, f_end, drop_k, kick_dec, 0.18, n) * 0.68

		# Secondary signature percussion
		var perc := 0.0
		if voice == "anvil" and (b16 % 4 == 2):
			perc = (0.28 * sin(TAU * 784.0 * x16) + 0.18 * sin(TAU * 1318.0 * x16) + 0.12 * sin(TAU * 2140.0 * x16) * exp(-25.0 * x16)) * exp(-16.0 * x16) * smoothstep(0.0, 0.001, x16)
		elif id == "bonebeat" and (b16 % 4 in [1, 3]):
			perc = _rim_hit(x16, 1080.0, 1920.0, n) * 0.30
		elif b16 % 4 == 2:
			perc = _rim_hit(x16, 560.0, 1140.0, n) * 0.22

		# Swung shaker texture
		lp_sh = lerpf(lp_sh, n, 0.40)
		var sh_x := fmod(t, 0.125)
		var sh_acc := 1.0 if (int(t * 8.0) % 2 == 0) else 0.55
		var shaker := (n - lp_sh) * sh_gain * sh_acc * exp(-55.0 * sh_x)

		# Thunder/wave bed for storm/tide tracks
		var atmos := 0.0
		if id == "thunderhead" or id == "tideline" or id == "undertow":
			lp_th = lerpf(lp_th, n, 0.03 if id != "tideline" else 0.06)
			atmos = lp_th * 0.22 * (0.55 + 0.45 * sin(TAU * t * 0.25))

		# Melodic voice
		var kidx := int(t / key_step) % kcount
		var y := fmod(t, key_step)
		var kf: float = keys[kidx]
		var lead := 0.0
		match voice:
			"chime", "anvil":
				lead = (sin(TAU * kf * y + 0.85 * sin(TAU * kf * y * 2.46) * exp(-5.0 * y)) + 0.28 * sin(TAU * kf * 2.0 * y) * exp(-9.0 * y)) * exp(-5.2 * y) * smoothstep(0.0, 0.006, y) * 0.22
			"shell":
				lead = (sin(TAU * kf * y) + 0.25 * sin(TAU * kf * 2.0 * y) * exp(-10.0 * y)) * exp(-4.8 * y) * smoothstep(0.0, 0.008, y) * 0.34
			"horn":
				var henv := smoothstep(0.0, 0.09 * key_step, y) * (1.0 - smoothstep(key_step * 0.65, key_step, y))
				lead = _brass_tone(TAU * kf * y + 0.12 * sin(t * 22.0), 0.38 + 0.45 * henv) * henv * 0.26
			"titan":
				var tenv := smoothstep(0.0, 0.12, y) * (1.0 - smoothstep(key_step * 0.62, key_step, y))
				lead = _brass_tone(TAU * kf * y + 0.16 * sin(t * 17.0), 0.45 + 0.45 * tenv) * tenv * 0.32
			"reed":
				var renv := smoothstep(0.0, 0.025, y) * exp(-2.6 * y)
				lead = (_brass_tone(TAU * kf * y + 0.09 * sin(t * 28.0), 0.55) * 0.72 + n * 0.035) * renv * 0.28
			"bell":
				lead = (sin(TAU * kf * y + 1.15 * sin(TAU * kf * 2.01 * y) * exp(-4.5 * y)) + 0.32 * sin(TAU * kf * 1.5 * y) * exp(-5.5 * y)) * exp(-2.4 * y) * smoothstep(0.0, 0.008, y) * 0.28
			"flute":
				var fenv := smoothstep(0.0, 0.14 * key_step, y) * (1.0 - smoothstep(key_step * 0.70, key_step, y))
				var vib := 0.06 * sin(t * 26.0)
				lead = (sin(TAU * kf * y + vib) * 0.78 + 0.22 * sin(TAU * kf * 2.0 * y + vib) + n * 0.04) * fenv * 0.24

		# Evolving fifth harmonic drone
		var swell := 0.72 + 0.28 * sin(TAU * t * 0.25)
		var drone := (
			0.16 * sin(TAU * drone_f * t + 0.35 * sin(TAU * t * 0.25))
			+ 0.08 * sin(TAU * drone_f * 1.5 * t)
			+ 0.04 * sin(TAU * drone_f * 2.0 * t)
		) * swell

		ext[i] = _sat(drum + perc + shaker + atmos + lead + drone, drive)

	_add_reflections(ext, [31.0, 67.0], [0.16, 0.09], 0.36, true)
	var out := _finish_loop(ext, count, fade, false)
	_remove_dc(out)
	_normalize(out, target, 3.0)
	return out
