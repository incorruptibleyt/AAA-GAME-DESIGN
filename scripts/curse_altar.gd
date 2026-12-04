class_name CurseAltar
extends Control
## Version 626 (12-critic review of 609, fix 4: "Curses is a list of cards on the shrine
## backdrop; stage it like the Blood Moon page: an altar of skulls you light"): the head of the
## Curses screen. A stone altar of two steps with a skull for every Curse on it; a Curse that is
## on lights its skull (a candle flame on its crown, its eyes burning red), and the one you
## just turned on flares up. The Heroic skull wears gold, Brittle Bones (the one level-3 Curse)
## has horns. Carved on the altar's face: the Curse Level and the score it multiplies.
## Shows only: the cards under it still switch the Curses.

var _skulls: Array = []   # [{id, level, on, locked, gold, flare}]
var _level := 0
var _mult := ""
var _t := 0.0
var _lv: Label
var _sub: Label

const BONE := Color(0.88, 0.84, 0.74)
const INK := Color(0.07, 0.03, 0.04)
const STONE := Color(0.2, 0.17, 0.2)
const STONE_TOP := Color(0.33, 0.29, 0.32)
const RED := Color(0.95, 0.3, 0.32)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 210)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(_place)
	_lv = Hud.label("", 30, Color(1.0, 0.5, 0.42))
	Hud.chunky(_lv.label_settings)
	_lv.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_lv)
	_sub = Hud.label("", 15, Color(0.9, 0.78, 0.74))
	_sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_sub)


## rows: the Curses screen's rows (id, level, on, locked, gold); lit_now: the Curse just
## switched on ("" when none), whose skull flares up.
func show_curses(rows: Array, level: int, mult: String, lit_now := "") -> void:
	_skulls.clear()
	for r: Dictionary in rows:
		var on: bool = r.on
		_skulls.append({"id": str(r.id), "level": int(r.level), "on": on, "locked": bool(r.get("locked", false)),
			"gold": bool(r.get("gold", false)), "flare": 1.0 if on and str(r.id) == lit_now else 0.0})
	_t = 0.0
	_level = level
	_mult = mult
	_lv.text = "CURSE LEVEL %d" % level
	_lv.label_settings.font_color = Color(1.0, 0.5, 0.42) if level > 0 else Color(0.66, 0.6, 0.64)
	_sub.text = ("Score x%s" % mult) if level > 0 else "Light a skull: turn on a Curse below"
	_place()
	set_process(true)
	queue_redraw()


## Version 658 (review of 633, fix 5): what the Curse just turned on or off does, written on
## the altar under its Curse Level (the tablets under the altar carry no words of their own).
func say(text: String) -> void:
	_sub.text = text
	_sub.label_settings.font_color = Color(1.0, 0.86, 0.78)
	if _level > 0:
		_lv.text = "CURSE LEVEL %d  ·  x%s" % [_level, _mult]   # (the score moves up beside it)


func _place() -> void:
	if _lv == null:
		return
	var w := size.x
	_lv.position = Vector2(0, size.y * 0.69)
	_lv.size = Vector2(w, 36)
	_sub.position = Vector2(0, size.y * 0.69 + 34)
	_sub.size = Vector2(w, 20)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var any := false
	for s: Dictionary in _skulls:
		if float(s.flare) > 0.0:
			s.flare = maxf(0.0, float(s.flare) - delta * 1.6)
		any = any or bool(s.on)
	queue_redraw()
	if not any and _t > 3.0:
		set_process(false)   # (nothing burns: a still picture)


