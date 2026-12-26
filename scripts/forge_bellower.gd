extends SceneTree
## Preserve the original silhouette, ink and shading of the painted Frillmaw.
func _initialize() -> void:
	var image := Image.new()
	var raw := FileAccess.get_file_as_bytes("res://assets/cast.png")
	if image.load_png_from_buffer(raw)!=OK or image.get_size()!=Vector2i(1256,1570):
		quit(1)
		return
	var strip := image.get_region(Rect2i(0,1256,1256,314))
	var colors := [Color("150d1e"),Color("342038"),Color("772136"),Color("c23f30"),Color("f79046"),Color("ffe6a1")]
	for y in 314:
		for x in 1256:
			var old := strip.get_pixel(x,y)
			if old.a < 0.005:
				continue
			var shade := clampf((old.r*0.36+old.g*0.54+old.b*0.10)*5,0,4.999)
			var i := int(shade)
			var pixel: Color = colors[i].lerp(colors[i+1],shade-i)
			var ivory := smoothstep(0.02,0.29,old.b-old.g)
			var bone := Color("583f50").lerp(Color("fff6d3"),smoothstep(0.19,0.68,old.r))
			pixel = pixel.lerp(bone,ivory)
			pixel.a = old.a
			strip.set_pixel(x,y,pixel)
	if strip.save_png("res://assets/bellower.png")!=OK:
		quit(1)
		return
	print("BELLOWER_ART_OK")
	quit()
