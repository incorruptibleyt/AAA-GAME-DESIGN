extends RefCounted
## Version 575 (review of 567, fix 3): carved crypt columns and cloth banners.
##
## The critics called the rooms on floors 1, 3, 4 and 6 (and the title) "unfinished": plain
## KayKit block pillars and checkered stock banners next to sculpted skeletons. This builds
## each place its own carved column in code: a square plinth, a fluted shaft with a bronze
## band, a flared capital, and on top (what the run camera sees most) a stone skull with
## candles. The stone is painted by a shader (grain, cracks, darker at the foot, lit on top)
## in the place's own stone colour. Banners are cloth now: a swallow-tailed hanging in the
## place's colour with a gold border and the Bone Chain's crowned skull, swaying a little.

## Each place's stone: base colour, band colour (metal) or glow, what sits on top.
const LOOKS := {
	"bone": {"stone": Color(0.62, 0.57, 0.5), "band": Color(0.78, 0.6, 0.3), "moss": 0.0, "top": "candles", "skull": Color(0.92, 0.86, 0.72)},
	"moon": {"stone": Color(0.5, 0.42, 0.44), "band": Color(0.75, 0.5, 0.3), "moss": 0.0, "top": "candles", "skull": Color(0.9, 0.8, 0.74)},
	"ember": {"stone": Color(0.25, 0.22, 0.22), "band": Color(1.0, 0.45, 0.1), "glow": true, "moss": 0.0, "top": "brazier", "skull": Color(0.55, 0.5, 0.46)},
	"fungus": {"stone": Color(0.42, 0.45, 0.4), "band": Color(0.6, 0.5, 0.32), "moss": 0.75, "moss_col": Color(0.28, 0.52, 0.2), "top": "shrooms", "skull": Color(0.8, 0.82, 0.7)},
	"water": {"stone": Color(0.38, 0.47, 0.5), "band": Color(0.55, 0.62, 0.5), "moss": 0.5, "moss_col": Color(0.12, 0.42, 0.4), "top": "shell", "skull": Color(0.78, 0.84, 0.82)},
	"ice": {"stone": Color(0.62, 0.7, 0.8), "band": Color(0.75, 0.82, 0.95), "moss": 0.9, "moss_col": Color(0.95, 0.98, 1.0), "top": "snow", "skull": Color(0.86, 0.92, 1.0)},
}

## Banner cloth per place.
const CLOTH := {
	"bone": Color(0.55, 0.08, 0.1), "moon": Color(0.5, 0.05, 0.12), "ember": Color(0.32, 0.06, 0.04),
	"fungus": Color(0.12, 0.3, 0.14), "water": Color(0.06, 0.2, 0.34), "ice": Color(0.16, 0.28, 0.52),
	"yule": Color(0.55, 0.06, 0.08),
}

const H := 3.0   # plinth to the top of the capital (the KayKit pillar's height: WALL_H + 0.4)

static var _meshes := {}
static var _stone_shader: Shader
static var _banner_shader: Shader
static var _banner_mats := {}


static func has_look(kind: String) -> bool:
	return LOOKS.has(kind)


## A carved column for `kind` (a key of LOOKS) under `anchor` (at the floor).
static func add(anchor: Node3D, kind: String) -> void:
	var look: Dictionary = LOOKS[kind]
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(kind)
	anchor.add_child(mi)
	var low: bool = Game.graphics_level <= 0
	match str(look.top):
		"candles":
			for i in 3:
				var a := float(i) * TAU / 3.0 + 0.4
				var at := Vector3(cos(a) * 0.32, H, sin(a) * 0.32)
				var tall := 0.16 + 0.07 * float(i)
				var c := U.cylinder(anchor, 0.045, tall, U.mat(Color(0.94, 0.9, 0.78), 0.7), at)
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if not low:
					Fx.flame(anchor, Vector2(0.14, 0.22), at + Vector3(0, tall + 0.08, 0))
		"brazier":
			var bowl := U.cylinder(anchor, 0.3, 0.12, U.mat(Color(0.18, 0.15, 0.14), 0.5), Vector3(0, H, 0))
			bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			U.sphere(anchor, 0.24, U.mat(Color(1.0, 0.42, 0.08), 0.6, 2.2), Vector3(0, H + 0.1, 0)).scale = Vector3(1.0, 0.35, 1.0)
			if not low:
				Fx.flame(anchor, Vector2(0.45, 0.55), Vector3(0, H + 0.16, 0))
		"shrooms":
			for i in 3:
				var a := float(i) * TAU / 3.0 + 1.1
				var s := 0.11 + 0.05 * float(i)
				var at := Vector3(cos(a) * 0.3, H, sin(a) * 0.3)
				U.cylinder(anchor, 0.035, s * 1.2, U.mat(Color(0.85, 0.85, 0.7), 0.8), at)
				U.sphere(anchor, s, U.mat(Color(0.45, 1.0, 0.55), 0.6, 0.9), at + Vector3(0, s * 1.2, 0)).scale = Vector3(1.0, 0.5, 1.0)
		"shell":
			U.sphere(anchor, 0.16, U.mat(Color(0.35, 0.95, 0.85), 0.4, 1.2), Vector3(0.25, H + 0.06, -0.12)).scale = Vector3(1.0, 0.6, 1.0)
		"snow":
			U.sphere(anchor, 0.62, U.mat(Color(0.95, 0.98, 1.0), 0.9), Vector3(0, H - 0.08, 0)).scale = Vector3(1.0, 0.22, 1.0)


