class_name BoneTavern
extends Node3D
## The Bone Tavern (Dec 21 2026, Jesse: "a hero sanctuary or home world that's interactive and
## like a place to chill, look at trophies"; "this room shouldn't be like the crypt floors, I
## want more immersion"; "it takes over the menu too"): a warm wooden inn at the top of the
## crypt stairs, where the title screen used to show a crypt room and the Skeleton King.
## Timber walls and plank floor, a stone hearth with a live fire, a bar with a skeleton barkeep,
## a window onto a night village in falling snow or rain, its sky following the phone's clock.
## Over the hearth hangs the trophy wall: one plaque for each boss, with the boss's own
## sculpted head on it once beaten (gold-rimmed if beaten without a hit, glowing if on Heroic)
## and an empty plaque, a goal, before. Each title button has its own door in the room (Jesse
## picked "doors and buttons both"): the crypt stairs for PLAY, the Heroes' and Armory's doors
## and the Modes door; tapping a door or its button sends the hero walking to it.
## Built round the hero's title spot (its origin), freed when a run starts (its sculpted heads
## hold textures a cheap phone needs in the crypt), built again back at the title.

const BACK := -5.0      # the back wall (the hero stands at the origin, the camera looks at -z)
const HALF_W := 6.2     # the side walls
const FRONT := 10.0
const HIGH := 7.8       # the walls (the title camera stands about 7 m up: there is no ceiling over it)

## The trophy wall: every boss in the order the crypt meets them, then the two event bosses.
const TROPHIES := ["K", "L", "C", "S", "P", "T", "M", "B", "F", "A", "Q", "Y"]
const SECTION := "trophies"
const HEAD_FILE := {"K": "", "L": "lich", "C": "cinder_colossus", "S": "sporemother", "P": "sand_pharaoh",
	"T": "tidecaller", "M": "crystal_tyrant", "B": "archivist", "F": "forgemaster", "A": "star_eater",
	"Q": "blood_queen", "Y": "krampus"}
## Each head's size on its plaque, by eye (the sculpts' heads differ a lot in size).
const HEAD_SIZE := {"K": 0.56, "C": 0.48, "S": 0.46, "M": 0.46, "F": 0.42, "Y": 0.5}
const HEAD_DEFAULT := 0.52
const HEAD_REACH := 0.36   # (the lower row: the name plate of the shield above starts at about 0.4)
const FLAG_BEATEN := 1
const FLAG_CLEAN := 2   # beaten without taking a hit in the fight
const FLAG_HEROIC := 4

## The doors: what each opens (Game reads `door_at`), where it stands, where the hero walks to.
## On a phone only about 5 m of the back wall is seen, so the Armory's and the Heroes' doors
## stand either side of the hearth, the crypt stairs (PLAY) are a trapdoor in the floor on the
## hero's left and the Modes are the notice board on their right, where the tavern pins up the
## day's other ways to play.
const DOORS := {
	"play": {"sign": "THE CRYPT", "at": Vector3(-1.8, 0, -1.0), "walk": Vector3(-1.8, 0, -1.0), "tap": 0.4},
	"armory": {"sign": "ARMORY", "at": Vector3(-1.8, 0, BACK), "walk": Vector3(-1.8, 0, BACK + 1.0), "tap": 1.0},
	"heroes": {"sign": "HEROES", "at": Vector3(1.8, 0, BACK), "walk": Vector3(1.8, 0, BACK + 1.0), "tap": 1.0},
	"modes": {"sign": "MODES", "at": Vector3(2.12, 0, -0.3), "walk": Vector3(1.7, 0, 0.0), "tap": 1.0},   # (19zj: was 1.82, -0.45, over the Heroes' doorway)
}
const DOOR_W := 0.92
const DOOR_H := 1.85

static var _shader_surface: Shader
static var _shader_window: Shader

var _fire_light: OmniLight3D
var _fire_glow: OmniLight3D
var _candles: Array[OmniLight3D] = []
var _window_mat: ShaderMaterial
var _crypt_light: OmniLight3D
var _crypt: Node3D
var _floor_parts: Array[MeshInstance3D] = []
var _hole_set := false
var _hole_size := Vector2(HOLE_W, HOLE_D)
var _main := ""   # (the main sign: CONTINUE, or PLAY; the trapdoor opens in front of it)
var _keeper: Node3D   # the skeleton barkeep
var _cat: Node3D
var _cat_body: Node3D
var _cat_head: Node3D
var _cat_ears: Array[Node3D] = []
var _cat_awake := 0.0   # (seconds left awake after a tap)
var _next_z := 2.0
var _flare := 0.0   # (the fire, tapped: 1 and dying down)
var _said := {}   # speaker -> their bubble
var _keeper_line := -1
var _signs := {}   # title button id -> its sign (place_props)
var _door_tags := {}   # door id -> its gold tag over the sign
var _arrow: MeshInstance3D
var show_arrow := false   # (a new player's first visits: an arrow bobs over PLAY)
var _plaques := {}   # boss letter -> its plaque node
var _new_spark: Node3D
var _t := 0.0
var _mats := {}
var _font: Font
var _seed := 0.0


# ---------------------------------------------------------------- the save

## The trophy flags for boss `kind` (FLAG_*), 0 if never beaten.
static func flags(cfg: ConfigFile, kind: String) -> int:
	return int(cfg.get_value(SECTION, kind, 0))


## A boss beaten: its trophy (and the gold or Heroic touch, kept once earned). True the first
## time, when it is also put on the "new" list the tavern shows next.
static func record_win(cfg: ConfigFile, kind: String, clean: bool, heroic: bool, hero_id: String) -> bool:
	if not kind in TROPHIES:
		return false
	fill_old(cfg)
	var f := flags(cfg, kind)
	var first := f & FLAG_BEATEN == 0
	f |= FLAG_BEATEN
	if clean:
		f |= FLAG_CLEAN
	if heroic:
		f |= FLAG_HEROIC
	cfg.set_value(SECTION, kind, f)
	if first:
		cfg.set_value(SECTION, "by_" + kind, hero_id)
		var fresh: Array = cfg.get_value(SECTION, "new", [])
		if not kind in fresh:
			fresh.append(kind)
		cfg.set_value(SECTION, "new", fresh)
	return first


## Saves from before the tavern have no trophies: the bosses of every floor already beaten
## (the deepest boss beaten, Game._best_boss) and the event bosses already felled go up at once
## (not as new ones: no fanfare for a wall of old wins).
static func fill_old(cfg: ConfigFile) -> void:
	if cfg.has_section_key(SECTION, "filled"):
		return
	cfg.set_value(SECTION, "filled", true)
	var best := Game._best_boss(cfg)
	for f in range(1, mini(best, 10) + 1):
		var k: String = TROPHIES[f - 1]
		cfg.set_value(SECTION, k, flags(cfg, k) | FLAG_BEATEN)
	for e: Dictionary in Events.LIST:
		if Events.queen_kills(cfg, e) > 0:
			var k := str(e.get("boss", ""))
			if k in TROPHIES:
				cfg.set_value(SECTION, k, flags(cfg, k) | FLAG_BEATEN)


static func count(cfg: ConfigFile) -> int:
	var n := 0
	for k: String in TROPHIES:
		if flags(cfg, k) & FLAG_BEATEN:
			n += 1
	return n


## The heads hung since the tavern was last seen (and clears the list).
static func take_new(cfg: ConfigFile) -> Array:
	var fresh: Array = cfg.get_value(SECTION, "new", [])
	if not fresh.is_empty():
		cfg.set_value(SECTION, "new", [])
	return fresh


# ---------------------------------------------------------------- building

func build(cfg: ConfigFile, fresh: Array) -> void:
	_font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	_floor_and_walls()
	_hearth(Vector3(0, 0, BACK))
	_wood_door("armory")
	_wood_door("heroes")
	_board()
	_window(Vector3(1.55, 4.15, BACK + 0.02), Vector2(1.0, 1.15))
	_bar()
	_furniture()
	_trophy_wall(cfg, fresh)
	_chalkboard(cfg)
	_feat_cabinet()
	_lights()
	_batch()
	_feat_items(cfg)   # (not merged: each answers a tap)
	# (not merged: they move to wherever PLAY is on this screen, place_props)
	_trapdoor()
	_floor_round_hole()
	_alive()


## The room is a few hundred boxes, beams and rings; drawn one by one they cost a cheap phone
## about 150 more draws a frame than the old title. Every plain shape is merged into one mesh
## per material (the surfaces' shader works in world space, so nothing changes to the eye).
func _batch() -> void:
	var groups := {}
	var inv := global_transform.affine_inverse()
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.mesh
		if not (m is BoxMesh or m is CylinderMesh or m is TorusMesh or m is SphereMesh or mi.has_meta("batch")) or mi.material_override == null or not mi.is_visible_in_tree():
			continue
		if mi.material_override is StandardMaterial3D and (mi.material_override as StandardMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var mat := mi.material_override
		if not groups.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[mat] = st
		(groups[mat] as SurfaceTool).append_from(m, 0, inv * mi.global_transform)
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	for mat: Material in groups:
		var out := MeshInstance3D.new()
		out.mesh = (groups[mat] as SurfaceTool).commit()
		out.material_override = mat
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(out)


func _mat(kind: String) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	if _shader_surface == null:
		_shader_surface = Shader.new()
		_shader_surface.code = SURFACE_CODE
	var m := ShaderMaterial.new()
	m.shader = _shader_surface
	match kind:
		"floor":
			_paint(m, 0, Color(0.42, 0.26, 0.14), Color(0.24, 0.13, 0.07), 1.0, 0.24)
		"panel":
			_paint(m, 0, Color(0.36, 0.21, 0.11), Color(0.2, 0.11, 0.06), 1.0, 0.16)
		"beam":
			_paint(m, 3, Color(0.27, 0.16, 0.09), Color(0.13, 0.075, 0.045), 1.0, 0.2)
		"door":
			_paint(m, 0, Color(0.45, 0.28, 0.15), Color(0.26, 0.15, 0.08), 1.0, 0.18)
		"door_armory":
			_paint(m, 0, Color(0.46, 0.13, 0.08), Color(0.27, 0.07, 0.04), 1.0, 0.18)
		"door_heroes":
			_paint(m, 0, Color(0.14, 0.25, 0.46), Color(0.07, 0.12, 0.26), 1.0, 0.18)
		"table":
			_paint(m, 0, Color(0.5, 0.32, 0.17), Color(0.3, 0.18, 0.09), 1.0, 0.2)
		"stone":
			_paint(m, 1, Color(0.5, 0.46, 0.42), Color(0.3, 0.27, 0.25), 1.0, 0.3)
		"darkstone":
			_paint(m, 1, Color(0.3, 0.28, 0.27), Color(0.16, 0.15, 0.15), 1.0, 0.3)
		"plaster":
			_paint(m, 2, Color(0.72, 0.6, 0.45), Color(0.55, 0.43, 0.3), 1.0, 0.2)
	_mats[kind] = m
	return m


func _paint(m: ShaderMaterial, kind: int, a: Color, b: Color, scale: float, w: float) -> void:
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("col", a)
	m.set_shader_parameter("col2", b)
	m.set_shader_parameter("scale", scale)
	m.set_shader_parameter("plank", w)


func _box(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := U.box(self, size, mat, pos)
	mi.rotation = rot
	return mi


func _floor_and_walls() -> void:
	var zc := (FRONT + BACK) * 0.5
	var plaster := _mat("plaster")
	var panel := _mat("panel")
	var beam := _mat("beam")
	# the back wall: wainscot below, plaster above, framed by dark beams
	_box(Vector3(HALF_W * 2.0, HIGH, 0.3), Vector3(0, HIGH * 0.5, BACK - 0.15), plaster)
	_box(Vector3(HALF_W * 2.0, 1.0, 0.08), Vector3(0, 0.5, BACK + 0.04), panel)
	_box(Vector3(HALF_W * 2.0, 0.16, 0.16), Vector3(0, 1.05, BACK + 0.08), beam)
	_box(Vector3(HALF_W * 2.0, 0.3, 0.3), Vector3(0, 5.7, BACK + 0.15), beam)
	for x in [-4.4, -2.9, 2.9, 4.4]:
		_box(Vector3(0.24, HIGH, 0.22), Vector3(x, HIGH * 0.5, BACK + 0.11), beam)
	# the side walls
	for s in [-1.0, 1.0]:
		var x: float = s * HALF_W
		_box(Vector3(0.3, HIGH, FRONT - BACK), Vector3(x + s * 0.15, HIGH * 0.5, zc), plaster)
		_box(Vector3(0.08, 1.0, FRONT - BACK), Vector3(x - s * 0.04, 0.5, zc), panel)
		_box(Vector3(0.16, 0.16, FRONT - BACK), Vector3(x - s * 0.08, 1.05, zc), beam)
		for z in [BACK + 0.1, 0.6, 5.0]:
			_box(Vector3(0.22, HIGH, 0.26), Vector3(x - s * 0.11, HIGH * 0.5, z), beam)
	# the roof's tie beams, high over the room
	for z in [BACK + 1.0, -1.6]:
		_box(Vector3(HALF_W * 2.0, 0.36, 0.34), Vector3(0, 6.2, z), beam)
	# a rug in front of the hearth, under the hero
	var rug := MeshInstance3D.new()
	var rq := PlaneMesh.new()
	rq.size = Vector2(2.6, 3.4)
	rug.mesh = rq
	var rm := ShaderMaterial.new()
	rm.shader = _rug_shader()
	rug.material_override = rm
	rug.position = Vector3(0.35, 0.012, -1.4)
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rug)


static var _shader_rug: Shader

func _rug_shader() -> Shader:
	if _shader_rug == null:
		_shader_rug = Shader.new()
		_shader_rug.code = RUG_CODE
	return _shader_rug


func _hearth(at: Vector3) -> void:
	var stone := _mat("stone")
	var dark := _mat("darkstone")
	var z := at.z
	var cw := CHIMNEY_W
	var ow := 1.1   # the fire's opening, 1.05 high
	var jw := (cw - ow) * 0.5
	_box(Vector3(jw, 1.05, 0.6), Vector3(-(ow + jw) * 0.5, 0.525, z + 0.3), stone)
	_box(Vector3(jw, 1.05, 0.6), Vector3((ow + jw) * 0.5, 0.525, z + 0.3), stone)
	_box(Vector3(cw, HIGH - 1.05, 0.55), Vector3(0, 1.05 + (HIGH - 1.05) * 0.5, z + 0.275), stone)
	_box(Vector3(ow, 1.05, 0.1), Vector3(0, 0.525, z + 0.05), U.mat(Color(0.03, 0.02, 0.02), 1.0))   # (the soot at the back)
	_box(Vector3(cw + 0.4, 0.1, 1.1), Vector3(0, 0.05, z + 0.6), dark)   # the hearthstone
	# the mantel: a thick oak beam on two corbels
	var oak := _mat("beam")
	_box(Vector3(cw + 0.3, 0.16, 0.36), Vector3(0, 1.17, z + 0.72), oak)
	for x in [-cw * 0.42, cw * 0.42]:
		_box(Vector3(0.16, 0.24, 0.22), Vector3(x, 0.98, z + 0.66), oak)
	# logs and the glowing bed under them
	var log_m := U.mat(Color(0.2, 0.11, 0.06), 0.95)
	for i in 3:
		var lg := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.09
		cm.height = 0.85
		cm.radial_segments = 8
		lg.mesh = cm
		lg.material_override = log_m
		lg.rotation = Vector3(0, [0.3, -0.35, 0.05][i], PI * 0.5)
		lg.position = Vector3([-0.1, 0.08, 0.0][i], 0.18 + 0.11 * float(i == 2), z + 0.35 + [0.0, 0.08, 0.02][i])
		add_child(lg)
	var bed := _box(Vector3(0.9, 0.05, 0.4), Vector3(0, 0.13, z + 0.35), U.mat(Color(1.0, 0.35, 0.08), 0.6, 3.0))
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames(Vector3(0, 0.22, z + 0.38))
	# candles and mugs on the mantel
	_prop("candle_triple", Vector3(-cw * 0.5 - 0.02, 1.25, z + 0.74), 0.26)
	_prop("candle_triple", Vector3(cw * 0.5 + 0.02, 1.25, z + 0.74), 0.26)
	_candle_light(Vector3(-cw * 0.5, 1.6, z + 0.85))
	_candle_light(Vector3(cw * 0.5, 1.6, z + 0.85))
	for x in [-0.08, 0.06, 0.56]:   # (19zj/19zl: room for the cat at the left end)
		_mug(Vector3(x, 1.25, z + 0.78))
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color(1.0, 0.55, 0.22)
	_fire_light.omni_range = 9.0
	_fire_light.omni_attenuation = 1.2
	_fire_light.light_energy = 3.2
	_fire_light.shadow_enabled = false
	_fire_light.position = Vector3(0, 0.7, z + 1.2)
	add_child(_fire_light)


const CHIMNEY_W := 1.8


func _flames(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.55)
	var m := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	p.amount = 26
	p.lifetime = 0.8
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.38, 0.02, 0.1)
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0, 0.9, 0)
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.7
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.5, 0.9))
	ramp.set_color(1, Color(0.8, 0.1, 0.02, 0.0))
	ramp.add_point(0.35, Color(1.0, 0.55, 0.12, 0.85))
	p.color_ramp = ramp
	p.position = at
	add_child(p)
	# sparks rising from it
	var s := CPUParticles3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.035, 0.035)
	var sm := m.duplicate() as StandardMaterial3D
	sq.material = sm
	s.mesh = sq
	s.amount = 10
	s.lifetime = 1.6
	s.preprocess = 1.6
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(0.4, 0.05, 0.1)
	s.direction = Vector3.UP
	s.spread = 25.0
	s.gravity = Vector3(0, 0.4, 0)
	s.initial_velocity_min = 0.4
	s.initial_velocity_max = 1.0
	var sr := Gradient.new()
	sr.set_color(0, Color(1.0, 0.8, 0.4, 1.0))
	sr.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	s.color_ramp = sr
	s.position = at + Vector3(0, 0.2, 0)
	add_child(s)


