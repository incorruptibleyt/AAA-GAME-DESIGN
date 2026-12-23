class_name Reliquary
extends SubViewportContainer
## The Bone Drop's chest (version 137, the chest redesign; it was DropScreen.Chest).
##
## A bone reliquary on a rune-cut stone plinth, bound shut by two iron chains with padlocks.
## Its front is a ribcage between femur corner posts; a horned skull is its lock: the skull's
## head is on the lid and its jaw on the body, so the mouth gapes when the lid opens.
## Closed, it hops now and then and its eyes breathe. Opening, it shakes harder, the chains
## strain and glow in the rarity's colour, cracks of light split the ribs and the runes
## brighten. Open, the chains snap (the links fly), the lid springs back, light pours up
## out of a pile of gold (and gems from Super Rare up) and coins fountain out.
##
## Built from merged meshes (one per material), so it stays about 30 draws on a phone.

var _vp: SubViewport
var _root: Node3D
var _lid: Node3D
## A Moon Casket (the Blood Moon event): black marble veined in gold, crimson, gold trim.
var moon := false

var _relic: ShaderMaterial      # the bone (or marble) of the body and lid
var _horn_mat: ShaderMaterial
var _velvet: StandardMaterial3D
var _trim: StandardMaterial3D
var _chain_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _seam: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _gem_mat: StandardMaterial3D
var _runes: ShaderMaterial
var _rays: ShaderMaterial
var _glow_mat: ShaderMaterial
var _gold: StandardMaterial3D

var _cracks: Array[MeshInstance3D] = []
var _links: MultiMeshInstance3D
var _link_rest: Array[Transform3D] = []
var _link_vel: Array[Vector3] = []
var _link_spin: Array[Vector3] = []
var _locks: Array[Node3D] = []
var _lock_rest: Array[Transform3D] = []
var _pile: Node3D
var _pile_gems: MultiMeshInstance3D
var _beam: MeshInstance3D
var _glow: MeshInstance3D
var _light: OmniLight3D
var _burst: CPUParticles3D
var _burst_mat: StandardMaterial3D
var _coins: CoinSpray
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D

var _open := 0.0
var _opened := false
var _snap := 0.0
## The opening's style (DropScreen.style): 0 the first one; the others are full-screen
## shows (chest_show.gd).
var style := 0
var _clock := 0.0             # seconds this chest has been animated (not the wall clock)
var _cam: Camera3D
## The camera: where it stands, what it looks at, how far it is zoomed in (1 = at rest)
## and how far it leans over. A show moves these; reset() puts them back.
var cam_eye := CAM_EYE
var cam_at := CAM_AT
var cam_zoom := 1.0
var cam_roll := 0.0
## Drawn over the whole screen (set_full): the look point then lands on `anchor` (in this
## control's own points) at rest, or on the screen's middle as `cam_free` goes to 1.
var full := false
var anchor := Vector2.ZERO
var cam_free := 0.0
var _shadow: MeshInstance3D
var _dust: CPUParticles3D
var _link_side: PackedInt32Array = []   # which chain (0 left, 1 right) each link is on
var _chain_t := [-1.0, -1.0]  # seconds since each chain snapped (under 0: still whole)
var _hit := 0.0               # a punch as the rarity climbs (1 fading to 0)
var _jolt := 0.0              # a lurch to one side as a chain snaps
var _yaw := -0.38
var _hover := 0.0
var _sway := 1.0
var _rune_spin := 0.0
var _lift := 0.0
var _lift_to := 0.0
var _tier := 0
## Version 245, Frostfall's Frost Gift (casket_look): a wrapped present in place of the bone
## chest. Gold ribbons snap where the chains would, its lid and bow are blown off and its
## four sides fall open like petals, the gold lying on red velvet inside.
var gift := false
var _bone_body: Node3D
var _lid_bone: Node3D
## Lantern Night's Red Envelope (casket_look): a tall envelope of red silk paper and gold print
## (sculpted, packet.glb) in place of the bone chest. The gold band round its foot and the coin
## that seals it fly off where the chains would snap, and its flap swings up and stays there,
## gold inside, behind what comes out.
var packet := false
var _packet_body: Node3D
var _packet_flap: Node3D
var _packet_gold: Node3D            # the coins and gold boats that crowd its mouth, once open
var _packet_skin: StandardMaterial3D
var _cords: Array = []              # as _ribbons: the band's two halves (0) and the seal (1)
var _gift_body: Node3D
var _gift_lid: Node3D
var _walls: Array[Node3D] = []      # front, right, left, back (each hinged at its foot)
var _ribbons: Array = []            # {mi, side, home, home_xf, rest, vel, spin}
var _rib_t := [-1.0, -1.0]          # seconds since each ribbon snapped (under 0: whole)
var _paper: ShaderMaterial
var _paper_lid: ShaderMaterial
var _ice: StandardMaterial3D
var _seam_mi: MeshInstance3D
var _dust_mat: StandardMaterial3D
## How much the chains (or the Frost Gift's gold ribbons, which would wash out white) glow.
var chain_glow := 1.0

const BODY := Vector3(1.16, 0.56, 0.74)   # the box: width, height, depth
const BASE_Y := 0.07                       # the box's bottom sits on its bone feet
const TOP_Y := BASE_Y + 0.56               # where the lid closes
const LID_R := 0.37                        # the lid is half a barrel this deep...
const LID_SQUASH := 0.62                   # ...and this much as tall
const LID_OPEN := -1.45                    # how far the lid swings back (radians)
const CHAIN_X := 0.36
const PACKET_HINGE := Vector3(0, 0.90, -0.105)   # the Red Envelope's flap is hinged here
const PACKET_OPEN := -2.72                       # ...and stands up behind it this far
const GIFT := Vector3(1.12, TOP_Y, 0.76)   # the Frost Gift's box: width, height, depth
const GIFT_T := 0.05                       # its sides' thickness
const LID_TOP := 0.07                      # its lid's top and bottom (from where it closes)
const LID_BOT := -0.09
const RIBBON := 0.15                       # how wide its ribbons are
const CAM_EYE := Vector3(0, 1.42, 2.95)
const CAM_AT := Vector3(0, 0.8, 0)
## How many points on screen one unit of slope covers at rest: the chest's first picture
## was 560 points tall with a 46 degree lens, and it keeps that size whatever it is drawn in.
const FOCAL := 280.0 / 0.42447


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X if Game.msaa_ok() else Viewport.MSAA_DISABLED   # see Game.msaa_ok
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_vp)
	var cam := Camera3D.new()
	cam.position = CAM_EYE
	cam.fov = 46.0
	_cam = cam
	_vp.add_child(cam)
	cam.look_at_from_position(cam.position, CAM_AT)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.42, 0.38, 0.55)
	env.environment.ambient_light_energy = 0.55
	_vp.add_child(env)
	# Warm torchlight from the upper left, a cool rim from behind, a soft fill from below right.
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.75, 0.6, 0)
	key.light_color = Color(1.0, 0.86, 0.68)
	key.light_energy = 1.05
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.7, 1.5, -1.3)
	rim.omni_range = 4.0
	rim.light_color = Color(0.55, 0.5, 1.0)
	rim.light_energy = 1.8
	_vp.add_child(rim)
	var fill := OmniLight3D.new()
	fill.position = Vector3(1.4, 0.3, 1.6)
	fill.omni_range = 4.0
	fill.light_color = Color(0.9, 0.55, 0.4)
	fill.light_energy = 0.45
	_vp.add_child(fill)
	_materials()
	_build()


# ---------------------------------------------------------------- materials

const RELIC_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 base : source_color = vec3(0.86, 0.79, 0.66);
uniform vec3 deep : source_color = vec3(0.40, 0.31, 0.24);
uniform vec3 vein : source_color = vec3(1.0, 0.75, 0.3);
uniform float marble = 0.0;
uniform float grain = 1.0;
varying vec3 lp;
varying vec3 wp;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
			mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float n = n3(lp * 7.0) * 0.6 + n3(lp * 19.0) * 0.4;
	float streak = n3(lp * 45.0);
	vec3 c = mix(deep, base, smoothstep(0.15, 0.75, n * 0.8 + 0.25));
	c *= 1.0 + (streak - 0.5) * 0.08 * grain;
	// Older and darker toward the floor, as if the crypt's damp has crept up it.
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.45, wp.y));
	float v = 0.0;
	if (marble > 0.5) {
		float w = abs(sin(lp.x * 9.0 + lp.y * 5.0 + n * 7.0));
		v = smoothstep(0.06, 0.0, w);
		c = mix(c, vein, v);
	}
	ALBEDO = c;
	ROUGHNESS = mix(0.62, 0.18, marble) - v * 0.1;
	METALLIC = v * 0.8;
	SPECULAR = mix(0.35, 0.7, marble);
	RIM = 0.35;
	RIM_TINT = 0.6;
	EMISSION = vein * v * 0.35;
}
"""

const RUNE_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float glow = 0.3;
uniform float spin = 0.0;
float h1(float x) { return fract(sin(x * 91.17) * 4373.13); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + spin;
	float lines = smoothstep(0.012, 0.0, abs(r - 0.70)) + smoothstep(0.012, 0.0, abs(r - 0.93));
	// A band of runes between the two circles: each cell a stroke and one of four marks.
	float cells = 28.0;
	float ca = a / 6.2831853 * cells;
	float id = floor(ca);
	float u = fract(ca) - 0.5;
	float v = (r - 0.815) / 0.09;
	float hv = h1(id);
	float rune = 0.0;
	if (abs(v) < 1.0) {
		rune += smoothstep(0.07, 0.0, abs(u + 0.12 * (hv - 0.5)));
		if (hv > 0.25) rune += smoothstep(0.08, 0.0, abs(v - (hv - 0.6) * 1.2)) * step(abs(u), 0.28);
		if (hv > 0.55) rune += smoothstep(0.07, 0.0, abs(u - v * 0.3 - 0.15)) * step(abs(v), 0.7);
		if (hv > 0.8) rune += smoothstep(0.1, 0.06, abs(length(vec2(u, v * 0.35)) - 0.18));
	}
	float halo = smoothstep(1.0, 0.65, r) * smoothstep(0.55, 0.8, r) * 0.25;
	ALBEDO = col.rgb;
	ALPHA = clamp(lines * 0.9 + clamp(rune, 0.0, 1.0) + halo, 0.0, 1.0) * glow;
}
"""

