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
	if P._furnace():
		kind = "furnace"   # (v704: the furnaces' own sculpted crucible)
	var sc := sculpt(kind)
	var mesh: Mesh = sc[0] if sc.size() > 0 else piece(kind)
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
	if sc.size() > 0:
		var mats: Array = sc[1]
		for i in mats.size():
			if mats[i]:
				mi.set_surface_override_material(i, mats[i])
		PieceLife.add(n, mi, kind)   # v682: its own light and moving part
	else:
		_extras(n, kind)
		_heart(n, kind)
		# Version 633 (review of 609, fix 6, "on Low the centre pieces go flat"): halos on its
		# glowing parts and round its heart, shown while there's no glow pass
		LowGlow.scan(mi, 4)
	var hc: Color = HEART.get("furnace" if P._furnace() else kind, Color(1.0, 0.8, 0.5))
	# (v638, review of 633: the heart's halo stands back behind the piece, so the piece is seen
	# whole in its own colours with the glow round its edges; at 5.2 m over it, it bleached it)
	LowGlow.halo(n, Vector3.UP * 1.6, HEART_HALO, Color(hc.r, hc.g, hc.b, 0.5), HEART_PUSH)
	return true


## Version 682 (12-critic review of 662, fix 5: "the centre pieces are code-built blocks
## beside sculpted bosses"): each place's piece is a sculpt now, made like the bosses (a
## painted concept of the old piece, then image-to-3D; tools/blender/piece_prep.py fits it to
## the old piece's size and polish_tex.py cleans its paint and makes its glow map), with its
## own light and one moving part (PieceLife). `codepieces` on the command line shows the old
## built pieces, for side-by-side pictures.
## Version 704 (review of 686, fix 6: "floor 12 still has an old code-shape centre piece, a flat
## red octagon cauldron"): the Furnace Catacomb's crucible is sculpted too, hung between iron
## posts with its tipping wheel, brimming with molten iron that bubbles and drips.
const SCULPT := "res://art/original/pieces/piece_%s.glb"
const SCULPT_GLOW := {"ember": 1.3, "water": 0.35, "fungus": 1.5, "mine": 1.2, "library": 0.6, "foundry": 1.6, "abyss": 0.9, "furnace": 1.6}
static var _sculpt_kind := ""
static var _sculpt := []


## [mesh, materials] of `kind`'s sculpt, or [] (none, or the furnace). Only the place in play
## is kept, so a run never holds more than one sculpt's textures.
static func sculpt(kind: String) -> Array:
	if "codepieces" in OS.get_cmdline_user_args():
		return []
	if kind == _sculpt_kind:
		return _sculpt
	_sculpt_kind = kind
	_sculpt = []
	var path := SCULPT % kind
	if not ResourceLoader.exists(path):
		return _sculpt
	var root: Node = (load(path) as PackedScene).instantiate()
	var found := root.find_children("*", "MeshInstance3D", true, false)
	if found.size() > 0:
		var mesh := (found[0] as MeshInstance3D).mesh
		var mats := []
		for i in mesh.get_surface_count():
			var sm := mesh.surface_get_material(i) as StandardMaterial3D
			if sm:
				sm = sm.duplicate() as StandardMaterial3D
				sm.metallic = minf(sm.metallic, 0.2)   # (no reflections in this renderer: metal reads black)
				FoeSculpt.polish(sm, path.get_basename() + "_glow.webp", "piece_" + kind)
				sm.emission_energy_multiplier = float(SCULPT_GLOW.get(kind, 1.0))
			mats.append(sm)
		_sculpt = [mesh, mats]
	root.free()
	return _sculpt



## (hard pass fix 1c) Lets go of the kept sculpt (after the warm-up drew one).
static func forget() -> void:
	_sculpt_kind = ""
	_sculpt = []


const PIECE_SCALE := 1.55
const HEART_HALO := 4.6    # (v633: 5.2)
const HEART_PUSH := -1.6   # metres behind the piece's middle, seen from the camera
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
			P._glow_pool(n, 2.6, Color(0.52, 0.45, 1.0, 0.2))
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


