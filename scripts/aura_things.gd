class_name AuraThings
extends Node3D
## Version 713 (12-critic review of 708, fix 1: "auras as real objects (bubbles, spirits,
## skulls), not colour washes"): on a stage (the Style screen, the Armory and the Bazaar, a
## drop, a chest, a look's card) an aura is a ring of real things round the hero, solid and
## lit, each moving its aura's own way. A charm (hero_style.gd AURAS "charm") was a flat
## glowing sticker turned to the camera (Fx.charm); here each of its sixteen forms is built
## in the round: a sun with its rays, a crescent moon, a crown's spike on its jewel, a quill
## feather, stars, a sword, a heater shield, a flame, a lightning bolt, a double axe, a
## swirl, an ice shard, a rune stone, an eye, a drop. The looks without a charm get things of
## their own: glass bubbles wobbling up (Bubbles), fireflies with blinking tails (Fireflies),
## snowflakes spinning down (Snowfall), little suns (Sunflare), rune stones (Arcane), storm
## clouds throwing bolts (Stormcaller) and gold feathers (Quickstep).
## Dec 13 aura review fix 2 (8 critics: "the shapes vanish in a run", 20-40 px on a 1080 px
## phone; "anything shown in the shop must show in a fight"): in a run the same things go
## round the hero (they were a small flat sticker there, and the looks without a charm had
## none at all), fewer and about twice the size, clear of the hero's body (RUN_*).

## Things for the looks that have no charm, by their motif: as a charm's keys.
const MOTIF_THINGS := {
	"quick": {"form": "feather", "move": "rise", "n": 6, "r": 0.72, "h": 2.0, "s": 0.34, "v": 1.2, "rock": 0.4},
	"arcane": {"form": "rune", "move": "orbit", "n": 3, "r": 0.95, "h": 1.3, "s": 0.4, "v": 0.6},
	"storm": {"form": "cloud", "move": "orbit", "n": 3, "r": 0.95, "h": 1.75, "s": 0.46, "v": 0.5},
	"sun": {"form": "sun", "move": "orbit", "n": 4, "r": 0.95, "h": 1.2, "s": 0.38, "v": 0.8, "spin": 0.15},
	"snow": {"form": "flake", "move": "fall", "n": 8, "r": 0.8, "h": 2.2, "s": 0.3, "v": 0.8, "spin": 0.25},
	"bubbles": {"form": "bubble", "move": "rise", "n": 6, "run_n": 5, "run_s": 0.74, "r": 0.78, "h": 2.2, "s": 0.5, "v": 0.8},   # (re-score 2 fix 5: bigger, a rainbow skin, and they pop)
	# (re-score 2 fix 5, the critics: "huge golden winged bells read as coins and loot, the
	# same as Golden Souls"; "fireflies are small: many tiny blinking points with faint trails")
	"fireflies": {"form": "glow", "run_form": "firefly", "move": "wander", "n": 12, "run_n": 6, "run_s": 0.42, "r": 0.95, "h": 1.15, "s": 0.16, "v": 0.6},
}
const MOVES := ["orbit", "fall", "rise", "stand", "wander", "halo", "trail", "circlet", "flip", "pop", "swoop", "swing"]
## Dec 14 re-score fix 2 (all 8 critics: "one template: 5-8 flat stickers orbiting at one
## radius; swap the sprite and you have the next aura"; "at most 3-4 charms", "a dark rim and
## a glow core", "2-3 trailing motes", "its own motion verb"). Six more ways to move, so each
## hero's four charm auras move four different ways and no more than a few auras orbit:
##   trail    a fan of things riding behind the shoulders, swaying (a banner, a shadow cape)
##   circlet  a small ring turning just over the head (a crown of spikes, a laurel wreath)
##   flip     standing guard at the sides and behind, each turning over in its turn
##   pop      appearing here and there round the hero, popping in and fading (ice forming)
##   swoop    a tilted orbit: high behind the hero, low past the front, banking as it turns
##   swing    hanging from short chains at the hips and the back, swinging
## And every thing now has a dark rim round its picture, a soft glow of its colour behind it
## and three little motes trailing it (or circling it, for the things that stand).
## (40-critic review of 759, fix 3: "Sunguard = Sunflare, Archmage = Arcane"): a "halo" stands
## its things in an upright ring behind the head, turned to the camera and turning slowly (one
## thing alone sits at the ring's middle): the Knight's sun behind his head, the Mage's wheel
## of runes. HALO_BACK: how far behind the hero the ring stands.
const HALO_BACK := 0.34
## A charm's size counted its flat sticker edge to edge; a thing is built about two units
## across, so this brings it back to about the charm's own size.
const SIZE_K := 0.75
## Where the face is (from the feet). Solid things must never hide it: one passing in front
## of the hero dips under it to the belt (orbits, rings, wanderers) or shrinks away (things
## rising or falling), and comes back up at the sides and behind.
const FACE_Y := 1.15   # (Quill's face is lower than Sir Bram's: between the two)
const BELT_Y := 0.5
## Dec 9 (Jesse: "every single aura looks like crap"): the charms are painted (two Nano
## Banana sheets, cut out: art/ui/charms) and stand as pictures turned to the camera, here
## and in a run (Fx.charm). A charm's "pic" picks another picture than its form's.
const PICS := ["crescent", "drop", "spike", "feather", "sun", "star4", "sword", "shield",
		"flame", "bolt", "axe", "swirl", "star5", "shard", "rune", "eye", "key", "link",
		"padlock", "hook", "moon_bat", "comet", "comet_star", "firefly",
		# (Dec 13 aura fix 5: drawn for the re-themed auras, in the same manner)
		"blood_moon", "horn", "laurel", "clover", "grimoire", "hourglass",
		"fang",   # (Dec 14 fix 4: Venom's fangs; the drop was the enemies' shot)
		"nightshade", "silver_moon",   # (Dec 14 fix 5: Nightshade's flowers, Silver Moon's crescent; they shared crescents)
		"vial", "rift",   # (re-score 2 repair: Venom's poison vials, Voidweave's tears in the air)
		"glyph", "iron_key", "steel_lock", "starfire",   # (re-score 2 fix 5: no gold discs, no coin gold)
		# (re-score 5: what the auras with no things burst on a foe they fell, KILL_PIC)
		"comet_gold", "ghost", "planet", "polar_star", "coldfire", "bone_link",
		# (re-score 6, the critics: "Venom's bottles look like health potions", "a padlock reads
		# as a locked icon"): a poisoned dagger, the prison's alarm bell
		"venom_dagger", "alarm_bell"]
## Each picture fills its square, where a built thing left room round it: sizes evened out
## by eye (Dec 9 lab), and the slanted ones stood up.
const PIC_K := {"flame": 0.72, "crescent": 0.72, "axe": 0.8, "sun": 0.8, "shield": 0.85, "eye": 0.85,
		"rune": 0.85, "star4": 1.15, "feather": 1.1, "drop": 1.0, "spike": 0.8, "bolt": 0.9, "swirl": 0.9,
		"blood_moon": 0.82, "horn": 0.95, "laurel": 1.05, "clover": 0.9, "grimoire": 0.92, "hourglass": 0.95, "nightshade": 0.95, "silver_moon": 0.85, "vial": 0.95, "rift": 1.05, "glyph": 0.95, "iron_key": 1.0, "steel_lock": 1.0, "starfire": 0.9, "venom_dagger": 1.05, "alarm_bell": 0.92}
## (Dec 14 fix 2: the spike's roll had the wrong sign and laid it on its side: Shadow King's
## "grey pods" in the re-score. Feathers keep drifting on their sides, as feathers do.)
const PIC_ROLL := {"spike": 0.75, "feather": -0.6}
## (re-score 3) pictures drawn darker in a fight: the iron keys "read as cream bones"
const PIC_SHADE := {"iron_key": 0.58}
static var _pics := {}
static var _pic_shader: Shader
## Re-score 2 fix 2 (all 8 critics: "flat painted stickers with thick black outlines: no
## emissive core, no flipbook, no trail, no secondary motion; a sticker pack, not VFX").
## A painted charm is now drawn by its own light (PIC_CODE), not as a sticker:
##   - the thick black edge is gone (it was a second, near-black copy of the picture behind
##     it; the painted line round each picture is thin and is kept), and so is the round
##     glow behind it (gold discs: "coins"). The glow is now the picture's own shape, blurred
##     (a small mip of it), in the aura's colour, breathing;
##   - its middle lit from inside (a glow core), pulsing, and now and then a band of light
##     sweeps across it, as over metal or glass;
##   - each picture idles its own way (IDLE): a flame licks, a vial wobbles like jelly, a
##     feather or a leaf flutters, a star turns and twinkles, a key or a lock swings from
##     its top, an eye blinks, a moon or a shield beats like a heart;
##   - a dash, a hit, a kill and the special flare it (react()).
const PAD := 1.5   # (the quad is this much bigger than the picture: room for its glow and its idle)
const IDLE := {"flame": 1, "bolt": 1, "comet": 1,
		"drop": 2, "vial": 2,
		"feather": 3, "laurel": 3, "clover": 3, "nightshade": 3, "moon_bat": 3,
		"sun": 4, "star4": 4, "star5": 4, "swirl": 4, "comet_star": 4, "starfire": 1,
		"key": 5, "padlock": 5, "iron_key": 5, "steel_lock": 5, "hook": 5, "link": 5, "horn": 5,
		"eye": 6, "rift": 6}   # (anything else beats: moons, shields, blades, books, runes)
