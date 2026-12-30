class_name EdgeMarkers
extends Control
## Small red arrows on the screen edge pointing at undead and warning markers that are
## just off-screen, so the closer camera never hides an attack that is on its way.

const MARGIN := 24.0   # (v558: was 30; the arrows sit on the true edge)
const RED := Color(1.0, 0.18, 0.32)


## (repair 19i, seat 78: off-screen arrows take the colour-blind danger colour too)
static func _red() -> Color:
	return ShotLook.danger_col() if Game.colorblind else RED


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Each arrow is two entries: where it sits on the margin, and the way it points.
var _arrows := PackedVector2Array()
var _counts := PackedInt32Array()   # how many things each arrow stands for
## (985: the fifth is Hunter's Week's prey, in gold: it is something to catch, not a danger)
const PREY := 4
const GOLD := Color(1.0, 0.78, 0.2)
var _sum: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _dir: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _count: Array[int] = [0, 0, 0, 0, 0]
var _gold := -1   # (which arrow is the gold one)
var _near: Array[float] = [INF, INF, INF, INF, INF]   # (v558: how far the nearest one on each side is)


## 0 left, 1 top, 2 right, 3 bottom: the edge a point on the margin sits on.
static func _side_of(at: Vector2, inner: Rect2) -> int:
	var dl := absf(at.x - inner.position.x)
	var dr := absf(at.x - inner.end.x)
	var dt := absf(at.y - inner.position.y)
	var db := absf(at.y - inner.end.y)
	var m := minf(minf(dl, dr), minf(dt, db))
	return 0 if m == dl else (2 if m == dr else (1 if m == dt else 3))
var _had_arrows := false
var _buttons := Rect2()
var _chip := Rect2()   # (v610: the chain plate, which arrows step round)
var _boxes: Array[Rect2] = []   # (v694: every HUD box showing, which arrows step under)


func _process(_delta: float) -> void:
	# Version 147: the arrows are worked out here into one reused list, and the screen is
	# only redrawn while there are arrows (or to clear the last ones), not every frame.
	_arrows.clear()
	_counts.clear()
	_gold = -1
	for i in 5:
		_sum[i] = Vector2.ZERO
		_dir[i] = Vector2.ZERO
		_count[i] = 0
		_near[i] = INF
	if Game.state == Game.State.PLAYING:
		_find_arrows()
		if _count[PREY] > 0:
			# (beside a red one on the same spot, never over it)
			for i in 4:
				if _count[i] > 0 and _sum[i].distance_to(_sum[PREY]) < 46.0:
					var along := Vector2(0, 1) if i == 0 or i == 2 else Vector2(1, 0)
					var to_mid := get_viewport_rect().size * 0.5 - _sum[i]
					_sum[PREY] = _sum[i] + along * 46.0 * (1.0 if along.dot(to_mid) >= 0.0 else -1.0)
		for i in 5:
			if _count[i] > 0:
				if i == PREY:
					_gold = _counts.size()
				_arrows.append(_sum[i])
				_arrows.append(_dir[i].normalized() if _dir[i].length() > 0.01 else Vector2.UP)
				_counts.append(_count[i])
	var has := not _arrows.is_empty()
	if has or _had_arrows:
		queue_redraw()
	_had_arrows = has


func _add_point(cam: Camera3D, p: Vector3, view: Vector2, mid: Vector2, inner: Rect2, slot := -1) -> void:
	if cam.is_position_behind(p):
		return
	var s := cam.unproject_position(p)
	# (Version 431, re-review of v428 fix 2: one under the top bar or the boss bar counts as
	# off the screen too, it can't be seen there)
	if Rect2(Vector2(0.0, inner.position.y - MARGIN), view - Vector2(0.0, inner.position.y - MARGIN)).has_point(s):
		return
	# Walk from the screen middle towards the point and stop at the margin.
	var d := (s - mid)
	var k := minf(absf((inner.size.x / 2.0) / d.x) if d.x != 0.0 else INF,
			absf((inner.size.y / 2.0) / d.y) if d.y != 0.0 else INF)
	var at := mid + d * k
	# (never under DASH or the special: slid along the edge to clear them)
	if _buttons.size != Vector2.ZERO and _buttons.grow(18.0).has_point(at):
		if absf(at.y - inner.end.y) < 1.0:
			at.x = _buttons.position.x - 24.0
		else:
			at.y = _buttons.position.y - 24.0
	# Version 544 (review of 539, fix 2: "five arrows in one frame, three stacked on one
	# side"): one arrow per side of the screen, with a count when it stands for more than one.
	# Version 558 (review of 552, fix 4: "the arrows average their targets, so they land on
	# scenery pointing at nothing"): it points at the nearest one, from the edge itself.
	var side := _side_of(at, inner)
	var to := slot if slot >= 0 else side
	_count[to] += 1
	var far := p.distance_squared_to(Game.hero.global_position) if Game.hero != null and is_instance_valid(Game.hero) else d.length_squared()
	if far < _near[to]:
		_near[to] = far
		match side:
			0: at.x = inner.position.x
			1: at.y = inner.position.y
			2: at.x = inner.end.x
			3: at.y = inner.end.y
		# Version 610 (review of 609: an arrow and its pips sat on "CHAIN BROKEN x3.0"): an
		# arrow that would land on the chain plate steps along the edge to clear it, pips too.
		if _chip.size != Vector2.ZERO and _chip.grow(30.0).has_point(at):
			if side == 1 or side == 3:
				at.x = _chip.position.x - 32.0 if at.x < _chip.get_center().x else _chip.end.x + 32.0
				at.x = clampf(at.x, inner.position.x, inner.end.x)
			else:
				at.y = _chip.end.y + 32.0
		# Version 694 (12-critic review of 686, fix 2; critic F: "an off-screen enemy arrow sits
		# on the coin counter; arrows jam against the pause button"): an arrow on any box of the
		# HUD steps down the edge, under it.
		for _pass in 3:
			var moved := false
			for r: Rect2 in _boxes:
				if r.grow(20.0).has_point(at):
					if side == 1 or side == 3:
						# along the top or bottom edge: beside the box, on the side with room
						var right := at.x >= r.get_center().x or r.position.x - 26.0 < inner.position.x
						at.x = clampf(r.end.x + 26.0 if right else r.position.x - 26.0, inner.position.x, inner.end.x)
					else:
						at.y = clampf(r.end.y + 26.0, inner.position.y, inner.end.y)   # (down the side, under it)
					moved = true
			if not moved:
				break
		_sum[to] = at
		_dir[to] = d.normalized()


