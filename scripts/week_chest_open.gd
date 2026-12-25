class_name WeekChestOpen
extends ColorRect
## Round-2 Archero 2 review fix 3 (Dec 10 2026, "the Week Chest's payoff is a thin banner in the
## middle of a run"): a full Week Chest opens on the Daily screen. The week's discs, the chest
## shaking on a plinth of light, a flash and a fountain of coins, then what it held (the week's
## look since round-4 fix 2, the coins and a Bone Drop) and a button that opens the Bone Drop.
## The coins and the drop are in the save already (WeekChest.claim, as the run began): this
## only shows them, so closing the app halfway loses nothing.

signal open_drop

const GOLD := Color(1.0, 0.8, 0.3)
const CHEST := 190.0
## Coins in the fountain.
const COINS := 26
const BURST_TIME := 1.5

var _stage: Control
var _chest: TextureRect
var _flash: ColorRect
var _gains: Control
var _buttons: Control
var _coins: Array = []   # [direction, speed, size, spin]
var _burst_t := -1.0
var _shake_t := -1.0
var _rays_a := 0.0
var _turn := 0.0


func _init(coins: int, cfg: ConfigFile, week := "") -> void:
	color = Color(0.02, 0.01, 0.04, 0.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	Hud.full(self)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(col)
	col.offset_left = 24
	col.offset_right = -24
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	add_child(col)
	col.add_child(Hud.label("WEEK CHEST", 46, GOLD))
	var past := week != "" and week != WeekChest.monday()
	col.add_child(Hud.label("Five Dailies %s. It's open!" % ("last week" if past else "this week"), 19, Color(0.95, 0.9, 0.82)))
	var strip := WeekChest.Strip.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.show_week(cfg, week)   # (hard-pass fix 2: the week that filled it, not the new one)
	var srow := HBoxContainer.new()
	srow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	srow.add_child(strip)
	col.add_child(srow)
	# The chest stands in its own square: rays turn behind it, coins fly out of it.
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.custom_minimum_size = Vector2(0, CHEST + 70.0)
	_stage.draw.connect(_draw_stage)
	col.add_child(_stage)
	_chest = LookShots.prize_rect("drop", CHEST)
	_chest.size = Vector2(CHEST, CHEST)
	_chest.pivot_offset = Vector2(CHEST, CHEST) * 0.5
	_stage.add_child(_chest)
	_stage.resized.connect(func() -> void:
		_chest.position = Vector2((_stage.size.x - CHEST) * 0.5, (_stage.size.y - CHEST) * 0.5))
	# What it held, faded in after the burst.
	var gains := VBoxContainer.new()
	gains.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gains.add_theme_constant_override("separation", 4)
	# Round-4 review fix 2: the week's look first, the biggest thing in it (WeekChest.look).
	var lk := WeekChest.reveal_look(cfg)
	if lk.size() == 2:
		var who := Heroes.selected(cfg)
		var lrow := HBoxContainer.new()
		lrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lrow.alignment = BoxContainer.ALIGNMENT_CENTER
		lrow.add_theme_constant_override("separation", 10)
		var pic := TextureRect.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.custom_minimum_size = Vector2(76, 76)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.material = HeroStage._see_through()
		LookShots.want(who, str(lk[0]), str(lk[1]), func(t: Texture2D) -> void:
			if is_instance_valid(pic):
				pic.texture = t)
		lrow.add_child(pic)
		var lcol := VBoxContainer.new()
		lcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lcol.alignment = BoxContainer.ALIGNMENT_CENTER
		lcol.add_theme_constant_override("separation", 0)
		lcol.add_child(_one_line(Hud.label("NEW LOOK", 20, Color(0.75, 1.0, 0.85), HORIZONTAL_ALIGNMENT_LEFT)))
		lcol.add_child(_one_line(Hud.label(WeekChest.look_name(who, lk), 32, GOLD, HORIZONTAL_ALIGNMENT_LEFT)))
		lrow.add_child(lcol)
		gains.add_child(lrow)
	var crow := HBoxContainer.new()
	crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 8)
	crow.add_child(Hud.coin_icon(34))
	crow.add_child(_one_line(Hud.label("+%s coins" % Hud.thousands(coins), 32, GOLD)))
	gains.add_child(crow)
	var drow := HBoxContainer.new()
	drow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drow.alignment = BoxContainer.ALIGNMENT_CENTER
	drow.add_theme_constant_override("separation", 8)
	drow.add_child(LookShots.prize_rect("drop", 40))
	drow.add_child(_one_line(Hud.label("+1 Bone Drop", 26, Color(1.0, 0.93, 0.8))))
	gains.add_child(drow)
	gains.modulate.a = 0.0
	col.add_child(gains)
	_gains = gains
	var bcol := VBoxContainer.new()
	bcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bcol.add_theme_constant_override("separation", 8)
	var open := Hud.button("OPEN THE BONE DROP", 24, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	open.custom_minimum_size = Vector2(340, 80)
	open.pressed.connect(func() -> void:
		Sfx.play("click")
		_close()
		open_drop.emit())
	var later := Hud.button("LATER", 20, Color(0.1, 0.09, 0.12, 0.95), Color(0.55, 0.5, 0.45))
	later.custom_minimum_size = Vector2(200, 60)
	later.pressed.connect(func() -> void:
		Sfx.play("click")
		_close())
	for b: Button in [open, later]:
		b.disabled = true   # (until they can be seen: a tap while the chest shook closed the lot)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(b)
		bcol.add_child(row)
	bcol.add_child(Hud.label(WeekChest.new_week_text() + ".", 15, Color(0.75, 0.72, 0.8)))
	bcol.modulate.a = 0.0
	col.add_child(bcol)
	_buttons = bcol
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1.0, 0.95, 0.8, 0.0)
	Hud.full(_flash)
	add_child(_flash)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in COINS:
		var a := -PI * 0.5 + rng.randf_range(-1.15, 1.15)
		_coins.append([Vector2(cos(a), sin(a)), rng.randf_range(330.0, 620.0), rng.randf_range(9.0, 15.0), rng.randf_range(-1.0, 1.0)])


