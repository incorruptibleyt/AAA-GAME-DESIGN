class_name BossArena
## Build 987 (Jesse, Dec 30 2026, "use it to improve the game": big scenery pieces made on a
## rented computer): every boss of the crypt fights in a place of its own. Before this, all
## ten boss rooms were the same hall with four of the place's small pillars.
##
## Each arena has five things of its own: a seat behind the boss (the King's throne of bones,
## the Lich's altar, the Pharaoh's coffin...) which goes down into the floor when the boss
## falls and shows the way out behind it (Game: BossArena.fall), a gate round that way out, a big piece in each far
## corner, four pillars that stop shots as the old ones did, and a carving in the floor.
##
## The pieces (art/original/arenas) are each one mesh with one painted picture; what glows in
## a piece (lava, green lamps, gems) is its second surface, lit with the same picture.
## The arena goes with the boss, wherever it is fought (a run, the rush, a rematch, the dive,
## the week's crypt, a race). The events' halls keep their own dress.

const DIR := "res://art/original/arenas/%s_%s.%s"
## The boss's letter -> its arena, the dress of its own place ("props" in Floors.THEMES).
const ARENAS := {
	"K": ["king", "bone"], "L": ["lich", "ice"], "C": ["ember", "ember"], "S": ["grotto", "fungus"],
	"P": ["sand", "sand"], "T": ["tide", "water"], "M": ["mine", "mine"], "B": ["library", "library"],
	"F": ["forge", "foundry"], "A": ["star", "abyss"],
}
## For each arena: the light at the seat's heart, how strong the glowing parts are, how far
## the seat's middle stands from the far wall, how wide it blocks, and the far corner pieces'
## turn towards the room (degrees; the right one is turned the other way).
const LOOK := {
	"king": {"heart": Color(1.0, 0.66, 0.3), "glow": 1.0, "back": 1.45, "r": 1.35, "turn": 24.0},
	"lich": {"heart": Color(0.35, 1.0, 0.6), "glow": 1.5, "back": 1.45, "r": 1.3, "turn": 24.0},
	"ember": {"heart": Color(1.0, 0.45, 0.12), "glow": 1.6, "back": 1.9, "r": 1.8, "turn": 28.0},
	"grotto": {"heart": Color(0.45, 0.85, 1.0), "glow": 1.1, "back": 1.6, "r": 1.35, "turn": 0.0},
	"sand": {"heart": Color(1.0, 0.8, 0.35), "glow": 1.0, "back": 1.3, "r": 1.2, "turn": 0.0},
	"tide": {"heart": Color(0.45, 0.95, 1.0), "glow": 1.0, "back": 1.8, "r": 1.7, "turn": 20.0},
	"mine": {"heart": Color(0.8, 0.4, 1.0), "glow": 1.4, "back": 1.75, "r": 1.7, "turn": 0.0},
	"library": {"heart": Color(1.0, 0.82, 0.5), "glow": 1.0, "back": 1.35, "r": 1.75, "turn": 0.0},
	"forge": {"heart": Color(1.0, 0.55, 0.18), "glow": 1.7, "back": 1.6, "r": 1.4, "turn": 0.0},
	"star": {"heart": Color(0.6, 0.8, 1.0), "glow": 1.3, "back": 1.5, "r": 1.4, "turn": 30.0, "gate_y": -1.15},
}
## Where each arena's pillars stand (column, row of the 9 x 15 cells; the boss rises in 4, 5).
## The King keeps the four every boss room had.
const PILLARS := {
	"lich": [[2, 4], [6, 4], [1, 9], [7, 9]],                        # an aisle to the altar
	"ember": [[1, 4], [7, 4], [2, 8], [6, 8]],
	"grotto": [[1, 6], [7, 6], [2, 9], [6, 9]],
	"sand": [[1, 4], [7, 4], [1, 7], [7, 7], [1, 10], [7, 10]],      # a temple's two rows
	"tide": [[1, 5], [7, 5], [2, 9], [6, 9]],
	"mine": [[1, 4], [7, 5], [2, 8], [7, 9]],                        # as the rock left them
	"library": [[1, 4], [7, 4], [1, 8], [7, 8]],
	"forge": [[2, 7], [6, 7], [1, 10], [7, 10]],
	"star": [[2, 4], [6, 4], [1, 7], [7, 7]],                        # half a ring
}
const FLOOR_W := 6.6         # metres across the carving in the floor
const FLOOR_Y := 0.022
const SINK := 1.25           # seconds the seat takes to go down

