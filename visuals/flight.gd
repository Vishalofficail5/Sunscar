extends RefCounted
## Stretched membranes ride the shoulder joints. Bake the fine ribs once.
const INK := Color("210f22")
const ROCK := Color("422039")
const RED := Color("a82a20")
const FIRE := Color("ff6023")
const GOLD := Color("ffb536")
const HOT := Color("fff0a0")
const SHOULDER := [Vector2(147,139),Vector2(153,146),Vector2(149,135),Vector2(150,117)]
const BROW := [Vector2(235,96),Vector2(236,104),Vector2(227,99),Vector2(232,92)]
const TAIL := [Vector2(39,90),Vector2(42,87),Vector2(38,86),Vector2(37,66)]
var texture: Texture2D

func cache(c) -> void:
	var page := SubViewport.new()
	page.size = Vector2i(1024,512)
	page.disable_3d = true
	page.transparent_bg = true
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := Node2D.new()
	canvas.draw.connect(bake.bind(canvas))
	page.add_child(canvas)
	c.add_child(page)
	texture = page.get_texture()

func spike(c,base: Vector2,tip: Vector2,r: float) -> void:
	var side := (tip-base).normalized().orthogonal()*r
	var joint := base.lerp(tip,0.42)-side*0.9
	var outline := PackedVector2Array([base-side,joint-side*0.8,tip,joint+side*0.66,base+side])
	c.draw_colored_polygon(outline,ROCK)
	c.draw_colored_polygon(PackedVector2Array([base,joint,tip,joint+side*0.66,base+side]),FIRE)
	c.draw_polyline(outline,INK,3,true)
	c.draw_polyline(PackedVector2Array([base,joint,tip]),HOT,1.6,true)

func bake(c) -> void:
	c.draw_set_transform(Vector2(480,412),0,Vector2.ONE*2)
	var wrist := Vector2(-82,-133)
	var rays := PackedVector2Array([Vector2(-228,-164),Vector2(-212,-103),Vector2(-187,-57),
		Vector2(-146,-24),Vector2(-90,-6),Vector2(-44,6),Vector2.ZERO])
	for i in rays.size()-1:
		var a := rays[i]
		var b := rays[i+1]
		var seam := a.lerp(b,0.54).lerp(wrist,0.22)
		c.draw_colored_polygon(PackedVector2Array([wrist,a,seam,b]),RED)
		c.draw_colored_polygon(PackedVector2Array([wrist,a.lerp(wrist,0.12),seam]),FIRE)
		c.draw_colored_polygon(PackedVector2Array([wrist,seam,b.lerp(wrist,0.08)]),Color("d93a1e"))
		var vein := wrist.lerp(seam,0.67)
		c.draw_polyline(PackedVector2Array([wrist,vein,seam]),GOLD,2,true)
		for j in [0.3,0.53,0.74]:
			c.draw_line(wrist.lerp(seam,j),wrist.lerp(a,j+0.12),Color("ff9143"),1.5,true)
		c.draw_polyline(PackedVector2Array([a,seam,b]),INK,5,true)
		c.draw_polyline(PackedVector2Array([a,seam,b]),GOLD,1.7,true)
	for tip in rays:
		spike(c,wrist,tip,5.1)
	var limb := PackedVector2Array([Vector2.ZERO,Vector2(-44,-51),wrist,Vector2(-147,-170),rays[0]])
	c.draw_polyline(limb,INK,16,true)
	c.draw_polyline(limb,ROCK,11,true)
	c.draw_polyline(limb,GOLD,2,true)
	spike(c,wrist,wrist+Vector2(3,-45),8)
	for p in [wrist,Vector2(-44,-51),Vector2.ZERO]:
		c.draw_circle(p,12,INK)
		c.draw_circle(p,9,FIRE)
		c.draw_circle(p,6,ROCK)
		c.draw_circle(p,3,HOT)
	c.draw_set_transform(Vector2(640,128),0,Vector2.ONE*2)
	for j in 3:
		spike(c,Vector2(-j*13,2-j*3),Vector2(7-j*23,-44-j*5),8)
	c.draw_set_transform(Vector2(896,128),0,Vector2.ONE*2)
	spike(c,Vector2.ZERO,Vector2(-49,-41),10)
	spike(c,Vector2.ZERO,Vector2(-48,27),8)
	c.draw_set_transform(Vector2.ZERO)

