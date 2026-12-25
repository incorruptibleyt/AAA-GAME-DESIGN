class_name GroundKit
extends RefCounted
## Version 703 (12-critic review of 686, fix 6: "empty foreground: below the hero there is
## usually only floor tiles and a grate or a pad ... give each place two or three of its own
## prop kits that fill the near half of the room (machinery and rails in the Foundry, floating
## rock islands in the Abyss, sand drifts and broken statues in the Tomb)"): the near half, where
## the hero comes in and fights, gets the place's own ground. Every piece lies flat or stands
## below the knee, so nothing hides anyone and nothing changes the way through the room; it
## keeps to the middle 7 m (further out the run camera never shows it) and off the pits:
##  - Frozen Ossuary: a frozen-over pool with a skeleton locked in the ice, snowdrifts.
##  - Ember Catacomb (and the furnaces): glowing veins of lava cracking the floor, a slag heap.
##  - Glowcap Grotto: a carpet of moss crossed by thick roots, glowing buttons on it.
##  - Sandfall Tomb: sand drifts spilling over the floor, a fallen statue's face and drums of a
##    toppled column half in the sand.
##  - Drowned Vault: flood puddles with rings running over them, a fallen anchor.
##  - Amethyst Mine: a rail track with a flat ore wagon, crystal chips spilled round it.
##  - Haunted Library: pages scattered over the floor, a fallen book open, its runes glowing.
##  - Clockwork Foundry: rails set in iron plates with a flatcar of cogs, an oil slick.
##  - Starfall Abyss: cracks of starlight in the floor, little rock islands floating at knee
##    height over them.
## The Bone Crypt keeps its runner and grave slabs (v277).

const P = preload("res://scripts/props.gd")
const NEAR_Z0 := 3.4
const NEAR_Z1 := 9.3
const HALF_X := 3.4

static var _baked := {}


static func dress(room: Room, kind: String, rng: RandomNumberGenerator) -> void:
	match kind:
		"ice":
			# (the skeleton lies in the frozen pool itself, under its ice)
			var pool := _spot(room, rng, Vector2(3.2, 2.4))
			_decal(room, pool, Vector2(3.2, 2.4), "frost", rng)
			if pool != Vector3.INF:
				_put(room, _frozen_bones(), pool + Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.2, 0.2)), rng.randf_range(-0.5, 0.5))
			_decal(room, _spot(room, rng, Vector2(2.6, 2.0)), Vector2(2.6, 2.0), "drift", rng, Color(0.66, 0.76, 0.9, 0.72))
		"ember", "furnace":
			_decal(room, _spot(room, rng, Vector2(4.0, 3.2)), Vector2(4.0, 3.2), "veins", rng, Color(1.0, 0.42, 0.08))
			_decal(room, _spot(room, rng, Vector2(3.0, 2.4)), Vector2(3.0, 2.4), "veins", rng, Color(1.0, 0.5, 0.12))
			_lay(room, rng, _slag(), 1.0, 0.0)
		"fungus":
			_decal(room, _spot(room, rng, Vector2(4.0, 3.0)), Vector2(4.0, 3.0), "moss", rng, Color(0.08, 0.17, 0.09))   # (round-2 fix 4: darker, as the floor got more light; the lime carpet was the brightest thing on the floor)
			_lay(room, rng, _roots(), 2.2, 0.0)
			_lay(room, rng, _roots(), 2.2, 0.0)
		"sand":
			_decal(room, _spot(room, rng, Vector2(4.2, 3.0)), Vector2(4.2, 3.0), "drift", rng, Color(0.6, 0.48, 0.3, 0.5))   # (v703 check: brighter sand read as a pool of light; round-2 fix 4: fainter, it read as a dust cloud over the fight)
			_lay(room, rng, _statue_face(), 1.6, 0.0, 1.35)   # (v703 check: too small to read)
			_lay(room, rng, _drums(), 1.9, 0.0, 1.25)
		"water":
			_decal(room, _spot(room, rng, Vector2(3.4, 2.6)), Vector2(3.4, 2.6), "puddle", rng, Color(0.05, 0.16, 0.17))
			_decal(room, _spot(room, rng, Vector2(2.4, 1.8)), Vector2(2.4, 1.8), "puddle", rng, Color(0.05, 0.16, 0.17))
			_lay(room, rng, _anchor(), 1.3, 0.0)
		"mine":
			_track(room, rng, _ore_wagon(), Color(0.56, 0.5, 1.0))
		"library":
			_decal(room, _spot(room, rng, Vector2(4.0, 3.0)), Vector2(4.0, 3.0), "pages", rng, Color(0.86, 0.8, 0.66))
			_lay(room, rng, _open_book(), 0.9, 0.0)
		"foundry":
			_track(room, rng, _flatcar(), Color(1.0, 0.62, 0.25))
			_decal(room, _spot(room, rng, Vector2(2.6, 2.0)), Vector2(2.6, 2.0), "oil", rng, Color(0.12, 0.09, 0.06))   # (Dec 9: was near-black 0.03, read as a hole)
		"abyss":
			_decal(room, _spot(room, rng, Vector2(4.0, 3.2)), Vector2(4.0, 3.2), "stars", rng, Color(0.7, 0.75, 1.0))
			for k in 3:
				_lay(room, rng, _pebbles(k), 1.0, 0.0)


