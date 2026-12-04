class_name HaulShelf
extends Control
## Version 628 (12-critic review of 609, fix 5: "OPEN ALL ends on a shelf of everything won"):
## after OPEN ALL the chest makes way for a bone cabinet, and every prize flies out of where
## the chest stood onto its shelves, one after another: the coins in a heap with their sum,
## each new look as its picture in its rarity's light, Lucky Starts and free Armory levels
## with their count. (The drop screen fills it from the drops' results: `fill`.)

const GAP := 0.09    # seconds between two prizes leaving the chest
const FLY := 0.42    # each one's flight to its place
const PAD := 16.0
const LIP := 16.0    # the shelf plank's height
const WOOD := Color(0.43, 0.28, 0.15)
const WOOD_DARK := Color(0.12, 0.075, 0.05)
const BONE := Color(0.86, 0.8, 0.66)

var _items: Array = []   # each: {kind, col, n, node: Control, tag: Label, at: Vector2 (its place's middle), landed}
var _from := Vector2.ZERO
var _t := 0.0
var _cell := 96.0
var _rows := 1
var _cols := 4
var _more: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = false
	visible = false
	resized.connect(_place)


## `haul`: [{kind: "coins"|"look"|"lucky"|"armory"|..., n, hero, look, color}], best first.
## `from_global`: where on the screen they fly out from (the chest's mouth).
func fill(haul: Array, from_global: Vector2) -> void:
	clear()
	_from = from_global - global_position
	_t = 0.0
	for e: Dictionary in haul:
		var kind := str(e.get("kind", "coins"))
		var col: Color = e.get("color", Color(1.0, 0.8, 0.3))
		var node: Control
		if kind == "look":
			var pic := TextureRect.new()
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.material = HeroStage._see_through()
			var lk: Array = e.get("look", [])
			if lk.size() >= 2:
				LookShots.want(str(e.get("hero", "")), str(lk[0]), str(lk[1]), func(tex: Texture2D) -> void:
					if is_instance_valid(pic):
						pic.texture = tex)
			node = pic
		elif kind == "armory":
			node = _Arrow.new()
		else:
			var pk: String = {"coins": coins_kind(int(e.get("n", 0))), "lucky": "lucky", "drop": "drop"}.get(kind, "coin")
			node = LookShots.prize_rect(pk, _cell)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.custom_minimum_size = Vector2.ZERO   # (its size is the cell's, set in _place)
		node.visible = false
		node.pivot_offset = Vector2.ZERO
		add_child(node)
		var words := ""
		match kind:
			"coins": words = "+" + Hud.thousands(int(e.get("n", 0)))
			"look": words = ""
			_: words = "x%d" % int(e.get("n", 1)) if int(e.get("n", 1)) > 1 else ""
		var tag: Label = null
		if words != "":
			tag = Hud.label(words, 17, Hud.GOLD if kind == "coins" else col.lightened(0.35))
			tag.autowrap_mode = TextServer.AUTOWRAP_OFF
			Hud.chunky(tag.label_settings)
			tag.visible = false
			add_child(tag)
		_items.append({"kind": kind, "col": col, "node": node, "tag": tag, "at": Vector2.ZERO, "landed": false})
	_more = Hud.label("", 18, BONE)
	_more.autowrap_mode = TextServer.AUTOWRAP_OFF
	_more.visible = false
	add_child(_more)
	visible = true
	_place()
	set_process(true)


## Version 650 (12-critic review of 633, fix 4: "each coin tier its own object"): the coins'
## picture grows with the sum: one coin, a purse, a heap, a heap with gems, a brimming chest.
static func coins_kind(n: int) -> String:
	if n < 80:
		return "coin"
	if n < 200:
		return "purse"
	if n < 600:
		return "coins"
	if n < 1500:
		return "gems"
	return "hoard"


func clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_items.clear()
	_more = null
	visible = false
	set_process(false)


