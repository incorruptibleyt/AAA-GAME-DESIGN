class_name Fx
## One-shot particle effects built in code: hit sparks, bone bursts, dust and magic.

static var _quad: QuadMesh
static var _shrink: Curve
## At most this many hit-spark and bone bursts start in one frame. A mass kill (Shatter,
## chained explosions) used to start 20 at once, a 93 ms hitch on a warm phone (Nov 1
## report); the extras in that frame are skipped, which nobody can see in the crowd. Other
## effects (spawn dust, beams, explosions) always show: they tell you what's coming.
const BURSTS_PER_FRAME := 8
static var _burst_frame := -1
static var _bursts_now := 0


## `shape`: "glow" (a soft light added to what's behind it), "soft" (a soft puff painted
## over it), "dot" (a crisp round spark) or "glint" (a four-pointed star). See _shaped.
static func _burst(pos: Vector3, count: int, color: Color, size: float, speed: float, life: float, gravity: float, capped := false, shape := "glow") -> CPUParticles3D:
	var world := Game.world
	if world == null:
		return null
	if (shape == "soft" or shape == "shard") and near_hero(pos):
		# Version 672 (12-critic review of 662, fix 1: "effects and dust within about 1.5 m of
		# the hero draw faint and clear within 0.4 s"; "after a big kill a beige dust cloud
		# covers half the screen"): dust and kill splinters on or beside the hero are fainter,
		# smaller and gone sooner, so the hero is never lost under them. Sparks where a blow
		# lands keep their full strength.
		color.a *= 0.45
		size *= 0.7
		life = minf(life, 0.4)
	if capped:
		var frame := Engine.get_process_frames()
		if frame != _burst_frame:
			_burst_frame = frame
			_bursts_now = 0
		_bursts_now += 1
		if _bursts_now > BURSTS_PER_FRAME:
			return null
	_burst_material()

	var p := _take_burst(world)
	p.mesh = _shaped(shape)
	p.amount = count
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.8 * gravity, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.scale_amount_curve = _shrink
	p.color = color
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.flatness = 0.0   # (dust_ring lays its emitter flat; pooled emitters are shared)
	p.angle_min = 0.0
	p.angle_max = 360.0 if shape == "shard" else 0.0   # (v576: splinters land every way)
	p.position = pos
	p.restart()
	return p


## Version 672: whether `pos` is on or beside the hero (within NEAR_HERO on the floor).
const NEAR_HERO := 1.5

static func near_hero(pos: Vector3) -> bool:
	var hero = Game.hero
	return hero != null and is_instance_valid(hero) and Vector2(hero.global_position.x - pos.x, hero.global_position.z - pos.z).length() < NEAR_HERO


## Version 576 (review of 567, fix 4: "kill puffs are round popcorn"): a kill splinters.
## Thin bone shards fly out every way (no round dots), and one sharp four-pointed flash in the
## chain's colour, which is left out when the kill is right on the hero (a pop on the hero
## read as the hero being hurt).
static func kill_burst(pos: Vector3, color: Color, count: int, big := false, bone := Color(0.97, 0.93, 0.82)) -> void:
	_burst(pos + Vector3.UP * 0.6, count, bone.lerp(Color(0.97, 0.93, 0.82), 0.2), 0.5 if big else 0.4, 7.0, 0.55, 1.6, true, "shard")
	var hero = Game.hero
	if hero and is_instance_valid(hero) and Vector2(hero.global_position.x - pos.x, hero.global_position.z - pos.z).length() < 1.3:
		return
	_burst(pos + Vector3.UP * 0.9, 1, Color(color, 0.95), 2.6 if big else 1.9, 0.0, 0.16, 0.0, true, "glint")


static var _shard: ImageTexture

