class_name FormAttack
extends Node3D
## How the ten Final Forms fight (final_forms.gd says what they are; build 960). One of these
## sits under a hero who has a form: Hero._auto_attack asks `attack` each time a shot is due,
## and `tick` moves whatever the form keeps in the air. Everything it owns is placed in the
## room's own space (top_level), so a thrown axe doesn't turn with the hero.
##
## The great weapons are one sheet of sculpts (art/original/forms/, tools/blender/code_sculpt/
## lantern/forms.py), each pointing along +z with its face up. Damage is counted in the hero's
## own volleys (`_strike`'s share: 1.0 = everything one volley straight ahead does to one foe),
## so every blessing taken before or after still counts.

const DIR := "res://art/original/forms/%s"
const UNDEAD := Actor.Team.UNDEAD

## What `attack` answers besides a number of volleys: the normal attack goes on, or wait.
const NORMAL := 0.0
const WAIT := -1.0

var h: Hero
var id := ""
var _next := {}          # foe's instance id -> game time it can be hit again
var _clock := 0.0        # game time, so a pause never lets a hit through early
var _mark_t := 0.0       # the hit marks are held to 16 a second
var _hits := 0           # this run (the robot's report)

static var _meshes := {}
static var _skin: StandardMaterial3D


# --- the sculpts ---

static func mesh(piece: String) -> Mesh:
	if _meshes.is_empty():
		var root: Node = (load(DIR % "forms.glb") as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_meshes[str(m.name)] = m.mesh
		root.free()
	return _meshes.get(piece)


static func skin() -> StandardMaterial3D:
	if _skin == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR % "forms_diffuse.webp")
		m.normal_enabled = true
		m.normal_texture = load(DIR % "forms_normal.webp")
		m.albedo_color = Color(0.84, 0.84, 0.84)   # (the hero's own lights are strong: at 1 the blades washed out white)
		m.roughness = 0.75
		m.metallic_specular = 0.3
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_texture = load(DIR % "forms_glow.webp")
		m.emission_energy_multiplier = 1.5
		_skin = m
	return _skin


## Asked for while the cards are up, so nothing is read from storage at the big moment.
const FILES := ["forms.glb", "forms_diffuse.webp", "forms_normal.webp", "forms_glow.webp"]
static var _asked := false

static func fetch() -> void:
	if _asked or _skin != null:
		return
	_asked = true
	for f: String in FILES:
		ResourceLoader.load_threaded_request(DIR % f)


