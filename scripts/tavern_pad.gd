class_name TavernPad
extends Control
## The controls for walking round the Bone Tavern through the hero's eyes (Jesse, Dec 22 2026:
## "it's where u spawn. I have controls to move around and pick what you wanna do"): a thumb
## stick that appears under the thumb, a drag anywhere else to look, a tap on a thing to walk
## over and use it, one gold button that names what the hero is facing, and PLAY.
## Works with one thumb too: the stick turns as well as walks. TavernWalk reads it.

signal used                     # the gold button
signal play_tapped              # the green button
signal tapped(pos: Vector2)     # a quick touch on the room
signal tip_read                 # (that a tap walks there: told once)

const RADIUS := 70.0
const TAP_TIME := 280           # ms
const TAP_MOVE := 16.0
const BTN := Vector2(214, 84)
const EDGE := 20.0
const STICK_FROM := 0.42        # of the height: below this on the thumb's half it walks (at .68 a thumb resting halfway
                                # up an unfolded phone only looked)

var stick := Vector2.ZERO       # x turns and sidesteps, y walks (-1 is ahead)
var look := Vector2.ZERO        # pixels dragged since it was last read (take_look)
var moved := 0.0                # (seconds walked and pixels looked: the hints go once both are learnt)
var looked := 0.0
var lefty := false
var _ring_at := 0.0
var _note_tw: Tween
var _ringed := ""
var ring := Vector2.INF         # where the thing being faced is on the screen

