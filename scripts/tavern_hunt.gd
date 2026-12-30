class_name TavernHunt
extends TavernFeast
## The Bone Tavern in Hunter's Week (build 986): the Wildwood has grown in overnight. Two of its
## trees stand against the back wall with their crowns under the roof, leaves come down through
## the room, a garland with the hunters' lanterns hangs across the chimney, a great stag's
## trophy looks down from over the wall of bosses, and one of the horn's ghost hounds sits
## by the fire, near a stump with the hunting horn on it. A tap on the hound or the stump
## opens the event. Both rooms (still and walked) get the same, from the wood's own art (HuntHall).

const HOUND_AT := Vector3(-1.46, 0, -1.75)     # (beside the rug, where the hero hides none of it)
const HOUND_IN := Vector3(-0.92, 0, -2.95)     # (the walked room has its stairs there: by the fire)
const STUMP_AT := Vector3(-1.22, 0, -3.1)
const STUMP_IN := Vector3(0.72, 0, -3.5)
const STAG_AT := Vector3(0.0, 4.62, 0.62)       # from the back wall
const GARLAND_Y := 4.9
const LAMP := 1.05
const DOG := 0.74          # the hound's size

var _hound: HuntShow.Hound
var _camp: Node3D
var _eyes: Array[MeshInstance3D] = []
var _lamps: StandardMaterial3D
var _glow: OmniLight3D


static func due() -> bool:
	return HuntHall.live() and Game.unlock_stage() >= Game.CALM_RUNS


func title() -> String:
	return "HUNTER'S WEEK"


## Where a walker finds it: [what it looks at, where it stands].
func spot() -> Array:
	return [HOUND_IN + Vector3(0.05, 0.62, 0), HOUND_IN + Vector3(0.15, 0, 2.35)]


func build(t: BoneTavern) -> void:
	_t = t
	_banners()
	_garland()
	_stag_head()
	_trees()
	_campfire()
	_floor()
	var fall := HuntShow.leaves(Vector3(8.5, 5.4, 4.6), 26, 0.12)
	fall.position = Vector3(0, 5.5, -2.4)
	add_child(fall)


func _wood(parent: Node3D, name: String, at: Vector3, k := 1.0, turn := 0.0) -> MeshInstance3D:
	var mi := HuntHall.put(parent, name, at, k, turn)
	mi.material_override = _foxfire() if name == "WShroom" else _lit("wood")
	return mi


static var _sheets := {}

## The wood's own colours, brighter: the tavern's light is softer than the hall's.
static func _lit(file: String) -> StandardMaterial3D:
	if not _sheets.has(file):
		var m := HuntHall.sheet(file).duplicate() as StandardMaterial3D
		m.albedo_color = Color(1.18, 1.12, 1.04)
		m.emission_energy_multiplier = 1.6
		_sheets[file] = m
	return _sheets[file]


## (the mushrooms' caps are pale: beside a fire they burned to white)
static func _foxfire() -> StandardMaterial3D:
	if not _sheets.has("shroom"):
		var m := HuntHall.sheet().duplicate() as StandardMaterial3D
		m.albedo_color = Color(0.42, 0.78, 0.66)
		_sheets["shroom"] = m
	return _sheets["shroom"]


static func forget() -> void:
	_sheets.clear()


# ---------------------------------------------------------------- the walls

func _banners() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/original/hunt/banner.webp")
	m.albedo_color = Color(1.25, 1.2, 1.1)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cloth := _cloth_shape(0.82, 1.42)
	for x: float in [-1.75, -3.6, 3.6]:
		var mi := MeshInstance3D.new()
		mi.mesh = cloth
		mi.material_override = m
		mi.position = Vector3(x, 5.42, BoneTavern.BACK + 0.1)
		mi.set_meta("batch", true)
		add_child(mi)
		_t._box(Vector3(0.98, 0.05, 0.05), Vector3(x, 5.43, BoneTavern.BACK + 0.12), U.mat(Color(0.24, 0.14, 0.07), 0.8)).reparent(self)


