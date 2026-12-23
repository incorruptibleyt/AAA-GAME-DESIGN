class_name HeroStage
extends TextureRect
## A hero standing on a lit pedestal, drawn in its own little 3D world for the Heroes
## screen. They sway gently to show off their model; drag sideways to turn them around.
## A newly won or tried-on look gets a reveal (version 131): see reveal().

## Drawn at twice the screen size, so the model stays sharp on big phones.
const RENDER_SCALE := 2.0
const RENDER_SCALE_HIGH := 3.0
## Facing the camera, turned a little to the side.
const FRONT := PI - 0.35
## Version 388 (visual review of v383, fix 9): looks worn on the back (wings, a grand
## mantle) are shown from behind, turned a little to the side, with the shield put away
## (the Knight's shield hid the Phoenix Wings on sale).
const BACK := 0.5
var show_back := false
## Version 407 (re-review of v400, fix 7: prize pictures show the prize): a Legend Vault look
## is shown without the shield (it covered the body: Ember Steps and Stardust Steps read as
## one picture of a shield), and footsteps from higher up, on the floor they mark.
var hide_shield := false
## The Knight's raised-shield stance hides his chest, so only the Heroes screen (where the
## hero, not the outfit, is on show) asks for it; Style and prize stages keep him open.
var knight_block := false
## Art list of the 567 review: on the Heroes screen each hero does a short move of their own
## every few seconds (IDLE_MOVE), then goes back to their stance.
var idle_moves := false
var _flourish := 3.0
var steps := false
var back_angle := BACK   # (a grand set: from the side, so its mantle and crown both show)


## Version 410: turned this much more from FRONT (the Victory Knight faces the other way,
## so his raised shield doesn't cover his face).
var front_turn := 0.0
## Version 439 (12-critic review fix 9): a weapon on sale: the camera stands back and to the
## weapon's side, so a great two-hander and the hero holding it both fit in the arch.
var fit_weapon := false


func _rest() -> float:
	return back_angle if show_back else FRONT + front_turn

var _vp: SubViewport
var _full_size: Vector2i
var _root: Node3D
var _pivot: Node3D
var _visual: CharacterVisual
const STAGE_RIM := 0.5
const STAGE_RIM_POWER := 4.0
var _ring_mat: StandardMaterial3D
var _glow_ring: MeshInstance3D
var _gold_ring: MeshInstance3D
var _glow_mat: StandardMaterial3D
var _back_light: OmniLight3D
var _key: DirectionalLight3D
var _env: Environment
var _sparks: CPUParticles3D
var _tall := false
## (Dec 16 cosmetics fix 6: the Crypt Crown on a hood stands higher than any other crown;
## its points were cut off by the top of the picture)
var _taller := false
var _wide := false   # holding a great two-handed weapon (version 230)
## v583 (review of 582: the Bone Emperor's moment ended cut off at the brow): a hero seated
## on the Emperor's throne sits higher and wears a tall crown, framed whole.
var _seated := false
var _duo := false   # a Legend finisher is on show, on a skeleton beside the hero (version 397)
var _time := 0.0
## The reveal under way: seconds into it (-1 for none), how long it lasts, and the slot.
var _reveal_t := -1.0
var _reveal_len := 2.8
var _reveal_slot := ""
var _emoted := false
## After a glow's reveal the stage stays a little darker and the glow a little brighter,
## so the glow keeps reading while the player decides to wear it.
var _settle := 0.0
## Seconds left before a dragged hero eases back to the front.
var _hold := 0.0
## The hero on show (to put back after a rebuild) and whether the stage is drawing.
var _def := {}
var _gold := false
## The frame's colour: gold for a Master, then Diamond, Mythic and Legend (version 132).
var _frame_col := Color(1.0, 0.8, 0.3)
var _active := false
var _checking := false
## Repairs tried since the screen last opened (at most 3 per opening, 12 a session, so a
## phone that can't draw it never loops).
var _tries := 0
var _redressed := false   # this opening: the hero was put on again
static var _session_tries := 0
## Version 135: the size the stage asked for (the picture is drawn at a multiple of it).
var _stage_size := Vector2.ZERO
## Version 135: once the twice-size picture has failed on this phone, every stage is drawn
## at its own size for the rest of the session (a smaller picture for the graphics chip).
static var small := false
## Version 135: the live stage failed on this phone this session, even after every repair.
## The stages then show a ready-made picture of the hero (art/ui/heroes) straight away,
## while the live one keeps being tried underneath; it takes over again once it draws.
static var _live_failed := false
## Reported once a session: the first failure, and what fixed it (or that nothing did).
static var _told := false
## The test robot's way to see the repairs and the picture: every look says "empty".
static var fake_blank := false
var _portrait := false   # this stage shows the ready-made picture now
var _repair_step := ""   # this opening: the last repair tried
## Version 120: once a phone has drawn a stage with no see-through parts working, every
## stage after that draws on a solid backdrop instead (see _set_solid).
static var solid := false
var _solid_mat: ShaderMaterial


func _init(stage_size: Vector2) -> void:
	custom_minimum_size = stage_size
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_STOP
	_full_size = Vector2i(stage_size * RENDER_SCALE)
	_stage_size = stage_size
	_make_viewport()
	set_process(false)


## Version 398: the stage takes a new shape (the Heroes screen's pedestal is as tall as the
## phone leaves room for). The camera's view keeps its height, so a taller stage shows a
## bigger hero, drawn sharp at the new size, not a stretched picture.
func fit_to(sz: Vector2) -> void:
	if sz.x < 2.0 or sz.y < 2.0 or sz.is_equal_approx(_stage_size):
		return
	_stage_size = sz
	_full_size = Vector2i(sz * RENDER_SCALE)
	if _vp and _vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_vp.size = _draw_size()
	if _cam:
		_frame_camera(_tall)


func _make_viewport() -> void:
	_vp = SubViewport.new()
	# Version 135: made at its size once and kept (no growing from 1 pixel on every opening).
	_vp.size = _draw_size()
	_vp.own_world_3d = true
	_vp.transparent_bg = not solid
	# Version 120: no MSAA. The stage is drawn at twice its size and shrunk, which already
	# smooths the edges; MSAA on top of that was the one unusual thing about this little
	# picture on a phone's graphics chip, and the preview going blank came with it.
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_build_scene()
	if solid:
		_set_solid()


func _ready() -> void:
	texture = _vp.get_texture()
	if not solid:
		material = _see_through(soft_edge, soft_sides)


## Version 388 (visual review of v383, fix 9): the picture fades out at its edges, so a
## pedestal ring or a weapon reaching past it doesn't stop in a hard-cut box.
var soft_edge := false
## Version 676 (12-critic review of 662, fix 3: "tall phone: the 3D stage sits in a hard
## rectangle that clips the pedestal corners"): the picture fades out at its sides and foot
## only, so the set melts into the wall and the hero's head and crest at the top stay whole.
var soft_sides := false


var _cam: Camera3D


## A crowned hero stands taller: the camera steps back so the crown's points stay in view.
func _frame_camera(tall: bool) -> void:
	_tall = tall
	var f := _framing()
	_cam_at = f[1]
	_cam.transform = Transform3D(Basis.looking_at(f[1] - f[0]), f[0])
	_fit_set()


## Version 480 (review of 479 fix 1): going from one close-up tab to another (HEAD to
## WEAPON) kept the head close-up, as the lean-in amount did not change; now the camera
## glides to the new tab's framing.
var _cam_at := Vector3.ZERO
var _browse_was := ""
var _glide := 0.0


func _glide_camera(delta: float) -> void:
	_glide = maxf(_glide - delta, 0.0)
	var f := _framing()
	var k := 1.0 if _glide <= 0.0 else minf(1.0, delta * 7.0)
	var eye: Vector3 = _cam.position.lerp(f[0], k)
	_cam_at = _cam_at.lerp(f[1], k)
	_cam.transform = Transform3D(Basis.looking_at(_cam_at - eye), eye)


## Version 364 (visual review v357 fix 6): the camera this much nearer (the Heroes screen's
## stage is short and wide, and the hero stood small in it).
var close := 1.0


## Version 426 (re-review of v420, fix 9: "the big hero shows what you are browsing"): the
## slot whose looks are being browsed (Style tabs); the camera leans in on it, on the head
## for headwear and on the hands for weapons, and eases back for the rest.
var browse := ""
var _browse_k := 0.0


## Version 687 (12-critic review of 686: "on a wide phone the hero is sliced at the column's
## edges, horns, shoulders and crossbow cut off"): on a narrow stage the camera steps back until
## this much (metres) either side of the hero is in the picture, whoever stands there and
## whatever they hold. 0: off (the stage's `close` alone).
var min_half_w := 0.0
## Version 721 (review of 708, fix 3c: "compose each wide screen as a stage plus a panel, the
## hero large on a stage about 55% of the width"): metres of height the picture shows at the
## hero (0: off, `close` and min_half_w decide), whatever the picture's shape.
var view_h := 0.0
## (v721) The hero drawn this share of the picture's width left of its middle (the picture runs
## on under the wide Heroes panel, so the hero stands in the middle of the part you see).
var shift_x := 0.0
## (Dec 23 2026: on the Fold's inner screen the Style stage and a Legend look's page cut the
## ring, the hand and the raven's wing in straight lines) Set when the picture runs on past the
## part you see (under a panel, or off the screen's edge): how wide the part you see is. The
## camera fits the hero to that, not to the whole picture. 0: all of it is seen.
var seen_w := 0.0


func _seen_aspect() -> float:
	return (seen_w if seen_w > 2.0 else _stage_size.x) / _stage_size.y


## Moves a camera place sideways by `shift_x`, for how far away that camera stands.
func _shifted(f: Array) -> Array:
	if absf(shift_x) <= 0.0001 or _stage_size.y <= 2.0 or _cam == null:
		return f
	var half := absf((f[0] as Vector3).z - (f[1] as Vector3).z) * tan(deg_to_rad(_cam.fov * 0.5)) * (_stage_size.x / _stage_size.y)
	var side := Vector3(shift_x * 2.0 * half, 0, 0)
	return [(f[0] as Vector3) + side, (f[1] as Vector3) + side]


## How far back the camera stands: `close`, or further when a narrow stage needs it (min_half_w).
func _close_k() -> float:
	if view_h > 0.0 and _cam != null:
		var fv := _framing_far()
		var dv := absf((fv[0] as Vector3).z - (fv[1] as Vector3).z)
		return view_h / maxf(2.0 * dv * tan(deg_to_rad(_cam.fov * 0.5)), 0.001)
	if min_half_w <= 0.0 or _stage_size.y < 2.0 or _cam == null:
		return close
	var f := _framing_far()
	var dz := absf((f[0] as Vector3).z - (f[1] as Vector3).z)
	var aspect := _seen_aspect()
	return maxf(close, min_half_w / maxf(dz * tan(deg_to_rad(_cam.fov * 0.5)) * aspect, 0.001))


## The camera's usual place and the point it looks at.
func _framing() -> Array:
	var f := _framing_far()
	var c := _close_k()
	var down := Vector3(0, -(1.0 - minf(c, 1.25)) * 0.55, 0)   # (nearer, it looks a little lower: the feet stay in)
	var r := _shifted([f[1] + (f[0] - f[1]) * c + down, f[1] + down])
	if _browse_k > 0.001:
		var z := _shifted(_zoomed(browse if browse != "" else "head"))
		var k := _browse_k * 0.75
		r = [(r[0] as Vector3).lerp(z[0], k), (r[1] as Vector3).lerp(z[1], k)]
	return r


## (Aura re-score 2 fix 6: on the Fold the Style screen's IN A FIGHT window sat over the hero's
## head) Where the hero is drawn from `from_y` metres up to the top of their head (a crest, horns,
## a hood's point), `half_w` either side, in this picture's own coordinates, once the camera has
## settled on the tab being browsed. Empty before the stage is built.
func hero_rect(from_y := 1.0, half_w := 0.5) -> Rect2:
	if _cam == null or _pivot == null or _stage_size.x < 2.0 or _stage_size.y < 2.0 or size.x < 2.0 or size.y < 2.0:
		return Rect2()
	var keep := _browse_k
	_browse_k = 1.0 if browse in LEAN_SLOTS else 0.0
	var f := _framing()
	_browse_k = keep
	var inv := Transform3D(Basis.looking_at(f[1] - f[0]), f[0]).affine_inverse()
	var t := tan(deg_to_rad(_cam.fov * 0.5))
	var aspect := _stage_size.x / _stage_size.y
	var sc := minf(size.x / _stage_size.x, size.y / _stage_size.y)   # (drawn whole, centred: STRETCH_KEEP_ASPECT_CENTERED)
	var off := (size - _stage_size * sc) * 0.5
	var top := 2.35 if _tall else 2.1   # (a helmet's crest, horns, a hood's point)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for x in [-half_w, half_w]:
		for y in [from_y, top]:
			for z in [-0.3, 0.3]:
				var r: Vector3 = inv * (_pivot.position + Vector3(x, y, z))
				if r.z > -0.05:
					return Rect2()
				var sp := off + Vector2(0.5 * (1.0 + r.x / (-r.z * t * aspect)), 0.5 * (1.0 - r.y / (-r.z * t))) * _stage_size * sc
				lo = lo.min(sp)
				hi = hi.max(sp)
	return Rect2(lo, hi - lo)


func _framing_far() -> Array:
	if _duo:   # (v397: a finisher's skeleton stands beside the hero: both in the picture)
		return [Vector3(0.62, 1.55, 6.3), Vector3(0.62, 0.95, 0)]   # (v407: the skeleton was cut by the edge; v436: centred on the pair, nearer)
	if steps:   # (v407: from higher up, on the line of steps walking out towards the camera)
		return [Vector3(0, 3.6, 5.5), Vector3(0, 0.78, 0.8)]   # (the Barbarian's horns kept in)
	if _wide:
		var y := 0.15 if _tall else 0.0
		# (Dec 9 look-over fix 1: the sculpted Bjorn holds his great axe out on the other
		# side from the Knight; the camera stepped the wrong way and cut the axe head off)
		# (the forged weapons are drawn smaller now, so the camera stands nearer too)
		var x := 0.3 if str(_def.get("id", "")) == "barbarian" else -0.25
		return [Vector3(x, 1.5 + y, 5.9 + y * 4.0), Vector3(x, 0.92 + y, 0)]
	if fit_weapon:
		return [Vector3(-0.45, 1.65, 6.7), Vector3(-0.45, 1.0, 0)]
	if _seated:
		return [Vector3(0, 2.05, 7.4), Vector3(0, 1.5, 0)]
	if _taller:
		return [Vector3(0, 1.75, 6.6), Vector3(0, 1.25, 0)]
	if _tall:
		return [Vector3(0, 1.6, 6.0), Vector3(0, 1.1, 0)]
	return [Vector3(0, 1.45, 5.2), Vector3(0, 0.95, 0)]


## Where the camera moves in to during a reveal: up close on the head for headwear, on the
## hands for a weapon, nearer the whole hero for an outfit or glow, and further back and
## higher for an aura (its trail and the ring on the ground).
## The Style tabs the camera leans in on (v516: the glow and aura tabs too, each framed on
## its own slot: the ring at the feet, the whole hero in the aura).
const LEAN_SLOTS := ["head", "hold", "glow", "aura"]

func _zoomed(slot: String) -> Array:
	match slot:
		"head":
			# (a crown, horns or a halo reach well above the head: frame those whole)
			var y := 2.0 if _taller else (1.85 if _tall else 1.6)
			var off := 4.8 if _taller else (4.3 if _tall else 3.9)
			if _tall and _stage_size.y > 2.0:
				# (Dec 23 2026: antlers and petals are wide too, and on a narrow stage a tip met the frame)
				off = clampf(1.2 / (tan(deg_to_rad(_cam.fov * 0.5)) * _seen_aspect()), off, 6.2)
			return [Vector3(0, y + 0.15, off), Vector3(0, y, 0)]
		"hold":
			if fit_weapon:
				return _framing_far()
			# Version 607 (12-critic review of 598, fix 9: "the WEAPON tab keeps the full-body
			# shot"): the camera swings onto the hands and what they hold, the whole weapon in.
			var hf := _held_frame()
			if not hf.is_empty():
				return hf
			if _wide:
				# (v470, review of 469 fix 1: from 5 m the wide Style stage showed head to waist and
				# the weapon at the hip fell under the frame; now the whole hero, a little lower)
				var wx := 0.4 if str(_def.get("id", "")) == "barbarian" else -0.45
				return [Vector3(wx, 1.35, 6.6), Vector3(wx, 0.78, 0)]
			# (v439, 12-critic review fix 9: from 3.9 m a weapon swinging round in the spin
			# filled the screen, a giant flat crossbow at the camera; now the hero and the
			# weapon in their hand both stay inside the arch)
			# (v454, review of 446 fix 8: the weapon at the hip was cut off under the chest:
			# the camera looks lower and stands back, head to knees, the weapon in the middle)
			return [Vector3(-0.15, 1.15, 5.9), Vector3(-0.25, 0.76, 0)]
		"aura":
			var back := 5.7   # (v552: was 5.0 m; the Barbarian's horns touched the title)
			if str(_def.get("aura", {}).get("motif", "")) in ["dance", "jade"] and _stage_size.y > 2.0:
				# (Dec 23 2026: a dragon swims round them, wider than the hero: all of it in the picture)
				back = clampf(1.35 / (tan(deg_to_rad(_cam.fov * 0.5)) * _seen_aspect()), 7.2, 9.0)
				return [Vector3(0, 2.5, back), Vector3(0, 1.0, 0)]
			return [Vector3(0, 2.1, back), Vector3(0, 0.85, 0)]
		"glow":
			# (v516, review of 509 fix 8, "slot-framed previews": a glow is its ring, so the
			# camera looks down on the feet, the whole ring in the picture)
			# (v552, review of 539 fix 10: from 4.4 m the title cut the Barbarian's helmet
			# off; a step back and a little lower, head to ring with room above)
			return [Vector3(0, 3.0, 5.5), Vector3(0, 0.55, 0)]
	if _seated:
		return [Vector3(0, 2.2, 6.0), Vector3(0, 1.75, 0)]
	if _tall:
		return [Vector3(0, 1.55, 5.0), Vector3(0, 1.2, 0)]
	return [Vector3(0, 1.35, 4.6), Vector3(0, 1.0, 0)]


