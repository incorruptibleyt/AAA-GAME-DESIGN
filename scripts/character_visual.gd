class_name CharacterVisual
extends Node3D
## The look of a character. Uses the KayKit model (and its animations) when one has been
## uploaded; otherwise builds a stylised placeholder from simple shapes and animates it in
## code. Gameplay scripts only call set_moving / attack / hit / die, so they work either way.

## Animation names to try for each action, best first (KayKit naming).
const ANIMS := {
	"idle": ["Idle", "Idle_A", "Unarmed_Idle"],
	"run": ["Running_A", "Running_B", "Run", "Walking_A"],
	"attack": ["1H_Ranged_Shoot", "2H_Ranged_Shoot", "1H_Melee_Attack_Chop", "Unarmed_Melee_Attack_Punch_A", "Attack"],
	"cast": ["Spellcast_Shoot", "Spellcasting", "Spellcast_Long"],
	"hit": ["Hit_A", "Hit_B", "Hit"],
	"death": ["Death_C_Skeletons", "Death_A", "Death_B", "Death"],
}

var _model: Node3D
var _anim: AnimationPlayer
var _anim_names := {}
var _sculpt_body := false   # (body borrows a KayKit player: one sculpted skin)
var _moving := false
var _bob := 0.0
var _punch := 0.0
var _dead := false
var _flash := 0.0
var _last_flash_ms := -100000
var _meshes: Array[GeometryInstance3D] = []
## Version 354: an outfit's own solid parts (meta "mark", OutfitShapes): they keep their
## colours, but count as the hero for the see-through silhouette. (A long mantle covered the
## hero's body, so the silhouette drew the body through it, a ghost over the cape.)
var _marked: Array[GeometryInstance3D] = []
static var _flash_mat: Material
static var _soft_flash_mat: Material
## Version 443 (road to 9.5, rebuild 4, "hits land"): the first blink of every hit is a
## white pop over the whole body (POP_TIME), then the hot edge fades out as before.
static var _pop_mat: Material
static var _soft_pop_mat: Material
static var _thin_hit_mat: Material
static var _thin_pop_mat: Material   # (v554: a see-through skeleton's white-hot blink)
static var _warm_pop_mat: Material
static var _warm_flash_mat: Material
const POP_TIME := 0.22   # (v534, review of 519 fix 6: the whole-body pop holds most of the flash) (v493: 0.16, then 0.11) (v453, review of 446 fix 7: was 0.05, missed in most stills)
var _popping := false
## Version 545 (review of 539, fix 3, "a white-hot flash, then the floor-coloured one"): the
## first blink of a skeleton's pop is white-hot inside its dark edge, then the warm pop.
const WHITE_TIME := 0.12   # (v554, review of 552 fix 1: 0.08 showed in no robot still)
var _white_hot := false
## Version 670 (12-critic review of 662, fix 1: "whole body white for 2 frames"; "a struck
## mummy's body doesn't change shape or colour"): the first two frames of a skeleton's hit
## paint its whole body solid white inside a thin dark line, so the blow reads at a glance on
## any floor and under any skin; then the white-hot and warm pop as before.
const SOLID_TIME := 0.07
var _solid_white := false
## Version 697 (12-critic review of 686, fix 3, "a hit-react rebuild: 1 white frame plus 2
## frames of rim"; "the flash is flat white over the whole body, so a mummy becomes a white
## blob"; "the flash then fades through orange to gold, which reads as a recolour"): a
## skeleton's hit is one solid white frame, then its edge alone lights white for a few frames
## while the body keeps its own look, and it is over (no warm pop or gold fade after). A
## special's blow rims the body in the hero's shot colour, held longer.
const HIT_SOLID := 0.07   # (v724, review of 708 fix 4: about two frames; 0.04 was one at 30 fps, missed in most stills)
const RIM_TIME := 0.17
const SPECIAL_RIM_TIME := 0.3
const RIM_WHITE := Color(1.0, 0.86, 0.58)   # (745 review fix 2: warm, not paper white)
var _rim_hit := false   # a plain skeleton's (or an elite's) hit: solid frame, then the rim
var _rim_col := RIM_WHITE
var _flash_len := 0.3
static var _solid_mat: ShaderMaterial
## (Version 683 lit a skeleton a special hit white-hot, yellow, then orange, like forge iron;
## the 12-critic review of 686 saw "six bodies fused into one white paper heap". Version 697:
## the white frame, then a rim in the hero's shot colour: _special_hot.)
var _special_hot := false
## Bosses take many hits a second, so theirs is a soft glow, less often (see hit()).
var soft_flash := false
const FOE_CHIN := deg_to_rad(30.0)
var foe := false   # (v439: any undead body, for the plain skeletons' chin lift)
## Version 213: the hero's hit flash is a red glow (HERO_FLASH), not white.
var hero_flash := false
static var _hero_flash_mat: ShaderMaterial
var _tint_mat: Material
static var _rim_shader: Shader
## A dark cartoon outline (High graphics) around the hero and the bosses, so they stand
## out from the floor. It is drawn as part of the overlay, ahead of the tint or flash. Plain
## skeletons don't get one: drawing every skeleton twice cost a Galaxy S23 Ultra a quarter
## of its frame rate in version 91 (see actor.gd), and the brighter rooms make them read.
static var outlines := true
## Set before build(): this character gets the outline.
var outline_me := false
## Version 436 (re-review of v428, fix 8): an elite's outline in its kind's colour (alpha 0
## for the plain dark ink). Set with outline_me, then set_rim or set_tint to redraw.
var line_ink := Color(0, 0, 0, 0)
## v596: an elite's kind colour for its hit flash and faded edge (alpha 0 = a plain skeleton).
var hit_ink := Color(0, 0, 0, 0)
static var _outline_shader: Shader
const OUTLINE_INK := Color(0.07, 0.035, 0.1)
## Outline width as a share of the screen height (about 3 pixels on a 1200-pixel screen).
const OUTLINE_WIDTH := 0.0026
var _outlined := {}
## Only the biggest parts get the outline (body, head, hat, big weapon): they make the
## silhouette, and small pieces would cost an extra draw each for no visible line.
const OUTLINE_PARTS := 5
var _outline_set := {}
## Version 305 (Supercell review fix 3): the hero in a run wears a bright line in the
## heroes' own colour instead of the dark ink, on every graphics setting, so a blue Rogue on
## the blue Abyss or a purple Mage among purple elites is still found at a glance (a Master
## aura keeps its own colours). Only the hero, so it costs one character's few extra draws.
var team_line := false
const TEAM_INK := Color(0.72, 0.96, 1.0)
const TEAM_WIDTH := 0.0052   # v336: was 0.004, lost on busy floors
const TEAM_WIDTH_RUN := 0.0064   # v437: thicker, in the hero's own colour (hero_ink)


## The hero's "this is you" colour for lines and rings.
## Version 442 (road to 9.5, rebuild 3): one colour for every hero, a hot lime no place or
## boss wears (the hero's own hue lost a purple Mage among the Crystal Tyrant's
## purple crystals and a blue Rogue on the blue Abyss). `c` is kept for callers.
const YOU := Color(0.55, 1.0, 0.2)
static func hero_ink(_c: Color) -> Color:
	return YOU
## Version 305: while the hero can't be hurt after a hit, they flicker pale instead of
## vanishing (the blink used to hide the whole model, leaving only a dark ring).
var _blink_off := false
static var _blink_mat: ShaderMaterial
## Version 296 (deep review fix 4): the hero is drawn again wherever something stands in
## front of them (a boss, a crowd, a pillar), as a bright see-through silhouette, so the
## player never loses their hero. It only shows where the hero is hidden (a
## test through a stencil mark, see _with_xray).
var xray := false
## Hard-pass fix 1b (the slowest phones): the silhouette's passes (three more draws of each
## piece of the hero, every frame) are drawn only while something may stand between the
## hero and the camera (Hero watches for that, a little ahead of time, see Hero._hide_watch).
var xray_live := true

func set_xray_live(on: bool) -> void:
	if xray_live == on:
		return
	xray_live = on
	if xray:
		_set_flash(_flash > 0.0)
## The colour of that silhouette: the hero's own (ring) colour (version 401).
var xray_color := Color(0.4, 0.95, 1.0)
## Its edge colour, when the body colour isn't the ring's (the Knight: silver, gold edge).
var xray_rim := Color(0, 0, 0, 0)
static var _xray_mat: ShaderMaterial
static var _xray_mark: ShaderMaterial
static var _edge_shader: Shader
const XRAY_COL := Color(0.4, 0.95, 1.0)
var _xrayed := {}
## (Dec 13 aura review, 8 critics and Jesse: "I don't really like the outline around the
## heroes". An aura no longer draws its coloured outline round the hero: in a run it was most
## of what was seen, it traced the face and armour too, and 43 auras read as colour swaps of
## one line. The hero keeps the same dark line with or without an aura; the aura is its
## shapes, light and trail.)


## look: {key, height, body, accent, eyes, hat, horns, crown, hood, helmet, shield, bow, bomb, tint, rim,
## overlay, hide}
func build(look: Dictionary) -> void:
	var scene := FoeSculpt.base(look.get("sculpt", ""), look.get("key", ""))   # (v533, foe_sculpt.gd)
	if scene == null:
		scene = Art.get_model(look.get("key", ""))
	if scene:
		_model = scene.instantiate() as Node3D
		Art.bind_skins(_model)
		add_child(_model)
		Art.fit_height(_model, look.height)
		_model.rotation.y = PI   # KayKit models face +Z; our "forward" is -Z
		_anim = _find_anim(_model)
		if _anim == null and scene != Art.get_model(look.get("key", "")):
			# Version 561: a sculpted body file has no animations of its own (the robot found
			# every sculpted minion, warrior and mage standing frozen since v533): it borrows
			# the KayKit body's player, whose tracks (Rig/Skeleton3D:bone) fit the same rig.
			_anim = _borrow_anim(str(look.get("key", "")))
			if _anim:
				_model.add_child(_anim)
				_sculpt_body = true
		_dress_model(look)
		if _anim:
			for action in ANIMS:
				var names: Array = ANIMS[action]
				if action == "attack" and look.has("attack_anim"):
					names = [look.attack_anim] + names
				for n in names:
					# (Movement strips, Dec 11: KayKit's Death_C_Skeletons throws the left arm and
					# right leg off the body, which suits a body built of loose bones but tears a
					# sculpt's one skin: coats ripped into shards, legs pulled into long planks.
					# A sculpted body falls whole with Death_A.)
					if _sculpt_body and n == "Death_C_Skeletons":
						continue
					if _anim.has_animation(n):
						_anim_names[action] = n
						break
			for loop_action in ["idle", "run"]:
				if _anim_names.has(loop_action):
					var a := _anim.get_animation(_anim_names[loop_action])
					a.loop_mode = Animation.LOOP_LINEAR
	else:
		_model = _placeholder(look)
	_collect_meshes(_model)
	if scene and not look.has("style") and not look.get("keep_parts", false):
		_join_parts()
	if look.has("overlay"):
		# A ready-made material drawn over the whole model (the Cinder Skeleton's charring).
		_tint_mat = look.overlay
		_body_overlay = true
	elif look.has("tint"):
		# A coloured glow over the whole model, so look-alike skeletons stand apart.
		_tint_mat = U.unlit(look.tint)
		_tint_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	elif look.has("rim"):
		_tint_mat = rim_material(look.rim, float(look.get("rim_power", 2.2)), look.get("rim2", look.rim))
	_set_flash(false)
	_play("idle")


var _rim_alpha := -1.0

## Version 501 (review of 499, fix 2, "hero never lost, part 2"): in a run the hero wears a
## warm white-gold light round their edges, a colour no floor, skeleton or elite uses, so in
## a pile the hero is the brightest thing there (their own ring colour and the lime line
## stay). One material per hero: you_rim_k() sets how strong, brighter in a crowd.
const YOU_RIM := Color(1.0, 0.9, 0.62)
## v715: with the lime line gone it is the hero's mark, so it is a little wider and stronger, alone and
## in a crowd (was 0.8 and 1.25, power 1.7).
## (766 review fix 2, "the hero turns pale white or pink in specials and crowds": at 1.35 and
## power 1.55 in a crowd, 1.9 and 1.3 in a special, the added light covered half the body and
## every thin blade, and Sir Bram's helm and Bjorn's axe went white): a thinner, softer line now,
## still the brightest edge on the screen, the hero's own colours inside it.
## (Round-3 review fix 4, "the hero is lost when a pack or an elite stands on them": in a crowd
## 1.1, was 0.95; the 766 washes came at 1.35 and a wider power.)
const YOU_RIM_K := Vector2(0.7, 1.1)
const YOU_RIM_POWER := 2.4
## (745 review fix 1) The edge during the hero's own special: strength, power (lower = wider).
const STAR_RIM := Vector2(1.05, 2.1)
## Round-2 fix 5: the edge's colour and width at a full chain (ChainSpine.EMBER).
const CHAIN_RIM := Color(1.0, 0.56, 0.22)
const CHAIN_RIM_POWER := 1.9
var _you_rim: ShaderMaterial
var _you_rimmed := {}

func _with_you_rim(inner: Material) -> Material:
	if _you_rim == null:
		_you_rim = rim_material(Color(YOU_RIM, YOU_RIM_K.x), YOU_RIM_POWER)
		# (745 review fix 1: drawn after the sparks, glows and shot trails, so the hero's
		# edge reads through their own special's effects; still hidden by solid things,
		# where the see-through ghost takes over)
		_you_rim.render_priority = 20
	if not _you_rimmed.has(inner):
		var m: Material = inner.duplicate()
		var last := m
		while last.next_pass != null:
			last.next_pass = last.next_pass.duplicate()
			last = last.next_pass
		last.next_pass = _you_rim
		_you_rimmed[inner] = m
	return _you_rimmed[inner]


## Jan 2 2027 (fix 8 of the build 1002 review, "the hero still gets lost under boss effects":
## the Mage under the Lich's stars, the Rogue under the Forgemaster's gear marks; Jesse's pick,
## no outline): in a run the hero's own colours are drawn once more, half see-through, after
## the boss's clouds, sparks and floor marks (render priority ON_TOP_PRIORITY, under the warm
## edge at 20), so the hero shows through them. Over the hero alone it lands on the same
## colours in the same light and changes nothing. Depth-tested: a wall or a boss in front
## still hides the hero, where the see-through figure takes over.
const ON_TOP_ALPHA := 0.55
const ON_TOP_PRIORITY := 19
static var _on_top_shader: Shader

## Puts the pass after each of `m`'s own materials once (a copy, marked, so a material swapped in
## later by a dye or an outfit gets its own), and shows it or not (its strength, 0 = hidden).
func _on_top(m: MeshInstance3D, show: bool) -> void:
	if m.mesh == null or m.material_override != null:
		return
	for i in m.mesh.get_surface_count():
		var cur := m.get_active_material(i)
		var base := cur as BaseMaterial3D
		if base == null:
			continue
		var top: ShaderMaterial = base.next_pass as ShaderMaterial if base.has_meta("on_top") else null
		if top == null:
			if base.next_pass != null or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue   # (a glass or glowing piece, or one that draws more already)
			var own := base.duplicate() as BaseMaterial3D
			top = _on_top_material(base.albedo_texture, Color(base.albedo_color, 1.0))
			own.next_pass = top
			own.set_meta("on_top", true)
			m.set_surface_override_material(i, own)
		top.set_shader_parameter("k", ON_TOP_ALPHA if show else 0.0)


