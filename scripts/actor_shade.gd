class_name ActorShade
extends Node
## Version 705 (12-critic review of 686, fix 6: "moving bodies still get only round blobs, so
## the hero and skeletons look like they float next to props that have real shadows ... give
## the hero, skeletons and bosses a soft shadow in their own body shape on Low (one small,
## low-detail shadow pass for actors only)").
##
## High draws the moon's shadows; Medium and Low draw the room's still pieces' shadows once
## (FloorShade) and gave every body a round dark spot. Now on Medium and Low one little camera
## looks along the moon's light and sees nothing but the bodies (their meshes carry LAYER):
## a picture of where the moon's light is blocked by a body, which is just where its shadow
## falls on the floor. FloorShade's own floor plane reads it (softened) and darkens the floor
## there, so each body throws its own shadow, arms, weapon, hat and all, moving as it moves.
## The bodies are not shaded or lit in that picture and no shadow map is kept: one small
## draw of the bodies a frame. (Hard-pass fix 1b: Medium only now, at most 30 times a second.)

## The light layer a body's meshes carry so the little camera sees them (and nothing else).
const LAYER := 1 << 18
## How finely the bodies' shadows are drawn: picture pixels a metre across the light.
const PX_PER_M := 16.0
## How dark a body's shadow is where the light is fully blocked (FloorShade.DARK is 0.55).
const DARK_A := 0.52

static var me: ActorShade

var _vp: SubViewport
var _cam: Camera3D
var _t := 0.0
var _on := false
var _room: Node3D
var _lay: MeshInstance3D


## Made once, by Game, the first time the graphics are set.
static func ensure(parent: Node) -> void:
	if me != null and is_instance_valid(me):
		return
	me = ActorShade.new()
	me.name = "ActorShade"
	parent.add_child(me)


## True on Medium, while the moon draws no shadows itself.
## Hard-pass fix 1b (50 critics on build 798; the Nokia G310, the one outside phone in the
## reports, runs the fights at 16-19 FPS on "Low · 30 FPS"): the second picture of every body
## cost 65-125 draws a frame, an eighth of all the game drew. Low is for the phones that can't
## keep up, so on both Lows the bodies go back to their soft round spots (the room's still
## pieces keep their shadows).
static func wanted() -> bool:
	return Game.graphics_level == 2 and FloorShade.wanted()


## True while the bodies throw their own shadows (their round spots are hidden).
static func active() -> bool:
	return me != null and is_instance_valid(me) and me._on


## (fix 1b) The bodies' picture is drawn at most this many times a second: every frame at
## 30 FPS, every other one at 60 (a shadow a frame behind its body at 60 FPS can't be seen).
const DRAWS_PER_S := 30.0
var _since := 0.0

func _process(delta: float) -> void:
	if _vp != null:
		_since += delta / maxf(Engine.time_scale, 0.001)
		if _since >= 1.0 / DRAWS_PER_S - 0.004:
			_since = 0.0
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var room := Room.current as Node3D
	var lay: MeshInstance3D = null
	if room != null and is_instance_valid(room) and room.is_inside_tree():
		lay = room.get_node_or_null("FloorShade") as MeshInstance3D
	var on := wanted() and lay != null and lay.visible
	if on != _on or (on and (room != _room or lay != _lay)):
		_switch(on, room, lay)
	if _on:
		for a: Actor in Actor.all:
			if is_instance_valid(a):
				if a.visual != null:
					tag(a.visual)
				if a._blob != null and is_instance_valid(a._blob):
					a._blob.visible = false


## Marks the meshes of a body so the little camera sees them: only meshes the game camera
## draws (layer 1; a weapon hidden by another sits on no layer), and not the flat ones lying
## on the floor (the hero's ring and disc, aura marks), nor glow cards and particles.
static func tag(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.layers & LAYER or not (mi.layers & 1) or mi.mesh == null:
			continue
		if mi.mesh is QuadMesh or mi.mesh is PlaneMesh or mi.is_in_group("blob"):
			continue
		var box := mi.mesh.get_aabb()
		var tall := (mi.global_basis * Vector3(0, box.size.y, 0)).length()
		var wide := maxf(box.size.x, box.size.z) * mi.global_basis.get_scale().x
		if tall < 0.08 and wide > tall * 4.0:
			continue
		mi.layers |= LAYER


func _switch(on: bool, room: Node3D, lay: MeshInstance3D) -> void:
	if _lay != null and is_instance_valid(_lay) and _lay != lay:
		(_lay.material_override as ShaderMaterial).set_shader_parameter("actor_a", 0.0)
	_on = on
	_room = room
	_lay = lay
	if not on:
		if _vp != null:
			_vp.queue_free()
			_vp = null
			_cam = null
		for a: Actor in Actor.all:
			if is_instance_valid(a) and a._blob != null and is_instance_valid(a._blob):
				a._blob.visible = Game.graphics_level < 3
		return
	if _vp == null:
		_vp = SubViewport.new()
		_vp.name = "ActorShadeView"
		_vp.transparent_bg = true
		_vp.msaa_3d = Viewport.MSAA_DISABLED
		_vp.positional_shadow_atlas_size = 0
		_vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE   # (fix 1b: then by _process)
		_cam = Camera3D.new()
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.keep_aspect = Camera3D.KEEP_HEIGHT
		_cam.cull_mask = LAYER
		_cam.near = 0.1
		_cam.far = 80.0
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.glow_enabled = false
		env.fog_enabled = false
		_cam.environment = env
		_vp.add_child(_cam)
		add_child(_vp)
	# Frame the room's floor as the moon sees it: the camera looks along the moon's light.
	var basis := Game._moon.global_basis.orthonormalized() if Game._moon and is_instance_valid(Game._moon) \
			else Basis.from_euler(Vector3(deg_to_rad(-55), deg_to_rad(-35), 0))
	var inv := basis.inverse()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var mid := Vector3.ZERO
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var w := room.global_transform * Vector3(sx * (Room.HALF_W + 1.0), FloorShade.AT_Y, sz * (Room.HALF_L + 1.0))
			mid += w * 0.25
			var q := inv * w
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var size := hi - lo
	var c2 := (lo + hi) * 0.5
	var depth := (inv * mid).z
	# (well back along the light from the floor's middle, so every body is in front of it)
	_cam.global_transform = Transform3D(basis, basis * Vector3(c2.x, c2.y, depth + 40.0))
	_cam.size = size.y
	_vp.size = Vector2i(maxi(16, roundi(size.x * PX_PER_M)), maxi(16, roundi(size.y * PX_PER_M)))
	# A floor point's place in the picture: across and up the light, over the picture's size.
	var to_cam := _cam.global_transform.affine_inverse()
	var to_uv := Transform3D(Basis(Vector3(1.0 / size.x, 0, 0), Vector3(0, -1.0 / size.y, 0), Vector3(0, 0, 1)), Vector3(0.5, 0.5, 0)) * to_cam
	var m := lay.material_override as ShaderMaterial
	m.set_shader_parameter("actors", _vp.get_texture())
	m.set_shader_parameter("to_uv", to_uv)
	m.set_shader_parameter("actor_px", Vector2(1.1 / _vp.size.x, 1.1 / _vp.size.y))
	m.set_shader_parameter("actor_a", DARK_A)
	print("[actorshade] on %dx%d" % [_vp.size.x, _vp.size.y])
