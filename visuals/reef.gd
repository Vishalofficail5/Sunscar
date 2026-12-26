extends RefCounted
## Coral fork, scallop shell and fin share a single cached page.
const INK := Color("221529")
const CORAL := Color("ce3746")
const ROSE := Color("ef9579")
const BONE := Color("fff4cb")
const JADE := Color("65ffcf")
const HEAD := [Vector2(200,93),Vector2(199,104),Vector2(194,105),Vector2(189,71)]
const SIDE := [Vector2(127,119),Vector2(124,123),Vector2(123,120),Vector2(117,103)]
const TIP := [Vector2(37,167),Vector2(43,135),Vector2(41,138),Vector2(39,132)]
var texture: Texture2D

func cache(c) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(768,256)
	page.disable_3d = true
	page.transparent_bg = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Node2D.new()
	painter.draw.connect(bake.bind(painter))
	page.add_child(painter)
	c.add_child(page)
	texture = page.get_texture()

func pearl(c,p: Vector2,r: float) -> void:
	c.draw_circle(p,r+2,INK)
	c.draw_circle(p,r,Color("29879e"))
	c.draw_circle(p-Vector2.ONE*r*0.14,r*0.79,JADE)
	c.draw_circle(p-Vector2.ONE*r*0.33,r*0.34,BONE)

func scallop(c,n: int,length: float) -> void:
	var foot := Vector2(0,24)
	for layer in 2:
		for i in range(-n,n+1):
			var ray := Vector2.UP.rotated(i*1.07/n)
			var end := foot+ray*(length-0.78*i*i)
			if not layer:
				c.draw_line(foot,end,INK,24,true)
				c.draw_circle(end,12,INK)
			else:
				c.draw_line(foot,end,CORAL,18,true)
				c.draw_circle(end,9,ROSE)
				c.draw_line(foot,end,Color("a22b52"),11,true)
				c.draw_line(foot,end,ROSE,7,true)
				c.draw_line(foot,end,BONE,2,true)
				c.draw_circle(end,2.4,BONE)
				for j in 3:
					var p := foot.lerp(end,0.36+j*0.13)
					c.draw_line(p-ray.orthogonal()*4,p+ray.orthogonal()*4,Color("8d253b90"),1.2,true)
	pearl(c,foot,10)

func bake(c) -> void:
	c.draw_set_transform(Vector2(128,128),0,Vector2(2,2))
	scallop(c,4,64)
	c.draw_set_transform(Vector2(405,132),-1.04,Vector2(1.9,1.9))
	scallop(c,2,60)
	c.draw_set_transform(Vector2(640,210),0,Vector2(2,2))
	var forks := [
		[Vector2.ZERO,Vector2(-13,-27),Vector2(2,-54),Vector2(1,-85)],
		[Vector2(-13,-28),Vector2(-36,-44),Vector2(-42,-68)],
		[Vector2(2,-54),Vector2(23,-60),Vector2(33,-78)],
		[Vector2(-35,-44),Vector2(-54,-46)],
		[Vector2(0,-73),Vector2(-14,-84)]]
	for layer in [[INK,16],[CORAL,11],[ROSE,6]]:
		for path in forks:
			var width: float = layer[1]
			for i in path.size()-1:
				c.draw_line(path[i],path[i+1],layer[0],width,true)
				c.draw_circle(path[i],width/2,layer[0])
				width *= 0.79
				c.draw_circle(path[i+1],width/2,layer[0])
	for path in forks:
		for i in path.size()-1:
			c.draw_line(path[i]+Vector2.ONE,path[i+1]+Vector2.ONE,BONE,1.7,true)
		c.draw_circle(path.back(),2,BONE)
	pearl(c,Vector2.ZERO,11)

func stamp(c,p: Vector2,size: float,index: int) -> void:
	c.draw_texture_rect_region(texture,Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),Rect2(index*256,0,256,256))

func gear(c,col: int) -> void:
	var b = c.h.enemy.apex
	if b.parts.horn:
		stamp(c,HEAD[col]+Vector2(0,-36),110,2)
	if b.parts.tail:
		stamp(c,TIP[col],97,1)
	if b.parts.plate:
		stamp(c,SIDE[col],113,0)

func warning(c,h) -> void:
	var e = h.enemy
	var t = e.apex.tide
	if t.flash:
		var k := 1.0-float(t.flash)/12
		c.draw_set_transform(c.screen(t.impact),0,Vector2(1,c.projection))
		c.draw_arc(Vector2.ZERO,35+k*100,0,TAU,40,Color(BONE,1-k),9,true)
		c.draw_set_transform(Vector2.ZERO)
	if not t.active:
		return
	var safe: bool = t.safe(h)
	var p: Vector2 = c.screen(h.pos)
	var goal: Vector2 = c.screen(t.guide)
	var ink := JADE if safe else Color("ff7350")
	var time: float = 1.0-float(e.left)/t.duration
	if not safe and goal.distance_to(p)>78:
		var dir := p.direction_to(goal)
		var side := dir.orthogonal()*12
		var tip := goal-dir*36
		if p.distance_to(goal)>91:
			c.draw_dashed_line(p+dir*43,tip,INK,8,10)
			c.draw_dashed_line(p+dir*43,tip,BONE,4,10)
			var arrow := PackedVector2Array([tip-dir*14-side,tip,tip-dir*14+side])
			c.draw_polyline(arrow,INK,10,true)
			c.draw_polyline(arrow,BONE,4,true)
		c.draw_set_transform(goal,0,Vector2(1,c.projection))
		c.draw_circle(Vector2.ZERO,34,INK)
		c.draw_arc(Vector2.ZERO,31,0,TAU,36,JADE,5,true)
		c.draw_polyline(PackedVector2Array([Vector2(-15,0),Vector2(-4,12),Vector2(15,-13)]),JADE,7,true)
		c.draw_set_transform(Vector2.ZERO)
	c.draw_set_transform(p,0,Vector2(1,c.projection))
	c.draw_arc(Vector2.ZERO,53,0,TAU,48,INK,13,true)
	c.draw_arc(Vector2.ZERO,53,0,TAU,48,ink,6,true)
	c.draw_arc(Vector2.ZERO,53,-PI/2,TAU*time-PI/2,48,BONE,6,true)
	c.draw_set_transform(Vector2.ZERO)
