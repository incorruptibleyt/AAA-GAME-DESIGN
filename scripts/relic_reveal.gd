class_name RelicReveal
extends ColorRect
## Build 962: the moment a finished run wins a relic (relics.gd). Its dark shape shakes over the
## end screen, bursts into light, and there it is, with its name in gold and one big button that
## takes it straight into the next run.

signal chosen(go: bool)     # the big button (true), or LATER

const TAP_AFTER := 1.5      # seconds before a tap counts (a thumb already on its way to TRY AGAIN)
const BURST := 0.85

var _rays: FormReveal.Rays
var _sparks: FormReveal.Sparks
var _pic: TextureRect
var _stamp: Label
var _name: Label
var _text: Label
var _strip: Label
var _go: Button
var _later: Button
var _note: Label
var _words: VBoxContainer
var _words_size := Vector2.ZERO
var _white: ColorRect
var _age := 0.0
var _tw: Tween


func _init() -> void:
	name = "RelicReveal"
	color = Color(0.03, 0.012, 0.05, 0.96)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_rays = FormReveal.Rays.new()
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rays)
	_pic = TextureRect.new()
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_pic)
	_sparks = FormReveal.Sparks.new()
	_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sparks)
	_words = VBoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 7)
	add_child(_words)
	_words.minimum_size_changed.connect(func(): _words.set_deferred("size", _words_size))   # (as in form_reveal.gd)
	_stamp = Hud.label("NEW RELIC", 28, Color(1.0, 0.62, 0.22))
	_stamp.autowrap_mode = TextServer.AUTOWRAP_OFF
	_words.add_child(_stamp)
	_name = Hud.label("", 52, Hud.GOLD)
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_words.add_child(_name)
	_text = Hud.label("", 23, Color(0.95, 0.93, 1.0))
	_words.add_child(_text)
	_strip = Hud.label("", 18, Color(0.12, 0.07, 0.02))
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
	_go = Hud.button("TRY IT NOW", 30, Color(0.18, 0.5, 0.2), Color(0.75, 1.0, 0.55))
	_go.custom_minimum_size = Vector2(320, 84)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_go.pressed.connect(func(): _choose(true))
	_words.add_child(_go)
	_later = Hud.button("LATER", 20)
	_later.custom_minimum_size = Vector2(170, 56)
	_later.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_later.pressed.connect(func(): _choose(false))
	_words.add_child(_later)
	_note = Hud.label("", 16, Color(0.72, 0.7, 0.8))
	_words.add_child(_note)
	_white = ColorRect.new()
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.color = Color(1, 1, 1, 0)
	add_child(_white)
	resized.connect(_lay)


## `r` is the relic (Relics.LIST), `n` how many are won now, `again` whether the big button starts
## the next run with it (else it only puts the relic in the bag).
func open_for(r: Dictionary, n: int, again: bool, note := "") -> void:
	var col: Color = r.col
	_rays.col = col
	_sparks.col = col.lightened(0.3)
	_pic.texture = Relics.picture(r.id)
	_name.text = str(r.title).to_upper()
	_text.text = Relics.words(r) + "!"
	var all := Relics.LIST.size()
	_strip.text = "ALL %d RELICS WON!" % all if n >= all else "RELIC %d OF %d  ·  FIGHTS BESIDE YOU" % [n, all]
	_go.text = "TRY IT NOW" if again else "TAKE IT"
	_later.visible = again
	_note.text = note
	_note.visible = note != ""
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
	if wide:
		p = minf(room.x * 0.44, room.y * 0.9)
		_pic.position = from + Vector2((room.x * 0.5 - p) * 0.5, (room.y - p) * 0.5)
		_words.position = from + Vector2(room.x * 0.5, 0)
		_words_size = Vector2(room.x * 0.5, room.y)
	else:
		var need := 420.0
		p = minf(room.x * 0.84, room.y - need)
		var top := maxf(0.0, (room.y - p - need) * 0.45)
		_pic.position = from + Vector2((room.x - p) * 0.5, top)
		_words.position = from + Vector2(0, top + p)
		_words_size = Vector2(room.x, need)
	_text.custom_minimum_size.x = _words_size.x
	_note.custom_minimum_size.x = _words_size.x
	_words.size = _words_size
	_pic.size = Vector2(p, p)
	_pic.pivot_offset = _pic.size * 0.5
	var fs := 52
	var font: Font = _name.label_settings.font if _name.label_settings.font else ThemeDB.fallback_font
	while fs > 26 and font.get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs * 0.4 > _words_size.x:
		fs -= 2
	_name.label_settings.font_size = fs
	var mid := _pic.position + _pic.size * 0.5
	_rays.position = mid
	_rays.reach = size.length() * 0.75
	_sparks.position = mid


