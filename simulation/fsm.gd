extends RefCounted
## Explicit finite state machine enums, labels, and transition rules for player and enemies.

enum PlayerState {
	IDLE,
	MOVE,
	WINDUP,
	ATTACK,
	RECOVERY,
	DODGE,
	SPIN,
	COUNTER,
	EXECUTE,
	HITSTUN,
	DEAD,
}

enum EnemyState {
	IDLE,
	APPROACH,
	WINDUP,
	ATTACK,
	RECOVERY,
	STUNNED,
	DEAD,
}

const PLAYER_LABELS: Dictionary = {
	PlayerState.IDLE: "IDLE",
	PlayerState.MOVE: "MOVE",
	PlayerState.WINDUP: "WINDUP",
	PlayerState.ATTACK: "ATTACK",
	PlayerState.RECOVERY: "RECOVERY",
	PlayerState.DODGE: "DODGE",
	PlayerState.SPIN: "SPIN",
	PlayerState.COUNTER: "COUNTER",
	PlayerState.EXECUTE: "EXECUTE",
	PlayerState.HITSTUN: "HITSTUN",
	PlayerState.DEAD: "DEAD",
}

const ENEMY_LABELS: Dictionary = {
	EnemyState.IDLE: "IDLE",
	EnemyState.APPROACH: "APPROACH",
	EnemyState.WINDUP: "WINDUP",
	EnemyState.ATTACK: "ATTACK",
	EnemyState.RECOVERY: "RECOVERY",
	EnemyState.STUNNED: "STUNNED",
	EnemyState.DEAD: "DEAD",
}

const TRANSITIONS: Dictionary = {
	"IDLE": ["IDLE", "MOVE", "APPROACH", "WINDUP", "ATTACK", "DODGE", "SPIN", "COUNTER", "EXECUTE", "HITSTUN", "STUNNED", "DEAD"],
	"MOVE": ["IDLE", "MOVE", "WINDUP", "ATTACK", "DODGE", "SPIN", "COUNTER", "EXECUTE", "HITSTUN", "DEAD"],
	"APPROACH": ["IDLE", "APPROACH", "WINDUP", "ATTACK", "STUNNED", "DEAD"],
	"WINDUP": ["IDLE", "ATTACK", "RECOVERY", "DODGE", "SPIN", "HITSTUN", "STUNNED", "DEAD"],
	"ATTACK": ["IDLE", "MOVE", "RECOVERY", "DODGE", "SPIN", "HITSTUN", "STUNNED", "DEAD"],
	"RECOVERY": ["IDLE", "MOVE", "APPROACH", "WINDUP", "ATTACK", "DODGE", "SPIN", "COUNTER", "EXECUTE", "HITSTUN", "STUNNED", "DEAD"],
	"DODGE": ["IDLE", "MOVE", "RECOVERY", "COUNTER", "HITSTUN", "DEAD"],
	"SPIN": ["IDLE", "MOVE", "ATTACK", "RECOVERY", "DODGE", "COUNTER", "HITSTUN", "DEAD"],
	"COUNTER": ["IDLE", "MOVE", "ATTACK", "RECOVERY", "DEAD"],
	"EXECUTE": ["IDLE", "MOVE", "RECOVERY", "DEAD"],
	"HITSTUN": ["IDLE", "MOVE", "DODGE", "HITSTUN", "DEAD"],
	"STUNNED": ["IDLE", "APPROACH", "RECOVERY", "STUNNED", "DEAD"],
	"DEAD": [],
}


static func player_label(state: PlayerState) -> String:
	return str(PLAYER_LABELS.get(state, "IDLE"))


static func enemy_label(state: EnemyState) -> String:
	return str(ENEMY_LABELS.get(state, "IDLE"))


static func player_state(h) -> String:
	if h == null:
		return player_label(PlayerState.IDLE)
	if int(h.hp) <= 0:
		return player_label(PlayerState.DEAD)
	var act: String = str(h.action)
	match act:
		"hurt":
			return player_label(PlayerState.HITSTUN)
		"dodge":
			return player_label(PlayerState.DODGE)
		"spin":
			return player_label(PlayerState.SPIN)
		"counter":
			if int(h.age) < int(h.duration):
				return player_label(PlayerState.COUNTER)
			return player_label(PlayerState.ATTACK)
		"execute":
			return player_label(PlayerState.EXECUTE)
		"recover":
			return player_label(PlayerState.RECOVERY)
		"spear", "brawl", "toss":
			if int(h.age) < int(h.duration):
				return player_label(PlayerState.WINDUP)
			return player_label(PlayerState.ATTACK)
		"idle", "":
			var vel: Vector2 = h.velocity
			if vel.length_squared() > 1.0:
				return player_label(PlayerState.MOVE)
			return player_label(PlayerState.IDLE)
		_:
			return player_label(PlayerState.ATTACK)


static func enemy_state(e) -> String:
	if e == null:
		return enemy_label(EnemyState.IDLE)
	if int(e.hp) <= 0:
		return enemy_label(EnemyState.DEAD)
	var mode: String = str(e.mode)
	match mode:
		"approach":
			return enemy_label(EnemyState.APPROACH) if bool(e.moving) else enemy_label(EnemyState.IDLE)
		"windup", "bite", "spit":
			return enemy_label(EnemyState.WINDUP) if int(e.left) > 0 else enemy_label(EnemyState.ATTACK)
		"leap", "rush":
			return enemy_label(EnemyState.ATTACK)
		"recover":
			return enemy_label(EnemyState.RECOVERY)
		"stunned", "stagger", "pinned":
			return enemy_label(EnemyState.STUNNED)
		"parry", "evade", "carrying", "transition":
			return enemy_label(EnemyState.IDLE)
		_:
			return enemy_label(EnemyState.IDLE)


static func can_transition(from_state: String, to_state: String) -> bool:
	var src: String = from_state.to_upper()
	var dst: String = to_state.to_upper()
	if not TRANSITIONS.has(src):
		return false
	var allowed: Array = TRANSITIONS[src]
	return dst in allowed
