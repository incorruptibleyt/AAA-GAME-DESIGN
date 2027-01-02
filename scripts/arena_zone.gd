class_name ArenaZone
extends Node3D
## Jan 2 2027 (review of build 1002, fix 7: "all ten arenas use one layout"): each boss's
## arena has a shape of its own on the floor that changes how the fight is played.
##
##   Cinder Colossus  a lava river across the room, crossed by two stone bridges
##   Lich             a frozen aisle up the middle that slows whoever walks it
##   Sporemother      a ring of spores round the middle that stings
##   Sand Pharaoh     two rivers of sand that carry you towards the coffin
##   Tidecaller       deep water along both walls that slows you
##   Crystal Tyrant   crystal seams that glow and then burst
##   Archivist        spilled ink that slows you
##   Forgemaster      two conveyor belts running opposite ways
##   Star Eater       two small black holes that pull you in
##
## A dash is never caught by any of them. Skeletons are carried and burned too, so a foe led
## over lava or spores is hurt, as in the quicksand. The Skeleton King, the first boss, keeps
## his plain hall.

enum Kind { BURN, SLOW, CHILL, PUSH, PULL, BURST }

## Arena -> its zones: kind, look, and either "rect" [x, z, width, length] (metres, the room's
## middle at 0, the boss's end at negative z) or "disc" [x, z, outer radius, inner radius].
const PLANS := {
	"ember": [
		{"kind": Kind.BURN, "look": "lava", "rect": [-4.95, 3.3, 2.1, 1.5]},
		{"kind": Kind.BURN, "look": "lava", "rect": [0.0, 3.3, 5.0, 1.5]},
		{"kind": Kind.BURN, "look": "lava", "rect": [4.95, 3.3, 2.1, 1.5]},
	],
	"lich": [{"kind": Kind.CHILL, "look": "frost", "rect": [0.0, 1.0, 2.4, 12.0]}],
	"grotto": [{"kind": Kind.BURN, "look": "spore", "disc": [0.0, -1.6, 3.9, 3.0], "dmg": 4.0, "every": 0.6}],
	"sand": [
		{"kind": Kind.PUSH, "look": "sand", "rect": [-2.35, 1.0, 1.3, 14.0], "flow": Vector2(0, -1.5)},
		{"kind": Kind.PUSH, "look": "sand", "rect": [2.35, 1.0, 1.3, 14.0], "flow": Vector2(0, -1.5)},
	],
	"tide": [
		{"kind": Kind.SLOW, "look": "water", "rect": [-5.0, 1.0, 2.0, 16.0]},
		{"kind": Kind.SLOW, "look": "water", "rect": [5.0, 1.0, 2.0, 16.0]},
	],
	"mine": [
		{"kind": Kind.BURST, "look": "crystal", "disc": [-1.3, -0.6, 1.05, 0.0], "phase": 0.0},
		{"kind": Kind.BURST, "look": "crystal", "disc": [2.1, 0.9, 1.05, 0.0], "phase": 0.4},
		{"kind": Kind.BURST, "look": "crystal", "disc": [-1.8, 3.9, 1.05, 0.0], "phase": 0.2},
		{"kind": Kind.BURST, "look": "crystal", "disc": [1.6, 5.3, 1.05, 0.0], "phase": 0.6},
		{"kind": Kind.BURST, "look": "crystal", "disc": [-4.2, 5.8, 1.05, 0.0], "phase": 0.8},
	],
	"library": [
		{"kind": Kind.SLOW, "look": "ink", "disc": [-2.6, 1.9, 1.35, 0.0]},
		{"kind": Kind.SLOW, "look": "ink", "disc": [2.4, -0.5, 1.35, 0.0]},
		{"kind": Kind.SLOW, "look": "ink", "disc": [0.7, 4.9, 1.35, 0.0]},
	],
	"forge": [
		{"kind": Kind.PUSH, "look": "belt", "rect": [0.0, -1.6, 12.0, 1.3], "flow": Vector2(2.0, 0)},
		{"kind": Kind.PUSH, "look": "belt", "rect": [0.0, 2.6, 12.0, 1.3], "flow": Vector2(-2.0, 0)},
	],
	"star": [
		{"kind": Kind.PULL, "look": "void", "disc": [-2.5, 2.5, 1.9, 0.0]},
		{"kind": Kind.PULL, "look": "void", "disc": [2.5, 2.5, 1.9, 0.0]},
	],
}

