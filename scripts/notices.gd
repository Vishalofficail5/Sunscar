extends SceneTree

func _initialize() -> void:
	var file := FileAccess.open("res://.tools/GODOT-NOTICES.txt",FileAccess.WRITE)
	file.store_line(Engine.get_license_text())
	for item in Engine.get_copyright_info():
		file.store_line("\n"+item.name)
		for part in item.parts:
			file.store_line(", ".join(part.files))
			file.store_line("\n".join(part.copyright))
			file.store_line(part.license)
	var licenses := Engine.get_license_info()
	for name in licenses:
		file.store_line("\n"+name+"\n"+licenses[name])
	file.close()
	print("NOTICES_OK")
	quit()
