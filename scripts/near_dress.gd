class_name NearDress
extends RefCounted
## Version 632 (12-critic review of 609, fix 6 part 2): "the lower 35-45% of the screen is
## bare floor": the near half of a room, where the hero comes in and fights, had nothing of
## the place in it, and past the near wall the outside floor showed under the buttons.
##
## Two things, both the place's own:
##  - the near half's dressing: things lying in it, no higher than a knee so nothing hides
##    anyone, and a light of its own: a chain where it fell and candles on the stones in the
##    Bone Crypt (with a worn runner up to the seal), a frozen chain and ice crystals in the
##    Ossuary, a floor grate over a fire in the Ember Catacomb, glowcaps in the Grotto, jars
##    and offering candles in the Tomb, an anchor chain and weed in the Drowned Vault, an ore
##    heap in the Mine, a fallen pile of books in the Library, cogs in the Foundry, star
##    rubble and a ring of stars in the Abyss.
##  - a frame along the bottom edge: an arcade of the place's own pillars just past the near
##    wall, so the strip under the buttons is the near side of the room, not floor outside it.
##    It stands low enough that the camera in a fight always sees it below the near wall (and
##    hides on the title, where the camera stands among it).
##
## Nothing here touches play: no obstacles, no shadows, kept off pits.

const P = preload("res://scripts/props.gd")

## How far from the near wall the near half starts (the middle row's seal is about z 0).
const NEAR_Z := 3.2
## The arcade: this far past the room's near edge, this tall, pillars this far apart.
const FRAME_Z := 1.0
const FRAME_H := 2.2
const FRAME_XS := [-6.4, -2.5, 2.5, 6.4]   # (clear of the gallery's braziers at x +-4.7)


static func dress(room: Room, layout: Array) -> void:
	var look := Floors.current()
	var kind := str(look.get("props", ""))
	if kind == "ember" and P._furnace():
		kind = "furnace"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(layout)) + Game.floor_num * 7919 + 3
	_near_half(room, kind, look, rng)
	# v703 (review of 686, fix 6): and the place's own ground under it (GroundKit)
	GroundKit.begin()
	GroundKit.dress(room, kind, rng)
	_frame(room, kind, look)


# ---------------------------------------------------------------- the near half

