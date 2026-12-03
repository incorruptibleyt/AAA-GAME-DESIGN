class_name KingModel
extends RefCounted
## Art overhaul (Dec 2026): the Skeleton King's crown, face, shoulder armour, fur collar and cape
## as real models made in Blender (tools/blender/king_proof.py, `export`), in place of the
## balls, cones and boxes BossBodies._king and CharacterVisual._boss_crown built from code.
## Each .glb is written in its bone's own frame, so it sits on a BoneAttachment3D as it is.
## Colours are painted into the vertex colours (dark at the base, bright at the top and on worn
## edges); the materials here only say how each surface takes the light.

const HEAD := "res://art/original/king/king_head.glb"
const CHEST := "res://art/original/king/king_chest.glb"

const AI := "res://art/original/king/king_ai.glb"   # (a whole-body sculpt from an image-to-3D model, rigged and polished in Blender: tools/blender/king_ai_rig.py)

static var _mats := {}


## The sculpted King (Jesse picked him over the dressed KayKit body, Dec 1 2026). Starting the
## game with `kaykitking` shows the old body, for side-by-side pictures.
static func use_ai() -> bool:
	return ResourceLoader.exists(AI) and not "kaykitking" in OS.get_cmdline_user_args()


## Swaps the KayKit body for the AI sculpt. The sculpt is skinned to the same bone names, so the
## KayKit animations move it; its own rest pose (arms down) does not matter.
static func dress_ai(skel: Skeleton3D) -> bool:
	if not use_ai():
		return false
	var root: Node = (load(AI) as PackedScene).instantiate()
	var mi := _first_mesh(root)
	if mi == null:
		root.free()
		return false
	for c in skel.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	var jaw := _add_jaw(skel, root)   # (v571: the sculpt's jaw has its own bone, which the KayKit rig lacks)
	mi.get_parent().remove_child(mi)
	root.free()
	skel.add_child(mi)
	if jaw:
		skel.add_child(jaw)
	mi.skeleton = NodePath("..")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m is StandardMaterial3D:
			var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
			sm.metallic = minf(sm.metallic, 0.2)   # no reflections in this renderer: full metal reads black
			mi.set_surface_override_material(i, sm)
	return true


## Copies the sculpt's "jaw" bone (a child of "head") onto the KayKit skeleton, so the skin finds
## it, and returns the KingJaw that opens it on roars and swings. Null for an older model.
static func _add_jaw(skel: Skeleton3D, root: Node) -> KingJaw:
	var src: Skeleton3D = null
	for n in root.find_children("*", "Skeleton3D", true, false):
		src = n
		break
	if src == null or src.find_bone("jaw") < 0 or skel.find_bone("head") < 0:
		return null
	var sj := src.find_bone("jaw")
	var j := skel.find_bone("jaw")
	if j < 0:
		j = skel.get_bone_count()
		skel.add_bone("jaw")
		skel.set_bone_parent(j, skel.find_bone("head"))
	var rest := src.get_bone_rest(sj)
	skel.set_bone_rest(j, rest)
	skel.set_bone_pose(j, rest)
	var jw := KingJaw.new()
	jw.name = "KingJaw"
	jw.bone = j
	jw.rest = rest.basis.get_rotation_quaternion()
	# the hinge turns about the body's side-to-side axis, written in the jaw bone's own frame
	jw.axis = (src.get_bone_global_rest(sj).basis.inverse() * Vector3.RIGHT).normalized()
	return jw


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var m := _first_mesh(c)
		if m:
			return m
	return null


static func available() -> bool:
	return ResourceLoader.exists(HEAD) and ResourceLoader.exists(CHEST)


## Puts the modelled parts on `skel`; false if the models are missing.
static func dress(skel: Skeleton3D) -> bool:
	if not available():
		return false
	for pair in [["head", HEAD], ["chest", CHEST]]:
		var att := FoeBodies._on(skel, pair[0])
		if att == null:
			continue
		var scene: PackedScene = load(pair[1])
		var root := scene.instantiate()
		att.add_child(root)
		_paint(root)
	return true


static func _paint(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var key := String(mi.name).trim_prefix("kp_").get_slice(".", 0).get_slice("_", 0)
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat(key))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children():
		_paint(c)


static func _mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false
	match key:
		"gold":   # warm metal: the painted sweep does the work, a tight shine on top
			m.metallic = 0.1
			m.metallic_specular = 0.9
			m.roughness = 0.32
		"ruby", "sapph":   # cut stones: glassy, a little lit from inside
			m.roughness = 0.08
			m.metallic_specular = 1.0
			m.emission_enabled = true
			m.emission = Color(1.0, 0.15, 0.18) if key == "ruby" else Color(0.25, 0.6, 1.0)
			m.emission_energy_multiplier = 0.35
		"eye":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.45, 0.25)
			m.vertex_color_use_as_albedo = false
		"ermine":
			m.roughness = 0.95
		_:   # velvet, brow, cape
			m.roughness = 0.7
	_mats[key] = m
	return m
