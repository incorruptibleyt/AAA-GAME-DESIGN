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
		var haft := _haft(att, root.scale.x, finish, glow)
		haft.add_child(root)
		root.position = Vector3(0, (HAFT + 0.06) * root.scale.x, 0)
		_build(root, kind if right else "ball", finish, glow, HELD_LINKS)
		_grow_end(root, END_K_TWIN if kind == "twin" else END_K, HELD_LINKS)
		_fit(root)
		_end_fx(root, end_shape(kind if right else "ball", finish), glow)
		root.reach = _reach(root)


## Dec 16 cosmetics hunt, fix 3 ("Hollis's ten weapons are trinkets at his feet": a bell, a
## cage, a ring you can't see in a fight): the end of his chain is drawn this much bigger, the
## links as they were, so each weapon reads by its shape on the Style stage and in a run.
const END_K := 1.75
const END_K_TWIN := 1.45
const LIFT := 0.13
## Dec 20 (Jesse: "Hollis is a paid hero... his weapons should look the best"): his chain
## hung so far that its end sank through the floor and his glow ring painted it (the
## manacle's lock showed teal), and from the fight camera it was a dot under him. Two
## links hang from his fist now (two more wrap round it), so the end swings at his shins.
const HELD_LINKS := 3
const HAFT := 0.42   # how far the flail's haft rises out of his fist


static func _grow_end(root: Node3D, k: float, n := LINKS) -> void:
	var at := Vector3(0, -0.05 - GAP * n - 0.03, 0.02)
	var pivot := Node3D.new()
	pivot.name = "End"
	pivot.position = at + Vector3(0, LIFT, 0)   # (bigger, it sank into the floor: one link fewer, the end hung higher)
	var last := root.get_node_or_null("Link%d" % (n - 1))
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
	_forge(m)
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
	_forge(m)
	return m


## Dec 20 (Jesse: "Hollis is a paid hero... should look the best"): the other four heroes'
## weapons are sculpts with hammer marks and worn edges; his were smooth toy shapes. His iron
## and brass take a hammered face (a dented normal map, laid on by position so every shape
## gets it without UVs) and a brighter worn rim.
static var _dents: ImageTexture

static func _forge(m: StandardMaterial3D) -> void:
	if _dents == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		n.frequency = 0.07
		n.seed = 7
		var img := n.get_seamless_image(128, 128)
		img.bump_map_to_normal_map(4.0)
		img.generate_mipmaps()
		_dents = ImageTexture.create_from_image(img)
	m.normal_enabled = true
	m.normal_texture = _dents
	m.normal_scale = 0.8
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 5.0
	m.rim_enabled = true
	m.rim = maxf(m.rim, 0.55)
	m.rim_tint = 0.3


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


static func _build(root: Node3D, kind: String, finish: String, glow: Variant, n := LINKS) -> void:
	var iron := _iron(finish, glow)
	var brass := _brass() if finish == "" else iron
	var links := _steel(finish, glow)
	# the links hang down from the fist (the hand slot's -y is toward the floor in a stance)
	for i in n:
		var l := _put(root, _link, links, Vector3(0, -0.05 - GAP * i, 0.02),
				Basis.from_euler(Vector3(0, PI * 0.5 * (i % 2), PI * 0.5)).scaled(Vector3(1.0, 1.0, 1.5)))
		l.name = "Link%d" % i
	var end := Vector3(0, -0.05 - GAP * n - 0.03, 0.02)
	var before := root.get_child_count()
	var shape := end_shape(kind, finish)
	_end(root, end, shape, iron, brass, glow)
	# (Jan 1 2027: the Frostforged crystals and the Emberforged lantern are sculpted, ForgedArms.sculpt)
	ForgedArms.sculpt(root, ForgedArms._solid(root, before), shape, finish, glow)


static func _end(root: Node3D, end: Vector3, shape: String, iron: StandardMaterial3D, brass: StandardMaterial3D, glow: Variant) -> void:
	match shape:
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
				var s1 := s0 + dn * 0.3   # (Dec 20: 0.42, the ring of keys hung down past his knees)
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