## Whether they have come in (then mesh() and skin() take no time).
static func fetched() -> bool:
	if not _asked or _skin != null:
		return true
	for f: String in FILES:
		if ResourceLoader.load_threaded_get_status(DIR % f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


static func make(hero: Hero, form_id: String) -> FormAttack:
	var f := FormAttack.new()
	f.name = "Form"
	f.h = hero
	f.id = form_id
	f.top_level = true
	hero.add_child(f)
	f.global_transform = Transform3D.IDENTITY
	match form_id:
		"form_ballista": f._ballista_make()
		"form_shadows": f._shadows_make()
		"form_titan": f._titan_make()
		"form_aegis": f._aegis_make()
		"form_splitter": f._splitter_make()
		"form_thunder": f._thunder_make()
		"form_star": f._star_make()
		"form_winter": f._winter_make()
		"form_hydra": f._hydra_make()
		"form_moon": f._moon_make()
	print("[form] %s" % form_id)
	return f


func _piece(piece: String, size: float, under: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(piece)
	mi.material_override = skin()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * size
	(under if under else self as Node3D).add_child(mi)
	return mi


## A flat patch of light on the floor or round a thing (the shared soft disc).
func _glow(under: Node3D, size: float, col: Color, at := Vector3.ZERO) -> MeshInstance3D:
	return U.floor_quad(under, Vector2(size, size), U.unlit(col, U.soft_circle()), at)


# --- shared ---

## One share of a volley on one foe, with everything the hero's blessings do to a hit.
func _strike(a: Actor, share: float, dir: Vector3, push := 0.0, size := 1.3) -> void:
	if not is_instance_valid(a) or not a.can_be_hit():
		return
	_hits += 1
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var crit := randf() < h.crit_chance
	var dmg := h.damage * share * pow(Hero.twin_gain(), h.front_bolts - 1) * Game.chain_damage()
	if _mark_t <= 0.0:
		_mark_t = 0.06
		var gold := Color(1.0, 0.8, 0.28)
		Fx.hero_mark(h.hero_id, a.center() + Vector3.UP * 0.1, dir, gold if crit else h.bolt_color, size * (1.3 if crit else 1.0))
	a.take_damage(dmg * h.crit_mult if crit else dmg, dir, push, crit)
	if not is_instance_valid(a) or a.dead:
		return
	if h.burn_dps > 0.0:
		Burning.apply(a, h.burn_dps, 2.5)
	elif crit and h.perks.has("flashfire"):
		Burning.apply(a, 8.0, 2.5)
	if a is Enemy and (h.frost or Blizzard.heart_chill()):
		(a as Enemy).frost_hit(h.frost_time, h)
	h.spark_from(a)


## Whether this foe may be hit again now by the thing that asks, and if so, not before `every`.
func _ready_for(a: Actor, every: float) -> bool:
	var k := a.get_instance_id()
	if float(_next.get(k, -1.0)) > _clock:
		return false
	_next[k] = _clock + every
	return true


func _foes() -> Array[Actor]:
	var out: Array[Actor] = []
	for a: Actor in Actor.all:
		if a.team == UNDEAD and a.can_be_hit():
			out.append(a)
	return out


## Nearest first, within `reach` of `at`.
func _foes_near(at: Vector3, reach: float) -> Array[Actor]:
	var out := _foes().filter(func(a: Actor) -> bool: return _flat(a.global_position - at).length() < reach + a.body_r())
	out.sort_custom(func(x: Actor, y: Actor) -> bool: return _flat(x.global_position - at).length_squared() < _flat(y.global_position - at).length_squared())
	return out


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _yaw(d: Vector3) -> float:
	return atan2(d.x, d.z)


static func _plain(a: Actor) -> bool:
	return a is Enemy and not (a as Enemy).is_boss


func _shots_out(at: Vector3, reach: float) -> void:
	for p: Projectile in Projectile.danger.duplicate():
		if is_instance_valid(p) and not p.is_queued_for_deletion() and _flat(p.global_position - at).length() < reach:
			p.shatter()


## Out of the room (its walls only: these weapons go over pillars and barrels).
static func _walled(p: Vector3, r: float) -> bool:
	return absf(p.x) > Room.HALF_W - r or absf(p.z) > Room.HALF_L - r


## May it fight this frame.
func _fighting() -> bool:
	return Game.state == Game.State.PLAYING and not h.dead and h.down_left <= 0.0 and h.hush_left <= 0.0 and Game.alive_enemies > 0


func _hold_still() -> bool:
	return not h._moving and h._dash_left <= 0.0 and h.fling_left <= 0.0


## A shot is due: `fwd` points at `target`. Answers how many volleys' time this blow takes,
## NORMAL (the hero's own attack goes on as well), or WAIT (ask again next frame).
func attack(fwd: Vector3, target: Actor) -> float:
	match id:
		"form_ballista": return _ballista(fwd)
		"form_titan": return _titan(fwd)
		"form_splitter": return _splitter(fwd, target)
		"form_star": return _star(fwd, target)
		"form_winter": return WAIT   # (the beam runs in tick)
		"form_hydra": return WAIT if _flat(target.global_position - h.global_position).length() < _hydra_reach() + target.body_r() else NORMAL
		"form_moon": return WAIT if _flat(target.global_position - h.global_position).length() < MOON_FAR + MOON_R + target.body_r() else NORMAL
	return NORMAL


func tick(delta: float) -> void:
	_clock += delta
	_mark_t -= delta
	match id:
		"form_ballista": _ballista_tick(delta)
		"form_shadows": _shadows_tick(delta)
		"form_titan": _titan_tick(delta)
		"form_aegis": _aegis_tick(delta)
		"form_splitter": _splitter_tick(delta)
		"form_thunder": _thunder_tick(delta)
		"form_star": _star_tick(delta)
		"form_winter": _winter_tick(delta)
		"form_hydra": _hydra_tick(delta)
		"form_moon": _moon_tick(delta)


## A hero's own shot or swing landed on `a` (Hero.spark_from).
func on_hit(a: Actor) -> void:
	if id == "form_thunder":
		_thunder_call(a)


## A new room: nothing from the last one is still in the air.
func new_room() -> void:
	_next.clear()
	match id:
		"form_ballista":
			for b: Dictionary in _bolts:
				b.on = false
				(b.node as Node3D).visible = false
		"form_aegis":
			_sh_state = 0
			_sh_wait = 0.4
		"form_splitter":
			_ax_state = 0
		"form_star":
			for s: Dictionary in _stars:
				s.on = false
				(s.node as Node3D).visible = false
		"form_winter":
			_beam_k = 0.0
			for s: Dictionary in _spikes:
				s.left = 0.0
				(s.node as Node3D).visible = false
		"form_shadows":
			for s: Dictionary in _shades:
				(s.node as Node3D).global_position = h.global_position


# --- 1. the Rogue's Bone Ballista ---
## One giant bolt that goes through everybody and carries the plain ones to the wall.

const BAL_GAP := 2.2      # volleys' time a bolt takes
const BAL_HIT := 2.6      # what it does to each it goes through
const BAL_WALL := 1.3     # and to those it carried, at the wall
const BAL_SPEED := 25.0
const BAL_R := 0.75
var _bolts: Array = []

func _ballista_make() -> void:
	for i in 3:
		var n := Node3D.new()
		add_child(n)
		_piece("FBolt", 1.5, n)
		_glow(n, 3.6, Color(0.35, 0.8, 1.0, 0.45), Vector3(0, -0.75, 0.3)).scale = Vector3(0.6, 1.0, 1.7)
		n.visible = false
		_bolts.append({"node": n, "on": false, "dir": Vector3.FORWARD, "hit": {}, "drag": []})


func _ballista(fwd: Vector3) -> float:
	for b: Dictionary in _bolts:
		if b.on:
			continue
		b.on = true
		b.dir = fwd
		b.hit = {}
		b.drag = []
		var n: Node3D = b.node
		n.visible = true
		n.global_position = h.global_position + Vector3.UP * 1.0 + fwd * 0.4
		n.rotation = Vector3(0, _yaw(fwd), 0)
		n.scale = Vector3.ONE
		break
	h.visual.attack()
	h.move_by(-fwd * 0.12, 0.0)
	Sfx.play("shoot_rogue", 0.6, 0.62)
	Sfx.play("swing", 0.7, 0.6)
	Fx.shockwave(h.global_position + fwd * 0.8, Color(0.6, 0.9, 1.0), 1.7, 0.3)
	Game.shake(0.1)
	_side_shots(fwd)
	return BAL_GAP


## Fan of Shots, Eyes in the Back and Bone Storm still throw theirs beside a form's own blow.
func _side_shots(fwd: Vector3) -> void:
	var col := Color(1.0, 0.55, 0.2) if h.burn_dps > 0.0 else h.bolt_color
	var origin := h.global_position + Vector3.UP * 1.1 + fwd * 0.6
	for i in h.diagonal_bolts:
		var ang := deg_to_rad(30.0 + i * 15.0)
		h._fire(origin, fwd.rotated(Vector3.UP, ang), col)
		h._fire(origin, fwd.rotated(Vector3.UP, -ang), col)
	for i in h.rear_bolts:
		h._fire(h.global_position + Vector3.UP * 1.1 - fwd * 0.6, -fwd, col)
	h._bone_storm(fwd, origin)


func _ballista_tick(delta: float) -> void:
	for b: Dictionary in _bolts:
		if not b.on:
			continue
		var n: Node3D = b.node
		var d: Vector3 = b.dir
		var from := n.global_position
		var next := from + d * BAL_SPEED * delta
		if _walled(next, 0.35):
			_ballista_wall(b)
			continue
		n.global_position = next
		for a in _foes():
			if b.hit.has(a) or Projectile._flat_dist_sq(a.global_position, from - d * 0.8, next + d * 0.9) > pow(BAL_R + a.body_r(), 2):
				continue
			b.hit[a] = true
			_strike(a, BAL_HIT, d, 0.0, 1.8)
			Game.shake(0.05)
			Sfx.play("hit", 0.6, 0.8)
			if is_instance_valid(a) and not a.dead and _plain(a):
				b.drag.append(a)
				(a as Enemy).stagger(0.7)
		for a in b.drag:
			if is_instance_valid(a) and not (a as Actor).dead:
				(a as Actor).move_by(d * BAL_SPEED * 0.92 * delta, 0.0)
				if randf() < delta * 14.0:
					Fx.skid(a.global_position, d)


func _ballista_wall(b: Dictionary) -> void:
	b.on = false
	var n: Node3D = b.node
	n.visible = false
	var at := _flat(n.global_position) + (b.dir as Vector3) * 0.6
	Fx.impact(at + Vector3.UP * 0.9, Color(0.75, 0.95, 1.0), 2.2)
	Fx.bone_chunks(at + Vector3.UP * 0.8, 9)
	Sfx.play("slam", 0.35, 1.3)
	Game.shake(0.12)
	if not (b.drag as Array).is_empty():
		Fx.slam_wave(at, Color(0.6, 0.9, 1.0), 2.4, 0.4)
	for a in _foes_near(at, 2.1):
		_strike(a, BAL_WALL if b.drag.has(a) else BAL_WALL * 0.6, a.global_position - at, 6.0, 1.6)


# --- 2. the Rogue's Shadow Host ---
## Three of her shadows walk with her, each shooting at a foe of its own, moving or not.

const SHADE_SHARE := 0.24
const SHADE_AT := [Vector3(-1.35, 0, 0.55), Vector3(1.35, 0, 0.55), Vector3(0, 0, 1.7)]   # (screen left, right and below her, so none stands over her)
const SHADE_FADE := 0.62   # (build 982: 1.0; three bright violet shadows drowned her in a big fight)
const SHADE_SIZE := 0.86
var _shades: Array = []
var _shade_mat: ShaderMaterial

func _shadows_make() -> void:
	var look := Heroes.look(Heroes.get_hero(h.hero_id))
	for k in ["rim", "rim2", "rim_power"]:
		look.erase(k)
	var mat := ShadowStep.material()
	mat.set_shader_parameter("fade", SHADE_FADE)
	_shade_mat = mat
	for i in SHADE_AT.size():
		var n := Node3D.new()
		add_child(n)
		n.global_position = h.global_position + SHADE_AT[i]
		var v := CharacterVisual.new()
		n.add_child(v)
		v.build(look)
		HeadFit.put(v, look)
		v.scale = Vector3.ONE * SHADE_SIZE
		for g: GeometryInstance3D in v._meshes:
			if is_instance_valid(g):
				g.material_override = mat
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow(n, 1.2, Color(0.5, 0.32, 1.0, 0.2), Vector3(0, 0.04, 0))
		_shades.append({"node": n, "vis": v, "t": 0.2 + 0.18 * i})


func _shadows_tick(delta: float) -> void:
	var foes: Array[Actor] = []
	if _fighting():
		foes = _foes_near(h.global_position, 13.0)
	if _shade_mat:
		_shade_mat.set_shader_parameter("fade", SHADE_FADE * (1.0 - 0.35 * Calm.busy))
	for i in _shades.size():
		var s: Dictionary = _shades[i]
		var n: Node3D = s.node
		var want: Vector3 = _flat(h.global_position) + SHADE_AT[i]
		if Room.current and not Room.current.is_walkable(want, 0.3):
			want = _flat(h.global_position) + (SHADE_AT[i] as Vector3) * 0.6
		var was := n.global_position
		n.global_position = was.lerp(want, 1.0 - exp(-(5.0 - 0.7 * i) * (2.0 if was.distance_to(want) > 2.5 else 1.0) * delta))
		if was.distance_to(want) > 7.0:
			n.global_position = want
		(s.vis as CharacterVisual).set_moving(was.distance_to(want) > 0.35)
		var foe: Actor = foes[i % foes.size()] if not foes.is_empty() else null
		var to := _flat(foe.global_position - n.global_position) if foe else -h.global_transform.basis.z
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-18.0 * delta))
		s.t -= delta
		if foe == null or s.t > 0.0 or to.length() < 0.05:
			continue
		s.t = 1.0 / maxf(h.shots_per_second, 0.2)
		(s.vis as CharacterVisual).attack()
		var d := to.normalized()
		var p := Projectile.fire(Actor.Team.HERO, n.global_position + Vector3.UP * 1.1 + d * 0.5, d,
			h.damage * SHADE_SHARE * pow(Hero.twin_gain(), h.front_bolts - 1) * Game.chain_damage(), h.bolt_speed * 1.1, ShadowStep.KNIFE, h.bolt_size * 1.1)
		p.pierce = h.pierce
		p.push = h.bolt_push * 0.4
		p.crit_chance = h.crit_chance
		p.crit_mult = h.crit_mult
		p.burn_dps = h.burn_dps
		p.frost = h.frost
		p.bounce = int(h.perks.get("ricochet", 0)) * int(Upgrades.num("ricochet"))
		p.wall_bounce = int(h.perks.get("bounce", 0))


