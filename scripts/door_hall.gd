class_name DoorHall
extends Node3D
## Version 374 (visual review of 366, fix 7 "rooms between rooms"): the passage beyond a
## room's exit, where the two doors to choose from stand as real archways in the crypt.
## CHOOSE YOUR DOOR was two drawn arches on a flat purple screen; now the game's own camera
## looks down a short hall of this floor's stone at two carved doorways, each lit from
## inside with the colour of what waits behind it, the light spilling over the flagstones,
## and the hero standing before them. The words (Hud.show_doors) sit in the doorways.
##
## Built far past the room's far wall as a child of the room, so it goes when the room goes;
## nothing here is drawn while the fight is on (it is out of the camera's sight).

const ARCH_W := 3.0      # a doorway's width
const ARCH_H := 5.3      # ... and its height
const ARCH_X := 2.0      # each doorway's middle, left and right of the hall's middle
const WALL_Z := -5.0     # the wall the doorways are in (hall space)
const VIEW_W := 8.5      # metres of that wall the camera shows across the phone
const VIEW_W_TALL := 7.5 # (v692) the same on a tall phone (20:9 and taller)
const LOOK_Y := 4.05     # the height the camera looks at (the doorways sit below the title)
const FAR := 45.0        # how far past the room's far wall the hall is built

## The hall on show (null when there is none).
static var current: DoorHall = null
static var _glow_shader: Shader

var _glow: Array[ShaderMaterial] = []
var _gems: Array[StandardMaterial3D] = []
var _lights: Array[OmniLight3D] = []
var _press: Array[float] = [0.0, 0.0]
var _press_to: Array[float] = [0.0, 0.0]
var _age := 0.0
var _turning: Array[Node3D] = []   # what turns slowly over its plinth behind a door
var _inner: Array[OmniLight3D] = []
## Version 506: how deep each door's passage runs back.
const CORRIDOR := 5.0
## The door walked through (-1 none yet), and how far into it (0..1).
var _walk_door := -1
var _walk := 0.0
## v535: each door's kind ("champion", "traps"...), for what is seen waiting down its passage.
var _kinds: Array = []
## Version 616 (12-critic review of 609, fix 2: "the boss door has no tease: two ordinary
## doors and small grey text make the floor's biggest moment a fake choice"): before a boss
## the hall is the boss's own. Iron bars close both doorways, the boss's lit eyes wait at the
## end of each passage, its face hangs in the medallion over the doors, and the hall shakes
## with its roar as the camera arrives. The two doors are the gift you take in with you.
var _boss := ""
var _bars: Array[Node3D] = []
const BOSS_INFO := {"K": ["SkeletonKing", "roar_king"], "L": ["Lich", "roar_lich"],
	"C": ["CinderColossus", "roar_colossus"], "T": ["Tidecaller", "roar_tide"], "S": ["Sporemother", "roar_spore"],
	"A": ["StarEater", "roar_star"], "P": ["SandPharaoh", "roar_pharaoh"], "M": ["CrystalTyrant", "roar_tyrant"],
	"B": ["Archivist", "roar_archivist"], "F": ["Forgemaster", "roar_forge"], "Q": ["BloodQueen", "roar_queen"],
	"Y": ["Krampus", "roar_krampus"], "D": ["BoneDragon", "roar_dragon"]}


static func boss_title(kind: String) -> String:
	match kind:
		"K": return SkeletonKing.DISPLAY_NAME
		"L": return Lich.DISPLAY_NAME
		"C": return CinderColossus.DISPLAY_NAME
		"T": return Tidecaller.DISPLAY_NAME
		"S": return Sporemother.DISPLAY_NAME
		"A": return StarEater.DISPLAY_NAME
		"P": return SandPharaoh.DISPLAY_NAME
		"M": return CrystalTyrant.DISPLAY_NAME
		"B": return Archivist.DISPLAY_NAME
		"F": return Forgemaster.DISPLAY_NAME
		"Q": return BloodQueen.DISPLAY_NAME
		"Y": return Krampus.DISPLAY_NAME
		"D": return BoneDragon.DISPLAY_NAME
	return "The Boss"


static func boss_col(kind: String) -> Color:
	var info: Array = BOSS_INFO.get(kind, ["", ""])
	return Enemy.BOSS_COLORS.get(str(info[0]), Color(1.0, 0.36, 0.26))


## Builds the hall behind `room` with a doorway for each colour (two) and stands the hero in
## front of them. Returns null if it can't.
static func open(room: Room, colors: Array, kinds: Array = [], boss := "") -> DoorHall:
	if room == null or colors.size() < 2:
		return null
	if current != null and is_instance_valid(current):
		current.queue_free()
	var h := DoorHall.new()
	h.process_mode = Node.PROCESS_MODE_ALWAYS   # (the tree is paused while the doors show)
	room.add_child(h)
	h.position = Vector3(0, 0, -Room.HALF_L - FAR)
	h._kinds = kinds
	h._boss = boss
	h._out = HERO_OUT + HERO_OUT_TALL * h._tall_k()
	h._build(colors)
	if boss != "":
		var info: Array = BOSS_INFO.get(boss, ["", "roar"])
		Sfx.play(str(info[1]), 0.6, 0.9)
	current = h
	if Game.hero and is_instance_valid(Game.hero):
		Game.hero.place_at(h.to_global(Vector3(0, 0, WALL_Z + h._out)))
	return h


## Whether the camera should look at the hall now.
static func showing() -> bool:
	return current != null and is_instance_valid(current) and not current.is_queued_for_deletion() and current.is_inside_tree()


func _exit_tree() -> void:
	if current == self:
		current = null


func _build(colors: Array) -> void:
	var look := Floors.current()
	var wall := Room._wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(look.trim, 0.85)
	var dark := U.mat(Color(0.015, 0.012, 0.03), 1.0)
	# The floor: this place's own, as it lies by a room's far wall.
	var fm := Room._floor_material(look) as ShaderMaterial
	if fm:
		fm.set_shader_parameter("shift", Vector2(0, -Room.HALF_L - WALL_Z))
		fm.set_shader_parameter("blood", 0.0)
		fm.set_shader_parameter("half_size", Vector2(40, 40))
	var f := U.floor_quad(self, Vector2(26, 18), fm if fm else U.mat(look.floor, 0.9), Vector3(0, 0, WALL_Z + 9.0))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The wall: stone to the sides of, between and above the doorways.
	var t := 1.2
	var high := 16.0
	var edge := ARCH_X + ARCH_W * 0.5
	var mid := ARCH_X * 2.0 - ARCH_W
	for side: float in [-1.0, 1.0]:
		U.box(self, Vector3(10.0, high, t), wall, Vector3(side * (edge + 5.0), high * 0.5, WALL_Z - t * 0.5))
	U.box(self, Vector3(mid, ARCH_H, t), wall, Vector3(0, ARCH_H * 0.5, WALL_Z - t * 0.5))
	U.box(self, Vector3(edge * 2.0, high - ARCH_H, t), wall, Vector3(0, (high + ARCH_H) * 0.5, WALL_Z - t * 0.5))
	# A cornice of the floor's trim over the doorways, and a low plinth along the wall.
	U.box(self, Vector3(20.0, 0.3, 0.5), trim, Vector3(0, ARCH_H + 1.75, WALL_Z + 0.2))
	U.box(self, Vector3(20.0, 0.14, 0.3), trim, Vector3(0, ARCH_H + 1.42, WALL_Z + 0.1))
	for i in 2:
		var x := (-1.0 if i == 0 else 1.0) * ARCH_X
		var col: Color = colors[i]
		_doorway(x, col, trim, dark, str(_kinds[i]) if i < _kinds.size() else "", str(look.get("props", "")))
	# A fire bowl on the stone between the doors, burning in this place's own light.
	var iron := U.mat(Color(0.12, 0.11, 0.14), 0.5)
	var bowl := Node3D.new()
	bowl.position = Vector3(0, 3.55, WALL_Z)
	add_child(bowl)
	U.box(bowl, Vector3(0.16, 0.16, 0.7), iron, Vector3(0, 0.0, 0.3))
	U.cylinder(bowl, 0.34, 0.2, iron, Vector3(0, 0.02, 0.62))
	U.cylinder(bowl, 0.26, 0.06, U.mat(Color(1.0, 0.55, 0.15), 1.0, 3.0), Vector3(0, 0.2, 0.62))
	Fx.flame(bowl, Vector2(0.8, 1.25), Vector3(0, 0.24, 0.62))   # (Dec 24: it hung half a metre over its bowl)
	var fl := Flicker.new()
	fl.light_color = look.torch
	fl.omni_range = 8.0
	fl.light_energy = 1.7
	fl.position = Vector3(0, 4.3, WALL_Z + 1.3)
	fl.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fl)
	_dress_wall(look, trim, iron)
	_dress_floor(look, trim)
	_passage(look, trim, iron)


