class_name CentrePiece
## Version 515 (review of 509, fix 7, "a centre piece you could name per place"): the shrine
## in the middle of a room (RoomPlan "shrine", the round dais) carries the place's own built
## centre piece instead of one more of its pillars: a bone altar in the Crypt, a frozen throne
## in the Ossuary, a great fire bowl in the Catacomb, a fountain in the Drowned Vault, a giant
## glowing mushroom in the Grotto, the Pharaoh's coffin in the Tomb, a mine cart on a
## turntable in the Mine, a reading lectern with a floating book in the Library, an anvil at
## the forge in the Foundry, a star caught in a ring of floating stones in the Abyss, and a
## crucible of molten iron in the Furnace Catacomb. Each is about two metres across and no
## taller than the pillar it replaces, so it never hides more of the fight than that did.

const P = preload("res://scripts/props.gd")

static var _made := {}


## Builds the place's piece standing on top of the dais at `p` (the dais's top). Returns
## false where the place has none (the caller puts the place's pillar there instead).
static func build(parent: Node3D, p: Vector3, kind: String) -> bool:
	var mesh := piece(kind)
	if mesh == null:
		return false
	var n := Node3D.new()
	n.position = p
	n.rotation.y = randf_range(-0.25, 0.25)   # (faces the camera, a little turned)
	parent.add_child(n)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# Version 530 (review of 519, fix 4, "centre pieces too small to name"): drawn
	# PIECE_SCALE times bigger, with a light at its heart in the place's colour.
	mi.scale = Vector3.ONE * (PIECE_SCALE_TALL if kind == "ice" else PIECE_SCALE)
	n.add_child(mi)
	_extras(n, kind)
	_heart(n, kind)
	# Version 633 (review of 609, fix 6, "on Low the centre pieces go flat"): halos on its
	# glowing parts and round its heart, shown while there's no glow pass
	LowGlow.scan(mi, 4)
	var hc: Color = HEART.get("furnace" if P._furnace() else kind, Color(1.0, 0.8, 0.5))
	LowGlow.halo(n, Vector3.UP * 1.6, 5.2, Color(hc.r, hc.g, hc.b, 0.55))
	return true


const PIECE_SCALE := 1.55
const PIECE_SCALE_TALL := 1.3   # (the Ossuary throne's crystal fan is tall already: it hid the room behind it)
## The light at each piece's heart (the altar's candles, the fire bowl, the fountain's water...).
const HEART := {
	"bone": Color(1.0, 0.72, 0.35), "ice": Color(0.45, 0.8, 1.0), "ember": Color(1.0, 0.5, 0.15),
	"water": Color(0.3, 0.85, 1.0), "fungus": Color(0.45, 0.75, 1.0), "sand": Color(1.0, 0.8, 0.35),
	"mine": Color(0.75, 0.4, 1.0), "library": Color(1.0, 0.85, 0.5), "foundry": Color(1.0, 0.55, 0.2),
	"abyss": Color(1.0, 0.85, 0.5), "furnace": Color(1.0, 0.4, 0.12),
}

static func _heart(n: Node3D, kind: String) -> void:
	if P._furnace():
		kind = "furnace"
	var col: Color = HEART.get(kind, Color(1.0, 0.8, 0.5))
	if not Game._high_graphics:   # (Low graphics: no extra light, only a brighter glow)
		P._glow_pool(n, 4.2, Color(col.r, col.g, col.b, 0.3))
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 2.2
	l.omni_range = 4.6
	l.shadow_enabled = false
	l.position = Vector3.UP * 1.6
	n.add_child(l)
	P._glow_pool(n, 4.2, Color(col.r, col.g, col.b, 0.22))


