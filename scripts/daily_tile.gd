class_name DailyTile
extends Button
## Round-2 Archero 2 review fix 3 (Dec 10 2026, "the Daily is two taps deep, under MODES; put
## it first"): today's Daily Crypt on the title, one tap from the lobby. Its name and the day's
## theme, the week's seven days (gold once played, today ringed) and the Week Chest's count. Its
## tag (placed by Hud) says PLAY while today's Official run waits, OPEN! while a full Week Chest
## waits to be opened, and DONE after.

const W := 164.0
const GOLD := Color(1.0, 0.8, 0.3)
const DOT := 7.0
const STEP := 19.0

var played: Array = [false, false, false, false, false, false, false]
var today := 0
var mode := "ready"   # ready, chest, done
var _theme: Label
var _count: Label
var _dots: Control
var _glow: Control
var _box: StyleBoxFlat
var _t := 0.0


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(W, 0)
	_box = StyleBoxFlat.new()
	_box.bg_color = Color(0.09, 0.05, 0.11, 0.9)
	_box.border_color = GOLD
	_box.set_border_width_all(3)
	_box.set_corner_radius_all(16)
	_box.shadow_color = Color(0, 0, 0, 0.45)
	_box.shadow_size = 6
	_box.shadow_offset = Vector2(0, 3)
	var down := _box.duplicate() as StyleBoxFlat
	down.bg_color = Color(0.16, 0.1, 0.16, 0.95)
	for st in ["normal", "hover", "focus"]:
		add_theme_stylebox_override(st, _box)
	for st in ["pressed", "hover_pressed"]:
		add_theme_stylebox_override(st, down)
	# A soft gold glow behind the tile while it has something to do (it breathes, _process).
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.show_behind_parent = true
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	col.position = Vector2(10, 8)
	add_child(col)
	var head := Hud.label("DAILY", 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	Hud.chunky(head.label_settings)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(head)
	_theme = Hud.label("", 14, Color(1.0, 0.93, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
	_theme.autowrap_mode = TextServer.AUTOWRAP_OFF
	_theme.clip_text = true
	_theme.custom_minimum_size.x = W - 20.0
	col.add_child(_theme)
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.custom_minimum_size = Vector2(STEP * 7.0, DOT * 2.0 + 6.0)
	_dots.draw.connect(_draw_dots)
	col.add_child(_dots)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	row.add_child(LookShots.prize_rect("drop", 24))
	_count = Hud.label("", 14, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_count)
	col.add_child(row)
	col.resized.connect(func() -> void:
		custom_minimum_size = Vector2(W, col.get_combined_minimum_size().y + 16.0)
		size = custom_minimum_size)
	resized.connect(func() -> void:
		_glow.position = Vector2(-14, -14)
		_glow.size = size + Vector2(28, 28))


## `days`: seven bools, Monday first; `n` days played this week; `opened`: the chest is open.
func show_day(theme: String, days: Array, today_i: int, n: int, opened: bool, state: String) -> void:
	_theme.text = theme
	played = days
	today = today_i
	mode = state
	_count.text = ("Week Chest open" if opened and state != "chest" else "Week Chest %d/%d" % [mini(n, WeekChest.NEED), WeekChest.NEED])
	var done := state == "done"
	_box.border_color = Color(0.5, 0.45, 0.55) if done else GOLD
	_box.bg_color = Color(0.07, 0.05, 0.09, 0.82) if done else Color(0.09, 0.05, 0.11, 0.9)
	_dots.queue_redraw()
	_glow.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if mode != "done":
		_glow.queue_redraw()


func _draw_glow() -> void:
	if mode == "done":
		return
	var k := 0.5 + 0.5 * sin(_t * (4.0 if mode == "chest" else 2.2))
	var r := Rect2(Vector2.ZERO, _glow.size)
	for i in 4:
		var g := r.grow(-3.0 * i)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.72, 0.2, (0.05 + 0.07 * k) * (1.0 if mode == "chest" else 0.7))
		sb.set_corner_radius_all(int(28 - 3 * i))
		_glow.draw_style_box(sb, g)


func _draw_dots() -> void:
	for i in 7:
		var c := Vector2(STEP * (i + 0.5), DOT + 2.0)
		var on: bool = played[i]
		if on:
			_dots.draw_circle(c, DOT, GOLD)
			_dots.draw_polyline(PackedVector2Array([c + Vector2(-3.5, 0), c + Vector2(-1, 3), c + Vector2(4, -3)]),
				Color(0.22, 0.12, 0.02), 2.0, true)
		elif i == today:
			_dots.draw_circle(c, DOT, Color(0.3, 0.2, 0.06, 0.9))
			_dots.draw_arc(c, DOT - 1.0, 0.0, TAU, 24, GOLD, 2.0, true)
		else:
			_dots.draw_circle(c, DOT, Color(0.16, 0.13, 0.18, 0.9))
			if i > today:
				_dots.draw_arc(c, DOT - 0.5, 0.0, TAU, 24, Color(GOLD, 0.35), 1.2, true)
