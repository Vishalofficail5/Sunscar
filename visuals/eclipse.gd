extends RefCounted
## Painted beast poses carry separate ornaments so breaks change the silhouette.
const DARK := Color("261529")
const BLACK := Color("190f22")
const FIRE := Color("f26824")
const GOLD := Color("ffb341")
const BONE := Color("fff2b8")
const SEA := Color("64e1be")
const BROW := [Vector2(242,94),Vector2(245,104),Vector2(235,100),Vector2(241,94)]
const TAIL := [Vector2(40,90),Vector2(42,89),Vector2(39,87),Vector2(38,66)]
const ARM := [Vector2(180,155),Vector2(181,159),Vector2(175,155),Vector2(174,138)]

var texture: Texture2D
var jade := preload("res://visuals/jade.gd").new()
var abyss := preload("res://visuals/abyss.gd").new()
var basalt := preload("res://visuals/basalt.gd").new()
var sidereal := preload("res://visuals/sidereal.gd").new()
var reef := preload("res://visuals/reef.gd").new()
var ivory := preload("res://visuals/ivory.gd").new()
var crescent := preload("res://visuals/crescent.gd").new()
var thunder := preload("res://visuals/thunder.gd").new()
var fungus := preload("res://visuals/fungus.gd").new()
var flight := preload("res://visuals/flight.gd").new()
class Paint extends Node2D:
	var air

func cache(c) -> void:
	jade.cache(c)
	abyss.cache(c)
	flight.cache(c)
	fungus.cache(c)
	thunder.cache(c)
	crescent.cache(c)
	ivory.cache(c)
	reef.cache(c)
	sidereal.cache(c)
	basalt.cache(c)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1024,768)
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := Paint.new()
	painter.air = c.air
	painter.draw.connect(bake.bind(painter))
	viewport.add_child(painter)
	c.add_child(viewport)
	texture = viewport.get_texture()

func bake(c: Paint) -> void:
	c.draw_set_transform(Vector2(256,256),0,Vector2(2,2))
	paint_sun(c)
	c.draw_set_transform(Vector2(640,176),0,Vector2(2,2))
	ornaments(c,0)
	c.draw_set_transform(Vector2(896,128),0,Vector2(2,2))
	ornaments(c,1)
	c.draw_set_transform(Vector2(672,384),0,Vector2(2,2))
	ornaments(c,2)
	c.draw_set_transform(Vector2(128,640))
	c.draw_circle(Vector2.ZERO,118,Color("7f1826a8"))
	c.draw_arc(Vector2.ZERO,118,0,TAU,52,DARK,10,true)
	c.draw_arc(Vector2.ZERO,118,0,TAU,52,GOLD,5,true)
	c.draw_circle(Vector2.ZERO,39,BLACK)
	c.draw_arc(Vector2.ZERO,39,0,TAU,32,BONE,3,true)
	c.draw_set_transform(Vector2.ZERO)

func ground(c,h) -> void:
	var e = h.enemy
	var b = e.apex
	if e.mode == "windup" and e.cfg.attack.kind == "quake":
		jade.quake(c,h)
	if b.radius < 1.0:
		var rim := Color(b.cfg.arena.color)
		var base: Vector2 = c.screen(h.center)
		var outer: Vector2 = h.bounds*Vector2(1,c.projection)
		var vertices := PackedVector2Array()
		for i in 113:
			vertices.append(base+Vector2.from_angle(i*TAU/112)*outer*b.radius)
		# Two simple strips avoid a coincident seam on a polygon with a hole.
		for first in [0,56]:
			var ring := vertices.slice(first,first+57)
			for i in range(first+56,first-1,-1):
				ring.append(base+Vector2.from_angle(i*TAU/112)*outer*1.09)
			c.draw_colored_polygon(ring,Color(b.cfg.arena.get("shade","8b221f70")))
		c.draw_polyline(vertices,DARK,11,true)
		c.draw_polyline(vertices,rim,8,true)
		c.draw_polyline(vertices,BONE,2.5,true)
		for i in 28:
			var ray := Vector2.from_angle(TAU*i/28)
			var p: Vector2 = base+outer*ray*b.radius
			var glow := 17+6*sin(c.air.t*4+i*9)
			c.air.haze(c,p,Vector2(glow*2,glow),Color(rim,0.78))
	if b.fuse and not h.result:
		basalt.warning(c,h)
	if b.orbit and not h.result:
		sidereal.warning(c,h)
	if b.tide and not h.result:
		reef.warning(c,h)
	if b.wave and not h.result:
		ivory.warning(c,h)
	if b.disc and not h.result:
		crescent.warning(c,h)
	if b.rod and not h.result:
		thunder.warning(c,h)
	if b.snare and not h.result:
		fungus.warning(c,h)
	if b.wake and not h.result:
		flight.warning(c,h)
	if e.mode == "windup" and e.cfg.attack.kind == "flare":
		var progress := 1.0-float(e.left)/float(e.cfg.attack.windup)
		for point in b.spots:
			var r: float = e.cfg.attack.radius
			c.draw_set_transform(c.screen(point),0,Vector2(1,c.projection))
			if e.cfg.attack.has("pull"):
				abyss.vortex(c,r,progress)
				c.draw_set_transform(Vector2.ZERO)
				continue
			var half := r*128/118
			c.draw_texture_rect_region(texture,Rect2(-half,-half,half*2,half*2),Rect2(0,512,256,256))
			c.draw_arc(Vector2.ZERO,maxf(1,r*progress),0,TAU,44,BONE,4,true)
			c.draw_set_transform(Vector2.ZERO)