## Version 530 (review of 519, fix 4, "the same dais on every floor"): each place's dais has
## its own shape under the piece, its top at 0.6 like the round one: a square stepped plinth
## of stone in the Crypt, the Tomb and the Library; a six-sided block in the Ossuary and the
## Abyss; eight sides with a ring of iron teeth in the Foundry and the furnaces; a round basin
## with a water ring in the Drowned Vault; a mossy mound in the Grotto; a rail ring in the
## Mine. Returns false where the place keeps the round dais.
static func dais(parent: Node3D, p: Vector3, kind: String, wall: Material, trim: Material) -> bool:
	if P._furnace():
		kind = "furnace"
	match kind:
		"bone", "sand", "library":
			U.box(parent, Vector3(3.3, 0.32, 3.3), wall, p + Vector3.UP * 0.16).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			U.box(parent, Vector3(3.42, 0.08, 3.42), trim, p + Vector3.UP * 0.32)
			U.box(parent, Vector3(2.4, 0.26, 2.4), wall, p + Vector3.UP * 0.47)
			U.box(parent, Vector3(2.5, 0.06, 2.5), trim, p + Vector3.UP * 0.6)
			if kind == "sand":
				for sx: float in [-1.0, 1.0]:
					for sz: float in [-1.0, 1.0]:
						U.cone(parent, 0.22, 0.55, trim, p + Vector3(sx * 1.45, 0.36, sz * 1.45))   # little obelisks
		"ice", "abyss":
			_prism(parent, 1.75, 0.34, wall, p, 6)
			_prism(parent, 1.8, 0.07, trim, p + Vector3.UP * 0.3, 6)
			_prism(parent, 1.2, 0.26, wall, p + Vector3.UP * 0.34, 6)
			_prism(parent, 1.25, 0.06, trim, p + Vector3.UP * 0.56, 6)
		"foundry", "furnace", "ember":
			_prism(parent, 1.7, 0.36, wall, p, 8)
			_prism(parent, 1.2, 0.3, wall, p + Vector3.UP * 0.32, 8)
			_prism(parent, 1.26, 0.06, trim, p + Vector3.UP * 0.56, 8)
			if kind != "ember":
				for i in 12:
					var a := TAU * i / 12.0
					var t := U.box(parent, Vector3(0.34, 0.3, 0.3), trim, p + Vector3(cos(a), 0.0, sin(a)) * 1.78 + Vector3.UP * 0.15)
					t.rotation.y = -a
		"water":
			U.cylinder(parent, 1.7, 0.4, wall, p).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			U.cylinder(parent, 1.78, 0.08, trim, p + Vector3.UP * 0.36)
			U.cylinder(parent, 1.5, 0.03, U.unlit(Color(0.15, 0.55, 0.75, 0.9)), p + Vector3.UP * 0.41)
			U.cylinder(parent, 1.05, 0.2, wall, p + Vector3.UP * 0.4)
			U.cylinder(parent, 1.1, 0.05, trim, p + Vector3.UP * 0.57)
		"fungus":
			U.cylinder(parent, 1.65, 0.36, wall, p).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			U.cylinder(parent, 1.15, 0.26, wall, p + Vector3.UP * 0.34)
			var moss := U.mat(Color(0.22, 0.42, 0.3), 1.0)
			for i in 9:
				var a := TAU * i / 9.0 + 0.3
				U.sphere(parent, 0.32 + 0.08 * (i % 3), moss, p + Vector3(cos(a), 0.0, sin(a)) * 1.55 + Vector3.UP * 0.22)
		"mine":
			U.cylinder(parent, 1.65, 0.34, wall, p).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			U.cylinder(parent, 1.15, 0.26, wall, p + Vector3.UP * 0.34)
			U.cylinder(parent, 1.2, 0.06, trim, p + Vector3.UP * 0.56)
			var iron := U.mat(Color(0.3, 0.28, 0.3), 0.5)
			for i in 16:
				var a := TAU * i / 16.0
				var tie := U.box(parent, Vector3(0.16, 0.06, 0.5), trim, p + Vector3(cos(a), 0.0, sin(a)) * 1.45 + Vector3.UP * 0.37)
				tie.rotation.y = -a
			U.cylinder(parent, 1.62, 0.04, iron, p + Vector3.UP * 0.38)
		_:
			return false
	return true


static func _prism(parent: Node3D, r: float, h: float, mat: Material, base: Vector3, sides: int) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = sides
	c.rings = 0
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = base + Vector3.UP * h * 0.5
	return mi


static func piece(kind: String) -> ArrayMesh:
	if P._furnace():
		kind = "furnace"
	if _made.has(kind):
		return _made[kind]
	var parts := []
	match kind:
		"bone": _altar(parts)
		"ice": _throne(parts)
		"ember": _fire_bowl(parts)
		"water": _fountain(parts)
		"fungus": _mushroom(parts)
		"sand": _coffin(parts)
		"mine": _turntable(parts)
		"library": _lectern(parts)
		"foundry": _anvil(parts)
		"abyss": _star_well(parts)
		"furnace": _crucible(parts)
		_: return null
	_made[kind] = P._bake(parts)
	return _made[kind]