static var _bubble_shader: Shader
const BUBBLE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float seed = 0.0;
void vertex() {
	float w = sin(TIME * 4.2 + seed + VERTEX.y * 7.0) * 0.035 + sin(TIME * 3.1 + seed * 2.0 + VERTEX.x * 6.0) * 0.03;
	VERTEX *= 1.0 + w;
}
void fragment() {
	float f = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float hue = fract(f * 1.6 + TIME * 0.12 + seed + NORMAL.y * 0.35);
	vec3 film = 0.62 + 0.38 * cos(6.2831853 * (hue + vec3(0.0, 0.33, 0.67)));
	vec3 c = mix(tint.rgb, film, 0.7) * 1.15;
	ALBEDO = mix(c, vec3(1.0), pow(f, 4.0) * 0.6);
	ALPHA = clamp(0.18 + 1.1 * pow(f, 1.1), 0.0, 1.0);   // (a brighter, thicker rim: on the dark stand the first skin all but vanished)
}
"""
const PIC_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 ink : source_color = vec4(1.0);
uniform float pad = 1.5;
uniform int idle = 7;
uniform float phase = 0.0;
uniform float flare = 0.0;
uniform float glow = 0.5;
uniform float rim = 0.85;
uniform float backing = 0.0;
uniform float fade = 1.0;   // (re-score 3 fix 2: a copy thrown out on a kill or left behind on a dash, fading)
uniform float shade = 1.0;   // (a picture too light in a fight's light: PIC_SHADE)   // (re-score 3 fix 1: a dark backing in a fight, so gold and white hold on the warm candlelit floors)

vec2 turn(vec2 p, float a) { float c = cos(a); float s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }

void fragment() {
	float t = TIME + phase * 7.13;
	vec2 p = (UV - 0.5) * pad;   // (the picture is -0.5..0.5; y down)
	if (idle == 1) {   // flicker: a flame's licks, stronger towards its tip
		float up = clamp(0.5 - p.y, 0.0, 1.0);
		p.x += (sin(p.y * 11.0 + t * 9.0) * 0.03 + sin(p.y * 23.0 + t * 14.0) * 0.012) * up;
		p.y = (p.y - 0.45) / (1.0 + 0.07 * sin(t * 6.3) + 0.03 * sin(t * 13.7)) + 0.45;
	} else if (idle == 2) {   // jelly: squash and stretch on its base
		float b = sin(t * 3.2);
		p = vec2(p.x / (1.0 + 0.06 * b), (p.y - 0.42) / (1.0 - 0.06 * b) + 0.42);
	} else if (idle == 3) {   // flutter: a wave runs through it
		p.x += sin(p.y * 7.0 + t * 4.0) * 0.025;
		p.y += sin(p.x * 6.0 + t * 3.3) * 0.016;
	} else if (idle == 4) {   // twinkle: turning, its points pulsing
		p = turn(p, t * 0.55) / (1.0 + 0.07 * sin(t * 4.2));
	} else if (idle == 5) {   // swing: from its top, as a key on a ring
		vec2 piv = vec2(0.0, -0.44);
		p = turn(p - piv, 0.2 * sin(t * 2.4)) + piv;
	} else if (idle == 6) {   // blink: it closes now and then
		float cy = fract(t * 0.27);
		float shut = smoothstep(0.0, 0.03, cy) * (1.0 - smoothstep(0.05, 0.09, cy));
		p.y /= max(1.0 - 0.94 * shut, 0.04);
	} else {   // beat: a double heartbeat
		float cy = fract(t * 0.8);
		float b = exp(-pow((cy - 0.1) * 18.0, 2.0)) + 0.6 * exp(-pow((cy - 0.3) * 18.0, 2.0));
		p /= 1.0 + 0.08 * b;
	}
	vec2 uv = p + 0.5;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec4 c = texture(pic, clamp(uv, 0.0, 1.0)) * inside;
	float pulse = 0.5 + 0.5 * sin(t * 2.2);
	// its glow: its own shape, blurred, a little bigger than it
	vec2 gp = p * 0.86 + 0.5;
	float g = 0.0;
	if (gp.x > -0.02 && gp.x < 1.02 && gp.y > -0.02 && gp.y < 1.02) {
		vec2 q = clamp(gp, 0.0, 1.0);
		g = 0.6 * textureLod(pic, q, 2.2).a + 0.4 * textureLod(pic, q, 3.6).a;
	}
	vec3 lit_ink = ink.rgb;
	// its core, lit from inside
	float core = smoothstep(0.7, 1.0, textureLod(pic, clamp(uv, 0.0, 1.0), 3.5).a) * inside * (1.0 - 0.6 * backing);
	vec3 col = c.rgb * shade * (1.0 + 0.12 * pulse + 0.5 * flare) + lit_ink * core * (0.14 + 0.12 * pulse + 0.45 * flare);
	// now and then a band of light sweeps across it
	float cyc = fract(t * 0.23 + phase * 0.37);
	float s = mix(-0.8, 0.8, cyc / 0.16);
	float band = (1.0 - smoothstep(0.015, 0.09, abs(dot(p, vec2(0.62, -0.78)) - s))) * step(cyc, 0.16);
	col += vec3(1.0, 0.97, 0.88) * 0.6 * band * smoothstep(0.4, 0.95, c.a);
	float ga = clamp(g * glow * (0.75 + 0.25 * pulse) * (1.0 + 0.8 * flare), 0.0, 0.8);
	// (fix 3: "a value split, a bright rim": it read as nothing on a dark hero or a dark floor)
	// a thin light edge just outside its painted line
	float body = smoothstep(0.45, 0.8, c.a);
	float dil = 0.0;
	for (int i = 0; i < 8; i++) {
		float an = float(i) * 0.785398;
		vec2 q = uv + vec2(cos(an), sin(an)) * 0.026;
		float qin = step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0);
		dil = max(dil, smoothstep(0.45, 0.8, texture(pic, clamp(q, 0.0, 1.0)).a) * qin);
	}
	float ra = clamp(dil - body, 0.0, 1.0) * rim * (1.0 - 0.6 * backing);   // (re-score 3: over the dark backing a light edge made iron keys read as cream bones)
	vec3 rc = mix(lit_ink, vec3(1.0), 0.6);
	// (re-score 3) under it all, a dark backing in its own shape, a little bigger (the hero's own dark line)
	vec2 bp = p * 0.8 + 0.5;
	float bk = 0.0;
	if (backing > 0.0 && bp.x > -0.02 && bp.x < 1.02 && bp.y > -0.02 && bp.y < 1.02) {
		bk = clamp(textureLod(pic, clamp(bp, 0.0, 1.0), 2.6).a * 1.8, 0.0, 1.0) * backing;
	}
	vec3 acc = mix(vec3(0.05, 0.04, 0.08), lit_ink * 0.12, 0.35) * bk;
	float aa = bk;
	ga *= 1.0 - 0.45 * backing;
	acc = lit_ink * ga + acc * (1.0 - ga);
	aa = ga + aa * (1.0 - ga);
	acc = rc * ra + acc * (1.0 - ra);
	aa = ra + aa * (1.0 - ra);
	acc = col * c.a + acc * (1.0 - c.a);
	aa = c.a + aa * (1.0 - c.a);
	ALBEDO = acc / max(aa, 0.001);
	ALPHA = aa * fade;
}
"""


## The painted picture for charm `c`, or null.
static func pic(c: Dictionary) -> Texture2D:
	var key := str(c.get("pic", c.get("form", "")))
	if not key in PICS:
		return null
	if not _pics.has(key):
		_pics[key] = load("res://art/ui/charms/%s.png" % key)
	return _pics[key]


## A painted charm (PIC_CODE) in `ink`'s light; `phase` (0..1) puts it out of step with its
## fellows. Its material is its own (react() flares it).
static func _pic_thing(tex: Texture2D, ink := Color.WHITE, phase := 0.0) -> Node3D:
	var root := Node3D.new()
	if _pic_shader == null:
		_pic_shader = Shader.new()
		_pic_shader.code = PIC_CODE
	var key := tex.resource_path.get_file().get_basename()
	var m := ShaderMaterial.new()
	m.shader = _pic_shader
	m.set_shader_parameter("pic", tex)
	m.set_shader_parameter("ink", _bright(ink))
	m.set_shader_parameter("pad", PAD)
	m.set_shader_parameter("idle", int(IDLE.get(key, 7)))
	m.set_shader_parameter("phase", phase)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0 * float(PIC_K.get(key, 1.0)) * PAD
	var mi := MeshInstance3D.new()
	mi.name = "Pic"
	mi.rotation.z = float(PIC_ROLL.get(key, 0.0))
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


## In a run (Dec 13 fix 2): at most this many at once by move (a halo's wheel keeps its own),
## each between these sizes (about 0.8 to 1 m across, 70-100 px on a 1080 px phone), going
## round at least RUN_R out.
## Re-score 2 fix 3 ("cap charm size at about 35-40% of hero height and at most 3 charms;
## keep them behind or above the hero, out of the forward tiles, never over the body"):
## three at most, a third smaller, and in a fight they keep to a band behind and above the
## hero (RUN_BACK): the ones that stand fan out behind, the ones that travel fade away as they
## come round in front instead of dipping across the body to the belt.
const RUN_N := {"orbit": 3, "stand": 3, "rise": 3, "fall": 3, "wander": 3, "trail": 3, "flip": 3, "pop": 3, "swoop": 3, "swing": 3}
const RUN_SIZE := Vector2(0.5, 0.64)   # (re-score 2 fix 3 cut it to 0.32-0.4, a fifth of the hero: re-score 3, all 8 critics: "a speck", "one small key reads as a dropped pickup")
const RUN_BACK := 0.75   # (a formation behind the hero: this far round each way from straight behind)
const RUN_BACK_UP := 0.6   # (and this much higher: an arc over the head and shoulders, not at the sides like HUD icons)
## Re-score 3 fix 1: the ones that go round (orbit, fall, rise, wander, swoop) faded right out
## as they came round in front, so of three keys one was ever seen. In a fight they now sway
## to and fro across the back instead, this far each way from straight behind, and the ones
## that were coming round in front ride over the head (RUN_OVER m higher), all of them seen.
const RUN_ARC := 1.2
const RUN_OVER := 0.5
## A single halo thing (the Sunguard's sun, the Silver Moon) in a fight: its middle this high on
## the screen (m along the screen's up, from the feet) and this far behind, clear of any head.
const HALO_SCREEN := 2.4
const HALO_RUN_BACK := 0.95
## The fight camera's up along the screen, in the hero's frame (52 degrees down): a halo stands
## in this plane, square to the camera, and not upright (from above, upright, it was a sliver).
const SCREEN_UP := Vector2(0.616, 0.788)   # (UP part, away-from-camera part)
const RUN_K := 2.4
const RUN_R := 1.15
## A halo in a run stands higher and further back, over the head (as the charm did: run_lift).
const RUN_LIFT := 0.45
## In a run each thing also leans back to face the camera above (the fight camera looks
## steeply down: a picture stood upright was a squashed oval, a bubble's rim a thin line).
const RUN_LEAN := 1.0

## Thin things (a sword is a line with a cross) drawn bigger to weigh the same as the rest.
const FORM_K := {"sword": 1.4, "feather": 1.15, "bubble": 1.2, "rune": 1.3, "firefly": 1.2}

var _items: Array = []   # [node, phase 0..1, radius, height, speed, size, index, count, tether]
var _motes: Array = []   # [mote, item, j]
var _roll_flip := false   # (flip: end over end, as an hourglass turns, and not round)
var _move := 0
var _spin := 0.0
var _tilt := 0.0
var _rock := 0.0
var _sway := 0.38   # (a painted charm sways less: edge-on it is a sliver)
var _halo_back := HALO_BACK
var _breathe := 0.0   # (re-score 2: Voidweave's tears open and close, each in its turn)
var _lean := 0.0   # (RUN_LEAN in a run)
var _t := 0.0
var _flap: Array = []   # [wing, side] (fireflies' wings)
var _blink: Array = []  # [tail, phase] (fireflies' tails)
var _bolts: Array = []  # [bolt, phase] (the storm clouds' bolts)
var _twinkle: Array = []   # [light, phase] (re-score 2 fix 5: fireflies, blinking right out)
var _lights := false   # (fireflies: lights only, which fade in front of the hero on the stand, not sink to the belt)
var _pops := {}   # (re-score 2 fix 5: item -> 1..0, a bubble popping on a kill and blown again)
var _popper := false
var _pop_i := 0
# (re-score 2 fix 2) what the things answer to: react()
var _mats: Array = []   # (the painted ones' own materials: their flare)
var _ks := PackedFloat32Array()   # (each thing's size now, 0 = gone: its trail goes with it)
var _kick := 0.0   # a dash: out and back, bigger (1 -> 0)
var _flare := 0.0   # a kill, the special: a flash of their light (-> 0)
var _flared := 0.0   # (what the materials were last told)
var _turn := 1.0   # a kill, the special: one quick turn on their faces (0 -> 1)
var _shudder := 0.0   # a hit: a shiver (seconds left)
# (re-score 3 fix 2, all 8 critics: "kill and dash reactions barely show in the strips") a kill
# throws copies of the things out from the hero and makes them jump, a dash leaves a string of
# fading copies behind them
var _punch := 0.0   # a kill: the things at half again their size, settling (1 -> 0)
var _throw_ms := -100000
var _ghost_left := 0.0   # (a dash: seconds of copies still to leave)
var _ghost_t := 0.0
# (re-score 5, all 8 critics: "a kill beat per aura that reads at phone size; only the Gaoler's
# cage and the Lionheart's roar land") a kill sends one of the things at the foe that fell and
# it bursts there, big, in its own shape: _strike(), strike()
var _tex: Texture2D   # (the things' picture, if they are painted)
var _ink := Color.WHITE
var _ink2 := Color.WHITE
var _shade := 1.0
var _strike_i := 0
var _grade := 4   # (re-score 6: LookFx.grade(), 1-4: how much it may show)
## Re-score 6, the tier pass (all 8 critics: "a Mastery 8, a feat, a rare drop and a 1,500-coin
## buy look like the same tier"; "the same fly-and-burst kill on every aura"): by LookFx.grade,
## the run size of the things, and how big the burst at a fallen foe is (0 = none: they jump
## where they are, and the aura's prints fly instead).
const GRADE_RUN_K := [1.0, 0.85, 0.87, 0.94, 1.0]
const GRADE_STAMP_K := [1.0, 0.0, 0.0, 0.78, 1.0]
const STAGE_N := 3   # (on the pedestal too: at most this many, but a swarm's)
const HALO_N := 4   # (a wheel of them, the Archmage's runes)
const PUNCH_K := 0.3   # (re-score 4: at 0.5 with two copies each, "walls of stuff over the head")
const PUNCH_T := 0.45
const THROW_GAP_MS := 450
const THROW_T := 0.4
const GHOST_FOR := 0.15   # (three sets of copies)
const GHOST_DT := 0.065
const GHOST_T := 0.28
const COPY_MAX := 3   # (copies of at most this many things at once)
const STRIKE_T := 0.24   # (the flight to the foe)
const STRIKE_ARC := 0.8   # (m: how far over the straight line it flies, halfway)
const STRIKE_FAR := 11.0   # (m: a foe further off than this gets the old throw)
const STRIKE_UP := 1.05   # (m: the burst stands at the foe's chest)
const STAMP_S := 0.8   # (the burst: the picture about 1.6 m across, the Lionheart's roar's size)
const STAMP_T := 0.6
const STAMP_BITS := 6
const STAMP_REACH := 1.5   # (m: how far the small ones fly out)
## Pictures for the auras with no things of their own, burst on the foe a kill fells (by the
## aura's piece, else its motif). The rest throw their lights at it.
const KILL_PIC := {"pole_star": "star4", "war_banner": "axe", "grimoire": "grimoire",
		"storm": "bolt", "crowned_comet": "comet_star", "blades": "crescent", "shadow_crown": "spike",
		"comets": "comet_gold", "orrery": "planet", "souls": "ghost", "aurora": "polar_star",
		"wisp": "coldfire", "bonechain": "bone_link"}
