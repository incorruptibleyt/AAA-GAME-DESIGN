class_name ChestCount
extends Control
## Version 688 (12-critic review of 686, fix 1, "payoffs worth the grind"): what the boss's
## chest (boss_chest.gd) held, said over it as it bursts, and its bones flying out.
##
## The common things fold into one quick count: the boss's coins and a common drop's coins
## are one number that ticks up as the coins pour into the coin counter, and the Bone Road's
## bones fly into a little bone tally under it. A rarer drop's rarity stands over the chest
## in its own colour first, with what it gave under it (a new look, a Lucky Start, an Armory
## level, or its coins in the same quick count).

## The chest the words stand over.
var chest: BossChest
var _title: Label        # the drop's rarity ("EPIC"), or nothing
var _line: Label         # the quick count ("+53 COINS") or the prize ("NEW LOOK!")
var _sub: Label          # the rest in small ("+4 BONES")
var _box: VBoxContainer
var _t := 0.0
var _coins := 0
var _bones := 0
var _prize := ""
var _worn := false
var _col := Color(1.0, 0.8, 0.36)
## The bone tally under the coin counter, and the bones flying into it.
var _chip_at := Vector2.ZERO
var _chip_n := 0
var _chip_pop := 0.0
var _flying: Array = []     # {from: Vector2, t: float (negative: not yet out)}
const COUNT_TIME := 0.8
const BONE_FLY := 0.55


## `coins`: every coin in the chest (the boss's and a drop's), `bones` the Bone Road's,
## `drop` what a Bone Drop gave (Drops.open's result, or {}).
func setup(c: BossChest, coins: int, bones: int, drop: Dictionary, chip_at: Vector2) -> void:
	chest = c
	_coins = coins
	_bones = bones
	_chip_at = chip_at
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", -4)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_box)
	var kind := str(drop.get("kind", ""))
	if not drop.is_empty():
		_col = drop.get("color", _col)
		_title = Hud.label(str(drop.get("name", "")), 44, _col.lightened(0.15))
		_title.autowrap_mode = TextServer.AUTOWRAP_OFF
		_box.add_child(_title)
	match kind:
		"look":
			# (v710: the look's own name; the chest sends it onto the hero)
			_prize = "NEW LOOK!"
			var look: Array = drop.get("look", [])
			if look.size() >= 2:
				var id := Game.hero.hero_id if Game.hero and is_instance_valid(Game.hero) else str(drop.get("hero", "knight"))
				_prize = HeroStyle.item_label(id, str(look[0]), str(look[1])).to_upper()
				_worn = bool(drop.get("worn", false))
		"lucky":
			_prize = "LUCKY START!"
		"armory":
			_prize = "FREE ARMORY LEVEL!"
	_line = Hud.label("", 34 if _prize == "" else 32, Hud.GOLD if _prize == "" else Color(1.0, 0.95, 0.85))
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_box.add_child(_line)
	_sub = Hud.label("", 26, Color(0.98, 0.94, 0.86))
	_sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	_box.add_child(_sub)
	_box.pivot_offset = Vector2(0, 0)
	_box.scale = Vector2.ONE * 0.2
	_fill(0.0)
	for i in mini(_bones, 6):
		_flying.append({"t": -0.22 - 0.07 * i})


## The words, `k` of the way through the count.
func _fill(k: float) -> void:
	var c := roundi(_coins * k)
	if _prize != "":
		_line.text = _prize
		var bits := []
		if _worn and chest and is_instance_valid(chest) and chest.look_done:
			bits.append("WORN NOW")
		if _coins > 0:
			bits.append("+%s coins" % Hud.thousands(c))
		if _bones > 0:
			bits.append("+%d bones" % _bones)
		_sub.text = "  ·  ".join(bits)
	else:
		_line.text = "+%s COINS" % Hud.thousands(c) if _coins > 0 else ""
		_sub.text = "+%d BONES" % _bones if _bones > 0 else ""
	_sub.visible = _sub.text != ""
	_line.visible = _line.text != ""


