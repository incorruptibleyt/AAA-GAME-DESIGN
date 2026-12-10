class_name SlamStamp
extends RefCounted
## 40-critic review of 766, fix 4 ("specials that land": "Shield Slam and Chain Slam have no
## impact frame; the ring starts small and grows, so no still shows where the blow reached"):
## on the frame the slam lands, its whole reach is marked at once, at its true size, in the
## hero's own shape. Sir Bram's Shield Slam throws up a ring of his own shields (the one he
## carries, whatever his look) round the reach, facing out, that sink back into the floor;
## Hollis's Chain Slam drops a ring of iron chain links round the heap, which sinks away.
## A few meshes for half a second, so a slam costs a handful of draws.

const SHIELDS := 8
const SHIELD_SIZE := 1.3   # metres across each shield
const UP_TIME := 0.07       # rising out of the floor: the impact frame
const HOLD := 0.24
const SINK := 0.32


## The Shield Slam's ring: copies of `src` (the shield mesh the Knight holds) standing round
## `at` at `reach` metres, faces out, leaning back a little so the camera above sees them.
static func shields(at: Vector3, reach: float, src: MeshInstance3D, col: Color) -> void:
	var world := Game.world
	if world == null:
		return
	var mesh: Mesh = src.mesh if src != null and src.mesh != null else _plate()
	var root := Node3D.new()
	root.top_level = true
	world.add_child(root)
	root.global_position = Vector3(at.x, 0.0, at.z)
	# the thinnest side of the shield's box is its depth: turn it so the face looks along +z
	var ab := mesh.get_aabb()
	var s := ab.size
	var face := Basis()
	if s.x <= s.y and s.x <= s.z:
		face = Basis(Vector3.UP, -PI * 0.5)
	elif s.y <= s.x and s.y <= s.z:
		face = Basis(Vector3.RIGHT, PI * 0.5)
	var k := SHIELD_SIZE / maxf(s.x, maxf(s.y, s.z))
	face = face.scaled(Vector3.ONE * k)
	var edge := U.unlit(Color(col.r, col.g, col.b, 1.0)).duplicate() as StandardMaterial3D
	edge.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	edge.grow = true
	edge.grow_amount = 0.035
	edge.cull_mode = BaseMaterial3D.CULL_FRONT
	for i in SHIELDS:
		var a := TAU * (i + 0.5) / SHIELDS
		var dir := Vector3(cos(a), 0.0, sin(a))
		var hold := Node3D.new()
		root.add_child(hold)
		hold.position = dir * reach
		# +z (the face) out along `dir`, laid back nearly flat, so from the camera above each
		# reads as a shield stamped into the floor (stood up, the far ones showed only rims)
		hold.basis = Basis.looking_at(-dir, Vector3.UP) * Basis(Vector3.RIGHT, -1.15)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		if mesh == _plate_mesh:
			mi.material_override = _plate_mat
		else:
			for j in mesh.get_surface_count():
				mi.set_surface_override_material(j, src.get_active_material(j))
		mi.material_overlay = edge   # (a rim of his colour round each: a shield wall, not litter)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(face, -(face * ab.get_center()) + Vector3.UP * SHIELD_SIZE * 0.25)
		hold.add_child(mi)
	_ring(root, reach, col)
	_rise_and_sink(root, SHIELD_SIZE * 1.1)


## The Chain Slam's ring: one iron chain lying round `at` at `reach` metres, links glowing
## `col`, slammed into the floor and sinking away.
static func chain(at: Vector3, reach: float, col: Color) -> void:
	var world := Game.world
	if world == null:
		return
	ChainLash._meshes()
	var root := Node3D.new()
	root.top_level = true
	world.add_child(root)
	root.global_position = Vector3(at.x, 0.0, at.z)
	var n := maxi(12, int(TAU * reach / (ChainLash.LINK_GAP * 1.15)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ChainLash._link
	mm.instance_count = n
	for i in n:
		var a := TAU * float(i) / n
		var t := Vector3(-sin(a), 0.0, cos(a))   # along the ring
		var b := Basis.looking_at(t, Vector3.UP) * Basis(Vector3.FORWARD, PI * 0.5 * float(i % 2)) * Basis.from_scale(Vector3(1.5, 1.5, 2.1))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a), 0.0, sin(a)) * reach + Vector3.UP * 0.2))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var glow := Color.from_hsv(col.h, minf(col.s, 0.7), 1.0)
	var mat := ChainLash._iron_mat.duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = glow
	mat.emission_energy_multiplier = 0.55
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	_ring(root, reach, col)
	# on the floor from the frame the slam lands, a touch bigger, then settling and sinking
	root.scale = Vector3(1.15, 1.0, 1.15)
	var tw := root.create_tween()
	tw.set_ignore_time_scale(true)   # (the slam's hit stop must not hold the ring up)
	tw.tween_property(root, "scale", Vector3.ONE, UP_TIME).set_ease(Tween.EASE_OUT)
	tw.tween_interval(HOLD)
	tw.tween_property(root, "position:y", -0.6, SINK).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)


## The reach itself, a thin line of the hero's colour on the floor at its true size, from the
## impact frame (the white shockwave races out to it from small).
static func _ring(root: Node3D, reach: float, col: Color) -> void:
	var t := TorusMesh.new()
	t.inner_radius = reach - 0.09
	t.outer_radius = reach + 0.09
	t.rings = 64
	t.ring_segments = 4
	var mi := MeshInstance3D.new()
	mi.mesh = t
	var m := U.unlit(Color(col.r, col.g, col.b, 0.9)).duplicate() as StandardMaterial3D
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(1.0, 0.15, 1.0)
	mi.position.y = 0.06
	root.add_child(mi)


## (no shield found on the hero: a plain steel kite plate stands in for it)
static var _plate_mesh: Mesh
static var _plate_mat: StandardMaterial3D

static func _plate() -> Mesh:
	if _plate_mesh == null:
		var b := BoxMesh.new()
		b.size = Vector3(0.8, 1.0, 0.08)
		_plate_mesh = b
		_plate_mat = StandardMaterial3D.new()
		_plate_mat.albedo_color = Color(0.72, 0.74, 0.8)
		_plate_mat.metallic = 0.8
		_plate_mat.roughness = 0.3
	return _plate_mesh


## (standing at full height from the very frame the slam lands: that frame is the one a
## still or a blink catches; a little jolt up, then down into the floor)
static func _rise_and_sink(root: Node3D, depth: float) -> void:
	root.position.y = 0.0
	root.scale = Vector3(1.12, 1.0, 1.12)
	var tw := root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(root, "scale", Vector3.ONE, UP_TIME).set_ease(Tween.EASE_OUT)
	tw.tween_interval(HOLD)
	tw.tween_property(root, "position:y", -depth * 1.2, SINK).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