func wing(c,pose: Transform2D,col: int,far: bool,death: float) -> void:
	var e = c.h.enemy
	var b = e.apex
	var beat := 0.045*sin(c.h.ticks*0.08)
	if e.mode == "leap":
		var progress: float = float(e.left)/e.cfg.attack.travel
		beat = -0.37*sin(PI*progress)-0.23*sin(TAU*progress)
	elif e.mode == "windup" and e.cfg.attack.get("wake",false):
		beat = 0.14*(1-float(e.left)/e.windup())
	var size := (1.0-death*0.8)*(1.0 if b.parts.plate else 0.41)
	var tint := Color("af666d") if far else Color.WHITE
	tint.a = 1-death
	var pivot: Vector2 = SHOULDER[col]
	var width := 1.0
	if far:
		pivot += Vector2(5,-19)
		width = -0.65
	var stretch := Vector2(width,0.91 if far else 1.0)
	if e.mode == "leap":
		stretch.y *= 0.93+beat*0.55
		stretch.x *= 1.08
	var local := Transform2D(-beat if far else beat,stretch*size,0,pivot)
	c.draw_set_transform_matrix(pose*local)
	c.draw_texture_rect_region(texture,Rect2(-240,-206,256,240),Rect2(0,0,512,480),tint)
	c.draw_set_transform_matrix(pose)
	if not far:
		if b.parts.horn:
			c.draw_texture_rect_region(texture,Rect2(BROW[col]-Vector2.ONE*64,Vector2.ONE*128),Rect2(512,0,256,256))
		if b.parts.tail:
			c.draw_texture_rect_region(texture,Rect2(TAIL[col]-Vector2.ONE*64,Vector2.ONE*128),Rect2(768,0,256,256))
	c.draw_set_transform(Vector2.ZERO)

func strip(c,h,line: PackedVector2Array,r: float,hot: bool,age: int) -> void:
	var axis := line[1]-line[0]
	var span := axis.length()
	var proj := Transform2D(Vector2.RIGHT,Vector2.DOWN*c.projection,c.screen(line[0]))
	c.draw_set_transform_matrix(proj*Transform2D(axis.angle(),Vector2.ZERO))
	var end := Vector2(span,0)
	var tone := Color("af251ee3") if hot else Color("ff6d252e")
	if span>0.01:
		c.draw_rect(Rect2(0,-r,span,2*r),tone)
	for side in [-1,1]:
		var root := Vector2(0,r*side)
		if span>0.01:
			c.draw_line(root,end+root,INK,6,true)
			if hot:
				c.draw_line(root,end+root,GOLD,3,true)
			else:
				c.draw_dashed_line(root,end+root,HOT,3,11,true,true)
		var a := 0.0 if side>0 else PI
		var p := end if side>0 else Vector2.ZERO
		c.draw_arc(p,r,a-PI/2,a+PI/2,17,INK,6,true)
		c.draw_arc(p,r,a-PI/2,a+PI/2,17,GOLD,2,true)
	if hot:
		for p in [Vector2.ZERO,end]:
			c.draw_circle(p,r-2,Color("ed4516dd"))
		if span>1.0:
			var count := maxi(4,ceili(span/5.5))
			var core := PackedVector2Array()
			var sparks := PackedVector2Array()
			for j in count+1:
				var x := span*j/count
				var y := sin(x*0.039-age*0.086)*8+sin(x*0.075+age*0.09)*4
				core.append(Vector2(x,y))
				sparks.append(Vector2(x,-y*0.7+sin(x*0.074+age*0.15)*17))
			c.draw_polyline(core,FIRE,33,true)
			c.draw_polyline(sparks,GOLD,5,true)
			c.draw_polyline(core,GOLD,13,true)
			c.draw_polyline(core,HOT,4,true)
			for j in range(1,count,4):
				var glint := core[j]
				var u := fposmod(age*0.031+j*0.371,1.0)
				var spark := glint+Vector2(3*u,-24*u)
				c.draw_circle(spark,5.0*(1-u)+1,Color(HOT,1-u))
	else:
		for j in int(span/58):
			var p := Vector2(34+j*58,0)
			c.draw_polyline(PackedVector2Array([p+Vector2(-14,-12),p,p+Vector2(-14,12)]),HOT,3,true)
	c.draw_set_transform(Vector2.ZERO)

func warning(c,h) -> void:
	var wake = h.enemy.apex.wake
	for line in wake.preview:
		strip(c,h,line,wake.cfg.width,false,0)
	for fire in wake.fires:
		strip(c,h,fire.line,wake.cfg.width,h.ticks>=fire.start,h.ticks-fire.start)
