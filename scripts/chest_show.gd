class_name ChestShow
extends Reliquary
## The Bone Drop's chest with its full-screen opening, "The Gift" (DropScreen.style 1). The
## crypt goes black, the screen's writing fades away and the camera leaves its perch.
##
## The camera goes in close on the skull. Something inside punches the lid, once for each
## rarity, each blow harder and leaking the next colour. The chest shakes and strains, then
## the lid is blown away and a great bone hand shoots up out of it, turns over and opens:
## the prize stands on its palm, held out to you. The prize is what you won: a gold coin,
## your hero in the new look, a star for a Lucky Start, an arrow for an Armory level.
##
## It ends where the first opening does (the chest in its usual place), so the screen's
## writing comes back around it. Everything here is plain meshes and a few soft sprites:
## no screen-wide effects, so it runs on a cheap phone.

# ---------------------------------------------------------------- what the screen reads

## How dark the crypt around the chest should be (the drop screen dims itself by this).
var dark := 0.0
## How much of the screen's writing and buttons should show.
var ui := 1.0
## The burst of rays behind the prize (0 to 1), its colour, and where it is.
var sun := 0.0
var sun_col := Color.WHITE
## A shaft of light coming down onto the plinth: how strong, how wide (1 = full), its colour.
var shaft := 0.0
var shaft_wide := 1.0
var shaft_col := Color.WHITE
## Light leaking out from under the lid (The Gift), and its colour.
var leak := 0.0
var leak_col := Color.WHITE
## Set to ask for a white flash; the screen takes it and zeroes it.
var flash := 0.0
## The prize is out: the screen brings its writing back.
var revealed := false

const ARM := 2.0           # the hand is as wide as half the chest
const BEAT := 0.38         # seconds between the blows
const SHAFT_H := 14.0
const DRAWN := 0.42        # the chest strains this long before it bursts
const PRIZE_UP := 0.44     # how far above the palm the middle of the prize is
const HERO_TALL := 0.84    # a new look: how tall the hero wearing it stands on the palm
const CLOUD_Y := 1.21      # the Red Envelope: how high the cloud's top is that the prize stands on

var _goal := 0
var _since_was := 0.0
var _beats_done := 0
var _prize := "coins"
var _shake := 0.0
var _stop := 0.0           # a held frame: seconds the blow still hangs
var _punch := 0.0          # The Gift: time since the last blow from inside (under 0: none yet)
var _punch_size := 0.0
var _show_col := Color.WHITE
var _strain := false       # the chest has begun to strain (this opening)
var _arrive := -1.0        # seconds since the next chest began to drop onto the plinth (under 0: it stands)
var _landed := false
var _cheered := false

var _floor: MeshInstance3D
var _floor_mat: ShaderMaterial
var _shaft: MeshInstance3D
var _shaft_mat: ShaderMaterial
var _sun: MeshInstance3D
var _sun_mat: ShaderMaterial
var _sun_spin := 0.0
var _waves: Array = []       # rings of light running out over the floor: {mi, mat, t, col}
var _motes: CPUParticles3D
var _mote_mat: StandardMaterial3D
var _forearm: Node3D
var _struck: StandardMaterial3D   # the sculpted coins, purse, crown and goblet (prizes.glb)
var _lid_t := -1.0
var _lid_vel := Vector3.ZERO
var _lid_spin := Vector3.ZERO
var _token: Node3D
var _coin: Node3D
var _heap: Node3D   # (v551: the heap at the coin's foot)
## Where the heap's coins lie, in the order they are added (lowest first).
const PILE := [Vector3(-0.2, -0.36, 0.06), Vector3(0.2, -0.36, 0.04), Vector3(0.0, -0.37, 0.16),
	Vector3(-0.34, -0.38, -0.04), Vector3(0.34, -0.38, -0.02), Vector3(-0.12, -0.32, 0.12),
	Vector3(0.13, -0.32, 0.1), Vector3(-0.27, -0.33, 0.12), Vector3(0.28, -0.33, 0.1), Vector3(0.0, -0.3, 0.2)]
## How many of them each rarity shows (common, rare, super rare, epic, legendary).
const PILE_BY_TIER := [0, 3, 5, 7, 10]
var _gem: MeshInstance3D
## Version 650 (12-critic review of 633, fix 4: "each coin tier its own object"): what a
## drop's coins are on the palm, one thing per rarity: [the skull coin (Common), a tied
## purse spilling coins (Rare), a heap with the skull coin stood in its top (Super Rare), a
## heap studded with gems in the drop's colour (Epic), a crowned hoard (Legendary)].
var _forms: Array[Node3D] = []
var _form_gem: StandardMaterial3D    # the Epic heap's gems, in the drop's own colour
var _form_cord: StandardMaterial3D   # the purse's cord, in the drop's own colour
var _gem_own: StandardMaterial3D
var _star3: MeshInstance3D     # a Lucky Start
var _star_own: StandardMaterial3D
var _arrow: MeshInstance3D     # a free Armory level
var _hero_at: Node3D           # a new look: the hero wearing it stands here
var _hero: CharacterVisual
var _hero_id := ""
var _hero_ring: MeshInstance3D # their Glow: the ring of light at their feet (as on the Style screen)
var _hero_pool: StandardMaterial3D
var _look_slot := ""           # which part of the look is the new one ("glow", "aura", "head"...)
var _token_glow: MeshInstance3D
var _token_glow_mat: ShaderMaterial
var _token_light: OmniLight3D
var _eye_glow: Array[MeshInstance3D] = []
var _eye_glow_mat: ShaderMaterial
var _sparks: CPUParticles3D
var _spark_mat: StandardMaterial3D
var _arm: Node3D
var _hand: Node3D
var _fingers: Array = []     # each: [joint, joint, joint] (the thumb has two)
## Lantern Night's Red Envelope has no hand in it (Jesse's recording of 949: it stuck out through
## the paper): a cloud puffs up out of its mouth with the prize on it, and a paper dragon flies
## out and winds round them.
var _cloud: MeshInstance3D
var _dragon: LanternLooks.Rise


# ---------------------------------------------------------------- shaders

const SOFT_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 1.0;
void vertex() {
	// Always facing the camera, at its own size.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float g = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	ALBEDO = mix(col.rgb, vec3(1.0), g * 0.6);
	ALPHA = clamp(g * power, 0.0, 1.0);
}
"""

## The crypt's floor around the plinth: flagstones in a pool of light, fading to nothing at
## its edge.
const FLOOR_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float show = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float lit = 0.5;
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = VERTEX; }
void fragment() {
	float r = length(wp.xz);
	vec2 g = wp.xz * 1.35;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float gap = smoothstep(0.0, 0.05, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float n = h2(id) * 0.6 + n2(wp.xz * 9.0) * 0.4;
	vec3 stone = mix(vec3(0.07, 0.06, 0.085), vec3(0.2, 0.18, 0.23), n) * (0.45 + 0.55 * gap);
	float pool = exp(-r * r * 0.22);
	vec3 c = stone * (0.12 + lit * pool * 1.5) + stone * tint.rgb * pool * lit * 2.2;
	ALBEDO = c;
	ALPHA = show * smoothstep(5.6, 2.4, r);
}
"""

## A pillar of light standing on the plinth.
const SHAFT_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 0.0;
void fragment() {
	float v = UV.y * 2.0;
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.5);
	float a = UV.x * 6.2831853;
	float streak = 0.62 + 0.38 * (sin(a * 7.0 + TIME * 0.9) * 0.5 + 0.5) * (sin(a * 13.0 - TIME * 1.6) + 1.0);
	float foot = smoothstep(1.0, 0.94, v);
	ALBEDO = mix(col.rgb, vec3(1.0), 0.15);
	// (Its near wall is thin, so what stands inside it stays clear.)
	ALPHA = clamp(streak * power * (0.3 + 0.7 * v) * edge * foot, 0.0, 1.0) * (FRONT_FACING ? 0.3 : 1.0);
}
"""

## Rays turning behind the prize.
const SUN_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 0.0;
uniform float spin = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float r1 = pow(sin((a + spin) * 6.0) * 0.5 + 0.5, 3.0);
	float r2 = pow(sin((a - spin * 0.6) * 10.0 + 1.0) * 0.5 + 0.5, 5.0);
	float rays = (r1 * 0.85 + r2 * 0.5) * smoothstep(1.0, 0.12, r);
	float core = pow(clamp(1.0 - r, 0.0, 1.0), 3.0);
	ALBEDO = mix(col.rgb, vec3(1.0), core * 0.75);
	ALPHA = clamp((rays * 0.6 + core) * power * smoothstep(1.0, 0.8, r), 0.0, 1.0);
}
"""


