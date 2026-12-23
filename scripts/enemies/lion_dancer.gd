class_name LionDancer
extends Enemy
## The Lion Dancer (Lantern Night): two skeletons under one dance lion. It prances up, drops
## its head and shakes its tail while a ring shows where it will land, leaps over anything in
## between and comes down hard. Then it poses, snapping its jaw: hit it then. Beaten, the
## cloth flies off and the two dancers under it carry on.

enum Mode { PRANCE, CROUCH, LEAP, POSE }
const K := 0.84          # the sculpt's size
const CROUCH := 0.75
const LEAP := 0.55
const LAND_R := 1.45
const LAND_DAMAGE := 16.0
const HEIGHT := 1.9
const DANCER_HEALTH := 0.7

var _mode := Mode.PRANCE
var _t := 1.4            # seconds left in this mode
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _ph := 0.0
var _step := 0.0         # 0 standing .. 1 prancing
var _clack := 0.0
var _head: Node3D
var _jaw: Node3D
var _back: Node3D
var _legs: Array[Node3D] = []
var _side := 1.0
var _hero_at := Vector3.INF
var _hero_v := Vector3.ZERO   # how the hero is moving (metres a second, smoothed)


func _setup() -> void:
	die_sound = "die_snow"
	init_health(62.0)
	move_speed = 2.7
	contact_damage = 11.0
	swipe_time = 0.45
	drop_chance = 0.1
	radius = 0.65
	center_height = 0.8
	knockback_scale = 0.6
	_side = 1.0 if randf() < 0.5 else -1.0
	var skin := LanternDress.sheet(false, "foes2")
	visual = PartVisual.new()
	visual.foe = true
	add_child(visual)
	var parts := [["LHead", Vector3(0, 0.84, 0.70)], ["LJaw", Vector3(0, 0.06, 0.12)], ["LBack", Vector3(0, 0.92, 0)],
		["LLeg", Vector3(0.2, 0.66, 0.5)], ["LLeg", Vector3(-0.2, 0.66, 0.5)], ["LLeg", Vector3(0.2, 0.66, -0.5)], ["LLeg", Vector3(-0.2, 0.66, -0.5)]]
	var worn := []
	for p: Array in parts:
		worn.append([LanternDress.part(p[0], "foes2"), skin, (p[1] as Vector3) * (K if p[0] != "LJaw" else 1.0), K if p[0] != "LJaw" else 1.0])
	var made := (visual as PartVisual).wear(worn)
	_head = made[0]
	_jaw = made[1]
	_jaw.get_parent().remove_child(_jaw)
	_head.add_child(_jaw)
	_back = made[2]
	for i in 4:
		_legs.append(made[3 + i])
	_add_blob()


func display_name() -> String:
	return "Lion Dancer"


func chunk_col() -> Color:
	return Color(1.0, 0.82, 0.45)


func _think(hero: Hero, delta: float) -> void:
	var to := hero.global_position - global_position
	to.y = 0.0
	if _hero_at != Vector3.INF and delta > 0.0:
		_hero_v = _hero_v.lerp(((hero.global_position - _hero_at) / delta).limit_length(5.0), minf(1.0, delta * 6.0))
	_hero_at = hero.global_position
	_t -= delta
	match _mode:
		Mode.PRANCE:
			# It comes in a curve, one side and then the other, like the dance.
			var side := to.normalized().cross(Vector3.UP) * _side * (0.75 if to.length() > 2.5 else 0.2)
			walk(to.normalized() + side, delta)
			if _t <= 0.0 and to.length() < 7.5 and not hidden_from_hero():
				_crouch(hero)
			elif _t <= -3.0:
				_t = 0.4
				_side = -_side
		Mode.CROUCH:
			stand(delta)
			face(_to - global_position, 14.0, delta)
			if _t <= 0.0:
				_mode = Mode.LEAP
				_t = LEAP
				_from = global_position
				Sfx.play("dash", 0.6, 0.7)
				Fx.dust(global_position, 8)
		Mode.LEAP:
			var k := clampf(1.0 - _t / LEAP, 0.0, 1.0)
			global_position = _from.lerp(_to, k)
			(visual as PartVisual).lift.position.y = sin(k * PI) * HEIGHT
			if _t <= 0.0:
				(visual as PartVisual).lift.position.y = 0.0
				_mode = Mode.POSE
				_t = 1.35
				_clack = 1.0
		Mode.POSE:
			stand(delta)
			face(to, 5.0, delta)
			if _t <= 0.0:
				_mode = Mode.PRANCE
				_t = randf_range(1.6, 2.6)
				_side = -_side


