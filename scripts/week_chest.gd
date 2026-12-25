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


## Round-4 review fix 2 (40 critics on build 795: "five days of Dailies pay 300 coins and a
## drop, less than one day's Today chest: the week has no pull"): the Week Chest also holds a
## new look, the same one all week and shown on the chest from Monday. It is one of the looks
## otherwise found only in Bone Drops (or bought in the Bazaar) that the player hasn't found:
## the one whose name hashes lowest with the week's Monday, so finding another look midweek
## never changes it (and Bone Drops pass it by while there's another to give: Drops.roll).
## [] once every one is found (the chest is coins and a drop again).
static func look(cfg: ConfigFile, date := "") -> Array:
	var week := monday(date)
	var best: Array = []
	var best_h := 0
	var best_r := 99
	# (the most visible first: something on the head, then an aura, a glow, and a dye last)
	for i in Drops.TIERS.size():
		for lk: Array in Drops.missing_looks(cfg, i):
			var r := LOOK_ORDER.find(str(lk[0]))
			r = r if r >= 0 else LOOK_ORDER.size()
			var h := hash(week + "/" + str(lk[0]) + "/" + str(lk[1]))
			if best.is_empty() or r < best_r or (r == best_r and h < best_h):
				best = lk
				best_h = h
				best_r = r
	return best


const LOOK_ORDER := ["head", "aura", "glow", "outfit"]


## "Ember Crown glow" for `look`, named for the hero `id`.
static func look_name(id: String, lk: Array) -> String:
	return HeroStyle.item_label(id, str(lk[0]), str(lk[1])) if lk.size() == 2 else ""


## The look the last opened chest held, for its reveal on the Daily screen ([] if none).
static func reveal_look(cfg: ConfigFile) -> Array:
	var v := str(cfg.get_value(SECTION, "reveal_look", ""))
	return Array(v.split("/")) if v.count("/") == 1 else []


## Opens `date`'s Week Chest into `cfg` once its week has NEED days played: the week's look
## (round-4 fix 2) and a Bone Drop go in the save; the caller adds the COINS. Returns whether
## it opened now.
static func claim(cfg: ConfigFile, date: String) -> bool:
	if opened(cfg, date) or count(cfg, date) < NEED:
		return false
	var lk := look(cfg, date)
	cfg.set_value(SECTION, monday(date), true)
	cfg.set_value(SECTION, REVEAL, monday(date))   # (round 2: opened for real on the Daily screen)
	cfg.set_value(SECTION, "reveal_look", "%s/%s" % lk if lk.size() == 2 else "")
	if lk.size() == 2:
		cfg.set_value(Drops.LOOK_SECTION, "%s/%s" % lk, true)
	Drops.add(cfg)
	var oldest := _unix(monday(date)) - KEEP_WEEKS * 7 * 86400
	for k: String in cfg.get_section_keys(SECTION):
		if k != REVEAL and k != "reveal_look" and k.length() == 10 and _unix(k) < oldest:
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


## "A new week starts in 3d 4h" (hard-pass fix 2: it said "on Monday", but the week turns with
## the Daily at 07:00 UTC, which is Sunday evening in the Americas).
static func new_week_text() -> String:
	var left := Curses.seconds_left() + (6 - today_index()) * 86400
	if left >= 86400:
		return "A new week starts in %dd %dh" % [left / 86400, (left % 86400) / 3600]
	return "A new week starts in %dh %02dm" % [left / 3600, (left % 3600) / 60]


## What the strip on the Daily screen says when tapped.
static func tip(cfg: ConfigFile, date := "") -> String:
	if opened(cfg, date):
		return "Week Chest opened! %s." % new_week_text()
	if not reachable(cfg, date):
		return "Week Chest: play the Daily on any %d days of a week. %s." % [NEED, new_week_text()]
	var lk := look(cfg, date)
	if lk.size() == 2:
		return "Week Chest: play the Daily on any %d days this week to win the %s, a Bone Drop and %d coins. Missed days are fine." % [NEED, look_name(Heroes.selected(cfg), lk), COINS]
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
	var _prize: Label   # (round-4 fix 2) "Wins the Viper glow + a Bone Drop"
	var _look_key := ""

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
		_chest = TextureRect.new()   # (round-4 fix 2: the week's look, or the Bone Drop: show_week)
		_chest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_chest.custom_minimum_size = Vector2(50, 50)
		_chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_chest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_chest.material = HeroStage._see_through()
		row.add_child(_chest)
		_count = Hud.label("", 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		_count.autowrap_mode = TextServer.AUTOWRAP_OFF
		_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_count)
		_prize = Hud.label("", 15, Color(1.0, 0.9, 0.62), HORIZONTAL_ALIGNMENT_LEFT)
		_prize.autowrap_mode = TextServer.AUTOWRAP_OFF
		_prize.visible = false
		col.add_child(_prize)
		col.resized.connect(func() -> void: custom_minimum_size = col.get_combined_minimum_size())

	## `date`: a day of the week to show ("" = this week). Hard-pass fix 2: the opening screen
	## shows the week that filled the chest, which may already be over (it showed the new
	## week's empty days above the old week's prize).
	func show_week(cfg: ConfigFile, date := "") -> void:
		var past := date != "" and WeekChest.monday(date) != WeekChest.monday()
		played = WeekChest.days(cfg, date)
		today = 7 if past else WeekChest.today_index()
		done = WeekChest.opened(cfg, date)
		reach = past or WeekChest.reachable(cfg, date)
		var n := played.count(true)
		_caption.text = "WEEK CHEST: OPENED!" if done else ("WEEK CHEST: ANY %d DAYS" % WeekChest.NEED)
		_count.text = "" if done else "%d/%d" % [mini(n, WeekChest.NEED), WeekChest.NEED]
		_chest.modulate = Color(1, 1, 1, 1.0 if reach or done else 0.45)
		# Round-4 review fix 2: the week's look stands where the chest was, named under the
		# days, from Monday ("five Dailies pay less than one Today chest": now they win a look).
		var lk: Array = [] if done else WeekChest.look(cfg, date)
		_prize.visible = lk.size() == 2
		if lk.size() == 2:
			var who := Heroes.selected(cfg)
			# (hard-pass fix 2: its coins too, which only the tap's tip named. Two lines since
			# Dec 25 2026: on a phone the one line ran off the screen, "+ 300 coi")
			_prize.text = "Wins the %s,\na Bone Drop + %d coins" % [WeekChest.look_name(who, lk), WeekChest.COINS]
			var k := "%s/%s/%s" % [who, lk[0], lk[1]]
			if k != _look_key:
				_look_key = k
				_chest.texture = null
				LookShots.want(who, str(lk[0]), str(lk[1]), func(t: Texture2D) -> void:
					if is_instance_valid(_chest) and _look_key == k:
						_chest.texture = t)
		elif _look_key != "drop":
			_look_key = "drop"
			_chest.texture = null
			LookShots.want_prize("drop", func(t: Texture2D) -> void:
				if is_instance_valid(_chest) and _look_key == "drop":
					_chest.texture = t)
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
