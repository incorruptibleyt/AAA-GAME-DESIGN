class_name WardenArms
extends RefCounted
## The chain the Chain Warden holds (Version 729): a short length of iron links hanging from
## his fist with the end his hold look picks (HeroStyle.HOLDS "chain"): an iron ball, a grapple
## hook, a ring of jailer's keys, or two chains, one in each hand. A weapon finish (Frostforged,
## Emberforged, Gilded, Voidsteel, the Crypt King's) lights the iron in its colour. Built from
## a few primitive meshes on the hand bones, so every look and screen gets it for free.

const LINKS := 4   # (40-critic review of 759, fix 3: "Hollis's chain is hidden in his fist": 2 were)
const GAP := 0.105

static var _link: TorusMesh
static var _ball: SphereMesh


static func _meshes() -> void:
	if _link:
		return
	_link = TorusMesh.new()
	_link.inner_radius = 0.036
	_link.outer_radius = 0.078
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
		root.scale = Vector3.ONE * size * (0.52 if kind == "twin" else 0.62)
		att.add_child(root)
		_build(root, kind if right else "ball", finish, glow)
		_grow_end(root, END_K_TWIN if kind == "twin" else END_K)


## Dec 16 cosmetics hunt, fix 3 ("Hollis's ten weapons are trinkets at his feet": a bell, a
## cage, a ring you can't see in a fight): the end of his chain is drawn this much bigger, the
## links as they were, so each weapon reads by its shape on the Style stage and in a run.
const END_K := 1.75
const END_K_TWIN := 1.45
const LIFT := 0.13


static func _grow_end(root: Node3D, k: float) -> void:
	var at := Vector3(0, -0.05 - GAP * LINKS - 0.03, 0.02)
	var pivot := Node3D.new()
	pivot.name = "End"
	pivot.position = at + Vector3(0, LIFT, 0)   # (bigger, it sank into the floor: one link fewer, the end hung higher)
	var last := root.get_node_or_null("Link%d" % (LINKS - 1))
	if last:
		root.remove_child(last)
		last.free()
	pivot.scale = Vector3.ONE * k
	for c in root.get_children():
		if c is Node3D and not str(c.name).begins_with("Link"):
			root.remove_child(c)
			pivot.add_child(c)
			(c as Node3D).position -= at
	root.add_child(pivot)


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


## 40-critic review of 759, fix 3 ("Hollis has 10 weapons and 6 are the same spiked ball"):
## each finish ends his chain in a shape of its own. The Classic chain ends in an open
## jailer's manacle, the Crypt King's in a crowned skull with burning eyes, Frostforged in a
## cluster of ice crystals, Gilded in a gold alarm bell, Voidsteel in an iron cage round a
## void orb, and Emberforged in a jailer's lantern with a fire inside.
static func end_shape(kind: String, finish: String) -> String:
	if kind == "ball":
		return str({"crypt": "skull", "frost": "crystal", "gold": "bell", "void": "cage"}.get(finish, "ball"))
	return kind


## 40-critic review of 766, fix 4 ("Hollis's lash reads as a flat cyan beam"): the end his
## look gives his chain (`kind`, `finish` as in dress), alone, for the tip of a lash. Built
## the same as the one in his fist, then the links taken off; its joint to the chain is the
## node's origin and the shape hangs along its -y.
static func end_piece(kind: String, finish: String, glow: Variant) -> Node3D:
	_meshes()
	var root := Node3D.new()
	var inner := Node3D.new()
	root.add_child(inner)
	_build(inner, "ball" if kind == "twin" else kind, finish, glow)
	for c in inner.get_children():
		if str(c.name).begins_with("Link"):
			inner.remove_child(c)
			c.free()
	inner.position = Vector3(0, 0.05 + GAP * LINKS + 0.03, -0.02)   # (the end's joint at the origin)
	return root


## The links: bright steel (or the finish's metal), so the chain reads against his teal coat.
static func _steel(finish: String, glow: Variant) -> StandardMaterial3D:
	var m := _iron(finish, glow)
	if finish == "":
		m.albedo_color = Color(0.78, 0.8, 0.86)
		m.roughness = 0.22
		m.rim = 0.6
	return m


