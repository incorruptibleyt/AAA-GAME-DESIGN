class_name PieceLife
extends RefCounted
## Version 682 (12-critic review of 662, fix 5: "the centre pieces are still code-built blocks
## beside sculpted bosses; give each its own light and one moving part"): what makes a sculpted
## centre piece live. Each gets its own light, flickering or breathing in its place's colour
## (a glow pool and a halo on Low, which has no lights to spare), and one moving part built in
## code, since the sculpt itself is one still mesh:
##   Bone Crypt: the throne's candles burn.        Ossuary: ice shards circle the frozen throne.
##   Catacomb: flames and sparks over the coals.   Glowcap Grotto: the mushrooms breathe, spores rise.
##   Sandfall Tomb: sand pours onto the coffin.    Drowned Vault: the dragon pours, the basin ripples.
##   Amethyst Mine: the turntable turns the cart.  Library: loose pages flutter round the book.
##   Foundry: the forge hammer strikes, sparks fly. Starfall Abyss: the caught star spins.
##   Furnace Catacomb (v704): the crucible's melt spits sparks, molten drops fall from its lip.
## Places are in the sculpt's own metres (before CentrePiece's scale; tools/blender/piece_prep.py
## stands each sculpt on y = 0 with its front to +z, and prints where its glowing parts are).

const LIGHT := {
	"bone": [Vector3(0.0, 1.55, 0.45), Color(1.0, 0.7, 0.35), 2.4, "flicker"],
	"ice": [Vector3(0.0, 1.6, 0.5), Color(0.45, 0.8, 1.0), 2.2, "breathe"],
	"ember": [Vector3(0.0, 1.75, 0.0), Color(1.0, 0.5, 0.15), 2.8, "flicker"],
	"water": [Vector3(0.0, 1.3, 0.7), Color(0.3, 0.85, 1.0), 1.4, "breathe"],
	"fungus": [Vector3(0.0, 2.1, 0.35), Color(0.45, 0.75, 1.0), 2.4, "breathe"],
	"sand": [Vector3(0.0, 1.9, 0.5), Color(1.0, 0.8, 0.4), 2.0, "breathe"],
	"mine": [Vector3(0.0, 1.75, 0.2), Color(0.75, 0.4, 1.0), 2.4, "breathe"],
	"library": [Vector3(0.0, 1.4, 0.7), Color(1.0, 0.85, 0.5), 1.8, "flicker"],
	"foundry": [Vector3(0.05, 1.6, 0.2), Color(1.0, 0.55, 0.2), 2.6, "flicker"],
	"abyss": [Vector3(-0.04, 1.2, 0.35), Color(1.0, 0.85, 0.5), 2.4, "breathe"],
	"furnace": [Vector3(0.0, 1.45, 0.2), Color(1.0, 0.45, 0.12), 2.8, "flicker"],
}
## On Low, where the halo glows instead of the light (its strength): the piece's glowing part,
## never over a pale face (v638: a halo on the throne's skull turned it flat white).
const HALO := {
	"ice": [Vector3(0.0, 1.6, 0.5), 0.35], "ember": [Vector3(0.0, 1.75, 0.0), 0.55],
	"water": [Vector3(0.0, 1.3, 0.7), 0.45], "fungus": [Vector3(0.0, 2.1, 0.35), 0.55],
	"sand": [Vector3(0.0, 1.5, 0.5), 0.3], "mine": [Vector3(0.0, 1.6, 0.2), 0.55],
	"library": [Vector3(-0.03, 2.15, 0.1), 0.4], "foundry": [Vector3(0.05, 1.4, 0.2), 0.55],
	"abyss": [Vector3(-0.04, 1.2, 0.35), 0.55], "furnace": [Vector3(0.0, 1.3, 0.15), 0.55],
}
## The throne's candles (bone), the coal bed's flames (ember).
const CANDLES := [Vector3(0.78, 1.17, 0.29), Vector3(-0.8, 1.17, 0.29)]
const READ_CANDLE := Vector3(0.53, 0.86, -0.2)   # (library: the candle on the book pile)
const COALS := [Vector3(0.22, 1.1, -0.01), Vector3(-0.25, 1.1, 0.12), Vector3(0.01, 1.1, -0.35),
	Vector3(-0.38, 1.1, -0.25), Vector3(0.43, 1.1, -0.25), Vector3(0.05, 1.1, 0.4)]
