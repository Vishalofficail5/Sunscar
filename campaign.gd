extends RefCounted
const Slot = preload("res://save_slot.gd")
const Trail = preload("res://trail_save.gd")
const Journal = preload("res://simulation/journal.gd")
var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/camp.json"))
var state := {"stock":[0,0,0,0],"levels":[0,0,0,0],"seen":{},"skulls":{},"clear":false,
	"regent":false,"records":[],"daily":[],"ghosts":{},"last":{},"trail":{},"memory":{},
	"weapon":0,"style":0,"earned":{},"show_ghost":true,"masks":{}}
var slot: Slot
var journal := Journal.new()
var rush := -1
var series := Journal.new()
var notice := ""
var entries := {}
var world: Dictionary
var day := 0

func valid(d: Dictionary) -> bool:
	for key in state:
		if typeof(d.get(key))!=typeof(state[key]):
			return false
	for a in [d.stock,d.levels]:
		if a.size()!=4 or not a.all(func(v): return v is int and v>=0):
			return false
	for i in 4:
		if d.levels[i]>cfg.items[i].cap:
			return false
	for row in d.records+d.daily+([d.last] if d.last else []):
		if not row is Dictionary or not row.has_all(["seed","won","mode"]):
			return false
		for k in journal.totals:
			if typeof(row.get(k))!=typeof(journal.totals[k]):
				return false
	for item in d.ghosts.values():
		if not item is Dictionary or not item.get("score") is int or not item.get("tracks") is Dictionary:
			return false
		for track in item.tracks.values():
			if not track is PackedVector2Array:
				return false
	for id in d.memory:
		if not d.memory[id] is Dictionary or not d.memory[id].has_all(["deaths","parries","dodge_wins","phase_ticks"]):
			return false
	return Trail.valid(d.trail,world)

func setup(g,path: String) -> void:
	world = g.chart.route.cfg
	world.flavor = cfg.flavor
	day = int(Time.get_date_string_from_system(true).replace("-",""))
	for e in g.roster+g.config.ecology.species+[world.hidden]:
		if not e.has("members"):
			entries[e.name] = e
	slot = Slot.new(path)
	var restored := slot.restore(valid)
	if restored:
		state = restored
		g.memory.profiles = state.memory
		g.equipment.earned.merge(state.earned,true)
		g.equipment.unlocked_weapons.merge(state.get("weapons",{}),true)
		g.equipment.choose(state.weapon,state.style)
		if state.regent:
			g.unlock_regent()
		if state.trail:
			g.chart.route = Trail.resume(world,state.trail.duplicate(true),journal)
	g.chart.checkpoint.connect(checkpoint.bind(g))
	g.chart.restarted.connect(restart)
	g.chart.route.build.unlocked.merge(state.get("masks",{}),true)

func save(g) -> void:
	state.memory = g.memory.profiles
	state.weapon = g.equipment.weapon
	state.style = g.equipment.style
	state.earned = g.equipment.earned
	state.weapons = g.equipment.unlocked_weapons
	if not g.chart.route.daily:
		state.masks = g.chart.route.build.unlocked
	if slot and slot.path:
		slot.write(state)

func checkpoint(g) -> void:
	var r = g.chart.route
	if r.lane>=0 or r.events.active:
		return
	journal.collect(r.relics)
	state.trail = Trail.capture(r,journal)
	save(g)

func restart(r,daily: bool) -> void:
	journal = Journal.new()
	r.daily = daily
	if not daily:
		r.build.unlocked = state.masks.duplicate()
		r.events.amber += state.levels[0]
	else:
		r.build.prior = {}
		r.build.unlocked = {"bone":true,"hunter":true}

func purchase(i: int) -> String:
	if i<0 or i>=4:
		return ""
	var item: Dictionary = cfg.items[i]
	if state.levels[i]>=item.cap:
		return "Already prepared" if i==3 else "Fully upgraded"
	for k in 4:
		if state.stock[k]<int(item.cost[k]):
			return "Clear a trail room within 45 seconds to earn supplies."
	for k in 4:
		state.stock[k] -= int(item.cost[k])
	state.levels[i] += 1
	return "Meal ready for your next trail" if i==3 else item.name+" upgraded"

func begin(g,lane: int) -> void:
	var r = g.chart.route
	if not r.provisions:
		var levels: Array = state.levels
		var buffs: Dictionary = cfg.buffs
		r.provisions = {"damage":0,"fury":0,"speed":1.0}
		if not r.daily:
			r.provisions.damage = levels[1]*buffs.damage
			r.provisions.fury = levels[2]*buffs.fury
			if levels[3]:
				r.provisions.speed = buffs.speed
				levels[3] = 0
	checkpoint(g)
	var name: String = r.events.active.get("title",r.current().paths[lane][0])
	var key := str(r.choices.size())+"/"+name
	var record: Dictionary = state.ghosts.get(ghost_key(r),{})
	journal.begin(key,record.get("tracks",{}) if state.show_ghost else {})

func ghost_key(r) -> String:
	return ("daily/" if r.daily else "trail/")+str(r.seed_id)

func meet(h) -> void:
	for actor in h.foes:
		var name: String = actor.cfg.get("species",actor.cfg.name)
		if name in entries:
			state.seen[name] = true

func track(g) -> void:
	var h = g.hunt
	if g.travelling:
		journal.sample(h)
		g.get_node("Oasis").ghost = journal.shadow(h.ticks)
	elif rush>=0:
		series.sample(h)
	if g.practice<0 and h.ecology and h.foes.size()>0 and h.ticks%15==0:
		meet(h)

func conclude(g) -> void:
	var h = g.hunt
	if h.training or g.practice>=0:
		return
	var r = g.chart.route
	notice = ""
	meet(h)
	var win: bool = h.result=="Hunt complete" and not h.challenge
	if win and h.enemy.apex:
		var name: String = h.enemy.cfg.name
		state.skulls[name] = int(state.skulls.get(name,0))+1
	if g.travelling:
		journal.finish(h)
		journal.collect(r.relics)
		if win and h.ticks<=cfg.speed_seconds*60:
			for i in 4:
				state.stock[i] += 1
			notice = "+1 wood, stone, amber and meat"
		if r.ended:
			journal.totals.score = r.score
			record(journal,r.seed_id,"Daily" if r.daily else "Trail",r.won)
			if r.won:
				state.clear = true
			var key := ghost_key(r)
			if r.score>int(state.ghosts.get(key,{}).get("score",-1)):
				state.ghosts.erase(key)
				state.ghosts[key] = {"score":r.score,"tracks":journal.tracks}
				if state.ghosts.size()>8:
					state.ghosts.erase(state.ghosts.keys().front())
		checkpoint(g)
		return
	if rush>=0:
		series.finish(h)
		series.totals.score += h.score
		if not win or rush==cfg.rush.size()-1:
			record(series,0,"Rush",win)
	save(g)

func record(j,seed_id: int,mode: String,won: bool) -> void:
	var row: Dictionary = j.totals.duplicate(true)
	row.merge({"seed":seed_id,"mode":mode,"won":won})
	state.last = row
	var table: Array = state.daily if mode=="Daily" else state.records
	for old in table:
		if old.mode==mode and old.seed==seed_id:
			if old.score>=row.score:
				return
			table.erase(old)
			break
	table.append(row)
	table.sort_custom(func(a,b): return a.score>b.score)
	if table.size()>30:
		table.pop_back()