## Version 722 (12-critic review of 708, fix 3d, critic K: "the tall door hall still leaves
## a band of bare hex floor under the hero"; "on tall phones the extra height goes to the hero
## and the scene rather than to empty floor"): the hero stands in a seal set in the floor, on
## a runner of this place's trim that comes from the room behind and goes on to the doors,
## with candles on the floor either side; on a tall phone the hero stands nearer (_out).
func _dress_floor(look: Dictionary, trim: Material) -> void:
	var z := WALL_Z + _out
	var torch: Color = look.torch
	var cloth := U.mat((look.trim as Color).darkened(0.45), 0.9)
	var edge := U.mat((look.trim as Color).darkened(0.1), 0.7)
	# the runner: from under the camera to the seal, and on from the seal to the doors' stone
	var near_len := 6.0
	for seg: Array in [[z + 1.2 + near_len * 0.5, near_len], [(WALL_Z + 0.35 + z - 1.2) * 0.5, z - 1.2 - (WALL_Z + 0.35)]]:
		var mid: float = seg[0]
		var ln: float = seg[1]
		if ln <= 0.1:
			continue
		U.box(self, Vector3(1.3, 0.03, ln), cloth, Vector3(0, 0.015, mid))
		for side: float in [-1.0, 1.0]:
			U.box(self, Vector3(0.1, 0.045, ln), edge, Vector3(side * 0.62, 0.022, mid))
	# the seal round the hero's feet: a dark round, a trim ring, a faint ring of the place's light
	var disc := U.cylinder(self, 1.28, 0.04, U.mat((look.floor as Color).darkened(0.55), 0.85), Vector3(0, 0.0, z))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ring: Array in [[1.12, 1.32, trim], [0.86, 0.92, U.mat(torch, 0.5, 0.8)]]:
		var m := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = ring[0]
		tm.outer_radius = ring[1]
		tm.rings = 40
		tm.ring_segments = 6
		m.mesh = tm
		m.material_override = ring[2]
		m.scale = Vector3(1.0, 0.3, 1.0)
		m.position = Vector3(0, 0.05, z)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		U.box(self, Vector3(0.16, 0.07, 0.16), trim, Vector3(cos(a) * 1.22, 0.04, z + sin(a) * 1.22))
	# candles on the floor either side of the runner, nearer the camera than the hero
	var wax := U.mat(Color(0.93, 0.88, 0.76), 0.6)
	for side: float in [-1.0, 1.0]:
		var base := Vector3(side * CANDLE_X, 0.0, z + CANDLE_Z)
		for c: Array in [[Vector3(0, 0, 0), 0.5], [Vector3(side * 0.24, 0, 0.16), 0.32], [Vector3(-side * 0.16, 0, 0.22), 0.22]]:
			var at: Vector3 = base + (c[0] as Vector3)
			var ht: float = c[1]
			U.cylinder(self, 0.07, ht, wax, at)
			Fx.flame(self, Vector2(0.14, 0.26), at + Vector3(0, ht + 0.02, 0), false, false)
		U.cylinder(self, 0.36, 0.03, U.mat(Color(0.93, 0.88, 0.76), 0.7), base)   # (the wax pooled under them)


## How tall the phone is past 16:9 (0 a 16:9 phone or wider, 1 at 20:9 and taller).
func _tall_k() -> float:
	if not is_inside_tree():
		return 0.0
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	return clampf((0.5625 - aspect) / (0.5625 - 0.45), 0.0, 1.0)


## Version 616 (review of 609, fix 2: "on the tall phone the door hall is a bare wall for the
## top third"): a great medallion over the doors (the boss's face before a boss), two chains
## hanging down the wall into it, and a banner either side in this place's colours.
func _dress_wall(look: Dictionary, trim: Material, iron: Material) -> void:
	var cy := 9.3
	var r := 1.05 if _boss == "" else 1.25
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r * 0.84
	tm.outer_radius = r * 1.06
	tm.rings = 32
	tm.ring_segments = 8
	ring.mesh = tm
	ring.material_override = trim
	ring.rotation.x = PI * 0.5
	ring.position = Vector3(0, cy, WALL_Z + 0.15)
	add_child(ring)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.86
	cm.bottom_radius = r * 0.86
	cm.height = 0.12
	cm.radial_segments = 32
	disc.mesh = cm
	disc.material_override = U.mat(Color(0.05, 0.04, 0.06), 0.6)
	disc.rotation.x = PI * 0.5
	disc.position = Vector3(0, cy, WALL_Z + 0.06)
	add_child(disc)
	if _boss != "":
		var col := boss_col(_boss)
		var glow := MeshInstance3D.new()
		var gt := TorusMesh.new()
		gt.inner_radius = r * 1.06
		gt.outer_radius = r * 1.16
		gt.rings = 32
		gt.ring_segments = 6
		glow.mesh = gt
		glow.material_override = U.mat(col, 0.4, 2.6)
		glow.rotation.x = PI * 0.5
		glow.position = ring.position
		add_child(glow)
		var info: Array = BOSS_INFO.get(_boss, ["", ""])
		var pic := "res://art/ui/bosses/%s.png" % str(info[0])
		if ResourceLoader.exists(pic):
			var tex := load(pic) as Texture2D
			var face := Sprite3D.new()
			face.texture = tex
			face.shaded = false
			face.double_sided = false
			face.pixel_size = (r * 1.62) / maxf(float(tex.get_width()), 1.0)
			face.position = Vector3(0, cy, WALL_Z + 0.2)
			face.modulate = Color(1, 1, 1)
			face.render_priority = 1
			add_child(face)
			# (cut to the round: a ring of the wall's dark over the picture's square corners)
			var mask := MeshInstance3D.new()
			var mt := TorusMesh.new()
			mt.inner_radius = r * 0.8
			mt.outer_radius = r * 1.3
			mt.rings = 32
			mt.ring_segments = 4
			mask.mesh = mt
			mask.material_override = trim
			mask.rotation.x = PI * 0.5
			mask.scale = Vector3(1.0, 0.25, 1.0)
			mask.position = Vector3(0, cy, WALL_Z + 0.24)
			add_child(mask)
	else:
		# this place's gem, set in a ring of bone links
		BossBodies._gem(self, Vector3(0, cy, WALL_Z + 0.2), Vector3(0.36, 0.84, 0.24), U.mat(look.torch, 0.3, 0.8), 8)
		for k in 10:
			var a := TAU * k / 10.0
			var lk := MeshInstance3D.new()
			var lt := TorusMesh.new()
			lt.inner_radius = 0.09
			lt.outer_radius = 0.15
			lt.rings = 10
			lt.ring_segments = 6
			lk.mesh = lt
			lk.material_override = U.mat(Color(0.9, 0.86, 0.74), 0.7)
			lk.position = Vector3(cos(a) * r * 0.62, cy + sin(a) * r * 0.62, WALL_Z + 0.2)
			lk.rotation = Vector3(PI * 0.5 if k % 2 == 0 else 0.0, 0.0, a)
			add_child(lk)
	# two chains hanging from the dark above into the medallion's sides
	var link_m := U.mat(Color(0.2, 0.19, 0.22), 0.45)
	for side: float in [-1.0, 1.0]:
		var x := side * (r + 0.35)
		var y := cy - 0.2
		var k := 0
		while y < 17.0:
			var lk := MeshInstance3D.new()
			var lt := TorusMesh.new()
			lt.inner_radius = 0.1
			lt.outer_radius = 0.17
			lt.rings = 10
			lt.ring_segments = 6
			lk.mesh = lt
			lk.material_override = link_m
			lk.scale = Vector3(1.0, 1.0, 1.7)
			lk.rotation = Vector3(PI * 0.5, 0.0, 0.0) if k % 2 == 0 else Vector3(0.0, PI * 0.5, PI * 0.5)
			lk.position = Vector3(x, y, WALL_Z + 0.32)
			add_child(lk)
			y += 0.42
			k += 1
	# a banner either side, on an iron rod, in this place's trim and torch colours
	var cloth := U.mat((look.trim as Color).darkened(0.35), 0.9)
	var stripe := U.mat(boss_col(_boss) if _boss != "" else (look.torch as Color), 0.6, 0.6)
	for side: float in [-1.0, 1.0]:
		var bx := side * 3.3
		U.box(self, Vector3(1.5, 0.08, 0.08), iron, Vector3(bx, 11.2, WALL_Z + 0.25))
		U.box(self, Vector3(1.25, 3.2, 0.05), cloth, Vector3(bx, 9.55, WALL_Z + 0.2))
		U.box(self, Vector3(0.22, 3.0, 0.06), stripe, Vector3(bx, 9.6, WALL_Z + 0.23))
		# the banner's notched foot: two little points
		for f: float in [-1.0, 1.0]:
			var tip := U.box(self, Vector3(0.45, 0.45, 0.05), cloth, Vector3(bx + f * 0.31, 7.95, WALL_Z + 0.2))
			tip.rotation.z = PI * 0.25


