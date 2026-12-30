class_name Room
extends Node3D
## Builds one crypt room from a text layout (see layouts.gd) and answers the
## "can I stand here?" questions for movement and bolts. Collision is simple circles and
## a rectangle, which is fast and predictable on phones.
##
## The far end of the room (with the exit door) is towards -Z.

const CryptColumnArt := preload("res://scripts/crypt_column.gd")
const CELL := 4.0 / 3.0
## The size of the room now in play. Dec 24 2026 (review of 968, fix 1 "longer rooms, fewer
## stops"): every room was 9 x 15 cells and these were constants. Rooms come in three sizes
## now (long_floor.gd): the usual one, a wide court (11 cells across) and a long hall (26
## cells deep, a gate across its middle), so the size is set from the layout as a room is built.
static var cols := Layouts.COLUMNS
static var rows := Layouts.ROWS
static var HALF_W := Layouts.COLUMNS * CELL * 0.5   # 6 (a wide court 7.3)
static var HALF_L := Layouts.ROWS * CELL * 0.5      # 10 (a long hall 17.3)
## The long hall's two parts: the middle (z) of each, the near one (where the hero comes in)
## first, and the one the fight is in. A usual room is one part with its middle at 0.
static var zones: Array[float] = [0.0]
static var zone := 0
## How far up the room anyone can go: the far wall, or a long hall's gate while it is shut.
static var far_z := -Layouts.ROWS * CELL * 0.5
const LEDGE_DEPTH := 4.5   # v336: the near ledge, deep enough to fill the bottom of the screen
## Version 358: the near wall is a low parapet this tall and deep; the place goes on past it.
const PARAPET_H := 0.5
const PARAPET_D := 0.7
const WALL_H := 2.6
const DOOR_HALF := 1.2

static var current: Room

var obstacles: Array = []   # [{pos: Vector3, r: float}]
## Version 507 (review of 499, fix 8, "room shapes"): open pits and chasms, as rectangles on
## the floor (x, z): nothing walks into them, shots fly over them. Each pit cell also stands in
## `obstacles` as a circle marked "pit", so the dangers and props laid later keep off it.
var pits: Array[Rect2] = []
var crossings: Array[Rect2] = []   # the bridges over them, the same way (the Trap Hall keeps off both)
var spawns: Array = []      # [{kind: String, pos: Vector3}]
var far_spawns: Array = []  # (a long hall) the ones past the gate, sent when it opens
## v631: the Foundry's conveyor belts in this room (PlacePlans.build_belt), each {z, dir, w}.
var belts: Array = []
## v632: the arcade along the bottom edge (NearDress), hidden while the title's camera stands in it.
var near_frame: Node3D
## Round-6 fix 5: the room's still pieces, drawn together (RoomBatch).
var batch: RoomBatch
var door_open := false
## The room's mood (room_mood.gd): "plain", "shaft", "circle", "treasure", "champion",
## "approach" or "boss". `torch_k` dims the torches (the boss approach burns them low).
var mood := "plain"
var torch_k := 1.0

var _portcullis: Node3D
var _exit_light: OmniLight3D
var _torch_lights: Array[OmniLight3D] = []
var _exit_glow: MeshInstance3D


## The size of a room drawn as `layout`, set before it is built.
static func set_size(layout: Array) -> void:
	rows = maxi(layout.size(), Layouts.ROWS)
	cols = maxi((layout[0] as String).length() if not layout.is_empty() else 0, Layouts.COLUMNS)
	HALF_W = cols * CELL * 0.5
	HALF_L = rows * CELL * 0.5
	far_z = -HALF_L
	zone = 0
	zones.assign([0.0] if rows == Layouts.ROWS else [HALF_L * 0.5, -HALF_L * 0.5])


## Whether this is a long hall (two parts with a gate between them).
static func is_hall() -> bool:
	return zones.size() > 1


## The middle (z) of the part of the room the fight is in: 0 in a usual room.
static func mid_z() -> float:
	return zones[zone]


## Places along the room (z, measured from the middle of a usual room), once for each part.
static func along(zs: Array) -> Array:
	if zones.size() == 1:
		return zs
	var out := []
	for mid in zones:
		for z: float in zs:
			out.append(mid + z)
	return out


## The middle of the part of the room `z` lies in.
static func near_mid(z: float) -> float:
	return zones[1] if zones.size() > 1 and z < 0.0 else zones[0]


## How much further from the middle the near wall stands than in a usual room.
static func near_dz() -> float:
	return HALF_L - Layouts.ROWS * CELL * 0.5


static func build(parent: Node, layout: Array, label: String) -> Room:
	set_size(layout)
	layout = BossArena.begin(layout)   # (build 987: a boss's own room is its arena)
	if current and is_instance_valid(current):
		current.queue_free()
	var room := Room.new()
	room.name = "Room %s" % label
	parent.add_child(room)
	current = room
	var t := Time.get_ticks_usec()
	room._build_shell()
	CharacterVisual.foe_rim_place(_rim_place())   # (766 review fix 1)
	t = _lap("shell", t)
	room._read_layout(layout)
	t = _lap("layout", t)
	Props.dress(room, layout)
	t = _lap("props", t)
	NearDress.dress(room, layout)   # (v632: the near half's own things and light, and the frame along the bottom edge)
	t = _lap("near", t)
	room._apply_low(not Game._high_graphics)
	FloorShade.apply(room)   # (v681: the room's real shadows on Medium and Low)
	t = _lap("shade", t)
	room.batch = RoomBatch.build(room)   # (round-6 fix 5: the still pieces in a few draws)
	_lap("batch", t)
	return room


## Dec 19 2026 (80-critic review, fix 2 "cheap phone proof": "the room is built in one frame",
## about 0.3-0.5 s on a computer, so seconds on a cheap phone, with the screen frozen and the
## graphics chip handed every new mesh at once): the same build, one part a frame, for room
## changes under the black screen or the door's light (Game._go_to_room and _descend).
static func build_staged(parent: Node, layout: Array, label: String) -> Room:
	set_size(layout)
	layout = BossArena.begin(layout)
	var tree := parent.get_tree()
	if current and is_instance_valid(current):
		current.queue_free()
	var room := Room.new()
	room.name = "Room %s" % label
	parent.add_child(room)
	current = room
	build_ms = {}
	var t := Time.get_ticks_usec()
	room._build_shell()
	CharacterVisual.foe_rim_place(_rim_place())
	_lap("shell", t)
	await tree.process_frame
	if not _still(room):
		return room
	t = Time.get_ticks_usec()
	room._read_layout(layout)
	_lap("layout", t)
	await tree.process_frame
	if not _still(room):
		return room
	t = Time.get_ticks_usec()
	Props.dress(room, layout)
	_lap("props", t)
	await tree.process_frame
	if not _still(room):
		return room
	t = Time.get_ticks_usec()
	NearDress.dress(room, layout)
	room._apply_low(not Game._high_graphics)
	FloorShade.apply(room)
	_lap("near", t)
	await tree.process_frame
	if not _still(room):
		return room
	t = Time.get_ticks_usec()
	room.batch = RoomBatch.build(room)
	_lap("batch", t)
	return room


## Whose rim light the skeletons wear: the place's (the feast hall is timber, as Frostfall's).
static func _rim_place() -> String:
	return "Frostfall Hall" if FeastHall.active else "Glowcap Grotto" if HuntHall.active else str(Floors.THEMES[Floors.index(Game.floor_num)].get("name", ""))


## The room being built in parts is still the one wanted (not dropped by a quit to the title).
static func _still(room: Room) -> bool:
	return is_instance_valid(room) and current == room and not room.is_queued_for_deletion()


## Dec 19 2026 (80-critic review, fix 2 "cheap phone proof": "the whole room is built in one
## frame and nobody knows how long that takes on the Nokia"): each part of the last room's
## build, in ms, for the run report (Game: "Room build" line) and the lab.
static var build_ms := {}

static func _lap(part: String, from: int) -> int:
	var now := Time.get_ticks_usec()
	build_ms[part] = (now - from) / 1000.0
	return now


## "shell 40, props 180, near 30, batch 55, rest 90 = 395 ms" (each part its own frame but the
## rest, Game._note_build).
static func build_text(parts: Dictionary) -> String:
	var bits := []
	var total := 0.0
	for k in ["shell", "layout", "props", "near", "shade", "batch", "rest"]:
		if parts.has(k):
			bits.append("%s %d" % [k, roundi(float(parts[k]))])
			total += float(parts[k])
	return "%s = %d ms" % [", ".join(bits), roundi(total)]


## The layout cell (column, row) a point stands in: the reverse of cell_to_world.
static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / CELL + (cols - 1) * 0.5), roundi(p.z / CELL + (rows - 1) * 0.5))


static func cell_to_world(col: int, row: int) -> Vector3:
	return Vector3((col - (cols - 1) * 0.5) * CELL, 0.0, (row - (rows - 1) * 0.5) * CELL)


## Version 501 (review of 499, fix 2, "hero never lost, part 2"): the near parapet sinks
## into the floor while the hero stands close to it. On a wide screen the camera sees the
## hero over it at a low angle, and its top cut the hero off at the knees.
var _parapet: Node3D
var _parapet_rim: Node3D
var _sink := 0.0
const SINK_MAX := 0.36

func _process(delta: float) -> void:
	if near_frame != null:
		near_frame.visible = Game._lobby < 0.05
	# Version 638 (12-critic review of 633: "on tall phones there is a dead black band between
	# the logo and the room; the set looks like a box floating in empty space"): on the title
	# the place's stone rises on above the far wall, up behind the logo.
	if Game._lobby > 0.05 and current == self and _lobby_back == null:
		_lobby_back = _make_lobby_back()
	if _lobby_back != null:
		_lobby_back.visible = Game._lobby > 0.05
	if _parapet == null or current != self:
		return
	if not belts.is_empty() and Game.state == Game.State.PLAYING:
		PlacePlans.carry(self, belts, delta)   # (v631: the belts carry whoever stands on them)
	var h := Game.hero
	var want := 0.0
	if h != null and is_instance_valid(h) and not h.dead and Game.state == Game.State.PLAYING:
		want = clampf((h.global_position.z - (HALF_L - 2.2)) / 1.4, 0.0, 1.0) * SINK_MAX
	if absf(want - _sink) < 0.001:
		return
	_sink = move_toward(_sink, want, delta * 1.5)
	_parapet.position.y = PARAPET_H / 2 - _sink
	_parapet_rim.position.y = PARAPET_H + 0.035 - _sink


var _lobby_back: Node3D

func _make_lobby_back() -> Node3D:
	var look := Floors.current()
	var n := Node3D.new()
	n.name = "LobbyBack"
	add_child(n)
	var stone := _wall_material(look, U.mat((look.wall as Color).darkened(0.2), 0.95))
	var trim := U.mat(look.trim, 0.85)
	var w := HALF_W * 2.0 + 24.0
	var b := U.box(n, Vector3(w, LOBBY_BACK_H, 1.0), stone, Vector3(0, WALL_H - 0.3 + LOBBY_BACK_H * 0.5, -HALF_L - 1.6))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a ledge of the place's trim where it stands back from the wall, and a second higher up
	for y: float in [WALL_H + 0.35, WALL_H + 3.4]:
		var r := U.box(n, Vector3(w, 0.18, 0.5), trim, Vector3(0, y, -HALF_L - 0.95))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

const LOBBY_BACK_H := 9.0


## Hard-pass fix 1b: the room's tall pieces (walls, pillars, props: anything a body could
## stand behind) as boxes, for Hero to tell whether something may hide the hero. Measured
## again every TALL_EVERY ms (doors open, shelves fall, walls close a hall).
const TALL_EVERY := 1500
var _tall: Array[AABB] = []
var _tall_ms := -100000

func tall_boxes() -> Array[AABB]:
	var now := Time.get_ticks_msec()
	if now - _tall_ms < TALL_EVERY:
		return _tall
	_tall_ms = now
	_tall.clear()
	var floor_y := global_position.y + 0.45
	for c in get_children():
		if c is Actor or c is RoomBatch or not (c is Node3D) or not (c as Node3D).visible:
			continue
		var list: Array[Node] = c.find_children("*", "GeometryInstance3D", true, false)
		list.append(c)
		for g in list:
			var gi := g as GeometryInstance3D
			# (a piece drawn in a RoomBatch sits on no layer but still stands there)
			if gi == null or not (gi.layers & 1 or gi.has_meta("batched")) or not gi.is_visible_in_tree():
				continue
			var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh if gi is MultiMeshInstance3D else null
			if mm != null and mm.mesh != null and mm.visible_instance_count != 0 and mm.instance_count <= 96:
				# (each piece of a scattered set on its own: the set's box spans half the room)
				var n := mm.instance_count if mm.visible_instance_count < 0 else mini(mm.visible_instance_count, mm.instance_count)
				for k in n:
					var pb := gi.global_transform * mm.get_instance_transform(k) * mm.mesh.get_aabb()
					if pb.end.y >= floor_y:
						_tall.append(pb)
				continue
			var mi := gi as MeshInstance3D
			if mm == null and (mi == null or mi.mesh == null or mi.mesh is QuadMesh or mi.mesh is PlaneMesh):
				continue   # (flat cards: glows, marks, shadows)
			var box := gi.global_transform * gi.get_aabb()
			# (a layer over the whole room's walls holds the hero in its box wherever they stand)
			if box.end.y >= floor_y and (box.size.x < 8.0 or box.size.z < 8.0):
				_tall.append(box)
	return _tall


func player_start() -> Vector3:
	# A little up from the near wall, so the camera can keep the hero above the thumb.
	return Vector3(0, 0, HALF_L - 4.5)   # (v216: further in, so the hero is not under DASH)


# ---------------------------------------------------------------- building

func _build_shell() -> void:
	var look := Floors.current()
	var wall := _wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(look.trim, 0.85)
	var dark := U.mat(Color(0.02, 0.02, 0.04), 1.0)

	# Floor: textured flagstones, plus a dark surround so the room edges read clearly.
	# (a long hall: a floor for each of its parts, so each has the place's pattern in its middle)
	var fl := HALF_L / zones.size()
	for mid in zones:
		var fm := _floor_material(look)
		(fm as ShaderMaterial).set_shader_parameter("half_size", Vector2(HALF_W, fl))
		var f := U.floor_quad(self, Vector2(HALF_W * 2, fl * 2), fm, Vector3(0, 0, mid))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not LanternDress.on():   # (a rooftop: past its walls the city shows far below)
		U.floor_quad(self, Vector2(70, 90), dark, Vector3(0, -0.05, 0))

	var t := 1.0
	U.box(self, Vector3(t, WALL_H, HALF_L * 2 + t * 2), wall, Vector3(-HALF_W - t / 2, WALL_H / 2, 0))
	U.box(self, Vector3(t, WALL_H, HALF_L * 2 + t * 2), wall, Vector3(HALF_W + t / 2, WALL_H / 2, 0))
	# The near wall is only a low ledge so it never hides the hero from the camera. It is
	# laid with darker stone than the floor, so the bottom of the screen reads as the top
	# of a wall instead of a flat coloured bar.
	# Version 336 (visual review fix 1): the ledge runs 4.5 m deep toward the camera, so the
	# bottom of the phone shows the top of a thick stone wall instead of a black strip.
	# Version 358 (review of 357, fix 1): that ledge still read as a flat dark bar across the
	# bottom quarter of the phone. Now it is a low parapet, and past it the place carries on
	# (its own floor, a little darker, with its own things lying about: Props.dress_gallery),
	# so the bottom of the screen shows more of the place instead of a strip with no fight.
	_parapet = U.box(self, Vector3(HALF_W * 2 + t * 2, PARAPET_H, PARAPET_D), _wall_material(look, _ledge_material(look)), Vector3(0, PARAPET_H / 2, HALF_L + PARAPET_D / 2))
	# A slim rim of the place's trim along its inner edge (all of the top in trim read as a
	# loud coloured bar).
	_parapet_rim = U.box(self, Vector3(HALF_W * 2 + t * 2, 0.07, 0.14), trim, Vector3(0, PARAPET_H + 0.035, HALF_L + 0.07))
	var gal := Vector2(HALF_W * 2 + t * 2, LEDGE_DEPTH)
	var gz := HALF_L + PARAPET_D + gal.y / 2 - 0.05
	U.floor_quad(self, gal, _gallery_material(look, gz), Vector3(0, 0, gz))
	var side := HALF_W - DOOR_HALF
	U.box(self, Vector3(side, WALL_H, t), wall, Vector3(-DOOR_HALF - side / 2, WALL_H / 2, -HALF_L - t / 2))
	U.box(self, Vector3(side, WALL_H, t), wall, Vector3(DOOR_HALF + side / 2, WALL_H / 2, -HALF_L - t / 2))
	U.box(self, Vector3(1.2, 0.16, HALF_L * 2 + 2), trim, Vector3(-HALF_W - 0.5, WALL_H + 0.08, 0))
	U.box(self, Vector3(1.2, 0.16, HALF_L * 2 + 2), trim, Vector3(HALF_W + 0.5, WALL_H + 0.08, 0))
	_build_wall_trims(trim)
	if LanternDress.on():
		LanternDress.surround(self)

	_build_door(trim, dark)

	for z in along([-6.0, 0.0, 6.0]):
		_add_torch(Vector3(-HALF_W + 0.05, 1.7, z), 1.0)
		_add_torch(Vector3(HALF_W - 0.05, 1.7, z), -1.0)
	apply_graphics(Game._high_graphics)


static var _floor_shaders := {}

## Each crypt's floor is its own kind of place, drawn by one shader built a little
## differently for each ("floor_style" in Floors.THEMES, version 134):
## 0. Worn flagstones (the Drowned Vault, and the near ledge everywhere): uneven slabs in
##    staggered rows, grime in patches and along the walls, cracked and chipped slabs, now
##    and then an iron drain grate. A floor with "water" has shallow water in the low places
##    and the gaps, rippling and lit from below.
## 1. The Bone Crypt (version 277) is an old crypt: dark slate flagstones in courses, two
##    rows of carved grave slabs down the sides and, in the middle, the Bone Chain: a ring of
##    links made of bone round the Skeleton King's crowned skull, candlelight in its eyes.
## 2. The Frozen Ossuary is thick dark ice in big plates with pale cracks between them,
##    frost drifting in from the walls, and old bones frozen deep inside, which slide as the
##    camera moves because they lie under the surface.
## 3. The Ember Catacomb stands on basalt: the tops of six-sided columns of black rock, each
##    at its own height, with fire glowing in the joints ("seams") where the rock is hot.
## 4. The Glowcap Grotto has no laid floor: dark earth under moss, with darker hollows, and
##    glowing fungus threads running through the ground with light pulsing along them, and
##    glowing caps in the moss ("spores").
## 5. The Blood Moon crypt (the event, events.gd): black marble diamonds with gold inlay,
##    veins of blood light throbbing with a heartbeat and the blood moon in the middle.
## 6. Frostfall Hall (the winter event): dark timber planks instead of stone, snow drifted
##    in along the walls and a crimson runner with gold trim down the middle.
## 7. The Sandfall Tomb (floor 5): sandstone blocks carved with signs, a processional way
##    between turquoise borders, a winged sun inlaid in the middle and rippled sand dunes.
## 8. The Amethyst Mine (floor 7): bare rock slabs, gravel and dust, glowing amethyst veins
##    and glints, and mine-cart tracks on timber sleepers with a spur curving to the side.
## 9. The Whispering Library (floor 8): herringbone parquet, two worn rugs and a brass circle
##    of glowing letters set into the middle of the floor.
## 10. The Clockwork Foundry (floor 9): riveted iron plates, some with a diamond tread, rust
##    and oil, long grates with the furnaces glowing under them, and a great brass gear in
##    the middle turning two smaller ones.
## 11. The Starfall Abyss (floor 10): moonstone plates drifted apart over a starry void that
##    shows in every gap (and where plates by the walls have fallen away), and a star gate in
##    the middle: a window onto a turning spiral of stars under a silver seal.
## 12. The Sundial Court (the Daily Crypt, version 396): one great sundial of honey limestone
##    laid in rings, a brass sun in the middle, a dark ring of twelve brass hour marks and a
##    brass hand that points at the hour; the day's weather lies on the stone.
## 13. The Furnace Catacomb (floor 12, version 396; red-hot since 409): black glass in big three-sided plates,
##    blue fire in the joints and a round iron furnace grate in the middle.
## 14. The Lantern Rooftops (the New Year event): a terrace of blue slate with a gold key
##    border, a dragon of bone inlaid round a glowing pearl, and glazed half-round roof tiles
##    in jade from the terrace's edge to the walls.
## Every style is darker by the walls, takes warm pools of light under the wall torches and
## a little in the middle, and deeper endless loops add blood. Everything is worked out from
## where the point is in the room, so there is no tiling pattern to spot.
static func _floor_material(look: Dictionary, style := -1) -> Material:
	if style < 0:
		style = int(look.get("floor_style", 0))
	if not _floor_shaders.has(style):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\n#define STYLE %d\n" % style + FLOOR_CODE
		_floor_shaders[style] = sh
	var sm := ShaderMaterial.new()
	sm.shader = _floor_shaders[style]
	sm.set_shader_parameter("grain", U.noise_tex(0.045, 11, 4))
	sm.set_shader_parameter("blobs_a", U.noise_tex(0.016, 23))
	sm.set_shader_parameter("blobs_b", U.noise_tex(0.018, 37))
	# (Style 12, the Sundial Court, is its own stone: only the hour or the weather tints it.)
	sm.set_shader_parameter("tint", look.get("floor_tint", Color.WHITE) if style == 12 else look.floor)
	for key in ["grout", "grime", "grime_amount", "patch_tint", "patch_rough"]:
		if look.has(key):
			sm.set_shader_parameter(key, look[key])
	# Version 337 (visual review fix 2): dirt and soot patches at a bit over half their old
	# amount everywhere; they made every floor blotchy under the fight.
	sm.set_shader_parameter("grime_amount", float(look.get("grime_amount", 0.6)) * CALM_GRIME)
	sm.set_shader_parameter("blood", look.get("blood", 0.0))
	sm.set_shader_parameter("seam", look.get("seams", Color(0, 0, 0, 0)))
	sm.set_shader_parameter("water", look.get("water", Color(0, 0, 0, 0)))
	sm.set_shader_parameter("spores", look.get("spores", Color(0, 0, 0, 0)))
	sm.set_shader_parameter("spores2", look.get("spores2", Color(0.7, 1.0, 0.3)))
	sm.set_shader_parameter("half_size", Vector2(HALF_W, HALF_L))
	sm.set_shader_parameter("torch_glow", look.torch)
	sm.set_shader_parameter("torch_amount", look.get("pool", 1.5))
	# Version 337 (visual review fix 2): each floor style's own stone brightness, so its dark
	# lines and smudges can be softened towards it (the shader's calm_ uniforms).
	var tl: float = (look.floor as Color).get_luminance() if CALM_TINTED.has(style) else 1.0
	sm.set_shader_parameter("calm_mid", float(CALM_MID.get(style, 0.0)) * tl)
	sm.set_shader_parameter("calm_depth", float(look.get("calm_depth", CALM_DEPTH)))
	sm.set_shader_parameter("calm_sat", float(look.get("calm_sat", CALM_SAT)))
	sm.set_shader_parameter("hour", float(look.get("hour", 0.0)))
	sm.set_shader_parameter("weather", float(look.get("weather", 0.0)))
	return sm


## Version 337: the usual brightness of each floor style's stone (see the shader's first
## colour in each style), and the styles whose stone is multiplied by the place's floor tint.
const CALM_MID := {0: 0.34, 1: 0.2, 2: 0.157, 3: 0.196, 4: 0.14, 5: 0.103, 6: 0.17, 7: 0.23, 8: 0.25, 9: 0.19, 10: 0.22, 11: 0.27, 12: 0.25, 13: 0.09, 14: 0.19, 15: 0.16, 16: 0.11}
const CALM_TINTED := [0, 1, 5, 7, 8, 10, 11]
const CALM_DEPTH := 0.3
const CALM_GRIME := 0.55
const CALM_SAT := 0.72


