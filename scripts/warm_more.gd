class_name WarmMore
## The rest of what a run draws (Dec 23 2026): the looks no skeleton, hero, shot or floor of
## the warm-up (warmup.gd) brings with it: hit flashes, pits and their rims, the light in a
## door, the hero's own marks, a boss's cracks. Each stuttered the first time a fight drew it.
##
## They were found by robots that played every floor, boss, special, race and event and listed
## each kind of material on screen that the warm-up had not shown (tools/warm_check, how to do
## it again after new art). What makes a kind is a shader's code, or a plain material's
## settings; its colours, pictures and numbers don't matter, so a small box in each is enough.

const CryptColumn := preload("res://scripts/crypt_column.gd")

## Plain materials, by the settings that make them a kind of their own.
const PLAIN := [
	{"cull_mode": 1, "vertex_color_use_as_albedo": true, "grow": true, "shading_mode": 0},   # game.gd
	{"cull_mode": 1, "vertex_color_use_as_albedo": true, "shading_mode": 0},   # character_visual.gd
	{"cull_mode": 2, "shading_mode": 1, "emission_enabled": true, "emission_operator": 1, "normal_enabled": true},   # character_visual.gd
	{"cull_mode": 2, "shading_mode": 1, "metallic_texture_channel": 2, "roughness_texture_channel": 1, "normal_enabled": true, "rim_enabled": true},   # character_visual.gd
	{"cull_mode": 2, "shading_mode": 1},   # projectile.gd
	{"cull_mode": 2, "shading_mode": 1, "vertex_color_use_as_albedo": true, "emission_enabled": true, "rim_enabled": true},   # character_visual.gd
	{"cull_mode": 2, "shading_mode": 1, "vertex_color_use_as_albedo": true, "emission_enabled": true},   # 
	{"cull_mode": 2, "vertex_color_use_as_albedo": true, "shading_mode": 0},   # character_visual.gd
	{"shading_mode": 1, "metallic_texture_channel": 2, "roughness_texture_channel": 1, "normal_enabled": true, "rim_enabled": true},   # room.gd
	{"shading_mode": 1, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true, "metallic_texture_channel": 2, "roughness_texture_channel": 1, "emission_enabled": true, "normal_enabled": true, "rim_enabled": true},   # room_batch.gd
	{"shading_mode": 1, "vertex_color_use_as_albedo": true, "vertex_color_is_srgb": true, "metallic_texture_channel": 2, "roughness_texture_channel": 1, "normal_enabled": true, "rim_enabled": true},   # room_batch.gd
	{"shading_mode": 1, "emission_enabled": true, "rim_enabled": true, "many": true},   # kill_chain.gd
	{"transparency": 1, "blend_mode": 1, "billboard_mode": 1, "shading_mode": 0},   # boss_chest.gd
	{"transparency": 1, "blend_mode": 1, "cull_mode": 2, "no_depth_test": true, "shading_mode": 0},   # clockwork_skeleton.gd, geode_guard.gd, hush_keeper.gd, skeleton_archer.gd, skeleton_minion.gd, void_walker.gd
	{"transparency": 1, "blend_mode": 1, "cull_mode": 2, "vertex_color_use_as_albedo": true, "stencil_mode": 3, "stencil_flags": 1, "stencil_compare": 4, "stencil_reference": 2, "shading_mode": 0},   # game.gd
	{"transparency": 1, "cull_mode": 2, "shading_mode": 0},   # room.gd
	{"transparency": 1, "cull_mode": 2, "vertex_color_use_as_albedo": true, "stencil_mode": 3, "stencil_flags": 1, "stencil_compare": 4, "stencil_reference": 2, "shading_mode": 0},   # game.gd
	{"transparency": 1, "depth_draw_mode": 2, "shading_mode": 0},   # hero.gd
	{"transparency": 1, "shading_mode": 0},   # rival_ghost.gd, room.gd
]
const BATCH := 10   # (in PLAIN: a room's merged still pieces)
const LINKS := 11   # (the kill chain's links)


## What every run draws: with the first steps, and in the short warm-up too.
static func soon(holder: Node3D, spots: Array[Vector3]) -> void:
	var hero: Hero = Game.hero
	var mats := _first_marks()
	mats.append(_of(DoorHall, "_glow_shader", DoorHall.GLOW))
	mats.append(_of(CryptColumn, "_stone_shader", CryptColumn.STONE))
	mats.append(_of(Room, "_pit_shader", Room.PIT_CODE))
	mats.append(_of(Room, "_rim_shader", Room.RIM_CODE))
	mats.append(_of(GroundKit, "_decal_sh", GroundKit.DECAL_CODE))
	mats.append(PitDress._float_mat(Color.GRAY, 0.75, 0.0, 0.02, 1.0))
	if hero.hero_id == "barbarian":
		mats.append_array(_whirlwind())
	board(holder, spots, mats)
	_first_fx(holder, spots)