## Dec 20: a jailer's flail. The other heroes hold a weapon that stands out of the fist; he
## held a chain hanging from his knuckles, its end down at (and through) the floor. Now an
## iron haft rises out of his fist (leather-bound grip, a brass collar, an eye at its head)
## and the chain hangs from its head, so the end swings at knee height and his fist reads
## as armed from above. The haft stands up out of his fist whatever way the borrowed Rogue
## hand is turned (Rise); the chain hangs from it. Returns the standing node.
static func _haft(att: BoneAttachment3D, sc: float, finish: String, glow: Variant) -> Node3D:
	var rise := Rise.new()
	rise.name = "WardenChainHaft"
	att.add_child(rise)
	var haft := Node3D.new()
	haft.scale = Vector3.ONE * sc
	rise.add_child(haft)
	var iron := _iron(finish, glow)
	var brass := _brass() if finish == "" else _steel(finish, glow)
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.28, 0.16, 0.1)
	leather.roughness = 0.75
	leather.rim_enabled = true
	leather.rim = 0.3
	_forge(leather)
	leather.metallic = 0.0
	var rod := CylinderMesh.new()
	rod.top_radius = 0.034
	rod.bottom_radius = 0.04
	rod.height = HAFT + 0.12
	rod.radial_segments = 10
	rod.rings = 1
	_put(haft, rod, iron, Vector3(0, (HAFT - 0.12) * 0.5, 0))
	U.sphere(haft, 0.062, brass, Vector3(0, -0.13, 0))   # (the pommel under his fist)
	for i in 3:   # (the leather grip, three wound bands round his fist)
		var band := TorusMesh.new()
		band.inner_radius = 0.034
		band.outer_radius = 0.058
		band.rings = 14
		band.ring_segments = 6
		_put(haft, band, leather, Vector3(0, -0.07 + 0.06 * i, 0), Basis(Vector3.RIGHT, 0.25 * (i - 1)))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.05
	collar.bottom_radius = 0.07
	collar.height = 0.07
	collar.radial_segments = 12
	collar.rings = 1
	_put(haft, collar, brass, Vector3(0, HAFT - 0.06, 0))
	var eye := TorusMesh.new()
	eye.inner_radius = 0.03
	eye.outer_radius = 0.058
	eye.rings = 14
	eye.ring_segments = 6
	_put(haft, eye, iron, Vector3(0, HAFT + 0.03, 0), Basis(Vector3.BACK, PI * 0.5))
	return rise


## The flail's haft stands up out of his fist, leaning a little out from his side (the hand
## slot of the Rogue's idle that he moves with points back along his forearm, and a haft
## along it lay flat behind his wrist).
class Rise extends Node3D:
	func _process(_delta: float) -> void:
		var p := get_parent() as Node3D
		if p == null:
			return
		var b := p.global_basis
		var s := b.get_scale().abs()
		var att := p as BoneAttachment3D
		var sk := att.get_skeleton() if att else null
		var out := Vector3.ZERO
		if sk != null:   # (leaning out from his side: straight up, it stood in front of his sash)
			out = global_position - sk.global_position
			out.y = 0.0
			out = out.normalized() if out.length() > 0.01 else Vector3.ZERO
		var up := (Vector3.UP + out * 0.4).normalized()
		# (keeps his facing round the upright, so the chain's end faces the way he does: the
		# Crypt King's skull showed the back of its head)
		var fwd := sk.global_basis.z if sk != null else b.z   # (his own facing: the hand's turned the ring of keys edge-on)
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
		var z := (fwd - up * up.dot(fwd)).normalized()
		global_basis = Basis(up.cross(z), up, z).orthonormalized().scaled(s)


## Dec 20 (Jesse: "the way the warden holds each weapon looks weird"): at 1.75x every end
## hung lower than his haft is high, so the floor guard (Hang) held it out stiffly at a slant,
## the keys sideways across his legs, the chain flat; and the ends were as big as his chest.
## Each end is shrunk until the whole chain hangs straight down from the haft with room under
## it (measured in the lab: the haft's head stands 0.92 of the chain's own size above his
## feet in a run, more on the Style stage).
const MAX_REACH := 0.76

static func _fit(root: Node3D) -> void:
	var end := root.get_node_or_null("End") as Node3D
	if end == null:
		return
	var top := -end.position.y   # (the end's joint, below the haft's head)
	var reach := _reach(root)
	if reach > MAX_REACH and reach > top + 0.01:
		end.scale *= clampf((MAX_REACH - top) / (reach - top), 0.45, 1.0)


## How far below the chain's top its lowest point hangs, in its own space.
static func _reach(root: Node3D) -> float:
	var low := 0.0
	for g in root.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		var xf := mi.transform
		var up := mi.get_parent() as Node3D
		while up != null and up != root:   # (in the chain's own space: it may not be in the tree yet)
			xf = up.transform * xf
			up = up.get_parent() as Node3D
		low = minf(low, (xf * mi.mesh.get_aabb()).position.y)
	return -low


