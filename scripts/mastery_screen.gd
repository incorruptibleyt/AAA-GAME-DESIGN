class_name MasteryScreen
extends ColorRect
## A hero's Mastery screen (from the Heroes screen): their mastery bar, all twenty levels with
## what each gives and the looks it unlocks (earned ones ticked, the next one lit), and the
## way to the Style screen.
##
## Version 132: Training, where spare coins go. HeroMastery.TRAIN_COST coins buy
## HeroMastery.TRAIN_POINTS points for this hero, a few times a day (only on the title, for a
## hero you own, below level 20). The bar fills right here, and a level reached turns STYLE
## into NEW LOOK.

signal style(id: String)
## The new looks of level `lv`, worn on the Style screen (as the end screen's SEE NEW LOOKS).
signal see_new(id: String, lv: int)
signal train(id: String)
signal closed

const DIM := Color(0.6, 0.58, 0.66)
const SOFT := Color(0.76, 0.74, 0.82)
const TEXT := Color(0.88, 0.87, 0.92)
const DONE := Color(0.45, 0.85, 0.5)

var _id := ""
var _title: Label
var _bar: MasteryBar
var _how: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _style_row: PanelContainer
var _style_text: Label
var _style_btn: Button
## The level whose looks SEE NEW LOOK shows (0: the button says STYLE).
var _new_level := 0
var _train_row: PanelContainer
var _train_text: Label
var _train_btn: Button
var _train_price: Label
var _train_coin: Control


func _init() -> void:
	color = Color(0.03, 0.02, 0.05, 1.0)
	Hud.backdrop(self, "hall")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var col := VBoxContainer.new()
	Hud.full(col)
	col.offset_left = 18
	col.offset_right = -18
	col.offset_top = 22
	col.offset_bottom = -22
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	# Version 125 (audit #8): clear of a notch, camera hole or rounded corners.
	visibility_changed.connect(func(): if visible: Hud.safe_pad(col))
	_title = Hud.label("MASTERY", 38, Color(1, 0.85, 0.55))
	col.add_child(_title)
	# (Dec 24: the bar and its words stood bare on the lit stone wall and could hardly be read;
	# they sit on a dark card of their own now, over the wall's banners.)
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.12, 0.95)
	sb.border_color = Color(0.62, 0.55, 0.78, 0.5)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.content_margin_left = 12
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 8
	top.add_theme_stylebox_override("panel", sb)
	col.add_child(top)
	var head := VBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 2)
	top.add_child(head)
	_bar = MasteryBar.new()
	_bar.custom_minimum_size = Vector2(0, 92)
	head.add_child(_bar)
	# (v617, the copy pass: it ran edge to edge over the backdrop; shorter, in an even column)
	_how = Hud.label("%d points for each room cleared with this hero, %d for a boss. Never lost." % [HeroMastery.ROOM_POINTS, HeroMastery.BOSS_POINTS], 16, SOFT)
	_how.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Hud.balance(_how, 440.0)
	head.add_child(_how)
	_style_row = _build_style_row()
	col.add_child(_style_row)
	_train_row = _build_train_row()
	col.add_child(_train_row)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(Hud.scroll_window(_scroll))   # version 227: the same window as the Armory
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	var back := Hud.button("BACK", 24)
	back.custom_minimum_size = Vector2(180, 72)   # version 122: BACK in the same corner on every screen
	back.pressed.connect(func():
		visible = false
		closed.emit())
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_child(back)
	col.add_child(box)


func _build_style_row() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Color(1, 0.8, 0.45, 0.6)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	panel.add_child(h)
	_style_text = Hud.label("", 17, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_style_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_style_text)
	var b := Hud.button("STYLE", 22)
	b.custom_minimum_size = Vector2(150, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		Sfx.play("click")
		if _new_level > 0:
			see_new.emit(_id, _new_level)
		else:
			style.emit(_id))
	h.add_child(b)
	_style_btn = b
	return panel