const FLOOR_CODE := """
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D blobs_a : repeat_enable, filter_linear_mipmap;
uniform sampler2D blobs_b : repeat_enable, filter_linear_mipmap;
// Colours go straight to ALBEDO with no sRGB step, as the old flagstone texture did, so
// the floor keeps the brightness the fights were tuned on.
uniform vec4 tint = vec4(1.0);
uniform vec4 grout = vec4(0.07, 0.06, 0.07, 1.0);
uniform vec4 grime = vec4(0.2, 0.19, 0.13, 1.0);
uniform float grime_amount = 0.6;
uniform vec4 patch_tint = vec4(0.75, 0.76, 0.82, 1.0);
uniform float patch_rough = 0.3;
uniform float blood = 0.0;
uniform vec4 seam : source_color = vec4(0.0);
// Shallow water's colour; alpha is how much of the floor it covers (0 = dry).
uniform vec4 water = vec4(0.0);
// Glowing fungus (the Glowcap Grotto): its colour (alpha = 0 for none) and the rarer second.
uniform vec4 spores = vec4(0.0);
uniform vec4 spores2 = vec4(0.7, 1.0, 0.3, 1.0);
uniform vec2 half_size = vec2(6.0, 10.0);
// The wall torches' warm light on the floor (no real light needed): their colour, and how
// strong (0 on the near ledge).
uniform vec4 torch_glow = vec4(1.0, 0.6, 0.3, 1.0);
uniform float torch_amount = 0.0;
// 1 on the near ledge's box: its front face takes the pattern from its own plane and
// keeps its real normal.
uniform float ledge = 0.0;
// Version 358: the floor past the near parapet (the gallery) is its own quad: where its
// middle sits in the room, and how much darker it is than the room.
uniform vec2 shift = vec2(0.0);
uniform float dim = 1.0;
uniform float low_gfx = 0.0;   // (v409: 1 on Low graphics, the floor paints its own light)
uniform float low_warm = 0.0;   // (v564: 1 on a gold, sand or lava floor; Low keeps its colour there)
// Version 337: calmer floors. The floor stone's usual brightness (0 = leave as drawn), how
// deep darker marks may stay (share of their depth) and how much colour is kept.
uniform float calm_mid = 0.0;
uniform float calm_depth = 0.5;
uniform float calm_sat = 0.8;
// The Daily Crypt's sundial (style 12): the hour its hand points at (0 dawn, 0.5 noon, 1
// dusk) and the day's weather on the stone (0 none, 1 rain, 2 sand, 3 petals, 4 snow).
uniform float hour = 0.0;
uniform float weather = 0.0;
varying vec2 pos;
varying float up;

float h(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

// A bone lying along x, centred on the point: a shaft `len` long and `w` thick with a pair
// of knobs at each end. Below 0 is inside.
float bone(vec2 p, float len, float w) {
	float shaft = length(vec2(max(abs(p.x) - len * 0.5, 0.0), p.y)) - w;
	float knob = length(vec2(abs(p.x) - len * 0.5, abs(p.y) - w * 0.9)) - w * 1.3;
	return min(shaft, knob);
}

// Distance from p to the segment a-b.
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// The nearest hexagon (inner radius 0.5): xy = the point from its centre, zw = its id.
vec4 hex(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 d = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	return dot(d.xy, d.xy) < dot(d.zw, d.zw) ? vec4(d.xy, c.xy) : vec4(d.zw, c.zw + 0.5);
}

float hex_edge(vec2 d) {
	d = abs(d);
	return 0.5 - max(dot(d, vec2(0.5, 0.8660254)), d.x);
}

// Points scattered one per square: the distance to the nearest and the second nearest, and
// the nearest one's square.
vec2 cells(vec2 p, out vec2 id) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	id = i;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(h(i + g), h(i + g + 17.3)) * 0.8 + 0.1;
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = i + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(d1, d2);
}

// A mine-cart track (the Amethyst Mine): tp.x across it (0 in the middle) and tp.y along it,
// in metres. Timber sleepers every 0.7 m and two iron rails with a bright worn top. Returns
// the colour and how much of the point it covers.
vec4 track(vec2 tp, float fine) {
	float au = abs(tp.x);
	float sv = (fract(tp.y / 0.7) - 0.5) * 0.7;
	float sw = fwidth(sv) + 0.004;
	float sleeper = (1.0 - smoothstep(0.11 - sw, 0.11 + sw, abs(sv))) * (1.0 - smoothstep(0.74, 0.78, au));
	vec3 col = vec3(0.22, 0.14, 0.085) * (0.75 + 0.45 * fine) * (0.8 + 0.35 * h(vec2(floor(tp.y / 0.7), 3.0)));
	col *= 0.8 + 0.25 * smoothstep(0.11, 0.0, abs(sv));
	float rd = abs(au - 0.48);
	float rw = fwidth(au) + 0.003;
	float rail = 1.0 - smoothstep(0.036 - rw, 0.036 + rw, rd);
	float shine = 1.0 - smoothstep(0.004, 0.016 + rw, rd);
	vec3 rc = mix(vec3(0.09, 0.085, 0.1), vec3(0.34, 0.33, 0.36), shine);
	// The rail's shadow on the sleeper beside it.
	col *= 1.0 - 0.45 * (1.0 - smoothstep(0.03, 0.07, au - 0.48)) * step(0.48, au);
	col = mix(col, rc, rail);
	return vec4(col, max(sleeper, rail));
}

#if STYLE == 1
// The Bone Crypt's carvings (floor style 1): a rounded box (p from its centre, b its half
// size, rr how round its corners are), a smooth join of two shapes, and a crown's point
// (base half width w at y = 0, tip at y = ht). Below 0 is inside.
float sd_box(vec2 p, vec2 b, float rr) {
	vec2 d = abs(p) - b + rr;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - rr;
}

float smin(float a, float b, float k) {
	float t = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, t) - k * t * (1.0 - t);
}

float spike(vec2 p, float w, float ht) {
	return max(-p.y, (abs(p.x) * ht + p.y * w - w * ht) / length(vec2(ht, w)));
}
#endif

void vertex() {
	up = NORMAL.y;
	pos = ((ledge > 0.5 && abs(NORMAL.y) < 0.5) ? VERTEX.xy : VERTEX.xz) + shift;
}

void fragment() {
	float fine = texture(grain, pos * 0.23).r;
	float big = texture(blobs_a, pos * 0.05 + vec2(0.37, 0.11)).r;
	float big2 = texture(blobs_b, pos * 0.065 + vec2(0.71, 0.53)).r;
	// Darker by the walls (light does not reach the corners), a little by the low near ledge.
	float wall = min(half_size.x - abs(pos.x), pos.y + half_size.y);
	float shade = mix(0.5, 1.0, smoothstep(0.0, 2.4, wall)) * mix(0.8, 1.0, smoothstep(0.0, 1.2, half_size.y - pos.y));

	vec3 c = vec3(0.3);
	float rough = 0.85;
	vec3 n = vec3(0.0, 1.0, 0.0);
	float gap = 0.0;
	float crack = 0.0;
	float pit = 0.0;
	float bar = 0.0;
	float r = 0.0;
	vec3 em = vec3(0.0);

#if STYLE == 1
	// Version 277 (hard review of build 267, fix 6): the Bone Crypt, the first place every
	// player sees, was the plainest floor in the game (3 m panels in a faint grid of bones
	// under a flat orange light). Now it is an old crypt floor: dark slate flagstones laid in
	// courses, two rows of carved grave slabs down the sides (a skull and crossbones, lines
	// of worn writing, some of them cracked), and in the middle the Bone Chain: a ring of
	// links made of bone round the Skeleton King's crowned skull, its crown inlaid in gold
	// and candlelight glowing in its eyes.
	// The flagstones: courses 1.05 m deep, slabs 1.1 to 1.7 m long, each course its own.
	const float ROW = 1.05;
	float rowi = floor(pos.y / ROW);
	float sw = 1.1 + 0.6 * h(vec2(rowi, 3.1));
	float sx = pos.x / sw + h(vec2(rowi, 8.3));
	vec2 cell = vec2(floor(sx), rowi);
	vec2 f = vec2(fract(sx) - 0.5, fract(pos.y / ROW) - 0.5);
	vec2 e = (0.5 - abs(f)) * vec2(sw, ROW);
	r = h(cell);
	float r2 = h(cell + 7.7);
	c = vec3(0.205, 0.2, 0.198) * (0.78 + 0.44 * r) * (0.9 + 0.2 * fine) * tint.rgb;
	// Old stone: a few slabs browner, a few greener.
	c *= mix(vec3(1.0), r2 > 0.5 ? vec3(1.07, 1.0, 0.9) : vec3(0.93, 1.0, 1.0), abs(r2 - 0.5) * 1.6);
	rough = 0.8;
	float ed = min(e.x, e.y);
	gap = 1.0 - smoothstep(0.012, 0.028 + fwidth(ed), ed);
	c *= 0.8 + 0.2 * smoothstep(0.0, 0.1, ed);   // worn, rounded edges
	float cn = texture(blobs_a, pos * 0.3 + vec2(r * 5.0, r2 * 3.0)).r;
	crack = step(0.72, r2) * (1.0 - smoothstep(0.0, 0.012 + fwidth(cn), abs(cn - 0.5))) * smoothstep(0.03, 0.1, ed);
	// Dust along the walls and in patches.
	float g = smoothstep(0.62, 0.9, big + (1.0 - smoothstep(0.0, 2.0, wall)) * 0.35) * grime_amount;
	c = mix(c, grime.rgb * (0.7 + 0.35 * fine), g * 0.5);
	rough = mix(rough, 0.92, g);
	vec2 bevel = sign(f) * (1.0 - smoothstep(0.0, 0.08, e)) * 0.5;
	n = normalize(vec3(bevel.x + (r - 0.5) * 0.08, 1.0, bevel.y + (r2 - 0.5) * 0.08));

	// The grave slabs: two rows, 3.05 m out from the middle, one every 3.3 m (now and then one
	// is missing), each sunk a little crooked. Their heads point away from the camera.
	float gk = clamp(floor(pos.y / 3.3 + 0.5), -2.0, 2.0);
	vec2 gid = vec2(sign(pos.x), gk);
	float gr = h(gid + 21.0);
	float gr2 = h(gid + 33.0);
	vec2 lp = vec2(abs(pos.x) - 3.05, pos.y - gk * 3.3 - (gr - 0.5) * 0.35);
	float ga = (gr2 - 0.5) * 0.07;
	lp = mat2(vec2(cos(ga), sin(ga)), vec2(-sin(ga), cos(ga))) * lp;
	const vec2 GH = vec2(0.6, 1.02);
	float gd = sd_box(lp, GH, 0.03);
	if (gr > 0.14 && gd < 0.05) {
		float gaa = fwidth(gd);
		float inside = 1.0 - smoothstep(-gaa, gaa, gd);
		float joint = 1.0 - smoothstep(0.0, 0.025 + gaa, abs(gd + 0.006));
		vec3 lime = vec3(0.33, 0.315, 0.29) * (0.86 + 0.22 * gr2) * (0.8 + 0.4 * fine) * (0.88 + 0.24 * big2);
		vec2 u = vec2(lp.x, -lp.y);
		// A border cut round it.
		float carve = 1.0 - smoothstep(0.008, 0.02 + gaa, abs(gd + 0.1));
		// A skull and crossbones at its head.
		vec2 sp = u - vec2(0.0, 0.56);
		float skull = smin(length(sp - vec2(0.0, 0.04)) - 0.15, sd_box(sp - vec2(0.0, -0.11), vec2(0.08, 0.05), 0.03), 0.05);
		vec2 b1 = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * sp;
		vec2 b2 = mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * sp;
		float xb = min(bone(b1, 0.52, 0.026), bone(b2, 0.52, 0.026));
		float emblem = min(skull, xb);
		float saa = fwidth(emblem);
		carve = max(carve, 1.0 - smoothstep(0.006, 0.016 + saa, abs(emblem)));
		float sockets = min(length(vec2(abs(sp.x) - 0.06, sp.y - 0.03)) - 0.042, length(sp - vec2(0.0, -0.05)) - 0.02);
		float hollow = (1.0 - smoothstep(-saa, saa, sockets)) * (1.0 - smoothstep(-saa, saa, skull));
		float raised = 1.0 - smoothstep(-saa, saa, emblem);
		// Lines of worn writing: words cut in rows under the skull.
		float text = 0.0;
		for (int i = 0; i < 4; i++) {
			float ly = 0.16 - float(i) * 0.18;
			float hw = i == 3 ? 0.18 : 0.4 - 0.1 * h(gid + float(i) * 3.7);
			float row_in = (1.0 - smoothstep(0.024, 0.034, abs(u.y - ly))) * (1.0 - smoothstep(hw - 0.02, hw, abs(u.x)));
			float wx = u.x / 0.17 + h(gid + float(i));
			float wl = 0.55 + 0.3 * h(vec2(floor(wx), float(i) + gr * 9.0));
			text = max(text, row_in * (1.0 - smoothstep(wl - 0.06, wl, fract(wx))));
		}
		// A crack right across some of them.
		float gc = 0.0;
		if (gr2 > 0.6) {
			float wig = (texture(grain, lp * 0.8 + gr).r - 0.5) * 0.16;
			float cl = lp.y - (gr - 0.5) * 1.1 - lp.x * (gr2 - 0.8) * 1.6 + wig;
			gc = 1.0 - smoothstep(0.0, 0.012 + fwidth(cl), abs(cl));
		}
		vec3 gcol = lime * (1.0 + 0.1 * raised);
		gcol *= 1.0 - 0.32 * carve;
		gcol *= 1.0 - 0.38 * text;
		gcol *= 0.8 + 0.2 * smoothstep(0.0, 0.07, -gd);   // its edges worn round
		gcol = mix(gcol, vec3(0.05, 0.045, 0.045), hollow * 0.85);
		gcol *= 1.0 - 0.6 * gc;
		gcol = mix(gcol, grime.rgb * (0.7 + 0.35 * fine), g * 0.35);
		c = mix(c, gcol, inside);
		c = mix(c, grout.rgb * 0.7, joint);
		gap *= 1.0 - inside;
		crack *= 1.0 - inside;
		rough = mix(rough, 0.72, inside);
		n = normalize(mix(n, vec3((gr - 0.5) * 0.08, 1.0, (gr2 - 0.5) * 0.08), inside));
	}

	// The Bone Chain in the middle of the room: a round dais of dark polished stone edged in
	// brass, a ring of chain links made of bone (oval rings, and bones seen edge-on joining
	// them) and the Skeleton King's crowned skull in relief.
	float R = length(pos);
	if (R < 2.1) {
		float raa = fwidth(R);
		float dais = 1.0 - smoothstep(1.98 - raa, 1.98 + raa, R);
		c = mix(c, vec3(0.13, 0.122, 0.145) * (0.9 + 0.2 * fine), dais);
		gap *= 1.0 - dais;
		crack *= 1.0 - dais;
		n = normalize(mix(n, vec3(0.0, 1.0, 0.0), dais));
		rough = mix(rough, 0.42, dais);
		const vec3 GOLD = vec3(0.7, 0.52, 0.2);
		float brass = max(1.0 - smoothstep(0.012, 0.026 + raa, abs(R - 1.96)), 1.0 - smoothstep(0.01, 0.022 + raa, abs(R - 1.2)));
		c = mix(c, GOLD * 0.8 * (0.8 + 0.3 * fine), brass);
		rough = mix(rough, 0.3, brass);
		// The chain: 8 oval links and 8 bones in turn, round R = 1.58.
		float a = atan(pos.y, pos.x);
		const float ST = 6.2831853 / 8.0;
		float af = floor(a / ST + 0.5) * ST;
		float ae = (floor(a / ST) + 0.5) * ST;
		vec2 pf = vec2(R * sin(a - af), R * cos(a - af) - 1.58);
		vec2 pe = vec2(R * sin(a - ae), R * cos(a - ae) - 1.58);
		float fl = abs(length(vec2(max(abs(pf.x) - 0.17, 0.0), pf.y)) - 0.12) - 0.04;
		float el = bone(pe, 0.62, 0.047);
		float laa = fwidth(fl) + fwidth(el);
		vec3 ivory = vec3(0.6, 0.55, 0.44) * (0.9 + 0.2 * fine);
		c *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.07, min(fl, el))) * dais;
		float fm = 1.0 - smoothstep(-laa, laa, fl);
		c = mix(c, ivory * (0.68 + 0.42 * smoothstep(0.0, -0.03, fl)), fm);
		// The bones lie over the rings they join: a dark edge round them, then the bone.
		c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.03, el)) * fm;
		float em_ = 1.0 - smoothstep(-laa, laa, el);
		c = mix(c, ivory * (0.68 + 0.42 * smoothstep(0.0, -0.035, el)), em_);
		rough = mix(rough, 0.6, max(fm, em_));
		// The crowned skull, carved in relief and a little raised, looking at the camera.
		vec2 u = vec2(pos.x, -pos.y) / 1.25 + vec2(0.0, 0.18);
		float sk = smin(length(u - vec2(0.0, 0.1)) - 0.36, sd_box(u - vec2(0.0, -0.25), vec2(0.21, 0.13), 0.06), 0.1);
		float eye = length(vec2(abs(u.x) - 0.145, u.y - 0.04)) - 0.095;
		float nose = sd_box(u - vec2(0.0, -0.12), vec2(0.03, 0.045), 0.02);
		float mouth = sd_box(u - vec2(0.0, -0.3), vec2(0.16, 0.045), 0.01);
		float teeth = (1.0 - smoothstep(0.004, 0.011, abs(fract(u.x / 0.064) - 0.5) * 0.064)) * (1.0 - smoothstep(-0.004, 0.004, mouth));
		vec2 cp = u - vec2(0.0, 0.47);
		float crown = min(sd_box(u - vec2(0.0, 0.43), vec2(0.33, 0.06), 0.012),
			min(spike(cp, 0.12, 0.32), spike(vec2(abs(cp.x) - 0.24, cp.y), 0.1, 0.24)));
		float gems = min(length(u - vec2(0.0, 0.81)) - 0.04, length(vec2(abs(u.x) - 0.24, u.y - 0.73)) - 0.034);
		float kaa = fwidth(sk) * 1.25;
		float skin = 1.0 - smoothstep(-kaa, kaa, sk);
		float holes = max(1.0 - smoothstep(-kaa, kaa, eye), 1.0 - smoothstep(-kaa, kaa, nose));
		float cin = 1.0 - smoothstep(-kaa, kaa, crown);
		float gin = 1.0 - smoothstep(-kaa, kaa, gems);
		c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.05, min(sk, crown))) * (1.0 - max(skin, cin));
		c = mix(c, vec3(0.47, 0.43, 0.36) * (0.75 + 0.35 * smoothstep(0.0, -0.12, sk)) * (0.9 + 0.2 * fine), skin);
		c = mix(c, vec3(0.04, 0.035, 0.04), max(holes, teeth * 0.7) * skin);
		c = mix(c, GOLD * (0.75 + 0.4 * smoothstep(0.0, -0.04, crown)), cin);
		c = mix(c, vec3(0.45, 0.06, 0.05), gin);
		rough = mix(rough, 0.55, skin);
		rough = mix(rough, 0.25, cin);
		// Candlelight in its eyes, flickering, and a glint on its gems.
		float eg = (1.0 - smoothstep(-0.03, 0.03, eye + 0.03)) * skin;
		float flick = 0.75 + 0.25 * sin(TIME * 5.3) * sin(TIME * 2.1 + 1.3);
		em += vec3(1.0, 0.55, 0.18) * eg * flick * 0.7;
		em += vec3(0.9, 0.12, 0.08) * gin * 0.25;
		em += GOLD * cin * 0.06;
	}
#elif STYLE == 2
	vec2 id;
	vec2 vd = cells(pos / 2.3, id);
	r = h(id);
	float pe = (vd.y - vd.x) * 2.3;
	c = vec3(0.1, 0.17, 0.25) * (0.88 + 0.24 * r) * (0.96 + 0.08 * fine);
	c = mix(c, vec3(0.2, 0.29, 0.37), smoothstep(0.35, 0.75, big) * 0.55);
	// Bones under the ice, seen through the surface: they slide as the view moves.
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 par = -wv.xz / max(wv.y, 0.3);
	float bones = 0.0;
	for (int k = 0; k < 2; k++) {
		float depth = k == 0 ? 0.3 : 0.75;
		float cs = k == 0 ? 1.6 : 2.2;
		vec2 bp = (pos + par * depth) / cs + vec2(float(k) * 7.3, float(k) * 3.1);
		vec2 bc = floor(bp);
		vec2 bl = (fract(bp) - 0.5) * cs - (vec2(h(bc + 1.1), h(bc + 2.2)) - 0.5) * 0.5;
		float ang = h(bc + 4.4) * 3.1416;
		vec2 dir = vec2(cos(ang), sin(ang));
		vec2 lp = vec2(dot(bl, dir), dot(bl, vec2(-dir.y, dir.x)));
		float d = bone(lp, mix(0.35, 0.7, h(bc + 6.6)), 0.05);
		float soft = k == 0 ? 0.025 : 0.07;
		bones = max(bones, (1.0 - smoothstep(-soft, soft, d)) * step(0.5, h(bc + float(k) * 9.0)) * (k == 0 ? 0.45 : 0.25));
	}
	c = mix(c, vec3(0.42, 0.52, 0.6), bones);
	// Version 216 (review fix #11): the theme's colours now reach this floor (it used fixed
	// colours, so the v213 darker slate never showed).
	c *= tint.rgb;
	// Pale cracks between the plates, with a little white shatter beside each.
	float crk = 1.0 - smoothstep(0.012, 0.026 + fwidth(pe), pe);
	float shat = (1.0 - smoothstep(0.0, 0.16, pe)) * 0.22;
	// Version 159: softer cracks (were 0.85 and 0.22), so the bright web stops fighting the
	// white frost bolts and warnings for attention.
	shat *= 0.55;
	c = mix(c, vec3(0.55, 0.65, 0.76) * tint.rgb, max(crk * 0.25, shat));
	// Frost drifts in from the walls and lies in patches.
	float g = clamp(smoothstep(0.55, 0.85, big2 * 0.85 + (1.0 - smoothstep(0.0, 2.2, wall)) * 0.45) * grime_amount * 1.8, 0.0, 1.0);
	c = mix(c, grime.rgb * (0.85 + 0.3 * fine), g);
	rough = mix(mix(0.07, 0.85, g), 0.6, crk);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.82);
	n = normalize(vec3((r - 0.5) * 0.08, 1.0, (h(id + 3.0) - 0.5) * 0.08));
#elif STYLE == 3
	vec4 hx = hex(pos / 0.85);
	r = h(hx.zw);
	float he = hex_edge(hx.xy) * 0.85;
	float ht = h(hx.zw + 2.7);
	c = vec3(0.21, 0.19, 0.19) * (0.72 + 0.56 * ht) * (0.92 + 0.16 * fine);
	// Pale ash on some columns, soot along the walls.
	c = mix(c, vec3(0.44, 0.41, 0.39) * (0.85 + 0.3 * fine), smoothstep(0.62, 0.8, big2) * 0.55);
	float g = smoothstep(0.6, 0.88, big + (1.0 - smoothstep(0.0, 2.0, wall)) * 0.3) * grime_amount;
	c = mix(c, grime.rgb, g * 0.8);
	// Each column's top edge: the far and left sides catch the light, the others fall away.
	float rim = 1.0 - smoothstep(0.02, 0.1, he);
	c *= 1.0 + rim * mix(-0.32, 0.26, step(hx.y + hx.x * 0.4, 0.0));
	gap = 1.0 - smoothstep(0.016, 0.026 + fwidth(he), he);   // thinner joints (version 162)
	c = mix(c, grout.rgb, gap);
	rough = mix(0.88 - 0.3 * ht, 0.95, gap);
	n = normalize(vec3(0.0, 1.0, 0.0) + vec3(hx.x, 0.0, hx.y) * 1.6 * rim);
#elif STYLE == 4
	// Dark earth under moss.
	float moss = smoothstep(0.4, 0.62, big + 0.12 * fine);
	c = mix(vec3(0.15, 0.12, 0.1), vec3(0.12, 0.18, 0.1), moss) * (0.85 + 0.3 * fine);
	rough = 0.95;
	// Roots and darker hollows in the earth.
	float hollow = smoothstep(0.6, 0.85, big2);
	c *= 1.0 - 0.35 * hollow;
	// Version 396 (real ground): flat stepping stones half sunk in the earth, lying in loose
	// clusters, and thick roots reaching in from the side walls. The fungus threads and the
	// glowing caps keep to the open ground between them.
	vec2 sid;
	vec2 sv = cells(pos / 1.15 + vec2(3.7, 1.9), sid);
	float cluster = texture(blobs_a, pos * 0.04 + vec2(0.83, 0.29)).r;
	float srad = (0.3 + 0.14 * h(sid + 2.3)) * step(0.35, h(sid + 1.1)) * smoothstep(0.4, 0.48, cluster);
	float sdist = sv.x + 0.06 * (fine - 0.5);
	float stone = (1.0 - smoothstep(srad - 0.02, srad + 0.02, sdist)) * step(0.01, srad);
	float sshadow = (1.0 - smoothstep(srad, srad + 0.13, sdist)) * (1.0 - stone) * step(0.01, srad);
	vec3 scol = vec3(0.2, 0.215, 0.21) * (0.78 + 0.4 * h(sid + 4.4)) * (0.85 + 0.3 * fine);
	scol = mix(scol, vec3(0.12, 0.2, 0.1) * (0.85 + 0.3 * fine), smoothstep(0.5, 0.7, big + 0.2 * fine) * 0.55);
	scol *= 1.0 - 0.28 * smoothstep(srad - 0.09, srad, sdist);
	c *= 1.0 - 0.4 * sshadow;
	c = mix(c, scol, stone);
	rough = mix(rough, 0.8, stone);
	float root = 0.0;
	float root_hi = 0.0;
	float root_sh = 0.0;
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		float side = k % 2 == 0 ? -1.0 : 1.0;
		float xr = half_size.x - side * pos.x;
		float y0 = -7.3 + 5.5 * floor(fk * 0.5) + (h(vec2(fk, 2.2)) - 0.5) * 2.4;
		float len = 3.2 + 2.6 * h(vec2(fk, 6.1));
		float yc = y0 + (0.35 + 0.2 * xr) * sin(xr * 1.1 + fk * 2.1) * 0.6;
		float w = 0.38 * pow(clamp(1.0 - xr / len, 0.0, 1.0), 0.7);
		float d = (pos.y - yc) * 0.82;
		float m = (1.0 - smoothstep(w - 0.015, w + 0.015, abs(d))) * step(0.004, w);
		// A thinner root forks off it part of the way along.
		float yc2 = y0 + (h(vec2(fk, 9.3)) > 0.5 ? 0.5 : -0.5) * (xr - 0.7) + 0.25 * sin(xr * 1.9 + fk);
		float w2 = 0.2 * pow(clamp(1.0 - xr / (len * 0.8), 0.0, 1.0), 0.7) * step(0.7, xr);
		float d2 = (pos.y - yc2) * 0.8;
		float m2 = (1.0 - smoothstep(w2 - 0.012, w2 + 0.012, abs(d2))) * step(0.004, w2);
		root = max(root, max(m, m2));
		root_hi = max(root_hi, max(m * (1.0 - smoothstep(0.0, w * 0.6, abs(d + w * 0.35))), m2 * (1.0 - smoothstep(0.0, w2 * 0.6, abs(d2 + w2 * 0.35)))));
		root_sh = max(root_sh, max((1.0 - smoothstep(w, w + 0.2, d)) * step(0.0, d) * step(0.004, w), (1.0 - smoothstep(w2, w2 + 0.08, d2)) * step(0.0, d2) * step(0.004, w2)));
	}
	c *= 1.0 - 0.6 * root_sh * (1.0 - root);
	vec3 rcol = vec3(0.17, 0.12, 0.08) * (0.7 + 0.6 * texture(grain, vec2(pos.x * 0.9, pos.y * 0.25)).r);
	c = mix(c, rcol, root);
	c += vec3(0.08, 0.055, 0.03) * root_hi;
	stone = max(stone, root);
	// Fungus threads where two slow noises cross their middle, with light running along them.
	// Only where the ground is mossy enough, so they wind in a few long strands.
	float t1 = texture(blobs_b, pos * 0.045 + vec2(0.2, 0.4)).r;
	// (Version 396: the threads are gone. They wound over the whole floor as thin blue
	// squiggles, and the roots and stones give the ground its shape now.)
	float th = 0.0;
	float glow_band = 0.0;
	th *= (1.0 - stone) * smoothstep(0.3, 0.6, big);
	glow_band *= (1.0 - stone) * smoothstep(0.3, 0.6, big);
	float flow = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * 1.4 - t1 * 60.0 - pos.x * 0.3), 4.0);
	c = mix(c, spores.rgb * 0.45, th * 0.7);
	c = mix(c, c * vec3(1.0, 0.8, 1.0) + spores.rgb * 0.05, glow_band);
	em += spores.rgb * (th * 0.5 + glow_band * 0.35) * flow * spores.a;   // softer (version 162)
	// Glowing caps in the moss, each pulsing at its own pace, with a soft halo.
	vec2 sq = pos * 1.9;
	vec2 sqc = floor(sq);
	float spr = h(sqc + 7.1);
	vec2 sp = sqc + 0.5 + (vec2(h(sqc + 3.3), h(sqc + 5.9)) - 0.5) * 0.6;
	float sd = length(sq - sp);
	float lit = step(0.75, spr) * moss * (1.0 - stone);
	float cap = (1.0 - smoothstep(0.07, 0.13 + fwidth(sd), sd)) * lit;
	float halo = (1.0 - smoothstep(0.0, 0.45, sd)) * lit * 0.18;
	float pulse = 0.6 + 0.4 * sin(TIME * (1.1 + spr) + spr * 31.0);
	vec3 col = mix(spores.rgb, spores2.rgb, step(0.9, spr));
	c = mix(c, col * 0.5, cap);
	em += col * (cap * 1.0 + halo * 0.7) * pulse * spores.a;   // (round-2 fix 4: calmer)
#elif STYLE == 5
	// The Blood Moon crypt (the event, version 134): polished black marble laid in great
	// diamonds with gold inlay between them, pale veins through the stone, thin veins of
	// blood light throbbing with a heartbeat (two beats, a rest), and the blood moon itself
	// inlaid in the middle of the room: a crescent in a gold ring with twelve rays.
	const float D = 2.2;
	vec2 dq = vec2(pos.x + pos.y, pos.y - pos.x) * 0.70710678 / D;
	vec2 dcell = floor(dq);
	vec2 df = fract(dq) - 0.5;
	vec2 de = (0.5 - abs(df)) * D;
	float ded = min(de.x, de.y);
	r = h(dcell);
	float vn = texture(grain, pos * 0.07 + vec2(r * 3.0, r * 1.7)).r;
	float vein = 1.0 - smoothstep(0.0, 0.025 + fwidth(vn), abs(vn - 0.5));
	float vn2 = texture(blobs_b, pos * 0.11 + vec2(r, 0.3)).r;
	float bvein = 1.0 - smoothstep(0.0, 0.01 + fwidth(vn2), abs(vn2 - 0.5));
	// Cool black (a touch of blue), so the warm torchlight and the red moon don't turn it red.
	c = vec3(0.1, 0.1, 0.135) * (0.85 + 0.3 * r) * (0.95 + 0.1 * fine) * tint.rgb;
	c = mix(c, vec3(0.5, 0.5, 0.56), vein * 0.3);
	rough = 0.22;
	float g = smoothstep(0.62, 0.9, big + (1.0 - smoothstep(0.0, 2.0, wall)) * 0.35) * grime_amount;
	c = mix(c, grime.rgb * (0.8 + 0.4 * fine), g * 0.6);
	rough = mix(rough, 0.8, g);
	float aa = fwidth(ded);
	float inlay = 1.0 - smoothstep(0.015 - aa, 0.015 + aa, ded);   // v218: half as wide
	const vec3 GOLD = vec3(0.45, 0.33, 0.12);   // v218: darker (the grid was 6.5% bright yellow)
	c = mix(c, GOLD, inlay);
	rough = mix(rough, 0.35, inlay);
	float bt = fract(TIME * 0.9);
	float beat = exp(-bt * 9.0) + 0.6 * exp(-max(bt - 0.22, 0.0) * 9.0) * step(0.22, bt);
	// Only a few slabs carry a blood vein (one in four), thin, so the marble stays black.
	bvein *= step(0.75, r) * (1.0 - inlay);
	c = mix(c, seam.rgb * 0.25, bvein * 0.6);
	em += seam.rgb * bvein * (0.15 + 0.55 * beat) * seam.a;
	float R = length(pos);
	if (R < 2.0) {
		float aR = fwidth(R);
		float disc = 1.0 - smoothstep(1.2 - aR, 1.2 + aR, R);
		float dark = 1.0 - smoothstep(1.05 - aR, 1.05 + aR, length(pos - vec2(0.45, -0.3)));
		float ring = 1.0 - smoothstep(0.02, 0.035 + aR, abs(R - 1.42));
		float ring2 = 1.0 - smoothstep(0.012, 0.024 + aR, abs(R - 1.72));
		float a = atan(pos.y, pos.x);
		float ray = (1.0 - smoothstep(0.03, 0.06, abs(fract(a / 6.2831853 * 12.0) - 0.5) * 0.5)) * step(1.45, R) * (1.0 - step(1.7, R));
		// Dark gold, still: a red, throbbing disc read as a danger circle (version 140).
		vec3 moon = vec3(0.3, 0.2, 0.08) * (0.85 + 0.3 * texture(blobs_a, pos * 0.4).r);
		c = mix(c, moon, disc);
		c = mix(c, vec3(0.06, 0.02, 0.03), disc * dark * 0.85);
		c = mix(c, GOLD * 1.2, max(max(ring, ring2), ray));
		rough = mix(rough, 0.3, disc);
		em += vec3(1.0, 0.7, 0.3) * max(ring, ray) * 0.15;
	}
	n = normalize(vec3((r - 0.5) * 0.05, 1.0, (h(dcell + 3.0) - 0.5) * 0.05));
#elif STYLE == 6 || STYLE == 15
	// (Style 15 is the Bone Feast's hall, feast_hall.gd: the same planks, swept and waxed, with
	// a burgundy runner woven with crossed forks and knives, and no snow.)
	// Frostfall Hall (the winter event): no stone at all. A great hall of dark timber, long
	// planks running door to door, snow blown in under the walls and lying in drifts, and
	// a long pine-green carpet with gold and crimson borders down the middle, woven with
	// gold snowflakes and a great star at the centre of the room.
	const float PW = 0.46;
	float pl = floor(pos.x / PW);
	float px = fract(pos.x / PW);
	float plen = 2.2 + 1.8 * h(vec2(pl, 2.1));
	float py = pos.y / plen + h(vec2(pl, 5.3));
	float pid = floor(py);
	float pfy = fract(py);
	r = h(vec2(pl, pid));
	float gr = texture(grain, vec2(pos.x * 1.3 + r * 5.0, pos.y * 0.08)).r;
	float gr2 = texture(blobs_a, vec2(pos.x * 0.7 + r * 3.0, pos.y * 0.045)).r;
	c = vec3(0.25, 0.155, 0.09) * (0.7 + 0.5 * r) * (0.8 + 0.4 * gr);
	c *= 0.88 + 0.24 * smoothstep(0.3, 0.7, gr2);
	// Now and then a dark knot in a plank.
	vec2 kp = vec2((px - 0.5) * PW, (pfy - h(vec2(pl, pid + 9.1))) * plen);
	float knot = (1.0 - smoothstep(0.03, 0.075, length(kp * vec2(1.0, 0.55)))) * step(0.55, h(vec2(pl, pid + 3.3)));
	c = mix(c, vec3(0.08, 0.045, 0.03), knot * 0.8);
	float ex = min(px, 1.0 - px) * PW;
	float ey = min(pfy, 1.0 - pfy) * plen;
	gap = max(1.0 - smoothstep(0.011, 0.02 + fwidth(ex), ex), 1.0 - smoothstep(0.008, 0.018 + fwidth(ey), ey));
	// Each plank is a little rounded: lit along its far edge, darker along its near one.
	c *= 1.0 + 0.14 * (1.0 - smoothstep(0.0, 0.06, ex)) * step(px, 0.5) - 0.18 * (1.0 - smoothstep(0.0, 0.06, ex)) * step(0.5, px);
	c *= tint.rgb;
	rough = 0.72;
	// The carpet.
	const float CW = 1.05;
	float cxa = abs(pos.x);
	float caa = fwidth(cxa) + 0.004;
	float carpet = (1.0 - smoothstep(CW - caa, CW + caa, cxa)) * (1.0 - ledge);
#if STYLE == 15
	c *= vec3(0.78, 0.72, 0.76);   // (dark, so bones and gold stand out on it)
	rough = 0.5;
	vec3 cc = vec3(0.19, 0.028, 0.06) * (0.85 + 0.3 * fine) * (0.9 + 0.2 * texture(grain, pos * 1.7).r);
	const vec3 CGOLD = vec3(0.6, 0.43, 0.17);
	const vec3 CRED = vec3(0.11, 0.02, 0.04);
#else
	vec3 cc = vec3(0.06, 0.15, 0.1) * (0.85 + 0.3 * fine) * (0.9 + 0.2 * texture(grain, pos * 1.7).r);
	const vec3 CGOLD = vec3(0.55, 0.41, 0.16);
	const vec3 CRED = vec3(0.36, 0.05, 0.06);
#endif
	cc = mix(cc, CRED * (0.85 + 0.3 * fine), smoothstep(CW - 0.13 - caa, CW - 0.13 + caa, cxa));
	cc = mix(cc, CGOLD, 1.0 - smoothstep(0.018, 0.018 + caa, abs(cxa - (CW - 0.15))));
	cc = mix(cc, CGOLD * 0.8, 1.0 - smoothstep(0.008, 0.008 + caa, abs(cxa - (CW - 0.24))));
	// Gold snowflakes woven down the middle, and a great star at the centre of the room.
	float R0 = length(pos);
	float sy = (fract(pos.y / 1.9 + 0.5) - 0.5) * 1.9;
	vec2 fp = R0 < 1.6 ? pos : vec2(pos.x, sy);
	float fs = R0 < 1.6 ? 1.0 : 0.3;
	float flake = 9.0;
#if STYLE == 15
	// a fork and a knife, crossed, under a little crown of dots
	if (carpet > 0.0 && length(fp) < fs * 0.95) {
		vec2 q = fp / fs;
		vec2 fa = vec2((q.x + q.y) * 0.7071, (q.y - q.x) * 0.7071);   // (along the fork: y)
		vec2 kn = vec2((q.x - q.y) * 0.7071, (q.y + q.x) * 0.7071);   // (along the knife: y)
		flake = seg(fa, vec2(0.0, 0.62), vec2(0.0, -0.22)) - 0.035;
		flake = min(flake, seg(fa, vec2(-0.1, -0.26), vec2(0.1, -0.26)) - 0.035);
		for (int k = -1; k <= 1; k++) {
			flake = min(flake, seg(fa, vec2(0.1 * float(k), -0.26), vec2(0.1 * float(k), -0.6)) - 0.022);
		}
		flake = min(flake, seg(kn, vec2(0.0, 0.62), vec2(0.0, 0.1)) - 0.042);
		flake = min(flake, max(seg(kn, vec2(0.02, 0.05), vec2(0.02, -0.52)) - 0.075, -(kn.x + 0.045)));
		flake = min(flake, length(q - vec2(0.0, -0.62)) - 0.055);
		flake = min(flake, min(length(q - vec2(-0.16, -0.55)), length(q - vec2(0.16, -0.55))) - 0.04);
		flake *= fs;
	}
#else
	if (carpet > 0.0 && length(fp) < fs * 0.8) {
		for (int k = 0; k < 6; k++) {
			float an = float(k) * 1.0471976;
			vec2 d = vec2(cos(an), sin(an));
			vec2 nn = vec2(-d.y, d.x);
			flake = min(flake, seg(fp, vec2(0.0), d * fs * 0.62) - fs * 0.035);
			vec2 bp = d * fs * 0.36;
			flake = min(flake, seg(fp, bp, bp + (d * 0.5 + nn * 0.866) * fs * 0.18) - fs * 0.028);
			flake = min(flake, seg(fp, bp, bp + (d * 0.5 - nn * 0.866) * fs * 0.18) - fs * 0.028);
		}
		flake = min(flake, length(fp) - fs * 0.09);
	}
#endif
	float faa = fwidth(flake) + 0.002;
	float woven = 1.0 - smoothstep(-faa, faa, flake);
	cc = mix(cc, CGOLD * (0.85 + 0.25 * fine), woven * (R0 < 1.6 ? 0.8 : 0.7));
	c = mix(c, cc, carpet);
	rough = mix(rough, 0.95, carpet);
	gap *= 1.0 - carpet;
	c = mix(c, grout.rgb, gap);
	// Snow: drifted deep under the walls with a wind-blown edge, and in a few patches (none
	// on the carpet, which is swept).
	// Version 243: kept off the middle of the hall and blue-grey there (white snow under the
	// fight hid the white skeletons); bright only in the drifts against the walls.
	float drift = 1.0 - smoothstep(0.2, 0.9 + 0.9 * big, wall);
	float patchy = smoothstep(0.74, 0.86, big2) * (1.0 - carpet);
	float snow = clamp(max(drift, patchy * 0.85) * grime_amount * 1.3, 0.0, 1.0);
	snow *= smoothstep(0.2, 0.5, snow + fine * 0.35);
#if STYLE == 15
	snow = 0.0;
#endif
	vec3 sc = grime.rgb * (0.86 + 0.28 * fine) * mix(0.62, 1.0, drift);
	c = mix(c, sc, snow);
	rough = mix(rough, 0.55, snow);
	gap *= 1.0 - snow;
	// A little greyer, so heroes, skeletons and their shots stand out.
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.88);
	n = normalize(vec3((r - 0.5) * 0.04, 1.0, (h(vec2(pl, pid + 1.7)) - 0.5) * 0.04));
#elif STYLE == 16
	// The Wildwood (Hunter's Week, hunt_hall.gd): no stone laid by anyone. Dark earth and moss,
	// flat rocks sunk in it, a deer trail of split hoofprints winding down the middle, the
	// year's last leaves lying about, and here and there a thread of foxfire in the moss.
	float earth = texture(grain, pos * 0.31).r;
	float mo = texture(blobs_a, pos * 0.42 + 0.3).r;
	r = h(floor(pos * 1.7));
	c = mix(vec3(0.075, 0.062, 0.05), vec3(0.135, 0.108, 0.08), earth) * (0.8 + 0.4 * fine);
	rough = 0.95;
	gap = 0.0;
	float way = pos.x - 0.7 * sin(pos.y * 0.42 + 0.6) - 0.25 * sin(pos.y * 1.1);   // (the trail)
	float trod = 1.0 - smoothstep(0.35, 1.25, abs(way) + 0.5 * (mo - 0.5));
	float moss = smoothstep(0.4, 0.62, mo + 0.35 * (fine - 0.5)) * (1.0 - 0.85 * trod);
	c = mix(c, vec3(0.045, 0.115, 0.078) * (0.65 + 0.75 * fine), moss);
	// Sunken rocks, moss round their edges.
	vec2 sid;
	vec2 sd = cells(pos * vec2(0.62, 0.7) + 3.7, sid);
	float rk = sd.x + 0.10 * (fine - 0.5) - 0.13 * h(sid + 5.1);
	float stone = (1.0 - smoothstep(0.24, 0.27, rk)) * step(0.52, h(sid + 8.8)) * (1.0 - trod);
	c *= 1.0 - 0.45 * (1.0 - smoothstep(0.24, 0.36, rk)) * step(0.52, h(sid + 8.8)) * (1.0 - trod) * (1.0 - stone);
	c = mix(c, vec3(0.155, 0.17, 0.165) * (0.7 + 0.5 * texture(grain, pos * 1.1).r), stone * (1.0 - 0.6 * smoothstep(0.55, 0.75, mo)));
	rough = mix(rough, 0.75, stone);
	// Split hoofprints down the trail, left and right.
	{
		float st = pos.y / 0.62;
		float si = floor(st);
		float lr = mod(si, 2.0) < 1.0 ? -1.0 : 1.0;
		float cy = (si + 0.5) * 0.62;
		float wx = 0.7 * sin(cy * 0.42 + 0.6) + 0.25 * sin(cy * 1.1) + lr * 0.2 + 0.1 * (h(vec2(si, 2.0)) - 0.5);
		vec2 q = vec2(pos.x - wx, pos.y - cy);
		q = vec2(abs(q.x) - 0.052 - 0.02 * q.y / 0.12, q.y);
		float hoof = length(q * vec2(2.5, 1.0)) - 0.115;
		c *= 1.0 - 0.6 * (1.0 - smoothstep(-0.012, 0.012, hoof)) * (1.0 - ledge);
		c += vec3(0.05, 0.042, 0.03) * (1.0 - smoothstep(0.0, 0.03, abs(hoof - 0.022)));
	}
	// Leaves: two layers of them, each turned its own way, thicker by the walls.
	for (int k = 0; k < 2; k++) {
		float sz = k == 0 ? 0.42 : 0.33;
		vec2 lp = pos + vec2(0.17, 0.31) * float(k);
		vec2 li = floor(lp / sz);
		float hv = h(li + 11.0 * float(k));
		float many = 0.16 + 0.45 * (1.0 - smoothstep(0.3, 2.2, wall)) + 0.14 * smoothstep(0.5, 0.7, big);
		if (hv < many) {
			vec2 q = (fract(lp / sz) - 0.5) * sz - (vec2(h(li + 1.3), h(li + 4.7)) - 0.5) * sz * 0.4;
			float a = h(li + 7.7) * 6.2831853;
			q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
			float w = 0.042 * (1.0 - pow(abs(q.y) / 0.105, 2.0)) * (1.0 + 0.35 * sin(q.y * 95.0));
			float lf = abs(q.x) - w;
			float laa = fwidth(q.x) + 0.002;
			float leaf = (1.0 - smoothstep(-laa, laa, lf)) * step(abs(q.y), 0.105);
			float tone = h(li + 9.1);
			vec3 lc = tone < 0.45 ? vec3(0.36, 0.155, 0.045) : tone < 0.75 ? vec3(0.27, 0.075, 0.035) : vec3(0.34, 0.24, 0.07);
			lc *= 0.75 + 0.5 * h(li + 3.9);
			lc *= 1.0 - 0.35 * (1.0 - smoothstep(0.003, 0.008, abs(q.x)));
			c = mix(c, c * 0.6, (1.0 - smoothstep(0.0, 0.03, lf)) * step(abs(q.y), 0.12) * (1.0 - leaf) * 0.6);
			c = mix(c, lc, leaf);
		}
	}
	// Foxfire: thin threads in the thickest moss, breathing.
	float vein = 1.0 - smoothstep(0.006, 0.03, abs(texture(blobs_b, pos * 0.8).r - 0.5));
	vein *= moss * smoothstep(0.58, 0.72, mo) * (1.0 - trod);
	em += vec3(0.1, 0.55, 0.33) * vein * (0.45 + 0.25 * sin(TIME * 0.9 + pos.y * 0.8 + pos.x));
	n = normalize(vec3((fine - 0.5) * 0.25, 1.0, (earth - 0.5) * 0.25));
#elif STYLE == 7
	// The Sandfall Tomb (floor 5, version 247): great squared blocks of sandstone, every
	// other column shifted by half a block, about one in four carved with a sign (an eye, a
	// sun, water, a beetle), some of them still painted turquoise. A processional way of
	// darker, redder stone runs down the middle between two inlaid borders of turquoise and
	// lapis triangles, and a winged sun is inlaid at the centre of the room. Sand has blown
	// in: rippled dunes along the walls, fans of it where it pours in through the cracks (the
	// side walls, see props.gd) and grit in the joints.
	const vec3 TURQ = vec3(0.1, 0.33, 0.31);
	const vec3 LAPIS = vec3(0.06, 0.09, 0.22);
	const vec3 GOLD = vec3(0.42, 0.31, 0.12);
	const float WAY = 1.38;
	const float BW = 1.46;
	float ax = abs(pos.x);
	vec2 bsz = vec2(BW);
	vec2 s;
	if (ax < WAY) {
		bsz = vec2(WAY, 0.72);
		s = vec2((pos.x + WAY) / WAY, pos.y / 0.72 + 0.5 * step(0.0, pos.x));
	} else {
		float colx = (ax - 1.62) / BW;
		s = vec2(colx, pos.y / BW + 0.5 * mod(floor(colx), 2.0) + 0.25);
	}
	vec2 cell = floor(s) + vec2(step(pos.x, 0.0) * step(WAY, ax) * 20.0, 0.0);
	vec2 f = fract(s) - 0.5;
	vec2 e = (0.5 - abs(f)) * bsz;
	float edge = min(e.x, e.y);
	r = h(cell);
	float r2 = h(cell + 13.7);
	vec3 stone = ax < WAY ? vec3(0.27, 0.18, 0.13) : vec3(0.34, 0.27, 0.19);
	stone *= mix(vec3(1.0), vec3(1.07, 0.96, 0.9), step(0.6, r2));
	c = stone * (0.8 + 0.3 * r) * (0.9 + 0.2 * fine) * tint.rgb;
	c *= mix(1.0, 1.07, smoothstep(0.55, 0.85, big));
	rough = 0.8;
	float aa = fwidth(edge);
	gap = 1.0 - smoothstep(0.02 - aa, 0.02 + aa, edge);
	float a = r2 * 3.1416;
	vec2 dir = vec2(cos(a), sin(a));
	float off = dot(f, vec2(-dir.y, dir.x)) + 0.035 * sin(dot(f, dir) * 13.0 + r * 30.0);
	crack = (1.0 - smoothstep(0.0, 0.01 + fwidth(off), abs(off))) * step(0.86, r) * step(WAY, ax)
		* (1.0 - smoothstep(0.25, 0.45, abs(dot(f, dir))));
	float rim_hi = max((1.0 - smoothstep(0.03, 0.1, e.y)) * step(f.y, 0.0), (1.0 - smoothstep(0.03, 0.1, e.x)) * step(f.x, 0.0));
	float rim_lo = max((1.0 - smoothstep(0.03, 0.12, e.y)) * step(0.0, f.y), (1.0 - smoothstep(0.03, 0.12, e.x)) * step(0.0, f.x));
	c *= 1.0 + 0.2 * rim_hi - 0.26 * rim_lo;
	vec2 bevel = sign(f) * (1.0 - smoothstep(0.0, 0.08, e)) * 0.6;
	n = normalize(vec3(bevel.x + (r - 0.5) * 0.08, 1.0, bevel.y + (r2 - 0.5) * 0.08));
	bool middle = ax < 3.4 && abs(pos.y) < 1.15;
	// A carved sign in about one block in four (none on the way or round the winged sun).
	if (ax >= 1.62 && !middle && h(cell + 31.0) > 0.74) {
		vec2 g = f * bsz;
		float kind = floor(h(cell + 47.0) * 4.0);
		float d = 9.0;
		if (kind < 1.0) {
			// An eye: an almond outline, the pupil, and a curl below.
			float lid = max(length(g - vec2(0.0, 0.19)) - 0.26, length(g + vec2(0.0, 0.19)) - 0.26);
			d = min(abs(lid) - 0.018, length(g) - 0.055);
			d = min(d, seg(g, vec2(0.02, 0.07), vec2(-0.03, 0.2)) - 0.016);
		} else if (kind < 2.0) {
			// A sun: a disc in a ring, with eight short rays.
			float R = length(g);
			d = min(abs(R - 0.13) - 0.018, R - 0.06);
			float an = atan(g.y, g.x);
			float k8 = round(an / 0.7853982) * 0.7853982;
			vec2 gr = vec2(cos(-k8) * g.x - sin(-k8) * g.y, sin(-k8) * g.x + cos(-k8) * g.y);
			d = min(d, seg(gr, vec2(0.18, 0.0), vec2(0.27, 0.0)) - 0.016);
		} else if (kind < 3.0) {
			// Water: three zigzag lines.
			for (int k = 0; k < 3; k++) {
				float yv = float(k - 1) * 0.1 + 0.035 * (abs(fract(g.x * 5.0) - 0.5) * 4.0 - 1.0);
				d = min(d, max(abs(g.y - yv) - 0.014, abs(g.x) - 0.24));
			}
		} else {
			// A beetle: a round body split down the back, a head and six legs.
			vec2 gb = vec2(abs(g.x), g.y);
			d = abs(length(g / vec2(0.13, 0.16)) - 1.0) * 0.13 - 0.014;
			d = min(d, max(abs(g.x) - 0.012, abs(g.y - 0.0) - 0.15));
			d = min(d, length(g + vec2(0.0, 0.21)) - 0.055);
			for (int k = 0; k < 3; k++) {
				float ly = float(k - 1) * 0.09;
				d = min(d, seg(gb, vec2(0.12, ly), vec2(0.21, ly + 0.05 * float(k - 1) - 0.03)) - 0.012);
			}
		}
		float ad = fwidth(d) + 0.002;
		float carve = 1.0 - smoothstep(-ad, ad, d);
		vec3 deep = h(cell + 5.0) > 0.5 ? TURQ * 0.85 : c * 0.45;
		c = mix(c, deep, carve);
		rough = mix(rough, 0.95, carve);
		crack *= 1.0 - carve;
	}
	// The borders of the way: lapis triangles on turquoise between thin gold lines.
	if (ax >= WAY && ax < 1.62) {
		float bx = ax - 1.5;
		float tri = abs(fract(pos.y / 0.24) - 0.5) * 2.0;
		float ba = fwidth(bx) + 0.003;
		float inner = 1.0 - smoothstep(-ba, ba, (bx + 0.085) / 0.17 - (1.0 - tri));
		vec3 bc = mix(TURQ * (0.9 + 0.2 * fine), LAPIS, inner);
		bc = mix(bc, GOLD, 1.0 - smoothstep(0.01, 0.01 + ba, abs(abs(bx) - 0.1)));
		bc = mix(bc, grout.rgb, 1.0 - smoothstep(0.0, ba * 2.0, 0.12 - abs(bx)));
		c = bc;
		gap = 0.0;
		crack = 0.0;
		rough = 0.5;
		n = vec3(0.0, 1.0, 0.0);
	}
	// The winged sun at the middle of the room: a gold disc in a ring, and two great wings
	// of gold, turquoise and lapis feathers spread towards the side walls.
	if (middle) {
		float R = length(pos);
		float aR = fwidth(R) + 0.004;
		float disc = 1.0 - smoothstep(0.5 - aR, 0.5 + aR, R);
		float ring = 1.0 - smoothstep(0.03, 0.03 + aR, abs(R - 0.58));
		float u = clamp((ax - 0.66) / 2.6, 0.0, 1.0);
		float yc = -0.24 * sin(u * 3.1416) + 0.04;
		float hw = 0.42 * pow(1.0 - u, 0.6) + 0.05;
		float yy = pos.y - yc;
		float tips = 0.06 * abs(sin(ax * 9.4248));
		float wd = max(-hw - yy, yy - hw + tips);
		float wa = fwidth(wd) + 0.003;
		float wing = step(0.66, ax) * (1.0 - smoothstep(-wa, wa, wd)) * (1.0 - smoothstep(3.2, 3.26, ax));
		float v = clamp((yy + hw) / (2.0 * hw), 0.0, 1.0);
		vec3 wc = v < 0.3 ? GOLD * (0.85 + 0.3 * step(0.5, fract(ax * 7.0))) : (v < 0.52 ? TURQ : LAPIS);
		float quill = (1.0 - smoothstep(0.02, 0.05, abs(fract(ax * 5.0) - 0.5) * 0.4)) * step(0.52, v);
		wc = mix(wc, TURQ * 1.1, quill);
		wc = mix(wc, GOLD * 1.15, 1.0 - smoothstep(0.0, wa * 2.0, -wd - 0.025));
		c = mix(c, wc * (0.92 + 0.16 * fine), wing);
		c = mix(c, GOLD * (0.85 + 0.3 * texture(blobs_a, pos * 0.5).r), disc);
		c = mix(c, LAPIS, disc * (1.0 - smoothstep(0.02, 0.02 + aR, abs(R - 0.3))));
		c = mix(c, GOLD * 1.25, ring);
		float inl = max(max(wing, disc), ring);
		rough = mix(rough, 0.42, inl);
		gap *= 1.0 - inl;
		crack *= 1.0 - inl;
		em += GOLD * ring * 0.15;
	}
	// Sand: dunes along the walls, fans under the cracks it pours from, a few patches, and
	// grit in the joints. Rippled by the wind; bright only by the walls, so skeletons still
	// stand out on it in the middle of the room.
	float drift = 1.0 - smoothstep(0.25, 0.9 + 1.3 * big, wall);
	vec2 fp = vec2(ax - (half_size.x - 0.35), abs(pos.y) - 3.0);
	float fan = 1.0 - smoothstep(0.15, 1.1 + 0.8 * big2, length(fp * vec2(1.0, 0.7)));
	float patchy = smoothstep(0.78, 0.9, big2) * 0.75 * (1.0 - step(ax, 3.4) * step(abs(pos.y), 1.15));
	float sand = clamp(max(max(drift, fan), patchy) * grime_amount * 1.25, 0.0, 1.0);
	sand *= smoothstep(0.15, 0.45, sand + fine * 0.3);
	float rip = sin((wall + big * 0.7) * 22.0 + fine * 2.0);
	vec3 sc = grime.rgb * (0.88 + 0.2 * fine) * (0.92 + 0.1 * rip) * mix(0.72, 1.0, max(drift, fan));
	c = mix(c, mix(grout.rgb, grime.rgb * 0.6, smoothstep(0.35, 0.75, big2 + fine * 0.3)), gap);
	c = mix(c, sc, sand);
	rough = mix(rough, 0.95, sand);
	gap *= 1.0 - sand;
	crack *= 1.0 - sand;
	c *= 1.0 - crack * 0.5;
	n = normalize(mix(n, vec3(rip * 0.12, 1.0, 0.0), sand));
	// Greyer and darker, so heroes, skeletons and their shots stand out (the first try was
	// twice as bright as the other floors and glowed orange).
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.72) * 0.8;
#elif STYLE == 8
	// The Amethyst Mine (floor 7, version 248): no laid floor but the bare rock of a mine,
	// broken into rough slabs worn smooth, gravel and dust between them and in drifts, thin
	// veins of amethyst glowing in the rock and crystal glints by the walls, and the tracks of
	// the mine carts: iron rails on timber sleepers down the middle of the room, and a spur
	// curving away to a buffer by the right-hand wall.
	vec2 id;
	vec2 vd = cells(pos / 1.6, id);
	r = h(id);
	float pe = (vd.y - vd.x) * 1.6;
	c = vec3(0.25, 0.245, 0.255) * (0.8 + 0.35 * r) * (0.9 + 0.2 * fine) * tint.rgb;
	c *= mix(vec3(1.0), vec3(1.08, 1.02, 0.92), step(0.6, h(id + 4.0)));
	c *= 0.86 + 0.22 * smoothstep(0.0, 0.5, pe);
	float ga = fwidth(pe);
	gap = 1.0 - smoothstep(0.03 - ga, 0.06 + ga, pe);
	rough = 0.85;
	float dust = smoothstep(0.62, 0.85, big2) * grime_amount + (1.0 - smoothstep(0.3, 1.4 + big, wall)) * 0.8;
	vec3 grav = grime.rgb * (0.7 + 0.55 * texture(grain, pos * 1.3).r);
	c = mix(c, grav, clamp(max(gap * 0.85, dust * 0.75), 0.0, 1.0));
	rough = mix(rough, 0.95, dust);
	// Amethyst veins in a few places, glowing softly and slowly.
	float vn = texture(blobs_a, pos * 0.09 + vec2(0.3, 0.7)).r;
	float vein = (1.0 - smoothstep(0.0, 0.008 + fwidth(vn), abs(vn - 0.5))) * smoothstep(0.66, 0.78, big) * (1.0 - dust * 0.8);
	c = mix(c, spores.rgb * 0.3, vein * 0.8);
	em += spores.rgb * vein * (0.25 + 0.2 * sin(TIME * 0.9 + pos.x * 0.7 + pos.y * 0.3)) * spores.a;
	// Crystal glints in the gravel by the walls.
	vec2 gq = pos * 2.4;
	vec2 gqc = floor(gq);
	float gs = h(gqc + 2.7);
	float gd = length(gq - gqc - 0.5 - (vec2(h(gqc + 1.3), h(gqc + 8.1)) - 0.5) * 0.6);
	float glint = (1.0 - smoothstep(0.05, 0.1 + fwidth(gd), gd)) * step(0.82, gs) * (1.0 - smoothstep(0.6, 1.8, wall));
	c = mix(c, spores.rgb * 0.6, glint);
	em += spores.rgb * glint * (0.6 + 0.4 * sin(TIME * (1.5 + gs * 2.0) + gs * 40.0)) * spores.a;
	// The tracks: the main line, and the spur round a circle (centre C, radius 4.1) from the
	// main line at z = -3 to its buffer by the right-hand wall.
	vec4 tk = vec4(0.0);
	float ballast = 0.0;
	if (abs(pos.x) < 1.1) {
		tk = track(pos, fine);
		ballast = 1.0 - smoothstep(0.85, 1.05, abs(pos.x));
	}
	vec2 sc0 = pos - vec2(4.6, -3.0);
	float sR = length(sc0);
	if (sc0.y > -0.1 && sc0.x < 0.3 && abs(sR - 4.1) < 1.1) {
		float th = atan(sc0.y, sc0.x);
		vec4 t2 = track(vec2(sR - 4.1, (3.1415927 - th) * 4.1), fine);
		t2.a *= step(-0.1, sc0.y);
		ballast = max(ballast, (1.0 - smoothstep(0.85, 1.05, abs(sR - 4.1))) * step(0.0, sc0.y));
		if (t2.a > tk.a) tk = t2;
		// The buffer at its end: a heavy timber beam across the track.
		float endb = step(0.12, sc0.x) * (1.0 - step(0.34, sc0.x)) * (1.0 - smoothstep(0.82, 0.86, abs(sR - 4.1)));
		vec3 bw = vec3(0.26, 0.16, 0.09) * (0.8 + 0.4 * fine) * (0.8 + 0.4 * smoothstep(0.34, 0.2, sc0.x));
		tk = mix(tk, vec4(bw, 1.0), endb);
		tk.a *= 1.0 - step(0.34, sc0.x);
	}
	c = mix(c, grav * 0.75, ballast * 0.7);
	c = mix(c, tk.rgb, tk.a);
	rough = mix(rough, 0.55, tk.a);
	gap *= 1.0 - max(ballast, tk.a);
	dust *= 1.0 - tk.a;
	n = normalize(vec3((r - 0.5) * 0.12, 1.0, (h(id + 1.7) - 0.5) * 0.12));
	// A little greyer and darker, so heroes, skeletons and their shots stand out.
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.7);
#elif STYLE == 9
	// The Whispering Library (floor 8, version 249): a floor of oak blocks laid in
	// herringbone, darkened and worn, two old rugs (oxblood with a navy border and a
	// medallion) and, in the middle of the room, a brass circle set into the wood: two rings
	// with letters between them that glow and fade as if the words were being whispered,
	// round an eight-pointed star.
	// Blocks 0.15 m wide and four times as long, at 45 degrees to the room. In the blocks'
	// own grid each diagonal band of 2N squares holds a staircase of N-long blocks lying
	// one way and N-long blocks standing the other.
	const float PW = 0.15;
	const float PN = 4.0;
	vec2 q = vec2(pos.x + pos.y, pos.y - pos.x) * 0.70710678 / PW;
	vec2 qi = floor(q);
	float kb = floor((qi.y - qi.x + PN - 1.0) / (2.0 * PN));
	float qy = q.y - 2.0 * PN * kb;
	float jj = qi.y - 2.0 * PN * kb;
	float along;
	float across;
	vec2 pid;
	bool lying = jj - qi.x <= 0.0;
	if (lying) {
		along = q.x - jj;
		across = qy - jj;
		pid = vec2(jj, kb * 2.0);
	} else {
		along = qy - qi.x - 1.0;
		across = q.x - qi.x;
		pid = vec2(qi.x, kb * 2.0 + 1.0);
	}
	r = h(pid);
	float r2 = h(pid + 13.7);
	vec2 gp = lying ? vec2(q.x * 0.1, q.y * 1.2) : vec2(q.x * 1.2, q.y * 0.1);
	float gr = texture(grain, gp + vec2(r * 7.0, r2 * 5.0)).r;
	c = mix(vec3(0.23, 0.135, 0.07), vec3(0.36, 0.215, 0.115), r) * (0.78 + 0.42 * gr);
	c *= mix(vec3(1.0), vec3(0.92, 0.95, 1.05), step(0.7, r2));
	c *= tint.rgb;
	float ex = min(across, 1.0 - across) * PW;
	float ey = min(along, PN - along) * PW;
	float eaa = fwidth(ex) + fwidth(ey) * 0.5;
	gap = 1.0 - smoothstep(0.004, 0.009 + eaa, min(ex, ey));
	// Each block a little bevelled: its far edges catch the light.
	c *= 1.0 + 0.12 * (1.0 - smoothstep(0.0, 0.03, min(ex, ey)));
	rough = 0.55;
	// Worn and dull in patches, dusty by the walls.
	float wear = smoothstep(0.6, 0.85, big2);
	c = mix(c, c * vec3(1.1, 1.05, 0.95) + 0.025, wear * 0.5);
	rough = mix(rough, 0.85, wear);
	float dusty = (1.0 - smoothstep(0.2, 1.6 + big, wall)) * grime_amount;
	c = mix(c, grime.rgb * (0.8 + 0.4 * fine), dusty * 0.6);
	c = mix(c, grout.rgb, gap);
	// The rugs: one in each half of the room, across it.
	for (int k = 0; k < 2; k++) {
		vec2 rc = vec2(0.0, k == 0 ? -5.7 : 5.5);
		vec2 rp = pos - rc;
		vec2 ra = abs(rp);
		const vec2 RH = vec2(2.35, 1.45);
		float fringe = step(RH.x, ra.x) * (1.0 - step(RH.x + 0.11, ra.x)) * step(ra.y, RH.y - 0.04);
		float tassel = fringe * step(0.45, fract(rp.y / 0.06 + 0.25)) * (1.0 - smoothstep(0.07, 0.11, ra.x - RH.x + 0.03 * fine));
		float inside = step(ra.x, RH.x) * step(ra.y, RH.y);
		if (inside > 0.5) {
			float eb = min(RH.x - ra.x, RH.y - ra.y);
			float baa = fwidth(eb) + 0.003;
			const vec3 OX = vec3(0.26, 0.07, 0.06);
			const vec3 NAVY = vec3(0.05, 0.07, 0.15);
			const vec3 GOLD = vec3(0.5, 0.37, 0.14);
			const vec3 CREAM = vec3(0.55, 0.48, 0.36);
			vec3 rcol = OX * (0.85 + 0.3 * fine);
			// A small woven lattice of diamonds in the field.
			vec2 lp = rp / 0.22;
			float lat = abs(fract(lp.x + lp.y) - 0.5) + abs(fract(lp.x - lp.y) - 0.5);
			rcol *= 0.95 + 0.09 * smoothstep(0.42, 0.5, lat);
			// The medallion: a navy lozenge outlined in gold with a cream rosette inside.
			float lz = ra.x / 1.25 + ra.y / 0.8;
			float laa = fwidth(lz) + 0.004;
			rcol = mix(rcol, NAVY * (0.85 + 0.3 * fine), 1.0 - smoothstep(1.0 - laa, 1.0 + laa, lz));
			rcol = mix(rcol, GOLD, 1.0 - smoothstep(0.02, 0.02 + laa, abs(lz - 1.0)));
			rcol = mix(rcol, GOLD * 0.9, 1.0 - smoothstep(0.015, 0.015 + laa, abs(lz - 0.62)));
			float ros = length(rp * vec2(1.0, 1.25));
			float pet = ros - 0.22 - 0.06 * cos(atan(rp.y, rp.x) * 8.0);
			rcol = mix(rcol, CREAM * (0.85 + 0.3 * fine), 1.0 - smoothstep(-0.01, 0.01, pet));
			rcol = mix(rcol, OX, 1.0 - smoothstep(0.05, 0.07, ros));
			// Corner pieces: a quarter lozenge in each corner of the field.
			vec2 cq = vec2(RH.x - 0.3 - ra.x, RH.y - 0.3 - ra.y);
			float cl = cq.x / 0.8 + cq.y / 0.5;
			rcol = mix(rcol, NAVY * (0.85 + 0.3 * fine), (1.0 - smoothstep(1.0 - laa, 1.0 + laa, cl)) * step(0.0, cq.x) * step(0.0, cq.y));
			// The border: navy with a gold line either side and a row of cream dots.
			float bd = 1.0 - smoothstep(0.3 - baa, 0.3 + baa, eb);
			vec3 bcol = NAVY * (0.85 + 0.3 * fine);
			float along_b = ra.x > RH.x - 0.3 && RH.x - ra.x < RH.y - ra.y ? rp.y : rp.x;
			float dot_b = length(vec2((fract(along_b / 0.16) - 0.5) * 0.16, eb - 0.15)) - 0.035;
			bcol = mix(bcol, CREAM, 1.0 - smoothstep(-0.006, 0.006, dot_b));
			rcol = mix(rcol, bcol, bd);
			rcol = mix(rcol, GOLD, 1.0 - smoothstep(0.012, 0.012 + baa, abs(eb - 0.3)));
			rcol = mix(rcol, GOLD * 0.8, 1.0 - smoothstep(0.01, 0.01 + baa, abs(eb - 0.04)));
			// Worn thin in places, the weave showing pale.
			rcol = mix(rcol, CREAM * 0.55, smoothstep(0.68, 0.8, texture(blobs_a, pos * 0.11 + vec2(0.2 * float(k), 0.4)).r) * 0.5);
			c = mix(c, rcol, inside);
			rough = mix(rough, 0.95, inside);
			gap *= 1.0 - inside;
		}
		c = mix(c, vec3(0.5, 0.45, 0.36) * (0.8 + 0.3 * fine), tassel);
	}
	// The brass circle in the middle: rings at 1.62 and 1.36 m, letters between them, and an
	// eight-pointed star inside, all brass set into the wood.
	float R0 = length(pos);
	if (R0 < 1.75) {
		const vec3 BRASS = vec3(0.55, 0.41, 0.17);
		float raa = fwidth(R0) + 0.003;
		float ring = max(1.0 - smoothstep(0.028, 0.028 + raa, abs(R0 - 1.62)), 1.0 - smoothstep(0.018, 0.018 + raa, abs(R0 - 1.36)));
		ring = max(ring, 1.0 - smoothstep(0.014, 0.014 + raa, abs(R0 - 0.55)));
		// The star: eight points, the long ones on the room's axes.
		float an = atan(pos.y, pos.x);
		float sa = abs(fract(an / 0.78539816 + 0.5) - 0.5) * 0.78539816;
		float tip = mod(floor(an / 0.78539816 + 0.5), 2.0) < 0.5 ? 1.3 : 0.9;
		vec2 sp = vec2(cos(sa), sin(sa)) * R0;
		float star = seg(sp, vec2(0.0), vec2(tip, 0.0)) - 0.012 - 0.1 * max(0.0, 1.0 - sp.x / tip) * step(sp.x, tip);
		float spoke = 1.0 - smoothstep(-0.004, 0.004 + raa, abs(star + 0.012) - 0.012);
		float starfill = 1.0 - smoothstep(-0.004, 0.004 + raa, star);
		c = mix(c, c * 0.72, starfill * (1.0 - spoke));
		// The letters: 36 marks round the band, each a few short strokes of its own.
		float cell = floor((an + 3.1415927) / 6.2831853 * 36.0);
		float ca = (cell + 0.5) / 36.0 * 6.2831853 - 3.1415927;
		vec2 cdir = vec2(cos(ca), sin(ca));
		vec2 cp = vec2(dot(pos, vec2(-cdir.y, cdir.x)), R0 - 1.49);
		float glyph = 9.0;
		for (int g = 0; g < 3; g++) {
			float hg = h(vec2(cell, float(g) + 3.0));
			vec2 a0 = (vec2(h(vec2(cell, float(g))), hg) - 0.5) * vec2(0.13, 0.16);
			vec2 a1 = a0 + vec2(cos(hg * 6.28), sin(hg * 6.28)) * 0.09;
			glyph = min(glyph, seg(cp, a0, a1) - 0.011);
		}
		float letter = (1.0 - smoothstep(-0.003, 0.003 + raa, glyph)) * step(abs(cp.y), 0.11);
		// A whisper runs round the ring, lighting the letters as it passes.
		float wave = pow(0.5 + 0.5 * sin(an * 2.0 - TIME * 0.9), 6.0) + 0.25;
		float brass = max(max(ring, spoke), letter);
		c = mix(c, BRASS * (0.8 + 0.4 * fine), brass);
		rough = mix(rough, 0.35, brass);
		gap *= 1.0 - brass;
		em += spores.rgb * letter * wave * 0.55 * spores.a;
		c = mix(c, mix(BRASS, spores.rgb, 0.5), letter * wave * 0.5);
	}
	n = normalize(vec3((r - 0.5) * 0.05, 1.0, (r2 - 0.5) * 0.05));
	// A little greyer and darker, so heroes, skeletons and their shots stand out.
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.78) * 0.92;
#elif STYLE == 10
	// The Clockwork Foundry (floor 9, version 250): a floor of iron plates 2 m by 1.5 m in
	// staggered rows, riveted along their edges, one in three with a raised diamond tread;
	// rust in patches and dark oil stains. Long grates run down both sides with the furnaces
	// glowing and flickering under them. In the middle a great brass gear is set into the
	// floor, turning slowly, and two copper gears either side of it turn the other way.
	const vec2 PL = vec2(2.0, 1.5);
	float prow = floor(pos.y / PL.y);
	vec2 ps2 = vec2(pos.x / PL.x + 0.5 * mod(prow, 2.0), pos.y / PL.y);
	vec2 pc = floor(ps2);
	vec2 pf = fract(ps2) - 0.5;
	vec2 pe = (0.5 - abs(pf)) * PL;
	float pedge = min(pe.x, pe.y);
	r = h(pc);
	float r2 = h(pc + 13.7);
	c = vec3(0.21, 0.22, 0.24) * (0.82 + 0.3 * r) * (0.88 + 0.24 * fine) * tint.rgb;
	if (r2 > 0.66) {
		// Tread plate: raised diamonds, each row turned the other way.
		vec2 tq = pos / vec2(0.12, 0.12);
		vec2 tr = fract(tq) - 0.5;
		float odd = mod(floor(tq.x) + floor(tq.y), 2.0);
		vec2 tl = odd > 0.5 ? vec2(tr.x + tr.y, tr.x - tr.y) : vec2(tr.x - tr.y, tr.x + tr.y);
		float bump = 1.0 - smoothstep(0.06, 0.1, length(vec2(tl.x * 0.3, tl.y)));
		c *= 0.92 + 0.32 * bump;
	}
	float paa = fwidth(pedge);
	gap = 1.0 - smoothstep(0.012 - paa, 0.02 + paa, pedge);
	c *= 1.0 + 0.14 * (1.0 - smoothstep(0.02, 0.07, pedge));
	float rx = (fract(pos.x / 0.25) - 0.5) * 0.25;
	float ry = (fract(pos.y / 0.25) - 0.5) * 0.25;
	float rv1 = length(vec2(rx, pe.y - 0.08));
	float rv2 = length(vec2(ry, pe.x - 0.08));
	float rvd = min(rv1 + step(pe.x, 0.12) * 9.0, rv2 + step(pe.y, 0.12) * 9.0);
	float rivet = 1.0 - smoothstep(0.022, 0.03, rvd);
	c = mix(c, vec3(0.3, 0.31, 0.33) * (1.0 + 0.4 * smoothstep(0.025, 0.0, rvd)), rivet);
	rough = 0.5;
	// Rust and oil.
	float rust = smoothstep(0.6, 0.82, big) * grime_amount * (0.6 + 0.6 * fine);
	c = mix(c, grime.rgb * (0.7 + 0.5 * fine), clamp(rust, 0.0, 0.7));
	rough = mix(rough, 0.9, rust);
	float oil = smoothstep(0.81, 0.84, big2 + fine * 0.04);
	float sheen = 0.5 + 0.5 * sin(big2 * 140.0 + fine * 6.0);
	c = mix(c, mix(vec3(0.07, 0.06, 0.06), vec3(0.16, 0.13, 0.2), sheen * 0.5), oil * 0.6);
	rough = mix(rough, 0.15, oil);
	// Darker and sooty by the walls.
	c *= mix(0.75, 1.0, smoothstep(0.0, 1.8, wall));
	c = mix(c, grout.rgb, gap);
	// The grates down both sides: iron bars over a pit with the fire glowing in it.
	float gx = abs(pos.x) - 4.25;
	if (abs(gx) < 0.45 && abs(pos.y) < 7.2) {
		float ge = min(0.45 - abs(gx), 7.2 - abs(pos.y));
		float frame = 1.0 - smoothstep(0.06, 0.075, ge);
		float bx = abs(fract(pos.y / 0.14) - 0.5);
		bar = (1.0 - smoothstep(0.16, 0.22, bx)) * (1.0 - frame);
		pit = 1.0 - frame;
		float heat = 0.55 + 0.45 * sin(TIME * 2.3 + pos.y * 0.8) * sin(TIME * 1.1 + pos.y * 0.37);
		vec3 deep = mix(vec3(0.03, 0.015, 0.01), spores.rgb * 0.5, 0.6 + 0.4 * heat);
		c = mix(c, deep, pit * (1.0 - bar));
		c = mix(c, vec3(0.12, 0.12, 0.13) * (0.8 + 0.4 * fine), bar);
		c = mix(c, vec3(0.24, 0.24, 0.26) * (0.85 + 0.3 * fine), frame);
		em += spores.rgb * pit * (1.0 - bar) * (0.35 + 0.5 * heat) * spores.a;
		em += spores.rgb * bar * 0.06 * heat;
		gap = 0.0;
	}
	// The gears: a great brass one in the middle (24 teeth) and a copper one either side
	// (10 teeth) meshing with it, turning the other way, 2.4 times as fast (24 / 10).
	float spin = TIME * 0.12;
	for (int gi = 0; gi < 3; gi++) {
		vec2 gcen = gi == 0 ? vec2(0.0) : vec2(gi == 1 ? -2.22 : 2.22, 0.0);
		float GR = gi == 0 ? 1.5 : 0.62;
		float NT = gi == 0 ? 24.0 : 10.0;
		float ga = gi == 0 ? spin : -spin * 2.4 + 3.1415927 / NT;
		vec2 gp2 = pos - gcen;
		float gr = length(gp2);
		if (gr > GR + 0.3) {
			continue;
		}
		float gan = atan(gp2.y, gp2.x) - ga;
		float tooth = clamp(cos(gan * NT) * 2.6 + 0.2, 0.0, 1.0);
		float outer = GR + 0.12 * tooth;
		float gaa = fwidth(gr) + 0.004;
		float body = 1.0 - smoothstep(outer - gaa, outer + gaa, gr);
		// The rim, the spokes and the hub; the holes between the spokes show the dark pit.
		float rim = smoothstep(GR * 0.72 - gaa, GR * 0.72 + gaa, gr);
		float spokes = gi == 0 ? 6.0 : 4.0;
		float sp = abs(fract(gan * spokes / 6.2831853 + 0.5) - 0.5) * 6.2831853 / spokes * gr;
		float spoke = 1.0 - smoothstep(GR * 0.09 - gaa, GR * 0.09 + gaa, sp);
		float hub = 1.0 - smoothstep(GR * 0.24 - gaa, GR * 0.24 + gaa, gr);
		float metal = body * max(max(rim, spoke), hub);
		float axle = 1.0 - smoothstep(GR * 0.08 - gaa, GR * 0.08 + gaa, gr);
		vec3 gcol = gi == 0 ? vec3(0.56, 0.41, 0.17) : vec3(0.5, 0.26, 0.13);
		gcol *= 0.8 + 0.3 * fine;
		// Lit along the rim's edges and the hub's ring.
		gcol *= 1.0 + 0.25 * (1.0 - smoothstep(0.0, 0.05, abs(gr - GR * 0.72))) + 0.25 * (1.0 - smoothstep(0.0, 0.04, abs(gr - GR * 0.24)));
		// The slot it turns in.
		float slot = 1.0 - smoothstep(GR + 0.2 - gaa, GR + 0.2 + gaa, gr);
		c = mix(c, vec3(0.03, 0.03, 0.035), slot * (1.0 - metal));
		c = mix(c, gcol, metal);
		c = mix(c, vec3(0.1, 0.1, 0.11), axle);
		rough = mix(rough, 0.35, metal);
		gap *= 1.0 - slot;
	}
	n = normalize(vec3((r - 0.5) * 0.04, 1.0, (r2 - 0.5) * 0.04));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.85);
#elif STYLE == 11
	// The Starfall Abyss (floor 10, version 255): the floor is pale moonstone broken into
	// plates that have drifted a little apart, wider and wider towards the walls where the
	// floor crumbles, and through every gap the abyss shows far below: blue dark, a slow
	// nebula and stars, sliding as the view moves because they are deep down. Starlight
	// from below catches the plates' edges. In the middle a star gate is set into the floor:
	// a dark stone ring with twelve silver stars, a window onto a slowly turning spiral of
	// stars, and a silver seal of twelve points drawn across it.
	vec2 id;
	const float PS = 1.45;
	vec2 vd = cells(pos / PS, id);
	r = h(id);
	float r2 = h(id + 13.7);
	float pe = (vd.y - vd.x) * PS * 0.5;
	// How far the plates have drifted apart here: a little in the middle, more by the walls.
	float crumble = 1.0 - smoothstep(0.3, 2.6, wall);
	float gw = 0.05 + 0.035 * smoothstep(0.45, 0.85, big2) + 0.2 * crumble * (0.6 + 0.6 * big);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 par = -wv.xz / max(wv.y, 0.3);
	// The abyss: blue dark, a nebula drifting far down and two layers of stars.
	vec2 np = pos + par * 6.0;
	float neb = texture(blobs_a, np * 0.035 + vec2(TIME * 0.004, 0.2)).r;
	float neb2 = texture(blobs_b, np * 0.05 + vec2(0.4, TIME * 0.003)).r;
	vec3 abyss = vec3(0.004, 0.006, 0.02);
	vec3 abyss_em = vec3(0.01, 0.016, 0.05) + spores.rgb * 0.35 * smoothstep(0.4, 0.85, neb) + vec3(0.3, 0.12, 0.42) * 0.25 * smoothstep(0.5, 0.9, neb2);
	for (int k = 0; k < 2; k++) {
		float depth = k == 0 ? 2.0 : 5.0;
		float cs = k == 0 ? 0.3 : 0.2;
		vec2 sp = (pos + par * depth) / cs + vec2(float(k) * 5.3, float(k) * 2.7);
		vec2 sc = floor(sp);
		vec2 sf = (fract(sp) - 0.5 - (vec2(h(sc + 1.3), h(sc + 2.9)) - 0.5) * 0.6) * cs;
		float on = step(k == 0 ? 0.4 : 0.3, h(sc + 7.1));
		float tw = 0.55 + 0.45 * sin(TIME * (1.0 + 2.5 * h(sc + 3.3)) + h(sc) * 6.283);
		float sz = (k == 0 ? 0.042 : 0.024) * (0.6 + 0.8 * h(sc + 5.5));
		float star = on * tw * (1.0 - smoothstep(0.0, sz, length(sf)));
		vec3 scol = h(sc + 8.8) > 0.85 ? spores2.rgb : vec3(0.85, 0.9, 1.0);
		// (Version 387, review of v383 fix 8: brighter and a few more, over darker plates.)
		abyss_em += scol * star * (k == 0 ? 3.4 : 1.9);
	}
	// The plates: pale moonstone, each its own shade, with faint silver veins.
	float vn = texture(grain, pos * 0.08 + vec2(r * 3.0, r2)).r;
	float vein = 1.0 - smoothstep(0.0, 0.025 + fwidth(vn), abs(vn - 0.5));
	c = vec3(0.16, 0.165, 0.195) * (0.84 + 0.26 * r) * (0.9 + 0.18 * fine) * tint.rgb;
	c = mix(c, vec3(0.38, 0.39, 0.43), vein * 0.15);
	rough = 0.7;
	float g = smoothstep(0.62, 0.9, big + crumble * 0.3) * grime_amount;
	c = mix(c, grime.rgb * (0.8 + 0.4 * fine), g * 0.7);
	rough = mix(rough, 0.9, g);
	// Each plate sinks a little towards its edge, and the edge itself catches starlight.
	c *= 0.82 + 0.18 * smoothstep(gw, gw + 0.25, pe);
	float paa = fwidth(pe) + 0.003;
	float hole = 1.0 - smoothstep(gw - paa, gw + paa, pe);
	float lip = (1.0 - smoothstep(gw, gw + 0.035, pe)) * (1.0 - hole);
	em += spores.rgb * lip * 0.24;
	// A few plates near the walls have fallen away altogether.
	float gone = step(0.72, h(id + 21.7)) * step(wall, 1.1) * step(0.5, half_size.y - abs(pos.y) - 1.2);
	hole = max(hole, gone);
	// The star gate in the middle of the room.
	float gr = length(pos);
	if (gr < 1.95) {
		float gaa = fwidth(gr) + 0.004;
		float disc = 1.0 - smoothstep(1.85 - gaa, 1.85 + gaa, gr);
		vec3 ring = vec3(0.13, 0.13, 0.17) * (0.85 + 0.3 * fine);
		c = mix(c, ring, disc);
		hole *= 1.0 - disc;
		lip *= 1.0 - disc;
		rough = mix(rough, 0.45, disc);
		float silver_l = max(1.0 - smoothstep(0.012, 0.012 + gaa, abs(gr - 1.78)), 1.0 - smoothstep(0.016, 0.016 + gaa, abs(gr - 1.26)));
		float ang = atan(pos.y, pos.x);
		// Twelve stars round the ring, each a four-pointed sparkle, and a tick between each.
		float sa = (fract(ang * 12.0 / 6.2831853 + 0.5) - 0.5) * 6.2831853 / 12.0;
		vec2 sl = vec2(sa * gr, gr - 1.52);
		float spark = min(abs(sl.x) * 4.0 + abs(sl.y), abs(sl.y) * 4.0 + abs(sl.x));
		float sstar = 1.0 - smoothstep(0.075, 0.075 + gaa * 3.0, spark);
		float tick_a = (fract(ang * 12.0 / 6.2831853) - 0.5) * 6.2831853 / 12.0 * gr;
		float tick = (1.0 - smoothstep(0.008, 0.008 + gaa, abs(tick_a))) * step(1.62, gr) * step(gr, 1.74);
		vec3 silver = vec3(0.62, 0.66, 0.78);
		c = mix(c, silver, max(silver_l, tick) * disc);
		c = mix(c, vec3(0.9, 0.92, 1.0), sstar);
		em += spores.rgb * sstar * 0.5 * (0.75 + 0.25 * sin(TIME * 1.5 + ang * 3.0));
		em += spores.rgb * silver_l * 0.06;
		// The window: the abyss under glass, with a spiral of stars turning slowly in it.
		float win = 1.0 - smoothstep(1.22 - gaa, 1.22 + gaa, gr);
		if (win > 0.0) {
			float sa2 = ang + TIME * 0.06;
			float arms = pow(0.5 + 0.5 * sin(2.0 * sa2 - log(max(gr, 0.05)) * 4.5), 3.0);
			float fall = exp(-gr * 1.6);
			vec3 gal = (mix(spores.rgb, vec3(0.75, 0.45, 1.0), 0.35) * arms * fall * 1.1 + vec3(1.0, 0.92, 0.8) * exp(-gr * gr * 10.0) * 0.7);
			float dust = smoothstep(0.55, 0.95, texture(grain, vec2(gr * 0.6, sa2 * 0.5) + par * 0.05).r) * arms * fall;
			gal += vec3(0.9, 0.92, 1.0) * dust * 0.9;
			c = mix(c, abyss, win);
			em += (gal + abyss_em * 0.5) * win;
			rough = mix(rough, 0.08, win);
			// The seal: a twelve-pointed star of silver lines across the glass.
			float seal = 8.0;
			for (int si = 0; si < 12; si++) {
				float a0 = float(si) * 0.5235988;
				float a1 = a0 + 5.0 * 0.5235988;
				seal = min(seal, seg(pos, vec2(cos(a0), sin(a0)) * 1.2, vec2(cos(a1), sin(a1)) * 1.2));
			}
			float sline = (1.0 - smoothstep(0.01, 0.01 + gaa, seal)) * win;
			c = mix(c, silver * 0.8, sline);
			em = mix(em, spores.rgb * 0.15, sline);
		}
	}
	c = mix(c, abyss, hole);
	em = em * (1.0 - hole) + abyss_em * hole;
	rough = mix(rough, 0.95, hole);
	gap = 0.0;
	n = normalize(vec3((r - 0.5) * 0.07, 1.0, (r2 - 0.5) * 0.07));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.85);
#elif STYLE == 12
	// The Daily Crypt's Sundial Court (version 396): the whole floor is one great sundial of
	// honey limestone, laid in rings round the middle of the room. A brass sun sits in the
	// middle, a dark ring with twelve brass hour marks lies round it, and a brass hand points
	// at the hour (the day's first floor is dawn, its last is dusk); the mark it points at
	// glows. The day's weather lies on the stone: rain, blown sand, petals or snow.
	float rad = length(pos);
	float ang = atan(pos.y, pos.x);
	float px = fwidth(pos.x) + fwidth(pos.y);
	const float RING = 1.15;
	float ri = floor(rad / RING);
	float nseg = max(6.0, ri * 6.0 + 3.0);
	float sa = (ang + 3.14159265) / 6.2831853 * nseg + floor(h(vec2(ri, 4.1)) * 8.0) * 0.125;
	vec2 bid = vec2(ri, mod(floor(sa), nseg));
	r = h(bid);
	float r2 = h(bid + 13.7);
	float fr = fract(rad / RING);
	float er = min(fr, 1.0 - fr) * RING;
	float fa = fract(sa);
	float ea = min(fa, 1.0 - fa) / nseg * 6.2831853 * max(rad, 0.3);
	float edge = min(er, ea);
	vec3 honey = vec3(0.27, 0.25, 0.215) * (0.84 + 0.3 * r) * (0.9 + 0.2 * fine);
	honey *= mix(vec3(1.0), vec3(1.06, 0.99, 0.9), step(0.6, r2));
	vec3 teal = vec3(0.07, 0.13, 0.17) * (0.85 + 0.3 * r) * (0.9 + 0.2 * fine);
	float hour_ring = step(2.5, ri) * (1.0 - step(3.5, ri));
	float dark_ring = max(hour_ring, step(6.5, ri) * (1.0 - step(7.5, ri)));
	c = mix(honey, teal, dark_ring) * tint.rgb;
	rough = mix(0.8, 0.5, dark_ring);
	// Worn paler in patches, dusty by the walls.
	c *= 1.0 + 0.12 * smoothstep(0.62, 0.85, big2);
	float dusty = (1.0 - smoothstep(0.2, 1.8 + big, wall)) * grime_amount;
	c = mix(c, grime.rgb * (0.8 + 0.4 * fine), dusty * 0.5);
	gap = 1.0 - smoothstep(0.014, 0.022 + px, edge);
	c *= 1.0 + 0.1 * (1.0 - smoothstep(0.02, 0.09, edge));
	c = mix(c, grout.rgb, gap);
	vec3 brass = vec3(0.34, 0.27, 0.14) * (0.8 + 0.4 * fine);
	// A brass line inlaid either side of the two dark rings.
	float bl = min(min(abs(rad - 3.0 * RING), abs(rad - 4.0 * RING)), min(abs(rad - 7.0 * RING), abs(rad - 8.0 * RING)));
	float inlay = 1.0 - smoothstep(0.03, 0.04 + px, bl);
	// The twelve hour marks: a diamond at each quarter, one or two strokes between.
	float hs = (ang + 3.14159265) / 6.2831853 * 12.0 + 0.5;
	float sec = mod(floor(hs), 12.0);
	float la = (fract(hs) - 0.5) / 12.0 * 6.2831853 * rad;
	float lr = rad - 3.5 * RING;
	float cnt = mod(sec, 3.0);
	float mark = 0.0;
	if (cnt < 0.5) {
		float dm = abs(la) + abs(lr);
		mark = (1.0 - smoothstep(0.3, 0.31 + px, dm)) * smoothstep(0.2, 0.21 + px, dm) + (1.0 - smoothstep(0.1, 0.11 + px, dm));
	} else {
		float u = la / 0.19 + (cnt - 1.0) * 0.5;
		float kk = clamp(floor(u + 0.5), 0.0, cnt - 1.0);
		mark = (1.0 - smoothstep(0.04, 0.05 + px, abs(u - kk) * 0.19)) * (1.0 - smoothstep(0.32, 0.33 + px, abs(lr)));
	}
	mark *= hour_ring;
	// The hand: from the sun out to the hour ring, with a short tail behind.
	float kf = 1.0 + hour * 4.0;
	float th = -3.14159265 + kf * 0.5235988;
	vec2 hd = vec2(cos(th), sin(th));
	float along = dot(pos, hd);
	float across = abs(dot(pos, vec2(-hd.y, hd.x)));
	float hw = along > 0.0 ? mix(0.15, 0.03, clamp(along / 3.25, 0.0, 1.0)) : 0.11;
	float span = step(-0.95, along) * (1.0 - smoothstep(3.25, 3.27 + px, along));
	float hand = (1.0 - smoothstep(hw, hw + 0.01 + px, across)) * span;
	float hand_edge = (1.0 - smoothstep(hw + 0.035, hw + 0.045 + px, across)) * span * (1.0 - hand);
	float lit = mark * (1.0 - step(0.5, abs(sec - kf)));
	c = mix(c, brass, max(inlay, mark));
	if (rad < RING) {
		// The sun: a dark disc, sixteen brass rays (long and short in turn) and a brass face.
		c = vec3(0.07, 0.115, 0.13) * (0.9 + 0.2 * fine);
		float s16 = (ang + 3.14159265) / 6.2831853 * 16.0 + 0.5;
		float rf = abs(fract(s16) - 0.5);
		float len = mod(floor(s16), 2.0) < 0.5 ? 1.04 : 0.84;
		float rw = clamp((len - rad) / (len - 0.5), 0.0, 1.0) * 0.4;
		float aw = min(px * 16.0 / (6.2831853 * max(rad, 0.1)), 0.1);
		float ray = (1.0 - smoothstep(rw - aw, rw + aw, rf)) * step(0.5, rad) * step(rad, len);
		float disc = 1.0 - smoothstep(0.54, 0.55 + px, rad);
		c = mix(c, brass * 1.1, max(ray, disc));
		c = mix(c, brass * 0.45, 1.0 - smoothstep(0.014, 0.022 + px, abs(rad - 0.42)));
		c = mix(c, brass, 1.0 - smoothstep(0.03, 0.04 + px, abs(rad - RING + 0.05)));
		em += vec3(1.0, 0.7, 0.25) * disc * 0.06;
		gap = 0.0;
		rough = 0.45;
	}
	c = mix(c, vec3(0.06, 0.045, 0.02), hand_edge * 0.8);
	c = mix(c, vec3(0.44, 0.35, 0.18) * (0.85 + 0.3 * fine), hand);
	c = mix(c, vec3(0.3, 0.21, 0.07), (1.0 - smoothstep(0.1, 0.11 + px, rad)));
	em += vec3(1.0, 0.68, 0.22) * lit * (0.28 + 0.1 * sin(TIME * 2.0));
	rough = mix(rough, 0.35, max(max(inlay, mark), hand));
	n = normalize(vec3((r - 0.5) * 0.06, 1.0, (r2 - 0.5) * 0.06));
	if (weather > 0.5 && weather < 1.5) {
		// Rain: wet stone, and rings where the drops land.
		c *= 0.8;
		rough = mix(rough, 0.14, 0.8);
		vec2 dq = pos * 1.7;
		vec2 di = floor(dq);
		float dr = h(di + 2.2);
		float dt = TIME * (0.45 + 0.5 * dr) + dr * 7.0;
		vec2 dp = di + 0.5 + (vec2(h(di + 5.1 + floor(dt)), h(di + 8.7 + floor(dt))) - 0.5) * 0.6;
		float dl = length(dq - dp) / 1.7;
		float ft = fract(dt);
		float ring = (1.0 - smoothstep(0.0, 0.022 + px, abs(dl - ft * 0.26))) * (1.0 - ft);
		c += vec3(0.55, 0.52, 0.42) * ring * 0.4;
	} else if (weather > 1.5 && weather < 2.5) {
		// Blown sand: long drifts lying across the court, thicker by the walls.
		float st = texture(blobs_a, vec2(pos.x * 0.03 + TIME * 0.004, pos.y * 0.16)).r;
		float drift = smoothstep(0.52, 0.7, st + (1.0 - smoothstep(0.0, 2.5, wall)) * 0.25);
		c = mix(c, vec3(0.4, 0.31, 0.19) * (0.85 + 0.3 * fine), drift * 0.42);
		rough = mix(rough, 0.95, drift);
	} else if (weather > 2.5 && weather < 3.5) {
		// Petals lying where they fell.
		vec2 pid;
		vec2 pv = cells(pos * 2.4, pid);
		// (In drifts: thick where the wind left them, few elsewhere.)
		float heap = smoothstep(0.45, 0.7, big2 + (1.0 - smoothstep(0.0, 2.0, wall)) * 0.3);
		float pet = (1.0 - smoothstep(0.1, 0.14 + px * 2.4, pv.x)) * step(mix(0.88, 0.3, heap), h(pid + 3.3));
		c = mix(c, mix(vec3(0.6, 0.27, 0.37), vec3(0.72, 0.47, 0.52), h(pid + 9.0)), pet * 0.6);
	} else if (weather > 3.5) {
		// Snow: lying in patches, deeper by the walls.
		// (Banked against the walls and lying in the joints between the stones, with a few
		// thin patches: blotches all over the court read as clouds, not snow.)
		float sn = smoothstep(0.4, 0.5, (1.0 - smoothstep(0.0, 2.2, wall)) * 0.6 + 0.25 * big2 + 0.1 * fine);
		sn = max(sn, (1.0 - smoothstep(0.03, 0.07 + 0.05 * fine, er)) * step(0.5, h(bid + 21.0)) * 0.7);
		c = mix(c, vec3(0.47, 0.5, 0.56) * (0.9 + 0.2 * fine), sn * 0.85);
		rough = mix(rough, 0.95, sn);
		gap *= 1.0 - sn;
	}
#elif STYLE == 13
	// The Bluefire Catacomb (floor 12 and its returns, version 396): the fire has burned so
	// hot that the floor is black glass: big three-sided plates of obsidian, each tilted its
	// own way so they catch the light differently, some chipped in shell-shaped ripples, with
	// the blue fire showing in the joints. In the middle a round iron grate lies over the
	// furnace, the fire rolling under its bars.
	float px = fwidth(pos.x) + fwidth(pos.y);
	const float TS = 1.7;
	vec2 q = vec2(pos.x - pos.y * 0.57735, pos.y * 1.1547005) / TS;
	vec2 qi = floor(q);
	vec2 qf = fract(q);
	float upper = step(1.0, qf.x + qf.y);
	vec3 bary = upper > 0.5 ? vec3(1.0 - qf.x, 1.0 - qf.y, qf.x + qf.y - 1.0) : vec3(qf.x, qf.y, 1.0 - qf.x - qf.y);
	// (v439, 12-critic review fix 10: the even grid of triangles with every joint glowing
	// read as a debug room. Now about half the pairs are one four-sided plate, and the fire
	// in the joints comes and goes in patches.)
	float merged = step(0.45, h(qi + 7.1));
	vec2 tid = vec2(qi.x * 2.0 + upper * (1.0 - merged), qi.y);
	r = h(tid);
	float r2 = h(tid + 13.7);
	float edge = min(min(bary.x, bary.y), mix(bary.z, 1.0, merged)) * TS * 0.8660254;
	c = vec3(0.07, 0.052, 0.048) * (0.72 + 0.56 * r) * (0.92 + 0.16 * fine);
	c *= mix(vec3(1.0), vec3(1.15, 0.9, 0.82), step(0.66, r2));   // (v409: warm, some plates scorched red)
	rough = mix(0.34, 0.6, step(0.75, r2));
	vec2 vq = qi + upper;
	vec2 vw = vec2(vq.x + vq.y * 0.5, vq.y * 0.8660254) * TS;
	float vdist = length(pos - vw);
	c *= 1.0 + 0.14 * sin(vdist * 24.0) * (1.0 - smoothstep(0.15, 0.8, vdist)) * step(0.6, h(tid + 5.5));
	gap = 1.0 - smoothstep(0.012, 0.02 + px, edge);
	float bev = (1.0 - smoothstep(0.02, 0.075, edge)) * (1.0 - gap);
	c += vec3(0.07, 0.04, 0.03) * bev * (0.3 + 0.9 * r2) * smoothstep(0.0, 0.3, 1.0 - max(bary.x, max(bary.y, bary.z)));
	float ash = (1.0 - smoothstep(0.2, 1.6 + big, wall)) * grime_amount;
	c = mix(c, vec3(0.05, 0.05, 0.055) * (0.8 + 0.4 * fine), ash * 0.5);
	rough = mix(rough, 0.9, ash * 0.6);
	c = mix(c, vec3(0.02, 0.008, 0.004), gap);
	float hotj = 0.15 + 1.25 * smoothstep(0.35, 0.75, texture(blobs_b, pos * 0.07).r);
	em += (seam.a > 0.0 ? seam.rgb : vec3(1.0, 0.36, 0.08)) * gap * 0.13 * hotj;   // (v409: joints red-hot; v439: in patches, not every line alike)
	n = normalize(vec3((r - 0.5) * 0.14, 1.0, (r2 - 0.5) * 0.14));
	float rad = length(pos);
	if (rad < 1.75) {
		float ang = atan(pos.y, pos.x);
		float outer = smoothstep(1.3, 1.31 + px, rad);
		float collar = outer * (1.0 - smoothstep(1.7, 1.71 + px, rad));
		float inside = 1.0 - outer;
		float sp = abs(fract((ang + 3.14159265) / 6.2831853 * 8.0) - 0.5) * 0.7853982 * rad;
		float spoke = 1.0 - smoothstep(0.045, 0.055 + px, sp);
		float hoops = 1.0 - smoothstep(0.04, 0.05 + px, min(abs(rad - 0.45), abs(rad - 0.9)));
		bar = max(max(spoke, hoops), 1.0 - smoothstep(0.13, 0.14 + px, rad)) * inside;
		pit = inside;
		vec3 iron = vec3(0.13, 0.135, 0.15) * (0.75 + 0.5 * fine);
		c = mix(c, iron * (0.85 + 0.3 * smoothstep(1.3, 1.7, rad)), collar);
		float rv = length(vec2((fract((ang + 3.14159265) / 6.2831853 * 16.0) - 0.5) * 0.3926991 * rad, rad - 1.5));
		c = mix(c, iron * 1.9, (1.0 - smoothstep(0.045, 0.06 + px, rv)) * collar);
		c = mix(c, vec3(0.008, 0.01, 0.018), inside);
		c = mix(c, iron * 1.2, bar);
		float fl = texture(blobs_b, pos * 0.3 + vec2(TIME * 0.05, -TIME * 0.08)).r;
		float fl2 = texture(grain, pos * 0.35 - vec2(TIME * 0.11, TIME * 0.04)).r;
		vec3 fire = seam.a > 0.0 ? seam.rgb : vec3(0.15, 0.5, 1.0);
		em += fire * inside * (1.0 - bar) * (0.12 + smoothstep(0.35, 0.8, fl * 0.6 + fl2 * 0.6) * 0.7);
		gap *= 1.0 - step(rad, 1.71);
		rough = mix(rough, 0.5, max(collar, inside));
		n = mix(n, vec3(0.0, 1.0, 0.0), max(collar, inside));
	}
#elif STYLE == 14
	// The Lantern Rooftops (the New Year event): a slate terrace, a gold key border, glazed
	// half-round tiles from its edge to the walls, and in the middle a dragon of bone inlaid
	// round a glowing pearl.
	const vec2 TER = vec2(4.55, 8.6);
	const vec3 GOLD = vec3(0.6, 0.42, 0.15);
	float px = max(fwidth(pos.x), fwidth(pos.y));
	vec2 ap = abs(pos);
	float over = max(ap.x - TER.x, ap.y - TER.y);
	// slate slabs in a running bond, a few with a carved cloud
	vec2 sp = pos / vec2(1.3, 0.86);
	sp.x += 0.5 * mod(floor(sp.y), 2.0);
	vec2 cell = floor(sp);
	vec2 sf = (fract(sp) - 0.5) * vec2(1.3, 0.86);
	vec2 se = vec2(0.65, 0.43) - abs(sf);
	float edge = min(se.x, se.y);
	r = h(cell);
	float r2 = h(cell + 13.7);
	c = mix(vec3(0.155, 0.185, 0.27), vec3(0.2, 0.21, 0.29), r) * (0.84 + 0.3 * fine) * (0.9 + 0.2 * big);
	c *= mix(vec3(1.0), patch_tint.rgb * 0.86, smoothstep(0.55, 0.8, big2));
	gap = 1.0 - smoothstep(0.014, 0.024 + px, edge);
	c *= 1.0 + 0.2 * (1.0 - smoothstep(0.02, 0.07, se.y)) * step(sf.y, 0.0) - 0.2 * (1.0 - smoothstep(0.02, 0.07, se.y)) * step(0.0, sf.y);
	c = mix(c, grout.rgb, gap);
	rough = mix(0.62, patch_rough, smoothstep(0.5, 0.75, big2));   // (night dew: the slate shines a little)
	n = normalize(vec3((r - 0.5) * 0.06, 1.0, (r2 - 0.5) * 0.06));
	// The key border.
	float bi = -over;
	if (bi > 0.0 && bi < 0.46) {
		bool sidew = ap.x - TER.x > ap.y - TER.y;
		float al = sidew ? pos.y : pos.x;
		c = vec3(0.075, 0.085, 0.13) * (0.85 + 0.3 * fine);
		gap = 0.0;
		vec2 k = vec2(floor(fract(al / 0.42) * 7.0), floor((bi - 0.08) / 0.06));
		float on = 0.0;
		if (k.y >= 0.0 && k.y <= 4.0) {
			// a square spiral, joined to the next along its foot
			on = k.y == 0.0 ? 1.0 : on;
			on = (k.x == 0.0) ? 1.0 : on;
			on = (k.y == 4.0 && k.x <= 5.0) ? 1.0 : on;
			on = (k.x == 5.0 && k.y >= 2.0) ? 1.0 : on;
			on = (k.y == 2.0 && k.x >= 2.0 && k.x <= 5.0) ? 1.0 : on;
		}
		on *= 1.0 - smoothstep(0.03, 0.07, px);
		on = max(on, 1.0 - smoothstep(0.012, 0.018 + px, min(abs(bi - 0.03), abs(bi - 0.43))));
		c = mix(c, GOLD * (0.7 + 0.5 * fine), on * 0.85);
		rough = mix(0.5, 0.35, on);
	}
	// Glazed roof tiles past the border.
	if (over > 0.0) {
		bool sidew = ap.x - TER.x > ap.y - TER.y;
		float al = (sidew ? pos.y : pos.x) / 0.36;
		float run = (sidew ? ap.x : ap.y) / 0.44;
		float ti = floor(al);
		float tc = fract(al) - 0.5;
		float ri = floor(run);
		float rf = fract(run);
		float crest = sqrt(max(1.0 - tc * tc * 5.6, 0.0));
		vec3 jade = vec3(0.07, 0.185, 0.185) * (0.75 + 0.5 * h(vec2(ti, ri + (sidew ? 0.0 : 50.0))));
		jade = mix(jade, vec3(0.09, 0.13, 0.2), step(0.8, h(vec2(ti + 3.0, ri))));
		c = jade * (0.3 + 0.9 * crest) * (0.85 + 0.3 * fine);
		c += vec3(0.12, 0.2, 0.2) * (1.0 - smoothstep(0.0, 0.1, abs(tc + 0.15))) * 0.6;
		c *= 1.0 - 0.6 * (1.0 - smoothstep(0.0, 0.16, rf)) * step(0.05, crest);   // the next tile's shade
		c += jade * 0.7 * smoothstep(0.86, 0.97, rf) * crest;   // and this one's lip
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.1, over));
		gap = 0.0;
		rough = 0.36;
		n = sidew ? normalize(vec3(0.0, 1.0, tc * 1.1)) : normalize(vec3(tc * 1.1, 1.0, 0.0));
		r = 0.5;
	}
	// The dragon in the middle.
	float rad = length(pos);
	if (rad < 2.4 && ledge < 0.5) {
		float ang = atan(pos.y, pos.x);
		float t = ang / 6.2831853 + 0.5;
		float inside = 1.0 - smoothstep(2.26, 2.27 + px, rad);
		vec3 d = vec3(0.05, 0.062, 0.115) * (0.8 + 0.4 * fine);
		// clouds: scrolls of thin gold on the dark
		vec2 cq = vec2(ang * 5.0 / 6.2831853 * 3.0, rad * 2.2);
		vec2 cf = vec2(fract(cq.x) - 0.5, fract(cq.y + 0.5 * mod(floor(cq.x), 2.0)) - 0.5);
		float swirl = abs(fract(length(cf) * 5.0 - atan(cf.y, cf.x) / 6.2831853) - 0.5) * 0.2;
		d = mix(d, GOLD * 0.42, (1.0 - smoothstep(0.02, 0.035 + px, swirl)) * (1.0 - smoothstep(0.3, 0.42, length(cf))) * 0.55);
		// rim
		float rimd = min(abs(rad - 2.22), abs(rad - 1.98));
		d = mix(d, GOLD * (0.8 + 0.4 * fine), 1.0 - smoothstep(0.018, 0.026 + px, rimd));
		vec2 rk = vec2(floor(fract(t * 32.0) * 7.0), floor((rad - 2.02) / 0.034));
		if (rad > 2.02 && rad < 2.19) {
			float on = (rk.y == 0.0 || rk.x == 0.0 || (rk.y == 4.0 && rk.x <= 5.0) || (rk.x == 5.0 && rk.y >= 2.0) || (rk.y == 2.0 && rk.x >= 2.0 && rk.x <= 5.0)) ? 1.0 : 0.0;
			d = mix(d, GOLD * 0.75, on * (1.0 - smoothstep(0.012, 0.03, px)) * 0.8);
		}
		// its body: links of bone strung round, waving, thinner to the tail
		float r0 = 1.33 + 0.17 * sin(t * 6.2831853 * 3.0 + 0.6);
		float w = mix(0.035, 0.16, smoothstep(0.08, 0.5, t));
		float dv = (rad - r0) * 0.9;
		float su = (fract(t * 38.0) - 0.5) * 0.2;
		float body = step(0.075, t) * step(t, 0.9);
		vec3 ivory = vec3(0.56, 0.5, 0.4);
		// flames along its back
		float fl = (fract(t * 19.0) - 0.5) * 0.42;
		float spk = abs(fl + dv * 0.4) - 0.085 * clamp(1.0 - (dv - w * 0.7) / (w * 1.5 + 0.05), 0.0, 1.0);
		float fin = (1.0 - smoothstep(-px, px, spk)) * step(w * 0.6, dv) * step(dv, w * 2.4 + 0.05) * body;
		d = mix(d, mix(vec3(0.5, 0.09, 0.05), vec3(0.62, 0.34, 0.1), clamp((dv - w) / (w * 1.4), 0.0, 1.0)), fin);
		float link = length(max(abs(vec2(su, dv)) - vec2(0.045, w * 0.55), 0.0)) - w * 0.32;
		float lk = (1.0 - smoothstep(-px, px, link)) * body;
		d = mix(d, vec3(0.02, 0.02, 0.035), (1.0 - smoothstep(0.02, 0.045, link)) * body * 0.8);
		d = mix(d, ivory * (0.62 + 0.5 * smoothstep(-w, w * 0.6, dv)), lk);
		d = mix(d, vec3(0.42, 0.06, 0.045), (1.0 - smoothstep(w * 0.22, w * 0.22 + px, abs(dv))) * lk);
		// its legs
		for (int i = 0; i < 4; i++) {
			float la = -3.14159265 + 6.2831853 * (i < 2 ? 0.36 : 0.7) + (i % 2 == 0 ? 0.0 : 0.03);
			float so = i % 2 == 0 ? 1.0 : -1.0;
			vec2 rd = vec2(cos(la), sin(la));
			vec2 tg = vec2(-rd.y, rd.x);
			float lr = 1.33 + 0.17 * sin((la / 6.2831853 + 0.5) * 18.8495559 + 0.6);
			vec2 a = rd * (lr + so * 0.1);
			vec2 b = rd * (lr + so * 0.3) - tg * 0.13;
			vec2 e = b + rd * so * 0.07 + tg * 0.2;
			float lg = min(seg(pos, a, b) - 0.045, seg(pos, b, e) - 0.032);
			lg = min(lg, min(seg(pos, e, e + tg * 0.12 + rd * so * 0.05) - 0.014, min(seg(pos, e, e + tg * 0.13 - rd * so * 0.03) - 0.014, seg(pos, e, e + rd * so * 0.12) - 0.014)));
			d = mix(d, vec3(0.02, 0.02, 0.035), 1.0 - smoothstep(0.012, 0.03, lg));
			d = mix(d, ivory * 0.9, 1.0 - smoothstep(-px, px, lg));
		}
		// its head, turned in to the pearl
		vec2 hp = pos - vec2(-1.33, -0.62);
		hp = vec2(dot(hp, vec2(0.5, -0.866)), dot(hp, vec2(0.866, 0.5)));   // x forward, y to the pearl
		float hd = length(hp * vec2(0.8, 1.0)) - 0.185;
		hd = min(hd, seg(hp, vec2(0.1, 0.03), vec2(0.42, 0.06)) - 0.085);
		hd = min(hd, seg(hp, vec2(0.0, 0.12), vec2(0.3, 0.235)) - 0.042);
		float hx = min(seg(hp, vec2(-0.05, -0.12), vec2(-0.25, -0.26)), seg(hp, vec2(-0.25, -0.26), vec2(-0.45, -0.24))) - 0.03;
		hx = min(hx, seg(hp, vec2(-0.25, -0.26), vec2(-0.3, -0.4)) - 0.022);
		float mane = 9.0;
		for (int i = 0; i < 5; i++) {
			float ma = 2.2 + float(i) * 0.42;
			vec2 md = vec2(cos(ma), sin(ma));
			vec2 mp = hp - md * 0.1;
			float ml = dot(mp, md);
			mane = min(mane, max(abs(dot(mp, vec2(-md.y, md.x)) - 0.05 * sin(ml * 9.0)) - 0.06 * clamp(1.0 - ml / 0.42, 0.0, 1.0), -ml));
		}
		d = mix(d, vec3(0.52, 0.2, 0.06), 1.0 - smoothstep(-px, px, mane));
		d = mix(d, vec3(0.02, 0.02, 0.035), 1.0 - smoothstep(0.015, 0.04, min(hd, hx)));
		d = mix(d, GOLD, 1.0 - smoothstep(-px, px, hx));
		d = mix(d, ivory * (0.85 + 0.25 * smoothstep(0.1, -0.12, hp.y)), 1.0 - smoothstep(-px, px, hd));
		d = mix(d, vec3(0.03, 0.02, 0.03), 1.0 - smoothstep(0.012, 0.012 + px, abs(hp.y - 0.13 - hp.x * 0.12) + 0.05 * step(hp.x, 0.05)));
		float eye = 1.0 - smoothstep(0.04, 0.045 + px, length(hp - vec2(0.05, -0.01)));
		d = mix(d, vec3(0.9, 0.42, 0.1), eye);
		float whisk = abs(hp.y - 0.02 - 0.1 * sin((hp.x - 0.4) * 9.0)) - 0.011;
		d = mix(d, GOLD, (1.0 - smoothstep(-px, px, whisk)) * step(0.4, hp.x) * step(hp.x, 0.85));
		// the pearl
		float pr = 0.5 + 0.5 * sin(TIME * 1.1);
		float pearl = 1.0 - smoothstep(0.3, 0.31 + px, rad);
		float pf = 0.31 + 0.13 * pow(0.5 + 0.5 * sin(ang * 5.0 + TIME * 0.7 + rad * 5.0), 2.0);
		float pfl = (1.0 - smoothstep(pf - 0.02, pf + px, rad)) * (1.0 - pearl);
		d = mix(d, vec3(0.55, 0.2, 0.06), pfl);
		d = mix(d, vec3(0.62, 0.5, 0.34) * (1.0 - 0.45 * smoothstep(0.0, 0.32, length(pos + vec2(0.08, 0.1)))), pearl);
		em += vec3(1.0, 0.5, 0.18) * ((pearl * 0.24 + pfl * 0.12) * (0.75 + 0.35 * pr) + eye * 0.5 + (1.0 - smoothstep(0.2, 1.0, rad)) * 0.05 * (0.7 + 0.3 * pr));
		c = mix(c, d, inside);
		gap *= 1.0 - inside;
		rough = mix(rough, 0.45, inside);
		n = mix(n, vec3(0.0, 1.0, 0.0), inside);
	}
#else
	// Slabs 1.8 m wide and 1.3 m deep, each row shifted sideways by its own amount.
	const vec2 SLAB = vec2(1.8, 1.3);
	float row = floor(pos.y / SLAB.y);
	vec2 s = vec2(pos.x / SLAB.x + h(vec2(row, 3.7)), pos.y / SLAB.y);
	vec2 cell = floor(s);
	vec2 f = fract(s) - 0.5;
	vec2 e = (0.5 - abs(f)) * SLAB;
	float edge = min(e.x, e.y);
	r = h(cell);
	float r2 = h(cell + 13.7);
	c = vec3(0.37, 0.34, 0.39) * (0.86 + 0.26 * r) * (0.92 + 0.16 * fine);
	c *= mix(vec3(1.0), vec3(1.07, 1.0, 0.9), step(0.6, r2));
	c *= tint.rgb;
	float g = smoothstep(0.6, 0.9, big + (1.0 - smoothstep(0.0, 2.0, wall)) * 0.3) * grime_amount;
	c = mix(c, grime.rgb * (0.8 + 0.4 * fine), g);
	float p = smoothstep(0.62, 0.82, big2);
	c *= mix(vec3(1.0), patch_tint.rgb, p * 0.7);
	rough = mix(0.82, patch_rough, p);
	float aa = fwidth(edge);
	gap = 1.0 - smoothstep(0.022 - aa, 0.022 + aa, edge);
	// About one slab in three has a crack: a wobbly line across its middle.
	float a = r2 * 3.1416;
	vec2 dir = vec2(cos(a), sin(a));
	float off = dot(f, vec2(-dir.y, dir.x)) + 0.035 * sin(dot(f, dir) * 13.0 + r * 30.0);
	crack = (1.0 - smoothstep(0.0, 0.014 + fwidth(off), abs(off))) * step(0.66, r)
		* (1.0 - smoothstep(0.25, 0.45, abs(dot(f, dir))));
	// Far and left edges catch the light, near and right fall into shadow.
	float rim_hi = max((1.0 - smoothstep(0.03, 0.11, e.y)) * step(f.y, 0.0), (1.0 - smoothstep(0.03, 0.11, e.x)) * step(f.x, 0.0));
	float rim_lo = max((1.0 - smoothstep(0.03, 0.13, e.y)) * step(0.0, f.y), (1.0 - smoothstep(0.03, 0.13, e.x)) * step(0.0, f.x));
	c *= 1.0 + 0.22 * rim_hi - 0.28 * rim_lo;
	// About one slab in thirty is an iron drain grate.
	float grate = step(0.967, h(cell * vec2(1.73, 2.31) + vec2(41.3, 7.9))) * step(1.5, wall) * (1.0 - ledge);
	if (grate > 0.5) {
		vec2 inset = e - vec2(0.3, 0.26);
		pit = smoothstep(-0.01, 0.01, min(inset.x, inset.y));
		float lip = smoothstep(-0.07, -0.05, min(inset.x, inset.y)) * (1.0 - pit);
		float bx = abs(fract(f.x * SLAB.x / 0.24) - 0.5);
		bar = (1.0 - smoothstep(0.17, 0.23, bx)) * pit;
		c = mix(c, vec3(0.16, 0.15, 0.17), lip * 0.6);
		c = mix(c, vec3(0.03, 0.025, 0.03), pit);
		c = mix(c, vec3(0.32, 0.31, 0.34) * (0.8 + 0.4 * fine), bar);
		crack = 0.0;
	}
	// Chipped slabs: about two in five have lost a corner.
	if (step(0.6, h(cell + 5.5)) > 0.5 && grate < 0.5) {
		vec2 cf = vec2(r2 > 0.5 ? 0.5 : -0.5, r > 0.5 ? 0.5 : -0.5);
		vec2 dc = abs(f - cf) * SLAB;
		float size = 0.16 + 0.14 * h(cell + 9.1);
		float notch = 1.0 - smoothstep(size - 0.015, size + 0.015, dc.x + dc.y);
		float brk = (1.0 - smoothstep(0.0, 0.04, abs(dc.x + dc.y - size - 0.03))) * (1.0 - notch);
		c = mix(c, c * 0.45, notch);
		c *= 1.0 + 0.25 * brk;
	}
	vec3 gap_col = mix(grout.rgb, grime.rgb * 0.9, smoothstep(0.15, 0.6, g) * 0.85);
	c = mix(c, gap_col, gap);
	c *= 1.0 - crack * 0.6;
	// A little greyer and darker, so heroes, skeletons and their shots stand out.
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.78) * 0.88;
	rough = mix(rough, 0.95, max(gap, crack));
	vec2 bevel = sign(f) * (1.0 - smoothstep(0.0, 0.09, e)) * 0.6;
	n = normalize(vec3(bevel.x + (r - 0.5) * 0.1, 1.0, bevel.y + (r2 - 0.5) * 0.1));
	if (water.a > 0.0) {
		float wpool = max(smoothstep(0.57, 0.6, big2), max(gap, crack) * 0.9) * water.a;
		float deep = smoothstep(0.6, 0.8, big2);
		float wrim = smoothstep(0.555, 0.57, big2) * (1.0 - smoothstep(0.575, 0.59, big2));
		vec2 wq = pos * 1.6;
		vec2 rip = vec2(sin(wq.x * 2.3 + TIME * 1.4 + sin(wq.y * 1.4 + TIME * 0.6)),
			sin(wq.y * 2.1 - TIME * 1.2 + sin(wq.x * 1.6 - TIME * 0.5)));
		float wl = pow(0.5 + 0.5 * sin(wq.x * 3.1 + rip.y * 1.6 + TIME * 0.9) * sin(wq.y * 2.9 + rip.x * 1.6 - TIME * 0.7), 9.0);
		vec3 wet = water.rgb * mix(1.3, 0.8, deep) * (0.85 + 0.3 * fine);
		c = mix(c * mix(1.0, 0.82, water.a), wet, wpool * 0.9);
		c += vec3(0.32, 0.45, 0.42) * wrim * water.a * 0.3;
		rough = mix(mix(rough, 0.5, water.a * 0.6), 0.03, wpool);
		n = normalize(n * (1.0 - wpool) + vec3(rip.x * 0.12, 1.0, rip.y * 0.12) * wpool);
		em += water.rgb * wl * wpool * (1.0 - deep * 0.5) * 0.5;
	}
#endif

	if (blood > 0.0) {
		float b = smoothstep(0.7, 0.78, texture(grain, pos * 0.07 + vec2(0.5, 0.2)).r) * blood;
		c = mix(c, vec3(0.3, 0.03, 0.03), b);
		rough = mix(rough, 0.35, b);
	}
	// Version 337 (visual review fix 2, calmer floors): the floors were busy, with dark lines
	// between the stones, smudges and dirt everywhere, and one strong colour edge to edge, so
	// the ground fought the fighters for attention. Anything darker than the floor's own stone
	// is lifted halfway back towards it (grout, cracks, grime: the lines stay, softer), and the
	// colour is taken down a little. Glowing seams, water light and spores are EMISSION, so
	// they keep their full strength.
	if (calm_mid > 0.0) {
		float lum = dot(c, vec3(0.299, 0.587, 0.114));
		float floor_lum = calm_mid;
		if (lum < floor_lum) {
			float lifted = floor_lum - (floor_lum - lum) * calm_depth;
			c = mix(vec3(lifted), c * (lifted / max(lum, 0.004)), clamp(lum / floor_lum * 1.4, 0.0, 1.0));
		}
		// Pale patches (ash, dust) far brighter than the stone come part way down too.
		float lum2 = dot(c, vec3(0.299, 0.587, 0.114));
		float hi = calm_mid * 1.45;
		if (lum2 > hi) {
			c *= (hi + (lum2 - hi) * 0.5) / lum2;
		}
		c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, calm_sat);
	}
	c *= shade;
	// A soft lighter middle, as if light falls into the room from above.
	c *= 1.0 + 0.1 * (1.0 - smoothstep(1.0, 8.0, length(pos * vec2(1.0, 0.55))));
	// Warm pools of torchlight on the floor under the six wall torches, flickering.
	if (torch_amount > 0.0) {
		float tpool = 0.0;
		for (int i = 0; i < 6; i++) {
			vec2 tp = vec2(i % 2 == 0 ? -half_size.x : half_size.x, -6.0 + 6.0 * float(i / 2));
			float d = length((pos - tp) * vec2(1.0, 0.8));
			float fl = 0.85 + 0.15 * sin(TIME * 6.3 + float(i) * 1.7) * sin(TIME * 2.9 + float(i) * 4.1);
			tpool += (1.0 - smoothstep(0.0, 4.2, d)) * fl;
		}
		c *= 1.0 + torch_glow.rgb * tpool * torch_amount * (1.0 + 0.7 * low_gfx * (1.0 - 0.85 * low_warm));
	}

	if (low_gfx > 0.0) {
		// Version 409 (re-review fix 9): Low graphics has no colour pass and only two lit
		// torches, and rooms went grey-brown. The floor paints its own light instead: the
		// torches' pools brighter and wider, a soft pool of moonlight down the middle, and the
		// colour pass's extra colour and contrast laid into the stone itself.
		float mid = 1.0 - smoothstep(1.5, 8.5, length(pos * vec2(1.25, 0.62)));
		c *= 1.0 + low_gfx * 0.42 * mid;
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		// (v564, review of 552 fix 10: on the warm floors the torches' orange on orange stone
		// and the flat light made a brown haze, the Tomb's gold went khaki: there the pools are
		// weaker and the colour and contrast stronger)
		c = mix(vec3(lum), c, 1.0 + (0.3 + 0.4 * low_warm) * low_gfx);
		c = max((c - 0.16) * (1.0 + (0.14 + 0.2 * low_warm) * low_gfx) + 0.16, 0.0);
		// (v706, review of 686: "the Ember Catacomb on Low goes grey-tan". Without the glow
		// pass and the colour pass a warm floor's orange drifted to tan; it is laid back in.)
		c *= mix(vec3(1.0), vec3(1.08, 0.92, 0.74), low_warm * low_gfx);
	}
	ALBEDO = clamp(c * dim, 0.0, 1.0);
	ROUGHNESS = rough;
	if (up > 0.5) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * n);
	}
	if (seam.a > 0.0) {
		// Version 162: fire only in a few hot patches (was 0.56-0.76 with a glow everywhere),
		// so the Ember floor stops glowing orange edge to edge under the fight.
		float heat = smoothstep(0.62, 0.8, texture(blobs_b, pos * 0.05 + vec2(TIME * 0.006, 0.6)).r);
		float sp2 = 0.4 + 0.6 * pow(0.5 + 0.5 * sin(TIME * 1.3 + r * 6.283 + pos.x * 0.6 + pos.y * 0.35), 2.0);
		em += seam.rgb * max(gap, crack) * sp2 * mix(0.6, 1.2, r) * mix(0.0, 1.1, heat);
		em += seam.rgb * pit * (1.0 - bar) * (0.7 + 0.3 * sp2) * 0.2;
	}
	EMISSION = em * shade * dim;
}
"""


