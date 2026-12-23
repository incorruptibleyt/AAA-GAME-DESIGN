class_name FloorShade
extends RefCounted
## Version 681 (review of 662, fix 5, part one): a room's real shadows on Medium and Low.
##
## Only High draws the moon's shadows (one shadow map every frame is too dear for older
## phones). Low stood in with a dark stamp under each prop, a box or a disc turned to the
## light, and the critics found them on the Sandfall Tomb floor as hard black diamonds,
## floating beside the coffins like holes; Medium had no prop shadows at all. Now, when a
## room is built (or the moon's shadows are switched off), the room is drawn once from
## straight above in a little world of its own: a copy of every piece that stands still and
## throws a shadow, the moon at the same angle, and a white floor that shows only where the
## moon's light falls. That picture is laid on the floor as a see-through dark, twice: once
## softened a little (the shadow High draws) and once spread wide and faint (the soft dark
## that gathers round the foot of every pillar, coffin and wall). The same shadows High draws,
## for the cost of one small picture per room.

## How finely the floor's shadows are drawn: picture pixels a metre.
const PX_PER_M := 20.0
## The shadow's colour and its darkness where the moon's light is fully blocked.
const DARK := Color(0.02, 0.015, 0.05, 0.55)
## How dark the wide soft shade round each piece's foot is, at most.
const WIDE := 0.32
## The plane the shadows are drawn on (and caught on, so they line up): Room.BLOB_Y.
const AT_Y := 0.12
## The shadow map used for the one picture (freed again after: Low never keeps one).
const BAKE_MAP := 1024

const CATCH := """
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
void fragment() { ALBEDO = vec3(1.0); }
void light() { DIFFUSE_LIGHT += vec3(ATTENUATION); }
"""

const LAY := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;
uniform sampler2D shade : filter_linear, repeat_disable;
uniform sampler2D wide : filter_linear, repeat_disable;
uniform vec4 dark : source_color;
uniform float wide_a;
// v705 (ActorShade): the bodies seen along the moon's light, where it falls on this floor
uniform sampler2D actors : filter_linear, repeat_disable;
uniform mat4 to_uv;
uniform vec2 actor_px = vec2(0.004);
uniform float actor_a = 0.0;
// v706: the hero's own pool of light (Hero.POOL_DIM): the floor darkens from a stride out
uniform vec3 hero_at;
uniform float pool_a = 0.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float s = (1.0 - texture(shade, UV).r) * dark.a;
	float w = (1.0 - texture(wide, UV).r) * wide_a;
	float a = max(s, w);
	if (actor_a > 0.0) {
		vec2 u = (to_uv * vec4(wp, 1.0)).xy;
		float c = texture(actors, u).a * 0.4;
		c += (texture(actors, u + actor_px).a + texture(actors, u - actor_px).a
				+ texture(actors, u + vec2(actor_px.x, -actor_px.y)).a + texture(actors, u + vec2(-actor_px.x, actor_px.y)).a) * 0.15;
		a = max(a, c * actor_a);
	}
	if (pool_a > 0.0) {
		float r = length(wp.xz - hero_at.xz);
		float k = smoothstep(1.0, 3.4, r) * (1.0 - smoothstep(5.6, 7.4, r));
		a = 1.0 - (1.0 - a) * (1.0 - k * pool_a);
	}
	ALBEDO = dark.rgb;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

static var _catch_shader: Shader
static var _lay_shader: Shader


## True when the moon draws no shadows of its own (Medium and Low).
static func wanted() -> bool:
	return Game._moon != null and is_instance_valid(Game._moon) and not Game._moon.shadow_enabled


## Version 706: the hero's pool of light (Hero.POOL_DIM), laid into `room`'s shadow layer
## (`a`: how much darker the floor gets round `at`; 0 for none). False when the room shows no
## shadow layer (High, where the hero draws her own).
static func hero_pool(room: Node3D, at: Vector3, a: float) -> bool:
	if room == null or not is_instance_valid(room):
		return false
	var lay := room.get_node_or_null("FloorShade") as MeshInstance3D
	if lay == null or not lay.visible:
		return false
	var m := lay.material_override as ShaderMaterial
	if m == null:
		return false
	m.set_shader_parameter("hero_at", at)
	m.set_shader_parameter("pool_a", a)
	return true


## Shows `room`'s baked shadows when wanted, baking them the first time.
static func apply(room: Node3D) -> void:
	var on := wanted()
	var lay := room.get_node_or_null("FloorShade") as Node3D
	if lay:
		lay.visible = on
	elif on and not room.has_meta("shade_baking"):
		_bake(room)


