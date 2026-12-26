extends RefCounted
const W = preload("res://ui/widgets.gd")
func draw(c,p: Vector2,e) -> void:
	var ink := Color("281328")
	var gold := W.GOLD if e.mode!="bite" else Color("ff663e")
	c.draw_set_transform(p)
	c.draw_circle(Vector2.ZERO,33,Color("38162890"))
	for x in [-18,18]:
		c.draw_line(Vector2(x,0),Vector2(x,-151),ink,40)
		c.draw_line(Vector2(x,0),Vector2(x,-151),Color("86402b"),30)
		c.draw_line(Vector2(x-7,-5),Vector2(x-7,-151),Color("bc6435"),6)
	for y in [-22,-36,-81,-95]:
		c.draw_line(Vector2(-39,y-3),Vector2(39,y+3),ink,13)
		c.draw_line(Vector2(-38,y-3),Vector2(38,y+3),W.SEA,7)
	for side in [-1,1]:
		var spike := PackedVector2Array([Vector2(side*32,-108),Vector2(side*73,-188),Vector2(side*23,-150)])
		c.draw_colored_polygon(spike,W.BONE)
		c.draw_polyline(spike,ink,5,true)
	W.Ornament.plaque(c,Rect2(-53,-170,106,87),ink,gold,24)
	W.crest(c,Vector2(0,-126),37,gold)
	c.draw_set_transform(Vector2.ZERO)