static func _near_half(room: Room, kind: String, look: Dictionary, rng: RandomNumberGenerator) -> void:
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	var dz := Room.near_dz()   # (the spots below are a usual room's; a long hall's near wall is further out)
	# (the floors already paint their own runners, rugs, rails and plates: the Frostfall
	# runner, the Library's rugs, the Mine's tracks, the Foundry's plates; what the near half
	# lacked was things lying in it and a light of its own. They lie within about 3 m of the
	# middle: further out, the camera never shows them while the hero is near them)
	match kind:
		"bone":
			_runner(room, 2.0, [Color(0.3, 0.05, 0.05), Color(0.42, 0.3, 0.12), Color(0.72, 0.64, 0.46)])
			_chain(room, Vector3(side * 2.9, 0, 6.6 + dz), side, rng)
			_candles(room, Vector3(-side * 2.9, 0, 8.2 + dz), look)
		"moon":
			_runner(room, 2.0, [Color(0.22, 0.02, 0.03), Color(0.5, 0.1, 0.08), Color(0.86, 0.76, 0.6)])
			_chain(room, Vector3(side * 2.9, 0, 6.6 + dz), side, rng)
			_candles(room, Vector3(-side * 2.9, 0, 8.2 + dz), look)
		"roof":
			LanternDress.put(P._place(room, Vector3(side * 2.9, 0, 8.2 + dz), false), "Rockets", Vector3.ZERO, 0.62, -side * 0.5)
			_candles(room, Vector3(-side * 2.9, 0, 7.4 + dz), look)
		"yule":
			_patch(room, Vector3(-4.6, 0, 7.4 + dz), Vector2(3.2, 4.2), "snow", rng)
			_patch(room, Vector3(4.6, 0, 6.2 + dz), Vector2(3.0, 3.6), "snow", rng)
			_candles(room, Vector3(side * 2.9, 0, 8.4 + dz), look)
		"ice":
			_chain(room, Vector3(side * 2.9, 0, 7.0 + dz), side, rng, true)
			_piece(room, Vector3(-side * 2.9, 0, 8.0 + dz), P._crystals(), 0.5, Color(0.5, 0.75, 1.0, 0.24))
		"ember", "furnace":
			_grate(room, Vector3(side * 2.9, 0, 6.8 + dz), look)
			_patch(room, Vector3(-side * 2.9, 0, 7.8 + dz), Vector2(2.8, 2.6), "cinders", rng)
		"fungus":
			_piece(room, Vector3(side * 2.9, 0, 7.2 + dz), P._mushroom_clump(), 0.45, Color(0.4, 0.9, 1.0, 0.15))
			_patch(room, Vector3(-side * 2.9, 0, 8.2 + dz), Vector2(2.2, 2.0), "spores", rng)
		"sand":
			_piece(room, Vector3(side * 2.9, 0, 7.4 + dz), P._jars(), 0.75, Color(0, 0, 0, 0))
			_candles(room, Vector3(-side * 2.9, 0, 8.0 + dz), look)
			_patch(room, Vector3(side * 4.6, 0, 5.6 + dz), Vector2(2.6, 3.4), "sand", rng)
		"water":
			_chain(room, Vector3(side * 2.9, 0, 7.0 + dz), side, rng)
			_candles(room, Vector3(-side * 2.9, 0, 8.2 + dz), look)
			_patch(room, Vector3(-side * 2.9, 0, 5.8 + dz), Vector2(2.6, 2.4), "weed", rng)
		"mine":
			_piece(room, Vector3(side * 2.9, 0, 7.6 + dz), P._ore_pile(), 0.6, Color(0.56, 0.5, 1.0, 0.24))
			_patch(room, Vector3(side * 2.9, 0, 6.6 + dz), Vector2(2.4, 2.2), "ore", rng)
			_candles(room, Vector3(-side * 2.9, 0, 8.0 + dz), look)
		"library":
			_piece(room, Vector3(side * 2.9, 0, 7.2 + dz), P._book_pile(), 0.6, Color(0, 0, 0, 0))
			_candles(room, Vector3(-side * 2.9, 0, 8.2 + dz), look)
		"foundry":
			_chain(room, Vector3(-side * 2.9, 0, 7.4 + dz), -side, rng)
			_piece(room, Vector3(side * 2.9, 0, 7.0 + dz), P._cog_pile(), 0.6, Color(1.0, 0.72, 0.3, 0.22))
		"abyss":
			_piece(room, Vector3(-side * 2.9, 0, 7.8 + dz), P._star_rubble(), 0.7, Color(0, 0, 0, 0))
			_ring(room, Vector3(side * 2.9, 0, 7.0 + dz), 1.8)
		"dial":
			_candles(room, Vector3(side * 2.9, 0, 8.0 + dz), look)
			_candles(room, Vector3(-side * 2.9, 0, 6.4 + dz), look)


## One of the place's own low pieces, shrunk so it never hides anyone, with a pool of its
## light round it when `glow` has any alpha.
static func _piece(room: Room, c: Vector3, mesh: ArrayMesh, k: float, glow: Color) -> void:
	c.x = clampf(c.x, -Room.HALF_W + 0.9, Room.HALF_W - 0.9)
	if mesh == null or not _clear(room, c, Vector2(1.6, 1.6)) or not _free(room, c, 0.9):
		return
	var n := P._place(room, c)
	var mi := P._mesh(n, mesh)
	mi.scale = Vector3.ONE * k
	P._no_shadow(n)
	if glow.a > 0.0:
		P._glow_pool(n, 3.2, glow)


## True when nothing of the room's pits lies under the rectangle (centre `c`, `size` x by z).
static func _clear(room: Room, c: Vector3, size: Vector2) -> bool:
	var nx := maxi(2, ceili(size.x / 0.5))
	var nz := maxi(2, ceili(size.y / 0.5))
	for i in nx + 1:
		for j in nz + 1:
			var p := c + Vector3((float(i) / nx - 0.5) * size.x, 0, (float(j) / nz - 0.5) * size.y)
			if room.pit_at(p, 0.15):
				return false
	return true


## No obstacle's foot within `r` of `p` (for the pieces that stand up off the floor).
static func _free(room: Room, p: Vector3, r: float) -> bool:
	for o: Dictionary in room.obstacles:
		var d: Vector3 = p - o.pos
		d.y = 0.0
		if d.length() < float(o.r) + r:
			return false
	return true


