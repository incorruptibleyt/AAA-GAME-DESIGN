class_name LegendUnlock
extends Control
## Version 690 (12-critic review of 686, fix 1, "payoffs worth the grind": "the 1M Bone
## Emperor unlock is a flat 2D gold disc that cracks, three coins trickle, hard cut to a still
## hero on a throne"; "the 1,000,000 reveal is no bigger than a 25,000 one"; what would raise
## it: "a 3D unlock for the top six: chains snap, the gate lifts, the hero walks out wearing it
## and does its run move"): the six dearest Legend Vault looks (150,000 coins and up) open in
## a place of their own, the whole screen, about five and a half seconds:
##   0.0  the vault's gate up close: an iron portcullis in a round arch, two chains crossed
##        over it, a gold padlock where they cross; your coins fly into its keyhole and the
##        price counts down under it while the lock glows hotter and the chains shake
##   1.8  the lock bursts, the chains snap and fall, loose links fly
##   2.1  the gate grinds up into the wall, dust falling, light flooding out of the vault
##   2.7  your hero walks out of the light wearing the look
##   4.35 they do its move: the Emperor's throne rises and he sits, the Mantle calls down
##        stars, the Phoenix throws its firebird, the Wyrm breathes fire, the Soul Harvest
##        cuts down skeletons, the Mimic spits gold; the name lands
##   5.0  it fades to the Vault's page, where WEAR IT waits.
## A tap skips to the end. On Low graphics the picture is drawn smaller, without haze, glow
## or most lamps.
##
## Version 711 (12-critic review of 708, fix 1, "payoffs you can see": "one gate for all six:
## the same padlock, bars and gold heaps whether the look costs 250k or 1M"; "each top look
## gets its own unlock place and final pose (Wyrm bursts from a bone heap, the throne builds
## itself from skulls)"; "hold the end camera on the hero's face with no spin"): each of the six
## opens in a place of its own (ROOMS). The lock, the torches and the light out of the vault
## take the look's colour, and behind the bars lies its own place: the Mimic's hoard, the Soul
## Harvest's graveyard, the Phoenix's ember nest, the Bone Wyrm's bone cave, the Starfall
## Mantle's night sky, the Bone Emperor's throne hall. Each ends its own way: the Mimic and the
## Wyrm burst out of a heap beside the hero, the nest blazes up round the Phoenix, the stars of
## a ring light one by one at the Mantle's feet, the dead climb out of the graves in a green
## flare, and the Emperor's throne builds itself out of skulls flying in from the hall. Then
## the camera moves in on the hero's face and holds there (about 6.8 s in all).

signal finished

## The looks that open here (the Vault's six dearest).
const TOP_PRICE := 100000   # (repair 19i: the Vault's six dearest again, Mimic 100k up, after the Dec 19 price cut)
const LEN := 6.8
const FADE_AT := 6.25
const SNAP := 1.8
const LIFT := 2.1
const LIFT_LEN := 1.05
const WALK := 2.7
const WALK_END := 4.25
const MOVE := 4.35
const GATE_Z := -2.0
const ARCH_HALF := 2.3
const ARCH_TOP := 5.6
const LOCK_AT := Vector3(0, 2.55, GATE_Z + 0.62)
const HERO_FROM := Vector3(0, 0, -5.2)
const HERO_TO := Vector3(0, 0, 1.0)
const HERO_LAYER := 2
## When the camera starts in on the face, and when it is there.
const FACE_FROM := 5.2
const FACE_AT := 5.85

const ROOMS := {
	"mimic": {"name": "THE HOARD", "light": Color(1.0, 0.75, 0.4), "flame": Color(1.0, 0.6, 0.25), "lock": Color(1.0, 0.76, 0.3), "fog": Color(0.07, 0.045, 0.025)},
	"soul_harvest": {"name": "THE GRAVEYARD", "light": Color(0.45, 1.0, 0.68), "flame": Color(0.45, 1.0, 0.6), "lock": Color(0.62, 0.95, 0.78), "fog": Color(0.03, 0.07, 0.05)},
	"phoenix": {"name": "THE EMBER NEST", "light": Color(1.0, 0.5, 0.2), "flame": Color(1.0, 0.45, 0.15), "lock": Color(1.0, 0.5, 0.22), "fog": Color(0.09, 0.035, 0.015)},
	"wyrm": {"name": "THE BONE CAVE", "light": Color(0.72, 0.5, 1.0), "flame": Color(0.72, 0.45, 1.0), "lock": Color(0.93, 0.89, 0.8), "fog": Color(0.05, 0.03, 0.08)},
	"starfall": {"name": "THE STAR VAULT", "light": Color(0.5, 0.65, 1.0), "flame": Color(0.55, 0.72, 1.0), "lock": Color(0.62, 0.76, 1.0), "fog": Color(0.02, 0.03, 0.08)},
	"emperor": {"name": "THE THRONE HALL", "light": Color(1.0, 0.62, 0.3), "flame": Color(1.0, 0.55, 0.2), "lock": Color(1.0, 0.76, 0.3), "fog": Color(0.08, 0.03, 0.02)},
}
var _room: Dictionary = ROOMS.mimic
var _pet: Node3D                   # (Mimic, Wyrm: out of sight until it bursts out of its heap)
var _pet_base := Vector3.ZERO
var _rise_t := -1.0
var _heap_bits: Array[Node3D] = [] # (the heap's top: it flies when the pet bursts out)
var _heap_at := Vector3.ZERO
var _fly: Array = []               # (the Emperor's skulls: {node, at, len, from, to (on the hero's pivot), arc, size})
var _nest_light: OmniLight3D
var _flare: CPUParticles3D         # (the nest's fire, the graves' souls)
var _ring_mat: StandardMaterial3D  # (the Mantle's ring at the hero's feet)
var _ring_stars: Array[MeshInstance3D] = []
var _ground_wave: MeshInstance3D
var _wave_t := -1.0
var _lamps: Array[Light3D] = []

var def: Dictionary = {}
var legend_id := ""
var price := 0
var t := 0.0

var _low := false
var _vp: SubViewport
var _pic: TextureRect
var _cam: Camera3D
var _root: Node3D
var _gate: Node3D
var _halves: Array[Node3D] = []   # the four half chains, each turning on its wall ring
var _half_from: Array[float] = []
var _half_to: Array[float] = []
var _links: Array = []            # loose links: {node, vel, spin}
var _lock: Node3D
var _lock_mat: StandardMaterial3D
var _lock_light: OmniLight3D
var _lock_bits: Array = []        # the lock's two halves after the burst: {node, vel, spin}
var _coins: Array = []            # {node, at, from}
var _inner: OmniLight3D
var _glow_mat: StandardMaterial3D
var _shafts: Array[StandardMaterial3D] = []
var _dust: CPUParticles3D
var _sparks: CPUParticles3D
var _hero_pivot: Node3D
var _hero: CharacterVisual
var _ring: MeshInstance3D
var _show: Node3D                 # (Soul Harvest: its skeletons, held back until the move)
var _grand: Node                  # (the Emperor's throne waits for the move)
var _shake := 0.0
var _done := {}
var _end_at := -1.0
var _fade_sent := false

var _bars: Array[ColorRect] = []
var _flash: ColorRect
var _head: Label
var _count: Label
var _name: Label
var _unlocked: Label
var _ticks := 0


## Whether a look this dear opens with the gate (and the lab can turn it off).
static func wants(full: int) -> bool:
	if OS.is_debug_build() and OS.has_environment("NO_UNLOCK3D"):
		return false
	return full >= TOP_PRICE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	Hud.full(self)


func _ready() -> void:
	_low = Game.graphics_level <= 1 or not Game._high_graphics
	_room = ROOMS.get(legend_id, ROOMS.mimic)
	_build_view()
	_build_place()
	_build_gate()
	_build_hero()
	_build_words()
	_pose(0.0)
	Sfx.play("chest_rattle" if Sfx.has("chest_rattle") else "slam", 0.7, 0.85)


func _gui_input(ev: InputEvent) -> void:
	var tap := (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed) or (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed)
	if tap and t > 0.5:
		end_now()
		accept_event()


## Ends it at once (a tap): a quick fade to the page.
func end_now() -> void:
	if _end_at < 0.0:
		_end_at = t


# ---------------------------------------------------------------- the picture

func _build_view() -> void:
	var vs := get_viewport_rect().size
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
	_cam.fov = 50.0 if vs.y > vs.x else 40.0
	_cam.far = 80.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.012, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.4, 0.32)
	env.ambient_light_energy = 0.38
	if not _low:
		env.fog_enabled = true
		env.fog_light_color = _room.fog
		env.fog_density = 0.035
		env.glow_enabled = true
		env.glow_intensity = 0.5
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.3
	_cam.environment = env
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)


