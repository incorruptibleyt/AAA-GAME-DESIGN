class_name BattleView
extends Control
## Dec 13 aura review fix 6 (8 critics: "the Style screen sells things the run never shows";
## "add a top-down 'in a run' preview so players judge what they will actually see"): on the
## Style screen's aura tab, a small window shows the hero as a fight sees them: from high up at
## the fight camera's own angle, on the crypt's flagstones, with the aura built exactly as in a
## run (its things sized for the fight camera, its floor emblem, its trail, and the glow's ring
## at the feet). Drawn only while the aura tab is open.
## Dec 14 re-score fix 6 ("show it IN A FIGHT: a loop in a real room, skeletons, a dash, a
## burst"): the window is a short fight on a loop. The hero runs in by the crypt wall, dashes
## (the aura's dash prints, its marks, the Stormcaller's strike), cuts a skeleton down (the
## kill burst), throws their special (its burst, the Warhorn's blast) and two more fall; then
## the hero runs back round and the skeletons climb out of the floor again.
## Re-score 2 fix 6 ("a truer shop window: tap to enlarge, the run's zoom, a warm floor, with
## and without"): a tap makes it big, at the run camera's own distance (the hero as big against
## the room as on a phone in a run), and back; big, a button takes the aura off and puts it back;
## the room is lit warm, as a run's torches light it.

const RENDER := 2.0       # drawn at twice its size and shrunk: sharp on a phone
## The camera as the fight camera, this far off, aimed at the chest, following the hero part
## way: about five metres of floor across, the hero, the skeletons and the floor emblem whole.
const DIST := 7.6
## Big, the run's own distance: as wide a piece of floor as a phone shows in a run
## (Game.VIEW_HALF_WIDTH either side at the hero), so the hero and the aura are the size they are there.
var _run_dist := Game.VIEW_HALF_WIDTH / tan(deg_to_rad(Game.CAMERA_FOV) * 0.5)
const LOOK_Y := 0.85
const FOLLOW := 0.55
## Where the fight is, away from the floor's own centre piece (a ring of chain set in the
## flagstones, which read as an aura's emblem under the hero).
const CENTRE := Vector3(6.0, 0.0, 4.5)
const LOOP := 6.4
## The hero's way round the loop: [time s, spot from CENTRE]. Between two spots the hero runs
## (or, 1.2 to 1.45 s, dashes); on one spot they stand and fight.
const PATH := [[0.0, Vector3(-1.5, 0, 1.0)], [1.2, Vector3(-0.75, 0, 0.45)], [1.45, Vector3(0.2, 0, -0.05)],
	[2.3, Vector3(0.2, 0, -0.05)], [2.95, Vector3(0.35, 0, -0.45)], [3.75, Vector3(0.35, 0, -0.45)],
	[5.0, Vector3(-0.8, 0, 1.2)], [LOOP, Vector3(-1.5, 0, 1.0)]]
const DASH := [1.2, 1.45]
## The skeletons: where each stands, and when it falls (all a sword's reach off and up the
## picture from where the hero fights, so none stands between the hero and the camera).
const FOES := [[Vector3(1.3, 0, -0.45), 1.62], [Vector3(1.35, 0, -1.25), 3.35], [Vector3(-0.55, 0, -1.35), 3.4]]
const REVIVE := 5.7
## What the hero does when: [time, what].
const BEATS := [[1.2, "dash"], [1.5, "swing"], [1.62, "kill"], [3.15, "special"], [3.35, "kill"]]