## A free spot in the near half for something `size` big (x across, z along), or INF.
static func _spot(room: Room, rng: RandomNumberGenerator, size: Vector2) -> Vector3:
	for t in 24:
		var c := Vector3(rng.randf_range(-HALF_X + size.x * 0.4, HALF_X - size.x * 0.4), 0, Room.near_dz() + rng.randf_range(NEAR_Z0 + size.y * 0.4, NEAR_Z1 - size.y * 0.4))
		if NearDress._clear(room, c, size * 0.85) and _taken_free(c, size, 2):
			_taken.append(Rect2(c.x - size.x * 0.5, c.z - size.y * 0.5, size.x, size.y))
			return c
	return Vector3.INF


static var _taken: Array[Rect2] = []

static func _taken_free(c: Vector3, size: Vector2, skip := 0) -> bool:
	var r := Rect2(c.x - size.x * 0.5, c.z - size.y * 0.5, size.x, size.y).grow(-0.3)
	for i in range(skip, _taken.size()):
		if _taken[i].intersects(r):
			return false
	return true


## Call once per room before dress (forgets the last room's spots). NearDress's own pieces
## stand about 2.9 m out on both sides from 5.6 m on: kept clear for them.
static func begin() -> void:
	_taken.clear()
	_veins.clear()
	_taken.append(Rect2(-HALF_X - 0.5, 5.6 + Room.near_dz(), 1.9, 4.2))
	_taken.append(Rect2(1.6, 5.6 + Room.near_dz(), 1.9, 4.2))