static var _wall_shaders := {}

## The walls match each crypt's floor (version 134), drawn by one shader built a little
## differently for each floor_style (0 keeps the plain coloured walls):
## 1. Bone Crypt: a catacomb wall of skulls in rows, between bands of stacked bone ends.
## 2. Frozen Ossuary: dark ice with pale streaks running down it and frost at the foot.
## 3. Ember Catacomb: upright basalt columns with fire glowing low in the joints.
## 4. Glowcap Grotto: dark earth wall hung with roots, moss at the foot and a few glowing
##    fungus threads.
## 5. Blood Moon (the event): black marble blocks, gold joints, throbbing blood veins and a
##    frieze of gold crescent moons.
## 6. Frostfall Hall (the winter event): dark timber boards with frost on the beams and
##    snow banked at the foot.
## 7. The Sandfall Tomb (floor 5): sandstone courses, a painted frieze of carved signs in
##    gold on turquoise, and sand banked at the foot.
## 8. The Amethyst Mine (floor 7): rough rock with glowing amethyst veins, timber posts and
##    beams, gravel at the foot.
## 9. The Whispering Library (floor 8): bookcases from the floor to the cornice, full of old
##    books, a few of them glowing as they whisper.
## 10. The Clockwork Foundry (floor 9): riveted iron plates streaked with rust, copper pipes
##    on brackets, gauges, and a brass band at the top.
## 11. The Starfall Abyss (floor 10): dark moonstone blocks split by cracks with stars in
##    them, under a frieze of silver constellations.
## The pattern follows where the point is in the world, so walls built from several boxes
## join up, and a box's top takes the pattern seen from above.
static func _wall_material(look: Dictionary, base: Material) -> Material:
	var style := int(look.get("floor_style", 0))
	if style == 0:
		return base
	if not _wall_shaders.has(style):
		var sh := Shader.new()
		sh.code = "shader_type spatial;\n#define STYLE %d\n" % style + WALL_CODE
		_wall_shaders[style] = sh
	var sm := ShaderMaterial.new()
	sm.shader = _wall_shaders[style]
	sm.set_shader_parameter("grain", U.noise_tex(0.045, 11, 4))
	sm.set_shader_parameter("blobs", U.noise_tex(0.018, 37))
	sm.set_shader_parameter("seam", look.get("seams", Color(0, 0, 0, 0)))
	sm.set_shader_parameter("spores", look.get("spores", Color(0, 0, 0, 0)))
	return sm