var _frame: Panel
var _pic: TextureRect
var _cap: Label
var _vp: SubViewport
var _root: Node3D
var _cam: Camera3D
var _mover: Node3D
var _visual: CharacterVisual
var _fx: Node3D   # the aura's floor parts: they keep still while the hero turns (as hero._aura_fx)
var _on := false
var _t := 0.0
var _shown := ""
var _aura := {}
var _mage := false
var _foes: Array[CharacterVisual] = []
var _beat := 0          # the next of BEATS to play this time round
var _print_t := 0.0
var _burst_t := -10.0   # (as Hero.aura_kill: one kill burst at most every 1.4 s)
var _face := 0.0
## (re-score 2 fix 6) A tap: the Style screen makes the window big (or small again).
signal tapped
var big := false
var _dist := DIST
var _hint: Label
var _toggle: Button
var _aura_on := true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # (fix 6: tap to make it big)
	visible = false
	gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			tapped.emit())
	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.02, 0.05, 0.96)
	sb.border_color = Color(1.0, 0.8, 0.38)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	_frame.add_theme_stylebox_override("panel", sb)
	Hud.full(_frame)
	add_child(_frame)
	_vp = SubViewport.new()
	_vp.size = Vector2i(256, 256)
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_pic = TextureRect.new()
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	Hud.full(_pic)
	for side in ["left", "top", "right", "bottom"]:
		_pic.set("offset_" + side, 4.0 if side in ["left", "top"] else -4.0)
	add_child(_pic)
	_cap = Hud.label("IN A FIGHT", 13, Color(1.0, 0.86, 0.5))
	_cap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_cap.offset_top = 6
	_cap.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.03))
	_cap.add_theme_constant_override("outline_size", 6)
	add_child(_cap)
	_hint = Hud.label("TAP TO ENLARGE", 16, Color(0.92, 0.88, 0.8))
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -22
	_hint.offset_bottom = -6
	_hint.add_theme_color_override("font_outline_color", Color(0.02, 0.01, 0.03))
	_hint.add_theme_constant_override("outline_size", 5)
	add_child(_hint)
	# (fix 6, big only) the aura off and on again: the hero with it and without it, in the same fight
	_toggle = Hud.button("AURA: ON", 16, Color(0.16, 0.12, 0.22, 0.95), Color(1.0, 0.86, 0.5))
	_toggle.custom_minimum_size = Vector2(150, 44)
	_toggle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toggle.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toggle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toggle.offset_bottom = -34
	_toggle.visible = false
	_toggle.pressed.connect(func() -> void: set_aura_on(not _aura_on))
	add_child(_toggle)
	_build()
	set_process(false)


func _ready() -> void:
	_pic.texture = _vp.get_texture()


## Its size on screen (square, `side` px), at `at` in its parent (or its top right).
func place(parent_size: Vector2, side: float, at := Vector2(-1.0, -1.0)) -> void:
	size = Vector2(side, side)
	position = at if at.x >= 0.0 else Vector2(parent_size.x - side - 6.0, 6.0)
	var px := int(clampf(side * RENDER, 96.0, 720.0 if big else 512.0))
	_vp.size = Vector2i(px, px)
	_hint.text = "TAP TO CLOSE" if big else ("TAP TO ENLARGE" if side >= 150.0 else "ENLARGE")   # (the Fold's small window: the words fit)
	_hint.visible = big or side >= 110.0
	_cap.text = "IN A FIGHT, AS BIG AS IN A RUN" if big else "IN A FIGHT"
	_toggle.visible = big and not _aura.is_empty()
	if not big and not _aura_on:
		set_aura_on(true)


## (fix 6) The aura on or off (big only): its things, its floor parts, its trail and its moments.
func set_aura_on(on: bool) -> void:
	_aura_on = on
	_toggle.text = "AURA: ON" if on else "AURA: OFF"
	if _mover == null:
		return
	for c in _mover.get_children():
		if c.has_meta("aura_part"):
			(c as Node3D).visible = on


