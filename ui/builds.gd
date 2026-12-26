extends Control
const W = preload("res://ui/widgets.gd")
const Card = preload("res://ui/relic_card.gd")
const NAMES = ["Relics","Anvil","Masks","Vows","Fallen Hunter"]
var art: Dictionary
var route
var b
var page := 0
var cursor := 0
var armed := ""
var first := ""
var info := ""
var ids := []
var tabs := []
var cards := []
var back: Button
var prev: Button
var next: Button
var combine: Button
signal finished(fight: bool)

func build(parent: Control, resources: Dictionary) -> void:
	size = parent.size
	parent.add_child(self)
	art = resources
	for i in 5:
		tabs.append(W.Choice.new(self,Rect2(54+299*i,32,288,54),NAMES[i],select.bind(i)))
	for i in 3:
		var card := Card.new(self,art.falloff)
		card.pressed.connect(use.bind(i))
		cards.append(card)
	prev = W.Choice.new(self,Rect2(195,445,242,58),"Previous",cycle.bind(-1))
	next = W.Choice.new(self,Rect2(1163,445,242,58),"Next",cycle.bind(1))
	combine = W.Choice.new(self,Rect2(1144,549,280,55),"Fuse",fuse)
	back = W.Choice.new(self,Rect2(1262,809,274,58),"Back to map",close)
	hide()

func open(r) -> void:
	route = r
	b = r.build
	show()
	select(0 if b.queue else 1)

func close() -> void:
	if armed or first:
		armed = ""
		first = ""
		info = ""
		refresh()
		return
	hide()
	finished.emit(false)

func select(index: int) -> void:
	page = index
	cursor = 0
	first = ""
	armed = ""
	info = ""
	refresh()

func cycle(dir: int) -> void:
	if ids:
		cursor = posmod(cursor+dir,ids.size())
		armed = ""
		info = ""
		refresh()

func refresh() -> void:
	for i in tabs.size():
		tabs[i].primary = page == i
		tabs[i].queue_redraw()
	for card in cards:
		card.hide()
	prev.hide()
	next.hide()
	combine.hide()
	ids = []
	var locked: bool = b.fought or route.turn > 0
	if page == 0:
		ids = b.offer(route)
		for i in ids.size():
			var id: String = ids[i]
			var msg := "Confirm pick" if armed == id else "Take relic"
			if b.slots(route) >= b.cfg.capacity:
				msg = "No slots left"
			var duo := ""
			for d in b.cfg.duos:
				if id in d.requires:
					var other: String = d.requires[1] if d.requires[0] == id else d.requires[0]
					duo = d.name+"   +   "+route.cfg.relics[other].name
			cards[i].set_item(route.cfg.relics[id],msg,duo,armed == id)
	elif page == 1 or page == 4:
		ids = route.relics.duplicate() if page == 1 else b.reclaimable(route)
		if b.ghost_used and page == 4:
			ids = []
		if ids:
			var id: String = ids[cursor]
			var item: Dictionary = route.cfg.relics[id]
			var upgraded: bool = route.events.upgrades.has(id)
			var note: String = "Upgraded" if upgraded else route.events.cfg.benefits[id]
			var verb := "Upgrade   /   %d amber" % b.cfg.upgrade_cost
			if page == 4:
				verb = "Fight for relic"
				note = "Win to reclaim   /   Death ends this run"
			elif b.linked(id):
				verb = "Fused"
				var partner: String = b.pairs[id] if id in b.pairs else b.pairs.find_key(id)
				note = "Paired with "+route.cfg.relics[partner].name
			elif upgraded:
				verb = "Upgraded"
				combine.show()
				combine.caption = "SELECT TO FUSE" if not first else ("CLEAR" if id == first else "FUSE PAIR")
				combine.queue_redraw()
			if armed == id:
				verb = "Confirm   /   "+verb
			cards[0].set_item(item,verb,note,armed == id)
			prev.visible = ids.size() > 1
			next.visible = prev.visible
	else:
		var list: Array = b.cfg.masks if page == 2 else b.cfg.vows
		for i in list.size():
			var item: Dictionary = list[i].duplicate()
			var on: bool = b.mask == item.id if page == 2 else item.id in b.vows
			item.rarity = "Ancestral" if page == 2 else "Vow"
			item.icon = ["skull","mask"][i] if page == 2 else ["drop","claw","sun"][i]
			var note: String = item.feat if page == 2 else ("Active" if item.id in b.vows else "+1 vow tier")
			var verb := "Remove" if on else "Equip"
			if locked:
				verb = "Active" if on else "Run started"
			elif page == 2 and not b.unlocked.has(item.id):
				verb = "Locked"
			cards[i].set_item(item,verb,note,on)
			ids.append(item.id)
	var n := 1 if page in [1,4] else ids.size()
	for i in n:
		cards[i].position = Vector2(584+(i-(n-1)*0.5)*487,194)
	if not ids:
		tabs[page].grab_focus()
	else:
		cards[0].grab_focus()
	queue_redraw()

