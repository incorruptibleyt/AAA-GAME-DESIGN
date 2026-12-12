class_name MoltenBoulder
extends Node3D
## Hard-pass fix 4a: the Cinder Colossus tears a boulder of molten rock out of the floor and
## hurls it (its own move; it used to charge like the Skeleton King). The boulder rolls
## straight and fast, bounces off the walls and pillars a few times, and bursts where it
## stops. Its road shows on the floor ahead of it: the leg it is rolling and the next one,
## so every bounce is seen coming. Step off its road, or Grave Dash through it.

## Boulders rolling now (the test robot steps out of their way; the Colossus's fall stops them).
static var all: Array[MoltenBoulder] = []

const R := 0.85              # its radius
const SPEED := 9.5           # metres a second
const HIT := 20.0            # a hit as hard as the old Burning Rush's
const BURST_R := 2.0
const BURST_HIT := 16.0
const WARN := 1.0            # its first leg shows this long before it is thrown
const STEP := 0.1            # path planning step (metres)
const HOT := Color(1.0, 0.5, 0.15)
const FIRE_SIZE := Vector3(R * 1.3, R * 1.7, 1.0)   # its crown of flame

## The road: [{"from": Vector3, "dir": Vector3, "len": float}], the last leg ends where it bursts.
var legs: Array = []
var dir := Vector3.FORWARD   # the way it rolls now
var finished := false
var _leg := -1               # -1 while it rises out of the floor
var _along := 0.0
var _t := 0.0
var _ball: Node3D
var _under: MeshInstance3D
var _fire: MeshInstance3D
var _edge: MeshInstance3D
var _hit_cd := 0.0
var _source := ""
var _marks: Array[Telegraph] = []
var _perfect_leg := -2       # the leg that already gave a PERFECT dodge (one a leg)


## A boulder at `at`, thrown along `d` (it bounces `bounces` times), from `source` (for the
## death screen). Its first leg's strip fills for WARN seconds while it rises; then it rolls.
static func hurl(at: Vector3, d: Vector3, bounces: int, source: String, bodies := []) -> MoltenBoulder:
	var parent: Node = Room.current if Room.current else Game.world
	if parent == null:
		return null
	var b := MoltenBoulder.new()
	b._source = source
	parent.add_child(b)
	at.y = 0.0
	b.global_position = at
	b.legs = plan(at, d, bounces, bodies)
	b._build()
	all.append(b)
	if not b.legs.is_empty():
		b._mark(0, WARN)
		b._mark(1, WARN + b.legs[0].len / SPEED)
	Fx.floor_cracks(at, HOT, R * 1.8, 1.4, 0.6)
	Fx.dust(at, 16)
	Sfx.play("ignite", 0.7)
	return b


## The road from `from` along `d`: straight on until a wall, a pillar or one of `bodies`
## ({pos, r}: the Colossus itself), where it bounces off a little crooked (rough rock: it never
## comes straight back the way it came), `bounces` times; the last leg ends at the next one.
static func plan(from: Vector3, d: Vector3, bounces: int, bodies := []) -> Array:
	var out := []
	var room := Room.current
	var blocks: Array = bodies.duplicate()
	if room:
		for o: Dictionary in room.obstacles:
			if not o.has("pit"):
				blocks.append(o)
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	var p := from
	var leg_from := from
	var leg_len := 0.0
	var total := 0.0
	var hw := Room.HALF_W - R
	var hl := Room.HALF_L - R
	while total < 46.0:
		var q := p + d * STEP
		var n := Vector3.ZERO
		if absf(q.x) > hw:
			n.x = -signf(q.x)
		if absf(q.z) > hl:
			n.z = -signf(q.z)
		if n == Vector3.ZERO:
			for o: Dictionary in blocks:
				var away: Vector3 = q - o.pos
				away.y = 0.0
				var m: float = float(o.r) + R
				if away.length_squared() < m * m and away.length() > 0.01 and d.dot(away) < 0.0:
					n = away.normalized()
					break
		if n != Vector3.ZERO and leg_len < 0.3 and total > 0.0:
			n = Vector3.ZERO   # (just bounced: let it clear the wall first)
		if n != Vector3.ZERO:
			n = n.normalized()
			if leg_len > 0.3:
				out.append({"from": leg_from, "dir": (p - leg_from).normalized(), "len": leg_len})
				if out.size() > bounces:
					return out
			d = (d - 2.0 * d.dot(n) * n).normalized()
			var turn := randf_range(0.2, 0.4) * (1.0 if randf() < 0.5 else -1.0)
			var bent := d.rotated(Vector3.UP, turn)
			if bent.dot(n) < 0.35:
				bent = d.rotated(Vector3.UP, -turn)
			if bent.dot(n) >= 0.35:
				d = bent
			leg_from = p
			leg_len = 0.0
			continue
		p = q
		leg_len += STEP
		total += STEP
	if leg_len > 0.3:
		out.append({"from": leg_from, "dir": (p - leg_from).normalized(), "len": leg_len})
	return out


