extends RefCounted
const INK := Color("291d2b")
const BONE := Color("fff4cc")
const GOLD := Color("ffc461")
const W = preload("res://ui/widgets.gd")

func polygon(c, pts: Array, tint: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(pts),tint)

func shard(c,p: Vector2,u: Vector2,side: Vector2,col: Color) -> void:
	var top := p+u
	var ridge := p+side*0.23+u*0.64
	polygon(c,[p-side,top,p+side,p+u*0.12],INK)
	polygon(c,[p-side*0.85,top,ridge,p],col)
	polygon(c,[ridge,top,p+side*0.82,p],col.darkened(0.4))
	c.draw_line(top,ridge,col.lightened(0.52),2.3,true)

var art_ref: Dictionary = {}

func ruins(c, p: Vector2, moss: bool, n: int) -> void:
	var tex: Texture2D = art_ref.get("ruin_block") if not art_ref.is_empty() else (c.art.get("ruin_block") if "art" in c else null)
	if tex:
		var tint := Color.WHITE if moss else Color("c9e8e4")
		for i in n:
			var q := p-Vector2(0,i*42)
			var w := 112.0-i*4.0
			var h := w*tex.get_height()/tex.get_width()
			c.draw_texture_rect(tex,Rect2(q.x-w*0.5,q.y-h*0.85,w,h),false,tint)
		return
	var base := Color("59564c") if moss else Color("28565a")
	for i in n:
		var q := p-Vector2(0,i*30)
		var x := Vector2(37+sin(i*8.0)*6,0)
		var v := Vector2(12,-12)
		var h := Vector2(0,-31)
		polygon(c,[q-x,q-x+h,q+x+h,q+x,q+Vector2(-22,2)],base)
		polygon(c,[q+x,q+x+h,q+x+h+v,q+x+v],base.darkened(0.38))
		polygon(c,[q-x+h,q-x+h+v,q+x+h+v,q+x+h],base.lightened(0.34))
		c.draw_line(q-x+h,q+x+h,Color("b5ce99") if moss else Color("85dbd7"),3,true)
		c.draw_polyline(PackedVector2Array([q-x+h,q-x,q+x,q+x+v]),INK,4,true)
		if moss:
			for k in 7:
				c.draw_circle(q-x+h+Vector2(k*11,cos(k*2.0)*6),10,Color("59672a"))
				c.draw_circle(q-x+h+Vector2(k*11,cos(k*2.0)*6-5),7,Color("9bbe4a"))

func roots(c,p: Vector2,side: float) -> void:
	for j in 4:
		var start := p+Vector2(0,j*23)
		for k in 24:
			var t := (k+1)/24.0
			var end := p+Vector2(t*(210+j*38)*side,j*23+72*sin(t*3+j*0.65)+t*96)
			var w := maxf(2,44*(1-t))
			c.draw_line(start,end,INK,w+5,true)
			c.draw_line(start,end,Color("63402e"),w,true)
			c.draw_line(start+Vector2.UP*w*0.26,end+Vector2.UP*w*0.26,Color("b58147"),w*0.24,true)
			start = end

var cache: SubViewport
var artwork := ""

func prepare(c,h) -> void:
	art_ref = c.art
	if not h.terrain or h.terrain.region.art == "arena":
		return
	var b: Dictionary = h.terrain.region
	if artwork == b.art:
		return
	if cache:
		cache.queue_free()
	artwork = b.art
	cache = SubViewport.new()
	cache.size = Vector2i(1600,900)
	cache.transparent_bg = true
	cache.disable_3d = true
	cache.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := Node2D.new()
	canvas.draw.connect(paint.bind(canvas,b,c.projection))
	cache.add_child(canvas)
	c.add_child(cache)

