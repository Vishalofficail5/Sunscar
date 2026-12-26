extends RefCounted
var grains: Array[Vector3] = []
var pools: Array[Vector2] = []
var glow: Texture2D
var palm: Texture2D
var t := 0.0
var quality := 2
var quiet := false

func setup(art: Dictionary, cfg: Dictionary) -> void:
	glow = art.falloff
	palm = art.palm
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.seed)
	for i in int(cfg.dust):
		grains.append(Vector3(rng.randf_range(0,1600), rng.randf_range(0,900),rng.randf_range(0.4,1.0)))
	for point in cfg.water:
		pools.append(Vector2(point[0],point[1]))

func haze(c: CanvasItem, p: Vector2, radii: Vector2, tint: Color) -> void:
	c.draw_texture_rect(glow,Rect2(p-radii,2.0*radii),false,tint)

func ground(c: CanvasItem) -> void:
	if quality==0:
		return
	for i in pools.size():
		var p := pools[i]
		for j in 2:
			var k := t * (0.85 + 0.13*j) + i * 8.9 + j * 4.3
			var center := p + Vector2(16 * sin(k),j*8 - 9 + 3*cos(k))
			var pulse := pow(0.5 + 0.5 * sin(2.6*k),3)
			haze(c,center,Vector2(40,5), Color(0.7,1,1,pulse*0.47))
			if pulse > 0.72 and not quiet and quality==2:
				haze(c,center,Vector2(3,15),Color(1,1,0.88,pulse))
	for i in 4:
		var x := fposmod(480*i + t*21,2120)-260
		var y := 190 + i*165 + 11*sin(i+t*0.54)
		haze(c,Vector2(x,y),Vector2(300,52),Color(1,0.87,0.60,0.14))
	haze(c,Vector2(960+66*sin(t*0.20),240),Vector2(608,444),Color(1.0,0.93,0.65,0.085))

func fronds(c: CanvasItem, p: Vector2, sx: float, sy: float, fade: float) -> void:
	c.draw_set_transform(p,0.021*sin(t*0.82+sx),Vector2(sx,sy))
	c.draw_texture(palm,Vector2(0,-141), Color(0.45,0.49,0.62,fade))
	c.draw_set_transform(Vector2.ZERO)

func foreground(c: CanvasItem, shift: Vector2, protected: Array, menu: bool) -> void:
	var fade_l := 1.0
	var fade_r := 1.0
	for pos: Vector2 in protected:
		fade_l = minf(fade_l,smoothstep(287,430,pos.distance_to(Vector2(66,857))))
		fade_r = minf(fade_r,smoothstep(297,438,pos.distance_to(Vector2(1534,857))))
	var drift := shift * 0.18
	fronds(c,Vector2(-36,961) + drift,1.72,1.65,fade_l)
	fronds(c,Vector2(1647,965) + drift,-1.91,1.42,fade_r)
	for i in int(grains.size()*[0.0,0.45,1.0][quality]):
		var g := grains[i]
		var p := Vector2(fposmod(g.x+t*22*g.z,1640)-20, fposmod(g.y-t*10*g.z,940)-20 + 17*sin(t*0.7+i))
		var alpha := 0.25 + 0.24 * sin(t*1.2 + i*17)
		if menu:
			alpha *= 1.6
		haze(c,p,Vector2(4,4)*g.z,Color(1,0.96,0.71,alpha))
		if i % 3 == 0 and quality==2:
			haze(c,p,Vector2(12,12)*g.z,Color(1,0.86,0.46,alpha*0.52))
