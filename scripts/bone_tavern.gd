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

## (19zu, 14 of 20 critics on build 935: "the hero hides the hearth; the fire's flare barely
## shows") the hero stands a step right of the room's middle, which the camera still looks at.
const HERO_AT := Vector3(0.40, 0, 0)
const EYE_X := 0.0
const BACK := -5.0      # the back wall (the hero stands at the origin, the camera looks at -z)
const HALF_W := 6.2     # the side walls
const FRONT := 10.0
const HIGH := 7.8       # the walls (the title camera stands about 7 m up: there is no ceiling over it)

## The trophy wall: every boss in the order the crypt meets them, then the event bosses.
const TROPHIES := ["K", "L", "C", "S", "P", "T", "M", "B", "F", "A", "Q", "Y", "D"]
const SECTION := "trophies"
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
	"modes": {"sign": "MODES", "at": Vector3(1.86, 0, -0.38), "walk": Vector3(1.7, 0, 0.0), "tap": 1.0},   # (19zj: was 1.82, -0.45, over the Heroes' doorway)
}
## Dec 22 2026 (Jesse: "more immersion ... from like the eyes of the hero"; "it's where u spawn"):
## the room as the hero walks it (tavern_walk.gd; Settings > Tavern: Walk). The crypt stairs have a
## place of their own with PLAY's sign behind them, the MODES board stands off the path, and the
## front half, which the picture view never sees, is a room too (tavern_front.gd).
static var walk_in := false
const CRYPT_IN := Vector3(-1.0, 0, -0.6)
const CRYPT_IN_SIZE := Vector2(1.3, 1.05)
const MODES_IN := Vector3(1.62, 0, -1.9)   # (all of it in sight from the door on a tall phone, and low enough that HEROES shows over it)
const FRONT_IN := 5.2
const ROOF_IN := 6.45
const MIRROR_Z := -1.35        # (on the right-hand wall)
const MIRROR := Vector2(1.0, 2.0)
const MIRROR_RIM := 0.13       # (how far its frame reaches past the opening, less a finger's width)
const MIRROR_WALL := 0.04      # (the wall it hangs on: thin, or its cut edge shows in the glass)
const DOOR_W := 0.92
const DOOR_H := 1.85
const GAP_W := 0.58   # (half the hole in the wall behind each stone arch, and its height)
const GAP_H := 1.95

static var _shader_surface: Shader
static var _shader_window: Shader

var _fire_light: OmniLight3D
var _candles: Array[OmniLight3D] = []
var _window_mat: ShaderMaterial
var _crypt_light: OmniLight3D
var _crypt: Node3D
var _sign_mats := {}   # sculpt part -> its material
var _lamp_mat: StandardMaterial3D   # (the lantern on the trapdoor's lid)
var _floor_parts: Array[MeshInstance3D] = []
var _hole_set := false
var _hole_size := Vector2(HOLE_W, HOLE_D)
var _main := ""   # (the main sign: CONTINUE, or PLAY; the trapdoor opens in front of it)
var _keeper: Node3D   # the skeleton barkeep
var _cat: Node3D
var _cat_body: Node3D
var _cat_head: Node3D
var _cat_tail: Node3D
var _cat_eyes: Node3D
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
var _heads := {}   # boss letter -> its trophy head (beaten bosses only)
var _new_spark: Node3D
var _t := 0.0
var _mats := {}
var _font: Font
var _seed := 0.0


# ---------------------------------------------------------------- the save

## The trophy flags for boss `kind` (FLAG_*), 0 if never beaten.
static func flags(cfg: ConfigFile, kind: String) -> int:
	return int(cfg.get_value(SECTION, kind, 0))


## The trophies this save's wall has a place for: Ninelink's only while Lantern Night is on, and
## for good once it is won.
static func on_wall(cfg: ConfigFile) -> Array:
	var out: Array = TROPHIES.duplicate()
	if flags(cfg, "D") == 0 and str(Events.current().get("id", "")) != "lantern":
		out.erase("D")
	return out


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


## Dec 22 2026 (Jesse: "Do everything numbered on both lists"): the fastest win over each boss,
## in seconds of fighting (0 = none yet), kept beside its trophy with the hero who did it.
## Dec 25 2026: a rematch (a few blessings, no armor on the boss) and the same boss in a run are two
## different fights, and one list for both left runs with a time no run could beat. Rematches keep
## the times there were (nearly all from before the bosses' armor); runs start their own.
static func _time_key(rematch: bool) -> String:
	return "time_" if rematch else "run_time_"


static func best_time(cfg: ConfigFile, kind: String, rematch := false) -> float:
	return float(cfg.get_value(SECTION, _time_key(rematch) + kind, 0.0))


static func best_time_hero(cfg: ConfigFile, kind: String, rematch := false) -> String:
	return str(cfg.get_value(SECTION, _time_key(rematch) + "by_" + kind, ""))


## A win over `kind` in `secs`: true if it is the fastest so far (or the first timed one).
static func record_time(cfg: ConfigFile, kind: String, secs: float, hero_id: String, rematch := false) -> bool:
	if not kind in TROPHIES or secs <= 0.0:
		return false
	var t := maxf(snappedf(secs, 0.1), 0.1)
	var was := best_time(cfg, kind, rematch)
	if was > 0.0 and t >= was:
		return false
	cfg.set_value(SECTION, _time_key(rematch) + kind, t)
	cfg.set_value(SECTION, _time_key(rematch) + "by_" + kind, hero_id)
	return true


## "0:38.4": a boss time, to the tenth (whole seconds hid a win that was half a second faster).
static func clock(secs: float) -> String:
	var t := roundi(secs * 10.0)
	return "%d:%02d.%d" % [t / 600, (t / 10) % 60, t % 10]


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

## Where door `id` stands in this room.
static func door_place(id: String) -> Vector3:
	return MODES_IN if walk_in and id == "modes" else DOORS[id].at


var feast: TavernFeast   # (build 975: the room is laid while the Bone Feast is on)
var _laid := false     # (food on every table)
var _wild := false     # (build 986: the Wildwood has grown in: Hunter's Week, TavernHunt)
var front: TavernFront   # (the front half of the room, when it is walked in)


func build(cfg: ConfigFile, fresh: Array) -> void:
	_laid = TavernFeast.due()
	_wild = TavernHunt.due()
	_font = load("res://fonts/LilitaOne-Regular.ttf") as Font
	_medals = Weekly.mugs(cfg)
	_has_book = FinalForms.book_out(cfg)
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
	if walk_in:
		front = TavernFront.new()
		add_child(front)
		front.build(self)
	if _laid or _wild:
		feast = TavernHunt.new() if _wild else TavernFeast.new()
		add_child(feast)
		feast.build(self)
	_batch()
	_feat_items(cfg)   # (not merged: each answers a tap)
	# (not merged: they move to wherever PLAY is on this screen, place_props)
	_trapdoor()
	_floor_round_hole()
	_alive()
	if walk_in:
		_set_hole(CRYPT_IN, CRYPT_IN_SIZE)
	if Game.unlock_stage(cfg) < HomeSteps.MODES:   # (build 983: the board's sign goes up with it)
		(find_child("Sign_modes", true, false) as Node3D).visible = false
	if _has_book:
		_make_book(FinalForms.found(cfg), FinalForms.has_news(cfg))
	if Relics.won(cfg) > 0:
		_make_relic(cfg)
	if walk_in:
		_stand_in()


## The room is a few hundred boxes, beams and rings; drawn one by one they cost a cheap phone
## about 150 more draws a frame than the old title. Every plain shape is merged into one mesh
## per material (the surfaces' shader works in world space, so nothing changes to the eye).
func _batch() -> void:
	merge(self)


## The hearth's light passes by what is on `layer` (the feast's roast hangs right in front of it).
func spare_fire(layer: int) -> void:
	_fire_light.light_cull_mask &= ~layer


## Every plain shape under `under` as one mesh per material there.
func merge(under: Node3D) -> void:
	var groups := {}
	var inv := under.global_transform.affine_inverse()
	for n in under.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := mi.mesh
		if not (m is BoxMesh or m is CylinderMesh or m is TorusMesh or m is SphereMesh or mi.has_meta("batch")) or mi.material_override == null or not mi.is_visible_in_tree() or mi.has_meta("moves"):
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
		under.add_child(out)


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
	# (19zo: with two real openings in it, the Armory's and the Heroes'; their stone arches cover
	# the cut edges and the rooms beyond stand behind it)
	_box(Vector3(HALF_W * 2.0, HIGH - GAP_H, 0.3), Vector3(0, (HIGH + GAP_H) * 0.5, BACK - 0.15), plaster)
	var ax: float = absf((DOORS.armory.at as Vector3).x)
	for run in [[-HALF_W, -ax - GAP_W], [-ax + GAP_W, ax - GAP_W], [ax + GAP_W, HALF_W]]:
		var x0: float = run[0]
		var wide: float = run[1] - x0
		var mid := x0 + wide * 0.5
		_box(Vector3(wide, GAP_H, 0.3), Vector3(mid, GAP_H * 0.5, BACK - 0.15), plaster)
		# (not behind the fireplace, whose back is the wall itself)
		for part in [[x0, run[1]]] if absf(mid) > 0.1 else [[x0, -CHIMNEY_W * 0.5 + 0.02], [CHIMNEY_W * 0.5 - 0.02, run[1]]]:
			var pw: float = part[1] - part[0]
			_box(Vector3(pw, 1.0, 0.08), Vector3(part[0] + pw * 0.5, 0.5, BACK + 0.04), panel)
			_box(Vector3(pw, 0.16, 0.16), Vector3(part[0] + pw * 0.5, 1.05, BACK + 0.08), beam)
	_box(Vector3(HALF_W * 2.0, 0.3, 0.3), Vector3(0, 5.7, BACK + 0.15), beam)
	for x in [-4.4, -2.9, 2.9, 4.4]:
		_box(Vector3(0.24, HIGH, 0.22), Vector3(x, HIGH * 0.5, BACK + 0.11), beam)
	# the side walls
	for s in [-1.0, 1.0]:
		var x: float = s * HALF_W
		var runs := [[BACK, FRONT]]
		if walk_in and s > 0.0:   # (the mirror's opening)
			var half := MIRROR.x * 0.5 + MIRROR_RIM - 0.03
			var top := MIRROR.y + 0.2
			runs = [[BACK, MIRROR_Z - half], [MIRROR_Z + half, FRONT]]
			_box(Vector3(MIRROR_WALL, HIGH - top, half * 2.0), Vector3(x + MIRROR_WALL * 0.5, (HIGH + top) * 0.5, MIRROR_Z), plaster)
			_box(Vector3(MIRROR_WALL, 0.06, half * 2.0), Vector3(x + MIRROR_WALL * 0.5, 0.03, MIRROR_Z), panel)
		for run: Array in runs:
			var deep: float = run[1] - run[0]
			var mid: float = (run[0] + run[1]) * 0.5
			var thick := 0.3 if runs.size() == 1 else MIRROR_WALL
			_box(Vector3(thick, HIGH, deep), Vector3(x + s * thick * 0.5, HIGH * 0.5, mid), plaster)
			if runs.size() > 1:   # (the boards and their rail end at the mirror's frame, not under it)
				deep -= 0.03
				mid += 0.03 * (0.5 if run[0] > MIRROR_Z else -0.5)
			_box(Vector3(0.08, 1.0, deep), Vector3(x - s * 0.04, 0.5, mid), panel)
			_box(Vector3(0.16, 0.16, deep), Vector3(x - s * 0.08, 1.05, mid), beam)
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
	rug.position = Vector3(0.35 if not walk_in else 1.0, 0.012, -1.4)
	rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rug)


static var _shader_rug: Shader

func _rug_shader() -> Shader:
	if _shader_rug == null:
		_shader_rug = Shader.new()
		_shader_rug.code = RUG_CODE
	return _shader_rug


## The fireplace (19zq, a code sculpt: art/original/tavern/hearth.glb): a stone surround with a
## skull and bones cut in it, an oak mantel with a brass chain, and logs on their irons over a
## bed of embers. What stands in the fire is drawn with its own painted light.
func _hearth(at: Vector3) -> void:
	var z := at.z
	var stone := _sheet("hearth", true, 0.2)
	for k in ["surround", "mantel", "corbels", "slab"]:
		_piece(self, "hearth", k, stone, at)
	_piece(self, "hearth", "breast", _sheet("hearth", true, 0.2), at + Vector3(0, 4.04, 0))   # (over the trophy wall: its own mesh, it has other lights)
	_box(Vector3(CHIMNEY_W, HIGH - 5.76, CHIMNEY_DEEP), Vector3(0, (HIGH + 5.76) * 0.5, z + CHIMNEY_DEEP * 0.5), _mat("stone"))
	_fire_mat = _sheet("hearth", false)
	for k in ["nook", "embers", "logs", "dogs"]:
		_piece(self, "hearth", k, _fire_mat, at)
	_flames(Vector3(0, 0.16, z + 0.2), Vector2(1.04, 0.92), 0.0)
	_flames(Vector3(0.03, 0.13, z + 0.40), Vector2(0.84, 0.56), 5.3)
	# (19zu) a tap throws one great flame out in front of the hearth, over the hero's head
	_burst = _flames(Vector3(-0.1, 0.1, z + 0.78), Vector2(1.35, 1.75), 9.1)
	_flame_mats.erase(_burst.material_override)
	_burst.visible = false
	# and its light on the room: a glow round the mouth and a pool on the floor before it
	_mouth_glow = MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(2.7, 2.2)
	_mouth_glow.mesh = gq
	_mouth_glow.material_override = _glow_mat(Color(1.0, 0.42, 0.12, 0.3))
	_mouth_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mouth_glow.position = Vector3(0, 0.62, z + 0.86)
	add_child(_mouth_glow)
	_fire_floor = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(4.4, 4.0)
	_fire_floor.mesh = fq
	_fire_floor.material_override = _glow_mat(Color(1.0, 0.45, 0.14, 0.3))
	_fire_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_floor.rotation.x = -PI * 0.5
	_fire_floor.position = Vector3(0, 0.03, z + 2.3)
	add_child(_fire_floor)
	_sparks(Vector3(0, 0.45, z + 0.36))
	# candles and tankards on the mantel
	_prop("candle_triple", Vector3(-0.92, 1.25, z + 0.74), 0.26)
	_prop("candle_triple", Vector3(0.92, 1.25, z + 0.74), 0.26)
	_candle_light(Vector3(-0.9, 1.6, z + 0.85))
	_candle_light(Vector3(0.9, 1.6, z + 0.85))
	# (19zj/19zl: room for the cat at the left end. 19zz: the Weekly Crypt's two newest mugs
	# stand here in place of the plain ones, in sight from the first moment)
	_mug_or_medal(Vector3(0.36 if _medals.is_empty() else 0.27, 1.25, z + 0.74), 0.5, 0)
	_mug_or_medal(Vector3(0.62, 1.25, z + 0.78), -0.4, 1)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color(1.0, 0.55, 0.22)
	_fire_light.omni_range = 9.0
	_fire_light.omni_attenuation = 1.2
	_fire_light.light_energy = 3.2
	_fire_light.shadow_enabled = false
	_fire_light.position = Vector3(0, 0.7, z + 1.2)
	add_child(_fire_light)