## Soft glows and moving bits that can't be baked into one mesh.
static func _extras(n: Node3D, kind: String) -> void:
	if P._furnace():
		kind = "furnace"
	match kind:
		"ember", "furnace", "foundry":
			P._glow_pool(n, 3.2, Color(1.0, 0.45, 0.12, 0.26))
		"fungus":
			P._glow_pool(n, 3.0, Color(0.4, 0.7, 1.0, 0.24))
		"abyss":
			P._glow_pool(n, 3.0, Color(1.0, 0.82, 0.45, 0.26))
			# the star turns slowly in its ring of stones
			var ring := n.get_child(0) as Node3D
			if ring:
				var tw := ring.create_tween().set_loops()
				tw.tween_property(ring, "rotation:y", ring.rotation.y + TAU, 24.0).from(ring.rotation.y)
		"mine":
			P._glow_pool(n, 2.6, Color(0.7, 0.35, 1.0, 0.2))
		"library":
			P._glow_pool(n, 2.4, Color(1.0, 0.85, 0.5, 0.2))
		"water":
			P._glow_pool(n, 2.6, Color(0.3, 0.8, 1.0, 0.18))


static func _m(col: Color, rough := 0.85, glow := 0.0) -> Material:
	var key := col.to_html() + str(rough) + str(glow)
	if not _made.has(key):
		_made[key] = U.mat(col, rough, glow)
	return _made[key]


static func _box(parts: Array, at: Vector3, size: Vector3, mat: Material, b := Basis.IDENTITY) -> void:
	parts.append([P._cube(), P._xf(at, size, b), mat])


static func _ball(parts: Array, at: Vector3, size: Vector3, mat: Material, b := Basis.IDENTITY) -> void:
	parts.append([P._sphere(), P._xf(at, size, b), mat])


static func _cyl(parts: Array, at: Vector3, top: float, bottom: float, h: float, mat: Material, sides := 12, b := Basis.IDENTITY) -> void:
	parts.append([P._cone(top, bottom, h, sides), P._xf(at, Vector3.ONE, b), mat])


## A skull: the dome, the cheeks, two dark eyes and a nose, a jaw of teeth. `s` its size.
static func _skull(parts: Array, at: Vector3, s: float, bone: Material, dark: Material) -> void:
	_ball(parts, at + Vector3(0, 0.1, 0) * s, Vector3(0.42, 0.4, 0.44) * s, bone)
	_box(parts, at + Vector3(0, -0.22, 0.12) * s, Vector3(0.5, 0.22, 0.42) * s, bone)
	for sx: float in [-1.0, 1.0]:
		_ball(parts, at + Vector3(sx * 0.16, 0.02, 0.36) * s, Vector3(0.12, 0.11, 0.06) * s, dark)
	_box(parts, at + Vector3(0, -0.12, 0.42) * s, Vector3(0.07, 0.09, 0.04) * s, dark)
	for i in 5:
		_box(parts, at + Vector3(-0.16 + i * 0.08, -0.3, 0.33) * s, Vector3(0.055, 0.08, 0.04) * s, bone)


# ---------------------------------------------------------------- the pieces

