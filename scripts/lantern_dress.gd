class_name LanternDress
extends RefCounted
## Lantern Night (the January event, Floors.LANTERN): the rooftops over a night city. The
## pieces were sculpted in code (tools/blender/code_sculpt/roof.py) and share one sheet:
## lacquered pillars with a gold bone chain wound round them, great war drums, paper lanterns,
## a stone lion with a skull's face, crates of rockets, moon windows and a bronze incense bowl.
## Glazed tile eaves run along the walls with strings of lanterns under them, and past the
## walls the roof falls away to the city far below.

const P := preload("res://scripts/props.gd")
const DIR := "res://art/original/lantern/%s"
const AMBER := Color(1.0, 0.62, 0.26)
const JADE := Color(0.07, 0.19, 0.19)
const GOLD := Color(0.72, 0.5, 0.2)

static var _parts := {}
static var _mats := {}
## The costumes' sheets (LanternLooks) are big, and the Style screen dresses the hero in every one
## of them: only the last few worn stay loaded (what is still on a hero stays anyway).
const COSTUMES := ["lion", "jade", "toxic", "prism", "abyss", "crowns", "plague", "bloom",
	"bonek", "frost", "cinder", "ghost", "storm", "shade", "star", "pace", "sprint", "bat", "wolf", "yule", "polar", "lord", "hunter", "feats"]
const COSTUMES_KEPT := 3
static var _worn: Array[String] = []
static var _file_parts := {}   # costume file -> the names of its parts in _parts


static func on() -> bool:
	return str(Floors.current().get("props", "")) == "roof"


## Lets the sheet go when the place is left (Game, at a new floor).
static func forget() -> void:
	_parts.clear()
	_mats.clear()
	_worn.clear()
	_file_parts.clear()


static func _wearing(file: String) -> void:
	_worn.erase(file)
	_worn.append(file)
	while _worn.size() > COSTUMES_KEPT:
		var old: String = _worn.pop_front()
		_mats.erase(old)
		_mats.erase(old + "_lit")
		for n: String in _file_parts.get(old, []):
			_parts.erase(n)
		_file_parts.erase(old)


## The rooftop sheet as a material; `lit` for the paper lanterns, which keep all their glow.
static func sheet(lit := false, file := "roof") -> StandardMaterial3D:
	var key := file + ("_lit" if lit else "")
	if file in COSTUMES or file.get_slice("_", 0) in COSTUMES:
		_wearing(file)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR % (file + "_diffuse.webp"))
		m.normal_enabled = true
		m.normal_texture = load(DIR % (file + "_normal.webp"))
		m.roughness = 0.62
		m.metallic_specular = 0.45
		m.emission_enabled = true
		m.emission_texture = load(DIR % (file + "_glow.webp"))
		m.emission_energy_multiplier = 1.5 if lit else 0.8
		if not lit:
			m.albedo_color = Color(0.88, 0.88, 0.92)
		_mats[key] = m
	return _mats[key]