func _process(delta: float) -> void:
	var rd := delta / maxf(Engine.time_scale, 0.05)
	_t += rd
	var cam := get_viewport().get_camera_3d()
	# The words stand over the chest, popping up as it bursts.
	var pop := clampf(_t / 0.22, 0.0, 1.0)
	var s := lerpf(0.3, 1.0, ease(pop, 0.4)) + 0.12 * sin(clampf(_t / 0.35, 0.0, 1.0) * PI)
	_box.scale = Vector2(s, s)
	_box.modulate.a = pop
	_fill(ease(clampf(_t / COUNT_TIME, 0.0, 1.0), 0.5))
	_box.size = _box.get_combined_minimum_size()
	_box.pivot_offset = _box.size * Vector2(0.5, 0.0)
	var vs := get_viewport_rect().size
	if cam and chest and is_instance_valid(chest) and not cam.is_position_behind(chest.top):
		# Under the chest, on the open floor: over it the words met the hero's head and the
		# line the hero says as they cheer.
		var at := cam.unproject_position(chest.global_position + Vector3(0, 0, 0.55)) + Vector2(0, 6)
		at.x = clampf(at.x, _box.size.x * 0.5 + 36.0, maxf(_box.size.x * 0.5 + 36.0, vs.x - _box.size.x * 0.5 - 36.0))
		at.y = minf(at.y, vs.y - _box.size.y - 60.0)
		_box.position = at - _box.pivot_offset
		# The bones leave from the chest's lid.
		for b: Dictionary in _flying:
			if not b.has("from"):
				b.from = cam.unproject_position(chest.top + Vector3.UP * 0.2)
	for b: Dictionary in _flying:
		var was: float = b.t
		b.t = was + rd
		if was < BONE_FLY and b.t >= BONE_FLY:
			_chip_n = mini(_chip_n + maxi(1, ceili(float(_bones) / float(mini(_bones, 6)))), _bones)
			_chip_pop = 1.0
			Sfx.play("pickup", 0.35, 1.3)
	if not _flying.is_empty() and _flying.all(func(b): return b.t >= BONE_FLY):
		_chip_n = _bones
	_chip_pop = move_toward(_chip_pop, 0.0, rd * 4.0)
	queue_redraw()


var _plate: StyleBoxFlat


func _draw() -> void:
	# A soft dark plate behind the words: on the pale floors (the Tidecaller's teal, the
	# Glowcap's moss) the gold words with their ink edge were thin.
	if _box and _box.modulate.a > 0.01 and _box.size.x > 1.0:
		if _plate == null:
			_plate = StyleBoxFlat.new()
			_plate.set_corner_radius_all(26)
			_plate.shadow_size = 18
			_plate.anti_aliasing_size = 2.0
		var a := _box.modulate.a
		_plate.bg_color = Color(Hud.INK, 0.58 * a)
		_plate.shadow_color = Color(Hud.INK, 0.32 * a)
		var s := _box.scale
		var tl := _box.position + _box.pivot_offset - _box.pivot_offset * s
		draw_style_box(_plate, Rect2(tl, _box.size * s).grow_individual(22.0 * s.x, 6.0 * s.y, 22.0 * s.x, 8.0 * s.y))
	if _bones <= 0 or _flying.is_empty() or (_flying[0] as Dictionary).t < 0.0:
		return
	# The bone tally under the coin counter.
	var font: Font = Hud.UI_FONT
	var sc := 1.0 + 0.3 * _chip_pop
	var at := _chip_at + Vector2(14, 14)
	draw_set_transform(at, 0.0, Vector2(sc, sc))
	_bone(Vector2.ZERO, 26.0, -0.5)
	var txt := "+%d" % _chip_n
	draw_string_outline(font, Vector2(20, 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Hud.INK)
	draw_string(font, Vector2(20, 9), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.98, 0.94, 0.84))
	draw_set_transform(Vector2.ZERO)
	# Bones in flight: up out of the chest, then a swoop into the tally.
	for i in _flying.size():
		var b: Dictionary = _flying[i]
		var t: float = b.t
		if t < 0.0 or t >= BONE_FLY or not b.has("from"):
			continue
		var k := t / BONE_FLY
		var from: Vector2 = b.from
		var mid := from.lerp(at, 0.3) + Vector2(0, -90)
		var p := from.lerp(mid, k).lerp(mid.lerp(at, k), k)
		_bone(p, lerpf(30.0, 22.0, k), k * 9.0 + float(i))


## A chunky cartoon bone: a shaft with two knobs at each end, an ink edge.
func _bone(c: Vector2, length: float, turn: float) -> void:
	var d := Vector2.from_angle(turn)
	var n := d.orthogonal()
	var h := length * 0.5
	var r := length * 0.17
	for pass_i in 2:
		var col := Hud.INK if pass_i == 0 else Color(0.97, 0.93, 0.82)
		var grow := 3.0 if pass_i == 0 else 0.0
		draw_line(c - d * h * 0.7, c + d * h * 0.7, col, r * 1.3 + grow * 2.0)
		for e in [-1.0, 1.0]:
			for s in [-1.0, 1.0]:
				draw_circle(c + d * h * 0.72 * e + n * r * 0.75 * s, r + grow, col)
