class_name LoadScreen
extends CanvasLayer
## First 30 seconds polish (Dec 16 2026): the launch screen. Before, a new install or an update
## showed plain black for 8-12 s (the Fold 8.5 s, a Nokia G310 12.4 s), because the "Waking the
## dead..." bar only appeared after the first, longest loading step; most new installs in the
## reports sent "opened" and nothing after it. Now the game puts this up on its very first
## frame, in the same place and colours as the phone's launch picture (boot_splash.png), so the
## logo never leaves the screen: the logo with a warm glow, embers rising, a chain of links that
## light up as loading goes, and a tip. The game fades it into the title (see finish()).
## Between loading steps the frame can stand still for a moment; everything here reads as a
## finished picture even then.

const BG := Color(0.094, 0.063, 0.149)   # Android's launch screen (export_presets.cfg)
const GOLD := Color(1.0, 0.74, 0.36)
const EMBER := Color(1.0, 0.55, 0.2)
const LINKS := 9
## Where the logo sits: the middle of the screen, 78% of its width (as in boot_splash.png).
const LOGO_W := 0.78
const LOGO_Y := 0.44
const TIPS := [
	"Every kill grows your chain. Keep it alive.",
	"Flick to dash through shots.",
	"Lift your finger to shoot.",
	"Bosses guard every floor. Watch for their warnings.",
	"Blessings change how you fight. Pick the ones you like.",
	"Gold coins buy upgrades that last between runs.",
]

## The one put up at launch (Warmup carries on with it rather than making its own).
static var current: LoadScreen

var _root: Control
var _logo: TextureRect
var _glow: TextureRect
var _chain: _Chain
var _tip: Label
var _word: Label
var _embers: CPUParticles2D
var _done := 0.0
var _t := 0.0
var _tip_at := 0
var _always := false
var _words := "Waking the dead"


## `always`: show from the first frame (the launch one). A later loading shows only if it
## takes long enough to notice (as the old bar did).
## `words`: the line under the chain ("Waking the dead" at launch).
func _init(always := false, words := "Waking the dead") -> void:
	_always = always
	_words = words
	layer = 11   # above the HUD's black fade, below the opening animation
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = always
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	# A dark edge all round, so the middle reads lit by the logo's glow.
	var vig := TextureRect.new()
	vig.texture = _radial(Color(0, 0, 0, 0), Color(0.02, 0.01, 0.04, 0.85), 0.25)
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vig)
	_glow = TextureRect.new()
	_glow.texture = _radial(Color(1.0, 0.5, 0.18, 0.42), Color(1.0, 0.4, 0.1, 0.0), 0.0)
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_glow)
	_embers = CPUParticles2D.new()
	_embers.amount = 26
	_embers.lifetime = 3.2
	_embers.preprocess = 3.0
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.direction = Vector2(0, -1)
	_embers.spread = 18.0
	_embers.gravity = Vector2(0, -12)
	_embers.initial_velocity_min = 30.0
	_embers.initial_velocity_max = 70.0
	_embers.scale_amount_min = 2.0
	_embers.scale_amount_max = 4.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(EMBER, 0.0))
	ramp.add_point(0.2, Color(1.0, 0.7, 0.3, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(EMBER, 0.0))
	_embers.color_ramp = ramp
	_root.add_child(_embers)
	_logo = TextureRect.new()
	_logo.texture = Hud.LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_logo)
	_chain = _Chain.new()
	_chain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_chain)
	_word = _label(words + "...", 26, Color(0.95, 0.9, 0.82, 0.9))
	_root.add_child(_word)
	_tip = _label("", 22, Color(0.88, 0.84, 0.92, 0.85))
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_tip)
	_tip_at = randi() % TIPS.size()
	_tip.text = TIPS[_tip_at]
	_root.resized.connect(_place)


func _enter_tree() -> void:
	if _always and current == null:
		current = self
	_place.call_deferred()
	_place()


func _exit_tree() -> void:
	if current == self:
		current = null


## Dec 17 (Jesse's Fold recordings: the launch logo sat still, then jumped down and changed
## size when this screen took over): the phone's launch picture (boot_splash.png, 720 x 1600) is
## drawn by Android to COVER the screen, so on a squarer screen (the Fold's inner one) it is
## cropped top and bottom and the logo sits higher and bigger. The logo, its glow, the chain
## and the words are now laid out on the launch picture's own 540 x 1200 page and mapped onto
## the screen the same way, so they land exactly where the launch picture had them on any
## shape. (The launch picture itself is this screen's first frame: tools/lab splash shot.)
const PAGE := Vector2(540, 1200)