const MOUTH := Vector3(-0.03, 1.76, 0.42)  # the dragon's mouth (water)
const BASIN_Y := 0.6                       # its basin's water
const LID := Vector3(0.0, 1.17, 0.25)     # where the sand lands on the coffin
const BOOK := Vector3(-0.03, 1.95, 0.0)    # the open book on the lectern
const IRON := Vector3(0.044, 1.173, -0.019)   # the hot iron on the anvil (foundry)
const STAR := Vector3(-0.04, 1.18, -0.05)  # the caught star (abyss)
const CRYSTALS := Vector3(0.0, 1.3, 0.0)   # the cart's crystals (mine)
const MELT := Vector3(-0.01, 1.25, 0.15)    # the crucible's molten iron (furnace, v704)
const LIP := Vector3(-0.04, 1.14, 0.66)     # its pouring lip, where the drip hangs

const P = preload("res://scripts/props.gd")

static var _shaders := {}
static var _mats := {}


## Adds the light and the moving part of `kind`'s sculpt `mi` (child of `n`, scaled).
static func add(n: Node3D, mi: MeshInstance3D, kind: String) -> void:
	var s := mi.scale.x
	_light(n, kind, s)
	match kind:
		"bone":
			for c: Vector3 in CANDLES:
				_flame(n, c * s, 0.5, Color(1.0, 0.55, 0.15))
		"ice":
			_shards(n, s)
		"ember":
			for i in COALS.size():
				_flame(n, COALS[i] * s, 0.75 if i < 3 else 0.5, Color(1.0, 0.42, 0.08))
			_sparks(n, Vector3(0.0, 1.2, 0.0) * s, 0.55 * s, Color(1.0, 0.6, 0.2), 16, 1.6, Vector3.UP * 1.4, 0.11)
		"water":
			_stream(n, MOUTH * s, BASIN_Y * s, 0.27 * s, Color(0.55, 0.9, 1.0, 0.85), Color(0.95, 1.0, 1.0), 2.4, 0.0)
			_ripples(n, Vector3(MOUTH.x, BASIN_Y + 0.02, MOUTH.z) * s, 1.2, Color(0.6, 0.95, 1.0, 0.4))
			_sparks(n, Vector3(MOUTH.x, BASIN_Y + 0.05, MOUTH.z) * s, 0.15, Color(0.7, 0.95, 1.0), 10, 0.7, Vector3.UP * 1.6, 0.06, 5.0)
		"fungus":
			_breathe(mi, s)
			_sparks(n, Vector3(0.0, 2.0, 0.0) * s, 1.1 * s, Color(0.45, 0.85, 1.0), 18, 4.0, Vector3.UP * 0.35, 0.13)
		"sand":
			_stream(n, Vector3(LID.x, 2.9, LID.z) * s, LID.y * s, 0.3, Color(0.86, 0.7, 0.42, 0.9), Color(1.0, 0.9, 0.62), 3.0, 1.0)
			_sparks(n, LID * s, 0.12, Color(0.95, 0.82, 0.55), 10, 0.8, Vector3.UP * 0.9, 0.12, 4.0, false)
		"mine":
			_turn(mi, 36.0)
			_sparks(n, CRYSTALS * s, 0.5 * s, Color(0.8, 0.5, 1.0), 12, 2.4, Vector3.UP * 0.5, 0.1)
		"library":
			_pages(n, BOOK * s, s)
			_flame(n, READ_CANDLE * s, 0.26, Color(1.0, 0.6, 0.2))
			_sparks(n, BOOK * s, 0.8, Color(1.0, 0.88, 0.55), 10, 3.0, Vector3.UP * 0.3, 0.09)
		"foundry":
			_hammer(n, IRON * s, s)
		"abyss":
			_star(n, STAR * s, s)
		"furnace":
			# (v704) the melt spits sparks, and drops of molten iron fall from the lip
			_sparks(n, MELT * s, 0.45 * s, Color(1.0, 0.55, 0.15), 16, 1.5, Vector3.UP * 1.3, 0.1)
			_sparks(n, LIP * s, 0.04, Color(1.0, 0.62, 0.2), 4, 0.7, Vector3.ZERO, 0.11, 6.0)