# --- 3. the Knight's Titan Blade ---
## It trails behind him and comes round through the front, one way and then the other.

const TITAN_GAP := 1.7
const TITAN_HIT := 3.3
const TITAN_WAVE := 1.5     # the wind it throws on past its point
const TITAN_LEN := 4.5      # how far from him the point reaches
const TITAN_TIME := 0.3
const TITAN_REST := 2.5     # radians from straight ahead: behind his shoulder
var _blade: Node3D
var _bl_side := 1.0
var _bl_t := -1.0           # seconds into the swing, or -1
var _bl_fwd := 0.0
var _bl_a := 0.0

func _titan_make() -> void:
	_blade = Node3D.new()
	add_child(_blade)
	_piece("FBlade", 0.78, _blade).position = Vector3(0, 0, 0.75)
	_hide_sword()


## The sword in his hand is the one that grew.
func _hide_sword() -> void:
	h.weapon_tip()
	if is_instance_valid(h._held_tool):
		h._held_tool.visible = false


func _titan(fwd: Vector3) -> float:
	h.visual.attack()
	_bl_t = 0.0
	_bl_side = -_bl_side
	_bl_fwd = _yaw(fwd)
	_next.clear()
	Sfx.play("swing", 0.9, 0.55)
	Sfx.play("slam", 0.25, 1.5)
	var col := Color(1.0, 0.55, 0.2) if h.burn_dps > 0.0 else h.bolt_color
	h._slash(fwd, 2.25, TITAN_LEN, col)
	var w := Projectile.fire(Actor.Team.HERO, h.global_position + Vector3.UP * 1.0 + fwd * 1.4, fwd,
		h.damage * TITAN_WAVE * pow(Hero.twin_gain(), h.front_bolts - 1) * Game.chain_damage(), h.bolt_speed * 1.2, col.lerp(Color.WHITE, 0.25), h.bolt_size * 1.7)
	w.radius = 1.3
	w.pierce = 99
	w.life = 0.8
	w.push = h.bolt_push * 0.6
	w.crit_chance = h.crit_chance
	w.crit_mult = h.crit_mult
	w.burn_dps = h.burn_dps
	w.frost = h.frost
	for a in _foes_near(h.global_position, TITAN_LEN - 0.4):
		w._hit[a] = true   # (the blade itself has those)
	h._bone_storm(fwd, h.global_position + Vector3.UP * 1.1 + fwd * 0.6)
	return TITAN_GAP


func _titan_tick(delta: float) -> void:
	var rest := h.rotation.y + PI + TITAN_REST * _bl_side
	if _bl_t >= 0.0:
		var was := _bl_t
		_bl_t += delta
		var k0 := _titan_ease(was / TITAN_TIME)
		var k1 := _titan_ease(_bl_t / TITAN_TIME)
		var a0 := lerpf(-TITAN_REST, TITAN_REST, k0) * _bl_side
		var a1 := lerpf(-TITAN_REST, TITAN_REST, k1) * _bl_side
		_bl_a = _bl_fwd + a1
		for a in _foes_near(h.global_position, TITAN_LEN):
			var to := _flat(a.global_position - h.global_position)
			var at := wrapf(_yaw(to) - _bl_fwd, -PI, PI)
			var wide := atan2(a.body_r() + 0.25, maxf(to.length(), 0.4))
			if at + wide < minf(a0, a1) or at - wide > maxf(a0, a1) or not _ready_for(a, TITAN_TIME * 2.0):
				continue
			_strike(a, TITAN_HIT, to, h.bolt_push * 2.0, 1.9)
			Sfx.play("hit", 0.7, 0.8)
			Game.shake(0.07)
		_shots_out(h.global_position, TITAN_LEN * 0.85)
		if _bl_t >= TITAN_TIME:
			_bl_t = -1.0
			var tip := h.global_position + Vector3(sin(_bl_a), 0, cos(_bl_a)) * (TITAN_LEN - 0.6)
			Fx.dust(tip, 10)
			Fx.sparks(tip + Vector3.UP * 0.2, FinalForms.GOLD)
	else:
		_bl_a = lerp_angle(_bl_a, rest, 1.0 - exp(-9.0 * delta))
	var low := 1.0 if _bl_t < 0.0 else 0.0
	_blade.rotation = Vector3(lerpf(_blade.rotation.x, 0.17 * low, 1.0 - exp(-16.0 * delta)), _bl_a, 0)
	_blade.global_position = h.global_position + Vector3.UP * 0.95


static func _titan_ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


# --- 4. the Knight's Aegis ---
## A giant shield that flies from foe to foe and home again, breaking the shots it meets,
## while his sword goes on.

const AEGIS_HIT := 0.8
const AEGIS_BOUNCES := 6
const AEGIS_SPEED := 17.0
const AEGIS_REST := 0.35
var _sh: Node3D
var _sh_state := 0          # 0 on his back, 1 out, 2 coming home
var _sh_wait := 0.5
var _sh_foe: Actor
var _sh_dir := Vector3.FORWARD
var _sh_n := 0
var _sh_past := 0.0         # flying on past the foe it struck