## The vault's door chamber: flagstones, the wall with its round arch, torches either side,
## heaps of gold inside, and the light of the vault behind the gate.
func _build_place() -> void:
	var look: Dictionary = Floors.THEMES[0]
	var wall := Room._wall_material(look, U.mat(look.wall, 0.95))
	var trim := U.mat(Color(0.32, 0.27, 0.22), 0.85)
	var gold := U.mat(Color(1.0, 0.74, 0.28), 0.35, 0.0)
	gold.metallic = 0.0
	var fm := Room._floor_material(look) as ShaderMaterial
	if fm:
		fm.set_shader_parameter("blood", 0.0)
		fm.set_shader_parameter("half_size", Vector2(30, 30))
	U.floor_quad(_root, Vector2(22, 26), fm if fm else U.mat(look.floor, 0.9), Vector3(0, 0, -3.0))
	# the wall: either side of the arch, and over it round the opening
	for side: float in [-1.0, 1.0]:
		U.box(_root, Vector3(6.0, 10.0, 0.7), wall, Vector3(side * (ARCH_HALF + 3.0), 5.0, GATE_Z))
		U.box(_root, Vector3(0.7, 10.0, 12.0), wall, Vector3(side * (ARCH_HALF + 3.6), 5.0, GATE_Z - 6.0))   # (the vault's own walls)
	_arch_fill(wall)
	var spring := ARCH_TOP - ARCH_HALF
	for side: float in [-1.0, 1.0]:
		U.box(_root, Vector3(0.55, spring, 0.95), trim, Vector3(side * (ARCH_HALF + 0.12), spring * 0.5, GATE_Z + 0.1))
	for k in 11:
		var ang := PI * (k + 0.5) / 11.0
		var stone := U.box(_root, Vector3(0.55, 0.95, 1.0), trim, Vector3(cos(ang) * (ARCH_HALF + 0.12), spring + sin(ang) * (ARCH_HALF + 0.12), GATE_Z + 0.1))
		stone.rotation.z = ang - PI * 0.5
	var key := U.box(_root, Vector3(0.75, 1.05, 1.15), gold, Vector3(0, ARCH_TOP + 0.3, GATE_Z + 0.18))
	key.rotation.z = 0.0
	# a gold skull over the keystone (the Vault's mark)
	LegendEmperor.skull(_root, 0.42, Vector3(0, ARCH_TOP + 0.95, GATE_Z + 0.5), true, gold, false)
	# the roof of the vault, out of sight but for its dark
	U.box(_root, Vector3(ARCH_HALF * 2.0 + 7.0, 0.5, 12.0), wall, Vector3(0, 7.2, GATE_Z - 6.0))
	# torches either side of the arch
	var lamps := 0 if _low else 2
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (ARCH_HALF + 1.35), 3.3, GATE_Z + 0.45)
		U.box(_root, Vector3(0.14, 0.5, 0.14), trim, at - Vector3(0, 0.35, 0))
		U.cylinder(_root, 0.16, 0.2, gold, at - Vector3(0, 0.12, 0))
		_flame(at + Vector3(0, 0.22, 0), _room.flame)
		if lamps > 0:
			lamps -= 1
			var l := OmniLight3D.new()
			l.light_color = _room.flame
			l.light_energy = 1.8
			l.omni_range = 6.0
			l.position = at + Vector3(0, 0.6, 0.4)
			_root.add_child(l)
			_lamps.append(l)
	# inside: the look's own place (v711), a glow behind it all
	_build_inside(gold)
	var glow := MeshInstance3D.new()
	var gq := QuadMesh.new()
	gq.size = Vector2(12, 9)
	glow.mesh = gq
	_glow_mat = U.unlit(Color(_room.light, 0.0), U.soft_circle()).duplicate() as StandardMaterial3D
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.disable_fog = true
	glow.material_override = _glow_mat
	glow.position = Vector3(0, 2.6, -9.0)
	_root.add_child(glow)
	_inner = OmniLight3D.new()
	_inner.light_color = _room.light
	_inner.light_energy = 0.25
	_inner.omni_range = 9.0
	_inner.position = Vector3(0, 3.2, -4.5)
	_root.add_child(_inner)
	# shafts of light out of the arch, once it is open
	for k in 3:
		var sh := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(1.4 + 0.5 * k, 9.0)
		sh.mesh = sq
		var sm := U.unlit(Color(_room.light.lightened(0.15), 0.0), _shaft_tex()).duplicate() as StandardMaterial3D
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.disable_fog = true
		sh.material_override = sm
		sh.position = Vector3((k - 1) * 1.1, 2.2, GATE_Z + 2.6)
		sh.rotation = Vector3(-1.2, (k - 1) * 0.3, 0)
		_root.add_child(sh)
		_shafts.append(sm)
	# the key light on the gate (and later the hero), warm, from the camera's side
	var keyl := DirectionalLight3D.new()
	keyl.rotation = Vector3(deg_to_rad(-30), deg_to_rad(22), 0)
	keyl.light_color = Color(1.0, 0.86, 0.7)
	keyl.light_energy = 0.7
	_root.add_child(keyl)
	_lamps.append(keyl)
	# dust falling from the arch as the gate grinds up
	_dust = CPUParticles3D.new()
	var dq := QuadMesh.new()
	dq.size = Vector2(0.06, 0.06)
	var dm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.vertex_color_use_as_albedo = true
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dq.material = dm
	_dust.mesh = dq
	_dust.amount = 60 if _low else 160
	_dust.lifetime = 1.6
	_dust.emitting = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(ARCH_HALF, 0.1, 0.3)
	_dust.position = Vector3(0, ARCH_TOP - 0.1, GATE_Z + 0.3)
	_dust.direction = Vector3(0, -1, 0)
	_dust.spread = 20.0
	_dust.initial_velocity_min = 0.3
	_dust.initial_velocity_max = 1.2
	_dust.gravity = Vector3(0, -3.0, 0)
	_dust.scale_amount_min = 0.6
	_dust.scale_amount_max = 2.2
	_dust.color = Color(0.75, 0.66, 0.55, 0.7)
	_root.add_child(_dust)


## The wall over the arch: from the round top of the opening up to the wall's top.
func _arch_fill(m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var c := Vector2(0, ARCH_TOP - ARCH_HALF)
	var top := 10.0
	for i in n:
		var p0 := c + Vector2.from_angle(PI * i / n) * ARCH_HALF
		var p1 := c + Vector2.from_angle(PI * (i + 1) / n) * ARCH_HALF
		for face: float in [0.35, -0.35]:
			var z := GATE_Z + face
			EventLaunch._quad(st, Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p1.x, top, z), Vector3(p0.x, top, z), Vector3(0, 0, signf(face)))
		var nm := -Vector3((p0 + p1).x * 0.5 - c.x, (p0 + p1).y * 0.5 - c.y, 0).normalized()
		EventLaunch._quad(st, Vector3(p0.x, p0.y, GATE_Z + 0.35), Vector3(p0.x, p0.y, GATE_Z - 0.35), Vector3(p1.x, p1.y, GATE_Z - 0.35), Vector3(p1.x, p1.y, GATE_Z + 0.35), nm)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	_root.add_child(mi)


func _flame(at: Vector3, col := Color(1.0, 0.6, 0.25)) -> void:
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.75)
	f.mesh = q
	var m := U.unlit(col, U.soft_circle(), true).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f.material_override = m
	f.position = at
	_root.add_child(f)


static var _shaft: ImageTexture
static var _rim: StandardMaterial3D
static func _rim_mat() -> StandardMaterial3D:
	if _rim == null:
		_rim = StandardMaterial3D.new()
		_rim.albedo_color = Color(0.62, 0.4, 0.12)
		_rim.metallic = 0.6
		_rim.roughness = 0.35
	return _rim