## A hanging cloth with two tails, in soft folds. Its top edge is at its origin.
func _cloth_shape(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 12
	var ny := 6
	for iy in ny + 1:
		for ix in nx + 1:
			var u := float(ix) / nx
			var v := float(iy) / ny
			var tail := 1.0 - 0.17 * (1.0 - absf(u - 0.5) * 2.0)
			var y := v * tail
			st.set_uv(Vector2(u, y))
			st.add_vertex(Vector3((u - 0.5) * w * (1.0 - 0.03 * v), -y * h, 0.045 * v * sin(u * PI * 5.0 + 0.6)))
	for iy in ny:
		for ix in nx:
			var a := iy * (nx + 1) + ix
			for i: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Two swags of autumn leaves, wall to chimney to wall, with the hunters' lanterns on them.
func _garland() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var rope := U.mat(Color(0.22, 0.13, 0.06), 0.9)
	var z := BoneTavern.BACK + 0.74
	var lamp := _lamp_shape()
	_lamps = HuntHall.sheet().duplicate() as StandardMaterial3D
	_lamps.albedo_color = Color(0.95, 0.72, 0.42)
	var ends := [Vector3(-3.15, GARLAND_Y + 0.4, z - 0.1), Vector3(0.0, GARLAND_Y - 0.1, z), Vector3(3.15, GARLAND_Y + 0.4, z - 0.1)]
	for e in 2:
		var was: Vector3 = ends[e]
		for i in range(1, 17):
			var u := i / 16.0
			var p: Vector3 = (ends[e] as Vector3).lerp(ends[e + 1], u) - Vector3(0, sin(u * PI) * 0.36, 0)
			var tilt := atan2(p.y - was.y, p.x - was.x)
			_t._box(Vector3(was.distance_to(p) + 0.02, 0.035, 0.035), (was + p) * 0.5, rope, Vector3(0, 0, tilt)).reparent(self)
			for k in 5:
				var at := was.lerp(p, rng.randf()) + Vector3(0, rng.randf_range(-0.05, 0.04), rng.randf_range(0.0, 0.07))
				_leaf_on(st, at, rng.randf_range(0.17, 0.26), rng.randf_range(-1.3, 1.3), rng.randf_range(-0.5, 0.5), HuntShow.LEAF[rng.randi() % 3] if rng.randf() < 0.8 else Color(0.24, 0.42, 0.13))
			if i in [4, 8, 12]:
				var l := MeshInstance3D.new()
				l.mesh = lamp
				l.material_override = _lamps
				l.position = p + Vector3(0, -0.04, 0.05)
				l.scale = Vector3.ONE * LAMP
				l.set_meta("batch", true)
				add_child(l)
			was = p
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _leaf_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## One leaf hanging at `at`: `size` long, turned `roll` in the picture and `yaw` off the wall.
static func _leaf_on(st: SurfaceTool, at: Vector3, size: float, roll: float, yaw: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, 0.35)
	st.set_color(col)
	st.set_normal((b * Vector3.BACK).normalized())
	var c := [Vector3(-0.37, 0, 0), Vector3(0.37, 0, 0), Vector3(0.37, -1, 0), Vector3(-0.37, -1, 0)]
	var t := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_uv(t[i])
		st.add_vertex(at + b * ((c[i] as Vector3) * size))


static func _leaf_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = HuntShow.leaf_pic()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	return m


## The hunters' lantern without its crook, hanging from its ring.
static func _lamp_shape() -> ArrayMesh:
	var a: Array = HuntHall.part("WLantern").surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, idx.size(), 3):
		var mine := true
		for k in 3:
			var p := vs[idx[t + k]]
			mine = mine and p.x < -0.23 and p.y > 1.1 and p.y < 1.66
		if mine:
			for k in 3:
				var i := idx[t + k]
				st.set_normal(ns[i])
				st.set_uv(uv[i])
				st.add_vertex(vs[i] - Vector3(-0.38, 1.6, 0))
	st.index()
	st.generate_tangents()
	return st.commit()


