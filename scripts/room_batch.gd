class_name RoomBatch
extends Node3D
## Round-6 fix 5 ("smooth on cheap phones"): a room's still pieces drawn in a few draws.
## A room is built from hundreds of small pieces (stones, posts, props, trims), and each
## one cost the phone a draw of its own: about 220 of a cheap phone's 540 a frame on
## floor 7, from 98 different materials. Once a room is built, every plain piece that never
## moves (no script on it or above it, nothing marked "moves", an opaque material, not
## skinned) is copied into one mesh per material and part of the room. Pieces whose
## materials differ only in colour share one material, the colour riding on the corners.
## The pieces themselves stay in the room on no layer (the camera skips them), so the code
## that looks them up still finds them. A few pieces are checked each frame: one that
## moved, was hidden, put back on a layer, changed material or was freed leaves its batch
## (rebuilt without it) and draws itself again.

## Parts of the room across and along (each part its own mesh, so each is lit by the
## lights near it, as the pieces were, and is not drawn when off screen).
const COLS := 2
const ROWS := 3   # (in a usual room; a long hall is cut in twice as many)
## A part whose box more lights reach than this is split again (the phone lights a mesh
## with at most 16; room lights must leave room for the fight's own flashes).
const MAX_LIGHTS := 10
const MAX_VERTS := 60000
## Pieces checked a frame.
const WATCH_SLICE := 32

## Off: every piece draws itself, as before (lab and robot comparisons).
static var on := true
## Plain materials that differ only in colour share one (the colour on the corners).
static var colour_merge := true
## Plain materials that differ only in colour, roughness and metal share UBER.
static var uber := true

## The shared shader of plain pieces: StandardMaterial3D's own lighting, with the colour
## (sRGB) on the corners and how rough and how metal in the second uv.
const UBER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, %s, diffuse_burley, specular_schlick_ggx;
// batch-safe
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_tex = 0.0;
uniform float spec = 0.5;
uniform vec3 glow = vec3(0.0);
varying vec2 rm;

void vertex() {
	rm = UV2;   // (COLOR arrives linear already: the engine converts the sRGB corners)
}