const RAYS_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 0.0;
uniform float front = 1.0;
void fragment() {
	float a = UV.x * 6.2831853;
	float rays = pow(sin(a * 5.0 + TIME * 0.7) * 0.5 + 0.5, 4.0) * 0.8
			+ pow(sin(a * 9.0 - TIME * 1.1 + 1.3) * 0.5 + 0.5, 6.0) * 0.6 + 0.12;
	float up = 1.0 - UV.y;
	float fade = pow(1.0 - up, 1.6) * smoothstep(0.0, 0.08, 1.0 - UV.y);
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = col.rgb * (1.0 + 0.6 * smoothstep(0.6, 1.0, UV.y));
	ALPHA = clamp(rays * fade * edge * power, 0.0, 1.0) * (FRONT_FACING ? front : 1.0);
}
"""

const GLOW_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 0.0;
uniform float dark = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float g = pow(clamp(1.0 - r, 0.0, 1.0), 1.8);
	ALBEDO = mix(col.rgb, vec3(1.0), g * 0.25);
	ALPHA = g * g * power;
}
"""

const SHADOW_CODE := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	ALBEDO = vec3(0.0);
	ALPHA = smoothstep(1.0, 0.35, length(p)) * 0.7;
}
"""

const STONE_CODE := """
shader_type spatial;
varying vec3 lp;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
			mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; }