## A piece laid at `at` (a spot already found), turned `yaw`.
static func _put(room: Room, mesh: Mesh, at: Vector3, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(mi)


## A piece of the kit laid at a free spot `rad` round, clear of every obstacle.
static func _lay(room: Room, rng: RandomNumberGenerator, mesh: Mesh, rad: float, y: float, sc := 1.0) -> void:
	for t in 24:
		var c := Vector3(rng.randf_range(-HALF_X + rad * 0.5, HALF_X - rad * 0.5), 0, Room.near_dz() + rng.randf_range(NEAR_Z0 + rad * 0.5, NEAR_Z1 - rad * 0.5))
		if NearDress._clear(room, c, Vector2(rad, rad)) and NearDress._free(room, c, rad * 0.5) and _taken_free(c, Vector2(rad, rad) * 0.7):
			_taken.append(Rect2(c.x - rad * 0.35, c.z - rad * 0.35, rad * 0.7, rad * 0.7))
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.position = c + Vector3.UP * y
			mi.rotation.y = rng.randf() * TAU
			mi.scale = Vector3.ONE * sc
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			room.add_child(mi)
			return


# ------------------------------------------------------------------------------------ decals

static var _decal_sh: Shader
## This room's painted lava veins (hard-pass fix 4a: the Cinder Colossus cools them, see cool_veins).
static var _veins: Array[ShaderMaterial] = []


## Hard-pass fix 4a: two fresh critics took the Ember floor's painted lava veins for the
## Cinder Colossus's live cracks. In its fight they go cold (charred black lines, no glow), so
## the only lava glowing on the floor is lava that burns.
static func cool_veins() -> void:
	for m in _veins:
		if m:
			m.set_shader_parameter("cool", 1.0)

static func _decal(room: Room, c: Vector3, size: Vector2, mode: String, rng: RandomNumberGenerator, col := Color.WHITE) -> void:
	if c == Vector3.INF:
		return
	if _decal_sh == null:
		_decal_sh = Shader.new()
		_decal_sh.code = DECAL_CODE
	var m := ShaderMaterial.new()
	m.shader = _decal_sh
	m.set_shader_parameter("mode", ["frost", "drift", "veins", "moss", "puddle", "pages", "oil", "stars"].find(mode))
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("seed", rng.randf() * 40.0)
	m.set_shader_parameter("size", size)
	if mode == "veins":
		_veins.append(m)
	var q := U.floor_quad(room, size, m, c + Vector3.UP * 0.016)
	q.rotation.y = rng.randf_range(-0.25, 0.25)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


const DECAL_CODE := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform int mode = 0;
uniform vec4 col : source_color = vec4(1.0);
uniform float seed = 0.0;
uniform vec2 size = vec2(3.0, 2.0);
uniform float cool = 0.0;   // (veins: 1 = gone cold, charred lines with no glow)

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1) * 0.3 + noise(p * 4.3) * 0.15; }
// distance to the nearest crack of a cell pattern (voronoi edges)
float cracks(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 17.3));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 m = (UV - 0.5) * size;           // metres from the middle
	vec2 w = m + vec2(seed);
	// a soft, ragged outline: an oval eaten at by noise
	vec2 e = m / (size * 0.5);
	float r = length(e) + (fbm(w * 1.3) - 0.5) * 0.55;
	float a = 1.0 - smoothstep(0.62, 0.95, r);
	vec3 c = col.rgb;
	vec3 em = vec3(0.0);
	float rough = 0.85;
	float spec = 0.5;
	if (mode == 0) {          // frost: an ice sheet over black water, cracked, glossy
		float k = cracks(w * 1.4);
		c = mix(vec3(0.16, 0.3, 0.42), vec3(0.62, 0.82, 0.95), smoothstep(0.0, 0.9, fbm(w * 2.0)) * 0.6);
		c = mix(c, vec3(0.92, 0.97, 1.0), 1.0 - smoothstep(0.02, 0.06, k));
		em = vec3(0.1, 0.25, 0.4) * 0.6;
		rough = 0.08;
		a *= 0.92;
	} else if (mode == 1) {   // drift: sand or snow blown into ripples
		// (v703 check: a soft even patch read as a cloud; now wind ripples with dark troughs, a
		// crisp ragged edge, and see-through where it thins)
		float rip = sin(w.x * 9.0 + fbm(w * 1.5) * 6.0) * 0.5 + 0.5;
		c = col.rgb * (0.62 + 0.5 * rip) * (0.85 + 0.25 * fbm(w * 3.0));
		a *= smoothstep(0.42, 0.52, fbm(vec2(w.x * 0.7, w.y * 1.8)) + 0.12) * col.a * (0.75 + 0.25 * rip);
	} else if (mode == 2) {   // veins: the floor cracked over lava
		float k = cracks(w * 1.1);
		float v = 1.0 - smoothstep(0.015, 0.07, k);
		float pulse = 0.75 + 0.25 * sin(TIME * 1.6 + fbm(w) * 6.0);
		c = mix(vec3(0.05, 0.035, 0.03), mix(col.rgb, vec3(0.02, 0.014, 0.01), cool), v);
		em = col.rgb * v * 2.6 * pulse * (1.0 - cool);
		a *= max(v, 0.55 * (1.0 - smoothstep(0.08, 0.2, k)));
	} else if (mode == 3) {   // moss: a deep green carpet, glowing buttons on it
		float f = fbm(w * 2.5);
		c = col.rgb * (0.45 + 0.9 * f);
		// (v703 check: an even green haze read as smoke; now clumps with crisp edges)
		a *= smoothstep(0.4, 0.47, fbm(w * 1.2));
		vec2 g = fract(w * 1.7) - 0.5;
		float dotm = (1.0 - smoothstep(0.05, 0.09, length(g))) * step(0.72, hash(floor(w * 1.7)));
		c = mix(c, vec3(0.6, 1.0, 0.85), dotm);
		em = vec3(0.4, 1.0, 0.8) * dotm * 1.0;
		a *= 0.95;
	} else if (mode == 4) {   // puddle: dark water with rings running over it
		vec2 cc = vec2(hash(vec2(floor(TIME * 0.5), seed)), hash(vec2(seed, floor(TIME * 0.5)))) - 0.5;
		float d = length(m - cc * size * 0.6);
		float ring = sin(d * 14.0 - TIME * 4.0) * (1.0 - smoothstep(0.0, 1.2, d)) * (1.0 - fract(TIME * 0.5));
		c = col.rgb + vec3(0.25, 0.4, 0.42) * max(ring, 0.0) * 0.6;
		rough = 0.05;
		spec = 0.9;
		a *= 0.86;
	} else if (mode == 5) {   // pages: loose sheets lying over each other
		float best = 0.0;
		for (int k = 0; k < 14; k++) {
			float fk = float(k);
			vec2 at = (vec2(hash(vec2(fk, seed)), hash(vec2(seed, fk))) - 0.5) * size * 0.85;
			float ang = hash(vec2(fk * 3.1, seed)) * 6.283;
			vec2 q = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * (m - at);
			float in_p = step(abs(q.x), 0.16) * step(abs(q.y), 0.21);
			if (in_p > 0.5) {
				best = 0.75 + 0.25 * hash(vec2(fk, 7.0));
				// lines of writing
				best *= 1.0 - 0.25 * step(0.6, fract(q.y * 18.0)) * step(abs(q.x), 0.12);
			}
		}
		c = col.rgb * best;
		a = step(0.01, best) * (1.0 - smoothstep(0.85, 1.0, r));
	} else if (mode == 6) {   // oil: a dark glossy slick
		// (v709, 12-critic review of 708, critic E: the rainbow sheen went below black in places
		// and read as a broken red, green and blue texture under the hero. Now it is a dark
		// pool, deeper in its middle, with a faint cold gleam drifting over it.)
		// (Dec 9, 40-critic review of build 759: "pitch-black void puddles read as holes in the
		// floor". Now it is see-through brown oil: the plates show through it, its edge catches
		// the light as a wet rim, and a warm gleam slides over its middle.)
		float s = fbm(w * 1.8 + TIME * 0.03);
		float deep = smoothstep(0.2, 0.75, a);
		float rim = smoothstep(0.02, 0.12, a) * (1.0 - smoothstep(0.14, 0.3, a));
		c = col.rgb * (0.8 + 0.45 * s) * (1.0 - 0.25 * deep);
		c += vec3(0.2, 0.17, 0.12) * rim;
		c += vec3(0.16, 0.14, 0.1) * smoothstep(0.6, 0.8, s) * deep;
		rough = 0.08;
		spec = 0.9;
		a *= 0.62 + 0.18 * deep;
	} else {                  // stars: the floor cracked open on the starry void
		float k = cracks(w * 0.9);
		float v = 1.0 - smoothstep(0.02, 0.08, k);
		float tw = step(0.985, hash(floor(w * 22.0))) * (0.6 + 0.4 * sin(TIME * 3.0 + hash(floor(w * 22.0)) * 30.0));
		c = mix(vec3(0.02, 0.015, 0.05), col.rgb, v);
		em = col.rgb * (v * 1.8 + tw * 2.5 * (1.0 - smoothstep(0.1, 0.25, k)));
		a *= max(v, (1.0 - smoothstep(0.08, 0.22, k)) * 0.85);
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = rough;
	SPECULAR = spec;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""


# ------------------------------------------------------------------------------------ pieces

static func _frozen_bones() -> ArrayMesh:
	if _baked.has("frozen_bones"):
		return _baked["frozen_bones"]
	var bone := U.mat(Color(0.8, 0.86, 0.92), 0.7)
	var dark := U.mat(Color(0.1, 0.15, 0.22), 0.8)
	var ice := P._clear_ice()
	var parts := []
	# a skeleton lying on its back...
	P._skull(parts, Vector3(-0.5, 0.06, 0), 0.32, Vector3(-1, 0.6, 0), bone, dark)
	parts.append([P._cone(0.025, 0.025, 0.7, 5), P._xf(Vector3(-0.05, 0.06, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), bone])
	for k in 4:
		parts.append([P._hoop(0.12 - k * 0.012, 0.012), P._xf(Vector3(-0.32 + k * 0.08, 0.06, 0), Vector3(1, 1, 1), Basis(Vector3.FORWARD, PI * 0.5)), bone])
	for s: float in [-1.0, 1.0]:
		parts.append([P._cone(0.02, 0.02, 0.5, 5), P._xf(Vector3(0.45, 0.05, s * 0.09), Vector3.ONE, Basis(Vector3.UP, s * 0.12) * Basis(Vector3.FORWARD, PI * 0.5)), bone])
		parts.append([P._cone(0.018, 0.018, 0.42, 5), P._xf(Vector3(-0.25, 0.05, s * 0.24), Vector3.ONE, Basis(Vector3.UP, s * 0.7) * Basis(Vector3.FORWARD, PI * 0.5)), bone])
	# ...locked in a slab of clear ice
	parts.append([P._cone(0.62, 0.66, 0.14, 8), P._xf(Vector3(-0.05, 0.07, 0), Vector3(1.45, 1, 0.75)), ice])
	_baked["frozen_bones"] = P._bake(parts)
	return _baked["frozen_bones"]


static func _slag() -> ArrayMesh:
	if _baked.has("slag"):
		return _baked["slag"]
	var crust := U.mat(Color(0.08, 0.06, 0.055), 0.95)
	var hot := U.mat(Color(1.0, 0.45, 0.1), 0.5, 2.2)
	var parts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 81
	for k in 6:
		var a := k * 1.05 + rng.randf() * 0.4
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.1, 0.38)
		P._rock(parts, at + Vector3(0, 0.06, 0), Vector3(0.16, 0.09, 0.14) * rng.randf_range(0.8, 1.3), Basis(Vector3.UP, a), crust)
	parts.append([P._cone(0.34, 0.4, 0.03, 9), P._xf(Vector3(0, 0.015, 0), Vector3.ONE), hot])
	_baked["slag"] = P._bake(parts)
	return _baked["slag"]


static func _roots() -> ArrayMesh:
	if _baked.has("roots"):
		return _baked["roots"]
	var bark := U.mat(Color(0.4, 0.29, 0.19), 0.9)   # (v703 check: dark thin roots vanished on the dark floor)
	var moss := U.mat(Color(0.3, 0.8, 0.75), 0.6, 1.2)
	var parts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	# a thick root snaking over the floor, branching twice, half sunk into it
	for br in 3:
		var p := Vector3(-0.9 + br * 0.3, 0.0, (br - 1) * 0.25)
		var dir := Vector3(1, 0, (br - 1) * 0.3).normalized()
		var r := 0.15 - br * 0.03
		for k in 7 - br * 2:
			dir = (Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * dir).normalized()
			var q := p + dir * 0.34
			P._rod_part(parts, p + Vector3(0, r * 0.5, 0), q + Vector3(0, r * 0.45, 0), r, bark)
			if k % 3 == 1:
				parts.append([P._knob(), P._xf((p + q) * 0.5 + Vector3(0, r * 0.9, 0), Vector3(r * 1.1, r * 0.4, r * 1.1)), moss])
			p = q
			r *= 0.88
	_baked["roots"] = P._bake(parts)
	return _baked["roots"]


static func _statue_face() -> ArrayMesh:
	if _baked.has("statue_face"):
		return _baked["statue_face"]
	var stone := P._tomb_mat("stone")
	var dark := P._tomb_mat("stone_dark")
	var lapis := P._tomb_mat("lapis")
	var gold := P._tomb_mat("gold")
	var parts := []
	# a pharaoh's stone face lying on its back, sunk in the sand to the ears
	parts.append([P._sphere(), P._xf(Vector3(0, 0.0, 0), Vector3(0.42, 0.18, 0.5)), stone])
	for s: float in [-1.0, 1.0]:
		parts.append([P._sphere(), P._xf(Vector3(s * 0.15, 0.15, -0.08), Vector3(0.07, 0.03, 0.04)), dark])   # eyes
		parts.append([P._cube(), P._xf(Vector3(s * 0.34, 0.04, 0.1), Vector3(0.12, 0.08, 0.5), Basis(Vector3.UP, s * 0.15)), lapis])   # headdress lappets
	parts.append([P._cube(), P._xf(Vector3(0, 0.17, 0.05), Vector3(0.06, 0.05, 0.14)), stone])   # nose
	parts.append([P._cube(), P._xf(Vector3(0, 0.15, 0.2), Vector3(0.14, 0.02, 0.03)), dark])   # mouth
	parts.append([P._cone(0.03, 0.05, 0.22, 6), P._xf(Vector3(0, 0.1, 0.45), Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5)), gold])   # beard
	parts.append([P._cube(), P._xf(Vector3(0, 0.12, -0.38), Vector3(0.5, 0.06, 0.1)), gold])   # brow band
	_baked["statue_face"] = P._bake(parts)
	return _baked["statue_face"]