func set_on(on: bool) -> void:
	_on = on
	visible = on
	if on and _foes.is_empty():
		_build_foes()
	set_process(on)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _build() -> void:
	_cam = Camera3D.new()
	_cam.fov = Game.CAMERA_FOV
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.74, 0.62, 0.52)   # (fix 6: warm, as a run's torchlit crypt; it was a cold grey-lilac)
	env.ambient_light_energy = 0.85
	_cam.environment = env
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	moon.light_energy = 0.7
	moon.light_color = Color(0.95, 0.9, 0.95)
	_root.add_child(moon)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50.0, 0.0, 0.0)   # (the hero's own key light in a run, from the camera's side)
	key.light_energy = 0.7
	key.light_color = Color(1.0, 0.88, 0.72)
	_root.add_child(key)
	# the crypt's flagstones (Floors 1, the Bone Crypt), as under a fight
	var look: Dictionary = Floors.THEMES[0]
	var fm := Room._floor_material(look) as ShaderMaterial
	if fm:
		fm.set_shader_parameter("blood", 0.0)
		fm.set_shader_parameter("half_size", Vector2(30, 30))
	U.floor_quad(_root, Vector2(30, 30), fm if fm else U.mat(look.floor, 0.9), Vector3.ZERO)
	# (Dec 14 fix 6: a room, not a bare floor) the crypt's wall along the top of the picture,
	# its trim, a pillar at one side and a torch's warm light on the stones
	var wall := U.mat(look.wall, 0.85)
	U.box(_root, Vector3(16.0, 1.7, 0.6), wall, CENTRE + Vector3(0.0, 0.85, -2.35))   # (16 m: big, the run's distance shows more of it)
	U.box(_root, Vector3(16.0, 0.16, 0.72), U.mat(look.trim, 0.7), CENTRE + Vector3(0.0, 1.74, -2.35))
	U.cylinder(_root, 0.32, 1.6, wall, CENTRE + Vector3(-2.4, 0.0, -1.2))
	U.box(_root, Vector3(0.8, 0.14, 0.8), U.mat(look.trim, 0.7), CENTRE + Vector3(-2.4, 1.6, -1.2))
	var torch := OmniLight3D.new()
	torch.light_color = look.torch
	torch.light_energy = 1.5
	torch.omni_range = 6.0
	torch.position = CENTRE + Vector3(1.6, 1.4, -1.8)
	_root.add_child(torch)
	var torch2 := OmniLight3D.new()   # (fix 6: a second torch on the other side, the stones warm all over)
	torch2.light_color = look.torch
	torch2.light_energy = 1.1
	torch2.omni_range = 6.0
	torch2.position = CENTRE + Vector3(-2.2, 1.6, 0.6)
	_root.add_child(torch2)
	_mover = Node3D.new()
	_root.add_child(_mover)


## The skeletons of the Bone Crypt, as a run's first floor has them (Enemies: skeleton_minion).
func _build_foes() -> void:
	for f in FOES:
		var v := CharacterVisual.new()
		v.outline_me = true
		v.foe = true
		_root.add_child(v)
		var look := Enemy.bones(Art.SKELETON_MINION, 1.55, Color(0.4, 1.0, 0.5))
		look.parts = "imp"
		look.shape = {"scale": {"head": 1.2, "upperarm.l": 1.2, "upperarm.r": 1.2, "upperleg.l": 0.75, "upperleg.r": 0.75},
			"turn": {"spine": Vector3(16, 0, 0), "head": Vector3(-12, 0, 0)}}
		look.weapon = "Skeleton_Blade"
		look.attack_anim = "1H_Melee_Attack_Chop"
		# (the Bone Crypt's own body, the Chained Dead, as FoeSculpt.floor_body gives it on floor 1)
		var own := str(FoeSculpt.FLOOR_BODY.get(str(Floors.THEMES[0].get("props", "")), ""))
		look.sculpt = own if own != "" and FoeSculpt.has(own) else "skeleton_minion"
		v.build(look)
		v.position = CENTRE + (f[0] as Vector3)
		_foes.append(v)
	_foes_face()


