extends Control
const W = preload("res://ui/widgets.gd")
const NAMES := ["Camp","Bestiary","Trophy wall","Parry dojo","Records","Summary"]
const PANEL := Color("231824ed")
const LINE := Color("8f6451")
var painter := preload("res://ui/camp_art.gd").new()
var art: Dictionary
var meta
var game
var page := 0
var cursor := 0
var names := []
var tabs := []
var actions := []
var buys := []
var armed := ""
var info := ""
var results := false
var leave: Button
var prev: Button
var next: Button
var use: Button
signal launch(id: String)

func setup(g,resources: Dictionary) -> void:
	game = g
	meta = g.campaign
	art = resources
	size = Vector2(1600,900)
	g.get_node("HUD").layer.add_child(self)
	for i in 6:
		tabs.append(W.Choice.new(self,Rect2(60+248*i,117,238,53),NAMES[i],open.bind(i)))
	for i in 4:
		buys.append(W.Choice.new(self,Rect2(1301,237+116*i,220,52),"Upgrade",buy.bind(i)))
		actions.append(W.Choice.new(self,Rect2(60+372*i,783,356,65),["Continue","New run","Daily hunt","Boss rush"][i],choose.bind(i),i==0))
	leave = W.Choice.new(self,Rect2(1300,32,226,54),"Back",close)
	prev = W.Choice.new(self,Rect2(92,614,242,54),"Previous",cycle.bind(-1))
	next = W.Choice.new(self,Rect2(360,614,242,54),"Next",cycle.bind(1))
	use = W.Choice.new(self,Rect2(988,609,455,60),"Practice",activate,true)
	hide()

func open(index := 0) -> void:
	show()
	meta.day = int(Time.get_date_string_from_system(true).replace("-",""))
	page = index
	armed = ""
	info = ""
	cursor = 0
	names.clear()
	for name in meta.entries:
		var boss: bool = meta.entries[name].has("phases")
		if name in meta.state.seen and (page==1 or boss):
			names.append(name)
	if page==3:
		names.push_front("Practice totem")
	refresh()
	tabs[page].grab_focus()

func refresh() -> void:
	for i in 6:
		tabs[i].primary = i==page
		tabs[i].queue_redraw()
	for i in 4:
		var button = buys[i]
		button.visible = page==0
		button.caption = "COOK" if i==3 else "UPGRADE"
		if meta.state.levels[i]>=meta.cfg.items[i].cap:
			button.caption = "READY" if i==3 else "MAX"
		if armed==str(i):
			button.caption = "CONFIRM"
		button.queue_redraw()
		actions[i].visible = not results
	actions[0].caption = "WORLD MAP" if game.chart.route.ended else "CONTINUE"
	actions[0].queue_redraw()
	actions[3].caption = "BOSS RUSH" if meta.state.clear else "RUSH   /   LOCKED"
	actions[3].queue_redraw()
	prev.caption = "TRAIL SCORES" if page==4 else "PREVIOUS"
	next.caption = "DAILY SCORES" if page==4 else "NEXT"
	prev.queue_redraw()
	next.queue_redraw()
	prev.visible = (page in [1,3] and names.size()>1) or page==4
	next.visible = prev.visible
	use.visible = page==4 or (not results and page in [1,3] and names.size()>0)
	if page==1 and names and game.roster.find(meta.entries[names[cursor]])<0:
		use.hide()
	if page==4:
		use.caption = "BEST GHOST   /   "+("ON" if meta.state.show_ghost else "OFF")
	elif use.visible:
		use.caption = "TRAIN AT TOTEM" if names[cursor]=="Practice totem" else ("PRACTICE PHASES" if meta.entries[names[cursor]].has("phases") else "HUNT")
	use.queue_redraw()
	queue_redraw()

func buy(i: int) -> void:
	if armed!=str(i):
		armed = str(i)
		info = "Confirm to spend supplies. Upgrades apply to new trails."
	else:
		armed = ""
		info = meta.purchase(i)
		meta.save(game)
	refresh()

