extends Node2D
const Hunt = preload("res://simulation/hunt.gd")
const W = preload("res://ui/widgets.gd")
var layer := Control.new()
var fight := Control.new()
var cover := preload("res://ui/cover.gd").new()
var theme_cast: Texture2D
var other_cast: Texture2D
var reward := ""
var earned: Label
var intro := 0
var ending := 0
var apex := preload("res://ui/apex.gd").new()
var skills := preload("res://ui/advanced.gd").new()
var ribbon := preload("res://ui/ribbon.gd").new()
var mine: W.Health
var theirs: W.Health
var time: Label
var stats: Label
var chain: Label
var prompt: Label
var notice: Label
var medicine: Label
var teeth_badge: Label
var shrine_prompt: Label
var reward_banner: Label
var teeth_count := 0
var max_hp_cap := 300
var forge_cost := 2
var reward_banner_text := ""
var reward_banner_ticks := 0
var hint: Label
var region_name: Label
var objective: Label
var build_state: Label
var lock_status: Label
var end_box := Control.new()
var verdict: Label
var detail: Label
var retry: Button
var keys: Dictionary
var dodge: Label
var spin: Label
var captions: Array[Label] = []
var lesson_keys: Label
var lesson_bar := ColorRect.new()
var instructions := Control.new()
var task: Label
var instruction: Label
var words: Dictionary
const Training = preload("res://simulation/training.gd")
const TEETH_BADGE_RECT := Rect2(29, 171, 360, 36)
const SHRINE_PROMPT_RECT := Rect2(530, 622, 540, 48)
const REWARD_BANNER_RECT := Rect2(430, 180, 740, 44)
const BUILD_STATE_BASE_Y: float = 121.0
const BUILD_STATE_HEAL_Y: float = 214.0
signal retry_requested
signal home_requested

func _make_plaque_style(border_color: Color, bg_color: Color = Color("211621f5")) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = bg_color
	panel.border_color = border_color
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(10)
	return panel

func setup(cfg: Dictionary, art: Dictionary, ui: Dictionary) -> void:
	add_child(layer)
	layer.size = Vector2(1600,900)
	layer.theme = art.theme
	layer.add_child(fight)
	fight.size = layer.size
	ribbon.art = art
	fight.add_child(ribbon)
	ribbon.size = layer.size
	theme_cast = art.cast
	other_cast = art.rivals
	keys = cfg.controls.duplicate()
	skills.setup(fight,keys)
	mine = W.Health.new(fight,art.cast,false,"Hunter",int(cfg.hunter.health))
	mine.configure_trail(ui.get("hp_trail",{}))
	theirs = W.Health.new(fight,art.cast,true,cfg.enemy.name,int(cfg.enemy.health))
	theirs.configure_trail(ui.get("hp_trail",{}))
	stats = W.label(fight,Rect2(110,802,190,36),22,"",W.BONE,1,0.9)
	chain = W.label(fight,Rect2(110,840,190,27),17,"",W.GOLD,1)
	time = W.label(fight,Rect2(690,826,220,46),32,"",W.BONE,2,1.0)
	region_name = W.label(fight,Rect2(690,807,220,23),14,cfg.arena.title.to_upper(),W.GOLD,2)
	prompt = W.label(fight,Rect2(0,0,322,40),22,"",W.SEA,1,1.0)
	notice = W.label(fight,Rect2(597,30,406,46),24,"",W.BONE,1,0.7)
	medicine = W.label(fight,Rect2(29,122,360,43),20,"",W.SEA,1)
	medicine.add_theme_stylebox_override("normal", _make_plaque_style(W.GOLD))
	teeth_badge = W.label(fight, TEETH_BADGE_RECT, 16, "", W.GOLD, 1)
	teeth_badge.add_theme_stylebox_override("normal", _make_plaque_style(W.GOLD))
	teeth_badge.hide()
	shrine_prompt = W.label(fight, SHRINE_PROMPT_RECT, 19, "", W.SEA, 1, 0.9)
	shrine_prompt.add_theme_stylebox_override("normal", _make_plaque_style(W.GOLD))
	shrine_prompt.hide()
	reward_banner = W.label(fight, REWARD_BANNER_RECT, 18, "", W.BONE, 1, 0.9)
	reward_banner.add_theme_stylebox_override("normal", _make_plaque_style(W.SEA, Color("231620f5")))
	reward_banner.hide()
	hint = W.label(fight,Rect2(500,690,600,54),19,"Move or attack to begin    /    F1 pauses",W.BONE,1)
	build_state = W.label(fight,Rect2(18,121,405,33),17,"",W.SEA,1)
	build_state.add_theme_color_override("font_outline_color",W.DARK)
	build_state.add_theme_constant_override("outline_size",7)
	objective = W.label(fight,Rect2(433,20,734,48),21,"",W.BONE,1)
	objective.add_theme_color_override("font_outline_color",W.DARK)
	objective.add_theme_constant_override("outline_size",9)
	lock_status = W.label(fight,Rect2(1200,151,274,32),17,"",W.BONE,1,0.8)
	lock_status.add_theme_color_override("font_outline_color",W.DARK)
	lock_status.add_theme_constant_override("outline_size",6)
	dodge = W.label(fight,Rect2(1229,799,70,30),18,"")
	spin = W.label(fight,Rect2(1465,799,70,30),18,"")
	for i in 3:
		captions.append(W.label(fight,Rect2(1206+118*i,851,116,32),17,"",W.BONE,0,0.75))
	words = ui.menu
	fight.add_child(instructions)
	instructions.position = Vector2(430,15)
	instructions.size = Vector2(740,104)
	instructions.draw.connect(func():
		W.Ornament.plaque(instructions,Rect2(0,0,740,104),Color("211621f1"),W.GOLD))
	task = W.label(instructions,Rect2(10,7,720,29),19,"",W.GOLD,1)
	instruction = W.label(instructions,Rect2(6,39,728,30),18,"")
	instructions.add_child(lesson_bar)
	lesson_bar.position = Vector2(29,102)
	lesson_bar.size = Vector2(0,5)
	lesson_bar.color = W.SEA
	lesson_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lesson_keys = W.label(instructions,Rect2(6,73,728,24),15,"[%s] Repeat      [%s] Main menu" % [keys.retry,keys.exit],W.SEA)
	apex.build(layer)
	build_result(ui.menu)
	layer.add_child(cover)
	cover.setup(ui.menu,keys)
	show_menu()