func _crouch(hero: Hero) -> void:
	# (where the hero will be: half of the way they are walking)
	var at := hero.global_position + _hero_v * 0.45
	at.y = global_position.y
	var way := at - global_position
	way.y = 0.0
	at = global_position + way.limit_length(6.5)
	at.x = clampf(at.x, -Room.HALF_W + 0.9, Room.HALF_W - 0.9)
	at.z = clampf(at.z, -Room.HALF_L + 1.0, Room.HALF_L - 1.0)
	if Room.current and not Room.current.is_walkable(at, radius):
		at = Room.current.resolve_move(global_position, at - global_position, radius)
	_to = at
	_mode = Mode.CROUCH
	_t = CROUCH
	Sfx.play("warn", 0.5)
	track(Telegraph.circle(at, LAND_R, CROUCH + LEAP, _land.bind(at), 0.4))


func _land(at: Vector3) -> void:
	if dead:
		return
	Fx.dust(at, 16)
	Fx.dust_ring(at, Color(1.0, 0.8, 0.5, 0.6), LAND_R, 22, 0.4)
	Fx.shockwave(at, Color(1.0, 0.7, 0.3), LAND_R, 0.3)
	Sfx.play("slam", 0.7, 1.15)
	Game.shake(0.16)
	var hero := Game.hero
	if hero != null and is_instance_valid(hero) and hero.can_be_hit():
		var d := hero.global_position - at
		d.y = 0.0
		if d.length() < LAND_R + hero.radius * 0.5:
			Game.hit_source = kind_name()
			hero.take_damage(LAND_DAMAGE * elite_mult(), d, 10.0)


## The dance: legs, head, tail and jaw (there are no bones to play an animation on).
func _liven(delta: float) -> void:
	super(delta)
	var v := visual as PartVisual
	v.rotation.x += 0.17 * WALK_LEAN * 0.8 * _live_step   # (it stands level: two dancers)
	var on := 1.0 if visual._moving and _frozen_left <= 0.0 else 0.0
	_step = move_toward(_step, on, delta * 5.0)
	_ph += delta * lerpf(2.4, 11.5, _step)
	var s := sin(_ph)
	var crouch := 0.0
	var air := 0.0
	if _mode == Mode.CROUCH:
		crouch = clampf(minf((CROUCH - _t) / 0.18, 1.0), 0.0, 1.0)
	elif _mode == Mode.LEAP:
		air = 1.0
	for i in 4:
		var front := i < 2
		var swing := s if i in [0, 3] else -s
		var want := swing * 0.75 * _step + (-1.0 if front else 1.0) * air * 1.1 + (0.45 if front else -0.35) * crouch
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, want, minf(1.0, delta * 22.0))
	var bow := crouch * 0.24
	_back.rotation = Vector3(bow - air * 0.25, sin(_ph * 0.5) * 0.10 * _step + sin(_ph * 9.0) * 0.12 * crouch, s * 0.05 * _step)
	_back.position.y = (0.92 - bow * 0.35) * K + absf(s) * 0.05 * _step
	_head.position = Vector3(sin(_ph * 0.5) * 0.08 * _step, 0.84 - bow * 1.5 + air * 0.12 + absf(cos(_ph)) * 0.10 * _step, 0.70) * K
	_head.rotation = Vector3(-air * 0.35 + bow * 0.6, sin(_ph * 0.5) * 0.28 * _step, sin(_ph * 0.5 + 0.6) * 0.20 * (0.35 + 0.65 * _step))
	# The jaw: it claps as it prances, hangs open in the air, snaps three times in the pose.
	var open := 0.12 + 0.30 * maxf(0.0, s) * _step + air * 0.6 + crouch * 0.05
	if _mode == Mode.POSE:
		var u := 1.35 - _t
		open = 0.65 * absf(sin(u * 8.5)) if u < 1.15 else 0.1
		_head.rotation.z = sin(u * 5.0) * 0.22
		_head.position.y += 0.10 * K
		var beat := int(u * 8.5 / PI)
		if beat != int(_clack) and u < 1.15 and beat > 0:
			_clack = beat
			Sfx.play("clack", 0.35, 0.8 + 0.1 * beat)
	_jaw.rotation.x = open


func _posed(_kind: String, _on: bool) -> void:
	pass


## The cloth flies off and the two dancers under it fight on.
func _on_death() -> void:
	(visual as PartVisual).lift.position.y = 0.0
	if not _crumbling and Game.state == Game.State.PLAYING and Room.current:
		var side := global_basis.x
		for k: float in [-1.0, 1.0]:
			var off := side * k * 0.75
			var spot := Room.current.resolve_move(global_position, off, 0.4)
			var m := Game.spawn_enemy("m", global_position + side * k * 0.1)
			m.init_health(m.max_health * DANCER_HEALTH)
			m._spawn_timer = 0.3
			m.drop_chance = 0.0
			m.rotation.y = rotation.y
			m.create_tween().tween_property(m, "global_position", Vector3(spot.x, m.global_position.y, spot.z), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		Fx._burst(center(), 16, Color(1.0, 0.75, 0.25, 0.95), 0.16, 5.5, 0.7, 6.0)
		Fx._burst(center(), 10, Color(0.95, 0.35, 0.2, 0.95), 0.16, 4.5, 0.7, 6.0)
	super()