const CHIMNEY_W := 1.8
var _burst: MeshInstance3D
var _mouth_glow: MeshInstance3D
var _fire_floor: MeshInstance3D


func _glow_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = U.soft_circle()
	m.albedo_color = col
	return m

static var _shader_fire: Shader
var _fire_mat: StandardMaterial3D   # (the fire's place, its light breathing with the flames)
var _flame_mats: Array[ShaderMaterial] = []

## Painted flames: tongues in three flat tones, licking up from `at`.
const FIRE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform float seed = 0.0;
uniform float flare = 0.0;
float h2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 4375.85); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float t = mod(TIME, 600.0);
	float sway = (vn(vec2(y * 2.6 - t * 1.5, seed + 3.0)) - 0.5) * 0.5 * y;
	float u = x + sway;
	float n = vn(vec2(u * 3.4 + seed, y * 2.2 - t * 2.1)) * 0.65 + vn(vec2(u * 7.0 - seed, y * 4.4 - t * 3.3)) * 0.35;
	float tongue = 0.40 + 0.60 * vn(vec2(u * 2.9 + seed * 1.7, t * 0.9));
	float top = (1.0 - u * u) * tongue * (0.92 + 0.6 * flare) + (n - 0.5) * 0.42;
	float d = top - y;
	float a = smoothstep(0.0, 0.05, d) * smoothstep(1.0, 0.86, abs(x)) * smoothstep(1.0, 0.9, y);
	vec3 c = mix(vec3(0.93, 0.20, 0.03), vec3(1.0, 0.47, 0.06), smoothstep(0.07, 0.12, d));
	c = mix(c, vec3(1.0, 0.76, 0.20), smoothstep(0.25, 0.31, d));
	c = mix(c, vec3(1.0, 0.95, 0.66), smoothstep(0.46, 0.53, d));
	ALBEDO = c * (1.0 + 0.4 * flare);
	ALPHA = a * 0.94;
}
"""

func _flames(at: Vector3, size: Vector2, own_seed: float) -> MeshInstance3D:
	if _shader_fire == null:
		_shader_fire = Shader.new()
		_shader_fire.code = FIRE_CODE
	var m := ShaderMaterial.new()
	m.shader = _shader_fire
	m.set_shader_parameter("seed", own_seed)
	_flame_mats.append(m)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = at + Vector3(0, size.y * 0.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Sparks rising from the fire.
func _sparks(at: Vector3) -> void:
	var s := CPUParticles3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.035, 0.035)
	var sm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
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
	s.position = at
	add_child(s)


func _prop(key: String, at: Vector3, height: float, turn := 0.0) -> Node3D:
	var sc := Art.get_model(key)
	if sc == null:
		return null
	var n := Art.place_prop(sc, self, height)
	n.position += at
	n.rotation.y = turn
	return n


## A tankard of ale, standing at `at`.
func _mug(at: Vector3, turn := 0.0) -> void:
	_piece(self, "bar", "mug", _bar_sheet(at), at, turn)


var _medals: Array = []   # the Weekly Crypt's mugs, newest first (Weekly.mugs)
const MEDAL_SIZE := 1.75
const MEDALS_ON_BAR := 7
## The tankard in metal: its own painting's light and dark on tin, silver or gold; the foam
## stays foam.
const MEDAL_CODE := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D pic : source_color, filter_linear_mipmap;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap;
uniform vec3 metal : source_color;
uniform vec3 shine : source_color;
void fragment() {
	vec3 c = texture(pic, UV).rgb;
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float foam = smoothstep(0.42, 0.6, hi) * (1.0 - smoothstep(0.25, 0.5, (hi - lo) / max(hi, 0.001))) * smoothstep(0.03, 0.09, c.r - c.b);
	float l = dot(c, vec3(0.35, 0.5, 0.15));
	c = min(c * 1.2, vec3(1.0));
	vec3 m = metal * (0.45 + 2.2 * l);
	NORMAL_MAP = texture(bumps, UV).rgb;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(m, c, foam);
	ROUGHNESS = mix(0.32, 0.9, foam);
	SPECULAR = mix(0.75, 0.3, foam);
	EMISSION = mix(m * 0.34 + shine * edge * 0.45, c * 0.42, foam);
}
"""
static var _medal_shader: Shader


func _medal_mat(tier: int) -> ShaderMaterial:
	var key := "medal%d" % tier
	if not _mats.has(key):
		if _medal_shader == null:
			_medal_shader = Shader.new()
			_medal_shader.code = MEDAL_CODE
		var m := ShaderMaterial.new()
		m.shader = _medal_shader
		m.set_shader_parameter("pic", load(SCULPTS % "bar_diffuse.webp"))
		m.set_shader_parameter("bumps", load(SCULPTS % "bar_normal.webp"))
		m.set_shader_parameter("metal", [Color(0.42, 0.40, 0.39), Color(0.66, 0.72, 0.82), Color(1.0, 0.68, 0.12)][tier - 1])
		m.set_shader_parameter("shine", [Color(0.7, 0.68, 0.66), Color(0.9, 0.96, 1.0), Color(1.0, 0.9, 0.5)][tier - 1])
		_mats[key] = m
	return _mats[key]


## The `n`th newest weekly mug at `at`, or a plain tankard while there is none.
func _mug_or_medal(at: Vector3, turn: float, n: int) -> void:
	if n >= _medals.size():
		_mug(at, turn)
		return
	var h := Node3D.new()
	h.position = at
	h.rotation.y = turn
	h.scale = Vector3.ONE * MEDAL_SIZE
	add_child(h)
	_piece(h, "bar", "mug", _medal_mat(int(_medals[n][1])))


## The bar's sheet for what stands near `at`: one material for each part of the room, so that
## `_batch` does not join things from all over it (a mesh takes only its nearest few lights).
func _bar_sheet(at: Vector3) -> StandardMaterial3D:
	var key := "bar%d_%d" % [roundi(at.x / 2.6), roundi(at.z / 2.6)]
	if not _mats.has(key):
		_mats[key] = _sheet("bar", true, 0.24)
	return _mats[key]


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


## The bar, in the back left corner under the Tally (19zq, code sculpts: art/original/tavern/
## bar.glb and keeper.glb): a counter with a brass foot rail, kegs on their cradles behind it,
## shelves of bottles, and the barkeep at its end, where a phone sees him. (It stood along the
## left-hand wall before, out of every phone's picture.)
const BAR_END := -2.42   # where the counter's last piece stops and its end post begins
const BAR_Z := -3.2
const BAR_TOP := 0.90

func _bar() -> void:
	var mat := _sheet("bar", true, 0.24)
	var counter := Node3D.new()
	counter.position = Vector3(BAR_END, 0, BAR_Z)
	counter.scale = Vector3(1.0, BAR_TOP / 0.98, 1.0)
	add_child(counter)
	for i in 3:
		_piece(counter, "bar", "counter", mat, Vector3(-0.55 - 1.1 * i, 0, 0))
	_piece(counter, "bar", "post", mat, Vector3(-0.004, 0, 0))
	_piece(counter, "bar", "pskull", mat, Vector3(0.09, 0.52, 0.27))
	var back := _sheet("bar", true, 0.24)
	for x in [-3.52, -4.34]:
		for k in ["keg", "tap"]:
			_piece(self, "bar", k, back, Vector3(x, 0, BACK + 0.62))
	_bottle_shelf(Vector3(-5.5, 0.42, BACK + 0.09), 0.0, back)
	_box(Vector3(1.2, 0.42, 0.36), Vector3(-5.5, 0.21, BACK + 0.27), _mat("panel"))
	_bottle_shelf(Vector3(-HALF_W + 0.09, 0.42, -1.3), PI * 0.5, _sheet("bar", true, 0.24))
	_box(Vector3(0.36, 0.42, 1.2), Vector3(-HALF_W + 0.27, 0.21, -1.3), _mat("panel"))
	# what stands on it
	if _medals.size() <= 2:
		_piece(self, "bar", "mug", mat, Vector3(-2.86, BAR_TOP, -3.04), 0.7)
		_piece(self, "bar", "mug", mat, Vector3(-3.5, BAR_TOP, -3.12), -0.5)
		_piece(self, "bar", "mug", mat, Vector3(-3.72, BAR_TOP, -3.02), 0.3)
	# (the older weekly mugs, in a row along the counter's front from the barkeep's end)
	for i in mini(_medals.size() - 2, MEDALS_ON_BAR):
		_mug_or_medal(Vector3(-2.58 - 0.27 * i, BAR_TOP, -3.0), 0.4 + 0.3 * sin(i * 2.1), i + 2)
	_piece(self, "bar", "bottle_a", mat, Vector3(-3.08, BAR_TOP, -3.3), 0.2)
	_piece(self, "bar", "bottle_b", mat, Vector3(-3.24, BAR_TOP, -3.24), -0.1)
	_piece(self, "bar", "bottle_c", mat, Vector3(-4.75, BAR_TOP, -3.2))
	_prop("candle_triple", Vector3(-4.2, BAR_TOP, -3.2), 0.28)
	_candle_light(Vector3(-4.2, BAR_TOP + 0.36, -3.1))
	_prop("barrel_small_stack", Vector3(-4.9, 0, 0.6), 1.1, 0.4)
	_make_keeper(Vector3(-2.5, 0.1, -3.75))   # (19zl: -2.9 was cut by a phone's left edge; -2.35, -2.7 stood in front of the Armory's door)


## Shelves of bottles and tankards, their back at `at`.
func _bottle_shelf(at: Vector3, turn: float, mat: Material) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = turn
	add_child(h)
	_piece(h, "bar", "shelf", mat)
	var row := ["bottle_a", "bottle_b", "bottle_c", "mug", "bottle_b", "bottle_a", "bottle_c", "mug", "bottle_b"]
	for i in 15:
		var y: float = [0.325, 0.705, 1.065][i / 5]
		var x := -0.40 + 0.2 * (i % 5) + 0.02 * sin(i * 2.3)
		_piece(h, "bar", row[(i * 4 + i / 5) % row.size()], mat, Vector3(x, y, 0.15 + 0.03 * sin(i * 1.7)), 0.35 * sin(i * 3.1))


var _keep := {}   # the barkeep's moving parts: Head, ArmL, ArmR, Body
const KEEP_TOAST := 2.4
var _keep_look := 0.0   # (seconds left looking up at the player, after a tap)

## The barkeep: a skeleton in a bowler hat, polishing a tankard that is never clean.
func _make_keeper(at: Vector3) -> void:
	_keeper = Node3D.new()
	_keeper.position = at
	_keeper.rotation.y = 0.3
	_keeper.scale = Vector3.ONE * 0.8
	add_child(_keeper)
	var mat := _sheet("keeper", true, 0.3)
	var pivots := {"Body": Vector3.ZERO, "Head": Vector3(0, 1.27, 0), "ArmL": Vector3(0.235, 1.135, 0), "ArmR": Vector3(-0.235, 1.135, 0)}
	for k: String in pivots:
		var n := Node3D.new()
		n.position = pivots[k]
		_keeper.add_child(n)
		_keep[k] = n
		_piece(n, "keeper", k, mat, -(pivots[k] as Vector3))
	_piece(_keep.Head, "keeper", "Eyes", _sheet("keeper", false), -(pivots.Head as Vector3))
	for mi in _keeper.find_children("*", "MeshInstance3D", true, false):
		mi.remove_meta("batch")   # (he moves)
	light_person(_keeper)


