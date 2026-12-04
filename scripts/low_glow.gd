class_name LowGlow
extends RefCounted
## Version 633 (12-critic review of 609, fix 6 part 3): "Low drops the bloom, so gold loses
## its sheen and the centre pieces and fires go flat". On Low (and Low · 30 FPS) the screen
## has no glow pass; here each fire and each glowing part of a centre piece gets a halo card
## instead: one small quad turned to the camera, added on top, white-hot at its middle and
## fading out through the thing's own colour. It costs one small draw each, and shows only
## while the glow pass is off (Game._set_graphics shows or hides the whole group).

const GROUP := "low_halo"

static var _quad: QuadMesh
static var _shader: Shader
static var _mats := {}


## A halo `size` metres across at `at` (in `parent`'s space), in `col`; its alpha is its strength.
## `push`: metres it is drawn toward the camera (a flame's, so the thing it sits in doesn't cut
## it); less than 0 sets it back behind the thing, which then hides its middle (see scan).
static func halo(parent: Node3D, at: Vector3, size: float, col: Color, push := 0.35) -> MeshInstance3D:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	mi.material_override = _mat(col, push)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3.ONE * size
	mi.add_to_group(GROUP)
	mi.visible = not Game._high_graphics
	parent.add_child(mi)
	return mi


static func _mat(col: Color, push := 0.35) -> ShaderMaterial:
	var key := col.to_html() + "/%.2f" % push
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color;
uniform float push = 0.35;
varying float seed;

void vertex() {
	seed = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 1.7;
	// turned to the camera, keeping the scale it was given (with its parents')
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	// a little toward the camera, so the thing it sits in doesn't cut it in half (or set back
	// behind it: v638)
	MODELVIEW_MATRIX[3].z += push;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	// a soft bell, like the glow pass's own bleed, reaching nothing at the card's edge
	float fall = max((exp(-4.0 * r * r) - 0.0183) / 0.9817, 0.0);
	float core = 1.0 - smoothstep(0.0, 0.3, r);
	float breathe = 0.92 + 0.08 * sin(TIME * 2.3 + seed);
	vec3 c = mix(col.rgb, vec3(1.0, 0.96, 0.86), core * 0.6);
	ALBEDO = c * fall * col.a * breathe * 1.5;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("push", push)
	m.render_priority = 1
	_mats[key] = m
	return m


## Halos on the glowing parts of a baked mesh (its surfaces with an emissive material), at
## most `most` of them, the brightest first: the centre pieces' candles, coals, crystals, eyes.
## Version 638 (12-critic review of 633, a step-back of 633: "the halo card washes out the
## centre piece instead of glowing behind it: the F5 sarcophagus goes pale yellow, the F1
## throne's skull flat white in a square of light"): each halo is set back behind its part,
## smaller and softer, so the part keeps its own colours and the glow shows round it.
static func scan(mi: MeshInstance3D, most := 4) -> void:
	var mesh := mi.mesh as ArrayMesh
	if mesh == null:
		return
	var found := []
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as StandardMaterial3D
		if m == null or not m.emission_enabled or m.emission_energy_multiplier < 0.8:
			continue
		var verts: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		if verts.is_empty():
			continue
		var box := AABB(verts[0], Vector3.ZERO)
		for v in verts:
			box = box.expand(v)
		found.append({"box": box, "col": m.emission, "k": m.emission_energy_multiplier})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.k) > float(b.k))
	for f: Dictionary in found.slice(0, most):
		var box: AABB = f.box
		var size := clampf(maxf(box.size.x, box.size.z) * 1.8 + 0.6, 0.8, SCAN_MAX)
		var c: Color = f.col
		halo(mi, box.get_center(), size, Color(c.r, c.g, c.b, SCAN_A), SCAN_PUSH)


const SCAN_MAX := 2.4    # (v633: 3.6)
const SCAN_A := 0.6      # (v633: 0.8)
const SCAN_PUSH := -0.3  # (v633: 0.35 toward the camera, over the part)


## Shows the halos while the glow pass is off.
static func set_high(tree: SceneTree, high: bool) -> void:
	tree.call_group(GROUP, "set_visible", not high)