# ------------------------------------------------------------------ the light

static func _light(n: Node3D, kind: String, s: float) -> void:
	var d: Array = LIGHT[kind]
	var at: Vector3 = d[0] * s
	var col: Color = d[1]
	if not Game._high_graphics:   # (Low: no extra light, a glow pool and a halo breathe instead)
		P._glow_pool(n, 4.2, Color(col.r, col.g, col.b, 0.3))
		if HALO.has(kind):
			LowGlow.halo(n, HALO[kind][0] * s, 1.8, Color(col.r, col.g, col.b, HALO[kind][1]), -0.3)
		else:
			for c: Vector3 in CANDLES:   # (the throne: round its candles)
				LowGlow.halo(n, c * s + Vector3.UP * 0.2, 0.9, Color(col.r, col.g, col.b, 0.5), -0.2)
		return
	var l: OmniLight3D = Flicker.new() if d[3] == "flicker" else OmniLight3D.new()
	l.name = "PieceLight"
	l.light_color = col
	l.light_energy = d[2]
	l.omni_range = 4.8
	l.shadow_enabled = false
	l.position = at
	n.add_child(l)
	if d[3] == "breathe":
		var tw := l.create_tween().set_loops()
		tw.tween_property(l, "light_energy", float(d[2]) * 1.25, 1.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(l, "light_energy", float(d[2]) * 0.8, 1.8).set_trans(Tween.TRANS_SINE)
	P._glow_pool(n, 4.2, Color(col.r, col.g, col.b, 0.22))


# ------------------------------------------------------------------ moving parts

## A flame card `h` metres tall standing at `at`, turned to the camera, licking and flickering.
static func _flame(n: Node3D, at: Vector3, h: float, col: Color) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 1.0)
	q.center_offset = Vector3(0.0, 0.5, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _mat("flame", col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3.ONE * h
	n.add_child(mi)


## Little glowing motes: sparks, spores, splashes, dust (CPU particles, a few dozen at most).
static func _sparks(n: Node3D, at: Vector3, r: float, col: Color, count: int, life: float, vel: Vector3,
		size: float, grav := 0.0, add := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size   # (billboarded particles keep the mesh size, not the particle scale)
	p.mesh = q
	p.material_override = _dot_mat(add)
	p.amount = count
	p.lifetime = life
	p.randomness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = r
	p.direction = vel.normalized() if vel != Vector3.ZERO else Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = vel.length() * 0.6
	p.initial_velocity_max = vel.length() * 1.2
	p.gravity = Vector3.DOWN * grav
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(col.r, col.g, col.b, 0.0))
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	g.add_point(0.15, Color(col.r, col.g, col.b, 1.0))
	g.add_point(0.7, Color(col.r, col.g, col.b, 0.8))
	p.color_ramp = g
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.set_meta("moves", true)
	n.add_child(p)
	return p


## Ice shards circling the frozen throne, each bobbing on its own.
static func _shards(n: Node3D, s: float) -> void:
	var ring := Node3D.new()
	ring.position = Vector3(0.0, 1.55, 0.0) * s
	ring.set_meta("moves", true)
	n.add_child(ring)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.86, 1.0)
	m.roughness = 0.2
	m.emission_enabled = true
	m.emission = Color(0.4, 0.75, 1.0)
	m.emission_energy_multiplier = 0.5
	m.rim_enabled = true
	m.rim = 0.4
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.09
	cone.height = 0.3
	cone.radial_segments = 4
	cone.rings = 0
	for i in 6:
		var a := TAU * i / 6.0
		var shard := Node3D.new()
		shard.position = Vector3(cos(a), 0.0, sin(a)) * 1.25 * s
		shard.rotation = Vector3(0.35 * sin(i * 2.1), a, 0.4 * cos(i * 1.7))
		ring.add_child(shard)
		for k in 2:   # two pyramids back to back
			var mi := MeshInstance3D.new()
			mi.mesh = cone
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3.UP * (0.15 if k == 0 else -0.15) * s
			mi.rotation.x = 0.0 if k == 0 else PI
			mi.scale = Vector3.ONE * s * (1.0 if i % 2 == 0 else 0.75)
			shard.add_child(mi)
		var bob := shard.create_tween().set_loops()
		var y0 := (0.25 * sin(i * 1.3)) * s
		bob.tween_property(shard, "position:y", y0 + 0.12 * s, 1.4 + 0.2 * i).set_trans(Tween.TRANS_SINE)
		bob.tween_property(shard, "position:y", y0 - 0.12 * s, 1.4 + 0.2 * i).set_trans(Tween.TRANS_SINE)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 16.0).from(0.0)