func build_result(words: Dictionary) -> void:
	layer.add_child(end_box)
	end_box.size = layer.size
	end_box.draw.connect(func():
		end_box.draw_rect(Rect2(Vector2.ZERO,layer.size),Color("120c1a9c"))
		W.Ornament.plaque(end_box,Rect2(456,262,688,376),Color("231620fa"),W.GOLD,25)
		W.crest(end_box,Vector2(800,334),44,W.GOLD))
	earned = W.label(end_box,Rect2(469,494,662,28),17,"",W.SEA,1)
	verdict = W.label(end_box,Rect2(460,383,680,72),45,"",W.BONE,2,1)
	detail = W.label(end_box,Rect2(464,460,672,36),21,"",W.GOLD)
	retry = W.Choice.new(end_box,Rect2(505,527,284,66),words.retry,retry_requested.emit,true)
	W.Choice.new(end_box,Rect2(811,527,284,66),words.home,home_requested.emit)
	end_box.hide()

func refresh_keys(controls: Dictionary) -> void:
	const SHORT := {"Backspace":"Bksp","Escape":"Esc","PageUp":"PgUp","PageDown":"PgDn",
		"Delete":"Del","Insert":"Ins","CapsLock":"Caps","PrintScreen":"PrtSc","ScrollLock":"ScrLk",
		"NumLock":"Num","Left":"Left","Right":"Right","Space":"Space"}
	for action in controls:
		var raw: String = controls[action]
		keys[action] = SHORT.get(raw,raw if raw.length()<=6 else raw.left(3)+"…"+raw.right(2))
	cover.rebind(keys)
	lesson_keys.text = "[%s] Repeat     /     [%s] Menu     /     F1 Settings" % [keys.retry,keys.exit]

func show_menu() -> void:
	apex.hide()
	fight.hide()
	end_box.hide()
	cover.show_home()

func show_fight() -> void:
	cover.hide()
	end_box.hide()
	fight.show()

