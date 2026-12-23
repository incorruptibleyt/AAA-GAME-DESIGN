class_name HudKit
extends RefCounted
## Version 614 (12-critic review of 609, fix 2, "the kit": "every piece is a stock grey box or a
## plain red strip"; "give bar, portrait, pause and buttons one bone-and-iron frame family"):
## one look for every piece of the fight's HUD. Dark iron plates with a bone rim, bone rivets
## at the corners, and bone knuckles at the ends of a bar, so the health bar, the boss bar, the
## room plate, the chain plate, the pause button, the portrait and the round buttons read as
## one set made from the game's own stuff.

const IRON := Color(0.085, 0.078, 0.095)
const IRON_LIP := Color(0.035, 0.03, 0.045)
const BONE := Color(0.93, 0.88, 0.76)
const BONE_SHADE := Color(0.5, 0.44, 0.36)


## The plate: dark iron with a bone rim, a heavier rim along the bottom (the lip), soft shadow.
static func plate_box(radius := 12, alpha := 0.9, rim := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(IRON.r, IRON.g, IRON.b, alpha)
	sb.border_color = Color(BONE.r, BONE.g, BONE.b, 0.88)
	sb.set_border_width_all(rim)
	sb.border_width_bottom = rim + 1
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 8
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 3)
	sb.anti_aliasing = true
	return sb


## One bone rivet: a dark socket, a bone dome and a highlight. (`c`: a CanvasItem or a
## ShapeBatch.)
static func rivet(c: Variant, p: Vector2, r: float) -> void:
	c.draw_circle(p + Vector2(0, 1.0), r + 1.0, Color(0, 0, 0, 0.6))
	c.draw_circle(p, r, BONE_SHADE)
	c.draw_circle(p + Vector2(-r * 0.22, -r * 0.22), r * 0.66, BONE)
	c.draw_circle(p + Vector2(-r * 0.32, -r * 0.36), r * 0.24, Color(1, 1, 1, 0.8))


## One bone knuckle: the double knob at a bone's end, standing on a plate's end.
static func knuckle(c: Variant, at: Vector2, h: float, facing := 1.0) -> void:
	var r := h * 0.27
	for k: float in [-1.0, 1.0]:
		var p := at + Vector2(facing * r * 0.25, k * r * 0.82)
		c.draw_circle(p + Vector2(0, 1.5), r + 1.6, Color(0, 0, 0, 0.55))
		c.draw_circle(p, r + 1.4, IRON_LIP)
		c.draw_circle(p, r, BONE_SHADE)
		c.draw_circle(p + Vector2(-r * 0.15, -r * 0.2), r * 0.72, BONE)


## Dress a panel (or any Control): rivets at its corners, a faint top bevel, and optionally a
## bone knuckle at each end. Anchored over the whole of its parent, it follows its size.
static func trim(parent: Control, inset := 7.0, rivet_r := 2.6, knuckles := false) -> Control:
	var t := Trim.new()
	t.inset = inset
	t.rivet_r = rivet_r
	t.knuckles = knuckles
	parent.add_child(t)
	return t


class Trim extends Control:
	var inset := 7.0
	var rivet_r := 2.6
	var knuckles := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 8.0 or h < 8.0:
			return
		var ink := ShapeBatch.new(self)   # (round-6 fix 5: one draw, not 17-25)
		ink.draw_line(Vector2(minf(14.0, w * 0.3), 3.5), Vector2(w - minf(14.0, w * 0.3), 3.5), Color(1, 1, 1, 0.1), 2.0)
		if rivet_r > 0.0:
			for p: Vector2 in [Vector2(inset, inset), Vector2(w - inset, inset), Vector2(inset, h - inset), Vector2(w - inset, h - inset)]:
				HudKit.rivet(ink, p, rivet_r)
		if knuckles:
			HudKit.knuckle(ink, Vector2(w + 1.0, h * 0.5), h, 1.0)
		ink.flush()