void fragment() {
	float n = n3(lp * 6.0) * 0.6 + n3(lp * 17.0) * 0.4;
	vec3 c = mix(vec3(0.09, 0.08, 0.11), vec3(0.27, 0.25, 0.3), n);
	// The top's worn edge catches the light.
	c += vec3(0.12, 0.1, 0.12) * smoothstep(0.85, 1.0, NORMAL.y) * smoothstep(0.86, 1.0, length(lp.xz));
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
"""


## Version 245, the Frost Gift's wrapping paper: a print of six-armed snowflakes in foil
## (each turned its own way, with dots between), glitter twinkling in it, and red velvet
## where a vertex is marked (COLOR.r) as the inside. Its faces are flat, so the print is laid
## on each by its local axes.
const PAPER_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 paper : source_color = vec3(0.13, 0.36, 0.84);
uniform vec3 ink : source_color = vec3(0.93, 0.97, 1.0);
uniform vec3 lining : source_color = vec3(0.5, 0.04, 0.07);
uniform float cells = 5.6;
uniform float foil = 0.15;
varying vec3 lp;
varying vec3 ln;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}
float flake(vec2 p) {
	float r = length(p);
	float a = atan(p.y, p.x);
	float s = 1.0471976;
	a = mod(a + s * 0.5, s) - s * 0.5;
	vec2 q = r * vec2(cos(a), abs(sin(a)));
	float d = seg(q, vec2(0.0), vec2(0.36, 0.0));
	d = min(d, seg(q, vec2(0.15, 0.0), vec2(0.23, 0.085)));
	d = min(d, seg(q, vec2(0.25, 0.0), vec2(0.31, 0.06)));
	return d;
}
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 an = abs(ln);
	vec2 uv = an.x > 0.5 ? lp.zy : (an.y > 0.5 ? lp.xz : lp.xy);
	vec2 g = uv * cells;
	float row = floor(g.y);
	g.x += 0.5 * mod(row, 2.0);
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float hv = h2(id + vec2(3.1, 7.7));
	float rot = hv * 6.2831853;
	vec2 fr = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot))) * f;
	float sz = mix(0.75, 1.1, fract(hv * 13.7));
	float aa = length(fwidth(uv)) * cells * 0.7 + 0.004;
	float d = flake(fr / sz) * sz;
	float mark = smoothstep(0.028 + aa, 0.028, d);
	// small dots between the flakes
	vec2 f2 = fract(g + vec2(0.5, 0.5)) - 0.5;
	mark = max(mark, smoothstep(0.045 + aa, 0.045, length(f2)) * step(0.4, fract(hv * 7.3)));
	// paper fibre and a soft sheen band
	float fib = h2(floor(uv * 160.0)) * 0.06;
	vec3 c = paper * (0.94 + fib);
	c = mix(c, ink, mark);
	// glitter
	float sp = h2(floor(uv * 70.0) + 2.3);
	float tw = step(0.962, sp) * pow(0.5 + 0.5 * sin(TIME * (2.0 + sp * 3.0) + sp * 40.0), 6.0);
	float lin = step(0.5, COLOR.r);
	// The velvet inside is quilted in diamonds, a gold stud where the seams cross.
	vec2 qd = vec2(uv.x + uv.y, uv.x - uv.y) * 6.0;
	vec2 qf = abs(fract(qd) - 0.5);
	float pillow = smoothstep(0.0, 0.5, min(qf.x, qf.y) * 2.0);
	float stud = smoothstep(0.1, 0.06, length(qf - 0.5) );
	vec3 vel = lining * (0.5 + 0.55 * pillow + h2(floor(uv * 90.0)) * 0.1);
	vel = mix(vel, vec3(1.0, 0.78, 0.3), stud * lin);
	ALBEDO = mix(c, vel, lin);
	ROUGHNESS = mix(mix(0.5, 0.22, mark), 1.0, lin);
	METALLIC = mix(mark * foil, stud * 0.8, lin);
	SPECULAR = mix(0.55, 0.1, lin);
	RIM = mix(0.25, 0.0, lin);
	RIM_TINT = 0.5;
	EMISSION = (vec3(1.0) * tw * 1.1 + ink * mark * 0.4) * (1.0 - lin);
}
"""


func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _unlit(c := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _materials() -> void:
	_relic = _shader(RELIC_CODE)
	_horn_mat = _shader(RELIC_CODE)
	_horn_mat.set_shader_parameter("base", Color(0.32, 0.27, 0.25))
	_horn_mat.set_shader_parameter("deep", Color(0.08, 0.06, 0.07))
	_horn_mat.set_shader_parameter("grain", 2.5)
	_velvet = StandardMaterial3D.new()
	_velvet.albedo_color = Color(0.2, 0.03, 0.06)
	_velvet.roughness = 1.0
	_velvet.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trim = StandardMaterial3D.new()
	_trim.albedo_color = Color(0.3, 0.27, 0.3)
	_trim.metallic = 0.85
	_trim.roughness = 0.28
	_trim.rim_enabled = true
	_trim.rim = 0.3
	_chain_mat = StandardMaterial3D.new()
	_chain_mat.albedo_color = Color(0.2, 0.18, 0.22)
	_chain_mat.metallic = 0.9
	_chain_mat.roughness = 0.32
	_chain_mat.emission_enabled = true
	_chain_mat.emission = Color.BLACK
	_eye_mat = _unlit(Color(0.6, 0.5, 1.0))
	_seam = _unlit()
	_crack_mat = _unlit()
	_gem_mat = StandardMaterial3D.new()
	_gem_mat.albedo_color = Color.WHITE
	_gem_mat.metallic = 0.3
	_gem_mat.roughness = 0.08
	_gem_mat.emission_enabled = true
	_gem_mat.rim_enabled = true
	_gem_mat.rim = 1.0
	_gem_mat.rim_tint = 0.0
	_runes = _shader(RUNE_CODE)
	_rays = _shader(RAYS_CODE)
	_glow_mat = _shader(GLOW_CODE)
	_gold = StandardMaterial3D.new()
	_gold.albedo_color = Color(1.0, 0.74, 0.24)
	_gold.metallic = 0.9
	_gold.roughness = 0.28
	_gold.emission_enabled = true
	_gold.emission = Color(0.55, 0.32, 0.05)
	_gold.rim_enabled = true
	_gold.rim = 0.5


# ---------------------------------------------------------------- meshes

## Adds a tube along `pts` (a bone, a rib or a horn) to `st`, `rad` wide at each point.
static func _tube(st: SurfaceTool, pts: PackedVector3Array, rad: PackedFloat32Array, sides := 8) -> void:
	var n := pts.size()
	var rings: Array[PackedVector3Array] = []
	var norms: Array[PackedVector3Array] = []
	var prev_side := Vector3.ZERO
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side: Vector3
		if i == 0:
			var up := Vector3.UP if absf(t.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
			side = up.cross(t).normalized()
		else:
			side = (prev_side - t * prev_side.dot(t)).normalized()   # carried along, so it never twists
		prev_side = side
		var up2 := t.cross(side)
		var ring := PackedVector3Array()
		var nr := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			var d := side * cos(a) + up2 * sin(a)
			ring.append(pts[i] + d * rad[i])
			nr.append(d)
		rings.append(ring)
		norms.append(nr)
	for i in n - 1:
		for s in sides:
			var s2 := (s + 1) % sides
			for k in [[i, s], [i + 1, s], [i + 1, s2], [i, s], [i + 1, s2], [i, s2]]:
				st.set_normal(norms[k[0]][k[1]])
				st.add_vertex(rings[k[0]][k[1]])
	# Round knobs on both ends.
	_ball(st, pts[0], rad[0] * 1.05)
	_ball(st, pts[n - 1], rad[n - 1] * 1.05)


## Adds a low-poly ball to `st` (stretched by `sc`).
static func _ball(st: SurfaceTool, c: Vector3, r: float, sc := Vector3.ONE, seg := 8) -> void:
	var rows := seg / 2 + 1
	for y in rows - 1:
		for x in seg:
			var q := [[y, x], [y + 1, x], [y + 1, x + 1], [y, x], [y + 1, x + 1], [y, x + 1]]
			for k in q:
				var th := PI * float(k[0]) / float(rows - 1)
				var ph := TAU * float(k[1]) / float(seg)
				var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				st.set_normal((d / sc).normalized())
				st.add_vertex(c + d * r * sc)


## Adds a ready-made shape (a box, a coin...) to `st` as plain points and normals, like the
## hand-made tubes and balls (mixed into one SurfaceTool, append_from dropped them).
static func _add(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D) -> void:
	var arr := m.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var nb := xf.basis.inverse().transposed()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		st.set_normal((nb * nr[i]).normalized())
		st.add_vertex(xf * v[i])


static func _boxm(size_v: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size_v
	return b


static func _at(pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(sc), pos)


func _put(parent: Node, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _mesh(parent: Node, m: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _build() -> void:
	_root = Node3D.new()
	_vp.add_child(_root)
	_plinth()
	_body()
	_lid_build()
	_chains()
	_gift_build()
	_treasure()
	_effects()


## The rune-cut stone plinth under it, and its shadow.
func _plinth() -> void:
	var stone := CylinderMesh.new()
	stone.top_radius = 0.9
	stone.bottom_radius = 0.98
	stone.height = 0.22
	stone.radial_segments = 8
	stone.rings = 1
	var p := _mesh(_vp, stone, _shader(STONE_CODE), Vector3(0, -0.11, 0))
	p.rotation.y = PI / 8.0
	var runes := PlaneMesh.new()
	runes.size = Vector2(1.84, 1.84)
	_mesh(_vp, runes, _runes, Vector3(0, 0.004, 0))
	var sh := PlaneMesh.new()
	sh.size = Vector2(1.7, 1.25)
	_shadow = _mesh(_root, sh, _shader(SHADOW_CODE), Vector3(0, 0.008, 0))


## The box: bone walls, velvet inside, femur posts at the corners with knobbed ends, a
## ribcage on the front, crossed bones on the sides, trim bands with studs, and the jaw.
func _body() -> void:
	_bone_body = Node3D.new()
	_root.add_child(_bone_body)
	var w := BODY.x
	var h := BODY.y
	var d := BODY.z
	var cy := BASE_Y + h * 0.5
	var t := 0.06
	var bone := _new_st()
	_add(bone, _boxm(Vector3(w, t, d)), _at(Vector3(0, BASE_Y + t * 0.5, 0)))
	_add(bone, _boxm(Vector3(w, h, t)), _at(Vector3(0, cy, d * 0.5 - t * 0.5)))
	_add(bone, _boxm(Vector3(w, h, t)), _at(Vector3(0, cy, -d * 0.5 + t * 0.5)))
	_add(bone, _boxm(Vector3(t, h, d)), _at(Vector3(w * 0.5 - t * 0.5, cy, 0)))
	_add(bone, _boxm(Vector3(t, h, d)), _at(Vector3(-w * 0.5 + t * 0.5, cy, 0)))
	# Femur posts: a shaft with a double knuckle at each end; the bottom knuckles are its feet.
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var px: float = x * (w * 0.5 + 0.01)
			var pz: float = z * (d * 0.5 + 0.01)
			_tube(bone, PackedVector3Array([Vector3(px, BASE_Y - 0.02, pz), Vector3(px, cy, pz), Vector3(px, TOP_Y + 0.02, pz)]),
					PackedFloat32Array([0.05, 0.04, 0.05]), 10)
			for yy in [BASE_Y - 0.03, TOP_Y + 0.03]:
				for s in [-1.0, 1.0]:
					_ball(bone, Vector3(px + s * 0.03 * x, yy, pz - s * 0.03 * z), 0.05)
	# The ribcage: a breastbone and three pairs of ribs curving out and down from it.
	var fz := d * 0.5 + 0.02
	_tube(bone, PackedVector3Array([Vector3(0, BASE_Y + 0.08, fz), Vector3(0, BASE_Y + 0.3, fz + 0.015), Vector3(0, TOP_Y - 0.12, fz)]),
			PackedFloat32Array([0.03, 0.036, 0.032]), 8)
	for i in 3:
		var y0 := TOP_Y - 0.17 - i * 0.12
		for s in [-1.0, 1.0]:
			var pts := PackedVector3Array()
			var rad := PackedFloat32Array()
			for k in 7:
				var f := k / 6.0
				pts.append(Vector3(s * (0.04 + f * (0.38 - i * 0.03)), y0 + 0.03 - f * f * 0.1 - sin(f * PI) * -0.025, fz + sin(f * PI) * 0.03))
				rad.append(lerpf(0.026, 0.017, f))
			_tube(bone, pts, rad, 7)
	# Crossed bones on each side.
	for x in [-1.0, 1.0]:
		var sx: float = x * (w * 0.5 + 0.02)
		for s in [-1.0, 1.0]:
			_tube(bone, PackedVector3Array([Vector3(sx, cy - 0.17, s * 0.24), Vector3(sx, cy + 0.17, -s * 0.24)]),
					PackedFloat32Array([0.026, 0.026]), 7)
			for e in [-1.0, 1.0]:
				for o in [-1.0, 1.0]:
					_ball(bone, Vector3(sx, cy + e * 0.17 + o * 0.025, -e * s * 0.24 + o * 0.02 * s), 0.032)
	# The skull's jaw, hanging under the lid's skull, with a row of teeth along its top.
	var jaw_z := d * 0.5 + 0.06
	_ball(bone, Vector3(0, TOP_Y - 0.06, jaw_z - 0.02), 0.1, Vector3(1.15, 0.55, 0.7))
	for i in 6:
		_add(bone, _boxm(Vector3(0.026, 0.04, 0.025)), _at(Vector3(-0.07 + i * 0.028, TOP_Y - 0.02, jaw_z + 0.035)))
	_put(_bone_body, bone, _relic)
	# Velvet inside (seen once it opens).
	var vel := _new_st()
	var iw := w - t * 2.0 - 0.004
	var idp := d - t * 2.0 - 0.004
	_add(vel, PlaneMesh.new(), _at(Vector3(0, BASE_Y + t + 0.002, 0), Vector3.ZERO, Vector3(iw * 0.5, 1, idp * 0.5)))
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	_add(vel, q, _at(Vector3(0, cy, -idp * 0.5), Vector3.ZERO, Vector3(iw, h, 1)))
	_add(vel, q, _at(Vector3(0, cy, idp * 0.5), Vector3(0, PI, 0), Vector3(iw, h, 1)))
	_add(vel, q, _at(Vector3(-iw * 0.5, cy, 0), Vector3(0, PI / 2, 0), Vector3(idp, h, 1)))
	_add(vel, q, _at(Vector3(iw * 0.5, cy, 0), Vector3(0, -PI / 2, 0), Vector3(idp, h, 1)))
	_put(_bone_body, vel, _velvet)
	# Iron (gold, as the rarity climbs) bands round the bottom and the rim, studded.
	var tr := _new_st()
	_add(tr, _boxm(Vector3(w + 0.03, 0.06, d + 0.03)), _at(Vector3(0, BASE_Y + 0.05, 0)))
	_add(tr, _boxm(Vector3(w + 0.03, 0.05, d + 0.03)), _at(Vector3(0, TOP_Y - 0.03, 0)))
	for y in [BASE_Y + 0.05, TOP_Y - 0.03]:
		for i in 7:
			var sx := -w * 0.42 + i * w * 0.14
			if absf(sx) < 0.1 and y > cy:
				continue   # the jaw sits there
			_ball(tr, Vector3(sx, y, d * 0.5 + 0.02), 0.022, Vector3(1, 1, 0.6), 6)
	_put(_bone_body, tr, _trim)
	# The glowing seam under the lid, and cracks of light across the ribs (one per step up).
	# (a frame round the rim, not a slab, so the open chest shows its gold, not a white lid)
	var sm := _new_st()
	for zz in [-1.0, 1.0]:
		_add(sm, _boxm(Vector3(w - 0.02, 0.03, 0.035)), _at(Vector3(0, TOP_Y + 0.004, zz * (d * 0.5 - 0.03))))
	for xx in [-1.0, 1.0]:
		_add(sm, _boxm(Vector3(0.035, 0.03, d - 0.02)), _at(Vector3(xx * (w * 0.5 - 0.03), TOP_Y + 0.004, 0)))
	_seam_mi = _put(_root, sm, _seam)
	var crack_at := [Vector3(-0.22, BASE_Y + 0.2, fz + 0.035), Vector3(0.26, BASE_Y + 0.33, fz + 0.035),
			Vector3(-0.3, BASE_Y + 0.38, fz + 0.035), Vector3(0.2, BASE_Y + 0.14, fz + 0.035)]
	for i in crack_at.size():
		var c := _new_st()
		var p0: Vector3 = crack_at[i]
		var zig := PackedVector3Array([p0 + Vector3(-0.05, -0.08, 0), p0 + Vector3(0.01, -0.02, 0), p0 + Vector3(-0.02, 0.03, 0), p0 + Vector3(0.05, 0.09, 0)])
		for k in 3:
			var a := zig[k]
			var b := zig[k + 1]
			var mid := (a + b) * 0.5
			var dirv := b - a
			_add(c, _boxm(Vector3(0.012, dirv.length() + 0.01, 0.01)), _at(mid, Vector3(0, 0, -atan2(dirv.x, dirv.y))))
		var mi := _put(_root, c, _crack_mat)
		mi.visible = false
		_cracks.append(mi)


## Half a barrel of bone, hinged at the back: three bone hoops over it, metal edges, velvet
## inside, a gem in a claw mount on top, and the horned skull on the front.
func _lid_build() -> void:
	_lid = Node3D.new()
	_lid.position = Vector3(0, TOP_Y, -LID_R)
	_root.add_child(_lid)
	_lid_bone = Node3D.new()
	_lid.add_child(_lid_bone)
	var w := BODY.x + 0.02
	var seg := 18
	var outer := _new_st()
	var inner := _new_st()
	for i in seg:
		var a0 := PI * i / seg
		var a1 := PI * (i + 1) / seg
		var p0 := Vector3(0, sin(a0) * LID_R * LID_SQUASH, LID_R + cos(a0) * LID_R)
		var p1 := Vector3(0, sin(a1) * LID_R * LID_SQUASH, LID_R + cos(a1) * LID_R)
		var n0 := Vector3(0, sin(a0) / LID_SQUASH, cos(a0)).normalized()
		var n1 := Vector3(0, sin(a1) / LID_SQUASH, cos(a1)).normalized()
		var hx := w * 0.5
		for k in [[-hx, p0, n0], [hx, p1, n1], [hx, p0, n0], [-hx, p0, n0], [-hx, p1, n1], [hx, p1, n1]]:
			outer.set_normal(k[2])
			outer.add_vertex(Vector3(k[0], k[1].y, k[1].z))
		for k in [[-hx, p0, n0], [hx, p0, n0], [hx, p1, n1], [-hx, p0, n0], [hx, p1, n1], [-hx, p1, n1]]:
			inner.set_normal(-k[2])
			inner.add_vertex(Vector3(k[0], k[1].y * 0.92, LID_R + (k[1].z - LID_R) * 0.94))
		# The end caps (half discs).
		for sx in [-hx, hx]:
			var nn := Vector3(signf(sx), 0, 0)
			var tri := [Vector3(sx, 0, LID_R), Vector3(sx, p0.y, p0.z), Vector3(sx, p1.y, p1.z)]
			if sx < 0.0:
				tri.reverse()   # clockwise from outside, so it's lit as a front face
			for v in tri:
				outer.set_normal(nn)
				outer.add_vertex(v)
	# Three bone hoops over the barrel (ribs again), with knobs where they meet the rim.
	for x in [-0.42, 0.0, 0.42]:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 13:
			var a := PI * k / 12.0
			pts.append(Vector3(x, sin(a) * (LID_R * LID_SQUASH + 0.025), LID_R + cos(a) * (LID_R + 0.025)))
			rad.append(0.032 if x != 0.0 else 0.026)
		_tube(outer, pts, rad, 7)
	_put(_lid_bone, outer, _relic)
	_put(_lid_bone, inner, _velvet)
	# Metal edges along the lid's front and back rims, and its gem mount.
	var tr := _new_st()
	_add(tr, _boxm(Vector3(w + 0.03, 0.04, 0.045)), _at(Vector3(0, 0.02, LID_R * 2.0 + 0.005)))
	_add(tr, _boxm(Vector3(w + 0.03, 0.04, 0.045)), _at(Vector3(0, 0.02, -0.005)))
	var top := LID_R * LID_SQUASH
	_add(tr, _cyl(0.07, 0.09, 0.05, 8), _at(Vector3(0, top + 0.03, LID_R)))
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		_tube(tr, PackedVector3Array([Vector3(cos(a) * 0.07, top + 0.04, LID_R + sin(a) * 0.07),
				Vector3(cos(a) * 0.075, top + 0.11, LID_R + sin(a) * 0.075), Vector3(cos(a) * 0.045, top + 0.16, LID_R + sin(a) * 0.045)]),
				PackedFloat32Array([0.014, 0.012, 0.008]), 5)
	_put(_lid_bone, tr, _trim)
	var gem := SphereMesh.new()
	gem.radius = 0.075
	gem.height = 0.15
	gem.radial_segments = 6
	gem.rings = 2
	_mesh(_lid_bone, gem, _gem_mat, Vector3(0, top + 0.12, LID_R)).scale = Vector3(1.0, 1.45, 1.0)
	# The skull: a cranium with brow and cheekbones, deep sockets and glowing eyes, upper
	# teeth, and two curling horns. Its jaw is on the body, so it gapes when the lid opens.
	var sz := LID_R * 2.0 + 0.07
	var sk := _new_st()
	_ball(sk, Vector3(0, 0.07, sz - 0.03), 0.16, Vector3(1.0, 0.9, 0.72), 12)
	_ball(sk, Vector3(0, 0.1, sz + 0.06), 0.1, Vector3(1.25, 0.32, 0.4), 8)        # brow
	for x in [-1.0, 1.0]:
		_ball(sk, Vector3(x * 0.085, 0.0, sz + 0.05), 0.05, Vector3(1.0, 0.75, 0.7))  # cheek
	for i in 6:
		_add(sk, _boxm(Vector3(0.026, 0.045, 0.025)), _at(Vector3(-0.07 + i * 0.028, -0.045, sz + 0.065)))
	_put(_lid_bone, sk, _relic)
	var dark := _new_st()
	for x in [-1.0, 1.0]:
		_ball(dark, Vector3(x * 0.058, 0.055, sz + 0.065), 0.045, Vector3(1.0, 0.85, 0.5))
	_ball(dark, Vector3(0, -0.008, sz + 0.085), 0.02, Vector3(1.0, 1.3, 0.5))      # nose
	_put(_lid_bone, dark, _unlit(Color(0.03, 0.01, 0.03)))
	var eyes := _new_st()
	for x in [-1.0, 1.0]:
		_ball(eyes, Vector3(x * 0.058, 0.055, sz + 0.085), 0.02)
	_put(_lid_bone, eyes, _eye_mat)
	var horns := _new_st()
	for x in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 9:
			var f := k / 8.0
			pts.append(Vector3(x * (0.11 + 0.2 * sin(f * 1.9)), 0.1 + 0.27 * f - 0.05 * sin(f * PI), sz - 0.04 + 0.08 * f * f - 0.06 * sin(f * PI)))
			rad.append(lerpf(0.045, 0.006, f))
		_tube(horns, pts, rad, 8)
	_put(_lid_bone, horns, _horn_mat)


static func _cyl(top: float, bottom: float, h: float, sides: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return c


## Two chains over the lid and down the front, each to a padlock: links of one MultiMesh.
func _chains() -> void:
	var path_for := func(x: float) -> PackedVector3Array:
		var p := PackedVector3Array()
		var bz := -BODY.z * 0.5 - 0.035
		p.append(Vector3(x, BASE_Y + 0.12, bz))
		p.append(Vector3(x, TOP_Y, bz))
		for k in 15:
			var a := PI * (1.0 - k / 14.0)
			p.append(Vector3(x, TOP_Y + sin(a) * (LID_R * LID_SQUASH + 0.05), cos(a) * (LID_R + 0.05)))
		p.append(Vector3(x, TOP_Y - 0.12, BODY.z * 0.5 + 0.06))
		return p
	var xfs: Array[Transform3D] = []
	for x in [-CHAIN_X, CHAIN_X]:
		var path: PackedVector3Array = path_for.call(x)
		# Walk the path a link at a time.
		var step := 0.062
		var seg_i := 0
		var seg_pos := 0.0
		var n := 0
		while seg_i < path.size() - 1:
			var a := path[seg_i]
			var b := path[seg_i + 1]
			var l := a.distance_to(b)
			if seg_pos > l:
				seg_pos -= l
				seg_i += 1
				continue
			var p := a.lerp(b, seg_pos / l)
			var t := (b - a).normalized()
			var side := Vector3.RIGHT
			var up := t.cross(side).normalized()
			side = up.cross(t).normalized()
			# TorusMesh lies flat in XZ: long along Z (stretched), its hole facing Y, which
			# turns a quarter each link so they hook through each other.
			var basis := Basis(side, up, t) if n % 2 == 0 else Basis(up, -side, t)
			xfs.append(Transform3D(basis * Basis.from_scale(Vector3(1.0, 1.0, 1.55)), p))
			_link_side.append(0 if x < 0.0 else 1)
			seg_pos += step
			n += 1
		# The padlock where the chain ends on the front.
		var lock := Node3D.new()
		lock.position = path[path.size() - 1] + Vector3(0, -0.09, 0.02)
		_root.add_child(lock)
		var st := _new_st()
		_add(st, _boxm(Vector3(0.12, 0.1, 0.045)), _at(Vector3.ZERO))
		var sh := TorusMesh.new()
		sh.inner_radius = 0.03
		sh.outer_radius = 0.045
		sh.rings = 12
		sh.ring_segments = 5
		_add(st, sh, _at(Vector3(0, 0.055, 0), Vector3(PI / 2, 0, 0)))
		_put(lock, st, _trim)
		_mesh(lock, _boxm(Vector3(0.018, 0.035, 0.01)), _unlit(Color(0.03, 0.01, 0.03)), Vector3(0, -0.01, 0.024))
		_locks.append(lock)
		_lock_rest.append(lock.transform)
	var link := TorusMesh.new()
	link.inner_radius = 0.017
	link.outer_radius = 0.03
	link.rings = 10
	link.ring_segments = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	_link_rest = xfs
	_links = MultiMeshInstance3D.new()
	_links.multimesh = mm
	_links.material_override = _chain_mat
	_links.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_links)


## Like _add, with each corner marked (COLOR.r 1) where its face looks along `lining` (the
## velvet inside of the Frost Gift's paper, PAPER_CODE).
static func _addc(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D, lining := Vector3.ZERO) -> void:
	var arr := m.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var nb := xf.basis.inverse().transposed()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		var n := (nb * nr[i]).normalized()
		st.set_color(Color(1, 0, 0) if lining != Vector3.ZERO and n.dot(lining) > 0.7 else Color(0, 0, 0))
		st.set_normal(n)
		st.add_vertex(xf * v[i])


## One triangle facing `n` (Godot's front faces wind clockwise as seen).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var pts := [a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]
	for p: Vector3 in pts:
		st.set_normal(n)
		st.add_vertex(p)


## A flat ribbon along `pts`, `wide` across (along `across`), seen from both sides; `notch`
## cuts a V into its end, as ribbon tails are cut.
static func _strip(st: SurfaceTool, pts: PackedVector3Array, across: PackedVector3Array, wide: float, notch := 0.0) -> void:
	var n := pts.size()
	for i in n - 1:
		var t := (pts[i + 1] - pts[i]).normalized()
		var a0 := pts[i] - across[i] * wide * 0.5
		var b0 := pts[i] + across[i] * wide * 0.5
		var a1 := pts[i + 1] - across[i + 1] * wide * 0.5
		var b1 := pts[i + 1] + across[i + 1] * wide * 0.5
		var nm := t.cross(across[i]).normalized()
		for side: float in [1.0, -1.0]:
			if i == n - 2 and notch > 0.0:
				var mid := pts[i + 1] - t * notch
				_tri(st, a0, a1, mid, nm * side)
				_tri(st, a0, mid, b0, nm * side)
				_tri(st, b0, mid, b1, nm * side)
			else:
				_tri(st, a0, a1, b1, nm * side)
				_tri(st, a0, b1, b0, nm * side)


## Version 245, the Frost Gift (casket_look): a box wrapped in blue snowflake paper with an
## ice-white lid, two gold ribbons crossing over it (the chains' part: each snaps, side 0
## across, side 1 front to back), a great gold bow with a gem in its knot, and icicles
## hanging off the lid. Its sides are hinged at their feet, so it can fall open.
func _gift_build() -> void:
	var sh := Shader.new()
	sh.code = PAPER_CODE
	_paper = ShaderMaterial.new()
	_paper.shader = sh
	_paper_lid = ShaderMaterial.new()
	_paper_lid.shader = sh
	_paper_lid.set_shader_parameter("paper", Color(0.9, 0.96, 1.0))
	_paper_lid.set_shader_parameter("ink", Color(0.16, 0.42, 0.95))
	_paper_lid.set_shader_parameter("foil", 0.05)
	_ice = StandardMaterial3D.new()
	_ice.albedo_color = Color(0.42, 0.68, 0.95)
	_ice.metallic = 0.3
	_ice.roughness = 0.05
	_ice.emission_enabled = true
	_ice.emission = Color(0.16, 0.4, 0.72)
	_ice.rim_enabled = true
	_ice.rim = 0.8
	_gift_body = Node3D.new()
	_gift_body.visible = false
	_root.add_child(_gift_body)
	var gx := GIFT.x * 0.5
	var gz := GIFT.z * 0.5
	var h := GIFT.y
	var t := GIFT_T
	var floor_st := _new_st()
	_addc(floor_st, _boxm(Vector3(GIFT.x - 0.004, 0.04, GIFT.z - 0.004)), _at(Vector3(0, 0.02, 0)), Vector3.UP)
	_put(_gift_body, floor_st, _paper)
	# The four sides: where each is hinged, its box (in its own frame), its velvet side and
	# its ribbon (which way it lies, which ribbon it belongs to).
	var sides := [
		[Vector3(0, 0, gz), Vector3(GIFT.x, h, t), Vector3(0, h * 0.5, -t * 0.5), Vector3.BACK, 1],
		[Vector3(gx, 0, 0), Vector3(t, h, GIFT.z - 2.0 * t), Vector3(-t * 0.5, h * 0.5, 0), Vector3.RIGHT, 0],
		[Vector3(-gx, 0, 0), Vector3(t, h, GIFT.z - 2.0 * t), Vector3(t * 0.5, h * 0.5, 0), Vector3.LEFT, 0],
		[Vector3(0, 0, -gz), Vector3(GIFT.x, h, t), Vector3(0, h * 0.5, t * 0.5), Vector3.FORWARD, 1]]
	_walls.clear()
	_ribbons.clear()
	for sd: Array in sides:
		var wall := Node3D.new()
		wall.position = sd[0]
		_gift_body.add_child(wall)
		var out: Vector3 = sd[3]
		var st := _new_st()
		_addc(st, _boxm(sd[1]), _at(sd[2]), -out)
		_put(wall, st, _paper)
		var rb := Vector3(RIBBON, h - 0.06, 0.012) if absf(out.z) > 0.5 else Vector3(0.012, h - 0.06, RIBBON)
		var rmi := _mesh(wall, _boxm(rb), _chain_mat, out * 0.006 + Vector3(0, (h - 0.06) * 0.5, 0))
		_ribbons.append({"mi": rmi, "side": sd[4], "home": wall, "home_xf": rmi.transform})
		_walls.append(wall)
	# The lid: a cap over the top of the box (its sides hang down over the box's), hinged
	# with the chest's lid at the back.
	_gift_lid = Node3D.new()
	_gift_lid.visible = false
	_gift_lid.position = Vector3(0, 0, LID_R)
	_lid.add_child(_gift_lid)
	var lx := gx + 0.027
	var lz := gz + 0.027
	var lh := LID_TOP - LID_BOT
	var lm := (LID_TOP + LID_BOT) * 0.5
	var cap := _new_st()
	_addc(cap, _boxm(Vector3(lx * 2.0, 0.03, lz * 2.0)), _at(Vector3(0, LID_TOP - 0.015, 0)), Vector3.DOWN)
	for zz in [-1.0, 1.0]:
		_addc(cap, _boxm(Vector3(lx * 2.0, lh, 0.025)), _at(Vector3(0, lm, zz * (lz - 0.0125))), Vector3(0, 0, -zz))
	for xx in [-1.0, 1.0]:
		_addc(cap, _boxm(Vector3(0.025, lh, lz * 2.0 - 0.05)), _at(Vector3(xx * (lx - 0.0125), lm, 0)), Vector3(-xx, 0, 0))
	_put(_gift_lid, cap, _paper_lid)
	# Its ribbons, in halves (they part in the middle when they snap): over the top and down
	# its side.
	for side in 2:
		for sgn: float in [-1.0, 1.0]:
			var along := Vector3(sgn, 0, 0) if side == 0 else Vector3(0, 0, sgn)
			var half := lx if side == 0 else lz
			var lift := 0.0 if side == 0 else 0.002   # (the second lies over the first)
			var piece := MeshInstance3D.new()
			piece.material_override = _chain_mat
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.position = along * half * 0.5 + Vector3(0, LID_TOP, 0)
			var st := _new_st()
			var top_size := Vector3(half, 0.012, RIBBON) if side == 0 else Vector3(RIBBON, 0.012, half)
			_add(st, _boxm(top_size), _at(Vector3(0, 0.006 + lift, 0)))
			var drop_size := Vector3(0.012, lh + 0.012, RIBBON) if side == 0 else Vector3(RIBBON, lh + 0.012, 0.012)
			_add(st, _boxm(drop_size), _at(along * (half * 0.5 + 0.006) + Vector3(0, -lh * 0.5 + 0.006, 0)))
			piece.mesh = st.commit()
			_gift_lid.add_child(piece)
			_ribbons.append({"mi": piece, "side": side, "home": _gift_lid, "home_xf": piece.transform})
	# The bow: two great loops, two tails with cut ends and the knot, a gem set in its front.
	var knot := Vector3(0, LID_TOP + 0.055, 0.0)
	var bow := _new_st()
	for sgn: float in [-1.0, 1.0]:
		var o := Vector3(sgn * 0.9, 0.42, 0.08).normalized()
		var w := Vector3(sgn * 0.3, 0.62, 0.72).normalized()
		var u: Vector3 = w.cross(o).normalized() * sgn
		var pts := PackedVector3Array()
		var acr := PackedVector3Array()
		for k in 17:
			var f := k / 16.0
			var a := 0.3 * pow(sin(PI * f), 2.0)
			var b := 0.11 * sin(TAU * f)
			pts.append(knot + o * a + u * b)
			acr.append(w)
		_strip(bow, pts, acr, 0.13)
		# A tail: out of the knot, over the lid and down its front edge.
		var tp := PackedVector3Array()
		var ta := PackedVector3Array()
		var dir := Vector3(sgn * 0.45, 0, 1.0).normalized()
		var side_dir := Vector3.UP.cross(dir).normalized()
		for k in 7:
			var f := k / 6.0
			var p := knot + dir * ((lz + 0.016) / dir.z) * minf(f * 1.25, 1.0) + Vector3(0, -0.036 - 0.01 * sin(f * 9.0), 0)
			if f > 0.8:
				p += Vector3(0, -(f - 0.8) * 0.55, 0)
			tp.append(p)
			ta.append(side_dir)
		_strip(bow, tp, ta, 0.1, 0.05)
	_ball(bow, knot, 0.062, Vector3(1.3, 0.85, 1.05), 10)
	_put(_gift_lid, bow, _chain_mat)
	var gem := SphereMesh.new()
	gem.radius = 0.04
	gem.height = 0.08
	gem.radial_segments = 6
	gem.rings = 2
	_mesh(_gift_lid, gem, _gem_mat, knot + Vector3(0, 0.012, 0.06))
	# Icicles off the lid's corners (a few, long and short, clear of the ribbons and tails).
	var ice := _new_st()
	var spots := []
	for x: float in [-0.53, -0.47, 0.45, 0.53]:
		spots.append(Vector3(x, LID_BOT, lz - 0.012))
	for z: float in [-0.33, 0.27, 0.34]:
		for xx: float in [-1.0, 1.0]:
			spots.append(Vector3(xx * (lx - 0.012), LID_BOT, z))
	var lens := [0.13, 0.06, 0.08, 0.14, 0.05, 0.05, 0.1, 0.07, 0.12, 0.09]
	for i in spots.size():
		var p: Vector3 = spots[i]
		var l: float = lens[i]
		var r := 0.012 + l * 0.07
		_add(ice, _cyl(r, 0.002, l, 6), _at(p + Vector3(0, -l * 0.5 + 0.004, 0)))
	_put(_gift_lid, ice, _ice)


## The gold inside (and gems from Super Rare up), with the light pouring out of it.
func _treasure() -> void:
	_pile = Node3D.new()
	_pile.visible = false
	_root.add_child(_pile)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var coin := _cyl(0.065, 0.065, 0.016, 12)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = coin
	mm.instance_count = 110
	for i in 110:
		var x := rng.randf_range(-0.5, 0.5)
		var z := rng.randf_range(-0.27, 0.27)
		var hump := clampf(1.0 - pow(x / 0.5, 2) - pow(z / 0.3, 2), 0.0, 1.0)
		var y := TOP_Y - 0.06 + 0.2 * hump + rng.randf_range(-0.02, 0.02)
		mm.set_instance_transform(i, _at(Vector3(x, y, z), Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _gold
	_pile.add_child(mi)
	var gem := SphereMesh.new()
	gem.radius = 0.06
	gem.height = 0.12
	gem.radial_segments = 6
	gem.rings = 2
	var gm := MultiMesh.new()
	gm.transform_format = MultiMesh.TRANSFORM_3D
	gm.mesh = gem
	gm.instance_count = 4
	for i in 4:
		var p: Vector3 = [Vector3(-0.2, TOP_Y + 0.06, 0.05), Vector3(0.22, TOP_Y + 0.05, -0.04), Vector3(0.02, TOP_Y + 0.1, -0.08), Vector3(-0.32, TOP_Y + 0.0, -0.1)][i]
		gm.set_instance_transform(i, _at(p, Vector3(rng.randf(), rng.randf() * TAU, rng.randf()), Vector3(1, 1.4, 1)))
	_pile_gems = MultiMeshInstance3D.new()
	_pile_gems.multimesh = gm
	_pile_gems.material_override = _gem_mat
	_pile.add_child(_pile_gems)
	# A glow lying over the gold, and the light it throws.
	var g := PlaneMesh.new()
	g.size = Vector2(1.5, 1.1)
	_glow = _mesh(_root, g, _glow_mat, Vector3(0, TOP_Y + 0.05, 0))
	_glow.visible = false
	_light = OmniLight3D.new()
	_light.position = Vector3(0, TOP_Y + 0.35, 0.25)
	_light.omni_range = 3.2
	_light.light_energy = 0.0
	_root.add_child(_light)


func _effects() -> void:
	# Rays of light rising out of it once it opens.
	var bm := CylinderMesh.new()
	bm.top_radius = 1.2
	bm.bottom_radius = 0.5
	bm.height = 2.6
	bm.cap_top = false
	bm.cap_bottom = false
	bm.radial_segments = 32
	bm.rings = 1
	_beam = _mesh(_root, bm, _rays, Vector3(0, TOP_Y + 1.3, 0))
	_beam.visible = false
	# Sparks of the rarity's colour.
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = 0.95
	_burst.amount = 60
	_burst.lifetime = 1.2
	_burst.position = Vector3(0, TOP_Y + 0.1, 0)
	_burst.direction = Vector3.UP
	_burst.spread = 70.0
	_burst.initial_velocity_min = 2.5
	_burst.initial_velocity_max = 5.0
	_burst.gravity = Vector3(0, -6.0, 0)
	_burst.scale_amount_min = 0.4
	_burst.scale_amount_max = 1.1
	_burst.angle_min = -40.0
	_burst.angle_max = 40.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1.0))
	fade.add_point(Vector2(0.55, 0.8))
	fade.add_point(Vector2(1, 0.0))
	_burst.scale_amount_curve = fade
	# (Dec 23 2026: four-pointed stars of light, where there were white six-sided balls)
	var spark := QuadMesh.new()
	spark.size = Vector2(0.17, 0.17)
	_burst_mat = _unlit()
	_burst_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_burst_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_burst_mat.albedo_texture = star_tex()
	_burst_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_burst_mat.billboard_keep_scale = true
	_burst_mat.particles_anim_h_frames = 1
	_burst_mat.particles_anim_v_frames = 1
	spark.material = _burst_mat
	_burst.mesh = spark
	_root.add_child(_burst)
	# Gold coins thrown up and out, tumbling.
	_coins = CoinSpray.new()
	_coins.position = Vector3(0, TOP_Y + 0.12, 0.05)
	_root.add_child(_coins)
	# Dust thrown out along the plinth when it slams down (the Chainbreaker opening).
	_dust = CPUParticles3D.new()
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 1.0
	_dust.amount = 40
	_dust.lifetime = 0.75
	_dust.position = Vector3(0, 0.06, 0)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = 0.7
	_dust.emission_ring_inner_radius = 0.55
	_dust.emission_ring_height = 0.02
	_dust.direction = Vector3.UP
	_dust.spread = 80.0
	_dust.initial_velocity_min = 1.2
	_dust.initial_velocity_max = 2.6
	_dust.radial_accel_min = 2.0
	_dust.radial_accel_max = 5.0
	_dust.gravity = Vector3(0, -1.5, 0)
	_dust.damping_min = 2.0
	_dust.damping_max = 3.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.3
	var dcurve := Curve.new()
	dcurve.add_point(Vector2(0, 0.4))
	dcurve.add_point(Vector2(0.35, 1.0))
	dcurve.add_point(Vector2(1, 1.25))
	_dust.scale_amount_curve = dcurve
	var dfade := Gradient.new()
	dfade.set_color(0, Color(1, 1, 1, 0.5))
	dfade.set_color(1, Color(1, 1, 1, 0.0))
	_dust.color_ramp = dfade
	var puff := QuadMesh.new()
	puff.size = Vector2(0.62, 0.62)
	var pm := _unlit(Color(0.5, 0.46, 0.52))
	_dust_mat = pm
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.vertex_color_use_as_albedo = true
	pm.albedo_texture = soft_tex()
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.billboard_keep_scale = true
	puff.material = pm
	_dust.mesh = puff
	_vp.add_child(_dust)
	# A ring of light racing out over the plinth.
	_ring_mat = _unlit()
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 6
	_ring = _mesh(_root, ring, _ring_mat, Vector3(0, 0.05, 0))
	_ring.scale = Vector3(1, 0.2, 1)
	_ring.visible = false


## Coins thrown up and out: each tumbles on an axis of its own, lands on the plinth, hops once or
## twice and lies there a moment. (Particles can only spin round their own upright axis, so the
## coins used to float past as flat discs, all the same way up.) Used like the particles it
## replaced: `amount`, restart(), emitting.
class CoinSpray extends MultiMeshInstance3D:
	const LIFE := 1.9
	const FLOOR := 0.03
	var amount := 22:
		set(v):
			amount = v
			if multimesh and multimesh.instance_count != v:
				multimesh.instance_count = v
	var emitting := false:
		set(v):
			emitting = v
			visible = v
			set_process(v)
	var _at := PackedVector3Array()
	var _vel := PackedVector3Array()
	var _axis := PackedVector3Array()
	var _spin := PackedFloat32Array()
	var _wait := PackedFloat32Array()
	var _t := 0.0

	func _init() -> void:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = LanternDress.part("Coin", "prizes")
		multimesh.instance_count = amount
		material_override = LanternDress.sheet(false, "prizes")
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8))
		emitting = false

	func restart() -> void:
		_t = 0.0
		for a in [_at, _vel, _axis]:
			a.resize(amount)
		_spin.resize(amount)
		_wait.resize(amount)
		for i in amount:
			var a := randf() * TAU
			var lean := sqrt(randf()) * 0.62
			_at[i] = Vector3(randf_range(-0.12, 0.12), 0.0, randf_range(-0.08, 0.08))
			_vel[i] = Vector3(cos(a) * sin(lean), cos(lean), sin(a) * sin(lean) + 0.18) * randf_range(2.7, 4.4)
			_axis[i] = Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)).normalized()
			_spin[i] = randf() * TAU
			_wait[i] = randf() * 0.16
		emitting = true
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE + 0.2:
			emitting = false
			return
		var ground := FLOOR - position.y
		for i in mini(amount, _at.size()):
			var t := _t - _wait[i]
			if t < 0.0:
				multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
				continue
			var v := _vel[i]
			var p := _at[i]
			v.y -= 8.5 * delta
			p += v * delta
			_spin[i] += delta * (4.0 + 3.0 * v.length()) * (1.0 if i % 2 == 0 else -1.0)
			var flat := p.y <= ground + 0.01 and absf(v.y) < 0.6
			if p.y < ground and Vector2(p.x, p.z).length() < 0.98:   # (past the plinth's edge they fall on)
				p.y = ground
				v = Vector3(v.x * 0.55, -v.y * 0.36, v.z * 0.55)
				if absf(v.y) < 0.35:
					v = Vector3.ZERO
			_vel[i] = v
			_at[i] = p
			var b := Basis(Vector3.UP, _spin[i] * 0.02 + i) if flat else Basis(_axis[i], _spin[i])
			multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * 0.74 * clampf((LIFE - t) / 0.25, 0.001, 1.0)), p))