func _keeper_tick(delta: float) -> void:
	if not is_instance_valid(_keeper):
		return
	_keep_look = maxf(0.0, _keep_look - delta)
	var up := clampf(_keep_look * 3.0, 0.0, 1.0)
	# he polishes for a while, then holds the tankard up and has a look at it
	var spell := fmod(_t, 9.0)
	var rub := smoothstep(0.0, 0.5, spell) * (1.0 - smoothstep(6.0, 6.5, spell)) * (1.0 - up)
	var admire := smoothstep(6.3, 6.9, spell) * (1.0 - smoothstep(8.4, 9.0, spell)) * (1.0 - up)
	var head := _keep.Head as Node3D
	# (19zu) tapped, he throws the tankard up in a toast
	var toast := smoothstep(0.0, 0.25, KEEP_TOAST - _keep_look) * smoothstep(0.0, 0.5, _keep_look - 0.5) if _keep_look > 0.0 else 0.0
	head.rotation = Vector3(lerpf(0.16, -0.12, up) - 0.05 * admire - 0.1 * toast + 0.02 * sin(_t * 7.0) * rub, 0.05 * sin(_t * 0.7) + 0.12 * admire, 0.05 * sin(_t * 1.1) + 0.12 * up * sin(_t * 9.0) * _keep_look * 0.4)
	head.position.y = 1.27 + 0.008 * sin(_t * 1.9)
	(_keep.ArmR as Node3D).rotation = Vector3(0.07 * sin(_t * 7.0) * rub + 0.10 * admire, 0.09 * cos(_t * 7.0) * rub - 0.30 * admire, 0.0)
	(_keep.ArmL as Node3D).rotation = Vector3(-0.22 * admire + 0.015 * sin(_t * 7.0) * rub - 1.45 * toast, 0.10 * admire, 0.12 * toast * sin(_t * 11.0))
	(_keep.Body as Node3D).scale = Vector3(1.0, 1.0 + 0.006 * sin(_t * 1.9), 1.0)
	_keeper.position.y = 0.1 + 0.09 * absf(sin((KEEP_TOAST - _keep_look) * 9.0)) * toast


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
const HOLE_W := 1.02
const HOLE_D := 0.84

func _trapdoor() -> void:
	_crypt = Node3D.new()
	_crypt.name = "Crypt"
	add_child(_crypt)
	var w := HOLE_W
	var d := HOLE_D
	# (19zt, six of 20 critics on 19zs: "PLAY's sign and trapdoor are the plainest things in the
	# room"; "a shallow brick box, no stairs") all sculpted: a rim of old flagstones, worn steps
	# going down from the right into the crypt's cold light, seen from their side so that they
	# read as stairs, and the lid thrown back on its hinges with a lantern stood on it
	_stairs_mat = _sheet("stairs", false)
	_loose(_crypt, "stairs", "stairs", _stairs_mat)
	var own := _sheet("play", true, 0.34)
	_loose(_crypt, "play", "rim", own)
	var lid := Vector3(-w * 0.5 - 0.1, 0.02, 0)
	_loose(_crypt, "play", "lid", own, lid)
	var lamp := lid + Vector3(-0.83, 0.086, 0.2)
	_loose(_crypt, "play", "lantern", own, lamp, 0.5)
	_lamp_mat = _sheet("stairs", false)
	_loose(_crypt, "stairs", "glass", _lamp_mat, lamp, 0.5)
	# (its glow is two soft discs, not a light: the floor and signs take only their nearest few)
	for g: Array in [[Vector2(0.62, 0.62), lamp + Vector3(0, 0.125, 0.09), 0.0, 0.42], [Vector2(1.5, 1.2), lamp + Vector3(0.12, 0.03, 0.05), -PI * 0.5, 0.3]]:
		var disc := MeshInstance3D.new()
		var dq := QuadMesh.new()
		dq.size = g[0]
		disc.mesh = dq
		var dm := U.unlit(Color(1.0, 0.62, 0.24, g[3]), U.soft_circle()).duplicate() as StandardMaterial3D
		dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		disc.material_override = dm
		disc.position = g[1]
		disc.rotation.x = g[2]
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crypt.add_child(disc)
		_lamp_glow.append(dm)
	_lamp_at = lamp
	_crypt_light = OmniLight3D.new()
	_crypt_light.light_color = Color(0.25, 0.85, 0.9)
	_crypt_light.light_energy = 1.0   # (19zt: 2.4 over 3.4 m turned the oak signs olive)
	_crypt_light.omni_range = 2.0
	_crypt_light.shadow_enabled = false
	_crypt_light.position = Vector3(0, 0.15, 0.2)
	_crypt.add_child(_crypt_light)
	var glow := MeshInstance3D.new()
	var gq := PlaneMesh.new()
	gq.size = Vector2(w * 0.8, d * 0.9)
	glow.mesh = gq
	var gm := U.unlit(Color(0.25, 0.9, 0.95, 0.5), U.soft_circle()).duplicate() as StandardMaterial3D
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.material_override = gm
	_hole_glow = gm
	glow.position = Vector3(-w * 0.28, -0.42, -0.05)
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
	_hole_motes = motes


## Dec 29 2026 (thirty new players: "a free hard mode after the first win"): the lantern on the
## trapdoor's lid is Heroic's switch, once the floor 2 boss has fallen. Lit red, the way down
## glows like a furnace: the crypt rages from the first room.
var _lamp_at := Vector3.ZERO
var _lamp_glow: Array[StandardMaterial3D] = []
var _hole_glow: StandardMaterial3D
var _stairs_mat: StandardMaterial3D
var _hole_motes: CPUParticles3D
var _hard_words: Node3D
var _hard_state: Label3D
var _hard_tag: Label3D
var hard_open := false
var hard_on := false

func set_hard(open: bool, on: bool, news := false) -> void:
	if _crypt == null or (open == hard_open and on == hard_on and (_hard_tag == null or _hard_tag.visible == news)):
		return
	hard_open = open
	hard_on = on
	if open and _hard_words == null:
		_hard_words = Node3D.new()
		# (from the title's high view the words lie before the lantern; walked up to, they hang over it)
		_hard_words.position = _lamp_at + (Vector3(0, 0.56, 0) if walk_in else Vector3(0.04, 0.0, 0.34))
		_crypt.add_child(_hard_words)
		var l := _book_words(64, 0.0034, Vector3(0, 0.13, 0), Color(1.0, 0.97, 0.88), _hard_words)
		l.text = "HARD"
		_hard_state = _book_words(64, 0.0030, Vector3(0, -0.02, 0), Color.WHITE, _hard_words)
		_hard_tag = _tag_label()
		_hard_tag.text = "NEW!"
		_hard_tag.position = Vector3(0, 0.32 if walk_in else 0.62, 0)
		_hard_words.add_child(_hard_tag)
		_unstretch()
	if _hard_words != null:
		_hard_words.visible = open
		_hard_state.text = "ON" if on else "OFF"
		_hard_state.modulate = Color(1.0, 0.42, 0.25) if on else Color(1.0, 0.82, 0.35)
		_hard_tag.visible = news
	var red := open and on
	for i in _lamp_glow.size():
		var a: float = [0.42, 0.3][i]
		_lamp_glow[i].albedo_color = Color(1.0, 0.16, 0.08, minf(1.0, a * 2.0)) if red else Color(1.0, 0.62, 0.24, a)
	_stairs_mat.albedo_color = Color(1.9, 0.62, 0.36) if red else Color.WHITE
	_crypt_light.light_color = Color(1.0, 0.28, 0.12) if red else Color(0.25, 0.85, 0.9)
	_hole_glow.albedo_color = Color(1.0, 0.3, 0.1, 0.62) if red else Color(0.25, 0.9, 0.95, 0.5)
	_hole_motes.color = Color(1.0, 0.5, 0.22, 0.9) if red else Color(0.45, 1.0, 1.0, 0.9)


## (the trapdoor is stretched to its gap on the screen; the words on it are not)
func _unstretch() -> void:
	if _hard_words != null:
		_hard_words.scale = Vector3(1.0 / _crypt.scale.x, 1.0, 1.0 / _crypt.scale.z) * (0.62 if walk_in else 1.0)


## Where the lantern stands in the room.
func lamp_place() -> Vector3:
	return _crypt.transform * _lamp_at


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
	_unstretch()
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


## The tavern's own sculpts (art/original/tavern, 19zo): the two stone doorways, their oak
## leaves and name signs, the rooms seen through them and the MODES notice board. Each file is
## one texture sheet; `_piece` hangs one of its parts, `_batch` merges them again.
const SCULPTS := "res://art/original/tavern/%s"
static var _sculpts := {}   # file -> {part -> Mesh}
var _forge_mat: StandardMaterial3D   # (the Armory's room: its light breathes with the forge)

## A sculpt's part that is not merged by `_batch` (it moves).
func _loose(parent: Node3D, file: String, part: String, mat: Material, at := Vector3.ZERO, turn := 0.0) -> MeshInstance3D:
	_piece(parent, file, part, mat, at, turn)
	var mi := parent.get_child(-1) as MeshInstance3D
	mi.remove_meta("batch")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _piece(parent: Node3D, file: String, part: String, mat: Material, at := Vector3.ZERO, turn := 0.0) -> void:
	if not _sculpts.has(file):
		var found := {}
		var sc := load(SCULPTS % (file + ".glb")) as PackedScene
		if sc != null:
			var root := sc.instantiate()
			for n in root.find_children("*", "MeshInstance3D", true, false):
				found[str(n.name)] = (n as MeshInstance3D).mesh
			root.free()
		_sculpts[file] = found
	for k: String in _sculpts[file]:
		if part != "" and k != part:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = _sculpts[file][k]
		mi.material_override = mat
		mi.position = at
		mi.rotation.y = turn
		mi.set_meta("batch", true)
		parent.add_child(mi)