## Version 616 (review of 609, fix 2: "a camera dolly from the cleared room down the passage
## to the doors"): the passage the camera flies down from the room to the hall: a strip of
## this place's floor between low walls, braziers along it.
func _passage(look: Dictionary, trim: Material, iron: Material) -> void:
	# Version 638 (12-critic review of 633, a step-back of 616: "the camera flies down a
	# corridor of flat-colour boxes over a black void, an unfinished test level seen after
	# every room"): the passage is cut through this place's own stone. Its own floor runs
	# between; its own walls' masonry stands either side, out past the screen's edges; its
	# own pillars line both sides; fire bowls burn on the stone between them.
	var z0 := WALL_Z + 18.0
	var z1 := FAR + 1.0
	var mid := (z0 + z1) * 0.5
	var length := z1 - z0
	var fm := Room._floor_material(look) as ShaderMaterial
	if fm:
		fm.set_shader_parameter("shift", Vector2(0, mid - Room.HALF_L - FAR))   # (the room's own pattern runs on)
		fm.set_shader_parameter("blood", 0.0)
		fm.set_shader_parameter("half_size", Vector2(40, 40))
	var pf := U.floor_quad(self, Vector2(PASS_W * 2.0 + 0.4, length), fm if fm else _passage_floor(), Vector3(0, 0.01, mid))
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stone := Room._wall_material(look, U.mat(look.wall, 0.95))
	# (the banks stop half a metre behind the room's far wall, so none of it shows in the fight)
	var b0 := z0 - 1.0
	var b1 := FAR - 0.5
	var bl := b1 - b0
	for side: float in [-1.0, 1.0]:
		U.box(self, Vector3(BANK_W, BANK_H, bl), stone, Vector3(side * (PASS_W + BANK_W * 0.5), BANK_H * 0.5, (b0 + b1) * 0.5))
		U.box(self, Vector3(0.44, 0.16, bl), trim, Vector3(side * (PASS_W + 0.12), BANK_H + 0.08, (b0 + b1) * 0.5))
	# The place's own pillars along both sides (as its rooms have them), and between every
	# pair a fire bowl on the bank's top.
	var room := get_parent() as Room
	var k := 0
	var z := z0 + 2.5
	while z < b1 - 2.0:
		for side: float in [-1.0, 1.0]:
			if room != null:
				var at := position + Vector3(side * (PASS_W - 0.35), 0, z)
				var first := room.get_child_count()
				room._pillar_body(at, stone)
				var made: Array[Node] = []
				for i in range(first, room.get_child_count()):
					made.append(room.get_child(i))
				for c in made:
					c.reparent(self)
					if c is Node3D:
						(c as Node3D).scale *= PILLAR_K
			if k % 2 == 1:
				var bowl := Node3D.new()
				bowl.position = Vector3(side * (PASS_W + 0.55), BANK_H + 0.16, z - 3.0)
				add_child(bowl)
				U.cylinder(bowl, 0.3, 0.2, iron, Vector3(0, 0.0, 0))
				U.cylinder(bowl, 0.22, 0.05, U.mat(Color(1.0, 0.5, 0.14), 1.0, 2.0), Vector3(0, 0.17, 0))
				Fx.flame(bowl, Vector2(0.55, 0.9), Vector3(0, 0.2, 0))
		k += 1
		z += PILLAR_STEP
	# Two of the place's own fire-lights along it, so the stone is lit as the camera passes.
	for lz: float in [z0 + length * 0.3, z0 + length * 0.75]:
		var fl := Flicker.new()
		fl.light_color = look.torch
		fl.omni_range = 9.0
		fl.light_energy = 1.4
		fl.position = Vector3(0, 2.6, lz)
		fl.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(fl)

const PASS_W := 3.3       # the passage's half width (to the face of the stone either side)
const BANK_W := 14.0      # how far the stone runs out either side (past the screen's edge)
const BANK_H := 1.7       # ... and how high it stands
const PILLAR_STEP := 6.0  # metres between the pillars along the passage
const PILLAR_K := 0.82    # the pillars a little lower than in a room (3 m there)


