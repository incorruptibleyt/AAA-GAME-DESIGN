class_name DragonDance
extends Node
## The Dragon Dance: Lantern Night's own rule, as the Moon Surge is the Blood Moon's and the
## Blizzard Frostfall's. Every EVERY seconds of fighting on the Lantern Rooftops a long paper
## dragon on poles comes in over the roof's edge and winds the length of the room. It is on
## the hero's side: the firecrackers hung under it burst among the skeletons it passes and
## never hurt the hero, and every skeleton that falls within BESIDE metres of it is worth an
## extra Paper Lantern. So fight beside it, and lead the skeletons into its way.

const EVERY := 17.0
const FIRST := 6.0          # the first one of a run comes this soon
const WARN := 1.4           # drums, before it shows
const HOOPS := 7
const GAP := 0.94           # metres between two hoops
const SPEED := 3.2
const HIGH := 1.62          # how high it is carried
const BESIDE := 3.0
const POP := 0.22           # seconds between two bangs
const POP_R := 1.45
const POP_HURT := 6.0       # times the floor's health scale
const GOLD := Color(1.0, 0.84, 0.42)
const SIZE := 0.95

static var instance: DragonDance

var on := false             # it is in the room
var _t := 0.0
var _warned := false
var _room: Room
var _body: Node3D
var _bits: Array[Node3D] = []
var _path: PackedVector3Array = []
var _len: PackedFloat32Array = []
var _s := 0.0
var _pop := 0.0
var _clock := 0.0
var _called := false


func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS


## Is `p` beside the dance (a skeleton that falls there pays an extra lantern)?
static func beside(p: Vector3) -> bool:
	return instance != null and instance.near(p) < BESIDE


static func _has(perk: String) -> bool:
	var h: Hero = Game.hero
	return h != null and is_instance_valid(h) and h.perks.has(perk)


## Seconds of fighting between two dances (Lead the Dance: sooner).
static func every() -> float:
	return EVERY * (1.0 - Upgrades.pct("lead_dance") if _has("lead_dance") else 1.0)


## How far `p` is from the nearest part of it (INF when it is not here).
func near(p: Vector3) -> float:
	var best := INF
	if on:
		for b in _bits:
			if is_instance_valid(b):
				best = minf(best, Vector2(b.global_position.x - p.x, b.global_position.z - p.z).length())
	return best


## A dance now (a blessing, the lab).
static func call_now() -> void:
	if instance and not instance.on:
		instance._called = true


func _process(delta: float) -> void:
	if Game.state == Game.State.PAUSED:
		return
	var room := Room.current
	var here: bool = Game.state == Game.State.PLAYING and Game.event != "" and Floors.lantern() \
			and room != null and is_instance_valid(room)
	if Game.state == Game.State.TITLE:
		_t = EVERY - FIRST   # a new run's first dance comes early, so it is met in the first room
	if room != _room or not here and Game.state == Game.State.TITLE:
		_room = room
		_end()
	if not here:
		return
	if on:
		_dance(delta)
		return
	if _called:
		_called = false
		_begin()
	elif Game.alive_enemies > 0 and not Game._in_boss_room():
		_t += delta
		if not _warned and _t >= every() - WARN:
			_warned = true
			Sfx.play("dance", 0.7)
		if _t >= every():
			_begin()


func _begin() -> void:
	_t = 0.0
	_warned = false
	_make_path()
	_make_body()
	_s = 0.0
	_clock = 0.0
	on = true
	Game.hud.callout("DRAGON DANCE! FIGHT BESIDE IT!", GOLD, true)
	Game.buzz(40)


func _end() -> void:
	on = false
	_warned = false
	if is_instance_valid(_body):
		_body.queue_free()
	_body = null
	_bits.clear()


# ---------------------------------------------------------------- where it goes

## In over one end of the roof and out over the other, winding, the way with the least in it.
func _make_path() -> void:
	var best: PackedVector3Array = []
	var least := INF
	var down := 1.0 if randf() < 0.65 else -1.0   # (mostly from the gate towards the player)
	var start := randf() * TAU
	for i in 10:
		var ph := start + i * TAU / 10.0
		var wide := 3.1 if i % 2 == 0 else 2.3
		var pts: PackedVector3Array = []
		var hits := 0.0
		for j in 61:
			var k := j / 60.0
			var z := lerpf(-Room.HALF_L - 3.0, Room.HALF_L + 3.0, k) * down
			var p := Vector3(sin(ph + k * TAU * 1.25) * wide, 0, z)
			if absf(z) < Room.HALF_L - 0.6 and not _room.is_walkable(p, 0.5):
				hits += 1.0
			pts.append(p)
		if hits < least:
			least = hits
			best = pts
	_path = best
	_len = PackedFloat32Array([0.0])
	for j in range(1, _path.size()):
		_len.append(_len[j - 1] + _path[j].distance_to(_path[j - 1]))