## Version 614 (fix 2): the boss bar's phase mark is a chain link across the bar at the half,
## bone white; when Phase 2 begins it snaps, its two halves knocked apart.
class PhaseLink extends Control:
	var broken := 0.0   # 0 whole, 1 snapped wide open

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var rx := size.x * 0.32
		var ry := size.y * 0.44
		var gap := broken * size.x * 0.26
		var tilt := broken * 0.5
		var ink := ShapeBatch.new(self)
		for half: float in [-1.0, 1.0]:
			var pts := PackedVector2Array()
			# each half is one side of the oval ring: the left half bends left, the right right
			var start := -PI * 0.5 if half > 0.0 else PI * 0.5
			for i in 13:
				var a: float = start + PI * i / 12.0
				var p := Vector2(cos(a) * rx, sin(a) * ry)
				p = p.rotated(half * tilt)
				pts.append(c + p + Vector2(half * gap, gap * 0.25))
			ink.draw_polyline(pts, IRON_LIP, 7.0, true)
			ink.draw_polyline(pts, BONE, 3.6, true)
		ink.flush()


## The armor a boss pulls on at half health (Dec 23 2026, BossArmor), laid over its health bar:
## six riveted steel plates, eaten away from the right like the bar under them.
class ArmorStrip extends Control:
	const PLATES := 6
	const STEEL := Color(0.45, 0.52, 0.63)
	const LIGHT := Color(0.74, 0.82, 0.93)
	const DARK := Color(0.10, 0.12, 0.17)
	var _left := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func set_left(k: float) -> void:
		visible = k > 0.0
		if absf(k - _left) > 0.002 or (k <= 0.0) != (_left <= 0.0):
			_left = k
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var end := r.position.x + r.size.x * _left
		if end < r.position.x + 1.0:
			return
		var ink := ShapeBatch.new(self)
		ink.draw_rect(Rect2(r.position, Vector2(end - r.position.x, r.size.y)), DARK)
		var w := r.size.x / PLATES
		for i in PLATES:
			var x := r.position.x + w * i
			var to := minf(x + w - 1.5, end - 1.5)
			if to - x < 2.0:
				break
			var one := Rect2(x + 1.0, r.position.y + 1.0, to - x - 1.0, r.size.y - 2.0)
			ink.draw_rect(one, STEEL)
			ink.draw_rect(Rect2(one.position, Vector2(one.size.x, 4.0)), LIGHT)
			ink.draw_rect(Rect2(one.position + Vector2(0, one.size.y - 4.0), Vector2(one.size.x, 4.0)), STEEL.darkened(0.4))
			for c: Vector2 in [Vector2(7, 9), Vector2(7, one.size.y - 9)]:
				if c.x + 3.0 < one.size.x:
					ink.draw_circle(one.position + c, 2.6, DARK)
					ink.draw_circle(one.position + c + Vector2(-0.4, -0.6), 1.8, LIGHT)
		ink.draw_line(Vector2(end, r.position.y), Vector2(end, r.end.y), Color(1, 1, 1, 0.9), 2.0)
		ink.flush()


## Version 695 (12-critic review of 686, fix 2; critic E: "forge the health bar and the chain
## meter into one frame"): an iron strap riveted across the seam where two plates meet, so the
## chain plate hangs from the health bar's frame instead of floating under it.
class Strap extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 4.0 or h < 4.0:
			return
		var ink := ShapeBatch.new(self)
		ink.draw_rect(Rect2(Vector2(1.0, 2.0), size), Color(0, 0, 0, 0.45))
		ink.draw_rect(Rect2(Vector2.ZERO, size), IRON_LIP)
		ink.draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3.0, 3.0)), Color(0.16, 0.15, 0.18))
		ink.draw_line(Vector2(2.5, 2.0), Vector2(2.5, h - 2.0), Color(1, 1, 1, 0.16), 1.2)
		ink.draw_line(Vector2(0.75, 0.0), Vector2(0.75, h), BONE_SHADE, 1.5)
		ink.draw_line(Vector2(w - 0.75, 0.0), Vector2(w - 0.75, h), BONE_SHADE, 1.5)
		HudKit.rivet(ink, Vector2(w * 0.5, 4.5), 2.3)
		HudKit.rivet(ink, Vector2(w * 0.5, h - 4.5), 2.3)
		ink.flush()
