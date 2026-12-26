extends RefCounted
## Two independently readable generations. Only replace the older slot.
const VERSION := 1
const LIMIT := 12*1024*1024
var path := ""
var generation := 0
var active := -1
var notice := ""
var newer := false

func _init(base: String) -> void:
	path = base

func read_slot(file: String) -> Dictionary:
	var f := FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()>LIMIT:
		return {}
	var lines := f.get_as_text().split("\n")
	if lines.size()!=4 or lines[0]!="SUNSCAR":
		return {}
	if (lines[1]+"\n"+lines[3]).sha256_text()!=lines[2]:
		return {}
	if int(lines[1])>VERSION:
		newer = true
	if lines[1]!=str(VERSION):
		return {}
	# Typed arrays, Vector2 and RNG state must round-trip. Never decode objects.
	var entry = Marshalls.base64_to_variant(lines[3],false)
	if not entry is Dictionary or not entry.get("generation") is int or not entry.get("data") is Dictionary:
		return {}
	return entry

func restore(valid: Callable) -> Dictionary:
	if path.is_empty():
		return {}
	var best := {}
	var damaged := false
	for i in 2:
		var file := path+str(i)
		if not FileAccess.file_exists(file):
			continue
		var entry := read_slot(file)
		if entry.is_empty() or not valid.call(entry.data):
			damaged = true
			continue
		if entry.generation>generation:
			best = entry.data
			generation = entry.generation
			active = i
	if damaged:
		notice = "Backup restored" if best else "Damaged save   /   Fresh camp"
	if newer:
		notice = "Newer save found   /   Saving disabled"
	return best

func write(data: Dictionary) -> bool:
	if path.is_empty() or newer:
		return false
	var next := 0 if active!=0 else 1
	var file := path+str(next)
	var body := Marshalls.variant_to_base64({"generation":generation+1,"data":data},false)
	var digest := (str(VERSION)+"\n"+body).sha256_text()
	var f := FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not f or body.length()+100>LIMIT:
		notice = "Save failed   /   Check free space"
		return false
	f.store_string("SUNSCAR\n%d\n%s\n%s" % [VERSION,digest,body])
	f.flush()
	var ok := f.get_error()==OK
	f.close()
	if not ok or DirAccess.rename_absolute(file+".tmp",file)!=OK:
		notice = "Save failed   /   Previous save kept"
		return false
	active = next
	generation += 1
	return true