void fragment() {
	vec3 a = COLOR.rgb;
	if (use_tex > 0.5) {
		a *= texture(tex, UV).rgb;
	}
	ALBEDO = a;
	ROUGHNESS = rm.x;
	METALLIC = rm.y;
	SPECULAR = spec;
	EMISSION = glow;
}
"""
static var _uber_shaders := {}
static var _uber_mats := {}
## Lab counts: pieces merged, groups made, the last room's draws before and after.
static var last_note := ""

var _room: Node3D
var _pieces: Array = []      # piece dictionaries (see _take)
var _groups := {}            # key -> {"mi": MeshInstance3D, "mat": Material, "shadow": int, "pieces": Array}
var _dirty := {}
var _w := 0
var _gone := {}              # piece ids hidden or leaving the tree, taken out before the frame is drawn
var _under := {}             # node instance id -> ids of the pieces it holds (or is)


## Merges `room`'s still pieces. Call once the room is fully dressed.
static func build(room: Node3D) -> RoomBatch:
	if not on or room == null:
		return null
	var rb := RoomBatch.new()
	rb.name = "RoomBatch"
	rb._room = room
	room.add_child(rb)
	rb._collect()
	rb._build_all()
	return rb


# ---------------------------------------------------------------- collecting

func _collect() -> void:
	var lights := _room_lights()
	var stack: Array = []
	for c in _room.get_children():
		stack.append(c)
	var cells := {}
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if _skip(n):
			continue
		for c in n.get_children():
			stack.append(c)
		var mi := n as MeshInstance3D
		if mi != null and _plain(mi):
			_take(mi, cells)
	# a part too many room lights reach is cut again, by piece, into quarters
	for key in cells.keys():
		var g: Dictionary = cells[key]
		if _lights_on(g.box, lights) > MAX_LIGHTS and g.pieces.size() > 1:
			_split(key, g)
		else:
			_add_group(key, g)


func _skip(n: Node) -> bool:
	if n == self or n is RoomBatch or n is Actor or n is SubViewport or n is CanvasItem:
		return true
	if not (n is Node3D) or not (n as Node3D).visible:
		return true
	if n.has_meta("moves") or n.has_meta("no_batch"):
		return true
	if n.get_script() != null:
		return true   # (a scripted piece may move, glow or change; it keeps its own draw)
	if n is GPUParticles3D or n is CPUParticles3D or n is Light3D or n is MultiMeshInstance3D:
		return true
	var r := _room as Room
	if r != null and (n == r.near_frame or n == r._parapet or n == r._parapet_rim or n == r._portcullis
			or n == r._exit_glow or n == r._lobby_back or n == r._low_blobs):
		return true
	return false


## A piece that can join a batch: a plain mesh, drawn by the camera, no ranges or skins.
static func _plain(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.layers != 1 or mi.skin != null or not mi.skeleton.is_empty() and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
		return false
	if mi.visibility_range_end > 0.0 or mi.visibility_range_begin > 0.0 or mi.transparency > 0.0:
		return false
	if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
		return false
	return true


## The material a surface is drawn with.
static func _mat_of(mi: MeshInstance3D, s: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	var m := mi.get_surface_override_material(s)
	return m if m != null else mi.mesh.surface_get_material(s)


## How a material joins: "" = it can't; otherwise the batch key's material part.
## Plain opaque StandardMaterial3Ds that differ only in colour share a key (the colour goes
## on the corners); a shader joins only with itself, and only if it never asks where its
## own mesh stands.
static var _sigs := {}

static func _mat_key(m: Material) -> String:
	if m == null or m.next_pass != null:
		return ""
	var id := m.get_instance_id()
	if _sigs.has(id):
		return _sigs[id]
	var key := ""
	if m is StandardMaterial3D and _uber_ok(m as StandardMaterial3D):
		var b := m as StandardMaterial3D
		var em := Color.BLACK
		if b.emission_enabled:
			em = b.emission.srgb_to_linear() * b.emission_energy_multiplier
		key = "U|#%d|%d|%.4f|%s" % [b.albedo_texture.get_instance_id() if b.albedo_texture else 0, b.cull_mode, b.metallic_specular,
			"%.4f,%.4f,%.4f" % [em.r, em.g, em.b]]
	elif m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		var ok := b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and b.blend_mode == BaseMaterial3D.BLEND_MODE_MIX \
			and b.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not b.fixed_size and not b.use_point_size \
			and not (b.uv1_triplanar and not b.uv1_world_triplanar) and not (b.uv2_triplanar and not b.uv2_world_triplanar) \
			and b.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_DISABLED and not b.proximity_fade_enabled \
			and b.albedo_color.a >= 0.999
		if ok:
			key = "S" + _base_sig(b, colour_merge and not b.vertex_color_use_as_albedo)
	elif m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		# (only shaders that say so: they place their pattern by world position, which a
		# batched piece keeps)
		if sh != null and sh.code.contains("// batch-safe"):
			key = "H%d" % id
	_sigs[id] = key
	return key


## Settings a plain material may change and still be drawn by the shared shader (UBER):
## its colour and picture, how rough and metal it is, a glow, which faces show and the
## picture's scale. Anything else (normal maps, rims, see-through ...) keeps its own.
const UBER_FREE := ["albedo_color", "albedo_texture", "roughness", "metallic", "metallic_specular", "emission_enabled",
	"emission", "emission_energy_multiplier", "emission_intensity", "vertex_color_use_as_albedo", "vertex_color_is_srgb",
	"cull_mode", "uv1_scale", "uv1_offset", "render_priority"]
static var _plain_mat: StandardMaterial3D

static func _uber_ok(b: StandardMaterial3D) -> bool:
	if not uber or b.albedo_color.a < 0.999:
		return false
	if b.cull_mode != BaseMaterial3D.CULL_BACK and b.cull_mode != BaseMaterial3D.CULL_DISABLED:
		return false
	if _plain_mat == null:
		_plain_mat = StandardMaterial3D.new()
	for p in b.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_STORAGE):
			continue
		var nm: String = p.name
		if nm.begins_with("resource_") or nm.begins_with("metadata/") or nm == "script" or nm in UBER_FREE:
			continue
		var v: Variant = b.get(nm)
		var d: Variant = _plain_mat.get(nm)
		if typeof(v) != typeof(d):
			return false
		if v is float:
			if not is_equal_approx(v, d):
				return false
		elif v != d:
			return false
	return true


## A material's settings as text (textures by identity); `no_colour` leaves out the albedo
## colour, which then rides on the corners.
static func _base_sig(b: BaseMaterial3D, no_colour: bool) -> String:
	var parts := PackedStringArray()
	for p in b.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_STORAGE):
			continue
		var nm: String = p.name
		if nm.begins_with("resource_") or nm == "script" or (no_colour and nm == "albedo_color"):
			continue
		var v: Variant = b.get(nm)
		if v is Object:
			parts.append("%s=#%d" % [nm, (v as Object).get_instance_id()])
		else:
			parts.append("%s=%s" % [nm, str(v)])
	return ("C" if no_colour else "M") + "|" + "|".join(parts)


func _part_of(p: Vector3) -> Vector2i:
	var cx := clampi(int(floor((p.x + Room.HALF_W) / (2.0 * Room.HALF_W) * COLS)), 0, COLS - 1)
	var rows := ROWS * Room.zones.size()
	var cz := clampi(int(floor((p.z + Room.HALF_L) / (2.0 * Room.HALF_L) * rows)), 0, rows - 1)
	return Vector2i(cx, cz)


## Copies `mi`'s surfaces (in the room's space) into the parts they belong to.
func _take(mi: MeshInstance3D, cells: Dictionary) -> void:
	var mesh := mi.mesh
	var surfs: Array = []
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return
		var m := _mat_of(mi, s)
		var mk := _mat_key(m)
		if mk == "":
			return   # (one surface that can't join keeps the whole piece as it is)
		surfs.append([m, mk])
	if surfs.is_empty():
		return
	var to_room := _room.global_transform.affine_inverse() * mi.global_transform
	var part := _part_of(to_room.origin)
	var piece := {"mi": mi, "xf": to_room, "chain": _chain(mi), "mats": _mats_now(mi), "keys": [], "arrays": [], "id": _pieces.size()}
	for s in surfs.size():
		var m: Material = surfs[s][0]
		var key := "%s|%d|%d,%d" % [surfs[s][1], mi.cast_shadow, part.x, part.y]
		var tint := Color.WHITE
		var mk: String = surfs[s][1]
		var ub: StandardMaterial3D = m as StandardMaterial3D if mk.begins_with("U") else null
		if mk.begins_with("SC"):
			tint = (m as BaseMaterial3D).albedo_color
		var arr := _arrays(mesh, s, to_room, tint, ub, not mk.begins_with("SC"))
		if arr.is_empty():
			return   # (before any part of it joins a batch)
		piece.keys.append(key)
		piece.arrays.append(arr)
	for s in surfs.size():
		var m: Material = surfs[s][0]
		var mk: String = surfs[s][1]
		var key: String = piece.keys[s]
		if not cells.has(key):
			cells[key] = {"mat": m, "colour": mk.begins_with("SC"), "uber": mk.begins_with("U"), "shadow": mi.cast_shadow, "pieces": [], "box": AABB(), "ids": {}}
		var g: Dictionary = cells[key]
		var pb: AABB = to_room * mesh.get_aabb()
		g.box = pb if g.pieces.is_empty() else (g.box as AABB).merge(pb)
		if not (g.ids as Dictionary).has(piece.id):
			g.ids[piece.id] = true
			g.pieces.append(piece)
	_pieces.append(piece)
	# (hidden or freed: out of its batch before the frame is drawn, not up to a few frames later)
	# (one connection a node, however many pieces it holds: a bound callable counts as the same
	# connection whatever it carries)
	for n: Node in piece.chain:
		var nid := n.get_instance_id()
		if not _under.has(nid):
			_under[nid] = []
			n.visibility_changed.connect(_on_gone.bind(nid))
		(_under[nid] as Array).append(piece.id)
	mi.tree_exiting.connect(_on_gone.bind(mi.get_instance_id()))


## The nodes from the piece up to (not counting) the room: if any is hidden, the piece is.
func _chain(mi: Node) -> Array:
	var out: Array = []
	var n := mi
	while n != null and n != _room:
		out.append(n)
		n = n.get_parent()
	return out


static func _mats_now(mi: MeshInstance3D) -> Array:
	var out: Array = [mi.material_override]
	for s in mi.get_surface_override_material_count():
		out.append(mi.get_surface_override_material(s))
	return out


## One surface's corners, normals, uvs and colours, moved into the room's space; empty if
## it can't be read.
static func _arrays(mesh: Mesh, s: int, xf: Transform3D, tint: Color, ub: StandardMaterial3D = null, keep_c := true) -> Dictionary:
	var a := mesh.surface_get_arrays(s)
	if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
		return {}
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n_in: Variant = a[Mesh.ARRAY_NORMAL]
	var t_in: Variant = a[Mesh.ARRAY_TANGENT]
	var c_in: Variant = a[Mesh.ARRAY_COLOR]
	var uv_in: Variant = a[Mesh.ARRAY_TEX_UV]
	var uv2_in: Variant = a[Mesh.ARRAY_TEX_UV2]
	var idx_in: Variant = a[Mesh.ARRAY_INDEX]
	var count := v.size()
	var nb := xf.basis.inverse().transposed()
	var flip := xf.basis.determinant() < 0.0
	var vo := PackedVector3Array()
	vo.resize(count)
	var no := PackedVector3Array()
	no.resize(count)
	var to := PackedFloat32Array()
	var has_t: bool = t_in != null and (t_in as PackedFloat32Array).size() == count * 4
	if has_t:
		to.resize(count * 4)
	var co := PackedColorArray()
	co.resize(count)
	var has_n: bool = n_in != null and (n_in as PackedVector3Array).size() == count
	var has_c: bool = c_in != null and (c_in as PackedColorArray).size() == count
	for i in count:
		vo[i] = xf * v[i]
		no[i] = (nb * (n_in as PackedVector3Array)[i]).normalized() if has_n else Vector3.UP
		if has_t:
			var tv := (xf.basis * Vector3(t_in[i * 4], t_in[i * 4 + 1], t_in[i * 4 + 2])).normalized()
			to[i * 4] = tv.x
			to[i * 4 + 1] = tv.y
			to[i * 4 + 2] = tv.z
			to[i * 4 + 3] = (t_in[i * 4 + 3] as float) * (-1.0 if flip else 1.0)
		if ub != null:
			# the colour the plain material gave this corner, back in sRGB for the shader
			var lin := ub.albedo_color.srgb_to_linear()
			if ub.vertex_color_use_as_albedo and has_c:
				var vc: Color = (c_in as PackedColorArray)[i]
				lin *= vc.srgb_to_linear() if ub.vertex_color_is_srgb else vc
			lin.a = 1.0
			co[i] = lin.linear_to_srgb()
		elif keep_c and has_c:
			co[i] = (c_in as PackedColorArray)[i] * tint
		else:
			co[i] = tint   # (a colour-merged piece's material never used its corner colours)
	var idx := PackedInt32Array()
	if idx_in != null and (idx_in as PackedInt32Array).size() > 0:
		idx = (idx_in as PackedInt32Array).duplicate()
	else:
		idx.resize(count)
		for i in count:
			idx[i] = i
	if flip:   # (a mirrored piece: its triangles turned round so they still face out)
		for i in range(0, idx.size() - 2, 3):
			var k := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = k
	var uv: PackedVector2Array = uv_in if uv_in != null and (uv_in as PackedVector2Array).size() == count else PackedVector2Array()
	var uv2: PackedVector2Array = uv2_in if uv2_in != null and (uv2_in as PackedVector2Array).size() == count else PackedVector2Array()
	if ub != null:
		if uv.size() == count and (ub.uv1_scale != Vector3.ONE or ub.uv1_offset != Vector3.ZERO):
			uv = uv.duplicate()
			for i in count:
				uv[i] = uv[i] * Vector2(ub.uv1_scale.x, ub.uv1_scale.y) + Vector2(ub.uv1_offset.x, ub.uv1_offset.y)
		uv2 = PackedVector2Array()
		uv2.resize(count)
		uv2.fill(Vector2(ub.roughness, ub.metallic))
	return {"v": vo, "n": no, "t": to, "c": co, "uv": uv, "uv2": uv2, "i": idx, "has_c": has_c}


# ---------------------------------------------------------------- the meshes

func _add_group(key: String, g: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Batch"
	mi.cast_shadow = g.shadow
	var m: Material = g.mat
	if g.get("uber", false):
		m = _uber_mat(g.mat as StandardMaterial3D)
	elif g.colour:
		var bm := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		bm.albedo_color = Color.WHITE
		bm.vertex_color_use_as_albedo = true
		bm.vertex_color_is_srgb = true
		m = bm
	mi.material_override = m
	add_child(mi)
	_groups[key] = {"mi": mi, "pieces": g.pieces}
	_dirty[key] = true


## The shared material for plain pieces drawn with this one's picture, faces and glow.
static func _uber_mat(b: StandardMaterial3D) -> ShaderMaterial:
	var em := Color.BLACK
	if b.emission_enabled:
		em = b.emission.srgb_to_linear() * b.emission_energy_multiplier
	var k := "%d|%d|%.4f|%.4f,%.4f,%.4f" % [b.albedo_texture.get_instance_id() if b.albedo_texture else 0, b.cull_mode, b.metallic_specular, em.r, em.g, em.b]
	if _uber_mats.has(k):
		return _uber_mats[k]
	var cull := "cull_disabled" if b.cull_mode == BaseMaterial3D.CULL_DISABLED else "cull_back"
	if not _uber_shaders.has(cull):
		var sh := Shader.new()
		sh.code = UBER_CODE % cull
		_uber_shaders[cull] = sh
	var sm := ShaderMaterial.new()
	sm.shader = _uber_shaders[cull]
	sm.set_shader_parameter("tex", b.albedo_texture)
	sm.set_shader_parameter("use_tex", 1.0 if b.albedo_texture else 0.0)
	sm.set_shader_parameter("spec", b.metallic_specular)
	sm.set_shader_parameter("glow", Vector3(em.r, em.g, em.b))
	_uber_mats[k] = sm
	return sm


## The shared shader's two kinds (faces one side, both sides), for the launch warm-up.
static func warm_materials() -> Array[Material]:
	var out: Array[Material] = []
	for cull in [BaseMaterial3D.CULL_BACK, BaseMaterial3D.CULL_DISABLED]:
		var b := StandardMaterial3D.new()
		b.cull_mode = cull
		out.append(_uber_mat(b))
	return out


## Forgets the shared materials (they hold the place's pictures) when the floor changes.
static func forget() -> void:
	_uber_mats.clear()
	_sigs.clear()


func _split(key: String, g: Dictionary) -> void:
	var box: AABB = g.box
	var mid := box.get_center()
	var quads := {}
	for p: Dictionary in g.pieces:
		var o: Vector3 = (p.xf as Transform3D).origin
		var q := "%d%d" % [int(o.x > mid.x), int(o.z > mid.z)]
		if not quads.has(q):
			quads[q] = {"mat": g.mat, "colour": g.colour, "uber": g.get("uber", false), "shadow": g.shadow, "pieces": [], "box": AABB()}
		quads[q].pieces.append(p)
	for q in quads.keys():
		var nk: String = key + "/" + q
		for p: Dictionary in quads[q].pieces:
			var at: int = (p.keys as Array).find(key)
			while at >= 0:
				p.keys[at] = nk
				at = (p.keys as Array).find(key)
		_add_group(nk, quads[q])


func _build_all() -> void:
	var merged := 0
	for p: Dictionary in _pieces:
		(p.mi as MeshInstance3D).layers = 0
		(p.mi as MeshInstance3D).set_meta("batched", true)
		merged += 1
	for key in _dirty.keys():
		_rebuild(key)
	_dirty.clear()
	last_note = "%d pieces in %d batches" % [merged, _groups.size()]


## Makes a group's mesh again from the pieces still in it.
func _rebuild(key: String) -> void:
	var g: Dictionary = _groups.get(key, {})
	if g.is_empty():
		return
	var mi: MeshInstance3D = g.mi
	var am := ArrayMesh.new()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var want_t := false
	var want_uv := false
	var want_uv2 := false
	for p: Dictionary in g.pieces:
		for k in (p.keys as Array).size():
			if p.keys[k] != key:
				continue
			var a: Dictionary = p.arrays[k]
			want_t = want_t or (a.t as PackedFloat32Array).size() > 0
			want_uv = want_uv or (a.uv as PackedVector2Array).size() > 0
			want_uv2 = want_uv2 or (a.uv2 as PackedVector2Array).size() > 0
	for p: Dictionary in g.pieces:
		for k in (p.keys as Array).size():
			if p.keys[k] != key:
				continue
			var a: Dictionary = p.arrays[k]
			var base := v.size()
			if base + (a.v as PackedVector3Array).size() > MAX_VERTS:
				_flush(am, v, n, t, c, uv, uv2, idx, want_t, want_uv, want_uv2)
				v = PackedVector3Array(); n = PackedVector3Array(); t = PackedFloat32Array(); c = PackedColorArray()
				uv = PackedVector2Array(); uv2 = PackedVector2Array(); idx = PackedInt32Array()
				base = 0
			var cnt := (a.v as PackedVector3Array).size()
			v.append_array(a.v)
			n.append_array(a.n)
			c.append_array(a.c)
			if want_t:
				if (a.t as PackedFloat32Array).size() == cnt * 4:
					t.append_array(a.t)
				else:
					for i in cnt:
						t.append_array([1.0, 0.0, 0.0, 1.0])
			if want_uv:
				if (a.uv as PackedVector2Array).size() == cnt:
					uv.append_array(a.uv)
				else:
					var z := PackedVector2Array()
					z.resize(cnt)
					uv.append_array(z)
			if want_uv2:
				if (a.uv2 as PackedVector2Array).size() == cnt:
					uv2.append_array(a.uv2)
				else:
					var z2 := PackedVector2Array()
					z2.resize(cnt)
					uv2.append_array(z2)
			var ia: PackedInt32Array = a.i
			var off := ia.duplicate()
			for i in off.size():
				off[i] += base
			idx.append_array(off)
	_flush(am, v, n, t, c, uv, uv2, idx, want_t, want_uv, want_uv2)
	mi.mesh = am if am.get_surface_count() > 0 else null
	mi.visible = mi.mesh != null


static func _flush(am: ArrayMesh, v: PackedVector3Array, n: PackedVector3Array, t: PackedFloat32Array, c: PackedColorArray,
		uv: PackedVector2Array, uv2: PackedVector2Array, idx: PackedInt32Array, want_t: bool, want_uv: bool, want_uv2: bool) -> void:
	if v.is_empty() or idx.is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	if want_t:
		a[Mesh.ARRAY_TANGENT] = t
	if want_uv:
		a[Mesh.ARRAY_TEX_UV] = uv
	if want_uv2:
		a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


# ---------------------------------------------------------------- watching

func _process(_delta: float) -> void:
	if _pieces.is_empty():
		return
	var inv := _room.global_transform.affine_inverse()
	for k in mini(WATCH_SLICE, _pieces.size()):
		_w = (_w + 1) % _pieces.size()
		var p: Dictionary = _pieces[_w]
		if _changed(p, inv):
			_evict(_w)
			break   # (the list just changed; the rest wait a frame)
	if not _dirty.is_empty():
		for key in _dirty.keys():
			_rebuild(key)
		_dirty.clear()


func _changed(p: Dictionary, inv: Transform3D) -> bool:
	var mi: MeshInstance3D = p.mi
	if not is_instance_valid(mi) or not mi.is_inside_tree():
		return true
	if mi.layers != 0:
		return true   # (put back on a layer by someone)
	for n: Node in p.chain:
		if not is_instance_valid(n) or not (n as Node3D).visible:
			return true
	if not (inv * mi.global_transform).is_equal_approx(p.xf):
		return true
	if _mats_now(mi) != p.mats:
		return true
	return false


func _on_gone(nid: int) -> void:
	if _gone.is_empty():
		_take_gone.call_deferred()
	for id: int in _under.get(nid, []):
		_gone[id] = true


func _take_gone() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		_gone.clear()
		return
	# (only a piece really hidden or gone: hiding the whole room or world tells every piece too)
	var inv := _room.global_transform.affine_inverse()
	for i in range(_pieces.size() - 1, -1, -1):
		if _gone.has(_pieces[i].id) and _changed(_pieces[i], inv):
			_evict(i)
	_gone.clear()
	for key in _dirty.keys():
		_rebuild(key)
	_dirty.clear()


## Takes a piece out of its batches: it draws itself again.
func _evict(i: int) -> void:
	var p: Dictionary = _pieces[i]
	_pieces.remove_at(i)
	for key in p.keys:
		var g: Dictionary = _groups.get(key, {})
		if g.is_empty():
			continue
		var list: Array = g.pieces
		for j in range(list.size() - 1, -1, -1):
			if is_same(list[j], p):
				list.remove_at(j)
		_dirty[key] = true
	var mi: MeshInstance3D = p.mi
	if is_instance_valid(mi):
		if mi.layers == 0:
			mi.layers = 1
		mi.remove_meta("batched")


## Every piece out of its batch (lab, and before the room is taken apart).
func release_all() -> void:
	while not _pieces.is_empty():
		_evict(_pieces.size() - 1)
	for key in _dirty.keys():
		_rebuild(key)
	_dirty.clear()


# ---------------------------------------------------------------- lights

func _room_lights() -> Array:
	var out: Array = []
	for l in _room.find_children("*", "Light3D", true, false):
		var li := l as Light3D
		if li is OmniLight3D or li is SpotLight3D:
			out.append(li)
	return out


func _lights_on(box: AABB, lights: Array) -> int:
	var inv := _room.global_transform.affine_inverse()
	var count := 0
	for l: Light3D in lights:
		if not is_instance_valid(l):
			continue
		var r: float = (l as OmniLight3D).omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range
		var at := inv * l.global_position
		var near := Vector3(clampf(at.x, box.position.x, box.end.x), clampf(at.y, box.position.y, box.end.y), clampf(at.z, box.position.z, box.end.z))
		if near.distance_to(at) <= r:
			count += 1
	return count
