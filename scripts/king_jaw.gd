class_name KingJaw
extends Node
## The sculpted Crypt King's jaw (art list of the 567 review): it drops open on his roars and
## swings and chatters a little while he stands. Lives under his Skeleton3D (KingModel._add_jaw).

var bone := -1
var rest := Quaternion.IDENTITY
var axis := Vector3.RIGHT
var _open := 0.0
var _shout := 0.0
var _t := 0.0
var _anim: AnimationPlayer


## Opens the jaw wide for `seconds` (a roar). Safe on any node: it finds the King's jaw below it.
static func shout(n: Node, seconds := 1.0) -> void:
	if n == null:
		return
	for j in n.find_children("KingJaw", "KingJaw", true, false):
		(j as KingJaw)._shout = maxf((j as KingJaw)._shout, seconds)


func _process(delta: float) -> void:
	var skel := get_parent() as Skeleton3D
	if skel == null or bone < 0 or bone >= skel.get_bone_count():
		return
	_t += delta
	_shout = maxf(_shout - delta, 0.0)
	if _anim == null or not is_instance_valid(_anim):
		var p := skel.get_parent()
		while p and _anim == null:
			for c in p.get_children():
				if c is AnimationPlayer:
					_anim = c
					break
			p = p.get_parent()
	var want := 0.06 + 0.05 * maxf(sin(_t * 2.3), 0.0)   # (a slow, low chatter)
	if _anim and _anim.is_playing():
		var a := String(_anim.current_animation)
		if "Attack" in a or "Cheer" in a or "Spellcast" in a:
			want = 0.38
		elif "Hit" in a or "Death" in a:
			want = 0.3
	if _shout > 0.0:
		want = 0.5 + 0.06 * sin(_t * 31.0)
	_open = move_toward(_open, want, delta * (3.5 if want > _open else 1.6))
	skel.set_bone_pose_rotation(bone, rest * Quaternion(axis, _open))
