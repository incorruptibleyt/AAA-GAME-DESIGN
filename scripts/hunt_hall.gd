class_name HuntHall
extends RefCounted
## The Wildwood (Hunter's Week, build 984). Jesse, Dec 30 2026, "Both, home screen first": the
## second half is Hunter's Week as an event of its own, as the Bone Feast became. The long hall
## of every floor of its runs is a haunted wood that grew into the crypt: moss, fallen leaves
## and hoofprints underfoot, roots through the walls, foxfire, and trees. At the far end stands
## the Bone Stag (enemies/bone_stag.gd). It charges in a straight line; a tree in its way
## catches its antlers, and that is when you have it. Every tree it hits comes down.
##
## While `active`, Floors.current() is this place's own look; the skeletons, their strength
## and the floor's boss stay the crypt's.

const LongFloor := preload("res://scripts/long_floor.gd")
const DIR := "res://art/original/hunt/%s"
## Layout marks of this hall's own (Room._read_layout hands them to piece()).
const TREE := "5"
const STONE := "6"
const GREEN := "7"     # ferns, foxfire or a drift of leaves: nothing that stops anyone
const STAG := "8"

## The hall, far part first: the stag's clearing before the way out, standing stones round it;
## then the gate; then the near wood. "m" marks where the crypt's skeletons stand.
const FAR := [
	"7.......7",
	"..6...6..",
	"7...8...7",
	".5.....5.",
	"m.......m",
	"...5...7.",
	"m.....5.m",
	".7.......",
	".5..m..5.",
	"m.......m",
	"7.m...m.7",
	".........",
]
const NEAR := [
	"m...m...m",
	".5.....5.",
	"..m...m..",
	"7.......7",
	"....5....",
	"7........",
	".5.....5.",
	"m...m...m",
	".......7.",
	"..5......",
	"7.....6..",
	".........",
	".........",
]

const TREE_R := 0.5          # how wide a trunk is to walkers and shots, in metres from its middle
const AIM := 13.0            # seconds of this hero's blows the stag is worth
const WAVES := [2, 4]        # fewest and most waves past the gate while it lives
const PACK := 3              # skeletons in each of them
const MINT := Color(0.45, 1.0, 0.72)

static var active := false
static var _parts := {}
static var _mats := {}

static var _run_n := -2      # the light event asked about last, and whether it was Hunter's Week
static var _run_hunt := false

## Whether this run is a Hunter's Week run.
static func due() -> bool:
	if Game.light != _run_n:
		_run_n = Game.light
		_run_hunt = _run_n >= 0 and str(LightEvents.get_n(_run_n).get("id", "")) == "hunters_week"
	return _run_hunt


## Whether Hunter's Week is on today.
static func live() -> bool:
	return str(LightEvents.current().get("id", "")) == "hunters_week"


static func open(on: bool) -> void:
	active = on
	HuntTree.all.clear()


## A teal night, foxfire, and the last orange leaves of the year coming down.
const LOOK := {"name": "The Wildwood", "wisp": Color(0.5, 1.0, 0.75), "floor": Color(1.0, 1.0, 1.0),
	"grout": Color(0.02, 0.025, 0.02), "grime": Color(0.13, 0.1, 0.06), "grime_amount": 0.3,
	"patch_tint": Color(0.9, 1.0, 0.95), "patch_rough": 0.7,
	"wall": Color(0.1, 0.13, 0.12), "trim": Color(0.12, 0.17, 0.14),
	"ambient": Color(0.2, 0.3, 0.34), "fog": Color(0.025, 0.07, 0.075), "background": Color(0.008, 0.026, 0.03),
	"moon": Color(0.72, 0.95, 1.0), "torch": Color(0.5, 1.0, 0.68), "torch_energy": 1.35, "pool": 0.9,
	"motes": [Color(1.0, 0.55, 0.18, 0.95), Color(0.85, 0.3, 0.1, 0.7)], "motes_fall": true, "motes_size": 0.8,
	"banner": Color(0.6, 1.0, 0.72), "floor_style": 16, "props": "hunt", "pillar": "stone",
	"light": [1.2, 1.4, 0.0, 0.0], "cover": "bone"}


## The hall's layout with the skeletons that `far` and `near` (the floor's own two layouts)
## would have had, so the wood is as hard as the floor's usual hall.
static func layout(far: Array, near: Array) -> Array:
	var out := FeastHall._seat(FAR, LongFloor.kinds(far))
	out.append(LongFloor.GATE)
	out.append_array(FeastHall._seat(NEAR, LongFloor.kinds(near)))
	return out


