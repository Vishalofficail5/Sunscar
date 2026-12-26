extends Control
const W = preload("res://ui/widgets.gd")
var keys: Dictionary
var h
var fury: Label
var poise: Label
var spear: Label
var status: Label

func setup(parent: Control, controls: Dictionary) -> void:
	keys = controls
	parent.add_child(self)
	size = parent.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fury = W.label(self,Rect2(348,805,302,35),19,"",W.GOLD,1,0.65)
	poise = W.label(self,Rect2(1208,102,257,28),15,"",W.BONE,1,0.55)
	spear = W.label(self,Rect2(941,807,246,32),18,"",W.BONE,0,0.7)
	status = W.label(self,Rect2(938,840,252,24),15,"",W.SEA)

func sync(hunt) -> void:
	h = hunt
	visible = not h.training
	if not visible:
		return
	var a = h.advanced
	var e = h.enemy
	if a.burst:
		fury.text = "FURY    %.1f s" % (a.burst/60.0)
	elif a.fury == a.cfg.fury.maximum:
		fury.text = "[%s]  UNLEASH FURY" % keys.fury
	else:
		fury.text = "[%s]  FURY     %d / %d" % [keys.fury,a.fury,a.cfg.fury.maximum]
	poise.visible = (not h.challenge and not h.data.has("path")) or e.hp > 0
	poise.text = "POISE   %d" % e.poise
	if e.mode == "stagger":
		poise.text = "STAGGER   %.1f s" % (e.left/60.0)
	elif e.cfg.has("armor") and not e.broken:
		poise.text += "    /    FRONT ARMOR"
	spear.text = "[%s]  THROW SPEAR" % keys.toss
	status.text = "Pin against a wall"
	if h.kit.ability.kind != "pin":
		spear.text = h.kit.weapon.name.to_upper()
		status.text = h.kit.weapon.skill
	if h.kit.weapon:
		status.text = h.kit.style.name
		if h.kit.armor:
			status.text = "Stonehide   %.1f s" % (h.kit.armor/60.0)
		elif h.kit.event_left:
			status.text = h.kit.event
		elif e.bleed:
			status.text = "Bleed   ×%d" % e.bleed
	if a.weapon != "held":
		spear.text = "[%s]  %s" % [keys.dodge,"RIP OUT" if a.weapon == "pinned" else "RETRIEVE"]
		status.text = "Shove  /  Kick"
	if a.in_pit(h.pos):
		status.text = "Tar slows movement"
	if h.action == "execute":
		spear.text = "EXECUTION"
		status.text = "+%d health" % a.cfg.execute.heal if a.cfg.execute.heal else "Healing sealed"
	queue_redraw()

func meter(x: float, y: float, width: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(x,y,width,9),Color("120c17"))
	if ratio > 0:
		draw_rect(Rect2(x+1,y+1,(width-2)*ratio,7),color)
		draw_rect(Rect2(x+1,y+1,(width-2)*ratio,2),color.lightened(0.34))
	for i in range(1,5):
		draw_line(Vector2(x+i*width/5,y),Vector2(x+i*width/5-3,y+9),W.DARK,2)

func _draw() -> void:
	if not h or h.training:
		return
	var a = h.advanced
	var e = h.enemy
	W.Ornament.plaque(self,Rect2(342,802,314,75),Color("241724ee"),W.GOLD)
	W.Ornament.plaque(self,Rect2(936,802,256,75),Color("241724ee"),W.GOLD)
	if poise.visible:
		W.Ornament.plaque(self,Rect2(1196,98,280,52),Color("241724ef"),Color("be8748"),10)
	var ratio: float = float(a.burst)/a.cfg.fury.duration if a.burst else float(a.fury)/a.cfg.fury.maximum
	meter(362,848,274,ratio,Color("ff7b3c") if a.burst else W.GOLD)
	if poise.visible:
		meter(1211,131,250,float(e.poise)/e.cfg.poise,W.SEA)
