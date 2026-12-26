extends Control
const W = preload("res://ui/widgets.gd")
var h
var art: Dictionary
var start := false

func _draw() -> void:
	if not h:
		return
	W.Ornament.plaque(self,Rect2(31,794,283,83),Color("1d1520ed"),W.GOLD)
	W.crest(self,Vector2(78,835),32,W.GOLD)
	W.Ornament.plaque(self,Rect2(686,802,228,75),Color("231522ef"),W.GOLD)
	for i in 3:
		var p := Vector2(1264+i*118,814)
		var ratio := 1.0
		var accent := W.GOLD
		match i:
			0:
				accent = W.SEA
				ratio = 1.0 - h.dodge_cd / h.player.dodge_cooldown
			1:
				if h.action == "spear":
					ratio = minf(1.0, h.age / h.spear.charge_ticks)
				elif h.action == "recover":
					ratio = float(h.age) / h.duration
			2:
				ratio = 1.0 - h.spin_cd / h.player.spin_cooldown
				accent = W.SEA
		draw_circle(p,36,W.DARK)
		draw_arc(p,34,0,TAU,56,Color("7a5236"),2,true)
		if ratio > 0:
			draw_arc(p,31,-PI/2,TAU*ratio-PI/2,56,accent,3,true)
		if ratio >= 1 or i == 1:
			if i == 1 and h.advanced.weapon != "held":
				draw_circle(p,10,accent)
				for j in 4:
					draw_circle(p+Vector2(j*6-9,-10),3.6,accent)
			elif i == 1 and h.kit.weapon and h.kit.weapon.id != "spear":
				draw_set_transform(p,-0.73)
				var icon: Texture2D = art[h.kit.weapon.art]
				if h.kit.weapon.id == "twins":
					draw_texture_rect(icon,Rect2(-21,-3,45,15),false)
				draw_texture_rect(icon,Rect2(-24,-10,49,17),false)
				draw_set_transform(Vector2.ZERO)
			else:
				glyph(i,p,accent)
		if i == 1:
			for j in 3:
				draw_circle(p+Vector2((j-1)*10,23),3,W.BONE if j<h.combo else Color("78533d"))
	if not start:
		W.Ornament.plaque(self,Rect2(500,690,600,54), Color("211620e5"),Color("c98c4b"))

func glyph(i: int, p: Vector2, ink: Color) -> void:
	match i:
		0:
			for s in [-6,5]:
				draw_polyline(PackedVector2Array([p+Vector2(s-6,-12),p+Vector2(s+5,0),p+Vector2(s-6,12)]),ink,4,true)
		1:
			draw_line(p+Vector2(-14,14),p+Vector2(10,-10),ink,3,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(15,-16),p+Vector2(11,-1),p+Vector2(1,-10)]),ink)
			draw_line(p+Vector2(-6,0),p+Vector2(0,6),ink,3,true)
		2:
			draw_arc(p,15,-2.6,2.4,32,ink,3,true)
			draw_arc(p,8,0,4.8,24,ink,2,true)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-18,5),p+Vector2(-15,16),p+Vector2(-5,11)]),ink)
