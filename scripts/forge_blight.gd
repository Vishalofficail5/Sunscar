extends SceneTree
## Preserve the original silhouette, ink and shading of the last painted beast row.
func _initialize() -> void:
	var image := Image.new()
	var raw := FileAccess.get_file_as_bytes("res://assets/rivals.png")
	if image.load_png_from_buffer(raw)!=OK or image.get_size()!=Vector2i(1256,942):
		quit(1)
		return
	var strip := image.get_region(Rect2i(0,628,1256,314))
	var colors := [Color("0c0918"),Color("241630"),Color("483265"),Color("745394"),Color("aa91b6"),Color("f1e0dc")]
	for y in 314:
		for x in 1256:
			var old := strip.get_pixel(x,y)
			if old.a < 0.005:
				continue
			var shade := clampf((old.r*0.36+old.g*0.54+old.b*0.10)*5,0,4.999)
			var i := int(shade)
			var pixel: Color = colors[i].lerp(colors[i+1],shade-i)
			var ember := smoothstep(0.16,0.55,old.r-old.b)*smoothstep(0.40,0.85,old.r)
			var lum := Color("318755").lerp(Color("d1ff53"),smoothstep(0.15,0.82,old.g))
			pixel = pixel.lerp(lum,ember)
			pixel.a = old.a
			strip.set_pixel(x,y,pixel)
	if strip.save_png("res://assets/blight.png")!=OK:
		quit(1)
		return
	print("BLIGHT_ART_OK")
	quit()