func paint(c,b: Dictionary,projection: float) -> void:
	for trap in b.get("traps",[]):
		var p := Vector2(trap[1],450+trap[2]*projection)
		if trap[0] == "shrine":
			ruins(c,p,true,2)
			W.crest(c,p+Vector2(0,-27),20,GOLD)
		if trap[0] == "vent":
			for i in 9:
				var point := p+Vector2.from_angle(i*TAU/9)*Vector2(36,20)
				shard(c,point,Vector2(6,-21),Vector2(17,2),Color("643544"))
	for side in [-1,1]:
		var x: int = 800+side*750
		if b.art in ["stormpeak","cinder"]:
			for i in 11:
				var p := Vector2(800+side*(738-33*i),858+sin(i*2.3)*41)
				var col := Color("475779") if b.art == "stormpeak" else Color("493349")
				shard(c,p,Vector2(side*34,-66-49*cos(i*4.0)),Vector2(57,17),col)
				shard(c,Vector2(p.x,5),Vector2(side*17,40+33*sin(i)),Vector2(46,3),col)
		if b.art == "ribfall":
			for i in 6:
				var p := Vector2(x-i*35*side,725+i*16)
				var prev := p
				for j in 15:
					var k := (j+1)/15.0
					var end := p+Vector2(-side*(1-cos(k*1.25))*89,-sin(k*1.68)*(178-i*16))
					var w := 26-24*k
					c.draw_line(prev,end,INK,w+5,true)
					c.draw_line(prev,end,Color("c78961"),w,true)
					c.draw_line(prev+Vector2.RIGHT*w*0.18,end+Vector2.RIGHT*w*0.18,BONE,w*0.44,true)
					prev = end
		if b.art in ["canopy","tangle"]:
			var green: bool = b.art == "canopy"
			ruins(c,Vector2(x-side*152,184),green,4)
			ruins(c,Vector2(x-side*91,233),green,2)
			ruins(c,Vector2(x-side*163,776),green,3)
			if green:
				roots(c,Vector2(x,25),-side)
				roots(c,Vector2(x,672),-side)

func backdrop(c,b: Dictionary) -> void:
	var t: float = c.air.t
	if b.art == "arena":
		c.air.ground(c)
		return
	c.draw_texture(cache.get_texture(),Vector2.ZERO)
	for i in 6:
		var p := Vector2(fposmod(t*25+i*341,2180)-270,110+i*154+13*sin(t+i))
		c.air.haze(c,p,Vector2(378,57),Color(Color(b.accent),0.16))
	var col := Color("deabff") if b.art == "canopy" else Color(b.accent)
	for i in 31:
		var p := Vector2(fposmod(i*341+t*16,1660),fposmod(i*123-t*24,940))
		c.air.haze(c,p,Vector2.ONE*9,Color(col,0.54))
	for i in 31:
		var p := Vector2(fposmod(i*341+t*16,1660),fposmod(i*123-t*24,940))
		c.draw_rect(Rect2(p-Vector2.ONE*1.6,Vector2.ONE*3.2),col)
	if b.get("lava",false) and not (c.h.enemy.apex and c.h.enemy.apex.cfg.arena.get("rising_lava",false)):
		c.draw_set_transform(c.screen(c.h.center),0,c.h.bounds*Vector2(1,c.projection))
		c.draw_arc(Vector2.ZERO,c.h.terrain.cfg.lava.edge,0,TAU,128,Color("ffdc76"),0.007,true)
		c.draw_set_transform(Vector2.ZERO)

func rune(c,p: Vector2,s: String,color: Color) -> void:
	var at := p+Vector2(-96,0)
	c.draw_string_outline(ThemeDB.fallback_font,at,s,HORIZONTAL_ALIGNMENT_CENTER,192,17,6,INK)
	c.draw_string(ThemeDB.fallback_font,at,s,HORIZONTAL_ALIGNMENT_CENTER,192,17,color)

