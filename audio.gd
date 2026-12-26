extends Node
## Independent voices let the rising attack cue overlap a parry.
var voices := {}
var music: AudioStreamPlayer
var fade: Tween
const MIX := ["master","music","combat","environment","ui"]
var fades := {}
var last_tick := -1
const DEFAULT_JITTER_PITCH := 0.08
const DEFAULT_JITTER_VOLUME_DB := 0.7
const MAX_PITCH_JITTER := 0.5
const DEFAULT_SFX_DB := -5.0
var jitter := {}
var base_db := {}
var rng := RandomNumberGenerator.new()
var web_unlocked := false
var last_mode := "menu"
var last_layer := ""
var last_phase := 0
var web_gain := {"master":1.0,"music":0.7,"combat":0.95,"environment":0.65,"ui":0.65}

func unlock_web() -> void:
	if web_unlocked or not OS.has_feature("web"):
		return
	web_unlocked = true
	if voices.is_empty():
		return
	scene(last_mode)
	if not last_layer.is_empty():
		score(last_layer, last_phase)

func _exit_tree() -> void:
	# Let the mixer release queued PCM buffers before the tree unloads their streams.
	for voice in voices.values():
		voice.stop()
	OS.delay_msec(200)

func mix(values: Dictionary) -> void:
	if OS.has_feature("web"):
		for key in MIX:
			web_gain[key] = clampf(float(values.get(key,100))/100.0,0.0,1.0)
		AudioServer.set_bus_mute(0,web_gain.master<=0.0)
		AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,web_gain.master)))
		return
	for key in MIX:
		var index := AudioServer.get_bus_index("Sunscar_"+key)
		AudioServer.set_bus_mute(index,values[key]==0)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.001,values[key]/100.0)))

func bed(key: String,db: float) -> void:
	var sound: AudioStreamPlayer = voices[key]
	if fades.has(key):
		fades[key].kill()
	if not sound.playing:
		sound.volume_db = -55
		sound.play()
	var tween := create_tween()
	fades[key] = tween
	tween.tween_property(sound,"volume_db",db,0.6)
	if db<=-55:
		tween.tween_callback(sound.stop)

func scene(mode: String) -> void:
	last_mode = mode
	last_tick = -1
	bed("brook",-11 if mode=="menu" else -19)
	bed("grove",-9 if mode=="menu" else -55)
	bed("drums",-9 if mode=="fight" else -55)

func feedback(h) -> void:
	if h.ticks==last_tick:
		return
	last_tick = h.ticks
	if h.markers.has("parry") or h.markers.has("reflect"):
		play_cue("deflect")
	if h.markers.has("impact") or h.markers.has("wound"):
		play_cue("impact")
	match h.markers.get("begin",""):
		"dodge": play_cue("evade")
		"counter": play_cue("riposte")
	if h.ticks%19==1 and h.action=="idle" and h.velocity.length()>120:
		play_cue("step")

func click() -> void:
	play_cue("select")

func setup(resources: Dictionary, jitter_cfg := {}) -> void:
	jitter = jitter_cfg
	rng.randomize()
	var is_web := OS.has_feature("web")
	if not is_web:
		for id in MIX:
			if AudioServer.get_bus_index("Sunscar_"+id)<0:
				AudioServer.add_bus()
				var index := AudioServer.bus_count-1
				AudioServer.set_bus_name(index,"Sunscar_"+id)
				AudioServer.set_bus_send(index,"Master" if id=="master" else "Sunscar_master")
	for key in ["grove","drums","brook","evade","step","impact","select","deflect","riposte","alarm","clack", "hiss", "rise", "roar", "shatter", "umbra", "anvil", "tideline", "bonebeat", "crosswind", "thunderhead", "nightbloom", "ashfall", "undertow", "footfall", "eclipse", "thrust", "crush", "slice", "lob"]:
		var voice := AudioStreamPlayer.new()
		voice.stream = resources[key]
		if is_web:
			voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		voice.volume_db = -16.0 if key=="step" else -5.0
		base_db[key] = voice.volume_db
		voice.bus = "Master" if is_web else "Sunscar_combat"
		if key=="select" and not is_web:
			voice.bus = "Sunscar_ui"
		if key in ["grove","drums","brook"]:
			if not is_web:
				voice.bus = "Sunscar_environment" if key=="brook" else "Sunscar_music"
				var bed_loop := voice.stream.duplicate() as AudioStreamWAV
				bed_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
				bed_loop.loop_end = roundi(bed_loop.get_length()*bed_loop.mix_rate)
				voice.stream = bed_loop
			else:
				var wav := voice.stream as AudioStreamWAV
				if wav:
					wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
					wav.loop_end = roundi(wav.get_length()*wav.mix_rate)
		add_child(voice)
		voices[key] = voice
		if key in ["eclipse","footfall","undertow","ashfall","nightbloom","thunderhead","crosswind","bonebeat","tideline","anvil","umbra"]:
			if not is_web:
				voice.bus = "Sunscar_music"
				var loop := voice.stream.duplicate() as AudioStreamWAV
				loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
				loop.loop_end = roundi(loop.get_length()*loop.mix_rate)
				voice.stream = loop
			else:
				var bwav := voice.stream as AudioStreamWAV
				if bwav:
					bwav.loop_mode = AudioStreamWAV.LOOP_FORWARD
					bwav.loop_end = roundi(bwav.get_length()*bwav.mix_rate)
			music = voice

func score(layer: String, phase := 0) -> void:
	last_layer = layer
	last_phase = phase
	if fade:
		fade.kill()
	if layer == "":
		if music.playing:
			fade = create_tween()
			fade.tween_property(music,"volume_db",-55.0,0.5)
			fade.tween_callback(music.stop)
		return
	if music != voices[layer]:
		music.stop()
	music = voices[layer]
	if not music.playing:
		music.volume_db = -50.0
		music.play()
	fade = create_tween().set_parallel()
	fade.tween_property(music,"volume_db",-10.0+phase,0.75)
	fade.tween_property(music,"pitch_scale",1.0+phase*0.07,1.2)

func play_cue(key: String) -> void:
	if not voices.has(key):
		return
	var voice: AudioStreamPlayer = voices[key]
	var base := float(base_db.get(key, DEFAULT_SFX_DB))
	if key in jitter.get("cues", []):
		var pitch_range := clampf(float(jitter.get("pitch", DEFAULT_JITTER_PITCH)), 0.0, MAX_PITCH_JITTER)
		var volume_range := maxf(0.0, float(jitter.get("volume_db", DEFAULT_JITTER_VOLUME_DB)))
		voice.pitch_scale = rng.randf_range(1.0 - pitch_range, 1.0 + pitch_range)
		voice.volume_db = base + rng.randf_range(-volume_range, volume_range)
	else:
		voice.pitch_scale = 1.0
		voice.volume_db = base
	voice.play()

func silence() -> void:
	for voice in voices.values():
		if voice != music and voice not in [voices.brook,voices.grove,voices.drums]:
			voice.stop()
	score("")
