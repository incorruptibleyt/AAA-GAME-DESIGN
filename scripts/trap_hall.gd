class_name TrapHall
extends Node3D
## The Trap Hall (version 242, whole-game review fix 13): a door that leads to a different
## room. Three rows of spikes cross the hall from wall to wall and fire one after another,
## far to near, again and again while the fight lasts. Each row glows red before it fires.
## They hurt skeletons as much as the hero, so a skeleton led onto a glowing row is a
## skeleton half dead. The reward is a full heal once the hall is won.

const ROWS := [-6.0, -2.0, 2.0]   # the hero starts near z = 5.5, clear of them
const DEPTH := 1.25
const REST := 1.9
const WARN := 0.8
const UP := 0.55
const STAGGER := 0.85             # each row fires this long after the one further away
const DELAY := 2.0                # before the first row, while the skeletons climb out
const DAMAGE := 12.0              # to the hero, before the floor's damage scale
const FOE_SHARE := 0.35           # to skeletons: this share of their full health
const STEEL := Color(0.72, 0.72, 0.78)
const TOP := 0.06                 # the grate's face, above the floor
const DOWN := -0.62               # the spikes at rest (their points just under the holes)
const PEEK := -0.46               # and pushed through the holes as the row warns
const ART := "res://art/original/pieces/trap_grate_%s.webp"   # tools/art/spike_grate.py
## The holes in a plate as shares of it, the same as in the picture (HOLES in spike_grate.py).
const HOLES: Array[Vector2] = [Vector2(0.09375, 0.32), Vector2(0.34375, 0.32), Vector2(0.59375, 0.32), Vector2(0.84375, 0.32),
	Vector2(0.15625, 0.68), Vector2(0.40625, 0.68), Vector2(0.65625, 0.68), Vector2(0.90625, 0.68)]

static var _plate: ArrayMesh
static var _plate_mat: StandardMaterial3D

var _rows: Array[Dictionary] = []   # {z, t, glow, spikes, hit, edges, spans: [from x, to x]}
var _done := false


static func lay(room: Node3D) -> TrapHall:
	var h := TrapHall.new()
	h.name = "TrapHall"
	room.add_child(h)
	h._build()
	return h


## Dec 25 2026: each row was one flat black strip from wall to wall, laid over the pits as well.
## Now it is a line of iron grates, one to a floor cell, with a hole for every spike. A cell
## with a pit or a bridge has none, and only a cell with a grate hurts.
func _build() -> void:
	var room := get_parent() as Room
	var per := HOLES.size()
	var steel := U.mat(STEEL, 0.3)
	var flat := PlaneMesh.new()
	flat.size = Vector2(Room.CELL, DEPTH + 0.1)
	var used: Array[int] = []
	for i in ROWS.size():
		var line := _best_line(room, float(ROWS[i]), used)
		used.append(line)
		var z: float = Room.cell_to_world(0, line).z if room else float(ROWS[i])
		var cells := _free_cells(room, line)
		var row := Node3D.new()
		row.position = Vector3(0, 0, z)
		add_child(row)
		var glow_mat := U.unlit(Color(1, 0.15, 0.1, 0.0)).duplicate() as StandardMaterial3D
		var plates := _many(row, plate_mesh(), plate_mat(), cells.size())
		var glows := _many(row, flat, glow_mat, cells.size())
		var spikes := _many(row, _spike(), steel, cells.size() * per)   # (all the row's spikes in one draw)
		spikes.position.y = DOWN
		for k in cells.size():
			var x := Room.cell_to_world(cells[k], 0).x
			# Every other plate is turned half round, so the same rust does not repeat along the row.
			var turned := cells[k] % 2 == 1
			plates.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, PI if turned else 0.0), Vector3(x, 0, 0)))
			glows.multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(x, TOP + 0.015, 0)))
			for h in per:
				var at: Vector2 = (HOLES[h] - Vector2(0.5, 0.5)) * (-1.0 if turned else 1.0)
				spikes.multimesh.set_instance_transform(k * per + h, Transform3D(Basis(), Vector3(x + at.x * Room.CELL, 0.3, at.y * DEPTH)))
		# One danger edge round each unbroken stretch of grates (v452: the danger edge).
		var spans: Array[Vector2] = []
		for c in cells:
			var x := Room.cell_to_world(c, 0).x
			if not spans.is_empty() and absf(spans[-1].y - (x - Room.CELL * 0.5)) < 0.01:
				spans[-1].y = x + Room.CELL * 0.5
			else:
				spans.append(Vector2(x - Room.CELL * 0.5, x + Room.CELL * 0.5))
		var edges: Array[MeshInstance3D] = []
		for sp in spans:
			var e := ShotLook.danger_outline(row, Vector2(sp.y - sp.x, DEPTH + 0.1), false, 0.1, TOP + 0.03)
			e.position.x = (sp.x + sp.y) * 0.5
			edges.append(e)
		# The far row starts to glow DELAY seconds in, the next STAGGER later, and so on.
		_rows.append({"z": z, "t": REST - DELAY - i * STAGGER, "glow": glow_mat, "spikes": spikes, "hit": false, "edges": edges, "spans": spans})


## The line of floor cells for the row wanted at `z`: the nearest one, or the one beside it
## where a pit would leave out fewer grates.
static func _best_line(room: Room, z: float, used: Array[int]) -> int:
	var want := roundi(z / Room.CELL + (Room.rows - 1) * 0.5 - 0.01)
	if room == null:
		return want
	var best := want
	var most := -1
	for step: int in [0, -1, 1]:
		var line := want + step
		if used.has(line) or used.has(line - 1) or used.has(line + 1):
			continue
		var n := _free_cells(room, line).size()
		if n > most:
			most = n
			best = line
	return best


