class_name HuntStage
extends Control
## Version 626 (12-critic review of 609, fix 4: "the Queen Hunt shows her as a small medal;
## stage it like the Blood Moon page: the Queen big and full-body, with a crown that grows per
## tier"): the Hunt's foe herself (the Blood Moon Queen; in Frostfall, Krampus), the sculpted
## boss of the fight, standing whole on the Hunt card and idling, the moon behind the head.
## Round the moon, a crown of points that grows with the highest tier open to you: more points
## and longer each tier, gems from tier III, and at the last tier the moon goes black inside a
## ring of fire (or of ice). The ladder's crowns (TierArt) say the same in small.
## A little 3D stage of its own (as HeroStage): built the first time it is shown, drawn only
## while it is on screen. The foe is the fight's own script, built as the fight builds it, then
## kept out of the game's list of fighters (Actor.all) and still.

const RS := 2.0
const RED := Color(1.0, 0.22, 0.18)
const ICE := Color(0.55, 0.9, 1.0)
var frost := false   # Frostfall: Krampus under a winter moon
var lamp := false    # Lantern Night: the bone dragon before a gold moon
var _dragon: DragonShow
var _vp: SubViewport
var _cam: Camera3D
var _pivot: Node3D
var _q: CharacterVisual
var _foe: Node3D
var _pic: TextureRect
var _back: Control
var _built := false
var _fit_n := -1
var _tier := 0
var _eclipse := false
var _lit := true
var _t := 0.0
var _flourish := 3.5
## Where the moon sits in this Control (its centre and radius), from the fitted camera.
var _moon_at := Vector2.ZERO
var _moon_r := 0.0
var _stage := Vector2.ZERO
## Version 656 (review of 633, fix 5): on the event screen's launch she walks out of the
## screen's own moon, so this stage draws none of its own.
var bare := false


func _init(sz: Vector2, is_frost := false, is_lamp := false) -> void:
	frost = is_frost
	lamp = is_lamp
	_stage = sz
	custom_minimum_size = sz
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = Control.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_moon)
	Hud.full(_back)
	add_child(_back)
	_pic = TextureRect.new()
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	Hud.full(_pic)
	add_child(_pic)
	set_process(false)


func set_tier(t: int, eclipse: bool, lit: bool) -> void:
	_tier = t
	_eclipse = eclipse
	_lit = lit
	_back.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_show(is_visible_in_tree())


func _show(on: bool) -> void:
	if on and not _built:
		_build()
	if _vp:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	set_process(on)


func _build() -> void:
	_built = true
	_vp = SubViewport.new()
	var k := RS if Game._high_graphics else 1.5
	_vp.size = Vector2i(maxi(2, int(_stage.x * k)), maxi(2, int(_stage.y * k)))
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.55, 0.62)
	env.ambient_light_energy = 0.65
	_cam.environment = env
	_cam.position = Vector3(0, 2.2, 14.0)
	_vp.add_child(_cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-30), deg_to_rad(-28), 0)
	key.light_energy = 1.25
	key.light_color = Color(1.0, 0.9, 0.82)
	_vp.add_child(key)
	var rim := OmniLight3D.new()   # the blood moon's light on her back and shoulders
	rim.light_color = RED
	rim.light_energy = 3.0
	rim.omni_range = 6.0
	rim.position = Vector3(0, 4.2, -1.6)
	_vp.add_child(rim)
	_pivot = Node3D.new()
	_pivot.rotation.y = PI - 0.3
	_vp.add_child(_pivot)
	if lamp:
		_pivot.rotation.y = 0.0
		_dragon = DragonShow.new()
		_pivot.add_child(_dragon)
		rim.light_color = Color(1.0, 0.72, 0.36)
		_pic.texture = _vp.get_texture()
		_pic.material = HeroStage._see_through()
		_fit_n = 2
		return
	var scr: Script = load("res://scripts/enemies/%s.gd" % ("krampus" if frost else "blood_queen"))
	_foe = scr.new()
	_foe.set("team", 1)
	_pivot.add_child(_foe)
	_keep_out()
	_foe.tree_entered.connect(_keep_out)
	_foe.call("_setup")
	_foe.set_process(false)
	_foe.set_physics_process(false)
	_q = _foe.get("visual") as CharacterVisual
	var halo = _foe.get("_halo")   # (the fight's moon sits at the room's centre: this stage draws its own)
	if halo is Node3D:
		# (gone, not hidden: the foe's own _process shows it again each frame if it ever runs,
		# and its additive quad writes no alpha, so over a see-through picture it is a black
		# square behind her head; seen on the Blood Moon launch, v656)
		(halo as Node3D).queue_free()
		_foe.set("_halo", null)
	rim.light_color = ICE if frost else RED
	_pic.texture = _vp.get_texture()
	_pic.material = HeroStage._see_through()
	_fit_n = 2   # (the model's size is known a frame or two after it is built)