## Training: "+60 points" and how many are left today, and a green button with the price.
func _build_train_row() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.11, 0.09, 0.95)
	sb.border_color = Color(0.45, 0.85, 0.5, 0.55)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	panel.add_child(h)
	_train_text = Hud.label("", 17, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_train_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_train_text)
	# A chunky green button: a coin and the price on it (or TOMORROW when today's are used).
	var b := Hud.button("TRAIN", 22, Color(0.2, 0.6, 0.25))
	b.custom_minimum_size = Vector2(150, 64)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		if not _train_btn.disabled:
			train.emit(_id))
	h.add_child(b)
	_train_btn = b
	var inner := HBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 6)
	Hud.full(inner)
	inner.offset_bottom = -5   # centred on the face, above its lip
	b.add_child(inner)
	_train_coin = Hud.coin_icon(26)
	_train_coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inner.add_child(_train_coin)
	_train_price = Hud.label(str(HeroMastery.TRAIN_COST), 24, Color.WHITE)
	Hud.chunky(_train_price.label_settings)
	_train_price.autowrap_mode = TextServer.AUTOWRAP_OFF
	inner.add_child(_train_price)
	return panel


## The Training row for hero `id` at level `lv`: hidden at level 20, for a hero not owned and
## during a run (coins < 0), otherwise how many are left today and whether `coins` pays.
func _fill_train(cfg: ConfigFile, id: String, lv: int, coins: int) -> void:
	_train_row.visible = coins >= 0 and Heroes.unlocked(cfg, id)   # (Dec 16: open past 20, for Legend Stars)
	if not _train_row.visible:
		return
	var left := HeroMastery.train_left(cfg, Curses.today())
	var afford := coins >= HeroMastery.TRAIN_COST
	_train_btn.text = ""
	_train_btn.disabled = left <= 0 or not afford
	_train_coin.visible = left > 0
	_train_price.text = str(HeroMastery.TRAIN_COST) if left > 0 else "TOMORROW"
	_train_price.label_settings.font_size = 24 if left > 0 else 19
	_train_price.label_settings.font_color = Color.WHITE if left > 0 and afford else Color(0.8, 0.8, 0.85)
	var second: String
	if left <= 0:
		second = "Back tomorrow: %d a day" % HeroMastery.TRAIN_PER_DAY
	elif not afford:
		second = "%d left today  ·  you have %s coins" % [left, Hud.thousands(coins)]
	else:
		second = "%d left today  ·  coins buy mastery" % left
	_train_text.text = "TRAIN  +%d points\n%s" % [HeroMastery.TRAIN_POINTS, second]


## Fills the screen for hero `id` (cfg = the save) and shows it, scrolled to the next level.
## `coins`: what the player has, for Training (-1 hides it: during a run).
func open_hero(cfg: ConfigFile, id: String, coins := -1, keep_new := false) -> void:
	if not keep_new:
		_new_level = 0
	_id = id
	visible = true
	var def := HeroStyle.styled(cfg, Heroes.get_hero(id))
	var p := HeroMastery.points(cfg, id)
	var lv := HeroMastery.level_for(p)
	_title.text = "%s MASTERY" % str(def.title).to_upper()
	MenuBackdrop.of(self).set_key(HeroScreen._light(Color(def.ring)), true)
	_title.label_settings.font_color = Color(def.ring).lightened(0.25)
	var rank := HeroMastery.rank(lv)
	_bar.set_points(id, def.title, def.ring, p, rank_head(lv))
	# The same count as the Style screen: Mastery looks only. Feat and drop looks have their own lines.
	var mastery := HeroStyle.items(id).filter(func(it: Dictionary) -> bool: return HeroStyle.is_mastery(it) and not HeroStyle.is_free(str(it.slot), str(it.key)))
	var got := mastery.filter(func(it: Dictionary) -> bool: return it.level <= lv).size()
	var all := mastery.size()
	_style_text.text = "%d of %d Mastery looks unlocked\nFeats %d/%d  ·  Bone Drop looks %d/%d" % [got, all,
		Feats.count(cfg), Feats.LIST.size(), Drops.found_looks(cfg), Drops.all_looks()]
	_style_btn.text = "NEW LOOK" if _new_level > 0 else "STYLE"
	_style_btn.custom_minimum_size.x = 176 if _new_level > 0 else 150
	_fill_train(cfg, id, lv, coins)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var focus: Control = null
	for l in range(1, HeroMastery.MAX_LEVEL + 1):
		var row := _row(id, l, lv, p)
		_list.add_child(row)
		if l == lv + 1:
			focus = row
	var stars := _star_row(id, p)   # (Dec 16: Legend Stars, the road past 20)
	_list.add_child(stars)
	if lv >= HeroMastery.MAX_LEVEL:
		focus = stars
	_scroll_to(focus)