static var _star_tex: ImageTexture

## A four-pointed star of light, soft round its middle.
static func star_tex() -> ImageTexture:
	if _star_tex == null:
		var w := 48
		var img := Image.create(w, w, false, Image.FORMAT_RGBA8)
		for y in w:
			for x in w:
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / w * 2.0 - Vector2.ONE
				var s := pow(absf(p.x), 0.55) + pow(absf(p.y), 0.55)
				var g := maxf(0.0, 1.0 - p.length())
				img.set_pixel(x, y, Color(1, 1, 1, clampf(smoothstep(1.02, 0.55, s) + 0.55 * g * g, 0.0, 1.0)))
		img.generate_mipmaps()
		_star_tex = ImageTexture.create_from_image(img)
	return _star_tex


static var _soft_tex: GradientTexture2D

## A soft round puff (white, fading out to its edge).
static func soft_tex() -> GradientTexture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.5))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	return _soft_tex


# ---------------------------------------------------------------- the solid check

## Like the hero preview (version 121): a moment after it first shows, look at the
## picture. If nothing in it is solid (this phone draws see-through pictures wrong), draw
## the chest on the screen's own dark colour from then on, and say so in the reports.
static var _seen_ok := false
static var _solid := false
var _checking := false

func check() -> void:
	if _seen_ok or _checking or DisplayServer.get_name() == "headless":
		return
	_checking = true
	for i in 20:
		await RenderingServer.frame_post_draw
	_checking = false
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var img := _vp.get_texture().get_image()
	var solid_px := 0
	var lit_px := 0
	if img and not img.is_empty():
		var w := img.get_width()
		var h := img.get_height()
		for y in range(h / 4, h, 8):
			for x in range(w / 4, w * 3 / 4, 8):
				var c := img.get_pixel(x, y)
				if c.a > 0.3:
					solid_px += 1
				elif c.r + c.g + c.b > 0.12:
					lit_px += 1
	if solid_px > 6:
		_seen_ok = true
		return
	if not _solid:
		_solid = true
		_use_solid()
	push_error("Bone Drop chest showed %s (%s); switched to a solid backdrop" % ["clear" if lit_px > 6 else "empty", _vp.size])