## The column's mesh (cached per place): stone, band and skull surfaces.
static func _mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var look: Dictionary = LOOKS[kind]
	var stone_col: Color = look.stone
	var moss: float = float(look.get("moss", 0.0))
	var moss_col: Color = look.get("moss_col", Color.WHITE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Square plinth (4 sides, turned 45 degrees: a square), a bevel, the round base moulding.
	_lathe(st, [[0.74, 0.0], [0.74, 0.24], [0.62, 0.32]], 4, PI / 4, 0, 0.0, stone_col, moss, moss_col)
	_lathe(st, [[0.5, 0.32], [0.5, 0.38], [0.46, 0.44], [0.4, 0.48]], 16, 0.0, 0, 0.0, stone_col, moss, moss_col)
	# The fluted shaft, a touch wider low down.
	_lathe(st, [[0.4, 0.48], [0.38, 1.3], [0.36, 2.3]], 36, 0.0, 12, 0.035, stone_col, moss, moss_col)
	# Neck ring and the flared capital, then the square abacus on top.
	_lathe(st, [[0.36, 2.3], [0.43, 2.34], [0.43, 2.42], [0.38, 2.46], [0.46, 2.6], [0.58, 2.74]], 16, 0.0, 0, 0.0, stone_col, moss, moss_col)
	_lathe(st, [[0.58, 2.74], [0.78, 2.76], [0.78, 2.98], [0.74, H], [0.0, H]], 4, PI / 4, 0, 0.0, stone_col, moss, moss_col)
	st.generate_normals()
	var mesh := st.commit()
	if _stone_shader == null:
		_stone_shader = Shader.new()
		_stone_shader.code = STONE
	var sm := ShaderMaterial.new()
	sm.shader = _stone_shader
	mesh.surface_set_material(0, sm)
	# The band: bronze, or (the Ember Catacomb) a ring of glowing fire.
	var bt := SurfaceTool.new()
	bt.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe(bt, [[0.37, 1.18], [0.42, 1.2], [0.42, 1.34], [0.37, 1.36]], 20, 0.0, 0, 0.0, Color.WHITE, 0.0, Color.WHITE)
	bt.generate_normals()
	bt.commit(mesh)
	var band: Color = look.band
	mesh.surface_set_material(1, U.mat(band, 0.4, 1.6) if look.get("glow", false) else _metal(band))
	# A stone skull on the front of the capital (seen by the run camera above the plinth).
	var kt := SurfaceTool.new()
	kt.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ball(kt, Vector3(0, 2.6, 0.5), Vector3(0.17, 0.16, 0.13), Color(look.skull))
	_ball(kt, Vector3(0, 2.47, 0.53), Vector3(0.1, 0.06, 0.08), Color(look.skull))
	for sx in [-1.0, 1.0]:
		_ball(kt, Vector3(sx * 0.065, 2.6, 0.61), Vector3(0.045, 0.05, 0.03), Color(0.06, 0.04, 0.04))
	kt.generate_normals()
	kt.commit(mesh)
	var bone := StandardMaterial3D.new()
	bone.vertex_color_use_as_albedo = true
	bone.roughness = 0.75
	mesh.surface_set_material(2, bone)
	_meshes[kind] = mesh
	return mesh


static func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.65
	m.roughness = 0.4
	return m


## A turned shape: `prof` = [[radius, y], ...] bottom to top, `segs` sides from `rot`,
## `flutes` grooves `depth` deep. Vertex colour = stone, darker at the foot, moss on top
## faces (a share `moss` of them, by noise).
static func _lathe(st: SurfaceTool, prof: Array, segs: int, rot: float, flutes: int, depth: float, col: Color, moss: float, moss_col: Color) -> void:
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		for s in segs:
			var a0 := rot + TAU * float(s) / segs
			var a1 := rot + TAU * float(s + 1) / segs
			var v := [_ring(p0, a0, flutes, depth), _ring(p0, a1, flutes, depth), _ring(p1, a1, flutes, depth), _ring(p1, a0, flutes, depth)]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k: int in tri:
					var pos: Vector3 = v[k]
					st.set_color(_tone(pos, col, moss, moss_col, float(p1[0]) < float(p0[0]) - 0.02 or (i == prof.size() - 2 and float(p1[0]) == 0.0)))
					st.add_vertex(pos)


static func _ring(p: Array, a: float, flutes: int, depth: float) -> Vector3:
	var r := float(p[0])
	if flutes > 0:
		r -= depth * pow(maxf(0.0, cos(a * flutes)), 2.0)
	return Vector3(cos(a) * r, float(p[1]), sin(a) * r)


## Stone colour at a point: dark at the foot (grime), lighter up top, moss on top faces.
static func _tone(p: Vector3, col: Color, moss: float, moss_col: Color, up: bool) -> Color:
	var k := lerpf(0.55, 1.05, smoothstep(0.0, 1.6, p.y))
	var c := col * k
	c.a = 1.0
	if moss > 0.0:
		var h := fposmod(sin(p.x * 12.9 + p.z * 78.2 + p.y * 37.7) * 43758.5, 1.0)
		var foot := 1.0 - smoothstep(0.0, 0.9, p.y)
		var m := clampf((0.6 if up else 0.0) + foot * 0.8, 0.0, 1.0) * moss * (0.6 + 0.4 * h)
		c = c.lerp(moss_col, m)
	return c


## A squashed sphere of triangles at `c` with radii `r`.
static func _ball(st: SurfaceTool, c: Vector3, r: Vector3, col: Color) -> void:
	var rings := 6
	var segs := 10
	for i in rings:
		var t0 := PI * float(i) / rings
		var t1 := PI * float(i + 1) / rings
		for s in segs:
			var a0 := TAU * float(s) / segs
			var a1 := TAU * float(s + 1) / segs
			var q := [_sph(t0, a0), _sph(t0, a1), _sph(t1, a1), _sph(t1, a0)]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k: int in tri:
					st.set_color(col)
					st.add_vertex(c + (q[k] as Vector3) * r)


static func _sph(t: float, a: float) -> Vector3:
	return Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))