func _ready() -> void:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	tw.tween_property(self, "color:a", 0.95, 0.25)
	tw.tween_interval(0.25)
	# It shakes, harder and harder...
	tw.tween_callback(func() -> void:
		Sfx.play("chest_rattle" if Sfx.has("chest_rattle") else "clink", 0.9)
		_shake_t = 0.0)
	tw.tween_interval(0.9)
	# ...and bursts: a flash, the lid's snap, coins everywhere.
	tw.tween_callback(func() -> void:
		_shake_t = -1.0
		_chest.rotation = 0.0
		_burst_t = 0.0
		Sfx.play("chest_snap" if Sfx.has("chest_snap") else "crack", 1.0)
		Sfx.play("chest_coins", 0.9)
		if Game.vibration:
			Input.vibrate_handheld(60))
	tw.tween_property(_flash, "color:a", 0.75, 0.06)
	tw.parallel().tween_property(_chest, "scale", Vector2.ONE * 1.22, 0.08)
	tw.tween_property(_flash, "color:a", 0.0, 0.35)
	tw.parallel().tween_property(_chest, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_rays_a", 1.0, 0.4)
	tw.tween_callback(func() -> void: Sfx.play("upgrade", 0.8))
	tw.tween_property(_gains, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func() -> void:
		for b in _buttons.find_children("*", "Button", true, false):
			(b as Button).disabled = false)
	tw.tween_property(_buttons, "modulate:a", 1.0, 0.3)


func _process(delta: float) -> void:
	_turn += delta * 0.35
	if _shake_t >= 0.0:
		_shake_t += delta
		var k := clampf(_shake_t / 0.9, 0.0, 1.0)
		_chest.rotation = sin(_shake_t * (22.0 + 18.0 * k)) * (0.04 + 0.12 * k)
		_chest.scale = Vector2.ONE * (1.0 + 0.06 * k)
	if _burst_t >= 0.0:
		_burst_t += delta
		if _burst_t > BURST_TIME:
			_burst_t = -2.0   # (done: the coins have gone)
	_stage.queue_redraw()


func _draw_stage() -> void:
	var c := _stage.size * 0.5
	if _rays_a > 0.0:
		# Slow-turning gold rays and a warm glow behind the open chest.
		for i in 12:
			var a := _turn + TAU * i / 12.0
			var r := CHEST * 0.95
			var p := PackedVector2Array([c, c + Vector2(cos(a - 0.11), sin(a - 0.11)) * r, c + Vector2(cos(a + 0.11), sin(a + 0.11)) * r])
			_stage.draw_colored_polygon(p, Color(1.0, 0.82, 0.35, 0.16 * _rays_a))
		for k in 4:
			_stage.draw_circle(c, CHEST * (0.62 - 0.12 * k), Color(1.0, 0.75, 0.3, 0.06 * _rays_a))
	if _burst_t > 0.0:
		var t := _burst_t
		var fade := clampf(1.0 - (t - BURST_TIME * 0.6) / (BURST_TIME * 0.4), 0.0, 1.0)
		for co: Array in _coins:
			var d: Vector2 = co[0]
			var p: Vector2 = c + Vector2(0, -CHEST * 0.12) + d * float(co[1]) * t + Vector2(0, 900.0) * t * t * 0.5
			var s: float = float(co[2]) * (0.75 + 0.25 * absf(sin(t * 9.0 * float(co[3]) + float(co[3]))))
			_coin(p, s, fade)


func _coin(p: Vector2, r: float, a: float) -> void:
	_stage.draw_circle(p, r, Color(0.18, 0.1, 0.02, a))
	_stage.draw_circle(p, r * 0.84, Color(0.85, 0.52, 0.08, a))
	_stage.draw_circle(p + Vector2(0, -r * 0.08), r * 0.66, Color(1.0, 0.82, 0.3, a))
	_stage.draw_arc(p, r * 0.6, PI * 1.05, PI * 1.6, 8, Color(1, 1, 0.9, 0.85 * a), maxf(1.0, r * 0.14), true)


static func _one_line(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _close() -> void:
	for b in _buttons.find_children("*", "Button", true, false):
		(b as Button).disabled = true   # (once: it fades for a moment)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)
