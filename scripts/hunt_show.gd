class_name HuntShow
extends RefCounted
## Hunter's Week outside a run (build 986): the wood's animals alive in the event's picture
## (LightScene "hunt") and in the Bone Tavern (TavernHunt). Nothing here fights or is counted.

const LEAF := [Color(0.95, 0.55, 0.14), Color(0.8, 0.24, 0.1), Color(0.55, 0.62, 0.16)]


static func _worn(parent: Node3D, k: float) -> PartVisual:
	var v := PartVisual.new()
	v.foe = true
	parent.add_child(v)
	v.scale = Vector3.ONE * k
	return v


static func ghostly(v: PartVisual, hound: bool) -> void:
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		m.material_override = HuntHall.ghost_mat(hound)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The Bone Stag, looking back at whoever looks at it: it breathes, turns its head after what
## runs by, scrapes the ground, and now and then rears with the light in its ribs flaring.
class Stag extends Node3D:
	var watch: Node3D       # what it looks after
	var _v: PartVisual
	var _b := {}
	var _p := {"neck": 0.0, "head": 0.0, "twist": 0.0, "jaw": 0.0, "rear": 0.0, "sink": 0.0, "brace": 0.0, "paw": 0.0}
	var _t := 0.0

	func _ready() -> void:
		_v = HuntShow._worn(self, Enemy.FOE_GROW)
		_b = BoneStag.build(_v)

	func _process(delta: float) -> void:
		_t += delta
		var at := fmod(_t + 3.0, 15.0)
		var want := {"neck": 0.03 * sin(_t * 1.1), "head": 0.04 * sin(_t * 0.8), "twist": 0.22 * sin(_t * 0.37), "jaw": 0.03, "rear": 0.0, "sink": 0.0,
			"brace": 0.0, "paw": 0.0}
		if watch and watch.visible:
			var to := to_local(watch.global_position)
			want.twist = clampf(atan2(-to.x, -to.z), -0.75, 0.75)
			want.neck = 0.3
		elif at > 9.0 and at < 10.8:
			want.merge({"neck": 0.42, "head": 0.3, "paw": 1.0, "brace": 0.25}, true)
		elif at >= 10.8 and at < 12.5:
			want.merge({"rear": 0.5, "neck": -0.15, "jaw": 0.5, "sink": -0.24}, true)
		for k: String in want:
			_p[k] = lerpf(_p[k], want[k], minf(1.0, delta * (4.0 if k in ["rear", "sink"] else 3.0)))
		BoneStag.pose(_v, _b, _p, _t * 1.5, 0.0, 0.0, BoneStag.K)


## A ghost hound: it runs, or it `sits` like a good dog, pants, and tilts its head at you.
class Hound extends Node3D:
	const UP := 0.66       # how far a sitting hound's back stands up
	var sits := false
	var glad := 0.0        # 1: somebody has come up to it
	var _v: PartVisual
	var _b := {}
	var _ph := randf() * 6.0
	var _tilt := 0.0
	var _turn := 0.0

	func _ready() -> void:
		_v = HuntShow._worn(self, 1.0)
		_b = GhostHound.build(_v)
		HuntShow.ghostly(_v, true)
		if not sits:
			return
		# (it stands still, near the eye: all of it is to be seen, down to its paws)
		var m := HuntHall.ghost_mat(true).duplicate() as ShaderMaterial
		m.set_shader_parameter("foot", 0.1)
		for mi: MeshInstance3D in _v.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = m
		Actor.blob_at(self, Vector3(0, 0.02, 0), 1.9)
		# (up on its haunches: its back turns about the hips, which come down to the floor)
		_v.lift.rotation.x = UP
		_v._model.position = Vector3(0, -0.372, -0.297)
		for k in 4:
			var front := k < 2
			(_b.legs[k] as Node3D).rotation = Vector3(UP - 0.04 if front else -0.59, 0, (0.05 if front else 0.2) * (1.0 if k % 2 == 0 else -1.0))
			(_b.shins[k] as Node3D).rotation.x = 0.0 if front else 2.49

	func _process(delta: float) -> void:
		if not sits:
			_ph += delta * 17.0
			GhostHound.stride(_v, _b, _ph)
			return
		_ph += delta
		var part := fmod(_ph, 9.0)
		var tilt := 0.0
		var turn := 0.35 * sin(_ph * 0.45)
		if glad > 0.5 or part > 6.4:
			tilt = 0.42 if fmod(_ph, 5.0) < 2.5 else -0.42
			turn = 0.0
		_tilt = lerpf(_tilt, tilt, minf(1.0, delta * 7.0))
		_turn = lerpf(_turn, turn, minf(1.0, delta * 4.0))
		var pant := 0.5 + 0.5 * sin(_ph * 15.0)
		(_b.head as Node3D).rotation = Vector3(UP - 0.12 + 0.03 * pant, _turn, _tilt)
		(_b.jaw as Node3D).rotation.x = 0.16 + 0.16 * pant
		(_b.body as Node3D).scale = Vector3(1.0 + 0.012 * pant, 1.0 + 0.008 * pant, 1.0)


