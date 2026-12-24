class_name PlateBox
extends StyleBox
## The face of the game's buttons (Dec 24 2026, Jesse: "Improve anything and everything that looks
## cheesey"): an iron tray, a thin gold bead and a slab of enamel in the button's colour, where a
## flat coloured block with a shine was. Drawn from a sculpted picture cut in nine
## (tools/blender/menu_art/button.py): `plate` is all of it, `plate_paint` the enamel in greys.

const PX := 3.5         # pixels of the picture to a point
const CORNER := 30.0    # a corner, in points
const FULL := 72.0      # a button this high shows its tray at full size; a lower one a smaller tray
const SIDE := 4.0       # the picture's room round the tray (its shadow)
const TOP := 2.5
const FOOT := 7.5
const LIFT := 1.16      # (the enamel's grey is about this much under white)

@export var bg_color := Color.WHITE
@export var border_color := Color.BLACK   # (as the flat boxes had: some screens set it)
@export var down := false
@export var off := false

static var _all: Texture2D   # (held: a picture nobody holds draws as a white box)
static var _paint: Texture2D


static func make(face: Color, edge: Color) -> PlateBox:
	var b := PlateBox.new()
	b.bg_color = face
	b.border_color = edge
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 4
	b.content_margin_bottom = 8
	return b


## The same button held down: the slab sinks into the tray and darkens.
func pressed_one() -> PlateBox:
	var b := make(bg_color, border_color)
	b.down = true
	b.content_margin_top = 7
	b.content_margin_bottom = 5
	return b


## Room under the button's word for a second line `room` high (0: none).
func second_line(room: float) -> void:
	content_margin_bottom = maxf(room, 8.0) - (3.0 if down else 0.0)


func off_one() -> PlateBox:
	var b := make(bg_color, border_color)
	b.off = true
	return b


func _draw(item: RID, r: Rect2) -> void:
	if _all == null:
		_all = load("res://art/ui/places/plate.webp")
		_paint = load("res://art/ui/places/plate_paint.webp")
	var k := minf(1.0, minf(r.size.y / FULL, r.size.x / 64.0))
	var box := Rect2(r.position - Vector2(SIDE, TOP) * k, r.size + Vector2(SIDE * 2.0, TOP + FOOT) * k)
	_nine(item, _all, box, k, Color(0.82, 0.82, 0.86) if off else Color.WHITE)
	var face := bg_color
	if off:
		face = face.lerp(Color(0.33, 0.33, 0.38), 0.72)
	if down:
		face = face.darkened(0.22)
	var c := Color(face.r * LIFT, face.g * LIFT, face.b * LIFT, face.a)
	_nine(item, _paint, box, k, c)


static func _nine(item: RID, t: Texture2D, r: Rect2, k: float, tint: Color) -> void:
	var sz := t.get_size()
	var s := CORNER * PX
	var d := CORNER * k
	var sx := [0.0, s, sz.x - s, sz.x]
	var sy := [0.0, s, sz.y - s, sz.y]
	var dx := [r.position.x, r.position.x + d, r.end.x - d, r.end.x]
	var dy := [r.position.y, r.position.y + d, r.end.y - d, r.end.y]
	var id := t.get_rid()
	for i in 3:
		for j in 3:
			if dx[i + 1] - dx[i] < 0.1 or dy[j + 1] - dy[j] < 0.1:
				continue
			RenderingServer.canvas_item_add_texture_rect_region(item, Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j]), id,
				Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), tint)
