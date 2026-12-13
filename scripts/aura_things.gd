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
	"bubbles": {"form": "bubble", "move": "rise", "n": 8, "r": 0.66, "h": 2.2, "s": 0.32, "v": 0.9},
	"fireflies": {"form": "firefly", "move": "wander", "n": 7, "r": 0.9, "h": 1.1, "s": 0.3, "v": 0.7},
}
const MOVES := ["orbit", "fall", "rise", "stand", "wander", "halo"]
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
		"blood_moon", "horn", "laurel", "clover", "grimoire", "hourglass"]
## Each picture fills its square, where a built thing left room round it: sizes evened out
## by eye (Dec 9 lab), and the slanted ones stood up.
const PIC_K := {"flame": 0.72, "crescent": 0.72, "axe": 0.8, "sun": 0.8, "shield": 0.85, "eye": 0.85,
		"rune": 0.85, "star4": 1.15, "feather": 1.1, "drop": 1.0, "spike": 0.8, "bolt": 0.9, "swirl": 0.9,
		"blood_moon": 0.82, "horn": 0.95, "laurel": 1.05, "clover": 0.9, "grimoire": 0.92, "hourglass": 0.95}
const PIC_ROLL := {"spike": -0.75, "feather": -0.6}
static var _pics := {}
static var _pic_mats := {}


## The painted picture for charm `c`, or null.
static func pic(c: Dictionary) -> Texture2D:
	var key := str(c.get("pic", c.get("form", "")))
	if not key in PICS:
		return null
	if not _pics.has(key):
		_pics[key] = load("res://art/ui/charms/%s.png" % key)
	return _pics[key]


static func _pic_thing(tex: Texture2D) -> Node3D:
	var root := Node3D.new()
	var m: StandardMaterial3D = _pic_mats.get(tex)
	if m == null:
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_pic_mats[tex] = m
	var q := QuadMesh.new()
	var key := tex.resource_path.get_file().get_basename()
	q.size = Vector2.ONE * 2.0 * float(PIC_K.get(key, 1.0))
	var mi := MeshInstance3D.new()
	mi.rotation.z = float(PIC_ROLL.get(key, 0.0))
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return root


## In a run (Dec 13 fix 2): at most this many at once by move (a halo's wheel keeps its own),
## each between these sizes (about 0.8 to 1 m across, 70-100 px on a 1080 px phone), going
## round at least RUN_R out.
const RUN_N := {"orbit": 4, "stand": 5, "rise": 5, "fall": 5, "wander": 4}
const RUN_SIZE := Vector2(0.4, 0.52)
const RUN_K := 2.4
const RUN_R := 1.15
## A halo in a run stands higher and further back, over the head (as the charm did: run_lift).
const RUN_LIFT := 0.45
## In a run each thing also leans back to face the camera above (the fight camera looks
## steeply down: a picture stood upright was a squashed oval, a bubble's rim a thin line).
const RUN_LEAN := 1.0

## Thin things (a sword is a line with a cross) drawn bigger to weigh the same as the rest.
const FORM_K := {"sword": 1.4, "feather": 1.15, "bubble": 1.2, "rune": 1.3, "firefly": 1.2}

var _items: Array = []   # [node, phase 0..1, radius, height, speed]
var _move := 0
var _spin := 0.0
var _tilt := 0.0
var _rock := 0.0
var _sway := 0.38   # (a painted charm sways less: edge-on it is a sliver)
var _halo_back := HALO_BACK
var _lean := 0.0   # (RUN_LEAN in a run)
var _t := 0.0
var _flap: Array = []   # [wing, side] (fireflies' wings)
var _blink: Array = []  # [tail, phase] (fireflies' tails)
var _bolts: Array = []  # [bolt, phase] (the storm clouds' bolts)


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
	t._build(c, ink, ink2, scale, run)
	return t


