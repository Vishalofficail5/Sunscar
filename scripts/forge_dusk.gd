extends SceneTree
## Preserve the original silhouette, ink and shading of the painted Redcrest.
func _initialize() -> void:
	var image := Image.new()
	var raw := FileAccess.get_file_as_bytes("res://assets/rivals.png")
	if image.load_png_from_buffer(raw)!=OK or image.get_size()!=Vector2i(1256,942):
		quit(1)
		return
	var strip := image.get_region(Rect2i(0,0,1256,314))
	var colors := [Color("110b20"),Color("33203d"),Color("613058"),Color("b85669"),Color("f0af8f"),Color("fff1cd")]
	for y in 314:
		for x in 1256:
			var old := strip.get_pixel(x,y)
			if old.a < 0.005:
				continue
			var shade := clampf((old.r*0.36+old.g*0.54+old.b*0.10)*5,0,4.999)
			var i := int(shade)
			var pixel: Color = colors[i].lerp(colors[i+1],shade-i)
			var feather := smoothstep(0.15,0.56,old.r-old.g)*smoothstep(0.23,0.66,old.r)
			var jade := Color("083447").lerp(Color("72ffcc"),smoothstep(0.25,0.99,old.r)*0.75+old.g*0.25)
			pixel = pixel.lerp(jade,feather)
			pixel.a = old.a
			strip.set_pixel(x,y,pixel)
	if strip.save_png("res://assets/dusk.png")!=OK:
		quit(1)
		return
	print("DUSK_ART_OK")
	quit()