## A thin splinter: a long narrow diamond, sharp at both ends.
static func shard_tex() -> ImageTexture:
	if _shard:
		return _shard
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0) / (n / 2.0)
			var w := 0.2 * (1.0 - absf(p.y))
			var a := clampf((w - absf(p.x)) / 0.06, 0.0, 1.0) * clampf((1.0 - absf(p.y)) / 0.1, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_shard = ImageTexture.create_from_image(img)
	return _shard


## Version 436 (re-review of v428, fix 7): a ring of dust thrown out flat along the ground
## from `pos` to about `radius` metres, the visible front of a slam's shockwave.
static func dust_ring(pos: Vector3, color: Color, radius: float, count := 40, life := 0.45) -> void:
	var puff := 1.3
	var hero = Game.hero
	if hero != null and is_instance_valid(hero) and not near_hero(pos) \
			and Vector2(hero.global_position.x - pos.x, hero.global_position.z - pos.z).length() < radius + NEAR_HERO:
		# (v672: a ring rushing out over the hero is faint as it passes, like dust on the hero)
		color.a *= 0.45
		puff = 0.9
	var p := _burst(pos, count, color, puff, radius / life * 1.25, life, 0.0, false, "soft")
	if p:
		p.direction = Vector3.RIGHT
		p.flatness = 1.0
		p.initial_velocity_min = radius / life * 1.0
		p.damping_min = 0.0
		p.damping_max = 0.5
		p.position = pos + Vector3.UP * 0.35
		p.restart()


## Finished bursts wait here to be used again, instead of a new emitter (and a free a moment
## later) for every hit, kill and puff. Past POOL_MAX idle ones, extras are freed.
const POOL_MAX := 48
## Untyped on purpose: an emitter freed with its parent (the warm-up frees what it made)
## stays in the list as a freed object, and a typed read of one is a script error.
static var _free_bursts: Array = []


static func _take_burst(world: Node3D) -> CPUParticles3D:
	while not _free_bursts.is_empty():
		var old: Variant = _free_bursts.pop_back()
		if is_instance_valid(old) and (old as Node).get_parent() == world and not (old as Node).is_queued_for_deletion():
			return old as CPUParticles3D
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	world.add_child(p)
	p.finished.connect(_return_burst.bind(p))
	return p


static func _return_burst(p: CPUParticles3D) -> void:
	if not is_instance_valid(p):
		return
	if _free_bursts.size() >= POOL_MAX:
		p.queue_free()
	elif not _free_bursts.has(p):
		_free_bursts.append(p)


static func _burst_material() -> void:
	if _quad != null:
		return
	_shrink = Curve.new()   # every burst shrinks its particles the same way: one shared curve
	_shrink.add_point(Vector2(0, 1))
	_shrink.add_point(Vector2(1, 0))
	_quad = QuadMesh.new()
	# Version 539 (review of 519, fix 10): the shared glow spark is the same added light as
	# before (billboarded, keeping its scale, its colour from the particle), but half as
	# bright within a hero-sized circle round the hero (U.NEAR_HERO), so a burst of sparks on
	# the hero never outshines them.
	U.hero_at_param()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 wpos;
""" + U.NEAR_HERO + """
void vertex() {
	wpos = MODEL_MATRIX[3].xyz;
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	w = w * mat4(vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(sin(INSTANCE_CUSTOM.x), cos(INSTANCE_CUSTOM.x), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX[3].z -= behind_hero(wpos);   // (v699: sparks on the hero sit behind her body)
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	vec4 t = texture(tex, UV) * COLOR;
	ALBEDO = t.rgb * near_hero(wpos);
	ALPHA = t.a;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", U.soft_circle())
	_quad.material = m


static var _shapes := {}


## The quad a particle is drawn on. Each keeps its scale (billboard_keep_scale): without it
## every particle was drawn 1 m wide whatever size it was given (until version 102), which
## made sparks and magic into big soft blobs.
static func _shaped(shape: String) -> QuadMesh:
	_burst_material()
	if shape == "glow":
		return _quad
	if not _shapes.has(shape):
		var q := QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = {"soft": U.soft_circle(), "dot": U.dot(), "glint": U.glint(), "shard": shard_tex()}.get(shape, U.soft_circle())
		q.material = m
		_shapes[shape] = q
	return _shapes[shape]


## A slow stream of gold sparkles for a Master hero (hero.gd _build_sparkles). They are
## left in the world (not carried along), so they mark the path the hero ran.
static func sparkle_trail(color: Color) -> CPUParticles3D:
	_burst_material()
	var p := CPUParticles3D.new()
	p.mesh = _shaped("glint")
	p.amount = 18
	p.lifetime = 1.2
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, 0.3, 0)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.65
	p.scale_amount_curve = _shrink
	p.color = color
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.65
	p.emission_ring_inner_radius = 0.45
	p.emission_ring_height = 0.1
	return p


## Dec 16 cosmetics fix 5 ("a glow only changes the floor ring"): a worn Glow sends its own
## light up off its ring and round the hero, in its own movement (`fx`, LookFx.STYLES) and in
## both its colours (an event or Legend glow's second colour runs through the specks, so
## Moonlight, Silver Moon and Whiteout no longer look like the plain ring). Rarer glows
## (`tier`) send more and bigger specks. `run`: the fight camera, far above (bigger, fewer).
static func glow_trail(style: String, col: Color, col2: Variant, tier := 0, run := false) -> CPUParticles3D:
	var kind := style.split(":")[0]
	var p := sparkle_trail(col)
	p.name = "GlowTrail"
	var shape := "glint"
	if kind in ["flame", "storm", "wave", "lantern"]:
		shape = "dot"
	elif kind in ["frost", "snowflake", "whirl", "dragon"]:
		shape = "shard"
	p.mesh = _shaped(shape)
	var big := (1.0 + 0.18 * tier) * (1.5 if run else 1.0)
	p.amount = 10 + 4 * tier
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.82
	p.emission_ring_inner_radius = 0.6
	p.emission_ring_height = 0.05
	p.position = Vector3(0, 0.08, 0)
	p.direction = Vector3.UP
	match kind:
		"lantern":
			# Lantern Light: warm sparks floating up slowly, as from a candle.
			p.amount = 10
			p.lifetime = 1.6
			p.spread = 14.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.85
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.05 * big
			p.scale_amount_max = 0.09 * big
		"flame", "fireworks":
			# Ember (and the New Year's fireworks): sparks flicked up off the ring and dropping back.
			p.lifetime = 0.75
			p.spread = 30.0
			p.initial_velocity_min = 1.3
			p.initial_velocity_max = 2.1
			p.gravity = Vector3(0, -2.2, 0)
			p.scale_amount_min = 0.09 * big
			p.scale_amount_max = 0.16 * big
		"storm":
			# Storm: quick sparks crackling out at waist height. (Dec 24 2026: small and many; at
			# four times the size they stood in front of the hero as pale flat discs)
			p.amount = 18 + 6 * tier
			p.lifetime = 0.38
			p.spread = 180.0
			p.initial_velocity_min = 1.6
			p.initial_velocity_max = 3.0
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.06 * big
			p.scale_amount_max = 0.13 * big
			p.position = Vector3(0, 0.55, 0)
		"frost", "snowflake", "whirl", "dragon":
			# Jade Dragon's scales of light too. Frost, Snowbound, Whiteout: ice shards whirling up round the hero.
			p.lifetime = 1.3
			p.spread = 10.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.9
			p.gravity = Vector3.ZERO
			p.tangential_accel_min = 1.4 if kind in ["whirl", "dragon"] else 0.6
			p.tangential_accel_max = 2.2 if kind in ["whirl", "dragon"] else 1.0
			p.angular_velocity_min = -180.0
			p.angular_velocity_max = 180.0
			p.scale_amount_min = 0.22 * big
			p.scale_amount_max = 0.36 * big
		"runes", "aurora", "eclipse":
			# Runes, Aurora, the moons: glints hanging round the chest, turning slowly.
			p.lifetime = 1.5
			p.spread = 180.0
			p.initial_velocity_min = 0.08
			p.initial_velocity_max = 0.22
			p.gravity = Vector3.ZERO
			p.tangential_accel_min = 0.5
			p.tangential_accel_max = 0.8
			p.scale_amount_min = 0.36 * big
			p.scale_amount_max = 0.56 * big
			p.emission_ring_radius = 0.95
			p.emission_ring_inner_radius = 0.85
			p.position = Vector3(0, 0.75, 0)
		_:
			# The rest: glints rising straight up off the ring (stars, rays, beads, flow).
			p.lifetime = 1.1
			p.spread = 6.0
			p.initial_velocity_min = 0.7
			p.initial_velocity_max = 1.2
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.3 * big
			p.scale_amount_max = 0.5 * big
			if shape == "dot":   # (a wave's drops: round, so small)
				p.amount = 14 + 5 * tier
				p.scale_amount_min = 0.06 * big
				p.scale_amount_max = 0.14 * big
	if col2 is Color:
		var g := Gradient.new()
		g.set_color(0, col)
		g.set_color(1, col2)
		p.color = Color.WHITE
		p.color_initial_ramp = g
	# (Dec 23 2026: Lantern Night's glows bring something of their own to stand among)
	if kind == "lantern":
		p.add_child(LanternLooks.Lamps.new(run))
	elif kind == "fireworks":
		p.add_child(LanternLooks.Bursts.new(run))
	elif kind == "dragon":
		p.add_child(LanternLooks.Pearls.new(run))
	return p


## A Master aura's trail of light (hero_style.gd), one small emitter like sparkle_trail:
## "wisps" (the Rogue: dark sparks left hanging behind as they run), "motes" (the Knight:
## specks of light rising straight up round them), "embers" (the Barbarian: sparks flung up
## and falling back), "stars" (the Mage: slow twinkles in a ring). They start outside the
## hero's body (from above, anything over the hero hides them), and are painted over the
## floor rather than added to it, so they keep their colour on bright floors and never
## pile up into a white blur.
static func motif(kind: String, color: Color, size := 1.0) -> CPUParticles3D:
	var p := sparkle_trail(color)
	# Round sparks for the Rogue's wisps and the Barbarian's embers, four-pointed glints for
	# the Knight's motes and the Mage's stars.
	var shape := "dot" if kind in ["wisps", "embers", "souls", "skulls", "snow", "clover", "fireflies", "wisp", "blades", "bonechain", "gaol", "rust"] else ("soft" if kind == "bubbles" else "glint")
	p.mesh = _shaped(shape)
	p.color = Color(color, 0.85 if kind in ["wisps", "snow", "blades"] else (0.45 if kind in ["souls", "skulls"] else (0.8 if kind == "bubbles" else 1.0)))
	var run := size > 1.2   # (hero.gd draws a run's aura at 1.4: seen from far above, kept fainter)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	match kind:
		"wisps":
			p.amount = 26
			p.lifetime = 0.9
			p.spread = 180.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.3
			p.gravity = Vector3(0, 0.3, 0)
			p.scale_amount_min = 0.14
			p.scale_amount_max = 0.24
			p.emission_ring_radius = 0.72
			p.emission_ring_inner_radius = 0.55
			p.position = Vector3(0, 0.3, 0)
		"motes":
			p.amount = 18
			p.lifetime = 1.2
			p.spread = 5.0
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.1
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.45
			p.scale_amount_max = 0.7
			p.emission_ring_radius = 0.78
			p.emission_ring_inner_radius = 0.66
			p.position = Vector3(0, 0.05, 0)
		"embers":
			p.amount = 22
			p.lifetime = 0.8
			p.spread = 45.0
			p.initial_velocity_min = 1.0
			p.initial_velocity_max = 1.9
			p.gravity = Vector3(0, -2.0, 0)
			p.scale_amount_min = 0.14
			p.scale_amount_max = 0.24
			p.emission_ring_radius = 0.72
			p.emission_ring_inner_radius = 0.5
			p.position = Vector3(0, 0.3, 0)
		"rust":
			# v729, the Warden's trail: sparks struck off iron, kicked out low and falling fast.
			p.amount = 18
			p.lifetime = 0.5
			p.spread = 70.0
			p.direction = Vector3(0, 1, 0)
			p.initial_velocity_min = 1.4
			p.initial_velocity_max = 2.4
			p.gravity = Vector3(0, -7.0, 0)
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.18
			p.emission_ring_radius = 0.7
			p.emission_ring_inner_radius = 0.6
			p.position = Vector3(0, 0.15, 0)
		"regal":
			# The Crypt King: big gold glints rising slowly in a wide ring, and hanging behind.
			p.amount = 10   # (16, up to 0.95 before v142: a gold haze over the hero in fights)
			p.lifetime = 1.6
			p.spread = 12.0
			p.initial_velocity_min = 0.45
			p.initial_velocity_max = 0.8
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.6
			p.emission_ring_radius = 1.0
			p.emission_ring_inner_radius = 0.85
			p.position = Vector3(0, 0.05, 0)
		# Feat and Bone Drop auras (hero_style.gd EXTRA), for any hero:
		"quick":
			# Quickstep: quick bright streaks shooting up off the feet.
			p.amount = 24
			p.lifetime = 0.45
			p.spread = 15.0
			p.initial_velocity_min = 1.8
			p.initial_velocity_max = 2.6
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.42
			p.emission_ring_radius = 0.72
			p.emission_ring_inner_radius = 0.5
			p.position = Vector3(0, 0.1, 0)
		"storm":
			# Stormcaller: sparks crackling out in every direction.
			p.amount = 22
			p.lifetime = 0.3
			p.spread = 180.0
			p.initial_velocity_min = 1.6
			p.initial_velocity_max = 3.2
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.55
			p.emission_ring_radius = 0.55
			p.emission_ring_inner_radius = 0.3
			p.position = Vector3(0, 0.6, 0)
		"comet":
			# The Crypt Race's Comet auras: bright glints left streaming behind the hero as they
			# run (the trail stays where it was made), drifting up a little as they fade.
			p.amount = 30
			p.lifetime = 0.75
			p.spread = 180.0
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.25
			p.gravity = Vector3(0, 0.6, 0)
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.55
			p.emission_ring_radius = 0.5
			p.emission_ring_inner_radius = 0.2
			p.position = Vector3(0, 0.6, 0)
		"souls", "skulls":
			# Phantom: pale souls drifting slowly up and fading. (Golden Souls: gold motes rising
			# to its halo of skulls.)
			p.amount = 12
			p.lifetime = 2.0
			p.spread = 15.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.5
			p.gravity = Vector3(0, 0.2, 0)
			# (Version 183: smaller and fainter. Big souls made a fog over the hero from above:
			# Golden Souls a yellow haze, Phantom a white one.)
			p.scale_amount_min = 0.26
			p.scale_amount_max = 0.42
			p.emission_ring_radius = 0.8
			p.emission_ring_inner_radius = 0.5
			p.position = Vector3(0, 0.1, 0)
		"sun", "laurel":
			# Sunflare: big golden glints rising in a wide ring. (Dec 13 fix 5: Laurel, green.)
			p.amount = 20
			p.lifetime = 1.1
			p.spread = 30.0
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.4
			p.gravity = Vector3(0, 0.5, 0)
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.75
			p.emission_ring_radius = 1.0
			p.emission_ring_inner_radius = 0.8
			p.position = Vector3(0, 0.05, 0)
		"arcane":
			# Arcane: glints hanging in a ring at chest height.
			p.amount = 14
			p.lifetime = 1.6
			p.spread = 180.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.25
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.45
			p.scale_amount_max = 0.7
			p.emission_ring_radius = 1.0
			p.emission_ring_inner_radius = 0.9
			p.position = Vector3(0, 0.7, 0)
		"snow", "clover":
			# Snowfall (Dec 13 fix 5: Lucky Clover, green specks with its clovers): small flakes drifting down in a ring round the hero. (Version 175:
			# they were big white balls falling from over the head, and sat on every hat.)
			p.amount = 30
			p.lifetime = 1.9
			p.direction = Vector3.DOWN
			p.spread = 18.0
			p.initial_velocity_min = 0.35
			p.initial_velocity_max = 0.6
			p.gravity = Vector3(0, -0.3, 0)
			p.scale_amount_min = 0.08
			p.scale_amount_max = 0.16
			p.emission_ring_radius = 1.1
			p.emission_ring_inner_radius = 0.7
			p.position = Vector3(0, 1.7, 0)
		"bubbles":
			# Bubbles: soft green bubbles wobbling up.
			p.amount = 20
			p.lifetime = 1.4
			p.spread = 20.0
			p.initial_velocity_min = 0.4
			p.initial_velocity_max = 0.7
			p.gravity = Vector3(0, 0.3, 0)
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.55
			p.emission_ring_radius = 0.7
			p.emission_ring_inner_radius = 0.3
			p.position = Vector3(0, 0.1, 0)
		"wisp":
			# (v553) Will-o'-Wisp: cold sparks shed by its flame-spirits, rising and thinning
			# away like smoke (fireflies wander and blink in place).
			p.amount = 16
			p.lifetime = 1.3
			p.spread = 25.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.55
			p.gravity = Vector3(0, 0.25, 0)
			p.scale_amount_min = 0.16
			p.scale_amount_max = 0.3
			p.emission_ring_radius = 1.0
			p.emission_ring_inner_radius = 0.8
			p.position = Vector3(0, 0.9, 0)
			var thin := Gradient.new()
			thin.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
			thin.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
			p.color_ramp = thin
		"fireflies":
			# Fireflies: little lights wandering round the hero, blinking.
			p.amount = 24
			p.lifetime = 2.2
			p.spread = 180.0
			p.initial_velocity_min = 0.15
			p.initial_velocity_max = 0.35
			p.gravity = Vector3.ZERO
			# (0.2 to 0.32 before version 176: they could hardly be seen; 0.3 to 0.46 till re-score 2
			# fix 5, when the critics called them "blurry yellow blobs, the same as Golden Souls":
			# pin points now, many, beside the AuraThings fireflies' own sharp lights)
			p.scale_amount_min = 0.08
			p.scale_amount_max = 0.15
			p.emission_ring_radius = 1.1
			p.emission_ring_inner_radius = 0.6
			p.position = Vector3(0, 0.6, 0)
			var blink := Gradient.new()
			blink.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.55, 0.75, 1.0])
			blink.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.15), Color.WHITE, Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])
			p.color_ramp = blink
		"bats":
			# Blood Moon (the event aura): blood sparks drifting up, and a swarm of little
			# bats circling the hero (Fx.bats) that rides along with the sparks.
			# (Re-score 2 repair, all 8 critics: "red see-through circles on the floor round the
			# hero look exactly like enemy AoE telegraphs": the sparks are small embers now, rising
			# from the shoulders, never lying on the floor)
			p.amount = 10
			p.lifetime = 1.1
			p.spread = 30.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.9
			p.gravity = Vector3(0, 0.4, 0)
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.11
			p.emission_ring_radius = 0.55
			p.emission_ring_inner_radius = 0.35
			p.position = Vector3(0, 1.1, 0)
			# (Version 200: night-indigo bats edged in the aura's gold, flying close round the
			# hero. Lemon-yellow bats a hero-width out read as coins or shots in a run.)
			# (Dec 14 fix 4, the critics: "the bats are tiny purple specks that vanish on the purple
			# mage"; "black with red, circling the moon"): four bigger black bats edged in blood red,
			# flying round the head and the moon behind it.
			p.add_child(bats(Color(0.06, 0.02, 0.05), 4, 0.95 * size, 2.05, 0.5 * size, 1.5, Color(0.95, 0.48, 0.1, 1.0)))   # (re-score 2: ember-edged, red is the moon's alone)   # (2.05: at 1.75 they crossed the face on the Style screen)
		"moonlight":
			# Silver Moon (Dec 13 fix 5: "two moons with the same bats"): the Blood Moon keeps the
			# bats; the Silver Moon is its crescents and cold silver motes rising slowly.
			p.amount = 12
			p.lifetime = 1.4
			p.spread = 20.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.55
			p.gravity = Vector3(0, 0.15, 0)
			p.scale_amount_min = 0.22
			p.scale_amount_max = 0.36
			p.emission_ring_radius = 0.85
			p.emission_ring_inner_radius = 0.6
			p.position = Vector3(0, 0.1, 0)
			# (Dec 14 fix 5, the critics: "the same crescents as Nightshade"; "keep Blood Moon's
			# structure but in silver": one great silver crescent behind the head, its charm, and
			# three silver bats edged in night blue flying round it the other way)
			# (re-score 2 fix 5, all 8 critics: "Blood Moon recoloured: moon, the same bats, the same
			# ring"; "moths or an owl, a moonbeam"): silver moths fluttering round the crescent,
			# never in a ring's even step, and a moonbeam falling on the hero (LookFx.moonbeam)
			p.add_child(bats(Color(0.86, 0.9, 1.0), 4, 0.9 * size, 1.95, 0.42 * size, -0.7, Color(0.14, 0.18, 0.46, 1.0), true))
		"globe":
			# Frostfall's Snow Globe (version 244): tiny glints of snow settling round the
			# hero, and big snowflakes swirling round them as if the globe were shaken (Fx.flakes).
			# (Dec 14: the snow is inside the glass now, LookFx.globe(): small flakes drifting
			# down through the whole globe and moving with it, and the big flakes swirling inside
			# it, ice blue with a deep blue edge so they never read as bone, and never across the
			# face: FLAKE_CODE's head_y)
			p.mesh = _shaped("dot")
			p.local_coords = true
			p.color = Color(0.8, 0.9, 1.0, 0.85)
			p.amount = 34
			p.lifetime = 2.6
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = 0.85
			p.direction = Vector3.DOWN
			p.spread = 30.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.3
			p.gravity = Vector3(0, -0.25, 0)
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.09
			p.position = Vector3(0, 1.4, 0)
			var fl := flakes(Color(0.72, 0.88, 1.0), 7, 0.56 * size, 1.0, 0.22 * size, 0.9, Color(0.18, 0.38, 0.85))
			fl.position = Vector3(0, -1.4, 0)   # (counted from the feet)
			(fl.material_override as ShaderMaterial).set_shader_parameter("head_y", 1.5)
			p.add_child(fl)
		"aurora":
			# Polar Night (version 244): the northern lights hanging round the hero, slowly
			# drifting round (Fx.curtains), with a few stars twinkling in the night between.
			p.amount = 8
			p.lifetime = 1.8
			p.spread = 180.0
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.15
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.55
			p.emission_ring_radius = 1.0
			p.emission_ring_inner_radius = 0.8
			p.position = Vector3(0, 1.2, 0)
			p.add_child(curtains(Color(0.3, 1.0, 0.65), Color(0.7, 0.45, 1.0), 5, 0.95 * size, 1.25 * size))
		# Version 252 (whole-game review fix 6): the four level-20 Mastery auras, each a shape
		# of its own (until then all four were one orange-gold column of light).
		"blades":
			# Nightlord, the Rogue: three shadow daggers circling him, edged in silver, each
			# leaving two fading ghosts of itself (Fx.blades), over dark sparks hanging behind.
			p.amount = 14
			p.lifetime = 0.8
			p.spread = 180.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.25
			p.gravity = Vector3(0, 0.25, 0)
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.2
			p.emission_ring_radius = 0.75
			p.emission_ring_inner_radius = 0.55
			p.position = Vector3(0, 0.3, 0)
			# (re-score 2 fix 4: no circling daggers now, "Duskblade's again": the solid raven
			# wings, PrizePiece.shadow_wings, are Nightlord's shape)
		"mane":
			# Lionheart, the Knight: a lion's mane of light, tongues of gold flame round his
			# head (Fx.mane), and gold glints rising.
			p.amount = 12
			p.lifetime = 1.0
			p.spread = 10.0
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 0.9
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.55
			p.emission_ring_radius = 0.8
			p.emission_ring_inner_radius = 0.6
			p.position = Vector3(0, 0.05, 0)
			# (Dec 13 aura fix 4: "Lionheart gets a real mane": full strength and wider in a run;
			# at 0.55 it was Sunguard's gold glow again)
			# (Dec 14 re-score fix 1: the solid mane, PrizePiece.lion_mane, is the lion now; the
			# light behind it at full strength washed the Knight out, "a yellow blur")
			# (re-score 2 fix 4: and no light behind it at all now: with the fur mane, a ring
			# of gold light round the head made it "a sun, Sunguard again")
		"lightning":
			# Worldbreaker, the Barbarian: sparks crackling off its boulders. (Re-score 4, the 8
			# critics: "a cyan veil of lightning over the body". The lightning that leapt off him
			# is gone; the boulders, PrizePiece.storm_stones, throw their own bolts to the floor.)
			p.amount = 6
			p.lifetime = 0.3
			p.spread = 180.0
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 1.6
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.35
			p.emission_ring_radius = 1.4
			p.emission_ring_inner_radius = 1.1   # (out where the boulders ride, off the body)
			p.position = Vector3(0, 0.95, 0)
		"bonechain":
			# Version 254 (whole-game review fix 14), the Bone Road's last prize: a chain of bone
			# vertebrae circling the hero (Fx.bone_chain). In a run its links light up gold,
			# then red-hot, with the run's Bone Chain (hero.gd sets "lit"); anywhere else they
			# light up one by one, again and again. Bone dust drifting off it.
			p.amount = 10
			p.lifetime = 1.2
			p.spread = 180.0
			p.initial_velocity_min = 0.05
			p.initial_velocity_max = 0.2
			p.gravity = Vector3(0, 0.2, 0)
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.2
			p.emission_ring_radius = 0.95
			p.emission_ring_inner_radius = 0.8
			p.position = Vector3(0, 0.5, 0)
			# (Dec 9 look-over fix 3: on the Style stage the links were as big as the hero's
			# hands, a row of white crosses over his legs; smaller, more of them, lower there)
			var ch := bone_chain(0.92 * size, 0.6 if run else 0.42, (0.52 if run else 0.34) * size, 12 if run else 16)
			ch.position = Vector3(0, -0.5, 0)
			ch.material_override.set_shader_parameter("demo", 0.0 if run else 1.0)
			p.add_child(ch)
		"gaol":
			# v729, Gaoler, the Warden: two rings of iron chain circling him the opposite ways,
			# their links lit in his colour (Fx.gaol), and sparks shaken off them.
			p.amount = 10
			p.lifetime = 0.7
			p.spread = 180.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.8
			p.gravity = Vector3(0, -2.0, 0)
			p.scale_amount_min = 0.14
			p.scale_amount_max = 0.24
			p.emission_ring_radius = 0.95
			p.emission_ring_inner_radius = 0.8
			p.position = Vector3(0, 0.9, 0)
			# (re-score 2 fix 4, all 8 critics: "gold confetti", "rings and barcodes carpet the
			# floor where danger telegraphs land": in a fight no chains on the floor and no
			# sparks; the iron key ring on the back and the cage on the special are its shape)
			# (and none on the pedestal either: the shop shows what the fight shows)
			p.scale_amount_min = 0.0
			p.scale_amount_max = 0.0
		"orrery":
			# Starsage, the Mage: gold stars running round two tilted rings that turn round
			# her, like the planets in an orrery (Fx.orrery).
			p.amount = 8
			p.lifetime = 1.4
			p.spread = 180.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.3
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.6
			p.emission_ring_radius = 0.9
			p.emission_ring_inner_radius = 0.7
			p.position = Vector3(0, 0.9, 0)
			# (Dec 14 re-score fix 1: no rings round the body any more: from the fight camera they
			# read as an enemy's target circle, on the pedestal as slashes across the Mage. The
			# armillary round her hat, PrizePiece.armillary, is Starsage's shape now.)
		"stars":
			p.amount = 10
			p.lifetime = 1.4
			p.spread = 180.0
			p.initial_velocity_min = 0.2
			p.initial_velocity_max = 0.4
			p.gravity = Vector3.ZERO
			p.scale_amount_min = 0.6
			p.scale_amount_max = 0.9
			p.emission_ring_radius = 0.92
			p.emission_ring_inner_radius = 0.8
			p.position = Vector3(0, 0.4, 0)
	p.scale_amount_min *= size
	p.scale_amount_max *= size
	return p


## Version 116: an aura's own shape on the floor round the hero, so it reads from the game
## camera even when the outline is a few pixels wide: a turning ring of `marks` dashes
## (stars, sparks, souls...) in the aura's two colours. One quad, one small shader.
static var _ground_shader: Shader

static func aura_ground(ink: Color, ink2: Color, marks: int, radius := 1.25) -> MeshInstance3D:
	if _ground_shader == null:
		_ground_shader = Shader.new()
		_ground_shader.code = AURA_GROUND
	var m := ShaderMaterial.new()
	m.shader = _ground_shader
	m.set_shader_parameter("ink", ink)
	m.set_shader_parameter("ink2", ink2)
	m.set_shader_parameter("marks", float(marks))
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0.035, 0)
	return mi


