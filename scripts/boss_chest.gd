class_name BossChest
extends Node3D
## Version 688 (12-critic review of 686, fix 1, "payoffs worth the grind": "the win payout is a
## stats sheet; the hero just stands, no chest, no burst"): the beaten boss leaves a chest.
##
## Out of the boss's last blast the Bone Drop's reliquary arcs down onto the floor in front of
## the hero, in the fight camera. When the win paid a Bone Drop it is opened right here: the
## chest shakes while its light climbs the rarities (grey, green, blue, purple, gold) up to
## what's inside, the hero strikes it, the chains snap, the lid flies back and the rarity's
## colour floods the room. Its coins and bones then fly out into the counters
## (chest_count.gd). A win without a drop still leaves the chest with the boss's coins and the
## Bone Road's bones in it, opened at once.
##
## It is the Bone Drop screen's own reliquary (reliquary.gd), built in its little world as
## always and then moved into the room; its own picture is never drawn.

## The arc out of the blast down to the floor (real seconds).
const FLY := 0.5
## The chest starts to shake this long after it lands...
const SHAKE_AT := FLY + 0.12
## ...and its light climbs one rarity every STEP.
const STEP := 0.22
## The hero's swing, from the wind-up to the blow that bursts it.
const SWING := 0.18
const SIZE := 1.05

## What's inside: a Bone Drop's rarity (Drops.TIERS), or -1 for coins and bones alone.
var tier := -1
## The rarity's colour (a plain chest is gold).
var col := Color(1.0, 0.8, 0.36)
## True once the lid has blown open.
var is_open := false
## Where the chest stands, and how far up its top is (for the coins and the words over it).
var top := Vector3.ZERO

var _rel: Reliquary
var _t := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _shown := 0
var _landed := false
var _struck := false
var _rattled := false
var _flood: OmniLight3D
var _flood_e := 0.0
var _glow: MeshInstance3D
var _glow_mat: StandardMaterial3D
var _glow_k := 0.0

## Version 710 (12-critic review of 708, fix 1, "payoffs you can see": "the room chest says EPIC
## NEW LOOK! on a plate but never shows the look"; "the look flies onto the hero, who poses in
## the room wearing it"): a look won from the chest rises out of it as a ball of its rarity's
## light, arcs over to the hero and bursts on them, and the hero is wearing it (Hero.wear_now).
## The hero dressed in it (HeroStyle.styled), and its slot. Empty: no look to give.
var look_def := {}
var look_slot := ""
## True once the look has landed on the hero (or there was none to give).
var look_done := false
## When the ball leaves the chest, after the lid bursts, and how long it flies (real seconds).
const LOOK_AFTER := 0.32
const LOOK_FLY := 0.6
var _orb: Node3D
var _orb_mat: StandardMaterial3D
var _orb_from := Vector3.ZERO
var _orb_trail := 0.0
var _worn_at := -1.0


## Where the chest lands: beside the hero, a little toward the camera, on the side nearer
## the room's middle (left first: its coins then fly up to the counter without crossing the
## hero); else behind or in front, whichever is open floor first. In front it would hide the
## hero's legs.
static func drop_spot(hero_pos: Vector3) -> Vector3:
	var room := Room.current
	var side := 1.0 if hero_pos.x < -1.0 else -1.0
	var tries := [Vector3(1.65 * side, 0, 0.3), Vector3(-1.65 * side, 0, 0.3), Vector3(1.7 * side, 0, -0.5),
			Vector3(-1.7 * side, 0, -0.5), Vector3(0, 0, -1.7), Vector3(0, 0, 1.6), Vector3(1.2 * side, 0, 1.1)]
	for d: Vector3 in tries:
		var p: Vector3 = hero_pos + d
		p.y = 0.0
		if room == null or room.is_walkable(p, 0.75):
			return p
	return Vector3(hero_pos.x, 0.0, hero_pos.z + 1.1)