const WALL_CODE := """
// batch-safe (round-6 fix 5: the pattern follows world position only, so RoomBatch may merge)
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D blobs : repeat_enable, filter_linear_mipmap;
uniform vec4 seam : source_color = vec4(0.0);
uniform vec4 spores = vec4(0.0);
varying vec2 uv;
varying float height;
varying float top;

float h(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	height = wp.y;
	top = step(0.5, abs(wn.y));
	uv = top > 0.5 ? wp.xz : (abs(wn.z) > 0.5 ? vec2(wp.x, wp.y) : vec2(wp.z, wp.y));
}

void fragment() {
	float fine = texture(grain, uv * 0.3).r;
	vec3 c = vec3(0.1);
	float rough = 0.9;
	vec3 em = vec3(0.0);
#if STYLE == 1
	const vec3 GAP = vec3(0.05, 0.045, 0.045);
	vec3 ivory = vec3(0.5, 0.45, 0.37);
	float row = floor(uv.y / 0.42);
	bool skulls = top < 0.5 && mod(row, 2.0) < 1.0;
	c = GAP;
	if (skulls) {
		float cx = floor(uv.x / 0.36 + row * 0.5);
		vec2 lp = vec2((fract(uv.x / 0.36 + row * 0.5) - 0.5) * 0.36, (fract(uv.y / 0.42) - 0.5) * 0.42);
		lp.x += (h(vec2(cx, row)) - 0.5) * 0.03;
		float head = length(lp * vec2(1.0, 1.1) - vec2(0.0, 0.025)) - 0.14;
		float jaw = length(max(abs(lp - vec2(0.0, -0.1)) - vec2(0.06, 0.03), 0.0)) - 0.02;
		float skull = min(head, jaw);
		float eyes = length(vec2(abs(lp.x) - 0.055, lp.y - 0.0)) - 0.038;
		float nose = length(lp - vec2(0.0, -0.055)) - 0.018;
		float aa = fwidth(skull);
		float inside = 1.0 - smoothstep(-aa, aa, skull);
		vec3 sk = ivory * (0.82 + 0.28 * h(vec2(cx, row + 3.0))) * (0.6 + 0.5 * smoothstep(0.0, -0.08, skull));
		c = mix(c, sk, inside);
		c = mix(c, GAP, (1.0 - smoothstep(-0.006, 0.006, min(eyes, nose))) * inside);
	} else if (top > 0.5) {
		// Seen from above: dark stone laid with rows of bones, like the floor's bands.
		c = vec3(0.2, 0.19, 0.21) * (0.9 + 0.2 * fine);
		vec2 lp = vec2((fract(uv.x / 0.5) - 0.5) * 0.5, (fract(uv.y / 0.5) - 0.5) * 0.5);
		float bs = length(vec2(max(abs(lp.x) - 0.155, 0.0), lp.y)) - 0.04;
		bs = min(bs, length(vec2(abs(lp.x) - 0.155, abs(lp.y) - 0.036)) - 0.052);
		float inside = 1.0 - smoothstep(-0.006, 0.006, bs);
		c = mix(c, ivory * (0.6 + 0.3 * smoothstep(0.0, -0.035, bs)), inside);
	} else {
		// The ends of long bones stacked tight, each with a darker hollow.
		vec2 q = uv / 0.13;
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 lp = (fract(q) - 0.5) * 0.13;
		float d = length(lp);
		float r0 = 0.055 + 0.008 * h(floor(q));
		float inside = 1.0 - smoothstep(r0 - 0.005, r0 + 0.005, d);
		vec3 bc = ivory * (0.72 + 0.3 * h(floor(q) + 4.0)) * (0.7 + 0.4 * smoothstep(r0, 0.0, d));
		c = mix(c, bc, inside);
		c = mix(c, bc * 0.45, 1.0 - smoothstep(0.016, 0.024, d));
	}
	c *= 0.88 + 0.24 * fine;
	rough = 0.8;
#elif STYLE == 2
	float streak = texture(blobs, vec2(uv.x * 0.9, uv.y * 0.08)).r;
	c = vec3(0.07, 0.13, 0.21) * (0.85 + 0.3 * fine);
	c = mix(c, vec3(0.3, 0.42, 0.55), smoothstep(0.55, 0.8, streak) * 0.6);
	float crack = 1.0 - smoothstep(0.0, 0.02 + fwidth(streak), abs(streak - 0.42));
	c = mix(c, vec3(0.55, 0.66, 0.78), crack * 0.6);
	float frost = 1.0 - smoothstep(0.0, 0.7, height) + top;
	c = mix(c, vec3(0.45, 0.52, 0.6) * (0.85 + 0.3 * fine), clamp(frost, 0.0, 1.0) * 0.7);
	rough = mix(0.1, 0.85, clamp(frost, 0.0, 1.0));
#elif STYLE == 3
	const float w = 0.38;
	float col = floor(uv.x / w);
	float fx = fract(uv.x / w);
	float ch = h(vec2(col, 1.3));
	float seg = 0.7 + 0.6 * h(vec2(col, 8.1));
	float fy = fract(uv.y / seg + ch);
	c = vec3(0.16, 0.14, 0.14) * (0.7 + 0.6 * ch) * (0.9 + 0.2 * fine);
	// Each column is rounded a little: lit on its left, dark on its right.
	c *= 0.75 + 0.45 * smoothstep(1.0, 0.0, fx) * smoothstep(0.0, 0.2, fx);
	float joint = max(1.0 - smoothstep(0.0, 0.05, min(fx, 1.0 - fx)), (1.0 - smoothstep(0.0, 0.03, min(fy, 1.0 - fy))) * (1.0 - top));
	c = mix(c, vec3(0.03, 0.02, 0.02), joint);
	float low = 1.0 - smoothstep(0.0, 1.1, height);
	em += seam.rgb * joint * low * (0.45 + 0.35 * sin(TIME * 1.3 + col * 2.1)) * (1.0 - top);
	rough = 0.85;
#elif STYLE == 4
	float rt = texture(blobs, vec2(uv.x * 0.35, uv.y * 0.06)).r;
	c = vec3(0.12, 0.1, 0.08) * (0.8 + 0.4 * fine);
	float root = 1.0 - smoothstep(0.0, 0.025 + fwidth(rt), abs(rt - 0.5));
	float root2 = 1.0 - smoothstep(0.0, 0.02 + fwidth(rt), abs(rt - 0.35));
	c = mix(c, vec3(0.26, 0.2, 0.14), max(root, root2 * 0.7));
	float moss = clamp(1.0 - smoothstep(0.0, 0.9, height + (fine - 0.5) * 0.6) + top, 0.0, 1.0);
	c = mix(c, vec3(0.1, 0.16, 0.08) * (0.8 + 0.4 * fine), moss);
	float thread = (1.0 - smoothstep(0.0, 0.012 + fwidth(rt), abs(rt - 0.62))) * (1.0 - top);
	c = mix(c, spores.rgb * 0.4, thread * 0.6);
	em += spores.rgb * thread * (0.4 + 0.6 * pow(0.5 + 0.5 * sin(TIME * 1.4 - uv.y * 4.0 + uv.x), 4.0)) * 0.6;
#elif STYLE == 5
	// Blood Moon: black marble blocks with gold joints, blood veins in the stone throbbing
	// with the floor's heartbeat, and a frieze of gold crescent moons at shoulder height.
	float row = floor(uv.y / 0.55);
	float bx = uv.x / 1.1 + mod(row, 2.0) * 0.5;
	float bc = floor(bx);
	vec2 bf = vec2(fract(bx), fract(uv.y / 0.55));
	float hb = h(vec2(bc, row));
	c = vec3(0.1, 0.1, 0.13) * (0.8 + 0.4 * hb) * (0.9 + 0.2 * fine);
	float joint = (1.0 - smoothstep(0.0, 0.025, min(min(bf.x, 1.0 - bf.x) * 1.1, min(bf.y, 1.0 - bf.y) * 0.55))) * (1.0 - top);
	c = mix(c, vec3(0.5, 0.36, 0.16), joint);
	float vn = texture(blobs, uv * 0.35 + vec2(hb, 0.0)).r;
	float vein = (1.0 - smoothstep(0.0, 0.012 + fwidth(vn), abs(vn - 0.5))) * step(0.7, hb) * (1.0 - joint);
	float bt = fract(TIME * 0.9);
	float beat = exp(-bt * 9.0) + 0.6 * exp(-max(bt - 0.22, 0.0) * 9.0) * step(0.22, bt);
	c = mix(c, seam.rgb * 0.3, vein * 0.6);
	em += seam.rgb * vein * (0.2 + 0.6 * beat) * seam.a;
	if (top < 0.5 && height > 1.15 && height < 1.45) {
		vec2 lp = vec2((fract(uv.x / 0.7) - 0.5) * 0.7, height - 1.3);
		float moon = (1.0 - smoothstep(0.1, 0.115, length(lp))) * smoothstep(0.085, 0.1, length(lp - vec2(0.045, 0.035)));
		c = mix(vec3(0.07, 0.03, 0.04), vec3(0.75, 0.55, 0.25), moon);
		em += vec3(1.0, 0.7, 0.3) * moon * 0.25;
	}
	rough = mix(0.25, 0.4, joint);
#elif STYLE == 16
	// The Wildwood: the crypt's old wall, its blocks pushed about by roots, moss running down
	// from the top and up from the foot.
	const vec2 BL = vec2(0.86, 0.46);
	float brow = floor(uv.y / BL.y + 0.08 * (texture(blobs, uv * 0.35).r - 0.5));
	float bxs = uv.x / BL.x + 0.5 * mod(brow, 2.0) + 0.06 * (texture(blobs, uv * 0.5 + 0.4).r - 0.5);
	vec2 bf = vec2(fract(bxs), fract(uv.y / BL.y));
	float br = h(vec2(floor(bxs), brow));
	c = vec3(0.115, 0.135, 0.13) * (0.65 + 0.6 * br) * (0.7 + 0.6 * fine);
	float joint = 1.0 - smoothstep(0.015, 0.055, min(min(bf.x, 1.0 - bf.x) * BL.x, min(bf.y, 1.0 - bf.y) * BL.y));
	c *= 1.0 - 0.75 * joint;
	float mb = texture(blobs, vec2(uv.x * 0.55, uv.y * 0.2)).r;
	float mossy = max(smoothstep(2.05, 2.55, height + 1.5 * (mb - 0.5)), 1.0 - smoothstep(0.1, 0.75, height - 1.1 * (mb - 0.35)));
	mossy = max(mossy, top);
	c = mix(c, vec3(0.045, 0.125, 0.08) * (0.55 + 0.9 * texture(grain, uv * 1.6).r), clamp(mossy, 0.0, 1.0) * 0.92);
	rough = 0.95;
#elif STYLE == 15
	// The Feast Hall: burgundy cloth with a gold bone-lily woven in it over oak panels, a gold
	// rail between the two.
	const float RAIL = 1.12;
	float wg = texture(grain, vec2(uv.x * 1.1, uv.y * 0.12)).r;
	vec2 pn = vec2((fract(uv.x / 0.8) - 0.5) * 0.8, height - 0.56);
	float frame = max(abs(pn.x) - 0.30, abs(pn.y) - 0.36);
	c = vec3(0.23, 0.125, 0.065) * (0.75 + 0.5 * wg) * (0.9 + 0.2 * h(vec2(floor(uv.x / 0.8), 3.0)));
	c *= mix(1.0, 0.72, smoothstep(0.01, -0.03, frame));
	c *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.022, abs(frame)));
	if (height > RAIL && top < 0.5) {
		vec2 dm = vec2((fract(uv.x / 0.52 + 0.5 * mod(floor(height / 0.45), 2.0)) - 0.5) * 0.52, (fract(height / 0.45) - 0.5) * 0.45);
		float lily = min(length(dm * vec2(1.6, 1.0)) - 0.085, min(length(dm - vec2(0.07, 0.09)) - 0.035, length(dm - vec2(-0.07, 0.09)) - 0.035));
		c = vec3(0.24, 0.035, 0.06) * (0.8 + 0.4 * fine);
		c = mix(c, vec3(0.42, 0.24, 0.1), (1.0 - smoothstep(-0.006, 0.006, lily)) * 0.75);
	}
	float rail = 1.0 - smoothstep(0.045, 0.055, abs(height - RAIL));
	c = mix(c, vec3(0.62, 0.42, 0.17) * (0.7 + 0.6 * smoothstep(RAIL - 0.05, RAIL + 0.05, height)), rail * (1.0 - top));
	if (top > 0.5) {
		c = vec3(0.26, 0.15, 0.08) * (0.75 + 0.5 * wg);
	}
	rough = 0.7;
#elif STYLE == 6
	// Frostfall Hall: walls of dark logs laid one on another, snow piled at the foot and on
	// top, and a pine garland hung with little warm lights running round the hall.
	const float LOG = 0.34;
	float lrow = floor(uv.y / LOG);
	float ly = fract(uv.y / LOG);
	float hl = h(vec2(lrow, 4.2));
	float lg = texture(grain, vec2(uv.x * 0.08 + hl * 3.0, uv.y * 1.4)).r;
	c = vec3(0.2, 0.125, 0.075) * (0.75 + 0.4 * hl) * (0.8 + 0.4 * lg);
	// Round: lit along the top of each log, dark in the crease under it.
	c *= (0.55 + 0.6 * sin(ly * 3.1416)) * (1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.12, ly)));
	if (top > 0.5) {
		c = vec3(0.5, 0.55, 0.62) * (0.85 + 0.3 * fine);
	}
	// Snow banked against the foot of the wall.
	float bank = clamp(1.0 - smoothstep(0.0, 0.45 + 0.35 * texture(blobs, vec2(uv.x * 0.25, 0.3)).r, height), 0.0, 1.0) * (1.0 - top);
	c = mix(c, vec3(0.55, 0.6, 0.68) * (0.85 + 0.3 * fine), bank);
	// The garland: a fuzzy band of dark pine sagging between hooks, with lights along it.
	float sag = 1.62 - 0.12 * sin(fract(uv.x / 1.6) * 3.1416);
	float gd = abs(height - sag);
	float pine = (1.0 - smoothstep(0.07, 0.11, gd + (texture(grain, uv * 2.2).r - 0.5) * 0.08)) * (1.0 - top);
	c = mix(c, vec3(0.04, 0.12, 0.07) * (0.7 + 0.6 * texture(grain, uv * 3.1).r), pine);
	float bi = floor(uv.x / 0.4);
	vec2 bl = vec2((fract(uv.x / 0.4) - 0.5) * 0.4, height - sag + 0.02 * sin(bi * 2.1));
	float bulb = (1.0 - smoothstep(0.022, 0.04, length(bl))) * (1.0 - top);
	float hb = h(vec2(bi, 7.7));
	vec3 bcol = hb < 0.6 ? vec3(1.0, 0.72, 0.35) : (hb < 0.82 ? vec3(1.0, 0.25, 0.18) : vec3(0.45, 0.9, 1.0));
	float tw = 0.65 + 0.35 * sin(TIME * (1.3 + hb) + hb * 40.0);
	c = mix(c, bcol, bulb);
	em += bcol * bulb * tw * 1.4 + bcol * (1.0 - smoothstep(0.0, 0.14, length(bl))) * (1.0 - top) * 0.12 * tw;
	rough = mix(0.8, 0.6, bank);
#elif STYLE == 7
	// The Sandfall Tomb: courses of great sandstone blocks, a painted frieze at shoulder
	// height (carved signs in gold on a turquoise band between gold lines, a band of lapis
	// triangles under it) and sand banked against the foot.
	const float BH = 0.62;
	float row = floor(uv.y / BH);
	float bx = uv.x / 1.3 + mod(row, 2.0) * 0.5;
	float bc = floor(bx);
	vec2 bf = vec2(fract(bx), fract(uv.y / BH));
	float hb = h(vec2(bc, row));
	c = vec3(0.36, 0.255, 0.16) * (0.8 + 0.35 * hb) * (0.88 + 0.24 * fine);
	c *= mix(1.0, 1.08, step(0.6, h(vec2(bc, row + 9.0))));
	float joint = (1.0 - smoothstep(0.0, 0.02, min(min(bf.x, 1.0 - bf.x) * 1.3, min(bf.y, 1.0 - bf.y) * BH))) * (1.0 - top);
	c *= 1.0 + 0.12 * smoothstep(0.85, 1.0, bf.y) - 0.16 * (1.0 - smoothstep(0.0, 0.14, bf.y));
	c = mix(c, vec3(0.07, 0.045, 0.03), joint * 0.85);
	if (top < 0.5 && height > 1.08 && height < 1.66) {
		float fy = height - 1.4;
		vec3 fc = vec3(0.09, 0.3, 0.28) * (0.9 + 0.2 * fine);
		vec2 g = vec2((fract(uv.x / 0.5) - 0.5) * 0.5, fy);
		float gi = floor(uv.x / 0.5);
		float kind = mod(gi, 4.0);
		float d = 9.0;
		if (kind < 1.0) {
			float lid = max(length(g - vec2(0.0, 0.1)) - 0.14, length(g + vec2(0.0, 0.1)) - 0.14);
			d = min(abs(lid) - 0.011, length(g) - 0.03);
		} else if (kind < 2.0) {
			float R = length(g);
			d = min(abs(R - 0.075) - 0.011, R - 0.035);
			float an = atan(g.y, g.x);
			d = min(d, max(abs(fract(an / 0.7853982 + 0.5) - 0.5) * R * 0.785 - 0.009, abs(R - 0.13) - 0.03));
		} else if (kind < 3.0) {
			for (int k = 0; k < 2; k++) {
				float yv = float(k) * 0.08 - 0.04 + 0.025 * (abs(fract(g.x * 8.0) - 0.5) * 4.0 - 1.0);
				d = min(d, max(abs(g.y - yv) - 0.01, abs(g.x) - 0.15));
			}
		} else {
			d = abs(length(g / vec2(0.07, 0.09)) - 1.0) * 0.07 - 0.009;
			d = min(d, length(g - vec2(0.0, 0.12)) - 0.03);
			d = min(d, max(abs(abs(g.x) - 0.1) - 0.008, abs(g.y) - 0.06));
		}
		float ad = fwidth(d) + 0.002;
		fc = mix(fc, vec3(0.55, 0.41, 0.17), 1.0 - smoothstep(-ad, ad, d));
		// Gold lines above and below, lapis triangles under the lower one.
		float gl = 1.0 - smoothstep(0.012, 0.02, abs(abs(fy) - 0.2));
		if (abs(fy) > 0.2) {
			float tri = abs(fract(uv.x / 0.16) - 0.5) * 2.0;
			fc = fy < 0.0 ? mix(vec3(0.36, 0.255, 0.16) * 0.9, vec3(0.07, 0.1, 0.24), step((-fy - 0.2) / 0.06, 1.0 - tri)) : vec3(0.36, 0.255, 0.16) * 0.95;
		}
		fc = mix(fc, vec3(0.55, 0.41, 0.17), gl);
		c = mix(c, fc * (0.9 + 0.15 * hb), 1.0 - smoothstep(0.24, 0.27, abs(fy)));
		em += vec3(0.55, 0.41, 0.17) * gl * 0.06;
	}
	if (top > 0.5) {
		c = vec3(0.4, 0.3, 0.19) * (0.85 + 0.3 * fine);
	}
	// Sand banked against the foot of the wall.
	float bank = clamp(1.0 - smoothstep(0.0, 0.3 + 0.45 * texture(blobs, vec2(uv.x * 0.25, 0.3)).r, height), 0.0, 1.0) * (1.0 - top);
	c = mix(c, vec3(0.56, 0.43, 0.27) * (0.85 + 0.3 * fine), bank);
	rough = mix(0.85, 0.95, bank);
#elif STYLE == 8
	// The Amethyst Mine: rough rock hewn by picks, streaked, with veins of amethyst glowing
	// in it; timber props every three metres (posts under a beam), so the wall torches hang
	// on posts; gravel heaped at the foot.
	float rk = texture(blobs, uv * vec2(0.6, 0.9)).r;
	c = vec3(0.18, 0.175, 0.19) * (0.7 + 0.55 * rk) * (0.85 + 0.3 * fine);
	float pm = fract(uv.x * 2.6 + uv.y * 1.5 + rk * 2.0);
	c *= 0.88 + 0.16 * smoothstep(0.3, 0.45, pm) * (1.0 - smoothstep(0.45, 0.6, pm));
	float vn = texture(blobs, uv * 0.5 + vec2(3.1, 0.0)).r;
	float vein = (1.0 - smoothstep(0.0, 0.012 + fwidth(vn), abs(vn - 0.5))) * step(0.62, rk) * (1.0 - top);
	c = mix(c, spores.rgb * 0.4, vein);
	em += spores.rgb * vein * (0.35 + 0.2 * sin(TIME * 1.1 + uv.x * 1.7)) * spores.a;
	float px = (fract(uv.x / 3.0 + 0.5) - 0.5) * 3.0;
	float post = (1.0 - smoothstep(0.12, 0.14, abs(px))) * (1.0 - top);
	float beam = smoothstep(2.12, 2.14, height) * (1.0 - smoothstep(2.42, 2.44, height)) * (1.0 - top);
	float gr = texture(grain, vec2(uv.x * 0.25, uv.y * 2.2) + vec2(0.0, px)).r;
	vec3 wood = vec3(0.25, 0.155, 0.09) * (0.75 + 0.45 * gr);
	wood *= mix(1.0, 0.75 + 0.35 * smoothstep(0.13, 0.0, abs(px)), post);
	wood *= mix(1.0, 0.75 + 0.3 * smoothstep(2.12, 2.3, height), beam * (1.0 - post));
	c = mix(c, wood, max(post, beam));
	if (top > 0.5) {
		c = vec3(0.15, 0.13, 0.16) * (0.8 + 0.4 * fine);
	}
	float heap = clamp(1.0 - smoothstep(0.0, 0.25 + 0.35 * texture(blobs, vec2(uv.x * 0.3, 0.6)).r, height), 0.0, 1.0) * (1.0 - top) * (1.0 - post);
	c = mix(c, vec3(0.3, 0.27, 0.29) * (0.7 + 0.5 * fine), heap);
	rough = 0.9;
#elif STYLE == 9
	// The Whispering Library: every wall a bookcase. Dark oak uprights every 1.1 m, five
	// shelves from a plinth at the foot to a cornice at the top, and on them old books of
	// every size and colour in leather, some with gold bands, a few gaps, and here and there
	// a book whose spine glows teal and fades (the whispering ones).
	vec3 oak = vec3(0.2, 0.115, 0.06) * (0.8 + 0.35 * fine);
	c = oak;
	rough = 0.6;
	if (top > 0.5) {
		c = vec3(0.15, 0.085, 0.045) * (0.85 + 0.3 * fine);
	} else {
		float ux = (fract(uv.x / 1.1 + 0.5) - 0.5) * 1.1;
		float upright = 1.0 - smoothstep(0.045, 0.055, abs(ux));
		float sy = height - 0.18;
		float si = floor(sy / 0.44);
		float sv = sy - si * 0.44;
		if (sy > 0.0 && si < 5.0 && upright < 0.99) {
			// The dark back of the case.
			c = vec3(0.035, 0.022, 0.016);
			// The books: slots 0.12 m wide, each one thick book or two thinner ones.
			float bx = uv.x + si * 3.7;
			float sl = floor(bx / 0.12);
			float sf = fract(bx / 0.12);
			float hs = h(vec2(sl, si));
			float split = hs < 0.4 ? 1.0 : 0.32 + 0.36 * h(vec2(sl, si + 7.0));
			float bk = sf < split ? 0.0 : 1.0;
			float b0 = bk < 0.5 ? 0.0 : split;
			float b1 = bk < 0.5 ? split : 1.0;
			float lx = (sf - b0) / (b1 - b0);
			vec2 bid = vec2(sl * 2.0 + bk, si);
			float bh = 0.25 + 0.13 * h(bid + 3.1);
			float by = sv - 0.04;
			float missing = step(0.93, h(bid + 5.5));
			if (by > 0.0 && by < bh && missing < 0.5) {
				float pick = h(bid + 1.3);
				vec3 bc = pick < 0.22 ? vec3(0.34, 0.07, 0.06) : pick < 0.4 ? vec3(0.07, 0.2, 0.12) : pick < 0.56 ? vec3(0.08, 0.11, 0.25)
					: pick < 0.7 ? vec3(0.4, 0.28, 0.12) : pick < 0.84 ? vec3(0.25, 0.14, 0.075) : pick < 0.93 ? vec3(0.24, 0.08, 0.2) : vec3(0.06, 0.055, 0.05);
				bc *= 0.75 + 0.45 * h(bid + 2.2);
				// Round spines: lit across the middle, dark at the edges.
				bc *= 0.55 + 0.5 * sin(3.1415927 * clamp(lx, 0.0, 1.0));
				// Gold bands near the top and the foot of half the books, and a label on some.
				float yb = by / bh;
				float gold = step(0.5, h(bid + 4.4)) * max(step(0.1, yb) * step(yb, 0.14), step(0.84, yb) * step(yb, 0.88));
				bc = mix(bc, vec3(0.55, 0.42, 0.17) * (0.6 + 0.5 * sin(3.1415927 * lx)), gold);
				float label = step(0.7, h(bid + 6.6)) * step(0.55, yb) * step(yb, 0.72) * step(0.22, lx) * step(lx, 0.78);
				bc = mix(bc, vec3(0.5, 0.45, 0.35) * 0.7, label);
				c = bc * (0.85 + 0.3 * fine);
				// The whispering books: their spines glow and fade, each at its own pace.
				float whisper = step(0.965, h(bid + 9.9));
				float pulse = pow(0.5 + 0.5 * sin(TIME * (0.6 + h(bid + 8.0)) + h(bid) * 30.0), 3.0);
				c = mix(c, spores.rgb * 0.5, whisper * 0.6);
				em += spores.rgb * whisper * (0.2 + 0.8 * pulse) * 0.7 * spores.a * (0.5 + 0.5 * sin(3.1415927 * lx));
			}
			// The shelf's front edge.
			float board = 1.0 - smoothstep(0.035, 0.042, sv);
			c = mix(c, oak * (1.05 + 0.25 * (1.0 - smoothstep(0.0, 0.035, sv))), board);
		}
		// The uprights, with a bead down their middle.
		c = mix(c, oak * (0.85 + 0.3 * smoothstep(0.05, 0.0, abs(ux))), upright);
		// The cornice (mouldings) and the plinth.
		if (height > 2.38) {
			float mo = fract((height - 2.38) / 0.11);
			c = oak * (0.75 + 0.4 * smoothstep(0.0, 0.5, mo) * (1.0 - smoothstep(0.6, 1.0, mo)));
		} else if (height < 0.18) {
			c = oak * 0.7 * (0.85 + 0.3 * smoothstep(0.1, 0.16, height));
		}
	}
#elif STYLE == 10
	// The Clockwork Foundry: walls of iron plate 1.5 m by 0.85 m, riveted at the edges and
	// streaked with rust running down, two runs of copper pipe on brackets (a thick one low,
	// a thin one high), an iron pipe standing every 4 m, pressure gauges on a few plates
	// (their needles trembling) and a brass band along the top.
	float pr = floor(height / 0.85);
	vec2 pq = vec2(uv.x / 1.5 + 0.5 * mod(pr, 2.0), height / 0.85);
	vec2 pci = floor(pq);
	vec2 pfr = fract(pq) - 0.5;
	vec2 pee = (0.5 - abs(pfr)) * vec2(1.5, 0.85);
	float rp = h(pci);
	c = vec3(0.15, 0.16, 0.18) * (0.8 + 0.35 * rp) * (0.85 + 0.3 * fine);
	float streak = smoothstep(0.55, 0.8, texture(blobs, vec2(uv.x * 1.6, height * 0.12)).r) * smoothstep(0.0, 0.3, 0.5 - pfr.y);
	c = mix(c, vec3(0.28, 0.13, 0.06) * (0.7 + 0.5 * fine), streak * 0.7);
	float pg = min(pee.x, pee.y);
	c *= 1.0 - 0.55 * (1.0 - smoothstep(0.008, 0.02, pg));
	c *= 1.0 + 0.12 * (1.0 - smoothstep(0.02, 0.06, pg));
	float rvx = (fract(uv.x / 0.2) - 0.5) * 0.2;
	float rvd2 = length(vec2(rvx, pee.y - 0.06));
	float riv = (1.0 - smoothstep(0.018, 0.026, rvd2)) * step(0.1, pee.x);
	c = mix(c, vec3(0.28, 0.29, 0.31), riv);
	if (top > 0.5) {
		c = vec3(0.12, 0.12, 0.13) * (0.85 + 0.3 * fine);
	} else {
		// Gauges on about one plate in five, at chest height.
		vec2 gq = vec2((pfr.x) * 1.5, height - (pr + 0.5) * 0.85);
		if (step(0.8, h(pci + 3.3)) > 0.5 && pr == 1.0) {
			float gd = length(gq);
			float ring = (1.0 - smoothstep(0.1, 0.11, gd)) * smoothstep(0.08, 0.09, gd);
			float face = 1.0 - smoothstep(0.08, 0.085, gd);
			float na = 0.6 + 0.08 * sin(TIME * 7.0 + rp * 20.0) + rp;
			vec2 nd = vec2(sin(na), cos(na));
			float needle = (1.0 - smoothstep(0.006, 0.012, abs(dot(gq, vec2(nd.y, -nd.x))))) * step(0.0, dot(gq, nd)) * step(gd, 0.07);
			c = mix(c, vec3(0.6, 0.56, 0.45), face);
			c = mix(c, vec3(0.55, 0.4, 0.16), ring);
			c = mix(c, vec3(0.5, 0.06, 0.04), needle);
		}
		// The pipes: round, lit along their tops.
		for (int pi = 0; pi < 2; pi++) {
			float py = pi == 0 ? 0.42 : 1.95;
			float prad = pi == 0 ? 0.085 : 0.055;
			float pd = (height - py) / prad;
			if (abs(pd) < 1.0) {
				float round_ = sqrt(1.0 - pd * pd);
				vec3 pcol = vec3(0.48, 0.25, 0.13) * (0.35 + 0.75 * round_ * (0.6 + 0.4 * smoothstep(-1.0, 0.6, pd)));
				pcol += vec3(0.25, 0.18, 0.1) * pow(max(0.0, 1.0 - abs(pd - 0.45) * 4.0), 3.0);
				// Brackets every 1.5 m.
				float bk = 1.0 - smoothstep(0.03, 0.04, abs((fract(uv.x / 1.5 + 0.25) - 0.5) * 1.5));
				pcol = mix(pcol, vec3(0.08, 0.08, 0.09) * (0.6 + 0.6 * round_), bk);
				c = pcol;
			}
		}
		float vpx = (fract(uv.x / 4.0 + 0.13) - 0.5) * 4.0;
		if (abs(vpx) < 0.07) {
			float vr = sqrt(1.0 - pow(vpx / 0.07, 2.0));
			c = vec3(0.17, 0.17, 0.19) * (0.4 + 0.8 * vr);
		}
		if (height > 2.42) {
			c = vec3(0.5, 0.37, 0.15) * (0.7 + 0.45 * smoothstep(2.42, 2.52, height) * (1.0 - smoothstep(2.52, 2.6, height)));
		}
	}
	rough = 0.5;
#elif STYLE == 11
	// The Starfall Abyss: great blocks of dark moonstone, split by cracks that open onto the
	// abyss behind (stars glint in them), and a frieze of silver constellations along the
	// top, the stars joined by fine lines.
	float br = floor(height / 0.62);
	vec2 bq = vec2(uv.x / 1.3 + 0.5 * mod(br, 2.0), height / 0.62);
	vec2 bci = floor(bq);
	vec2 bfr = fract(bq) - 0.5;
	vec2 bee = (0.5 - abs(bfr)) * vec2(1.3, 0.62);
	float rb = h(bci);
	c = vec3(0.13, 0.135, 0.17) * (0.8 + 0.35 * rb) * (0.85 + 0.3 * fine);
	float bg = min(bee.x, bee.y);
	c *= 1.0 - 0.6 * (1.0 - smoothstep(0.008, 0.022, bg));
	c *= 1.0 + 0.1 * (1.0 - smoothstep(0.02, 0.06, bg));
	rough = 0.7;
	if (top > 0.5) {
		c = vec3(0.1, 0.1, 0.13) * (0.85 + 0.3 * fine);
	} else {
		// A wandering crack down about one block in three, with stars glinting inside.
		if (h(bci + 4.4) > 0.66) {
			float cx = (bfr.x + (h(bci + 6.1) - 0.5) * 0.5) * 1.3 + 0.05 * sin(height * 23.0 + rb * 9.0) + 0.03 * sin(height * 57.0);
			float cw = 0.012 + 0.02 * (0.5 + 0.5 * sin(height * 7.0 + rb * 5.0));
			float crk = 1.0 - smoothstep(cw, cw + 0.008, abs(cx));
			float tw = h(floor(vec2(uv.x * 30.0, height * 30.0)));
			float glint = step(0.93, tw) * (0.5 + 0.5 * sin(TIME * 2.0 + tw * 40.0));
			c = mix(c, vec3(0.005, 0.007, 0.02), crk);
			em += (spores.rgb * 0.25 + vec3(0.9, 0.92, 1.0) * glint * 1.2) * crk;
		}
		// The frieze: a dark band with silver stars joined into constellations.
		if (height > 2.05 && height < 2.5) {
			float fy = height - 2.275;
			c = vec3(0.07, 0.07, 0.1) * (0.85 + 0.3 * fine);
			float edge_l = (1.0 - smoothstep(0.01, 0.018, abs(abs(fy) - 0.2)));
			c = mix(c, vec3(0.55, 0.58, 0.7), edge_l);
			float cell = floor(uv.x / 0.55);
			float best = 8.0;
			float lines = 8.0;
			vec2 prev = vec2(0.0);
			for (int k = -1; k <= 2; k++) {
				float ck = cell + float(k);
				vec2 sp = vec2((ck + 0.2 + 0.6 * h(vec2(ck, 1.7))) * 0.55, 2.275 + (h(vec2(ck, 3.1)) - 0.5) * 0.26);
				vec2 d = vec2(uv.x, height) - sp;
				best = min(best, length(d) / (0.6 + 0.8 * h(vec2(ck, 5.3))));
				if (k > -1 && h(vec2(ck, 7.7)) > 0.25) {
					vec2 pa = vec2(uv.x, height) - prev;
					vec2 ba = sp - prev;
					lines = min(lines, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)));
				}
				prev = sp;
			}
			float st = 1.0 - smoothstep(0.018, 0.03, best);
			float ln = (1.0 - smoothstep(0.003, 0.007, lines)) * 0.6;
			c = mix(c, vec3(0.6, 0.64, 0.78), max(ln, st));
			em += spores.rgb * st * (0.45 + 0.25 * sin(TIME * 1.7 + uv.x * 3.0)) + spores.rgb * ln * 0.05;
		}
	}
#elif STYLE == 12
	// The Sundial Court (the Daily Crypt, version 396): honey limestone in courses under a
	// dark frieze of brass suns and silver crescent moons, taking turns.
	float cr = floor(height / 0.5);
	vec2 bq = vec2(uv.x / 1.1 + 0.5 * mod(cr, 2.0), height / 0.5);
	vec2 bci = floor(bq);
	vec2 bfr = fract(bq) - 0.5;
	vec2 bee = (0.5 - abs(bfr)) * vec2(1.1, 0.5);
	float rb = h(bci);
	c = vec3(0.235, 0.215, 0.18) * (0.82 + 0.32 * rb) * (0.86 + 0.28 * fine);
	float bg = min(bee.x, bee.y);
	c *= 1.0 - 0.5 * (1.0 - smoothstep(0.008, 0.02, bg));
	c *= 1.0 + 0.1 * (1.0 - smoothstep(0.02, 0.06, bg));
	rough = 0.85;
	if (top > 0.5) {
		c = vec3(0.19, 0.175, 0.145) * (0.85 + 0.3 * fine);
	} else if (height > 1.93 && height < 2.5) {
		float fy = height - 2.215;
		c = vec3(0.055, 0.095, 0.11) * (0.85 + 0.3 * fine);
		vec3 brass = vec3(0.6, 0.44, 0.17);
		c = mix(c, brass, 1.0 - smoothstep(0.012, 0.02, abs(abs(fy) - 0.25)));
		float cell = floor(uv.x / 0.8);
		vec2 d = vec2((fract(uv.x / 0.8) - 0.5) * 0.8, fy);
		float dl = length(d);
		if (mod(cell, 2.0) < 0.5) {
			float rf = abs(fract(atan(d.y, d.x) / 6.2831853 * 8.0 + 0.5) - 0.5);
			float rw = clamp((0.2 - dl) / 0.09, 0.0, 1.0) * 0.036;
			float ray = (1.0 - smoothstep(rw, rw + 0.008, rf * 0.7853982 * dl)) * step(0.105, dl) * step(dl, 0.2);
			float disc = 1.0 - smoothstep(0.078, 0.088, dl);
			c = mix(c, brass * 1.1, max(ray, disc));
			em += vec3(1.0, 0.7, 0.25) * disc * (0.22 + 0.08 * sin(TIME * 1.3 + cell));
		} else {
			float cres = (1.0 - smoothstep(0.105, 0.115, dl)) * smoothstep(0.085, 0.095, length(d - vec2(0.05, 0.025)));
			c = mix(c, vec3(0.6, 0.63, 0.7), cres);
		}
	}
#elif STYLE == 13
	// The Bluefire Catacomb (floor 12, version 396): a wall of black glass in big three-sided
	// facets, with small arched furnace doors along its foot, the blue fire behind their bars.
	const float TS = 1.25;
	vec2 q = vec2(uv.x - height * 0.57735, height * 1.1547005) / TS;
	vec2 qi = floor(q);
	vec2 qf = fract(q);
	float upper = step(1.0, qf.x + qf.y);
	vec3 bary = upper > 0.5 ? vec3(1.0 - qf.x, 1.0 - qf.y, qf.x + qf.y - 1.0) : vec3(qf.x, qf.y, 1.0 - qf.x - qf.y);
	float rb = h(vec2(qi.x * 2.0 + upper, qi.y));
	float edge = min(bary.x, min(bary.y, bary.z)) * TS * 0.8660254;
	c = vec3(0.1, 0.075, 0.07) * (0.55 + 0.9 * rb) * (0.9 + 0.2 * fine);
	c += vec3(0.16, 0.07, 0.035) * (1.0 - smoothstep(0.015, 0.05, edge));   // (v409: edges lit by the furnace)
	c *= 1.0 - 0.7 * (1.0 - smoothstep(0.004, 0.012, edge));
	rough = 0.25;
	if (top > 0.5) {
		c = vec3(0.075, 0.055, 0.05) * (0.85 + 0.3 * fine);
	} else {
		float dx = (fract(uv.x / 2.4) - 0.5) * 2.4;
		float dy = height - 0.22;
		float sd = dy < 0.5 ? abs(dx) - 0.32 : length(vec2(dx, dy - 0.5)) - 0.32;
		sd = max(sd, -dy);
		float door = 1.0 - smoothstep(0.0, 0.015, sd);
		float frame = (1.0 - smoothstep(0.07, 0.085, sd)) * (1.0 - door);
		float bars = 1.0 - smoothstep(0.02, 0.03, abs(fract(dx / 0.16 + 0.5) - 0.5) * 0.16);
		vec3 iron = vec3(0.11, 0.115, 0.13) * (0.8 + 0.4 * fine);
		c = mix(c, iron, frame);
		c = mix(c, vec3(0.008, 0.01, 0.02), door);
		c = mix(c, iron * 1.2, bars * door);
		vec3 fire = seam.a > 0.0 ? seam.rgb : vec3(0.15, 0.5, 1.0);
		float fl = texture(blobs, vec2(uv.x * 0.5, height * 0.4 - TIME * 0.12)).r;
		em += fire * door * (1.0 - bars) * (0.3 + 0.9 * smoothstep(0.35, 0.75, fl)) * (1.0 - smoothstep(0.0, 1.0, dy));
		em += fire * (1.0 - door) * (1.0 - frame) * (1.0 - smoothstep(0.0, 0.4, sd)) * 0.07;
	}
#elif STYLE == 14
	// The Lantern Rooftops (the New Year event): a stone foot, lacquered posts, paper screens lit
	// from behind with someone passing now and then, and a painted beam under the eaves.
	const vec3 GOLD = vec3(0.6, 0.41, 0.14);
	const vec3 LAC = vec3(0.3, 0.035, 0.028);
	float px = fwidth(uv.x) + fwidth(uv.y);
	if (top > 0.5) {
		c = vec3(0.05, 0.12, 0.125) * (0.7 + 0.5 * fine) * (0.6 + 0.6 * abs(sin(uv.y * 8.7)));
		rough = 0.5;
	} else {
		float bay = floor(uv.x / 2.0);
		float bx = (fract(uv.x / 2.0) - 0.5) * 2.0;
		float hb = h(vec2(bay, 2.0));
		if (height < 0.5) {
			vec2 q = vec2(uv.x / 0.8 + 0.5 * floor(height / 0.25), height / 0.25);
			vec2 e = min(fract(q), 1.0 - fract(q)) * vec2(0.8, 0.25);
			c = vec3(0.11, 0.125, 0.18) * (0.8 + 0.45 * h(floor(q))) * (0.85 + 0.3 * fine);
			c *= 0.45 + 0.55 * smoothstep(0.004, 0.02, min(e.x, e.y));
		} else if (height < 1.98) {
			c = LAC * (0.8 + 0.4 * fine);
			vec2 wp = vec2(bx, height - 1.24);
			vec2 half_ = vec2(0.72, 0.58);
			vec2 wd = half_ - abs(wp);
			float in_ = min(wd.x, wd.y);
			float paper = smoothstep(0.0, 0.01 + px, in_);
			// the lattice: a square of bars with a lozenge laid over it
			float bars = min(abs(fract(wp.x / 0.24 + 0.5) - 0.5) * 0.24, abs(fract(wp.y / 0.232 + 0.5) - 0.5) * 0.232);
			float loz = abs(abs(wp.x) * 0.75 + abs(wp.y) - 0.36);
			float lat = 1.0 - smoothstep(0.012, 0.02 + px, min(bars, loz * 0.8));
			float glow = (0.35 + 0.65 * hb) * (0.8 + 0.35 * smoothstep(0.7, 0.0, length(wp * vec2(0.8, 1.0))));
			glow *= 0.93 + 0.07 * sin(TIME * 1.7 + hb * 30.0);
			// a shadow passing behind the paper
			float sx = wp.x - sin(TIME * (0.16 + 0.1 * hb) + hb * 20.0) * 1.8;
			float body_ = min(length(vec2(sx, wp.y - 0.12)) - 0.14, length(max(abs(vec2(sx, wp.y + 0.36)) - vec2(0.12, 0.3), 0.0)) - 0.08);
			glow *= 1.0 - 0.6 * (1.0 - smoothstep(-0.02, 0.07, body_)) * step(0.45, hb);
			c = mix(c, vec3(0.55, 0.38, 0.2) * (0.85 + 0.3 * fine), paper);
			c = mix(c, vec3(0.1, 0.03, 0.02), max(lat, 1.0 - smoothstep(0.03, 0.04 + px, abs(in_ - 0.0))) * step(-0.05, in_));
			em += vec3(1.0, 0.5, 0.17) * glow * paper * (1.0 - lat) * 0.42;
			em += vec3(1.0, 0.4, 0.12) * (1.0 - paper) * (1.0 - smoothstep(0.0, 0.3, -in_)) * 0.02;
			rough = 0.55;
		} else {
			// painted beam: gold lines round jade and blue lozenges
			c = vec3(0.05, 0.16, 0.17);
			vec2 lp = vec2((fract(uv.x / 0.5) - 0.5) * 0.5, height - 2.22);
			float lz = abs(lp.x) * 0.7 + abs(lp.y) - 0.13;
			c = mix(c, vec3(0.06, 0.09, 0.26), 1.0 - smoothstep(0.0, 0.01 + px, lz));
			c = mix(c, GOLD, 1.0 - smoothstep(0.01, 0.018 + px, min(abs(lz), min(abs(height - 2.02), abs(height - 2.42)))));
			c = mix(c, vec3(0.45, 0.07, 0.05), 1.0 - smoothstep(0.03, 0.035 + px, length(lp)));
			c *= 0.8 + 0.4 * fine;
		}
		// the posts
		float pd = abs(abs(bx) - 1.0);
		float post = 1.0 - smoothstep(0.115, 0.12 + px, pd);
		vec3 pc = vec3(0.38, 0.04, 0.03) * (0.35 + 0.85 * sqrt(max(1.0 - pd * pd / 0.0145, 0.0)));
		float ph = min(abs(height - 0.55), abs(height - 1.92));
		pc = mix(pc, GOLD * (0.4 + 0.8 * sqrt(max(1.0 - pd * pd / 0.0145, 0.0))), 1.0 - smoothstep(0.035, 0.04 + px, ph));
		c = mix(c, pc, post * step(0.42, height));
		em *= 1.0 - post;
		rough = mix(rough, 0.4, post);
	}
#endif
	// Darker at the foot of the wall, where the floor meets it.
	float foot = mix(0.55, 1.0, smoothstep(0.0, 0.7, height));
	// Version 162: the tops of the walls sit darker (the near wall's top is the strip along
	// the bottom of the screen, and it was brighter than the floor it frames).
	ALBEDO = c * foot * mix(1.0, 0.68, top);
	ROUGHNESS = rough;
	EMISSION = em;
}
"""