## A falling stream from `top` down to height `bottom`, turned to the camera round its upright
## axis: water (`grain` 0) or sand (`grain` 1).
static func _stream(n: Node3D, top: Vector3, bottom: float, w: float, col: Color, hi: Color, speed: float, grain: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.center_offset = Vector3(0.0, -0.5, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader("stream")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("hi", hi)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("grain", grain)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = top
	mi.scale = Vector3(w, top.y - bottom, 1.0)
	n.add_child(mi)


## Rings spreading on water where the stream lands.
static func _ripples(n: Node3D, at: Vector3, size: float, col: Color) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _mat("ripple", col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	n.add_child(mi)


## The mushrooms breathe: a slow swell and settle.
static func _breathe(mi: MeshInstance3D, s: float) -> void:
	var tw := mi.create_tween().set_loops()
	tw.tween_property(mi, "scale", Vector3(s * 0.985, s * 1.035, s * 0.985), 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mi, "scale", Vector3(s * 1.01, s * 0.985, s * 1.01), 1.7).set_trans(Tween.TRANS_SINE)


## The turntable turns the cart round, slowly.
static func _turn(mi: MeshInstance3D, secs: float) -> void:
	var y0 := mi.rotation.y
	var tw := mi.create_tween().set_loops()
	tw.tween_property(mi, "rotation:y", y0 + TAU, secs).from(y0)


## Loose pages fluttering round the open book.
static func _pages(n: Node3D, at: Vector3, s: float) -> void:
	var ring := Node3D.new()
	ring.position = at
	ring.set_meta("moves", true)
	n.add_child(ring)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.76, 0.56)
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.45)
	m.emission_energy_multiplier = 0.12
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.26) * s
	for i in 3:
		var a := TAU * i / 3.0
		var page := MeshInstance3D.new()
		page.mesh = q
		page.material_override = m
		page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		page.position = Vector3(cos(a) * 0.62 * s, 0.1 * s * i, sin(a) * 0.62 * s)
		page.rotation = Vector3(-1.1, -a, 0.3)
		ring.add_child(page)
		var flap := page.create_tween().set_loops()
		var t := 0.55 + 0.12 * i
		flap.tween_property(page, "rotation:x", -0.5, t).set_trans(Tween.TRANS_SINE)
		flap.parallel().tween_property(page, "position:y", (0.1 * i + 0.15) * s, t).set_trans(Tween.TRANS_SINE)
		flap.tween_property(page, "rotation:x", -1.4, t).set_trans(Tween.TRANS_SINE)
		flap.parallel().tween_property(page, "position:y", (0.1 * i - 0.05) * s, t).set_trans(Tween.TRANS_SINE)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", -TAU, 9.0).from(0.0)