# ---------------------------------------------------------------- building

func _build() -> void:
	super._build()
	_stage()
	_build_token()
	_build_arm()


func _soft(parent: Node, size_v: float, pos: Vector3) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size_v, size_v)
	var mi := _mesh(parent, q, _shader(SOFT_CODE), pos)
	mi.visible = false
	return mi


func _stage() -> void:
	# The floor (the plinth stands on it), shown only while the crypt is dark.
	var disc := PlaneMesh.new()
	disc.size = Vector2(12, 12)
	_floor_mat = _shader(FLOOR_CODE)
	_floor = _mesh(_vp, disc, _floor_mat, Vector3(0, -0.22, 0))
	_floor.visible = false
	# The pillar of light and the rays behind the prize.
	var sm := CylinderMesh.new()
	sm.top_radius = 0.5
	sm.bottom_radius = 0.86
	sm.height = SHAFT_H
	sm.cap_top = false
	sm.cap_bottom = false
	sm.radial_segments = 24
	sm.rings = 1
	_shaft_mat = _shader(SHAFT_CODE)
	_shaft = _mesh(_vp, sm, _shaft_mat, Vector3(0, SHAFT_H * 0.5 - 0.05, 0))
	_shaft.visible = false
	var sq := QuadMesh.new()
	_sun_mat = _shader(SUN_CODE)
	sq.size = Vector2(5.0, 5.0)
	_sun = _mesh(_vp, sq, _sun_mat, Vector3.ZERO)
	_sun.visible = false
	# Rings of light running out over the floor: thin, and gone before they reach the edge.
	var thin := TorusMesh.new()
	thin.inner_radius = 0.95
	thin.outer_radius = 1.0
	thin.rings = 48
	thin.ring_segments = 4
	for i in 3:
		var wm := _unlit()
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var wmi := _mesh(_vp, thin, wm, Vector3(0, -0.2, 0))
		wmi.visible = false
		_waves.append({"mi": wmi, "mat": wm, "t": -1.0, "col": Color.WHITE})
	# Motes drawn up the pillar of light.
	_motes = CPUParticles3D.new()
	_motes.emitting = false
	_motes.amount = 26
	_motes.lifetime = 1.1
	_motes.position = Vector3(0, 0.05, 0)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = 0.75
	_motes.emission_ring_inner_radius = 0.1
	_motes.emission_ring_height = 0.02
	_motes.direction = Vector3.UP
	_motes.spread = 4.0
	_motes.gravity = Vector3(0, 6.0, 0)
	_motes.initial_velocity_min = 1.5
	_motes.initial_velocity_max = 4.0
	_motes.particle_flag_align_y = true
	var mc := Curve.new()
	mc.add_point(Vector2(0, 0.0))
	mc.add_point(Vector2(0.2, 1.0))
	mc.add_point(Vector2(1, 0.0))
	_motes.scale_amount_curve = mc
	var mote := BoxMesh.new()
	mote.size = Vector3(0.014, 0.22, 0.014)
	_mote_mat = _unlit()
	_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote.material = _mote_mat
	_motes.mesh = mote
	_vp.add_child(_motes)
	# A glow in each eye of the skull.
	_eye_glow_mat = _shader(SOFT_CODE)
	var sz := LID_R * 2.0 + 0.07
	for x in [-1.0, 1.0]:
		var q := QuadMesh.new()
		q.size = Vector2(0.2, 0.2)
		var e := _mesh(_lid, q, _eye_glow_mat, Vector3(x * 0.058, 0.055, sz + 0.12))
		e.visible = false
		_eye_glow.append(e)
	# Sparks that streak as they fly (they point the way they are going).
	_sparks = CPUParticles3D.new()
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.amount = 46
	_sparks.lifetime = 0.75
	_sparks.direction = Vector3.UP
	_sparks.spread = 85.0
	_sparks.initial_velocity_min = 3.0
	_sparks.initial_velocity_max = 6.5
	_sparks.gravity = Vector3(0, -7.0, 0)
	_sparks.damping_min = 1.0
	_sparks.damping_max = 2.5
	_sparks.particle_flag_align_y = true
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.2
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 0.0))
	_sparks.scale_amount_curve = sc
	var streak := BoxMesh.new()
	streak.size = Vector3(0.013, 0.18, 0.013)
	_spark_mat = _unlit()
	streak.material = _spark_mat
	_sparks.mesh = streak
	_vp.add_child(_sparks)


## The prize itself, standing on the open palm: a great gold coin with a skull and crossed
## bones struck on it (coins), a cut star (a Lucky Start), an arrow pointing up (a free
## Armory level), the hero wearing it (a new look), or a gem for anything else.
func _build_token() -> void:
	_token = Node3D.new()
	_token.visible = false
	_vp.add_child(_token)
	_coin = Node3D.new()
	_token.add_child(_coin)
	var rim_gold: StandardMaterial3D = _gold.duplicate()
	rim_gold.albedo_color = Color(1.0, 0.8, 0.3)
	rim_gold.emission = Color(0.6, 0.38, 0.06)
	# (Dec 23 2026: the coin is sculpted, a skull struck on both faces, and every heap is made of
	# the same one: tools/blender/code_sculpt/lantern/prizes.py)
	_struck = LanternDress.sheet(false, "prizes").duplicate()
	_struck.roughness = 0.42
	_struck.rim_enabled = true
	_struck.rim = 0.35
	var struck := LanternDress.part("Coin", "prizes")
	var great := _mesh(_coin, struck, _struck, Vector3.ZERO)
	great.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * 3.6), Vector3.ZERO)
	# Version 551 (review of 539, fix 9: "a coin prize is one flat skull coin, the same for
	# +31 and +50"): a heap of smaller coins at the great coin's foot, bigger with the drop's
	# rarity (none for a common, ten for a legendary), shown in `arrive`.
	_heap = Node3D.new()
	_coin.add_child(_heap)
	for i in PILE.size():
		var mi := MeshInstance3D.new()
		mi.mesh = struck
		mi.scale = Vector3.ONE * 1.44
		mi.material_override = _struck
		mi.position = PILE[i]
		mi.rotation = Vector3(0.25 * sin(i * 2.3), i * 1.1, 0.25 * cos(i * 1.7))
		_heap.add_child(mi)
	# A Lucky Start: a cut star, in the drop's own colour.
	var star := _new_st()
	var sp := PackedVector2Array()
	for i in 10:
		sp.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (0.36 if i % 2 == 0 else 0.155))
	_extrude(star, sp, Vector2.ZERO, 0.05, 0.1)
	_star_own = StandardMaterial3D.new()
	_star_own.metallic = 0.35
	_star_own.roughness = 0.16
	_star_own.emission_enabled = true
	_star_own.rim_enabled = true
	_star_own.rim = 0.8
	_star3 = _put(_token, star, _star_own)
	# A free Armory level: a gold arrow pointing up.
	var arrow := _new_st()
	var ap := PackedVector2Array([Vector2(0, 0.37), Vector2(0.31, 0.03), Vector2(0.13, 0.03), Vector2(0.13, -0.33),
			Vector2(-0.13, -0.33), Vector2(-0.13, 0.03), Vector2(-0.31, 0.03)])
	_extrude(arrow, ap, Vector2(0, 0.08), 0.055, 0.05)
	_arrow = _put(_token, arrow, rim_gold)
	# A new look: the hero wearing it (built at the tap, see begin).
	_hero_at = Node3D.new()
	_hero_at.position = Vector3(0, 0.07 - PRIZE_UP, 0)
	_hero_at.rotation.y = PI   # (a hero's own front is away from the camera)
	_hero_at.scale = Vector3.ONE * (HERO_TALL / 2.1)
	_token.add_child(_hero_at)
	# The hero's Glow is the ring of light at their feet: without it a new Glow was a prize
	# nobody could see. A soft pool of its colour under it, as on the Style screen's pedestal.
	_hero_pool = U.unlit(Color.WHITE, U.soft_circle()).duplicate()
	_hero_pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	U.floor_quad(_hero_at, Vector2(2.6, 2.6), _hero_pool, Vector3(0, 0.01, 0))
	_hero_ring = LookFx.ring(Color.WHITE, null, "flow", 1.5, 0.52)
	_hero_ring.position = Vector3(0, 0.02, 0)
	_hero_at.add_child(_hero_ring)
	var gm := SphereMesh.new()
	gm.radius = 0.24
	gm.height = 0.48
	gm.radial_segments = 6
	gm.rings = 2
	_gem_own = StandardMaterial3D.new()
	_gem_own.metallic = 0.3
	_gem_own.roughness = 0.08
	_gem_own.emission_enabled = true
	_gem_own.rim_enabled = true
	_gem_own.rim = 1.0
	_gem = _mesh(_token, gm, _gem_own, Vector3.ZERO)
	_gem.scale = Vector3(1.0, 1.45, 1.0)
	_build_forms()
	_token_glow = _soft(_vp, 2.2, Vector3.ZERO)
	_token_glow_mat = _token_glow.material_override
	_token_light = OmniLight3D.new()
	_token_light.omni_range = 3.0
	_token_light.light_energy = 0.0
	_vp.add_child(_token_light)