## A shaft of light: bright down its middle, soft at the sides, fading to its far end.
static func _shaft_tex() -> ImageTexture:
	if _shaft:
		return _shaft
	var img := Image.create(32, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 32:
			var across := 1.0 - absf((x + 0.5) / 16.0 - 1.0)
			var along := 1.0 - (y + 0.5) / 64.0
			var a := pow(across, 2.0) * smoothstep(0.0, 0.35, along) * (0.35 + 0.65 * (1.0 - along))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_shaft = ImageTexture.create_from_image(img)
	return _shaft


# ---------------------------------------------------------------- the gate, chains and lock

func _build_gate() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.19, 0.21)
	iron.metallic = 0.6
	iron.roughness = 0.42
	_gate = Node3D.new()
	_gate.position = Vector3(0, 0, GATE_Z - 0.05)
	_root.add_child(_gate)
	var bars := 11
	for i in bars:
		var x := lerpf(-ARCH_HALF + 0.15, ARCH_HALF - 0.15, float(i) / (bars - 1))
		U.cylinder(_gate, 0.055, ARCH_TOP + 0.2, iron, Vector3(x, 0.25, 0))
		U.cone(_gate, 0.075, 0.32, iron, Vector3(x, 0.25, 0)).rotation.x = PI   # (spikes down into the floor)
	for y: float in [0.9, 2.1, 3.3, 4.5]:
		U.box(_gate, Vector3(ARCH_HALF * 2.0, 0.12, 0.1), iron, Vector3(0, y, 0.06))
	# the chains: two across the gate in an X, from rings in the wall to the lock
	var chain := StandardMaterial3D.new()
	chain.albedo_color = Color(0.46, 0.43, 0.42)
	chain.metallic = 0.7
	chain.roughness = 0.35
	var anchors := [Vector3(-ARCH_HALF - 0.9, 4.9, GATE_Z + 0.5), Vector3(ARCH_HALF + 0.9, 4.9, GATE_Z + 0.5),
		Vector3(-ARCH_HALF - 0.9, 0.35, GATE_Z + 0.5), Vector3(ARCH_HALF + 0.9, 0.35, GATE_Z + 0.5)]
	var ring_mat := U.mat(Color(0.3, 0.28, 0.28), 0.5)
	for a: Vector3 in anchors:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.1
		tm.outer_radius = 0.2
		ring.mesh = tm
		ring.material_override = ring_mat
		ring.position = a - Vector3(0, 0, 0.12)
		ring.rotation.x = PI * 0.5
		_root.add_child(ring)
		var half := Node3D.new()
		half.position = a
		_root.add_child(half)
		var to := LOCK_AT - a
		var ang := atan2(to.y, to.x)
		half.rotation.z = ang
		var ln := Vector2(to.x, to.y).length()
		var n := int(ln / 0.21)
		for k in n:
			var link := MeshInstance3D.new()
			var lm := TorusMesh.new()
			lm.inner_radius = 0.055
			lm.outer_radius = 0.11
			lm.rings = 10
			lm.ring_segments = 6
			link.mesh = lm
			link.material_override = chain
			link.position = Vector3(0.1 + k * 0.21, 0, 0)
			link.scale = Vector3(1.35, 1.0, 0.85)
			link.rotation = Vector3(PI * 0.5 if k % 2 == 0 else 0.0, 0, 0)
			half.add_child(link)
		_halves.append(half)
		_half_from.append(ang)
		# after the snap: the upper ones hang straight down from their rings, the lower ones
		# fall flat along the floor
		var upper := a.y > 2.0
		_half_to.append(-PI * 0.5 if upper else (PI if a.x > 0.0 else 0.0) + (0.08 if a.x > 0.0 else -0.08))
	# the lock: a fat gold padlock where the chains cross
	_lock = Node3D.new()
	_lock.position = LOCK_AT
	_root.add_child(_lock)
	_lock_mat = StandardMaterial3D.new()
	_lock_mat.albedo_color = _room.lock
	_lock_mat.metallic = 0.55
	_lock_mat.roughness = 0.3
	_lock_mat.emission_enabled = true
	_lock_mat.emission = _room.light.darkened(0.1)
	_lock_mat.emission_energy_multiplier = 0.0
	for side: float in [-1.0, 1.0]:
		var hb := Node3D.new()
		hb.position = Vector3(side * 0.19, 0, 0)
		_lock.add_child(hb)
		U.box(hb, Vector3(0.36, 0.56, 0.26), _lock_mat, Vector3.ZERO)
		U.box(hb, Vector3(0.38, 0.07, 0.29), _rim_mat(), Vector3(0, 0.26, 0))   # (a darker gold band top and bottom)
		U.box(hb, Vector3(0.38, 0.07, 0.29), _rim_mat(), Vector3(0, -0.26, 0))
		_lock_bits.append({"node": hb, "vel": Vector3(side * 3.0, 2.4, 0.45), "spin": Vector3(1.5, 2.0 * side, 5.0 * side)})
	var shackle := MeshInstance3D.new()
	var sm := TorusMesh.new()
	sm.inner_radius = 0.17
	sm.outer_radius = 0.25
	shackle.mesh = sm
	shackle.material_override = _lock_mat
	shackle.position = Vector3(0, 0.3, 0)   # (its lower half inside the body: a U on top)
	shackle.rotation.x = PI * 0.5
	_lock.add_child(shackle)
	_lock_bits.append({"node": shackle, "vel": Vector3(0.4, 3.6, 1.2), "spin": Vector3(5.0, 0, 3.0)})
	var dark := U.mat(Color(0.05, 0.03, 0.02), 0.9)
	var hole := U.cylinder(_lock, 0.055, 0.02, dark, Vector3(0, 0.02, 0.135))
	hole.rotation.x = PI * 0.5
	hole.position = Vector3(0, 0.02, 0.135)
	U.box(_lock, Vector3(0.05, 0.14, 0.02), dark, Vector3(0, -0.07, 0.137))
	_lock_light = OmniLight3D.new()
	_lock_light.light_color = _room.light
	_lock_light.light_energy = 0.0
	_lock_light.omni_range = 3.5
	_lock_light.position = LOCK_AT + Vector3(0, 0, 0.6)
	_root.add_child(_lock_light)
	# the coins: one stream from below the lens into the keyhole
	var coins := 14 if _low else 22
	for i in coins:
		var c := MeshInstance3D.new()
		c.mesh = LegendFinish.coin_mesh()
		c.material_override = LegendFinish.coin_material()
		c.visible = false
		c.scale = Vector3.ONE * 0.6
		_root.add_child(c)
		var at := 0.15 + 1.08 * float(i) / coins   # (the last one in a beat before the snap: the count reaches 0)
		var from := Vector3(randf_range(-1.6, 1.6), randf_range(-0.6, 0.4), 3.4)
		_coins.append({"node": c, "at": at, "from": from, "spin": randf_range(8.0, 14.0)})
	# the burst at the lock
	_sparks = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.08, 0.08)
	var pm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.vertex_color_use_as_albedo = true
	q.material = pm
	_sparks.mesh = q
	_sparks.amount = 50 if _low else 120
	_sparks.lifetime = 1.1
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.emitting = false
	_sparks.direction = Vector3(0, 0.3, 1)
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 6.5
	_sparks.gravity = Vector3(0, -6.0, 0)
	_sparks.color = _room.light.lightened(0.25)
	_sparks.position = LOCK_AT
	_root.add_child(_sparks)


# ---------------------------------------------------------------- the hero

func _build_hero() -> void:
	_hero_pivot = Node3D.new()
	_hero_pivot.position = HERO_FROM
	_root.add_child(_hero_pivot)
	_hero = CharacterVisual.new()
	_hero.outline_me = true
	_hero_pivot.add_child(_hero)
	if not def.is_empty():
		_hero.build(Heroes.look(def, true))
		if def.has("aura") and str(def.aura) != "":
			_hero.add_child(LookFx.aura_fx(def.aura, true))
	for c in _hero.get_children():
		if c is LegendFinish.Show:
			_show = c
			_show.visible = false
			_show.process_mode = Node.PROCESS_MODE_DISABLED
		elif c is LegendGrand and str((c as LegendGrand).kind) == "emperor":
			_grand = c
			(c as LegendGrand).hold = true
	if legend_id in ["wyrm", "mimic"]:
		_pet = _hero.get_node_or_null("LegendPet") as Node3D
		if _pet:
			_pet_base = _pet.position
			_pet.visible = false
	# In the dark behind the bars until the gate lifts (lab 1: lit bright from the first frame,
	# the hero gave the reveal away): on a layer of their own that the lamps leave out.
	for n in _hero.find_children("*", "VisualInstance3D", true, false):
		if (n as VisualInstance3D).layers != 0:   # (Dec 20: a weapon a forged one replaces stays hidden)
			(n as VisualInstance3D).layers = HERO_LAYER
	_lamps.append(_lock_light)
	for l in _lamps:
		l.light_cull_mask = 0xFFFFF & ~HERO_LAYER
	_ring = LookFx.ring(_room.light.lightened(0.3), _room.light.darkened(0.15), "flow", 1.2, 0.5, 1.0, 2)   # (v711: in the place's own light)
	_ring.position = HERO_TO + Vector3(0, 0.03, 0)
	_ring.visible = false
	_root.add_child(_ring)


