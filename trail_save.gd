extends RefCounted
## Checkpoint only between rooms. Rebuild stage data from the seed.
const Route = preload("res://simulation/route.gd")
const Journal = preload("res://simulation/journal.gd")
const ROUTE := ["choices","relics","secrets","elite","hp","score","turn","ended","won","daily","provisions"]
const BUILD := ["unlocked","prior","recording","mask","vows","pairs","queue","cards","fought","ghost_used","draws"]
const EVENTS := ["amber","teeth","cursed","wounded","spent","upgrades","message"]

static func fields(obj,keys: Array) -> Dictionary:
	var out := {}
	for key in keys:
		out[key] = obj.get(key)
	return out

static func capture(r,j) -> Dictionary:
	return {"seed":r.seed_id,"rng":r.rng.state,"hidden":r.current().get("true_final",false),
		"route":fields(r,ROUTE),"build":fields(r.build,BUILD),"events":fields(r.events,EVENTS),
		"totals":j.totals,"tracks":j.tracks}.duplicate(true)

static func fits(obj,keys: Array,d) -> bool:
	if not d is Dictionary:
		return false
	for key in keys:
		if not d.has(key) or typeof(d[key])!=typeof(obj.get(key)):
			return false
		if d[key] is Array and not d[key].is_same_typed(obj.get(key)):
			return false
	return true

static func valid(d: Dictionary,world: Dictionary) -> bool:
	if d.is_empty():
		return true
	if not d.get("seed") is int or not d.get("rng") is int or not d.get("hidden") is bool:
		return false
	var r := Route.new(world,d.seed)
	var j := Journal.new()
	if not fits(r,ROUTE,d.get("route")) or not fits(r.build,BUILD,d.get("build")) or not fits(r.events,EVENTS,d.get("events")):
		return false
	if not d.get("tracks") is Dictionary or not d.get("totals") is Dictionary:
		return false
	for k in j.totals:
		if typeof(j.totals[k])!=typeof(d.totals.get(k)):
			return false
	if d.route.choices.size()>r.stages.size() or (not d.route.ended and d.route.choices.size()==r.stages.size()):
		return false
	for i in d.route.choices.size():
		if d.route.choices[i]<-1 or d.route.choices[i]>=r.stages[i].paths.size():
			return false
	for id in d.route.relics+d.build.cards:
		if not world.relics.has(id):
			return false
	for n in d.build.queue:
		if n<0 or n>=world.builds.spirit.size():
			return false
	if d.route.provisions and not d.route.provisions.has_all(["damage","fury","speed"]):
		return false
	return d.route.hp>=0 and d.route.hp<=100

static func apply(obj,keys: Array,d: Dictionary) -> void:
	for key in keys:
		obj.set(key,d[key])

static func resume(world: Dictionary,d: Dictionary,j) -> Route:
	var r := Route.new(world,d.seed)
	r.rng.state = d.rng
	apply(r,ROUTE,d.route)
	apply(r.build,BUILD,d.build)
	apply(r.events,EVENTS,d.events)
	if d.hidden:
		r.stages[-1].merge(world.hidden.sanctum.duplicate(true),true)
	j.totals = d.totals
	j.tracks = d.tracks
	return r