static func _bake(room: Node3D) -> void:
	if not room.is_inside_tree():
		return   # (asking a room that is on its way out for its tree is an error of its own)
	room.set_meta("shade_baking", true)
	var tree := room.get_tree()
	await tree.process_frame   # (the pieces laid just after the room is built, too)
	await tree.process_frame
	if not is_instance_valid(room) or not room.is_inside_tree():
		return
	var hw := Room.HALF_W
	var hl := Room.HALF_L
	var vp := SubViewport.new()
	vp.name = "FloorShadeBake"
	vp.own_world_3d = true
	vp.size = Vector2i(roundi(2.0 * hw * PX_PER_M), roundi(2.0 * hl * PX_PER_M))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = 2.0 * hl
	cam.near = 0.5
	cam.far = 14.0
	cam.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(0, 12.0, 0))
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.basis = Game._moon.global_basis if Game._moon and is_instance_valid(Game._moon) else Basis.from_euler(Vector3(deg_to_rad(-55), deg_to_rad(-35), 0))
	sun.light_color = Color.WHITE
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_blur = 2.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 20.0
	sun.directional_shadow_fade_start = 1.0   # (the floor is 12 m off: no fading out)
	vp.add_child(sun)
	if _catch_shader == null:
		_catch_shader = Shader.new()
		_catch_shader.code = CATCH
		_lay_shader = Shader.new()
		_lay_shader.code = LAY
	var cm := ShaderMaterial.new()
	cm.shader = _catch_shader
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(2.0 * hw, 2.0 * hl)
	var catcher := MeshInstance3D.new()
	catcher.mesh = floor_mesh
	catcher.material_override = cm
	catcher.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	catcher.position = Vector3(0, AT_Y, 0)
	vp.add_child(catcher)
	var copies := _copy_casters(room, vp, room.global_transform.affine_inverse())
	# (a small shadow map for this one picture; set back after, which frees it, so Low and
	# Medium never keep High's 2048 map in the phone's graphics memory)
	RenderingServer.directional_shadow_atlas_set_size(BAKE_MAP, true)
	room.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_restore_map()
	if not is_instance_valid(room) or not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	room.remove_child(vp)
	vp.queue_free()
	if img == null or img.is_empty():
		return
	img.convert(Image.FORMAT_L8)
	var full := img.get_size()
	# (softened like High's filtered shadow edge: averaged down to a quarter, 20 cm a pixel,
	# and back up smoothly)
	img.shrink_x2()
	img.shrink_x2()
	var wide := img.duplicate() as Image
	img.resize(full.x, full.y, Image.INTERPOLATE_CUBIC)
	# (and spread wide: averaged down to 80 cm a pixel, back up to half size smoothly; the
	# shader's filtering smooths the rest)
	wide.shrink_x2()
	wide.shrink_x2()
	wide.resize(maxi(1, full.x / 2), maxi(1, full.y / 2), Image.INTERPOLATE_CUBIC)
	var lm := ShaderMaterial.new()
	lm.shader = _lay_shader
	lm.render_priority = -1   # (under the actors' own round shadows and the floor's effects)
	lm.set_shader_parameter("shade", ImageTexture.create_from_image(img))
	lm.set_shader_parameter("wide", ImageTexture.create_from_image(wide))
	lm.set_shader_parameter("dark", DARK)
	lm.set_shader_parameter("wide_a", WIDE)
	var lay := MeshInstance3D.new()
	lay.name = "FloorShade"
	lay.mesh = floor_mesh
	lay.material_override = lm
	lay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lay.position = Vector3(0, AT_Y, 0)
	room.add_child(lay)
	lay.visible = wanted()
	room.remove_meta("shade_baking")
	print("[floorshade] %d pieces, %dx%d" % [copies, full.x, full.y])


static func _restore_map() -> void:
	RenderingServer.directional_shadow_atlas_set_size(
			int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size")),
			bool(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/16_bits")))


## True for what must not be baked into the floor: anything that moves or comes and goes
## (skeletons, rolling bookcases, loose plates, the tide, a hall's spikes, the title's waiting
## skeletons, a piece's moving part marked "moves"). Of the pieces that run every frame, only
## the dangers that stand still are baked (the Foundry's coils, the Grotto's caps, the Mine's
## vents, the Tomb's pits, the ice and the fire seams).
static func _skip(n: Node) -> bool:
	if n is Actor or n is SubViewport or n is RoomBatch or str(n.name) == "FloorShade" or str(n.name) == "Warmup":
		return true
	if n.has_meta("moves"):
		return true
	if n.get_script() == null or not (n.is_processing() or n.is_physics_processing()):
		return false
	return not (n is ElectroMagnet or n is BounceCap or n is MineGas or n is Quicksand
			or n is IcePatch or n is FireSeam)


## Puts a shadow-only copy of every still piece under `n` that throws a shadow into `into`.
static func _copy_casters(n: Node, into: Node, to_room: Transform3D) -> int:
	var count := 0
	for c in n.get_children():
		if not (c is Node3D) or not (c as Node3D).visible or _skip(c):
			continue
		if c is GeometryInstance3D and (c as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			var g: GeometryInstance3D = null
			if c is MeshInstance3D and (c as MeshInstance3D).mesh:
				var src := c as MeshInstance3D
				var m := MeshInstance3D.new()
				m.mesh = src.mesh
				for i in src.get_surface_override_material_count():
					m.set_surface_override_material(i, src.get_surface_override_material(i))
				g = m
			elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh:
				var mm := MultiMeshInstance3D.new()
				mm.multimesh = (c as MultiMeshInstance3D).multimesh
				g = mm
			if g:
				g.material_override = (c as GeometryInstance3D).material_override
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				g.transform = to_room * (c as Node3D).global_transform
				into.add_child(g)
				count += 1
		count += _copy_casters(c, into, to_room)
	return count