static func _glowing(col: Color, energy := 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


static func _build(root: Node3D, kind: String, finish: String, glow: Variant) -> void:
	var iron := _iron(finish, glow)
	var brass := _brass() if finish == "" else iron
	var links := _steel(finish, glow)
	# the links hang down from the fist (the hand slot's -y is toward the floor in a stance)
	for i in LINKS:
		var l := _put(root, _link, links, Vector3(0, -0.05 - GAP * i, 0.02),
				Basis.from_euler(Vector3(0, PI * 0.5 * (i % 2), PI * 0.5)).scaled(Vector3(1.0, 1.0, 1.5)))
		l.name = "Link%d" % i
	var end := Vector3(0, -0.05 - GAP * LINKS - 0.03, 0.02)
	match end_shape(kind, finish):
		"cuff":
			# an open iron manacle: a thick ring, its hinge, and a brass lock with a keyhole
			var ring := TorusMesh.new()
			ring.inner_radius = 0.11
			ring.outer_radius = 0.165
			ring.rings = 24
			ring.ring_segments = 8
			var rc := end + Vector3(0, -0.15, 0)
			var cuff := Node3D.new()   # (turned three-quarters, so the ring reads as a ring from the front and on a card)
			cuff.position = rc
			cuff.rotation.y = 0.6
			root.add_child(cuff)
			_put(cuff, ring, iron, Vector3.ZERO, Basis(Vector3.RIGHT, PI * 0.5))
			U.box(cuff, Vector3(0.09, 0.07, 0.08), iron, Vector3(0, 0.15, 0))   # (the hinge, where the chain holds it)
			var lock := Vector3(0, -0.17, 0.0)
			U.box(cuff, Vector3(0.16, 0.13, 0.09), brass, lock)
			U.sphere(cuff, 0.022, _glowing(Color(0.05, 0.03, 0.02), 0.0), lock + Vector3(0, 0.01, 0.046))
			U.box(cuff, Vector3(0.018, 0.04, 0.01), _glowing(Color(0.05, 0.03, 0.02), 0.0), lock + Vector3(0, -0.025, 0.046))
		"skull":
			# the Crypt King's: a bone skull in a gold crown, its eyes burning violet
			var bone := StandardMaterial3D.new()
			bone.albedo_color = Color(0.93, 0.89, 0.78)
			bone.roughness = 0.55
			bone.rim_enabled = true
			bone.rim = 0.35
			var gold := _brass()
			gold.albedo_color = Color(1.0, 0.78, 0.3)
			gold.emission_energy_multiplier = 0.5
			var head := Node3D.new()   # (its face turned a little to the side the cards are taken from)
			head.position = end + Vector3(0, -0.2, 0)
			head.rotation.y = 0.5
			root.add_child(head)
			root = head
			var hc := Vector3.ZERO
			U.sphere(root, 0.17, bone, hc).scale = Vector3(1.0, 0.95, 1.05)
			U.box(root, Vector3(0.2, 0.08, 0.16), bone, hc + Vector3(0, -0.15, 0.03))   # (the jaw)
			var dark := _glowing(Color(0.04, 0.02, 0.06), 0.0)
			var eye := _glowing(Color(0.75, 0.35, 1.0), 4.0)
			for sx in [-1.0, 1.0]:
				U.sphere(root, 0.05, dark, hc + Vector3(sx * 0.065, 0.0, 0.135))
				U.sphere(root, 0.026, eye, hc + Vector3(sx * 0.065, 0.0, 0.17))
			U.box(root, Vector3(0.03, 0.04, 0.03), dark, hc + Vector3(0, -0.07, 0.16))   # (the nose)
			for k in 4:   # (teeth)
				U.box(root, Vector3(0.028, 0.035, 0.02), bone, hc + Vector3(-0.045 + 0.03 * k, -0.105, 0.155))
			var band := CylinderMesh.new()
			band.top_radius = 0.15
			band.bottom_radius = 0.14
			band.height = 0.06
			band.radial_segments = 16
			_put(root, band, gold, hc + Vector3(0, 0.12, 0))
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.035
			cone.height = 0.11
			cone.radial_segments = 6
			cone.rings = 1
			for k in 5:
				var a := k / 5.0 * TAU + PI * 0.5
				_put(root, cone, gold, hc + Vector3(cos(a) * 0.13, 0.19, sin(a) * 0.13))
			U.sphere(root, 0.032, eye, hc + Vector3(0, 0.12, 0.15))   # (the crown's jewel)
		"crystal":
			# Frostforged: a cluster of ice crystals, the longest pointing down
			var ice := StandardMaterial3D.new()
			ice.albedo_color = Color(0.72, 0.92, 1.0)
			ice.metallic = 0.2
			ice.roughness = 0.08
			ice.emission_enabled = true
			ice.emission = Color(0.35, 0.8, 1.0)
			ice.emission_energy_multiplier = 0.9
			ice.rim_enabled = true
			ice.rim = 0.8
			var cc := end + Vector3(0, -0.08, 0)
			U.sphere(root, 0.07, ice, cc)
			for spec: Array in [[Vector3(0, -1, 0), 0.42, 0.075], [Vector3(0.7, -0.55, 0.2), 0.27, 0.055],
					[Vector3(-0.65, -0.6, 0.25), 0.3, 0.06], [Vector3(0.2, -0.5, -0.7), 0.24, 0.05],
					[Vector3(-0.3, -0.35, 0.8), 0.22, 0.05], [Vector3(0.75, 0.1, -0.35), 0.17, 0.04]]:
				var d: Vector3 = (spec[0] as Vector3).normalized()
				var ln: float = spec[1]
				var w: float = spec[2]
				var prism := CylinderMesh.new()
				prism.top_radius = w
				prism.bottom_radius = w
				prism.height = ln * 0.7
				prism.radial_segments = 6
				prism.rings = 1
				var q := Basis(Quaternion(Vector3.UP, d))
				_put(root, prism, ice, cc + d * ln * 0.35, q)
				var tip := CylinderMesh.new()
				tip.top_radius = 0.0
				tip.bottom_radius = w
				tip.height = ln * 0.3
				tip.radial_segments = 6
				tip.rings = 1
				_put(root, tip, ice, cc + d * ln * 0.85, q)
		"bell":
			# Gilded: the gaol's gold alarm bell, its lip and clapper
			var bc := end + Vector3(0, -0.06, 0)
			U.sphere(root, 0.1, iron, bc + Vector3(0, -0.04, 0)).scale = Vector3(1, 0.8, 1)
			var body := CylinderMesh.new()
			body.top_radius = 0.1
			body.bottom_radius = 0.21
			body.height = 0.27
			body.radial_segments = 20
			body.rings = 3
			_put(root, body, iron, bc + Vector3(0, -0.18, 0))
			var lip := TorusMesh.new()
			lip.inner_radius = 0.19
			lip.outer_radius = 0.235
			lip.rings = 24
			lip.ring_segments = 8
			_put(root, lip, iron, bc + Vector3(0, -0.315, 0))
			var band := TorusMesh.new()
			band.inner_radius = 0.135
			band.outer_radius = 0.16
			band.rings = 20
			band.ring_segments = 6
			_put(root, band, iron, bc + Vector3(0, -0.14, 0))
			U.sphere(root, 0.055, iron, bc + Vector3(0, -0.36, 0))   # (the clapper, just showing)
		"cage":
			# Voidsteel: an iron cage of hoops round a void orb that glows through the bars
			var cc := end + Vector3(0, -0.2, 0)
			var orb := _glowing(Color(0.62, 0.3, 1.0), 3.2)
			U.sphere(root, 0.12, orb, cc)
			U.sphere(root, 0.05, _glowing(Color(0.95, 0.85, 1.0), 4.0), cc + Vector3(0.03, 0.03, 0.08))
			var hoop := TorusMesh.new()
			hoop.inner_radius = 0.18
			hoop.outer_radius = 0.205
			hoop.rings = 28
			hoop.ring_segments = 6
			for k in 3:
				_put(root, hoop, iron, cc, Basis(Vector3.UP, k * PI / 3.0) * Basis(Vector3.RIGHT, PI * 0.5))
			_put(root, hoop, iron, cc, Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 1.0)))
			U.cylinder(root, 0.05, 0.05, iron, cc + Vector3(0, 0.19, 0))
			U.cylinder(root, 0.04, 0.06, iron, cc + Vector3(0, -0.25, 0))
		"lantern":
			# Emberforged: the jailer's lantern, iron posts round a fire
			var lc := end + Vector3(0, -0.22, 0)
			var roof := CylinderMesh.new()
			roof.top_radius = 0.03
			roof.bottom_radius = 0.15
			roof.height = 0.1
			roof.radial_segments = 4
			roof.rings = 1
			_put(root, roof, iron, lc + Vector3(0, 0.18, 0), Basis(Vector3.UP, PI * 0.25))
			var eye := TorusMesh.new()
			eye.inner_radius = 0.03
			eye.outer_radius = 0.055
			eye.rings = 12
			eye.ring_segments = 6
			_put(root, eye, iron, lc + Vector3(0, 0.25, 0), Basis(Vector3.BACK, PI * 0.5))
			U.box(root, Vector3(0.24, 0.04, 0.24), iron, lc + Vector3(0, -0.14, 0))
			U.box(root, Vector3(0.22, 0.03, 0.22), iron, lc + Vector3(0, 0.12, 0))
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				U.box(root, Vector3(0.03, 0.26, 0.03), iron, lc + Vector3(k.x * 0.095, 0, k.y * 0.095))
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(1.0, 0.55, 0.15, 0.35)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.emission_enabled = true
			glass.emission = Color(1.0, 0.45, 0.1)
			glass.emission_energy_multiplier = 0.8
			U.box(root, Vector3(0.18, 0.24, 0.18), glass, lc)
			U.sphere(root, 0.06, _glowing(Color(1.0, 0.82, 0.4), 4.5), lc + Vector3(0, -0.03, 0)).scale = Vector3(1, 1.5, 1)
			U.sphere(root, 0.085, _glowing(Color(1.0, 0.42, 0.08), 2.5), lc + Vector3(0, -0.05, 0)).scale = Vector3(1, 1.2, 1)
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
	## (40-critic review of 759, fix 3: a weapon card's camera framed the chain before it had
	## swung down, so the picture cut its end off; LookShots hangs it first)
	func hang_now() -> void:
		var att := get_parent() as BoneAttachment3D
		if att != null:
			var sk := att.get_skeleton()
			if sk != null:
				sk.force_update_all_bone_transforms()
			att.on_skeleton_update()
		_process(0.0)

	func _process(_delta: float) -> void:
		var b := global_basis
		var s := b.get_scale().abs()   # (a mirrored hero gave a negative scale, and the chain stood up)
		var fwd := Vector3(b.z.x, 0, b.z.z)
		var yaw := atan2(fwd.x, fwd.z) if fwd.length_squared() > 0.0001 else 0.0
		global_basis = Basis(Vector3.UP, yaw).scaled(s)