## The low near ledge: the floor's stone, darker, without the floor's fire, water or blood.
static func _ledge_material(look: Dictionary) -> Material:
	var m := _floor_material(look, 0) as ShaderMaterial
	m.set_shader_parameter("tint", (look.floor as Color) * 0.5)
	m.set_shader_parameter("grime_amount", 0.0)
	m.set_shader_parameter("blood", 0.0)
	m.set_shader_parameter("seam", Color(0, 0, 0, 0))
	m.set_shader_parameter("water", Color(0, 0, 0, 0))
	m.set_shader_parameter("spores", Color(0, 0, 0, 0))
	m.set_shader_parameter("half_size", Vector2(100, 100))
	m.set_shader_parameter("ledge", 1.0)
	m.set_shader_parameter("torch_amount", 0.0)
	return m


## Version 358: the place's own floor carried on past the near parapet, a little darker
## (out of the fight), without blood or torchlight.
static func _gallery_material(look: Dictionary, centre_z: float) -> Material:
	var m := _floor_material(look) as ShaderMaterial
	m.set_shader_parameter("shift", Vector2(0, centre_z))
	m.set_shader_parameter("dim", GALLERY_DIM)
	m.set_shader_parameter("blood", 0.0)
	m.set_shader_parameter("torch_amount", 0.0)
	return m


