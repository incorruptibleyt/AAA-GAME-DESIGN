class_name EventLaunch
extends Control
## Version 689 (12-critic review of 686, fix 1, "payoffs worth the grind": "events don't feel
## like launches: a small boss in a disc over a 60%-empty screen, then the normal page"; "a
## 5-second launch in the event's own 3D place: Krampus stalks out of a blizzard, the title
## slams, your hero steps up in the prize set, the road unrolls under PLAY"): the first time a
## chapter's event screen opens, the whole screen is the event's own place for about four
## seconds, then the event screen lands under it (EventScreen: the road unrolls, PLAY lands).
##
## The place is the event's crypt in 3D, built here in a picture of its own: its own floor
## and stone (the same as the event's runs), a long hall of pillars with braziers (the Blood
## Moon) or frozen lamps and snowdrifts (Frostfall) up to a great open arch, and through the
## arch the night sky and the event's moon. The Blood Moon's embers rise; Frostfall's snow
## blows in through the arch. Shot by shot:
##   0.0  high up the hall, looking at the moon over the arch; the story's line below.
##   0.6  the foe (the Blood Moon Queen, Krampus) comes out of the haze, the camera coming down.
##   2.5  the foe roars at the camera: a flash, the screen shakes, the event's name slams in.
##   3.05 cut: your hero appears in front in a column of light, in the event's whole set, the
##        set's ring lit at their feet, squaring up to the foe.
##   3.9  the picture fades to the event screen, already in place under it.
## A tap skips it. On Low graphics the picture is drawn smaller, with no haze or glow and fewer
## flakes.

signal fading     # the picture starts to fade: the event screen's own landing runs under it
signal finished

const LEN := 4.4
const FADE_AT := 3.9
const CUT := 3.05
const ROAR := 2.5
## The foe's walk out of the haze, and where it stops (it stands half again its fight size).
const FOE_FROM := -24.0
const FOE_TO := -10.0
const FOE_SCALE := 1.5
const HALL_HALF := 7.5
const BACK_Z := -28.0
const ARCH_HALF := 3.6
const ARCH_H := 13.0
const WALL_H := 34.0   # (up out of the picture: at 16 the wall's top edge stood against the sky like a stage set)
const HERO_AT := Vector3(0.8, 0, -0.4)

var frost := false
var lamp := false   # Lantern Night: the bone dragon over the roofs
var _dragon: DragonShow
var _burst := 0
var _burst_at := ROAR
var t := 0.0
var _e: Dictionary
var _pal: Dictionary
var _low := false
var _vp: SubViewport
var _pic: TextureRect
var _cam: Camera3D
var _root: Node3D
var _foe_pivot: Node3D
var _foe: Node3D
var _q: CharacterVisual
var _foe_light: OmniLight3D
var _hero_pivot: Node3D
var _hero: CharacterVisual
var _hero_def := {}
var _ring: MeshInstance3D
var _column: MeshInstance3D
var _column_mat: ShaderMaterial
var _hero_lamp: OmniLight3D
var _sparks: CPUParticles3D
var _air: CPUParticles3D
var _flames: Array[MeshInstance3D] = []
var _fires: Array[OmniLight3D] = []
var _moon_quad: MeshInstance3D
var _moon_col := Color.WHITE
var _title: Label
var _sub: Label
var _story: Label
var _flash: ColorRect
var _bars: Array[ColorRect] = []
var _shake := 0.0
var _done := {}
var _fade_sent := false
var _end_at := -1.0   # a tap: the picture goes at once (0.25 s)
## Version 714 (12-critic review of 708, fix 1, critic I: "the page under the launch is
## unchanged: about nine lines of small text"; "end the launch on a live page: the hall behind,
## foe and hero on screen, one PLAY, the road as a strip, prizes as objects with numbers on
## tap"): with `live` the picture does not fade at the end. The camera comes down low in the
## hall, the foe looming behind your hero, and stays there (the fires burning, the snow or the
## embers blowing, the camera drifting a little) while the event screen's page lands over it.
## `at_rest` starts it there with no shots (the chapter's launch already seen): the hall is
## the page's own place on every visit.
var live := false
var at_rest := false
## Where the page leaves the hall showing, as fractions of the screen's height from the top:
## the foe's head just under `band.x`, the hero's feet on `band.y` (EventScreen sets it).
var band := Vector2(0.11, 0.6)
## Version 721 (review of 708, fix 3c: "the wide event page is one stretched column"): on a wide
## phone the page is a panel on the right and the hall shows on the left: the rest shot turned
## so its middle (the hero and the foe) stands at this share of the screen's width.
var mid_x := 0.5
const LIVE_IN := 0.9   # (seconds after FADE_AT for the camera to come down)
const REST_POS := Vector3(2.4, 1.2, 5.0)   # (close: the hero is the page's face; e1 at 8 m left him 330 px tall)
const REST_LOOK := Vector3(0.0, 0.6, -6.0)
## Where the hero's feet and the foe's head fall in that shot on a phone held upright (lab).
const REST_FEET := 0.663
const REST_TOP := 0.044
const REST_LAMP := 1.5   # (the hero's lamp at rest: the set's gold glow washed his face out at 0.9)
const GUARD := {"knight": "Blocking", "barbarian": "2H_Melee_Idle", "mage": "2H_Melee_Idle", "rogue": "1H_Ranged_Aiming", "warden": "2H_Melee_Idle"}
var _fov0 := 52.0
var _fit := Vector2(0.0, 52.0)   # (the tilt up and the fov that fit `band`)
var _fit_for := Vector2(-1, -1)
var _age := 0.0


## May the 3D launch play here? (Not in the robot's runs, which time menus.)
static func allowed() -> bool:
	return not OS.has_environment("NO_LAUNCH3D")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Hud.full(self)


## The Blood Moon's, Frostfall's or Lantern Night's.
func _by(moon: Variant, snow: Variant, lantern: Variant) -> Variant:
	return Events.pick(moon, snow, lantern, _e)