# ---------------------------------------------------------------- pieces

static func part(name: String, file := "wood") -> ArrayMesh:
	if not _parts.has(name):
		var root: Node = (load(DIR % (file + ".glb")) as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_parts[str(m.name)] = m.mesh
		root.free()
	return _parts.get(name)


static func sheet(file := "wood") -> StandardMaterial3D:
	if not _mats.has(file):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR % (file + "_diffuse.webp"))
		m.normal_enabled = true
		m.normal_texture = load(DIR % (file + "_normal.webp"))
		m.roughness = 0.75
		m.metallic_specular = 0.35
		m.emission_enabled = true
		m.emission_texture = load(DIR % (file + "_glow.webp"))
		m.emission_energy_multiplier = 1.3
		if file == "wood":
			m.albedo_color = Color(0.86, 0.88, 0.9)   # (a step back from the fight in front of it)
		if file == "pack":
			m.emission_energy_multiplier = 2.2   # (the prey is lit: it has to be found in a crowd)
			m.albedo_color = Color(1.1, 1.07, 1.0)
		_mats[file] = m
	return _mats[file]


## The hounds keep their own colours (pale fur, dark ears, a gold collar), lit from inside,
## and thin out toward the floor.
const HOUND := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lit : source_color, filter_linear_mipmap;
uniform float foot = 0.5;      // it thins out below this height
varying float high;
void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float top = 0.62 + 0.38 * dot(NORMAL, up);
	ALBEDO = texture(skin, UV).rgb * vec3(0.72, 1.0, 0.92) * top + texture(lit, UV).rgb * 0.9 + vec3(0.1, 0.75, 0.52) * rim * rim;
	ALPHA = (0.86 + 0.14 * rim) * smoothstep(-0.05, foot, high + 0.05 * sin(TIME * 5.0 + high * 9.0));
}
"""

static var _ghost: ShaderMaterial
static var _hound: ShaderMaterial
static var _gold: StandardMaterial3D

## What the wood's ghosts are made of (the herd, the hounds, the stag's ghost antlers): light
## at the edges, next to nothing in the middle.
static func ghost_mat(hound := false) -> ShaderMaterial:
	if hound:
		if _hound == null:
			var hs := Shader.new()
			hs.code = HOUND
			_hound = ShaderMaterial.new()
			_hound.shader = hs
			_hound.render_priority = 2
			_hound.set_shader_parameter("skin", load(DIR % "pack_diffuse.webp"))
			_hound.set_shader_parameter("lit", load(DIR % "pack_glow.webp"))
		return _hound
	if _ghost == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 ink = vec3(0.3, 1.0, 0.68);
uniform float power = 1.0;
varying float hi;
void vertex() {
	hi = VERTEX.y;
}
void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float wave = 0.82 + 0.18 * sin(hi * 9.0 - TIME * 7.0);
	ALBEDO = ink * (0.16 + 1.15 * rim * rim) * wave;
	ALPHA = clamp(power, 0.0, 1.0);
}
"""
		_ghost = ShaderMaterial.new()
		_ghost.shader = sh
		_ghost.render_priority = 3
	return _ghost


## The antlers of a trophy: gold, and lit.
static func gold_mat() -> StandardMaterial3D:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.albedo_color = Color(1.0, 0.74, 0.25)
		_gold.roughness = 0.35
		_gold.emission_enabled = true
		_gold.emission = Color(1.0, 0.62, 0.15)
		_gold.emission_energy_multiplier = 0.9
	return _gold


## Back at the title: the art goes once the event is over.
static func forget() -> void:
	if live():
		return
	_parts.clear()
	_mats.clear()
	_ghost = null
	_hound = null
	_gold = null
	TavernHunt.forget()


static func put(parent: Node3D, name: String, at := Vector3.ZERO, k := 1.0, turn := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = part(name)
	mi.material_override = sheet()
	mi.position = at
	mi.rotation.y = turn
	mi.scale = Vector3.ONE * k
	mi.set_meta("batch", true)
	parent.add_child(mi)
	return mi


static func _rng(p: Vector3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.floor_num, roundi(p.x * 10.0), roundi(p.z * 10.0)])
	return rng


