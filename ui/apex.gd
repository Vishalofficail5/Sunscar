extends Control
const W = preload("res://ui/widgets.gd")
const RED := Color("e15736")
var h
var nameplate: Label
var hp: Label
var instruction: Label
var action: Label
var badge: Label
var relic: Label
var titles := Control.new()
var caption: Label
var headline: Label
var subhead: Label
var skip: Label
var intro := 0

func build(parent: Control) -> void:
	size = Vector2(1600,900)
	parent.add_child(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	nameplate = W.label(self,Rect2(430,23,736,37),23,"",W.BONE,2,0.9)
	hp = W.label(self,Rect2(529,58,542,29),16,"",W.BONE,1,0.6)
	instruction = W.label(self,Rect2(434,91,732,32),17,"",W.GOLD,1,0.6)
	action = W.label(self,Rect2(461,133,678,32),21,"",W.BONE,1,1.0)
	badge = W.label(self,Rect2(1180,33,311,58),19,"",W.GOLD,1,0.7)
	relic = W.label(self,Rect2(1161,191,396,39),18,"",W.SEA,2,0.7)
	add_child(titles)
	titles.size = size
	titles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	titles.draw.connect(draw_intro)
	caption = W.label(titles,Rect2(150,52,1300,44),22,"",W.GOLD,7,0.8)
	headline = W.label(titles,Rect2(114,607,1372,110),75,"",W.BONE,7,1.6)
	subhead = W.label(titles,Rect2(250,722,1100,50),23,"",W.GOLD,3,0.6)
	skip = W.label(titles,Rect2(1120,826,420,38),17,"ENTER   /   SKIP",W.BONE,2)
	hide()

func sync(hunt, ticks: int) -> void:
	h = hunt
	var e = h.enemy
	var b = e.apex
	visible = b != null
	if not visible:
		return
	intro = ticks
	titles.visible = ticks > 0
	relic.visible = not titles.visible and b.theft != null
	if relic.visible:
		var tag := "STOLEN" if b.theft.stolen else ("LOAN" if b.theft.loan else "AT RISK")
		relic.text = tag+"   /   "+b.theft.title.to_upper()
		relic.add_theme_color_override("font_color",W.GOLD if b.theft.stolen else W.SEA)
	for item in [nameplate,hp,instruction,action,badge]:
		item.visible = not titles.visible
	if titles.visible:
		headline.text = e.cfg.title
		subhead.text = e.cfg.subtitle.to_upper()
		caption.text = b.cfg.get("rank","Apex").to_upper()+"   /   "+h.data.arena.title.to_upper()
		var age: float = e.cfg.intro-ticks
		headline.position.y = 607+25*(1-smoothstep(0,40,age))
		titles.modulate.a = minf(smoothstep(0,16,age),smoothstep(0,19,ticks))
		queue_redraw()
		return
	var phase: Dictionary = b.cfg.phases[b.phase]
	nameplate.text = "%s   /   %s" % [e.cfg.title,phase.name.to_upper()]
	hp.text = "%d   /   %d" % [e.hp,e.cfg.health]
	var part: Dictionary = b.part_at(e,h.pos.direction_to(e.pos))
	var part_labels := PackedStringArray()
	for slot in b.cfg.parts:
		var n: int = b.parts[slot.id]
		var text: String = slot.name.to_upper()+("  ×%d" % n if n else "  −")
		part_labels.append("[ "+text+" ]" if slot.id == part.id else text)
	instruction.text = "      ".join(part_labels)
	instruction.add_theme_color_override("font_color",W.SEA if b.parts[part.id] else W.GOLD)
	badge.text = ("PRACTICE" if b.practice else b.cfg.get("rank","Apex").to_upper())+"    /    %02d" % (b.phase+1)
	action.text = ""
	if e.mode == "transition":
		action.text = "THE RING CLOSES   /   MOVE IN"
		if b.snare or b.rod or b.disc or b.wave or b.tide or b.orbit or b.fuse:
			action.text = b.cfg.arena.warning_text
		if b.cfg.arena.get("rising_lava",false):
			action.text = "LAVA RISING   /   MOVE IN"
		if b.theft and b.phase == b.theft.phase:
			action.text = b.theft.title.to_upper()+" STOLEN   /   MOVE IN"
	elif b.fuse and e.mode=="windup" and e.cfg.attack.kind=="fuse":
		action.text = "LURE THE MARK UNDER KILNFANG"
		if b.fuse.marks.size()>1:
			action.text = "TWO MARKS   /   BAIT THE SECOND"
		if b.fuse.locked:
			action.text = "LOCKED   /   DASH OUT" if b.fuse.covers(h.pos) else "STAY CLEAR"
	elif b.fuse and b.fuse.reward and e.mode=="stunned":
		action.text = "BACKFIRE   /   STRIKE NOW"
	elif b.orbit and b.orbit.active:
		var band = b.orbit
		var hint := "HOLD THE STAR BAND"
		if not band.inside(h.pos):
			hint = "MOVE OUT TO THE STARS" if h.pos.distance_to(band.center)<band.radius else "MOVE IN TO THE STARS"
		if band.binary:
			hint = ("2/2   " if band.second else "1/2   ")+hint
		action.text = hint
	elif b.orbit and b.orbit.reward and e.mode=="stunned":
		action.text = "ALIGNED   /   STRIKE NOW"
	elif b.tide and b.tide.active:
		var t = b.tide
		var prompt := "GET TO DRY LAND" if t.charged_water else "ENTER THE WATER"
		if t.safe(h):
			prompt = "STAY ON DRY LAND" if t.charged_water else "STAY IN WATER"
		if b.outside:
			prompt = "MOVE IN   /   "+("LAND" if t.charged_water else "WATER")
		if t.reverse:
			prompt = ("2/2   " if t.second else "1/2   ")+prompt
		action.text = prompt
	elif b.tide and b.tide.reward and e.mode=="stunned":
		action.text = "BACKLASH   /   STRIKE NOW"
	elif b.wave and b.wave.active:
		var prefix := ""
		if b.wave.echo:
			prefix = "2/2   " if b.wave.second else "1/2   "
		action.text = prefix+("HOLD THE GAP" if b.wave.inside(h.pos) else "MOVE INTO THE GREEN GAP")
		if b.outside:
			action.text = "MOVE IN   /   FIND GREEN GAP"
	elif b.wave and b.wave.reward and e.mode=="stunned":
		action.text = "SILENCED   /   STRIKE NOW"
	elif e.mode=="casting" and b.disc:
		var d = b.disc
		action.text = "RETURN PASS   /   STEP ASIDE" if d.inbound else "BLADE OUT   /   STEP ASIDE"
		if d.spin_window(h):
			action.text = "SPIN NOW   /   REFLECT"
		if d.reflected:
			action.text = "REFLECTED"
	elif b.disc and b.disc.reward and e.mode=="stunned":
		action.text = "STUNNED   /   STRIKE NOW"
	elif b.outside and e.mode != "windup":
		action.text = b.cfg.arena.get("warning_text","BURNING RIM   /   MOVE IN")
	elif e.mode in ["windup","leap","rush"]:
		action.text = e.cfg.attack.name.to_upper()
		if e.cfg.attack.has("feint") and e.left > e.cfg.rise_lead:
			action.text += "   /   FEINT   /   WAIT"
		elif e.cfg.attack.get("wake",false):
			if e.mode == "leap" and e.left <= h.player.parry:
				action.text += "   /   PARRY NOW"
			else:
				action.text += "   /   PARRY LANDING OR MOVE OUT"
		elif e.cfg.attack.kind == "disc":
			action.text = "TWIN BLADES   /   STEP ASIDE" if b.disc.ends.size()>1 else "STEP ASIDE OR SPIN TO REFLECT"
		elif e.cfg.attack.kind == "bolt":
			var step := ""
			if b.rod.relay:
				step = "2/2   " if b.rod.second else "1/2   "
			action.text = step+("HOLD THE RUNE" if b.rod.inside(h.pos) else "STAND ON THE BLUE RUNE")
		elif e.cfg.attack.kind == "snare":
			if b.snare.pods.size()>1:
				action.text = "ESCAPE BOTH RINGS"
			else:
				action.text += "   /   DASH OUT"
		elif e.cfg.attack.kind == "quake":
			action.text += "   /   PARRY NOW" if e.left <= h.player.parry else "   /   PARRY AT IMPACT"
		elif e.cfg.attack.has("pull"):
			action.text += "   /   DASH OUT"
		elif e.cfg.attack.kind == "flare":
			action.text += "   /   DODGE"
	elif b.rod and b.rod.reward and e.mode == "stunned":
		action.text = "OVERLOADED   /   STRIKE NOW"
	elif b.rod and b.rod.flash and b.rod.returned:
		action.text = "ONE BOLT RETURNED"
	elif b.snare and b.snare.snapped and e.mode == "stunned":
		action.text = "VINES SNAPPED   /   STRIKE NOW"
	elif b.snare and b.snare.slow_left:
		action.text = "SLOWED   /   DODGE TO MOVE"
	elif b.wake and b.wake.quenched:
		action.text = "PARRY   /   FIRE EXTINGUISHED"
	elif b.wake and b.wake.fires and h.ticks < b.wake.fires.back().start:
		action.text = "FIRE TRAIL   /   STEP CLEAR"
	elif b.notice_left > 0:
		action.text = b.broken_notice
	elif e.mode == "recover" and b.parts[part.id]:
		action.text = "CHARGE   /   "+part.name.to_upper()
	queue_redraw()

func draw_intro() -> void:
	titles.draw_rect(Rect2(0,0,1600,145),Color("120e17ef"))
	titles.draw_rect(Rect2(0,595,1600,305),Color("160f1bf2"))
	for y in [144,595]:
		titles.draw_line(Vector2(0,y),Vector2(1600,y),W.GOLD,2)
	W.crest(titles,Vector2(800,807),23,W.GOLD)
	for s in [-1,1]:
		titles.draw_line(Vector2(800+34*s,807),Vector2(800+133*s,807),W.GOLD,2)

func _draw() -> void:
	if not h or intro or not h.enemy.apex:
		return
	var e = h.enemy
	W.Ornament.plaque(self,Rect2(428,19,744,108),Color("1c101cf5"),W.GOLD,22)
	W.Ornament.plaque(self,Rect2(1196,27,280,72),Color("231621ed"),W.GOLD)
	if (e.apex.wake or e.apex.snare or e.apex.rod or e.apex.disc or e.apex.wave or e.apex.tide or e.apex.orbit or e.apex.fuse) and not action.text.is_empty():
		W.Ornament.plaque(self,Rect2(522,130,556,38),Color("230f19e8"),Color("f6a94b"),12)
	if relic.visible:
		W.Ornament.plaque(self,Rect2(1170,190,378,41),Color("0d172aee"),W.GOLD if e.apex.theft.stolen else W.SEA,12)
	var start := Vector2(465,60)
	draw_rect(Rect2(start,Vector2(670,26)),Color("100914"))
	var fill := Color(e.cfg.bar) if e.cfg.has("bar") else RED
	var width: float = 666*float(e.hp)/e.cfg.health
	if width > 0:
		draw_rect(Rect2(start+Vector2(2,2),Vector2(width,22)),fill.darkened(0.23))
		draw_rect(Rect2(start+Vector2(2,2),Vector2(width,9)),fill)
		draw_line(start+Vector2(2,2),start+Vector2(2+width,2),W.GOLD,2)
	for phase in e.cfg.phases:
		if phase.at == 1:
			continue
		var mid := start+Vector2(2+666*phase.at,0)
		draw_line(mid,mid+Vector2(0,26),W.DARK,6)
		draw_line(mid,mid+Vector2(0,26),W.GOLD,2)
		draw_colored_polygon(PackedVector2Array([mid+Vector2(-6,-2),mid+Vector2(6,-2),mid+Vector2(0,7)]),W.GOLD)
	for side in [-1,1]:
		var p := Vector2(800+side*355,73)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-14),p+Vector2(10,0),p+Vector2(0,14),p-Vector2(10,0)]),W.GOLD)
		draw_circle(p,6,W.DARK)
		if e.apex.orbit:
			draw_arc(p,12,0,TAU,24,fill,3,true)
			for axis in [Vector2.UP,Vector2.RIGHT]:
				draw_line(p-17*axis,p+17*axis,W.BONE,3,true)
		elif e.apex.fuse:
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-22),p+Vector2(9,3),p+Vector2(0,13),p+Vector2(-9,3)]),fill)
			draw_circle(p,4,W.BONE)
		elif e.apex.tide:
			for i in 3:
				var q := p+Vector2(0,(i-1)*10)
				draw_polyline(PackedVector2Array([q-Vector2(12,0),q-Vector2(4,3),q+Vector2(4,3),q+Vector2(12,0)]),fill,4,true)
		elif e.apex.wave:
			for i in 3:
				var q := p+Vector2(side*i*7,0)
				draw_line(q-Vector2(0,15-i*4),q+Vector2(0,15-i*4),fill,4,true)
		elif e.apex.disc:
			draw_arc(p,12,-1.3,3.9,20,fill,4,true)
			draw_circle(p,4,W.BONE)
		elif e.apex.rod:
			var bolt := PackedVector2Array([p+Vector2(6,-23),p+Vector2(-10,3),p+Vector2(-2,3),p+Vector2(-6,23),p+Vector2(10,-4),p+Vector2(2,-4)])
			draw_colored_polygon(bolt,Color("78f5ff"))
		elif e.apex.snare:
			for s in [-1,1]:
				var tip := p+Vector2(side*22,s*22)
				draw_colored_polygon(PackedVector2Array([p,tip,p+Vector2(16*side,4*s)]),fill)
			draw_circle(p,4,Color("cbff51"))
		elif e.apex.wake:
			for s in [-1,1]:
				var ray := Vector2(side*27,s*15)
				draw_colored_polygon(PackedVector2Array([p,p+ray,p+Vector2(7*side,12*s)]),fill)
			draw_circle(p,4,W.BONE)
		elif e.apex.theft:
			draw_arc(p,14,-1.3,4.4,22,fill,4,true)
			draw_circle(p,6,Color("efdcff"))
			draw_circle(p+Vector2(-2,-2),2,Color.WHITE)
		elif e.cfg.has("bar"):
			for s in [-1,1]:
				var tip := p+Vector2(side*12,s*24)
				draw_colored_polygon(PackedVector2Array([tip,p+Vector2(-8,s*8),p+Vector2(8,s*8)]),W.BONE)
			draw_circle(p,4,fill)