const AURA_GROUND := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform float marks = 6.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float turn = fract(a + TIME * 0.08);
	// a thin ring, with marks that brighten one after another round it
	float ring = smoothstep(0.035, 0.0, abs(r - 0.78));
	float seg = fract(turn * marks);
	float mark = smoothstep(0.09, 0.0, abs(r - 0.9)) * step(seg, 0.32);
	float wave = 0.5 + 0.5 * sin(TIME * 3.0 - floor(turn * marks) * 1.3);
	vec3 c = mix(ink.rgb, ink2.rgb, wave);
	float alpha = ring * 0.55 + mark * (0.4 + 0.5 * wave);
	alpha *= smoothstep(1.0, 0.92, r);
	ALBEDO = c * 1.3;
	ALPHA = clamp(alpha, 0.0, 0.85);
}
"""


static func sparks(pos: Vector3, color := Color(1.0, 0.85, 0.5)) -> void:
	_burst(pos, 10, color, 0.4, 7.0, 0.35, 0.5, true, "dot")


## v493 (review of 489, fix 4, "hits you can see"): where a hero's blow lands, a spray of
## white star glints (only a breath of the hero's colour). The round gold dots it used to be
## read as coins next to real coins.
static func hit_sparks(pos: Vector3, tint := Color.WHITE) -> void:
	_burst(pos, 8, Color(1, 1, 1).lerp(Color(tint.r, tint.g, tint.b), 0.15), 0.6, 6.0, 0.4, 0.4, true, "glint")


## Version 513 (review of 509, fix 2, "hits you can see in a still"): a spray of hot
## glints thrown on along the blow's path, out of the far side of what was hit, so a hit has
## a direction and reads in one frame (the round glints alone read as a small twinkle).
static func hit_spray(pos: Vector3, dir: Vector3, tint := Color.WHITE, big := 1.0) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var p := _burst(pos, int(10 * big), Color(1.0, 0.97, 0.88).lerp(Color(tint.r, tint.g, tint.b), 0.3), 1.0 * big, 10.0, 0.3, 0.3, true, "glint")
	if p:
		p.direction = (dir.normalized() + Vector3.UP * 0.35).normalized()
		p.spread = 26.0
		p.initial_velocity_min = 5.0
		p.damping_min = 6.0
		p.damping_max = 10.0
		p.restart()


## Version 513 (fix 2): a pushed skeleton's feet scrape a short trail of dust along the floor
## the way it is shoved, so the push shows in a still, not only as motion.
static func skid(pos: Vector3, dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var p := _burst(pos + Vector3.UP * 0.12, 14, Color(0.6, 0.54, 0.62, 0.75), 1.4, 6.0, 0.6, 0.0, true, "soft")   # (v534: 9 grains, 0.6 alpha)
	skid_marks(pos, dir)
	if p:
		p.direction = dir.normalized()
		p.spread = 14.0
		p.flatness = 1.0
		p.initial_velocity_min = 1.0
		p.damping_min = 4.0
		p.damping_max = 7.0
		p.emission_sphere_radius = 0.08
		p.restart()


## v534 (review of 519, fix 6, "skids too small"): a shoved skeleton scuffs two dark
## lines into the floor behind its feet, along the push, fading in about 0.7 s. At most 6
## a frame.
static var _scuff_box: BoxMesh
static var _scuff_mat: StandardMaterial3D
static var _scuffs_now := 0
static var _scuff_frame := -1

static func skid_marks(pos: Vector3, dir: Vector3, length := 1.1) -> void:
	var world := Game.world
	if world == null:
		return
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var key := Engine.get_process_frames()
	if key != _scuff_frame:
		_scuff_frame = key
		_scuffs_now = 0
	_scuffs_now += 1
	if _scuffs_now > 6:
		return
	if _scuff_box == null:
		_scuff_box = BoxMesh.new()
		_scuff_box.size = Vector3.ONE
		_scuff_mat = StandardMaterial3D.new()
		_scuff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_scuff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_scuff_mat.albedo_color = Color(0.05, 0.03, 0.04, 0.55)
		_scuff_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var d := dir.normalized()
	var side := Vector3(-d.z, 0.0, d.x)
	var root := Node3D.new()
	world.add_child(root)
	var m := _scuff_mat.duplicate() as StandardMaterial3D
	for s in [-1.0, 1.0]:
		var seg := MeshInstance3D.new()
		seg.mesh = _scuff_box
		seg.material_override = m
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(seg)
		var mid: Vector3 = pos - d * length * 0.5 + side * s * 0.17
		mid.y = 0.035
		seg.look_at_from_position(mid, mid + d, Vector3.UP)
		seg.scale = Vector3(0.09, 0.01, length)
	var tw := root.create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(root.queue_free)


static func bones(pos: Vector3, count := 22) -> void:
	_burst(pos + Vector3.UP * 0.6, count, Color(0.95, 0.92, 0.82), 0.42, 6.0, 0.8, 2.0, true, "dot")


## Version 339 (visual review fix 4, "kills that pop"): real little bones, not only dots.
## A kill throws `count` chunky bones (a shaft with two knobs at each end) up and out; they
## tumble, fall and shrink away in about 0.8 s. Their own small pool of emitters, so the
## shared burst pool's settings are never changed.
static var _bone_mesh: ArrayMesh
static var _bone_mats := {}
static var _bone_curve: Curve
static var _bone_pool: Array = []
static var _bone_next := 0
const BONE_EMITTERS := 16   # (v724: 10; hits chip bones too now, so kills keep their own)

static func bone_chunks(pos: Vector3, count := 7, color := Color(0.96, 0.92, 0.8)) -> void:
	var world := Game.world
	if world == null:
		return
	if _bone_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tilt := Basis(Vector3.RIGHT, 0.7)   # tilted, so a spin round Y reads as a tumble
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.06
		shaft.bottom_radius = 0.06
		shaft.height = 0.42
		shaft.radial_segments = 6
		shaft.rings = 1
		st.append_from(shaft, 0, Transform3D(tilt, Vector3.ZERO))
		var knob := SphereMesh.new()
		knob.radius = 0.085
		knob.height = 0.17
		knob.radial_segments = 6
		knob.rings = 3
		for y in [-0.21, 0.21]:
			for x in [-0.06, 0.06]:
				st.append_from(knob, 0, Transform3D(tilt, tilt * Vector3(x, y, 0.0)))
		st.generate_normals()
		_bone_mesh = st.commit()
		_bone_curve = Curve.new()
		_bone_curve.add_point(Vector2(0, 1))
		_bone_curve.add_point(Vector2(0.65, 1))
		_bone_curve.add_point(Vector2(1, 0))
	var key := color.to_html()
	if not _bone_mats.has(key):
		var m := StandardMaterial3D.new()
		# (round-4 fix 5, 40 critics: "fewer, darker, shorter-lived bone pieces: coins and
		# enemy shots hide under them") a shade darker, with less glow, so a coin or a shot
		# is the brightest thing on the floor
		m.albedo_color = color.darkened(0.22)
		m.roughness = 0.75
		m.emission_enabled = true
		m.emission = color * 0.08   # (was 0.25)
		_bone_mats[key] = m
	_bone_pool = _bone_pool.filter(func(n): return is_instance_valid(n) and (n as Node).get_parent() == world)
	var p: CPUParticles3D
	if _bone_pool.size() < BONE_EMITTERS:
		p = CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 1.0
		p.emitting = false
		p.mesh = _bone_mesh
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.direction = Vector3.UP
		p.spread = 60.0
		p.lifetime = 0.55   # (round-4 fix 5: 0.8)
		p.damping_min = 0.5
		p.damping_max = 1.5
		p.gravity = Vector3(0, -9.8 * 2.8, 0)   # (round-4 fix 5: 2.2; they land and go sooner)
		p.particle_flag_rotate_y = true
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -720.0
		p.angular_velocity_max = 720.0
		p.scale_amount_min = 0.85
		p.scale_amount_max = 1.3
		p.scale_amount_curve = _bone_curve
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.2
		world.add_child(p)
		_bone_pool.append(p)
	else:
		p = _bone_pool[_bone_next % _bone_pool.size()]
		_bone_next += 1
	p.material_override = _bone_mats[key]
	p.amount = count
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.5
	p.global_position = pos + Vector3.UP * 0.7
	p.restart()


## Version 339: a few four-pointed gold glints where coins burst out of a kill.
static func glints(pos: Vector3, color: Color, count := 6) -> void:
	_burst(pos, count, color, 0.55, 4.5, 0.45, 0.6, true, "glint")


static func dust(pos: Vector3, count := 14) -> void:
	_burst(pos + Vector3.UP * 0.2, count, Color(0.62, 0.58, 0.68, 0.5), 1.4, 1.6, 0.9, -0.05, false, "soft")


## A quick flash of light where a shot lands: pops big, then shrinks away (0.14 s).
static func impact(pos: Vector3, color: Color, size := 1.0, hold := 0.0) -> void:
	var world := Game.world
	if world == null:
		return
	if size >= 1.5:
		Hero.show_through(pos, size * 0.6)   # (round-6 fix 3: the hero's line shows over a big flash)
	var key := Engine.get_process_frames()
	if key != _impact_frame:
		_impact_frame = key
		_impacts_now = 0
	_impacts_now += 1
	if _impacts_now > BURSTS_PER_FRAME:
		return
	# At most MAX_IMPACTS on screen: a Mage with Twin Shots, Fan of Shots and Piercing Shot
	# lands a dozen hits a frame, and each flash is one more thing to draw. Version 126
	# (audit #12): the flashes are made once and reused; a hidden one is free.
	var f: MeshInstance3D = null
	for n in _impacts:
		if is_instance_valid(n) and not (n as MeshInstance3D).visible:
			f = n
			break
	if f == null:
		_impacts = _impacts.filter(func(n): return is_instance_valid(n))
		if _impacts.size() >= MAX_IMPACTS:
			return
		if _impact_quad == null:
			_impact_quad = QuadMesh.new()
		f = MeshInstance3D.new()
		f.mesh = _impact_quad
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(f)
		_impacts.append(f)
	f.material_override = ShotLook.hero_mat(ShotLook.K_GLOW, Color(color.r, color.g, color.b, 1.0), true)
	f.visible = true
	f.global_position = pos
	f.scale = Vector3(size * 0.4, size * 0.4, 1.0)
	var old: Tween = f.get_meta("tw") if f.has_meta("tw") else null
	if old and old.is_valid():
		old.kill()
	var tw := f.create_tween()
	f.set_meta("tw", tw)
	tw.tween_property(f, "scale", Vector3(size, size, 1.0), 0.05).set_ease(Tween.EASE_OUT)
	if hold > 0.0:
		tw.tween_interval(hold)   # (v434: a boss hit's flash stays a moment longer, so it is seen)
	tw.tween_property(f, "scale", Vector3(0.01, 0.01, 1.0), 0.09).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.hide)

## v434 (re-review of v428, fix 6, "a boss hit shows"): a white star with an ink edge that
## pops where a hit lands on a boss, drawn over everything. A soft added glow was lost on
## the bright bosses (the Crystal Tyrant's pink, the Colossus's lava).
static var _star_mats: Array = []
static var _stars: Array = []
const MAX_STARS := 4

static func hit_star(pos: Vector3, size := 1.0) -> void:
	var world := Game.world
	if world == null:
		return
	if _star_mats.is_empty():
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform float turn = 0.0;
varying vec2 q;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	q = VERTEX.xy * 2.0;
}
void fragment() {
	float a = atan(q.y, q.x) + turn;
	float r = length(q);
	float edge = mix(0.36, 0.95, pow(abs(cos(a * 3.0)), 5.0)) * mix(0.8, 1.0, abs(sin(a * 6.0 + 1.0)));
	float d = r - edge;
	float fill = 1.0 - smoothstep(-0.02, 0.0, d);
	float ink = 1.0 - smoothstep(0.06, 0.09, d);
	vec3 c = mix(vec3(1.0, 0.86, 0.35), vec3(1.0, 1.0, 0.96), 1.0 - smoothstep(0.1, 0.5, r / max(edge, 0.01)));
	ALBEDO = mix(vec3(0.06, 0.02, 0.04), c, fill);
	ALPHA = ink;
}
"""
		for t in [0.0, 0.6, 1.3]:
			var m := ShaderMaterial.new()
			m.shader = sh
			m.set_shader_parameter("turn", t)
			m.render_priority = 110
			_star_mats.append(m)
	var f: MeshInstance3D = null
	for n in _stars:
		if is_instance_valid(n) and not (n as MeshInstance3D).visible:
			f = n
			break
	if f == null:
		_stars = _stars.filter(func(n): return is_instance_valid(n))
		if _stars.size() >= MAX_STARS:
			return
		if _impact_quad == null:
			_impact_quad = QuadMesh.new()
		f = MeshInstance3D.new()
		f.mesh = _impact_quad
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(f)
		_stars.append(f)
	f.material_override = _star_mats[randi() % _star_mats.size()]
	f.visible = true
	f.global_position = pos
	f.scale = Vector3(size * 0.5, size * 0.5, 1.0)
	var old: Tween = f.get_meta("tw") if f.has_meta("tw") else null
	if old and old.is_valid():
		old.kill()
	var tw := f.create_tween()
	f.set_meta("tw", tw)
	tw.tween_property(f, "scale", Vector3(size, size, 1.0), 0.04).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.06 if size < 2.0 else 0.16)   # (v437, fix 5: a boss's big star holds a little longer, it was gone before anyone saw it)
	tw.tween_property(f, "scale", Vector3(0.01, 0.01, 1.0), 0.08).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.hide)


## Version 443 (road to 9.5, rebuild 4, "hits land"): the burst where a shot strikes a boss.
## The inked star read as force but also as a flat sticker over the boss's face (blind
## critic); this is light, not a cut-out: eight thin rays in the shot's colour round a white
## core, added over the body, so the boss shows through it. Gone in about a fifth of a second.
static var _burst_sh: Shader
static var _burst_mats := {}
static var _bursts: Array = []

static func hit_burst(pos: Vector3, size: float, col: Color) -> void:
	var world := Game.world
	if world == null:
		return
	if size >= 1.5:
		Hero.show_through(pos, size * 0.6)   # (round-6 fix 3)
	U.hero_at_param()
	if _burst_sh == null:
		_burst_sh = Shader.new()
		_burst_sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform float turn = 0.0;
