class_name TavernFront
extends Node3D
## The front half of the Bone Tavern, the part only a hero walking in it sees (Dec 22 2026,
## Jesse: "it has to be done well.. its where u spawn"): the way in from the snow with windows
## on both sides, tables for the resting heroes, a cartwheel of candles under the roof beams,
## torches, barrels and banners along the walls, and a tall mirror that shows the hero you are
## (through whose eyes you look) in the look you gave them. Its plain shapes are merged with the
## room's own (BoneTavern._batch).

const TABLES := [Vector3(-3.3, 0, 1.2), Vector3(3.3, 0, 1.0), Vector3(3.9, 0, 3.5)]
const DOOR := Vector2(1.5, 2.25)    # the way in
const WHEEL := Vector3(0.2, 3.55, 1.1)
const DEEP := 2.3                   # the mirror's room behind the wall

var _t: BoneTavern
var _leaf: Node3D                   # the front door's leaf, on its hinges
var _leaf_open := 0.0
var _draught: CPUParticles3D
var _cold: OmniLight3D
var _flames: Array[Transform3D] = []
var _clock := 0.0
var _foot: Sprite3D
var _snow := false


func build(t: BoneTavern) -> void:
	_t = t
	_shell()
	_way_in()
	_tables()
	_wheel()
	_walls()
	_mirror()
	_light_flames()


func _shell() -> void:
	var beam := _t._mat("beam")
	var z1 := BoneTavern.FRONT_IN
	var w := BoneTavern.HALF_W
	var mid := (z1 + BoneTavern.BACK) * 0.5
	_t._box(Vector3(w * 2.0, 0.1, z1 - BoneTavern.BACK), Vector3(0, BoneTavern.ROOF_IN, mid), _t._mat("panel"))
	for z in [0.9, 3.3]:
		_t._box(Vector3(w * 2.0, 0.36, 0.34), Vector3(0, 6.2, z), beam)
	# struts from the wall posts up to the beams
	for s in [-1.0, 1.0]:
		for z in [-1.6, 0.9, 3.3]:
			_t._box(Vector3(0.2, 1.7, 0.2), Vector3(s * (w - 0.55), 5.5, z), beam, Vector3(0, 0, s * -0.75))


