class_name FoeSculpt
extends RefCounted
## Art overhaul (Dec 2026): a foe's whole body as one sculpted model (image-to-3D, then rigged
## in Blender onto the same KayKit skeleton: tools/blender/rig_foe.py). The sculpt is skinned
## to the KayKit bone names, so the KayKit animations move it; the KayKit body is hidden.
## Starting the game with `kaykitfoes` shows the old bodies, for side-by-side pictures.

const DIR := "res://art/original/foes/%s.glb"
## How much bigger a sculpt is drawn than its KayKit skeleton, so it keeps the size the old
## body had with its bone scales and code-built robes (checked side by side in a fight).
const SIZE := {"lich": 1.35, "tidecaller": 1.6, "sporemother": 1.15, "sand_pharaoh": 1.1}
## Code-built extras a sculpt keeps (character_visual.gd drops the rest).
const KEEP := {"tidecaller": ["weapon", "overlay"]}


static func path(id: String) -> String:
	return DIR % id


static func has(id: String) -> bool:
	return id != "" and ResourceLoader.exists(path(id)) and not "kaykitfoes" in OS.get_cmdline_user_args()


## Puts the sculpt `id` on the skeleton in `model`; false if there is none.
static func dress(model: Node, id: String) -> bool:
	if not has(id):
		return false
	var skel := Art._find_skeleton(model)
	if skel == null or not dress_skel(skel, path(id)):
		return false
	skel.scale *= float(SIZE.get(id, 1.0))
	BossBodies.sculpt_extras(skel, id)
	return true


static func dress_skel(skel: Skeleton3D, res: String) -> bool:
	var root: Node = (load(res) as PackedScene).instantiate()
	var mi := _first_mesh(root)
	if mi == null:
		root.free()
		return false
	for c in skel.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	mi.get_parent().remove_child(mi)
	root.free()
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m is StandardMaterial3D:
			var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
			sm.metallic = minf(sm.metallic, 0.2)   # no reflections in this renderer: full metal reads black
			mi.set_surface_override_material(i, sm)
	return true


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).skin != null:
		return n
	for c in n.get_children():
		var m := _first_mesh(c)
		if m:
			return m
	return null
