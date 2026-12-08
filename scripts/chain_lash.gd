class_name ChainLash
extends RefCounted
## The Chain Warden's chain (Version 729, Jesse Dec 8 2026: a fifth hero for Crypt Pass
## holders, "plays differently, not stronger"). A line of iron links that shoots out of her
## hand to its full reach in a blink, holds, and reels back in, with a hooked weight at the
## end and a soft streak of her colour along the floor under it (the camera looks down, so
## the streak is what reads in a crowd). Links are one MultiMesh, so a lash costs one draw.

const LINK_GAP := 0.26   # metres from one link to the next
const OUT := 0.07        # seconds to shoot out
const HOLD := 0.05
const BACK := 0.16       # seconds to reel in
const IRON := Color(0.34, 0.36, 0.4)

static var _link: Mesh
static var _weight: Mesh
static var _iron_mat: StandardMaterial3D
static var _streak_mesh: QuadMesh


static func _meshes() -> void:
	if _link:
		return
	var t := TorusMesh.new()
	t.inner_radius = 0.055
	t.outer_radius = 0.13
	t.rings = 10
	t.ring_segments = 5
	_link = t
	var w := SphereMesh.new()
	w.radius = 0.19
	w.height = 0.38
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
static func lash(owner: Node3D, dir: Vector3, reach: float, col: Color, from_up := 1.0, thick := 1.0) -> void:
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
		mm.set_instance_color(i, IRON.lerp(glow, 0.25 + 0.5 * float(i) / n))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := _iron_mat.duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.55
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	var weight := MeshInstance3D.new()
	weight.mesh = _weight
	var wmat := _iron_mat.duplicate() as StandardMaterial3D
	wmat.emission_enabled = true
	wmat.emission = glow
	wmat.emission_energy_multiplier = 1.4
	weight.material_override = wmat
	weight.scale = Vector3.ONE * thick
	weight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(weight)
	# the streak on the floor under the chain, in her colour
	var streak := MeshInstance3D.new()
	streak.mesh = _streak_mesh
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.albedo_color = Color(glow.r, glow.g, glow.b, 0.55)
	smat.no_depth_test = false
	streak.material_override = smat
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(streak)
	var pose := func(k: float) -> void:
		if not is_instance_valid(owner) or not is_instance_valid(root):
			return
		var hand := owner.global_position + Vector3.UP * from_up + dir * 0.35
		root.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), hand)
		var len := reach * k
		mm.visible_instance_count = clampi(int(len / LINK_GAP), 0, n)
		# the chain sags toward the floor as it reaches out (its tip about knee high)
		var drop := (from_up - 0.55) * k
		mmi.rotation.x = -atan2(drop, maxf(len, 0.01)) if len > 0.01 else 0.0
		weight.position = Vector3(0, -drop, -len)
		weight.visible = k > 0.05
		streak.position = Vector3(0, 0.03 - from_up, -len * 0.5)
		streak.scale = Vector3(0.45 * thick, 1.0, maxf(len, 0.01))
	pose.call(0.0)
	var tw := root.create_tween()
	tw.tween_method(pose, 0.0, 1.0, OUT).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(pose, 1.0, 1.0, HOLD)
	tw.tween_method(pose, 1.0, 0.0, BACK).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(smat, "albedo_color:a", 0.0, BACK)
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
	var mat := _iron_mat.duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.9
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	var pose := func(k: float) -> void:
		if not is_instance_valid(owner) or not is_instance_valid(root):
			return
		var hand := owner.global_position + Vector3.UP * 1.0
		var end := hand
		if is_instance_valid(follow):
			end = follow.global_position + Vector3.UP * 0.9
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