func _aegis_make() -> void:
	_sh = Node3D.new()
	add_child(_sh)
	_piece("FShield", 1.15, _sh)
	_glow(_sh, 4.6, Color(1.0, 0.75, 0.25, 0.4), Vector3(0, -0.7, 0))


func _aegis_tick(delta: float) -> void:
	if _sh_state == 0:
		# on his back, face out behind him
		var back := h.global_transform.basis.z
		_sh.global_position = _sh.global_position.lerp(h.global_position + Vector3.UP * 1.0 + back * 0.55, 1.0 - exp(-20.0 * delta))
		_sh.basis = Basis(Vector3.UP, _yaw(back)) * Basis(Vector3.RIGHT, 1.05) * Basis.from_scale(Vector3.ONE * 0.5)
		_sh_wait -= delta
		if _sh_wait > 0.0 or not _fighting():
			return
		var near := _foes_near(h.global_position, 11.0)
		if near.is_empty():
			return
		_sh_state = 1
		_sh_foe = near[0]
		_sh_n = 0
		_sh_past = 0.0
		_next.clear()
		_sh.global_position = h.global_position + Vector3.UP * 0.95
		Sfx.play("swing", 0.8, 0.7)
		return
	_sh.basis = Basis(Vector3.UP, _clock * 15.0)
	var at := _sh.global_position
	_shots_out(at, 1.5)
	if _sh_state == 2 or not _fighting():
		_sh_state = 2
		var home := h.global_position + Vector3.UP * 0.95 - at
		if home.length() < AEGIS_SPEED * 1.3 * delta + 0.6:
			_sh_state = 0
			_sh_wait = AEGIS_REST
			Sfx.play("catch", 0.5, 0.75)
			Fx.sparks(at, FinalForms.GOLD)
			return
		_sh_dir = home.normalized()
		_sh.global_position += _sh_dir * AEGIS_SPEED * 1.3 * delta
	elif _sh_past > 0.0:
		_sh_past -= delta
		_sh.global_position += _sh_dir * AEGIS_SPEED * delta
	else:
		if not is_instance_valid(_sh_foe) or not _sh_foe.can_be_hit():
			_sh_foe = _aegis_next(at, null)
			if _sh_foe == null:
				_sh_state = 2
				return
		_sh_dir = _flat(_sh_foe.global_position - at).normalized()
		_sh.global_position += _sh_dir * AEGIS_SPEED * delta
	if _walled(_sh.global_position, 0.6):
		_sh.global_position = Vector3(clampf(_sh.global_position.x, -Room.HALF_W + 0.6, Room.HALF_W - 0.6), _sh.global_position.y, clampf(_sh.global_position.z, -Room.HALF_L + 0.6, Room.HALF_L - 0.6))
		_sh_past = 0.0
	for a in _foes_near(_sh.global_position, 1.25):
		if not _ready_for(a, 0.22):
			continue
		_strike(a, AEGIS_HIT, _sh_dir, h.bolt_push * 1.2, 1.6)
		Fx.sparks(a.center(), FinalForms.GOLD)
		Sfx.play("hit", 0.7, 1.25)
		if _sh_state == 1 and a == _sh_foe:
			_sh_n += 1
			if _sh_n >= AEGIS_BOUNCES:
				_sh_state = 2
				return
			var on := _aegis_next(_sh.global_position, a)
			if on == null:
				_sh_past = 0.16   # (only this one left: past it, and back at it)
			else:
				_sh_foe = on
			return


func _aegis_next(at: Vector3, but: Actor) -> Actor:
	for a in _foes_near(at, 8.0):
		if a != but:
			return a
	return null


# --- 5. the Barbarian's Worldsplitter ---
## One axe three metres across: out through everything, grinding where it stops, and home.

const AX_TICK := 0.17
const AX_HIT := 0.62
const AX_SPEED := 12.0
const AX_HANG := 0.6
const AX_R := 1.25
var _ax: Node3D
var _ax_state := 0          # 0 in hand, 1 out, 2 grinding, 3 home
var _ax_dir := Vector3.FORWARD
var _ax_left := 0.0         # metres to go out, or seconds to grind

func _splitter_make() -> void:
	_ax = Node3D.new()
	add_child(_ax)
	_piece("FAxe", 1.1, _ax)
	_glow(_ax, 4.0, Color(1.0, 0.42, 0.1, 0.45), Vector3(0, -0.7, 0))


func _splitter(fwd: Vector3, target: Actor) -> float:
	if _ax_state != 0:
		return WAIT
	h.visual.attack()
	_ax_state = 1
	_ax_dir = fwd
	_ax_left = clampf(_flat(target.global_position - h.global_position).length() + 0.8, 3.0, 12.0)
	_ax.global_position = h.global_position + Vector3.UP * 0.8 + fwd * 0.5
	Sfx.play("swing", 0.9, 0.5)
	Sfx.play("shoot_barbarian", 0.6, 0.7)
	Game.shake(0.1)
	_side_shots(fwd)
	return 0.5


func _splitter_tick(delta: float) -> void:
	if _ax_state == 0:
		# held over his shoulder, half the size, ready
		var b := h.global_transform.basis
		_ax.global_position = _ax.global_position.lerp(h.global_position + Vector3.UP * 1.25 + b.z * 0.55, 1.0 - exp(-18.0 * delta))
		_ax.basis = Basis(Vector3.UP, h.rotation.y) * Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.6)
		return
	_ax.basis = Basis(Vector3.UP, _clock * 19.0)
	if not _fighting():
		_ax_state = 3
	match _ax_state:
		1:
			var step := AX_SPEED * delta
			var next := _ax.global_position + _ax_dir * step
			_ax_left -= step
			if _ax_left <= 0.0 or _walled(next, 0.7):
				_ax_state = 2
				_ax_left = AX_HANG
				Fx.floor_cracks(_flat(_ax.global_position), Color(1.0, 0.45, 0.12), 2.4, 1.6)
				Sfx.play("slam", 0.4, 0.9)
				Game.shake(0.12)
			else:
				_ax.global_position = next
		2:
			_ax_left -= delta
			var near := _foes_near(_ax.global_position, 3.0)
			if not near.is_empty():
				var to := _flat(near[0].global_position - _ax.global_position)
				if to.length() > 0.2:
					_ax.global_position += to.normalized() * minf(3.5 * delta, to.length())
			if _ax_left <= 0.0:
				_ax_state = 3
		3:
			var home := h.global_position + Vector3.UP * 0.9 - _ax.global_position
			if home.length() < AX_SPEED * 1.35 * delta + 0.7:
				_ax_state = 0
				h._shot_timer = minf(h._shot_timer, 0.12)
				h.catch_axe(h.global_position + Vector3.UP * 1.1)
				return
			_ax_dir = home.normalized()
			_ax.global_position += _ax_dir * AX_SPEED * 1.35 * delta
	var at := _ax.global_position
	if randf() < delta * 22.0:
		var a := randf() * TAU
		Fx.sparks(_flat(at) + Vector3(cos(a), 0.15, sin(a)) * 1.3, Color(1.0, 0.6, 0.2))
	for a in _foes_near(at, AX_R):
		if not _ready_for(a, AX_TICK):
			continue
		_strike(a, AX_HIT, (_flat(at - a.global_position) if _ax_state == 2 else _ax_dir), 1.5, 1.5)
		Sfx.play("hit", 0.45, 0.9)