## The arena of the room being built ("" = none).
static var now := ""
static var _own_place := false
static var _kept := {}       # piece -> [mesh, materials], this arena's only
static var _kept_for := ""


## Called first when a room is built: is it a boss's own room, and whose? Returns the room's
## plan, with the pillars where this arena has them.
static func begin(layout: Array) -> Array:
	now = ""
	if Game.event != "" or "noarena" in OS.get_cmdline_user_args():
		return layout
	var boss_room := false
	for line: String in layout:
		if line.contains("K"):
			boss_room = true
			break
	if not boss_room:
		return layout
	var a: Array = ARENAS.get(Game.boss_kind(), [])
	if a.is_empty() or not ResourceLoader.exists(DIR % [a[0], "seat", "glb"]):
		return layout
	now = a[0]
	_own_place = str(Floors.current().get("props", "")) == str(a[1])
	if _kept_for != now:
		_kept.clear()
		_kept_for = now
	if not PILLARS.has(now):
		return layout
	var out := []
	for line: String in layout:
		out.append(line.replace("#", "."))
	for c: Array in PILLARS[now]:
		var line: String = out[c[1]]
		out[c[1]] = line.substr(0, c[0]) + "#" + line.substr(int(c[0]) + 1)
	return out


static func on() -> bool:
	return now != ""


# ---------------------------------------------------------------- the pieces

## One piece's mesh with its materials: the painted one, and the same picture shining for
## what glows in it.
static func _piece(part: String) -> Array:
	if _kept.has(part):
		return _kept[part]
	var got := []
	var path := DIR % [now, part, "glb"]
	if ResourceLoader.exists(path):
		var root: Node = (load(path) as PackedScene).instantiate()
		var found := root.find_children("*", "MeshInstance3D", true, false)
		if not found.is_empty():
			var mesh := (found[0] as MeshInstance3D).mesh
			var tex: Texture2D = load(DIR % [now, part, "webp"])
			var mats := []
			for i in mesh.get_surface_count():
				var old := mesh.surface_get_material(i)
				mats.append(_paint(tex, old != null and old.resource_name.begins_with("Glow")))
			got = [mesh, mats]
		root.free()
	_kept[part] = got
	return got