## The front wall: the oak door you came in by, a window on the snowy village each side of it.
func _way_in() -> void:
	var z := BoneTavern.FRONT_IN
	var w := BoneTavern.HALF_W
	var high := BoneTavern.HIGH
	var plaster := _t._mat("plaster")
	var beam := _t._mat("beam")
	var panel := _t._mat("panel")
	var half := DOOR.x * 0.5
	_t._box(Vector3(w * 2.0, high - DOOR.y, 0.3), Vector3(0, (high + DOOR.y) * 0.5, z + 0.15), plaster)
	for s in [-1.0, 1.0]:
		var run := w - half
		_t._box(Vector3(run, DOOR.y, 0.3), Vector3(s * (half + run * 0.5), DOOR.y * 0.5, z + 0.15), plaster)
		_t._box(Vector3(run, 1.0, 0.08), Vector3(s * (half + run * 0.5), 0.5, z - 0.04), panel)
		_t._box(Vector3(run, 0.16, 0.16), Vector3(s * (half + run * 0.5), 1.05, z - 0.08), beam)
		_t._box(Vector3(0.24, high, 0.24), Vector3(s * (half + 0.12), high * 0.5, z - 0.1), beam)
		_t._box(Vector3(0.24, high, 0.22), Vector3(s * 4.5, high * 0.5, z - 0.1), beam)
		_t._window(Vector3(s * 2.75, 1.35, z - 0.02), Vector2(1.5, 1.5), PI)
	_t._box(Vector3(DOOR.x + 0.7, 0.26, 0.3), Vector3(0, DOOR.y + 0.12, z - 0.12), beam)
	_t._box(Vector3(w * 2.0, 0.3, 0.3), Vector3(0, 5.7, z - 0.15), beam)
	# outside: the village street under the same sky as the windows, seen when the door blows open
	var view := MeshInstance3D.new()
	var vq := QuadMesh.new()
	vq.size = Vector2(11.0, 6.0)
	view.mesh = vq
	var vm := ShaderMaterial.new()
	var vs := Shader.new()
	vs.code = STREET_CODE
	vm.shader = vs
	for k in ["sky_top", "sky_low", "night", "snow"]:
		vm.set_shader_parameter(k, _t._window_mat.get_shader_parameter(k))
	view.material_override = vm
	view.position = Vector3(0, 2.6, z + 4.6)
	view.rotation.y = PI
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	_snow = float(_t._window_mat.get_shader_parameter("snow")) > 0.5
	var ground := Color(0.62, 0.7, 0.92) if float(_t._window_mat.get_shader_parameter("snow")) > 0.5 else Color(0.2, 0.24, 0.17)
	ground = ground * lerpf(1.0, 0.62, float(_t._window_mat.get_shader_parameter("night")))
	ground.a = 1.0
	_t._box(Vector3(11.0, 0.06, 4.2), Vector3(0, 0.0, z + 2.52), U.unlit(ground))
	_t._box(Vector3(DOOR.x + 0.2, 0.1, 0.42), Vector3(0, 0.0, z + 0.24), beam)   # (the doorstep)
	# the leaf: broad planks, two iron bands with studs, a ring
	_leaf = Node3D.new()
	_leaf.position = Vector3(-half, 0, z + 0.02)
	add_child(_leaf)
	var oak := _t._mat("door")
	var iron := U.mat(Color(0.17, 0.16, 0.18), 0.45)
	var n := 5
	for i in n:
		var pw := DOOR.x / n
		_part(Vector3(pw - 0.012, DOOR.y - 0.03 - 0.012 * (i % 2), 0.09), Vector3(pw * (i + 0.5), DOOR.y * 0.5, 0), oak)
	for y in [0.45, 1.75]:
		_part(Vector3(DOOR.x - 0.14, 0.11, 0.03), Vector3(DOOR.x * 0.5 - 0.05, y, -0.06), iron)
		for i in n:
			_part(Vector3(0.05, 0.05, 0.03), Vector3(DOOR.x / n * (i + 0.5), y, -0.08), iron)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.06
	tm.outer_radius = 0.085
	tm.rings = 14
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = iron
	ring.position = Vector3(DOOR.x - 0.2, 1.05, -0.09)
	ring.rotation.x = PI * 0.5
	ring.set_meta("moves", true)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaf.add_child(ring)
	# a mat to wipe the bones off on, and boots' snow melting on it
	_t._box(Vector3(1.5, 0.025, 0.85), Vector3(0, 0.013, z - 0.62), U.mat(Color(0.34, 0.2, 0.1), 0.95))
	_t._box(Vector3(1.34, 0.03, 0.69), Vector3(0, 0.014, z - 0.62), U.mat(Color(0.5, 0.33, 0.17), 0.95))
	_draught = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	_draught.mesh = q
	_draught.emitting = false
	_draught.amount = 60
	_draught.lifetime = 1.8
	_draught.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_draught.emission_box_extents = Vector3(half * 0.8, DOOR.y * 0.45, 0.1)
	_draught.direction = Vector3(0.1, -0.1, -1)
	_draught.spread = 18.0
	_draught.initial_velocity_min = 1.4
	_draught.initial_velocity_max = 3.0
	_draught.gravity = Vector3(0, -0.6, 0)
	_draught.position = Vector3(0, DOOR.y * 0.5, z + 0.3)
	add_child(_draught)
	_cold = OmniLight3D.new()
	_cold.light_color = Color(0.55, 0.7, 1.0)
	_cold.light_energy = 0.0
	_cold.omni_range = 4.5
	_cold.shadow_enabled = false
	_cold.position = Vector3(0, 1.4, z - 0.5)
	add_child(_cold)