const STONE := """
shader_type spatial;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vn(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float g = vn(wp * vec3(5.0, 2.2, 5.0)) * 0.6 + vn(wp * 13.0) * 0.4;
	// Thin dark cracks where a slow noise crosses its middle.
	float cr = 1.0 - smoothstep(0.0, 0.03, abs(vn(wp * vec3(2.4, 1.1, 2.4) + 7.0) - 0.5));
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float up = smoothstep(-0.2, 0.9, nw.y);
	vec3 c = COLOR.rgb * (0.8 + 0.34 * g) * (1.0 - 0.5 * cr);
	c *= mix(0.82, 1.08, up);
	ALBEDO = c;
	ROUGHNESS = 0.93;
	SPECULAR = 0.12;
}
"""


# ---------------------------------------------------------------- banners

## A cloth banner hanging from `parent` at `at` (its top), `size` = width and height.
static func banner(parent: Node3D, at: Vector3, kind: String, size := Vector2(0.95, 1.75)) -> void:
	var cloth: Color = CLOTH.get(kind, CLOTH.bone)
	var q := QuadMesh.new()
	q.size = size
	q.subdivide_depth = 8
	q.subdivide_width = 2
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _banner_mat(cloth, size)
	mi.position = at + Vector3(0, -size.y * 0.5, 0.06)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	# The gold rod it hangs from, with a knob at each end.
	var gold := _metal(Color(0.95, 0.72, 0.3))
	var rod := U.cylinder(parent, 0.035, size.x + 0.24, gold, at + Vector3(-(size.x + 0.24) * 0.5, 0.0, 0.08))
	rod.rotation.z = -PI / 2
	for sx in [-1.0, 1.0]:
		U.sphere(parent, 0.065, gold, at + Vector3(sx * (size.x * 0.5 + 0.13), 0.0, 0.08))


