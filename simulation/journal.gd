extends RefCounted
## One run's totals, plus a low-rate movement trail keyed by encounter.
var totals := {"ticks":0,"chain":0,"dealt":0,"taken":0,"perfect":0,"parry":0,"counter":0,
	"reflect":0,"execute":0,"bosses":0,"score":0,"relics":[],"rooms":0}
var tracks := {}
var room := ""
var best: Array = []
var last_tick := 0

func begin(key: String,prior: Dictionary) -> void:
	room = key
	last_tick = 0
	tracks[room] = PackedVector2Array()
	best = []
	if prior.has(key):
		best.assign(prior[key])

func sample(h) -> void:
	if h.ticks==last_tick:
		return
	last_tick = h.ticks
	totals.ticks += 1
	totals.chain = maxi(totals.chain,h.chain)
	for key in ["perfect","parry","reflect","execute"]:
		if h.markers.has(key):
			totals[key] += 1
	if h.markers.get("begin","")=="counter":
		totals.counter += 1
	if h.ticks%6==1:
		tracks[room].append(h.pos)

func shadow(tick: int) -> Vector2:
	var i := maxi(tick-1,0)/6
	if i>=best.size():
		return Vector2.ZERO
	return best[i].lerp(best[mini(i+1,best.size()-1)],maxi(tick-1,0)%6/6.0)

func collect(items: Array) -> void:
	for id in items:
		if id not in totals.relics:
			totals.relics.append(id)

func finish(h) -> void:
	totals.dealt += h.dealt
	totals.taken += h.taken
	if h.result=="Hunt complete" and not h.challenge:
		totals.rooms += 1
		if h.enemy.apex:
			totals.bosses += 1
	best.clear()