func _prop(key: String, at: Vector3, height: float, turn := 0.0) -> Node3D:
	var sc := Art.get_model(key)
	if sc == null:
		return null
	var n := Art.place_prop(sc, self, height)
	n.position += at
	n.rotation.y = turn
	return n


func _mug(at: Vector3) -> void:
	var pewter := U.mat(Color(0.55, 0.5, 0.45), 0.45)
	var body := U.cylinder(self, 0.06, 0.15, pewter, at)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var h := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.03
	tm.outer_radius = 0.05
	tm.rings = 8
	tm.ring_segments = 6
	h.mesh = tm
	h.material_override = pewter
	h.rotation.x = PI * 0.5
	h.position = at + Vector3(0.07, 0.08, 0)
	add_child(h)
	U.cylinder(self, 0.052, 0.012, U.mat(Color(0.95, 0.88, 0.7), 0.9), at + Vector3(0, 0.15, 0))   # (the head on the ale)


func _candle_light(at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 0.9
	l.omni_range = 2.6
	l.shadow_enabled = false
	l.position = at
	add_child(l)
	_candles.append(l)
	var f := Sprite3D.new()
	f.texture = U.soft_circle()
	f.modulate = Color(1.0, 0.72, 0.35)
	f.pixel_size = 0.0045
	f.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	f.shaded = false
	f.position = at + Vector3(0, -0.12, -0.05)
	add_child(f)


## The bar along the left-hand wall (seen on a wider screen): a counter, shelves of bottles and
## kegs; the barkeep, a skeleton of course, is out on the floor wiping a table.
func _bar() -> void:
	var table := _mat("table")
	var panel := _mat("panel")
	var beam := _mat("beam")
	var x := -4.9
	_box(Vector3(0.6, 1.0, 3.0), Vector3(x, 0.5, -2.4), panel)
	_box(Vector3(0.78, 0.1, 3.2), Vector3(x + 0.04, 1.05, -2.4), table)
	for y in [1.45, 1.95]:
		_box(Vector3(0.3, 0.06, 2.4), Vector3(-HALF_W + 0.17, y, -2.4), beam)
	var bottles := ["bottle_A_green", "bottle_B_brown"]
	for i in 7:
		var b := _prop(bottles[i % 2], Vector3(-HALF_W + 0.18, 1.48, -3.4 + i * 0.3), 0.28 + 0.04 * (i % 3))
		if b:
			b.rotation.y = i * 0.7
	for i in 6:
		_mug(Vector3(-HALF_W + 0.18, 1.98, -3.3 + i * 0.32))
	_mug(Vector3(x + 0.05, 1.1, -1.6))
	_mug(Vector3(x - 0.05, 1.1, -2.1))
	_prop("keg", Vector3(-5.7, 0, BACK + 0.45), 1.0, 0.0)   # (19zd: was under the Tally, in front of the corner view)
	_prop("barrel_small_stack", Vector3(-4.9, 0, 0.6), 1.1, 0.4)
	_prop("candle_triple", Vector3(x, 1.1, -3.3), 0.28)
	var cv := CharacterVisual.new()
	add_child(cv)
	_keeper = cv
	cv.build(Enemy.bones(Art.SKELETON_MINION, 1.5, Color(1.0, 0.7, 0.3)))
	light_person(cv)
	# (Dec 21, five critics: "a skull blocks the HEROES door": he works at the bar's end now, by
	# the Armory side)
	cv.position = Vector3(-2.25, 0, -3.75)   # (19zl: -2.9 was cut by a phone's left edge; -2.35, -2.7 stood in front of the Armory's door)
	cv.rotation.y = PI + 0.6
	_pool(cv.position, 1.1)
	if cv.has_method("set_run_marks"):
		cv.set_run_marks(false)


## A window: its frame, mullions and glass showing the village outside.
func _window(at: Vector3, size: Vector2, turn := 0.0) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	add_child(holder)
	if _window_mat == null:
		if _shader_window == null:
			_shader_window = Shader.new()
			_shader_window.code = WINDOW_CODE
		_window_mat = ShaderMaterial.new()
		_window_mat.shader = _shader_window
		_sky()
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	glass.mesh = q
	glass.material_override = _window_mat
	glass.position = Vector3(0, size.y * 0.5, 0.02)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(glass)
	var beam := _mat("beam")
	var t := 0.12
	_hbox(holder, Vector3(size.x + t * 2.0, t, 0.2), Vector3(0, -t * 0.5, 0.08), beam)
	_hbox(holder, Vector3(size.x + t * 2.6, t * 1.2, 0.3), Vector3(0, -t * 1.1, 0.14), beam)   # (the sill)
	_hbox(holder, Vector3(size.x + t * 2.0, t, 0.2), Vector3(0, size.y + t * 0.5, 0.08), beam)
	_hbox(holder, Vector3(t, size.y, 0.2), Vector3(-size.x * 0.5 - t * 0.5, size.y * 0.5, 0.08), beam)
	_hbox(holder, Vector3(t, size.y, 0.2), Vector3(size.x * 0.5 + t * 0.5, size.y * 0.5, 0.08), beam)
	_hbox(holder, Vector3(0.05, size.y, 0.06), Vector3(0, size.y * 0.5, 0.05), beam)
	_hbox(holder, Vector3(size.x, 0.05, 0.06), Vector3(0, size.y * 0.55, 0.05), beam)
	# a cold light from it
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.6, 0.95)
	l.light_energy = 0.7
	l.omni_range = 3.2
	l.shadow_enabled = false
	l.position = Vector3(0, size.y * 0.5, 0.7)
	holder.add_child(l)


func _hbox(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := U.box(parent, size, mat, pos)
	return mi


## The sky outside follows the phone's clock: night, dawn and dusk, day; snow in winter,
## rain the rest of the year.
func _sky() -> void:
	var now := Time.get_datetime_dict_from_system()
	var h := float(now.hour) + float(now.minute) / 60.0
	if OS.has_environment("TAVERN_HOUR"):
		h = float(OS.get_environment("TAVERN_HOUR"))   # (lab)
	var day := clampf(1.0 - absf(h - 13.0) / 6.5, 0.0, 1.0)   # 0 at night, 1 at midday
	var dusk := clampf(1.0 - absf(absf(h - 13.0) - 6.5) / 1.6, 0.0, 1.0)   # around 6:30 am and 7:30 pm
	var top := Color(0.03, 0.04, 0.1).lerp(Color(0.32, 0.5, 0.78), day)
	var low := Color(0.08, 0.08, 0.16).lerp(Color(0.6, 0.72, 0.85), day).lerp(Color(0.95, 0.5, 0.3), dusk * 0.8)
	_window_mat.set_shader_parameter("sky_top", top)
	_window_mat.set_shader_parameter("sky_low", low)
	_window_mat.set_shader_parameter("night", 1.0 - day)
	var month := int(now.month)
	var snow := month == 12 or month <= 2
	if OS.has_environment("TAVERN_RAIN"):
		snow = false
	_window_mat.set_shader_parameter("snow", 1.0 if snow else 0.0)


## The crypt stairs (PLAY): a trapdoor in the floor beside the hero, its lid thrown open and
## painted with the way down, stone steps going down into a cold glow.
## The way down: a hole in the floor with steps going down into a cold glow, a chain on two
## posts round its near side. It is put just in front of the PLAY sign (place_props), so the
## room's own crypt door is where the PLAY button always was.
const HOLE_W := 1.3
const HOLE_D := 1.3

func _trapdoor() -> void:
	_crypt = Node3D.new()
	_crypt.name = "Crypt"
	add_child(_crypt)
	var dark := _mat("darkstone")
	var w := HOLE_W
	var d := HOLE_D
	_hbox(_crypt, Vector3(w, 2.2, 0.12), Vector3(0, -1.1, -d * 0.5 + 0.06), dark)
	_hbox(_crypt, Vector3(w, 2.2, 0.12), Vector3(0, -1.1, d * 0.5 - 0.06), dark)
	_hbox(_crypt, Vector3(0.12, 2.2, d), Vector3(-w * 0.5 + 0.06, -1.1, 0), dark)
	_hbox(_crypt, Vector3(0.12, 2.2, d), Vector3(w * 0.5 - 0.06, -1.1, 0), dark)
	_hbox(_crypt, Vector3(w, 0.1, d), Vector3(0, -2.2, 0), U.mat(Color(0.01, 0.015, 0.02), 1.0))
	# steps going down, away from the camera, under the PLAY sign
	for i in 6:
		_hbox(_crypt, Vector3(w - 0.24, 0.24, 0.24), Vector3(0, -0.14 - 0.24 * i, d * 0.5 - 0.24 - 0.2 * i), _mat("stone"))
	var oak := _mat("beam")
	_hbox(_crypt, Vector3(w + 0.24, 0.06, 0.12), Vector3(0, 0.02, -d * 0.5 - 0.06), oak)
	_hbox(_crypt, Vector3(w + 0.24, 0.06, 0.12), Vector3(0, 0.02, d * 0.5 + 0.06), oak)
	_hbox(_crypt, Vector3(0.12, 0.06, d), Vector3(-w * 0.5 - 0.06, 0.02, 0), oak)
	_hbox(_crypt, Vector3(0.12, 0.06, d), Vector3(w * 0.5 + 0.06, 0.02, 0), oak)
	# (five critics on 19w: "the trapdoor is a cyan smear hidden behind the signs": it opens in
	# front of the main sign now, its plank lid thrown back flat on the floor beside it, iron
	# straps and ring up, and its cold light rises onto the sign's face)
	var lid := Node3D.new()
	lid.position = Vector3(-w * 0.5 - 0.06, 0.05, 0)
	lid.rotation.z = PI * 0.95
	_crypt.add_child(lid)
	_hbox(lid, Vector3(w, 0.07, d), Vector3(w * 0.5, 0, 0), _mat("door"))
	var strap := U.mat(Color(0.3, 0.28, 0.27), 0.45)
	for zz in [-d * 0.28, d * 0.28]:
		_hbox(lid, Vector3(w * 0.96, 0.03, 0.08), Vector3(w * 0.5, -0.05, zz), strap)
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.07
	rt.outer_radius = 0.1
	ring.mesh = rt
	ring.material_override = strap
	ring.position = Vector3(w * 0.82, -0.07, 0)
	lid.add_child(ring)
	_crypt_light = OmniLight3D.new()
	_crypt_light.light_color = Color(0.25, 0.85, 0.9)
	_crypt_light.light_energy = 2.4
	_crypt_light.omni_range = 3.4
	_crypt_light.shadow_enabled = false
	_crypt_light.position = Vector3(0, 0.15, 0.2)
	_crypt.add_child(_crypt_light)
	var glow := MeshInstance3D.new()
	var gq := PlaneMesh.new()
	gq.size = Vector2(w, d)
	glow.mesh = gq
	var gm := U.unlit(Color(0.25, 0.9, 0.95, 0.9), U.soft_circle()).duplicate() as StandardMaterial3D
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.material_override = gm
	glow.position = Vector3(0, -1.2, -0.1)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crypt.add_child(glow)
	# cold motes drifting up out of it, so the way down shows over the PLAY sign
	var motes := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var mm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = mm
	motes.mesh = q
	motes.amount = 30
	motes.lifetime = 2.6
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(w * 0.45, 0.05, d * 0.45)
	motes.direction = Vector3.UP
	motes.spread = 12.0
	motes.initial_velocity_min = 0.5
	motes.initial_velocity_max = 0.9
	motes.gravity = Vector3.ZERO
	motes.color = Color(0.45, 1.0, 1.0, 0.9)
	motes.position = Vector3(0, -0.2, 0)
	_crypt.add_child(motes)


## The floor: four boards round the trapdoor's hole, moved when the hole moves.
func _floor_round_hole() -> void:
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = _mat("floor")
		add_child(mi)
		_floor_parts.append(mi)
	_set_hole(Vector3(0, 0, 3.0))


func _set_hole(at: Vector3, size := Vector2(HOLE_W, HOLE_D)) -> void:
	at.x = clampf(at.x, -HALF_W + 1.0, HALF_W - 1.0)
	at.z = clampf(at.z, BACK + 2.0, FRONT - 1.0)
	if _crypt.position.distance_to(at) < 0.02 and _hole_set and _hole_size.distance_to(size) < 0.02:
		return
	_hole_set = true
	_hole_size = size
	_crypt.position = at
	_crypt.scale = Vector3(size.x / HOLE_W, 1.0, size.y / HOLE_D)
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	var zc := (FRONT + BACK) * 0.5
	var parts := [
		[Vector3(HALF_W + at.x - hw, 0.2, FRONT - BACK), Vector3((-HALF_W + at.x - hw) * 0.5, -0.1, zc)],
		[Vector3(HALF_W - at.x - hw, 0.2, FRONT - BACK), Vector3((HALF_W + at.x + hw) * 0.5, -0.1, zc)],
		[Vector3(hw * 2.0, 0.2, at.z - hd - BACK), Vector3(at.x, -0.1, (at.z - hd + BACK) * 0.5)],
		[Vector3(hw * 2.0, 0.2, FRONT - at.z - hd), Vector3(at.x, -0.1, (FRONT + at.z + hd) * 0.5)],
	]
	for i in 4:
		(_floor_parts[i].mesh as BoxMesh).size = parts[i][0]
		_floor_parts[i].position = parts[i][1]


func _chain(a: Vector3, b: Vector3, sag: float) -> void:
	var iron := U.mat(Color(0.25, 0.24, 0.26), 0.45)
	var n := 12
	for i in n:
		var t := (float(i) + 0.5) / float(n)
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var lk := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.035
		tm.outer_radius = 0.06
		tm.rings = 8
		tm.ring_segments = 5
		lk.mesh = tm
		lk.material_override = iron
		lk.position = p
		lk.rotation = Vector3(PI * 0.5 if i % 2 == 0 else 0.0, 0, PI * 0.5)
		lk.scale = Vector3(1.0, 1.0, 1.5)
		add_child(lk)


## A plank door with iron bands and a ring in a timber frame, its name painted on a board on it,
## a lantern beside it and a sign of its trade over it.
func _wood_door(id: String) -> void:
	var d: Dictionary = DOORS[id]
	var holder := Node3D.new()
	holder.position = d.at
	add_child(holder)
	var w := DOOR_W
	var h := DOOR_H
	var outer := -1.0 if d.at.x < 0.0 else 1.0
	# (Dec 21 polish, "the doors read as signs": plank doors on plank walls melted in. Now a
	# stone arch, a painted door standing open and the room beyond lit: the Armory's forge
	# orange, the Heroes' hall blue, spilling out over a stone step.)
	var glow := Color(1.0, 0.52, 0.2) if id == "armory" else Color(0.38, 0.62, 1.0)
	var stone := _mat("stone")
	for sx in [-1.0, 1.0]:
		_hbox(holder, Vector3(0.24, h + 0.12, 0.3), Vector3(sx * (w * 0.5 + 0.12), (h + 0.12) * 0.5, 0.12), stone)
	_hbox(holder, Vector3(w + 0.62, 0.28, 0.32), Vector3(0, h + 0.14, 0.13), stone)
	_hbox(holder, Vector3(0.22, 0.36, 0.36), Vector3(0, h + 0.16, 0.15), _mat("darkstone"))
	_hbox(holder, Vector3(w + 0.34, 0.08, 0.4), Vector3(0, 0.04, 0.3), stone)
	# (19zf) heavy oak jambs and a lintel inside the stone, and a dark reveal round the light:
	# the opening reads as a way through, not a painted panel
	var oak := _mat("beam")
	for sx in [-1.0, 1.0]:
		_hbox(holder, Vector3(0.1, h, 0.34), Vector3(sx * (w * 0.5 - 0.02), h * 0.5, 0.2), oak)
		_hbox(holder, Vector3(0.06, h - 0.1, 0.03), Vector3(sx * (w * 0.5 - 0.1), (h - 0.1) * 0.5, 0.2), U.mat(glow.darkened(0.7), 0.9))
	_hbox(holder, Vector3(w + 0.04, 0.12, 0.36), Vector3(0, h - 0.04, 0.2), oak)
	# the room beyond: bright, with a dark floor and a shelf's edge so it has depth
	# (in front of the wall's wainscot and its rail, which ran across it)
	_hbox(holder, Vector3(w, h, 0.02), Vector3(0, h * 0.5, 0.18), U.mat(glow, 0.9, 0.75))
	var deep := U.mat(glow.darkened(0.82), 0.9)
	_hbox(holder, Vector3(w, 0.3, 0.03), Vector3(0, 0.15, 0.2), deep)
	_hbox(holder, Vector3(w * 0.55, 0.05, 0.03), Vector3(outer * w * 0.2, h * 0.62, 0.2), deep)
	# (what is in there, in silhouette against the light: the Armory's anvil and a rack of
	# blades, the Heroes' hall its banners and a statue on a plinth)
	var shade := U.mat(glow.darkened(0.88), 0.95)
	if id == "armory":
		_hbox(holder, Vector3(0.42, 0.14, 0.03), Vector3(-0.12, 0.66, 0.2), shade)
		_hbox(holder, Vector3(0.16, 0.36, 0.03), Vector3(-0.12, 0.42, 0.2), shade)
		_hbox(holder, Vector3(0.3, 0.1, 0.03), Vector3(-0.12, 0.27, 0.2), shade)
		_hbox(holder, Vector3(0.06, 0.06, 0.03), Vector3(-0.36, 0.7, 0.2), shade)
		for i in 3:
			_hbox(holder, Vector3(0.035, 0.62, 0.03), Vector3(0.18 + 0.1 * i, 0.95, 0.2), shade)
			_hbox(holder, Vector3(0.12, 0.03, 0.03), Vector3(0.18 + 0.1 * i, 0.72, 0.2), shade)
		_hbox(holder, Vector3(0.36, 0.04, 0.03), Vector3(0.28, 1.28, 0.2), shade)
	else:
		for i in 2:
			var bx := -0.33 + 0.66 * i
			_hbox(holder, Vector3(0.16, 0.6, 0.03), Vector3(bx, 0.92, 0.2), U.mat([Color(0.5, 0.12, 0.1), Color(0.12, 0.2, 0.5)][i].darkened(0.3), 0.9))
		_hbox(holder, Vector3(0.3, 0.28, 0.03), Vector3(0, 0.36, 0.2), shade)
		_hbox(holder, Vector3(0.18, 0.42, 0.03), Vector3(0, 0.71, 0.2), shade)
		var hd := _hbox(holder, Vector3(0.13, 0.13, 0.03), Vector3(0, 1.0, 0.2), shade)
		hd.rotation.z = PI * 0.25
		_hbox(holder, Vector3(0.04, 0.5, 0.03), Vector3(0.14, 0.86, 0.2), shade)
	# its light on the floor in front
	var spill := StandardMaterial3D.new()
	spill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spill.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spill.albedo_color = Color(glow.r, glow.g, glow.b, 0.22)
	_hbox(holder, Vector3(w * 0.9, 0.01, 1.0), Vector3(-outer * 0.1, 0.09, 0.95), spill)
	# the door itself, painted, swung right open and back against the wall beside its arch
	# (half open, seen from the room's middle, it stood over its own doorway and sign)
	var hinge := Node3D.new()
	hinge.position = Vector3(outer * (w * 0.5 + 0.24), 0, 0.3)
	hinge.rotation.y = outer * PI * 0.62   # (19zf: standing open into the room, so it reads as a door; flat on the wall it read as a banner)
	holder.add_child(hinge)
	_hbox(hinge, Vector3(w, h, 0.08), Vector3(-outer * w * 0.5, h * 0.5, 0), _mat("door_" + id))
	var iron := U.mat(Color(0.16, 0.15, 0.16), 0.5)
	for y in [0.32, h - 0.25]:
		_hbox(hinge, Vector3(w * 0.9, 0.07, 0.03), Vector3(-outer * w * 0.5, y, -0.05), iron)   # (its face is to the room now)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.05
	tm.outer_radius = 0.075
	tm.rings = 12
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = U.mat(Color(0.75, 0.55, 0.25), 0.35)
	ring.rotation.x = PI * 0.5
	ring.position = Vector3(-outer * w * 0.82, h * 0.45, -0.07)
	hinge.add_child(ring)
	# the name hangs from the arch on two short chains, over the lit doorway
	_sign(id, Vector3(0, 1.4, 0.34), 0.0, holder, w + 0.08)
	for sx in [-0.4, 0.4]:
		_hbox(holder, Vector3(0.03, h - 1.55, 0.03), Vector3(sx * w, (h + 1.55) * 0.5, 0.34), iron)
	_lantern(holder, Vector3(-outer * (w * 0.5 + 0.3), 1.55, 0.3))   # (inner side: the door is on the outer)
	if id == "armory":
		var sh := _prop("sword_shield_broken", Vector3.ZERO, 0.55)
		if sh:
			remove_child(sh)
			holder.add_child(sh)
			sh.position = Vector3(0, h + 0.5, 0.2)
			sh.rotation = Vector3(PI * 0.5, 0, 0)
	else:
		# a row of hero banners over the Heroes' door
		for i in 3:
			var col: Color = [Color(0.2, 0.35, 0.8), Color(0.75, 0.2, 0.15), Color(0.25, 0.6, 0.3)][i]
			var bn := _hbox(holder, Vector3(0.22, 0.42, 0.02), Vector3(-0.3 + 0.3 * i, h + 0.45, 0.2), U.mat(col, 0.9))
			bn.rotation.z = 0.0


## MODES: the notice board, on two posts, pinned with the day's other ways to play.
func _board() -> void:
	var d: Dictionary = DOORS.modes
	var holder := Node3D.new()
	holder.position = d.at
	holder.rotation.y = -0.38   # (Dec 21: turned more our way and in from the edge: its right end and DAILY READY were cut on phones)
	add_child(holder)
	var oak := _mat("beam")
	var w := 1.15
	# (low, so the Heroes' door behind it still shows over it)
	for x in [-w * 0.5 - 0.05, w * 0.5 + 0.05]:
		_hbox(holder, Vector3(0.1, 1.3, 0.1), Vector3(x, 0.65, 0), oak)
	_hbox(holder, Vector3(w, 0.62, 0.06), Vector3(0, 0.88, 0), _mat("door"))
	_hbox(holder, Vector3(w + 0.3, 0.07, 0.3), Vector3(0, 1.3, 0), oak)   # (its little roof)
	var paper := U.mat(Color(0.9, 0.84, 0.68), 0.95)
	var pins := [Vector3(-0.32, 0.98, 0.04), Vector3(0.05, 1.02, 0.04), Vector3(0.36, 0.95, 0.04), Vector3(-0.15, 0.74, 0.04), Vector3(0.28, 0.72, 0.04)]
	for i in pins.size():
		var pg := _hbox(holder, Vector3(0.24, 0.24, 0.01), pins[i], paper)
		pg.rotation.z = [0.1, -0.08, 0.14, -0.05, 0.07][i]
		U.sphere(holder, 0.02, U.mat(Color(0.8, 0.15, 0.1), 0.4), pins[i] + Vector3(0, 0.09, 0.01))
	_sign("modes", Vector3(0, 1.55, 0.02), 0.0, holder)


func _lantern(parent: Node3D, at: Vector3) -> void:
	var iron := U.mat(Color(0.12, 0.11, 0.1), 0.5)
	_hbox(parent, Vector3(0.05, 0.05, 0.25), at + Vector3(0, 0.22, -0.1), iron)
	_hbox(parent, Vector3(0.16, 0.24, 0.16), at, U.mat(Color(1.0, 0.7, 0.35), 0.5, 2.2))
	_hbox(parent, Vector3(0.2, 0.04, 0.2), at + Vector3(0, 0.14, 0), iron)
	_hbox(parent, Vector3(0.2, 0.04, 0.2), at + Vector3(0, -0.14, 0), iron)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.36)
	l.light_energy = 0.8
	l.omni_range = 2.4
	l.shadow_enabled = false
	l.position = at + Vector3(0, 0, 0.15)
	parent.add_child(l)
	_candles.append(l)