func pose(c,foot: Vector2,size: float,col: int,flip: bool,lean: float) -> Transform2D:
	var k := size/313.0
	var anchor := Vector2(156.5,c.cfg.cast.anchors[c.h.enemy.cfg.pose][col])
	var x := Vector2.LEFT if flip else Vector2.RIGHT
	var transform := Transform2D(x.rotated(lean)*k,Vector2.DOWN.rotated(lean)*k,foot)
	transform.origin -= transform.basis_xform(anchor)
	c.draw_set_transform_matrix(transform)
	return transform

func sun(c,foot: Vector2,size: float,col: int,flip: bool,lean: float,death: float) -> void:
	var b = c.h.enemy.apex
	if b.cfg.get("art","") == "none":
		return
	if b.cfg.get("art") == "jade":
		pose(c,foot,size,col,flip,lean)
		jade.crest(c,col,death)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.cfg.get("art") == "abyss":
		pose(c,foot,size,col,flip,lean)
		abyss.fins(c,col,death)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.cfg.get("art") == "cinderwing":
		flight.wing(c,pose(c,foot,size,col,flip,lean),col,true,death)
		return
	if b.rod:
		pose(c,foot,size,col,flip,lean)
		thunder.crown(c,col,death)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.orbit:
		pose(c,foot,size,col,flip,lean)
		sidereal.halo(c,col,death)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.snare or b.disc or b.wave or b.tide or b.fuse:
		return
	var p := Vector2(138,102 if col != 3 else 85)
	var radius: float = (66.0+b.phase*3.0)*(1.0-death)
	if radius <= 1:
		return
	var offset := p-Vector2(156.5,c.cfg.cast.anchors[c.h.enemy.cfg.pose][col])
	if flip:
		offset.x *= -1
	var scale := size/313.0*radius/132.0
	c.draw_set_transform(foot+offset.rotated(lean)*size/313.0,c.air.t*0.065+lean,Vector2.ONE*scale)
	c.draw_texture_rect_region(texture,Rect2(-256,-256,512,512),Rect2(0,0,512,512),Color.WHITE if b.phase < 2 else Color("ff9668"))
	c.draw_set_transform(Vector2.ZERO)

func paint_sun(c) -> void:
	var p := Vector2.ZERO
	var radius := 66.0
	if radius > 1:
		var light := Color("ff7719d0")
		c.air.haze(c,p,Vector2.ONE*radius*2.42,light)
		for i in 18:
			var a: float = TAU*i/18
			var v := Vector2.from_angle(a)
			var s := v.orthogonal()*radius*0.16
			var root := p+v*radius*0.87
			var tip := p+v*radius*(1.50 if i%3==0 else 1.24)+s*0.45
			c.draw_colored_polygon(PackedVector2Array([root-s,tip,root+s]),DARK)
			c.draw_colored_polygon(PackedVector2Array([root-s*0.67,tip-v*4,root+s*0.68]),GOLD)
			c.draw_colored_polygon(PackedVector2Array([root,tip-v*5,root+s*0.65]),FIRE)
		c.draw_circle(p,radius,DARK)
		for band in [[0.96,GOLD,4],[0.84,FIRE,6],[0.78,BONE,3]]:
			c.draw_arc(p,radius*band[0],0,TAU,64,band[1],band[2],true)
		c.draw_circle(p,radius*0.74,BLACK)
		c.draw_arc(p,radius*0.69,2.9,5.65,38,GOLD,2.5,true)
		for i in 18:
			var ray := Vector2.from_angle(TAU*i/18)
			c.draw_circle(p+ray*radius*0.90,1.7,BONE)
	c.draw_set_transform(Vector2.ZERO)

