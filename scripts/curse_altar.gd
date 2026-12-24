class_name CurseAltar
extends Control
## Version 626 (12-critic review of 609, fix 4: "Curses is a list of cards on the shrine
## backdrop; stage it like the Blood Moon page: an altar of skulls you light"): the head of the
## Curses screen. A stone altar of two steps with a skull for every Curse on it; a Curse that is
## on lights its skull (a candle flame on its crown, its eyes burning red), and the one you
## just turned on flares up. The Heroic skull wears gold, Brittle Bones (the one level-3 Curse)
## has horns. Carved on the altar's face: the Curse Level and the score it multiplies.
## Shows only: the cards under it still switch the Curses.
## BUILD 2026-12-20t (Jesse: "Improve anything and everything that looks cheesy"): it was drawn
## with flat blocks and circles; the altar and its skulls are sculpted pictures now
## (art/ui/places/altar.webp, curse_*.webp, made by tools/blender/menu_art/props.py).

var _skulls: Array = []   # [{id, level, on, locked, gold, flare}]
var _level := 0
var _mult := ""
var _t := 0.0
var _lv: Label
var _sub: Label

const ART := "res://art/ui/places/"
const WIDE := 4.4   # (the altar's picture is 4.4 x 2.2 of its own feet)
const BACK := 1.55   # how high above the picture's foot a skull stands on the back step...
const FRONT := 0.89   # ...and on the front one
const CANDLES := [Vector2(-2.0, 1.36), Vector2(-1.93, 1.56), Vector2(2.0, 1.42), Vector2(1.93, 1.38)]
static var _glow: GradientTexture2D
var _pics := {}   # (held here: a picture nobody holds is gone before it is drawn)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 236)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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


## How many points one of the altar's feet takes, and where its foot's middle stands.
func _fit() -> float:
	return minf(size.x / WIDE, size.y / 2.36)


func _place() -> void:
	if _lv == null:
		return
	var k := _fit()
	var y := size.y - k * 0.69
	_lv.position = Vector2(0, y)
	_lv.size = Vector2(size.x, 36)
	_sub.position = Vector2(0, y + 35)
	_sub.size = Vector2(size.x, 20)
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


## Where each skull stands (the middle of its jaw) and how big its picture is: the back step
## holds the first half, the front step the rest, set between the back ones.
func _spots() -> Array:
	var n := _skulls.size()
	var back := int(ceil(n / 2.0))
	var k := _fit()
	var foot := Vector2(size.x * 0.5, size.y + 0.08 * k)
	var out := []
	for i in n:
		var row_back := i < back
		var j := i if row_back else i - back
		var cnt := back if row_back else n - back
		var x := (j - (cnt - 1) * 0.5) * (3.5 if row_back else 3.3) / maxf(1.0, cnt)
		out.append([foot + Vector2(x, -(BACK if row_back else FRONT)) * k, k * (0.84 if row_back else 0.94)])
	return out


func _draw() -> void:
	if size.x < 10.0:
		return
	var k := _fit()
	var foot := Vector2(size.x * 0.5, size.y + 0.08 * k)
	draw_texture_rect(_pic("altar"), Rect2(foot.x - WIDE * 0.5 * k, size.y - 2.2 * k, WIDE * k, 2.2 * k), false)
	# the carved face glows red as the Curse Level climbs
	if _level > 0:
		var lit := clampf(_level / 8.0, 0.0, 1.0)
		_light(Vector2(foot.x, size.y - 0.36 * k), Vector2(2.6, 0.9) * k, Color(1.0, 0.12, 0.06, 0.16 + 0.3 * lit + 0.04 * sin(_t * 2.4)))
	for i in CANDLES.size():
		var fl := 0.8 + 0.12 * sin(_t * 11.0 + i * 3.0) + 0.08 * sin(_t * 23.0 + i)
		_light(foot + Vector2(CANDLES[i].x, -CANDLES[i].y) * k, Vector2(0.5, 0.5) * k, Color(1.0, 0.5, 0.16, 0.42 * fl))
	var spots := _spots()
	for i in _skulls.size():   # (back step first, so the front skulls stand over them)
		_skull(_skulls[i], spots[i][0], spots[i][1])


func _pic(n: String) -> Texture2D:
	if not _pics.has(n):
		_pics[n] = load(ART + n + ".webp")
	return _pics[n]


## A soft round light, `r` wide and high each way from `at`.
func _light(at: Vector2, r: Vector2, col: Color) -> void:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 64
		_glow.height = 64
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.gradient = Gradient.new()
		_glow.gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		_glow.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
	draw_texture_rect(_glow, Rect2(at - r, r * 2.0), false, col)


func _skull(s: Dictionary, at: Vector2, px: float) -> void:
	var on: bool = s.on
	var fl: float = s.flare
	var kind := "gold" if s.gold else ("horn" if int(s.level) >= 3 else "plain")
	px *= 1.0 + 0.3 * fl * fl
	if on:
		var beat := 0.8 + 0.2 * sin(_t * 4.0 + at.x * 0.1)
		_light(at + Vector2(0, -px * 0.34), Vector2(px, px) * (0.72 + 0.5 * fl), Color(1.0, 0.16, 0.06, minf(1.0, 0.42 * beat + 0.5 * fl)))
	# (asleep in the dark; a Curse not won yet darker still)
	var tone := Color.WHITE if on else (Color(0.36, 0.32, 0.38) if s.locked else Color(0.62, 0.56, 0.6))
	draw_texture_rect(_pic("curse_%s%s" % [kind, "_on" if on else ""]), Rect2(at.x - px * 0.5, at.y - px, px, px), false, tone)