## A hanging wooden sign with the door's name carved and painted on it.
func _sign(id: String, at: Vector3, turn: float, parent: Node3D = null, width := 0.0) -> void:
	var p: Node3D = parent if parent != null else self
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	holder.name = "Sign_" + id
	p.add_child(holder)
	var text := str(DOORS[id].sign)
	var w := width if width > 0.0 else 0.24 + 0.17 * text.length()
	holder.set_meta("w", w)
	var ps := minf(0.0042, (w - 0.1) / (40.0 * text.length()))   # (letters about 40 px wide at size 64)
	_hbox(holder, Vector3(w, 0.36, 0.06), Vector3.ZERO, _mat("table"))
	var iron := U.mat(Color(0.14, 0.13, 0.13), 0.5)
	_hbox(holder, Vector3(w + 0.04, 0.035, 0.08), Vector3(0, 0.18, 0), iron)
	_hbox(holder, Vector3(w + 0.04, 0.035, 0.08), Vector3(0, -0.18, 0), iron)
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = 64
	l.pixel_size = ps
	l.modulate = Color(1.0, 0.86, 0.5)
	l.outline_modulate = Color(0.12, 0.06, 0.02)
	l.outline_size = 14
	l.position = Vector3(0, 0, 0.045)
	l.shaded = false
	l.double_sided = false
	holder.add_child(l)


## Tables, stools and barrels round the room.
func _furniture() -> void:
	_table(Vector3(1.75, 0, -2.25))
	_table(Vector3(-3.3, 0, 1.4))
	_table(Vector3(3.6, 0, 1.0))
	# (19zd: off the Tally's line of sight; under the board they stood big and blurred in front of it)
	_prop("barrel_large", Vector3(-5.15, 0, BACK + 0.95), 0.95, 0.5)
	_prop("barrel_small", Vector3(-5.35, 0, BACK + 1.75), 0.6, 0.2)
	_prop("crates_stacked", Vector3(5.3, 0, -0.6), 1.0, 0.2)   # (19zc: out of the way of the Feats cabinet)
	_prop("banner_patternA_red", Vector3(-1.6, 4.15, BACK + 0.06), 1.3)
	_prop("banner_patternA_red", Vector3(-3.6, 4.15, BACK + 0.06), 1.3)


func _table(at: Vector3) -> void:
	var wood := _mat("table")
	var beam := _mat("beam")
	_box(Vector3(1.3, 0.09, 0.85), at + Vector3(0, 0.78, 0), wood)
	for sx in [-0.5, 0.5]:
		for sz in [-0.3, 0.3]:
			_box(Vector3(0.09, 0.76, 0.09), at + Vector3(sx, 0.38, sz), beam)
	for s in [Vector3(-0.95, 0, 0.1), Vector3(0.95, 0, -0.1)]:
		U.cylinder(self, 0.2, 0.06, wood, at + s + Vector3(0, 0.46, 0))
		for k in 3:
			var a := TAU * k / 3.0
			_box(Vector3(0.05, 0.46, 0.05), at + s + Vector3(cos(a) * 0.13, 0.23, sin(a) * 0.13), beam)
	_mug(at + Vector3(-0.25, 0.83, 0.1))
	_prop("candle_triple", at + Vector3(0.25, 0.83, -0.05), 0.24)


# ---------------------------------------------------------------- the trophy wall

## Two rows of six across the wall over the doors and the fire, on a great oak board: the floor
## bosses in the order the crypt meets them, then the two event bosses.
func _trophy_wall(cfg: ConfigFile, fresh: Array) -> void:
	var z := BACK + CHIMNEY_DEEP
	_box(Vector3(5.5, 2.0, 0.06), Vector3(0, 3.0, z + 0.03), _mat("panel"))
	_box(Vector3(5.7, 0.14, 0.12), Vector3(0, 4.0, z + 0.06), _mat("beam"))
	_box(Vector3(5.7, 0.14, 0.12), Vector3(0, 2.0, z + 0.06), _mat("beam"))
	var goals := 0   # (only the next three empty places ask "?"; twelve looked unfinished)
	for i in TROPHIES.size():
		var k: String = TROPHIES[i]
		var row := i / 6
		var col := i % 6
		var f := flags(cfg, k)
		var goal := f & FLAG_BEATEN == 0 and goals < 3
		if goal:
			goals += 1
		var p := _plaque(k, f, str(cfg.get_value(SECTION, "by_" + k, "")), Vector3(-2.2 + col * 0.88, 3.48 - row * 0.94, z + 0.07), k in fresh, goal)
		_plaques[k] = p
	# (five critics: "one flat orange light", "picture lamps over the wall"): two brass hooded
	# lamps on the top beam pour warm pools down over the shields; the gaps between stay dim
	var brass := U.mat(Color(0.7, 0.52, 0.26), 0.35)
	for x in [-1.32, 1.32]:
		_box(Vector3(0.05, 0.05, 0.3), Vector3(x, 4.07, z + 0.24), brass)
		_box(Vector3(1.1, 0.07, 0.14), Vector3(x, 4.07, z + 0.42), brass, Vector3(-0.5, 0, 0))
		_box(Vector3(1.0, 0.025, 0.04), Vector3(x, 4.02, z + 0.44), U.mat(Color(1.0, 0.86, 0.55), 0.5, 3.0))
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.55)
		l.light_energy = 2.2
		l.spot_range = 3.2
		l.spot_angle = 42.0
		l.spot_attenuation = 0.8
		l.shadow_enabled = false
		var lp := Vector3(x, 4.15, z + 0.75)
		l.transform = Transform3D(Basis.looking_at(Vector3(x, 2.75, z) - lp, Vector3.UP), lp)
		add_child(l)


const CHIMNEY_DEEP := 0.55
const WALL_TOP := 3.92   # (the top row's top edge: the camera keeps it under the logo)


## Where the plaques are on screen (the HUD keeps the Daily tile off them).
func wall_rect(cam: Camera3D) -> Rect2:
	var z := BACK + CHIMNEY_DEEP + 0.07
	var r := Rect2()
	for i in 4:
		var c := global_transform * Vector3(-2.55 if i % 2 == 0 else 2.55, 2.0 if i < 2 else WALL_TOP, z)
		if cam.is_position_behind(c):
			return Rect2()
		var p := cam.unproject_position(c)
		r = Rect2(p, Vector2.ZERO) if i == 0 else r.expand(p)
	return r


func _plaque(kind: String, f: int, by: String, at: Vector3, fresh: bool, goal := true) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.name = "Plaque_" + kind
	add_child(holder)
	var beaten := f & FLAG_BEATEN != 0
	var clean := f & FLAG_CLEAN != 0
	var heroic := f & FLAG_HEROIC != 0
	# (five critics on 19x/19w: "flat ovals that look like stickers"; "extrude the plaques into
	# shield-shaped mounts"): a carved oak shield on a wider backing board, gold-edged for a win
	# without a hit, with a purple edge outside it for a Heroic one. An empty place that is not
	# one of the next goals is a bare iron hook and a paler patch of wall, waiting.
	if not beaten and not goal:
		_hbox(holder, Vector3(0.05, 0.05, 0.06), Vector3(0, 0.22, 0.03), U.mat(Color(0.22, 0.2, 0.2), 0.5))
		_hbox(holder, Vector3(0.025, 0.09, 0.025), Vector3(0, 0.17, 0.06), U.mat(Color(0.22, 0.2, 0.2), 0.5))
		# (19zk, five critics on 19zh: "on a new player's wall the empty places are black blobs
		# that look broken") a paler, plainly empty board where a shield will hang
		var ghost := _shield(holder, 1.0, 0.01, U.mat(Color(0.3, 0.2, 0.13), 1.0))
		ghost.position.z = 0.005
		holder.set_meta("hook", true)
	else:
		# (the room's own wood vanished into the plank wall: a near-black walnut face on an iron
		# rim reads at a glance, gold rim for no-hit, purple outside it for Heroic)
		var rim := U.mat(Color(0.42, 0.4, 0.38), 0.45)
		if clean:
			rim = U.mat(Color(0.95, 0.72, 0.3), 0.3, 0.18)
		elif not beaten:
			rim = U.mat(Color(0.25, 0.23, 0.22), 0.6)
		var back := _shield(holder, 1.12, 0.05, rim)
		back.position.z = 0.0
		if heroic:
			var hg := _shield(holder, 1.22, 0.04, U.mat(Color(0.62, 0.3, 0.9), 0.4, 0.6))
			hg.position.z = -0.01
		var face := _shield(holder, 1.0, 0.07, U.mat(Color(0.13, 0.065, 0.04), 0.7) if beaten else U.mat(Color(0.09, 0.065, 0.05), 0.9))
		face.position.z = 0.03
	# (Dec 21, five critics: the new trophy's ring covered its name, and names were ~6 px: the
	# plate sits under the rim now, wider, with bigger letters)
	# (19zk, five critics on 19zh: "SPOREMOTHER, TIDECALLER, FORGEMASTER unreadable") the plate
	# as wide and tall as the gap to the next shield allows, the letters as big as fit it
	_hbox(holder, Vector3(0.84, 0.145, 0.03), Vector3(0, -0.475, 0.07), U.mat(Color(0.72, 0.55, 0.28) if beaten else Color(0.3, 0.25, 0.2), 0.4))
	for sx in [-0.385, 0.385]:   # (two brass pins)
		_hbox(holder, Vector3(0.025, 0.025, 0.02), Vector3(sx, -0.475, 0.09), U.mat(Color(0.9, 0.72, 0.4), 0.3))
	var name_l := Label3D.new()
	var title := DoorHall.boss_title(kind)
	name_l.text = (title.get_slice(" ", title.get_slice_count(" ") - 1) if beaten else _goal_text(kind)).to_upper()
	name_l.font = _font
	name_l.font_size = 48
	# (19ze: fitted to the plate by the words' real width; SPOREMOTHER and FORGEMASTER were cut
	# at both ends. Big text makes the short names bigger where they fit.)
	var nw := maxf(_font.get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 48).x, 1.0)
	_grow(name_l, 0.003, minf(0.7 / nw, 0.0032))   # (0.0032: as tall as the plate holds, Big text or not)
	name_l.modulate = Color(0.16, 0.08, 0.03) if beaten else Color(0.75, 0.68, 0.58)
	name_l.outline_size = 0
	name_l.shaded = false
	name_l.position = Vector3(0, -0.475, 0.09)
	holder.add_child(name_l)
	if beaten:
		var head := _portrait(kind) if Game.low_memory_phone() or "tavernpics" in OS.get_cmdline_user_args() else _head(kind, HEAD_REACH if at.y < 3.0 else 0.7)
		if head:
			holder.add_child(head)
	elif goal:
		var q := Label3D.new()
		q.text = "?"
		q.font = _font
		q.font_size = 96
		q.pixel_size = 0.004
		q.modulate = Color(0.55, 0.45, 0.35, 0.6)
		q.outline_size = 0
		q.shaded = false
		q.position = Vector3(0, 0, 0.08)
		holder.add_child(q)
	if fresh:
		_new_spark = holder
		_spark(holder)
	return holder


static var _shield_mesh: ArrayMesh