# --- 6. the Barbarian's Thunder King ---
## Every axe that bites calls a bolt down from the sky on it.

const THUNDER_EVERY := 0.14
const THUNDER_SHARE := 0.55
const THUNDER_R := 1.35
const THUNDER_COL := Color(0.55, 0.82, 1.0)
var _strikes: Array = []
var _th_t := 0.0
var _th_arc := 0.0

func _thunder_make() -> void:
	for i in 5:
		var n := Node3D.new()
		add_child(n)
		_piece("FThunder", 1.0, n)
		n.visible = false
		_strikes.append({"node": n, "t": -1.0})


func _thunder_call(a: Actor) -> void:
	if _th_t > 0.0 or not is_instance_valid(a) or Game.state != Game.State.PLAYING:
		return
	_th_t = THUNDER_EVERY
	var at := _flat(a.global_position)
	for s: Dictionary in _strikes:
		if s.t >= 0.0:
			continue
		s.t = 0.0
		var n: Node3D = s.node
		n.visible = true
		n.global_position = at
		n.rotation.y = randf_range(-0.5, 0.5)
		n.scale = Vector3(1.4, 1.0, 1.4)
		break
	Fx.shockwave(at, THUNDER_COL, THUNDER_R + 0.5, 0.35)
	Fx.impact(at + Vector3.UP * 0.4, Color(0.8, 0.95, 1.0), 1.7)
	Sfx.play("zap", 0.5, 0.7)
	Sfx.play("boom", 0.22, 1.5)
	Game.shake(0.06)
	for b in _foes_near(at, THUNDER_R):
		var dmg := h.damage * THUNDER_SHARE * pow(Hero.twin_gain(), h.front_bolts - 1) * Game.chain_damage()
		_hits += 1
		b.take_damage(dmg, b.global_position - at + Vector3(0.01, 0, 0), 2.0)


func _thunder_tick(delta: float) -> void:
	_th_t -= delta
	for s: Dictionary in _strikes:
		if s.t < 0.0:
			continue
		s.t += delta
		var n: Node3D = s.node
		var k: float = s.t / 0.24
		if k >= 1.0:
			s.t = -1.0
			n.visible = false
			continue
		# drops in two frames, stands, and thins away
		n.position.y = lerpf(3.0, 0.0, minf(1.0, s.t / 0.04))
		var thin := 1.0 if k < 0.5 else 1.0 - (k - 0.5) * 2.0
		n.scale = Vector3(1.4 * thin + 0.02, 1.0, 1.4 * thin + 0.02)
	# little arcs run over him while there is a fight
	_th_arc -= delta
	if _th_arc <= 0.0 and _fighting():
		_th_arc = randf_range(0.35, 0.6)
		var a := randf() * TAU
		var p := h.global_position + Vector3(cos(a), 0.1, sin(a)) * 1.1
		Fx.zap(h.global_position + Vector3.UP * 2.2, p, THUNDER_COL)


# --- 7. the Mage's Dying Star ---
## A slow sun: it drags the plain ones into it, burns them, and goes off.

const STAR_GAP := 2.7
const STAR_TICK := 0.22
const STAR_BURN := 0.34
const STAR_BOOM := 2.4
const STAR_SPEED := 4.6
const STAR_PULL := 4.0
const STAR_LIFE := 1.7
const STAR_COL := Color(1.0, 0.62, 0.2)
var _stars: Array = []

const SUN := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float heat = 1.0;
varying vec3 v;
float n3(vec3 p){ vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.0-2.0*f);
	vec4 a = vec4(dot(i,vec3(1.0,57.0,113.0))) + vec4(0.0,1.0,57.0,58.0);
	vec4 b = fract(sin(a)*43758.5453); vec4 c = fract(sin(a+113.0)*43758.5453);
	vec4 m = mix(b,c,f.z); return mix(mix(m.x,m.y,f.x),mix(m.z,m.w,f.x),f.y); }
void vertex(){ v = VERTEX; }
void fragment(){
	vec3 p = v*3.6 + vec3(0.0, TIME*0.5, TIME*0.35);
	float n = n3(p)*0.65 + n3(p*2.3 - TIME*0.8)*0.35;
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 c = mix(vec3(0.62,0.07,0.01), vec3(1.0,0.42,0.05), smoothstep(0.25,0.5,n));
	c = mix(c, vec3(1.0,0.86,0.35), smoothstep(0.5,0.72,n));
	c = mix(c, vec3(1.0,0.55,0.12), rim*rim*0.8);
	ALBEDO = c*heat;
}"
## The fire that streams off its edge, a flat card turned to the camera.
const CORONA := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float heat = 1.0;
float n2(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	vec4 a = fract(sin(vec4(dot(i,vec2(12.9,78.2)),dot(i+vec2(1,0),vec2(12.9,78.2)),dot(i+vec2(0,1),vec2(12.9,78.2)),dot(i+vec2(1,1),vec2(12.9,78.2))))*43758.5);
	return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y); }
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz),0.0,0.0,0.0), vec4(0.0,length(MODEL_MATRIX[1].xyz),0.0,0.0), vec4(0.0,0.0,1.0,0.0), vec4(0.0,0.0,0.0,1.0)); }
void fragment(){
	vec2 q = UV*2.0-1.0; float r = length(q); float a = atan(q.y,q.x);
	float ray = n2(vec2(a*3.2+10.0 + TIME*0.25, r*2.0 - TIME*2.2))*0.6 + n2(vec2(a*7.0+30.0, r*3.0 - TIME*3.4))*0.4;
	float edge = 0.55 + 0.42*ray;
	float k = smoothstep(edge, 0.42, r);
	ALBEDO = mix(vec3(1.0,0.30,0.03), vec3(1.0,0.80,0.30), smoothstep(0.75,0.5,r))*heat;
	ALPHA = clamp(k,0.0,1.0)*0.92;
}"
static var _sun_mat: ShaderMaterial
static var _corona_mat: ShaderMaterial
static var _sun_mesh: SphereMesh
static var _card: QuadMesh

static func _sun_look() -> void:
	if _sun_mat:
		return
	_sun_mat = ShaderMaterial.new()
	_sun_mat.shader = Shader.new()
	_sun_mat.shader.code = SUN
	_corona_mat = ShaderMaterial.new()
	_corona_mat.shader = Shader.new()
	_corona_mat.shader.code = CORONA
	_sun_mesh = SphereMesh.new()
	_sun_mesh.radius = 0.72
	_sun_mesh.height = 1.44
	_sun_mesh.radial_segments = 24
	_sun_mesh.rings = 12
	_card = QuadMesh.new()
	_card.size = Vector2(3.1, 3.1)


## A sun, a metre and a half across, with its fire (the reveal and the pictures use it too).
static func sun(under: Node3D) -> Node3D:
	_sun_look()
	var n := Node3D.new()
	under.add_child(n)
	var ball := MeshInstance3D.new()
	ball.mesh = _sun_mesh
	ball.material_override = _sun_mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ball)
	var fire := MeshInstance3D.new()
	fire.mesh = _card
	fire.material_override = _corona_mat
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(fire)
	return n


func _star_make() -> void:
	for i in 2:
		var n := sun(self)
		_glow(n, 5.4, Color(1.0, 0.5, 0.12, 0.5), Vector3(0, -1.0, 0))
		n.visible = false
		_stars.append({"node": n, "on": false, "t": 0.0, "foe": null, "dir": Vector3.FORWARD, "big": 1.0, "burn": 0.0})


