extends Node2D
## The same ground coordinates drive warning footprints and hit resolution.
const Hunt = preload("res://simulation/hunt.gd")
const BONE := Color("fff1bf")
const TEAL := Color("5bf0cc")
const INK := Color("352030")
var contrast := false
var signs := true
var debug_enabled := false
const DebugOverlay = preload("res://visuals/debug_overlay.gd")
const DamageNumbers = preload("res://visuals/damage_numbers.gd")
var damage_popups: DamageNumbers
const AllyView = preload("res://visuals/ally.gd")
const BoonsView = preload("res://visuals/boons.gd")
var signals := preload("res://visuals/signals.gd").new()
var intro := 0
var ghost := Vector2.ZERO
var totem := preload("res://visuals/totem.gd").new()
var apex_art := preload("res://visuals/eclipse.gd").new()
var hazards: Texture2D
var field := preload("res://visuals/battlefield.gd").new()
var encounters := preload("res://visuals/events.gd").new()
var regions := preload("res://visuals/regions.gd").new()
var gear := preload("res://visuals/gear.gd").new()
var weapon := preload("res://visuals/spear.gd").new()
var art: Dictionary
var projection: float
var h: Hunt

var pass_art := preload("res://visuals/pass.gd").new()
var camera := preload("res://visuals/framing.gd").new()
var air := preload("res://visuals/atmosphere.gd").new()
var cfg: Dictionary
var menu := true
var hunter_first := false
const Training = preload("res://simulation/training.gd")
var course: Training
var hero: Motion
var rival: Motion
var pack := preload("res://visuals/pack.gd").new()
var fx: Impacts
const Motion = preload("res://visuals/motion.gd")
const Impacts = preload("res://visuals/impacts.gd")

func setup(resources: Dictionary, arena: Dictionary, visual: Dictionary, pit_radius: float) -> void:
	cfg = visual
	air.setup(resources, cfg.stage)
	art = resources
	projection = arena.projection
	hazards = field.cache(self,pit_radius)
	apex_art.cache(self)
	damage_popups = DamageNumbers.new(visual.get("damage_numbers", {}))

func screen(point: Vector2) -> Vector2:
	return Vector2(point.x, 450 + point.y * projection)

func ground_mouse() -> Vector2:
	var point := get_local_mouse_position()
	return Vector2(point.x, (point.y - 450) / projection)

func ground_at(canvas_point: Vector2) -> Vector2:
	var p := to_local(canvas_point)
	return Vector2(p.x,(p.y-450)/projection)

func present(hunt: Hunt, in_menu: bool) -> void:
	if h != hunt:
		regions.prepare(self,hunt)
		camera = preload("res://visuals/framing.gd").new()
		hero = Motion.new(false,cfg,projection)
		rival = Motion.new(true,cfg,projection)
		pack.tracks.clear()
		fx = Impacts.new(cfg.motion)
		field = preload("res://visuals/battlefield.gd").new()
		if damage_popups:
			damage_popups.clear()
	h = hunt
	menu = in_menu
	air.t += 1.0/60.0
	hunter_first = h.enemy.pos.y > h.pos.y
	if menu:
		scale = Vector2.ONE
		position = Vector2.ZERO
	else:
		hero.sample(h,screen(h.pos))
		if h.ecology:
			pack.sample(self)
			rival = pack.tracks[h.enemy]
		else:
			rival.sample(h,screen(h.enemy.pos))
		if air.quiet:
			hero.tint = Color.WHITE.lerp(hero.tint,0.18) if hero.state=="hurt" else hero.tint
			for actor in h.foes:
				if actor.flash>0:
					var track = pack.tracks.get(actor) if h.ecology else rival
					if track:
						track.tint = Color.WHITE
		fx.quality = air.quality
		fx.quiet = air.quiet
		fx.advance(self,h,hero,rival)
		field.advance(self,h,hero,rival)
		if damage_popups and intro == 0:
			damage_popups.step(1.0 / 60.0)
		camera.update(h,screen(h.pos),screen(h.enemy.pos),cfg.camera)
		scale = Vector2.ONE * camera.zoom()
		position = camera.origin
		if h.ecology:
			scale = Vector2.ONE
			position = Vector2.ZERO
		if h.data.has("path"):
			var p: Dictionary = h.data.path
			scale = Vector2.ONE*p.zoom
			position = h.pair(p.camera)-screen(h.pos)*scale
		if intro > 0:
			var progress := 1.0-float(intro)/float(h.enemy.cfg.intro)
			var z := lerpf(1.43,camera.zoom(),smoothstep(0.42,1,progress))
			scale = Vector2.ONE*z
			var focus := screen(h.enemy.pos)-Vector2(0,118)
			var close := (Vector2(845,375)-focus*z).clamp(Vector2(1600,900)*(1-z),Vector2.ZERO)
			position = close.lerp(camera.origin,smoothstep(0.43,1,progress))
	queue_redraw()