# ---------------------------------------------------------------- the words

func _build_words() -> void:
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0, 0.92)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		_bars.append(b)
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 0.95, 0.8, 0)
	Hud.full(_flash)
	add_child(_flash)
	_head = Hud.label(str(_room.name), 40, _room.lock.lightened(0.2) if legend_id in ["soul_harvest", "starfall", "wyrm"] else Hud.GOLD)
	_head.label_settings.outline_size = 10
	_head.label_settings.outline_color = Hud.INK
	_head.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_head)
	_count = Hud.label(Hud.thousands(price), 64, Hud.GOLD)
	_count.label_settings.outline_size = 14
	_count.label_settings.outline_color = Hud.INK
	_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_count)
	_unlocked = Hud.label("UNLOCKED!", 44, Color(1.0, 0.9, 0.55))
	_unlocked.label_settings.outline_size = 12
	_unlocked.label_settings.outline_color = Hud.INK
	_unlocked.autowrap_mode = TextServer.AUTOWRAP_OFF
	_unlocked.modulate.a = 0.0
	add_child(_unlocked)
	_name = Hud.label(str(Legends.def(legend_id).get("name", "")).to_upper(), 88, Color(1.0, 0.86, 0.42))
	_name.label_settings.outline_size = 20
	_name.label_settings.outline_color = Hud.INK
	_name.label_settings.shadow_color = Color(0.4, 0.15, 0.0, 0.7)
	_name.label_settings.shadow_size = 16
	_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name.modulate.a = 0.0
	add_child(_name)


func _lay_words() -> void:
	var vs := size if size.x > 2.0 else get_viewport_rect().size
	var bar := vs.y * 0.075
	var bin := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(FADE_AT - 0.1, FADE_AT + 0.3, t))
	_bars[0].size = Vector2(vs.x, bar)
	_bars[0].position = Vector2(0, lerpf(-bar, 0.0, bin))
	_bars[1].size = Vector2(vs.x, bar * 1.6)
	_bars[1].position = Vector2(0, vs.y - bar * 1.6 * bin)
	_head.size = _head.get_minimum_size()
	_head.position = Vector2((vs.x - _head.size.x) * 0.5, _bars[0].position.y + (bar - _head.size.y) * 0.5)
	_count.size = _count.get_minimum_size()
	_count.position = Vector2((vs.x - _count.size.x) * 0.5, _bars[1].position.y + (bar * 1.6 - _count.size.y) * 0.5)
	var fit := minf(1.0, (vs.x - 70.0) / maxf(1.0, _name.get_minimum_size().x))
	_name.size = _name.get_minimum_size()
	_name.pivot_offset = _name.size * 0.5
	# (v711: in the bottom band, under the hero: the end shot holds on the face, which the name
	# at a fifth of the way down covered)
	var name_y := vs.y - bar * 1.6 * 0.5 - 4.0
	_name.position = Vector2(vs.x * 0.5, name_y) - _name.size * 0.5
	var k := clampf((t - MOVE - 0.05) / 0.22, 0.0, 1.0)
	_name.scale = Vector2.ONE * fit * (lerpf(2.4, 1.0, k * k) if k < 1.0 else 1.0)
	_unlocked.size = _unlocked.get_minimum_size()
	_unlocked.position = Vector2((vs.x - _unlocked.size.x) * 0.5, name_y - _name.size.y * 0.5 * fit - _unlocked.size.y - 2.0)


# ---------------------------------------------------------------- the shots

const SHOTS := [
	[0.0, Vector3(0.0, 2.45, 2.9), Vector3(0.0, 2.4, -2.0)],
	[1.55, Vector3(0.0, 2.55, 3.8), Vector3(0.0, 2.4, -2.0)],
	[2.05, Vector3(0.0, 2.7, 6.6), Vector3(0.0, 2.5, -2.0)],
	[3.0, Vector3(0.5, 2.0, 7.0), Vector3(0.0, 1.8, -2.5)],
	[4.25, Vector3(1.3, 1.65, 5.2), Vector3(-0.1, 1.25, 0.5)],
	[LEN, Vector3(1.6, 1.75, 5.7), Vector3(-0.1, 1.3, 0.5)],
]


func _pose(delta: float) -> void:
	var s := EventLaunch._along(_shots(), t)
	var pos: Vector3 = s[0]
	if _shake > 0.001:
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
		_shake = move_toward(_shake, 0.0, delta * 1.2)
	_cam.position = pos
	_cam.look_at(s[1])
	# coins into the lock, the lock heating, the chains straining
	var paid := 0
	for c: Dictionary in _coins:
		var node := c.node as MeshInstance3D
		var u := (t - float(c.at)) / 0.42
		if u < 0.0 or u > 1.0:
			if u > 1.0:
				paid += 1
				node.visible = false
			continue
		node.visible = true
		var from: Vector3 = _cam.position + (c.from as Vector3) * Vector3(1, 1, 0) + Vector3(0, -1.5, -0.9)
		var to := LOCK_AT + Vector3(0, -0.04, 0.12)
		var p := from.lerp(to, u)
		p.y += sin(u * PI) * 0.9
		node.position = p
		node.rotation = Vector3(t * float(c.spin), t * 3.0, 0)
		node.scale = Vector3.ONE * lerpf(0.75, 0.35, u * u)   # (lab 1: 1.6 at the lens hid the lock)
	if paid > _ticks and t < SNAP:
		_ticks = paid
		Sfx.play("chest_tick" if Sfx.has("chest_tick") else "coin", 0.5, 0.85 + 0.5 * float(paid) / _coins.size())
	var heat := clampf(float(paid) / maxf(1.0, _coins.size()), 0.0, 1.0)
	if t < SNAP:
		_lock_mat.emission_energy_multiplier = 0.15 + 1.6 * heat * heat
		_lock_light.light_energy = 0.4 + 3.0 * heat
		_lock.position = LOCK_AT + Vector3(sin(t * 61.0), cos(t * 47.0), 0) * 0.025 * heat * heat
		for i in _halves.size():
			_halves[i].rotation.z = _half_from[i] + sin(t * 40.0 + i * 1.7) * 0.012 * heat
		_count.text = Hud.thousands(roundi(lerpf(price, 0.0, heat)))
	# after the snap: the halves swing down on their rings, the loose links and the lock fly
	if t >= SNAP:
		_count.text = "0"   # (lab: in 0.1 s steps the last coin's tick fell after the snap, 45,455 was left)
		var v := t - SNAP
		for i in _halves.size():
			var k := 1.0 - exp(-5.0 * v) * cos(v * 9.0)
			_halves[i].rotation.z = lerp_angle(_half_from[i], _half_to[i], clampf(k, 0.0, 1.15))
		for l: Dictionary in _links + _lock_bits:
			var node := l.node as Node3D
			if not is_instance_valid(node):
				continue
			var vel: Vector3 = l.vel
			vel.y -= 9.0 * delta
			node.position += vel * delta
			if node.global_position.y < 0.12 and vel.y < 0.0:
				vel.y *= -0.35
				vel.x *= 0.6
				vel.z *= 0.6
			l.vel = vel
			node.rotation += (l.spin as Vector3) * delta
		_lock_light.light_energy = 6.0 * exp(-6.0 * v)
		_lock_mat.emission_energy_multiplier = 1.2 * exp(-5.0 * v)
	# the gate grinds up; the vault's light floods out
	var lift := clampf((t - LIFT) / LIFT_LEN, 0.0, 1.0)
	var lk := lift * lift * (3.0 - 2.0 * lift)
	_gate.position.y = lk * (ARCH_TOP + 0.6)
	_gate.position.x = sin(t * 38.0) * 0.012 * float(lift > 0.0 and lift < 1.0)
	_inner.light_energy = 0.25 + 3.2 * lk
	_glow_mat.albedo_color = Color(_room.light, 0.12 + 0.6 * lk)
	var sc: Color = _room.light.lightened(0.15)
	for i in _shafts.size():
		_shafts[i].albedo_color = Color(sc, (0.16 - 0.03 * i) * lk * (0.85 + 0.15 * sin(t * 2.0 + i)))
	# the hero walks out
	var w := clampf((t - WALK) / (WALK_END - WALK), 0.0, 1.0)
	_hero_pivot.position = HERO_FROM.lerp(HERO_TO, w * (2.0 - w) * 0.35 + w * 0.65)
	# (a hero model looks down -Z: turned round to walk at the camera, then a little to its side)
	_hero_pivot.rotation.y = PI + lerpf(0.0, _turn(), smoothstep(WALK_END - 0.2, MOVE + 0.3, t))
	_finale(delta)