func _build() -> void:
	# Its body: a ball of black basalt split by glowing seams, rolling over a pool of its own
	# light with the danger edge round it (as every enemy shot has).
	_ball = Node3D.new()
	add_child(_ball)
	_ball.position = Vector3(0, R, 0)
	# Molten rock inside, a shell of black basalt plates over it with the lava glowing through
	# the gaps between them.
	U.sphere(_ball, R * 0.9, BossBodies._m("lava_hot"))
	var plates := 12
	for i in plates:
		var y := 1.0 - 2.0 * (i + 0.5) / plates   # (points spread evenly round a ball)
		var ring := sqrt(maxf(0.0, 1.0 - y * y))
		var a := i * 2.39996
		var n := Vector3(cos(a) * ring, y, sin(a) * ring).normalized()
		var plate := U.box(_ball, Vector3(R * 0.56, R * 0.56, 0.26), BossBodies._m("basalt"), n * R * 0.82)
		var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		plate.basis = Basis.looking_at(-n, up).rotated(n, i * 0.7)
	_under = U.floor_quad(self, Vector2(R * 3.4, R * 3.4), U.unlit(Color(1.0, 0.45, 0.1, 0.75), U.soft_circle()).duplicate(), Vector3(0, 0.05, 0))
	# (a crown of flame that doesn't roll with it: a fresh critic found the plain ball "a small
	# dark ball lost on the brown floor")
	_fire = Fx.flame(self, Vector2(R * 1.3, R * 1.7), Vector3(0, R * 1.25, 0))
	_fire.scale = FIRE_SIZE * 0.2
	_edge = ShotLook.danger_outline(self, Vector2(R * 2.2, R * 2.2), true, 0.09, 0.06)
	ShotLook.danger_outline_set(_edge, 1.0)
	_ball.scale = Vector3.ONE * 0.2


func _exit_tree() -> void:
	all.erase(self)
	for t in _marks:
		if is_instance_valid(t):
			t.cancel()


## Show leg `i`'s road on the floor, filling for `seconds` (until the boulder starts it).
func _mark(i: int, seconds: float) -> void:
	if i < 0 or i >= legs.size():
		return
	var l: Dictionary = legs[i]
	var t := Telegraph.line(l.from, l.dir, float(l.len) + R, R * 2.2, maxf(seconds, 0.3), Callable(), 0.5 if i == 0 else 0.25)
	t.perfectable = false   # (its road is no hit: the PERFECT is for the boulder itself, time_to_hit)
	_marks.append(t)


## Seconds until it rolls into `pos` (radius `r`) on the leg it is on (INF: it won't). The
## hero's Grave Dash asks, as of an enemy shot: a dash through the boulder is a PERFECT.
## One PERFECT dodge a leg: dashing about while it passes isn't a new dodge each time
## (the first robot fights got 27-60 PERFECTs a fight off it, ending them in 18 s).
func time_to_hit(pos: Vector3, r: float) -> float:
	if finished or _leg < 0 or _perfect_leg == _leg:
		return INF
	var rel := pos - global_position
	rel.y = 0.0
	var along := rel.dot(dir)
	if along < 0.0:   # (beside it or behind it: it is already passing)
		return INF
	if (rel - dir * along).length() > R + r:
		return INF
	return maxf(0.0, along - (R + r)) / SPEED


