extends SceneTree
## Preserve the original silhouette, ink and shading of the last painted beast row.
func _initialize() -> void:
	var image := Image.new()
	var raw := FileAccess.get_file_as_bytes("res://assets/rivals.png")
	if image.load_png_from_buffer(raw)!=OK or image.get_size()!=Vector2i(1256,942):
		quit(1)
		return
	var strip := image.get_region(Rect2i(0,628,1256,314))
	var colors := [Color("070e21"),Color("152338"),Color("284050"),Color("48697a"),Color("8795a1"),Color("ffe2c7")]
	for y in 314:
		for x in 1256:
			var old := strip.get_pixel(x,y)
			if old.a < 0.005:
				continue
			var shade := clampf((old.r*0.36+old.g*0.54+old.b*0.10)*5,0,4.999)
			var i := int(shade)
			var pixel: Color = colors[i].lerp(colors[i+1],shade-i)
			var ember := smoothstep(0.16,0.55,old.r-old.b)*smoothstep(0.40,0.85,old.r)
			var lum := Color("f64c0a").lerp(Color("fff69a"),smoothstep(0.15,0.82,old.g))
			pixel = pixel.lerp(lum,ember)
			pixel.a = old.a
			strip.set_pixel(x,y,pixel)
	if strip.save_png("res://assets/kiln.png")!=OK:
		quit(1)
		return
	print("KILN_ART_OK")
	quit()
