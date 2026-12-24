class_name FormReveal
extends ColorRect
## Build 960: the moment two blessings make a Final Form (final_forms.gd). The two badges
## slide together over the dark, crash, and the hero's picture with the great weapon slams in
## before the light (reveal_stage.gd), with the form's name in gold. A tap goes on; the run waits meanwhile.

signal done

const TAP_AFTER := 1.35     # seconds before a tap counts (a thumb still picking a card)
const CRASH := 0.62         # when the two badges meet

var _rays: RevealStage
var _pic: TextureRect
var _hold: Control          # the picture's place, in the column
var _stamp: Label
var _name: Label
var _text: Label
var _row: HBoxContainer
var _strip: Label
var _hint: Label
var _col: VBoxContainer
var _words: VBoxContainer
var _words_size := Vector2.ZERO
var _a: BlessingIcon
var _b: BlessingIcon
var _white: ColorRect
var _sparks: Sparks
var _age := 0.0
var _tw: Tween


func _init() -> void:
	name = "FormReveal"
	color = Color(0.03, 0.012, 0.05, 0.95)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS   # (the run is paused under it)
	visible = false
	_rays = RevealStage.new()
	add_child(_rays)
	_pic = TextureRect.new()
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_pic)
	_sparks = Sparks.new()
	_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sparks)
	_words = VBoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 6)
	add_child(_words)
	# (a wrapped line asks for a letter a row until it knows its width, and the box never shrank
	# back: the words stood far below the screen)
	_words.minimum_size_changed.connect(func(): _words.set_deferred("size", _words_size))
	_stamp = Hud.label("FINAL FORM", 30, Color(1.0, 0.62, 0.22))
	_stamp.autowrap_mode = TextServer.AUTOWRAP_OFF
	_words.add_child(_stamp)
	_name = Hud.label("", 54, Hud.GOLD)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_words.add_child(_name)
	_text = Hud.label("", 22, Color(0.95, 0.93, 1.0))
	_words.add_child(_text)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 8)
	_words.add_child(_row)
	_strip = Hud.label("", 19, Color(0.12, 0.07, 0.02))
	_strip.label_settings.outline_size = 0
	_strip.autowrap_mode = TextServer.AUTOWRAP_OFF
	_strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pill := StyleBoxFlat.new()
	pill.bg_color = Hud.GOLD
	pill.set_corner_radius_all(14)
	pill.content_margin_left = 16
	pill.content_margin_right = 16
	pill.content_margin_top = 4
	pill.content_margin_bottom = 5
	_strip.add_theme_stylebox_override("normal", pill)
	_words.add_child(_strip)
	_hint = Hud.label("TAP TO GO ON", 20, Color(0.8, 0.78, 0.88))
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint.custom_minimum_size.y = 40
	_words.add_child(_hint)
	for i in 2:
		var ic := BlessingIcon.new()
		ic.zoom = 2.4
		ic.pivot_offset = ic.size * 0.5
		add_child(ic)
		if i == 0:
			_a = ic
		else:
			_b = ic
	_white = ColorRect.new()
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.color = Color(1, 1, 1, 0)
	add_child(_white)
	resized.connect(_lay)
	gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			next())


