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
const AMBER := Color(1.0, 0.62, 0.3)
const FRAME := 14.0   # how wide the window's wooden frame is

var _planks: Texture2D = load(MenuBackdrop.PLACES + "planks_c.webp")
var _awning: Texture2D = load(MenuBackdrop.PLACES + "shop_awning.webp")
var _board: Texture2D = load(MenuBackdrop.PLACES + "shop_shelf.webp")
var _frame: Texture2D = load(MenuBackdrop.PLACES + "shop_frame.webp")

var _stage: HeroStage
var _tag: Label
var _name: Label
var _kind: Label
var _price: HBoxContainer
var _try: Label
var _glass: Control
var _key := ""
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


## (v676) The deal's tag on two lines in the tall window ("VAULT DEAL" over "25% OFF").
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
		# (Version 663: it names its own shelf.) (round-2 Archero 2 review: "25% OFF over a crossed-out price reads as a sale to a kid")
		# the shelf's pick says what it is; the price is just the price
		tag = "BACK-ROOM PICK" if r.get("back_room", false) else "LOOK OF THE WEEK"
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
	return Rect2(Vector2(FRAME, AWNING + 6.0), Vector2(size.x - FRAME * 2.0, size.y - AWNING - 6.0 - FRAME))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if trying() and _tries.size() > 1:
		_try_t += delta
		if _try_t >= TRY_EVERY and not _stage.revealing():
			_wear((_try_i + 1) % _tries.size(), false)


func _draw() -> void:
	var w := size.x
	if w < 10.0:
		return
	# the window: a room of dark planks, warm-lit, a spotlight on the pedestal
	var win := _window()
	draw_rect(win.grow(6.0), Color(0.05, 0.03, 0.025))
	var pk := minf(2.4, 1000.0 / maxf(win.size.x, win.size.y))   # (never past the picture's edge)
	draw_texture_rect_region(_planks, win, Rect2(Vector2(12, 12), win.size * pk), Color(0.52, 0.42, 0.36))
	var glow := DropScreen._soft_glow()
	draw_texture_rect(glow, Rect2(win.position - Vector2(win.size.x * 0.3, win.size.y * 0.5), Vector2(win.size.x * 1.6, win.size.y)), false, Color(0.0, 0.0, 0.0, 0.55))   # (the awning's shade)
	var spot := Vector2(_stage.position.x + _stage.size.x * 0.5, (_stage.position.y + _stage.size.y * 0.6) if stacked else win.position.y + win.size.y * 0.55)
	draw_texture_rect(glow, Rect2(spot - Vector2(170, 150), Vector2(340, 300)), false, Color(_col.lerp(Color(1.0, 0.72, 0.42), 0.5), 0.36))
	# behind the words: darker, so they read
	if not stacked:
		draw_texture_rect(glow, Rect2(Vector2(win.end.x - win.size.x * 0.72, win.position.y - win.size.y * 0.2), Vector2(win.size.x * 0.9, win.size.y * 1.4)), false, Color(0.04, 0.02, 0.02, 0.8))
	# the shelf the pedestal stands on (v676: under the stage, with the words below it, when stacked)
	var shelf := (_stage.position.y + _stage.size.y) if stacked else win.end.y - 14.0
	Stall.board(self, _board, Rect2(win.position.x - 8.0, shelf, win.size.x + 16.0, 15.0), false)


## Over the glass: the window's wooden frame and the awning (pictures of real ones: shop_frame and
## shop_awning in tools/blender/menu_art/sets.py).
func _draw_glass() -> void:
	var w := size.x
	if w < 10.0:
		return
	var win := _window()
	Stall.frame(_glass, _frame, win.grow(FRAME), 80.0, FRAME * 1.77)
	# the awning's shade on the top of the window
	var glow := DropScreen._soft_glow()
	_glass.draw_texture_rect_region(glow, Rect2(win.position.x, win.position.y, win.size.x, 26.0), Rect2(glow.get_width() * 0.3, glow.get_height() * 0.5, glow.get_width() * 0.4, glow.get_height() * 0.5), Color(0, 0, 0, 0.8))
	# the awning, as many stripes as the width takes, a knob at each end
	var t := _awning.get_size()
	var h := AWNING + 12.0
	var k := h / t.y   # (drawn at one scale: its middle stripes left out or repeated)
	var half := w * 0.5 / k
	if half <= t.x * 0.5:
		_glass.draw_texture_rect_region(_awning, Rect2(0, -4.0, w * 0.5, h), Rect2(0, 0, half, t.y))
		_glass.draw_texture_rect_region(_awning, Rect2(w * 0.5, -4.0, w * 0.5, h), Rect2(t.x - half, 0, half, t.y))
	else:
		_glass.draw_texture_rect(_awning, Rect2(0, -4.0, w, h), false)