func choose(i: int) -> void:
	var r = game.chart.route
	if i==3 and not meta.state.clear:
		info = "Complete a World Map trail to unlock the six-boss gauntlet."
	elif i in [1,2] and not r.ended and (r.turn or r.build.fought or r.relics) and armed!="run"+str(i):
		armed = "run"+str(i)
		info = "Replace the current trail? Select the same button again to confirm."
	else:
		launch.emit(["continue","new","daily","rush"][i])
		return
	refresh()

func close() -> void:
	if armed:
		armed = ""
		info = ""
		refresh()
		return
	hide()
	if results:
		results = false
		game.get_node("HUD").retry.grab_focus()
	else:
		game.home()

func cycle(dir: int) -> void:
	cursor = (1 if dir>0 else 0) if page==4 else posmod(cursor+dir,maxi(1,names.size()))
	refresh()

func activate() -> void:
	if page==4:
		meta.state.show_ghost = not meta.state.show_ghost
		meta.save(game)
		refresh()
	elif names:
		launch.emit(names[cursor])

func words(x: int,y: int,s: String,fs: int,ink: Color,width: int) -> void:
	var font := ThemeDB.fallback_font
	while fs>15 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:
		fs -= 1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,width,fs,ink)

func _draw() -> void:
	draw_texture_rect(art.arena,Rect2(0,0,1600,900),false,Color("492432"))
	draw_rect(Rect2(0,0,1600,900),Color("140e19bb"))
	W.crest(self,Vector2(94,58),33,W.GOLD)
	words(151,72,"HUNTER’S CAMP",38,W.BONE,455)
	for i in 4:
		words(658+154*i,66,meta.cfg.materials[i].to_upper()+"  "+str(meta.state.stock[i]),19,W.GOLD,144)
	match page:
		0: hearth()
		1,3: guide()
		2: trophies()
		4: records()
		5: summary()
	var note: String = info if info else meta.slot.notice
	if not note:
		note = "Tab or arrows to navigate     /     1–6   Pages     /     Esc   Back"
	words(66,747,note,21,W.SEA,1440)

func hearth() -> void:
	W.Ornament.plaque(self,Rect2(60,208,662,492),PANEL,W.GOLD)
	painter.landscape(self)
	words(93,665,"Clear a trail room in %d s for one of each supply." % meta.cfg.speed_seconds,21,W.BONE,600)
	for i in 4:
		var item: Dictionary = meta.cfg.items[i]
		var y := 208+i*116
		W.Ornament.plaque(self,Rect2(751,y,789,107),PANEL,LINE)
		words(778,y+32,item.name+"    "+str(meta.state.levels[i])+"/"+str(int(item.cap)),24,W.BONE,505)
		words(778,y+61,item.text,18,W.SEA,506)
		var prices := PackedStringArray()
		for k in 4:
			if item.cost[k]:
				prices.append("%d %s" % [item.cost[k],meta.cfg.materials[k].to_lower()])
		words(778,y+89,"   +   ".join(prices),17,W.GOLD,480)
	words(765,694,"DAILY SEED   /   %d UTC     •     Camp bonuses off" % meta.day,18,W.GOLD,745)