const GALLERY_DIM := 0.9   # (v507: 0.72 read as a dark band under the buttons)


## Every light costs a lot on phones, so High keeps the far and near pairs of torch
## lights (with a longer reach to cover the middle) and Low keeps only the middle pair.
## The torch flames themselves always show.
func apply_graphics(high: bool) -> void:
	_apply_low(not high)
	FloorShade.apply(self)
	BossArena.graphics(self, high)
	for i in _torch_lights.size():
		# (a long hall has three pairs in each part: the far part's come on as the gate opens,
		# and then the pair at the hero's back goes out, so no more than usual are ever in sight)
		var pair := i % 6
		var keep := (pair != 2 and pair != 3) if high else (pair == 2 or pair == 3)
		if is_hall():
			keep = keep and (i < 6 if gate_shut() else (i >= 6 or not high or pair < 2))
		_torch_lights[i].visible = keep
		_torch_lights[i].omni_range = 9.5 if high else 11.0
		_torch_lights[i].light_energy = Floors.current().torch_energy * (1.0 if high else 1.2) * torch_k


## Version 366 (boss entrances): the wall torches blaze up in `col` and settle back.
func flare(col: Color, seconds := 1.2) -> void:
	BossArena.flare(self, seconds)
	for l in _torch_lights:
		if not is_instance_valid(l) or not (l is Flicker):
			continue
		var f := l as Flicker
		var base := f._base
		var was := f.light_color
		f._base = base * 3.2
		f.light_color = was.lerp(col, 0.75)
		var tw := f.create_tween().set_parallel(true)
		tw.set_ignore_time_scale(true)
		tw.tween_property(f, "_base", base, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(f, "light_color", was, seconds)


## 745 review fix 6 ("the room's exit gate looks like greybox"): the door frame gets a
## stone arch of cut blocks under its lintel, plinths and caps on its posts, a keystone
## with the crypt's skull, and two iron brackets with flames (no lights: those cost).
func _dress_gate(door: Node3D, trim: Material, dark: Material) -> void:
	if BossArena.on():
		return   # (its own gate stands round the way out)
	if LanternDress.on():
		LanternDress.gate(door)
		return
	var stone := trim
	var fz := 0.28   # (the face of the frame, toward the room)
	for side: float in [-1.0, 1.0]:
		var px := side * (DOOR_HALF + 0.2)
		U.box(door, Vector3(0.74, 0.34, 1.5), stone, Vector3(px, 0.17, -0.4))
		U.box(door, Vector3(0.7, 0.2, 1.46), stone, Vector3(px, 2.86, -0.4))
		U.box(door, Vector3(0.6, 0.05, 0.05), dark, Vector3(px, 1.1, fz + 0.03))
		U.box(door, Vector3(0.6, 0.05, 0.05), dark, Vector3(px, 2.0, fz + 0.03))
		# an iron bracket and its flame
		var brk := U.box(door, Vector3(0.08, 0.08, 0.34), dark, Vector3(px + side * 0.12, 2.2, fz + 0.16))
		brk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cup := CylinderMesh.new()
		cup.top_radius = 0.12
		cup.bottom_radius = 0.06
		cup.height = 0.14
		cup.radial_segments = 10
		var cm := MeshInstance3D.new()
		cm.mesh = cup
		cm.material_override = dark
		cm.position = Vector3(px + side * 0.12, 2.3, fz + 0.33)
		door.add_child(cm)
		var fl := CylinderMesh.new()
		fl.top_radius = 0.0
		fl.bottom_radius = 0.1
		fl.height = 0.32
		fl.radial_segments = 8
		var fm := MeshInstance3D.new()
		fm.mesh = fl
		fm.material_override = U.mat(Color(1.0, 0.62, 0.2), 0.0, 3.0)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fm.position = Vector3(px + side * 0.12, 2.52, fz + 0.33)
		door.add_child(fm)
	# the arch: nine cut blocks round a half circle springing from the post caps
	var r := DOOR_HALF + 0.05
	var cy := 2.95
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		var at := Vector3(cos(a) * r, cy + sin(a) * r * 0.42, fz + 0.06)
		var tang := Vector2(-sin(a) * r, cos(a) * r * 0.42)
		var blk := U.box(door, Vector3(0.3, 0.38, 0.3), stone, at)
		blk.rotation.z = atan2(tang.y, tang.x) - PI * 0.5 + PI * 0.5
		if i == 5:
			blk.scale = Vector3(1.2, 1.3, 1.1)
	# the keystone's skull
	var bone := U.mat(Color(0.9, 0.86, 0.76), 0.5)
	U.sphere(door, 0.16, bone, Vector3(0, cy + r * 0.42 + 0.02, fz + 0.24))
	U.box(door, Vector3(0.16, 0.1, 0.1), bone, Vector3(0, cy + r * 0.42 - 0.13, fz + 0.24))
	for ex: float in [-0.06, 0.06]:
		U.sphere(door, 0.045, U.mat(Color(0.05, 0.03, 0.04), 0.9), Vector3(ex, cy + r * 0.42 + 0.0, fz + 0.38))


func _build_door(trim: Material, dark: Material) -> void:
	var door := Node3D.new()
	door.position = Vector3(0, 0, -HALF_L)
	add_child(door)
	if BossArena.on():
		trim = U.mat((Floors.current().trim as Color).darkened(0.6), 0.95)   # (the plain frame steps back behind the arena's own gate)
	U.box(door, Vector3(0.5, 3.2, 1.3), trim, Vector3(-DOOR_HALF - 0.2, 1.6, -0.4))
	U.box(door, Vector3(0.5, 3.2, 1.3), trim, Vector3(DOOR_HALF + 0.2, 1.6, -0.4))
	U.box(door, Vector3(DOOR_HALF * 2 + 0.9, 0.5, 1.3), trim, Vector3(0, 3.2, -0.4))
	_dress_gate(door, trim, dark)
	U.box(door, Vector3(DOOR_HALF * 2, 2.8, 0.2), dark, Vector3(0, 1.4, -2.2))
	_exit_glow = U.box(door, Vector3(DOOR_HALF * 2, 2.8, 0.05), U.mat(Color(0.25, 0.45, 1.0), 1.0, 2.0), Vector3(0, 1.4, -2.0))
	_exit_glow.visible = false

	_portcullis = Node3D.new()
	_portcullis.position = Vector3(0, 0, -0.1)
	door.add_child(_portcullis)
	# (745 review fix 6, "an untextured grey box gate every player walks through"): forged
	# iron with rivets and spiked feet, not flat sticks
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.2, 0.23)
	iron.metallic = 0.75
	iron.roughness = 0.38
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.07
	spike.height = 0.22
	spike.radial_segments = 6
	for i in 6:
		var x := lerpf(-DOOR_HALF + 0.15, DOOR_HALF - 0.15, i / 5.0)
		var bar := CylinderMesh.new()
		bar.top_radius = 0.05
		bar.bottom_radius = 0.05
		bar.height = 2.7
		bar.radial_segments = 8
		var bm := MeshInstance3D.new()
		bm.mesh = bar
		bm.material_override = iron
		bm.position = Vector3(x, 1.57, 0)
		_portcullis.add_child(bm)
		var sm := MeshInstance3D.new()
		sm.mesh = spike
		sm.material_override = iron
		sm.position = Vector3(x, 0.13, 0)
		sm.rotation.x = PI
		_portcullis.add_child(sm)
	for y: float in [1.0, 2.1]:
		U.box(_portcullis, Vector3(DOOR_HALF * 2, 0.12, 0.14), iron, Vector3(0, y, 0))
		for i in 6:
			U.sphere(_portcullis, 0.045, iron, Vector3(lerpf(-DOOR_HALF + 0.15, DOOR_HALF - 0.15, i / 5.0), y, 0.08))
	# (round-6 fix 5: the gate's 26 bars, spikes and rivets drawn as one; it only ever rises
	# as a whole, which carries its batch with it)
	RoomBatch.build(_portcullis)

	_exit_light = OmniLight3D.new()
	_exit_light.light_color = Color(0.4, 0.6, 1.0)
	_exit_light.omni_range = 6.0
	_exit_light.light_energy = 0.0
	_exit_light.visible = false   # a light at zero energy still costs a pass on phones
	_exit_light.position = Vector3(0, 1.5, 0.8)
	door.add_child(_exit_light)


func _add_torch(pos: Vector3, facing: float) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var prefab := Art.get_model(Art.TORCH)
	if LanternDress.on():
		LanternDress.torch(root, facing)   # (paper lanterns, no open flame)
	elif prefab:
		Art.place_prop(prefab, root, 0.9)
	else:
		U.box(root, Vector3(0.3, 0.12, 0.12), U.mat(Color(0.2, 0.18, 0.16), 0.5), Vector3(0.15 * facing, -0.15, 0))
		U.box(root, Vector3(0.1, 0.4, 0.1), U.mat(Color(0.35, 0.22, 0.12)), Vector3(0.25 * facing, 0, 0))
		var flame := U.sphere(root, 0.13, U.mat(Color(1.0, 0.6, 0.2), 1.0, 4.0), Vector3(0.25 * facing, 0.28, 0))
		flame.scale = Vector3(1, 1.5, 1)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := Flicker.new()
	light.light_color = Floors.current().torch
	light.omni_range = 7.0
	light.light_energy = 1.4
	light.position = Vector3(0.8 * facing, 0.4, 0)
	root.add_child(light)
	_torch_lights.append(light)


