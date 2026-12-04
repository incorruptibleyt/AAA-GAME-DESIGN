class_name StartLine
extends Control
## Version 627 (12-critic review of 609, fix 4: "the Crypt Race lobby is two small cards and a
## VS; stage it like the Blood Moon page: a start line with the rival"): the race as a place.
## A crypt track runs away up the screen between torch-lit walls to the boss's gate, where the
## race is won; across the near end, a chequered start line; on it, your hero in the left lane
## and the rival in the right, a dark shape until the race finds who it is.
## `me` and `them` are the two heroes' pictures (RaceScreen.open_lobby fills them).

var me: TextureRect
var them: TextureRect
var _q: Label
var _vs: Label
var _gate: Label
var _you: Label
var _rival: Label
var _t := 0.0

const STONE_A := Color(0.15, 0.14, 0.19)
const STONE_B := Color(0.12, 0.11, 0.155)
const WALL := Color(0.07, 0.06, 0.09)
const INK := Color(0.03, 0.02, 0.04)


func _init(you_col: Color, rival_col: Color) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (it takes the room the lobby leaves: a short track on a 3:4 phone, a long one on a tall one)
	custom_minimum_size = Vector2(0, 176)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_gate = Hud.label("FIRST BOSS KILL WINS", 15, Color(1.0, 0.72, 0.6))
	_gate.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_gate)
	me = _pic()
	them = _pic()
	_q = Hud.label("?", 60, Color(1.0, 0.45, 0.4))
	Hud.chunky(_q.label_settings)
	_q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_q)
	_vs = Hud.label("VS", 40, Color(1.0, 0.86, 0.5))
	Hud.chunky(_vs.label_settings)
	add_child(_vs)
	_you = RaceScreen._pill("YOU", you_col, 18)
	add_child(_you)
	_rival = RaceScreen._pill("RIVAL", rival_col, 18)
	add_child(_rival)
	resized.connect(_place)


func _pic() -> TextureRect:
	var p := TextureRect.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(p)
	return p


func _ready() -> void:
	set_process(true)
	_place()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## The track's half-width at height y (0 at the far end, 1 at the near edge) and its centre.
func _lane(y: float) -> Vector2:
	var w := size.x
	var top := size.y * 0.13
	var k := clampf((y - top) / maxf(1.0, size.y - top), 0.0, 1.0)
	return Vector2(w * 0.5, lerpf(w * 0.1, w * 0.5, k))


func _line_y() -> float:
	return size.y * 0.8