func _draw() -> void:
	if not h:
		return
	var tint := Color.WHITE
	if h.enemy.apex:
		var b = h.enemy.apex
		tint = Color(b.cfg.phases[b.phase].tint)
		if h.enemy.mode == "transition":
			tint = Color(b.cfg.phases[b.phase-1].tint).lerp(tint,1-float(h.enemy.left)/b.cfg.transition)
		if intro:
			tint *= Color("bd93a1")
	if h.data.has("path"):
		pass_art.ground(self)
	elif h.terrain and not menu:
		var b := h.terrain.region
		draw_texture_rect(art[b.art],Rect2(0,0,1600,900),false,tint*Color(b.tint))
		regions.backdrop(self,b)
		regions.ground(self,h)
	else:
		draw_texture_rect(art.arena, Rect2(-10, -6, 1620, 912), false,tint)
		air.ground(self)
	if menu:
		frontispiece()
		air.foreground(self,Vector2.ZERO,[],true)
		return
	var covered := [screen(h.pos),screen(h.enemy.pos)]
	if h.enemy.mode == "bite":
		covered.append(screen(h.enemy.target))
	if h.enemy.shot:
		covered.append(screen(h.enemy.orb))
	field.ground(self,h)
	if h.challenge:
		encounters.ground(self,h)
	gear.ground(self,h)
	if h.enemy.apex:
		apex_art.ground(self,h)
	if ghost!=Vector2.ZERO and not h.result:
		var echo := screen(ghost)
		cell(0,1,echo,ghost.x>h.enemy.pos.x,cfg.cast.hunter_size,Color("71f9ff68"))
		draw_arc(echo,23,0,TAU,18,Color("93fffac0"),2)
	shadow(hero.row,hero.col,screen(h.pos),hero.flip,cfg.cast.hunter_size)
	if h.ecology:
		pack.ground(self,covered)
	else:
		if not h.data.get("dojo",false):
			shadow(rival.row,rival.col,screen(h.enemy.pos),rival.flip,h.enemy.cfg.size)
	fx.draw_ground(self)
	if h.boons:
		BoonsView.draw_world_fx(self,h.boons)
	if h.ally:
		AllyView.draw_shadow(self,h.ally)
	if not h.result and not h.ecology:
		warning(h.enemy)
	if contrast and not h.result:
		signals.ground(self,h)
	if course and course.lesson.id == "stone" and course.next < 0:
		var center := screen(course.stone)
		var p := center + Vector2.UP*(25 if course.thrown else 7)
		air.haze(self,center,Vector2(25,10),Color("542d21bd"))
		air.haze(self,p,Vector2(36,36),Color("ff7624cc"))
		draw_circle(p,14,INK)
		draw_circle(p,11,Color("ef5927"))
		draw_polyline(PackedVector2Array([p+Vector2(-6,-8),p+Vector2(3,-3),p+Vector2(-2,4),p+Vector2(5,9)]),BONE,3,true)
	if h.challenge:
		encounters.crossing(self,h,false)
	if h.ecology:
		pack.draw(self)
	elif hunter_first:
		hunter()
		beast()
	else:
		beast()
		hunter()
	if h.ally:
		AllyView.draw(self,h.ally)
	if h.challenge:
		encounters.crossing(self,h,true)
	if signs and not h.result and not intro:
		signals.notices(self,h)
	field.loose_spear(self,h)
	gear.airborne(self,h)
	fx.draw_air(self)
	if h.enemy.apex and h.enemy.apex.disc and not h.result:
		apex_art.crescent.air(self,h)
	if h.enemy.apex and h.enemy.apex.rod and not h.result:
		apex_art.thunder.arc(self,h)
	for actor in h.foes:
		if actor.shot:
			projectile(actor)
	if not h.data.has("path") and (not h.terrain or h.terrain.region.art in ["arena","canopy","tangle"]):
		air.foreground(self,camera.origin,covered,false)
	if damage_popups:
		damage_popups.draw(self)
	if debug_enabled:
		DebugOverlay.render(self,h)
	if h.target_locked and not h.result and h.enemy.hp > 0 and not h.enemy.buried():
		var center := screen(h.enemy.pos) + Vector2(0,-74)
		if h.enemy.mode == "leap":
			center.y -= h.enemy.lift()
		for side in [-1.0,1.0]:
			var p := center+Vector2((maxf(142,h.enemy.cfg.size*0.56) if h.enemy.apex else 91)*side,0)
			var bracket := PackedVector2Array([p+Vector2(side*11,-12),p,p+Vector2(side*11,12)])
			draw_polyline(bracket,INK,8,true)
			draw_polyline(bracket,TEAL,4,true)

