class_name TavernFeast
extends Node3D
## The Bone Tavern laid for a Bone Feast (build 975, Jesse's third pick for the event: "a feast
## laid out in your tavern"). The event was a chip in the top row and the room knew nothing of
## it. While it is on: a long table stands before the fire, laid from end to end, a roast turns
## on a spit over the flames, checked bunting hangs across the chimney, the hall's own banners
## replace the tavern's, and the side tables are laid too. A tap on the table opens the event.
##
## Everything is the feast hall's own art (FeastHall), merged into one mesh for the room and one
## for the long table, which steps aside when the eyes go up close to what is behind it.

const TABLE_AT := Vector3(-0.42, 0, -2.72)
const CELLS := 2
const SPIT := Vector3(0.0, 0.7, 0.92)    # from the back wall, in front of the flames and their glow
const SPIT_LAYER := 1 << 16
const BUNTING_Y := 4.62
const CREAM := Color(0.93, 0.86, 0.72)
const RED := Color(0.62, 0.07, 0.07)

var _t: BoneTavern
var _table: Node3D
var _spit: Node3D
var _light: OmniLight3D
var _clock := 0.0


## The event is on and this player sees events at all (the title's chip: hud.gd _light_chip).
static func due() -> bool:
	return FeastHall.live() and Game.unlock_stage() >= Game.CALM_RUNS


func build(t: BoneTavern) -> void:
	_t = t
	_banners()
	_bunting()
	_turn_spit()
	if BoneTavern.walk_in:   # (there you walk where the long one stands)
		_walk_tables()
	else:
		_side_tables()
		_long_table()


## A piece of the feast, brighter than in the hall: the tavern's light is softer.
func _put(parent: Node3D, name: String, at: Vector3, k := 1.0, turn := 0.0) -> MeshInstance3D:
	var mi := FeastHall.put(parent, name, at, k, turn)
	mi.material_override = _mat()
	return mi


static var _bright: StandardMaterial3D

static func _mat() -> StandardMaterial3D:
	if _bright == null:
		_bright = FeastHall.sheet().duplicate() as StandardMaterial3D
		_bright.albedo_color = Color(1.12, 1.06, 1.0)
	return _bright


## The event is over: its sheet goes (FeastHall.forget).
static func forget() -> void:
	_bright = null


func _long_table() -> void:
	_table = Node3D.new()
	add_child(_table)
	_table.position = TABLE_AT
	var c := Room.CELL
	var lay := Node3D.new()      # (the hall's table runs away from the camera: this one across)
	_table.add_child(lay)
	lay.rotation.y = PI * 0.5
	for i in CELLS:
		_put(lay, "FTable", Vector3(0, 0, (i - (CELLS - 1) * 0.5) * c))
	_put(lay, "FTableEnd", Vector3(0, 0, -CELLS * c * 0.5))
	_put(lay, "FTableEnd", Vector3(0, 0, CELLS * c * 0.5), 1.0, PI)
	# (food by its place along the table: a tall cake at each end, the great roast where neither
	# the hero nor a resting hero stands in front of it)
	for d: Array in [["FCake", -1.36, -0.05, 0.85, 0.3], ["FRoast", -0.62, 0.02, 1.25, 0.6], ["FCandle", -1.02, -0.2, 0.95, 0.2], ["FCandle", -0.16, -0.2, 0.95, 0.5],
			["FCheese", 0.2, 0.1, 1.1, 2.2], ["FBread", 0.82, 0.0, 1.05, 0.6], ["FCandle", 1.2, -0.15, 0.95, 0.9], ["FCake", 1.5, 0.05, 0.8, 1.0],
			["FPlate", -1.15, 0.42, 1.0, 0.0], ["FPlate", -0.1, 0.44, 1.0, 0.8], ["FPlate", 0.55, 0.42, 1.0, 1.6], ["FPlate", 1.2, 0.42, 1.0, 0.3],
			["FGoblet", -0.92, 0.36, 1.15, 0.0], ["FGoblet", 0.12, 0.4, 1.15, 1.0], ["FGoblet", 0.8, 0.38, 1.15, 2.0]]:
		_put(_table, d[0], Vector3(d[1], 0.8, d[2]), d[3], d[4])
	_t.merge(_table)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.76, 0.42)
	_light.light_energy = 1.5
	_light.omni_range = 2.6
	_light.shadow_enabled = false
	_light.position = Vector3(-0.3, 1.9, 0.5)
	_table.add_child(_light)
	_t._pool(TABLE_AT + Vector3(0, 0, 0.3), 2.3)