## The columns of this line with whole floor under them.
static func _free_cells(room: Room, line: int) -> Array[int]:
	var out: Array[int] = []
	for c in Room.cols:
		var at := Room.cell_to_world(c, line)
		var cell := Rect2(at.x - Room.CELL * 0.5, at.z - DEPTH * 0.5, Room.CELL, DEPTH).grow(-0.05)
		var whole := true
		if room:
			for pit in room.pits:
				whole = whole and not pit.intersects(cell)
			for bridge in room.crossings:
				whole = whole and not bridge.grow(0.3).intersects(cell)
		if whole:
			out.append(c)
	return out


static func _many(parent: Node3D, mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _spike() -> Mesh:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.1
	cone.height = 0.6
	cone.radial_segments = 6
	cone.rings = 1
	return cone


## One iron plate: its picture on top, and sides down to the floor cut from the picture's rim.
static func plate_mesh() -> ArrayMesh:
	if _plate == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(Room.CELL * 0.5 - 0.015, TOP, DEPTH * 0.5)
		var top := [Vector3(-a.x, TOP, -a.z), Vector3(a.x, TOP, -a.z), Vector3(a.x, TOP, a.z), Vector3(-a.x, TOP, a.z)]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var quad := func(p: Array, t: Array, n: Vector3) -> void:
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_uv(t[k])
				st.add_vertex(p[k])
		quad.call(top, uv, Vector3.UP)
		for k in 4:
			var p: Vector3 = top[k]
			var q: Vector3 = top[(k + 1) % 4]
			var n := ((p + q) * 0.5 * Vector3(1, 0, 1)).normalized()
			var inner := Vector2(0.5, 0.5)
			quad.call([q, p, Vector3(p.x, 0, p.z) + n * 0.03, Vector3(q.x, 0, q.z) + n * 0.03],
				[uv[(k + 1) % 4], uv[k], (uv[k] as Vector2).lerp(inner, 0.08), (uv[(k + 1) % 4] as Vector2).lerp(inner, 0.08)], n)
		st.generate_tangents()
		_plate = st.commit()
	return _plate


static func plate_mat() -> StandardMaterial3D:
	if _plate_mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(ART % "diffuse")
		m.normal_enabled = true
		m.normal_texture = load(ART % "normal")
		m.albedo_color = Color(0.8, 0.8, 0.82)   # (a shade under the floor's own light, so the fight stays on top)
		m.roughness = 0.55
		m.metallic_specular = 0.6
		_plate_mat = m
	return _plate_mat


func _process(delta: float) -> void:
	delta = GameClock.step(delta)   # (hard-pass fix 1a: steps like the hero, even through a hitch)
	if Game.state == Game.State.PAUSED:
		return
	if not _done and (Game.state != Game.State.PLAYING or not Game.fight_on()):
		_done = true
	var cycle := REST + WARN + UP
	for r: Dictionary in _rows:
		var spikes: Node3D = r.spikes
		var glow: StandardMaterial3D = r.glow
		if _done:
			spikes.position.y = move_toward(spikes.position.y, DOWN, delta * 3.0)
			glow.albedo_color.a = move_toward(glow.albedo_color.a, 0.0, delta * 2.0)
			_edge(r, 0.0)
			continue
		r.t += delta
		if r.t < 0.0:
			continue   # waiting for its first turn
		var k := fmod(r.t, cycle)
		if k < REST:
			spikes.position.y = move_toward(spikes.position.y, DOWN, delta * 3.0)
			glow.albedo_color.a = 0.0
			_edge(r, 0.0)
			r.hit = false
		elif k < REST + WARN:
			var w := (k - REST) / WARN
			glow.albedo_color.a = 0.3 + 0.3 * sin(w * 22.0) + 0.2 * w
			spikes.position.y = PEEK
			_edge(r, 0.55 + 0.45 * w)
		else:
			glow.albedo_color.a = 0.3
			_edge(r, 1.0)
			spikes.position.y = move_toward(spikes.position.y, 0.0, delta * 14.0)
			if not r.hit and spikes.position.y > -0.25:
				r.hit = true
				_fire(r)


static func _edge(r: Dictionary, a: float) -> void:
	for e: MeshInstance3D in r.edges:
		ShotLook.danger_outline_set(e, a)


## Someone of this size at this x stands on one of the row's grates.
static func _on_grate(r: Dictionary, x: float, reach: float) -> bool:
	for sp: Vector2 in r.spans:
		if x > sp.x - reach and x < sp.y + reach:
			return true
	return false


## A row's spikes are up: everything standing on it is hurt.
func _fire(r: Dictionary) -> void:
	var z := float(r.z)
	Sfx.play("slam", 0.3, 1.4)
	var half := DEPTH * 0.5
	var hero := Game.hero
	if hero and hero.can_be_hit() and absf(hero.global_position.z - z) < half + hero.radius * 0.5 and _on_grate(r, hero.global_position.x, hero.radius * 0.5):
		Game.hit_source = "Trap Hall"
		hero.take_damage(DAMAGE, Vector3(0, 0, signf(hero.global_position.z - z + 0.01)), 6.0)
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and not (a as Enemy).is_boss and a.can_be_hit() and absf(a.global_position.z - z) < half + a.radius * 0.6 and _on_grate(r, a.global_position.x, a.radius * 0.6):
			a.take_damage(a.max_health * FOE_SHARE, Vector3(0, 0, signf(a.global_position.z - z + 0.01)), 5.0)
