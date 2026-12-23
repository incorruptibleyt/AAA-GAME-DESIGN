class_name RelicScreen
extends ColorRect
## Build 962: the relics (relics.gd), from their stand in the tavern. The one carried is shown big
## at the top; below, all twelve: a tap on one that is won carries it from the next run on, a tap
## on a dark one tells how many more runs win it.

signal closed
signal picked(id: String)

const STONE := Color(0.135, 0.095, 0.17)
const STONE_DARK := Color(0.075, 0.055, 0.095)
const UNWON := Color(0.21, 0.175, 0.27)   # (a cell that is not won: light enough for its dark shape)

var _sub: Label
var _top: HBoxContainer
var _pic: TextureRect
var _chip: Label
var _name: Label
var _text: Label
var _more: Label
var _panel: PanelContainer
var _grid: GridContainer
var _cfg: ConfigFile
var _show := ""          # the one at the top


func _init() -> void:
	name = "RelicScreen"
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
	col.add_child(Hud.label("RELICS", 42, Hud.GOLD))
	_sub = Hud.label("", 18, Color(0.93, 0.9, 0.84))
	col.add_child(_sub)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_panel)
	_top = HBoxContainer.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_theme_constant_override("separation", 12)
	_panel.add_child(_top)
	_pic = _picture(190)
	_top.add_child(_pic)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	_top.add_child(v)
	_chip = Hud.label("", 16, Color(0.12, 0.07, 0.02))
	_chip.label_settings.outline_size = 0
	_chip.autowrap_mode = TextServer.AUTOWRAP_OFF
	_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var pill := StyleBoxFlat.new()
	pill.bg_color = Hud.GOLD
	pill.set_corner_radius_all(12)
	pill.content_margin_left = 12
	pill.content_margin_right = 12
	pill.content_margin_top = 2
	pill.content_margin_bottom = 3
	_chip.add_theme_stylebox_override("normal", pill)
	v.add_child(_chip)
	_name = Hud.label("", 32, Hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_name)
	_text = Hud.label("", 20, Color(0.95, 0.93, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_text)
	_more = Hud.label("", 17, Color(0.78, 0.75, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_more)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(Hud.scroll_window(scroll))
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_grid)
	var back := Hud.button("BACK", 24)
	back.custom_minimum_size = Vector2(180, 72)
	back.pressed.connect(close)
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_child(back)
	col.add_child(box)
	resized.connect(func(): if visible: _fill())


static func _picture(px: float) -> TextureRect:
	var t := TextureRect.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	return t


func open_for(cfg: ConfigFile) -> void:
	_cfg = cfg
	_show = Relics.worn(cfg)
	if _show == "":
		_show = Relics.LIST[0].id
	visible = true
	_fill()


## The save changed (another one is carried now).
func refresh(cfg: ConfigFile) -> void:
	_cfg = cfg
	if visible:
		_fill()


func _fill() -> void:
	var n := Relics.won(_cfg)
	var all := Relics.LIST.size()
	var left := Relics.left(_cfg)
	_sub.text = "All %d won! Tap one to carry it into your runs." % all if n >= all \
			else "%d of %d won. %s" % [n, all, "The next one is %s away!" % _runs(maxi(1, left))]
	_fill_top()
	for c in _grid.get_children():   # (not free(): one of them may be the button being tapped right now)
		_grid.remove_child(c)
		c.queue_free()
	var cols := 6 if size.x >= 1100.0 else (4 if size.x >= 700.0 else 3)
	_grid.columns = cols
	var w := minf((size.x - 60.0 - (cols - 1) * 10.0) / cols, 200.0)
	# (as tall as the window has room for, so a tall phone shows no empty stone below them)
	var h := clampf((size.y - 480.0) / ceilf(float(all) / cols) - 10.0, 148.0, 186.0)
	for i in all:
		_grid.add_child(_cell(i, w, h, i < n))


static func _runs(n: int) -> String:
	return "1 run" if n == 1 else "%d runs" % n


func _fill_top() -> void:
	var r := Relics.def(_show)
	var i := Relics.LIST.find(r)
	var got := Relics.owns(_cfg, _show)
	var on := Relics.worn(_cfg) == _show
	var col: Color = r.col
	var sb := StyleBoxFlat.new()
	sb.bg_color = STONE.lerp(col, 0.12) if got else STONE_DARK
	sb.border_color = Hud.GOLD if on else (col.darkened(0.25) if got else Color(0.3, 0.26, 0.36))
	sb.set_border_width_all(4)
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", sb)
	_pic.texture = Relics.picture(_show)
	_pic.modulate = Color.WHITE if got else Color(0.02, 0.01, 0.03, 0.95)
	_chip.text = "YOU CARRY THIS" if on else ("YOURS" if got else "NOT WON YET")
	(_chip.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Hud.GOLD if on else Color(0.72, 0.68, 0.8)
	_name.text = str(r.title) if got else "???"
	_text.text = Relics.words(r) if got else "Finish %s to win it." % _more_runs(Relics.runs_to(_cfg, i))
	var k := Relics.kills(_cfg, _show)
	_more.text = ("Foes it has destroyed: %s" % Hud.thousands(k) if k > 0 else "Fights beside you in every room.") if got else "A run counts when you beat a boss or reach room 3."


static func _more_runs(n: int) -> String:
	return "1 more run" if n == 1 else "%d more runs" % n


func _cell(i: int, w: float, h: float, got: bool) -> Control:
	var r: Dictionary = Relics.LIST[i]
	var on: bool = Relics.worn(_cfg) == str(r.id)
	var col: Color = r.col
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # (a drag on it still scrolls)
	b.custom_minimum_size = Vector2(w, h)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = (STONE.lerp(col, 0.2) if on else STONE.lerp(col, 0.08)) if got else UNWON
		if st == "pressed":
			sb.bg_color = sb.bg_color.lightened(0.15)
		sb.border_color = Hud.GOLD if on else (col.darkened(0.3) if got else Color(0.33, 0.28, 0.41))
		sb.set_border_width_all(4 if on else 2)
		sb.border_width_bottom = 7 if on else 5
		sb.set_corner_radius_all(12)
		b.add_theme_stylebox_override(st, sb)
	var v := VBoxContainer.new()
	Hud.full(v)
	v.offset_top = 6
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	b.add_child(v)
	var t := _picture(h - 54.0)
	t.texture = Relics.picture(r.id)
	if not got:
		t.modulate = Color(0.03, 0.02, 0.05, 0.96)
	v.add_child(t)
	var l := Hud.label(str(r.title) if got else ("Next: %s" % _runs(maxi(1, Relics.left(_cfg))) if i == Relics.won(_cfg) else "in %s" % _runs(Relics.runs_to(_cfg, i))), 16,
		(Color(1.0, 0.95, 0.82) if got else (Hud.GOLD if i == Relics.won(_cfg) else Color(0.8, 0.77, 0.87))))
	l.custom_minimum_size.x = w - 8
	v.add_child(l)
	b.pressed.connect(func():
		_show = r.id
		if got and not on:
			Sfx.play("catch", 0.8)
			picked.emit(r.id)      # (the game writes it down and calls refresh)
		else:
			Sfx.play("click")
			_fill_top())
	return b


func close() -> void:
	if not visible:
		return
	Sfx.play("click")
	visible = false
	for c in _grid.get_children():
		c.queue_free()
	_pic.texture = null
	closed.emit()
