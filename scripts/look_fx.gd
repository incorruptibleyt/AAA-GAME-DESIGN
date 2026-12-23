class_name LookFx
## Version 172, the cosmetics upgrade: the moving parts of a hero's looks.
##  - ring(): the Glow's ring of light on the floor (it was a flat coloured hoop). Every glow
##    has a soft halo and light running round it, and its own shape ("fx" in hero_style.gd):
##    flames, ice crystals, lightning, stars or runes.
##  - shell(): an Aura's column of light rising round the hero (an aura was a thin coloured
##    line and a few sparks).
##  - weapon(): a weapon's material: the Glow's colour running along it, or a finish (gold,
##    frost, ember, void: hero_style.gd "finish").
## Each is one small mesh and one shader, so a look costs a phone one or two draws.

## (Version 176: five more shapes, so glows of one colour family no longer look alike:
## sun rays, a chain of beads, a rippling wave, a turning crescent, and the Crypt King's crown.)
## (Version 244, the Frostfall set: snowflakes turning round the ring, the northern lights
## hanging off it, and a blizzard whirling round it.)
const STYLES := {"flow": 0, "flame": 1, "frost": 2, "storm": 3, "stars": 4, "runes": 5, "rays": 6, "beads": 7, "wave": 8, "eclipse": 9, "crown": 10,
	"snowflake": 11, "aurora": 12, "whirl": 13, "lantern": 14, "fireworks": 15, "dragon": 16}
## Version 397 (visual review of 388, fix 7): the ring itself has a shape of its own, so two
## glows are told apart by their outline, not only their colour ("shape" in hero_style.gd,
## sent with the style as "flame:star5").
const SHAPES := {"": 0, "circle": 0, "hex": 1, "square": 2, "triangle": 3, "star5": 4, "flower": 5, "rhombus": 6,
	"star8": 7, "pinwheel": 8, "broken": 9, "pentagon": 10, "star4": 11, "moons2": 12, "moons3": 13, "trefoil": 14, "cog": 15, "star6": 16, "drop": 17, "ripple": 18, "crystal": 19, "eye": 20, "clover": 21, "cross": 22,
	"spikes": 23, "scallop": 24, "sun": 25, "rays": 26}
const FINISHES := {"": 0, "gold": 1, "frost": 2, "ember": 3, "void": 4, "crypt": 5}
## The sparks a finished weapon throws when it fires (hero.gd).
const FINISH_SPARK := {"gold": Color(1.0, 0.84, 0.4), "frost": Color(0.65, 0.92, 1.0), "ember": Color(1.0, 0.48, 0.12), "void": Color(0.72, 0.48, 1.0), "crypt": Color(0.3, 1.0, 0.8)}

static var _ring_shader: Shader
static var _shell_shader: Shader
static var _weapon_shader: Shader
static var _wave_shader: Shader
static var _orb_shader: Shader
static var _orb_mesh: SphereMesh
static var _burst_shader: Shader
static var _mark_shader: Shader
## Each aura's own mark on the floor (version 179), by its name: [shape, how many].
## Shapes: 0 polygon, 1 star, 2 spiral, 3 rays, 4 crescents, 5 dots, 6 zigzag ring,
## 7 a six-armed snowflake, 8 a compass star (version 244, the Frostfall auras).
const MARKS := {
	"Nightshade": [0, 3], "Venom": [2, 3], "Shadow King": [1, 5], "Duskblade": [3, 4], "Nightlord": [4, 3],
	"Sunguard": [3, 8], "Polestar": [0, 6], "Paladin": [0, 4], "Dawnshield": [1, 4], "Lionheart": [6, 12],
	"Wildfire": [6, 7], "Warhorn": [0, 3], "Warlord": [5, 5], "Galeforce": [2, 2], "Worldbreaker": [3, 6],
	"Starfire": [1, 6], "Arcane Frost": [1, 8], "Archmage": [0, 5], "Voidweave": [2, 4], "Starsage": [5, 8],
	"Hourglass": [3, 3], "Grimoire": [0, 8], "Stormcaller": [6, 5], "Phantom": [4, 4], "Laurel": [3, 12],
	"Lucky Clover": [5, 6], "Bubbles": [5, 3], "Fireflies": [5, 4], "Blood Moon": [4, 1], "Coldfire Lanterns": [2, 1],
	"Golden Souls": [6, 9], "Comet": [2, 5], "Crowned Comet": [1, 3],
	"Snow Globe": [7, 6], "Polar Night": [8, 4], "Bone Chain": [5, 14],
}
static var _weapon_mats := {}
## Dec 13 aura fix 3 (8 critics: "an animated floor emblem unique to each aura, 2-2.5x the
## hero's width, the one floor thing the fight camera sees"): in a run each aura stamps its own
## picture (its charm's) or symbol round a turning band just outside the glow ring. Symbols for
## auras with no picture: [symbol, how many]. 0 hexagon, 1 star, 2 spiral, 3 dagger, 4 crescent
## moon, 5 bubbles, 6 bolt, 7 snowflake, 8 compass star, 9 ringed planet, 10 cell bars,
## 11 snow globe, 12 skull, 13 soul flame, 14 cloud, 15 paw, 16 crown, 17 bone.
const EMBLEMS := {
	"Nightlord": [3, 6], "Lionheart": [15, 6], "Worldbreaker": [6, 6], "Starsage": [9, 5], "Gaoler": [10, 5],
	"Blood Moon": [4, 5], "Snow Globe": [11, 5], "Polar Night": [8, 5], "Bubbles": [5, 6],
	"Phantom": [2, 5], "Golden Souls": [13, 6], "Coldfire Lanterns": [2, 5], "Stormcaller": [14, 5],
	"Crypt King": [16, 6], "Bone Chain": [17, 6], "Comet": [2, 6], "Crowned Comet": [1, 5],   # (Dec 14 fix 5: the comets have no picture now, their pieces)
}
const EMBLEM_R := 1.3   # (the plane's half size, m; its band from 0.91 to 1.28 m, the glow ring is at 0.82)
static var _emblem_shader: Shader
static var _shell_mesh: CylinderMesh


## A glow's ring on the floor: `col` (and `col2`, which the light running round it turns
## to), drawn `radius` metres wide with the ring itself at `at` (0-1 of that).
static func ring(col: Color, col2: Variant, style: String, radius := 1.15, at := 0.48, power := 1.0, tier := 0) -> MeshInstance3D:
	if _ring_shader == null:
		_ring_shader = Shader.new()
		_ring_shader.code = RING
	var m := ShaderMaterial.new()
	m.shader = _ring_shader
	set_ring(m, col, col2, style, tier)
	m.set_shader_parameter("r0", at)
	m.set_shader_parameter("power", power)
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## `tier` (version 176): 0 a plain glow, 1 a second ring inside (Feat, Bone Drop and Bazaar
## glows), 2 also four arcs of light turning round the outside (the Legend road, Race, event
## and Crypt King glows): the rarer the glow, the more there is to its ring.
static func set_ring(m: ShaderMaterial, col: Color, col2: Variant, style: String, tier := 0) -> void:
	var c2: Color = col2 if col2 is Color else col.lightened(0.45)
	var parts := style.split(":")
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("col2", c2)
	m.set_shader_parameter("style", int(STYLES.get(parts[0], 0)))
	m.set_shader_parameter("shape", int(SHAPES.get(parts[1] if parts.size() > 1 else "", 0)))
	m.set_shader_parameter("tier", tier)
	m.set_shader_parameter("two", 1.0 if col2 is Color else 0.0)


