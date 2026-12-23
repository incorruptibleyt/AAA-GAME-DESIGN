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
		return crown(k, stage)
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
		"grimoire":
			return grimoire(k, stage)
		"paper_dragon":
			return LanternLooks.paper_dragon(k, stage)
		"jade_dragon":
			return LanternLooks.jade_dragon(k, stage)
	match str(aura.get("motif", "")):
		"mane":
			return lion_mane(k, stage)
		"lightning":
			return storm_stones(aura.get("ink", Color(0.3, 0.95, 1.0)), k, stage)
		"orrery":
			return armillary(k, stage)
		"blades":
			return shadow_wings(k, stage)
		"gaol":
			return key_ring(k, stage)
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
	var host_up := 2   # (face: how far up the hero is; the aura's root is in between)
	var flap := 0.0
	var wings: Array[Node3D] = []
	var tumble: Array[Node3D] = []
	var pulse := 0.0   # (re-score 2 fix 4: a dash's beat, 1 and dying away: react_in)
	var lift := 0.0   # (re-score 2 fix 4: a slow rise and fall about its own x, the Crypt King's cape)
	var pages: Array[Node3D] = []   # (re-score 2 fix 5: the Grimoire's turning pages)
	var jingle: Array[Node3D] = []   # (re-score 4: the Gaoler's keys, swinging out on a dash or a kill)
	var ripple: Array = []   # (re-score 4: [lock, its rest transform, phase]: the Lionheart's mane in the wind)
	var zap_col := Color(0, 0, 0, 0)   # (re-score 4: Worldbreaker's boulders throw bolts down to the floor)
	var _zt := 1.0
	var _jz: Array[float] = []
	var runes: Array = []   # [glow, phase]: lights rising off its pages
	var _pg := 0.0
	var _t := 0.0
	var _y := 0.0

	func _ready() -> void:
		_y = position.y
		_t = randf() * 10.0

	## One boulder strikes the floor below it (only where the game draws its effects: the shop
	## pedestal's and the IN A FIGHT window's worlds are their own).
	func _zap() -> void:
		var w := Game.world
		if w == null or not is_instance_valid(w) or w.get_world_3d() != get_world_3d() or not is_visible_in_tree():
			return
		var r := tumble[randi() % tumble.size()]
		var from := r.global_position
		var to := Vector3(from.x + randf_range(-0.5, 0.5), 0.04, from.z + randf_range(-0.5, 0.5))
		Fx.zap(from, to, Color(0.92, 1.0, 1.0), Color(zap_col, 0.9))

	func _process(delta: float) -> void:
		_t += delta
		if bob != 0.0:
			position.y = _y + bob * sin(_t * bob_speed)
		if face:
			var host: Node = self
			for i in host_up:
				host = host.get_parent() if host != null else null
			host = host as Node3D
			if host != null:
				global_rotation = Vector3(0.0, host.global_rotation.y, 0.0)
		elif spin != 0.0:
			rotation.y += spin * delta
		if sway != 0.0:
			rotation.z = sway * sin(_t * 1.3)
		if pulse > 0.0:
			pulse = maxf(0.0, pulse - delta * 2.2)
		if lift != 0.0:
			rotation.x = lift * (0.5 + 0.5 * sin(_t * 1.7)) + 0.7 * sin(PI * pulse) * pulse
		for i in wings.size():
			var w := wings[i]
			var beat := flap * (0.5 + 0.5 * sin(_t * 2.4)) + 0.55 * sin(PI * pulse) * pulse
			w.rotation.z = (1.0 if i == 0 else -1.0) * beat
		if not pages.is_empty():
			_pg += delta * (0.32 + 2.6 * pulse)
			for i in pages.size():
				var e := smoothstep(0.0, 1.0, clampf(fposmod(_pg + float(i) / pages.size(), 1.0) * 1.6 - 0.3, 0.0, 1.0))
				pages[i].rotation.y = lerpf(0.3, -PI - 0.3, e)   # (over the front, toward us: right to left)
		for r in runes:
			var q := fposmod(_t * 0.42 + float(r[1]), 1.0)
			var n := r[0] as Node3D
			n.position = Vector3(0.3 * sin(float(r[1]) * 9.0 + _t * 0.8) * (0.4 + q), 0.05 + 0.75 * q, 0.12 + 0.1 * q)
			n.scale = Vector3.ONE * maxf(0.13 * sin(PI * q), 0.001)
		if not jingle.is_empty():
			if _jz.is_empty():
				for j in jingle:
					_jz.append(j.rotation.z)
			for i in jingle.size():
				jingle[i].rotation.z = _jz[i] + (0.08 + 0.5 * pulse) * sin(_t * (2.2 + 9.0 * pulse) + i * 1.7)
		if zap_col.a > 0.0 and not tumble.is_empty():
			_zt -= delta * (1.0 + 3.0 * pulse)
			if _zt <= 0.0:
				_zt = randf_range(1.1, 2.0)
				_zap()
		for r in ripple:
			var lk := r[0] as Node3D
			var rest: Transform3D = r[1]
			var side := rest.basis.x.normalized()
			var foot := rest.origin - rest.basis.y * 0.45   # (it bends at its root)
			var bend := Basis(side, (0.13 + 0.35 * pulse) * sin(_t * (3.1 + 6.0 * pulse) - float(r[2])))
			lk.transform = Transform3D(bend * rest.basis, foot + bend * (rest.origin - foot))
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
## Re-score 2 fix 4 (all 8 critics: "a flat paper ring of orange triangles, a sunburst or a
## jester's ruff, Sunguard again"; "dark amber-brown fur with pale gold tips", "a thick furry
## ruff with volume", "streams back on a dash"): a shaggy mane of fur locks, each a soft tapered
## tuft drooping at its tip, dark brown at the root and pale gold at the tip, three layers deep,
## thickest behind and at the sides and open at the face, swept back the way the hero faces.
## On a dash it flares out (mane_flare).
static var _tuft: ArrayMesh
static var _fur_tex: ImageTexture
static var _glow_tex: ImageTexture
static var _chip_mesh: Mesh
static var _chip_mat: Material

static func _tuft_mesh() -> ArrayMesh:
	if _tuft != null:
		return _tuft
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 9
	sp.rings = 7
	var a := sp.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cols := PackedColorArray()
	cols.resize(v.size())
	var root := Color(0.2, 0.065, 0.015)   # (re-score 4: "straw, hay"; deep umber roots, gold tips)
	var mid := Color(0.72, 0.32, 0.05)   # (re-score 5: "darker", it glared gold over the hero)
	var tip := Color(0.97, 0.72, 0.25)
	for i in v.size():
		var p := v[i]
		var along := clampf(p.y + 0.5, 0.0, 1.0)   # (0 at the root, 1 at the tip)
		var w := lerpf(1.0, 0.28, smoothstep(0.25, 1.0, along))   # (tapering to a soft point)
		p.x *= w
		p.z *= w
		p.z += 0.22 * along * along   # (drooping at the tip)
		v[i] = p
		var c := root.lerp(mid, smoothstep(0.05, 0.55, along))
		cols[i] = c.lerp(tip, smoothstep(0.55, 0.95, along))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_NORMAL] = null
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_normals()
	_tuft = st.commit()
	return _tuft