var _stick_id := -1
var _origin := Vector2.ZERO
var _touches := {}              # finger -> [start, time, still a tap]
var _knob := Vector2.ZERO
var _act: Button
var _act_name: Label
var _act_red := false          # (REMATCH)
var _play: Button
var _play_sub: Label
var _note: PanelContainer
var _note_l: Label
var _note_until := 0.0
var note_new := false           # (TavernWalk notes where it was read)
var _hint: Label
var _hints := false
var tap_tip := false
var _tip_t := 0.0
var _uses := 0                  # (things used: after two, the hints have nothing left to teach)
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play = Hud.button("PLAY", 32, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
	_play.pressed.connect(func(): play_tapped.emit())
	add_child(_play)
	_play_sub = Hud.label("", 17, Color(1.0, 0.95, 0.8))
	Hud.chunky(_play_sub.label_settings)
	_play_sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_play_sub.offset_top = -34
	_play_sub.offset_bottom = -10
	_play.add_child(_play_sub)
	_act = Hud.button("USE", 26, Color(0.3, 0.2, 0.06, 0.97), Hud.GOLD)
	_act.pressed.connect(func(): used.emit())
	_act.visible = false
	add_child(_act)
	_act_name = Hud.label("", 22, Color(1.0, 0.93, 0.78))
	Hud.chunky(_act_name.label_settings)
	_act_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_act_name)
	_note = PanelContainer.new()
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.04, 0.02, 0.88)
	sb.border_color = Color(1.0, 0.76, 0.3, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	_note.add_theme_stylebox_override("panel", sb)
	_note_l = Hud.label("", 20, Color(1.0, 0.9, 0.66))
	_note.add_child(_note_l)
	_note.visible = false
	add_child(_note)
	_hint = Hud.label("", 22, Color(1.0, 0.95, 0.82))
	Hud.chunky(_hint.label_settings)
	_hint.visible = false
	add_child(_hint)


func hints(on: bool) -> void:
	_hints = on


func used_one() -> void:
	_uses += 1
	if _uses >= 2:
		_hints = false


func tip_done() -> void:
	if tap_tip:
		tap_tip = false
		tip_read.emit()


## The gold button: what is faced (its name over the button) and what using it does; "" for none.
func face(title: String, verb: String, fight := false) -> void:
	var on := verb != ""
	if fight != _act_red:
		_act_red = fight
		Hud.paint(_act, "red" if fight else "gold")
	if on and (_act.text != verb or not _act.visible):
		_act.text = verb
		_act.add_theme_font_size_override("font_size", 28 if verb.length() <= 9 else (24 if verb.length() <= 12 else 21))
		if not _act.visible:
			_act.scale = Vector2(0.8, 0.8)
			_act.create_tween().tween_property(_act, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if title != _ringed or not on:
		_ringed = title if on else ""
		_ring_at = _t
	_act.visible = on
	_act_name.visible = on
	_act_name.text = title


func play_words(text: String, sub: String) -> void:
	_play.text = text
	_play_sub.text = sub
	_play_sub.visible = sub != ""
	_play.add_theme_font_size_override("font_size", 28 if text.length() > 5 else 34)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := _play.get_theme_stylebox(st) as PlateBox
		if sb:
			sb.second_line(24.0 if sub != "" else 0.0)


func note(text: String, seconds := 3.0) -> void:
	_note_l.text = text
	note_new = true
	_note.visible = true
	_layout()
	_note.modulate = Color(1.5, 1.4, 1.2, 0.0)   # (unseen for a moment: its box takes its width a frame later)
	if _note_tw != null:
		_note_tw.kill()
	_note_tw = _note.create_tween()
	_note_tw.tween_interval(0.05)
	_note_tw.tween_property(_note, "modulate", Color(1.5, 1.4, 1.2, 1.0), 0.08)
	_note_tw.tween_property(_note, "modulate", Color.WHITE, 0.35)
	_note_until = _t + seconds


func end_note() -> void:
	_note_until = 0.0


func noting() -> bool:
	return _note.visible


func take_look() -> Vector2:
	var l := look
	look = Vector2.ZERO
	return l


## A finger is on the room, looking.
func looking() -> bool:
	for id: int in _touches:
		if id != _stick_id:
			return true
	return false


func drop() -> void:
	_stick_id = -1
	_touches.clear()
	stick = Vector2.ZERO
	look = Vector2.ZERO
	_knob = Vector2.ZERO


func _process(delta: float) -> void:
	_t += delta
	if not is_visible_in_tree():
		if _stick_id != -1 or not _touches.is_empty():
			drop()
		return
	_layout()
	if _note.visible and _t > _note_until:
		_note.modulate.a = move_toward(_note.modulate.a, 0.0, delta * 4.0)
		_note.visible = _note.modulate.a > 0.0
	if stick.length() > 0.2:
		moved += delta
	var step := "" if not _hints else ("Put a thumb here and push up to walk" if moved < 0.7 else ("Drag here to look around" if looked < 160.0 else ""))
	if step == "" and tap_tip and moved >= 0.7 and not _note.visible:
		step = "Tap anything and you walk to it"
		_tip_t += delta
		if _tip_t > 7.0:
			tip_done()
	_hint.text = step
	_hint.visible = step != "" and not _note.visible
	queue_redraw()


func _layout() -> void:
	var m := Hud.safe_margins(get_viewport())
	var big := 1.12 if TextSize.scale > 1.0 else 1.0
	var b := BTN * big
	var x := size.x - m.z - EDGE - b.x if not lefty else m.x + EDGE
	var y := size.y - m.w - 44.0 - b.y
	_play.custom_minimum_size = b
	_play.size = b
	_play.position = Vector2(x, y)
	_act.custom_minimum_size = b
	_act.size = b
	_act.pivot_offset = b * 0.5
	_act.position = Vector2(x, y - b.y - 14.0)
	_act_name.label_settings.font_size = 22 if TextSize.scale <= 1.0 else 26
	var nw := _act_name.get_minimum_size().x
	_act_name.size = Vector2(maxf(b.x, nw), 30)
	_act_name.position = Vector2(clampf(x + b.x * 0.5 - _act_name.size.x * 0.5, 8.0, size.x - 8.0 - _act_name.size.x), y - b.y - 14.0 - 36.0)
	var wide := minf(size.x - 48.0, 520.0)
	var font: Font = _note_l.label_settings.font if _note_l.label_settings.font != null else _note_l.get_theme_font("font")
	var tw := font.get_string_size(_note_l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _note_l.label_settings.font_size).x + 12.0
	_note_l.custom_minimum_size.x = minf(tw, wide - 32.0)
	_note.size = Vector2.ZERO
	_note.position = Vector2((size.x - _note.size.x) * 0.5, m.y + 104.0)
	var hw := minf(size.x * 0.64, 344.0)
	_hint.size = Vector2(hw, 60)
	if moved < 0.7:
		_hint.position = _rest() + Vector2(-hw * 0.5, -RADIUS - 78.0)
		_hint.position.x = clampf(_hint.position.x, 10.0, size.x - hw - 10.0)
	else:
		_hint.position = Vector2((size.x - hw) * 0.5, size.y * 0.60)


## Where the stick waits, drawn faintly, until a thumb takes it.
func _rest() -> Vector2:
	var m := Hud.safe_margins(get_viewport())
	var x := m.x + 112.0
	return Vector2(x if not lefty else size.x - m.z - 112.0, size.y - m.w - 138.0)


func _draw() -> void:
	var on := _stick_id != -1
	var c := _origin - global_position if on else _rest()
	var a := 1.0 if on else 0.62
	draw_circle(c, RADIUS * 1.1, Color(0.05, 0.03, 0.02, 0.34 * a))
	draw_arc(c, RADIUS * 1.1, 0, TAU, 48, Color(1.0, 0.86, 0.55, 0.75 * a), 3.0, true)
	for i in 4:   # (small arrows round it: it goes every way)
		var d := Vector2.UP.rotated(i * PI * 0.5)
		var n := Vector2(-d.y, d.x)
		var tip := c + d * RADIUS * 0.92
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 11.0 + n * 9.0, tip - d * 11.0 - n * 9.0]), Color(1.0, 0.9, 0.66, 0.8 * a))
	draw_circle(c + _knob, RADIUS * 0.42, Color(1.0, 0.93, 0.78, 0.85 * a))
	if _hints and moved < 0.7:
		draw_arc(c, RADIUS * (1.2 + 0.12 * sin(_t * 5.0)), 0, TAU, 48, Color(1.0, 0.8, 0.3, 0.9), 4.0, true)
	# (what is faced is ringed as the eyes find it; then the ring goes, off its face and words)
	var see := clampf((1.3 - (_t - _ring_at)) / 0.4, 0.0, 1.0)
	if _hint.visible:
		var hw := _hint.get_minimum_size().x + 28.0 if _hint.autowrap_mode == TextServer.AUTOWRAP_OFF else _hint.size.x + 12.0
		draw_style_box(_hint_box(), Rect2(_hint.position + Vector2((_hint.size.x - hw) * 0.5, (_hint.size.y - _hint.get_line_count() * 30.0) * 0.5 - 7.0), Vector2(hw, _hint.get_line_count() * 30.0 + 14.0)))
	if ring != Vector2.INF and see > 0.0:
		var p := ring - global_position
		var r := 15.0 + 16.0 * smoothstep(0.25, 0.0, _t - _ring_at)
		draw_arc(p, r, 0, TAU, 32, Color(0.1, 0.05, 0.02, 0.7 * see), 7.0, true)
		draw_arc(p, r, 0, TAU, 32, Color(1.0, 0.82, 0.36, see), 3.5, true)
		draw_circle(p, 3.5, Color(1.0, 0.9, 0.6, see))


