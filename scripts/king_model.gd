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

static var _mats := {}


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
