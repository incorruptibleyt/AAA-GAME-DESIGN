class_name HuntTree
extends Node3D
## A tree of the Wildwood (hunt_hall.gd): it stops walkers and shots like a pillar, until the
## Bone Stag's antlers find it. Then the trunk breaks at its foot and comes down the way the
## stag was running; skeletons under it are crushed. The stump stays.

const FOOT := 0.52           # where it breaks, in metres
const FALL_TIME := 0.62
const LONG := 3.0            # how far along the ground the trunk reaches
const WIDE := 1.5

static var all: Array[HuntTree] = []   # the ones that stand

var turn := 0.0
var big := 1.0
var _room: Room
var _trunk: MeshInstance3D
var _hinge: Node3D
var _block: Dictionary
var _tw: Tween


func plant(room: Room) -> void:
	_room = room
	HuntHall.put(room, "WFoot", position, big, turn)   # (still, so it is drawn with the room)
	_hinge = Node3D.new()
	_hinge.position.y = FOOT * big
	add_child(_hinge)
	_trunk = HuntHall.put(_hinge, "WTrunk", Vector3.ZERO, big, turn)
	_trunk.set_meta("batch", false)
	_trunk.set_meta("moves", true)
	room._add_obstacle(position, HuntHall.TREE_R, "round", 2.6)
	_block = room.obstacles[-1]
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func stands() -> bool:
	return _trunk != null and all.has(self)


## Something ran into it: it shakes and leaves come down.
func shiver(dir: Vector3, k := 1.0) -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	var ax := Vector3.UP.cross(dir).normalized()
	_tw = create_tween()
	for i in 5:
		var a := 0.11 * k * pow(0.62, i) * (1.0 if i % 2 == 0 else -1.0)
		_tw.tween_property(_hinge, "quaternion", Quaternion(ax, a), 0.07)
	_tw.tween_property(_hinge, "quaternion", Quaternion.IDENTITY, 0.08)
	_leaves(global_position + Vector3.UP * 2.1, int(16 * k))


static func _leaves(at: Vector3, n: int) -> void:
	Fx._burst(at, n, Color(1.0, 0.5, 0.14, 0.95), 0.2, 2.6, 1.3, 2.2, false, "dot")
	Fx._burst(at, n / 2, Color(0.8, 0.24, 0.08, 0.95), 0.17, 2.0, 1.5, 1.8, false, "dot")


## It breaks and falls towards `dir`.
func fall(dir: Vector3) -> void:
	if not stands():
		return
	all.erase(self)
	dir.y = 0.0
	dir = dir.normalized()
	Sfx.play("treefall", 0.9)
	Telegraph.line(global_position + dir * 0.5, dir, LONG - 0.5, WIDE, 0.16 + FALL_TIME, Callable(), 0.0)   # (where it comes down)
	# the stump: too low to stop a shot, too wide to walk through (as a table is)
	_room.obstacles.erase(_block)
	var r := 0.46 * big
	_room.obstacles.append({"pos": position, "r": r, "shape": "round", "tall": 0.5, "pit": true})
	_room.pits.append(Rect2(position.x - r, position.z - r, r * 2.0, r * 2.0))
	_room.forget_ways()
	if _tw and _tw.is_valid():
		_tw.kill()
	var ax := Vector3.UP.cross(dir).normalized()
	_tw = create_tween()
	_tw.tween_property(_hinge, "quaternion", Quaternion(ax, -0.09), 0.16)
	_tw.tween_property(_hinge, "quaternion", Quaternion(ax, PI * 0.5 - 0.06), FALL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.parallel().tween_property(_hinge, "position", Vector3(dir.x * 0.35, 0.36 * big, dir.z * 0.35), FALL_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_down.bind(dir))
	_tw.tween_property(_hinge, "quaternion", Quaternion(ax, PI * 0.5 - 0.16), 0.09)
	_tw.tween_property(_hinge, "quaternion", Quaternion(ax, PI * 0.5 - 0.04), 0.1)
	_tw.tween_interval(1.3)
	_tw.tween_property(_hinge, "position:y", -0.75, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_hinge.queue_free)


## It lands.
func _down(dir: Vector3) -> void:
	_trunk = null
	var at := global_position
	for i in 4:
		var p := at + dir * (0.7 + 0.75 * i)
		Fx.dust(p, 7)
		_leaves(p + Vector3.UP * 0.4, 9)
	Game.shake(0.32)
	var who: Actor = null
	for a: Actor in Actor.all.duplicate():
		if a.dead or a is HallFoe or not a is Enemy and a != Game.hero:
			continue
		if not Enemy.in_strip(a.global_position, at, dir, LONG, WIDE, a.radius):
			continue
		if a == Game.hero:
			if (a as Hero).can_be_hit():
				Game.hit_source = "Falling tree"
				a.take_damage(12.0, dir, 6.0)
		elif (a as Enemy).can_be_hit():
			who = a if who == null else who
			a.take_damage(a.max_health * (0.6 if (a as Enemy).elite else 1.6), dir, 7.0)
	if who != null:
		DamageNumber.word(who, "CRUSHED!", Color(1.0, 0.75, 0.3))
