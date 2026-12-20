class_name ChainLash
extends RefCounted
## The Chain Warden's chain (Version 729, Jesse Dec 8 2026: a fifth hero for Crypt Pass
## holders, "plays differently, not stronger"). A line of iron links that shoots out of her
## hand to its full reach in a blink, holds, and reels back in, with a hooked weight at the
## end and a soft streak of her colour along the floor under it (the camera looks down, so
## the streak is what reads in a crowd). Links are one MultiMesh, so a lash costs one draw.

const LINK_GAP := 0.36   # metres from one link to the next
const OUT := 0.07        # seconds to shoot out
const HOLD := 0.05
const BACK := 0.16       # seconds to reel in
const IRON := Color(0.34, 0.36, 0.4)
const END_SCALE := 2.3   # (766 review fix 4) his end piece at a lash's tip, of its size in his fist

static var _link: Mesh
static var _weight: Mesh
static var _iron_mat: StandardMaterial3D
static var _streak_mesh: QuadMesh


## Hard-pass fix 1c: made once per colour and end, not on every chain of every lash (a Fan of
## Shots lash threw about 12 chains, each with three new materials and a new end piece).
static var _link_mats := {}
static var _ball_mats := {}
static var _hook_mats := {}
static var _ends := {}

static func _meshes() -> void:
	if _link:
		return
	var t := TorusMesh.new()
	t.inner_radius = 0.085
	t.outer_radius = 0.2
	t.rings = 10
	t.ring_segments = 5
	_link = t
	var w := SphereMesh.new()
	w.radius = 0.28
	w.height = 0.56
	w.radial_segments = 8
	w.rings = 4
	_weight = w
	_iron_mat = StandardMaterial3D.new()
	_iron_mat.albedo_color = IRON
	_iron_mat.metallic = 0.75
	_iron_mat.roughness = 0.35
	_iron_mat.rim_enabled = true
	_iron_mat.rim = 0.6
	_streak_mesh = QuadMesh.new()
	_streak_mesh.size = Vector2(1, 1)
	_streak_mesh.orientation = PlaneMesh.FACE_Y


## A chain from `from` (her hand) along `dir` for `reach` metres, glowing `col`. Follows
## `owner` (the hero) while it is out, so it stays in her hand as she runs.
## `end`: (766 review fix 4) [kind, finish, glow] of the end piece his look gives his chain
## (WardenArms), worn at the tip in place of the plain iron weight.
static func lash(owner: Node3D, dir: Vector3, reach: float, col: Color, from_up := 1.0, thick := 1.0, end: Array = []) -> void:
	var world := Game.world
	if world == null or owner == null:
		return
	_meshes()
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var n := maxi(4, int(reach / LINK_GAP))
	var root := Node3D.new()
	root.top_level = true
	world.add_child(root)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _link
	mm.instance_count = n
	mm.visible_instance_count = 0
	var glow := Color.from_hsv(col.h, minf(col.s, 0.7), 1.0)
	for i in n:
		# every other link turned a quarter round its line, like a real chain
		var b := Basis(Vector3.FORWARD, PI * 0.5 * float(i % 2)) * Basis.from_scale(Vector3(thick, thick, thick * 1.45))
		mm.set_instance_transform(i, Transform3D(b, Vector3(0, 0, -LINK_GAP * (i + 0.5))))
		# (766 review fix 4: "a flat cyan beam": iron that reads as links, only warmed by her
		# colour toward the tip; the glow was half the colour of every link)
		mm.set_instance_color(i, IRON.lerp(glow, 0.08 + 0.3 * float(i) / n))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var gk := glow.to_html()
	if not _link_mats.has(gk):
		var mat := _iron_mat.duplicate() as StandardMaterial3D
		mat.vertex_color_use_as_albedo = true
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = 0.35
		_link_mats[gk] = mat
	mmi.material_override = _link_mats[gk]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	var weight: Node3D
	if end.size() >= 2:
		# his own end piece (a manacle, a crowned skull, ice, a bell...), turned to lie along
		# the chain with its face up to the camera, big enough to read in a fight
		weight = Node3D.new()
		var ek := "%s|%s|%s" % [end[0], end[1], str(end[2]) if end.size() > 2 else ""]
		if not _ends.has(ek):
			_ends[ek] = WardenArms.end_piece(str(end[0]), str(end[1]), end[2] if end.size() > 2 else null)
		var piece := (_ends[ek] as Node3D).duplicate() as Node3D
		piece.basis = Basis(Vector3.FORWARD, PI) * Basis(Vector3.RIGHT, PI * 0.5)
		piece.scale = Vector3.ONE * END_SCALE * thick
		weight.add_child(piece)
		for g in piece.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		var ball := MeshInstance3D.new()
		ball.mesh = _weight
		if not _ball_mats.has(gk):
			var wmat := _iron_mat.duplicate() as StandardMaterial3D
			wmat.emission_enabled = true
			wmat.emission = glow
			wmat.emission_energy_multiplier = 1.4
			_ball_mats[gk] = wmat
		ball.material_override = _ball_mats[gk]
		ball.scale = Vector3.ONE * thick
		ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weight = ball
	root.add_child(weight)
	# the streak on the floor under the chain, in her colour
	var streak := MeshInstance3D.new()
	streak.mesh = _streak_mesh
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.albedo_color = Color(glow.r, glow.g, glow.b, 0.32)   # (766 review fix 4: a faint trace, so the links read; was 0.75 and a metre wide)
	smat.no_depth_test = false
	streak.material_override = smat
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(streak)
	# (Dec 20, Jesse: "Hollis is a paid hero... his weapons should look the best": next to
	# the Knight's white-edged sword arc his lash read as a dim line) a thin white-hot core
	# down the middle of the trace, gone as the chain reels in
	var core := MeshInstance3D.new()
	core.mesh = _streak_mesh
	var cmat := smat.duplicate() as StandardMaterial3D
	var hot := glow.lerp(Color.WHITE, 0.65)
	cmat.albedo_color = Color(hot.r, hot.g, hot.b, 0.45)
	core.material_override = cmat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak.add_child(core)
	core.position = Vector3(0, 0.005, 0)
	core.scale = Vector3(0.22, 1.0, 1.0)
	# (hard-pass fix 1c: the hero is looked up by id, not held: a lash paused mid-swing and
	# then Quit, Restart or a hero swap freed the hero, and every step of the tween left
	# after that was an engine error, "Lambda capture at index 0 was freed")
	var owner_id := owner.get_instance_id()
	var pose := func(k: float) -> void:
		var o := instance_from_id(owner_id) as Node3D
		if o == null or not is_instance_valid(root):
			return
		var hand := o.global_position + Vector3.UP * from_up + dir * 0.35
		root.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), hand)
		var len := reach * k
		mm.visible_instance_count = clampi(int(len / LINK_GAP), 0, n)
		# the chain sags toward the floor as it reaches out (its tip about knee high)
		var drop := (from_up - 0.55) * k
		mmi.rotation.x = -atan2(drop, maxf(len, 0.01)) if len > 0.01 else 0.0
		weight.position = Vector3(0, -drop, -len)
		weight.visible = k > 0.05
		streak.position = Vector3(0, 0.03 - from_up, -len * 0.5)
		streak.scale = Vector3(0.42 * thick, 1.0, maxf(len, 0.01))
	pose.call(0.0)
	# (Dec 20) the chain snaps taut at full reach: a spray of sparks off its end
	var tip_id := weight.get_instance_id()
	var snap := func() -> void:
		var tip := instance_from_id(tip_id) as Node3D
		if tip != null and tip.is_inside_tree():
			Fx.sparks(tip.global_position, glow.lerp(Color.WHITE, 0.4))
	var tw := root.create_tween()
	tw.tween_method(pose, 0.0, 1.0, OUT).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(snap)
	tw.tween_method(pose, 1.0, 1.0, HOLD)
	tw.tween_method(pose, 1.0, 0.0, BACK).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(smat, "albedo_color:a", 0.0, BACK)
	tw.parallel().tween_property(cmat, "albedo_color:a", 0.0, BACK * 0.6)
	tw.tween_callback(root.queue_free)