# (re-score 2 fix 2) their trails: where each was, newest first, in the world
const TRAIL_N := 10
const TRAIL_DT := 0.05
const TRAIL_MAX := 2.2   # (m: a dash drew a streak across half the room)
static var _trail_m: StandardMaterial3D
var _im: ImmediateMesh
var _trail: MeshInstance3D
var _trail_head := Color.WHITE
var _trail_tail := Color.WHITE
var _hist: Array = []
var _hist_t := 0.0


## The charm (or the motif's own things) of `aura`, if it has one.
static func spec(aura: Dictionary) -> Dictionary:
	if aura.has("charm"):
		return aura.charm
	return MOTIF_THINGS.get(str(aura.get("motif", "")), {})


static func has_things(aura: Dictionary) -> bool:
	return not spec(aura).is_empty()


## The aura's things, `scale` times their size (a look's card stands them bigger), or null.
## `run`: sized for the fight camera (RUN_*), whatever `scale`.
static func make(aura: Dictionary, scale := 1.0, run := false) -> AuraThings:
	var c := spec(aura)
	if c.is_empty():
		return null
	var ink: Color = aura.get("ink", Color.WHITE)
	var ink2: Color = aura.get("ink2", aura.get("spark", ink))
	var t := AuraThings.new()
	t.name = "AuraThings"
	t._grade = LookFx.grade(aura)
	t._build(c, ink, ink2, scale, run)
	return t


func _build(c: Dictionary, ink: Color, ink2: Color, scale: float, run := false) -> void:
	var form := str(c.get("form", "star4"))
	_ink = ink
	_ink2 = ink2
	_tex = pic(c)
	if _tex != null:
		_shade = float(PIC_SHADE.get(_tex.resource_path.get_file().get_basename(), 1.0)) if run else 1.0
	if run and c.has("run_form"):   # (re-score 3: fireflies in a fight are bugs with lit tails, not lone dots of light)
		form = str(c.run_form)
	_move = maxi(0, MOVES.find(str(c.get("move", "orbit"))))
	_halo_back = HALO_BACK + float(c.get("back", 0.0))   # (Dec 14 fix 4: the Blood Moon stands further back, off the hat)
	_spin = float(c.get("spin", 0.0))
	_tilt = float(c.get("tilt", 0.0))
	_rock = float(c.get("rock", 0.0))
	_breathe = float(c.get("breathe", 0.0))
	var n := int(c.get("n", 5))
	var radius := float(c.get("r", 0.85)) * sqrt(scale)
	var height := float(c.get("h", 1.0))
	var speed := float(c.get("v", 1.0))
	var size := float(c.get("s", 0.3)) * scale * SIZE_K
	var swarm := form in ["bubble", "glow", "firefly"]
	if not swarm:
		n = mini(n, HALO_N if str(c.get("move", "")) == "halo" else STAGE_N)
	var gk: float = GRADE_RUN_K[clampi(_grade, 0, 4)]
	if run:
		_lean = RUN_LEAN
		var mv := str(c.get("move", "orbit"))
		if mv == "halo":
			size = float(c.get("s", 0.3)) * SIZE_K * 1.15 * (gk if n > 1 else 1.0)
			radius = float(c.get("r", 0.85)) * 1.3
			height += float(c.get("run_lift", RUN_LIFT))
			_halo_back = HALO_BACK + 0.25 + float(c.get("back", 0.0))
			if n == 1:
				# (re-score 2 fix 3: "the sun is a sticker parked on the helmet, an orange pom-pom
				# on the hat": up and back, its middle well over the head on the screen, smaller)
				# (re-score 3: the Sunguard's sun at 0.75 was "a small sun sticker, a buff icon":
				# its own size and height, run_k and run_screen; the moons kept theirs)
				size = float(c.get("s", 0.3)) * SIZE_K * float(c.get("run_k", 0.75))
				_halo_back = HALO_RUN_BACK + 0.5 * float(c.get("back", 0.0))
				height = (float(c.get("run_screen", HALO_SCREEN)) - SCREEN_UP.y * _halo_back) / SCREEN_UP.x
		elif mv == "circlet":
			# (wider than the head and a little higher, the things not much bigger: seen from
			# above, a ring of big ones covered the hero's whole head)
			size = float(c.get("s", 0.3)) * SIZE_K * 1.55
			radius = float(c.get("r", 0.45)) * 1.6
			height += 0.35
		elif mv == "trail":
			n = mini(n, int(RUN_N.get(mv, 3)))
			size = clampf(float(c.get("s", 0.3)) * SIZE_K * RUN_K, RUN_SIZE.x, RUN_SIZE.y) * gk
			radius = float(c.get("r", 0.6)) * 1.3
			height += 0.2
			_halo_back = HALO_BACK + 0.3
		else:
			n = mini(n, int(c.get("run_n", RUN_N.get(mv, 4))))
			size = clampf(float(c.get("s", 0.3)) * SIZE_K * RUN_K, RUN_SIZE.x, RUN_SIZE.y)
			if c.has("run_s"):   # (fireflies: many and tiny)
				size = float(c.run_s)
			radius = maxf(float(c.get("r", 0.85)) * 1.1, RUN_R) + (size - RUN_SIZE.x)
			size *= gk
	if pic(c) != null:
		_sway = 0.12
	_roll_flip = str(c.get("turn", "")) == "roll"
	_popper = form == "bubble"
	var lights := form == "glow"
	_lights = lights
	var even := _move in [6, 7, 8, 11]   # (formations: evenly placed, no jitter)
	for i in n:
		var holder := Node3D.new()
		add_child(holder)
		var tex := pic(c)
		if tex == null and not lights:
			# (fix 2) a soft glow of the aura's colour behind each built thing, so it is a light
			# and not a sticker (a painted one glows in its own shape: PIC_CODE)
			var glow := MeshInstance3D.new()
			glow.mesh = _soft_quad()
			glow.material_override = _soft_mat(Color(_bright(ink), 0.42 if not run else 0.28))
			glow.scale = Vector3.ONE * size * (2.3 if not run else 1.6)   # (re-score 3: at the bigger size a white glow made swords into "white clouds")
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(glow)
		var thing := _pic_thing(tex, ink, fmod(i * 0.618 + 0.11, 1.0)) if tex != null else _thing(form, ink, ink2)
		if tex != null:
			_mats.append((thing.get_node("Pic") as MeshInstance3D).material_override)
			if run:
				(_mats[-1] as ShaderMaterial).set_shader_parameter("backing", 0.7)
				(_mats[-1] as ShaderMaterial).set_shader_parameter("shade", float(PIC_SHADE.get(tex.resource_path.get_file().get_basename(), 1.0)))
		thing.scale = Vector3.ONE * size * (1.0 if tex != null else float(FORM_K.get(form, 1.0)))
		holder.add_child(thing)
		var jitter := 0.5 if even else fmod(i * 0.618, 1.0)
		var tether: MeshInstance3D = null
		if _move == 11:
			tether = MeshInstance3D.new()
			var rod := CylinderMesh.new()
			rod.top_radius = 0.016 if not run else 0.03
			rod.bottom_radius = rod.top_radius
			rod.height = 1.0
			rod.radial_segments = 5
			tether.mesh = rod
			tether.material_override = _solid(Color(0.66, 0.62, 0.52), 0.05, 0.75, 0.35)   # (light steel: a dark rod vanished on the floor)
			tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tether)
		_items.append([holder, float(i) / n, radius * (0.92 + 0.16 * jitter),
				height * ((1.0 if even else 0.94) + (0.0 if even else 0.12 * fmod(i * 0.37, 1.0))), speed * (0.9 + 0.2 * jitter), size, i, n, tether])
		# (fix 2) three little motes trailing each thing (circling the things that stand)
		var mote_mat := _soft_mat(Color(_bright(ink2).lerp(Color.WHITE, 0.35), 0.9))
		for j in (0 if lights else 3):
			var mo := MeshInstance3D.new()
			mo.mesh = _soft_quad()
			mo.material_override = mote_mat
			mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mo)
			_motes.append([mo, _items.size() - 1, j])
	_ks.resize(_items.size())
	_ks.fill(1.0)
	# (re-score 2 fix 2) a short ribbon of light behind each thing as it goes (and as the hero runs)
	_im = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.name = "Trail"
	_trail.mesh = _im
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.extra_cull_margin = 8.0
	_trail.material_override = _trail_mat()
	add_child(_trail)
	_trail_head = _bright(ink).srgb_to_linear()
	_trail_tail = _bright(ink2).srgb_to_linear()
	_hist.resize(_items.size())
	for i in _items.size():
		_hist[i] = PackedVector3Array()
	_t = 0.37
	_place(0.0)


## Turned to the camera now (a still picture taken in the frame it was made in: LookShots).
func pose_now() -> void:
	_place(0.0)


func _process(delta: float) -> void:
	_t += delta
	_kick = move_toward(_kick, 0.0, delta * 2.2)
	_flare = move_toward(_flare, 0.0, delta * 2.4)
	_turn = minf(1.0, _turn + delta / 0.5)
	_shudder = maxf(0.0, _shudder - delta)
	_punch = move_toward(_punch, 0.0, delta / PUNCH_T)
	if _ghost_left > 0.0:
		_ghost_left -= delta
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = GHOST_DT
			_ghosts()
	for i in _pops.keys():
		_pops[i] = float(_pops[i]) - delta / 1.3
		if float(_pops[i]) <= 0.0:
			_pops.erase(i)
	_place(delta)
	if absf(_flare - _flared) > 0.01 or (_flare == 0.0 and _flared != 0.0):
		_flared = _flare
		for m: ShaderMaterial in _mats:
			m.set_shader_parameter("flare", _flare)
	if _im != null and is_visible_in_tree():
		_update_trail(delta)


## The ribbons' material: their vertex colours (already linear), soft across their width.
static func _trail_mat() -> StandardMaterial3D:
	if _trail_m == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.5, Color(1, 1, 1, 1))
		g.add_point(0.3, Color(1, 1, 1, 0.55))
		g.add_point(0.7, Color(1, 1, 1, 0.55))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0.0, 0.0)
		gt.fill_to = Vector2(0.0, 1.0)
		gt.width = 4
		gt.height = 32
		_trail_m = StandardMaterial3D.new()
		_trail_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_trail_m.vertex_color_use_as_albedo = true
		_trail_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_trail_m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_trail_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_trail_m.albedo_texture = gt
		_trail_m.render_priority = -1
	return _trail_m


## (re-score 2 fix 2: "make it react to dash, hit and kill") What the hero just did:
## "dash" (they swing out and back, bigger), "kill" (a flash, one quick turn), "special"
## (both, more), "hit" (a shiver).
## `foe`: where the foe a kill felled stands (its feet), INF when unknown. True if one of the
## things flew at it (the caller then throws nothing of its own).
func react(kind: String, foe := Vector3.INF) -> bool:
	var struck := false
	match kind:
		"dash":
			_kick = 1.0
			_flare = maxf(_flare, 0.45)
			_ghost_left = GHOST_FOR if _grade >= 3 else 0.04   # (re-score 6: one set of copies below Mastery 15, "5-7 icons over the head")
			_ghost_t = 0.0
		"kill":
			_flare = 1.0
			_punch = 1.0
			# (re-score 6: the low tiers jump where they are, and their prints fly; only from
			# Mastery 15 up does one of them strike the foe)
			if GRADE_STAMP_K[clampi(_grade, 0, 4)] > 0.0:
				struck = _strike(foe)
				if not struck:
					_throw()
			if _turn > 0.6:
				_turn = 0.0
			if _popper and not _items.is_empty():
				var i := _pop_i % _items.size()
				_pop_i += 1
				if not _pops.has(i):
					_pops[i] = 1.0
					_splash(i)
		"special":
			_kick = 1.0
			_flare = 1.6
			_turn = 0.0
			_punch = 1.0
			_throw()
		"hit":
			_shudder = 0.32
	return struck


