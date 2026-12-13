class_name SpecialButton
extends Control
## The round special-move button. A ring fills as you kill; when it's full the button
## glows and pulses, and a tap fires the hero's special move.

var _label: Label
var _hero_id := ""
## What the last drawing showed; the button redraws only when this changes (or while it pulses).
var _drawn := []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Version 388 (v383 review fix 10): bigger and whiter (16 read as small grey text in a fight).
	_label = Hud.label("", 19, Color(1, 0.98, 0.94))
	Hud.chunky(_label.label_settings)
	_label.label_settings.outline_size = 6
	_label.position = Vector2(-35, 104)
	_label.size = Vector2(170, 26)
	_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_label)


func _process(_delta: float) -> void:
	var h := Game.hero
	visible = h != null and Game.state in [Game.State.PLAYING, Game.State.PAUSED, Game.State.UPGRADE] and Game.special_unlocked()
	if visible:
		if _hero_id != h.hero_id:   # look the name up only when the hero changes
			_hero_id = h.hero_id
			_label.text = str(Heroes.get_hero(h.hero_id).special).to_upper()   # v392: capitals, like DASH
			_label.label_settings.font_size = 19 if _label.text.length() <= 10 else 16   # SHADOW VOLLEY fits
		var charged := h.special_ready()
		_label.modulate.a = 1.0 if charged else 0.75
		_label.visible = Game.button_names() or Game.special_nudge_active()   # (v598, review of 582 fix 10: the name in the first runs only)
		var now := [h.get_instance_id(), charged, snappedf(h.special_charge, 0.005), h.bolt_color, size]
		if charged or now != _drawn:   # a full button pulses, so it draws every frame
			_drawn = now
			queue_redraw()


func _draw() -> void:
	var h := Game.hero
	if h == null:
		return
	var c := size / 2.0
	var r := size.x / 2.0 - 4.0
	var charged := h.special_ready()
	# (Dec 9, 40-critic review of build 759, fix 2: "the charged special is a pale liquid in a
	# pale disc, next to the saturated blue DASH it always looks greyed out"): the hero's own
	# colour at full strength (their ring's), not their pale shot colour taken toward white.
	var col := ShotLook.hero_sat(h.shot_tint)
	var pulse := 1.0 + (0.06 * sin(Time.get_ticks_msec() * 0.01) if charged else 0.0)
	# (Round-6 next fix 2a: a full special left unused in the first runs pulses as hard as the
	# DASH lesson does, with a wider glow, until it is used.)
	var nudge := charged and Game.special_nudge_active()
	var sb := ShapeBatch.new(self)   # (round-6 fix 5: one draw, not about 35)
	if nudge:
		pulse = 1.0 + 0.13 * sin(Time.get_ticks_msec() * 0.02)
		sb.draw_circle(c, r * pulse + 30.0, Color(col, 0.22 + 0.12 * sin(Time.get_ticks_msec() * 0.02)))
	# Version 338 (visual review fix 3): the button is the hero's own colour all the time
	# (it was a dark grey disc with a dim star until full), dark while it charges, with the
	# colour filling up from the bottom as you kill, and the hero's own move drawn on it.
	# Version 360 (review of 357, fix 3): it still read as a dark grey disc while charging
	# (the colour taken 70% to black). Now a deep tone of the hero's colour with the hero's
	# colour round it as a track the charge runs along, and a glow behind it once full.
	var dark := col.darkened(0.55)   # (Dec 9: deeper while it charges, so full reads as full)
	if charged:
		sb.draw_circle(c, r * pulse + 16.0, Color(col, 0.16 + 0.08 * sin(Time.get_ticks_msec() * 0.01)))
	Hud.draw_round_button(sb, c, r * pulse, col.darkened(0.05) if charged else Color(dark, 0.96), true)
	if not charged:
		sb.draw_arc(c, r + 5.0, 0.0, TAU, 48, Color(col, 0.45), 6.0, true)
	if not charged and h.special_charge > 0.0:
		_draw_fill(sb, c, r - 3.0, clampf(h.special_charge, 0.0, 1.0), Color(col.darkened(0.12), 0.9))
		sb.draw_arc(c, r * pulse + 5.0, -PI / 2.0, -PI / 2.0 + TAU * h.special_charge, 48, col, 6.0, true)
	elif charged:
		sb.draw_arc(c, r * pulse + 6.0, 0.0, TAU, 48, Color(1, 1, 1, 0.5 + 0.4 * sin(Time.get_ticks_msec() * 0.01)), 4.0, true)
	var ink := Color.WHITE if charged else Color(0.94, 0.94, 1.0, 0.88)
	_draw_move(sb, _hero_id, c, r * pulse, ink)
	sb.flush()


## The charge, as colour filling the button from the bottom up to `k` (0..1).
func _draw_fill(sb: ShapeBatch, c: Vector2, r: float, k: float, fill: Color) -> void:
	var level := c.y + r - 2.0 * r * k
	var dy := clampf((level - c.y) / r, -1.0, 1.0)
	var a0 := asin(dy)   # where the level meets the right side
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var a := lerpf(a0, PI - a0, float(i) / n)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	if pts.size() >= 3:
		sb.draw_colored_polygon(pts, fill)