func _ready() -> void:
	_e = Events.current()
	frost = Events.frost(_e)
	lamp = Events.lantern(_e)
	_pal = EventArt.pal(_e)
	_low = Game.graphics_level <= 1 or not Game._high_graphics
	_build_view()
	_build_place()
	_build_foe()
	_build_hero()
	_build_words()
	if at_rest:
		live = true
		t = FADE_AT + LIVE_IN
		_fade_sent = true
		_settle()
		modulate.a = 0.0
	_pose(0.0)


## Ends it now (a tap, BACK): the picture fades out in a quarter of a second.
func end_now() -> void:
	if live:
		if t < FADE_AT + LIVE_IN:
			t = FADE_AT + LIVE_IN
			_settle()
		if not _fade_sent:
			_fade_sent = true
			fading.emit()
		return
	if _end_at < 0.0:
		_end_at = t
		if not _fade_sent:
			_fade_sent = true
			fading.emit()


# ---------------------------------------------------------------- the picture

func _build_view() -> void:
	var vs := get_viewport_rect().size
	# (the picture at the screen's own size on High; smaller on a big screen, and on Low)
	var k := 0.6 if _low else minf(1.0, sqrt(1600000.0 / maxf(1.0, vs.x * vs.y)))
	_vp = SubViewport.new()
	_vp.size = Vector2i(maxi(64, int(vs.x * k)), maxi(64, int(vs.y * k)))
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_pic = TextureRect.new()
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_SCALE
	_pic.texture = _vp.get_texture()
	Hud.full(_pic)
	add_child(_pic)
	_cam = Camera3D.new()
	_cam.fov = 52.0 if vs.y > vs.x else 42.0
	_fov0 = _cam.fov
	_cam.far = 160.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _by(Color(0.05, 0.005, 0.02), Color(0.015, 0.02, 0.06), Color(0.035, 0.015, 0.07))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# (lab 1: a milky blue or all-red picture; now darker air, so the fires and the moon read)
	env.ambient_light_color = _by(Color(0.46, 0.32, 0.36), Color(0.36, 0.44, 0.62), Color(0.44, 0.36, 0.56))
	env.ambient_light_energy = 0.4
	if not _low:
		env.fog_enabled = true
		env.fog_light_color = _by(Color(0.17, 0.025, 0.045), Color(0.1, 0.15, 0.27), Color(0.11, 0.05, 0.15))
		env.fog_density = 0.014 if frost else 0.012
		env.fog_sky_affect = 0.0
		env.glow_enabled = true
		env.glow_intensity = 0.55
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.4   # (lab 2: at 0.9 a glow look's lit edges blew the hero's face out)
	_cam.environment = env
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)


## The hall: the event's floor and stone, pillars, braziers or frozen lamps, the great arch
## at the far end, and the sky and moon through it.
func _build_place() -> void:
	var look: Dictionary = Floors.THEMES[int(_e.get("theme", Floors.BLOOD_MOON))]
	var wall := Room._wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(look.trim, 0.85)
	var fm := Room._floor_material(look) as ShaderMaterial
	if fm:
		fm.set_shader_parameter("blood", 0.0)
		fm.set_shader_parameter("half_size", Vector2(40, 40))
	var mid_z := (BACK_Z + 8.0) * 0.5
	U.floor_quad(_root, Vector2(HALL_HALF * 2.0, 8.0 - BACK_Z), fm if fm else U.mat(look.floor, 0.9), Vector3(0, 0, mid_z))
	if lamp:
		_lantern_place()
	else:
		_hall(wall, trim)
	# the sky through the arch, the moon in it
	var sky := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(150, 70)
	sky.mesh = sq
	var g := Gradient.new()
	g.set_color(0, _by(Color(0.03, 0.0, 0.015), Color(0.01, 0.015, 0.05), Color(0.025, 0.015, 0.08)))
	g.set_color(1, _by(Color(0.5, 0.05, 0.06), Color(0.16, 0.26, 0.48), Color(0.42, 0.13, 0.24)))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var skm := U.unlit(Color.WHITE, gt).duplicate() as StandardMaterial3D
	skm.disable_fog = true
	skm.texture_repeat = false   # (its foot faded into the dark of its top: a thin line over the horizon)
	sky.material_override = skm
	sky.position = Vector3(0, 28.0, -95.0)
	_root.add_child(sky)
	_moon_col = EventArt.moon_tint(_e)
	_moon_quad = MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(13, 13)   # (sized to sit inside the arch as the camera comes down)
	_moon_quad.mesh = mq
	var mm := U.unlit(Color.WHITE, EventArt.pic("moon")).duplicate() as StandardMaterial3D
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.disable_fog = true
	_moon_quad.material_override = mm
	_moon_quad.position = Vector3(0, 16.0, -92.0)
	_root.add_child(_moon_quad)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(36, 36)
	halo.mesh = hq
	var hm := U.unlit(Color(_pal.glow, 0.55), U.soft_circle()).duplicate() as StandardMaterial3D
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.disable_fog = true
	halo.material_override = hm
	halo.position = Vector3(0, 16.0, -93.0)
	_root.add_child(halo)
	# light: the moon behind, a lamp at the near end for the hero
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(deg_to_rad(-28), 0, 0)
	moon.rotate_object_local(Vector3.UP, PI)
	moon.light_color = _by(Color(1.0, 0.3, 0.25), Color(0.65, 0.82, 1.0), Color(1.0, 0.76, 0.46))
	moon.light_energy = 1.3
	_root.add_child(moon)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-38), deg_to_rad(28), 0)
	key.light_color = _by(Color(1.0, 0.82, 0.7), Color(0.85, 0.92, 1.0), Color(1.0, 0.86, 0.72))
	key.light_energy = 0.75
	_root.add_child(key)
	# the air: snow blowing in through the arch, or embers rising off the floor
	_air = CPUParticles3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(0.09, 0.09) if frost else Vector2(0.07, 0.07)
	var pm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.vertex_color_use_as_albedo = true
	if not frost:
		pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pq.material = pm
	_air.mesh = pq
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	if frost:
		_air.amount = 360 if _low else 1100
		_air.lifetime = 4.5
		_air.preprocess = 4.5
		_air.position = Vector3(0, 11.0, -12.0)
		_air.emission_box_extents = Vector3(10.0, 1.0, 20.0)
		_air.direction = Vector3(0.15, -1.0, 0.55)
		_air.spread = 12.0
		_air.initial_velocity_min = 2.0
		_air.initial_velocity_max = 3.6
		_air.gravity = Vector3(0.6, -1.2, 1.4)
		_air.scale_amount_min = 0.6
		_air.scale_amount_max = 1.8
		_air.color = Color(0.95, 0.98, 1.0, 0.9)
	else:
		_air.amount = 120 if _low else 320
		_air.lifetime = 4.0
		_air.preprocess = 4.0
		_air.position = Vector3(0, 0.4, -10.0)
		_air.emission_box_extents = Vector3(6.5, 0.4, 18.0)
		_air.direction = Vector3(0, 1, 0)
		_air.spread = 25.0
		_air.initial_velocity_min = 0.6
		_air.initial_velocity_max = 1.8
		_air.gravity = Vector3(0.15, 0.35, 0.0)
		_air.scale_amount_min = 0.5
		_air.scale_amount_max = 1.5
		var ramp := Gradient.new()
		ramp.set_color(0, _by(Color(1.0, 0.6, 0.25, 1.0), Color.WHITE, Color(1.0, 0.8, 0.4, 1.0)))
		ramp.set_color(1, _by(Color(1.0, 0.1, 0.05, 0.0), Color.WHITE, Color(1.0, 0.4, 0.1, 0.0)))
		_air.color_ramp = ramp
	_root.add_child(_air)