## One doorway: a frame of carved trim with stepped corbels under the lintel, a keystone set
## with a gem, a step at its foot, and the light of what is behind it.
func _doorway(x: float, col: Color, trim: Material, dark: Material, kind := "", props := "") -> void:
	var d := Node3D.new()
	d.position = Vector3(x, 0, WALL_Z)
	add_child(d)
	var hw := ARCH_W * 0.5
	# Version 588 (582 review, art ask 5: "the door hall is one model recoloured"): each
	# place builds its doorways in its own shape (_frame below); the Crypt keeps its corbels.
	_frame(d, FRAME.get(props, "corbel"), trim)
	var gem := U.mat(col.lerp(Color(col.r * 0.6, col.g * 0.6, col.b * 0.6), 0.5), 0.3, 0.35)
	_gems.append(gem)
	var g := BossBodies._gem(d, Vector3(0, ARCH_H + 0.4, 0.5), Vector3(0.24, 0.56, 0.17), gem)   # (Dec 24: a smooth egg before)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the step
	U.box(d, Vector3(ARCH_W + 0.2, 0.16, 1.5), trim, Vector3(0, 0.08, 0.3))
	# Version 506 (review of 499, fix 7, "doors with depth"): behind each doorway a short
	# passage runs back into the light, its floor this place's own stone, its walls lit in
	# the door's colour and brightest at the far end, where what waits behind it glows (a
	# flat lit panel in the doorway read as a painted rectangle).
	var deep := CORRIDOR
	var side_m := U.mat(look_wall(), 0.95)
	for side: float in [-1.0, 1.0]:
		U.box(d, Vector3(0.4, ARCH_H, deep), side_m, Vector3(side * (hw + 0.2), ARCH_H * 0.5, -deep * 0.5))
		# pillars along the passage, one every metre and a half, so its depth reads
		for k in 3:
			U.box(d, Vector3(0.26, ARCH_H - 0.4, 0.3), trim, Vector3(side * (hw - 0.08), (ARCH_H - 0.4) * 0.5, -1.3 - k * 1.5))
	U.box(d, Vector3(ARCH_W + 0.8, 0.4, deep), dark, Vector3(0, ARCH_H + 0.2, -deep * 0.5))
	var pf := U.floor_quad(d, Vector2(ARCH_W, deep), _passage_floor(), Vector3(0, 0.015, -deep * 0.5))
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	U.box(d, Vector3(ARCH_W + 0.4, ARCH_H + 0.2, 0.2), dark, Vector3(0, ARCH_H * 0.5, -deep - 0.3))
	# v535 (review of 519, fix 7, "doors peek at the next room"): down each passage stands
	# what waits behind the door, against its light (a skeleton, spikes, a chest...).
	# Dec 24 2026: a blessing path had only a flat pale ball there, the Shrine a white egg and
	# the Cursed Door a ball with two dots; each is a real thing now (_peek).
	if _boss != "":
		_boss_waits(d, hw)
	else:
		_peek(d, kind, col)
	_frame_extras(d, props, trim, col)
	var inner := OmniLight3D.new()
	inner.light_color = col
	inner.omni_range = deep + 1.0
	inner.light_energy = 0.0
	inner.position = Vector3(0, 1.6, -deep + 1.0)
	d.add_child(inner)
	_inner.append(inner)
	if _glow_shader == null:
		_glow_shader = Shader.new()
		_glow_shader.code = GLOW
	var gm := ShaderMaterial.new()
	gm.shader = _glow_shader
	gm.set_shader_parameter("col", col)
	gm.set_shader_parameter("lit", 0.0)
	_glow.append(gm)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(ARCH_W, ARCH_H)
	q.mesh = qm
	q.material_override = gm
	q.position = Vector3(0, ARCH_H * 0.5, -CORRIDOR - 0.15)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.add_child(q)
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = 8.0
	l.light_energy = 0.0
	l.position = Vector3(0, 1.3, 0.9)
	d.add_child(l)
	_lights.append(l)


## Version 616 (fix 2): before a boss, iron bars across the doorway (they rise as the hero
## walks in) and the boss's lit eyes in the dark at the end of the passage.
func _boss_waits(d: Node3D, hw: float) -> void:
	var col := boss_col(_boss)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_color = Color(0.02, 0.01, 0.02)
	# (Dec 24: it was one black egg, and the door's badge hung right over its eyes. A horned
	# thing crouches there now, low enough that its eyes look out under the badge.)
	var z := -CORRIDOR + 0.9
	var hulk := Node3D.new()
	hulk.position = Vector3(0, 0, z)
	d.add_child(hulk)
	U.sphere(hulk, 1.0, shade, Vector3(0, 0.2, 0)).scale = Vector3(1.32, 0.92, 0.5)
	U.sphere(hulk, 0.46, shade, Vector3(0, 1.02, 0.3)).scale = Vector3(1.05, 0.95, 0.8)
	var eye_m := U.unlit(col.lerp(Color.WHITE, 0.3))
	for s: float in [-1.0, 1.0]:
		U.sphere(hulk, 0.42, shade, Vector3(s * 0.88, 0.72, 0.1))
		var horn := U.cone(hulk, 0.16, 0.62, shade, Vector3.ZERO, 0.12)   # (a bull's horns: out, then up)
		horn.position = Vector3(s * 0.62, 1.16, 0.3)
		horn.rotation.z = -s * 1.38
		var tip := U.cone(hulk, 0.125, 0.52, shade, Vector3.ZERO)
		tip.position = Vector3(s * 0.94, 1.45, 0.3)
		tip.rotation.z = s * 0.12
		var e := U.sphere(hulk, 0.13, eye_m, Vector3(s * 0.2, 1.02, 0.72))
		e.scale = Vector3(1.25, 0.6, 0.5)
		e.rotation.z = s * 0.38
	for m: Node in hulk.get_children():
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bars := Node3D.new()
	d.add_child(bars)
	_bars.append(bars)
	var iron := U.mat(Color(0.14, 0.13, 0.15), 0.4)
	for k in 6:
		var x := -hw + 0.3 + (hw * 2.0 - 0.6) * k / 5.0
		U.cylinder(bars, 0.06, ARCH_H, iron, Vector3(x, 0.0, 0.55))
	for y: float in [1.4, 3.6]:
		U.box(bars, Vector3(hw * 2.0 - 0.3, 0.12, 0.1), iron, Vector3(0, y, 0.55))


## Version 588: which doorway each place builds (by its "props"); any other: "corbel".
const FRAME := {"ice": "round", "water": "round", "abyss": "round", "library": "lancet",
	"ember": "forge", "foundry": "iron", "furnace": "iron", "sand": "pylon", "mine": "rock"}


## The doorway's frame: its jambs, its head and what closes the corners above the opening.
## (The gem in the keystone and the step are the same for all: they sit at ARCH_H.)
func _frame(d: Node3D, kind: String, trim: Material) -> void:
	var hw := ARCH_W * 0.5
	match kind:
		"round", "lancet":
			_arch(d, trim, 0.0 if kind == "round" else 0.62)
		"forge":
			_forge(d)
		"pylon":
			_pylon(d, trim)
		"rock":
			_rock(d)
		"iron":
			_iron(d)
		_:
			# the frame stands a little proud of the wall
			for side: float in [-1.0, 1.0]:
				U.box(d, Vector3(0.42, ARCH_H, 0.5), trim, Vector3(side * (hw + 0.21), ARCH_H * 0.5, 0.05))
				# corbels: two steps closing the top corners, as a pointed arch built of blocks
				U.box(d, Vector3(0.82, 0.5, 1.3), trim, Vector3(side * (hw - 0.41), ARCH_H - 0.25, -0.35))
				U.box(d, Vector3(0.44, 0.5, 1.3), trim, Vector3(side * (hw - 0.22), ARCH_H - 0.75, -0.35))
				U.box(d, Vector3(0.2, 0.45, 1.3), trim, Vector3(side * (hw - 0.1), ARCH_H - 1.22, -0.35))
				# a block at the foot of each jamb
				U.box(d, Vector3(0.6, 0.5, 0.66), trim, Vector3(side * (hw + 0.21), 0.25, 0.1))
			U.box(d, Vector3(ARCH_W + 1.2, 0.62, 0.6), trim, Vector3(0, ARCH_H + 0.31, 0.08))
			U.box(d, Vector3(0.62, 0.95, 0.7), trim, Vector3(0, ARCH_H + 0.36, 0.14))