## The hero dodged it as it came: no more PERFECTs off this leg.
func perfect_taken() -> void:
	_perfect_leg = _leg


## The Colossus fell: it cracks apart where it is, harmless.
func crumble() -> void:
	if finished:
		return
	finished = true
	Fx.dust(global_position, 18)
	Fx.magic(global_position + Vector3.UP * R, HOT, 16)
	queue_free()


func _process(delta: float) -> void:
	delta = GameClock.step(delta)   # (the hero's clock, as every hazard since hard-pass fix 1a)
	if finished or Game.state != Game.State.PLAYING:
		return
	_t += delta
	_hit_cd -= delta
	ShotLook.danger_outline_set(_edge, 1.0)
	if _leg < 0:
		# It rises out of the floor while its first strip fills.
		_ball.scale = Vector3.ONE * lerpf(0.2, 1.0, minf(_t / WARN, 1.0))
		_fire.scale = FIRE_SIZE * _ball.scale.x   # (Fx.flame keeps its size in its scale)
		_ball.rotate_y(delta * 2.0)
		if randf() < delta * 10.0:
			Fx.magic(global_position + Vector3.UP * R, HOT, 2)
		if _t >= WARN:
			if legs.is_empty():
				_burst()
				return
			_leg = 0
			_along = 0.0
			dir = legs[0].dir
			Sfx.play("boom", 0.5, 0.7)
			Game.shake(0.15)
		return
	var l: Dictionary = legs[_leg]
	_along += SPEED * delta
	if _along >= float(l.len):
		var over := _along - float(l.len)
		global_position = l.from + l.dir * float(l.len)
		_leg += 1
		if _leg >= legs.size():
			_burst()
			return
		# A bounce: dust and a thud where it struck, and the leg after next shows.
		Fx.dust(global_position, 14)
		Fx.impact(global_position + Vector3.UP * R, HOT, 0.9)
		Sfx.play("boom", 0.4, 1.2)
		Game.shake(0.1)
		l = legs[_leg]
		dir = l.dir
		_along = over
		_mark(_leg + 1, float(l.len) / SPEED)
	global_position = l.from + l.dir * _along
	# It rolls: turning about the axis across its way, as fast as it travels.
	var axis: Vector3 = (l.dir as Vector3).cross(Vector3.DOWN).normalized()
	if axis.length() > 0.1:
		_ball.global_rotate(axis, SPEED * delta / R)
	if randf() < delta * 14.0:
		Fx.magic(global_position + Vector3.UP * 0.3, HOT, 2)
	var hero := Game.hero
	if hero == null or hero.dead or _hit_cd > 0.0:
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	if d.length() < R + hero.radius * 0.6:
		_hit_cd = 0.6
		Game.hit_source = _source
		var away: Vector3 = d.normalized() if d.length() > 0.05 else (l.dir as Vector3).cross(Vector3.UP)
		hero.take_damage(HIT, away, 10.0)


## It stops and bursts: a short circle warning where it lies, then fire.
func _burst() -> void:
	finished = true
	var at := global_position
	var src := _source
	Telegraph.circle(at, BURST_R, 0.6, func(): MoltenBoulder._blast(at, src))
	var tw := create_tween()
	tw.tween_property(_ball, "scale", Vector3.ONE * 1.25, 0.55)
	tw.parallel().tween_property(_fire, "scale", FIRE_SIZE * 1.6, 0.55)
	tw.tween_callback(queue_free)


static func _blast(at: Vector3, source: String) -> void:
	Fx.magic(at + Vector3.UP * 0.5, HOT, 30)
	Fx.shockwave(at, HOT, BURST_R)
	Fx.floor_cracks(at, HOT, BURST_R, 1.6, 0.8)
	Fx.bone_chunks(at + Vector3.UP * 0.6, 7, Color(0.16, 0.12, 0.11))
	Sfx.play("boom", 0.8)
	Game.shake(0.25)
	FirePatch.spawn(at, 1.1, 3.0)
	var hero := Game.hero
	if hero == null or hero.dead or Game.state != Game.State.PLAYING:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < BURST_R + hero.radius * 0.5:
		Game.hit_source = source
		hero.take_damage(BURST_HIT, d, 8.0)