func _build(c: Dictionary, ink: Color, ink2: Color, scale: float, run := false) -> void:
	var form := str(c.get("form", "star4"))
	_move = maxi(0, MOVES.find(str(c.get("move", "orbit"))))
	_spin = float(c.get("spin", 0.0))
	_tilt = float(c.get("tilt", 0.0))
	_rock = float(c.get("rock", 0.0))
	var n := int(c.get("n", 5))
	var radius := float(c.get("r", 0.85)) * sqrt(scale)
	var height := float(c.get("h", 1.0))
	var speed := float(c.get("v", 1.0))
	var size := float(c.get("s", 0.3)) * scale * SIZE_K
	if run:
		_lean = RUN_LEAN
		var mv := str(c.get("move", "orbit"))
		if mv == "halo":
			size = float(c.get("s", 0.3)) * SIZE_K * 1.15
			radius = float(c.get("r", 0.85)) * 1.3
			height += float(c.get("run_lift", RUN_LIFT))
			_halo_back = HALO_BACK + 0.25
		else:
			n = mini(n, int(RUN_N.get(mv, 4)))
			size = clampf(float(c.get("s", 0.3)) * SIZE_K * RUN_K, RUN_SIZE.x, RUN_SIZE.y)
			radius = maxf(float(c.get("r", 0.85)) * 1.1, RUN_R) + (size - RUN_SIZE.x)
	if pic(c) != null:
		_sway = 0.12
	for i in n:
		var holder := Node3D.new()
		add_child(holder)
		var tex := pic(c)
		var thing := _pic_thing(tex) if tex != null else _thing(form, ink, ink2)
		thing.scale = Vector3.ONE * size * (1.0 if tex != null else float(FORM_K.get(form, 1.0)))
		holder.add_child(thing)
		var jitter := fmod(i * 0.618, 1.0)
		_items.append([holder, float(i) / n, radius * (0.92 + 0.16 * jitter),
				height * (0.94 + 0.12 * fmod(i * 0.37, 1.0)), speed * (0.9 + 0.2 * jitter), size])
	_t = 0.37
	_place(0.0)


## Turned to the camera now (a still picture taken in the frame it was made in: LookShots).
func pose_now() -> void:
	_place(0.0)


func _process(delta: float) -> void:
	_t += delta
	_place(delta)


