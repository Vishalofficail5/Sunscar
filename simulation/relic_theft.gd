extends RefCounted
## A boss can disable the latest combat relic locally. Ownership stays with the trail.
var id := ""
var title := ""
var loan := false
var stolen := false
var returned := false
var phase: int
var item := {}
var original_damage := 0
var bonus := 0

func _init(h,rule: Dictionary) -> void:
	phase = int(rule.phase)
	h.data = h.data.duplicate()
	var snapshot: Dictionary = h.data.get("build",{})
	var pack: Array = snapshot.get("carried",h.powers.items.keys())
	for i in range(pack.size()-1,-1,-1):
		if pack[i] not in rule.skip:
			id = pack[i]
			break
	if id.is_empty():
		id = rule.loan
		loan = true
		h.powers.items[id] = h.powers.cfg.relics[id]
		h.powers.refresh_duos()
	item = h.powers.items.get(id,{})
	original_damage = int(h.data.get("bonus_damage",0))
	if item:
		title = item.name
		bonus = int(snapshot.get("upgrades",{}).get(id,0))
	else:
		title = h.data.world.relics[id].name
		if id == "fang":
			bonus = int(h.data.world.events.legend.amount)+int(snapshot.get("upgrades",{}).get(id,0))

func take(h) -> void:
	if stolen or returned:
		return
	stolen = true
	h.data.bonus_damage = original_damage-bonus
	if id == "storm":
		h.data.storm = false
	if id == "fangs":
		for actor in h.foes:
			actor.barb = 0
	h.powers.items.erase(id)
	h.powers.refresh_duos()
	h.mark("stolen",id)
	h.cues.append("hiss")

func restore(h) -> void:
	if not stolen:
		return
	stolen = false
	returned = true
	h.data.bonus_damage = original_damage
	if id == "storm":
		h.data.storm = true
	if item:
		h.powers.items[id] = item
	h.powers.refresh_duos()
	h.mark("restored",id)
	h.cues.append("clack")
