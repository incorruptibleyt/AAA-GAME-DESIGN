extends RefCounted
## Version 569 (review of 567, fix 1): the heroes painted like the sculpted world.
##
## All 12 critics of Version 567 named one cause first: the heroes are glossy KayKit plastic
## (roughness 0.5, flat atlas colours) standing beside hand-painted sculpted skeletons and the
## sculpted King. This swaps every plain hero material for a painted one: no plastic shine,
## light painted in from above (warm tops, cool shade under), soft brush grain, a darker line
## in the creases, and a touch more colour. The Knight's pale silver plate is pushed to blued
## steel, so he is no longer bone-white like the skeletons he fights. The outfit shader
## (hero_style.gd SHADER) runs the same paint at its end, so dyed outfits match.
## The Rogue's hood is smoothed (its normals were split into flat facets).

const PAINT_FN := """
// (painted.gd) light painted from above, brush grain, crease line, fuller colour
vec3 pt_hash3v(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return vec3(fract(p.x * p.y * p.z * (p.x + p.y + p.z)));
}
float pt_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(pt_hash3v(i).x, pt_hash3v(i + vec3(1, 0, 0)).x, f.x), mix(pt_hash3v(i + vec3(0, 1, 0)).x, pt_hash3v(i + vec3(1, 1, 0)).x, f.x), f.y),
		mix(mix(pt_hash3v(i + vec3(0, 0, 1)).x, pt_hash3v(i + vec3(1, 0, 1)).x, f.x), mix(pt_hash3v(i + vec3(0, 1, 1)).x, pt_hash3v(i + vec3(1, 1, 1)).x, f.x), f.y), f.z);
}
// (v700) 1 on a sculpted hero's own paint, which carries its wear and creases already: the
// grime and crease line are lighter there (they blotched the sculpted steel and faces).
uniform float pt_sculpt = 0.0;
uniform float pt_wide = 0.0;
vec3 pt_paint(vec3 a, vec3 nw, vec3 p, vec3 nv, vec4 st) {
	// The Knight: pale, colourless plate becomes blued steel (never bone-white).
	float mx = max(a.r, max(a.g, a.b));
	float sat = mx > 0.001 ? (mx - min(a.r, min(a.g, a.b))) / mx : 0.0;
	// (v700: a sculpt's silver is painted darker, 0.3-0.55, with its own light baked in: it
	// counts as pale plate from lower down, or under the run's top light it went white.)
	// The sculpted helmet's silver is lilac-tinted too (pt_wide: a wider window of tint).
	float pale = st.a * smoothstep(0.36 - 0.2 * pt_sculpt, 0.58 - 0.26 * pt_sculpt, mx) * (1.0 - smoothstep(0.2 + 0.14 * pt_wide, 0.3 + 0.16 * pt_wide, sat));
	a = mix(a, st.rgb * (0.2 + 0.52 * mx), pale);
	// Light painted in from above, as a painter would: warm on top, cool and deep in the
	// shade, so every fold and plate has a lit side and a dark side of its own.
	float up = smoothstep(-0.55, 0.9, nw.y);
	vec3 c = mix(a * vec3(0.5, 0.47, 0.56), a * vec3(1.02, 0.99, 0.92), up);   // (v669: warm dusk shade, the sculpts' own)
	// A painted highlight on the edges that face the light.
	c += a * vec3(0.13, 0.11, 0.07) * smoothstep(0.72, 0.98, nw.y) * (1.0 - clamp(dot(nv, vec3(0.0, 0.0, 1.0)), 0.0, 1.0) * 0.5);
	// Brush strokes: soft grain stretched up and down the body, two sizes, fixed to it.
	float g = pt_noise(p * vec3(9.0, 3.5, 9.0)) * 0.55 + pt_noise(p * vec3(22.0, 8.0, 22.0) + 3.1) * 0.45;
	c *= 0.84 + 0.32 * g;
	// Version 669 (review of 633, art: "the heroes are a different art set from the sculpted
	// monsters"): the sculpts are painted worn and grimed; the heroes were spotless. Soft
	// blotches of crypt grime, fixed to the body.
	// (Skin is spared most of it: a grimy face read as a bruise.)
	float skin = step(a.g * 1.06, a.r) * step(a.b * 1.25, a.r) * step(a.b * 0.9, a.g) * smoothstep(0.35, 0.55, a.r);
	float dirt = pt_noise(p * 2.6 + vec3(7.0, 1.0, 3.0));
	// (Faded out where the blotches would come smaller than a few pixels: on a part built
	// in big units they turned into a fine dotted grid.)
	float fine = smoothstep(0.08, 0.3, length(fwidth(p * 2.6)));
	c *= 1.0 - 0.3 * (1.0 - 0.7 * pt_sculpt) * (1.0 - skin) * (1.0 - fine) * smoothstep(0.42, 0.85, dirt);
	// A dark line where the surface folds (screen-space bend of the normal).
	float bend = clamp(length(fwidth(nv)) * 2.2 - 0.12, 0.0, 1.0);
	c *= 1.0 - 0.45 * (1.0 - 0.6 * pt_sculpt) * bend;
	// Fuller colour.
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return max(mix(vec3(l), c, 1.22), vec3(0.0));
}
"""