## A chest flying from `from` (the boss's last blast) to `to`, holding a drop of `rarity`
## (-1: none).
static func spawn(parent: Node, from: Vector3, to: Vector3, rarity: int) -> BossChest:
	var c := BossChest.new()
	c.set_drop(rarity)
	c._from = from
	c._to = to
	parent.add_child(c)
	c.global_position = from
	return c


func _ready() -> void:
	_rel = Reliquary.new()
	_rel.visible = false   # (its own picture: never drawn, so its viewport never renders)
	add_child(_rel)
	var root: Node3D = _rel._root
	root.get_parent().remove_child(root)
	add_child(root)
	_rel.reset()
	scale = Vector3.ONE * SIZE * 0.6
	# The light it throws over the room once it bursts (the reliquary's own reaches 3 m).
	_flood = OmniLight3D.new()
	_flood.omni_range = 9.0
	_flood.omni_attenuation = 1.2
	_flood.light_energy = 0.0
	_flood.shadow_enabled = false
	add_child(_flood)
	_flood.position = Vector3(0, 1.7, 0.5)
	# A wash of its colour on the floor round it.
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.albedo_texture = U.soft_circle()
	_glow_mat.albedo_color = Color(col, 0.0)
	_glow = U.floor_quad(self, Vector2(6.5, 6.5), _glow_mat, Vector3(0, 0.06, 0))
	_glow.top_level = true
	top = _to + Vector3.UP * Reliquary.TOP_Y * SIZE


## What it holds, once the win's rewards are counted: a Bone Drop's rarity, or -1 for none
## (its coins and bones only). Set before it starts to shake.
func set_drop(rarity: int) -> void:
	tier = rarity
	col = Drops.TIERS[clampi(rarity, 0, Drops.TIERS.size() - 1)].color if rarity >= 0 else Color(1.0, 0.8, 0.36)


## A look to put on the hero once the chest is open: `def` the hero dressed in it.
## How far the hero turns from square-on to the camera when showing a new look.
const FACE_TURN := 0.45


func _face_turn() -> float:
	if OS.is_debug_build() and OS.has_environment("FACE_TURN"):
		return float(OS.get_environment("FACE_TURN"))
	return FACE_TURN


func give_look(def: Dictionary, slot: String) -> void:
	look_def = def
	look_slot = slot
	look_done = false


## When the look lands on the hero (seconds after the chest lands), or -1 with none.
func look_at_time() -> float:
	return open_at() + LOOK_AFTER + LOOK_FLY if not look_def.is_empty() else -1.0


## The opening's timings: when the hero swings, and when it bursts.
func strike_at() -> float:
	return SHAKE_AT + STEP * maxi(tier, 1)


func open_at() -> float:
	return strike_at() + SWING