## The sheet of sculpt `file` as a material. `lit`: it takes the room's light and keeps a
## little of its own colour in the dark; otherwise its light is painted in.
func _sheet(file: String, lit: bool, own := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(SCULPTS % (file + "_diffuse.webp"))
	if not lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		return m
	m.normal_enabled = true
	m.normal_texture = load(SCULPTS % (file + "_normal.webp"))
	m.roughness = 0.8
	m.metallic_specular = 0.3
	m.emission_enabled = true
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color.WHITE
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = own
	return m


## A stone arch in the wall with its painted oak door standing open, a real room behind it (the
## Armory's forge, the Heroes' hall with its armour) and its name on a gold-rimmed sign.
func _wood_door(id: String) -> void:
	var d: Dictionary = DOORS[id]
	var holder := Node3D.new()
	holder.position = d.at
	add_child(holder)
	var w := DOOR_W
	var h := DOOR_H
	var outer := -1.0 if d.at.x < 0.0 else 1.0
	var glow := Color(1.0, 0.52, 0.2) if id == "armory" else Color(0.38, 0.62, 1.0)
	var room := _sheet("room_" + id, false)
	if id == "armory":
		_forge_mat = room
	_piece(holder, "room_" + id, "", room)
	var mat := _sheet("doors", true, 0.22)   # (one for each door: merged, each stays small enough for its lights)
	_piece(holder, "doors", "arch", mat)
	# (its painted face to the room; flat on the wall a door reads as a banner)
	_piece(holder, "doors", "leaf_" + id, mat, Vector3(outer * 0.62, 0.0, 0.36), -outer * PI * 0.34)
	# its light on the floor in front
	var spill := StandardMaterial3D.new()
	spill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spill.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# (19zs, a critic: "a pale rectangle on the floor outside the ARMORY door"; it was a box)
	spill.albedo_texture = U.soft_circle()
	spill.albedo_color = Color(glow.r, glow.g, glow.b, 0.5)
	var sq := QuadMesh.new()
	sq.size = Vector2(w * 1.7, 2.4)
	var sm := MeshInstance3D.new()
	sm.mesh = sq
	sm.material_override = spill
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sm.rotation.x = -PI * 0.5
	sm.position = Vector3(-outer * 0.1, 0.095, 0.75)
	holder.add_child(sm)
	# the name hangs from the arch on two short chains, over the lit doorway
	_sign(id, Vector3(0, SIGN_Y, 0.42), 0.0, holder, mat)
	var iron := U.mat(Color(0.16, 0.15, 0.16), 0.5)
	for sx in [-0.4, 0.4]:
		_hbox(holder, Vector3(0.03, h + 0.1 - SIGN_Y, 0.03), Vector3(sx * w, (h + 0.1 + SIGN_Y) * 0.5, 0.38), iron)
	# (a warm light on the arch and the sign, as from the candles on the mantel's end beside it)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.36)
	l.light_energy = 0.8
	l.omni_range = 2.4
	l.shadow_enabled = false
	l.position = Vector3(-outer * (w * 0.5 + 0.42), 1.3, 0.57)
	holder.add_child(l)
	_candles.append(l)


const SIGN_Y := 1.66


## MODES: the notice board under its shingled roof, a painted poster for each way to play.
func _board() -> void:
	var holder := Node3D.new()
	holder.position = door_place("modes")
	if walk_in:
		holder.scale = Vector3.ONE * 0.72
	holder.rotation.y = -0.38 if not walk_in else -0.2   # (Dec 21: turned more our way and in from the edge: its right end and DAILY READY were cut on phones)
	add_child(holder)
	_piece(holder, "board", "", _sheet("board", true, 0.25))
	_sign("modes", Vector3(0, 1.62, 0.16), 0.0, holder, _sheet("doors", true, 0.22))


## A gold-rimmed sign (sculpt "sign_<id>": an icon at its left end) with the door's name on it.
const SIGN_W := {"armory": 1.3, "heroes": 1.3, "modes": 1.18}
var _door_signs: Array[Node3D] = []

## (19zu: the doors' signs a size up, and another with Big text)
func _size_door_sign(d: Node3D) -> void:
	var k := 1.12 if TextSize.scale <= 1.0 else 1.27
	d.scale = Vector3.ONE * k
	# (it grows away from its open door, which cut its end off)
	var out: float = {"Sign_heroes": 1.0, "Sign_armory": -1.0}.get(str(d.name), 0.0)
	d.position.x = -out * (k - 1.0) * 0.65


const SIGN_ICON := 0.36   # (the width its icon takes)

func _sign(id: String, at: Vector3, turn: float, parent: Node3D, mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = turn
	holder.name = "Sign_" + id
	parent.add_child(holder)
	_door_signs.append(holder)
	_size_door_sign(holder)
	var text := str(DOORS[id].sign)
	var w: float = SIGN_W[id]
	holder.set_meta("w", w)
	_piece(holder, "doors", "sign_" + id, mat)
	(holder.get_child(holder.get_child_count() - 1) as Node).remove_meta("batch")   # (it grows with Big text)
	var room := w - SIGN_ICON - 0.09
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = 64
	l.pixel_size = minf(0.0042, room / _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	l.modulate = Color(1.0, 0.92, 0.66)
	l.outline_modulate = Color(0.12, 0.06, 0.02)
	l.outline_size = 14
	l.position = Vector3(-w * 0.5 + SIGN_ICON + room * 0.5, 0, 0.055)
	l.shaded = false
	l.double_sided = false
	holder.add_child(l)


## Tables, stools and barrels round the room.
func _furniture() -> void:
	if walk_in:
		if not (_laid or _wild):
			_prop("banner_patternA_red", Vector3(-1.6, 4.15, BACK + 0.06), 1.3)
			_prop("banner_patternA_red", Vector3(-3.6, 4.15, BACK + 0.06), 1.3)
		return   # (tavern_front.gd)
	_table(Vector3(1.75, 0, -2.25))
	_table(Vector3(-3.3, 0, 1.4), [Vector3(-0.95, 0, 0.1)] if _has_book else [Vector3(-0.95, 0, 0.1), Vector3(0.95, 0, -0.1)])   # (its right stool stood before the Book of Forms)
	_table(Vector3(3.6, 0, 1.0))
	_prop("crates_stacked", Vector3(5.3, 0, -0.6), 1.0, 0.2)   # (19zc: out of the way of the Feats cabinet)
	if not (_laid or _wild):
		_prop("banner_patternA_red", Vector3(-1.6, 4.15, BACK + 0.06), 1.3)
		_prop("banner_patternA_red", Vector3(-3.6, 4.15, BACK + 0.06), 1.3)


func _table(at: Vector3, stools := [Vector3(-0.95, 0, 0.1), Vector3(0.95, 0, -0.1)]) -> void:
	var wood := _mat("table")
	var beam := _mat("beam")
	_box(Vector3(1.3, 0.09, 0.85), at + Vector3(0, 0.78, 0), wood)
	for sx in [-0.5, 0.5]:
		for sz in [-0.3, 0.3]:
			_box(Vector3(0.09, 0.76, 0.09), at + Vector3(sx, 0.38, sz), beam)
	for s: Vector3 in stools:
		U.cylinder(self, 0.2, 0.06, wood, at + s + Vector3(0, 0.46, 0))
		for k in 3:
			var a := TAU * k / 3.0
			_box(Vector3(0.05, 0.46, 0.05), at + s + Vector3(cos(a) * 0.13, 0.23, sin(a) * 0.13), beam)
	if _laid and not walk_in:
		return   # (TavernFeast lays it)
	if not _laid:
		_mug(at + Vector3(-0.25, 0.83, 0.1))
	_prop("candle_triple", at + Vector3(0.25, 0.83, -0.05), 0.24)


# ---------------------------------------------------------------- the trophy wall

## Two rows of six across the wall over the doors and the fire, on a great oak board: the floor
## bosses in the order the crypt meets them, then the event bosses (seven in the lower row, a
## little smaller, when Ninelink has its place).
func _trophy_wall(cfg: ConfigFile, fresh: Array) -> void:
	var z := BACK + CHIMNEY_DEEP
	_box(Vector3(5.5, 2.0, 0.06), Vector3(0, 3.0, z + 0.03), _mat("panel"))
	_box(Vector3(5.7, 0.14, 0.12), Vector3(0, 4.0, z + 0.06), _mat("beam"))
	_box(Vector3(5.7, 0.14, 0.12), Vector3(0, 2.0, z + 0.06), _mat("beam"))
	var goals := 0   # (only the next three empty places ask "?"; twelve looked unfinished)
	var wall := on_wall(cfg)
	for i in wall.size():
		var k: String = wall[i]
		var row := mini(i / 6, 1)
		var col := i - row * 6
		var many := row == 1 and wall.size() > 12
		var f := flags(cfg, k)
		var goal := f & FLAG_BEATEN == 0 and goals < 3
		if goal:
			goals += 1
		var p := _plaque(k, f, str(cfg.get_value(SECTION, "by_" + k, "")), Vector3(-2.31 + col * 0.77 if many else -2.2 + col * 0.88, 3.48 - row * 0.94, z + 0.07), k in fresh, goal)
		if many:
			p.scale = Vector3.ONE * 0.87
			p.set_meta("size", 0.87)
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
	# (19zp) sculpted mounts (shields.glb): a planked shield in an iron rim, a gold one for a win
	# without a hit, purple gems on it for a Heroic one. The next goals show their boss carved
	# in the bare wood; the places after them are a plain board with an empty hook.
	if _shield_mat == null:
		_shield_mat = _sheet("shields", true, 0.3)
		_shield_dim = _sheet("shields", true, 0.22)
		_shield_dim.albedo_color = Color(0.62, 0.58, 0.56)
		_head_mat = _sheet("heads", true)
		_head_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		_head_mat.emission = Color.BLACK
		_head_mat.emission_texture = load(SCULPTS % "heads_glow.webp")   # (burning eyes, and a little of every colour)
		_head_mat.emission_energy_multiplier = 1.0
		_carved_mat = StandardMaterial3D.new()
		_carved_mat.albedo_color = Color(0.4, 0.25, 0.15)
		_carved_mat.roughness = 0.85
		_carved_mat.normal_enabled = true
		_carved_mat.normal_texture = _head_mat.normal_texture
		_carved_mat.emission_enabled = true
		_carved_mat.emission = Color(0.05, 0.028, 0.015)
	var mount := Node3D.new()
	mount.scale = Vector3.ONE * SHIELD_K
	mount.position.z = 0.03
	holder.add_child(mount)
	if not beaten and not goal:
		_piece(mount, "shields", "face", _shield_dim)
		_piece(mount, "shields", "hook", _shield_mat, Vector3(0, -0.2, 0.04))
	else:
		_piece(mount, "shields", "face", _shield_mat if beaten else _shield_dim)
		_piece(mount, "shields", "rim_gold" if clean else "rim_iron", _shield_mat if beaten else _shield_dim)
		if clean or heroic:
			_piece(mount, "shields", "orn", _shield_mat)
		if heroic:
			_piece(mount, "shields", "gems", _shield_mat)
	if not beaten and not goal and not walk_in:
		return holder   # (build 983: "FLOOR 7", "FLOOR 8", "EVENT": eight names of nothing yet)
	_piece(holder, "shields", "plate" if beaten else "plate_dim", _shield_mat, Vector3(0, -0.475, 0.07))
	(holder.get_child(holder.get_child_count() - 1) as Node3D).scale.y = 1.3
	var name_l := Label3D.new()
	name_l.double_sided = false
	var title := DoorHall.boss_title(kind)
	var short := title if kind == "A" else title.get_slice(" ", title.get_slice_count(" ") - 1)   # ("EATER" alone said nothing)
	name_l.text = (short.trim_prefix("The ") if beaten else _goal_text(kind)).to_upper()
	name_l.font = _font
	name_l.font_size = 48
	# (19ze: fitted to the plate by the words' real width; SPOREMOTHER and FORGEMASTER were cut
	# at both ends. Big text makes the short names bigger where they fit.)
	var nw := maxf(_font.get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 48).x, 1.0)
	# (19zu, 18 of 20 critics: "SPOREMOTHER, FORGEMASTER shrink below their neighbours"; "Big text
	# doesn't reach them") every name the same height on a taller plate, a long one set narrower
	name_l.set_meta("fit", Vector3(0.79, nw, 0.66))
	_grow(name_l, 0.0038, 0.0045)
	name_l.modulate = Color(0.16, 0.08, 0.03) if beaten else Color(0.75, 0.68, 0.58)
	name_l.outline_size = 0
	name_l.shaded = false
	name_l.position = Vector3(0, -0.475, 0.09)
	holder.add_child(name_l)
	if beaten or goal:
		_head(holder, kind, HEAD_TOP_LOW if at.y < 3.0 else HEAD_TOP, beaten)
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


const SHIELD_K := 1.08   # (the sculpted shield is 0.64 wide, 0.72 tall)
const HEAD_TOP := 0.47
const HEAD_TOP_LOW := 0.37   # (the lower row: the name plate of the shield above starts at about 0.39)
const HEAD_FOOT := -0.35
const HEAD_W := 0.7
var _shield_mat: StandardMaterial3D
var _shield_dim: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _carved_mat: StandardMaterial3D

## A boss's trophy head on its shield (heads.glb: twelve reliefs made for the wall on one
## sheet, 19zp; the bosses' own bodies, squeezed to a head, were small and brought about 5 MB
## of pictures each), as big as the shield and `top` allow. Not beaten yet: carved in its wood.
func _head(holder: Node3D, kind: String, top: float, beaten: bool) -> void:
	if kind == "D":   # (Ninelink's relief is with the rest of Lantern Night's own pieces)
		var d := MeshInstance3D.new()
		d.mesh = LanternDress.part("head_D", "trophy")
		var dm := LanternDress.sheet(false, "trophy").duplicate() as StandardMaterial3D
		if not beaten:
			dm = _carved_mat.duplicate()
			dm.normal_texture = LanternDress.sheet(false, "trophy").normal_texture
		d.material_override = dm
		d.set_meta("batch", true)
		holder.add_child(d)
	else:
		_piece(holder, "heads", "head_" + kind, _head_mat if beaten else _carved_mat)
	var mi := holder.get_child(holder.get_child_count() - 1) as MeshInstance3D
	if mi == null:
		return
	var box := mi.mesh.get_aabb()
	var s := minf(HEAD_W / box.size.x, (top - HEAD_FOOT) / box.size.y)
	var deep := 1.0
	if beaten:
		mi.remove_meta("batch")   # (it swells under a tap)
		_heads[kind] = mi
	else:
		s *= 0.86
		deep = 0.45
	mi.scale = Vector3(s, s, s * deep)
	mi.position = Vector3(0, HEAD_FOOT * (1.0 if beaten else 0.8) - box.position.y * s, (0.03 if beaten else 0.05) - box.position.z * s * deep)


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
var looking := "":
	set(side):
		if side == "" and looking != "":
			_looked = looking
		looking = side
var turned := 0.0   # (0..1: how far the camera is turned from the middle: game.gd's _view_k)
var _looked := ""   # (the side it is coming home from: its words stay till it is there)

func last_look() -> String:
	return _looked if looking == "" and turned > 0.02 else ""

var _corner_words := {"bar": [], "feats": []}


func _process(delta: float) -> void:
	if TextSize.scale != _grown_at:
		_regrow()
	_t += delta
	if _relic_on != null and _relic.visible:
		_relic_on.rotation.y = 0.28 * sin(_t * 0.7)
	if _book_glow != null and _book.visible:
		_book_glow.albedo_color.a = 0.42 + 0.12 * sin(_t * 1.7)
	var vr := get_viewport().get_visible_rect().size
	var wide := vr.x > vr.y * 0.75   # (a wide screen sees the whole board: its rows read there)
	for side: String in _corner_words:
		for l in _corner_words[side]:
			if is_instance_valid(l):
				(l as Node3D).visible = looking == side or (looking == "" and turned > 0.02 and _looked == side) or (wide and side == "bar") or walk_in
	if _fire_light:
		var f := 0.85 + 0.1 * sin(_t * 9.1) + 0.06 * sin(_t * 23.0 + 1.3) + 0.05 * sin(_t * 3.7)
		_flare = maxf(0.0, _flare - delta * 0.62)
		_fire_light.light_energy = 3.2 * f * (1.0 + 3.0 * _flare)
		if _fire_mat:
			var fg := minf(0.92 + 0.12 * f + 0.4 * _flare, 1.4)
			_fire_mat.albedo_color = Color(fg, fg, fg)
		for fm in _flame_mats:
			fm.set_shader_parameter("flare", _flare)
		(_mouth_glow.material_override as StandardMaterial3D).albedo_color.a = minf(0.30 * f + 0.55 * _flare, 0.85)
		(_fire_floor.material_override as StandardMaterial3D).albedo_color.a = minf(0.26 * f + 0.6 * _flare, 0.85)
		# (up in a rush, down slowly)
		var up := smoothstep(0.0, 1.0, minf((1.0 - _flare) * 6.0, _flare * 1.5))
		_burst.visible = _flare > 0.0 and up > 0.02
		if _burst.visible:
			var bs := _burst.mesh as QuadMesh
			_burst.scale = Vector3(0.75 + 0.25 * up, up, 1.0)
			_burst.position.y = 0.1 + bs.size.y * 0.5 * up
	if _skull_lit > 0.0:
		_skull_lit = maxf(0.0, _skull_lit - delta)
		var lit := minf(_skull_lit, 1.0) * smoothstep(0.0, 0.35, 5.0 - _skull_lit)
		for i in _skull_eyes.size():
			(_skull_eyes[i].material_override as StandardMaterial3D).albedo_color.a = lit * (0.9 if i % 2 == 0 else 0.5 + 0.12 * sin(_t * 5.0))
	if _forge_mat:
		var g := 0.95 + 0.06 * sin(_t * 7.3 + 1.0) + 0.04 * sin(_t * 17.0)
		_forge_mat.albedo_color = Color(g, g, g)
	for i in _candles.size():
		var c := _candles[i]
		if is_instance_valid(c):
			c.light_energy = (0.9 if c.omni_range < 3.0 else 1.2) * (0.92 + 0.08 * sin(_t * (7.0 + i) + i * 1.7))
	if _crypt_light:
		_crypt_light.light_energy = 1.0 * (0.8 + 0.2 * sin(_t * 1.6))
	_cat_tick(delta)
	_keeper_tick(delta)
	_guest_tick(delta)
	_feat_tick(delta)
	if _sign_mats.has("main"):   # (PLAY and CONTINUE breathe)
		(_sign_mats.main as StandardMaterial3D).emission_energy_multiplier = SIGN_OWN.main + 0.16 * (0.5 + 0.5 * sin(_t * 3.0))
	if _lamp_mat:
		var lk := 0.94 + 0.05 * sin(_t * 8.3) + 0.03 * sin(_t * 19.0)
		_lamp_mat.albedo_color = Color(lk * 1.5, lk * 0.42, lk * 0.3) if hard_open and hard_on else Color(lk, lk, lk)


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
	if is_close(side) or side == "stairs":
		return _close_pose(side, aspect)
	var bar := side == "bar"
	var at := CHALK_AT + Vector3(0.1, -0.02, 0) if bar else CABINET_AT + Vector3(0, CABINET_H * 0.52, 0)
	var size := Vector2(1.8, 1.8) if bar else Vector2(2.9, 3.2)
	var dir := (Vector3(0.1, 0.08, 1.0) if bar else Vector3(-0.12, 0.38, 1.0)).normalized()
	var tv := tan(deg_to_rad(VIEW_FOV * 0.5))
	var d := maxf(size.x * 0.5 / (tv * aspect), size.y * 0.5 / (tv * 0.68))
	var from := at + dir * d
	from.y -= d * tv * 0.05   # (the corner a little above the middle: BACK sits low)
	return global_transform * Transform3D(Basis.looking_at(at - from, Vector3.UP), from)


## Dec 22 2026, ten critics played the still tavern against walking round it: all ten would hand
## a stranger the still one, and what they loved in the walk was going right up to the cat, the
## barkeep and the trophies. So a tap on one of those takes the still picture's camera to it.
static func is_close(side: String) -> bool:
	return side in ["cat", "keeper", "fire", "skull"] or side.begins_with("plaque_")


func _close_pose(side: String, aspect: float) -> Transform3D:
	var at := Vector3.ZERO
	var size := Vector2(1.3, 1.3)
	var dir := Vector3(0.1, 0.08, 1.0)
	match side:
		"cat":
			at = to_local(_cat.global_position) + Vector3(0.12, 0.1, 0) if _cat != null else Vector3(-0.4, 1.6, BACK + 0.7)
		"keeper":
			at = (to_local(_keeper.global_position) if is_instance_valid(_keeper) else Vector3(-2.5, 0, -3.75)) + Vector3(0.12, 1.08, 0)
			size = Vector2(1.2, 1.3)
			dir = Vector3(0.5, 0.08, 1.0)   # (from the right: a resting hero sits in front of the bar)
		"fire":
			at = Vector3(0, 0.95, BACK + 0.5)
			size = Vector2(1.75, 1.9)
			dir = Vector3(0.0, 0.1, 1.0)
		"skull":
			at = SKULL_AT + Vector3(0, -0.04, 0)
			size = Vector2(0.78, 0.86)
			dir = Vector3(0.0, -0.04, 1.0)
		"stairs":   # (PLAY: the hero jumps down the steps, the way down in the middle of the screen)
			var c := _crypt.position if _crypt != null else Vector3.ZERO
			var eye := c + Vector3(0, 3.0, 2.9)
			return global_transform * Transform3D(Basis.looking_at(c + Vector3(0, 0.1, 0) - eye, Vector3.UP), eye)
		_:
			at = plaque_place(side.trim_prefix("plaque_")) + Vector3(0, -0.15, 0)   # (its name stays over the note)
			size = Vector2(1.12, 1.2)
			dir = Vector3(0.0, -0.1, 1.0)
	var tv := tan(deg_to_rad(VIEW_FOV * 0.5))
	var d := maxf(size.x * 0.5 / (tv * aspect), size.y * 0.5 / (tv * 0.6))
	var from := at + dir.normalized() * d
	return global_transform * Transform3D(Basis.looking_at(at - from, Vector3.UP), from)


func _chalkboard(cfg: ConfigFile) -> void:
	var frame := _mat("beam")
	# (19zd: a taller board with bigger chalk, so on a phone it fills the corner view instead
	# of a strip of board under bare wall)
	_box(Vector3(1.62, CHALK_H + 0.12, 0.05), CHALK_AT + Vector3(0, 0, -0.01), frame)
	_box(Vector3(1.5, CHALK_H, 0.04), CHALK_AT + Vector3(0, 0, 0.01), U.mat(Color(0.07, 0.1, 0.08) if not walk_in else Color(0.1, 0.17, 0.13), 0.95))
	if walk_in:   # (walked up to, the board has a frame of its own with brass corners)
		var brass := U.mat(Color(0.86, 0.62, 0.24), 0.35, 0.1)
		for s in [-1.0, 1.0]:
			_box(Vector3(0.11, CHALK_H + 0.2, 0.09), CHALK_AT + Vector3(s * 0.79, 0, 0.02), _mat("oak"))
			_box(Vector3(1.69, 0.11, 0.09), CHALK_AT + Vector3(0, s * (CHALK_H * 0.5 + 0.045), 0.02), _mat("oak"))
			for v in [-1.0, 1.0]:
				_box(Vector3(0.15, 0.15, 0.1), CHALK_AT + Vector3(s * 0.79, v * (CHALK_H * 0.5 + 0.045), 0.022), brass)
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
	title.double_sided = false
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
		name_l.double_sided = false
		name_l.text = str(f.name).to_upper()
		name_l.font = _font
		name_l.font_size = 40
		# (19ze: one size for every name, long ones on two lines, hung from the shelf's edge;
		# they ran from huge to unreadable, and sat over the prizes on the shelf below)
		# (19zk, five critics on 19zh: "the prizes on the shelf below poke through the names")
		# one line on a dark plate along the shelf's front edge, never hanging below it
		var nw := maxf(_font.get_string_size(name_l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 40).x, 1.0)
		name_l.set_meta("fit", Vector3(0.39, nw, 0.7))
		_grow(name_l, FEAT_NAME_PX * 1.15, FEAT_NAME_PX * 1.3)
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
			q.double_sided = false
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
	{"at": Vector3(-2.0, 0, -0.95), "slide": 0.6, "rot": PI + 0.75, "anim": "Sit_Chair_Idle", "stool": true},   # (19zl: -1.62 sat in the hero's crossbow; -1.42, -1.85 over the Armory's doorway)   # on a cushion left of the hero, by the fire
	{"at": Vector3(3.1, 0, -0.75), "rot": PI - 0.75, "anim": "Sit_Chair_Idle", "stool": true},   # (19zs, all five critics on build 934: at 1.6 "the barbarian covers the MODES board", his legs under the NEXT line) right of the notice board: wide screens
	{"at": Vector3(-4.0, 0, -1.55), "rot": -PI * 0.5 - 0.5, "anim": "Idle"},              # back to the bar, facing the room
	{"at": Vector3(4.55, 0.02, 0.9), "rot": -PI * 0.5 + 0.55, "anim": "Sit_Chair_Idle"},   # on the far stool at the front table (seen on wide screens)
]
## (walked in: one by the fire, one at each front table, one at the bar)
const GUESTS_IN := [
	{"at": Vector3(0.64, 0, -3.2), "rot": PI - 0.05, "anim": "Sit_Chair_Idle", "stool": true},
	{"at": Vector3(-4.25, 0, 1.3), "rot": -1.99, "anim": "Sit_Chair_Idle", "stool": true},
	{"at": Vector3(4.2, 0, 1.1), "rot": 1.99, "anim": "Sit_Chair_Idle", "stool": true},
	{"at": Vector3(-5.0, 0, -2.3), "rot": -2.21, "anim": "Idle"},
]
const GUEST_SCALE := 0.84
const MUG_IN_HAND := Vector3(0, -0.1, 0)
const RIGHT_EDGE := Vector3(2.56, 1.7, -0.13)   # (19zu: the MODES sign's far end, the same)
const LEFT_EDGE := Vector3(-2.92, 1.0, -3.75)   # (the barkeep's far elbow: the title's camera keeps it on the screen)


## (19zs, the critics: "keep every character fully in or fully out of the frame") the first
## resting hero slides in from the screen's edge as far as `slide`; one the edge would still
## cut is not shown.
func frame_guests(cam: Camera3D) -> void:
	var vw := get_viewport().get_visible_rect().size.x
	var right := cam.global_transform.basis.x
	for i in _guests.size():
		var v := _guests[i].node as Node3D
		if not is_instance_valid(v):
			continue
		var sp: Dictionary = GUEST_SPOTS[i]
		var mid := global_transform * ((sp.at as Vector3) + Vector3(0, 0.6, 0))
		if cam.is_position_behind(mid):
			continue
		var c := cam.unproject_position(mid)
		var ppm := cam.unproject_position(mid + right).distance_to(c)
		var half := ppm * 0.62
		if sp.has("slide"):
			var dx := clampf((vw * 0.012 - (c.x - half)) / maxf(ppm, 1.0), 0.0, float(sp.slide))
			c.x += dx * ppm
			var x := (sp.at as Vector3).x + dx
			if absf(v.position.x - x) > 0.01:
				v.position.x = x
				for m in ["cushion", "pool"]:
					if v.has_meta(m):
						(v.get_meta(m) as Node3D).position.x = x
		var slack := 10.0 if v.visible else 0.0   # (no blinking at the very edge)
		_show_guest(v, c.x - half > -slack and c.x + half < vw + slack)


func _show_guest(v: Node3D, on: bool) -> void:
	if v.visible == on:
		return
	v.visible = on
	for m in ["cushion", "pool"]:
		if v.has_meta(m):
			(v.get_meta(m) as Node3D).visible = on
var guests_for := "?"   # (the hero standing ready when the guests were seated: game.gd seats them again when it changes)
var _guests: Array = []   # [{id, node}]


static func guest_spots() -> Array:
	return GUESTS_IN if walk_in else GUEST_SPOTS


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
	var spots := guest_spots()
	for i in mini(defs.size(), spots.size()):
		var sp: Dictionary = spots[i]
		var def: Dictionary = defs[i]
		var v := CharacterVisual.new()
		v.name = "Guest_" + str(def.id)
		add_child(v)
		v.build(Heroes.look(def, true))
		light_person(v)
		v.position = sp.at
		v.rotation.y = sp.rot
		v.scale = Vector3.ONE * GUEST_SCALE
		v.set_meta("pool", _pool(sp.at, 1.15))
		# (the pedestal's strong edge light made a resting hero glow like a ghost: a faint one)
		var rim := v._tint_mat as ShaderMaterial
		if rim and rim.get_shader_parameter("power") != null:
			var rc: Color = rim.get_shader_parameter("rim")
			# (19zi, the critics on 19zh: "the resting heroes melt into the brown floor") a warm
			# firelit edge, half the pedestal's
			rim.set_shader_parameter("rim", Color(1.0, 0.78, 0.5, rc.a * 0.55))
			rim.set_shader_parameter("power", 3.0)
		if str(sp.anim).begins_with("Sit"):
			# (a drawn sword pointed at the hero and a crossbow lay in a lap: their arms are put
			# away, and (19zu) the right hand has a tankard)
			for att in v.find_children("*", "BoneAttachment3D", true, false):
				if str((att as BoneAttachment3D).bone_name).begins_with("handslot"):
					for w in att.get_children():
						if w is Node3D:
							(w as Node3D).visible = false
			var ks := Art._find_skeleton(v)
			if ks != null and ks.find_bone("handslot.r") >= 0:
				var hand := BoneAttachment3D.new()
				ks.add_child(hand)
				hand.bone_name = "handslot.r"
				_piece(hand, "bar", "mug", _bar_sheet(sp.at), MUG_IN_HAND)
				(hand.get_child(0) as Node).remove_meta("batch")
				(hand.get_child(0) as Node3D).scale = Vector3.ONE * 1.6
		var a := v._anim
		var n := str(sp.anim)
		if a and a.has_animation(n):
			a.get_animation(n).loop_mode = Animation.LOOP_LINEAR
			v._anim_names["idle"] = n
			a.play(n, 0.0)
			a.seek(randf() * a.get_animation(n).length, true)
		if sp.get("stool", false):
			_stool(v, sp.at)
		_guests.append({"id": str(def.id), "node": v})


## (19zu, 7 of 20 critics: "resting heroes sit on the floor") an oak stool with a red cushion,
## put right under a hero sitting at `at`: the sitting pose's hips are behind its feet.
func _stool(v: CharacterVisual, at: Vector3) -> void:
	var ks := Art._find_skeleton(v)
	var hip := ks.find_bone("hips") if ks != null else -1
	var off := Vector3.ZERO
	var high := 0.42
	if hip >= 0:
		var h := global_transform.affine_inverse() * (ks.global_transform * ks.get_bone_global_pose(hip).origin) - at
		off = Vector3(h.x, 0, h.z)
		high = clampf(h.y - 0.08, 0.25, 0.6)
	var st := Node3D.new()
	st.position = at
	add_child(st)
	U.cylinder(st, 0.25, 0.07, _mat("table"), off + Vector3(0, high - 0.12, 0))
	U.cylinder(st, 0.23, 0.05, U.mat(Color(0.42, 0.1, 0.08), 0.85), off + Vector3(0, high - 0.05, 0))
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		_hbox(st, Vector3(0.06, high - 0.1, 0.06), off + Vector3(cos(a) * 0.17, (high - 0.1) * 0.5, sin(a) * 0.17), _mat("beam"))
	v.set_meta("cushion", st)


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
		if not is_instance_valid(v) or not v.visible or _guests[i].id == _last_chatter or cam.is_position_behind(v.global_position):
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
	var standing := not str(guest_spots()[gi].anim).begins_with("Sit")
	var head := gv.global_position + Vector3(0, (2.0 if standing else 1.35) * GUEST_SCALE, 0)
	say(g.id, head, str(lines[randi() % lines.size()]))
	Sfx.play("voice", 0.45, float(Heroes.get_hero(g.id).get("voice", 1.0)))
	var rest := float(guest_spots()[gi].rot)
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
		if not is_instance_valid(v) or not v.visible:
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


const CAT := "res://art/original/tavern/tavern_cat.glb"
## A ginger cat asleep on the mantel, its side rising and falling, a "z" drifting up now and then.
## (BUILD 19zn, Jesse picked it from a side by side; critics: the old ball cat "reads as an
## orange loaf") a sculpted ginger cat asleep on the mantel, one paw and its tail hanging over
## the edge. Its parts turn on their own: Head (with Whiskers and the open eyes), Body, Tail.
func _make_cat(at: Vector3) -> void:
	_cat = Node3D.new()
	_cat.name = "Cat"
	_cat.position = at
	_cat.scale = Vector3.ONE * CAT_SCALE
	add_child(_cat)
	var model := (load(CAT) as PackedScene).instantiate() as Node3D
	_cat.add_child(model)
	_cat_body = model.find_child("Body", true, false)
	_cat_head = model.find_child("Head", true, false)
	_cat_tail = model.find_child("Tail", true, false)
	_cat_eyes = model.find_child("EyesOpen", true, false)
	for n: Node3D in [_cat_eyes, model.find_child("Whiskers", true, false)]:
		n.get_parent().remove_child(n)
		_cat_head.add_child(n)
		n.position = Vector3.ZERO   # (all three turn about the same point)
	_cat_eyes.visible = false
	for g in model.find_children("*", "MeshInstance3D", true, false):
		var mi := g as MeshInstance3D
		var m := (mi.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.rim_enabled = true
		m.rim = 0.25
		m.rim_tint = 0.65
		m.metallic_specular = 0.2
		mi.set_surface_override_material(0, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


## (19zu, the critics: "taps give only a bubble") the cat bounces up off the mantel, all its
## feet at once, and lands with a squash.
var _cat_tw: Tween
var _cat_home := Vector3.INF
const CAT_SCALE := 1.18

func _cat_jump(high: float) -> void:
	if _cat == null:
		return
	if _cat_home == Vector3.INF:
		_cat_home = _cat.position
	_cat_awake = maxf(_cat_awake, 1.6)
	if _cat_tw != null and _cat_tw.is_valid():
		_cat_tw.kill()
	_cat.position = _cat_home
	_cat_tw = _cat.create_tween()
	_cat_tw.tween_property(_cat, "scale", Vector3(1.12, 0.78, 1.0) * CAT_SCALE, 0.07)
	_cat_tw.tween_property(_cat, "position", _cat_home + Vector3(0, high, 0), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_cat_tw.parallel().tween_property(_cat, "scale", Vector3(0.9, 1.22, 1.0) * CAT_SCALE, 0.12)
	_cat_tw.tween_property(_cat, "position", _cat_home, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_cat_tw.tween_property(_cat, "scale", Vector3(1.15, 0.8, 1.0) * CAT_SCALE, 0.05)
	_cat_tw.tween_property(_cat, "scale", Vector3.ONE * CAT_SCALE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


var _next_stretch := 9.0

func _cat_tick(delta: float) -> void:
	if _cat == null:
		return
	var awake := _cat_awake > 0.0
	_cat_awake = maxf(0.0, _cat_awake - delta)
	_cat_body.scale = Vector3(1.0, 1.0 + 0.035 * sin(_t * 2.1), 1.0)
	var want := Vector3(-0.22, -0.1, 0.0) if awake else Vector3(0.012 * sin(_t * 2.1), 0.0, 0.0)
	_cat_head.rotation = _cat_head.rotation.lerp(want, 1.0 - exp(-8.0 * delta))
	_cat_eyes.visible = awake
	_cat_tail.rotation.z = lerpf(_cat_tail.rotation.z, 0.34 * sin(_t * 5.5) if awake else 0.12 * sin(_t * 1.1), 1.0 - exp(-6.0 * delta))
	_next_stretch -= delta
	if _next_stretch <= 0.0 and not awake:   # (now and then it wakes and has a look round)
		_next_stretch = randf_range(14.0, 22.0)
		_cat_awake = 2.2
	if awake and is_instance_valid(_z_word):
		_z_word.queue_free()   # (no snore over open eyes)
	if not awake:
		_next_z -= delta
		if _next_z <= 0.0:
			_next_z = randf_range(2.6, 4.0)
			_z_word = _float_word(_cat_head.global_position + Vector3(-0.28, 0.2, 0), "z", Color(0.85, 0.9, 1.0), 0.0036, 1.6, 0.26)   # (0.26: it fades under the trophies' names; it sat on FORGEMASTER)


## A word drifting up and fading out (the cat's z, a pop of the fire).
func _float_word(at: Vector3, text: String, col: Color, px: float, life: float, rise := 0.55) -> Label3D:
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
	tw.tween_property(l, "global_position", at + Vector3(0.15, rise, 0), life)
	tw.tween_property(l, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)
	return l

var _z_word: Label3D


## Whatever was being said is over (the eyes moved on).
func hush() -> void:
	for k in _said:
		if is_instance_valid(_said[k]):
			(_said[k] as Node3D).queue_free()
	_said.clear()


## A speech bubble over a speaker: dark words on a parchment bubble whose tail points down
## at `head` (the top of the speaker's head), kept on screen (the tail still finds the
## speaker), gone after a while. One at a time.
## (19ze, the 5 critics on 19zd: "lines float with no bubble or tail: who is talking?")
const SAY_PX := 0.0042   # (m per pixel of the words at their font size)
const SAY_FONT := 60
const SAY_WRAP := 400.0
const SAY_PAD := Vector2(30, 20)
const SAY_TAIL := 34.0


## (19zs, the critics on build 934: "the barkeep's bubble hides two trophies, its tail points at
## TYRANT") `beside`: the bubble stands to the right of the head, its tail pointing left at it.
func say(who: String, head: Vector3, text: String, beside := false) -> void:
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
	if walk_in:   # (the same size on the screen from across the room or face to face)
		px *= clampf(cam.global_position.distance_to(head) / 5.6, 0.2, 1.6)
	elif is_close(looking):
		px *= clampf(cam.global_position.distance_to(head) / 7.2, 0.2, 1.0)
	var cb := cam.global_transform.basis
	var root := Node3D.new()
	add_child(root)
	var centre := head + cb.y * ((body.y * 0.5 + SAY_TAIL) * px)
	# Kept on screen: the body slides in from the edge, the tail stays over the speaker.
	var vp := get_viewport().get_visible_rect().size
	var shift := 0.0
	var tail_y := 0.0
	if beside:
		var at := head + cb.x * ((body.x * 0.5 + SAY_TAIL) * px)
		var spot := _beside(cam, at, body * 0.5 * px)
		beside = spot != Vector3.INF
		if beside:
			centre = spot
			tail_y = (spot - at).dot(cb.y) / px   # (less than 0: the bubble hangs lower than the head)
	if beside:
		pass
	elif not cam.is_position_behind(centre):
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
			if who != "hero" and Game.hero != null and not walk_in:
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
	pic.texture = _bubble_pic(body, tail_x) if not beside else _bubble_side_pic(body, clampf(tail_y, -body.y * 0.5 + 24.0, body.y * 0.5 - 24.0))
	pic.pixel_size = px * 2.0   # (the picture is drawn at half size)
	pic.position = Vector3(0, -SAY_TAIL * 0.5 * px, 0) if not beside else Vector3(-SAY_TAIL * 0.5 * px, 0, 0)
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
	root.set_meta("head", head)
	root.set_meta("off", cb.inverse() * (centre + cb.x * shift - head))
	root.set_meta("far", cam.global_position.distance_to(head))
	var tw := root.create_tween()
	# (turn_bubbles sets the size every frame: the pop is one part of it)
	root.set_meta("pop", 0.6)
	tw.tween_method(func(v: float): root.set_meta("pop", v), 0.6, 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(pic, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(root.queue_free)


## As the eyes move, the bubbles keep turned to them and the same size to them.
func turn_bubbles(cam: Camera3D) -> void:
	for k in _said:
		if not is_instance_valid(_said[k]) or not (_said[k] as Node3D).has_meta("far"):
			continue
		var root := _said[k] as Node3D
		var head: Vector3 = root.get_meta("head")
		var grow := cam.global_position.distance_to(head) / maxf(float(root.get_meta("far")), 0.1)
		var cb := cam.global_transform.basis.orthonormalized()
		var s := float(root.get_meta("pop", 1.0)) * grow
		root.global_transform = Transform3D(cb.scaled(Vector3.ONE * s), head + cb * (root.get_meta("off") as Vector3) * grow)


## Where a bubble of half size `half` (metres) centred at `at` clears the doors' names: there or
## a little lower; Vector3.INF where it would leave the screen's side or still cover one.
func _beside(cam: Camera3D, at: Vector3, half: Vector2) -> Vector3:
	if cam.is_position_behind(at):
		return Vector3.INF
	var cb := cam.global_transform.basis
	var c := cam.unproject_position(at)
	var ppm := cam.unproject_position(at + cb.x).distance_to(c)
	var hs := half * ppm
	if ppm < 1.0 or c.x + hs.x > get_viewport().get_visible_rect().size.x * 0.97:
		return Vector3.INF
	var keep := _sign_rects(cam)
	for k in 7:
		var dy := hs.y * 0.22 * k
		var box := Rect2(c - hs + Vector2(0, dy), hs * 2.0)
		var hit := false
		for r: Rect2 in keep:
			hit = hit or box.intersects(r)
		if not hit:
			return at - cb.y * (dy / ppm)
	return Vector3.INF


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


## The bubble with its tail on the left, `tail_y` pixels under its middle (less than 0: over it).
static func _bubble_side_pic(body: Vector2, tail_y: float) -> ImageTexture:
	# (the bubble of the turned size with its tail below, turned a quarter: the tail goes left)
	var img := _bubble_pic(Vector2(body.y, body.x), tail_y).get_image()
	img.rotate_90(CLOCKWISE)
	return ImageTexture.create_from_image(img)


const KEEPER_LINES := ["Another round?", "Mind the trapdoor, hero.", "We don't serve the living. Usually.",
		"Wipe your boots. Bones everywhere.", "Heads on the wall? Bring me more.", "The cat bites. I don't."]
## And in Hunter's Week (TavernHunt).
const HUNT_LINES := ["Leaves in the ale again.", "That hound followed the horn home.", "Something big walks out there. Bones that size...",
		"Don't chase the hare. Everyone chases the hare.", "The tree? It was here when I woke up.", "Blow the horn outside, hero."]
## And while the Bone Feast is on (TavernFeast).
const FEAST_LINES := ["Eat! You look all bones.", "The Glutton sent the cake. Don't ask.", "Seconds? The dead are on thirds.",
		"Six plates and you'll hit the roof.", "The cat is NOT on the menu.", "Mind the candles, hero."]

## What the skull cut in the chimney says of each boss (game.gd _skull_line): each one's own
## attack, and the way out of it, as its script has it.
const WHISPERS := {
	"K": "His marks hit when they FILL IN. Dash out, then strike back.",
	"L": "When its soul gem stands, nothing hurts it. Break the gem first.",
	"C": "After it breaks the floor it stands smoking. Hit it then.",
	"S": "When spores cover the floor, stand in a circle of clean air.",
	"P": "When a bandage catches you, DASH to snap it.",
	"T": "Before the wave, one lane stays dark. Stand in it.",
	"M": "Hide behind its crystals: they stop carts and shots.",
	"B": "Your own footprints burn. Never walk back over them.",
	"F": "Step onto the tile that was just stamped.",
	"A": "Inside the star shape is safe. Its lines are not.",
	"Q": "In the dark, break all her shades and she falls stunned.",
	"Y": "Get out of the ring before his chain spins.",
	"D": "Break it link by link. Each lost link makes it faster, and shorter.",
}
const SKULL_AT := Vector3(0, 1.69, BACK + 0.52)
const SKULL_EYE := Vector3(0.046, 0.036, 0.135)   # (from SKULL_AT, either side)
var _skull_eyes: Array[MeshInstance3D] = []
var _skull_lit := 0.0


## Two crypt-blue lights in its sockets, made the first time it is asked something.
func _skull_wake() -> void:
	if _skull_eyes.is_empty():
		for s in [-1.0, 1.0]:
			for big in [false, true]:
				var e := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2.ONE * (0.2 if big else 0.062)
				e.mesh = q
				e.material_override = _glow_mat(Color(0.25, 0.85, 1.0, 0.0) if big else Color(0.8, 1.0, 1.0, 0.0))
				e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				e.position = SKULL_AT + SKULL_EYE * Vector3(s, 1, 1) + Vector3(0, 0, 0.004 if big else 0.0)
				add_child(e)
				_skull_eyes.append(e)
	_skull_lit = 5.0


## What's under a tap in the room (not a door or a plaque): "cat", "keeper", "fire", "skull" or "".
func thing_at(cam: Camera3D, pos: Vector2) -> String:
	var spots := {}
	if _cat != null:
		spots["cat"] = [_cat.global_position + Vector3(0, 0.2, 0), 0.5]
	if is_instance_valid(_keeper):
		spots["keeper"] = [_keeper.global_position + Vector3(0, 1.0, 0), 0.7]
	spots["fire"] = [global_transform * Vector3(0, 0.5, BACK + 0.6), 0.6]
	spots["skull"] = [global_transform * SKULL_AT, 0.3]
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
			_cat_jump(0.2 if not was_awake else 0.3)
			say("cat", _cat_head.global_position + Vector3(0.2, 0.1, 0), ["mrrp?", "prrr...", "mew!"][randi() % 3] if not was_awake else "HSS!", true)
		"keeper":
			var lines := FEAST_LINES if _laid else HUNT_LINES if _wild else KEEPER_LINES
			_keeper_line = (_keeper_line + 1 + randi() % 2) % lines.size()
			var up_close := looking == "keeper"
			say("keeper", _keeper.global_position + (Vector3(0.05, 1.72, 0) if up_close else Vector3(0.3, 1.25, 0)), lines[_keeper_line], not up_close)   # (say() keeps it on screen)
			Sfx.play("clink", 0.6)
			_keep_look = KEEP_TOAST   # (_keeper_tick: he looks up from his tankard)
		"skull":
			_skull_wake()
			Sfx.play("voice", 0.6, 0.55)
		"fire":
			for k in _said:   # (its flare is the answer: the last speaker's bubble goes)
				if is_instance_valid(_said[k]):
					(_said[k] as Node3D).queue_free()
			_said.clear()
			_flare = 1.0
			_cat_jump(0.12)   # (the cat lies right over it)
			Sfx.play("ignite", 0.45, randf_range(0.9, 1.1))
			var sp := CPUParticles3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.1, 0.1)
			var m := U.unlit(Color(1.0, 0.6, 0.2), U.soft_circle()).duplicate() as StandardMaterial3D
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			q.material = m
			sp.mesh = q
			sp.amount = 90
			sp.lifetime = 1.7
			sp.one_shot = true
			sp.explosiveness = 0.9
			sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			sp.emission_box_extents = Vector3(0.45, 0.05, 0.1)
			sp.direction = Vector3(0, 1, 0.25)
			sp.spread = 30.0
			sp.initial_velocity_min = 2.0
			sp.initial_velocity_max = 4.6
			sp.gravity = Vector3(0, -1.8, 0)
			sp.color = Color(1.0, 0.7, 0.3)
			sp.position = Vector3(0, 0.4, BACK + 0.8)
			add_child(sp)
			sp.emitting = true
			get_tree().create_timer(2.0).timeout.connect(sp.queue_free)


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


## The title's buttons as signs in the room that is walked in: PLAY's behind the stairs, the
## others round the hole. Each keeps its place; only its words and look change (title_props).
const SIGNS_IN := {   # foot, size, turn
	"main": [Vector3(-1.0, 0, -1.3), Vector2(1.72, 0.66), 0.0],
	"quick": [Vector3(-2.02, 0, -0.55), Vector2(0.62, 0.56), 0.32],
	"right": [Vector3(0.14, 0, -0.95), Vector2(0.62, 0.56), -0.22],   # (Dec 22, Jesse's recording: at .02 it stood in front of CONTINUE's post)
	"pass": [Vector3(0.74, 0, -0.3), Vector2(0.62, 0.56), -0.2],   # (right of the way down: at the far left it was out of sight from the door)
}
var stood := {}   # title button id -> where its sign stands (its foot)
var _turned := {}

func stand_props(props: Array) -> void:
	stood.clear()
	var has_cont := props.any(func(p: Dictionary) -> bool: return p.id == "continue")
	for p: Dictionary in props:
		var id: String = p.id
		if not SIGN_LOOKS.has(id):
			continue
		var sg: Dictionary = _signs.get(id, {})
		if sg.is_empty():
			sg = _make_sign(id)
			_signs[id] = sg
		_sign_look(sg, str(p.get("look", id)))
		var key := "main" if id == "continue" or (id == "play" and not has_cont) else ("right" if id in ["play", "start"] else id)
		var place: Array = SIGNS_IN[key]
		_set_sign(sg, p, place[0], place[1].x, place[1].y, place[2])
		stood[id] = place[0]
		_turned[id] = place[2]
	for id: String in _signs:
		(_signs[id].node as Node3D).visible = stood.has(id)
	_main = "continue" if has_cont else ("play" if stood.has("play") else "")
	_crypt.visible = true


## The title buttons as signs standing on the floor (Jesse, Dec 21 2026: "doors for
## everything"). Each stands just where its button is on the screen (the button, unseen, still
## takes the tap): its foot on the floor under the button's lower edge, facing the camera, as
## tall and wide as the button. The trapdoor opens in front of PLAY.
## (19zr, critics: "too much competing") only the way down is bright: PLAY and CONTINUE share
## the green; the small signs are plain dark oak, told apart by their words' colour (SMALL_INK).
## (19zt) each look is a sculpt (sheet "play"): the big green boards hung between two posts, or
## two oak boards on a stake, painted red for NEW RUN's second tap.
const SIGN_LOOKS := {"play": "main", "continue": "main", "quick": "side", "start": "side", "pass": "side", "plain": "side", "armed": "side_red"}
const SIGN_SIZE := {"main": Vector2(2.05, 0.78), "side": Vector2(0.7, 0.64), "side_red": Vector2(0.7, 0.64)}   # (as sculpted)
const SIGN_OWN := {"main": 0.5, "side": 0.72, "side_red": 0.72}   # (their own light: the front of the room is dark)
const SIGN_FACE := {"main": 0.08, "side": 0.1, "side_red": 0.1}   # (where the words stand, in front of the boards)
# (19zs, four critics on build 934: "QUICK is dull lilac on brown, CRYPT PASS dim yellow on
# brown": lighter boards, cream words on all, gold on the Pass)
const SMALL_INK := {"pass": Color(1.0, 0.88, 0.5)}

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
	if l.has_meta("fit"):   # (as wide as it may be, its words' width at font size, the narrowest it may be set)
		var f: Vector3 = l.get_meta("fit")
		l.pixel_size = minf(l.pixel_size, f.x / (f.y * f.z))
		l.scale.x = minf(1.0, f.x / (f.y * l.pixel_size))
	if l.has_meta("wrap_w"):
		l.width = float(l.get_meta("wrap_w")) / l.pixel_size


func _regrow() -> void:
	_grown_at = TextSize.scale
	for d in _door_signs:
		if is_instance_valid(d):
			_size_door_sign(d)
	var keep := []
	for e: Array in _grow_labels:
		if is_instance_valid(e[0]):
			_size_grown(e[0], e[1], e[2])
			keep.append(e)
	_grow_labels = keep


## The gold tags (UPGRADE, NEW LOOKS, DAILY READY) by the doors' and notice board's signs.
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
			# (19zo: the doors' tags hang under their signs; over them they ran into the trophies' names)
			l.position = Vector3(0, 0.3, 0.08) if id == "modes" and not walk_in else Vector3(0.14, -0.22, 0.1)
			_door_tags[id] = l
		l.text = text
		l.visible = text != ""


func _tag_label() -> Label3D:
	var l := Label3D.new()
	l.double_sided = false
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
	var board := MeshInstance3D.new()
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(board)
	var l := Label3D.new()
	l.double_sided = false
	l.font = _font
	l.font_size = 64
	l.modulate = SMALL_INK.get(id, Color(1.0, 0.97, 0.88))
	l.outline_modulate = Color(0.05, 0.03, 0.02)
	l.outline_size = 16
	l.shaded = false
	l.line_spacing = -14
	node.add_child(l)
	var sub := Label3D.new()
	sub.double_sided = false
	sub.font = _font
	sub.font_size = 48
	sub.modulate = Color(1.0, 0.92, 0.7)
	sub.outline_modulate = Color(0.05, 0.03, 0.02)
	sub.outline_size = 12
	sub.shaded = false
	node.add_child(sub)
	var tag := _tag_label()
	node.add_child(tag)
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
	return {"node": node, "board": board, "look": "", "label": l, "sub": sub, "tag": tag, "lean": [0.012, -0.02, 0.03, -0.025, 0.018][_signs.size() % 5],
			"foot": Vector3.ZERO, "size": Vector2.ZERO}


## A sign's look (SIGN_LOOKS key): NEW RUN turns plain oak beside CONTINUE, red when armed.
func _sign_look(sg: Dictionary, key: String) -> void:
	if not SIGN_LOOKS.has(key) or sg.look == key:
		return
	sg.look = key
	var part: String = SIGN_LOOKS[key]
	if not _sign_mats.has(part):
		_sign_mats[part] = _sheet("play", true, SIGN_OWN[part])
	var board: MeshInstance3D = sg.board
	var src := _loose(sg.node, "play", part, _sign_mats[part])
	board.mesh = src.mesh
	board.material_override = _sign_mats[part]
	src.free()
	sg.size = Vector2.ZERO   # (fitted again)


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
	_set_sign(sg, p, foot, w, h)
	return true


## Stands a sign of `w` by `h` metres at `foot`, with its words, turned by `turn`.
func _set_sign(sg: Dictionary, p: Dictionary, foot: Vector3, w: float, h: float, turn := 0.0) -> void:
	var node: Node3D = sg.node
	node.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, float(sg.lean)), foot + Vector3(0, h * 0.5 + h * 0.03, 0))
	sg.foot = foot
	if (sg.size as Vector2).distance_to(Vector2(w, h)) > 0.01:
		sg.size = Vector2(w, h)
		var made: Vector2 = SIGN_SIZE[SIGN_LOOKS[sg.look]]
		sg.board.scale = Vector3(w / made.x, h / made.y, 1.0)
		sg.board.position = Vector3(0, -h * 0.53, 0)
	var face: float = SIGN_FACE[SIGN_LOOKS[sg.look]]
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
	l.position = Vector3(0, h * 0.12 if sub != "" else 0.0, face)
	var sl: Label3D = sg.sub
	sl.text = sub
	sl.visible = sub != ""
	sl.pixel_size = minf(maxf(ps * 0.8, h * 0.36 / 74.0), (w * 0.84) / (30.0 * maxf(1.0, sub.length())))   # (19zg: was ps * 0.62, "Tap again" too small to read under a long main line; 19zl: 0.26 -> 0.36, still "tiny")
	sl.position = Vector3(0, -h * 0.27, face)
	var tg: Label3D = sg.tag
	# (19zu, "FLOOR 6 FREE tiny": a long one on two lines)
	var words: String = p.tag
	var two := words.length() > 10 and words.contains(" ")
	if two:
		var cut := words.rfind(" ", words.length() / 2 + 2)
		words = words.substr(0, cut) + "\n" + words.substr(cut + 1)
	tg.text = words
	tg.line_spacing = -12
	tg.visible = p.tag != ""
	# (centred over the top, never wider than the sign: "TRY FLOOR 6 FREE" hung past PASS)
	tg.pixel_size = minf(clampf(h * 0.0045, 0.0022, 0.0042) * TextSize.scale, (w * 1.12) / (34.0 * maxf(1.0, ceilf(str(p.tag).length() * (0.6 if two else 1.0)))))
	tg.position = Vector3(0, h * 0.5 + (0.12 if two else 0.075), 0.12)   # (19zs: clear of the oak cap; it "straddled the roof lip")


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
## The new trophy moment (Dec 22 2026): the shield waits bare until the eyes are on it, then the
## head flies in and slams onto it.
func bare_shield(k: String) -> void:
	var mi := _heads.get(k) as MeshInstance3D
	if mi != null:
		mi.visible = false


func hang_head(k: String) -> void:
	var mi := _heads.get(k) as MeshInstance3D
	if mi == null or mi.visible:
		return
	var at := mi.position
	var size := mi.scale
	mi.position = at + Vector3(0, 0.12, 1.0)
	mi.scale = size * 1.35
	mi.visible = true
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "position", at, HANG_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "scale", size, HANG_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		poke_plaque(k)
		var p: Node3D = _plaques.get(k)
		if p != null:
			_hang_burst(p))

const HANG_TIME := 0.24


## Gold sparks and a puff of dust off the wall, once.
func _hang_burst(p: Node3D) -> void:
	for dust in [true, false]:
		var c := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.2, 0.2) if dust else Vector2(0.07, 0.07)
		var m := U.unlit(Color.WHITE, U.glint()).duplicate() as StandardMaterial3D
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if dust else BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		c.mesh = q
		c.one_shot = true
		c.explosiveness = 0.95
		c.amount = 14 if dust else 34
		c.lifetime = 0.8 if dust else 1.1
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = 0.22
		c.direction = Vector3(0, 0.4, 1)
		c.spread = 85.0
		c.initial_velocity_min = 0.5 if dust else 1.2
		c.initial_velocity_max = 1.1 if dust else 2.8
		c.gravity = Vector3(0, -0.4, 0) if dust else Vector3(0, -3.0, 0)
		c.color = Color(0.62, 0.52, 0.42, 0.35) if dust else Color(1.0, 0.82, 0.36)
		c.position = Vector3(0, 0, 0.12)
		p.add_child(c)
		c.emitting = true
		c.get_tree().create_timer(2.5).timeout.connect(c.queue_free)


func poke_plaque(k: String) -> void:
	var p: Node3D = _plaques.get(k)
	if p == null:
		return
	var tw := p.create_tween()
	var size := Vector3.ONE * float(p.get_meta("size", 1.0))
	tw.tween_property(p, "scale", size * 1.22, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", size, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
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
	# (right up at it the glow filled the wall: a flat yellow board behind the shield)
	var most := 0.95 if looking == "" else 0.28
	gt.tween_property(m, "albedo_color:a", most, 0.12)
	for i in 3:
		gt.tween_property(m, "albedo_color:a", most * 0.58, 0.45).set_trans(Tween.TRANS_SINE)
		gt.tween_property(m, "albedo_color:a", most, 0.45).set_trans(Tween.TRANS_SINE)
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
	var hw := _hole_size.x * 0.5
	# (19zt: the steps come up from the left to the right)
	out.append(to_global(c + Vector3(-hw * 0.7, -1.1, 0)))
	out.append(to_global(c + Vector3(hw * 0.55, 0, 0)))
	return out


# what a hero walking in the room finds (TavernWalk), in the room's own space

func is_main(id: String) -> bool:
	return id == _main


func sign_turn(id: String) -> float:
	return float(_turned.get(id, 0.0))


## Those who stand or sit in the way.
func people() -> Array:
	var out := []
	for g: Dictionary in _guests:
		if is_instance_valid(g.node) and (g.node as Node3D).visible:
			out.append((g.node as Node3D).position)
	return out


func guest_places() -> Array:
	var out := []
	for g: Dictionary in _guests:
		if is_instance_valid(g.node):
			out.append([g.id, (g.node as Node3D).position])
	return out


func plaque_place(k: String) -> Vector3:
	return (_plaques[k] as Node3D).position if _plaques.has(k) else Vector3.INF


func feat_places() -> Dictionary:
	var out := {}
	for id: String in _feats:
		out[id] = (_feats[id] as Node3D).position + Vector3(0, 0.18, 0.1)
	return out


## The floor under a tap, inside the room, or Vector3.INF.
func floor_under(cam: Camera3D, p: Vector2) -> Vector3:
	var hit := _floor_hit(cam, p)
	if hit == Vector3.INF:
		return hit
	var f := to_local(hit)
	return f if absf(f.x) < HALF_W and f.z > BACK and f.z < FRONT_IN else Vector3.INF


# ---------------------------------------------------------------- the Book of Forms (build 960)

## The great book on its bone stand (tools/blender/code_sculpt/lantern/book.py), open at the front
## of the room on the left: a page for each Final Form (form_book.gd). It is put on the free floor
## of this screen (place_book), its pages glow and gold motes rise from them.
const BOOK_WIDE := 0.98   # (as sculpted: the desk's width, and how high its back edge stands)
const BOOK_HIGH := 1.30
const BOOK_NEAR := 0.46   # (how far its front claws reach)
var _book: Node3D
var _has_book := false
var _book_glow: StandardMaterial3D
var _book_tag: Label3D
var _book_k := 1.0
var _book_name := Rect2()


func _make_book(found: int, news: bool) -> void:
	_book = Node3D.new()
	_book.name = "Book"
	add_child(_book)
	_loose(_book, "book", "BStand", _sheet("book", true, 0.42))
	_loose(_book, "book", "BBook", _sheet("book", true, 0.85))
	_book_glow = _glow_mat(Color(1.0, 0.72, 0.3, 0.5))
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.3, 1.7)
	halo.mesh = q
	halo.material_override = _book_glow
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0, 1.12, -0.34)
	_book.add_child(halo)
	var motes := CPUParticles3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(0.05, 0.05)
	var mm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.vertex_color_use_as_albedo = true
	mq.material = mm
	motes.mesh = mq
	motes.amount = 14
	motes.lifetime = 2.6
	motes.preprocess = 2.6
	motes.local_coords = true
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(0.32, 0.04, 0.16)
	motes.direction = Vector3.UP
	motes.spread = 14.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.12
	motes.initial_velocity_max = 0.34
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.86, 0.5, 1.0))
	g.set_color(1, Color(1.0, 0.6, 0.2, 0.0))
	motes.color_ramp = g
	motes.position = Vector3(0, 1.14, 0)
	_book.add_child(motes)
	# its plank, hung on the post under the desk: FORMS, and how many are found
	var plank := MeshInstance3D.new()
	var board := _loose(_book, "play", "side", _sheet("play", true, SIGN_OWN["side"]))
	plank.mesh = board.mesh
	plank.material_override = board.material_override
	plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.free()
	plank.scale = Vector3(0.80 / 0.7, 0.44 / 0.64, 0.8)
	plank.position = Vector3(0, 0.30, 0.36)
	_book.add_child(plank)
	var l := _book_words(64, 0.0036, Vector3(0, 0.52, 0.46), Color(1.0, 0.97, 0.88))
	l.text = "FORMS"
	_book_tag = _tag_label()
	_book_tag.text = "NEW PAGE!"
	_book_tag.position = Vector3(0, BOOK_HIGH + 0.18, 0)
	_book.add_child(_book_tag)
	set_book(found, news)
	_book.visible = false   # (until it is placed)