func blade(c,base: Vector2,axis: Vector2,bend: Vector2,w: float) -> void:
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	var middle := PackedVector2Array()
	for i in 13:
		var t := float(i)/12
		var pos := base+axis*t+bend*(t*t)
		var side := (axis+bend*(2*t)).normalized().orthogonal()*w*(1-t*t)
		near.append(pos-side)
		middle.append(pos+side*0.24)
		far.append(pos+side)
	var edges := near.duplicate()
	var fold := middle.duplicate()
	fold.reverse()
	far.reverse()
	edges.append_array(far.slice(1))
	c.draw_colored_polygon(edges,Color("ad5526"))
	near.append_array(fold.slice(1))
	c.draw_colored_polygon(near,BONE)
	edges.append(edges[0])
	c.draw_polyline(edges,DARK,2.6,true)
	c.draw_polyline(middle,Color("f19737"),1.5,true)
	for i in [1,2,3]:
		c.draw_line(edges[i],edges[24-i],DARK,3,true)

func gear(c,foot: Vector2,size: float,col: int,flip: bool,lean: float,death := 0.0) -> void:
	var b = c.h.enemy.apex
	if b.cfg.get("art","") == "none":
		return
	var transform := pose(c,foot,size,col,flip,lean)
	if b.orbit:
		sidereal.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.fuse:
		basalt.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.tide:
		reef.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.wave:
		ivory.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.disc:
		crescent.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.rod:
		thunder.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.snare:
		fungus.gear(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.cfg.get("art") == "cinderwing":
		flight.wing(c,transform,col,false,death)
		return
	if b.cfg.get("art") == "jade":
		jade.regalia(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.cfg.get("art") == "abyss":
		abyss.lure(c,col)
		c.draw_set_transform(Vector2.ZERO)
		return
	if b.parts.horn:
		c.draw_texture_rect_region(texture,Rect2(BROW[col]-Vector2(64,88),Vector2(128,128)),Rect2(512,0,256,256))
		if b.parts.horn == 1:
			c.draw_circle(BROW[col],4,BLACK)
	if b.parts.tail:
		c.draw_texture_rect_region(texture,Rect2(TAIL[col]-Vector2(64,64),Vector2(128,128)),Rect2(768,0,256,256))
	if b.parts.plate:
		c.draw_texture_rect_region(texture,Rect2(ARM[col]-Vector2(80,64),Vector2(128,128)),Rect2(512,256,256,256))
	c.draw_set_transform(Vector2.ZERO)

func ornaments(c, slot: int) -> void:
	if slot == 0:
		var root := Vector2.ZERO
		blade(c,root+Vector2(-17,-7),Vector2(34,-33),Vector2(-22,-31),9)
		blade(c,root,Vector2(84,-15),Vector2(-47,-46),12)
		c.draw_circle(root,10,DARK)
		c.draw_circle(root,7,GOLD)
		c.draw_circle(root,4,SEA)
	if slot == 1:
		var base := Vector2.ZERO
		blade(c,base,Vector2(-54,8),Vector2(42,-60),11)
		blade(c,base,Vector2(-44,-8),Vector2(40,39),8)
	if slot == 2:
		var p := Vector2.ZERO
		for i in [2,1,0]:
			var a := p+Vector2(-i*13,i*7)
			var edge := PackedVector2Array([a+Vector2(-25,-16),a+Vector2(3,-27),a+Vector2(22,-14),a+Vector2(19,10),a+Vector2(-16,23),a+Vector2(-25,-16)])
			c.draw_colored_polygon(edge.slice(0,5),Color("292137"))
			c.draw_polyline(edge,DARK,7,true)
			c.draw_polyline(edge,GOLD,3,true)
		c.draw_circle(p,14,FIRE)
		c.draw_circle(p,11,DARK)
		c.draw_arc(p,9,0,TAU,24,BONE,2,true)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*4,p+Vector2.DOWN*7,p+Vector2.LEFT*4]),SEA)
	c.draw_set_transform(Vector2.ZERO)