## Version 607: where the hands and what they hold stand, the hero turned to the front as
## at rest (worked out once per hero put on the stage), and a camera place that fits it.
var _held_cache: Array = []
var _held_for := ""
var _shown_at := 0.0

func _held_frame() -> Array:
	if _visual == null or not is_instance_valid(_visual) or not _visual.is_inside_tree():
		return []
	var who := str(_def.get("id", "")) + str(_def.get("style", {}).get("hold", ""))
	if who == _held_for:
		return _held_cache
	_held_for = who
	_held_cache = []
	var skel := Art._find_skeleton(_visual)
	if skel == null:
		return []
	# (the hands, as they move now: a held mesh's own box is where it was bound, not where
	# the hand has carried it, so the weapon is judged from the hands)
	var to_local := _pivot.global_transform.affine_inverse()
	var hands: Array[Vector3] = []
	for bn in ["handslot.r", "handslot.l"]:
		var bi := skel.find_bone(bn)
		if bi >= 0:
			hands.append(to_local * (skel.global_transform * skel.get_bone_global_pose(bi).origin))
	if hands.size() < 2:
		return []
	var rest := Transform3D(Basis(Vector3.UP, _rest()), _pivot.position)
	var c: Vector3 = rest * (hands[0].lerp(hands[1], 0.35) + Vector3(0, 0.22, 0))
	var reach := clampf(hands[0].distance_to(hands[1]) + 1.05, 1.35, 1.9)
	var dist := reach * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) * 1.2
	_held_cache = [c + Vector3(0.0, dist * 0.14, dist), c]
	if _time - _shown_at < 0.3:
		_held_for = ""   # (just put on: the hands may not be in their pose yet; look again)
	return _held_cache


func _build_scene() -> void:
	var cam := Camera3D.new()
	cam.fov = 30.0
	_cam = cam
	_frame_camera(false)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.72)
	env.ambient_light_energy = 0.7
	cam.environment = env
	_vp.add_child(cam)
	_root = Node3D.new()
	_vp.add_child(_root)
	# A warm key light from the front left, and a coloured light behind in the hero's colour.
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-30), 0)
	key.light_energy = 1.3
	key.light_color = Color(1.0, 0.93, 0.82)
	_root.add_child(key)
	_key = key
	_env = env
	_back_light = OmniLight3D.new()
	_back_light.position = Vector3(0, 2.2, -1.6)
	_back_light.omni_range = 5.0
	_back_light.light_energy = 2.5
	_root.add_child(_back_light)
	# The pedestal: a stone drum with a glowing ring and a soft pool of light on top.
	var drum := U.cylinder(_root, 1.15, 0.3, U.mat(Color(0.16, 0.15, 0.19), 0.9), Vector3(0, -0.3, 0))
	drum.mesh = drum.mesh.duplicate()   # U's meshes are shared: copy before changing it
	(drum.mesh as CylinderMesh).radial_segments = 48
	var torus := TorusMesh.new()
	torus.inner_radius = 1.08
	torus.outer_radius = 1.2
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	_ring_mat = U.unlit(Color.WHITE).duplicate()
	ring.material_override = _ring_mat
	ring.scale = Vector3(1, 0.4, 1)
	_root.add_child(ring)
	# Hero Mastery level 10: a gold frame round the pedestal.
	var gold := TorusMesh.new()
	gold.inner_radius = 1.22
	gold.outer_radius = 1.3
	_gold_ring = MeshInstance3D.new()
	_gold_ring.mesh = gold
	_gold_ring.material_override = U.unlit(Color(1.0, 0.8, 0.3))
	_gold_ring.scale = Vector3(1, 0.4, 1)
	_gold_ring.position = Vector3(0, -0.02, 0)
	_gold_ring.visible = false
	_root.add_child(_gold_ring)
	_glow_mat = U.unlit(Color.WHITE, U.soft_circle()).duplicate()
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	U.floor_quad(_root, Vector2(2.6, 2.6), _glow_mat, Vector3(0, 0.01, 0))
	# Version 172: the Glow's ring of light on the pedestal's top, as it is at the hero's feet
	# in a run (flames, ice, lightning, stars or runes: LookFx.ring).
	_glow_ring = LookFx.ring(Color.WHITE, null, "flow", 1.5, 0.52)
	_glow_ring.position = Vector3(0, 0.02, 0)
	_root.add_child(_glow_ring)
	_pivot = Node3D.new()
	_pivot.rotation.y = _rest()
	_root.add_child(_pivot)
	# A reveal's burst of sparks, rising from the pedestal round the hero.
	_sparks = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var sm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	q.material = sm
	_sparks.mesh = q
	_sparks.amount = 48
	_sparks.lifetime = 1.3
	_sparks.one_shot = true
	_sparks.explosiveness = 0.85
	_sparks.emitting = false
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = 1.0
	_sparks.emission_ring_inner_radius = 0.6
	_sparks.emission_ring_height = 0.1
	_sparks.direction = Vector3.UP
	_sparks.spread = 25.0
	_sparks.initial_velocity_min = 1.2
	_sparks.initial_velocity_max = 3.0
	_sparks.gravity = Vector3(0, -1.2, 0)
	_sparks.damping_min = 0.8
	_sparks.damping_max = 1.6
	_sparks.scale_amount_min = 0.6
	_sparks.scale_amount_max = 1.6
	_sparks.position = Vector3(0, 0.1, 0)
	_root.add_child(_sparks)


## Version 624 (12-critic review of 609, fix 4: "give each hero a built 3D set: Knight banners
## and a weapon rack, Rogue crates, rope and a lantern, Barbarian an anvil and fire"; "the
## Mage's dome brought down into view"): the hero's own set, in 3D round the pedestal, on the
## Heroes screen and the Style screen (set_place). Plain shapes in the hero's colours, lit by
## the stage's lights and one light of their own, each with one thing that moves: the Knight's
## banners stir, the Rogue's lantern swings, the Barbarian's forge spits embers, and the Mage's
## book turns its pages over a slowly turning orrery.
var _place := ""
var _place_bits: Node3D
var _place_anim: Array = []   # [node, kind, phase]
## How far out to the sides and back the set stands (the pedestal is 1.15 across).
const SET_X := 1.75
const SET_Z := -1.35
const SET_FLOOR := -0.3

func set_place(id: String) -> void:
	if id == _place and (_place_bits != null or id == ""):
		return
	_place = id
	_place_anim.clear()
	_moment_clear()
	if _place_bits != null:
		_place_bits.queue_free()
		_place_bits = null
	_set_sides.clear()   # (v719: they went with the old set; a freed side broke _fit_set)
	if id == "" or _root == null:
		return
	_place_bits = Node3D.new()
	_place_bits.name = "HeroSet"
	_root.add_child(_place_bits)
	var ring: Color = Heroes.get_hero(id).get("ring", Color(0.6, 0.5, 1.0))
	match id:
		"knight":
			_set_keep(_place_bits, ring)
		"rogue":
			_set_den(_place_bits, ring)
		"warden":
			_set_gaol(_place_bits, ring)
		"barbarian":
			_set_forge(_place_bits, ring)
		"mage":
			_set_study(_place_bits, ring)
		"bazaar":
			_set_bazaar(_place_bits)
	for m in _place_bits.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (v659: the set's sides, drawn in so that nothing on them is cut by the picture's edge)
	_set_sides.clear()
	for c in _place_bits.get_children():
		if c is Node3D and absf((c as Node3D).position.x) > 0.9:
			_set_sides.append([c, (c as Node3D).position.x])
	_fit_set()


func _set_tick(delta: float) -> void:
	if _place_bits == null:
		return
	_moment_tick(delta)
	for a in _place_anim:
		var n: Node3D = a[0]
		if not is_instance_valid(n):
			continue
		var ph: float = a[2]
		match str(a[1]):
			"banner":   # (cloth stirring in a draught)
				n.rotation.x = sin(_time * 1.3 + ph) * 0.07
				n.rotation.z = sin(_time * 0.9 + ph * 1.7) * 0.035
			"swing":   # (the lantern on its chain)
				n.rotation.z = sin(_time * 1.6 + ph) * 0.16
				n.rotation.x = sin(_time * 1.1 + ph) * 0.05
			"spin":
				n.rotation.y += delta * ph
			"bob":
				if not n.has_meta("y0"):
					n.set_meta("y0", n.position.y)
				n.position.y = float(n.get_meta("y0")) + sin(_time * 1.8 + ph) * 0.06
			"page":   # (a page lifting over the spine and falling back)
				n.rotation.z = -PI * 0.5 + (0.5 - 0.5 * cos(fmod(_time * 0.7 + ph, TAU))) * PI
			"flicker":
				(n as OmniLight3D).light_energy = float(n.get_meta("e", 1.0)) * (0.82 + 0.18 * sin(_time * 13.0 + ph) * sin(_time * 7.3))


func _set_anim(n: Node3D, kind: String, ph := 0.0) -> void:
	_place_anim.append([n, kind, ph])