## Version 650: the coin prizes' other four shapes (see `_forms`). Each is built round the
## token's middle like the skull coin, standing on the palm (its foot at y -0.4), its front
## to the camera.
func _build_forms() -> void:
	_forms = [_coin]
	var parts: Array = []
	for c in _coin.get_children():
		if c is MeshInstance3D:
			parts.append(c)
	_form_gem = StandardMaterial3D.new()
	_form_gem.metallic = 0.25
	_form_gem.roughness = 0.06
	_form_gem.emission_enabled = true
	_form_gem.rim_enabled = true
	_form_gem.rim = 1.0
	_form_cord = StandardMaterial3D.new()
	_form_cord.roughness = 0.45
	_form_cord.emission_enabled = true
	# Rare: a fat leather purse drawn shut with a cord, a gold skull for its clasp, coins
	# spilling from under it (sculpted: tools/blender/code_sculpt/lantern/prizes.py).
	var purse := Node3D.new()
	_mesh(purse, LanternDress.part("Purse", "prizes"), _struck, Vector3.ZERO)
	_form_cord.albedo_texture = _struck.albedo_texture
	_form_cord.normal_enabled = true
	_form_cord.normal_texture = _struck.normal_texture
	_form_cord.emission_texture = _struck.albedo_texture
	_form_cord.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_mesh(purse, LanternDress.part("PurseCord", "prizes"), _form_cord, Vector3.ZERO)
	# Super Rare: a heap of coins, the skull coin stood upright in its top.
	var pile := Node3D.new()
	_heap_of(pile, 0.44, 0.27, 3)
	_skull_coin(pile, parts, Vector3(0, -0.02, 0.03), Vector3(-0.12, 0.0, 0.0), 0.62)
	# Epic: a bigger heap with gems in the drop's colour stuck out of its slopes, a great
	# cut gem stood on its top.
	var gems := Node3D.new()
	_heap_of(gems, 0.47, 0.30, 5)
	var gst := _new_st()
	for i in 5:
		var a := -PI * 0.15 - PI * 0.7 * float(i) / 4.0
		var at := Vector3(cos(a) * 0.3, -0.31 + 0.06 * float(i % 2), -sin(a) * 0.3 + 0.04)
		_cut_gem(gst, Transform3D(Basis.looking_at(Vector3(cos(a), 1.3, -sin(a)).normalized(), Vector3.FORWARD) * Basis(Vector3.RIGHT, -PI / 2.0), at), 0.075)
	_cut_gem(gst, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.04, 0.02)), 0.15, 1.5)
	_put(gems, gst, _form_gem)
	# Legendary: the biggest heap, gems of every colour in it and a gold crown on top.
	var hoard := Node3D.new()
	_heap_of(hoard, 0.54, 0.34, 9)
	var cols := [Color(1.0, 0.18, 0.22), Color(0.25, 0.55, 1.0), Color(0.2, 0.95, 0.45)]
	for g in 3:
		var m := _form_gem.duplicate() as StandardMaterial3D
		m.albedo_color = cols[g]
		m.emission = cols[g] * 0.7
		var st := _new_st()
		for i in 3:
			var k := g + 3 * i
			var a := -PI * 0.08 - PI * 0.84 * float(k) / 8.0
			var at := Vector3(cos(a) * (0.34 - 0.06 * float(i % 2)), -0.31 + 0.05 * float(i), -sin(a) * 0.32 + 0.05)
			_cut_gem(st, Transform3D(Basis.looking_at(Vector3(cos(a), 1.4, -sin(a)).normalized(), Vector3.FORWARD) * Basis(Vector3.RIGHT, -PI / 2.0), at), 0.07)
		_put(hoard, st, m)
	var crown := _mesh(hoard, LanternDress.part("Crown", "prizes"), _struck, Vector3(0.0, -0.06, 0.0))
	crown.rotation = Vector3(0.10, 0.0, -0.07)
	crown.scale = Vector3.ONE * 1.12
	for g: Array in [[Vector3(-0.36, -0.36, 0.17), Vector3(0.05, 0.3, 0.16), 1.05], [Vector3(0.30, -0.27, 0.24), Vector3(1.05, 0.0, -0.75), 0.95]]:
		var cup := _mesh(hoard, LanternDress.part("Goblet", "prizes"), _struck, g[0])
		cup.rotation = g[1]
		cup.scale = Vector3.ONE * float(g[2])
	for n: Node3D in [purse, pile, gems, hoard]:
		n.visible = false
		_token.add_child(n)
		_forms.append(n)


## The skull coin again (the meshes of `_coin`), smaller, set into one of the other forms.
func _skull_coin(parent: Node3D, parts: Array, at: Vector3, rot: Vector3, sc: float) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation = rot
	holder.scale = Vector3.ONE * sc
	parent.add_child(holder)
	for p: MeshInstance3D in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p.mesh
		mi.transform = p.transform
		mi.material_override = p.material_override
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)


## A heap of coins `r` wide at its foot and `h` high, lying on the palm: ring on ring of struck
## coins lying down its slopes, a few of them stuck in it on edge, over a dark gold core.
func _heap_of(parent: Node3D, r: float, h: float, seed_n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var st := _new_st()
	var coin := LanternDress.part("Coin", "prizes")
	var foot := -0.4
	var rings := 6
	for k in rings:
		var f := float(k) / float(rings)
		var rr := r * (1.0 - f) * 0.94
		var y := foot + h * (1.0 - pow(rr / r, 2.2)) + 0.012
		var slope := atan(h * 2.2 / r * pow(rr / r, 1.2)) * 0.72
		var n := maxi(3, int(TAU * rr / 0.128))
		for j in n:
			var a := TAU * (float(j) + rng.randf() * 0.6) / float(n) + float(k) * 0.4
			var tangent := Vector3(-sin(a), 0.0, cos(a))
			var edge := (j * 7 + k * 3) % 11 == 0 and k > 0
			var tip := -slope + rng.randf_range(-0.22, 0.22) + (-0.95 if edge else 0.0)
			var b := Basis(tangent, tip) * Basis(Vector3.UP, rng.randf() * TAU)
			st.append_from(coin, 0, Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.94, 1.12)),
					Vector3(cos(a) * rr, y + rng.randf_range(0.0, 0.022) + (0.03 if edge else 0.0), sin(a) * rr)))
	_put(parent, st, _struck)
	var core := _new_st()
	var half := SphereMesh.new()
	half.radius = r * 0.93
	half.height = h * 0.94
	half.is_hemisphere = true
	half.radial_segments = 20
	half.rings = 5
	_add(core, half, _at(Vector3(0, foot, 0)))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.5, 0.27, 0.05)
	dark.roughness = 0.8
	_put(parent, core, dark)


## A cut gem placed by `xf` (its point down its own -y): six sides, a flat table, a crown
## of facets and a long pavilion below, every facet flat so it flashes as it turns.
static func _cut_gem(st: SurfaceTool, xf: Transform3D, r: float, tall := 1.0) -> void:
	var g: Array[Vector3] = []
	var t: Array[Vector3] = []
	for i in 6:
		var a := TAU * float(i) / 6.0
		g.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		t.append(Vector3(cos(a + PI / 6.0) * r * 0.58, 0.36 * r * tall, sin(a + PI / 6.0) * r * 0.58))
	var top := Vector3(0, 0.36 * r * tall, 0)
	var low := Vector3(0, -1.05 * r * tall, 0)
	for i in 6:
		var j := (i + 1) % 6
		var mid := (g[i] + g[j]) * 0.5
		_facet(st, xf * top, xf * t[i], xf * t[j], xf.basis * Vector3.UP)
		_facet(st, xf * g[i], xf * g[j], xf * t[i], xf.basis * (mid + Vector3(0, 0.5 * r, 0)))
		_facet(st, xf * g[j], xf * t[j], xf * t[i], xf.basis * (g[j] + Vector3(0, 0.5 * r, 0)))
		_facet(st, xf * g[i], xf * g[j], xf * low, xf.basis * (mid + Vector3(0, -0.4 * r, 0)))