## Look -> [dark colour, bright colour, glow, stripes per metre, flow of the picture (m/s),
## how solid it is, how much it swirls into its middle, cracks (ice, crystal veins)].
const LOOKS := {
	"lava": [Color(0.22, 0.03, 0.0), Color(1.0, 0.36, 0.05), 1.3, 0.0, Vector2(0.25, 0.05), 0.95, 0.0, 0.35],
	"frost": [Color(0.42, 0.62, 0.78), Color(0.86, 0.96, 1.0), 0.12, 0.0, Vector2(0.0, 0.0), 0.5, 0.0, 1.0],
	"spore": [Color(0.16, 0.3, 0.04), Color(0.62, 1.0, 0.22), 0.9, 0.0, Vector2(0.12, 0.18), 0.85, 0.0, 0.0],
	"sand": [Color(0.4, 0.28, 0.14), Color(0.68, 0.52, 0.3), 0.0, 1.6, Vector2(0.0, -1.5), 0.75, 0.0, 0.0],
	"water": [Color(0.03, 0.15, 0.25), Color(0.18, 0.55, 0.75), 0.18, 0.0, Vector2(0.0, -0.25), 0.75, 0.0, 0.0],
	"crystal": [Color(0.1, 0.04, 0.22), Color(0.55, 0.35, 1.0), 1.4, 0.0, Vector2(0.0, 0.0), 0.85, 0.0, 0.8],
	"ink": [Color(0.02, 0.02, 0.06), Color(0.2, 0.16, 0.42), 0.25, 0.0, Vector2(0.05, 0.03), 0.85, 0.0, 0.0],
	"belt": [Color(0.16, 0.15, 0.18), Color(0.62, 0.5, 0.28), 0.0, 1.4, Vector2(2.0, 0.0), 0.95, 0.0, 0.0],
	"void": [Color(0.0, 0.0, 0.03), Color(0.4, 0.3, 0.95), 1.0, 0.0, Vector2(0.0, 0.0), 0.9, 1.0, 0.0],
}

const HERO_BURN := 6.0       # lava: health a tick, before the floor's damage scale
const BURN_EVERY := 0.5
const FOE_BURN := 0.06       # skeletons: this share of their health a tick
const PULL := 1.9            # m/s towards a black hole's middle, at the middle
const BURST_EVERY := 4.2     # a crystal seam's beat: glow, then burst
const BURST_WARN := 1.0
const BURST_HIT := 10.0
const DELAY := 1.5           # nothing works until the boss has come in and the fight begun

static var all: Array[ArenaZone] = []

var kind: int = Kind.SLOW
var look := "ink"
var disc := false
var half := Vector2.ONE      # a rect's half size
var r_out := 1.0
var r_in := 0.0
var flow := Vector2.ZERO
var dmg := HERO_BURN
var every := BURN_EVERY
var phase := 0.0

var _mat: ShaderMaterial
var _edge: MeshInstance3D
var _age := 0.0
var _ticks := {}             # actor -> seconds to its next burn
var _burst_done := false