static func _ring(parts: Array, at: Vector3, r: float, thick: float, mat: Material, b := Basis.IDENTITY) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - thick
	t.outer_radius = r + thick
	t.rings = 24
	t.ring_segments = 8
	parts.append([t, Transform3D(b, at), mat])


## A chain of `n` links from `a` to `b`, sagging by `sag`, every other link turned a quarter.
static func _chain(parts: Array, a: Vector3, b: Vector3, n: int, sag: float, link: float, mat: Material) -> void:
	for i in n:
		var t := (i + 0.5) / float(n)
		var at := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var nxt := a.lerp(b, minf(1.0, t + 0.05)) + Vector3.DOWN * sag * 4.0 * (t + 0.05) * (0.95 - t)
		var d := (nxt - at).normalized()
		var side := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var basis := Basis(d, side, d.cross(side)) if i % 2 == 0 else Basis(d, d.cross(side), -side)
		var tl := TorusMesh.new()
		tl.inner_radius = link * 0.55
		tl.outer_radius = link
		tl.rings = 10
		tl.ring_segments = 6
		parts.append([tl, Transform3D(basis * Basis.from_scale(Vector3(1.5, 1.0, 1.0)), at), mat])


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


## Version 636 (review of 609, art 5, "the floor 6 fountain reads as a toy"): the Drowned
## Vault's fountain is a sea serpent coiled round a cracked, barnacled basin, rearing up to
## pour water from its jaws into it; kelp hangs from the rim and old coins shine under the
## water.
static func _fountain(parts: Array) -> void:
	var stone := _m(Color(0.3, 0.38, 0.38), 0.85)
	var dark := _m(Color(0.16, 0.22, 0.24), 0.9)
	var moss := _m(Color(0.2, 0.38, 0.26), 0.9)
	var water := _m(Color(0.2, 0.65, 0.8), 0.1, 0.9)
	var foam := _m(Color(0.85, 0.98, 1.0), 0.3, 0.6)
	var scale := _m(Color(0.12, 0.42, 0.4), 0.45, 0.15)
	var belly := _m(Color(0.62, 0.72, 0.5), 0.6)
	var fin := _m(Color(0.25, 0.75, 0.68), 0.4, 0.5)
	var eye := _m(Color(0.6, 1.0, 0.9), 0.3, 3.0)
	var coin := _m(Color(1.0, 0.78, 0.3), 0.3, 0.4)
	var kelp := _m(Color(0.15, 0.45, 0.2), 0.8)
	# the basin: thick, cracked, a dark crack notched out of its rim, barnacles round it
	_cyl(parts, Vector3(0, 0.26, 0), 1.08, 1.15, 0.52, stone, 18)
	_cyl(parts, Vector3(0, 0.53, 0), 1.16, 1.16, 0.07, moss, 18)
	_cyl(parts, Vector3(0, 0.47, 0), 0.94, 0.94, 0.06, water, 18)
	_box(parts, Vector3(0.62, 0.35, 0.86), Vector3(0.06, 0.42, 0.1), dark, Basis(Vector3.UP, -0.6) * Basis(Vector3.BACK, 0.3))
	var barnacle := _m(Color(0.62, 0.64, 0.6), 0.9)
	for i in 10:
		var a := i * 0.83 + 0.3
		_cyl(parts, Vector3(cos(a) * 1.14, 0.12 + 0.3 * fmod(i * 0.37, 1.0), sin(a) * 1.14), 0.025, 0.05, 0.05, barnacle, 6, Basis(Vector3(-sin(a), 0, cos(a)), -PI / 2))
	for i in 7:
		var a := i / 7.0 * TAU + 0.2
		_ball(parts, Vector3(cos(a) * 0.5 * fmod(i * 0.61, 1.0), 0.5, sin(a) * 0.55 * fmod(i * 0.43 + 0.3, 1.0)), Vector3(0.07, 0.015, 0.07), coin)
	for i in 6:   # kelp over the rim
		var a := i / 6.0 * TAU + 0.5
		var at := Vector3(cos(a) * 1.15, 0.5, sin(a) * 1.15)
		_box(parts, at + Vector3(cos(a), 0, sin(a)) * 0.04 + Vector3(0, -0.2, 0), Vector3(0.08, 0.45, 0.025), kelp, Basis(Vector3.UP, -a + PI / 2) * Basis(Vector3.BACK, 0.15))
	# the serpent: its body coils once round the basin's rim, then rears up from the back
	var n := 34
	var prev := Vector3.ZERO
	for i in n:
		var t := float(i) / float(n - 1)
		var a := lerpf(-0.6, TAU * 0.92, t)
		var r := 1.05
		var y := 0.6 + 0.05 * sin(t * 16.0)
		var w := lerpf(0.11, 0.19, t)
		var at := Vector3(cos(a) * r, y, sin(a) * r)
		_ball(parts, at, Vector3(w, w * 0.85, w), scale)
		if i > 0:
			var d := at - prev
			_cyl(parts, (at + prev) * 0.5, w * 0.95, w * 0.95, d.length(), scale, 8, Basis(Quaternion(Vector3.UP, d.normalized())))
		prev = at
		if i % 4 == 2:   # a fin along its back
			P._prism(parts, at + Vector3(0, w * 0.6, 0), Vector3(cos(a) * 0.3, 1.0, sin(a) * 0.3), 0.1, 0.035, fin)
	var end_a := TAU * 0.92
	var base := Vector3(cos(end_a) * 1.05, 0.6, sin(end_a) * 1.05)
	var neck := [base, Vector3(0.75, 1.15, -0.55), Vector3(0.35, 1.75, -0.45), Vector3(0.05, 2.05, -0.1)]
	for k in 3:
		for j in 6:
			var t := j / 6.0
			var at: Vector3 = (neck[k] as Vector3).lerp(neck[k + 1], t)
			var w := lerpf(0.2, 0.17, (k * 6 + j) / 18.0)
			_ball(parts, at, Vector3(w, w, w), scale)
			if j % 2 == 0:
				_ball(parts, at + Vector3(0, -0.02, 0.1), Vector3(w * 0.7, w * 0.55, w * 0.5), belly)
	for k in 5:   # the crest down its neck
		var at: Vector3 = (neck[1] as Vector3).lerp(neck[3], k / 4.0)
		P._prism(parts, at + Vector3(0, 0.12, -0.12), Vector3(0, 0.6, -1.0), 0.2 - 0.02 * k, 0.04, fin)
	# the head, looking down at the water, jaws open
	var head := Vector3(0.02, 2.02, 0.12)
	var look := Basis(Vector3.RIGHT, 0.55)
	_ball(parts, head, Vector3(0.24, 0.2, 0.3), scale, look)
	_box(parts, head + look * Vector3(0, -0.02, 0.28), Vector3(0.24, 0.1, 0.32), scale, look)
	_box(parts, head + look * Vector3(0, -0.18, 0.22), Vector3(0.2, 0.07, 0.3), belly, look * Basis(Vector3.RIGHT, 0.45))
	for sx: float in [-1.0, 1.0]:
		_ball(parts, head + look * Vector3(sx * 0.15, 0.08, 0.12), Vector3(0.05, 0.045, 0.04), eye)
		P._prism(parts, head + look * Vector3(sx * 0.12, 0.12, -0.12), look * Vector3(sx * 0.6, 0.4, -1.0), 0.28, 0.04, fin)
	# the water pouring from its jaws into the basin, splashing up where it lands
	var mouth := head + look * Vector3(0, -0.12, 0.38)
	var land := Vector3(0.05, 0.5, 0.55)
	var d := land - mouth
	_cyl(parts, (mouth + land) * 0.5, 0.06, 0.1, d.length(), water, 8, Basis(Quaternion(Vector3.UP, d.normalized())))
	for i in 7:
		var a := i / 7.0 * TAU
		_ball(parts, land + Vector3(cos(a) * 0.2, 0.04 + 0.06 * (i % 2), sin(a) * 0.2), Vector3(0.08, 0.05, 0.08), foam)


