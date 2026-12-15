class_name PrizePiece
extends RefCounted
## Dec 14 aura re-score, fix 1 ("the top prizes"): all 8 critics found the Mastery 20 auras
## weaker than the levels below them in a fight (Worldbreaker and Nightlord "faint marks on the
## floor", Gaoler "teal confetti", Lionheart "a yellow blur", Starsage's rings "an enemy's
## target circle") and the $4.99 Crypt King's crown "white pegs". Each top prize now wears one
## solid piece of its own, on or over the hero, hard-edged with a dark rim like the heroes
## themselves, built to read from the steep fight camera as well as on the Style pedestal:
##   Lionheart    a lion's mane, a collar of gold and orange flame-petals round the head
##   Worldbreaker three storm boulders with glowing veins, circling at the hip
##   Starsage     a gold armillary sphere turning round the hat, a star over its tip
##   Nightlord    shadow wings of dagger feathers, silver-edged, behind the shoulders
##   Gaoler       a bronze ring of six gold keys standing behind the head like a halo
##   Crypt King   a gold crown, five points with soulfire gems
## make() is called by LookFx.aura_fx, so the pedestal, the cards, the IN A FIGHT window and
## the run all show the same piece.

const HEAD_Y := 1.55   # (the middle of a hero's head, in the hero's own space)


static func make(aura: Dictionary, stage: bool) -> Node3D:
	var k := 1.0 if stage else 1.18   # (a little bigger in a run: seen from far above)
	if aura.get("sigil", false):
		return crown(k)
	# (Dec 14 re-score fix 5, "names true, twins split": a few lower auras wear a piece too,
	# named by their "piece", in place of their stickers)
	match str(aura.get("piece", "")):
		"storm":
			return storm_cloud(k, stage)
		"wreath":
			return laurel_wreath(k)
		"shadow_crown":
			return shadow_crown(k)
		"axe_crest":
			return axe_crest(k, stage)
		"war_banner":
			return war_banner(k, stage)
		"pole_star":
			return pole_star(k, stage)
		"comets":
			return CometRing.make(aura, k, stage, false)
		"crowned_comet":
			return CometRing.make(aura, k, stage, true)
	match str(aura.get("motif", "")):
		"mane":
			return lion_mane(k)
		"lightning":
			return storm_stones(aura.get("ink", Color(0.3, 0.95, 1.0)), k)
		"orrery":
			return armillary(k)
		"blades":
			return shadow_wings(k)
		"gaol":
			return key_ring(k)
	return null


static func has_piece(aura: Dictionary) -> bool:
	return aura.get("sigil", false) or aura.has("piece") or str(aura.get("motif", "")) in ["mane", "lightning", "orrery", "blades", "gaol"]


## A piece's life: its own slow turn, a bob, wings that beat, and (for the wings) the hero's
## facing. In a run the aura's node is held still against the hero's turning (Hero:
## _aura_fx.rotation.y), so a piece that must sit behind the hero reads the facing itself.
class Piece extends Node3D:
	var spin := 0.0
	var sway := 0.0   # (Dec 14 fix 5: a slow rock about its facing, the Warlord's crest)
	var bob := 0.0
	var bob_speed := 1.6
	var face := false
	var flap := 0.0
	var wings: Array[Node3D] = []
	var tumble: Array[Node3D] = []
	var _t := 0.0
	var _y := 0.0

	func _ready() -> void:
		_y = position.y
		_t = randf() * 10.0

	func _process(delta: float) -> void:
		_t += delta
		if bob != 0.0:
			position.y = _y + bob * sin(_t * bob_speed)
		if face:
			var host := get_parent().get_parent() as Node3D if get_parent() != null else null
			if host != null:
				global_rotation = Vector3(0.0, host.global_rotation.y, 0.0)
		elif spin != 0.0:
			rotation.y += spin * delta
		if sway != 0.0:
			rotation.z = sway * sin(_t * 1.3)
		for i in wings.size():
			var w := wings[i]
			w.rotation.z = (1.0 if i == 0 else -1.0) * flap * (0.5 + 0.5 * sin(_t * 2.4))
		for i in tumble.size():
			var r := tumble[i]
			r.rotation.x += delta * (0.9 + 0.3 * i)
			r.rotation.z += delta * (0.6 + 0.2 * i)


## A solid, lightly lit material with a dark rim drawn round it (the hull trick the heroes'
## own line uses: the mesh again, pushed out along its normals, back faces only).
static func _mat(col: Color, glow := 0.35, metal := 0.0, rough := 0.55, rim := Color(0.06, 0.035, 0.06), rim_w := 0.016) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = glow
	if rim_w > 0.0:
		var r := StandardMaterial3D.new()
		r.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r.albedo_color = rim
		r.cull_mode = BaseMaterial3D.CULL_FRONT
		r.grow = true
		r.grow_amount = rim_w
		m.next_pass = r
	return m


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	parent.add_child(mi)
	return mi


## A flat blade-shaped petal: a prism whose point runs along `out`, its flat face toward `up`.
static func _blade(parent: Node3D, mesh: PrismMesh, mat: Material, base: Vector3, out: Vector3, up: Vector3) -> MeshInstance3D:
	var y := out.normalized()
	var z := (up - y * up.dot(y)).normalized()
	var x := y.cross(z)
	var mi := _mi(parent, mesh, mat)
	mi.transform = Transform3D(Basis(x, y, z), base + y * mesh.size.y * 0.5)
	return mi


static func _prism(w: float, length: float, thick: float) -> PrismMesh:
	var p := PrismMesh.new()
	p.size = Vector3(w, length, thick)
	return p