func _part(size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := U.box(_leaf, size, mat, at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("moves", true)   # (not merged with the room)


## The door blows open a crack, snow and all, and bangs shut again.
func open_door() -> void:
	if _leaf_open > 0.0:
		return
	_leaf_open = 0.01
	Sfx.play("door", 0.9, 1.25)
	if _snow:
		_draught.restart()
		_draught.emitting = true
	var tw := create_tween()
	tw.tween_property(self, "_leaf_open", 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.5)
	tw.tween_callback(func(): _draught.emitting = false)
	tw.tween_property(self, "_leaf_open", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Sfx.play("door", 1.0, 0.9))


func _tables() -> void:
	_t._table(TABLES[0], [Vector3(0.95, 0, -0.1), Vector3(0.1, 0, 0.75)])
	_t._table(TABLES[1], [Vector3(-0.95, 0, 0.1), Vector3(0.0, 0, -0.75)])
	_t._table(TABLES[2], [Vector3(-0.95, 0, 0.1), Vector3(0.95, 0, -0.1)])
	for t: Vector3 in TABLES:   # (the candles on them are lit)
		_flame(t + Vector3(0.312, 1.055, -0.063), 0.15)
		_flame(t + Vector3(0.313, 0.97, 0.007), 0.13)
	# (a chest by the fire's side of the mirror, for a seat)
	_t._prop("chest", Vector3(5.5, 0, 0.35), 0.62, -PI * 0.5)


## A cartwheel hung on chains under the beams, a candle on every spoke's end.
func _wheel() -> void:
	var beam := _t._mat("beam")
	var iron := U.mat(Color(0.17, 0.16, 0.18), 0.45)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 0.92
	tm.rings = 28
	tm.ring_segments = 6
	rim.mesh = tm
	rim.material_override = beam
	rim.position = WHEEL
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_t.add_child(rim)
	U.cylinder(_t, 0.13, 0.16, beam, WHEEL)
	var wax := U.mat(Color(0.93, 0.86, 0.7), 0.7, 0.25)
	for i in 6:
		var a := TAU * i / 6.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		_t._box(Vector3(0.78, 0.06, 0.07), WHEEL + d * 0.45, beam, Vector3(0, -a, 0))
		U.cylinder(_t, 0.07, 0.03, iron, WHEEL + d * 0.85 + Vector3(0, 0.08, 0))
		U.cylinder(_t, 0.035, 0.15, wax, WHEEL + d * 0.85 + Vector3(0, 0.16, 0))
		_flame(WHEEL + d * 0.85 + Vector3(0, 0.235, 0), 0.24)
	_t._chain(WHEEL + Vector3(0, 0.05, 0), Vector3(WHEEL.x, 6.1, WHEEL.z), 0.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.76, 0.46)
	l.light_energy = 2.3
	l.omni_range = 8.0
	l.omni_attenuation = 0.8
	l.shadow_enabled = false
	l.position = WHEEL + Vector3(0, -0.25, 0)
	add_child(l)


## A flame `size` metres tall standing on `at` (all of them are drawn in one go: _light_flames).
func _flame(at: Vector3, size: float) -> void:
	_flames.append(Transform3D(Basis.from_scale(Vector3.ONE * size), at + Vector3(0, size * 0.5, 0)))


func _light_flames() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)   # (the glow round it reaches out as far as the flame is tall)
	var sh := Shader.new()
	sh.code = FLAME_CODE
	var m := ShaderMaterial.new()
	m.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = _flames.size()
	for i in _flames.size():
		mm.set_instance_transform(i, _flames[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _walls() -> void:
	var w := BoneTavern.HALF_W
	var z1 := BoneTavern.FRONT_IN
	# torches between the posts, each with its own pool of light
	for p: Array in [[Vector3(-w + 0.05, 1.55, 2.3), PI * 0.5], [Vector3(w - 0.05, 1.55, 2.3), -PI * 0.5]]:
		_t._prop("torch_mounted", p[0], 0.62, p[1])
		var out := Vector3(0.24 if p[0].x < 0.0 else -0.24, 0, 0)
		_flame(p[0] + out * 0.6 + Vector3(0, 0.5, 0), 0.5)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.66, 0.34)
		l.light_energy = 1.5
		l.omni_range = 4.4
		l.shadow_enabled = false
		l.position = p[0] + out * 2.2 + Vector3(0, 0.75, 0)
		add_child(l)
	_t._prop("banner_patternA_green", Vector3(-w + 0.06, 2.5, 3.9), 1.7, PI * 0.5)
	_t._prop("banner_patternA_red", Vector3(w - 0.06, 2.5, 3.7), 1.7, -PI * 0.5)
	_t._prop("banner_patternA_blue", Vector3(-w + 0.06, 2.6, -0.2), 1.6, PI * 0.5)
	# the corners by the door: barrels, crates and a keg waiting to go behind the bar
	_t._prop("barrel_large", Vector3(-5.5, 0, 4.5), 1.0, 0.3)
	_t._prop("barrel_large", Vector3(-4.65, 0, 4.65), 0.92, 1.1)
	_t._prop("barrel_small", Vector3(-5.45, 1.0, 4.5), 0.5, 0.6)
	_t._prop("barrel_small_stack", Vector3(-5.45, 0, -0.35), 1.1, 0.4)
	_t._prop("crates_stacked", Vector3(5.45, 0, 4.4), 1.25, -0.3)
	_t._prop("box_small_decorated", Vector3(4.6, 0, 4.7), 0.45, 0.5)
	_t._prop("sword_shield_broken", Vector3(0, 2.75, z1 - 0.1), 1.25, PI)


## The mirror: an opening in the right-hand wall in a gold frame, with a dim room behind it where
## the hero stands and moves as their own reflection (TavernWalk puts them there), under a sheen
## of old glass.
func _mirror() -> void:
	var x := BoneTavern.HALF_W
	var z := BoneTavern.MIRROR_Z
	var size := BoneTavern.MIRROR
	var gold := U.mat(Color(0.86, 0.62, 0.24), 0.35, 0.1)
	for s in [-1.0, 1.0]:
		_t._box(Vector3(0.14, size.y + 0.26, 0.11), Vector3(x - 0.06, 0.12 + size.y * 0.5, z + s * (size.x * 0.5 + 0.02)), gold)
	for y in [0.1, 0.12 + size.y]:
		_t._box(Vector3(0.15, 0.13, size.x + 0.26), Vector3(x - 0.06, y, z), gold)
	_t._box(Vector3(0.13, 0.16, 0.5), Vector3(x - 0.06, 0.28 + size.y, z), gold)
	# the room in the glass
	var wall := U.unlit(Color(0.2, 0.12, 0.075))
	var side := U.unlit(Color(0.15, 0.09, 0.06))
	_t._box(Vector3(0.05, 3.0, 3.4), Vector3(x + 0.3 + DEEP, 1.5, z), wall)
	for s in [-1.0, 1.0]:
		_t._box(Vector3(DEEP, 3.0, 0.05), Vector3(x + 0.3 + DEEP * 0.5, 1.5, z + s * 1.7), side)
	_t._box(Vector3(DEEP, 0.05, 3.4), Vector3(x + 0.3 + DEEP * 0.5, -0.025, z), U.unlit(Color(0.27, 0.16, 0.09)))
	_t._box(Vector3(DEEP, 0.05, 3.4), Vector3(x + 0.3 + DEEP * 0.5, 3.0, z), side)
	var glow := Sprite3D.new()   # (firelight on its far wall, so the hero stands out against it)
	glow.texture = U.soft_circle()
	glow.pixel_size = 3.0 / maxf(float(glow.texture.get_width()), 1.0)
	glow.modulate = Color(1.0, 0.6, 0.3, 0.42)
	glow.shaded = false
	glow.rotation.y = -PI * 0.5
	glow.position = Vector3(x + 0.25 + DEEP, 1.15, z)
	add_child(glow)
	_foot = Sprite3D.new()   # (the hero's shadow in the glass)
	_foot.texture = U.soft_circle()
	_foot.pixel_size = 1.1 / maxf(float(_foot.texture.get_width()), 1.0)
	_foot.modulate = Color(0, 0, 0, 0.6)
	_foot.shaded = false
	_foot.axis = Vector3.AXIS_Y
	add_child(_foot)
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size.x, size.y)
	pane.mesh = q
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GLASS_CODE
	m.shader = sh
	pane.material_override = m
	pane.rotation.y = -PI * 0.5
	pane.position = Vector3(x - 0.01, 0.12 + size.y * 0.5, z)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)