func _process(delta: float) -> void:
	# Real time: the win's slow motion is still easing out as it lands.
	var rd := delta / maxf(Engine.time_scale, 0.05)
	_t += rd
	var hero := Game.hero if Game.hero and is_instance_valid(Game.hero) and not Game.hero.dead else null
	if _t < FLY:
		# The arc: up out of the blast, a turn and a half, growing to its size as it comes.
		var k := _t / FLY
		var p := _from.lerp(_to, k)
		p.y = lerpf(_from.y, 0.0, k) + 2.4 * 4.0 * k * (1.0 - k)
		global_position = p
		rotation.y = (1.0 - k) * PI * 3.0
		rotation.z = sin(k * PI) * 0.35
		scale = Vector3.ONE * SIZE * lerpf(0.6, 1.0, k)
		_rel.animate(0, 0.0, col, 0, rd)
		return
	if not _landed:
		_landed = true
		global_position = _to
		rotation = Vector3.ZERO
		Fx.dust_ring(_to, Color(0.72, 0.64, 0.56, 0.85), 1.7)
		Fx.bones(_to + Vector3.UP * 0.3, 6)
		Sfx.play("slam", 0.75, 0.85)
		Game.shake(0.22)
	# The squash as it lands, then it stands.
	var since := _t - FLY
	var squash := exp(-9.0 * since) * sin(since * 26.0) * 0.16
	scale = Vector3(SIZE * (1.0 + squash), SIZE * (1.0 - squash), SIZE * (1.0 + squash))
	# The hero turns to it, and swings.
	if hero and not is_open:
		hero.face(_to - hero.global_position, 14.0, rd)
	elif hero and _worn_at >= 0.0 and _t - _worn_at < 2.6:
		# (v710) Wearing the new look, the hero turns to the camera to show it off.
		# (lab: square on, the Mage's staff stood over her face; a three-quarter turn shows both)
		var cam := get_viewport().get_camera_3d()
		if cam:
			var to := cam.global_position - hero.global_position
			to.y = 0.0
			hero.face(to.rotated(Vector3.UP, _face_turn()), 7.0, rd)
	if not _struck and _t >= strike_at():
		_struck = true
		if hero and hero.visual:
			hero.visual.attack(hero.hero_id == "mage")
		Sfx.play("shoot_" + str(hero.hero_id) if hero else "hit", 0.8)
	var climb_col := _step_col(_shown)
	if not _rattled and _t >= SHAKE_AT:
		_rattled = true
		Sfx.play("chest_rattle", 0.7)
	if _t < SHAKE_AT:
		_rel.animate(0, 0.0, climb_col, 0, rd)
	elif _t < open_at():
		# Shaking harder, the chains straining, its light climbing up to what's inside.
		var reach := 0
		for i in range(1, maxi(tier, 0) + 1):
			if _t >= SHAKE_AT + STEP * i:
				reach = i
		if reach > _shown:
			_shown = reach
			climb_col = _step_col(_shown)
			_rel.hit()
			Sfx.play("upgrade", 0.5, 0.8 + 0.15 * reach)
			Fx.shockwave(_to, climb_col, 1.8 + 0.3 * reach, 0.35)
			if Game.vibration:
				Input.vibrate_handheld(20)
		var k := clampf((_t - SHAKE_AT) / maxf(open_at() - SHAKE_AT, 0.05), 0.0, 1.0)
		_rel.animate(1, k, climb_col, _shown, rd)
		_flood.light_color = climb_col
		_flood_e = 0.8 + 0.8 * float(_shown) + 0.8 * k
		_glow_k = 0.18 + 0.1 * float(_shown)
	else:
		if not is_open:
			_burst()
		_rel.animate(2, 1.0, col, maxi(tier, 0), rd)
		var s := _t - open_at()
		_flood_e = lerpf(6.0, 2.2, clampf(s / 0.9, 0.0, 1.0))
		_glow_k = lerpf(0.7, 0.3, clampf(s / 1.2, 0.0, 1.0))
		if not look_def.is_empty() and not look_done:
			_fly_look(s - LOOK_AFTER, hero, rd)
	_flood.light_energy = lerpf(_flood.light_energy, _flood_e, 1.0 - exp(-14.0 * rd))
	_glow.global_position = Vector3(_to.x, 0.06, _to.z)
	_glow_mat.albedo_color = Color(_flood.light_color, lerpf(_glow_mat.albedo_color.a, _glow_k, 1.0 - exp(-10.0 * rd)))


## The colour of rarity step `i` as the light climbs (a plain chest stays gold).
func _step_col(i: int) -> Color:
	if tier < 0:
		return col
	return Drops.TIERS[clampi(i, 0, Drops.TIERS.size() - 1)].color