uniform vec4 col : source_color = vec4(1.0, 0.8, 0.4, 1.0);
varying vec2 q;
varying float dim;
""" + U.NEAR_HERO + """
void vertex() {
	dim = near_hero(MODEL_MATRIX[3].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	q = VERTEX.xy * 2.0;
}
void fragment() {
	float a = atan(q.y, q.x) + turn;
	float r = length(q);
	float rays = pow(abs(cos(a * 4.0)), 14.0) * (1.0 - smoothstep(0.1, 1.0, r));
	float rays2 = pow(abs(cos(a * 4.0 + 0.39)), 30.0) * (1.0 - smoothstep(0.05, 0.6, r));
	float core = 1.0 - smoothstep(0.0, 0.3, r);
	ALBEDO = (col.rgb * (rays * 1.8 + rays2 * 1.2) + vec3(1.0, 0.98, 0.92) * core * 1.4) * dim;   // (v613, review of 609 fix 1: "blasts are brighter than the hero": a burst on the hero is dimmed)
}
"""
	var key := col.to_html()
	if not _burst_mats.has(key):
		var mats_set: Array = []
		for t in [0.0, 0.25, 0.55]:
			var m := ShaderMaterial.new()
			m.shader = _burst_sh
			m.set_shader_parameter("turn", t)
			m.set_shader_parameter("col", col)
			m.render_priority = 110
			mats_set.append(m)
		_burst_mats[key] = mats_set
	var f: MeshInstance3D = null
	for n in _bursts:
		if is_instance_valid(n) and not (n as MeshInstance3D).visible:
			f = n
			break
	if f == null:
		_bursts = _bursts.filter(func(n): return is_instance_valid(n))
		if _bursts.size() >= MAX_STARS * 2:   # (v513: skeleton hits burst too)
			return
		if _impact_quad == null:
			_impact_quad = QuadMesh.new()
		f = MeshInstance3D.new()
		f.mesh = _impact_quad
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(f)
		_bursts.append(f)
	var mats: Array = _burst_mats[key]
	f.material_override = mats[randi() % mats.size()]
	f.visible = true
	f.global_position = pos
	f.scale = Vector3(size * 0.45, size * 0.45, 1.0)
	var old: Tween = f.get_meta("tw") if f.has_meta("tw") else null
	if old and old.is_valid():
		old.kill()
	var tw := f.create_tween()
	f.set_meta("tw", tw)
	tw.tween_property(f, "scale", Vector3(size, size, 1.0), 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.08)
	tw.tween_property(f, "scale", Vector3(size * 1.15, size * 0.02, 1.0), 0.07).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.hide)


## Version 604 (review of 598, fix 6: "hero shots end in a generic sparkle; no shot makes an
## impact shape on the enemy"): each hero's shot leaves its own mark where it strikes, drawn
## over everything for about a fifth of a second: the Knight's wave a curved sword cut, the
## Barbarian's axe a cross of two chops, the Mage's orb a four-point burst in a ring, the
## Rogue's knife a stab with a glint across it. White-hot middle, the shot's colour round it,
## a dark ink edge so it reads on any floor. Turned to the way the shot flew (the angle rides
## in the quad's unused depth scale, see the shader).
const MARK_KIND := {"knight": 0, "barbarian": 1, "mage": 2, "rogue": 3, "warden": 4}
static var _mark_sh: Shader
static var _mark_mats := {}
static var _marks: Array = []
const MAX_MARKS := 8

static func hero_mark(hero_id: String, pos: Vector3, dir: Vector3, col: Color, size := 1.0) -> void:
	var world := Game.world
	if world == null:
		return
	var key := Engine.get_process_frames()
	if key != _impact_frame:
		_impact_frame = key
		_impacts_now = 0
	_impacts_now += 1
	if _impacts_now > BURSTS_PER_FRAME:
		return
	if _mark_sh == null:
		_mark_sh = Shader.new()
		_mark_sh.code = HERO_MARK_CODE
	var kind: int = MARK_KIND.get(hero_id, 3)
	var mkey := "%d|%s" % [kind, col.to_html()]
	if not _mark_mats.has(mkey):
		var m := ShaderMaterial.new()
		m.shader = _mark_sh
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("col", col)
		m.render_priority = 110
		_mark_mats[mkey] = m
	var f: MeshInstance3D = null
	for n in _marks:
		if is_instance_valid(n) and not (n as MeshInstance3D).visible:
			f = n
			break
	if f == null:
		_marks = _marks.filter(func(n): return is_instance_valid(n))
		if _marks.size() >= MAX_MARKS:
			return
		if _impact_quad == null:
			_impact_quad = QuadMesh.new()
		f = MeshInstance3D.new()
		f.mesh = _impact_quad
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(f)
		_marks.append(f)
	f.material_override = _mark_mats[mkey]
	f.visible = true
	f.global_position = pos
	# The angle on screen: world +x is screen right and world -z is screen up (the camera
	# looks down the room), kept in the depth scale as 1 + (angle + PI) / TAU.
	var ang := atan2(-dir.z, dir.x) if Vector2(dir.x, dir.z).length_squared() > 0.0001 else 0.0
	if kind == 1:
		ang += randf_range(-0.35, 0.35)   # (an axe chops at whatever slant it lands)
	var zs := 1.0 + (ang + PI) / TAU
	f.scale = Vector3(size * 0.5, size * 0.5, zs)
	var old: Tween = f.get_meta("tw") if f.has_meta("tw") else null
	if old and old.is_valid():
		old.kill()
	var tw := f.create_tween()
	f.set_meta("tw", tw)
	tw.tween_property(f, "scale", Vector3(size, size, zs), 0.04).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.2)   # (v641: 0.12, gone before most stills caught it)
	tw.tween_property(f, "scale", Vector3(size * 1.12, size * 0.04, zs), 0.08).set_ease(Tween.EASE_IN)
	tw.tween_callback(f.hide)


const HERO_MARK_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform int kind = 0;
uniform vec4 col : source_color = vec4(1.0, 0.85, 0.35, 1.0);
varying vec2 q;
void vertex() {
	float ang = (length(MODEL_MATRIX[2].xyz) - 1.0) * 6.2831853 - 3.14159265;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	vec2 p = VERTEX.xy * 2.0;
	float c = cos(ang);
	float s = sin(ang);
	q = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);   // x along the way the shot flew
}
// distance to a segment from a to b
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}
// a blade stroke from a to b, widest in the middle, sharp at both ends: < 0 inside
float stroke(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ba = b - a;
	float h = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0);
	return seg(p, a, b) - w * sqrt(max(4.0 * h * (1.0 - h), 0.0));
}
void fragment() {
	float d = 1.0;     // signed distance to the shape's edge (< 0 inside)
	float core = 0.0;  // how white-hot here
	if (kind == 0) {
		// the Knight: one curved sword cut across the shot's path, bowed forward
		vec2 p = vec2(q.y, q.x);
		float r = length(p - vec2(0.0, -1.15));
		float along = clamp(p.x / 0.92, -1.0, 1.0);
		float w = 0.15 * (1.0 - along * along);
		d = max(abs(r - 1.3) - w, abs(p.x) - 0.92);
		core = 1.0 - smoothstep(0.0, w * 0.7 + 0.001, abs(r - 1.3 - 0.03));
	} else if (kind == 1) {
		// the Barbarian: two heavy chops crossed
		float a1 = stroke(q, vec2(-0.82, -0.62), vec2(0.82, 0.62), 0.17);
		float a2 = stroke(q, vec2(-0.7, 0.78), vec2(0.7, -0.78), 0.14);
		d = min(a1, a2);
		core = 1.0 - smoothstep(-0.09, -0.02, min(a1, a2));
	} else if (kind == 2) {
		// the Mage: a bloom of fire, six flame tongues licking out (v613, review of 609 fix 1:
		// the four-point star in a thin ring read as a reticle sticker)
		float a = atan(q.y, q.x);
		float r = length(q);
		float tongue = 0.42 + 0.5 * pow(abs(cos(a * 3.0)), 3.0) + 0.05 * sin(a * 11.0);
		d = r - tongue;
		core = 1.0 - smoothstep(0.0, 0.62, r / max(tongue, 0.01));
	} else if (kind == 4) {
		// the Chain Warden (Dec 20, he shared the Barbarian's crossed chops): two iron links
		// bitten into the foe along the chain's line, the near one seen flat, the far one on edge
		vec2 p1 = (q - vec2(-0.36, 0.0)) / vec2(0.6, 0.38);
		vec2 p2 = (q - vec2(0.42, 0.0)) / vec2(0.56, 0.2);
		float l1 = abs(length(p1) - 1.0) * 0.38 - 0.1;
		float l2 = abs(length(p2) - 1.0) * 0.2 - 0.07;
		d = min(l1, l2);
		core = 1.0 - smoothstep(-0.07, -0.015, d);
	} else {
		// the Rogue: a stab along the knife's path with a short glint across it
		float a1 = stroke(q, vec2(-0.98, 0.0), vec2(0.9, 0.0), 0.13);
		float a2 = stroke(q, vec2(0.18, -0.46), vec2(0.18, 0.46), 0.08);
		d = min(a1, a2);
		core = 1.0 - smoothstep(-0.07, -0.015, d);
	}
	float fill = 1.0 - smoothstep(-0.015, 0.005, d);
	float ink = 1.0 - smoothstep(0.05, 0.075, d);
	// (v698, review of 686 fix 3: the heart of the mark is a light tint of the hero's colour,
	// not white, so each hero's hit reads as theirs)
	vec3 c = mix(col.rgb, mix(col.rgb, vec3(1.0, 0.99, 0.95), 0.5), clamp(core, 0.0, 1.0));
	ALBEDO = mix(vec3(0.05, 0.02, 0.05), c, fill);
	ALPHA = ink;
}
"""


static var _impact_quad: QuadMesh
static var _impacts: Array = []   # every hit flash made, shown or waiting
const MAX_IMPACTS := 10
static var _impact_frame := -1
static var _impacts_now := 0


## Version 307, Static Shots: a jagged spark of lightning from `a` to `b`, gone in about a fifth of a second.
static var _zap_box: BoxMesh
static var _zaps_now := 0
static var _zap_frame := -1

static func zap(a: Vector3, b: Vector3, color: Color, glow := Color(0, 0, 0, 0)) -> void:
	var world := Game.world
	if world == null:
		return
	var key := Engine.get_process_frames()
	if key != _zap_frame:
		_zap_frame = key
		_zaps_now = 0
	_zaps_now += 1
	if _zaps_now > 3:
		return
	if _zap_box == null:
		_zap_box = BoxMesh.new()
		_zap_box.size = Vector3.ONE
	var root := Node3D.new()
	world.add_child(root)
	# The outer glow is a deep electric blue drawn normally (not added), so the bolt still
	# shows on the bright sandy and icy floors; the white core is added on top.
	var deep := Color(color.r * 0.45, color.g * 0.75, color.b, 0.9) if glow.a <= 0.0 else glow   # (Dec 14 fix 5: Stormcaller's strike is yellow)
	var m := U.unlit(deep).duplicate() as StandardMaterial3D
	var core := U.unlit(Color(1, 1, 1, 1.0)).duplicate() as StandardMaterial3D
	core.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var span := b - a
	var side := span.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 0.0001 else Vector3.RIGHT
	var pts: Array[Vector3] = [a]
	var n := 5
	for i in range(1, n):
		pts.append(a.lerp(b, float(i) / n) + side * randf_range(-0.4, 0.4) + Vector3.UP * randf_range(-0.12, 0.12))
	pts.append(b)
	for i in n:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var length := p0.distance_to(p1)
		if length < 0.01:
			continue
		for layer in 2:
			var seg := MeshInstance3D.new()
			seg.mesh = _zap_box
			seg.material_override = m if layer == 0 else core
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(seg)
			var mid := (p0 + p1) * 0.5
			var up := Vector3.UP if absf((p1 - p0).normalized().y) < 0.95 else Vector3.RIGHT
			seg.look_at_from_position(mid, p1, up)
			var w := 0.17 if layer == 0 else 0.06
			seg.scale = Vector3(w, w, length)
	impact(b, color, 1.1)
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.14).set_delay(0.08)
	tw.tween_property(core, "albedo_color:a", 0.0, 0.12).set_delay(0.06)
	tw.chain().tween_callback(root.queue_free)


## Version 525 (review of 519, fix 2): a skeleton dragged into the Whirlwind leaves a flat
## stream of light on the floor from where it stood towards the spin, fading in `life` s.
static var _streak_box: BoxMesh
static var _streaks_now := 0
static var _streak_frame := -1

static func drag_streak(from: Vector3, to: Vector3, color: Color, life := 0.35) -> void:
	var world := Game.world
	if world == null:
		return
	var key := Engine.get_process_frames()
	if key != _streak_frame:
		_streak_frame = key
		_streaks_now = 0
	_streaks_now += 1
	if _streaks_now > 8:
		return
	var span := to - from
	span.y = 0.0
	var length := span.length() - 1.2   # (stops short of the spin's blades)
	if length < 0.4:
		return
	if _streak_box == null:
		_streak_box = BoxMesh.new()
		_streak_box.size = Vector3.ONE
	var root := Node3D.new()
	world.add_child(root)
	var dir := span.normalized()
	var mid := from + dir * length * 0.5
	mid.y = 0.14
	var mats: Array[StandardMaterial3D] = []
	for layer in 2:
		var m := U.unlit(Color(color.r, color.g, color.b, 0.75) if layer == 0 else Color(1, 1, 1, 0.8)).duplicate() as StandardMaterial3D
		var seg := MeshInstance3D.new()
		seg.mesh = _streak_box
		seg.material_override = m
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(seg)
		seg.look_at_from_position(mid + Vector3.UP * 0.01 * layer, mid + Vector3.UP * 0.01 * layer + dir, Vector3.UP)
		var w := 0.34 if layer == 0 else 0.1
		seg.scale = Vector3(w, 0.03, length)
		mats.append(m)
	var tw := root.create_tween().set_parallel(true)
	for m in mats:
		tw.tween_property(m, "albedo_color:a", 0.0, life).set_delay(life * 0.3)
	tw.chain().tween_callback(root.queue_free)


## A glowing after-image left behind by the dash.
static func trail(pos: Vector3, color: Color) -> void:
	_burst(pos, 6, color, 1.2, 0.6, 0.35, 0.0)


static var _rings := {}


## A ring of light that rushes outwards (the finishing blow of a room).
static func shockwave(pos: Vector3, color: Color, radius := 6.0, life := 0.6) -> void:
	var world := Game.world
	if world == null:
		return
	Hero.show_through(pos, radius * 0.5, life + 0.3)   # (round-6 fix 3)
	# Screen shake Off also calms the big rings (accessibility review 6: reduce motion).
	radius *= lerpf(0.6, 1.0, minf(1.0, Game.shake_scale / 0.35))
	var ring := MeshInstance3D.new()
	# A crisp ring: thin (about 40 cm across at full size, however wide it grows), so it
	# never turns into a haze over the room. One mesh per ring thickness, shared by every
	# ring of that size (there are only a handful).
	var inner := snappedf(1.0 - minf(0.15, 0.4 / maxf(radius, 0.1)), 0.01)
	if not _rings.has(inner):
		var torus := TorusMesh.new()
		torus.inner_radius = inner
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 6
		_rings[inner] = torus
	ring.mesh = _rings[inner]
	# Its own material (the shared one from U.unlit used to be faded to nothing by the
	# first ring, so later rings of the same colour never showed). Drawn over the floor,
	# not added to it, so a gold ring stays gold on a bright floor.
	var m := U.unlit(Color(color.r, color.g, color.b, 0.85)).duplicate() as StandardMaterial3D
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ring)
	ring.global_position = pos + Vector3.UP * 0.3
	ring.scale = Vector3(0.3, 0.3, 0.3)
	var tw := ring.create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(ring.queue_free)



