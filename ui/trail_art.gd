extends RefCounted
const W = preload("res://ui/widgets.gd")
const INK := Color("1a1522")

func text(c, point: Vector2, value: String, size: int, color: Color, width := 210) -> void:
	var p := point+Vector2(-width*0.5,size*0.33)
	var font := ThemeDB.fallback_font
	c.draw_string_outline(font,p,value,HORIZONTAL_ALIGNMENT_CENTER,width,size,5,INK)
	c.draw_string(font,p,value,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func node(c, i: int, k: int) -> Vector2:
	if c.route.stages[i].paths.size() == 4:
		return Vector2(158+i*214-(63 if i==c.route.choices.size() and not c.route.ended else 0),225+80*k)
	if c.route.stages[i].paths.size() == 3:
		return Vector2(158+i*214,230+108*k)
	return Vector2(158+i*214,350 if c.route.stages[i].paths.size() == 1 else (258 if k == 0 else 409)+sin(i*2.0)*10)

func hills(c, i: int, b: Dictionary, known: bool) -> void:
	var x := 51+i*214
	var tint := Color(b.accent) if known else Color("51485e")
	var color := INK.lerp(tint,0.56 if known else 0.24)
	var box := Rect2(x,144,214,412)
	c.draw_rect(box,color)
	var sheet = c.art[b.art]
	var source := Rect2(Vector2(0,0),sheet.get_size())
	source.size.x = source.size.y*0.519
	source.position.x = (sheet.get_width()-source.size.x)*(0.96 if i%2 == 0 else 0.05)
	c.draw_texture_rect_region(sheet,box,source,Color(1,1,1,0.58 if known else 0.075))
	for j in 3:
		var verts := PackedVector2Array([Vector2(x,556)])
		for step in 19:
			var u := step/18.0
			var y := 312+64*j+sin(u*7+3*i+j)*39+sin(u*15+i*9)*19+cos(u*46+i+7*j)*10
			verts.append(Vector2(x+214*u,y))
		verts.append(Vector2(x+214,556))
		c.draw_colored_polygon(verts,Color(color.lerp(INK,0.32+j*0.28),0.72))
	c.draw_line(Vector2(x,144),Vector2(x,556),Color("130f1c80"),2)
	if not known:
		for j in 6:
			var p := Vector2(x+107+sin(j+i)*34,190+j*56)
			c.draw_texture_rect(c.art.falloff,Rect2(p-Vector2(130,49),Vector2(260,98)),false,Color("a194b234"))
	text(c,Vector2(x+107,177),"0%d" % (i+1),18,W.GOLD if known else Color("a795ac"))
	text(c,Vector2(x+107,528),b.name.to_upper() if known else "IN FOG",16,W.BONE if known else Color("afa2ba"))

func lines(c,i: int) -> void:
	var route = c.route
	for k in route.stages[i].paths.size():
		for j in route.stages[i+1].paths.size():
			var from := node(c,i,k)
			var to := node(c,i+1,j)
			var past: bool = i < route.choices.size() and route.choices[i] == k
			var clear: bool = past and i+1 < route.choices.size() and route.choices[i+1] == j
			var active: bool = past and i+1 == route.choices.size()
			var ink := W.SEA if clear else (W.GOLD if active else Color("a191aa70"))
			if clear or active:
				c.draw_line(from,to,INK,9,true)
				c.draw_line(from,to,ink,4,true)
			else:
				c.draw_dashed_line(from,to,ink,2,9,true,true)

func coin(c,i: int,k: int) -> void:
	var r = c.route
	var p := node(c,i,k)
	var here: bool = i == r.choices.size() and not r.ended
	var selected: bool = here and k == c.lane
	var cleared: bool = i < r.choices.size() and r.choices[i] == k
	var known: bool = r.revealed(i)
	var elite: bool = r.elite == Vector2i(i,k)
	var ink := W.SEA if cleared else (W.GOLD if selected else (W.BONE if known else Color("887b94")))
	var triple: bool = r.stages[i].paths.size() == 3
	var four: bool = r.stages[i].paths.size()==4
	var radius := 40 if selected else (32 if known else 19)
	if four and known:
		radius = 26 if selected else 21
	if four and here:
		W.Ornament.plaque(c,Rect2(p.x-38,p.y-33,201,66),Color("2c1722ec") if selected else Color("1d1222cc"),ink,10)
	if triple and known:
		radius -= 7
	c.draw_circle(p+Vector2(0,5),radius+4,Color("140e1eb5"))
	c.draw_circle(p,radius+3,INK)
	c.draw_arc(p,radius,0,TAU,40,ink,3,true)
	if selected:
		c.draw_arc(p,radius+6,0,TAU,40,ink,1,true)
		for j in (0 if four else 4):
			var ray := Vector2.from_angle(j*PI*0.5)
			var tip := p+ray*57
			c.draw_colored_polygon(PackedVector2Array([tip,tip-ray*14+ray.orthogonal()*5,tip-ray*14-ray.orthogonal()*5]),ink)
	if not known:
		text(c,p,"?",18,ink)
	elif cleared:
		c.draw_polyline(PackedVector2Array([p+Vector2(-13,-1),p+Vector2(-4,9),p+Vector2(17,-12)]),ink,5,true)
	elif r.stages[i].get("boss",false) or r.cfg.get("apexes",{}).has(r.stages[i].paths[k][1]):
		var mini: bool = not r.stages[i].get("boss",false) and r.cfg.apexes[r.stages[i].paths[k][1]].has("rank")
		if mini:
			var boss: Dictionary = r.cfg.apexes[r.stages[i].paths[k][1]]
			c.draw_texture_rect_region(c.art[boss.atlas],Rect2(p-Vector2(17,17),Vector2(34,34)),Rect2(173,56,138,138))
		else:
			W.crest(c,p,17 if four else 25,ink)
	else:
		var species: String = r.stages[i].paths[k][1]
		var pose: int = {"Redcrest":5,"Stonehorn":6,"Dunefin":6,"Cinderjaw":7,"Frillmaw":4}[species]
		var area := Rect2(175,(pose-5)*314+65,130,130) if pose > 4 else Rect2(181,1313,114,116)
		var d := radius*1.28
		c.draw_texture_rect_region(c.art.cast if pose == 4 else c.art.rivals,Rect2(p-Vector2.ONE*d/2,Vector2.ONE*d),area,Color("74ffe4") if species == "Dunefin" else Color.WHITE)
	if elite:
		var q := p+Vector2(23,-21) if four else p+Vector2(29,-27)
		c.draw_colored_polygon(PackedVector2Array([q+Vector2.UP*17,q+Vector2.RIGHT*17,q+Vector2.DOWN*17,q+Vector2.LEFT*17]),Color("bc4033"))
		text(c,q,"!",21,W.BONE)
	if here and four:
		text(c,p+Vector2(97,0),r.stages[i].paths[k][0],17,ink,132)
	elif here:
		text(c,p+Vector2(0,55 if triple else (62 if not selected else 67)),r.stages[i].paths[k][0],18,ink)

func chart(c) -> void:
	var r = c.route
	W.Ornament.plaque(c,Rect2(44,137,1512,426),INK,W.GOLD,6)
	for i in r.stages.size():
		hills(c,i,r.stages[i],r.revealed(i))
	for i in r.stages.size()-1:
		lines(c,i)
	for i in r.stages.size():
		for k in r.stages[i].paths.size():
			coin(c,i,k)