## A bubble's pop: a few drops of its skin flying out from where it was, fading.
func _splash(i: int) -> void:
	var nd: Node3D = _items[i][0]
	if not is_instance_valid(nd) or not nd.is_inside_tree():
		return
	var at := nd.global_position
	var sz: float = _items[i][5]
	var m := _soft_mat(Color(0.9, 0.97, 1.0, 0.9))
	for j in 7:
		var d := MeshInstance3D.new()
		d.mesh = _soft_quad()
		d.material_override = m
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.top_level = true
		add_child(d)
		d.global_position = at
		d.scale = Vector3.ONE * sz * 0.32
		var a := TAU * j / 7.0 + 0.4
		var to := at + Vector3(cos(a), 0.55 * sin(a * 2.0) + 0.2, sin(a)) * sz * 1.6
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "global_position", to, 0.32).set_ease(Tween.EASE_OUT)
		tw.tween_property(d, "scale", Vector3.ONE * 0.001, 0.32).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(d.queue_free)


## (re-score 3 fix 2) A copy of thing `i` as it is now, standing in the world (it stays where
## it was as the hero moves on), with its own fade if it is painted. Null if the thing is not
## showing.
func _copy(i: int) -> Node3D:
	var nd: Node3D = _items[i][0]
	if not is_instance_valid(nd) or not nd.is_visible_in_tree() or (i < _ks.size() and _ks[i] < 0.25):
		return null
	var c := nd.duplicate(0) as Node3D
	c.top_level = true
	for g in c.get_children():   # (re-score 4: the copies' glows stacked into a white fog over the hero)
		if g is MeshInstance3D and (g as MeshInstance3D).mesh == _soft_quad():
			c.remove_child(g)
			g.free()
	add_child(c)
	c.global_transform = nd.global_transform
	var pic_mi := c.find_child("Pic", true, false) as MeshInstance3D
	if pic_mi != null and pic_mi.material_override is ShaderMaterial:
		var m := (pic_mi.material_override as ShaderMaterial).duplicate() as ShaderMaterial
		m.set_shader_parameter("glow", 0.15)
		m.set_shader_parameter("flare", 0.0)
		pic_mi.material_override = m
		c.set_meta("pic_mat", m)
	return c


## The things showing now, at most COPY_MAX of them.
func _showing() -> Array:
	var out := []
	for i in _items.size():
		if out.size() >= COPY_MAX:
			break
		var nd: Node3D = _items[i][0]
		if is_instance_valid(nd) and nd.is_visible_in_tree() and (i >= _ks.size() or _ks[i] >= 0.25):
			out.append(i)
	return out


## A copy's fade, from `a` to nothing over `t` seconds (painted ones fade, built ones only shrink).
static func _fade_out(c: Node3D, tw: Tween, a: float, t: float) -> void:
	if c.has_meta("pic_mat"):
		var m := c.get_meta("pic_mat") as ShaderMaterial
		m.set_shader_parameter("fade", a)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), a, 0.0, t).set_ease(Tween.EASE_IN)


## A kill: two copies of each thing fly out from the hero, shrinking and fading (at most one
## throw every THROW_GAP_MS: a crowd dying at once throws once).
func _throw() -> void:
	var now := Time.get_ticks_msec()
	if now - _throw_ms < THROW_GAP_MS or not is_visible_in_tree():
		return
	_throw_ms = now
	var mid := global_position
	for i in _showing():
		for j in 1:   # (re-score 4: one copy each, small and fading fast, out and away from the head)
			var c := _copy(i)
			if c == null:
				break
			var at := c.global_position
			var d := Vector3(at.x - mid.x, 0.0, at.z - mid.z)
			if d.length() < 0.05:
				d = Vector3(cos(i * 2.4), 0.0, sin(i * 2.4))
			d = d.normalized()
			var to := at + d * 1.4 + Vector3(0.0, -0.2, 0.0)
			var s0 := c.scale * 0.62
			c.scale = s0
			var tw := c.create_tween().set_parallel(true)
			tw.tween_property(c, "global_position", to, THROW_T).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(c, "scale", s0 * 0.12, THROW_T).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_fade_out(c, tw, 0.8, THROW_T)
			tw.chain().tween_callback(c.queue_free)


## A dash: a copy of each thing left where it is, shrinking and fading (called every GHOST_DT
## while the dash lasts, so they lie in a string along the way the hero went).
func _ghosts() -> void:
	if not is_visible_in_tree():
		return
	for i in _showing():
		var c := _copy(i)
		if c == null:
			continue
		var s0 := c.scale * 0.6   # (smaller and paler than the thing: a wall of full copies crowded the hero)
		c.scale = s0
		var tw := c.create_tween().set_parallel(true)
		tw.tween_property(c, "scale", s0 * 0.3, GHOST_T).set_ease(Tween.EASE_IN)
		_fade_out(c, tw, 0.45, GHOST_T)
		tw.chain().tween_callback(c.queue_free)


## react() on the things `root` wears (a hero, the shop window's fighter), if any.
static func react_in(root: Node, kind: String, foe := Vector3.INF) -> bool:
	if root == null:
		return false
	var struck := false
	var things := false
	for n in root.get_children():
		if n.get_node_or_null("AuraThings") != null:
			things = true
	for n in root.get_children():   # (the hero's AuraMotif; the shop window's is unnamed)
		var th := n.get_node_or_null("AuraThings") as AuraThings
		if th != null:
			struck = th.react(kind, foe) or struck
		elif n is Node3D and n.has_meta("aura_ink"):   # (re-score 3 fix 2: LookFx.aura_fx's root)
			struck = _pop_in(n as Node3D, kind, things, foe) or struck
		# (re-score 2 fix 5) a Golden Soul flies into the hero on a kill; the Phantom leaves
		# ghosts of the hero where a dash began
		if kind == "kill":
			var sh := n.get_node_or_null("SkullHalo") as LookFx.SkullHalo
			if sh != null:
				sh.gulp()
		elif kind == "dash" and n.get_node_or_null("SoulRise") != null:
			for c in root.get_children():
				if c is CharacterVisual:
					LookFx.phantom_echo(c)
					break
	return struck


## (re-score 3 fix 2) The aura's light round the hero (LookFx.aura_fx), for every aura: on a
## kill or the special its piece, if it wears one, jumps and settles. An aura with no things of
## its own (a top prize's piece, the souls, the globe, the moons' light) also flings a burst of
## its colours' lights out round the hero on a kill, and leaves a dotted streak of them behind
## its piece on a dash (`things`: the hero's things already do both, as copies of themselves).
## (re-score 5) On a kill with the foe known, an aura with no things of its own (and no kill of
## its own: the Gaoler's cell, the Lionheart's roar, the Worldbreaker's rocks, the Crypt King's
## soul flames, the globe's shake) strikes the foe from its piece instead: its KILL_PIC, or its
## lights. True if it did.
static func _pop_in(fx: Node3D, kind: String, things: bool, foe := Vector3.INF) -> bool:
	if not fx.is_visible_in_tree():
		return false
	var ink: Color = fx.get_meta("aura_ink")
	var ink2: Color = fx.get_meta("aura_ink2", ink)
	match kind:
		"kill", "special":
			for c in fx.get_children():
				if c is Node3D and c.has_meta("punch"):
					_punch_piece(c as Node3D)
			if things:
				return false
			var gk: float = GRADE_STAMP_K[clampi(int(fx.get_meta("aura_grade", 4)), 0, 4)]
			if gk <= 0.0:
				# (re-score 6: a low tier's piece jumps, and that is all; but the storm cloud's
				# lightning on a kill is the Stormcaller's whole kill: re-score 7, "no lightning
				# in any frame", -1.6 when the tier pass took it away)
				if fx.find_child("PieceStorm", true, false) == null:
					return false
				gk = GRADE_STAMP_K[3]
			if kind == "kill" and foe != Vector3.INF and not _own_kill(fx):
				if _strike_from(fx, ink, ink2, foe, gk):
					return true
			if fx.get_meta("aura_top", false):   # (re-score 4: the top prizes burst already; with the lights too the Gaoler's hero was lost)
				return false
			var now := Time.get_ticks_msec()
			if now - int(fx.get_meta("pop_ms", -100000)) < THROW_GAP_MS:
				return false
			fx.set_meta("pop_ms", now)
			_lights_burst(fx, ink, ink2, kind == "special")
		"dash":
			# (the Phantom's ghost of the hero and the globe's flurry are their dash already)
			if things or fx.get_node_or_null("SoulRise") != null or fx.get_node_or_null("SnowGlobe") != null:
				return false
			var tw := fx.create_tween()
			for s in 5:
				tw.tween_callback(func() -> void: _streak(fx, ink, ink2, s))
				tw.tween_interval(GHOST_DT)
	return false


## A second bolt from the storm cloud at `foe` as its picture lands there (the first one lasts
## a fifth of a second: re-score 7, "no lightning in any frame").
static func _zap_again(cloud: Node3D, foe: Vector3) -> void:
	if is_instance_valid(cloud) and cloud.is_inside_tree():
		Fx.zap(cloud.global_position, foe + Vector3(0.0, 0.08, 0.0), Color(1.0, 1.0, 0.85), Color(1.0, 0.78, 0.15, 0.9))


## Whether the aura under `fx` answers a kill its own way (PrizePiece.react_in, Hero._aura_shake).
static func _own_kill(fx: Node3D) -> bool:
	for nm in ["PrizeStones", "PrizeMane", "PrizeKeys", "PrizeCryptKing", "SnowGlobe"]:
		if fx.find_child(nm, true, false) != null:
			return true
	return false


## KILL_PIC's picture for `aura`, or "".
static func kill_pic(aura: Dictionary) -> String:
	var k := str(aura.get("piece", ""))
	if not KILL_PIC.has(k):
		k = str(aura.get("motif", ""))
	return str(KILL_PIC.get(k, ""))


## An aura with no things strikes the foe that fell (`foe`, its feet) from its piece (or the
## hero's head): its KILL_PIC flies at it and bursts, or its lights do. The storm cloud's
## lightning strikes it too. False if the foe is too far off.
static func _strike_from(fx: Node3D, ink: Color, ink2: Color, foe: Vector3, k := 1.0) -> bool:
	var me := fx.global_position
	if Vector2(foe.x - me.x, foe.z - me.z).length() > STRIKE_FAR:
		return false
	var now := Time.get_ticks_msec()
	if now - int(fx.get_meta("pop_ms", -100000)) < THROW_GAP_MS:
		return true   # (a crowd dying at once is struck once)
	fx.set_meta("pop_ms", now)
	var from := me + Vector3(0.0, 1.7, 0.0)
	for c in fx.get_children():
		if c is Node3D and c.has_meta("punch") and (c as Node3D).is_visible_in_tree():
			from = (c as Node3D).global_position
			break
	var to := foe + Vector3(0.0, STRIKE_UP, 0.0)
	var cloud := fx.find_child("PieceStorm", true, false) as Node3D
	if cloud != null:
		Fx.zap(cloud.global_position, foe + Vector3(0.0, 0.08, 0.0), Color(1.0, 1.0, 0.85), Color(1.0, 0.78, 0.15, 0.9))
		var again := fx.create_tween()
		again.tween_interval(STRIKE_T)
		again.tween_callback(_zap_again.bind(cloud, foe))
	var kp := str(fx.get_meta("kill_pic", ""))
	var tex := pic({"pic": kp}) if kp != "" else null
	if tex != null:
		strike(fx, tex, ink, ink2, from, to, 0.42, 1.0, k)
	else:
		_lights_strike(fx, ink, ink2, from, to)
	return true


