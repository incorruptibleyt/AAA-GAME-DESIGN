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
func pay(from: Vector2, amount: int) -> void:
	if amount <= 0 or not _purse.visible:
		return
	from -= global_position
	_to = _shown + amount
	var to := _purse_icon.global_position + _purse_icon.size * 0.5 - global_position
	var n := clampi(amount / 8, 6, 16)
	var left := amount
	for i in n:
		var share := left if i == n - 1 else amount / n
		left -= share
		# (v456, review of 446 fix 10: a stream along the tiles' top edge to the screen's left
		# edge, then up the edge into the purse, so no word or digit is covered on the way;
		# they flew straight across "has fallen" and the COINS digits)
		var y0 := from.y + randf_range(-5, 5)
		var edge := Vector2(size.x * 0.035, y0)
		_flying.append({"a": Vector2(from.x + randf_range(-30, 30), y0), "l": edge, "c": to, "t": -i * 0.045, "dur": 0.85,
			"amt": share, "r": randf_range(13.0, 17.0)})
	_ticks = 0
	Sfx.play("coin", 0.6, 1.1)


## Every coin lands now (the screen is closing or being tapped through).
func land_all() -> void:
	_flying.clear()
	_shown = _to
	_purse_label.text = Hud.thousands(_shown)
	queue_redraw()


func _process(delta: float) -> void:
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
	_purse.scale = Vector2(1.14, 1.14)
	create_tween().tween_property(_purse, "scale", Vector2.ONE, 0.12)
	_ticks += 1
	if _ticks % 2 == 1:
		if Sfx.has("chest_tick"):
			Sfx.play("chest_tick", 0.45, 1.0 + 0.03 * _ticks)
		else:
			Sfx.play("coin", 0.25, 1.4 + 0.03 * _ticks)
	if _flying.is_empty() and Game.vibration:
		Input.vibrate_handheld(20)


func _draw() -> void:
	for c: Dictionary in _flying:
		if c.t < 0.0:
			continue
		var f: float = c.t / c.dur
		# Along the tiles to the edge, then up the edge into the purse (v456).
		var p: Vector2
		if f < 0.35:
			p = (c.a as Vector2).lerp(c.l, ease(f / 0.35, 0.6))
		else:
			var g := ease((f - 0.35) / 0.65, 1.4)
			var l: Vector2 = c.l
			var mid := Vector2(l.x - 12.0, lerpf(l.y, (c.c as Vector2).y, 0.5))
			p = l.lerp(mid, g).lerp(mid.lerp(c.c, g), g)
		var r: float = c.r * (1.0 - 0.35 * maxf(f - 0.6, 0.0) / 0.4)
		Hud.draw_coin(self, p, r)