## Strands: a few light and dark stripes running along each lock.
static func _fur() -> ImageTexture:
	if _fur_tex != null:
		return _fur_tex
	var img := Image.create(32, 4, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for x in 32:
		var b := 0.72 + 0.28 * rng.randf()
		for y in 4:
			img.set_pixel(x, y, Color(b, b, b))
	_fur_tex = ImageTexture.create_from_image(img)
	return _fur_tex


## Along a lock (its sphere's v: 0 at the tip, 1 at the root): bright at the tip, dark from the middle.
static func _tip_glow() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var img := Image.create(2, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		var b := 1.0 - smoothstep(0.0, 0.32, y / 31.0)
		for x in 2:
			img.set_pixel(x, y, Color(b, b, b))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex


static func _fur_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _fur()
	m.uv1_scale = Vector3(3.0, 1.0, 1.0)
	m.roughness = 0.85
	m.rim_enabled = true
	m.rim = 0.5
	m.rim_tint = 0.6
	m.emission_enabled = true
	m.emission = Color(1.0, 0.56, 0.1)
	m.emission_energy_multiplier = 0.38
	m.emission_texture = _tip_glow()   # (re-score 4: "rim-lit gold"; the tips burn, the roots stay dark)
	var r := StandardMaterial3D.new()
	r.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r.albedo_color = Color(0.16, 0.06, 0.01)
	r.cull_mode = BaseMaterial3D.CULL_FRONT
	r.grow = true
	r.grow_amount = 0.014
	m.next_pass = r
	return m


## One lock: its root at `base`, lying along `out`, `length` long and `width` thick.
static func _lock(parent: Node3D, mat: Material, base: Vector3, out: Vector3, length: float, width: float) -> MeshInstance3D:
	var y := out.normalized()
	var down := Vector3.DOWN - y * Vector3.DOWN.dot(y)   # (its droop side: down, square to it)
	down = down.normalized() if down.length() > 0.01 else Vector3.BACK
	var side := y.cross(down)
	var mi := _mi(parent, _tuft_mesh(), mat)
	mi.transform = Transform3D(Basis(side * width, y * length, down * width), base + y * length * 0.45)
	return mi


static func lion_mane(k: float, stage := false) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeMane"
	root.position.y = HEAD_Y - 0.06
	root.face = true   # (swept back the way the hero faces: it is open at the face)
	var body := Node3D.new()
	body.scale = Vector3.ONE * k * (0.92 if stage else 0.8)   # (re-score 5: "smaller, a collar, not a lampshade")
	root.add_child(body)
	var fur := _fur_mat()
	var swell := Node3D.new()   # (mane_flare scales this on a dash)
	swell.name = "Swell"
	body.add_child(swell)
	# [count, ring radius, height, length, width, lean up, lean back, open at the face (rad)]
	var layers := [[12, 0.25, 0.18, 0.34, 0.19, 0.55, 0.25, 1.1],
			[16, 0.3, 0.02, 0.46, 0.22, 0.15, 0.45, 0.9],
			[11, 0.27, -0.16, 0.48, 0.23, -0.3, 0.8, 2.0]]   # (the lowest only behind: over the chest it hid the hero)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	if stage:
		# (the pedestal looks at the face: a mane swept back hides behind the helmet there,
		# so on the pedestal the locks fan out round the face, a sunburst behind the head,
		# short over the top (the window ends above it), long at the cheeks and shoulders)
		# [count, ring radius, behind, length, width, reach from the top (rad)]
		var rings := [[13, 0.3, 0.1, 0.3, 0.2, 2.25], [16, 0.37, 0.2, 0.42, 0.23, 2.6]]
		for R in rings:
			var n: int = R[0]
			var reach := float(R[5])
			for i in n:
				var th := lerpf(-reach, reach, (i + 0.5) / n) + rng.randf_range(-0.06, 0.06)
				var d := Vector3(sin(th), cos(th), 0.0)
				var side := smoothstep(0.4, 1.6, absf(th))   # (0 at the top, 1 at the cheeks)
				var out := (d + Vector3(0, -0.45 * side, 0.3 + 0.2 * rings.find(R))).normalized()   # (the side locks hang: straight out all round it was a sun)
				var ln := float(R[3]) * (0.55 + 0.7 * side) * rng.randf_range(0.9, 1.1)
				var lk := _lock(swell, fur, d * float(R[1]) + Vector3(0, -0.04, float(R[2])), out, ln, float(R[4]) * rng.randf_range(0.9, 1.1))
				root.ripple.append([lk, lk.transform, th * 2.0])
		return root
	for L in layers:
		var n: int = L[0]
		for i in n:
			var a := TAU * (i + 0.5 * (layers.find(L) % 2)) / n + rng.randf_range(-0.12, 0.12)
			var d := Vector3(sin(a), 0.0, cos(a))   # (a = 0: straight behind, +z)
			var from_face := absf(wrapf(a - PI, -PI, PI))   # (0 at the face)
			if from_face < float(L[7]) * 0.5:
				continue
			var full := smoothstep(float(L[7]) * 0.5, float(L[7]) * 0.5 + 0.9, from_face)   # (short round the face, long behind)
			var out := (d + Vector3.UP * float(L[5]) + Vector3(0, 0, 1) * float(L[6])).normalized()
			var ln := float(L[3]) * (0.65 + 0.35 * full) * rng.randf_range(0.88, 1.12)
			var lk := _lock(swell, fur, d * float(L[1]) + Vector3(0, float(L[2]), 0), out, ln, float(L[4]) * rng.randf_range(0.9, 1.1))
			root.ripple.append([lk, lk.transform, a * 2.0 + layers.find(L) * 0.8])   # (the wind runs round it)
	return root


## (re-score 4, all 8 critics: "a gold lion-head spirit roars out on a kill and the special")
## A gold lion's head, mouth open, bursts up out of the hero over its head and fades.
static func lion_roar(at: Vector3, big := false) -> void:
	var world := Game.world
	if world == null:
		return
	var tex := load("res://art/ui/charms/lion_roar.png") as Texture2D
	if tex == null:
		return
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true   # (over the walls, never under them)
	sp.render_priority = 6
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.pixel_size = 0.0058 * (1.25 if big else 1.0)
	world.add_child(sp)
	var up := Vector3(0.0, 0.616, -0.788)   # (up the fight camera's screen: over the head, never on it)
	var from := at + Vector3(0.0, 1.2, 0.0) + up * 1.6
	sp.global_position = from
	sp.scale = Vector3.ONE * 0.35
	sp.modulate = Color(1, 1, 1, 0.0)
	var tw := sp.create_tween()
	tw.set_parallel(true)
	tw.tween_property(sp, "modulate:a", 1.0, 0.08)
	tw.tween_property(sp, "scale", Vector3.ONE * (1.2 if big else 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sp, "global_position", from + up * (0.7 if big else 0.45), 0.75).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(sp, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(sp.queue_free)


## (re-score 2 fix 4) The mane flares out on a dash and settles again.
static func mane_flare(aura_fx: Node) -> void:
	var m := aura_fx.get_node_or_null("PrizeMane") if aura_fx != null else null
	if m == null:
		return
	var sw := m.find_child("Swell", true, false) as Node3D
	if sw == null:
		return
	var tw := sw.create_tween()
	tw.tween_property(sw, "scale", Vector3(1.22, 1.08, 1.3), 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(sw, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Worldbreaker: three storm boulders circling at the hip, slate dark with veins of the
## aura's lightning glowing in them, each tumbling slowly (the lightning that leaps to the
## floor, Fx "lightning", still runs between them).
static func storm_stones(glow: Color, k: float, stage := false) -> Node3D:
	# (re-score 4, the 8 critics: "dark rocks and bones read as debris on the floor, and a cyan
	# veil of lightning sits over the body"; "three big lighter sandstone boulders with glowing
	# seams, lightning off the rocks, never the body; the ground cracks where it kills"):
	# bigger boulders of pale sandstone, broken by seams of the aura's light, riding higher
	# round the hero, and every second or two one of them throws a bolt down to the floor
	var root := Piece.new()
	root.name = "PrizeStones"
	root.position.y = 0.95
	root.spin = 0.8
	root.bob = 0.08
	root.zap_col = glow
	var sh := Shader.new()
	sh.code = STONE
	var rock := SphereMesh.new()
	rock.radius = 0.3
	rock.height = 0.6
	rock.radial_segments = 6   # (chunky facets: round and smooth they read as black bombs)
	rock.rings = 3   # (sharper: rounder ones read as eggs)
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("seed", float(i) * 2.3)
		var rim := StandardMaterial3D.new()
		rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rim.albedo_color = Color(0.05, 0.04, 0.05)
		rim.cull_mode = BaseMaterial3D.CULL_FRONT
		rim.grow = true
		rim.grow_amount = 0.02
		m.next_pass = rim
		var a := TAU * i / 3.0
		var holder := Node3D.new()
		holder.position = Vector3(cos(a), 0.14 * sin(a * 2.0), sin(a)) * (1.3 if stage else 1.2) * k
		root.add_child(holder)
		var r := _mi(holder, rock, m)
		r.scale = Vector3(1.3, 0.85, 1.1) * (1.0 + 0.14 * (i % 2)) * k * (0.68 if stage else 1.0)   # (on the pedestal, up close, smaller: big ones hid the hero)
		root.tumble.append(r)
	return root


## (re-score 4) Worldbreaker's kill: the floor cracks in its light where the foe fell, and
## chips of sandstone fly up out of it. `slam` (re-score 5, the critics: "the kill slams a rock
## into the floor"): first a boulder of its own drops out of the air onto the foe, veins
## blazing, and the floor cracks where it lands; then it sinks into the cracks.
static func rock_chips(at: Vector3, glow: Color, big := false, slam := false) -> void:
	var world := Game.world
	if world == null:
		return
	if slam:
		_drop_rock(world, at, glow)
		return
	Fx.floor_cracks(at, glow, 2.2 if big else 1.25, 1.3 if big else 0.9)
	if _chip_mesh == null:
		var c := SphereMesh.new()
		c.radius = 0.1
		c.height = 0.17
		c.radial_segments = 5
		c.rings = 2
		_chip_mesh = c
		_chip_mat = _mat(Color(0.42, 0.39, 0.38), 0.05, 0.0, 0.9, Color(0.06, 0.05, 0.05), 0.012)
	for i in (10 if big else 6):
		var mi := MeshInstance3D.new()
		mi.mesh = _chip_mesh
		mi.material_override = _chip_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / (10.0 if big else 6.0) + randf_range(-0.3, 0.3))
		var from := Vector3(at.x, 0.15, at.z) + d * 0.2
		mi.global_position = from
		mi.scale = Vector3.ONE * randf_range(0.7, 1.3) * (1.3 if big else 1.0)
		mi.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
		var reach := randf_range(0.7, 1.2) * (1.5 if big else 1.0)
		var up := randf_range(0.7, 1.2)
		var life := 0.55
		var fly := func(t: float) -> void:
			if is_instance_valid(mi):
				mi.global_position = from + d * reach * t + Vector3.UP * up * 4.0 * t * (1.0 - t)   # (an arc up and out)
				mi.rotation.x += 0.25
		var tw := mi.create_tween().set_parallel()
		tw.tween_method(fly, 0.0, 1.0, life)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.2).set_delay(life - 0.2)
		tw.chain().tween_callback(mi.queue_free)


static var _stone_sh: Shader

static func _drop_rock(world: Node, at: Vector3, glow: Color) -> void:
	if _stone_sh == null:
		_stone_sh = Shader.new()
		_stone_sh.code = STONE
	var m := ShaderMaterial.new()
	m.shader = _stone_sh
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("seed", randf() * 9.0)
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.albedo_color = Color(0.05, 0.04, 0.05)
	rim.cull_mode = BaseMaterial3D.CULL_FRONT
	rim.grow = true
	rim.grow_amount = 0.02
	m.next_pass = rim
	var rock := SphereMesh.new()
	rock.radius = 0.3
	rock.height = 0.6
	rock.radial_segments = 6
	rock.rings = 3
	var mi := MeshInstance3D.new()
	mi.mesh = rock
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	var ground := Vector3(at.x, 0.22, at.z)
	mi.global_position = ground + Vector3(0.0, 3.2, 0.0)
	mi.scale = Vector3(1.5, 1.1, 1.3)
	mi.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", ground, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: rock_chips(at, glow))
	tw.tween_property(mi, "scale", Vector3(1.8, 0.8, 1.55), 0.06)   # (it lands: a squash)
	tw.tween_property(mi, "scale", Vector3(1.5, 1.1, 1.3), 0.08)
	tw.tween_interval(0.25)
	tw.set_parallel(true)
	tw.chain().tween_property(mi, "global_position", ground - Vector3(0.0, 0.6, 0.0), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.2, 0.35).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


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
	float crack = 1.0 - smoothstep(0.09, 0.33, v);
	float pulse = 0.7 + 0.3 * sin(TIME * 3.0 + seed * 1.7);
	// (re-score 4: pale sandstone in bands, "lighter rocks, not debris"; slate read as rubble)
	float band = 0.5 + 0.5 * sin(op.y * 2.2 + 0.6 * sin(op.x * 0.9 + seed));
	// (re-score 5: the pale ones read as "bread loaves": dark basalt, its veins burning brighter)
	vec3 sand = mix(vec3(0.25, 0.23, 0.25), vec3(0.44, 0.4, 0.38), band);
	ALBEDO = mix(sand, glow.rgb * 0.5, crack);
	EMISSION = glow.rgb * crack * 4.2 * pulse + sand * 0.1;
	ROUGHNESS = 0.92;
}
"""


## Starsage: a gold armillary sphere turning round the Mage's hat, three thin gold rings at
## different tilts, a small bright star over the hat's tip, two midnight-blue planets riding them.
## Re-score 2 fix 4 (all 8 critics: "from the fight camera a gold circle with a slash, a 'no
## entry' sign stamped on the hat"; "lift it above and behind the head, tilt it toward the
## camera, 1.5x, rings spinning at different speeds round a glowing core star, planets in three
## colours riding them"): three thicker rings, each held tipped 40 degrees from the camera's
## line and spun in its own plane (none is ever seen edge-on, so none is a slash), gold beads
## on them to show the turning, a red, a teal and a violet planet riding one each, and a bright
## star at the heart. In a fight it floats behind and over the hat.
static func armillary(k: float, stage := true) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeArmillary"
	root.bob = 0.05
	var cam: Vector3
	var sz: float
	if stage:
		root.position.y = 1.98   # (round the Mage's tall hat: over it, the Style window's top cut it off)
		cam = Vector3(0.0, 0.3, -1.0).normalized()   # (the pedestal camera, in front)
		sz = k
	else:
		root.position = Vector3(0.0, 2.62, -0.72)
		cam = Vector3(0.0, 0.788, 0.616)   # (the fight camera, 52 degrees up)
		sz = k * 1.3
	var right := Vector3.RIGHT
	var up := cam.cross(right).normalized()
	var gold := _mat(Color(1.0, 0.8, 0.32), 0.5, 0.8, 0.3, Color(0.2, 0.1, 0.02), 0.016)
	var bead_m := _mat(Color(1.0, 0.92, 0.6), 0.7, 0.6, 0.3, Color(0.2, 0.1, 0.02), 0.01)
	var hues := [Color(1.0, 0.42, 0.22), Color(0.2, 0.88, 0.78), Color(0.62, 0.45, 1.0)]
	var ring := TorusMesh.new()
	ring.inner_radius = 0.43
	ring.outer_radius = 0.5
	ring.rings = 40
	ring.ring_segments = 8
	var bead := SphereMesh.new()
	bead.radius = 0.04
	bead.height = 0.08
	bead.radial_segments = 8
	bead.rings = 4
	var planet := SphereMesh.new()
	planet.radius = 0.085
	planet.height = 0.17
	var speeds := [0.9, -0.6, 0.42]
	for i in 3:
		var phi := PI * 0.5 + TAU * i / 3.0
		var n := (cam * cos(deg_to_rad(40.0)) + (right * cos(phi) + up * sin(phi)) * sin(deg_to_rad(40.0))).normalized()
		var x := n.cross(cam).normalized()
		var z := x.cross(n).normalized()
		var holder := Node3D.new()
		holder.basis = Basis(x, n, z).scaled(Vector3.ONE * sz * (1.0 - 0.1 * i))
		root.add_child(holder)
		var turn := Piece.new()
		turn.spin = speeds[i]
		holder.add_child(turn)
		_mi(turn, ring, gold)
		for b in 6:
			var a := TAU * b / 6.0
			_mi(turn, bead, bead_m, Vector3(cos(a), 0.0, sin(a)) * 0.465)
		var pm := _mat(hues[i], 0.75, 0.1, 0.4, Color(0.04, 0.03, 0.08), 0.014)
		var at := TAU * (0.5 / 6.0 + i * 0.27)
		_mi(turn, planet, pm, Vector3(cos(at), 0.0, sin(at)) * 0.465)
		# (two fading ghosts of it, just behind on its ring)
		for g in 2:
			var gm := StandardMaterial3D.new()
			gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.albedo_color = Color(hues[i], 0.45 - 0.18 * g)
			var ga := at - signf(speeds[i]) * (0.16 + 0.15 * g)
			var gi := _mi(turn, planet, gm, Vector3(cos(ga), 0.0, sin(ga)) * 0.465)
			gi.scale = Vector3.ONE * (0.75 - 0.18 * g)
	var star := StandardMaterial3D.new()
	star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.albedo_color = Color(1.0, 0.95, 0.72)
	var core := SphereMesh.new()
	core.radius = 0.1
	core.height = 0.2
	_mi(root, core, star).scale = Vector3.ONE * sz
	var halo := MeshInstance3D.new()
	halo.mesh = AuraThings._soft_quad()
	halo.material_override = AuraThings._soft_mat(Color(1.0, 0.86, 0.45, 0.7))
	halo.scale = Vector3.ONE * 0.62 * sz
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	return root


## Nightlord: shadow wings behind the Rogue's shoulders, five dagger feathers each, near-black
## violet with a silver edge (a dark piece reads by its light rim on a dark floor), beating
## slowly. They turn with the hero.
## Re-score 2 fix 4 (all 8 critics: "flat striped combs, rakes, broken blinds from above", "a
## feather skirt at the waist", "thin line art in the shop"; "big solid shapes from the
## shoulders, raised toward the camera, black-indigo with a bright violet edge, a slow flap,
## a beat on the dash"): each wing is now one solid raven's wing, its trailing edge cut into
## long feathers, deep indigo with a lighter band of coverts and a bright violet edge. In a
## fight they are spread behind the hero square to the camera whichever way the hero faces
## (side on, they were a line); on the pedestal they rise from the shoulders.
static func _wing_outline() -> PackedVector2Array:
	# x out from the shoulder, y up; the leading edge, the tip, then feather tips back in
	var pts := PackedVector2Array([Vector2(0.0, 0.04), Vector2(0.22, 0.3), Vector2(0.5, 0.46), Vector2(0.82, 0.5), Vector2(1.12, 0.42), Vector2(1.32, 0.3)])
	var tips := [Vector2(1.26, 0.12), Vector2(1.12, -0.06), Vector2(0.95, -0.22), Vector2(0.76, -0.34), Vector2(0.56, -0.4), Vector2(0.36, -0.38), Vector2(0.18, -0.28)]
	var prev := pts[pts.size() - 1]
	for t: Vector2 in tips:
		var mid := (prev + t) * 0.5
		pts.append(mid.lerp(Vector2(0.1, 0.12), 0.16))   # (the notch between two feathers)
		pts.append(t)
		prev = t
	pts.append(Vector2(0.04, -0.12))
	return pts


static func _flat_mesh(poly: PackedVector2Array, z := 0.0) -> ArrayMesh:
	var idx := Geometry2D.triangulate_polygon(poly)
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	for p in poly:
		v.append(Vector3(p.x, p.y, z))
		nrm.append(Vector3(0, 0, 1))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nrm
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _flat_mat(col: Color, glow: float, lit := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	if not lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m


static func shadow_wings(k: float, stage := true) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeWings"
	root.flap = 0.12
	var frame := Node3D.new()
	root.add_child(frame)
	if stage:
		root.position.y = 1.32
		root.face = true
		frame.position = Vector3(0.0, 0.0, 0.2)
		frame.rotation = Vector3(deg_to_rad(-12.0), PI, 0.0)   # (their faces to the pedestal camera, tops leaning back a little)
	else:
		# (behind the hero, up the screen, at the shoulders, square to the 52 degree camera)
		root.position = Vector3(0.0, 1.75, -0.35)
		frame.rotation.x = deg_to_rad(-52.0)
	var outline := _wing_outline()
	var body := _flat_mesh(outline)
	var rim_poly: PackedVector2Array = Geometry2D.offset_polygon(outline, 0.045, Geometry2D.JOIN_ROUND)[0]
	var rim := _flat_mesh(rim_poly, -0.012)
	# (coverts: a lighter band along the leading edge, the shoulder of the wing)
	var cov := PackedVector2Array([Vector2(0.04, 0.02), Vector2(0.22, 0.27), Vector2(0.5, 0.42), Vector2(0.82, 0.46), Vector2(1.1, 0.38),
			Vector2(0.9, 0.2), Vector2(0.6, 0.08), Vector2(0.3, -0.04), Vector2(0.08, -0.06)])
	var covm := _flat_mesh(cov, 0.008)
	# (flat colours, unlit: lit, the mirrored left wing caught the light and the right one did not)
	var ink := _flat_mat(Color(0.1, 0.06, 0.2), 0.0, false)
	var band := _flat_mat(Color(0.27, 0.18, 0.48), 0.0, false)
	var edge := _flat_mat(Color(0.76, 0.55, 1.0), 0.0, false)
	var sc := k * (1.0 if stage else 1.02)
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(0.1 * side, 0.0, 0.0)
		wing.scale = Vector3(side, 1.0, 1.0) * sc
		frame.add_child(wing)
		root.wings.append(wing)
		_mi(wing, rim, edge)
		_mi(wing, body, ink)
		_mi(wing, covm, band)
	return root


## Gaoler: the keys of a whole gaol, six gold keys on a bronze ring standing behind the
## Warden's head like a halo and slowly turning. (Dec 14: lying flat over the head it read
## from the fight camera as a dark hoop and a few gold specks.)
## Re-score 2 fix 4 (all 8 critics: "a ship's wheel, a clock, a gear, a dreamcatcher round the
## face", "Turnkey's keys again", "gold confetti and barcodes on the floor"; "a huge dark-iron
## key ring on the back, three big keys, a skull lock; cell bars slam down on the special"):
## the gaol's own iron ring, thick and riveted, slung over the Warden's shoulder behind them,
## a skull padlock hanging from it and three great gold keys swinging; on the special iron
## cell bars slam up out of the floor round them (cage_slam). In a fight it is turned square to
## the camera; on the pedestal it rides the back.
static func key_ring(k: float, stage := true) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeKeys"
	var frame := Node3D.new()
	root.add_child(frame)
	# (re-score 4, the weakest top prize, 3.6: "a thin dark hoop with tiny keys, dark on dark,
	# invisible at phone size; the same idea as Turnkey; black arcs cross the head". "Make the
	# ring big and gold, keys round it; hang it behind; slam cell bars round the kill": the
	# ring is gold now and half again as big, standing behind and above the head (its lowest
	# edge clear of the head on the screen) with five great keys fanned out round it like a
	# crown of keys; the iron is only its studs and the skull lock at its top)
	if stage:
		root.position.y = 1.4
		root.face = true
		frame.position = Vector3(0.34, 0.3, 0.3)   # (up beside the head: square behind it, the hair hid it)
		frame.rotation.z = deg_to_rad(-14.0)
	else:
		root.position = Vector3(0.0, 2.0, -0.95)
		frame.rotation.x = deg_to_rad(-52.0)   # (square to the fight camera)
	frame.scale = Vector3.ONE * k * (0.85 if stage else 0.82)   # (1.45 was a ship's wheel over half the room; re-score 5, at 1.1: "a quarter smaller, thicker keys")
	var iron := _mat(Color(0.26, 0.25, 0.27), 0.12, 0.85, 0.45, Color(0.02, 0.02, 0.03), 0.02)
	var bronze := _mat(Color(0.78, 0.55, 0.28), 0.3, 0.8, 0.35, Color(0.12, 0.06, 0.02), 0.01)
	var gold := _mat(Color(1.0, 0.8, 0.32), 0.55, 0.7, 0.35, Color(0.2, 0.09, 0.0), 0.026)
	var bone := _mat(Color(0.93, 0.9, 0.8), 0.25, 0.0, 0.6, Color(0.1, 0.08, 0.05), 0.012)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.04, 0.03, 0.03)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.34
	hoop.outer_radius = 0.47
	hoop.rings = 36
	hoop.ring_segments = 8
	_mi(frame, hoop, gold).rotation.x = PI * 0.5   # (lying in the frame's own plane, square to the camera)
	var rivet := SphereMesh.new()
	rivet.radius = 0.035
	rivet.height = 0.07
	rivet.radial_segments = 6
	rivet.rings = 3
	for i in 10:
		var a := TAU * i / 10.0
		_mi(frame, rivet, iron if not stage else bronze, Vector3(cos(a) * 0.405, sin(a) * 0.405, 0.055))
	# the skull padlock at the bottom
	var lock := Node3D.new()   # (off to one side, low: under the ring it hung on the head)
	lock.position = Vector3(cos(deg_to_rad(300.0)), sin(deg_to_rad(300.0)), 0.0) * 0.5 + Vector3(0, -0.06, 0.03)
	if not stage:
		lock.position = Vector3(0.0, 0.47, 0.06)   # (its clasp at the top: under it, the head)
	frame.add_child(lock)
	var shackle := TorusMesh.new()
	shackle.inner_radius = 0.06
	shackle.outer_radius = 0.1
	shackle.rings = 16
	shackle.ring_segments = 6
	_mi(lock, shackle, iron, Vector3(0, 0.1, 0)).rotation.x = PI * 0.5
	var body := BoxMesh.new()
	body.size = Vector3(0.3, 0.26, 0.1)
	_mi(lock, body, iron, Vector3(0, -0.06, 0))
	var skull := SphereMesh.new()
	skull.radius = 0.085
	skull.height = 0.15
	_mi(lock, skull, bone, Vector3(0, -0.04, 0.06))
	var eye := SphereMesh.new()
	eye.radius = 0.024
	eye.height = 0.04
	_mi(lock, eye, dark, Vector3(-0.032, -0.03, 0.135))
	_mi(lock, eye, dark, Vector3(0.032, -0.03, 0.135))
	var hole := BoxMesh.new()
	hole.size = Vector3(0.022, 0.05, 0.02)
	_mi(lock, hole, gold, Vector3(0, -0.15, 0.055))
	# three great keys hanging off the ring, each swinging on its own
	var bow := TorusMesh.new()
	bow.inner_radius = 0.07
	bow.outer_radius = 0.13
	bow.rings = 16
	bow.ring_segments = 6
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.035 if stage else 0.055   # (re-score 5: thin gold sticks in a fight)
	shaft.bottom_radius = shaft.top_radius
	shaft.height = 0.46
	shaft.radial_segments = 6
	var bit := BoxMesh.new()
	bit.size = Vector3(0.13, 0.09, 0.05)
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.07, 0.04, 0.05)
	var fan: Array = [348.0, 14.0, 40.0] if stage else [150.0, 115.0, 65.0, 30.0, 205.0, 335.0]
	for i in fan.size():
		var a := deg_to_rad(float(fan[i]))   # (stage: down its outer side; run: fanned out all round but the bottom, over the head)
		var hang := Piece.new()
		hang.position = Vector3(cos(a), sin(a), 0.0) * 0.4 + Vector3(0, 0, 0.07)
		hang.sway = 0.22 - 0.05 * i if stage else 0.0
		if not stage:
			hang.rotation.z = a + PI * 0.5   # (its shaft pointing out from the ring)
			hang.scale = Vector3(1.6, 1.3, 1.6)   # (re-score 5: "thicker keys" round a smaller ring)
		if not stage:
			root.jingle.append(hang)   # (they jingle on a dash and a kill: Piece.pulse)
		frame.add_child(hang)
		var b := _mi(hang, bow, gold, Vector3(0, -0.1, 0))
		b.rotation.x = PI * 0.5
		_mi(hang, shaft, gold, Vector3(0, -0.43, 0))
		_mi(hang, bit, gold, Vector3(0.05, -0.6, 0))
		_mi(hang, tooth, gold, Vector3(0.07, -0.5, 0))
	return root


## (re-score 2 fix 4) Gaoler's special: a ring of iron cell bars slams up out of the floor
## round the hero, holds, and sinks away (in Game.world, where the special landed).
## The living foes within `reach` of `at`, nearest first, at most `most` (their feet).
static func _near_foes(at: Vector3, reach: float, most: int) -> Array:
	var near: Array = []
	for a in Actor.all:
		if is_instance_valid(a) and a is Enemy and not a.dead and a.global_position.distance_to(at) < reach:
			near.append(a.global_position)
	near.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.distance_to(at) < q.distance_to(at))
	return near.slice(0, most)


static func cage_slam(at: Vector3, k := 1.0) -> void:
	var world := Game.world
	if world == null:
		return
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = Vector3(at.x, 0.0, at.z)
	var iron := _mat(Color(0.3, 0.29, 0.31), 0.15, 0.85, 0.4, Color(0.02, 0.02, 0.03), 0.02)
	var gold := _mat(Color(1.0, 0.78, 0.3), 0.6, 0.7, 0.35, Color(0.22, 0.12, 0.02), 0.012)
	var bar := CylinderMesh.new()
	bar.top_radius = 0.05
	bar.bottom_radius = 0.05
	var bh := 1.7 * clampf(0.5 + 0.5 * k, 0.6, 1.0)   # (re-score 6: a small cage's tall bars stood over the hero from the fight camera)
	bar.height = bh
	bar.radial_segments = 6
	var cap := SphereMesh.new()
	cap.radius = 0.08
	cap.height = 0.14
	var band := TorusMesh.new()
	band.inner_radius = 1.33
	band.outer_radius = 1.42
	band.rings = 48
	band.ring_segments = 6
	var cage := Node3D.new()
	root.add_child(cage)
	for i in 14:
		var a := TAU * i / 14.0
		var p := Vector3(cos(a), 0.0, sin(a)) * 1.38 * k
		_mi(cage, bar, iron, p + Vector3(0, bh * 0.5, 0))
		_mi(cage, cap, gold, p + Vector3(0, bh + 0.02, 0))
	_mi(cage, band, iron, Vector3(0, bh * 0.85, 0)).scale = Vector3.ONE * k
	cage.position.y = -1.9
	var tw := cage.create_tween()
	tw.tween_property(cage, "position:y", 0.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(cage, "position:y", -1.9, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)   # (no ring spreading on the floor: that is an enemy's warning)


## The Crypt King: a gold crown over the head, a deep band and five tall points, a green
## soulfire gem at each point's foot (the bone spikes it had read as white pegs or candles
## from the fight camera; gold with a dark rim reads as a crown).
## Re-score 2 fix 4 (all 8 critics: "$4.99 and it is a thin flat gold hoop round the helmet,
## floating under the shop's title", "close to the free Shadow King", "nothing says crypt";
## "seat a chunky 3D crown on the head, a skull at its front, green soulfire gems that drip
## flame, a royal cape, an exclusive purple-black and gold, a green ghost-flame burst on kills,
## never reuse the crown"): a heavy crown of gold and bone sat on the head and tipped to face
## you, a skull at its brow with soulfire in its eyes, green gems with little soul flames on
## them, bone finials on its points; a purple-black royal cape edged in gold from the
## shoulders (lifting on a dash); and on a kill or the special a ring of green soul flames
## bursting out (soul_burst).
static func crown(k: float, stage := true) -> Node3D:
	var top := Node3D.new()
	top.name = "PrizeCryptKing"
	var root := Piece.new()
	root.name = "PrizeCrown"
	root.bob = 0.025
	top.add_child(root)
	var front := -1.0 if stage else 1.0   # (its brow toward the camera: -z on the pedestal, +z in a fight)
	if stage:
		root.position.y = 1.8   # (sat on the head: it floated under the shop's title, cut off)
	else:
		root.position = Vector3(0.0, 2.3, -0.12)
		root.rotation.x = deg_to_rad(-28.0)   # (its brow turned up to the fight camera: tipped toward it, the camera saw into it, "a hoop")
	var body := Node3D.new()
	body.scale = Vector3.ONE * k * (0.9 if stage else 1.12)   # (0.9 on the pedestal: on a Fold its points went under the IN A FIGHT window)
	root.add_child(body)
	var gold := _mat(Color(1.0, 0.76, 0.22), 0.45, 0.85, 0.3, Color(0.16, 0.08, 0.02), 0.02)
	var bone := _mat(Color(0.94, 0.9, 0.78), 0.3, 0.0, 0.6, Color(0.12, 0.09, 0.05), 0.014)
	var gem := StandardMaterial3D.new()
	gem.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gem.albedo_color = Color(0.35, 1.0, 0.55)
	var band := CylinderMesh.new()
	band.top_radius = 0.36
	band.bottom_radius = 0.32
	band.height = 0.22
	band.radial_segments = 28
	band.cap_top = false
	band.cap_bottom = false
	var bm := gold.duplicate() as StandardMaterial3D
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.next_pass = gold.next_pass
	_mi(body, band, bm)
	var lip := TorusMesh.new()   # (a thick rolled rim at its foot)
	lip.inner_radius = 0.3
	lip.outer_radius = 0.37
	lip.rings = 32
	lip.ring_segments = 6
	_mi(body, lip, gold, Vector3(0, -0.1, 0))
	var pearl := SphereMesh.new()   # (a row of bone beads round the band)
	pearl.radius = 0.03
	pearl.height = 0.06
	pearl.radial_segments = 6
	pearl.rings = 3
	for i in 20:
		var a := TAU * i / 20.0
		_mi(body, pearl, bone, Vector3(cos(a) * 0.35, -0.02, sin(a) * 0.35))
	var point := _prism(0.26, 0.36, 0.07)
	var finial := SphereMesh.new()
	finial.radius = 0.05
	finial.height = 0.1
	var g := SphereMesh.new()
	g.radius = 0.07
	g.height = 0.12
	g.radial_segments = 8
	g.rings = 4
	for i in 5:
		var a := PI * 0.5 * front + TAU * (i + 0.5) / 5.0   # (none at the brow: the skull is there)
		var d := Vector3(cos(a), 0.0, sin(a))
		_blade(body, point, gold, d * 0.35 + Vector3(0, 0.08, 0), (Vector3.UP + d * 0.2).normalized(), d)
		_mi(body, finial, bone, d * 0.42 + Vector3(0, 0.46, 0))
		_mi(body, g, gem, d * 0.37 + Vector3(0, 0.02, 0))
		Fx.flame(body, Vector2(0.11, 0.2), d * 0.39 + Vector3(0, 0.07, 0), true, false)
	# the skull at its brow, soulfire in its eyes, a tall point behind it
	var brow := Vector3(0, 0, front)
	_blade(body, _prism(0.3, 0.46, 0.07), gold, brow * 0.35 + Vector3(0, 0.08, 0), (Vector3.UP + brow * 0.15).normalized(), brow)
	var skull := SphereMesh.new()
	skull.radius = 0.12
	skull.height = 0.22
	var sk := _mi(body, skull, bone, brow * 0.42 + Vector3(0, 0.06, 0))
	sk.scale = Vector3(1.0, 1.0, 0.75)
	var eye := SphereMesh.new()
	eye.radius = 0.032
	eye.height = 0.06
	for x in [-0.045, 0.045]:
		_mi(body, eye, gem, brow * 0.505 + Vector3(x, 0.08, 0))
	var jaw := BoxMesh.new()
	jaw.size = Vector3(0.12, 0.05, 0.06)
	_mi(body, jaw, bone, brow * 0.47 + Vector3(0, -0.04, 0))
	top.add_child(_cape(k, stage))
	return top


## The Crypt King's cape: from the shoulders down the back, wider at the hem, wrapped round a
## little, purple-black with a gold edge, rising behind on a dash. Turns with the hero.
static var _cape_mesh: ArrayMesh

static func _cape(k: float, stage: bool) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeCape"
	root.face = true
	root.host_up = 3   # (under the Crypt King's own node)
	root.position.y = 1.3 if stage else 1.5
	if _cape_mesh == null:
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.82, 1.15)
		pm.subdivide_width = 6
		pm.subdivide_depth = 8
		pm.orientation = PlaneMesh.FACE_Z
		var a := pm.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var cols := PackedColorArray()
		cols.resize(v.size())
		for i in v.size():
			var p := v[i]
			var down := clampf(0.5 - p.y / 1.15, 0.0, 1.0)   # (0 at the shoulders, 1 at the hem)
			var u := p.x / 0.41
			p.x *= 1.0 + 0.45 * down
			p.y -= 0.575
			p.z = 0.16 * (1.0 - u * u) * (1.0 - 0.5 * down) + 0.12 * down   # (round the back, out at the hem)
			v[i] = p
			var edge := minf(1.0 - absf(u), 1.0 - down)
			var c := Color(0.17, 0.06, 0.24).lerp(Color(0.07, 0.03, 0.1), down)
			cols[i] = c.lerp(Color(1.0, 0.76, 0.24), 1.0 - smoothstep(0.04, 0.1, edge))
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = cols
		a[Mesh.ARRAY_TANGENT] = null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var st := SurfaceTool.new()
		st.create_from(m, 0)
		st.generate_normals()
		_cape_mesh = st.commit()
	var hang := Piece.new()
	hang.name = "Hang"
	hang.position = Vector3(0, 0, 0.2)
	hang.lift = 0.08
	root.add_child(hang)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.55
	mat.emission_enabled = true
	mat.emission = Color(0.12, 0.04, 0.18)
	mat.emission_energy_multiplier = 0.5
	var mi := _mi(hang, _cape_mesh, mat)
	mi.scale = Vector3.ONE * k * (1.0 if stage else 1.1)
	return root


## (re-score 2 fix 4) The Crypt King's burst: green soul flames leap out round the hero and die.
static func soul_burst(at: Vector3, big := false) -> void:
	var world := Game.world
	if world == null:
		return
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = Vector3(at.x, 0.0, at.z)
	var n := 9 if big else 6
	for i in n:
		var a := TAU * (i + randf() * 0.4) / n
		var d := Vector3(cos(a), 0.0, sin(a))
		var f := Fx.flame(root, Vector2(0.42, 0.75) * (1.2 if big else 1.0), d * 0.5 + Vector3(0, 0.6, 0), true, false)
		var to := d * (1.6 if big else 1.25) + Vector3(0, 1.1, 0)
		var tw := f.create_tween()
		tw.set_parallel(true)
		tw.tween_property(f, "position", to, 0.6).set_ease(Tween.EASE_OUT)
		tw.tween_property(f, "scale", Vector3(0.02, 0.02, 1.0), 0.6).set_ease(Tween.EASE_IN).set_delay(0.12)
	var end := root.create_tween()
	end.tween_interval(0.8)
	end.tween_callback(root.queue_free)


## (re-score 2 fix 4) What the top prizes do on a dash, a kill or the special, from Hero and the
## shop's IN A FIGHT window: `host` holds the aura's nodes. True if a burst was drawn here (the
## caller then throws no prints of its own).
static func react_in(host: Node, kind: String, at := Vector3.ZERO, foe := Vector3.INF) -> bool:
	if host == null:
		return false
	for nm in ["PrizePaperDragon", "PrizeJadeDragon"]:   # (Lantern Night's: the paper one leaps ahead, the jade one rears and opens its jaws)
		var dr := host.find_child(nm, true, false)
		if dr != null:
			dr.set("pulse", 1.0)
			if kind != "dash":
				Firework.flower(foe if foe != Vector3.INF else at, Color(1.0, 0.85, 0.45) if nm == "PrizePaperDragon" else Color(0.3, 1.0, 0.65), kind != "kill")
				return true
			break
	match kind:
		"dash":
			var m := host.find_child("PrizeMane", true, false)
			if m != null:
				mane_flare(m.get_parent())
			for nm in ["PrizeWings", "Hang", "PrizeGrimoire", "PrizeKeys"]:   # (the Grimoire's pages riffle; the Gaoler's keys jingle)
				var p := host.find_child(nm, true, false) as Piece
				if p != null:
					p.pulse = 1.0
		"special":
			var rocks := host.find_child("PrizeStones", true, false) as Piece
			if rocks != null:
				rocks.pulse = 1.0
				for i in 3:
					rocks._zap()
				rock_chips(at, rocks.zap_col, true)
				return true
			var mane := host.find_child("PrizeMane", true, false)
			if mane != null:
				mane_flare(mane.get_parent())
				lion_roar(at, true)
				return true
			if host.find_child("PrizeKeys", true, false) != null:
				# (re-score 6, the critics: "the cage drops over the hero, the hero looks jailed"):
				# the special jails the foes nearest the hero instead, never the hero
				(host.find_child("PrizeKeys", true, false) as Piece).pulse = 1.0
				for f in _near_foes(at, 7.0, 3):
					cage_slam(f, 0.55)
				return true
			if host.find_child("PrizeCryptKing", true, false) != null:
				soul_burst(at, true)
				return true
		"kill":
			var stones := host.find_child("PrizeStones", true, false) as Piece
			if stones != null:
				stones.pulse = 1.0
				stones._zt = 0.0   # (a bolt now)
				rock_chips(foe if foe != Vector3.INF else at, stones.zap_col, false, true)
				return true
			var lion := host.find_child("PrizeMane", true, false)
			if lion != null:
				(lion as Piece).pulse = 1.0   # (its mane blows out)
				lion_roar(foe if foe != Vector3.INF else at)   # (re-score 5: over the foe it felled, the hero clear)
				return true
			if host.find_child("PrizeCryptKing", true, false) != null:
				soul_burst(at, false)
				return true
			# (re-score 4: "slam cell bars round the kill") the Gaoler jails the foe it killed:
			# a small cage of gold-capped bars slams down round it (round the hero only on the
			# special), and its keys jingle
			var keys := host.find_child("PrizeKeys", true, false) as Piece
			if keys != null:
				keys.pulse = 1.0
				if foe != Vector3.INF:
					# (re-score 6: a foe felled close by got a cage whose bars stood round the
					# hero too: smaller the closer it fell)
					var near := Vector2(foe.x - at.x, foe.z - at.z).length()
					cage_slam(foe, clampf((near - 0.55) / 1.38, 0.3, 0.5))
					return true
	return false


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
		# (re-score 3 fix 1, the critics: "a spiked dog collar on the hood", "a dark star-shaped
		# hole"; "float it above the hood, gold-tipped"): a head higher, its points gold
		root.position = Vector3(0.0, 2.95, -0.4)
	var black := _mat(Color(0.09, 0.06, 0.13), 0.12, 0.4, 0.35, Color(1.0, 0.76, 0.26), 0.034 if run else 0.016)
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
		if run:   # (re-score 3: a gold point on each spike)
			var tip := _mi(body, g, gem, d * 0.33 + Vector3(0, 0.04, 0) + lean * tall * 0.95)
			tip.scale = Vector3.ONE * 0.8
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


# ---------------------------------------------------------------- re-score 2, fix 5
## Grimoire (the Specialist Feat): the critics, "closed blue books read as UI cards or tiles,
## the same orbit as the Hourglass"; "one big open tome floating behind the head, its pages
## flapping, glowing runes rising off it". A great spellbook lies open in the air, blue leather
## and gold corners, its pages turning over one by one (riffling on a dash), a rune glowing on
## the page and little lights rising off it.
static func grimoire(k: float, stage := true) -> Node3D:
	var root := Piece.new()
	root.name = "PrizeGrimoire"
	root.bob = 0.05
	root.bob_speed = 1.3
	var frame := Node3D.new()   # (its pages face the frame's +z)
	root.add_child(frame)
	if stage:
		root.face = true
		root.position.y = 1.5
		frame.position = Vector3(0.45, 0.12, 0.05)   # (beside the head, up over the shoulder: behind it the head hid it; at 0.6 the Fold cut it)
		frame.rotation = Vector3(deg_to_rad(-8.0), PI + 0.4, deg_to_rad(-10.0))   # (turned a little: seen square on, it was a white sheet)
	else:
		root.position = Vector3(-0.15, 2.45, -0.78)   # (over and behind the head, up the screen)
		frame.rotation = Vector3(deg_to_rad(-40.0), 0.0, deg_to_rad(8.0))   # (open to the fight camera, a little tipped so it reads as a thick book, not a sheet)
	frame.scale = Vector3.ONE * k * (0.9 if stage else 1.3)
	var leather := _mat(Color(0.14, 0.24, 0.62), 0.25, 0.1, 0.6, Color(0.02, 0.03, 0.08), 0.016)
	var gold := _mat(Color(1.0, 0.8, 0.34), 0.4, 0.8, 0.35, Color(0.2, 0.1, 0.02), 0.01)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.92, 0.84, 0.64)
	paper.emission_enabled = true
	paper.emission = Color(0.5, 0.6, 0.72)
	paper.emission_energy_multiplier = 0.22
	paper.roughness = 0.9
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.12, 0.2, 0.5)
	var rune := StandardMaterial3D.new()
	rune.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rune.albedo_color = Color(0.45, 0.88, 1.0)
	var spine := _mi(frame, _box(Vector3(0.07, 0.58, 0.07)), leather, Vector3(0, 0, -0.02))
	spine.name = "Spine"
	for side in [-1.0, 1.0]:
		var half := Node3D.new()
		half.rotation.y = 0.38 * side   # (each half lies a little back: open toward us)
		frame.add_child(half)
		_mi(half, _box(Vector3(0.44, 0.58, 0.05)), leather, Vector3(0.22 * side, 0, -0.01))   # (a broad blue border round the pages, so it reads as a bound spell book)
		for cy in [-1.0, 1.0]:   # (gold corners)
			_mi(half, _box(Vector3(0.09, 0.09, 0.06)), gold, Vector3(0.4 * side, 0.25 * cy, 0.004))
		_mi(half, _box(Vector3(0.32, 0.44, 0.05)), paper, Vector3(0.17 * side, 0, 0.04))
		for row in 4:   # (lines of writing)
			_mi(half, _box(Vector3(0.2 - 0.03 * (row % 2), 0.014, 0.004)), ink, Vector3(0.17 * side, 0.13 - 0.07 * row, 0.067))
		if side > 0.0:   # (a rune glowing on the right page)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.07
			ring.outer_radius = 0.09
			ring.rings = 18
			ring.ring_segments = 4
			var rr := _mi(half, ring, rune, Vector3(0.17, -0.12, 0.07))
			rr.rotation.x = PI * 0.5
			var tri := _mi(half, _box(Vector3(0.018, 0.11, 0.004)), rune, Vector3(0.17, -0.12, 0.072))
			tri.name = "RuneMark"
	for i in 2:   # (two pages turning over, one after the other)
		var hinge := Node3D.new()
		hinge.position = Vector3(0, 0, 0.066)
		frame.add_child(hinge)
		_mi(hinge, _box(Vector3(0.3, 0.42, 0.006)), paper, Vector3(0.15, 0, 0))
		root.pages.append(hinge)
	var glow := MeshInstance3D.new()   # (the open pages' own light)
	glow.mesh = AuraThings._soft_quad()
	glow.material_override = AuraThings._soft_mat(Color(0.4, 0.82, 1.0, 0.45))
	glow.scale = Vector3.ONE * 1.05
	glow.position = Vector3(0, 0, 0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(glow)
	for i in 5:
		var mo := MeshInstance3D.new()
		mo.mesh = AuraThings._soft_quad()
		mo.material_override = AuraThings._soft_mat(Color(0.65, 0.95, 1.0, 0.95))
		mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.add_child(mo)
		root.runes.append([mo, i / 5.0 + 0.07 * i])
	return root


static func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b
