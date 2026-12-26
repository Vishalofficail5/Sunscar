extends RefCounted
## Harewarden ally / supporter AI with explicit FSM and data-driven tuning.

enum State {
	IDLE,
	APPROACH,
	WINDUP,
	SLASH,
	RECOVER,
	STAGGER,
}

const STATE_LABELS: Dictionary = {
	State.IDLE: "IDLE",
	State.APPROACH: "APPROACH",
	State.WINDUP: "WINDUP",
	State.SLASH: "SLASH",
	State.RECOVER: "RECOVER",
	State.STAGGER: "STAGGER",
}

const DEFAULT_SPEED: float = 245.0
const DEFAULT_ATTACK_RANGE: float = 185.0
const DEFAULT_LEASH_RANGE: float = 340.0
const DEFAULT_WINDUP_TICKS: int = 26
const DEFAULT_SLASH_TICKS: int = 16
const DEFAULT_RECOVER_TICKS: int = 46
const DEFAULT_STAGGER_TICKS: int = 18
const DEFAULT_DAMAGE: int = 24
const DEFAULT_POISE_DAMAGE: int = 18
const DEFAULT_SIZE: float = 168.0
const DEFAULT_ATLAS: String = "hare_warden"
const DEFAULT_NAME: String = "Harewarden"

const DEFAULT_DT: float = 1.0 / 60.0
const FLANK_RANGE_RATIO: float = 0.85
const FLANK_SIDE_ANGLE: float = 0.45
const PLAYER_CROWD_DIST: float = 150.0
const CROWD_AVOID_BLEND: float = 0.5
const LEASH_SPEED_BOOST: float = 1.25
const LUNGE_SPEED_SCALE: float = 0.45
const MIN_DIR_LEN_SQ: float = 0.0001
const ARRIVE_EPSILON: float = 1.0
const HIT_FLASH_MIN: int = 4

const FRAME_IDLE: int = 0
const FRAME_WINDUP: int = 1
const FRAME_SLASH: int = 2
const FRAME_STAGGER: int = 3

var state: int = State.IDLE
var pos: Vector2 = Vector2.ZERO
var face: Vector2 = Vector2.RIGHT
var timer: int = 0
var frame: int = FRAME_IDLE
var flip: bool = false
var slash_hit: bool = false
var total_damage: int = 0
var atlas: String = DEFAULT_ATLAS
var name: String = DEFAULT_NAME
var cfg: Dictionary = {}


func _init(config: Dictionary, start_pos: Vector2) -> void:
	cfg = {
		"speed": float(config.get("speed", DEFAULT_SPEED)),
		"attack_range": float(config.get("attack_range", DEFAULT_ATTACK_RANGE)),
		"leash_range": float(config.get("leash_range", DEFAULT_LEASH_RANGE)),
		"windup_ticks": maxi(1, int(config.get("windup_ticks", DEFAULT_WINDUP_TICKS))),
		"slash_ticks": maxi(1, int(config.get("slash_ticks", DEFAULT_SLASH_TICKS))),
		"recover_ticks": maxi(1, int(config.get("recover_ticks", DEFAULT_RECOVER_TICKS))),
		"stagger_ticks": maxi(1, int(config.get("stagger_ticks", DEFAULT_STAGGER_TICKS))),
		"damage": maxi(0, int(config.get("damage", DEFAULT_DAMAGE))),
		"poise_damage": maxi(0, int(config.get("poise_damage", DEFAULT_POISE_DAMAGE))),
		"size": float(config.get("size", DEFAULT_SIZE)),
		"atlas": str(config.get("atlas", DEFAULT_ATLAS)),
		"name": str(config.get("name", DEFAULT_NAME)),
	}
	atlas = str(cfg["atlas"])
	name = str(cfg["name"])
	pos = start_pos
	face = Vector2.RIGHT
	flip = false
	state = State.IDLE
	frame = FRAME_IDLE
	timer = 0
	slash_hit = false
	total_damage = 0


func state_label() -> String:
	return str(STATE_LABELS.get(state, "IDLE"))


func stagger() -> void:
	if state == State.STAGGER:
		return
	slash_hit = false
	_enter(State.STAGGER, FRAME_STAGGER, int(cfg["stagger_ticks"]))


