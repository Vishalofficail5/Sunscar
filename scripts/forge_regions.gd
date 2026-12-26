extends SceneTree
## Bake ground textures once. Runtime only samples the finished atlas pages.
const W := 1280
const H := 720
var art := Image.new()
var strata := FastNoiseLite.new()
var vein := FastNoiseLite.new()
var grit := FastNoiseLite.new()

func _initialize() -> void:
	if art.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/sunscar.png")) != OK:
		quit(2)
		return
	strata.frequency = 0.007
	strata.fractal_octaves = 5
	vein.frequency = 0.022
	vein.noise_type = FastNoiseLite.TYPE_CELLULAR
	vein.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	grit.frequency = 0.18
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	for index in range(1,6):
		strata.seed = 724+index*36
		if bake(world.biomes[index]) != OK:
			quit(3)
			return
	print("M8_ART_OK")
	quit()

func bake(b: Dictionary) -> Error:
	var image := Image.create(W,H,false,Image.FORMAT_RGB8)
	var low := Color(b.palette[0])
	var mid := Color(b.palette[1])
	var high := Color(b.palette[2])
	var gorge: bool = b.art == "ribfall"
	var lava: bool = b.art == "cinder"
	var wet: bool = b.art == "tangle"
	var jungle: bool = b.art == "canopy"
	var peak: bool = b.art == "stormpeak"
	var rad := Vector2(b.bounds[0]*0.8,b.bounds[1]*0.544)
	for y in H:
		var sy := float(y)*1.5
		for x in W:
			var p := Vector2(x-640,y-382)/rad
			var n := strata.get_noise_2d(x,sy)
			var grain := grit.get_noise_2d(x,sy)
			var line := vein.get_noise_2d(x+n*11,sy+n*13)+1.0
			var d := p.length()
			var edge := d+n*0.13+grain*0.023
			var rough := smoothstep(0.74,1.06,edge)
			var stone := smoothstep(0.0,0.047,line)
			var src := art.get_pixel(268+abs(x-515)%1060,250+abs(y-141)%423)
			var brush := src.g-0.698
			var light := 0.54 + n*0.25 + brush*0.94 + grain*0.055
			light += (stone-0.85)*(0.09+rough*0.28)
			light += minf(0.4,line)*rough-rough*0.38
			if wet:
				light += sin(y*1.6+n*15)*0.022
			if lava or peak:
				light += (stone-0.8)*0.14
			var ink := low.lerp(mid,clampf(light*2.0,0,1)) if light < 0.5 else mid.lerp(high,minf(1,light*2.0-1))
			if gorge or jungle or wet:
				var base := art.get_pixel(int(x*1.305),int(y*1.305))
				var mask := smoothstep(0.91,1.18 if gorge else 1.04,edge)
				if gorge:
					base = base.lerp(Color(base.r*0.78,base.g*0.45,base.b*0.49),0.79)
				else:
					base = base.lerp(Color(base.r*0.42,base.g*0.95,base.b*0.84),0.85)
				ink = ink.lerp(base,mask)
			if lava:
				ink *= 0.78 + stone*0.08
				var heat := clampf((d-0.904)*66,0,1) if d >= 0.91 else 0.0
				if d > 1.025:
					heat *= 1.0-smoothstep(1.027,1.17,edge+line*0.22)
				var magma := Color("c52c22").lerp(Color("ffb335"),clampf(0.6+n*1.35+grain*0.36,0,1))
				if line < 0.034:
					magma = Color("ffe17b")
				ink = ink.lerp(magma,maxf(heat,(1-stone)*rough*0.64))
			elif peak and edge > 1.0:
				var sky := Color("1c2641").lerp(Color("b4e4ff"),smoothstep(-0.6,0.7,n+grain*0.11))
				ink = ink.lerp(sky,smoothstep(1.0,1.14,edge))
			image.set_pixel(x,y,ink)
	return image.save_png("res://assets/"+b.art+".png")