## One cell of the layout with a mark of this hall's own.
static func piece(room: Room, ch: String, row: int, col: int) -> void:
	var p := Room.cell_to_world(col, row)
	var rng := _rng(p)
	match ch:
		TREE:
			var t := HuntTree.new()
			t.position = p + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			t.turn = rng.randf() * TAU
			t.big = rng.randf_range(0.94, 1.1)
			room.add_child(t)
			t.plant(room)
		STONE:
			put(room, "WStone", p, 1.15, rng.randf_range(-0.3, 0.3))
			Props._glow_pool(FeastHall._spot(room, p + Vector3(0, 0, 0.5)), 1.8, Color(0.3, 1.0, 0.65, 0.22))
			room._add_obstacle(p, 0.5, "round", 1.8)
		GREEN:
			var what: String = ["WFern", "WShroom", "WLeaves", "WFern"][rng.randi() % 4]
			put(room, what, p + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), rng.randf_range(0.85, 1.15), rng.randf() * TAU)
			if what == "WShroom":
				Props._glow_pool(FeastHall._spot(room, p), 1.9, Color(0.3, 1.0, 0.65, 0.3))
		STAG:
			if Game.state != Game.State.TITLE:
				BoneStag.wait_at(room, p)


## The walls and what grows along them (Props.dress hands the whole room over).
static func dress(room: Room) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Game.floor_num * 977 + 11
	for side: float in [-1.0, 1.0]:
		for z: float in Room.along(Props.WALL_Z):
			put(room, "WWall", Vector3(side * (Room.HALF_W - 0.02), 0.0, z + rng.randf_range(-0.4, 0.4)), rng.randf_range(1.0, 1.15), -side * PI * 0.5)
	for x: float in [-3.7, 3.7]:
		put(room, "WWall", Vector3(x, 0.0, -Room.HALF_L + 0.03), 1.15)
	# ferns, foxfire and leaves blown up against the walls
	var n := roundi(Room.HALF_L * 1.5)
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(Room.HALF_W - 0.8, Room.HALF_W - 0.35), 0, lerpf(-Room.HALF_L + 0.8, Room.HALF_L - 1.2, (i + rng.randf()) / n))
		if not room.is_walkable(Vector3(clampf(p.x, -Room.HALF_W + 0.5, Room.HALF_W - 0.5), 0, p.z), 0.35):
			continue
		var what: String = ["WFern", "WLeaves", "WFern", "WShroom", "WLeaves"][i % 5]
		put(room, what, p, rng.randf_range(0.7, 1.0), rng.randf() * TAU)
		if what == "WShroom":
			Props._glow_pool(FeastHall._spot(room, p), 1.6, Color(0.3, 1.0, 0.65, 0.26))
	# the hunters' lanterns, left burning: one each side in each half
	for z: float in [-Room.HALF_L * 0.62, -Room.HALF_L * 0.2, Room.HALF_L * 0.3, Room.HALF_L * 0.74]:
		var side := 1.0 if (roundi(z) & 1) == 0 else -1.0
		var p := Vector3(side * (Room.HALF_W - 0.5), 0, z)
		if room.is_walkable(p, 0.3):
			put(room, "WLantern", p, 1.05, 0.0 if side > 0.0 else PI)
			Props._glow_pool(FeastHall._spot(room, p + Vector3(-side * 0.4, 0, 0)), 3.0, Color(1.0, 0.62, 0.25, 0.3))


## Draws one of each thing the wood shows for the first time (warmup.gd), at three spots.
static func warm(holder: Node3D, at: Array) -> void:
	for i in 3:
		put(holder, ["WTrunk", "WStone", "WWall"][i], (at[i] as Vector3) + Vector3(0, 0, 0.3), 0.35)
	U.floor_quad(holder, Vector2(1, 1), Room._floor_material(LOOK), (at[0] as Vector3) + Vector3(0, 0.02, 0.6))
	U.box(holder, Vector3(0.6, 0.6, 0.6), Room._wall_material(LOOK, U.mat(Color.GRAY)), (at[2] as Vector3) + Vector3(0.6, 0.3, 0.6))
	var g := MeshInstance3D.new()
	g.mesh = part("SAnt", "stag")
	g.material_override = ghost_mat()
	g.position = (at[1] as Vector3) + Vector3(0.5, 0, 0.5)
	g.scale = Vector3.ONE * 0.4
	holder.add_child(g)
	# the horn's: a Jackalope, a hound, a trophy
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = part(["JHead", "DHead", "SAnt"][i], "stag" if i == 2 else "pack")
		m.material_override = [sheet("pack"), ghost_mat(true), gold_mat()][i]
		m.position = (at[i] as Vector3) + Vector3(-0.5, 0.2, 0.5)
		m.scale = Vector3.ONE * 0.4
		holder.add_child(m)
