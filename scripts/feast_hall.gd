class_name FeastHall
extends RefCounted
## The Feast Hall (Bone Feast, build 973). Jesse, Dec 25 2026: "What kinda of improvements can
## we make to ... the current event", and the pick "All three, in that order"; this is the
## first. A Bone Feast run looked like any other run. Now the long hall of every floor is a
## banquet: oak planks and a burgundy runner, a long table laid with roasts and cakes, kegs
## and stew pots, and at the head of it the Glutton (enemies/glutton.gd), who eats the
## skeletons you fell and grows, until you stop him.
##
## While `active`, Floors.current() is this place's own look; the skeletons, their strength
## and the floor's boss stay the crypt's. The table and the kegs stop walkers; shots fly over
## the table.

const LongFloor := preload("res://scripts/long_floor.gd")
const DIR := "res://art/original/feast/%s"
## Layout marks of this hall's own (Room._read_layout hands them to piece()).
const TABLE := "1"
const KEGS := "2"
const POT := "3"
const THRONE := "4"
const MARKS := "1234"

## The hall, far part first: the high table with the throne at its head, then the gate, then
## two long tables with the way in between them. "m" marks where the crypt's skeletons stand.
const FAR := [
	"2.......2",
	".........",
	"....4....",
	"....1....",
	"m...1...m",
	"....1....",
	"....1....",
	".m.....m.",
	".........",
	"m.......m",
	"3..m.m..3",
	".........",
]
const NEAR := [
	"m...m...m",
	".........",
	"..m...m..",
	"2.......2",
	"..1...1..",
	"..1...1..",
	"..1...1..",
	"m...m...m",
	".........",
	"3.......3",
	".........",
	".........",
	".........",
]

const HALF_TABLE := 0.92     # half the table's width with its chairs, in metres
const HEAPS := 5             # bones lying about at once
const HEAP_COINS := 2
const AIM := 13.0            # seconds of this hero's blows he is worth (his servants take their share too)
const WAVES := [2, 5]        # fewest and most waves past the gate while he lives
const PACK := 4              # skeletons in each of them

static var active := false
static var glutton: Glutton = null   # him, once the gate has opened
static var _parts := {}
static var _mats := {}


static var _run_n := -2      # the light event asked about last, and whether it was Bone Feast
static var _run_feast := false

## Whether this run is a Bone Feast run (its long hall is a feast, its skeletons drop dishes).
static func due() -> bool:
	if Game.light != _run_n:
		_run_n = Game.light
		_run_feast = _run_n >= 0 and str(LightEvents.get_n(_run_n).get("id", "")) == "bone_feast"
	return _run_feast


## Whether Bone Feast is on today.
static func live() -> bool:
	return str(LightEvents.current().get("id", "")) == "bone_feast"


## The next room is the feast (or is not): its look stands in for the crypt's.
static func open(on: bool) -> void:
	active = on
	glutton = null
	Floors.own = LOOK if on else {}


## Oak, burgundy and gold by firelight.
const LOOK := {"name": "Feast Hall", "wisp": Color(1.0, 0.8, 0.5), "floor": Color(1.0, 1.0, 1.0),
	"grout": Color(0.035, 0.02, 0.014), "grime": Color(0.22, 0.13, 0.08), "grime_amount": 0.35,
	"patch_tint": Color(1.0, 0.93, 0.86), "patch_rough": 0.5,
	"wall": Color(0.2, 0.1, 0.07), "trim": Color(0.25, 0.15, 0.085),
	"ambient": Color(0.27, 0.24, 0.35), "fog": Color(0.07, 0.035, 0.035), "background": Color(0.03, 0.013, 0.016),
	"moon": Color(1.0, 0.86, 0.72), "torch": Color(1.0, 0.68, 0.4), "torch_energy": 1.5, "pool": 1.0,
	"motes": [Color(1.0, 0.78, 0.42, 0.55), Color(1.0, 0.6, 0.3, 0.3)], "motes_fall": false, "motes_size": 0.5,
	"banner": Color(1.0, 0.78, 0.36), "floor_style": 15, "props": "feast", "pillar": "feast",
	"light": [1.2, 1.45, 0.0, 0.0], "cover": "yule"}


## The hall's layout with the skeletons that `far` and `near` (the floor's own two layouts)
## would have had, so a feast is as hard as the floor's usual hall.
static func layout(far: Array, near: Array) -> Array:
	var out := _seat(FAR, LongFloor.kinds(far))
	out.append(LongFloor.GATE)
	out.append_array(_seat(NEAR, LongFloor.kinds(near)))
	return out


