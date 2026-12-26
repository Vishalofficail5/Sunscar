extends RefCounted
## The earned weapon and style flags live outside the simulation. Practice and tutorials never write them.
var catalog: Dictionary
var weapon := 0
var style := 0
var earned := {"parry":false,"win":false}
var unlocked_weapons := {"spear":true}
var path := ""
var dirty := false
var reward := ""

func _init(file := "") -> void:
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/loadout.json"))
	for entry in catalog.weapons:
		if not entry.has("unlock_boss"):
			unlocked_weapons[entry.id] = true
		elif not unlocked_weapons.has(entry.id):
			unlocked_weapons[entry.id] = false
	path = file
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var profile := ConfigFile.new()
	if profile.load(path) == OK:
		for key in earned:
			earned[key] = profile.get_value("styles",key,false) == true
		for entry in catalog.weapons:
			if entry.has("unlock_boss"):
				unlocked_weapons[entry.id] = profile.get_value("weapons",entry.id,false) == true

func weapon_available(index: int) -> bool:
	var item: Dictionary = catalog.weapons[index]
	return not item.has("unlock_boss") or unlocked_weapons.get(item.id,false)

func available(index: int) -> bool:
	var item: Dictionary = catalog.styles[index]
	return not item.has("unlock") or earned.get(item.unlock,false)

func choose(w: int, s: int) -> void:
	if w >= 0 and w < catalog.weapons.size() and weapon_available(w) and s >= 0 and s < catalog.styles.size() and available(s):
		weapon = w
		style = s

func observe(h) -> void:
	if h.training or (h.enemy.apex and h.enemy.apex.practice):
		return
	for entry in catalog.styles:
		if not entry.has("unlock") or earned[entry.unlock]:
			continue
		if (entry.unlock == "parry" and h.markers.has("parry")) or (entry.unlock == "win" and h.result == "Hunt complete"):
			earned[entry.unlock] = true
			reward = entry.name if reward.is_empty() else reward+" + "+entry.name
			dirty = true
	if h.result == "Hunt complete" and h.enemy:
		var beaten := str(h.enemy.cfg.get("id",""))
		for entry in catalog.weapons:
			if entry.has("unlock_boss") and not unlocked_weapons.get(entry.id,false) and entry.unlock_boss == beaten:
				unlocked_weapons[entry.id] = true
				reward = entry.name if reward.is_empty() else reward+" + "+entry.name
				dirty = true
	if dirty and not path.is_empty():
		var profile := ConfigFile.new()
		for key in earned:
			profile.set_value("styles",key,earned[key])
		for entry in catalog.weapons:
			if entry.has("unlock_boss"):
				profile.set_value("weapons",entry.id,unlocked_weapons.get(entry.id,false))
		if profile.save(path) != OK:
			reward += " (session only)"
	dirty = false