func _play() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	for c: CanvasItem in [_stamp, _name, _text, _strip, _go, _later, _note]:
		c.modulate = Color(1, 1, 1, 0)
	_rays.modulate = Color(1, 1, 1, 0)
	_rays.scale = Vector2.ONE * 0.4
	_sparks.t = -1.0
	_pic.modulate = Color(0.02, 0.01, 0.03, 0.0)
	_pic.scale = Vector2.ONE * 0.7
	Sfx.play("chest_rattle", 0.9, 0.9)
	_tw = create_tween()
	_tw.set_ignore_time_scale(true)
	_tw.set_parallel()
	_tw.tween_property(_pic, "modulate:a", 1.0, 0.2)
	_tw.tween_property(_rays, "modulate:a", 0.55, BURST)
	_tw.tween_property(_pic, "scale", Vector2.ONE * 0.86, BURST).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func():
		_pic.modulate = Color.WHITE
		_pic.rotation = 0.0
		_sparks.t = 0.0
		Sfx.play("boom", 0.8, 0.9)
		Sfx.play("chest_snap", 0.9)
		Game.buzz(60)).set_delay(BURST)
	_tw.tween_property(_white, "color:a", 0.0, 0.26).from(0.75 * Game.flash_scale).set_delay(BURST)
	_tw.tween_property(_pic, "scale", Vector2.ONE, 0.34).from(Vector2.ONE * 1.35).set_delay(BURST).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_rays, "scale", Vector2.ONE, 0.3).set_delay(BURST).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_rays, "modulate:a", 1.0, 0.2).set_delay(BURST)
	_name.pivot_offset = Vector2(_words_size.x * 0.5, 34)
	_name.scale = Vector2.ONE * 1.6
	_tw.tween_property(_stamp, "modulate:a", 1.0, 0.12).set_delay(BURST + 0.1)
	_tw.tween_property(_name, "modulate:a", 1.0, 0.1).set_delay(BURST + 0.18)
	_tw.tween_property(_name, "scale", Vector2.ONE, 0.24).set_delay(BURST + 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(Sfx.play.bind("shimmer", 0.9, 0.9)).set_delay(BURST + 0.2)
	_tw.tween_property(_text, "modulate:a", 1.0, 0.16).set_delay(BURST + 0.34)
	_tw.tween_property(_strip, "modulate:a", 1.0, 0.12).set_delay(BURST + 0.46)
	for b: CanvasItem in [_go, _later, _note]:
		_tw.tween_property(b, "modulate:a", 1.0, 0.18).set_delay(TAP_AFTER)


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_rays.rotation += delta * 0.16
	if _age < BURST:   # the shape shakes harder and harder
		var k := _age / BURST
		_pic.rotation = sin(_age * 46.0) * 0.07 * k * k
	elif _age > TAP_AFTER:
		_pic.scale = Vector2.ONE * (1.0 + 0.014 * sin((_age - TAP_AFTER) * 2.2))
		_go.modulate = Color.WHITE.lerp(Color(1.18, 1.18, 1.05), 0.5 + 0.5 * sin((_age - TAP_AFTER) * 4.0))
	if _sparks.t >= 0.0 and _sparks.t < FormReveal.Sparks.LIFE:
		_sparks.t += delta
		_sparks.queue_redraw()


func _choose(go: bool) -> void:
	if not visible or _age < TAP_AFTER:
		return
	Sfx.play("click")
	close()
	chosen.emit(go)


## The phone's Back button: LATER.
func back() -> void:
	_choose(false)


func close() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	visible = false
	_pic.texture = null