## A kill: the next of the things showing flies at the foe that fell (`foe`, its feet) and
## bursts there (at most one every THROW_GAP_MS: a crowd dying at once is struck once). False
## if the foe is unknown or too far off (the old throw then).
func _strike(foe: Vector3) -> bool:
	if foe == Vector3.INF or not is_visible_in_tree():
		return false
	var me := global_position
	if Vector2(foe.x - me.x, foe.z - me.z).length() > STRIKE_FAR:
		return false
	var show := _showing()
	if show.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now - _throw_ms < THROW_GAP_MS:
		return true
	_throw_ms = now
	var i: int = show[_strike_i % show.size()]
	_strike_i += 1
	var nd: Node3D = _items[i][0]
	var size: float = _items[i][5]
	var to := foe + Vector3(0.0, STRIKE_UP, 0.0)
	if _tex != null:
		strike(self, _tex, _ink, _ink2, nd.global_position, to, size, _shade, GRADE_STAMP_K[clampi(_grade, 0, 4)])
		return true
	var c := _copy(i)   # (a built thing: a bubble, a firefly)
	if c == null:
		return false
	var b := _facing(self)
	var host := self
	var ink := _ink
	_fly(c, c.global_position, to, func() -> void: _pop_at(host, c, to, ink, b))
	return true


## Turned as the camera is: a picture with this basis faces it squarely.
static func _facing(n: Node3D) -> Basis:
	var vp := n.get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	return cam.global_transform.basis.orthonormalized() if cam != null else Basis.IDENTITY


## A painted thing `size` big at `at`, facing as `b`, standing in the world under `host`.
static func _stamp_pic(host: Node3D, tex: Texture2D, ink: Color, shade: float, b: Basis, at: Vector3, size: float) -> Node3D:
	var t := _pic_thing(tex, ink, randf())
	var m := (t.get_node("Pic") as MeshInstance3D).material_override as ShaderMaterial
	m.set_shader_parameter("backing", 0.45)   # (at 0.7 an open picture, the swirl, burst as a black hole)
	m.set_shader_parameter("shade", shade)
	t.set_meta("pic_mat", m)
	t.top_level = true
	host.add_child(t)
	t.global_transform = Transform3D(b.scaled(Vector3.ONE * size), at)
	return t


## One of an aura's things (its picture `tex`, `size` big, in `ink`'s light) flying from `from`
## to `to` (a fallen foe's chest) and bursting there, under `host` but standing in the world:
## AuraThings for its things, LookFx.aura_fx's root for an aura with none (KILL_PIC).
static func strike(host: Node3D, tex: Texture2D, ink: Color, ink2: Color, from: Vector3, to: Vector3, size: float, shade := 1.0, k := 1.0) -> void:
	var b := _facing(host)
	var t := _stamp_pic(host, tex, ink, shade, b, from, size)
	_fly(t, from, to, func() -> void: _burst(host, t, tex, ink, ink2, to, shade, b, k))


## `n` flying from `from` to `to` in STRIKE_T, arcing over and turning once in the face of the
## camera, faster as it goes (it hits), then `done`.
static func _fly(n: Node3D, from: Vector3, to: Vector3, done: Callable) -> void:
	var b0 := n.global_transform.basis
	var ax := b0.z.normalized()
	var step := func(k: float) -> void:
		if is_instance_valid(n):
			n.global_transform = Transform3D(b0.rotated(ax, -TAU * k), from.lerp(to, k) + Vector3.UP * STRIKE_ARC * sin(k * PI))
	var tw := n.create_tween()
	tw.tween_method(step, 0.0, 1.0, STRIKE_T).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(done)