func _use_solid() -> void:
	_vp.transparent_bg = false
	for n in _vp.get_children():
		if n is WorldEnvironment:
			n.environment.background_mode = Environment.BG_COLOR
			n.environment.background_color = Color(0.02, 0.01, 0.04)


# ---------------------------------------------------------------- the moment

func casket_look(on: bool) -> void:
	moon = on
	_relic.set_shader_parameter("base", Color(0.16, 0.13, 0.19) if on else Color(0.86, 0.79, 0.66))
	_relic.set_shader_parameter("deep", Color(0.04, 0.03, 0.06) if on else Color(0.4, 0.31, 0.24))
	_relic.set_shader_parameter("marble", 1.0 if on else 0.0)
	_horn_mat.set_shader_parameter("base", Color(0.55, 0.06, 0.08) if on else Color(0.32, 0.27, 0.25))
	_horn_mat.set_shader_parameter("deep", Color(0.18, 0.01, 0.03) if on else Color(0.08, 0.06, 0.07))
	_velvet.albedo_color = Color(0.3, 0.02, 0.05) if on else Color(0.2, 0.03, 0.06)
	_chain_mat.albedo_color = Color(0.85, 0.6, 0.2) if on else Color(0.2, 0.18, 0.22)
	if on and Events.frost():
		# Version 243, a Frost Gift: white marble veined in ice blue, frosted horns, a red
		# velvet lining and gold chains like ribbon.
		_relic.set_shader_parameter("base", Color(0.78, 0.86, 0.95))
		_relic.set_shader_parameter("deep", Color(0.2, 0.36, 0.6))
		_horn_mat.set_shader_parameter("base", Color(0.55, 0.8, 1.0))
		_horn_mat.set_shader_parameter("deep", Color(0.08, 0.2, 0.4))
		_velvet.albedo_color = Color(0.55, 0.04, 0.06)
		_chain_mat.albedo_color = Color(1.0, 0.75, 0.25)
	# Version 245: the Frost Gift is a wrapped present, not the chest (the hand inside is
	# still the frosted marble above).
	gift = on and Events.frost()
	packet = on and Events.lantern()
	if packet:
		_packet_build()
	_bone_body.visible = not _wrapped()
	_lid_bone.visible = not _wrapped()
	_gift_body.visible = gift
	_gift_lid.visible = gift
	if _packet_body:
		_packet_body.visible = packet
		_packet_flap.visible = packet
		for r: Dictionary in _cords:
			(r.mi as Node3D).visible = packet
	_links.visible = not _wrapped()
	for l in _locks:
		l.visible = not _wrapped()
	for c in _cracks:
		c.position.z = -0.045 if _wrapped() else 0.0   # (the paper's front is behind the ribs')
	_seam_mi.visible = not packet
	_glow.scale = Vector3(0.62, 1.0, 0.42) if packet else Vector3.ONE
	_burst.position.y = (PACKET_HINGE.y if packet else TOP_Y) + 0.1
	_coins.position.y = _burst.position.y + 0.02
	_lid.position = _lid_home()
	_chain_mat.metallic = 0.55 if gift else 0.9   # satin, not iron
	chain_glow = 0.12 if gift else 1.0
	_chain_mat.roughness = 0.36 if gift else 0.32
	_dust_mat.albedo_color = Color(0.85, 0.93, 1.0) if gift else Color(0.5, 0.46, 0.52)   # powder snow
	if packet:   # (black lacquer and gold round it, a jade light: LanternDress.sheet for the rest)
		_relic.set_shader_parameter("base", Color(0.2, 0.05, 0.08))
		_relic.set_shader_parameter("deep", Color(0.06, 0.01, 0.03))
		_dust_mat.albedo_color = Color(1.0, 0.86, 0.66)