## The plain hero material, painted (a KayKit atlas or a code-built part's flat colour).
const SHADER := """
shader_type spatial;
render_mode CULL;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float use_tex = 1.0;
uniform float metal = 0.0;
uniform float rough = 0.85;
uniform vec4 steel = vec4(0.5, 0.6, 0.8, 0.0);
uniform vec3 glow = vec3(0.0);
varying vec3 mpos;
void vertex() {
	mpos = VERTEX;
}
PAINT
void fragment() {
	vec3 c = albedo.rgb;
	if (use_tex > 0.5) {
		c *= texture(albedo_texture, UV).rgb;
	}
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = pt_paint(c, nw, mpos, NORMAL, steel);
	ROUGHNESS = max(rough, mix(0.86, 0.45, metal));
	METALLIC = metal;
	SPECULAR = mix(0.08, 0.5, metal);
	EMISSION = glow;
}
"""

## Steel for the Knight's pale plate: rgb, strength.
const STEEL := {"knight": Vector4(0.44, 0.56, 0.9, 0.95)}
const NO_STEEL := Vector4(0.5, 0.6, 0.8, 0.0)

static var _shaders := {}
static var _mats := {}
static var _smoothed := {}


static func shader(both: bool) -> Shader:
	if not _shaders.has(both):
		var sh := Shader.new()
		sh.code = SHADER.replace("render_mode CULL;", "render_mode cull_disabled;" if both else "").replace("PAINT", PAINT_FN)
		_shaders[both] = sh
	return _shaders[both]


## The end of the outfit shader's fragment(): the same paint over the dyed colour.
static func outfit_code(code: String) -> String:
	if code.contains("pt_paint("):
		return code
	code = code.replace("void fragment() {", PAINT_FN + "\nuniform vec4 steel = vec4(0.5, 0.6, 0.8, 0.0);\nvoid fragment() {")
	var tail := code.rfind("}")
	return code.substr(0, tail) + "\t// (painted.gd, v569)\n\tALBEDO = pt_paint(ALBEDO, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), mpos, NORMAL, steel);\n\tSPECULAR = mix(0.08, 0.5, METALLIC);\n\tROUGHNESS = max(ROUGHNESS, mix(0.86, 0.4, METALLIC));\n}\n"


## Paint every plain part of a hero (weapons keep their own finish: LookFx.weapon).
## `steel`: the Knight's blued steel (only on his own plate: an outfit that sets its own
## armour colour, Ivory, keeps it).
static func apply(model: Node, id: String, steel := true) -> void:
	var st: Vector4 = STEEL.get(id, NO_STEEL) if steel else NO_STEEL
	if HeroSculpt.on(id):
		st.w *= SCULPT_STEEL   # (v700: the sculpted plate is painted steel already: a cool tint)
	_walk(model, id, st)


## How much of the blued steel a sculpted Knight's plate takes (full blue turned his silver
## and gold armour navy). His helmet takes all of it: from the game camera (above and behind)
## the helmet is most of what you see of him, and bright silver there was a white blob.
const SCULPT_STEEL := 0.65