## The burst where the foe fell: the thing itself, STAMP_S big, popping past that and settling,
## flaring white-hot, then rising a little as it fades; a flash of its light behind it; and
## STAMP_BITS small ones flung out round it across the screen (never a ring on the floor: that
## is an enemy's warning), turning, shrinking and fading.
static func _burst(host: Node3D, t: Node3D, tex: Texture2D, ink: Color, ink2: Color, at: Vector3, shade: float, b: Basis, k := 1.0) -> void:
	if not is_instance_valid(host) or not is_instance_valid(t) or not host.is_inside_tree():
		return
	var ss := STAMP_S * k   # (re-score 6: smaller below the top tier)
	var m := t.get_meta("pic_mat") as ShaderMaterial
	t.global_transform = Transform3D(b.scaled(Vector3.ONE * ss * 0.75), at)
	m.set_shader_parameter("glow", 0.85)
	var tw := t.create_tween()
	tw.tween_property(t, "scale", Vector3.ONE * ss * 1.2, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(t, "scale", Vector3.ONE * ss, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(STAMP_T * 0.3)
	tw.set_parallel(true)
	var fade := STAMP_T - (0.21 + STAMP_T * 0.3) + 0.15
	tw.chain().tween_property(t, "global_position", at + Vector3.UP * 0.35, fade).set_ease(Tween.EASE_IN)
	tw.tween_property(t, "scale", Vector3.ONE * ss * 1.1, fade)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, fade).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(t.queue_free)
	var fl := t.create_tween()
	fl.tween_method(func(v: float) -> void: m.set_shader_parameter("flare", v), 1.8, 0.0, 0.45).set_ease(Tween.EASE_OUT)
	# a flash of its light behind it
	var flash := _light(host, ink, at - b.z * 0.12, 1.9 * k)
	var ftw := flash.create_tween()
	ftw.tween_property(flash, "scale", Vector3.ONE * 0.05, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ftw.tween_callback(flash.queue_free)
	# the small ones, flung out across the screen
	var a0 := randf() * TAU
	for j in STAMP_BITS:
		var a := a0 + TAU * j / STAMP_BITS
		var d := b.x * cos(a) + b.y * sin(a)
		var bit := _stamp_pic(host, tex, ink if j % 2 == 0 else ink2, shade, b, at + d * 0.5, ss * 0.32)
		var bm := bit.get_meta("pic_mat") as ShaderMaterial
		bm.set_shader_parameter("flare", 0.8)
		var b0 := bit.global_transform.basis
		var to := at + d * STAMP_REACH * k * (0.85 + 0.3 * fmod(j * 0.618, 1.0)) - Vector3.UP * 0.15
		var start := at + d * 0.5
		var turn := (1.0 if j % 2 == 0 else -1.0) * PI
		var step := func(k: float) -> void:
			if is_instance_valid(bit):
				bit.global_transform = Transform3D(b0.rotated(b.z, turn * k).scaled(Vector3.ONE * (1.0 - 0.7 * k)), start.lerp(to, 1.0 - (1.0 - k) * (1.0 - k)))
		var btw := bit.create_tween().set_parallel(true)
		btw.tween_method(step, 0.0, 1.0, 0.5)
		btw.tween_method(func(v: float) -> void: bm.set_shader_parameter("fade", v), 1.0, 0.0, 0.5).set_ease(Tween.EASE_IN)
		btw.chain().tween_callback(bit.queue_free)


## A built thing (a bubble, a firefly) at the foe: it swells and pops, its light flashing, and
## eight drops of it fly out across the screen.
static func _pop_at(host: Node3D, c: Node3D, at: Vector3, ink: Color, b: Basis) -> void:
	if not is_instance_valid(host) or not is_instance_valid(c) or not host.is_inside_tree():
		return
	var s0 := c.scale
	var tw := c.create_tween()
	tw.tween_property(c, "scale", s0 * 2.2, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", s0 * 0.02, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(c.queue_free)
	_star_burst(host, ink, ink, at, b, 8)


## A burst of an aura's lights at `at`: a flash, and `n` of them flying out across the screen.
static func _star_burst(fx: Node3D, ink: Color, ink2: Color, at: Vector3, b: Basis, n := 10) -> void:
	var flash := _light(fx, ink, at - b.z * 0.12, 1.7)
	var ftw := flash.create_tween()
	ftw.tween_property(flash, "scale", Vector3.ONE * 0.05, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ftw.tween_callback(flash.queue_free)
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + TAU * i / n
		var d := b.x * cos(a) + b.y * sin(a)
		var l := _light(fx, ink if i % 2 == 0 else ink2, at + d * 0.2, 0.5 if i % 2 == 0 else 0.38)
		var tw := l.create_tween().set_parallel(true)
		tw.tween_property(l, "global_position", at + d * STAMP_REACH * (0.8 + 0.35 * fmod(i * 0.618, 1.0)), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "scale", Vector3.ONE * 0.02, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(l.queue_free)


## An aura with no picture for its kill: three of its lights fly at the foe one after another
## and the first bursts there into its lights (_star_burst).
static func _lights_strike(fx: Node3D, ink: Color, ink2: Color, from: Vector3, to: Vector3) -> void:
	var b := _facing(fx)
	for j in 3:
		var l := _light(fx, ink if j != 1 else ink2, from, 0.62 - 0.12 * j)
		var lead := j == 0
		var land := func() -> void: _light_land(fx, l, lead, ink, ink2, to, b)
		var go := func() -> void: _fly(l, from, to, land)
		if lead:
			go.call()
		else:
			l.visible = false
			var tw := l.create_tween()
			tw.tween_interval(0.05 * j)
			tw.tween_callback(l.show)
			tw.tween_callback(go)


static func _light_land(fx: Node3D, l: Node3D, lead: bool, ink: Color, ink2: Color, at: Vector3, b: Basis) -> void:
	if is_instance_valid(l):
		l.queue_free()
	if lead and is_instance_valid(fx) and fx.is_inside_tree():
		_star_burst(fx, ink, ink2, at, b)


## A piece's jump: 40% bigger at once, settling back with a little bounce.
static func _punch_piece(p: Node3D) -> void:
	if not p.has_meta("base_scale"):
		p.set_meta("base_scale", p.scale)
	var base: Vector3 = p.get_meta("base_scale")
	var old: Variant = p.get_meta("punch_tw") if p.has_meta("punch_tw") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	p.scale = base * 1.4
	var tw := p.create_tween()
	tw.tween_property(p, "scale", base, PUNCH_T).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	p.set_meta("punch_tw", tw)


## One light of the aura's (a soft dot in its colour), standing in the world under `fx`.
static func _light(fx: Node3D, col: Color, at: Vector3, size: float) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.mesh = _soft_quad()
	d.material_override = _soft_mat(Color(_bright(col), 1.0))
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.top_level = true
	fx.add_child(d)
	d.global_position = at
	d.scale = Vector3.ONE * size
	# (a white-hot middle: a soft dot alone melted into the warm floors and read as nothing)
	var core := MeshInstance3D.new()
	core.mesh = _soft_quad()
	core.material_override = _soft_mat(Color(_bright(col).lerp(Color.WHITE, 0.7), 1.0))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.scale = Vector3.ONE * 0.55
	d.add_child(core)
	return d


## A kill: ten lights of the aura's two colours fly out from the hero's chest, shrinking.
## (Out across the air at chest height, never a ring on the floor: that is an enemy's warning.)
static func _lights_burst(fx: Node3D, ink: Color, ink2: Color, big: bool) -> void:
	var mid := fx.global_position + Vector3(0.0, 1.25, 0.0)
	var n := 10 if big else 8
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + TAU * i / n
		var d := Vector3(cos(a), 0.0, sin(a))
		var l := _light(fx, ink if i % 2 == 0 else ink2, mid + d * 0.5 + Vector3(0, 0.1 * sin(a * 3.0), 0), 0.44 if i % 2 == 0 else 0.34)
		var to := mid + d * (1.75 if big else 1.55) + Vector3(0.0, 0.25 + 0.2 * sin(a * 2.0 + 1.0), 0.0)
		var tw := l.create_tween().set_parallel(true)
		tw.tween_property(l, "global_position", to, THROW_T).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "scale", Vector3.ONE * 0.02, THROW_T).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(l.queue_free)


## A dash, every GHOST_DT: two lights left where the aura's piece is (or at the hero's chest),
## shrinking where they lie, so a dotted streak of them marks the way the hero went.
static func _streak(fx: Node3D, ink: Color, ink2: Color, step: int) -> void:
	if not is_instance_valid(fx) or not fx.is_visible_in_tree():
		return
	var at := fx.global_position + Vector3(0.0, 1.35, 0.0)
	for c in fx.get_children():
		if c is Node3D and c.has_meta("punch"):
			at = (c as Node3D).global_position
			break
	for j in 2:
		var off := Vector3(randf_range(-0.18, 0.18), randf_range(-0.12, 0.12), randf_range(-0.18, 0.18))
		var l := _light(fx, ink if (step + j) % 2 == 0 else ink2, at + off, 0.44 if j == 0 else 0.34)
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector3.ONE * 0.02, GHOST_T + 0.08).set_ease(Tween.EASE_IN)
		tw.tween_callback(l.queue_free)


## The ribbons: from each thing back along where it has been (TRAIL_DT apart), thinning and
## fading, drawn under the things. A thing standing still has none.
func _update_trail(delta: float) -> void:
	_hist_t += delta
	var push := _hist_t >= TRAIL_DT
	if push:
		_hist_t = 0.0
	var cam := get_viewport().get_camera_3d()
	var strips: Array = []
	for i in _items.size():
		var nd: Node3D = _items[i][0]
		var p := nd.global_position
		var h: PackedVector3Array = _hist[i]
		if h.size() < TRAIL_N or h[0].distance_squared_to(p) > 9.0:   # (new, or the hero moved rooms)
			h = PackedVector3Array()
			h.resize(TRAIL_N)
			h.fill(p)
		elif push:
			h.remove_at(TRAIL_N - 1)
			h.insert(0, p)
		_hist[i] = h
		if cam == null or _ks[i] < 0.08:
			continue
		var pts := PackedVector3Array([p])
		var ln := 0.0
		for j in range(1, TRAIL_N):
			var d := h[j].distance_to(pts[pts.size() - 1])
			if ln + d > TRAIL_MAX:
				break
			ln += d
			pts.append(h[j])
		var sz: float = _items[i][5]
		if pts.size() < 3 or ln < sz * 0.35:
			continue
		strips.append([pts, sz * 0.4 * minf(_ks[i], 1.2), minf(_ks[i], 1.0)])
	_im.clear_surfaces()
	if strips.is_empty():
		return
	var eye := cam.global_position
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for st in strips:
		var pts: PackedVector3Array = st[0]
		var w: float = st[1]
		var last := pts.size() - 1
		var ls := PackedVector3Array()
		var rs := PackedVector3Array()
		var cs: Array[Color] = []
		for j in pts.size():
			var d := pts[maxi(j - 1, 0)] - pts[mini(j + 1, last)]
			var u := float(j) / float(last)
			var side := d.cross(eye - pts[j])
			if side.length_squared() < 1e-10:
				side = Vector3.RIGHT
			side = side.normalized() * w * (1.0 - 0.85 * u)
			ls.append(pts[j] + side)
			rs.append(pts[j] - side)
			var col := _trail_head.lerp(_trail_tail, u)
			col.a = 0.78 * pow(1.0 - u, 1.2) * float(st[2])
			cs.append(col)
		for j in last:
			for v in [[ls[j], cs[j], 0.0], [rs[j], cs[j], 1.0], [ls[j + 1], cs[j + 1], 0.0],
					[rs[j], cs[j], 1.0], [rs[j + 1], cs[j + 1], 1.0], [ls[j + 1], cs[j + 1], 0.0]]:
				_im.surface_set_color(v[1])
				_im.surface_set_uv(Vector2(0.0, v[2]))
				_im.surface_add_vertex(v[0])
	_im.surface_end()


func _place(_delta: float) -> void:
	if is_inside_tree() and is_zero_approx(global_basis.determinant()):
		return   # (shrunk to nothing for a moment, as when its hero is swapped)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var to_cam := Vector2(0.0, 1.0)   # (along the floor, towards the camera, in our own frame)
	if cam != null:
		var c := global_transform.affine_inverse() * cam.global_position
		if Vector2(c.x, c.z).length() > 0.01:
			to_cam = Vector2(c.x, c.z).normalized()
	var tc := Vector3(to_cam.x, 0.0, to_cam.y)
	var poses := []
	var out := 4.0 * _kick * (1.0 - _kick)   # (0 -> 1 -> 0 as the kick dies away)
	var spun := TAU * smoothstep(0.0, 1.0, _turn) if _turn < 1.0 else 0.0
	var ii := 0
	for it in _items:
		var nd: Node3D = it[0]
		var ps := _pos(it, _t, tc)
		# (re-score 2 fix 2) a dash swings them out and back, a kill or the special flashes them
		# bigger, a hit shivers them
		if out > 0.0:
			var pa: Vector3 = ps[0]
			ps[0] = Vector3(pa.x * (1.0 + 0.4 * out), pa.y + 0.12 * out, pa.z * (1.0 + 0.4 * out))
		ps[1] = float(ps[1]) * (1.0 + 0.16 * out + 0.12 * minf(_flare, 1.0) + PUNCH_K * smoothstep(0.0, 1.0, _punch))
		ps[2] = float(ps[2]) + spun
		if _shudder > 0.0:
			var ph2: float = float(it[1]) * 37.0
			ps[0] = (ps[0] as Vector3) + Vector3(sin(_t * 71.0 + ph2), 0.5 * sin(_t * 59.0 + ph2 * 1.3), cos(_t * 67.0 + ph2)) * 0.07 * (_shudder / 0.32)
		poses.append(ps)
		var at: Vector3 = ps[0]
		var k: float = ps[1]
		if _pops.has(ii):
			var e := 1.0 - float(_pops[ii])
			k *= (1.0 + 4.0 * e) if e < 0.08 else (0.0 if e < 0.55 else smoothstep(0.55, 1.0, e))
			ps[1] = k
		if ii < _ks.size():
			_ks[ii] = k
		ii += 1
		nd.position = at
		# each turned to us (seen from the side they were thin slivers), turning on its own
		# face as the charm did (spin, tilt, rock) and swaying a little round, so its depth shows
		var ph: float = float(it[1]) * TAU
		var v: float = it[4]
		var yaw := 0.0
		var pitch := 0.0
		if cam != null:
			var to := cam.global_position - nd.global_position
			var up := to.y
			to.y = 0.0
			if to.length() > 0.01:
				yaw = atan2(to.x, to.z) - global_rotation.y
				pitch = atan2(up, to.length()) * _lean
		var roll := _tilt + _t * _spin * TAU * signf(v) + _rock * sin(_t * 2.0 + ph) + float(ps[2])
		yaw += float(ps[3])
		nd.basis = Basis(Vector3.UP, yaw + _sway * sin(_t * 1.3 + ph)) * Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001))
		if _breathe > 0.0:
			var o := clampf(0.5 + 0.8 * sin(_t * 1.1 + ph), 0.0, 1.0)
			nd.basis = nd.basis * Basis.from_scale(Vector3(1.0 - _breathe * (1.0 - o), 1.0, 1.0))
		var tether: MeshInstance3D = it[8]
		if tether != null:
			var top: Vector3 = ps[4]
			# (to the thing's top edge, not its middle: a rod to the middle drew across the lock's face like a crack)
			var d := at - top
			d -= d.normalized() * float(it[5]) * 0.42 * k
			var ln := d.length()
			if ln > 0.001:
				var y := d / ln
				var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
				tether.transform = Transform3D(Basis(x, d, x.cross(y)), top + d * 0.5)
				tether.visible = k > 0.05
	# the motes: trailing the things that travel, circling the ones that stand
	var right := Vector3.UP.cross(tc)
	for m in _motes:
		var mo: MeshInstance3D = m[0]
		var it: Array = _items[int(m[1])]
		var j: int = m[2]
		var ps: Array = poses[int(m[1])]
		var sz: float = it[5]
		var at: Vector3
		var k: float = ps[1]
		if _move in [0, 1, 2, 4, 10, 11]:
			var back := _pos(it, _t - 0.075 * (j + 1), tc)
			at = back[0]
			k = minf(k, float(back[1])) * (1.0 - 0.22 * j)
		else:
			var b := _t * 2.4 + j * TAU / 3.0 + float(it[1]) * TAU
			at = (ps[0] as Vector3) + (right * cos(b) + Vector3.UP * sin(b) * 0.8 - tc * 0.05) * sz * 1.25
			k *= 0.8 + 0.2 * sin(_t * 5.0 + j * 2.0)
		mo.position = at
		mo.scale = Vector3.ONE * sz * (0.34 - 0.06 * j) * maxf(k, 0.001)
	for w in _flap:
		(w[0] as Node3D).rotation.x = float(w[1]) * (0.5 + 0.55 * sin(_t * 38.0))
	for b in _blink:
		var on := 0.55 + 0.45 * sin(_t * 3.1 + float(b[1]) * 9.0)
		(b[0] as Node3D).scale = Vector3.ONE * (0.6 + 0.5 * on)
	for b in _bolts:
		(b[0] as Node3D).visible = fposmod(_t * 0.9 + float(b[1]), 1.0) < 0.16
	for b in _twinkle:   # (a firefly's light: on, and right out, each in its own time)
		var on := clampf(sin(_t * 2.3 + float(b[1]) * 17.0) * 1.6 - 0.4, 0.0, 1.0)
		(b[0] as Node3D).scale = Vector3.ONE * maxf(0.05 + 0.95 * on, 0.001)


## Where item `it` is at time `t`: [position, scale, extra roll, extra yaw, (swing) its chain's top].
## `tc`: towards the camera along the floor, in our own frame.
func _pos(it: Array, t: float, tc: Vector3) -> Array:
	var ph: float = float(it[1]) * TAU
	var r: float = it[2]
	var h: float = it[3]
	var v: float = it[4]
	var i: int = it[6]
	var n: int = it[7]
	var u := 0.0 if n <= 1 else float(i) / float(n - 1) * 2.0 - 1.0   # (-1 .. 1 across a formation)
	var right := Vector3.UP.cross(tc)
	var behind := atan2(-tc.z, -tc.x)   # (the angle round the hero that is straight behind them)
	var at := Vector3.ZERO
	var k := 1.0
	var roll := 0.0
	var yaw := 0.0
	var top := Vector3.ZERO
	match _move:
		1:   # fall: from up high to the floor, a little further round each time
			var tt := t * absf(v) * 0.5 + float(it[1]) * 1.7
			var life := fposmod(tt, 1.0)
			var a := ph + 0.9 * floorf(tt)
			at = Vector3(cos(a) * r, 0.05 + h * (1.0 - life * life), sin(a) * r)
			k = smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.82, 1.0, life))
		2:   # rise: spiralling up off the floor
			var life := fposmod(t * absf(v) * 0.35 + float(it[1]), 1.0)
			var a := ph + life * 3.0 * signf(v)
			var rr := r * (1.0 + 0.25 * life)
			at = Vector3(cos(a) * rr, 0.1 + h * life, sin(a) * rr)
			k = sin(PI * life) * (0.7 + 0.3 * sin(PI * life))
		3:   # stand: a ring round the hero, breathing (in a fight a fan behind them: fix 3)
			var sa := behind + u * RUN_BACK if _lean > 0.0 else ph
			at = Vector3(cos(sa) * r, h + (RUN_BACK_UP if _lean > 0.0 else 0.0) + 0.06 * sin(t * 2.0 + ph * 3.0), sin(sa) * r)
			k = 1.0 + 0.12 * sin(t * absf(v) * 3.0 + ph * 5.0)
		4:   # wander: round and up and down, never quite the same way twice
			var a := t * v * 0.6 + ph + 0.5 * sin(t * 0.9 + ph * 2.0)
			var rr := r * (0.85 + 0.2 * sin(t * 1.3 + ph * 3.0))
			at = Vector3(cos(a) * rr, h + 0.45 * sin(t * 1.1 + ph * 4.0), sin(a) * rr)
		5:   # halo: an upright ring behind the head, facing us (in a fight square to the camera)
			var a := t * v * 0.25 + ph
			var upv := Vector3.UP if _lean <= 0.0 else Vector3.UP * SCREEN_UP.x - tc * SCREEN_UP.y
			at = Vector3(0.0, h, 0.0) - tc * _halo_back + (right * cos(a) + upv * sin(a)) * r
			k = 1.0 + 0.06 * sin(t * 2.0 + ph * 3.0)
		6:   # trail: a fan riding behind the shoulders, the middle one highest, swaying
			var lift := 1.0 - absf(u)
			at = -tc * (_halo_back + 0.12 * lift) + right * (u * r + 0.07 * sin(t * 1.1 * absf(v) + u * 2.0)) + Vector3.UP * (h + 0.5 * lift + 0.07 * sin(t * 1.7 * absf(v) + ph * 3.0))
			roll = -u * 0.4 + 0.1 * sin(t * 1.3 + ph)
		7:   # circlet: a small ring turning just over the head
			var a := t * v * 0.45 + ph
			at = Vector3(cos(a) * r, h + 0.035 * sin(t * 2.2 + ph * 5.0), sin(a) * r)
			if _lean > 0.0:   # (in a run the near side, over the face, draws smaller)
				k = 1.0 - 0.5 * smoothstep(0.0, 0.8, Vector2(cos(a), sin(a)).dot(Vector2(tc.x, tc.z)))
			else:   # (on the pedestal, seen level, tipped back a little: a ring, not a row of things)
				at.y -= Vector2(at.x, at.z).dot(Vector2(tc.x, tc.z)) * 0.32
		8:   # flip: at the sides and behind, each turning over in its turn
			var a := behind + u * (RUN_BACK if _lean > 0.0 else 1.75) + 0.12 * sin(t * 0.4 + ph)
			at = Vector3(cos(a) * r, h + (RUN_BACK_UP if _lean > 0.0 else 0.0) + 0.06 * sin(t * 1.8 + ph * 4.0), sin(a) * r)
			var cyc := t * 0.42 * absf(v) + float(i) / float(maxi(n, 1))
			var f := smoothstep(0.0, 0.22, fposmod(cyc, 1.0))
			if _roll_flip:
				roll = PI * (floorf(cyc) + f)
			else:
				yaw = TAU * f
			k = 1.0 + 0.16 * sin(PI * f)
		9:   # pop: here and there round the hero, popping in and fading away
			var cyc := t * 0.5 * absf(v) + float(i) / float(maxi(n, 1))
			var f := fposmod(cyc, 1.0)
			var sd := floorf(cyc) * 12.9898 + float(i) * 78.233
			var r1 := fposmod(sin(sd) * 43758.5453, 1.0)
			var r2 := fposmod(sin(sd * 1.7 + 3.1) * 24634.6345, 1.0)
			var a := behind + (r1 * 2.0 - 1.0) * (1.4 if _lean > 0.0 else 1.9)
			var rr := r * (0.85 + 0.3 * r2)
			at = Vector3(cos(a) * rr, h + (r2 - 0.5) * 0.55, sin(a) * rr)
			k = smoothstep(0.0, 0.1, f) * (1.0 + 0.35 * (1.0 - smoothstep(0.1, 0.25, f)) * smoothstep(0.0, 0.1, f)) * (1.0 - smoothstep(0.72, 0.95, f))
			roll = (r1 - 0.5) * 0.6
		10:   # swoop: a tilted orbit, high behind the hero and low past the front, banking
			var a := t * v * 0.75 + ph
			var rr := r * (1.0 + 0.12 * sin(t * 0.7 + ph * 2.0))
			var s := sin(a)
			at = right * cos(a) * rr - tc * s * rr + Vector3.UP * (h + 0.5 * s)
			roll = cos(a) * 0.45 * signf(v)
		11:   # swing: hanging from short chains at the hips and the back
			var side: float = u if n != 3 else [-1.0, 1.0, 0.0][i]
			if n == 1:
				side = 1.0
			var hang := 0.3 + 0.25 * r
			top = right * side * r * (1.0 if absf(side) > 0.01 else 0.0) - tc * (r * 0.8 if absf(side) < 0.01 else 0.12) + Vector3.UP * (h + hang)
			var th := 0.55 * sin(t * 2.1 * absf(v) + ph * 2.0)
			at = top + right * sin(th) * hang - Vector3.UP * cos(th) * hang
			roll = th
		_:   # orbit
			var a := t * v + ph
			at = Vector3(cos(a) * r, h + 0.1 * sin(t * 1.9 + ph * 3.0), sin(a) * r)
	if _lean > 0.0:
		# (re-score 2 fix 3) in a fight: nothing over the body or the tiles in front of the
		# hero. The ones that go round fade as they come round in front, and come back behind;
		# the ones that wander or orbit ride a little higher, round the head.
		if _move in [0, 1, 2, 4, 10]:
			# (re-score 3 fix 1: to and fro across the back, RUN_ARC; not round and faded out)
			var fw := Vector2(at.x, at.z)
			var hr := fw.length()
			if hr > 0.01:
				var rel := wrapf(atan2(at.z, at.x) - behind, -PI, PI)
				var over := 0.5 - 0.5 * cos(rel)   # (0 behind .. 1 where it would have been in front)
				var na := behind + RUN_ARC * sin(rel)
				hr *= 1.0 - 0.3 * over
				at.x = cos(na) * hr
				at.z = sin(na) * hr
				at.y += RUN_OVER * over
			if _move in [0, 4]:
				at.y += 0.2
		k *= 1.0 - 0.45 * Calm.busy   # (build 982: smaller while the fight is packed)
		return [at, k, roll, yaw, top]
	# in front of the face? under it, or away (see FACE_Y). (Halos, trails and circlets are
	# placed clear of it already.)
	var front := smoothstep(0.0, 0.7, Vector2(at.x, at.z).normalized().dot(Vector2(tc.x, tc.z)))
	if front > 0.0 and not _move in [5, 6, 7]:
		if _lights:   # (lights sunk to the belt sat over the robe as one big green glow: they go dark in front instead)
			k *= 1.0 - 0.95 * smoothstep(0.15, 0.6, front)
		elif _move in [1, 2, 9]:
			k *= 1.0 - 0.85 * front * (1.0 - smoothstep(0.3, 0.55, absf(at.y - FACE_Y)))
		elif _move != 11:   # (down to the belt, whatever its own bob: a firefly sat on Quill's mouth)
			at.y = lerpf(at.y, minf(at.y, BELT_Y), front * (1.0 - smoothstep(0.45, 0.7, absf(h - FACE_Y))))
	return [at, k, roll, yaw, top]