func _star(fwd: Vector3, target: Actor) -> float:
	for s: Dictionary in _stars:
		if s.on:
			continue
		s.on = true
		s.t = 0.0
		s.burn = 0.1
		s.foe = target
		s.dir = fwd
		# (her charge still counts: a full one makes a sun a third bigger)
		s.big = 1.25 + 0.4 * snappedf(h.arcane, 0.25)
		h.arcane = 0.0
		h._charge_full = false
		h.visual.attack()
		var n: Node3D = s.node
		n.global_position = h._tip_origin(fwd) + fwd * 0.5 + Vector3.UP * 0.35
		n.scale = Vector3.ONE * 0.1
		n.visible = true
		Sfx.play("cast", 0.7, 0.7)
		Sfx.play("ignite", 0.5, 0.8)
		_side_shots(fwd)
		return STAR_GAP
	return WAIT


func _star_tick(delta: float) -> void:
	for s: Dictionary in _stars:
		if not s.on:
			continue
		var n: Node3D = s.node
		s.t += delta
		s.burn -= delta
		var big: float = s.big
		n.scale = Vector3.ONE * big * (minf(1.0, s.t / 0.25) + 0.05 * sin(s.t * 21.0))
		var foe = s.foe
		if not is_instance_valid(foe) or not (foe as Actor).can_be_hit():
			var near := _foes_near(n.global_position, 7.0)
			foe = near[0] if not near.is_empty() else null
			s.foe = foe
		var gap := 9.0
		if foe:
			var to := _flat((foe as Actor).global_position - n.global_position)
			gap = to.length()
			s.dir = to.normalized() if gap > 0.1 else s.dir
		if gap > 0.5:
			var next: Vector3 = n.global_position + (s.dir as Vector3) * STAR_SPEED * delta
			if not _walled(next, 0.8):
				n.global_position = next
		var at := _flat(n.global_position)
		for a in _foes_near(at, STAR_PULL):
			if not _plain(a):
				continue
			var to := at - _flat(a.global_position)
			if to.length() > 0.5:
				a.knockback += to.normalized() * 74.0 * delta * (a as Enemy).knockback_scale
				if randf() < delta * 5.0:
					Fx.drag_streak(a.global_position, at, STAR_COL)
		if s.burn <= 0.0:
			s.burn = STAR_TICK
			for a in _foes_near(at, 1.05 * big):
				_strike(a, STAR_BURN, a.global_position - at, 0.0, 1.0)
		if s.t >= STAR_LIFE or (not _fighting() and s.t > 0.4):
			_star_boom(s, at)


func _star_boom(s: Dictionary, at: Vector3) -> void:
	s.on = false
	(s.node as Node3D).visible = false
	var reach: float = 2.2 * s.big
	Fx.slam_wave(at, STAR_COL, reach + 0.6, 0.5)
	Fx.shockwave(at, Color(1.0, 0.85, 0.5), reach + 0.8, 0.45)
	Fx.impact(at + Vector3.UP * 0.8, Color(1.0, 0.8, 0.4), 3.4)
	Fx.magic(at + Vector3.UP * 0.8, STAR_COL, 26)
	Fx.floor_crater(at, STAR_COL, reach * 0.75, 1.8)
	Sfx.play("boom", 0.75, 0.85)
	Game.shake(0.22)
	for a in _foes_near(at, reach):
		_strike(a, STAR_BOOM, a.global_position - at, 9.0, 1.9)
	if h.perks.has("burning_ground") and Game.state == Game.State.PLAYING:
		FirePatch.spawn_hero(at, 1.6, 2.5, maxf(h.burn_dps, 6.0 + h.damage * 0.4))


# --- 8. the Mage's Winter's Breath ---
## Standing still, a beam of ice pours from her staff through everybody in its way. What
## stays in it freezes solid, and ice grows out of the floor under it.

const BEAM_FAR := 9.5
const BEAM_W := 0.7
const BEAM_TICK := 0.2
const BEAM_RATE := 1.5      # times what her orbs do in the same time
const BEAM_FREEZE := 1.0    # seconds in the beam
const SPIKE_LIFE := 2.4
const ICE := Color(0.62, 0.92, 1.0)
var _beam: MeshInstance3D
var _beam_tip: MeshInstance3D
var _beam_k := 0.0
var _beam_t := 0.0
var _beam_snd := 0.0
var _beam_dir := Vector3.FORWARD
var _beam_len := 0.0
var _spikes: Array = []
var _spike_t := 0.0
var _cold := {}             # foe's id -> seconds it has stood in the beam

const BEAM := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float len = 5.0;
uniform float k = 1.0;
float n2(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	vec4 a = fract(sin(vec4(dot(i,vec2(12.9,78.2)),dot(i+vec2(1,0),vec2(12.9,78.2)),dot(i+vec2(0,1),vec2(12.9,78.2)),dot(i+vec2(1,1),vec2(12.9,78.2))))*43758.5);
	return mix(mix(a.x,a.y,f.x),mix(a.z,a.w,f.x),f.y); }
void fragment(){
	float x = abs(UV.x*2.0-1.0); float y = UV.y*len;
	float n = n2(vec2(UV.x*5.0, y*1.6 - TIME*17.0))*0.6 + n2(vec2(UV.x*11.0, y*3.6 - TIME*27.0))*0.4;
	float open = smoothstep(0.0, 1.1, y)*0.55 + 0.45;
	float w = x / open / max(k, 0.01);
	float body = smoothstep(1.0, 0.62, w + n*0.38);
	vec3 c = mix(vec3(0.10,0.42,0.95), vec3(0.45,0.88,1.0), smoothstep(0.95,0.45,w + n*0.3));
	c = mix(c, vec3(0.97,1.0,1.0), smoothstep(0.52,0.18,w + n*0.22));
	ALBEDO = c;
	ALPHA = body * (0.72 + 0.28*n) * smoothstep(len, len-0.5, y) * step(0.02, k);
}"
static var _beam_mat: ShaderMaterial

static func beam_mat() -> ShaderMaterial:
	if _beam_mat == null:
		_beam_mat = ShaderMaterial.new()
		_beam_mat.shader = Shader.new()
		_beam_mat.shader.code = BEAM
	return _beam_mat


func _winter_make() -> void:
	_beam = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	pm.center_offset = Vector3(0, 0, 0.5)
	_beam.mesh = pm
	_beam.material_override = beam_mat()
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.visible = false
	for i in 9:
		var n := Node3D.new()
		add_child(n)
		_piece("FIce", 0.62, n)
		n.visible = false
		_spikes.append({"node": n, "left": 0.0, "age": 0.0})