## One sculpted piece (Pillar, Drum, BigLantern, SmallLantern, Lion, Rockets, Window, Burner).
## A sculpted piece by name, from the file it is in (roof, dance or foes2).
static func part(name: String, file := "roof") -> ArrayMesh:
	if not _parts.has(name):
		var root: Node = (load(DIR % (file + ".glb")) as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_parts[str(m.name)] = m.mesh
			if file in COSTUMES or file.get_slice("_", 0) in COSTUMES:
				(_file_parts.get_or_add(file, []) as Array).append(str(m.name))
		root.free()
	return _parts.get(name)


static func put(parent: Node3D, name: String, at := Vector3.ZERO, k := 1.0, turn := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = part(name)
	mi.material_override = sheet(name.ends_with("Lantern") or name == "Window")
	mi.position = at
	mi.rotation.y = turn
	mi.scale = Vector3.ONE * k
	mi.set_meta("batch", true)
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- the room's own pieces

## A corner: the stone lion by the far wall, a great lantern and rockets by the near one.
static func corner(n: Node3D, p: Vector3) -> void:
	var turn := atan2(-signf(p.x), -signf(p.z) * 1.4)
	n.rotation.y = 0.0
	if p.z < 0.0:
		put(n, "Lion", Vector3.ZERO, 1.05, turn + PI)
		P._glow_pool(n, 2.6, Color(1.0, 0.6, 0.25, 0.2))
	else:
		put(n, "BigLantern", Vector3.ZERO, 1.0, turn)
		P._glow_pool(n, 3.4, Color(1.0, 0.55, 0.2, 0.4))


## A round moon window on a side wall.
static func wall_piece(room: Room, side: float, z: float) -> void:
	var n := P._place(room, Vector3(side * (Room.HALF_W - 0.03), 1.32, z), false)
	n.rotation.y = -side * PI / 2 + PI
	put(n, "Window", Vector3.ZERO, 1.25).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The incense bowls either side of the door, smoking.
static func far_piece(room: Room, x: float) -> void:
	var at := Vector3(x * 0.78, 0, -Room.HALF_L + 0.62)
	var n := P._place(room, at, false)
	put(n, "Burner", Vector3.ZERO, 1.0)
	P._glow_pool(n, 2.2, Color(1.0, 0.55, 0.2, 0.3))
	var smoke := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 2.1)
	smoke.mesh = q
	smoke.material_override = _smoke()
	smoke.position = Vector3(0, 2.05, 0)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(smoke)
	room._add_obstacle(at, 0.5)


static func _smoke() -> ShaderMaterial:
	if not _mats.has("smoke"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float up = 1.0 - UV.y;
	float bend = (texture(noise, vec2(0.13, up * 0.35 - TIME * 0.09)).r - 0.5) * 0.9 * up;
	float d = abs(UV.x - 0.5 - bend) / mix(0.05, 0.3, up);
	float a = (1.0 - smoothstep(0.2, 1.0, d)) * smoothstep(0.0, 0.08, up) * (1.0 - smoothstep(0.35, 1.0, up));
	a *= 0.55 + 0.9 * texture(noise, vec2(UV.x * 0.4, up * 0.3 - TIME * 0.07)).r;
	ALBEDO = mix(vec3(0.85, 0.6, 0.4), vec3(0.6, 0.62, 0.75), up);
	ALPHA = clamp(a, 0.0, 1.0) * 0.32;
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("noise", U.noise_tex(0.018, 37))
		_mats["smoke"] = m
	return _mats["smoke"]


## A pillar of red lacquer, a lantern hung on the side towards the camera.
static func pillar(anchor: Node3D) -> void:
	put(anchor, "Pillar", Vector3.ZERO, 0.84)
	put(anchor, "SmallLantern", Vector3(0.32, 2.05, 0.48), 1.1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	P._glow_pool(anchor, 2.6, Color(1.0, 0.55, 0.2, 0.22))


## Cover: a great war drum for crates, a standing lantern for barrels.
static func cover(n: Node3D, cell: String) -> bool:
	match cell:
		"c":
			n.rotation.y = randf_range(-0.5, 0.5)   # the painted skin towards the camera
			put(n, "Drum", Vector3.ZERO, 1.06)
		"b":
			put(n, "BigLantern", Vector3.ZERO, 0.88, randf() * TAU)
			P._glow_pool(n, 2.6, Color(1.0, 0.55, 0.2, 0.34))
		_:
			return false
	return true


## The torches are paper lanterns on an iron arm here.
static func torch(root: Node3D, facing: float) -> void:
	var iron := U.mat(Color(0.12, 0.08, 0.07), 0.6)
	U.box(root, Vector3(0.5, 0.06, 0.06), iron, Vector3(0.22 * facing, 0.48, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put(root, "SmallLantern", Vector3(0.42 * facing, 0.42, 0), 1.55).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- eaves, strings of lanterns, city

## Everything round the room: the tiled eaves on the walls, the strings of small lanterns and
## the night city below. Once a room.
static func surround(room: Room) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _eaves()
	mi.set_meta("batch", true)
	room.add_child(mi)
	var spots: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		for z: float in Room.along([-8.9, -7.6, -4.6, -1.5, 1.5, 4.6, 7.6]):
			spots.append(Vector3(side * (Room.HALF_W - 0.34), 2.3 - 0.12 * absf(sin(z * 2.1)), z))
	for x in [-5.0, -3.9, -1.95, 1.95, 3.9, 5.0]:
		spots.append(Vector3(x, 2.34 - 0.1 * absf(sin(x * 1.7)), -Room.HALF_L + 0.42))
	for s in spots:
		put(room, "SmallLantern", s, 1.05, randf() * TAU).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		for z: float in Room.along([-6.0, 0.0, 6.0]):
			spots.append(Vector3(side * (Room.HALF_W - 0.4), 1.9, z))
	_halos(room, spots)
	var city := U.floor_quad(room, Vector2(120, 130), _city(), Vector3(0, -11.0, -14.0))
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A soft round of light on every lantern, all drawn at once.
static func _halos(room: Node3D, spots: Array[Vector3]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i] - Vector3(0, 0.22, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _halo()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(mi)


static func _halo() -> ShaderMaterial:
	if not _mats.has("halo"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.5, 0.16, 1.0);
varying float flick;
void vertex() {
	flick = 0.85 + 0.15 * sin(TIME * 2.1 + MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 5.3);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3] + INV_VIEW_MATRIX[2] * 0.3);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = col.rgb * a * 0.42 * flick;
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats["halo"] = m
	return _mats["halo"]


## Glazed half-round tiles laid down a slope along the tops of the side walls and the far wall,
## a gold disc on the end of every row and a dark ridge behind them.
static func _eaves() -> ArrayMesh:
	var key := "roof_eaves_%dx%d" % [Room.cols, Room.rows]
	if P._baked.has(key):
		return P._baked[key]
	var st := _begin()
	var tiles := st[0]
	var gold := st[1]
	var under := st[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var step := 0.4
	for side in [-1.0, 1.0]:
		var count := int(Room.HALF_L * 2.0 / step)
		for i in count:
			var z := -Room.HALF_L + (i + 0.5) * step
			_tile_row(tiles, gold, Vector3(side * (Room.HALF_W + 1.0), 3.02, z), Vector3(side * (Room.HALF_W - 0.36), 2.58, z), step, rng)
		_slab(under, Vector3(side * (Room.HALF_W + 1.0), 2.94, 0), Vector3(side * (Room.HALF_W - 0.34), 2.5, 0), Room.HALF_L)
	for side in [-1.0, 1.0]:
		var from := Room.DOOR_HALF + 0.5
		var count := int((Room.HALF_W + 0.9 - from) / step)
		for i in count:
			var x: float = side * (from + (i + 0.5) * step)
			_tile_row(tiles, gold, Vector3(x, 3.06, -Room.HALF_L - 1.0), Vector3(x, 2.6, -Room.HALF_L + 0.42), step, rng)
		_slab(under, Vector3(side * (from + count * step * 0.5), 2.98, -Room.HALF_L - 1.0), Vector3(side * (from + count * step * 0.5), 2.52, -Room.HALF_L + 0.4), count * step * 0.5)
	P._baked[key] = _finish(st)
	return P._baked[key]


## One row of tiles from `a` (the ridge) down to `b` (the edge over the room), four overlapping.
static func _tile_row(st: SurfaceTool, gold: SurfaceTool, a: Vector3, b: Vector3, step: float, rng: RandomNumberGenerator) -> void:
	var d := b - a
	var fwd := d.normalized()
	var across := fwd.cross(Vector3.UP).normalized()
	var up := across.cross(fwd).normalized()
	var r := step * 0.36
	const SIDES := 4
	var segs := 4
	var base := JADE * (0.8 + 0.4 * rng.randf())
	for s in segs:
		var p0 := a + d * (float(s) / segs)
		var p1 := a + d * (float(s + 1) / segs + 0.015)
		var col := base * (0.86 + 0.28 * rng.randf())
		col.a = 1.0
		for k in SIDES:
			var a0 := PI * k / SIDES
			var a1 := PI * (k + 1) / SIDES
			var n0 := across * cos(a0) + up * sin(a0)
			var n1 := across * cos(a1) + up * sin(a1)
			# each tile flares a little at its lower end and lies over the next
			var q := [p0 + n0 * r * 0.9, p0 + n1 * r * 0.9, p1 + n1 * r * 1.12, p1 + n0 * r * 1.12]
			var nn := [n0, n1, n1, n0]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(col * (0.72 if j < 2 else 1.18))
				st.set_normal(nn[j])
				st.add_vertex(q[j])
	# the channel between the rows
	var chan := base * 0.4
	chan.a = 1.0
	var h := across * step * 0.5
	for j in [a - h, a + h, b + h, a - h, b + h, b - h]:
		st.set_color(chan)
		st.set_normal(up)
		st.add_vertex(j)
	# the gold disc at its end
	var c := b + d.normalized() * 0.04 + up * r * 0.2
	for k in 8:
		var a0 := TAU * k / 8.0
		var a1 := TAU * (k + 1) / 8.0
		for j in [c + fwd * 0.03, c + (across * cos(a1) + up * sin(a1)) * r * 1.1, c + (across * cos(a0) + up * sin(a0)) * r * 1.1]:
			gold.set_normal((fwd + up * 0.4).normalized())
			gold.add_vertex(j)


static func _slab(st: SurfaceTool, a: Vector3, b: Vector3, half: float) -> void:
	var across := (b - a).normalized().cross(Vector3.UP).normalized() * half
	var fwd := (b - a).normalized()
	var drop := Vector3(0, -0.12, 0)
	var q := [b - across, b + across, b + across + drop, b - across + drop]
	for j in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
		st.set_normal(fwd)
		st.add_vertex(q[j])


## The city far below: dark roofs in blocks, warm lights in the streets between them.
static func _city() -> ShaderMaterial:
	if not _mats.has("city"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec4 haze : source_color = vec4(0.153, 0.175, 0.27, 0.6);   // what the far roofs fade into, and how much
varying vec2 p;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 q = mat2(vec2(0.97, 0.24), vec2(-0.24, 0.97)) * p;
	vec2 b = q / vec2(5.2, 4.1);
	b.x += h(vec2(floor(b.y), 3.0));
	vec2 id = floor(b);
	vec2 f = fract(b);
	float r = h(id);
	vec2 e = min(f, 1.0 - f) * vec2(5.2, 4.1);
	float edge = min(e.x, e.y);
	float street = 1.0 - smoothstep(0.35, 0.5, edge);
	// each roof: two slopes and a ridge, ribbed with tiles
	bool turn = r > 0.5;
	float s = turn ? f.x : f.y;
	float along = turn ? q.y : q.x;
	float slope = s < 0.5 ? 1.0 : 0.55;
	vec3 roof = mix(vec3(0.035, 0.055, 0.1), vec3(0.05, 0.085, 0.095), h(id + 4.0)) * slope;
	roof *= 0.8 + 0.3 * step(0.5, fract(along * 2.2));
	roof += vec3(0.05, 0.06, 0.1) * (1.0 - smoothstep(0.0, 0.03, abs(s - 0.5)));
	vec3 c = mix(roof, vec3(0.05, 0.022, 0.016), street);
	// lanterns strung along the streets
	vec2 g = q * 1.15;
	vec2 gi = floor(g);
	vec2 gf = fract(g) - 0.5 - (vec2(h(gi), h(gi + 9.0)) - 0.5) * 0.5;
	float tw = 0.75 + 0.25 * sin(TIME * (0.8 + h(gi)) + h(gi + 2.0) * 40.0);
	float near = 1.0 - smoothstep(0.55, 1.1, edge);
	float dot_ = exp(-dot(gf, gf) * 70.0) * step(0.35, h(gi + 5.0)) * near;
	c += vec3(1.0, 0.42, 0.12) * (dot_ * 1.3 + exp(-dot(gf, gf) * 9.0) * near * 0.12) * tw;
	// a window lit here and there under the eaves
	c += vec3(0.9, 0.5, 0.2) * step(0.93, h(floor(q * 2.0))) * (1.0 - street) * near * 0.35;
	float far = smoothstep(6.0, 60.0, length(p));
	ALBEDO = mix(c * 0.8, haze.rgb, far * haze.a);
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats["city"] = m
	return _mats["city"]


## A roofed gate over the way out: tiled eaves turned up at the ends on two lacquered posts, the
## dragon's skull-faced plaque under them and a great lantern hung on each side.
static func gate(door: Node3D) -> void:
	var lac := U.mat(Color(0.36, 0.045, 0.035), 0.5)
	var gold := U.mat(GOLD, 0.45)
	var half := Room.DOOR_HALF + 1.05
	for side: float in [-1.0, 1.0]:
		var px := side * (Room.DOOR_HALF + 0.24)
		U.cylinder(door, 0.26, 3.3, lac, Vector3(px, 0.0, 0.2))
		U.cylinder(door, 0.34, 0.3, U.mat(Color(0.2, 0.21, 0.29), 0.8), Vector3(px, 0.0, 0.2))
		for y: float in [0.34, 2.7]:
			U.cylinder(door, 0.285, 0.09, gold, Vector3(px, y, 0.2))
		put(door, "SmallLantern", Vector3(side * (Room.DOOR_HALF + 0.62), 2.62, 0.62), 1.75).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	U.box(door, Vector3(half * 2.0 - 0.3, 0.26, 0.4), lac, Vector3(0, 2.92, 0.22))
	U.box(door, Vector3(half * 2.0 - 0.2, 0.05, 0.44), gold, Vector3(0, 3.07, 0.22))
	# the plaque: a skull on dark lacquer in a gold frame
	U.box(door, Vector3(0.98, 0.62, 0.08), gold, Vector3(0, 2.98, 0.5)).rotation.x = -0.35
	U.box(door, Vector3(0.88, 0.52, 0.1), U.mat(Color(0.05, 0.06, 0.12), 0.5), Vector3(0, 2.98, 0.505)).rotation.x = -0.35
	var bone := U.mat(Color(0.88, 0.82, 0.68), 0.6)
	var dark := U.mat(Color(0.05, 0.03, 0.04), 0.9)
	U.sphere(door, 0.17, bone, Vector3(0, 3.05, 0.56))
	U.box(door, Vector3(0.17, 0.11, 0.1), bone, Vector3(0, 2.88, 0.62))
	for ex: float in [-0.065, 0.065]:
		U.sphere(door, 0.05, dark, Vector3(ex, 3.06, 0.71))
	var mi := MeshInstance3D.new()
	mi.mesh = _gate_roof(half)
	mi.set_meta("batch", true)
	door.add_child(mi)


static func _gate_roof(half: float) -> ArrayMesh:
	if P._baked.has("roof_gate"):
		return P._baked["roof_gate"]
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var step := 0.32
	var n := int(half * 2.0 / step)
	for i in n:
		var x := -half + (i + 0.5) * (half * 2.0 / n)
		var up := pow(absf(x) / half, 3.0) * 0.42   # the ends turn up
		_tile_row(st[0], st[1], Vector3(x, 3.95 + up, -0.55), Vector3(x, 3.28 + up, 0.86), step, rng)
	_slab(st[2], Vector3(0, 3.86, -0.55), Vector3(0, 3.2, 0.8), half * 0.8)
	# the ridge, with a gold horn at each end
	var parts := []
	var gold := U.mat(GOLD * 0.8, 0.45)
	parts.append([P._cube(), P._xf(Vector3(0, 4.02, -0.58), Vector3(half * 1.5, 0.2, 0.2)), U.mat(Color(0.1, 0.035, 0.03), 0.7)])
	for side: float in [-1.0, 1.0]:
		parts.append([P._cone(0.0, 0.13, 0.7, 6), P._xf(Vector3(side * half * 0.92, 4.36, -0.58), Vector3.ONE, Basis(Vector3.BACK, -side * 0.75)), gold])
	var out := _finish(st)
	for part in parts:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.append_from(part[0], 0, part[1])
		s.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, part[2])
	P._baked["roof_gate"] = out
	return out


## The near edge of the roof, along the bottom of the screen (NearDress._frame).
static func near_eave(half: float) -> ArrayMesh:
	var key := "roof_near%.1f" % half
	if P._baked.has(key):
		return P._baked[key]
	var st := _begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var step := 0.42
	var n := int(half * 2.0 / step)
	for i in n:
		var x := -half + (i + 0.5) * step
		_tile_row(st[0], st[1], Vector3(x, 0.4, -0.5), Vector3(x, -0.12, 0.62), step, rng)
	_slab(st[2], Vector3(0, 0.3, -0.5), Vector3(0, -0.2, 0.6), half)
	P._baked[key] = _finish(st)
	return P._baked[key]


static func _begin() -> Array[SurfaceTool]:
	var out: Array[SurfaceTool] = []
	for i in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		out.append(st)
	return out


## Tiles, gold discs and the red board under them, as one mesh.
static func _finish(st: Array[SurfaceTool]) -> ArrayMesh:
	if not _mats.has("glaze"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.38
		m.metallic_specular = 0.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED   # (the near eave shows the channels from behind)
		_mats["glaze"] = m
	var out := ArrayMesh.new()
	st[0].commit(out)
	out.surface_set_material(0, _mats["glaze"])
	st[1].commit(out)
	out.surface_set_material(1, U.mat(GOLD * 0.8, 0.45))
	st[2].commit(out)
	out.surface_set_material(2, U.mat(Color(0.2, 0.035, 0.03), 0.7))
	return out


## Things left along the side walls between the lanterns (as Props._dress_kit does elsewhere).
static func sides(room: Room, layout: Array) -> void:
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var col := 0 if s == 0 else Room.cols - 1
		var zs := Room.along(P.KIT_Z)
		for i in zs.size():
			var z: float = zs[i]
			var row := roundi(z / Room.CELL + (Room.rows - 1) * 0.5)
			var line: String = layout[row] if row >= 0 and row < layout.size() else ""
			if (col < line.length() and line[col] != ".") or not room.leaves_gap(Vector3(side * Room.HALF_W, 0, z), 0.7):
				continue
			var n := P._place(room, Vector3(side * (Room.HALF_W - 0.45), 0, z), false)
			match (i + s * 2) % 4:
				0, 2:
					put(n, "Rockets", Vector3.ZERO, 0.95, randf_range(-0.5, 0.5))
				1:
					put(n, "BigLantern", Vector3.ZERO, 0.62)
					P._glow_pool(n, 2.0, Color(1.0, 0.55, 0.2, 0.3))
				3:
					put(n, "Drum", Vector3.ZERO, 0.7, side * -0.5)
			room._add_obstacle(Vector3(side * Room.HALF_W, 0, z), 0.72)


# ---------------------------------------------------------------- small things on the floor

## Paper scraps, burnt-out crackers and petals (Props._scatter_piece).
static func scrap(parts: Array, p: Vector3, yaw: Basis, rng: RandomNumberGenerator) -> void:
	var pick := rng.randf()
	if pick < 0.5:
		var m := U.mat([Color(0.42, 0.07, 0.05), Color(0.5, 0.33, 0.12), Color(0.34, 0.3, 0.26)][rng.randi() % 3], 0.9)
		for i in 4:
			var at := p + Vector3(rng.randf_range(-0.28, 0.28), 0.015, rng.randf_range(-0.28, 0.28))
			parts.append([P._cube(), P._xf(at, Vector3(0.09, 0.008, 0.055), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))), m])
	else:
		# spent firecrackers on a bit of fuse
		var red := U.mat(Color(0.4, 0.06, 0.05), 0.8)
		var tip := U.mat(Color(0.5, 0.36, 0.14), 0.6)
		for i in 3:
			var at := p + yaw * Vector3(0.09 * i - 0.09, 0.035, 0.05 * (i % 2))
			var b := yaw * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
			parts.append([P._cone(0.03, 0.03, 0.16, 6), P._xf(at, Vector3.ONE, b), red])
			parts.append([P._cone(0.032, 0.032, 0.02, 6), P._xf(at + b * Vector3(0, 0.08, 0), Vector3.ONE, b), tip])


## A little heap of lanterns taken down, for the middle of the room.
static func rocket_crate(n: Node3D, k: float) -> void:
	put(n, "Rockets", Vector3.ZERO, k, randf_range(-0.6, 0.6)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The gap between two houses (a rooftop's pit): strings of little lanterns hung across it,
## one under the other, over the lit street far below.
static func gap(root: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var across := r.size.x <= r.size.y   # (the strings run the short way)
	var span := r.size.x if across else r.size.y
	var run := r.size.y if across else r.size.x
	var n := clampi(roundi(run / 0.95), 1, 6)
	for i in n:
		var at := (i + 0.5) / n * run
		var each := clampi(roundi(span / 0.62), 2, 6)
		for k in each:
			var u := (k + 0.5) / each
			var sag := 0.16 - 0.30 * 4.0 * u * (1.0 - u)
			var p := Vector3(r.position.x + u * span, sag, r.position.y + at) if across else Vector3(r.position.x + at, sag, r.position.y + u * span)
			put(root, "SmallLantern", p + Vector3(0, 0, rng.randf_range(-0.06, 0.06)), rng.randf_range(0.8, 1.05), rng.randf() * TAU).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