const STREET_CODE := """
shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
uniform vec3 sky_top : source_color = vec3(0.03, 0.04, 0.1);
uniform vec3 sky_low : source_color = vec3(0.08, 0.08, 0.16);
uniform float night = 1.0;
uniform float snow = 1.0;
float hsh(float n) { return fract(sin(n * 91.7) * 4375.5); }
// a fir: three skirts, one over the other (x from its trunk, y up from its foot, 1 tall)
float fir(vec2 p) {
	float t = p.y < 0.45 ? 0.30 * (1.0 - p.y / 0.62) : (p.y < 0.72 ? 0.25 * (1.0 - (p.y - 0.32) / 0.56) : 0.17 * (1.0 - (p.y - 0.6) / 0.4));
	return step(abs(p.x), t) * step(0.0, p.y) * step(p.y, 1.0);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 11.0, (1.0 - UV.y) * 6.0 - 0.4);   // metres; 0 is the ground
	vec3 c = mix(sky_low, sky_top, smoothstep(0.3, 5.0, p.y));
	vec3 white = mix(vec3(0.24, 0.3, 0.2), vec3(0.72, 0.8, 1.0), snow) * mix(1.0, 0.6, night);
	// stars and a moon
	vec2 g = floor(p * 5.0); vec2 f = fract(p * 5.0) - 0.5;
	c += night * step(0.86, hsh(g.x * 3.1 + g.y * 17.3)) * smoothstep(0.09, 0.0, length(f)) * 0.8;
	float m = length(p - vec2(-1.2, 4.0));
	c += night * (smoothstep(0.34, 0.3, m) * vec3(0.95, 0.93, 0.8) + 0.22 * exp(-m * 1.6) * vec3(0.6, 0.7, 1.0));
	// far hills, then a row of firs
	float hill = 1.15 + 0.35 * sin(p.x * 0.9 + 1.0) + 0.16 * sin(p.x * 2.3);
	c = mix(c, mix(c, white, 0.35), smoothstep(hill + 0.02, hill - 0.02, p.y));
	for (int i = 0; i < 9; i++) {
		float n = float(i);
		float x = -5.0 + n * 1.25 + hsh(n) * 0.6; float h = 1.5 + hsh(n + 4.0) * 1.1;
		vec2 q = vec2((p.x - x) / h, (p.y - 0.15) / h);
		float on = fir(q);
		vec3 tree = mix(vec3(0.05, 0.12, 0.12), vec3(0.1, 0.24, 0.17), 1.0 - night);
		tree = mix(tree, white * 0.85, snow * smoothstep(0.02, 0.12, q.x + 0.06) * 0.55);
		c = mix(c, tree, on);
	}
	// two houses with lit windows and white roofs
	for (int i = 0; i < 2; i++) {
		float x = i == 0 ? -2.3 : 1.75; float w = i == 0 ? 0.95 : 0.8; float h = i == 0 ? 1.0 : 0.85;
		vec2 q = vec2(p.x - x, p.y - 0.05);
		float body = step(abs(q.x), w) * step(q.y, h) * step(0.0, q.y);
		c = mix(c, vec3(0.16, 0.1, 0.09) * mix(2.2, 1.0, night), body);
		float roof = step(h, q.y) * step(abs(q.x), (w + 0.18) * (1.0 - (q.y - h) / 0.85));
		c = mix(c, mix(vec3(0.24, 0.12, 0.1), white, snow), roof);
		vec2 wq = abs(vec2(abs(q.x) - w * 0.48, q.y - h * 0.55)) - vec2(0.14, 0.19);
		float wd = max(wq.x, wq.y);
		c = mix(c, vec3(1.0, 0.72, 0.3) * mix(0.75, 1.15, night), step(wd, 0.0) * step(0.018, abs(abs(q.x) - w * 0.48)));
		c += night * vec3(1.0, 0.55, 0.2) * 0.3 * exp(-max(wd, 0.0) * 6.0);
	}
	c = mix(c, white, smoothstep(0.17 + 0.05 * sin(p.x * 3.0), 0.13 + 0.05 * sin(p.x * 3.0), p.y));
	ALBEDO = c;
}
"""