static func _seat(plan: Array, kinds: Array) -> Array:
	var left := kinds.duplicate()
	var out := []
	for row: String in plan:
		var line := ""
		for ch in row:
			line += ch if ch != "m" else (str(left.pop_front()) if not left.is_empty() else ".")
		out.append(line)
	return out


# ---------------------------------------------------------------- pieces

static func part(name: String, file := "feast") -> ArrayMesh:
	if not _parts.has(name):
		var root: Node = (load(DIR % (file + ".glb")) as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_parts[str(m.name)] = m.mesh
		root.free()
	return _parts.get(name)


static func sheet(file := "feast") -> StandardMaterial3D:
	if not _mats.has(file):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR % (file + "_diffuse.webp"))
		m.normal_enabled = true
		m.normal_texture = load(DIR % (file + "_normal.webp"))
		m.roughness = 0.6
		m.metallic_specular = 0.45
		m.emission_enabled = true
		m.emission_texture = load(DIR % (file + "_glow.webp"))
		m.emission_energy_multiplier = 1.2
		if file == "feast":
			m.albedo_color = Color(0.8, 0.77, 0.79)   # (a step back from the fight in front of it)
		_mats[file] = m
	return _mats[file]


## A dish on the floor of any room: as `sheet()`, a little brighter.
static func dish_mat() -> StandardMaterial3D:
	if not _mats.has("dish"):
		var m := sheet().duplicate() as StandardMaterial3D
		m.albedo_color = Color(1.12, 1.08, 1.02)
		_mats["dish"] = m
	return _mats["dish"]


## Back at the title: the crypt's own look again. The art goes once the event is over (kept
## until then: the first dish of a run must not wait for it to load).
static func forget() -> void:
	open(false)
	if live():
		return
	_parts.clear()
	_mats.clear()
	_post = null
	TavernFeast.forget()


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


## One cell of the layout with a mark of this hall's own.
static func piece(room: Room, ch: String, row: int, col: int, layout_rows: Array) -> void:
	var p := Room.cell_to_world(col, row)
	match ch:
		TABLE:
			if row > 0 and (layout_rows[row - 1] as String)[col] == TABLE:
				return   # (built once, from its far end)
			var end := row
			while end + 1 < layout_rows.size() and (layout_rows[end + 1] as String)[col] == TABLE:
				end += 1
			_table(room, p, end - row + 1, absf(p.x) < 0.1)
		KEGS:
			var side := signf(p.x)
			put(room, "FKegs", p + Vector3(side * 0.12, 0, 0), 1.05, -side * PI * 0.5)
			room._add_obstacle(p + Vector3(side * 0.2, 0, 0), 0.75, "round", 1.3)
		POT:
			var side := signf(p.x)
			put(room, "FPot", p + Vector3(side * 0.1, 0, 0), 1.1, randf() * TAU)
			Props._glow_pool(_spot(room, p), 2.6, Color(1.0, 0.45, 0.12, 0.3))
			room._add_obstacle(p + Vector3(side * 0.1, 0, 0), 0.6, "round", 1.1)
		THRONE:
			put(room, "FThrone", p + Vector3(0, 0, -0.35), 1.25)
			room._add_obstacle(p + Vector3(0, 0, -0.35), 0.75, "round", 2.6)
			if Game.state != Game.State.TITLE:
				Glutton.seat(room, p + Vector3(0, 0, 0.35))


static var _post: ArrayMesh

