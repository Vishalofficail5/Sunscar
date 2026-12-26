extends RefCounted
## Toggleable debug HUD (F3): hurtboxes, active attack arcs, AI ranges, velocities and FSM states.

const FSM = preload("res://simulation/fsm.gd")

static func render(c, h) -> void:
	if c == null or h == null:
		return
	var font: Font = ThemeDB.fallback_font
	var proj: float = float(c.projection)
	var p: Vector2 = c.screen(h.pos)
	var body_r: float = float(h.player.get("body", 28.0))
	var act: String = str(h.action)
	var p_age: int = int(h.age)
	var p_state: String = FSM.player_state(h)
	var invuln_ticks: int = int(h.player.get("invulnerable", 12))
	var iframed: bool = (
		int(h.grace) > 0
		or (act == "dodge" and p_age < invuln_ticks)
		or act == "execute"
		or act == "counter"
	)
	var hurt_col: Color = Color("ffffff") if iframed else Color("4dffb0")

	# Player hurtbox
	c.draw_set_transform(p, 0.0, Vector2(1.0, proj))
	c.draw_arc(Vector2.ZERO, body_r, 0.0, TAU, 28, hurt_col, 2.0, true)
	c.draw_set_transform(Vector2.ZERO)

	# Player velocity vector
	var vel: Vector2 = h.velocity
	c.draw_line(p, p + Vector2(vel.x, vel.y * proj) * 0.15, Color("6be0ff"), 2.0, true)

	# Active attack hitbox arc / reach
	if act in ["spear", "counter", "spin", "brawl"]:
		var move_data: Dictionary = h.last_move
		var reach: float = float(move_data.get("reach", 120.0))
		var arc_deg: float = float(move_data.get("arc", 360.0 if act == "spin" else 90.0))
		var half: float = deg_to_rad(arc_deg) * 0.5
		var base: float = h.locked.angle()
		var arc_col: Color = Color("ffbb44cc") if p_state == "WINDUP" else Color("ff5a5a")
		c.draw_set_transform(p, 0.0, Vector2(1.0, proj))
		c.draw_arc(Vector2.ZERO, reach, base - half, base + half, 24, arc_col, 2.5, true)
		if arc_deg < 359.0:
			c.draw_line(Vector2.ZERO, Vector2.from_angle(base - half) * reach, arc_col, 1.5, true)
			c.draw_line(Vector2.ZERO, Vector2.from_angle(base + half) * reach, arc_col, 1.5, true)
		c.draw_set_transform(Vector2.ZERO)

	# Player FSM label + tick timer
	var p_label: String = "%s (t:%d)" % [p_state, p_age]
	c.draw_string(font, p + Vector2(-42.0, -92.0), p_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("aaffdd"))

	# Live enemies: hurtboxes, path AI vision/aggro range, FSM state + timer
	var has_path: bool = h.data.has("path")
	var detect_r: float = float(h.data["path"].get("detect", 460.0)) if has_path else 0.0
	for e in h.foes:
		if e == null or int(e.hp) <= 0:
			continue
		var ep: Vector2 = c.screen(e.pos)
		var er: float = float(e.cfg.get("body", 48.0))
		c.draw_set_transform(ep, 0.0, Vector2(1.0, proj))
		c.draw_arc(Vector2.ZERO, er, 0.0, TAU, 32, Color("ff9944"), 2.0, true)
		if has_path:
			c.draw_arc(Vector2.ZERO, detect_r, 0.0, TAU, 48, Color("ffd66a55"), 1.5, true)
		c.draw_set_transform(Vector2.ZERO)
		var e_name: String = str(e.cfg.get("name", "Enemy"))
		var e_state: String = FSM.enemy_state(e)
		var e_label: String = "%s %s (t:%d)" % [e_name, e_state, int(e.left)]
		c.draw_string(font, ep + Vector2(-56.0, -110.0), e_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffd66a"))
