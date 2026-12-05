class_name LegendEmperor
extends RefCounted
## Version 316 (Legend Vault, legends.gd): The Bone Emperor, the dearest look in the crypt
## (1,000,000 coins). A grand set: legend_grand.gd puts it on the hero.
##   The spine cape: an emperor's spine hanging down the back from a gilded skull at the nape,
##     twelve vertebrae with gold rings between them and gold-tipped spines, and seven pairs
##     of ribs fanning out to each side, longer towards the hem, ending in gold claws. It
##     sways, blows back as the hero runs and, in a run, streams out behind (legend_grand.gd).
##   Golden bone armour: on each shoulder a pauldron of three overlapping bone plates edged in
##     gold, with three bone spikes rising from it.
##   The crown of skulls (HeroStyle._extra "emperor_crown"): a cap of imperial purple velvet
##     crossed by two gold arches with a gold skull on top, and a gold band round it set with
##     five little skulls whose eyes burn amber, gold spikes between them.
##   The bone throne: on the title screen (and on the vault's pedestal) a throne of bones
##     stands behind the hero: a fan of long bones topped with skulls, a velvet back, skull
##     armrests and a gold-trimmed step.
##   Version 329: the spine now lies on a cape of imperial purple velvet edged in gold, with
##     an ermine collar (white fur, black tails) across the shoulders, so from the run camera
##     the set reads as an emperor's cape, not a bare ribcage; the gold shines brighter; and a
##     dash raises a row of gold-tipped bone spikes out of the floor behind the hero
##     (LegendGrand._bone_spikes).
## Its solid parts are marked in the stencil as the hero's own body (see
## CharacterVisual._with_xray), so in a run the hero's see-through silhouette is not drawn
## over them.

const LEN := 1.1   # the spine cape's length (the Starfall Mantle's)

static var _bone: StandardMaterial3D
static var _gold: StandardMaterial3D
static var _dark: StandardMaterial3D
static var _velvet: StandardMaterial3D
static var _eye: StandardMaterial3D
static var _stone: StandardMaterial3D


static func _mats() -> void:
	if _bone:
		return
	_bone = _hero_mat(Color(0.93, 0.83, 0.63), 0.55, 0.0)   # (v583: warm enough that the Knight's blued-steel paint leaves it bone)
	_bone.rim_enabled = true
	_bone.rim = 0.3
	_bone.rim_tint = 0.4
	_gold = _hero_mat(Color(1.0, 0.77, 0.3), 0.28, 0.85)
	_gold.emission_enabled = true
	_gold.emission = Color(1.0, 0.62, 0.18)
	_gold.emission_energy_multiplier = 0.45   # (version 329: it read as tan from above)
	_gold.cull_mode = BaseMaterial3D.CULL_DISABLED   # (the open crown band is seen from inside)
	_dark = _hero_mat(Color(0.07, 0.04, 0.03), 0.85, 0.0)
	# (Version 388, review of v383 fix 9: crimson, was purple like the Starfall Mantle's, so the
	# two dearest looks no longer read alike on a card: gold, bone and blood red here.)
	_velvet = _hero_mat(Color(0.42, 0.04, 0.07), 1.0, 0.0)
	_velvet.cull_mode = BaseMaterial3D.CULL_DISABLED
	_eye = _hero_mat(Color(1.0, 0.62, 0.16), 1.0, 0.0)
	_eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stone = StandardMaterial3D.new()
	_stone.albedo_color = Color(0.17, 0.13, 0.16)
	_stone.roughness = 0.9


static func bone_mat() -> StandardMaterial3D:
	_mats()
	return _bone


static func gold_mat() -> StandardMaterial3D:
	_mats()
	return _gold


static func dark_mat() -> StandardMaterial3D:
	_mats()
	return _dark


## Marked in the stencil as the hero's own body (the x-ray mark's value).
static func _hero_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	m.stencil_reference = 3   # (v543: 3 = the hero seen; the hidden figure is 2)
	return m


## No outline, rim light or hit flash over these (CharacterVisual._collect_meshes).
static func _fx(n: Node) -> void:
	if n is MeshInstance3D:
		n.set_meta("fx", true)
	for c in n.get_children():
		_fx(c)


# ---------------------------------------------------------------- shapes

## A little skull facing +Z, `size` across (about), its eyes burning amber when `glow`.
## Version 568 (12-critic review of 567: "the Bone Emperor is the cheapest-looking look in the
## game"): a real carved skull (the KayKit skeleton's own head and jaw, its brow, cheekbones
## and teeth), not a ball with dots, in the given material, its sockets dark or burning.
static var _skull_meshes: Array = []

static func _skull_parts() -> Array:
	if _skull_meshes.is_empty():
		var sc: PackedScene = Art.get_model("Skeleton_Minion")
		if sc:
			var r := sc.instantiate()
			for want in ["Head", "Jaw", "Eyes"]:
				for m in r.find_children("*", "MeshInstance3D", true, false):
					if str(m.name).ends_with(want):
						_skull_meshes.append((m as MeshInstance3D).mesh)
						break
			r.free()
	return _skull_meshes


