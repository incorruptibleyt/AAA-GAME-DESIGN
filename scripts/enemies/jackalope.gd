class_name Jackalope
extends Enemy
## The Jackalope (Hunter's Week): a bone hare with a deer's antlers, lit gold. It never fights.
## It sits up, thumps the floor and looks at the hero; when they come it is off, in long
## crooked hops from side to side, and after STAYS seconds it digs itself in and is gone.
## Caught, its antlers go into the hunting horn (hunt_horn.gd).

const STAYS := 9.0
const HOP := 0.30            # seconds in the air
const SIT := 0.17            # and on the ground between two hops
const LONG := 2.35           # metres a hop
const SHY := 5.2             # it lets the hero come this close
const BIG := 1.3
const TILT := [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3]

enum Mode { LOOK, HOP, SIT, DIG }

var _mode := Mode.LOOK
var _t := 1.6
var _left := STAYS
var _gone := false
var _b := {}
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _zig := 1.0
var _thump := 0.0
var _safe_until := 0.0
var _pose := {"rear": 0.0, "head": 0.0, "front": 0.0, "back": 0.0, "h": 0.0}
var _shine: MeshInstance3D
var _mark: MeshInstance3D   # the gold arrow over it


func _setup() -> void:
	die_sound = "die_thief"
	init_health(30.0)
	move_speed = 4.6
	contact_damage = 0.0
	drop_chance = 0.0
	radius = 0.42
	center_height = 0.6
	knockback_scale = 0.0
	_zig = 1.0 if randf() < 0.5 else -1.0
	var v := PartVisual.new()
	visual = v
	add_child(v)
	_b = build(v)
	v._model.scale = Vector3.ONE * BIG
	_shine = U.floor_quad(self, Vector2(2.8, 2.8), U.unlit(Color(1.0, 0.76, 0.3, 0.6), U.soft_circle()), Vector3(0, 0.04, 0))
	_shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.3
	cone.bottom_radius = 0.0
	cone.height = 0.5
	cone.radial_segments = 4
	cone.rings = 1
	_mark.mesh = cone
	_mark.material_override = HuntHall.gold_mat()
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)


static func build(v: PartVisual) -> Dictionary:
	var skin := HuntHall.sheet("pack")
	var worn := []
	for p: Array in [["JBody", Vector3.ZERO], ["JHead", Vector3(0, 0.60, 0.26)],
			["JLegF", Vector3(0.115, 0.40, 0.20)], ["JLegF", Vector3(-0.115, 0.40, 0.20)],
			["JLegB", Vector3(0.17, 0.40, -0.22)], ["JLegB", Vector3(-0.17, 0.40, -0.22)]]:
		worn.append([HuntHall.part(p[0], "pack"), skin, p[1], 1.0])
	var m := v.wear(worn)
	return {"body": m[0], "head": m[1], "legs": [m[2], m[3], m[4], m[5]]}


func display_name() -> String:
	return "Jackalope"


func kind_name() -> String:
	return "Jackalope"


func coin_value() -> int:
	return 6 + Game.strength_floor()


func can_be_hit() -> bool:
	return super.can_be_hit() and not _gone


func _think(hero: Hero, delta: float) -> void:
	visual.set_moving(false)
	_left -= delta
	_t -= delta
	var to := hero.global_position - global_position
	to.y = 0.0
	match _mode:
		Mode.LOOK:
			face(to, 8.0, delta)
			_thump += delta
			if _thump > 0.42:
				_thump = 0.0
				Fx.dust(global_position, 3)
				Sfx.play("hoof", 0.35, 1.7)
			if to.length() < SHY or _t <= 0.0:
				_hop(hero)
		Mode.HOP:
			var u := clampf(1.0 - _t / HOP, 0.0, 1.0)
			global_position = _from.lerp(_to, u)
			face(_to - _from, 22.0, delta)
			if u >= 1.0:
				Fx.dust(global_position, 3)
				Sfx.play("hoof", 0.25, randf_range(1.5, 1.8))
				_mode = Mode.SIT
				# (now and then it sits a little longer and looks back: that is the moment)
				_t = SIT if randf() > 0.24 else 0.55
		Mode.SIT:
			if _left <= 0.0:
				_dig()
				return
			if _t > 0.2:
				face(to, 12.0, delta)
			if _t <= 0.0:
				if to.length() > SHY + 2.6:
					_mode = Mode.LOOK
					_t = 1.2
				else:
					_hop(hero)
		Mode.DIG:
			if _t <= 0.0:
				_get_away()


