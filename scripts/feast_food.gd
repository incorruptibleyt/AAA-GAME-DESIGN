class_name FeastFood
extends Node3D
## A dish that a fallen skeleton drops while Bone Feast is on (feast_plate.gd): a roast, a
## cake, a cheese or a loaf. It flies to a hero who comes near, and the Glutton will have it
## if the hero does not.

const LAST := 12.0
const RANGE := 2.7
const HOP := 0.45
## [piece of the feast's art, its size here]
const DISHES := [["FRoast", 1.3], ["FCake", 1.2], ["FCheese", 1.75], ["FBread", 1.65]]

static var all: Array[FeastFood] = []
static var _next := 0

var claimed := false         # he is eating it
var _t := 0.0
var _dish: MeshInstance3D
var _size := 1.0
var _speed := 0.0
var _vel := Vector3.ZERO
var _homing := false


static func drop(at: Vector3) -> void:
	if Room.current == null:
		return
	var f := FeastFood.new()
	Room.current.add_child(f)
	var p := Room.current.resolve_move(at, Vector3.ZERO, 0.4)
	f.global_position = Vector3(p.x, 0.0, p.z)
	f._vel = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 1.6
	Game.met_food()


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func _ready() -> void:
	var d: Array = DISHES[_next % DISHES.size()]
	_next += 1
	_size = d[1]
	_dish = MeshInstance3D.new()
	_dish.mesh = FeastHall.part(d[0])
	_dish.material_override = FeastHall.dish_mat()
	_dish.rotation.x = 0.35   # (tipped to the camera, so it reads from above)
	add_child(_dish)
	var shine := U.floor_quad(self, Vector2(1.7, 1.7), U.unlit(Color(1.0, 0.72, 0.3, 0.55), U.soft_circle()), Vector3(0, 0.04, 0))
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Fx.glints(global_position + Vector3.UP * 0.7, FeastPlate.GOLD, 6)


## The room is won: every dish left counts at once and flies to the hero. (The blessings
## stop the game a moment later, so waiting for them to land lost most of them.)
static func collect_all() -> void:
	for f in all:
		if not f.claimed and not f._homing:
			f._homing = true
			f.process_mode = Node.PROCESS_MODE_ALWAYS
			FeastPlate.add()


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / HOP, 0.0, 1.0)
	var fade := 1.0 if _t < LAST - 1.5 or claimed or _homing else clampf((LAST - _t) / 1.5, 0.0, 1.0)
	_dish.scale = Vector3.ONE * _size * (0.4 + 0.6 * u) * maxf(0.05, fade)
	_dish.position.y = 4.0 * 1.3 * u * (1.0 - u) + 0.22 + (0.1 * absf(sin(_t * 2.6)) if u >= 1.0 else 0.0)
	_dish.rotation.y = _t * 1.1
	if claimed:
		return
	if _t >= LAST and not _homing:
		queue_free()
		return
	if _vel.length_squared() > 0.01:
		if Room.current:
			global_position = Room.current.resolve_move(global_position, _vel * delta, 0.3)
		_vel = _vel.move_toward(Vector3.ZERO, 4.0 * delta)
	var hero := Game.hero
	if hero == null or hero.dead or _t < 0.3:
		return
	var to := hero.global_position - global_position
	to.y = 0.0
	var far := to.length()
	# (a giant is eating for no one: the dishes wait until they have shrunk)
	if _homing or (far < RANGE * maxf(1.0, hero.magnet) and not FeastPlate.giant()):
		_speed = minf(_speed + 28.0 * delta, 15.0)
		global_position += to.normalized() * minf(_speed * delta, far)
		if far < hero.radius + 0.4:
			if not _homing:
				FeastPlate.add()
			Fx.magic(hero.center(), FeastPlate.GOLD, 10)
			queue_free()


## The Glutton ate it.
func eaten() -> void:
	Fx.glints(global_position + Vector3.UP * 0.5, FeastPlate.GOLD, 8)
	queue_free()