## A Jackalope: `run`s in hops, or sits up and looks about.
class Hare extends Node3D:
	var run := false
	var _v: PartVisual
	var _b := {}
	var _t := randf() * 5.0

	func _ready() -> void:
		_v = HuntShow._worn(self, 1.0)
		_b = Jackalope.build(_v)

	func _process(delta: float) -> void:
		_t += delta
		var rear := 0.5 + 0.08 * sin(_t * 1.3)
		var head := -0.4 + 0.12 * sin(_t * 2.1)
		var front := -0.9
		var back := 0.6
		var h := 0.0
		if run:
			var u := minf(fmod(_t, 0.42) / 0.32, 1.0)
			h = 2.6 * u * (1.0 - u)
			rear = lerpf(0.5, -0.45, u)
			head = lerpf(-0.3, 0.3, u)
			front = lerpf(-1.2, -0.5, u)
			back = lerpf(1.25, -0.6, u)
		_v.lift.rotation.x = rear
		_v.lift.position.y = h + 0.11 * maxf(0.0, rear)
		(_b.head as Node3D).rotation = Vector3(head, 0.0 if run else 0.5 * sin(_t * 0.6), 0)
		for i in 4:
			(_b.legs[i] as Node3D).rotation.x = (front if i < 2 else back) + (0.05 if i % 2 == 0 else -0.03)


## What runs past: the horn's own game, a Jackalope with two ghost hounds after it, and in
## between the herd's ghosts behind the trees. The first pass comes soon after the screen opens.
class Chase extends Node3D:
	var herd := false
	var from := Vector3(5.5, 0, 0)
	var to := Vector3(-5.5, 0, 0)
	var every := 14.0
	var speed := 5.2
	var _t := 0.0
	var _deer: Array = []     # [visual, parts, how far back, side]

	func _init(ghosts := false, first := 1.5) -> void:
		herd = ghosts
		_t = -first

	func _ready() -> void:
		visible = false
		rotation.y = atan2(-(to - from).x, -(to - from).z)
		if herd:
			for i in 3:
				var v := HuntShow._worn(self, Enemy.FOE_GROW * [0.72, 0.62, 0.66][i])
				var b := BoneStag.build(v)
				HuntShow.ghostly(v, false)
				(b.jaw as Node3D).visible = false
				v.position = Vector3([0.0, 0.7, -0.5][i], 0, [0.0, 2.6, 4.6][i])
				_deer.append([v, b, randf() * 6.0])
			return
		var hare := Hare.new()
		hare.run = true
		add_child(hare)
		for i in 2:
			var d := Hound.new()
			add_child(d)
			d.position = Vector3([0.25, -0.35][i], 0, [2.3, 3.9][i])

	func _process(delta: float) -> void:
		_t += delta
		if _t < 0.0:
			return
		var long := from.distance_to(to) + 5.5
		var at := _t * speed
		visible = at < long
		if at >= long and _t >= every:
			_t = 0.0
		if not visible:
			return
		position = from + (to - from).normalized() * at
		for d: Array in _deer:
			d[2] += delta * 13.0
			BoneStag.pose(d[0], d[1], {"neck": 0.45, "head": 0.3, "twist": 0.0, "jaw": 0.0, "rear": 0.0, "sink": 0.0, "brace": 0.0, "paw": 0.0}, d[2], 1.0, 1.0, BoneStag.K)


