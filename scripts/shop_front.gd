class_name ShopFront
extends Button
## Version 630 (12-critic review of 609, fix 5: "The Armory becomes one shop front with a live
## featured look"): the Armory's four tabs sit under one shop window now. Under a striped
## awning, behind glass, the day's featured look stands on a little pedestal in a spotlight,
## worn by the hero, alive (it breathes, turns, now and then moves); its name, what it is and
## its price are on the glass beside it. It is the same look on every tab (the Vault's deal of
## the day if there is one, or the Bazaar's dearest look), and a tap tries it on.

const H := 214.0
## Version 676 (12-critic review of 662, fix 3: "on tall the extra height becomes an empty band
## in the Armory panel instead of a bigger stage"): how much taller the window grows on a tall
## phone (the Armory sets it, _fit_armory).
const TALL_EXTRA := 150.0
const AWNING := 34.0
const WOOD := Color(0.2, 0.12, 0.07)
const WOOD_LIGHT := Color(0.42, 0.27, 0.14)
const AMBER := Color(1.0, 0.62, 0.3)
const STRIPE_A := Color(0.62, 0.12, 0.1)
const STRIPE_B := Color(0.95, 0.78, 0.5)

var _stage: HeroStage
var _tag: Label
var _name: Label
var _kind: Label
var _price: HBoxContainer
var _try: Label
var _glass: Control
var _key := ""
var _t := 0.0
var _col := AMBER
var _tag_full := ""

## Version 712 (12-critic review of 708, fix 1: "the Bazaar becomes a 3D stall where your own
## hero tries each daily look on, and a tap puts it on"): on the Bazaar tab the window is the
## Bazaar's stall (HeroStage set "bazaar"), and in it the player's own hero tries the day's
## looks on, one after another (TRY_EVERY). A tap on a look on the shelf puts that one on them
## there and then (try_look) and the stall holds it a while (TRY_HOLD); a tap on the stall
## opens the look's page, with BUY.
const TRY_EVERY := 4.2
const TRY_HOLD := 10.0
var _tries: Array = []   # the day's Bazaar rows, each with "try": the player's hero wearing it
var _try_i := -1
var _try_t := 0.0
var _coins := 0
signal tried(look: Array)   # (v712) the hero in the stall has look [slot, key] on now


