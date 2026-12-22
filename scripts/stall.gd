class_name Stall
extends Container
## Version 655 (12-critic review of 633, fix 5: "shop and events as stages"; critics I and J on
## the Armory: "a store you'd browse for fun ... it is still a scrolling list of rows on a flat
## brick grid, with about 2.5 items on screen"; "make each tab a stall, with 3-4 items standing
## as 3D figures on priced plinths ... no rows"): a tab's looks stand on plinths along wooden
## shelves, three a shelf (four on a wide phone). Each is the hero wearing the look on a lit
## plinth, its name over it and its price on the plinth's face. A tap tries it on, as the rows
## did. A short last shelf is centred.

const ROW_H := 236.0   # one shelf: name, figure, plinth and the board under it
const GAP := 12.0   # between two plinths, and between two shelves
const BOARD := 14.0
const WOOD := Color(0.2, 0.12, 0.07)
const WOOD_LIGHT := Color(0.42, 0.27, 0.14)

var tint := Color(1.0, 0.62, 0.3)   # the stall's own light: amber in the Bazaar, gold in the Vault
## v661: the plinths drawn this much of their size (the Bazaar's shelf of tomorrow's covered
## looks stands smaller under today's).
var zoom := 1.0
var _cols := 3


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay()


func _get_minimum_size() -> Vector2:
	var n := _shown().size()
	var rows := ceili(float(n) / _cols) if n > 0 else 0
	return Vector2(0, maxf(0.0, rows * (ROW_H * zoom + GAP) - GAP + 8.0))


func _shown() -> Array:
	var out := []
	for c in get_children():
		if c is Control and (c as Control).visible:
			out.append(c)
	return out


func _lay() -> void:
	var w := size.x
	if w < 10.0:
		return
	var cols := Hud.grid_cols(w)
	if cols != _cols:
		_cols = cols
		update_minimum_size()
	var kids := _shown()
	var cw := (w - GAP * (cols - 1)) / cols
	var rh := ROW_H * zoom
	for i in kids.size():
		var row := i / cols
		var in_row := mini(cols, kids.size() - row * cols)
		var x0 := (w - (in_row * cw + (in_row - 1) * GAP)) * 0.5
		var r := Rect2(Vector2(x0 + (i % cols) * (cw + GAP), row * (rh + GAP)), Vector2(cw, rh))
		if is_equal_approx(zoom, 1.0):
			fit_child_in_rect(kids[i], r)
		else:   # (drawn at its own size, scaled down into the cell)
			var k: Control = kids[i]
			k.position = r.position
			k.size = r.size / zoom
			k.scale = Vector2(zoom, zoom)
	queue_redraw()


func _draw() -> void:
	var n := _shown().size()
	if n == 0 or size.x < 10.0:
		return
	var rows := ceili(float(n) / _cols)
	var glow := DropScreen._soft_glow()
	var rh := ROW_H * zoom
	for r in rows:
		var top := r * (rh + GAP)
		var y := top + rh - BOARD
		# the stall's back wall, lit warm behind the shelf
		draw_texture_rect(glow, Rect2(Vector2(-size.x * 0.1, top + 10.0), Vector2(size.x * 1.2, rh * 0.9)), false, Color(tint, 0.13))
		# the shelf board: lit edge on top, its shade under it, two iron brackets
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, BOARD)), WOOD_LIGHT.darkened(0.22))
		draw_rect(Rect2(Vector2(0, y), Vector2(size.x, 3)), WOOD_LIGHT.lightened(0.3))
		draw_rect(Rect2(Vector2(0, y + BOARD - 3.0), Vector2(size.x, 3)), WOOD.darkened(0.3))
		draw_rect(Rect2(Vector2(0, y + BOARD), Vector2(size.x, 7)), Color(0, 0, 0, 0.35))
		for x: float in [16.0, size.x - 30.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(x, y + BOARD), Vector2(x + 14, y + BOARD), Vector2(x + 14, y + BOARD + 4),
					Vector2(x + 4, y + BOARD + 14), Vector2(x, y + BOARD + 14)]), Color(0.22, 0.2, 0.24))