func _find_arrows() -> void:
	var cam := Game._camera
	if cam == null or Room.current == null:
		return
	var view := get_viewport_rect().size
	# Version 166 (Tweaks report #8): the arrows stay clear of a camera hole or rounded corners.
	var s := Hud.safe_margins(get_viewport())   # left, top, right, bottom (0 off phones)
	var inner := Rect2(Vector2(MARGIN + s.x, MARGIN + s.y),
			view - Vector2(MARGIN * 2.0 + s.x + s.z, MARGIN * 2.0 + s.y + s.w))
	# Version 423 (re-review of v420, fix 2): under the top bar and the boss bar, not over
	# the room number ("F3 Room" had an arrow on it).
	# (v497, review of 489 fix 8: a clear gap under the top bar, so an arrow pointing up never
	# sits jammed against the combo plate)
	var top := maxf(inner.position.y, Game.hud.arrow_top() if Game.hud else 0.0)   # (v579: right under the bar, was under the wave-call lane)
	inner = Rect2(inner.position.x, top, inner.size.x, maxf(40.0, inner.end.y - top))
	_buttons = Game.hud.button_rect() if Game.hud else Rect2()
	_chip = Game.hud.chip_rect() if Game.hud else Rect2()
	_boxes = Game.hud.hud_boxes(true) if Game.hud else ([] as Array[Rect2])
	var mid := inner.get_center()
	for a: Actor in Actor.all:
		if a.team == Actor.Team.UNDEAD and not a.dead:
			# Version 527 (review of 519, fix 3): no arrow for a skeleton whose body can be
			# seen. Its feet under the top bar put an arrow on its own face; now its head
			# counts too.
			var head := a.global_position + Vector3.UP * 1.7
			if not cam.is_position_behind(head):
				var hs := cam.unproject_position(head)
				if Rect2(Vector2(0.0, inner.position.y - MARGIN), view - Vector2(0.0, inner.position.y - MARGIN)).has_point(hs):
					continue
			_add_point(cam, a.global_position, view, mid, inner, PREY if a is Jackalope else -1)
	for t: Telegraph in Telegraph.active:
		if is_instance_valid(t):
			_add_point(cam, t.global_position, view, mid, inner)


func _draw() -> void:
	# Version 147 (accessibility review item 3): bigger arrows (about 1.6x) with a white edge,
	# so they read on any floor and not only by their red colour.
	for i in range(0, _arrows.size(), 2):
		var at := _arrows[i]
		var n := _arrows[i + 1]
		var side := Vector2(-n.y, n.x)
		var tip := at + n * 16.0
		var tri := PackedVector2Array([tip, at - n * 13.0 + side * 16.0, at - n * 13.0 - side * 16.0])
		draw_colored_polygon(tri, GOLD if i / 2 == _gold else _red())
		tri.append(tip)
		draw_polyline(tri, Color(0.1, 0, 0.03), 6.0)
		draw_polyline(tri, Color.WHITE, 3.0)
		var k: int = _counts[i / 2] if i / 2 < _counts.size() else 1
		if k > 1:
			# (v544: the count sits just inside the arrow, toward the middle of the screen)
			# Version 600 (12-critic review of 598, fix 2: "the x3 badge under the x1.4 chain meter
			# reads as a second multiplier, and under the coins as a coin bonus"): no number at
			# all. One small pip per skeleton behind the arrow's base, in a row across it (up to
			# five), so a count reads as "how many", never as a multiplier or a score.
			# Version 615 (review of 609, fix 2: "edge-arrow pips read as an 8 or a colon"): more
			# arrows instead, one smaller chevron behind the arrow for each extra (up to three),
			# so a count reads as "more coming", never as a number or a colon.
			for j in mini(k - 1, 3):
				var back := at - n * (24.0 + 11.0 * j)
				var w := 13.0 - 1.5 * j
				var chev := PackedVector2Array([back - n * 2.0 + side * w, back + n * 8.0, back - n * 2.0 - side * w])
				draw_polyline(chev, Color(0.1, 0, 0.03), 8.0, true)
				draw_polyline(chev, _red().lerp(Color.WHITE, 0.25), 4.0, true)