## The cabinet's cells: the biggest pictures that still fit everything on two or three shelves.
func _place() -> void:
	if size.x < 10.0 or _items.is_empty():
		return
	var w := size.x - PAD * 2.0
	var h := size.y - PAD * 2.0
	var n := _items.size()
	_cell = 104.0
	while _cell > 64.0:
		_cols = maxi(1, int(w / (_cell + 10.0)))
		_rows = clampi(int(h / (_cell + LIP + 18.0)), 1, 3)
		if _cols * _rows >= n:
			break
		_cell -= 4.0
	_cols = maxi(1, int(w / (_cell + 10.0)))
	_rows = clampi(int(h / (_cell + LIP + 18.0)), 1, 3)
	var cap := _cols * _rows
	var row_h := h / _rows
	var shown := mini(n, cap if n <= cap else cap - 1)
	for i in n:
		var it: Dictionary = _items[i]
		var node: Control = it.node
		if i >= shown:
			node.visible = false
			if it.tag:
				(it.tag as Label).visible = false
			it.landed = true
			continue
		var r := i / _cols
		var c := i % _cols
		var in_row := mini(_cols, shown - r * _cols)
		var span := in_row * (_cell + 10.0) - 10.0
		var x0 := (size.x - span) * 0.5
		var shelf_y := PAD + row_h * (r + 1) - LIP
		it.at = Vector2(x0 + c * (_cell + 10.0) + _cell * 0.5, shelf_y - _cell * 0.5 + 4.0)
		node.size = Vector2(_cell, _cell)
		node.pivot_offset = node.size * 0.5
		if it.landed:
			node.position = it.at - node.size * 0.5
		if it.tag:
			var tag: Label = it.tag
			tag.size = Vector2(_cell + 10.0, 22)
			tag.position = Vector2(it.at.x - tag.size.x * 0.5, shelf_y + 1.0)
	if n > shown:
		var i := shown
		var r := i / _cols
		var c := i % _cols
		var span := mini(_cols, n - r * _cols) * (_cell + 10.0) - 10.0
		var x0 := (size.x - span) * 0.5
		var shelf_y := PAD + row_h * (r + 1) - LIP
		_more.text = "+%d\nMORE" % (n - shown)
		_more.size = Vector2(_cell, _cell * 0.7)
		_more.position = Vector2(x0 + c * (_cell + 10.0), shelf_y - _cell * 0.75)
		_more.set_meta("at", shown)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var all_in := true
	for i in _items.size():
		var it: Dictionary = _items[i]
		var node: Control = it.node
		var start := GAP * i
		if _t < start or (it.landed and not node.visible):
			all_in = all_in and _t >= start
			continue
		var f := clampf((_t - start) / FLY, 0.0, 1.0)
		node.visible = true
		var g := ease(f, 0.6)
		var p := _from.lerp(it.at, g) - Vector2(0, 150.0 * sin(PI * f))
		var s := lerpf(0.3, 1.0, g)
		if f >= 1.0:
			# Landed: a bounce on the shelf.
			var u := _t - start - FLY
			s = 1.0 + 0.22 * exp(-9.0 * u) * cos(u * 24.0)
			if not it.landed:
				it.landed = true
				Sfx.play("coin" if it.kind == "coins" else "click", 0.4, 0.9 + 0.04 * i)
			if it.tag:
				(it.tag as Label).visible = true
		else:
			all_in = false
		node.position = p - node.size * 0.5
		node.scale = Vector2(s, s)
		node.rotation = (1.0 - g) * 0.9 * (1.0 if i % 2 == 0 else -1.0)
	if _more and _items.size() > 0 and not _more.visible and _t > GAP * float(_more.get_meta("at", 0)) + FLY:
		_more.visible = true
	queue_redraw()
	if all_in and _t > GAP * _items.size() + FLY + 1.5:
		set_process(false)   # (all on their shelves: the cabinet stands still)
		queue_redraw()


func _draw() -> void:
	if _items.is_empty() or size.x < 10.0:
		return
	var box := Rect2(Vector2(4, 0), size - Vector2(8, 0))
	# The cabinet: dark wood, a bone rim, a warm light from above.
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD_DARK
	sb.border_color = BONE.darkened(0.25)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 10
	draw_style_box(sb, box)
	var glow := DropScreen._soft_glow()
	draw_texture_rect(glow, Rect2(Vector2(size.x * 0.5 - size.x * 0.6, -size.y * 0.35), Vector2(size.x * 1.2, size.y * 1.0)), false, Color(1.0, 0.72, 0.4, 0.22))
	# The back boards.
	var boards := 6
	for b in range(1, boards):
		var x := box.position.x + box.size.x * b / boards
		draw_line(Vector2(x, box.position.y + 8), Vector2(x, box.end.y - 8), Color(0, 0, 0, 0.35), 2.0)
	# The shelves, each with its rarity lights under what stands on it.
	var row_h := (size.y - PAD * 2.0) / _rows
	for r in _rows:
		var y := PAD + row_h * (r + 1) - LIP
		for it: Dictionary in _items:
			var node: Control = it.node
			if it.landed and node.visible and absf(it.at.y + _cell * 0.5 - 4.0 - y) < 2.0:
				var c: Color = it.col
				draw_texture_rect(glow, Rect2(it.at - Vector2(_cell, _cell) * 0.62, Vector2(_cell, _cell) * 1.24), false, Color(c, 0.32))
		var plank := Rect2(Vector2(box.position.x + 10, y), Vector2(box.size.x - 20, LIP))
		draw_rect(plank, WOOD)
		draw_rect(Rect2(plank.position, Vector2(plank.size.x, 3)), WOOD.lightened(0.35))
		draw_rect(Rect2(plank.position + Vector2(0, LIP), Vector2(plank.size.x, 7)), Color(0, 0, 0, 0.4))
		for k in [0.12, 0.88]:
			var bx: float = plank.position.x + plank.size.x * k
			draw_colored_polygon(PackedVector2Array([Vector2(bx - 9, y + LIP), Vector2(bx + 9, y + LIP), Vector2(bx, y + LIP + 14)]), BONE.darkened(0.35))
		# (a coloured stud on the lip under each look: its rarity at a glance)
		for it: Dictionary in _items:
			if it.kind == "look" and it.landed and (it.node as Control).visible and absf(it.at.y + _cell * 0.5 - 4.0 - y) < 2.0:
				draw_circle(Vector2(it.at.x, y + LIP * 0.5), 4.5, it.col)
	# Corner skulls on the rim.
	for p in [box.position + Vector2(18, 16), Vector2(box.end.x - 18, box.position.y + 16)]:
		draw_circle(p, 9.0, BONE)
		draw_circle(p + Vector2(-3.2, -0.5), 2.4, WOOD_DARK)
		draw_circle(p + Vector2(3.2, -0.5), 2.4, WOOD_DARK)


## A free Armory level: a gold arrow pointing up.
class _Arrow extends Control:
	func _draw() -> void:
		var p := size * 0.5
		var k := size.x / 80.0
		var gold := Color(1.0, 0.8, 0.3)
		var arrow := PackedVector2Array()
		for v: Vector2 in [Vector2(0, -30), Vector2(26, -2), Vector2(11, -2), Vector2(11, 28), Vector2(-11, 28), Vector2(-11, -2), Vector2(-26, -2)]:
			arrow.append(p + v * k)
		draw_colored_polygon(arrow, gold)
		arrow.append(arrow[0])
		draw_polyline(arrow, Color(0.55, 0.36, 0.08), 3.0)