## Lays the zones of the arena `arena` in `room` (BossArena.lay).
static func lay_for(room: Node3D, arena: String) -> void:
	for plan: Dictionary in PLANS.get(arena, []):
		var z := ArenaZone.new()
		z.name = "ArenaZone"
		z.kind = int(plan.kind)
		z.look = str(plan.look)
		if plan.has("rect"):
			var r: Array = plan.rect
			z.position = Vector3(float(r[0]), 0.0, float(r[1]))
			z.half = Vector2(float(r[2]), float(r[3])) * 0.5
		else:
			var d: Array = plan.disc
			z.disc = true
			z.position = Vector3(float(d[0]), 0.0, float(d[1]))
			z.r_out = float(d[2])
			z.r_in = float(d[3])
		z.flow = plan.get("flow", Vector2.ZERO)
		z.dmg = float(plan.get("dmg", HERO_BURN))
		z.every = float(plan.get("every", BURN_EVERY))
		z.phase = float(plan.get("phase", 0.0))
		room.add_child(z)
		z._build()


## For the shader warm-up: one zone of each look, standing still.
static func warm(holder: Node3D, at: Vector3) -> void:
	var i := 0
	for l: String in LOOKS:
		var z := ArenaZone.new()
		z.process_mode = Node.PROCESS_MODE_DISABLED
		z.look = l
		z.disc = i % 2 == 1
		z.half = Vector2(0.6, 0.6)
		z.r_out = 0.6
		holder.add_child(z)
		z.position = at + Vector3(i * 0.2, 0, 0)
		z._build()
		i += 1


## Whether `p` stands in this zone.
func covers(p: Vector3, margin := 0.0) -> bool:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	if disc:
		var r := d.length()
		return r <= r_out + margin and r >= r_in - margin
	return absf(d.x) <= half.x + margin and absf(d.y) <= half.y + margin


## Whether any zone that hurts covers `p` (the test robot steps off them).
static func hurts_at(p: Vector3) -> bool:
	for z in all:
		if (z.kind == Kind.BURN or z.kind == Kind.BURST) and z.covers(p, 0.3):
			return true
	return false


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func _build() -> void:
	var l: Array = LOOKS[look]
	var size := Vector2(r_out, r_out) * 2.0 if disc else half * 2.0
	var sh := _shader()
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("col_a", l[0])
	_mat.set_shader_parameter("col_b", l[1])
	_mat.set_shader_parameter("glow", float(l[2]))
	_mat.set_shader_parameter("stripes", float(l[3]))
	_mat.set_shader_parameter("flow", flow if flow != Vector2.ZERO else (l[4] as Vector2))
	_mat.set_shader_parameter("size_m", size)
	_mat.set_shader_parameter("disc", 1.0 if disc else 0.0)
	_mat.set_shader_parameter("ring_in", r_in / r_out if disc else 0.0)
	_mat.set_shader_parameter("alpha_k", float(l[5]))
	_mat.set_shader_parameter("swirl", float(l[6]))
	_mat.set_shader_parameter("cracks", float(l[7]))
	_mat.set_shader_parameter("on", 0.2 if kind == Kind.BURST else 1.0)
	var q := U.floor_quad(self, size, _mat, Vector3(0, 0.03, 0))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == Kind.BURN or kind == Kind.BURST:
		# the danger colour round what hurts, as every danger in the game has
		_edge = ShotLook.danger_outline(self, size + Vector2(0.1, 0.1), disc, 0.08, 0.045)
		ShotLook.danger_outline_set(_edge, 0.5)
	if look == "lava" or look == "crystal" or look == "void":
		var glow := OmniLight3D.new()
		glow.light_color = l[1]
		glow.light_energy = 0.7
		glow.omni_range = maxf(size.x, size.y) * 0.6 + 1.0
		glow.position = Vector3(0, 0.6, 0)
		glow.shadow_enabled = false
		glow.visible = Game._high_graphics
		add_child(glow)
	if look == "lava":
		# the banks: a row of dark rocks along each long side, so a river reads as one
		var rock := U.mat(Color(0.16, 0.12, 0.11), 0.95)
		for side: float in [-1.0, 1.0]:
			var n := maxi(2, int(half.x * 2.0 / 0.55))
			for i in n:
				var x := -half.x + (i + 0.5) * half.x * 2.0 / n
				var b := U.box(self, Vector3(0.5, 0.14, 0.26), rock, Vector3(x, 0.05, side * (half.y + 0.1)))
				b.rotation.y = randf_range(-0.3, 0.3)
	elif look == "belt":
		# rollers at each end of a belt, and its iron edges
		var iron := U.mat(Color(0.3, 0.28, 0.3), 0.5)
		for side: float in [-1.0, 1.0]:
			U.box(self, Vector3(half.x * 2.0, 0.1, 0.12), iron, Vector3(0, 0.05, side * (half.y + 0.04)))