## The forge hammer: it rises, falls on the hot iron, and the sparks fly.
static func _hammer(n: Node3D, iron: Vector3, s: float) -> void:
	var arm := Node3D.new()
	arm.position = iron + Vector3(0.72, 0.16, 0.05) * s
	arm.set_meta("moves", true)
	n.add_child(arm)
	var wood := U.mat(Color(0.36, 0.22, 0.12), 0.85)
	var iron_m := StandardMaterial3D.new()
	iron_m.albedo_color = Color(0.22, 0.22, 0.25)
	iron_m.roughness = 0.45
	iron_m.metallic = 0.2
	iron_m.rim_enabled = true
	iron_m.rim = 0.35
	var handle := U.box(arm, Vector3(0.68, 0.06, 0.06) * s, wood, Vector3(-0.36, 0.0, 0.0) * s)
	handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var head := U.box(arm, Vector3(0.16, 0.26, 0.17) * s, iron_m, Vector3(-0.72, 0.0, 0.0) * s)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var face := U.box(arm, Vector3(0.18, 0.05, 0.19) * s, iron_m, Vector3(-0.72, -0.13, 0.0) * s)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sp := _sparks(n, iron + Vector3.UP * 0.05 * s, 0.08, Color(1.0, 0.7, 0.25), 18, 0.7, Vector3.UP * 3.2, 0.09, 9.0)
	sp.one_shot = true
	sp.explosiveness = 1.0
	sp.spread = 70.0
	sp.emitting = false
	var flash: OmniLight3D = null
	if Game._high_graphics:
		flash = OmniLight3D.new()
		flash.light_color = Color(1.0, 0.6, 0.25)
		flash.light_energy = 0.0
		flash.omni_range = 3.5
		flash.position = iron + Vector3.UP * 0.3 * s
		n.add_child(flash)
	arm.rotation.z = -1.15
	var tw := arm.create_tween().set_loops()
	tw.tween_property(arm, "rotation:z", 0.02, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _strike(sp, flash))
	tw.tween_property(arm, "rotation:z", -0.18, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(arm, "rotation:z", 0.0, 0.08)
	tw.tween_interval(0.22)
	tw.tween_property(arm, "rotation:z", -1.15, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.3)


static func _strike(sp: CPUParticles3D, flash: OmniLight3D) -> void:
	if is_instance_valid(sp):
		sp.restart()
	if flash and is_instance_valid(flash):
		var tw := flash.create_tween()
		tw.tween_property(flash, "light_energy", 2.0, 0.04)
		tw.tween_property(flash, "light_energy", 0.0, 0.3)


## The caught star spins and pulses in its ring, little stars circling it.
static func _star(n: Node3D, at: Vector3, s: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _mat("star", Color(1.0, 0.82, 0.4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3.ONE * 0.85 * s
	n.add_child(mi)
	var orbit := Node3D.new()
	orbit.position = at
	orbit.rotation = Vector3(0.5, 0.0, 0.35)
	orbit.set_meta("moves", true)
	n.add_child(orbit)
	for i in 4:
		var a := TAU * i / 4.0
		var dot := MeshInstance3D.new()
		dot.mesh = q
		dot.material_override = _mat("star", Color(0.75, 0.8, 1.0))
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.position = Vector3(cos(a), 0.0, sin(a)) * 0.95 * s
		dot.scale = Vector3.ONE * (0.26 if i % 2 == 0 else 0.18) * s
		orbit.add_child(dot)
	var tw := orbit.create_tween().set_loops()
	tw.tween_property(orbit, "rotation:y", TAU, 7.0).from(0.0)


# ------------------------------------------------------------------ materials

static func _dot_mat(add: bool) -> StandardMaterial3D:
	var key := "dot%s" % add
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if add:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = U.soft_circle()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.no_depth_test = false
		_mats[key] = m
	return _mats[key]


static func _mat(kind: String, col: Color) -> ShaderMaterial:
	var key := kind + col.to_html()
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader(kind)
		m.set_shader_parameter("col", col)
		m.render_priority = 1
		_mats[key] = m
	return _mats[key]


const _BILLBOARD := """
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
"""

static func _shader(kind: String) -> Shader:
	if _shaders.has(kind):
		return _shaders[kind]
	var sh := Shader.new()
	match kind:
		"flame":
			sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color;
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 1.7 + MODEL_MATRIX[3].y * 5.3;
""" + _BILLBOARD + """}
void fragment() {
	float t = TIME + seed;
	float h = 0.82 + 0.12 * sin(t * 9.0) + 0.06 * sin(t * 23.0);
	float v = (1.0 - UV.y) / h;
	float x = (UV.x - 0.5) * 2.0;
	x += 0.25 * v * v * sin(t * 6.0 + v * 5.0);
	float w = max(0.7 * pow(max(1.0 - v, 0.0), 0.55) * smoothstep(-0.05, 0.2, v), 0.001);
	float body = (1.0 - smoothstep(w * 0.35, w, abs(x))) * (1.0 - step(1.0, v));
	float core = (1.0 - smoothstep(0.0, w * 0.6, abs(x))) * (1.0 - smoothstep(0.15, 0.75, v));
	vec3 c = mix(col.rgb, vec3(1.0, 0.95, 0.78), core);
	ALBEDO = c * body * col.a * 1.4;
}
"""
		"star":
			sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color;
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 1.7;
""" + _BILLBOARD + """}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float ang = TIME * 0.9 + seed;
	p = vec2(p.x * cos(ang) - p.y * sin(ang), p.x * sin(ang) + p.y * cos(ang));
	float r = length(p);
	float a = atan(p.y, p.x);
	float spikes = pow(abs(cos(a * 2.0)), 16.0) + 0.55 * pow(abs(cos(a * 2.0 + 0.785398)), 24.0);
	float star = 1.0 - smoothstep(0.0, 1.0, r / (0.18 + 0.82 * spikes));
	float core = 1.0 - smoothstep(0.0, 0.22, r);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.4 + seed);
	ALBEDO = mix(col.rgb, vec3(1.0, 0.98, 0.9), core) * (star * 0.85 + core * 0.6) * col.a * pulse;
}
"""
		"ripple":
			sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float p = fract(TIME * 0.5 + float(i) / 3.0);
		a += (1.0 - smoothstep(0.0, 0.05 + 0.04 * p, abs(r - p))) * (1.0 - p) * smoothstep(0.0, 0.12, p);
	}
	ALBEDO = col.rgb * a * col.a;
}
"""
		"stream":
			sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color;
uniform vec4 hi : source_color;
uniform float speed = 2.0;
uniform float grain = 0.0;
void vertex() {
	// turned round its own upright axis to the camera
	vec3 up = MODEL_MATRIX[1].xyz;
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(cross(normalize(up), to_cam)) * length(MODEL_MATRIX[0].xyz);
	vec3 fwd = normalize(cross(side, up));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(up, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float y = UV.y;
	float w = mix(0.55, 1.0, y);
	float edge = 1.0 - smoothstep(w * 0.55, w, abs(x));
	float flow = fract(y * 4.0 - TIME * speed + x * 0.25);
	float bands = 0.55 + 0.45 * smoothstep(0.0, 0.5, flow) * (1.0 - smoothstep(0.5, 1.0, flow));
	vec2 cell = floor(vec2(UV.x * 10.0, UV.y * 70.0 - TIME * speed * 24.0));
	float n = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float body = mix(bands, 0.45 + 0.55 * n, grain);
	vec3 c = mix(col.rgb, hi.rgb, body * (1.0 - abs(x) * 0.8));
	ALBEDO = c;
	ALPHA = edge * col.a * mix(0.75 + 0.25 * bands, 0.55 + 0.45 * n, grain) * smoothstep(0.0, mix(0.05, 0.4, grain), y) * (1.0 - smoothstep(0.96, 1.0, y));
}
"""
	_shaders[kind] = sh
	return sh