## The hall's pillar: an oak post on a stone foot, bound with gold, a burgundy sash round it.
static func post() -> ArrayMesh:
	if _post != null:
		return _post
	var oak := U.mat(Color(0.23, 0.125, 0.065), 0.7)
	var stone := U.mat(Color(0.25, 0.2, 0.2), 0.9)
	var gold := U.mat(Color(0.66, 0.45, 0.17), 0.35)
	var cloth := U.mat(Color(0.34, 0.035, 0.075), 0.95)
	var h := Room.WALL_H + 0.4
	var turn := Basis(Vector3.UP, PI / 8)
	var parts := []
	parts.append([Props._cube(), Props._xf(Vector3(0, 0.14, 0), Vector3(1.14, 0.28, 1.14)), stone])
	parts.append([Props._cone(0.42, 0.52, 0.22, 8), Props._xf(Vector3(0, 0.39, 0), Vector3.ONE, turn), gold])
	parts.append([Props._cone(0.34, 0.37, h - 0.7, 8), Props._xf(Vector3(0, h * 0.5 + 0.05, 0), Vector3.ONE, turn), oak])
	for y: float in [0.95, 1.62]:
		parts.append([Props._cone(0.4, 0.4, 0.07, 8), Props._xf(Vector3(0, y, 0), Vector3.ONE, turn), gold])
	parts.append([Props._cone(0.43, 0.39, 0.34, 12), Props._xf(Vector3(0, 1.84, 0), Vector3.ONE), cloth])
	parts.append([Props._cone(0.39, 0.45, 0.14, 12), Props._xf(Vector3(0, 1.6, 0), Vector3.ONE), cloth])
	for i in 4:
		# (the sash's tails, one down each side)
		var b := Basis(Vector3.UP, TAU * i / 4.0 + 0.4)
		parts.append([Props._cube(), Props._xf(b * Vector3(0, 1.3, 0.42), Vector3(0.17, 0.62, 0.04), b), cloth])
		parts.append([Props._cube(), Props._xf(b * Vector3(0, 0.98, 0.425), Vector3(0.19, 0.05, 0.05), b), gold])
	parts.append([Props._cone(0.56, 0.38, 0.24, 8), Props._xf(Vector3(0, h - 0.2, 0), Vector3.ONE, turn), gold])
	parts.append([Props._cube(), Props._xf(Vector3(0, h - 0.03, 0), Vector3(1.0, 0.1, 1.0)), oak])
	_post = Props._bake(parts)
	return _post


static func _spot(room: Room, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	room.add_child(n)
	return n


## A table `n` cells long from the cell at `p` towards the camera, laid for a feast, with
## chairs down both sides. The high table's food is bigger.
static func _table(room: Room, p: Vector3, n: int, high: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Game.floor_num, n, roundi(p.x * 10.0), roundi(p.z * 10.0)])
	var c := Room.CELL
	for i in n:
		put(room, "FTable", p + Vector3(0, 0, i * c))
	put(room, "FTableEnd", p + Vector3(0, 0, -c * 0.5))
	put(room, "FTableEnd", p + Vector3(0, 0, (n - 0.5) * c), 1.0, PI)
	var long := n * c
	var z0 := p.z - c * 0.5
	var top := 0.8
	# the big dishes down the middle, a candle stand between each two
	var dishes := ["FRoast", "FCake", "FRoast", "FCheese", "FCake", "FBread"] if high else ["FBread", "FRoast", "FCheese", "FCake"]
	var from := rng.randi() % dishes.size()
	var count := maxi(2, roundi(long / 1.55))
	for i in count:
		var z := z0 + long * (i + 0.5) / count
		var dish: String = dishes[(from + i) % dishes.size()]
		put(room, dish, Vector3(p.x + rng.randf_range(-0.08, 0.08), top, z), 1.0 if high else 0.85, rng.randf() * TAU)
		if i > 0:
			put(room, "FCandle", Vector3(p.x + rng.randf_range(-0.05, 0.05), top, z0 + long * float(i) / count), 0.8, rng.randf() * PI)
	# a place laid at every chair
	var seats := roundi(long / 0.95)
	for i in seats:
		var z := z0 + long * (i + 0.5) / seats
		for side: float in [-1.0, 1.0]:
			put(room, "FPlate", Vector3(p.x + side * 0.46, top, z), 0.9, rng.randf() * TAU)
			if rng.randf() < 0.6:
				put(room, "FGoblet", Vector3(p.x + side * 0.42, top, z + 0.24), 0.9, rng.randf() * TAU)
			if rng.randf() < 0.86:
				var out := rng.randf_range(0.0, 0.1)
				put(room, "FChair", Vector3(p.x + side * (0.86 + out), 0, z), 1.0, -side * PI * 0.5 + rng.randf_range(-0.18, 0.18))
	# it stops walkers along straight edges, as a pit does, and shots fly over it
	room.pits.append(Rect2(p.x - HALF_TABLE, z0 - 0.35, HALF_TABLE * 2.0, long + 0.7))
	for i in n:
		room.obstacles.append({"pos": p + Vector3(0, 0, i * c), "r": 0.72, "shape": "box", "tall": 0.9, "pit": true})
	var glow := _spot(room, Vector3(p.x, 0, z0 + long * 0.5))
	for i in maxi(1, roundi(long / 2.4)):
		var s := _spot(room, Vector3(p.x, 0, z0 + long * (i + 0.5) / maxi(1, roundi(long / 2.4))))
		Props._glow_pool(s, 4.4, Color(1.0, 0.66, 0.3, 0.2))
	glow.queue_free()