## An aura's column of light: `kind` 0 = flames of light rising, 1 = bands winding up.
static func shell(ink: Color, ink2: Color, power := 1.0, kind := 0, radius := 0.82, height := 2.5) -> MeshInstance3D:
	if _shell_shader == null:
		_shell_shader = Shader.new()
		_shell_shader.code = SHELL
		_shell_mesh = CylinderMesh.new()
		_shell_mesh.top_radius = 0.72
		_shell_mesh.bottom_radius = 1.0
		_shell_mesh.height = 1.0
		_shell_mesh.radial_segments = 20
		_shell_mesh.rings = 1
		_shell_mesh.cap_top = false
		_shell_mesh.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = _shell_shader
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("ink2", ink2)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("kind", kind)
	var mi := MeshInstance3D.new()
	mi.mesh = _shell_mesh
	mi.material_override = m
	mi.scale = Vector3(radius, height, radius)
	mi.position = Vector3(0, height * 0.5 + 0.03, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## An aura's waves of light running out across the floor from the hero's feet (version 173:
## from far above, the floor is where an aura is seen). `rings` 1 or 2 at a time, out to
## `reach` (0-1 of `radius`).
static func wave(ink: Color, ink2: Color, power := 1.0, rings := 1, radius := 1.9, reach := 0.95) -> MeshInstance3D:
	if _wave_shader == null:
		_wave_shader = Shader.new()
		_wave_shader.code = WAVE
	var m := ShaderMaterial.new()
	m.shader = _wave_shader
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("ink2", ink2)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("rings", rings)
	# (Version 175: the square is only as big as the waves reach. It was drawn to the full
	# radius, shading empty floor.)
	m.set_shader_parameter("reach", 0.96)
	var q := PlaneMesh.new()
	q.size = Vector2(radius * reach / 0.96 * 2.0, radius * reach / 0.96 * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## An aura's own mark on the floor round the hero (version 179): a thin turning shape of
## light, a different one for every aura (MARKS). From the camera above every aura used to
## be the same ring and haze in another colour. `grand` adds a second, smaller one inside
## turning the other way.
static func mark(aura: Dictionary, power := 1.0, radius := 1.3, grand := false) -> MeshInstance3D:
	if _mark_shader == null:
		_mark_shader = Shader.new()
		_mark_shader.code = MARK
	var name := str(aura.get("name", ""))
	var shape: Array = MARKS.get(name, [name.hash() % 7, 3 + (name.hash() / 7) % 6])
	var m := ShaderMaterial.new()
	m.shader = _mark_shader
	m.set_shader_parameter("ink", aura.get("ink", Color.WHITE))
	m.set_shader_parameter("ink2", aura.get("ink2", aura.get("spark", aura.get("ink", Color.WHITE))))
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("kind", int(shape[0]))
	m.set_shader_parameter("n", float(shape[1]))
	m.set_shader_parameter("grand", 1.0 if grand else 0.0)
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## An aura's floor emblem in a run (Dec 13 aura fix 3, see EMBLEMS): its pictures or symbols
## stood up for the camera above, between two thin turning rings, with a dark edge so it reads
## on a pale floor or a dark one. Never filled, never growing (a growing ring is an enemy's
## warning), slow. The grander the aura (grade), the more there is to it.
static func emblem(aura: Dictionary, g := 1) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(EMBLEM_R * 2.0, EMBLEM_R * 2.0)
	var mi := MeshInstance3D.new()
	mi.name = "AuraEmblem"
	mi.mesh = q
	mi.material_override = _emblem_mat(aura, g)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _emblem_mat(aura: Dictionary, g := 1) -> ShaderMaterial:
	if _emblem_shader == null:
		_emblem_shader = Shader.new()
		_emblem_shader.code = EMBLEM
	var name := str(aura.get("name", ""))
	var m := ShaderMaterial.new()
	m.shader = _emblem_shader
	var ink: Color = aura.get("ink", Color.WHITE)
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("ink2", aura.get("ink2", aura.get("spark", ink)))
	var spec := AuraThings.spec(aura)
	# (re-score 2 repair: "emblem_sym" stamps the symbol and not the picture: the Blood Moon's
	# red moon discs round the floor "read as enemy danger circles")
	var tex := AuraThings.pic(spec) if not spec.is_empty() and not aura.get("emblem_sym", false) else null
	var sym: Array = EMBLEMS.get(name, [int(MARKS.get(name, [0, 6])[0]), 6])
	m.set_shader_parameter("has_pic", 1.0 if tex != null else 0.0)
	if tex != null:
		m.set_shader_parameter("pic", tex)
	m.set_shader_parameter("kind", int(sym[0]))
	m.set_shader_parameter("n", float(clampi(int(spec.get("n", sym[1])) if tex != null else int(sym[1]), 5, 7)))
	m.set_shader_parameter("grade", float(g))
	m.set_shader_parameter("power", 0.78 + 0.05 * g)
	m.set_shader_parameter("half_size", EMBLEM_R)
	m.set_shader_parameter("squash", 1.0 / sin(deg_to_rad(52.0)))   # (Game.CAMERA_PITCH: the floor is seen squashed)
	m.set_shader_parameter("spin", 0.22 * (1.0 if name.hash() % 2 == 0 else -1.0))
	return m


## Dec 13 aura fix 4 (the prize ladder: "20 adds a dash trail of its own and a burst on kills
## or specials"): the top auras' own prints. trail_print(): one of its pictures or symbols
## pressed into the floor where the hero dashed (Lionheart leaves paw prints, Worldbreaker
## bolts, the Crypt King crowns), fading. throw_prints(): its pictures thrown out round the hero at
## chest height, growing and fading (in the air, not a ring on the floor: a growing ring on
## the floor is an enemy's warning).
static var _print_mats := {}
static var _print_mesh: PlaneMesh
static var _burst_mesh: QuadMesh
const PRINT_SIZE := 0.62
const PRINT_LIFE := 1.1

static func _print_mat(aura: Dictionary, mode: int) -> ShaderMaterial:
	var key := "%s|%d" % [str(aura.get("name", "")), mode]
	if not _print_mats.has(key):
		var m := _emblem_mat(aura, 4)
		m.set_shader_parameter("mode", mode)
		m.set_shader_parameter("power", 0.95)
		_print_mats[key] = m
	return _print_mats[key]


## Dec 14 aura fix 6: an aura's solid parts count as the hero's own body in the stencil (3,
## as the Emperor's parts do, legend_emperor.gd), so the see-through hero (CharacterVisual.
## _with_xray), live whenever something may stand in front, never paints the hero over their
## own crown, wreath or wings: near a wall or in a crowd the Laurel's wreath and the Shadow
## King's crown were painted out. Solid, plainly mixed StandardMaterial3Ds only.
static func mark_as_hero(n: Node) -> void:
	if n is GeometryInstance3D:
		var m: Material = (n as GeometryInstance3D).material_override
		while m is StandardMaterial3D:
			var s := m as StandardMaterial3D
			if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
				break
			s.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
			s.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
			s.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
			s.stencil_reference = 3
			m = s.next_pass
	for c in n.get_children():
		mark_as_hero(c)


static func trail_print(aura: Dictionary, at: Vector3, turn := 0.0) -> void:
	var world := Game.world
	if world == null:
		return
	if _print_mesh == null:
		_print_mesh = PlaneMesh.new()
		_print_mesh.size = Vector2(PRINT_SIZE, PRINT_SIZE / sin(deg_to_rad(52.0)))   # (stood up for the camera, as the emblem's stamps)
	var mi := MeshInstance3D.new()
	mi.mesh = _print_mesh
	var m := _print_mat(aura, 1).duplicate() as ShaderMaterial
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = Vector3(at.x, 0.04, at.z)
	mi.rotation.y = turn * 0.25   # (a little of the dash's own way: prints in a line, still upright)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, PRINT_LIFE).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


## Dec 14 re-score fix 4 (Venom, the critics: "drip into hissing puddles where he dashes";
## Wildfire: "short-lived scorch marks where he dashes", not fire standing on the floor): small
## marks left on the floor along a dash, gone in under a second. `kind` puddle or scorch.
static var _mark_mats := {}
static var _mark_mesh: PlaneMesh
static func dash_mark(kind: String, col: Color, at: Vector3) -> void:
	var world := Game.world
	if world == null:
		return
	var key := "%s|%s" % [kind, col.to_html()]
	if not _mark_mats.has(key):
		var g := Gradient.new()
		if kind == "scorch":
			g.offsets = PackedFloat32Array([0.0, 0.5, 0.78, 1.0])
			g.colors = PackedColorArray([Color(0.05, 0.03, 0.02, 0.8), Color(0.09, 0.04, 0.02, 0.7), Color(col, 0.75), Color(col, 0.0)])
		elif kind == "frost":   # (Dec 14 fix 5: Arcane Frost's frozen patches, pale ice with a deep blue rim)
			g.offsets = PackedFloat32Array([0.0, 0.45, 0.72, 0.86, 1.0])
			g.colors = PackedColorArray([Color(0.9, 0.97, 1.0, 0.7), Color(0.78, 0.92, 1.0, 0.6), Color(col.lerp(Color.WHITE, 0.3), 0.75), Color(col.darkened(0.35), 0.8), Color(col, 0.0)])
		else:
			g.offsets = PackedFloat32Array([0.0, 0.6, 0.82, 1.0])
			g.colors = PackedColorArray([Color(col.darkened(0.45), 0.55), Color(col.darkened(0.2), 0.5), Color(col.lerp(Color.WHITE, 0.45), 0.85), Color(col, 0.0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = t
		m.render_priority = -1
		_mark_mats[key] = m
	if _mark_mesh == null:
		_mark_mesh = PlaneMesh.new()
		_mark_mesh.size = Vector2(0.5, 0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = _mark_mesh
	var mat := (_mark_mats[key] as StandardMaterial3D).duplicate() as StandardMaterial3D
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = Vector3(at.x + randf_range(-0.12, 0.12), 0.035, at.z + randf_range(-0.12, 0.12))
	mi.rotation.y = randf() * TAU
	var k := randf_range(0.75, 1.2)
	mi.scale = Vector3(k, 1.0, k * randf_range(0.7, 1.0))
	var tw := mi.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


## Dec 14 re-score fix 4 (Warhorn, the critics: "nothing is ever blown"; "a horn blasts a
## sound-wave ring"): on the special two gold rings of sound roll out from the hero at chest
## height and fade. (At the chest, not on the floor: a ring growing on the floor is an enemy's
## attack warning, version 197.)
static func horn_blast(at: Vector3, col: Color) -> void:
	var world := Game.world
	if world == null:
		return
	for j in 2:
		var mi := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.92
		tor.outer_radius = 1.0
		tor.rings = 48
		tor.ring_segments = 6
		mi.mesh = tor
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(col.lerp(Color.WHITE, 0.25), 0.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		mi.global_position = at + Vector3(0, 1.15 + 0.12 * j, 0)
		mi.scale = Vector3(0.45, 0.4, 0.45)
		var tw := mi.create_tween()
		tw.tween_interval(0.14 * j)
		tw.tween_callback(func() -> void: m.albedo_color.a = 0.95)
		tw.tween_property(mi, "scale", Vector3(2.7, 0.7, 2.7), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.55).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)


static func throw_prints(aura: Dictionary, at: Vector3, n := 6, big := false) -> void:
	var world := Game.world
	if world == null:
		return
	if _burst_mesh == null:
		_burst_mesh = QuadMesh.new()
		_burst_mesh.size = Vector2.ONE
	var m0 := _print_mat(aura, 2)
	var spin := randf() * TAU
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _burst_mesh
		var m := m0.duplicate() as ShaderMaterial
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		var d := Vector3.FORWARD.rotated(Vector3.UP, spin + TAU * i / n)
		var from := at + Vector3(0, 1.1, 0) + d * 0.5
		mi.global_position = from
		mi.scale = Vector3.ONE * 0.3
		var reach := 2.3 if big else 1.7
		var life := 0.7 if big else 0.55
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "global_position", from + d * reach + Vector3(0, 0.5, 0), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mi, "scale", Vector3.ONE * (0.8 if big else 0.62), life).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, life).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)


## Dec 13 aura fix 4: the Crypt King's bone crown, floating over the hero's head, turning
## slowly (the review: "the $4.99 Crypt King is a cream outline with two sparkles"; "Crypt King
## has no crown"). A gold band, five bone spikes, green soulfire gems between them.
class BoneCrown extends Node3D:
	var _t := 0.0
	var _y := 0.0
	func _process(delta: float) -> void:
		_t += delta
		rotation.y = _t * 0.6
		position.y = _y + 0.05 * sin(_t * 1.8)


static func bone_crown(gold: Color, y := 2.15, size := 1.0) -> Node3D:
	var root := BoneCrown.new()
	root.name = "BoneCrown"
	root._y = y
	root.position.y = y
	root.scale = Vector3.ONE * size
	var gm := StandardMaterial3D.new()
	gm.albedo_color = gold
	gm.metallic = 0.85
	gm.roughness = 0.3
	gm.emission_enabled = true
	gm.emission = gold
	gm.emission_energy_multiplier = 0.45
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.95, 0.92, 0.82)
	bm.roughness = 0.6
	bm.emission_enabled = true
	bm.emission = Color(0.95, 0.92, 0.82)
	bm.emission_energy_multiplier = 0.35
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(0.45, 1.0, 0.55)
	var band := CylinderMesh.new()
	band.top_radius = 0.34
	band.bottom_radius = 0.3
	band.height = 0.14
	band.cap_top = false
	band.cap_bottom = false
	band.radial_segments = 24
	var b := MeshInstance3D.new()
	b.mesh = band
	b.material_override = gm
	root.add_child(b)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.03
	spike.bottom_radius = 0.065
	spike.height = 0.3
	spike.radial_segments = 8
	var tip := SphereMesh.new()
	tip.radius = 0.06
	tip.height = 0.12
	tip.radial_segments = 8
	tip.rings = 4
	var gem := SphereMesh.new()
	gem.radius = 0.055
	gem.height = 0.11
	gem.radial_segments = 8
	gem.rings = 4
	for i in 5:
		var a := TAU * i / 5.0
		var sp := MeshInstance3D.new()
		sp.mesh = spike
		sp.material_override = bm
		sp.position = Vector3(cos(a) * 0.33, 0.2, sin(a) * 0.33)
		sp.rotation = Vector3(sin(a) * 0.18, 0.0, -cos(a) * 0.18)   # (leaning out a little)
		root.add_child(sp)
		var tp := MeshInstance3D.new()
		tp.mesh = tip
		tp.material_override = bm
		tp.position = Vector3(cos(a) * 0.37, 0.36, sin(a) * 0.37)
		root.add_child(tp)
		var a2 := a + TAU / 10.0
		var gm2 := MeshInstance3D.new()
		gm2.mesh = gem
		gm2.material_override = fm
		gm2.position = Vector3(cos(a2) * 0.335, 0.0, sin(a2) * 0.335)
		root.add_child(gm2)
	for c in root.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## How grand an aura is, 1 to 4 (version 174): what it adds to the column of light.
##  1 = the column (Mastery 8 and 9, Bone Drops)       2 = + waves on the floor (Mastery 10, Feats)
##  3 = + two lights circling the hero (Mastery 15, Bazaar, Race)
##  4 = + a third light and a turning sunburst on the floor (Mastery 20, events, the Crypt King)
static func grade(aura: Dictionary) -> int:
	if aura.get("shine", false) or aura.get("sigil", false):
		return 4
	if aura.has("level"):
		var lv := int(aura.level)
		return 4 if lv >= 20 else (3 if lv >= 15 else (2 if lv >= 10 else 1))
	if aura.has("bazaar") or aura.has("race"):
		return 3
	return 2 if aura.has("feat") else 1


## Everything an aura adds round the hero, by its grade(): for a run (seen from far above,
## kept low and thin so shots stay clear) or `stage` (the Style pedestal, seen from the side).
static func aura_fx(aura: Dictionary, stage := false) -> Node3D:
	var root := Node3D.new()
	var ink: Color = aura.get("ink", Color.WHITE)
	var ink2: Color = aura.get("ink2", aura.get("spark", ink))
	root.set_meta("aura_ink", ink)   # (re-score 3 fix 2: what AuraThings.react_in answers a kill and a dash with)
	root.set_meta("aura_ink2", aura.get("spark", ink2))   # (its spark: the Shadow King's second ink is near black)
	root.set_meta("aura_top", grade(aura) >= 4)
	root.set_meta("aura_grade", grade(aura))   # (re-score 6: the tier pass, AuraThings.GRADE_*)
	root.set_meta("kill_pic", AuraThings.kill_pic(aura))   # (re-score 5: what it bursts on the foe a kill fells)
	var g := grade(aura)
	var sh := shell_for(aura)
	var k := (0.7 + 0.1 * g) * float(aura.get("soft", 1.0))
	# (Version 179: in a run the column, waves and circling lights are fainter and the floor
	# sunburst is gone. They read as the same haze for every aura and fogged the floor,
	# where the enemies' warnings are. The aura's own mark() is what tells it apart.)
	var souls := str(aura.get("motif", "")) in ["souls", "skulls"]
	# (Dec 14, Jesse on Frostfall's Snow Globe: "it's the current event and should be pretty well
	# made". The critics: the glow fogged the hero pale, the gold lights and floor stamps were
	# clutter. The globe is one clean object: glass, its base and the snow inside, SnowGlobe.)
	var snow_globe := str(aura.get("motif", "")) == "globe"
	if snow_globe or aura.get("no_shell", false):
		pass   # (re-score 4: Worldbreaker's shell was "a cyan veil over the body")
	elif stage:
		# (v477, review of 469 fix 9: a souls aura's column is faint; the souls themselves rise
		# round the hero instead. The full column washed the hero gold: "hero painted gold".)
		# (v503, review of 499 fix 4: none at all for souls; even at 0.16 it fogged the hero gold)
		# (v713, review of 708 fix 1: "auras as real objects, not colour washes": with its
		# things round the hero (AuraThings) the column is only a breath of its colour)
		if not souls:
			root.add_child(shell(ink, ink2, 0.46 * k * (0.3 if AuraThings.has_things(aura) or aura.has("piece") else 1.0), int(sh[1]), 0.9, 2.3 + 0.15 * g))   # (Dec 14 fix 5: a piece, as things)
	else:
		root.add_child(shell(ink, ink2, 0.09 * k, int(sh[1]), 0.95, 1.9))   # (v197: 0.15; the shared egg-shaped shell was the loudest part of every aura)
	if not aura.get("sigil", false) and stage:
		var mk := mark(aura, 0.75 + 0.05 * g, 1.0, g >= 3)
		mk.position = Vector3(0, 0.034, 0)
		root.add_child(mk)
	elif not stage and g >= 3 and not aura.get("alone", false) and not str(aura.get("motif", "")) in ["bonechain", "globe", "gaol"] and not aura.get("sigil", false):
		# (re-score 2 fix 4: none for the Gaoler, "barcodes and confetti on the floor where the
		# danger telegraphs land", or the Crypt King, "a field of forks": their pieces, the
		# iron key ring and the crown and cape, are enough; their prints still mark a dash)
		# (Version 182 made the run's mark small and faint, inside the glow ring: its rings round
		# the feet looked like an enemy's warning, and so nobody saw it. Dec 13 aura fix 3: the
		# aura's own emblem() outside the glow ring instead. Bone Chain's ring of chain is its own.
		# Fix 4, the prize ladder: Mastery 8 to 10, Feats and Bone Drops are their shapes; the
		# emblem comes with Mastery 15, the Bazaar and the Race, and the top prizes. The Crypt
		# King's is a ring of crowns round its sigil: a throne's mark.)
		var em := emblem(aura, g)
		em.position = Vector3(0, 0.036, 0)
		root.add_child(em)
	# (Version 197: no spreading wave in a run. A ring growing on the floor round the hero is
	# what an enemy's attack warning looks like.)
	if g >= 2 and stage and not snow_globe:
		var w := wave(ink, ink2, (0.6 + 0.1 * g) * (1.0 if stage else 0.35), 2 if g >= 4 else 1, 1.5 if stage else 1.0, 0.6 if stage else 0.9)
		w.position = Vector3(0, 0.03, 0)
		root.add_child(w)
	if g >= 3 and not snow_globe and not aura.get("alone", false):   # ("alone": Lantern Night's dragons need no lights beside them)
		var n := 3 if g >= 4 else 2
		for i in n:
			root.add_child(orb(ink2 if i % 2 == 0 else ink, 0.82 if stage else 0.95, 0.55 if stage else 1.25, TAU * i / n, 2.1, 0.15 if stage else 0.19))
	if g >= 4 and stage and not aura.get("sigil", false) and not snow_globe:
		var b := burst(ink, ink2, 0.5, 1.45, 0.62)
		b.position = Vector3(0, 0.028, 0)
		root.add_child(b)
	# (Dec 14 re-score, fix 1: each top prize wears one solid piece of its own, PrizePiece; the
	# Crypt King's bone crown of Dec 13 fix 4 read as white pegs and is a gold crown now)
	var piece := PrizePiece.make(aura, stage)
	if piece != null:
		piece.set_meta("punch", true)   # (re-score 3 fix 2: it jumps on a kill, AuraThings._pop_in)
		root.add_child(piece)
	if snow_globe:
		root.add_child(globe(ink2, stage))   # (Dec 13 aura fix 2: in a run too)
	if str(aura.get("motif", "")) == "souls":
		root.add_child(soul_rise(ink, ink2, stage))   # (Dec 13 aura fix 2: in a run too)
	if str(aura.get("motif", "")) == "wisp":
		root.add_child(wisp_ring(ink, ink2, stage))
	if str(aura.get("motif", "")) == "skulls":
		root.add_child(skull_halo(ink, ink2, stage))
	if str(aura.get("motif", "")) == "moonlight":
		root.add_child(moonbeam(ink2, stage))   # (re-score 2 fix 5: the Silver Moon's own idea)
	return root


## Re-score 2 fix 5 (all 8 critics: "Silver Moon is Blood Moon recoloured: moon, bats, ring";
## "a moonbeam spotlight from above that follows the hero"): a cone of moonlight falling on the
## hero, bright only along its sides (the middle is clear, so the hero is never washed silver),
## motes of light sliding down it, and nothing at its foot (a ring on the floor is a warning).
const MOONBEAM_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float power = 0.5;
uniform float h = 2.8;
varying float hy;
varying float ang;
void vertex() {
	hy = VERTEX.y / h + 0.5;
	ang = atan(VERTEX.z, VERTEX.x);
}
void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float fade = smoothstep(0.08, 0.4, hy) * (1.0 - smoothstep(0.72, 1.0, hy));
	float streak = smoothstep(0.55, 1.0, sin(ang * 9.0 + 1.3) * 0.5 + 0.5);
	float motes = streak * smoothstep(0.8, 1.0, fract(hy * 2.5 + TIME * 0.3 + ang * 0.7));
	vec3 c = col.rgb * (0.08 + 0.8 * edge + 0.9 * motes) * fade * power;
	float a = max(max(c.r, c.g), c.b);
	ALBEDO = c / max(a, 0.001);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
static var _moonbeam_shader: Shader
static func moonbeam(col: Color, stage := true) -> Node3D:
	if _moonbeam_shader == null:
		_moonbeam_shader = Shader.new()
		_moonbeam_shader.code = MOONBEAM_CODE
	var m := ShaderMaterial.new()
	m.shader = _moonbeam_shader
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("power", 0.32 if stage else 0.4)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.32
	cone.bottom_radius = 0.95 if stage else 1.05
	cone.height = 2.8
	cone.radial_segments = 28
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.name = "Moonbeam"
	mi.mesh = cone
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 1.4
	if not stage:
		mi.rotation.x = deg_to_rad(-14.0)   # (from the moon, up behind the hero on the screen)
		mi.position.z = -0.3
	return mi


## Re-score 2 fix 5 (7 of 8 critics: "Phantom's phantoms are blue blobs, Bubbles again";
## "leave a see-through ghost copy of the hero on each dash: that's the phantom"): two
## after-images of the hero, frozen in the pose they were in, pale and lit at the edges, fading
## where the dash began. Called on a dash by AuraThings.react_in for a souls aura.
const ECHO_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(0.6, 0.92, 1.0, 1.0);
uniform float fade = 1.0;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	vec3 c = mix(col.rgb, vec3(1.0), f * 0.6) * (0.32 + 1.1 * f) * fade;
	float a = max(max(c.r, c.g), c.b);
	ALBEDO = c / max(a, 0.001);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
static var _echo_shader: Shader
static func phantom_echo(cv: CharacterVisual, col := Color(0.6, 0.92, 1.0)) -> void:
	_echo_once(cv, col, 0.8)
	var world := Game.world
	if world == null:
		return
	var tw := world.create_tween()   # (two more along the dash: a string of ghosts behind the hero)
	tw.tween_interval(0.07)
	tw.tween_callback(func() -> void: _echo_once(cv, col, 0.72))
	tw.tween_interval(0.07)
	tw.tween_callback(func() -> void: _echo_once(cv, col, 0.64))


static func _echo_once(cv: CharacterVisual, col: Color, life: float, parent: Node = null, drift := Vector3.ZERO) -> void:
	var world: Node = parent if parent != null else Game.world
	if world == null or cv == null or not is_instance_valid(cv) or not cv.is_inside_tree():
		return
	if _echo_shader == null:
		_echo_shader = Shader.new()
		_echo_shader.code = ECHO_CODE
	var m := ShaderMaterial.new()
	m.shader = _echo_shader
	m.set_shader_parameter("col", col)
	var root := Node3D.new()
	root.name = "PhantomEcho"
	world.add_child(root)
	var n := 0
	for g in cv._meshes:
		var mi := g as MeshInstance3D
		if mi == null or not is_instance_valid(mi) or mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		if mi.skin != null:
			mesh = mi.bake_mesh_from_current_skeleton_pose()
		elif _on_bone(mi, cv):
			mesh = mi.mesh   # (what the hero holds: the weapon in the hand)
		if mesh == null:
			continue
		var e := MeshInstance3D.new()
		e.mesh = mesh
		e.material_override = m
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(e)
		e.global_transform = mi.global_transform
		n += 1
		if n >= 10:
			break
	var tw := root.create_tween()
	if drift != Vector3.ZERO:   # (on the stand: the ghost steps out of the hero, to one side and back)
		tw.set_parallel(true)
		tw.tween_property(root, "global_position", root.global_position + drift, life).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, life).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)