static var _sh: Shader

static func _shader() -> Shader:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = SHADER
	return _sh


func _process(delta: float) -> void:
	if Game.state == Game.State.PAUSED:
		return
	delta = minf(delta, Actor.MAX_STEP)
	if Game.state != Game.State.PLAYING:
		return
	_age += delta
	if _age < DELAY:
		return
	match kind:
		Kind.BURST:
			_burst(delta)
			return
	var hero := Game.hero
	if hero and not hero.dead and not hero.is_dashing() and covers(hero.global_position):
		_touch(hero, delta)
	if kind == Kind.SLOW or kind == Kind.CHILL:
		return
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and not (a as Enemy).is_boss and not a.dead and covers(a.global_position):
			_touch(a, delta)


func _touch(a: Actor, delta: float) -> void:
	match kind:
		Kind.SLOW:
			(a as Hero).mired_left = maxf((a as Hero).mired_left, 0.12)
		Kind.CHILL:
			(a as Hero).chill_left = maxf((a as Hero).chill_left, 0.15)
		Kind.PUSH:
			a.move_by(Vector3(flow.x, 0, flow.y) * delta, delta)
		Kind.PULL:
			var d := global_position - a.global_position
			d.y = 0.0
			var dist := d.length()
			if dist > 0.08:
				var k := 0.35 + 0.65 * (1.0 - dist / r_out)
				a.move_by(d / dist * minf(PULL * k * delta, dist), delta)
			if dist < 0.55:
				_burn(a, delta, 5.0, 0.6)
		Kind.BURN:
			_burn(a, delta, dmg, every)


func _burn(a: Actor, delta: float, amount: float, gap: float) -> void:
	var t: float = _ticks.get(a, 0.0) - delta
	if t > 0.0:
		_ticks[a] = t
		return
	_ticks[a] = gap
	if not a.can_be_hit():
		return
	var out := a.global_position - global_position
	out.y = 0.0
	out = out.normalized() if out.length() > 0.05 else Vector3.BACK
	var col: Color = LOOKS[look][1]
	Fx.magic(a.global_position + Vector3.UP * 0.3, col, 4)
	if a is Hero:
		Game.hit_source = "The arena"
		a.take_damage(amount, out, 3.0)
	else:
		a.take_damage(a.max_health * FOE_BURN, out, 3.0)


## A crystal seam: dim, then glowing brighter for a second, then it bursts and hurts whoever
## stands on it. Each seam keeps its own beat, so they go off one after another.
func _burst(_delta: float) -> void:
	var t := fposmod(_age - DELAY + phase * BURST_EVERY, BURST_EVERY)
	var warn_at := BURST_EVERY - BURST_WARN
	var on := 0.2
	if t >= warn_at:
		var k := (t - warn_at) / BURST_WARN
		on = 0.2 + 0.8 * k + 0.2 * sin(k * 30.0)
		_burst_done = false
		ShotLook.danger_outline_set(_edge, 0.6 + 0.4 * k)
	elif t < 0.25:
		on = 1.6 - t * 4.0
		if not _burst_done:
			_burst_done = true
			_go_off()
	else:
		ShotLook.danger_outline_set(_edge, 0.45)
	_mat.set_shader_parameter("on", on)


