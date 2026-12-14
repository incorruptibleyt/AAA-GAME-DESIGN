class_name BattleView
extends Control
## Dec 13 aura review fix 6 (8 critics: "the Style screen sells things the run never shows";
## "add a top-down 'in a run' preview so players judge what they will actually see"): on the
## Style screen's aura tab, a small window shows the hero as a fight sees them: from high up at
## the fight camera's own angle, on the crypt's flagstones, running a little circle, with the
## aura built exactly as in a run (its things sized for the fight camera, its floor emblem, its
## trail, and the glow's ring at the feet). Drawn only while the aura tab is open.

const RENDER := 2.0       # drawn at twice its size and shrunk: sharp on a phone
const CIRCLE := 0.55      # the circle the hero runs, m
const TURN := 1.5         # how fast round it, radians a second
## The camera follows the hero as the fight camera does, this far off, aimed at the chest: about
## four metres of floor across, the hero and their aura's floor emblem whole, as in a fight.
const DIST := 6.6
const LOOK_Y := 0.85
## Where the circle is, away from the floor's own centre piece (a ring of chain set in the
## flagstones, which read as an aura's emblem under the hero).
const CENTRE := Vector3(6.0, 0.0, 4.5)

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


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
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
	_build()
	set_process(false)


func _ready() -> void:
	_pic.texture = _vp.get_texture()


## Its size on screen (square, `side` px), at the top right of its parent.
func place(parent_size: Vector2, side: float) -> void:
	size = Vector2(side, side)
	position = Vector2(parent_size.x - side - 6.0, 6.0)
	var px := int(clampf(side * RENDER, 96.0, 512.0))
	_vp.size = Vector2i(px, px)


func set_on(on: bool) -> void:
	_on = on
	visible = on
	set_process(on)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _build() -> void:
	_cam = Camera3D.new()
	_cam.fov = Game.CAMERA_FOV
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.56, 0.66)
	env.ambient_light_energy = 0.8
	_cam.environment = env
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	moon.light_energy = 0.9
	moon.light_color = Color(0.9, 0.9, 1.0)
	_root.add_child(moon)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50.0, 0.0, 0.0)   # (the hero's own key light in a run, from the camera's side)
	key.light_energy = 0.62
	key.light_color = Color(1.0, 0.94, 0.84)
	_root.add_child(key)
	# the crypt's flagstones (Floors 1, the Bone Crypt), as under a fight
	var look: Dictionary = Floors.THEMES[0]
	var fm := Room._floor_material(look) as ShaderMaterial
	if fm:
		fm.set_shader_parameter("blood", 0.0)
		fm.set_shader_parameter("half_size", Vector2(30, 30))
	U.floor_quad(_root, Vector2(30, 30), fm if fm else U.mat(look.floor, 0.9), Vector3.ZERO)
	_mover = Node3D.new()
	_root.add_child(_mover)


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
	if not aura.is_empty():
		_mover.add_child(Fx.aura_motif(aura, 1.4, true, true))   # (as Hero._build_motif)
		_fx = LookFx.aura_fx(aura)
		_mover.add_child(_fx)
	_place_hero()


func _process(delta: float) -> void:
	if not _on or _mover == null:
		return
	_t += delta
	_place_hero()


func _place_hero() -> void:
	var a := _t * TURN
	_mover.position = CENTRE + Vector3(cos(a) * CIRCLE, 0.0, sin(a) * CIRCLE)
	var dir := Vector3(-sin(a), 0.0, cos(a))
	_mover.rotation.y = atan2(dir.x, dir.z)
	if _fx != null:
		_fx.rotation.y = -_mover.rotation.y
	var p := deg_to_rad(Game.CAMERA_PITCH)
	var at := _mover.position + Vector3(0, LOOK_Y, 0)
	var eye := at + Vector3(0, sin(p), cos(p)) * DIST
	_cam.transform = Transform3D(Basis.looking_at(at - eye), eye)
