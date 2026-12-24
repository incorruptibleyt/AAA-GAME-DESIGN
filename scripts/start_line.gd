class_name StartLine
extends Control
## Version 627 (12-critic review of 609, fix 4: "the Crypt Race lobby is two small cards and a
## VS; stage it like the Blood Moon page: a start line with the rival"): the race as a place.
## A crypt track runs away up the screen between torch-lit walls to the boss's gate, where the
## race is won; across the near end, a chequered start line; on it, your hero in the left lane
## and the rival in the right, a dark shape until the race finds who it is.
## `me` and `them` are the two heroes' pictures (RaceScreen.open_lobby fills them).

var me: TextureRect
var them: TextureRect
var _q: Label
var _vs: Label
var _gate: Label
var _you: Label
var _rival: Label
var _hall: PlacePic
var _shade: Array[TextureRect] = []

## BUILD 2026-12-20t (Jesse: "Improve anything and everything that looks cheesy"): the track was
## drawn with flat shapes; it is a sculpted hall now (art/ui/places/race_hall.webp): a vaulted
## crypt lit by torches, the boss behind the gate at its far end, a chain across the start and
## a round stand for each racer. Where the two stands' tops are in that picture:
const STANDS := [Vector2(0.283, 0.862), Vector2(0.717, 0.862)]


func _init(you_col: Color, rival_col: Color) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (it takes the room the lobby leaves: a short track on a 3:4 phone, a long one on a tall one)
	custom_minimum_size = Vector2(0, 176)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	_hall = PlacePic.new("race_hall", Vector2(0.5, 0.94), 16.0)
	_hall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_hall)
	_gate = Hud.label("FIRST BOSS KILL WINS", 15, Color(1.0, 0.86, 0.72))
	_gate.label_settings.outline_size = 7
	_gate.label_settings.outline_color = Color(0.1, 0.03, 0.03, 0.9)
	_gate.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_gate)
	var soft := GradientTexture2D.new()   # (each racer's shadow on the stone)
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	soft.gradient.colors = PackedColorArray([Color(0.02, 0.01, 0.02, 0.8), Color(0.02, 0.01, 0.02, 0.55), Color(0.02, 0.01, 0.02, 0.0)])
	for i in 2:
		var sh := _pic()
		sh.texture = soft
		sh.stretch_mode = TextureRect.STRETCH_SCALE
		_shade.append(sh)
	me = _pic()
	them = _pic()
	_q = Hud.label("?", 60, Color(1.0, 0.45, 0.4))
	Hud.chunky(_q.label_settings)
	_q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_q)
	_vs = Hud.label("VS", 40, Color(1.0, 0.86, 0.5))
	Hud.chunky(_vs.label_settings)
	add_child(_vs)
	_you = RaceScreen._pill("YOU", you_col, 18)
	add_child(_you)
	_rival = RaceScreen._pill("RIVAL", rival_col, 18)
	add_child(_rival)
	resized.connect(_place)


func _pic() -> TextureRect:
	var p := TextureRect.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(p)
	return p


func _ready() -> void:
	_place()


func _place() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0:
		return
	# (a wide, low box, an open Fold: the hall keeps to the middle, as wide as its shape lets it)
	var hw := minf(w, h * 1.75)
	_hall.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hall.position = Vector2((w - hw) * 0.5, 0)
	_hall.size = Vector2(hw, h)
	# (the pictures are 460 x 512, the feet's middle a little above their lower edge)
	var tall := minf(hw * 0.52, h * 0.6)
	var pic := tall * 460.0 / 512.0
	for i in 2:
		var p: TextureRect = [me, them][i]
		p.size = Vector2(pic, tall)
		p.position = _hall.position + _hall.spot(STANDS[i]) + Vector2(-pic * 0.5, -tall * 0.955)
		_shade[i].size = Vector2(pic * 0.8, pic * 0.24)
		_shade[i].position = _hall.position + _hall.spot(STANDS[i]) - _shade[i].size * 0.5
	_q.position = them.position + Vector2(0, tall * 0.1)
	_q.size = Vector2(pic, tall * 0.56)
	_vs.position = Vector2(w * 0.5 - 40, me.position.y + tall * 0.36)
	_vs.size = Vector2(80, 44)
	_gate.position = Vector2(0, 6)
	_gate.size = Vector2(w, 20)
	_you.position = Vector2(me.position.x + pic * 0.5 - 28, me.position.y - 4)
	_rival.position = Vector2(them.position.x + pic * 0.5 - 38, them.position.y - 4)