func update_hunt(h: Hunt, started: bool, enemy_foot: Vector2, player_foot: Vector2, course: Training = null) -> void:
	if cover.visible:
		return
	if end_box.visible:
		return
	apex.sync(h,intro)
	fight.visible = intro == 0
	if intro > 0:
		return
	theirs.visible = not h.data.get("dojo",false) and not h.enemy.apex and (not h.challenge or h.enemy.hp > 0)
	skills.sync(h)
	var has_boons: bool = h.boons != null and not h.boons.unlocked.is_empty()
	build_state.visible = h.powers != null or has_boons
	build_state.position.y = BUILD_STATE_HEAL_Y if h.data.has("heal") else BUILD_STATE_BASE_Y
	if h.powers:
		var p := h.powers
		var tags := PackedStringArray()
		if p.mask == "bone" or p.shield:
			tags.append("Shield %d" % p.shield+("  %.1fs" % (p.recharge/60.0) if p.recharge else ""))
		if p.mask == "hunter":
			tags.append("Hunter mask")
		if p.vows:
			tags.append("Tier %d" % p.vows.size())
		if p.ash:
			tags.append("Ash")
		if p.mud:
			tags.append("Root")
		build_state.text = "  /  ".join(tags)
	elif has_boons:
		build_state.text = h.boons.badge_text()
	if theirs.title != h.enemy.cfg.name or theirs.maximum != h.enemy.cfg.health:
		theirs.title = h.enemy.cfg.name
		theirs.maximum = int(h.enemy.cfg.health)
		theirs.sheet = theme_cast if h.enemy.cfg.pose <= 4 else other_cast
		theirs.pose = h.enemy.cfg.pose
		theirs.queue_redraw()
	lock_status.text = "[%s]  %s" % [keys.lock, "LOCKED" if h.target_locked else "LOCK TARGET"]
	if h.ecology:
		lock_status.text = "[%s] %s   [%s] Next" % [keys.lock,"Locked" if h.target_locked else "Lock",keys.cycle]
	lock_status.visible = not h.challenge or h.enemy.hp > 0
	lock_status.modulate = W.SEA if h.target_locked else Color.WHITE
	if mine.maximum != int(h.player.health):
		mine.maximum = int(h.player.health)
		mine.queue_redraw()
	if mine.value != h.hp:
		mine.set_hp(h.hp)
		mine.queue_redraw()
	if theirs.value != h.enemy.hp:
		theirs.set_hp(h.enemy.hp)
		theirs.queue_redraw()
	ribbon.h = h
	ribbon.start = started
	ribbon.queue_redraw()
	region_name.text = h.data.arena.title.to_upper()
	var seconds := ceili(h.data.arena.seconds - h.ticks / 60.0)
	time.text = "%02d:%02d" % [seconds/60, seconds%60]
	time.modulate = Color("ff9866") if seconds <= 10 else Color.WHITE
	medicine.visible = h.data.has("heal")
	if medicine.visible:
		medicine.text = "[%s]  HEAL   %d / %d" % [h.data.heal.key,h.materials,h.data.heal.capacity]
		if h.healing:
			medicine.text += "    %.1fs" % (h.healing*h.DT)
	teeth_badge.visible = h.data.has("heal")
	if teeth_badge.visible:
		teeth_badge.text = "TEETH  %d   ·   MAX HP  %d/%d" % [teeth_count, int(h.player.health), max_hp_cap]
	var at_shrine: bool = h.data.has("path") and h.pos.distance_to(h.Stages.position(h.data.path, h.data.path.shrine)) <= float(h.data.get("shrine_radius", h.data.path.touch))
	shrine_prompt.visible = at_shrine and h.result == ""
	if shrine_prompt.visible:
		if teeth_count >= forge_cost:
			shrine_prompt.text = "[E]  SHRINE FORGE   ·   %d TEETH" % teeth_count
			shrine_prompt.add_theme_color_override("font_color", W.SEA)
		else:
			shrine_prompt.text = "[E]  SHRINE FORGE   ·   NEED %d TEETH" % forge_cost
			shrine_prompt.add_theme_color_override("font_color", W.GOLD)
	reward_banner.visible = reward_banner_ticks > 0 and not reward_banner_text.is_empty() and h.result == ""
	if reward_banner.visible:
		reward_banner.text = reward_banner_text
	if h.data.has("path"):
		if h.enemy.hp <= 0:
			theirs.hide()
			lock_status.hide()
		time.text = "GATE  →"
		time.modulate = Color.WHITE
		if h.saved:
			medicine.text += "    SAVED"
	stats.text = "%05d" % h.score
	chain.text = "CHAIN   × %d" % h.chain
	dodge.text = "%.1f" % (h.dodge_cd/60.0) if h.dodge_cd else ""
	spin.text = "%.1f" % (h.spin_cd/60.0) if h.spin_cd else ""
	captions[0].text = keys.dodge
	captions[1].text = "Release" if h.action == "spear" and h.age >= h.spear.charge_ticks else keys.attack
	captions[2].text = keys.spin
	hint.visible = not started
	prompt.visible = h.counter_left > 0 and h.result == ""
	prompt.text = "COUNTER   /   %s" % keys.attack if h.can_counter() else "COUNTER   /   Move closer"
	if not h.result and not course:
		if h.enemy.mode == "stagger" and h.action != "execute":
			prompt.visible = true
			prompt.text = "[%s]  EXECUTE" % keys.execute if h.advanced.can_execute(h) else "STAGGER   /   Move closer"
		elif h.advanced.weapon == "pinned":
			prompt.visible = true
			prompt.text = "[%s]  RIP OUT    %.1f" % [keys.dodge,h.enemy.left/60.0]
		elif h.advanced.weapon != "held":
			prompt.visible = false
	var py := enemy_foot.y-227
	if py < 182:
		py = enemy_foot.y+27
	prompt.position = Vector2(clampf(enemy_foot.x-161,6,1272),py)
	notice.visible = h.notice_left > 0 and h.result == ""
	notice.text = h.feedback
	notice.position.y = 30 if minf(enemy_foot.y,player_foot.y)>260 else 679
	instructions.visible = course != null
	if course:
		time.text = "%d / %d" % [course.index+1,course.cfg.lessons.size()]
		time.modulate = Color.WHITE
		var progress := 0.0
		if course.lesson.id=="counter":
			progress = float(h.counter_left)/h.player.counter_window
		elif course.lesson.id=="charge" and h.action=="spear":
			progress = minf(1.0,float(h.age)/h.spear.charge_ticks)
		elif course.lesson.id=="move":
			progress = minf(1.0,course.travel/course.cfg.travel)
		elif course.lesson.id=="combo":
			progress = course.strikes/3.0
		lesson_bar.size.x = 682*progress
		if course.lesson.id=="dojo":
			time.text = "∞"
		task.text = course.lesson.label.to_upper()
		if course.lesson.id == "combo":
			task.text += "    %d / 3" % course.strikes
		instruction.text = course.message if course.message else course.lesson.hint.format(keys)
		notice.position.y = 656
	if h.enemy.apex:
		notice.position.y = 674
		hint.text = "Practice   /   %s retry   /   %s menu" % [keys.retry,keys.exit] if h.enemy.apex.practice else "Hold attack to break parts    /    Move to begin"
		if h.enemy.apex.theft and h.enemy.apex.theft.loan and not h.enemy.apex.theft.stolen and not h.enemy.apex.practice:
			hint.text = h.enemy.apex.theft.title+"   /   "+h.enemy.apex.theft.item.text
		if h.enemy.mode == "stagger" and h.advanced.can_execute(h):
			prompt.text = "[%s]  FINISHER" % keys.execute
		if h.enemy.hp <= 0 and ending < h.enemy.cfg.death:
			apex.hide()
			fight.hide()
			return
	else:
		hint.text = "%s cycles targets    /    Move to begin" % keys.cycle if h.ecology else "Move or attack to begin    /    F1 pauses"
	if h.terrain and not h.enemy.apex:
		hint.text = h.terrain.region.hint
	objective.visible = h.challenge != null
	if h.challenge:
		objective.position.y = 191 if h.enemy.apex else 23
		objective.text = h.challenge.prompt(h)
		hint.text = "Move to begin   /   "+h.challenge.cfg.title
		notice.position.y = 680
	if h.data.has("path"):
		hint.text = "Follow the pass right   /   Reach the boss gate"
	if h.result and not end_box.visible:
		apex.hide()
		end_box.show()
		fight.hide()
		verdict.text = h.result.to_upper()
		detail.text = "Score   %d      /      Chain   ×%d      /      %.1f s" % [h.score,h.chain,h.ticks/60.0]
		retry.caption = (words.start if course else words.retry).to_upper()
		if h.enemy.apex:
			var b = h.enemy.apex
			if b.practice:
				verdict.text = "PRACTICE   /   "+("WON" if h.enemy.hp == 0 else "ENDED")
				detail.text = "No rewards   /   Retry this phase or return to the menu"
			elif h.enemy.hp == 0:
				verdict.text = "APEX SLAIN"
				detail.text = "Score   %d    /    Fossils   %d    /    %.1f s" % [h.score,b.fossils.size(),h.ticks/60.0]
		if course:
			detail.text = course.cfg.reward
		earned.text = "Unlocked   /   "+reward if not reward.is_empty() else ""
		if h.enemy.apex and h.enemy.apex.theft and h.enemy.apex.theft.returned and not h.enemy.apex.practice:
			var prize: String = h.enemy.apex.theft.title+" recovered"
			if h.enemy.apex.theft.loan:
				prize += "   /   Loan ends"
			earned.text = prize+("   /   "+earned.text if earned.text else "")
		if h.terrain and not h.data.get("quick",false):
			retry.caption = "WORLD MAP"
			if h.result == "Hunt complete" and not h.enemy.apex:
				var notes := PackedStringArray()
				if h.terrain.opened:
					notes.append("Wall opened")
				if not h.terrain.hurt:
					notes.append("Flawless")
				if notes:
					earned.text = "   /   ".join(notes)
		if h.challenge:
			if h.result == "Hunt complete":
				verdict.text = "APEX DRIVEN OFF" if h.challenge.cfg.fight == "ambush" else "EVENT COMPLETE"
				earned.text = h.challenge.reward_text()
			elif h.hp > 0:
				earned.text = "No reward   /   The trail continues"
		if h.data.has("heal"):
			if h.result != "Hunt complete" or not h.data.get("finale",false):
				end_box.hide()
				return
			retry.caption = "MAIN MENU"
		retry.queue_redraw()
		retry.grab_focus()