## (v676) The deal's tag on two lines in the tall window ("VAULT DEAL" over "25% OFF TODAY").
func _tag_text() -> String:
	return _tag_full.replace("  ·  ", "
") if stacked else _tag_full


## Version 676 (12-critic review of 662, fix 3): on a wide phone the window stands tall beside
## the shelves, the look on its pedestal over its name and price (not beside them).
var stacked := false:
	set(v):
		if v == stacked:
			return
		stacked = v
		for l: Label in [_name, _kind, _try]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if v else HORIZONTAL_ALIGNMENT_LEFT
		_tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if v else Control.SIZE_SHRINK_BEGIN
		_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if v else HORIZONTAL_ALIGNMENT_LEFT
		_tag.text = _tag_text()
		_price.alignment = BoxContainer.ALIGNMENT_CENTER if v else BoxContainer.ALIGNMENT_BEGIN
		_place()


func _init() -> void:
	custom_minimum_size = Vector2(0, H)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flat = true
	focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_stage = HeroStage.new(Vector2(196, 188))
	_stage.soft_edge = true
	_stage.reveal_lean = false   # (v712: no lean-in on a look in this short window)
	_stage.idle_moves = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var texts := VBoxContainer.new()
	texts.name = "Texts"
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", 1)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(texts)
	_tag = Hud.label("", 13, Color(0.16, 0.08, 0.02), HORIZONTAL_ALIGNMENT_LEFT)
	_tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	texts.add_child(_tag)
	_name = Hud.label("", 27, AMBER.lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT)
	# (lab: no word wrap in the window. Filled before it had a width, a wrapping line was
	# hundreds of pixels tall and pushed the words out of the window, below the tabs.)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	Hud.chunky(_name.label_settings)
	texts.add_child(_name)
	Hud.shrink_fit(_name)   # (745 review fix 3: "Phantom Hor...": the name shrinks, never cut)
	_kind = Hud.label("", 15, Color(0.88, 0.8, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	_kind.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(_kind)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(gap)
	_price = HBoxContainer.new()
	_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(_price)
	_try = Hud.label("Tap to try it on", 14, Color(0.78, 0.72, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	texts.add_child(_try)
	for l: Label in [_name, _kind, _try]:   # (the tag pill keeps its own width)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.custom_minimum_size.x = 1.0
	# The glass and the awning go over everything else in the window.
	_glass = Control.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.draw.connect(_draw_glass)
	add_child(_glass)
	resized.connect(_place)
	visibility_changed.connect(func() -> void:
		_stage.set_active(is_visible_in_tree()))


## `r`: a row of the Armory (a Legend row: legend, slot, hero; or a Bazaar row: look, preview).
func show_look(r: Dictionary, coins: int) -> void:
	if not _tries.is_empty():
		_tries = []
		_try_i = -1
		_stage.set_place("")
		_place()
	if r.is_empty():
		visible = false
		return
	visible = true
	var legend := r.has("legend")
	var key := ("legend:" + str(r.legend)) if legend else ("look:%s" % str(r.get("look", [])))
	_col = Legends.GOLD if legend else AMBER
	if key != _key:
		_key = key
		var def: Dictionary = r.get("preview", {})
		if legend:
			def = LookShots.legend_def(Heroes.get_hero(str(r.get("hero", Heroes.selected(Game._load_save())))), str(r.legend))
		if not def.is_empty():
			_stage.show_hero(def)
	_words(r, coins)


## (v712) The window's words for row `r`: its tag, name, kind and price.
func _words(r: Dictionary, coins: int) -> void:
	var legend := r.has("legend")
	var tag := "TODAY'S FEATURED LOOK"
	if r.get("deal", false):
		# (Version 663, review of 662: the Bazaar's back-room deal is a fifth off, not the
		# Vault's quarter; the tag said "25% OFF" over 720 from 900. It names its own shelf and
		# reads the cut from the row's own two prices.)
		var off := Deals.BACK_ROOM_OFF if r.get("back_room", false) else Deals.VAULT_OFF
		if int(r.get("full", 0)) > 0 and int(r.get("cost", -1)) >= 0:
			off = 1.0 - float(r.cost) / float(r.full)
		tag = "%s  ·  %d%% OFF TODAY" % ["BAZAAR DEAL" if r.get("back_room", false) else "VAULT DEAL", roundi(off * 100.0)]   # ("BACK ROOM DEAL" ran past the card on a 1080x1920 phone)
	elif r.has("tag"):
		tag = str(r.tag)
	if trying():
		tag = "TRYING ON  ·  %d OF %d" % [_try_i + 1, _tries.size()]
	_tag_full = tag
	_tag.text = _tag_text()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = _col.lightened(0.15)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 8
	tsb.content_margin_top = 1
	tsb.content_margin_bottom = 1
	_tag.add_theme_stylebox_override("normal", tsb)
	_name.text = str(r.get("title", ""))
	_name.label_settings.font_color = _col.lightened(0.4)
	Hud.refit.call_deferred(_name)
	_kind.text = str(Legends.SLOT_NAMES.get(str(r.slot), "")) if legend else str(r.get("text", ""))
	if trying():   # (v712: the stall's words are narrower; the hero in it shows whose it can be)
		_kind.text = Bazaar.slot_name(str(r.look[0]))   # (v645: "every hero" once, under the Vault's title)
	for c in _price.get_children():
		_price.remove_child(c)
		c.queue_free()
	var afford := int(r.cost) >= 0 and int(r.cost) <= coins
	_try.text = "Tap to try it on"
	if int(r.cost) < 0:
		# (v712: a look of the day already yours, tried on in the stall)
		var own := Hud.label("YOURS", 26, Hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		own.autowrap_mode = TextServer.AUTOWRAP_OFF
		_price.add_child(own)
		_try.text = "Tap to see it"
	else:
		var cost := Hud.coin_row(28, _price)
		cost.text = Hud.thousands(int(r.cost))
		if not afford:
			cost.label_settings.font_color = Color(0.68, 0.6, 0.52)
		if r.has("full") and int(r.full) > int(r.cost):
			_price.add_child(_struck(int(r.full), 18))
		if trying():
			_try.text = "Tap to buy it"
	_place()


## (v712) The Bazaar's stall: `rows` are the day's looks (Armory rows with "try"), tried on
## by the player's own hero in turn, starting with `first` (a look [slot, key]) if it is there.
func try_on(rows: Array, coins: int, first: Array = []) -> void:
	var looks := rows.filter(func(r: Dictionary) -> bool: return r.has("try") and r.has("look"))
	if looks.is_empty():
		show_look({}, coins)
		return
	visible = true
	_coins = coins
	var same := looks.size() == _tries.size()
	if same:
		for i in looks.size():
			same = same and str(looks[i].look) == str(_tries[i].look)
	_tries = looks
	_col = AMBER
	_stage.set_place("bazaar")
	if same and _try_i >= 0 and _try_i < _tries.size():
		_words(_tries[_try_i], coins)   # (a coin count or a purchase: the same look stays on)
	else:
		var at := 0
		for i in _tries.size():
			if str(_tries[i].look) == str(first):
				at = i
		_wear(at, false)
	_place()


func trying() -> bool:
	return not _tries.is_empty() and _try_i >= 0 and _try_i < _tries.size()


## The look on the hero in the stall now (an Armory row), or {}.
func current() -> Dictionary:
	return _tries[_try_i] if trying() else {}


## A tap on look [slot, key] on the shelf: the hero in the stall puts it on, now.
func try_look(look: Array) -> bool:
	for i in _tries.size():
		if str(_tries[i].look) == str(look):
			_wear(i, true)
			_try_t = -TRY_HOLD
			return true
	return false


func _wear(i: int, loud: bool) -> void:
	_try_i = i
	_try_t = 0.0
	var r: Dictionary = _tries[i]
	var look: Array = r.look
	_key = "try:%s" % str(look)
	_stage.show_hero(r.try)
	_stage.wear_it(str(look[0]), _try_col(str(r.try.get("id", "")), str(look[0]), str(look[1])), loud, loud)
	_words(r, _coins)
	tried.emit(look)


## The colour a look's moment shines in (as on the Style screen): an outfit's brighter colour,
## a glow's ring, an aura's light, gold for the rest.
static func _try_col(hero: String, slot: String, key: String) -> Color:
	if slot == "outfit":
		var o: Dictionary = HeroStyle.OUTFITS.get(key, HeroStyle.extra("outfit", key))
		var b: Color = o.get("b", Hud.GOLD)
		var a: Color = o.get("a", b)
		return b if b.get_luminance() > a.get_luminance() else a
	return HaulShelf.look_col(hero, slot, key, Hud.GOLD)


## The full price, struck through in red (as on the Armory's cards).
static func _struck(n: int, fs: int) -> Label:
	var l := Hud.label("  " + Hud.thousands(n), fs, Color(0.7, 0.62, 0.56), HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.draw.connect(func() -> void:
		var font: Font = l.label_settings.font if l.label_settings.font else ThemeDB.fallback_font
		var w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := l.size.y * 0.52
		l.draw_line(Vector2(fs * 0.45, y), Vector2(w + 2.0, y), Color(0.95, 0.35, 0.3), 3.0, true))
	return l


func _place() -> void:
	var w := size.x
	if w < 10.0:
		return
	var win := _window()
	var texts := get_node("Texts") as Control
	if stacked:
		# (v676) the look over its words: the words take what they need at the foot
		var th := 186.0
		_stage.position = Vector2(win.position.x + 4.0, win.position.y + 4.0)
		_stage.size = Vector2(win.size.x - 8.0, maxf(120.0, win.size.y - th - 8.0))
		texts.position = Vector2(win.position.x + 8.0, _stage.position.y + _stage.size.y + 18.0)
		texts.size = Vector2(win.size.x - 16.0, win.end.y - texts.position.y - 8.0)
	else:
		var sw := minf(196.0, w * 0.42)
		if trying():   # (v712: the stall stands round the hero, so it takes more of the window)
			sw = clampf(w * 0.56, 196.0, 430.0)
		_stage.size = Vector2(sw, win.size.y - 6.0)
		_stage.position = Vector2(win.position.x + 4.0, win.position.y + 4.0)
		texts.position = Vector2(_stage.position.x + sw + 6.0, win.position.y + 6.0)
		texts.size = Vector2(win.end.x - texts.position.x - 10.0, win.size.y - 12.0)
	# (v676: drawn at the stage's own size, so a taller window shows a bigger look, sharp)
	_stage.fit_to(_stage.size)
	_glass.position = Vector2.ZERO
	_glass.size = size
	queue_redraw()
	_glass.queue_redraw()


## The glass window inside the frame (under the awning).
func _window() -> Rect2:
	return Rect2(Vector2(12.0, AWNING + 6.0), Vector2(size.x - 24.0, size.y - AWNING - 16.0))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_glass.queue_redraw()
	if trying() and _tries.size() > 1:
		_try_t += delta
		if _try_t >= TRY_EVERY and not _stage.revealing():
			_wear((_try_i + 1) % _tries.size(), false)


func _draw() -> void:
	var w := size.x
	if w < 10.0:
		return
	# the shop's front: a dark wood frame, a little lit from the window
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.border_color = WOOD_LIGHT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	draw_style_box(sb, Rect2(Vector2(0, AWNING * 0.5), Vector2(w, size.y - AWNING * 0.5)))
	# the window: a warm-lit room behind the glass, a spotlight on the pedestal
	var win := _window()
	draw_rect(win, Color(0.07, 0.04, 0.03))
	var glow := DropScreen._soft_glow()
	var spot := Vector2(_stage.position.x + _stage.size.x * 0.5, (_stage.position.y + _stage.size.y * 0.6) if stacked else win.position.y + win.size.y * 0.55)
	draw_texture_rect(glow, Rect2(spot - Vector2(150, 130), Vector2(300, 260)), false, Color(_col, 0.38))
	draw_texture_rect(glow, Rect2(Vector2(win.end.x - win.size.x * 0.55, win.position.y - 30), Vector2(win.size.x * 0.7, win.size.y + 40)), false, Color(1.0, 0.75, 0.45, 0.12))
	# the spotlight's cone from the top of the window
	var top := Vector2(spot.x - 10.0, win.position.y)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-14, 0), top + Vector2(24, 0), spot + Vector2(80, 60), spot + Vector2(-80, 60)]),
			Color(1.0, 0.85, 0.6, 0.07))
	# the shelf the pedestal stands on (v676: under the stage, with the words below it, when stacked)
	var shelf := (_stage.position.y + _stage.size.y) if stacked else win.end.y - 14.0
	draw_rect(Rect2(Vector2(win.position.x, shelf), Vector2(win.size.x, 14.0)), WOOD_LIGHT.darkened(0.25))
	draw_rect(Rect2(Vector2(win.position.x, shelf), Vector2(win.size.x, 2.0)), WOOD_LIGHT.lightened(0.2))


func _draw_glass() -> void:
	var w := size.x
	if w < 10.0:
		return
	var win := _window()
	# glass: two soft streaks of light, drifting slowly
	var drift := fmod(_t * 0.04, 1.0)
	for k in 2:
		var x := win.position.x + win.size.x * fmod(0.62 + 0.22 * k + drift, 1.2) - win.size.x * 0.1
		var wd := 26.0 if k == 0 else 12.0
		var pts := PackedVector2Array([Vector2(x, win.position.y), Vector2(x + wd, win.position.y),
				Vector2(x + wd - 60.0, win.end.y), Vector2(x - 60.0, win.end.y)])
		var clip := Geometry2D.intersect_polygons(pts, PackedVector2Array([win.position, Vector2(win.end.x, win.position.y), win.end, Vector2(win.position.x, win.end.y)]))
		for poly in clip:
			_glass.draw_colored_polygon(poly, Color(1, 1, 1, 0.05))
	# the window's frame bars, over the glass
	_glass.draw_rect(win, WOOD_LIGHT, false, 4.0)
	# the awning: red and cream stripes, scalloped at the bottom
	var n := maxi(6, int(w / 44.0))
	var sw := w / n
	for i in n:
		var c := STRIPE_A if i % 2 == 0 else STRIPE_B
		var x0 := i * sw
		_glass.draw_rect(Rect2(Vector2(x0, 0), Vector2(sw, AWNING - 8.0)), c)
		var pts := PackedVector2Array()
		for j in 9:
			var a := PI * j / 8.0
			pts.append(Vector2(x0 + sw * 0.5 - cos(a) * sw * 0.5, AWNING - 8.0 + sin(a) * 9.0))
		_glass.draw_colored_polygon(pts, c)
	_glass.draw_rect(Rect2(Vector2(0, 0), Vector2(w, 5)), WOOD_LIGHT)
	# (the awning's shade on the top of the window)
	_glass.draw_rect(Rect2(Vector2(win.position.x, win.position.y), Vector2(win.size.x, 10)), Color(0, 0, 0, 0.25))