## The blow lands: the chains snap, the lid flies back, and its colour floods the room.
func _burst() -> void:
	is_open = true
	_shown = maxi(tier, 0)
	_rel.open_up(col, maxi(tier, 0), true)
	_flood.light_color = col.lightened(0.15)
	_flood.light_energy = 7.0
	var c := col.lightened(0.25)
	Fx.shockwave(_to, c, 5.5 + 0.5 * maxi(tier, 0), 0.55)
	Fx.impact(top + Vector3.UP * 0.2, c, 1.5)
	Fx.magic(top + Vector3.UP * 0.4, c, 24 + 6 * maxi(tier, 0))
	Fx.glints(top + Vector3.UP * 0.3, Color(1.0, 0.84, 0.3), 10)
	if Game.hud:
		Game.hud.flash(c, 0.16 + 0.03 * maxi(tier, 0))
	Game.shake(0.3)
	Sfx.play("chest_snap" if Sfx.has("chest_snap") else "crack", 0.9)
	Sfx.play("boom", 0.6, 0.95)
	Sfx.play("chest_coins", 0.8)
	get_tree().create_timer(0.1).timeout.connect(func():
		if is_inside_tree():
			Sfx.play("chest_lid" if Sfx.has("chest_lid") else "coin", 0.9))
	if Game.vibration:
		Input.vibrate_handheld(60)


## The won look's flight, `s` seconds after it leaves the chest: a ball of the rarity's light
## climbs out of the open lid, arcs over and drops onto the hero, trailing sparks; then it
## bursts on them and they are wearing it.
func _fly_look(s: float, hero: Hero, rd: float) -> void:
	if s < 0.0:
		return
	if hero == null:
		look_done = true
		return
	if _orb == null:
		_orb_from = top + Vector3.UP * 0.35
		_orb = Node3D.new()
		_orb.top_level = true
		add_child(_orb)
		_orb_mat = StandardMaterial3D.new()
		_orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_orb_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_orb_mat.albedo_texture = U.soft_circle()
		_orb_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_orb_mat.albedo_color = Color(col.lightened(0.35), 1.0)
		for k: float in [1.5, 0.75]:   # a wide soft halo and a hot core
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(k, k)
			q.mesh = qm
			q.material_override = _orb_mat if k > 1.0 else _core_mat()
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_orb.add_child(q)
		var l := OmniLight3D.new()
		l.light_color = col.lightened(0.2)
		l.light_energy = 3.0
		l.omni_range = 3.5
		l.shadow_enabled = false
		_orb.add_child(l)
		Sfx.play("upgrade", 0.6, 1.35)
		Fx.magic(_orb_from, col.lightened(0.25), 14)
	var k := clampf(s / LOOK_FLY, 0.0, 1.0)
	var to := hero.center() + Vector3.UP * 0.35
	var e := ease(k, 0.75)
	var p := _orb_from.lerp(to, e)
	p.y += 1.6 * 4.0 * e * (1.0 - e)
	_orb.global_position = p
	_orb.scale = Vector3.ONE * (1.0 + 0.18 * sin(s * 30.0)) * lerpf(0.7, 1.0, minf(k * 3.0, 1.0))
	_orb_trail -= rd
	if _orb_trail <= 0.0:
		_orb_trail = 0.035
		Fx.glints(p, col.lightened(0.3), 2)
	if k < 1.0:
		return
	# It bursts on the hero, and they are wearing it.
	look_done = true
	_worn_at = _t
	_orb.queue_free()
	_orb = null
	hero.wear_now(look_def, look_slot)
	var c := col.lightened(0.3)
	var at := hero.global_position
	Fx.shockwave(at, c, 3.2, 0.45)
	Fx.impact(hero.center(), c, 1.3)
	Fx.magic(hero.center() + Vector3.UP * 0.4, c, 34)
	Fx.glints(hero.center() + Vector3.UP * 0.6, Color(1.0, 0.9, 0.55), 12)
	if Game.hud:
		Game.hud.flash(c, 0.14)
	Game.shake(0.16)
	Sfx.play("upgrade", 0.85, 1.1)
	Sfx.play("magic" if Sfx.has("magic") else "pickup", 0.7)
	if Game.vibration:
		Input.vibrate_handheld(40)


var _core: StandardMaterial3D

func _core_mat() -> StandardMaterial3D:
	if _core == null:
		_core = _orb_mat.duplicate()
		_core.albedo_color = Color(1.0, 0.97, 0.9, 1.0)
	return _core
