extends SceneTree
## Preserve the original silhouette, ink and shading of the painted Stonehorn.
func _initialize() -> void:
	var image := Image.new()
	var raw := FileAccess.get_file_as_bytes("res://assets/rivals.png")
	if image.load_png_from_buffer(raw)!=OK or image.get_size()!=Vector2i(1256,942):
		quit(1)
		return
	var strip := image.get_region(Rect2i(0,314,1256,314))
	var colors := [Color("090e25"),Color("14284c"),Color("205480"),Color("5194b8"),Color("93dced"),Color("ecfcff")]
	for y in 314:
		for x in 1256:
			var old := strip.get_pixel(x,y)
			if old.a < 0.005:
				continue
			var shade := clampf((old.r*0.36+old.g*0.54+old.b*0.10)*5,0,4.999)
			var i := int(shade)
			var pixel: Color = colors[i].lerp(colors[i+1],shade-i)
			var ivory := smoothstep(0.045,0.32,old.r-old.b)*smoothstep(0.46,0.79,old.r)
			var gold := Color("b15519").lerp(Color("fff3af"),smoothstep(0.27,0.88,old.g))
			pixel = pixel.lerp(gold,ivory)
			pixel.a = old.a
			strip.set_pixel(x,y,pixel)
	if strip.save_png("res://assets/titan.png")!=OK:
		quit(1)
		return
	print("TITAN_ART_OK")
	quit()