static func _drums() -> ArrayMesh:
	if _baked.has("drums"):
		return _baked["drums"]
	var stone := P._tomb_mat("stone")
	var ochre := P._tomb_mat("ochre")
	var parts := []
	# two drums of a toppled column lying on their sides, the second rolled askew
	parts.append([P._cone(0.24, 0.24, 0.5, 12), P._xf(Vector3(-0.3, 0.2, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), stone])
	parts.append([P._cone(0.245, 0.245, 0.06, 12), P._xf(Vector3(-0.3, 0.2, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), ochre])
	parts.append([P._cone(0.23, 0.23, 0.46, 12), P._xf(Vector3(0.35, 0.19, 0.12), Vector3.ONE, Basis(Vector3.UP, 0.5) * Basis(Vector3.FORWARD, PI * 0.5)), stone])
	_baked["drums"] = P._bake(parts)
	return _baked["drums"]


static func _anchor() -> ArrayMesh:
	if _baked.has("anchor"):
		return _baked["anchor"]
	var iron := U.mat(Color(0.2, 0.22, 0.22), 0.6)
	var rust := U.mat(Color(0.34, 0.18, 0.1), 0.9)
	var weed := U.mat(Color(0.12, 0.32, 0.22), 0.9, 0.2)
	var parts := []
	# lying flat: the shank along X, the stock across it, the arms curling up at the crown
	parts.append([P._cone(0.04, 0.05, 1.0, 8), P._xf(Vector3(0, 0.05, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), iron])
	parts.append([P._cone(0.03, 0.03, 0.7, 6), P._xf(Vector3(-0.42, 0.05, 0), Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5)), rust])
	parts.append([P._hoop(0.09, 0.025), P._xf(Vector3(-0.56, 0.03, 0), Vector3.ONE), iron])
	for s: float in [-1.0, 1.0]:
		parts.append([P._cone(0.035, 0.045, 0.42, 6), P._xf(Vector3(0.42, 0.06, s * 0.16), Vector3.ONE, Basis(Vector3.UP, s * 0.9) * Basis(Vector3.FORWARD, PI * 0.5)), iron])
		parts.append([P._cone(0.0, 0.07, 0.14, 4), P._xf(Vector3(0.3, 0.06, s * 0.33), Vector3.ONE, Basis(Vector3.UP, s * 2.4) * Basis(Vector3.FORWARD, PI * 0.5)), iron])
	parts.append([P._knob(), P._xf(Vector3(0.1, 0.09, 0.02), Vector3(0.18, 0.04, 0.08)), weed])
	_baked["anchor"] = P._bake(parts)
	return _baked["anchor"]


## Rails across the near half with a wagon standing on them, laid where they fit.
static func _track(room: Room, rng: RandomNumberGenerator, wagon: ArrayMesh, chip: Color) -> void:
	for t in 16:
		var z := Room.near_dz() + rng.randf_range(NEAR_Z0 + 0.6, NEAR_Z1 - 0.6)
		var c := Vector3(0, 0, z)
		if not NearDress._clear(room, c, Vector2(6.8, 0.9)) or not _taken_free(c, Vector2(6.8, 0.9)):
			continue
		_taken.append(Rect2(-3.4, z - 0.45, 6.8, 0.9))
		var mi := MeshInstance3D.new()
		mi.mesh = _rails()
		mi.position = c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(mi)
		var x := rng.randf_range(-2.2, 2.2)
		if NearDress._free(room, Vector3(x, 0, z), 0.7):
			var wg := MeshInstance3D.new()
			wg.mesh = wagon
			wg.position = Vector3(x, 0.08, z)
			wg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			room.add_child(wg)
		_decal(room, Vector3(x + rng.randf_range(-1.2, 1.2), 0, z + 0.9), Vector2(1.6, 1.0), "drift", rng, chip.darkened(0.6))
		return


static func _rails() -> ArrayMesh:
	if _baked.has("rails"):
		return _baked["rails"]
	var iron := U.mat(Color(0.3, 0.3, 0.33), 0.35)
	var wood := U.mat(Color(0.24, 0.15, 0.08), 0.9)
	var parts := []
	for s: float in [-0.3, 0.3]:
		parts.append([P._cube(), P._xf(Vector3(0, 0.06, s), Vector3(7.0, 0.05, 0.05)), iron])
	for i in 15:
		parts.append([P._cube(), P._xf(Vector3(-3.35 + i * 0.48, 0.025, 0), Vector3(0.14, 0.04, 0.84)), wood])
	_baked["rails"] = P._bake(parts)
	return _baked["rails"]


static func _ore_wagon() -> ArrayMesh:
	if _baked.has("ore_wagon"):
		return _baked["ore_wagon"]
	var wood := P._mine_mat("wood")
	var iron := P._mine_mat("iron")
	var parts := []
	parts.append([P._cube(), P._xf(Vector3(0, 0.12, 0), Vector3(0.9, 0.08, 0.66)), wood])
	for sx: float in [-0.3, 0.3]:
		for sz: float in [-0.3, 0.3]:
			parts.append([P._cone(0.1, 0.1, 0.04, 10), P._xf(Vector3(sx, 0.06, sz), Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5)), iron])
	for k in 5:
		P._prism(parts, Vector3(-0.3 + k * 0.15, 0.16, (k % 2) * 0.16 - 0.08), Vector3(0.2 * (k - 2), 1, 0.1), 0.16 + 0.03 * (k % 3), 0.04, P._mine_mat("crystal" if k % 2 == 0 else "crystal_pale"))
	P._rock(parts, Vector3(0.1, 0.22, 0.12), Vector3(0.14, 0.08, 0.12), Basis.IDENTITY, P._mine_mat("rock"))
	_baked["ore_wagon"] = P._bake(parts)
	return _baked["ore_wagon"]


static func _flatcar() -> ArrayMesh:
	if _baked.has("flatcar"):
		return _baked["flatcar"]
	var iron := P._iron_mat("iron")
	var dark := P._iron_mat("iron_dark")
	var brass := P._iron_mat("brass")
	var parts := []
	parts.append([P._cube(), P._xf(Vector3(0, 0.12, 0), Vector3(1.0, 0.07, 0.7)), iron])
	for sx: float in [-0.34, 0.34]:
		for sz: float in [-0.3, 0.3]:
			parts.append([P._cone(0.1, 0.1, 0.05, 10), P._xf(Vector3(sx, 0.06, sz), Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5)), dark])
	# a load of cogs lying on it
	P._gear_parts(parts, Vector3(-0.15, 0.19, 0.0), Basis(Vector3.RIGHT, PI * 0.5), 0.24, 10, 0.06, brass)
	P._gear_parts(parts, Vector3(0.24, 0.18, 0.1), Basis(Vector3.RIGHT, PI * 0.5), 0.15, 8, 0.05, iron)
	_baked["flatcar"] = P._bake(parts)
	return _baked["flatcar"]