## Build 983: one thing in the room wears a tag (hud.gd _trim_title_badges): "book", "relic" or none
## of these two (the lantern's comes with set_hard).
var loud := ""

func set_loud(id: String) -> void:
	if id == loud:
		return
	loud = id
	if _book != null:
		_book_tag.visible = id == "book"
	if _relic != null:
		_relic_tag.visible = id == "relic"


func _book_words(px: int, size: float, at: Vector3, col: Color, under: Node3D = null) -> Label3D:
	var l := Label3D.new()
	l.double_sided = false
	l.font = _font
	l.font_size = px
	l.pixel_size = size
	l.modulate = col
	l.outline_modulate = Color(0.05, 0.03, 0.02)
	l.outline_size = 16
	l.shaded = false
	l.position = at
	(under if under else _book).add_child(l)
	return l


func set_book(_found: int, news: bool) -> void:
	if _book == null:
		return
	_book_tag.visible = news and loud == "book"


## Stands the book on free floor at the lower left: `hero_name` is where the hero's name is
## written. Beside the words where the screen has the room; on a phone over them, right under the
## resting hero.
func place_book(cam: Camera3D, hero_name: Rect2) -> void:
	if _book == null:
		return
	_book.visible = hero_name.has_area()
	if not _book.visible:
		return
	var vw := get_viewport().get_visible_rect().size.x
	var words := vw * 0.5 - 225.0   # (the longest name's and NEXT line's left end)
	for t: Array in [[hero_name.end.y + 92.0, words - 40.0, 1.0], [hero_name.end.y + 6.0, words, 0.95], [hero_name.position.y - 2.0, words + 20.0, 0.82], [hero_name.position.y - 42.0, vw, 0.74]]:
		var k: float = t[2]
		var y: float = t[0]
		var x := vw * 0.12
		var at := Vector3.INF
		var half := 0.0
		for i in 3:   # (the nearer the wider: a few rounds settle it)
			at = floor_under(cam, Vector2(x, y))
			if at == Vector3.INF:
				break
			var g := to_global(at)
			half = cam.unproject_position(g + cam.global_transform.basis.x).distance_to(cam.unproject_position(g)) * BOOK_WIDE * 0.5 * k
			x = maxf(half * 1.04 + 4.0, vw * 0.12)
		if at == Vector3.INF or x + half > float(t[1]):
			continue
		_book_k = k
		_book.scale = Vector3.ONE * k
		_book.position = at - Vector3(0, 0, BOOK_NEAR * k)
		# (turned to the eye, half way: it stands at the screen's edge)
		var eye := to_local(cam.global_position) - _book.position
		_book.rotation.y = atan2(eye.x, eye.z) * 0.6
		return
	_book.visible = false