func _process(delta: float) -> void:
	var d := delta
	if OS.is_debug_build() and OS.has_environment("LAUNCH_DT"):   # (the lab: even steps)
		d = float(OS.get_environment("LAUNCH_DT"))
	t += d
	_once()
	_pose(d)
	_lay_words()
	var f := 0.0
	if t >= SNAP:
		f = 0.28 * (1.0 - smoothstep(SNAP, SNAP + 0.25, t))   # (lab 1: 0.5 washed the burst milky)
	if t >= MOVE:
		f = maxf(f, 0.25 * (1.0 - smoothstep(MOVE, MOVE + 0.25, t)))
	_flash.color.a = f
	_head.modulate.a = smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(SNAP - 0.05, SNAP + 0.15, t))
	_count.modulate.a = smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(SNAP + 0.1, SNAP + 0.4, t))
	var off := 1.0 - smoothstep(FADE_AT - 0.2, FADE_AT + 0.15, t)
	_name.modulate.a = smoothstep(MOVE + 0.03, MOVE + 0.1, t) * off
	_unlocked.modulate.a = smoothstep(MOVE + 0.25, MOVE + 0.45, t) * off
	var a := 1.0 - smoothstep(FADE_AT, LEN, t)
	if _end_at >= 0.0:
		a = minf(a, 1.0 - clampf((t - _end_at) / 0.25, 0.0, 1.0))
	modulate.a = a
	if t >= LEN or (_end_at >= 0.0 and t >= _end_at + 0.25):
		set_process(false)
		if not _fade_sent:
			_fade_sent = true
			finished.emit()
		queue_free()


func _once() -> void:
	if t >= SNAP and not _done.has("snap"):
		_done.snap = true
		_shake = 0.22
		_sparks.restart()
		_sparks.emitting = true
		Sfx.play("chest_snap" if Sfx.has("chest_snap") else "boom", 1.0)
		Sfx.play("boom", 0.55)
		if Game.vibration:
			Input.vibrate_handheld(120)
		# a few links break off where the chains met and fly
		var chain := (_halves[0].get_child(0) as MeshInstance3D).material_override
		for i in (6 if _low else 10):
			var link := MeshInstance3D.new()
			var lm := TorusMesh.new()
			lm.inner_radius = 0.055
			lm.outer_radius = 0.11
			link.mesh = lm
			link.material_override = chain
			link.position = LOCK_AT + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), 0.1)
			link.scale = Vector3(1.35, 1.0, 0.85)
			_root.add_child(link)
			var ang := randf() * TAU
			_links.append({"node": link, "vel": Vector3(cos(ang) * randf_range(2.0, 4.0), randf_range(1.5, 4.5), randf_range(0.8, 2.6)), "spin": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))})
		# the lock's halves fly apart (they were parts of it: now free in the room)
		for b: Dictionary in _lock_bits:
			var node := b.node as Node3D
			var gt := node.global_transform
			node.get_parent().remove_child(node)
			_root.add_child(node)
			node.global_transform = gt
	if t >= LIFT and not _done.has("lift"):
		_done.lift = true
		for l in _lamps:
			l.light_cull_mask = 0xFFFFF
		_dust.emitting = true
		_shake = maxf(_shake, 0.06)
		Sfx.play("slam", 0.55, 0.6)
		Sfx.play("chest_rattle" if Sfx.has("chest_rattle") else "slam", 0.5, 0.6)
	if t >= LIFT + LIFT_LEN and not _done.has("lifted"):
		_done.lifted = true
		_dust.emitting = false
		Sfx.play("slam", 0.45, 0.8)
	if t >= WALK and not _done.has("walk"):
		_done.walk = true
		for n: String in ["Walking_A", "Walking_B", "Running_A"]:
			if _hero.play_named(n):
				break
	if t >= WALK_END and not _done.has("stop"):
		_done.stop = true
		_hero.set_moving(false)
		_hero.play_named("Idle")
	if t >= MOVE and not _done.has("move"):
		_done.move = true
		_move()
	if t >= MOVE + RISE_LEN and legend_id in ["wyrm", "mimic"] and not _done.has("pet"):
		_done.pet = true
		_pet_move()
	if t >= MOVE + THRONE_AFTER and legend_id == "emperor" and not _done.has("throne"):
		_done.throne = true
		# the throne rises behind him out of the skulls, and he sits
		if _grand:
			(_grand as LegendGrand).hold = false
			(_grand as LegendGrand).rise_on_stage()
		_shake = 0.14
		_sparks.position = _hero_pivot.to_global(Vector3(0, 0.9, 0.35))
		_sparks.direction = Vector3.UP
		_sparks.restart()
		_sparks.emitting = true
		Sfx.play("slam", 0.8, 0.7)
		if Game.vibration:
			Input.vibrate_handheld(90)


