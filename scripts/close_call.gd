class_name CloseCall
extends VBoxContainer
## The first thing the death screen says (Dec 23 2026, build 959): how close it was. After a fall
## in front of a boss, the boss's face and its own health bar, drained to what was really left,
## with the time the hero's own pace would still have needed; after a fall before the boss, the
## floor as a road of rooms with the boss waiting at its end. Every number is the fight's own:
## nothing here is rounded in anyone's favour.

const W := 452.0
const GOLD := Color(1.0, 0.83, 0.4)
const RED := Color(1.0, 0.45, 0.38)

var _head: Label
var _sub: Label
var _bar: Drawn


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	custom_minimum_size.x = W
	add_theme_constant_override("separation", 6)
	_head = Hud.label("", 26, HudKit.BONE)
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.custom_minimum_size.x = W
	add_child(_head)
	_bar = Drawn.new()
	_bar.custom_minimum_size = Vector2(W, 52)
	add_child(_bar)
	_sub = Hud.label("", 20, GOLD)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.custom_minimum_size.x = W
	add_child(_sub)


## `d` (Game.close_call()): "boss" (its name), "pic" (its class), "col", and either "left" (share of its
## health), "armor" (share of its armor, 0 none), "secs" (more seconds of blows it needed) and
## "closest" (nearer than ever before), or "rooms" (the floor's fights) and "room" (the one fallen in).
func show_call(d: Dictionary) -> void:
	visible = not d.is_empty()
	if d.is_empty():
		return
	var boss := str(d.boss)
	_bar.col = d.col
	_bar.rooms = int(d.get("rooms", 0))
	_bar.room = int(d.get("room", 0))
	var pic := "res://art/ui/bosses/%s.png" % str(d.pic)
	_bar.tex = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
	if _bar.rooms > 0:
		var to := _bar.rooms - _bar.room
		_head.text = "%s was next!" % boss if to <= 1 else "%d rooms from %s" % [to, _mid(boss)]
		_head.label_settings.font_color = GOLD if to <= 1 else HudKit.BONE
		_sub.visible = false
		_bar.play(0.0, 0.0)
		return
	var left := float(d.left)
	var armor := float(d.get("armor", 0.0))
	var pct := percent(left)
	_head.text = "%s had %d%% left" % [boss, pct]
	_head.label_settings.font_color = RED if armor <= 0.0 and left <= 0.25 else HudKit.BONE
	var said: Array[String] = []
	if armor > 0.0:
		said.append("and %d%% of %s armor" % [percent(armor), "their" if d.get("pair", false) else "its"])
	if d.get("closest", false):
		said.append("Your closest try yet!")
	var secs := float(d.get("secs", 0.0))
	if secs > 0.0 and secs <= NEAR:
		var n := maxi(1, ceili(secs))
		said.append("About %d more second%s of hits." % [n, "" if n == 1 else "s"])
	_sub.text = "\n".join(said)
	_sub.visible = not said.is_empty()
	_bar.play(left, armor)

const NEAR := 12.0   # more seconds than this isn't close, so it isn't said


## As the boss bar counts: rounded down, and never 0 while it still stands.
static func percent(k: float) -> int:
	return 100 if k >= 0.9995 else clampi(floori(k * 100.0), 1 if k > 0.0 else 0, 99)


## "The Lich" in the middle of a line: "the Lich".
static func _mid(who: String) -> String:
	return "the " + who.substr(4) if who.begins_with("The ") else who