## Whether `pos` on the screen is on the book, its stand or its plank.
func book_at(cam: Camera3D, pos: Vector2) -> bool:
	if _book == null or not _book.visible or cam.is_position_behind(_book.global_position):
		return false
	var a := cam.unproject_position(_book.to_global(Vector3(0, 0, BOOK_NEAR)))
	var b := cam.unproject_position(_book.to_global(Vector3(0, BOOK_HIGH, -0.2)))
	var half := maxf(cam.unproject_position(_book.global_position + cam.global_transform.basis.x * BOOK_WIDE * 0.5 * _book_k).distance_to(cam.unproject_position(_book.global_position)), 24.0)
	return Rect2(minf(a.x, b.x) - half, b.y, absf(a.x - b.x) + half * 2.0, a.y - b.y).grow(5.0).has_point(pos)


# ---------------------------------------------------------------- the relics' stand (build 962)

## A bone stand with a cushion at the front of the room on the right, across from the book: the
## relic the hero carries lies on it (relics.gd). A tap opens the relic screen.
const RELIC_WIDE := 0.92
const RELIC_HIGH := 1.75
const RELIC_NEAR := 0.44
const RELIC_TOP := 0.94     # (the cushion's top)
var _relic: Node3D
var _relic_on: Node3D       # what lies on the cushion
var _relic_id := ""
var _relic_mat: StandardMaterial3D
var _relic_glow: StandardMaterial3D
var _relic_tag: Label3D
var _relic_k := 1.0