## The look's own move, and the ring and the gold at the hero's feet.
func _move() -> void:
	_ring.visible = true
	_ring.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(_ring, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sparks.position = HERO_TO + Vector3(0, 0.4, 0)
	_sparks.direction = Vector3.UP
	_sparks.spread = 50.0
	_sparks.restart()
	_sparks.emitting = true
	Sfx.play("victory", 0.75)
	if Game.vibration:
		Input.vibrate_handheld(80)
	var kind := legend_id
	_finale_start()
	match kind:
		"emperor":
			# (v711: the skulls fly in first; the throne rises out of them, _once "throne")
			_shake = 0.06
		"starfall":
			for g in _hero.get_children():
				if g is LegendGrand:
					(g as LegendGrand).meteors_in(_root, _hero_pivot.global_position)
			_hero.attack(true)
		"phoenix":
			for w in _hero.get_children():
				if w is LegendWings:
					(w as LegendWings).beat_now(_hero_pivot)
			_hero.attack()
		"soul_harvest":
			if _show:
				_show.visible = true
				_show.process_mode = Node.PROCESS_MODE_INHERIT
			_hero.attack()
		_:
			_hero.attack()   # (v711: the Wyrm and the Mimic make their move once out of their heap, _pet_move)


## v711: the pet's own move, once it is out of its heap.
func _pet_move() -> void:
	match legend_id:
		"wyrm":
			var pet := _hero.get_node_or_null("LegendPet")
			if pet:
				pet.set("_breath_at", (pet.get("_head_at") as Vector3) + Vector3(0.9, 0.0, 1.1))
				pet.set("_breath", 1.6)
				pet.set("_breath_wait", 3.0)
		"mimic":
			# it spits a fountain of the gold it has eaten
			var pet := _hero.get_node_or_null("LegendPet") as Node3D
			var from := (pet.global_position if pet else _hero_pivot.global_position) + Vector3(0, 0.45, 0)
			for i in (8 if _low else 16):
				var c := MeshInstance3D.new()
				c.mesh = LegendFinish.coin_mesh()
				c.material_override = LegendFinish.coin_material()
				c.scale = Vector3.ONE * 0.5
				_root.add_child(c)
				c.global_position = from
				var ang := randf() * TAU
				_links.append({"node": c, "vel": Vector3(cos(ang) * randf_range(0.6, 1.8), randf_range(3.5, 5.5), absf(sin(ang)) * randf_range(0.4, 1.6)), "spin": Vector3(randf_range(-12, 12), randf_range(-6, 6), 0)})
			Sfx.play("coin", 0.7)


# ---------------------------------------------------------------- v711: each look's own place

const THRONE_AFTER := 0.34   # (the Emperor's skulls reach the throne's place first)
const RISE_LEN := 0.45       # (a pet out of its heap)
const FLARE_LEN := 0.8
## (lab 1: the sculpted heroes stand about 1.9 m with big heads, so the old end shot was
## already on the face, and the look's own ending played cramped in it, the Wyrm's heap hidden
## behind the hero.) Now the camera is back for the ending, WIDE at the move, then moves in to
## FACE and holds: [eye, looking at].
const WIDE := {
	"mimic": [Vector3(1.1, 2.1, 7.8), Vector3(0.3, 0.95, 0.8)],
	"soul_harvest": [Vector3(1.9, 2.3, 8.6), Vector3(-0.2, 1.0, 0.3)],
	"phoenix": [Vector3(0.6, 2.3, 8.6), Vector3(0.0, 1.5, 0.4)],
	"wyrm": [Vector3(1.6, 2.4, 8.4), Vector3(0.5, 1.3, 0.4)],
	"starfall": [Vector3(1.6, 2.4, 8.4), Vector3(-0.2, 1.0, 0.3)],
	"emperor": [Vector3(0.8, 2.3, 8.3), Vector3(0.0, 1.4, 0.3)],
}
const FACE := {
	"mimic": [Vector3(1.3, 1.65, 5.3), Vector3(0.1, 1.25, 0.7)],
	"soul_harvest": [Vector3(1.1, 1.7, 5.4), Vector3(0.0, 1.3, 0.6)],
	"phoenix": [Vector3(1.1, 1.8, 5.6), Vector3(0.0, 1.4, 0.6)],
	"wyrm": [Vector3(1.7, 1.85, 5.6), Vector3(0.25, 1.4, 0.6)],
	"starfall": [Vector3(1.3, 1.9, 5.9), Vector3(0.0, 1.4, 0.6)],   # (its crown of stars stands tall)
	"emperor": [Vector3(1.1, 1.85, 5.6), Vector3(0.0, 1.45, 0.5)],
}
## The skulls that build the Emperor's throne, on the hero's pivot (its +Z is behind him):
## [where, stays]. Most sink into the throne as it rises; the rest land round its foot.
const THRONE_SKULLS := [
	[Vector3(0, 1.95, 0.45), false], [Vector3(-0.42, 1.8, 0.45), false], [Vector3(0.42, 1.8, 0.45), false],
	[Vector3(-0.55, 1.0, 0.1), false], [Vector3(0.55, 1.0, 0.1), false], [Vector3(0, 1.3, 0.5), false],
	[Vector3(-0.3, 0.6, 0.45), false], [Vector3(0.3, 0.6, 0.45), false],
	[Vector3(-0.85, 0.13, 0.05), true], [Vector3(0.85, 0.13, 0.05), true], [Vector3(-0.72, 0.13, 0.6), true],
	[Vector3(0.72, 0.13, 0.6), true], [Vector3(-0.95, 0.13, -0.4), true], [Vector3(0.95, 0.13, -0.4), true],
]
var _keys: Array = []
var _launch: Array[Vector3] = []   # (the Emperor's skull piles by the path)


func _turn() -> float:
	return 0.75 if legend_id == "starfall" else 0.3   # (the Mantle turns so its night sky shows)


## Where a point on the hero (their pivot, as the walk-out leaves it) will stand in the room.
func _final_spot(local: Vector3) -> Vector3:
	return HERO_TO + Basis(Vector3.UP, PI + _turn()) * local


## The camera's way: the gate, the walk-out and the move as before, then in on the face.
func _shots() -> Array:
	if not _keys.is_empty():
		return _keys
	var wide: Array = WIDE.get(legend_id, WIDE.mimic)
	var face: Array = FACE.get(legend_id, FACE.mimic)
	_keys = SHOTS.slice(0, SHOTS.size() - 2)   # (the gate, the lift, the walk-out)
	_keys.append([WALK_END, wide[0], wide[1]])
	_keys.append([FACE_FROM, (wide[0] as Vector3).lerp(wide[1], 0.04), wide[1]])
	_keys.append([FACE_AT, face[0], face[1]])
	_keys.append([LEN, (face[0] as Vector3).lerp(face[1], 0.05), face[1]])
	return _keys


func _build_inside(gold: Material) -> void:
	match legend_id:
		"soul_harvest":
			_inside_graves()
		"phoenix":
			_inside_embers()
		"wyrm":
			_inside_bones()
		"starfall":
			_inside_stars()
		"emperor":
			_inside_hall(gold)
		_:
			_inside_gold(gold)


const HEAPS := [[Vector3(-2.4, 0, -6.8), 1.5], [Vector3(2.5, 0, -7.2), 1.8], [Vector3(-0.2, 0, -8.6), 2.2], [Vector3(3.6, 0, -4.4), 1.0], [Vector3(-3.5, 0, -4.8), 1.1]]

## The Mimic's hoard: heaps of gold, chests against the walls, and a heap by the path.
func _inside_gold(gold: Material) -> void:
	for hp: Array in HEAPS:
		var heap := U.sphere(_root, 1.0, gold, hp[0])
		var r: float = hp[1]
		heap.scale = Vector3(r, r * 0.45, r)
	var wood := U.mat(Color(0.36, 0.2, 0.1), 0.8)
	for c: Array in [[Vector3(-3.1, 0, -6.2), 0.5], [Vector3(3.0, 0, -6.0), -0.45], [Vector3(1.4, 0, -8.9), 0.15]]:
		var ch := Node3D.new()
		ch.position = c[0]
		ch.rotation.y = c[1]
		_root.add_child(ch)
		U.box(ch, Vector3(1.0, 0.58, 0.66), wood, Vector3(0, 0.29, 0))
		U.box(ch, Vector3(1.04, 0.24, 0.7), wood, Vector3(0, 0.7, 0))
		for x: float in [-0.36, 0.36]:
			U.box(ch, Vector3(0.1, 0.84, 0.72), gold, Vector3(x, 0.42, 0))
		U.box(ch, Vector3(0.2, 0.22, 0.06), gold, Vector3(0, 0.55, 0.36))
	# the heap the Mimic bursts out of, beside where the hero stops
	_heap_at = _final_spot(LegendPet.STAGE_SPOT.mimic)
	var big := U.sphere(_root, 1.0, gold, _heap_at)
	big.scale = Vector3(0.62, 0.26, 0.62)
	for i in (8 if _low else 16):
		var a := randf() * TAU
		var d := sqrt(randf()) * 0.5
		var c := MeshInstance3D.new()
		c.mesh = LegendFinish.coin_mesh()
		c.material_override = LegendFinish.coin_material()
		c.scale = Vector3.ONE * 0.5
		c.position = _heap_at + Vector3(cos(a) * d, 0.26 * sqrt(maxf(0.0, 1.0 - d * d / 0.39)) + 0.02, sin(a) * d)
		c.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5))
		_root.add_child(c)
		_heap_bits.append(c)


## A bone: a shaft with two knobs at each end, lying where it fell.
func _bone(at: Vector3, length: float, m: Material) -> Node3D:
	length = snappedf(length, 0.05)
	var b := Node3D.new()
	b.position = at
	b.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, PI * 0.5 + randf_range(-0.45, 0.45))
	_root.add_child(b)
	U.cylinder(b, 0.032, length, m, Vector3(0, -length * 0.5, 0))
	for e: float in [-1.0, 1.0]:
		for sd: float in [-1.0, 1.0]:
			U.sphere(b, 0.045, m, Vector3(sd * 0.032, e * length * 0.5, 0))
	return b


## A heap of bones and skulls on a low mound; `bits`: its top flies when something bursts out.
func _bone_heap(at: Vector3, r: float, m: Material, bits: bool) -> void:
	var dirt := U.mat(Color(0.2, 0.16, 0.14), 0.95)
	var mound := U.sphere(_root, 1.0, dirt, at)
	mound.scale = Vector3(r, r * 0.3, r)
	var n := int((10.0 + r * 10.0) * (0.6 if _low else 1.0))
	for i in n:
		var a := randf() * TAU
		var d := sqrt(randf()) * r * 0.85
		var p := at + Vector3(cos(a) * d, r * 0.3 * sqrt(maxf(0.0, 1.0 - d * d / (r * r))) + 0.04, sin(a) * d)
		var b := _bone(p, randf_range(0.3, 0.5) * clampf(r, 0.7, 1.3), m)
		if bits and d < r * 0.7:
			_heap_bits.append(b)
	for i in int(1.0 + r * 2.0):
		var a := randf() * TAU
		var d := sqrt(randf()) * r * 0.5
		var p := at + Vector3(cos(a) * d, r * 0.3 * sqrt(maxf(0.0, 1.0 - d * d / (r * r))) + 0.1, sin(a) * d)
		var sk := LegendEmperor.skull(_root, randf_range(0.22, 0.3), p, false, null, false)
		sk.rotation = Vector3(randf_range(-0.4, 0.2), randf_range(-0.8, 0.8), randf_range(-0.3, 0.3))
		if bits:
			_heap_bits.append(sk)


## The Bone Wyrm's cave: heaps of bones in the vault, and a heap by the path it bursts out of.
func _inside_bones() -> void:
	var bone := U.mat(Color(0.86, 0.82, 0.72), 0.75)
	for hp: Array in HEAPS:
		_bone_heap(hp[0], float(hp[1]) * 0.85, bone, false)
	_heap_at = _final_spot(Vector3(LegendPet.WYRM_STAGE_X, 0, 0.4))
	_bone_heap(_heap_at, 0.75, bone, true)
	# a great skull set in the vault's far end, its eyes lit
	var big := LegendEmperor.skull(_root, 1.3, Vector3(0, 2.4, -9.6), true, null, true)
	big.rotation.x = -0.1