## Version 386 (visual review of v383, fix 5: hits and specials with punch). Shield Slam and
## Whirlwind were one thin see-through ring that vanished on the orange and sand floors. A
## special's wave is now a thick band in the hero's own colour that rushes out over the floor,
## white on its leading edge with a thin dark line in front of it, so it reads on any floor.
const SLAM_WAVE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float t = 0.0;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float e = 1.0 - pow(1.0 - t, 2.6);
	float front = mix(0.1, 0.97, e);
	float thick = mix(0.14, 0.36, e);
	float x = (front - r) / thick;   // 0 on the leading edge, 1 at the back of the band
	float band = step(0.0, x) * (1.0 - smoothstep(0.3, 1.0, x));
	float lead = 1.0 - smoothstep(0.0, 0.16, abs(x - 0.06));
	float ink = (1.0 - smoothstep(0.0, 0.07, abs(x + 0.07))) * (1.0 - band);
	float body = band * (0.5 + 0.5 * (1.0 - x));
	float a1 = max(body * 0.92, lead);
	vec3 c = mix(col.rgb, vec3(1.0), lead * 0.7);
	float ai = ink * 0.6;
	float fade = 1.0 - smoothstep(0.6, 1.0, t);
	ALBEDO = mix(vec3(0.05, 0.03, 0.03), c, a1 / max(a1 + ai, 0.001));
	ALPHA = clamp((a1 + ai) * fade, 0.0, 1.0);
}
"""
## Cracks torn into the floor where a special struck: dark jagged lines out from the middle,
## glowing in `glow` while fresh, then cooling and fading (Shield Slam, Whirlwind, Meteor).
const FLOOR_CRACKS := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float burn = 0.0;
float h(float n) { return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float n = 9.0;
	float k = a * n + h(0.0);
	float id = floor(k);
	float len = 0.5 + 0.45 * h(id + 1.0);
	// a zigzag, not a wave: cracks break in straight bits (smooth waves read as hairs)
	float zz = abs(fract(r * 6.0 + h(id + 5.0)) - 0.5) - 0.25;
	float wob = zz * (0.22 + 0.12 * h(id + 7.0)) / max(r * 3.0, 0.4);
	float f = fract(k) - 0.5 + wob * smoothstep(0.05, 0.3, r);
	float d = abs(f) * 6.2831853 * r / n;
	float w = mix(0.075, 0.012, clamp(r / len, 0.0, 1.0));
	// (they start out from under the hero's feet: thin cracks right at the body read as legs)
	float line = (1.0 - smoothstep(w * 0.45, w, d)) * step(r, len) * smoothstep(0.2, 0.3, r);
	float pit = burn * (1.0 - smoothstep(0.1, 0.75, r)) * 0.6;
	float hot = (1.0 - smoothstep(0.0, 0.6, t)) * (1.0 - smoothstep(w * 0.1, w * 0.55, d)) * step(r, len);
	// (v564, review of 552 fix 10: "a black soot crater with black cracks covers a third of
	// the floor": the cracks cool to a dim ember of their colour, not black, and are gone
	// sooner, from the outside in)
	vec3 dark = mix(vec3(0.05, 0.03, 0.025), glow.rgb * 0.3, 0.6);
	vec3 c = mix(dark, mix(glow.rgb, vec3(1.0), 0.25), hot);
	float fade = 1.0 - smoothstep(0.35, 0.8, t + r * 0.15);
	ALBEDO = c;
	ALPHA = clamp(max(line * 0.95, pit * 0.75) * fade, 0.0, 1.0);
}
"""
static var _slam_shader: Shader
static var _crack_shader: Shader
## v393 (review v388 fix 6, "each special its own ground mark"): Shield Slam keeps the
## cracks; Whirlwind scuffs a spiral into the floor; a meteor digs a crater with a raised
## rim and a splash of rays.
const FLOOR_SWIRL := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	// four curved scuffs winding out from the feet, thick near the middle
	// (v393 critic: thin, tapered, brown scuffs inside the spin, not black ink strokes)
	float s = fract(a * 4.0 + r * 1.7 + seed);
	float w = mix(0.07, 0.012, smoothstep(0.25, 0.8, r));
	float groove = (1.0 - smoothstep(w * 0.5, w, abs(s - 0.5))) * smoothstep(0.24, 0.34, r) * (1.0 - smoothstep(0.7, 0.8, r));
	float hot = (1.0 - smoothstep(0.0, 0.4, t)) * (1.0 - smoothstep(w * 0.1, w * 0.45, abs(s - 0.5)));
	vec3 c = mix(vec3(0.24, 0.14, 0.08), mix(glow.rgb, vec3(1.0), 0.3), hot);
	ALBEDO = c;
	ALPHA = clamp(groove * 0.7 * (1.0 - smoothstep(0.55, 1.0, t)), 0.0, 1.0);
}
"""
const FLOOR_CRATER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 glow : source_color = vec4(1.0, 0.55, 0.15, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
float h(float n) { return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	// a dark pit, glowing molten at the bottom while fresh
	float pit = 1.0 - smoothstep(0.38, 0.46, r);
	// the raised rim of thrown-up rock, lit on top
	float rim = smoothstep(0.4, 0.47, r) * (1.0 - smoothstep(0.56, 0.66, r));
	// rays of splashed rock out past the rim
	float k = a * 8.0 + h(0.5);
	float id = floor(k);
	float len = 0.78 + 0.2 * h(id);
	float ray = (1.0 - smoothstep(0.1, 0.24, abs(fract(k) - 0.5) * r * 2.4)) * smoothstep(0.6, 0.66, r) * (1.0 - smoothstep(len - 0.1, len, r));
	float hot = (1.0 - smoothstep(0.0, 0.55, t));
	vec3 pitc = mix(vec3(0.05, 0.02, 0.01), mix(glow.rgb, vec3(1.0, 0.9, 0.6), 0.4), hot * (1.0 - smoothstep(0.0, 0.32, r)));
	// the rim lit on its top edge (v393 critic: stronger rim and rays)
	vec3 rimc = mix(vec3(0.42, 0.3, 0.22), vec3(0.75, 0.6, 0.45), smoothstep(0.5, 0.56, r) * (1.0 - smoothstep(0.58, 0.64, r)));
	rimc = mix(rimc, glow.rgb, hot * 0.6);
	vec3 c = pitc * pit + rimc * rim + vec3(0.16, 0.09, 0.05) * ray;
	float al = max(max(pit * 0.92, rim * 0.98), ray * 0.9);
	ALBEDO = c / max(pit + rim + ray, 0.001) * min(pit + rim + ray, 1.0) + vec3(0.0);
	ALPHA = clamp(al * (1.0 - smoothstep(0.7, 1.0, t)), 0.0, 1.0);
}
"""
## v683 (12-critic review of 662, fix 6: "a floor mark lasting 1 s" for the Shadow Volley):
## where her knives struck a skeleton, a star of three knife cuts in the floor, white-hot steel
## for a blink, then dark gashes with a pale lip that fade out.
const FLOOR_CUTS := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 glow : source_color = vec4(0.85, 0.93, 1.0, 1.0);
uniform float t = 0.0;
uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float cut = 0.0;
	float core = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float a = seed * 6.2831853 + fi * 1.0472 + 0.22 * sin(seed * 17.0 + fi * 3.1);
		vec2 dir = vec2(cos(a), sin(a));
		float along = dot(p, dir) - 0.08 * sin(seed * 9.0 + fi);
		float side = abs(dot(p, vec2(-dir.y, dir.x)));
		float len = 0.9 - 0.14 * fi;
		// thick across the middle, a point at each end, like a blade drawn through
		float w = 0.075 * (1.0 - smoothstep(0.0, len, abs(along)));
		float inside = step(abs(along), len);
		cut = max(cut, (1.0 - smoothstep(w * 0.45, w, side)) * inside);
		core = max(core, (1.0 - smoothstep(w * 0.05, w * 0.4, side)) * inside);
	}
	float fresh = 1.0 - smoothstep(0.0, 0.3, t);
	vec3 groove = vec3(0.05, 0.035, 0.07);
	vec3 lip = mix(glow.rgb, vec3(1.0), 0.35);
	vec3 c = mix(mix(lip, groove, core), mix(glow.rgb, vec3(1.0), 0.5), fresh);
	ALBEDO = c;
	ALPHA = clamp(cut * 0.94 * (1.0 - smoothstep(0.6, 1.0, t)), 0.0, 1.0);
}
"""
static var _mark_shaders := {}


static func _floor_fx(code: String, pos: Vector3, radius: float, life: float, params: Dictionary, y := 0.13) -> void:
	var parent: Node3D = Room.current if Room.current else Game.world
	if parent == null:
		return
	if code == SLAM_WAVE and _slam_shader == null:
		_slam_shader = Shader.new()
		_slam_shader.code = SLAM_WAVE
	if code == FLOOR_CRACKS and _crack_shader == null:
		_crack_shader = Shader.new()
		_crack_shader.code = FLOOR_CRACKS
	var m := ShaderMaterial.new()
	m.shader = _slam_shader if code == SLAM_WAVE else _crack_shader
	if code != SLAM_WAVE and code != FLOOR_CRACKS:
		if not _mark_shaders.has(code):
			var sh := Shader.new()
			sh.code = code
			_mark_shaders[code] = sh
		m.shader = _mark_shaders[code]
	for k in params:
		m.set_shader_parameter(k, params[k])
	var q := U.floor_quad(parent, Vector2(2.0, 2.0), m, Vector3.ZERO)
	q.global_position = Vector3(pos.x, y, pos.z)
	q.scale = Vector3(radius, 1.0, radius)
	var tw := q.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("t", v), 0.0, 1.0, life)
	tw.tween_callback(q.queue_free)


## A thick wave in `color` rushing out to `radius` metres.
static func slam_wave(pos: Vector3, color: Color, radius: float, life := 0.5) -> void:
	Hero.show_through(pos, radius * 0.6, life + 0.3)   # (round-6 fix 3)
	radius *= lerpf(0.75, 1.0, minf(1.0, Game.shake_scale / 0.35))   # calmer with Screen shake off
	_floor_fx(SLAM_WAVE, pos, radius * 1.04, life, {"col": color}, 0.15)


## Cracks in the floor, `radius` metres out, glowing in `glow` for a moment. `burn` darkens
## the ground round the middle too (a meteor's scorch).
static func floor_cracks(pos: Vector3, glow: Color, radius: float, life := 1.6, burn := 0.0) -> void:
	_floor_fx(FLOOR_CRACKS, pos, radius, life, {"glow": glow, "seed": randf() * 50.0, "burn": burn}, 0.11)

## Whirlwind's mark (v393): a spiral of scuffs, glowing in `glow` while fresh.
static func floor_swirl(pos: Vector3, glow: Color, radius: float, life := 1.4) -> void:
	_floor_fx(FLOOR_SWIRL, pos, radius, life, {"glow": glow, "seed": randf()}, 0.11)


## The Shadow Volley's mark (v683): a star of knife cuts, `radius` metres out.
static func floor_cuts(pos: Vector3, glow: Color, radius: float, life := 1.4) -> void:
	_floor_fx(FLOOR_CUTS, pos, radius, life, {"glow": glow, "seed": randf()}, 0.12)


## A meteor's mark (v393): a pit with a raised rim and splashed rays, molten while fresh.
static func floor_crater(pos: Vector3, glow: Color, radius: float, life := 2.6) -> void:
	_floor_fx(FLOOR_CRATER, pos, radius, life, {"glow": glow, "seed": randf() * 50.0}, 0.11)


## Slowly drifting embers and dust in the air of a room.
## Drifting motes that give each floor its mood: embers rise, frost flakes fall.
static func ambience(parent: Node3D, half_w: float, half_l: float, amount := 36,
		colors: Array = [Color(1.0, 0.55, 0.2, 0.9), Color(0.7, 0.6, 1.0, 0.35)], fall := false, size := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _shaped("dot")
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.direction = Vector3.DOWN if fall else Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0.12, -0.15, 0.05) if fall else Vector3(0.05, 0.02, 0)
	p.scale_amount_min = 0.1 * size
	p.scale_amount_max = 0.2 * size
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.2, 1))
	curve.add_point(Vector2(0.8, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, colors[0])
	g.set_color(1, colors[1])
	p.color_initial_ramp = g
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(half_w, 1.2, half_l)
	p.position = Vector3(0, 2.6 if fall else 1.4, 0)
	parent.add_child(p)
	return p


static var _wisp_mats := {}
static var _wisp_shader: Shader

## Glowing wisps (since version 136): soft lights that wander slowly through the air of a
## room, each with a faint pool of its colour on the floor below it. All the movement is in
## the shader, and every wisp of a room is one draw for the lights and one for the pools.
static func wisps(parent: Node3D, color: Color, count: int, half_w: float, half_l: float) -> void:
	if count <= 0:
		return
	for pool in [false, true]:
		var key := "%s/%s" % [color.to_html(), pool]
		if not _wisp_mats.has(key):
			if _wisp_shader == null:
				_wisp_shader = Shader.new()
				_wisp_shader.code = WISP_CODE
			var m := ShaderMaterial.new()
			m.shader = _wisp_shader
			m.set_shader_parameter("tint", color)
			m.set_shader_parameter("pool", 1.0 if pool else 0.0)
			m.set_shader_parameter("size", 3.0 if pool else 0.42)   # (v593, review of 582 fix 5: 1.1 m glows were the size of an orb shot and read as slow shots; tiny motes now)
			_wisp_mats[key] = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		if pool:
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE
			mm.mesh = plane
		else:
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			mm.mesh = q
		mm.instance_count = count
		var rng := RandomNumberGenerator.new()
		rng.seed = count * 31 + int(half_w * 10)
		for i in count:
			# Spread out: one in each slice of the room's length, at a random side and height.
			var z := lerpf(-half_l, half_l, (i + 0.5) / count) * 0.75
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-half_w, half_w) * 0.6, rng.randf_range(2.6, 3.2), z)))   # above shot height (was 1.3-1.9 m)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _wisp_mats[key]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 6.0
		parent.add_child(mi)


## A swarm of `count` bats circling their parent at `radius` and `height`, wings beating:
## one MultiMesh, drawn and moved by its shader (BAT_CODE), each bat its own speed and
## phase (instance custom data). The Blood Moon aura, the Queen's swarm, the event title.
static var _bat_shader: Shader


static func bats(color: Color, count: int, radius: float, height: float, size: float, speed := 1.2, edge := Color(0, 0, 0, 0), moth := false) -> MultiMeshInstance3D:
	if _bat_shader == null:
		_bat_shader = Shader.new()
		_bat_shader.code = BAT_CODE
	var m := ShaderMaterial.new()
	m.shader = _bat_shader
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("moth", 1.0 if moth else 0.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		# phase, radius, height, angular speed (every other one the other way round)
		var sp := speed * (0.8 + 0.4 * fmod(i * 0.618, 1.0)) * (1.0 if i % 3 != 2 else -1.0)
		mm.set_instance_custom_data(i, Color(float(i) / count, radius * (0.8 + 0.35 * fmod(i * 0.37, 1.0)), height * (0.7 + 0.6 * fmod(i * 0.53, 1.0)), sp))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius + 2.0
	return mi


## Version 244, the Snow Globe aura: `count` big snowflakes swirling round the hero like the
## snow in a shaken globe, each spinning as it rides round and bobs up and down (one quad
## each, drawn by FLAKE_CODE; `edge` is the line round each flake).
static var _flake_shader: Shader
static func flakes(color: Color, count: int, radius: float, height: float, size: float, speed := 1.0, edge := Color(0.4, 0.6, 1.0)) -> MultiMeshInstance3D:
	if _flake_shader == null:
		_flake_shader = Shader.new()
		_flake_shader.code = FLAKE_CODE
	var m := ShaderMaterial.new()
	m.shader = _flake_shader
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("edge", edge)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		var sp := speed * (0.75 + 0.5 * fmod(i * 0.618, 1.0))
		mm.set_instance_custom_data(i, Color(float(i) / count, radius * (0.75 + 0.4 * fmod(i * 0.37, 1.0)), height * (0.5 + 0.9 * fmod(i * 0.53, 1.0)), sp))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius + 2.0
	return mi


## Version 244, the Polar Night aura: `count` curtains of the northern lights hanging round
## the hero, `top` colour above `foot`, drifting slowly round (CURTAIN_CODE). Each turns to
## face the camera round the upright, so from above they show as folds of light.
static var _curtain_shader: Shader
static func curtains(foot: Color, top: Color, count: int, radius: float, height: float) -> MultiMeshInstance3D:
	if _curtain_shader == null:
		_curtain_shader = Shader.new()
		_curtain_shader.code = CURTAIN_CODE
	var m := ShaderMaterial.new()
	m.shader = _curtain_shader
	m.set_shader_parameter("foot", foot)
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("tall", height)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(float(i) / count, radius * (0.9 + 0.2 * fmod(i * 0.37, 1.0)), 0.55 + 0.35 * fmod(i * 0.53, 1.0), 0.18 * (1.0 if i % 2 == 0 else -0.7)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius + height + 2.0
	return mi


## Version 252, the Nightlord aura: `count` curved shadow daggers circling the hero at
## `radius` and `height`, each pointing the way it flies and edged in `edge`, with two fading
## ghosts of itself behind (BLADE_CODE). One MultiMesh.
static var _blade_shader: Shader
static func blades(body: Color, edge: Color, count: int, radius: float, height: float, size: float, speed := 2.4) -> MultiMeshInstance3D:
	if _blade_shader == null:
		_blade_shader = Shader.new()
		_blade_shader.code = BLADE_CODE
	var m := ShaderMaterial.new()
	m.shader = _blade_shader
	m.set_shader_parameter("tint", body)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("size", size)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count * 3
	for i in count * 3:
		var b := i % count
		var ghost := i / count   # 0 the blade, 1 and 2 its fading ghosts
		mm.set_instance_transform(i, Transform3D())
		# phase, radius, height + ghost * 10 (read back in the shader), angular speed
		mm.set_instance_custom_data(i, Color(float(b) / count, radius, height + 0.12 * (b % 2) + ghost * 10.0, speed))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius + 2.0
	return mi


## Version 252, the Lionheart aura: a lion's mane of light, two layers of flame tongues
## (`root` colour at the hero, `tip` at their points) round the hero's head, always facing
## the camera and set back behind the hero so the hero stands in front of it (MANE_CODE).
static var _mane_shader: Shader
static func mane(tip: Color, root: Color, radius: float, height: float, power := 1.0) -> MeshInstance3D:
	if _mane_shader == null:
		_mane_shader = Shader.new()
		_mane_shader.code = MANE_CODE
	var m := ShaderMaterial.new()
	m.shader = _mane_shader
	m.set_shader_parameter("tip", tip)
	m.set_shader_parameter("root", root)
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("power", power)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius * 2.0 + height + 2.0
	return mi


## Version 252, the Worldbreaker aura: `count` bolts of lightning, each leaping from the
## hero (`rise` above its parent) to strike the floor (`drop` below it) up to `reach` out,
## a few times a second each and somewhere new each time, forking on the way (BOLT_CODE).
static var _bolt_shader: Shader
static func lightning(core: Color, glow: Color, fork: Color, count: int, reach: float, drop: float, rise: float, width: float, rate := 1.0) -> MultiMeshInstance3D:
	if _bolt_shader == null:
		_bolt_shader = Shader.new()
		_bolt_shader.code = BOLT_CODE
	var m := ShaderMaterial.new()
	m.shader = _bolt_shader
	m.set_shader_parameter("core", core)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("fork", fork)
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("drop", drop)
	m.set_shader_parameter("rise", rise)
	m.set_shader_parameter("width", width)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(float(i) / count, 0.0, 0.0, (1.7 + 0.45 * i) * rate))   # own offset, strikes a second (Dec 14 fix 5: `rate`, Stormcaller's slower strikes)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = reach + 2.0
	return mi


## Version 252, the Starsage aura: two thin rings tilted different ways round the hero,
## turning slowly round them like the paths of planets, with `star` coloured stars running
## along them (ORBIT_CODE, ORBIT_STAR_CODE). Two ring meshes and one MultiMesh.
const ORBITS := [[0.55, 0.32, 1.0], [-0.75, -0.24, 1.28]]   # tilt, turn speed, radius (x radius)
static var _orbit_shader: Shader
static var _orbit_star_shader: Shader
## Version 254, the Bone Chain aura (the Bone Road's last prize): `count` bone vertebrae linked
## in a ring of `radius` round the hero at `height`, turning, each `size` across (CHAIN_CODE).
## Its "lit" (0-1) burns that much of the chain, gold and then red-hot like the Bone Chain on
## the screen; "demo" 1 lights it link by link on its own. One MultiMesh, its own material.
static var _chain_shader: Shader
static func bone_chain(radius: float, height: float, size: float, count: int) -> MultiMeshInstance3D:
	if _chain_shader == null:
		_chain_shader = Shader.new()
		_chain_shader.code = CHAIN_CODE
	var m := ShaderMaterial.new()
	m.shader = _chain_shader
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("count", float(count))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(float(i), 0.0, 0.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius + 2.0
	return mi


## v729: the Warden's level-20 aura, two rings of chain links turning round him (a 3D link
## each, placed and turned by the shader, so the rings cost two draws and no script).
const GAOL_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 ink : source_color;
uniform float radius = 0.95;
uniform float height = 0.9;
uniform float count = 18.0;
uniform float speed = 0.6;
uniform float power = 1.0;
void vertex() {
	float i = INSTANCE_CUSTOM.r;
	float a = i / count * 6.2831853 + TIME * speed;
	vec3 v = VERTEX;
	// every other link turned a quarter round the chain's line (its local z)
	if (mod(i, 2.0) > 0.5) { v = vec3(v.y, -v.x, v.z); }
	vec3 t = vec3(-sin(a), 0.0, cos(a));   // along the ring
	vec3 n = vec3(cos(a), 0.0, sin(a));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 w = n * v.x + up * v.y + t * v.z;
	VERTEX = w + n * radius + up * (height + 0.08 * sin(a * 3.0 + TIME * 2.0));
	NORMAL = normalize(n * NORMAL.x + up * NORMAL.y + t * NORMAL.z);
}
void fragment() {
	ALBEDO = vec3(0.3, 0.32, 0.36);
	METALLIC = 0.8;
	ROUGHNESS = 0.35;
	EMISSION = ink.rgb * (0.6 + 0.6 * pow(0.5 + 0.5 * sin(TIME * 3.0), 3.0)) * power;
}
"""
static var _gaol_shader: Shader

