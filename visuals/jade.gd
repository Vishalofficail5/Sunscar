extends RefCounted
## Four ornaments baked once. Anchors use the 313px Stonehorn source cells.
const INK := Color("20142c")
const BRASS := Color("d58036")
const GOLD := Color("ffcd73")
const IVORY := Color("fff4cc")
const JADE := Color("249b90")
const DARK := Color("13344a")
const ICE := Color("a4ffe2")
const HEAD := [Vector2(206,105),Vector2(199,112),Vector2(204,110),Vector2(189,83)]
const FLANK := [Vector2(135,163),Vector2(141,160),Vector2(134,159),Vector2(125,143)]
const TAIL := [Vector2(27,169),Vector2(25,148),Vector2(24,152),Vector2(22,148)]
var texture: Texture2D

func cache(c) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(1024,512)
	page.disable_3d = true
	page.transparent_bg = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(bake.bind(painter))
	page.add_child(painter)
	c.add_child(page)
	texture = page.get_texture()

func facet(c,origin: Vector2,axis: Vector2,w: float) -> void:
	var side := axis.normalized().orthogonal()*w
	var tip := origin+axis
	var foot := origin-axis*0.22
	var l := origin+side
	var r := origin-side
	c.draw_colored_polygon(PackedVector2Array([l,tip,r,foot]),DARK)
	c.draw_colored_polygon(PackedVector2Array([l,tip,foot]),JADE)
	c.draw_polyline(PackedVector2Array([l,tip,r,foot,l]),INK,5,true)
	c.draw_polyline(PackedVector2Array([l,tip,r,foot,l]),GOLD,2,true)
	c.draw_line(origin,tip,ICE,1.6,true)

func disc(c,r: float) -> void:
	for layer in [[1.0,INK],[0.92,GOLD],[0.82,BRASS],[0.72,DARK],[0.52,JADE]]:
		c.draw_circle(Vector2.ZERO,r*layer[0],layer[1])
	for j in 10:
		c.draw_circle(Vector2.from_angle(j*TAU/10)*r*0.82,r*0.058,INK)
	facet(c,Vector2(0,5),Vector2(0,-r*0.69),r*0.24)

func bake(c) -> void:
	c.draw_set_transform(Vector2(256,256),0,Vector2.ONE*2)
	for i in range(-4,5):
		var ray := Vector2.UP.rotated(i*0.37-0.1)
		facet(c,ray*48,ray*(67 if i%2==0 else 43),15)
		c.draw_circle(ray*66,3,IVORY)
	c.draw_set_transform(Vector2(640,128),0,Vector2.ONE*2)
	for i in range(3,-1,-1):
		var p := Vector2(-i*10,-i*9)
		facet(c,p,Vector2(-12,30),14)
	disc(c,28)
	c.draw_set_transform(Vector2(896,128),0,Vector2.ONE*2)
	for i in 6:
		facet(c,Vector2.ZERO,Vector2.from_angle(i*TAU/6)*34,7)
	disc(c,19)
	c.draw_set_transform(Vector2(640,384),0,Vector2.ONE*2)
	for j in 3:
		var v := Vector2.RIGHT.rotated(-0.6+j*0.27)
		facet(c,v*22,v*24,7)
	disc(c,13)
	c.draw_set_transform(Vector2(896,384),0,Vector2.ONE*2)
	for side in [-1,1]:
		c.draw_polyline(PackedVector2Array([Vector2(side*12,0),Vector2(side*24,6),Vector2(side*36,27)]),INK,9,true)
		c.draw_polyline(PackedVector2Array([Vector2(side*12,0),Vector2(side*24,6),Vector2(side*36,27)]),BRASS,5,true)
		facet(c,Vector2(side*36,27),Vector2(side*5,17),6)
	disc(c,17)
	c.draw_set_transform(Vector2.ZERO)

func stamp(c,p: Vector2,x: int,y: int,tint := Color.WHITE) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*64,Vector2.ONE*128),Rect2(x,y,256,256),tint)

func crest(c,col: int,death: float) -> void:
	var p: Vector2 = HEAD[col]
	var tint := Color.WHITE if c.h.enemy.apex.phase < 2 else Color("ffb585")
	tint.a = 1.0-death
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*128,Vector2.ONE*256),Rect2(0,0,512,512),tint)

func regalia(c,col: int) -> void:
	var b = c.h.enemy.apex
	stamp(c,HEAD[col],768,256)
	if b.parts.horn:
		stamp(c,HEAD[col]+Vector2(20,30),512,256)
	if b.parts.tail:
		stamp(c,TAIL[col],768,0)
	if b.parts.plate:
		stamp(c,FLANK[col],512,0)

func quake(c,h) -> void:
	var e = h.enemy
	var charge: float = float(e.left)/e.windup()
	var p: Vector2 = c.screen(h.pos)
	var impact: bool = e.left <= h.player.parry
	var line := ICE if impact else IVORY
	c.draw_set_transform(p,0,Vector2(1,c.projection))
	var r := 55+charge*257
	c.draw_circle(Vector2.ZERO,55,Color("17404199"))
	for radius in [55.0,r]:
		c.draw_arc(Vector2.ZERO,radius,0,TAU,72,INK,10,true)
		c.draw_arc(Vector2.ZERO,radius,0,TAU,72,line,5,true)
	for j in 12:
		var axis := Vector2.from_angle(j*TAU/12)
		var tip := axis*(r+6)
		var side := axis.orthogonal()*11
		c.draw_colored_polygon(PackedVector2Array([tip,tip+axis*23+side,tip+axis*23-side]),JADE if impact else BRASS)
	c.draw_set_transform(Vector2.ZERO)