## In another wrapping than the bone chest: the Frost Gift or the Red Envelope.
func _wrapped() -> bool:
	return gift or packet


## Where the lid (or the envelope's flap) is hinged.
func _lid_home() -> Vector3:
	return PACKET_HINGE if packet else Vector3(0, TOP_Y, -LID_R)


func _packet_build() -> void:
	if _packet_body != null:
		return
	_packet_skin = LanternDress.sheet(false, "packet").duplicate()
	var skin := _packet_skin
	_packet_body = Node3D.new()
	_root.add_child(_packet_body)
	_mesh(_packet_body, LanternDress.part("PkBody", "packet"), skin, Vector3.ZERO)
	_packet_flap = Node3D.new()
	_lid.add_child(_packet_flap)
	_mesh(_packet_flap, LanternDress.part("PkFlap", "packet"), skin, Vector3.ZERO)
	_packet_gold = Node3D.new()
	_packet_gold.visible = false
	_root.add_child(_packet_gold)
	_mesh(_packet_gold, LanternDress.part("PkGold", "packet"), skin, Vector3.ZERO)
	for c: Array in [["PkBandF", 0, _root, Vector3(-0.4, 0, 1.0)], ["PkBandB", 0, _root, Vector3(0.4, 0, -1.0)],
			["PkSeal", 1, _packet_flap, Vector3(0.45, 0, 1.0)]]:
		var mi := _mesh(c[2], LanternDress.part(c[0], "packet"), skin, Vector3.ZERO)
		_cords.append({"mi": mi, "side": c[1], "home": c[2], "home_xf": mi.transform, "out": (c[3] as Vector3).normalized()})