## The point `s` metres along (before and past the ends it runs on straight).
func _at(s: float) -> Vector3:
	var n := _path.size()
	if s <= 0.0:
		return _path[0] + (_path[0] - _path[1]).normalized() * -s
	if s >= _len[n - 1]:
		return _path[n - 1] + (_path[n - 1] - _path[n - 2]).normalized() * (s - _len[n - 1])
	var i := _len.bsearch(s)
	i = clampi(i, 1, n - 1)
	return _path[i - 1].lerp(_path[i], (s - _len[i - 1]) / maxf(0.0001, _len[i] - _len[i - 1]))


# ---------------------------------------------------------------- what it looks like

func _make_body() -> void:
	_body = Node3D.new()
	_room.add_child(_body)
	_bits.clear()
	for i in HOOPS + 2:
		var n := Node3D.new()
		_body.add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = LanternDress.part("PHead" if i == 0 else ("PTail" if i == HOOPS + 1 else "PHoop"), "dance")
		mi.material_override = LanternDress.sheet(true, "dance")
		mi.scale = Vector3.ONE * SIZE * (1.12 if i == 0 else (1.0 - 0.03 * i))
		n.add_child(mi)
		var pool := MeshInstance3D.new()   # its candle light on the tiles
		pool.mesh = _pool_mesh()
		pool.material_override = _pool_mat()
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.top_level = true
		n.add_child(pool)
		n.set_meta("pool", pool)
		_bits.append(n)
	if Game.graphics_level >= 1:
		var l := OmniLight3D.new()
		l.light_color = Color(0.75, 1.0, 0.8)
		l.omni_range = 5.0
		l.light_energy = 1.3
		l.shadow_enabled = false
		l.position = Vector3(0, -0.2, 0.9)
		_bits[0].add_child(l)
	_place(0.0)


static var _pm: QuadMesh
static var _pmat: StandardMaterial3D

static func _pool_mesh() -> QuadMesh:
	if _pm == null:
		_pm = QuadMesh.new()
		_pm.size = Vector2(3.6, 3.6)
		_pm.orientation = PlaneMesh.FACE_Y
	return _pm


static func _pool_mat() -> StandardMaterial3D:
	if _pmat == null:
		_pmat = StandardMaterial3D.new()
		_pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_pmat.albedo_texture = U.soft_circle()
		_pmat.albedo_color = Color(0.45, 0.8, 0.5, 0.2)
	return _pmat


func _place(delta: float) -> void:
	_clock += delta
	for i in _bits.size():
		var n := _bits[i]
		var s := _s - (0.0 if i == 0 else (0.98 + GAP * (i - 1)))
		var p := _at(s)
		var dir := _at(s + 0.3) - _at(s - 0.3)
		var beat := _clock * 5.2 - i * 0.75
		# Over the eaves at each end, then down to walking height.
		var out := smoothstep(Room.HALF_L - 2.0, Room.HALF_L + 0.6, absf(p.z))
		p.y = HIGH + 0.2 * sin(beat) + out * 1.9 + (0.12 if i == 0 else 0.0)
		n.position = p
		n.rotation = Vector3(-0.16 * cos(beat), atan2(dir.x, dir.z) + (0.22 * sin(_clock * 3.1) if i == 0 else 0.0), 0.14 * sin(beat * 0.5))
		var pool: MeshInstance3D = n.get_meta("pool")
		pool.global_position = Vector3(p.x, 0.045, p.z)
		pool.visible = absf(p.z) < Room.HALF_L - 0.3


# ---------------------------------------------------------------- what it does

func _dance(delta: float) -> void:
	_s += SPEED * delta
	_place(delta)
	if _s - GAP * (HOOPS + 1) > _len[_len.size() - 1]:
		_end()
		return
	_pop -= delta
	if _pop <= 0.0:
		_pop = POP * randf_range(0.7, 1.3)
		var n: Node3D = _bits[1 + randi() % HOOPS]
		if absf(n.position.z) < Room.HALF_L - 0.5:
			_bang(Vector3(n.position.x + randf_range(-0.45, 0.45), 0.0, n.position.z + randf_range(-0.45, 0.45)))


## A firecracker goes off at its feet.
func _bang(at: Vector3) -> void:
	var up := at + Vector3.UP * 0.45
	Fx._burst(up, 9, Color(1.0, 0.36, 0.2, 0.95), 0.17, 4.6, 0.6, 8.0, false, "shard")   # (red paper)
	Fx._burst(up, 5, Color(1.0, 0.9, 0.55, 0.95), 0.2, 3.0, 0.32, 0.0)
	Fx.hit_burst(up, 1.5, Color(1.0, 0.72, 0.3))
	Sfx.play("cracker", 0.4, randf_range(0.85, 1.25))
	var r := POP_R
	var hurt := POP_HURT * Game.health_scale()
	if _has("long_fuse"):   # (Long Fuse, a blessing)
		r *= 1.35
		hurt *= 1.0 + Upgrades.pct("long_fuse")
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and not (a as Enemy).is_boss and a.can_be_hit():
			var e := a.global_position - at
			e.y = 0.0
			if e.length() < r + a.radius * 0.5:
				a.take_damage(hurt, e.normalized(), 2.5)