## Where each skull sits: the back step holds the first half, the front step the rest,
## set between the back ones.
func _spots() -> Array:
	var n := _skulls.size()
	var back := int(ceil(n / 2.0))
	var front := n - back
	var w := size.x
	var out := []
	var r := clampf(w / (back * 2.0 + 1.0) * 0.62, 14.0, 26.0)
	for i in n:
		var row_back := i < back
		var k := i if row_back else i - back
		var cnt := back if row_back else front
		var span := w * (0.82 if row_back else 0.74)
		var x := w * 0.5 + (k - (cnt - 1) * 0.5) * span / maxf(1.0, cnt)
		var y := size.y * (0.24 if row_back else 0.47)
		out.append([Vector2(x, y), r * (0.9 if row_back else 1.0)])
	return out


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0:
		return
	# The altar: a back step, a front step, and the carved face under them.
	var back_top := h * 0.3
	var front_top := h * 0.53
	var face_top := h * 0.64
	_slab(Rect2(w * 0.05, back_top, w * 0.9, front_top - back_top), 0.0)
	_slab(Rect2(w * 0.02, front_top, w * 0.96, face_top - front_top), 1.0)
	var face := PackedVector2Array([Vector2(w * 0.04, face_top), Vector2(w * 0.96, face_top), Vector2(w * 0.92, h - 2.0), Vector2(w * 0.08, h - 2.0)])
	draw_colored_polygon(face, STONE.darkened(0.25))
	draw_polyline(PackedVector2Array([face[0], face[1], face[2], face[3], face[0]]), INK, 3.0, true)
	# the face's carved frame, glowing red as the Curse Level climbs
	var glow := clampf(_level / 8.0, 0.0, 1.0)
	var inset := PackedVector2Array([Vector2(w * 0.1, face_top + 8.0), Vector2(w * 0.9, face_top + 8.0), Vector2(w * 0.87, h - 10.0), Vector2(w * 0.13, h - 10.0), Vector2(w * 0.1, face_top + 8.0)])
	draw_polyline(inset, Color(0.04, 0.02, 0.03), 4.0, true)
	if _level > 0:
		draw_polyline(inset, Color(1.0, 0.25, 0.18, 0.35 + 0.5 * glow), 2.0, true)
	# Candles at the two ends: always lit, the altar's own light.
	for side in [-1.0, 1.0]:
		var cx: float = w * 0.5 + side * w * 0.46
		_candle(Vector2(cx, face_top - 2.0), 7.0, 26.0, side)
	var spots := _spots()
	# back step first, so the front skulls stand over them
	for i in _skulls.size():
		var sp: Array = spots[i]
		_skull(_skulls[i], sp[0], sp[1])


func _slab(r: Rect2, k: float) -> void:
	draw_rect(r, STONE.lerp(STONE.darkened(0.15), k))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 6.0)), STONE_TOP)
	draw_rect(r, INK, false, 3.0)
	# a few stone joints
	var n := 5
	for i in range(1, n):
		var x := r.position.x + r.size.x * i / n + (8.0 if k > 0.5 else -8.0)
		draw_line(Vector2(x, r.position.y + 7.0), Vector2(x, r.end.y - 2.0), Color(0.08, 0.06, 0.08, 0.7), 2.0)


func _candle(base: Vector2, wid: float, tall: float, side: float) -> void:
	draw_rect(Rect2(base.x - wid, base.y - tall, wid * 2.0, tall), Color(0.85, 0.8, 0.7))
	draw_rect(Rect2(base.x - wid, base.y - tall, wid * 2.0, tall), INK, false, 2.0)
	# wax dribble
	draw_rect(Rect2(base.x - wid + 2.0, base.y - tall, 4.0, tall * 0.4), Color(0.95, 0.92, 0.85))
	_flame(Vector2(base.x, base.y - tall), wid * 1.1, side * 1.7)


func _flame(at: Vector2, s: float, ph: float) -> void:
	var fl := 0.85 + 0.15 * sin(_t * 11.0 + ph * 3.0) + 0.08 * sin(_t * 23.0 + ph)
	var sway := sin(_t * 3.0 + ph) * s * 0.25
	for g in 3:   # (a soft glow: three rings fading out, not one flat disc)
		draw_circle(at + Vector2(0, -s * 0.9), s * (2.8 - g * 0.75), Color(1.0, 0.45, 0.15, (0.04 + 0.035 * g) * fl))
	var outer := PackedVector2Array([at + Vector2(-s * 0.7, 0), at + Vector2(-s * 0.5, -s * 1.1), at + Vector2(sway, -s * 2.6 * fl), at + Vector2(s * 0.5, -s * 1.1), at + Vector2(s * 0.7, 0)])
	draw_colored_polygon(outer, Color(1.0, 0.42, 0.1))
	var inner := PackedVector2Array([at + Vector2(-s * 0.35, -s * 0.1), at + Vector2(sway * 0.6, -s * 1.7 * fl), at + Vector2(s * 0.35, -s * 0.1)])
	draw_colored_polygon(inner, Color(1.0, 0.88, 0.45))