## A roast on an iron spit over the hearth's fire, turning.
func _turn_spit() -> void:
	var iron := U.mat(Color(0.13, 0.12, 0.13), 0.55, 0.4)
	var at := Vector3(SPIT.x, SPIT.y, BoneTavern.BACK + SPIT.z)
	for s: float in [-1.0, 1.0]:
		var post := _t._box(Vector3(0.045, at.y + 0.02, 0.045), Vector3(at.x + s * 0.62, (at.y + 0.02) * 0.5, at.z), iron)
		post.reparent(self)
		for k: float in [-1.0, 1.0]:
			_t._box(Vector3(0.035, 0.13, 0.035), Vector3(at.x + s * 0.62 + k * 0.045, at.y + 0.05, at.z), iron, Vector3(0, 0, -k * 0.7)).reparent(self)
	_spit = Node3D.new()
	add_child(_spit)
	_spit.position = at
	var rod := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.02
	cm.height = 1.5
	cm.radial_segments = 6
	rod.mesh = cm
	rod.material_override = iron
	rod.rotation.z = PI * 0.5
	_spit.add_child(rod)
	var bird := MeshInstance3D.new()
	bird.mesh = _bird()
	bird.material_override = _mat()
	bird.rotation.y = PI * 0.5   # (along the rod)
	bird.scale = Vector3.ONE * 0.95
	bird.set_meta("batch", true)
	_spit.add_child(bird)
	_t.merge(_spit)
	# (the fire's light stands a hand from it: it burned a white spot into the skin. The room's
	# other lights and the flames behind it do the work)
	for g in _spit.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).layers = SPIT_LAYER
	_t.spare_fire(SPIT_LAYER)


## The feast's roast without its dish: what stands over the dish, and the same again under it,
## turned about the rod, so it is whole from every side.
const CUT := 0.2

func _bird() -> ArrayMesh:
	var a: Array = FeastHall.part("FRoast").surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for half in 2:
		var turn := Basis(Vector3.BACK, PI * half)
		for t in range(0, idx.size(), 3):
			if maxf(vs[idx[t]].y, maxf(vs[idx[t + 1]].y, vs[idx[t + 2]].y)) < CUT:
				continue
			for k in 3:
				var i := idx[t + k]
				st.set_normal(turn * ns[i])
				st.set_uv(uv[i])
				st.add_vertex(turn * Vector3(vs[i].x, maxf(vs[i].y - CUT, 0.0), vs[i].z))
	st.index()
	st.generate_tangents()
	return st.commit()


func _banners() -> void:
	for x: float in [-1.75, -3.6]:
		_put(self, "FBanner", Vector3(x, 4.5, BoneTavern.BACK + 0.08), 1.0)


## Two swags of checked pennants, wall to chimney to wall, a bone-white rope along their top.
func _bunting() -> void:
	var rope := U.mat(CREAM, 0.9)
	var ends := [[Vector3(-3.1, BUNTING_Y + 0.42, BoneTavern.BACK + 0.62), Vector3(0.0, BUNTING_Y, BoneTavern.BACK + 0.72)],
			[Vector3(0.0, BUNTING_Y, BoneTavern.BACK + 0.72), Vector3(3.1, BUNTING_Y + 0.42, BoneTavern.BACK + 0.62)]]
	for e: Array in ends:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var was := a
		var n := 9
		for i in range(1, n + 1):
			var u := float(i) / n
			var p := a.lerp(b, u) - Vector3(0, sin(u * PI) * 0.34, 0)
			var mid := (was + p) * 0.5
			var long := was.distance_to(p)
			var tilt := atan2(p.y - was.y, p.x - was.x)
			_t._box(Vector3(long + 0.02, 0.025, 0.025), mid, rope, Vector3(0, 0, tilt)).reparent(self)
			_pennant(mid - Vector3(0, 0.01, 0), long * 0.86, i % 2 == 0)
			was = p