## Version 636 (review of 609, art 5, "the floor 4 discs read as toys"): the Grotto's piece
## is a stand of three giant glowcaps on a mossy root mound: each a deep domed cap on a bent
## stalk, a frilled, glowing gill skirt under it, raised glowing warts on top, a ring on the
## stalk; shelf fungi stepping up a fallen log, and spore threads hanging from the caps.
static func _mushroom(parts: Array) -> void:
	var stalk := _m(Color(0.86, 0.8, 0.7), 0.8)
	var cap := _m(Color(0.2, 0.28, 0.66), 0.6, 0.3)
	var cap2 := _m(Color(0.34, 0.2, 0.6), 0.6, 0.3)
	var spot := _m(Color(0.6, 0.95, 1.0), 0.5, 2.5)
	var gill := _m(Color(0.45, 0.85, 1.0), 0.7, 1.3)
	var moss := _m(Color(0.18, 0.34, 0.22), 0.95)
	var bark := _m(Color(0.3, 0.22, 0.16), 0.9)
	var shelf := _m(Color(0.85, 0.6, 0.3), 0.7, 0.2)
	var thread := _m(Color(0.65, 1.0, 0.95), 0.5, 1.8)
	# the mound
	_ball(parts, Vector3(0, 0.05, 0), Vector3(1.1, 0.28, 1.0), moss)
	for i in 5:
		var a := i * 1.3 + 0.4
		_cyl(parts, Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.7), 0.05, 0.09, 0.5, bark, 6, Basis(Vector3(sin(a), 0, -cos(a)), 1.2))
	# the fallen log at the front left, shelf fungi stepping up it
	_cyl(parts, Vector3(-0.55, 0.22, 0.5), 0.17, 0.2, 1.0, bark, 8, Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI / 2 - 0.2))
	for k in 4:
		_ball(parts, Vector3(-0.95 + 0.25 * k, 0.32 + 0.07 * k, 0.55 + 0.12 * k), Vector3(0.15, 0.035, 0.11), shelf)
	# three caps: [base, top, cap radius, cap height, material]
	var stems := [[Vector3(0.1, 0.1, -0.15), Vector3(-0.05, 1.85, -0.1), 0.95, 0.55, cap],
		[Vector3(0.6, 0.1, 0.3), Vector3(0.82, 1.15, 0.45), 0.55, 0.36, cap2],
		[Vector3(-0.55, 0.1, -0.3), Vector3(-0.8, 0.85, -0.35), 0.42, 0.28, cap]]
	for st in stems:
		var b0: Vector3 = st[0]
		var top: Vector3 = st[1]
		var r: float = st[2]
		var h: float = st[3]
		var mid := b0.lerp(top, 0.5) + Vector3(0.12, 0, 0.08) * r
		for seg in [[b0, mid], [mid, top]]:
			var d: Vector3 = seg[1] - seg[0]
			var w := 0.16 * r + 0.06
			_cyl(parts, (seg[0] + seg[1]) * 0.5, w, w * 1.25, d.length() + 0.05, stalk, 10, Basis(Quaternion(Vector3.UP, d.normalized())))
		_cyl(parts, b0 + Vector3(0, 0.1, 0), 0.22 * r + 0.08, 0.34 * r + 0.1, 0.2, stalk, 10)
		_cyl(parts, top.lerp(mid, 0.35), 0.24 * r + 0.06, 0.2 * r + 0.06, 0.06, stalk, 12)   # the ring
		# the gill skirt: a glowing frill of little wedges round the underside
		for i in 18:
			var a := i / 18.0 * TAU
			var at := top + Vector3(cos(a) * r * 0.62, -0.02 + 0.03 * (i % 2), sin(a) * r * 0.62)
			_box(parts, at, Vector3(r * 0.62, 0.05, 0.035), gill, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.35))
		# the cap: a deep dome with a curled rim
		_ball(parts, top + Vector3(0, h * 0.35, 0), Vector3(r, h, r), st[4])
		for i in int(7 + 6 * r):
			var a := i * 2.4
			var rr := r * (0.25 + 0.6 * fmod(i * 0.37, 1.0))
			var y := h * 0.35 + h * sqrt(maxf(0.0, 1.0 - (rr / r) * (rr / r))) * 0.98
			_ball(parts, top + Vector3(cos(a) * rr, y, sin(a) * rr), Vector3(0.09, 0.06, 0.09) * (0.6 + 0.6 * r), spot)
		for i in 4:   # spore threads hanging from the rim
			var a := i / 4.0 * TAU + 0.7
			var hang := 0.25 + 0.2 * fmod(i * 0.53, 1.0)
			_cyl(parts, top + Vector3(cos(a) * r * 0.9, -hang * 0.5, sin(a) * r * 0.9), 0.008, 0.008, hang, thread, 4)
			_ball(parts, top + Vector3(cos(a) * r * 0.9, -hang, sin(a) * r * 0.9), Vector3(0.03, 0.03, 0.03), thread)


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


