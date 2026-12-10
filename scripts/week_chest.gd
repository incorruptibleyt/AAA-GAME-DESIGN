class_name WeekChest
extends RefCounted
## Archero 2 review fix 3 (Dec 10 2026, "a free daily habit with other people": "a weekly chest
## for playing any 5 of 7 days"): play the Daily Crypt's Official run on any 5 days of a week
## and the Week Chest opens: a Bone Drop and coins. A week runs Monday to Sunday in Daily days
## (they turn at 07:00 UTC, Curses.DAY_START_HOURS). Missing a day or two costs nothing, so the
## Daily stays a habit, not a chore (a streak breaks; the week forgives).
##
## No save of its own for the days: a day counts when its Official run was used
## (Curses.official_used), which the Daily already keeps. Only "opened" is saved, per week.

const SECTION := "week"
const NEED := 5
const COINS := 300
const LETTERS := ["M", "T", "W", "T", "F", "S", "S"]
## Weeks kept in the save (older "opened" keys are dropped).
const KEEP_WEEKS := 8


## The Monday that starts `date`'s week (today's by default), as "2026-12-07".
static func monday(date := "") -> String:
	return Deals.week(date)


static func _unix(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date)


## Seven bools, Monday first: which days of `date`'s week had their Official Daily played.
static func days(cfg: ConfigFile, date := "") -> Array:
	var start := _unix(monday(date))
	var out := []
	for i in 7:
		out.append(Curses.official_used(cfg, Time.get_date_string_from_unix_time(start + i * 86400)))
	return out


static func count(cfg: ConfigFile, date := "") -> int:
	return days(cfg, date).count(true)


## Today's place in its week, 0 = Monday.
static func today_index(date := "") -> int:
	if date == "":
		date = Curses.today()
	return (_unix(date) - _unix(monday(date))) / 86400


static func opened(cfg: ConfigFile, date := "") -> bool:
	return bool(cfg.get_value(SECTION, monday(date), false))


## Days this week still to play, today included when its Official run is still to play.
static func days_left(cfg: ConfigFile, date := "") -> int:
	if date == "":
		date = Curses.today()
	var i := today_index(date)
	return 6 - i + (0 if Curses.official_used(cfg, date) else 1)


## Whether the chest can still open this week.
static func reachable(cfg: ConfigFile, date := "") -> bool:
	return opened(cfg, date) or count(cfg, date) + days_left(cfg, date) >= NEED


## Opens `date`'s Week Chest into `cfg` once its week has NEED days played: a Bone Drop goes
## in the save; the caller adds the COINS. Returns whether it opened now.
static func claim(cfg: ConfigFile, date: String) -> bool:
	if opened(cfg, date) or count(cfg, date) < NEED:
		return false
	cfg.set_value(SECTION, monday(date), true)
	cfg.set_value(SECTION, REVEAL, monday(date))   # (round 2: opened for real on the Daily screen)
	Drops.add(cfg)
	var oldest := _unix(monday(date)) - KEEP_WEEKS * 7 * 86400
	for k: String in cfg.get_section_keys(SECTION):
		if k != REVEAL and k.length() == 10 and _unix(k) < oldest:
			cfg.erase_section_key(SECTION, k)
	return true


## Round-2 Archero 2 review fix 3 ("the chest's payoff is a thin banner"): a chest filled by a
## run waits, saved, to be opened on the Daily screen (Hud.open_week_chest), once.
const REVEAL := "reveal"


static func reveal_waiting(cfg: ConfigFile) -> bool:
	return str(cfg.get_value(SECTION, REVEAL, "")) != ""


static func reveal_done(cfg: ConfigFile) -> void:
	if cfg.has_section_key(SECTION, REVEAL):
		cfg.erase_section_key(SECTION, REVEAL)