## A true arch of wedge stones on two jambs with capitals: round (`e` 0) or pointed (each
## half an arc centred `e` past the middle). Its crown meets ARCH_H; the corners above the
## curve are filled with the wall behind the ring.
func _arch(d: Node3D, trim: Material, e: float) -> void:
	var hw := ARCH_W * 0.5
	var r := hw + e
	var rise := sqrt(r * r - e * e)
	var ys := ARCH_H - rise   # where the arch springs
	var t := 0.44
	var fill := U.mat(look_wall(), 0.95)
	for side: float in [-1.0, 1.0]:
		U.box(d, Vector3(0.42, ys, 0.5), trim, Vector3(side * (hw + 0.21), ys * 0.5, 0.05))
		U.box(d, Vector3(0.62, 0.5, 0.66), trim, Vector3(side * (hw + 0.21), 0.25, 0.1))
		U.box(d, Vector3(0.66, 0.24, 0.62), trim, Vector3(side * (hw + 0.21), ys - 0.12, 0.08))   # capital
		# the wedge stones, from the springing to the crown
		var top := acos(clampf(e / r, -1.0, 1.0))
		var n := 5
		for k in n:
			var a := (k + 0.5) / n * top
			var dir := Vector3(-side * cos(a), sin(a), 0.0)
			var c := Vector3(side * e, ys, 0.0) + dir * (r + t * 0.5)
			var b := U.box(d, Vector3(t, r * top / n * 0.9, 0.5), trim, c + Vector3(0, 0, 0.05))
			b.rotation.z = atan2(dir.y, dir.x)
		# the wall closing the corner between the curve and the opening's square top
		var steps := 10
		var h := rise / steps
		for k in steps:
			var y := ys + (k + 0.5) * h
			var dy := y - ys
			var inner := (r - sqrt(maxf(r * r - dy * dy, 0.0))) - e   # how far in from the jamb the curve is
			var w := clampf(inner, 0.0, hw)
			if w > 0.01:
				U.box(d, Vector3(w + 0.02, h + 0.02, 1.3), fill, Vector3(side * (hw - w * 0.5), y, -0.35))
	U.box(d, Vector3(0.56, 0.86, 0.7), trim, Vector3(0, ARCH_H + 0.3, 0.14))   # keystone


## Ember Catacomb and Foundry: a forge mouth. Black basalt jambs in two steps, magma running
## in cracks down them and along a heavy lintel, iron teeth hanging under it.
func _forge(d: Node3D) -> void:
	var hw := ARCH_W * 0.5
	var basalt := U.mat(Color(0.11, 0.095, 0.1), 0.9)
	var magma := U.mat(Color(1.0, 0.36, 0.07), 0.5, 1.1)
	var iron := U.mat(Color(0.36, 0.34, 0.37), 0.4)
	for side: float in [-1.0, 1.0]:
		U.box(d, Vector3(0.72, ARCH_H + 0.2, 0.7), basalt, Vector3(side * (hw + 0.46), (ARCH_H + 0.2) * 0.5, 0.0))
		U.box(d, Vector3(0.3, ARCH_H, 0.5), basalt, Vector3(side * (hw - 0.05), ARCH_H * 0.5, 0.2))
		# a crack of magma zig-zagging down the outer jamb's face
		for k in 6:
			var c := U.box(d, Vector3(0.11, 0.86, 0.04), magma, Vector3(side * (hw + 0.46) + (0.1 if k % 2 == 0 else -0.1), 0.55 + k * 0.78, 0.36))
			c.rotation.z = 0.42 if k % 2 == 0 else -0.42
	U.box(d, Vector3(ARCH_W + 2.0, 0.9, 0.85), basalt, Vector3(0, ARCH_H + 0.45, 0.05))
	U.box(d, Vector3(ARCH_W + 1.4, 0.1, 0.04), magma, Vector3(0, ARCH_H + 0.32, 0.49))
	U.box(d, Vector3(0.7, 1.05, 0.9), basalt, Vector3(0, ARCH_H + 0.45, 0.15))
	for k in 7:
		var tooth := U.cone(d, 0.09, 0.5, iron, Vector3(-hw + 0.22 + k * (ARCH_W - 0.44) / 6.0, ARCH_H - 0.5, 0.3))
		tooth.rotation.x = PI


## Sandfall Tomb: a temple pylon. Jambs that lean in as they rise, a turquoise inlay down
## each, a flat lintel under a flared cornice and a winged sun around the gem.
func _pylon(d: Node3D, trim: Material) -> void:
	var hw := ARCH_W * 0.5
	var inlay := U.mat(Color(0.18, 0.62, 0.68), 0.5, 0.3)
	var gold := U.mat(Color(0.95, 0.74, 0.3), 0.35, 0.5)
	for side: float in [-1.0, 1.0]:
		var j := U.box(d, Vector3(0.6, ARCH_H + 0.1, 0.6), trim, Vector3(side * (hw + 0.3), ARCH_H * 0.5, 0.05))
		j.rotation.z = side * 0.05
		var s := U.box(d, Vector3(0.12, ARCH_H - 0.8, 0.04), inlay, Vector3(side * (hw + 0.3) - side * 0.12, ARCH_H * 0.5 - 0.1, 0.36))
		s.rotation.z = side * 0.05
		var w := U.box(d, Vector3(0.95, 0.16, 0.06), gold, Vector3(side * 0.62, ARCH_H + 0.36, 0.5))
		w.rotation.z = -side * 0.16
		var w2 := U.box(d, Vector3(0.7, 0.12, 0.06), gold, Vector3(side * 0.55, ARCH_H + 0.2, 0.5))
		w2.rotation.z = -side * 0.1
	U.box(d, Vector3(ARCH_W + 1.4, 0.62, 0.62), trim, Vector3(0, ARCH_H + 0.31, 0.08))
	var c := U.box(d, Vector3(ARCH_W + 1.9, 0.36, 0.7), trim, Vector3(0, ARCH_H + 0.78, 0.16))
	c.rotation.x = -0.3
	U.box(d, Vector3(ARCH_W + 1.9, 0.14, 0.5), inlay, Vector3(0, ARCH_H + 1.0, 0.05))


## Clockwork Foundry: a riveted iron portal. Plated jambs with brass rivets, a girder for a
## lintel and a great brass cog over the doorway, half sunk in the wall.
func _iron(d: Node3D) -> void:
	var hw := ARCH_W * 0.5
	var plate := U.mat(Color(0.3, 0.3, 0.33), 0.4)
	var dark := U.mat(Color(0.14, 0.14, 0.16), 0.5)
	var brass := U.mat(Color(0.85, 0.62, 0.28), 0.3, 0.3)
	for side: float in [-1.0, 1.0]:
		U.box(d, Vector3(0.56, ARCH_H, 0.55), plate, Vector3(side * (hw + 0.28), ARCH_H * 0.5, 0.05))
		U.box(d, Vector3(0.14, ARCH_H, 0.6), dark, Vector3(side * (hw + 0.07), ARCH_H * 0.5, 0.05))
		for k in 7:
			for e: float in [-0.16, 0.16]:
				U.sphere(d, 0.055, brass, Vector3(side * (hw + 0.28) + e, 0.4 + k * 0.75, 0.34))
	U.box(d, Vector3(ARCH_W + 1.3, 0.24, 0.7), plate, Vector3(0, ARCH_H + 0.12, 0.05))
	U.box(d, Vector3(ARCH_W + 1.3, 0.24, 0.7), plate, Vector3(0, ARCH_H + 0.68, 0.05))
	U.box(d, Vector3(ARCH_W + 1.1, 0.4, 0.2), dark, Vector3(0, ARCH_H + 0.4, 0.05))
	var cog := Node3D.new()
	cog.position = Vector3(0, ARCH_H + 0.45, 0.42)
	d.add_child(cog)
	var hub := U.cylinder(cog, 0.48, 0.16, brass, Vector3.ZERO)
	hub.rotation.x = PI * 0.5
	for k in 10:
		var a := k / 10.0 * TAU
		var tooth := U.box(cog, Vector3(0.16, 0.2, 0.14), brass, Vector3(sin(a), cos(a), 0) * 0.55)
		tooth.rotation.z = -a
	var axle := U.cylinder(cog, 0.14, 0.22, dark, Vector3.ZERO)
	axle.rotation.x = PI * 0.5


## Amethyst Mine: a doorway hacked through the rock, rough boulders for jambs and head (its
## timber frame and lantern stand in front, _frame_extras).
func _rock(d: Node3D) -> void:
	var hw := ARCH_W * 0.5
	var rock := U.mat(look_wall().lightened(0.08), 0.95)
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var b := U.box(d, Vector3(0.7 + 0.12 * ((k + int(side)) % 3), 1.15, 0.75), rock, Vector3(side * (hw + 0.32 + 0.06 * (k % 2)), 0.55 + k * 1.05, 0.0))
			b.rotation = Vector3(0.12 * (k % 3 - 1), 0.2 * side, 0.1 * ((k * 2 + 1) % 3 - 1))
	for k in 4:
		var b := U.box(d, Vector3(1.25, 0.75 + 0.1 * (k % 2), 0.8), rock, Vector3(-hw - 0.2 + k * 1.15, ARCH_H + 0.35 + 0.08 * (k % 2), 0.02))
		b.rotation = Vector3(0.1 * (k % 2), 0.15 * (k - 1.5), 0.12 * ((k % 3) - 1))


