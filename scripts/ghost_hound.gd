class_name GhostHound
extends Node3D
## One of the four hounds the hunting horn calls (hunt_horn.gd): it picks a skeleton no other
## hound has, runs it down, leaps, and holds on. What it holds can't move or strike and takes
## more from the hero. On the Bone Stag the whole pack hangs on and brings it to bay.

const RUN := 13.0
const BITE := 1.15           # of the hero's damage
const BITE_BOSS := 0.6
const SHARE := 0.4           # at least this share of a plain skeleton's health
const HOLD := 0.85
const REACH := 1.9           # where it leaps from
const LEAP := 0.24
const SIZE := 1.0

enum Mode { COME, RUN, LEAP, HOLD, HOME }

static var all: Array[GhostHound] = []

var prey: Enemy
var _mode := Mode.COME
var _t := 0.0
var _i := 0
var _v: PartVisual
var _b := {}
var _ph := randf() * TAU
var _from := Vector3.ZERO
var _dir := Vector3.FORWARD
var _tug := 0.0
var _smoke := 0.0


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func come(at: Vector3, i: int) -> void:
	_i = i
	global_position = Room.current.resolve_move(at, Vector3.ZERO, 0.3) if Room.current else at
	_dir = -Game.hero.global_basis.z
	_v = PartVisual.new()
	add_child(_v)
	_v.scale = Vector3.ONE * Enemy.FOE_GROW * SIZE
	_b = build(_v)
	for m: MeshInstance3D in _v.find_children("*", "MeshInstance3D", true, false):
		m.material_override = HuntHall.ghost_mat(true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_t = 0.05 + 0.07 * i
	_turn(1.0)


## The hound's body: [body, neck and head, jaw, the four legs and what is below them].
static func build(v: PartVisual) -> Dictionary:
	var skin := HuntHall.sheet("pack")
	var worn := []
	for p: Array in [["DBody", Vector3.ZERO, 1.0], ["DHead", Vector3(0, 1.02, 0.58), 1.15], ["DJaw", Vector3(0, 0.215, 0.38), 1.0],
			["DLegF", Vector3(0.15, 0.88, 0.50), 1.0], ["DLegF", Vector3(-0.15, 0.88, 0.50), 1.0],
			["DLegB", Vector3(0.14, 0.94, -0.54), 1.0], ["DLegB", Vector3(-0.14, 0.94, -0.54), 1.0],
			["DShinF", Vector3(0, -0.36, -0.09), 1.0], ["DShinF", Vector3(0, -0.36, -0.09), 1.0],
			["DShinB", Vector3(0, -0.51, -0.14), 1.0], ["DShinB", Vector3(0, -0.51, -0.14), 1.0]]:
		worn.append([HuntHall.part(p[0], "pack"), skin, p[1], p[2]])
	var m := v.wear(worn)
	(m[2] as Node3D).reparent(m[1], false)
	for i in 4:
		(m[7 + i] as Node3D).reparent(m[3 + i], false)
	return {"body": m[0], "head": m[1], "jaw": m[2], "legs": [m[3], m[4], m[5], m[6]], "shins": [m[7], m[8], m[9], m[10]]}


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAYING and _mode != Mode.HOME:
		return
	delta = GameClock.step(delta)
	_t -= delta
	match _mode:
		Mode.COME:
			_v.visible = _t <= 0.0
			if _t <= 0.0:
				Fx.magic(global_position + Vector3.UP * 0.6, HuntHorn.MINT, 8)
				_mode = Mode.RUN
		Mode.RUN:
			_run(delta)
		Mode.LEAP:
			if not _has_prey():
				_mode = Mode.RUN
				return
			var u := clampf(1.0 - _t / LEAP, 0.0, 1.0)
			global_position = _from.lerp(_seat(), u)
			_v.lift.position.y = 2.6 * u * (1.0 - u)
			if u >= 1.0:
				_bite()
		Mode.HOLD:
			if not _has_prey():
				_v.lift.position.y = 0.0
				_mode = Mode.RUN
				return
			global_position = _seat()
			_tug += delta * 26.0
			_dir = _flat(prey.global_position - global_position)
			if _t <= 0.0:
				if prey is HallFoe or prey.is_boss:
					_bite()
				else:
					prey = null
					_mode = Mode.RUN
		Mode.HOME:
			global_position += _dir * RUN * delta
			_v.scale = Vector3.ONE * Enemy.FOE_GROW * SIZE * clampf(_t / 0.35, 0.02, 1.0)
			if _t <= 0.0:
				queue_free()
				return
	_turn(minf(1.0, delta * 12.0))
	_pose(delta)
	_smoke -= delta
	if _smoke <= 0.0 and _v.visible and (_mode == Mode.RUN or _mode == Mode.LEAP):
		_smoke = 0.11
		Fx.magic(global_position + Vector3.UP * 0.5, HuntHorn.MINT, 1)


static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length_squared() > 0.0001 else Vector3.FORWARD


func _turn(k: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-_dir.x, -_dir.z), k)


func _has_prey() -> bool:
	return is_instance_valid(prey) and not prey.dead and prey.can_be_hit()


## Beside what it holds: on the side it came from.
func _seat() -> Vector3:
	if prey.is_boss or prey is HallFoe:
		# (the whole pack hangs on: each at its own corner of it)
		var a: float = [0.75, -0.75, 2.3, -2.3][_i % 4]
		return prey.global_position + prey.global_basis.orthonormalized() * Vector3(sin(a), 0, -cos(a)) * (prey.body_r() + 0.95)
	return prey.global_position - _dir * (prey.body_r() + 0.55)


