extends RefCounted
## Session profiles belong to the game, never to a live simulation or practice attempt.
var profiles := {}

func remember(h) -> void:
	var b = h.enemy.apex
	if not b or b.practice or h.challenge or h.result not in ["Hunter fallen","Hunt complete","Time expired"]:
		return
	if not profiles.has(b.cfg.id):
		profiles[b.cfg.id] = {"deaths":0,"parries":0,"dodge_wins":0,"phase_ticks":[]}
	var p: Dictionary = profiles[b.cfg.id]
	p.phase_ticks = b.phase_ticks.duplicate()
	p.parries += b.parries
	if h.result == "Hunter fallen":
		p.deaths += 1
	elif h.result == "Hunt complete":
		p.deaths = 0
		if b.dodges > b.parries:
			p.dodge_wins += 1

func adapt(boss: Dictionary) -> Dictionary:
	var profile: Dictionary = profiles.get(boss.id,{})
	for rule in boss.memory.rules:
		if profile.get(rule.metric,0) < rule.minimum:
			continue
		if rule.modifier == "none":
			return boss
		var copy := boss.duplicate(true)
		copy.phases[0].sequence.push_front(rule.modifier)
		return copy
	return boss