## The Soul Harvest's graveyard: gravestones and crosses in the vault and by the path, mist.
func _inside_graves() -> void:
	var stone := U.mat(Color(0.34, 0.37, 0.36), 0.92)
	var moss := U.mat(Color(0.2, 0.3, 0.19), 0.95)
	var dirt := U.mat(Color(0.18, 0.15, 0.12), 0.95)
	var at := [[Vector3(-2.6, 0, -5.2), 0.2], [Vector3(-1.2, 0, -7.4), -0.15], [Vector3(1.2, 0, -6.6), 0.1], [Vector3(2.7, 0, -5.0), -0.25],
		[Vector3(-3.2, 0, -7.9), 0.3], [Vector3(2.9, 0, -8.2), -0.1], [Vector3(0.1, 0, -9.0), 0.0], [Vector3(-1.75, 0, 0.0), -0.25], [Vector3(1.75, 0, 0.0), 0.25]]
	for i in at.size():
		var g := Node3D.new()
		g.position = at[i][0]
		g.rotation = Vector3(randf_range(-0.08, 0.04), at[i][1], randf_range(-0.12, 0.12))
		_root.add_child(g)
		if i % 3 == 1:
			U.box(g, Vector3(0.16, 1.05, 0.14), stone, Vector3(0, 0.52, 0))
			U.box(g, Vector3(0.62, 0.15, 0.14), stone, Vector3(0, 0.74, 0))
		else:
			U.box(g, Vector3(0.62, 0.64, 0.16), stone, Vector3(0, 0.32, 0))
			var top := U.cylinder(g, 0.31, 0.16, stone)
			top.position = Vector3(0, 0.64, 0)
			top.rotation.x = PI * 0.5
		U.box(g, Vector3(0.76, 0.08, 0.3), moss, Vector3(0, 0.04, 0))
		var mound := U.sphere(g, 1.0, dirt, Vector3(0, 0, 0.5))
		mound.scale = Vector3(0.36, 0.1, 0.5)
	# a low green mist over the floor of the vault and round the path
	for mp: Array in [[Vector3(0, 0.05, -6.0), Vector2(10, 7)], [Vector3(0, 0.05, 0.4), Vector2(6, 3)]]:
		var mist := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = mp[1]
		mist.mesh = q
		var mm := U.unlit(Color(_room.light, 0.16), U.soft_circle()).duplicate() as StandardMaterial3D
		mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mm.disable_fog = true
		mist.material_override = mm
		mist.position = mp[0]
		_root.add_child(mist)
	_flare = _flare_maker(Color(0.55, 1.0, 0.75), Vector3(2.0, 0.1, 0.5), 2.0, 1.2)
	_flare.position = Vector3(0, 0.1, 0.3)
	_ground_wave = _wave_maker(_room.light)


## The Phoenix's ember nest: glowing coals in the vault, embers rising, and a nest of twigs
## round the spot where the hero stops.
func _inside_embers() -> void:
	var rock := U.mat(Color(0.13, 0.09, 0.08), 0.9)
	var coal := U.mat(Color(1.0, 0.42, 0.12), 0.6, 3.0)
	for hp: Array in HEAPS:
		var r: float = float(hp[1]) * 0.8
		var heap := U.sphere(_root, 1.0, rock, hp[0])
		heap.scale = Vector3(r, r * 0.4, r)
		for i in int(4 + r * 3):
			var a := randf() * TAU
			var d := sqrt(randf()) * r * 0.75
			var p: Vector3 = hp[0] + Vector3(cos(a) * d, r * 0.4 * sqrt(maxf(0.0, 1.0 - d * d / (r * r))), sin(a) * d)
			U.sphere(_root, snappedf(randf_range(0.08, 0.16), 0.02), coal, p)
	var emb := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var pm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.vertex_color_use_as_albedo = true
	pm.disable_fog = true
	q.material = pm
	emb.mesh = q
	emb.amount = 30 if _low else 80
	emb.lifetime = 3.0
	emb.preprocess = 3.0
	emb.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emb.emission_box_extents = Vector3(3.6, 0.2, 2.6)
	emb.position = Vector3(0, 0.3, -6.4)
	emb.direction = Vector3.UP
	emb.spread = 25.0
	emb.initial_velocity_min = 0.4
	emb.initial_velocity_max = 1.2
	emb.gravity = Vector3(0, 0.5, 0)
	emb.color = Color(1.0, 0.55, 0.2)
	_root.add_child(emb)
	# the nest: two rings of twigs round the hero's feet, coals in the middle
	var twig := U.mat(Color(0.27, 0.16, 0.09), 0.95)
	for layer in 2:
		for i in 14:
			var a := TAU * i / 14.0 + layer * 0.22
			var r := 0.62 + layer * 0.07
			var tw := U.box(_root, Vector3(0.6, 0.06, 0.06), twig, HERO_TO + Vector3(cos(a) * r, 0.05 + layer * 0.09, sin(a) * r))
			tw.rotation = Vector3(randf_range(-0.25, 0.25), a + PI * 0.5 + randf_range(-0.3, 0.3), randf_range(-0.2, 0.2))
	for i in 9:
		var a := randf() * TAU
		var d := randf_range(0.15, 0.48)
		U.sphere(_root, snappedf(randf_range(0.06, 0.1), 0.02), coal, HERO_TO + Vector3(cos(a) * d, 0.03, sin(a) * d))
	if not _low:
		_nest_light = OmniLight3D.new()
		_nest_light.light_color = Color(1.0, 0.5, 0.2)
		_nest_light.light_energy = 0.6
		_nest_light.omni_range = 2.8
		_nest_light.position = HERO_TO + Vector3(0, 0.35, 0.35)
		_root.add_child(_nest_light)
		_lamps.append(_nest_light)
	_flare = _flare_maker(Color(1.0, 0.55, 0.15), Vector3(0.5, 0.05, 0.5), 3.5, 0.9)
	_flare.position = HERO_TO + Vector3(0, 0.1, 0)
	_ground_wave = _wave_maker(Color(1.0, 0.5, 0.15))


## The Starfall Mantle's vault: a night sky at its far end, star crystals, and a ring of stars
## on the floor where the hero stops.
func _inside_stars() -> void:
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(12.5, 7.4)
	sky.mesh = q
	var sm := U.unlit(Color.WHITE, _star_tex()).duplicate() as StandardMaterial3D
	sm.disable_fog = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	sky.material_override = sm
	sky.position = Vector3(0, 3.6, -9.6)
	_root.add_child(sky)
	var gem := U.mat(Color(0.5, 0.66, 1.0), 0.25, 1.3)
	for hp: Array in HEAPS:
		var r: float = float(hp[1]) * 0.6
		for i in 4:
			var c := U.cone(_root, snappedf(randf_range(0.12, 0.24) * r, 0.02), snappedf(randf_range(0.6, 1.3) * r, 0.05), gem, hp[0] + Vector3(randf_range(-0.4, 0.4) * r, 0, randf_range(-0.4, 0.4) * r))
			c.rotation = Vector3(randf_range(-0.45, 0.45), 0, randf_range(-0.45, 0.45))
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	ring.mesh = tm
	_ring_mat = U.unlit(Color(0.6, 0.75, 1.0, 0.12)).duplicate() as StandardMaterial3D
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ring_mat.disable_fog = true
	ring.material_override = _ring_mat
	ring.position = HERO_TO + Vector3(0, 0.02, 0)
	ring.scale = Vector3(1, 0.2, 1)
	_root.add_child(ring)
	var star_m := U.unlit(Color(0.85, 0.92, 1.0), U.soft_circle(), true).duplicate() as StandardMaterial3D
	star_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	star_m.disable_fog = true
	for a: float in [0.3, 1.1, 1.7, 2.6, 3.4, 4.3, 5.0, 5.8]:
		var st := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.42, 0.42)
		st.mesh = sq
		st.material_override = star_m
		st.position = HERO_TO + Vector3(cos(a) * 0.965, 0.08, sin(a) * 0.965)
		st.scale = Vector3.ONE * 0.15
		_root.add_child(st)
		_ring_stars.append(st)
	_ground_wave = _wave_maker(Color(0.6, 0.75, 1.0))


