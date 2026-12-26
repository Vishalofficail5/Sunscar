extends RefCounted
const Slot = preload("res://save_slot.gd")
const LEVELS := {
	"speed":[50,75,90,100],"shake":[0,25,50,75,100],"flash":[0,1],"contrast":[0,1],
	"signs":[0,1],"quality":[0,1,2],"fullscreen":[0,1],"size":[720,900,1080],
	"fps":[30,60,120],"vsync":[0,1]}
const MIX := ["master","music","combat","environment","ui"]
const BASE := {"speed":100,"shake":100,"flash":0,"contrast":0,"signs":1,
	"quality":2,"fullscreen":0,"size":720,"fps":60,"vsync":1,
	"master":85,"music":70,"combat":95,"environment":65,"ui":65}
var keys: Dictionary
var values: Dictionary
var factory: Dictionary
var slot: Slot
var camera: Dictionary
var credit := 0
var game

func setup(g) -> void:
	game = g
	factory = g.config.controls.duplicate()
	camera = g.get_node("Oasis").cfg.camera.duplicate()
	var path: String = g.campaign.slot.path
	slot = Slot.new(path+"options." if path else "")
	var d := slot.restore(valid)
	values = d.get("values",BASE.duplicate())
	if d.is_empty() and OS.has_feature("web"):
		values.quality = 1
	keys = d.get("keys",factory.duplicate())
	apply(not d.is_empty() and not g.profile_path)

func legal(value: String) -> bool:
	if value in ["Mouse1","Mouse2","Mouse3","Mouse8","Mouse9"]:
		return true
	var code := OS.find_keycode_from_string(value)
	return code!=KEY_NONE and code!=KEY_UNKNOWN and code not in [KEY_F1,KEY_PAUSE] and OS.get_keycode_string(code).to_lower()==value.to_lower()

func valid(d: Dictionary) -> bool:
	if not d.get("values") is Dictionary or not d.get("keys") is Dictionary:
		return false
	for k in BASE:
		var n = d.values.get(k)
		if not n is int:
			return false
		if k in MIX:
			if n<0 or n>100:
				return false
		elif n not in LEVELS[k]:
			return false
	var used := []
	for k in factory:
		var name = d.keys.get(k)
		if not name is String or not legal(name) or name in used:
			return false
		used.append(name)
	return d.keys.size()==factory.size()

func bind_event(id: String,event: InputEvent) -> String:
	var key := ""
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		key = OS.get_keycode_string(code)
	elif event is InputEventMouseButton:
		key = "Mouse"+str(event.button_index)
	if not legal(key):
		return "Choose a single key or a mouse button. F1 and Pause open settings."
	if key in keys.values() and keys[id]!=key:
		return "Already used by "+str(keys.find_key(key)).capitalize()+". Choose another key."
	keys[id] = key
	return ""

func apply(display := false) -> void:
	game.config.controls.merge(keys,true)
	game.install_actions()
	var arena = game.get_node("Oasis")
	arena.cfg.camera.shake = camera.shake*values.shake/100.0
	arena.cfg.camera.impact = camera.impact*values.shake/100.0
	arena.air.quality = values.quality
	arena.air.quiet = values.flash==1
	arena.cfg.quiet = values.flash==1
	arena.contrast = values.contrast==1
	arena.signs = values.signs==1
	game.get_node("Sound").mix(values)
	game.get_node("HUD").refresh_keys(keys)
	credit = 0
	if display and DisplayServer.get_name()!="headless":
		var window: Window = game.get_window()
		window.mode = Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
		if not values.fullscreen:
			var box := DisplayServer.screen_get_usable_rect(window.current_screen)
			var target := Vector2i(int(values.size*16/9.0),values.size)
			var factor := minf(1.0,minf((box.size.x-16.0)/target.x,(box.size.y-48.0)/target.y))
			window.size = Vector2i(Vector2(target)*factor)
			window.position = box.position+(box.size-window.size)/2
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = values.fps

func save(display: bool) -> void:
	apply(display)
	if slot.path:
		slot.write({"values":values,"keys":keys})

func step() -> bool:
	credit += values.speed
	if credit<100:
		return false
	credit -= 100
	return true