func _skull(s: Dictionary, c: Vector2, r: float) -> void:
	var on: bool = s.on
	var locked: bool = s.locked
	var gold: bool = s.gold
	var fl: float = s.flare
	r *= 1.0 + 0.35 * fl * fl
	var bone := BONE
	if gold:
		bone = Color(1.0, 0.82, 0.38)
	if not on:
		bone = bone.darkened(0.5 if not locked else 0.66)
	if on:
		# its glow on the stone behind it
		draw_circle(c, r * 2.0, Color(1.0, 0.2, 0.12, 0.16 + 0.3 * fl))
		draw_circle(c, r * 1.45, Color(1.0, 0.3, 0.15, 0.12 + 0.3 * fl))
	# horns for the level-3 Curse
	if int(s.level) >= 3:
		for side in [-1.0, 1.0]:
			var hb: Vector2 = c + Vector2(side * r * 0.75, -r * 0.45)
			var horn := PackedVector2Array([hb + Vector2(-side * r * 0.12, r * 0.25), hb + Vector2(side * r * 0.75, -r * 0.55), hb + Vector2(side * r * 0.25, -r * 1.05), hb + Vector2(side * r * 0.2, -r * 0.1)])
			draw_colored_polygon(horn, INK)
			var hin := PackedVector2Array([hb + Vector2(0, r * 0.12), hb + Vector2(side * r * 0.62, -r * 0.55), hb + Vector2(side * r * 0.24, -r * 0.92), hb + Vector2(side * r * 0.12, -r * 0.1)])
			draw_colored_polygon(hin, Color(0.55, 0.12, 0.1) if on else Color(0.25, 0.2, 0.2))
	# the jaw, then the cranium over it
	var jaw := Rect2(c.x - r * 0.56, c.y + r * 0.42, r * 1.12, r * 0.56)
	draw_rect(jaw.grow(2.5), INK)
	draw_rect(jaw, bone.darkened(0.08))
	for k in range(1, 4):
		var tx := jaw.position.x + jaw.size.x * k / 4.0
		draw_line(Vector2(tx, jaw.position.y + 1.0), Vector2(tx, jaw.end.y - 2.0), INK, 1.5)
	draw_circle(c, r + 2.5, INK)
	draw_circle(c, r, bone)
	draw_circle(c + Vector2(-r * 0.3, -r * 0.35), r * 0.3, bone.lightened(0.12))   # (its shine)
	# the eyes: black hollows, or burning
	for side in [-1.0, 1.0]:
		var e: Vector2 = c + Vector2(side * r * 0.38, r * 0.14)
		draw_circle(e, r * 0.29, INK)
		if on:
			var beat := 0.75 + 0.25 * sin(_t * 4.0 + c.x * 0.1)
			draw_circle(e, r * 0.36, Color(1.0, 0.25, 0.1, 0.35 * beat))
			draw_circle(e, r * 0.17, Color(1.0, 0.55 + 0.2 * beat, 0.25))
	var nose := PackedVector2Array([c + Vector2(0, r * 0.36), c + Vector2(-r * 0.12, r * 0.58), c + Vector2(r * 0.12, r * 0.58)])
	draw_colored_polygon(nose, INK)
	if gold:
		# Heroic's gold circlet
		var cy := c.y - r * 0.78
		var pts := PackedVector2Array([Vector2(c.x - r * 0.7, cy + r * 0.28), Vector2(c.x - r * 0.7, cy - r * 0.18), Vector2(c.x - r * 0.35, cy + r * 0.05), Vector2(c.x, cy - r * 0.42), Vector2(c.x + r * 0.35, cy + r * 0.05), Vector2(c.x + r * 0.7, cy - r * 0.18), Vector2(c.x + r * 0.7, cy + r * 0.28)])
		draw_colored_polygon(pts, Color(1.0, 0.8, 0.3) if on else Color(0.5, 0.42, 0.22))
		draw_polyline(pts + PackedVector2Array([pts[0]]), INK, 2.0, true)
	if on:
		_flame(c + Vector2(0, -r * (1.25 if gold else 0.95)), r * 0.42 * (1.0 + 0.6 * fl), c.x * 0.05)
	elif locked:
		# a lock-bar across the eyes: shut for now
		draw_line(c + Vector2(-r * 0.8, r * 0.14), c + Vector2(r * 0.8, r * 0.14), Color(0.3, 0.26, 0.3), 3.0)