## A runner up the middle of the near half, from the near wall toward the seal, cut short
## where a pit comes into it (and left out when that leaves too little of it).
static func _runner(room: Room, w: float, cols: Array) -> void:
	var z1 := Room.HALF_L - 0.35
	var z0 := NEAR_Z + Room.near_dz()
	while z1 - z0 >= 3.0 and not _clear(room, Vector3(0, 0, (z0 + z1) * 0.5), Vector2(w, z1 - z0)):
		z0 += 0.5
	if z1 - z0 < 3.0:
		return
	var n := Node3D.new()
	n.position = Vector3(0, 0.012, (z0 + z1) * 0.5)
	room.add_child(n)
	var m := ShaderMaterial.new()
	m.shader = _rug_shader()
	m.set_shader_parameter("base", cols[0])
	m.set_shader_parameter("border", cols[1])
	m.set_shader_parameter("accent", cols[2])
	m.set_shader_parameter("size", Vector2(w, z1 - z0))
	U.floor_quad(n, Vector2(w, z1 - z0), m)


static var _rug: Shader

static func _rug_shader() -> Shader:
	if _rug == null:
		_rug = Shader.new()
		_rug.code = """shader_type spatial;
render_mode cull_back;
uniform vec4 base : source_color;
uniform vec4 border : source_color;
uniform vec4 accent : source_color;
uniform vec2 size = vec2(2.0, 6.0);
uniform float fringe = 0.14;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 m = UV * size;
	float endd = min(m.y, size.y - m.y);
	vec3 c = base.rgb;
	if (endd < fringe) {
		// the tassels at each end, ragged
		float strand = fract(m.x * 10.0);
		float len = fringe * (0.55 + 0.45 * hash(vec2(floor(m.x * 10.0), step(size.y * 0.5, m.y))));
		if (strand < 0.45 || endd < fringe - len) {
			discard;
		}
		c = mix(border.rgb, accent.rgb, 0.35);
	} else {
		vec2 q = vec2(m.x, m.y - fringe);
		vec2 inner = vec2(size.x, size.y - 2.0 * fringe);
		float edge = min(min(q.x, inner.x - q.x), min(q.y, inner.y - q.y));
		if (edge < 0.24) {
			c = border.rgb;
			if (edge > 0.08 && edge < 0.12) {
				c = accent.rgb;
			}
		} else {
			// diamonds down the runner, each in a band of the border colour
			vec2 d = vec2(q.x - inner.x * 0.5, mod(q.y - 0.2, 1.3) - 0.65);
			float k = abs(d.x) / max(inner.x * 0.5 - 0.3, 0.1) + abs(d.y) / 0.62;
			c = k < 0.5 ? accent.rgb : (k < 0.66 ? border.rgb : (k < 0.74 ? accent.rgb * 0.7 : base.rgb));
		}
	}
	// wear: patchy, darker along the edges, a worn track where feet go
	float n = noise(m * 2.6) * 0.6 + noise(m * 9.0) * 0.4;
	c *= 0.78 + 0.32 * n;
	c *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.5, abs(m.x - size.x * 0.5)));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
"""
	return _rug


## A soft-edged patch lying on the floor: snow blown in, spores, sand, cinders, weed, spilt ore.
static func _patch(room: Room, c: Vector3, size: Vector2, what: String, rng: RandomNumberGenerator) -> void:
	c.x = clampf(c.x, -Room.HALF_W + size.x * 0.35, Room.HALF_W - size.x * 0.35)
	if not _clear(room, c, size * 0.8):
		return
	var m := ShaderMaterial.new()
	m.shader = _patch_shader()
	m.set_shader_parameter("seed", rng.randf() * 50.0)
	var a: Color
	var b: Color
	var d := Color(0, 0, 0, 0)
	var glow := 0.0
	match what:
		"snow":
			a = Color(0.86, 0.9, 0.98, 0.95)
			b = Color(0.62, 0.72, 0.9)
			d = Color(1.0, 1.0, 1.0, 0.6)
			glow = 0.4
		"spores":
			a = Color(0.08, 0.28, 0.3, 0.8)
			b = Color(0.12, 0.42, 0.45)
			d = Color(0.5, 1.0, 0.95, 1.0)
			glow = 3.0
		"sand":
			a = Color(0.84, 0.68, 0.42, 0.9)
			b = Color(0.7, 0.52, 0.3)
		"cinders":
			a = Color(0.1, 0.08, 0.08, 0.9)
			b = Color(0.2, 0.16, 0.14)
			d = Color(1.0, 0.42, 0.1, 1.0)
			glow = 3.2
		"weed":
			a = Color(0.1, 0.2, 0.14, 0.85)
			b = Color(0.2, 0.3, 0.12)
			d = Color(0.4, 1.0, 0.85, 0.7)
			glow = 1.6
		_:   # "ore": crushed rock and chips of the Mine's crystal
			a = Color(0.2, 0.17, 0.2, 0.9)
			b = Color(0.3, 0.26, 0.28)
			d = Color(0.56, 0.5, 1.0, 1.0)
			glow = 2.2
	m.set_shader_parameter("col_a", a)
	m.set_shader_parameter("col_b", b)
	m.set_shader_parameter("dot_col", d)
	m.set_shader_parameter("glow", glow)
	var n := Node3D.new()
	n.position = c + Vector3(0, 0.01, 0)
	n.rotation.y = rng.randf_range(-0.4, 0.4)
	room.add_child(n)
	U.floor_quad(n, size, m)