## Bone Crypt: a black stone altar with a great skull on it, candles at its corners and
## bones laid along its foot, in front of the King's empty throne.
static func _altar(parts: Array) -> void:
	var stone := _m(Color(0.2, 0.19, 0.22), 0.9)
	var edge := _m(Color(0.55, 0.47, 0.34), 0.6)
	var bone := _m(Color(0.93, 0.89, 0.78), 0.7)
	var dark := _m(Color(0.04, 0.03, 0.03), 1.0)
	var wax := _m(Color(0.95, 0.9, 0.78), 0.8)
	var flame := _m(Color(1.0, 0.7, 0.25), 0.5, 3.0)
	_box(parts, Vector3(0, 0.35, 0), Vector3(1.7, 0.7, 1.0), stone)
	_box(parts, Vector3(0, 0.73, 0), Vector3(1.85, 0.08, 1.12), edge)
	_box(parts, Vector3(0, 0.05, 0), Vector3(1.9, 0.1, 1.2), edge)
	_skull(parts, Vector3(0, 1.22, 0.05), 1.25, bone, dark)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var h := 0.32 if sz < 0 else 0.22
			_cyl(parts, Vector3(sx * 0.75, 0.77 + h * 0.5, sz * 0.38), 0.06, 0.07, h, wax, 8)
			_ball(parts, Vector3(sx * 0.75, 0.8 + h, sz * 0.38), Vector3(0.045, 0.09, 0.045), flame)
	for i in 3:
		var b := Basis(Vector3.UP, 0.4 + i * 0.9)
		_cyl(parts, Vector3(-0.5 + i * 0.5, 0.14, 0.72), 0.04, 0.04, 0.55, bone, 6, b * Basis(Vector3.FORWARD, PI / 2))
	# Version 549 (review of 539, fix 7, "room 1 looks the same on every floor"): the altar
	# is now the King's empty throne: a tall black back with gold edges, bone posts with
	# little skulls on top, and the King's own gold crown left on the great skull.
	var gold := _m(Color(0.86, 0.62, 0.22), 0.35, 0.4)
	_box(parts, Vector3(0, 1.55, -0.62), Vector3(1.4, 1.6, 0.2), stone)
	_box(parts, Vector3(0, 2.38, -0.62), Vector3(0.75, 0.75, 0.2), stone, Basis(Vector3.BACK, PI / 4))
	for sx: float in [-1.0, 1.0]:
		_box(parts, Vector3(sx * 0.71, 1.55, -0.6), Vector3(0.06, 1.6, 0.24), gold)
		_cyl(parts, Vector3(sx * 0.8, 1.15, -0.55), 0.07, 0.09, 2.1, bone, 8)
		_skull(parts, Vector3(sx * 0.8, 2.35, -0.52), 0.42, bone, dark)
		_box(parts, Vector3(sx * 0.82, 0.95, -0.15), Vector3(0.12, 0.1, 0.8), bone)
	_box(parts, Vector3(0, 0.78, -0.62), Vector3(1.5, 0.08, 0.26), gold)
	_cyl(parts, Vector3(0, 1.8, 0.05), 0.29, 0.27, 0.12, gold, 12)
	for i in 6:
		var a := i / 6.0 * TAU
		P._prism(parts, Vector3(cos(a) * 0.27, 1.82, 0.05 + sin(a) * 0.27), Vector3(cos(a) * 0.2, 1.0, sin(a) * 0.2).normalized(), 0.13, 0.05, gold)


## Frost Ossuary: a throne cut from the ice, its back a fan of crystal spikes.
static func _throne(parts: Array) -> void:
	var ice := P._ice()
	var deep := _m(Color(0.16, 0.32, 0.5), 0.2, 0.3)
	var frost := _m(Color(0.9, 0.97, 1.0), 0.4, 0.2)
	_box(parts, Vector3(0, 0.25, 0.1), Vector3(1.3, 0.5, 1.0), deep)
	_box(parts, Vector3(0, 0.52, 0.15), Vector3(1.05, 0.08, 0.8), frost)
	_box(parts, Vector3(0, 1.1, -0.32), Vector3(1.2, 1.5, 0.26), ice)
	for sx: float in [-1.0, 1.0]:
		_box(parts, Vector3(sx * 0.6, 0.78, 0.15), Vector3(0.18, 0.5, 0.85), ice)
	for i in 7:
		var a := -0.9 + i * 0.3
		var len := 0.9 + (0.6 if i == 3 else (0.35 if i == 2 or i == 4 else 0.0))
		P._prism(parts, Vector3(sin(a) * 0.5, 1.75, -0.34), Vector3(sin(a) * 0.55, 1.0, -0.12).normalized(), len, 0.11, ice)
	for i in 4:
		var a := i * 1.7 + 0.4
		P._prism(parts, Vector3(cos(a) * 0.8, 0.0, sin(a) * 0.65), Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized(), 0.55, 0.1, ice)