## A chain from her hand to a fixed spot `to` (the Chain Slam's hooks): out, then reeled
## back over `pull` seconds with the end following `follow` (the skeleton it dragged).
static func hook(owner: Node3D, follow: Node3D, col: Color, pull: float) -> void:
	var world := Game.world
	if world == null or owner == null or follow == null:
		return
	_meshes()
	var n := 40
	var root := Node3D.new()
	root.top_level = true
	world.add_child(root)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _link
	mm.instance_count = n
	mm.visible_instance_count = 0
	for i in n:
		var b := Basis(Vector3.FORWARD, PI * 0.5 * float(i % 2)) * Basis.from_scale(Vector3(1.0, 1.0, 1.45))
		mm.set_instance_transform(i, Transform3D(b, Vector3(0, 0, -LINK_GAP * (i + 0.5))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var glow := Color.from_hsv(col.h, minf(col.s, 0.7), 1.0)
	var hk := glow.to_html()
	if not _hook_mats.has(hk):
		var mat := _iron_mat.duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = glow
		mat.emission_energy_multiplier = 0.9
		_hook_mats[hk] = mat
	mmi.material_override = _hook_mats[hk]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	# (hard-pass fix 1c: the hero and the hooked skeleton by id, see lash())
	var owner_id := owner.get_instance_id()
	var follow_id := follow.get_instance_id()
	var pose := func(k: float) -> void:
		var o := instance_from_id(owner_id) as Node3D
		if o == null or not is_instance_valid(root):
			return
		var hand := o.global_position + Vector3.UP * 1.0
		var end := hand
		var f := instance_from_id(follow_id) as Node3D
		if f != null:
			end = f.global_position + Vector3.UP * 0.9
		var d := end - hand
		var len := d.length() * k
		if len < 0.05:
			mm.visible_instance_count = 0
			return
		root.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.FORWARD), hand)
		mm.visible_instance_count = clampi(int(len / LINK_GAP), 0, n)
	var tw := root.create_tween()
	tw.tween_method(pose, 0.0, 1.0, OUT * 1.5).set_ease(Tween.EASE_OUT)
	tw.tween_method(pose, 1.0, 1.0, pull)
	tw.tween_method(pose, 1.0, 0.0, BACK)
	tw.tween_callback(root.queue_free)
