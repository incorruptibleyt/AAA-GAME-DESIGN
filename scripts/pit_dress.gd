class_name PitDress
extends RefCounted
## Version 702 (12-critic review of 686, fix 6: "one layout piece in different colours: the pit
## with a coloured rim (ice, green, teal, purple, void, lava) is the main shape on F2, F3, F4,
## F6, F7, F10 and F12 ... swap the shared rimmed pit for obstacles that belong to that place"):
## each place fills its pits with its own things, so a pit reads as that place's hazard:
##  - Bone Crypt: skulls heaped at the bottom of the ossuary pit.
##  - Frozen Ossuary: a crevasse of black water with ice floes drifting in it, shards at its lip.
##  - Ember Catacomb: rafts of black crust riding the lava, glowing at their seams, an obsidian
##    spire.
##  - The furnaces (loop floors): broken iron girders sagging into the molten iron, a crucible
##    sinking in it.
##  - Glowcap Grotto: a bog with toadstools growing up out of it and glowing caps afloat.
##  - Sandfall Tomb: a sand sink swallowing a fallen obelisk, a sand cone pouring down.
##  - Drowned Vault: broken columns standing in the flood, planks and a barrel afloat.
##  - Amethyst Mine: a mine shaft under a timber headframe, its rope and bucket hanging down,
##    rails running to the lip, crystals growing in the shaft.
##  - Haunted Library: a bookcase fallen into the hole, pages circling over it.
##  - Clockwork Foundry: coolant pipes crossing the channel, a valve wheel on each.
##  - Starfall Abyss: rock islands floating in the void, a star burning on the biggest.
## Everything stands inside the hole (nothing walkable changes) and low (the tallest, the
## headframe, is 1.05 m, at the far side), casts no shadow, and moves only in its shader.

const P = preload("res://scripts/props.gd")

static var _baked := {}
## What already stands in or over the hole (a centre piece's dais, a pillar): [centre, radius].
static var _block: Array = []


static func dress(room: Node3D, rect: Rect2, kind: String, seed_n: int) -> void:
	var inner := rect.grow(-0.28)
	if inner.size.x < 0.5 or inner.size.y < 0.5:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	_block = []
	for o: Dictionary in room.get("obstacles"):
		if o.get("pit", false):
			continue
		var op: Vector3 = o.pos
		_block.append([Vector2(op.x, op.z), float(o.r) + 0.45])
	var root := Node3D.new()
	root.name = "PitDress"
	room.add_child(root)
	match kind:
		"bone": _bone(root, inner, rng)
		"ice": _ice(root, inner, rng)
		"ember": _ember(root, inner, rng)
		"furnace": _furnace(root, inner, rng)
		"fungus": _fungus(root, inner, rng)
		"sand": _sand(root, inner, rng)
		"water": _water(root, inner, rng)
		"mine": _mine(root, inner, rng)
		"library": _library(root, inner, rng)
		"foundry": _foundry(root, inner, rng)
		"abyss": _abyss(root, inner, rng)
		"roof": LanternDress.gap(root, inner, rng)
	P._no_shadow(root)
	# Version 706 (review of 686, fix 6: "on Low the Ember Catacomb loses its heat ... the lava
	# pits go dull"): on the places whose pits glow, halo cards set down into the hole, shown
	# only while there is no glow pass (LowGlow): the floor round the hole hides all but the
	# glow coming up out of it and over its rim.
	if GLOW.has(kind):
		_halos(root, rect, GLOW[kind])


## The pits' glow on Low, by place (its alpha is its strength).
const GLOW := {
	"ember": Color(1.0, 0.45, 0.1, 0.34), "furnace": Color(1.0, 0.4, 0.08, 0.36),
	"mine": Color(0.54, 0.46, 1.0, 0.3), "abyss": Color(1.0, 0.82, 0.48, 0.22),
	"fungus": Color(0.4, 0.78, 1.0, 0.22), "roof": Color(1.0, 0.6, 0.25, 0.26),
}

static func _halos(root: Node3D, r: Rect2, col: Color) -> void:
	var short := minf(r.size.x, r.size.y)
	var long := maxf(r.size.x, r.size.y)
	var n := clampi(roundi(long / maxf(short * 1.2, 0.5)), 1, 4)
	var size := clampf(short * 1.5, 1.2, 3.6)
	var c := r.get_center()
	for i in n:
		var t := (float(i) + 0.5) / n - 0.5
		var p := c + (Vector2(t * long, 0.0) if r.size.x >= r.size.y else Vector2(0.0, t * long))
		LowGlow.halo(root, Vector3(p.x, 0.1, p.y), size, col, -0.6)