## Each hero's special as a picture: the Knight's shield, the Barbarian's whirl, the
## Rogue's fan of bolts, the Mage's meteor (a star for anyone else).
func _draw_move(sb: ShapeBatch, id: String, c: Vector2, r: float, ink: Color) -> void:
	var edge := Hud.INK
	match id:
		"knight":
			var w := r * 0.42
			var shield := PackedVector2Array([c + Vector2(-w, -r * 0.42), c + Vector2(w, -r * 0.42), c + Vector2(w, r * 0.02),
				c + Vector2(w * 0.55, r * 0.3), c + Vector2(0, r * 0.48), c + Vector2(-w * 0.55, r * 0.3), c + Vector2(-w, r * 0.02)])
			sb.draw_colored_polygon(shield, ink)
			shield.append(shield[0])
			sb.draw_polyline(shield, edge, 3.0, true)
			sb.draw_line(c + Vector2(0, -r * 0.3), c + Vector2(0, r * 0.32), edge, 3.0, true)
			sb.draw_line(c + Vector2(-w * 0.7, -r * 0.08), c + Vector2(w * 0.7, -r * 0.08), edge, 3.0, true)
		"barbarian":
			for i in 3:
				var a := TAU * i / 3.0
				sb.draw_arc(c, r * (0.2 + 0.11 * i), a, a + PI * 1.25, 18, edge, 7.0, true)
				sb.draw_arc(c, r * (0.2 + 0.11 * i), a, a + PI * 1.25, 18, ink, 4.0, true)
			sb.draw_circle(c, r * 0.09, ink)
		"rogue":
			# Three bolts fanning up from one hand point, so they never cross.
			var base := c + Vector2(0, r * 0.46)
			for i in 3:
				var a := -PI / 2.0 + (i - 1) * 0.55
				var d := Vector2(cos(a), sin(a))
				var tail := base + d * r * 0.18
				var tip := base + d * r * 0.8
				sb.draw_line(tail, tip, edge, 8.0, true)
				sb.draw_line(tail, tip, ink, 4.0, true)
				var side := Vector2(-d.y, d.x) * r * 0.14
				var head := PackedVector2Array([tip + d * r * 0.12, tip - d * r * 0.12 + side, tip - d * r * 0.12 - side])
				sb.draw_colored_polygon(head, ink)
				head.append(head[0])
				sb.draw_polyline(head, edge, 2.5, true)
		"warden":
			# v729, Chain Slam: three chain links drawn in to one fist-sized weight.
			for i in 3:
				var a := -PI / 2.0 + (i - 1) * 0.9
				var d := Vector2(cos(a), sin(a))
				for k in 2:
					var at := c + d * r * (0.36 + 0.26 * k)
					var rot := d.angle()
					var pts := PackedVector2Array()
					for j in 17:
						var t := TAU * j / 16.0
						pts.append(at + Vector2(cos(t) * r * 0.13, sin(t) * r * 0.07).rotated(rot))
					sb.draw_polyline(pts, edge, 6.0, true)
					sb.draw_polyline(pts, ink, 3.0, true)
			sb.draw_circle(c + Vector2(0, r * 0.18), r * 0.2, edge)
			sb.draw_circle(c + Vector2(0, r * 0.18), r * 0.15, ink)
		"mage":
			# A big rock falling down-left with three tapering flame tails behind it.
			var rock := c + Vector2(-r * 0.2, r * 0.2)
			var back := Vector2(1, -1).normalized()
			var side := Vector2(back.y, -back.x)
			for i: int in [-1, 1, 0]:
				var root := rock + side * r * 0.15 * i
				var length := r * (0.95 if i == 0 else 0.72)
				var w := r * (0.2 if i == 0 else 0.13)
				var tail := PackedVector2Array([root + side * w, root + back * length + side * i * r * 0.06, root - side * w])
				sb.draw_colored_polygon(tail, edge)
				var inner := PackedVector2Array([root + side * w * 0.6, root + back * (length - 5.0) + side * i * r * 0.06, root - side * w * 0.6])
				sb.draw_colored_polygon(inner, ink)
			sb.draw_circle(rock, r * 0.3, edge)
			sb.draw_circle(rock, r * 0.25, ink)
			sb.draw_circle(rock + Vector2(-r * 0.07, -r * 0.07), r * 0.07, Color(edge, 0.35))
		_:
			var star := PackedVector2Array()
			for i in 10:
				var rr := r * 0.46 if i % 2 == 0 else r * 0.21
				var a := TAU * i / 10.0 - PI / 2.0
				star.append(c + Vector2(cos(a), sin(a)) * rr)
			sb.draw_colored_polygon(star, ink)
			star.append(star[0])
			sb.draw_polyline(star, edge, 3.0, true)