func fuse() -> void:
	var id: String = ids[cursor]
	armed = ""
	if not first:
		first = id
		info = "Select a second upgraded relic, then choose Fuse pair."
	elif first == id:
		first = ""
		info = ""
	elif b.fuse(route,first,id):
		info = b.last
		first = ""
	refresh()

func use(index: int) -> void:
	if not ids:
		return
	var id: String = ids[cursor if page in [1,4] else index]
	if page in [2,3]:
		if not b.toggle(route,id):
			info = "Complete the feat first. Masks and vows lock when the run begins."
		else:
			info = ""
		refresh()
		cards[index].grab_focus()
		return
	if page == 1 and route.events.upgrades.has(id):
		return
	if page == 0 and b.slots(route) >= b.cfg.capacity:
		info = "Free a slot by fusing two upgraded relics at the Anvil."
		queue_redraw()
		return
	if armed != id:
		armed = id
		refresh()
		cards[index].grab_focus()
		return
	armed = ""
	if page == 4 and b.haunting(route,id):
		hide()
		finished.emit(true)
		return
	if page == 0 and b.pick(route,index):
		info = b.last
		if not b.queue:
			select(1)
			cursor = route.relics.size()-1
			info = b.last
	elif page == 1:
		info = b.last if b.forge(route,id) else "You need more amber."
	refresh()

func handle(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		close()
		return true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			select(event.keycode-KEY_1)
			return true
		if page in [1,4] and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			cycle(1 if event.keycode == KEY_RIGHT else -1)
			return true
	return false

func label_at(y: int,s: String,fs: int,ink: Color,width := 1600) -> void:
	var font := ThemeDB.fallback_font
	while fs > 14 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > width-80:
		fs -= 1
	draw_string(font,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,width,fs,ink)

func _draw() -> void:
	draw_texture_rect(art[route.current().art],Rect2(0,0,1600,900),false,Color("61404c"))
	draw_rect(Rect2(0,0,1600,900),Color("140d19d8"))
	var title: String = ["CHOOSE ONE RELIC","FUSION ANVIL","ANCESTRAL MASKS","DIFFICULTY VOWS","FALLEN HUNTER"][page]
	if page == 0 and b.queue:
		title += "    /    "+route.stages[b.queue[0]].name.to_upper()
	label_at(132,title,30,W.BONE)
	label_at(168,"%d amber     /     %d of %d draft slots     /     Picks left   %d     /     Vow tier %d" % [route.events.amber,b.slots(route),b.cfg.capacity,b.queue.size(),b.vows.size()],19,W.GOLD)
	if not ids:
		label_at(458,"No previous relic to reclaim." if page == 4 else ("Clear a hunt for another pick." if page == 0 else "Take a relic first."),29,W.BONE)
	var caption := "1 to 5 change tabs. Select an item twice to confirm a purchase or pick."
	if page == 1:
		caption = "Fuse two upgraded relics to share one slot. Fused relics cannot be traded."
	if page == 2:
		caption = "Complete the feat to unlock a mask for future runs."
	if page == 3:
		caption = "Each vow adds a tier.   I  Apex lunge    /    II  Lightning or vents    /    III  Eight-way blast"
	if page == 4:
		caption = "Face your last hunter's recorded movement and attacks. One attempt per trail."
	if page in [0,1,4] and armed and route.cfg.has("flavor"):
		caption = route.cfg.flavor.get(armed,"")+"    /    Select again to confirm"
	if first:
		caption = "First relic   /   "+route.cfg.relics[first].name
	label_at(783,info if info else caption,20,W.BONE)
	var duos := PackedStringArray()
	for d in b.cfg.duos:
		if d.requires.all(func(id): return id in route.relics):
			duos.append(d.name)
	label_at(846,"Active   /   "+"    +    ".join(duos) if duos else "1–5   Tabs      /      Arrows   Browse      /      Enter   Select      /      Esc   Back",19,W.SEA,1248)
