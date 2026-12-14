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
	return aura.get("sigil", false) or str(aura.get("motif", "")) in ["mane", "lightning", "orrery", "blades", "gaol"]


## A piece's life: its own slow turn, a bob, wings that beat, and (for the wings) the hero's
## facing. In a run the aura's node is held still against the hero's turning (Hero:
## _aura_fx.rotation.y), so a piece that must sit behind the hero reads the facing itself.
class Piece extends Node3D:
	var spin := 0.0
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
