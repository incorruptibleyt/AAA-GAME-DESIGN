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
	_link.inner_radius = 0.045
	_link.outer_radius = 0.095
	_link.rings = 16
	_link.ring_segments = 8
	_ball = SphereMesh.new()
	_ball.radius = 0.2
	_ball.height = 0.4
	_ball.radial_segments = 20
	_ball.rings = 10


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
		root.scale = Vector3.ONE * size * (0.55 if kind == "twin" else 0.68)
		att.add_child(root)
		_build(root, kind if right else "ball", finish, glow)


## Dec 9 (Jesse: "warden weapon choices ... look like crap": four tiny teal chains, the same
## from the card): dark forged iron, and each end its own big shape: a spiked ball on a gold
## band, a brass grapple with three curved claws, a great ring of brass keys.
static func _iron(finish: String, glow: Variant) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.52, 0.56)
	m.metallic = 0.85
	m.roughness = 0.3
	m.rim_enabled = true
	m.rim = 0.4
	var ink: Variant = LookFx.FINISH_SPARK.get(finish)
	if ink == null and glow is Color:
		ink = glow
	m.emission_enabled = ink != null
	if ink != null:
		m.emission = ink
		m.emission_energy_multiplier = 0.8
	if finish == "gold":
		m.albedo_color = Color(0.95, 0.74, 0.3)
	elif finish == "crypt":
		m.albedo_color = Color(0.1, 0.08, 0.14)
	elif finish == "frost":
		m.albedo_color = Color(0.7, 0.88, 1.0)
	elif finish == "ember":
		m.albedo_color = Color(0.22, 0.12, 0.08)
	return m


static func _brass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.7, 0.28)
	m.metallic = 0.8
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = Color(1.0, 0.65, 0.2)
	m.emission_energy_multiplier = 0.25
	return m


static func _put(root: Node3D, mesh: Mesh, mat: Material, pos: Vector3, basis := Basis.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(basis, pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## A round tube from `a` to `b`, `w` thick.
static func _tube(root: Node3D, a: Vector3, b: Vector3, w: float, mat: Material, tip := false) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.0 if tip else w
	c.bottom_radius = w
	c.height = a.distance_to(b) + (0.0 if tip else w)
	c.radial_segments = 10
	c.rings = 1
	_put(root, c, mat, (a + b) * 0.5, Basis(Quaternion(Vector3.UP, (b - a).normalized())))


static func _build(root: Node3D, kind: String, finish: String, glow: Variant) -> void:
	var iron := _iron(finish, glow)
	var brass := _brass() if finish == "" else iron
	# the links hang down from the fist (the hand slot's -y is toward the floor in a stance)
	for i in LINKS:
		var l := _put(root, _link, iron, Vector3(0, -0.06 - GAP * i, 0.02),
				Basis.from_euler(Vector3(0, PI * 0.5 * (i % 2), PI * 0.5)).scaled(Vector3(1.0, 1.0, 1.45)))
		l.name = "Link%d" % i
	var end := Vector3(0, -0.06 - GAP * LINKS - 0.04, 0.02)
	match kind:
		"hook":
			# a brass grapple: a thick shank with an eye, three claws curling up to points
			var eye := TorusMesh.new()
			eye.inner_radius = 0.04
			eye.outer_radius = 0.08
			eye.rings = 14
			eye.ring_segments = 6
			_put(root, eye, brass, end + Vector3(0, -0.02, 0), Basis(Vector3.BACK, PI * 0.5))
			_tube(root, end + Vector3(0, -0.08, 0), end + Vector3(0, -0.46, 0), 0.045, brass)
			var base := end + Vector3(0, -0.46, 0)
			_put(root, _ball, brass, base, Basis.from_scale(Vector3.ONE * 0.38))
			for k in 3:
				var a := k / 3.0 * TAU + 0.3
				var d := Vector3(sin(a), 0, cos(a))
				var prev := base
				for j in 6:
					var u := (j + 1) / 6.0 * PI * 0.8
					var p := base + d * (0.22 * sin(u)) + Vector3(0, 0.16 * (1.0 - cos(u)) - 0.1 * sin(u), 0)
					_tube(root, prev, p, 0.04 - 0.004 * j, brass, j == 5)
					prev = p
		"keys":
			# a great brass ring with three big keys hanging off it
			var ring := TorusMesh.new()
			ring.inner_radius = 0.15
			ring.outer_radius = 0.19
			ring.rings = 24
			ring.ring_segments = 8
			var rc := end + Vector3(0, -0.16, 0)
			_put(root, ring, brass, rc, Basis(Vector3.RIGHT, PI * 0.5))
			for k in 3:
				var a := -0.55 + 0.55 * k
				var top := rc + Vector3(sin(a) * 0.17, -cos(a) * 0.17, 0.0)
				var dn := Vector3(sin(a) * 0.35, -1.0, 0.0).normalized()
				var bow := TorusMesh.new()
				bow.inner_radius = 0.045
				bow.outer_radius = 0.085
				bow.rings = 14
				bow.ring_segments = 6
				var bc := top + dn * 0.1
				_put(root, bow, brass, bc, Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * 1.3))
				var s0 := bc + dn * 0.1
				var s1 := s0 + dn * 0.42
				_tube(root, s0, s1, 0.038, brass)
				var side := Vector3(dn.y, -dn.x, 0).normalized() * -1.0
				U.box(root, Vector3(0.12, 0.055, 0.05), brass, s1 - dn * 0.03 + side * 0.07).basis = Basis(Vector3.BACK, atan2(dn.x, -dn.y))
				U.box(root, Vector3(0.09, 0.05, 0.05), brass, s1 - dn * 0.13 + side * 0.06).basis = Basis(Vector3.BACK, atan2(dn.x, -dn.y))
		_:
			# a spiked iron ball on a gold band
			var bc := end + Vector3(0, -0.2, 0)
			_put(root, _ball, iron, bc)
			var band := TorusMesh.new()
			band.inner_radius = 0.19
			band.outer_radius = 0.225
			band.rings = 24
			band.ring_segments = 6
			_put(root, band, brass, bc)
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.055
			cone.height = 0.16
			cone.radial_segments = 8
			cone.rings = 1
			var dirs: Array[Vector3] = [Vector3.DOWN]
			for k in 5:
				var a := k / 5.0 * TAU
				dirs.append(Vector3(cos(a), 0.45, sin(a)).normalized())
				dirs.append(Vector3(cos(a + 0.63), -0.5, sin(a + 0.63)).normalized())
			for d: Vector3 in dirs:
				_put(root, cone, iron, bc + d * 0.24, Basis(Quaternion(Vector3.UP, d)))


## The chain hangs straight down whatever the arm does (the hand slot's own down pointed
## sideways in his stance, so the chain stuck out of his fist like a stick).
class Hang extends Node3D:
	func _process(_delta: float) -> void:
		var b := global_basis
		var s := b.get_scale()
		var fwd := Vector3(b.z.x, 0, b.z.z)
		var yaw := atan2(fwd.x, fwd.z) if fwd.length_squared() > 0.0001 else 0.0
		global_basis = Basis(Vector3.UP, yaw).scaled(s)