## A heater shield's outline, extruded `deep` (front face, sides, back): the trophy mounts.
func _shield(parent: Node3D, k: float, deep: float, mat: Material) -> MeshInstance3D:
	if _shield_mesh == null:
		var pts := PackedVector2Array()
		pts.append(Vector2(-0.31, 0.29))
		pts.append(Vector2(-0.27, 0.345))
		pts.append(Vector2(0.0, 0.32))
		pts.append(Vector2(0.27, 0.345))
		pts.append(Vector2(0.31, 0.29))
		var n := 8
		for i in n + 1:   # (the right side curving down to the point)
			var t := float(i) / n
			var a := Vector2(0.31, 0.0)
			var c := Vector2(0.3, -0.27)
			var b := Vector2(0.0, -0.385)
			pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
		for i in range(n - 1, -1, -1):
			var t := float(i) / n
			var a := Vector2(-0.31, 0.0)
			var c := Vector2(-0.3, -0.27)
			var b := Vector2(0.0, -0.385)
			pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
		var tris := Geometry2D.triangulate_polygon(pts)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# (Godot draws clockwise faces: each triangle is put in the order that faces its normal)
		var tri := func(a: Vector3, b: Vector3, c: Vector3, nn: Vector3) -> void:
			var order := [a, b, c] if (b - a).cross(c - a).dot(nn) < 0.0 else [a, c, b]
			for v: Vector3 in order:
				st.set_normal(nn)
				st.add_vertex(v)
		for z in [0.5, -0.5]:
			for i in range(0, tris.size(), 3):
				var pa := pts[tris[i]]
				var pb := pts[tris[i + 1]]
				var pc := pts[tris[i + 2]]
				tri.call(Vector3(pa.x, pa.y, z), Vector3(pb.x, pb.y, z), Vector3(pc.x, pc.y, z), Vector3(0, 0, signf(z)))
		var mid := Vector2.ZERO
		for p in pts:
			mid += p
		mid /= pts.size()
		for i in pts.size():
			var p0 := pts[i]
			var p1 := pts[(i + 1) % pts.size()]
			var e := p1 - p0
			var nn := Vector3(e.y, -e.x, 0).normalized()
			if Vector2(nn.x, nn.y).dot((p0 + p1) * 0.5 - mid) < 0.0:
				nn = -nn
			var q0 := Vector3(p0.x, p0.y, 0.5)
			var q1 := Vector3(p1.x, p1.y, 0.5)
			var q2 := Vector3(p1.x, p1.y, -0.5)
			var q3 := Vector3(p0.x, p0.y, -0.5)
			tri.call(q0, q1, q2, nn)
			tri.call(q0, q2, q3, nn)
		_shield_mesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _shield_mesh
	mi.material_override = mat
	mi.scale = Vector3(k, k, deep)
	mi.set_meta("batch", true)
	parent.add_child(mi)
	return mi


func _goal_text(kind: String) -> String:
	var i := TROPHIES.find(kind)
	if i >= 0 and i < 10:
		return "FLOOR %d" % (i + 1)
	return "EVENT"


## A boss's sculpted head, cut at the neck: its own sculpt with every bone below the head
## squeezed to nothing (so the body vanishes into the plaque) and the head kept full size.
func _head(kind: String, reach := 0.7) -> Node3D:
	var path := KingModel.AI if kind == "K" else FoeSculpt.path(str(HEAD_FILE.get(kind, "")))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var sc := load(path) as PackedScene
	if sc == null:
		return null
	var root := sc.instantiate() as Node3D
	var sk: Skeleton3D = null
	for n in root.find_children("*", "Skeleton3D", true, false):
		sk = n
		break
	var hb := sk.find_bone("head") if sk else -1
	var hips := sk.find_bone("hips") if sk else -1
	if hb < 0 or hips < 0:
		root.free()
		return null
	var mount := Node3D.new()
	mount.add_child(root)
	sk.set_bone_pose_scale(hips, Vector3.ONE * 0.001)
	sk.set_bone_pose_scale(hb, Vector3.ONE * 1000.0)
	var top := 0.0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		top = maxf(top, m.get_aabb().end.y)
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				var sm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				sm.metallic = minf(sm.metallic, 0.2)
				if kind != "K":
					FoeSculpt.polish(sm, path.get_basename() + "_glow.webp", path.get_file().get_basename())
				m.set_surface_override_material(i, sm)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var neck := sk.get_bone_global_rest(hb).origin
	var tall := clampf(top - neck.y, 0.45, 0.9)   # (a raised arm or a tall hat made the Forgemaster's head tiny)
	var want := float(HEAD_SIZE.get(kind, HEAD_DEFAULT))
	var s := want / tall
	# (19zh, five critics on 19zd: the Tyrant's crown rose over the KING name above it) no head
	# reaches higher than `reach` over its shield's middle: the neck sits at -want*0.42 and the
	# head stands (top - neck) above it
	s = minf(s, (reach + want * 0.42) / maxf(top - neck.y, 0.01))
	root.scale = Vector3.ONE * s
	# the head's neck (where the squeezed body sits: the hips) at the plaque's lower middle
	var low := sk.get_bone_global_rest(hips).origin
	root.position = -low * s + Vector3(0, -want * 0.42, 0.06)
	mount.rotation.x = 0.12   # (looking a little down into the room)
	return mount


## On a phone short of memory the heads are the bosses' painted portraits (each sculpt brings
## its textures, about 5 MB a head).
func _portrait(kind: String) -> Node3D:
	var info: Array = DoorHall.BOSS_INFO.get(kind, ["", ""])
	var pic := "res://art/ui/bosses/%s.png" % str(info[0])
	if not ResourceLoader.exists(pic):
		return null
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.6)
	face.mesh = q
	if _shader_oval == null:
		_shader_oval = Shader.new()
		_shader_oval.code = OVAL_CODE
	var m := ShaderMaterial.new()
	m.shader = _shader_oval
	m.set_shader_parameter("pic", load(pic) as Texture2D)
	face.material_override = m
	face.position = Vector3(0, 0.0, 0.07)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return face