## Version 656: the event's launch: she walks out to the front, then raises her hand.
func walk_out() -> void:
	if _dragon:
		_dragon.roar = 1.4
	if _q == null:
		return
	for n: String in ["Walking_A", "Walking_B", "Running_A"]:
		if _q.play_named(n):
			break
	_flourish = 1.1


## Kept out of the fighters' list: nothing in a run may aim at, hit or count it.
func _keep_out() -> void:
	Actor.all.erase(_foe)


func _process(delta: float) -> void:
	_t += delta
	if _foe and _foe.is_processing():   # (built before it was in the tree, its _ready turned its own fight logic back on)
		_foe.set_process(false)
		_foe.set_physics_process(false)
	if _fit_n > 0:
		_fit_n -= 1
		if _fit_n == 0:
			_fit()
	if _dragon:
		_flourish -= delta
		if _flourish <= 0.0:
			_flourish = randf_range(5.0, 7.0)
			_dragon.roar = 1.1
	if _q and _q._anim:
		_flourish -= delta
		if _flourish <= 0.0:
			_flourish = randf_range(6.0, 8.0)
			_q.play_named("2H_Melee_Idle" if frost else "Spellcast_Raise")
	_back.queue_redraw()


## The camera takes her whole, head to hem, with room over the crown for the moon's points.
func _fit() -> void:
	var box := AABB()
	var first := true
	var body: Node = _dragon if _dragon else _q
	if body == null:
		return
	for m in body.find_children("*", "VisualInstance3D", true, false):
		var vi := m as VisualInstance3D
		if vi is Light3D or vi is MultiMeshInstance3D or not vi.is_visible_in_tree():
			continue
		var b := vi.global_transform * vi.get_aabb()
		if b.size.length() > 30.0:
			continue
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var h := box.size.y
	var top := box.end.y
	var room := h * 0.3   # over the head: the moon's crown of points
	var mid := (box.position.y + top + room) * 0.5
	var half := (h + room) * 0.5 * 1.04
	var aspect := _stage.x / maxf(1.0, _stage.y)
	half = maxf(half, box.size.x * 0.5 * 1.08 / aspect)
	var dist := half / tan(deg_to_rad(_cam.fov * 0.5))
	_cam.position = Vector3(box.get_center().x, mid, dist)
	_cam.look_at(Vector3(box.get_center().x, mid, 0))
	# the moon behind her crown, as in the fight (BloodQueen: 3.5 up, behind her head)
	var moon := Vector3(box.get_center().x, top - h * 0.02, -0.9)
	var px := _cam.unproject_position(moon) / Vector2(_vp.size) * _stage
	var edge := _cam.unproject_position(moon + Vector3(h * 0.2, 0, 0)) / Vector2(_vp.size) * _stage
	_moon_at = px
	_moon_r = absf(edge.x - px.x)


func _draw_moon() -> void:
	if _moon_r <= 0.0 or bare:
		return
	var c := _moon_at
	var r := _moon_r
	var beat := 0.5 + 0.5 * sin(_t * 2.2)
	var t := _tier
	# the crown of crystal points round the moon: more and longer each tier
	var n := 6 + 2 * t
	var reach := r * (0.34 + 0.13 * t) + (r * 0.15 if _eclipse else 0.0)
	var haze := Color(1.0, 0.6, 0.2) if lamp else (Color(0.5, 0.85, 1.0) if frost else Color(1.0, 0.15, 0.1))
	var spin := _t * 0.12
	EventArt.halo(_back, c, (r + reach) * 1.45, Color(haze, (0.5 + 0.12 * beat) if _lit else 0.16))
	var kind := "point_lamp" if lamp else ("point_frost" if frost else "point_blood")
	var tint := Color.WHITE.darkened(0.22 - 0.05 * t) if _lit else Color(0.42, 0.38, 0.44)
	for k in n:
		var a := TAU * k / n - PI / 2.0 + spin
		var ln := reach * (1.0 if k % 2 == 0 or t < 2 else 0.66)
		var tall := ln + r * 0.5   # (its foot behind the moon)
		EventArt.put(_back, kind, c + Vector2(cos(a), sin(a)) * (r + ln - tall * 0.5), tall, tint, a + PI / 2.0 + 0.0001)
	var e := {"id": "lantern" if lamp else ("frostfall" if frost else "blood_moon")}
	if _eclipse:
		EventArt.halo(_back, c, r * (1.4 + 0.05 * beat), Color(haze.lightened(0.15), 0.9))
	EventArt.draw_moon(_back, c, r, e, _eclipse, 1.0)
	if not _lit and not _eclipse:
		EventArt.put(_back, "moon", c, r * 2.12, Color(0.05, 0.03, 0.06, 0.6))
	if _eclipse:
		_back.draw_arc(c, r * 0.985, PI * 0.62, PI * 1.72, 48, Color(haze.lightened(0.35), 0.5 + 0.3 * beat), maxf(1.5, r * 0.03), true)