## Dresses the hero (`def`, as HeroStyle.dressed gives it) as they would start a run.
func show_hero(def: Dictionary) -> void:
	var key := str(def.get("id", "")) + str(def.get("style", {})) + str(def.get("aura", {}).get("name", ""))
	if key == _shown and _visual != null:
		return
	_shown = key
	for c in _mover.get_children():
		_mover.remove_child(c)
		c.queue_free()
	_fx = null
	_visual = CharacterVisual.new()
	_visual.outline_me = true
	_visual.team_line = true
	_visual.hero_flash = true
	_mover.add_child(_visual)
	_visual.build(Hero._run_look(def))
	_visual.set_moving(true)
	# the glow's ring at the feet (fainter with an aura on, as in a run: Hero._build_feet_marker)
	var disc := U.cylinder(_mover, 0.6, 0.01, U.unlit(Color(0, 0, 0, 0.4)), Vector3(0, 0.02, 0))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fr := HeroStyle.feet_ring(def)   # (fix 3: the aura's colour when no Glow is worn)
	var ring := LookFx.ring(fr[0], fr[1], str(def.get("ring_fx", "flow")), Hero.GLOW_RING_R, 0.48, 0.5 if def.has("aura") else 1.0, int(def.get("ring_tier", 0)))
	ring.position = Vector3(0, 0.04, 0)
	_mover.add_child(ring)
	var aura: Dictionary = def.get("aura", {})
	_aura = aura
	_mage = str(def.get("id", "")) == "mage"
	if not aura.is_empty():
		var motif := Fx.aura_motif(aura, 1.4, true, true)   # (as Hero._build_motif)
		motif.set_meta("aura_part", true)
		_mover.add_child(motif)
		_fx = LookFx.aura_fx(aura)
		_fx.set_meta("aura_part", true)
		_mover.add_child(_fx)
	_aura_on = true   # (another aura tried on: shown on)
	_toggle.text = "AURA: ON"
	_toggle.visible = big and not aura.is_empty()
	_place_hero()


func _process(delta: float) -> void:
	if not _on or _mover == null:
		return
	var was := fmod(_t, LOOP)
	_t += delta
	var now := fmod(_t, LOOP)
	if now < was:
		_beat = 0
	while _beat < BEATS.size() and now >= float(BEATS[_beat][0]):
		_play_beat(str(BEATS[_beat][1]))
		_beat += 1
	if was < REVIVE and now >= REVIVE:
		for v in _foes:
			v.revive()
		_foes_face()
	if now >= DASH[0] and now < DASH[1]:
		_dash_prints(delta)
	_dist = move_toward(_dist, _run_dist if big else DIST, delta * 12.0)
	_place_hero()
	_foes_face()


## Where the hero is at `lt` s into the loop, and whether they are running.
func _spot(lt: float) -> Array:
	for i in PATH.size() - 1:
		var a: Array = PATH[i]
		var b: Array = PATH[i + 1]
		if lt <= float(b[0]):
			var k := inverse_lerp(float(a[0]), float(b[0]), lt)
			return [(a[1] as Vector3).lerp(b[1], k), (b[1] as Vector3) != (a[1] as Vector3)]
	return [PATH[0][1], false]


func _place_hero() -> void:
	var lt := fmod(_t, LOOP)
	var s := _spot(lt)
	var at: Vector3 = CENTRE + (s[0] as Vector3)
	var way := at - _mover.position
	way.y = 0.0
	if s[1] and way.length() > 0.001:
		_face = atan2(way.x, way.z)
	elif not s[1]:
		# standing: facing the nearest skeleton still up
		var best := INF
		for v in _foes:
			if v._dead:
				continue
			var d := v.position - at
			if d.length() < best:
				best = d.length()
				_face = atan2(d.x, d.z)
	_mover.position = at
	_mover.rotation.y = lerp_angle(_mover.rotation.y, _face, 0.35)
	if _visual:
		_visual.set_moving(bool(s[1]))
	if _fx != null:
		_fx.rotation.y = -_mover.rotation.y
	var p := deg_to_rad(Game.CAMERA_PITCH)
	var look := CENTRE.lerp(_mover.position, FOLLOW) + Vector3(0, LOOK_Y, 0)
	var eye := look + Vector3(0, sin(p), cos(p)) * _dist
	_cam.transform = Transform3D(Basis.looking_at(look - eye), eye)