## Ember Catacomb: a great iron fire bowl on three clawed legs, full of burning coals.
static func _fire_bowl(parts: Array) -> void:
	var iron := _m(Color(0.12, 0.1, 0.1), 0.45)
	var gold := _m(Color(0.62, 0.38, 0.16), 0.4)
	var coal := _m(Color(1.0, 0.42, 0.1), 0.9, 3.0)
	var hot := _m(Color(1.0, 0.82, 0.4), 0.9, 4.0)
	_cyl(parts, Vector3(0, 1.0, 0), 0.95, 0.5, 0.45, iron, 14)
	_cyl(parts, Vector3(0, 1.24, 0), 1.0, 1.0, 0.08, gold, 14)
	_cyl(parts, Vector3(0, 0.1, 0), 0.6, 0.7, 0.2, iron, 10)
	_cyl(parts, Vector3(0, 0.45, 0), 0.18, 0.28, 0.55, iron, 8)
	for i in 3:
		var a := i / 3.0 * TAU
		var b := Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, 0.5)
		_box(parts, Vector3(cos(a) * 0.55, 0.55, sin(a) * 0.55), Vector3(0.1, 0.9, 0.1), iron, b)
	_ball(parts, Vector3(0, 1.24, 0), Vector3(0.88, 0.22, 0.88), coal)
	for i in 5:
		var a := i * 1.3
		_ball(parts, Vector3(cos(a) * 0.4, 1.36, sin(a) * 0.4), Vector3(0.2, 0.12, 0.18), hot)
	for i in 4:
		var a := i / 4.0 * TAU + 0.4
		P._prism(parts, Vector3(cos(a) * 0.15, 1.3, sin(a) * 0.15), Vector3(cos(a) * 0.25, 1.0, sin(a) * 0.25).normalized(), 0.9 - (i % 2) * 0.3, 0.16, hot)


## Drowned Vault: a round fountain, a basin of glowing water round a column with a bowl.
static func _fountain(parts: Array) -> void:
	var stone := _m(Color(0.32, 0.42, 0.42), 0.85)
	var moss := _m(Color(0.2, 0.38, 0.26), 0.9)
	var water := _m(Color(0.2, 0.65, 0.8), 0.1, 0.9)
	var foam := _m(Color(0.85, 0.98, 1.0), 0.3, 0.6)
	_cyl(parts, Vector3(0, 0.22, 0), 1.05, 1.1, 0.44, stone, 16)
	_cyl(parts, Vector3(0, 0.46, 0), 1.12, 1.12, 0.06, moss, 16)
	_cyl(parts, Vector3(0, 0.4, 0), 0.92, 0.92, 0.06, water, 16)
	_cyl(parts, Vector3(0, 0.9, 0), 0.16, 0.22, 1.0, stone, 10)
	_cyl(parts, Vector3(0, 1.45, 0), 0.55, 0.18, 0.2, stone, 12)
	_cyl(parts, Vector3(0, 1.55, 0), 0.5, 0.5, 0.04, water, 12)
	_ball(parts, Vector3(0, 1.75, 0), Vector3(0.14, 0.22, 0.14), foam)
	for i in 6:
		var a := i / 6.0 * TAU
		_cyl(parts, Vector3(cos(a) * 0.52, 1.0, sin(a) * 0.52), 0.03, 0.045, 0.95, foam, 5, Basis(Vector3(sin(a), 0, -cos(a)), 0.12))
		_ball(parts, Vector3(cos(a) * 0.6, 0.44, sin(a) * 0.6), Vector3(0.16, 0.05, 0.16), foam)


## Glowcap Grotto: a giant mushroom, its cap dotted with glowing spots, little ones at its foot.
static func _mushroom(parts: Array) -> void:
	var stalk := _m(Color(0.86, 0.8, 0.7), 0.8)
	var cap := _m(Color(0.22, 0.32, 0.72), 0.6, 0.35)
	var spot := _m(Color(0.6, 0.95, 1.0), 0.5, 2.5)
	var gill := _m(Color(0.5, 0.42, 0.6), 0.9)
	_cyl(parts, Vector3(0, 0.75, 0), 0.24, 0.38, 1.5, stalk, 10)
	_cyl(parts, Vector3(0, 0.12, 0), 0.42, 0.5, 0.24, stalk, 10)
	_ball(parts, Vector3(0, 1.62, 0), Vector3(1.05, 0.48, 1.05), cap)
	_cyl(parts, Vector3(0, 1.48, 0), 1.0, 0.3, 0.12, gill, 14)
	for i in 9:
		var a := i * 2.4
		var r := 0.35 + 0.45 * float(i % 3) / 2.0
		_ball(parts, Vector3(cos(a) * r, 1.62 + 0.45 * sqrt(maxf(0.0, 1.0 - r * r)), sin(a) * r), Vector3(0.11, 0.05, 0.11), spot)
	for i in 3:
		var a := i * 2.1 + 0.5
		var at := Vector3(cos(a) * 0.8, 0, sin(a) * 0.8)
		_cyl(parts, at + Vector3(0, 0.2, 0), 0.06, 0.09, 0.4, stalk, 6)
		_ball(parts, at + Vector3(0, 0.42, 0), Vector3(0.24, 0.12, 0.24), cap)
		_ball(parts, at + Vector3(0, 0.5, 0), Vector3(0.05, 0.03, 0.05), spot)