## One look on its plinth: the hero wearing it (a LookShots picture, gently floating in a
## spotlight), its name over it, its price (or OWNED, WEARING, SOON) on the plinth's face, and a
## deal's ribbon. `state`: "buy" (can pay), "poor" (can't yet), "owned", "worn", "soon".
class Plinth extends Button:
	const NAME_H := 26.0
	const FIG_TOP := 22.0
	const TOP_Y := 166.0   # the middle of the plinth's top
	const FRONT_H := 40.0

	var tint := Color(1.0, 0.62, 0.3)
	var state := "buy"
	## (v712) its look is on the hero in the Bazaar's stall now: a bright ring pulses round it.
	var on_stall := false:
		set(v):
			if v != on_stall:
				on_stall = v
				if _name:
					_name.modulate = Color(1.0, 0.82, 0.42) if v else Color.WHITE
				queue_redraw()
	var _fig: Control
	var _float := 0.0
	var _name: Label
	var _price: HBoxContainer
	var _cost: Label   # (v676: its letters shrink to fit a narrow plinth)
	var _ribbon: Label
	var _runs: Label   # (hard-pass fix 7a: "about 46 runs" on a tag on the shelf's edge under a Vault look)
	var _runs_tag: PanelContainer
	var _t := 0.0

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		_t = randf() * 6.0
		_name = Hud.label("", 18, Color.WHITE)
		_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		add_child(_name)
		_price = HBoxContainer.new()
		_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_price.alignment = BoxContainer.ALIGNMENT_CENTER
		_price.add_theme_constant_override("separation", 5)
		add_child(_price)
		resized.connect(_place)
		button_down.connect(func() -> void: modulate = Color(1.15, 1.12, 1.05))
		button_up.connect(func() -> void: modulate = Color.WHITE)

	## Its name, price and state, and a deal's ribbon ("" for none).
	func setup(title: String, cost: int, st: String, ribbon := "") -> void:
		state = st
		_name.text = title
		_name.label_settings.font_color = tint.lightened(0.45) if not (st in ["soon", "covered"]) else Color(0.62, 0.6, 0.66)
		if st == "covered":
			mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in _price.get_children():
			_price.remove_child(c)
			c.queue_free()
		_cost = null
		match st:
			"owned", "worn", "soon", "covered":
				var w := {"owned": "OWNED", "worn": "WEARING", "soon": "SOON", "covered": ribbon}[st] as String
				var l := Hud.label(w, 26 if st == "covered" else 17, Color(0.6, 1, 0.6) if st == "worn" else (Color(0.8, 0.95, 0.8) if st == "owned" else Color(0.66, 0.62, 0.72)))   # (covered: drawn at 0.6, so 26 reads as about 16)
				l.autowrap_mode = TextServer.AUTOWRAP_OFF
				_price.add_child(l)
			_:
				var cost_label := Hud.coin_row(20, _price, true)
				cost_label.text = Hud.thousands(cost)
				_cost = cost_label
				if st == "poor":
					cost_label.label_settings.font_color = Color(0.68, 0.6, 0.52)
		if ribbon != "" and st != "covered":
			_ribbon = Hud.label(ribbon, 13, Color(0.16, 0.08, 0.02))
			_ribbon.autowrap_mode = TextServer.AUTOWRAP_OFF
			var sb := StyleBoxFlat.new()
			sb.bg_color = tint.lightened(0.12)
			sb.set_corner_radius_all(7)
			sb.content_margin_left = 6
			sb.content_margin_right = 6
			_ribbon.add_theme_stylebox_override("normal", sb)
			add_child(_ribbon)
		_place()

	## Hard-pass fix 7a (the Vault's prices "are 2 years of play and I can't tell"): how many of
	## this player's runs it is away, written on the shelf's edge under the plinth.
	func runs_note(text: String) -> void:
		if _runs == null:
			# (a small dark tag hung on the board: bare letters straddled the board's lit edge)
			_runs_tag = PanelContainer.new()
			_runs_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.09, 0.06, 0.05, 0.9)
			sb.border_color = Color(0.86, 0.68, 0.36, 0.75)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(7)
			sb.content_margin_left = 9
			sb.content_margin_right = 9
			sb.content_margin_top = 0
			sb.content_margin_bottom = 0
			_runs_tag.add_theme_stylebox_override("panel", sb)
			_runs = Hud.label("", 13, Color(1.0, 0.9, 0.66))
			_runs.autowrap_mode = TextServer.AUTOWRAP_OFF
			_runs_tag.add_child(_runs)
			add_child(_runs_tag)
		_runs.text = text
		_place()

	## The hero wearing a Bazaar look (or any [slot, key]): its swatch, which shows the
	## picture once it is taken and the look's drawn symbol until then.
	func look_figure(hero: String, slot: String, key: String, base: Dictionary) -> void:
		var sw := StyleScreen.Swatch.new()
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.soft_edge = true   # (v664: no hard box edge through the hero, see legend_figure)
		sw.setup(hero, slot, key, base)
		_set_fig(sw)

	## The hero wearing Legend look `id`: the Vault's round symbol until the picture is taken.
	func legend_figure(id: String, slot: String, hero: String, ready: bool) -> void:
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := LegendPet.Icon.new()
		icon.kind = id
		icon.slot = slot
		icon.locked = not ready
		box.add_child(icon)
		var pic := TextureRect.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# Version 664 (re-review of 662: "shelf pictures are hard-cropped boxes that slice heroes
		# at the tile edges"): the picture fades out towards its edges, so a close-up on the look
		# ends softly in the stall's light instead of a straight cut through the hero.
		pic.material = HeroStage._see_through(true)
		box.add_child(pic)
		box.resized.connect(func() -> void:
			pic.position = Vector2.ZERO
			pic.size = box.size
			var s := minf(104.0, minf(box.size.x, box.size.y))
			icon.size = Vector2(s, s)
			icon.position = (box.size - icon.size) * 0.5)
		if ready and hero != "":
			# (held weakly: the stall can be rebuilt before the picture comes back, and a lambda
			# holding freed nodes is an engine error even when it checks them)
			var wp: WeakRef = weakref(pic)
			var wi: WeakRef = weakref(icon)
			LookShots.want(hero, "legend", id, func(t: Texture2D) -> void:
				var p := wp.get_ref() as TextureRect
				var ic := wi.get_ref() as CanvasItem
				if p != null and not p.is_queued_for_deletion():
					p.texture = t
					if ic != null:
						ic.visible = false)
		_set_fig(box)

	## A prize that is not a look (LookShots.want_prize: "coins", "purse", "gems", "hoard", ...),
	## as the Daily's streak gift (version 657).
	func prize_figure(kind: String) -> void:
		var pic := LookShots.prize_rect(kind, 120.0)
		pic.custom_minimum_size = Vector2.ZERO
		_set_fig(pic)

	func _set_fig(c: Control) -> void:
		if _fig:
			_fig.queue_free()
		_fig = c
		add_child(c)
		move_child(c, 0)   # (under the name, the price and the ribbon)
		if state == "soon":
			c.modulate = Color(0.45, 0.43, 0.5)
		_place()

	func _place() -> void:
		var w := size.x
		if w < 10.0:
			return
		_fit_name(w - 6.0)
		_name.update_minimum_size()
		_name.position = Vector2(0, 0)
		_name.size = Vector2(w, NAME_H)   # (v676: after the fit; before it the label kept the width of its 18 px letters)
		_fit_cost(_plinth_rx(w) * 2.0 - 12.0)
		if _fig:
			var fw := minf(w + 8.0, 172.0)
			_fig.size = Vector2(fw, TOP_Y - FIG_TOP + 4.0)
			_fig.position = Vector2((w - fw) * 0.5, FIG_TOP + _float)
		# (Dec 22 2026: the row is taller than the plate, and it hung from the plate's top: the
		# numbers sat on its lower edge, cut through) in the middle of the plate _draw makes
		var ph := _price.get_combined_minimum_size().y
		_price.position = Vector2(w * 0.5 - _plinth_rx(w) + 6.0, TOP_Y + 9.0 + (FRONT_H - 16.0 - ph) * 0.5 - 1.0)
		_price.size = Vector2(_plinth_rx(w) * 2.0 - 12.0, ph)
		if _runs_tag:
			_runs_tag.reset_size()
			_runs_tag.position = Vector2((w - _runs_tag.size.x) * 0.5, size.y - _runs_tag.size.y - 1.0)
		if _ribbon:
			_ribbon.reset_size()
			_ribbon.position = Vector2(w - _ribbon.size.x - 2.0, NAME_H + 2.0)
		queue_redraw()

	## The name in one line at the widest size that fits (never cut with "…").
	func _fit_name(room: float) -> void:
		var s := _name.label_settings
		var font: Font = s.font if s.font else ThemeDB.fallback_font
		var fs := 26 if state == "covered" else 18   # (tomorrow's shelf is drawn small: a bigger name)
		while fs > 12 and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + s.outline_size > room:
			fs -= 1
		s.font_size = fs

	## (v676) A price as wide as fits the plinth's front, coin and all ("1,000,000" on a narrow
	## shelf), from 20 px down to 13.
	func _fit_cost(room: float) -> void:
		if _cost == null:
			return
		var s := _cost.label_settings
		var font: Font = s.font if s.font else ThemeDB.fallback_font
		var row := _cost.get_parent() as HBoxContainer
		var coin := (row.get_child(0) as Control).get_combined_minimum_size().x + row.get_theme_constant("separation")
		var fs := 20
		while fs > 13 and font.get_string_size(_cost.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + s.outline_size + coin > room:
			fs -= 1
		s.font_size = fs
		_cost.update_minimum_size()

	func _plinth_rx(w: float) -> float:
		return minf(w * 0.43, 74.0)

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or _fig == null:
			return
		_t += delta
		_float = sin(_t * 1.5) * 2.5 - 1.0
		_fig.position.y = FIG_TOP + _float
		if on_stall:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		if w < 10.0:
			return
		var cx := w * 0.5
		var rx := _plinth_rx(w)
		var ry := 9.0
		var dim := state in ["soon", "covered"]
		var lit := tint if not dim else Color(0.4, 0.38, 0.46)
		var glow := DropScreen._soft_glow()
		# the spotlight from above, and its glow on the figure
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 12, NAME_H), Vector2(cx + 12, NAME_H),
				Vector2(cx + rx + 6, TOP_Y), Vector2(cx - rx - 6, TOP_Y)]), Color(1.0, 0.9, 0.7, 0.05 if dim else 0.08))
		draw_texture_rect(glow, Rect2(Vector2(cx - 90, 30), Vector2(180, 150)), false, Color(lit, 0.16 if dim else 0.32))
		# the plinth: a round block, dark stone with a band of the stall's colour
		var body := Color(0.13, 0.1, 0.09).lerp(lit, 0.08)
		var bot := TOP_Y + FRONT_H
		draw_rect(Rect2(Vector2(cx - rx, TOP_Y), Vector2(rx * 2.0, FRONT_H)), body)
		_ellipse(Vector2(cx, bot), rx, ry, body.darkened(0.25))
		# light from the left on its side, shade on the right
		draw_rect(Rect2(Vector2(cx - rx, TOP_Y), Vector2(rx * 0.3, FRONT_H)), Color(1, 1, 1, 0.05))
		draw_rect(Rect2(Vector2(cx + rx * 0.62, TOP_Y), Vector2(rx * 0.38, FRONT_H)), Color(0, 0, 0, 0.22))
		# the band near its foot, in the stall's colour
		draw_rect(Rect2(Vector2(cx - rx, bot - 6.0), Vector2(rx * 2.0, 3.0)), Color(lit, 0.75))
		# its top, lit, with a rim of the stall's colour and the figure's shade on it
		_ellipse(Vector2(cx, TOP_Y), rx, ry, body.lightened(0.28))
		_ellipse(Vector2(cx, TOP_Y), rx * 0.46, ry * 0.5, Color(0, 0, 0, 0.35))
		_ring(Vector2(cx, TOP_Y), rx, ry, Color(lit, 0.9), 2.0)
		# the price plate on its face
		var plate := Rect2(Vector2(cx - rx + 5.0, TOP_Y + 9.0), Vector2(rx * 2.0 - 10.0, FRONT_H - 16.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.04, 0.03, 0.95)
		sb.border_color = lit if state in ["buy", "worn"] else Color(0.45, 0.38, 0.32)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(9)
		draw_style_box(sb, plate)
		if state == "covered":
			_cloth(cx, rx)
		if on_stall:
			var pulse := 0.7 + 0.3 * sin(_t * 4.0)
			draw_texture_rect(glow, Rect2(Vector2(cx - rx - 30, TOP_Y - 40), Vector2(rx * 2.0 + 60, 80)), false, Color(1.0, 0.82, 0.45, 0.6 * pulse))
			_ring(Vector2(cx, TOP_Y), rx + 6.0, ry + 3.5, Color(1.0, 0.92, 0.6, pulse), 4.0)
			_ring(Vector2(cx, bot), rx + 5.0, ry + 2.5, Color(1.0, 0.84, 0.48, 0.75 * pulse), 3.0)
			draw_rect(Rect2(Vector2(cx - rx, TOP_Y), Vector2(rx * 2.0, FRONT_H)), Color(1.0, 0.8, 0.4, 0.1 * pulse))

	## Version 661 (the v660 check: "the Bazaar's three looks on one shelf over a half-empty
	## panel"): tomorrow's look, under a cloth thrown over its plinth, a question mark on it.
	func _cloth(cx: float, rx: float) -> void:
		var base := TOP_Y + 5.0
		var top := FIG_TOP + 34.0
		var dome := rx * 0.62
		var pts := PackedVector2Array()
		pts.append(Vector2(cx - rx * 1.06, base))
		for i in 13:   # up the left side, over the dome, down the right
			var a := PI + PI * i / 12.0
			pts.append(Vector2(cx + cos(a) * dome, top + dome + sin(a) * dome))
		pts.append(Vector2(cx + rx * 1.06, base))
		for i in range(8, -1, -1):   # the hem, hanging in loose folds
			var x := cx - rx * 1.06 + rx * 2.12 * i / 8.0
			pts.append(Vector2(x, base + (5.0 if i % 2 == 1 else 0.0)))
		var cloth := Color(0.3, 0.15, 0.1).lerp(tint, 0.14)
		draw_colored_polygon(pts, cloth)
		# light from the left, shade on the right, and three folds down from the crown
		draw_colored_polygon(PackedVector2Array([Vector2(cx - dome, top + dome), Vector2(cx - dome * 0.35, top + dome * 0.2),
				Vector2(cx - rx * 0.4, base), Vector2(cx - rx * 1.0, base)]), Color(1, 1, 1, 0.06))
		draw_colored_polygon(PackedVector2Array([Vector2(cx + dome * 0.45, top + dome * 0.25), Vector2(cx + dome, top + dome),
				Vector2(cx + rx * 1.04, base), Vector2(cx + rx * 0.5, base)]), Color(0, 0, 0, 0.25))
		for f: float in [-0.55, 0.05, 0.6]:
			draw_line(Vector2(cx + dome * f * 0.6, top + dome * 0.5), Vector2(cx + rx * f, base + 3.0), cloth.darkened(0.35), 2.0, true)
		var font := get_theme_default_font()
		var q := "?"
		var fs := 44
		var qs := font.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string_outline(font, Vector2(cx - qs.x * 0.5, top + dome + qs.y * 0.3), q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.06, 0.03, 0.02, 0.9))
		draw_string(font, Vector2(cx - qs.x * 0.5, top + dome + qs.y * 0.3), q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(tint.lightened(0.3), 0.85))

	func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 28:
			var a := TAU * i / 28.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)

	func _ring(c: Vector2, rx: float, ry: float, col: Color, wd: float) -> void:
		var pts := PackedVector2Array()
		for i in 29:
			var a := TAU * i / 28.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_polyline(pts, col, wd, true)