## (fix 2) A soft round light, a unit across, always facing the camera: a thing's glow and its motes.
static var _soft_q: QuadMesh
static var _soft_tex: GradientTexture2D
static var _soft_mats := {}

static func _soft_quad() -> QuadMesh:
	if _soft_q == null:
		_soft_q = QuadMesh.new()
		_soft_q.size = Vector2.ONE
	return _soft_q


## (as alpha over the picture, not added light: the Style pedestal's picture is see-through)
static func _soft_mat(col: Color) -> StandardMaterial3D:
	var key := col.to_html()
	if _soft_mats.has(key):
		return _soft_mats[key]
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 64
		_soft_tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = _soft_tex
	m.albedo_color = col
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = -2
	_soft_mats[key] = m
	return m


# ---- the things ------------------------------------------------------------------------

## A solid, lit material in `col`, glowing a little of its own so it reads on a dark stage.
static func _solid(col: Color, glow := 0.55, metal := 0.25, rough := 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = glow
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _bright(col: Color) -> Color:
	return Color.from_hsv(col.h, minf(col.s, 0.85), maxf(col.v, 0.9))


## A flat shape (a closed outline in the xy plane, about a unit across) given `depth`.
## `puff` raises its middle into facets, front and back (a cut gem's star, a domed shield):
## lit from above, each facet catches the light its own way, so it reads as a thing in the
## round and not a sticker. Shapes that can't be fanned from their middle (a crescent, a
## bolt, a swirl) are bent at their edges instead, like a pillow.
static func _slab(poly: PackedVector2Array, depth: float, m: Material, puff := 0.12) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := depth * 0.5
	var n := poly.size()
	var mid := Vector2.ZERO
	for p in poly:
		mid += p
	mid /= float(n)
	var area := 0.0
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		area += a.x * b.y - b.x * a.y
	var fan := puff > 0.0
	for i in n:
		if fan and (poly[i] - mid).cross(poly[(i + 1) % n] - mid) * area <= 0.0:
			fan = false   # (not every edge seen from the middle)
	if fan:
		for z: float in [hz, -hz]:
			var c := Vector3(mid.x, mid.y, z + signf(z) * puff)
			for i in n:
				var a := Vector3(poly[i].x, poly[i].y, z)
				var b := Vector3(poly[(i + 1) % n].x, poly[(i + 1) % n].y, z)
				var fn := (b - a).cross(c - a).normalized()
				if fn.z * z < 0.0:
					fn = -fn
				_tri(st, a, b, c, fn)
	else:
		var outs := PackedVector2Array()   # (each corner's outward lean)
		for i in n:
			var e0 := poly[i] - poly[(i - 1 + n) % n]
			var e1 := poly[(i + 1) % n] - poly[i]
			var o := Vector2(e0.y, -e0.x).normalized() + Vector2(e1.y, -e1.x).normalized()
			outs.append(o.normalized() * (1.0 if area > 0.0 else -1.0))
		var idx := Geometry2D.triangulate_polygon(poly)
		for i in range(0, idx.size(), 3):
			for z: float in [hz, -hz]:
				var vs: Array[Vector3] = []
				var ns: Array[Vector3] = []
				for k in 3:
					var q := poly[idx[i + k]]
					vs.append(Vector3(q.x, q.y, z))
					var o := outs[idx[i + k]] * 0.75
					ns.append(Vector3(o.x, o.y, signf(z)).normalized())
				if (vs[1] - vs[0]).cross(vs[2] - vs[0]).z * z > 0.0:
					vs = [vs[0], vs[2], vs[1]]
					ns = [ns[0], ns[2], ns[1]]
				for k in 3:
					st.set_normal(ns[k])
					st.add_vertex(vs[k])
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var d := (b - a).normalized()
		var nrm := Vector3(d.y, -d.x, 0.0) * (1.0 if area > 0.0 else -1.0)   # (out of the shape)
		var a0 := Vector3(a.x, a.y, hz)
		var b0 := Vector3(b.x, b.y, hz)
		var a1 := Vector3(a.x, a.y, -hz)
		var b1 := Vector3(b.x, b.y, -hz)
		_tri(st, a0, b0, b1, nrm)
		_tri(st, a0, b1, a1, nrm)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## One triangle facing `n` (Godot's front faces wind clockwise as seen from in front).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(b)
	st.set_normal(n)
	st.add_vertex(c)


static func _circle(c: Vector2, r: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


static func _star(points: int, r0: float, r1: float, turn := PI * 0.5) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in points * 2:
		var a := turn + PI * i / points
		p.append(Vector2(cos(a), sin(a)) * (r1 if i % 2 == 0 else r0))
	return p


static func _mesh(parent: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _ball(r: float, segs := 16) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segs
	s.rings = maxi(6, segs / 2)
	return s


static func _rod(r0: float, r1: float, h: float, segs := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = segs
	return c


static func _block(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


func _thing(form: String, ink: Color, ink2: Color) -> Node3D:
	var root := Node3D.new()
	var main := _solid(_bright(ink), 0.3)
	var second := _solid(_bright(ink2), 0.45)
	var gold := _solid(Color(1.0, 0.8, 0.34), 0.25, 0.35, 0.3)
	var dark := _solid(Color(0.1, 0.08, 0.12), 0.0, 0.0, 0.7)
	match form:
		"drop":   # round end down, a point up
			_mesh(root, _ball(0.42), main, Vector3(0, -0.3, 0))
			_mesh(root, _rod(0.39, 0.0, 0.85), main, Vector3(0, 0.22, 0))
			_mesh(root, _ball(0.1, 8), _solid(Color.WHITE, 1.2), Vector3(-0.15, -0.18, 0.34))
		"crescent":
			var cut := Geometry2D.clip_polygons(_circle(Vector2.ZERO, 0.85), _circle(Vector2(0.38, 0.22), 0.68))
			var best := PackedVector2Array()
			for p: PackedVector2Array in cut:
				if p.size() > best.size():
					best = p
			if best.size() >= 3:
				root.add_child(_slab(best, 0.26, main, 0.0))
		"spike":   # a crown's spike on a jewel
			_mesh(root, _rod(0.26, 0.0, 0.95), gold, Vector3(0, 0.3, 0))
			_mesh(root, _ball(0.22), main, Vector3(0, -0.28, 0.06))
		"feather":
			var f := PackedVector2Array()
			for i in 13:
				var t := i / 12.0
				f.append(Vector2(-0.3 * pow(sin(PI * t), 0.75) - 0.05 * t, -0.85 + 1.75 * t))
			for i in range(11, 0, -1):
				var t := i / 12.0
				f.append(Vector2(0.24 * pow(sin(PI * t), 0.75) - 0.05 * t, -0.85 + 1.75 * t))
			root.add_child(_slab(f, 0.06, main, 0.06))
			_mesh(root, _block(Vector3(0.04, 1.85, 0.09)), second, Vector3(-0.03, -0.02, 0))
		"sun":
			root.add_child(_slab(_star(8, 0.5, 0.92), 0.14, gold, 0.16))
			var disc := _mesh(root, _ball(0.46, 24), main)   # (a dome each side)
			disc.scale = Vector3(1.0, 1.0, 0.5)
		"star4":
			root.add_child(_slab(_star(4, 0.26, 0.92), 0.16, main, 0.3))
			_mesh(root, _ball(0.17, 14), second, Vector3(0, 0, 0.12))
		"star5":
			root.add_child(_slab(_star(5, 0.4, 0.92), 0.16, main, 0.28))
		"sword":   # a point up (a tilt of PI stands it point down)
			var steel := _solid(_bright(ink).lerp(Color(0.32, 0.5, 0.86), 0.3), 0.14, 0.5, 0.25)   # (bright: a dark steel read as grey sticks; re-score 3: less white, "white swords read as bones")
			root.add_child(_slab(PackedVector2Array([Vector2(-0.08, -0.3), Vector2(0.08, -0.3), Vector2(0.08, 0.72),
					Vector2(0.0, 0.95), Vector2(-0.08, 0.72)]), 0.05, steel, 0.04))
			_mesh(root, _block(Vector3(0.56, 0.1, 0.12)), gold, Vector3(0, -0.32, 0))   # (re-score 3: gold guard and pommel; all white "read as bones")
			_mesh(root, _rod(0.05, 0.05, 0.3), dark, Vector3(0, -0.5, 0))
			_mesh(root, _ball(0.1, 10), gold, Vector3(0, -0.68, 0))
		"shield":   # a heater shield, its cross on it
			var sh := PackedVector2Array([Vector2(-0.55, 0.6), Vector2(0.55, 0.6), Vector2(0.55, 0.15)])
			for i in 9:
				var t := (i + 1) / 10.0
				sh.append(Vector2(0.55 * (1.0 - t) * (1.0 - 0.3 * t), 0.15 - 0.85 * t * t * (1.0 - 0.2 * t) - 0.02 * t))
			sh.append(Vector2(0.0, -0.75))
			for i in range(8, -1, -1):
				var t := (i + 1) / 10.0
				sh.append(Vector2(-0.55 * (1.0 - t) * (1.0 - 0.3 * t), 0.15 - 0.85 * t * t * (1.0 - 0.2 * t) - 0.02 * t))
			sh.append(Vector2(-0.55, 0.15))
			root.add_child(_slab(sh, 0.12, main, 0.16))
			_mesh(root, _block(Vector3(0.16, 1.05, 0.06)), second, Vector3(0, -0.08, 0.08))
			_mesh(root, _block(Vector3(0.8, 0.16, 0.06)), second, Vector3(0, 0.22, 0.08))
		"flame":
			var fl := PackedVector2Array([Vector2(0.02, 0.95), Vector2(-0.1, 0.68), Vector2(-0.14, 0.5), Vector2(-0.3, 0.3),
				Vector2(-0.38, 0.05)])
			for i in 9:
				var a := PI + PI * (i + 1) / 10.0
				fl.append(Vector2(cos(a), sin(a)) * 0.38 + Vector2(0, -0.2))
			fl.append_array(PackedVector2Array([Vector2(0.38, 0.0), Vector2(0.3, 0.3), Vector2(0.16, 0.5), Vector2(0.12, 0.66)]))
			root.add_child(_slab(fl, 0.16, main, 0.18))
			var inner := _slab(fl, 0.24, _solid(Color(1.0, 0.95, 0.7), 1.1), 0.2)
			inner.scale = Vector3(0.55, 0.55, 1.0)
			inner.position = Vector3(0, -0.12, 0)
			root.add_child(inner)
		"bolt":
			root.add_child(_slab(PackedVector2Array([Vector2(-0.12, 0.92), Vector2(0.36, 0.92), Vector2(0.1, 0.24), Vector2(0.4, 0.24),
				Vector2(-0.22, -0.92), Vector2(0.0, -0.08), Vector2(-0.32, -0.08)]), 0.18, main, 0.0))
		"axe":   # a double axe on its haft
			_mesh(root, _rod(0.05, 0.05, 1.5), dark, Vector3(0, -0.15, 0))
			for side in [-1.0, 1.0]:
				var bl := PackedVector2Array([Vector2(0.1, 0.22), Vector2(0.5, 0.5), Vector2(0.6, 0.18), Vector2(0.62, -0.18),
					Vector2(0.5, -0.5), Vector2(0.1, -0.22)])
				if side < 0.0:
					var m2 := PackedVector2Array()
					for p in bl:
						m2.append(Vector2(-p.x, p.y))
					bl = m2
				var b := _slab(bl, 0.08, main, 0.07)
				b.position = Vector3(0, 0.38, 0)
				root.add_child(b)
			_mesh(root, _ball(0.1, 10), second, Vector3(0, 0.38, 0))
		"swirl":   # two spiral arms
			for arm in 2:
				var left := PackedVector2Array()
				var right := PackedVector2Array()
				for i in 16:
					var t := i / 15.0
					var a := arm * PI + t * 3.4
					var rr := 0.08 + 0.78 * t
					var c := Vector2(cos(a), sin(a)) * rr
					var nrm := Vector2(cos(a), sin(a))
					var w := 0.11 * (1.0 - 0.6 * t) + 0.02
					left.append(c + nrm * w)
					right.append(c - nrm * w)
				right.reverse()
				left.append_array(right)
				root.add_child(_slab(left, 0.14, main if arm == 0 else second, 0.0))
		"shard":   # an ice crystal, pointed both ends
			var up := _mesh(root, _rod(0.24, 0.0, 0.9, 6), main, Vector3(0, 0.3, 0))
			up.rotation.y = 0.3
			var down := _mesh(root, _rod(0.24, 0.0, 0.45, 6), main, Vector3(0, -0.375, 0))
			down.rotation = Vector3(PI, 0.3, 0)
		"rune":   # a standing stone, arched, a glowing rune in a ring on it
			var stone := PackedVector2Array([Vector2(-0.36, -0.46), Vector2(0.36, -0.46)])
			for i in 9:
				var an := PI * i / 8.0
				stone.append(Vector2(cos(an) * 0.36, 0.14 + sin(an) * 0.34))
			root.add_child(_slab(stone, 0.16, _solid(_bright(ink).darkened(0.68), 0.12, 0.1, 0.7), 0.06))
			var glow := _solid(_bright(ink).lerp(Color.WHITE, 0.25), 1.0)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.2
			ring.outer_radius = 0.26
			var rg := _mesh(root, ring, glow, Vector3(0, 0.02, 0.15))
			rg.rotation.x = PI * 0.5
			_mesh(root, _block(Vector3(0.06, 0.36, 0.04)), glow, Vector3(0, 0.02, 0.16))
			for side in [-1.0, 1.0]:
				var arm := _mesh(root, _block(Vector3(0.05, 0.22, 0.04)), glow, Vector3(side * 0.07, 0.1, 0.16))
				arm.rotation.z = side * 0.75
		"eye":
			_mesh(root, _ball(0.4), _solid(Color(0.96, 0.95, 0.9), 0.4, 0.0, 0.4))
			var iris := _mesh(root, _rod(0.22, 0.22, 0.04, 20), main, Vector3(0, 0, 0.385))
			iris.rotation.x = PI * 0.5
			_mesh(root, _block(Vector3(0.07, 0.3, 0.03)), dark, Vector3(0, 0, 0.41))
			var lid := _mesh(root, _ball(0.43), _solid(_bright(ink2) * 0.6, 0.2, 0.0, 0.6), Vector3(0, 0.0, 0))
			lid.scale = Vector3(1.0, 0.45, 1.0)
			lid.position = Vector3(0, 0.3, -0.02)
		"bubble":
			# (re-score 2 fix 5, the critics: "faint, tiny, see-through: a rare drop that looks
			# like nothing, the same round blue as Phantom"; "a rainbow sheen, wobbling, a bright
			# rim and a white shine"): a soap bubble's skin, its colours running round it
			if _bubble_shader == null:
				_bubble_shader = Shader.new()
				_bubble_shader.code = BUBBLE_CODE
			var skin := ShaderMaterial.new()
			skin.shader = _bubble_shader
			skin.set_shader_parameter("tint", _bright(ink))
			skin.set_shader_parameter("seed", randf() * 10.0)
			_mesh(root, _ball(0.5, 20), skin)
			var shine := _mesh(root, _ball(0.12, 8), _solid(Color.WHITE, 1.6), Vector3(-0.2, 0.22, 0.4))
			shine.scale = Vector3(1.0, 0.65, 0.4)
			var shine2 := _mesh(root, _ball(0.05, 8), _solid(Color.WHITE, 1.6), Vector3(0.24, -0.2, 0.42))
			shine2.scale = Vector3(1.0, 0.7, 0.4)
		"glow":   # (re-score 2 fix 5: a firefly, only its light: a hot little core in a soft glow)
			var halo := MeshInstance3D.new()
			halo.mesh = _soft_quad()
			halo.material_override = _soft_mat(Color(_bright(ink), 0.55))
			halo.scale = Vector3.ONE * 1.25
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(halo)
			var core := _mesh(root, _ball(0.11, 8), _solid(Color(1.0, 1.0, 0.82), 2.4))   # (a sharp hot point, not a second soft blur)
			core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_twinkle.append([root, fmod(_twinkle.size() * 0.618 + 0.13, 1.0)])
		"firefly":
			var body := Node3D.new()
			root.add_child(body)
			_mesh(body, _ball(0.16, 10), dark, Vector3(0, 0.0, 0.18))   # (its head)
			var b := _mesh(body, _ball(0.2, 12), _solid(Color(0.25, 0.18, 0.1), 0.0, 0.1, 0.6))
			b.scale = Vector3(0.8, 0.7, 1.3)
			var tail := _mesh(body, _ball(0.24, 12), _solid(_bright(ink), 2.2), Vector3(0, -0.02, -0.34))
			tail.scale = Vector3(1.0, 0.9, 1.2)
			_blink.append([tail, fmod(_blink.size() * 0.618 + 0.2, 1.0)])
			var wing_m := _solid(Color(0.92, 0.96, 1.0), 0.4, 0.0, 0.2)
			wing_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wing_m.albedo_color = Color(0.92, 0.96, 1.0, 0.55)
			for side in [-1.0, 1.0]:
				var hinge := Node3D.new()
				hinge.position = Vector3(side * 0.08, 0.14, 0.02)
				body.add_child(hinge)
				var w := _mesh(hinge, _block(Vector3(0.42, 0.02, 0.2)), wing_m, Vector3(side * 0.21, 0, -0.06))
				w.rotation.y = side * -0.35
				hinge.rotation.z = side * 0.4
				_flap.append([hinge, side])
			body.rotation.y = 1.2   # (side on: its glowing tail shows)
		"flake":   # six arms, each with two little branches
			var ice := _solid(Color(0.88, 0.96, 1.0), 0.9, 0.2, 0.25)
			for k in 3:
				var arm := Node3D.new()
				arm.rotation.z = PI * k / 3.0
				root.add_child(arm)
				_mesh(arm, _block(Vector3(0.07, 1.6, 0.05)), ice)
				for end in [-1.0, 1.0]:
					for side in [-1.0, 1.0]:
						var br := _mesh(arm, _block(Vector3(0.05, 0.3, 0.04)), ice, Vector3(side * 0.08, end * 0.5, 0))
						br.rotation.z = side * end * -0.8
			_mesh(root, _ball(0.12, 10), _solid(_bright(ink2), 0.9))
		"cloud":   # a storm cloud with a bolt under it
			var grey := _solid(Color(0.42, 0.46, 0.58), 0.1, 0.0, 0.9)
			for p: Vector4 in [Vector4(0, 0.08, 0, 0.36), Vector4(-0.38, -0.02, 0.05, 0.28), Vector4(0.38, -0.04, 0.02, 0.27),
					Vector4(-0.16, 0.28, -0.05, 0.27), Vector4(0.2, 0.24, 0.05, 0.25), Vector4(0.0, -0.12, 0.15, 0.26)]:
				_mesh(root, _ball(p.w, 12), grey, Vector3(p.x, p.y, p.z))
			var bolt := _slab(PackedVector2Array([Vector2(-0.06, 0.0), Vector2(0.16, 0.0), Vector2(0.04, -0.3), Vector2(0.18, -0.3),
				Vector2(-0.1, -0.82), Vector2(0.0, -0.4), Vector2(-0.14, -0.4)]), 0.06, _solid(_bright(ink2), 2.0))
			bolt.position = Vector3(0, -0.2, 0.1)
			root.add_child(bolt)
			_bolts.append([bolt, fmod(_bolts.size() * 0.37 + 0.1, 1.0)])
		_:
			root.add_child(_slab(_star(4, 0.26, 0.92), 0.16, main, 0.3))
	return root
