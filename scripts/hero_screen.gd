class_name HeroScreen
extends ColorRect
## The Heroes screen: one hero at a time on a turning pedestal, with their stats, their
## special and the three blessings only they can find. The arrows or the name tabs switch
## hero; the big button picks (or unlocks) the one on show.

signal pick(id: String)
signal trial(id: String)
signal mastery(id: String)
signal style(id: String)
signal feats(id: String)
signal closed

## The stat bars: [key in Heroes.LIST, name, how the number is shown].
const STATS := [["health", "Health", "%d"], ["damage", "Damage", "%d"], ["rate", "Attack speed", "%.1f/s"], ["move_speed", "Speed", "%.1f"]]
const TEXT := Color(0.85, 0.85, 0.9)
const DIM := Color(0.62, 0.6, 0.68)

## rows: [{id, name, badge, mastery, cost, unlocked, selected, trial, trying, def, points,
## frame}] from game.gd (def: the hero as they look, in their mastery color if it's on;
## points: Hero Mastery points; frame: a Master's gold frame).
var _rows: Array = []
var _coins := 0
var _index := 0
var _shown_id := ""
var _stage: HeroStage
var _tabs: Array[Button] = []
var _coin_label: Label
var _name: Label
## Version 129: who the hero is ("THE ROGUE · Quick, cheeky..."), and their speech bubble.
var _who: Label
var _bubble: SpeechBubble
var _spoke := ""
var _badge: Label
var _mastery_bar: MasteryBar
var _style_button: Button
var _text: Label
var _fills: Array[ColorRect] = []
var _values: Array[Label] = []
var _special_box: StyleBoxFlat
var _special_title: Label
var _special_text: Label
var _only: Label
var _icons: Array[BlessingIcon] = []
var _icon_names: Array[Label] = []
var _action: Button
var _action_text: Label
var _action_cost: Label
var _try: Button
var _col: VBoxContainer
var _stage_box: Control
## The pedestal's height; on short (16:9) screens it gives up what the rest needs, down to
## STAGE_MIN, so the buttons at the bottom always fit.
const STAGE_H := 250.0
const STAGE_MIN := 130.0
## Version 687: on a wide phone's half-screen stage, metres kept in view either side of the hero
## (the Barbarian's horns and axe, the Knight's shield, the Rogue's crossbow).
const WIDE_HALF_W := 1.15
## On a tall phone the pedestal takes the spare height (v398; the page sat in the middle
## with empty bands above and below, the hero no bigger than on a short phone).
const STAGE_MAX := 680.0   # (v455: 400; with the details folded away the hero takes the room; v676: 560 left an empty band under the buttons on a tall phone)
## Version 676 (12-critic review of 662, fix 3: "a wide-phone two-column layout for Armory, Style
## and Heroes (hero stage left ...)"): on a wide phone the pedestal stands on the left, the
## whole height of the screen, and the hero's name, Mastery and details on the right.
var _split: HBoxContainer
var _right: VBoxContainer
var _role: Label
var _special_panel: PanelContainer   # (v721: on the wide panel, always out, above the details strip)
var _plate: PanelContainer   # (v721: the wide layout's panel the words stand on)
var _grid: GridContainer     # (v721: the stats, one a row in the wide panel)
## (v721) The wide Heroes stage's share of the width, and the height of the picture (metres)
## at the hero: about 60% of the stage tall, not the third of the screen it was.
const WIDE_STAGE := 0.56
const WIDE_VIEW_H := 3.3
var _wide := false
var _who_bits: Array = []   # (v676: the title and the about, joined by _who_text)
var _mbtns: HBoxContainer   # (v676: STYLE and FEATS under the Mastery bar in the narrower column)
var _feats_button: Button