func _glow_light(parent: Node3D, col: Color, energy: float, rng: float, at: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	l.position = at
	l.set_meta("e", energy)
	parent.add_child(l)
	_set_anim(l, "flicker", randf() * 6.0)
	return l


## Version 659 (12-critic review of 633, fix 6: "the Keep, Forge and Den share one stone arch
## and camera; the anvil a grey block cut off by the screen edge"; "give each hero a signature
## moment on their set that a still can catch: the Barbarian hammers sparks off the anvil, the
## Mage's books fly, the Knight blocks an arrow, the Rogue flicks a knife"): on the Heroes
## screen (set_moments) each hero's move every few seconds is a moment on their own set. The
## Knight takes an arrow on his shield and it glances off in sparks; the Barbarian swings and
## his forge roars up, the anvil throwing a fountain of sparks; the Mage casts and her books
## lift off their stack and wheel round her; the Rogue throws and a knife thuds into her
## target, where it stays (three at most). The set's sides are drawn in to fit the picture.
var set_moments := false
var _set_sides: Array = []    # [node, x as built]
var _moment_bits: Node3D       # what a moment throws (an arrow, a knife)
var _moment_t := -1.0
var _moment_kind := ""
var _flare := 0.0              # the forge's roar, 1 at its height
var _fire: Array = []          # [flame, scale as built]
var _forge_light: OmniLight3D
var _forge_e := 2.4
var _hot_bar: StandardMaterial3D
var _anvil: Node3D
var _books: Array = []         # [book, transform in the stack]
var _target: Node3D            # the Rogue's target's face
var _stuck: Array[Node3D] = [] # her knives in it
const MOMENT_BOOKS := 2.9      # how long the books are up
const FLAME_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float phase = 0.0;
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.62, 1.0);
uniform vec4 warm : source_color = vec4(1.0, 0.56, 0.13, 1.0);
uniform vec4 deep : source_color = vec4(0.86, 0.2, 0.04, 1.0);
void vertex() {
	// upright, turned to the camera round its own upright line
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	float h = 1.0 - UV.y;   // 0 at the foot, 1 at the tip
	float t = TIME + phase;
	float sway = (sin(h * 6.0 - t * 7.0) * 0.6 + sin(h * 11.0 - t * 11.0 + 1.3) * 0.4) * 0.11 * h;
	float x = abs(UV.x - 0.5 + sway) * 2.0;
	float lick = 0.84 + 0.16 * sin(t * 8.0 + phase * 2.0) * sin(t * 5.3);
	float w = pow(clamp(1.0 - h / lick, 0.0, 1.0), 0.6) * (0.6 + 0.4 * smoothstep(0.0, 0.2, h));
	float body = 1.0 - smoothstep(w - 0.2, w, x);
	float inner = clamp(1.0 - x / max(w, 0.001), 0.0, 1.0);
	float core = (1.0 - smoothstep(0.25, 0.6, 1.0 - inner)) * (1.0 - smoothstep(0.25, 0.7, h));
	vec3 c = mix(deep.rgb, warm.rgb, smoothstep(0.05, 0.6, inner));
	c = mix(c, hot.rgb, core);
	ALBEDO = c;
	ALPHA = body * (1.0 - smoothstep(0.8, 1.0, h / lick));
}
"""
static var _flame_shader: Shader


## A tall licking flame standing at `at`, `w` wide and `h` high.
func _flame(parent: Node3D, at: Vector3, w: float, h: float, ph: float) -> MeshInstance3D:
	if _flame_shader == null:
		_flame_shader = Shader.new()
		_flame_shader.code = FLAME_CODE
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	q.center_offset = Vector3(0, h * 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = _flame_shader
	m.set_shader_parameter("phase", ph)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## The set's sides drawn in so their pieces stand inside the picture: as far out as the
## picture shows at the set's depth, less a margin, never wider than built.
func _fit_set() -> void:
	if _set_sides.is_empty() or _stage_size.y < 2.0 or _cam == null:
		return
	var f := _framing_far()
	var eye_z: float = f[1].z + (f[0].z - f[1].z) * _close_k()
	var half := absf(eye_z - SET_Z) * tan(deg_to_rad(_cam.fov * 0.5)) * (_stage_size.x / _stage_size.y)
	var k := clampf((half - 0.55) / SET_X, 0.62, 1.0)
	for p in _set_sides:
		if is_instance_valid(p[0]):
			(p[0] as Node3D).position.x = float(p[1]) * k


func _moment_clear() -> void:
	_moment_t = -1.0
	_moment_kind = ""
	_flare = 0.0
	_stuck.clear()
	_books.clear()
	_fire.clear()
	_forge_light = null
	_hot_bar = null
	_anvil = null
	_target = null
	_moment_bits = null


## Plays `id`'s moment on their set; false if there is no set to play it on.
func set_moment(id: String) -> bool:
	if not set_moments or _place != id or _place_bits == null or _visual == null or show_back:
		return false
	if _moment_bits == null or not is_instance_valid(_moment_bits):
		_moment_bits = Node3D.new()
		_moment_bits.name = "Moment"
		_place_bits.add_child(_moment_bits)
	_moment_kind = id
	_moment_t = 0.0
	match id:
		"knight":
			_moment_arrow()
		"barbarian":
			_moment_forge()
		"mage":
			if not _visual.play_named("Spellcast_Raise"):
				_visual.play_named("Spellcasting")
			Sfx.play("flutter", 0.6)
		"rogue":
			_moment_knife()
		"warden":
			_visual.play_named("1H_Melee_Attack_Chop")
			Sfx.play("swing", 0.7)
		_:
			return false
	return true


func _moment_tick(delta: float) -> void:
	if _flare > 0.0:
		_flare = maxf(0.0, _flare - delta * 0.75)
	for f in _fire:
		var fl: Node3D = f[0]
		if is_instance_valid(fl):
			var b: Vector3 = f[1]
			fl.scale = Vector3(b.x * (1.0 + 0.45 * _flare), b.y * (1.0 + 1.1 * _flare), b.z)
	if _forge_light != null and is_instance_valid(_forge_light):
		_forge_light.set_meta("e", _forge_e * (1.0 + 2.2 * _flare))
	if _hot_bar != null:
		_hot_bar.emission = Color(1.0, 0.45, 0.12).lerp(Color(1.0, 0.92, 0.7), _flare)
		_hot_bar.emission_energy_multiplier = 2.5 + 3.0 * _flare
	if _moment_t < 0.0:
		return
	_moment_t += delta
	if _moment_kind == "mage":
		_books_fly(_moment_t)
	if _moment_t > 4.0:
		_moment_t = -1.0


## The Knight: an arrow comes in from the side, he takes it on his shield, it glances off in
## sparks, spins away and lies on the floor a moment.
const KNIGHT_BLOCK_TURN := 0.6   # (v664) radians toward the arrow

func _moment_arrow() -> void:
	for n in ["Block_Hit", "Block", "Block_Attack"]:
		if _visual.play_named(n):
			break
	# Version 664 (re-review of 662: "the raised shield hides Sir Bram's face for the whole
	# moment"): he turns his shield side to the arrow, so the shield comes up beside his face,
	# not over it, and turns back to us once it has glanced off.
	var base_y := _visual.rotation.y
	_visual.rotation.y = base_y + KNIGHT_BLOCK_TURN
	var turn_back := _visual.create_tween()
	turn_back.tween_interval(1.1)
	turn_back.tween_property(_visual, "rotation:y", base_y, 0.35).set_trans(Tween.TRANS_SINE)
	_visual.force_update_transform()
	var hit := Vector3(0.42, 1.0, 0.45)
	for sh in _visual.find_children("*hield*", "MeshInstance3D", true, false):
		if (sh as Node3D).is_visible_in_tree():
			hit = _root.to_local((sh as Node3D).global_position) + Vector3(0.0, 0.08, 0.16)
			break
	var arrow := Node3D.new()
	_moment_bits.add_child(arrow)
	var inner := Node3D.new()
	inner.rotation.x = -PI * 0.5   # (built pointing up; this points it along the flight)
	arrow.add_child(inner)
	var wood := U.mat(Color(0.55, 0.38, 0.22), 0.8)
	U.cylinder(inner, 0.016, 0.72, wood, Vector3(0, -0.4, 0))
	U.cone(inner, 0.045, 0.14, U.mat(Color(0.78, 0.8, 0.86), 0.3), Vector3(0, 0.32, 0))
	for k in 2:   # (the fletching, in red)
		U.box(inner, Vector3(0.11 if k == 0 else 0.01, 0.16, 0.11 if k == 1 else 0.01), U.mat(Color(0.8, 0.18, 0.14), 0.8), Vector3(0, -0.34, 0))
	var from := hit + Vector3(2.6, 0.45, 1.5)
	arrow.position = from
	arrow.basis = Basis.looking_at(hit - from, Vector3.UP)
	var tw := arrow.create_tween()   # (bound to the arrow: gone with it if the set changes)
	tw.tween_interval(0.22)
	tw.tween_property(arrow, "position", hit, 0.24)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(arrow):
			return
		Sfx.play("clink", 0.8)
		_spark_burst(hit, Color(1.0, 0.85, 0.45), 26, 2.6)
		_moment_flash(hit, Color(1.0, 0.9, 0.6)))
	var off := hit + Vector3(0.75, 0.75, 0.55)
	tw.tween_property(arrow, "position", off, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(arrow, "rotation:z", 7.5, 0.7)
	tw.parallel().tween_property(arrow, "rotation:x", 3.0, 0.7)
	var down := Vector3(off.x + 0.25, 0.03, off.z + 0.1)
	tw.tween_property(arrow, "position", down, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		if is_instance_valid(arrow):
			arrow.rotation = Vector3(0.0, 1.2, 0.0))
	tw.tween_interval(1.4)
	tw.tween_property(arrow, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	tw.tween_callback(arrow.queue_free)


## The Barbarian: a great swing, and his forge roars up: the flames leap, the bar on the
## anvil goes white-hot and the anvil throws a fountain of sparks.
func _moment_forge() -> void:
	for n in ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice"]:
		if _visual.play_named(n):
			break
	var tw := _moment_bits.create_tween()
	tw.tween_interval(0.42)
	tw.tween_callback(func() -> void:
		_flare = 1.0
		if _anvil != null and is_instance_valid(_anvil):
			_moment_flash(_root.to_local(_anvil.to_global(Vector3(0.05, 1.0, 0.2))), Color(1.0, 0.6, 0.25))
		Sfx.play("ignite", 0.7)
		Sfx.play("clink", 0.6, 0.7)
		if _anvil != null and is_instance_valid(_anvil):
			_spark_burst(_root.to_local(_anvil.to_global(Vector3(0.05, 0.8, 0.0))), Color(1.0, 0.7, 0.25), 70, 4.2)
		if not _fire.is_empty() and is_instance_valid(_fire[0][0]):
			var hearth: Node3D = (_fire[0][0] as Node3D).get_parent()
			_spark_burst(_root.to_local(hearth.to_global(Vector3(0, 0.9, 0))), Color(1.0, 0.55, 0.15), 40, 2.4))


## The Mage's books, `t` seconds after she cast: up off the stack, round her on a tilted
## ring (low in front of her, high behind), each flapping, and back down onto the stack.
func _books_fly(t: float) -> void:
	var up := smoothstep(0.15, 0.75, t) * (1.0 - smoothstep(MOMENT_BOOKS - 0.6, MOMENT_BOOKS, t))
	for i in _books.size():
		var bk: Node3D = _books[i][0]
		if not is_instance_valid(bk):
			continue
		var home: Transform3D = _books[i][1]
		if up <= 0.001:
			bk.transform = home
			continue
		var stack := bk.get_parent() as Node3D
		var a := TAU * float(i) / float(_books.size()) + t * 2.3
		var p := Vector3(cos(a) * 0.95, 1.25 - 0.5 * sin(a), sin(a) * 0.75 - 0.1)
		var local := (stack.global_transform.affine_inverse() * _root.global_transform) * p
		var flap := Basis.from_euler(Vector3(sin(t * 15.0 + i) * 0.55, -a + PI * 0.5, sin(t * 9.0 + i * 1.7) * 0.25))
		bk.transform = Transform3D(home.basis.slerp(flap, up), home.origin.lerp(local, up))


## The Rogue: she throws, and a knife spins into her target and stays there.
func _moment_knife() -> void:
	if _target == null or not is_instance_valid(_target):
		return
	_visual.play_named("Throw")
	# Version 664 (re-review of 662: "partway through her crossbow hangs straight down into the
	# pedestal; the thrown knife is tiny"): the throw is made with the crossbow's hand, so the
	# crossbow is slung for the throw and back in her hand after it; the knife is bigger.
	var slung: Array = []
	for n in _visual.find_children("*Crossbow*", "MeshInstance3D", true, false):
		if (n as Node3D).visible:
			(n as Node3D).visible = false
			slung.append(weakref(n))
	if not slung.is_empty():
		# (back in her hand once the throw has played out and she is at rest again: at 0.95 s
		# it came back mid-follow-through and still hung down into the pedestal)
		var back := 1.6
		var ap := _visual.get("_anim") as AnimationPlayer
		if ap != null and ap.has_animation("Throw"):
			back = ap.get_animation("Throw").length + 0.35
		get_tree().create_timer(back).timeout.connect(func() -> void:
			for w: WeakRef in slung:
				var m := w.get_ref() as Node3D
				if m != null:
					m.visible = true)
	var ang := randf() * TAU
	var rr := sqrt(randf()) * 0.17
	var hit := _root.to_local(_target.to_global(Vector3(cos(ang) * rr, 0.05, sin(ang) * rr)))
	var from := Vector3(-0.32, 1.25, 0.3)   # (her throwing hand, on the left as you look at her)
	var knife := Node3D.new()
	_moment_bits.add_child(knife)
	var spin := Node3D.new()
	knife.add_child(spin)
	var inner := Node3D.new()
	inner.rotation.x = -PI * 0.5   # (built pointing up; this points it along the flight)
	spin.add_child(inner)
	U.box(inner, Vector3(0.05, 0.22, 0.012), U.mat(Color(0.82, 0.84, 0.9), 0.25), Vector3(0, 0.11, 0))
	U.box(inner, Vector3(0.12, 0.025, 0.03), U.mat(Color(0.75, 0.6, 0.3), 0.4), Vector3.ZERO)
	U.box(inner, Vector3(0.035, 0.13, 0.035), U.mat(Color(0.2, 0.14, 0.1), 0.8), Vector3(0, -0.075, 0))
	var dir := (hit - from).normalized()
	knife.position = from
	knife.basis = Basis.looking_at(dir, Vector3.UP)
	knife.scale = Vector3(2.0, 2.0, 2.0)   # (v664: was 1.3, a speck from the Heroes screen's camera)
	knife.visible = false
	var tw := knife.create_tween()
	tw.tween_interval(0.3)
	tw.tween_callback(func() -> void:
		if is_instance_valid(knife):
			knife.visible = true
			Sfx.play("dash", 0.5, 1.3))
	tw.tween_property(knife, "position", hit - dir * 0.1, 0.2)
	tw.parallel().tween_property(spin, "rotation:x", -TAU * 2.0, 0.2)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(knife):
			return
		spin.rotation.x = 0.0
		Sfx.play("snap", 0.7, 0.8)
		_spark_burst(hit, Color(0.7, 0.52, 0.3), 12, 1.2)
		_stuck.append(knife)
		if _stuck.size() > 3:
			var old: Node3D = _stuck.pop_front()
			if is_instance_valid(old):
				var ft := old.create_tween()
				ft.tween_property(old, "position:y", -0.25, 0.4).set_ease(Tween.EASE_IN)
				ft.tween_callback(old.queue_free))


## A flash of light at `at` that fades and is gone (the showcase's own stays till its end).
func _moment_flash(at: Vector3, c: Color) -> void:
	if _moment_bits == null or not is_instance_valid(_moment_bits):
		return
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = 3.2
	l.light_energy = 3.0
	l.position = at
	_moment_bits.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## A burst of sparks at `at` (in the stage's space), thrown up and out, falling as they fade.
func _spark_burst(at: Vector3, col: Color, n: int, speed: float) -> void:
	if _moment_bits == null or not is_instance_valid(_moment_bits):
		return
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var sm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	q.material = sm
	p.mesh = q
	p.amount = n
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -6.0, 0)
	p.damping_min = 0.5
	p.damping_max = 1.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.97, 0.85), col, Color(col.r, col.g * 0.4, col.b * 0.2, 0.0)])
	p.color_ramp = ramp
	p.position = at
	_moment_bits.add_child(p)
	p.emitting = true
	var pt := p.create_tween()   # (v661: bound to the sparks; a timer's lambda held them after the set was freed)
	pt.tween_interval(1.4)
	pt.tween_callback(p.queue_free)


## The Knight's keep: two banners in his colours with a gold lion's ring, and a rack of swords
## and a spear behind his shoulder.
func _set_keep(root: Node3D, ring: Color) -> void:
	var pole := U.mat(Color(0.32, 0.22, 0.14), 0.7)
	var gold := U.mat(Color(1.0, 0.76, 0.3), 0.35, 0.25)
	var cloth := U.mat(Color(ring.r * 0.55, ring.g * 0.55, ring.b * 0.75), 0.85)
	var steel := U.mat(Color(0.78, 0.8, 0.86), 0.3)
	for side in [-1.0, 1.0]:
		var x: float = side * SET_X
		U.cylinder(root, 0.045, 3.1, pole, Vector3(x, SET_FLOOR, SET_Z))
		var bar := U.cylinder(root, 0.03, 0.95, pole, Vector3(x, 2.55, SET_Z))
		bar.rotation.z = PI * 0.5
		bar.position = Vector3(x, 2.6, SET_Z + 0.05)
		U.sphere(root, 0.07, gold, Vector3(x, 2.83, SET_Z))
		var hang := Node3D.new()
		hang.position = Vector3(x, 2.58, SET_Z + 0.08)
		root.add_child(hang)
		U.box(hang, Vector3(0.82, 1.55, 0.03), cloth, Vector3(0, -0.8, 0))
		U.box(hang, Vector3(0.84, 0.07, 0.04), gold, Vector3(0, -0.06, 0.01))
		# (a swallowtail foot)
		for k in [-1.0, 1.0]:
			var tail := U.box(hang, Vector3(0.3, 0.42, 0.03), cloth, Vector3(k * 0.24, -1.68, 0))
			tail.rotation.z = k * 0.32
		var crest := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.17
		t.outer_radius = 0.25
		crest.mesh = t
		crest.material_override = gold
		crest.rotation.x = PI * 0.5
		crest.position = Vector3(0, -0.75, 0.04)
		hang.add_child(crest)
		U.sphere(hang, 0.1, gold, Vector3(0, -0.75, 0.05)).scale = Vector3(1, 1, 0.4)
		_set_anim(hang, "banner", side * 1.7)
	# the weapon rack, behind his right shoulder
	var rack := Node3D.new()
	rack.position = Vector3(-1.05, SET_FLOOR, SET_Z - 0.75)
	rack.rotation.y = 0.35
	root.add_child(rack)
	for k in [-1.0, 1.0]:
		U.box(rack, Vector3(0.08, 1.5, 0.08), pole, Vector3(k * 0.55, 0.75, 0))
	U.box(rack, Vector3(1.25, 0.07, 0.1), pole, Vector3(0, 1.3, 0))
	U.box(rack, Vector3(1.25, 0.07, 0.1), pole, Vector3(0, 0.25, 0.05))
	for k in 3:
		var sw := Node3D.new()
		sw.position = Vector3(-0.3 + 0.3 * k, 0.28, 0.08)
		sw.rotation.z = (k - 1) * 0.06
		rack.add_child(sw)
		U.box(sw, Vector3(0.09, 1.25, 0.025), steel, Vector3(0, 0.75, 0))
		U.box(sw, Vector3(0.32, 0.05, 0.06), gold, Vector3(0, 0.12, 0))
		U.box(sw, Vector3(0.05, 0.2, 0.05), pole, Vector3(0, 0.0, 0))
	var spear := Node3D.new()
	# (Dec 16 cosmetics fix 6: at the rack's inner end its tip stood up over the Knight's bare
	# head like a white spike; at the outer end it leans away from him)
	spear.position = Vector3(-0.72, 0.0, 0.12)
	spear.rotation.z = 0.12
	rack.add_child(spear)
	U.cylinder(spear, 0.025, 2.2, pole, Vector3.ZERO)
	U.cone(spear, 0.07, 0.3, steel, Vector3(0, 2.2, 0))


## The Rogue's den: crates stacked under a swinging lantern, a barrel with a coil of rope,
## and a sack.
func _set_den(root: Node3D, ring: Color) -> void:
	var wood := U.mat(Color(0.5, 0.33, 0.19), 0.85)
	var dark := U.mat(Color(0.24, 0.15, 0.09), 0.9)
	var rope := U.mat(Color(0.78, 0.64, 0.42), 0.9)
	var iron := U.mat(Color(0.2, 0.2, 0.24), 0.5)
	for c in [[Vector3(SET_X - 0.05, 0, SET_Z), 0.78, 0.2], [Vector3(SET_X + 0.05, 0.78, SET_Z - 0.05), 0.6, -0.35], [Vector3(SET_X + 0.75, 0, SET_Z - 0.7), 0.7, 0.5]]:
		var at: Vector3 = c[0]
		var s: float = c[1]
		var cr := Node3D.new()
		cr.position = Vector3(at.x, SET_FLOOR + at.y, at.z)
		cr.rotation.y = float(c[2])
		root.add_child(cr)
		U.box(cr, Vector3(s, s, s), wood, Vector3(0, s * 0.5, 0))
		for k in [-1.0, 1.0]:   # (the planks' dark edges and a cross brace)
			U.box(cr, Vector3(s + 0.02, 0.06, s + 0.02), dark, Vector3(0, s * 0.5 + k * s * 0.42, 0))
		var brace := U.box(cr, Vector3(0.07, s * 1.3, 0.02), dark, Vector3(0, s * 0.5, s * 0.5 + 0.01))
		brace.rotation.z = 0.78
	# the barrel and its coil of rope
	var bx := -SET_X
	var barrel := U.cylinder(root, 0.4, 0.95, wood, Vector3(bx, SET_FLOOR, SET_Z))
	barrel.scale = Vector3(1, 1, 1)
	for y in [0.15, 0.8]:
		var band := U.cylinder(root, 0.415, 0.06, iron, Vector3(bx, SET_FLOOR + y, SET_Z))
		band.scale = Vector3(1, 1, 1)
	for k in 3:
		var coil := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.16 - 0.025 * k
		t.outer_radius = 0.24 - 0.025 * k
		coil.mesh = t
		coil.material_override = rope
		coil.position = Vector3(bx, SET_FLOOR + 1.0 + 0.07 * k, SET_Z)
		root.add_child(coil)
	U.sphere(root, 0.32, U.mat(Color(0.55, 0.46, 0.32), 0.95), Vector3(bx + 0.55, SET_FLOOR + 0.25, SET_Z - 0.55)).scale = Vector3(1, 0.8, 1)   # (a sack)
	# the lantern, swinging on its chain over the crates
	var pivot := Node3D.new()
	pivot.position = Vector3(SET_X - 0.5, 2.85, SET_Z + 0.2)
	root.add_child(pivot)
	U.cylinder(pivot, 0.015, 0.75, iron, Vector3(0, -0.75, 0))
	U.box(pivot, Vector3(0.24, 0.05, 0.24), iron, Vector3(0, -0.78, 0))
	U.box(pivot, Vector3(0.24, 0.05, 0.24), iron, Vector3(0, -1.12, 0))
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		U.box(pivot, Vector3(0.03, 0.34, 0.03), iron, Vector3(k.x * 0.1, -0.95, k.y * 0.1))
	var flame := U.sphere(pivot, 0.09, U.unlit(Color(1.0, 0.75, 0.35)), Vector3(0, -0.95, 0))
	flame.scale = Vector3(1, 1.3, 1)
	var halo := U.sphere(pivot, 0.2, U.unlit(Color(1.0, 0.6, 0.2, 0.25)), Vector3(0, -0.95, 0))
	halo.material_override = halo.material_override
	_glow_light(pivot, Color(1.0, 0.7, 0.35), 1.6, 3.2, Vector3(0, -0.95, 0.1))
	_set_anim(pivot, "swing", 0.0)
	# Version 659 (12-critic review of 633, fix 6: "the Rogue flicks a knife into a crate"):
	# a round target of sawn wood on a post, by the barrel; her knives stay in it.
	var tg := Node3D.new()
	tg.name = "Target"
	tg.position = Vector3(-SET_X + 0.15, SET_FLOOR, SET_Z - 0.45)
	tg.rotation.y = 0.45
	root.add_child(tg)
	U.box(tg, Vector3(0.09, 1.55, 0.09), dark, Vector3(0, 0.78, -0.08))
	var face := Node3D.new()
	face.position = Vector3(0, 1.45, 0)
	face.rotation.x = PI * 0.5   # (a cylinder on its side: its round face to the front)
	tg.add_child(face)
	U.cylinder(face, 0.34, 0.08, wood, Vector3(0, -0.04, 0))
	for k in 3:   # (painted rings, red and cream, and the bull's eye)
		var ring_c := Color(0.75, 0.16, 0.12) if k % 2 == 0 else Color(0.92, 0.85, 0.7)
		U.cylinder(face, 0.27 - 0.085 * k, 0.012, U.mat(ring_c, 0.8), Vector3(0, 0.04 + 0.002 * k, 0))
	_target = face


## 40-critic review of 759, fix 3 ("Hollis has no room of his own: he stands in the Rogue's
## den, crates and her target"): the Warden's gaol. A barred cell door in a stone jamb with
## his great ring of keys swinging from its lock, a rack of chains and manacles that sway,
## and a jailer's lamp burning his teal over them.
func _set_gaol(root: Node3D, ring: Color) -> void:
	var iron := U.mat(Color(0.2, 0.21, 0.25), 0.45)
	var steel := U.mat(Color(0.62, 0.65, 0.72), 0.3)
	var stone := U.mat(Color(0.33, 0.31, 0.35), 0.95)
	var wood := U.mat(Color(0.38, 0.25, 0.15), 0.85)
	var brass := U.mat(Color(0.95, 0.72, 0.3), 0.35, 0.25)
	var flame := Color(ring.r * 0.4 + 0.3, 1.0, ring.b * 0.5 + 0.5)
	# the cell door, left: stone jambs and lintel, six iron bars and two bands, a lock plate
	var door := Node3D.new()
	door.position = Vector3(-SET_X, SET_FLOOR, SET_Z)
	door.rotation.y = 0.3
	root.add_child(door)
	for k in [-1.0, 1.0]:
		U.box(door, Vector3(0.24, 2.7, 0.32), stone, Vector3(k * 0.7, 1.35, 0))
		for y in [0.5, 1.25, 2.0]:   # (the jamb's blocks)
			U.box(door, Vector3(0.26, 0.04, 0.34), U.mat(Color(0.22, 0.21, 0.24), 0.95), Vector3(k * 0.7, y + (0.2 if k > 0 else 0.0), 0))
	U.box(door, Vector3(1.66, 0.28, 0.34), stone, Vector3(0, 2.78, 0))
	for i in 6:
		U.cylinder(door, 0.035, 2.62, iron, Vector3(-0.47 + 0.188 * i, 0.0, 0.03))
	for y in [0.45, 1.75]:
		U.box(door, Vector3(1.18, 0.09, 0.07), iron, Vector3(0, y, 0.03))
	U.box(door, Vector3(0.22, 0.3, 0.09), iron, Vector3(0.44, 1.12, 0.08))
	U.sphere(door, 0.03, U.unlit(Color(0.02, 0.02, 0.03)), Vector3(0.44, 1.14, 0.13))
	# his ring of keys, hanging from the lock and swinging
	var keys := Node3D.new()
	keys.position = Vector3(0.44, 1.02, 0.13)
	keys.scale = Vector3.ONE * 0.78
	door.add_child(keys)
	var kr := MeshInstance3D.new()
	var kt := TorusMesh.new()
	kt.inner_radius = 0.12
	kt.outer_radius = 0.15
	kr.mesh = kt
	kr.material_override = brass
	kr.rotation.x = PI * 0.5
	kr.position = Vector3(0, -0.14, 0)
	keys.add_child(kr)
	for k in 3:
		var a := -0.5 + 0.5 * k
		var key := Node3D.new()
		key.position = Vector3(sin(a) * 0.14, -0.14 - cos(a) * 0.14, 0.01)
		key.rotation.z = a
		keys.add_child(key)
		U.box(key, Vector3(0.035, 0.3, 0.03), brass, Vector3(0, -0.17, 0))
		U.box(key, Vector3(0.1, 0.045, 0.03), brass, Vector3(0.04, -0.29, 0))
		U.box(key, Vector3(0.07, 0.04, 0.03), brass, Vector3(0.03, -0.22, 0))
	_set_anim(keys, "swing", 1.3)
	# the chain rack, right: a beam on two posts, three chains with manacles, swaying
	var rack := Node3D.new()
	rack.position = Vector3(SET_X, SET_FLOOR, SET_Z)
	rack.rotation.y = -0.3
	root.add_child(rack)
	for k in [-1.0, 1.0]:
		U.box(rack, Vector3(0.14, 2.5, 0.14), wood, Vector3(k * 0.62, 1.25, 0))
	U.box(rack, Vector3(1.5, 0.16, 0.18), wood, Vector3(0, 2.42, 0))
	var link := TorusMesh.new()
	link.inner_radius = 0.03
	link.outer_radius = 0.065
	for i in 3:
		var hang := Node3D.new()
		hang.position = Vector3(-0.4 + 0.4 * i, 2.32, 0.04)
		rack.add_child(hang)
		var n := 7 + 3 * (i % 2)
		for j in n:
			var l := MeshInstance3D.new()
			l.mesh = link
			l.material_override = steel
			l.position = Vector3(0, -0.1 * j, 0)
			l.rotation = Vector3(0, PI * 0.5 * (j % 2), PI * 0.5)
			l.scale = Vector3(1, 1, 1.5)
			hang.add_child(l)
		var end := Vector3(0, -0.1 * n - 0.1, 0)
		if i == 1:   # (an iron ball on the middle one)
			U.sphere(hang, 0.15, iron, end + Vector3(0, -0.06, 0))
		else:   # (a manacle)
			var cuff := MeshInstance3D.new()
			var ct := TorusMesh.new()
			ct.inner_radius = 0.09
			ct.outer_radius = 0.13
			cuff.mesh = ct
			cuff.material_override = iron
			cuff.rotation = Vector3(PI * 0.5, 0.5, 0)
			cuff.position = end + Vector3(0, -0.05, 0)
			hang.add_child(cuff)
		_set_anim(hang, "swing", 0.8 + 1.7 * i)
	# the jailer's lamp on the rack's post, burning his colour
	var lamp := Node3D.new()
	lamp.position = Vector3(SET_X - 0.62, SET_FLOOR + 2.15, SET_Z + 0.2)
	root.add_child(lamp)
	U.box(lamp, Vector3(0.24, 0.04, 0.24), iron, Vector3(0, 0.17, 0))
	U.box(lamp, Vector3(0.24, 0.04, 0.24), iron, Vector3(0, -0.17, 0))
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		U.box(lamp, Vector3(0.03, 0.34, 0.03), iron, Vector3(k.x * 0.1, 0, k.y * 0.1))
	var fl := U.sphere(lamp, 0.08, U.unlit(flame), Vector3(0, -0.02, 0))
	fl.scale = Vector3(1, 1.4, 1)
	U.sphere(lamp, 0.18, U.unlit(Color(flame, 0.22)), Vector3(0, -0.02, 0))
	_glow_light(lamp, flame, 1.5, 3.2, Vector3(0, 0, 0.15))
	# a bucket and a stool by the door, so the cell is lived in
	U.cylinder(root, 0.2, 0.32, wood, Vector3(-SET_X + 0.95, SET_FLOOR, SET_Z - 0.35))
	U.cylinder(root, 0.215, 0.05, iron, Vector3(-SET_X + 0.95, SET_FLOOR + 0.22, SET_Z - 0.35))


## The Barbarian's forge: a fire in a stone hearth spitting embers, an anvil with his hammer
## leaning on it, and an axe bitten into a stump.
func _set_forge(root: Node3D, ring: Color) -> void:
	var stone := U.mat(Color(0.3, 0.27, 0.27), 0.95)
	var iron := U.mat(Color(0.17, 0.17, 0.2), 0.45)
	var wood := U.mat(Color(0.42, 0.28, 0.17), 0.85)
	# the hearth: a ring of stones round glowing coals and flames
	# Version 659 (12-critic review of 633, fix 6: "the forge fire is three flat orange cones
	# on a yellow disc"): a bed of dark coals glowing through their cracks, rough stones round
	# it, and tall licking flames (Flame) that sway and flare, all in one hearth group.
	var hx := -SET_X
	var hearth := Node3D.new()
	hearth.name = "Hearth"
	hearth.position = Vector3(hx, SET_FLOOR, SET_Z)
	root.add_child(hearth)
	U.cylinder(hearth, 0.6, 0.36, stone, Vector3.ZERO)
	for k in 9:   # (the rim's rough stones)
		var a := TAU * k / 9.0 + 0.2
		var rs := U.sphere(hearth, 0.15 + 0.03 * (k % 3), stone, Vector3(cos(a) * 0.56, 0.4, sin(a) * 0.56))
		rs.scale = Vector3(1.2, 0.75, 1.0)
	U.cylinder(hearth, 0.5, 0.06, U.mat(Color(0.6, 0.13, 0.03), 0.8, 1.6), Vector3(0, 0.36, 0))
	var coal := U.mat(Color(0.09, 0.06, 0.05), 0.95)
	var ember := U.mat(Color(1.0, 0.36, 0.08), 0.7, 2.2)
	for k in 11:
		var a := TAU * k / 11.0
		var rr := 0.12 + 0.26 * float((k * 7) % 5) / 4.0
		U.sphere(hearth, 0.07 + 0.025 * (k % 3), coal if k % 3 != 0 else ember, Vector3(cos(a) * rr, 0.43, sin(a) * rr))
	_fire.clear()
	for f in [[Vector3(0.0, 0.42, 0.05), 0.55, 1.15, 0.0], [Vector3(-0.2, 0.42, -0.05), 0.42, 0.85, 1.7], [Vector3(0.21, 0.42, -0.02), 0.4, 0.8, 3.1], [Vector3(0.02, 0.42, 0.16), 0.3, 0.6, 4.4]]:
		var fl := _flame(hearth, f[0], f[1], f[2], f[3])
		_fire.append([fl, fl.scale])
	_forge_light = _glow_light(hearth, Color(1.0, 0.5, 0.18), 2.4, 3.6, Vector3(0.2, 1.1, 0.4))
	var em := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var sm := U.unlit(Color(1.0, 0.6, 0.2), U.soft_circle()).duplicate() as StandardMaterial3D
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = sm
	em.mesh = q
	em.amount = 24
	em.lifetime = 1.8
	em.direction = Vector3.UP
	em.spread = 18.0
	em.initial_velocity_min = 0.6
	em.initial_velocity_max = 1.4
	em.gravity = Vector3(0, 0.15, 0)
	em.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	em.emission_sphere_radius = 0.3
	em.position = Vector3(0, 0.9, 0)
	hearth.add_child(em)
	# the anvil and his hammer
	# Version 667 (12-critic review of 633, art: "the anvil a grey block"): a real smith's
	# anvil, its side profile extruded (a flat face with a step down to the horn, a pointed
	# horn, the heel with its hardy hole, a waist pinched in and four splayed feet), worn
	# bright along the face's edge, on an iron-banded oak block; tongs, a quench bucket and a
	# pair of leather bellows by the hearth.
	var av := Node3D.new()
	av.position = Vector3(SET_X - 0.05, SET_FLOOR, SET_Z + 0.1)
	av.rotation.y = PI - 0.45   # (the horn points in toward the hero, its profile to the camera)
	av.scale = Vector3(1.15, 1.15, 1.15)
	root.add_child(av)
	var oak := U.mat(Color(0.36, 0.23, 0.14), 0.9)
	var band := U.mat(Color(0.12, 0.12, 0.14), 0.4, 0.0)
	U.cylinder(av, 0.3, 0.34, oak, Vector3(0.0, 0.0, 0))
	for y in [0.06, 0.27]:
		U.cylinder(av, 0.31, 0.04, band, Vector3(0.0, y, 0))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.4, 0.42, 0.48)
	steel.metallic = 0.35
	steel.roughness = 0.45
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := MeshInstance3D.new()
	body.mesh = _anvil_mesh()
	body.material_override = steel
	body.position = Vector3(0, 0.34, 0)
	av.add_child(body)
	var bright := StandardMaterial3D.new()   # (the face, polished by the hammer)
	bright.albedo_color = Color(0.62, 0.64, 0.68)
	bright.metallic = 0.95
	bright.roughness = 0.18
	U.box(av, Vector3(0.6, 0.012, 0.25), bright, Vector3(-0.07, 0.34 + 0.4, 0))
	U.box(av, Vector3(0.05, 0.014, 0.05), U.mat(Color(0.02, 0.02, 0.02), 0.9), Vector3(-0.3, 0.34 + 0.401, 0))   # the hardy hole
	var ham := Node3D.new()
	ham.position = Vector3(-0.36, 0.0, 0.32)
	ham.rotation.z = -0.32
	av.add_child(ham)
	U.cylinder(ham, 0.035, 0.95, wood, Vector3.ZERO)
	U.box(ham, Vector3(0.3, 0.17, 0.17), iron, Vector3(0, 0.95, 0))
	U.cylinder(ham, 0.04, 0.06, band, Vector3(0, 0.12, 0))
	_hot_bar = U.mat(Color(1.0, 0.45, 0.12), 0.6, 2.5).duplicate() as StandardMaterial3D   # (v659: its own, it flashes white in the moment)
	U.box(av, Vector3(0.5, 0.04, 0.07), _hot_bar, Vector3(0.0, 0.34 + 0.425, 0.02))   # (a bar of red-hot iron on it)
	# tongs leaning on the anvil block
	var tongs := Node3D.new()
	tongs.position = Vector3(0.22, 0.0, 0.3)
	tongs.rotation = Vector3(0.0, 0.3, 0.25)
	av.add_child(tongs)
	for sd in [-1.0, 1.0]:
		var arm := U.cylinder(tongs, 0.016, 0.75, band, Vector3(sd * 0.025, 0.0, 0))
		arm.rotation.z = sd * 0.05
		var jaw := U.box(tongs, Vector3(0.03, 0.12, 0.03), band, Vector3(sd * 0.03, 0.8, 0.02))
		jaw.rotation.x = 0.5
	# the quench bucket, steaming
	var bucket := Node3D.new()
	bucket.position = Vector3(SET_X + 0.65, SET_FLOOR, SET_Z + 0.55)
	root.add_child(bucket)
	U.cylinder(bucket, 0.2, 0.32, oak, Vector3.ZERO)
	for y in [0.05, 0.25]:
		U.cylinder(bucket, 0.205, 0.035, band, Vector3(0, y, 0))
	U.cylinder(bucket, 0.18, 0.02, U.mat(Color(0.05, 0.08, 0.1), 0.05, 0.0), Vector3(0, 0.3, 0))
	# the bellows beside the hearth, mouth to the fire
	var bel := Node3D.new()
	bel.position = Vector3(-SET_X + 0.75, SET_FLOOR + 0.25, SET_Z + 0.25)
	bel.rotation = Vector3(0, -0.5, 0.15)
	root.add_child(bel)
	var leather := U.mat(Color(0.36, 0.2, 0.12), 0.8)
	var bag := U.sphere(bel, 0.22, leather, Vector3.ZERO)
	bag.scale = Vector3(1.4, 0.45, 1.0)
	for sd in [-1.0, 1.0]:
		var board := U.box(bel, Vector3(0.6, 0.03, 0.42), oak, Vector3(0.0, sd * 0.1, 0))
		board.rotation.z = -sd * 0.08
	var nozzle := U.cone(bel, 0.05, 0.26, band, Vector3.ZERO, 0.02)
	nozzle.rotation.z = -PI * 0.5
	nozzle.position = Vector3(0.3, 0, 0)
	U.cylinder(bel, 0.025, 0.3, oak, Vector3(-0.42, 0.1, 0)).rotation.z = PI * 0.5
	_anvil = av
	# the stump with an axe bitten in
	var st := U.cylinder(root, 0.36, 0.5, wood, Vector3(SET_X + 0.55, SET_FLOOR, SET_Z - 0.85))
	st.scale = Vector3(1, 1, 1)
	var axe := Node3D.new()
	axe.position = Vector3(SET_X + 0.55, SET_FLOOR + 0.5, SET_Z - 0.85)
	axe.rotation = Vector3(0, 0.6, 0.45)
	root.add_child(axe)
	U.cylinder(axe, 0.035, 0.9, wood, Vector3(0, 0.0, 0))
	U.box(axe, Vector3(0.36, 0.3, 0.04), U.mat(Color(0.72, 0.74, 0.8), 0.3), Vector3(0.12, 0.08, 0))


## Version 667: the anvil's side profile (x along it, the horn at +x), extruded 0.28 wide
## at the face and narrower at the waist, as one mesh.
static func _anvil_mesh() -> ArrayMesh:
	var prof := PackedVector2Array([
		Vector2(-0.3, 0.0), Vector2(0.28, 0.0), Vector2(0.24, 0.05), Vector2(0.12, 0.08),
		Vector2(0.1, 0.26), Vector2(0.2, 0.3), Vector2(0.62, 0.36), Vector2(0.2, 0.38),
		Vector2(0.2, 0.36), Vector2(0.23, 0.4), Vector2(-0.37, 0.4), Vector2(-0.44, 0.33),
		Vector2(-0.2, 0.29), Vector2(-0.1, 0.25), Vector2(-0.12, 0.08), Vector2(-0.26, 0.05)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := func(p: Vector2) -> float:
		# half width: the face and feet full, the waist pinched, the horn tapering to its point
		var w := 0.14
		if p.y < 0.28 and p.y > 0.06:
			w = 0.09
		if p.x > 0.24:
			w = lerpf(0.13, 0.01, clampf((p.x - 0.24) / 0.38, 0.0, 1.0))
		if p.y <= 0.05:
			w = 0.17
		return w
	var tris := Geometry2D.triangulate_polygon(prof)
	for side in [1.0, -1.0]:
		st.set_normal(Vector3(0, 0, side))
		for i in range(0, tris.size(), 3):
			var idx := [tris[i], tris[i + 1], tris[i + 2]] if side > 0 else [tris[i], tris[i + 2], tris[i + 1]]
			for j in idx:
				var p: Vector2 = prof[j]
				st.add_vertex(Vector3(p.x, p.y, side * hw.call(p)))
	var n := prof.size()
	for i in n:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[(i + 1) % n]
		var a0 := Vector3(a.x, a.y, hw.call(a))
		var a1 := Vector3(a.x, a.y, -hw.call(a))
		var b0 := Vector3(b.x, b.y, hw.call(b))
		var b1 := Vector3(b.x, b.y, -hw.call(b))
		var nrm := (b0 - a0).cross(a1 - a0).normalized()
		st.set_normal(nrm)
		for v in [a0, b0, b1, a0, b1, a1]:
			st.add_vertex(v)
	return st.commit()


## The Mage's study under the stars: an orrery slowly turning on its stand, a lectern with a
## book floating over it, turning its own pages, and candles floating in the air.
func _set_study(root: Node3D, ring: Color) -> void:
	var brass := U.mat(Color(0.9, 0.68, 0.3), 0.35, 0.15)
	var wood := U.mat(Color(0.34, 0.22, 0.16), 0.8)
	var glow := Color(ring.r * 0.6 + 0.4, ring.g * 0.6 + 0.4, 1.0)
	# the orrery
	var ox := SET_X
	U.cylinder(root, 0.035, 1.3, brass, Vector3(ox, SET_FLOOR, SET_Z))
	U.cylinder(root, 0.26, 0.06, brass, Vector3(ox, SET_FLOOR, SET_Z))
	var orr := Node3D.new()
	orr.position = Vector3(ox, SET_FLOOR + 1.55, SET_Z)
	root.add_child(orr)
	U.sphere(orr, 0.13, U.unlit(Color(1.0, 0.85, 0.45)), Vector3.ZERO)
	for k in 2:
		var arm := Node3D.new()
		arm.rotation = Vector3(0.35 * (k * 2 - 1), 0, 0.25 * k)
		orr.add_child(arm)
		var t := TorusMesh.new()
		t.inner_radius = 0.33 + 0.16 * k
		t.outer_radius = 0.355 + 0.16 * k
		var rm := MeshInstance3D.new()
		rm.mesh = t
		rm.material_override = brass
		arm.add_child(rm)
		var spin := Node3D.new()
		arm.add_child(spin)
		U.sphere(spin, 0.07 + 0.02 * k, U.mat(glow if k == 0 else Color(0.85, 0.45, 0.3), 0.5, 0.6), Vector3(0.345 + 0.16 * k, 0, 0))
		_set_anim(spin, "spin", 0.9 - 0.4 * k)
	_glow_light(root, glow, 1.2, 2.6, Vector3(ox, SET_FLOOR + 1.6, SET_Z + 0.3))
	# the lectern and its floating book
	var lx := -SET_X
	U.cylinder(root, 0.07, 1.0, wood, Vector3(lx, SET_FLOOR, SET_Z))
	U.cylinder(root, 0.3, 0.06, wood, Vector3(lx, SET_FLOOR, SET_Z))
	var top := U.box(root, Vector3(0.6, 0.05, 0.42), wood, Vector3(lx, SET_FLOOR + 1.02, SET_Z))
	top.rotation.x = 0.35
	var book := Node3D.new()
	book.position = Vector3(lx, SET_FLOOR + 1.45, SET_Z + 0.05)
	book.rotation = Vector3(0.5, 0.2, 0)
	root.add_child(book)
	var cover := U.mat(Color(ring.r * 0.5, ring.g * 0.4, ring.b * 0.8), 0.7)
	var paper := U.mat(Color(0.95, 0.9, 0.78), 0.9)
	for k in [-1.0, 1.0]:
		var half := U.box(book, Vector3(0.3, 0.02, 0.4), cover, Vector3(k * 0.16, 0, 0))
		half.rotation.z = -k * 0.18
		var pg := U.box(book, Vector3(0.28, 0.04, 0.37), paper, Vector3(k * 0.15, 0.02, 0))
		pg.rotation.z = -k * 0.18
	var hinge := Node3D.new()
	hinge.position = Vector3(0, 0.04, 0)
	book.add_child(hinge)
	U.box(hinge, Vector3(0.27, 0.008, 0.36), paper, Vector3(0.14, 0, 0))
	_set_anim(hinge, "page", 0.0)
	_set_anim(book, "bob", 0.5)
	# Version 659 (12-critic review of 633, fix 6: "the Mage's books fly"): a stack of her
	# books on the floor by the lectern; when she casts, they rise and wheel round her.
	var stack := Node3D.new()
	stack.name = "Books"
	stack.position = Vector3(lx + 0.5, SET_FLOOR, SET_Z + 0.4)
	root.add_child(stack)
	_books.clear()
	var covers := [Color(0.62, 0.14, 0.16), Color(0.14, 0.42, 0.46), Color(ring.r * 0.55, ring.g * 0.45, ring.b * 0.85), Color(0.22, 0.4, 0.18), Color(0.66, 0.46, 0.16)]
	for k in covers.size():
		var bk := Node3D.new()
		bk.position = Vector3(0.03 * sin(k * 2.3), 0.045 + 0.085 * k, 0.03 * cos(k * 1.7))
		bk.rotation.y = 0.5 * sin(k * 1.9)
		stack.add_child(bk)
		U.box(bk, Vector3(0.36, 0.08, 0.27), U.mat(covers[k], 0.75), Vector3.ZERO)
		U.box(bk, Vector3(0.33, 0.06, 0.28), paper, Vector3(0.02, 0, 0))
		_books.append([bk, bk.transform])
	var bg := U.sphere(book, 0.3, U.unlit(Color(glow, 0.18)), Vector3(0, 0.05, 0))
	bg.scale = Vector3(1, 0.5, 1)
	# candles floating in the air behind
	for c in [Vector3(-1.2, 2.25, SET_Z - 0.6), Vector3(-0.55, 2.55, SET_Z - 0.9), Vector3(0.6, 2.5, SET_Z - 0.9), Vector3(1.25, 2.2, SET_Z - 0.6)]:
		var cn := Node3D.new()
		cn.position = c
		root.add_child(cn)
		U.cylinder(cn, 0.045, 0.22, U.mat(Color(0.92, 0.88, 0.76), 0.8), Vector3(0, -0.22, 0))
		U.sphere(cn, 0.045, U.unlit(Color(1.0, 0.8, 0.4)), Vector3(0, 0.03, 0)).scale = Vector3(1, 1.5, 1)
		_set_anim(cn, "bob", c.x * 2.0)


## Version 712 (12-critic review of 708, fix 1: "the Bazaar becomes a 3D stall where your
## own hero tries each daily look on, and a tap puts it on"): the Bone Bazaar's stall, round
## the pedestal in the shop window. A teal and cream striped awning on two poles overhead, a
## lantern swinging under it, a rail of hanging cloaks and a tall mirror on one side; crates
## with coins spilling off them, an open chest of gold and a hat on its stand on the other.
func _set_bazaar(root: Node3D) -> void:
	var wood := U.mat(Color(0.46, 0.29, 0.15), 0.85)
	var dark := U.mat(Color(0.22, 0.13, 0.07), 0.9)
	var red := U.mat(Color(0.06, 0.46, 0.5), 0.8)   # (teal: the shop window's own awning over it is red)
	var cream := U.mat(Color(0.96, 0.82, 0.56), 0.8)
	var gold := U.mat(Color(1.0, 0.76, 0.3), 0.35, 0.3)
	var iron := U.mat(Color(0.2, 0.2, 0.24), 0.5)
	# the awning: its stripes slope down towards us from high at the back, a scalloped edge
	var back_y := 2.72
	var front := Vector3(0, 2.36, -0.95)
	var depth := Vector2(front.z - (SET_Z - 0.35), back_y - front.y).length()
	var tilt := atan2(back_y - front.y, front.z - (SET_Z - 0.35))
	var aw := Node3D.new()
	aw.position = front
	aw.rotation.x = tilt
	root.add_child(aw)
	var n := 11
	var sw := 0.46
	for i in n:
		var x := (i - (n - 1) * 0.5) * sw
		var m := red if i % 2 == 0 else cream
		U.box(aw, Vector3(sw + 0.002, 0.035, depth), m, Vector3(x, 0, -depth * 0.5))
	var val := Node3D.new()
	val.position = front
	root.add_child(val)
	for i in n:
		var x := (i - (n - 1) * 0.5) * sw
		var m := red if i % 2 == 0 else cream
		U.box(val, Vector3(sw + 0.002, 0.12, 0.02), m, Vector3(x, -0.06, 0))
		var sc := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = sw * 0.5
		cy.bottom_radius = sw * 0.5
		cy.height = 0.02
		cy.radial_segments = 16
		sc.mesh = cy
		sc.material_override = m
		sc.rotation.x = PI * 0.5   # (a disc facing us: its lower half the scallop)
		sc.position = Vector3(x, -0.12, 0)
		sc.scale = Vector3(1.0, 1.0, 0.5)
		val.add_child(sc)
	U.box(val, Vector3(sw * n, 0.05, 0.05), wood, Vector3(0, 0.0, 0.0))   # (the awning's front rail)
	# each side's things together, so that a narrow picture draws them in as one (_fit_set)
	for side in [-1.0, 1.0]:
		var g := Node3D.new()
		g.position = Vector3(side * 1.95, 0, 0)
		root.add_child(g)
		U.cylinder(g, 0.06, front.y - SET_FLOOR, dark, Vector3(side * 0.42, SET_FLOOR, front.z))
		U.sphere(g, 0.08, gold, Vector3(side * 0.42, front.y + 0.04, front.z))
		if side < 0.0:
			_bazaar_rail(g, wood, dark, gold)
			_bazaar_mirror(g, gold)
		else:
			_bazaar_goods(g, wood, dark, gold)
	# the lantern, swinging on its chain from the awning over the goods
	var pivot := Node3D.new()
	pivot.position = Vector3(1.32, 2.5, -1.05)
	root.add_child(pivot)
	U.cylinder(pivot, 0.015, 0.36, iron, Vector3(0, -0.36, 0))
	U.box(pivot, Vector3(0.22, 0.05, 0.22), iron, Vector3(0, -0.38, 0))
	U.box(pivot, Vector3(0.22, 0.05, 0.22), iron, Vector3(0, -0.7, 0))
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		U.box(pivot, Vector3(0.03, 0.32, 0.03), iron, Vector3(k.x * 0.09, -0.54, k.y * 0.09))
	U.sphere(pivot, 0.08, U.unlit(Color(1.0, 0.78, 0.4)), Vector3(0, -0.54, 0)).scale = Vector3(1, 1.3, 1)
	_glow_light(pivot, Color(1.0, 0.68, 0.32), 1.4, 3.0, Vector3(0, -0.56, 0.12))
	_set_anim(pivot, "swing", 0.6)


## (v712) The stall's rail of cloaks for trying on, behind the mirror.
func _bazaar_rail(g: Node3D, wood: Material, dark: Material, gold: Material) -> void:
	var z := SET_Z + 0.05
	var top := SET_FLOOR + 1.9
	for x in [-0.62, 0.5]:
		U.cylinder(g, 0.035, top - SET_FLOOR, dark, Vector3(x, SET_FLOOR, z))
		U.box(g, Vector3(0.34, 0.04, 0.3), dark, Vector3(x, SET_FLOOR + 0.02, z))
	var bar := U.cylinder(g, 0.025, 1.2, gold, Vector3.ZERO)
	bar.rotation.z = PI * 0.5
	bar.position = Vector3(-0.06, top, z)
	var cloths := [Color(0.1, 0.55, 0.62), Color(0.5, 0.22, 0.66), Color(0.86, 0.6, 0.16), Color(0.2, 0.5, 0.24)]
	for k in cloths.size():
		var hg := Node3D.new()
		hg.position = Vector3(-0.48 + 0.29 * k, top - 0.02, z + 0.02 * k)
		hg.rotation.y = 0.12 * (k - 1.5)
		g.add_child(hg)
		var c: Color = cloths[k]
		U.box(hg, Vector3(0.24, 0.03, 0.03), dark, Vector3(0, -0.05, 0))   # (the hanger)
		U.box(hg, Vector3(0.27, 0.9 - 0.08 * (k % 2), 0.05), U.mat(c, 0.85), Vector3(0, -0.52 + 0.04 * (k % 2), 0))
		U.box(hg, Vector3(0.28, 0.05, 0.06), U.mat(c.lightened(0.45), 0.7), Vector3(0, -0.12, 0.0))   # (a bright collar)
		_set_anim(hg, "banner", k * 1.3)


## (v712) A tall standing mirror, turned towards the hero.
func _bazaar_mirror(g: Node3D, gold: Material) -> void:
	var mr := Node3D.new()
	mr.position = Vector3(0.62, SET_FLOOR, -0.5)
	mr.rotation.y = 0.62
	g.add_child(mr)
	for x in [-0.3, 0.3]:
		U.box(mr, Vector3(0.05, 0.08, 0.36), gold, Vector3(x, 0.04, 0))   # (its feet)
	var face := Node3D.new()
	face.position = Vector3(0, 1.0, 0)
	face.scale = Vector3(0.62, 1.0, 1.0)
	mr.add_child(face)
	var rim := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.66
	t.outer_radius = 0.75
	rim.mesh = t
	rim.material_override = gold
	rim.rotation.x = PI * 0.5
	face.add_child(rim)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.66, 0.78)
	glass.metallic = 0.85
	glass.roughness = 0.06
	glass.emission_enabled = true
	glass.emission = Color(0.2, 0.27, 0.36)
	var gl := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.67
	cy.bottom_radius = 0.67
	cy.height = 0.02
	cy.radial_segments = 24
	gl.mesh = cy
	gl.material_override = glass
	gl.rotation.x = PI * 0.5
	face.add_child(gl)
	# a streak of light across the glass
	var streak := U.box(face, Vector3(0.1, 0.9, 0.005), U.unlit(Color(1, 1, 1, 0.22)), Vector3(-0.18, 0.1, 0.02))
	streak.rotation.z = -0.5


## (v712) Crates of goods with coins spilling off them, an open chest of gold and a hat on
## its stand.
func _bazaar_goods(g: Node3D, wood: Material, dark: Material, gold: Material) -> void:
	for c in [[Vector3(0.18, 0, SET_Z + 0.05), 0.72, 0.18], [Vector3(0.2, 0.72, SET_Z + 0.02), 0.5, -0.3]]:
		var at: Vector3 = c[0]
		var s: float = c[1]
		var cr := Node3D.new()
		cr.position = Vector3(at.x, SET_FLOOR + at.y, at.z)
		cr.rotation.y = float(c[2])
		g.add_child(cr)
		U.box(cr, Vector3(s, s, s), wood, Vector3(0, s * 0.5, 0))
		for k in [-1.0, 1.0]:
			U.box(cr, Vector3(s + 0.02, 0.05, s + 0.02), dark, Vector3(0, s * 0.5 + k * s * 0.42, 0))
	# coins: a heap on the top crate and a few spilt down its side
	var heap := U.sphere(g, 0.2, gold, Vector3(0.2, SET_FLOOR + 1.22, SET_Z + 0.02))
	heap.scale = Vector3(1.0, 0.45, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 712
	for k in 9:
		var coin := U.cylinder(g, 0.065, 0.02, gold, Vector3.ZERO)
		coin.position = Vector3(rng.randf_range(-0.25, 0.6), SET_FLOOR + 0.01 + (0.73 if k < 4 else 0.0), SET_Z + rng.randf_range(0.2, 0.55))
		coin.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))
	# the open chest, gold shining out of it
	var ch := Node3D.new()
	ch.position = Vector3(-0.32, SET_FLOOR, -0.42)
	ch.rotation.y = -0.45
	g.add_child(ch)
	U.box(ch, Vector3(0.56, 0.32, 0.36), wood, Vector3(0, 0.16, 0))
	for x in [-0.22, 0.22]:
		U.box(ch, Vector3(0.05, 0.34, 0.38), gold, Vector3(x, 0.17, 0))
	U.box(ch, Vector3(0.5, 0.06, 0.3), U.mat(Color(1.0, 0.8, 0.32), 0.3, 0.9), Vector3(0, 0.31, 0))
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.32, -0.18)
	lid.rotation.x = -1.15
	ch.add_child(lid)
	U.box(lid, Vector3(0.56, 0.05, 0.36), wood, Vector3(0, 0, 0.18))
	_glow_light(ch, Color(1.0, 0.75, 0.3), 0.9, 1.6, Vector3(0, 0.55, 0.15))
	# a hat on its stand
	var hs := Node3D.new()
	hs.position = Vector3(0.78, SET_FLOOR, -0.55)
	g.add_child(hs)
	U.cylinder(hs, 0.16, 0.04, dark, Vector3.ZERO)
	U.cylinder(hs, 0.025, 1.45, dark, Vector3(0, 0.04, 0))
	var hat := U.mat(Color(0.32, 0.16, 0.5), 0.8)
	U.cylinder(hs, 0.26, 0.03, hat, Vector3(0, 1.48, 0))
	U.cone(hs, 0.15, 0.42, hat, Vector3(0, 1.5, 0), 0.02).rotation.z = 0.12
	U.cylinder(hs, 0.152, 0.05, gold, Vector3(0, 1.5, 0))


## Version 606 (12-critic review of 598, fix 8: "a 1,000,000 look gets the same arch room,
## gold ring and buttons as a 900-coin Bazaar outfit"): what the hero stands on says the
## price. "" the stone drum; "gold" a drum banded in gold on a gold step (the Vault's
## middle looks); "dais" a stepped bone dais ringed with skulls (its dearest); "sky" the
## drum in a shaft of pale light from above (wings).
var _pedestal := ""
var _pedestal_bits: Node3D
var _dais_eyes: Array[StandardMaterial3D] = []   # (v629: each dais skull's eyes, lit one by one)
var _dais_skulls: Array[Node3D] = []   # (and the skulls, each popping as its eyes light)

## Version 629 (12-critic review of 609, fix 5: "after the Vault seal, a 3 to 4 second
## first-wear show that grows with the price (at 1M the throne rises and skulls light one by
## one)"): the first time a Vault look is worn, the pedestal and the hero rise into the light
## from below (further, slower and with more rumble the dearer the look); a middle look's gold
## band sends a ring of gold light up the hero; on the bone dais of the dearest the skulls'
## eyes light one after another round the ring. Then the turn, the close-up and the cheer.
const EYE_LIT := Color(1.0, 0.55, 0.15)
const EYE_DARK := Color(0.1, 0.05, 0.04)
const WEAR_RISE := [0.5, 0.75, 0.95]    # seconds the hero and pedestal take to come up
const WEAR_DEPTH := [0.5, 1.2, 2.0]     # from how far below
const WEAR_REVEAL := [2.5, 2.0, 1.7]    # then the turn, the close-up and the cheer
## (lab: the camera stands back and lower while it rises, so the pedestal and the dais's
## ring of skulls are in the picture, then eases back to the usual framing)
const WEAR_BACK := [0.7, 1.1, 2.0]
const WEAR_DOWN := [0.25, 0.4, 0.85]
var _wear_t := -1.0
var _wear_tier := 0
var _wear_slot := ""
var _wear_show := 0.0
var _wear_lit := 0
var _wear_landed := false
var _wear_base := {}   # each risen node -> its own height
var _wear_sweep: MeshInstance3D

func set_pedestal(kind: String) -> void:
	if kind == _pedestal and (_pedestal_bits != null or kind == ""):
		return
	_pedestal = kind
	_dais_eyes.clear()
	_dais_skulls.clear()
	if _pedestal_bits != null:
		_pedestal_bits.queue_free()
		_pedestal_bits = null
	if kind == "" or _root == null:
		return
	_pedestal_bits = Node3D.new()
	_root.add_child(_pedestal_bits)
	var gold := U.mat(Color(1.0, 0.74, 0.28), 0.35).duplicate() as StandardMaterial3D   # (U's are shared)
	gold.metallic = 0.7
	gold.emission_enabled = true
	gold.emission = Color(0.45, 0.28, 0.05)
	match kind:
		"gold":
			var band := TorusMesh.new()
			band.inner_radius = 1.13
			band.outer_radius = 1.22
			var b := MeshInstance3D.new()
			b.mesh = band
			b.material_override = gold
			b.scale = Vector3(1, 0.7, 1)
			b.position = Vector3(0, -0.16, 0)
			_pedestal_bits.add_child(b)
			var step := U.cylinder(_pedestal_bits, 1.42, 0.22, U.mat(Color(0.24, 0.16, 0.08), 0.8), Vector3(0, -0.56, 0))
			step.mesh = step.mesh.duplicate()
			(step.mesh as CylinderMesh).radial_segments = 8   # an eight-sided gold-edged step
			var rim := U.cylinder(_pedestal_bits, 1.46, 0.06, gold, Vector3(0, -0.44, 0))
			rim.mesh = rim.mesh.duplicate()
			(rim.mesh as CylinderMesh).radial_segments = 8
		"dais":
			var bone := U.mat(Color(0.8, 0.74, 0.64), 0.75)
			var dark := U.mat(Color(0.2, 0.17, 0.16), 0.9)
			for i in 2:
				var r := 1.5 + 0.38 * i
				var y := -0.6 - 0.3 * i
				var st := U.cylinder(_pedestal_bits, r, 0.3, bone if i == 0 else dark, Vector3(0, y, 0))
				st.mesh = st.mesh.duplicate()
				(st.mesh as CylinderMesh).radial_segments = 40
				var trim := U.cylinder(_pedestal_bits, r + 0.03, 0.05, gold, Vector3(0, y + 0.26, 0))
				trim.mesh = trim.mesh.duplicate()
				(trim.mesh as CylinderMesh).radial_segments = 40
			# a ring of skulls round the first step, their eyes lit (v629: each skull's own
			# eyes, so the first wearing can light them one by one)
			for k in 10:
				var eye := U.unlit(EYE_LIT).duplicate() as StandardMaterial3D
				_dais_eyes.append(eye)
				var a := TAU * k / 10.0 + 0.15
				var at := Vector3(cos(a) * 1.52, -0.47, sin(a) * 1.52)
				var skull := Node3D.new()
				skull.position = at
				skull.rotation.y = -a + PI * 0.5
				_pedestal_bits.add_child(skull)
				_dais_skulls.append(skull)
				U.sphere(skull, 0.14, bone, Vector3(0, 0.03, 0))
				U.box(skull, Vector3(0.14, 0.08, 0.1), bone, Vector3(0, -0.08, 0.02))
				for sx in [-0.05, 0.05]:
					U.sphere(skull, 0.035, eye, Vector3(sx, 0.04, 0.12))
		"sky":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.55
			cone.bottom_radius = 1.25
			cone.height = 5.5
			cone.cap_top = false
			cone.cap_bottom = false
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.albedo_color = Color(0.6, 0.75, 1.0, 0.16)
			m.albedo_texture = _shaft_fade()
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			var shaft := MeshInstance3D.new()
			shaft.mesh = cone
			shaft.material_override = m
			shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shaft.position = Vector3(0, 2.6, 0)
			_pedestal_bits.add_child(shaft)


## A shaft of light's fade: bright at the floor, gone at the top.
static func _shaft_fade() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_color(1, Color(1, 1, 1, 1.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 64
	return t


## Puts `def` (an entry of Heroes.LIST) on the pedestal, with a little flourish; `gold` adds
## a Master's frame round it, in `frame_col` (HeroMastery.frame_color: gold, then the Legend
## road's Diamond, Mythic and Legend).
func show_hero(def: Dictionary, gold := false, frame_col := Color(1.0, 0.8, 0.3)) -> void:
	_held_for = ""   # (v607: where the weapon is, worked out again for this hero)
	_shown_at = _time
	_def = def
	_gold = gold
	_gold_ring.visible = gold
	if gold and frame_col != _frame_col:
		_frame_col = frame_col
		_gold_ring.material_override = U.unlit(frame_col)
	if _visual:
		_visual.queue_free()
	var extras: Array = def.get("style", {}).get("extras", [])
	var tall := false
	for x in ["crown", "crypt_crown", "storm_halo", "flame_crown", "star_circlet", "moon_crown", "candle_crown", "lion_head", "halo", "horns", "starfall_crown", "emperor_crown"] + LanternLooks.HATS.keys():
		tall = tall or extras.has(x)
	# (version 332: the Bone Wyrm flies its loop above the hero's shoulder: frame it whole too)
	tall = tall or str(def.get("style", {}).get("legend", {}).get("pet", "")) == "wyrm"
	_taller = extras.has("crypt_crown")
	_visual = CharacterVisual.new()
	_visual.outline_me = true
	_pivot.add_child(_visual)
	_visual.build(Heroes.look(def, true))
	_turn_shields()
	# Version 584 (582 review, art ask 4): the edge glow in the hero's colour washed in over
	# the face up close (the Barbarian's green read as a sickly film on his cheeks and round
	# his eyes); on the pedestal it only hugs the outline, the back light does the rest.
	var rim := _visual._tint_mat as ShaderMaterial
	if rim and rim.get_shader_parameter("power") != null:
		var rc: Color = rim.get_shader_parameter("rim")
		rim.set_shader_parameter("rim", Color(rc, rc.a * STAGE_RIM))
		rim.set_shader_parameter("power", STAGE_RIM_POWER)
	# Version 230: a hero holding a great two-handed weapon holds it out to the side; the
	# camera steps back and over so its head (a hammer, a maul, a cleaver) stays in view.
	_wide = false
	for n in _visual.find_children("2H_*", "MeshInstance3D", true, false):
		if str(n.name) in ["2H_Sword", "2H_Axe"] and (n as Node3D).visible and (n.get_parent() as Node3D).visible:
			_wide = true
	_duo = str(def.get("style", {}).get("legend", {}).get("finisher", "")) != ""
	_seated = str(def.get("style", {}).get("legend", {}).get("grand", "")) == "emperor" and not show_back
	_frame_camera(tall)
	if def.has("aura"):
		if str(def.aura.get("motif", "")) != "souls":   # (v477: souls rise as real souls on the pedestal, LookFx.soul_rise)
			_visual.add_child(Fx.aura_motif(def.aura, 1.0, true))   # a Master aura's trail of light (v607: with its charm; v713: its things, solid)
		if def.aura.get("sigil", false):
			CryptSigil.make(_visual, 2.6, 1.2)   # the Crypt King's sigil on the pedestal
		_visual.add_child(LookFx.aura_fx(def.aura, true))
	elif def.get("glow_on", false):
		_visual.add_child(Fx.glow_trail(str(def.get("ring_fx", "flow")), Color(def.ring), def.get("ring2"), int(def.get("ring_tier", 0))))   # (Dec 16 fix 5)
	_visual.attack(def.id == "mage")
	if _visual._anim:
		# (v480, review of 479 fix 1: a hero built in slow motion, the feat reveal straight
		# after a boss's last blow, blended out of the T-pose over seconds of real time:
		# start the idle at once, with no blend)
		if _visual._anim.current_animation == "" and _visual._anim_names.has("idle"):
			_visual._anim.play(str(_visual._anim_names["idle"]), 0.0)
		_signature(str(def.get("id", "")))
		_visual._anim.advance(0.0)   # pose them now, so they never flash up in a T-pose
	if show_back or hide_shield:
		for n in _visual.find_children("*hield*", "Node3D", true, false):
			(n as Node3D).visible = false
	if show_back:
		if back_angle == BACK:
			# (wings: the hero's own cape or cloak hid the wings' roots as a big blob)
			for n in _visual.find_children("*_Cape", "MeshInstance3D", true, false) + _visual.find_children("*_Cloak", "MeshInstance3D", true, false):
				(n as Node3D).visible = false
	_pivot.rotation.y = _rest()
	_hold = 0.0
	_time = 0.0
	_flourish = 3.0
	_end_wear()
	_reveal_t = -1.0
	_settle = 0.0
	_light(0.0, 0.0)
	var col: Color = def.ring
	_ring_mat.albedo_color = col
	var fr := HeroStyle.feet_ring(def)   # (fix 3: the aura's colour when no Glow is worn)
	LookFx.set_ring(_glow_ring.material_override, fr[0], fr[1], str(def.get("ring_fx", "flow")), int(def.get("ring_tier", 0)))
	_glow_mat.albedo_color = Color(col, 0.45)
	_back_light.light_color = col
	if _portrait:
		_show_live(false)   # the picture of the new hero


## Shows off the look in `slot` that the hero on the pedestal has just won or is trying on
## (version 131): the lights go down, the pedestal flares in the look's colour with a burst
## of sparks, the camera moves in on it (the head for headwear, the hands for a weapon...)
## while the hero spins round once, then they cheer and the camera eases back. A glow or
## aura shines brighter through all of it. `quick`: a shorter one, for trying looks on.
## `turn` false (v711, after the Vault's gate: "hold on the hero's face with no spin"; the
## Emperor's spin ended on the back of his throne): the camera leans in on the hero as they stand.
var _reveal_turn := true
## (v712) false: a reveal keeps the camera where it is (the Bazaar's stall is a short, wide
## window; leaning in on a hat there cut the hero off at the chin).
var reveal_lean := true

## Dec 16 cosmetics hunt, fix 4 ("the Knight's four shields are one grey slab"): on the
## pedestal the idle pose holds a shield edge-on to the camera, so the Crest, Spiked and Tower
## shields showed only their rims. Here (not in a run) each shield is turned to show its face.
const SHIELD_TURN := -1.1


func _turn_shields() -> void:
	for n in _visual.find_children("*Shield*", "MeshInstance3D", true, false):
		(n as Node3D).rotate_object_local(Vector3.RIGHT, SHIELD_TURN)
	# (Dec 16: the Gilded hammer, head down by the floor, read as a gold block; on the
	# pedestal it rests over his shoulder, head up)
	for n in _visual.find_children("SunHammerTilt", "Node3D", true, false):
		(n as Node3D).rotation = Vector3(0, 0, -1.1)


func reveal(slot: String, quick := false, turn := true) -> void:
	if _visual == null:
		return
	_reveal_turn = turn
	if not turn:
		_pivot.rotation.y = _rest()
	_reveal_slot = slot
	_reveal_t = 0.0
	_reveal_len = 1.8 if quick else 2.9
	_emoted = quick
	_hold = 0.0
	var col: Color = _def.get("ring", Color.WHITE)
	if slot == "aura" and _def.has("aura"):
		col = _def.aura.get("spark", col)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.25, Color(col.lightened(0.3), 1.0))
	g.set_color(g.get_point_count() - 1, Color(col, 0.0))
	_sparks.color_ramp = g
	_sparks.amount = 30 if quick else 48
	_sparks.restart()
	_sparks.emitting = true
	if not quick:
		Sfx.play("shimmer", 0.8)


## Version 678 (12-critic review of 662, fix 4: "the top stage only idles; picking a look
## gives no show-off moment"; "a one-second 'wear it' moment on the stage"): a look put on gets
## its second. The hero spins once round to face us, a band of light in the look's own colour
## sweeps up them from the pedestal, sparks of that colour burst off them, the light flares
## and the camera leans in on what changed, then eases back.
const WEAR_IT_LEN := 1.0
const REVEAL_STEP := 0.05
var _wear_ring: MeshInstance3D
var _wear_ring_t := -1.0

func wear_it(slot: String, col: Color, sound := true, turn := true) -> void:
	if _visual == null or _root == null:
		return
	_end_wear()
	# (lab: Midnight's pale silver trim swept up as plain white; the look's own hue, made bright)
	col = Color(1.0, 0.85, 0.45) if col.s < 0.06 else Color.from_hsv(col.h, maxf(col.s, 0.5), maxf(col.v, 0.95))
	reveal(slot, true, turn)
	_reveal_len = WEAR_IT_LEN
	_emoted = true   # (no emote: a second is a flourish, not a show)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.25, Color(col.lightened(0.25), 1.0))
	g.set_color(g.get_point_count() - 1, Color(col, 0.0))
	_sparks.color_ramp = g
	_sparks.amount = 40
	_sparks.restart()
	_sparks.emitting = true
	if _wear_ring == null:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.6
		tor.outer_radius = 0.8
		_wear_ring = MeshInstance3D.new()
		_wear_ring.mesh = tor
		var m := U.unlit(Color.WHITE).duplicate() as StandardMaterial3D
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_wear_ring.material_override = m
		_wear_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(_wear_ring)
	(_wear_ring.material_override as StandardMaterial3D).set_meta("col", col)
	_wear_ring_t = 0.0
	_wear_ring_tick(0.0)
	if sound:   # (v712: not when the Bazaar's stall tries the day's looks on by itself)
		Sfx.play("shimmer", 0.7, 1.2)


## The band of light, 0.7 s from the pedestal to over the head.
func _wear_ring_tick(delta: float) -> void:
	if _wear_ring_t < 0.0 or _wear_ring == null:
		return
	_wear_ring_t += delta
	var k := clampf(_wear_ring_t / 0.7, 0.0, 1.0)
	_wear_ring.visible = k < 1.0
	_wear_ring.position = Vector3(0, lerpf(0.05, 2.2, ease(k, 0.6)), 0)
	var sc := lerpf(1.3, 0.75, k)
	_wear_ring.scale = Vector3(sc, 0.6, sc)
	var m := _wear_ring.material_override as StandardMaterial3D
	var c: Color = m.get_meta("col", Color.WHITE)
	m.albedo_color = Color(c, sin(PI * k) * 0.7)   # (lab: brighter added up to plain white over the hero)
	if k >= 1.0:
		_wear_ring_t = -1.0


func revealing() -> bool:
	return _reveal_t >= 0.0 or _wear_t >= 0.0


## v629: the first wearing of a Vault look. `tier` 0 (under 100,000), 1 (under 400,000) or 2
## (the dearest, on the dais). Returns how long the whole show takes, turn and cheer included.
func first_wear(tier: int, slot: String) -> float:
	if _visual == null or _root == null:
		reveal(slot)
		return _reveal_len
	_end_wear()
	_wear_tier = clampi(tier, 0, 2)
	_wear_slot = slot
	_wear_t = 0.0
	_wear_lit = 0
	_wear_landed = false
	_reveal_t = -1.0
	var eyes := _dais_eyes.size() if _wear_tier == 2 else 0
	_wear_show = float(WEAR_RISE[_wear_tier]) + (0.75 if _wear_tier == 1 else 0.0) + (0.15 + 0.12 * eyes if eyes > 0 else 0.0)
	_wear_base.clear()
	for c in _root.get_children():
		if c is Light3D or c == _place_bits or not (c is Node3D):
			continue
		_wear_base[c] = (c as Node3D).position.y
	for m in _dais_eyes:
		m.albedo_color = EYE_DARK
	_pivot.rotation.y = _rest()
	_light(0.5, 0.0)
	_update_wear(0.0)
	Sfx.play("chest_rattle" if Sfx.has("chest_rattle") else "slam", 0.45 + 0.15 * _wear_tier, 0.7)
	return _wear_show + float(WEAR_REVEAL[_wear_tier])


func _update_wear(delta: float) -> void:
	_wear_t += delta
	var t := _wear_t
	var rise: float = WEAR_RISE[_wear_tier]
	var depth: float = WEAR_DEPTH[_wear_tier]
	var u := clampf(t / rise, 0.0, 1.0)
	var off := -depth * pow(1.0 - u, 3.0)
	if u >= 1.0:
		var v := t - rise
		off = 0.05 * depth * exp(-9.0 * v) * sin(v * 26.0)   # (it lands with a little bounce)
		if not _wear_landed:
			_wear_landed = true
			Sfx.play("slam", 0.4 + 0.15 * _wear_tier, 0.75)
			_sparks.restart()
			_sparks.emitting = true
			if Game.vibration:
				Input.vibrate_handheld(30 + 30 * _wear_tier)
	for n in _wear_base:
		if is_instance_valid(n):
			(n as Node3D).position.y = float(_wear_base[n]) + off
	# the camera stands back and lower (the pedestal in the picture), still but for a rumble
	# while it rises, and eases back to the usual framing as the show ends
	var a := _framing()
	var wide := 1.0 - smoothstep(_wear_show - 0.45, _wear_show, t)
	var drop := Vector3(0, -float(WEAR_DOWN[_wear_tier]), 0) * wide
	var dir := ((a[0] as Vector3) - (a[1] as Vector3)).normalized()
	var shake := (1.0 - u) * 0.025 * (1.0 + _wear_tier)
	var eye: Vector3 = a[0] + dir * float(WEAR_BACK[_wear_tier]) * wide + drop + Vector3(sin(t * 53.0), cos(t * 41.0), 0.0) * shake
	var look: Vector3 = a[1] + drop * 1.1
	_cam.transform = Transform3D(Basis.looking_at(look - eye), eye)
	if _wear_tier == 1:
		_sweep(clampf((t - rise) / 0.75, 0.0, 1.0))
	if _wear_tier == 2:
		for i in _dais_eyes.size():
			var at := rise + 0.15 + 0.12 * i
			var m := _dais_eyes[i]
			if t < at:
				m.albedo_color = EYE_DARK
				continue
			m.albedo_color = EYE_LIT.lerp(Color(1.0, 0.95, 0.75), exp(-8.0 * (t - at)))
			if i < _dais_skulls.size() and is_instance_valid(_dais_skulls[i]):
				var pop := (t - at) * 9.0
				_dais_skulls[i].scale = Vector3.ONE * (1.0 + 0.5 * sin(PI * minf(pop, 1.0)) * float(pop < 1.0))
			if i >= _wear_lit:
				_wear_lit = i + 1
				Sfx.play("chest_tick" if Sfx.has("chest_tick") else "coin", 0.55, 0.8 + 0.07 * i)
	if t >= _wear_show:
		_end_wear()
		reveal(_wear_slot)
		_reveal_len = WEAR_REVEAL[_wear_tier]


## A ring of gold light sweeping up the hero from the gold band (`k` 0 to 1).
func _sweep(k: float) -> void:
	if _wear_sweep == null:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.6   # (lab: a bolder band of light; 0.66 to 0.74 read as a thin halo)
		tor.outer_radius = 0.8
		_wear_sweep = MeshInstance3D.new()
		_wear_sweep.mesh = tor
		var m := U.unlit(Color(1.0, 0.82, 0.35)).duplicate() as StandardMaterial3D
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_wear_sweep.material_override = m
		_wear_sweep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(_wear_sweep)
	_wear_sweep.visible = k > 0.0 and k < 1.0
	_wear_sweep.position = Vector3(0, lerpf(0.05, 2.3, ease(k, 0.7)), 0)
	var s := lerpf(1.35, 0.8, k)
	_wear_sweep.scale = Vector3(s, 0.6, s)
	var c := Color(1.0, 0.82, 0.35, sin(PI * k) * 0.9)
	(_wear_sweep.material_override as StandardMaterial3D).albedo_color = c


func _end_wear() -> void:
	if _wear_t < 0.0:
		return
	_wear_t = -1.0
	for n in _wear_base:
		if is_instance_valid(n):
			(n as Node3D).position.y = float(_wear_base[n])
	_wear_base.clear()
	for m in _dais_eyes:
		m.albedo_color = EYE_LIT
	for sk in _dais_skulls:
		if is_instance_valid(sk):
			sk.scale = Vector3.ONE
	if _wear_sweep != null:
		_wear_sweep.visible = false
	_frame_camera(_tall)


## The stage's lights for `dim` (0 normal, 1 down for a reveal) and the look's `flare`.
func _light(dim: float, flare: float) -> void:
	_key.light_energy = lerpf(1.3, 0.55, dim)
	_env.ambient_light_energy = lerpf(0.7, 0.34, dim)
	_back_light.light_energy = 2.5 + 1.5 * dim + 5.0 * flare
	var c := _glow_mat.albedo_color
	c.a = clampf(0.45 + 0.3 * dim + 0.55 * flare, 0.0, 1.0)
	_glow_mat.albedo_color = c
	if _visual:
		_visual.rim_boost(1.0 + 0.9 * dim + 2.2 * flare)


func _update_reveal(delta: float) -> void:
	_reveal_t += delta
	var x := clampf(_reveal_t / _reveal_len, 0.0, 1.0)
	# One full turn, fast at first and slowing to a stop facing the front.
	var s := clampf(_reveal_t / (_reveal_len * 0.55), 0.0, 1.0)
	_pivot.rotation.y = _rest() + (TAU * (1.0 - pow(1.0 - s, 3.0)) if _reveal_turn else 0.0)
	# In, hold, back out.
	var z := smoothstep(0.0, 0.18, x) * (1.0 - smoothstep(0.8, 1.0, x))
	if not reveal_lean:
		z = 0.0
	var a := _framing()
	# (v520, review of 519: the glow's look-down-at-the-feet framing is for browsing the Style
	# tab only; a reveal (a Feat, a drop) keeps the whole hero, face and ring, in the picture)
	var b := _shifted(_zoomed("" if _reveal_slot == "glow" else _reveal_slot))
	var eye: Vector3 = a[0].lerp(b[0], z)
	var at: Vector3 = a[1].lerp(b[1], z)
	_cam.transform = Transform3D(Basis.looking_at(at - eye), eye)
	var glowing := _reveal_slot == "glow" or _reveal_slot == "aura"
	var flare := exp(-pow((x - 0.1) / 0.07, 2.0)) * (1.0 if glowing else 0.55)
	_settle = 0.55 if _reveal_slot == "glow" else 0.0
	_light(maxf(z * (1.0 if glowing else 0.7), _settle * smoothstep(0.7, 1.0, x)), flare)
	if not _emoted and x >= 0.55:
		_emoted = true
		var h := Heroes.get_hero(str(_def.get("id", "")))
		_visual.emote(h.get("emote", []))
	if x >= 1.0:
		_reveal_t = -1.0
		_time = 0.0   # the sway starts again from the front
		_frame_camera(_tall)
		_light(_settle, 0.0)


## The hero on the pedestal plays their emote (version 129).
## v518 (review of 509, fix 10, "poses that say who the hero is"): on a stage each hero
## stands in their own stance, looped, instead of the same stock idle: the Knight behind his
## raised shield, the Barbarian in a fighter's crouch, the Mage weaving a spell, the Rogue
## aiming the crossbow. (A looping copy, so the game's own one-shot animations are untouched.)
const SIGNATURE := {"knight": "Blocking", "barbarian": "2H_Melee_Idle", "mage": "Spellcasting", "rogue": "1H_Ranged_Aiming", "warden": "2H_Melee_Idle"}
## The short idle moves: the Knight bashes with his shield, the Barbarian takes a practice
## swing, the Mage flicks a spell, the Rogue reloads the crossbow.
const IDLE_MOVE := {"knight": "Block_Attack", "barbarian": "2H_Melee_Attack_Slice", "mage": "Spellcast_Shoot", "rogue": "1H_Ranged_Reload", "warden": "1H_Melee_Attack_Slice_Diagonal"}
## Version 624 (review of 609, fix 4: "the Knight lowers his shield and salutes"): without his
## raised-shield stance (Heroes since v610) he raises his sword in salute now and then.
const IDLE_MOVE_OPEN := {"knight": "Cheer"}

func _signature(id: String) -> void:
	var n: String = SIGNATURE.get(id, "")
	var anim: AnimationPlayer = _visual._anim
	if n == "" or show_back or anim == null or not anim.has_animation(n) or (id == "knight" and not knight_block):
		return
	if not anim.has_animation_library("stage"):
		var lib := AnimationLibrary.new()
		var loop := anim.get_animation(n).duplicate() as Animation
		loop.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation("pose", loop)
		anim.add_animation_library("stage", lib)
	_visual._anim_names["idle"] = "stage/pose"
	anim.play("stage/pose", 0.0)


## Version 607 (12-critic review of 598, fix 9: "add a 2-second special preview on the stage
## when you tap SPECIAL"; "no picture shows the hero acting out who they are"): the hero
## plays their special, small, on the pedestal. The Knight's Shield Slam (a shield bash, a
## ring of force and stones thrown up), the Barbarian's Whirlwind (a spin inside rings of
## steel), the Mage's Meteor (a fireball dropped in front of them, a burst of fire), the
## Rogue's Shadow Volley (a fan of knives thrown out at you).
var _show_fx: Node3D
var _show_tw: Tween

func showcase() -> void:
	if _visual == null or not is_instance_valid(_visual) or _root == null or show_back or _reveal_t >= 0.0:
		return
	if _show_fx != null and is_instance_valid(_show_fx):
		_show_fx.queue_free()
	if _show_tw != null and _show_tw.is_valid():
		_show_tw.kill()
	_show_fx = Node3D.new()
	_root.add_child(_show_fx)
	var fx := _show_fx
	_hold = 2.4   # (no idle move, sway or turn over it)
	_pivot.rotation.y = _rest()
	var ring: Color = _def.get("ring", Color(1.0, 0.8, 0.3))
	# (v661, the v660 check: bound to its own effects, so a showcase cut short by a new set
	# doesn't call back into freed nodes; that was an engine error on every hero switch)
	var tw := fx.create_tween()
	_show_tw = tw
	match str(_def.get("id", "")):
		"knight":
			# (turned to his side for it: from the front the raised shield lay flat across his mouth
			# and read as a great brown beard)
			_visual.play_named("Block_Attack")
			var turn := fx.create_tween()
			turn.tween_property(_pivot, "rotation:y", _rest() + 0.85, 0.14).set_ease(Tween.EASE_OUT)
			turn.tween_interval(1.0)
			turn.tween_property(_pivot, "rotation:y", _rest(), 0.3).set_trans(Tween.TRANS_SINE)
			tw.tween_interval(0.32)
			tw.tween_callback(func() -> void:
				_fx_ring(fx, Vector3(0, 0.06, 0.55), Color(1.0, 0.86, 0.45), 0.25, 2.1, 0.6)
				_fx_ring(fx, Vector3(0, 0.06, 0.55), ring.lightened(0.3), 0.15, 1.4, 0.45)
				_fx_rocks(fx, Vector3(0, 0.05, 0.55), Color(0.42, 0.38, 0.36), 7, 1.5, 0.8)
				_fx_flash(fx, Vector3(0, 0.6, 0.8), Color(1.0, 0.85, 0.5)))
		"barbarian":
			_visual.play_named("2H_Melee_Attack_Spinning")
			for k in 2:
				_fx_swoosh(fx, 0.75 + 0.35 * k, 1.2 - 0.1 * k, k)
			tw.tween_interval(1.5)
			tw.tween_callback(func() -> void:
				if is_instance_valid(_visual) and _visual._anim:
					_visual._anim.play(str(_visual._anim_names.get("idle", "Idle")), 0.25))
		"mage":
			_visual.play_named("Spellcast_Raise")
			tw.tween_interval(0.35)
			tw.tween_callback(func() -> void: _fx_meteor(fx, Vector3(0.85, 0.08, 0.9), Color(1.0, 0.5, 0.15)))
		"warden":
			# Hollis's Chain Slam: the chain swung down, the heap slammed, a ring of force
			_visual.play_named("1H_Melee_Attack_Chop")
			tw.tween_interval(0.36)
			tw.tween_callback(func() -> void:
				_fx_ring(fx, Vector3(0, 0.06, 0.7), Color(0.3, 1.0, 0.85), 0.2, 2.0, 0.6)
				_fx_ring(fx, Vector3(0, 0.06, 0.7), ring.lightened(0.35), 0.12, 1.3, 0.45)
				_fx_rocks(fx, Vector3(0, 0.05, 0.7), Color(0.4, 0.42, 0.46), 8, 1.4, 0.8)
				_fx_flash(fx, Vector3(0, 0.5, 0.9), Color(0.5, 1.0, 0.9)))
		"rogue":
			_visual.play_named("Throw")
			tw.tween_interval(0.28)
			tw.tween_callback(func() -> void: _fx_knives(fx, Vector3(0.25, 1.15, 0.35), Color(0.62, 0.45, 1.0)))
	tw.tween_interval(2.2)
	tw.tween_callback(func() -> void:
		if is_instance_valid(fx):
			fx.queue_free())


func _fx_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA   # (mixed, not added: the stage's picture is see-through)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


## A soft round light of colour `c`, always facing the camera.
func _fx_glow(c: Color) -> StandardMaterial3D:
	var m := _fx_mat(c)
	m.albedo_texture = U.soft_circle()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	return m


## A flat ring racing out over the floor and fading.
func _fx_ring(fx: Node3D, at: Vector3, c: Color, from: float, to: float, life: float) -> void:
	if not is_instance_valid(fx):
		return   # (the showcase was cut short: another hero stepped up)
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	t.rings = 40
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = _fx_mat(Color(c, 0.9))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3(from, 0.25, from)
	fx.add_child(mi)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(to, 0.12, to), life).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi.material_override, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)


## Stones (or embers) thrown up and out from `at`, tumbling, falling back.
func _fx_rocks(fx: Node3D, at: Vector3, c: Color, n: int, reach: float, life: float, glow := false) -> void:
	if not is_instance_valid(fx):
		return   # (the showcase was cut short: another hero stepped up)
	var m := U.mat(c, 0.9).duplicate() as StandardMaterial3D
	if glow:   # (Dec 22 2026: embers were flat orange boxes; now soft round sparks)
		m = _fx_glow(c)
	for i in n:
		var b := BoxMesh.new()
		var sz := 0.09 + 0.06 * fmod(i * 0.618, 1.0)
		b.size = Vector3(sz, sz * 0.8, sz * 1.1)
		var mi := MeshInstance3D.new()
		mi.mesh = b
		mi.material_override = m
		if glow:
			var spark := QuadMesh.new()
			spark.size = Vector2.ONE * sz * 2.4
			mi.mesh = spark
			var hot := QuadMesh.new()
			hot.size = spark.size * 0.5
			var core := MeshInstance3D.new()
			core.mesh = hot
			core.material_override = m.duplicate()
			(core.material_override as StandardMaterial3D).albedo_color = c.lerp(Color(1.0, 0.97, 0.8), 0.75)
			(core.material_override as StandardMaterial3D).render_priority = 1
			mi.add_child(core)
		mi.position = at
		fx.add_child(mi)
		var a := TAU * (i + 0.3 * fmod(i * 0.37, 1.0)) / n
		var to := at + Vector3(cos(a), 0, sin(a)) * reach * (0.6 + 0.4 * fmod(i * 0.53, 1.0))
		var up := 0.6 + 0.5 * fmod(i * 0.71, 1.0)
		var spin := Vector3(fmod(i * 1.7, 3.0) + 2.0, fmod(i * 2.3, 3.0) + 1.0, 0.0)
		var fly := func(k: float) -> void:
			if is_instance_valid(mi):
				mi.position = at.lerp(to, k) + Vector3(0, 4.0 * up * k * (1.0 - k), 0)
				mi.rotation = spin * k * 3.0
				mi.scale = Vector3.ONE * (1.0 - smoothstep(0.75, 1.0, k))
		mi.create_tween().tween_method(fly, 0.0, 1.0, life)


## A quick light on the stage (an OmniLight3D flaring and dying away).
func _fx_flash(fx: Node3D, at: Vector3, c: Color) -> void:
	if not is_instance_valid(fx):
		return   # (the showcase was cut short: another hero stepped up)
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = 3.5
	l.light_energy = 3.0
	l.position = at
	fx.add_child(l)
	l.create_tween().tween_property(l, "light_energy", 0.0, 0.5).set_ease(Tween.EASE_OUT)


## Whirlwind: a ring of steel streaks round the spinning hero, turning fast, then gone.
func _fx_swoosh(fx: Node3D, y: float, r: float, k: int) -> void:
	if not is_instance_valid(fx):
		return   # (the showcase was cut short: another hero stepped up)
	# (Dec 22 2026: a whole ring of one white read as tape wound round him; a blade's trail now,
	# wide and bright at its head and thinning out behind it)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 41:
		var u := j / 40.0
		var a := TAU * 0.62 * u + PI * k
		var out := Vector3(cos(a), 0, sin(a))
		var wide := 0.012 + 0.075 * u * (1.0 if u < 0.94 else (1.0 - u) / 0.06)
		for s in [-1.0, 1.0]:
			im.surface_set_color(Color(1, 1, 1, u * u * (1.0 if s > 0.0 else 0.55)))
			im.surface_add_vertex(out * (r - 0.05 * s) + Vector3(0, s * wide, 0))
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := _fx_mat(Color(0.88, 0.95, 1.0, 0.0))
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, y, 0)
	mi.rotation = Vector3(0.12 * (1 - 2 * k), 0, 0.08)
	fx.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 1.0, 0.15)
	tw.tween_interval(1.1)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	mi.create_tween().tween_property(mi, "rotation:y", -TAU * 3.0, 1.55)
	# a second, fainter streak trailing it, and sparks flung off the blade's path
	_fx_rocks(fx, Vector3(0, y, 0), Color(1.0, 0.85, 0.5), 6, r + 0.5, 0.6, true)


## Meteor: a fireball dropped in front of the hero; fire and embers where it lands.
func _fx_meteor(fx: Node3D, at: Vector3, c: Color) -> void:
	if not is_instance_valid(fx):
		return   # (the showcase was cut short: another hero stepped up)
	# (Dec 22 2026: it was a flat yellow disc with a flat orange oval behind it) a burning ball
	# made of soft lights, white at its heart, its flame thinning out along the way it came
	var from := at + Vector3(-0.8, 3.4, -0.6)
	var back := (from - at).normalized()
	var ball := Node3D.new()
	var add := func(size: float, col: Color, off: Vector3, order: int) -> void:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size
		mi.mesh = q
		var m := _fx_glow(col)
		m.render_priority = order
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = off
		ball.add_child(mi)
	for i in range(9, 0, -1):
		var u := i / 9.0
		add.call(lerpf(0.85, 0.18, u), Color(c.lerp(Color(0.9, 0.2, 0.05), u), 0.95 * (1.0 - u * 0.75)), back * 1.25 * u, 0)
	add.call(1.3, Color(1.0, 0.45, 0.1, 0.55), Vector3.ZERO, 1)
	add.call(0.85, Color(1.0, 0.65, 0.2, 1.0), Vector3.ZERO, 2)
	add.call(0.6, Color(1.0, 0.95, 0.75, 1.0), Vector3.ZERO, 3)
	fx.add_child(ball)
	ball.position = from
	var tw := ball.create_tween()
	tw.tween_property(ball, "position", at + Vector3(0, 0.15, 0), 0.42).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(ball):
			ball.queue_free()
		_fx_ring(fx, at, Color(1.0, 0.6, 0.2), 0.2, 1.8, 0.6)
		_fx_ring(fx, at, Color(1.0, 0.9, 0.5), 0.1, 1.1, 0.4)
		_fx_rocks(fx, at, Color(1.0, 0.55, 0.15), 9, 1.2, 0.7, true)
		_fx_flash(fx, at + Vector3(0, 0.5, 0.2), Color(1.0, 0.6, 0.25)))


## Shadow Volley: a fan of knives thrown out at the camera.
func _fx_knives(fx: Node3D, at: Vector3, c: Color) -> void:
	if not is_instance_valid(fx):
		return   # (the showcase was cut short: another hero stepped up)
	for i in 5:
		# (19zs, a critic: "a flat see-through purple slab on the platform": a thrown knife was
		# a plain box, seen end on as it passed) a slim blade with a point, gone before it is near
		var b := CylinderMesh.new()
		b.top_radius = 0.0
		b.bottom_radius = 0.05
		b.height = 0.42
		b.radial_segments = 4
		b.rings = 1
		var mi := Node3D.new()
		var blade := MeshInstance3D.new()
		blade.mesh = b
		blade.rotation.x = -PI * 0.5   # (its point ahead)
		blade.scale = Vector3(1.0, 1.0, 0.35)
		blade.material_override = _fx_mat(c.lightened(0.35 * float(i % 2)))
		mi.add_child(blade)
		fx.add_child(mi)
		var to := at + Vector3(-1.5 + 0.75 * i, -0.15 + 0.08 * (i % 2), 3.2)
		mi.position = at
		mi.look_at_from_position(at, to, Vector3.UP)
		var tw := mi.create_tween()
		tw.tween_interval(0.03 * i)
		tw.tween_property(mi, "position", to, 0.38).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(blade.material_override, "albedo_color:a", 0.0, 0.16).set_delay(0.2)
		tw.tween_callback(mi.hide)


func emote(names: Array) -> void:
	if _visual:
		_visual.emote(names)


## The picture's size: twice the stage's on High (sharp on big phones), 1.5 times on Low,
## and just the stage's own size once a bigger picture has failed on this phone (small).
func _draw_size() -> Vector2i:
	# Dec 17: on High the stage is drawn 3x its size in 540-wide units (1.5x a 1080-wide
	# phone's own pixels) and shrunk in, so the hero's edges come out smooth (was 2x = 1:1).
	var k := 1.0 if small else ((RENDER_SCALE_HIGH if Game.graphics_level == 3 else RENDER_SCALE) if Game._high_graphics else 1.5)
	return Vector2i(maxi(2, int(_stage_size.x * k)), maxi(2, int(_stage_size.y * k)))


## Only draws while its screen is open.
## Version 135: the picture keeps its size while closed (on Low too) and is drawn every frame
## while open (UPDATE_ALWAYS), the way Godot's own viewport containers draw. It used to be
## asked for one picture at a time, 30 times a second, and shrunk to 1 pixel when closed on
## Low; neither is needed, and both were unusual paths a phone's graphics driver could trip on.
func set_active(on: bool) -> void:
	if on:
		_tries = 0
		_redressed = false
		_repair_step = ""
	_start_drawing(on)
	set_process(on)
	_active = on
	if on:
		# A phone where the live stage failed this session shows the hero's picture at once
		# (never an empty pedestal), and the check below swaps the live one back in if it draws.
		_show_live(not _live_failed)
		# Version 135: every opening is checked (one look at the picture, a few frames in).
		_check_drawn()


func _start_drawing(on: bool) -> void:
	if on:
		var want := _draw_size()
		if _vp.size != want:
			_vp.size = want
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


## The live 3D stage, or the ready-made picture of the hero on show.
func _show_live(live: bool) -> void:
	var pic := _portrait_texture()
	_portrait = not live and pic != null
	if _portrait:
		texture = pic
		material = null
	else:
		texture = _vp.get_texture()
		material = _solid_mat if solid else _see_through(soft_edge, soft_sides)


## A ready-made picture of the hero on show (art/ui/heroes/<id>.png), or null.
func _portrait_texture() -> Texture2D:
	var path := "res://art/ui/heroes/%s.png" % str(_def.get("id", "rogue"))
	return load(path) if ResourceLoader.exists(path) else null


## How many things the stage drew in its last picture (Godot's own count: no stall).
func _drawn_objects() -> int:
	return RenderingServer.viewport_get_render_info(_vp.get_viewport_rid(),
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)


## A phone (a Galaxy S23 Ultra, Adreno 740) showed an empty stage on the Heroes and Style
## screens: no hero and no pedestal, not even after the stage was built again, until the game
## was restarted. It never happens on a computer. A few frames after the stage starts drawing,
## look at its picture; if something is missing, repair it, a different way each time:
##   the pedestal drew but not the hero: put the hero on again;
##   nothing drew: build the little 3D world again from scratch;
##   still nothing: build it on a solid backdrop (no see-through picture);
##   still nothing: build it at a smaller size;
##   still nothing: show the ready-made picture of the hero (and keep trying the live stage
##   on later openings).
## The first failure of a session, and what fixed it, go in the reports (with how many
## things the stage drew, which tells "not drawn at all" from "drawn but not seen").
func _check_drawn() -> void:
	if _checking or DisplayServer.get_name() == "headless":
		return
	_checking = true
	for i in 4:
		await RenderingServer.frame_post_draw
	_checking = false
	if not _active or not is_inside_tree():
		return
	var seen := _look_at()
	if seen == "ok":
		if _repair_step != "" and not _told:
			_told = true
			push_error("Hero preview fixed by: %s" % _repair_step)
		if _portrait or _live_failed:
			_live_failed = false
			_show_live(true)
		return
	var objs := _drawn_objects()
	if not _told and _tries == 0:
		push_error("Hero preview showed %s (%s, drew %d things, %s, graphics %d MB, %s%s)" % [seen, _vp.size, objs,
				Game.State.keys()[Game.state], int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
				"solid" if solid else "see-through", ", small" if small else ""])
	# Out of repairs for this opening (only one try when the picture is already standing in).
	if _tries >= (1 if _live_failed else 4) or _session_tries >= 16:
		if not _live_failed:
			_live_failed = true
			if not _told:
				_told = true
				push_error("Hero preview: nothing fixed it (%s); showing the hero's picture" % _repair_step)
		_show_live(false)
		return
	_tries += 1
	_session_tries += 1
	_repair(seen)
	_check_drawn()


## What the picture shows: "ok", "no hero" (pedestal only), "empty", or "clear" (colours
## were drawn but every pixel is see-through, so the screen shows nothing).
func _look_at() -> String:
	if fake_blank:
		return "empty"
	var img := _vp.get_texture().get_image()
	if img == null or img.is_empty():
		return "empty"
	var w := img.get_width()
	var h := img.get_height()
	if solid:
		# A solid backdrop: the corners must be the backdrop's colour (version 135: an
		# undrawn picture used to pass this look), and the hero must stand out against it.
		return "ok" if _is_backdrop(img.get_pixel(2, 2)) and _is_backdrop(img.get_pixel(w - 3, 2)) \
				and _hero_against_backdrop(img) else "empty"
	var solid_px := 0
	var colour_px := 0
	var hero_px := 0
	var step := maxi(4, w / 100)
	for y in range(h / 8, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			if c.a > 0.3:
				solid_px += 1
				# The hero stands in the middle third, above the pedestal's top.
				if x > w / 3 and x < w * 2 / 3 and y < h * 0.7:
					hero_px += 1
			elif c.r + c.g + c.b > 0.12:
				colour_px += 1
	if solid_px == 0:
		return "clear" if colour_px > 20 else "empty"
	return "ok" if hero_px > 6 else "no hero"


static func _is_backdrop(c: Color) -> bool:
	return absf(c.r - BACKDROP.r) + absf(c.g - BACKDROP.g) + absf(c.b - BACKDROP.b) < 0.08


## On the solid backdrop: something in the hero's spot differs from the backdrop colour.
func _hero_against_backdrop(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(4, w / 100)
	var n := 0
	for y in range(h / 8, int(h * 0.7), step):
		for x in range(w / 3, w * 2 / 3, step):
			if not _is_backdrop(img.get_pixel(x, y)):
				n += 1
	return n > 6


func _repair(seen: String) -> void:
	if seen == "no hero" and not _redressed and not _def.is_empty():
		_redressed = true
		_repair_step = "putting the hero on again"
		show_hero(_def, _gold, _frame_col)
		return
	if _repair_step.begins_with("building it again") and not solid:
		solid = true
		_repair_step = "building it again on a solid backdrop"
	elif _repair_step.begins_with("building it again") and not small:
		small = true
		_repair_step = "building it again smaller"
	else:
		_repair_step = "building it again"
	_vp.queue_free()
	_visual = null
	_make_viewport()
	if not _def.is_empty():
		show_hero(_def, _gold, _frame_col)
	_start_drawing(true)
	_show_live(not _live_failed)


## The backdrop the stage is drawn on once see-through pictures fail: the Heroes and Style
## screens' purple at the pedestal's height, faded out at the edges so it has no hard box.
const BACKDROP := Color(0.17, 0.12, 0.31)

## Version 230: the see-through picture is drawn premultiplied, so glowing weapon fire and
## light added over nothing still shows, and soft edges have no dark fringe.
static var _premult: CanvasItemMaterial
static var _soft: ShaderMaterial
static var _soft_sides: ShaderMaterial
static func _see_through(soft := false, sides := false) -> Material:
	if sides and not soft:
		if _soft_sides == null:
			var sh := Shader.new()
			sh.code = """shader_type canvas_item;