## Sandfall Tomb: the Pharaoh's painted coffin lying in state on a gold bier, jars at its feet.
static func _coffin(parts: Array) -> void:
	var gold := P._tomb_mat("gold")
	var lapis := P._tomb_mat("lapis")
	var turq := P._tomb_mat("turq")
	var ochre := P._tomb_mat("ochre")
	var dark := P._tomb_mat("dark")
	var stone := P._tomb_mat("stone_dark")
	_box(parts, Vector3(0, 0.25, 0), Vector3(0.95, 0.5, 2.0), stone)
	_box(parts, Vector3(0, 0.52, 0), Vector3(1.05, 0.06, 2.1), gold)
	# the coffin lying along z, its head towards the back of the room
	var flat := Basis(Vector3.RIGHT, -PI / 2)
	parts.append([P._cone(0.3, 0.24, 1.55, 12), P._xf(Vector3(0, 0.82, 0.08), Vector3(1.0, 1.0, 0.62), flat), ochre])
	for k in 4:
		parts.append([P._cone(0.315, 0.315, 0.07, 12), P._xf(Vector3(0, 0.82, 0.5 - k * 0.25), Vector3(1.0, 1.0, 0.64), flat), turq if k % 2 == 0 else lapis])
	parts.append([P._cone(0.24, 0.34, 0.5, 12), P._xf(Vector3(0, 0.84, -0.88), Vector3(1.0, 1.0, 0.66), flat), lapis])
	_ball(parts, Vector3(0, 1.0, -0.86), Vector3(0.19, 0.08, 0.22), gold)
	for sx: float in [-0.06, 0.06]:
		_ball(parts, Vector3(sx, 1.07, -0.82), Vector3(0.03, 0.015, 0.025), dark)
	for sx: float in [-1.0, 1.0]:
		_box(parts, Vector3(sx * 0.1, 1.03, 0.0), Vector3(0.06, 0.04, 0.5), gold, Basis(Vector3.UP, sx * 0.6))
	for sx: float in [-1.0, 1.0]:
		var at := Vector3(sx * 0.78, 0, 0.75)
		_cyl(parts, at + Vector3(0, 0.25, 0), 0.12, 0.16, 0.5, P._tomb_mat("clay"), 10)
		_ball(parts, at + Vector3(0, 0.56, 0), Vector3(0.12, 0.12, 0.12), gold)


## Amethyst Mine: a mine cart on a round turntable of rails, crystals heaped in it.
static func _turntable(parts: Array) -> void:
	var wood := P._mine_mat("wood")
	var iron := P._mine_mat("iron")
	var crystal := P._mine_mat("crystal")
	var pale := P._mine_mat("crystal_pale")
	_cyl(parts, Vector3(0, 0.08, 0), 1.1, 1.15, 0.16, wood, 16)
	_cyl(parts, Vector3(0, 0.17, 0), 1.12, 1.12, 0.03, iron, 16)
	for sx: float in [-0.35, 0.35]:
		_box(parts, Vector3(sx, 0.2, 0), Vector3(0.07, 0.06, 2.2), iron)
	for i in 6:
		_box(parts, Vector3(0, 0.18, -0.9 + i * 0.36), Vector3(1.0, 0.04, 0.12), wood)
	# the cart
	_box(parts, Vector3(0, 0.7, 0), Vector3(0.95, 0.7, 1.3), iron)
	_box(parts, Vector3(0, 0.7, 0), Vector3(1.0, 0.56, 1.36), wood)
	_box(parts, Vector3(0, 1.06, 0), Vector3(1.02, 0.06, 1.38), iron)
	for sx: float in [-0.48, 0.48]:
		for sz: float in [-0.42, 0.42]:
			_cyl(parts, Vector3(sx, 0.36, sz), 0.17, 0.17, 0.08, iron, 10, Basis(Vector3.FORWARD, PI / 2))
	for i in 6:
		var a := i * 1.05
		P._prism(parts, Vector3(cos(a) * 0.25, 0.95, sin(a) * 0.35), Vector3(cos(a) * 0.4, 1.0, sin(a) * 0.4).normalized(), 0.75 - (i % 3) * 0.15, 0.13, crystal if i % 2 == 0 else pale)