func _place(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var to_cam := Vector2(0.0, 1.0)   # (along the floor, towards the camera, in our own frame)
	if cam != null:
		var c := global_transform.affine_inverse() * cam.global_position
		if Vector2(c.x, c.z).length() > 0.01:
			to_cam = Vector2(c.x, c.z).normalized()
	for it in _items:
		var nd: Node3D = it[0]
		var ph: float = float(it[1]) * TAU
		var r: float = it[2]
		var h: float = it[3]
		var v: float = it[4]
		var at := Vector3.ZERO
		var k := 1.0
		match _move:
			1:   # fall: from up high to the floor, a little further round each time
				var tt := _t * absf(v) * 0.5 + float(it[1]) * 1.7
				var life := fposmod(tt, 1.0)
				var a := ph + 0.9 * floorf(tt)
				at = Vector3(cos(a) * r, 0.05 + h * (1.0 - life * life), sin(a) * r)
				k = smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.82, 1.0, life))
			2:   # rise: spiralling up off the floor
				var life := fposmod(_t * absf(v) * 0.35 + float(it[1]), 1.0)
				var a := ph + life * 3.0 * signf(v)
				var rr := r * (1.0 + 0.25 * life)
				at = Vector3(cos(a) * rr, 0.1 + h * life, sin(a) * rr)
				k = sin(PI * life) * (0.7 + 0.3 * sin(PI * life))
			3:   # stand: a ring round the hero, breathing
				at = Vector3(cos(ph) * r, h + 0.06 * sin(_t * 2.0 + ph * 3.0), sin(ph) * r)
				k = 1.0 + 0.12 * sin(_t * absf(v) * 3.0 + ph * 5.0)
			4:   # wander: round and up and down, never quite the same way twice
				var a := _t * v * 0.6 + ph + 0.5 * sin(_t * 0.9 + ph * 2.0)
				var rr := r * (0.85 + 0.2 * sin(_t * 1.3 + ph * 3.0))
				at = Vector3(cos(a) * rr, h + 0.45 * sin(_t * 1.1 + ph * 4.0), sin(a) * rr)
			5:   # halo: an upright ring behind the head, facing us
				var tc := Vector3(to_cam.x, 0.0, to_cam.y)
				var right := Vector3.UP.cross(tc)
				var a := _t * v * 0.25 + ph
				at = Vector3(0.0, h, 0.0) - tc * _halo_back + (right * cos(a) + Vector3.UP * sin(a)) * r
				k = 1.0 + 0.06 * sin(_t * 2.0 + ph * 3.0)
			_:   # orbit
				var a := _t * v + ph
				at = Vector3(cos(a) * r, h + 0.1 * sin(_t * 1.9 + ph * 3.0), sin(a) * r)
		# in front of the face? under it, or away (see FACE_Y)
		var front := smoothstep(0.0, 0.7, Vector2(at.x, at.z).normalized().dot(to_cam))
		if front > 0.0 and _move != 5:
			if _move == 1 or _move == 2:
				k *= 1.0 - 0.85 * front * (1.0 - smoothstep(0.3, 0.55, absf(at.y - FACE_Y)))
			else:   # (down to the belt, whatever its own bob: a firefly sat on Quill's mouth)
				at.y = lerpf(at.y, minf(at.y, BELT_Y), front * (1.0 - smoothstep(0.45, 0.7, absf(h - FACE_Y))))
		nd.position = at
		# each turned to us (seen from the side they were thin slivers), turning on its own
		# face as the charm did (spin, tilt, rock) and swaying a little round, so its depth shows
		var yaw := 0.0
		var pitch := 0.0
		if cam != null:
			var to := cam.global_position - nd.global_position
			var up := to.y
			to.y = 0.0
			if to.length() > 0.01:
				yaw = atan2(to.x, to.z) - global_rotation.y
				pitch = atan2(up, to.length()) * _lean
		var roll := _tilt + _t * _spin * TAU * signf(v) + _rock * sin(_t * 2.0 + ph)
		nd.basis = Basis(Vector3.UP, yaw + _sway * sin(_t * 1.3 + ph)) * Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001))
	for w in _flap:
		(w[0] as Node3D).rotation.x = float(w[1]) * (0.5 + 0.55 * sin(_t * 38.0))
	for b in _blink:
		var on := 0.55 + 0.45 * sin(_t * 3.1 + float(b[1]) * 9.0)
		(b[0] as Node3D).scale = Vector3.ONE * (0.6 + 0.5 * on)
	for b in _bolts:
		(b[0] as Node3D).visible = fposmod(_t * 0.9 + float(b[1]), 1.0) < 0.16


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
			var steel := _solid(_bright(ink).lerp(Color(0.9, 0.94, 1.0), 0.45), 0.35, 0.35, 0.22)   # (bright: a dark steel read as grey sticks)
			root.add_child(_slab(PackedVector2Array([Vector2(-0.08, -0.3), Vector2(0.08, -0.3), Vector2(0.08, 0.72),
					Vector2(0.0, 0.95), Vector2(-0.08, 0.72)]), 0.05, steel, 0.04))
			_mesh(root, _block(Vector3(0.48, 0.08, 0.1)), main, Vector3(0, -0.32, 0))
			_mesh(root, _rod(0.045, 0.045, 0.3), dark, Vector3(0, -0.5, 0))
			_mesh(root, _ball(0.08, 10), main, Vector3(0, -0.68, 0))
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
		"bubble":   # (lab: a plain glass ball was a dark dot; a bright rim and two shines make it a bubble)
			var glass := StandardMaterial3D.new()
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color = Color(_bright(ink), 0.3)
			glass.metallic = 0.2
			glass.roughness = 0.05
			glass.emission_enabled = true
			glass.emission = _bright(ink) * 0.8
			glass.rim_enabled = true
			glass.rim = 1.0
			glass.rim_tint = 0.2
			_mesh(root, _ball(0.5, 20), glass)
			var edge := _solid(_bright(ink).lerp(Color.WHITE, 0.45), 1.0, 0.0, 0.3)
			edge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			edge.albedo_color.a = 0.8
			var rim := TorusMesh.new()
			rim.inner_radius = 0.455
			rim.outer_radius = 0.51
			rim.rings = 28
			rim.ring_segments = 6
			var rm := _mesh(root, rim, edge)
			rm.rotation.x = PI * 0.5   # (facing us: each thing is turned to the camera)
			var shine := _mesh(root, _ball(0.13, 8), _solid(Color.WHITE, 1.6), Vector3(-0.2, 0.2, 0.38))
			shine.scale = Vector3(1.0, 0.7, 0.5)
			var shine2 := _mesh(root, _ball(0.06, 8), _solid(Color.WHITE, 1.6), Vector3(0.22, -0.22, 0.4))
			shine2.scale = Vector3(1.0, 0.7, 0.5)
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