func step(h) -> void:
	if not _can_act(h):
		return
	var enemy = h.enemy
	var to_boss: Vector2 = enemy.pos - pos
	var dist_to_boss: float = to_boss.length()
	if to_boss.length_squared() > MIN_DIR_LEN_SQ:
		face = to_boss / dist_to_boss
		flip = face.x < 0.0

	var dt: float = DEFAULT_DT
	var speed: float = float(cfg["speed"])
	var attack_range: float = float(cfg["attack_range"])
	var leash_range: float = float(cfg["leash_range"])

	match state:
		State.IDLE:
			_enter(State.APPROACH, FRAME_IDLE, 0)
		State.APPROACH:
			frame = FRAME_IDLE
			if dist_to_boss <= attack_range:
				slash_hit = false
				_enter(State.WINDUP, FRAME_WINDUP, int(cfg["windup_ticks"]))
				return
			var flank: Vector2 = _flank_target(h, attack_range, leash_range)
			var move_speed: float = speed * LEASH_SPEED_BOOST if dist_to_boss > leash_range else speed
			if pos.distance_to(flank) > ARRIVE_EPSILON:
				_move_toward_point(h, flank, move_speed, dt)
			else:
				_move_toward_point(h, enemy.pos, move_speed, dt)
			if pos.distance_to(enemy.pos) <= attack_range:
				slash_hit = false
				_enter(State.WINDUP, FRAME_WINDUP, int(cfg["windup_ticks"]))
		State.WINDUP:
			frame = FRAME_WINDUP
			timer -= 1
			if timer <= 0:
				slash_hit = false
				_enter(State.SLASH, FRAME_SLASH, int(cfg["slash_ticks"]))
		State.SLASH:
			frame = FRAME_SLASH
			if dist_to_boss > ARRIVE_EPSILON:
				_move_toward_point(h, enemy.pos, speed * LUNGE_SPEED_SCALE, dt)
			var slash_total: int = int(cfg["slash_ticks"])
			var half_ticks: int = maxi(1, slash_total / 2)
			var elapsed: int = slash_total - timer
			if not slash_hit and elapsed < half_ticks and int(enemy.hp) > 0:
				_apply_slash_hit(h)
			timer -= 1
			if timer <= 0:
				_enter(State.RECOVER, FRAME_IDLE, int(cfg["recover_ticks"]))
		State.RECOVER:
			frame = FRAME_IDLE
			timer -= 1
			if timer <= 0:
				_enter(State.APPROACH, FRAME_IDLE, 0)
		State.STAGGER:
			frame = FRAME_STAGGER
			timer -= 1
			if timer <= 0:
				_enter(State.APPROACH, FRAME_IDLE, 0)


func _enter(next_state: int, next_frame: int, duration_ticks: int) -> void:
	state = next_state
	frame = next_frame
	timer = maxi(0, duration_ticks)


func _can_act(h) -> bool:
	if h == null or h.enemy == null:
		return false
	if int(h.enemy.hp) <= 0:
		return false
	return str(h.result).is_empty()


func _flank_target(h, attack_range: float, leash_range: float) -> Vector2:
	var boss_pos: Vector2 = h.enemy.pos
	var desired_dist: float = attack_range * FLANK_RANGE_RATIO
	var player_pos: Vector2 = h.pos
	var boss_to_player: Vector2 = player_pos - boss_pos
	var dir_from_boss: Vector2 = Vector2.LEFT
	if boss_to_player.length_squared() > MIN_DIR_LEN_SQ:
		var player_dist: float = boss_to_player.length()
		var player_dir: Vector2 = boss_to_player / player_dist
		if player_dist <= leash_range:
			# Flank opposite the player around the boss so she never crowds the player.
			dir_from_boss = -player_dir.rotated(FLANK_SIDE_ANGLE)
		else:
			dir_from_boss = (pos - boss_pos).normalized() if (pos - boss_pos).length_squared() > MIN_DIR_LEN_SQ else -player_dir
	else:
		dir_from_boss = -face

	var target: Vector2 = boss_pos + dir_from_boss * desired_dist
	if target.distance_to(player_pos) < PLAYER_CROWD_DIST and boss_to_player.length_squared() > MIN_DIR_LEN_SQ:
		var away: Vector2 = -(boss_to_player.normalized()).orthogonal()
		target = boss_pos + (dir_from_boss + away * CROWD_AVOID_BLEND).normalized() * desired_dist
	if h.has_method("constrain"):
		target = h.constrain(target)
	return target


func _move_toward_point(h, dest: Vector2, move_speed: float, dt: float) -> void:
	var next_pos: Vector2 = pos.move_toward(dest, move_speed * dt)
	if h.has_method("constrain"):
		next_pos = h.constrain(next_pos)
	pos = next_pos


func _apply_slash_hit(h) -> void:
	slash_hit = true
	var enemy = h.enemy
	var damage: int = int(cfg["damage"])
	var lost: int = mini(damage, int(enemy.hp))
	enemy.hp = maxi(0, int(enemy.hp) - lost)
	h.dealt = int(h.dealt) + lost
	h.score = int(h.score) + lost
	enemy.flash = maxi(int(enemy.flash), HIT_FLASH_MIN)
	total_damage += lost
	if lost > 0 and h.has_method("emit_dmg"):
		h.emit_dmg(enemy.pos, lost, "ally", name)
	var poise_damage: int = int(cfg["poise_damage"])
	if poise_damage > 0 and int(enemy.poise) > 0:
		enemy.poise = maxi(0, int(enemy.poise) - poise_damage)
	if h.has_method("mark"):
		h.mark("ally_hit", enemy.pos)