func guide() -> void:
	W.Ornament.plaque(self,Rect2(60,204,1480,498),PANEL,LINE)
	if not names:
		words(118,367,"Meet a creature in a hunt to add it here.",31,W.BONE,1300)
		return
	var name: String = names[cursor]
	var drill := name=="Practice totem"
	var e: Dictionary = meta.entries.get(name,{})
	var boss := e.has("phases")
	draw_texture_rect(art.falloff,Rect2(58,196,560,414),false,Color("99583a"))
	if drill:
		preload("res://visuals/totem.gd").new().draw(self,Vector2(350,502),{"mode":"practice"})
	else:
		var sheet: Texture2D = art[e.atlas] if e.has("atlas") else (art.rivals if e.pose>4 else art.cast)
		var row: int = 0 if e.has("atlas") else (e.pose-5 if e.pose>4 else e.pose)
		draw_texture_rect_region(sheet,Rect2(163,221,369,369),Rect2(0,row*314,313,313))
	words(664,269,"%02d   /   %02d       %s" % [cursor+1,names.size(),e.get("rank","Apex" if boss else "Field notes").to_upper()],20,W.GOLD,800)
	words(664,345,name.to_upper(),48,W.BONE,820)
	words(664,405,"Stand close and spin as the ring closes." if drill else e.advice,24,W.SEA,810)
	words(664,463,"Repeat at your own pace. No damage carries over." if drill else e.get("subtitle",meta.cfg.lore.get(name,"")),22,W.BONE,817)
	if not boss and not drill:
		words(664,520,meta.cfg.patterns.get(name,""),19,W.GOLD,810)
	if boss:
		for i in 3:
			var stage: Dictionary = e.phases[i]
			words(664,507+i*31,stage.name+"    /    "+"   ›   ".join(stage.sequence.map(func(id): return e.attacks[id].name)),18,W.GOLD,835)

func trophies() -> void:
	var i := 0
	for name in meta.entries:
		var e: Dictionary = meta.entries[name]
		if not e.has("phases"):
			continue
		var x := 62+(i%4)*372
		var y := 211+(i/4)*158
		var n: int = meta.state.skulls.get(name,0)
		W.Ornament.plaque(self,Rect2(x,y,352,144),PANEL,W.GOLD if n else LINE)
		painter.skull(self,Vector2(x+58,y+69),W.BONE if n else Color("664952"))
		words(x+112,y+63,name if name in meta.state.seen else "Unknown",23,W.BONE,221)
		words(x+112,y+96,"Slain   ×%d" % n if n else "Unclaimed",18,W.GOLD,214)
		i += 1

func records() -> void:
	var table: Array = meta.state.records if cursor==0 else meta.state.daily
	W.Ornament.plaque(self,Rect2(60,204,1480,498),PANEL,LINE)
	words(105,267,"DAILY   /   LOCAL BEST" if cursor else "TRAIL & RUSH   /   LOCAL BEST",30,W.GOLD,1060)
	words(105,314,"Highest score per seed. Your best ghost follows matching rooms on a replay.",21,W.SEA,1390)
	for i in mini(6,table.size()):
		var entry: Dictionary = table[i]
		words(110,367+i*39,"%02d    %s     /     %d" % [i+1,entry.mode,entry.seed],22,W.BONE,560)
		words(742,367+i*39,"%06d pts       %5.1f s       %s" % [entry.score,entry.ticks/60.0,"Cleared" if entry.won else "Fallen"],22,W.GOLD,720)
	if not table:
		words(110,440,"Finish a run to set your first record.",28,W.BONE,1260)

func summary() -> void:
	var t: Dictionary = meta.state.last
	if not t:
		words(100,358,"Complete a trail or Boss Rush to see your results.",32,W.BONE,1350)
		return
	words(80,265,"%s   /   %s      %06d pts      %.1f s" % [t.mode.to_upper(),"VICTORY" if t.won else "DEFEAT",t.score,t.ticks/60.0],35,W.BONE,1430)
	var labels := ["Best chain","Damage dealt","Damage taken","Perfect dodges","Parries","Counters","Deflections","Executions","Bosses slain","Rooms cleared"]
	var keys := ["chain","dealt","taken","perfect","parry","counter","reflect","execute","bosses","rooms"]
	for i in 10:
		var x := 78+(i%2)*735
		var y := 301+(i/2)*65
		W.Ornament.plaque(self,Rect2(x,y,705,56),PANEL,LINE)
		words(x+19,y+36,labels[i],21,W.BONE,436)
		words(x+527,y+36,str(t[keys[i]]),23,W.SEA,169)
	words(80,678,"Relics   /   "+("   •   ".join(t.relics.map(func(id): return meta.world.relics[id].name)) if t.relics else "None"),20,W.GOLD,1430)