## The great stag's trophy on the chimney: skull, gold antlers, a wreath of leaves on oak.
func _stag_head() -> void:
	var at := STAG_AT + Vector3(0, 0, BoneTavern.BACK)
	var root := Node3D.new()
	add_child(root)
	root.position = at
	var oak := U.mat(Color(0.2, 0.11, 0.05), 0.8)
	var board := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.46
	cm.bottom_radius = 0.5
	cm.height = 0.07
	cm.radial_segments = 20
	board.mesh = cm
	board.material_override = oak
	board.rotation.x = PI * 0.5
	board.scale = Vector3(0.9, 1, 1.12)
	root.add_child(board)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 34:
		var a := TAU * i / 34.0 + rng.randf_range(-0.06, 0.06)
		_leaf_on(st, Vector3(cos(a) * 0.4, sin(a) * 0.5, 0.05 + rng.randf() * 0.04), rng.randf_range(0.2, 0.28), a + PI * 0.5 + rng.randf_range(-0.4, 0.4), 0.0,
				HuntShow.LEAF[i % 3] if i % 4 else Color(0.24, 0.42, 0.13))
	var wreath := MeshInstance3D.new()
	wreath.mesh = st.commit()
	wreath.material_override = _leaf_mat()
	root.add_child(wreath)
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0, 0.06, 0.2)
	head.rotation.x = 0.62      # (it looks down into the room)
	head.scale = Vector3.ONE * 0.86
	for p: Array in [["SHead", Vector3.ZERO, 1.0], ["SJaw", Vector3(0, -0.02, 0.06), 1.0], ["SAnt", Vector3(0.127, 0.29, -0.022), 1.0], ["SAnt", Vector3(-0.127, 0.29, -0.022), -1.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = HuntHall.part(p[0], "stag")
		mi.material_override = _lit("stag")
		mi.position = p[1]
		mi.scale.x = p[2]
		head.add_child(mi)


## The wood's trees against the back wall, one on each side, their roots through the boards.
func _trees() -> void:
	# (clear of the chalkboard and the Feats cabinet, which are looked at from close by)
	for t: Array in [[-6.0, -4.75, 1.6, 2.3], [3.1, -4.6, 1.5, 2.6]]:
		_wood(self, "WFoot", Vector3(t[0], 0, t[1]), t[2], t[3])
		_wood(self, "WTrunk", Vector3(t[0], 0.52 * t[2], t[1]), t[2], t[3])


# ---------------------------------------------------------------- before the fire

func _campfire() -> void:
	_camp = Node3D.new()
	add_child(_camp)
	var stump := STUMP_IN if BoneTavern.walk_in else STUMP_AT
	_wood(_camp, "WFoot", stump, 0.62, 1.2)
	var horn := MeshInstance3D.new()
	horn.mesh = HuntHall.part("Horn", "pack")
	horn.material_override = _lit("pack")
	horn.position = stump + Vector3(0, 0.62, 0.05)
	horn.rotation = Vector3(-0.25, -0.35, 0.12)
	horn.scale = Vector3.ONE * 0.62
	_camp.add_child(horn)
	for d: Array in [["WShroom", -0.42, 0.3, 0.75, 0.4], ["WShroom", 0.36, 0.34, 0.55, 2.0], ["WFern", 0.42, -0.02, 0.6, 1.2], ["WLeaves", -0.5, 0.45, 0.8, 0.5]]:
		_wood(_camp, d[0], stump + Vector3(d[1], 0, d[2]), d[3], d[4])
	_hound = HuntShow.Hound.new()
	_hound.sits = true
	add_child(_hound)
	var bed := HOUND_IN if BoneTavern.walk_in else HOUND_AT
	_hound.position = bed
	_hound.rotation.y = PI + (0.06 if BoneTavern.walk_in else -0.45)   # (it looks at the hero, or at who walks in)
	_hound.scale = Vector3.ONE * (0.64 if BoneTavern.walk_in else DOG)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.45, 1.0, 0.75)
	_glow.light_energy = 1.1
	_glow.omni_range = 2.0
	_glow.shadow_enabled = false
	_glow.position = bed + Vector3(0.2, 0.7, 0.5)
	add_child(_glow)


func _floor() -> void:
	for d: Array in [["WLeaves", -2.6, -1.9, 1.0, 0.2], ["WLeaves", 2.7, -2.5, 1.1, 1.4], ["WLeaves", -1.2, -0.1, 0.8, 2.6], ["WFern", -3.5, -3.5, 1.1, 0.4], ["WFern", 2.75, -3.9, 1.0, 2.2],
			["WShroom", 2.95, -3.3, 1.1, 0.5], ["WShroom", -3.6, -2.9, 0.9, 1.6], ["WLeaves", 4.3, -1.6, 1.2, 4.0], ["WLeaves", -4.6, -0.8, 1.2, 3.3], ["WFern", 5.4, -2.6, 1.3, 0.9]]:
		_wood(self, d[0], Vector3(d[1], 0.01, d[2]), d[3], d[4])
	for s: float in [-1.0, 1.0]:
		_wood(self, "WLantern", Vector3(s * 5.1, 0, 1.6), 1.2, 0.0 if s > 0.0 else PI)


func _process(delta: float) -> void:
	_clock += delta
	var k := 0.93 + 0.05 * sin(_clock * 6.3) + 0.03 * sin(_clock * 15.0)
	if _lamps:
		_lamps.emission_energy_multiplier = 0.95 * k
	_glow.light_energy = 1.1 * (0.85 + 0.15 * sin(_clock * 1.7))
	# (glad of whoever comes up to it)
	if Game._walk != null:
		_hound.glad = 1.0 if Game._walk.faced == "feast" else 0.0


## The hound or the stump is under `pos` on the screen.
func at(cam: Camera3D, pos: Vector2) -> bool:
	if _under(cam, pos, STUMP_AT, [Vector3(-0.5, 0, 0.3), Vector3(0.5, 0, 0.3), Vector3(-0.5, 1.0, 0), Vector3(0.5, 1.0, 0)]):
		return true
	return _under(cam, pos, HOUND_AT, [Vector3(-0.5, 0.0, 0.4), Vector3(0.6, 0.0, 0.4), Vector3(-0.5, 1.25, 0), Vector3(0.6, 1.25, 0)])
