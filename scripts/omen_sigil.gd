class_name OmenSigil
extends Control
## A drawn sigil for an endless-loop Omen (Version 730, production lookover polish: the
## CHOOSE AN OMEN cards were bare words). A dark blood-red seal with a bone-white picture:
## a gravestone for Graves, an eye for the Stalker, a moon for Night, a bone for Bones, a
## blade for Blades, three skulls for the Horde, a coin for Gold.

const RING := Color(0.95, 0.4, 0.42)
const SEAL := Color(0.22, 0.05, 0.08)
const BONE := Color(0.96, 0.9, 0.8)
const INK := Color(0.12, 0.03, 0.05)
const GOLD := Color(1.0, 0.8, 0.3)

var id := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(84, 84)


func show_for(omen_id: String) -> void:
	id = omen_id
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(c, r, RING)
	draw_circle(c, r - 4.0, SEAL)
	draw_arc(c, r - 9.0, 0.0, TAU, 40, Color(RING, 0.35), 2.0, true)
	var k := r / 40.0
	match id:
		"graves":
			var w := 26.0 * k
			var top := c.y - 22.0 * k
			draw_rect(Rect2(c.x - w * 0.5, top + w * 0.5, w, 30.0 * k), BONE)
			draw_circle(Vector2(c.x, top + w * 0.5), w * 0.5, BONE)
			draw_rect(Rect2(c.x - 2.5 * k, top + 6.0 * k, 5.0 * k, 18.0 * k), INK)
			draw_rect(Rect2(c.x - 8.0 * k, top + 11.0 * k, 16.0 * k, 5.0 * k), INK)
			for sx: float in [-1.0, 1.0]:   # bone spikes bursting out at its foot
				var f := Vector2(c.x + sx * 17.0 * k, c.y + 22.0 * k)
				draw_colored_polygon(PackedVector2Array([f + Vector2(-4, 0) * k, f + Vector2(4, 0) * k, f + Vector2(sx * 6.0, -16.0) * k]), BONE)
		"stalker":
			var pts := PackedVector2Array()
			for i in 24:
				var t := TAU * i / 24.0
				pts.append(c + Vector2(cos(t) * 26.0, sin(t) * 13.0 * (1.0 - 0.25 * absf(cos(t)))) * k)
			draw_colored_polygon(pts, BONE)
			draw_circle(c, 10.0 * k, RING)
			draw_circle(c, 5.0 * k, INK)
			draw_circle(c + Vector2(-3, -3) * k, 2.0 * k, Color.WHITE)
		"night":
			draw_circle(c + Vector2(-4, 0) * k, 22.0 * k, BONE)
			draw_circle(c + Vector2(6, -6) * k, 19.0 * k, SEAL)
			for s: Vector2 in [Vector2(14, 12), Vector2(20, -2), Vector2(4, 20)]:
				draw_circle(c + s * k, 1.8 * k, BONE)
		"bones":
			var xf := Transform2D(-0.7, c)
			draw_set_transform_matrix(xf)
			draw_rect(Rect2(-20.0 * k, -5.0 * k, 40.0 * k, 10.0 * k), BONE)
			for p: Vector2 in [Vector2(-20, -6), Vector2(-20, 6), Vector2(20, -6), Vector2(20, 6)]:
				draw_circle(p * k, 7.0 * k, BONE)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		"blades":
			var xf := Transform2D(0.6, c)
			draw_set_transform_matrix(xf)
			draw_colored_polygon(PackedVector2Array([Vector2(-5, 10) * k, Vector2(5, 10) * k, Vector2(5, -20) * k, Vector2(0, -30) * k, Vector2(-5, -20) * k]), BONE)
			draw_rect(Rect2(-14.0 * k, 9.0 * k, 28.0 * k, 5.0 * k), RING.lightened(0.2))
			draw_rect(Rect2(-3.0 * k, 14.0 * k, 6.0 * k, 12.0 * k), Color(0.55, 0.35, 0.25))
			draw_set_transform_matrix(Transform2D.IDENTITY)
		"horde":
			for p: Vector2 in [Vector2(-15, 6), Vector2(15, 6), Vector2(0, -8)]:
				var s := c + p * k
				var sz := 11.0 if p.y < 0.0 else 9.5
				draw_circle(s, sz * k, BONE)
				draw_rect(Rect2(s.x - sz * 0.55 * k, s.y + sz * 0.5 * k, sz * 1.1 * k, sz * 0.6 * k), BONE)
				draw_circle(s + Vector2(-sz * 0.38, sz * 0.05) * k, sz * 0.26 * k, INK)
				draw_circle(s + Vector2(sz * 0.38, sz * 0.05) * k, sz * 0.26 * k, INK)
		"gold":
			draw_circle(c, 22.0 * k, GOLD)
			draw_arc(c, 16.0 * k, 0.0, TAU, 32, GOLD.darkened(0.35), 3.0 * k, true)
			draw_circle(c + Vector2(-7, -8) * k, 4.0 * k, GOLD.lightened(0.5))
		_:
			draw_circle(c, 14.0 * k, BONE)