render_mode blend_premul_alpha;
void fragment() {
	float m = (1.0 - smoothstep(0.84, 1.0, abs(UV.x - 0.5) * 2.0)) * (1.0 - smoothstep(0.9, 1.0, UV.y));
	COLOR = texture(TEXTURE, UV) * m;
}"""
			_soft_sides = ShaderMaterial.new()
			_soft_sides.shader = sh
		return _soft_sides
	if soft:
		if _soft == null:
			var sh := Shader.new()
			sh.code = """shader_type canvas_item;
render_mode blend_premul_alpha;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float m = (1.0 - smoothstep(0.72, 1.0, d.x)) * (1.0 - smoothstep(0.8, 1.0, d.y));
	COLOR = texture(TEXTURE, UV) * m;
}"""
			_soft = ShaderMaterial.new()
			_soft.shader = sh
		return _soft
	if _premult == null:
		_premult = CanvasItemMaterial.new()
		_premult.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _premult


func _set_solid() -> void:
	_vp.transparent_bg = false
	_cam.environment.background_mode = Environment.BG_COLOR
	_cam.environment.background_color = BACKDROP
	if _solid_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float m = (1.0 - smoothstep(0.7, 1.0, d.x)) * (1.0 - smoothstep(0.88, 1.0, d.y));
	COLOR = vec4(texture(TEXTURE, UV).rgb, m);
}"""
		_solid_mat = ShaderMaterial.new()
		_solid_mat.shader = sh
	material = _solid_mat