static func _open_book() -> ArrayMesh:
	if _baked.has("open_book"):
		return _baked["open_book"]
	var cover := P._lib_mat("red")
	var paper := P._lib_mat("paper")
	var rune := P._lib_mat("ghost")
	var parts := []
	for s: float in [-1.0, 1.0]:
		parts.append([P._cube(), P._xf(Vector3(s * 0.21, 0.02, 0), Vector3(0.42, 0.03, 0.56), Basis(Vector3.FORWARD, s * 0.06)), cover])
		parts.append([P._cube(), P._xf(Vector3(s * 0.2, 0.05, 0), Vector3(0.38, 0.03, 0.52), Basis(Vector3.FORWARD, s * 0.1)), paper])
		for k in 3:
			parts.append([P._cube(), P._xf(Vector3(s * 0.2, 0.072, -0.14 + k * 0.14), Vector3(0.26, 0.004, 0.03)), rune])
	_baked["open_book"] = P._bake(parts)
	return _baked["open_book"]


## Little rock islands floating at knee height, each bobbing on its own beat.
static func _pebbles(i: int) -> ArrayMesh:
	var k := "pebbles_%d" % i
	if _baked.has(k):
		return _baked[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + i
	var parts := []
	for j in 3:
		var a := j * 2.1 + rng.randf()
		var at := Vector3(cos(a) * 0.35, rng.randf_range(0.35, 0.6), sin(a) * 0.35)
		var big := rng.randf_range(0.08, 0.14) * (1.4 if j == 0 else 1.0)
		parts.append([P._cone(big, big * 0.85, big * 0.45, 6), P._xf(at, Vector3.ONE, Basis(Vector3.UP, a)), PitDress._float_mat(Color(0.42, 0.42, 0.5), 0.75, 0.0, 0.06, 1.0 + 0.2 * j, 0.2)])
		parts.append([P._cone(big * 0.84, 0.01, big * 1.4, 5), P._xf(at + Vector3(0, -big * 0.9, 0), Vector3.ONE, Basis(Vector3.UP, a)), PitDress._float_mat(Color(0.17, 0.16, 0.22), 0.85, 0.0, 0.06, 1.0 + 0.2 * j, 0.2)])
		if j == 0:
			P._prism(parts, at + Vector3(0, big * 0.2, 0), Vector3(0.1, 1, 0.2), big * 0.7, big * 0.15, PitDress._float_mat(Color(0.72, 0.8, 1.0), 0.3, 1.6, 0.06, 1.0, 0.2))
	_baked[k] = P._bake(parts)
	return _baked[k]
