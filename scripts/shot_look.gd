class_name ShotLook
## How shots look, drawn by the graphics card on a few flat cards instead of stacks of
## spheres (cheaper, and much more glow).
##
## Undead shots: one look on every floor so danger reads at a glance. A glowing red-magenta
## orb with a white-hot middle, a near-black edge so it shows on bright floors, a soft halo,
## a comet tail and a patch of red light on the floor under it.
##
## Hero shots match the hero: the Rogue's crossbow bolts, the Knight's sword waves, the
## Barbarian's spinning axes and the Mage's swirling orbs (bone shards from blessings are
## thin white darts). They add light instead of covering things, so they never hide what is
## coming at you.

const DANGER := Color(1.0, 0.12, 0.38)
const HERO_LOOK := 1.8   # (v725, review of 708 fix 4: "chunkier hero shots": 1.5)
## Version 698 (12-critic review of 686, fix 3: "one shot language. Hero shots get a saturated
## hero-colour core with a dark rim, a muzzle flash and an impact mark ... nothing on the
## hero's side is yellow-white"): the hero's shot colour at full strength. A near-white glow
## picked on purpose (the Pearl Ring) stays as it is.
static func hero_sat(c: Color) -> Color:
	if c.s < 0.2:
		return Color(c.r, c.g, c.b, 1.0)
	return Color.from_hsv(c.h, maxf(c.s, 0.82), maxf(c.v, 0.95), 1.0)

## Version 725 (review of 708, fix 4: "each hero's own colour kept off the floors; the Knight
## steel-blue on hot floors"): a warm gold or orange shot on a lava, forge or Blood Moon floor
## melts into the floor, so there it flies steel-blue. Other colours stay as they are.
const STEEL := Color(0.5, 0.74, 1.0)
static func floor_safe(tint: Color) -> Color:
	if tint.s >= 0.25 and (Floors.hot() or Floors.blood_moon()) and (tint.h < 0.19 or tint.h > 0.95):
		tint = STEEL
	return cb_apart(tint)


## Repair 19i (re-review of 19h, access seat 78: with Colour-blind on, the Rogue's blue shots
## were the danger blue, colour gap 9): with the mode on, a hero shot near the danger colour of
## this floor flies near-white instead, a light that the deep danger blue or amber never is.
static func cb_apart(tint: Color) -> Color:
	if not Game.colorblind or tint.s < 0.25:
		return tint
	var d := danger_col()
	var dh := absf(tint.h - d.h)
	if minf(dh, 1.0 - dh) >= 0.1:
		return tint
	return Color(0.93, 0.96, 1.0).lerp(Color.from_hsv(tint.h, 0.4, 1.0), 0.15)

## Which hero shot each hero throws.
const HERO_KIND := {"rogue": "bolt", "knight": "wave", "barbarian": "axe", "mage": "orb", "warden": "bolt"}
const K_BOLT := 0
const K_WAVE := 1
const K_AXE := 2
const K_ORB := 3
const K_GLOW := 4
const K_TAIL := 5

static var _hero_shader: Shader
static var _base_shader: Shader
static var _danger_shader: Shader
static var _mats := {}
static var _flat: QuadMesh
static var _card: QuadMesh
static var _danger_mat: ShaderMaterial
static var _danger_mats := {}

## Version 370 (visual review fix 4): what sits in the middle of an undead shot. Every one
## keeps the pink edge, glow and floor light, so danger still reads at a glance; the middle
## and the tail tell you what was shot. The numbers are the shader's `kind`.
const SHOT_KIND := {"arrow": 1, "bone": 2, "ice": 3, "fire": 4, "water": 5, "spore": 6, "moon": 7, "sand": 8,
	"crystal": 9, "ink": 10, "gear": 11, "star": 12, "dart": 13, "snow": 14,
	# Version 371: each boss its own.
	"crown": 15, "magma": 16, "skull": 17, "hex": 18, "wisp": 19, "trident": 20, "bat": 21, "quill": 22}
## The comet tail behind each (the plain orb's is the danger pink).
const SHOT_TAIL := {"arrow": Color(1.0, 0.45, 0.55), "bone": Color(1.0, 0.5, 0.6), "ice": Color(0.4, 0.75, 1.0),
	"fire": Color(1.0, 0.45, 0.1), "water": Color(0.15, 0.8, 0.9), "spore": Color(0.55, 1.0, 0.25),
	"moon": Color(1.0, 0.2, 0.15), "sand": Color(1.0, 0.72, 0.3), "crystal": Color(0.7, 0.4, 1.0),
	"ink": Color(0.5, 0.35, 1.0), "gear": Color(1.0, 0.6, 0.2), "star": Color(0.75, 0.8, 1.0),
	"dart": Color(1.0, 0.75, 0.35), "snow": Color(0.7, 0.9, 1.0),
	"crown": Color(1.0, 0.3, 0.22), "magma": Color(1.0, 0.4, 0.05), "skull": Color(0.45, 1.0, 0.8),
	"hex": Color(0.7, 0.4, 1.0), "wisp": Color(0.3, 0.85, 1.0), "trident": Color(0.2, 0.85, 0.85),
	"bat": Color(1.0, 0.15, 0.2), "quill": Color(0.6, 0.5, 1.0)}
## v391 (review v388 fix 3, "enemy shots cut to 4 danger shapes"): a skeleton's shot is one
## of four shapes you learn once: an ARROW (archers, the Burst elite's darts), a SHARD (bone,
## ice, crystal, sand, snow, rivets), an EMBER (water, spores, the moon, ink, stars) or a
## FLAME (fire). The place still shows in the shape's colour and its trail. Bosses keep
## their own shots.
const SKELETON_SHAPE := {"arrow": "arrow", "dart": "arrow", "bone": "ice", "ice": "ice", "crystal": "ice",
	"sand": "ice", "snow": "ice", "gear": "ice", "water": "moon", "spore": "moon", "moon": "moon",
	"ink": "moon", "star": "moon", "fire": "fire"}
## What a Bone Spitter spits in each place (in the order of Floors.THEMES).
## Shots that are fire and fly as streaks of flame.
const FLAMING := ["fire", "magma"]
## v437: boss shots whose own middle read as a pickup; they fly as the shared hot comet.
const BOSS_COMET := ["magma"]
## How much of the place's colour an enemy shot's trail keeps (Archero 2 review fix 2).
const TAIL_HINT := 0.2
const PLACE_SHOT := ["bone", "ice", "fire", "water", "spore", "moon", "snow", "sand", "crystal", "ink", "gear", "star", "fire"]


## The shot of the place the run is in.
static func place_shot() -> String:
	return PLACE_SHOT[clampi(Floors.index(Game.floor_num), 0, PLACE_SHOT.size() - 1)]


## The orb's card for a style ("" = the plain orb).
## Version 444 (road to 9.5, rebuild 5, "one effects language"): everything that hurts the
## hero wears the danger pink. A moving trap or a boss's thrown hazard (a saw, an ingot, a
## press, a pendulum, a rolling bookcase) gets this edge over its own look: a hot pink rim
## that throbs, the same pink as every enemy shot.
static var _danger_edge: ShaderMaterial

## Fix 6 of the 80-critic review (Dec 19, access critic: "Colour-blind changes only the floor
## warnings; every enemy shot stays pink"): with Colour-blind on, enemy shots, their trails,
## their floor glow, beam rims and hazard edges take the warnings' colour-blind colour (blue,
## or amber on the icy and drowned floors), so a shot and the floor warning say the same
## thing. The Blood Moon's ice rooms keep the pink (warnings there are ice white).
static var _shown_col := DANGER

static func danger_col() -> Color:
	if Game.colorblind and not Telegraph._ice():
		return Telegraph._cb_color()
	return DANGER


## Puts the colour on the shared danger materials (on a Colour-blind switch and each room).
static func refresh_danger() -> void:
	var c := danger_col()
	_shown_col = c
	var all: Array = _danger_mats.values()
	all.append(_danger_mat)
	for m in all:
		if m is ShaderMaterial:
			m.set_shader_parameter("col", c)
			m.set_shader_parameter("glowc", c)
	for m in [_danger_edge, _rim_mat]:
		if m != null:
			m.set_shader_parameter("col", c)

