extends RefCounted
## Decoupled combat event bus for VFX, SFX, UI, and camera subscribers.

const FSM = preload("res://simulation/fsm.gd")

signal on_hit(damage: int, target: String, heavy: bool)
signal on_damage(amount: int, hp: int, max_hp: int)
signal on_dodge(perfect: bool)
signal on_parry()
signal on_reflect()
signal on_death(is_player: bool, id: String)
signal on_heal(amount: int, hp: int)
signal on_state_changed(actor_id: String, old_state: String, new_state: String)
signal on_damage_number(world_pos: Vector2, amount: int, kind: String, label: String)

var last_tick: int = -1
var _last_hunt_id: int = -1
var _last_hp: int = -1
var _last_dealt: int = -1
var _last_taken: int = -1
var _last_player_state: String = ""
var _last_enemy_states: Dictionary = {}
var _dead_actors: Dictionary = {}


func reset() -> void:
	last_tick = -1
	_last_hunt_id = -1
	_last_hp = -1
	_last_dealt = -1
	_last_taken = -1
	_last_player_state = ""
	_last_enemy_states.clear()
	_dead_actors.clear()


func emit_from_hunt(h) -> void:
	if h == null:
		return
	var hunt_id: int = h.get_instance_id()
	if hunt_id != _last_hunt_id:
		reset()
		_last_hunt_id = hunt_id
	var tick: int = int(h.ticks)
	if tick == last_tick:
		return
	last_tick = tick

	var markers: Dictionary = h.markers
	var cur_hp: int = int(h.hp)
	var max_hp: int = int(h.player.get("health", 100))
	var cur_dealt: int = int(h.dealt)
	var cur_taken: int = int(h.taken)

	# Player hit on enemy
	if markers.has("impact"):
		var raw_impact: Variant = markers["impact"]
		var info: Dictionary = raw_impact if raw_impact is Dictionary else {}
		var dealt_delta: int = cur_dealt - _last_dealt if _last_dealt >= 0 and cur_dealt > _last_dealt else 0
		var dmg: int = dealt_delta
		if dmg <= 0:
			dmg = int(info.get("damage", h.last_move.get("damage", 0)))
		var weight: float = float(info.get("weight", h.last_move.get("weight", 0.0)))
		var heavy: bool = bool(info.get("heavy", weight >= 0.7))
		var target_id: String = _enemy_id(h.enemy)
		on_hit.emit(dmg, target_id, heavy)

	# Player damage taken
	if markers.has("wound"):
		var taken_delta: int = cur_taken - _last_taken if _last_taken >= 0 and cur_taken > _last_taken else 0
		var amount: int = taken_delta
		if amount <= 0 and _last_hp >= 0 and cur_hp < _last_hp:
			amount = _last_hp - cur_hp
		on_damage.emit(amount, cur_hp, max_hp)
	elif _last_hp >= 0 and cur_hp > _last_hp:
		on_heal.emit(cur_hp - _last_hp, cur_hp)

	# Dodge / parry / reflect
	if markers.has("evade") or markers.has("perfect"):
		on_dodge.emit(markers.has("perfect"))
	if markers.has("parry"):
		on_parry.emit()
	if markers.has("reflect"):
		on_reflect.emit()

	# Player state change
	var player_state: String = FSM.player_state(h)
	if not _last_player_state.is_empty() and player_state != _last_player_state:
		on_state_changed.emit("player", _last_player_state, player_state)
	_last_player_state = player_state

	# Player death (emit once)
	if cur_hp <= 0 and not _dead_actors.has(hunt_id):
		_dead_actors[hunt_id] = true
		on_death.emit(true, "hunter")

	# Enemy state changes and deaths
	var actors: Array = h.foes if h.foes.size() > 0 else ([h.enemy] if h.enemy != null else [])
	for actor in actors:
		if actor == null:
			continue
		var actor_key: int = actor.get_instance_id()
		var eid: String = _enemy_id(actor)
		var enemy_state: String = FSM.enemy_state(actor)
		var prev_state: String = str(_last_enemy_states.get(actor_key, ""))
		if not prev_state.is_empty() and enemy_state != prev_state:
			on_state_changed.emit(eid, prev_state, enemy_state)
		_last_enemy_states[actor_key] = enemy_state
		if int(actor.hp) <= 0 and not _dead_actors.has(actor_key):
			_dead_actors[actor_key] = true
			on_death.emit(false, eid)

	if "damage_events" in h:
		for raw_ev in h.damage_events:
			if raw_ev is Dictionary:
				var ev: Dictionary = raw_ev
				var ev_pos: Vector2 = ev.get("pos", Vector2.ZERO)
				on_damage_number.emit(ev_pos, int(ev.get("amount", 0)), str(ev.get("kind", "hit")), str(ev.get("label", "")))

	_last_hp = cur_hp
	_last_dealt = cur_dealt
	_last_taken = cur_taken


static func _enemy_id(e) -> String:
	if e == null:
		return "enemy"
	var cfg: Dictionary = e.cfg
	var id_val: String = str(cfg.get("id", ""))
	if not id_val.is_empty():
		return id_val
	var name_val: String = str(cfg.get("name", ""))
	if not name_val.is_empty():
		return name_val
	return "enemy"