func _place() -> void:
	var s := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(540, 960)
	var f := maxf(s.x / PAGE.x, s.y / PAGE.y)
	var o := s * 0.5 - PAGE * 0.5 * f
	var w := PAGE.x * LOGO_W * f
	var h := w * float(Hud.LOGO.get_height()) / float(Hud.LOGO.get_width())
	var c := o + Vector2(PAGE.x * 0.5, PAGE.y * LOGO_Y) * f
	_logo.position = c - Vector2(w, h) * 0.5
	_logo.size = Vector2(w, h)
	var gw := w * 1.5
	_glow.position = c - Vector2(gw, gw * 0.8) * 0.5
	_glow.size = Vector2(gw, gw * 0.8)
	_embers.position = Vector2(s.x * 0.5, s.y * 0.8)
	_embers.emission_rect_extents = Vector2(s.x * 0.45, s.y * 0.12)
	var cw := PAGE.x * 0.62 * f
	_chain.position = Vector2(s.x * 0.5 - cw * 0.5, c.y + h * 0.5 + 70.0 * f)
	_chain.size = Vector2(cw, 40.0 * f)
	_word.position = Vector2(0, _chain.position.y + 52.0 * f)
	_word.size = Vector2(s.x, 36.0 * f)
	_word.add_theme_font_size_override("font_size", roundi(26.0 * f))
	_tip.position = Vector2(s.x * 0.12, s.y * 0.86)
	_tip.size = Vector2(s.x * 0.76, 70)


func _process(delta: float) -> void:
	_t += delta
	_chain.lit = move_toward(_chain.lit, _done, delta * 1.5)
	_chain.t = _t
	_chain.queue_redraw()
	_glow.modulate.a = 0.85 + 0.15 * sin(_t * 2.4)
	_word.text = _words + ".".repeat(1 + int(_t * 2.5) % 3)
	if int(_t / 3.2) != int((_t - delta) / 3.2):
		_tip_at = (_tip_at + 1) % TIPS.size()
		_tip.text = TIPS[_tip_at]


## How far loading has got (0-1), and how long it has taken (a short one stays hidden).
func progress(done: float, ms: int) -> void:
	_done = clampf(done, 0.0, 1.0)
	if ms > 400:
		_root.visible = true
	if _done >= 1.0:
		_chain.lit = 1.0


## Fades in over `seconds` (from a screen the player was looking at, not from black).
func appear(seconds := 0.18) -> void:
	_root.visible = true
	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_root, "modulate:a", 1.0, seconds)
	await tw.finished


## Fades out over `seconds` (as the title fades in under it) and goes. Dec 17: given the
## title's logo (`onto`), this logo glides up onto it while the rest fades, so the player sees
## one logo move into place, not two crossfading in different spots.
func finish(seconds := 0.45, onto: Control = null) -> void:
	if current == self:
		current = null
	if not _root.visible:
		queue_free()
		return
	_chain.lit = 1.0
	if onto != null and is_instance_valid(onto):
		await get_tree().process_frame   # (the title lays itself out first)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if onto != null and is_instance_valid(onto) and onto.is_visible_in_tree():
		var r := onto.get_global_rect()
		var keep_a := onto.modulate.a
		onto.modulate.a = 0.0   # (ours lands on it, then it takes over without a seam)
		tw.set_parallel(true)
		for n in _root.get_children():
			if n != _logo and n is CanvasItem:
				tw.tween_property(n, "modulate:a", 0.0, seconds).set_ease(Tween.EASE_IN)
		tw.tween_property(_logo, "position", r.position, seconds * 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_logo, "size", r.size, seconds * 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.set_parallel(false)
		tw.tween_callback(func():
			if is_instance_valid(onto):
				onto.modulate.a = keep_a)
		tw.tween_callback(queue_free)
		return
	tw.tween_property(_root, "modulate:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


static func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Hud.UI_FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _radial(inner: Color, outer: Color, from: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_offset(0, from)
	g.set_color(1, outer)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## A row of iron chain links that catch fire one by one as loading goes, the next one
## breathing while it waits.
class _Chain extends Control:
	var lit := 0.0
	var t := 0.0

	func _draw() -> void:
		var n := LINKS
		var step := size.x / n
		var cy := size.y * 0.5
		var rx := step * 0.62
		var ry := size.y * 0.32
		for i in n:
			var cx := step * (i + 0.5)
			var on := clampf(lit * n - i, 0.0, 1.0)
			var upright := i % 2 == 1   # every other link turned, as a real chain
			var r := Vector2(rx * (0.42 if upright else 1.0), ry * (1.25 if upright else 1.0))
			var iron := Color(0.32, 0.28, 0.36)
			var col := iron.lerp(LoadScreen.GOLD, on)
			if on <= 0.0 and i == int(lit * n):
				col = iron.lerp(LoadScreen.GOLD, 0.25 + 0.2 * sin(t * 6.0))
			if on > 0.0:
				_ellipse(Vector2(cx, cy), r * 1.25, Color(LoadScreen.EMBER, 0.22 * on), 9.0)
			_ellipse(Vector2(cx, cy + 2), r, Color(0.03, 0.02, 0.05, 0.9), 7.0)
			_ellipse(Vector2(cx, cy), r, col, 4.5)

	func _ellipse(c: Vector2, r: Vector2, col: Color, w: float) -> void:
		var pts := PackedVector2Array()
		for k in 25:
			var a := TAU * k / 24.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_polyline(pts, col, w, true)