## The two older events' hall round the floor: the walls, the pillars with their fires, the
## great arch at the end and the event's own things.
func _hall(wall: Material, trim: Material) -> void:
	var mid_z := (BACK_Z + 8.0) * 0.5
	# past the arch: a terrace (deep snow in Frostfall), then the night
	var out_col := Color(0.78, 0.86, 1.0) if frost else Color(0.12, 0.05, 0.07)
	U.floor_quad(_root, Vector2(80, 50), U.mat(out_col, 0.95), Vector3(0, -0.02, BACK_Z - 25.0))
	# the walls, the far wall with its arch, a cornice of trim
	for side: float in [-1.0, 1.0]:
		U.box(_root, Vector3(1.2, WALL_H, 8.0 - BACK_Z), wall, Vector3(side * (HALL_HALF + 0.6), WALL_H * 0.5, mid_z))
		U.box(_root, Vector3(0.5, 0.35, 8.0 - BACK_Z), trim, Vector3(side * (HALL_HALF - 0.1), 9.6, mid_z))
		var w := HALL_HALF - ARCH_HALF
		U.box(_root, Vector3(w, WALL_H, 1.4), wall, Vector3(side * (ARCH_HALF + w * 0.5), WALL_H * 0.5, BACK_Z))
	# a round arch (lab 1: a square window cut the moon into a white square): the wall over
	# it, two posts of trim up to where it springs, a ring of trim stones, a keystone
	_arch_fill(wall)
	var spring := ARCH_H - ARCH_HALF
	for side: float in [-1.0, 1.0]:
		U.box(_root, Vector3(0.7, spring, 1.7), trim, Vector3(side * (ARCH_HALF + 0.1), spring * 0.5, BACK_Z + 0.05))
	_arch_ring(trim, spring)
	# pillars down both sides, a fire (or a frozen lamp) on every other one
	# (lab 1: blue lamps in a blue hall were lost; warm lamps in the cold hall now, and gold
	# fire in the red one)
	var fire_col := Color(1.0, 0.68, 0.32) if frost else Color(1.0, 0.5, 0.16)
	var lights_left := 0 if _low else 4
	var i := 0
	for z: float in [3.0, -3.0, -9.0, -15.0, -21.0]:
		for side: float in [-1.0, 1.0]:
			var x := side * (HALL_HALF - 1.4)
			U.cylinder(_root, 0.62, 9.0, wall, Vector3(x, 0, z))
			U.cylinder(_root, 0.8, 0.5, trim, Vector3(x, 0, z))
			U.box(_root, Vector3(1.7, 0.45, 1.7), trim, Vector3(x, 9.2, z))
			if (i + int(side > 0.0)) % 2 == 0:
				var at := Vector3(x - side * 0.85, 2.4, z)
				U.cylinder(_root, 0.32, 0.28, trim, at - Vector3(0, 0.28, 0))
				U.box(_root, Vector3(0.75, 0.12, 0.12), trim, at + Vector3(side * 0.4, -0.25, 0))
				_flame(at, fire_col)
				if lights_left > 0:
					lights_left -= 1
					var l := OmniLight3D.new()
					l.light_color = fire_col
					l.light_energy = 2.2
					l.omni_range = 6.5
					l.position = at + Vector3(0, 0.5, 0)
					_root.add_child(l)
					_fires.append(l)
		i += 1
	if frost:
		_frost_dress(trim)
	else:
		_blood_dress(trim)