## The walls and corners (Props.dress hands the whole room over).
static func dress(room: Room, _layout: Array) -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in Room.along(Props.WALL_Z):
			var b := put(room, "FBanner", Vector3(side * (Room.HALF_W - 0.03), 2.12, z), 1.05, -side * PI * 0.5)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-3.9, 3.9]:
		var b := put(room, "FBanner", Vector3(x, 2.2, -Room.HALF_L + 0.04), 1.2)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (bones and crumbs trodden into the boards along the walls)
	var rng := RandomNumberGenerator.new()
	rng.seed = Game.floor_num * 977 + 5
	for i in 9:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(4.6, 5.4), 0, rng.randf_range(-Room.HALF_L + 2.0, Room.HALF_L - 2.0))
		if room.is_walkable(p, 0.4):
			put(room, "FGoblet" if i % 3 == 0 else "FPlate", p + Vector3(0, 0.08 if i % 3 == 0 else 0.0, 0), 1.0, rng.randf() * TAU).rotation.z = PI * 0.5 if i % 3 == 0 else 0.0


# ---------------------------------------------------------------- the fight

## The gate opened: he leaves the table and lands on its near side, between it and the hero.
## `rate`: the damage a second this hero dealt in the hall's near part. He is as tough as that
## hero needs for the fight to last, as a boss's armor is (boss_armor.gd): never a two-second
## foe for a strong hero, nor a five-minute one for a weak one.
static func begin(room: Room, rate: float) -> void:
	var from := Room.cell_to_world(4, 2) + Vector3(0, 0, 0.35)
	var seated := room.get_node_or_null("GluttonSeat")
	if seated != null:
		from = (seated as Node3D).global_position
		seated.queue_free()
	var g := Game.spawn_enemy("E", from) as Glutton
	glutton = g
	if g._bar != null:
		g._bar.queue_free()   # (his health is at the top of the screen)
		g._bar = null
	g.fit(rate * AIM * (0.8 if Game.newcomer_mult() < 1.0 else 1.0))
	var x := clampf(Game.hero.global_position.x, -2.0, 2.0) if Game.hero else 0.0
	var z: float = room.gate_z() - 3.4
	if Game.hero:
		z = maxf(z, minf(Game.hero.global_position.z - 5.2, Room.HALF_L - 6.0))   # (in front of a hero who hangs back)
	g.leap_in(Vector3(x, 0, z))
	Game.show_mini_foe(g)
	Game.hud.banner("THE GLUTTON", Color(1.0, 0.72, 0.32))


## Whether another wave of his servants should come after this one (the `n`th past the gate).
static func more(n: int) -> bool:
	return n < WAVES[0] or (n < WAVES[1] and is_instance_valid(glutton) and not glutton.dead)


# ---------------------------------------------------------------- the fallen

## A skeleton fell while the Glutton lives: its bones stay, for him or for you.
static func fell(e: Enemy) -> void:
	if not active or not is_instance_valid(glutton) or glutton.dead or e == glutton or e.is_boss or Room.current == null:
		return
	var p := Room.current.resolve_move(e.global_position, Vector3.ZERO, 0.55)
	if BoneHeap.all.size() >= HEAPS:
		return
	var h := BoneHeap.new()
	Room.current.add_child(h)
	h.global_position = Vector3(p.x, 0.0, p.z)


## Draws one of each thing the feast shows for the first time (warmup.gd), at three spots.
static func warm(holder: Node3D, at: Array) -> void:
	for i in 3:
		put(holder, ["FTable", "FRoast", "FThrone"][i], (at[i] as Vector3) + Vector3(0, 0, 0.3), 0.4)
	var mi := MeshInstance3D.new()
	mi.mesh = post()
	mi.scale = Vector3.ONE * 0.3
	holder.add_child(mi)
	mi.position = at[1]
	U.floor_quad(holder, Vector2(1, 1), Room._floor_material(LOOK), (at[0] as Vector3) + Vector3(0, 0.02, 0.6))
	U.box(holder, Vector3(0.6, 0.6, 0.6), Room._wall_material(LOOK, U.mat(Color.GRAY)), (at[2] as Vector3) + Vector3(0.6, 0.3, 0.6))
	var dish := put(holder, "FCake", (at[1] as Vector3) + Vector3(0.6, 0, 0.6), 0.4)
	dish.material_override = dish_mat()
	U.floor_quad(holder, Vector2(1, 1), BoneHeap._ring_mat(), (at[1] as Vector3) + Vector3(0, 0.05, 0.6))