static func gaol(ink: Color, radius: float, power := 1.0) -> Node3D:
	if _gaol_shader == null:
		_gaol_shader = Shader.new()
		_gaol_shader.code = GAOL_CODE
	var root := Node3D.new()
	var link := TorusMesh.new()
	link.inner_radius = 0.05
	link.outer_radius = 0.11
	link.rings = 10
	link.ring_segments = 5
	for k in 2:
		var count := 18 if k == 0 else 14
		var m := ShaderMaterial.new()
		m.shader = _gaol_shader
		m.set_shader_parameter("ink", ink)
		# (Dec 9 cosmetic look-over fix 3: the upper ring ran at 1.35, right across the
		# Warden's face on the Style stage; now a waist ring and a wider one at the knees)
		m.set_shader_parameter("radius", radius * (1.0 if k == 0 else 1.12))
		m.set_shader_parameter("height", 0.75 if k == 0 else 0.32)
		m.set_shader_parameter("count", float(count))
		m.set_shader_parameter("speed", 0.7 if k == 0 else -0.95)
		m.set_shader_parameter("power", power)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = link
		mm.instance_count = count
		for i in count:
			mm.set_instance_transform(i, Transform3D())   # (the shader places and turns each link)
			mm.set_instance_custom_data(i, Color(float(i), 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = radius + 2.0
		root.add_child(mi)
	return root


static func orrery(ring: Color, star: Color, radius: float, size: float, power := 1.0) -> Node3D:
	if _orbit_shader == null:
		_orbit_shader = Shader.new()
		_orbit_shader.code = ORBIT_CODE
		_orbit_star_shader = Shader.new()
		_orbit_star_shader.code = ORBIT_STAR_CODE
	var root := Node3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.97
	t.outer_radius = 1.03
	t.rings = 64
	t.ring_segments = 6
	for o: Array in ORBITS:
		var m := ShaderMaterial.new()
		m.shader = _orbit_shader
		m.set_shader_parameter("col", Color(ring, 0.8 * power))
		m.set_shader_parameter("orbit", Vector3(o[0], o[1], o[2] * radius))
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = radius * 1.5 + 2.0
		root.add_child(mi)
	var sm := ShaderMaterial.new()
	sm.shader = _orbit_star_shader
	sm.set_shader_parameter("tint", star)
	sm.set_shader_parameter("size", size)
	sm.set_shader_parameter("orbit0", Vector3(ORBITS[0][0], ORBITS[0][1], ORBITS[0][2] * radius))
	sm.set_shader_parameter("orbit1", Vector3(ORBITS[1][0], ORBITS[1][1], ORBITS[1][2] * radius))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = 6
	for i in 6:
		mm.set_instance_transform(i, Transform3D())
		var which := i % 2
		# phase round its ring, which ring, speed along it, how big
		mm.set_instance_custom_data(i, Color(float(i / 2) / 3.0 + 0.17 * which, float(which), 1.25 if which == 0 else -0.95, 1.0 if i < 2 else 0.7))
	var smi := MultiMeshInstance3D.new()
	smi.multimesh = mm
	smi.material_override = sm
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smi.extra_cull_margin = radius * 1.5 + 2.0
	root.add_child(smi)
	return root


const BLADE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.14, 0.06, 0.28, 1.0);
uniform vec4 edge : source_color = vec4(0.9, 0.9, 1.0, 1.0);
uniform float size = 0.5;
varying vec2 dir2;
varying float glint;
varying float ghost;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	ghost = floor(c.z / 10.0);
	float h = c.z - ghost * 10.0;
	float ang = TIME * c.w + c.x * 6.2831853 - ghost * 0.2 * sign(c.w);
	float r = c.y * (1.0 + 0.08 * sin(TIME * 1.7 + c.x * 9.0));
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(ang) * r, h + 0.1 * sin(TIME * 2.1 + c.x * 7.0), sin(ang) * r);
	// the way it flies, as the camera sees it: the blade points along it
	vec3 tng = vec3(-sin(ang), 0.0, cos(ang)) * sign(c.w);
	vec2 s = (VIEW_MATRIX * vec4(tng, 0.0)).xy;
	dir2 = length(s) > 0.0001 ? normalize(s) : vec2(1.0, 0.0);
	glint = pow(0.5 + 0.5 * sin(TIME * 3.0 + c.x * 13.0), 8.0);
	vec2 v = VERTEX.xy * (1.0 - 0.12 * ghost);
	vec3 w = at + (INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
// A curved dagger pointing along +x: the point at x = 0.95, a cross-guard and grip behind.
float blade(vec2 q, float g) {
	float x = q.x;
	float cy = 0.22 * (x - 0.2) * (x - 0.2) - 0.1;
	float t = clamp((x + 0.35) / 1.3, 0.0, 1.0);
	float hw = 0.19 * (1.0 - t * t) + g;
	float body = (1.0 - smoothstep(hw - 0.025, hw, abs(q.y - cy))) * step(-0.35 - g, x) * step(x, 0.95 + g);
	float guard = step(abs(x + 0.4), 0.045 + g) * step(abs(q.y), 0.22 + g);
	float grip = step(-0.72 - g, x) * step(x, -0.4) * step(abs(q.y), 0.045 + g);
	return max(body, max(guard, grip));
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	vec2 q = vec2(dot(p, dir2), dot(p, vec2(-dir2.y, dir2.x)));
	float outer = blade(q, 0.05);
	if (outer < 0.05) { discard; }
	float inner = blade(q, 0.0);
	if (ghost > 0.5) {
		// the ghosts: only the silver edge's light, fading
		ALBEDO = edge.rgb;
		ALPHA = outer * (ghost > 1.5 ? 0.18 : 0.38);
	} else {
		float shine = smoothstep(0.45, 0.95, q.x) * glint;
		ALBEDO = mix(edge.rgb * 1.25, tint.rgb + edge.rgb * 0.1, inner) + edge.rgb * shine * 0.8;
		ALPHA = outer;
	}
}
"""


## Version 607 (12-critic review of 598, fix 9: "the aura tab is 5 near-identical tiles: the
## same pose with a faint purple, green, pink, cyan or violet column"; "give each hero-only
## aura its own shape: Venom dripping, Shadow King circling"): every Mastery aura under
## level 20 carries a charm, a small shape of its own that moves its own way round the hero
## (CHARM_CODE): the Rogue's crescent moons, venom drops, crown of spikes and rising
## feathers; the Knight's suns, rising stars, standing swords and shields; the Barbarian's
## flames, falling bolts, spinning axes and rising whirls; the Mage's stars, ice shards,
## runes and watching eyes. One MultiMesh each, one shader for all of them.
const CHARM_FORMS := ["drop", "crescent", "spike", "feather", "sun", "star4", "sword", "shield", "flame", "bolt", "axe", "swirl", "star5", "shard", "rune", "eye", "link", "key", "padlock", "hook"]
const CHARM_MOVES := ["orbit", "fall", "rise", "stand", "halo"]   # (759 review fix 3: halo, AuraThings)
static var _charm_shader: Shader


## A charm (`c` from hero_style.gd AURAS: form, move, n, r, h, s, v and spin, tilt, rock),
## in the aura's two colours; `scale` grows it for a run's far camera.
static func charm(c: Dictionary, ink: Color, ink2: Color, scale := 1.0) -> MultiMeshInstance3D:
	if _charm_shader == null:
		_charm_shader = Shader.new()
		_charm_shader.code = CHARM_CODE
	var m := ShaderMaterial.new()
	m.shader = _charm_shader
	m.set_shader_parameter("ink", Color(ink, 1.0))
	m.set_shader_parameter("ink2", Color(ink2, 1.0))
	m.set_shader_parameter("size", float(c.get("s", 0.3)) * scale)
	m.set_shader_parameter("form", maxi(0, CHARM_FORMS.find(str(c.get("form", "star4")))))
	m.set_shader_parameter("move", maxi(0, CHARM_MOVES.find(str(c.get("move", "orbit")))))
	m.set_shader_parameter("spin", float(c.get("spin", 0.0)))
	m.set_shader_parameter("tilt", float(c.get("tilt", 0.0)))
	m.set_shader_parameter("rock", float(c.get("rock", 0.0)))
	# (759 review fix 3: a halo seen from the fight camera, far above, sits behind the head and
	# was hidden by it: in a run it stands higher and further back, "run_lift")
	m.set_shader_parameter("halo_lift", float(c.get("run_lift", 0.0)) if scale > 1.0 else 0.0)
	var tex := AuraThings.pic(c)
	if tex != null:
		m.set_shader_parameter("pic", tex)
		m.set_shader_parameter("use_pic", true)
		var pk := tex.resource_path.get_file().get_basename()
		m.set_shader_parameter("pic_k", minf(float(AuraThings.PIC_K.get(pk, 1.0)) * 1.15, 1.0))
		m.set_shader_parameter("pic_roll", float(AuraThings.PIC_ROLL.get(pk, 0.0)))
	var n := int(c.get("n", 5))
	var radius := float(c.get("r", 0.85)) * sqrt(scale)
	var height := float(c.get("h", 1.0))
	var speed := float(c.get("v", 1.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D())
		# phase, radius, height, speed (a little different for each, so they never march)
		var jitter := fmod(i * 0.618, 1.0)
		mm.set_instance_custom_data(i, Color(float(i) / n, radius * (0.92 + 0.16 * jitter),
				height * (0.94 + 0.12 * fmod(i * 0.37, 1.0)), speed * (0.9 + 0.2 * jitter)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = radius + height + 2.0
	mi.name = "Charm"
	return mi


## A Master aura's trail of light (motif) with its charm, if it has one: what a hero on a
## stage, in a run or in a Bone Drop wears.
## `things` (v713, on a stage): the charm, or the look's own things, as solid objects
## (AuraThings) instead of the flat charm, and half the sparkles under them.
static func aura_motif(aura: Dictionary, size := 1.0, things := false, run := false) -> CPUParticles3D:
	var p := motif(str(aura.get("motif", "wisps")), aura.get("spark", Color.WHITE), size)
	if things and AuraThings.has_things(aura):
		var th := AuraThings.make(aura, size, run)   # (Dec 13 fix 2: in a run too, sized for its camera)
		th.position = -p.position   # (counted from the feet, as the charm is)
		p.add_child(th)
		p.amount = maxi(4, p.amount / 2)
	elif aura.has("charm") and not (aura.charm as Dictionary).is_empty():   # (Dec 14 fix 5: an empty charm = a piece instead, PrizePiece)
		var ink: Color = aura.get("ink", Color.WHITE)
		# (Dec 9 look-over fix 3: 1.1 in a run, a few pixels from the fight camera; the
		# critics found every aura "the same faint haze" in fights)
		var ch := charm(aura.charm, ink, aura.get("ink2", aura.get("spark", ink)), 1.5 if size > 1.2 else 1.0)
		ch.position = -p.position   # (the motif's emitter stands a little off the floor; the charm counts from the feet)
		p.add_child(ch)
	return p


const CHARM_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 ink2 : source_color = vec4(1.0);
uniform float size = 0.3;
uniform int form = 0;
uniform int move = 0;
uniform float spin = 0.0;
uniform float tilt = 0.0;
uniform float rock = 0.0;
uniform float halo_lift = 0.0;
uniform sampler2D pic : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_pic = false;
uniform float pic_k = 1.0;
uniform float pic_roll = 0.0;
varying float fade;
varying float turn;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float ph = c.x * 6.2831853;
	vec3 at;
	float k = 1.0;
	fade = 1.0;
	if (move == 1) {
		// fall: from shoulder height to the floor, again and again, a little further round each time
		float t = TIME * abs(c.w) * 0.5 + c.x * 1.7;
		float life = fract(t);
		float a = ph + 0.9 * floor(t);
		at = vec3(cos(a) * c.y, 0.05 + c.z * (1.0 - life * life), sin(a) * c.y);
		fade = smoothstep(0.0, 0.12, life) * (1.0 - smoothstep(0.82, 1.0, life));
	} else if (move == 2) {
		// rise: spiralling up off the floor and fading
		float life = fract(TIME * abs(c.w) * 0.35 + c.x);
		float a = ph + life * 3.0 * sign(c.w);
		float r = c.y * (1.0 + 0.25 * life);
		at = vec3(cos(a) * r, 0.1 + c.z * life, sin(a) * r);
		fade = sin(3.14159 * life);
		k = 0.6 + 0.5 * sin(3.14159 * life);
	} else if (move == 3) {
		// stand: a ring round the hero, breathing
		at = vec3(cos(ph) * c.y, c.z + 0.06 * sin(TIME * 2.0 + ph * 3.0), sin(ph) * c.y);
		k = 1.0 + 0.12 * sin(TIME * abs(c.w) * 3.0 + ph * 5.0);
	} else if (move == 4) {
		// halo: an upright ring behind the head, facing the camera (AuraThings.HALO_BACK)
		vec3 tc = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
		tc.y = 0.0;
		tc = length(tc) > 0.001 ? normalize(tc) : vec3(0.0, 0.0, 1.0);
		vec3 right = cross(vec3(0.0, 1.0, 0.0), tc);
		float a = TIME * c.w * 0.25 + ph;
		at = vec3(0.0, c.z + halo_lift, 0.0) - tc * (0.34 + halo_lift * 0.6) + (right * cos(a) + vec3(0.0, 1.0, 0.0) * sin(a)) * c.y;
		k = 1.0 + 0.06 * sin(TIME * 2.0 + ph * 3.0);
	} else {
		// orbit
		float a = TIME * c.w + ph;
		at = vec3(cos(a) * c.y, c.z + 0.1 * sin(TIME * 1.9 + ph * 3.0), sin(a) * c.y);
	}
	turn = tilt + TIME * spin * 6.2831853 * sign(c.w) + rock * sin(TIME * 2.0 + ph);
	vec3 w = MODEL_MATRIX[3].xyz + at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size * k;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
float sdseg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}
float sdbox(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}
float spikes(vec2 p, float n, float r0, float r1, float sharp) {
	float a = atan(p.y, p.x);
	return length(p) - mix(r0, r1, pow(abs(cos(a * n * 0.5)), sharp));
}
float tongue(vec2 q) {
	float d1 = length(q - vec2(0.0, -0.32)) - 0.44;
	float d2 = (q.y > -0.32 && q.y < 0.9) ? (abs(q.x) - 0.44 * (0.9 - q.y) / 1.22) * 0.8 : 9.0;
	return min(d1, d2);
}
float shape(vec2 p) {
	if (form == 0) {   // a drop, its round end down
		return tongue(p);
	} else if (form == 1) {   // a crescent moon
		return max(length(p) - 0.82, -(length(p - vec2(0.36, 0.2)) - 0.66));
	} else if (form == 2) {   // a crown's spike on a jewel
		float t = (p.y > -0.7 && p.y < 0.92) ? (abs(p.x) - 0.42 * (0.92 - p.y) / 1.62) * 0.85 : 9.0;
		return min(t, length(p - vec2(0.0, -0.58)) - 0.27);
	} else if (form == 3) {   // a feather, slanted, with its quill
		vec2 q = vec2(p.x * 0.94 - p.y * 0.34, p.x * 0.34 + p.y * 0.94);
		float d = (length(q / vec2(0.34, 0.82)) - 1.0) * 0.34;
		return min(d, sdseg(q, vec2(0.0, -0.95), vec2(0.0, -0.6)) - 0.05);
	} else if (form == 4) {   // a sun
		return min(length(p) - 0.46, spikes(p, 8.0, 0.4, 0.96, 14.0));
	} else if (form == 5) {   // a four-pointed star
		return spikes(p, 4.0, 0.2, 0.96, 8.0);
	} else if (form == 6) {   // a sword, its point up
		float blade = max(sdbox(p - vec2(0.0, 0.24), vec2(0.12, 0.6)), p.y - 0.96 + abs(p.x) * 2.2);
		float guard = sdbox(p - vec2(0.0, -0.4), vec2(0.38, 0.065));
		float grip = sdbox(p - vec2(0.0, -0.62), vec2(0.055, 0.17));
		return min(min(blade, guard), min(grip, length(p - vec2(0.0, -0.84)) - 0.1));
	} else if (form == 7) {   // a heater shield
		float v = max(length(p - vec2(-0.36, 0.28)) - 0.98, length(p - vec2(0.36, 0.28)) - 0.98);
		return max(v, max(p.y - 0.74, abs(p.x) - 0.64));
	} else if (form == 8) {   // a flame, flickering
		return tongue(vec2(p.x + 0.13 * sin(p.y * 5.0 + TIME * 9.0) * (p.y + 0.6), -p.y));
	} else if (form == 9) {   // a lightning bolt
		float d = sdseg(p, vec2(-0.3, 0.9), vec2(0.2, 0.12));
		d = min(d, sdseg(p, vec2(0.2, 0.12), vec2(-0.18, 0.0)));
		d = min(d, sdseg(p, vec2(-0.18, 0.0), vec2(0.3, -0.9)));
		return d - 0.12;
	} else if (form == 10) {   // a double-bladed axe
		vec2 q = vec2(abs(p.x), p.y);
		float head = max(length(q - vec2(0.1, 0.42)) - 0.5, 0.07 - q.x);
		head = max(head, -(length(q - vec2(0.86, 0.42)) - 0.3));
		return min(head, sdbox(p - vec2(0.0, -0.05), vec2(0.065, 0.92)));
	} else if (form == 11) {   // a whirl: two spiral arms
		float a = atan(p.y, p.x);
		float r = length(p);
		float arm = (abs(fract(a / 6.2831853 * 2.0 + r * 1.4) - 0.5) - 0.17) * 0.55;
		return max(arm, max(r - 0.95, 0.1 - r));
	} else if (form == 12) {   // a five-pointed star, a point up
		float a = atan(p.x, p.y);
		return length(p) - mix(0.4, 0.96, pow(0.5 + 0.5 * cos(a * 5.0), 3.0));
	} else if (form == 13) {   // an ice shard
		return (abs(p.x) / 0.42 + abs(p.y) / 0.96 - 1.0) * 0.38;
	} else if (form == 14) {   // a rune in a ring
		float ring = abs(length(p) - 0.74) - 0.085;
		float g = min(sdseg(p, vec2(0.0, -0.45), vec2(0.0, 0.45)), min(sdseg(p, vec2(0.0, 0.45), vec2(-0.32, 0.12)), sdseg(p, vec2(0.0, 0.05), vec2(0.32, -0.25))));
		return min(ring, g - 0.075);
	}
	if (form == 16) {   // v729, the Warden's: a chain link, an open oval
		return abs(length(p / vec2(0.55, 0.92)) - 1.0) * 0.5 - 0.085;
	} else if (form == 17) {   // a jailer's key, its bow up
		float bow = abs(length(p - vec2(0.0, 0.5)) - 0.3) - 0.1;
		float stem = sdbox(p - vec2(0.0, -0.22), vec2(0.075, 0.5));
		float bit = min(sdbox(p - vec2(0.17, -0.62), vec2(0.13, 0.07)), sdbox(p - vec2(0.15, -0.38), vec2(0.1, 0.06)));
		return min(bow, min(stem, bit));
	} else if (form == 18) {   // a padlock
		float body = sdbox(p - vec2(0.0, -0.3), vec2(0.5, 0.42)) - 0.06;
		float shackle = max(abs(length(p - vec2(0.0, 0.22)) - 0.34) - 0.09, -p.y + 0.1);
		shackle = min(shackle, min(sdbox(p - vec2(0.34, 0.12), vec2(0.09, 0.12)), sdbox(p - vec2(-0.34, 0.12), vec2(0.09, 0.12))));
		return max(min(body, shackle), -(length(p - vec2(0.0, -0.26)) - 0.1));
	} else if (form == 19) {   // a grapple hook
		float shank = sdbox(p - vec2(0.0, 0.3), vec2(0.07, 0.58));
		vec2 q = vec2(abs(p.x), p.y);
		float claw = max(abs(length(q - vec2(0.0, -0.18)) - 0.5) - 0.09, q.y + 0.18);
		claw = max(claw, -q.x + 0.02);
		return min(min(shank, claw), length(p - vec2(0.0, 0.92)) - 0.14);
	}
	// an eye
	return max(length(p - vec2(0.0, -0.52)) - 0.9, length(p - vec2(0.0, 0.52)) - 0.9);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * 1.12;
	float cs = cos(turn);
	float sn = sin(turn);
	p = vec2(cs * p.x + sn * p.y, -sn * p.x + cs * p.y);
	if (use_pic) {   // (Dec 9: the painted charm, AuraThings.PICS)
		vec2 r = vec2(cos(pic_roll) * p.x + sin(pic_roll) * p.y, -sin(pic_roll) * p.x + cos(pic_roll) * p.y) / (2.24 * pic_k);
		vec4 t = texture(pic, vec2(r.x + 0.5, 0.5 - r.y));
		if (t.a < 0.02) {
			discard;
		}
		ALBEDO = t.rgb;
		ALPHA = t.a * fade;
	} else {
	float d = shape(p);
	float aa = max(fwidth(d), 0.01);
	float body = 1.0 - smoothstep(-aa, aa, d);
	float rim = 1.0 - smoothstep(-aa, aa, d - 0.08);
	float halo = (1.0 - smoothstep(0.0, 0.26, d)) * 0.32;
	if (rim + halo < 0.01) {
		discard;
	}
	vec3 col = mix(ink.rgb, ink2.rgb, clamp(0.5 - p.y * 0.6, 0.0, 1.0)) * 1.15;
	if (form == 15) {   // the eye's dark pupil, a slit
		col = mix(col, vec3(0.06, 0.02, 0.1), 1.0 - smoothstep(0.0, 0.04, sdbox(p, vec2(0.07, 0.28))));
	}
	if (form == 7) {   // the shield's cross
		col = mix(col, ink2.rgb * 1.25, 1.0 - smoothstep(0.05, 0.09, min(abs(p.x), abs(p.y - 0.16))));
	}
	vec3 dark = ink.rgb * 0.16;
	vec3 c = mix(dark, col, body);
	ALBEDO = mix(ink.rgb, c, rim);
	ALPHA = max(rim, halo) * fade;
	}
}
"""


const MANE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tip : source_color = vec4(1.0, 0.48, 0.08, 1.0);
uniform vec4 root : source_color = vec4(1.0, 0.93, 0.62, 1.0);
uniform float radius = 1.0;
uniform float height = 1.35;
uniform float power = 1.0;
void vertex() {
	// round the head, facing the camera, set back behind the hero
	vec3 at = MODEL_MATRIX[3].xyz + vec3(0.0, height, 0.0) - INV_VIEW_MATRIX[2].xyz * 0.6;
	vec2 v = VERTEX.xy * 2.0 * radius;
	vec3 w = at + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
// One ring of flame tongues: n of them reaching from r0 out to about len (0-1 of the
// quad's half width), each swaying and flickering. x: how much, y: how far out.
vec2 tongues(float r, float a, float n, float len, float off, float sd) {
	float cell = a / 6.2831853 * n + off;
	float id = floor(cell);
	float f = fract(cell) - 0.5;
	float l = len * (0.82 + 0.18 * h1(id + sd)) + 0.05 * sin(TIME * 3.3 + id * 1.9 + sd);
	float r0 = 0.3;
	float t = (r - r0) / (l - r0);
	float sway = 0.2 * sin(TIME * 2.6 + id * 2.3 + r * 7.0) * t;
	float w = 0.5 * (1.0 - t * t);
	float m = step(0.0, t) * step(t, 1.0) * (1.0 - smoothstep(w - 0.14, w, abs(f + sway)));
	return vec2(m, t);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(p);
	float a = atan(p.y, p.x) + 0.1 * sin(TIME * 0.7);
	vec2 back = tongues(r, a, 11.0, 0.98, 0.5, 31.0);   // the long outer tongues
	vec2 front = tongues(r, a, 15.0, 0.74, 0.0, 7.0);   // the shorter, brighter inner ones
	vec3 col = mix(root.rgb, tip.rgb, smoothstep(0.15, 0.95, back.y)) * 0.95;
	float alpha = back.x * 0.75 * (1.0 - 0.5 * smoothstep(0.7, 1.0, back.y));
	vec3 fc = mix(root.rgb * 1.1, tip.rgb, smoothstep(0.3, 1.0, front.y));
	float fa = front.x * (1.0 - 0.4 * smoothstep(0.7, 1.0, front.y));
	col = mix(col, fc, fa);
	alpha = max(alpha, fa);
	float glow = exp(-pow((r - 0.42) / 0.2, 2.0)) * 0.3;
	ALBEDO = col * 1.2 + root.rgb * glow * (1.0 - alpha);
	ALPHA = clamp(alpha + glow, 0.0, 1.0) * power;
}
"""


const BOLT_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 core : source_color = vec4(0.88, 1.0, 1.0, 1.0);
uniform vec4 glow : source_color = vec4(0.3, 0.95, 1.0, 1.0);
uniform vec4 fork : source_color = vec4(0.68, 0.42, 1.0, 1.0);
uniform float reach = 1.3;
uniform float drop = 0.57;
uniform float rise = 0.55;
uniform float width = 0.55;
// (flat: one bolt per instance. Blended between corners, each pixel drew a bolt of its own.)
varying flat float seed;
varying flat float live;
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float k = TIME * c.w + c.x * 5.0;
	float strike = mod(floor(k), 61.0);   // kept small: the hash goes coarse on big numbers
	float ph = fract(k);
	seed = strike * 1.37 + c.x * 17.0;
	// on for the first part of each strike, flickering
	live = (1.0 - smoothstep(0.32, 0.45, ph)) * (0.65 + 0.35 * step(0.5, fract(TIME * 23.0 + c.x * 3.0)));
	float ang = h1(seed) * 6.2831853;
	vec3 d = vec3(cos(ang), 0.0, sin(ang));
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 A = o + vec3(0.0, rise, 0.0) + d * 0.25;
	vec3 B = o + vec3(0.0, 0.03 - drop, 0.0) + d * reach * (0.7 + 0.3 * h1(seed + 3.1));
	vec3 ax = B - A;
	vec3 side = cross(ax, INV_VIEW_MATRIX[2].xyz);
	side = length(side) > 0.0001 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
	vec3 w = (A + B) * 0.5 + ax * VERTEX.x + side * VERTEX.y * width;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
// The bolt's line across the ribbon (-1 to 1) at u along it: jagged, pinned at both ends.
float path(float u, float s) {
	float x = u * 7.0;
	float i = floor(x);
	float f = fract(x);
	float y0 = (h1(s + i) - 0.5) * (i < 0.5 ? 0.0 : 1.0);
	float y1 = (h1(s + i + 1.0) - 0.5) * (i > 5.5 ? 0.0 : 1.0);
	return mix(y0, y1, f) * 0.8;
}
void fragment() {
	if (live < 0.02) { discard; }
	float u = UV.x;
	float y = 1.0 - UV.y * 2.0;
	float d1 = abs(y - path(u, seed * 7.3));
	float side = h1(seed + 5.0) > 0.5 ? 1.0 : -1.0;
	float yf = path(u, seed * 3.1 + 9.0) * 0.5 + max(u - 0.38, 0.0) * 1.1 * side;
	float d2 = abs(y - yf) + (1.0 - step(0.38, u)) * 9.0;
	float main_l = 1.0 - smoothstep(0.06, 0.12, d1);
	float fork_l = (1.0 - smoothstep(0.04, 0.085, d2)) * (1.0 - smoothstep(0.7, 0.9, u));
	float halo = exp(-min(d1, d2) * 6.0) * 0.7;
	float hit = smoothstep(0.84, 1.0, u) * exp(-abs(y) * 2.5) * 0.8;   // the flash where it strikes
	vec3 col = mix(glow.rgb, core.rgb, main_l);
	col = mix(col, mix(fork.rgb, core.rgb, 0.35), fork_l * (1.0 - main_l));
	ALBEDO = col * 1.5 + glow.rgb * hit;
	ALPHA = clamp(max(main_l, fork_l) + halo + hit, 0.0, 1.0) * live;
}
"""


const ORBIT_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(0.25, 1.0, 0.6, 0.8);
uniform vec3 orbit = vec3(0.55, 0.32, 1.0);   // tilt, turn speed, radius
varying float ang;
void vertex() {
	vec3 v = VERTEX;   // a ring of radius 1 lying flat
	ang = atan(v.z, v.x);
	float c = cos(orbit.x);
	float s = sin(orbit.x);
	v = vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
	float pr = TIME * orbit.y;
	v = vec3(v.x * cos(pr) + v.z * sin(pr), v.y, -v.x * sin(pr) + v.z * cos(pr));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + v * orbit.z, 1.0)).xyz;
}
void fragment() {
	// dashes running round it
	float dash = 0.35 + 0.65 * smoothstep(0.25, 0.6, abs(fract(ang / 6.2831853 * 18.0 - TIME * 0.6) - 0.5) * 2.0);
	ALBEDO = col.rgb * 1.3;
	ALPHA = col.a * dash;
}
"""


const CHAIN_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 bone : source_color = vec4(0.9, 0.82, 0.66, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform vec4 fire : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float radius = 0.92;
uniform float height = 0.05;
uniform float size = 0.3;
uniform float count = 14.0;
uniform float lit = 0.0;
uniform float demo = 0.0;
varying vec2 dir2;
varying flat float k;
varying flat float level;
void vertex() {
	float i = INSTANCE_CUSTOM.x;
	float a = i / count * 6.2831853 + TIME * 0.45;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(a) * radius, height + 0.06 * sin(a * 3.0 + TIME * 1.7), sin(a) * radius);
	// the way the chain runs, as the camera sees it: each link lies along it
	vec2 s = (VIEW_MATRIX * vec4(-sin(a), 0.0, cos(a), 0.0)).xy;
	dir2 = length(s) > 0.0001 ? normalize(s) : vec2(1.0, 0.0);
	level = demo > 0.5 ? clamp(fract(TIME * 0.2) * 1.4, 0.0, 1.0) : lit;
	k = clamp(level * count - i, 0.0, 1.0);
	vec3 w = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size * (1.0 + 0.18 * k);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
float box(vec2 q, vec2 b, float r) {
	vec2 d = abs(q) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
// A vertebra lying along +x: a rounded body, wings across it, knobs joining the next links.
float vert(vec2 q) {
	float body = box(q, vec2(0.3, 0.14), 0.08);
	float y = clamp(q.y, -0.3, 0.3);   // (Dec 9: shorter wings; long ones read as a white cross)
	float wing = length(q - vec2(-0.1 * abs(y), y)) - mix(0.1, 0.05, abs(y) / 0.3);
	float knob = length(vec2(abs(q.x) - 0.47, q.y)) - 0.08;
	return min(min(body, wing), knob);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * 0.7;
	vec2 q = vec2(dot(p, dir2), dot(p, vec2(-dir2.y, dir2.x)));
	float d = vert(q);
	float inside = 1.0 - smoothstep(-0.01, 0.02, d);
	float rim = (1.0 - smoothstep(0.03, 0.07, d)) * (1.0 - inside);
	vec3 burn = mix(hot.rgb, fire.rgb, smoothstep(0.55, 1.0, level));
	vec3 c = mix(bone.rgb, burn * 1.35, k * 0.8);
	c = mix(c, vec3(0.1, 0.07, 0.05), (1.0 - smoothstep(0.05, 0.08, length(q))) * 0.8);   // the hole the spine runs through
	vec3 dark = vec3(0.1, 0.07, 0.05);
	float solid = clamp(inside + rim, 0.0, 1.0);
	// (Dec 9 look-over fix 3: flat white cut-outs read as placeholder art; now each
	// vertebra is shaded round, darker at its edges, with a lit top and a crack line)
	float depth = clamp(-d / 0.11, 0.0, 1.0);
	c *= 0.5 + 0.5 * depth;
	c += vec3(0.16, 0.13, 0.08) * pow(depth, 3.0) * (0.6 + 0.4 * q.y / 0.3);
	c = mix(c, vec3(0.25, 0.18, 0.12), (1.0 - smoothstep(0.0, 0.018, abs(q.x - 0.1 * q.y))) * step(0.06, abs(q.y)) * 0.6 * (1.0 - k));
	vec3 sc = mix(dark, c, inside / max(solid, 0.001));
	float glow = k * exp(-max(d, 0.0) * 9.0) * 0.6 * (1.0 - solid);
	ALBEDO = mix(burn * 1.4, sc, solid);
	ALPHA = clamp(solid + glow, 0.0, 1.0);
	if (ALPHA < 0.02) { discard; }
}
"""