static func _walk(n: Node, id: String, st: Vector4) -> void:
	var mi := n as MeshInstance3D
	if mi and mi.mesh and mi.visible:
		var helm := id == "knight" and st.w > 0.0 and str(mi.name) == "Knight_Helmet" and HeroSculpt.on(id)
		if helm:
			st.w = STEEL.knight.w   # (v700: the full blued steel on the helmet only, see SCULPT_STEEL)
		if id == "rogue" and str(mi.name).begins_with("Rogue_Head") and not HeroSculpt.on(id):
			_smooth(mi)
		if mi.material_override != null:
			var p := _painted(mi.material_override, st)
			if p:
				mi.material_override = p
			elif mi.material_override is ShaderMaterial:
				var sm := mi.material_override as ShaderMaterial
				sm.set_shader_parameter("steel", st)
				var t = sm.get_shader_parameter("tex")
				if HeroSculpt.is_sculpt(t):
					sm.set_shader_parameter("pt_sculpt", 1.0)
		else:
			for s in mi.mesh.get_surface_count():
				var src: Material = mi.get_surface_override_material(s)
				if src == null:
					src = mi.mesh.surface_get_material(s)
				var p := _painted(src, st)
				if p:
					if helm:
						p.set_shader_parameter("pt_wide", 1.0)
					mi.set_surface_override_material(s, p)
	for c in n.get_children():
		_walk(c, id, st)


## A painted copy of a plain lit material (null: leave it, e.g. glowing, see-through or unlit).
static func _painted(src: Material, st: Vector4) -> ShaderMaterial:
	var b := src as StandardMaterial3D
	if b == null or b.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
		return null
	if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.albedo_color.a < 0.99 or b.next_pass != null:
		return null
	if b.emission_enabled and b.emission_energy_multiplier > 0.6:
		return null   # (eyes, gems, flames: they glow, they aren't paint)
	var key := [b, st]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = shader(b.cull_mode == BaseMaterial3D.CULL_DISABLED)
	m.set_shader_parameter("albedo_texture", b.albedo_texture)
	m.set_shader_parameter("use_tex", 1.0 if b.albedo_texture else 0.0)
	m.set_shader_parameter("albedo", b.albedo_color)
	m.set_shader_parameter("metal", b.metallic)
	m.set_shader_parameter("rough", b.roughness)
	m.set_shader_parameter("steel", st)
	m.set_shader_parameter("pt_sculpt", 1.0 if HeroSculpt.is_sculpt(b.albedo_texture) else 0.0)
	if b.emission_enabled:
		var e := b.emission * b.emission_energy_multiplier
		m.set_shader_parameter("glow", Vector3(e.r, e.g, e.b))
	m.render_priority = b.render_priority
	_mats[key] = m
	return m


## The Rogue's hood: average the split (faceted) normals where the facets meet at under 60
## degrees, so the hood reads as soft cloth; real hard edges (hood rim to face) stay.
static func _smooth(mi: MeshInstance3D) -> void:
	var src := mi.mesh
	if _smoothed.has(src):
		mi.mesh = _smoothed[src]
		return
	if not src is ArrayMesh:
		return
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		if nn.size() != v.size():
			return
		var groups := {}
		for i in v.size():
			var k := v[i].snapped(Vector3.ONE * 0.0002)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(i)
		var nn2 := nn.duplicate()
		for k in groups:
			var ids: Array = groups[k]
			if ids.size() < 2:
				continue
			for i: int in ids:
				var sum := Vector3.ZERO
				for j: int in ids:
					if nn[i].dot(nn[j]) > 0.5:
						sum += nn[j]
				if sum.length() > 0.001:
					nn2[i] = sum.normalized()
		arr[Mesh.ARRAY_NORMAL] = nn2
		var bs: Array = src.surface_get_blend_shape_arrays(s) if src.get_blend_shape_count() > 0 else []
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, bs, {}, _flags(src.surface_get_format(s)))
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	_smoothed[src] = out
	mi.mesh = out


## The compress flags to carry over (skinning uses 8 weights when the source did).
static func _flags(fmt: int) -> int:
	return fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