## Lantern Night: no hall but the roofs. The walk between lacquer pillars with strings of paper
## lanterns over it, tiled eaves down both sides, the city's lights far below, stone lions
## before a great roofed gate, and fireworks over it when the dragon roars.
func _lantern_place() -> void:
	var city := LanternDress._city().duplicate() as ShaderMaterial
	city.set_shader_parameter("haze", Color(0.42, 0.13, 0.24, 1.0))   # (it meets the sky's foot in the sky's own colour)
	U.floor_quad(_root, Vector2(260, 190), city, Vector3(0, -13.0, -50.0))
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spots: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var eave := MeshInstance3D.new()
		eave.mesh = LanternDress.near_eave(18.0)
		eave.position = Vector3(side * (HALL_HALF + 0.3), 0.0, -10.0)
		eave.rotation.y = side * PI * 0.5
		_root.add_child(eave)
		for z: float in [2.0, -4.0, -10.0, -16.0]:
			LanternDress.put(_root, "Pillar", Vector3(side * (HALL_HALF - 0.9), 0, z), 1.9)
			var at := Vector3(side * (HALL_HALF - 1.9), 3.6, z + 0.6)
			LanternDress.put(_root, "SmallLantern", at, 2.4).cast_shadow = shadow
			spots.append(at)
		LanternDress.put(_root, "Lion", Vector3(side * 5.0, 0, -20.0), 2.3)
		LanternDress.put(_root, "BigLantern", Vector3(side * 3.3, 0, -21.5), 1.7)
		spots.append(Vector3(side * 3.3, 1.7, -21.0))
	# the strings across the walk, sagging in the middle
	for z: float in ([-4.0, -16.0] if _low else [2.0, -4.0, -10.0, -16.0]):
		for i in 7:
			var k := (i + 0.5) / 7.0
			var at := Vector3(lerpf(-HALL_HALF + 0.9, HALL_HALF - 0.9, k), 8.6 - 3.2 * k * (1.0 - k) * 1.6, z)
			LanternDress.put(_root, "SmallLantern", at, 1.8, k * TAU).cast_shadow = shadow
			spots.append(at)
	LanternDress._halos(_root, spots)
	var gate := Node3D.new()
	gate.position = Vector3(0, 0, -24.0)
	gate.scale = Vector3.ONE * 2.5
	_root.add_child(gate)
	LanternDress.gate(gate)
	if not _low:
		for side: float in [-1.0, 1.0]:
			for z: float in [1.0, -9.0]:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.58, 0.26)
				l.light_energy = 2.2
				l.omni_range = 7.5
				l.position = Vector3(side * (HALL_HALF - 2.4), 3.4, z)
				_root.add_child(l)
				_fires.append(l)
		# sky lanterns going up over the city
		var up := CPUParticles3D.new()
		up.mesh = LanternDress.part("SmallLantern")
		up.material_override = LanternDress.sheet(true)
		up.amount = 26
		up.lifetime = 24.0
		up.preprocess = 24.0
		up.position = Vector3(0, -6.0, -52.0)
		up.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		up.emission_box_extents = Vector3(34.0, 2.0, 16.0)
		up.direction = Vector3.UP
		up.spread = 8.0
		up.gravity = Vector3(0.02, 0.0, 0.0)
		up.initial_velocity_min = 1.0
		up.initial_velocity_max = 1.7
		up.scale_amount_min = 1.8
		up.scale_amount_max = 3.4
		up.cast_shadow = shadow
		_root.add_child(up)


## A firework over the gate: a ball of sparks in one of the event's colours.
func _firework(n: int) -> void:
	var cols := [Color(1.0, 0.72, 0.25), Color(1.0, 0.25, 0.2), Color(0.3, 1.0, 0.7), Color(1.0, 0.45, 0.75)]
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	var m := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	q.material = m
	p.mesh = q
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 40 if _low else 110
	p.lifetime = 1.7
	p.spread = 180.0
	p.initial_velocity_min = 8.5
	p.initial_velocity_max = 10.0
	p.damping_min = 5.0
	p.damping_max = 6.0
	p.gravity = Vector3(0, -2.2, 0)
	var ramp := Gradient.new()
	var c: Color = cols[n % cols.size()]
	ramp.set_color(0, c.lerp(Color.WHITE, 0.5))
	ramp.add_point(0.3, c)
	ramp.set_color(ramp.get_point_count() - 1, Color(c, 0.0))
	p.color_ramp = ramp
	var side := -1.0 if n % 2 == 0 else 1.0
	p.position = Vector3(side * (7.0 + 3.5 * (n % 3)), 17.0 + 3.0 * ((n * 2) % 5), -48.0)
	_root.add_child(p)
	p.finished.connect(p.queue_free)
	p.emitting = true


## The far wall over the arch: from the round top of the opening up to the wall's top, front
## and back, and the arch's underside.
func _arch_fill(m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var cy := ARCH_H - ARCH_HALF
	var top := WALL_H
	var c := Vector2(0, cy)
	for i in n:
		var p0 := c + Vector2.from_angle(PI * i / n) * ARCH_HALF
		var p1 := c + Vector2.from_angle(PI * (i + 1) / n) * ARCH_HALF
		for face: float in [0.7, -0.7]:
			var z := BACK_Z + face
			_quad(st, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, top, z), Vector3(p0.x, top, z), Vector3(0, 0, signf(face)))
		var nm := -Vector3((p0 + p1).x * 0.5 - c.x, (p0 + p1).y * 0.5 - c.y, 0).normalized()
		_quad(st, Vector3(p0.x, p0.y, BACK_Z + 0.7), Vector3(p0.x, p0.y, BACK_Z - 0.7), Vector3(p1.x, p1.y, BACK_Z - 0.7), Vector3(p1.x, p1.y, BACK_Z + 0.7), nm)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	_root.add_child(mi)