static var _stars: ImageTexture
static func _star_tex() -> ImageTexture:
	if _stars:
		return _stars
	var w := 256
	var h := 152
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var k := float(y) / h
		var c := Color(0.02, 0.025, 0.09).lerp(Color(0.07, 0.05, 0.18), k)
		for x in w:
			var band := exp(-pow((float(x) / w - 0.35 - 0.3 * k) / 0.12, 2.0)) * 0.08   # (a faint milky way)
			img.set_pixel(x, y, Color(c.r + band * 0.7, c.g + band * 0.75, c.b + band))
	var rng := RandomNumberGenerator.new()
	rng.seed = 711
	for i in 260:
		var x := rng.randi_range(1, w - 2)
		var y := rng.randi_range(1, h - 2)
		var b := rng.randf_range(0.45, 1.0)
		var col := Color(b, b, minf(1.0, b + 0.15))
		img.set_pixel(x, y, col)
		if b > 0.9:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixel(x + d.x, y + d.y, col * 0.6)
	_stars = ImageTexture.create_from_image(img)
	return _stars


## The Bone Emperor's throne hall: a red carpet up to where he stops, banners, skull piles in
## the vault and two by the path, where the skulls that build his throne come from.
func _inside_hall(gold: Material) -> void:
	var red := U.mat(Color(0.52, 0.06, 0.05), 0.85)
	U.floor_quad(_root, Vector2(1.5, 9.0), red, Vector3(0, 0.015, -3.3))
	for x: float in [-0.78, 0.78]:
		U.floor_quad(_root, Vector2(0.08, 9.0), gold, Vector3(x, 0.018, -3.3))
	for side: float in [-1.0, 1.0]:
		for z: float in [-4.2, -7.2]:
			U.box(_root, Vector3(0.05, 3.0, 1.1), red, Vector3(side * (ARCH_HALF + 3.15), 3.6, z))
			U.box(_root, Vector3(0.08, 0.1, 1.3), gold, Vector3(side * (ARCH_HALF + 3.14), 5.12, z))
			var crest := LegendEmperor.skull(_root, 0.34, Vector3(side * (ARCH_HALF + 3.08), 3.9, z), false, gold, false)
			crest.rotation.y = -side * PI * 0.5
	for hp: Array in HEAPS:
		_skull_pile(hp[0], float(hp[1]) * 0.7)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 2.1, 0, 0.7)
		_skull_pile(at, 0.7)
		_launch.append(at + Vector3(0, 0.55, 0))


func _skull_pile(at: Vector3, r: float) -> void:
	for i in int((4.0 + r * 6.0) * (0.55 if _low else 1.0)):
		var a := randf() * TAU
		var d := sqrt(randf()) * r * 0.8
		var p := at + Vector3(cos(a) * d, 0.12 + (1.0 - d / r) * r * 0.5, sin(a) * d)
		var sk := LegendEmperor.skull(_root, 0.26, p, false, null, false)
		sk.rotation = Vector3(randf_range(-0.3, 0.2), randf_range(-0.7, 0.7), randf_range(-0.3, 0.3))


func _flare_maker(col: Color, box: Vector3, speed: float, life: float) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.28)
	var pm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.vertex_color_use_as_albedo = true
	pm.disable_fog = true
	q.material = pm
	f.mesh = q
	f.amount = 40 if _low else 100
	f.lifetime = life
	f.emitting = false
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = box
	f.direction = Vector3.UP
	f.spread = 14.0
	f.initial_velocity_min = speed * 0.6
	f.initial_velocity_max = speed
	f.gravity = Vector3(0, 1.0, 0)
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 1.0))
	sc.add_point(Vector2(1, 0.2))
	f.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(col.lightened(0.5), 1.0))
	g.add_point(0.4, Color(col, 0.85))
	g.set_color(g.get_point_count() - 1, Color(col.darkened(0.4), 0.0))
	f.color_ramp = g
	_root.add_child(f)
	return f


func _wave_maker(col: Color) -> MeshInstance3D:
	var w := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.88
	tm.outer_radius = 1.0
	w.mesh = tm
	var m := U.unlit(Color(col, 0.0)).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	w.material_override = m
	w.position = HERO_TO + Vector3(0, 0.04, 0)
	w.visible = false
	_root.add_child(w)
	return w


## The look's own ending, at the move.
func _finale_start() -> void:
	if _ground_wave:
		_wave_t = 0.0
		_ground_wave.visible = true
	if _flare:
		_flare.restart()
		_flare.emitting = true
	match legend_id:
		"wyrm", "mimic":
			if _pet:
				_pet.visible = true
				_pet.position = _pet_base + Vector3(0, -3.0, 0)
				_rise_t = 0.0
			for b in _heap_bits:
				if not is_instance_valid(b):
					continue
				var out := b.global_position - _heap_at
				out.y = 0.0
				out = out.normalized() if out.length() > 0.01 else Vector3.RIGHT
				var o := out * randf_range(1.4, 3.2)
				o.z = o.z * 0.35 - 0.5   # (lab 1: a skull flew across the hero's face at the lens)
				_links.append({"node": b, "vel": o + Vector3(0, randf_range(3.0, 5.5), 0),
					"spin": Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))})
			_shake = maxf(_shake, 0.18 if legend_id == "wyrm" else 0.1)
			Sfx.play("slam", 0.8, 0.75 if legend_id == "wyrm" else 1.1)
			if legend_id == "wyrm":
				Sfx.play("roar", 0.7, 0.8)
			else:
				Sfx.play("coin", 0.8)
		"phoenix":
			Sfx.play("ignite" if Sfx.has("ignite") else "boom", 0.8)
		"starfall":
			Sfx.play("shimmer", 0.8)
		"soul_harvest":
			Sfx.play("wraith" if Sfx.has("wraith") else "shimmer", 0.8)
		"emperor":
			Sfx.play("crack" if Sfx.has("crack") else "slam", 0.7)
			var n := 0
			for e: Array in THRONE_SKULLS:
				if _low and n % 2 == 1 and not e[1]:
					n += 1
					continue
				var from: Vector3 = _launch[n % _launch.size()] if not _launch.is_empty() else HERO_TO + Vector3(0, 0.5, 2.0)
				var sk := LegendEmperor.skull(_root, 0.26, from, false, null, false)
				sk.visible = false
				_fly.append({"node": sk, "at": MOVE + 0.03 * n, "len": 0.3 + (0.12 if e[1] else 0.0), "from": from, "to": e[0],
					"arc": randf_range(0.9, 1.4), "stay": e[1], "spin": randf_range(0.6, 1.4), "yaw": randf_range(-0.6, 0.6)})
				n += 1


func _finale(delta: float) -> void:
	if t < MOVE:
		return
	var v := t - MOVE
	if _rise_t >= 0.0 and _pet:
		_rise_t += delta
		var k := clampf(_rise_t / RISE_LEN, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)
		_pet.position = _pet_base + Vector3(0, -3.0 * (1.0 - e), 0)
		if k >= 1.0:
			_rise_t = -1.0
	if _wave_t >= 0.0 and _ground_wave:
		_wave_t += delta
		var k := clampf(_wave_t / 0.7, 0.0, 1.0)
		var sc := lerpf(0.4, 3.2, 1.0 - pow(1.0 - k, 2.0))
		_ground_wave.scale = Vector3(sc, 0.12, sc)
		var wm := _ground_wave.material_override as StandardMaterial3D
		wm.albedo_color = Color(wm.albedo_color, 0.85 * (1.0 - k))
		if k >= 1.0:
			_wave_t = -1.0
			_ground_wave.visible = false
	if _flare and _flare.emitting and v > FLARE_LEN:
		_flare.emitting = false
	if _nest_light:
		_nest_light.light_energy = 0.6 + 3.2 * exp(-2.2 * v)
	if _ring_mat:
		_ring_mat.albedo_color = Color(_ring_mat.albedo_color, 0.12 + 0.55 * smoothstep(0.0, 0.6, v))
		for i in _ring_stars.size():
			var k := clampf((v - 0.06 * i) / 0.18, 0.0, 1.0)
			var pop := sin(k * PI) * 0.5
			_ring_stars[i].scale = Vector3.ONE * (0.15 + 0.85 * k + pop)
	for f: Dictionary in _fly:
		var node := f.node as Node3D
		if not is_instance_valid(node):
			continue
		var u := (t - float(f.at)) / float(f.len)
		if u < 0.0:
			continue
		var to := _hero_pivot.to_global(f.to as Vector3)
		if u >= 1.0:
			node.visible = f.stay
			if f.stay:
				node.global_position = to
				node.rotation = Vector3(0, float(f.yaw), 0)
				node.scale = Vector3.ONE * 0.26
			continue
		node.visible = true
		var p := (f.from as Vector3).lerp(to, u)
		p.y += sin(u * PI) * float(f.arc)
		node.global_position = p
		node.rotation = Vector3(u * 7.0 * float(f.spin), u * 9.0, 0)
		var sz := 0.26 if f.stay else 0.26 * (1.0 - smoothstep(0.8, 1.0, u))
		node.scale = Vector3.ONE * maxf(sz, 0.001)