## Version 636 (review of 609, art 5, "the floor 10 star well reads as a toy"): the Abyss's
## piece is a fallen star held prisoner: a ring of leaning obsidian monoliths cut with glowing
## runes, chains running from each one to an armillary cage of two crossed bronze rings, and
## the cold violet star burning inside it, its rays bursting through the bars.
static func _star_well(parts: Array) -> void:
	var rock := _m(Color(0.13, 0.11, 0.2), 0.35)
	var rune := _m(Color(0.95, 0.78, 0.4), 0.5, 2.0)
	var bronze := _m(Color(0.62, 0.44, 0.22), 0.35, 0.15)
	var iron := _m(Color(0.25, 0.24, 0.3), 0.5)
	var star := _m(Color(0.62, 0.56, 1.0), 0.5, 1.3)
	var halo := _m(Color(0.5, 0.46, 0.95), 0.5, 0.9)
	var core := Vector3(0, 1.15, 0)
	_cyl(parts, Vector3(0, 0.06, 0), 1.05, 1.1, 0.12, rock, 16)
	for i in 8:
		var a := i / 8.0 * TAU
		_box(parts, Vector3(cos(a) * 0.85, 0.13, sin(a) * 0.85), Vector3(0.16, 0.03, 0.08), rune, Basis(Vector3.UP, -a))
	# five monoliths leaning out, each with a rune line and an iron ring near its top
	for i in 5:
		var a := i / 5.0 * TAU + 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var h := 1.4 + 0.3 * fmod(i * 0.61, 1.0)
		var lean := Basis(Vector3(-sin(a), 0, cos(a)), -0.18)
		var foot := out * 0.95
		var up := lean * Vector3.UP
		_box(parts, foot + up * h * 0.5, Vector3(0.26, h, 0.18), rock, lean * Basis(Vector3.UP, -a + PI / 2))
		P._prism(parts, foot + up * (h - 0.05), up, 0.1, 0.13, rock)
		_box(parts, foot + up * h * 0.5 - out * 0.1, Vector3(0.04, h * 0.7, 0.02), rune, lean * Basis(Vector3.UP, -a + PI / 2))
		var hook := foot + up * (h - 0.25) - out * 0.12
		_ring(parts, hook, 0.08, 0.02, iron, Basis(Vector3.UP, -a))
		_chain(parts, hook, core + out * 0.5, 7, 0.12, 0.06, iron)
	# the cage: two crossed rings and a band, and the star inside
	_ring(parts, core, 0.55, 0.035, bronze, Basis(Vector3.RIGHT, PI / 2))
	_ring(parts, core, 0.55, 0.035, bronze, Basis(Vector3.BACK, PI / 2) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.FORWARD, 0.0))
	_ring(parts, core, 0.52, 0.03, bronze, Basis(Vector3.FORWARD, 0.4))
	_ball(parts, core, Vector3(0.36, 0.36, 0.36), star)
	for i in 8:
		var a := i / 8.0 * TAU
		var d := Vector3(cos(a), 0.35 * sin(a * 2.0) + (0.25 if i % 2 == 0 else -0.25), sin(a)).normalized()
		P._prism(parts, core + d * 0.25, d, 0.55 if i % 2 == 0 else 0.36, 0.06, halo)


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