class Drawn extends Control:
	var col := Color(1, 0.3, 0.2)
	var tex: Texture2D
	var rooms := 0
	var room := 0
	var _left := 0.0
	var _armor := 0.0
	var _k := 1.0   # 0 .. 1: the bar drains from full to what was left
	var _tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func play(left: float, armor: float) -> void:
		_left = left
		_armor = armor
		_k = 0.0
		queue_redraw()
		if _tw:
			_tw.kill()
		_tw = create_tween()
		_tw.tween_interval(0.35)
		_tw.tween_method(func(v: float) -> void:
			_k = v
			queue_redraw(), 0.0, 1.0, 0.9 if rooms == 0 else 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	func _face(c: Vector2, r: float) -> void:
		draw_circle(c, r + 3.0, Color(0.06, 0.03, 0.06))
		if tex != null:
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			for i in 32:
				var v := Vector2.from_angle(TAU * i / 32.0)
				pts.append(c + v * (r - 1.0))
				uvs.append(Vector2(0.5, 0.5) + v * 0.5)
			draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
		draw_arc(c, r, 0.0, TAU, 40, col, 3.5, true)

	func _draw() -> void:
		if rooms > 0:
			_road()
		else:
			_health()

	func _health() -> void:
		var h := 28.0
		var r := size.y * 0.5 - 4.0
		var box := Rect2(r * 1.2, (size.y - h) * 0.5, size.x - r * 1.2 - 2.0, h)
		var ink := ShapeBatch.new(self)
		ink.draw_rect(box, HudKit.BONE_SHADE)
		ink.draw_rect(box.grow(-2.0), Color(0.07, 0.04, 0.07))
		var in_ := box.grow(-4.0)
		var x0 := in_.position.x + r * 0.9   # (the face covers the bar's first stretch)
		var w := in_.end.x - x0
		var full := lerpf(1.0, _left, _k)
		var fill := Color.from_hsv(col.h, clampf(col.s * 1.1, 0.55, 0.9), 0.82)
		ink.draw_rect(Rect2(in_.position.x, in_.position.y, x0 - in_.position.x, in_.size.y), fill if _left > 0.0 else Color(0.07, 0.04, 0.07))
		# (what the hero took off it stays as a dark stain of its colour)
		ink.draw_rect(Rect2(x0, in_.position.y, w, in_.size.y), fill.darkened(0.78))
		ink.draw_rect(Rect2(x0, in_.position.y, w * full, in_.size.y), fill)
		ink.draw_rect(Rect2(x0, in_.position.y + 2.0, w * full, 3.0), fill.lightened(0.4))
		if _armor > 0.0:
			var a := w * lerpf(1.0, _armor, _k)
			ink.draw_rect(Rect2(x0, in_.position.y, a, in_.size.y * 0.52), HudKit.ArmorStrip.STEEL)
			ink.draw_rect(Rect2(x0, in_.position.y, a, 3.0), HudKit.ArmorStrip.LIGHT)
		ink.draw_line(Vector2(x0 + w * full, in_.position.y - 2.0), Vector2(x0 + w * full, in_.end.y + 2.0), Color(1, 1, 1, 0.95), 2.5)
		ink.flush()
		_face(Vector2(r + 3.0, size.y * 0.5), r)

	## The floor's rooms on a line: gold where the hero got through, a red cross where they fell.
	func _road() -> void:
		var r := size.y * 0.5 - 4.0
		var y := size.y * 0.5
		var x0 := 16.0
		var x1 := size.x - r - 4.0
		var step := (x1 - x0) / float(rooms)
		var at := x0 + step * float(room) * _k
		var ink := ShapeBatch.new(self)
		ink.draw_line(Vector2(x0, y), Vector2(x1 - r, y), Color(0.32, 0.28, 0.36), 6.0)
		ink.draw_line(Vector2(x0, y), Vector2(at, y), GOLD, 6.0)
		for i in rooms:
			var c := Vector2(x0 + step * i, y)
			var past := i < room
			ink.draw_circle(c, 11.0, Color(0.06, 0.03, 0.06))
			ink.draw_circle(c, 8.0, GOLD if past and c.x <= at + 1.0 else Color(0.32, 0.28, 0.36))
			if i == room and _k >= 0.98:
				ink.draw_circle(c, 14.0, Color(0.06, 0.03, 0.06))
				for s: float in [-1.0, 1.0]:
					ink.draw_line(c + Vector2(-8, -8.0 * s), c + Vector2(8, 8.0 * s), RED, 5.0, true)
		ink.flush()
		_face(Vector2(x1, y), r)