## Version 409 (re-review fix 9): the side walls were blank slabs from end to end. Now each
## has a skirting at its foot and stone pilasters standing out of it between the torches
## and the wall pieces (torches at z -6, 0, 6; pieces at -3, 3), each with a cap. One mesh
## for all of them, in the place's trim colour.
func _build_wall_trims(trim: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	var pieces := []
	for side in [-1.0, 1.0]:
		var x: float = side * HALF_W
		pieces.append([Vector3(0.16, 0.26, HALF_L * 2), Vector3(x - side * 0.08, 0.13, 0)])   # skirting
		for z in along([-8.4, -4.5, 4.5, 8.4]):
			pieces.append([Vector3(0.22, WALL_H, 0.46), Vector3(x - side * 0.11, WALL_H * 0.5, z)])   # pilaster
			pieces.append([Vector3(0.32, 0.16, 0.6), Vector3(x - side * 0.15, WALL_H - 0.12, z)])   # its cap
			pieces.append([Vector3(0.3, 0.3, 0.58), Vector3(x - side * 0.14, 0.15, z)])   # its foot
	for pc in pieces:
		var sz: Vector3 = pc[0]
		st.append_from(box, 0, Transform3D(Basis.from_scale(sz), pc[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = trim
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


var _low_blobs: Node3D
## v485 (review of 479, fix 10): how high the Low shadow spots float. At 2.5 cm they sat
## under the places' raised floor slabs and painted floors, so no still ever showed one.
const BLOB_Y := 0.12

## Version 409 (re-review fix 9): Low graphics. The floor's painted light (low_gfx above),
## and a soft dark spot under each pillar and piece of cover standing in for the shadows
## Low has none of (skeletons already have theirs).
func _apply_low(on: bool) -> void:
	_set_low(self, 1.0 if on else 0.0)
	if on and _low_blobs == null and not obstacles.is_empty():
		_low_blobs = Node3D.new()
		add_child(_low_blobs)
		# Version 681 (review of 662, fix 5): the stamped shadows (v502: a dark box or disc
		# under each prop, turned to the light) are gone. They floated beside long pieces as
		# hard black diamonds. The room's real shadows are baked into the floor instead
		# (FloorShade).
		var plane := PlaneMesh.new()
		plane.size = Vector2(1, 1)
		# One warm pool of lamplight in the middle of the room and one under each torch: on
		# Low the torches cast no light, so the floor was one flat tone.
		var warm := StandardMaterial3D.new()
		warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		warm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		warm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		warm.albedo_texture = U.soft_circle()
		var tc: Color = Floors.current().get("torch", Color(1.0, 0.7, 0.4))
		warm.albedo_color = Color(tc.r, tc.g * 0.9, tc.b * 0.75, 0.2)
		warm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var pools := []
		for z in along([-1.0]):
			pools.append([Vector3(0, BLOB_Y - 0.01, z), 8.5])
		for z in along([-6.0, 0.0, 6.0]):
			pools.append([Vector3(-HALF_W + 0.6, BLOB_Y - 0.01, z), 3.6])
			pools.append([Vector3(HALF_W - 0.6, BLOB_Y - 0.01, z), 3.6])
		for pl in pools:
			var q := MeshInstance3D.new()
			q.mesh = plane
			q.material_override = warm
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.transform = Transform3D(Basis.from_scale(Vector3.ONE * float(pl[1])), pl[0])
			_low_blobs.add_child(q)
	if _low_blobs:
		_low_blobs.visible = on


## v564: the warm floors, where Low's painted light turned the colour to brown haze.
const WARM_LOW := ["Ember Catacomb", "Sandfall Tomb", "Clockwork Foundry", "Furnace Catacomb", "Gilded Crypt", "Sunken Gold Vault", "Candlelit Library"]

static func low_warm() -> float:
	return 1.0 if str(Floors.current().get("name", "")) in WARM_LOW else 0.0


static func _set_low(n: Node, v: float) -> void:
	if n is MeshInstance3D:
		var m := (n as MeshInstance3D).material_override
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.code.contains("low_gfx"):
			(m as ShaderMaterial).set_shader_parameter("low_gfx", v)
			(m as ShaderMaterial).set_shader_parameter("low_warm", low_warm())
	for c in n.get_children():
		if c is Node3D:
			_set_low(c, v)


func _read_layout(layout: Array) -> void:
	var pit_cells: Array[Vector2i] = []
	var bridge_cells: Array[Vector2i] = []
	var stone := U.mat(Color(0.44, 0.42, 0.48), 0.9)
	var wood := U.mat(Color(0.47, 0.3, 0.16), 0.85)
	var iron := U.mat(Color(0.2, 0.2, 0.22), 0.4)
	for row in mini(rows, layout.size()):
		var line: String = layout[row]
		for col in mini(cols, line.length()):
			var ch := line[col]
			var p := cell_to_world(col, row)
			match ch:
				"#":
					_add_obstacle(p, 0.6, "box", WALL_H + 0.4)
					_pillar_at(p, stone)
				"W":
					# Version 425 (re-review of v420, fix 8): a low wall from the side wall to a
					# pillar (RoomPlan "aisle"); a run of W cells is built once, as one wall.
					_add_obstacle(p, 0.72, "box", 1.1)
					if col == 0 or line[col - 1] != "W":
						var end := col
						while end + 1 < line.length() and line[end + 1] == "W":
							end += 1
						_low_wall(row, col, end)
				"O":
					_add_obstacle(p, 1.6, "round", 1.6)
					_shrine(p, stone)
				"b":
					_add_obstacle(p, 0.45, "round", 1.0)
					var prefab := Art.get_model(Art.BARREL)
					if Props.add_cover(_anchor(p), "b"):   # (version 256: the floor's own cover)
						pass
					elif prefab:
						Art.place_prop(prefab, _anchor(p), 1.0)
					else:
						U.cylinder(self, 0.4, 0.95, wood, p)
						U.cylinder(self, 0.42, 0.06, iron, p + Vector3.UP * 0.2)
						U.cylinder(self, 0.42, 0.06, iron, p + Vector3.UP * 0.7)
				"c":
					_add_obstacle(p, 0.6, "box", 1.2)
					var prefab := Art.get_model(Art.CRATES)
					if Props.add_cover(_anchor(p), "c"):   # (version 256: the floor's own cover)
						pass
					elif prefab:
						Art.place_prop(prefab, _anchor(p), 1.4)
					else:
						var a := U.box(self, Vector3.ONE * 0.9, wood, p + Vector3.UP * 0.45)
						a.rotation.y = randf_range(-0.3, 0.3)
						var b := U.box(self, Vector3.ONE * 0.55, wood, p + Vector3(0.1, 1.175, 0.05))
						b.rotation.y = randf_range(0.3, 0.9)
				"P":
					pit_cells.append(Vector2i(col, row))
				"=":
					bridge_cells.append(Vector2i(col, row))
				"S":
					# v631 (PlacePlans): a long piece over two cells, built once from its far cell
					_add_obstacle(p, 0.62, "box", 0.95)
					if row == 0 or col >= (layout[row - 1] as String).length() or (layout[row - 1] as String)[col] != "S":
						PlacePlans.long_piece(self, p)
						obstacles[-1]["long"] = 1   # (v663: the far cell carries the piece's one Low shadow)
					else:
						obstacles[-1]["long"] = 2
				"B":
					# v631 (PlacePlans): a conveyor belt across the room, built once per row,
					# each running the other way to the one before
					if col == 0 or line[col - 1] != "B":
						belts.append(PlacePlans.build_belt(self, row, 1.0 if belts.size() % 2 == 0 else -1.0))
				"^":
					if Game.ftue_room() != 1:   # no spikes in the tutorial's first room (version 149)
						var trap := SpikeTrap.new()
						add_child(trap)
						trap.position = p
				"G":
					# (long_floor.gd) the gate across a long hall, built once from its first cell
					_add_obstacle(p, 0.72, "box", 1.1)
					obstacles[-1]["gate"] = true
					if col == 0 or line[col - 1] != "G":
						var end := col
						while end + 1 < line.length() and line[end + 1] == "G":
							end += 1
						_build_gate(row, col, end)
				FeastHall.TABLE, FeastHall.KEGS, FeastHall.POT, FeastHall.THRONE:
					FeastHall.piece(self, ch, row, col, layout)
				HuntHall.TREE, HuntHall.STONE, HuntHall.GREEN, HuntHall.STAG:
					HuntHall.piece(self, ch, row, col)
				"m", "w", "a", "g", "K", "L", "x", "t", "s":
					# (a long hall's far part holds its skeletons back until the gate opens)
					(far_spawns if is_hall() and p.z < 0.0 else spawns).append({"kind": ch, "pos": p})
	if not pit_cells.is_empty():
		_build_pits(pit_cells, bridge_cells)
	BossArena.lay(self)


## The place's own pillar standing at `p` (each crypt has its own, version 134).
func _pillar_at(p: Vector3, stone: Material) -> void:
	var first := get_child_count()
	_pillar_body(p, stone)
	# (v427: marked, so the title can set aside a pillar standing in front of the King)
	for i in range(first, get_child_count()):
		get_child(i).set_meta("pillar", true)


func _pillar_body(p: Vector3, stone: Material) -> void:
	if BossArena.pillar(self, p):
		return
	# Each crypt has its own pillars (version 134); Frostfall Hall's timber posts,
	# the Sandfall Tomb's lotus columns, the Amethyst Mine's rock columns, the
	# Whispering Library's bookcases, the Clockwork Foundry's iron columns and the
	# Starfall Abyss's broken floating columns are made in code (props.gd).
	var kind := str(Floors.current().get("pillar", ""))
	if kind == "lacquer":
		LanternDress.pillar(_anchor(p))
	elif kind == "iron":
		Props.add_iron_column(_anchor(p))
	elif kind == "furnace":
		Props.add_furnace_column(_anchor(p))   # (v417: floor 12's own)
	elif kind == "drift":
		Props.add_drift_column(_anchor(p))
	elif kind == "stone":
		HuntHall.put(self, "WStone", p, 1.35)   # (Hunter's Week: a standing stone each side of the gate)
	elif kind == "timber" or kind == "feast" or kind == "lotus" or kind == "rock" or kind == "shelf" or kind == "sunpost":
		var post := MeshInstance3D.new()
		match kind:
			"timber": post.mesh = Props.timber_post()
			"feast": post.mesh = FeastHall.post()
			"lotus": post.mesh = Props.lotus_column()
			"rock": post.mesh = Props.rock_column()
			"sunpost": post.mesh = Props.sun_column()
			_: post.mesh = Props.bookcase_column()
		var anchor := _anchor(p)
		anchor.add_child(post)
		if kind == "shelf":
			anchor.rotation.y = PI / 2 * randi_range(0, 3)   # (square: kept square to the room)
	else:
		_add_pillar(p, stone)


# ---------------------------------------------------------------- room plans (v425)

## Version 425 (re-review of v420, fix 8, "rooms that differ"): the critics saw the same
## pillars-and-ring stamp in every room of a floor. A combat room now takes one of three
## plans: the open "hall" (as drawn), an "aisle" (low walls run from the side walls to the
## pillars, so the room is a long nave with alcoves) or a "shrine" (a round dais with the
## place's pillar in the middle of the room, to fight around).
const PLANS := ["hall", "aisle", "shrine"]

## Version 507 (review of 499, fix 8, "room shapes"): each place has its own three plans, built
## round its own middle: a pit to fight round, a chasm crossed by a bridge, or a ring of the
## place's pillars (the Library's ring of shelves) round an open floor with the seal in it.
## Version 515 (review of 509, fix 7): every place has a "shrine" room now, its dais carrying
## the place's own centre piece (centre_piece.gd); floor 12 (the Furnace Catacomb) has its own
## set, with no lava chasm (the one it shared with floor 3 pinned the hero out of sight).
## Version 549 (review of 539, fix 7, "room 1 is the same pit on floors 2, 8, 9 and 10"):
## the sets are ordered so each floor's first room opens on a different plan (room 1 takes
## set[floor % 3]): a shrine on floors 1, 2, 5, 10 and 12, a chasm on 3, 6 and 9, a ring of
## pillars on 4, 7 and 8. Floor 1's first room is the King's throne and altar.
const PLAN_SETS := {
	"bone": ["ring", "shrine", "pit"],
	"ice": ["chasm", "pit", "shrine"],
	"ember": ["chasm", "pit", "shrine"],
	"water": ["chasm", "pit", "shrine"],
	"fungus": ["pit", "ring", "shrine"],
	"sand": ["pit", "ring", "shrine"],
	"mine": ["chasm", "ring", "shrine"],
	"library": ["shrine", "pit", "ring"],
	"foundry": ["chasm", "pit", "shrine"],
	"abyss": ["chasm", "shrine", "pit"],
	"furnace": ["shrine", "pit", "ring"],
	"roof": ["chasm", "ring", "pit"],   # (Lantern Night's rooftops: the gap between two houses)
}

static func plan_set() -> Array:
	var look := Floors.current()
	if PLAN_SETS.has(str(look.get("set", ""))):
		return PLAN_SETS[str(look.get("set", ""))]
	return PLAN_SETS.get(str(look.get("props", "")), PLANS)

const PIT_ROWS := [5, 8]      # the middle pit: rows 5-8, columns 3-5
const CHASM_ROWS := [9, 10]   # the chasm: rows 9-10 wall to wall, the bridge on columns 3-5
## (v510: the side pair moved in from columns 1 and 7: a pillar there closed the lane by the
## wall for a big skeleton, and a Tomb Mummy stuck in it)
const RING := [Vector2i(2, 4), Vector2i(6, 4), Vector2i(2, 7), Vector2i(6, 7), Vector2i(2, 10), Vector2i(6, 10)]

## Puts `ch` on each cell; a skeleton standing there is set down on a free cell of the far half.
static func _stamp(out: Array, cells: Array, ch: String) -> void:
	var moved := []
	for c: Vector2i in cells:
		if c.y >= out.size():
			continue
		var line: String = out[c.y]
		if c.x >= line.length():
			continue
		var was := line[c.x]
		if not (was in [".", "#", "b", "c", "W", "o", "O", "^", "P", "="]):
			moved.append(was)
		out[c.y] = line.substr(0, c.x) + ch + line.substr(c.x + 1)
	for m in moved:
		var done := false
		for row in [3, 2, 4, 5, 6, 1, 7]:
			for col in [4, 2, 6, 3, 5, 1, 7]:
				if done or row >= out.size():
					continue
				var line: String = out[row]
				if line[col] == "." and not _near(out, Vector2i(col, row), "P="):
					out[row] = line.substr(0, col) + m + line.substr(col + 1)
					done = true

static func _near(out: Array, c: Vector2i, chars: String) -> bool:
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var r := c.y + dr
			var k := c.x + dc
			if r >= 0 and r < out.size() and k >= 0 and k < (out[r] as String).length() and chars.contains((out[r] as String)[k]):
				return true
	return false

## Version 631 (12-critic review of 609, fix 6): room `index` of floor `floor_num`'s plan.
## The first, third and fifth rooms take the shared plans in turn as before (room 1 the same
## as since v549); the second and fourth take the place's own two (PlacePlans).
## Version 649 (12-critic review of 633, fix 3, "rooms 1, 3 and 5 of every place get their own
## plan around a big structure; the shared pit and chasm retire"): the first, third and
## fifth rooms take the place's three big-structure rooms (PlacePlans.BIG) instead.
static var _force_plan := "?"   # (lab arg plan=NAME: every room on that plan)

static func plan_for(index: int, floor_num: int) -> String:
	if _force_plan == "?":
		_force_plan = ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("plan="):
				_force_plan = a.substr(5)
	if _force_plan != "" and Game.state != Game.State.TITLE:
		return _force_plan
	var set := plan_set()
	var own := PlacePlans.own()
	if own.size() < 2:
		return set[(index + floor_num) % set.size()]
	var big := PlacePlans.big()
	var order := [set[floor_num % set.size()], own[0], set[(floor_num + 1) % set.size()], own[1], set[(floor_num + 2) % set.size()]]
	if big.size() >= 3:
		order = [big[0], own[0], big[1], own[1], big[2]]
	# (80-critic review fix 4, Dec 19: the five plans come in a new order each run and floor)
	if Game._plan_seed != 0 and Game.state != Game.State.TITLE:
		var rng := RandomNumberGenerator.new()
		rng.seed = Game._plan_seed + floor_num * 7919
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = order[i]
			order[i] = order[j]
			order[j] = t
	return order[index % order.size()]


static func plan_layout(layout: Array, plan: String) -> Array:
	if PlacePlans.has(plan):
		return PlacePlans.apply(layout, plan)   # (v631: the place's own rooms)
	var out := layout.duplicate()
	if plan == "pit":
		var cells := []
		for row in range(PIT_ROWS[0], PIT_ROWS[1] + 1):
			for col in range(3, 6):
				cells.append(Vector2i(col, row))
		_stamp(out, cells, "P")
		return out
	if plan == "chasm":
		var cells := []
		var deck := []
		for row in range(CHASM_ROWS[0], CHASM_ROWS[1] + 1):
			for col in Layouts.COLUMNS:
				(deck if col >= 3 and col <= 5 else cells).append(Vector2i(col, row))
		_stamp(out, cells, "P")
		_stamp(out, deck, "=")
		# (nothing set right at either end of the bridge, so it is never blocked)
		for row: int in [CHASM_ROWS[0] - 1, CHASM_ROWS[1] + 1]:
			var line: String = out[row]
			for col in range(3, 6):
				if line[col] in ["#", "b", "c", "W", "^"]:
					line = line.substr(0, col) + "." + line.substr(col + 1)
			out[row] = line
		return out
	if plan == "ring":
		# (the middle of the ring left open: its pillars and crates taken away)
		for row in range(5, 10):
			var line: String = out[row]
			for col in range(3, 6):
				if line[col] in ["#", "b", "c", "^"]:
					line = line.substr(0, col) + "." + line.substr(col + 1)
			out[row] = line
		_stamp(out, RING, "#")
		return out
	if plan == "shrine":
		# the free 3 x 3 nearest the middle of the room (rows 5-9), its centre an "O"
		# (v530, review of 519 fix 4: one row nearer the door the hero comes in by, so the
		# shrine sits mid-screen as a room opens, not in the top quarter under the top bar)
		for dr: int in [0, -1, 1, -2, 2]:
			for dc: int in [0, -1, 1]:
				var r0 := 7 + dr
				var c0 := 3 + dc
				var free := true
				for row in range(r0, r0 + 3):
					for col in range(c0, c0 + 3):
						if row >= out.size() or col >= (out[row] as String).length() or (out[row] as String)[col] != ".":
							free = false
				if free:
					for row in range(r0, r0 + 3):
						var line: String = out[row]
						out[row] = line.substr(0, c0) + ("oOo" if row == r0 + 1 else "ooo") + line.substr(c0 + 3)
					return out
		plan = "aisle"   # (no room in the middle: an aisle instead)
	if plan == "aisle":
		var walls := 0
		for row in range(2, mini(out.size(), Layouts.ROWS - 3)):
			var line: String = out[row]
			# from each side wall in to the outermost pillar on that side
			var left := line.find("#")
			var right := line.rfind("#")
			for side: Array in [[0, left - 1] if left >= 1 and left <= 3 else [], [right + 1, line.length() - 1] if right >= 5 and right <= 7 else []]:
				if side.is_empty():
					continue
				var a: int = side[0]
				var b: int = side[1]
				var ok := true
				for c in range(a, b + 1):
					if line[c] != ".":
						ok = false
				if ok:
					line = line.substr(0, a) + "W".repeat(b - a + 1) + line.substr(b + 1)
					walls += 1
			out[row] = line
		if walls == 0:
			# (no pillars to reach: two bays cut by short walls off each side)
			for row: int in [5, 9]:
				var line: String = out[row]
				for ab: Array in [[0, 1], [7, 8]]:
					if line.substr(ab[0], 2) == "..":
						line = line.substr(0, ab[0]) + "WW" + line.substr(ab[0] + 2)
				out[row] = line
	return out


## v427 (re-review of v420, fix 8, bolder pass): an open hall has a great seal let into its
## floor, two glowing rings and four spokes in the place's trim colour, so it reads as a
## room of its own beside the aisle (low walls) and the shrine (a dais). Skipped where a
## pillar stands too close to the middle.
func hall_seal() -> void:
	if LanternDress.on():
		return   # (the terrace has its own dragon laid in the middle)
	# (the most open spot of the three middle rows; the seal shrinks to fit, or is skipped)
	var best := Vector3.ZERO
	var room_k := 0.0
	for row: int in [7, 6, 8]:
		var c := cell_to_world(4, row)
		var free := 2.5
		for o: Dictionary in obstacles:
			var d: Vector3 = o.pos - c
			d.y = 0.0
			free = minf(free, d.length() - float(o.r) - 0.25)
		if free > room_k:
			room_k = free
			best = c
	if room_k < 1.3:
		return
	var k := minf(room_k / 2.3, 1.0)
	var look := Floors.current()
	var glow := U.mat(Color(look.trim).lightened(0.15), 0.6, 1.1)
	var seal := Node3D.new()
	seal.name = "HallSeal"
	seal.position = Vector3(best.x, 0.025, best.z)
	seal.scale = Vector3(k, 1.0, k)
	add_child(seal)
	for ring: Array in [[2.05, 2.3], [1.05, 1.22]]:
		var tm := TorusMesh.new()
		tm.inner_radius = ring[0]
		tm.outer_radius = ring[1]
		tm.rings = 32
		tm.ring_segments = 4
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = glow
		mi.scale = Vector3(1.0, 0.12, 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seal.add_child(mi)
	for q in 4:
		var a := TAU * q / 4.0 + PI / 4.0
		var sp := U.box(seal, Vector3(0.16, 0.03, 0.9), glow, Vector3(cos(a), 0, sin(a)) * 1.65)
		sp.rotation.y = -a + PI / 2.0
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A low wall over cells `a`..`b` of `row`, run on into the side wall it touches.
func _low_wall(row: int, a: int, b: int) -> void:
	if PlacePlans.low_wall(self, row, a, b):
		return   # (v631: a fallen log in the Grotto, a bookcase in the Library, a barricade in the Mine)
	var look := Floors.current()
	var wall := _wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(look.trim, 0.85)
	var x0 := cell_to_world(a, row).x - CELL * 0.5
	var x1 := cell_to_world(b, row).x + CELL * 0.5
	if a == 0:
		x0 = -HALF_W
	if b == cols - 1:
		x1 = HALF_W
	var z := cell_to_world(a, row).z
	var h := 1.25
	var w := x1 - x0
	var wb := U.box(self, Vector3(w, h, 0.95), wall, Vector3((x0 + x1) * 0.5, h * 0.5, z))
	wb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	U.box(self, Vector3(w + 0.1, 0.14, 1.1), trim, Vector3((x0 + x1) * 0.5, h + 0.07, z))
	# (v427, bolder pass: a lit brazier on the wall's open end, so an aisle room reads at a glance.
	# Not in a long hall: there a pair of them marks its gate, and nothing else)
	if not is_hall():
		var br := MeshInstance3D.new()
		br.mesh = Props._brazier()
		br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		br.scale = Vector3.ONE * 0.7
		br.position = Vector3((x1 - 0.45) if a == 0 else (x0 + 0.45), h + 0.12, z)
		add_child(br)
	if Props._furnace():
		# (floor 12: a furnace mouth glows in the wall's end, where the fight is)
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(x1 if a == 0 else x0, 0.0, z)
		n.rotation.y = 0.0 if a == 0 else PI
		n.scale = Vector3.ONE * 0.75
		Props._add_furnace_mouth(n)


## A round stepped dais in the middle of the room with the place's pillar on it.
func _shrine(p: Vector3, stone: Material) -> void:
	var look := Floors.current()
	var wall := _wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(look.trim, 0.85)
	if not CentrePiece.dais(self, p, str(look.get("props", "")), wall, trim):   # v530: each place its own dais
		var lo := U.cylinder(self, 1.6, 0.32, wall, p)
		lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		U.cylinder(self, 1.66, 0.08, trim, p + Vector3.UP * 0.28)
		U.cylinder(self, 1.15, 0.3, wall, p + Vector3.UP * 0.32)
		U.cylinder(self, 1.2, 0.07, trim, p + Vector3.UP * 0.58)
	# v515 (review of 509, fix 7): the place's own centre piece stands on the dais (an
	# altar, a throne, a fountain...), not one more of its pillars
	if CentrePiece.build(self, p + Vector3.UP * 0.6, str(look.get("props", ""))):
		pass
	elif Props._furnace():
		Props.add_furnace_column(_anchor(p + Vector3.UP * 0.6))   # (floor 12: a kiln in the middle)
	else:
		_pillar_at(p + Vector3.UP * 0.6, stone)


func _add_pillar(p: Vector3, stone: Material) -> void:
	# Version 575 (review of 567, fix 3): each place's own carved column (crypt_column.gd)
	# instead of a plain KayKit block pillar.
	var kind := str(Floors.current().get("props", ""))
	if CryptColumnArt.has_look(kind):
		CryptColumnArt.add(_anchor(p), kind)
		return
	var prefab := Art.get_model(str(Floors.current().get("pillar", Art.PILLAR)))
	if prefab == null:
		prefab = Art.get_model(Art.PILLAR)
	if prefab:
		var pillar := Art.place_prop(prefab, _anchor(p), WALL_H + 0.4)
		# Some crypt pillars are chunky: keep them no wider than the old one, so
		# what you see matches what blocks you.
		var wide := Art.width_of(pillar)
		if wide > 1.25:
			pillar.scale.x *= 1.25 / wide
			pillar.scale.z *= 1.25 / wide
	else:
		U.box(self, Vector3(1.2, 0.3, 1.2), stone, p + Vector3.UP * 0.15)
		U.cylinder(self, 0.45, WALL_H + 0.4, stone, p)
		U.box(self, Vector3(1.1, 0.25, 1.1), stone, p + Vector3.UP * (WALL_H + 0.4))


func _anchor(p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = randf() * TAU
	add_child(n)
	return n


func _add_obstacle(p: Vector3, r: float, shape := "round", tall := 1.0) -> void:
	obstacles.append({"pos": p, "r": r, "shape": shape, "tall": tall})


# ---------------------------------------------------------------- pits (v507)

const PIT_DEPTH := 2.4
const BRIDGE_W := 2.6
## Each place's pit: the colour at the bottom, the glow there and how far it climbs the
## walls, how much it flows, and stars (the Abyss falls away into the void).
const PIT_LOOKS := {
	"bone": {"deep": Color(0.2, 0.17, 0.14), "glow": Color(0.95, 0.85, 0.6), "k": 0.35, "flow": 0.0, "bones": 1.0},
	"ice": {"deep": Color(0.02, 0.09, 0.16), "glow": Color(0.4, 0.8, 1.0), "k": 0.7, "flow": 0.3},
	"ember": {"deep": Color(0.35, 0.04, 0.0), "glow": Color(1.0, 0.5, 0.1), "k": 1.1, "flow": 1.0},
	# (Archero 2 review fix 2, "calmer floors 4 and 6": the grotto's and the vault's pits glow
	# about half as high up their walls, in a softer colour; the mine's a little less)
	"water": {"deep": Color(0.0, 0.08, 0.1), "glow": Color(0.2, 0.55, 0.6), "k": 0.4, "flow": 0.5},
	"fungus": {"deep": Color(0.02, 0.07, 0.03), "glow": Color(0.35, 0.7, 0.42), "k": 0.42, "flow": 0.3},
	"sand": {"deep": Color(0.42, 0.3, 0.15), "glow": Color(0.95, 0.75, 0.4), "k": 0.3, "flow": 0.6},
	"mine": {"deep": Color(0.07, 0.02, 0.12), "glow": Color(0.8, 0.4, 1.0), "k": 0.6, "flow": 0.1},
	"library": {"deep": Color(0.03, 0.03, 0.1), "glow": Color(0.5, 0.55, 1.0), "k": 0.6, "flow": 0.2},
	"foundry": {"deep": Color(0.01, 0.07, 0.13), "glow": Color(0.3, 0.85, 1.0), "k": 1.0, "flow": 0.6},   # (v575: blue coolant; floors 3, 9 and 12 were all orange)
	"abyss": {"deep": Color(0.03, 0.01, 0.08), "glow": Color(0.55, 0.55, 1.0), "k": 0.5, "flow": 0.1, "stars": 1.0, "depth": 7.0},
	"roof": {"deep": Color(0.03, 0.03, 0.09), "glow": Color(1.0, 0.55, 0.22), "k": 0.5, "flow": 0.0, "stars": 0.7, "depth": 7.0},
}

func _build_pits(cells: Array[Vector2i], deck: Array[Vector2i]) -> void:
	var look := Floors.current()
	var trim := U.mat(look.trim, 0.85)
	# Dec 19 2026 (80-critic review, rooms seat: "pits drawn as rings turn into one solid
	# hole"): a group of pit cells whose box is not all pit (a ring round an island, a
	# horseshoe) is cut into boxes of pit cells only, so the island, its altar and its bridge
	# stay floor. A full box is one pit, as before.
	var groups: Array = []
	for g0 in _cell_groups(cells):
		groups.append_array(_solid_parts(g0))
	var rects: Array[Rect2] = []
	for g in groups:
		rects.append(_cells_rect(g))
	# Version 631 (PlacePlans): a room may have several bridges (a causeway, two crossings at
	# opposite ends). Each is narrower than its deck cells: in the middle of a chasm it stands
	# in the middle and the pits reach in on both sides; against a wall it stands at the wall
	# and the pit reaches in from its open side.
	var decks: Array[Rect2] = []
	var bridges: Array[Rect2] = []
	for g in _cell_groups(deck):
		var dr := _cells_rect(g)
		var to_left := false
		var to_right := false
		for r in rects:
			if r.position.y < dr.end.y - 0.01 and r.end.y > dr.position.y + 0.01:
				to_left = to_left or absf(r.end.x - dr.position.x) < 0.01
				to_right = to_right or absf(r.position.x - dr.end.x) < 0.01
		var w := minf(BRIDGE_W, dr.size.x)
		var bx := dr.get_center().x - w * 0.5
		if to_left and not to_right:
			bx = dr.end.x - w
		elif to_right and not to_left:
			bx = dr.position.x
		decks.append(dr)
		bridges.append(Rect2(bx, dr.position.y, w, dr.size.y))
	for i in rects.size():
		var rect := rects[i]
		for k in decks.size():
			var dr := decks[k]
			var br := bridges[k]
			if not (rect.position.y < dr.end.y - 0.01 and rect.end.y > dr.position.y + 0.01):
				continue
			if absf(rect.end.x - dr.position.x) < 0.01:
				rect.size.x += br.position.x - dr.position.x
			elif absf(rect.position.x - dr.end.x) < 0.01:
				var cut := dr.end.x - br.end.x
				rect.position.x -= cut
				rect.size.x += cut
		pits.append(rect)
		for c in groups[i]:
			obstacles.append({"pos": cell_to_world(c.x, c.y), "r": 0.62, "shape": "pit", "tall": 0.0, "pit": true})
		_pit_visual(rect, look, trim)
		# v702 (review of 686, fix 6): the place's own things in the hole (PitDress)
		PitDress.dress(self, rect, _rim_kind(look), int(rect.position.x * 31.0 + rect.position.y * 17.0) + Game.floor_num * 101 + i)
	for br in bridges:
		crossings.append(br)
		_bridge_visual(br, look, trim)


## The cells joined to one another (side by side or one above the other), group by group.
static func _cell_groups(cells: Array[Vector2i]) -> Array:
	var left := {}
	for c in cells:
		left[c] = true
	var out := []
	while not left.is_empty():
		var first: Vector2i = left.keys()[0]
		var group: Array[Vector2i] = []
		var todo := [first]
		left.erase(first)
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			group.append(c)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if left.has(c + d):
					left.erase(c + d)
					todo.append(c + d)
		out.append(group)
	return out


## `group` cut into boxes that hold only its own cells: rows of cells side by side, joined
## with the row above when they span the same columns. A group that fills its box stays whole.
static func _solid_parts(group: Array) -> Array:
	var lo := Vector2i(99, 99)
	var hi := Vector2i(-1, -1)
	var has := {}
	for c: Vector2i in group:
		has[c] = true
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	if group.size() == (hi.x - lo.x + 1) * (hi.y - lo.y + 1):
		return [group]
	var out := []
	var open := {}   # [x0, x1] of a run in the row above -> index in out
	for y in range(lo.y, hi.y + 1):
		var now := {}
		var x := lo.x
		while x <= hi.x:
			if not has.has(Vector2i(x, y)):
				x += 1
				continue
			var x0 := x
			while x <= hi.x and has.has(Vector2i(x, y)):
				x += 1
			var key := Vector2i(x0, x - 1)
			var part: Array[Vector2i] = []
			if open.has(key):
				part = out[open[key]]
				now[key] = open[key]
			else:
				out.append(part)
				now[key] = out.size() - 1
			for xx in range(x0, x):
				part.append(Vector2i(xx, y))
		open = now
	return out


## The floor rectangle a set of cells covers (run on into a wall it touches).
func _cells_rect(cells: Array) -> Rect2:
	var lo := Vector2i(99, 99)
	var hi := Vector2i(-1, -1)
	for c: Vector2i in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var a := cell_to_world(lo.x, lo.y) - Vector3(CELL, 0, CELL) * 0.5
	var b := cell_to_world(hi.x, hi.y) + Vector3(CELL, 0, CELL) * 0.5
	a.x = maxf(a.x, -HALF_W)
	b.x = minf(b.x, HALF_W)
	return Rect2(a.x, a.z, b.x - a.x, b.z - a.z)


static var _pit_shader: Shader

func _pit_visual(rect: Rect2, look: Dictionary, trim: Material) -> void:
	var kind := str(look.get("props", ""))
	var pl: Dictionary = PIT_LOOKS.get(kind, {"deep": (look.trim as Color).darkened(0.85), "glow": look.trim, "k": 0.4, "flow": 0.2})
	if _pit_shader == null:
		_pit_shader = Shader.new()
		_pit_shader.code = PIT_CODE
	var m := ShaderMaterial.new()
	m.shader = _pit_shader
	var c := rect.get_center()
	m.set_shader_parameter("centre", Vector3(c.x, 0.0, c.y))
	m.set_shader_parameter("half_size", rect.size * 0.5)
	m.set_shader_parameter("depth", float(pl.get("depth", PIT_DEPTH)))
	m.set_shader_parameter("wall_col", (look.wall as Color).darkened(0.35))
	m.set_shader_parameter("deep_col", pl.deep)
	m.set_shader_parameter("glow_col", pl.glow)
	m.set_shader_parameter("glow", float(pl.k))
	m.set_shader_parameter("flow", float(pl.flow))
	m.set_shader_parameter("stars", float(pl.get("stars", 0.0)))
	m.set_shader_parameter("bones", float(pl.get("bones", 0.0)))
	var q := U.floor_quad(self, rect.size, m, Vector3(c.x, 0.045, c.y))   # (over the dark floor of the room before a boss, at 0.02)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# v515 (review of 509, fix 7, "pit outlines per place"): each place rims its pit its own
	# way: an oval hole in frosted ice, a jagged black crust round the lava, foam round the
	# water, a rune ring round the star well...
	var rim: Dictionary = PIT_RIMS.get(_rim_kind(look), {})
	if not rim.is_empty():
		if _rim_shader == null:
			_rim_shader = Shader.new()
			_rim_shader.code = RIM_CODE
		var rm := ShaderMaterial.new()
		rm.shader = _rim_shader
		rm.set_shader_parameter("centre", Vector3(c.x, 0.0, c.y))
		rm.set_shader_parameter("half_size", rect.size * 0.5)
		rm.set_shader_parameter("rim_col", rim.col)
		rm.set_shader_parameter("glow_col", rim.get("glow_col", pl.glow))
		rm.set_shader_parameter("round_r", float(rim.round))
		rm.set_shader_parameter("jag", float(rim.jag))
		rm.set_shader_parameter("band", float(rim.band))
		rm.set_shader_parameter("glow", float(rim.get("glow", 0.0)))
		rm.set_shader_parameter("runes", float(rim.get("runes", 0.0)))
		rm.set_shader_parameter("room_half", Vector2(HALF_W, HALF_L))
		var rq := U.floor_quad(self, rect.size + Vector2(1.6, 1.6), rm, Vector3(c.x, 0.055, c.y))
		rq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if float(rim.round) > 0.3:
			return   # (a rounded rim has no straight kerb)
	# a low kerb of the place's trim round the open sides (not along a wall)
	var k := 0.16
	var h := 0.12
	var x0 := rect.position.x
	var x1 := rect.end.x
	var z0 := rect.position.y
	var z1 := rect.end.y
	for e: Array in [[Vector3(c.x, h * 0.5, z0 - k * 0.5), Vector3(rect.size.x + k * 2.0, h, k)], [Vector3(c.x, h * 0.5, z1 + k * 0.5), Vector3(rect.size.x + k * 2.0, h, k)]]:
		var w := U.box(self, e[1], trim, e[0])
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: Array in [[x0, -1.0], [x1, 1.0]]:
		if absf(absf(float(side[0])) - HALF_W) < 0.05:
			continue
		var w := U.box(self, Vector3(k, h, rect.size.y), trim, Vector3(float(side[0]) + float(side[1]) * k * 0.5, h * 0.5, c.y))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# its glow lights the floor round it a little (a soft pool, no real light)
	if float(pl.k) >= 0.6:
		var g := U.unlit(Color(pl.glow.r, pl.glow.g, pl.glow.b, 0.16), U.soft_circle()).duplicate()
		g.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var pool := U.floor_quad(self, rect.size + Vector2(3.0, 3.0), g, Vector3(c.x, 0.03, c.y))
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The bridge over a chasm: a deck of the place's stone (planks in the mine and the library)
## with a post at each corner and a low rail along each side.
func _bridge_visual(rect: Rect2, look: Dictionary, trim: Material) -> void:
	var kind := str(look.get("props", ""))
	var c := rect.get_center()
	var deck: Material
	if kind in ["mine", "library", "yule"]:
		deck = U.mat(Color(0.42, 0.28, 0.16), 0.85)
	else:
		deck = _wall_material(look, U.mat((look.wall as Color).lightened(0.08), 0.95))
	var len := rect.size.y + 0.7
	var d := U.box(self, Vector3(rect.size.x, 0.12, len), deck, Vector3(c.x, 0.06, c.y))
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in ["mine", "library", "yule"]:
		var dark := U.mat(Color(0.2, 0.13, 0.07), 0.9)
		for i in int(len / 0.45):
			U.box(self, Vector3(rect.size.x - 0.04, 0.02, 0.04), dark, Vector3(c.x, 0.125, c.y - len * 0.5 + 0.22 + i * 0.45))
	else:
		# (Dec 25 2026: a dark deck over a dark pit read as more pit; pale slabs show the way over)
		var slab := U.mat((look.trim as Color).lerp(Color(0.74, 0.69, 0.6), 0.55), 0.85)
		var n := maxi(1, roundi(len / 0.7))
		for i in n:
			U.box(self, Vector3(rect.size.x - 0.42, 0.03, len / n - 0.1), slab, Vector3(c.x, 0.13, c.y - len * 0.5 + (i + 0.5) * len / n)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx: float in [-1.0, 1.0]:
		var x := c.x + sx * (rect.size.x * 0.5 - 0.08)
		for sz: float in [-1.0, 1.0]:
			U.box(self, Vector3(0.18, 0.75, 0.18), trim, Vector3(x, 0.375, c.y + sz * (len * 0.5 - 0.09)))
		var rail := U.box(self, Vector3(0.08, 0.08, len - 0.1), trim, Vector3(x, 0.62, c.y))
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `p` moved out of any pit (a circle of radius `r`), to the nearest edge inside the walls.
func _out_of_pits(p: Vector3, r: float) -> Vector3:
	for pr: Rect2 in pits:
		var g := pr.grow(r)
		if not g.has_point(Vector2(p.x, p.z)):
			continue
		var best := p
		var best_d := INF
		for q: Vector3 in [Vector3(g.position.x - 0.001, 0, p.z), Vector3(g.end.x + 0.001, 0, p.z), Vector3(p.x, 0, g.position.y - 0.001), Vector3(p.x, 0, g.end.y + 0.001)]:
			if _clamp_walls(q, r).distance_squared_to(q) > 0.0001:
				continue
			var dd := q.distance_squared_to(p)
			if dd < best_d:
				best_d = dd
				best = q
		p = best
	return p


## True when the segment a-b crosses the rectangle (or starts in it).
static func _seg_hits_rect(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for i in 2:
		var lo := r.position[i]
		var hi := r.end[i]
		if absf(d[i]) < 0.00001:
			if a[i] < lo or a[i] > hi:
				return false
			continue
		var ta := (lo - a[i]) / d[i]
		var tb := (hi - a[i]) / d[i]
		if ta > tb:
			var t := ta
			ta = tb
			tb = t
		t0 = maxf(t0, ta)
		t1 = minf(t1, tb)
		if t0 > t1:
			return false
	return true


## True when `p` is in a pit, or within `margin` of one.
func pit_at(p: Vector3, margin := 0.0) -> bool:
	for pr: Rect2 in pits:
		if pr.grow(margin).has_point(Vector2(p.x, p.z)):
			return true
	return false


static var _rim_shader: Shader

static func _rim_kind(look: Dictionary) -> String:
	return "furnace" if str(look.get("set", "")) == "furnace" else str(look.get("props", ""))

## v515 (fix 7): each place's pit rim: its colour, how round the hole's corners are (metres),
## how jagged its edge, how wide the lip, a glow along the inner edge, rune marks.
const PIT_RIMS := {
	"bone": {"col": Color(0.42, 0.38, 0.34), "round": 0.15, "jag": 0.0, "band": 0.3, "runes": 0.0},
	"ice": {"col": Color(0.82, 0.93, 1.0), "round": 1.3, "jag": 0.1, "band": 0.4, "glow": 0.5, "glow_col": Color(0.5, 0.85, 1.0)},
	"ember": {"col": Color(0.1, 0.06, 0.05), "round": 0.7, "jag": 0.32, "band": 0.45, "glow": 1.2, "glow_col": Color(1.0, 0.45, 0.1)},
	"furnace": {"col": Color(0.08, 0.05, 0.05), "round": 0.45, "jag": 0.22, "band": 0.4, "glow": 1.4, "glow_col": Color(1.0, 0.35, 0.08)},
	# (Archero 2 review fix 2: the vault's white foam lip was the brightest thing in the room)
	"water": {"col": Color(0.4, 0.52, 0.54), "round": 1.1, "jag": 0.12, "band": 0.32, "glow": 0.15, "glow_col": Color(0.4, 0.9, 1.0)},
	"fungus": {"col": Color(0.17, 0.3, 0.2), "round": 0.9, "jag": 0.22, "band": 0.4, "glow": 0.3, "glow_col": Color(0.4, 0.75, 1.0)},
	"sand": {"col": Color(0.6, 0.47, 0.3), "round": 0.0, "jag": 0.0, "band": 0.35, "runes": 1.0, "glow": 0.0, "glow_col": Color(0.1, 0.44, 0.41)},
	"mine": {"col": Color(0.2, 0.18, 0.23), "round": 0.8, "jag": 0.38, "band": 0.45, "glow": 0.3, "glow_col": Color(0.52, 0.45, 1.0)},
	"library": {"col": Color(0.62, 0.46, 0.2), "round": 0.05, "jag": 0.0, "band": 0.2, "runes": 1.0, "glow_col": Color(0.25, 0.12, 0.06)},
	"foundry": {"col": Color(0.22, 0.22, 0.25), "round": 0.1, "jag": 0.0, "band": 0.3, "glow": 0.8, "glow_col": Color(1.0, 0.5, 0.15)},
	"roof": {"col": Color(0.42, 0.13, 0.1), "round": 0.1, "jag": 0.0, "band": 0.28, "glow": 0.25, "glow_col": Color(1.0, 0.6, 0.25)},
	"abyss": {"col": Color(0.16, 0.13, 0.26), "round": 1.4, "jag": 0.0, "band": 0.42, "runes": 1.0, "glow": 0.9, "glow_col": Color(1.0, 0.8, 0.45)},
}

const RIM_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 centre;
uniform vec2 half_size = vec2(1.0);
uniform vec2 room_half = vec2(9.0);
uniform vec3 rim_col : source_color = vec3(0.4);
uniform vec3 glow_col : source_color = vec3(1.0, 0.5, 0.1);
uniform float round_r = 0.0;
uniform float jag = 0.0;
uniform float band = 0.3;
uniform float glow = 0.0;
uniform float runes = 0.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = wpos.xz - centre.xz;
	float rr = min(round_r, min(half_size.x, half_size.y) - 0.05);
	vec2 q = abs(p) - half_size + vec2(rr);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rr;   // < 0 inside the hole
	d += jag * ((noise(p * 2.3) - 0.5) * 1.4 + (noise(p * 6.1) - 0.5) * 0.6);
	vec2 o = abs(p) - half_size;
	bool in_rect = max(o.x, o.y) < 0.0;
	// (never over the room's walls: a pit run on into a wall stops at the wall)
	bool in_room = abs(wpos.x) < room_half.x - 0.02;
	float a = smoothstep(-0.03, 0.03, d) * (in_rect ? 1.0 : 1.0 - smoothstep(band - 0.05, band, d));
	if (!in_room) { a = 0.0; }
	float t = clamp(d / max(band, 0.01), 0.0, 1.0);
	vec3 col = rim_col * mix(1.15, 0.8, t) * (0.88 + 0.24 * noise(p * 4.0));
	col = mix(col, vec3(0.02), smoothstep(0.85, 1.0, t) * 0.4);   // (a dark line where the lip meets the floor)
	col += glow_col * glow * smoothstep(0.14, 0.0, d);
	if (runes > 0.5) {
		// marks set along the lip, evenly round it
		float along = (abs(o.x) < abs(o.y)) ? p.x : p.y;
		float mark = step(0.62, fract(along / 0.55)) * smoothstep(0.35, 0.2, abs(t - 0.5));
		col = mix(col, glow_col * (glow > 0.0 ? 1.6 : 1.0), mark * 0.85);
	}
	ALBEDO = col;
	ALPHA = a;
}
"""


## The pit drawn as a hole: the camera looks down through the floor into a box of stone walls
## going down `depth`, darker with depth, the place's glow coming up from the bottom.
const PIT_CODE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 centre;
uniform vec2 half_size = vec2(1.0);
uniform float depth = 2.4;
uniform vec3 wall_col : source_color = vec3(0.2);
uniform vec3 deep_col : source_color = vec3(0.1);
uniform vec3 glow_col : source_color = vec3(1.0, 0.5, 0.1);
uniform float glow = 0.5;
uniform float flow = 0.0;
uniform float stars = 0.0;
uniform float bones = 0.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 p = wpos - centre;
	p.y = 0.0;
	vec3 rd = normalize(wpos - CAMERA_POSITION_WORLD);
	float ry = min(rd.y, -0.0005);
	float tb = -depth / ry;
	float tx = rd.x > 0.0 ? (half_size.x - p.x) / max(rd.x, 0.00001) : (-half_size.x - p.x) / min(rd.x, -0.00001);
	float tz = rd.z > 0.0 ? (half_size.y - p.z) / max(rd.z, 0.00001) : (-half_size.y - p.z) / min(rd.z, -0.00001);
	float tw = min(tx, tz);
	vec3 col;
	if (tb < tw) {
		vec3 h = p + rd * tb;
		vec2 uv = h.xz;
		float t = TIME * flow;
		// Version 575 (review of 567, fix 3: "lava pits are low-res pixel blocks"): the noise is
		// warped and its octaves turned, so no square grid shows; a molten pit (flow) is dark
		// crust plates drifting apart over bright cracks.
		vec2 w = uv + 0.7 * vec2(noise(uv * 0.8 + vec2(t * 0.1, 0.0)), noise(uv * 0.8 + vec2(5.2, -t * 0.1)));
		mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		float n = noise(w * 1.3 + vec2(t * 0.25, t * 0.15)) * 0.55 + noise(rot * w * 2.9 - vec2(t * 0.3, -t * 0.2)) * 0.3
			+ noise(rot * rot * w * 6.3) * 0.15;
		col = mix(deep_col, glow_col, smoothstep(0.4, 0.85, n) * clamp(glow, 0.0, 1.0));
		if (flow > 0.7) {
			vec2 cg = w * 1.5;
			vec2 ci = floor(cg);
			vec2 cf = fract(cg);
			float d1 = 8.0;
			float d2 = 8.0;
			for (int j = -1; j <= 1; j++) {
				for (int i = -1; i <= 1; i++) {
					vec2 g = vec2(float(i), float(j));
					vec2 o = vec2(hash(ci + g), hash(ci + g + 19.1));
					o = 0.5 + 0.38 * sin(TIME * 0.25 * flow + 6.2832 * o);
					float d = length(g + o - cf);
					if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
				}
			}
			float crack = 1.0 - smoothstep(0.02, 0.16, d2 - d1);
			float crust = smoothstep(0.1, 0.5, d2 - d1);
			vec3 plate = deep_col * (0.45 + 0.35 * noise(w * 7.0));
			vec3 hot = mix(glow_col, vec3(1.0, 0.92, 0.6), crack * crack);
			col = mix(col, plate, crust * 0.85);
			col = mix(col, hot * (1.1 + 0.25 * sin(TIME * 2.0 + n * 9.0)), crack * clamp(glow, 0.0, 1.0));
		}
		if (bones > 0.5) {
			// a heap of old bones and skulls at the bottom of the ossuary pit
			vec2 g = uv * 2.2;
			vec2 id = floor(g);
			vec2 f = fract(g) - 0.5;
			float a = hash(id) * 6.2832;
			vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
			float bone = smoothstep(0.08, 0.05, abs(q.y)) * smoothstep(0.42, 0.36, abs(q.x));
			float skull = hash(id + 7.0) > 0.8 ? smoothstep(0.24, 0.2, length(f)) : 0.0;
			col = mix(col * 0.55, glow_col * 0.8, max(bone, skull) * 0.85);
		}
		if (stars > 0.5) {
			vec2 g = uv * 6.0;
			vec2 id = floor(g);
			float s = hash(id);
			float star = s > 0.86 ? smoothstep(0.12, 0.0, length(fract(g) - 0.5 - (vec2(hash(id + 3.1), hash(id + 5.7)) - 0.5) * 0.6)) : 0.0;
			col = deep_col + glow_col * (noise(uv * 0.8 + TIME * 0.05) * 0.25) + vec3(star) * (0.6 + 0.4 * sin(TIME * 2.0 + s * 40.0));
		}
		float e = min(half_size.x - abs(h.x), half_size.y - abs(h.z));
		col *= mix(0.4, 1.0, smoothstep(0.0, 0.7, e));
	} else {
		vec3 h = p + rd * tw;
		float d = clamp(-h.y / depth, 0.0, 1.0);
		float along = tx < tz ? h.z : h.x;
		float row = -h.y / 0.42;
		float course = fract(row);
		float brick = fract(along / 0.85 + floor(row) * 0.5);
		float line = min(smoothstep(0.0, 0.08, course) * smoothstep(1.0, 0.92, course), smoothstep(0.0, 0.05, brick) * smoothstep(1.0, 0.95, brick));
		vec3 w = wall_col * (0.55 + 0.45 * line) * (tx < tz ? 0.75 : 1.0);
		w *= 0.85 + 0.3 * hash(floor(vec2(along / 0.85 + floor(row) * 0.5, row)));
		col = mix(w, vec3(0.0), smoothstep(0.0, 1.0, d) * (stars > 0.5 ? 0.95 : 0.8));
		col += glow_col * glow * pow(d, 2.2) * 0.8;
	}
	ALBEDO = col;
}
"""


# ---------------------------------------------------------------- queries

## Moves a circle of radius `r` by `delta`, sliding along walls and around obstacles.
## The walls always win: a push out of a pillar or a corner prop never ends outside the room
## (it used to, and a skeleton stuck past a corner could never be hit, so its room never
## cleared). Where the straight push would cross a wall, the circle slides along the wall.
func resolve_move(pos: Vector3, delta: Vector3, r: float) -> Vector3:
	var p := _clamp_walls(pos + delta, r)
	for i in 2:
		var moved := false
		for o in obstacles:
			if o.has("pit"):
				continue   # (v507: a pit pushes out along its own straight edges, below)
			var d: Vector3 = p - o.pos
			d.y = 0.0
			var m: float = o.r + r
			if d.length_squared() < m * m:
				p = _push_out(p, o.pos, m, r)
				moved = true
		if not pits.is_empty():
			var q := _out_of_pits(p, r)
			if q.distance_squared_to(p) > 0.000001:
				p = q
				moved = true
		if not moved:
			break
	return p


func _clamp_walls(p: Vector3, r: float) -> Vector3:
	p.y = 0.0
	var min_z := far_z + r
	if door_open and absf(p.x) < DOOR_HALF - r * 0.5:
		min_z = -HALF_L - 1.2
	p.x = clampf(p.x, -HALF_W + r, HALF_W - r)
	p.z = clampf(p.z, min_z, HALF_L - r)
	if p.z < -HALF_L + r:
		p.x = clampf(p.x, -DOOR_HALF + r, DOOR_HALF - r)
	return p


## `p` pushed out of the circle at `c` (radius `m`, already including the mover's own),
## staying inside the walls: straight out if that's inside, else sliding along one axis.
func _push_out(p: Vector3, c: Vector3, m: float, r: float) -> Vector3:
	var d := Vector3(p.x - c.x, 0.0, p.z - c.z)
	var dist := d.length()
	var out := c + (d / dist * m if dist > 0.0001 else Vector3(-signf(c.x) if c.x != 0.0 else 1.0, 0, 0) * m)
	out.y = 0.0
	var fixed := _clamp_walls(out, r)
	if fixed.distance_squared_to(out) < 0.0001:
		return out
	# Straight out crosses a wall: try sliding along x or along z, nearest first.
	var best := fixed
	var best_d := INF
	var dz := p.z - c.z
	var dx := p.x - c.x
	for k in 4:
		var q := p
		if k < 2:
			if absf(dz) >= m:
				continue
			q.x = c.x + (1.0 if k == 0 else -1.0) * sqrt(m * m - dz * dz)
		else:
			if absf(dx) >= m:
				continue
			q.z = c.z + (1.0 if k == 2 else -1.0) * sqrt(m * m - dx * dx)
		if _clamp_walls(q, r).distance_squared_to(q) > 0.0001:
			continue
		var dd := q.distance_squared_to(p)
		if dd < best_d:
			best_d = dd
			best = q
	return best


## True when a circle of radius `r` at `p` is inside the walls and not inside an obstacle,
## where hero bolts can reach it.
func is_walkable(p: Vector3, r: float) -> bool:
	if absf(p.x) > HALF_W - r + 0.05 or p.z > HALF_L - r + 0.05 or p.z < far_z + r - 0.05:
		return false
	for o in obstacles:
		if o.has("pit"):
			continue
		var d: Vector3 = p - o.pos
		d.y = 0.0
		if d.length_squared() < (o.r + r - 0.1) * (o.r + r - 0.1):
			return false
	for pr: Rect2 in pits:
		if pr.grow(r - 0.1).has_point(Vector2(p.x, p.z)):
			return false
	return true


## Bends a walking direction around any pillar or barrel straight ahead, so skeletons
## don't get stuck pushing into one. Version 164: it looks at the nearest thing in the way
## (not the first in the list), and only turns towards a side that is open, trying wider
## turns when two props stand close (two crates and a candle used to make a pocket that
## skeletons rocked in, unable to choose a side).
func steer(pos: Vector3, dir: Vector3, r: float) -> Vector3:
	var o = _blocker(pos, dir, r)
	if o == null:
		return dir
	var to: Vector3 = o.pos - pos
	to.y = 0.0
	var side := to - dir * to.dot(dir)
	var tangent := dir.cross(Vector3.UP)
	if side.dot(tangent) > 0.0:
		tangent = -tangent
	elif side.length_squared() < 0.0001 and fmod(pos.x + pos.z, 2.0) < 1.0:
		tangent = -tangent
	# A pillar next to a wall: go round the open side instead of pushing into the wall.
	# The gap is measured from the pillar itself (measured from the skeleton, one a little
	# to the side of a pillar one column in from the wall flipped its mind every frame).
	var probe: Vector3 = o.pos + tangent * (o.r + r + 0.1)
	if absf(probe.x) > HALF_W - r or probe.z > HALF_L - r or probe.z < far_z + r:
		tangent = -tangent
	var bent := (dir + tangent * 1.5).normalized()
	if _blocker(pos, bent, r) == null:
		return bent
	# The usual turn runs into something else: the first open direction, nearest the
	# way it wanted to go, on its chosen side first.
	var lean := 1.0 if dir.cross(bent).y > 0.0 else -1.0
	for ang in [0.6, 1.0, 1.35, 1.75, 2.2]:
		for s in [lean, -lean]:
			var c := dir.rotated(Vector3.UP, s * ang)
			if _blocker(pos, c, r) == null and _clamp_walls(pos + c * (r + 0.4), r).distance_squared_to(pos + c * (r + 0.4)) < 0.0001:
				return c
	return bent


## The nearest obstacle a circle of radius `r` would walk into going along `dir`, or null.
func _blocker(pos: Vector3, dir: Vector3, r: float):
	var best = null
	var best_ahead := INF
	for o in obstacles:
		var to: Vector3 = o.pos - pos
		to.y = 0.0
		var ahead := to.dot(dir)
		if ahead <= 0.0 or ahead > o.r + r + 1.2 or ahead >= best_ahead:
			continue
		if (to - dir * ahead).length() >= o.r + r:
			continue
		best = o
		best_ahead = ahead
	return best


## True when a prop of radius `r` at `p` leaves room for a big skeleton to walk past it: it
## either touches each pillar, crate or other prop (so they block as one) or leaves a gap
## of at least `gap` metres. (A candle between two crates once closed the gap.)
func leaves_gap(p: Vector3, r: float, gap := 1.4) -> bool:
	for o in obstacles:
		var d: Vector3 = p - o.pos
		d.y = 0.0
		var free: float = d.length() - o.r - r
		if free > 0.0 and free < gap:
			return false
	return true


# ---------------------------------------------------------------- finding a way round

## Version 165: skeletons who can't walk straight to the hero follow a small map of the room
## (half-metre squares) round crates, pillars and props, so two props close together can
## never trap one. The map of open squares is made once a room; the way to the hero is
## worked out again only when the hero has moved to another square (and at most four times
## a second).
const NAV := 0.5
## The map's size, taken from the room's as the map is made (24 x 40 squares in a usual room).
var NAV_W := 0
var NAV_L := 0
const NAV_CLEAR := 0.5                   # room a skeleton needs round its middle

## Whether the last route() call found the straight line clear (steer() then still bends
## round anything small; when it wasn't clear, the route already goes round it).
var last_clear := true
var _nav_open := PackedByteArray()
var _nav_dist := PackedInt32Array()
var _nav_goal := -1
var _nav_ms := -100000


func _nav_cell(p: Vector3) -> int:
	var cx := clampi(int((p.x + HALF_W) / NAV), 0, NAV_W - 1)
	var cz := clampi(int((p.z + HALF_L) / NAV), 0, NAV_L - 1)
	return cz * NAV_W + cx


func _nav_center(i: int) -> Vector3:
	return Vector3(-HALF_W + (i % NAV_W + 0.5) * NAV, 0.0, -HALF_L + (i / NAV_W + 0.5) * NAV)


func _nav_build() -> void:
	NAV_W = int(HALF_W * 2.0 / NAV + 0.01)
	NAV_L = int(HALF_L * 2.0 / NAV + 0.01)
	_nav_open.resize(NAV_W * NAV_L)
	for i in NAV_W * NAV_L:
		_nav_open[i] = 1 if is_walkable(_nav_center(i), NAV_CLEAR) else 0
	_big_open = PackedByteArray()   # (made again the next time a big skeleton asks)
	_big_goal = -1


## Version 568 (report check of Dec 2): the map above leaves room for an ordinary skeleton
## (half a metre round its middle). Elites are drawn 1.3 times bigger (a Bone Spitter elite
## is 0.78 m round), so it led them into gaps they couldn't fit: Bone Spitter elites stuck in
## the same two spots of one floor 1 room, a Splitter warrior wedged between two pillars in a
## Crypt Race. Big skeletons (over BIG_R) follow a map of their own with room for them.
const BIG_R := 0.55
const NAV_CLEAR_BIG := 0.85
var _big_open := PackedByteArray()
var _big_dist := PackedInt32Array()
var _big_goal := -1
var _big_ms := -100000
var _in_big := false


func _swap_big() -> void:
	var o := _nav_open
	_nav_open = _big_open
	_big_open = o
	var d := _nav_dist
	_nav_dist = _big_dist
	_big_dist = d
	var g := _nav_goal
	_nav_goal = _big_goal
	_big_goal = g
	var m := _nav_ms
	_nav_ms = _big_ms
	_big_ms = m


func _nav_flood(goal: int) -> void:
	_nav_goal = goal
	_nav_ms = Time.get_ticks_msec()
	_nav_dist.resize(NAV_W * NAV_L)
	_nav_dist.fill(-1)
	_nav_dist[goal] = 0
	var queue := PackedInt32Array([goal])
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var x := c % NAV_W
		var z := c / NAV_W
		var d := _nav_dist[c] + 1
		for k in 4:
			var nx := x + (1 if k == 0 else (-1 if k == 1 else 0))
			var nz := z + (1 if k == 2 else (-1 if k == 3 else 0))
			if nx < 0 or nz < 0 or nx >= NAV_W or nz >= NAV_L:
				continue
			var n := nz * NAV_W + nx
			if _nav_dist[n] != -1 or _nav_open[n] == 0:
				continue
			_nav_dist[n] = d
			queue.append(n)


## True when a circle of radius `r` can walk the straight line from `a` to `b` without
## touching an obstacle.
func clear_walk(a: Vector3, b: Vector3, r: float) -> bool:
	var ab := b - a
	ab.y = 0.0
	var len2 := ab.length_squared()
	for o in obstacles:
		if o.has("pit"):
			continue
		var ao: Vector3 = o.pos - a
		ao.y = 0.0
		var t := clampf(ao.dot(ab) / len2, 0.0, 1.0) if len2 > 0.0001 else 0.0
		var m: float = o.r + r
		if (ao - ab * t).length_squared() < m * m:
			return false
	for pr: Rect2 in pits:
		if _seg_hits_rect(Vector2(a.x, a.z), Vector2(b.x, b.z), pr.grow(r)):
			return false
	return true


## The way to walk from `pos` towards `goal` round anything in between: straight at it
## when the line is clear, else towards the next open square on the shortest way round.
func route(pos: Vector3, goal: Vector3, r: float) -> Vector3:
	var to := goal - pos
	to.y = 0.0
	last_clear = clear_walk(pos, goal, r * 0.9)
	if last_clear:
		return to.normalized()
	if r > BIG_R and not _in_big:
		if _nav_open.is_empty():
			_nav_build()
		if _big_open.is_empty():
			_big_open.resize(NAV_W * NAV_L)
			for i in NAV_W * NAV_L:
				_big_open[i] = 1 if is_walkable(_nav_center(i), NAV_CLEAR_BIG) else 0
		_swap_big()
		_in_big = true
		var way := route(pos, goal, r)
		_in_big = false
		_swap_big()
		last_clear = false
		return way
	if _nav_open.is_empty():
		_nav_build()
	var g := _nav_cell(goal)
	if g != _nav_goal and Time.get_ticks_msec() - _nav_ms > 250:
		_nav_flood(g)
	if _nav_dist.is_empty():
		return to.normalized()
	var here := _nav_cell(pos)
	var best := -1
	var best_d := _nav_dist[here] if _nav_dist[here] >= 0 else 1 << 30
	var x := here % NAV_W
	var z := here / NAV_W
	# Looks a few squares ahead along the way and walks at the farthest one in clear sight,
	# so the path is smooth rather than square by square.
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			var nx := x + dx
			var nz := z + dz
			if nx < 0 or nz < 0 or nx >= NAV_W or nz >= NAV_L:
				continue
			var n := nz * NAV_W + nx
			var nd := _nav_dist[n]
			if nd < 0 or nd >= best_d:
				continue
			if not clear_walk(pos, _nav_center(n), r * 0.9):
				continue
			best = n
			best_d = nd
	if best == -1:
		return to.normalized()
	var way := _nav_center(best) - pos
	way.y = 0.0
	return way.normalized() if way.length_squared() > 0.0001 else to.normalized()


func blocks_shot(p: Vector3, r: float) -> bool:
	if absf(p.x) > HALF_W - r or p.z > HALF_L - r or p.z < far_z + r:
		return true
	for o in obstacles:
		if o.has("pit"):
			continue   # (shots fly over a pit)
		var d: Vector3 = p - o.pos
		d.y = 0.0
		if d.length_squared() < (o.r + r) * (o.r + r):
			return true
	return false


## True when a bolt could fly from `a` to `b` without hitting a pillar or barrel.
func clear_shot(a: Vector3, b: Vector3) -> bool:
	var steps := int(a.distance_to(b) / 0.4) + 1
	for i in range(1, steps):
		var p := a.lerp(b, float(i) / steps)
		for o in obstacles:
			if o.has("pit"):
				continue
			var d: Vector3 = p - o.pos
			d.y = 0.0
			var m: float = o.r + 0.15   # a bolt's own size, as in blocks_shot
			if d.length_squared() < m * m:
				return false
	return true


# ---------------------------------------------------------------- the long hall's gate

var _gate: Node3D        # the bars, which sink into the floor
var _gate_lamps: Array[Node3D] = []

## Where the gate stands (z), or stood.
func gate_z() -> float:
	return _gate.position.z if _gate != null else 0.0


func gate_shut() -> bool:
	return _gate != null and is_hall() and zone == 0


## The gate across a long hall, over cells `a`..`b` of `row`: spiked iron bars between two of
## the place's own pillars (the layout's), low enough to see the far part of the hall over.
func _build_gate(row: int, a: int, b: int) -> void:
	var z := cell_to_world(a, row).z
	var x0 := cell_to_world(a, row).x - CELL * 0.5
	var x1 := cell_to_world(b, row).x + CELL * 0.5
	_gate = Node3D.new()
	_gate.name = "HallGate"
	_gate.position = Vector3(0, 0, z)
	add_child(_gate)
	var look := Floors.current()
	# (pale steel with gold points: black iron was lost against every floor)
	var iron := U.mat((look.trim as Color).lerp(Color(0.52, 0.53, 0.6), 0.8), 0.45)
	var gold := U.mat(Color(1.0, 0.74, 0.3), 0.4, 0.25)
	var bone := U.mat(Color(0.95, 0.91, 0.8), 0.5)
	var dark := U.mat(look.torch, 0.6, 2.2)   # (its eyes burn like the place's torches)
	var bits := []
	var n := 9
	for i in n:
		var k := i / float(n - 1)
		var x := lerpf(x0 + 0.12, x1 - 0.12, k)
		var tall := 1.5 + 0.4 * sin(PI * k)   # (a shallow arch of points)
		bits.append([Props._cone(0.075, 0.075, tall), Props._xf(Vector3(x, tall * 0.5, 0), Vector3.ONE), iron])
		bits.append([Props._cone(0.0, 0.15, 0.4, 6), Props._xf(Vector3(x, tall + 0.18, 0), Vector3.ONE), gold])
	for y: float in [0.35, 1.25]:
		bits.append([Props._cube(), Props._xf(Vector3((x0 + x1) * 0.5, y, 0), Vector3(x1 - x0, 0.17, 0.18)), iron])
	Props._skull(bits, Vector3((x0 + x1) * 0.5, 1.2, 0.26), 0.42, Vector3(0, 0.35, 1), bone, dark)
	var mi := MeshInstance3D.new()
	mi.mesh = Props._bake(bits)
	_gate.add_child(mi)
	_gate.set_meta("no_batch", true)
	# a brazier on the wall by each gatepost: dark now, lit when the gate opens
	for sx: float in [-1.0, 1.0]:
		var at := Vector3((x1 if sx > 0.0 else x0) + sx * CELL * 1.5, 0.0, z)
		var br := MeshInstance3D.new()
		br.mesh = Props._brazier()
		br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		br.scale = Vector3.ONE * 0.7
		br.position = at + Vector3(0, 1.37, 0)
		add_child(br)
		_gate_lamps.append(br)


## The fight stays on this side of the gate (called once the room is dressed: its own things
## go in both parts).
func shut_gate() -> void:
	if _gate != null and zone == 0:
		far_z = _gate.position.z + 0.5


## What stands in the room changed (the gate went down, a tree fell): the skeletons' map of it
## is made again when next asked for.
func forget_ways() -> void:
	_nav_open = PackedByteArray()
	_big_open = PackedByteArray()
	_nav_goal = -1
	_big_goal = -1


## The gate goes down into the floor and the whole hall is open: the skeletons past it, its
## torches and the way out.
func open_gate() -> void:
	if not gate_shut():
		return
	zone = 1
	far_z = -HALF_L
	var z := _gate.position.z
	obstacles = obstacles.filter(func(o: Dictionary) -> bool: return not o.has("gate"))
	forget_ways()
	Sfx.play("door")
	Game.shake(0.3)
	for x: float in [-1.4, 0.0, 1.4]:
		Fx.dust(Vector3(x, 0, z), 12)
	var tw := create_tween()
	tw.tween_property(_gate, "position:y", -2.3, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_gate.hide)
	for br in _gate_lamps:
		Fx.flame(br, Vector2(0.75, 1.1), Vector3(0, 1.05, 0))
		Fx.magic(br.global_position + Vector3.UP * 0.8, Floors.current().torch, 10)
	apply_graphics(Game._high_graphics)
	flare(Floors.current().torch, 1.6)


func is_at_exit(p: Vector3) -> bool:
	return door_open and p.z < -HALF_L + 0.2


func open_door() -> void:
	if door_open:
		return
	door_open = true
	BossArena.sink(self)
	_raise_door()


## The portcullis goes up and the way out glows.
func _raise_door() -> void:
	Sfx.play("door")
	Game.shake(0.15)
	Fx.dust(Vector3(0, 0, -HALF_L), 30)
	_exit_glow.visible = true
	var tw := create_tween().set_parallel()
	tw.tween_property(_portcullis, "position:y", 2.9, 0.9).set_trans(Tween.TRANS_SINE)
	_exit_light.visible = true
	tw.tween_property(_exit_light, "light_energy", 2.5, 0.9)
