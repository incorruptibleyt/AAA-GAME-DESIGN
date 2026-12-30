class_name HuntChase
extends Node3D
## The Hunt Master outfit's own (build 986, Hunter's Week): three ghost pups run after a
## Jackalope round and round the feet of whoever wears it, and never catch it. One leap is
## sculpted (tools/blender/code_sculpt/lantern/master.py: QPup, QHare); the shader below runs
## it: the legs gather and stretch, the back rocks, and the body bends along the ring.
## In a crowded fight (`busy`, Calm) they slip away, so the floor round the hero stays clear.

const RING := 1.04
const PUP := 0.300
const HARE := 0.360
const RUN := """
shader_type spatial;
global uniform float busy;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear_mipmap;
uniform float ring = 1.0;
uniform float size = 0.3;
uniform float belly = 0.7;
uniform float first = 0.0;    // how far behind the hare the first of them runs (turns of the ring, in radians)
uniform vec3 shine : source_color = vec3(0.45, 1.0, 0.82);
uniform float ghost = 1.0;
void vertex() {
	float i = float(INSTANCE_ID);
	float t = TIME * 11.0 + i * 1.7 + first * 3.0;
	vec3 v = VERTEX;
	float low = clamp((belly - v.y) / belly, 0.0, 1.0);
	float gather = 0.5 - 0.5 * cos(t);
	v.z -= clamp(v.z * 6.0, -1.0, 1.0) * low * 0.62 * gather;        // the legs come in under it
	v.y += v.z * 0.17 * sin(t);                                      // the back rocks
	v.y += 0.26 * max(sin(t * 0.5 + 0.6) * sin(t * 0.5 + 0.6), 0.0) * (1.0 - 0.3 * gather);
	float s = size * (1.0 - smoothstep(0.35, 0.8, busy));
	float gap = first + i * 0.56 + (i + first) * 0.09 * sin(TIME * 1.1 + i * 2.0);
	float a = TIME * 2.15 - gap;
	float r = ring + 0.07 * sin(TIME * 1.7 + i * 2.4) - v.x * s;
	a += v.z * s / ring;
	vec3 ahead = vec3(cos(a), 0.0, -sin(a));
	vec3 inward = vec3(-sin(a), 0.0, -cos(a));
	VERTEX = vec3(sin(a) * r, v.y * s, cos(a) * r);
	NORMAL = normalize(inward * NORMAL.x + vec3(0.0, 1.0, 0.0) * NORMAL.y + ahead * NORMAL.z);
	TANGENT = normalize(inward * TANGENT.x + vec3(0.0, 1.0, 0.0) * TANGENT.y + ahead * TANGENT.z);
	BINORMAL = normalize(inward * BINORMAL.x + vec3(0.0, 1.0, 0.0) * BINORMAL.y + ahead * BINORMAL.z);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	NORMAL_MAP = texture(nrm, UV).rgb;
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = c * mix(1.0, 0.75, ghost);
	ROUGHNESS = 0.7;
	SPECULAR = 0.2;
	EMISSION = texture(glow, UV).rgb * 0.8 + shine * edge * mix(0.12, 0.55, ghost);
}
"""

static var _run: Shader


static func _mat(hare: bool) -> ShaderMaterial:
	if _run == null:
		_run = Shader.new()
		_run.code = RUN
	var flat := LanternDress.sheet(false, "hunter")
	var m := ShaderMaterial.new()
	m.shader = _run
	m.set_shader_parameter("tex", flat.albedo_texture)
	m.set_shader_parameter("nrm", flat.normal_texture)
	m.set_shader_parameter("glow", flat.emission_texture)
	m.set_shader_parameter("ring", RING)
	m.set_shader_parameter("size", HARE if hare else PUP)
	m.set_shader_parameter("belly", 0.42 if hare else 0.86)
	m.set_shader_parameter("first", 0.0 if hare else 0.86)
	m.set_shader_parameter("ghost", 0.0 if hare else 1.0)
	m.set_shader_parameter("shine", Color(1.0, 0.75, 0.3) if hare else Color(0.45, 1.0, 0.82))
	return m


func _init() -> void:
	name = "OutfitChase"   # (OutfitShapes.strip takes it off with the rest)
	for hare: bool in [true, false]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = LanternDress.part("QHare" if hare else "QPup", "hunter")
		mm.instance_count = 1 if hare else 3
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Hare" if hare else "Pups"
		mi.multimesh = mm
		mi.material_override = _mat(hare)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1.6, -0.1, -1.6), Vector3(3.2, 1.2, 3.2))   # (the shader moves them)
		mi.set_meta("fx", true)
		add_child(mi)