func frontispiece() -> void:
	var actor := Vector2(812 if h.ecology else 852,695)
	var rival := Vector2(1334,610)
	var preview_size: float = h.enemy.cfg.get("preview_size",460)
	air.haze(self,Vector2(1090,471),Vector2(570,400),Color(1,0.86,0.46,0.40))
	if not h.ecology:
		shadow(h.enemy.cfg.pose,3,rival,true,preview_size)
	shadow(1,0,actor,false,385)
	if h.ecology:
		pack.preview(self)
	elif h.enemy.apex:
		apex_art.sun(self,rival,preview_size,3,true,0,0)
		cell(h.enemy.cfg.pose,3,rival,true,preview_size,Color(h.enemy.cfg.get("tint","c4d7ff")))
		apex_art.gear(self,rival,preview_size,3,true,0)
	else:
		cell(h.enemy.cfg.pose,3,rival,true,460,Color.WHITE)
	cell(1,0,actor,false,385,Color.WHITE)
	if h.kit.ability.kind == "pin":
		weapon.showcase(self,actor,385)
	else:
		gear.preview(self,actor,385)

func warning(e: Hunt.Predator) -> void:
	if e.mode not in ["bite", "spit"]:
		return
	var progress := 1.0 - float(e.left) / e.windup()
	if e.mode == "bite":
		var radius := float(e.cfg.bite_radius)
		draw_set_transform(screen(e.target), 0, Vector2(1, projection))
		draw_circle(Vector2.ZERO, radius, Color(0.64,0.09,0.025,0.17 + progress * 0.25))
		draw_arc(Vector2.ZERO, radius - 3, 0, TAU, 72, Color("70262a"), 6, true)
		draw_arc(Vector2.ZERO, radius - 2, 0, TAU, 72, BONE, 2.4, true)
		draw_arc(Vector2.ZERO, maxf(1, radius * progress - 4), 0, TAU, 72, BONE, 4, true)
		for i in 12:
			var ray := Vector2.from_angle(TAU * i / 12)
			var a := ray * (radius - 6)
			var b := ray * (radius - 18 - 12 * progress)
			draw_polyline(PackedVector2Array([a, b + ray.orthogonal() * 6, b - ray * 8]), Color("8c3a22"), 3, true)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_set_transform(screen(e.pos),0,Vector2(1,projection))
		for side in [-1,1]:
			var edge: Vector2 = e.face.orthogonal() * float(e.cfg.shot_radius) * side
			draw_line(edge,edge+e.face*1900,Color("60332289"),4,true)
			draw_line(edge,edge+e.face*1900,Color("fff6bfad"),1.8,true)
		for i in 21:
			var point := e.face * (40 + i*78 + fposmod(progress*156,78))
			var across := e.face.orthogonal() * 10
			var mark := PackedVector2Array([point-across,point+e.face*12,point+across])
			draw_polyline(mark,Color("54301da3"),5,true)
			draw_polyline(mark,BONE,2,true)
		draw_set_transform(Vector2.ZERO)

