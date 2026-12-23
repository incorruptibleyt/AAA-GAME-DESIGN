class_name LanternLooks
extends RefCounted
## Lantern Night's prizes to wear, sculpted in code (tools/blender/code_sculpt/looks.py) and
## sharing one sheet, art/original/lantern/looks.*:
##  - the Lion Dance outfit: a white lion dancer's fringed shawl and its tail down the back;
##  - the Dance Lion: the lion's head worn as a hood, the hero's face in its open mouth;
##  - the Dragon Dance aura: a little paper dragon of nine pieces that dances round its owner;
##  - the Jade Dragon set (the Pass row): two carved dragon heads on the shoulders with a finned
##    dragon's back, and a great dragon of jade light that rears up behind the hero.

const FILE := "looks"
const OUTFITS := ["lion_dance", "jade_dragon"]
## Where the lion's head sits on each hero's head bone (up, back) and its size: the upper jaw
## comes down to the brow and the teeth stand out over the face.
const HOOD := {"knight": Vector3(0.40, 0.26, 1.06), "barbarian": Vector3(0.30, 0.24, 1.0), "mage": Vector3(0.50, 0.26, 1.12),
	"rogue": Vector3(0.36, 0.26, 1.08), "warden": Vector3(0.36, 0.26, 1.04)}
## The pieces on the chest bone: how far up and how big on each hero.
const CHEST := {"knight": Vector2(0.0, 1.0), "barbarian": Vector2(0.0, 1.0), "mage": Vector2(-0.02, 0.95),
	"rogue": Vector2(0.0, 0.95), "warden": Vector2(0.0, 0.95)}

static var _jade: Shader
static var _coil: ArrayMesh