static func danger_edge() -> ShaderMaterial:
	if _danger_edge == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.12, 0.38, 1.0);
// (painted over, not added: added pink vanished on the Foundry's orange-hot iron)
void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float throb = 0.85 + 0.15 * sin(TIME * 9.0);
	ALBEDO = col.rgb * 1.15;
	ALPHA = clamp(0.1 + 0.95 * smoothstep(0.3, 0.75, rim), 0.0, 1.0) * throb;
}
"""
		_danger_edge = ShaderMaterial.new()
		_danger_edge.shader = sh
		_danger_edge.set_shader_parameter("col", danger_col())
	return _danger_edge


## Version 482 (review of 479 fix 3): on a boss that is already pink or violet (the Crystal
## Tyrant) the pink edge vanished; this one burns white-hot pink, the same family, brighter.
static var _danger_hot: ShaderMaterial

static func danger_edge_hot() -> ShaderMaterial:
	if _danger_hot == null:
		_danger_hot = danger_edge().duplicate()
		_danger_hot.set_shader_parameter("col", Color(1.0, 0.82, 0.9))
	return _danger_hot


static func mark_danger_hot(n: Node) -> void:
	var g := n as GeometryInstance3D
	if g != null and not (g is GPUParticles3D) and not (g is CPUParticles3D):
		g.material_overlay = danger_edge_hot()
	for c in n.get_children():
		mark_danger_hot(c)


## Puts the danger edge over every mesh under `n` (see danger_edge).
static func mark_danger(n: Node) -> void:
	var g := n as GeometryInstance3D
	if g != null and not (g is GPUParticles3D) and not (g is CPUParticles3D):
		g.material_overlay = danger_edge()
	for c in n.get_children():
		mark_danger(c)


## Version 452 (review of 446, fix 6, "every harmful thing wears the danger look"): the danger
## edge for a FLAT harmful zone (a spike tile, a fire crack, a gas cloud, a bandage's strip,
## a ring of frost): a pink line round its shape on the floor with a dark line outside it, so
## it shows on pale and on pink floors alike. Its owner sets how strong it is each frame with
## danger_outline_set (0 hides it; it throbs on its own). `size` is the zone's full width and
## depth; `oval` draws an oval instead of a box. Each outline has its own material.
static func danger_outline(parent: Node3D, size: Vector2, oval := false, width := 0.09, y := 0.05) -> MeshInstance3D:
	var hot := danger_col()   # (fix 6: the colour-blind colour when that is on)
	var key := "%s_%.2f_%.2f_%.2f_%s" % ["o" if oval else "r", size.x, size.y, width, hot.to_html()]
	if not _outline_meshes.has(key):
		_outline_meshes[key] = _outline_mesh(size, oval, width, hot)
	var mi := MeshInstance3D.new()
	mi.mesh = _outline_meshes[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 7   # (build 982: 2; danger marks over the hero's own effects)
	m.albedo_color = Color(1, 1, 1, 0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, y, 0)
	mi.visible = false
	parent.add_child(mi)
	return mi


## How strong the danger outline `mi` is now (0-1); it throbs faster as `a` nears 1.
static func danger_outline_set(mi: MeshInstance3D, a: float) -> void:
	if mi == null:
		return
	a = clampf(a, 0.0, 1.0)
	mi.visible = a > 0.01
	if not mi.visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var throb := 0.8 + 0.2 * sin(t * (6.0 + 6.0 * a))
	(mi.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, a * throb)


static var _outline_meshes := {}


static func _outline_mesh(size: Vector2, oval: bool, width: float, hot := DANGER) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ink := Color(0.08, 0.0, 0.03, 0.85)
	var pink := Color(hot.r * 1.15, hot.g * 1.15, hot.b * 1.15, 1.0)
	var hw := size * 0.5
	# Bands, outside in: dark ink, then the pink line.
	var bands := [[0.0, width * 0.4, ink], [width * 0.4, width * 1.4, pink]]
	var n := 40 if oval else 4
	for band: Array in bands:
		var o: float = band[0]
		var i: float = band[1]
		var col: Color = band[2]
		for k in n:
			var p0: Array = _outline_pt(hw, oval, k, n, o, i)
			var p1: Array = _outline_pt(hw, oval, (k + 1) % n, n, o, i)
			v.append_array([p0[0], p1[0], p1[1], p0[0], p1[1], p0[1]])
			for q in 6:
				c.append(col)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## The outer and inner points of corner (or step) `k` of `n`, `o` and `i` in from the edge.
static func _outline_pt(hw: Vector2, oval: bool, k: int, n: int, o: float, i: float) -> Array:
	if oval:
		var a := TAU * k / n
		var d := Vector2(cos(a), sin(a))
		var po := Vector2(d.x * maxf(hw.x - o, 0.01), d.y * maxf(hw.y - o, 0.01))
		var pi := Vector2(d.x * maxf(hw.x - i, 0.01), d.y * maxf(hw.y - i, 0.01))
		return [Vector3(po.x, 0, po.y), Vector3(pi.x, 0, pi.y)]
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	var s: Vector2 = corners[k]
	var po2 := Vector2(s.x * maxf(hw.x - o, 0.01), s.y * maxf(hw.y - o, 0.01))
	var pi2 := Vector2(s.x * maxf(hw.x - i, 0.01), s.y * maxf(hw.y - i, 0.01))
	return [Vector3(po2.x, 0, po2.y), Vector3(pi2.x, 0, pi2.y)]


static func danger_mat(style: String) -> ShaderMaterial:
	_shaders()
	if not SHOT_KIND.has(style):
		return _danger_mat
	if not _danger_mats.has(style):
		var m := ShaderMaterial.new()
		m.shader = _danger_shader
		m.set_shader_parameter("col", danger_col())
		var sk: String = SKELETON_SHAPE.get(style, style)
		# v434 (re-review of v428, fix 5): a skeleton's shard or ember is the shared hot
		# comet now (kind 0), its glow the danger pink; the place's colour is in its trail only.
		# v437 (12-critic review fix 4, "boss shots look like rewards"): a boss's shot is in the
		# same danger language too: its glow is the danger pink (it was the boss's own colour),
		# and the Colossus's magma, read as orange candy flowers, is the hot comet.
		m.set_shader_parameter("kind", 0 if sk in ["ice", "moon"] or style in BOSS_COMET else SHOT_KIND[sk])
		m.set_shader_parameter("glowc", danger_col())
		m.render_priority = 8   # (build 982: 1)
		_danger_mats[style] = m
	return _danger_mats[style]
static var _floor_mats := {}


static func _shaders() -> void:
	if _hero_shader != null:
		return
	_flat = QuadMesh.new()
	_flat.size = Vector2.ONE
	_flat.orientation = PlaneMesh.FACE_Y
	_card = QuadMesh.new()
	_card.size = Vector2.ONE
	_hero_shader = Shader.new()
	U.hero_at_param()
	_hero_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform int kind = 0;
uniform bool bill = false;
varying vec2 q;
varying vec3 wpos;
""" + U.NEAR_HERO + """
void vertex() {
	wpos = bill ? MODEL_MATRIX[3].xyz : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bill) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_MATRIX[3].z -= behind_hero(wpos);   // (v699: a glow on the hero sits behind her body)
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
		q = VERTEX.xy * 2.0;
	} else {
		q = VERTEX.xz * 2.0;
	}
}
float sat(float x) { return clamp(x, 0.0, 1.0); }
void fragment() {
	vec2 p = q;   // -1..1; on flat cards -y is the way the shot flies
	vec3 hot = mix(col.rgb, vec3(1.0), 0.45);   // (v698: 0.8, which read white)
	vec3 white_hot = mix(col.rgb, vec3(1.0), 0.82);   // (v725, review of 708 fix 4: a white-hot core, thin, inside the hero's colour)
	vec3 c = vec3(0.0);
	if (kind == 0) {
		// Bolt: a bright dart with a white edge and a tail that thins and fades.
		float t = sat((p.y + 0.82) / 1.82);
		float w = mix(0.34, 0.03, t);
		float ax = abs(p.x);
		float core = 1.0 - smoothstep(w * 0.16, w * 0.42, ax);
		float glow = 1.0 - smoothstep(w * 0.25, w * 1.5 + 0.06, ax);
		float fade = pow(1.0 - t, 1.4) * smoothstep(-1.0, -0.8, p.y);
		c = (col.rgb * glow + mix(hot, white_hot, 1.0 - smoothstep(0.0, 0.45, t)) * core * 1.2) * fade;
	} else if (kind == 1) {
		// Sword wave: a crescent bowed forward, white on its leading edge, with a soft wake.
		float d = length(p - vec2(0.0, 1.25));
		float R = 2.0;
		float tips = 1.0 - smoothstep(0.35, 0.98, abs(p.x));
		float edge = 1.0 - smoothstep(0.0, 0.28, abs(d - R));
		float line = 1.0 - smoothstep(0.0, 0.08, abs(d - R + 0.04));
		float wake = smoothstep(R - 1.3, R, d) * step(d, R) * 0.6;
		c = (col.rgb * (edge * 0.9 + wake) + white_hot * line * 1.1) * tips;
	} else if (kind == 2) {
		// Two swooshes chasing round a spinning axe (v493, review of 489 fix 4: a full blur
		// ring with a lit middle read as a blue disc, a pickup or a portal).
		float rr = length(p);
		float sw = pow(max(0.0, sin(atan(p.y, p.x) * 2.0 - TIME * 30.0)), 3.0);
		c = col.rgb * (1.0 - smoothstep(0.0, 0.1, abs(rr - 0.8))) * 0.75 * sw;
	} else if (kind == 3) {
		// Magic orb: a white heart in a swirling glow.
		float r = length(p);
		float ang = atan(p.y, p.x);
		float sw = 0.5 + 0.5 * sin(ang * 3.0 + TIME * 9.0 - r * 8.0);
		float body = 1.0 - smoothstep(0.32, 0.5, r);
		float core = 1.0 - smoothstep(0.0, 0.3, r);
		float halo = (1.0 - smoothstep(0.35, 1.0, r)) * (0.25 + 0.4 * sw);
		c = col.rgb * (body * (0.55 + 0.45 * sw) + halo) + white_hot * core * 1.2;
	} else if (kind == 4) {
		// Soft glow: the head of a shot, a flash where it lands.
		float g = 1.0 - smoothstep(0.0, 1.0, length(p));
		c = col.rgb * g * g + hot * pow(g, 5.0) * 0.9;
	} else {
		// Comet tail: wide at the front, thin and gone at the back.
		float t = sat((p.y + 1.0) / 2.0);
		float w = mix(0.75, 0.08, t);
		float g = 1.0 - smoothstep(0.0, w, abs(p.x));
		c = col.rgb * g * pow(1.0 - t, 1.5) * (1.0 - 0.5 * busy);   // (build 982: trails step back in a packed fight)
	}
	ALBEDO = c * col.a * near_hero(wpos);   // (v539: half as bright over the hero)
}
"""
	_danger_shader = Shader.new()
	_danger_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.12, 0.38, 1.0);