func projectile(e: Hunt.Predator) -> void:
	var color := TEAL if e.returned else Color("e4f768")
	draw_set_transform(screen(e.orb), 0, Vector2(1, projection))
	draw_circle(Vector2.ZERO, e.cfg.shot_radius, Color(0.20,0.10,0.1,0.45))
	draw_arc(Vector2.ZERO, e.cfg.shot_radius - 1, 0, TAU, 32, color, 2, true)
	for i in range(4, 0, -1):
		draw_circle(-e.direction * i * 10, 14 - i * 2, Color(color, 0.57))
	draw_set_transform(Vector2.ZERO)
	var p := screen(e.orb)
	draw_circle(p, 16, INK)
	draw_circle(p, 13, color)
	draw_circle(p - Vector2(3,4), 7, Color.WHITE)

func shadow(row: int, col: int, foot: Vector2, flip: bool, size: float) -> void:
	air.haze(self,foot,Vector2(size*0.54,size*0.144),Color("4a1f24aa"))
	cell(row,col,foot,flip,size,Color(0.13,0.04,0.12,0.25),true)

func sheet(row: int) -> Texture2D:
	if h and h.enemy.cfg.has("atlas") and row == h.enemy.cfg.pose:
		return art[h.enemy.cfg.atlas]
	return art.cast if row < 5 else art.rivals

func atlas_row(row: int) -> int:
	return 0 if sheet(row).get_height() == 314 else row%5

func cell(row: int, column: int, foot: Vector2, flip: bool, size: float, tint: Color, cast_shadow := false) -> void:
	var region := Rect2(Vector2(column,atlas_row(row))*314,Vector2(313,313))
	var axis := Vector2(-0.39,-0.31) if cast_shadow else Vector2.DOWN
	draw_set_transform_matrix(Transform2D(Vector2.LEFT if flip else Vector2.RIGHT,axis,foot))
	var bottom: float = cfg.cast.anchors[row][column] * size / 313.0
	draw_texture_rect_region(sheet(row), Rect2(-size * 0.5, -bottom, size, size), region, tint, false, true)
	draw_set_transform(Vector2.ZERO)

func body(track: Motion, foot: Vector2, size: float) -> void:
	# Render the upper pose at the simulated root. The lower strip joins its
	# moving knee line to the fixed support point, without moving the hitbox.
	var side := Vector2.LEFT if track.flip else Vector2.RIGHT
	var up := Vector2.UP.rotated(track.lean)
	var base: float = cfg.cast.anchors[track.row][track.col]
	var leg := floorf(base*0.32)
	var top := Vector2(track.col,atlas_row(track.row))*314
	var factor := size/313.0
	var knee := foot + up*leg*factor
	var axis := (track.planted-knee)/(leg*factor)
	var cut := base-leg
	draw_set_transform_matrix(Transform2D(side.rotated(track.lean),-up,foot))
	upper(track,top,cut,base,factor,size)
	draw_set_transform_matrix(Transform2D(side.rotated(track.lean),axis,knee))
	draw_texture_rect_region(sheet(track.row),Rect2(-size*0.5,0,size,(313-cut)*factor),
		Rect2(top+Vector2(0,cut),Vector2(313,313-cut)),track.tint,false,true)
	draw_set_transform(Vector2.ZERO)

# The original tail and scarf ends are isolated from the rest of the silhouette.
# Their attachment stays fixed while the free end trails the body's motion.
func upper(track: Motion, top: Vector2, cut: float, base: float, k: float, size: float) -> void:
	var corner := Vector2(-size*0.5,-base*k)
	if track.beast and h and h.enemy and h.enemy.cfg.get("art","") == "none":
		draw_texture_rect_region(sheet(track.row),Rect2(corner,Vector2(size,cut*k)),
			Rect2(top,Vector2(313,cut)),track.tint,false,true)
		return
	var span := 65.0 if track.beast else 68.0
	var height := 116.0 if track.beast else 146.0
	var hinge := corner+Vector2(span,0)*k
	var a := corner+Vector2(0,track.flutter)
	var vertices := PackedVector2Array([a,hinge,hinge+Vector2(0,height*k),a+Vector2(0,height*k)])
	var atlas_size: Vector2 = sheet(track.row).get_size()
	var uv := PackedVector2Array([top/atlas_size,(top+Vector2(span,0))/atlas_size,
		(top+Vector2(span,height))/atlas_size,(top+Vector2(0,height))/atlas_size])
	draw_colored_polygon(vertices,track.tint,uv,sheet(track.row))
	draw_texture_rect_region(sheet(track.row),Rect2(hinge,Vector2(size-span*k,height*k)),
		Rect2(top+Vector2(span,0),Vector2(313-span,height)),track.tint,false,true)
	draw_texture_rect_region(sheet(track.row),Rect2(corner+Vector2(0,height*k),Vector2(size,(cut-height)*k)),
		Rect2(top+Vector2(0,height),Vector2(313,cut-height)),track.tint,false,true)