func ground(c, h) -> void:
	var land = h.terrain
	var t := float(h.ticks)/60
	var tide = h.enemy.apex.tide if h.enemy.apex else null
	var fill := Color("007e9287")
	var shore := Color("adffe1bf")
	if tide and tide.active:
		var center: Vector2 = c.screen(h.center)
		var span: Vector2 = h.bounds*Vector2(1,c.projection)*minf(1,h.enemy.apex.radius)
		c.draw_set_transform(center,0,span)
		c.draw_circle(Vector2.ZERO,1,Color("eec46373") if tide.charged_water else Color("c3263f91"))
		c.draw_set_transform(Vector2.ZERO)
		fill = Color("ab2441cf") if tide.charged_water else Color("008599d9")
		shore = Color("ff8966") if tide.charged_water else Color("72ffcf")
	for pool in land.water:
		c.draw_set_transform(c.screen(pool),0,Vector2(1,c.projection))
		var r: float = land.water_radius
		c.draw_circle(Vector2.ZERO,r,fill)
		c.draw_arc(Vector2.ZERO,r,0,TAU,64,shore,5 if tide and tide.active else 3,true)
		for i in 11:
			var a := fposmod(t*0.43+i*2.4,TAU)
			c.draw_arc(Vector2.ZERO,39+i*11,a,a+0.33,12,Color("b4fff09c"),3,true)
		c.draw_set_transform(Vector2.ZERO)
	if not land.opened:
		var p: Vector2 = c.screen(land.wall)
		var wall_tex: Texture2D = c.art.get("cracked_wall")
		if wall_tex:
			var ww := 136.0
			var wh := ww*wall_tex.get_height()/wall_tex.get_width()
			c.draw_texture_rect(wall_tex,Rect2(p.x-ww*0.5,p.y-wh*0.86,ww,wh),false)
		else:
			ruins(c,p,false,2)
			var crack := PackedVector2Array([p+Vector2(-17,-69),p+Vector2(6,-42),p+Vector2(-4,-32),p+Vector2(12,-5)])
			c.draw_polyline(crack,INK,11,true)
			c.draw_polyline(crack,GOLD,4,true)
		rune(c,p+Vector2(0,21),"CRACKED WALL",GOLD)
	for rock in land.rocks:
		if not rock.used:
			var p: Vector2 = c.screen(rock.pos)
			c.air.haze(c,p,Vector2(53,19),Color("2c1528db"))
			if rock.kind == "boulder":
				var rock_tex: Texture2D = c.art.get("spike_rock")
				if rock_tex:
					var rw := 118.0
					var rh := rw*rock_tex.get_height()/rock_tex.get_width()
					c.draw_texture_rect(rock_tex,Rect2(p.x-rw*0.5,p.y-rh*0.88,rw,rh),false)
				else:
					for j in 3:
						shard(c,p+Vector2((j-1)*19,0),Vector2(-9,-61+20*abs(j-1)),Vector2(23,7),Color("95665d"))
			else:
				shard(c,p+Vector2(0,-86),Vector2(0,77),Vector2(27,4),BONE)
			rune(c,p+Vector2(0,22),"CHARGE",GOLD)
	for item in land.traps:
		var p: Vector2 = c.screen(item.pos)
		match item.kind:
			"vent":
				c.air.haze(c,p,Vector2(52,27),Color("ff6920"))
			"spore":
				for i in 8:
					c.air.haze(c,p+Vector2.from_angle(i+t)*Vector2(30,22),Vector2(27,24),Color("ae28d2ab"))
	for hit in land.strikes:
		var p: Vector2 = c.screen(hit.pos)
		var f := clampf(float(h.ticks-hit.start)/(hit.at-hit.start),0,1)
		var radius: float = hit.radius
		var ink := Color("b5f6ff") if hit.kind == "lightning" else GOLD
		var rod = h.enemy.apex.rod if h.enemy.apex else null
		if rod and hit.kind=="lightning":
			ink = Color("ffac72")
		c.draw_set_transform(p,0,Vector2(1,c.projection))
		c.draw_circle(Vector2.ZERO,radius,Color("92182c89") if f < 1 else Color(ink,0.52))
		c.draw_arc(Vector2.ZERO,radius,0,TAU,54,INK,8,true)
		c.draw_arc(Vector2.ZERO,radius,0,TAU,54,ink,3,true)
		c.draw_arc(Vector2.ZERO,maxf(1,f*radius),0,TAU,54,BONE,4,true)
		for j in 9:
			var ray := Vector2.from_angle(TAU*j/9)
			c.draw_line(ray*(radius-8),ray*(radius-23),INK,6,true)
		c.draw_set_transform(Vector2.ZERO)
		if f == 1 and h and not c.air.quiet and hit.kind == "lightning":
			bolt(c,p+Vector2(36,-400),p)
		elif f == 1:
			if not c.air.quiet:
				c.air.haze(c,p,Vector2(83,68),ink)
		else:
			var label: Vector2 = p+Vector2(0,radius*c.projection+20)
			if rod and rod.active and label.distance_to(c.screen(rod.point)) < rod.radius+95:
				label.x -= signf(rod.point.x-hit.pos.x)*95
			rune(c,label,hit.kind.to_upper(),ink)
	for arc in land.arcs:
		bolt(c,c.screen(arc.from),c.screen(arc.to))

func bolt(c,a: Vector2,b: Vector2) -> void:
	var pts := PackedVector2Array([a])
	for i in range(1,10):
		pts.append(a.lerp(b,i*0.1)+a.direction_to(b).orthogonal()*sin(i*4.45)*15)
	pts.append(b)
	c.draw_polyline(pts,Color("285ad9"),10,true)
	c.draw_polyline(pts,Color("cffdff"),4,true)
