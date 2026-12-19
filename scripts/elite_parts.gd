class_name EliteParts
extends RefCounted
## Version 372 (visual review of 366, fix 5): what makes each kind of elite look like itself.
## Until now an elite was its skeleton washed purple, with a flat sign floating over its
## health bar. Now the skeleton keeps its own colours (a purple glow round its edges and a
## purple pool under it still say "elite"), and each kind has pieces of its own and a sign
## drawn on the floor round its feet, which no hat or helmet can hide from the run camera:
## split: a glowing crack over its skull, cracked ground and a ring broken in two.
## burst: a collar of gold bone spikes, and six spikes on the floor (its six darts).
## fury: two great horns, and once it rages a mane of flames and a ring of fire.
## mender: a green halo over its head, and a ring of green crosses.
## ward: its bubble (bright at the edge now, clear in the middle) on a ring of runes.

const KIND := {"split": 1, "burst": 2, "fury": 3, "mender": 4, "ward": 5}
const POOL := Color(0.7, 0.3, 1.0)
## How wide the floor sign is, in metres (the pool alone was 2.4).
const SIGN := 3.3
## Version 387 (visual review of v383, fix 7): the Mender's halo sits on its head (it floated
## 0.75 m up, over the health bar, and read as a separate thing).
const HALO_Y := 0.2


## The Warded bubble's edge (v387): a solid band of `col` round the outline, dark outside.
static func ward_rim(col: Color) -> ShaderMaterial:
	var key := "ward_rim" + col.to_html()
	if _mats.has(key):
		return _mats[key]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(0.72, 0.88, 1.0, 1.0);