## Whispering Library: a reading lectern on a stepped foot, an open book floating over it
## with loose pages turning round it.
static func _lectern(parts: Array) -> void:
	var wood := _m(Color(0.3, 0.17, 0.09), 0.8)
	var brass := _m(Color(0.75, 0.56, 0.22), 0.35)
	var page := _m(Color(1.0, 0.95, 0.8), 0.9, 1.2)
	var cover := _m(Color(0.45, 0.08, 0.12), 0.7)
	var ink := _m(Color(0.2, 0.15, 0.3), 0.9)
	_cyl(parts, Vector3(0, 0.08, 0), 0.75, 0.8, 0.16, wood, 8)
	_cyl(parts, Vector3(0, 0.22, 0), 0.55, 0.6, 0.12, brass, 8)
	_cyl(parts, Vector3(0, 0.75, 0), 0.12, 0.18, 1.0, wood, 8)
	_box(parts, Vector3(0, 1.3, 0.05), Vector3(0.8, 0.08, 0.6), wood, Basis(Vector3.RIGHT, 0.35))
	# the book, open, hanging above the lectern
	for sx: float in [-1.0, 1.0]:
		var b := Basis(Vector3.FORWARD, sx * 0.22) * Basis(Vector3.RIGHT, 0.5)
		_box(parts, Vector3(sx * 0.3, 1.75, 0.08), Vector3(0.58, 0.04, 0.78), cover, b)
		_box(parts, Vector3(sx * 0.29, 1.78, 0.08), Vector3(0.54, 0.04, 0.72), page, b)
		for l in 4:
			_box(parts, Vector3(sx * 0.29, 1.81 + l * 0.0, 0.25 - l * 0.12), Vector3(0.38, 0.01, 0.025), ink, b)
	for i in 5:
		var a := i / 5.0 * TAU
		var b := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.6 + 0.3 * (i % 2))
		_box(parts, Vector3(cos(a) * 0.85, 1.5 + 0.25 * (i % 3), sin(a) * 0.85), Vector3(0.24, 0.01, 0.32), page, b)


## Clockwork Foundry: an anvil on its stump, a hammer laid across it, by a glowing ingot.
static func _anvil(parts: Array) -> void:
	var iron := _m(Color(0.17, 0.17, 0.19), 0.35)
	var steel := _m(Color(0.5, 0.52, 0.56), 0.3)
	var wood := _m(Color(0.33, 0.2, 0.11), 0.85)
	# (v559, review of 552 fix 5: its heap of glowing gold ingots was the same bar as the
	# Forgemaster's harmful one, here harmless: they are cooled dark iron now, and only a dull
	# red seam glows on the work, no gold)
	var hot := _m(Color(0.85, 0.24, 0.08), 0.6, 1.2)
	var cooled := _m(Color(0.24, 0.2, 0.19), 0.45)
	_cyl(parts, Vector3(0, 0.35, 0), 0.5, 0.58, 0.7, wood, 10)
	_box(parts, Vector3(0, 0.82, 0), Vector3(0.5, 0.24, 0.6), iron)
	_box(parts, Vector3(0, 1.02, 0), Vector3(0.62, 0.18, 1.05), iron)
	_box(parts, Vector3(0, 1.12, 0), Vector3(0.6, 0.03, 1.0), steel)
	parts.append([P._cone(0.0, 0.17, 0.5, 8), P._xf(Vector3(0, 1.02, 0.75), Vector3(1.0, 1.0, 0.7), Basis(Vector3.RIGHT, PI / 2)), iron])
	# the hammer
	_box(parts, Vector3(0.1, 1.25, -0.1), Vector3(0.06, 0.06, 0.9), wood, Basis(Vector3.UP, 0.5))
	_box(parts, Vector3(0.33, 1.27, -0.45), Vector3(0.36, 0.2, 0.18), steel, Basis(Vector3.UP, 0.5))
	# the glowing work on the face, and a heap of hot ingots at the foot
	_box(parts, Vector3(-0.05, 1.17, 0.15), Vector3(0.16, 0.08, 0.5), hot)
	for i in 3:
		_box(parts, Vector3(-0.75 + i * 0.12, 0.08 + (0.1 if i == 1 else 0.0), 0.55), Vector3(0.18, 0.1, 0.4), cooled, Basis(Vector3.UP, 0.2 * i))