## Up to `n` spots spread over `r` (a jittered grid), each at least `gap` from the others.
static func _spots(r: Rect2, n: int, rng: RandomNumberGenerator, gap: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var cols := maxi(1, int(round(sqrt(n * r.size.x / maxf(r.size.y, 0.1)))))
	var rows := maxi(1, int(ceil(float(n) / cols)))
	var cw := r.size.x / cols
	var ch := r.size.y / rows
	for j in rows:
		for i in cols:
			if out.size() >= n:
				break
			var p := r.position + Vector2((i + rng.randf_range(0.25, 0.75)) * cw, (j + rng.randf_range(0.25, 0.75)) * ch)
			var ok := _free(p, 0.3)
			for q in out:
				if q.distance_to(p) < gap:
					ok = false
					break
			if ok:
				out.append(p)
	return out


## True when nothing stands within `rad` of `p` (see _block).
static func _free(p: Vector2, rad: float) -> bool:
	for b: Array in _block:
		if p.distance_to(b[0]) < float(b[1]) + rad:
			return false
	return true


## How many things a pit this big holds (one per about 1.6 square metres, 1 to `most`).
static func _count(r: Rect2, most: int) -> int:
	return clampi(int(r.size.x * r.size.y / 1.6), 1, most)


static func _put(root: Node3D, mesh: Mesh, at: Vector3, yaw := 0.0, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	P.dull_all(mi)   # (Archero 2 review fix 2: dressing darker and duller, props.gd dull)
	root.add_child(mi)
	return mi


## Something afloat: the shader bobs it `amp` metres at `speed` and turns it `spin` a second,
## each on its own beat (from where it floats).
static func _float_mat(col: Color, rough: float, glow: float, amp: float, speed: float, spin := 0.0) -> ShaderMaterial:
	var k := "float_%s_%.2f_%.2f_%.3f_%.2f_%.2f" % [col.to_html(), rough, glow, amp, speed, spin]
	if _baked.has(k):
		return _baked[k]
	if not _baked.has("float_shader"):
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
uniform vec4 albedo : source_color = vec4(0.4, 0.4, 0.45, 1.0);
uniform float rough = 0.75;
uniform float glow = 0.0;
uniform float amp = 0.02;
uniform float speed = 1.0;
uniform float spin = 0.0;
void vertex() {
	float ph = dot(NODE_POSITION_WORLD.xz, vec2(1.37, 0.71));
	if (spin != 0.0) {
		float a = sin(TIME * spin + ph) * 0.6;
		mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		VERTEX.xz = r * VERTEX.xz;
		NORMAL.xz = r * NORMAL.xz;
	}
	VERTEX.y += sin(TIME * speed + ph) * amp;
	VERTEX.xz += vec2(sin(TIME * speed * 0.37 + ph * 2.0), cos(TIME * speed * 0.29 + ph)) * amp * 1.5;
}
void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = rough;
	EMISSION = albedo.rgb * glow;
}
"""
		_baked["float_shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = _baked["float_shader"]
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("amp", amp)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("spin", spin)
	_baked[k] = m
	return m


## A flat, uneven slab (a floe, a crust raft, a cap): `sides` corners, `r` across, `h` thick.
static func _slab(parts: Array, at: Vector3, r: float, h: float, sides: int, mat: Material, squash := 0.8, turn := 0.0) -> void:
	parts.append([P._cone(r * 0.92, r, h, sides), P._xf(at, Vector3(1, 1, squash), Basis(Vector3.UP, turn)), mat])


# ---------------------------------------------------------------------------------------------
# Bone Crypt

static func _bone(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	for p in _spots(r, mini(_count(r, 3), 2), rng, 1.0):
		_put(root, P._skull_pile(false), Vector3(p.x, 0.02, p.y), rng.randf() * TAU, 0.75)


# ---------------------------------------------------------------------------------------------
# Frozen Ossuary: floes drifting in black water, shards at the far lip

static func _floe(i: int) -> ArrayMesh:
	var k := "floe_%d" % i
	if _baked.has(k):
		return _baked[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + i
	var snow := _float_mat(Color(0.86, 0.94, 1.0), 0.45, 0.12, 0.012, 0.9, 0.25)
	var ice := _float_mat(Color(0.45, 0.72, 0.95), 0.15, 0.35, 0.012, 0.9, 0.25)
	var parts := []
	var big := 0.34 + 0.1 * i
	_slab(parts, Vector3(0, 0.05, 0), big, 0.1, 6, ice, rng.randf_range(0.6, 0.9), rng.randf() * TAU)
	_slab(parts, Vector3(0.02, 0.11, -0.01), big * 0.86, 0.04, 6, snow, rng.randf_range(0.6, 0.9), rng.randf() * TAU)
	if i > 0:
		# a smaller piece broken off beside it
		_slab(parts, Vector3(big * 0.95, 0.045, big * 0.4), big * 0.35, 0.07, 5, ice, 0.8, 1.0)
		_slab(parts, Vector3(big * 0.95, 0.09, big * 0.4), big * 0.3, 0.03, 5, snow, 0.8, 1.0)
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _ice(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var n := _count(r, 5)
	var i := 0
	for p in _spots(r, n, rng, 0.75):
		_put(root, _floe(i % 3), Vector3(p.x, 0.04, p.y), rng.randf() * TAU)
		i += 1
	# shards growing out of the far lip (the far corners: the camera looks past them)
	var corners := [Vector2(r.position.x + 0.1, r.position.y + 0.1), Vector2(r.end.x - 0.1, r.position.y + 0.1)]
	var c: Vector2 = corners[rng.randi() % 2]
	if _free(c, 0.3):
		_put(root, P._crystals(), Vector3(c.x, 0.0, c.y), rng.randf() * TAU, 0.5)
	var c2: Vector2 = corners[0] if c == corners[1] else corners[1]
	if r.size.x > 2.5 and _free(c2, 0.3):
		_put(root, P._crystals(), Vector3(c2.x, 0.0, c2.y), rng.randf() * TAU, 0.36)


# ---------------------------------------------------------------------------------------------
# Ember Catacomb: crust rafts on the lava, an obsidian spire

static func _raft(i: int) -> ArrayMesh:
	var k := "raft_%d" % i
	if _baked.has(k):
		return _baked[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 400 + i
	var crust := _float_mat(Color(0.07, 0.05, 0.045), 0.95, 0.0, 0.008, 0.5, 0.12)
	var seam := _float_mat(Color(1.0, 0.42, 0.08), 0.6, 2.2, 0.008, 0.5, 0.12)
	var parts := []
	var big := 0.3 + 0.09 * i
	# the glowing seam: a thin hot slab just bigger than the crust, under it
	_slab(parts, Vector3(0, 0.035, 0), big * 1.08, 0.03, 7, seam, 0.8, 0.3)
	# the crust broken in two or three plates, each a little tilted
	for k2 in 2 + i % 2:
		var a := k2 * 2.2 + rng.randf() * 0.6
		var off := Vector3(cos(a), 0, sin(a)) * big * 0.32
		parts.append([P._cone(big * 0.5, big * 0.6, 0.08, 6), P._xf(off + Vector3(0, 0.07, 0), Vector3(1, 1, 0.8), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))), crust])
	if i == 2:
		# a skull riding the biggest raft
		parts.append([P._sphere(), P._xf(Vector3(0.05, 0.17, 0.02), Vector3(0.09, 0.08, 0.1)), U.mat(Color(0.75, 0.68, 0.55), 0.8)])
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _spire() -> ArrayMesh:
	if _baked.has("spire"):
		return _baked["spire"]
	var glass := U.mat(Color(0.05, 0.04, 0.06), 0.15)
	var hot := U.mat(Color(1.0, 0.45, 0.12), 0.5, 1.8)
	var parts := []
	parts.append([P._cone(0.0, 0.17, 0.78, 5), P._xf(Vector3(0, 0.39, 0), Vector3.ONE, Basis(Vector3.FORWARD, 0.08)), glass])
	parts.append([P._cone(0.0, 0.1, 0.45, 5), P._xf(Vector3(0.18, 0.22, 0.06), Vector3.ONE, Basis(Vector3.FORWARD, -0.35)), glass])
	parts.append([P._cone(0.0, 0.07, 0.3, 5), P._xf(Vector3(-0.14, 0.15, -0.05), Vector3.ONE, Basis(Vector3.FORWARD, 0.4)), glass])
	parts.append([P._cone(0.19, 0.24, 0.05, 7), P._xf(Vector3(0, 0.02, 0), Vector3.ONE), hot])
	_baked["spire"] = P._bake(parts)
	return _baked["spire"]


static func _ember(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var i := 0
	for p in _spots(r, _count(r, 5), rng, 0.7):
		_put(root, _raft(i % 3), Vector3(p.x, 0.03, p.y), rng.randf() * TAU)
		i += 1
	if r.size.x * r.size.y > 2.5:
		var x := r.position.x + 0.15 if rng.randf() < 0.5 else r.end.x - 0.15
		if _free(Vector2(x, r.position.y + 0.15), 0.3):
			_put(root, _spire(), Vector3(x, 0.0, r.position.y + 0.15), rng.randf() * TAU)


# ---------------------------------------------------------------------------------------------
# The furnaces: girders sagging into molten iron, a sinking crucible

static func _girder() -> ArrayMesh:
	if _baked.has("girder"):
		return _baked["girder"]
	var iron := U.mat(Color(0.16, 0.15, 0.16), 0.55)
	var hot := U.mat(Color(1.0, 0.4, 0.1), 0.5, 1.6)
	var parts := []
	# an I-beam 1.4 long along +X, its far end glowing where the heat has it
	for y: float in [0.0, 0.16]:
		parts.append([P._cube(), P._xf(Vector3(0.7, y, 0), Vector3(1.4, 0.03, 0.16)), iron])
	parts.append([P._cube(), P._xf(Vector3(0.7, 0.08, 0), Vector3(1.4, 0.16, 0.035)), iron])
	for k in 4:
		parts.append([P._knob(), P._xf(Vector3(0.12 + k * 0.36, 0.18, 0.05), Vector3.ONE * 0.022), iron])
	parts.append([P._cube(), P._xf(Vector3(1.32, 0.08, 0), Vector3(0.16, 0.2, 0.17)), hot])
	_baked["girder"] = P._bake(parts)
	return _baked["girder"]


static func _crucible() -> ArrayMesh:
	if _baked.has("crucible"):
		return _baked["crucible"]
	var iron := U.mat(Color(0.13, 0.12, 0.12), 0.5)
	var melt := U.mat(Color(1.0, 0.55, 0.15), 0.4, 2.4)
	var parts := []
	parts.append([P._cone(0.3, 0.24, 0.36, 10), P._xf(Vector3(0, 0.14, 0), Vector3.ONE), iron])
	parts.append([P._cone(0.25, 0.25, 0.02, 10), P._xf(Vector3(0, 0.3, 0), Vector3.ONE), melt])
	parts.append([P._cone(0.05, 0.05, 0.14, 6), P._xf(Vector3(0.33, 0.24, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), iron])
	_baked["crucible"] = P._bake(parts)
	return _baked["crucible"]


static func _furnace(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	# a girder from each long side, sagging down into the melt (its far end sunk)
	var along_x := r.size.x >= r.size.y
	var n := 1 if r.size.x * r.size.y < 3.0 else 2
	for k in n:
		var t := (k + 0.5) / n
		var s := clampf(minf(r.size.x, r.size.y) * 0.55, 0.45, 1.0)
		var at: Vector3
		var yaw: float
		if along_x:
			var from_far := k % 2 == 0
			at = Vector3(lerpf(r.position.x + 0.3, r.end.x - 0.3, t), 0.14, r.position.y if from_far else r.end.y)
			yaw = -PI * 0.5 if from_far else PI * 0.5
		else:
			var from_left := k % 2 == 0
			at = Vector3(r.position.x if from_left else r.end.x, 0.14, lerpf(r.position.y + 0.3, r.end.y - 0.3, t))
			yaw = 0.0 if from_left else PI
		var tip := Vector2(at.x, at.z) + Vector2(cos(-yaw), sin(-yaw)) * 1.4 * s
		if not (_free(Vector2(at.x, at.z), 0.2) and _free(tip, 0.2)):
			continue
		var g := _put(root, _girder(), at, 0.0, s)
		g.rotation = Vector3(0, yaw, -0.22)
	var c := r.get_center() + Vector2(rng.randf_range(-0.2, 0.2) * r.size.x, rng.randf_range(-0.2, 0.2) * r.size.y)
	if _free(c, 0.35):
		var cr := _put(root, _crucible(), Vector3(c.x, -0.06, c.y), rng.randf() * TAU)
		cr.rotation.x = 0.25


# ---------------------------------------------------------------------------------------------
# Glowcap Grotto: toadstools growing out of the bog, caps afloat

static func _bog_shrooms() -> ArrayMesh:
	if _baked.has("bog_shrooms"):
		return _baked["bog_shrooms"]
	var parts := []
	parts.append_array(FungalLook.mushroom_parts(0.85, 0.34, 0.1, Vector3.ZERO, 0.3, 5))
	parts.append_array(FungalLook.mushroom_parts(0.5, 0.2, 0.42, Vector3(0.26, 0, 0.12), 2.4, 3))
	parts.append_array(FungalLook.mushroom_parts(0.36, 0.15, 0.5, Vector3(-0.2, 0, 0.18), 4.4, 3))
	_baked["bog_shrooms"] = P._bake(parts)
	return _baked["bog_shrooms"]


static func _pad() -> ArrayMesh:
	if _baked.has("pad"):
		return _baked["pad"]
	var cap := _float_mat(Color(0.3, 0.5, 1.0), 0.5, 0.8, 0.015, 0.7, 0.2)
	var spot := _float_mat(Color(0.8, 1.0, 0.45), 0.5, 1.6, 0.015, 0.7, 0.2)
	var parts := []
	_slab(parts, Vector3(0, 0.04, 0), 0.24, 0.05, 9, cap, 1.0)
	for k in 3:
		var a := k * 2.1
		parts.append([P._knob(), P._xf(Vector3(cos(a) * 0.12, 0.07, sin(a) * 0.12), Vector3(0.035, 0.012, 0.035)), spot])
	_baked["pad"] = P._bake(parts)
	return _baked["pad"]


static func _fungus(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var spots := _spots(r, _count(r, 6) + 1, rng, 0.6)
	if spots.is_empty():
		return
	# the toadstools at the far side of the bog, the caps afloat nearer
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	_put(root, _bog_shrooms(), Vector3(spots[0].x, -0.02, spots[0].y), rng.randf() * TAU)
	if spots.size() > 4:
		_put(root, _bog_shrooms(), Vector3(spots[1].x, -0.02, spots[1].y), rng.randf() * TAU, 0.7)
	for k in range(2 if spots.size() > 4 else 1, spots.size()):
		_put(root, _pad(), Vector3(spots[k].x, 0.03, spots[k].y), rng.randf() * TAU, rng.randf_range(0.8, 1.3))


# ---------------------------------------------------------------------------------------------
# Sandfall Tomb: a fallen obelisk sinking, a cone of sand pouring down

static func _sunk_obelisk() -> ArrayMesh:
	if _baked.has("sunk_obelisk"):
		return _baked["sunk_obelisk"]
	var stone := P._tomb_mat("stone")
	var gold := P._tomb_mat("gold")
	var lapis := P._tomb_mat("lapis")
	var parts := []
	# the top 1.1 m of an obelisk, lying tilted with its foot under the sand
	var b := Basis(Vector3.FORWARD, -1.05)
	parts.append([P._cone(0.13, 0.19, 1.0, 4), Transform3D(b * Basis(Vector3.UP, PI * 0.25), b * Vector3(0, 0.5, 0)), stone])
	parts.append([P._cone(0.0, 0.13, 0.22, 4), Transform3D(b * Basis(Vector3.UP, PI * 0.25), b * Vector3(0, 1.11, 0)), gold])
	for k in 3:
		parts.append([P._cube(), Transform3D(b * Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(0.2, 0.05, 0.2)), b * Vector3(0, 0.3 + k * 0.22, 0)), lapis])
	_baked["sunk_obelisk"] = P._bake(parts)
	return _baked["sunk_obelisk"]


static func _sink_cone() -> ArrayMesh:
	if _baked.has("sink_cone"):
		return _baked["sink_cone"]
	var sand := P._tomb_mat("sand")
	var parts := []
	parts.append([P._cone(0.05, 0.5, 0.16, 12), P._xf(Vector3(0, 0.06, 0), Vector3(1, 1, 0.85)), sand])
	parts.append([P._cone(0.0, 0.16, 0.08, 8), P._xf(Vector3(0.1, 0.17, 0.05), Vector3.ONE), sand])
	_baked["sink_cone"] = P._bake(parts)
	return _baked["sink_cone"]


static func _sand(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var spots := _spots(r, _count(r, 3), rng, 1.0)
	for k in spots.size():
		var p := spots[k]
		if k == 0 and r.size.x * r.size.y > 2.0:
			_put(root, _sunk_obelisk(), Vector3(p.x, -0.06, p.y), rng.randf() * TAU, 0.85)
		else:
			_put(root, _sink_cone(), Vector3(p.x, 0.0, p.y), rng.randf() * TAU, rng.randf_range(0.7, 1.0))


# ---------------------------------------------------------------------------------------------
# Drowned Vault: broken columns in the flood, wreckage afloat

static func _stump(i: int) -> ArrayMesh:
	var k := "stump_%d" % i
	if _baked.has(k):
		return _baked[k]
	var stone := U.mat(Color(0.4, 0.46, 0.44), 0.85)
	var moss := U.mat(Color(0.12, 0.3, 0.2), 0.9, 0.25)
	var parts := []
	var h := 0.42 + 0.2 * i
	parts.append([P._cone(0.25, 0.27, h, 10), P._xf(Vector3(0, h * 0.5 - 0.05, 0), Vector3.ONE), stone])
	# a broken drum on top, tipped
	parts.append([P._cone(0.22, 0.24, 0.2, 10), P._xf(Vector3(0.06, h + 0.04, 0.02), Vector3.ONE, Basis(Vector3.FORWARD, 0.35)), stone])
	# weed at the waterline
	parts.append([P._cone(0.31, 0.33, 0.07, 10), P._xf(Vector3(0, 0.03, 0), Vector3.ONE), moss])
	for a in 3:
		parts.append([P._cone(0.0, 0.03, 0.22, 4), P._xf(Vector3(cos(a * 2.1) * 0.27, 0.12, sin(a * 2.1) * 0.27), Vector3.ONE, Basis(Vector3(sin(a * 2.1), 0, -cos(a * 2.1)), 0.4)), moss])
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _wreckage() -> ArrayMesh:
	if _baked.has("wreckage"):
		return _baked["wreckage"]
	var wood := _float_mat(Color(0.56, 0.38, 0.22), 0.85, 0.0, 0.018, 0.8, 0.3)  # v703: lighter, it sank into the dark water
	var band := _float_mat(Color(0.16, 0.15, 0.14), 0.5, 0.0, 0.018, 0.8, 0.3)
	var parts := []
	for k in 3:
		parts.append([P._cube(), P._xf(Vector3(-0.05 + k * 0.03, 0.05, -0.16 + k * 0.15), Vector3(0.7 - k * 0.12, 0.04, 0.12), Basis(Vector3.UP, 0.15 * k - 0.1)), wood])
	parts.append([P._cone(0.16, 0.16, 0.36, 10), P._xf(Vector3(0.42, 0.08, 0.1), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, 0.3)), wood])
	for s: float in [-0.12, 0.12]:
		parts.append([P._cone(0.165, 0.165, 0.03, 10), P._xf(Vector3(0.42 + s, 0.08, 0.1 - s * 0.3), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, 0.3)), band])
	_baked["wreckage"] = P._bake(parts)
	return _baked["wreckage"]


static func _water(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var spots := _spots(r, _count(r, 4), rng, 0.9)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	for k in spots.size():
		var p := spots[k]
		if k == 0 or (k == 1 and spots.size() > 3):
			_put(root, _stump(k), Vector3(p.x, 0.0, p.y), rng.randf() * TAU)
		else:
			_put(root, _wreckage(), Vector3(p.x, 0.02, p.y), rng.randf() * TAU, 1.15)


# ---------------------------------------------------------------------------------------------
# Amethyst Mine: the shaft under its headframe, rails to the lip, crystals in the shaft

static func _headframe(span: float) -> ArrayMesh:
	var k := "headframe_%.1f" % span
	if _baked.has(k):
		return _baked[k]
	var wood := P._mine_mat("wood")
	var iron := P._mine_mat("iron")
	var lamp := P._mine_mat("lamp")
	var parts := []
	var hx := span * 0.5
	for sx: float in [-1.0, 1.0]:
		parts.append([P._cube(), P._xf(Vector3(sx * hx, 0.5, 0), Vector3(0.12, 1.05, 0.12), Basis(Vector3.FORWARD, sx * 0.06)), wood])
		parts.append([P._cube(), P._xf(Vector3(sx * (hx - 0.18), 0.82, 0), Vector3(0.07, 0.42, 0.07), Basis(Vector3.FORWARD, sx * 0.75)), wood])
	parts.append([P._cube(), P._xf(Vector3(0, 1.02, 0), Vector3(span + 0.3, 0.12, 0.14)), wood])
	# the pulley wheel and its rope, a bucket hanging in the shaft
	parts.append([P._cone(0.15, 0.15, 0.05, 12), P._xf(Vector3(0, 0.9, 0.1), Vector3.ONE, Basis(Vector3.RIGHT, PI * 0.5)), iron])
	parts.append([P._cone(0.012, 0.012, 0.62, 4), P._xf(Vector3(0.13, 0.58, 0.1), Vector3.ONE), iron])
	parts.append([P._cone(0.1, 0.08, 0.13, 8), P._xf(Vector3(0.13, 0.22, 0.1), Vector3.ONE), wood])
	parts.append([P._knob(), P._xf(Vector3(-hx + 0.06, 0.78, 0.1), Vector3.ONE * 0.05), lamp])
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _rails(length: float) -> ArrayMesh:
	var k := "rails_%.1f" % length
	if _baked.has(k):
		return _baked[k]
	var wood := P._mine_mat("wood")
	var iron := P._mine_mat("iron")
	var parts := []
	for sx: float in [-0.22, 0.22]:
		parts.append([P._cube(), P._xf(Vector3(sx, 0.05, -length * 0.5), Vector3(0.04, 0.04, length)), iron])
	for i in int(length / 0.32) + 1:
		parts.append([P._cube(), P._xf(Vector3(0, 0.02, -i * 0.32 - 0.08), Vector3(0.62, 0.03, 0.1)), wood])
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _mine(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	# the headframe straddles the shaft at its far side, across its shorter span
	var along_x := r.size.x >= r.size.y
	if along_x:
		var span := clampf(r.size.y - 0.2, 0.6, 1.8)
		var x := lerpf(r.position.x + 0.5, r.end.x - 0.5, rng.randf())
		if _free(Vector2(x, r.get_center().y), 0.5):
			_put(root, _headframe(snappedf(span, 0.1)), Vector3(x, 0.0, r.get_center().y), PI * 0.5)
	else:
		var span := clampf(r.size.x - 0.2, 0.6, 1.8)
		if _free(Vector2(r.get_center().x, r.position.y + 0.35), 0.5):
			_put(root, _headframe(snappedf(span, 0.1)), Vector3(r.get_center().x, 0.0, r.position.y + 0.35), 0.0)
	# rails running from the near lip a little way over the drop, cut off where they broke
	var len := clampf(r.size.y * 0.35, 0.4, 0.9)
	var rx := lerpf(r.position.x + 0.4, r.end.x - 0.4, rng.randf())
	if _free(Vector2(rx, r.end.y - len * 0.5), 0.35):
		_put(root, _rails(snappedf(len, 0.1)), Vector3(rx, 0.0, r.end.y + 0.28), 0.0)
	# crystals growing in the shaft
	var c := Vector2(r.end.x - 0.2 if rng.randf() < 0.5 else r.position.x + 0.2, r.end.y - 0.25)
	if _free(c, 0.3):
		_put(root, P._crystal_cluster(), Vector3(c.x, -0.15, c.y), rng.randf() * TAU, 0.32)


# ---------------------------------------------------------------------------------------------
# Haunted Library: a bookcase fallen into the hole, pages circling

static func _fallen_case() -> ArrayMesh:
	if _baked.has("fallen_case"):
		return _baked["fallen_case"]
	var oak := P._lib_mat("oak")
	var dark := P._lib_mat("oak_dark")
	var covers := ["red", "green", "navy", "tan"]
	var parts := []
	# lying on its back, 1.3 long, tipped head-down into the hole
	var b := Basis(Vector3.FORWARD, 0.32)
	parts.append([P._cube(), Transform3D(b * Basis.from_scale(Vector3(1.3, 0.1, 0.55)), b * Vector3(0, 0.0, 0)), dark])
	for sz: float in [-0.27, 0.27]:
		parts.append([P._cube(), Transform3D(b * Basis.from_scale(Vector3(1.3, 0.26, 0.04)), b * Vector3(0, 0.13, sz)), oak])
	for i in 4:
		parts.append([P._cube(), Transform3D(b * Basis.from_scale(Vector3(0.04, 0.26, 0.55)), b * Vector3(-0.63 + i * 0.42, 0.13, 0)), oak])
	# books still on the shelves, a few spilled
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in 3:
		for j in 5:
			if rng.randf() < 0.25:
				continue
			var at := Vector3(-0.56 + i * 0.42 + j * 0.065, 0.16, rng.randf_range(-0.08, 0.08))
			parts.append([P._cube(), Transform3D(b * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(0.05, 0.22, 0.3)), b * at), P._lib_mat(covers[(i * 5 + j) % 4])])
	_baked["fallen_case"] = P._bake(parts)
	return _baked["fallen_case"]


static func _library(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var c := r.get_center()
	var yaw := 0.0 if r.size.x >= r.size.y else PI * 0.5
	var s := clampf(maxf(r.size.x, r.size.y) / 1.9, 0.55, 1.0)
	if not _free(c, 0.65 * s):
		return
	_put(root, _fallen_case(), Vector3(c.x, 0.12, c.y), yaw + rng.randf_range(-0.25, 0.25), s)
	var pg := Node3D.new()
	pg.position = Vector3(c.x, -0.45, c.y)
	pg.scale = Vector3.ONE * 0.5
	root.add_child(pg)
	P._add_pages(pg, Vector3.ZERO)


# ---------------------------------------------------------------------------------------------
# Clockwork Foundry: coolant pipes across the channel

static func _pipe(length: float) -> ArrayMesh:
	var k := "pipe_%.1f" % length
	if _baked.has(k):
		return _baked[k]
	var iron := P._iron_mat("iron")
	var brass := P._iron_mat("brass")
	var red := P._iron_mat("red")
	var parts := []
	parts.append([P._cone(0.075, 0.075, length, 10), P._xf(Vector3.ZERO, Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), iron])
	var n := maxi(2, int(length / 0.7) + 1)
	for i in n:
		var x := -length * 0.5 + 0.1 + (length - 0.2) * i / float(n - 1)
		parts.append([P._cone(0.11, 0.11, 0.05, 10), P._xf(Vector3(x, 0, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI * 0.5)), brass])
	# a valve wheel on top in the middle
	parts.append([P._cone(0.02, 0.02, 0.12, 6), P._xf(Vector3(0, 0.12, 0), Vector3.ONE), brass])
	parts.append([P._hoop(1.0, 0.16), P._xf(Vector3(0, 0.19, 0), Vector3.ONE * 0.11), red])
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _foundry(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	# pipes across the channel's short span, one per 1.6 m of its length
	var along_x := r.size.x >= r.size.y
	var span := (r.size.y if along_x else r.size.x) + 0.5
	var run := r.size.x if along_x else r.size.y
	var n := clampi(int(run / 1.6), 1, 3)
	for i in n:
		var t := (i + 0.5) / n + rng.randf_range(-0.08, 0.08)
		var at := Vector3(lerpf(r.position.x, r.end.x, t), 0.16, r.get_center().y) if along_x else Vector3(r.get_center().x, 0.16, lerpf(r.position.y, r.end.y, t))
		var ok := true
		for k in 5:
			var u := (k / 4.0 - 0.5) * span
			ok = ok and _free(Vector2(at.x, at.z + u) if along_x else Vector2(at.x + u, at.z), 0.1)
		if not ok:
			continue
		var p := _put(root, _pipe(snappedf(span, 0.1)), at, PI * 0.5 if along_x else 0.0)


# ---------------------------------------------------------------------------------------------
# Starfall Abyss: rock islands floating in the void

static func _isle(i: int) -> ArrayMesh:
	var k := "isle_%d" % i
	if _baked.has(k):
		return _baked[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + i
	var top := _float_mat(Color(0.42, 0.42, 0.5), 0.75, 0.0, 0.05, 0.8, 0.15)
	var under := _float_mat(Color(0.17, 0.16, 0.22), 0.85, 0.0, 0.05, 0.8, 0.15)
	var star := _float_mat(Color(0.72, 0.8, 1.0), 0.3, 1.6, 0.05, 0.8, 0.15)
	var parts := []
	var big := 0.26 + 0.12 * i
	# a flat-topped crag with a long root of rock hanging under it
	parts.append([P._cone(big, big * 0.85, big * 0.35, 7), P._xf(Vector3(0, 0, 0), Vector3(1, 1, rng.randf_range(0.75, 0.95)), Basis(Vector3.UP, rng.randf() * TAU)), top])
	parts.append([P._cone(big * 0.84, 0.03, big * 1.3, 6), P._xf(Vector3(0.03, -big * 0.82, 0), Vector3(1, 1, 0.85), Basis(Vector3.UP, rng.randf() * TAU)), under])
	for k2 in 2:
		var a := rng.randf() * TAU
		parts.append([P._cone(0.0, big * 0.22, big * 0.6, 5), P._xf(Vector3(cos(a), 0, sin(a)) * big * 0.5 + Vector3(0, -big * 0.45, 0), Vector3.ONE, Basis(Vector3.FORWARD, PI) * Basis(Vector3.RIGHT, 0.2)), under])
	if i >= 1:
		P._prism(parts, Vector3(big * 0.2, big * 0.17, 0), Vector3(0.2, 1, 0.1), big * 0.55, big * 0.11, star)
		P._prism(parts, Vector3(big * 0.05, big * 0.17, big * 0.15), Vector3(-0.4, 1, 0.3), big * 0.35, big * 0.08, star)
	_baked[k] = P._bake(parts)
	return _baked[k]


static func _abyss(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var spots := _spots(r, _count(r, 5), rng, 0.8)
	var i := 0
	for p in spots:
		var kind := 2 if i == 0 and r.size.x * r.size.y > 2.0 else i % 2
		_put(root, _isle(kind), Vector3(p.x, rng.randf_range(0.16, 0.3), p.y), rng.randf() * TAU)
		i += 1
