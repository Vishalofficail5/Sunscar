extends RefCounted
## Per-trail ledger. Never holds a back reference to the route or current fight.
var cfg: Dictionary
var amber := 0
var teeth := 0
var cursed := false
var wounded := 0.0
var spent := {}
var upgrades := {}
var active := {}
var message := ""

func _init(data: Dictionary) -> void:
	cfg = data

func available(r) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if r.ended or r.lane >= 0 or active or r.current().get("true_final",false):
		return options
	for room in cfg.get("rooms",[]):
		if room.stage == r.choices.size() and not spent.has(room.id):
			options.append(room)
	return options

func reason(r, opt: Dictionary, target: String) -> String:
	var cost: Dictionary = opt.get("cost",{})
	if amber < cost.get("amber",0) or teeth < cost.get("teeth",0):
		return "Insufficient funds"
	if r.build and opt.get("hp",0) > 0 and ("blood" in r.build.vows or r.build.mask == "bone"):
		return "Healing sealed"
	if opt.get("target",""):
		if r.build and r.build.linked(target):
			return "Fused relic"
		if target not in r.relics:
			return "Relic required"
		if opt.target == "upgrade" and upgrades.has(target):
			return "Already upgraded"
	if opt.get("curse",false) and cursed:
		return "Already cursed"
	if opt.get("purge",false) and not cursed:
		return "No curse"
	if opt.get("hp",0)+r.hp <= 0:
		return "Too little HP"
	if opt.get("hp",0) > 0 and r.hp >= 100 and not opt.has("curse"):
		return "Full health"
	return ""

func choose(r, id: String, index: int, target := "") -> bool:
	for room in available(r):
		if room.id != id or index < 0 or index >= room.options.size():
			continue
		var opt: Dictionary = room.options[index]
		if reason(r,opt,target):
			return false
		spent[id] = true
		var cost: Dictionary = opt.get("cost",{})
		amber -= int(cost.get("amber",0))
		teeth -= int(cost.get("teeth",0))
		if opt.has("fight"):
			active = opt.duplicate(true)
			active.title = room.name
			return true
		if opt.get("purge",false):
			cursed = false
		if opt.get("curse",false):
			cursed = true
		match opt.get("target",""):
			"trade":
				r.relics.erase(target)
				upgrades.erase(target)
			"upgrade":
				upgrades[target] = int(cfg.upgrade[target])
		if opt.get("shortcut",false):
			r.secrets.clear()
			while r.choices.size() < r.stages.size()-1:
				r.choices.append(-1)
		var before: int = r.hp
		r.hp = mini(100,r.hp+int(opt.get("hp",0)))
		reward(r,opt)
		message = opt.name
		if opt.has("target"):
			message += "   /   "+r.cfg.relics[target].name
		if before != r.hp:
			message += "   /   %+d HP" % (r.hp-before)
		if opt.has("score"):
			message += "   /   +%d pts" % opt.score
		r.travel()
		return true
	return false

func reward(r,opt: Dictionary) -> void:
	amber += int(opt.get("amber",0))
	teeth += int(opt.get("teeth",0))
	r.score += int(opt.get("score",0))
	if opt.has("relic") and opt.relic not in r.relics:
		r.relics.append(opt.relic)
		r.secrets.erase(opt.relic)

func apply(r,d: Dictionary,boss: Dictionary) -> void:
	if not cfg:
		return
	d.bonus_damage = int(cfg.legend.amount)+int(upgrades.get("fang",0)) if "fang" in r.relics else 0
	if cursed:
		d.debt = cfg.curse
	if d.storm and upgrades.has("storm"):
		d.world = r.cfg.duplicate(true)
		d.world.relics.storm.amount += upgrades.storm
	if active:
		d.event = active
		d.region = d.region.duplicate(true)
		for key in ["traps","rocks","water"]:
			d.region.erase(key)
		d.advanced.pit.locations = []
		d.arena.seconds = ceili(active.ticks/60.0)
		if active.fight == "ambush":
			d.enemy = boss
		else:
			d.enemy = {"name":active.title,"members":active.members}
	elif d.region.get("boss",false) and wounded and not d.region.get("true_final",false):
		d.boss_wound = wounded

func settle(r,h) -> void:
	if not active:
		if h.result == "Hunt complete" and cfg:
			reward(r,cfg.income)
		return
	if h.result == "Hunt complete":
		reward(r,active)
		wounded = active.get("wound",wounded)
		message = h.challenge.reward_text()
	else:
		message = h.result
	active = {}
	r.lane = -1
	r.ended = h.hp <= 0 or h.result == "Retreated"
	r.travel()