static func _on_top_material(tex: Texture2D, tint: Color) -> ShaderMaterial:
	if _on_top_shader == null:
		_on_top_shader = Shader.new()
		_on_top_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float has_tex = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float k = 0.55;
void fragment() {
	vec3 own = has_tex > 0.5 ? texture(tex, UV).rgb : vec3(1.0);
	ALBEDO = own * tint.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	ALPHA = k;
}
"""
	var top := ShaderMaterial.new()
	top.shader = _on_top_shader
	top.render_priority = ON_TOP_PRIORITY
	if tex != null:
		top.set_shader_parameter("tex", tex)
		top.set_shader_parameter("has_tex", 1.0)
	top.set_shader_parameter("tint", tint)
	return top


static var _foe_rim: ShaderMaterial
static var _foe_rimmed := {}
const FOE_RIM := Color(0.78, 0.86, 1.0, 0.55)
const FOE_RIM_POWER := 2.6

## (766 review fix 1, "enemy contrast on floors 6, 8, 9, 10 and 12 is below a polished
## game": the bone light on a skeleton's edge is stronger and a little wider in the dark
## places (the Ember/Furnace catacomb, Drowned Vault, Library, Foundry, Abyss).
const DARK_PLACES := ["Ember Catacomb", "Drowned Vault", "Whispering Library", "Clockwork Foundry", "Starfall Abyss"]
static var _foe_rim_dark := false

## Round-4 fix 5 (40 critics on build 795: "tan on tan in Sandfall, green on green in the
## Grotto", "a thin dark outline on all enemies"): on the floors whose skeletons share the
## floor's colours the ink edge is wider and solid.
const BUSY_PLACES := ["Sandfall Tomb", "Glowcap Grotto", "Amethyst Mine", "Bone Crypt", "Frozen Ossuary"]
static var _foe_rim_busy := false

## Jan 2 2027 (fix 8 of the build 1002 review, "white skeletons still vanish on the ice and
## sand floors"): on the pale floors the bone light on the edge only whitened a pale body on a
## pale floor. There the ink edge is wider and fully dark and the light inside it is left out.
const PALE_PLACES := ["Sandfall Tomb", "Frozen Ossuary", "Frostfall Hall"]
const FOE_INK_PALE := Vector3(0.36, 0.6, 1.0)
static var _foe_rim_pale := false

static func foe_rim_place(place: String) -> void:
	_foe_rim_dark = place in DARK_PLACES
	_foe_rim_busy = place in BUSY_PLACES
	_foe_rim_pale = place in PALE_PLACES
	_foe_rim_apply()


static func _foe_rim_apply() -> void:
	if _foe_rim != null:
		_foe_rim.set_shader_parameter("rim", Color(FOE_RIM, 0.0 if _foe_rim_pale else (0.85 if _foe_rim_dark else FOE_RIM.a)))
		_foe_rim.set_shader_parameter("power", 2.2 if _foe_rim_dark else FOE_RIM_POWER)
		var ink := FOE_INK_PALE if _foe_rim_pale else (FOE_INK_BUSY if _foe_rim_busy else FOE_INK_EDGE)
		_foe_rim.set_shader_parameter("ink", Color(FOE_INK, ink.z))
		_foe_rim.set_shader_parameter("ink_from", ink.x)
		_foe_rim.set_shader_parameter("ink_to", ink.y)


## Archero 2 review, fix 2 ("a dark edge on every foe", "teal foes melt into the teal
## floor 6"): the same one pass now draws a dark ink edge round the skeleton's shape, with the
## thin bone light just inside it, so a foe is cut out of any floor, light or dark, like the
## hero and the bosses with their outlines. (No extra draw: it replaces the light-only rim.)
static var _foe_edge_shader: Shader
const FOE_INK := Color(0.035, 0.02, 0.05, 0.9)
## Where the ink starts and is full, in 1 - (facing the camera): the outer edge of the shape.
const FOE_INK_FROM := 0.6
const FOE_INK_TO := 0.84
## (round-4 fix 5) where the ink starts, is full, and how dark: a little wider on every floor
## (critics still found foes melting into the floor), wider and solid on the busy ones
const FOE_INK_EDGE := Vector3(0.54, 0.78, 0.92)
const FOE_INK_BUSY := Vector3(0.46, 0.7, 1.0)


static func foe_edge_material() -> ShaderMaterial:
	if _foe_edge_shader == null:
		_foe_edge_shader = Shader.new()
		_foe_edge_shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 rim : source_color = vec4(0.78, 0.86, 1.0, 0.55);
uniform float power = 2.6;
uniform vec4 ink : source_color = vec4(0.035, 0.02, 0.05, 0.9);
uniform float ink_from = 0.6;
uniform float ink_to = 0.84;
void fragment() {
	float e = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float dark = smoothstep(ink_from, ink_to, e) * ink.a;
	float lit = pow(e, power) * rim.a * (1.0 - smoothstep(ink_from - 0.12, ink_from + 0.06, e));
	float a = clamp(dark + lit * (1.0 - dark), 0.0, 1.0);
	ALBEDO = mix(rim.rgb, ink.rgb, dark / max(a, 0.001));
	ALPHA = a;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _foe_edge_shader
	m.set_shader_parameter("rim", FOE_RIM)
	m.set_shader_parameter("power", FOE_RIM_POWER)
	m.set_shader_parameter("ink", FOE_INK)
	m.set_shader_parameter("ink_from", FOE_INK_FROM)
	m.set_shader_parameter("ink_to", FOE_INK_TO)
	return m


## (hard-pass fix 1c) Lets go of the edged and see-through copies made from a floor's foe
## materials (FoeSculpt.forget, at a new floor). Keyed on those materials, they kept every
## floor's skeleton paint for the whole session.
static func forget_foe_mats() -> void:
	_foe_rimmed.clear()
	_thin_mats.clear()


func _with_foe_rim(inner: Material) -> Material:
	if _foe_rim == null:
		_foe_rim = foe_edge_material()
		_foe_rim_apply()
	if inner == null:
		return _foe_rim
	if not _foe_rimmed.has(inner):
		var m: Material = inner.duplicate()
		var last := m
		while last.next_pass != null:
			last.next_pass = last.next_pass.duplicate()
			last = last.next_pass
		last.next_pass = _foe_rim
		_foe_rimmed[inner] = m
	return _foe_rimmed[inner]


## How strong the white-gold edge burns (0..1).
func you_rim_k(k: float, star := 0.0, chain := 0.0) -> void:
	if _you_rim != null:
		# (745 review fix 1: `star` 0..1 while the hero's own special plays: a wider, hotter
		# edge, so the hero stays the brightest thing inside their own blast)
		# (Round-2 review fix 5: `chain` 0..1, the Bone Chain from x2 to full: the edge warms to
		# ember and burns a little stronger and wider, so a hot streak shows on the hero. Ember,
		# not red: a red edge is a hurt.)
		var c := clampf(chain, 0.0, 1.0)
		var a := lerpf(YOU_RIM_K.x, YOU_RIM_K.y, clampf(k, 0.0, 1.0)) + 0.22 * c
		_you_rim.set_shader_parameter("rim", Color(YOU_RIM.lerp(CHAIN_RIM, 0.75 * c), lerpf(a, STAR_RIM.x, clampf(star, 0.0, 1.0))))
		_you_rim.set_shader_parameter("power", lerpf(lerpf(YOU_RIM_POWER, CHAIN_RIM_POWER, c), STAR_RIM.y, clampf(star, 0.0, 1.0)))


## Version 382: the hero's run marks on or off: the bright "this is you" line (off = the dark
## ink line) and the see-through ghost when something hides them. Off on the title, where
## the hero stands close: the bright line looked like a sticker's edge, and the ghost drew a
## cyan seam where the helmet overlaps the face.
func set_run_marks(on: bool) -> void:
	if team_line == on and xray == on:
		return
	team_line = on
	xray = on
	_outlined.clear()
	_arm_lined.clear()
	_set_flash(false)


## A look's reveal on the pedestal (version 131): the hero's edge glow `k` times as bright.
func rim_boost(k: float) -> void:
	var m := _tint_mat as ShaderMaterial
	if m and m.shader == _rim_shader:
		var c: Color = m.get_shader_parameter("rim")
		if _rim_alpha < 0.0:
			_rim_alpha = c.a
		c.a = _rim_alpha * k
		m.set_shader_parameter("rim", c)


## A bright glow around a model's edges (heroes), so they stand out from above on any floor.
## `col2` (version 132, the Legend road's glows): the glow shimmers between the two colours.
static func rim_material(col: Color, power := 2.2, col2: Variant = null) -> ShaderMaterial:
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec4 rim : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec3 rim2 : source_color = vec3(0.4, 0.7, 1.0);
uniform float power = 2.2;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	// a slow wave of the second colour running up the hero (the same colour twice: no change)
	float w = 0.5 + 0.5 * sin(TIME * 2.4 - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y * 3.0);
	ALBEDO = mix(rim.rgb, rim2, w) * f * rim.a;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _rim_shader
	m.set_shader_parameter("rim", col)
	var c2: Color = col2 if col2 is Color else col
	m.set_shader_parameter("rim2", Vector3(c2.r, c2.g, c2.b))
	m.set_shader_parameter("power", power)
	return m


## Weapons, shields and extras for KayKit models.
func _dress_model(look: Dictionary) -> void:
	Art.hide_parts(_model, look.get("hide", []))
	# Art overhaul (Dec 2026): a sculpted body replaces the KayKit body and the code-built parts
	# (foe_sculpt.gd); `sculpt_keep` lists the code extras it still wants (e.g. "weapon").
	var sculpted := look.has("sculpt") and FoeSculpt.dress(_model, look.sculpt)
	var keep: Array = look.get("sculpt_keep", FoeSculpt.KEEP.get(look.get("sculpt", ""), []))
	if sculpted:
		_sculpt_body = true   # (one sculpted skin on the KayKit skeleton: no fall-apart death)
		if look.has("shape") and look.shape.has("lift") and not "shape" in keep:
			look.shape = {"lift": look.shape.lift}   # (a floating foe still floats; the sculpt is its build)
			keep = keep + ["shape"]
		if FoeSculpt.SHAPE.has(look.sculpt):   # a sculpt's own bone scales (critic review: thin legs)
			look.shape = FoeSculpt.SHAPE[look.sculpt].duplicate(true)
			keep = keep + ["shape"]
		for k in ["weapon", "offhand", "crown", "bomb", "skull_paint", "parts", "shape", "overlay", "tint"]:
			if not k in keep:
				look.erase(k)
	if look.has("weapon"):
		Art.attach_to_bone(_model, "handslot.r", look.weapon)
	if look.has("offhand"):
		Art.attach_to_bone(_model, "handslot.l", look.offhand)
	if look.has("style"):
		HeroStyle.dress(_model, look.style)   # a hero's chosen look (hero_style.gd)
		if look.style.has("legend"):
			Legends.dress(self, _model, look.style.legend)   # the Legend Vault's (version 312)
	var skel := Art._find_skeleton(_model)
	if skel == null:
		return
	if look.get("crown", false) and skel.find_bone("head") >= 0:
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "head"
		_boss_crown(att, float(look.get("crown_s", 0.6)), float(look.get("crown_y", 1.25)), float(look.get("crown_tall", 1.0)))   # (v348: lower on a bare skull)
	if look.get("bomb", false) and skel.find_bone("chest") >= 0:
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "chest"
		U.sphere(att, 0.42, U.mat(Color(0.08, 0.08, 0.1), 0.4), Vector3(0, 0.25, -0.45))
		U.sphere(att, 0.1, U.mat(Color(1.0, 0.6, 0.1), 0.5, 4.0), Vector3(0, 0.72, -0.5))
	# Version 343 (visual review fix 7): a skeleton kind's own parts and build.
	if look.has("skull_paint"):
		Art.dress_skulls(_model, look.skull_paint)   # version 376: each kind's own skull
	if look.has("parts"):
		FoeBodies.dress(_model, look.parts)
	if look.has("shape"):
		BodyShape.apply(_model, look.shape)
	# Version 433 (re-review of v428, fix 4): a boss turns its face up to the camera, last
	# after the shape, so the player sees eyes, not the top of a crown (face_camera.gd).
	if soft_flash:
		load("res://scripts/face_camera.gd").add_to(_model)
	elif foe:
		# Version 439 (12-critic review fix 8): plain skeletons lift their chins to the camera
		# too (from the run camera's height they showed skull tops and hat brims).
		var fc: Node = load("res://scripts/face_camera.gd").add_to(_model)
		if fc:
			fc.set("pitch_only", true)
			fc.set("max_turn", FOE_CHIN)


static var _anim_templates := {}

## Build 992 (Higgsfield plan item 6): every floor boss its own big moves. Until now all ten
## played KayKit's stock clips, six of them the same Spellcast_Raise. These clips were made
## with Higgsfield's rigging (Meshy's motion library) and moved onto the KayKit rig in Blender
## (tools/blender/boss_moves): a chest-pounding roar, a charged ground slam, a
## sword judgment, two spells and a knock-down death. Each boss swaps its stock clips for the
## ones that suit it; wind-up poses (wind_pose / snap_pose) keep their tuned stock clips.
# Jan 1 2027 (review of build 1002, fix 3): the Sporemother, Pharaoh, Archivist and Star Eater each
# got their own cast, summon, flinch and fall (Higgsfield rigging clips, tools/blender/boss_moves).
const BOSS_MOVES := {
	"K": {"Taunt_Longer": "taunt", "Taunt": "taunt", "2H_Melee_Attack_Chop": "judgment", "@death": "knockdown"},
	"L": {"Spellcast_Raise": "mage", "Spellcast_Summon": "charge", "Hit_B": "hitreact", "@death": "knockdown"},
	"C": {"Taunt_Longer": "taunt", "Spellcast_Raise": "slam", "2H_Melee_Attack_Chop": "slam", "Hit_B": "hitreact", "@death": "knockdown"},
	"S": {"Spellcast_Raise": "spore_cast", "Spellcast_Summon": "spore_summon", "Hit_A": "spore_flinch", "Hit_B": "spore_flinch", "@hit": "spore_flinch", "@death": "spore_fall"},
	"P": {"Spellcast_Raise": "sand_cast", "Spellcast_Summon": "sand_summon", "Hit_A": "sand_flinch", "Hit_B": "sand_flinch", "@hit": "sand_flinch", "@death": "sand_fall"},
	"T": {"Spellcast_Raise": "charge", "Spellcast_Summon": "mage", "@death": "knockdown"},
	"M": {"Taunt_Longer": "taunt", "Spellcast_Raise": "charge", "2H_Melee_Attack_Chop": "slam", "@death": "knockdown"},
	"B": {"Spellcast_Raise": "lore_cast", "Spellcast_Summon": "lore_summon", "Hit_A": "lore_flinch", "Hit_B": "lore_flinch", "@hit": "lore_flinch", "@death": "lore_fall"},
	"F": {"Taunt_Longer": "taunt", "Spellcast_Raise": "charge", "2H_Melee_Attack_Chop": "slam", "@death": "knockdown"},
	"A": {"Spellcast_Raise": "star_cast", "Spellcast_Summon": "star_summon", "Hit_A": "star_flinch", "Hit_B": "star_flinch", "@hit": "star_flinch", "@death": "star_fall"},
}
static var _move_cache := {}
var _swap := {}


static func _move_anim(n: String) -> Animation:
	if not _move_cache.has(n):
		var a: Animation = null
		var path := "res://art/kaykit/boss_moves/%s.glb" % n
		var sc := load(path) as PackedScene if ResourceLoader.exists(path) else null
		if sc:
			var inst := sc.instantiate()
			for p in inst.find_children("*", "AnimationPlayer", true, false):
				var ap := p as AnimationPlayer
				for nm in ap.get_animation_list():
					a = ap.get_animation(nm).duplicate(true) as Animation
					break
				break
			inst.free()
		_move_cache[n] = a
	return _move_cache[n]


## Gives this body the boss's own moves (BOSS_MOVES[kind]); a missing clip keeps the stock one.
func set_moves(kind: String) -> void:
	var m: Dictionary = BOSS_MOVES.get(kind, {})
	if _anim == null or m.is_empty():
		return
	if not _anim.has_animation_library("boss"):
		_anim.add_animation_library("boss", AnimationLibrary.new())
	var lib := _anim.get_animation_library("boss")
	for old in m:
		var nm: String = m[old]
		if not lib.has_animation(nm):
			var a := _move_anim(nm)
			if a == null:
				continue
			lib.add_animation(nm, a)
		if str(old).begins_with("@"):
			_anim_names[str(old).substr(1)] = "boss/" + nm
		else:
			_swap[old] = "boss/" + nm


## A fresh copy of the KayKit body `key`'s AnimationPlayer (null if it has none).
static func _borrow_anim(key: String) -> AnimationPlayer:
	if not _anim_templates.has(key):
		var src: PackedScene = Art.get_model(key)
		var tpl: AnimationPlayer = null
		if src:
			var inst := src.instantiate()
			for a in inst.find_children("*", "AnimationPlayer", true, false):
				tpl = (a as AnimationPlayer).duplicate() as AnimationPlayer
				break
			inst.free()
		_anim_templates[key] = tpl
	var t: AnimationPlayer = _anim_templates[key]
	if t == null:
		return null
	var ap := t.duplicate() as AnimationPlayer
	ap.root_node = NodePath("..")
	return ap


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_anim(c)
		if r:
			return r
	return null


## Version 422 (speed pass): a KayKit skeleton comes as 7 to 9 separate body pieces (arms,
## legs, body, head, jaw, cloak, eyes) that all bend with the same bones and almost all wear
## the same material. Each piece cost its own draw for the body, the tint or rim over it, the
## ink line and the shadow: about 30 draws for one plain skeleton. Pieces that look the same
## (same material, same skin, same line or no line) are joined into one, so a skeleton costs
## about a third. Nothing changes on screen: the same triangles, bones, materials and lines.
## Heroes (dressed by Style) keep their pieces.
static var _joined := {}

func _join_parts() -> void:
	var skel := Art._find_skeleton(_model)
	if skel == null:
		return
	_pick_outline_meshes()   # which pieces carry the ink line, chosen as before
	var groups := {}
	for c in skel.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not mi.visible or not (mi.mesh is ArrayMesh) or mi.skin == null:
			continue
		if mi.has_meta("fx") or mi.has_meta("mark") or mi.has_meta("big") or not _meshes.has(mi):
			continue
		var mesh := mi.mesh as ArrayMesh
		if mesh.get_surface_count() != 1 or mesh.get_blend_shape_count() != 0 or mesh.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		if not mi.transform.is_equal_approx(Transform3D.IDENTITY) or mi.material_override != null or mi.material_overlay != null:
			continue
		var over := mi.get_surface_override_material(0)
		var mat: Material = over if over else mesh.surface_get_material(0)
		var key := "%d|%d|%d|%d|%d|%d|%s" % [mi.skin.get_instance_id(), mat.get_instance_id() if mat else 0,
			mesh.surface_get_format(0), mi.cast_shadow, mi.layers, 1 if over else 0, _outline_set.has(mi)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(mi)
	for key: String in groups:
		var parts: Array = groups[key]
		if parts.size() < 2:
			continue
		var ids := PackedStringArray()
		for p: MeshInstance3D in parts:
			ids.append(str(p.mesh.get_instance_id()))
		var cache_key := key + "|" + ",".join(ids)
		if not _joined.has(cache_key):
			_joined[cache_key] = _join_meshes(parts)
		var joined: ArrayMesh = _joined[cache_key]
		if joined == null:
			continue
		var first: MeshInstance3D = parts[0]
		var mi := MeshInstance3D.new()
		mi.name = String(first.name) + "_Joined"
		mi.mesh = joined
		mi.skin = first.skin
		mi.cast_shadow = first.cast_shadow
		mi.layers = first.layers
		var over := first.get_surface_override_material(0)
		if over:
			mi.set_surface_override_material(0, over)
		skel.add_child(mi)
		mi.skeleton = NodePath("..")
		var lined := _outline_set.has(first)
		for p: MeshInstance3D in parts:
			_meshes.erase(p)
			_outline_set.erase(p)
			skel.remove_child(p)
			p.queue_free()
		_meshes.append(mi)
		if lined:
			_outline_set[mi] = true


## One mesh with every piece's triangles, in the pieces' own (shared) bone space.
static func _join_meshes(parts: Array) -> ArrayMesh:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var base := 0
	var bones_per := -1
	for p: MeshInstance3D in parts:
		var a: Array = (p.mesh as ArrayMesh).surface_get_arrays(0)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := verts.size()
		if n == 0:
			return null
		if a[Mesh.ARRAY_BONES] == null:
			return null
		var bp: int = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / n
		if bones_per < 0:
			bones_per = bp
		elif bp != bones_per:
			return null
		for i in Mesh.ARRAY_MAX:
			var v: Variant = a[i]
			if i == Mesh.ARRAY_INDEX:
				var idx: PackedInt32Array = v if v != null else PackedInt32Array(range(n))
				var moved := PackedInt32Array(idx)
				for k in moved.size():
					moved[k] += base
				v = moved
			if (v == null) != (out[i] == null) and base > 0:
				return null   # pieces with different vertex data: leave them alone
			if v == null:
				continue
			if out[i] == null:
				out[i] = v.duplicate()
			else:
				out[i].append_array(v)
		base += n
	var m := ArrayMesh.new()
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bones_per == 8 else 0
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, flags)
	m.surface_set_material(0, (parts[0].mesh as ArrayMesh).surface_get_material(0))
	return m


func _collect_meshes(n: Node) -> void:
	if _glow_card(n):
		pass   # (Dec 24: the Cinder Skeleton's head fire, the Rootbinder's bud and the Mummy's scarab glow flashed as grey squares on every hit)
	elif n is GeometryInstance3D and not n.has_meta("fx"):   # not glow quads: the hit flash made them white squares
		_meshes.append(n)
	elif n is GeometryInstance3D and n.has_meta("mark"):
		_marked.append(n)
	for c in n.get_children():
		_collect_meshes(c)


## A flat see-through picture (a flame, a soft glow): anything laid over its whole square, such
## as the white hit flash, shows as a grey box round it.
static func _glow_card(n: Node) -> bool:
	if not (n is MeshInstance3D and (n.mesh is QuadMesh or n.mesh is PlaneMesh)):
		return false
	var mat: Material = n.material_override if n.material_override else n.mesh.surface_get_material(0)
	return mat is ShaderMaterial or (mat is BaseMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)


# ---------------------------------------------------------------- API

func set_moving(m: bool) -> void:
	if _dead or _held:
		return
	_moving = m
	if _anim and _anim.current_animation in [_anim_names.get("idle", ""), _anim_names.get("run", ""), ""]:
		_play("run" if m else "idle")


func attack(spell := false) -> void:
	if _dead or _held or _hold_at >= 0.0:   # (v619: a held wind-up pose plays out as the blow)
		return
	_queue.clear()
	_punch = 1.0
	_play("cast" if spell and _anim_names.has("cast") else "attack", true)


## A hero's emote (version 129): the model's own animations, one after another, then back
## to idle. Names the model doesn't have are skipped.
var _queue: Array = []

func emote(names: Array) -> void:
	_queue = names.filter(func(n): return _anim != null and _anim.has_animation(n))
	if not _queue.is_empty():
		play_named(_queue.pop_front())


## Version 619 (12-critic review of 609, fix 3: "bosses attack with floor circles; their
## bodies only twitch"): a boss's wind-up pose. Plays `n` up to `at` of its length (the arms
## up, the weapon drawn back, the head thrown back) and holds it there, trembling a little,
## until wind_release(), when the rest of it plays: the blow, the cast, the roar. Returns false
## when the model has no such animation.
var _hold_at := -1.0     # where in the animation to stop (seconds); -1 = not holding
var _holding := false

func wind_pose(n: String, at: float) -> bool:
	if _dead or _held or _anim == null or not _anim.has_animation(n):
		return false
	_queue.clear()
	_anim.speed_scale = 1.0
	_anim.play(n, 0.12)
	_anim.seek(0.0, true)
	_hold_at = _anim.get_animation(n).length * clampf(at, 0.05, 0.95)
	_holding = false
	return true


## Version 683 (12-critic review of 662, fix 6): a hero's wind-up pose taken at once. A
## special's wind-up lasts a blink of real time in slow motion, too short to play into, so the
## body is put straight into `n` at `at` of its length and held there; wind_release() plays
## the rest of it as the blow (the Barbarian's axe swung back, the Rogue's arm drawn to throw).
func snap_pose(n: String, at: float) -> bool:
	if _dead or _held or _anim == null or not _anim.has_animation(n):
		return false
	_queue.clear()
	_anim.play(n, 0.0)
	_hold_at = _anim.get_animation(n).length * clampf(at, 0.05, 0.95)
	_anim.seek(_hold_at, true)
	_holding = true
	_anim.speed_scale = 0.0
	return true


func wind_release() -> void:
	_hold_at = -1.0
	_holding = false
	if _anim:
		_anim.speed_scale = 1.0
	_punch = 1.0


func is_winding() -> bool:
	return _hold_at >= 0.0


## Plays one of the model's own animations once, by name (a boss's leap or summon).
## Returns false when the model doesn't have it.
func play_named(n: String) -> bool:
	n = _swap.get(n, n)
	if _dead or _anim == null or not _anim.has_animation(n):
		return false
	if _hold_at >= 0.0:
		return true   # (v619: a held wind-up pose keeps the body until the blow lands)
	_punch = 1.0
	_anim.play(n, 0.1)
	_anim.seek(0.0, true)
	return true


## The white hit flash. It runs on real time, not game time, and starts again at most
## every FLASH_GAP seconds: in slow motion (the dash lesson, perfect dodges, specials) a
## boss hit by a ring of bolts used to stay white the whole time, a flat white blob.
## A boss (soft_flash) is struck nearly every frame in a fight, and a solid white flash four
## times a second looked like flickering, so a boss gets a faint glow added over
## its colours (it lifts bone, it does not white it out), at most twice a second.
const FLASH_TIME := 0.3   # (v493, review of 489 fix 4: 0.18 still missed in most stills) (v437: was 0.07, a few frames that never showed; v453: 0.11, the longer pop)
## The hero's red flush lasts longer (version 403), so a hit is seen on the hero.
const HERO_FLASH_TIME := 0.22   # (v671: 0.16 showed as a thin edge for a frame or two)
## Version 671 (12-critic review of 662, fix 1: "the hero taking a blow shows only a small red
## number, no flinch or flash"): the first two frames of a hurt flush the whole hero (v687:
## white-hot, red read as danger) inside a red edge (gold on the red floors, where red can't
## be seen); then the edge alone fades.
const HERO_FILL_TIME := 0.07
const FLASH_GAP := 0.25
## v639: a boss's white-hot blink, how long, and how often at most (ms).
const BOSS_HOT_TIME := 0.07
const BOSS_HOT_GAP := 700   # (v709: was 450; a whirlwind's hits whited a boss out one frame in four)
var _boss_hot := false
var _boss_hot_ms := -100000
static var _boss_hot_mat: ShaderMaterial
const SOFT_FLASH_GAP := 0.2   # (v437: was 0.3) (v434, fix 6 of the v428 re-review: 0.5, and fainter, read as no flash at all)

func hit() -> void:
	if _dead or _held:
		return
	var now := Time.get_ticks_msec()
	_hit_punch(now)
	if now - _last_flash_ms < int((SOFT_FLASH_GAP if soft_flash else FLASH_GAP) * 1000.0):
		return
	_last_flash_ms = now
	_rim_hit = not hero_flash and not soft_flash
	_flash_len = HERO_FLASH_TIME if hero_flash else (FLASH_TIME if soft_flash else (SPECIAL_RIM_TIME if Enemy.special_hit else RIM_TIME))
	_flash = _flash_len
	_popping = not hero_flash and not _rim_hit   # (v697: only a boss still pops)
	_white_hot = _rim_hit   # (the see-through skeleton's first blink, and the solid frame)
	_special_hot = _rim_hit and Enemy.special_hit
	_solid_white = _rim_hit
	_rim_col = RIM_WHITE
	if _special_hot and Game.hero != null and is_instance_valid(Game.hero):
		_rim_col = ShotLook.hero_sat(Game.hero.shot_tint).lightened(0.2)
	if _solid_white and _solid_mat != null:
		# (745 review fix 2, "flat white knockout bodies": the struck frame is lit in the
		# hero's own shot colour over warm bone, not paper white)
		# (Dec 9, review of 759 fix 1: "a mint blob over the whole pack": half as much of the
		# hero's colour, 0.2 not 0.42, and a little more light and shade, so each struck
		# skeleton is a warm white figure with a hint of the hero's colour)
		var tc := Color(1.0, 0.72, 0.3)
		if Game.hero != null and is_instance_valid(Game.hero):
			tc = ShotLook.hero_sat(Game.hero.shot_tint)
		_solid_mat.set_shader_parameter("tint", Vector3(tc.r, tc.g, tc.b))
	# Version 639 (12-critic review of 633, fix 1: "a boss hit is a white star and a number;
	# the edge flash is invisible"; "a two-frame white-hot fill flash"): a boss's plates flash
	# white-hot for two frames, at most about twice a second (more often whited the face out,
	# v513), then the warm edge as before.
	_boss_hot = soft_flash and now - _boss_hot_ms > BOSS_HOT_GAP
	if _boss_hot:
		_boss_hot_ms = now
	_set_flash(true)
	# Version 218 (review 4): the hero's hit starts white for 0.04 s, so it isn't told by
	# red alone (red bats, red Shades and red bars all around in the Blood Moon).
	# Version 403 (critic of fix 3): only on the red floors and the Blood Moon now; elsewhere
	# the hit is red from its first frame (white read as a dash or a heal, not a hurt).
	if hero_flash and _hero_flash_mat:
		# Version 579 (12-critic review of 567, fix 7: "the red hurt tint turns the Mage the same
		# red and grey as the elite beside her, so for that frame she reads as an enemy"): the
		# hurt hero flashes a white edge on every floor (the red screen edge and the health bar
		# say it hurt); red belongs to the skeletons.
		_hero_flash_mat.set_shader_parameter("white", 1.0 if (Floors.hot() or Floors.blood_moon()) else 0.0)
		_hero_flash_mat.set_shader_parameter("fill", 0.2)   # (766 review fix 2: was 0.5, "the hurt hero turns pale pink in a pile"; the edge carries the hurt)


## Version 339 (visual review fix 4, "kills that pop"): a hit squashes the body for a blink
## (wider and shorter, then a springy bounce back), so every hit lands with a jolt as well as
## the glow. Skeletons with real animations only (the simple models already squash); bosses
## a little, the hero not at all. At most about 8 times a second.
var _punch_tw: Tween
var _punch_ms := -100000
var _base_scale := Vector3.ZERO

func _hit_punch(now: int) -> void:
	if _anim == null or _model == null or hero_flash or now - _punch_ms < 120 or (_flinch_tw != null and _flinch_tw.is_valid()):
		return
	_punch_ms = now
	if _base_scale == Vector3.ZERO:
		_base_scale = _model.scale
	if _punch_tw and _punch_tw.is_valid():
		_punch_tw.kill()
	# v485 (review of 479, fix 6, "hits feel like blows"): a deeper squash held for a blink,
	# and the body rocks back from the blow, so a hit reads as a jolt even in a still
	# (critics saw "a flash plus a number, not a blow landing").
	# v534 (review of 519, fix 6, "squash too small to see"): a third deeper again, rocked
	# further back, and held a blink longer.
	var k := 0.15 if soft_flash else 0.3
	_model.scale = _base_scale * Vector3(1.0 + k, 1.0 - k, 1.0 + k)
	_model.rotation.x = -0.13 if soft_flash else -0.34
	_punch_tw = create_tween()
	_punch_tw.tween_interval(0.18)   # (v493, fix 4: held a little longer, so a still catches the squash) (v596, review of 582 fix 8: 0.12 was still too short to catch)
	_punch_tw.tween_property(_model, "scale", _base_scale, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_punch_tw.parallel().tween_property(_model, "rotation:x", 0.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func die() -> void:
	if _dead:
		return
	_dead = true
	_hold_at = -1.0   # (v619: a boss killed mid wind-up falls at full speed)
	if _anim:
		_anim.speed_scale = 1.0
	_end_flinch()
	if _punch_tw and _punch_tw.is_valid():
		_punch_tw.kill()
	if _base_scale != Vector3.ZERO and _model:
		_model.scale = _base_scale
	_set_flash(false)
	_calm(true)
	if _model:
		_rest_y = _model.position.y   # (Dec 14 aura fix 6: revive() stands it back here)
	if _anim and _anim_names.has("death"):
		_play("death", true)
		var tw := create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(_model, "position:y", -1.5, 0.8)
	else:
		var tw := create_tween()
		tw.tween_property(_model, "rotation:x", -1.45, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.4)
		tw.tween_property(_model, "position:y", -1.5, 0.8)


## Dec 14 aura fix 6: a skeleton in the Style screen's fight window (BattleView) climbs back
## out of the floor where it fell, for the next turn of the window's loop (die() sank it).
var _rest_y := 0.0

func revive() -> void:
	if not _dead or _model == null:
		return
	_dead = false
	_calm(false)
	_model.rotation.x = 0.0
	_model.visible = true
	_model.position.y = _rest_y - 1.1
	var tw := create_tween()
	tw.tween_property(_model, "position:y", _rest_y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_play("idle", true)


## Version 611 (12-critic review of 609, fix 1: "kills pop: a sculpted skeleton becomes generic
## white bones in one frame"; "on a kill the skeleton breaks into its own skull, ribs and
## weapon, which fly along the blow"): the killed body is thrown along the blow, tumbling back
## in a low arc for a third of a second while its death throes play fast, the weapon in its
## hand spins away on an arc of its own, and only where it lands does it break (on_land gets
## the spot: bones in the family's colour and dust).
const FLING_TIME := 0.34

func fling(dir: Vector3, dist: float, on_land: Callable) -> void:
	if _dead:
		return
	_dead = true
	_end_flinch()
	if _punch_tw and _punch_tw.is_valid():
		_punch_tw.kill()
	_set_flash(false)
	if _model == null or not is_inside_tree():
		on_land.call(global_position)
		return
	if _base_scale != Vector3.ZERO:
		_model.scale = _base_scale
	_model.rotation.x = 0.0
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.BACK
	_throw_held(dir)
	if _anim and _anim_names.has("death"):
		_play("death", true)
		_anim.speed_scale = 1.8
	var par := _model.get_parent() as Node3D
	var inv := par.global_basis.inverse()
	var p0 := _model.position
	var move := inv * (dir * dist)
	var up := inv * Vector3.UP
	var axis := (inv * Vector3.UP.cross(dir)).normalized()
	var b0 := _model.basis
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if not is_instance_valid(_model):
			return
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		_model.position = p0 + move * e + up * sin(k * PI) * 0.7
		_model.basis = Basis(axis, 1.25 * k) * b0, 0.0, 1.0, FLING_TIME)
	tw.tween_callback(func():
		if is_instance_valid(_model):
			on_land.call(_model.global_position))
	tw.tween_method(func(k: float):
		if is_instance_valid(_model):
			_model.basis = Basis(axis, 1.25) * b0 * lerpf(1.12, 0.02, k), 0.0, 1.0, 0.13).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _model.visible = false)


## v611: what the dying skeleton holds (a sword, a staff, a bow) leaves its hand and spins
## away on its own arc, to the side of the blow, and lies a moment before it goes.
func _throw_held(dir: Vector3) -> void:
	var world := Game.world
	if world == null or _model == null:
		return
	var held: Array[Node3D] = []
	for att in _model.find_children("*", "BoneAttachment3D", true, false):
		for c in att.get_children():
			if c is Node3D and (c as Node3D).visible:
				held.append(c)
	var side := 1.0 if randf() < 0.5 else -1.0
	for item in held:
		var gt := item.global_transform
		item.get_parent().remove_child(item)
		world.add_child(item)
		item.global_transform = gt
		var to := dir.rotated(Vector3.UP, side * 0.9) * 1.5
		var p0 := gt.origin
		var floor_y := global_position.y + 0.08
		var b0 := gt.basis
		var spin_axis := Vector3(randf_range(-1, 1), randf_range(0.3, 1), randf_range(-1, 1)).normalized()
		var tw := item.create_tween()
		tw.tween_method(func(k: float):
			if not is_instance_valid(item):
				return
			var pos := p0 + to * k + Vector3.UP * sin(k * PI) * 1.0
			pos.y = lerpf(pos.y, floor_y, k * k)
			item.global_transform = Transform3D(Basis(spin_axis, k * TAU * 1.6) * b0, pos), 0.0, 1.0, 0.5)
		tw.tween_interval(0.55)
		tw.tween_property(item, "scale", item.scale * 0.02, 0.2).set_ease(Tween.EASE_IN)
		tw.tween_callback(item.queue_free)


## Version 611 (12-critic review of 609, fix 1: "boss hits are only a spark, and the boss body
## never flinches"): a boss's body gives along the blow by `dist` metres and rocks back from
## it by `tilt` radians, squashing a little, then springs back; at most about three a second.
var _flinch_tw: Tween
var _flinch_ms := -100000
var _flinch_p0 := Vector3.ZERO
var _flinch_b0 := Basis.IDENTITY

func flinch(dir: Vector3, dist: float, tilt: float) -> void:
	if _dead or _held or _model == null or not is_inside_tree():
		return
	var now := Time.get_ticks_msec()
	if now - _flinch_ms < 320 or now < _stagger_until:
		return
	_give(dir, dist, tilt, 0.06, 0.06, 0.22, 0.0, 0.08)
	_flinch_ms = now


## Version 670 (12-critic review of 662, fix 1: "bosses rock back a step on heavy blows"; "the
## Colossus takes four flashes in 1.7 s and never rocks back"): a heavy blow staggers a boss.
## The body is driven back along the blow by `dist`, tipped well back by `tilt`, lifting as a
## foot steps back to catch it, held a beat, then it steps up again; at most once a second, and
## the lighter flinches wait until it is over. Returns whether it staggered.
var _stagger_ms := -100000
var _stagger_until := -100000

func stagger(dir: Vector3, dist: float, tilt: float) -> bool:
	if _dead or _held or _model == null or not is_inside_tree():
		return false
	var now := Time.get_ticks_msec()
	if now - _stagger_ms < 1000:
		return false
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return false
	_stagger_ms = now
	_flinch_ms = now
	_stagger_until = now + 650
	_give(dir, dist, tilt, 0.09, 0.22, 0.34, dist * 0.3, 0.12)
	return true


## The body gives along `dir` by `dist` and tips back by `tilt` in `out_t` s, squashed by
## `squash` and lifted by `hop` at the middle of the move, holds `hold_t` s, then springs back
## in `back_t` s (real time, so a hit-stop doesn't freeze it).
func _give(dir: Vector3, dist: float, tilt: float, out_t: float, hold_t: float, back_t: float, hop: float, squash: float) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	dir = dir.normalized()
	if _flinch_tw != null and _flinch_tw.is_valid():
		_flinch_tw.kill()
		_model.position = _flinch_p0
		_model.basis = _flinch_b0
	if _punch_tw and _punch_tw.is_valid():
		_punch_tw.kill()
		if _base_scale != Vector3.ZERO:
			_model.scale = _base_scale
		_model.rotation.x = 0.0
	_flinch_p0 = _model.position
	_flinch_b0 = _model.basis
	var par := _model.get_parent() as Node3D
	var inv := par.global_basis.inverse()
	var move := inv * (dir * dist)
	var axis := (inv * Vector3.UP.cross(dir)).normalized()
	var p0 := _flinch_p0
	var b0 := _flinch_b0
	var up := inv * Vector3.UP
	var set_k := func(k: float):
		if not is_instance_valid(_model):
			return
		_model.position = p0 + move * k + up * (hop * sin(clampf(k, 0.0, 1.0) * PI))
		_model.basis = Basis(axis, tilt * k) * b0 * Basis.from_scale(Vector3(1.0 + squash * 0.9 * k, 1.0 - squash * k, 1.0 + squash * 0.9 * k))
	_flinch_tw = create_tween()
	_flinch_tw.set_ignore_time_scale(true)
	_flinch_tw.tween_method(set_k, 0.0, 1.0, out_t).set_ease(Tween.EASE_OUT)
	_flinch_tw.tween_interval(hold_t)
	_flinch_tw.tween_method(set_k, 1.0, 0.0, back_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _end_flinch() -> void:
	if _flinch_tw != null and _flinch_tw.is_valid():
		_flinch_tw.kill()
		if _model:
			_model.position = _flinch_p0
			_model.basis = _flinch_b0


## Version 403 (re-review of v400, fix 3, "real kill bursts"): a plain skeleton doesn't fall
## over and sink for two seconds; it breaks apart. The body jolts up and wide, then caves in
## flat to the floor in a fifth of a second and is gone, while its bones fly (Enemy._on_death).
func crumble() -> void:
	if _dead:
		return
	_dead = true
	_end_flinch()
	if _punch_tw and _punch_tw.is_valid():
		_punch_tw.kill()
	if _model == null:
		return
	if _base_scale != Vector3.ZERO:
		_model.scale = _base_scale
	_model.rotation.x = 0.0   # (v485: no hit rock left in)
	_set_flash(false)
	var s := _model.scale
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3(s.x * 1.25, s.y * 1.12, s.z * 1.25), 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(_model, "scale", Vector3(s.x * 1.5, s.y * 0.06, s.z * 1.5), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _model.visible = false)


## Lying down (dead or knocked down): outfit bands measured by height above the floor are
## turned off (hero_style.gd "calm"), on this hero's own copies of its outfit materials (the
## materials are shared between heroes dressed alike). Version 200.
var _calm_mats := {}

func _calm(on: bool) -> void:
	if _model == null:
		return
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override
		if on and m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.code.contains("uniform float calm"):
			_calm_mats[mi] = m
			var c := (m as ShaderMaterial).duplicate() as ShaderMaterial
			c.set_shader_parameter("calm", 1.0)
			(mi as MeshInstance3D).material_override = c
		elif not on and _calm_mats.has(mi):
			(mi as MeshInstance3D).material_override = _calm_mats[mi]
	if not on:
		_calm_mats.clear()


## Crypt Race (version 153): knocked down, lying still until stand_up(). Held on the death
## animation's last pose, so it looks like a fall, not a death (the model doesn't sink).
var _held := false

func knock_down() -> void:
	if _dead:
		return
	_queue.clear()
	_held = true
	_set_flash(false)
	_calm(true)
	if _anim and _anim.has_animation("Death_A"):
		_anim.play("Death_A", 0.1)
		_anim.seek(0.0, true)
	else:
		var tw := create_tween()
		tw.tween_property(_model, "rotation:x", -1.45, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Version 557 (review of 552, fix 3: "the hero faces the King without reacting"): stands in
## a looping guard stance `n` instead of the idle (the Knight behind his shield, the Rogue
## aiming); "" goes back to the idle. A looping copy, so the one-shot animation is untouched.
var _guard := ""
var _guard_idle := ""

func set_guard(n: String) -> void:
	if _anim == null or _dead or n == _guard:
		return
	if n != "" and not _anim.has_animation(n):
		return
	if _guard_idle == "":
		_guard_idle = str(_anim_names.get("idle", ""))
	_guard = n
	if n == "":
		_anim_names["idle"] = _guard_idle
	else:
		if not _anim.has_animation_library("guard"):
			_anim.add_animation_library("guard", AnimationLibrary.new())
		var lib := _anim.get_animation_library("guard")
		if not lib.has_animation(n):
			var loop := _anim.get_animation(n).duplicate() as Animation
			loop.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(n, loop)
		_anim_names["idle"] = "guard/" + n
	if not _held and (_anim.current_animation in [_guard_idle, "guard/" + n, ""] or _anim.current_animation.begins_with("guard/")):
		_play("idle", true)


## Version 537 (review of 519, fix 9: "a staged scene with pull"): stands still in one moment
## of animation `n`, `at` of the way through (the title's King with his sword raised). Returns
## false when the model doesn't have it. release_pose() lets it move again.
func hold_pose(n: String, at: float) -> bool:
	if _dead or _anim == null or not _anim.has_animation(n):
		return false
	_queue.clear()
	_held = true
	_anim.play(n, 0.0)
	_anim.seek(_anim.get_animation(n).length * clampf(at, 0.0, 1.0), true)
	_anim.pause()
	return true


func release_pose() -> void:
	if not _held or _dead:
		return
	_held = false
	_play("idle", true)


func stand_up() -> void:
	if not _held:
		return
	_held = false
	_calm(false)
	if _anim and _anim.has_animation("Lie_StandUp"):
		_anim.play("Lie_StandUp", 0.15)
		_anim.seek(0.0, true)
	elif _anim == null:
		var tw := create_tween()
		tw.tween_property(_model, "rotation:x", 0.0, 0.25)


func set_visible_blink(v: bool) -> void:
	_model.visible = true
	if _blink_off == (not v):
		return
	_blink_off = not v
	# Version 403 (re-review of v400, fix 3): the hit's red flush is not cut short by the
	# blink that starts on the same frame (it was, so a hit showed as a white wash, never red).
	if _flash <= 0.0:
		_set_flash(false)


## Dec 26 2026: a body that is the last to hold its painted materials let go of them before its
## meshes, and the engine asked for each of them once more: four "material is null" errors after a
## boss fell, which used up a session's error reports (Telemetry sends five) before a real one came.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.get_surface_override_material_count():
			if mi.get_surface_override_material(i) != null:
				mi.set_surface_override_material(i, null)


# ---------------------------------------------------------------- internals

func _play(action: String, restart := false) -> void:
	if _anim == null or not _anim_names.has(action):
		return
	var n: String = _anim_names[action]
	if _anim.current_animation == n and not restart:
		return
	_anim.play(n, 0.1)
	if restart:
		_anim.seek(0.0, true)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta / maxf(Engine.time_scale, 0.01)   # real seconds, even in slow motion
		# v220 (v219 review): on the red and orange floors the hit stays white all the way (red
		# on red could not be seen).
		if hero_flash and _hero_flash_mat and _flash < HERO_FLASH_TIME - HERO_FILL_TIME:
			_hero_flash_mat.set_shader_parameter("fill", 0.0)   # (v671: the red flush is over: the edge)
		if _flash <= 0.0:
			_popping = false
			_white_hot = false
			_solid_white = false
			_special_hot = false
			_boss_hot = false
			_set_flash(false)
		elif _solid_white and _flash < _flash_len - HIT_SOLID:
			_solid_white = false
			_white_hot = false
			_set_flash(true)   # (v697: the white frame is over: the rim)
		elif _boss_hot and _flash < FLASH_TIME - BOSS_HOT_TIME:
			_boss_hot = false
			_set_flash(true)   # (v639: the boss's white-hot blink is over: its warm edge)
		elif _white_hot and _flash < FLASH_TIME - WHITE_TIME:
			_white_hot = false
			_set_flash(true)   # (the white-hot blink is over: the warm pop)
		elif _popping and _flash < FLASH_TIME - POP_TIME:
			_popping = false
			_set_flash(true)   # (the pop is over: the hot edge, fading)

	if _anim and _hold_at >= 0.0:
		# (v619: the wind-up pose, held where it stopped until wind_release())
		if not _holding and _anim.current_animation_position >= _hold_at:
			_holding = true
			_anim.speed_scale = 0.0
		if _dead or not _anim.is_playing():
			wind_release()
		return
	if _anim:
		# Return to idle/run once a one-shot (attack, hit) finishes.
		if not _dead and not _held and (_anim.current_animation == "" or (not _anim.is_playing())):
			if not _queue.is_empty():
				play_named(_queue.pop_front())
			else:
				_play("run" if _moving else "idle", true)
		return
	if _dead:
		return
	# Placeholder animation: bob while walking, squash on attack.
	_bob += delta * (14.0 if _moving else 3.0)
	var bob_y := absf(sin(_bob)) * 0.12 if _moving else sin(_bob) * 0.02
	_punch = move_toward(_punch, 0.0, delta * 6.0)
	var squash := 1.0 + _punch * 0.2
	_model.position = Vector3(0, bob_y, -_punch * 0.15)
	_model.rotation = Vector3(-0.14 if _moving else 0.0, 0, sin(_bob * 0.5) * (0.07 if _moving else 0.0))
	_model.scale = Vector3(squash, 1.0 / squash, squash)


## Give the model a coloured glow after it's built (used for elite skeletons).
func set_tint(col: Color) -> void:
	_tint_mat = U.unlit(col)
	_tint_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_set_flash(false)


## Version 372: an elite's glow round its edges in `col`, on top of the overlay its kind
## already wears; the skeleton keeps its own colours (it used to be washed purple). Set
## again (a Fury elite raging), the new glow takes the old one's place.
var _under_rim: Material
var _has_rim := false

func set_rim(col: Color, power := 1.6) -> void:
	if not _has_rim:
		_under_rim = _tint_mat
		_has_rim = true
	var rim := rim_material(col, power)
	if _under_rim == null:
		_tint_mat = rim
	else:
		# v466 (review of 456, fix 7): on the END of the overlay's chain, like enrage(). Set as
		# the first pass's next_pass it cut off the rest: the Void Walker's starry glow and the
		# Clockwork Skeleton's brass edge were gone, and an elite lost its kind's glow pass.
		var m: Material = _under_rim.duplicate()
		var last := m
		while last.next_pass != null:
			last.next_pass = last.next_pass.duplicate()
			last = last.next_pass
		last.next_pass = rim
		_tint_mat = m
	_set_flash(false)


## A boss's second phase (version 121): a lasting glow in `col` round its edges, on top of
## whatever tint or overlay it already wears.
## Version 547 (review of 539, fix 5, "phase 2 is the same model with a tint"): a boss in
## phase 2 is cracked open: thin veins of light in its colour run over the whole body and
## pulse, on top of the rim glow.
const PHASE_CRACKS := """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.5, 0.2);
uniform float face_y = 0.0;   // (boss photo shoot, Dec 16 2026: above this height the cracks fade out)
varying vec3 opos;
void vertex() { opos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz; }
vec3 h3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}
float cracks(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		float d = length(g + h3(i + g) - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
void fragment() {
	float vein = 1.0 - smoothstep(0.06, 0.15, cracks(opos * 1.25));   // (v561, review of 552 fix 7: thicker and fewer, so they show at play distance; was 0.025-0.08 at x2)
	float pulse = 0.65 + 0.35 * sin(TIME * 5.0);
	// Boss photo shoot (Dec 16 2026): the face stays clear. Gold and white-hot cracks over the
	// whole body added up to a white-gold glare on the Pharaoh, the Forgemaster and the
	// Colossus that hid their faces in phase 2; now the cracks run up the body and fade out
	// below the head, and burn a little lower.
	float clear = face_y > 0.0 ? 1.0 - smoothstep(face_y * 0.58, face_y * 0.72, opos.y) : 1.0;
	ALBEDO = col * vein * 1.05 * pulse * clear;
}
"""
static var _crack_shader: Shader

## Version 686 (repair of fix 6): the glow of the cracks and the rim is the boss's colour made
## deeper and less bright. Pale colours (the Forgemaster's white-hot, the Tidecaller's sea
## foam, the Sporemother's pink) added over the whole body washed the sculpt out to a flat
## near-white shape in phase two: the clock face, the robes and the faces were gone.
static func glow_col(col: Color) -> Color:
	var g := Color.from_hsv(col.h, maxf(col.s, 0.75), col.v)
	var lum := g.get_luminance()
	if lum > 0.42:
		g = Color(g.r * 0.42 / lum, g.g * 0.42 / lum, g.b * 0.42 / lum)
	return g


func enrage(col: Color, face_y := 0.0) -> void:
	col = glow_col(col)
	# (boss photo shoot, Dec 16 2026: a boss's phase-2 rim is thinner and softer: with the
	# cracks it blew warm bosses out to a white-gold glare)
	var rim := rim_material(Color(col, 0.5 if soft_flash else 0.7), 2.8 if soft_flash else 2.2)
	if soft_flash:   # (a boss: the cracks of its second phase, then the rim)
		if _crack_shader == null:
			_crack_shader = Shader.new()
			_crack_shader.code = PHASE_CRACKS
		var cm := ShaderMaterial.new()
		cm.shader = _crack_shader
		cm.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
		cm.set_shader_parameter("face_y", face_y)
		cm.next_pass = rim
		rim = cm
	if _tint_mat == null:
		_tint_mat = rim
	else:
		# Version 450 (review of 446, fix 4): the rim goes on the END of the overlay's chain.
		# Set as the first pass's next_pass it cut off the rest of the chain: the Cinder
		# Colossus's glowing lava cracks (a later pass of its charring) went out in phase 2 and
		# it turned into a black shape.
		var m: Material = _tint_mat.duplicate()
		var last := m
		while last.next_pass != null:
			last.next_pass = last.next_pass.duplicate()
			last = last.next_pass
		last.next_pass = rim
		_tint_mat = m
	_set_flash(false)


var _body_overlay := false
var _hit_over := {}


func _set_flash(on: bool) -> void:
	if _flash_mat == null:
		# Version 296 (deep review fix 4): the skeletons' hit flash brightens them instead of
		# painting them solid white: a crowd hit by a volley turned into one white blob.
		# Version 386 (visual review of v383, fix 5): a warm hot-orange tint, not near-white:
		# added to pale bone, white made a hit skull one bright blob with no face.
		# v437 (12-critic review fix 5, "every enemy hit shows"): the faint orange add, a few
		# frames long, never showed in a still; critics saw "only a number". A hit now lights
		# the body's whole edge a hot white (the face inside keeps its shape, only lifted a
		# little), held a touch longer (FLASH_TIME), so each hit reads at a glance.
		var fsh := Shader.new()
		fsh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;\n" \
			+ "uniform vec3 col = vec3(1.0, 0.9, 0.72);\nuniform float fill = 0.22;\nuniform float edge = 1.0;\nuniform vec2 band = vec2(0.35, 0.8);\n" \
			+ "void fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
			+ "\tALBEDO = col * (fill + edge * smoothstep(band.x, band.y, rim));\n}\n"
		var fm := ShaderMaterial.new()
		fm.shader = fsh
		_flash_mat = fm
		var sm := ShaderMaterial.new()
		sm.shader = fsh
		# (v513, review of 509 fix 2: a boss's flash is its EDGE only, so the face and eyes
		# inside stay dark and a hit never blanks the face; a 0.26 fill whited it out)
		sm.set_shader_parameter("fill", 0.05)
		sm.set_shader_parameter("edge", 1.35)
		# Version 576 (review of 567, fix 4: "the hit flash bleaches the whole Forgemaster
		# white"): from the run camera a boss's many plates all face sideways, so a wide rim
		# band lit all of them. Only the outermost edge lights now, warm, not white.
		sm.set_shader_parameter("band", Vector2(0.66, 0.94))
		sm.set_shader_parameter("col", Vector3(1.0, 0.82, 0.55))
		sm.set_shader_parameter("edge", 1.0)
		_soft_flash_mat = sm
		# v453 (review of 446, fix 7): a skeleton's pop is PAINTED hot amber over its body,
		# white at the edge (it was a white light added on, which a pale bone or frost
		# skeleton, already near white, never showed). The shading inside still shows through.
		var psh := Shader.new()
		psh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;\n" \
			+ "uniform vec3 body = vec3(1.0, 0.97, 0.86);\n" \
			+ "void fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
			+ "\tfloat e = smoothstep(0.32, 0.8, rim);\n" \
			+ "\tALBEDO = mix(body, vec3(0.12, 0.03, 0.01), e);\n" \
			+ "\tALPHA = 0.42 + 0.54 * e;\n}\n"   # (v611, review of 609 fix 1: "the flash is a flat unlit cream or orange body tint that wipes out the sculpt": the body tint is see-through now, so the sculpt's own shading and face show inside the hot edge) (v467, review of 456 fix 8: pop by CONTRAST: a white-hot body inside a dark edge, which shows on pale bone and dark floors alike; the amber body with a white edge melted into warm floors)
		var pm := ShaderMaterial.new()
		pm.shader = psh
		_pop_mat = pm
		# v473 (review of 469, fix 4: a white pop never showed on bone-white or frost
		# skeletons, most of the cast): away from the hot floors the pop's body is a hot
		# red-orange inside a thick dark edge; on lava, fire and Blood Moon floors, white-hot.
		var wm := ShaderMaterial.new()
		wm.shader = psh
		wm.set_shader_parameter("body", Vector3(1.0, 0.42, 0.16))
		_warm_pop_mat = wm
		var wf := ShaderMaterial.new()   # (and the hot edge after it, orange on pale bone)
		wf.shader = fsh
		wf.set_shader_parameter("col", Vector3(1.0, 0.5, 0.18))
		wf.set_shader_parameter("fill", 0.3)
		_warm_flash_mat = wf
		var spm := ShaderMaterial.new()
		spm.shader = fsh
		spm.set_shader_parameter("col", Vector3(1.0, 1.0, 0.95))
		spm.set_shader_parameter("fill", 0.06)   # (a boss: lifted, not whited: at 0.42 the Tyrant's bones glowed through its crystals like an X-ray; v513: 0.3 still blanked the face, the edge carries it now)
		spm.set_shader_parameter("edge", 1.1)
		spm.set_shader_parameter("band", Vector2(0.62, 0.93))   # (v576: the outer edge only)
		_soft_pop_mat = spm
		# (v639: the boss's two-frame white-hot blink: its plates lit from the edge in, the
		# middle of each face lifted only a little, so the face and eyes still read)
		var bh := ShaderMaterial.new()
		bh.shader = fsh
		bh.set_shader_parameter("col", Vector3(1.0, 0.97, 0.88))
		# (v709, 12-critic review of 708, critics A and B: "the hit glow turns the Colossus,
		# the Forgemaster and the Tyrant into white ghosts in about one frame in four"; on a
		# boss already lit by its own lava or crystals the added white went past white. The
		# blink is capped: a lighter lift inside, the edge carries it.)
		bh.set_shader_parameter("fill", 0.09)
		bh.set_shader_parameter("edge", 0.95)
		bh.set_shader_parameter("band", Vector2(0.45, 0.9))
		_boss_hot_mat = bh
		# Version 540 (review of 539): a see-through skeleton in front of the hero flashes a
		# dim cool edge; the boss's white edge drew a bright scribble right over the hero.
		var tm := ShaderMaterial.new()
		tm.shader = fsh
		tm.set_shader_parameter("col", Vector3(0.5, 0.62, 0.85))
		tm.set_shader_parameter("fill", 0.02)
		tm.set_shader_parameter("edge", 0.55)
		_thin_hit_mat = tm
		# Version 554 (review of 552, fix 1): the skeleton a melee hero is hitting is often the
		# see-through one in front of them, so the white-hot pop (v545) never showed where the
		# blows land. Its first blink is now white-hot too, but thin: a white body at under half
		# strength inside a dark edge, so the hero still shows through it.
		var tsh := Shader.new()
		tsh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;\n" \
			+ "void fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
			+ "\tfloat e = smoothstep(0.32, 0.8, rim);\n" \
			+ "\tALBEDO = mix(vec3(1.0, 0.98, 0.9), vec3(0.12, 0.03, 0.01), e);\n" \
			+ "\tALPHA = 0.4 + 0.45 * e;\n}\n"
		var tp := ShaderMaterial.new()
		tp.shader = tsh
		_thin_pop_mat = tp
		# (v670: the two solid white frames: the whole body white, only a thin dark line round
		# it so its shape still reads against a pale floor)
		var ssh := Shader.new()
		ssh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;\n" \
			+ "uniform vec3 tint = vec3(1.0, 0.8, 0.4);\n" \
			+ "void fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
			+ "\tfloat lit = clamp(dot(normalize(NORMAL), normalize(vec3(-0.35, 0.75, 0.55))), 0.0, 1.0);\n" \
			+ "\tvec3 body = mix(vec3(1.0, 0.96, 0.88), tint, 0.2) * (0.38 + 0.62 * lit);\n" \
			+ "\tbody *= mix(1.0, 0.68, smoothstep(0.35, 0.8, rim));\n" \
			+ "\tALBEDO = mix(body, vec3(0.16, 0.05, 0.02), smoothstep(0.8, 0.98, rim));\n" \
			+ "\tALPHA = 1.0;\n}\n"   # (v724, review of 708 fix 4: "a shaded hit flash": lit from the top left, so a struck skeleton is a white figure with its own form, not a flat paper cut-out)
		_solid_mat = ShaderMaterial.new()
		_solid_mat.shader = ssh
	if _hero_flash_mat == null:
		# Version 216 (review 2 fix #4): a red edge round the hero, painted over (not added
		# to) the outfit, so a blue hero doesn't turn purple like an elite skeleton.
		# Version 403 (re-review of v400, fix 3): the whole body flushes red now (0.42 over
		# the body, the edge stronger), held a little longer: the hurt shows on the hero.
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never;\n" \
			+ "uniform float white = 0.0;\nuniform float fill = 0.0;\n" \
			+ "void fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
			+ "\tfloat e = smoothstep(0.42, 0.9, rim);\n\tALBEDO = mix(vec3(1.0, 0.95, 0.9), mix(vec3(1.0, 0.16, 0.1), vec3(1.0, 0.86, 0.45), white), e);\n\tALPHA = max(e * 0.95, fill);\n}\n"   # (v687, review of 686: "the hurt flush turns the hero danger red, and on the hazard floors she melts into the warnings": the body flushes white-hot now, the edge stays red, gold on the red floors)   # (v592, review of 582 fix 4: "the hurt flash bleaches the Knight bone-white in a pile of skeletons": no wash over the body at all now, only a bright edge, warm gold not bone white, so the hero keeps their own colours)   # (v474, review of 469 fix 5: a red EDGE round the hurt hero; at 0.2 over the body a hurt Mage turned all red and lost the hero colour)   # (v437: 0.42 red over the body read as a red jelly blob; a hot red edge round the hero now)
		_hero_flash_mat = ShaderMaterial.new()
		_hero_flash_mat.shader = sh
	var warm := not (Floors.hot() or Floors.blood_moon()) and _warm_pop_mat != null
	var pop: Material = _warm_pop_mat if warm and not _white_hot else _pop_mat
	var after: Material = _warm_flash_mat if warm else _flash_mat
	var hit_mat: Material = _hero_flash_mat if hero_flash else ((_soft_pop_mat if soft_flash else pop) if _popping else (_soft_flash_mat if soft_flash else after))
	if on and soft_flash and _boss_hot and _boss_hot_mat != null and not hero_flash:
		hit_mat = _boss_hot_mat
	if on and not hero_flash and not soft_flash and hit_ink.a > 0.0:
		hit_mat = _elite_hit(hit_ink)   # (v596: an elite flashes in its own colour)
	if on and _solid_white and not hero_flash and not soft_flash and _solid_mat != null:
		hit_mat = _solid_mat   # (v670: the first two frames, elites too, are solid white)
	if on and _rim_hit and not _solid_white and not hero_flash and not soft_flash:
		# (v697: after the white frame, the edge alone: an elite's in its kind's colour, a
		# special's in the hero's shot colour, every other skeleton's white)
		hit_mat = _elite_hit(hit_ink if hit_ink.a > 0.0 and not _special_hot else _rim_col)
	var raw_hit: Material = hit_mat
	if on and _body_overlay and _tint_mat != null:
		# Version 387 (visual review of v383, fix 7): a body drawn by its overlay (the Star
		# Eater's night sky, the Cinder Skeleton's charring) keeps it when hit, with the flash
		# added on top; the flash used to replace it, so the bare bone showed for a moment.
		var key := [_tint_mat, hit_mat]
		if not _hit_over.has(key):
			var chained: Material = _tint_mat.duplicate()
			var last := chained
			while last.next_pass != null:
				last.next_pass = last.next_pass.duplicate()
				last = last.next_pass
			last.next_pass = hit_mat
			_hit_over[key] = chained
		hit_mat = _hit_over[key]
	var mat: Material = hit_mat if on else (_blink_material() if _blink_off else _tint_mat)
	if team_line and not on and not _dead and mat != null:
		mat = _with_you_rim(mat)
	elif foe and not soft_flash and not on and not _dead and not _blink_off and Game.graphics_level >= 2:   # (an extra pass per body: High only)
		# (745 review fix 2, "small dark skeletons disappear into the lava and forge floors;
		# you find them by their health bars"): a plain skeleton's edge catches a thin cool bone
		# light, so its shape reads on any floor, the dark ones most of all
		mat = _with_foe_rim(mat)
	var lined: Material = _with_outline(mat) if outline_me and (outlines or team_line) and not _dead else mat
	if _outline_set.is_empty():
		_pick_outline_meshes()
	var _xr := xray and xray_live and not _dead   # (hard-pass fix 1b: see xray_live)
	var seen: Material = _with_xray(lined) if _xr else lined
	# Version 361 (review of 357, fix 4): the hero's other pieces (shield, weapon, small
	# parts with no outline) mark where they are seen too. Unmarked, the ghost was drawn
	# over the hero's own shield and sword, so the hero looked see-through cyan with
	# nothing in front of them.
	var plain: Material = _marked_chain(mat) if _xr else mat
	# Version 401: the weapon is not part of the solid figure (a staff or crossbow drawn over
	# the heads of a pile looked pasted on): it keeps its line and its mark only.
	var arm: Material = _marked_chain(lined) if _xr else lined
	# v604 (review of 598, fix 6: "the Mage's bolt is the same lime as the hero line"): it was
	# the Mage's staff, its glowing tip ringed in the hero's lime line, read as a lime shot. In
	# a run what the hero holds (not a shield, part of the hero's shape) takes a dark line only.
	var arm_dark: Material = arm
	if team_line and outline_me and not _dead:
		var ld := _with_arm_line(mat)
		arm_dark = _marked_chain(ld) if _xr else ld
	for m in _meshes:
		if is_instance_valid(m):
			# (v543: each piece's hidden figure in that piece's own colours: one shared picture
			# painted the helmet and armour in the body's beige, a pale tan blob in a pile)
			var seen_m: Material = _with_xray(lined, _mesh_look(m)) if _xr else seen
			var held: Material = arm if str(m.name).contains("Shield") else arm_dark
			m.material_overlay = (held if m.has_meta("big") else seen_m) if _outline_set.has(m) else plain
			if team_line and xray and Game.graphics_level >= 1:
				_on_top(m, not on and not _dead and not _blink_off)
	for m in _marked:
		if is_instance_valid(m):
			m.material_overlay = _xray_mark if _xr else null
	if _wearing and not _skin_free.is_empty():
		# Version 663 (review of 662): the parts a place's skin leaves bare (the eyes, the
		# mage's hat, what the skeleton carries) keep their own look under the place's
		# linen, ink or soot, with their line and their flash.
		var bare: Material = raw_hit if on else (_blink_material() if _blink_off else _pre_overlay)
		var bare_lined: Material = _with_outline(bare) if outline_me and (outlines or team_line) and not _dead else bare
		for m in _skin_free:
			if is_instance_valid(m):
				m.material_overlay = bare_lined if _outline_set.has(m) else bare
	if see_through > 0:
		# (v442: a see-through skeleton drops its ink line and glow, keeps a hit's flash)
		for m in _meshes:
			if is_instance_valid(m):
				# (v539, review of 519 fix 10: the warm pop at 74% over a see-through body read
				# as a glowing orange ghost beside the hero; a see-through skeleton flashes with
				# the boss's white edge instead, light on its outline, not a hot body)
				# (v540: a skeleton gets the dim cool edge, a boss keeps its white one)
				var thin_hit: Material = (_soft_pop_mat if _popping else _soft_flash_mat) if soft_flash else (_thin_pop_mat if _white_hot else _thin_hit_mat)
				# (v596, 12-critic review of 582, fix 8: "a skeleton pressed on the hero fades into
				# a see-through smear, and you can't tell which elite it is"): while faded it keeps
				# a crisp edge, pale bone or the elite's own colour, so it still reads as itself.
				# (v724, review of 708 fix 4: "struck skeletons stay solid": a plain skeleton's hit
				# shows whole on a faded one too, the shaded white frame and then its rim, so a
				# blow in front of the hero lands on a body, not a ghost)
				# (its body pieces only: loose bits round it, an elite's wisps, keep the thin flash)
				var whole := _rim_hit and not hero_flash and not soft_flash and _outline_set.has(m)
				m.material_overlay = (hit_mat if whole or hero_flash or thin_hit == null else thin_hit) if on else _thin_edge(hit_ink)


## v596: the faded skeleton's edge, one material per colour (alpha 0 = plain bone).
static var _thin_edges := {}

static func _thin_edge(ink: Color) -> Material:
	var col := Color(0.93, 0.9, 0.82) if ink.a <= 0.0 else Color(ink.r, ink.g, ink.b).lightened(0.25)
	var key := col.to_html()
	if not _thin_edges.has(key):
		# (one shader for every colour, Dec 23 2026: each colour's own was made ready again the
		# first time a skeleton of that colour stood before the hero, in the middle of a fight)
		var sh: Shader = _thin_edges.get("_sh", null)
		if sh == null:
			sh = Shader.new()
			_thin_edges["_sh"] = sh
			sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;\n" \
				+ "uniform vec3 col;\nvoid fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
				+ "\tALBEDO = col;\n\tALPHA = smoothstep(0.55, 0.9, rim) * 0.85;\n}\n"
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", col)
		_thin_edges[key] = m
	return _thin_edges[key]


## v596 (fix 8: "use a coloured flash for elites instead of the white posterised one"): an
## elite's hit lights its body in its own colour with a white edge, so the hit says which elite.
static var _elite_hits := {}

## Every look a body flashes in (for the warm-up: warmup.gd). Made by the first body that is hit.
static func flash_kinds() -> Array:
	if _crack_shader == null:
		_crack_shader = Shader.new()
		_crack_shader.code = PHASE_CRACKS
	var cracks := ShaderMaterial.new()
	cracks.shader = _crack_shader
	return [_flash_mat, _solid_mat, _thin_pop_mat, _hero_flash_mat, _blink_material(), _elite_hit(Color.RED), _thin_edge(Color.RED),
		cracks, rim_material(Color.RED, 2.2)].filter(func(m): return m != null)


static func _elite_hit(ink: Color) -> Material:
	var key := ink.to_html()
	if not _elite_hits.has(key):
		var sh: Shader = _elite_hits.get("_sh", null)   # (one for every colour, as above)
		if sh == null:
			sh = Shader.new()
			_elite_hits["_sh"] = sh
			sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;\n" \
				+ "uniform vec3 col;\nvoid fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
				+ "\tfloat e = smoothstep(0.5, 0.88, rim);\n\tALBEDO = mix(col, vec3(1.0), e * 0.6);\n\tALPHA = 0.06 + 0.9 * e;\n}\n"   # (v603, review of 598 fix 5: "elite flash as a rim": a big elite's hit painted its whole body its colour at 55%, a bright blob over the hero in a pile; its edge lights now, the body keeps its look)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("col", Color(ink.r, ink.g, ink.b).lightened(0.35))
		_elite_hits[key] = m
	return _elite_hits[key]


## Version 442 (road to 9.5, rebuild 3, "the hero is always found"): a skeleton standing
## in front of the hero fades to see-through in a few steps (hero_clear.gd), so the hero shows
## through it in their own colours. 0 = solid, THIN_ALPHA.size() - 1 = most see-through.
## Only plain materials fade; a part with a custom shader keeps its look.
var see_through := 0
const THIN_ALPHA := [1.0, 0.55, 0.32, 0.18]
static var _thin_mats := {}
var _solid := {}   # mesh -> [material_override, surface overrides...] before fading


var _thin_list: Array = []

## `parts`: every piece to fade (an elite's crown and signs hang off the body, outside this
## visual's own meshes), taken when the fade starts; empty = this visual's own meshes.
func set_thin(step: int, parts: Array = []) -> void:
	step = clampi(step, 0, THIN_ALPHA.size() - 1)
	if step == see_through or (_dead and step > 0):
		return
	if see_through == 0:
		_thin_list = parts if not parts.is_empty() else Array(_meshes)
	see_through = step
	for g in _thin_list:
		# (production lookover, Dec 8: a hung part freed mid-fade, an elite's crown or sign,
		# stopped the fade with "Trying to cast a freed object"; look before casting)
		if not is_instance_valid(g):
			continue
		var m := g as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		if not _solid.has(m):
			var keep := [m.material_override]
			for i in m.mesh.get_surface_count():
				keep.append(m.get_surface_override_material(i))
			_solid[m] = keep
		var was: Array = _solid[m]
		if was[0] != null:
			m.material_override = was[0] if step == 0 else _thin_mat(was[0], step)
			continue
		for i in mini(m.mesh.get_surface_count(), was.size() - 1):
			var base: Material = was[i + 1] if was[i + 1] != null else m.mesh.surface_get_material(i)
			m.set_surface_override_material(i, was[i + 1] if step == 0 else _thin_mat(base, step))
	if step == 0:
		_solid.clear()
		_thin_list = []
	_set_flash(false)


## v539: what a see-through skeleton's colours are multiplied by: a cool, dim grey-blue.
const THIN_COOL := Color(0.5, 0.58, 0.74)


static func _thin_mat(base: Material, step: int) -> Material:
	var key := [base, step]
	var sm := base as ShaderMaterial
	if sm != null:
		# (the skeletons' own bone and skull shaders, Art._bone_material: a copy that fades)
		if not _thin_mats.has(key):
			var thin_sh := _thin_shader(sm.shader)
			if thin_sh == null:
				return base
			var t := sm.duplicate() as ShaderMaterial
			t.shader = thin_sh
			t.set_shader_parameter("thin_a", float(THIN_ALPHA[step]))
			t.next_pass = null
			_thin_mats[key] = t
		return _thin_mats[key]
	var b := base as BaseMaterial3D
	if b == null:
		return base
	if not _thin_mats.has(key):
		var t := b.duplicate() as BaseMaterial3D
		if t.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED or t.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# Version 461 (review of 456, fix 2): a faded skeleton still writes depth, so the
		# hero's stencil mark fails behind it and the hero is drawn solid on top in their own
		# colours (with no depth it blended over the hero, a pale smear on Low and High).
		t.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		t.albedo_color.a = b.albedo_color.a * float(THIN_ALPHA[step])
		# Version 539 (review of 519, fix 10: "the see-through skeleton is a glowing orange
		# ghost, brighter than the hero"): cool and dim, never warm or bright, so the hero is
		# the brightest thing in the pile.
		t.albedo_color = Color(b.albedo_color.r * THIN_COOL.r, b.albedo_color.g * THIN_COOL.g, b.albedo_color.b * THIN_COOL.b, t.albedo_color.a)
		t.emission_enabled = false
		t.next_pass = null
		_thin_mats[key] = t
	return _thin_mats[key]


static var _thin_shaders := {}

## A spatial shader's see-through copy: its alpha scaled by thin_a (depth still written, v461).
static func _thin_shader(src: Shader) -> Shader:
	if src == null:
		return null
	if _thin_shaders.has(src):
		return _thin_shaders[src]
	var code := src.code
	var f := code.find("void fragment()")
	if not code.strip_edges().begins_with("shader_type spatial;") or f < 0:
		_thin_shaders[src] = null
		return null
	var depth := 0
	var end := -1
	for i in range(code.find("{", f), code.length()):
		var ch := code[i]
		if ch == "{":
			depth += 1
		elif ch == "}":
			depth -= 1
			if depth == 0:
				end = i
				break
	if end < 0:
		_thin_shaders[src] = null
		return null
	var body := code.substr(f, end - f)
	var set_a := "\tALPHA *= thin_a;\n" if body.contains("ALPHA") else "\tALPHA = thin_a;\n"
	# (v539, review of 519 fix 10: grey-blue and dim, its glow put out; see _thin_mat)
	if body.contains("ALBEDO"):
		set_a = "\tALBEDO = mix(vec3(dot(ALBEDO, vec3(0.3, 0.59, 0.11))) * vec3(%.2f, %.2f, %.2f), ALBEDO * vec3(%.2f, %.2f, %.2f), 0.15);\n" % [THIN_COOL.r * 1.25, THIN_COOL.g * 1.25, THIN_COOL.b * 1.25, THIN_COOL.r, THIN_COOL.g, THIN_COOL.b] + set_a
	if body.contains("EMISSION"):
		set_a = "\tEMISSION *= 0.2;\n" + set_a
	code = code.substr(0, end) + set_a + code.substr(end)
	var rm := code.find("render_mode ")
	if rm >= 0:
		var line_end := code.find(";", rm)
		var line := code.substr(rm, line_end - rm)
		var keep := []
		for part in line.substr(12).split(","):
			if not part.strip_edges().begins_with("depth_draw"):
				keep.append(part.strip_edges())
		keep.append("depth_draw_always")   # (v461: see _thin_mat)
		code = code.substr(0, rm) + "render_mode " + ", ".join(keep) + code.substr(line_end)
	else:
		code = code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode depth_draw_always;")
	code = code.replace("shader_type spatial;", "shader_type spatial;\nuniform float thin_a = 1.0;")
	var sh := Shader.new()
	sh.code = code
	_thin_shaders[src] = sh
	return sh


## `inner` (may be null) after the stencil mark that says "the hero is seen here".
func _marked_chain(inner: Material) -> Material:
	_with_xray(null if inner == null else inner)   # makes the shared materials
	if inner == null:
		return _xray_mark
	var key := "mark:%d" % inner.get_instance_id()
	if not _xrayed.has(key):
		var head := _xray_mark.duplicate() as ShaderMaterial
		head.next_pass = inner
		_xrayed[key] = head
	return _xrayed[key]


## The pale flicker of a hero who can't be hurt just now (see _blink_off): a see-through
## white-cyan wash, brightest at the edges, over the outfit. (Version 401: a third as
## strong over the body; just after a hit, in a pile, the hero turned into a white ghost.
## Version 403: only a pale edge now, nothing over the body.)
static func _blink_material() -> ShaderMaterial:
	if _blink_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, cull_back, depth_draw_never;\n" \
			+ "void fragment() {\n\tfloat rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);\n" \
			+ "\tALBEDO = vec3(0.85, 0.98, 1.0);\n\tALPHA = clamp(pow(rim, 2.0) * 0.5, 0.0, 0.45);\n}\n"
		_blink_mat = ShaderMaterial.new()
		_blink_mat.shader = sh
	return _blink_mat


## The hero's own colour picture (the body's texture), for the hidden-hero figure (v424).
func _own_picture() -> Texture2D:
	for g in _meshes:
		if not is_instance_valid(g):
			continue
		var m := g as MeshInstance3D
		if m == null or not _outline_set.has(m) or m.has_meta("big") or not (m.mesh is ArrayMesh):
			continue
		var over := m.get_surface_override_material(0)
		var mat: Material = over if over else (m.mesh as ArrayMesh).surface_get_material(0)
		var sm := mat as StandardMaterial3D
		if sm != null and sm.albedo_texture != null:
			return sm.albedo_texture
	return null


## `inner` with the see-through silhouette (see xray). Two passes head the chain: the first
## marks every pixel where the hero can be seen (a stencil mark, drawing nothing), the second
## draws the silhouette with no depth test, but only on unmarked pixels: so it shows where
## something hides the hero, and never over the hero's own visible body.
func _with_xray(inner: Material, look: Array = []) -> Material:
	if _xray_mat == null:
		var mark := Shader.new()
		mark.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
stencil_mode write, compare_always, 3;
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }
"""
		_xray_mark = ShaderMaterial.new()
		_xray_mark.shader = mark
		_xray_mark.render_priority = 9
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode depth_draw_always, cull_back, shadows_disabled;
stencil_mode read, write, compare_greater_or_equal, 2;
// Version 543 (review of 539, fix 1): stencil 3 = the hero seen, 2 = the hidden figure; the
// figure draws over other pieces of itself (2) but never over the seen hero (3). It is
// depth-tested, pushed NEAR metres toward the camera (its shape on screen unchanged), so its
// own pieces hide each other properly: drawn with no depth test, the head inside the helmet
// was painted over the helmet, a pale tan blob in every pile.
uniform float near_k = 6.0;
void vertex() {
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 c = PROJECTION_MATRIX * vp;
	vec4 cs = PROJECTION_MATRIX * (vp + vec4(0.0, 0.0, min(near_k, -vp.z - 0.6), 0.0));
	POSITION = vec4(c.xy, cs.z / cs.w * c.w, c.w);
}
uniform vec4 col : source_color = vec4(0.4, 0.95, 1.0, 1.0);
uniform vec4 rimc : source_color = vec4(0.94, 1.0, 1.0, 1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float has_tex = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float use_tint = 0.0;
// Version 361 (review of 357, fix 4): a bright edge with only a faint fill (it was a
// solid cyan body at 38% that hid the outfit), so a hidden hero reads as an outline.
void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	// Version 377: thinner still, no fill (a hidden Rogue read as a see-through blue egg).
	// v390 (review v388 fix 2): a light fill again, now that the outline drawn on top gives
	// the hidden hero its real shape (no egg), so a hero under a crowd is a solid shape.
	// Version 401 (re-review of v400, fix 1): the 30% cyan fill read as a pale glass ghost
	// smeared over a pile of skeletons. A hidden hero is a solid figure in the hero's own
	// colour now: lit from above, darker below, a pale edge, nothing seen through it.
	// Version 412 (re-review of v410, fix 2): fresh critics still saw blue glass: fully solid
	// now, in two flat tones like a cartoon (no glassy sheen), with a hard light edge.
	float up = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	// (the dark tone stays near the light one: a deep shade read as holes in the figure)
	vec3 body = mix(col.rgb * 0.7, col.rgb * 1.0, smoothstep(0.4, 0.6, up));
	// Version 424 (re-review of v420, fix 3): a hidden hero wears their own colours (the
	// outfit, read off the hero's own picture, lifted and washed a little toward the hero's
	// colour), so a knight behind a boss still looks like the knight, not a gold coin.
	if (has_tex > 0.5) {
		vec3 own = texture(tex, UV).rgb;
		// (v437: less washed and less lifted, so it reads as the solid hero, not a pale ghost)
		// (v483, review of 479 fix 4: the Knight's own grey read as a grey ghost in a pile;
		// a third of the hero's strong colour now, and a thicker edge in it)
		// (v491, review of 489 fix 2: still read as a flat tan or pale glass figure; the
		// hero's real colours now, barely washed, with a lit top and a shaded underside so
		// the hidden hero has body like the visible one)
		own = mix(own, col.rgb, 0.12) * mix(0.68, 1.12, smoothstep(0.2, 0.8, up));
		body = own;
	}
	// Version 543 (review of 539, fix 1: "in piles the hero is a pale, washed-out ghost"):
	// the hidden hero is LIT by the room like the visible one (it was drawn unshaded, a flat
	// pale cut-out); its own colours, its own shading, a lift so cover's shadow never sinks it.
	if (has_tex > 0.5) {
		body = mix(texture(tex, UV).rgb * tint.rgb, col.rgb, 0.06);
	} else if (use_tint > 0.5) {
		body = mix(tint.rgb, col.rgb, 0.06);
	}
	ALBEDO = mix(body, rimc.rgb, step(0.7, rim) * rimc.a);
	EMISSION = body * 0.12;
	ROUGHNESS = 0.75;
	ALPHA = 1.0;
}
"""
		_xray_mat = ShaderMaterial.new()
		_xray_mat.shader = sh
		_xray_mat.render_priority = 10
	var xkey = inner if look.is_empty() else [inner, look[0], look[1]]
	if _xrayed.has(xkey):
		return _xrayed[xkey]
	var head := _xray_mark.duplicate() as ShaderMaterial
	var ghost := _xray_mat.duplicate() as ShaderMaterial
	ghost.set_shader_parameter("col", xray_color)
	var own: Texture2D = look[0] if not look.is_empty() else _own_picture()
	if own != null:
		ghost.set_shader_parameter("tex", own)
		ghost.set_shader_parameter("has_tex", 1.0)
	if not look.is_empty():
		ghost.set_shader_parameter("tint", look[1])
		ghost.set_shader_parameter("use_tint", 1.0)
	# (v437, fix 2: a white edge on the hidden figure still read as glass to a blind critic; the
	# edge is the hero's own strong colour now, the same as the line round the visible hero)
	ghost.set_shader_parameter("rimc", Color(hero_ink(xray_color), 1.0) if xray_rim.a <= 0.0 else xray_rim)
	head.next_pass = ghost
	ghost.next_pass = inner   # the flash and outline follow unchanged
	# v390 (review v388 fix 2, always see your hero): the outline itself is drawn on top of
	# whatever stands in front (a boss, a crowd, a pillar), in the line's own colour, so the
	# hero's whole shape shows through. The ghost above marks the hidden body, so the line
	# only draws outside the hero's shape, never across it.
	var lined := inner as ShaderMaterial
	# (v603: under a two-tone line the chain starts with the dark under-line; the edge takes
	# the bright line's colours, with a dark band of its own outside it)
	var under: ShaderMaterial = null
	if lined != null and lined.shader == _outline_shader and float(lined.get_shader_parameter("back")) > 0.0 \
			and lined.next_pass is ShaderMaterial:
		under = lined
		lined = lined.next_pass as ShaderMaterial
	if lined != null and lined.shader == _outline_shader:
		# (Dec 14 aura fix 6, the "lime speckle": the hero's own line marks the seen hero too.
		# Drawn first, it stood in front of the pieces behind it (the body round an arm, the
		# face round a helmet's rim), so their marks failed there and the hidden figure's
		# lime edge came through in specks along the hero's inner lines whenever the
		# silhouette was live. The line's shell, at its own width, marks 3 where it shows.)
		var w0 = lined.get_shader_parameter("width")
		var last := head
		for ln: ShaderMaterial in ([under, lined] if under != null else [lined]):
			var lw = ln.get_shader_parameter("width")
			var lb = ln.get_shader_parameter("back")
			var shell := ShaderMaterial.new()
			shell.shader = _shell_mark()
			shell.render_priority = 9
			shell.set_shader_parameter("width", float(lw) if lw != null else OUTLINE_WIDTH)
			shell.set_shader_parameter("back", float(lb) if lb != null else 0.0)
			last.next_pass = shell
			last = shell
		last.next_pass = ghost
		var edge := ShaderMaterial.new()
		edge.shader = _edge()
		edge.render_priority = 11
		for p in ["ink", "ink2", "cycle", "shine"]:
			edge.set_shader_parameter(p, lined.get_shader_parameter(p))
		var w = w0
		edge.set_shader_parameter("width", (float(w) if w != null else OUTLINE_WIDTH) * 1.25)   # a little bolder than the line it covers
		ghost.next_pass = edge
		if under != null:
			var edge_under := ShaderMaterial.new()
			edge_under.shader = _edge()
			edge_under.render_priority = 11
			edge_under.set_shader_parameter("ink", HERO_UNDER_INK)
			edge_under.set_shader_parameter("ink2", HERO_UNDER_INK)
			edge_under.set_shader_parameter("width", (float(w) if w != null else OUTLINE_WIDTH) * 1.25 * HERO_UNDER_WIDTH)
			ghost.next_pass = edge_under
			edge_under.next_pass = edge
			edge.render_priority = 12   # (every piece's dark band first, then every bright line over them)
		edge.next_pass = inner
	_xrayed[xkey] = head
	return head


## v543: a piece's own look for its hidden figure: [its picture or null, its colour].
func _mesh_look(m: MeshInstance3D) -> Array:
	if m.has_meta("xlook"):
		return m.get_meta("xlook")
	var mat: Material = m.material_override
	if mat == null and m.mesh != null and m.mesh.get_surface_count() > 0:
		mat = m.get_surface_override_material(0)
		if mat == null:
			mat = m.mesh.surface_get_material(0)
	var look := []
	var sm := mat as BaseMaterial3D
	if sm != null:
		look = [sm.albedo_texture, Color(sm.albedo_color, 1.0)]
	else:
		var shm := mat as ShaderMaterial
		var t = shm.get_shader_parameter("albedo_texture") if shm != null else null
		look = [t as Texture2D, Color(1, 1, 1, 1)] if t is Texture2D else []
	m.set_meta("xlook", look)
	return look


## The outline's shader drawn with no depth test, only where the hero's shape isn't (the
## stencil mark of 2), as a see-through pass after the marks and the ghost.
## Dec 14 aura fix 6: the outline's shell (the same push along the normals, so the same
## depth as the line drawn in the opaque pass) writing the seen-hero stencil mark (3) and
## nothing else.
static var _shell_shader: Shader

static func _shell_mark() -> Shader:
	if _shell_shader == null:
		outline_material()
		var code := _outline_shader.code
		code = code.replace("render_mode unshaded, cull_front, shadows_disabled;",
			"render_mode unshaded, cull_front, shadows_disabled, depth_draw_never;\nstencil_mode write, compare_always, 3;")
		code = code.replace("\tALBEDO = c;\n}", "\tALBEDO = vec3(0.0) * c;\n\tALPHA = 0.0;\n}")
		_shell_shader = Shader.new()
		_shell_shader.code = code
	return _shell_shader


static func _edge() -> Shader:
	if _edge_shader == null:
		outline_material()
		var code := _outline_shader.code
		code = code.replace("render_mode unshaded, cull_front, shadows_disabled;",
			"render_mode unshaded, cull_front, shadows_disabled, depth_test_disabled, depth_draw_never;\nstencil_mode read, compare_greater, 2;")   # (v543: off the hero, seen (3) or hidden (2))
		code = code.replace("\tALBEDO = c;\n}", "\tALBEDO = c;\n\tALPHA = 0.96;\n}")
		_edge_shader = Shader.new()
		_edge_shader.code = code
	return _edge_shader


func _pick_outline_meshes() -> void:
	var sized: Array = []
	for m in _meshes:
		if is_instance_valid(m) and m is MeshInstance3D and (m as MeshInstance3D).mesh and (m as MeshInstance3D).visible:
			var size := (m as MeshInstance3D).mesh.get_aabb().size * _scale_in_model(m)
			if m.has_meta("big"):   # weapons are drawn bigger in a run: rank them at their own size
				size /= maxf((m as MeshInstance3D).scale.x, 1.0)
			sized.append([size.x * size.y + size.y * size.z + size.x * size.z, m])
	sized.sort_custom(func(a, b): return a[0] > b[0])
	for i in mini(OUTLINE_PARTS, sized.size()):
		_outline_set[sized[i][1]] = true
	if _outline_set.is_empty():
		_outline_set[null] = true   # nothing to outline: don't look again


## A part's size relative to this character (the parts are scaled inside the model).
func _scale_in_model(n: Node) -> Vector3:
	var k := Vector3.ONE
	while n != null and n != self:
		if n is Node3D:
			k *= (n as Node3D).scale.abs()
		n = n.get_parent()
	return k


## Graphics changed (Settings or the automatic switch): redraw with or without outlines.
func refresh_outline() -> void:
	_set_flash(false)


## Version 665 (art from the review of 633): a material drawn over the whole body after it
## is built, like a look's "overlay" (the place's own skin for the common skeletons: the
## Tomb's linen wrappings, the Library's ink, the Foundry's soot; place_dress.gd). Whatever
## glow the body already wore is drawn after it. drop_overlay() takes it off again.
var _pre_overlay: Material
## v663: meshes a worn overlay leaves bare (set before wear_overlay).
var _skin_free: Array[GeometryInstance3D] = []
var _pre_under: Material
var _wearing := false

func wear_overlay(mat: Material) -> void:
	if _wearing:
		drop_overlay()
	_pre_overlay = _tint_mat
	var m: Material = mat
	if _tint_mat != null:
		m = mat.duplicate()
		m.next_pass = _tint_mat
	_pre_under = _under_rim
	if _has_rim:
		_under_rim = mat
	_tint_mat = m
	_body_overlay = true
	_wearing = true
	_set_flash(false)


func drop_overlay() -> void:
	if not _wearing:
		return
	_wearing = false
	_tint_mat = _pre_overlay
	_under_rim = _pre_under
	_body_overlay = false
	_pre_overlay = null
	_set_flash(false)


## The body was swapped (an elite's sculpt): find the meshes and outline parts again.
func rescan_meshes() -> void:
	_meshes.clear()
	_marked.clear()
	_outline_set.clear()
	_collect_meshes(_model)
	_pick_outline_meshes()
	_set_flash(false)


## The outline pass with `inner` (the tint, rim or flash) drawn after it. Cached per
## visual, so a flash doesn't build a new material every hit.
func _with_outline(inner: Material) -> Material:
	if _outlined.has(inner):
		return _outlined[inner]
	var m := outline_material()
	if line_ink.a > 0.0:
		# (v437, 12-critic review: a bright, wide line read as a flat lime paint smear on hard-
		# edged parts like the miner helmet; a deep shade of the colour reads as a rim)
		m.set_shader_parameter("ink", line_ink.darkened(0.45))
		m.set_shader_parameter("ink2", line_ink.darkened(0.15))
		m.set_shader_parameter("width", OUTLINE_WIDTH * 1.2)
	if team_line:
		# (v437, 12-critic review fix 2: the pale cyan line plus the cyan ring read as glass or
		# a halo; a thick line in the hero's own strong colour reads as a solid cartoon rim)
		# (v715, 12-critic review of 708 fix 2, "heroes that read in play": every critic saw a
		# helmet "in a thick lime sticker no skeleton has". The line is the dark cartoon ink the
		# bosses wear, a little bolder; the warm light on the hero's edges (_with_you_rim) and the
		# lime ring at the feet say "you" now.)
		m.set_shader_parameter("ink", HERO_LINE)
		m.set_shader_parameter("ink2", HERO_LINE)
		m.set_shader_parameter("width", HERO_LINE_W)
		m.next_pass = inner
		_outlined[inner] = m
		return m
	m.next_pass = inner
	_outlined[inner] = m
	return m


## v604: a dark line only, round what the hero holds in a run (see _set_flash).
var _arm_lined := {}

func _with_arm_line(inner: Material) -> Material:
	if _arm_lined.has(inner):
		return _arm_lined[inner]
	var m := outline_material()
	m.set_shader_parameter("ink", HERO_UNDER_INK)
	m.set_shader_parameter("ink2", HERO_UNDER_INK)
	m.set_shader_parameter("width", TEAM_WIDTH_RUN * 1.2)
	m.set_shader_parameter("back", 0.0)   # (read by _with_xray: never left unset)
	m.next_pass = inner
	_arm_lined[inner] = m
	return m


## v715: the hero's line in a run, the bosses' dark ink a little bolder (see _with_outline).
const HERO_LINE := Color(0.05, 0.025, 0.06)
const HERO_LINE_W := 0.0034

## v603: the hero's dark under-line, and how many times wider than the bright line it is.
const HERO_UNDER_INK := Color(0.03, 0.02, 0.05)
const HERO_UNDER_WIDTH := 1.7


## The mesh drawn again, inside out and pushed out a few pixels along its normals, in dark
## ink: only the rim shows around the model. The push is measured on screen, so near and
## far characters get the same line.
static func outline_material() -> ShaderMaterial:
	if _outline_shader == null:
		_outline_shader = Shader.new()
		_outline_shader.code = """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 ink : source_color = vec4(0.07, 0.035, 0.1, 1.0);
uniform vec4 ink2 : source_color = vec4(0.07, 0.035, 0.1, 1.0);
uniform float cycle = 0.0;
uniform float shine = 0.0;
uniform float width = 0.0026;
uniform float back = 0.0;
// Dec 17 (Jesse: "overall sharper bosses and heros"): the whole shell sits this far behind
// the model (metres, away from the camera). Pushed out on screen but at the model's own depth,
// the shell poked through every fold in front of it (hair over a face, a hat brim, armour
// plates) as broken black specks and stair-stepped dashes inside the body; set back, only the
// rim round the outside shows, as a clean line.
uniform float sink = 0.05;
void vertex() {
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * vp;
	// (v603: the hero's dark under-line sits a little behind their bright line, so the bright
	// one wins where both are drawn and only the dark band past it shows)
	float b = back + sink;
	if (b > 0.0) {
		vec4 cb = PROJECTION_MATRIX * (vp - vec4(0.0, 0.0, b, 0.0));
		clip.z = cb.z / cb.w * clip.w;
	}
	vec3 n = mat3(MODELVIEW_MATRIX) * NORMAL;
	vec2 d = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	float len = length(d);
	if (len > 0.0001) {
		d /= len;
	}
	d.x *= VIEWPORT_SIZE.y / max(VIEWPORT_SIZE.x, 1.0);
	clip.xy += d * width * 2.0 * clip.w;
	POSITION = clip;
}
vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
void fragment() {
	// A Master aura pulses between its two colours, or runs through gold, green, blue and
	// violet (never red-pink). The plain ink has ink2 the same, so it stays still.
	vec3 c = mix(ink.rgb, ink2.rgb, 0.5 + 0.5 * sin(TIME * 3.0));
	if (cycle > 0.5) {
		c = hsv2rgb(vec3(mix(0.12, 0.78, 0.5 + 0.5 * sin(TIME * 1.6)), 0.7, 1.0));
	}
	// The Crypt King's gold line: white glints sweep across it.
	if (shine > 0.5) {
		float s = pow(max(0.0, sin(dot(FRAGCOORD.xy, vec2(0.011, 0.017)) - TIME * 4.0)), 24.0);
		c = mix(c, vec3(1.0, 0.98, 0.9), s * 0.85);
	}
	ALBEDO = c;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _outline_shader
	m.set_shader_parameter("ink", OUTLINE_INK)
	m.set_shader_parameter("ink2", OUTLINE_INK)
	m.set_shader_parameter("width", OUTLINE_WIDTH)
	m.set_shader_parameter("back", 0.0)   # (v604 fix: read back by rim_boost and _with_xray; never unset)
	return m


func _placeholder(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var h: float = look.height
	var body := U.mat(look.body, 0.8)
	var accent := U.mat(look.accent, 0.6)
	var eyes := U.mat(look.eyes, 0.5, 3.0)

	U.capsule(root, h * 0.19, h * 0.5, body, Vector3(0, h * 0.36, 0))
	U.box(root, Vector3(h * 0.42, h * 0.08, h * 0.36), accent, Vector3(0, h * 0.26, 0))
	var head := U.sphere(root, h * 0.18, body, Vector3(0, h * 0.74, 0))
	U.sphere(root, h * 0.035, eyes, Vector3(-h * 0.07, h * 0.76, -h * 0.15))
	U.sphere(root, h * 0.035, eyes, Vector3(h * 0.07, h * 0.76, -h * 0.15))
	U.capsule(root, h * 0.06, h * 0.32, body, Vector3(-h * 0.25, h * 0.4, 0))
	U.capsule(root, h * 0.06, h * 0.32, body, Vector3(h * 0.25, h * 0.4, 0))
	var steel := U.mat(Color(0.55, 0.57, 0.62), 0.35)
	if look.get("bow", false):
		# A bow held out in front: short segments bent into an arc, plus a string.
		var wood := U.mat(Color(0.45, 0.28, 0.14), 0.7)
		var r := h * 0.24
		var c := Vector3(h * 0.3, h * 0.45, -h * 0.1)
		for i in 5:
			var a := (i - 2) * 0.38
			var seg := U.capsule(root, h * 0.022, h * 0.13, wood, c + Vector3(0, sin(a) * r, -cos(a) * r))
			seg.rotation.x = a
		U.box(root, Vector3(h * 0.008, r * 1.7, h * 0.008), U.unlit(Color(0.9, 0.9, 0.85)), c + Vector3(0, 0, -r * 0.55))
	else:
		var blade_len := 0.6 if look.get("shield", false) else 0.45
		U.box(root, Vector3(h * 0.05, h * 0.05, h * blade_len), steel if look.get("shield", false) else accent, Vector3(h * 0.3, h * 0.38, -h * blade_len * 0.4))
	if look.get("shield", false):
		var shield := U.cylinder(root, h * 0.2, h * 0.05, U.mat(look.accent.lightened(0.15), 0.5), Vector3(-h * 0.3, h * 0.28, -h * 0.12))
		shield.rotation.x = PI / 2
		U.sphere(root, h * 0.045, steel, Vector3(-h * 0.3, h * 0.48, -h * 0.17))
	if look.get("bomb", false):
		# A round black bomb strapped to the back, with a glowing fuse.
		U.sphere(root, h * 0.2, U.mat(Color(0.08, 0.08, 0.1), 0.4), Vector3(0, h * 0.5, h * 0.24))
		U.sphere(root, h * 0.05, U.mat(Color(1.0, 0.6, 0.1), 0.5, 4.0), Vector3(0, h * 0.74, h * 0.26))
	if look.get("helmet", false):
		var helm := U.sphere(root, h * 0.2, steel, Vector3(0, h * 0.78, 0.0))
		helm.scale = Vector3(1, 0.75, 1)
		U.box(root, Vector3(h * 0.04, h * 0.14, h * 0.04), steel, Vector3(0, h * 0.74, -h * 0.18))

	if look.get("hat", false):
		U.cylinder(root, h * 0.22, h * 0.03, accent, Vector3(0, h * 0.88, 0))
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = h * 0.13
		cone.height = h * 0.35
		var c := MeshInstance3D.new()
		c.mesh = cone
		c.material_override = accent
		c.position = Vector3(0, h * 1.07, 0)
		root.add_child(c)
	if look.get("hood", false):
		var hood := U.sphere(root, h * 0.21, accent, Vector3(0, h * 0.8, h * 0.04))
		hood.scale = Vector3(1, 0.9, 1)
	if look.get("horns", false):
		for side in [-1.0, 1.0]:
			var horn := U.capsule(head, h * 0.035, h * 0.2, accent, Vector3(side * h * 0.15, h * 0.13, 0))
			horn.rotation.z = -side * 0.6
	if look.get("crown", false):
		var gold := U.mat(Color(1.0, 0.78, 0.25), 0.3, 0.8)
		U.cylinder(root, h * 0.15, h * 0.05, gold, Vector3(0, h * 0.9, 0))
		for i in 5:
			var a := i / 5.0 * TAU
			U.box(root, Vector3.ONE * h * 0.06, gold, Vector3(cos(a) * h * 0.13, h * 0.97, sin(a) * h * 0.13))
	return root


## Version 219 (review 4 fix 31): the bosses' crown, made like the one on the game's icon
## (store/icon-512.png): a gold band that flares out a little, five tall points each with a
## gold ball on top, a red jewel in front and blue ones at the sides, over a dark red cap.
## (It was a flat cylinder with six gold blocks.) `s` is its radius, `y` its height.
static func _boss_crown(att: Node3D, s: float, y: float, tall_k := 1.0) -> void:
	var gold := U.mat(Color(1.0, 0.76, 0.22), 0.25, 0.5)
	var velvet := U.mat(Color(0.45, 0.04, 0.06), 0.9)
	U.sphere(att, s * 0.42, velvet, Vector3(0, y + s * 0.12, 0)).scale = Vector3(1, 0.55, 1)
	U.cone(att, s * 0.5, s * 0.26, gold, Vector3(0, y, 0), s * 0.56)
	for i in 5:
		var a := (i / 5.0) * TAU + PI * 0.5
		var at := Vector3(cos(a) * s * 0.47, y + s * 0.2, sin(a) * s * 0.47)
		var tall := (0.62 if i == 0 else 0.46) * tall_k
		U.cone(att, s * 0.15, s * tall, gold, at)
		U.sphere(att, s * 0.075, gold, at + Vector3.UP * s * (tall + 0.03))
	var red := U.mat(Color(1.0, 0.1, 0.12), 0.2, 0.6)
	var blue := U.mat(Color(0.25, 0.7, 1.0), 0.2, 0.6)
	U.sphere(att, s * 0.09, red, Vector3(0, y + s * 0.13, s * 0.55))
	for side in [-1.0, 1.0]:
		U.sphere(att, s * 0.06, blue, Vector3(side * s * 0.44, y + s * 0.13, s * 0.33))