## Lionheart: a lion's mane round the head, two rings of flame-petals (long gold and orange
## outside, short deep orange inside), leaning up and out, breathing a little.
static func lion_mane(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeMane"
	root.position.y = HEAD_Y
	root.spin = 0.25
	root.scale = Vector3.ONE * k
	var gold := _mat(Color(1.0, 0.74, 0.18), 0.45, 0.3, 0.45, Color(0.24, 0.1, 0.02))
	var orange := _mat(Color(0.98, 0.46, 0.1), 0.4, 0.2, 0.5, Color(0.24, 0.08, 0.02))
	var deep := _mat(Color(0.8, 0.3, 0.06), 0.3, 0.1, 0.6, Color(0.2, 0.06, 0.02))
	var long := _prism(0.24, 0.5, 0.07)
	var short := _prism(0.22, 0.36, 0.07)
	var inner := _prism(0.2, 0.26, 0.06)
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var out := (d + Vector3(0, 0.32, 0)).normalized()
		_blade(root, long if i % 2 == 0 else short, gold if i % 2 == 0 else orange, d * 0.3, out, Vector3.UP)
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_blade(root, inner, deep, d * 0.26 + Vector3(0, 0.08, 0), (d + Vector3(0, 0.55, 0)).normalized(), Vector3.UP)
	return root


## Worldbreaker: three storm boulders circling at the hip, slate dark with veins of the
## aura's lightning glowing in them, each tumbling slowly (the lightning that leaps to the
## floor, Fx "lightning", still runs between them).
static func storm_stones(glow: Color, k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeStones"
	root.position.y = 0.8
	root.spin = 0.9
	root.bob = 0.08
	var sh := Shader.new()
	sh.code = STONE
	var rock := SphereMesh.new()
	rock.radius = 0.2
	rock.height = 0.4
	rock.radial_segments = 5   # (chunky facets: round and smooth they read as black bombs)
	rock.rings = 3
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("seed", float(i) * 2.3)
		var rim := StandardMaterial3D.new()
		rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rim.albedo_color = Color(0.03, 0.03, 0.05)
		rim.cull_mode = BaseMaterial3D.CULL_FRONT
		rim.grow = true
		rim.grow_amount = 0.016
		m.next_pass = rim
		var a := TAU * i / 3.0
		var holder := Node3D.new()
		holder.position = Vector3(cos(a), 0.12 * sin(a * 2.0), sin(a)) * 1.05 * k
		root.add_child(holder)
		var r := _mi(holder, rock, m)
		r.scale = Vector3(1.35, 0.8, 1.1) * (1.0 + 0.15 * (i % 2)) * k
		root.tumble.append(r)
	return root


const STONE := """
shader_type spatial;
uniform vec4 glow : source_color = vec4(0.3, 0.95, 1.0, 1.0);
uniform float seed = 0.0;
varying vec3 op;
void vertex() { op = VERTEX * 8.0 + vec3(seed); }
void fragment() {
	// veins: where two slow waves cross near zero, a thin bright crack
	float a = sin(op.x + 1.3 * sin(op.y * 1.1 + seed));
	float b = sin(op.z * 1.2 + op.y * 0.8 - seed);
	float v = min(abs(a), abs(b));
	float crack = 1.0 - smoothstep(0.04, 0.2, v);
	float pulse = 0.7 + 0.3 * sin(TIME * 3.0 + seed * 1.7);
	vec3 slate = vec3(0.36, 0.38, 0.44) * (0.8 + 0.2 * sin(op.y * 0.7 + op.x * 0.4));   // (stone grey: near black they read as bombs)
	ALBEDO = mix(slate, glow.rgb * 0.6, crack);
	EMISSION = glow.rgb * crack * 2.6 * pulse;
	ROUGHNESS = 0.92;
}
"""


## Starsage: a gold armillary sphere turning round the Mage's hat, three thin gold rings at
## different tilts, a small bright star over the hat's tip, two midnight-blue planets riding them.
static func armillary(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeArmillary"
	root.position.y = 1.98   # (round the Mage's tall hat, which pokes up through it: over the hat it was off the top of the Style screen)
	root.spin = 0.5
	root.bob = 0.05
	root.scale = Vector3.ONE * k
	var gold := _mat(Color(1.0, 0.8, 0.32), 0.5, 0.8, 0.3, Color(0.2, 0.1, 0.02), 0.012)
	var blue := _mat(Color(0.32, 0.46, 1.0), 0.6, 0.2, 0.4, Color(0.04, 0.04, 0.14), 0.012)
	var star := StandardMaterial3D.new()
	star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.albedo_color = Color(1.0, 0.95, 0.7)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.44
	ring.outer_radius = 0.5
	ring.rings = 32
	ring.ring_segments = 6
	var tilts := [Vector3(0.45, 0.0, 0.0), Vector3(-0.35, 0.0, 0.9), Vector3(0.0, 0.0, -1.2)]
	for i in 3:
		var rr := _mi(root, ring, gold)
		rr.rotation = tilts[i]
		rr.scale = Vector3.ONE * (1.0 - 0.12 * i)
	var core := SphereMesh.new()   # (the star at its heart rides the top ring, over the hat's tip)
	core.radius = 0.09
	core.height = 0.18
	_mi(root, core, star, Vector3(0, 0.36, 0))
	var planet := SphereMesh.new()
	planet.radius = 0.065
	planet.height = 0.13
	_mi(root, planet, blue, Vector3(0.47, 0.0, 0.0).rotated(Vector3.RIGHT, 0.45))
	_mi(root, planet, blue, Vector3(0.0, 0.0, -0.41).rotated(Vector3.FORWARD, -1.2))
	return root


## Nightlord: shadow wings behind the Rogue's shoulders, five dagger feathers each, near-black
## violet with a silver edge (a dark piece reads by its light rim on a dark floor), beating
## slowly. They turn with the hero.
static func shadow_wings(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeWings"
	root.position.y = 1.2
	root.face = true
	root.flap = 0.16
	var dark := _mat(Color(0.13, 0.08, 0.24), 0.28, 0.2, 0.5, Color(0.84, 0.88, 1.0), 0.022)
	# (first try: five thin feathers each read as more of the circling daggers; seven broad
	# ones, fanned from level to steep, make the wing's outline)
	var lens := [1.25, 1.17, 1.07, 0.96, 0.84, 0.7, 0.56]
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(0.15 * side, 0.0, 0.22) * k
		root.add_child(wing)
		root.wings.append(wing)
		for j in lens.size():
			var up_a := deg_to_rad(-6.0 + 13.0 * j)
			var out := Vector3(side * cos(up_a), sin(up_a), 0.55).normalized()
			_blade(wing, _prism(0.27 * k, lens[j] * k, 0.05 * k), dark, Vector3(0, 0.025 * j, 0.02 * j) * k, out, Vector3(0, 0.3, 1.0))
	return root


## Gaoler: the keys of a whole gaol, six gold keys on a bronze ring standing behind the
## Warden's head like a halo and slowly turning. It is turned to face the camera, so every key
## shows its whole outline (bow, shaft and teeth); lying flat over the head it read from the
## fight camera as a dark hoop and a few gold specks.
static func key_ring(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeKeys"
	root.position = Vector3(0.0, HEAD_Y + 0.12, -0.34)
	root.bob = 0.05
	var tilt := Node3D.new()
	tilt.rotation.x = deg_to_rad(75.0 if k <= 1.0 else 40.0)   # (face the pedestal camera / the steep fight camera)
	tilt.scale = Vector3.ONE * k * 0.7
	root.add_child(tilt)
	var wheel := Piece.new()
	wheel.spin = 0.55
	tilt.add_child(wheel)
	var iron := _mat(Color(0.5, 0.42, 0.34), 0.22, 0.8, 0.4, Color(0.05, 0.035, 0.02), 0.016)
	var gold := _mat(Color(1.0, 0.78, 0.3), 0.5, 0.7, 0.35, Color(0.22, 0.12, 0.02), 0.014)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.38
	ring.outer_radius = 0.46
	ring.rings = 32
	ring.ring_segments = 6
	_mi(wheel, ring, iron)
	var bow := TorusMesh.new()
	bow.inner_radius = 0.06
	bow.outer_radius = 0.12
	bow.rings = 14
	bow.ring_segments = 5
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.034
	shaft.bottom_radius = 0.034
	shaft.height = 0.34
	shaft.radial_segments = 6
	var bit := BoxMesh.new()
	bit.size = Vector3(0.05, 0.12, 0.1)
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.05, 0.05, 0.07)
	for i in 6:
		var a := TAU * i / 6.0
		var key := Node3D.new()
		# (each key points straight out from the ring, its bow threaded on it)
		key.position = Vector3(cos(a), 0.0, sin(a)) * 0.5
		key.rotation = Vector3(0.0, -a, deg_to_rad(90.0))
		wheel.add_child(key)
		var b := _mi(key, bow, gold, Vector3(0, -0.04, 0))
		b.rotation.z = PI * 0.5
		_mi(key, shaft, gold, Vector3(0, -0.3, 0))
		_mi(key, bit, gold, Vector3(0, -0.42, 0.07))
		_mi(key, tooth, gold, Vector3(0, -0.32, 0.07))
	return root


## The Crypt King: a gold crown over the head, a deep band and five tall points, a green
## soulfire gem at each point's foot (the bone spikes it had read as white pegs or candles
## from the fight camera; gold with a dark rim reads as a crown).
static func crown(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeCrown"
	root.position.y = 2.12 if k <= 1.0 else 2.25
	root.spin = 0.45
	root.bob = 0.04
	root.scale = Vector3.ONE * k * 1.1
	var gold := _mat(Color(1.0, 0.78, 0.24), 0.45, 0.85, 0.3, Color(0.2, 0.1, 0.02), 0.014)
	var gem := StandardMaterial3D.new()
	gem.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gem.albedo_color = Color(0.4, 1.0, 0.55)
	var band := CylinderMesh.new()
	band.top_radius = 0.37
	band.bottom_radius = 0.33
	band.height = 0.17
	band.radial_segments = 24
	band.cap_top = false
	band.cap_bottom = false
	var bm := gold.duplicate() as StandardMaterial3D
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.next_pass = gold.next_pass
	_mi(root, band, bm)
	var point := _prism(0.24, 0.3, 0.05)
	var g := SphereMesh.new()
	g.radius = 0.058
	g.height = 0.116
	g.radial_segments = 8
	g.rings = 4
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(cos(a), 0.0, sin(a))
		_blade(root, point, gold, d * 0.36 + Vector3(0, 0.06, 0), (Vector3.UP + d * 0.18).normalized(), d)
		_mi(root, g, gem, d * 0.385 + Vector3(0, 0.0, 0))
	return root


# ---------------------------------------------------------------- Dec 14 re-score, fix 5
# "Names true, twins split." The eight critics: "Stormcaller has no storm", "Laurel reads as
# wheat", "Shadow King: grey pods, no shadow and no king", "Bone King Comet = Comet with another
# sprite", "Warlord = Paladin, gold weapons going round", "Polestar = Arcane Frost, loose gems".


## Stormcaller: one dark slate storm cloud over the head, lit along its edge, with yellow
## lightning striking the floor round the hero every second or two (Fx.lightning, slowed), and
## a strike on every dash (Hero.dash, Fx.zap).
static func storm_cloud(k: float, stage: bool) -> Node3D:
	var root := Piece.new()
	root.name = "PieceStorm"
	# (re-score 2 fix 3, "a tiny grey lump on the helmet, a dirty smudge; double it, float it
	# higher toward the camera, a white-lilac rim": in a run wider and flatter, high over and
	# behind the head on the screen, clear of the helmet, a thicker white-lilac rim)
	root.position = Vector3(0.0, 2.0, 0.35) if stage else Vector3(0.0, 2.75, -0.85)   # (on the pedestal behind the head, its lumps round it: higher, the Style window's top cut it off. In a run back and up, a gap of sky under it: lower it sat on the helmet like a dark hat)
	root.spin = 0.18
	root.bob = 0.05
	var body := Node3D.new()
	body.scale = Vector3.ONE * k if stage else Vector3(1.4, 1.1, 1.4) * k
	root.add_child(body)
	var slate := _mat(Color(0.2, 0.22, 0.3), 0.12, 0.0, 0.9, Color(0.75, 0.88, 1.0) if stage else Color(0.9, 0.86, 1.0), 0.022 if stage else 0.034)   # (dark slate: lighter, it was the lilac puff again)
	var deep := _mat(Color(0.1, 0.11, 0.16), 0.06, 0.0, 0.9, Color(0.04, 0.05, 0.08), 0.016)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 12
	ball.rings = 6
	# [x, y, z, radius]: a long cloud, a high crown in the middle, rounded lumps along it
	var lumps := [[0.0, 0.08, 0.0, 0.27], [-0.3, 0.0, 0.03, 0.21], [0.31, -0.01, -0.02, 0.22], [-0.14, 0.14, 0.14, 0.18],
		[0.15, 0.15, -0.12, 0.19], [0.03, 0.12, 0.17, 0.17], [0.05, 0.02, -0.2, 0.18], [-0.47, -0.06, 0.0, 0.14], [0.49, -0.07, 0.03, 0.14]]
	for l in lumps:
		var mi := _mi(body, ball, slate, Vector3(l[0], l[1], l[2]))
		mi.scale = Vector3(1.0, 0.78, 0.95) * float(l[3]) * 2.0
	var under := _mi(body, ball, deep, Vector3(0.0, -0.09, 0.0))   # (its dark underside: a storm, not a puff of smoke)
	under.scale = Vector3(1.6, 0.3, 0.75) * 0.5
	var bolts := Fx.lightning(Color(1.0, 1.0, 0.86), Color(1.0, 0.82, 0.18), Color(1.0, 0.95, 0.55), 2, 1.15, root.position.y - 0.05, -0.12, 1.3, 0.36)
	root.add_child(bolts)
	return root


## Laurel (the Daily Crypt winner's): a gold laurel wreath worn round the head, two branches of
## paired gold leaves meeting at the front, its leaves tipped up and out so they read from the
## side and from far above.
static func laurel_wreath(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PieceWreath"
	root.position.y = 2.0 if k <= 1.0 else 2.22   # (over the tallest head: lower, the Barbarian's bear hood swallowed it)
	root.bob = 0.03
	root.scale = Vector3.ONE * k
	if k <= 1.0:
		root.rotation.x = deg_to_rad(-22.0)   # (on the pedestal its back raised to the camera: level, it was a thin gold line, a nest on the hood)
	else:
		# (re-score 2 fix 3: "from the top camera the wreath is a thin gold scribble on the
		# hair; twice as thick, tilted toward the camera, floating above the head") in a run
		# bigger, up and a little back, its back raised so it faces the fight camera
		root.position = Vector3(0.0, 2.7, -0.3)
		root.scale = Vector3.ONE * k * 1.35
		root.rotation.x = deg_to_rad(35.0)
	var turn := Piece.new()
	turn.spin = 0.2
	root.add_child(turn)
	var gold := _mat(Color(1.0, 0.76, 0.2), 0.42, 0.65, 0.4, Color(0.24, 0.12, 0.02), 0.012)
	var pale := _mat(Color(1.0, 0.9, 0.5), 0.5, 0.55, 0.4, Color(0.24, 0.12, 0.02), 0.012)
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 8
	leaf.rings = 4
	var stem := TorusMesh.new()
	stem.inner_radius = 0.31
	stem.outer_radius = 0.335
	stem.rings = 28
	stem.ring_segments = 5
	_mi(turn, stem, _mat(Color(0.78, 0.5, 0.12), 0.3, 0.6, 0.45, Color(0.2, 0.1, 0.02), 0.01))
	var R := 0.322
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var th := side * (0.42 + i * 0.315)   # (from the front, round to the back)
			var at := Vector3(sin(th), 0.0, cos(th)) * R
			var out := Vector3(sin(th), 0.0, cos(th))
			var tg := -side * Vector3(cos(th), 0.0, -sin(th))   # (towards the front, where the branches meet)
			var sz := 1.0 - 0.035 * i
			_leaf(turn, leaf, gold if i % 2 == 0 else pale, at + (tg * 0.07 + out * 0.07 + Vector3.UP * 0.035) * sz, (tg + out * 0.75 + Vector3.UP * 0.4).normalized(), (Vector3.UP + out).normalized(), Vector3(0.1, 0.03, 0.22) * sz)
			_leaf(turn, leaf, pale if i % 2 == 0 else gold, at + (tg * 0.07 - out * 0.02 + Vector3.UP * 0.07) * sz, (tg - out * 0.2 + Vector3.UP * 0.75).normalized(), (out + Vector3.UP * 0.3).normalized(), Vector3(0.09, 0.03, 0.2) * sz)
	return root


## A leaf: a flattened ball `size` across (width, thickness, length), lying along `along`
## with its flat face toward `normal`, centred at `at`.
static func _leaf(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, along: Vector3, normal: Vector3, size: Vector3) -> MeshInstance3D:
	var z := along.normalized()
	var y := (normal - z * normal.dot(z)).normalized()
	var x := y.cross(z)
	var mi := _mi(parent, mesh, mat)
	mi.transform = Transform3D(Basis(x * size.x, y * size.y, z * size.z), at)
	return mi


## Shadow King: a black crown edged in gold over the hood, seven jagged points, dark smoke
## curling up off it and trailing behind as the Rogue runs (the grey pods "read as seeds,
## footballs or cocoons, with no shadow and no king").
static func shadow_crown(k: float) -> Node3D:
	var root := Piece.new()
	root.name = "PieceShadowCrown"
	root.position.y = 2.02 if k <= 1.0 else 2.12
	root.spin = 0.35
	root.bob = 0.04
	var body := Piece.new()   # (in a run it turns, under the tilt: turning the tilted root wobbled it)
	body.scale = Vector3.ONE * k * 1.05
	root.add_child(body)
	var run := k > 1.0
	if run:
		root.spin = 0.0
		body.spin = 0.35
		# (re-score 2 fix 3: "a dark crown on a blue hood disappears at phone size; violet rim
		# glow, 1.3x") in a run bigger, lifted off the hood and tipped to the camera, its edge
		# thicker and its black lit violet
		root.position = Vector3(0.0, 2.5, -0.25)
		root.rotation.x = deg_to_rad(30.0)
		body.scale = Vector3.ONE * k * 1.38
	var black := _mat(Color(0.09, 0.06, 0.13), 0.12, 0.4, 0.35, Color(1.0, 0.76, 0.26), 0.024 if run else 0.016)
	if run:
		black.emission = Color(0.42, 0.18, 0.8)
		black.emission_energy_multiplier = 0.4
	var band := CylinderMesh.new()
	band.top_radius = 0.34
	band.bottom_radius = 0.3
	band.height = 0.14
	band.radial_segments = 21
	band.cap_top = false
	band.cap_bottom = false
	var bm := black.duplicate() as StandardMaterial3D
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.next_pass = black.next_pass
	_mi(body, band, bm)
	var gem := StandardMaterial3D.new()
	gem.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gem.albedo_color = Color(1.0, 0.78, 0.28)
	var g := SphereMesh.new()
	g.radius = 0.045
	g.height = 0.09
	g.radial_segments = 8
	g.rings = 4
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var tall := 0.42 if i % 2 == 0 else 0.28
		var lean := (Vector3.UP + d * (0.32 if i % 2 == 0 else 0.18) + Vector3(-d.z, 0, d.x) * 0.12).normalized()   # (jagged: each leans out and a little round)
		_blade(body, _prism(0.17, tall, 0.05), black, d * 0.33 + Vector3(0, 0.04, 0), lean, d)
		if i % 2 == 0:
			_mi(body, g, gem, d * 0.345 + Vector3(0, -0.01, 0))
	root.add_child(_smoke(0.32 * k))
	return root


## Dark smoke rising off a piece and left behind as the hero moves (drawn normally, not added:
## added light cannot be dark).
static func _smoke(radius: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Smoke"
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 48
	t.height = 48
	m.albedo_texture = t
	q.material = m
	p.mesh = q
	p.amount = 12
	p.lifetime = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.6
	p.emission_ring_height = 0.05
	p.direction = Vector3.UP
	p.spread = 22.0
	p.initial_velocity_min = 0.22
	p.initial_velocity_max = 0.42
	p.gravity = Vector3(0, 0.12, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.6))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(0.1, 0.05, 0.16, 0.0), Color(0.1, 0.05, 0.16, 0.7), Color(0.06, 0.03, 0.1, 0.0)])
	p.color_ramp = fade
	p.position.y = 0.12
	return p


## Warlord: two great-axes crossed behind the back like a war crest, steel bits with a hot
## orange edge on dark iron hafts, standing up behind the hero and turned to the camera,
## rocking slowly (the three small gold axes going round were Paladin's swords again).
static func axe_crest(k: float, stage: bool) -> Node3D:
	var root := Piece.new()
	root.name = "PieceAxeCrest"
	root.position = Vector3(0.0, 1.5, 0.4) if stage else Vector3(0.0, 2.1, -1.05)   # (in a run up and back, crossing over the head: nearer, the X lay over the hero's body)
	if stage:
		root.rotation.y = PI   # (the pedestal camera looks from the hero's front: behind is +z there, and the steel faces it)
	root.bob = 0.03
	root.sway = 0.06
	var tilt := Node3D.new()
	tilt.rotation.x = deg_to_rad(-8.0 if stage else -45.0)   # (face the pedestal camera / the steep fight camera)
	tilt.scale = Vector3.ONE * k * (1.35 if stage else 1.15)
	root.add_child(tilt)
	var iron := _mat(Color(0.26, 0.2, 0.16), 0.08, 0.5, 0.55, Color(0.05, 0.03, 0.02), 0.014)
	var steel := _mat(Color(0.8, 0.82, 0.88), 0.25, 0.85, 0.3, Color(0.05, 0.04, 0.05), 0.016)
	var hot := _mat(Color(1.0, 0.45, 0.08), 0.9, 0.0, 0.6, Color(0.25, 0.06, 0.0), 0.0)
	var haft := CylinderMesh.new()
	haft.top_radius = 0.03
	haft.bottom_radius = 0.034
	haft.height = 1.12
	haft.radial_segments = 6
	var knob := SphereMesh.new()
	knob.radius = 0.055
	knob.height = 0.11
	knob.radial_segments = 8
	knob.rings = 4
	for side in [-1.0, 1.0]:
		var axe := Node3D.new()
		axe.rotation.z = side * (0.8 if stage else 0.62)   # (on the pedestal wider, the bits out past the bear hood: narrower, the hood hid them)
		tilt.add_child(axe)
		_mi(axe, haft, iron)
		_mi(axe, knob, iron, Vector3(0, -0.58, 0))
		_mi(axe, knob, steel, Vector3(0, 0.6, 0))
		for bit in [-1.0, 1.0]:
			# a double-bitted head: each bit a fan, wide at its edge, narrowing in to the haft
			var edge := Vector3(bit * 0.29, 0.44, 0.0)
			_blade(axe, _prism(0.36, 0.25, 0.045), hot, edge + Vector3(bit * 0.025, 0, -0.012), Vector3(-bit, 0, 0), Vector3.BACK)
			_blade(axe, _prism(0.32, 0.24, 0.05), steel, edge, Vector3(-bit, 0, 0), Vector3.BACK)
	return root


## Warlord (re-score 2 repair): a war banner on a pole at his back. The crossed axes behind
## the back (fix 5) read from the fight camera as "a thin dark X, a close icon" and were "lost in
## the whirlwind": now a big rust-orange cloth with gold trim and the black crossed axes on it,
## hung from a crossbar on a dark pole with a steel spearhead, the cloth stirring as he moves.
## It stands beside his head and up-screen of him (behind him in a run), never over his body.
const BANNER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D cloth : source_color, filter_linear_mipmap, repeat_disable;
uniform float wave = 0.07;
void vertex() {
	float free_ = UV.x * 0.6 + UV.y * 0.8;   // (the far edge and the tails move most)
	VERTEX.z += wave * free_ * sin(TIME * 3.2 + UV.x * 4.0 + UV.y * 3.0);
	VERTEX.x += wave * 0.4 * UV.y * sin(TIME * 2.1 + UV.y * 5.0);
}
void fragment() {
	vec4 c = texture(cloth, UV);
	if (c.a < 0.5) { discard; }
	ALBEDO = c.rgb;
	EMISSION = c.rgb * 0.35;   // (it must read on the dark crypt floors)
	ROUGHNESS = 0.9;
}
"""


static func war_banner(k: float, stage: bool) -> Node3D:
	var root := Piece.new()
	root.name = "PieceWarBanner"
	# (on the pedestal beside the head and a little behind it, under the Style window's top;
	# in a run behind him and to one side, up-screen of him from the steep camera)
	root.position = Vector3(0.5, 0.0, 0.3) if stage else Vector3(0.42, 0.0, -0.5)   # (on the pedestal the cloth hangs out to the side: behind, the bear hood hid it)
	if stage:
		root.rotation.y = PI
	var pole_h := 2.0 if stage else 2.85
	var wood := _mat(Color(0.22, 0.13, 0.07), 0.05, 0.0, 0.8, Color(0.04, 0.02, 0.01), 0.014)
	var steel := _mat(Color(0.86, 0.86, 0.9), 0.3, 0.85, 0.3, Color(0.05, 0.04, 0.05), 0.016)
	var gold := _mat(Color(1.0, 0.74, 0.25), 0.4, 0.8, 0.35, Color(0.12, 0.06, 0.0), 0.014)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.035 * k
	pole.bottom_radius = 0.04 * k
	pole.height = pole_h
	pole.radial_segments = 6
	_mi(root, pole, wood, Vector3(0, pole_h * 0.5, 0))
	var tip := Node3D.new()
	tip.position = Vector3(0, pole_h + 0.12 * k, 0)
	root.add_child(tip)
	_blade(tip, _prism(0.16 * k, 0.3 * k, 0.05 * k), steel, Vector3(0, -0.06 * k, 0), Vector3.UP, Vector3.BACK)
	var knob := SphereMesh.new()
	knob.radius = 0.06 * k
	knob.height = 0.12 * k
	_mi(tip, knob, gold, Vector3(0, -0.12 * k, 0))
	# the cloth: tilted back to face the camera above it (in a run the camera looks down
	# steeply; upright, the cloth was a thin strip seen from the top)
	var w := (0.6 if stage else 0.88) * k
	var h := w * 1.5
	var hang := Node3D.new()
	hang.position = Vector3(0, pole_h - 0.08 * k, 0)
	hang.rotation.x = deg_to_rad(-6.0 if stage else -38.0)
	root.add_child(hang)
	var bar := CylinderMesh.new()
	bar.top_radius = 0.025 * k
	bar.bottom_radius = 0.025 * k
	bar.height = w + 0.14 * k
	bar.radial_segments = 6
	var bar_mi := _mi(hang, bar, gold, Vector3(-w * 0.5, 0, 0.02))
	bar_mi.rotation.z = PI * 0.5
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, h)
	pm.subdivide_width = 6
	pm.subdivide_depth = 9
	pm.orientation = PlaneMesh.FACE_Z
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BANNER
	sm.shader = sh
	sm.set_shader_parameter("cloth", load("res://art/ui/charms/war_banner.png"))
	sm.set_shader_parameter("wave", 0.05 if stage else 0.08)
	var cloth := _mi(hang, pm, sm, Vector3(-w * 0.5, -h * 0.5, 0.03))
	cloth.extra_cull_margin = 0.5
	return root


## Polestar: one great eight-point north star over the head, turned to the camera and slowly
## turning, a long cross of light twinkling through it, and three small blue stars of one size
## going round it, a little constellation of its own. (Re-score 2 repair, all 8 critics: the
## three small white four-point stars going round the hero "look exactly like the game's hit
## sparkles", and the great star "sits at the top edge, small": it is half again bigger, lower
## and nearer the head, the small ones blue eight-pointers riding round the great star itself.)
static func pole_star(k: float, stage: bool) -> Node3D:
	var all := Node3D.new()
	all.name = "PiecePoleStar"
	var root := Piece.new()
	root.position = Vector3(0.0, 1.98, 0.35) if stage else Vector3(0.0, 2.35, -0.6)   # (on the pedestal behind the head, its points round it like a halo: higher, the Style window's top cut it off. In a run rising behind the helmet: higher it fell off the top of the picture, bigger and lower it sat on the helmet)
	root.bob = 0.05
	all.add_child(root)
	var tilt := Node3D.new()
	tilt.rotation.x = deg_to_rad(80.0 if stage else 42.0)   # (lying flat it read as a disc from the side)
	tilt.scale = Vector3.ONE * k * (1.0 if stage else 1.25)
	root.add_child(tilt)
	var wheel := Piece.new()
	wheel.spin = 0.4
	tilt.add_child(wheel)
	var ice := _mat(Color(0.82, 0.93, 1.0), 0.85, 0.2, 0.3, Color(0.05, 0.1, 0.32), 0.016)
	var blue := _mat(Color(0.42, 0.66, 1.0), 0.75, 0.2, 0.3, Color(0.05, 0.1, 0.32), 0.016)
	var deep := _mat(Color(0.3, 0.52, 1.0), 0.8, 0.2, 0.3, Color(0.04, 0.08, 0.28), 0.014)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0.0, sin(a))
		var long := i % 2 == 0
		_blade(wheel, _prism(0.2 if long else 0.15, 0.44 if long else 0.27, 0.06), ice if long else blue, d * 0.06, d, Vector3.UP)
	var core := SphereMesh.new()
	core.radius = 0.1
	core.height = 0.2
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(1.0, 1.0, 1.0)
	_mi(wheel, core, white)
	# the three small stars: blue, eight-pointed like the great one, riding round it
	for i in 3:
		var a := TAU * i / 3.0
		var st := Node3D.new()
		st.position = Vector3(cos(a), 0.0, sin(a)) * 0.62
		st.scale = Vector3.ONE * 0.36
		wheel.add_child(st)
		for j in 8:
			var b := TAU * j / 8.0
			var e := Vector3(cos(b), 0.0, sin(b))
			_blade(st, _prism(0.22 if j % 2 == 0 else 0.16, 0.42 if j % 2 == 0 else 0.26, 0.07), deep, e * 0.06, e, Vector3.UP)
		_mi(st, core, white)
	# the cross of light, twinkling
	var flare := Flare.new()
	root.add_child(flare)
	var fm := AuraThings._soft_mat(Color(0.8, 0.92, 1.0, 0.9))
	for sz in [Vector3(0.16, 2.0, 1.0), Vector3(1.2, 0.12, 1.0), Vector3(0.7, 0.7, 1.0)]:
		var q := MeshInstance3D.new()
		q.mesh = AuraThings._soft_quad()
		q.material_override = fm
		q.scale = sz * k * (1.0 if stage else 1.5)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flare.add_child(q)
	return all


## Polestar's cross of light: breathing in and out, a twinkle now and then.
class Flare extends Node3D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var tw := 0.82 + 0.12 * sin(_t * 2.3) + 0.28 * maxf(0.0, sin(_t * 0.9)) ** 12
		scale = Vector3(tw, tw, 1.0)


## The Crowned Comet's own crown: a gold band, five tall points each holding a small gold
## star, a white-hot glow inside it (it is the comet's head). Not the Crypt King's crown.
static func star_crown(k: float) -> Node3D:
	var root := Node3D.new()
	root.name = "StarCrown"
	root.scale = Vector3.ONE * k
	var gold := _mat(Color(1.0, 0.76, 0.24), 0.3, 0.9, 0.3, Color(0.16, 0.07, 0.0), 0.016)
	var pale := _mat(Color(1.0, 0.95, 0.7), 0.7, 0.4, 0.3, Color(0.2, 0.1, 0.0), 0.012)
	var band := CylinderMesh.new()
	band.top_radius = 0.2
	band.bottom_radius = 0.18
	band.height = 0.1
	band.radial_segments = 14
	band.cap_top = false   # (a ring, not a lid: capped, from above it was "a yellow cup")
	band.cap_bottom = false
	# the crown faces the camera along +z: the band's axis lies along y, a ring seen from in front
	var bm := _mat(Color(1.0, 0.76, 0.24), 0.3, 0.9, 0.3, Color(0.16, 0.07, 0.0), 0.016)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mi(root, band, bm, Vector3(0, -0.02, 0)).rotation.x = deg_to_rad(70.0)
	for i in 5:
		var a := lerpf(-0.95, 0.95, i / 4.0)
		var base := Vector3(sin(a) * 0.19, 0.02, cos(a) * 0.06)
		var tall := 0.3 if i == 2 else (0.24 if i in [1, 3] else 0.19)
		_blade(root, _prism(0.1, tall, 0.04), gold, base, Vector3(sin(a) * 0.25, 1.0, 0.0), Vector3.BACK)
		var st := Node3D.new()
		st.position = base + Vector3(sin(a) * 0.25, 1.0, 0.0).normalized() * (tall + 0.05)
		st.scale = Vector3.ONE * 0.2
		root.add_child(st)
		for j in 5:
			var b := TAU * j / 5.0 + PI * 0.5
			var e := Vector3(cos(b), sin(b), 0.0)
			_blade(st, _prism(0.3, 0.42, 0.08), pale, e * 0.05, e, Vector3.BACK)
	var glow := MeshInstance3D.new()
	glow.mesh = AuraThings._soft_quad()
	glow.material_override = AuraThings._soft_mat(Color(1.0, 0.86, 0.45, 0.85))
	glow.scale = Vector3.ONE * 0.34
	glow.position = Vector3(0, 0.0, -0.05)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glow)
	return root


## The Crypt Race's comets (Comet, Crowned Comet): bright heads going round the hero on a tilted
## ring with long tails streaming behind them along their path, so they always circle and never
## point in at the hero (falling in, they "look exactly like incoming enemy shots"). The tail is
## a ribbon redrawn each frame through the points the head has just passed, turned to the camera.
## The Crowned Comet is one great comet in royal blue with a gold crown riding its head.
## (Re-score 2 repair, all 8 critics: "Comet recoloured blue with a tiny crown stuck on", "the
## Crypt King's crown reused", "the blue swoosh washes over the hero": it is its own thing now.
## Its head IS a crown, a gold star crown of its own (five points, a star on each), blazing,
## and it loops round behind the hero's head in a ring turned to the camera, like a halo that
## travels, its thin royal-blue tail always behind the hero, never across the body.)
class CometRing extends Node3D:
	var n := 3
	var radius := 1.0
	var height := 1.2
	var tilt := 0.3
	var speed := 1.5
	var head_r := 0.09
	var tail_len := 1.6   # (radians of the ring behind the head)
	var tail_w := 0.09
	var col_head := Color(1.0, 0.96, 0.8)
	var col_tail := Color(1.0, 0.75, 0.3)
	var col_end := Color(1.0, 0.45, 0.1)
	var heads: Array[Node3D] = []
	var crown_node: Node3D
	var loop := false   # (the Crowned Comet: a ring turned to the camera round `centre`)
	var centre := Vector3.ZERO
	var _ax := Vector3.RIGHT
	var _ay := Vector3.UP
	var _t := 0.0
	var _im := ImmediateMesh.new()

	static func make(aura: Dictionary, k: float, stage: bool, crowned: bool) -> CometRing:
		var c := CometRing.new()
		c.name = "PieceComets"
		var ink: Color = aura.get("ink", Color(1.0, 0.8, 0.35))
		var ink2: Color = aura.get("ink2", Color.WHITE)
		c.radius = (0.88 if stage else 1.08) * (1.05 if crowned else 1.0)
		c.height = 1.25 if stage else 1.15
		if crowned:
			c.n = 1
			c.loop = true
			c.centre = Vector3(0.0, 1.42, 0.38) if stage else Vector3(0.0, 2.15, -0.85)   # (behind the head: on the pedestal behind is +z. In a run well back and over the head: lower, its low point came round in front of the chest and its light washed the hair gold)
			c.radius = 0.56 if stage else 0.7
			c.head_r = 0.12 * k
			c.tail_w = 0.13 * k
			c.tail_len = 2.2
			c.speed = 1.2
			c.col_head = Color(1.0, 0.92, 0.6)
			c.col_tail = Color(1.0, 0.8, 0.32)
			c.col_end = ink
		else:
			c.n = 3
			c.head_r = 0.1 * k
			c.tail_w = 0.13 * k
			c.tail_len = 1.9
			c.col_head = ink2
			c.col_tail = ink
			c.col_end = Color(1.0, 0.5, 0.12)
		c._build(crowned, k)
		if crowned:
			c.crown_node.scale = Vector3.ONE * k * (0.95 if stage else 1.35)   # (at 0.75 "a tiny crown")
		return c

	func _build(crowned: bool, k: float) -> void:
		var core := SphereMesh.new()
		core.radius = head_r
		core.height = head_r * 2.0
		core.radial_segments = 10
		core.rings = 5
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.albedo_color = col_head
		var glow := SphereMesh.new()
		glow.radius = head_r * 1.9
		glow.height = head_r * 3.8
		glow.radial_segments = 10
		glow.rings = 5
		var gm := StandardMaterial3D.new()
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.albedo_color = Color(col_tail.lerp(Color.WHITE, 0.25), 0.4)
		gm.cull_mode = BaseMaterial3D.CULL_FRONT
		for i in n:
			var h := Node3D.new()
			add_child(h)
			if not crowned:   # (the crown is the Crowned Comet's head: a ball of light behind it made "a yellow egg wearing a crown")
				PrizePiece._mi(h, core, cm)
				PrizePiece._mi(h, glow, gm)
			heads.append(h)
		if crowned:
			crown_node = PrizePiece.star_crown(k * 0.75)
			add_child(crown_node)
		var tail := MeshInstance3D.new()
		tail.mesh = _im
		var tm := StandardMaterial3D.new()
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.vertex_color_use_as_albedo = true
		tm.cull_mode = BaseMaterial3D.CULL_DISABLED
		tm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		tail.material_override = tm
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tail.extra_cull_margin = radius + 2.0
		add_child(tail)

	func _at(a: float) -> Vector3:
		if loop:
			return centre + (_ax * cos(a) + _ay * sin(a)) * radius
		# a ring tipped so the comets ride high behind the hero and low past the front
		return Vector3(cos(a) * radius, height + tilt * sin(a) * -1.0, sin(a) * radius)

	func _process(delta: float) -> void:
		_t += delta
		var cam := get_viewport().get_camera_3d()
		var eye := to_local(cam.global_position) if cam else Vector3(0, 5, 5)
		if loop:
			var d := (eye - centre).normalized()
			_ax = Vector3.UP.cross(d).normalized()
			_ay = d.cross(_ax).normalized()
		_im.clear_surfaces()
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 14
		for i in n:
			var a := _t * speed + TAU * i / n
			var p := _at(a)
			heads[i].position = p
			if i == 0 and crown_node != null:
				crown_node.position = p
				# upright to the camera, leaning a little into its flight
				var fwd := (eye - p).normalized()
				var up := _ay if loop else Vector3.UP
				var rt := up.cross(fwd).normalized()
				crown_node.basis = Basis(rt, fwd.cross(rt), fwd).scaled(crown_node.scale)
			var prev_l := Vector3.ZERO
			var prev_r := Vector3.ZERO
			var prev_c := Color()
			for j in steps + 1:
				var u := float(j) / steps
				var q := _at(a - u * tail_len)
				var tg := (_at(a - u * tail_len + 0.01) - q).normalized()
				var side := tg.cross(eye - q).normalized()
				var w := tail_w * (1.0 - u) * (1.0 + 0.15 * sin(_t * 9.0 + u * 7.0 + i))
				var l := q + side * w
				var r := q - side * w
				var col := col_tail.lerp(col_end, u)
				col.a = minf(1.0, (1.0 - u) * 1.25)
				if j > 0:
					_im.surface_set_color(prev_c)
					_im.surface_add_vertex(prev_l)
					_im.surface_add_vertex(prev_r)
					_im.surface_set_color(col)
					_im.surface_add_vertex(l)
					_im.surface_set_color(prev_c)
					_im.surface_add_vertex(prev_r)
					_im.surface_set_color(col)
					_im.surface_add_vertex(r)
					_im.surface_add_vertex(l)
				prev_l = l
				prev_r = r
				prev_c = col
		_im.surface_end()