func _foes_face() -> void:
	for v in _foes:
		if v._dead:
			continue
		var d := (_mover.position if _mover else CENTRE) - v.position
		v.rotation.y = atan2(d.x, d.z)


## The run's own aura moments (Hero.dash, Hero.special, Hero.aura_kill), drawn in this window's
## world: LookFx and Fx put what they make in Game.world, lent to them for the call.
func _play_beat(what: String) -> void:
	var at := _mover.position
	var worn := _aura_on and not _aura.is_empty()   # (fix 6: with the aura off, none of its moments)
	var top := worn and LookFx.grade(_aura) >= 4
	var keep := Game.world
	Game.world = _root
	if worn and what in ["dash", "special"]:
		AuraThings.react_in(_mover, what)   # (re-score 2 fix 2, as Hero; a kill's below, at the foe)
	if worn and what == "dash":
		PrizePiece.react_in(_mover, "dash")   # (re-score 2 fix 4, as Hero)
	match what:
		"dash":
			_print_t = 0.0
			if worn and str(_aura.get("piece", "")) == "storm":
				Fx.zap(at + Vector3(0.0, 2.8, -0.7), at + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.3, 0.3)), Color(1.0, 1.0, 0.85), Color(1.0, 0.78, 0.15, 0.9))
			_shake(false)
		"swing":
			if _visual:
				_visual.attack(_mage)
			_foe_hit(0)
		"kill":
			var fell := Vector3.INF
			for i in FOES.size():
				if absf(float(FOES[i][1]) - fmod(_t, LOOP)) < 0.12 and not _foes.is_empty() and not _foes[i]._dead:
					_foes[i].die()
					fell = _foes[i].position
			var struck := worn and AuraThings.react_in(_mover, "kill", fell)   # (re-score 5: at the foe that fell)
			if top and _t - _burst_t > 1.4:
				_burst_t = _t
				if not _shake(true) and not PrizePiece.react_in(_mover, "kill", at, fell) and not struck:
					LookFx.throw_prints(_aura, at, 5)
		"special":
			if _visual:
				_visual.attack(_mage)
			_foe_hit(1)
			_foe_hit(2)
			Fx.shockwave(at + Vector3(0, 0.05, 0), _aura.get("ink", Color(1.0, 0.85, 0.5)) if worn else Color(1.0, 0.85, 0.5), 2.2, 0.5)
			if top:
				_burst_t = _t
				if not _shake(true) and not PrizePiece.react_in(_mover, "special", at):
					LookFx.throw_prints(_aura, at, 8, true)
			if worn and _aura.get("blast", false):
				LookFx.horn_blast(at, _aura.get("ink", Color(1.0, 0.7, 0.3)))
	Game.world = keep


## Along the dash: the top auras' prints, or an aura's own marks (Venom, Wildfire, Arcane Frost).
func _dash_prints(delta: float) -> void:
	_print_t -= delta
	if _print_t > 0.0 or _aura.is_empty() or not _aura_on:
		return
	var keep := Game.world
	Game.world = _root
	if LookFx.grade(_aura) >= 4:
		_print_t = 0.07
		if not _shake(false):
			LookFx.trail_print(_aura, _mover.position, _mover.rotation.y)
	elif _aura.has("print"):
		_print_t = 0.08
		LookFx.dash_mark(str(_aura.print), _aura.get("ink", Color.WHITE), _mover.position)
	else:
		_print_t = 1.0
	Game.world = keep


func _foe_hit(i: int) -> void:
	if i < _foes.size() and not _foes[i]._dead:
		_foes[i].hit()


## The Snow Globe is shaken where the others leave prints (Hero._aura_shake).
func _shake(hard: bool) -> bool:
	if _fx == null:
		return false
	var g := _fx.get_node_or_null("SnowGlobe") as LookFx.SnowGlobe
	if g == null:
		return false
	g.shake(hard)
	return true