uniform vec4 glowc : source_color = vec4(1.0, 0.12, 0.38, 1.0);
uniform int kind = 0;
varying vec2 q;
varying vec2 fdir;
void vertex() {
	// (which way the shot flies, as the screen sees it, so its shape points that way)
	vec3 f = (VIEW_MATRIX * vec4(-MODEL_MATRIX[2].xyz, 0.0)).xyz;
	fdir = normalize(f.xy + vec2(0.0, 0.0001));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	q = VERTEX.xy * 2.0;
}
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
vec2 turn(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}
void fragment() {
	float r = length(q) / (1.0 + 0.07 * sin(TIME * 14.0));
	float inner = 1.0 - smoothstep(0.54, 0.58, r);
	float ring = 1.0 - smoothstep(0.66, 0.70, r);
	float g = 1.0 - smoothstep(0.62, 1.0, r);
	vec3 dark = vec3(0.05, 0.0, 0.03);
	if (kind == 0) {
		// v434 (re-review of v428, fix 5, "one danger look"): every plain undead shot is a hot
		// comet pointing the way it flies: a white-hot head, red-pink body thinning to a point
		// behind, a near-black line and the danger-pink rim round it, a soft pink glow. (The
		// round orb read as a badge; the v425 cut gems read as loot.)
		vec2 Q0 = q * 0.82;
		vec2 u0 = vec2(Q0.x * fdir.y - Q0.y * fdir.x, dot(Q0, fdir));
		vec2 h0 = u0 - vec2(0.0, 0.16);
		float t0 = clamp(-h0.y / 0.98, 0.0, 1.0);
		float flick = 0.025 * sin(TIME * 18.0 + u0.y * 9.0) * t0;
		float d0 = h0.y > 0.0 ? length(h0) - 0.34 : abs(u0.x + flick) - 0.34 * (1.0 - t0) * (1.0 - 0.25 * t0);
		d0 = max(d0, -0.82 - u0.y);
		float heat = 1.0 - smoothstep(0.0, 0.3, length(h0 * vec2(1.0, 0.7)));
		vec3 body = mix(col.rgb * 0.85, vec3(1.0, 0.45, 0.35), 1.0 - smoothstep(0.1, 0.5, t0));
		// (v698, 12-critic review of 686 fix 3: "enemy shots get one pink-red core": the
		// white-hot head is a hot pink now, light only at its very heart)
		body = mix(body, mix(vec3(1.0, 0.36, 0.5), vec3(1.0, 0.8, 0.84), heat * heat), heat);
		float fill0 = 1.0 - smoothstep(-0.012, 0.012, d0);
		float line0 = 1.0 - smoothstep(0.03, 0.05, d0);
		float rim0 = 1.0 - smoothstep(0.09, 0.115, d0);
		float edge0 = 1.0 - smoothstep(0.8, 1.0, length(q));
		float halo0 = exp(-max(d0, 0.0) * 4.5) * 0.9 * edge0;
		vec3 c0 = mix(glowc.rgb, col.rgb, rim0);
		c0 = mix(c0, dark, line0);
		ALBEDO = mix(c0, body, fill0);
		ALPHA = max(max(rim0, halo0), fill0) * edge0;
	} else {
		// Version 370: the pink edge stays, the middle is the shot's own shape. `u` is
		// the card turned so +y is the way the shot flies; `d` is how far outside the
		// shape a point is, `mc` the shape's colour and `bg` the middle behind it.
		vec2 Q = q * 0.82;
		vec2 u = vec2(Q.x * fdir.y - Q.y * fdir.x, dot(Q, fdir));
		float rr = length(u);
		float ang = atan(u.y, u.x);
		float d = 1.0;
		vec3 mc = vec3(1.0);
		vec3 bg = vec3(0.16, 0.0, 0.07);
		if (kind == 1) {
			// Arrow: shaft, steel head, pink feathers. Longer than the orb.
			// (v391: a thicker shaft and a head half as big again, so it reads as an arrow
			// at phone size, not a thin stick)
			float shaft = seg(u, vec2(0.0, -0.8), vec2(0.0, 0.4)) - 0.085;
			float head = max((abs(u.x) - 0.44 * (0.98 - u.y) / 0.62) * 0.85, 0.36 - u.y);
			vec2 fa = vec2(abs(u.x), u.y);
			float fl = min(seg(fa, vec2(0.0, -0.44), vec2(0.2, -0.66)), seg(fa, vec2(0.0, -0.66), vec2(0.2, -0.88))) - 0.045;
			d = min(shaft, min(head, fl));
			mc = head <= d ? vec3(0.9, 0.96, 1.0) : (fl <= d ? vec3(1.0, 0.5, 0.68) : vec3(1.0, 0.84, 0.5));
		} else if (kind == 2) {
			// Bone: a little bone, tumbling.
			vec2 b = turn(u, TIME * 7.0);
			d = seg(b, vec2(-0.24, 0.0), vec2(0.24, 0.0)) - 0.08;
			d = min(d, length(vec2(abs(b.x) - 0.3, abs(b.y) - 0.1)) - 0.125);
			mc = vec3(1.0, 0.94, 0.78);
			bg = vec3(0.2, 0.01, 0.1);
		} else if (kind == 3) {
			// Ice: a long shard with two small ones beside it.
			// v391: one solid diamond in the place's colour, lit on one side (three thin
			// shards side by side read as a sticker).
			d = (abs(u.x) / 0.34 + abs(u.y - 0.02) / 0.66 - 1.0) * 0.26;
			mc = u.x > 0.0 ? mix(glowc.rgb, vec3(1.0), 0.8) : glowc.rgb;
			bg = glowc.rgb * 0.18;
		} else if (kind == 4) {
			// Fire (Version 379): a blazing head trailing a long licking flame, not a badge.
			vec2 h = u - vec2(0.0, 0.32);
			float t = clamp(-h.y / 1.05, 0.0, 1.0);
			float wob = (sin(u.y * 11.0 + TIME * 22.0) * 0.06 + sin(u.y * 23.0 - TIME * 31.0) * 0.025) * t;
			d = h.y > 0.0 ? length(h) - 0.27 : abs(u.x + wob) - 0.27 * (1.0 - t) * (1.0 - 0.35 * t);
			d = max(d, -0.8 - u.y);
			mc = mix(vec3(1.0, 0.97, 0.7), vec3(1.0, 0.55, 0.06), smoothstep(0.02, 0.3, length(h * vec2(1.3, 0.55))));
			mc = mix(mc, vec3(0.85, 0.12, 0.02), smoothstep(0.45, 1.0, t));
			bg = vec3(0.26, 0.01, 0.0);
		} else if (kind == 5) {
			// Water: a drop with a glint and two small bubbles behind.
			d = length(u - vec2(0.0, 0.1)) - 0.3;
			d = min(d, length(u - vec2(-0.2, -0.36)) - 0.09);
			d = min(d, length(u - vec2(0.17, -0.42)) - 0.06);
			mc = mix(vec3(0.85, 1.0, 1.0), vec3(0.05, 0.75, 0.95), smoothstep(0.06, 0.12, length(u - vec2(-0.1, 0.2))));
			bg = vec3(0.0, 0.07, 0.22);
		} else if (kind == 6) {
			// Spore: a puff with six seeds going round it.
			vec2 sp = turn(u, TIME * 2.0);
			float a6 = mod(atan(sp.y, sp.x), TAU / 6.0) - TAU / 12.0;
			d = min(rr - 0.2, length(rr * vec2(cos(a6), sin(a6)) - vec2(0.38, 0.0)) - 0.085);
			mc = vec3(0.66, 1.0, 0.2);
			bg = vec3(0.02, 0.14, 0.04);
		} else if (kind == 7) {
			// Version 387 (visual review of v383, fix 6): a blood-red ember, white-hot inside
			// (a flat crescent badge before).
			d = rr - 0.31 - 0.03 * sin(ang * 4.0 + TIME * 6.0);
			// (v391: the ember of every place, in the place's colour; the moon's stays blood red)
			mc = mix(glowc.rgb * 0.62, mix(glowc.rgb, vec3(1.0, 0.92, 0.85), 0.65), smoothstep(0.02, 0.24, -d));
		} else if (kind == 8) {
			// Sand: a turning swirl.
			float sw8 = sin(ang * 2.0 + rr * 12.0 - TIME * 7.0);
			d = min(max(rr - 0.5, (0.15 - sw8) * 0.08), rr - 0.1);
			mc = vec3(1.0, 0.78, 0.3);
			bg = vec3(0.22, 0.1, 0.01);
		} else if (kind == 9) {
			// Crystal: a cut gem.
			vec2 a9 = abs(vec2(u.x, u.y * 0.78));
			d = max(a9.x, a9.x * 0.5 + a9.y * 0.866) - 0.3;
			mc = mix(vec3(0.6, 0.32, 1.0), vec3(1.0, 0.9, 1.0), step(0.0, u.x) * 0.55 + step(0.1, u.y) * 0.45);
			bg = vec3(0.1, 0.01, 0.24);
		} else if (kind == 10) {
			// Ink (v387): a drop of ink flying round end first, glowing violet in its middle
			// (a blot on a round of parchment before).
			vec2 hi = u - vec2(0.0, 0.18);
			float ti = clamp(-hi.y / 0.7, 0.0, 1.0);
			d = hi.y > 0.0 ? length(hi) - 0.28 : abs(u.x) - 0.28 * (1.0 - ti) * (1.0 - 0.3 * ti);
			d = max(d, -0.52 - u.y);
			mc = mix(vec3(0.05, 0.0, 0.12), vec3(0.62, 0.48, 1.0), smoothstep(0.03, 0.2, -d));
			mc = mix(mc, vec3(1.0), 1.0 - smoothstep(0.03, 0.07, length(u - vec2(-0.1, 0.3))));
		} else if (kind == 11) {
			// Gear (v387): a red-hot rivet of brass shot out of the Foundry, glowing inside
			// (a turning cog badge before).
			d = seg(u, vec2(0.0, -0.22), vec2(0.0, 0.26)) - 0.18;
			float th = 0.5 + 0.5 * sin(u.y * 26.0 - TIME * 20.0);
			mc = mix(vec3(0.75, 0.32, 0.06), vec3(1.0, 0.93, 0.6), smoothstep(0.02, 0.15, -d));
			mc *= mix(0.82, 1.0, th);
		} else if (kind == 12) {
			// Star: four points, slowly turning.
			vec2 a12 = abs(turn(u, TIME * 1.5)) + 0.0001;
			d = (pow(a12.x, 0.6) + pow(a12.y, 0.6) - pow(0.52, 0.6)) * 0.4;
			mc = vec3(1.0, 0.98, 0.72);
			bg = vec3(0.07, 0.0, 0.16);
		} else if (kind == 13) {
			// Bone dart: one long spike.
			float w = u.y > 0.35 ? 0.2 * (0.98 - u.y) / 0.63 : 0.2 * (u.y + 0.9) / 1.25;
			d = (abs(u.x) - w) * 0.9;
			mc = mix(vec3(1.0, 0.8, 0.36), vec3(1.0, 1.0, 0.88), 1.0 - smoothstep(0.0, 0.07, abs(u.x)));
			bg = vec3(0.2, 0.07, 0.0);
		} else if (kind == 14) {
			// Snow (v387): a ball of packed frost with a crust of little points, bright inside
			// (a flat snowflake badge before).
			vec2 sn = turn(u, TIME * 2.0);
			d = rr - 0.3 - 0.04 * smoothstep(0.2, 1.0, sin(atan(sn.y, sn.x) * 7.0));
			mc = mix(vec3(0.45, 0.72, 1.0), vec3(1.0), smoothstep(0.02, 0.22, -d));
		} else if (kind == 15) {
			// Version 387: the Skeleton King throws a gold blade with a red gem, point first
			// (a crown badge before).
			float wk = u.y > 0.1 ? 0.3 * (0.66 - u.y) / 0.56 : 0.3 * (u.y + 0.58) / 0.68;
			d = max((abs(u.x) - wk) * 0.85, -0.58 - u.y);
			// (v434, fix 5 of the v428 re-review: a white-hot blade on a red glow; the gold one
			// with a gem read as a coin or loot to pick up)
			mc = mix(vec3(1.0, 0.45, 0.4), vec3(1.0, 0.97, 0.93), 1.0 - smoothstep(0.0, 0.09, abs(u.x)));
			mc = mix(vec3(0.6, 0.0, 0.08), mc, smoothstep(0.07, 0.09, length(u - vec2(0.0, 0.02))));
		} else if (kind == 16) {
			// Magma (the Cinder Colossus, v387): molten rock, yellow-hot inside, a thin cracked
			// crust round the edge (black rock with thin cracks read as a rune badge).
			d = rr - 0.42 - 0.04 * sin(ang * 5.0 + 1.0 + TIME * 3.0);
			float crack = min(abs(sin(u.x * 5.0 + sin(u.y * 6.0) * 1.3 + 0.5)), abs(sin(u.y * 4.5 + sin(u.x * 7.0) * 1.1 + 1.2)));
			vec3 crust = mix(vec3(1.0, 0.55, 0.08), vec3(0.2, 0.07, 0.04), smoothstep(0.08, 0.22, crack));
			vec3 molten = mix(vec3(1.0, 0.5, 0.06), vec3(1.0, 0.95, 0.62), smoothstep(0.1, 0.32, -d));
			mc = mix(crust, molten, smoothstep(0.05, 0.13, -d));
		} else if (kind == 17) {
			// Soul (the Lich, v387): a green soul flame, white at its heart, flickering behind
			// (a skull badge before).
			vec2 hs = u - vec2(0.0, 0.16);
			float ts = clamp(-hs.y / 0.72, 0.0, 1.0);
			float wobs = sin(u.y * 12.0 + TIME * 16.0) * 0.09 * ts;
			d = hs.y > 0.0 ? length(hs) - 0.29 : abs(u.x + wobs) - 0.29 * (1.0 - ts * ts);
			d = max(d, -0.56 - u.y);
			mc = mix(vec3(0.1, 0.75, 0.45), vec3(0.9, 1.0, 0.92), smoothstep(0.03, 0.2, -d));
		} else if (kind == 18) {
			// Hex (the Lich's bolts, v387): a long violet spike, lit on one face, bright down
			// its middle (an eye badge before).
			d = (abs(u.x) / 0.19 + abs(u.y - 0.02) / 0.58 - 1.0) * 0.16;
			mc = mix(vec3(0.48, 0.2, 0.95), vec3(0.95, 0.85, 1.0), step(0.0, u.x) * 0.45);
			mc = mix(mc, vec3(1.0, 0.95, 1.0), 1.0 - smoothstep(0.0, 0.05, abs(u.x)));
		} else if (kind == 19) {
			// Wisp (the Lich's spirals): a cold ghost flame with two eyes.
			vec2 hw = u - vec2(0.0, 0.14);
			float tw = clamp(-hw.y / 0.66, 0.0, 1.0);
			float wobw = sin(u.y * 11.0 + TIME * 14.0) * 0.08 * tw;
			d = hw.y > 0.0 ? length(hw) - 0.3 : abs(u.x + wobw) - 0.3 * (1.0 - tw * tw);
			d = max(d, -0.54 - u.y);
			mc = mix(vec3(0.0, 0.08, 0.14), mix(vec3(0.9, 1.0, 1.0), vec3(0.2, 0.85, 1.0), smoothstep(0.0, 0.5, -hw.y + 0.1)),
				smoothstep(0.065, 0.09, length(vec2(abs(u.x) - 0.12, u.y - 0.2))));
			bg = vec3(0.0, 0.08, 0.18);
		} else if (kind == 20) {
			// Trident (the Tidecaller): three prongs first.
			vec2 ta = vec2(abs(u.x), u.y);
			d = min(seg(u, vec2(0.0, -0.5), vec2(0.0, 0.52)), min(seg(ta, vec2(0.27, 0.0), vec2(0.27, 0.42)), seg(ta, vec2(0.0, 0.0), vec2(0.27, 0.0)))) - 0.06;
			mc = vec3(0.65, 1.0, 0.92);
			bg = vec3(0.0, 0.1, 0.24);
		} else if (kind == 21) {
			// Bat (the Blood Moon Queen): black wings across a pale moon.
			float ba = abs(u.x);
			d = max(ba - 0.5, max(u.y - (0.2 - 0.3 * ba), (-0.2 + 0.5 * ba + 0.1 * abs(sin(ba * TAU * 2.0)) - u.y)) * 0.8);
			d = min(d, min(length(u - vec2(0.0, 0.14)) - 0.12, length(vec2(ba - 0.08, u.y - 0.27)) - 0.05));
			mc = mix(vec3(1.0, 0.1, 0.1), vec3(0.03, 0.0, 0.02), smoothstep(0.02, 0.035, length(vec2(ba - 0.05, u.y - 0.15))));
			bg = vec3(0.8, 0.5, 0.42);
		} else {
			// Quill (the Ink Double): a white feather, black nib first. Longer than the orb.
			float tq = clamp((u.y + 0.85) / 1.25, 0.0, 1.0);
			float feather = max(abs(u.x) - 0.24 * sin(tq * PI) * (0.55 + 0.45 * tq), max(-0.85 - u.y, u.y - 0.4));
			float nib = max((abs(u.x) - 0.09 * (0.95 - u.y) / 0.55) * 0.9, 0.4 - u.y);
			d = min(feather, nib);
			mc = nib <= d ? vec3(0.02, 0.0, 0.06) : mix(vec3(0.55, 0.4, 0.95), vec3(0.96, 0.96, 1.0), smoothstep(0.015, 0.04, abs(u.x)));
			bg = vec3(0.07, 0.03, 0.2);
		}
		// Version 379 (visual review of 375, fix 4): no round badge behind it any more, so it
		// reads as a thing flying, not a menu icon. The shape keeps a dark line, then a band of
		// the danger pink that hugs the shape, then a glow in the shot's own colour.
		// Version 387 (visual review of v383, fix 6): every shape is a solid thing, a little
		// darker at its edge and hot in its middle, and the glow round it (in the colour of
		// the place or the boss) is bigger, so floors differ by more than the shape. The pink
		// band stays as the shared mark of danger, a little thinner.
		mc *= mix(0.72, 1.0, smoothstep(0.0, 0.045, -d));
		mc = mix(mc, vec3(1.0, 0.3, 0.46), smoothstep(0.07, 0.2, -d) * 0.85);   // (v698: every skeleton shot's core is the one pink-red, was a warm white)
		float fill = 1.0 - smoothstep(-0.012, 0.012, d);
		float line = 1.0 - smoothstep(0.03, 0.05, d);
		float rim = 1.0 - smoothstep(0.085, 0.108, d);
		float edge = 1.0 - smoothstep(0.8, 1.0, length(q));
		float halo = exp(-max(d, 0.0) * 5.0) * 0.95 * edge;
		vec3 c = mix(glowc.rgb, col.rgb, rim);
		c = mix(c, dark, line);
		ALBEDO = mix(c, mc, fill);
		ALPHA = max(max(rim, halo), fill) * edge;
	}
}
"""
	_danger_mat = ShaderMaterial.new()
	_danger_mat.shader = _danger_shader
	_danger_mat.set_shader_parameter("col", danger_col())
	_danger_mat.render_priority = 8


static var _volley_shader: Shader
static var _volley_mats := {}

## The dark blade inside a Shadow Volley knife (drawn over the glow, not added to it).
static func _volley_mat(col: Color) -> ShaderMaterial:
	var key := col.to_html()
	if _volley_mats.has(key):
		return _volley_mats[key]
	if _volley_shader == null:
		_volley_shader = Shader.new()
		_volley_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 rim : source_color = vec4(0.8, 0.5, 1.0, 1.0);
varying vec2 q;
void vertex() { q = VERTEX.xz * 2.0; }
void fragment() {
	vec2 p = q;   // -y is the way it flies: the point is at the front
	float y = p.y;
	float w = y < -0.3 ? 0.9 * (y + 1.0) / 0.7 : 0.9 * (0.75 - y) / 1.05;
	w = max(w, 0.0);
	float ax = abs(p.x);
	float inside = 1.0 - smoothstep(w - 0.12, w, ax);
	float deep = smoothstep(0.1, 0.65, (w - ax) / max(w, 0.01));
	vec3 dark = vec3(0.17, 0.04, 0.3);
	vec3 edge = mix(rim.rgb, vec3(1.0), 0.35);
	ALBEDO = mix(edge, dark, deep);
	ALPHA = inside * step(-1.0, y) * step(y, 0.75);
}
"""
	var m := ShaderMaterial.new()
	m.shader = _volley_shader
	m.set_shader_parameter("rim", col)
	m.render_priority = 2
	_volley_mats[key] = m
	return m