const FLAME_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying float seed;
void vertex() {
	seed = fract(dot(MODEL_MATRIX[3].xyz, vec3(3.17, 7.71, 1.39)));
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 back = normalize(cross(side, vec3(0.0, 1.0, 0.0)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * s, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(back * s, 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;   // the flame runs from -0.5 to 0.5
	float t = TIME * 7.0 + seed * 40.0;
	float up = clamp(p.y + 0.5, 0.0, 1.2);
	p.x += (sin(t + up * 4.0) * 0.045 + sin(t * 2.3 - up * 6.0) * 0.025) * up;
	float tall = 1.0 + 0.09 * sin(t * 1.3) + 0.05 * sin(t * 3.1);
	float y = up / tall;
	float w = 0.24 * sqrt(clamp(y * 5.0, 0.0, 1.0)) * pow(clamp(1.0 - y, 0.0, 1.0), 0.75);
	float body = smoothstep(w, w * 0.55, abs(p.x)) * step(0.001, w) * step(0.0, p.y + 0.5);
	float core = smoothstep(w * 0.62, w * 0.2, abs(p.x)) * smoothstep(0.72, 0.35, y) * step(0.0, p.y + 0.5);
	float halo = pow(clamp(1.0 - length(vec2(p.x, p.y + 0.12)), 0.0, 1.0), 2.4);
	ALBEDO = vec3(1.0, 0.42, 0.08) * body * 1.1 + vec3(0.7, 0.62, 0.4) * core + vec3(1.0, 0.5, 0.16) * halo * (0.34 + 0.05 * sin(t));
}
"""


const GLASS_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
void fragment() {
	float d = UV.x * 0.9 + UV.y * 0.55;
	float streak = smoothstep(0.10, 0.0, abs(d - 0.42)) * 0.6 + smoothstep(0.03, 0.0, abs(d - 0.60));
	vec2 e = min(UV, 1.0 - UV);
	float edge = smoothstep(0.10, 0.0, min(e.x, e.y));
	ALBEDO = vec3(0.62, 0.78, 1.0) * (0.022 + 0.055 * streak + 0.07 * edge);
}
"""


func _process(delta: float) -> void:
	_clock += delta
	_leaf.rotation.y = 1.3 * _leaf_open + 0.03 * sin(_clock * 26.0) * clampf(_leaf_open * 2.0, 0.0, 1.0)
	_cold.light_energy = 2.4 * _leaf_open
	if is_instance_valid(Game.hero):
		_foot.global_position = Game.hero.global_position + Vector3(0, 0.02, 0)