## Starfall Abyss: a star held in a ring of floating stones above a rune disc.
static func _star_well(parts: Array) -> void:
	var rock := _m(Color(0.2, 0.18, 0.3), 0.9)
	var rune := _m(Color(0.95, 0.78, 0.4), 0.5, 2.0)
	# (v553, review of 552: the star at glow 4 blew out to a flat white disc, brighter than the
	# hero and the same white as a hit's pop; now a gold star with an amber heart and rays)
	# (v559, review of 552 fix 5: gold read as a coin; a cold violet star, the Abyss's own
	# colour: not gold like loot, pink like danger or white like a hit)
	var star := _m(Color(0.62, 0.56, 1.0), 0.5, 1.3)
	var halo := _m(Color(0.5, 0.46, 0.95), 0.5, 0.9)
	_cyl(parts, Vector3(0, 0.06, 0), 1.05, 1.1, 0.12, rock, 16)
	for i in 8:
		var a := i / 8.0 * TAU
		_box(parts, Vector3(cos(a) * 0.85, 0.13, sin(a) * 0.85), Vector3(0.16, 0.03, 0.08), rune, Basis(Vector3.UP, -a))
	_ball(parts, Vector3(0, 1.45, 0), Vector3(0.36, 0.36, 0.36), star)
	for i in 4:
		var a := i / 4.0 * TAU
		P._prism(parts, Vector3(0, 1.45, 0), Vector3(cos(a), 0.15 * (i % 2), sin(a)).normalized(), 0.6, 0.06, halo)
	for i in 6:
		var a := i / 6.0 * TAU
		var y := 1.1 + 0.35 * sin(a * 2.0)
		_ball(parts, Vector3(cos(a) * 0.95, y, sin(a) * 0.95), Vector3(0.24, 0.18, 0.22), rock, Basis(Vector3.UP, a))
		_ball(parts, Vector3(cos(a) * 0.95, y + 0.14, sin(a) * 0.95), Vector3(0.06, 0.04, 0.06), rune)


## Furnace Catacomb (floor 12): an iron crucible of molten metal hung in a frame of chains.
static func _crucible(parts: Array) -> void:
	var iron := _m(Color(0.1, 0.08, 0.08), 0.4)
	var rust := _m(Color(0.36, 0.17, 0.08), 0.8)
	var melt := _m(Color(1.0, 0.5, 0.1), 0.6, 4.0)
	_cyl(parts, Vector3(0, 0.9, 0), 0.8, 0.5, 0.8, iron, 12)
	_cyl(parts, Vector3(0, 1.3, 0), 0.86, 0.86, 0.08, rust, 12)
	_cyl(parts, Vector3(0, 1.28, 0), 0.74, 0.74, 0.04, melt, 12)
	_cyl(parts, Vector3(0, 0.25, 0), 0.4, 0.5, 0.5, rust, 10)
	for sx: float in [-1.0, 1.0]:
		_box(parts, Vector3(sx * 1.0, 0.95, 0), Vector3(0.14, 1.9, 0.14), iron)
		_cyl(parts, Vector3(sx * 0.9, 1.05, 0), 0.07, 0.07, 0.3, iron, 6, Basis(Vector3.FORWARD, PI / 2))
	_box(parts, Vector3(0, 1.92, 0), Vector3(2.2, 0.14, 0.14), iron)
	# the pour lip, with a drip of molten iron hanging from it
	_box(parts, Vector3(0, 1.3, 0.86), Vector3(0.24, 0.06, 0.24), iron)
	_cyl(parts, Vector3(0, 0.95, 0.95), 0.05, 0.08, 0.6, melt, 6)
	_ball(parts, Vector3(0, 0.1, 0.95), Vector3(0.3, 0.05, 0.3), melt)