static func skull(parent: Node3D, size: float, pos: Vector3, glow := true, mat: Material = null, with_jaw := true) -> Node3D:
	_mats()
	var s := Node3D.new()
	s.position = pos
	s.scale = Vector3.ONE * size
	parent.add_child(s)
	var m: Material = mat if mat else _bone
	var parts := _skull_parts()
	if parts.size() == 3:
		var k := Node3D.new()
		k.scale = Vector3.ONE / 0.87   # the KayKit head is 0.87 across
		k.position = Vector3(0, -1.66 / 0.87, 0)
		s.add_child(k)
		for i in 3:
			if i == 1 and not with_jaw:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = parts[i]
			mi.material_override = m if i < 2 else (_eye if glow else _dark)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			k.add_child(mi)
			if i == 2:
				mi.set_meta("fx", true)
		return s
	var head := U.sphere(s, 0.5, m, Vector3(0, 0.1, 0))
	head.scale = Vector3(1.0, 0.92, 1.05)
	var jaw := U.sphere(s, 0.3, m, Vector3(0, -0.26, 0.14))
	jaw.scale = Vector3(1.15, 0.7, 1.0)
	for sd in [-1.0, 1.0]:
		U.sphere(s, 0.15, _dark, Vector3(0.19 * sd, 0.0, 0.4))
		if glow:
			var e := U.sphere(s, 0.085, _eye, Vector3(0.19 * sd, 0.0, 0.47))
			e.set_meta("fx", true)
	return s


## A long bone from `a` to `b` (in `parent`'s space), `r` thick, with knobs at both ends.
static func long_bone(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material = null) -> Node3D:
	_mats()
	var m: Material = mat if mat else _bone
	var n := Node3D.new()
	parent.add_child(n)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD) if absf(y.dot(Vector3.FORWARD)) < 0.9 else y.cross(Vector3.RIGHT)
	x = x.normalized()
	n.transform = Transform3D(Basis(x, y, x.cross(y)), a)
	var length := a.distance_to(b)
	U.cylinder(n, r, length, m, Vector3.ZERO)
	for end in [0.0, length]:
		for sd in [-1.0, 1.0]:
			U.sphere(n, r * 1.35, m, Vector3(r * 0.75 * sd, end, 0))
	return n