func _make_relic(cfg: ConfigFile) -> void:
	_relic = Node3D.new()
	_relic.name = "RelicStand"
	add_child(_relic)
	# (the front of the room is dark: like the book, they carry a light of their own)
	_relic_mat = RelicFight.relic_skin().duplicate() as StandardMaterial3D
	_relic_mat.emission_texture = _relic_mat.albedo_texture
	_relic_mat.emission_energy_multiplier = 0.62
	RelicFight.part("RStand", 1.25, _relic).material_override = _relic_mat
	_relic_glow = _glow_mat(Color(1.0, 0.72, 0.3, 0.5))
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.1, 2.0)
	halo.mesh = q
	halo.material_override = _relic_glow
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0, RELIC_TOP + 0.36, -0.42)
	_relic.add_child(halo)
	var plank := MeshInstance3D.new()
	var board := _loose(_relic, "play", "side", _sheet("play", true, SIGN_OWN["side"]))
	plank.mesh = board.mesh
	plank.material_override = board.material_override
	plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.free()
	plank.scale = Vector3(0.84 / 0.7, 0.44 / 0.64, 0.8)
	plank.position = Vector3(0, 0.16, 0.40)
	_relic.add_child(plank)
	var l := _book_words(64, 0.0036, Vector3(0, 0.38, 0.50), Color(1.0, 0.97, 0.88), _relic)
	l.text = "RELICS"
	_relic_tag = _tag_label()
	_relic_tag.text = "NEW!"
	_relic_tag.position = Vector3(0, RELIC_HIGH + 0.12, 0)
	_relic.add_child(_relic_tag)
	set_relic(cfg)
	_relic.visible = false   # (until it is placed)


