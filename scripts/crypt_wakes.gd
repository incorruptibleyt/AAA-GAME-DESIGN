extends RefCounted
## Dec 29 2026 (thirty new players on build 978, fix 1: "too easy", 29 of 30; nobody died on
## floors 1 and 2, and a robot with slow, clumsy thumbs lost no health at all on floor 2).
## The crypt answers how the player is doing. A room won almost unhurt wakes it a step: its
## skeletons are tougher, quicker and hit harder, more of them spring at once, and they drop
## more coins. A room that hurt badly lets it settle a step. So a strong player gets a fight,
## and someone who is struggling gets the crypt they always had.
## The player is told each time it wakes (a banner and the skull by the coins), never tricked.
## Not in the tutorial, nor where everyone must meet the same skeletons (the Daily and Weekly
## Crypt, races, events, side modes).

const WORDS := ["", "The crypt stirs!", "The crypt wakes!", "The crypt rages!"]
const NOTES := ["", "Tougher skeletons, +%d%% coins", "Tougher again, +%d%% coins", "As angry as it gets, +%d%% coins"]
const COLS := [Color.WHITE, Color(1.0, 0.84, 0.45), Color(1.0, 0.62, 0.3), Color(1.0, 0.38, 0.28)]
const MOST := 3
const TOUGH := [0.0, 0.5, 1.1, 1.8]      # more health
const HARD := [0.0, 0.15, 0.3, 0.5]      # harder blows
const QUICK := [0.0, 0.04, 0.08, 0.12]   # quicker feet
const STEADY := [0.0, 0.2, 0.4, 0.6]     # how much bigger (a share of its health) a blow must be to stop its own
const HEAVY := [0.0, 0.2, 0.4, 0.55]     # less thrown back by a blow (a special throws as ever)
const COINS := [0.0, 0.15, 0.3, 0.5]
const NEAR := [0.0, 0.3, 0.6, 0.9]       # metres nearer a wave may climb out (from 4.5 m)
const REACH := [99.0, 9.0, 7.5, 6.5]     # and the furthest off, where there is room
const SPRINGS := [1, 2, 2, 3]            # how many may spring at the hero at the same time
## How much of that a floor adds: the deep floors have grown strong enough on their own.
const BY_FLOOR := [1.0, 1.0, 1.0, 0.6, 0.3]

const CLEAN := 0.15   # a room that cost less than this share of the hero's health wakes it
const HURT := 0.35    # one that cost more than this lets it settle
const LOW := 0.4      # so does one that ends with less health than this


static func share(floor_num: int) -> float:
	return float(BY_FLOOR[floor_num - 1]) if floor_num >= 1 and floor_num <= BY_FLOOR.size() else 0.0


## The step after a room: `lost` is the health it took and `left` what is left, both as shares
## of the hero's full health.
static func after(level: int, lost: float, left: float, most: int) -> int:
	if lost >= HURT or left < LOW:
		return maxi(0, mini(level, most) - 1)
	return mini(level + 1, most) if lost < CLEAN else mini(level, most)


## Three small flames under the pause button: one lit for each step the crypt is awake.
class Flames extends Control:
	const W := 19.0
	const HOT := Color(1.0, 0.93, 0.6)
	var level := 0
	var _pop := 0.0
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(W * MOST, 22)
		size = custom_minimum_size
		visible = false
		set_process(false)

	func set_level(n: int) -> void:
		if n > level and visible:
			_pop = 1.0
		level = n
		visible = n > 0
		_t = 0.0
		set_process(_pop > 0.0)
		queue_redraw()

	func pop() -> void:
		_pop = 1.0
		set_process(true)

	func _process(delta: float) -> void:
		_pop = move_toward(_pop, 0.0, delta * 1.6)
		if _pop <= 0.0:
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		for i in MOST:
			var k := 1.0 + (0.7 * _pop * absf(sin(_pop * 9.0)) if i == level - 1 else 0.0)
			flame(self, Vector2(W * (i + 0.5), 11.0), 0.62 * k, i < level, COLS[level])


	static func flame(on: CanvasItem, at: Vector2, s: float, lit: bool, col: Color) -> void:
		var rim := PackedVector2Array()
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			var p := Vector2(sin(a) * (1.0 - 0.55 * maxf(0.0, -cos(a))), cos(a))
			var up := maxf(0.0, -p.y)
			rim.append(at + Vector2(p.x * 16.5, p.y * 14.0 + 3.0 - up * 10.0) * s)
			outer.append(at + Vector2(p.x * 13.0, p.y * 11.0 + 3.0 - up * 9.0) * s)
			inner.append(at + Vector2(p.x * 6.5, p.y * 6.0 + 7.0 - up * 4.0) * s)
		on.draw_colored_polygon(rim, Color(0.12, 0.05, 0.05, 0.85 if lit else 0.5))
		on.draw_colored_polygon(outer, col if lit else Color(0.36, 0.33, 0.36, 0.6))
		if lit:
			on.draw_colored_polygon(inner, HOT if col.r > 0.9 else col.lightened(0.35))


## The switch on the title's PLAY button: Heroic (the hard mode) on or off. It opens with the
## floor 2 boss, the first win after the tutorial, and is free.
class Switch extends Button:
	const SIZE := 58.0
	var lit := false:
		set(v):
			lit = v
			queue_redraw()

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(SIZE, SIZE)
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _draw() -> void:
		var c := size * 0.5
		var r := SIZE * 0.5 - 2.0
		draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.35))
		draw_circle(c, r, Color(0.98, 0.78, 0.35) if lit else Color(0.42, 0.4, 0.44))
		draw_circle(c, r - 3.0, Color(0.36, 0.07, 0.06) if lit else Color(0.15, 0.14, 0.18))
		if lit:
			draw_circle(c + Vector2(0, 4), r - 9.0, Color(0.75, 0.2, 0.1, 0.55))
		Flames.flame(self, c + Vector2(0, 1), 1.35, true, COLS[3] if lit else Color(0.62, 0.6, 0.66))