## The arch's ring: wedge-shaped stones, each second one a little proud, under a keystone
## (they were nine square blocks set round the hole like teeth).
func _arch_ring(m: Material, spring: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 17
	var gap := 0.012
	for k in n:
		var key := k == n / 2
		var a0 := PI * k / n + gap
		var a1 := PI * (k + 1) / n - gap
		var r0 := ARCH_HALF - 0.12
		var r1 := ARCH_HALF + (1.45 if key else (0.86 if k % 2 == 0 else 0.98))
		var z1 := BACK_Z + (1.12 if key else (0.9 if k % 2 == 0 else 0.98))
		var z0 := BACK_Z - 0.8
		var at := func(a: float, r: float, z: float) -> Vector3: return Vector3(cos(a) * r, spring + sin(a) * r, z)
		var e := 0.05   # (the front face a little smaller than the block: a worn edge)
		var mid := (a0 + a1) * 0.5
		var out := Vector3(cos(mid), sin(mid), 0)
		var along := Vector3(-sin(mid), cos(mid), 0)
		var f := [at.call(a0 + e / r0, r0 + e, z1), at.call(a1 - e / r0, r0 + e, z1), at.call(a1 - e / r1, r1 - e, z1), at.call(a0 + e / r1, r1 - e, z1)]
		var g := [at.call(a0, r0, z1 - e), at.call(a1, r0, z1 - e), at.call(a1, r1, z1 - e), at.call(a0, r1, z1 - e)]
		var h := [at.call(a0, r0, z0), at.call(a1, r0, z0), at.call(a1, r1, z0), at.call(a0, r1, z0)]
		_quad(st, f[0], f[1], f[2], f[3], Vector3.BACK)
		var ns := [-out, along, out, -along]
		for i in 4:
			var j := (i + 1) % 4
			_quad(st, g[i], g[j], f[j], f[i], ((ns[i] as Vector3) + Vector3.BACK).normalized())
			_quad(st, h[i], h[j], g[j], g[i], ns[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	_root.add_child(mi)


## A quad given both ways round (so it shows whichever way it was wound), with normal `nm`.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nm: Vector3) -> void:
	for tri: Array in [[a, b, c], [a, c, d], [c, b, a], [d, c, a]]:
		for v: Vector3 in tri:
			st.set_normal(nm)
			st.add_vertex(v)


func _flame(at: Vector3, col: Color) -> void:
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 1.1)
	f.mesh = q
	var m := U.unlit(col, U.soft_circle(), true).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f.material_override = m
	f.position = at + Vector3(0, 0.35, 0)
	_root.add_child(f)
	_flames.append(f)


## The Blood Moon: crimson banners down the walls between the pillars, gold-edged.
func _blood_dress(trim: Material) -> void:
	var cloth := U.mat(Color(0.5, 0.03, 0.06), 0.8)
	var gold := U.mat(Color(0.9, 0.66, 0.28), 0.4)
	for z: float in [0.0, -6.0, -12.0, -18.0]:
		for side: float in [-1.0, 1.0]:
			var x := side * (HALL_HALF - 0.05)
			U.box(_root, Vector3(0.08, 5.2, 1.5), cloth, Vector3(x, 5.8, z))
			U.box(_root, Vector3(0.1, 0.12, 1.6), gold, Vector3(x, 8.4, z))
			U.box(_root, Vector3(0.1, 0.1, 1.5), gold, Vector3(x, 3.25, z))
			U.sphere(_root, 0.22, gold, Vector3(x - side * 0.05, 6.4, z))
	# a dais of steps under the arch
	U.box(_root, Vector3(ARCH_HALF * 2.4, 0.3, 3.0), trim, Vector3(0, 0.15, BACK_Z + 2.4))
	U.box(_root, Vector3(ARCH_HALF * 2.0, 0.6, 1.8), trim, Vector3(0, 0.3, BACK_Z + 1.5))


## Frostfall: snowdrifts along the walls and in the arch, icicles from the cornices.
func _frost_dress(_trim: Material) -> void:
	var snow := U.mat(Color(0.88, 0.93, 1.0), 0.75)
	var ice := U.mat(Color(0.6, 0.85, 1.0), 0.15, 0.25)
	for k in 14:
		var side := -1.0 if k % 2 == 0 else 1.0
		var z := 6.0 - k * 2.4
		var d := U.sphere(_root, 1.0, snow, Vector3(side * (HALL_HALF - 0.6), -0.2, z))
		d.scale = Vector3(1.4, 0.45 + 0.15 * sin(k * 2.3), 1.9)
	for k in 5:
		var d := U.sphere(_root, 1.0, snow, Vector3(-ARCH_HALF + k * ARCH_HALF * 0.5, -0.25, BACK_Z + 1.2))
		d.scale = Vector3(1.6, 0.5, 1.3)
	for k in 16:
		var side := -1.0 if k % 2 == 0 else 1.0
		var z := 5.0 - floorf(k / 2.0) * 3.6
		var ln := 0.7 + 0.5 * absf(sin(k * 1.7))
		var c := U.cone(_root, 0.14, ln, ice, Vector3(side * (HALL_HALF - 0.2), 9.45 - ln, z))
		c.rotation = Vector3(PI, 0, 0)
		c.position.y = 9.45
	# Icicles under the arch, in clusters that follow its curve, long and short.
	for k in 26:
		var ang := PI * (0.12 + 0.76 * (k + 0.35 * sin(k * 3.7)) / 25.0)
		var ln := (0.35 + 0.95 * pow(absf(sin(k * 2.17 + 0.4)), 2.0)) * (0.5 + 0.5 * sin(ang))
		var c := U.cone(_root, 0.05 + 0.07 * ln, ln, ice, Vector3.ZERO)
		c.rotation = Vector3(PI, 0, 0)
		c.position = Vector3(cos(ang) * (ARCH_HALF - 0.1), ARCH_H - ARCH_HALF + sin(ang) * (ARCH_HALF - 0.1), BACK_Z + 0.55 + 0.35 * sin(k * 5.1))


# ---------------------------------------------------------------- the foe and the hero

func _build_foe() -> void:
	_foe_pivot = Node3D.new()
	if lamp:
		_foe_pivot.scale = Vector3.ONE * 1.35
		_foe_pivot.position = Vector3(0, 0, FOE_TO)
		_root.add_child(_foe_pivot)
		_dragon = DragonShow.new(true)
		_dragon.at = 0.0
		_foe_pivot.add_child(_dragon)
		_add_foe_light()
		return
	_foe_pivot.rotation.y = PI
	_foe_pivot.scale = Vector3.ONE * FOE_SCALE
	_foe_pivot.position = Vector3(0, 0, FOE_FROM)
	_root.add_child(_foe_pivot)
	var scr: Script = load("res://scripts/enemies/%s.gd" % ("krampus" if frost else "blood_queen"))
	_foe = scr.new()
	_foe.set("team", 1)
	_foe_pivot.add_child(_foe)
	Actor.all.erase(_foe)
	_foe.tree_entered.connect(func(): Actor.all.erase(_foe))
	_foe.call("_setup")
	_foe.set_process(false)
	_foe.set_physics_process(false)
	_q = _foe.get("visual") as CharacterVisual
	var halo = _foe.get("_halo")
	if halo is Node3D:
		(halo as Node3D).queue_free()
		_foe.set("_halo", null)
	_add_foe_light()
	if _q:
		for n: String in ["Walking_A", "Walking_B", "Running_A"]:
			if _q.play_named(n):
				break


func _add_foe_light() -> void:
	_foe_light = OmniLight3D.new()
	# (lab 1: a red lamp on the Queen made her one red shape; a warm white one shows her as she is)
	_foe_light.light_color = _pal.glow.lerp(Color(1.0, 0.9, 0.8), 0.7)
	_foe_light.light_energy = 3.0
	_foe_light.omni_range = 7.0
	_root.add_child(_foe_light)


func _build_hero() -> void:
	var cfg := Game._load_save()
	var id := Heroes.selected(cfg)
	var p := HeroStyle.picks(cfg, id)
	for st: Dictionary in Events.road(_e):
		if str(st.kind) == "look":
			p[str(st.look[0])] = str(st.look[1])
	_hero_def = HeroStyle.dressed(Heroes.get_hero(id), p)
	_hero_pivot = Node3D.new()
	_hero_pivot.position = HERO_AT
	_hero_pivot.rotation.y = PI + 0.4   # (a hero model looks down -Z: turned to face the camera, a little to its side)
	_hero_pivot.visible = false
	_root.add_child(_hero_pivot)
	_hero = CharacterVisual.new()
	_hero.outline_me = true
	_hero_pivot.add_child(_hero)
	_hero.build(Heroes.look(_hero_def, true))
	if _hero_def.has("aura"):
		# (v714: the page rests on this hero now, so the aura is what the hero stage shows: its
		# motif and things round them, and only a breath of its column; at full strength the
		# column stood behind them as a gold glass box and washed them gold)
		var au: Dictionary = _hero_def.aura.duplicate()
		au.soft = 0.4 * float(au.get("soft", 1.0))
		_hero.add_child(LookFx.aura_fx(au, true))
		if not str(au.get("motif", "")) in ["souls", "skulls"]:
			_hero.add_child(Fx.aura_motif(au, 1.0, true))
	var col: Color = _hero_def.get("ring", _pal.main)
	_ring = LookFx.ring(col, _hero_def.get("ring2"), str(_hero_def.get("ring_fx", "flow")), 1.25, 0.5, 1.0, int(_hero_def.get("ring_tier", 0)))
	_ring.position = HERO_AT + Vector3(0, 0.03, 0)
	_ring.visible = false
	_root.add_child(_ring)
	# the column of light they come down in
	_column = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.25
	cm.height = 14.0
	cm.cap_top = false
	cm.cap_bottom = false
	_column.mesh = cm
	# (Dec 24 2026: a flat see-through tube with hard sides; now light that is brightest down
	# its middle and gone at its edges, its top and its foot.)
	var cs := Shader.new()
	cs.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.0);
void fragment() {
	float mid = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float ends = smoothstep(0.0, 0.25, UV.y * 2.0) * smoothstep(1.0, 0.8, UV.y * 2.0);
	ALBEDO = col.rgb;
	ALPHA = col.a * mid * ends * 2.0;
}"""
	_column_mat = ShaderMaterial.new()
	_column_mat.shader = cs
	_column.material_override = _column_mat
	_column.position = HERO_AT + Vector3(0, 7.0, 0)
	_root.add_child(_column)
	# a warm lamp in front of the hero, on from the cut (they were a pale shape in the column)
	_hero_lamp = OmniLight3D.new()
	_hero_lamp.light_color = Color(1.0, 0.9, 0.78)
	_hero_lamp.light_energy = 0.9
	_hero_lamp.omni_range = 6.0
	_hero_lamp.position = HERO_AT + Vector3(1.6, 2.6, 2.6)
	_hero_lamp.visible = false
	_root.add_child(_hero_lamp)
	_sparks = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	var sm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	q.material = sm
	_sparks.mesh = q
	_sparks.amount = 40 if _low else 90
	_sparks.lifetime = 1.2
	_sparks.one_shot = true
	_sparks.explosiveness = 0.9
	_sparks.emitting = false
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_sparks.emission_ring_axis = Vector3.UP
	_sparks.emission_ring_radius = 1.2
	_sparks.emission_ring_inner_radius = 0.5
	_sparks.emission_ring_height = 0.1
	_sparks.direction = Vector3.UP
	_sparks.spread = 30.0
	_sparks.initial_velocity_min = 1.8
	_sparks.initial_velocity_max = 4.2
	_sparks.gravity = Vector3(0, -2.0, 0)
	_sparks.color = _pal.light
	_sparks.position = HERO_AT + Vector3(0, 0.1, 0)
	_root.add_child(_sparks)


# ---------------------------------------------------------------- the words

func _build_words() -> void:
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0, 0.92)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		add_child(b)
		_bars.append(b)
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	Hud.full(_flash)
	add_child(_flash)
	_title = Hud.label(str(_e.get("name", "")), 112, _pal.light)
	_title.label_settings.outline_size = 22
	_title.label_settings.outline_color = _pal.ink
	_title.label_settings.shadow_color = Color(_pal.shadow, 0.7)
	_title.label_settings.shadow_size = 18
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_title.modulate.a = 0.0
	add_child(_title)
	var ci := Events.chapter(_e)
	var chapters: Array = _e.get("chapters", [])
	var cname := str(chapters[ci].name) if ci < chapters.size() else ""
	_sub = Hud.label("CHAPTER %d  ·  %s" % [ci + 1, cname] if cname != "" else "", 34, Color(1.0, 0.85, 0.5))
	_sub.label_settings.outline_size = 12
	_sub.label_settings.outline_color = _pal.ink
	_sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	# (v709, 12-critic review of 708: "CHAPTER 1 · MOONRISE vanishes into the Queen's crown":
	# the line sits on a dark band of its own, so it reads over any boss behind it)
	var band := StyleBoxFlat.new()
	band.bg_color = Color(_pal.ink, 0.78)
	band.set_corner_radius_all(14)
	band.content_margin_left = 22
	band.content_margin_right = 22
	band.content_margin_top = 4
	band.content_margin_bottom = 6
	band.border_color = Color(1.0, 0.85, 0.5, 0.35)
	band.set_border_width_all(2)
	_sub.add_theme_stylebox_override("normal", band)
	_sub.modulate.a = 0.0
	add_child(_sub)
	_story = Hud.label(str(_e.get("story", "")), 26, Color(0.95, 0.92, 0.9))
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.modulate.a = 0.0
	add_child(_story)


var _story_for := -1.0
var _story_w := 0.0


func _lay_words() -> void:
	var vs := size if size.x > 2.0 else get_viewport_rect().size
	var bar := vs.y * 0.085
	_bars[0].size = Vector2(vs.x, bar)
	_bars[0].position = Vector2(0, lerpf(-bar, 0.0, _bars_in()))
	_bars[1].size = Vector2(vs.x, bar * 1.4)
	_bars[1].position = Vector2(0, vs.y - bar * 1.4 * _bars_in())
	# the name across the upper third, shrunk to fit a narrow screen
	var tw := _title.get_minimum_size().x
	var fit := minf(1.0, (vs.x - 60.0) / maxf(1.0, tw))
	_title.pivot_offset = _title.get_minimum_size() * 0.5
	_title.size = _title.get_minimum_size()
	_title.position = Vector2(vs.x * 0.5, vs.y * 0.2) - _title.size * 0.5
	_title.scale = Vector2.ONE * fit * _slam()
	_sub.size = _sub.get_minimum_size()
	_sub.position = Vector2((vs.x - _sub.size.x) * 0.5, vs.y * 0.2 + _title.size.y * 0.5 * fit + 6.0)
	# (v730: an even split, "...Blood Moon Queen / wakes." left one word on its own line)
	if _story_for != vs.x:
		_story_for = vs.x
		_story_w = Hud.balance(_story, minf(vs.x - 80.0, 860.0))
	_story.size = Vector2(_story_w, 0)
	_story.size.y = _story.get_minimum_size().y
	_story.position = Vector2((vs.x - _story.size.x) * 0.5, vs.y - bar * 1.4 * 0.5 - _story.size.y * 0.5)


func _bars_in() -> float:
	return smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(FADE_AT - 0.1, FADE_AT + 0.3, t))


## The name's scale: huge, then down onto the screen with a little bounce.
func _slam() -> float:
	var k := clampf((t - ROAR - 0.05) / 0.22, 0.0, 1.0)
	if k < 1.0:
		return lerpf(2.6, 1.0, k * k)
	return 1.0 + 0.06 * sin(clampf((t - ROAR - 0.27) / 0.25, 0.0, 1.0) * PI)


# ---------------------------------------------------------------- the shots

## Camera keys: [time, position, looking at]. A hard cut at CUT.
const SHOTS_A := [
	[0.0, Vector3(0, 12.5, 15.0), Vector3(0, 9.0, -40.0)],
	[1.2, Vector3(0, 6.5, 9.5), Vector3(0, 4.5, -22.0)],
	[2.45, Vector3(0.3, 3.4, 1.5), Vector3(0, 4.4, -10.0)],
	[3.05, Vector3(0.5, 3.0, -1.2), Vector3(0, 4.8, -10.0)],
]
const SHOTS_B := [
	[CUT, Vector3(3.0, 2.0, 4.8), Vector3(-0.7, 2.1, -6.0)],
	[LEN, Vector3(3.5, 2.3, 6.3), Vector3(-0.7, 2.2, -6.0)],
]


static func _along(keys: Array, at: float) -> Array:
	var a: Array = keys[0]
	if at <= float(a[0]):
		return [a[1], a[2]]
	for i in range(1, keys.size()):
		var b: Array = keys[i]
		if at <= float(b[0]):
			var k := smoothstep(float(a[0]), float(b[0]), at)
			return [(a[1] as Vector3).lerp(b[1], k), (a[2] as Vector3).lerp(b[2], k)]
		a = b
	return [a[1], a[2]]


func _pose(delta: float) -> void:
	var s := _along(SHOTS_A if t < CUT else SHOTS_B, t)
	var pos: Vector3 = s[0]
	var look: Vector3 = s[1]
	var rest := smoothstep(FADE_AT, FADE_AT + LIVE_IN, t) if live else 0.0
	if rest > 0.0:
		var drift := Vector3(0.3 * sin(t * 0.21), 0.08 * sin(t * 0.33), 0.0)
		pos = pos.lerp(REST_POS + drift, rest)
		look = look.lerp(REST_LOOK, rest)
	if _shake > 0.001:
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
		_shake = move_toward(_shake, 0.0, delta * 1.4)
	_cam.position = pos
	_cam.look_at(look)
	if rest > 0.0:
		if band != _fit_for:
			_fit_for = band
			_fit = _fit_band()
		if absf(mid_x - 0.5) > 0.001 and _vp:
			var th := tan(deg_to_rad(_fit.y) * 0.5)
			var asp := float(_vp.size.x) / maxf(1.0, float(_vp.size.y))
			_cam.rotate_object_local(Vector3.UP, atan((mid_x - 0.5) * 2.0 * th * asp) * rest)
		_cam.rotate_object_local(Vector3.RIGHT, _fit.x * rest)
		_cam.fov = lerpf(_fov0, _fit.y, rest)
	# the foe: out of the haze to its mark, then the roar
	var w := clampf((t - 0.6) / (ROAR - 0.1 - 0.6), 0.0, 1.0)
	if _dragon:
		_dragon.at = 1.0 - pow(1.0 - clampf(t / (ROAR - 0.05), 0.0, 1.0), 1.7)
	else:
		_foe_pivot.position.z = lerpf(FOE_FROM, FOE_TO, 1.0 - pow(1.0 - w, 1.6))
	_foe_light.position = _foe_pivot.position + Vector3(0, 4.5, -2.2)
	_foe_light.light_energy = 3.0 + 4.0 * _flash_k()
	# the moon brightens as the camera comes down
	(_moon_quad.material_override as StandardMaterial3D).albedo_color = Color(_moon_col, smoothstep(0.0, 0.8, t))
	for i in _flames.size():
		var f := _flames[i]
		f.scale = Vector3(1.0 + 0.12 * sin(t * 17.0 + i), 1.0 + 0.2 * sin(t * 13.0 + i * 2.1), 1.0)
	for i in _fires.size():
		_fires[i].light_energy = 2.2 + 0.4 * sin(t * 15.0 + i * 1.3)
	if frost and _air:
		_air.speed_scale = 1.0 + 1.6 * smoothstep(0.6, 1.4, t) * (1.0 - smoothstep(2.2, 3.0, t))   # a gust as he comes
	# the hero's column of light
	var c := clampf((t - CUT + 0.05) / 0.5, 0.0, 1.0)
	_column_mat.set_shader_parameter("col", Color(_pal.glow.lerp(_pal.light, 0.4), 0.3 * sin(c * PI)))   # (lab 1: 0.55 of white burned the hero out)
	if _hero_lamp:
		_hero_lamp.visible = t >= CUT
		_hero_lamp.light_energy = lerpf(0.9, REST_LAMP, rest)
	_column.scale = Vector3(1.0 - 0.5 * c, 1.0, 1.0 - 0.5 * c)


func _flash_k() -> float:
	if t < ROAR:
		return 0.0
	return 1.0 - smoothstep(ROAR, ROAR + 0.45, t)


func _process(delta: float) -> void:
	if _foe and _foe.is_processing():   # (its own _ready turned its fight back on)
		_foe.set_process(false)
		_foe.set_physics_process(false)
	var d := delta
	if OS.is_debug_build() and OS.has_environment("LAUNCH_DT"):   # (the lab: even steps)
		d = float(OS.get_environment("LAUNCH_DT"))
	t += d
	_once()
	_pose(d)
	_lay_words()
	# the flash at the roar, and again at the cut
	# (lab 1: 0.7 and 0.85 of white washed four frames milky; now a blink)
	var f := 0.12 * _flash_k()
	f = maxf(f, 0.45 * (1.0 - smoothstep(CUT, CUT + 0.2, t)) if t >= CUT else 0.0)
	_flash.color = Color(_pal.light.lerp(Color.WHITE, 0.5), f)
	# (the name goes before the picture does: the screen under it has its own name at the top)
	var off := 1.0 - smoothstep(FADE_AT - 0.2, FADE_AT + 0.1, t)
	_title.modulate.a = smoothstep(ROAR + 0.03, ROAR + 0.1, t) * off
	_sub.modulate.a = smoothstep(ROAR + 0.35, ROAR + 0.6, t) * off
	_story.modulate.a = smoothstep(0.25, 0.6, t) * (1.0 - smoothstep(ROAR - 0.3, ROAR, t))
	# the fade to the event screen
	var a := 1.0 - smoothstep(FADE_AT, LEN, t)
	if _end_at >= 0.0:
		a = minf(a, 1.0 - clampf((t - _end_at) / 0.25, 0.0, 1.0))
	_age += d
	if live:
		a = smoothstep(0.0, 0.3, _age) if at_rest else 1.0
	modulate.a = a
	if not _fade_sent and t >= FADE_AT:
		_fade_sent = true
		fading.emit()
	if live:
		if t >= LEN and not _done.has("end"):
			_done.end = true
			finished.emit()
		return
	if t >= LEN or (_end_at >= 0.0 and t >= _end_at + 0.25):
		set_process(false)
		finished.emit()
		queue_free()


func _once() -> void:
	if t >= ROAR and not _done.has("roar"):
		_done.roar = true
		_shake = 0.45
		Sfx.play(_by("roar_queen", "roar_krampus", "roar_dragon"), 1.0, 0.85)
		if _dragon:
			_dragon.roar = 0.9
		if _q:
			for n: String in (["2H_Melee_Attack_Chop", "Cheer"] if frost else ["Spellcast_Raise", "Cheer"]):
				if _q.play_named(n):
					break
	# (Lantern Night: fireworks from the roar on, and now and then while the page rests on it)
	if lamp and t >= _burst_at:
		_firework(_burst)
		_burst += 1
		_burst_at = t + (0.22 if _burst < 5 else (3.4 if not _low else 6.0))
	if t >= ROAR + 1.0 and not _done.has("idle"):
		_done.idle = true
		if _q:
			_q.play_named("2H_Melee_Idle" if frost else "Idle")
	if t >= CUT and not _done.has("hero"):
		_done.hero = true
		_hero_pivot.visible = true
		_ring.visible = true
		_sparks.emitting = true
		Sfx.play("sting", 0.6, 1.25)
		if _hero and _hero._anim:
			_hero.attack(str(_hero_def.get("id", "")) == "mage")
	if t >= CUT + 0.7 and not _done.has("guard"):
		_done.guard = true
		if _hero:
			_hero.play_named(str(GUARD.get(str(_hero_def.get("id", "")), "Idle")))


## v714: everything where the launch leaves it, at once and quietly (a tap, or at rest).
func _settle() -> void:
	for k in ["roar", "idle", "hero", "guard"]:
		_done[k] = true
	_shake = 0.0
	_hero_pivot.visible = true
	_ring.visible = true
	if _q:
		_q.play_named("2H_Melee_Idle" if frost else "Idle")
	if _hero:
		_hero.play_named(str(GUARD.get(str(_hero_def.get("id", "")), "Idle")))


## v714: the picture paused (the road page over it) or going again.
func rest_on(on: bool) -> void:
	visible = on
	set_process(on)
	if _vp:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


## v714: the tilt (up) and the fov that put the rest shot's foe head on band.x and the hero's
## feet on band.y. Turning the camera moves the whole picture without parallax, and the fov
## sizes it; a small search over both is plenty.
func _fit_band() -> Vector2:
	var t0 := tan(deg_to_rad(_fov0) * 0.5)
	var feet := atan((0.5 - REST_FEET) * 2.0 * t0)
	var top := atan((0.5 - REST_TOP) * 2.0 * t0)
	var best := Vector2(0.0, _fov0)
	var err := INF
	var span := Vector2(0.5, 25.0)
	for pass_i in 3:
		var c := best
		for i in 21:
			for j in 21:
				var phi := c.x + span.x * (i / 10.0 - 1.0)
				var fov := clampf(c.y + span.y * (j / 10.0 - 1.0), 28.0, 80.0)
				var th := tan(deg_to_rad(fov) * 0.5)
				var yf := 0.5 - tan(feet - phi) / (2.0 * th)
				var yt := 0.5 - tan(top - phi) / (2.0 * th)
				var e := (yf - band.y) * (yf - band.y) + (yt - band.x) * (yt - band.x)
				if e < err:
					err = e
					best = Vector2(phi, fov)
		span *= 0.2
	return best
