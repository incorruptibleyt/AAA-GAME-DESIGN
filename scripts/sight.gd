extends RefCounted
## Version 432 (re-review of v428, fix 3, "the hero is always findable"): exact answers to
## "does this body stand between the camera and the hero?" and "how far out does a boss's
## drawn body reach?", from the meshes themselves, not from guessed circles. (v424 guessed:
## a window behind the boss and its hit circle plus a number, and the Crystal Tyrant's
## spread spikes or the Colossus's arms still buried the hero with no mark.)

static var _tris := {}


## The pieces of a body that can hide something: its meshes, not its floor marks or effects.
static func body_parts(e: Node3D, reach_only := false) -> Array:
	var out: Array = []
	var root: Node = e.get("visual") if e.get("visual") != null else e
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if reach_only and nd.has_meta("no_reach"):
			continue   # (80-critic fix 2: a phase-2 piece behind a boss, not its body)
		for c in nd.get_children():
			stack.append(c)
		var m := nd as MeshInstance3D
		if m == null or m.mesh == null or not m.is_visible_in_tree() or m.layers == 0:   # (v442: not the hidden bars WorldMarks draws flat)
			continue
		var bb := m.global_transform * m.get_aabb()
		if bb.end.y < 0.15 or bb.size.y < 0.05:   # floor rings, shadows
			continue
		if bb.size.x > 12.0 or bb.size.z > 12.0:
			continue
		out.append(m)
	return out


## Whether this piece's own triangles cross the line from `a` to `b` (world points).
static func blocks(m: MeshInstance3D, a: Vector3, b: Vector3) -> bool:
	var bb := m.global_transform * m.get_aabb()
	if not bb.intersects_segment(a, b):
		return false
	var tm: TriangleMesh = _tris.get(m.mesh)
	if tm == null:
		tm = m.mesh.generate_triangle_mesh()
		if tm == null:
			return true
		_tris[m.mesh] = tm
	var inv := m.global_transform.affine_inverse()
	return not tm.intersect_segment(inv * a, inv * b).is_empty()


## How many of the hero's three points (feet, chest, head) this body hides from `eye`.
static func hides(e: Node3D, eye: Vector3, h: Node3D) -> int:
	var parts := body_parts(e)
	var n := 0
	for y: float in [0.3, 1.0, 1.7]:
		var p := h.global_position + Vector3.UP * y
		for part: MeshInstance3D in parts:
			if blocks(part, eye, p):
				n += 1
				break
	return n


## How far from its middle a boss's body reaches at the height of the hero (below 1.3 m),
## from its mesh points: the 93rd in a hundred of the distances, so a single spike or a
## hanging hand doesn't count, in metres, at the boss's size now.
static func body_reach(e: Node3D) -> float:
	var ds: PackedFloat32Array = []
	var base := e.global_position
	for part: MeshInstance3D in body_parts(e, true):
		var faces := part.mesh.get_faces()
		if faces.is_empty():
			continue
		var xf := part.global_transform
		var step := maxi(1, faces.size() / 300)
		for i in range(0, faces.size(), step):
			var w := xf * faces[i]
			if w.y - base.y > 1.3 or w.y - base.y < 0.05:
				continue
			ds.append(Vector2(w.x - base.x, w.z - base.z).length())
	if ds.size() < 8:
		return 0.0
	ds.sort()
	return ds[int(ds.size() * 0.93)]