const ORBIT_STAR_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.88, 0.5, 1.0);
uniform float size = 0.32;
uniform vec3 orbit0 = vec3(0.55, 0.32, 1.0);
uniform vec3 orbit1 = vec3(-0.75, -0.24, 1.28);
varying float tw;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;   // phase, which ring, speed along it, how big
	vec3 o = c.y < 0.5 ? orbit0 : orbit1;
	float th = TIME * c.z + c.x * 6.2831853;
	vec3 v = vec3(cos(th), 0.0, sin(th));
	float cs = cos(o.x);
	float sn = sin(o.x);
	v = vec3(v.x, v.y * cs - v.z * sn, v.y * sn + v.z * cs);
	float pr = TIME * o.y;
	v = vec3(v.x * cos(pr) + v.z * sin(pr), v.y, -v.x * sin(pr) + v.z * cos(pr));
	vec3 at = MODEL_MATRIX[3].xyz + v * o.z;
	tw = 0.75 + 0.25 * sin(TIME * 5.0 + c.x * 19.0);
	vec2 q = VERTEX.xy * size * c.w * (0.85 + 0.3 * tw);
	vec3 w = at + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float star = exp(-abs(p.x) * 14.0) * exp(-abs(p.y) * 2.2) + exp(-abs(p.y) * 14.0) * exp(-abs(p.x) * 2.2);
	float core = exp(-length(p) * 6.0);
	float m = clamp(star + core * 1.2, 0.0, 1.0);
	if (m < 0.03) { discard; }
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.7) * 1.4 * tw;
	ALPHA = m;
}
"""


const FLAKE_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float size = 0.3;
uniform vec4 edge : source_color = vec4(0.4, 0.6, 1.0, 1.0);
// (Dec 14: the height of the hero's face over the origin; a flake passing between the camera
// and the face shrinks away and comes back once past. Below -50: off.)
uniform float head_y = -100.0;
varying float spin;
varying float glint;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float ang = TIME * c.w + c.x * 6.2831853;
	float r = c.y * (1.0 + 0.18 * sin(TIME * 0.9 + c.x * 11.0));
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(ang) * r, c.z + 0.3 * sin(TIME * 0.8 + c.x * 7.0), sin(ang) * r);
	spin = TIME * (1.2 + c.x) + c.x * 9.0;
	glint = pow(0.5 + 0.5 * sin(TIME * 2.2 + c.x * 17.0), 6.0);
	float k = 1.0;
	if (head_y > -50.0) {
		vec3 hv = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, head_y, 0.0), 1.0)).xyz;
		vec3 fv = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
		float d = length(fv.xy / max(-fv.z, 0.1) - hv.xy / max(-hv.z, 0.1));
		k = mix(1.0, smoothstep(0.05, 0.12, d), smoothstep(-0.15, 0.1, fv.z - hv.z));
	}
	vec2 v = VERTEX.xy;
	vec3 w = at + (INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y) * size * k;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
float flake(vec2 p) {
	float r = length(p);
	float a = atan(p.y, p.x) + spin;
	float s6 = 1.0471976;
	float cell = fract(a / s6) - 0.5;
	vec2 g = vec2(r * cos(cell * s6), r * sin(cell * s6));
	float arm = (1.0 - smoothstep(0.06, 0.1, abs(g.y))) * step(g.x, 0.92);
	float twig = (1.0 - smoothstep(0.05, 0.09, abs(abs(g.y) - (g.x - 0.45) * 0.75))) * step(0.45, g.x) * step(g.x, 0.75);
	float hub = 1.0 - smoothstep(0.16, 0.2, r);
	return clamp(max(max(arm, twig), hub), 0.0, 1.0);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float outer = flake(p * 0.86);
	if (outer < 0.05) { discard; }
	float inner = flake(p);
	ALBEDO = mix(edge.rgb, tint.rgb * (1.15 + 0.6 * glint), inner);
	ALPHA = outer * tint.a;
}
"""