func beast() -> void:
	if h.data.get("dojo",false):
		totem.draw(self,screen(h.enemy.pos),h.enemy)
		return
	draw_beast(h.enemy,rival)

func draw_beast(e: Hunt.Predator, track: Motion) -> void:
	var foot := screen(e.pos)
	if e.mode == "leap":
		foot.y -= e.lift()
		track.planted = foot
	if track.state == "anticipation":
		var fraction := 1.0-float(e.left)/e.windup()
		var mouth := foot + Vector2(-53 if track.flip else 53,-86)
		air.haze(self,mouth,Vector2(63,55),Color(1,0.53,0.12,fraction*0.68))
		if e.mode == "spit":
			draw_circle(mouth,3+9*fraction, Color("e4f768"))
	var death := 0.0
	if e.apex:
		if e.hp <= 0:
			death = smoothstep(0,e.cfg.death,track.state_age)
		apex_art.sun(self,foot,e.cfg.size,track.col,track.flip,track.lean,death)
	body(track,foot,e.cfg.size)
	if e.apex and death < 0.65:
		apex_art.gear(self,foot,e.cfg.size,track.col,track.flip,track.lean,death)

func hunter() -> void:
	var foot := screen(h.pos)
	var facing := hero.facing
	draw_set_transform(foot, 0, Vector2(1, projection))
	draw_arc(Vector2.ZERO, 37, 0.16, PI-0.16, 32, INK, 5, true)
	draw_arc(Vector2.ZERO, 37, 0.16, PI-0.16, 32, TEAL, 2.5, true)
	var point := facing * 48
	draw_colored_polygon(PackedVector2Array([point + facing * 9, point + facing.orthogonal() * 6, point - facing.orthogonal() * 6]), INK)
	if h.action == "spin" and h.age < h.player.parry:
		draw_arc(Vector2.ZERO, 65, 0, TAU, 56, TEAL, 5, true)
	draw_set_transform(Vector2.ZERO)
	if h.advanced.weapon != "held":
		body(hero,foot,cfg.cast.hunter_size)
		return
	if hero.charged:
		air.haze(self,hero.tip,Vector2(39,39),Color("ffe595b8"))
	if h.kit.ability.kind != "pin":
		gear.armed(self,hero,foot)
		if h.boons:
			BoonsView.draw_weapon_aura(self,hero,h.boons)
		return
	weapon.place(hero.grip,hero.tip,178)
	weapon.behind(self,hero.tint)
	body(hero,foot,cfg.cast.hunter_size)
	weapon.front(self,hero.tint)
	if h.boons:
		BoonsView.draw_weapon_aura(self,hero,h.boons)
	weapon.fingers(self,hero.grip,hero.row,hero.col,cfg.cast.grips[hero.row][hero.col],
		cfg.cast.hunter_size,hero.lean,hero.flip,hero.tint)
	if hero.row == 1 and hero.col == 0 and h.action == "idle":
		var hand: Array = cfg.cast.forward_hand
		var local := Vector2(hand[0]-156.5,hand[1]-cfg.cast.anchors[1][0])
		if hero.flip:
			local.x *= -1
		var support: Vector2 = foot+local.rotated(hero.lean)*cfg.cast.hunter_size/313.0
		if Geometry2D.get_closest_point_to_segment(support,hero.grip,hero.tip).distance_to(support) < 5:
			weapon.fingers(self,support,1,0,hand,cfg.cast.hunter_size,hero.lean,hero.flip,hero.tint)