## A tube along `pts` with radius `rad[i]` at each point, gold where `gold[i]` is 1 (the
## vertex colour's red), into `st`. UV.y is how far down the cape a point hangs (0 at the top,
## 1 at the hem): the cape's shader sways and blows the lower end.
static func _tube(st: SurfaceTool, pts: Array, rad: Array, gold: Array, sides := 7) -> void:
	var n := pts.size()
	var rings := []
	for i in n:
		var p: Vector3 = pts[i]
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var a := t.cross(Vector3.FORWARD) if absf(t.dot(Vector3.FORWARD)) < 0.9 else t.cross(Vector3.RIGHT)
		a = a.normalized()
		var b := t.cross(a).normalized()
		var ring := []
		for k in sides:
			var ang := TAU * k / sides
			var nrm := a * cos(ang) + b * sin(ang)
			ring.append([p + nrm * float(rad[i]), nrm])
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			# (front faces turn clockwise as seen from outside)
			var quad := [[i, k], [i + 1, k], [i + 1, k2], [i, k2]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for q: int in tri:
					var ri: int = quad[q][0]
					var v: Array = rings[ri][quad[q][1]]
					st.set_color(Color(float(gold[ri]), 0.0, 0.0))
					st.set_normal(v[1])
					st.set_uv(Vector2(0.0, clampf(-(v[0] as Vector3).y / LEN, 0.0, 1.0)))
					st.add_vertex(v[0])


## The cape's surface: how far out (+Z) it lies at `u` across (0..1) and `v` down (0..1).
static func _surf_z(u: float, v: float) -> float:
	var wrap := 1.0 - pow(2.0 * u - 1.0, 2.0)
	return 0.11 * wrap * (1.0 - v * 0.5) + 0.3 * v * v


static func _width(v: float) -> float:
	return lerpf(0.66, 1.75, pow(v, 1.2))


static var _cape: Mesh

## The spine cape, in the mantle's space (legend_grand.gd: the top in the middle at the origin,
## hanging down -Y, the outside towards +Z).
static func cape_mesh() -> Mesh:
	if _cape:
		return _cape
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_velvet_cloth(st)
	# The spine: twelve vertebrae, smaller towards the tail, gold rings between them, and a
	# spine standing out from each, gold at the tip.
	for j in 12:
		var k := j / 11.0
		var v0 := 0.03 + j * 0.081
		var r := lerpf(0.078, 0.04, k)
		var at := func(v: float) -> Vector3: return Vector3(0, -LEN * v, _surf_z(0.5, v) + 0.06)
		_tube(st, [at.call(v0 - 0.004), at.call(v0 + 0.008), at.call(v0 + 0.046), at.call(v0 + 0.058)],
			[r * 0.55, r, r, r * 0.55], [0.0, 0.0, 0.0, 0.0])
		_tube(st, [at.call(v0 + 0.056), at.call(v0 + 0.07), at.call(v0 + 0.082)], [r * 0.6, r * 0.72, r * 0.6], [1.0, 1.0, 1.0], 6)
		var base: Vector3 = at.call(v0 + 0.027)
		_tube(st, [base + Vector3(0, 0, r * 0.5), base + Vector3(0, -0.02, r + 0.05), base + Vector3(0, -0.05, r + 0.11)],
			[0.032, 0.022, 0.003], [0.0, 0.3, 1.0], 5)
	# The ribs: seven pairs, longer towards the hem, curving down at their ends into gold claws.
	for i in 7:
		var v := 0.08 + i * 0.125
		var half := _width(v + 0.04) * 0.5 * 0.95
		for sd in [-1.0, 1.0]:
			var pts := []
			var rad := []
			var gold := []
			for s in 9:
				var t := s / 8.0
				var u: float = 0.5 + sd * 0.5 * 0.95 * t
				var vv := v - 0.015 * t + 0.08 * t * t
				pts.append(Vector3(sd * half * t, -LEN * vv, _surf_z(u, vv) + 0.04))
				rad.append(lerpf(0.046, 0.026, t))
				gold.append(smoothstep(0.72, 0.86, t))
			var last: Vector3 = pts[-1]
			pts.append(last + Vector3(sd * 0.02, -0.08, 0.01))
			rad.append(0.002)
			gold.append(1.0)
			_tube(st, pts, rad, gold)
	_cape = st.commit()
	return _cape


## Version 329: the velvet under the spine and ribs, the width of the Starfall Mantle and a
## little behind the bones, its hem cut into seven shallow points. Vertex colour green marks
## it as cloth for the shader (blue: how far down its own rows a point is, 1 at the hem), UV.x
## runs across it.
static func _velvet_cloth(st: SurfaceTool) -> void:
	var cols := 21
	var rows := 14
	var pts := []
	for r in rows + 1:
		var row := []
		for c in cols + 1:
			var u := float(c) / cols
			var hem := 1.0 - 0.07 * absf(sin((u - 0.5) * PI * 7.0))
			var v := float(r) / rows * hem
			var p := Vector3((u - 0.5) * _width(v), -LEN * v, _surf_z(u, v) - 0.012)
			row.append([p, Vector2(u, v), float(r) / rows])
		pts.append(row)
	for r in rows:
		for c in cols:
			var a: Array = pts[r][c]
			var b: Array = pts[r][c + 1]
			var d: Array = pts[r + 1][c]
			var e: Array = pts[r + 1][c + 1]
			for tri in [[a, d, b], [b, d, e]]:
				var n: Vector3 = ((tri[1][0] - tri[0][0]) as Vector3).cross(tri[2][0] - tri[0][0]).normalized()
				for q: Array in tri:
					st.set_color(Color(0.0, 1.0, float(q[2]), 1.0))
					st.set_normal(n)
					st.set_uv(q[1])
					st.add_vertex(q[0])


static var _cape_shader: Shader

## The cape's bone and gold (gold where the vertex colour's red is 1), swaying and blowing
## back like the Starfall Mantle (same uniforms: legend_grand.gd drives them).
static func cape_material() -> ShaderMaterial:
	if _cape_shader == null:
		_cape_shader = Shader.new()
		_cape_shader.code = """
shader_type spatial;
render_mode cull_disabled;
stencil_mode write, compare_always, 2;
uniform float blow = 0.0;
uniform float reach = 0.34;
uniform float rise = 0.14;
void vertex() {
	float k = UV.y;
	float ripple = sin(TIME * 3.0 - UV.y * 5.0 + VERTEX.x * 2.0) * (0.02 + blow * 0.04);
	VERTEX.z += ripple * k * k + blow * reach * pow(k, 1.4);
	VERTEX.y += blow * rise * k * k;
}
void fragment() {
	float g = COLOR.r;
	vec3 au = vec3(1.0, 0.76, 0.3);
	vec3 alb = mix(vec3(0.92, 0.87, 0.75), au, g);
	float met = 0.85 * g;
	float rough = mix(0.55, 0.28, g);
	vec3 emi = au * g * 0.45;
	if (COLOR.g > 0.5) {
		// The velvet: deep imperial purple, lighter where it turns away (a velvet sheen).
		float u = UV.x;
		float v = UV.y;
		float facing = abs(dot(NORMAL, VIEW));
		alb = mix(vec3(0.19, 0.035, 0.32), vec3(0.46, 0.13, 0.66), pow(1.0 - facing, 2.0));
		met = 0.0;
		rough = 0.95;
		emi = vec3(0.0);
		// A gold border down the sides and round the hem, and a gold band under the collar.
		float side = min(u, 1.0 - u);
		float trim = max(smoothstep(0.045, 0.032, side), smoothstep(0.94, 0.955, COLOR.b));
		trim = max(trim, smoothstep(0.004, 0.0, abs(v - 0.1) - 0.012));
		// Ermine across the shoulders: white fur with rows of little black tails.
		float erm = 1.0 - smoothstep(0.08, 0.088, v);
		vec2 gg = vec2(u * 11.0, v * 52.0);
		gg.x += floor(gg.y) * 0.5;
		vec2 f = (fract(gg) - 0.5) * vec2(1.0, 0.55);
		float tail = smoothstep(0.17, 0.11, length(f));
		vec3 fur = mix(vec3(0.97, 0.95, 0.9), vec3(0.04, 0.03, 0.03), tail);
		alb = mix(alb, fur, erm);
		rough = mix(rough, 1.0, erm);
		alb = mix(alb, au, trim);
		met = mix(met, 0.85, trim);
		rough = mix(rough, 0.28, trim);
		emi = mix(emi, au * 0.45, trim);
	}
	ALBEDO = alb;
	METALLIC = met;
	ROUGHNESS = rough;
	EMISSION = emi;
	RIM = 0.3;
	RIM_TINT = 0.4;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _cape_shader
	return m


## The gilded skull at the nape, where the spine cape hangs from (in the mantle's space).
static func nape(holder: Node3D) -> void:
	_mats()
	var s := skull(holder, 0.34, Vector3(0, -0.02, 0.14), true, _gold)
	_fx(s)


## A pauldron on each shoulder, on the upper arm bones so they follow the arms. Placed in the
## skeleton's own space at rest (KayKit: the shoulder joints at x 0.21, y 1.11).
static func pauldrons(skel: Skeleton3D) -> void:
	_mats()
	for bone_side in [["upperarm.l", 1.0], ["upperarm.r", -1.0]]:
		var bi := skel.find_bone(bone_side[0])
		if bi < 0:
			continue
		var sd: float = bone_side[1]
		var att := HeroStyle._attachment(skel, bone_side[0])
		var p := Node3D.new()
		p.name = "EmperorPauldron"
		att.add_child(p)
		p.transform = skel.get_bone_global_rest(bi).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0.31 * sd, 1.19, 0.0))
		# Three plates, a gold one on top and two of bone edged in gold below it.
		for k in 3:
			var lame := Node3D.new()
			lame.position = Vector3(sd * 0.09 * k, -0.06 * k, 0.0)
			lame.rotation.z = -sd * (0.32 + 0.16 * k)
			p.add_child(lame)
			var rr := 0.265 - 0.035 * k
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rr
			sm.height = rr
			sm.is_hemisphere = true
			sm.radial_segments = 14
			sm.rings = 5
			dome.mesh = sm
			dome.material_override = _gold if k == 0 else _bone
			dome.scale = Vector3(1.0, 0.62, 1.08)
			lame.add_child(dome)
			var rim := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = rr - 0.012
			tor.outer_radius = rr + 0.024
			tor.rings = 16
			tor.ring_segments = 5
			rim.mesh = tor
			rim.material_override = _bone if k == 0 else _gold
			rim.scale = Vector3(1.0, 1.0, 1.08)
			lame.add_child(rim)
			if k == 0:
				# Three bone spikes rising from the gold plate, gold at their tips.
				for q in 3:
					var sp := Node3D.new()
					sp.position = Vector3(sd * 0.03, 0.11, -0.1 + 0.1 * q)
					sp.rotation = Vector3((q - 1) * 0.25, 0, -sd * 0.25)
					lame.add_child(sp)
					var tall := 0.27 if q == 1 else 0.2
					U.cone(sp, 0.05, tall * 0.8, _bone, Vector3.ZERO, 0.02)
					U.cone(sp, 0.022, tall * 0.25, _gold, Vector3(0, tall * 0.8, 0))
				# A skull on the front of the gold plate, looking forward and a little up.
				var sk := skull(lame, 0.2, Vector3(sd * 0.02, 0.05, 0.25))
				sk.rotation = Vector3(-0.35, sd * 0.3, 0.0)
		_fx(p)


## Version 407 (re-review of v400, fix 7: "the Emperor is a grey Knight under a crown"): a
## breastplate of bone over the chest, ribs on a gold keel with a skull at its heart, and a
## collar of ermine (white fur, black tails) round the neck, so the front is the Emperor's.
static func breastplate(skel: Skeleton3D) -> void:
	_mats()
	var bi := skel.find_bone("chest")
	if bi < 0:
		return
	var att := HeroStyle._attachment(skel, "chest")
	var p := Node3D.new()
	p.name = "EmperorChest"
	att.add_child(p)
	p.transform = skel.get_bone_global_rest(bi).affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0.3))
	p.scale = Vector3.ONE * 1.15
	U.box(p, Vector3(0.5, 0.46, 0.06), _velvet, Vector3(0, 0.0, -0.02))   # crimson under the ribs
	U.box(p, Vector3(0.09, 0.5, 0.08), _gold, Vector3(0, 0.0, 0.03))   # the gold keel
	for k in 3:   # three pairs of ribs curving round from the keel
		var y := 0.15 - 0.13 * k
		var w := 0.2 - 0.02 * k
		for sd in [-1.0, 1.0]:
			var rib := U.box(p, Vector3(w, 0.055, 0.07), _bone, Vector3(sd * (0.05 + w * 0.5), y, 0.03))
			rib.rotation.z = sd * -0.28
			U.sphere(p, 0.035, _bone, Vector3(sd * (0.06 + w), y - sd * sd * 0.05, 0.02))
	skull(p, 0.17, Vector3(0, 0.02, 0.1))
	# v583 (review of 582: "a bone mantle"): long bones fanned from the neck over the shoulders
	# and down the back, gold at the knuckles, over the ermine.
	var neck := Vector3(0, 0.26, -0.27)
	for k in 9:
		var th := deg_to_rad(68.0 + 224.0 * k / 8.0)
		var d := Vector3(sin(th), 0, cos(th))
		var a := neck + d * 0.24 + Vector3(0, 0.06, 0)
		var b := neck + d * (0.62 if k % 2 == 0 else 0.52) + Vector3(0, -0.3 if absf(d.x) > 0.6 else -0.42, 0)
		long_bone(p, a, b, 0.045 if k % 2 == 0 else 0.038)
		U.sphere(p, 0.034, _gold, a)
	# the ermine collar: a thick ring of white fur with black tails
	var fur := _hero_mat(Color(0.97, 0.96, 0.93), 1.0, 0.0)
	var col := Node3D.new()
	col.position = Vector3(0, 0.2, -0.27)
	col.rotation.x = 0.3   # (its front dips onto the chest, under the chin, where it shows)
	p.add_child(col)
	var tor := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.22
	tm.outer_radius = 0.38
	tm.rings = 18
	tm.ring_segments = 8
	tor.mesh = tm
	tor.material_override = fur
	tor.scale = Vector3(1.0, 0.75, 0.9)
	col.add_child(tor)
	for k in 7:
		var a := PI * (0.15 + 0.7 * k / 6.0)
		var tail := U.box(col, Vector3(0.035, 0.07, 0.03), _dark, Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3))
		tail.rotation.y = -a
	_fx(p)


# ---------------------------------------------------------------- the crown of skulls

## The crown of skulls, in the head bone's space (`y` the top of the head; HeroStyle._extra).
static func crown(id: String, y: float) -> Node3D:
	_mats()
	var c := Node3D.new()
	c.name = "EmperorCrown"
	c.position = Vector3(0, 0, -0.06)
	var dome_r := 0.6 if id != "mage" else 0.54
	# Version 537 (note on v536's Vault card: "the velvet cap barely shows; it reads as a gold
	# band under the throne's skulls"): the cap puffs up higher above the band, in a brighter
	# crimson velvet with a sheen at its edges (the dark cape velvet sank into the throne's
	# crimson back behind it), and the gold arches stand on the velvet, a little thicker.
	var dome_h := dome_r * (1.3 if id == "knight" else 1.16)
	var base := y - 0.2   # (where the coif sits, see HeroStyle.CAP_Y)
	# v583 (12-critic review of 582: "ends on a bald head with a skull clipping the crown"):
	# the hero wears the top of a great skull as a helm, its burning sockets over the brow and
	# its upper teeth along the forehead, the hero's own face looking out from under it; the
	# crown sits on its crown, the old velvet dome only a cap inside the band.
	var helm := skull(c, dome_r * HELM_SIZE, Vector3(0, base + dome_r * HELM_Y, dome_r * HELM_Z), true, null, false)
	helm.name = "SkullHelm"
	var band_y := base + dome_r * BAND_Y
	var r := dome_r * BAND_R
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r * 0.95
	sm.height = r * 0.95 * 1.1
	sm.is_hemisphere = true
	sm.radial_segments = 24
	sm.rings = 8
	cap.mesh = sm
	cap.material_override = _cap_velvet()
	cap.position = Vector3(0, band_y, 0)
	c.add_child(cap)
	dome_h = r * 0.95 * 1.1 + (band_y - base)
	var band := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r * 0.97
	cyl.height = 0.17
	cyl.radial_segments = 24
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	band.mesh = cyl
	band.material_override = _gold
	band.position = Vector3(0, band_y, 0)
	c.add_child(band)
	# Four little skulls round the band (the helm's face is the front); gold spikes between.
	for i in 5:
		var a := TAU * i / 5.0
		var out := Vector3(sin(a), 0, cos(a))
		if i > 0:
			var holder := Node3D.new()
			holder.position = out * (r + 0.03) + Vector3(0, band_y + 0.04, 0)
			holder.rotation.y = a
			c.add_child(holder)
			skull(holder, 0.22, Vector3.ZERO)
		var b := a + TAU / 10.0
		var spike := Node3D.new()
		spike.position = Vector3(sin(b), 0, cos(b)) * r + Vector3(0, band_y + 0.07, 0)
		spike.rotation.y = b
		c.add_child(spike)
		spike.rotate_object_local(Vector3.RIGHT, 0.18)
		U.cone(spike, 0.05, 0.3, _gold, Vector3.ZERO)
	var front := Node3D.new()   # the tallest spike at the front, over the helm's brow
	front.position = Vector3(0, band_y + 0.08, r)
	c.add_child(front)
	U.cone(front, 0.065, 0.42, _gold, Vector3.ZERO)
	U.sphere(front, 0.055, _eye, Vector3(0, 0.05, 0.05)).set_meta("fx", true)
	# Two gold arches crossing over the cap, and a gold skull where they meet.
	var top := base + dome_h + 0.05
	for turn in [0.0, PI / 2.0]:
		var arch := MeshInstance3D.new()
		arch.mesh = _arch_mesh(r * 1.02, top - band_y + 0.02)
		arch.material_override = _gold
		arch.position = Vector3(0, band_y, 0)
		arch.rotation.y = turn
		c.add_child(arch)
	skull(c, 0.24, Vector3(0, top + 0.1, 0.02), true, _gold)
	# Version 426 (re-review of v420, fix 9): the Emperor wears a skull for a face, under the
	# crown, its eyes burning: a crown on the hero's own bald, smiling face was "the worst
	# thing in the menus".
	# v469 (review of 456, fix 10, "the Emperor shows the hero's face"): no skull over the face
	# any more (critics: the top prize "makes the hero look like an enemy"); the hero's own
	# face looks out from under the crown of skulls, its front skull grown into a crest.
	_fx(c)
	return c


static var _cap_mat: StandardMaterial3D

## The crown's cap: a brighter crimson velvet than the cape's, its edges catching the light.
static func _cap_velvet() -> StandardMaterial3D:
	if _cap_mat == null:
		_cap_mat = _hero_mat(Color(0.64, 0.06, 0.11), 0.9, 0.0)
		_cap_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cap_mat.rim_enabled = true
		_cap_mat.rim = 0.8
		_cap_mat.rim_tint = 0.6
		_cap_mat.emission_enabled = true
		_cap_mat.emission = Color(0.5, 0.03, 0.08)
		_cap_mat.emission_energy_multiplier = 0.25
	return _cap_mat


## The skull helm (v583), in units of the crown's dome radius.
const HELM_SIZE := 1.95
const HELM_Y := 0.78
const HELM_Z := 0.02
const BAND_Y := 1.42
const BAND_R := 0.6

const EMPEROR_MASK := 0.7   # (v439: 0.88 was bigger than the body, critics: "hides the hero")
const MASK_Y := -0.36
const MASK_Z := -0.05


static var _arches := {}

## A half-ellipse of gold tube over the cap, from -X to +X, `h` high.
static func _arch_mesh(r: float, h: float) -> Mesh:
	var key := "%.3f/%.3f" % [r, h]
	if _arches.has(key):
		return _arches[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var rad := []
	var gold := []
	for i in 15:
		var a := PI * i / 14.0
		pts.append(Vector3(-cos(a) * r, sin(a) * h, 0.0))
		rad.append(0.04)
		gold.append(1.0)
	_tube(st, pts, rad, gold, 6)
	var m := st.commit()
	_arches[key] = m
	return m


# ---------------------------------------------------------------- the bone scepter

## Version 415 (re-review of v410, fix 5: "the million-coin Emperor is the Knight with his
## own sword through his arm"): on a pedestal the Emperor holds his own weapon, a tall bone
## scepter, instead of the hero's. A long bone shaft bound in gold, a gold grip where the hand
## holds it (GRIP up from its foot), and on top a big skull wearing a gold crown of spikes,
## its eyes burning, over a ring of gold fangs. Its foot rests on the throne's step.
const SCEPTER_GRIP := 0.95
const SCEPTER_DROP := 0.0   # (v583: the scepter's skull rose into the crown on the throne)
static func scepter() -> Node3D:
	_mats()
	var t := Node3D.new()
	t.name = "BoneScepter"
	long_bone(t, Vector3(0, 0.05, 0), Vector3(0, 1.95 - SCEPTER_DROP, 0), 0.055)
	U.sphere(t, 0.1, _gold, Vector3(0, 0.03, 0))   # the gold foot
	for y in [0.42, 1.5 - SCEPTER_DROP]:
		U.cylinder(t, 0.08, 0.08, _gold, Vector3(0, y, 0))   # gold bands
	U.cylinder(t, 0.072, 0.26, _velvet, Vector3(0, SCEPTER_GRIP - 0.13, 0))   # the grip, wrapped in crimson
	for y in [SCEPTER_GRIP - 0.15, SCEPTER_GRIP + 0.13]:
		U.cylinder(t, 0.085, 0.035, _gold, Vector3(0, y, 0))
	# A ring of gold fangs curling up round the skull's jaw.
	U.cylinder(t, 0.2, 0.07, _gold, Vector3(0, 1.98 - SCEPTER_DROP, 0))
	for i in 7:
		var a := TAU * i / 7.0
		var f := Node3D.new()
		f.position = Vector3(sin(a) * 0.18, 2.02 - SCEPTER_DROP, cos(a) * 0.18)
		f.rotation = Vector3(cos(a) * 0.55, 0, -sin(a) * 0.55)
		t.add_child(f)
		U.cone(f, 0.05, 0.28, _gold, Vector3.ZERO)
	skull(t, 0.56, Vector3(0, 2.3 - SCEPTER_DROP, 0)).rotate_y(PI)
	# The skull's crown: a gold band with five spikes, the front one tallest.
	U.cylinder(t, 0.23, 0.08, _gold, Vector3(0, 2.47 - SCEPTER_DROP, -0.02))
	for i in 5:
		var a := TAU * i / 5.0
		U.cone(t, 0.06, 0.24 if i == 0 else 0.17, _gold, Vector3(sin(a) * 0.2, 2.55 - SCEPTER_DROP, cos(a) * 0.2 - 0.02))
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fx(t)
	return t


# ---------------------------------------------------------------- the bone throne

## The bone throne, its front towards -Z (the way the hero faces), its floor at y 0.
static func throne() -> Node3D:
	_mats()
	var t := Node3D.new()
	t.name = "BoneThrone"
	# (Version 335: wider and grander, so on a pedestal it frames the hero instead of hiding
	# behind them: a broader step and seat, a wide velvet back in a gold frame with gold
	# finials, a fan of bones spread out past the hero's shoulders, and taller armrests.)
	# The step: dark stone, edged in gold at the front.
	U.box(t, Vector3(2.5, 0.14, 1.4), _stone, Vector3(0, 0.07, 0.15))
	U.box(t, Vector3(2.52, 0.045, 0.05), _gold, Vector3(0, 0.15, -0.55))
	# The seat with a velvet cushion, a gold skull on its front.
	U.box(t, Vector3(1.5, 0.5, 0.8), _stone, Vector3(0, 0.39, 0.2))
	U.box(t, Vector3(1.4, 0.12, 0.72), _velvet, Vector3(0, 0.7, 0.2))
	U.box(t, Vector3(1.52, 0.05, 0.05), _gold, Vector3(0, 0.64, -0.2))
	skull(t, 0.26, Vector3(0, 0.42, -0.21), true, _gold).rotate_y(PI)
	# (Version 415: the throne's and the scepter's skulls turned round to face the way the
	# throne does, -Z; skull() faces +Z, so they showed the backs of their heads, plain white
	# balls on posts, and the throne read as a cot.)
	# Version 568 (12-critic review of 567, "the cheapest-looking look in the game": a cot of
	# sticks with ping-pong skulls): a carved throne. A tall pointed-arch back in dark stone,
	# edged in gold, with a crimson velvet panel; a crest of carved skulls round the top of the
	# arch, the middle one crowned; two columns of stacked vertebrae beside it, each topped with
	# a gold finial and a skull; armrests of bone ending in skulls on gold caps.
	_arch_slab(t, 0.98, 2.95, 0.1, _gold, 0.66)
	_arch_slab(t, 0.9, 2.82, 0.12, _stone, 0.6)
	_arch_slab(t, 0.62, 2.35, 0.04, _velvet, 0.53, 0.72)
	_arch_slab(t, 0.66, 2.42, 0.03, _gold, 0.545, 0.68)
	for i in 7:   # the crest of skulls following the arch
		var u := (i - 3) / 3.0
		var at := _arch_point(0.98, 2.95, u, 0.66)
		var big := i == 3
		var sk := skull(t, 0.34 if big else 0.22, at + Vector3(0, 0.06 if big else 0.0, -0.08), big or i % 2 == 0)
		sk.rotation = Vector3(0, PI, -u * 0.5)
		if big:
			for q in 5:   # a little gold crown on the top skull
				var a := (q - 2) * 0.32
				U.cone(t, 0.035, 0.16, _gold, at + Vector3(sin(a) * 0.12, 0.22 + cos(a) * 0.04 - absf(q - 2) * 0.02, -0.08))
	for sd in [-1.0, 1.0]:   # the vertebra columns
		var x: float = sd * 1.08
		U.box(t, Vector3(0.3, 0.12, 0.3), _stone, Vector3(x, 0.2, 0.55))
		for k in 9:
			var y := 0.32 + k * 0.19
			var v := U.cylinder(t, 0.1 - 0.004 * k, 0.12, _bone, Vector3(x, y, 0.55))
			v.scale = Vector3(1.0, 1.0, 0.85)
			U.cylinder(t, 0.12 - 0.004 * k, 0.03, _gold if k % 3 == 2 else _bone, Vector3(x, y + 0.13, 0.55))
			U.box(t, Vector3(0.05, 0.06, 0.12), _bone, Vector3(x, y + 0.06, 0.66)).rotation.x = -0.4   # the spinous process
		U.sphere(t, 0.11, _gold, Vector3(x, 2.1, 0.55))
		U.cone(t, 0.06, 0.22, _gold, Vector3(x, 2.18, 0.55))
		skull(t, 0.24, Vector3(x, 2.5, 0.52)).rotate_y(PI)
	# The armrests: a bone on two bone legs each side, a skull on a gold cap at the front.
	for sd in [-1.0, 1.0]:
		var x: float = sd * 0.86
		long_bone(t, Vector3(x, 1.0, -0.2), Vector3(x, 1.0, 0.5), 0.06)
		long_bone(t, Vector3(x, 0.14, -0.12), Vector3(x, 0.98, -0.12), 0.055)
		long_bone(t, Vector3(x, 0.14, 0.45), Vector3(x, 0.98, 0.45), 0.055)
		U.cylinder(t, 0.12, 0.06, _gold, Vector3(x, 1.0, -0.26))
		skull(t, 0.3, Vector3(x, 1.2, -0.28)).rotate_y(PI)
	for mi in t.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return t


## Version 666 (12-critic review of 633, art: "the 1M Bone Emperor is a skull hat and a rib
## plate; it needs a full body and cape"): seated on the throne the Emperor wears his robe of
## state. Crimson velvet lies over his lap and falls over the front of the seat to the step,
## edged in gold and hemmed in ermine, a gold skull clasp at the waist and a column of bone
## plates down its front; the cape's ends spill over both armrests. In the throne's space
## (its front is -Z), added only where the hero sits on it.
static func robe() -> Node3D:
	_mats()
	var r := Node3D.new()
	r.name = "EmperorRobe"
	var fur := _hero_mat(Color(0.97, 0.96, 0.93), 1.0, 0.0)
	# over the lap, from the hips to the knees
	var lap := U.box(r, Vector3(0.74, 0.06, 0.56), _velvet, Vector3(0, 0.95, -0.12))
	lap.rotation.x = -0.12
	# the fall over the front of the seat, down to the step
	var fall := Node3D.new()
	fall.position = Vector3(0, 0.55, -0.44)
	fall.rotation.x = 0.1
	r.add_child(fall)
	U.box(fall, Vector3(0.8, 0.86, 0.05), _velvet, Vector3.ZERO)
	for sd in [-1.0, 1.0]:   # gold edges down each side, a gold vine running inside them
		U.box(fall, Vector3(0.05, 0.88, 0.07), _gold, Vector3(sd * 0.4, 0, 0))
		for k in 6:
			var leaf := U.box(fall, Vector3(0.05, 0.022, 0.02), _gold, Vector3(sd * (0.31 + 0.025 * (k % 2)), 0.33 - 0.13 * k, -0.03))
			leaf.rotation.z = sd * (0.6 if k % 2 == 0 else -0.6)
	for k in 4:   # bone plates down the front, each edged in gold, a little skull on the top one
		var y := 0.27 - 0.17 * k
		U.box(fall, Vector3(0.3 - 0.03 * k, 0.13, 0.04), _bone, Vector3(0, y, -0.04))
		U.box(fall, Vector3(0.32 - 0.03 * k, 0.025, 0.05), _gold, Vector3(0, y - 0.072, -0.045))
	var hem := U.box(r, Vector3(0.88, 0.1, 0.1), fur, Vector3(0, 0.15, -0.5))
	for k in 7:   # the ermine's black tails along the hem
		U.box(r, Vector3(0.035, 0.07, 0.03), _dark, Vector3(-0.36 + 0.12 * k, 0.15, -0.56))
	skull(r, 0.2, Vector3(0, 1.02, -0.36), true, _gold).rotate_y(PI)
	# the cape's ends over the armrests
	for sd in [-1.0, 1.0]:
		var drape := U.box(r, Vector3(0.22, 0.04, 0.6), _velvet, Vector3(sd * 0.86, 1.08, 0.12))
		drape.rotation.z = sd * 0.1
		var side := U.box(r, Vector3(0.04, 0.6, 0.56), _velvet, Vector3(sd * 0.98, 0.8, 0.12))
		side.rotation.z = sd * -0.05
		U.box(r, Vector3(0.06, 0.08, 0.6), fur, Vector3(sd * 0.99, 0.5, 0.12))
		U.box(r, Vector3(0.05, 0.62, 0.04), _gold, Vector3(sd * 0.99, 0.8, -0.16))
	for mi in r.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


## A point on the pointed arch of half-width `w` and height `h` (u from -1 left to 1 right
## round its edge, 0 the tip), at depth `z`.
static func _arch_point(w: float, h: float, u: float, z: float) -> Vector3:
	var shoulder := h * 0.62
	if absf(u) > 0.5:   # the straight sides
		var f := (absf(u) - 0.5) / 0.5
		return Vector3(signf(u) * w, lerpf(shoulder, 0.75, f), z)
	var a := absf(u) / 0.5   # 0 at the tip, 1 at the shoulder
	var x := w * sin(a * PI * 0.5)
	var y := shoulder + (h - shoulder) * cos(a * PI * 0.5) * (1.0 - 0.25 * a)
	return Vector3(signf(u) * x, y, z)


## A flat slab in the shape of the pointed arch (front towards -Z), `d` thick, its bottom at
## y `bottom`.
static func _arch_slab(t: Node3D, w: float, h: float, d: float, mat: Material, z: float, bottom := 0.62) -> void:
	var poly := PackedVector2Array()
	poly.append(Vector2(-w, bottom))
	for i in 25:
		var p := _arch_point(w, h, -1.0 + 2.0 * i / 24.0, 0.0)
		poly.append(Vector2(p.x, maxf(p.y, bottom)))
	poly.append(Vector2(w, bottom))
	var csg := CSGPolygon3D.new()
	csg.polygon = poly
	csg.depth = d
	csg.material = mat
	csg.position = Vector3(0, 0, z + d * 0.5)
	csg.use_collision = false
	t.add_child(csg)