const CURTAIN_CODE := """
shader_type spatial;
// (as alpha, not added light: on the Style pedestal's see-through picture added black
// painted a dark box behind the hero)
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 foot : source_color = vec4(0.3, 1.0, 0.65, 1.0);
uniform vec4 top : source_color = vec4(0.7, 0.45, 1.0, 1.0);
uniform float tall = 1.2;
varying float seed;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	seed = c.x;
	float ang = TIME * c.w + c.x * 6.2831853;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(ang) * c.y, c.z * tall, sin(ang) * c.y);
	// face the camera round the upright only, like a hanging curtain
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 w = at + side * VERTEX.x * 0.9 + vec3(0.0, 1.0, 0.0) * VERTEX.y * tall;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float x = UV.x;
	float y = 1.0 - UV.y;   // 0 at the foot
	float t = TIME;
	float wave = 0.12 * sin(x * 7.0 + t * 1.3 + seed * 20.0) + 0.06 * sin(x * 17.0 - t * 2.1);
	float foot_line = 0.18 + wave;
	float rays = 0.55 + 0.45 * sin(x * 60.0 + sin(x * 9.0 + t) * 3.0 + seed * 40.0);
	float body = smoothstep(foot_line - 0.04, foot_line + 0.06, y) * (1.0 - smoothstep(0.35, 1.0, y));
	float sides = smoothstep(0.0, 0.25, x) * smoothstep(1.0, 0.75, x);
	float pulse = 0.7 + 0.3 * sin(t * 0.9 + seed * 13.0);
	vec3 col = mix(foot.rgb, top.rgb, smoothstep(0.25, 0.8, y));
	float bright = smoothstep(0.06, 0.0, abs(y - foot_line - 0.05)) * 0.35;
	ALBEDO = col * 1.25;
	ALPHA = clamp((body * (0.25 + rays * 0.5) + bright) * sides * pulse, 0.0, 1.0);
}
"""


const BAT_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.15, 1.0);
uniform float size = 0.3;
uniform vec4 edge : source_color = vec4(0.0);   // an outline colour (alpha 0: none)
uniform float moth = 0.0;   // (re-score 2 fix 5: 1 = a moth, broad soft wings, fluttering this way and that)
varying float flap;
void vertex() {
	vec4 c = INSTANCE_CUSTOM;
	float ang = TIME * c.w + c.x * 6.2831853;
	float r = c.y * (1.0 + 0.15 * sin(TIME * 1.3 + c.x * 9.0));
	vec3 at = MODEL_MATRIX[3].xyz + vec3(cos(ang) * r, c.z + 0.2 * sin(TIME * 2.3 + c.x * 7.0), sin(ang) * r);
	at += vec3(sin(TIME * 3.7 + c.x * 11.0), 0.8 * sin(TIME * 4.3 + c.x * 5.0), cos(TIME * 3.1 + c.x * 7.0)) * 0.16 * moth;
	flap = sin(TIME * mix(15.0, 11.0, moth) + c.x * 20.0) + 0.35 * moth * sin(TIME * 27.0 + c.x * 13.0);
	vec2 v = VERTEX.xy;
	v.x *= mix(2.0, 1.7, moth) * (0.45 + 0.55 * min(abs(flap), 1.0));   // wide wings, beating
	vec3 w = at + (INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y) * size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
float bat(vec2 p) {
	float ax = abs(p.x);
	float body = 1.0 - smoothstep(0.42, 0.5, length(vec2(p.x * 3.0, p.y * 1.6 + 0.1)));
	float head = 1.0 - smoothstep(0.12, 0.16, length(vec2(p.x * 1.1, p.y - 0.36)));
	float ear = step(0.4, p.y) * step(p.y, 0.68) * step(abs(ax - 0.08), 0.06 * (0.68 - p.y) / 0.28);
	float top = 0.35 - 0.55 * (ax - 0.1) + 0.15 * sin(ax * 3.14);
	float bottom = -0.25 + 0.3 * ax + 0.12 * abs(sin(ax * 9.42));
	float wing = step(0.08, ax) * step(ax, 0.97) * smoothstep(bottom, bottom + 0.04, p.y) * (1.0 - smoothstep(top - 0.04, top, p.y));
	return clamp(body + head + ear + wing, 0.0, 1.0);
}
// A moth: a furry body, broad round forewings and smaller hind wings, feathery feelers.
float mothf(vec2 p) {
	float ax = abs(p.x);
	float body = 1.0 - smoothstep(0.4, 0.5, length(vec2(p.x * 4.2, (p.y + 0.02) * 1.35)));
	float fore = 1.0 - smoothstep(0.92, 1.0, length(vec2((ax - 0.47) / 0.5, (p.y - 0.14) / 0.36)));
	float hind = 1.0 - smoothstep(0.9, 1.0, length(vec2((ax - 0.3) / 0.32, (p.y + 0.3) / 0.26)));
	float feel = step(0.4, p.y) * step(p.y, 0.8) * (1.0 - smoothstep(0.02, 0.045, abs(ax - 0.05 - 0.45 * (p.y - 0.4))));
	return clamp(body + step(0.05, ax) * max(fore, hind) + feel, 0.0, 1.0);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float m = moth > 0.5 ? mothf(p) : bat(p);
	if (m < 0.05) { discard; }
	if (moth > 0.5) {
		// pale silver wings with a night-blue edge and an eye on each forewing
		float inner = mothf(p * vec2(1.12, 1.2) + vec2(0.0, 0.01));
		float eye = 1.0 - smoothstep(0.06, 0.09, length(vec2(abs(p.x) - 0.5, p.y - 0.16)));
		vec3 c = mix(edge.rgb, tint.rgb * (1.15 + 0.25 * abs(flap)), inner);
		ALBEDO = mix(c, edge.rgb * 1.4, eye * inner);
	} else if (edge.a > 0.5) {
		// A dark bat with a bright edge: the inside is the same bat drawn a little smaller.
		float inner = bat(p * vec2(1.16, 1.3) + vec2(0.0, 0.02));
		ALBEDO = mix(edge.rgb * (1.1 + 0.3 * abs(flap)), tint.rgb, inner);
	} else {
		ALBEDO = tint.rgb * (1.3 + 0.5 * abs(flap));
	}
	ALPHA = m * tint.a;
}
"""


const WISP_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
uniform float pool = 0.0;
uniform float size = 0.5;
varying float fade;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float seed = o.x * 1.7 + o.z * 3.1;
	float t = TIME * 0.28 + seed;
	vec3 off = vec3(sin(t) * 1.5 + sin(t * 2.3 + 1.0) * 0.45, sin(t * 1.7 + seed) * 0.3, cos(t * 0.8) * 1.3 + sin(t * 1.9) * 0.4);
	fade = 0.7 + 0.3 * sin(TIME * 2.1 + seed * 5.0);
	if (pool > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(o.x + off.x, 0.035, o.z + off.z, 1.0));
	} else {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, vec4(o + off, 1.0));
	}
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	if (pool > 0.5) {
		ALBEDO = tint.rgb;
		ALPHA = pow(max(0.0, 1.0 - d), 2.0) * 0.32 * fade;
	} else {
		// A soft glow with no hard white middle, so it never reads as a shot (version 140).
		float halo = pow(max(0.0, 1.0 - d), 2.2);
		ALBEDO = tint.rgb;
		ALPHA = clamp(halo * 0.9, 0.0, 1.0) * fade;
	}
}
"""


static func magic(pos: Vector3, color: Color, count := 18) -> void:
	_burst(pos, count, color, 1.0, 4.0, 0.6, -0.2, false, "glint")


static var _flame_mat: ShaderMaterial
static var _soul_flame_mat: ShaderMaterial

## A flickering flame that always faces the camera, drawn by the graphics card (no script,
## no light): `size` is its width and height in metres, standing on `pos`. `soul`: the Crypt
## King's teal soul fire instead of orange (version 253, CryptArms).
static func flame(parent: Node3D, size: Vector2, pos := Vector3.ZERO, soul := false, halo := true) -> MeshInstance3D:
	if _flame_mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 hot : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform vec4 cool : source_color = vec4(1.0, 0.3, 0.04, 1.0);
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x * 3.7 + MODEL_MATRIX[3].z * 1.3;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float k = sin(TIME * 13.0 + seed) * 0.12 + sin(TIME * 7.3 + seed * 2.0) * 0.08;
	VERTEX.y = (VERTEX.y + 0.5) * (1.0 + k) - 0.5;
	VERTEX.x *= 1.0 - k * 0.5;
}
void fragment() {
	// (Dec 24: it was a still kite, pointed at its foot, that hung over every torch and bowl.
	// Now a round foot sitting on what burns, and tongues that lick up and sway.)
	float t = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0 + sin(t * 5.0 - TIME * 7.0 + seed) * 0.2 * t * t;
	float w = 0.74 * sqrt(clamp(t * 5.0, 0.0, 1.0)) * pow(max(1.0 - t, 0.0), 0.85);
	w *= 1.0 + sin(t * 13.0 - TIME * 11.0 + seed * 2.3 + sign(x) * 1.3) * 0.2 * t;
	w += 0.01;
	float e = abs(x) / w;
	float core = (1.0 - smoothstep(0.1, 0.75, e)) * (1.0 - smoothstep(0.25, 0.75, t));
	ALBEDO = mix(cool.rgb, hot.rgb, clamp(core + (1.0 - t) * 0.35, 0.0, 1.0)) * (0.95 + core * 0.35);
	ALPHA = (1.0 - smoothstep(0.62, 1.0, e)) * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.8, 1.0, t) * 0.6);   // (v230) only the flame itself counts, so a see-through picture gets no black box
}
"""
		_flame_mat = ShaderMaterial.new()
		_flame_mat.shader = sh
		_soul_flame_mat = ShaderMaterial.new()
		_soul_flame_mat.shader = sh
		_soul_flame_mat.set_shader_parameter("hot", Color(0.8, 1.0, 0.95))
		_soul_flame_mat.set_shader_parameter("cool", Color(0.08, 0.85, 0.68))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var f := MeshInstance3D.new()
	f.mesh = q
	f.material_override = _soul_flame_mat if soul else _flame_mat
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.scale = Vector3(size.x, size.y, 1.0)
	f.position = pos + Vector3.UP * size.y * 0.5
	parent.add_child(f)
	# Version 633 (review of 609, fix 6): on Low, with no glow pass, a halo round the fire.
	# It hangs from the flame, so it hides, moves and grows with it (a fire seam's flames
	# wait hidden); a small side flame or a candle's gets none, so a brazier's don't stack.
	if halo and size.x >= 0.45:
		var d := minf(maxf(size.x * 4.0, size.y * 2.6), 3.2)
		var h := LowGlow.halo(f, Vector3(0, -0.1, 0), d,
			Color(0.3, 1.0, 0.85, 0.8) if soul else Color(1.0, 0.5, 0.16, 0.8))
		h.scale = Vector3(d / size.x, d / size.y, 1.0)   # (round, under the flame's own stretch)
	return f