func reset() -> void:
	if _solid and _vp.transparent_bg:
		_use_solid()
	_lift = 0.0
	_lift_to = 0.0
	_opened = false
	_open = 0.0
	_snap = 0.0
	_tier = 0
	_lid.rotation = Vector3.ZERO
	_lid.position = _lid_home()
	if _packet_gold:
		_packet_gold.visible = false
	_beam.visible = false
	_glow.visible = false
	_pile.visible = false
	_light.light_energy = 0.0
	for c in _cracks:
		c.visible = false
	_ring.visible = false
	_links.visible = not _wrapped()
	for i in _link_rest.size():
		_links.multimesh.set_instance_transform(i, _link_rest[i])
	for i in _locks.size():
		_locks[i].transform = _lock_rest[i]
		_locks[i].visible = not _wrapped()
	_wrap()
	_root.rotation = Vector3(0, -0.38, 0)
	_root.position = Vector3.ZERO
	_root.scale = Vector3.ONE
	_chain_t = [-1.0, -1.0]
	_hit = 0.0
	_jolt = 0.0
	_yaw = -0.38
	_hover = 0.0
	_sway = 1.0
	cam_eye = CAM_EYE
	cam_at = CAM_AT
	cam_zoom = 1.0
	cam_roll = 0.0
	cam_free = 0.0
	_place_camera()
	_shadow.position = Vector3(0, 0.008, 0)
	_shadow.scale = Vector3.ONE
	_light.position = Vector3(0, TOP_Y + 0.35, 0.25)


## The rarity just climbed a step: the chest takes the blow.
func hit() -> void:
	_hit = 1.0


## One chain (0 left, 1 right) snaps: its links fly off, spinning, and its padlock drops.
func snap_chain(side: int, silent := false) -> void:
	if _chain_t[side] >= 0.0:
		return
	_chain_t[side] = 0.0
	_jolt = 1.0 if side == 0 else -1.0
	if _wrapped():
		_snap_ribbon(side)
		if not silent:
			Sfx.play("chest_snap" if Sfx.has("chest_snap") else "crack", 0.8, 1.3 if side == 0 else 1.42)
		return
	var rng := RandomNumberGenerator.new()
	if _link_vel.size() != _link_rest.size():
		_link_vel.resize(_link_rest.size())
		_link_spin.resize(_link_rest.size())
	for i in _link_rest.size():
		if _link_side[i] != side:
			continue
		var xf := _link_rest[i]
		var out := Vector3(xf.origin.x, 0, xf.origin.z).normalized()
		_link_vel[i] = out * rng.randf_range(1.2, 2.6) + Vector3(0, rng.randf_range(1.0, 3.0), 0)
		_link_spin[i] = Vector3(rng.randf_range(-12, 12), rng.randf_range(-12, 12), rng.randf_range(-12, 12))
	if not silent:
		Sfx.play("chest_snap" if Sfx.has("chest_snap") else "crack", 0.9, 1.0 if side == 0 else 1.12)


func open_up(col: Color, tier := 0, silent := false) -> void:
	_opened = true
	_open = 0.0
	_snap = 0.0
	_tier = tier
	_lift_to = 0.1 if tier >= 3 and style == 0 else 0.0
	_beam.visible = true
	_glow.visible = true
	_pile.visible = not packet
	if packet:
		_packet_gold.visible = true
	_pile_gems.visible = tier >= 2
	if gift:
		# Its sides fall open (_unwrap): the gold lies on the velvet floor, and a puff of
		# powder snow is thrown out round it.
		_pile.position.y = -0.5
		_glow.position.y = 0.3
	if _wrapped():
		_dust.restart()
		_dust.emitting = true
	_rays.set_shader_parameter("col", col.lightened(0.25))
	_glow_mat.set_shader_parameter("col", col.lightened(0.3))
	# The chains snap (any still whole): every link flies off, spinning, and the padlocks
	# drop away.
	var whole: bool = _chain_t[0] < 0.0 or _chain_t[1] < 0.0
	snap_chain(0, true)
	snap_chain(1, true)
	_jolt = 0.0
	if whole and not silent:
		Sfx.play("chest_snap" if Sfx.has("chest_snap") else "crack", 0.9)   # the chains snapping
	for wave in ([0.35, 0.7] if tier >= 4 else ([0.35] if tier >= 3 else [])):
		get_tree().create_timer(wave).timeout.connect(func():
			if _opened and is_inside_tree():
				_burst.restart()
				_burst.emitting = true
				_coins.restart()
				_coins.emitting = true
				_ring.visible = true
				_ring.scale = Vector3(0.3, 0.2, 0.3))
	_light.light_color = col.lightened(0.2)
	_light.light_energy = 3.0
	_burst_mat.albedo_color = col.lightened(0.45) * 1.3
	_burst.restart()
	_burst.emitting = true
	_coins.amount = 16 + 6 * tier
	_coins.restart()
	_coins.emitting = true
	_ring.visible = true
	_ring.scale = Vector3(0.3, 0.2, 0.3)
	_ring_mat.albedo_color = Color(col, 0.8)


## The colours and glows that follow the rarity, whatever the chest is doing.
func _tint(step: int, col: Color, tier: int, delta: float) -> void:
	var t := _clock
	var hot := col.lightened(0.3)
	_seam.albedo_color = hot * (1.0 + 0.6 * float(tier))
	_crack_mat.albedo_color = col.lightened(0.45) * 1.7
	_gem_mat.albedo_color = col.lightened(0.15)
	_gem_mat.emission = col * (0.6 + 0.35 * float(tier) + 0.25 * sin(t * 3.0))
	# Iron at Common, turning gold as the rarity climbs.
	var gold := Color(1.0, 0.76, 0.28)
	_trim.albedo_color = gold if moon else Color(0.3, 0.27, 0.3).lerp(gold, clampf(float(tier) / 4.0, 0.0, 1.0))
	_runes.set_shader_parameter("col", _event_light(Color(0.5, 0.82, 1.0)) if moon and step == 0 else hot)
	_rune_spin += delta * rune_rate
	_runes.set_shader_parameter("spin", _rune_spin)
	_hit = move_toward(_hit, 0.0, delta * 4.5)
	_jolt = move_toward(_jolt, 0.0, delta * 5.0)

## The light an event's chest waits in: the Blood Moon's red, Frostfall's ice, the lanterns' gold.
func _event_light(ice: Color) -> Color:
	return ice if gift else (Color(1.0, 0.72, 0.28) if packet else Color(1.0, 0.25, 0.2))


## How fast the plinth's runes turn (a show speeds them up).
var rune_rate := 0.12
## How much of its usual light the open chest throws (a show with its own lights turns it down).
var light_cap := 1.0


## Closed: eyes breathing, a hop now and then.
func _idle(t: float) -> void:
	var breathe := 0.55 + 0.45 * sin(t * 2.2)
	var eye := _event_light(Color(0.55, 0.85, 1.0)) if moon else Color(0.62, 0.52, 1.0)
	_eye_mat.albedo_color = eye.darkened(0.35 * (1.0 - breathe))
	_gem_mat.albedo_color = eye
	_gem_mat.emission = eye * (0.4 + 0.3 * breathe)
	_runes.set_shader_parameter("glow", 0.25 + 0.15 * breathe)
	_chain_mat.emission = Color.BLACK
	var hop := fmod(t, 2.4)
	if hop < 0.4:
		var f := hop / 0.4
		_root.position.y = sin(f * PI) * 0.1
		_root.scale = Vector3(1.0 + 0.05 * sin(f * TAU), 1.0 - 0.05 * sin(f * TAU), 1.0 + 0.05 * sin(f * TAU))