## Dec 20: each finish's end is alive, a few specks of its own (embers rising off the
## lantern, frost falling off the ice, void motes round the cage, the skull's violet breath,
## glints off the bell; a Glow's colour off the plain ends). Left in the world, so a swing
## draws a short trail of them. Not on a lash's copy (those come and go too fast).
static func _end_fx(root: Node3D, shape: String, glow: Variant) -> void:
	var end := root.get_node_or_null("End") as Node3D
	if end == null:
		return
	var col: Variant = {"lantern": Color(1.0, 0.55, 0.15), "crystal": Color(0.72, 0.93, 1.0), "cage": Color(0.72, 0.45, 1.0),
			"skull": Color(0.78, 0.4, 1.0), "bell": Color(1.0, 0.86, 0.45)}.get(shape, glow if glow is Color else null)
	if col == null:
		return
	var p := Fx.sparkle_trail(col)
	p.name = "EndFx"
	p.set_meta("fx", true)   # (CharacterVisual leaves it out of the hero's flash and lines)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.amount = 8
	p.lifetime = 0.9
	p.scale_amount_min = 0.07
	p.scale_amount_max = 0.13
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.35
	p.spread = 35.0
	match shape:
		"lantern":
			p.mesh = Fx._shaped("dot")
			p.gravity = Vector3(0, 0.9, 0)
		"crystal":
			p.direction = Vector3.DOWN
			p.gravity = Vector3(0, -0.5, 0)
			p.lifetime = 1.1
		"cage":
			p.mesh = Fx._shaped("dot")
			p.spread = 180.0
			p.gravity = Vector3(0, 0.15, 0)
			p.amount = 10
		"skull":
			p.mesh = Fx._shaped("soft")
			p.gravity = Vector3(0, 0.5, 0)
			p.scale_amount_max = 0.18
		"bell":
			p.amount = 5
			p.lifetime = 1.3
			p.gravity = Vector3.ZERO
		_:
			p.amount = 5
			p.lifetime = 1.1
	p.position = Vector3(0, -0.2, 0)
	end.add_child(p)


## The chain hangs straight down whatever the arm does (the hand slot's own down pointed
## sideways in his stance, so the chain stuck out of his fist like a stick).
class Hang extends Node3D:
	## (40-critic review of 759, fix 3: a weapon card's camera framed the chain before it had
	## swung down, so the picture cut its end off; LookShots hangs it first)
	func hang_now() -> void:
		var att := _att()
		if att != null:
			var sk := att.get_skeleton()
			if sk != null:
				sk.force_update_all_bone_transforms()
			att.on_skeleton_update()
		var rise := get_parent() as Rise
		if rise != null:
			rise._process(0.0)
		_process(0.0)

	func _att() -> BoneAttachment3D:
		var p := get_parent()
		while p != null and not p is BoneAttachment3D:
			p = p.get_parent()
		return p as BoneAttachment3D

	## Dec 20: it swings. The end lags behind as his hand moves (a spring, so it overshoots
	## and settles) and sways a little while he stands, so the chain reads as heavy iron on
	## the Style stage and trails out from him in a fight, where hanging straight down it
	## was a dot under the camera.
	var reach := 0.0   # how far the end hangs below the haft's head (WardenArms._reach)
	var _last := Vector3.INF
	var _sw := Vector2.ZERO
	var _sv := Vector2.ZERO
	var _t := randf() * 10.0

	func _process(delta: float) -> void:
		var b := global_basis
		var s := b.get_scale().abs()   # (a mirrored hero gave a negative scale, and the chain stood up)
		var fwd := Vector3(b.z.x, 0, b.z.z)
		var yaw := atan2(fwd.x, fwd.z) if fwd.length_squared() > 0.0001 else 0.0
		var here := global_position
		if delta > 0.0:
			_t += delta
			var vel := Vector2.ZERO
			if _last != Vector3.INF:
				vel = Vector2(here.x - _last.x, here.z - _last.z) / delta
			var aim := (-vel * 0.1).limit_length(0.95) + Vector2(sin(_t * 1.7), cos(_t * 1.3)) * 0.06
			_sv += ((aim - _sw) * 60.0 - _sv * 7.0) * minf(delta, 0.05)
			_sw = (_sw + _sv * minf(delta, 0.05)).limit_length(1.1)
		_last = here
		# never through the floor: held out at least as far as keeps its end above his feet
		var att := _att()
		var sk := att.get_skeleton() if att else null
		if sk and reach > 0.0:
			var c := (here.y - sk.global_position.y - 0.04) / (reach * s.y)
			if c < 1.0:
				var least := acos(clampf(c, -1.0, 1.0))
				if _sw.length() < least:
					var out := Vector2(here.x - sk.global_position.x, here.z - sk.global_position.z)
					var way := _sw.normalized() if _sw.length() > 0.05 else (out.normalized() if out.length() > 0.01 else Vector2.RIGHT)
					_sw = way * minf(least, 1.4)
		var tilt := Basis.IDENTITY
		if _sw.length() > 0.001:
			var d := Vector3(_sw.x, 0.0, _sw.y)
			tilt = Basis(Vector3.DOWN.cross(d.normalized()).normalized(), d.length())
		global_basis = tilt * Basis(Vector3.UP, yaw).scaled(s)
