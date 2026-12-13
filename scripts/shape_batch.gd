class_name ShapeBatch
extends RefCounted
## Round-6 fix 5 ("smooth on cheap phones"): many small shapes of a drawing in one draw.
## Each draw_circle, draw_arc or draw_polyline of a CanvasItem costs the phone a draw of its
## own, and the fight's DASH and special buttons, rivets and plates made about 200 of them a
## frame. A ShapeBatch takes the same calls (same names and arguments as CanvasItem's), keeps
## every shape as coloured triangles in the order drawn, and hands them over as one triangle
## list in flush(). Text and pictures can't join: flush() first, then draw them, as before.

## Corners of a full circle (as the engine draws draw_circle).
const CIRCLE_SEGS := 64
## How wide the soft edge of an antialiased line is (in the drawing's own units), and how
## much of it lies inside the line's edge (as the engine draws it: matched by eye and pixel).
static var feather := 1.25
static var inset := 0.5

var _item: CanvasItem
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()


func _init(item: CanvasItem) -> void:
	_item = item


## Hands the shapes over to the item (one draw) and starts again.
func flush() -> void:
	if _idx.size() >= 3 and is_instance_valid(_item):
		RenderingServer.canvas_item_add_triangle_array(_item.get_canvas_item(), _idx, _pts, _cols)
	_pts = PackedVector2Array()
	_cols = PackedColorArray()
	_idx = PackedInt32Array()


func _v(p: Vector2, c: Color) -> int:
	_pts.append(p)
	_cols.append(c)
	return _pts.size() - 1


func _tri(a: int, b: int, c: int) -> void:
	_idx.append(a)
	_idx.append(b)
	_idx.append(c)


# ---------------------------------------------------------------- CanvasItem's calls

func draw_circle(pos: Vector2, radius: float, color: Color, filled := true, width := -1.0, antialiased := false) -> void:
	if not filled:
		draw_arc(pos, radius, 0.0, TAU, CIRCLE_SEGS + 1, color, width, antialiased)
		return
	if radius <= 0.0:
		return
	var centre := _v(pos, color)
	var first := _pts.size()
	for i in CIRCLE_SEGS:
		var a := TAU * i / CIRCLE_SEGS
		_v(pos + Vector2(cos(a), sin(a)) * radius, color)
	for i in CIRCLE_SEGS:
		_tri(centre, first + i, first + (i + 1) % CIRCLE_SEGS)
	if antialiased:
		_soft_rim(pos, radius, color)


## The soft outside edge of an antialiased filled circle.
func _soft_rim(pos: Vector2, radius: float, color: Color) -> void:
	var clear := Color(color, 0.0)
	var first := _pts.size()
	for i in CIRCLE_SEGS:
		var d := Vector2(cos(TAU * i / CIRCLE_SEGS), sin(TAU * i / CIRCLE_SEGS))
		_v(pos + d * (radius - feather * inset), color)
		_v(pos + d * (radius - feather * inset + feather), clear)
	for i in CIRCLE_SEGS:
		var a := first + i * 2
		var b := first + ((i + 1) % CIRCLE_SEGS) * 2
		_tri(a, a + 1, b)
		_tri(b, a + 1, b + 1)


func draw_colored_polygon(points: PackedVector2Array, color: Color, _uvs := PackedVector2Array(), _texture: Texture2D = null) -> void:
	if points.size() < 3:
		return
	var tris := Geometry2D.triangulate_polygon(points)
	if tris.is_empty():
		return
	var first := _pts.size()
	for p in points:
		_v(p, color)
	for i in range(0, tris.size(), 3):
		_tri(first + tris[i], first + tris[i + 1], first + tris[i + 2])