func _init() -> void:
	color = Color(0.03, 0.02, 0.05, 1.0)
	Hud.backdrop(self, "keep_bare")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_right = -18
	col.offset_top = 16
	col.offset_bottom = -16
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	# Version 125 (audit #8): clear of a notch, camera hole or rounded corners.
	visibility_changed.connect(func(): if visible: Hud.safe_pad(col))
	_col = col
	resized.connect(_fit)
	# HEROES, and your coins.
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var title := Hud.label("HEROES", 40, Color(1, 0.85, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_coin_label = Hud.coin_row(28, head)
	# One tab per hero.
	var tabs := HBoxContainer.new()
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_theme_constant_override("separation", 6)
	col.add_child(tabs)
	for i in Heroes.LIST.size():
		var t := Hud.button(Heroes.LIST[i].title, 17)
		t.custom_minimum_size = Vector2(0, 64)   # A-11: easy to hit with a thumb
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.pressed.connect(_switch.bind(i))
		tabs.add_child(t)
		_tabs.append(t)
	col.add_child(_build_stage())
	# Version 130: the pedestal stands in a lit archway, in the hero's own colour of light.
	MenuBackdrop.of(self).show_off(_stage_box, Vector2(0.5, 0.42), 0.86, 0.6)
	_name = Hud.label("", 36, Color.WHITE)
	col.add_child(_name)
	_role = Hud.label("", 16, Hud.GOLD.lerp(TEXT, 0.4))   # (v721: "THE KNIGHT" on a line of its own on the wide panel)
	_role.visible = false
	col.add_child(_role)
	_who = Hud.label("", 16, TEXT)
	col.add_child(_who)
	_badge = Hud.label("", 16, Hud.GOLD)
	col.add_child(_badge)
	# Hero Mastery: tap for every level and the mastery color.
	var mrow := HBoxContainer.new()
	mrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mrow.add_theme_constant_override("separation", 6)
	col.add_child(mrow)
	_mastery_bar = MasteryBar.new()
	_mastery_bar.custom_minimum_size = Vector2(0, 76)
	_mastery_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_bar.make_tappable()
	_mastery_bar.tapped.connect(func():
		Sfx.play("click")
		mastery.emit(_row().id))
	mrow.add_child(_mastery_bar)
	# The Style screen: outfits, hats, weapons, glows and auras unlocked by Mastery.
	_style_button = Hud.button("STYLE", 17)
	_style_button.custom_minimum_size = Vector2(90, 70)
	_style_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_button.pressed.connect(func():
		Sfx.play("click")
		style.emit(_row().id))
	mrow.add_child(_style_button)
	# Feats: the skill challenges and the looks they give (version 116: only on the Style
	# screen before, where few found them).
	var feats_b := Hud.button("FEATS", 17, Color(0.05, 0.16, 0.2, 0.97), Color(0.5, 0.95, 1.0))
	feats_b.custom_minimum_size = Vector2(86, 70)
	feats_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	feats_b.pressed.connect(func():
		Sfx.play("click")
		feats.emit(_row().id))
	mrow.add_child(feats_b)
	_feats_button = feats_b
	# Version 455 (review of 446, fix 9, "hero large, stats secondary"): how they play, their
	# numbers, their special and their own blessings fold into one DETAILS strip, closed at
	# first, so the hero on the pedestal takes the room (about twice as tall as before).
	_more = Hud.button("", 17, Color(0.1, 0.08, 0.13, 0.95), Color(1, 0.85, 0.55, 0.5))
	_more.custom_minimum_size = Vector2(0, 54)
	_more.pressed.connect(func():
		Sfx.play("click")
		_details.visible = not _details.visible
		_more_text()
		_fit_soon()
		if _details.visible:
			_stage.showcase())   # (v607, review of 598 fix 9: the special, played small on the stage)
	col.add_child(_more)
	_details = VBoxContainer.new()
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_theme_constant_override("separation", 6)
	_details.visible = false
	col.add_child(_details)
	_text = Hud.label("", 17, TEXT)
	_details.add_child(_text)
	_details.add_child(_build_stats())
	_details.add_child(_build_special())
	_only = Hud.label("", 15, DIM)
	_details.add_child(_only)
	_details.add_child(_build_blessings())
	col.add_child(_build_buttons())
	_split = HBoxContainer.new()
	_split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 16)
	_split.visible = false
	col.add_child(_split)
	# Version 721 (review of 708, fix 3c: "wide screens look like the portrait screen cut in
	# two, not composed for the shape"): the words stand on a panel, the stage runs on behind it.
	_plate = _panel(Color(0.06, 0.045, 0.08, 0.9))
	var psb := _plate.get_theme_stylebox("panel") as StyleBoxFlat
	psb.border_color = Color(1.0, 0.8, 0.45, 0.35)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(18)
	psb.content_margin_left = 16
	psb.content_margin_right = 16
	psb.content_margin_top = 14
	psb.content_margin_bottom = 14
	psb.shadow_color = Color(0, 0, 0, 0.45)
	psb.shadow_size = 14
	_plate.mouse_filter = Control.MOUSE_FILTER_STOP
	_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_split.add_child(_plate)
	_right = VBoxContainer.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.alignment = BoxContainer.ALIGNMENT_CENTER
	_right.add_theme_constant_override("separation", 8)
	_plate.add_child(_right)
	var edge := Control.new()   # (the split's gap keeps the words off the screen's edge)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_split.add_child(edge)
	_mbtns = HBoxContainer.new()
	_mbtns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mbtns.alignment = BoxContainer.ALIGNMENT_CENTER
	_mbtns.add_theme_constant_override("separation", 10)
	_mbtns.visible = false
	_right.add_child(_mbtns)
	_stage_box.resized.connect(_fit_wide_stage)


var _more: Button
var _details: VBoxContainer


func _more_text() -> void:
	if _more == null:
		return
	var sp := str(Heroes.get_hero(_row().id).get("special", "")) if not _rows.is_empty() else ""
	# (v687: the wide column kept only "SPECIAL"; the special's name is the point of the line)
	# (v721: the wide panel shows the special itself; the strip holds the rest)
	_more.text = ("HIDE DETAILS" if _details.visible else ("STATS  ·  BLESSINGS" if _wide else "SPECIAL: %s  ·  STATS  ·  BLESSINGS" % sp.to_upper()))


func _build_stage() -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(0, STAGE_H)
	_stage_box = box
	_stage = HeroStage.new(Vector2(504, STAGE_H))
	_stage.knight_block = false   # (v610: face clear; the raised shield hid it, review of 609)
	_stage.soft_sides = true   # (v676: no hard box round the set on a tall phone)
	_stage.idle_moves = true
	_stage.set_moments = true   # (v659, review of 633 fix 6: each hero's move a moment on their own set)
	_stage.custom_minimum_size = Vector2.ZERO   # the box sets the size (_fit)
	_stage.close = 0.9   # (v364: a bigger hero; _fit() sets it for the stage's shape)
	Hud.full(_stage)
	box.add_child(_stage)
	for side in [-1, 1]:
		var b := Hud.button("<" if side < 0 else ">", 34, Color(0.1, 0.08, 0.14, 0.7), Color(1, 0.8, 0.45, 0.45))
		b.custom_minimum_size = Vector2(56, 84)
		b.anchor_left = 0.0 if side < 0 else 1.0
		b.anchor_right = b.anchor_left
		# Low on the pedestal picture (version 129), leaving the space beside the hero's face
		# for their speech bubble.
		b.anchor_top = 0.82   # (v410: was 0.7; a three-line bubble sat on the < button)
		b.anchor_bottom = 0.82
		b.offset_left = 0.0 if side < 0 else -56.0
		b.offset_right = b.offset_left + 56.0
		b.offset_top = -42.0
		b.offset_bottom = 42.0
		b.pressed.connect(func(): _switch(_index + side))
		box.add_child(b)
	return box


func _build_stats() -> Control:
	var panel := _panel(Color(0.1, 0.08, 0.13, 0.98))
	var grid := GridContainer.new()
	# Version 398 (visual review of 388, fix 10): two numbers a row, not one. The four
	# rows took the height the hero needed, on a page that read as a wall of text.
	grid.columns = 6
	_grid = grid
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	panel.add_child(grid)
	for s: Array in STATS:
		var n := Hud.label(s[1], 15, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		n.custom_minimum_size = Vector2(92, 0)
		grid.add_child(n)
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.55)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size = Vector2(0, 14)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(bar)
		var fill := ColorRect.new()
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill.anchor_bottom = 1.0
		bar.add_child(fill)
		_fills.append(fill)
		var v := Hud.label("", 16, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.custom_minimum_size = Vector2(46, 0)
		grid.add_child(v)
		_values.append(v)
	return panel


func _build_special() -> Control:
	var panel := _panel(Color(0.12, 0.1, 0.16, 0.98))
	_special_panel = panel
	_special_box = panel.get_theme_stylebox("panel") as StyleBoxFlat
	_special_box.border_width_left = 8
	_special_box.content_margin_left = 18
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	_special_title = Hud.label("", 20, Hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_special_title)
	_special_text = Hud.label("", 16, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_special_text)
	return panel


func _build_blessings() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	for i in 3:
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.custom_minimum_size = Vector2(160, 0)
		v.add_theme_constant_override("separation", 0)
		row.add_child(v)
		var icon := BlessingIcon.new()
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(icon)
		_icons.append(icon)
		var n := Hud.label("", 14, TEXT)
		# (v693: "Shadow Quiver" kept to one line held the wide column 13 px past the screen's
		# edge, the coins, LEVELS and the stats cut off; a long name wraps under its picture)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(n)
		_icon_names.append(n)
	return row


func _build_buttons() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var back := Hud.button("BACK", 24)
	back.custom_minimum_size = Vector2(124, 72)
	back.pressed.connect(func(): closed.emit())
	row.add_child(back)
	_action = Hud.button("", 24)
	_action.custom_minimum_size = Vector2(210, 72)
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action.pressed.connect(_on_action)
	Hud.squash(_action)
	row.add_child(_action)
	var inner := HBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 10)
	Hud.full(inner)
	inner.offset_bottom = -5   # centred on the face, above the button's lip
	_action.add_child(inner)
	_action_text = Hud.label("", 24, Color.WHITE)
	Hud.chunky(_action_text.label_settings)
	_action_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	inner.add_child(_action_text)
	_action_cost = Hud.coin_row(24, inner)
	Hud.chunky(_action_cost.label_settings)   # (Dec 22 2026: gold words on the gold button could not be read)
	# Each locked hero can be tried for one run, free.
	_try = Hud.button("TRY FREE", 18, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
	_try.custom_minimum_size = Vector2(124, 72)
	_try.pressed.connect(func(): trial.emit(_row().id))
	row.add_child(_try)
	return row


func _panel(bg: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	return panel


## Opens on your hero, or fills in new numbers if it's already open (after unlocking one).
func open(rows: Array, coins: int) -> void:
	_rows = rows
	_coins = coins
	if not visible:
		_index = 0
		for i in rows.size():
			if rows[i].selected or rows[i].trying:
				_index = i
		_shown_id = ""
		_spoke = ""
	visible = true
	_stage.set_active(true)
	_refresh()


## Fits again once the new text has been laid out. A label that was hidden (the gold
## "Locked" line) has no width yet when it first shows, so it measures one word per line,
## nearly 1,000 tall, and the hero used to shrink to the smallest pedestal for every locked hero.
func _fit_soon() -> void:
	_fit.call_deferred()
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(self):
		_fit()


## Version 676: the two layouts. A wide phone puts the pedestal on the left and the rest on the
## right, with the details open (there is room for them); back on a phone they fold again.
func _set_wide(on: bool) -> void:
	if on == _wide:
		return
	_wide = on
	var words: Array[Control] = [_name, _role, _who, _badge, _mastery_bar.get_parent() as Control, _more, _details]
	if on:
		_stage_box.reparent(_split, false)
		_split.move_child(_stage_box, 0)
		for c in words:
			c.reparent(_right, false)
		for b: Button in [_style_button, _feats_button]:
			b.reparent(_mbtns, false)
		_right.move_child(_mbtns, words[4].get_index() + 1)
		_special_panel.reparent(_right, false)
		_right.move_child(_special_panel, _more.get_index())
		_col.move_child(_split, _action.get_parent().get_index())
		_details.visible = true
	else:
		_stage_box.reparent(_col, false)
		_col.move_child(_stage_box, _tabs[0].get_parent().get_index() + 1)
		var at := _stage_box.get_index()
		for c in words:
			c.reparent(_col, false)
			at += 1
			_col.move_child(c, at)
		for b: Button in [_style_button, _feats_button]:
			b.reparent(words[4], false)
		_col.move_child(_split, -1)
		_special_panel.reparent(_details, false)
		_details.move_child(_special_panel, 2)
		_details.visible = false
		_stage_box.custom_minimum_size.x = 0.0
		_stage.fit_to(Vector2(504, STAGE_H))
	_split.visible = on
	_mbtns.visible = on
	for icon in _icons:   # (the three blessings a row in the narrower column)
		(icon.get_parent() as Control).custom_minimum_size.x = 92.0 if on else 160.0
	_grid.columns = 3 if on else 6   # (v721: one stat a row, so the panel leaves the stage its 55%)
	if not on:
		_stage.view_h = 0.0
		_stage.shift_x = 0.0
		Hud.full(_stage)
	_more_text()
	_who_text()


## (v676) The hero's line: "THE KNIGHT  ·  Steady, kind, ..." on a phone; on a wide phone's
## narrower column the title on one line and who they are on the next.
func _who_text() -> void:
	if _who_bits.size() == 2:
		# (v721: on the wide panel the about line is never left with one word under it)
		_who.text = Hud.no_widow(str(_who_bits[1])) if _wide else ("THE %s  ·  %s" % _who_bits)
		_role.text = "THE %s" % _who_bits[0]
		_role.visible = _wide


## (v676) On a short wide screen the details fold, as on a phone (looked at two frames on,
## once their words have their width: a label shown that moment measures one word a line).
func _wide_room() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(self) and _wide and _details.visible and _col.get_combined_minimum_size().y > size.y - 32.0:
		_details.visible = false
		_more_text()


## (v676) On a wide phone: the pedestal's picture drawn at the size of its half of the screen.
func _fit_wide_stage() -> void:
	if not _wide or _stage_box.size.y < 60.0:
		return
	var sz := _stage_box.size
	# (v721: the picture runs on to the screen's left edge and on under the panel, so a sword,
	# horns or a crossbow reach past the stage instead of the camera stepping back for them;
	# the hero stands in the middle of the part you see, about 60% of its height)
	var lb := _col.offset_left
	var rb := sz.x * 0.4
	_stage.offset_left = -lb
	_stage.offset_right = rb
	_stage.offset_top = 0.0
	_stage.offset_bottom = 0.0
	var w := sz.x + lb + rb
	_stage.min_half_w = 0.0
	_stage.view_h = WIDE_VIEW_H
	_stage.shift_x = 0.5 - (lb + sz.x * 0.54) / w   # (a little right of the middle: swords and shields held out to the left stay in)
	_stage.fit_to(Vector2(w, sz.y))


## Shrinks the pedestal just enough for everything else to fit on screen.
func _fit() -> void:
	if not visible or _col == null:
		return
	_set_wide(Hud.is_wide(self))
	_stage.min_half_w = 0.0
	if _wide:
		# (v687, review of 686: the stage was held to 250-300 points, a strip that cut the hero at
		# both shoulders; now it has half the screen)
		# (v693, review of 686 fix 2: from the screen's own width, never the column's, and no
		# wider than leaves the words their room: with the Rogue's details open the column grew
		# past the screen, the stage grew with it, and coins, LEVELS and the stats ran off the edge)
		var avail := size.x - _col.offset_left + _col.offset_right
		var words := _plate.get_combined_minimum_size().x + 32.0
		_stage_box.custom_minimum_size = Vector2(clampf(minf(avail * WIDE_STAGE, avail - words), 240.0, 520.0), STAGE_MIN)
		_fit_wide_stage.call_deferred()
		_wide_room.call_deferred()
		return
	_stage_box.custom_minimum_size.y = STAGE_H
	var over := _col.get_combined_minimum_size().y - (size.y - 32.0)
	_stage_box.custom_minimum_size.y = clampf(STAGE_H - over, STAGE_MIN, STAGE_MAX)
	# (A tall, narrow stage sees less to the sides: the camera steps back for it, so a wide
	# hero's axe and horns stay in the picture.)
	var shape := maxf(_stage_box.size.x, 200.0) / maxf(_stage_box.custom_minimum_size.y, 1.0)
	# (v411: 0.8 put the Knight's crest and the Barbarian's horns under the tab row)
	_stage.close = lerpf(1.08, 0.9, clampf((shape - 1.25) / 0.6, 0.0, 1.0))
	_stage.fit_to(Vector2(maxf(_stage_box.size.x, 200.0), _stage_box.custom_minimum_size.y))


func close() -> void:
	visible = false
	_stage.set_active(false)
	if _bubble:
		_bubble.hide_now()


## Which hero is on show (the test robot pictures each one).
func show_index(i: int) -> void:
	_index = posmod(i, _rows.size())
	_refresh()


func _switch(i: int) -> void:
	Sfx.play("click")
	show_index(i)


## The backdrop's light for a hero's colour: their ring colour, a little softer.
static func _light(ring: Color) -> Color:
	return ring.lerp(Color(1.0, 0.9, 0.75), 0.2)


func _row() -> Dictionary:
	return _rows[_index]


const PLACE := {"knight": "hero_knight", "barbarian": "hero_barbarian", "mage": "hero_mage", "rogue": "hero_rogue", "warden": "hero_warden"}
const PEDESTAL := {"knight": "gold", "barbarian": "dais", "mage": "sky", "rogue": "", "warden": ""}
## Version 659 (12-critic review of 633, fix 6: "the Keep, Forge and Den share one stone arch
## and the same two wall lamps in the same spots"): only the Knight's keep has the arch and
## its torches; the Barbarian's cave, the Mage's library and the Rogue's hideout are open
## walls lit by their own fire, starlight and lantern.
const ARCH := {"knight": 0.6, "barbarian": 0.0, "mage": 0.0, "rogue": 0.0, "warden": 0.0}

func _refresh() -> void:
	if _rows.is_empty():
		return
	var r := _row()
	var def: Dictionary = r.get("def", Heroes.get_hero(r.id))
	var ring: Color = def.ring
	var frame := bool(r.get("frame", false))
	var frame_col: Color = r.get("frame_color", Color(1.0, 0.8, 0.3))
	# A new hero, or the same one in a new look or frame, goes back on the pedestal. (Build 958:
	# only the colour of the glow was looked at, so back from Style the old outfit, head, weapon
	# or aura stayed on: Jesse's recording.)
	var look_key := "%s %s %s %s %s" % [r.id, def.ring, frame, frame_col, hash([def.get("style"), def.get("aura"), def.get("ring2")])]
	if look_key != _shown_id:
		_shown_id = look_key
		_stage.show_hero(def, frame, frame_col)
	_coin_label.text = Hud.thousands(_coins)   # (v410: one number style: 58,875)
	for i in _tabs.size():
		var t := _tabs[i]
		var on := i == _index
		Hud.paint(t, "gold" if on else "slate")
		var owned: bool = _rows[i].unlocked
		# (Version 185: a hero with new looks waiting says so on their tab.)
		var nl := int(_rows[i].get("new_looks", 0))
		# (v439, 12-critic review fix 10: "40 NEW" on all four tabs and again on STYLE was
		# a wall of NEW: a hero's tab now only turns gold, the count is on STYLE)
		t.text = str(Heroes.LIST[i].title)
		t.add_theme_font_size_override("font_size", 17)
		t.add_theme_color_override("font_color", Color.WHITE if on else (Hud.GOLD if nl > 0 else (Color(1, 0.93, 0.8) if owned else DIM)))
	# Version 607 (review of 598, fix 9): each hero stands in a place of their own, on a
	# pedestal of their own (the same arch, torches and disc for all four before).
	MenuBackdrop.of(self).set_look(str(PLACE.get(r.id, "keep_bare")))
	MenuBackdrop.of(self).show_off(_stage_box, Vector2(0.5, 0.42), 0.86, float(ARCH.get(r.id, 0.6)))
	_stage.set_pedestal(str(PEDESTAL.get(r.id, "")))
	_stage.set_place(r.id)   # (v624, review of 609 fix 4: the hero's own built set round the pedestal)
	MenuBackdrop.of(self).set_key(_light(ring), not visible)
	_name.text = Heroes.hero_name(def).to_upper()
	_name.label_settings.font_color = ring.lightened(0.25)
	_who_bits = [def.title.to_upper(), str(Heroes.get_hero(r.id).get("about", ""))]
	_who_text()
	_who.label_settings.font_color = ring.lightened(0.55)
	if _spoke != r.id:
		_spoke = r.id
		_greet.call_deferred(def)
	var bits := []
	var title := HeroMastery.title_for(HeroMastery.level_for(int(r.get("points", 0))))
	var st := HeroMastery.stars_for(int(r.get("points", 0)))   # (Dec 16: Legend Stars)
	if st > 0:
		title += " " + HeroMastery.star_text(st)
	if title != "":
		bits.append(title)
	# (hard-pass fix 7a: one line for the hero's Curse rank, its title and how far it goes)
	if r.mastery > 0:
		bits.append("Curse Rank %d/%d%s" % [r.mastery, Curses.max_level(), (": " + str(r.badge)) if str(r.badge) != "" else ""])
	if not r.unlocked and Heroes.pass_only(str(r.id)):
		bits.append("Crypt Pass hero" + (" · TRY FREE once" if r.trial else ""))
	elif not r.unlocked:
		bits.append("Locked · or get every hero with the Crypt Pass")
	_badge.label_settings.font_color = Hud.GOLD
	_badge.text = "  ·  ".join(bits)
	_badge.visible = not bits.is_empty()
	_text.text = "%s  ·  %s" % [Heroes.difficulty_text(def), def.text]
	if int(def.get("difficulty", 2)) >= 3 and Game.f1_clears(Game._load_save()) < Game.NEWCOMER_CLEARS:
		_text.text += "\nNew to the crypt? Try the Armory first."
	_mastery_bar.set_points(r.id, def.title, ring, int(r.get("points", 0)))
	# New looks waiting: the Style button says so, in gold.
	var fresh := int(r.get("new_looks", 0))
	_style_button.text = "STYLE\n%d NEW" % fresh if fresh > 0 else "STYLE"
	_style_button.add_theme_font_size_override("font_size", 16 if fresh > 0 else 19)
	Hud.paint(_style_button, "gold" if fresh > 0 else "purple")
	for i in STATS.size():
		var key: String = STATS[i][0]
		_values[i].text = STATS[i][2] % def[key]
		_fills[i].color = ring
		var tw := create_tween()
		tw.tween_property(_fills[i], "anchor_right", _share(key, def[key]), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_special_box.border_color = ring
	_special_title.text = "SPECIAL  ·  " + def.special
	_special_text.text = Hud.no_widow(def.special_text)   # (v719: "...onto the / rest." left one word alone)
	_only.text = "Only the %s can find these blessings:" % def.title
	_more_text()
	var own := Upgrades.LIST.filter(func(u: Dictionary): return u.get("hero", "") == r.id)
	for i in _icons.size():
		var has := i < own.size()
		_icons[i].visible = has
		_icon_names[i].visible = has
		if has:
			_icons[i].show_for(own[i])
			_icon_names[i].text = own[i].title
	_fill_action(r, ring)
	_fit_soon()


func def_for(r: Dictionary) -> Dictionary:
	return r.get("def", Heroes.get_hero(r.id))


## A hero says hello when they step onto the pedestal: one of their lines in a speech bubble
## beside their head, and their emote (version 129).
func _greet(def: Dictionary) -> void:
	if not visible:
		return
	if _bubble == null:
		_bubble = SpeechBubble.new()
		_bubble.side = SpeechBubble.Side.RIGHT
		_bubble.max_width = 150.0
		_bubble.text_size = 18
		add_child(_bubble)
	var h := Heroes.get_hero(str(def.id))
	# Version 607 (12-critic review of 598, fix 9: "a showcase move, the special played small,
	# when the hero steps up"): their special, not a stock emote, on the full-size stage.
	_stage.showcase()
	_bubble.max_width = clampf(_stage_box.size.x * 0.5 - _bubble_off() - 34.0, 110.0, 150.0)
	var pick := Heroes.line(def, "pick")
	_bubble.say(str(h.get("name", def.title)), pick, def.ring, float(h.get("voice", 1.0)))
	_bubble.voiced = Heroes.speak(def, pick)
	_place_bubble()


func _bubble_off() -> float:
	if _wide:   # (v676: the pedestal is tall and narrow on the left; the bubble stays on it)
		return minf(maxf(50.0, _stage_box.size.y * 0.28), _stage_box.size.x * 0.22)
	return maxf(50.0, _stage_box.size.y * 0.28)


func _place_bubble() -> void:
	if _bubble == null:
		return
	var box := _stage_box.get_global_rect()
	var mine := get_global_rect()
	# Just left of the hero's face (near the top of the pedestal picture), above the < button
	# (which sits low for this), the tail pointing at the face.
	# Version 398: on a tall pedestal the hero is bigger, so the bubble stands further left
	# (it covered the Barbarian's horn).
	var off := _bubble_off()
	_bubble.point_at(box.position - mine.position + Vector2(box.size.x * 0.5 - off,
			maxf(box.size.y * 0.2, _bubble.card_size().y * 0.5 + 16.0)))


func _process(_delta: float) -> void:
	if visible and _bubble and _bubble.talking():
		_place_bubble()


## How full a stat bar is: the weakest hero gets a third of a bar, the strongest a full one.
func _share(key: String, value: float) -> float:
	var lo := INF
	var hi := -INF
	for h: Dictionary in Heroes.LIST:
		lo = minf(lo, h[key])
		hi = maxf(hi, h[key])
	return lerpf(0.33, 1.0, (value - lo) / maxf(hi - lo, 0.001))


func _fill_action(r: Dictionary, ring: Color) -> void:
	var pass_only := Heroes.pass_only(str(r.id))
	var afford: bool = r.unlocked or r.cost <= _coins
	_action_cost.get_parent().visible = not r.unlocked and not r.trying and not pass_only
	_action_cost.text = Hud.thousands(int(r.cost))
	_action_cost.label_settings.font_color = Color.WHITE if afford else DIM
	_try.visible = r.trial and not r.trying
	var text_col := Color.WHITE
	var role := "slate"
	if r.trying:
		_action_text.text = "FREE TRIAL"
		role = "gold"
	elif r.selected:
		_action_text.text = "CHOSEN"
		text_col = ring.lightened(0.45)
	elif r.unlocked:
		_action_text.text = "PLAY AS " + Heroes.hero_name(def_for(r)).to_upper()
		role = "green"
	elif pass_only:
		_action_text.text = "CRYPT PASS"
		role = "gold"
	else:
		_action_text.text = "UNLOCK"
		role = "gold" if afford else "slate"
		text_col = Color.WHITE if afford else DIM
	Hud.paint(_action, role)
	_action_text.label_settings.font_color = text_col


func _on_action() -> void:
	var r := _row()
	if r.selected or r.trying:
		return
	if not r.unlocked and r.cost > _coins and not Heroes.pass_only(str(r.id)):
		_need_coins(r)
	pick.emit(r.id)


## UNLOCK without enough coins: say how many more are needed, and the other ways in.
func _need_coins(r: Dictionary) -> void:
	_badge.text = "You need %d more coins. Runs earn coins%s, or the Crypt Pass unlocks every hero." % [
		r.cost - _coins, ", or TRY FREE first" if r.trial else ""]
	_badge.label_settings.font_color = Color(1, 0.55, 0.45)
	_badge.visible = true
	var x := _action.position.x
	var tw := create_tween()
	for dx in [10.0, -8.0, 6.0, -3.0, 0.0]:
		tw.tween_property(_action, "position:x", x + dx, 0.04)
	var id: String = r.id
	get_tree().create_timer(3.5).timeout.connect(func():
		if visible and _row().id == id:
			_badge.label_settings.font_color = Hud.GOLD
			_refresh())