static func _on_bone(n: Node, top: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != top:
		if p is BoneAttachment3D:
			return true
		p = p.get_parent()
	return false


## Version 477 (review of 469, fix 9): a souls aura on the pedestal and on its card: ghostly
## souls (a round head, two dark eyes, a tail that thins and curls away below) rising round
## the hero at different heights, the higher the fainter, each bobbing on its own.
## Version 503 (review of 499, fix 4): the souls turn to face the camera (seen from behind
## or the side they were tan bubbles with no face), are pale ghosts with only an edge of the
## aura's colour, and float out to the hero's sides at chest and shoulder height, never
## behind or above the head.
class SoulRise extends Node3D:
	var auto := false   # (re-score 2 fix 5, on the stand: no dashes there, so a ghost of the hero steps out every few seconds)
	var col := Color(0.6, 0.92, 1.0)
	var _next := 0.9
	var _side := 1.0

	func _process(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		if auto:
			_next -= delta
			if _next <= 0.0:
				_next = 2.6
				_step_out(cam)
		for c in get_children():
			var n := c as Node3D
			var to := cam.global_position - n.global_position
			to.y = 0.0
			if to.length() > 0.01:
				n.global_basis = Basis(Vector3.UP, atan2(to.x, to.z)) * Basis(Vector3.BACK, n.get_meta("lean", 0.0)) * Basis.from_scale(Vector3.ONE * float(n.get_meta("size", 0.95)))

	func _step_out(cam: Camera3D) -> void:
		var p := get_parent()
		for i in 4:
			if p == null or p is CharacterVisual:
				break
			p = p.get_parent()
		var cv := p as CharacterVisual
		if cv == null or not cv.is_visible_in_tree() or cv.get_parent() == null:
			return
		var right := cam.global_basis.x
		right.y = 0.0
		var away := -cam.global_basis.z
		away.y = 0.0
		_side = -_side
		LookFx._echo_once(cv, col, 1.15, cv.get_parent(), right.normalized() * 0.55 * _side + away.normalized() * 0.35)


static func soul_rise(ink: Color, ink2: Color, stage := true) -> Node3D:
	var root := SoulRise.new()
	root.name = "SoulRise"
	# [angle round the hero (0 = the hero's right as seen), out, height, fade]
	var spots := [[0.25, 1.25, 0.55, 1.0], [2.9, 1.25, 0.75, 1.0], [0.75, 1.15, 1.45, 0.95], [2.45, 1.2, 1.6, 0.95]]
	if stage:   # (re-score 2 fix 5: four ghosts, not six, and the hero's own ghost stepping out of them)
		root.auto = true
		root.col = ink2.lerp(Color(0.6, 0.92, 1.0), 0.5)
	if not stage:
		# (Dec 13 aura fix 2: in a run four bigger ghosts, out at the hero's sides, clear of the body)
		# (Dec 14 fix 4, eight critics: "white skull blobs at the hips, the same as the skull piles
		# and the skeletons": three bigger see-through wisps trailing behind the hero, at the shoulders and over the head)
		# (re-score 2 fix 5: "blue blobs, Bubbles again": two, smaller; the ghosts of the hero
		# left on each dash, phantom_echo, are the Phantom now)
		spots = [[-2.4, 1.0, 1.25, 1.0], [-0.75, 1.0, 1.35, 1.0]]
	for i in spots.size():
		var sp: Array = spots[i]
		var a: float = sp[0]
		var r: float = sp[1]
		var soul := _soul(ink2 if i % 2 == 0 else ink, float(sp[3]))
		soul.position = Vector3(cos(a) * r, float(sp[2]), sin(a) * r * (0.5 if stage else 1.0))
		soul.set_meta("lean", 0.25 * sin(a * 3.0))
		soul.set_meta("size", (0.95 if i < 2 else 0.8) * (1.0 if stage else 1.05))
		root.add_child(soul)
		var tw := soul.create_tween().set_loops()
		tw.tween_property(soul, "position:y", float(sp[2]) + 0.18, 1.1 + 0.2 * i).set_trans(Tween.TRANS_SINE)
		tw.tween_property(soul, "position:y", float(sp[2]), 1.1 + 0.2 * i).set_trans(Tween.TRANS_SINE)
	return root


static var _soul_mats := {}

static func _soul(col: Color, fade: float) -> Node3D:
	var key := "%s_%.2f" % [col.to_html(), fade]
	if not _soul_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(col.lerp(Color.WHITE, 0.1), 0.7 * fade)   # (Dec 14 fix 4: see-through cyan; opaque white read as skulls)
		var edge := StandardMaterial3D.new()
		edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		edge.albedo_color = Color(col.darkened(0.35), 0.65 * fade)
		edge.cull_mode = BaseMaterial3D.CULL_FRONT   # (a darker shell behind: an outline)
		var eye := StandardMaterial3D.new()
		eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye.albedo_color = Color(0.1, 0.05, 0.03)
		var heart := StandardMaterial3D.new()   # (a brighter heart, so the wisp glows from inside)
		heart.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		heart.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		heart.albedo_color = Color(col.lerp(Color.WHITE, 0.6), 0.95 * fade)
		_soul_mats[key] = [m, eye, edge, heart]
	var mats: Array = _soul_mats[key]
	var n := Node3D.new()
	# A ghost: a round-topped head that runs down into a tail, thinning and curling to one side.
	var head := U.sphere(n, 0.2, mats[0], Vector3.ZERO)
	head.scale = Vector3(1.0, 1.15, 0.85)
	var rim := U.sphere(n, 0.225, mats[2], Vector3.ZERO)
	rim.scale = Vector3(1.0, 1.15, 0.85)
	for t in 4:
		var b := U.sphere(n, 0.17 - 0.035 * t, mats[0], Vector3(0.035 * t * t, -0.2 - 0.13 * t, -0.02 * t))
		b.scale = Vector3(1.0, 1.25, 0.8)
	# (Dec 14 fix 4: no face: the dark eyes and mouth made a skull of it)
	var core := U.sphere(n, 0.09, mats[3], Vector3(0, 0.01, 0.06))
	core.scale = Vector3(1.0, 1.2, 0.6)
	for c in n.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3.ONE * 0.95
	return n


## Version 553 (review of 552): the Will-o'-Wisp aura's own shape, flame-spirits circling
## the hero: each a cold blue flame (a round body drawn up into a wavering tip) with a white
## heart and two dark eyes, turned to face the camera, flickering as it goes. Three on the
## pedestal, two smaller ones in a run (where it was a blue copy of the Fireflies drop aura).
class WispRing extends Node3D:
	var speed := 0.55
	var _t := 0.0
	func _process(delta: float) -> void:
		_t += delta
		rotation.y = -_t * speed
		var cam := get_viewport().get_camera_3d()
		for c in get_children():
			var n := c as Node3D
			var f := float(n.get_meta("phase", 0.0))
			var flick := Vector3(1.0 - 0.06 * sin(_t * 7.0 + f), 1.0 + 0.1 * sin(_t * 9.0 + f), 1.0)
			var flame := n.get_node_or_null("Swing/Flame") as Node3D
			if flame != null:   # (Dec 13 fix 5: the flame flickers inside its lantern, the iron holds still)
				flame.scale = flick
				(n.get_node("Swing") as Node3D).rotation.z = 0.32 * sin(_t * 2.3 + f)   # (Dec 14 fix 4: swinging on its chain)
				n.scale = Vector3.ONE * float(n.get_meta("size", 1.0))
			else:
				n.scale = flick * float(n.get_meta("size", 1.0))
			n.position.y = float(n.get_meta("h", 1.0)) + 0.1 * sin(_t * 1.7 + f)
			if cam:
				var to := cam.global_position - n.global_position
				to.y = 0.0
				if to.length() > 0.01:
					n.global_basis = Basis(Vector3.UP, atan2(to.x, to.z)) * Basis.from_scale(n.scale)


## Version 582 (12-critic review of 567, fix 10: "Golden Souls and Coldfire Spirits are the
## same round ghost blobs circling the hero, gold vs blue, a recolour sold for coins"): Golden
## Souls is a crown of small gold skulls instead, a halo turning over the hero's head, each
## skull bobbing on its own and facing you, with gold motes rising to it. (Dec 14 fix 4: gold
## soul flames at the shoulders now; skulls in a skeleton game read as the enemies.)
class SkullHalo extends Node3D:
	var stage := true
	var _t := 0.0
	var _gi := 0
	var _flash: MeshInstance3D
	## (re-score 2 fix 5, the critics: "on a kill a soul flies into the hero with a gold flash")
	func gulp() -> void:
		var souls := get_children().filter(func(c: Node) -> bool: return c.has_meta("home"))
		if souls.is_empty():
			return
		var n: Node3D = souls[_gi % souls.size()]
		_gi += 1
		if float(n.get_meta("gulp", 0.0)) <= 0.0:
			n.set_meta("gulp", 1.0)
	func _process(delta: float) -> void:
		_t += delta
		rotation.y = _t * 0.7
		var cam := get_viewport().get_camera_3d()
		var flash := 0.0
		for c in get_children():
			var n := c as Node3D
			if not n.has_meta("home"):
				continue
			var f := float(n.get_meta("phase", 0.0))
			var home: Vector3 = n.get_meta("home")
			n.position = Vector3(home.x, float(n.get_meta("h", 2.0)) + 0.08 * sin(_t * 2.2 + f), home.z)
			var k := float(n.get_meta("size", 1.0)) * (1.0 + 0.06 * sin(_t * 3.0 + f))
			var gl := float(n.get_meta("gulp", 0.0))
			if gl > 0.0:
				gl = maxf(0.0, gl - delta / 1.1)
				n.set_meta("gulp", gl)
				var e := 1.0 - gl
				if e < 0.28:   # (in, faster and faster, shrinking)
					var q := pow(e / 0.28, 2.0)
					n.position = n.position.lerp(Vector3(0.0, 1.05, 0.0), q)
					k *= 1.0 - 0.6 * q
				elif e < 0.5:   # (gone into the hero: the flash)
					k = 0.001
					flash = maxf(flash, sin(PI * (e - 0.28) / 0.22))
				else:   # (a new one gathers where it was)
					k *= smoothstep(0.5, 1.0, e)
			var flame := n.get_node_or_null("Flame") as Node3D
			if flame != null:   # (Dec 14 fix 4: the souls are flames now, and flicker)
				flame.scale = Vector3(1.0 - 0.06 * sin(_t * 7.0 + f), 1.0 + 0.12 * sin(_t * 9.0 + f), 1.0)
			if cam:
				var to := cam.global_position - n.global_position
				to.y = 0.0
				# (re-score 2 fix 5: one went round over the face on the stand; they go out as they
				# pass in front of the hero, and come back behind)
				var c0 := cam.global_position - global_position
				var out := n.global_position - global_position
				c0.y = 0.0
				out.y = 0.0
				if c0.length() > 0.01 and out.length() > 0.01 and float(n.get_meta("gulp", 0.0)) <= 0.0:
					# (re-score 3 fix 1: in a fight they fade half, and ride up over the head, so
					# all four are seen; gone right out, two of four were "tiny, coin-like")
					var fr := smoothstep(0.2, 0.7, out.normalized().dot(c0.normalized()))
					k *= 1.0 - (0.95 if stage else 0.45) * fr
					if not stage:
						n.position.y += 0.55 * fr
				if to.length() > 0.01:
					n.global_basis = Basis(Vector3.UP, atan2(to.x, to.z)) * Basis.from_scale(Vector3.ONE * maxf(k, 0.001))
		if _flash == null:
			_flash = MeshInstance3D.new()
			_flash.mesh = AuraThings._soft_quad()
			_flash.material_override = AuraThings._soft_mat(Color(1.0, 0.9, 0.6, 0.85))
			_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_flash.position = Vector3(0.0, 1.05, 0.0)
			add_child(_flash)
		_flash.visible = flash > 0.01
		_flash.scale = Vector3.ONE * (0.4 + 1.6 * flash)


## (Dec 14 re-score fix 4, eight critics: "skulls in a skeleton game: gold skull balls blend
## with the enemies and the bone piles"; "gold flame wisps with a faint face, circling wider"):
## the souls are gold flames now, two dark eyes in each, circling at the shoulders, no skulls.
static func skull_halo(ink: Color, ink2: Color, stage := true) -> Node3D:
	var root := SkullHalo.new()
	root.name = "SkullHalo"
	root.stage = stage
	var n := 5 if stage else 4
	for i in n:
		# (re-score 2 fix 5, the critics: "yellow blobs read as coins, the same as Fireflies";
		# "pale white-gold and see-through, with long wispy tails, so they read as ghosts")
		var sk := _wisp(ink2 if i % 2 == 0 else ink, true, false, true)
		var a := TAU * i / n
		var r := 0.85 if stage else 1.1
		var h := (1.25 + 0.4 * (i % 2)) if stage else (1.35 + 0.35 * (i % 2))
		sk.position = Vector3(cos(a) * r, h, sin(a) * r)
		sk.set_meta("home", sk.position)
		sk.set_meta("phase", a * 1.7)
		sk.set_meta("h", h)
		sk.set_meta("size", 0.8 if stage else 1.45)   # (re-score 3: 1.15 was "tiny")
		root.add_child(sk)
	return root


static var _wisp_mats := {}

static func wisp_ring(ink: Color, ink2: Color, stage := true) -> Node3D:
	var root := WispRing.new()
	root.name = "WispRing"
	var n := 3
	for i in n:
		var w := _wisp(ink2 if i % 2 == 0 else ink)
		var a := TAU * i / n
		var r := 1.05 if stage else 1.2
		var h := (1.05 + 0.3 * (i % 2)) if stage else 1.5   # (Dec 14 fix 4: hung at the shoulders, not standing round the feet)
		w.position = Vector3(cos(a) * r, h, sin(a) * r)
		w.set_meta("phase", a * 2.0)
		w.set_meta("h", h)
		w.set_meta("size", 0.85 if stage else 1.2)   # (Dec 13 aura fix 2: 0.85 and two of them were specks in a fight; Dec 14: 1.6 crowded the hero)
		root.add_child(w)
	return root


static func _wisp(col: Color, eyes := false, lantern := true, tail := false) -> Node3D:
	var key := col.to_html() + ("t" if tail else "")
	if not _wisp_mats.has(key):
		var outer := StandardMaterial3D.new()
		outer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		outer.albedo_color = Color(col, 0.55 if tail else 0.78)
		var heart := StandardMaterial3D.new()
		heart.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		heart.albedo_color = col.lerp(Color.WHITE, 0.8)
		var eye := StandardMaterial3D.new()
		eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye.albedo_color = Color(0.03, 0.06, 0.14) if col.b > col.r else Color(0.22, 0.08, 0.0)
		_wisp_mats[key] = [outer, heart, eye]
	var mats: Array = _wisp_mats[key]
	var root := Node3D.new()
	var hold := root
	if lantern:
		# (Dec 14 fix 4, the critics: "hang the lanterns on short chains so they swing"): all of
		# it hangs from the ring at the top, Swing, which WispRing rocks to and fro.
		hold = Node3D.new()
		hold.name = "Swing"
		hold.position = Vector3(0, LANTERN_TOP, 0)
		root.add_child(hold)
	var n := Node3D.new()
	n.name = "Flame"
	hold.add_child(n)
	if lantern:
		n.position = Vector3(0, -LANTERN_TOP, 0)
	# the flame: a round body, then three smaller balls drawn up and leaning into a tip
	var body := U.sphere(n, 0.17, mats[0], Vector3.ZERO)
	body.scale = Vector3(1.0, 1.1, 0.8)
	for t in 3:
		var b := U.sphere(n, 0.13 - 0.035 * t, mats[0], Vector3(0.025 * t * t, 0.16 + 0.11 * t, 0.0))
		b.scale = Vector3(0.9, 1.3, 0.75)
	var core := U.sphere(n, 0.09, mats[1], Vector3(0, -0.02, 0.04))
	core.scale = Vector3(1.0, 1.2, 0.6)
	if tail:   # (a ghost's tail, thinning and curling away below and behind)
		for t in 4:
			var b := U.sphere(n, 0.13 - 0.026 * t, mats[0], Vector3(0.05 * sin(t * 1.3), -0.17 - 0.13 * t, -0.05 * t))
			b.scale = Vector3(0.9, 1.35, 0.7)
	if eyes:   # (Dec 14 fix 4: the Golden Souls' only; the faces in the lanterns read as skulls)
		for sd in [-1.0, 1.0]:
			var e := U.sphere(n, 0.035, mats[2], Vector3(sd * 0.06, 0.03, 0.13))
			e.scale = Vector3(1.0, 1.5, 0.4)
	for c in n.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lantern:
		_lantern(hold)
	return root


## Dec 13 aura fix 5 (8 critics: "two ghosts", Phantom's souls and these flame-spirits): the
## coldfire burns in iron lanterns. Dec 14 fix 4 ("flat boxy cages read like UI boxes"; "rounder
## iron lanterns swinging on short chains"): round hoops top and bottom on six thin bars, a
## round roof, and two links of chain above the ring it hangs by.
const LANTERN_TOP := 0.74
static var _iron: StandardMaterial3D
static func _lantern(hold: Node3D) -> void:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_color = Color(0.2, 0.19, 0.22)
		_iron.metallic = 0.6
		_iron.roughness = 0.45
		_iron.emission_enabled = true
		_iron.emission = Color(0.2, 0.34, 0.48)   # (lit a little by its own fire: never a black hole)
	var cage := Node3D.new()
	cage.name = "Lantern"
	cage.position = Vector3(0, -LANTERN_TOP, 0)
	hold.add_child(cage)
	for y in [-0.2, 0.52]:
		var hoop := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.17
		tor.outer_radius = 0.21
		tor.rings = 20
		tor.ring_segments = 6
		hoop.mesh = tor
		hoop.material_override = _iron
		hoop.position = Vector3(0, y, 0)
		cage.add_child(hoop)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.16
	disc.bottom_radius = 0.12
	disc.height = 0.06
	disc.radial_segments = 16
	base.mesh = disc
	base.material_override = _iron
	base.position = Vector3(0, -0.24, 0)
	cage.add_child(base)
	for k in 6:
		var a := TAU * k / 6.0
		U.box(cage, Vector3(0.03, 0.74, 0.03), _iron, Vector3(0.19 * cos(a), 0.16, 0.19 * sin(a)))
	var roof := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 0.2
	cone.height = 0.16
	cone.radial_segments = 12
	roof.mesh = cone
	roof.material_override = _iron
	roof.position = Vector3(0, 0.62, 0)
	cage.add_child(roof)
	for j in 3:   # the ring it hangs by, and two links of chain up from it
		var ring := MeshInstance3D.new()
		var t2 := TorusMesh.new()
		t2.inner_radius = 0.035
		t2.outer_radius = 0.062
		t2.rings = 12
		t2.ring_segments = 6
		ring.mesh = t2
		ring.material_override = _iron
		ring.rotation = Vector3(PI / 2.0, PI / 2.0 * j, 0)
		ring.position = Vector3(0, LANTERN_TOP + 0.085 * j, 0)
		cage.add_child(ring)
	for c in cage.get_children():
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The Snow Globe aura on the pedestal (version 244): the hero stands inside a glass dome
## (bright only at its edges and in one curved glint, so the hero shows through) on a gold
## base. (Dec 13 aura fix 2: in a run too; without it the Snow Globe was snow and nothing else.)
## Dec 14 (Jesse: Frostfall's prize "should be pretty well made"; the eight critics: "in a run
## the dome is nearly invisible, it reads as a gold ring and snowflakes", "the glass washes the
## hero pale", "let the snow settle at the base", "shake the globe on dash"): clear glass with
## a bright rim and one lamp shine, a dark wood base with a gold trim and snow drifted inside
## it, and a flurry the hero shakes up with every dash, special and kill (SnowGlobe.shake, from
## Hero._aura_shake); left alone it is shaken now and then.
static var _glass_shader: Shader
static func globe(gold: Color, stage := false) -> Node3D:
	var root := SnowGlobe.new()
	root.name = "SnowGlobe"
	if _glass_shader == null:
		_glass_shader = Shader.new()
		_glass_shader.code = GLASS
	var m := ShaderMaterial.new()
	m.shader = _glass_shader
	root.glass = m
	var dome := SphereMesh.new()
	dome.radius = 1.15
	dome.height = 2.3
	dome.radial_segments = 32
	dome.rings = 16
	var d := MeshInstance3D.new()
	d.mesh = dome
	d.material_override = m
	d.position = Vector3(0, 1.0, 0)
	d.scale = Vector3(1.0, 1.05, 1.0)
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(d)
	root.dome = d
	# the base: a band of dark wood (no top: the hero stands on the floor inside it), a gold
	# trim round its rim, both edged dark like the heroes so they read from above
	var wood := PrizePiece._mat(Color(0.34, 0.18, 0.09), 0.08, 0.0, 0.6, Color(0.06, 0.03, 0.02), 0.02)
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	var band := CylinderMesh.new()
	band.top_radius = 1.2
	band.bottom_radius = 1.3
	band.height = 0.24
	band.radial_segments = 40
	band.cap_top = false
	band.cap_bottom = false
	PrizePiece._mi(root, band, wood, Vector3(0, 0.12, 0))
	var trim_mat := PrizePiece._mat(gold, 0.4, 0.7, 0.3, Color(0.2, 0.1, 0.02), 0.012)
	var trim := TorusMesh.new()
	trim.inner_radius = 1.14
	trim.outer_radius = 1.26
	trim.rings = 48
	trim.ring_segments = 8
	var t := PrizePiece._mi(root, trim, trim_mat, Vector3(0, 0.25, 0))
	t.scale = Vector3(1, 0.8, 1)
	# snow drifted against the inside of the base
	var snow := PrizePiece._mat(Color(0.86, 0.93, 1.0), 0.25, 0.0, 0.8, Color(0.3, 0.45, 0.7), 0.012)
	var lump := SphereMesh.new()
	lump.radius = 0.5
	lump.height = 1.0
	lump.radial_segments = 10
	lump.rings = 5
	for i in 13:
		var a := TAU * i / 13.0 + 0.2
		var mi := PrizePiece._mi(root, lump, snow, Vector3(cos(a), 0.0, sin(a)) * (1.04 - 0.05 * (i % 2)))
		mi.rotation.y = -a
		mi.scale = Vector3(0.3 + 0.08 * (i % 3), 0.15 + 0.09 * ((i * 7) % 3) / 2.0, 0.62 + 0.12 * (i % 2))   # (overlapping: one drift, not a ring of snowballs)
	# the flurry a shake sends up inside the glass
	var f := Fx.sparkle_trail(Color(0.8, 0.9, 1.0, 0.9))
	f.mesh = Fx._shaped("dot")
	f.local_coords = true
	f.one_shot = true
	f.emitting = false
	f.amount = 44
	f.lifetime = 1.7
	f.explosiveness = 0.85
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.6
	f.position = Vector3(0, 0.3, 0)
	f.direction = Vector3.UP
	f.spread = 60.0
	f.initial_velocity_min = 1.2
	f.initial_velocity_max = 2.0
	f.gravity = Vector3(0, -1.5, 0)
	f.damping_min = 1.2
	f.damping_max = 1.8
	f.scale_amount_min = 0.08
	f.scale_amount_max = 0.15
	root.add_child(f)
	root.flurry = f
	for c in root.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## The Snow Globe's own life (globe()): shake() sends the snow up inside the glass, makes the
## glass ring bright and the dome wobble; left alone for a while it shakes itself, gently.
class SnowGlobe extends Node3D:
	var glass: ShaderMaterial
	var dome: Node3D
	var flurry: CPUParticles3D
	var _last := -10.0
	var _idle := 1.5

	func shake(big := false) -> void:
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last < (0.3 if big else 0.7):
			return
		_last = now
		_idle = 4.5
		if flurry != null:
			flurry.restart()
			flurry.emitting = true
		var tw := create_tween().set_parallel()
		if glass != null:
			tw.tween_method(func(v: float) -> void: glass.set_shader_parameter("shake", v), 1.0 if big else 0.7, 0.0, 0.7)
		if dome != null:
			dome.scale = Vector3(1.0, 1.05, 1.0) * (1.05 if big else 1.03)
			tw.tween_property(dome, "scale", Vector3(1.0, 1.05, 1.0), 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_idle -= delta
		if _idle <= 0.0:
			shake(false)


## A light circling the hero (grand auras): a soft ball of light with a tail, `r` metres
## out at height `h`, starting `phase` round.
static func orb(col: Color, r: float, h: float, phase: float, speed := 2.0, size := 0.2) -> MeshInstance3D:
	if _orb_shader == null:
		_orb_shader = Shader.new()
		_orb_shader.code = ORB
		_orb_mesh = SphereMesh.new()
		_orb_mesh.radius = 0.5
		_orb_mesh.height = 1.0
		_orb_mesh.radial_segments = 10
		_orb_mesh.rings = 5
	var m := ShaderMaterial.new()
	m.shader = _orb_shader
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("orbit", Vector3(r, h, phase))
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("size", size)
	var mi := MeshInstance3D.new()
	mi.mesh = _orb_mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (the shader moves it round the hero: it must not be culled by where the mesh "is")
	mi.custom_aabb = AABB(Vector3(-r - 0.6, 0, -r - 0.6), Vector3(r * 2.0 + 1.2, h + 1.0, r * 2.0 + 1.2))
	return mi


## A slowly turning sunburst of rays on the floor (the grandest auras).
static func burst(ink: Color, ink2: Color, power := 0.35, radius := 1.6, reach := 0.95) -> MeshInstance3D:
	if _burst_shader == null:
		_burst_shader = Shader.new()
		_burst_shader.code = BURST
	var m := ShaderMaterial.new()
	m.shader = _burst_shader
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("ink2", ink2)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("reach", 1.0)
	var q := PlaneMesh.new()
	q.size = Vector2(radius * reach * 2.0, radius * reach * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Which kind of column an aura gets, by its motif: [unused, kind].
static func shell_for(aura: Dictionary) -> Array:
	var motif := str(aura.get("motif", ""))
	var kind := 0
	if aura.has("shell"):
		# (Version 176: each Master aura names its own column, so a hero's level 8, 9 and 10
		# auras are three different effects and not one effect in three colours.)
		return [1.0, int(aura.shell)]
	if motif == "aurora":
		kind = 5
	elif motif == "globe":
		kind = 6
	elif motif in ["stars", "arcane", "comet", "fireflies", "wisp"]:
		kind = 2
	elif motif in ["storm", "quick"]:
		kind = 3
	elif motif in ["motes", "regal", "snow", "clover", "souls", "skulls", "bubbles", "sun", "laurel"]:
		kind = 1
	return [1.0, kind]


## A weapon's material, from its own (`src`): `finish` ("" = as painted) and, when a Glow
## is worn, its colour running along the weapon.
static func weapon(src: BaseMaterial3D, finish: String, glow: Variant, book: Variant = null) -> ShaderMaterial:
	var key := "%s %s %s %s" % [src.get_instance_id(), finish, glow, book]
	if _weapon_mats.has(key):
		return _weapon_mats[key]
	if _weapon_shader == null:
		_weapon_shader = Shader.new()
		_weapon_shader.code = WEAPON
	var m := ShaderMaterial.new()
	m.shader = _weapon_shader
	m.set_shader_parameter("tex", src.albedo_texture)
	m.set_shader_parameter("finish", int(FINISHES.get(finish, 0)))
	# A plain weapon keeps how shiny its own material is (a Glow turned steel matte before).
	m.set_shader_parameter("rough", src.roughness)
	m.set_shader_parameter("metal", src.metallic)
	m.set_shader_parameter("painted", 1.0 if HeroSculpt.is_arms(src.albedo_texture) else 0.0)
	var g: Color = glow if glow is Color else Color.BLACK
	m.set_shader_parameter("glow", Color(g.r, g.g, g.b, 1.0 if glow is Color else 0.0))
	# A spellbook (version 176): its cover in `book`'s colour, and pages that glow with
	# lines of writing running across them.
	var bk: Color = book if book is Color else Color.BLACK
	m.set_shader_parameter("book", Color(bk.r, bk.g, bk.b, 1.0 if book is Color else 0.0))
	_weapon_mats[key] = m
	return m


const NOISE := """
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
// (wraps every `wrap` cells along x, so a ring or a column has no seam)
float vnoise2(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash2(vec2(x0, i.y)), hash2(vec2(x1, i.y)), f.x),
		mix(hash2(vec2(x0, i.y + 1.0)), hash2(vec2(x1, i.y + 1.0)), f.x), f.y);
}
"""

const RING := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 col2 : source_color = vec4(1.0);
uniform int style = 0;
uniform int tier = 0;
uniform int shape = 0;
uniform float two = 0.0;
uniform float r0 = 0.48;
uniform float power = 1.0;
""" + NOISE + """
// How far out a ring of `n` straight sides is at angle `q`, against its corners (1 there).
float ngon(float q, float n) {
	float s = 6.2831853 / n;
	return cos(s * 0.5) / cos(mod(q, s) - s * 0.5);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r_true = length(p);
	float r = r_true;
	float ang = atan(p.y, p.x + 1e-5);
	float a = ang / 6.2831853 + 0.5;
	float t = TIME;
	// The ring's own outline (version 397): `b` is how far out it runs at this angle, 1 = a
	// circle. Everything on the ring (flames, beads, crystals) follows the outline.
	float b = 1.0;
	float turn = ang + t * 0.12;
	if (shape == 1) { b = ngon(turn, 6.0) * 1.12; }
	else if (shape == 2) { b = ngon(turn + 0.785, 4.0) * 1.3; }
	else if (shape == 3) { b = mix(1.0, ngon(ang - 0.5236, 3.0) * 1.75, 0.85); }
	else if (shape == 4) { b = 1.32 - 0.56 * abs(sin(turn * 2.5)); }
	else if (shape == 5) { b = 0.8 + 0.34 * abs(cos(turn * 3.0)); }
	else if (shape == 6) { b = 1.0 / (abs(cos(ang)) * 0.72 + abs(sin(ang)) * 1.22); }
	else if (shape == 7) { b = 1.16 - 0.3 * abs(sin(turn * 4.0)); }
	else if (shape == 8) { b = 0.98 + 0.2 * sin(3.0 * ang + 1.3 * sin(3.0 * ang + 1.0) - t * 0.9); }
	else if (shape == 10) { b = ngon(turn + 0.314, 5.0) * 1.18; }
	else if (shape == 11) { b = 1.4 - 0.72 * abs(sin(turn * 2.0)); }
	// (more outlines, after the fix-7 critic found pairs sharing one: three leaves, a cog,
	// a six-pointed star, a flame drop, ripples, a tall crystal, an eye, four leaves, a cross)
	else if (shape == 14) { b = 0.7 + 0.52 * abs(cos(turn * 1.5)); }
	else if (shape == 15) { b = 0.95 + 0.17 * smoothstep(-0.25, 0.25, sin(turn * 9.0)); }
	else if (shape == 16) { b = 1.3 - 0.5 * abs(sin(turn * 3.0)); }
	else if (shape == 17) { b = 0.8 + 0.95 * pow(0.5 + 0.5 * cos(ang + 1.5708), 4.0); }
	else if (shape == 18) { b = 1.0 + 0.085 * sin(ang * 10.0 + t * 1.2); }
	else if (shape == 19) { b = 0.98 / max(abs(cos(ang)) * 1.28, abs(cos(ang)) * 0.55 + abs(sin(ang)) * 0.74); }
	else if (shape == 20) { b = 1.34 - 0.62 * abs(sin(ang)); }
	else if (shape == 21) { b = 0.78 + 0.4 * abs(cos(turn * 2.0)); }
	else if (shape == 22) { b = min(1.3 / max(abs(cos(ang)), abs(sin(ang))), 0.5 / max(min(abs(cos(ang)), abs(sin(ang))), 0.001)); }
	// (v445: the four plain free glows had no outline of their own: eight ice spikes, a
	// scalloped silver edge, a sun's twelve rays)
	else if (shape == 23) { b = 0.9 + 0.42 * pow(1.0 - abs(sin(turn * 4.0)), 5.0); }
	else if (shape == 24) { b = 1.06 - 0.16 * pow(abs(sin(turn * 6.0)), 0.5); }
	else if (shape == 25) { b = 0.96 + 0.3 * pow(abs(cos(turn * 6.0)), 12.0); }
	// (v560: Sunburst, sixteen long needle rays; the Legend sun has twelve short broad ones)
	else if (shape == 26) { b = 0.9 + 0.5 * pow(abs(cos(turn * 8.0)), 40.0); }
	r = r_true / b;
	// The ring, a soft halo either side of it, and two arcs of brighter light running round.
	// (Version 232: a glow with a second colour of its own, "two", shows it on wide arcs, a
	// good third of the ring, so two glows of one main colour are told apart by the second.)
	float flow = pow(0.5 + 0.5 * sin(ang * 2.0 - t * 2.4), mix(3.0, 1.3, two));
	float core = smoothstep(0.05, 0.02, abs(r - r0));
	float halo = exp(-abs(r - r0) * 10.0) * 0.5;
	if (shape == 9) {
		// a broken ring: three arcs with gaps between them, turning, a bright stud on each end
		float sg = fract(a * 3.0 + t * 0.06);
		float gap = smoothstep(0.7, 0.73, sg) * (1.0 - smoothstep(0.97, 1.0, sg));
		core *= 1.0 - gap;
		halo *= 1.0 - gap * 0.8;
		float xs = (min(abs(sg - 0.7), abs(sg - 1.0)) ) * 6.2831853 / 3.0 * r_true;
		core = max(core, smoothstep(0.075, 0.05, length(vec2(xs, r - r0))));
	}
	vec3 c = mix(col.rgb, col2.rgb, clamp(flow * mix(0.8, 1.15, two), 0.0, 1.0));
	float alpha = core * (0.82 + 0.18 * flow) + halo * (0.45 + 0.55 * flow);
	float extra = 0.0;
	vec3 ec = col2.rgb;
	float d = r - r0;
	float crescents = shape == 12 ? 2.0 : (shape == 13 ? 3.0 : 1.0);
	if (style == 0) {
		// Light: a thin second ring just outside, breathing.
		extra = smoothstep(0.018, 0.0, abs(d - 0.13)) * (0.35 + 0.3 * sin(t * 2.0));
	} else if (style == 1) {
		// Flames licking outward.
		float h = vnoise2(vec2(a * 16.0, t * 1.7), 16.0) * 0.65 + vnoise2(vec2(a * 32.0, t * 2.9 + 7.0), 32.0) * 0.35;
		h = 0.08 + h * 0.36;
		float k = clamp(d / h, 0.0, 1.0);
		extra = step(0.0, d) * (1.0 - smoothstep(0.55, 1.0, k));
		ec = mix(col2.rgb * 1.15, col.rgb, k);
	} else if (style == 2) {
		// Ice: crystals standing out of the ring, glinting one after another.
		float n = 11.0;
		float id = floor(a * n);
		float seg = fract(a * n);
		float len = 0.12 + 0.2 * hash2(vec2(id, 3.0));
		float w = 1.0 - abs(seg - 0.5) * 2.0;
		float k = d / len;
		extra = step(0.0, d) * step(k, w) * (0.7 + 0.3 * sin(t * 2.6 + id * 1.7));
		ec = mix(vec3(1.0), mix(col.rgb, col2.rgb, 0.5), clamp(k / max(w, 0.05), 0.0, 1.0) * 0.85);
	} else if (style == 3) {
		// Lightning: arcs jumping round the outside.
		float tick = floor(t * 12.0);
		float j = vnoise2(vec2(a * 44.0, tick), 44.0) - 0.5;
		float on = step(0.5, vnoise2(vec2(a * 6.0, floor(t * 6.0)), 6.0));
		extra = smoothstep(0.028, 0.0, abs(d - 0.13 - j * 0.14)) * on;
		ec = mix(col2.rgb, vec3(1.0), 0.55);
	} else if (style == 4) {
		// Stars: six glints circling the ring, twinkling.
		float n = 6.0;
		float s = fract(a * n + t * 0.07);
		float id = floor(a * n + t * 0.07);
		float x = (s - 0.5) * 6.2831853 / n * r;
		float y = d - 0.19;
		float g = exp(-abs(x) * 60.0) * exp(-abs(y) * 14.0) + exp(-abs(y) * 60.0) * exp(-abs(x) * 14.0);
		extra = clamp(g * 1.6, 0.0, 1.0) * (0.55 + 0.45 * sin(t * 4.0 + id * 2.1));
		ec = mix(col2.rgb, vec3(1.0), 0.5);
	} else if (style == 6) {
		// Sun rays: twelve even points standing out of the ring, slowly turning.
		float seg = fract(a * 12.0 + t * 0.03);
		float w = 1.0 - abs(seg - 0.5) * 2.0;
		float k = d / 0.2;
		extra = step(0.0, d) * step(k, w) * (0.8 + 0.2 * sin(t * 3.0));
		ec = mix(col2.rgb * 1.1, col.rgb, clamp(k, 0.0, 1.0));
	} else if (style == 7) {
		// Beads: a chain of ten round lights circling the ring, pulsing one after another.
		float s = fract(a * 10.0 - t * 0.12);
		float id = floor(a * 10.0 - t * 0.12);
		float x = (s - 0.5) * 6.2831853 / 10.0 * r;
		float dist = length(vec2(x, d - 0.15));
		extra = smoothstep(0.06, 0.035, dist) * (0.6 + 0.4 * sin(t * 3.0 - id * 1.26));
		ec = mix(col2.rgb, vec3(1.0), 0.35);
	} else if (style == 8) {
		// Wave: two rippling lines woven round the outside.
		float w1 = d - 0.15 - 0.055 * sin(ang * 8.0 + t * 3.0);
		float w2 = d - 0.15 + 0.055 * sin(ang * 8.0 + t * 3.0);
		extra = smoothstep(0.024, 0.0, abs(w1)) + smoothstep(0.02, 0.0, abs(w2)) * 0.55;
		ec = mix(col2.rgb, vec3(1.0), 0.3);
	} else if (style == 9) {
		// Eclipse: a crescent of light, thick on one side and gone on the other, turning.
		float arc = pow(0.5 + 0.5 * cos((ang - t * 0.8) * crescents), 2.0);
		float th = 0.015 + 0.24 * arc;
		extra = step(0.0, d) * (1.0 - smoothstep(th * 0.6, th, d)) * smoothstep(0.02, 0.2, arc);
		ec = mix(col2.rgb * 1.15, col.rgb, clamp(d / th, 0.0, 1.0));
	} else if (style == 10) {
		// The Crypt King's crown: eight tall curved points with a jewel on each tip, and a
		// ring of marks turning the other way inside. Nothing else in the game has it.
		float seg = fract(a * 8.0 + t * 0.04);
		float w = 1.0 - abs(seg - 0.5) * 2.0;
		float k = d / 0.25;
		float tooth = step(0.0, d) * step(k, w * w);
		float x = (seg - 0.5) * 6.2831853 / 8.0 * r;
		float jewel = smoothstep(0.045, 0.025, length(vec2(x, d - 0.3)));
		float s2 = fract(a * 16.0 - t * 0.08);
		float marks = smoothstep(0.02, 0.008, abs(d + 0.13)) * step(s2, 0.6);
		extra = max(tooth * (0.75 + 0.25 * sin(t * 2.4 + floor(a * 8.0 + t * 0.04))), max(jewel, marks * 0.8));
		ec = mix(mix(col2.rgb * 1.1, col.rgb, clamp(k, 0.0, 1.0)), vec3(1.0, 0.98, 0.9), jewel);
	} else if (style == 11) {
		// Snowbound (Frostfall): six snowflakes turning round the ring, each slowly spinning
		// on its own and glinting in turn: six arms with a pair of twigs on each.
		float n = 6.0;
		float s = fract(a * n + t * 0.05);
		float id = floor(a * n + t * 0.05);
		vec2 f = vec2((s - 0.5) * 6.2831853 / n * r, d - 0.2) / 0.13;
		float sp = t * (0.6 + 0.3 * hash2(vec2(id, 4.0))) + id;
		f = vec2(f.x * cos(sp) - f.y * sin(sp), f.x * sin(sp) + f.y * cos(sp));
		float fr = length(f);
		float fa = atan(f.y, f.x);
		float arm = 1.0 - smoothstep(0.07, 0.13, fr * abs(sin(fa * 3.0)));
		float cell = fract(fa / 1.0471976) - 0.5;
		vec2 g = vec2(fr * cos(cell * 1.0471976), fr * sin(cell * 1.0471976));
		float twig = (1.0 - smoothstep(0.05, 0.1, abs(abs(g.y) - (g.x - 0.5) * 0.9))) * step(0.5, g.x) * step(g.x, 0.82);
		float flake = max(arm, twig) * (1.0 - smoothstep(0.9, 1.0, fr)) + (1.0 - smoothstep(0.12, 0.2, fr));
		extra = clamp(flake, 0.0, 1.0) * (0.7 + 0.3 * sin(t * 3.0 + id * 2.3));
		ec = mix(col.rgb, vec3(1.0), 0.45);
		// and a faint dotted frost line round the outside
		extra = max(extra, smoothstep(0.012, 0.0, abs(d - 0.36)) * step(fract(a * 48.0 - t * 0.2), 0.4) * 0.6);
	} else if (style == 12) {
		// Polar Night: the northern lights hanging off the ring, soft curtains of light
		// folding and drifting round, green at the foot and violet at the top.
		float fold = vnoise2(vec2(a * 10.0 + t * 0.25, t * 0.35), 10.0) * 0.65 + vnoise2(vec2(a * 23.0 - t * 0.4, t * 0.6 + 3.0), 23.0) * 0.35;
		float h = 0.1 + 0.3 * fold;
		float k = clamp(d / h, 0.0, 1.0);
		float rays = 0.55 + 0.45 * sin(a * 6.2831853 * 18.0 + fold * 9.0 + t * 0.8);
		extra = step(0.0, d) * (1.0 - smoothstep(0.35, 1.0, k)) * smoothstep(0.0, 0.05, d) * rays * (0.5 + 0.6 * fold);
		ec = mix(col2.rgb * 1.1, vec3(0.75, 0.45, 1.0), smoothstep(0.25, 0.95, k));
	} else if (style == 13) {
		// Whiteout (the Krampus Hunt's prize): a blizzard whirling round the ring, streaks of
		// snow racing round and in, the gusts coming and going.
		float sw = a * 3.0 + d * 2.6 - t * 0.9;
		float lane = floor(d * 24.0);
		float h1 = hash2(vec2(lane, 7.0));
		float run = fract(a * (2.0 + 2.0 * h1) - t * (0.45 + 0.4 * h1) + h1 * 5.0);
		float streak = smoothstep(0.0, 0.5, run) * (1.0 - smoothstep(0.5, 0.58, run)) * step(0.3, h1);
		float thin = 1.0 - smoothstep(0.15, 0.45, abs(fract(d * 24.0) - 0.5));
		float gust = 0.55 + 0.45 * sin(t * 1.7 + sin(t * 0.6) * 2.0);
		float swirl = pow(0.5 + 0.5 * sin(sw * 6.2831853), 6.0);
		float zone = step(-0.06, d) * (1.0 - smoothstep(0.28, 0.4, d));
		extra = zone * clamp(streak * thin * 1.4 + swirl * 0.35 * gust, 0.0, 1.0);
		ec = mix(col2.rgb, vec3(1.0), streak * thin);
	} else if (style == 14) {
		// Lantern Light (Lantern Night): eight paper lanterns hung round the ring, turning with
		// it, each swinging a little, ribbed, gold-capped, a tassel under it.
		float n = 8.0;
		float s = fract(a * n + t * 0.045);
		float id = floor(a * n + t * 0.045);
		vec2 f = vec2((s - 0.5) * 6.2831853 / n * r, d - 0.2);
		float sw = 0.25 * sin(t * 1.8 + id * 1.9);
		f = vec2(f.x * cos(sw) - f.y * sin(sw), f.x * sin(sw) + f.y * cos(sw)) / 0.1;
		float body = length(vec2(f.x, f.y * 1.18));
		float paper = 1.0 - smoothstep(0.9, 1.0, body);
		float ribs = 0.78 + 0.22 * smoothstep(0.1, 0.35, abs(fract(f.x * 2.2 / max(sqrt(max(1.0 - f.y * f.y * 1.3, 0.05)), 0.2)) - 0.5) * 2.0);
		float caps = step(abs(f.x), 0.42) * step(0.74, abs(f.y)) * step(abs(f.y), 1.02);
		float tassel = step(abs(f.x), 0.12) * step(1.0, f.y) * step(f.y, 1.75);
		float cord = step(abs(f.x), 0.06) * step(-2.0, f.y) * step(f.y, -1.0);
		float flick = 0.88 + 0.12 * sin(t * 7.0 + id * 2.7);
		extra = max(max(paper * flick, caps), max(tassel, cord) * 0.85);
		ec = mix(vec3(1.0, 0.28, 0.1), vec3(1.0, 0.86, 0.5), smoothstep(1.0, 0.1, body)) * ribs;
		ec = mix(ec, col2.rgb, max(caps, max(tassel, cord)));
	} else if (style == 15) {
		// New Year (the Dragon Hunt's prize): fireworks going off one after another round the
		// ring, each a flower of sparks in a colour of its own that opens, hangs and falls.
		for (int i = 0; i < 6; i++) {
			float fi = float(i);
			float ph = t * 0.42 + fi / 6.0 + 0.13 * fi;
			float cyc = floor(ph);
			float u = fract(ph);
			float where = 6.2831853 * (hash2(vec2(cyc, fi)) * 0.16 + fi / 6.0);
			vec2 at = vec2(cos(where), sin(where)) * (r0 + 0.17);
			vec2 f = p - at;
			f.y -= u * u * 0.05;
			float fr = length(f);
			float fa = atan(f.y, f.x + 1e-5);
			float open = 0.21 * (1.0 - pow(1.0 - min(u * 1.7, 1.0), 3.0));
			float spokes = pow(abs(cos(fa * 5.0 + cyc)), 14.0);
			float head = smoothstep(0.035, 0.0, abs(fr - open)) * spokes;
			float tail = step(fr, open) * smoothstep(open - 0.13, open, fr) * spokes * 0.7;
			float inner = smoothstep(0.025, 0.0, abs(fr - open * 0.55)) * pow(abs(cos(fa * 4.0 - cyc)), 18.0);
			float fade = (1.0 - smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.05, u);
			float pop = smoothstep(0.09, 0.0, fr) * (1.0 - smoothstep(0.0, 0.18, u));
			float e = clamp((head * 1.6 + tail + inner) * fade + pop, 0.0, 1.0);
			float h = fract(hash2(vec2(cyc, fi + 9.0)) * 3.0);
			vec3 fc = h < 0.34 ? col.rgb : (h < 0.67 ? col2.rgb : vec3(0.45, 0.95, 1.0));
			ec = mix(ec, mix(fc, vec3(1.0), pop * 0.8 + head * 0.35), e / max(extra + e, 0.001));
			extra = max(extra, e);
		}
	} else if (style == 16) {
		// Jade Dragon: a dragon of light swimming round the ring after its pearl, seen from
		// above: a long horned head, whiskers, scales, fins down both sides of its back.
		float lead = fract(-a - t * 0.075);
		float back = lead * 6.2831853 * r0;   // how far behind the pearl, along the ring
		float along = back - 0.13;            // from the tip of the snout
		float y = d - 0.19 - 0.04 * sin(back * 8.0 - t * 5.0) * smoothstep(0.25, 0.8, back);
		float ay = abs(y);
		float len = 2.35;
		float th = 0.062 * smoothstep(len, len * 0.35, along) * smoothstep(0.2, 0.34, along) + 0.0001;
		float body = step(0.22, along) * step(along, len) * (1.0 - smoothstep(th * 0.8, th, ay));
		float scales = 0.5 + 0.5 * smoothstep(0.15, 0.5, abs(fract(along * 13.0 - ay * 5.0) - 0.5) * 2.0);
		float saw = 0.05 * (1.0 - fract(along * 9.0)) * smoothstep(len, len * 0.5, along);
		float fin = step(0.34, along) * step(along, len * 0.9) * step(th, ay) * (1.0 - smoothstep(saw - 0.012, saw, ay - th));
		float skull = 1.0 - smoothstep(0.94, 1.0, length(vec2(along - 0.21, y) / vec2(0.115, 0.098)));
		float snout = 1.0 - smoothstep(0.94, 1.0, length(vec2(along - 0.095, y) / vec2(0.1, 0.062)));
		vec2 hn = vec2(along - 0.24, ay - 0.05);
		float horns = smoothstep(0.022, 0.01, abs(hn.y - hn.x * 0.5 - 0.02 * sin(hn.x * 20.0))) * step(0.0, hn.x) * step(hn.x, 0.2);
		float eye = 1.0 - smoothstep(0.014, 0.022, length(vec2(along - 0.17, ay - 0.05)));
		float whisk = smoothstep(0.016, 0.006, abs(ay - 0.05 - 0.55 * (along - 0.02) * (1.0 - along * 1.6))) * step(0.02, along) * step(along, 0.24);
		float pd = length(vec2(back - 0.055, d - 0.19));
		float pearl = 1.0 - smoothstep(0.05, 0.06, pd);
		float glow = exp(-pd * 20.0);
		float beast = max(body, max(skull, snout));
		extra = clamp(max(max(beast, fin), max(max(horns, whisk), max(pearl, glow * 0.6))), 0.0, 1.0);
		ec = mix(col.rgb * 0.45, col.rgb * 1.15, scales * smoothstep(1.0, 0.2, ay / th));
		ec = mix(ec, mix(col.rgb, vec3(0.75, 1.0, 0.8), smoothstep(0.08, 0.0, ay)), max(skull, snout));
		ec = mix(ec, col2.rgb, max(fin * (1.0 - beast), max(horns, whisk) * (1.0 - snout)));
		ec = mix(ec, vec3(1.0, 0.97, 0.8), max(max(pearl, glow * (1.0 - beast)), eye));
	} else {
		// Runes: a ring of marks turning the other way inside a thin outer line.
		float seg = fract(a * 14.0 + t * 0.05);
		float id = floor(a * 14.0 + t * 0.05);
		float mark = smoothstep(0.05, 0.03, abs(d - 0.16)) * step(seg, 0.3 + 0.4 * hash2(vec2(id, 1.0)));
		extra = mark * (0.6 + 0.4 * sin(t * 2.0 + id)) + smoothstep(0.014, 0.0, abs(d - 0.27)) * 0.6;
	}
	vec3 ecol = ec;
	if (tier >= 1) {
		// a second, thinner ring inside
		float in2 = smoothstep(0.02, 0.006, abs(d + 0.085)) * 0.85;
		ecol = mix(ecol, col2.rgb, in2 / max(extra + in2, 0.001));
		extra = max(extra, in2);
	}
	if (tier >= 2) {
		// four arcs of light turning round the outside
		float arcs = smoothstep(0.022, 0.006, abs(d - 0.36)) * step(fract(a * 4.0 - t * 0.09), 0.55);
		ecol = mix(ecol, mix(col2.rgb, vec3(1.0), 0.4), arcs / max(extra + arcs, 0.001));
		extra = max(extra, arcs);
	}
	float total = clamp(alpha + extra * 0.9, 0.0, 0.96);
	ALBEDO = mix(c, ecol, clamp(extra / max(alpha + extra, 0.001), 0.0, 1.0)) * 1.2;
	ALPHA = total * power * smoothstep(1.0, 0.92, r_true);
}
"""

const GLASS := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform float shake = 0.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	// (Dec 14: clear over the hero, so nothing fogs them; the glass is told by a bright rim
	// along its outline, which reads from the steep fight camera as well as the pedestal)
	float fres = pow(edge, 3.0);
	float line = smoothstep(0.78, 0.94, edge);
	// one lamp's shine high on the upper left of the glass, a soft window of light
	float hl = dot(n, normalize(vec3(-0.6, 0.62, 0.5)));
	float shine = smoothstep(0.955, 0.985, hl);
	// a curved glint sliding slowly round the edge
	float a = atan(lp.z, lp.x);
	float glint = smoothstep(0.1, 0.0, abs(fract((a + TIME * 0.15) / 6.2831853) - 0.3)) * smoothstep(-0.6, 0.6, lp.y) * smoothstep(0.35, 0.7, edge);
	// (as alpha over the picture, not added light: see SHELL)
	ALBEDO = mix(vec3(0.72, 0.88, 1.0), vec3(1.0), clamp(line + shine, 0.0, 1.0));
	ALPHA = clamp(fres * 0.5 + line * (0.42 + 0.3 * shake) + shine * 0.6 + glint * 0.3, 0.0, 1.0) * smoothstep(-1.05, -0.9, lp.y);
}
"""

const MARK := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform float power = 1.0;
uniform int kind = 0;
uniform float n = 5.0;
uniform float grand = 0.0;

float ln(float d, float w) {
	return smoothstep(w, w * 0.35, abs(d));
}

float shape(vec2 p, float rad) {
	float r = length(p);
	float a = atan(p.y, p.x);
	float seg = 6.28318 / n;
	float cell = fract(a / seg);
	float aa = (cell - 0.5) * seg;
	if (kind == 0) {   // polygon
		return ln(r * cos(aa) - rad * cos(seg * 0.5), 0.045);
	} else if (kind == 1) {   // star
		return ln(r - rad * mix(0.45, 1.0, abs(cell - 0.5) * 2.0), 0.05);
	} else if (kind == 2) {   // spiral arms
		float v = abs(fract(a / seg + r / rad * 1.3) - 0.5);
		return smoothstep(0.16, 0.05, v) * smoothstep(0.22 * rad, 0.4 * rad, r) * smoothstep(rad * 1.05, rad * 0.8, r);
	} else if (kind == 3) {   // rays
		return smoothstep(0.05, 0.018, r * abs(sin(aa))) * smoothstep(0.5 * rad, 0.62 * rad, r) * smoothstep(rad * 1.08, rad * 0.98, r);
	} else if (kind == 4) {   // crescents
		return ln(r - rad, 0.012 + 0.1 * sin(3.14159 * cell));
	} else if (kind == 5) {   // dots
		vec2 q = vec2(r * cos(aa) - rad * 0.92, r * sin(aa));
		return smoothstep(0.13, 0.06, length(q));
	} else if (kind == 7) {   // a snowflake: six arms, each with two pairs of twigs
		float s6 = 1.0471976;
		float c6 = fract(a / s6) - 0.5;
		vec2 g = vec2(r * cos(c6 * s6), r * sin(c6 * s6)) / rad;
		float arm = smoothstep(0.035, 0.012, abs(g.y)) * step(g.x, 1.0);
		float tw1 = smoothstep(0.03, 0.01, abs(abs(g.y) - (g.x - 0.45) * 0.8)) * step(0.45, g.x) * step(g.x, 0.68);
		float tw2 = smoothstep(0.03, 0.01, abs(abs(g.y) - (g.x - 0.7) * 0.8)) * step(0.7, g.x) * step(g.x, 0.88);
		float hex = ln(r * cos(c6 * s6) - rad * 0.24, 0.03);
		return clamp(max(max(arm, hex), max(tw1, tw2)) * smoothstep(0.08, 0.14, r), 0.0, 1.0);
	} else if (kind == 8) {   // a compass star: four long points and four short ones
		float s8 = 0.7853982;
		float c8 = fract(a / s8 + 0.5) - 0.5;
		float big = step(0.5, fract(floor(a / s8 + 0.5) * 0.5));
		float len = mix(rad * 0.55, rad, 1.0 - big);
		float edge = r - len * (1.0 - abs(c8) * 2.0) * 1.0;
		return ln(edge, 0.04) * step(r, len) + ln(r - rad * 0.3, 0.025);
	}
	return ln(r - rad * (0.84 + 0.16 * (abs(cell - 0.5) * 4.0 - 1.0)), 0.045);   // zigzag ring
}

vec2 turn(vec2 p, float t) {
	return vec2(p.x * cos(t) - p.y * sin(t), p.x * sin(t) + p.y * cos(t));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float s = shape(turn(p, TIME * 0.35), 0.84);
	if (grand > 0.5) {
		s += 0.7 * shape(turn(p, -TIME * 0.6), 0.5);
	}
	s *= 0.82 + 0.18 * sin(TIME * 2.4);
	ALBEDO = mix(ink2.rgb, ink.rgb, clamp(length(p), 0.0, 1.0));
	ALPHA = clamp(s * power, 0.0, 1.0);
}
"""


## Dec 13 aura fix 3: an aura's floor emblem in a run (emblem()). wp is the floor round the
## hero in the world's own directions (the emblem is turned back as the hero turns), 1 = the
## plane's edge; +y is towards the camera (down the screen).
const EMBLEM := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform sampler2D pic : source_color, filter_linear_mipmap;
uniform float has_pic = 0.0;
uniform int kind = 0;
uniform float n = 6.0;
uniform float grade = 1.0;
uniform float power = 0.7;
uniform float half_size = 1.3;
uniform float squash = 1.27;
uniform float spin = 0.22;
uniform int mode = 0;   // 0 the floor emblem, 1 one stamp on the floor (a dash trail), 2 one facing the camera (a burst)
uniform float fade = 1.0;
const float R_IN = 0.70;
const float R_OUT = 0.985;
varying vec2 wp;

void vertex() {
	wp = (mat3(MODEL_MATRIX) * VERTEX).xz / half_size;
	if (mode == 2) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float star(vec2 p, float r, float k, float m) {   // (Inigo Quilez's star: k points, m sharpness)
	float an = 3.141593 / k;
	float en = 3.141593 / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(atan(p.x, -p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}

// A symbol's distance (inside < 0), q from -1 to 1 across its square, +y down the screen.
float sym(vec2 q) {
	if (kind == 0) {   // hexagon, hollow
		vec3 k = vec3(-0.866025, 0.5, 0.57735);
		vec2 h = abs(q);
		h -= 2.0 * min(dot(k.xy, h), 0.0) * k.xy;
		h -= vec2(clamp(h.x, -k.z * 0.75, k.z * 0.75), 0.75);
		return abs(length(h) * sign(h.y)) - 0.12;
	} else if (kind == 1) {
		return star(q, 0.9, 5.0, 2.4);
	} else if (kind == 2) {   // a spiral flame
		float r = length(q);
		float a = atan(q.y, q.x);
		float v = abs(fract(a / 6.283185 + r * 1.1) - 0.5) * 2.0 * 0.55;
		return max(v - 0.17, r - 0.9);
	} else if (kind == 3) {   // a dagger, point up
		vec2 b = q - vec2(0.0, -0.2);
		float blade = (abs(b.x) * 2.6 + abs(b.y)) * 0.38 - 0.27;
		float guard = box(q - vec2(0.0, 0.42), vec2(0.42, 0.08));
		float grip = box(q - vec2(0.0, 0.66), vec2(0.08, 0.2));
		return min(min(blade, guard), grip);
	} else if (kind == 4) {   // crescent moon
		return max(length(q) - 0.85, -(length(q - vec2(0.38, -0.22)) - 0.68));
	} else if (kind == 5) {   // three bubbles
		float a = abs(length(q - vec2(-0.3, 0.25)) - 0.5) - 0.1;
		float b = abs(length(q - vec2(0.45, -0.1)) - 0.36) - 0.09;
		float c = abs(length(q - vec2(0.05, -0.62)) - 0.24) - 0.08;
		return min(min(a, b), c);
	} else if (kind == 6) {   // a lightning bolt
		float d = seg(q, vec2(0.35, -0.92), vec2(-0.28, 0.06));
		d = min(d, seg(q, vec2(-0.28, 0.06), vec2(0.28, -0.02)));
		d = min(d, seg(q, vec2(0.28, -0.02), vec2(-0.32, 0.92)));
		return d - 0.13;
	} else if (kind == 7) {   // a snowflake
		float d = 9.0;
		for (int i = 0; i < 3; i++) {
			float t = float(i) * 1.047198 + 1.570796;
			vec2 u = vec2(cos(t), sin(t));
			d = min(d, seg(q, -u * 0.9, u * 0.9));
			vec2 v = vec2(-u.y, u.x);
			for (int s = -1; s <= 1; s += 2) {
				vec2 c = u * 0.52 * float(s);
				d = min(d, seg(q, c, c + (u * float(s) * 0.25 + v * 0.25)));
				d = min(d, seg(q, c, c + (u * float(s) * 0.25 - v * 0.25)));
			}
		}
		return d - 0.075;
	} else if (kind == 8) {
		return min(star(q, 0.95, 4.0, 3.2), star(q * mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)), 0.55, 4.0, 3.2));
	} else if (kind == 9) {   // a ringed planet
		float ball = length(q) - 0.46;
		vec2 t = q * mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94));
		float ring = abs(length(t * vec2(1.0, 2.8)) - 0.86) - 0.12;
		ring = max(ring, -(ball - 0.08) * step(0.0, -t.y));
		return min(ball, ring);
	} else if (kind == 10) {   // a cell's bars
		float frame = abs(box(q, vec2(0.68, 0.78)) - 0.06) - 0.07;
		float bars = abs(abs(q.x) - 0.24) - 0.07;
		bars = min(bars, abs(q.x) - 0.07);
		return min(frame, max(bars, abs(q.y) - 0.8));
	} else if (kind == 11) {   // a snow globe
		float glass = abs(length(q - vec2(0.0, -0.15)) - 0.66) - 0.09;
		float base = box(q - vec2(0.0, 0.7), vec2(0.6, 0.16));
		float flake = length(q - vec2(-0.2, -0.35)) - 0.11;
		return min(min(glass, base), flake);
	} else if (kind == 12) {   // a skull
		float head = length(q - vec2(0.0, -0.18)) - 0.66;
		float jaw = box(q - vec2(0.0, 0.45), vec2(0.36, 0.28));
		float d = min(head, jaw);
		d = max(d, -(length(vec2(abs(q.x) - 0.26, q.y + 0.1)) - 0.19));
		d = max(d, -box(vec2(abs(q.x) - 0.12, q.y - 0.62), vec2(0.04, 0.12)));
		return d;
	} else if (kind == 13) {   // a soul flame, tip up
		float body = length(q - vec2(0.0, 0.32)) - 0.5;
		float tip = (abs(q.x) * 1.9 + max(-(q.y - 0.3), 0.0) * 0.55) - 0.5;
		return max(min(body, max(tip, q.y - 0.32)), -q.y - 0.92);
	} else if (kind == 14) {   // a cloud
		float d = length(q - vec2(-0.38, 0.12)) - 0.36;
		d = min(d, length(q - vec2(0.06, -0.14)) - 0.48);
		d = min(d, length(q - vec2(0.44, 0.14)) - 0.34);
		return min(d, box(q - vec2(0.03, 0.32), vec2(0.72, 0.16)));
	} else if (kind == 16) {   // a crown
		float d = box(q - vec2(0.0, 0.52), vec2(0.74, 0.16));
		d = min(d, seg(q, vec2(-0.6, 0.4), vec2(-0.66, -0.42)) - 0.12);
		d = min(d, seg(q, vec2(0.0, 0.4), vec2(0.0, -0.62)) - 0.13);
		d = min(d, seg(q, vec2(0.6, 0.4), vec2(0.66, -0.42)) - 0.12);
		d = min(d, length(q - vec2(-0.66, -0.52)) - 0.13);
		d = min(d, length(q - vec2(0.0, -0.74)) - 0.14);
		d = min(d, length(q - vec2(0.66, -0.52)) - 0.13);
		return d;
	} else if (kind == 17) {   // a bone
		vec2 b = q * mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071));
		float d = box(b, vec2(0.6, 0.11));
		d = min(d, length(b - vec2(-0.66, 0.15)) - 0.2);
		d = min(d, length(b - vec2(-0.66, -0.15)) - 0.2);
		d = min(d, length(b - vec2(0.66, 0.15)) - 0.2);
		return min(d, length(b - vec2(0.66, -0.15)) - 0.2);
	}
	// 15: a paw
	float pad = length((q - vec2(0.0, 0.34)) * vec2(1.0, 1.25)) - 0.42;
	float t1 = length(q - vec2(-0.58, -0.12)) - 0.17;
	float t2 = length(q - vec2(-0.22, -0.5)) - 0.19;
	float t3 = length(q - vec2(0.22, -0.5)) - 0.19;
	float t4 = length(q - vec2(0.58, -0.12)) - 0.17;
	return min(pad, min(min(t1, t2), min(t3, t4)));
}

// One stamp, q from -1 to 1 across it: x its fill, y its rim, z its dark edge, w how light.
vec4 stamp(vec2 q) {
	if (has_pic > 0.5) {
		vec2 uv = q * 0.5 + 0.5;
		if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
			vec4 t = texture(pic, uv);
			float e = 0.06;
			float mn = min(min(texture(pic, uv + vec2(e, 0.0)).a, texture(pic, uv - vec2(e, 0.0)).a),
					min(texture(pic, uv + vec2(0.0, e)).a, texture(pic, uv - vec2(0.0, e)).a));
			float mx = max(max(texture(pic, uv + vec2(e * 2.0, 0.0)).a, texture(pic, uv - vec2(e * 2.0, 0.0)).a),
					max(texture(pic, uv + vec2(0.0, e * 2.0)).a, texture(pic, uv - vec2(0.0, e * 2.0)).a));
			return vec4(t.a, clamp(t.a - mn, 0.0, 1.0), max(mx, t.a), dot(t.rgb, vec3(0.3, 0.55, 0.15)));
		}
		return vec4(0.0, 0.0, 0.0, 0.5);
	}
	float d = sym(q);
	float fill = smoothstep(0.03, -0.03, d);
	return vec4(fill, smoothstep(0.09, 0.0, abs(d + 0.05)) * fill, smoothstep(0.26, 0.0, d), 0.4 + 0.6 * smoothstep(-0.25, 0.0, d));
}

void fragment() {
	vec3 lit = mix(ink.rgb, vec3(1.0), 0.35);
	if (mode != 0) {   // (Dec 13 aura fix 4: one stamp, a dash trail's print or a burst's)
		vec4 s1 = stamp(UV * 2.0 - 1.0);
		vec3 c1 = mix(ink.rgb * 0.85, mix(lit, vec3(1.0), 0.4), clamp(s1.w * 1.1 + s1.y * 0.6, 0.0, 1.0));
		float l1 = clamp(s1.x * 0.85 + s1.y * 0.5, 0.0, 1.0);
		float d1 = s1.z * 0.7 * (1.0 - l1);
		ALBEDO = mix(vec3(0.03, 0.025, 0.05), c1, l1 / max(l1 + d1, 0.001));
		ALPHA = clamp(max(l1, d1 * 0.5) * power * fade, 0.0, 1.0);
	} else {
	vec2 p = wp;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float mid = (R_IN + R_OUT) * 0.5;
	float band = R_OUT - R_IN;
	float stp = 6.2831853 / n;
	float turn = TIME * spin;
	float cell = floor((a - turn) / stp + 0.5);
	float ca = cell * stp + turn;
	vec2 c = vec2(cos(ca), sin(ca)) * mid;
	float sz = band * 0.8;
	vec2 q = (p - c) / sz;
	q.y /= squash;
	// the stamp: a picture (its own shape, in the aura's light) or a symbol
	vec4 st = stamp(q);
	float fill = st.x;
	float rim = st.y;
	float shade = st.z;
	float lum = st.w;
	// the band's two thin rings (the inner one from grade 2), fainter behind the stamps
	float ro = smoothstep(0.02, 0.007, abs(r - R_OUT));
	float ri = smoothstep(0.014, 0.005, abs(r - R_IN)) * step(1.5, grade);
	float gap = smoothstep(0.32, 0.48, abs(fract((a - turn) / stp + 0.5) - 0.5) * 2.0);
	float ring = max(ro, ri) * (0.7 + 0.3 * gap);
	float ring_sh = max(smoothstep(0.05, 0.0, abs(r - R_OUT)), step(1.5, grade) * smoothstep(0.04, 0.0, abs(r - R_IN)));
	// grade 4: a light running round the outer ring, in the second colour
	float glint = step(3.5, grade) * smoothstep(0.1, 0.0, abs(fract((a + TIME * 0.9) / 6.2831853) - 0.5)) * ro;
	vec3 col_stamp = mix(ink.rgb * 0.85, mix(lit, vec3(1.0), 0.4), clamp(lum * 1.1 + rim * 0.6, 0.0, 1.0));
	float stamp = clamp(fill * 0.78 + rim * 0.5, 0.0, 1.0);
	float pulse = 0.88 + 0.12 * sin(TIME * 2.0 + cell * 1.7);
	float line = max(stamp * pulse, ring * 0.85);
	vec3 col = mix(lit, col_stamp, step(ring * 0.85, stamp * pulse));
	col = mix(col, mix(ink2.rgb, vec3(1.0), 0.3), glint);
	float plate = smoothstep(R_IN - 0.01, R_IN + 0.02, r) * smoothstep(R_OUT + 0.01, R_OUT - 0.02, r);
	float dark = max(max(shade * 0.75, ring_sh * 0.6), plate * 0.28) * (1.0 - line);
	ALBEDO = mix(mix(vec3(0.03, 0.025, 0.05), ink.rgb * 0.22, plate * (1.0 - shade)), col, line / max(line + dark, 0.001));
	ALPHA = clamp(max(line, dark * 0.5) * power, 0.0, 1.0) * smoothstep(1.0, 0.985, r);
	}
}
"""

const WAVE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform float power = 1.0;
uniform int rings = 1;
uniform float reach = 0.95;

float one(float r, float ph) {
	float at = mix(0.16, reach, ph);
	float d = r - at;
	// a sharp leading edge and a soft tail behind it
	float body = smoothstep(0.03, 0.0, d) * (0.35 * smoothstep(-0.3, 0.0, d) + 0.65 * smoothstep(-0.06, 0.0, d));
	return body * pow(1.0 - ph, 0.8) * smoothstep(0.0, 0.1, ph);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ph = fract(TIME * 0.42);
	float a = one(r, ph);
	vec3 c = mix(ink2.rgb, ink.rgb, ph);
	if (rings > 1) {
		float ph2 = fract(TIME * 0.42 + 0.5);
		float a2 = one(r, ph2);
		c = mix(c, mix(ink2.rgb, ink.rgb, ph2), a2 / max(a + a2, 0.001));
		a += a2;
	}
	ALBEDO = c;
	ALPHA = clamp(a * power, 0.0, 1.0);
}
"""

const ORB := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 orbit = vec3(0.9, 1.0, 0.0);   // radius, height, phase
uniform float speed = 2.0;
uniform float size = 0.2;
varying float tail;

void vertex() {
	float a = TIME * speed + orbit.z;
	vec3 dir = vec3(cos(a), 0.0, sin(a));
	vec3 back = vec3(sin(a), 0.0, -cos(a));   // where it came from
	// The ball, drawn out behind into a tail.
	float behind = max(0.0, dot(normalize(VERTEX + vec3(0.0001)), back));
	tail = behind;
	vec3 v = VERTEX * size + back * behind * behind * size * 2.2;
	VERTEX = v + dir * orbit.x + vec3(0.0, orbit.y + sin(a * 1.7) * 0.16, 0.0);
}

void fragment() {
	float f = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = mix(col.rgb, vec3(1.0), f * f * 0.7 * (1.0 - tail));
	ALPHA = clamp(f * 1.25 * (1.0 - tail * 0.55), 0.0, 1.0);
}
"""

const BURST := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform float power = 0.35;
uniform float reach = 0.95;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) / reach;
	float ang = atan(p.y, p.x + 1e-5);
	float long_rays = pow(abs(sin(ang * 6.0 + TIME * 0.35)), 10.0);
	float short_rays = pow(abs(sin(ang * 6.0 + 0.26 - TIME * 0.5)), 16.0) * step(r, 0.72);
	float fall = smoothstep(1.0, 0.3, r) * smoothstep(0.2, 0.34, r);
	float a = (long_rays + short_rays * 0.7) * fall * (0.8 + 0.2 * sin(TIME * 2.0));
	ALBEDO = mix(ink2.rgb, ink.rgb, clamp(r, 0.0, 1.0));
	ALPHA = clamp(a * power, 0.0, 1.0);
}
"""

const SHELL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform float power = 1.0;
uniform int kind = 0;
""" + NOISE + """
void fragment() {
	// Bright where the column turns away from the eye (its edges), faint where it faces it,
	// so the hero inside is never covered.
	float fres = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 1.5);
	float y = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);   // 0 at the floor, 1 at the top
	float t = TIME;
	float a = 0.0;
	if (kind == 0) {
		float n = vnoise2(vec2(UV.x * 12.0, y * 3.2 - t * 1.5), 12.0) * 0.6 + vnoise2(vec2(UV.x * 24.0, y * 6.5 - t * 2.4), 24.0) * 0.4;
		a = smoothstep(0.3, 0.75, n + (1.0 - y) * 0.42) * (1.0 - smoothstep(0.35, 1.0, y + (1.0 - n) * 0.45));
	} else if (kind == 2) {
		// Starlight: thin streaks of light climbing the column, each at its own pace.
		float n = 18.0;
		float id = floor(UV.x * n);
		float across = pow(1.0 - abs(fract(UV.x * n) - 0.5) * 2.0, 2.0);
		float sp = 0.35 + 0.5 * hash2(vec2(id, 5.0));
		float s = fract(y * 1.1 - t * sp + hash2(vec2(id, 9.0)));
		float on = step(0.22, hash2(vec2(id, 2.0)));
		a = across * pow(s, 4.0) * on * 2.6 * (1.0 - smoothstep(0.55, 1.0, y));
		a += vnoise2(vec2(UV.x * 12.0, y * 3.0 - t * 0.6), 12.0) * 0.3 * (1.0 - y);
	} else if (kind == 4) {
		// Chevrons: arrowheads of light climbing the column one after another.
		// (Version 177: arrowheads of light, one above another. Flat hoops showed as short
		// bars either side of the hero.)
		float zig = abs(fract(UV.x * 6.0) - 0.5) * 0.5;
		float h = pow(0.5 + 0.5 * sin((y * 2.2 - zig - t * 0.7) * 6.2831853), 5.0);
		float n = vnoise2(vec2(UV.x * 12.0, y * 3.0 - t * 0.5), 12.0);
		a = (h * 1.0 + n * 0.18) * (1.0 - smoothstep(0.5, 1.0, y));
	} else if (kind == 5) {
		// Polar Night: the northern lights hanging round the hero, curtains of light with
		// fine rays in them, folding and drifting slowly round.
		float fold = vnoise2(vec2(UV.x * 8.0 + t * 0.15, t * 0.3), 8.0);
		float hang = 0.35 + 0.45 * fold;
		float rays = 0.5 + 0.5 * sin(UV.x * 6.2831853 * 26.0 + fold * 8.0 + t * 0.6);
		a = smoothstep(hang - 0.25, hang, y) * (1.0 - smoothstep(hang + 0.05, hang + 0.45, y)) * (0.45 + 0.75 * rays) * (0.5 + fold);
	} else if (kind == 6) {
		// Snow Globe: snow swirling round inside the glass, flecks riding a slow spiral.
		vec2 sp = vec2(UV.x * 14.0 - t * 0.35, y * 7.0 + t * 0.5 + UV.x * 3.0);
		vec2 cell = floor(sp);
		vec2 f = fract(sp) - 0.5;
		float h = hash2(vec2(mod(cell.x, 14.0), cell.y));
		float fleck = smoothstep(0.2, 0.08, length(f + (vec2(hash2(cell + 3.1), hash2(cell + 7.7)) - 0.5) * 0.5)) * step(0.45, h);
		a = fleck * 1.6 * (1.0 - smoothstep(0.6, 1.0, y)) + vnoise2(vec2(UV.x * 10.0 - t * 0.3, y * 2.5), 10.0) * 0.12 * (1.0 - y);
	} else if (kind == 3) {
		// Storm: forks of lightning jumping up the column.
		float tick = floor(t * 9.0);
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float live = step(0.55, hash2(vec2(fi * 3.7, floor(t * 3.0 + fi * 0.37))));
			float xb = (fi + 0.5) / 4.0 + (vnoise2(vec2(y * 9.0 + fi * 13.0, tick), 64.0) - 0.5) * 0.11;
			float dx = abs(fract(UV.x - xb + 0.5) - 0.5);
			a += (smoothstep(0.012, 0.0, dx) + smoothstep(0.05, 0.0, dx) * 0.3) * live;
		}
		a = a * (1.0 - smoothstep(0.5, 1.0, y)) + vnoise2(vec2(UV.x * 12.0, y * 3.0 - t), 12.0) * 0.14 * (1.0 - y);
	} else {
		float band = pow(0.5 + 0.5 * sin((UV.x * 3.0 + y * 1.6) * 6.2831853 - t * 2.2), 5.0);
		float n = vnoise2(vec2(UV.x * 16.0, y * 4.0 - t * 0.8), 16.0);
		a = (band * 0.85 + n * 0.25) * (1.0 - smoothstep(0.45, 1.0, y));
	}
	a *= smoothstep(0.0, 0.06, y);
	vec3 c = mix(ink.rgb, ink2.rgb, clamp(y * 1.3, 0.0, 1.0));
	// (As alpha, not as a darker colour: on the pedestal's see-through picture a black pixel
	// with full alpha would paint a dark box behind the hero.)
	ALBEDO = c;
	ALPHA = clamp(a * (0.28 + 0.9 * fres) * power * 1.9, 0.0, 1.0);
}
"""

const WEAPON := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform int finish = 0;
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 book : source_color = vec4(0.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float painted = 0.0;
const float STEEL_FROM = 0.35;
const float STEEL_FACE = 0.42;
varying vec3 mpos;

void vertex() {
	mpos = VERTEX;
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float twinkle(vec3 p, float rare, float speed) {
	vec3 cell = floor(p);
	float h = hash3(cell);
	float d = length(fract(p) - 0.5);
	return step(1.0 - rare, h) * (1.0 - smoothstep(0.0, 0.26, d)) * (0.45 + 0.55 * sin(TIME * speed + h * 40.0));
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	// A gleam running along the weapon every couple of seconds.
	float along = mpos.y + mpos.z * 0.6 + mpos.x * 0.3;
	float sweep = pow(max(0.0, sin(along * 2.2 - TIME * 2.6)), 36.0);
	vec3 al = c;
	vec3 em = vec3(0.0);
	float ro = rough;
	float me = metal;
	if (finish == 1) {
		// Gilded: polished gold, a warm edge and a white gleam.
		al = mix(vec3(0.6, 0.36, 0.08), vec3(1.0, 0.84, 0.4), smoothstep(0.1, 0.75, lum));
		me = 0.75;
		ro = 0.24;
		em = vec3(1.0, 0.72, 0.26) * (0.16 + edge * 0.7) + vec3(1.0, 0.96, 0.8) * (sweep * 1.1 + twinkle(mpos * 7.0 + floor(TIME * 2.0) * 0.31, 0.07, 6.0) * 2.0);
	} else if (finish == 2) {
		// Frostforged: clear blue ice, cut in facets, frost light at the edges and glints.
		vec3 r = mpos * 5.0;
		float facet = abs(fract(r.x + r.y * 0.57) - 0.5) + abs(fract(r.y - r.z * 0.57) - 0.5);
		float line = 1.0 - smoothstep(0.03, 0.1, abs(facet - 0.5));
		al = mix(vec3(0.1, 0.32, 0.72), vec3(0.5, 0.8, 0.98), smoothstep(0.1, 0.75, lum));
		al = mix(al, vec3(0.9, 0.98, 1.0), line * 0.5);
		me = 0.25;
		ro = 0.14;
		em = vec3(0.2, 0.6, 1.0) * (0.08 + edge * 0.55 + line * 0.3) + vec3(1.0) * (twinkle(mpos * 9.0 + floor(TIME * 2.0) * 0.37, 0.09, 6.0) * 2.0 + sweep * 0.5);
	} else if (finish == 3) {
		// Emberforged: black iron split by cracks of molten light that breathe.
		float n = vnoise(mpos * 4.2) * 0.65 + vnoise(mpos * 9.0 + 4.0) * 0.35;
		float dn = abs(n - 0.5);
		float crack = 1.0 - smoothstep(0.008, 0.035, dn);
		float core = 1.0 - smoothstep(0.0, 0.012, dn);
		float heat = 1.0 - smoothstep(0.03, 0.16, dn);
		float pulse = 0.7 + 0.3 * sin(TIME * 2.4 + along * 3.0);
		al = mix(vec3(0.06, 0.045, 0.05), vec3(0.3, 0.22, 0.2), lum);
		al = mix(al, vec3(0.95, 0.42, 0.06), crack * 0.85);
		me = 0.55;
		ro = 0.38;
		em = vec3(1.0, 0.45, 0.06) * (crack * 1.3 * pulse + heat * 0.22 + edge * 0.5) + vec3(1.0, 0.8, 0.35) * (core * 1.2 * pulse + sweep * 0.5);
	} else if (finish == 4) {
		// Voidsteel: night-violet metal with stars inside it and a violet edge.
		float n = vnoise(mpos * 2.4 + vec3(TIME * 0.08, 0.0, 0.0));
		vec3 neb = mix(vec3(0.3, 0.12, 0.6), vec3(0.12, 0.4, 0.8), n);
		float st = twinkle(mpos * 8.0, 0.2, 3.0) + twinkle(mpos * 13.0 + 3.1, 0.12, 4.5) * 0.7;
		al = mix(vec3(0.05, 0.03, 0.12), vec3(0.3, 0.17, 0.52), lum) + neb * 0.2;
		me = 0.5;
		ro = 0.26;
		em = neb * 0.3 + vec3(0.62, 0.34, 1.0) * edge * 1.1 + vec3(1.0, 0.95, 0.9) * st * 2.6 + vec3(0.8, 0.6, 1.0) * sweep * 0.6;
	}
	else if (finish == 5) {
		// The Crypt King's arms: obsidian with a broad gold edge, and teal soul fire that
		// climbs the weapon in tongues.
		float fire = vnoise(vec3(mpos.x * 5.0, along * 3.0 - TIME * 2.2, mpos.z * 5.0));
		// (v201: the fire only licks the edges; the body is opaque obsidian. Teal all over
		// read as ice or glass.)
		// (v202: a teal band just inside the gold rim, so it never lands on the gold and muddies it.)
		float tongue = smoothstep(0.42, 0.7, fire) * smoothstep(0.15, 0.35, edge) * (1.0 - smoothstep(0.4, 0.6, edge));
		al = mix(vec3(0.08, 0.08, 0.12), vec3(0.26, 0.24, 0.32), lum);
		al = mix(al, vec3(1.0, 0.8, 0.3), smoothstep(0.25, 0.6, edge));
		al = mix(al, vec3(0.1, 0.75, 0.6), tongue * 0.45);
		me = 0.6;
		ro = 0.25;
		em = vec3(1.0, 0.74, 0.24) * smoothstep(0.2, 0.7, edge) * 0.9 + vec3(0.1, 1.0, 0.78) * tongue * 0.8 + vec3(0.8, 1.0, 0.95) * sweep * 0.7;
	}
	if (book.a > 0.5 && finish == 0) {
		// The Mage's spellbook: a leather cover in the outfit's colour (it was always pink),
		// and bright pages with lines of glowing writing moving across them.
		float pink = step(c.g * 1.35, c.r) * step(c.g * 1.05, c.b);
		al = mix(al, book.rgb * (0.45 + lum * 0.9), pink);
		float page = smoothstep(0.72, 0.86, lum) * (1.0 - pink);
		float lines = step(0.55, fract(mpos.y * 22.0 + mpos.x * 3.0)) * step(0.25, fract(mpos.x * 9.0 + mpos.z * 9.0 - TIME * 0.35));
		vec3 ink = glow.a > 0.5 ? glow.rgb : vec3(0.55, 0.8, 1.0);
		em += page * (ink * (0.35 + 0.25 * sin(TIME * 2.0)) + ink * lines * 0.9);
	}
	if (finish == 0) {
		// Version 669 (review of 633, art: "the heroes are a different art set from the
		// sculpts"): a plain weapon was one flat self-lit grey, like a toy beside the
		// sculpts' worn iron. Light painted in from above, crypt grime in blotches and fine
		// scratches running along it; still lit at the edges, so it stands out from the floor.
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float up = smoothstep(-0.5, 0.9, nw.y);
		if (painted > 0.5) {
		// Version 718: a sculpted weapon (HeroSculpt.WEAPONS) brings its own painted wear,
		// steel and gold: no grime, scratches or steel of ours over it, only a soft light
		// from above, a lit edge so it stands out from the floor, and the gleam.
		al = c * mix(0.78, 1.08, up);
		em += c * (0.07 + edge * 0.38) + vec3(1.0, 0.97, 0.9) * sweep * 0.25;
		} else {
		al = al * mix(vec3(0.55, 0.52, 0.6), vec3(1.06, 1.03, 0.96), up);
		al *= 1.0 - 0.3 * smoothstep(0.45, 0.85, vnoise(mpos * 3.0 + vec3(2.0)));
		al *= 0.86 + 0.22 * vnoise(mpos * vec3(40.0, 6.0, 40.0));
		// Version 716 (review fix 2: "the weapon is a flat, untextured grey block, and it is
		// the biggest shape in the picture"): its pale grey is polished steel now, not grey
		// paint. A face turned to us is dark with the crypt it mirrors and brightens toward its
		// edges into a cold bevel; a cooler tint and a tighter shine; and the steel no longer
		// lights itself (that self-light made a white block of it under the title's lamps).
		float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
		float steel = smoothstep(STEEL_FROM, STEEL_FROM + 0.2, lum) * (1.0 - smoothstep(0.08, 0.16, sat));
		float bevel = smoothstep(0.04, 0.45, edge);
		vec3 st = vec3(0.74, 0.79, 0.86) * lum * mix(STEEL_FACE, 0.85, bevel) * mix(0.8, 1.1, up);
		al = mix(al, st, steel);
		ro = mix(ro, 0.28, steel);
		me = mix(me, 0.4, steel);
		// (Dec 20 review of 19q, outside critic: Bjorn's blade and Sir Bram's sword still
		// "blow out to a shapeless white glow" seen edge-on: the lit edge and bevel are calmer.)
		// (19s, re-review: still "a white smear that hides the legs" edge-on: an edge-on blade
		// is all bevel, so the bevel's light is capped and the lit edge is a thin line.)
		em += c * (0.04 + edge * edge * 0.2) * (1.0 - steel * 0.65) + vec3(1.0, 0.97, 0.9) * sweep * 0.2;
		em += vec3(0.75, 0.85, 1.0) * steel * bevel * bevel * 0.06;
		}
	}
	if (glow.a > 0.5) {
		// The Glow worn: its colour at the weapon's edges and in the gleam.
		// (A forged or gilded weapon keeps its own colours: the Glow is only a thin line
		// at its very edge. Version 175: it turned frost weapons white and void ones green.)
		// (Dec 20 second look-over, outside critic: "Bjorn's axe shows as a white edge-on
		// blade up to his beard, Sir Bram a white blob over his sword arm, Quill's staff a
		// mint blob over her chest": seen edge-on the whole weapon is edge, and the bloom
		// blew it out to white. Two thirds as strong: still the Glow's colour, not white.)
		if (finish == 0) {
			em += glow.rgb * (0.04 + edge * edge * 0.3 + sweep * 0.45);
		} else {
			em += glow.rgb * edge * edge * 0.3;
		}
	}
	ALBEDO = al;
	ROUGHNESS = ro;
	METALLIC = me;
	EMISSION = em;
}
"""
