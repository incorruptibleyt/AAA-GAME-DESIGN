class_name CinderSkeleton
extends Enemy
## Ember Catacomb floors only. A charred skeleton with glowing cracks, black horns and a
## burning skull, that runs at you leaving patches of fire behind it, and bursts into a
## bigger one when it dies. Kill it fast, keep moving, and don't stand in the flames.

var _drop := 0.9
var _flame: MeshInstance3D
static var _char_mat: ShaderMaterial
static var _boss_mat: ShaderMaterial
## One pair of shaders for both looks, so the Colossus needs no new shader compile mid-fight.
static var _shaders: Array[Shader] = []


func _setup() -> void:
	die_sound = "die_cinder"
	init_health(30.0)
	move_speed = 3.1
	contact_damage = 10.0
	swipe_time = 0.5 if Game.floor_num == 1 else 0.4   # a short warning before each swipe
	radius = 0.45
	center_height = 0.9
	var look := bones(Art.SKELETON_MINION, 1.75, Color(1.0, 0.6, 0.15))
	look.overlay = _charred()
	look.horns = true
	look.accent = Color(0.5, 0.2, 0.1)
	# Bare burnt bones: no cloak, so it doesn't look like a plain Skeleton.
	look.hide = ["Skeleton_Minion_Cloak"]
	# Version 346 (visual review fix 7): lean and long-armed, crouched to spring, with
	# tongues of flame along its back and shoulders.
	look.shape = {"scale": {"chest": 0.88, "upperarm.l": 1.3, "upperarm.r": 1.3, "upperleg.l": 1.1, "upperleg.r": 1.1},
		"turn": {"spine": Vector3(18, 0, 0), "head": Vector3(-14, 0, 0)}}
	look.parts = "embers"
	make_visual(look)
	_dress()


## Burnt black bones with cracks of fire that pulse: a darkening pass, then the glow.
## `boss` (the Cinder Colossus): lighter scorched bones, brighter cracks and a hot glowing
## rim, so the giant reads clearly against the dark red lava floor instead of as a black blob.
static func _charred(boss := false) -> ShaderMaterial:
	if boss and _boss_mat:
		return _boss_mat
	if not boss and _char_mat:
		return _char_mat
	if _shaders.is_empty():
		_shaders = _make_shaders()
	var mat := ShaderMaterial.new()
	mat.shader = _shaders[0]
	var cracks := ShaderMaterial.new()
	cracks.shader = _shaders[1]
	mat.next_pass = cracks
	if boss:
		mat.set_shader_parameter("shade", Vector3(0.62, 0.5, 0.46))
		cracks.set_shader_parameter("crack_power", 2.6)
		cracks.set_shader_parameter("rim", 0.9)
		_boss_mat = mat
	else:
		_char_mat = mat
	return mat


static func _make_shaders() -> Array[Shader]:
	var dark := Shader.new()
	dark.code = """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back;
uniform vec3 shade = vec3(0.3, 0.22, 0.2);
void fragment() {
	ALBEDO = shade;
}
"""
	var glow := Shader.new()
	glow.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec4 glow : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform float crack_power = 1.8;
uniform float rim = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.72, 0.28, 1.0);
varying vec3 p;
void vertex() {
	p = VERTEX;
}
float h(vec3 q) {
	return fract(sin(dot(q, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float vn(vec3 q) {
	vec3 i = floor(q);
	vec3 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float n = vn(p * 6.0) * 0.65 + vn(p * 13.0) * 0.35;
	float crack = smoothstep(0.86, 0.97, 1.0 - abs(n * 2.0 - 1.0));
	float pulse = 0.7 + 0.3 * sin(TIME * 3.0 + p.y * 4.0);
	ALBEDO = glow.rgb * (crack * crack_power + 0.06) * pulse;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO += rim_color.rgb * edge * rim * (0.85 + 0.15 * pulse);
}
"""
	return [dark, glow]


func _dress() -> void:
	var skel := Art._find_skeleton(visual)
	if skel == null or skel.find_bone("head") < 0:
		return
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	var horn_mat := U.mat(Color(0.1, 0.07, 0.06), 0.6)
	for side in [-1.0, 1.0]:
		if FoeSculpt.has("cinder_skeleton"):
			break   # (art overhaul: the sculpt has its own horns; the code flame stays)
		var horn := U.capsule(att, 0.07, 0.5, horn_mat, Vector3(side * 0.42, 0.85, -0.05))
		horn.rotation.z = -side * 0.55
	# The skull burns.
	_flame = Fx.flame(att, Vector2(0.75, 1.1), Vector3(0, 0.75, 0))
	glow_eyes(Color(1.0, 0.96, 0.7), 0.11)   # (v475: white-hot eyes in the charred skull)


func _think(hero: Hero, delta: float) -> void:
	var to := hero.global_position - global_position
	to.y = 0.0
	walk(to, delta)
	_drop -= delta
	if _drop <= 0.0:
		_drop = 1.1
		FirePatch.spawn(global_position, 0.9, 3.0)
	if randf() < delta * 4.0:
		Fx.magic(center(), Color(1, 0.5, 0.15), 3)


func _on_death() -> void:
	super._on_death()
	Sfx.play("ignite", 0.55)   # (v251: under its own death, embers hissing out)
	if _flame:
		_flame.create_tween().tween_property(_flame, "scale", Vector3.ZERO, 0.4)
	Fx.magic(center(), Color(1, 0.55, 0.15), 24)
	FirePatch.spawn(global_position, 1.4, 3.5)