## Light rising from beyond the threshold: bright at the foot, dark at the top (where the
## door's name is written), with slow shafts drifting across it.
const GLOW := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 col : source_color = vec4(0.6, 0.75, 1.0, 1.0);
uniform float lit = 1.0;

void fragment() {
	float y = 1.0 - UV.y;
	float rise = pow(1.0 - y, 3.4);
	float shaft = 0.5 + 0.5 * sin(UV.x * 11.0 + TIME * 0.6 + sin(TIME * 0.37 + y * 4.0) * 1.3);
	float side = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float glow = rise * (1.05 + 0.3 * shaft) + 0.09 * side;
	vec3 c = mix(col.rgb, vec3(1.0), rise * rise * 0.55) * glow;
	ALBEDO = c * lit + vec3(0.012, 0.01, 0.022);
}
"""


func _process(delta: float) -> void:
	_age += delta
	for i in _glow.size():
		_press[i] = move_toward(_press[i], _press_to[i], delta * 8.0)
		# the light comes on behind each door in turn
		var lit := clampf((_age - 0.15 - 0.22 * i) * 1.8, 0.0, 1.0) * (1.0 + 0.45 * _press[i])
		_glow[i].set_shader_parameter("lit", lit)
		_lights[i].light_energy = 3.4 * lit
		_gems[i].emission_energy_multiplier = 0.35 + 0.55 * lit   # (a lit jewel, not a white lamp)
		_inner[i].light_energy = 1.3 * minf(lit, 1.15)   # (v510: at 2.6 the hero walking in washed out to white)
	for i in _turning.size():
		var tn := _turning[i]
		tn.rotation.y = _age * 1.1 + i * 1.7
		tn.position.y = float(tn.get_meta("y")) + 0.07 * sin(_age * 2.2 + i * 1.7)
	if _walk_door >= 0 and _walk_door < _bars.size():
		_bars[_walk_door].position.y = (ARCH_H + 0.3) * clampf(_walk * 2.2, 0.0, 1.0)
	if _walk_door >= 0:
		_walk = minf(1.0, _walk + delta / WALK_TIME)
		var h := Game.hero
		if h != null and is_instance_valid(h):
			var x := (-1.0 if _walk_door == 0 else 1.0) * ARCH_X
			var from := Vector3(0, 0, WALL_Z + _out)
			var to := Vector3(x, 0, WALL_Z - 1.6)
			var k := _walk * _walk * (3.0 - 2.0 * _walk)
			h.global_position = to_global(from.lerp(to, k))
			var dir := to - from
			h.rotation.y = atan2(-dir.x, -dir.z)   # v526: faces the way he walks (the + PI walked him in backward)


## Version 506: the hero walks into door `i` while the camera pushes in after them;
## `done` is called as they pass under the arch.
## Version 605 (review of 598, fix 7): a little longer than it was (0.7 s), so the door's light can grow
## over the second half of the walk (Game.door_flood); the chosen door's light swells well
## past a thumb's press and the other door's dims, so the pick reads at a glance.
const WALK_TIME := 0.9

func walk_through(i: int, done: Callable) -> void:
	_walk_door = i
	_walk = 0.0
	_press_to[i] = 1.8
	if 1 - i >= 0 and 1 - i < _press_to.size():
		_press_to[1 - i] = -0.9
	var h := Game.hero
	if h != null and is_instance_valid(h) and h.visual != null:
		h.visual.process_mode = Node.PROCESS_MODE_ALWAYS
		h.visual.set_moving(true)
	var t := get_tree().create_timer(WALK_TIME, true)
	t.timeout.connect(func():
		if h != null and is_instance_valid(h) and h.visual != null:
			h.visual.process_mode = Node.PROCESS_MODE_INHERIT
		done.call())


## The wall's own stone for the passages (Room's wall colour, a shade darker).
func look_wall() -> Color:
	return (Floors.current().wall as Color).darkened(0.25)


func _passage_floor() -> Material:
	var look := Floors.current()
	var m := StandardMaterial3D.new()
	m.albedo_color = (look.floor as Color).darkened(0.15)
	m.roughness = 0.75
	return m


## A thumb is on door `i` (its light swells).
func press(i: int, on: bool) -> void:
	if _walk_door >= 0:
		return   # (v605: the thumb lifting off the picked door doesn't put its light out)
	if i >= 0 and i < _press_to.size():
		_press_to[i] = 1.0 if on else 0.0


## Puts `cam` where it sees the two doorways across the phone's width, whatever the phone's
## shape (a taller phone sees more floor and more wall), drifting in a little as it opens.
## `settled`: where it comes to rest (for laying out the words).
func pose(cam: Camera3D, settled := false) -> void:
	var size := cam.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var half_h := atan(tan(deg_to_rad(cam.fov) * 0.5) * aspect)
	# Version 692 (12-critic review of 686, fix 2, critic K: "on tall phones the door hall
	# leaves the bottom quarter as empty floor while the doors stay small"): a taller phone
	# shows a narrower strip of the wall (down to the doorways and a little of their frames),
	# so the camera comes in, the doors grow and the hero stands lower, over that floor.
	var tall := clampf((0.5625 - aspect) / (0.5625 - 0.45), 0.0, 1.0)
	var dist := lerpf(VIEW_W, VIEW_W_TALL, tall) * 0.5 / tan(half_h)
	# (v722: on a tall phone the hero stands nearer and lower, feet further down the screen)
	dist = maxf(dist, _dist_for_feet(cam.fov, _out, lerpf(FEET_LOW, FEET_LOW_TALL, tall)))
	# Version 526 (Jesse's Fold recordings): on a near-square screen (a Fold opened, a
	# tablet) fitting the wall across the width brought the camera so close that the hero,
	# standing 3.3 m out from the wall, was cut off at the bottom (only the quiver showed).
	# Step back until the hero's feet sit no lower than FEET_LOW of the way down the screen.
	var ease_in := 1.0 if settled else 1.0 - pow(1.0 - clampf(_age / 0.8, 0.0, 1.0), 3.0)
	dist *= lerpf(1.05, 1.0, ease_in)
	var eye := to_global(Vector3(0, LOOK_Y + 0.5, WALL_Z + dist))
	var at := to_global(Vector3(0, LOOK_Y, WALL_Z))
	if _boss != "" and not settled and _age < 1.2:
		var q := (1.0 - _age / 1.2) * 0.07 * Game.shake_scale
		eye += Vector3(sin(_age * 57.0), sin(_age * 71.0 + 1.3), 0.0) * q
	if _walk_door >= 0 and not settled:
		# (v506: the camera follows the hero in, toward the chosen doorway)
		var k := _walk * _walk
		var x := (-1.0 if _walk_door == 0 else 1.0) * ARCH_X
		eye = eye.lerp(to_global(Vector3(x * 0.6, LOOK_Y - 1.4, WALL_Z + dist * 0.45)), k)
		at = at.lerp(to_global(Vector3(x, 2.0, WALL_Z - 2.0)), k)
	cam.look_at_from_position(eye, at)


## How far back the camera must stand for the hero's feet (3.3 m out from the wall) to sit
## FEET_LOW of the way down the screen (0.5 = the middle, 1 = the bottom edge).
const FEET_LOW := 0.84
const HERO_OUT := 3.3
const HERO_OUT_TALL := 2.3     # (v722) how much nearer the camera the hero stands on a 20:9 phone
const FEET_LOW_TALL := 0.92     # (v722) ... and how far down the screen the feet may come there
const CANDLE_X := 1.55         # (v722) the floor candles, either side of the runner
const CANDLE_Z := 1.6          # (v722) ... this far nearer the camera than the hero
## (v722) How far out from the wall the hero stands in this hall.
var _out := HERO_OUT

static func _dist_for_feet(fov_deg: float, out := HERO_OUT, feet_low := FEET_LOW) -> float:
	var limit := atan((feet_low - 0.5) * 2.0 * tan(deg_to_rad(fov_deg) * 0.5))
	var eye_y := LOOK_Y + 0.5
	var d := out + 1.0
	while d < 40.0:
		var below := atan(eye_y / (d - out)) - atan(0.5 / d)
		if below <= limit:
			break
		d += 0.25
	return d


## Doorway `i`'s place on screen (the opening itself), for the words written in it.
func door_rect(cam: Camera3D, i: int) -> Rect2:
	var x := (-1.0 if i == 0 else 1.0) * ARCH_X
	var a := cam.unproject_position(to_global(Vector3(x - ARCH_W * 0.5, ARCH_H, WALL_Z)))
	var b := cam.unproject_position(to_global(Vector3(x + ARCH_W * 0.5, 0.0, WALL_Z)))
	return Rect2(a, b - a)


## The sculpts that stand behind the doors, read from storage while the blessing cards are up.
static func fetch() -> void:
	RelicFight.fetch_relics()
	FormAttack.fetch()


## A stepped stone plinth, `h` high.
func _plinth(d: Node3D, z: float, h: float, stone: Material, x := 0.0, w := 0.72) -> void:
	U.box(d, Vector3(w * 1.36, 0.14, w * 1.36), stone, Vector3(x, 0.07, z))
	U.box(d, Vector3(w, h - 0.26, w), stone, Vector3(x, h * 0.5, z))
	U.box(d, Vector3(w * 1.24, 0.12, w * 1.24), stone, Vector3(x, h - 0.06, z))


## One of the sculpted ice shards, crystals or bones of the relics and final forms.
func _sculpt(d: Node3D, piece: String, size: float, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D
	if piece.begins_with("F"):
		mi = MeshInstance3D.new()
		mi.mesh = FormAttack.mesh(piece)
		mi.material_override = FormAttack.skin()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * size
		mi.position = at
		d.add_child(mi)
	else:
		mi = RelicFight.part(piece, size, d, at)
	mi.rotation.y = turn
	return mi


## v535: what waits behind a door, at the far end of its passage. `kind` is the door's kind; a
## blessing path's names its family too ("path:frost").
func _peek(d: Node3D, kind: String, col: Color) -> void:
	var z := -CORRIDOR + 1.1
	var shade := U.mat(Color(0.05, 0.04, 0.06), 0.9)
	var stone := U.mat(Color(0.34, 0.32, 0.37), 0.9)
	var iron := U.mat(Color(0.14, 0.13, 0.15), 0.45)
	var glow := U.mat(col.lerp(Color.WHITE, 0.3), 0.4, 3.0)
	match kind:
		"path:flame":
			# a great fire bowl, roaring
			_plinth(d, z, 0.6, stone)
			U.cone(d, 0.3, 0.34, iron, Vector3(0, 0.6, z), 0.62)
			U.cylinder(d, 0.68, 0.12, iron, Vector3(0, 0.92, z))
			U.cylinder(d, 0.56, 0.05, U.mat(Color(1.0, 0.5, 0.14), 1.0, 2.4), Vector3(0, 1.02, z))
			Fx.flame(d, Vector2(1.3, 1.5), Vector3(0, 1.02, z))
			Fx.flame(d, Vector2(0.75, 0.95), Vector3(-0.32, 1.0, z + 0.1), false, false)
			Fx.flame(d, Vector2(0.7, 0.85), Vector3(0.34, 1.0, z + 0.1), false, false)
		"path:frost":
			# ice grown up out of the floor
			_sculpt(d, "FIce", 1.55, Vector3(0.05, 0.1, z - 0.1), 0.4)
			_sculpt(d, "FIce", 0.85, Vector3(-0.85, 0.05, z + 0.35), 2.1)
			_sculpt(d, "FIce", 0.7, Vector3(0.9, 0.05, z + 0.4), -1.2)
		"path:bolt":
			# the great crossbow on its post, drawn, looking out of the door
			_plinth(d, z, 0.3, stone, 0.0, 0.95)
			_sculpt(d, "RPost", 1.5, Vector3(0, 0.3, z), 0.3)
			_sculpt(d, "RBow", 1.5, Vector3(0, 0.3 + 0.69 * 1.5, z), 0.62).rotation.x = 0.28
		"path:bone":
			# old skulls, heaped
			_sculpt(d, "RSkull", 1.0, Vector3(-0.55, 0.5, z + 0.05), 0.35)
			_sculpt(d, "RSkull", 0.95, Vector3(0.58, 0.48, z + 0.1), -0.45)
			_sculpt(d, "RSkull", 1.15, Vector3(0.02, 1.3, z - 0.1), 0.08)
		"champion":
			# a skeleton warrior waiting, its eyes lit, a shield on its arm
			var sc := Art.get_model(Art.SKELETON_WARRIOR)
			if sc == null:
				return
			var m := sc.instantiate() as Node3D
			Art.bind_skins(m)
			d.add_child(m)
			Art.fit_height(m, 2.0)
			m.position = Vector3(0, 0, z)
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = shade
			var ap := m.find_children("*", "AnimationPlayer", true, false)
			if not ap.is_empty():
				var anim := ap[0] as AnimationPlayer
				for n in anim.get_animation_list():
					if "Idle" in n:
						anim.play(n)
						break
			for side: float in [-1.0, 1.0]:
				U.sphere(d, 0.07, glow, Vector3(side * 0.13, 1.6, z + 0.34))
		"traps":
			# two rows of spikes across the floor, their tips hot
			var tip := U.mat(Color(1.0, 0.35, 0.25), 0.4, 2.0)
			for row in 2:
				for k in 5:
					var px := -1.05 + k * 0.525
					var pz := z + 1.4 - row * 1.2
					U.cone(d, 0.14, 0.55, shade, Vector3(px, 0, pz))
					U.cone(d, 0.05, 0.16, tip, Vector3(px, 0.47, pz))
		"treasure":
			# an open chest, gold heaped in it and round it
			var chest := Art.get_model("chest")
			var coins := Art.get_model("coin_stack_small")
			if chest != null:
				var c := chest.instantiate() as Node3D
				d.add_child(c)
				c.scale = Vector3.ONE * 1.05
				c.position = Vector3(0, 0, z - 0.1)
				var lid := c.find_child("chest_lid", true, false) as Node3D
				if lid != null:
					lid.rotation.x = -1.15
			U.sphere(d, 0.6, U.mat(Color(1.0, 0.78, 0.28), 0.35, 0.9), Vector3(0, 0.42, z - 0.08)).scale = Vector3(1.15, 0.55, 0.8)
			if coins != null:
				for at: Vector3 in [Vector3(-0.95, 0, z + 0.55), Vector3(0.9, 0, z + 0.75), Vector3(0.1, 0.62, z - 0.05)]:
					var cs := coins.instantiate() as Node3D
					d.add_child(cs)
					cs.position = at
					cs.rotation.y = at.x * 2.0
					cs.scale = Vector3.ONE * (0.75 if at.y == 0.0 else 0.6)
		"spring":
			# a fountain: a wide basin, a smaller one on a stem, and the water falling between
			var wet := U.mat(Color(0.42, 0.46, 0.47), 0.7)
			U.cylinder(d, 1.02, 0.14, wet, Vector3(0, 0, z))
			U.cone(d, 0.78, 0.42, wet, Vector3(0, 0.12, z), 0.98)
			U.cylinder(d, 0.86, 0.02, glow, Vector3(0, 0.535, z))
			U.cylinder(d, 0.15, 0.9, wet, Vector3(0, 0.4, z))
			U.cone(d, 0.16, 0.26, wet, Vector3(0, 1.2, z), 0.5)
			U.cylinder(d, 0.42, 0.02, glow, Vector3(0, 1.455, z))
			U.cone(d, 0.09, 0.5, glow, Vector3(0, 1.46, z), 0.02)
			var fall := U.unlit(Color(col.lerp(Color.WHITE, 0.45), 0.42))
			fall.cull_mode = BaseMaterial3D.CULL_DISABLED
			for k in 7:   # (threads of water off the upper rim, not one sheet)
				var a := TAU * k / 7.0 + 0.25
				U.cylinder(d, 0.045, 0.92, fall, Vector3(cos(a) * 0.55, 0.53, z + sin(a) * 0.55))
		"shrine":
			# the loaded die (a reroll), turning over its plinth
			_plinth(d, z, 0.85, stone)
			var die := Node3D.new()
			die.position = Vector3(0, 1.43, z)
			die.set_meta("y", die.position.y)
			d.add_child(die)
			_sculpt(die, "RDie", 1.35, Vector3.ZERO).rotation = Vector3(0.6, 0.0, 0.62)
			_turning.append(die)
		"dark":
			# nothing lit; eyes in the dark
			for k in 3:
				var at := Vector3(-0.8 + k * 0.8, 1.0 + 0.35 * (k % 2), z - 0.2 + 0.5 * (k % 2))
				for side: float in [-1.0, 1.0]:
					U.sphere(d, 0.06, glow, at + Vector3(side * 0.13, 0, 0))
		"cursed":
			# a skull on a plinth between burning candles
			_plinth(d, z, 0.85, stone, 0.0, 0.8)
			_sculpt(d, "RSkull", 0.95, Vector3(0, 1.36, z), 0.12)
			var wax := U.mat(Color(0.72, 0.66, 0.55), 0.8)
			for side: float in [-1.0, 1.0]:
				for k in 3:
					var h: float = [0.78, 0.5, 0.34][k]
					var at := Vector3(side * (0.86 + 0.24 * (k % 2)), 0, z + 0.1 + 0.24 * k)
					U.cylinder(d, 0.095, h, wax, at)
					Fx.flame(d, Vector2(0.2, 0.34), at + Vector3(0, h + 0.01, 0), false, false)


## v535 (review of 519, fix 7, "frames per floor"): each place dresses its doorways its own
## way, on top of the shared carved frame.
func _frame_extras(d: Node3D, props: String, trim: Material, col: Color) -> void:
	var hw := ARCH_W * 0.5
	var top := ARCH_H + 0.62
	match props:
		"bone":
			# a skull on each jamb (Dec 24: the sculpted one; a white ball with two dots before)
			for side: float in [-1.0, 1.0]:
				_sculpt(d, "RSkull", 0.62, Vector3(side * (hw + 0.21), top + 0.36, 0.15), -side * 0.3)
		"sand":
			# little pyramids on the jambs, and a scarab gem on the lintel
			for side: float in [-1.0, 1.0]:
				var py := U.cone(d, 0.42, 0.8, trim, Vector3(side * (hw + 0.21), top, 0.08))
				py.rotation.y = PI * 0.25
		"library":
			# stacks of books on the lintel
			var cols := [Color(0.45, 0.12, 0.12), Color(0.15, 0.25, 0.45), Color(0.2, 0.35, 0.18)]
			for side: float in [-1.0, 1.0]:
				for k in 3:
					var b := U.box(d, Vector3(0.7 - k * 0.08, 0.14, 0.5), U.mat(cols[k], 0.8), Vector3(side * (hw + 0.1), top + 0.07 + k * 0.14, 0.12))
					b.rotation.y = 0.2 * (k - 1) * side
		"abyss":
			# v588: stars caught round the arch, glowing (it shared the Ice gable before)
			var star := U.mat(col.lerp(Color(0.85, 0.9, 1.0), 0.7), 0.2, 2.0)
			for k in 9:
				var a := -PI * 0.5 + k / 8.0 * PI
				var p := Vector3(sin(a) * (hw + 0.5), ARCH_H - hw + cos(a) * (hw + 0.5), 0.4)
				var st := U.sphere(d, 0.07 + 0.05 * (k % 2), star, p)
				st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"ice":
			# a peaked gable over the lintel, and icicles under it
			for side: float in [-1.0, 1.0]:
				var g := U.box(d, Vector3(hw + 0.9, 0.34, 0.5), trim, Vector3(side * (hw + 0.9) * 0.42, top + 0.5, 0.08))
				g.rotation.z = -side * 0.5
			var chip := U.mat(col.lerp(Color(0.8, 0.95, 1.0), 0.6), 0.2, 1.2)
			for k in 5:
				var c := U.cone(d, 0.09, 0.45 + 0.15 * (k % 2), chip, Vector3(-1.0 + k * 0.5, ARCH_H - 0.5 - 0.15 * (k % 2), 0.32))
				c.rotation.x = PI
		"foundry", "furnace", "ember":
			# iron bands round the jambs, with rivets
			var iron := U.mat(Color(0.14, 0.13, 0.15), 0.45)
			var hot := U.mat(Color(1.0, 0.45, 0.12), 0.5, 2.5) if props == "ember" else U.mat(Color(0.75, 0.7, 0.62), 0.4)
			for side: float in [-1.0, 1.0]:
				for k in 3:
					var y := 0.9 + k * 1.6
					U.box(d, Vector3(0.52, 0.22, 0.6), iron, Vector3(side * (hw + 0.21), y, 0.06))
					U.sphere(d, 0.06, hot, Vector3(side * (hw + 0.21), y, 0.37))
		"fungus":
			# glowing caps growing from the jambs
			var cap := U.mat(col.lerp(Color(0.3, 1.0, 0.8), 0.5), 0.5, 1.4)
			for side: float in [-1.0, 1.0]:
				for k in 3:
					var c := U.sphere(d, 0.22 - k * 0.04, cap, Vector3(side * (hw + 0.42), 1.2 + k * 1.1, 0.25))
					c.scale = Vector3(1.0, 0.45, 1.0)
		"water":
			# shells on the jambs and weed hanging from the lintel
			var shell := U.mat(Color(0.95, 0.82, 0.75), 0.5)
			var weed := U.mat(Color(0.12, 0.42, 0.3), 0.9)
			for side: float in [-1.0, 1.0]:
				# (Dec 24: a scallop, five ribs fanned out; a white egg before)
				for k in 5:
					var a := (k - 2) * 0.42
					var rib := U.cone(d, 0.04, 0.5, shell, Vector3.ZERO, 0.115)
					rib.position = Vector3(side * (hw + 0.21) + sin(a) * 0.25, top + 0.04 + cos(a) * 0.25, 0.2)
					rib.rotation.z = -a
					rib.scale.z = 0.5
			for k in 6:
				U.box(d, Vector3(0.08, 0.5 + 0.25 * (k % 3), 0.06), weed, Vector3(-1.3 + k * 0.52, ARCH_H - 0.3 - 0.12 * (k % 3), 0.42))
		"mine":
			# a timber frame with a lantern
			var wood := U.mat(Color(0.32, 0.2, 0.1), 0.85)
			for side: float in [-1.0, 1.0]:
				U.box(d, Vector3(0.3, ARCH_H, 0.3), wood, Vector3(side * (hw - 0.05), ARCH_H * 0.5, 0.42))
			U.box(d, Vector3(ARCH_W + 0.4, 0.32, 0.34), wood, Vector3(0, ARCH_H - 0.1, 0.42))
			U.sphere(d, 0.13, U.mat(Color(1.0, 0.75, 0.35), 0.4, 3.0), Vector3(0, ARCH_H - 0.45, 0.5))