## Off again: the way that takes it furthest from the hero, out of corners, and never twice
## to the same side.
func _hop(hero: Hero) -> void:
	_from = global_position
	_zig = -_zig
	var away := GhostHound._flat(global_position - hero.global_position)
	var best := -1e9
	_to = _from
	for t: float in TILT:
		var d := away.rotated(Vector3.UP, t)
		var p := Room.current.resolve_move(_from, d * LONG, radius) if Room.current else _from + d * LONG
		p.y = 0.0
		var far := p.distance_to(hero.global_position)
		var got := p.distance_to(_from)
		var room := minf(Room.HALF_W - absf(p.x), 2.0) + minf(Room.HALF_L - absf(p.z), 2.0)
		var way := far + got * 1.1 + room * 0.8 + (0.7 if signf(t) == _zig else 0.0) + randf() * 0.5
		if Room.zone == 0 and Room.is_hall() and not Room.current.is_walkable(p, radius):
			way -= 20.0
		if way > best:
			best = way
			_to = p
	_mode = Mode.HOP
	_t = HOP


## Struck, it is off at once. It takes three blows at least, one at a time: it is a chase,
## not one lucky volley.
func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if amount < Actor.KILL:
		if _live_t < _safe_until:
			return
		_safe_until = _live_t + 0.16
		amount = minf(amount, max_health * 0.34)
	super(amount, direction, 0.0, crit)
	if dead or _gone:
		return
	Fx.glints(center(), HuntHorn.GOLD, 5)
	if _mode == Mode.LOOK or _mode == Mode.SIT:
		_t = minf(_t, 0.06)


func stagger(seconds: float) -> void:
	super(minf(seconds, 0.35))


func _dig() -> void:
	_mode = Mode.DIG
	_t = 0.7
	Fx.floor_cracks(global_position, Color(0.5, 0.35, 0.18), 0.9, 1.2)
	Sfx.play("pff", 0.5, 1.2)


## Gone under the floor, and the room no longer waits for it.
func _get_away() -> void:
	if _gone:
		return
	_gone = true
	dead = true
	var tw := visual.create_tween()
	tw.tween_property(visual, "position:y", -1.9, 0.3)
	if _bar:
		_bar.queue_free()
	_shine.visible = false
	_mark.visible = false
	Fx.dust(global_position, 18)
	DamageNumber.word(self, "GOT AWAY!", Color(0.85, 0.82, 0.75), 0.9)
	Game.enemy_escaped(self)
	get_tree().create_timer(0.6, false).timeout.connect(queue_free)


func _on_death() -> void:
	var at := center()
	print("[hunt] Jackalope caught with %.1f s to go" % _left)
	Fx.magic(at, HuntHorn.GOLD, 26)
	Fx.bone_chunks(at, 8)
	Sfx.play("coin", 0.8, 1.2)
	if not HuntHorn.ready():
		Game.hud.callout("JACKALOPE CAUGHT!", HuntHorn.GOLD, true)   # (else the horn says it)
	last_blow = Vector3.ZERO
	super()


# ---------------------------------------------------------------- the body

func _liven(delta: float) -> void:
	super(delta)
	var v := visual as PartVisual
	v.rotation.x = 0.0
	v.rotation.z = 0.0
	var want := {"rear": 0.0, "head": 0.0, "front": 0.0, "back": 0.0, "h": 0.0}
	var quick := 14.0
	match _mode:
		Mode.LOOK:
			want.merge({"rear": 0.62, "head": -0.45, "front": -0.9, "back": 0.6 + (0.35 if _thump < 0.1 else 0.0)}, true)
		Mode.SIT:
			want.merge({"rear": 0.12 if _t < 0.2 else 0.4, "head": -0.1}, true)
		Mode.HOP:
			var u := clampf(1.0 - _t / HOP, 0.0, 1.0)
			_pose.h = 0.95 * 4.0 * u * (1.0 - u)
			want.merge({"h": _pose.h, "rear": lerpf(0.55, -0.5, u), "head": lerpf(-0.3, 0.3, u), "front": lerpf(-1.2, -0.5, u), "back": lerpf(1.25, -0.6, u)}, true)
			quick = 30.0
		Mode.DIG:
			want.merge({"rear": -0.55, "head": 0.5 + 0.3 * sin(_t * 40.0), "front": 0.9 * sin(_t * 34.0), "h": -0.25 * (1.0 - _t / 0.7)}, true)
			quick = 30.0
	for k: String in want:
		_pose[k] = lerpf(_pose[k], want[k], minf(1.0, delta * quick))
	# (it turns about its hind feet)
	v.lift.rotation.x = _pose.rear
	v.lift.position.y = _pose.h + 0.18 * maxf(0.0, _pose.rear) * 0.6
	(_b.head as Node3D).rotation.x = _pose.head + 0.04 * sin(_live_t * 9.0)
	for i in 4:
		(_b.legs[i] as Node3D).rotation.x = (_pose.front if i < 2 else _pose.back) + (0.12 if i % 2 == 0 else -0.06) * absf(_pose.rear)
	if _mark:
		_mark.visible = not _gone and not dead
		_mark.position.y = 2.75 + 0.16 * absf(sin(_live_t * 5.0))
		_mark.rotation.y = _live_t * 2.4
	if _shine:
		_shine.scale = Vector3.ONE * (1.0 + 0.12 * sin(_live_t * 6.0))
