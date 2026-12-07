extends SkeletonModifier3D
## Version 715 (12-critic review of 708, fix 2, "heroes that read in play"): the run camera
## looks down at 52 degrees, so a hero standing straight up shows the top of a helmet, a hood
## or a hat ("a silver egg with a plume", "a blue cone"). Two critics asked to lower the camera
## 10-15 degrees for the hero; that would change every room's framing. Instead the hero's body
## tips 20 degrees away from the camera (14 showed less; lab e715), pivoting at the feet, like a card stood up to
## face a viewer above it: the camera sees the hero as if from lower down (more face, chest and
## legs, less hat top) while the room, the foes and the aiming stay as they are. (Tipped toward
## the camera, the body lines up with the view and shows even more hat: lab d715.) It fades
## out when the camera is not looking down steeply (a close-up on the victory pedestal sees
## the hero upright).
## Added on the skeleton before face_camera.gd (the chin lift), which then needs to turn less.

const LEAN := deg_to_rad(20.0)
## The camera's downward angle (degrees) where the lean starts, and where it is full.
const FROM_PITCH := 32.0
const FULL_PITCH := 48.0
var weight := 1.0
var lean := LEAN
var _root := -1


## Puts the modifier on the skeleton under `model` (null when it has none).
static func add_to(model: Node3D) -> Node:
	var skel := Art._find_skeleton(model)
	if skel == null or skel.get_bone_count() == 0:
		return null
	var m: SkeletonModifier3D = load("res://scripts/lean_camera.gd").new()
	skel.add_child(m)
	return m


func _ready() -> void:
	var s := get_skeleton()
	if s == null:
		return
	for i in s.get_bone_count():
		if s.get_bone_parent(i) < 0:
			_root = i
			break


func _process_modification_with_delta(_delta: float) -> void:
	var s := get_skeleton()
	if s == null or _root < 0 or weight <= 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fwd := -cam.global_transform.basis.z
	var pitch := rad_to_deg(asin(clampf(-fwd.y, -1.0, 1.0)))
	var k := smoothstep(FROM_PITCH, FULL_PITCH, pitch) * weight
	if k <= 0.0:
		return
	# the camera's right, in the skeleton's own space: turning about it by -lean tips the
	# top of the body away from the camera (the skeleton's origin, at the feet, stays put)
	var right := (s.global_transform.basis.inverse() * cam.global_transform.basis.x)
	right.y = 0.0
	if right.length_squared() < 1e-6:
		return
	var q := Quaternion(right.normalized(), -lean * k)
	var p := s.get_bone_pose(_root)
	s.set_bone_pose_position(_root, q * p.origin)
	s.set_bone_pose_rotation(_root, q * p.basis.get_rotation_quaternion())
