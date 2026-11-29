extends SkeletonModifier3D
## Version 433 (re-review of v428, fix 4, "bosses show the tops of their heads"): the fight
## camera looks down steeply, so a boss looking ahead showed its crown, its hood or the top
## of its skull, never its face. This turns a boss's head (and a little of its neck and
## chest) toward the camera after every animation frame, up to MAX_TURN, so the face is what
## the player sees: the Skeleton King's eyes under the crown, the Tyrant's skull in its
## spikes. Added last on the skeleton, after BodyShape.

const MAX_TURN := deg_to_rad(42.0)
const SHARE := {"head": 0.62, "neck": 0.2, "chest": 0.18}
var weight := 1.0
## How far it may turn (a hunched giant needs more: the Cinder Colossus sets its own).
var max_turn := MAX_TURN
## Version 439 (12-critic review fix 8, "skeletons read from above"): a plain skeleton only
## lifts its chin toward the camera (no turning to stare at it), and only while it faces the
## camera's way, so the run camera sees eye sockets, not the tops of skulls and hats.
var pitch_only := false
var _bones: Array = []      # [index, share]
var _fwd := Vector3.ZERO    # the face's direction in the head bone's own space
## How far (degrees) the face pointed from the camera after the last turn, as drawn (-1 before
## the first frame). For the robot's frame probe: a modifier's pose is only there while the
## skeleton draws, so it can't be read from outside. With weight 0 it only measures.
var seen := -1.0


## Puts the modifier on the skeleton under `model` (null when it has no head bone).
static func add_to(model: Node3D) -> Node:
	var skel := Art._find_skeleton(model)
	if skel == null or skel.find_bone("head") < 0:
		return null
	var m: SkeletonModifier3D = load("res://scripts/face_camera.gd").new()
	skel.add_child(m)
	return m


func _ready() -> void:
	var s := get_skeleton()
	if s == null:
		return
	for b: String in SHARE:
		var i := s.find_bone(b)
		if i >= 0:
			_bones.append([i, float(SHARE[b])])
	var h := s.find_bone("head")
	# the model faces +Z: that direction in the head's own space at rest
	_fwd = (s.get_bone_global_rest(h).basis.inverse() * Vector3(0, 0, 1)).normalized()


func _process_modification_with_delta(_delta: float) -> void:
	var s := get_skeleton()
	var cam := get_viewport().get_camera_3d()
	if s == null or cam == null or _bones.is_empty():
		return
	var h := s.find_bone("head")
	var g := s.get_bone_global_pose(h)
	var to_cam := (s.global_transform.affine_inverse() * cam.global_position - g.origin).normalized()
	var face := (g.basis * _fwd).normalized()
	var lift := 1.0
	if pitch_only:
		# the camera's direction brought round into the face's own heading: only the up-down
		# part of the turn is left, faded out as the skeleton turns its back on the camera
		var fh := Vector3(face.x, 0.0, face.z)
		var ch := Vector3(to_cam.x, 0.0, to_cam.z)
		if fh.length_squared() < 1e-6 or ch.length_squared() < 1e-6:
			return
		lift = clampf(fh.normalized().dot(ch.normalized()) * 1.4, 0.0, 1.0)
		to_cam = (fh.normalized() * ch.length() + Vector3(0.0, to_cam.y, 0.0)).normalized()
	var ang := face.angle_to(to_cam)
	seen = rad_to_deg(ang)
	if ang < 0.02 or weight <= 0.0:
		return
	var axis := face.cross(to_cam)
	if axis.length_squared() < 1e-8:
		return
	axis = axis.normalized()
	var total := minf(ang, max_turn) * weight * lift
	# chest first, then neck, then head: each turns its share in skeleton space
	for k in range(_bones.size() - 1, -1, -1):
		var i: int = _bones[k][0]
		var share: float = _bones[k][1]
		var q := Quaternion(axis, total * share)
		var gp := s.get_bone_global_pose(i)
		var par := s.get_bone_parent(i)
		var pg := s.get_bone_global_pose(par).basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
		var want := q * gp.basis.get_rotation_quaternion()
		s.set_bone_pose_rotation(i, pg.inverse() * want)
	g = s.get_bone_global_pose(h)
	seen = rad_to_deg((g.basis * _fwd).normalized().angle_to((s.global_transform.affine_inverse() * cam.global_position - g.origin).normalized()))