static func _piece(parent: Node3D, name: String, lit := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Lantern" + name
	mi.mesh = LanternDress.part(name, FILE)
	mi.material_override = LanternDress.sheet(lit, FILE)
	mi.set_meta("fx", true)     # (their own colours: not the outfit's dye, pattern or hit flash)
	mi.set_meta("mark", true)   # (they hide the hero's body: CharacterVisual._marked)
	parent.add_child(mi)
	return mi


## Puts the outfit's pieces on a hero's skeleton. `bare_back`: Legend wings or a cape of a grand
## set hang there, so the tail stays off.
static func dress(skel: Skeleton3D, key: String, id: String, bare_back := false) -> void:
	if skel.find_bone("chest") < 0:
		return
	var root := Node3D.new()
	root.name = "OutfitLantern"
	var fit: Vector2 = CHEST.get(id, Vector2(0.0, 1.0))
	root.position.y = fit.x
	root.scale = Vector3.ONE * fit.y
	HeroStyle._attachment(skel, "chest").add_child(root)
	var jade := key == "jade_dragon"
	_piece(root, "JPads" if jade else "HShawl")
	if not bare_back:
		_piece(root, "JTrain" if jade else "HTrain")


## The dance lion's head for a hood, its jaw under the hero's chin.
static func hood(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "LanternHood"
	var at: Vector3 = HOOD.get(id, Vector3(0.42, 0.26, 1.06))
	var head := _piece(root, "HHead")
	head.position = Vector3(0, at.x, -at.y)
	head.scale = Vector3.ONE * at.z
	var jaw := _piece(root, "HJaw")
	jaw.position = Vector3(0, -0.02, -0.02)
	jaw.rotation.x = 0.12
	jaw.scale = Vector3.ONE * at.z * 0.96
	return root


# ---------------------------------------------------------------- the paper dragon

## Nine pieces on one winding path round the hero, head first: high behind them, low past the
## front (as the comets go), so it never hides the face or the floor.
class Paper extends Node3D:
	const HOOPS := 7
	const GAP := 0.315   # (metres of path between two pieces, at size 1)
	var k := 0.34
	var radius := 0.95
	var height := 1.1
	var tilt := 0.3
	var speed := 1.5
	var pulse := 0.0   # (a dash or a kill: it leaps ahead)
	var _a := 0.0
	var _t := 0.0
	var _bits: Array[Node3D] = []

	func _init() -> void:
		name = "PrizePaperDragon"

	func _ready() -> void:
		_a = randf() * TAU
		_bits.append(LanternLooks._piece(self, "AHead", true))
		for i in HOOPS:
			_bits.append(LanternLooks._piece(self, "AHoop", true))
		_bits.append(LanternLooks._piece(self, "ATail", true))
		for i in _bits.size():
			_bits[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_process(0.0)

	func _at(a: float) -> Vector3:
		return Vector3(cos(a) * radius, height - tilt * sin(a) + 0.09 * sin(a * 4.0 + _t * 2.0), sin(a) * radius)

	func _process(delta: float) -> void:
		_t += delta
		pulse = maxf(0.0, pulse - delta * 1.6)
		_a += delta * speed * (1.0 + 2.2 * pulse)
		var s := k * (1.0 + 0.12 * sin(PI * pulse))
		var step := GAP / 0.34 * k / radius
		for i in _bits.size():
			var back := 0.0 if i == 0 else step * (float(i) + 0.62)
			if i == _bits.size() - 1:
				back += step * 0.1
			var a := _a - back
			var p := _at(a)
			var ahead := (_at(a + 0.02) - p).normalized()
			var side := Vector3.UP.cross(ahead).normalized()
			var roll := 0.35 * sin(a * 2.0 + _t * 3.0)
			var b := Basis(side, ahead.cross(side), ahead) * Basis(Vector3.BACK, roll)
			_bits[i].transform = Transform3D(b.scaled_local(Vector3.ONE * s), p)


static func paper_dragon(k: float, stage: bool) -> Node3D:
	var d := Paper.new()
	d.k = 0.33 * k if stage else 0.36
	d.radius = 0.9 if stage else 1.02
	d.height = 1.0 if stage else 1.2
	d.tilt = 0.32 if stage else 0.42
	return d


# ---------------------------------------------------------------- the dragon of jade light

const JADE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, depth_draw_opaque;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float coil = 0.0;
uniform float strength = 1.0;
varying float along;
void vertex() {
	along = UV.y;
	if (coil > 0.5) {
		// the body swells and slides a little, least by the neck
		float w = 1.0 - smoothstep(0.75, 1.0, UV.y);
		VERTEX += NORMAL * 0.018 * sin(UV.y * 26.0 - TIME * 3.0) * w;
	}
}
void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	float d;
	if (coil > 0.5) {
		// scales in rows down the body, each with a bright rim, and a pale belly
		float row = floor(UV.y * 74.0);
		vec2 q = vec2((fract(UV.x * 12.0 + 0.5 * mod(row, 2.0)) - 0.5) * 1.1, fract(UV.y * 74.0));
		float r = length(q * vec2(1.0, 0.95));
		d = 0.12 + 0.42 * smoothstep(0.62, 0.3, r) * (1.0 - q.y) + 0.5 * smoothstep(0.08, 0.02, abs(r - 0.55));
		if (UV.x > 1.5) { d = 0.95; }
	} else {
		vec3 c = texture(tex, UV).rgb;
		d = clamp(dot(c, vec3(0.35, 0.5, 0.25)) * 1.35, 0.0, 1.0);
	}
	float run = smoothstep(0.75, 1.0, sin(along * 14.0 - TIME * 2.6) * 0.5 + 0.5);
	vec3 deep = vec3(0.0, 0.20, 0.15);
	vec3 jade = vec3(0.10, 0.78, 0.52);
	vec3 pale = vec3(0.82, 1.0, 0.80);
	vec3 c2 = mix(mix(deep, jade, smoothstep(0.05, 0.65, d)), pale, smoothstep(0.6, 1.0, d) * 0.85);
	c2 = mix(c2, vec3(1.0, 0.86, 0.45), edge * (coil > 0.5 ? 0.3 : 0.5));
	c2 += vec3(0.25, 0.5, 0.3) * run * (coil > 0.5 ? 0.35 : 0.2);
	ALBEDO = c2;
	float a = clamp(0.62 + 0.38 * edge + 0.2 * d, 0.0, 1.0) * strength;
	if (coil > 0.5) { a *= smoothstep(0.0, 0.12, UV.y); }   // (the tail fades into the floor)
	ALPHA = a;
}
"""


## Its body: once round the hero's feet, low past the front, then up behind to the neck. One
## mesh, scales and fins and all. (+Z is behind the hero, -Z in front.)
static func _path() -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in 49:
		var u := i / 48.0
		var v := minf(u / 0.8, 1.0)
		var a := PI * 0.5 - TAU * 1.02 * (1.0 - v)
		var r := 0.98 + 0.07 * sin(v * 15.0) - 0.16 * smoothstep(0.75, 1.0, v)
		var p := Vector3(cos(a) * r, 0.13 + 0.03 * sin(v * 11.0) + 0.75 * pow(smoothstep(0.62, 1.05, v), 1.3), sin(a) * r)
		if u > 0.8:   # (...and up behind the head, in an S)
			var q := (u - 0.8) / 0.2
			var end := Vector3(0.0, 2.05, 0.62)
			p = p.bezier_interpolate(p + Vector3(-0.30, 0.22, 0.0), Vector3(0.16, 1.6, 0.86), end, q)
		pts.append(p)
	return pts


static func _coil_mesh() -> ArrayMesh:
	if _coil != null:
		return _coil
	var pts := _path()
	var n := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEG := 9
	var rings: Array = []
	var up := Vector3.UP
	for i in n:
		var u := float(i) / (n - 1)
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := t.cross(up).normalized()
		var top := side.cross(t).normalized()
		var w := 0.155 * (0.25 + 0.75 * smoothstep(0.0, 0.42, u)) * (1.0 - 0.18 * smoothstep(0.8, 1.0, u))
		var ring: Array = []
		for j in SEG + 1:
			var a := TAU * j / SEG
			var out := side * cos(a) + top * sin(a)
			ring.append([pts[i] + out * w, out, Vector2(float(j) / SEG, u)])
		rings.append([ring, top, t, w])
	for i in n - 1:
		for j in SEG:
			for q: Array in [rings[i][0][j], rings[i + 1][0][j], rings[i + 1][0][j + 1], rings[i][0][j], rings[i + 1][0][j + 1], rings[i][0][j + 1]]:
				st.set_normal(q[1])
				st.set_uv(q[2])
				st.add_vertex(q[0])
	for i in range(4, n - 2, 2):   # the fins along its spine, both faces
		var r: Array = rings[i]
		var foot: Vector3 = pts[i] + (r[1] as Vector3) * float(r[3]) * 0.9
		var half: Vector3 = (r[2] as Vector3) * 0.05
		var tip: Vector3 = foot + (r[1] as Vector3) * float(r[3]) * 0.95 - (r[2] as Vector3) * 0.09
		var v := float(i) / (n - 1)
		var nrm: Vector3 = (r[1] as Vector3).cross(r[2]).normalized()
		for tri: Array in [[foot - half, foot + half, tip], [foot + half, foot - half, tip]]:
			for p: Vector3 in tri:
				st.set_normal(nrm)
				st.set_uv(Vector2(2.0, v))
				st.add_vertex(p)
			nrm = -nrm
	_coil = st.commit()
	return _coil


static func _jade_mat(coil: bool, stage: bool) -> ShaderMaterial:
	if _jade == null:
		_jade = Shader.new()
		_jade.code = JADE
	var m := ShaderMaterial.new()
	m.shader = _jade
	m.set_shader_parameter("coil", 1.0 if coil else 0.0)
	m.set_shader_parameter("strength", 1.0 if stage else 0.85)
	if not coil:
		m.set_shader_parameter("tex", load(LanternDress.DIR % "dragon_diffuse.webp"))
	return m


## The great dragon: it winds round the hero and holds its head over them, looking where the
## camera is, its jaw moving, and roars on a kill.
class Jade extends Node3D:
	var pulse := 0.0
	var head: Node3D
	var jaw: Node3D
	var _t := 0.0
	var _rest := Vector3.ZERO

	func _init() -> void:
		name = "PrizeJadeDragon"

	func _process(delta: float) -> void:
		_t += delta
		pulse = maxf(0.0, pulse - delta * 1.4)
		if head == null:
			return
		var up := sin(PI * minf(pulse * 1.2, 1.0))
		head.position = _rest + Vector3(0.05 * sin(_t * 0.9), 0.03 * sin(_t * 1.6) + 0.1 * up, 0.0)
		head.rotation = Vector3(0.22 + 0.07 * sin(_t * 1.3) - 0.3 * up, PI + 0.2 * sin(_t * 0.7), 0.08 * sin(_t * 1.1))
		jaw.rotation.x = 0.16 + 0.1 * maxf(0.0, sin(_t * 1.6)) + 0.45 * up


static func jade_dragon(k: float, stage: bool) -> Node3D:
	var d := Jade.new()
	var body := MeshInstance3D.new()
	body.mesh = _coil_mesh()
	body.material_override = _jade_mat(true, stage)
	d.add_child(body)
	var pts := _path()
	d.head = Node3D.new()
	d._rest = pts[pts.size() - 1] + Vector3(0, 0.02, 0.0)
	d.head.position = d._rest
	d.add_child(d.head)
	var hm := _jade_mat(false, stage)
	var s := 0.36
	var hd := MeshInstance3D.new()
	hd.mesh = LanternDress.part("Head", "dragon")
	hd.material_override = hm
	hd.scale = Vector3.ONE * s
	d.head.add_child(hd)
	d.jaw = Node3D.new()
	d.jaw.position = Vector3(0, 0.14, -0.06) * s
	d.head.add_child(d.jaw)
	var jw := MeshInstance3D.new()
	jw.mesh = LanternDress.part("Jaw", "dragon")
	jw.material_override = hm
	jw.scale = Vector3.ONE * s
	d.jaw.add_child(jw)
	for m: MeshInstance3D in [body, hd, jw]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_meta("fx", true)
	d.scale = Vector3.ONE * (1.0 if stage else 1.08)
	if not stage:
		d.rotation.y = PI   # (in a run the far side is -Z: it rises there and looks at the camera)
	return d