static var _patch_sh: Shader

static func _patch_shader() -> Shader:
	if _patch_sh == null:
		_patch_sh = Shader.new()
		_patch_sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform vec4 col_a : source_color;
uniform vec4 col_b : source_color;
uniform vec4 dot_col : source_color = vec4(0.0);
uniform float seed = 0.0;
uniform float glow = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float n = noise(UV * 4.0 + seed) * 0.6 + noise(UV * 11.0 - seed) * 0.4;
	float r = length(d) + (n - 0.5) * 0.75;
	float mask = 1.0 - smoothstep(0.45, 0.85, r);
	vec3 c = mix(col_a.rgb, col_b.rgb, smoothstep(0.3, 0.75, noise(UV * 8.0 + seed * 1.7)));
	// thicker in the middle: lighter there
	c *= 0.85 + 0.25 * (1.0 - smoothstep(0.0, 0.8, r));
	vec2 g = UV * 15.0;
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5 - (vec2(hash(cell + 3.1), hash(cell + 7.7)) - 0.5) * 0.5;
	float dm = step(0.84, hash(cell + seed)) * (1.0 - smoothstep(0.07, 0.15, length(f))) * step(r, 0.75);
	c = mix(c, dot_col.rgb, dm * dot_col.a);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
	EMISSION = dot_col.rgb * dm * glow;
	ALPHA = mask * col_a.a;
}
"""
	return _patch_sh


## A chain lying where it fell, coiled round on itself at one end, a shackle at the other.
static func _chain(room: Room, c: Vector3, side: float, rng: RandomNumberGenerator, frost := false) -> void:
	c.x = clampf(c.x, -Room.HALF_W + 1.0, Room.HALF_W - 1.0)
	if not _clear(room, c, Vector2(2.6, 2.6)) or not _free(room, c, 1.0):
		return
	var key := "near_chain_frost" if frost else "near_chain"
	if not P._baked.has(key):
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.62, 0.7, 0.78) if frost else Color(0.42, 0.38, 0.34)
		iron.metallic = 0.6
		iron.roughness = 0.5 if frost else 0.42
		var torus := TorusMesh.new()
		torus.inner_radius = 0.07
		torus.outer_radius = 0.12
		torus.rings = 8
		torus.ring_segments = 5
		var parts := []
		# the links along a curve that winds once round into a coil
		var pts: Array[Vector3] = []
		for i in 22:
			var t := float(i) / 21.0
			var ang := t * 4.2
			var rad := lerpf(1.25, 0.35, t * t)
			pts.append(Vector3(cos(ang) * rad - 0.4, 0.0, sin(ang) * rad * 0.8))
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := (b - a).normalized()
			var yaw := atan2(dir.x, dir.z)
			var basis := Basis(Vector3.UP, yaw)
			if i % 2 == 1:
				basis = basis * Basis(Vector3.FORWARD, PI / 2)   # every other link on its edge
			var at := (a + b) * 0.5 + Vector3(0, 0.12 if i % 2 == 1 else 0.03, 0)
			parts.append([torus, P._xf(at, Vector3(1.0, 1.0, 1.55), basis), iron])
		# the shackle at the loose end
		var shackle := TorusMesh.new()
		shackle.inner_radius = 0.16
		shackle.outer_radius = 0.24
		shackle.rings = 10
		shackle.ring_segments = 5
		parts.append([shackle, P._xf(pts[0] + Vector3(-0.05, 0.04, -0.2), Vector3.ONE), iron])
		P._baked[key] = P._bake(parts)
	var n := Node3D.new()
	n.position = c
	n.rotation.y = rng.randf_range(0.0, TAU)
	n.scale = Vector3(side * 1.5, 1.5, 1.5)
	room.add_child(n)
	P._no_shadow(P._mesh(n, P._baked[key]))


## A floor grate over a glowing pit: the near half's own light in the Ember Catacomb.
static func _grate(room: Room, c: Vector3, look: Dictionary) -> void:
	if not _clear(room, c, Vector2(2.0, 2.0)) or not _free(room, c, 1.1):
		return
	if not P._baked.has("near_grate"):
		var iron := U.mat(Color(0.12, 0.1, 0.1), 0.45)
		var parts := []
		for s in [-1.0, 1.0]:
			parts.append([P._cube(), P._xf(Vector3(s * 0.75, 0.04, 0), Vector3(0.12, 0.08, 1.62)), iron])
			parts.append([P._cube(), P._xf(Vector3(0, 0.04, s * 0.75), Vector3(1.62, 0.08, 0.12)), iron])
		for i in 5:
			var x := (i - 2) * 0.27
			parts.append([P._cube(), P._xf(Vector3(x, 0.05, 0), Vector3(0.06, 0.06, 1.5)), iron])
			parts.append([P._cube(), P._xf(Vector3(0, 0.035, x), Vector3(1.5, 0.05, 0.05)), iron])
		P._baked["near_grate"] = P._bake(parts)
	var n := Node3D.new()
	n.position = c
	n.rotation.y = 0.15
	room.add_child(n)
	var hot := Color(1.0, 0.36, 0.06) if P._furnace() else Color(1.0, 0.46, 0.1)
	U.floor_quad(n, Vector2(1.5, 1.5), U.mat(Color(hot.r * 0.85, hot.g * 0.5, hot.b * 0.4), 0.9, 1.5), Vector3(0, 0.006, 0))
	P._no_shadow(P._mesh(n, P._baked["near_grate"]))
	P._glow_pool(n, 3.6, Color(hot.r, hot.g * 0.8, hot.b, 0.3))
	Fx.flame(n, Vector2(0.35, 0.45), Vector3(0.3, 0.05, -0.2))


## Candles stood on the floor in a little cluster, their light on the stones.
static func _candles(room: Room, c: Vector3, look: Dictionary) -> void:
	c.x = clampf(c.x, -Room.HALF_W + 0.8, Room.HALF_W - 0.8)
	if not _clear(room, c, Vector2(1.2, 1.2)) or not _free(room, c, 0.7):
		return
	if not P._baked.has("near_candles"):
		var parts := []
		var wax := U.mat(Color(0.86, 0.8, 0.66), 0.7)
		var flame := U.mat(Color(1.0, 0.7, 0.3), 0.9, 3.0)
		var spots := [Vector3(0, 0, 0), Vector3(0.22, 0, 0.1), Vector3(-0.18, 0, 0.16), Vector3(0.05, 0, -0.22), Vector3(-0.3, 0, -0.1)]
		var hs := [0.42, 0.28, 0.2, 0.32, 0.14]
		for i in spots.size():
			var h: float = hs[i]
			parts.append([P._cone(0.06, 0.07, h, 6), P._xf(spots[i] + Vector3(0, h * 0.5, 0), Vector3.ONE), wax])
			parts.append([P._knob(), P._xf(spots[i] + Vector3(0, h + 0.05, 0), Vector3(0.035, 0.07, 0.035)), flame])
		P._baked["near_candles"] = P._bake(parts)
	var n := Node3D.new()
	n.position = c
	n.scale = Vector3.ONE * 1.4
	room.add_child(n)
	P._no_shadow(P._mesh(n, P._baked["near_candles"]))
	var tc: Color = look.get("torch", Color(1.0, 0.65, 0.35))
	P._glow_pool(n, 2.6, Color(tc.r, tc.g * 0.85, tc.b * 0.6, 0.34))
	LowGlow.halo(n, Vector3(0, 0.45, 0), 1.5, Color(tc.r, tc.g * 0.8, tc.b * 0.5, 0.55))   # (v633: Low)


## A ring of pale moonstone let into the floor, gold rings round it and stars in it (the
## Starfall Abyss).
static func _ring(room: Room, c: Vector3, d: float) -> void:
	c.x = clampf(c.x, -Room.HALF_W + d * 0.6, Room.HALF_W - d * 0.6)
	if not _clear(room, c, Vector2(d, d)):
		return
	var m := ShaderMaterial.new()
	m.shader = _ring_shader()
	m.set_shader_parameter("seed", c.x * 3.0 + c.z)
	var n := Node3D.new()
	n.position = c + Vector3(0, 0.012, 0)
	room.add_child(n)
	U.floor_quad(n, Vector2(d, d), m)
	P._glow_pool(n, d * 1.5, Color(0.55, 0.6, 1.0, 0.18))


static var _ring_sh: Shader

static func _ring_shader() -> Shader:
	if _ring_sh == null:
		_ring_sh = Shader.new()
		_ring_sh.code = """shader_type spatial;