func draw_rect(rect: Rect2, color: Color, filled := true, width := -1.0, antialiased := false) -> void:
	if not filled:
		var p := rect.position
		var e := rect.end
		draw_polyline(PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y), p]), color, width, antialiased)
		return
	var a := _v(rect.position, color)
	_v(Vector2(rect.end.x, rect.position.y), color)
	_v(rect.end, color)
	_v(Vector2(rect.position.x, rect.end.y), color)
	_tri(a, a + 1, a + 2)
	_tri(a, a + 2, a + 3)


func draw_line(from: Vector2, to: Vector2, color: Color, width := -1.0, antialiased := false) -> void:
	draw_polyline(PackedVector2Array([from, to]), color, width, antialiased)


func draw_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, color: Color,
		width := -1.0, antialiased := false) -> void:
	if point_count < 2:
		return
	var delta := clampf(end_angle - start_angle, -TAU, TAU)
	var pts := PackedVector2Array()
	pts.resize(point_count)
	for i in point_count:
		var t := start_angle + delta * float(i) / (point_count - 1.0)
		pts[i] = center + Vector2(cos(t), sin(t)) * radius
	draw_polyline(pts, color, width, antialiased)


## A line through the points, `width` wide (a thin one when width <= 0), joints mitred,
## with a soft edge of `feather` each side when antialiased.
func draw_polyline(points: PackedVector2Array, color: Color, width := -1.0, antialiased := false) -> void:
	var n := points.size()
	if n < 2:
		return
	var hw := maxf(width, 1.0) * 0.5
	var loop := n > 2 and points[0].is_equal_approx(points[n - 1])
	var clear := Color(color, 0.0)
	var first := _pts.size()
	for i in n:
		var p := points[i]
		var d_in := Vector2.ZERO
		var d_out := Vector2.ZERO
		if i > 0:
			d_in = (p - points[i - 1]).normalized()
		elif loop:
			d_in = (p - points[n - 2]).normalized()
		if i < n - 1:
			d_out = (points[i + 1] - p).normalized()
		elif loop:
			d_out = (points[1] - p).normalized()
		var dir := (d_in + d_out)
		if dir.length_squared() < 1e-8:
			dir = d_out if d_out != Vector2.ZERO else d_in
		dir = dir.normalized()
		var nrm := Vector2(-dir.y, dir.x)
		# the mitre: as far out as keeps the line `width` wide along both its sides
		var k := 1.0
		if d_in != Vector2.ZERO and d_out != Vector2.ZERO:
			var c := nrm.dot(Vector2(-d_out.y, d_out.x))
			k = 1.0 / maxf(c, 0.35)
		var core := hw - (feather * inset if antialiased else 0.0)
		var o := nrm * maxf(core, 0.0) * k
		_v(p + o, color)
		_v(p - o, color)
		if antialiased:
			var of := nrm * (core + feather) * k
			_v(p + of, clear)
			_v(p - of, clear)
	var stride := 4 if antialiased else 2
	if antialiased and not loop:
		# soft ends: the line fades out over `feather` past each end
		for end in [0, n - 1]:
			var a: int = first + end * stride
			var d: Vector2 = (points[1] - points[0]).normalized() if end == 0 else (points[n - 1] - points[n - 2]).normalized()
			var back: Vector2 = -d * feather if end == 0 else d * feather
			var e := _v(_pts[a] + back, clear)
			var f := _v(_pts[a + 1] + back, clear)
			var g := _v(_pts[a + 2] + back, clear)
			var h := _v(_pts[a + 3] + back, clear)
			_tri(a, a + 1, e)
			_tri(e, a + 1, f)
			_tri(a + 2, a, g)
			_tri(g, a, e)
			_tri(a + 1, a + 3, f)
			_tri(f, a + 3, h)
	for i in n - 1:
		var a := first + i * stride
		var b := a + stride
		_tri(a, a + 1, b)
		_tri(b, a + 1, b + 1)
		if antialiased:
			_tri(a + 2, a, b + 2)
			_tri(b + 2, a, b)
			_tri(a + 1, a + 3, b + 1)
			_tri(b + 1, a + 3, b + 3)