func _run(delta: float) -> void:
	_v.lift.position.y = move_toward(_v.lift.position.y, 0.0, delta * 8.0)
	if not _has_prey() or _taken(prey):
		prey = _pick()
	var hero := Game.hero
	if prey == null:
		# (nobody left to hunt: it runs a ring round the hero)
		var a := Time.get_ticks_msec() * 0.0035 + _i * TAU / HuntHorn.PACK
		var to := hero.global_position + Vector3(cos(a), 0, sin(a)) * 2.9 - global_position
		to.y = 0.0
		if to.length() > 0.1:
			_dir = to.normalized()
			global_position += _dir * minf(RUN * 0.8 * delta, to.length())
		return
	var d := prey.global_position - global_position
	d.y = 0.0
	_dir = _flat(d)
	if d.length() <= REACH + prey.body_r():
		_mode = Mode.LEAP
		_t = LEAP
		_from = global_position
		return
	global_position += _dir * RUN * delta   # (a ghost: through trees and walls)


## The nearest to the hero that no hound has; the Bone Stag is everyone's.
func _pick() -> Enemy:
	var best: Enemy = null
	var least := 1e9
	for a: Actor in Actor.all:
		if not a is Enemy or not a.can_be_hit() or a is Jackalope:
			continue   # (the prey is the hero's own to catch)
		var e := a as Enemy
		if _taken(e):
			continue
		var d := e.global_position.distance_to(Game.hero.global_position) + 0.35 * e.global_position.distance_to(global_position)
		if e is BoneStag and not HuntHorn.brought:
			d -= 8.0
		if d < least and d < 14.0:
			least = d
			best = e
	return best


func _taken(e: Enemy) -> bool:
	if e.is_boss or e is HallFoe:
		return false
	for h in all:
		if h != self and h.prey == e and (h._mode == Mode.HOLD or h._mode == Mode.LEAP):
			return true
	return false


func _bite() -> void:
	_mode = Mode.HOLD
	_t = HOLD
	_v.lift.position.y = 0.0
	var e := prey
	var big := e.is_boss or e is HallFoe
	Sfx.play("bones", 0.4, randf_range(1.2, 1.4))
	Fx.hit_burst(e.center(), 1.1, HuntHorn.MINT)
	var plain := e.one_shots() and not big
	Enemy.special_hit = plain
	Enemy.special_share = SHARE if plain else 0.0
	if not big:
		e.stagger(HOLD + 0.1)
		e.held_left = HOLD + 0.1
	e.take_damage(Game.hero.damage * (BITE_BOSS if big else BITE) * Game.chain_damage(), _dir, 0.0)
	Enemy.special_hit = false
	Enemy.special_share = 0.0
	if is_instance_valid(e) and not e.dead and e is BoneStag and not HuntHorn.brought:
		if (e as BoneStag).bayed():
			HuntHorn.brought = true
			Sfx.play("hound", 0.9, 0.92)


func go_home() -> void:
	if _mode == Mode.HOME:
		return
	_mode = Mode.HOME
	_t = 0.6
	prey = null
	_v.visible = true
	_v.lift.position.y = 0.0
	if Game.hero and is_instance_valid(Game.hero):
		_dir = _flat(global_position - Game.hero.global_position).rotated(Vector3.UP, 0.4 * (1 if _i % 2 == 0 else -1))


## A running hound's body at `ph` of its stride.
static func stride(v: PartVisual, b: Dictionary, ph: float) -> void:
	var s := sin(ph)
	v.lift.rotation.x = 0.16 * s
	v._model.position.y = 0.12 * absf(s)
	(b.head as Node3D).rotation = Vector3(0.18 - 0.12 * s, 0, 0)
	(b.jaw as Node3D).rotation.x = 0.55
	for i in 4:
		var front := i < 2
		var q := ph + (0.0 if front else PI) + 0.45 * (i % 2)
		(b.legs[i] as Node3D).rotation.x = -0.95 * sin(q)
		(b.shins[i] as Node3D).rotation.x = (1.1 if front else -0.9) * maxf(0.0, cos(q))


func _pose(delta: float) -> void:
	var run := 1.0 if _mode != Mode.HOLD else 0.0
	_ph += delta * 19.0 * run
	if _mode != Mode.HOLD and _mode != Mode.LEAP:
		stride(_v, _b, _ph)
		return
	var s := sin(_ph)
	var tug := sin(_tug) * (1.0 - run)
	_v.lift.rotation.x = 0.16 * s * run - (0.5 if _mode == Mode.LEAP else 0.0) + 0.14 * (1.0 - run) + 0.05 * tug
	_v._model.position.y = 0.12 * absf(s) * run
	(_b.head as Node3D).rotation = Vector3(0.18 - 0.12 * s * run + 0.12 * tug, 0.22 * tug, 0.3 * tug)
	(_b.jaw as Node3D).rotation.x = 0.45 * run + 0.1
	for i in 4:
		var front := i < 2
		var leg: Node3D = _b.legs[i]
		var shin: Node3D = _b.shins[i]
		if _mode == Mode.LEAP:
			leg.rotation.x = -1.0 if front else 0.9
			shin.rotation.x = 0.3 if front else -0.2
		else:
			leg.rotation.x = -0.5 if front else 0.45
			shin.rotation.x = 0.25 if front else -0.25