## `since` and `left`: seconds since the tap and until it opens (the shows use them).
func animate(step: int, k: float, col: Color, tier: int, delta: float, _since := 0.0, _left := 0.0) -> void:
	_clock += delta
	var t := _clock
	var hot := col.lightened(0.3)
	rune_rate = 0.12 if step == 0 else 0.6
	_tint(step, col, tier, delta)
	_root.position = Vector3.ZERO
	_root.rotation = Vector3(0, _yaw + sin(t * 0.6) * 0.1, 0)
	_root.scale = Vector3.ONE
	if step == 0:
		_idle(t)
	elif step == 1:   # opening: shaking harder, chains straining, cracks appearing
		var kk := clampf(k, 0.0, 1.0)
		var amp := 0.015 + 0.06 * kk
		_root.rotation.z = sin(t * 52.0) * amp * 2.0
		_root.position.x = sin(t * 61.0) * amp
		_root.scale = Vector3(1.0 + 0.04 * kk, 1.0 - 0.03 * kk, 1.0 + 0.04 * kk)
		_lid.rotation.x = -absf(sin(t * 30.0)) * amp * 1.6
		for i in _cracks.size():
			_cracks[i].visible = i < tier and not packet
		_eye_mat.albedo_color = hot
		_chain_mat.emission = col * (0.3 + 1.6 * kk) * (0.8 + 0.2 * sin(t * 40.0)) * chain_glow
		_runes.set_shader_parameter("glow", 0.5 + 0.5 * kk)
		_light.light_color = col
		_light.light_energy = 0.3 * float(tier) + 0.5 * kk
	elif _opened:
		_open = minf(1.0, _open + delta / 0.9)
		_snap += delta
		if gift:
			# The Frost Gift's lid (and its bow) is blown up and away, tumbling.
			var lt := _snap
			_lid.position = Vector3(0, TOP_Y, -LID_R) + Vector3(0.6, 3.6, -1.2) * lt + Vector3(0, -7.0, 0) * 0.5 * lt * lt
			_lid.rotation = Vector3(-4.5 * lt, 1.6 * lt, 2.2 * lt)
			_lid.visible = lt < 0.9
		else:
			# The lid springs back past open and settles.
			var e := 1.0 - exp(-7.0 * _open) * cos(13.0 * _open)
			_lid.rotation.x = (PACKET_OPEN if packet else LID_OPEN) * e
			if not packet:
				_lid.position = Vector3(0, TOP_Y + 0.05 * minf(1.0, _open * 4.0), -LID_R - 0.06 * e)
		# A squash as it bursts, then it stands tall.
		var pop := exp(-6.0 * _snap) * sin(_snap * 18.0)
		_root.scale = Vector3(1.0 - 0.06 * pop, 1.0 + 0.08 * pop, 1.0 - 0.06 * pop)
		_runes.set_shader_parameter("glow", 0.6 + 0.3 * exp(-2.0 * _snap))
		_open_glow(col, tier, delta)
		_lift = move_toward(_lift, _lift_to, delta * 1.2)
		_root.position.y += _lift
	_fly_chains(delta)
	_ground_shadow()
	_place_camera()


## Open: the light pouring out of it, the ring racing out over the plinth, cracks alight.
func _open_glow(col: Color, tier: int, delta: float) -> void:
	var t := _clock
	var wide := 0.62 if packet else 1.0
	_beam.scale = Vector3(wide, 0.15 + 0.85 * ease(_open, 0.4), wide)
	_rays.set_shader_parameter("power", (0.7 + 0.15 * float(tier)) * (0.85 + 0.15 * sin(t * 3.0)))
	_glow_mat.set_shader_parameter("power", 0.5 + 0.08 * sin(t * 5.0))
	_light.light_energy = lerpf(_light.light_energy, (1.6 + 0.25 * float(tier)) * light_cap, delta * 3.0)
	_eye_mat.albedo_color = col.lightened(0.3)
	_chain_mat.emission = col * maxf(0.0, 1.8 - _snap * 1.5) * chain_glow
	if _ring.visible:
		var rs := _ring.scale.x + delta * 6.0
		_ring.scale = Vector3(rs, 0.2, rs)
		_ring_mat.albedo_color = Color(col, maxf(0.0, 0.8 - (rs - 0.3) * 0.25))
		if rs > 3.6:
			_ring.visible = false
	for c in _cracks:
		c.visible = not _wrapped()   # (the Frost Gift's front has fallen open)


## Its shadow stays on the plinth, smaller the higher the chest is.
func _ground_shadow() -> void:
	var up := _root.position.y
	_shadow.position.y = 0.008 - up / maxf(0.3, _root.scale.y)
	_shadow.scale = (Vector3(0.7, 1.0, 0.55) if packet else Vector3.ONE) * clampf(1.0 - up * 1.3, 0.45, 1.0)


## Draws the chest over the whole of `box` (its parent's size, in points) at up to `sharp`
## real pixels a point, in place of its own small picture. `at` is where the chest's
## look point lands at rest.
func set_full(box: Vector2, at: Vector2, sharp: float) -> void:
	anchor = at
	var px := Vector2i((box * sharp).round())
	if full and _vp.size == px:
		return
	full = true
	stretch = false
	_vp.size = px
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(px)
	scale = Vector2.ONE / sharp
	# Its picture keeps its lights where nothing solid is behind them (they are added to
	# the screen, not blended), and soft edges stay clean.
	if _premult == null:
		_premult = CanvasItemMaterial.new()
		_premult.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = _premult
	_place_camera()


## Back to its own small picture (its parent lays it out).
func set_small() -> void:
	full = false
	material = null
	scale = Vector2.ONE
	stretch = true
	_place_camera()

static var _premult: CanvasItemMaterial


## Where a point of the chest's world is on screen, in this control's parent's points.
func spot(world: Vector3) -> Vector2:
	return position + _cam.unproject_position(world) * scale


## Points the camera (see cam_eye and the rest).
func _place_camera() -> void:
	var look := Transform3D(Basis.looking_at(cam_at - cam_eye, Vector3.UP), cam_eye)
	if not full:
		_cam.fov = rad_to_deg(2.0 * atan(0.42447 / cam_zoom))
		_cam.transform = look
		return
	var box := size * scale
	var f := FOCAL * cam_zoom
	_cam.fov = rad_to_deg(2.0 * atan(box.y * 0.5 / f))
	var a := anchor.lerp(box * 0.5, cam_free)
	look.basis = look.basis * Basis(Vector3.RIGHT, -atan((box.y * 0.5 - a.y) / f)) \
			* Basis(Vector3.UP, atan((a.x - box.x * 0.5) / f)) * Basis(Vector3.BACK, cam_roll)
	_cam.transform = look


## Links and padlocks flying, each chain from the moment it snapped.
func _fly_chains(delta: float) -> void:
	if _wrapped():
		_fly_ribbons(delta)
		if gift:
			_unwrap()
		return
	if not _links.visible or (_chain_t[0] < 0.0 and _chain_t[1] < 0.0):
		return
	var g := Vector3(0, -7.0, 0)
	var gone := true
	for side in 2:
		if _chain_t[side] < 0.0:
			gone = false
			continue
		_chain_t[side] += delta
		var st: float = _chain_t[side]
		var s := clampf(1.0 - (st - 0.6) / 0.6, 0.0, 1.0)
		if s > 0.0:
			gone = false
		for i in _link_rest.size():
			if _link_side[i] != side:
				continue
			var r := _link_rest[i]
			var p := r.origin + _link_vel[i] * st + g * 0.5 * st * st
			var b := r.basis.rotated(_link_spin[i].normalized(), _link_spin[i].length() * st * 0.3)
			_links.multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s) if s < 1.0 else b, p))
		var lr := _lock_rest[side]
		var lx := signf(lr.origin.x)
		_locks[side].transform = Transform3D(lr.basis.rotated(Vector3.FORWARD, lx * st * 5.0),
				lr.origin + Vector3(lx * 1.2 * st, 1.2 * st - 3.5 * st * st, 0.9 * st))
		_locks[side].visible = s > 0.0
	if gone:
		_links.visible = false


# ---------------------------------------------------------------- the Frost Gift

## Wraps the Frost Gift up again: its sides stood up, its ribbons back on, its lid on.
func _wrap() -> void:
	_rib_t = [-1.0, -1.0]
	for r: Dictionary in _ribbons + _cords:
		var mi: Node3D = r.mi
		if mi.get_parent() != r.home:
			mi.reparent(r.home, false)
		mi.transform = r.home_xf
		mi.visible = r.has("out") == packet   # (the envelope's cords are its own)
		r.erase("vel")
	for w in _walls:
		w.rotation = Vector3.ZERO
	_lid.visible = true
	_seam_mi.visible = not packet
	_pile.position = Vector3.ZERO
	_glow.position = Vector3(0, (PACKET_HINGE.y if packet else TOP_Y) + 0.05, 0)
	for c in _cracks:
		c.position.z = -0.045 if _wrapped() else 0.0


## A ribbon (0 across, 1 front to back) snaps: its pieces spring off, spinning.
func _snap_ribbon(side: int) -> void:
	_rib_t[side] = 0.0
	var rng := RandomNumberGenerator.new()
	for r: Dictionary in (_cords if packet else _ribbons):
		if int(r.side) != side:
			continue
		var mi: Node3D = r.mi
		mi.reparent(_root, true)
		r.rest = mi.transform
		var out := Vector3(mi.position.x, 0, mi.position.z)
		out = r.get("out", out.normalized() if out.length() > 0.01 else Vector3.BACK)
		r.vel = out * rng.randf_range(1.3, 2.3) + Vector3(0, rng.randf_range(1.8, 3.0), 0)
		r.spin = Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))


func _fly_ribbons(delta: float) -> void:
	for side in 2:
		if _rib_t[side] >= 0.0:
			_rib_t[side] += delta
	for r: Dictionary in (_cords if packet else _ribbons):
		var tt: float = _rib_t[int(r.side)]
		if tt < 0.0 or not r.has("vel"):
			continue
		var mi: Node3D = r.mi
		var s := clampf(1.0 - (tt - 0.45) / 0.4, 0.0, 1.0)
		mi.visible = s > 0.0
		if s <= 0.0:
			continue
		var rest: Transform3D = r.rest
		var spin: Vector3 = r.spin
		var b := rest.basis.rotated(spin.normalized(), spin.length() * tt * 0.3)
		mi.transform = Transform3D(b.scaled(Vector3.ONE * s) if s < 1.0 else b,
				rest.origin + (r.vel as Vector3) * tt + Vector3(0, -7.0, 0) * 0.5 * tt * tt)


## Opened: its four sides fall outward like petals, one a moment after another, bounce
## and lie flat, the velvet inside up.
func _unwrap() -> void:
	if not _opened:
		return
	_seam_mi.visible = false
	for i in _walls.size():
		var s := _snap - 0.06 - 0.035 * i
		var a := 0.0
		if s > 0.0:
			var f := minf(1.0, s / 0.3)
			a = PI * 0.5 * f * f
			if f >= 1.0:
				var u := s - 0.3
				a -= 0.22 * exp(-7.0 * u) * absf(sin(u * 13.0))
		match i:
			0: _walls[i].rotation = Vector3(a, 0, 0)
			1: _walls[i].rotation = Vector3(0, 0, -a)
			2: _walls[i].rotation = Vector3(0, 0, a)
			3: _walls[i].rotation = Vector3(-a, 0, 0)