render_mode cull_back;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float r = length(d);
	if (r > 1.0) {
		discard;
	}
	// pale moonstone, so it reads as an inlay in the floor, not one more hole into the void
	vec3 c = vec3(0.34, 0.34, 0.44);
	vec3 em = vec3(0.0);
	float band = (1.0 - smoothstep(0.015, 0.04, abs(r - 0.9))) + (1.0 - smoothstep(0.01, 0.03, abs(r - 0.78)));
	c = mix(c, vec3(0.86, 0.74, 0.46), clamp(band, 0.0, 1.0));
	// stars inside the inner ring, twinkling
	vec2 g = d * 6.0 + seed;
	vec2 cell = floor(g);
	vec2 f = fract(g) - 0.5 - (vec2(hash(cell + 1.3), hash(cell + 4.1)) - 0.5) * 0.6;
	float star = step(0.7, hash(cell)) * (1.0 - smoothstep(0.03, 0.09, length(f))) * step(r, 0.74);
	em += vec3(1.0, 0.9, 0.65) * star * (0.7 + 0.3 * sin(TIME * 2.0 + hash(cell) * 30.0));
	c *= 0.8 + 0.25 * (1.0 - r);
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	EMISSION = em * 2.4 + vec3(0.45, 0.36, 0.18) * clamp(band, 0.0, 1.0) * 0.5;
}
"""
	return _ring_sh


static func _at(room: Room, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	room.add_child(n)
	return n


# ---------------------------------------------------------------- the frame

## An arcade of the place's own pillars just past the near wall, a beam of its trim along
## their tops and its stone between them, so the strip under the buttons is the near side of
## the room.
static func _frame(room: Room, kind: String, look: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "NearFrame"
	room.add_child(holder)
	room.near_frame = holder
	var z := Room.HALF_L + Room.PARAPET_D + FRAME_Z
	var wall := room._wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(look.trim, 0.85)
	var first := room.get_child_count()
	for x: float in FRAME_XS:
		room._pillar_body(Vector3(x, 0, z), wall)
	# the pillars were built on the room; they go into the frame, so it can be hidden whole
	var made: Array[Node] = []
	for i in range(first, room.get_child_count()):
		made.append(room.get_child(i))
	for c in made:
		c.reparent(holder)
		if c is Node3D:
			(c as Node3D).scale *= FRAME_H / (Room.WALL_H + 0.4)
	# a beam of the place's stone along their tops, trimmed: seen from the camera it lies
	# just under the near wall, and the pillars stand down from it to the bottom of the screen
	var w := Room.HALF_W * 2 + 2.0
	U.box(holder, Vector3(w, 0.34, 0.62), wall, Vector3(0, FRAME_H + 0.17, z))
	U.box(holder, Vector3(w + 0.1, 0.1, 0.72), trim, Vector3(0, FRAME_H + 0.37, z))
	match kind:
		"roof":
			var e := P._place(room, Vector3(0, FRAME_H + 0.42, z), false)
			e.reparent(holder)
			P._mesh(e, LanternDress.near_eave(w * 0.5))
		"bone", "moon":
			for x: float in [-4.5, 0.0, 4.5]:
				var s := P._place(room, Vector3(x, FRAME_H + 0.42, z), false)
				s.reparent(holder)
				P._mesh(s, P._skull_pile(false)).scale = Vector3.ONE * 0.55
		"ice":
			for x: float in [-4.5, 0.0, 4.5]:
				var s := P._place(room, Vector3(x, FRAME_H, z - 0.32), false)
				s.reparent(holder)
				s.rotation.y = -PI / 2
				P._mesh(s, P._icicles()).scale = Vector3.ONE * 0.7
	P._no_shadow(holder)