func _winter_tick(delta: float) -> void:
	var foe := h._target
	var on := _fighting() and _hold_still() and is_instance_valid(foe) and foe.can_be_hit() and h._spin_left <= 0.0
	if on:
		on = _flat(foe.global_position - h.global_position).length() < BEAM_FAR + foe.body_r()
	_beam_k = move_toward(_beam_k, 1.0 if on else 0.0, delta * (7.0 if on else 9.0))
	_winter_spikes(delta)
	_beam.visible = _beam_k > 0.01
	if not _beam.visible:
		return
	if on:
		if _beam_k < 0.2 and _beam_snd <= 0.0:
			h.visual.attack()
			Sfx.play("cast", 0.5, 1.4)
		_beam_dir = _flat(foe.global_position - h.global_position).normalized()
	var origin := h._tip_origin(_beam_dir)
	var far := BEAM_FAR
	var d := 0.6
	while d < BEAM_FAR:
		if Room.current and Room.current.blocks_shot(_flat(origin) + _beam_dir * d, 0.1):
			far = d
			break
		d += 0.3
	_beam_len = far * minf(1.0, _beam_k * 1.4)
	var wide := 3.0 * (1.0 + 0.4 * h.arcane)
	_beam.global_transform = Transform3D(Basis(Vector3.UP, _yaw(_beam_dir)) * Basis.from_scale(Vector3(wide, 1.0, _beam_len)), origin)
	beam_mat().set_shader_parameter("len", _beam_len)
	beam_mat().set_shader_parameter("k", _beam_k)
	_beam_snd -= delta
	if on and _beam_snd <= 0.0:
		_beam_snd = 0.42
		Sfx.play("beam", 0.35, 1.25)
	var end := origin + _beam_dir * (_beam_len - 0.2)
	if randf() < delta * 24.0:
		Fx.magic(end, ICE, 3)
	_beam_t -= delta
	if not on or _beam_t > 0.0:
		return
	_beam_t = BEAM_TICK
	h.arcane = maxf(0.0, h.arcane - 0.12)   # (a charge makes it wider for a second or two)
	var share := BEAM_RATE * h.shots_per_second * BEAM_TICK
	var cut := 0
	for a in _foes():
		if not Enemy.in_strip(a.global_position, h.global_position, _beam_dir, _beam_len + 0.6, BEAM_W * 2.0 * (1.0 + 0.4 * h.arcane), a.body_r()):
			continue
		cut += 1
		_strike(a, share, _beam_dir, 0.6, 1.1)
		if not is_instance_valid(a) or a.dead or not a is Enemy:
			continue
		(a as Enemy).chill(1.5)
		var key := a.get_instance_id()
		_cold[key] = float(_cold.get(key, 0.0)) + BEAM_TICK
		if float(_cold[key]) >= BEAM_FREEZE and _plain(a):
			_cold[key] = -1.6   # (thaws, then it takes longer)
			(a as Enemy).freeze_solid(1.3)
	h._volleys += 1
	if h._volleys % 5 == 0:
		_side_shots(_beam_dir)
	_spike_t -= BEAM_TICK
	if _spike_t <= 0.0 and cut > 0:
		_spike_t = 0.4
		_winter_grow(_flat(h.global_position) + _beam_dir * randf_range(1.8, maxf(2.0, _beam_len - 0.4)) + _beam_dir.cross(Vector3.UP) * randf_range(-0.7, 0.7))


func _winter_grow(at: Vector3) -> void:
	if _walled(at, 0.4):
		return
	var pick: Dictionary = _spikes[0]
	for s: Dictionary in _spikes:
		if s.left < pick.left:
			pick = s
	pick.left = SPIKE_LIFE
	pick.age = 0.0
	var n: Node3D = pick.node
	n.visible = true
	n.global_position = at
	n.rotation.y = randf() * TAU
	Fx.magic(at + Vector3.UP * 0.4, ICE, 8)
	Sfx.play("crack", 0.3, 1.5)


func _winter_spikes(delta: float) -> void:
	for s: Dictionary in _spikes:
		if s.left <= 0.0:
			continue
		s.left -= delta
		s.age += delta
		var n: Node3D = s.node
		if s.left <= 0.0:
			n.visible = false
			continue
		var up := minf(1.0, s.age / 0.1)
		n.scale = Vector3.ONE * (up + 0.25 * sin(PI * minf(1.0, s.age / 0.22))) * clampf(s.left / 0.3, 0.05, 1.0)
		for a in _foes_near(n.global_position, 0.65):
			if _ready_for(a, 0.6):
				_strike(a, 0.35, a.global_position - n.global_position, 2.0, 1.0)
				if is_instance_valid(a) and not a.dead and a is Enemy:
					(a as Enemy).chill(1.5)


# --- 9. the Warden's Hydra ---
## Five heads on chains stand behind him and strike by themselves, each at a foe of its own.

const HYDRA_HIT := 0.62
const HYDRA_FAR := 1.6      # metres past his chain's reach
const HYDRA_LINKS := 10
const HYDRA_FAN := [-1.5, -0.75, 0.0, 0.75, 1.5]
const HYDRA_OUT := 0.1
const HYDRA_HOLD := 0.06
const HYDRA_BACK := 0.24
var _heads: Array = []
var _neck: MultiMesh

func _hydra_reach() -> float:
	return h.chain_reach + HYDRA_FAR


func _hydra_make() -> void:
	for i in HYDRA_FAN.size():
		var n := Node3D.new()
		add_child(n)
		_piece("FHead", 0.92 if i != 2 else 1.1, n)
		n.global_position = h.global_position + Vector3.UP * 2.0
		_heads.append({"node": n, "t": -1.0, "wait": 0.15 * i, "foe": null, "to": Vector3.ZERO, "bit": false, "face": 0.0})
	_neck = _chain_mesh(HYDRA_LINKS * HYDRA_FAN.size(), Color(0.25, 0.95, 0.75))


func _chain_mesh(n: int, glow: Color) -> MultiMesh:
	var mmi := chain_drawing(n, glow)
	add_child(mmi)
	return mmi.multimesh


## The Warden's chain's own links, `n` of them, as one drawing.
static func chain_drawing(n: int, glow: Color) -> MultiMeshInstance3D:
	ChainLash._meshes()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ChainLash._link
	mm.instance_count = n
	for i in n:
		mm.set_instance_color(i, ChainLash.IRON.lerp(glow, 0.22))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := ChainLash._iron_mat.duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.3
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 8, 40))
	return mmi


## One of each kind of thing form `form_id` draws, under `spot` (form_warm.gd draws them tiny
## before the form is made).
static func samples(form_id: String, spot: Node3D) -> void:
	var piece: String = {"form_ballista": "FBolt", "form_titan": "FBlade", "form_aegis": "FShield", "form_splitter": "FAxe",
			"form_thunder": "FThunder", "form_winter": "FIce", "form_hydra": "FHead", "form_moon": "FBall"}.get(form_id, "")
	if piece != "":
		_sample(spot, mesh(piece), skin())
	U.floor_quad(spot, Vector2.ONE, U.unlit(Color(1.0, 0.6, 0.3, 0.5), U.soft_circle()), Vector3.ZERO)
	match form_id:
		"form_star":
			sun(spot)
		"form_winter":
			_sample(spot, QuadMesh.new(), beam_mat())
		"form_shadows":
			_sample(spot, BoxMesh.new(), ShadowStep.material())
		"form_hydra", "form_moon":
			var mmi := chain_drawing(2, Color(0.3, 0.95, 0.8))
			for i in 2:
				mmi.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, 0, i * 0.2)))
			spot.add_child(mmi)


