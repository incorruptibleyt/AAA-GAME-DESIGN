class_name WardenArms
extends RefCounted
## The chain the Chain Warden holds (Version 729): a short length of iron links hanging from
## his fist with the end his hold look picks (HeroStyle.HOLDS "chain"): an iron ball, a grapple
## hook, a ring of jailer's keys, or two chains, one in each hand. A weapon finish (Frostforged,
## Emberforged, Gilded, Voidsteel, the Crypt King's) lights the iron in its colour. Built from
## a few primitive meshes on the hand bones, so every look and screen gets it for free.

const LINKS := 2
const GAP := 0.13

static var _link: TorusMesh
static var _ball: SphereMesh


static func _meshes() -> void:
	if _link:
		return
	_link = TorusMesh.new()
	_link.inner_radius = 0.035
	_link.outer_radius = 0.08
	_link.rings = 10
	_link.ring_segments = 5
	_ball = SphereMesh.new()
	_ball.radius = 0.15
	_ball.height = 0.3
	_ball.radial_segments = 10
	_ball.rings = 5


static func dress(skel: Skeleton3D, kind: String, finish: String, glow: Variant, size: float) -> void:
	_meshes()
	for c in skel.get_children():
		var att := c as BoneAttachment3D
		if att == null or not str(att.bone_name).begins_with("handslot"):
			continue
		for n in att.get_children():
			if str(n.name).begins_with("WardenChain"):
				att.remove_child(n)
				n.queue_free()
		var right := str(att.bone_name) == "handslot.r"
		if not right and kind != "twin":
			continue
		var root := Hang.new()
		root.name = "WardenChain"
		root.scale = Vector3.ONE * size * 0.95
		att.add_child(root)
		_build(root, kind if right else "ball", finish, glow)


static func _iron(finish: String, glow: Variant) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.38, 0.42)
	m.metallic = 0.8
	m.roughness = 0.32
	m.rim_enabled = true
	m.rim = 0.5
	var ink: Variant = LookFx.FINISH_SPARK.get(finish)
	if ink == null and glow is Color:
		ink = glow
	if ink == null:
		ink = Color(0.25, 0.95, 0.8)   # his own teal
	m.emission_enabled = true
	m.emission = ink
	m.emission_energy_multiplier = 0.9 if finish != "" else 0.35
	if finish == "gold":
		m.albedo_color = Color(0.95, 0.74, 0.3)
	elif finish == "crypt":
		m.albedo_color = Color(0.1, 0.08, 0.14)
	elif finish == "frost":
		m.albedo_color = Color(0.7, 0.88, 1.0)
	return m


static func _build(root: Node3D, kind: String, finish: String, glow: Variant) -> void:
	var iron := _iron(finish, glow)
	# the links hang down from the fist (the hand slot's -y is toward the floor in a stance)
	for i in LINKS:
		var l := MeshInstance3D.new()
		l.mesh = _link
		l.material_override = iron
		l.position = Vector3(0, -0.06 - GAP * i, 0.02)
		l.rotation = Vector3(0, PI * 0.5 * (i % 2), PI * 0.5)
		l.scale = Vector3(1.0, 1.0, 1.35)
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(l)
	var end := Vector3(0, -0.06 - GAP * LINKS - 0.06, 0.02)
	match kind:
		"hook":
			var shank := U.box(root, Vector3(0.05, 0.22, 0.05), iron, end + Vector3(0, -0.06, 0))
			shank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for side: float in [1.0, -1.0, 0.0]:
				var claw := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 0.1
				t.outer_radius = 0.15
				t.rings = 12
				t.ring_segments = 5
				claw.mesh = t
				claw.material_override = iron
				claw.position = end + Vector3(0.0, -0.2, 0.0)
				claw.rotation = Vector3(PI * 0.5, PI * (0.25 + 0.5 * side) if side != 0.0 else PI * 1.75, 0)
				claw.scale = Vector3(1.0, 1.0, 1.0)
				claw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(claw)
		"keys":
			var ring := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.1
			t.outer_radius = 0.14
			t.rings = 14
			t.ring_segments = 5
			ring.mesh = t
			ring.material_override = iron
			ring.position = end + Vector3(0, -0.1, 0)
			ring.rotation = Vector3(PI * 0.5, 0, 0)
			root.add_child(ring)
			var brass := iron.duplicate() as StandardMaterial3D
			brass.albedo_color = Color(0.92, 0.7, 0.3)
			for k in 4:
				var a := -0.8 + 0.53 * k
				var key := Node3D.new()
				key.position = end + Vector3(sin(a) * 0.13, -0.1 - cos(a) * 0.13, 0)
				key.rotation.z = a
				root.add_child(key)
				U.box(key, Vector3(0.035, 0.24, 0.035), brass, Vector3(0, -0.12, 0))
				U.box(key, Vector3(0.08, 0.05, 0.035), brass, Vector3(0.04, -0.22, 0))
				U.sphere(key, 0.05, brass, Vector3(0, -0.01, 0))
		_:
			var b := MeshInstance3D.new()
			b.mesh = _ball
			b.material_override = iron
			b.position = end + Vector3(0, -0.12, 0)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(b)
			for k in 6:   # spikes on the ball
				var d := Vector3(cos(k * 1.05), 0.35 * (k % 2 * 2 - 1), sin(k * 1.05)).normalized()
				var sp := U.box(b, Vector3(0.05, 0.12, 0.05), iron, d * 0.15)
				sp.transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -PI * 0.5), d * 0.15)


## The chain hangs straight down whatever the arm does (the hand slot's own down pointed
## sideways in his stance, so the chain stuck out of his fist like a stick).
class Hang extends Node3D:
	func _process(_delta: float) -> void:
		var b := global_basis
		var s := b.get_scale()
		var fwd := Vector3(b.z.x, 0, b.z.z)
		var yaw := atan2(fwd.x, fwd.z) if fwd.length_squared() > 0.0001 else 0.0
		global_basis = Basis(Vector3.UP, yaw).scaled(s)