void fragment() {
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float band = smoothstep(0.4, 0.52, f);
	float ink = smoothstep(0.86, 0.94, f);
	float shine = 1.0 - smoothstep(0.0, 0.07, abs(f - 0.6));
	ALBEDO = mix(mix(col.rgb, vec3(1.0), shine * 0.6), vec3(0.04, 0.06, 0.14), ink);
	ALPHA = band * 0.9;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", col)
	m.render_priority = 2
	_mats[key] = m
	return m

static var _shader: Shader
static var _signs := {}
static var _mats := {}


## The floor sign for an elite's move ("" = the plain purple pool; "fury_hot" = raging).
static func sign_mat(move: String) -> ShaderMaterial:
	if _signs.has(move):
		return _signs[move]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 pool : source_color = vec3(0.7, 0.3, 1.0);
uniform int kind = 0;
uniform float hot = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// the purple pool every elite stands in
	float g = 1.0 - smoothstep(0.0, 0.72, r);
	float s = 0.0;   // the sign
	if (kind == 1) {
		// cracks running out from its feet, and a ring broken in two
		float n = TAU / 5.0;
		float aa = mod(a + 0.22 * sin(r * 9.0 + floor((a + PI) / n) * 2.3), n) - n * 0.5;
		s = (1.0 - smoothstep(0.012, 0.045, abs(aa) * r)) * smoothstep(0.16, 0.26, r) * (1.0 - smoothstep(0.62, 0.74, r));
		float ring = 1.0 - smoothstep(0.025, 0.05, abs(r - 0.84));
		s = max(s, ring * smoothstep(0.16, 0.26, abs(sin(a))));
	} else if (kind == 2) {
		// six spikes pointing out, the way its darts will fly
		float n = TAU / 6.0;
		float aa = mod(a + n * 0.5, n) - n * 0.5;
		float w = 0.11 * (0.95 - r) / 0.42;
		s = (1.0 - smoothstep(w - 0.012, w + 0.012, abs(aa) * r)) * step(0.53, r) * step(r, 0.95);
		s = max(s, 1.0 - smoothstep(0.02, 0.04, abs(r - 0.5)));
	} else if (kind == 3) {
		// a ring of flames, licking faster once it rages
		float t = TIME * (2.5 + hot * 4.0);
		float lick = 0.5 + 0.5 * sin(a * 7.0 + t) * sin(a * 3.0 - t * 0.7);
		float outer = 0.62 + (0.2 + 0.12 * hot) * lick;
		s = smoothstep(0.44, 0.52, r) * (1.0 - smoothstep(outer - 0.08, outer, r)) * (0.55 + 0.45 * hot);
	} else if (kind == 4) {
		// four crosses going slowly round
		float n = TAU / 4.0;
		float aa = mod(a + TIME * 0.5 + n * 0.5, n) - n * 0.5;
		vec2 c = vec2(r * cos(aa) - 0.72, r * sin(aa));
		float plus = min(max(abs(c.x) - 0.15, abs(c.y) - 0.05), max(abs(c.x) - 0.05, abs(c.y) - 0.15));
		s = 1.0 - smoothstep(-0.01, 0.012, plus);
		s = max(s, (1.0 - smoothstep(0.015, 0.035, abs(r - 0.46))) * 0.8);
	} else if (kind == 5) {
		// two rings with rune marks between them
		float n = TAU / 8.0;
		float aa = mod(a - TIME * 0.3 + n * 0.5, n) - n * 0.5;
		vec2 c = vec2(r * cos(aa) - 0.75, r * sin(aa));
		s = 1.0 - smoothstep(-0.01, 0.012, abs(c.x) + abs(c.y) * 0.6 - 0.07);
		s = max(s, 1.0 - smoothstep(0.015, 0.03, abs(r - 0.62)));
		s = max(s, 1.0 - smoothstep(0.015, 0.03, abs(r - 0.9)));
	}
	// v436 (re-review of v428, fix 8): every elite stands in a solid ring of its colour with
	// a dark line round it, so it reads on any floor even before you know the sign
	// (blind check: thinner, lighter and drawn under the hero's own ring, or a crowd of
	// elites hid the hero)
	float ring = 1.0 - smoothstep(0.018, 0.034, abs(r - 0.8));
	float inkr = (1.0 - smoothstep(0.008, 0.02, abs(r - 0.84))) * (1.0 - ring);
	vec3 c = mix(pool, mix(col.rgb, vec3(1.0), 0.25 * s), smoothstep(0.0, 0.3, s));
	c = mix(c, col.rgb, ring);
	ALBEDO = mix(c, vec3(0.05, 0.02, 0.06), inkr);
	ALPHA = max(max(g * g * 0.5, s * 0.9), max(ring * 0.75, inkr * 0.6));
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = -3   # (v436: under the hero's ring and every other floor mark)
	var key := "fury" if move == "fury_hot" else move
	m.set_shader_parameter("pool", POOL)
	m.set_shader_parameter("kind", KIND.get(key, 0))
	m.set_shader_parameter("col", Enemy.ELITE_MOVES[key].col if KIND.has(key) else POOL)
	if key == "burst":
		# v477 (review of 469, fix 8): the Burst's spikes show where its darts will fly, so
		# they wear the danger pink (gold read as a pickup or as the hero's own slam).
		m.set_shader_parameter("col", ShotLook.danger_col())
	m.set_shader_parameter("hot", 1.0 if move == "fury_hot" else 0.0)
	_signs[move] = m
	return m


static func _m(key: String) -> Material:
	if not _mats.has(key):
		match key:
			"crack": _mats[key] = U.unlit(Color(1.0, 0.92, 0.22))   # (v447: bright yellow; lime became the hero's own colour in v442)
			"crack_hot": _mats[key] = U.unlit(Color(1.0, 1.0, 0.85))
			"crack_ink": _mats[key] = U.unlit(Color(0.42, 0.2, 0.04))   # (v470: burnt amber, not near-black: a black lip read as a hole in the model)   # (v439: the crack's dark lips, so it reads as a crack, not a lime smear)
			"keg": _mats[key] = U.mat(Color(0.42, 0.22, 0.1), 0.85)
			"keg_band": _mats[key] = U.mat(Color(0.16, 0.12, 0.1), 0.5, 0.4)
			"fuse": _mats[key] = U.unlit(Color(1.0, 0.95, 0.6))
			"twin_eye": _mats[key] = U.unlit(Color(1.0, 0.92, 0.22))
			"spike": _mats[key] = U.mat(Color(0.96, 0.93, 0.86), 0.5, 0.2)   # (v414: bone white, gold was the Knight's)
			"spike_root": _mats[key] = U.mat(Color(0.5, 0.3, 0.12), 0.7)
			"horn": _mats[key] = U.mat(Color(0.3, 0.07, 0.05), 0.5)
			"horn_tip": _mats[key] = U.mat(Color(1.0, 0.16, 0.2), 0.4, 1.2)
			"flame": _mats[key] = U.unlit(Color(1.0, 0.42, 0.1))
			"flame_hot": _mats[key] = U.unlit(Color(1.0, 0.85, 0.35))
			# (v508, review of 499 fix 9: the Fury's own crimson fire; orange was the Burst's)
			"fury_flame": _mats[key] = U.unlit(Color(1.0, 0.13, 0.16))
			"fury_flame_hot": _mats[key] = U.unlit(Color(1.0, 0.62, 0.6))
			"halo": _mats[key] = U.unlit(Color(0.2, 1.0, 0.82))   # (v414: rose; green melted into the Barbarian. v464: healing aqua; pink is danger now, lime the hero)
			"halo_hot": _mats[key] = U.unlit(Color(0.86, 1.0, 0.97))
			"twin": _mats[key] = U.mat(Color(0.64, 0.6, 0.5), 0.85)   # (v559, review of 552 fix 5: plain old bone, unlit; from above its pale yellow skull read as a coin. v508: yellow)
			"twin_dark": _mats[key] = U.mat(Color(0.08, 0.04, 0.1), 0.8)
			"pole": _mats[key] = U.mat(Color(0.35, 0.24, 0.14), 0.8)
			"ward_plate": _mats[key] = U.mat(Color(0.25, 0.55, 1.0), 0.3, 0.5)
			"ward_edge": _mats[key] = U.mat(Color(0.85, 0.95, 1.0), 0.3, 1.2)
	return _mats[key]


## A place for parts on one of the skeleton's bones, or (a spider, a bat: no such bone) a
## holder on the elite itself at about that height.
static func _spot(e: Enemy, skel: Skeleton3D, bone: String, height: float) -> Node3D:
	var att: Node3D = FoeBodies._on(skel, bone) if skel else null
	if att == null:
		att = Node3D.new()
		e.add_child(att)
		att.position.y = height
		att.scale = Vector3.ONE * 1.2
	return att


static func _keep(root: Node3D) -> void:
	for c in root.get_children():
		c.set_meta("fx", true)   # (the hit flash and overlays leave the pieces alone)
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Version 424 (re-review of v420, fix 5, "elites marked over the head"): every elite but
## the Mender (its green standard does this) wears a floating crown in its kind's colour,
## high over its head and its hat, with a dark rim, turning slowly: the one mark that says
## "elite, and which kind" from anywhere in the room, long after the name tag has gone.
## Returns the crown; its height over the elite's feet is kept in meta "base_y".
static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


static var _crown_meshes := {}


## A crown: a band `r` wide and `low` tall with five points rising to `high`, as one closed
## shape (an outer and an inner wall joined along the zigzag top and the bottom rim).
static func _crown_mesh(r: float, low: float, high: float, base := 0.0, closed := false) -> ArrayMesh:
	var k := "%.2f_%.2f_%.2f_%.2f_%s" % [r, low, high, base, closed]
	if _crown_meshes.has(k):
		return _crown_meshes[k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	var inner := r * 0.8
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var h0 := base + (high if i % 2 == 0 else low)
		var h1 := base + (high if (i + 1) % 2 == 0 else low)
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var ob0 := d0 * r + Vector3(0, base, 0)
		var ob1 := d1 * r + Vector3(0, base, 0)
		var ot0 := d0 * r + Vector3(0, h0, 0)
		var ot1 := d1 * r + Vector3(0, h1, 0)
		var ib0 := d0 * inner + Vector3(0, base, 0)
		var ib1 := d1 * inner + Vector3(0, base, 0)
		var it0 := d0 * inner + Vector3(0, h0, 0)
		var it1 := d1 * inner + Vector3(0, h1, 0)
		for q: Array in [[ob0, ob1, ot1, ot0], [ib1, ib0, it0, it1], [ot0, ot1, it1, it0], [ib0, ib1, ob1, ob0]]:
			st.add_vertex(q[0]); st.add_vertex(q[1]); st.add_vertex(q[2])
			st.add_vertex(q[0]); st.add_vertex(q[2]); st.add_vertex(q[3])
	st.generate_normals()
	var m := st.commit()
	_crown_meshes[k] = m
	return m


## Version 439: how high the elite's tallest piece (hat, helmet, horns) reaches over its feet.
static func top_of(e: Enemy) -> float:
	var top := e.center_height * 2.0
	var high := top
	for mi in (e.visual.find_children("*", "MeshInstance3D", true, false) if e.is_inside_tree() else []):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var box := m.global_transform * m.get_aabb()
		if box.size.length() < 12.0:
			high = maxf(high, box.end.y - e.global_position.y)
	return minf(high, top + 1.1)


## (no longer worn since v439: the critics read it as a separate thing floating under the top
## bar and piling on the hero; each kind's own body part says it instead)
static func crown(e: Enemy, move: String) -> Node3D:
	var col: Color = Enemy.ELITE_MOVES[move].col if Enemy.ELITE_MOVES.has(move) else POOL
	var top := e.center_height * 2.0
	var high := top
	for mi in (e.visual.find_children("*", "MeshInstance3D", true, false) if e.is_inside_tree() else []):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or m.has_meta("fx"):
			continue
		var box := m.global_transform * m.get_aabb()
		if box.size.length() < 12.0:
			high = maxf(high, box.end.y - e.global_position.y)
	top = minf(high, top + 0.9)
	var c := Node3D.new()
	e.add_child(c)
	c.position.y = top + 0.4
	c.set_meta("base_y", top + 0.4)
	c.rotation.x = -0.5   # leaned toward the camera (see Enemy._elite_tick)
	var key := "crown_" + move
	# (plain flat colour with no vertex colour; one zigzag band, a real crown's outline, with
	# a dark shell just behind it as its ink edge)
	if not _mats.has(key):
		_mats[key] = _flat(col.lerp(Color.WHITE, 0.15))
	if not _mats.has("crown_ink"):
		var inkm := _flat(Color(0.05, 0.02, 0.08))
		inkm.cull_mode = BaseMaterial3D.CULL_FRONT
		_mats["crown_ink"] = inkm
	var band := MeshInstance3D.new()
	band.mesh = _crown_mesh(0.4, 0.2, 0.56)
	band.material_override = _mats[key]
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(band)
	var shell := MeshInstance3D.new()
	shell.mesh = _crown_mesh(0.47, 0.25, 0.66, -0.05, true)
	shell.material_override = _mats["crown_ink"]
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(shell)
	_keep(c)
	c.scale = Vector3.ONE * 1.0
	return c


## Puts `move`'s pieces on elite `e`. Returns the ones the elite moves itself:
## "flames" (Fury: shown once it rages) and "halo" (Mender: bobs).
static func dress(e: Enemy, move: String) -> Dictionary:
	var out := {}
	if not KIND.has(move) or e.visual == null:
		return out
	var skel: Skeleton3D = Art._find_skeleton(e.visual._model) if e.visual._model else null
	var top := e.center_height * 2.0
	match move:
		"split":
			# A jagged crack from brow to nape, standing a little proud of the skull (and of
			# most hats), with two short branches.
			var h := _spot(e, skel, "head", top - 0.6)
			var pts: Array[Vector3] = []
			for i in 9:
				var t := -1.25 + 2.5 * i / 8.0   # brow (-z) over the top to the nape
				pts.append(Vector3((0.05 if i % 2 == 0 else -0.05) * (1.0 if i > 0 and i < 8 else 0.0), 0.5 + 0.62 * cos(t), 0.62 * sin(t)))   # (v439: a gentler zigzag)
			pts.append(pts[3] + Vector3(0.3, -0.12, 0.05))
			pts.append(pts[5] + Vector3(-0.3, -0.14, 0.0))
			var pairs := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 8], [3, 9], [5, 10]]
			for pr: Array in pairs:
				var a: Vector3 = pts[pr[0]]
				var b: Vector3 = pts[pr[1]]
				var d := b - a
				var mid := (a + b) * 0.5
				var along := d.normalized()
				var side := along.cross((mid - Vector3(0, 0.5, 0)).normalized()).normalized()
				var bs := Basis(side, along, side.cross(along).normalized())
				# Version 439 (12-critic review fix 7): dark lips either side of a glowing core,
				# so it reads as a skull split open (the flat lime band read as a paint smear).
				for k in 3:
					# (v466 made it a fat split; the review of 469 saw its dark lips as a black hole
					# over helmets. v470: a bright crack with a thin amber lip, the twin head does the reading)
					var seg := U.box(h, Vector3([0.25, 0.2, 0.09][k], d.length() + 0.05, [0.08, 0.13, 0.16][k]), _m(["crack_ink", "crack", "crack_hot"][k]))
					seg.transform = Transform3D(bs, mid)
			FeatHeads.bake(h, "elite split")
			_keep(h)
			# Version 395 (visual review of v388, fix 8): its twin already growing out of its
			# shoulder, a second skull half its size with a glowing seam between them: the
			# Splitter reads as "two in one" without its name tag.
			var tw := _spot(e, skel, "chest", top * 0.6)
			# (v439: a bigger twin, 0.36 before, with eyes burning (yellow from v447), so it reads as a second head)
			# Version 508 (review of 499, fix 9): a smaller twin in the Splitter's yellow bone (the
			# big white egg read as a puff of smoke over the hero), and its body split down the
			# front by a glowing seam, so the whole skeleton reads as "about to come apart".
			var sk := U.sphere(tw, 0.36, _m("twin"), Vector3(0.58, 0.52, 0.02))
			sk.scale = Vector3(1.0, 0.95, 1.05)
			U.box(tw, Vector3(0.22, 0.14, 0.2), _m("twin"), Vector3(0.56, 0.26, 0.12))   # its jaw
			# (v559: a crack over the top of its skull too, the part the camera sees)
			U.box(tw, Vector3(0.07, 0.05, 0.56), _m("crack_ink"), Vector3(0.58, 0.85, 0.02))
			U.box(tw, Vector3(0.035, 0.07, 0.5), _m("crack_hot"), Vector3(0.58, 0.86, 0.02))
			for side: float in [-1.0, 1.0]:
				U.sphere(tw, 0.1, _m("twin_dark"), Vector3(0.56 + side * 0.13, 0.54, 0.26))
				U.sphere(tw, 0.06, _m("twin_eye"), Vector3(0.56 + side * 0.13, 0.54, 0.33))
			U.box(tw, Vector3(0.2, 1.15, 0.12), _m("crack_ink"), Vector3(0.0, -0.05, 0.33))
			U.box(tw, Vector3(0.12, 1.2, 0.14), _m("crack"), Vector3(0.0, -0.05, 0.35))
			U.box(tw, Vector3(0.05, 1.22, 0.16), _m("crack_hot"), Vector3(0.0, -0.05, 0.36))
			var seam := U.box(tw, Vector3(0.07, 0.5, 0.36), _m("crack"), Vector3(0.27, 0.36, 0.0))
			seam.rotation.z = 0.25
			var seam2 := U.box(tw, Vector3(0.03, 0.44, 0.38), _m("crack_hot"), Vector3(0.27, 0.36, 0.0))
			seam2.rotation.z = 0.25
			FeatHeads.bake(tw, "elite split twin")
			_keep(tw)
		"burst":
			# A collar of bone spikes, wider than any skull, pointing out and a little up.
			var c := _spot(e, skel, "chest", top * 0.6)
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				var dir := Vector3(sin(a), 0.45, cos(a)).normalized()
				var from := Vector3(sin(a) * 0.38, 0.2, cos(a) * 0.38)
				OutfitShapes._ray(c, 0.15, 0.8, _m("spike"), from, dir)   # (v414: longer still, a ring of spikes seen from above)
				OutfitShapes._ray(c, 0.08, 0.3, _m("flame"), from + dir * 0.6, dir)   # (burning tips: they are about to fly)
				U.sphere(c, 0.13, _m("spike_root"), from)
			# Version 439 (12-critic review fix 7): a powder keg strapped to its back with a
			# lit fuse: "this one goes off" from anywhere in the room.
			# Version 466 (review of 456, fix 7): bigger and up over its shoulders, so from the
			# play camera it is a big round keg with glowing hoops (on its back it was hidden).
			var kp := Vector3(0, 0.5, -0.36)
			var tilt := 0.6
			var up := Vector3(0, cos(tilt), -sin(tilt))
			var keg := U.cylinder(c, 0.46, 0.8, _m("keg"), kp)
			keg.rotation.x = -tilt
			for y: float in [-0.26, 0.0, 0.26]:
				var band := U.cylinder(c, 0.49, 0.07, _m("flame") if y == 0.0 else _m("keg_band"), kp + up * y)
				band.rotation.x = -tilt
			U.cylinder(c, 0.04, 0.36, _m("keg_band"), kp + up * 0.56)
			U.sphere(c, 0.13, _m("fuse"), kp + up * 0.76)
			U.sphere(c, 0.24, _m("flame"), kp + up * 0.8)
			FeatHeads.bake(c, "elite burst")
			_keep(c)
		"fury":
			# Two great horns out of the sides of its skull, dark at the root, burning at the
			# tip; and a mane of flames on its shoulders for when it rages.
			var h := _spot(e, skel, "head", top - 0.6)
			for side: float in [-1.0, 1.0]:
				var dir := Vector3(side * 0.8, 0.6, -0.1).normalized()
				var from := Vector3(side * 0.36, 0.55, 0.0)
				# (v439: a third bigger again, the tips on fire: horns you know it by from above)
				OutfitShapes._ray(h, 0.28, 0.86, _m("horn"), from, dir, 0.15)
				var tipd := (dir + Vector3(0, 0.7, 0)).normalized()
				OutfitShapes._ray(h, 0.15, 0.62, _m("horn_tip"), from + dir * 0.86, tipd)
				OutfitShapes._ray(h, 0.17, 0.6, _m("fury_flame"), from + dir * 0.86 + tipd * 0.45, Vector3(0, 1, 0))
				OutfitShapes._ray(h, 0.08, 0.42, _m("fury_flame_hot"), from + dir * 0.86 + tipd * 0.47, Vector3(0, 1, 0))
			FeatHeads.bake(h, "elite fury horns")
			_keep(h)
			var c := _spot(e, skel, "chest", top * 0.6)
			var flames := Node3D.new()
			c.add_child(flames)
			for i in 7:
				var a := TAU * (i + 0.5) / 7.0
				var from := Vector3(sin(a) * 0.5, 0.12, cos(a) * 0.42)
				var dir := Vector3(sin(a) * 0.35, 1.0, cos(a) * 0.35).normalized()
				OutfitShapes._ray(flames, 0.17, 0.7 if i % 2 == 0 else 0.52, _m("fury_flame"), from, dir)
				OutfitShapes._ray(flames, 0.09, 0.45 if i % 2 == 0 else 0.34, _m("fury_flame_hot"), from + Vector3(0, 0.02, 0), dir)
			FeatHeads.bake(flames, "elite fury flames")
			_keep(flames)
			flames.set_meta("fx", true)
			# (v414: always burning, a crown of fire to know it by; its rage adds the red edge)
			flames.visible = true
			out["flames"] = flames
		"mender":
			# A halo floating over its head (over the tallest hat), a small cross at its heart.
			var halo := Node3D.new()
			e.add_child(halo)
			# (v387: just over the top of whatever it wears: a skeleton mage's tall hat too)
			var high := top
			for mi in (e.visual.find_children("*", "MeshInstance3D", true, false) if e.is_inside_tree() else []):
				var m := mi as MeshInstance3D
				if m.mesh == null or not m.is_visible_in_tree():
					continue
				var box := m.global_transform * m.get_aabb()
				high = maxf(high, box.end.y - e.global_position.y)
			top = minf(high, top + 0.9)
			halo.position.y = top + HALO_Y
			halo.set_meta("base_y", top + HALO_Y)   # (its bob in enemy.gd keeps to this)
			# Version 395 (visual review of v388, fix 8): "a green ring and a word". The ring is
			# gone: it carries a healer's standard, a tall pole on its back with a big green
			# cross over its head, made of bars both ways so it reads as a cross from above
			# and from any side.
			halo.position.z = -0.32
			U.cylinder(halo, 0.045, 1.5, _m("pole"), Vector3(0, -1.2, 0))
			var cx := Vector3(0, 0.5, 0)
			halo.scale = Vector3.ONE * 1.35   # (v414: a bigger standard, read from the play camera)
			U.box(halo, Vector3(0.2, 0.74, 0.2), _m("halo"), cx)
			U.box(halo, Vector3(0.74, 0.2, 0.2), _m("halo"), cx)
			U.box(halo, Vector3(0.2, 0.2, 0.74), _m("halo"), cx)
			U.box(halo, Vector3(0.1, 0.78, 0.1), _m("halo_hot"), cx)
			U.box(halo, Vector3(0.78, 0.1, 0.1), _m("halo_hot"), cx)
			U.box(halo, Vector3(0.1, 0.1, 0.78), _m("halo_hot"), cx)
			FeatHeads.bake(halo, "elite mender standard")
			_keep(halo)
			out["halo"] = halo
		"ward":
			# Version 395 (fix 8): three blue shield plates circling it at chest height, so the
			# Warded elite is known by its guard, with or without the faint bubble.
			var spin := FoeBodies.Spin.new()
			spin.speed = 1.5
			e.add_child(spin)
			spin.position.y = e.center_height * 1.05
			var rr := maxf(0.85, e.radius * 1.55) * 1.08   # (just outside the bubble's edge)
			for i in 3:
				var ang := TAU * i / 3.0
				var plate := Node3D.new()
				spin.add_child(plate)
				plate.position = Vector3(sin(ang) * rr, 0, cos(ang) * rr)
				plate.rotation.y = ang
				var body := U.sphere(plate, 0.38, _m("ward_plate"))
				body.scale = Vector3(1.0, 1.25, 0.25)
				var edge := U.sphere(plate, 0.43, _m("ward_edge"), Vector3(0, 0, -0.03))
				edge.scale = Vector3(1.0, 1.25, 0.1)
				U.sphere(plate, 0.11, _m("ward_edge"), Vector3(0, 0.02, 0.09))
				plate.rotation.x = -0.5   # (leaning back, so the camera above sees their faces)
				_keep(plate)
			spin.visible = false   # (up with the bubble, once it is out of the floor: enemy.gd)
			out["plates"] = spin
	return out
