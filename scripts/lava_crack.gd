class_name LavaCrack
extends Node3D
## Hard-pass fix 4a: a crack of lava the Cinder Colossus splits open across the floor (its
## Fault Lines). A strip of molten rock between charred edges, with the danger edge round it.
## It burns the hero standing on it (as the Colossus's fire patches do) until it cools and
## closes a few seconds later. The cracks cut the room into pieces while they are open.
## One node is one straight piece; a crack is a few of them, end to end, each turned a little.

## Cracks open now (the test robot steps off them; the Colossus's Kindle climbs out of them).
static var all: Array[LavaCrack] = []

const FLARE := 0.25          # seconds to open (it has just burst, so it burns at once after)
const TICK := 0.5            # how often it burns the hero standing on it
const BURN := 6.0            # the Colossus's fire patches burn 6 a tick too
const HOT := Color(1.0, 0.5, 0.15)

var dir := Vector3.FORWARD
var length := 3.0
var width := 1.0
var life := 4.0
var _age := 0.0
var _tick := 0.0
var _rim: StandardMaterial3D
var _glow: StandardMaterial3D
var _core: StandardMaterial3D
var _edge: MeshInstance3D
var _flames: Array[MeshInstance3D] = []


## A piece of crack from `origin`, `length` along `d`, open for `seconds`.
static func open(origin: Vector3, d: Vector3, len: float, w: float, seconds: float) -> LavaCrack:
	var parent: Node = Room.current if Room.current else Game.world
	if parent == null:
		return null
	d.y = 0.0
	d = d.normalized()
	var c := LavaCrack.new()
	c.dir = d
	c.length = len
	c.width = w
	c.life = seconds
	parent.add_child(c)
	c.global_position = Vector3(origin.x, 0.045, origin.z) + d * len * 0.5
	c.rotation.y = atan2(d.x, d.z)   # (local +Z along the crack)
	c._build()
	all.append(c)
	return c


func _build() -> void:
	# A black charred band, the molten lava in it, and a white-hot seam down its middle (soft
	# at the ends, so the pieces of one crack run into each other). Dark and white-hot both
	# stand out on the Ember floor's own orange and its thin yellow seams.
	_rim = U.unlit(Color(0.03, 0.005, 0.0, 0.0), U.soft_circle()).duplicate()
	U.floor_quad(self, Vector2(width * 2.1, length * 1.22), _rim, Vector3(0, -0.004, 0))
	_glow = U.unlit(Color(1.0, 0.33, 0.04, 0.0), U.soft_circle()).duplicate()
	U.floor_quad(self, Vector2(width * 1.15, length * 1.14), _glow)
	_core = U.unlit(Color(1.0, 0.97, 0.8, 0.0), U.soft_circle()).duplicate()
	U.floor_quad(self, Vector2(width * 0.7, length * 1.08), _core, Vector3(0, 0.006, 0))
	_edge = ShotLook.danger_outline(self, Vector2(width, length), false, 0.13, 0.02)
	# Flames standing up out of it (a fresh critic couldn't tell an open crack from the Ember
	# floor's own painted seams): live fire stands up, paint doesn't.
	for f in [-0.28, 0.22]:
		var fl := Fx.flame(self, Vector2(width * 0.75, width * 1.05), Vector3(0, 0, f * length), false, false)
		fl.visible = false
		_flames.append(fl)


func _exit_tree() -> void:
	all.erase(self)


## Where the crack piece starts and ends.
func start() -> Vector3:
	return global_position - dir * length * 0.5


func end() -> Vector3:
	return global_position + dir * length * 0.5


## Close it soon (the Colossus fell): it cools over half a second.
func cool() -> void:
	life = minf(life, _age + 0.5)


## Is `p` (with radius `r`) on the crack?
func covers(p: Vector3, r: float) -> bool:
	return Enemy.in_strip(p, start(), dir, length, width, r)


func _process(delta: float) -> void:
	delta = GameClock.step(delta)   # (the hero's clock, as every hazard since hard-pass fix 1a)
	_age += delta
	if _age >= life:
		queue_free()
		return
	var k := minf(_age / FLARE, 1.0)
	var fade := clampf((life - _age) / 0.6, 0.0, 1.0)
	_rim.albedo_color.a = 0.97 * k * fade
	_glow.albedo_color.a = 0.95 * k * fade
	_core.albedo_color.a = (0.8 + 0.2 * sin(_age * 8.0 + global_position.x)) * k * fade
	ShotLook.danger_outline_set(_edge, k * fade)
	for fl in _flames:   # (Fx.flame keeps its size in its scale)
		fl.visible = k * fade > 0.05
		fl.scale = Vector3(width * 0.75, width * 1.05, 1.0) * maxf(0.05, k * fade)
	if randf() < delta * length * 2.0:
		Fx.magic(global_position + dir * randf_range(-0.45, 0.45) * length + Vector3.UP * 0.2, HOT, 3)
	_tick -= delta
	var hero := Game.hero
	if fade < 0.3 or _tick > 0.0 or hero == null or hero.dead or Game.state != Game.State.PLAYING:
		return
	if covers(hero.global_position, hero.radius * 0.5):
		_tick = TICK
		Game.hit_source = "Lava crack"
		hero.take_damage(BURN, Vector3.ZERO, 0.0)