## The line for the title, the end screen and MODES: "Week Chest 3/5 days".
static func short_line(cfg: ConfigFile, date := "") -> String:
	if reveal_waiting(cfg):
		return "Week Chest full: open it on the Daily!"
	if opened(cfg, date):
		return "Week Chest opened"
	return "Week Chest %d/%d days" % [count(cfg, date), NEED]


## What the strip on the Daily screen says when tapped.
static func tip(cfg: ConfigFile, date := "") -> String:
	if opened(cfg, date):
		return "Week Chest opened! A new week starts on Monday."
	if not reachable(cfg, date):
		return "Week Chest: play the Daily on any %d days of a week. A new week starts on Monday." % NEED
	return "Week Chest: play the Daily on any %d days this week for a Bone Drop and %d coins. Missed days are fine." % [NEED, COINS]


## The week on the Daily screen: a day disc for each day (Monday first, gold with a tick once
## played, today's ringed), then the chest and how many days it has. A tap says what it is.
class Strip extends Button:
	const DOT := 13.0
	const STEP := 31.0
	const GOLD := Color(1.0, 0.8, 0.3)
	var played: Array = [false, false, false, false, false, false, false]
	var today := 0
	var done := false
	var reach := true
	var _caption: Label
	var _count: Label
	var _chest: TextureRect
	var _dots: Control

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 2)
		add_child(col)
		_caption = Hud.label("WEEK CHEST", 15, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		_caption.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(_caption)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 4)
		col.add_child(row)
		_dots = Control.new()
		_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dots.custom_minimum_size = Vector2(STEP * 7.0, 44)
		_dots.draw.connect(_draw_dots)
		row.add_child(_dots)
		_chest = LookShots.prize_rect("drop", 42)
		row.add_child(_chest)
		_count = Hud.label("", 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		_count.autowrap_mode = TextServer.AUTOWRAP_OFF
		_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_count)
		col.resized.connect(func() -> void: custom_minimum_size = col.get_combined_minimum_size())

	func show_week(cfg: ConfigFile) -> void:
		played = WeekChest.days(cfg)
		today = WeekChest.today_index()
		done = WeekChest.opened(cfg)
		reach = WeekChest.reachable(cfg)
		var n := played.count(true)
		_caption.text = "WEEK CHEST: OPENED!" if done else ("WEEK CHEST: ANY %d DAYS" % WeekChest.NEED)
		_count.text = "" if done else "%d/%d" % [mini(n, WeekChest.NEED), WeekChest.NEED]
		_chest.modulate = Color(1, 1, 1, 1.0 if reach or done else 0.45)
		_dots.queue_redraw()

	func _draw_dots() -> void:
		var font := ThemeDB.fallback_font
		if _caption.label_settings and _caption.label_settings.font:
			font = _caption.label_settings.font
		for i in 7:
			var c := Vector2(STEP * (i + 0.5), DOT + 2.0)
			var on: bool = played[i]
			if on:
				_dots.draw_circle(c, DOT, GOLD)
				_dots.draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 5), c + Vector2(6.5, -5)]),
					Color(0.22, 0.12, 0.02), 3.0, true)
			elif i == today:
				_dots.draw_circle(c, DOT, Color(0.3, 0.2, 0.06, 0.9))
				_dots.draw_arc(c, DOT - 1.5, 0.0, TAU, 32, GOLD, 3.0, true)
			elif i < today:
				_dots.draw_circle(c, DOT, Color(0.12, 0.1, 0.14, 0.9))   # a missed day: no harm done
			else:
				_dots.draw_circle(c, DOT, Color(0.12, 0.1, 0.14, 0.7))
				_dots.draw_arc(c, DOT - 1.0, 0.0, TAU, 32, Color(GOLD, 0.35), 1.5, true)
			var col := GOLD if on or i == today else Color(0.75, 0.72, 0.8, 0.75)
			var s := 13
			var w := font.get_string_size(WeekChest.LETTERS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
			_dots.draw_string(font, Vector2(c.x - w * 0.5, DOT * 2.0 + 16.0), WeekChest.LETTERS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, s, col)
