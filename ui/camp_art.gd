extends RefCounted
const W = preload("res://ui/widgets.gd")
const INK := Color("201522")
const MID := Color("6a3132")
const FIRE := Color("ff8c32")
const SUN := Color("ffdc80")

func poly(c,points: Array,ink: Color) -> void:
	var arr := PackedVector2Array()
	for p in points:
		arr.append(Vector2(p[0],p[1]))
	c.draw_colored_polygon(arr,ink)

func landscape(c) -> void:
	c.draw_set_transform(Vector2(72,221))
	c.draw_texture_rect(c.art.camp_bg,Rect2(0,0,638,404),false)
	c.draw_texture_rect(c.art.falloff,Rect2(190,155,270,220),false,Color("ff7a2038"))
	for i in 12:
		c.draw_circle(Vector2(325+sin(i*17)*36,270-i*8),1+i%2,SUN)
	c.draw_set_transform(Vector2.ZERO)

func skull(c,p: Vector2,tint: Color) -> void:
	c.draw_set_transform(p)
	for s in [-1,1]:
		poly(c,[[s*12,-3],[s*38,-32],[s*28,-4],[s*13,10]],tint)
	poly(c,[[-23,-7],[0,-28],[23,-7],[13,10],[9,28],[-9,28],[-13,10]],tint)
	for s in [-1,1]:
		c.draw_circle(Vector2(s*10,-3),6,INK)
		c.draw_line(Vector2(s*4,6),Vector2(s*3,18),INK,3)
	c.draw_set_transform(Vector2.ZERO)