## The carried relic on the cushion, how many are won, and NEW! until the screen was opened.
func set_relic(cfg: ConfigFile) -> void:
	if _relic == null:
		return
	_relic_tag.visible = Relics.has_news(cfg) and loud == "relic"
	var id := Relics.worn(cfg)
	if id == _relic_id:
		return
	_relic_id = id
	if is_instance_valid(_relic_on):
		_relic_on.queue_free()
	_relic_on = Node3D.new()
	_relic_on.position.y = RELIC_TOP
	_relic.add_child(_relic_on)
	if id == "":
		return
	var f := RelicFight.figure(id, _relic_on)
	f.scale = Vector3.ONE * 0.8
	f.rotation.y = -0.35
	for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _relic_mat
	var col: Color = Relics.def(id).col
	_relic_glow.albedo_color = Color(col.r, col.g, col.b, 0.45)


## Stands it on free floor at the lower right, as place_book does on the left.
func place_relic(cam: Camera3D, hero_name: Rect2) -> void:
	if _relic == null:
		return
	_relic.visible = hero_name.has_area()
	if not _relic.visible:
		return
	var vw := get_viewport().get_visible_rect().size.x
	var words := vw * 0.5 + 225.0
	for t: Array in [[hero_name.end.y + 92.0, words + 40.0, 1.0], [hero_name.end.y + 6.0, words, 0.95], [hero_name.position.y - 2.0, words - 20.0, 0.82], [hero_name.position.y - 42.0, 0.0, 0.74]]:
		var k: float = t[2]
		var y: float = t[0]
		var x := vw * 0.88
		var at := Vector3.INF
		var half := 0.0
		for i in 3:
			at = floor_under(cam, Vector2(x, y))
			if at == Vector3.INF:
				break
			var g := to_global(at)
			half = cam.unproject_position(g + cam.global_transform.basis.x).distance_to(cam.unproject_position(g)) * RELIC_WIDE * 0.5 * k
			x = minf(vw - half * 1.04 - 4.0, vw * 0.88)
		if at == Vector3.INF or x - half < float(t[1]):
			continue
		_relic_k = k
		_relic.scale = Vector3.ONE * k
		_relic.position = at - Vector3(0, 0, RELIC_NEAR * k)
		var eye := to_local(cam.global_position) - _relic.position
		_relic.rotation.y = atan2(eye.x, eye.z) * 0.6
		return
	_relic.visible = false


## Whether `pos` on the screen is on the stand, its plank or what lies on it.
func relic_at(cam: Camera3D, pos: Vector2) -> bool:
	if _relic == null or not _relic.visible or cam.is_position_behind(_relic.global_position):
		return false
	var a := cam.unproject_position(_relic.to_global(Vector3(0, 0, RELIC_NEAR)))
	var b := cam.unproject_position(_relic.to_global(Vector3(0, RELIC_HIGH, -0.2)))
	var half := maxf(cam.unproject_position(_relic.global_position + cam.global_transform.basis.x * RELIC_WIDE * 0.5 * _relic_k).distance_to(cam.unproject_position(_relic.global_position)), 24.0)
	return Rect2(minf(a.x, b.x) - half, b.y, absf(a.x - b.x) + half * 2.0, a.y - b.y).grow(5.0).has_point(pos)


## Dec 26 2026 (Jesse: "Why are forms and relics in the walkaround mode"): both stood only in the
## still picture, and nothing else opens their screens. In the room walked in they stand one each
## side of the way in, turned to whoever comes through the door.
const BOOK_IN := Vector3(-1.64, 0, 1.75)
const RELIC_IN := Vector3(1.5, 0, 1.65)
const STAND_K := 0.86   # (seen from two steps away, not across the room)

func _stand_in() -> void:
	for s: Array in [[_book, BOOK_IN], [_relic, RELIC_IN]]:
		var n: Node3D = s[0]
		if n == null:
			continue
		var to: Vector3 = Vector3(0, 0, 4.0) - (s[1] as Vector3)
		n.position = s[1]
		n.scale = Vector3.ONE * STAND_K
		n.rotation.y = atan2(to.x, to.z) * 0.85
		n.visible = true


## The two of them, for whoever walks round them: [x, z, half width, half depth].
func stands() -> Array:
	var out := []
	if walk_in and _book != null:
		out.append([BOOK_IN.x, BOOK_IN.z, 0.44, 0.4])
	if walk_in and _relic != null:
		out.append([RELIC_IN.x, RELIC_IN.z, 0.4, 0.4])
	return out


func has_book() -> bool:
	return _book != null


func has_relic() -> bool:
	return _relic != null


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