## All of this file that the tutorial draws (Dec 23 2026, "first fight sooner"): a new player's
## launch makes only these, and soon() and plain() come before floor 2 (Warmup.Part).
static func tutorial(holder: Node3D, spots: Array[Vector3]) -> void:
	board(holder, spots, _first_marks())
	board(holder, spots, [_plain(PLAIN[BATCH])])
	board(holder, spots, [_plain(PLAIN[LINKS])], true)
	_first_fx(holder, spots)


## Hit flashes, and the hero's own marks, waiting out of sight: the crowd ring, the dash ring,
## the guard.
static func _first_marks() -> Array:
	var mats: Array = CharacterVisual.flash_kinds()
	for g: GeometryInstance3D in Game.hero.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() and g.material_override != null and not mats.has(g.material_override):
			mats.append(g.material_override)
	return mats


static func _first_fx(holder: Node3D, spots: Array[Vector3]) -> void:
	Fx.hero_mark(Game.hero.hero_id, spots[7] + Vector3.UP, Vector3.FORWARD, Color.GOLD)
	Fx.hit_star(spots[8] + Vector3.UP)
	# And over the screen: the edges' flash, the hero's face, the wipe from room to room.
	var layer := CanvasLayer.new()   # (behind the loading screen)
	layer.layer = -1
	holder.add_child(layer)
	for m: Material in [Game.hud._flash.material, _with(HeroBadge._mask), Game.hud._wipe.material]:
		var c := ColorRect.new()
		c.size = Vector2(32, 32)
		c.position = Vector2(200, 300)
		c.material = m
		layer.add_child(c)


## The Barbarian's Whirlwind: made on whoever stands there (the menu's hero may be another one
## than the next run's) for its materials, and taken off again at once.
static func _whirlwind() -> Array:
	var hero: Hero = Game.hero
	hero._storm_show(true)
	hero._whirl_warn_ring()
	hero._warn_drop()
	for name: String in ["_storm", "_funnel", "_blades", "_axes"]:
		var n: Node = hero.get(name)
		if n != null:
			n.queue_free()
			hero.set(name, null)
	return [Hero._storm_mat, Hero._funnel_mat, Hero._blades_mat, Hero._warn_mat, Hero._swoosh_mat(Color.WHITE)].filter(func(m): return m != null)


## The rest: plain kinds, a place's own pieces, bosses' beams.
static func later(holder: Node3D, spots: Array[Vector3]) -> void:
	var mats: Array = [_with(NearDress._rug_shader()), _with(NearDress._ring_shader()), Hero._arcane_rock(), ShotLook.danger_edge(),
		LowGlow._mat(Color.WHITE), _of(Sporemother, "_fog_sh", Sporemother.FOG_CODE),
		StarEater._sky_mat(), _of(HeroStage, "_flame_shader", HeroStage.FLAME_CODE)]
	for kind: String in ["flame", "star", "ripple", "stream"]:
		mats.append(PieceLife._mat(kind, Color.CYAN))
	if Game.hero.hero_id != "barbarian":
		mats.append_array(_whirlwind())
	board(holder, spots, mats)
	CryptSigil.make(holder).position = spots[9] + Vector3(0, 0.04, 0)
	ShotLook.beam_rim(holder, 0.5, 1.5, spots[11] + Vector3(0, 0.3, 0))
	Fx.floor_cuts(spots[12], Color.CYAN, 1.0)


static func plain(holder: Node3D, spots: Array[Vector3]) -> void:
	var mats: Array = []
	var many: Array = []   # (drawn many at once, by a particle effect or a batch: a program of its own)
	for d: Dictionary in PLAIN:
		(many if d.has("many") else mats).append(_plain(d))
	board(holder, spots, mats)
	board(holder, spots, many, true)


static func _plain(d: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	for k: String in d:
		if k != "many":
			m.set(k, d[k])
	return m


## A small box in each material, in front of the camera, by the hero's lantern.
static func board(holder: Node3D, spots: Array[Vector3], mats: Array, many := false) -> void:
	for i in mats.size():
		var at: Vector3 = spots[i % 25] + Vector3(0.45, 1.0 + 0.3 * (i / 25), 0.3)
		if not many:
			U.box(holder, Vector3.ONE * 0.2, mats[i], at)
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = BoxMesh.new()
		(mm.mesh as BoxMesh).size = Vector3.ONE * 0.2
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mats[i]
		n.position = at
		holder.add_child(n)


## A material with the shader that `script` keeps in its static `name`, made from `code` if it
## has not been needed yet (kept there, so the run finds it ready).
static func _of(script: GDScript, name: String, code: String) -> ShaderMaterial:
	if script.get(name) == null:
		var sh := Shader.new()
		sh.code = code
		script.set(name, sh)
	return _with(script.get(name))


static func _with(sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
