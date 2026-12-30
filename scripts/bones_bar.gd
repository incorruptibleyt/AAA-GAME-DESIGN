class_name BonesBar
extends VBoxContainer
## Build 983 (thirty new players on build 978, fix 6: 22 of them never found out what bones are
## for: "a Bones counter next to coins, never told what they buy"). The end screen's BONES tile
## was a number; it is now the Bone Road itself: this run's bones fill a bar toward a prize that
## stands at its end. A prize reached on the way pops, and is a card on the shelf (game.gd _road_won).

const WIDE := 470.0
const HIGH := 76.0
const FILL := 1.1            # seconds the run's bones take to land
const BONE := Color(0.96, 0.9, 0.72)
const TELL := 3              # the first end screens that say where bones come from

var _plate: Control
var _got: Label
var _next: Label
var _tell: Label
var _prize: Control
var _kind := ""
var _from := 0.0             # bones, as the bar counts them
var _to := 0.0
var _now := 0.0
var _i := 0                  # the step the bar is on
var _tw: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 4)
	visible = false
	_plate = Control.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.custom_minimum_size = Vector2(WIDE, HIGH)
	_plate.draw.connect(_draw_plate)
	add_child(_plate)
	var bone := LookShots.prize_rect("bones", 60)
	bone.position = Vector2(8, 5)
	bone.size = Vector2(60, 60)
	_plate.add_child(bone)
	_got = Hud.label("", 22, Color.WHITE)
	_got.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_next = Hud.label("", 18, Hud.GOLD)
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l: Label in [_got, _next]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(80, 7)
		l.size = Vector2(WIDE - 160, 28)
		_plate.add_child(l)
	_tell = Hud.label("Every room gives bones. Fill the bar, win the prize!", 18, Color(0.93, 0.9, 0.82))
	_tell.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_tell)


## `got` bones came home with this run (they are in `cfg` already).
func play(cfg: ConfigFile, got: int, tell: bool) -> void:
	stop()
	visible = got > 0
	if not visible:
		return
	_to = float(BoneRoad.bones(cfg))
	_from = maxf(_to - got, 0.0)
	_now = _from
	_got.text = "+%d bone%s" % [got, "" if got == 1 else "s"]
	_tell.visible = tell
	_i = _step_at(_now)
	_show_step(false)
	_tw = create_tween()
	_tw.set_ignore_time_scale(true)
	_tw.tween_interval(0.9)
	_tw.tween_method(_count, _from, _to, FILL).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func stop() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	visible = false


static func _step_at(b: float) -> int:
	var i := 0
	while float(BoneRoad.step(i).at) <= b:
		i += 1
	return i


static func _width(l: Label) -> float:
	var ls := l.label_settings
	var font: Font = ls.font if ls.font != null else l.get_theme_font("font")
	return font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x


func _count(b: float) -> void:
	if int(b) != int(_now):
		Sfx.play("clack", 0.18, 1.5 + 0.05 * (int(b) % 6))
	_now = b
	var i := _step_at(b)
	if i != _i:
		_i = i
		_show_step(true)
	_plate.queue_redraw()


func _show_step(pop: bool) -> void:
	var s := BoneRoad.step(_i)
	var left := int(s.at) - int(_to)
	_next.text = ("%d more: %s" % [left, BoneRoad.reward_text(s)]) if left > 0 else BoneRoad.reward_text(s)
	var kind: String = "purse" if str(s.kind) == "coins" else str(s.kind)
	if kind != _kind:
		_kind = kind
		if is_instance_valid(_prize):
			_prize.queue_free()
		_prize = LookShots.prize_rect(kind, 62)
		_prize.position = Vector2(WIDE - 70, 4)
		_prize.size = Vector2(62, 62)
		_prize.pivot_offset = Vector2(31, 40)
		_plate.add_child(_prize)
	# (wide words shrink rather than run under the "+6 bones")
	var room := WIDE - 170.0 - _width(_got)
	_next.label_settings.font_size = 18
	while _width(_next) > room and _next.label_settings.font_size > 13:
		_next.label_settings.font_size -= 1
	if pop:
		Sfx.play("upgrade", 0.7)
		_prize.scale = Vector2.ONE * 1.5
		var t := create_tween()
		t.set_ignore_time_scale(true)
		t.tween_property(_prize, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_plate.queue_redraw()


func _draw_plate() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.08, 0.04, 0.9)
	sb.border_color = Color(1.0, 0.78, 0.35, 0.85)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(14)
	_plate.draw_style_box(sb, Rect2(0, 0, WIDE, HIGH))
	var trough := Rect2(80, 38, WIDE - 160, 22)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0.05, 0.03, 0.03)
	tb.set_corner_radius_all(11)
	_plate.draw_style_box(tb, trough)
	var a := 0.0 if _i == 0 else float(BoneRoad.step(_i - 1).at)
	var z := float(BoneRoad.step(_i).at)
	var k := clampf((_now - a) / maxf(z - a, 1.0), 0.0, 1.0)
	var w := (trough.size.x - 6.0) * k
	if w > 6.0:
		var fb := StyleBoxFlat.new()
		fb.bg_color = BONE
		fb.set_corner_radius_all(8)
		_plate.draw_style_box(fb, Rect2(trough.position + Vector2(3, 3), Vector2(w, trough.size.y - 6.0)))
	# a notch for each bone still wanted, while they can be counted
	var n := int(z - a)
	if n <= 24:
		for j in range(1, n):
			var x := trough.position.x + 3.0 + (trough.size.x - 6.0) * j / n
			_plate.draw_line(Vector2(x, trough.position.y + 4), Vector2(x, trough.end.y - 4), Color(0.05, 0.03, 0.03, 0.6), 2.0)