var _hint_back: StyleBoxFlat

func _hint_box() -> StyleBoxFlat:
	if _hint_back == null:
		_hint_back = StyleBoxFlat.new()
		_hint_back.bg_color = Color(0.07, 0.04, 0.02, 0.78)
		_hint_back.set_corner_radius_all(14)
	return _hint_back


## True where another of the title's buttons takes the touch.
func _on_button(p: Vector2) -> bool:
	for b: Control in [_play, _act]:
		if b.visible and b.get_global_rect().grow(6.0).has_point(p):
			return true
	return Game.hud.title_button_at(p)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or Game.hud.covers_world() or Game.hud.settings_visible() or is_instance_valid(LoadScreen.current):
		if _stick_id != -1 or not _touches.is_empty():
			drop()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _on_button(t.position):
				return
			_touches[t.index] = [t.position, Time.get_ticks_msec(), true]
			var side := t.position.x < size.x * 0.46 if not lefty else t.position.x > size.x * 0.54
			if _stick_id == -1 and side and t.position.y > size.y * STICK_FROM:
				_stick_id = t.index
				_origin = t.position
				_knob = Vector2.ZERO
		elif _touches.has(t.index):
			var was: Array = _touches[t.index]
			_touches.erase(t.index)
			if t.index == _stick_id:
				_stick_id = -1
				_knob = Vector2.ZERO
				stick = Vector2.ZERO
			if was[2] and Time.get_ticks_msec() - int(was[1]) < TAP_TIME:
				tapped.emit(t.position)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if not _touches.has(d.index):
			return
		var was: Array = _touches[d.index]
		if d.position.distance_to(was[0]) > TAP_MOVE:
			was[2] = false
		if d.index == _stick_id:
			var v := d.position - _origin
			if v.length() > RADIUS:
				_origin += v - v.normalized() * RADIUS
				v = v.normalized() * RADIUS
			_knob = v
			stick = v / RADIUS if v.length() > RADIUS * 0.16 else Vector2.ZERO
		else:
			look += d.relative
			looked += d.relative.length()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_SPACE]:
		used.emit()
		get_viewport().set_input_as_handled()   # (Space and E are the hero's dash and special in a fight)