## Adds a flat shape (`pts`, going round `mid`) to `st` as a solid slab `half` thick each
## way, its two faces rising to a point `bulge` higher in the middle: a cut gem's facets.
static func _extrude(st: SurfaceTool, pts: PackedVector2Array, mid: Vector2, half: float, bulge: float) -> void:
	var n := pts.size()
	for sgn: float in [1.0, -1.0]:
		var top := Vector3(mid.x, mid.y, (half + bulge) * sgn)
		for i in n:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			_facet(st, top, Vector3(a.x, a.y, half * sgn), Vector3(b.x, b.y, half * sgn), Vector3(0, 0, sgn))
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var out := Vector3((a.x + b.x) * 0.5 - mid.x, (a.y + b.y) * 0.5 - mid.y, 0.0)
		_facet(st, Vector3(a.x, a.y, half), Vector3(b.x, b.y, half), Vector3(b.x, b.y, -half), out)
		_facet(st, Vector3(a.x, a.y, half), Vector3(b.x, b.y, -half), Vector3(a.x, a.y, -half), out)


## One flat triangle whose face looks towards `out`.
static func _facet(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	if nrm.dot(out) > 0.0:   # (a face is seen from the side its corners run clockwise)
		var k := b
		b = c
		c = k
	else:
		nrm = -nrm
	for v: Vector3 in [a, b, c]:
		st.set_normal(nrm)
		st.add_vertex(v)


## The Gift's arm: two long forearm bones, a wrist, a palm, four fingers and a thumb, every
## finger bone on its own joint so the fist can open.
func _build_arm() -> void:
	_arm = Node3D.new()
	_arm.visible = false
	_arm.scale = Vector3.ONE * ARM
	_vp.add_child(_arm)
	# The forearm is one unit long, hanging down from the wrist: it is stretched to reach
	# from the wrist to the chest's floor, however far the hand is out.
	_forearm = Node3D.new()
	_arm.add_child(_forearm)
	var fa := _new_st()
	for x in [-0.055, 0.06]:
		_tube(fa, PackedVector3Array([Vector3(x * 1.3, -1.0, 0), Vector3(x * 1.1, -0.8, 0), Vector3(x, -0.25, 0), Vector3(x * 1.15, -0.03, 0)]),
				PackedFloat32Array([0.05, 0.036, 0.034, 0.05]), 8)
	_put(_forearm, fa, _relic)
	var st := _new_st()
	for p: Vector3 in [Vector3(-0.07, 0.0, 0), Vector3(0.0, 0.015, 0.01), Vector3(0.07, 0.0, 0), Vector3(-0.035, 0.05, 0), Vector3(0.04, 0.05, 0)]:
		_ball(st, p, 0.042, Vector3(1.1, 0.85, 0.8))
	_put(_arm, st, _relic)
	_hand = Node3D.new()
	_hand.position = Vector3(0, 0.05, 0)
	_arm.add_child(_hand)
	var palm := _new_st()
	# x across the hand, where the knuckle is, how far it leans out, and its three bones.
	var spec := [[-0.135, 0.25, 0.16, [0.15, 0.1, 0.085]], [-0.045, 0.275, 0.05, [0.165, 0.11, 0.09]],
			[0.045, 0.262, -0.05, [0.155, 0.1, 0.085]], [0.135, 0.225, -0.17, [0.12, 0.08, 0.07]]]
	_fingers.clear()
	for f: Array in spec:
		var kx: float = f[0]
		var ky: float = f[1]
		_tube(palm, PackedVector3Array([Vector3(kx * 0.45, 0.0, 0), Vector3(kx, ky, 0)]), PackedFloat32Array([0.03, 0.03]), 7)
		var parent: Node3D = _hand
		var at := Vector3(kx, ky, 0)
		var joints := []
		var lens: Array = f[3]
		for b in lens.size():
			var j := Node3D.new()
			j.position = at
			if b == 0:
				j.rotation.z = f[2]
			parent.add_child(j)
			_finger_bone(j, float(lens[b]), 0.029 - 0.003 * b, b == lens.size() - 1)
			joints.append(j)
			parent = j
			at = Vector3(0, float(lens[b]), 0)
		_fingers.append(joints)
	# The thumb, set low on the side and turned to close across the palm.
	_tube(palm, PackedVector3Array([Vector3(-0.06, 0.0, 0.0), Vector3(-0.17, 0.06, 0.03)]), PackedFloat32Array([0.032, 0.032]), 7)
	_put(_hand, palm, _relic)
	var tb := Node3D.new()
	tb.position = Vector3(-0.17, 0.06, 0.03)
	tb.rotation = Vector3(0, 0.9, 0.85)
	_hand.add_child(tb)
	var tj := []
	var tparent: Node3D = tb
	var tat := Vector3.ZERO
	for b in 2:
		var j := Node3D.new()
		j.position = tat
		tparent.add_child(j)
		var l: float = [0.13, 0.1][b]
		_finger_bone(j, l, 0.031 - 0.003 * b, b == 1)
		tj.append(j)
		tparent = j
		tat = Vector3(0, l, 0)
	_fingers.append(tj)


## For the Red Envelope: the cloud and the paper dragon (built the first time one is opened).
func casket_look(on: bool) -> void:
	super.casket_look(on)
	if packet and _cloud == null:
		_cloud = _mesh(_vp, LanternDress.part("PkCloud", "packet"), LanternDress.sheet(false, "packet"), Vector3.ZERO)
		_cloud.visible = false
		_dragon = LanternLooks.Rise.new()
		_dragon.visible = false
		_vp.add_child(_dragon)


## The Red Envelope, `s` seconds after it burst: its flap springs up, the cloud puffs up out of
## its mouth and the dragon flies out and winds round it. Where the prize is.
func _festival(s: float, t: float, tier: int) -> Vector3:
	var f := clampf(s / 0.75, 0.0, 1.0)
	_lid.rotation.x = PACKET_OPEN * (1.0 - exp(-7.0 * f) * cos(11.0 * f)) + 0.03 * sin(t * 1.7) * f
	_packet_skin.emission_energy_multiplier = 0.8 + 1.4 * exp(-3.0 * s)
	var p := clampf((s - 0.14) / 0.42, 0.0, 1.0) - 1.0
	var puff := 1.0 + p * p * (2.7 * p + 1.7)
	var up := smoothstep(0.12, 0.58, s)
	_cloud.visible = puff > 0.02
	_cloud.scale = Vector3(1.0, 1.0 + 0.05 * sin(t * 2.1), 1.0) * 0.86 * maxf(0.02, puff * lerpf(0.35, 1.0, up))
	_dragon.visible = true
	_dragon.pose(1.0 - pow(1.0 - clampf((s - 0.02) / 0.85, 0.0, 1.0), 3.0), t, exp(-pow((s - 0.75) / 0.3, 2.0)) * (0.6 + 0.2 * float(tier)))
	return Vector3(0.0, lerpf(PACKET_HINGE.y + 0.45, CLOUD_Y + 0.4, up), lerpf(0.0, 0.08, up))


func _finger_bone(joint: Node3D, l: float, r: float, tip: bool) -> void:
	var st := _new_st()
	if tip:   # the last bone tapers to a claw
		_tube(st, PackedVector3Array([Vector3.ZERO, Vector3(0, l * 0.3, 0), Vector3(0, l * 0.75, 0), Vector3(0, l * 1.15, 0.01)]),
				PackedFloat32Array([r * 1.2, r * 0.85, r * 0.6, r * 0.18]), 7)
	else:
		_tube(st, PackedVector3Array([Vector3.ZERO, Vector3(0, l * 0.25, 0), Vector3(0, l * 0.75, 0), Vector3(0, l, 0)]),
				PackedFloat32Array([r * 1.25, r * 0.85, r * 0.8, r * 1.15]), 7)
	_put(joint, st, _relic)


## Closes (`k` 1) or opens (0) the hand: a fist, or an open palm with the fingers curling
## up round what stands on it.
func _grip(k: float, t: float) -> void:
	var fist := [1.5, 1.75, 1.25]
	var claw := [0.22, 0.46, 0.5]
	for i in _fingers.size():
		var joints: Array = _fingers[i]
		var lag := clampf(k * 1.25 - 0.06 * i, 0.0, 1.0)   # the fingers open one after another
		var idle := 0.05 * sin(t * 2.3 + i * 0.9) * (1.0 - lag)
		if i == 4:
			(joints[0] as Node3D).rotation.x = lerpf(0.2, 0.95, lag) + idle
			(joints[1] as Node3D).rotation.x = lerpf(0.45, 1.1, lag) + idle
			continue
		for b in joints.size():
			(joints[b] as Node3D).rotation.x = lerpf(float(claw[b]), float(fist[b]), lag) + idle


# ---------------------------------------------------------------- the beats

## Version 651 (12-critic review of 633, fix 4: "a Legendary reveal that dims the screen
## and holds on the piece"): how long, after the prize is out, the writing stays away while
## the crypt stays black, a shaft of light stands on the prize and the camera leans in on it.
## A Legendary holds 1.3 s, an Epic a short beat; the rest come straight back.
static func hold_for(tier: int) -> float:
	return 1.3 if tier >= 4 else (0.4 if tier >= 3 else 0.0)


## When each step up in rarity lands (seconds after the tap), when the chest bursts, and
## how long after that the prize is out, for a drop of rarity `goal`.
static func plan(goal: int) -> Dictionary:
	var beats := []
	for k in 4:
		beats.append(0.55 + BEAT * (k + 1))
	return {"beats": beats, "open": 0.55 + BEAT * goal + 0.36 + DRAWN, "reveal": 0.62}


## The tap: a drop of rarity `goal` holding `kind` ("coins", "look"...) starts to open.
## `preview`: for a new look, the hero wearing it (HeroStyle.dressed).
func begin(goal: int, kind: String, preview := {}, slot := "") -> void:
	_goal = goal
	_prize = kind
	_look_slot = slot
	_since_was = 0.0
	_beats_done = 0
	_punch = -1.0
	_strain = false
	_cheered = false
	_arrive = -1.0
	revealed = false
	_drop_hero()
	if style > 0 and kind == "look" and preview.has("key"):
		# Built now, while the camera is on its way in, so nothing stutters at the burst.
		_make_hero(preview)
	_token.visible = false


## v589 (OPEN ALL's look reel): the hand's hero changes into the next new look, in place.
func swap_look(preview: Dictionary, slot := "") -> void:
	if not holds_look() or not preview.has("key"):
		return
	var was := _hero
	var pose := was.transform
	was.queue_free()
	_hero = null
	_look_slot = slot   # (v628: before the hero is built, so they know which part of them is new)
	_make_hero(preview)
	_hero.transform = pose
	_cheered = true
	_hero.emote(Heroes.get_hero(_hero_id).get("emote", []))   # (each new look gets its own cheer)
	_lower_arms()


func _make_hero(preview: Dictionary) -> void:
	_hero = CharacterVisual.new()
	_hero.outline_me = true
	_hero_at.add_child(_hero)
	_hero.build(Heroes.look(preview, true))
	if preview.has("aura"):
		if str(preview.aura.get("motif", "")) != "souls":
			_hero.add_child(Fx.aura_motif(preview.aura, 1.0, true))
		_hero.add_child(LookFx.aura_fx(preview.aura, true))
	elif preview.get("glow_on", false):   # (Dec 23 2026: the light it sends up, as on the Style screen)
		_hero.add_child(Fx.glow_trail(str(preview.get("ring_fx", "flow")), Color(preview.ring), preview.get("ring2"), int(preview.get("ring_tier", 0))))
	if _hero._anim:
		_hero._anim.advance(0.0)   # posed now, so they never flash up in a T-pose
	# Version 638 (12-critic review of 633: "the LEGENDARY Antlers shown with the hero's face
	# behind a round shield"; the cheer raises it before the arms come down): a new look that
	# is not a weapon is held out with no shield in front of it.
	if not _look_slot in ["hold", "weapon"]:
		for n in _hero.find_children("*hield*", "Node3D", true, false):
			(n as Node3D).visible = false
	_hero_id = str(preview.get("id", ""))
	var ring_col: Color = preview.get("ring", Color.WHITE)
	LookFx.set_ring(_hero_ring.material_override, ring_col, preview.get("ring2"), str(preview.get("ring_fx", "flow")),
			int(preview.get("ring_tier", 0)))
	_hero_pool.albedo_color = Color(ring_col, 0.4)


func _drop_hero() -> void:
	if _hero != null and is_instance_valid(_hero):
		_hero.queue_free()
	_hero = null


## Version 628 (12-critic review of 609, fix 5: "the camera holds on the prize while the hero
## lowers weapon and shield"): once the cheer is over the hero stands easy, arms down at their
## sides, so the shield no longer covers a new outfit, glow or aura. (A new weapon is held up.)
func _lower_arms() -> void:
	if _hero == null or not is_instance_valid(_hero) or _look_slot in ["hold", "weapon"]:
		return
	_hero.set_guard("Unarmed_Idle")


## The hand holds the hero out wearing the new look (so the screen needn't show them).
func holds_look() -> bool:
	return style > 0 and _prize == "look" and _hero != null


## For the loading screen's warm-up: everything the opening draws is on show at once, so
## nothing is prepared for the first time in the middle of the first chest.
func warm() -> void:
	_floor.visible = true
	_floor_mat.set_shader_parameter("show", 1.0)
	_shaft.visible = true
	_shaft_mat.set_shader_parameter("power", 0.4)
	_sun.visible = true
	_sun.position = Vector3(0, 1.2, -0.5)
	_sun_mat.set_shader_parameter("power", 0.4)
	_token.visible = true
	_token.position = Vector3(0, 1.3, 0)
	for n: Node3D in [_coin, _star3, _arrow, _gem]:
		n.visible = true
	for n: Node3D in _forms:
		n.visible = true
	_token_glow.visible = true
	_token_glow.position = _token.position
	_token_glow_mat.set_shader_parameter("power", 0.3)
	_token_light.light_energy = 0.5
	_arm.visible = true
	for w: Dictionary in _waves:
		(w.mi as MeshInstance3D).visible = true
	for e in _eye_glow:
		e.visible = true
	_sparks.emitting = true
	_motes.emitting = true
	_gift_body.visible = true   # (version 245: the Frost Gift's paper, satin and ice)
	_gift_lid.visible = true
	if packet:
		_festival(1.0, 0.0, 0)
		_cloud.position = Vector3(0, CLOUD_Y, 0)



## The next chest drops onto the plinth (OPEN NEXT).
func arrive() -> void:
	_arrive = 0.0
	_landed = false
	_root.position.y = 3.0   # (up out of the picture from this very frame)


func reset() -> void:
	super.reset()
	dark = 0.0
	ui = 1.0
	sun = 0.0
	shaft = 0.0
	shaft_wide = 1.0
	leak = 0.0
	flash = 0.0
	revealed = false
	_shake = 0.0
	_stop = 0.0
	_punch = -1.0
	_lid_t = -1.0
	_strain = false
	_arrive = -1.0
	light_cap = 1.0
	_drop_hero()
	_rays.set_shader_parameter("front", 1.0 if style == 0 else 0.22)
	# Nothing of the last opening is left in the air. (Setting the count again empties them;
	# restart() would send a fresh burst out over the new chest.)
	for p in [_coins, _burst, _sparks, _dust, _motes]:
		p.emitting = false
		var count: int = p.amount
		p.amount = count
	for w: Dictionary in _waves:
		w.t = -1.0
		w.wait = false
		(w.mi as MeshInstance3D).visible = false
	_root.visible = true
	_lid.visible = true
	_lid.scale = Vector3.ONE
	_floor.visible = false
	_floor_mat.set_shader_parameter("show", 0.0)
	_shaft.visible = false
	_sun.visible = false
	_token.visible = false
	_token_glow.visible = false
	_token_light.light_energy = 0.0
	_arm.visible = false
	if _cloud:
		_cloud.visible = false
		_dragon.visible = false
		_packet_skin.emission_energy_multiplier = 0.8
	for e in _eye_glow:
		e.visible = false


func open_up(col: Color, tier := 0, silent := false) -> void:
	super.open_up(col, tier, silent)
	if style == 0:
		return
	_show_col = col
	_stop = 0.07
	_shake = 1.2 + 0.3 * float(tier)   # (v628: a rarer burst throws the camera harder)
	flash = 0.3
	# (Held back until the held frame lets go; and coins only fly when coins were won.)
	for p in [_burst, _coins]:
		p.emitting = false
		var count: int = p.amount
		p.amount = count
	_spark_mat.albedo_color = col.lightened(0.5) * 1.8
	_sparks.position = Vector3(0, TOP_Y * 0.6, 0)
	_sparks.amount = 30 + 8 * tier
	_motes.emitting = false
	# The lid is blown clean off.
	_lid_t = -1.0 if packet else 0.0   # (the envelope's flap only springs open: _festival)
	light_cap = 0.38
	_light.light_energy = 1.2
	_lid_vel = Vector3(-5.6 - 0.6 * tier, 3.2 + 0.9 * tier, -1.8)    # off to the side, out of the picture (v628: higher and faster the rarer it is)
	_lid_spin = Vector3(5.0, 3.0, -12.0) * (1.0 + 0.25 * tier)
	_arm.visible = not packet
	if packet:
		_dragon.tint(col)
	_wave(col, 0.0)
	if tier >= 3:
		_wave(col, -0.14)
	sun_col = col
	_token_glow_mat.set_shader_parameter("col", col.lightened(0.2))
	_token_light.light_color = col.lightened(0.5)
	# What the hand holds out is what was won.
	var coins_out := _prize == "coins"
	var form := clampi(tier, 0, _forms.size() - 1)
	for i in _forms.size():
		_forms[i].visible = coins_out and i == form
	_form_gem.albedo_color = col.lightened(0.15)
	_form_gem.emission = col * 0.8
	_form_cord.albedo_color = col
	_form_cord.emission = col * 0.45
	var heap: int = PILE_BY_TIER[clampi(tier, 0, PILE_BY_TIER.size() - 1)] if form == 0 else 0
	_lay_heap(randi() % 3)
	for i in _heap.get_child_count():
		(_heap.get_child(i) as Node3D).visible = i < heap
	_star3.visible = _prize == "lucky"
	_arrow.visible = _prize == "armory"
	_hero_at.visible = _prize == "look" and _hero != null
	_gem.visible = not (coins_out or _star3.visible or _arrow.visible or _hero_at.visible)
	_gem_own.albedo_color = col.lightened(0.2)
	_gem_own.emission = col * 0.9
	_star_own.albedo_color = Color.WHITE.lerp(col, 0.45)
	_star_own.emission = col.lightened(0.15) * 0.75


## Version 581 (12-critic review of 567, fix 9: "two coin drops of the same rarity open the
## same way, coin for coin"): the small coins at the great coin's foot fall a different way
## each time: a loose heap (0), standing towers (1) or a fan spilled to one side (2), each
## tilted at random. How many there are still says the rarity.
func _lay_heap(form: int) -> void:
	var side := 1.0 if randf() < 0.5 else -1.0
	for i in _heap.get_child_count():
		var mi := _heap.get_child(i) as Node3D
		var at: Vector3 = PILE[i]
		var turn := Vector3(0.25 * sin(i * 2.3), i * 1.1, 0.25 * cos(i * 1.7))
		if form == 1:
			# Two or three towers either side of the coin's foot, built up coin on coin.
			var col := i % 3
			var x: float = [-0.24, 0.24, 0.0][col] * side
			at = Vector3(x, -0.38 + 0.042 * floorf(i / 3.0), [0.04, 0.02, 0.17][col])
			turn = Vector3(randf_range(-0.05, 0.05), randf() * TAU, randf_range(-0.05, 0.05))
		elif form == 2:
			# Spilled out in a fan, as if poured from the coin's edge.
			var f := float(i) / 9.0
			at = Vector3(side * (0.05 + 0.4 * f), -0.37 + 0.02 * sin(f * 9.0), 0.04 + 0.16 * sin(f * PI))
			turn = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		else:
			at += Vector3(randf_range(-0.03, 0.03), 0.0, randf_range(-0.03, 0.03))
			turn += Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
		mi.position = at
		mi.rotation = turn


## A ring of light runs out over the floor from the plinth (`head_start` under 0: later).
func _wave(col: Color, head_start: float) -> void:
	var pick: Dictionary = _waves[0]
	for w: Dictionary in _waves:
		if float(w.t) < -0.5:
			pick = w
			break
		if float(w.t) > float(pick.t):
			pick = w
	pick.t = head_start if head_start < 0.0 else 0.0
	pick.col = col
	pick.wait = head_start < 0.0


func _run_waves(delta: float) -> void:
	for w: Dictionary in _waves:
		var mi: MeshInstance3D = w.mi
		if float(w.t) < -0.5 and not w.get("wait", false):
			mi.visible = false
			continue
		w.t += delta
		if float(w.t) < 0.0:
			mi.visible = false
			continue
		w.wait = false
		var rs := 1.0 + float(w.t) * 5.5
		mi.visible = true
		mi.scale = Vector3(rs, 0.3, rs)
		(w.mat as StandardMaterial3D).albedo_color = Color(w.col, 0.6 * pow(clampf(1.0 - (rs - 1.0) / 3.4, 0.0, 1.0), 1.6))
		if rs > 4.4:
			mi.visible = false
			w.t = -1.0


func _fly_lid(delta: float) -> void:
	if _lid_t < 0.0:
		return
	_lid_t += delta
	var t := _lid_t
	_lid.position = Vector3(0, TOP_Y + 0.05, -LID_R) + _lid_vel * t + Vector3(0, -8.0, 0) * 0.5 * t * t
	_lid.rotation = _lid_spin * t
	if t > 0.7:
		_lid.visible = false
		_lid_t = -1.0


# ---------------------------------------------------------------- each frame

static func _mix(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	return {"eye": (a.eye as Vector3).lerp(b.eye, f), "at": (a.at as Vector3).lerp(b.at, f),
			"zoom": lerpf(a.zoom, b.zoom, f), "free": lerpf(a.free, b.free, f)}


func _aim(p: Dictionary) -> void:
	cam_eye = p.eye
	cam_at = p.at
	cam_zoom = p.zoom
	cam_free = p.free


func animate(step: int, k: float, col: Color, tier: int, delta: float, since := 0.0, left := 0.0) -> void:
	if style == 0 or step == 0:
		super.animate(step, k, col, tier, delta, since, left)
		for e in _eye_glow:
			e.visible = false
		if _arrive >= 0.0 and step == 0:
			_drop_in(delta)
		return
	# A held frame: the blow hangs for a moment before everything flies.
	if _stop > 0.0:
		_stop -= delta
		delta = 0.0
		if _stop <= 0.0:
			_burst.restart()
			_burst.emitting = true
			if _prize == "coins":
				_coins.restart()
				_coins.emitting = true
			_sparks.restart()
			_sparks.emitting = true
	_clock += delta
	var t := _clock
	_root.position = Vector3.ZERO
	_root.rotation = Vector3(0, _yaw + sin(t * 0.6) * 0.1 * _sway, 0)
	_root.scale = Vector3.ONE
	cam_roll = 0.0
	_sun.position = Vector3(0, -50, 0)
	_gift(step, col, tier, delta, since, left)
	_since_was = since
	_tint(step, col, tier, delta)
	_fly_chains(delta)
	_fly_lid(delta)
	_run_waves(delta)
	# The camera's shake dies away.
	_shake *= exp(-delta * 6.5)
	cam_at += Vector3(sin(t * 71.0), cos(t * 83.0), 0.0) * 0.07 * _shake
	cam_roll += sin(t * 59.0) * 0.022 * _shake
	_place_camera()
	# The stage and its lights.
	_shaft.visible = shaft > 0.01
	_shaft.scale = Vector3(shaft_wide, 1.0, shaft_wide)
	_shaft_mat.set_shader_parameter("col", shaft_col.lightened(0.15))
	_shaft_mat.set_shader_parameter("power", shaft)
	_sun.visible = sun > 0.01
	_sun_spin += delta * 0.35
	_sun_mat.set_shader_parameter("col", sun_col.lightened(0.2))
	_sun_mat.set_shader_parameter("power", sun * (0.7 + 0.05 * sin(t * 4.0)))
	_sun_mat.set_shader_parameter("spin", _sun_spin)
	_floor.visible = dark > 0.02
	_floor_mat.set_shader_parameter("show", smoothstep(0.25, 0.85, dark))
	var eye_c: Color = _eye_mat.albedo_color
	_eye_glow_mat.set_shader_parameter("col", eye_c)
	_eye_glow_mat.set_shader_parameter("power", 0.75)
	for e in _eye_glow:
		e.visible = _lid.visible and _lid_t < 0.0 and not _wrapped()   # (the wrapped ones have no skull)


## The next chest falls onto the plinth, squashes and settles.
func _drop_in(delta: float) -> void:
	_arrive += delta
	var fall := 0.2
	if _arrive < fall:
		var f := _arrive / fall
		_root.position.y = 3.0 * (1.0 - f * f)
		_root.scale = Vector3(0.93, 1.12, 0.93)
		return
	if not _landed:
		_landed = true
		_dust.restart()
		_dust.emitting = true
		Sfx.play("slam", 0.5, 0.7)
		if Game.vibration:
			Input.vibrate_handheld(25)
	var u := _arrive - fall
	var sq := exp(-8.0 * u) * cos(u * 22.0)
	_root.position.y = 0.0
	_root.scale = Vector3(1.0 + 0.12 * sq, 1.0 - 0.16 * sq, 1.0 + 0.12 * sq)
	if u > 0.7:
		_arrive = -1.0


## Where the prize is (in the chest's world).
func prize_at() -> Vector3:
	return _token.position


## The prize hanging in its light, turning; `s` is seconds since it came out.
func _show_token(at: Vector3, s: float, grow: float, glow := 0.5) -> void:
	var t := _clock
	_token.visible = grow > 0.01
	_token_glow.visible = grow > 0.01
	_token.position = at + Vector3(0, 0.03 * sin(t * 2.4), 0)
	_token.scale = Vector3.ONE * grow
	# A fast spin as it comes out, slowing to face you and rock gently.
	# (v517, review of 509 fix 9: "the hero rises with its back to the camera": a hero wearing
	# the new look stops turning at once and faces you, only the small rock left)
	var spin := (TAU * exp(-9.0 * maxf(s, 0.0))) if _prize == "look" else 13.0 * exp(-3.2 * maxf(s, 0.0))
	var rock := 0.15 if _prize == "look" else 0.4   # (a hero in a new look only sways, so the look stays in view)
	_token.rotation = Vector3(0, spin + rock * sin(t * 1.3) * (1.0 - exp(-2.0 * maxf(s, 0.0))), 0)
	_token_glow.position = _token.position
	_token_glow_mat.set_shader_parameter("power", (glow + 0.06 * sin(t * 5.0)) * grow)
	_token_light.position = _token.position + Vector3(0, 0.2, 0.9)
	_token_light.light_energy = 1.3 * grow
	# The rays turn behind it (and behind whatever holds it).
	_sun.position = _token.position + Vector3(0, 0, -0.85)


const HOME_POSE := {"eye": Vector3(0, 1.42, 2.95), "at": Vector3(0, 0.8, 0), "zoom": 1.0, "free": 0.0}

## The drop screen calls this as the rarity climbs a step.
func hit() -> void:
	if style == 0:
		super.hit()   # (The Gift times its own blows)


# ---------------------------------------------------------------- The Gift

const FACE_POSE := {"eye": Vector3(0.62, 0.98, 2.3), "at": Vector3(0.0, 0.66, 0.1), "zoom": 1.28, "free": 1.0}
const RISE_POSE := {"eye": Vector3(0.38, 0.55, 2.7), "at": Vector3(0.0, 1.12, 0.0), "zoom": 1.12, "free": 1.0}
const GIFT_POSE := {"eye": Vector3(0, 1.42, 3.2), "at": Vector3(0, 0.8, 0), "zoom": 0.95, "free": 0.0}
## A new look: the camera comes in on the hero standing on the palm (they end up where the
## chest's picture is in the screen's layout, above the writing).
const LOOK_POSE := {"eye": Vector3(0.3, 1.7, 2.5), "at": Vector3(0.0, 1.56, -0.1), "zoom": 1.32, "free": 0.0}
## A new Glow is a ring of light on the ground: the camera looks down on it from higher up.
const GLOW_POSE := {"eye": Vector3(0.3, 2.25, 2.35), "at": Vector3(0.0, 1.44, -0.1), "zoom": 1.24, "free": 0.0}
const WRIST_IN := 0.2      # the wrist's height while the fist waits inside
const INSIDE := 0.62       # the fist is this much smaller while it is shut in the chest
## Where the wrist ends up, how far the arm has turned (the hand is seen from its side) and
## how far the hand is tipped back at the wrist (palm up, held out): the open palm then
## lies over the middle of the chest.
const WRIST := Vector3(-0.24, 0.74, 0.2)
const ARM_YAW := -0.75
const PALM_TILT := -1.02

## Puts the wrist at `at` (the forearm reaches from there down to the chest's floor).
func _set_arm(at: Vector3, big := 1.0) -> void:
	var sc := ARM * big
	_arm.visible = true
	_arm.position = at
	_arm.scale = Vector3.ONE * sc
	_forearm.scale = Vector3(1.0, clampf((at.y - 0.14) / sc, 0.02, 1.0), 1.0)


func _gift(step: int, col: Color, tier: int, delta: float, since: float, left: float) -> void:
	var t := _clock
	var hot := col.lightened(0.3)
	if step == 1:
		ui = clampf(1.0 - since / 0.15, 0.0, 1.0)
		dark = clampf(since / 0.3, 0.0, 1.0)
		rune_rate = 0.5
		_sway = move_toward(_sway, 0.0, delta * 5.0)
		_yaw = lerpf(_yaw, -0.26, clampf(delta * 4.0, 0.0, 1.0))
		# A blow from inside on each beat: the first in the chest's own colour, then one
		# for every step up in rarity.
		var beat_at := 0.55 + BEAT * _beats_done
		if _beats_done <= _goal and since >= beat_at:
			_punch = 0.0
			_punch_size = 0.26 + 0.075 * _beats_done
			_shake = 0.45 + 0.14 * _beats_done
			if _goal > 0 and _beats_done == _goal - 1:
				snap_chain(0)
			elif _goal > 0 and _beats_done == _goal:
				snap_chain(1)
			Sfx.play("slam", 0.55 + 0.08 * _beats_done, 0.8 + 0.12 * _beats_done)
			if Game.vibration:
				Input.vibrate_handheld(20 + 6 * _beats_done)
			_beats_done += 1
			_wave(col, 0.0)
		var pop := 0.0
		if _punch >= 0.0:
			_punch += delta
			# The lid jumps and slams back, then rattles.
			if _punch < 0.17:
				pop = sin(_punch / 0.17 * PI)
			else:
				pop = 0.22 * exp(-9.0 * (_punch - 0.17)) * absf(sin((_punch - 0.17) * 26.0))
		# The last blow has landed: the chest strains, harder and harder, light pouring
		# from under the lid, until it can't hold.
		var drawn := clampf(1.0 - left / DRAWN, 0.0, 1.0) if left < DRAWN else 0.0
		var strain := drawn * drawn
		if drawn > 0.0 and not _strain:
			_strain = true
			if Sfx.has("chest_rattle"):
				Sfx.play("chest_rattle", 0.9, 1.35)
			if Game.vibration:
				Input.vibrate_handheld(180)
		var lift := pop * _punch_size + (0.03 + 0.07 * strain) * drawn * absf(sin(t * 34.0))
		_lid.rotation.x = -lift
		var kick := pop if _punch < 0.17 else 0.0
		_root.position.y = 0.09 * kick * (_punch_size / 0.3)
		# Version 628 (12-critic review of 609, fix 5: "it shakes harder for rarer drops"): the
		# strain grows with the rarity reached: a Rare rattles, an Epic bucks on the plinth,
		# a Legendary hops clear of it.
		var rage := 1.0 + 0.6 * float(tier)
		_root.position.x = sin(t * 61.0) * 0.014 * strain * rage
		if tier >= 3:
			_root.position.y += 0.035 * strain * float(tier - 2) * absf(sin(t * 19.0))
		_root.scale = Vector3(1.0 + 0.05 * kick + 0.05 * strain, 1.0 + 0.08 * kick - 0.07 * strain, 1.0 + 0.05 * kick + 0.05 * strain)
		_root.rotation.z = sin(t * 55.0) * (0.006 + 0.012 * float(tier) + 0.05 * strain * rage)
		# The light that gets out, the fist that struck.
		leak = clampf(pop * 1.2 + 0.9 * drawn * (0.7 + 0.3 * sin(t * 30.0)), 0.0, 1.2)
		leak_col = col
		_glow.visible = true
		_glow_mat.set_shader_parameter("col", hot)
		_glow_mat.set_shader_parameter("power", 0.9 * leak)
		_light.light_color = col
		_light.light_energy = 0.35 * float(tier) + 3.0 * leak
		shaft = 0.15 * strain
		shaft_wide = 0.8
		shaft_col = col
		_set_arm(Vector3(0.0, WRIST_IN + 0.22 * kick * (_punch_size / 0.3), 0.06), INSIDE)
		if packet:   # (no fist in the envelope: its gold print lights up with every blow)
			_arm.visible = false
			_packet_skin.emission_energy_multiplier = 0.8 + 3.0 * pop + 2.6 * strain
			_lid.rotation.x = -1.5 * lift
		_arm.rotation = Vector3.ZERO
		_hand.rotation = Vector3(0.1, 0, 0)
		_grip(1.0, t)
		for i in _cracks.size():
			_cracks[i].visible = i < tier and not packet
		_eye_mat.albedo_color = hot.lerp(Color.WHITE, clampf(pop + strain, 0.0, 1.0))
		_chain_mat.emission = col * (0.4 + 0.5 * float(tier) + 2.5 * pop) * chain_glow
		_runes.set_shader_parameter("glow", 0.5 + 0.1 * float(tier) + 0.7 * pop + 0.6 * strain)
		_floor_mat.set_shader_parameter("tint", col)
		_floor_mat.set_shader_parameter("lit", 0.4 + 0.08 * float(tier) + 0.9 * pop + 0.5 * strain)
		var pose := _mix(HOME_POSE, FACE_POSE, smoothstep(0.0, 0.5, since))
		pose.zoom *= 1.0 + 0.07 * kick + 0.07 * drawn   # (it creeps in as the chest strains)
		pose.eye += Vector3(-0.12 * since, 0.0, 0.0)
		_aim(pose)
		return
	# Burst (the drop screen has called open_up).
	_snap += delta
	_open = minf(1.0, _open + delta / 0.9)
	var s := _snap
	var sq := exp(-6.0 * s) * sin(s * 18.0)
	_root.scale = Vector3(1.0 - 0.08 * sq, 1.0 + 0.1 * sq, 1.0 - 0.08 * sq)
	_yaw = lerpf(_yaw, -0.3, clampf(delta * 3.0, 0.0, 1.0))
	_sway = move_toward(_sway, 0.5, delta * 0.8)
	_runes.set_shader_parameter("glow", 0.6 + 1.0 * exp(-3.0 * s))
	_open_glow(col, tier, delta)
	_rays.set_shader_parameter("power", 0.3 + 0.06 * float(tier))   # (the open palm is in this light: kept soft)
	_ground_shadow()
	rune_rate = 0.6
	leak = 0.0
	var hold := hold_for(_goal)
	# (v651: 0 to 1 while the prize is held alone in the dark, then back)
	var hk := 0.0 if hold <= 0.0 else smoothstep(0.45, 0.8, s) * (1.0 - smoothstep(0.66 + hold, 1.1 + hold, s))
	shaft = 0.6 * exp(-2.2 * s) + 0.12 + 0.8 * hk
	shaft_wide = lerpf(1.0, 0.5, hk)
	shaft_col = _show_col.lerp(Color.WHITE, 0.25 * hk)
	_floor_mat.set_shader_parameter("tint", _show_col)
	_floor_mat.set_shader_parameter("lit", 0.6 + 1.0 * exp(-3.0 * s))
	dark = lerpf(1.0, 0.88, smoothstep(0.4 + hold, 1.5 + hold, s))
	# The arm shoots up out of the chest as a fist, a little too far, and settles. Then it
	# turns over and tips back at the wrist, and the fingers open: a palm held out to you,
	# with the prize standing on it.
	var up := clampf(s / 0.26, 0.0, 1.0) - 1.0
	var out := 1.0 + up * up * (3.4 * up + 2.4)
	var turn := smoothstep(0.36, 0.7, s)
	var open := clampf((s - 0.54) / 0.26, 0.0, 1.0)
	var oe := open - 1.0
	var spread := 1.0 + oe * oe * (2.4 * oe + 1.4)
	var wrist := Vector3(0.0, lerpf(WRIST_IN, WRIST.y + 0.05, out), lerpf(0.06, 0.1, clampf(s / 0.2, 0.0, 1.0)))
	wrist = wrist.lerp(WRIST, turn) + Vector3(0, 0.02 * sin(t * 1.7), 0)
	_set_arm(wrist, lerpf(INSIDE, 1.0, smoothstep(0.0, 0.2, s)))
	_arm.rotation = Vector3(0.03 * sin(t * 1.1), lerpf(0.5, ARM_YAW, turn) + 0.04 * sin(t * 0.9),
			0.04 * sin(t * 1.3) * turn + 0.05 * exp(-9.0 * s) * sin(s * 30.0))
	_hand.rotation = Vector3(lerpf(0.15, PALM_TILT, turn) + 0.025 * sin(t * 1.5) * turn, 0, 0)
	_grip(1.0 - spread, t)
	# The prize: a glow shut in the fist until the fingers open, then it stands on the palm.
	var held: Vector3 = _hand.global_transform * Vector3(0.0, 0.2, 0.12)
	var palm: Vector3 = _hand.global_transform * Vector3(0.0, 0.15, 0.02)
	var at := held.lerp(palm + Vector3(0, PRIZE_UP, 0), clampf(spread, 0.0, 1.0))
	if packet:
		_arm.visible = false
		at = _festival(s, t, tier)
	var lit := clampf(s / 0.2, 0.0, 1.0)
	_show_token(at, s - 0.54, clampf(spread, 0.0, 1.12), 0.3)
	if packet:
		_cloud.position = _token.position - Vector3(0, 0.4, 0)
	_token_glow.visible = true
	_token_glow_mat.set_shader_parameter("power", lerpf(0.4, 0.1 + 0.02 * sin(t * 5.0), clampf(open, 0.0, 1.0)) * lit)
	_token_glow.position = at + Vector3(0, 0.12, 0) * clampf(spread, 0.0, 1.0)
	_token_light.position = at + Vector3(0, 0.5, 0.9)
	_token_light.light_energy = lerpf(0.75, 0.5, clampf(open, 0.0, 1.0)) * lit
	if open > 0.0 and not revealed:
		revealed = true
		flash = 0.26
		_shake = maxf(_shake, 0.45)
		_sparks.position = at
		_sparks.restart()
		_sparks.emitting = true
	# A new look: the hero wearing it turns to show it off, then cheers.
	var looking := 0.0
	if _hero_at.visible:
		looking = smoothstep(0.6, 1.25, s)
		if not _cheered and s > 1.35 and _hero != null and is_instance_valid(_hero):
			_cheered = true
			_hero.emote(Heroes.get_hero(_hero_id).get("emote", []))
			_lower_arms()
		# A new Glow or aura flares as the hero is held out, and stays a little brighter:
		# they are the quietest looks, and this is their moment (as on the Style screen).
		var shines := _look_slot == "glow" or _look_slot == "aura"
		var flare := exp(-pow((s - 1.05) / 0.25, 2.0))
		var boost := 1.0 + (2.2 if shines else 0.9) * flare + (0.5 * looking if shines else 0.0)
		if _hero != null and is_instance_valid(_hero):
			_hero.rim_boost(boost)
		var glow := _look_slot == "glow"
		(_hero_ring.material_override as ShaderMaterial).set_shader_parameter("power", boost if glow else 1.0)
		_hero_ring.scale = Vector3.ONE * (1.0 + (0.3 * flare if glow else 0.0))
		_hero_pool.albedo_color.a = clampf(0.4 + (0.5 * flare + 0.2 * looking if glow else 0.0), 0.0, 1.0)
	# The camera drops back and looks up as the arm comes out, then settles (on the hero,
	# for a new look).
	var pose := _mix(FACE_POSE, RISE_POSE, 1.0 - pow(1.0 - clampf(s / 0.3, 0.0, 1.0), 3.0))
	pose = _mix(pose, GIFT_POSE, smoothstep(0.46, 1.1, s))
	var fin := _mix(pose, GLOW_POSE if _look_slot == "glow" else LOOK_POSE, looking)
	fin.zoom *= 1.0 + 0.16 * hk * (hold / 1.3)   # (v651: leaning in on the prize while it is held)
	if packet:   # (the cloud holds the prize a little higher than the hand does)
		fin.at += Vector3(0, 0.1, 0) * smoothstep(0.1, 0.7, s)
	_aim(fin)
	# Rays behind the fist from the moment it is out, so even a black marble hand stands
	# clear of the dark; they flare when it opens.
	_sun.position = at + Vector3(0, 0.05, -0.85)
	sun = 0.4 * smoothstep(0.05, 0.3, s) + 0.4 * smoothstep(0.54, 0.9, s) + 0.3 * hk
	ui = smoothstep(0.66 + hold, 0.96 + hold, s)
