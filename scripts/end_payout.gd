extends Control
## Version 446 (road to 9.5, rebuild 7, "payout moments after wins"): on the VICTORY screen
## the run's coins were a number in a tile. Now, the moment the COINS tile has counted up, its
## coins burst out of the tile and sweep into your purse (top left), which ticks up as each
## lands, with the clink of the Bone Drop's coin shower. Loaded by path (no class_name: the
## robot's cached project would not know a new class).

var _purse: PanelContainer
var _purse_icon: Control
var _purse_label: Label
var _bone_row: HBoxContainer
var _bone_icon: Control
var _bone_label: Label
var _bones_flying: Array = []
var _bones_shown := 0
var _bones_to := 0
var _flying: Array = []
var _shown := 0
var _to := 0
var _ticks := 0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse = PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.08, 0.06, 0.1, 0.92)
	psb.border_color = Color(0.85, 0.62, 0.2, 0.7)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(30)
	psb.content_margin_left = 12
	psb.content_margin_right = 18
	psb.content_margin_top = 6
	psb.content_margin_bottom = 6
	_purse.add_theme_stylebox_override("panel", psb)
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# v495 (review of 489, fix 6, "a clean payout"): the purse sits top RIGHT, so the coins climb
	# the empty right edge straight into it and never cross the hero, the laurels or VICTORY.
	_purse.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_purse.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_purse.offset_right = -20
	_purse.offset_top = 24
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 2)
	_purse.add_child(col)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)
	_purse_icon = Hud.coin_icon(34)
	_purse_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_purse_icon)
	_purse_label = Hud.label("0", 26, Hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_purse_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_purse_label)
	# (and the run's bones fly into a line of their own under the coins)
	_bone_row = HBoxContainer.new()
	_bone_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bone_row.alignment = BoxContainer.ALIGNMENT_END
	_bone_row.add_theme_constant_override("separation", 8)
	_bone_icon = _BoneIcon.new()
	_bone_icon.custom_minimum_size = Vector2(34, 26)
	_bone_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bone_row.add_child(_bone_icon)
	_bone_label = Hud.label("0", 22, Color(0.95, 0.92, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
	_bone_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bone_row.add_child(_bone_label)
	_bone_row.visible = false
	col.add_child(_bone_row)
	add_child(_purse)
	_purse.visible = false
	visibility_changed.connect(func():
		if is_visible_in_tree():
			Hud.safe_pad(_purse))


## The purse shows `coins` (before this run's), or hides (`coins` < 0).
func reset(coins: int) -> void:
	_flying.clear()
	_bones_flying.clear()
	_bone_row.visible = false
	_purse.visible = coins >= 0
	_shown = maxi(coins, 0)
	_to = _shown
	_purse_label.text = Hud.thousands(_shown)
	queue_redraw()


## The purse's left edge on the screen at rest, not in a landing coin's bounce (INF when it
## doesn't show).
func purse_left() -> float:
	return global_position.x + _purse.position.x if _purse.visible else INF


## `amount` coins burst out of `from` (a point on screen) and fly into the purse.
## Version 479 (review of 469, fix 10): they burst first. A gold flash at the tile and the
## coins spray out in a low fan, hang for a beat, then sweep along the edge into the purse, which
## punches on every landing and rings gold on the last one (`all_landed` lets the hero cheer).
signal all_landed

var _flash := 0.0        # the tile's flash, 1 down to 0
var _flash_at := Vector2.ZERO
var _ring := 0.0         # the purse's ring on the last landing, 1 down to 0


func pay(from: Vector2, amount: int) -> void:
	if amount <= 0 or not _purse.visible:
		return
	from -= global_position
	_to = _shown + amount
	var to := _purse_icon.global_position + _purse_icon.size * 0.5 - global_position
	# v495 (fix 6): one coin for every coin won (up to 120, then each is worth a few), in a
	# stream, and the purse ticks up by each one as it lands.
	var n := clampi(amount, 1, 120)
	var left := amount
	_flash = 1.0
	_flash_at = from
	# v485 (review of 479, fix 8, "payout through open space"): the coins no longer cross the
	# line under the hero or hug the left edge. They burst out of the tile's right side, sweep
	# up the open column right of the hero in a fan, then across the top into the purse, each
	# with a short trail so the arc reads in a still.
	var w := size.x
	var h := size.y
	# (out of the tile's right side, along the empty gutter at the screen's right edge, then
	# straight up into the purse above it)
	# v517 (review of 509, fix 9, "the coin rope crosses the text"): the coins leave UNDER
	# the tiles, run along under the row to the screen's edge, and only then climb the edge
	# to the purse, so the rope never crosses "has fallen" or the BONES tile. (`from` is the
	# COINS tile's lower edge.)
	var lane := w - 18.0
	var gap := 1.1 / float(n)
	for i in n:
		var share := left if i == n - 1 else amount / n
		left -= share
		var turn := Vector2(lane + randf_range(-4, 4), from.y + randf_range(-3, 3))
		var c1 := Vector2(lane + randf_range(-4, 4), from.y - h * 0.08)
		var c2 := Vector2(lane + randf_range(-5, 5), to.y + h * 0.1)
		_flying.append({"a": from, "w": turn, "p": c1, "l": c2, "c": to, "t": -i * gap, "dur": 1.15,
			"amt": share, "r": randf_range(11.0, 14.0), "spin": randf_range(4.0, 9.0)})
	_ticks = 0
	Sfx.play("coin", 0.75, 1.0)


## Build 979: the purse shows `coins`, spent or won on another screen since (928 stayed up
## after most of it went in the Armory).
func settle(coins: int) -> void:
	if not _purse.visible:
		return
	_to = maxi(coins, 0)
	land_all()


## Every coin lands now (the screen is closing or being tapped through).
func land_all() -> void:
	_flying.clear()
	_shown = _to
	_purse_label.text = Hud.thousands(_shown)
	_bones_flying.clear()
	_bones_shown = _bones_to
	_bone_label.text = Hud.thousands(_bones_shown)
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0 or _ring > 0.0:
		_flash = maxf(_flash - delta * 2.2, 0.0)
		_ring = maxf(_ring - delta * 1.8, 0.0)
		queue_redraw()
	if not _bones_flying.is_empty():
		for i in range(_bones_flying.size() - 1, -1, -1):
			var b: Dictionary = _bones_flying[i]
			b.t += delta
			if b.t >= b.dur:
				_bones_flying.remove_at(i)
				_land_bone()
		queue_redraw()
	if _flying.is_empty():
		return
	for i in range(_flying.size() - 1, -1, -1):
		var c: Dictionary = _flying[i]
		c.t += delta
		if c.t >= c.dur:
			_flying.remove_at(i)
			_land(int(c.amt))
	queue_redraw()


func _land(amt: int) -> void:
	_shown = mini(_shown + amt, _to)
	if _flying.is_empty():
		_shown = _to
	_purse_label.text = Hud.thousands(_shown)
	_purse.pivot_offset = _purse.size * Vector2(0.8, 0.3)
	_purse.scale = Vector2(1.12, 1.12) if not _flying.is_empty() else Vector2(1.35, 1.35)
	create_tween().tween_property(_purse, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ticks += 1
	if _ticks % 4 == 1:
		if Sfx.has("chest_tick"):
			Sfx.play("chest_tick", 0.45, 1.0 + 0.03 * _ticks)
		else:
			Sfx.play("coin", 0.25, 1.4 + 0.03 * _ticks)
	if _flying.is_empty():
		_ring = 1.0
		all_landed.emit()
		if Game.vibration:
			Input.vibrate_handheld(20)


func _draw() -> void:
	if _flash > 0.0:
		# a gold flash where the coins leave the tile
		var k := 1.0 - _flash
		draw_circle(_flash_at, 18.0 + 60.0 * k, Color(1.0, 0.84, 0.3, 0.45 * _flash))
		draw_arc(_flash_at, 24.0 + 90.0 * k, 0.0, TAU, 48, Color(1.0, 0.9, 0.5, 0.9 * _flash), 5.0 * _flash + 1.0)
	if _ring > 0.0:
		var pc := _purse_icon.global_position + _purse_icon.size * 0.5 - global_position
		var k2 := 1.0 - _ring
		draw_arc(pc, 22.0 + 70.0 * k2, 0.0, TAU, 48, Color(1.0, 0.86, 0.35, 0.9 * _ring), 6.0 * _ring + 1.0)
	for b: Dictionary in _bones_flying:
		if b.t < 0.0:
			continue
		var bf: float = b.t / b.dur
		var bp: Vector2 = (b.a as Vector2).bezier_interpolate(b.p, b.l, b.c, ease(bf, -1.5))
		_BoneIcon.draw_bone(self, bp, 30.0, b.t * float(b.spin))
	for c: Dictionary in _flying:
		if c.t < 0.0:
			continue
		var f: float = c.t / c.dur
		var e := ease(f, -1.5)   # (a quick burst, a glide over the top, a quick drop in)
		var p: Vector2 = _arc(c, e)
		var sq := absf(cos(c.t * float(c.spin))) if f < 0.75 else 1.0   # (a turning coin is edge-on)
		# the trail: two fading coins behind it on the same arc
		for j in [2, 1]:
			var te := maxf(e - 0.035 * j, 0.0)
			draw_circle(_arc(c, te), float(c.r) * (0.5 + 0.15 * (2 - j)), Color(1.0, 0.84, 0.3, 0.22 + 0.18 * (2 - j)))
		var r: float = c.r * (1.0 - 0.35 * maxf(f - 0.8, 0.0) / 0.2)
		if sq < 0.999:
			draw_set_transform(p, 0.0, Vector2(maxf(sq, 0.3), 1.0))
			Hud.draw_coin(self, Vector2.ZERO, r)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			Hud.draw_coin(self, p, r)


## Where a coin is on its arc at `e` (0-1): tile, the open column right of the hero, the top, the purse.
func _arc(c: Dictionary, e: float) -> Vector2:
	if c.has("w"):
		# (v517: straight along under the tiles to the edge first, then up the edge)
		const RUN := 0.3
		if e < RUN:
			return (c.a as Vector2).lerp(c.w, e / RUN)
		return (c.w as Vector2).bezier_interpolate(c.p, c.l, c.c, (e - RUN) / (1.0 - RUN))
	return (c.a as Vector2).bezier_interpolate(c.p, c.l, c.c, e)


## v495 (review of 489, fix 6, "bones get a beat too"): the run's bones fly out of the BONES
## tile up the same gutter into the bone line under the purse, which counts up as they land.
func pay_bones(from: Vector2, amount: int, before: int) -> void:
	if amount <= 0 or not _purse.visible:
		return
	_bone_row.visible = true
	_bones_shown = maxi(before, 0)
	_bones_to = _bones_shown + amount
	_bone_label.text = Hud.thousands(_bones_shown)
	from -= global_position
	await get_tree().process_frame   # (the bone line has its place once it is shown)
	var to := _bone_icon.global_position + _bone_icon.size * 0.5 - global_position
	var lane := size.x - 18.0   # (v517: up the very edge, clear of the tiles and the words)
	var n := clampi(amount, 1, 24)
	for i in n:
		_bones_flying.append({"a": from, "p": Vector2(lane, from.y), "l": Vector2(lane, to.y + size.y * 0.08), "c": to,
			"t": -i * 0.07, "dur": 0.9, "spin": randf_range(5.0, 10.0)})
	_bone_step = maxi(1, amount / n)


var _bone_step := 1

func _land_bone() -> void:
	_bones_shown = _bones_to if _bones_flying.is_empty() else mini(_bones_shown + _bone_step, _bones_to)
	_bone_label.text = Hud.thousands(_bones_shown)
	_bone_row.pivot_offset = _bone_row.size * Vector2(0.8, 0.5)
	_bone_row.scale = Vector2(1.18, 1.18)
	create_tween().tween_property(_bone_row, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if Sfx.has("chest_tick"):
		Sfx.play("chest_tick", 0.3, 0.8)


## A little bone, drawn (the purse's bone line and the bones in flight).
class _BoneIcon extends Control:
	func _draw() -> void:
		draw_bone(self, size * 0.5, size.x, 0.35)

	static func draw_bone(c: CanvasItem, at: Vector2, length: float, turn: float) -> void:
		var d := Vector2.from_angle(turn) * length * 0.32
		var n := d.orthogonal().normalized() * length * 0.11
		var ink := Color(0.12, 0.08, 0.05)
		var bone := Color(0.97, 0.93, 0.8)
		for pass_i in 2:
			var grow := 3.0 if pass_i == 0 else 0.0
			var col := ink if pass_i == 0 else bone
			c.draw_line(at - d, at + d, col, length * 0.16 + grow * 2.0)
			for e in [-1.0, 1.0]:
				for side in [-1.0, 1.0]:
					c.draw_circle(at + d * e + n * side, length * 0.12 + grow, col)