func _go_off() -> void:
	var col: Color = LOOKS[look][1]
	Fx.impact(global_position + Vector3.UP * 0.2, col, 1.2)
	Fx.magic(global_position + Vector3.UP * 0.4, col, 10)
	Sfx.play("zap", 0.35, 1.3)
	var hero := Game.hero
	if hero and not hero.dead and not hero.is_dashing() and covers(hero.global_position) and hero.can_be_hit():
		var out := hero.global_position - global_position
		out.y = 0.0
		Game.hit_source = "The arena"
		hero.take_damage(BURST_HIT, out.normalized() if out.length() > 0.05 else Vector3.BACK, 7.0)
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and not (a as Enemy).is_boss and not a.dead and covers(a.global_position):
			a.take_damage(a.max_health * 0.2, Vector3.BACK, 5.0)


## Drawn flat on the floor: a soft-edged rect, disc or ring, two colours stirred by slow noise
## (lava, water, spores, ink, the void) or stripes that run with the flow (sand, a belt).
const SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 col_a : source_color;
uniform vec3 col_b : source_color;
uniform float glow = 0.5;
uniform float stripes = 0.0;
uniform vec2 flow = vec2(0.0);
uniform vec2 size_m = vec2(1.0);
uniform float disc = 0.0;
uniform float ring_in = 0.0;
uniform float on = 1.0;
uniform float alpha_k = 1.0;
uniform float swirl = 0.0;
uniform float cracks = 0.0;
vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// distance to the nearest edge between cells: thin lines like cracked ice or crystal veins
float crack(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + hash2(i + o) - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 m = (UV - 0.5) * size_m;
	float e;
	if (disc > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		e = min(1.0 - r, r - ring_in) * size_m.x * 0.5;
		if (ring_in <= 0.0) { e = (1.0 - r) * size_m.x * 0.5; }
	} else {
		vec2 d = size_m * 0.5 - abs(m);
		e = min(d.x, d.y);
	}
	// a wobbly edge, so a strip reads as a spill on the floor and not a beam of light
	e += (noise(m * 2.2 + 3.0) - 0.5) * 0.22;
	float mask = smoothstep(0.0, 0.14, e);
	float rim = 1.0 - smoothstep(0.06, 0.32, e);
	vec2 p = m * 1.4 - flow * TIME;
	float n = noise(p) * 0.6 + noise(p * 2.3 + 7.0) * 0.4;
	float s = 0.0;
	if (stripes > 0.0) {
		vec2 dir = normalize(flow + vec2(0.0001));
		s = smoothstep(0.3, 0.7, fract((dot(m, dir) - TIME * length(flow)) * stripes));
	}
	float core = 1.0;
	if (swirl > 0.0) {
		vec2 q = (UV - 0.5) * 2.0;
		float r = length(q);
		float sp = sin(atan(q.y, q.x) * 3.0 + log(max(r, 0.02)) * 6.0 + TIME * 2.2);
		n = mix(n, smoothstep(0.1, 0.9, sp) * smoothstep(0.1, 0.7, r), swirl);
		core = smoothstep(0.02, 0.45, r);
	}
	vec3 c = mix(col_a, col_b, clamp(n * (1.0 - stripes * 0.3) + s * 0.55, 0.0, 1.0)) * core;
	c = mix(c, col_b, rim * 0.5);
	if (cracks > 0.0) {
		float k = 1.0 - smoothstep(0.02, 0.07, crack(m * 1.3));
		float k2 = 1.0 - smoothstep(0.01, 0.04, crack(m * 3.1 + 5.0));
		c = mix(c * (1.0 - 0.25 * cracks), col_b * 1.15, clamp(k + k2 * 0.5, 0.0, 1.0) * cracks);
		n = max(n, k * cracks);
	}
	ALBEDO = c * (0.55 + 0.45 * min(on, 1.0));
	EMISSION = col_b * glow * on * (0.35 + 0.65 * n);
	ROUGHNESS = 0.55;
	ALPHA = mask * alpha_k * (0.86 + 0.14 * min(on, 1.0));
}
"""