static func hero_mat(kind: int, col: Color, bill := false) -> ShaderMaterial:
	_shaders()
	var key := "%d%s%s" % [kind, col.to_html(), bill]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = _hero_shader
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("bill", bill)
	_mats[key] = m
	return m


## v391 (review v388 fix 3, "hero shots take the hero's colour"): hero shots are light
## added to the picture, so on a pale floor (sand, ice, bone) they washed out to white and
## vanished. Under each one now lies a solid card of the same shape in the hero's own colour,
## full strength, with a dark ink rim: the added light glows on top of something solid.
static func base_mat(kind: int, col: Color, bill := false) -> ShaderMaterial:
	if _base_shader == null:
		_base_shader = Shader.new()
		_base_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform int kind = 0;
uniform bool bill = false;
varying vec2 q;
void vertex() {
	if (bill) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
		q = VERTEX.xy * 2.0;
	} else {
		q = VERTEX.xz * 2.0;
	}
}
float sat(float x) { return clamp(x, 0.0, 1.0); }
void fragment() {
	vec2 p = q;
	float m = 0.0;
	float inner = 0.0;
	float halo = 0.0;   // a pale edge outside the ink rim, so a blue dart shows on a blue floor
	vec3 paint = col.rgb;
	if (kind == 0) {
		// Version 402 (re-review of v400, fix 2): a chunky dart, about twice as wide, with a
		// point at the front and a thick ink rim. It was a thin streak that read as white.
		float t = sat((p.y + 0.9) / 1.8);
		float w = mix(0.74, 0.08, pow(t, 0.8)) * smoothstep(0.0, 0.16, t);   // (v725: 0.62 at the head, a chunkier dart)
		float ax = abs(p.x);
		float fade = (1.0 - smoothstep(0.72, 0.98, t)) * step(-0.9, p.y);
		m = (1.0 - smoothstep(w - 0.05, w, ax)) * fade;
		inner = (1.0 - smoothstep(w * 0.6 - 0.05, w * 0.6, ax)) * smoothstep(0.04, 0.1, t);
		halo = (1.0 - smoothstep(w + 0.03, w + 0.11, ax)) * fade * smoothstep(0.0, 0.1, t);
		paint = mix(col.rgb * 1.1, col.rgb * 0.7, smoothstep(0.1, 0.9, t));
		paint = mix(paint, vec3(1.0), 0.18 * (1.0 - smoothstep(0.0, w * 0.3 + 0.02, ax)));   // a light spine (v698: 0.4)
	} else if (kind == 1) {
		// (Version 402, critic: the Knight's wave was still a thin line.) A thick gold crescent
		// laid a little ahead of the light (see ShotLook.hero), with a light leading edge.
		float d = length(p - vec2(0.0, 1.47));
		float tips = 1.0 - smoothstep(0.4, 0.95, abs(p.x));
		float band = abs(d - 2.0);
		m = (1.0 - smoothstep(0.42, 0.49, band)) * tips;   // (v725: 0.34-0.41, a chunkier crescent)
		inner = (1.0 - smoothstep(0.28, 0.35, band)) * tips;
		halo = (1.0 - smoothstep(0.5, 0.58, band)) * tips;
		paint = mix(col.rgb * 0.8, mix(col.rgb, vec3(1.0), 0.15), smoothstep(0.1, -0.2, d - 2.0));   // (v698: 0.45, a yellow-white edge like the fire beams)
	} else if (kind == 2) {
		// A spinning saw ring round the Barbarian's thrown axe, in his colour (version 402).
		float r = length(p);
		float band = abs(r - 0.72);
		m = 1.0 - smoothstep(0.2, 0.25, band);
		inner = 1.0 - smoothstep(0.11, 0.15, band);
		paint = col.rgb * (0.78 + 0.32 * sin(atan(p.y, p.x) * 3.0 - TIME * 26.0));
	} else {
		// v604 (review of 598, fix 6: "cyan balls with dark rims read as bombs", next to the
		// round blue Bomber): the Mage's orb is a spinning four-point star of light, white in
		// the middle, not a solid ball.
		float r = length(p);
		float a = atan(p.y, p.x) + TIME * 5.0;
		float star = mix(0.24, 0.66, pow(abs(cos(a * 2.0)), 5.0));
		float d = r - star;
		m = 1.0 - smoothstep(-0.02, 0.03, d);
		inner = 1.0 - smoothstep(-0.1, -0.05, d);
		halo = 1.0 - smoothstep(0.04, 0.12, d);
		paint = mix(col.rgb, vec3(1.0), 0.55 * (1.0 - smoothstep(0.05, 0.3, r)));   // (v698: a pale heart, not white)
	}
	vec3 ink = mix(vec3(0.92, 0.95, 1.0), vec3(0.05, 0.03, 0.07), m);
	ALBEDO = mix(ink, paint, inner);
	ALPHA = max(m, halo * 0.7) * col.a;
}
"""
	var key := "base%d%s%s" % [kind, col.to_html(), bill]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = _base_shader
	# the hero's colour at full strength (the shot's own colour is often a pale tint of it)
	var c := Color.from_hsv(col.h, maxf(col.s, 0.82), minf(1.0, maxf(col.v, 0.9)), 0.95)   # (v698: 0.7 / 0.85)
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("bill", bill)
	m.render_priority = -1   # under the glow
	_mats[key] = m
	return m


static var _rim_mat: ShaderMaterial

## Version 402 (re-review of v400, fix 2): the enemy rim of a beam. A flat strip (UV.x goes
## across it) with a band of the undead shot colour and a dark ink edge down both sides,
## clear in the middle where the beam's own light is. A white-blue ice beam or a gold
## sunbeam read as the hero's own light without it.
static func beam_rim(parent: Node3D, width: float, length: float, pos := Vector3.ZERO) -> MeshInstance3D:
	if _rim_mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.12, 0.38, 1.0);
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float ends = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.86, 1.0, UV.y));
	float band = smoothstep(0.4, 0.58, x) * (1.0 - smoothstep(0.95, 1.0, x)) * ends;
	ALBEDO = mix(col.rgb, vec3(0.16, 0.0, 0.07), smoothstep(0.8, 0.88, x));
	ALPHA = band * 0.92;
}
"""
		_rim_mat = ShaderMaterial.new()
		_rim_mat.shader = sh
		_rim_mat.set_shader_parameter("col", danger_col())
		_rim_mat.render_priority = -1   # under the beam's own light
	_shaders()
	return _put(parent, _flat, _rim_mat, Vector3(width, 1.0, length), pos)