## `f` is the form (FinalForms.LIST), `first` whether it was never found before, `n` how many
## of all are found now.
func open_for(f: Dictionary, first: bool, n: int) -> void:
	var col: Color = f.col
	_rays.col = col
	_sparks.col = col.lightened(0.3)
	_pic.texture = FinalForms.picture(f.id)
	_name.text = str(f.title).to_upper()
	_text.text = str(f.text) + "!"
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	var parts: Array = f.parts
	for i in 2:
		var u := Upgrades.get_def(parts[i])
		(_a if i == 0 else _b).show_for(u)
		var ic := BlessingIcon.new()
		ic.zoom = 0.72
		ic.show_for(u)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_row.add_child(ic)
		if i == 0:
			var plus := Hud.label("+", 28, Color(0.95, 0.9, 0.8))
			plus.autowrap_mode = TextServer.AUTOWRAP_OFF
			_row.add_child(plus)
	var all := FinalForms.LIST.size()
	_strip.text = ("ALL %d FOUND!  +%d COINS" % [all, FinalForms.PRIZE]) if first and n >= all \
			else ("NEW!  %d OF %d FOUND  ·  +%d COINS" % [n, all, FinalForms.PRIZE]) if first \
			else "%d OF %d FOUND" % [n, all]
	(_strip.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = Hud.GOLD if first else Color(0.72, 0.68, 0.8)
	_age = 0.0
	visible = true
	_lay()
	_play()


func _lay() -> void:
	if not visible or not is_inside_tree():
		return
	var m := Hud.safe_margins(get_viewport())
	var from := Vector2(m.x + 12, m.y + 12)
	var room := size - from - Vector2(m.z + 12, m.w + 12)
	var wide := size.x > size.y * 1.15
	var p: float
	if wide:   # the picture on the left, the words on the right
		p = minf(room.x * 0.48, room.y)
		_pic.position = from + Vector2((room.x * 0.5 - p) * 0.5, (room.y - p) * 0.5)
		_words.position = from + Vector2(room.x * 0.5, 0)
		_words_size = Vector2(room.x * 0.5, room.y)
	else:
		var need := 292.0
		p = minf(room.x * 0.94, room.y - need)
		var top := maxf(0.0, (room.y - p - need) * 0.42)
		_pic.position = from + Vector2((room.x - p) * 0.5, top)
		_words.position = from + Vector2(0, top + p)
		_words_size = Vector2(room.x, need)
	_text.custom_minimum_size.x = _words_size.x
	_words.size = _words_size
	_pic.size = Vector2(p, p)
	_pic.pivot_offset = _pic.size * 0.5
	var fs := 54
	var font: Font = _name.label_settings.font if _name.label_settings.font else ThemeDB.fallback_font
	while fs > 26 and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 0.4 > _words_size.x:
		fs -= 2
	_name.label_settings.font_size = fs
	var mid := _pic.position + _pic.size * 0.5
	_rays.place(mid, p * 0.5)
	_sparks.position = mid


func _play() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	var mid := _pic.position + _pic.size * 0.5
	for c: CanvasItem in [_pic, _stamp, _name, _text, _row, _strip, _hint, _rays]:
		c.modulate = Color(1, 1, 1, 0)
	_sparks.t = -1.0
	_a.visible = true
	_b.visible = true
	_a.scale = Vector2.ONE
	_b.scale = Vector2.ONE
	var half := _a.size * 0.5
	var out := minf(size.x * 0.5 - 60.0, 190.0)
	_a.position = mid - half - Vector2(size.x * 0.5 + 100, 0)
	_b.position = mid - half + Vector2(size.x * 0.5 + 100, 0)
	Sfx.play("whoosh", 0.8, 0.8)
	_tw = create_tween()
	_tw.set_ignore_time_scale(true)
	_tw.set_parallel()
	# the two halves come in, hang a moment, and crash
	_tw.tween_property(_a, "position", mid - half - Vector2(out, 0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_b, "position", mid - half + Vector2(out, 0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_a, "position", mid - half, 0.18).set_delay(CRASH - 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_b, "position", mid - half, 0.18).set_delay(CRASH - 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func():
		_a.visible = false
		_b.visible = false
		_sparks.t = 0.0
		Sfx.play("boom", 0.9, 0.8)
		Sfx.play("slam", 0.9, 0.8)
		Game.buzz(60)).set_delay(CRASH)
	_tw.tween_property(_white, "color:a", 0.0, 0.24).from(0.7 * Game.flash_scale).set_delay(CRASH)
	_pic.scale = Vector2.ONE * 2.1
	_tw.tween_property(_pic, "modulate:a", 1.0, 0.08).set_delay(CRASH)
	_tw.tween_property(_pic, "scale", Vector2.ONE, 0.26).set_delay(CRASH).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rays.modulate.a = 1.0
	_rays.rise = 0.0
	_tw.tween_property(_rays, "rise", 1.0, 0.45).from(0.0).set_delay(CRASH).set_ease(Tween.EASE_OUT)
	_name.pivot_offset = Vector2(_words_size.x * 0.5, 34)
	_name.scale = Vector2.ONE * 1.6
	_tw.tween_property(_stamp, "modulate:a", 1.0, 0.12).set_delay(CRASH + 0.18)
	_tw.tween_property(_name, "modulate:a", 1.0, 0.1).set_delay(CRASH + 0.28)
	_tw.tween_property(_name, "scale", Vector2.ONE, 0.24).set_delay(CRASH + 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(Sfx.play.bind("shimmer", 0.9, 0.9)).set_delay(CRASH + 0.3)
	_tw.tween_property(_text, "modulate:a", 1.0, 0.16).set_delay(CRASH + 0.46)
	_tw.tween_property(_row, "modulate:a", 1.0, 0.16).set_delay(CRASH + 0.56)
	_tw.tween_property(_strip, "modulate:a", 1.0, 0.12).set_delay(CRASH + 0.7)
	_tw.tween_callback(Sfx.play.bind("chest_tick", 0.8, 1.4)).set_delay(CRASH + 0.7)


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _age > TAP_AFTER:
		_hint.modulate.a = 0.78 + 0.22 * sin((_age - TAP_AFTER) * 4.0)
		_pic.scale = Vector2.ONE * (1.0 + 0.012 * sin((_age - TAP_AFTER) * 2.2))
	if _sparks.t >= 0.0 and _sparks.t < Sparks.LIFE:
		_sparks.t += delta
		_sparks.queue_redraw()


## A tap, or Back.
func next() -> void:
	if not visible or _age < TAP_AFTER or Game.state == Game.State.PAUSED:
		return
	close()
	done.emit()


func close() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	visible = false
	_pic.texture = null   # (a megabyte of graphics memory)


## The crash's sparks: embers thrown out that slow, sink and go out, and a breath of light.
class Sparks extends Control:
	const LIFE := 1.1
	var t := -1.0
	var col := Color.WHITE

	func _init() -> void:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add

	func _draw() -> void:
		if t < 0.0 or t >= LIFE:
			return
		var dot := MenuBackdrop.dot()
		var k := t / LIFE
		var hot := col.lerp(Color(1.0, 0.9, 0.7), 0.5)
		var w := lerpf(260.0, 900.0, 1.0 - pow(1.0 - k, 4.0))
		var a := pow(1.0 - k, 3.0)
		draw_texture_rect(dot, Rect2(-w * 0.5, -w * 0.5, w, w), false, Color(hot, 0.7 * a))
		for i in 44:
			var life := LIFE * (0.45 + 0.55 * fposmod(i * 0.754, 1.0))
			if t >= life:
				continue
			var q := t / life
			var out := 1.0 - pow(1.0 - q, 3.5)
			var dir := Vector2.from_angle(i * 2.399 + 0.5 * sin(i * 7.0))
			var far := 110.0 + 290.0 * fposmod(i * 0.618, 1.0)
			var at := dir * far * out + Vector2(0, 120.0 * q * q)
			var s := (4.0 + 7.0 * fposmod(i * 0.37, 1.0)) * (1.0 - q * 0.6)
			var stretch := 1.0 + 5.0 * pow(1.0 - q, 4.0)
			draw_set_transform(at, dir.angle(), Vector2(stretch, 1.0))
			draw_texture_rect(dot, Rect2(-s, -s, s * 2.0, s * 2.0), false, Color(hot.lerp(col, q), 1.0 - q * q))
		draw_set_transform(Vector2.ZERO)