## Dec 16 (fix 4, "something to chase after Mastery 20"): the last row, Legend Stars: how
## many, how far to the next, and what each gives.
func _star_row(id: String, p: int) -> Control:
	var st := HeroMastery.stars_for(p)
	var open := HeroMastery.level_for(p) >= HeroMastery.MAX_LEVEL
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.12, 0.06, 0.97) if open else Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Hud.GOLD if open else Color(0.3, 0.28, 0.36)
	sb.set_border_width_all(3 if open else 2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	var head := "LEGEND STARS  ★%d" % st if open else "LEGEND STARS  (after level 20)"
	v.add_child(Hud.label(head, 22, Hud.GOLD if open else DIM, HORIZONTAL_ALIGNMENT_LEFT))
	var pr := HeroMastery.progress(p)
	var line := "Next star: %d / %d points" % [pr.into, pr.need] if open else "Every %d points past level 20 is a star, with no end" % HeroMastery.STAR_POINTS
	v.add_child(Hud.label(line, 17, TEXT if open else DIM, HORIZONTAL_ALIGNMENT_LEFT))
	var gift := Hud.label("Each star: %s. Every %dth: %s." % [HeroMastery.level_text(HeroMastery.MAX_LEVEL + 1, id),
		HeroMastery.STAR_BIG_EVERY, HeroMastery.level_text(HeroMastery.MAX_LEVEL + HeroMastery.STAR_BIG_EVERY, id)], 15, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	gift.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(gift)
	return panel


## Scrolls so the next level sits a third of the way down, once the list is laid out
## (as the Bone Road screen does).
func _scroll_to(row: Control) -> void:
	for i in 2:
		await get_tree().process_frame
	if not visible:
		return
	if row == null or not is_instance_valid(row):
		_scroll.scroll_vertical = 100000
		return
	_scroll.scroll_vertical = int(maxf(0.0, row.position.y - _scroll.size.y * 0.35))


## Version 617 (12-critic review of 609, fix 2, the copy pass: "LEGEND appears three times in
## the header"): the rank once, or the title alone when it already says the rank ("CRYPT
## LEGEND", not "LEGEND RANK · CRYPT LEGEND").
static func rank_head(lv: int) -> String:
	var rn := str(HeroMastery.rank(lv).name).to_upper()
	var t := HeroMastery.title_for(lv).to_upper()
	if t == "":
		return "%s RANK" % rn
	return t if t.contains(rn) else "%s RANK  ·  %s" % [rn, t]


## The level's rewards in short words, the look (named on the first line) left out.
static func _extras(l: int, id: String, short: bool) -> String:
	var bits: Array = []
	for r: Dictionary in HeroMastery.level_rewards(id, l):
		match str(r.kind):
			"title":
				bits.append("Title" if short else "%s title" % r.text)
			"frame":
				bits.append("frame" if short and not bits.is_empty() else ("Frame" if short else "%s frame" % str(r.get("tier", "Gold"))))
			_:
				bits.append(HeroMastery.reward_text(r, id))
	return ", ".join(bits)


func _row(id: String, l: int, lv: int, p: int) -> Control:
	var got := l <= lv
	var next := l == lv + 1
	var rank := HeroMastery.rank(l)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.15, 0.06, 0.97) if next else Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Hud.GOLD if next else (DONE.darkened(0.3) if got else Color(0.3, 0.28, 0.36))
	sb.set_border_width_all(3 if next else 2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 10
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	panel.add_child(h)
	# Version 617 (review of 609, fix 2, the copy pass: "Mythic · Earned · free blessings reads
	# as jargon"; "a tier chip and tick instead"): the badge keeps its tick, and the rank is a
	# small chip under it, so the words are only the prize and how far off it is.
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", -4)
	h.add_child(left)
	var badge := MasteryBar.Badge.new()
	badge.custom_minimum_size = Vector2(54, 54)
	badge.set_level(l, rank.color if got or next else rank.color.darkened(0.45), false)
	badge.modulate = Color.WHITE if got or next else Color(1, 1, 1, 0.75)
	badge.tick = got
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(badge)
	var chip := Hud.label(str(rank.name).to_upper(), 11, Color(0.08, 0.06, 0.1), HORIZONTAL_ALIGNMENT_CENTER)
	chip.autowrap_mode = TextServer.AUTOWRAP_OFF
	var csb := StyleBoxFlat.new()
	csb.bg_color = rank.color.lightened(0.15) if got or next else rank.color.darkened(0.2)
	csb.set_corner_radius_all(7)
	csb.content_margin_left = 5
	csb.content_margin_right = 5
	chip.add_theme_stylebox_override("normal", csb)
	chip.label_settings.font_size = 12   # (a chip, under the Hud.label floor on purpose)
	chip.label_settings.outline_size = 0
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(chip)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	# (v536, review of 519 fix 8: this is one hero's own road, so "(Knight only)" is cut)
	var looks := HeroStyle.level_items(id, l).map(func(it: Dictionary) -> String: return HeroStyle.item_label(id, it.slot, it.key).get_slice(" (", 0))
	# Version 617 (review of 609, fix 2: "Crypt Legend title, Legend frame, 5 / Bone Drops ·
	# Lionheart aura" ran to 3 lines): the first line is the prize, the look by name when the
	# level gives one (its picture beside), and the rest goes small on the second line.
	var what := ", ".join(looks) if not looks.is_empty() else (HeroMastery.level_text(l, id, false) if l > 1 else "Where every hero starts")
	var extra := _extras(l, id, true) if not looks.is_empty() else ""
	var wl := Hud.label(what, 18, TEXT if got or next else DIM, HORIZONTAL_ALIGNMENT_LEFT)
	# (v510: a long reward wraps onto a second line rather than being cut with "...": the
	# critics could not read the level 17 and 20 rewards)
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(wl)
	var need := extra
	if not got:
		# (v693, review of 686 fix 2: "3,000 to / go" broke over two lines and never said what
		# counts: the points, kept on one line)
		var go := "%s\u00a0points\u00a0to\u00a0go" % Hud.thousands(int(HeroMastery.LEVELS[l - 1]) - p)
		need = go if need == "" else "%s  ·  %s" % [need, go]
	if need != "":
		var nl := Hud.label(need, 14, Hud.GOLD if next else (DONE if got else DIM), HORIZONTAL_ALIGNMENT_LEFT)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# (v693: "Frame, 3 Bone Drops  · / 400 points to go" left the dot at a line end: a long
		# pair goes on two lines instead)
		if not got and extra != "":
			var one := need
			nl.resized.connect(func():
				if nl.size.x < 40.0:
					return
				var nf: Font = nl.label_settings.font if nl.label_settings.font else nl.get_theme_font("font")
				var fits := nf.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, nl.label_settings.font_size).x <= nl.size.x - 2.0
				var t := one if fits else one.replace("  ·  ", "\n")
				if nl.text != t:
					nl.text = t)
		texts.add_child(nl)
	var items := HeroStyle.level_items(id, l)
	if not items.is_empty():
		# Version 362 (visual review v357 fix 5): a picture of the hero in the look this level
		# gives (the words alone, "Looks: Mythic glow", didn't show the prize).
		var pic := TextureRect.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.custom_minimum_size = Vector2(74, 74)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.material = HeroStage._see_through()
		pic.modulate = Color.WHITE if got or next else Color(0.9, 0.88, 0.94)   # (v509: in its own colours, with a padlock)
		h.add_child(pic)
		var it: Dictionary = items[-1]   # (the grandest when a level gives two)
		LookShots.want(id, str(it.slot), str(it.key), func(t: Texture2D) -> void:
			if is_instance_valid(pic):
				pic.texture = t)
		if not got:
			# (v375: a padlock on a look still to earn; the next one keeps its light)
			var lock := StyleScreen.Padlock.new()
			lock.size = Vector2(26, 26)
			lock.position = Vector2(74 - 24, 74 - 26)
			pic.add_child(lock)
			pic.self_modulate = pic.modulate
			pic.modulate = Color.WHITE
	return panel


## After a Training (Game._train_hero): the screen again with `coins` left, and the bar
## filling from `before` points to now, naming any level reached on the way. A level with new
## looks turns STYLE into SEE NEW LOOK.
func trained(cfg: ConfigFile, id: String, before: int, coins: int, levels: Array) -> void:
	for l: Dictionary in levels:
		if not HeroStyle.level_items(id, int(l.level)).is_empty():
			_new_level = int(l.level)
	open_hero(cfg, id, coins, true)
	var def := HeroStyle.styled(cfg, Heroes.get_hero(id))
	var after := HeroMastery.points(cfg, id)
	var lv := HeroMastery.level_for(after)
	_bar.play({"id": id, "name": def.title, "color": def.ring, "before": before, "after": after,
		"gained": after - before, "header": rank_head(lv),
		"wait": 0.1})
	if _new_level > 0:
		var tw := _style_btn.create_tween()
		_style_btn.pivot_offset = _style_btn.size * 0.5
		tw.tween_interval(0.9)
		tw.tween_property(_style_btn, "scale", Vector2(1.12, 1.12), 0.15)
		tw.tween_property(_style_btn, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