## A soft pool of coloured light on the floor under a shot.
static func floor_mat(col: Color) -> StandardMaterial3D:
	var key := col.to_html()
	if _floor_mats.has(key):
		return _floor_mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = U.soft_circle()
	m.albedo_color = col
	_floor_mats[key] = m
	return m


## (Dec 9, review of 759 fix 1) a streak behind a hero shot, grown out of the weapon tip
## by the shot (Projectile._grow_tails), so it never trails back through the hero.
static func _tail(mi: MeshInstance3D) -> MeshInstance3D:
	mi.set_meta("tail", true)
	return mi


static func _put(parent: Node3D, mesh: Mesh, mat: Material, size: Vector3, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = size
	mi.position = pos
	parent.add_child(mi)
	return mi


## v437 (fix 4): the danger card (white-hot middle, dark line, pink rim) on any thrown or
## falling thing that is not a Projectile (the Star Eater's falling stars), `d` across.
static func danger_card(parent: Node3D, d: float) -> MeshInstance3D:
	_shaders()
	return _put(parent, _card, danger_mat(""), Vector3(d, d, 1.0))


## Builds an undead orb on `p` (which faces the way it flies). `r` is about the size it
## hits, `style` what is in its middle (see SHOT_KIND; "" = the plain orb). Returns the node that grows in when the shot appears.
static func danger(p: Projectile, r: float, height: float, style := "") -> Node3D:
	_shaders()
	var look := Node3D.new()
	p.add_child(look)
	var d := r * 1.35 / 0.70 * 2.0   # the dark edge sits a little outside what it hits
	# Archero 2 review, fix 2 ("one hot colour for every enemy shot and warning"): the trail
	# is the danger pink too, with only a hint of the place's (or the boss's) colour. A green
	# spore trail on the green grotto, or a teal one in the Drowned Vault, hid the shot.
	var hot_c := danger_col()   # (fix 6: the colour-blind colour when that is on)
	var tail: Color = hot_c.lerp(SHOT_TAIL.get(style, hot_c), TAIL_HINT)
	# Version 425 (re-review of v420, fix 6): a skeleton's shot is a small solid thing now, lit
	# like the room and in the place's own colour, inside a dark shell: an arrow, a shard (bone,
	# ice, crystal, sand), or a glowing ember. The flat picture with the same pink rim on every
	# floor read as a sticker. The comet tail and the red light on the floor still say danger.
	# v434 (re-review of v428, fix 5): those solid gems read as loot to pick up. Every
	# undead shot is one of the danger shapes again (the hot comet, the arrow, the flame, a
	# boss's own), all with the same white-hot middle, dark line and pink rim.
	_put(look, _card, danger_mat(style), Vector3(d, d, 1.0))
	if style in FLAMING:
		# Version 379: fire flies as a streak of flame, a long bright trail and a glow round
		# its head that lights what it passes, instead of a little picture.
		_put(p, _flat, hero_mat(K_TAIL, Color(tail.r, tail.g, tail.b, 1.0)), Vector3(r * 2.4, 1.0, r * 10.0), Vector3(0, 0, r * 4.6))
		_put(p, _flat, hero_mat(K_TAIL, Color(1.0, 0.72, 0.8, 0.8)), Vector3(r * 1.0, 1.0, r * 6.0), Vector3(0, 0, r * 2.6))   # (fix 2: white-hot pink, was yellow)
		# (v477, review of 469 fix 8: a boss's fireball glows the danger pink round its head;
		# an orange glow on the Ember floor's lava turned the whole ball yellow)
		var hg := Color(hot_c.r, hot_c.g, hot_c.b, 0.55) if style in BOSS_COMET else Color(tail.r, tail.g * 0.8, tail.b, 0.7)
		_put(look, _card, hero_mat(K_GLOW, hg, true), Vector3(d * 1.25, d * 1.25, 1.0))
	else:
		# a short trail: danger pink at the shot, the place's colour (or the boss's) behind
		_put(p, _flat, hero_mat(K_TAIL, Color(tail.r, tail.g, tail.b, 0.6)), Vector3(r * 1.7, 1.0, r * 5.0), Vector3(0, 0, r * 3.4))
		_put(p, _flat, hero_mat(K_TAIL, Color(hot_c.r, hot_c.g, hot_c.b, 0.9)), Vector3(r * 1.3, 1.0, r * 2.8), Vector3(0, 0, r * 1.7))
	_put(p, _flat, floor_mat(Color(1.0, 0.15, 0.4, 0.55) if hot_c == DANGER else Color(hot_c, 0.55)), Vector3(r * 5.0, 1.0, r * 5.0), Vector3(0, 0.05 - height, 0))
	return look


## Builds a hero shot on `p`. `kind` is "bolt", "wave", "axe", "orb" or "shard".
## Returns the glow that flashes big as the shot leaves (a muzzle flash) and settles.
static func hero(p: Projectile, kind: String, col: Color, size: float, _height: float, tint := Color(0, 0, 0, 0), hot := 0) -> Node3D:
	_shaders()
	# Version 402 (re-review of v400, fix 2): every hero shot is a chunky solid shape in the
	# hero's own colour (`tint`, the colour of their ring) with a dark rim, about twice the
	# size, and the light added on top is weaker, so the shot no longer bleaches to white.
	if tint.a <= 0.0:
		tint = col
	# Version 444 (rebuild 5): a hero's shot is drawn half as big again as before (its hit
	# size is unchanged): critics could not find the hero's own shots in a busy fight.
	size *= HERO_LOOK
	# (v698: the light added over the solid shape is the saturated colour too; the pale shot
	# colour on top washed every hero's shot to white, the Barbarian's to a mint splat)
	var sat := hero_sat(tint)
	var glow_col := Color(sat.r, sat.g, sat.b, 0.5)
	var glow := 3.2
	if hot > 0 and HOT_WAKE.has(kind):
		# Round-2 review fix 5 ("show the power"): from Chain x2 the shot drags a burning wake,
		# wider than its own trail so ember edges show round the hero's colour; at a full chain
		# it is longer and red-hot. Drawn first, under the shot's own trail.
		var wk: Vector3 = HOT_WAKE[kind]
		var wc := ChainSpine.wake_col(hot)
		var lng := 1.0 if hot == 1 else 1.3
		_tail(_put(p, _flat, hero_mat(K_TAIL, Color(wc.r, wc.g, wc.b, 0.8 if hot == 1 else 0.95)), Vector3(size * wk.x * (1.0 + 0.2 * hot), 1.0, size * wk.y * lng), Vector3(0, -0.01, size * wk.z * lng)))
	match kind:
		"wave":
			# (The Knight's own bolt colour is the gold of the wave: a mastery color shows as is.)
			glow_col = Color(sat.r, sat.g, sat.b, 0.45)
			_tail(_put(p, _flat, hero_mat(K_TAIL, Color(sat.r, sat.g, sat.b, 0.45)), Vector3(size * 5.0, 1.0, size * 6.0), Vector3(0, 0, size * 4.2)))   # (v425: its wake)
			_put(p, _flat, base_mat(K_WAVE, tint), Vector3(size * 8.4, 1.0, size * 4.2), Vector3(0, 0, size * 0.5))
			_put(p, _flat, hero_mat(K_WAVE, Color(sat.r, sat.g, sat.b, 0.5)), Vector3(size * 7.0, 1.0, size * 3.4), Vector3(0, 0, size * 0.9))   # (v698: was the pale gold at 0.8, yellow-white like a Wall of Fire)
			glow = 2.6
		"axe":
			# (v493, fix 4: no solid disc under the axe; it read as a blue pickup)
			_axe(p, size * 4.0, tint)
			_put(p, _flat, hero_mat(K_AXE, Color(sat.r, sat.g, sat.b, 0.5)), Vector3(size * 4.0, 1.0, size * 4.0))
			# (v613, review of 609 fix 1: "Barbarian axes fly with no trail": a long bright wake)
			# (Dec 9, review of 759 fix 1: "a flat neon-green axe": the axe is his real steel
			# now, and his colour is a short wake and a glint on its edges, not the whole axe)
			_tail(_put(p, _flat, hero_mat(K_TAIL, Color(sat.r, sat.g, sat.b, 0.65)), Vector3(size * 3.0, 1.0, size * 5.5), Vector3(0, 0, size * 3.4)))
			glow = 2.0
		"orb":
			# (v434: no solid ball with a ring, which read as a poker chip from above; a small
			# bright orb with a long streak behind it)
			# (v613, review of 609 fix 1: "the Mage bolt is a small cyan glint with no trail": a
			# bigger orb with a wide comet tail behind it)
			# (v641, review of 633 fix 1: "the Mage's bolt is tiny at play distance": a quarter
			# bigger, with a wider tail)
			_put(p, _card, base_mat(K_ORB, tint, true), Vector3(size * 5.5, size * 5.5, 1.0))
			_put(p, _card, hero_mat(K_ORB, Color(sat.r, sat.g, sat.b, 0.5), true), Vector3(size * 5.5, size * 5.5, 1.0))
			_tail(_put(p, _flat, hero_mat(K_TAIL, Color(sat.r, sat.g, sat.b, 0.95)), Vector3(size * 4.0, 1.0, size * 14.0), Vector3(0, 0, size * 7.4)))
			# (v698: a small glow, hidden under the orb in flight, so the orb leaves the staff
			# with a muzzle flash like the other heroes' shots: it starts three times as big)
			glow = 1.6
		"shard":
			# (The Rogue's knives: a thin white streak before version 402.)
			_tail(_put(p, _flat, hero_mat(K_TAIL, Color(sat.r, sat.g, sat.b, 0.55)), Vector3(size * 2.6, 1.0, size * 9.0), Vector3(0, 0, size * 7.5)))
			_tail(_put(p, _flat, base_mat(K_BOLT, tint), Vector3(size * 5.6, 1.0, size * 9.6), Vector3(0, 0, size * 9.6 * 0.4)))
			_tail(_put(p, _flat, hero_mat(K_BOLT, Color(sat.r, sat.g, sat.b, 0.8)), Vector3(size * 2.2, 1.0, size * 7.2), Vector3(0, 0, size * 7.2 * 0.41)))
			glow = 2.8   # (v477, review of 469 fix 8: the Rogue's knives barely showed)
		"volley":
			# Version 386 (visual review of v383, fix 5): Shadow Volley's knives were all white
			# light. Now each is a dark purple blade with a bright violet edge, flying inside
			# the glow of the Rogue's colour, so a ring of them reads as knives, not sparks.
			glow_col = Color(col.r, col.g, col.b, 0.75)
			_tail(_put(p, _flat, hero_mat(K_BOLT, col), Vector3(size * 3.0, 1.0, size * 9.0), Vector3(0, 0, size * 9.0 * 0.41)))
			_put(p, _flat, _volley_mat(col), Vector3(size * 1.9, 1.0, size * 4.6))
			glow = 2.4
		_:
			# (v425, re-review of v420 fix 6: a fatter bolt with a trail in the hero's colour;
			# a thin sliver was lost among the sparks)
			# (v434, re-review of v428 fix 5: slim and stretched the way it flies; the solid
			# bolt with fins read as a flying crossbow)
			_tail(_put(p, _flat, hero_mat(K_TAIL, Color(sat.r, sat.g, sat.b, 0.95)), Vector3(size * 2.4, 1.0, size * 16.0), Vector3(0, 0, size * 12.0)))
			_tail(_put(p, _flat, base_mat(K_BOLT, tint), Vector3(size * 3.2, 1.0, size * 14.0), Vector3(0, 0, size * 14.0 * 0.4)))
			_tail(_put(p, _flat, hero_mat(K_BOLT, Color(sat.r, sat.g, sat.b, 0.85)), Vector3(size * 2.1, 1.0, size * 11.0), Vector3(0, 0, size * 11.0 * 0.41)))   # (v477: brighter) (v698: the saturated colour, not the pale one)
	# (No pool of light on the floor under hero shots: a Mage with Twin Shots and Fan of Shots
	# has dozens in the air, and each pool was one more thing to draw. Undead shots keep theirs.)
	if glow <= 0.0:
		return null
	return _put(p, _card, hero_mat(K_GLOW, glow_col, true), Vector3(size * glow, size * glow, 1.0))


## Round-2 fix 5: the burning wake per shot kind: width, length and how far back it sits
## (in the shot's size, like its own trail).
const HOT_WAKE := {"bolt": Vector3(4.4, 17.0, 12.0), "shard": Vector3(4.6, 11.0, 8.0), "orb": Vector3(6.0, 14.0, 7.6),
		"wave": Vector3(7.5, 6.5, 4.4), "axe": Vector3(2.6, 4.6, 3.2)}


static var _axe_scene: PackedScene
static var _axe_checked := false
## One axe built (and sized to 1 m) the first time, then copied for every throw. Making a
## fresh model from the scene each shot was the Barbarian's slowest per-shot cost.
## (Only when the Barbarian's own axe can't be found: see `_axe`.)
static var _axe_proto: Node3D
static var _axe_holder: Node3D

## Version 641 (12-critic review of 633, fix 1: "the Barbarian's axes, in flight and in the
## ring round him, look like skeleton weapons and debris"; "glowing edge, never grey like
## skeleton weapons"): his axe burned in his own colour.
## Dec 9 (40-critic review of build 759, fix 1: "Bjorn's thrown axe is a flat neon-green
## cut-out, unshaded"): the axe he really holds flies now, in its own painted steel and wood,
## lit by the room; his colour is only a thin glint along its edges (added light, so the
## steel stays steel), the short wake behind it and the swoosh round it.
static var _axe_glows := {}

static func axe_glow(col: Color) -> ShaderMaterial:
	var key := col.to_html()
	if not _axe_glows.has(key):
		var sh: Shader = _axe_glows.get("_sh")
		if sh == null:
			sh = Shader.new()
			sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(0.35, 1.0, 0.5, 1.0);
void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// (only the edges: the faces show the painted steel; a light line just inside the edge)
	float e = smoothstep(0.45, 0.85, rim);
	vec3 c = col.rgb / max(max(col.r, max(col.g, col.b)), 0.01);
	ALBEDO = mix(c, vec3(1.0), 0.3) * e * 1.1;
}
"""
			_axe_glows["_sh"] = sh
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", hero_sat(col))
		_axe_glows[key] = m
	return _axe_glows[key]


## The way to lay a held axe flat (`length` m long, handle along +X from the grip at the
## origin, head out, blade face up), from its mesh's bounds: its longest side is the handle,
## its thinnest side faces up. Shared by the thrown axe and the Whirlwind's ring of axes.
static func axe_lay(mesh: Mesh, length: float) -> Basis:
	var ab := mesh.get_aabb()
	var sz := ab.size
	var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var lens := [sz.x, sz.y, sz.z]
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int): return lens[a] > lens[b])
	var long_v: Vector3 = ax[order[0]]
	var wide_v: Vector3 = ax[order[1]]
	var thin_v: Vector3 = ax[order[2]]
	# a basis that takes the mesh's long axis to +X, its wide axis to -Z, its thin axis to +Y
	var to_mesh := Basis(long_v, thin_v, -wide_v)   # columns: where X, Y, Z of the axe come from
	if to_mesh.determinant() < 0.0:   # (a turn, never a mirror)
		to_mesh = Basis(long_v, thin_v, wide_v)
	var b := to_mesh.inverse().scaled(Vector3.ONE * (length / maxf(lens[order[0]], 0.01)))
	# the head is the end farther from the grip (the mesh's origin)
	if ab.get_center().dot(long_v) < 0.0:
		b = Basis(Vector3.UP, PI) * b
	return b


## The painted materials of a held weapon (not a hit flash or a look's override on top).
static func held_mats(src: MeshInstance3D, mi: MeshInstance3D) -> void:
	for j in src.mesh.get_surface_count():
		var m := src.get_surface_override_material(j)
		if m == null:
			m = src.mesh.surface_get_material(j)
		mi.set_surface_override_material(j, m)


## A copy of a held weapon as it looks in the hand: its painted mesh, or the forged weapon
## built in its place (ForgedArms hides the mesh it replaces), with `overlay` over every part.
static func held_copy(src: MeshInstance3D, overlay: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	held_mats(src, mi)
	mi.layers = src.layers
	mi.material_overlay = overlay
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fa := src.get_node_or_null("ForgedArms") as Node3D
	if fa != null:
		var fc := fa.duplicate() as Node3D
		mi.add_child(fc)
		fc.transform = fa.transform
		for g in fc.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).material_overlay = overlay
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The Barbarian's real axe, laid flat and spinning (the shot turns `p.spin`).
static func _axe(p: Projectile, length: float, col := Color(0.35, 1.0, 0.5)) -> void:
	var glow := axe_glow(Game.hero.hero_col if is_instance_valid(Game.hero) else col)
	var spin := Node3D.new()
	p.add_child(spin)
	p.spin = spin
	var src: MeshInstance3D = Game.hero.held_axe() if is_instance_valid(Game.hero) and Game.hero.hero_id == "barbarian" else null
	if src != null:
		# (the axe in his hand: whatever look he wears, the one he throws is the one he holds)
		var mi := held_copy(src, glow)
		# turns round a point near the head, like a real throw
		mi.transform = Transform3D(axe_lay(src.mesh, length), Vector3(-length * 0.6, 0, 0))
		spin.add_child(mi)
		return
	if not _axe_checked:
		_axe_checked = true
		_axe_scene = Art.get_model("Skeleton_Axe")
		if _axe_scene != null:
			_axe_holder = Node3D.new()   # kept hidden under Game, so it's freed with the game
			_axe_holder.name = "AxeProto"
			_axe_holder.visible = false
			Game.add_child(_axe_holder)
			_axe_proto = Art.place_prop(_axe_scene, _axe_holder, 1.0)
			for m in _axe_proto.find_children("*", "GeometryInstance3D", true, false):
				(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _axe_proto == null:
		return
	var lay := Node3D.new()
	lay.rotation.x = -PI / 2.0   # handle along the floor
	spin.add_child(lay)
	var axe := _axe_proto.duplicate() as Node3D
	lay.add_child(axe)
	axe.scale = _axe_proto.scale * length
	axe.position = _axe_proto.position * length
	axe.position.y -= length * 0.6   # turn around a point near the head, like a real throw
	for m in axe.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).material_overlay = glow
	if axe is GeometryInstance3D:
		(axe as GeometryInstance3D).material_overlay = glow