func _notification(what: int) -> void:
	# Coming back to the game while the stage is open: make sure it still draws.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _active:
		_check_drawn.call_deferred()


func _process(delta: float) -> void:
	_time += delta
	_set_tick(delta)   # (v624: the hero's set: banners, lantern, embers, the Mage's book)
	var bk := 1.0 if browse in LEAN_SLOTS else 0.0
	if browse != _browse_was:
		if _browse_was in LEAN_SLOTS and browse in LEAN_SLOTS:
			_glide = 0.8
		_browse_was = browse
	if _glide > 0.0 and _reveal_t < 0.0:
		_glide_camera(delta)
	elif absf(_browse_k - bk) > 0.001 and _reveal_t < 0.0:
		_browse_k = move_toward(_browse_k, bk, delta * 2.5)
		_frame_camera(_tall)
	if _wear_t >= 0.0:
		_update_wear(delta)
		return
	if _wear_ring_t >= 0.0:
		_wear_ring_tick(minf(delta, REVEAL_STEP))
	if _reveal_t >= 0.0:
		# (v678: a look is put on in the same frame the Style screen is rebuilt for it, a long
		# frame; a show steps at most 1/20 s a frame so that frame doesn't eat its start)
		_update_reveal(minf(delta, REVEAL_STEP))
		return
	if _hold > 0.0:
		_hold -= delta
		return
	if idle_moves and not show_back and _visual and _visual._anim:
		_flourish -= delta
		if _flourish <= 0.0:
			_flourish = randf_range(5.5, 7.5)
			var a := String(_visual._anim.current_animation)
			if a == "" or a.begins_with("stage/") or a == str(_visual._anim_names.get("idle", "")):
				var hid := str(_def.get("id", ""))
				if not set_moment(hid):   # (v659: on the Heroes screen, a moment on their set)
					_visual.play_named(str(IDLE_MOVE_OPEN.get(hid, IDLE_MOVE.get(hid, ""))) if (hid == "knight" and not knight_block) else str(IDLE_MOVE.get(hid, "")))
	var target := _rest() + sin(_time * 0.6) * (0.55 if show_back else 0.4)
	_pivot.rotation.y = lerp_angle(_pivot.rotation.y, target, minf(1.0, delta * 2.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_end_wear()   # (v629: turning the hero yourself ends the show at once)
		if _reveal_t >= 0.0:
			# Turning the hero yourself ends a reveal (the camera eases back at once).
			_reveal_t = -1.0
			_frame_camera(_tall)
			_light(_settle, 0.0)
		_pivot.rotation.y += (event as InputEventScreenDrag).relative.x * 0.012
		_hold = 2.5
		accept_event()
