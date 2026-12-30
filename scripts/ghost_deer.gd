class_name GhostDeer
extends Node3D
## A ghost of the Bone Stag's herd (bone_stag.gd): it runs one lane from end to end, through
## walls and trees, and tramples the hero once if they stand in it.

const SPEED := 15.5
const HURT := 11.0
const SIZE := 0.62

static var all: Array[GhostDeer] = []

var _v: PartVisual
var _b := {}
var _ph := randf() * 6.0
var _from := Vector3.ZERO
var _dir := Vector3.FORWARD
var _long := 0.0
var _wait := 0.0
var _at := 0.0
var _hit := false
var _gone := false


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func go(from: Vector3, dir: Vector3, long: float, seconds: float, back: float) -> void:
	_from = from
	_dir = dir
	_long = long
	_at = -back
	_wait = seconds - back / SPEED
	global_position = from + dir * _at
	rotation.y = atan2(-dir.x, -dir.z)
	_v = PartVisual.new()
	add_child(_v)
	_v.scale = Vector3.ONE * Enemy.FOE_GROW * SIZE
	_b = BoneStag.build(_v)
	for m: MeshInstance3D in _v.find_children("*", "MeshInstance3D", true, false):
		m.material_override = HuntHall.ghost_mat()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(_b.jaw as Node3D).visible = false
	visible = false


func _process(delta: float) -> void:
	delta = GameClock.step(delta)   # (the hero's clock, as the warnings on the floor)
	_wait -= delta
	if _wait > 0.0:
		return
	visible = true
	_at += SPEED * delta
	global_position = _from + _dir * _at
	_ph += delta * 16.0
	BoneStag.pose(_v, _b, {"neck": 0.45, "head": 0.3, "twist": 0.0, "jaw": 0.0, "rear": 0.0, "sink": 0.0, "brace": 0.0, "paw": 0.0}, _ph, 1.0, 1.0, BoneStag.K)
	var hero := Game.hero
	if not _hit and not _gone and hero != null and is_instance_valid(hero) and hero.can_be_hit() \
			and Enemy.in_strip(hero.global_position, global_position - _dir * 0.6, _dir, 1.5, BoneStag.HERD_LANE * 0.8, hero.radius * 0.3):
		_hit = true
		Game.hit_source = "Ghost herd"
		hero.take_damage(HURT, _dir, 8.0)
	if _at > _long + 1.5:
		fade()


func fade() -> void:
	if _gone:
		return
	_gone = true
	Fx.magic(global_position + Vector3.UP * 0.8, HuntHall.MINT, 10)
	queue_free()
