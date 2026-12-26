extends SceneTree
## Derive tight sprite borders, foreground fronds and a soft falloff from local art.
func original(path: String) -> Image:
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Unreadable source: " + path)
	return img

func _initialize() -> void:
	var rivals := "--rivals" in OS.get_cmdline_user_args()
	var cast := Image.create(1256,942 if rivals else 1570,false,Image.FORMAT_RGBA8)
	for source in (["beasts"] if rivals else ["hunter", "beasts"]):
		var sheet := original("res://assets/%s.png" % source)
		var rows := [0,1,2,3] if source == "hunter" else ([0,2,3] if rivals else [1])
		for row in rows:
			for col in 4:
				var frame := sheet.get_region(Rect2i(roundi(col * 313.5),roundi(row * 313.5),313,313))
				frame.convert(Image.FORMAT_RGBA8)
				for y in 313:
					for x in 313:
						var pixel := frame.get_pixel(x,y)
						# Suppress nearly transparent matte residue without hard aliasing.
						pixel.a = smoothstep(0.15,0.88,pixel.a)
						if x < 2 or y < 2 or x > 310 or y > 310:
							pixel.a = 0.0
						frame.set_pixel(x,y,pixel)
				var dest := Vector2i(col * 314, (rows.find(row) if rivals else (4 if source == "beasts" else int(row))) * 314)
				cast.blit_rect(frame,Rect2i(0,0,313,313),dest)
				print(source," ",row," ",col," bounds ",frame.get_used_rect())
	cast.fix_alpha_edges()
	if rivals:
		save(cast,"rivals")
		print("RIVALS_ART_OK")
		quit()
		return
	save(cast,"cast")
	var palm := original("res://assets/sunscar.png").get_region(Rect2i(0,800,158,141))
	palm.convert(Image.FORMAT_RGBA8)
	for y in 141:
		for x in 158:
			var pixel := palm.get_pixel(x,y)
			pixel.a = 1.0 - smoothstep(-0.06,0.04,pixel.b - pixel.g)
			if pixel.b > pixel.r + 0.045 or pixel.r > pixel.g + 0.16 or y < 10 or (x > 60 and y < 30) or (x > 139 and y < 73):
				pixel.a = 0
			palm.set_pixel(x,y,pixel)
	palm.fix_alpha_edges()
	save(palm,"palm")
	var soft := Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
			soft.set_pixel(x,y,Color(1,1,1,pow(maxf(0, 1 - d*d),3)))
	save(soft,"falloff")
	print("OASIS_ART_OK")
	quit()

func save(img: Image, id: String) -> void:
	if img.save_png("res://assets/%s.png" % id) != OK:
		push_error("Cannot save " + id)
		quit(1)