## One pennant: a checked triangle hanging from the rope.
func _pennant(at: Vector3, w: float, dark: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var off := 0.25 if dark else 0.0   # (one square along: neighbours start on the other colour)
	for v: Array in [[Vector3(-w * 0.5, 0, 0), Vector2(0, 0)], [Vector3(w * 0.5, 0, 0), Vector2(1, 0)], [Vector3(0, -w * 1.2, 0), Vector2(0.5, 1.2)]]:
		st.set_normal(Vector3(0, 0.1, 1).normalized())
		st.set_uv((v[1] as Vector2) + Vector2(off, 0))
		st.add_vertex(v[0])
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _cloth()
	mi.position = at
	mi.set_meta("batch", true)
	add_child(mi)


static var _cloth_mat: StandardMaterial3D

static func _cloth() -> StandardMaterial3D:
	if _cloth_mat == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for x in 64:
			for y in 64:
				img.set_pixel(x, y, RED if (x / 16 + y / 16) % 2 == 0 else CREAM)
		img.generate_mipmaps()
		_cloth_mat = StandardMaterial3D.new()
		_cloth_mat.albedo_texture = ImageTexture.create_from_image(img)
		_cloth_mat.roughness = 0.95
		_cloth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _cloth_mat


## The tables a wide screen sees, and the bar's end.
func _side_tables() -> void:
	var tops := [Vector3(-3.3, 0, 1.4), Vector3(3.6, 0, 1.0)]
	var food := ["FRoast", "FCake", "FBread"]
	for i in tops.size():
		var p: Vector3 = tops[i]
		_put(self, food[i % 3], p + Vector3(-0.02, 0.83, -0.12), 0.85, 0.5 + i)
		_put(self, "FPlate", p + Vector3(0.38, 0.83, 0.22), 1.0)
		_put(self, "FGoblet", p + Vector3(-0.46, 0.83, 0.24), 1.0)
	_put(self, "FCheese", Vector3(-3.95, BoneTavern.BAR_TOP, -3.12), 0.95, 2.4)
	for s: float in [-1.0, 1.0]:
		_put(self, "FKegs", Vector3(s * 5.2, 0, 2.6), 1.1, -s * 0.7)


## The tables of the room walked in, each laid with something else round its candles.
func _walk_tables() -> void:
	var food := ["FCake", "FCheese", "FRoast"]
	for i in TavernFront.TABLES.size():
		var p: Vector3 = TavernFront.TABLES[i]
		_put(self, food[i], p + Vector3(-0.24, 0.83, -0.08), 0.9, 0.5 + i)
		_put(self, "FPlate", p + Vector3(0.12, 0.83, 0.26), 0.9, i)
		_put(self, "FGoblet", p + Vector3(0.46, 0.83, 0.24), 1.0, i)
	_put(self, "FBread", Vector3(-3.95, BoneTavern.BAR_TOP, -3.12), 0.95, 0.4)


func _process(delta: float) -> void:
	_clock += delta
	if _spit:
		_spit.rotation.x = _clock * 0.7
	if _table:
		# (up close to the fire, the cat or the barkeep it would stand in the way: it goes, and
		# comes back, while the camera is on its way)
		var close := BoneTavern.is_close(_t.looking) or BoneTavern.is_close(_t.last_look())
		_table.visible = not (close and _t.turned > 0.3)
		_light.light_energy = 1.5 * (0.92 + 0.06 * sin(_clock * 7.7) + 0.04 * sin(_clock * 18.0))


## The long table is under `pos` on the screen.
func at(cam: Camera3D, pos: Vector2) -> bool:
	if _table == null or not _table.visible:
		return false
	return _under(cam, pos, TABLE_AT, [Vector3(-1.7, 0.75, 0.6), Vector3(1.7, 0.75, 0.6), Vector3(-1.7, 1.45, -0.2), Vector3(1.7, 1.45, -0.2)])


func _under(cam: Camera3D, pos: Vector2, from: Vector3, corners: Array) -> bool:
	var r := Rect2()
	var first := true
	for p: Vector3 in corners:
		var w := to_global(from + p)
		if cam.is_position_behind(w):
			return false
		var s := cam.unproject_position(w)
		if first:
			r = Rect2(s, Vector2.ZERO)
			first = false
		r = r.expand(s)
	return r.has_point(pos)


## Its name over the spot a walker finds it at, and that spot: [what it looks at, where it stands].
func title() -> String:
	return "BONE FEAST"


func spot() -> Array:
	var tb: Vector3 = TavernFront.TABLES[2]
	return [tb + Vector3(0, 0.95, 0), tb + Vector3(-1.7, 0, 0.2)]
