extends Control
## Version 446 (road to 9.5, rebuild 7, "payout moments after wins"): on the VICTORY screen
## the run's coins were a number in a tile. Now, the moment the COINS tile has counted up, its
## coins burst out of the tile and sweep into your purse (top left), which ticks up as each
## lands, with the clink of the Bone Drop's coin shower. Loaded by path (no class_name: the
## robot's cached project would not know a new class).

var _purse: PanelContainer
var _purse_icon: Control
var _purse_label: Label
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
	_purse.position = Vector2(20, 24)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	_purse.add_child(row)
	_purse_icon = Hud.coin_icon(34)
	_purse_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_purse_icon)
	_purse_label = Hud.label("0", 26, Hud.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_purse_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_purse_label)
	add_child(_purse)
	_purse.visible = false
	visibility_changed.connect(func():
		if is_visible_in_tree():
			Hud.safe_pad(_purse))


## The purse shows `coins` (before this run's), or hides (`coins` < 0).
func reset(coins: int) -> void:
	_flying.clear()
	_purse.visible = coins >= 0
	_shown = maxi(coins, 0)
	_to = _shown
	_purse_label.text = Hud.thousands(_shown)
	queue_redraw()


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
	var n := clampi(amount / 6, 10, 22)
	var left := amount
	_flash = 1.0
	_flash_at = from
	for i in n:
		var share := left if i == n - 1 else amount / n
		left -= share
		# The burst: a fan from straight up to both sides, lifted 70-150 px, then a fall.
		# (leaning left, toward the purse, and kept low so SCORE stays clear)
		var ang := lerpf(-PI * 0.97, -PI * 0.3, (i + randf_range(-0.4, 0.4)) / float(n - 1))
		var peak := from + Vector2(cos(ang) * randf_range(60.0, 150.0), sin(ang) * randf_range(40.0, 85.0))
		# (then v456's road: along the tiles' top edge to the left edge and up into the purse,
		# so no word or digit is covered on the way)
		var y0 := from.y + randf_range(-5, 5)
		var edge := Vector2(size.x * 0.035, y0)
		_flying.append({"a": from, "p": peak, "l": edge, "c": to, "t": -i * 0.03, "dur": 1.25,
			"amt": share, "r": randf_range(14.0, 19.0), "spin": randf_range(4.0, 9.0)})
	_ticks = 0
	Sfx.play("coin", 0.75, 1.0)


## Every coin lands now (the screen is closing or being tapped through).
func land_all() -> void:
	_flying.clear()
	_shown = _to
	_purse_label.text = Hud.thousands(_shown)
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0 or _ring > 0.0:
		_flash = maxf(_flash - delta * 2.2, 0.0)
		_ring = maxf(_ring - delta * 1.8, 0.0)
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
	_purse.pivot_offset = _purse.size * Vector2(0.2, 0.5)
	_purse.scale = Vector2(1.24, 1.24) if not _flying.is_empty() else Vector2(1.4, 1.4)
	create_tween().tween_property(_purse, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ticks += 1
	if _ticks % 2 == 1:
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
	for c: Dictionary in _flying:
		if c.t < 0.0:
			continue
		var f: float = c.t / c.dur
		var p: Vector2
		var sq := 1.0   # the coin's turn (a thin coin is edge-on)
		if f < 0.34:
			# the burst: up to the peak fast, slowing at the top
			var b := f / 0.34
			p = (c.a as Vector2).lerp(c.p, 1.0 - pow(1.0 - b, 2.4))
			sq = absf(cos(c.t * float(c.spin)))
		elif f < 0.55:
			# from the peak down to the tiles' edge line
			var d := ease((f - 0.34) / 0.21, 1.6)
			var lp := Vector2(lerpf((c.p as Vector2).x, (c.l as Vector2).x, 0.25), (c.l as Vector2).y)
			p = (c.p as Vector2).lerp(lp, d)
			sq = absf(cos(c.t * float(c.spin)))
		else:
			# Along the tiles to the edge, then up the edge into the purse (v456).
			var g := ease((f - 0.55) / 0.45, 1.4)
			var l: Vector2 = c.l
			var mid := Vector2(l.x - 12.0, lerpf(l.y, (c.c as Vector2).y, 0.5))
			p = l.lerp(mid, g).lerp(mid.lerp(c.c, g), g)
		var r: float = c.r * (1.0 - 0.35 * maxf(f - 0.8, 0.0) / 0.2)
		if sq < 0.999:
			draw_set_transform(p, 0.0, Vector2(maxf(sq, 0.3), 1.0))
			Hud.draw_coin(self, Vector2.ZERO, r)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			Hud.draw_coin(self, p, r)