static func _banner_mat(cloth: Color, size: Vector2) -> ShaderMaterial:
	var key := [cloth, size]
	if _banner_mats.has(key):
		return _banner_mats[key]
	if _banner_shader == null:
		_banner_shader = Shader.new()
		_banner_shader.code = BANNER
	var m := ShaderMaterial.new()
	m.shader = _banner_shader
	m.set_shader_parameter("cloth", Vector3(cloth.r, cloth.g, cloth.b))
	m.set_shader_parameter("size", size)
	_banner_mats[key] = m
	return m


const BANNER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 cloth = vec3(0.55, 0.08, 0.1);
uniform vec2 size = vec2(0.95, 1.75);
varying float sway;
void vertex() {
	float down = 0.5 - VERTEX.y / size.y;   // 0 at the rod, 1 at the hem
	float k = clamp(down, 0.0, 1.0);
	sway = sin(TIME * 1.3 + VERTEX.y * 2.0 + NODE_POSITION_WORLD.x) * k;
	VERTEX.z += sway * 0.05 + sin(VERTEX.x * 9.0) * 0.015;
	VERTEX.x += sway * 0.02 * k;
}
float circ(vec2 p, vec2 c, float r) {
	return 1.0 - smoothstep(r - 0.008, r + 0.008, length(p - c));
}
float box(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	return 1.0 - smoothstep(-0.008, 0.008, max(d.x, d.y));
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * size.x, UV.y * size.y);   // metres, from the top middle
	// The swallowtail hem: a V cut up into the bottom.
	float tail = size.y - 0.32 + abs(p.x) * 0.75;
	if (p.y > tail) {
		discard;
	}
	vec3 c = cloth;
	// Folds: light and dark stripes down the cloth, and a darker hem.
	c *= 0.78 + 0.3 * (0.5 + 0.5 * sin(p.x * 14.0 + 0.6));
	c *= 1.0 - 0.3 * smoothstep(tail - 0.35, tail, p.y);
	// Gold border, inset.
	float edge = min(size.x * 0.5 - abs(p.x), tail - p.y);
	float border = smoothstep(0.035, 0.045, edge) * (1.0 - smoothstep(0.075, 0.085, edge));
	border = max(border, step(p.y, 0.07));   // (and a gold band along the top, at the rod)
	vec3 gold = vec3(0.95, 0.72, 0.3);
	c = mix(c, gold, clamp(border, 0.0, 1.0));
	// The crowned skull of the Bone Chain.
	vec2 s = p - vec2(0.0, size.y * 0.42);
	float skull = circ(s, vec2(0.0, -0.03), 0.2) + box(s, vec2(0.0, 0.15), vec2(0.1, 0.07));
	skull = clamp(skull, 0.0, 1.0);
	float holes = circ(s, vec2(-0.075, 0.0), 0.055) + circ(s, vec2(0.075, 0.0), 0.055)
		+ circ(s, vec2(0.0, 0.085), 0.025) + box(s, vec2(-0.033, 0.19), vec2(0.008, 0.035)) + box(s, vec2(0.033, 0.19), vec2(0.008, 0.035));
	vec3 bonec = vec3(0.95, 0.9, 0.78);
	c = mix(c, bonec, skull);
	c = mix(c, cloth * 0.35, clamp(holes, 0.0, 1.0) * skull);
	// The crown: a band and three points over the skull.
	float crown = box(s, vec2(0.0, -0.24), vec2(0.17, 0.035));
	for (int i = -1; i <= 1; i++) {
		vec2 t = s - vec2(float(i) * 0.13, -0.29);
		float w = 0.055 * (1.0 - clamp(-t.y / 0.13, 0.0, 1.0));
		crown += step(abs(t.x), w) * step(-0.13, t.y) * step(t.y, 0.0);
		crown += circ(s, vec2(float(i) * 0.13, -0.43), 0.025);
	}
	c = mix(c, gold, clamp(crown, 0.0, 1.0));
	// Cloth weave.
	c *= 0.94 + 0.06 * sin(p.y * 260.0) * sin(p.x * 260.0);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
"""