static var _shader_oval: Shader
const OVAL_CODE := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D pic : source_color, filter_linear_mipmap;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	if (dot(p, p) > 1.0) {
		discard;
	}
	vec2 uv = vec2(0.5 + (UV.x - 0.5) * 0.84, 0.08 + UV.y * 0.84);
	ALBEDO = texture(pic, uv).rgb * 0.85;
}
"""


## Sparkles round a head hung since the tavern was last seen, and a light on it.
func _spark(holder: Node3D) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := U.unlit(Color.WHITE, U.glint()).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.amount = 16
	p.lifetime = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.gravity = Vector3(0, 0.15, 0)
	p.color = Color(1.0, 0.85, 0.4)
	p.position = Vector3(0, 0, 0.2)
	holder.add_child(p)
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.55)
	l.light_energy = 6.0
	l.spot_range = 4.0
	l.spot_angle = 14.0
	l.shadow_enabled = false
	l.position = Vector3(0, 0.9, 2.2)
	holder.add_child(l)
	l.look_at(holder.global_position if holder.is_inside_tree() else Vector3.ZERO)


## (19zi, five critics on 19zh: "warm pools of light on the resting heroes, cat and barkeep")
## a soft warm pool on the floor under someone, as if a lamp hung over them: a flat glow (a
## real light each would pass the phone's per-object light limit on the merged floor).
func _pool(at: Vector3, size: float) -> MeshInstance3D:
	if _pool_mat == null:
		_pool_mat = StandardMaterial3D.new()
		_pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_pool_mat.albedo_texture = U.soft_circle()
		_pool_mat.albedo_color = Color(1.0, 0.64, 0.32, 0.55)
	var q := QuadMesh.new()
	q.size = Vector2(size * 2.0, size * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _pool_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.x = -PI * 0.5
	mi.position = at + Vector3(0, 0.025, 0)
	add_child(mi)
	return mi


static var _pool_mat: StandardMaterial3D


## (19zi, five critics on 19zh: "a warm key and rim light on the hero and the interactables")
## the room's people (the hero, the resting heroes, the barkeep, the cat) stand in two lights of
## their own that touch nothing else: a warm lamp from the room's front and the fire's edge from
## behind. Directional, so they cost no per-object light places on the floor.
const PEOPLE_LAYER := 1 << 17


func light_person(n: Node) -> void:
	if n == null:
		return
	for gi in n.find_children("*", "GeometryInstance3D", true, false):
		var g := gi as GeometryInstance3D
		if g.layers != 0:
			g.layers |= PEOPLE_LAYER


func _people_lights() -> void:
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.85, 0.64)
	key.light_energy = 0.8
	key.light_cull_mask = PEOPLE_LAYER
	key.shadow_enabled = false
	key.rotation = Vector3(-0.85, 0.3, 0.0)   # (from the camera's side, down onto their fronts)
	add_child(key)
	var edge := DirectionalLight3D.new()
	edge.light_color = Color(1.0, 0.68, 0.36)
	edge.light_energy = 1.0
	edge.light_cull_mask = PEOPLE_LAYER
	edge.shadow_enabled = false
	edge.rotation = Vector3(-0.45, PI, 0.0)   # (from the hearth behind them)
	add_child(edge)


func _lights() -> void:
	# a warm fill from over the bar and the room's middle, so the corners aren't black
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.72, 0.45)
	fill.light_energy = 0.75   # (19zi: less of the flat wash, more pools)
	fill.omni_range = 9.0
	fill.shadow_enabled = false
	fill.position = Vector3(0, 4.2, 1.5)
	add_child(fill)
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.75, 0.45)
	cl.light_energy = 1.2
	cl.omni_range = 5.0
	cl.shadow_enabled = false
	cl.position = Vector3(0, 3.6, -1.0)
	add_child(cl)
	_candles.append(cl)
	# (19zf, the critics: "one muddy brown: rim-light the characters, cool the shadows") a
	# faint moonlight from behind and above: a cool edge on the heroes, props and signs
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.55, 0.68, 1.0)
	rim.light_energy = 0.55
	rim.shadow_enabled = false
	rim.rotation = Vector3(-0.75, PI + 0.35, 0.0)   # (from behind the back wall, down toward the camera)
	add_child(rim)
	var front := OmniLight3D.new()   # and the near floor out of the black
	front.light_color = Color(1.0, 0.8, 0.6)
	front.light_energy = 0.85   # (19zi: the bottom of the screen was dead black)
	front.omni_range = 7.0
	front.shadow_enabled = false
	front.position = Vector3(0, 3.0, 3.6)
	add_child(front)
	_people_lights()


# ---------------------------------------------------------------- alive

## The corner the camera is turned to ("bar", "feats" or ""): game.gd _tavern_look.
## (19zf, the critics: "the cabinet's names are mush from the room; slivers of the board's
## numbers at the screen's edge") the small words show only when you look at their corner.
var looking := ""
var _corner_words := {"bar": [], "feats": []}


func _process(delta: float) -> void:
	if TextSize.scale != _grown_at:
		_regrow()
	_t += delta
	var vr := get_viewport().get_visible_rect().size
	var wide := vr.x > vr.y * 0.75   # (a wide screen sees the whole board: its rows read there)
	for side: String in _corner_words:
		for l in _corner_words[side]:
			if is_instance_valid(l):
				(l as Node3D).visible = looking == side or (wide and side == "bar")
	if _fire_light:
		var f := 0.85 + 0.1 * sin(_t * 9.1) + 0.06 * sin(_t * 23.0 + 1.3) + 0.05 * sin(_t * 3.7)
		_flare = maxf(0.0, _flare - delta * 0.9)
		_fire_light.light_energy = 3.2 * f * (1.0 + 3.0 * _flare)
	for i in _candles.size():
		var c := _candles[i]
		if is_instance_valid(c):
			c.light_energy = (0.9 if c.omni_range < 3.0 else 1.2) * (0.92 + 0.08 * sin(_t * (7.0 + i) + i * 1.7))
	if _crypt_light:
		_crypt_light.light_energy = 2.2 * (0.8 + 0.2 * sin(_t * 1.6))
	_cat_tick(delta)
	_guest_tick(delta)
	_feat_tick(delta)
	for id: String in ["play", "continue"]:
		if _signs.has(id):
			(_signs[id].rim_mat as StandardMaterial3D).emission_energy_multiplier = 0.7 + 0.55 * (0.5 + 0.5 * sin(_t * 3.0))


# ---------------------------------------------------------------- life (five critics on 19w:
# "a stage set with nobody in it"; "nothing moves except the fire"): a cat asleep by the hearth,
# moonlight in from the window, dust in the firelight, and the cat, the barkeep, the fire and the
# hero all answer a tap (Game._tavern_tapped).

func _alive() -> void:
	# (19zj, five critics on 19zh: "the knight hides most of the cat"; on the floor by the hearth
	# the resting heroes and the barkeep stood in front of it) up on the warm mantel, over the
	# fire, where nothing stands in front of it
	_make_cat(Vector3(-0.5, 1.25, BACK + 0.74))   # (19zl: at the mantel's left end; in its middle the hero's head hid it)
	_cat.rotation.y = 0.12
	light_person(_cat)
	# cool moonlight in through the window, against the fire's orange
	var moon := OmniLight3D.new()
	moon.light_color = Color(0.5, 0.65, 1.0)
	moon.light_energy = 1.3
	moon.omni_range = 3.8
	moon.shadow_enabled = false
	moon.position = Vector3(1.55, 3.7, BACK + 0.9)
	add_child(moon)
	# dust drifting in the firelight
	var dust := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var dm := U.unlit(Color(1.0, 0.85, 0.6, 0.55), U.soft_circle()).duplicate() as StandardMaterial3D
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = dm
	dust.mesh = q
	dust.amount = 36
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(3.2, 1.6, 2.0)
	dust.direction = Vector3(0.3, 1.0, 0.1)
	dust.spread = 80.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.08
	dust.gravity = Vector3(0, 0.01, 0)
	dust.color = Color(1.0, 0.85, 0.6, 0.6)
	dust.position = Vector3(0, 1.9, -2.3)
	dust.visibility_aabb = AABB(Vector3(-4, -2, -3), Vector3(8, 4, 6))
	add_child(dust)


# ---------------------------------------------------------------- corners (step 3)
# The phone's picture is the room's middle; its two back corners are a look away (game.gd
# _tavern_look): the bar's corner with the chalkboard of the player's records, and the
# Feats cabinet's, one prize on its shelves for each Feat won.

const CHALK_AT := Vector3(-3.98, 2.48, BACK + 0.27)   # (hung in front of the wall's two posts)
const CHALK_H := 1.5
const CABINET_AT := Vector3(4.45, 0.0, BACK + 0.56)   # (in front of the wall's two posts)
const CABINET_W := 2.4
const CABINET_H := 2.75
const FEAT_COLS := 5
const FEAT_NAME_PX := 0.0016
## A Feat's prize, by the kind of look it gives: a glass orb for a glow, a crystal for an
## aura, a folded banner for an outfit, a crown cushion for a headwear.
var _feats := {}   # feat id -> its holder


## Where the camera stands to look at a corner: back from the corner's middle along a slant
## into the room, as far as it takes for the whole of it to fit a screen of `aspect` (width
## over height) at `fov` degrees, with room left at the top and bottom for the words and BACK.
const VIEW_FOV := 55.0

func view_pose(side: String, aspect: float) -> Transform3D:
	var bar := side == "bar"
	var at := CHALK_AT + Vector3(0.1, -0.02, 0) if bar else CABINET_AT + Vector3(0, CABINET_H * 0.52, 0)
	var size := Vector2(1.8, 1.8) if bar else Vector2(2.9, 3.2)
	var dir := (Vector3(0.1, 0.08, 1.0) if bar else Vector3(-0.12, 0.38, 1.0)).normalized()
	var tv := tan(deg_to_rad(VIEW_FOV * 0.5))
	var d := maxf(size.x * 0.5 / (tv * aspect), size.y * 0.5 / (tv * 0.68))
	var from := at + dir * d
	from.y -= d * tv * 0.05   # (the corner a little above the middle: BACK sits low)
	return global_transform * Transform3D(Basis.looking_at(at - from, Vector3.UP), from)


func _chalkboard(cfg: ConfigFile) -> void:
	var frame := _mat("beam")
	# (19zd: a taller board with bigger chalk, so on a phone it fills the corner view instead
	# of a strip of board under bare wall)
	_box(Vector3(1.62, CHALK_H + 0.12, 0.05), CHALK_AT + Vector3(0, 0, -0.01), frame)
	_box(Vector3(1.5, CHALK_H, 0.04), CHALK_AT + Vector3(0, 0, 0.01), U.mat(Color(0.07, 0.1, 0.08), 0.95))
	_box(Vector3(1.6, 0.05, 0.12), CHALK_AT + Vector3(0, -CHALK_H * 0.5 - 0.07, 0.05), frame)   # (the chalk ledge)
	_box(Vector3(0.12, 0.03, 0.03), CHALK_AT + Vector3(0.45, -CHALK_H * 0.5 - 0.035, 0.07), U.mat(Color(0.92, 0.92, 0.88), 0.9))
	var played := Game.record(cfg, "runs") > 0 or int(cfg.get_value("stats", "wins", 0)) > 0
	var combo := Game.record_best(cfg, "best_combo")
	var rows := [
		["DEEPEST FLOOR", str(int(cfg.get_value("stats", "best_floor", 1))) if played else "-"],
		["BEST SCORE", _chalk_n(int(cfg.get_value("stats", "best_score", 0)))],
		["BOSSES SLAIN", Hud.thousands(int(cfg.get_value("stats", "wins", 0)))],
		["SKELETONS", _chalk_n(roundi(Game.record(cfg, "kills")))],
		["KILLS IN A ROW", Hud.thousands(combo) if combo > 0 else "-"],
		["RUNS", Hud.thousands(maxi(roundi(Game.record(cfg, "runs")), int(cfg.get_value("stats", "wins", 0))))],
	]
	var chalk := Color(0.93, 0.93, 0.86, 0.92)
	var top := CHALK_H * 0.5
	var head := _chalk_label("THE TALLY", 62, chalk, CHALK_AT + Vector3(0, top - 0.17, 0.04))
	head.modulate = Color(1.0, 0.86, 0.55, 0.95)
	_corner_words.bar.append(head)
	_box(Vector3(1.0, 0.014, 0.01), CHALK_AT + Vector3(0, top - 0.3, 0.035), U.mat(Color(0.85, 0.85, 0.8), 0.9))
	for i in rows.size():
		var y := top - 0.43 - i * 0.165
		var l := _chalk_label(str(rows[i][0]), 40, chalk, CHALK_AT + Vector3(-0.66, y, 0.04))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var v := _chalk_label(str(rows[i][1]), 46, Color(1.0, 1.0, 0.95), CHALK_AT + Vector3(0.66, y, 0.04))
		_corner_words.bar.append_array([l, v])
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## A count on the board: "-" for none yet (like the Records screen, which hides empty rows).
static func _chalk_n(n: int) -> String:
	return Hud.thousands(n) if n > 0 else "-"


func _chalk_label(text: String, size: int, col: Color, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = size
	_grow(l, 0.0034, 0.0034 * 1.1)   # (Big text: a little; the board is only so wide)
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.position = at
	add_child(l)
	return l


## A tall oak cabinet against the back wall, right of the HEROES door: four shelves of five.
func _feat_cabinet() -> void:
	var oak := _mat("table")
	var beam := _mat("beam")
	var c := CABINET_AT
	var w := CABINET_W
	var h := CABINET_H
	_box(Vector3(w, h, 0.04), c + Vector3(0, h * 0.5, -0.26), _mat("panel"))   # back
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.09, h, 0.56), c + Vector3(sx * (w * 0.5 - 0.045), h * 0.5, 0.0), beam)
	_box(Vector3(w + 0.16, 0.12, 0.64), c + Vector3(0, h + 0.06, 0.0), beam)   # crown
	_box(Vector3(w + 0.1, 0.16, 0.6), c + Vector3(0, 0.08, 0.0), beam)        # plinth
	for r in 4:
		_box(Vector3(w - 0.1, 0.05, 0.5), c + Vector3(0, _shelf_y(r), 0.0), oak)
	var brass := U.mat(Color(0.7, 0.52, 0.26), 0.35)
	_box(Vector3(w * 0.5, 0.07, 0.025), c + Vector3(0, h + 0.2, 0.3), brass)
	var title := Label3D.new()
	title.text = "FEATS"
	title.font = _font
	title.font_size = 64
	title.pixel_size = 0.0042
	title.modulate = Color(1.0, 0.86, 0.5)
	title.outline_modulate = Color(0.12, 0.06, 0.02)
	title.outline_size = 12
	title.shaded = false
	title.position = c + Vector3(0, h + 0.2, 0.33)
	add_child(title)
	# a warm lamp inside, over the top shelf
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.5)
	l.light_energy = 1.4
	l.omni_range = 2.6
	l.shadow_enabled = false
	l.position = c + Vector3(0, h - 0.2, 0.55)
	add_child(l)


static func _shelf_y(row: int) -> float:
	return 0.32 + row * 0.6


func _feat_items(cfg: ConfigFile) -> void:
	for i in Feats.LIST.size():
		var f: Dictionary = Feats.LIST[i]
		var row := 3 - i / FEAT_COLS   # (the first Feats on the top shelf, at eye height)
		var col := i % FEAT_COLS
		var at := CABINET_AT + Vector3((col - (FEAT_COLS - 1) * 0.5) * 0.44, _shelf_y(row) + 0.025, 0.02)
		var holder := Node3D.new()
		holder.name = "Feat_" + str(f.id)
		holder.position = at
		add_child(holder)
		_feats[f.id] = holder
		var won := Feats.done(cfg, f.id)
		if won:
			_feat_prize(holder, str((f.look as Array)[0]), str((f.look as Array)[1]))
		else:
			var stand := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.09
			cm.bottom_radius = 0.11
			cm.height = 0.04
			stand.mesh = cm
			stand.material_override = U.mat(Color(0.16, 0.11, 0.07), 0.9)
			stand.position.y = 0.02
			holder.add_child(stand)
		var name_l := Label3D.new()
		name_l.text = str(f.name).to_upper()
		name_l.font = _font
		name_l.font_size = 40
		# (19ze: one size for every name, long ones on two lines, hung from the shelf's edge;
		# they ran from huge to unreadable, and sat over the prizes on the shelf below)
		# (19zk, five critics on 19zh: "the prizes on the shelf below poke through the names")
		# one line on a dark plate along the shelf's front edge, never hanging below it
		var nw := maxf(_font.get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 40).x, 1.0)
		_grow(name_l, FEAT_NAME_PX * 1.15, 0.385 / nw)
		var plate := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.41, 0.062, 0.012)
		plate.mesh = pb
		plate.material_override = U.mat(Color(0.1, 0.06, 0.035), 0.8) if won else U.mat(Color(0.08, 0.055, 0.04), 0.9)
		plate.position = Vector3(0, -0.05, 0.258)
		holder.add_child(plate)
		name_l.modulate = Color(1.0, 0.9, 0.65) if won else Color(0.6, 0.52, 0.42)
		name_l.outline_modulate = Color(0.1, 0.05, 0.02)
		name_l.outline_size = 8
		name_l.shaded = false
		name_l.position = Vector3(0, -0.05, 0.266)
		holder.add_child(name_l)
		_corner_words.feats.append(name_l)
		if not won:
			var q := Label3D.new()
			q.text = "?"
			q.font = _font
			q.font_size = 64
			q.pixel_size = 0.0035
			q.modulate = Color(0.55, 0.45, 0.35, 0.7)
			q.shaded = false
			q.position = Vector3(0, 0.2, 0.05)
			holder.add_child(q)


## One won Feat's prize on a little gold stand: the look it wins itself, not a stand-in
## (Jesse, Dec 21: "Do it", after the shelf showed every glow as one blue orb and every
## headwear as one crown). A glow is its own ring of light on a standing plate, an aura its
## own piece or charm in a column of its light, an outfit its own cloth and woven pattern on
## a dress form, a headwear the real piece on a linen head form.
func _feat_prize(holder: Node3D, slot: String, key: String) -> void:
	var look: Dictionary = (HeroStyle.EXTRA.get(slot, {}) as Dictionary).get(key, {})
	var gold := U.mat(Color(0.95, 0.72, 0.3), 0.3, 0.12)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cyl := func(r0: float, r1: float, hh: float, y: float) -> void:
		var cm := CylinderMesh.new()
		cm.top_radius = r1
		cm.bottom_radius = r0
		cm.height = hh
		cm.radial_segments = 14
		cm.rings = 1
		st.append_from(cm, 0, Transform3D(Basis(), Vector3(0, y + hh * 0.5, 0)))
	cyl.call(0.11, 0.09, 0.04, 0.0)   # the stand
	cyl.call(0.022, 0.022, 0.09, 0.04)
	var stand := MeshInstance3D.new()
	stand.mesh = st.commit()
	stand.material_override = gold
	holder.add_child(stand)
	const TOP := 0.13
	match slot:
		"glow":
			# The glow's own ring (its colours, outline and flow), on a dark plate turned up
			# to the room like a medallion, with its strike colour as the jewel at the middle.
			var tilt := Basis(Vector3.RIGHT, PI * 0.5 - 0.35)
			var at := Vector3(0, TOP + 0.14, 0)
			var plate := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.145
			pm.bottom_radius = 0.145
			pm.height = 0.025
			pm.radial_segments = 24
			plate.mesh = pm
			plate.material_override = U.mat(Color(0.05, 0.045, 0.05), 0.6)
			plate.transform = Transform3D(tilt, at)
			holder.add_child(plate)
			var rim := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.14
			tm.outer_radius = 0.16
			rim.mesh = tm
			rim.material_override = gold
			rim.transform = Transform3D(tilt, at)
			holder.add_child(rim)
			var ring := LookFx.ring(look.get("ring", Color.WHITE), look.get("ring2"), str(look.get("fx", "flow")) + ":" + str(look.get("shape", "")),
					0.14, 0.62, 1.0, HeroStyle.glow_tier(look))
			ring.transform = Transform3D(tilt, at + tilt.y * 0.014)
			holder.add_child(ring)
			var gem := MeshInstance3D.new()
			var gm := SphereMesh.new()
			gm.radius = 0.028
			gm.height = 0.056
			gem.mesh = gm
			gem.material_override = U.mat(look.get("bolt", Color.WHITE), 0.2, 1.4)
			gem.position = at + tilt.y * 0.02
			holder.add_child(gem)
		"aura":
			# The aura's own piece (the Grimoire, the storm cloud, the laurel wreath) or its
			# charm's picture, in a little column of its own light.
			var ink: Color = look.get("ink", Color.WHITE)
			var ink2: Color = look.get("ink2", look.get("spark", ink))
			holder.add_child(LookFx.shell(ink, ink2, 0.45, 0, 0.12, 0.38))
			var wrap := Node3D.new()
			holder.add_child(wrap)
			if PrizePiece.has_piece(look):
				var piece := PrizePiece.make(look, true)
				if piece != null:
					wrap.add_child(piece)
					# (19ze: the storm cloud's lightning falls a hero's height to the floor and
					# out to the sides; on the shelf it struck across the other prizes like
					# broken glass, so the cloud stands there without it)
					for n in piece.find_children("*", "MultiMeshInstance3D", true, false):
						(n as Node3D).visible = false
					_fit_prize(wrap, TOP + 0.02, 0.26, 0.3)
			else:
				var c := AuraThings.spec(look)
				var tex := AuraThings.pic(c) if not c.is_empty() else null
				if tex == null:
					tex = AuraThings.pic({"pic": str(AuraThings.KILL_PIC.get(str(look.get("motif", "")), "star4"))})
				if tex != null:
					var thing := AuraThings._pic_thing(tex, ink)
					thing.scale = Vector3.ONE * 0.13
					thing.position = Vector3(0, TOP + 0.15, 0.04)
					wrap.add_child(thing)
		"outfit":
			# The outfit itself: its cloth, trim and woven pattern (the heroes' own outfit
			# shader) on a little dress form, turning so the pattern moves.
			var form := MeshInstance3D.new()
			form.mesh = _dress_form()
			form.material_override = _outfit_cloth(look)
			var turn := Node3D.new()   # (the form and its neck turn together)
			turn.position.y = TOP
			turn.set_meta("spin", true)
			holder.add_child(turn)
			form.scale = Vector3.ONE * 0.27
			turn.add_child(form)
			var neck := MeshInstance3D.new()
			var nm := CylinderMesh.new()
			nm.top_radius = 0.025
			nm.bottom_radius = 0.035
			nm.height = 0.07
			neck.mesh = nm
			neck.material_override = U.mat(Color(0.62, 0.53, 0.4), 0.85)
			neck.position.y = 0.27 * 0.84 + 0.03
			turn.add_child(neck)
			var knob := MeshInstance3D.new()
			var km := SphereMesh.new()
			km.radius = 0.035
			km.height = 0.07
			knob.mesh = km
			knob.material_override = gold
			knob.position.y = 0.27 * 0.84 + 0.08
			turn.add_child(knob)
		"head":
			# The real headwear (feat_heads.gd, as a hero wears it) on a linen head form.
			var bust := Node3D.new()
			holder.add_child(bust)
			var linen := U.mat(Color(0.62, 0.53, 0.4), 0.85)
			var neck := MeshInstance3D.new()
			var nm := CylinderMesh.new()
			nm.top_radius = 0.2
			nm.bottom_radius = 0.26
			nm.height = 0.22
			neck.mesh = nm
			neck.material_override = linen
			neck.position.y = -0.12
			bust.add_child(neck)
			if key != "skull_helm":   # (the skull is the head)
				var hf := MeshInstance3D.new()
				var hm := SphereMesh.new()
				hm.radius = 0.52
				hm.height = 1.04
				hf.mesh = hm
				hf.material_override = linen
				hf.position.y = 0.35
				hf.scale = Vector3(1.0, 0.9, 1.0)
				bust.add_child(hf)
			bust.add_child(FeatHeads.make(key, "rogue", float(HeroStyle.HEAD_TOP.rogue), false, {}))
			_fit_prize(bust, TOP, 0.24 if key == "skull_helm" else 0.28, 0.3)
		_:
			var orb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.1
			sm.height = 0.2
			orb.mesh = sm
			orb.material_override = U.mat(Color(1.0, 0.8, 0.3), 0.25, 1.6)
			orb.position.y = TOP + 0.12
			holder.add_child(orb)


## Scales and moves `n` so what it draws stands on `base` (its middle over the stand), at
## most `h` tall and `w` wide.
static func _fit_prize(n: Node3D, base: float, h: float, w: float) -> void:
	var box := AABB()
	var first := true
	var todo: Array = [[n, Transform3D()]]
	while not todo.is_empty():
		var it: Array = todo.pop_back()
		for c in (it[0] as Node).get_children():
			if not c is Node3D:
				continue
			var t: Transform3D = (it[1] as Transform3D) * (c as Node3D).transform
			if c is GeometryInstance3D and not c is Label3D:
				var bb: AABB = t * (c as GeometryInstance3D).get_aabb()
				box = bb if first else box.merge(bb)
				first = false
			todo.append([c, t])
	if first or box.size.y <= 0.0:
		return
	var k := minf(h / box.size.y, w / maxf(maxf(box.size.x, box.size.z), 0.001))
	n.scale = Vector3.ONE * k
	n.position = Vector3(-(box.position.x + box.size.x * 0.5) * k, base - box.position.y * k, -(box.position.z + box.size.z * 0.5) * k)


static var _form_mesh: ArrayMesh
## A dress form, in a hero's own size (the outfit patterns are drawn to it): shoulders, a
## body narrowing to the waist and a flared hem. UV v runs from the collar (0) to the hem (1).
static func _dress_form() -> ArrayMesh:
	if _form_mesh != null:
		return _form_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [bottom r, top r, height, middle y]: hips to waist, waist to chest (flattened front to
	# back, like a body), the shoulders rounding over
	var parts := [[0.34, 0.27, 0.36, 0.18], [0.27, 0.37, 0.4, 0.56]]
	for p: Array in parts:
		var cm := CylinderMesh.new()
		cm.bottom_radius = p[0]
		cm.top_radius = p[1]
		cm.height = p[2]
		cm.radial_segments = 20
		cm.rings = 3
		cm.cap_top = false
		st.append_from(cm, 0, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.72)), Vector3(0, p[3], 0)))
	var sh := SphereMesh.new()   # the shoulders
	sh.radius = 0.4
	sh.height = 0.8
	sh.is_hemisphere = true
	sh.radial_segments = 20
	sh.rings = 6
	st.append_from(sh, 0, Transform3D(Basis().scaled(Vector3(1.32, 0.42, 0.68)), Vector3(0, 0.76, 0)))
	st.generate_normals()
	_form_mesh = st.commit()
	return _form_mesh


## The heroes' outfit shader on a little painted cloth: collar and hem in the trim colour,
## the body in the cloth colour (the Rogue's dye channels pick them out).
static func _outfit_cloth(look: Dictionary) -> Material:
	var img := Image.create(4, 16, false, Image.FORMAT_RGB8)
	var cloth := Color.from_hsv(0.6, 1.0, 0.55)    # (the Rogue's cloth channel, HeroStyle.CHANNELS)
	var trim := Color.from_hsv(0.045, 0.6, 0.62)   # (and his trim)
	for y in 16:
		for x in 4:
			img.set_pixel(x, y, trim if y < 2 or y > 13 else cloth)
	var src := StandardMaterial3D.new()
	src.albedo_texture = ImageTexture.create_from_image(img)
	src.roughness = 0.8
	return HeroStyle._material("rogue", {"a": look.get("a", Color.GRAY), "b": look.get("b", Color.WHITE), "pat": int(look.get("pat", 0))}, src)


## The Feat on the shelf under a tap, or "".
func feat_at(cam: Camera3D, pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id: String in _feats:
		var c := (_feats[id] as Node3D).global_position + Vector3(0, 0.2, 0)
		if cam.is_position_behind(c):
			continue
		var sp := cam.unproject_position(c)
		var r := maxf(cam.unproject_position(c + cam.global_transform.basis.x * 0.2).distance_to(sp), 20.0)
		var d := sp.distance_to(pos)
		if d < r and d < best_d:
			best_d = d
			best = id
	return best


func poke_feat(id: String) -> void:
	var p: Node3D = _feats.get(id)
	if p == null:
		return
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector3.ONE * 1.3, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# (19zh) a soft gold glow behind the tapped prize while its line is up
	if is_instance_valid(_feat_glow):
		_feat_glow.queue_free()
	var g := Sprite3D.new()
	g.texture = U.soft_circle()
	g.modulate = Color(1.0, 0.78, 0.32, 0.0)
	g.shaded = false
	g.pixel_size = 0.9 / maxf(float(g.texture.get_width()), 1.0)
	g.position = Vector3(0, 0.22, -0.1)
	p.add_child(g)
	_feat_glow = g
	var l := OmniLight3D.new()   # (and a warm light on it from the front)
	l.light_color = Color(1.0, 0.8, 0.45)
	l.light_energy = 0.0
	l.omni_range = 0.75
	l.shadow_enabled = false
	l.position = Vector3(0, 0.3, 0.35)
	g.add_child(l)
	var gt := g.create_tween().set_parallel()
	gt.tween_property(g, "modulate:a", 1.0, 0.12)
	gt.tween_property(l, "light_energy", 2.2, 0.12)
	gt.chain().tween_interval(2.2)
	gt.chain().tween_property(g, "modulate:a", 0.0, 0.5)
	gt.tween_property(l, "light_energy", 0.0, 0.5)
	gt.chain().tween_callback(g.queue_free)


var _feat_glow: Sprite3D


func _feat_tick(delta: float) -> void:
	for id: String in _feats:
		for c in (_feats[id] as Node3D).get_children():
			if c.has_meta("spin"):
				(c as Node3D).rotation.y += delta * 0.8


# ---------------------------------------------------------------- guests

## Bone Tavern step 2 (Jesse, Dec 21: "a hero sanctuary ... to chill in"): the player's other
## heroes rest round the room in their own looks while one stands ready; tap one to play as
## them. The best-seen places come first (a narrow phone shows the first two).
const GUEST_SPOTS := [
	# (19zf, the critics on 19zd: "crowded middle: the knight under TALLY, the warden behind
	# MODES, sitting on nothing". Back toward the fire and out from the hero's ring, on
	# cushions; the fourth at the front table, off a phone's screen.)
	{"at": Vector3(-2.1, 0, -1.25), "rot": PI + 0.75, "anim": "Sit_Floor_Idle", "cushion": true},   # (19zl: -1.62 sat in the hero's crossbow; -1.42, -1.85 over the Armory's doorway)   # on a cushion left of the hero, by the fire
	{"at": Vector3(1.6, 0, 1.15), "rot": PI - 0.75, "anim": "Sit_Floor_Idle", "cushion": true},   # (19zl: was 1.32, 1.78, buried under the NEXT line and the FEATS tab)      # on a cushion in front of the notice board, under the FEATS tab
	{"at": Vector3(-4.0, 0, -1.55), "rot": -PI * 0.5 - 0.5, "anim": "Idle"},              # back to the bar, facing the room
	{"at": Vector3(4.55, 0.02, 0.9), "rot": -PI * 0.5 + 0.55, "anim": "Sit_Chair_Idle"},   # on the far stool at the front table (seen on wide screens)
]
const GUEST_SCALE := 0.84
var guests_for := "?"   # (the hero standing ready when the guests were seated: game.gd seats them again when it changes)
var _guests: Array = []   # [{id, node}]


## Seats `defs` (dressed hero defs, best first) in GUEST_SPOTS, letting go of the ones there.
func set_guests(defs: Array, for_hero: String) -> void:
	guests_for = for_hero
	for g: Dictionary in _guests:
		if is_instance_valid(g.node):
			for m in ["cushion", "pool"]:
				if (g.node as Node).has_meta(m):
					((g.node as Node).get_meta(m) as Node).queue_free()
			(g.node as Node).queue_free()
	_guests.clear()
	for i in mini(defs.size(), GUEST_SPOTS.size()):
		var sp: Dictionary = GUEST_SPOTS[i]
		var def: Dictionary = defs[i]
		var v := CharacterVisual.new()
		v.name = "Guest_" + str(def.id)
		add_child(v)
		v.build(Heroes.look(def, true))
		light_person(v)
		v.position = sp.at
		v.rotation.y = sp.rot
		v.scale = Vector3.ONE * GUEST_SCALE
		if sp.get("cushion", false):
			var cu := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.36
			cm.bottom_radius = 0.4
			cm.height = 0.1
			cm.radial_segments = 16
			cu.mesh = cm
			cu.material_override = U.mat(Color(0.42, 0.1, 0.08), 0.85)
			cu.position = sp.at + Vector3(0, 0.05, 0)
			cu.scale = Vector3(1.0, 1.0, 0.85)
			add_child(cu)
			v.set_meta("cushion", cu)
			v.position.y += 0.08
		v.set_meta("pool", _pool(sp.at, 1.15))
		# (the pedestal's strong edge light made a resting hero glow like a ghost: a faint one)
		var rim := v._tint_mat as ShaderMaterial
		if rim and rim.get_shader_parameter("power") != null:
			var rc: Color = rim.get_shader_parameter("rim")
			# (19zi, the critics on 19zh: "the resting heroes melt into the brown floor") a warm
			# firelit edge, half the pedestal's
			rim.set_shader_parameter("rim", Color(1.0, 0.78, 0.5, rc.a * 0.55))
			rim.set_shader_parameter("power", 3.0)
		if str(sp.anim).begins_with("Sit_Floor"):
			# (sat on the floor, a drawn sword pointed at the hero and a crossbow lay in a lap:
			# their arms are put down beside them, out of sight)
			for att in v.find_children("*", "BoneAttachment3D", true, false):
				if str((att as BoneAttachment3D).bone_name).begins_with("handslot"):
					(att as Node3D).visible = false
		var a := v._anim
		var n := str(sp.anim)
		if a and a.has_animation(n):
			a.get_animation(n).loop_mode = Animation.LOOP_LINEAR
			v._anim_names["idle"] = n
			a.play(n, 0.0)
			a.seek(randf() * a.get_animation(n).length, true)
		_guests.append({"id": str(def.id), "node": v})


## (19zb: the resting heroes sat in one loop like dolls) now and then one of them says
## something to the room, turning a little as they talk; the one at the bar does a move too.
const GUEST_LINES := {
	"rogue": ["Anyone seen my other knife?", "Floor six is all traps. Love it.", "I counted the King's teeth. Twice."],
	"knight": ["A fine night for a rest.", "My shield needs a polish.", "Who left mud on my cape?"],
	"barbarian": ["Another mug! For the axe!", "I hit one so hard it said sorry.", "Can I pet the cat?"],
	"mage": ["Shh. I'm reading.", "That fire could use a spell.", "The Archivist owes me a book."],
	"warden": ["The chain stays on.", "Quiet tonight. Too quiet.", "I've hauled worse up those stairs."],
}
var _next_chat := 6.0
var _last_chatter := ""

func _guest_tick(delta: float) -> void:
	if _guests.is_empty():
		return
	_next_chat -= delta
	if _next_chat > 0.0:
		return
	for k in _said:
		if is_instance_valid(_said[k]):
			_next_chat = 1.5
			return   # (someone is talking already: a little later)
	_next_chat = randf_range(7.0, 12.0)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var seen := []
	for i in _guests.size():
		var v := _guests[i].node as Node3D
		if not is_instance_valid(v) or _guests[i].id == _last_chatter or cam.is_position_behind(v.global_position):
			continue
		var sp := cam.unproject_position(v.global_position + Vector3(0, 0.8, 0))
		if sp.x > vp.x * 0.06 and sp.x < vp.x * 0.94 and sp.y > vp.y * 0.25 and sp.y < vp.y * 0.8:
			seen.append(i)
	if seen.is_empty():
		return
	var gi: int = seen[randi() % seen.size()]
	var g: Dictionary = _guests[gi]
	var gv := g.node as CharacterVisual
	_last_chatter = g.id
	var lines: Array = GUEST_LINES.get(g.id, [])
	if lines.is_empty():
		return
	var standing := not str(GUEST_SPOTS[gi].anim).begins_with("Sit")
	var head := gv.global_position + Vector3(0, (2.0 if standing else 1.35) * GUEST_SCALE, 0)
	say(g.id, head, str(lines[randi() % lines.size()]))
	Sfx.play("voice", 0.45, float(Heroes.get_hero(g.id).get("voice", 1.0)))
	var rest := float(GUEST_SPOTS[gi].rot)
	var tw := gv.create_tween()
	tw.tween_property(gv, "rotation:y", rest - 0.3, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gv, "scale", Vector3(1.0, 1.05, 1.0) * GUEST_SCALE, 0.15)
	tw.tween_property(gv, "scale", Vector3.ONE * GUEST_SCALE, 0.2)
	tw.tween_interval(1.6)
	tw.tween_property(gv, "rotation:y", rest, 0.5).set_trans(Tween.TRANS_SINE)
	if standing:
		gv.emote(["Interact", "Cheer"].slice(randi() % 2, 2))


## The guest hero under a tap, or "".
func guest_at(cam: Camera3D, pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for g: Dictionary in _guests:
		var v := g.node as Node3D
		if not is_instance_valid(v):
			continue
		var c := v.global_position + Vector3(0, 0.75, 0)
		if cam.is_position_behind(c):
			continue
		var sp := cam.unproject_position(c)
		var r := maxf(cam.unproject_position(c + cam.global_transform.basis.x * 0.55).distance_to(sp), 26.0)
		var d := sp.distance_to(pos)
		if d < r and d < best_d:
			best_d = d
			best = str(g.id)
	return best


## Where guest `id` sits (for the swap's puff), or Vector3.INF.
func guest_pos(id: String) -> Vector3:
	for g: Dictionary in _guests:
		if g.id == id and is_instance_valid(g.node):
			return (g.node as Node3D).global_position
	return Vector3.INF


## A ginger cat asleep curled up by the hearth: round shapes like the rest of the room's
## people, its side rising and falling, a "z" drifting up now and then.
func _make_cat(at: Vector3) -> void:
	_cat = Node3D.new()
	_cat.name = "Cat"
	_cat.position = at
	_cat.rotation.y = 0.4
	_cat.scale = Vector3.ONE * 1.6
	add_child(_cat)
	var fur := U.mat(Color(0.9, 0.52, 0.2), 0.85)
	var stripe := U.mat(Color(0.6, 0.3, 0.1), 0.85)
	var pale := U.mat(Color(1.0, 0.88, 0.72), 0.85)
	var ink := U.mat(Color(0.12, 0.07, 0.05), 0.6)
	_cat_body = Node3D.new()
	_cat.add_child(_cat_body)
	_ball(_cat_body, Vector3(0.4, 0.22, 0.3), Vector3(0, 0.11, 0), fur)
	for i in 3:
		var sb := _ball(_cat_body, Vector3(0.06, 0.05, 0.26), Vector3(-0.12 + i * 0.1, 0.2, -0.01), stripe)
		sb.rotation.y = 0.1 * (i - 1)
	# the tail wrapped round its front
	for i in 6:
		var a := -2.2 + i * 0.5
		var r := 0.035 - i * 0.003
		_ball(_cat, Vector3(r, r, r) * 2.0, Vector3(cos(a) * 0.22, 0.04, -sin(a) * 0.17), stripe if i % 2 == 0 else fur)
	_ball(_cat, Vector3(0.08, 0.05, 0.08), Vector3(0.13, 0.03, 0.13), pale)   # (its front paws)
	_ball(_cat, Vector3(0.08, 0.05, 0.08), Vector3(0.21, 0.03, 0.09), pale)
	_cat_head = Node3D.new()
	_cat_head.position = Vector3(0.17, 0.12, 0.08)
	_cat.add_child(_cat_head)
	_ball(_cat_head, Vector3(0.18, 0.15, 0.16), Vector3.ZERO, fur)
	_ball(_cat_head, Vector3(0.08, 0.05, 0.05), Vector3(0.0, -0.03, 0.07), pale)   # (its muzzle)
	_ball(_cat_head, Vector3(0.02, 0.015, 0.015), Vector3(0.0, -0.01, 0.097), U.mat(Color(0.9, 0.45, 0.45), 0.6))
	for sx in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.035, 0.007, 0.005)
		eye.mesh = em
		eye.material_override = ink
		eye.position = Vector3(sx * 0.04, 0.015, 0.078)
		eye.name = "Eye"
		_cat_head.add_child(eye)
		var ear := Node3D.new()
		ear.position = Vector3(sx * 0.05, 0.06, -0.005)
		ear.rotation.z = -sx * 0.35
		_cat_head.add_child(ear)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.035
		cm.height = 0.07
		cm.radial_segments = 4
		cone.mesh = cm
		cone.material_override = fur
		cone.position = Vector3(0, 0.03, 0)
		ear.add_child(cone)
		_cat_ears.append(ear)
	_cat_head.rotation = Vector3(0.25, 0.3, 0.15)   # (resting on its paws)


func _ball(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 14
	sm.rings = 7
	mi.mesh = sm
	mi.material_override = mat
	mi.scale = size
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cat_tick(delta: float) -> void:
	if _cat == null:
		return
	var awake := _cat_awake > 0.0
	_cat_awake = maxf(0.0, _cat_awake - delta)
	_cat_body.scale = Vector3(1.0, 1.0 + 0.06 * sin(_t * 2.1), 1.0 + 0.03 * sin(_t * 2.1))
	var want := Vector3(-0.35, 0.7, 0.0) if awake else Vector3(0.25, 0.3, 0.15)
	_cat_head.rotation = _cat_head.rotation.lerp(want, 1.0 - exp(-8.0 * delta))
	for e in _cat_head.get_children():
		if e.name.begins_with("Eye"):
			(e as Node3D).scale.y = lerpf((e as Node3D).scale.y, 2.6 if awake else 1.0, 1.0 - exp(-10.0 * delta))
	for i in _cat_ears.size():
		var tw := 0.25 * sin(_t * 18.0) if awake and fmod(_t, 1.6) < 0.25 else 0.0
		_cat_ears[i].rotation.x = tw
	if not awake:
		_next_z -= delta
		if _next_z <= 0.0:
			_next_z = randf_range(2.6, 4.0)
			_float_word(_cat_head.global_position + Vector3(0.05, 0.15, 0), "z", Color(0.85, 0.9, 1.0), 0.004, 1.6)


## A word drifting up and fading out (the cat's z, a pop of the fire).
func _float_word(at: Vector3, text: String, col: Color, px: float, life: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = 64
	l.pixel_size = px
	l.modulate = col
	l.outline_modulate = Color(0.08, 0.05, 0.04)
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	add_child(l)
	l.global_position = at
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "global_position", at + Vector3(0.15, 0.55, 0), life)
	tw.tween_property(l, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)


## A speech bubble over a speaker: dark words on a parchment bubble whose tail points down
## at `head` (the top of the speaker's head), kept on screen (the tail still finds the
## speaker), gone after a while. One at a time.
## (19ze, the 5 critics on 19zd: "lines float with no bubble or tail: who is talking?")
const SAY_PX := 0.0042   # (m per pixel of the words at their font size)
const SAY_FONT := 60
const SAY_WRAP := 400.0
const SAY_PAD := Vector2(30, 20)
const SAY_TAIL := 34.0


func say(who: String, head: Vector3, text: String) -> void:
	# (one at a time: the barkeep's and the hero's lines ran over each other)
	for k in _said:
		if is_instance_valid(_said[k]):
			(_said[k] as Node3D).queue_free()
	_said.clear()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var sz := _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, SAY_WRAP, SAY_FONT)
	var body := sz + SAY_PAD * 2.0   # (pixels of the words' size)
	var px := SAY_PX * TextSize.scale   # (the Text size setting makes the bubbles bigger too)
	var cb := cam.global_transform.basis
	var root := Node3D.new()
	add_child(root)
	var centre := head + cb.y * ((body.y * 0.5 + SAY_TAIL) * px)
	# Kept on screen: the body slides in from the edge, the tail stays over the speaker.
	var vp := get_viewport().get_visible_rect().size
	var shift := 0.0
	if not cam.is_position_behind(centre):
		var c_px := cam.unproject_position(centre)
		var ppm := cam.unproject_position(centre + cb.x).distance_to(c_px)
		if ppm > 1.0:
			var half := body.x * 0.5 * px * ppm
			var margin := vp.x * 0.03
			if c_px.x - half < margin:
				shift = (margin - (c_px.x - half)) / ppm
			elif c_px.x + half > vp.x - margin:
				shift = (vp.x - margin - (c_px.x + half)) / ppm
			var top := c_px.y - body.y * 0.5 * px * ppm
			if top < vp.y * 0.12:   # (not under the logo and the top bar)
				centre -= cb.y * ((vp.y * 0.12 - top) / ppm)
			# (19zj, five critics on 19zh: "the bubbles cover ARMORY and MODES") moved off the
			# doors' and the notice board's names and off the hero's face: the nearest place,
			# sideways or up, that covers none of them (the tail still points at the speaker)
			var c2 := cam.unproject_position(centre)
			var hh := body.y * 0.5 * px * ppm
			var keep := _sign_rects(cam)
			var face := Rect2()
			if who != "hero" and Game.hero != null:
				var hr := _head_rect(cam, Game.hero.global_position)
				if hr.size.x > 0.0:
					keep.append(hr)
					face = hr
			var b0 := Rect2(c2.x + shift * ppm - half, c2.y - hh, half * 2.0, hh * 2.0)
			var tries: Array = [Vector2.ZERO]
			for r: Rect2 in keep:
				var lx := r.position.x - 6.0 - b0.end.x
				var rx := r.end.x + 6.0 - b0.position.x
				var uy := r.position.y - 6.0 - b0.end.y
				tries.append_array([Vector2(lx, 0), Vector2(rx, 0), Vector2(0, uy), Vector2(lx, uy), Vector2(rx, uy)])
			var best := Vector2.ZERO
			var best_cost := INF
			var reach := vp.y * 0.1   # (19zl: further and the bubble lost its speaker: then it stays, over the least)
			for t: Vector2 in tries:
				if t.length() > reach * 2.2:
					continue
				var b := Rect2(b0.position + t, b0.size)
				if b.position.x < margin - 0.5 or b.end.x > vp.x - margin + 0.5 or b.position.y < vp.y * 0.12 - 0.5:
					continue
				var over := 0.0
				for r: Rect2 in keep:
					over += b.intersection(r).get_area()
				var cost := over * 100.0 + absf(t.x) * 1.6 + absf(t.y)
				# (19zm: further than that only to leave the hero's face clear: "hides half of Wren's face")
				if t.length() > reach:
					cost += 1e8
				if face.has_area() and b.intersection(face).get_area() > face.get_area() * 0.04:
					cost += 1e9
				# (up keeps the tail on its speaker better than far sideways)
				if cost < best_cost:
					best_cost = cost
					best = t
			shift += best.x / ppm
			centre -= cb.y * (best.y / ppm)
	root.global_transform = Transform3D(cb, centre + cb.x * shift)
	var tail_x := clampf(-shift / px, -body.x * 0.5 + 26.0, body.x * 0.5 - 26.0)
	var pic := Sprite3D.new()
	pic.texture = _bubble_pic(body, tail_x)
	pic.pixel_size = px * 2.0   # (the picture is drawn at half size)
	pic.position = Vector3(0, -SAY_TAIL * 0.5 * px, 0)
	pic.no_depth_test = true
	pic.render_priority = 5
	pic.shaded = false
	pic.double_sided = false
	root.add_child(pic)
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = SAY_FONT
	l.pixel_size = px
	l.modulate = Color(0.2, 0.11, 0.05)
	l.outline_size = 0
	l.no_depth_test = true
	l.render_priority = 6
	l.shaded = false
	l.double_sided = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = SAY_WRAP
	l.position = Vector3(0, 0, 0.002)
	root.add_child(l)
	root.scale = Vector3.ONE * 0.6
	_said[who] = root
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(pic, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(root.queue_free)


## The screen box of a hero's head and shoulders standing at `foot`.
func _head_rect(cam: Camera3D, foot: Vector3) -> Rect2:
	var cb := cam.global_transform.basis
	var r := Rect2()
	var first := true
	for p: Vector3 in [foot + Vector3(0, 1.55, 0) - cb.x * 0.38, foot + Vector3(0, 1.55, 0) + cb.x * 0.38, foot + Vector3(0, 0.7, 0)]:
		if cam.is_position_behind(p):
			return Rect2()
		var sp := cam.unproject_position(p)
		r = Rect2(sp, Vector2.ZERO) if first else r.expand(sp)
		first = false
	return r


## The screen boxes of the doors' and the notice board's names (and their tags over them).
func _sign_rects(cam: Camera3D) -> Array:
	var out := []
	for id in ["heroes", "armory", "modes"]:
		var h := find_child("Sign_" + id, true, false) as Node3D
		if h == null or not h.is_visible_in_tree():
			continue
		var w := float(h.get_meta("w", 1.0))
		var r := Rect2()
		var first := true
		for cx in [-0.5, 0.5]:
			for cy in [-0.2, 0.42]:
				var p := h.global_transform * Vector3(cx * w, cy, 0.0)
				if cam.is_position_behind(p):
					continue
				var sp := cam.unproject_position(p)
				r = Rect2(sp, Vector2.ZERO) if first else r.expand(sp)
				first = false
		if not first:
			out.append(r)
	return out


## The bubble's picture at half size: a parchment box `body` (pixels) with a dark rim and
## rounded corners, and a tail under it `tail_x` pixels from its middle.
static func _bubble_pic(body: Vector2, tail_x: float) -> ImageTexture:
	var w := int(ceil(body.x * 0.5)) + 4
	var bh := int(ceil(body.y * 0.5)) + 4
	var h := bh + int(SAY_TAIL * 0.5)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var fill := Color(0.97, 0.91, 0.76)
	var rim := Color(0.24, 0.13, 0.06)
	var r := 11.0
	var edge := 2.5
	var tx := w * 0.5 + tail_x * 0.5
	var tip := Vector2(tx - 6.0, h - 1.0)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			# the box: distance outside a rounded rectangle
			var q := Vector2(absf(p.x - w * 0.5) - (w * 0.5 - 2.0 - r), absf(p.y - bh * 0.5) - (bh * 0.5 - 2.0 - r))
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r
			# the tail: a triangle from the box's bottom to the tip
			var t := 1.0
			if p.y > bh - 14.0:
				var k := clampf((p.y - (bh - 8.0)) / (tip.y - (bh - 8.0)), 0.0, 1.0)
				var cx := lerpf(tx, tip.x, k)
				var half := lerpf(11.0, 0.0, k)
				t = absf(p.x - cx) - half
			var dd := minf(d, t) if p.y > bh - 14.0 else d
			if dd < 0.5:
				var a := clampf(0.5 - dd, 0.0, 1.0)
				var c := rim if dd > -edge else fill
				img.set_pixel(x, y, Color(c, a))
	return ImageTexture.create_from_image(img)


const KEEPER_LINES := ["Another round?", "Mind the trapdoor, hero.", "We don't serve the living. Usually.",
		"Wipe your boots. Bones everywhere.", "Heads on the wall? Bring me more.", "The cat bites. I don't."]

## What's under a tap in the room (not a door or a plaque): "cat", "keeper", "fire" or "".
func thing_at(cam: Camera3D, pos: Vector2) -> String:
	var spots := {}
	if _cat != null:
		spots["cat"] = [_cat.global_position + Vector3(0, 0.2, 0), 0.5]
	if is_instance_valid(_keeper):
		spots["keeper"] = [_keeper.global_position + Vector3(0, 1.0, 0), 0.7]
	spots["fire"] = [global_transform * Vector3(0, 0.5, BACK + 0.6), 0.6]
	var best := ""
	var best_d := INF
	for k: String in spots:
		var c: Vector3 = spots[k][0]
		if cam.is_position_behind(c):
			continue
		var sp := cam.unproject_position(c)
		var r := maxf(cam.unproject_position(c + cam.global_transform.basis.x * float(spots[k][1])).distance_to(sp), 22.0)
		var d := sp.distance_to(pos)
		if d < r and d < best_d:
			best_d = d
			best = k
	return best


## (19zl) the barkeep stands before the Armory's doorway on a narrow phone: a tap on his
## body is his, before the door's (a tighter ring than thing_at's, so the door keeps the rest)
func keeper_at(cam: Camera3D, pos: Vector2) -> bool:
	if not is_instance_valid(_keeper):
		return false
	var c := _keeper.global_position + Vector3(0, 0.9, 0)
	if cam.is_position_behind(c):
		return false
	var sp := cam.unproject_position(c)
	var r := maxf(cam.unproject_position(c + cam.global_transform.basis.x * 0.36).distance_to(sp), 18.0)
	return sp.distance_to(pos) < r


## A tapped thing answers.
func poke(id: String) -> void:
	match id:
		"cat":
			var was_awake := _cat_awake > 0.0
			_cat_awake = 2.6
			say("cat", _cat_head.global_position + Vector3(0, 0.25, 0), ["mrrp?", "prrr...", "mew!"][randi() % 3] if not was_awake else "HSS!")
		"keeper":
			_keeper_line = (_keeper_line + 1 + randi() % 2) % KEEPER_LINES.size()
			say("keeper", _keeper.global_position + Vector3(0, 1.95, 0), KEEPER_LINES[_keeper_line])   # (say() keeps it on screen)
			Sfx.play("clink", 0.6)
			var tw := _keeper.create_tween()
			var r := _keeper.rotation.y
			tw.tween_property(_keeper, "rotation:y", r - 0.5, 0.15)
			tw.tween_interval(1.6)
			tw.tween_property(_keeper, "rotation:y", r, 0.4)
		"fire":
			_flare = 1.0
			Sfx.play("ignite", 0.45, randf_range(0.9, 1.1))
			var sp := CPUParticles3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.1, 0.1)
			var m := U.unlit(Color(1.0, 0.6, 0.2), U.soft_circle()).duplicate() as StandardMaterial3D
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			q.material = m
			sp.mesh = q
			sp.amount = 60
			sp.lifetime = 1.3
			sp.one_shot = true
			sp.explosiveness = 0.9
			sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			sp.emission_box_extents = Vector3(0.35, 0.05, 0.1)
			sp.direction = Vector3(0, 1, 0.4)
			sp.spread = 35.0
			sp.initial_velocity_min = 1.5
			sp.initial_velocity_max = 3.2
			sp.gravity = Vector3(0, -1.5, 0)
			sp.color = Color(1.0, 0.7, 0.3)
			sp.position = Vector3(0, 0.3, BACK + 0.45)
			add_child(sp)
			sp.emitting = true
			get_tree().create_timer(1.6).timeout.connect(sp.queue_free)


## The env the room asks for (Game applies it while the tavern shows).
static func dress_env(env: Environment) -> void:
	env.background_color = Color(0.02, 0.015, 0.01)
	# (19zi, five critics on 19zh: "one brown-orange value covers everything") the shadows a
	# cool dusk blue, so the fire, candles and lamps read warm against them
	env.ambient_light_color = Color(0.36, 0.37, 0.5)
	env.ambient_light_energy = 0.6
	env.fog_light_color = Color(0.08, 0.05, 0.03)


## The door (play/heroes/armory/modes) under a tap at screen point `pos`, "" for none.
func door_at(cam: Camera3D, pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id: String in DOORS:
		var d: Dictionary = DOORS[id]
		var at: Vector3 = _crypt.position if id == "play" and _crypt != null else d.at
		var c := global_transform * (at + Vector3(0, float(d.tap), 0))
		if cam.is_position_behind(c):
			continue
		var sp := cam.unproject_position(c)
		var r := maxf(cam.unproject_position(c + cam.global_transform.basis.x * 0.75).distance_to(sp), 24.0)
		var dist := sp.distance_to(pos)
		if dist < r * 1.3 and dist < best_d:
			best_d = dist
			best = id
	return best


## Where the hero walks to for door `id` (PLAY: the trapdoor's back edge, under its sign).
func door_spot(id: String) -> Vector3:
	if id == "play" and _main != "" and _signs.has(_main):
		return global_transform * ((_signs[_main].foot as Vector3) + Vector3(0, 0, -0.45))
	if id == "play" and _crypt != null:
		return global_transform * (_crypt.position + Vector3(0, 0, -HOLE_D * 0.5 - 0.3))
	return global_transform * (DOORS[id].walk as Vector3)


## The title buttons as signs standing on the floor (Jesse, Dec 21 2026: "doors for
## everything"). Each stands just where its button is on the screen (the button, unseen, still
## takes the tap): its foot on the floor under the button's lower edge, facing the camera, as
## tall and wide as the button. The trapdoor opens in front of PLAY.
const SIGN_LOOKS := {
	"play": [Color(0.18, 0.5, 0.16), Color(0.09, 0.3, 0.08), Color(0.55, 1.0, 0.45)],
	"continue": [Color(0.74, 0.4, 0.1), Color(0.44, 0.2, 0.05), Color(1.0, 0.86, 0.5)],   # (19zl: warmer; the old gold read "muddy olive" under the warm lights)
	"quick": [Color(0.32, 0.14, 0.55), Color(0.18, 0.07, 0.32), Color(0.8, 0.6, 1.0)],
	"start": [Color(0.26, 0.24, 0.27), Color(0.14, 0.13, 0.15), Color(0.75, 0.72, 0.68)],
	"pass": [Color(0.62, 0.42, 0.12), Color(0.38, 0.24, 0.06), Color(1.0, 0.8, 0.35)],
	"plain": [Color(0.5, 0.34, 0.19), Color(0.3, 0.19, 0.1), Color(1.0, 0.84, 0.58)],   # (NEW RUN beside CONTINUE; 19zl: lighter, it was brown on the brown floor)
	"armed": [Color(0.66, 0.14, 0.1), Color(0.38, 0.06, 0.04), Color(1.0, 0.45, 0.35)],   # (its second tap)
}

func place_props(cam: Camera3D, props: Array, hatch := Rect2()) -> void:
	var seen := {}
	for p: Dictionary in props:
		var id: String = p.id
		if not SIGN_LOOKS.has(id):
			continue
		var sg: Dictionary = _signs.get(id, {})
		if sg.is_empty():
			sg = _make_sign(id)
			_signs[id] = sg
		_sign_look(sg, str(p.get("look", id)))
		if _fit_sign(cam, sg, p):
			seen[id] = true
	for id: String in _signs:
		(_signs[id].node as Node3D).visible = seen.has(id)
	var main := "continue" if seen.has("continue") else "play"
	_main = main if seen.has(main) else ""
	# the way down opens in the gap in front of the main sign (or, with none, behind PLAY)
	var placed := false
	if _main != "" and hatch.has_area():
		var inv := global_transform.affine_inverse()
		var c := _floor_hit(cam, hatch.get_center())
		var near := _floor_hit(cam, Vector2(hatch.get_center().x, hatch.end.y))
		var far := _floor_hit(cam, Vector2(hatch.get_center().x, hatch.position.y))
		if c != Vector3.INF and near != Vector3.INF and far != Vector3.INF:
			var deep := clampf(absf((inv * near).z - (inv * far).z) * 0.9, 0.55, 1.3)
			var wide := clampf((_signs[_main].size as Vector2).x * 0.5, 0.9, 1.5)
			var at := inv * c
			at.y = 0.0
			_set_hole(at, Vector2(wide, deep))
			placed = true
	if not placed and seen.has("play"):
		var foot: Vector3 = _signs.play.foot
		_set_hole(foot - Vector3(0, 0, HOLE_D * 0.5 + 0.1))
	_crypt.visible = _main != ""
	if _arrow != null:
		# (only to a new player, at PLAY: beside a veteran's CONTINUE it "looked like a leftover
		# video play button"; from the left, where PLAY's row has QUICK, it would cover that sign)
		_arrow.visible = show_arrow and main == "play" and seen.has(main) and not seen.has("quick")
		if _arrow.visible:
			var sg: Dictionary = _signs[main]
			var sz: Vector2 = sg.size
			_arrow.position = (sg.foot as Vector3) + Vector3(-sz.x * 0.5 - 0.35 - 0.15 * absf(sin(_t * 4.0)), sz.y * 0.5, 0.1)


## (19zh, five critics on 19zd: "the Big text setting doesn't reach the room's words") the
## room's small words (shield and Feat names, the Tally, the doors' tags) are `base` pixel size
## times TextSize.scale, never over `cap`; turning Big text on or off sets them again.
var _grow_labels: Array = []   # [Label3D, base, cap]
var _grown_at := -1.0


func _grow(l: Label3D, base: float, cap := INF) -> void:
	_grow_labels.append([l, base, cap])
	_size_grown(l, base, cap)


func _size_grown(l: Label3D, base: float, cap: float) -> void:
	l.pixel_size = minf(base * TextSize.scale, cap)
	if l.has_meta("wrap_w"):
		l.width = float(l.get_meta("wrap_w")) / l.pixel_size


func _regrow() -> void:
	_grown_at = TextSize.scale
	var keep := []
	for e: Array in _grow_labels:
		if is_instance_valid(e[0]):
			_size_grown(e[0], e[1], e[2])
			keep.append(e)
	_grow_labels = keep


## The gold tags (UPGRADE, NEW LOOKS, DAILY READY) over the doors' and notice board's signs.
func set_door_tags(tags: Dictionary) -> void:
	for id: String in ["heroes", "armory", "modes"]:
		var text: String = tags.get(id, "")
		var l: Label3D = _door_tags.get(id)
		if l == null:
			if text == "":
				continue
			var holder := find_child("Sign_" + id, true, false) as Node3D
			if holder == null:
				continue
			l = _tag_label()
			holder.add_child(l)
			l.position = Vector3(0, 0.3, 0.08)
			_door_tags[id] = l
		l.text = text
		l.visible = text != ""


func _tag_label() -> Label3D:
	var l := Label3D.new()
	l.font = _font
	l.font_size = 48
	_grow(l, 0.0032)
	l.modulate = Color(0.16, 0.09, 0.02)
	l.outline_modulate = Color(1.0, 0.78, 0.25)
	l.outline_size = 22
	l.shaded = false
	l.no_depth_test = false
	return l


func _make_sign(id: String) -> Dictionary:
	var node := Node3D.new()
	node.name = "Sign_" + id
	add_child(node)
	var look: Array = SIGN_LOOKS[id]
	var paint := ShaderMaterial.new()
	paint.shader = _shader_surface
	_paint(paint, 0, look[0], look[1], 1.0, 0.16)
	paint.set_shader_parameter("lit", 0.9)
	var board := MeshInstance3D.new()
	board.mesh = BoxMesh.new()
	board.material_override = paint
	node.add_child(board)
	# a glowing rim (it breathes on PLAY and CONTINUE) and the oak legs it stands on
	var rim := MeshInstance3D.new()
	rim.mesh = BoxMesh.new()
	var rm := StandardMaterial3D.new()
	rm.albedo_color = (look[2] as Color).darkened(0.3)
	rm.emission_enabled = true
	rm.emission = look[2]
	rm.emission_energy_multiplier = 0.6
	rim.material_override = rm
	node.add_child(rim)
	# (Dec 21 "they still read as wooden buttons": an oak cap along the top, iron plates on its
	# corners, nail heads, and a slight lean, as a board knocked together and stood up)
	var cap := MeshInstance3D.new()
	cap.mesh = BoxMesh.new()
	cap.material_override = _mat("table")
	node.add_child(cap)
	# (five critics on 19w: "flat pure-black squares, placeholders": hammered brass, lit)
	var iron := U.mat(Color(0.62, 0.46, 0.24), 0.38, 0.25)
	var corners: Array[MeshInstance3D] = []
	for i in 4:
		var c := MeshInstance3D.new()
		c.mesh = BoxMesh.new()
		c.material_override = iron
		node.add_child(c)
		corners.append(c)
	var legs: Array[MeshInstance3D] = []
	for i in 2:
		var lg := MeshInstance3D.new()
		lg.mesh = BoxMesh.new()
		lg.material_override = _mat("beam")
		node.add_child(lg)
		legs.append(lg)
	var l := Label3D.new()
	l.font = _font
	l.font_size = 64
	l.modulate = Color(1.0, 0.97, 0.88)
	l.outline_modulate = Color(0.05, 0.03, 0.02)
	l.outline_size = 16
	l.shaded = false
	l.line_spacing = -14
	node.add_child(l)
	var sub := Label3D.new()
	sub.font = _font
	sub.font_size = 48
	sub.modulate = Color(1.0, 0.92, 0.7)
	sub.outline_modulate = Color(0.05, 0.03, 0.02)
	sub.outline_size = 12
	sub.shaded = false
	node.add_child(sub)
	var tag := _tag_label()
	node.add_child(tag)
	var halo: MeshInstance3D = null
	if false:   # (Dec 21: the halo was for the sign as the lid; the trapdoor shows itself now)
		# (it is the trapdoor's lid, thrown up: the crypt's cold light rises round it)
		halo = MeshInstance3D.new()
		halo.mesh = QuadMesh.new()
		var hm := U.unlit(Color(0.25, 0.85, 0.9, 0.75), U.soft_circle()).duplicate() as StandardMaterial3D
		hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		halo.material_override = hm
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(halo)
	if id == "play" and _arrow == null:
		_arrow = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.26
		cm.height = 0.42
		cm.radial_segments = 4
		_arrow.mesh = cm
		_arrow.rotation.z = -PI * 0.5   # (points right, at the sign)
		_arrow.material_override = U.mat(Color(1.0, 0.85, 0.3), 0.4, 2.0)
		_arrow.visible = false
		add_child(_arrow)
	var sg := {"node": node, "board": board, "rim": rim, "rim_mat": rm, "paint": paint, "look": id, "legs": legs, "label": l, "sub": sub, "tag": tag,
			"cap": cap, "corners": corners, "lean": [0.025, -0.02, 0.03, -0.025, 0.018][_signs.size() % 5],
			"foot": Vector3.ZERO, "top": Vector3.ZERO, "size": Vector2.ZERO}
	if halo != null:
		sg["halo"] = halo
	return sg


## A sign's paint (SIGN_LOOKS key): NEW RUN turns plain oak beside CONTINUE, red when armed.
func _sign_look(sg: Dictionary, key: String) -> void:
	if not SIGN_LOOKS.has(key) or sg.look == key:
		return
	sg.look = key
	var look: Array = SIGN_LOOKS[key]
	_paint(sg.paint as ShaderMaterial, 0, look[0], look[1], 1.0, 0.16)
	var rm: StandardMaterial3D = sg.rim_mat
	rm.albedo_color = (look[2] as Color).darkened(0.3)
	rm.emission = look[2]


## Puts a sign over its button's place on the screen; false when the floor isn't under it.
func _fit_sign(cam: Camera3D, sg: Dictionary, p: Dictionary) -> bool:
	var r: Rect2 = p.rect
	var inv := global_transform.affine_inverse()
	var foot_g := _floor_hit(cam, Vector2(r.get_center().x, r.end.y))
	if foot_g == Vector3.INF:
		return false
	# (upright, square to the room, not tipped toward the camera: seen from above they have a
	# top edge and posts, and read as boards standing in the tavern, not buttons)
	var normal := global_transform.basis.z
	var top_g := _plane_hit(cam, Vector2(r.get_center().x, r.position.y), foot_g, normal)
	var side_g := _plane_hit(cam, Vector2(r.end.x, r.end.y), foot_g, normal)
	if top_g == Vector3.INF or side_g == Vector3.INF:
		return false
	var foot := inv * foot_g
	var h := (inv * top_g - foot).y * 0.94
	var w := absf((inv * side_g - foot).x) * 2.0 * 0.94
	if h < 0.05 or w < 0.05:
		return false
	var node: Node3D = sg.node
	node.transform = Transform3D(Basis(Vector3.BACK, float(sg.lean)), foot + Vector3(0, h * 0.5 + h * 0.03, 0))
	sg.foot = foot
	sg.top = foot + Vector3(0, h, 0)
	if (sg.size as Vector2).distance_to(Vector2(w, h)) > 0.01:
		sg.size = Vector2(w, h)
		(sg.board.mesh as BoxMesh).size = Vector3(w - 0.06, h - 0.06, 0.14)
		(sg.rim.mesh as BoxMesh).size = Vector3(w, h, 0.08)
		sg.rim.position = Vector3(0, 0, -0.04)
		(sg.cap.mesh as BoxMesh).size = Vector3(w + 0.08, minf(0.07, h * 0.1), 0.14)
		sg.cap.position = Vector3(0, h * 0.5, 0.0)
		var plate := minf(0.08, minf(w, h) * 0.1)
		for i in 4:
			var c: MeshInstance3D = sg.corners[i]
			(c.mesh as BoxMesh).size = Vector3(plate, plate, 0.03)
			c.position = Vector3((w * 0.5 - plate * 0.5 - 0.02) * (-1.0 if i % 2 == 0 else 1.0), (h * 0.5 - plate * 0.5 - 0.02) * (1.0 if i < 2 else -1.0) - (0.06 if i < 2 else 0.0), 0.075)
		for i in 2:
			var lg: MeshInstance3D = sg.legs[i]
			(lg.mesh as BoxMesh).size = Vector3(0.1, h * 1.04, 0.1)
			lg.position = Vector3((-0.5 if i == 0 else 0.5) * (w - 0.2), -h * 0.02, -0.1)
		if sg.has("halo"):
			(sg.halo.mesh as QuadMesh).size = Vector2(w * 1.8, h * 1.6)
			sg.halo.position = Vector3(0, h * 0.35, -0.4)   # (not up over the sign above it, which it tinted)
	# the words, as big as fit
	var text: String = p.text
	var sub: String = p.sub
	var lines := text.split("\n")
	var longest := 1
	for ln in lines:
		longest = maxi(longest, ln.length())
	# (five critics on 19w: QUICK's top was cut by the oak cap: two lines get less room and sit
	# a little low, under the cap)
	var room_h := h * (0.6 if sub != "" else (0.78 if lines.size() == 1 else 0.66))
	var ps := minf((w * 0.76) / (38.0 * longest), room_h / (74.0 * lines.size()))   # (clear of the iron corners)
	var l: Label3D = sg.label
	l.text = text
	l.pixel_size = ps
	l.position = Vector3(0, h * 0.1 if sub != "" else (-h * 0.04 if lines.size() > 1 else 0.0), 0.08)
	var sl: Label3D = sg.sub
	sl.text = sub
	sl.visible = sub != ""
	sl.pixel_size = minf(maxf(ps * 0.8, h * 0.36 / 74.0), (w * 0.84) / (30.0 * maxf(1.0, sub.length())))   # (19zg: was ps * 0.62, "Tap again" too small to read under a long main line; 19zl: 0.26 -> 0.36, still "tiny")
	sl.position = Vector3(0, -h * 0.3, 0.08)
	var tg: Label3D = sg.tag
	tg.text = p.tag
	tg.visible = p.tag != ""
	# (centred over the top, never wider than the sign: "TRY FLOOR 6 FREE" hung past PASS)
	tg.pixel_size = minf(clampf(h * 0.0045, 0.0022, 0.0042) * TextSize.scale, (w * 1.05) / (34.0 * maxf(1.0, str(p.tag).length())))
	tg.position = Vector3(0, h * 0.5 + 0.02, 0.12)
	return true


func _floor_hit(cam: Camera3D, sp: Vector2) -> Vector3:
	var o := cam.project_ray_origin(sp)
	var n := cam.project_ray_normal(sp)
	var y0 := global_position.y
	if n.y > -0.02:
		return Vector3.INF
	return o + n * ((y0 - o.y) / n.y)


func _plane_hit(cam: Camera3D, sp: Vector2, at: Vector3, normal: Vector3) -> Vector3:
	var o := cam.project_ray_origin(sp)
	var n := cam.project_ray_normal(sp)
	var den := n.dot(normal)
	if absf(den) < 0.0001:
		return Vector3.INF
	return o + n * ((at - o).dot(normal) / den)


## The plaque under a tap, or "".
## A tapped plaque answers: it swells and glows a moment (five critics: "the tapped plaque
## gets no feedback, the ring stays on the Forgemaster").
func poke_plaque(k: String) -> void:
	var p: Node3D = _plaques.get(k)
	if p == null:
		return
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector3.ONE * 1.22, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.5)
	l.light_energy = 3.0
	l.omni_range = 1.1
	l.shadow_enabled = false
	l.position = Vector3(0, 0, 0.5)
	p.add_child(l)
	var lt := l.create_tween()
	lt.tween_property(l, "light_energy", 0.0, 0.9).set_delay(0.25)
	lt.tween_callback(l.queue_free)
	# (19zh, five critics on 19zd: "a tapped shield shows nothing at the shield, only the line
	# up top") a gold glow round the tapped shield stays while its line is up
	if is_instance_valid(_picked):
		_picked.queue_free()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.8, 0.3, 0.0)
	_picked = _shield(p, 1.28, 0.01, m)
	_picked.remove_meta("batch")
	_picked.position.z = 0.0   # (in front of the wall board, behind the shield)
	var gt := _picked.create_tween()
	gt.tween_property(m, "albedo_color:a", 0.95, 0.12)
	for i in 3:
		gt.tween_property(m, "albedo_color:a", 0.55, 0.45).set_trans(Tween.TRANS_SINE)
		gt.tween_property(m, "albedo_color:a", 0.95, 0.45).set_trans(Tween.TRANS_SINE)
	gt.tween_property(m, "albedo_color:a", 0.0, 0.4)
	gt.tween_callback(_picked.queue_free)


var _picked: MeshInstance3D   # (the tapped shield's glow)


## The way back up for the hero (_tavern_arrive): from down the trapdoor's steps up out of it
## (global points; the first is under the floor). From there they hop back over the main sign
## to their spot (hop_height); walking round its end took them off the screen's side.
func climb_path() -> PackedVector3Array:
	var out := PackedVector3Array()
	if _crypt == null or not _crypt.visible:
		return out
	var c := _crypt.position
	var hd := _hole_size.y * 0.5
	out.append(to_global(c + Vector3(0, -1.1, -hd * 0.7)))
	out.append(to_global(c + Vector3(0, 0, hd * 0.1)))
	return out


## How high the hop back over the main sign goes (0 with no sign in the way).
func hop_height() -> float:
	if _main == "" or not _signs.has(_main) or _crypt == null:
		return 0.0
	var sg: Dictionary = _signs[_main]
	if (sg.foot as Vector3).z >= _crypt.position.z:
		return 0.0
	return (sg.size as Vector2).y + 0.45


func plaque_at(cam: Camera3D, pos: Vector2) -> String:
	for k: String in _plaques:
		var p: Node3D = _plaques[k]
		var sp := cam.unproject_position(p.global_position)
		var r := cam.unproject_position(p.global_position + cam.global_transform.basis.x * 0.36).distance_to(sp)
		if sp.distance_to(pos) < maxf(r, 18.0):
			return k
	return ""


const SURFACE_CODE := """
shader_type spatial;
render_mode cull_back;
uniform int kind = 0;
uniform vec3 col : source_color = vec3(0.45, 0.28, 0.15);
uniform vec3 col2 : source_color = vec3(0.25, 0.14, 0.08);
uniform float scale = 1.0;
uniform float plank = 0.22;
uniform float lit = 0.0;   // (the title's signs: a little of their own light, out in the room's dark front)
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float hsh(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hsh(i), hsh(i + vec2(1.0, 0.0)), f.x), mix(hsh(i + vec2(0.0, 1.0)), hsh(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 an = abs(wn);
	vec2 uv = an.y > 0.6 ? wp.xz : (an.x > an.z ? wp.zy : wp.xy);
	uv /= scale;
	vec3 c;
	float ao = 1.0;
	float r = 0.85;
	if (kind == 0) {
		float row = floor(uv.y / plank);
		float fy = fract(uv.y / plank);
		float len = 2.2;
		float off = hsh(vec2(row, 3.0)) * len;
		float seg = floor((uv.x + off) / len);
		float fx = fract((uv.x + off) / len);
		float id = hsh(vec2(row, seg));
		float grain = vn(vec2(uv.x * 1.6 + id * 20.0, uv.y * 42.0)) * 0.55 + vn(vec2(uv.x * 0.6, uv.y * 11.0 + id * 7.0)) * 0.45;
		float knot = smoothstep(0.1, 0.0, length((vec2(fx * len, fy * plank) - vec2(hsh(vec2(seg, row)) * len, plank * 0.5)) * vec2(1.0, 2.5)));
		c = mix(col2, col, grain) * (0.8 + 0.4 * id);
		c = mix(c, col2 * 0.6, knot * 0.8);
		float seam = smoothstep(0.0, 0.07, fy) * smoothstep(1.0, 0.93, fy) * smoothstep(0.0, 0.006, fx) * smoothstep(1.0, 0.994, fx);
		ao = mix(0.3, 1.0, seam);
		r = 0.7 + 0.2 * grain;
	} else if (kind == 3) {
		float grain = vn(vec2(uv.x * 1.2, uv.y * 30.0)) * 0.6 + vn(uv * vec2(0.5, 7.0)) * 0.4;
		c = mix(col2, col, grain);
		r = 0.8;
	} else if (kind == 1) {
		vec2 s = vec2(0.5, 0.28);
		float row = floor(uv.y / s.y);
		float ox = mod(row, 2.0) * 0.5;
		vec2 cell = vec2(floor(uv.x / s.x + ox), row);
		vec2 f = vec2(fract(uv.x / s.x + ox), fract(uv.y / s.y));
		float id = hsh(cell);
		float edge = min(min(f.x, 1.0 - f.x) * s.x, min(f.y, 1.0 - f.y) * s.y) + (vn(uv * 9.0) - 0.5) * 0.025;
		float m = smoothstep(0.008, 0.03, edge);
		float n = vn(uv * 6.0) * 0.5 + vn(uv * 19.0) * 0.5;
		c = mix(col2, col, id * 0.55 + n * 0.45);
		c *= 0.85 + 0.3 * smoothstep(0.03, 0.12, edge);
		c = mix(col2 * 0.35, c, m);
		ao = mix(0.5, 1.0, m);
		r = 0.9;
	} else {
		float n = vn(uv * 2.5) * 0.5 + vn(uv * 9.0) * 0.3 + vn(uv * 27.0) * 0.2;
		c = mix(col2, col, n);
		r = 0.95;
	}
	ALBEDO = c * ao;
	EMISSION = c * ao * lit;
	ROUGHNESS = r;
	SPECULAR = 0.3;
}
"""

const RUG_CODE := """
shader_type spatial;
render_mode cull_back;
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float edge = max(p.x, p.y);
	vec3 red = vec3(0.42, 0.07, 0.05);
	vec3 gold = vec3(0.75, 0.5, 0.18);
	vec3 navy = vec3(0.08, 0.1, 0.2);
	vec3 c = red;
	c = mix(c, gold, step(0.84, edge) * step(edge, 0.88));
	c = mix(c, navy, step(0.88, edge));
	float dia = abs(p.x * 0.7) + abs(p.y);
	c = mix(c, gold, step(0.5, dia) * step(dia, 0.54));
	c = mix(c, navy, step(dia, 0.3));
	c = mix(c, gold, step(dia, 0.1));
	float weave = 0.9 + 0.1 * sin(UV.x * 400.0) * sin(UV.y * 300.0);
	ALBEDO = c * weave;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
"""

const WINDOW_CODE := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 sky_top : source_color = vec3(0.03, 0.04, 0.1);
uniform vec3 sky_low : source_color = vec3(0.08, 0.08, 0.16);
uniform float night = 1.0;
uniform float snow = 1.0;
float hsh(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 c = mix(sky_low, sky_top, smoothstep(0.25, 1.0, uv.y));
	float st = step(0.975, hsh(floor(uv * vec2(70.0, 50.0)))) * night * smoothstep(0.5, 0.85, uv.y);
	c += st * 0.7 * (0.7 + 0.3 * sin(TIME * 3.0 + uv.x * 50.0));
	float md = length((uv - vec2(0.74, 0.82)) * vec2(1.3, 1.0));
	c += (smoothstep(0.075, 0.06, md) * vec3(0.95, 0.95, 0.85) + smoothstep(0.35, 0.0, md) * vec3(0.12, 0.14, 0.2)) * night;
	float hill = 0.36 + 0.05 * sin(uv.x * 6.0 + 1.0) + 0.025 * sin(uv.x * 19.0);
	c = mix(c, sky_low * 0.45 + vec3(0.01), step(uv.y, hill));
	float hx = uv.x * 3.2 + 0.3;
	float hi = floor(hx);
	float hf = fract(hx);
	float hh = 0.17 + 0.12 * hsh(vec2(hi, 1.0));
	float roof = hh + 0.13 * (1.0 - abs(hf - 0.5) * 2.0);
	float house = step(0.06, hf) * step(hf, 0.94) * step(uv.y, roof);
	vec3 hc = mix(vec3(0.03, 0.03, 0.05), vec3(0.25, 0.2, 0.18), 1.0 - night);
	hc = mix(hc, vec3(0.85, 0.88, 0.95) * (0.25 + 0.5 * (1.0 - night)), snow * step(roof - 0.025, uv.y) * step(hh + 0.01, uv.y));
	vec2 wq = vec2(fract(hf * 3.0), fract(uv.y * 16.0));
	vec2 wi = vec2(floor(hf * 3.0), floor(uv.y * 16.0));
	float lit = step(0.55, hsh(wi + hi * 7.0)) * step(0.3, wq.x) * step(wq.x, 0.7) * step(0.3, wq.y) * step(wq.y, 0.8);
	lit *= step(uv.y, hh - 0.03) * step(0.05, uv.y) * step(0.15, hf) * step(hf, 0.85);
	hc += lit * vec3(1.0, 0.62, 0.25) * (0.85 + 0.15 * sin(TIME * 1.3 + hi * 4.0)) * (0.3 + 0.7 * night);
	c = mix(c, hc, house);
	c = mix(c, vec3(0.65, 0.7, 0.8) * (0.25 + 0.55 * (1.0 - night)), snow * step(uv.y, 0.05 + 0.01 * sin(uv.x * 30.0)));
	float fall = 0.0;
	for (int i = 0; i < 3; i++) {
		float L = float(i);
		vec2 p = uv * vec2(14.0, 10.0) * (1.0 + L * 0.7);
		if (snow > 0.5) {
			p.y += TIME * (0.5 + L * 0.25);
			p.x += sin(TIME * 0.6 + L * 2.0 + p.y * 0.5) * 0.35;
		} else {
			p.y += TIME * (5.0 + L * 2.0);
			p.x += p.y * 0.12;
		}
		vec2 cell = floor(p);
		vec2 f = fract(p) - 0.5;
		float rr = hsh(cell + L * 17.0);
		vec2 o = (vec2(rr, fract(rr * 13.7)) - 0.5) * 0.6;
		if (snow > 0.5) {
			fall += smoothstep(0.11 - L * 0.025, 0.02, length(f - o)) * step(0.45, rr) * (1.0 - L * 0.25);
		} else {
			fall += step(abs(f.x - o.x), 0.025) * step(abs(f.y - o.y), 0.35) * step(0.5, rr) * 0.35;
		}
	}
	c += fall * mix(vec3(0.7, 0.75, 0.85), vec3(0.95), 1.0 - night) * 0.8;
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	c = mix(c, vec3(0.7, 0.76, 0.86) * (0.4 + 0.5 * (1.0 - night)), snow * smoothstep(0.1, 0.0, edge) * 0.6);
	ALBEDO = c;
}
"""