static func _paint(tex: Texture2D, glows: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.92
	m.metallic_specular = 0.2
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.65
	if glows:
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_texture = tex
		m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		m.emission_energy_multiplier = float(LOOK[now].glow)
	return m


## Stands a piece in the room; `mirror` turns it into its own reflection (the right corner).
static func _stand(parent: Node3D, part: String, p: Vector3, turn := 0.0, mirror := false) -> MeshInstance3D:
	var got := _piece(part)
	if got.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Arena " + part
	mi.mesh = got[0]
	for i in (got[1] as Array).size():
		mi.set_surface_override_material(i, got[1][i])
	var b := Basis(Vector3.UP, deg_to_rad(turn))
	if mirror:
		b = Basis.from_scale(Vector3(-1, 1, 1)) * b
	mi.transform = Transform3D(b, p)
	mi.set_meta("no_batch", true)   # (already one mesh)
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- building

## The arena's pillar at `p` instead of the place's (Room._pillar_body).
static func pillar(room: Node3D, p: Vector3) -> bool:
	if not on():
		return false
	return _stand(room, "pillar", p, 0.0, p.x > 0.0) != null


## The seat, the gate, the corner pieces and the floor (at the end of Room._read_layout, so
## what is scattered about afterwards keeps clear of them).
static func lay(room: Room) -> void:
	if not on():
		return
	var look: Dictionary = LOOK[now]
	var far := -Room.HALF_L
	# the seat, right before the way out: nobody can get behind it, where the camera would lose them
	var seat := Node3D.new()
	seat.name = "ArenaSeat"
	seat.position = Vector3(0, 0, far + float(look.back))
	seat.set_meta("no_batch", true)
	room.add_child(seat)
	_stand(seat, "seat", Vector3.ZERO)
	var r: float = look.r
	room._add_obstacle(seat.position, r, "round", 2.2)
	room.obstacles[-1]["seat"] = true
	var light := OmniLight3D.new()
	light.name = "Heart"
	light.light_color = look.heart
	light.light_energy = 1.5
	light.omni_range = 5.0
	light.position = Vector3(0, 1.9, float(look.back) * 0.5 + 1.0)
	light.shadow_enabled = false
	light.visible = Game._high_graphics
	seat.add_child(light)
	room.set_meta("arena_seat", seat)
	# the gate round the way out, its posts inside the wall's face by a good half
	_stand(room, "gate", Vector3(0, float(look.get("gate_y", 0.0)), far - 0.12))   # (the star gate is a ring: its lower part is in the ground)
	_breathe(room)
	for x: float in [-2.25, 2.25]:
		room._add_obstacle(Vector3(x, 0, far - 0.1), 0.95)
	# a big piece in each far corner
	for side: float in [-1.0, 1.0]:
		var corner := Vector3(side * Room.HALF_W, 0, far)
		var p := corner + Vector3(-side * 1.25, 0, 1.25)
		_stand(room, "side", p, float(look.turn), side > 0.0)
		# (centred on the room's true corner, as the usual corner pieces are: a push out of it
		# always points into the room)
		room._add_obstacle(corner, 0.8 + Vector2(1.25, 1.25).length())
	if _own_place:
		_carving(room)
	# Jan 2 2027 (fix 7 of the 1002 review): the arena's own shape on the floor (arena_zone.gd).
	ArenaZone.lay_for(room, now)


## What glows in the arena's pieces, brighter and dimmer like coals.
static func _shining() -> Array:
	var out := []
	for part: String in _kept:
		if not (_kept[part] as Array).is_empty():
			for m: StandardMaterial3D in _kept[part][1]:
				if m.emission_enabled:
					out.append(m)
	return out


static var _blaze := 1.0

## The boss roars: all that glows in its arena blazes up and settles back.
static func flare(room: Node3D, seconds: float) -> void:
	if not room.has_meta("arena_seat"):
		return
	_blaze = 2.6
	var tw := room.create_tween()
	tw.tween_method(func(v: float) -> void: _blaze = v, 2.6, 1.0, seconds * 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


static func _breathe(room: Node3D) -> void:
	var mats := _shining()
	if mats.is_empty():
		return
	var k: float = LOOK[now].glow
	var set_glow := func(v: float) -> void:
		for m: StandardMaterial3D in mats:
			m.emission_energy_multiplier = v * k * _blaze
	_blaze = 1.0
	var tw := room.create_tween().set_loops()
	tw.tween_method(set_glow, 0.8, 1.25, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_method(set_glow, 1.25, 0.8, 1.7).set_trans(Tween.TRANS_SINE)


## The carving's material: the picture has no see-through part of its own (half the size to
## download), its round edge is worked out.
const CARVING_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled;
uniform sampler2D pic : source_color, filter_linear_mipmap;
void fragment() {
	ALBEDO = texture(pic, UV).rgb;
	ROUGHNESS = 1.0;
	ALPHA = 1.0 - smoothstep(0.462, 0.492, length(UV - 0.5));
}
"""
static var _carving_shader: Shader

static func _floor_paint(tex: Texture2D) -> ShaderMaterial:
	if _carving_shader == null:
		_carving_shader = Shader.new()
		_carving_shader.code = CARVING_CODE
	var m := ShaderMaterial.new()
	m.shader = _carving_shader
	m.set_shader_parameter("pic", tex)
	m.render_priority = -20
	return m


## The carving in the floor: a picture with a soft edge lying on the place's own floor, under
## the danger marks.
static func _carving(room: Node3D) -> void:
	var path := DIR % [now, "floor", "webp"]
	if not ResourceLoader.exists(path):
		return
	var plane := PlaneMesh.new()
	plane.size = Vector2(FLOOR_W, FLOOR_W)
	var mi := MeshInstance3D.new()
	mi.name = "ArenaFloor"
	mi.mesh = plane
	mi.material_override = _floor_paint(load(path))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, FLOOR_Y, 0)
	mi.set_meta("no_batch", true)
	room.add_child(mi)


## What the place stood against the far wall (children from `first` on) makes room for the
## gate and the corner pieces, with what it blocked. (What hangs from the wall's top stays.)
static func tidy(room: Room, first: int, first_block: int) -> void:
	if not on():
		return
	for i in range(first, room.get_child_count()):
		var n := room.get_child(i) as Node3D
		if n != null and n.position.z < -Room.HALF_L + 0.9 and n.position.y < 1.4:
			n.queue_free()
			n.visible = false
	for i in range(room.obstacles.size() - 1, first_block - 1, -1):
		if room.obstacles[i].pos.z < -Room.HALF_L + 0.9:
			room.obstacles.remove_at(i)


# ---------------------------------------------------------------- the boss has fallen

## The boss's last blast is over: its seat goes down with it and the way out behind it opens.
static func fall(room: Room) -> void:
	if not room.has_meta("arena_seat"):
		return
	await room.get_tree().create_timer(0.85, true, false, true).timeout
	if not is_instance_valid(room) or room.is_queued_for_deletion() or not room.has_meta("arena_seat"):
		return
	sink(room)
	await room.get_tree().create_timer(SINK * 0.6, true, false, true).timeout
	if is_instance_valid(room) and not room.is_queued_for_deletion() and not room.door_open:
		room._raise_door()   # (only to look at: the next floor comes from the victory screen)


## The seat goes down into the floor.
static func sink(room: Room) -> void:
	if not room.has_meta("arena_seat"):
		return
	var seat := room.get_meta("arena_seat") as Node3D
	room.remove_meta("arena_seat")
	room.obstacles = room.obstacles.filter(func(o: Dictionary) -> bool: return not o.has("seat"))
	room.forget_ways()
	if not is_instance_valid(seat):
		return
	var at := seat.position
	Sfx.play("slam", 0.7, 0.6)
	Game.shake(0.35)
	for x: float in [-1.2, 0.0, 1.2]:
		Fx.dust(at + Vector3(x, 0, 1.0), 14)
	var tw := seat.create_tween()
	tw.tween_property(seat, "position:y", -4.2, SINK).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(seat, "rotation:z", 0.05, SINK * 0.3)
	tw.tween_callback(seat.queue_free)


## Medium and Low draw no light of its own at the seat.
static func graphics(room: Room, high: bool) -> void:
	if not room.has_meta("arena_seat"):
		return
	var seat := room.get_meta("arena_seat") as Node3D
	if is_instance_valid(seat) and seat.has_node("Heart"):
		(seat.get_node("Heart") as Node3D).visible = high


## The title's warm-up draws one of each kind of material the arenas use (a painted piece, a
## glowing part, the carving), so the first boss room does not stop to prepare them.
static func warm(holder: Node3D, at: Vector3) -> void:
	if not ResourceLoader.exists(DIR % ["king", "seat", "webp"]):
		return
	var was := now
	now = "king"
	var tex: Texture2D = load(DIR % ["king", "floor", "webp"])
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.2
	var mats: Array = [_paint(tex, false), _paint(tex, true), _floor_paint(tex)]
	for i in mats.size():
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = mats[i]
		mi.position = at + Vector3(0.3 * i, 0.2, 0)
		holder.add_child(mi)
	ArenaZone.warm(holder, at + Vector3(0, 0, 0.6))
	now = was