static func _sample(spot: Node3D, m: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot.add_child(mi)


## Links along a bend from `a` over `c` to `b`.
static func _lay(mm: MultiMesh, first: int, n: int, a: Vector3, c: Vector3, b: Vector3, thick := 1.0) -> void:
	for i in n:
		var k := (i + 0.5) / n
		var p := a.lerp(c, k).lerp(c.lerp(b, k), k)
		var t := (c - a).lerp(b - c, k)
		var len := maxf(a.distance_to(c) + c.distance_to(b), 0.1) / n
		t = t.normalized() if t.length_squared() > 0.0001 else Vector3.FORWARD
		var up := Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT
		var bs := Basis.looking_at(t, up) * Basis(Vector3.FORWARD, PI * 0.5 * float(i % 2)) * Basis.from_scale(Vector3(thick, thick, clampf(len / ChainLash.LINK_GAP, 0.6, 2.2) * 1.45))
		mm.set_instance_transform(first + i, Transform3D(bs, p))


func _hydra_tick(delta: float) -> void:
	var foes: Array[Actor] = []
	if _fighting():
		foes = _foes_near(h.global_position, _hydra_reach())
	var root := h.global_position + Vector3.UP * 1.0
	var face := _yaw(-h.global_transform.basis.z)
	for i in _heads.size():
		var s: Dictionary = _heads[i]
		var n: Node3D = s.node
		var sway := _clock * 2.1 + i * 1.7
		var a: float = face + PI + (HYDRA_FAN[i] as float)
		var home := h.global_position + Vector3(sin(a), 0, cos(a)) * (1.4 + 0.1 * sin(sway)) + Vector3.UP * (1.8 + 0.5 * cos(HYDRA_FAN[i]) + 0.12 * sin(sway * 1.3))
		var foe: Actor = foes[i % foes.size()] if not foes.is_empty() else null
		var look := face
		var at := n.global_position
		if s.t >= 0.0:
			s.t += delta
			if is_instance_valid(s.foe) and not s.bit:
				s.to = (s.foe as Actor).center() + Vector3.UP * 0.15
			var to: Vector3 = s.to
			look = _yaw(to - home)
			if s.t < HYDRA_OUT:
				at = home.lerp(to, s.t / HYDRA_OUT)
			elif s.t < HYDRA_OUT + HYDRA_HOLD:
				at = to
				if not s.bit:
					s.bit = true
					_hydra_bite(s.foe, to - home)
			elif s.t < HYDRA_OUT + HYDRA_HOLD + HYDRA_BACK:
				at = to.lerp(home, _titan_ease((s.t - HYDRA_OUT - HYDRA_HOLD) / HYDRA_BACK))
			else:
				s.t = -1.0
		else:
			at = at.lerp(home, 1.0 - exp(-14.0 * delta))
			if foe:
				look = _yaw(foe.global_position - at)
			s.wait -= delta * (1.0 if _hold_still() else 0.45)
			if foe and s.wait <= 0.0:
				s.wait = 1.25 / maxf(h.shots_per_second, 0.2) * randf_range(0.92, 1.08) - (HYDRA_OUT + HYDRA_HOLD + HYDRA_BACK) * 0.5
				s.t = 0.0
				s.foe = foe
				s.to = foe.center()
				s.bit = false
				Sfx.play("swing", 0.35, randf_range(1.0, 1.25))
				if i == 2:
					h.visual.attack()
					h.lashes += 1
					if h.lashes % 3 == 0:
						h._bone_storm(_flat(s.to - h.global_position).normalized(), root)
		s.face = lerp_angle(s.face, look, 1.0 - exp(-22.0 * delta))
		n.global_position = at
		n.rotation = Vector3(0.12 if s.t < 0.0 else 0.0, s.face, 0.1 * sin(sway))
		var back := at - Vector3(sin(s.face), 0, cos(s.face)) * 0.5
		var bend := root.lerp(back, 0.5) + Vector3.UP * (0.55 if s.t < 0.0 else 0.35) + Vector3(sin(a), 0, cos(a)) * (0.35 if s.t < 0.0 else 0.15)
		_lay(_neck, i * HYDRA_LINKS, HYDRA_LINKS, root, bend, back, 0.95)


func _hydra_bite(foe, dir: Vector3) -> void:
	if not is_instance_valid(foe) or not (foe as Actor).can_be_hit():
		return
	var a := foe as Actor
	var to := _flat(a.global_position - h.global_position)
	var push := 0.0
	if _plain(a):
		var pull := minf(1.1, maxf(0.0, to.length() - (h.radius + a.body_r() + 0.6)))
		push = sqrt(80.0 * pull) / Enemy.SHOVE if pull > 0.05 else 0.0
	_strike(a, HYDRA_HIT, -dir, push, 1.4)
	Sfx.play("hit", 0.5, 0.95)
	Game.shake(0.03)
	if is_instance_valid(a) and not a.dead and h.perks.has("iron_grip") and _plain(a):
		(a as Enemy).stagger(Hero.GRIP_TIME)


# --- 10. the Warden's Wrecking Moon ---
## A great skull on his chain that never stops going round him, reaching out to the nearest foe.

const MOON_HIT := 2.5
const MOON_FAR := 5.0
const MOON_NEAR := 1.7
const MOON_R := 0.95
const MOON_SPIN := 5.4      # radians a second
const MOON_LINKS := 14
var _moon: Node3D
var _moon_chain: MultiMesh
var _moon_a := 0.0
var _moon_far := MOON_NEAR
var _moon_dust := 0.0
var _moon_volley := 0.0

func _moon_make() -> void:
	_moon = Node3D.new()
	add_child(_moon)
	_piece("FBall", 0.95, _moon)
	_glow(_moon, 3.4, Color(0.3, 0.95, 0.85, 0.35), Vector3(0, -0.75, 0))
	_moon_chain = _chain_mesh(MOON_LINKS, Color(0.3, 0.9, 0.85))


func _moon_tick(delta: float) -> void:
	var fight := _fighting()
	var want := MOON_NEAR
	if fight:
		var near := _foes_near(h.global_position, MOON_FAR + MOON_R)
		if not near.is_empty():
			want = clampf(_flat(near[0].global_position - h.global_position).length(), MOON_NEAR, MOON_FAR)
	_moon_far = lerpf(_moon_far, want, 1.0 - exp(-5.0 * delta))
	var fast := (MOON_SPIN * sqrt(h.shots_per_second / 1.15) if fight else 1.6) * (1.0 if _hold_still() else 0.75)
	_moon_a = fmod(_moon_a + fast * delta, TAU)
	var out := Vector3(sin(_moon_a), 0, cos(_moon_a))
	var at := h.global_position + out * _moon_far
	at.x = clampf(at.x, -Room.HALF_W + 0.5, Room.HALF_W - 0.5)
	at.z = clampf(at.z, -Room.HALF_L + 0.5, Room.HALF_L - 0.5)
	at.y = h.global_position.y + 0.95
	_moon.global_position = at
	var along := Vector3(out.z, 0, -out.x)   # the way it is flying
	_moon.rotation = Vector3(0, _yaw(along), 0)
	var hand := h.global_position + Vector3.UP * 1.05
	_lay(_moon_chain, 0, MOON_LINKS, hand, hand.lerp(at, 0.5) + Vector3.UP * 0.15 - along * 0.25, at - (at - hand).normalized() * 0.5, 0.95)
	if not fight:
		return
	_shots_out(at, 1.1)
	_moon_dust -= delta
	if _moon_dust <= 0.0:
		_moon_dust = 0.09
		Fx.trail(at, Color(0.45, 1.0, 0.9))
	for a in _foes_near(at, MOON_R):
		if not _ready_for(a, 0.42):
			continue
		_strike(a, MOON_HIT, (along + out * 0.6), 8.0, 1.9)
		Sfx.play("hit", 0.8, 0.7)
		Sfx.play("slam", 0.2, 1.6)
		Game.shake(0.08)
		if is_instance_valid(a) and not a.dead and h.perks.has("iron_grip") and _plain(a):
			(a as Enemy).stagger(Hero.GRIP_TIME)
	_moon_volley -= delta
	if _moon_volley <= 0.0:
		_moon_volley = 1.0 / maxf(h.shots_per_second, 0.2)
		h._bone_storm(along, at)
