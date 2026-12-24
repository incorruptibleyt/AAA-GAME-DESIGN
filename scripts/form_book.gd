class_name FormBook
extends ColorRect
## Build 960: the Book of Forms, open on its stand in the tavern: a page for each of the ten
## Final Forms (final_forms.gd). A page always tells which two blessings make it; the picture and
## the name stay a dark shape and "???" until it was found once.

signal closed

const PAGE := Color(0.93, 0.85, 0.66)
const PAGE_OLD := Color(0.60, 0.53, 0.42)
const INK := Color(0.2, 0.11, 0.06)
var _page_w := 232.0

var _sub: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _cfg: ConfigFile
var _hero := ""
var _cols := 0


func _init() -> void:
	name = "FormBook"
	color = Color(0.05, 0.028, 0.02, 1.0)
	Hud.backdrop(self, "crypt")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var col := VBoxContainer.new()
	Hud.full(col)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 18
	col.offset_bottom = -18
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	visibility_changed.connect(func(): if visible: Hud.safe_pad(col))
	col.add_child(Hud.label("BOOK OF FORMS", 42, Hud.GOLD))
	_sub = Hud.label("", 18, Color(0.93, 0.9, 0.84))
	col.add_child(_sub)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(Hud.scroll_window(_scroll))
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list)
	var back := Hud.button("BACK", 24)
	back.custom_minimum_size = Vector2(180, 72)
	back.pressed.connect(close)
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_child(back)
	col.add_child(box)
	resized.connect(func():
		if visible and _want_cols() != _cols:
			_fill())


## The pages from the save `cfg`, hero `id`'s own first.
func open_book(cfg: ConfigFile, id: String) -> void:
	_cfg = cfg
	_hero = id
	FinalForms.read(cfg)
	var n := FinalForms.found(cfg)
	var all := FinalForms.LIST.size()
	_sub.text = "All %d found! Every form is yours." % all if n >= all \
			else "%d of %d found. Pick both blessings in one run and your attack becomes the form." % [n, all]
	visible = true
	_fill()
	_scroll.scroll_vertical = 0


func _want_cols() -> int:
	return 4 if size.x >= 800.0 else 2   # (a hero's two forms side by side, always)


func _fill() -> void:
	for c in _list.get_children():
		c.free()
	_cols = _want_cols()
	_page_w = minf((size.x - 56.0) / _cols - 12.0, 300.0)
	var ids: Array = Heroes.LIST.map(func(h: Dictionary) -> String: return h.id)
	ids.erase(_hero)
	ids.push_front(_hero)
	var pages: Array = []
	for id: String in ids:
		pages.append_array(FinalForms.of_hero(id))
	var grid := GridContainer.new()
	grid.columns = _cols
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_list.add_child(grid)
	for f: Dictionary in pages:
		grid.add_child(_page(f))


func _page(f: Dictionary) -> Control:
	var n := FinalForms.times(_cfg, f.id)
	var got := n > 0
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.custom_minimum_size = Vector2(_page_w, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAGE if got else PAGE_OLD
	sb.border_color = Hud.GOLD if got else Color(0.33, 0.24, 0.16)
	sb.set_border_width_all(4)
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 4
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var hero := Heroes.get_hero(f.hero)
	v.add_child(_ink(str(hero.get("title", f.hero)).to_upper(), 16, Color(INK, 0.75)))
	var pic := TextureRect.new()
	pic.texture = FinalForms.picture(f.id)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(_page_w - 18, 176)
	if not got:
		pic.modulate = Color(0.1, 0.06, 0.05, 0.92)   # (its shape only)
	v.add_child(pic)
	var name_l := _ink(str(f.title) if got else "???", 26, INK)
	name_l.label_settings.font = Hud.UI_FONT
	v.add_child(name_l)
	var t := _ink(str(f.text) if got else "Not found yet", 16, Color(INK, 0.9))
	t.custom_minimum_size.y = 44
	v.add_child(t)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	v.add_child(row)
	for i in 2:
		var u := Upgrades.get_def(f.parts[i])
		var one := VBoxContainer.new()
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.custom_minimum_size.x = (_page_w - 32) * 0.5
		one.add_theme_constant_override("separation", 1)
		var ic := BlessingIcon.new()
		ic.zoom = 0.8
		ic.show_for(u)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		one.add_child(ic)
		var w := _ink(Heroes.shot_words(str(u.title), f.hero), 16, INK)
		# (narrow pages, on a big screen: "Sharpened" must fit in one piece)
		var wf: Font = w.label_settings.font if w.label_settings.font else ThemeDB.fallback_font
		while w.label_settings.font_size > 11 and Hud.widest_word(w.text, wf, w.label_settings.font_size) > one.custom_minimum_size.x - 2.0:
			w.label_settings.font_size -= 1
		w.custom_minimum_size.y = 38
		w.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		one.add_child(w)
		row.add_child(one)
		if i == 0:
			var plus := _ink("+", 26, INK)
			plus.autowrap_mode = TextServer.AUTOWRAP_OFF
			plus.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			plus.custom_minimum_size.y = 50
			row.add_child(plus)
	return p


static func _ink(text: String, px: int, col: Color) -> Label:
	var l := Hud.label(text, px, col)
	l.label_settings.outline_size = 0
	l.label_settings.shadow_size = 0
	l.label_settings.shadow_color = Color(0, 0, 0, 0)
	return l


func close() -> void:
	if not visible:
		return
	Sfx.play("click")
	visible = false
	for c in _list.get_children():
		c.queue_free()   # (ten pictures' memory)
	closed.emit()