static var _leaf: ImageTexture

static func leaf_pic() -> ImageTexture:
	if _leaf == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for x in 32:
			for y in 32:
				var u := (x - 15.5) / 15.5
				var v := (y - 15.5) / 15.5
				var w := 0.62 * pow(maxf(0.0, 1.0 - v * v), 0.8) * (1.0 - 0.18 * absf(sin(v * 9.0)))
				var vein := 0.72 if absf(u) < 0.06 or absf(fmod(absf(u) * 0.9 + v + 3.0, 0.42)) < 0.06 else 1.0
				img.set_pixel(x, y, Color(vein, vein, vein, 1.0 if absf(u) < w else 0.0))
		img.generate_mipmaps()
		_leaf = ImageTexture.create_from_image(img)
	return _leaf


## Leaves coming down through a box of the scene.
static func leaves(size: Vector3, n: int, big := 0.13) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(big, big * 1.35)
	var m := StandardMaterial3D.new()
	m.albedo_texture = leaf_pic()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	q.material = m
	p.mesh = q
	p.amount = n
	p.lifetime = size.y / 0.62
	p.preprocess = p.lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x * 0.5, 0.1, size.z * 0.5)
	p.direction = Vector3(-0.35, -1, 0)
	p.spread = 14.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.75
	p.angular_velocity_min = -110.0
	p.angular_velocity_max = 110.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.4, 0.75])
	g.colors = PackedColorArray(LEAF)
	p.color_initial_ramp = g
	return p


## The wood at night behind the scene: a great moon, trunk after trunk in the mist.
const NIGHT := """
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
uniform float wide = 1.6;      // of its height
const vec2 MOON = vec2(0.0, 0.62);
float h1(float n) { return fract(sin(n * 91.7) * 4375.5); }
float trunks(vec2 p, float n, float seed) {
	float c = floor(p.x * n);
	float r = h1(c + seed);
	float mid = 0.5 + 0.3 * (h1(c + seed + 7.0) - 0.5);
	float lean = (h1(c + seed + 3.0) - 0.5) * 0.5 * (p.y - 0.3);
	float w = mix(0.07, 0.2, r) * (1.0 + 0.5 * pow(1.0 - p.y, 4.0));
	float open = step(0.26, abs((c + mid) / n));     // (nothing stands before the moon)
	return open * step(0.25, r) * (1.0 - smoothstep(w, w + 0.03, abs(fract(p.x * n) - mid + lean)));
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * wide, 1.0 - UV.y);
	float d = length(p - MOON);
	vec3 c = mix(vec3(0.012, 0.05, 0.05), vec3(0.03, 0.12, 0.13), smoothstep(0.0, 0.8, p.y));
	c += vec3(0.16, 0.42, 0.36) * exp(-d * 3.6);
	float disc = 1.0 - smoothstep(0.205, 0.212, d);
	float spots = 0.10 * (smoothstep(0.09, 0.0, length(p - MOON - vec2(0.05, 0.05))) + smoothstep(0.07, 0.0, length(p - MOON + vec2(0.08, 0.03)))
			+ smoothstep(0.05, 0.0, length(p - MOON + vec2(-0.02, 0.11))));
	c = mix(c, vec3(0.74, 0.92, 0.80) - spots, disc);
	c = mix(c, vec3(0.05, 0.16, 0.155) + 0.10 * exp(-d * 4.0), trunks(p, 6.8, 2.0) * 0.8);
	c = mix(c, vec3(0.018, 0.06, 0.06), trunks(p, 4.3, 11.0));
	c = mix(c, vec3(0.07, 0.24, 0.21), smoothstep(0.34, 0.12, p.y) * 0.75);
	ALBEDO = c;
}
"""

static func night(w: float, h: float, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	mi.mesh = q
	var sh := Shader.new()
	sh.code = NIGHT
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("wide", w / h)
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