func _place() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0:
		return
	var pic := minf(w * 0.4, h * 0.62)
	var ly := _line_y()
	var pad := pic * 0.13   # (the picture's own pad stands on the line)
	me.size = Vector2(pic, pic)
	me.position = Vector2(w * 0.27 - pic * 0.5, ly + pad - pic)
	them.size = Vector2(pic, pic)
	them.position = Vector2(w * 0.73 - pic * 0.5, ly + pad - pic)
	_q.position = them.position + Vector2(0, pic * 0.12)
	_q.size = Vector2(pic, pic * 0.6)
	_vs.position = Vector2(w * 0.5 - 40, ly - pic * 0.62)
	_vs.size = Vector2(80, 44)
	_gate.position = Vector2(0, h * 0.005)
	_gate.size = Vector2(w, 20)
	_you.position = Vector2(me.position.x + pic * 0.5 - 28, me.position.y - 4)
	_rival.position = Vector2(them.position.x + pic * 0.5 - 38, them.position.y - 4)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0:
		return
	var top := h * 0.13
	# the walls either side, dark, with torches running away
	draw_rect(Rect2(Vector2.ZERO, size), WALL)
	# the far gate: an arch with the boss's eyes burning in it
	var gc := Vector2(w * 0.5, top)
	var gw := w * 0.11
	draw_rect(Rect2(gc.x - gw * 1.3, gc.y - h * 0.09, gw * 2.6, h * 0.1), Color(0.11, 0.09, 0.13))
	draw_circle(gc + Vector2(0, -h * 0.02), gw, INK)
	draw_rect(Rect2(gc.x - gw, gc.y - h * 0.02, gw * 2.0, h * 0.03), INK)
	var beat := 0.6 + 0.4 * sin(_t * 2.6)
	for side in [-1.0, 1.0]:
		var e: Vector2 = gc + Vector2(side * gw * 0.38, -h * 0.03)
		draw_circle(e, gw * 0.4, Color(1.0, 0.2, 0.1, 0.18 * beat))
		draw_circle(e, gw * 0.14, Color(1.0, 0.4, 0.2))
	# the floor: bands of stone, closer together as they go away
	var n := 12
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var ya := top + (h - top) * a * a
		var yb := top + (h - top) * b * b
		var la := _lane(ya)
		var lb := _lane(yb)
		var poly := PackedVector2Array([Vector2(la.x - la.y, ya), Vector2(la.x + la.y, ya), Vector2(lb.x + lb.y, yb), Vector2(lb.x - lb.y, yb)])
		draw_colored_polygon(poly, STONE_A if i % 2 == 0 else STONE_B)
	# the track's edges and the dashed line between the two lanes
	var near := _lane(h)
	var far := _lane(top)
	draw_line(Vector2(far.x - far.y, top), Vector2(near.x - near.y, h), Color(0.5, 0.42, 0.3), 3.0, true)
	draw_line(Vector2(far.x + far.y, top), Vector2(near.x + near.y, h), Color(0.5, 0.42, 0.3), 3.0, true)
	var dash := 10
	for i in dash:
		var a := (float(i) + fposmod(_t * 0.6, 1.0)) / dash
		var b := a + 0.45 / dash
		var ya := top + (h - top) * a * a
		var yb := top + (h - top) * minf(1.0, b) * minf(1.0, b)
		draw_line(Vector2(w * 0.5, ya), Vector2(w * 0.5, yb), Color(1.0, 0.86, 0.5, 0.55), lerpf(1.0, 4.0, a), true)
	# torches on the walls, nearer ones bigger
	for i in 4:
		var a := 0.15 + 0.22 * i
		var y := top + (h - top) * a * a
		var l := _lane(y)
		var s := lerpf(3.0, 9.0, a)
		for side in [-1.0, 1.0]:
			var x: float = l.x + side * (l.y + s * 2.2)
			var fl := 0.85 + 0.15 * sin(_t * 9.0 + i * 1.7 + side)
			for g in 3:   # (a soft glow: three rings fading out, not one flat disc)
				draw_circle(Vector2(x, y - s * 1.6), s * (3.4 - g * 0.9), Color(1.0, 0.5, 0.15, 0.04 + 0.03 * g))
			draw_rect(Rect2(x - s * 0.25, y - s * 1.2, s * 0.5, s * 1.6), Color(0.3, 0.2, 0.12))
			draw_colored_polygon(PackedVector2Array([Vector2(x - s * 0.5, y - s * 1.2), Vector2(x, y - s * (2.6 * fl)), Vector2(x + s * 0.5, y - s * 1.2)]), Color(1.0, 0.6, 0.2))
	# the chequered start line across the track
	var ly := _line_y()
	var rows := 2
	var cols := 14
	var depth := h * 0.035
	for r in rows:
		var ya := ly - depth * (rows - r)
		var yb := ly - depth * (rows - r - 1)
		var la := _lane(ya)
		var lb := _lane(yb)
		for c in cols:
			var u0 := float(c) / cols * 2.0 - 1.0
			var u1 := float(c + 1) / cols * 2.0 - 1.0
			var poly := PackedVector2Array([Vector2(la.x + la.y * u0, ya), Vector2(la.x + la.y * u1, ya), Vector2(lb.x + lb.y * u1, yb), Vector2(lb.x + lb.y * u0, yb)])
			draw_colored_polygon(poly, Color(0.92, 0.9, 0.86) if (r + c) % 2 == 0 else Color(0.06, 0.05, 0.07))
	# each hero's shadow on the line
	for x in [w * 0.27, w * 0.73]:
		draw_set_transform(Vector2(x, ly + 2.0), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, w * 0.12, Color(0, 0, 0, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
