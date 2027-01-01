class_name RelicFight
extends FormAttack
## How the twelve relics fight beside the hero (relics.gd says what they are and how they are
## won; build 962). One of these sits under a hero who carries a relic: Hero._process ticks it,
## Hero.spark_from tells it of every hit the hero lands, Game of every foe that falls, and the
## hero's dash and each new room are told to it as well.
##
## Damage is counted in the hero's own volleys, like the Final Forms' (FormAttack._strike), so
## every blessing makes the relic stronger too. Together they add about a fifth to a quarter to
## what the hero does alone. Nothing a relic does can hurt the hero, and none of its marks are
## red: red on the floor always means "get out".
##
## The sculpts are one sheet (art/original/relics/, tools/blender/code_sculpt/lantern/relics.py),
## each with its face along +z.

const RELIC_DIR := "res://art/original/relics/%s"
const RELIC_FILES := ["relics.glb", "relics_diffuse.webp", "relics_normal.webp", "relics_glow.webp"]

static var _rmeshes := {}
static var _rskin: StandardMaterial3D
static var _rline: ShaderMaterial
static var _rasked := false

var kind := ""           # the relic at work: `id`, or what the dice rolled for this room
var kills := 0           # foes it has destroyed since they were last written down
var kills_run := 0       # and this run
var dealt := 0.0         # what it has done to them (the robot's report)
var _mine := false       # a blow of the relic's own is landing (so it doesn't count as the hero's)
var _sets := {}          # kind -> its holder; only the one at work shows
var _box: Node3D
var _t := 0.0            # the wait of the kind at work
var _spin := 0.0


# --- the sculpts ---

static func fetch_relics() -> void:
	if _rasked or _rskin != null:
		return
	_rasked = true
	for f: String in RELIC_FILES:
		ResourceLoader.load_threaded_request(RELIC_DIR % f)


static func relic_mesh(piece: String) -> Mesh:
	if _rmeshes.is_empty():
		var root: Node = (load(RELIC_DIR % "relics.glb") as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_rmeshes[str(m.name)] = m.mesh
		root.free()
	return _rmeshes.get(piece)


static func relic_skin() -> StandardMaterial3D:
	if _rskin == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(RELIC_DIR % "relics_diffuse.webp")
		m.normal_enabled = true
		m.normal_texture = load(RELIC_DIR % "relics_normal.webp")
		m.albedo_color = Color(0.88, 0.88, 0.88)
		m.roughness = 0.75
		m.metallic_specular = 0.3
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_texture = load(RELIC_DIR % "relics_glow.webp")
		m.emission_energy_multiplier = 1.4
		_rskin = m
	return _rskin


func _piece(piece: String, size: float, under: Node3D = null) -> MeshInstance3D:
	var mi := part(piece, size, under if under else self as Node3D)
	mi.material_overlay = line()
	return mi


## The dark cartoon line the hero wears (character_visual.gd), so a relic reads on any floor.
static func line() -> ShaderMaterial:
	if _rline == null:
		_rline = CharacterVisual.outline_material()
		_rline.set_shader_parameter("ink", CharacterVisual.HERO_LINE)
		_rline.set_shader_parameter("ink2", CharacterVisual.HERO_LINE)
		_rline.set_shader_parameter("width", 0.0026)
	return _rline


static func _lined(n: Node) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = line()


## Jan 1 2027 (Higgsfield review item 15): the Guillotine's blade was the plainest relic; it is
## a sculpt now (a Cracked Mirror sculpt was tried and dropped: paler than the old one) (art/original/relic_sculpts, made with Higgsfield
## from a painted design, then tools/blender/signature/slim.py), baked into the old piece's box
## (same width, same middle), so everything that moves them moves them the same way. The old
## piece stays as the fallback. [file, turn about y, turn about x]
const SCULPTS := {"RBlade": ["relic_guillotine", 0.0, -PI * 0.5]}
static var _smeshes := {}


static func sculpt_mesh(piece: String) -> Mesh:
	if not SCULPTS.has(piece):
		return null
	if _smeshes.has(piece):
		return _smeshes[piece]
	_smeshes[piece] = null
	var path := "res://art/original/relic_sculpts/%s.glb" % str(SCULPTS[piece][0])
	var want := relic_mesh(piece)
	if want == null or not ResourceLoader.exists(path):
		return null
	var root := (load(path) as PackedScene).instantiate() as Node3D
	var turn := Basis(Vector3.UP, float(SCULPTS[piece][1])) * Basis(Vector3.RIGHT, float(SCULPTS[piece][2]))
	var parts := []
	var box := AABB()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var up: Node = mi
		while up != root and up != null:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		t = Transform3D(turn, Vector3.ZERO) * t
		var b: AABB = t * mi.mesh.get_aabb()
		box = b if parts.is_empty() else box.merge(b)
		parts.append([mi.mesh, t])
	if parts.is_empty():
		root.free()
		return null
	var old := want.get_aabb()
	# (fits inside the old piece's two big sides; its thin side doesn't count)
	var thin := 0 if old.size.x < old.size.y and old.size.x < old.size.z else (1 if old.size.y < old.size.z else 2)
	var k := INF
	for ax in 3:
		if ax != thin:
			k = minf(k, old.size[ax] / maxf(box.size[ax], 0.001))
	var fit := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), old.get_center() - box.get_center() * k)
	var am := ArrayMesh.new()
	for pm: Array in parts:
		var m: Mesh = pm[0]
		for si in m.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(m, si, fit * (pm[1] as Transform3D))
			st.commit(am)
			am.surface_set_material(am.get_surface_count() - 1, m.surface_get_material(si))
	root.free()
	_smeshes[piece] = am
	return am


## One sculpt under `under` (the relic screen and the tavern's stand use this as well).
static func part(piece: String, size: float, under: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var own := sculpt_mesh(piece)
	mi.mesh = own if own else relic_mesh(piece)
	if own == null:
		mi.material_override = relic_skin()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * size
	mi.position = at
	under.add_child(mi)
	return mi


## The hound, put together: {"node", "head", "jaw", "legs", "tail"}. Its feet are at `under`.
static func hound(under: Node3D, size: float) -> Dictionary:
	var n := Node3D.new()
	n.scale = Vector3.ONE * size
	under.add_child(n)
	part("HBody", 1.0, n)
	var head := Node3D.new()
	head.position = Vector3(0, 1.0, 0.58)
	n.add_child(head)
	part("HHead", 1.0, head)
	var jaw := part("HJaw", 1.0, head)
	var legs: Array[Node3D] = []
	for i in 4:
		var front := i < 2
		legs.append(part("HLegF" if front else "HLegB", 1.0, n, Vector3((0.135 if front else 0.105) * (1.0 if i % 2 == 0 else -1.0), 0.6, 0.3 if front else -0.4)))
	var tail := part("HTail", 1.0, n, Vector3(0, 0.7, -0.46))
	return {"node": n, "head": head, "jaw": jaw, "legs": legs, "tail": tail}


## The spider, put together: {"node", "legs"}.
static func spider(under: Node3D, size: float) -> Dictionary:
	var n := Node3D.new()
	n.scale = Vector3.ONE * size
	under.add_child(n)
	part("RSpider", 1.0, n, Vector3(0, 0.3, 0))
	var legs: Array[Node3D] = []
	for i in 8:
		var j := Node3D.new()
		var side := 1.0 if i < 4 else -1.0
		var k := i % 4
		j.position = Vector3(side * 0.16, 0.3, 0.2 - k * 0.12)
		j.rotation.y = (0.0 if side > 0.0 else PI) + side * (-0.75 + k * 0.5)
		n.add_child(j)
		part("RSLeg", 1.0, j)
		legs.append(j)
	return {"node": n, "legs": legs}


## One sculpt that stands for relic `rid` on its own (the screen, the stand, the reveal): its
## feet at `under`, about one metre tall.
static func figure(rid: String, under: Node3D) -> Node3D:
	var n := Node3D.new()
	under.add_child(n)
	match rid:
		"hound":
			var d := hound(n, 0.8)
			(d.node as Node3D).position.z = -0.1
		"skull": part("RSkull", 0.95, n, Vector3(0, 0.5, 0))
		"keg": part("RKeg", 0.95, n, Vector3(0, 0.42, 0))
		"jar": part("RJar", 1.15, n, Vector3(0, 0.5, 0))
		"bow":
			part("RPost", 0.95, n)
			part("RBow", 0.95, n, Vector3(0, 0.69, 0)).rotation.y = -0.6
		"fist":
			var f := part("RFist", 1.0, n, Vector3(0, 0.5, 0))
			f.rotation = Vector3(-0.35, -0.5, 0)
		"bell": part("RBell", 0.9, n, Vector3(0, 0.42, 0))
		"mirror": part("RMirror", 1.0, n, Vector3(0, 0.6, 0))
		"spider": spider(n, 0.85)
		"blade": part("RBlade", 0.85, n, Vector3(0, 0.75, 0)).rotation.x = PI * 0.5
		"glass": part("RGlass", 1.1, n, Vector3(0, 0.5, 0))
		"die": part("RDie", 1.35, n, Vector3(0, 0.45, 0)).rotation.y = 0.6
	return n


# --- the life of it ---

static func carry(hero: Hero, relic_id: String) -> RelicFight:
	if Relics.def(relic_id).is_empty():
		return null
	var f := RelicFight.new()
	f.name = "Relic"
	f.h = hero
	f.id = relic_id
	f.top_level = true
	hero.add_child(f)
	f.global_transform = Transform3D.IDENTITY
	if relic_id == "die":
		f._die_make()
		f._roll()
	else:
		f._use(relic_id)
	print("[relic] %s" % relic_id)
	return f


## Puts `k` to work, making its things the first time.
func _use(k: String) -> void:
	if _box != null:
		_box.visible = false
	_let_go()
	kind = k
	var fresh := not _sets.has(k)
	if fresh:
		var n := Node3D.new()
		n.name = k
		add_child(n)
		_sets[k] = n
	_box = _sets[k]
	_box.visible = true
	if fresh:
		match k:
			"hound": _hound_make()
			"skull": _skull_make()
			"keg": _keg_make()
			"jar": _jar_make()
			"bow": _bow_make()
			"fist": _fist_make()
			"bell": _bell_make()
			"mirror": _mirror_make()
			"spider": _spider_make()
			"blade": _blade_make()
			"glass": _glass_make()
	_begin()


## The room begins (or the relic does): everything starts beside the hero.
func _begin() -> void:
	_next.clear()
	for s: Dictionary in _air:
		_land(s)
	if _charm != null:
		_charm.global_position = _shoulder()
	_t = 1.2
	match kind:
		"hound":
			(_dog.node as Node3D).global_position = _beside(1.1)
			_dog_state = 0
		"skull":
			_ball.global_position = _beside(1.3) + Vector3.UP * BALL_R
			_ball_dir = Vector3.ZERO
			_ball_far = 0.0
		"keg":
			_t = 1.6
			_keg_state = 0
		"jar":
			_jar_hits = 0
			for g: Dictionary in _ghosts:
				g.t = -1.0
				(g.node as Node3D).visible = false
		"bow": _bow_place()
		"fist":
			_fist_hits = 0
			_fist_state = 0
		"bell":
			_t = 0.6
			_bell_kills = 0
			for f: Dictionary in _friends:
				f.left = 0.0
				(f.node as Node3D).visible = false
		"mirror": _t = 0.0
		"spider":
			(_spin_dog.node as Node3D).global_position = _beside(1.2)
			_t = 1.0
			for w: Dictionary in _webs:
				w.left = 0.0
				w.fly = 0.0   # (one still in the air would have come down in the new room)
				(w.node as Node3D).visible = false
		"blade":
			_t = 2.4
			_axe_state = 0
			_axe_mark.visible = false
			_axe.visible = false
		"glass":
			_t = GLASS_EVERY * 0.45
			_glass_saved = false


## The foes a stopped clock holds go free (a new room, another relic, the hero is down).
func _let_go() -> void:
	if _stop_left > 0.0:
		_stop_left = 0.0
		_time_on()


func new_room() -> void:
	_let_go()
	if id == "die":
		_roll()
	else:
		_begin()


func _exit_tree() -> void:
	_let_go()


## May it fight this frame. (Not `_fighting`: a hush silences the hero, not the relic.)
func _live() -> bool:
	return Game.state == Game.State.PLAYING and not h.dead and Game.alive_enemies > 0


func tick(delta: float) -> void:
	_clock += delta
	_mark_t -= delta
	_spin += delta
	if _charm != null:
		_float_charm(delta)
	if id == "die":
		_die_tick(delta)
	_fly(delta)
	match kind:
		"hound": _hound_tick(delta)
		"skull": _skull_tick(delta)
		"keg": _keg_tick(delta)
		"jar": _jar_tick(delta)
		"bow": _bow_tick(delta)
		"fist": _fist_tick(delta)
		"bell": _bell_tick(delta)
		"mirror": _mirror_tick(delta)
		"spider": _spider_tick(delta)
		"blade": _blade_tick(delta)
		"glass": _glass_tick(delta)


## A blow of the hero's own landed on `a` (Hero.spark_from).
func on_hit(a: Actor) -> void:
	if _mine:
		return
	match kind:
		"fist": _fist_hit(a)
		"jar": _jar_hit()


## A foe fell, whoever felled it (Game.on_enemy_died).
func on_kill(e: Enemy) -> void:
	if _mine:
		kills += 1
		kills_run += 1
	if e.crumbled():
		return
	match kind:
		"jar": _free_ghost(e.global_position + Vector3.UP * 0.5)
		"bell": _bell_kills += 1


func on_dash() -> void:
	if kind == "mirror":
		_mirror_dash()


## How much harder each hits than its blows were first drawn up (robot runs on floor 3: with it
## each relic fells a fifth to a third of the foes, and does a tenth to a fifth of all damage).
const POWER := {"hound": 2.0, "skull": 1.8, "keg": 1.9, "jar": 1.1, "bow": 1.5, "fist": 2.6, "bell": 1.6,
	"mirror": 2.3, "spider": 2.4, "blade": 1.8}
## The ones that go for one foe at a time come out short against a boss, so there they hit harder.
const ON_BOSS := {"hound": 1.7, "keg": 1.7, "fist": 1.9, "blade": 1.8, "spider": 1.3, "mirror": 1.3}
const USUAL_RATE := 1.2   # (a hero with quick light volleys has a relic as strong as one with slow heavy ones)


## What a share of a volley counts for in the relic's blows.
func _power(a: Actor) -> float:
	return float(POWER.get(kind, 1.0)) * (float(ON_BOSS.get(kind, 1.0)) if _boss_of(a) else 1.0) * clampf(h.shots_per_second / USUAL_RATE, 0.8, 2.0)


## A blow of the relic's: `share` of a volley.
func _hit(a: Actor, share: float, dir: Vector3, push := 0.0, size := 1.2) -> void:
	if not is_instance_valid(a) or not a.can_be_hit():
		return
	var before := a.health
	_mine = true
	_strike(a, share * _power(a), dir, push, size)
	_mine = false
	dealt += maxf(0.0, before - (a.health if is_instance_valid(a) else 0.0))


## A free spot on the floor beside the hero.
func _beside(r: float) -> Vector3:
	var at := _flat(h.global_position)
	for i in 8:
		var p := at + Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0) + 0.2) * r
		if Room.current == null or Room.current.is_walkable(p, 0.4):
			return p
	return at


static func _boss_of(a: Actor) -> bool:
	return a is Enemy and (a as Enemy).is_boss


# --- the small sculpt at the hero's shoulder ---
## The relics that have no legs of their own hover beside the hero, so it always shows which one
## is carried. When one goes to work it leaves this place and comes back to it.

var _charm: Node3D
var _charm_size := 1.0
var _charm_k := 1.0      # 0..1: how much of it shows (it grows back after it was thrown)

func _charm_make(piece: String, size: float) -> void:
	_charm = Node3D.new()
	_box.add_child(_charm)
	_piece(piece, 1.0, _charm)
	_charm_size = size
	_box.set_meta("charm", _charm)
	_box.set_meta("size", size)


func _shoulder() -> Vector3:
	return h.global_position + Vector3(1.1, 1.4 + sin(_spin * 2.4) * 0.09, 0.25)


func _float_charm(delta: float) -> void:
	_charm_k = minf(1.0, _charm_k + delta * 3.0)
	_charm.visible = _charm_k > 0.02
	_charm.scale = Vector3.ONE * _charm_size * (0.02 + 0.98 * smoothstep(0.0, 1.0, _charm_k))
	_charm.global_position = _charm.global_position.lerp(_shoulder(), 1.0 - exp(-7.0 * delta))
	_charm.rotation = Vector3(0.0, sin(_spin * 0.9) * 0.45, sin(_spin * 1.7) * 0.08)


# --- what flies: the crossbow's bolts, the mirror's glass ---

var _air: Array = []

func _flier(of: String, n: Node3D) -> void:
	n.visible = false
	_air.append({"of": of, "node": n, "on": false, "dir": Vector3.FORWARD, "speed": 0.0, "left": 0.0,
		"share": 0.0, "push": 0.0, "r": 0.4, "thru": 0, "hit": {}, "size": 1.0})


func _land(s: Dictionary) -> void:
	s.on = false
	(s.node as Node3D).visible = false


func _launch(of: String, at: Vector3, dir: Vector3, speed: float, reach: float, share: float, push: float, thru := 0, size := 1.0) -> void:
	for s: Dictionary in _air:
		if s.on or s.of != of:
			continue
		s.on = true
		s.dir = dir
		s.speed = speed
		s.left = reach
		s.share = share
		s.push = push
		s.thru = thru
		s.size = size
		s.hit = {}
		var n: Node3D = s.node
		n.visible = true
		n.global_position = at
		n.rotation = Vector3(0, _yaw(dir), 0)
		n.scale = Vector3.ONE * size
		return


func _fly(delta: float) -> void:
	for s: Dictionary in _air:
		if not s.on:
			continue
		var n: Node3D = s.node
		var step: float = s.speed * delta
		n.global_position += (s.dir as Vector3) * step
		s.left -= step
		if s.of == "glass":
			n.rotation.z += delta * 14.0
		for a in _foes_near(n.global_position, s.r * s.size):
			if s.hit.has(a.get_instance_id()):
				continue
			s.hit[a.get_instance_id()] = true
			_hit(a, s.share, s.dir, s.push, 0.9 * s.size)
			if s.thru <= 0:
				_land(s)
				break
			s.thru -= 1
		if s.on and (s.left <= 0.0 or _walled(n.global_position, 0.05)):
			Fx.sparks(n.global_position, Color(1.0, 0.9, 0.7))
			_land(s)


# --- 1. the Grave Hound ---

const DOG_SIZE := 1.4
const DOG_SPEED := 8.0
const DOG_REACH := 10.0
const DOG_BITE := 0.5
const DOG_LEAP := 0.24
const DOG_BACK := 0.24
const DOG_WAIT := 0.28
var _dog := {}
var _dog_state := 0      # 0 beside the hero, 1 running at a foe, 2 in the air, 3 springing off
var _dog_foe: Actor
var _dog_from := Vector3.ZERO
var _dog_to := Vector3.ZERO
var _dog_gait := 0.0
var _dog_sit := 0.0
var _dog_run := 0.0      # how long this chase has taken
var _dog_side := 1.0

func _hound_make() -> void:
	_dog = hound(_box, DOG_SIZE)
	_lined(_dog.node)
	_glow(_dog.node, 1.7, Color(0.36, 0.78, 1.0, 0.4), Vector3(0, 0.05, 0))


func _hound_tick(delta: float) -> void:
	var n: Node3D = _dog.node
	var at := _flat(n.global_position)
	var moved := 0.0
	_t -= delta
	match _dog_state:
		0:
			var seat := _flat(h.global_position)
			var far := (seat - at).length()
			if _live() and _t <= 0.0 and _dog_pick():
				_dog_state = 1
				_dog_run = 0.0
			elif far > 2.0 or (far > 1.3 and _dog_sit <= 0.0):
				moved = _trot(n, seat, minf(DOG_SPEED, 2.5 + far * 1.6), delta)
				_dog_sit = 0.0
			else:
				_dog_sit = minf(1.0, _dog_sit + delta * 2.5)
		1:
			_dog_sit = 0.0
			_dog_run += delta
			if not _live() or not is_instance_valid(_dog_foe) or not _dog_foe.can_be_hit() or _dog_foe.dead:
				_dog_state = 0
				_t = 0.0
			else:
				var foe := _flat(_dog_foe.global_position)
				var gap := (foe - at).length() - _dog_foe.body_r()
				if gap < 1.9 or _dog_run > 1.6:   # (a foe it can't run to is reached in one great leap)
					_dog_state = 2
					_t = DOG_LEAP + maxf(0.0, gap - 1.9) * 0.05
					_dog_run = _t
					_dog_from = at
					Sfx.play("swing", 0.3, 1.5)
				else:
					moved = _trot(n, foe, DOG_SPEED, delta)
		2:
			var foe := _flat(_dog_foe.global_position) if is_instance_valid(_dog_foe) else at
			var d := foe - _dog_from
			var stop := _dog_foe.body_r() * 0.7 if is_instance_valid(_dog_foe) else 0.0
			_dog_to = foe - (d.normalized() * minf(stop + 0.35, d.length()) if d.length() > 0.01 else Vector3.ZERO)
			var k := clampf(1.0 - _t / _dog_run, 0.0, 1.0)
			n.global_position = _dog_from.lerp(_dog_to, k) + Vector3.UP * sin(k * PI) * (0.55 + maxf(0.0, _dog_run - DOG_LEAP) * 4.0)
			_turn_to(n, d, 20.0, delta)
			if _t <= 0.0:
				if is_instance_valid(_dog_foe) and _dog_foe.can_be_hit():
					_hit(_dog_foe, DOG_BITE, d, 2.5, 1.2)
					Sfx.play("snap", 0.5, 1.15)
				_dog_state = 3
				_t = DOG_BACK
				_dog_side = -_dog_side
				_dog_from = _dog_to
				var away := (-d.normalized() if d.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, _dog_side * 0.9) * 1.5
				_dog_to = Room.current.resolve_move(_dog_from, away, 0.35) if Room.current else _dog_from + away
		3:
			var k := clampf(1.0 - _t / DOG_BACK, 0.0, 1.0)
			n.global_position = _dog_from.lerp(_dog_to, k) + Vector3.UP * sin(k * PI) * 0.35
			if _t <= 0.0:
				_dog_state = 0
				_t = DOG_WAIT
	_dog_pose(moved, delta)


## The foe nearest the hound, of those within reach of the hero.
func _dog_pick() -> bool:
	var best := INF
	_dog_foe = null
	var at := _flat((_dog.node as Node3D).global_position)
	for a in _foes_near(h.global_position, DOG_REACH):
		var d := _flat(a.global_position - at).length_squared()
		if d < best:
			best = d
			_dog_foe = a
	return _dog_foe != null


func _dog_pose(moved: float, delta: float) -> void:
	var n: Node3D = _dog.node
	var legs: Array[Node3D] = _dog.legs
	var air := _dog_state == 2
	if moved > 0.0:
		_dog_gait += moved * 3.4
	var swing := clampf(moved / maxf(delta, 0.001) / DOG_SPEED, 0.0, 1.0) * 0.85
	for i in 4:
		var front := i < 2
		var a := sin(_dog_gait + (0.0 if i == 0 or i == 3 else PI)) * swing
		if air:
			a = -1.05 if front else 1.0
		elif _dog_sit > 0.0 and not front:
			a = lerpf(a, -0.95, _dog_sit)
		legs[i].rotation.x = lerpf(legs[i].rotation.x, a, 1.0 - exp(-24.0 * delta))
	var body := Vector3(0.0, n.rotation.y, 0.0)
	body.x = -0.34 * _dog_sit if not air else 0.0
	n.rotation.x = lerpf(n.rotation.x, body.x, 1.0 - exp(-14.0 * delta))
	if not air and _dog_state != 3:
		n.global_position.y = absf(sin(_dog_gait)) * 0.14 * swing - 0.2 * _dog_sit
	(_dog.head as Node3D).rotation = Vector3(0.3 * _dog_sit + (0.12 if swing > 0.3 else 0.0), sin(_spin * 0.8) * 0.35 * _dog_sit, 0.0)
	(_dog.jaw as Node3D).rotation.x = lerpf((_dog.jaw as Node3D).rotation.x, 0.75 if air else (0.12 + 0.1 * sin(_spin * 9.0)), 1.0 - exp(-26.0 * delta))
	(_dog.tail as Node3D).rotation = Vector3(0.0, sin(_spin * (13.0 if _dog_sit > 0.0 else 8.0)) * 0.5, 0.0)


## Walks `n` toward `to`, round what is in the way. Answers how far it went.
func _trot(n: Node3D, to: Vector3, speed: float, delta: float) -> float:
	var at := _flat(n.global_position)
	var d := _flat(to) - at
	var far := d.length()
	if far < 0.05:
		return 0.0
	d /= far
	var step := minf(speed * delta, far)
	var room := Room.current
	if room:
		d = room.steer(at, d, 0.35)
		at = room.resolve_move(at, d * step, 0.32)
	else:
		at += d * step
	n.global_position = Vector3(at.x, n.global_position.y, at.z)
	_turn_to(n, d, 14.0, delta)
	return step


func _turn_to(n: Node3D, d: Vector3, sharp: float, delta: float) -> void:
	if d.length_squared() > 0.0001:
		n.rotation.y = lerp_angle(n.rotation.y, _yaw(d), 1.0 - exp(-sharp * delta))


# --- 2. the Rolling Skull ---

const BALL_R := 0.56       # (build 982: 0.78; as big as the hero, it rolled over them and hid them)
const BALL_REACH := 0.9    # what it knocks into: as wide as it was
const BALL_CLEAR := 1.45   # it rolls round the hero, never through them
const BALL_SPEED := 6.8
const BALL_HIT := 0.85
const BALL_EVERY := 0.9
var _ball: Node3D
var _ball_mesh: Node3D
var _ball_dir := Vector3.ZERO
var _ball_dust := 0.0
var _ball_far := 0.0     # since it last hit someone

func _skull_make() -> void:
	_ball = Node3D.new()
	_box.add_child(_ball)
	_ball_mesh = Node3D.new()
	_ball.add_child(_ball_mesh)
	_piece("RSkull", BALL_R / 0.52, _ball_mesh)
	_glow(_ball, 1.7, Color(0.55, 0.95, 0.25, 0.35), Vector3(0, 0.05 - BALL_R, 0))


func _skull_tick(delta: float) -> void:
	var at := _flat(_ball.global_position)
	var speed := BALL_SPEED
	if not _live():
		# (no fight: it rolls after the hero)
		var to := _flat(h.global_position) - at
		_ball_far = 0.0
		speed = clampf((to.length() - 1.7) * 2.5, 0.0, BALL_SPEED)
		_ball_dir = to.normalized() if to.length() > 0.1 else Vector3.ZERO
		_t = 0.3
		if speed <= 0.05:
			return
		var p := Room.current.resolve_move(at, Room.current.steer(at, _ball_dir, BALL_R) * speed * delta, 0.5) if Room.current else at
		_ball_roll(p - at)
		return
	_t -= delta
	if _ball_dir.length_squared() < 0.5:
		_ball_aim(Vector3.ZERO)
	_ball_far += delta
	var next := at + _ball_dir * speed * delta
	if Room.current and not Room.current.is_walkable(next, BALL_R - 0.1) or _ball_far > 2.2:
		var flat_x := Vector3(next.x, 0, at.z)
		var flat_z := Vector3(at.x, 0, next.z)
		var back := _ball_dir
		if _ball_far <= 2.2:
			if not Room.current.is_walkable(flat_x, BALL_R - 0.1):
				back.x = -back.x
			if not Room.current.is_walkable(flat_z, BALL_R - 0.1):
				back.z = -back.z
			if back.is_equal_approx(_ball_dir):
				back = -back
			Fx.dust(at, 5)
			Sfx.play("clack", 0.4, 0.7)
		_ball_aim(back)
		_ball_far = minf(_ball_far, 1.2)
		next = Room.current.resolve_move(at, _ball_dir * speed * delta, BALL_R - 0.1) if Room.current else at
	var off := next - _flat(h.global_position)
	if off.length() < BALL_CLEAR and off.length() > 0.01:
		var round_it := _flat(h.global_position) + off.normalized() * BALL_CLEAR
		if Room.current and Room.current.is_walkable(round_it, BALL_R - 0.1):
			next = round_it
	_ball_roll(next - at)
	for a in _foes_near(next, BALL_REACH):
		if not _ready_for(a, BALL_EVERY):
			continue
		_ball_far = 0.0
		_hit(a, BALL_HIT, _ball_dir, 9.0, 1.5)
		Sfx.play("hit", 0.45, 0.7)
		Game.shake(0.05)


## The way it goes on after a bounce (`back`): at the nearest foe when that is about the way it
## is going anyway, so it keeps finding them.
func _ball_aim(back: Vector3) -> void:
	_ball_dir = back
	var at := _flat(_ball.global_position)
	var near := _foes_near(at, 14.0)
	if near.is_empty():
		if back == Vector3.ZERO:
			_ball_dir = Vector3.FORWARD.rotated(Vector3.UP, randf_range(-1.0, 1.0))
		return
	for a in near:
		var to := _flat(a.global_position - at)
		if to.length() < 0.2:
			continue
		to = to.normalized()
		if back == Vector3.ZERO or to.dot(back) > -0.25 and (Room.current == null or Room.current.is_walkable(at + to * 0.6, BALL_R - 0.1)):
			_ball_dir = to.rotated(Vector3.UP, randf_range(-0.12, 0.12))
			return


func _ball_roll(step: Vector3) -> void:
	step.y = 0.0
	var far := step.length()
	if far < 0.0001:
		return
	_ball.global_position += step
	_ball.global_position.y = BALL_R
	_ball_mesh.basis = (Basis(Vector3.UP.cross(step / far), far / BALL_R) * _ball_mesh.basis).orthonormalized()
	_ball_dust += far
	if _ball_dust > 1.3:
		_ball_dust = 0.0
		Fx.dust(_flat(_ball.global_position), 2)


# --- 3. the Powder Keg ---

const KEG_EVERY := 5.6
const KEG_FLY := 0.55
const KEG_FUSE := 0.22
const KEG_R := 2.6
const KEG_HIT := 2.0
const KEG_COL := Color(1.0, 0.72, 0.25)
var _keg: Node3D
var _keg_state := 0      # 0 at the shoulder, 1 in the air, 2 on the floor
var _keg_from := Vector3.ZERO
var _keg_to := Vector3.ZERO
var _keg_foe: Actor      # the one in the middle of the crowd: the throw follows it

func _keg_make() -> void:
	_charm_make("RKeg", 0.72)
	_keg = Node3D.new()
	_box.add_child(_keg)
	_piece("RKeg", 1.5, _keg)
	_keg.visible = false


func _keg_tick(delta: float) -> void:
	_t -= delta
	_keg.visible = _keg_state > 0
	match _keg_state:
		0:
			if _t > 0.0 or not _live():
				return
			var none: Array[Vector3] = []
			var spot = h._pack_spot(none, KEG_R)
			if spot == null:
				return
			_keg_state = 1
			_t = KEG_FLY
			_keg_from = _charm.global_position
			_keg_to = _flat(spot)
			_keg_foe = null
			var by := _foes_near(_keg_to, KEG_R)
			if not by.is_empty():
				_keg_foe = by[0]
			_charm_k = 0.0
			Sfx.play("whoosh", 0.45, 0.9)
		1:
			var k := clampf(1.0 - _t / KEG_FLY, 0.0, 1.0)
			if is_instance_valid(_keg_foe) and not _keg_foe.dead:
				_keg_to = _keg_to.move_toward(_flat(_keg_foe.global_position), 7.0 * delta)
			else:   # (it fell meanwhile: the nearest other one near the spot)
				var by := _foes_near(_keg_to, 4.0)
				_keg_foe = by[0] if not by.is_empty() else null
			_keg.global_position = _keg_from.lerp(_keg_to + Vector3.UP * 0.66, k) + Vector3.UP * sin(k * PI) * 2.6
			_keg.rotation = Vector3(k * TAU, _yaw(_keg_to - _flat(_keg_from)), 0)
			_keg.scale = Vector3.ONE * lerpf(0.5, 1.0, minf(1.0, k * 2.0))
			if _t <= 0.0:
				_keg_state = 2
				_t = KEG_FUSE
				_keg.rotation = Vector3(0, _keg.rotation.y, 0)
				Fx.dust(_keg_to, 8)
				Sfx.play("clack", 0.6, 0.6)
		2:
			var b := 1.0 + 0.16 * absf(sin(_t * 32.0))
			_keg.scale = Vector3(b, 1.0 / b, b)
			Fx.sparks(_keg.global_position + Vector3.UP * 0.6, KEG_COL)
			if _t <= 0.0:
				_keg_state = 0
				_t = KEG_EVERY - KEG_FLY - KEG_FUSE
				_keg_blow()


func _keg_blow() -> void:
	Fx.impact(_keg_to + Vector3.UP * 0.6, KEG_COL, 3.0)
	Fx.slam_wave(_keg_to, KEG_COL, KEG_R + 0.6, 0.45)
	Fx.floor_cracks(_keg_to, Color(1.0, 0.5, 0.15), KEG_R, 1.3)
	Fx.bone_chunks(_keg_to + Vector3.UP * 0.4, 7, Color(0.24, 0.5, 0.62))
	Sfx.play("boom", 0.75, 1.0)
	Game.shake(0.22)
	if Game.state != Game.State.PLAYING:
		return
	for a in _foes_near(_keg_to, KEG_R):
		var d := _flat(a.global_position - _keg_to)
		_hit(a, KEG_HIT, d if d.length() > 0.05 else Vector3.FORWARD, 8.0, 1.5)
		if is_instance_valid(a):
			h._toss(a, d, 2.2, 0.9)


# --- 4. the Soul Jar ---

const GHOST_HIT := 1.05
const GHOST_SPEED := 9.0
const GHOST_EVERY := 14      # the hero's hits that free one anyway (a boss leaves no dead)
var _ghosts: Array = []
var _jar_hits := 0

func _jar_make() -> void:
	_charm_make("RJar", 1.05)
	for i in 8:
		var n := Node3D.new()
		_box.add_child(n)
		_piece("RGhost", 1.8, n)
		_glow(n, 1.7, Color(0.3, 1.0, 0.8, 0.4), Vector3(0, -0.6, 0))
		n.visible = false
		_ghosts.append({"node": n, "t": -1.0, "foe": null, "dir": Vector3.FORWARD, "side": 1.0})


func _jar_hit() -> void:
	_jar_hits += 1
	if _jar_hits >= GHOST_EVERY:
		_jar_hits = 0
		_free_ghost(_charm.global_position)


func _free_ghost(at: Vector3) -> void:
	for g: Dictionary in _ghosts:
		if g.t >= 0.0:
			continue
		g.t = 0.0
		g.foe = null
		g.side = 1.0 if randf() < 0.5 else -1.0
		g.dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var n: Node3D = g.node
		n.global_position = Vector3(at.x, 0.7, at.z)
		n.scale = Vector3.ONE * 0.05
		n.visible = true
		Fx.magic(n.global_position, Color(0.35, 1.0, 0.8), 8)
		Sfx.play("wraith", 0.25, 1.5)
		return


func _jar_tick(delta: float) -> void:
	for g: Dictionary in _ghosts:
		if g.t < 0.0:
			continue
		g.t += delta
		var n: Node3D = g.node
		var at := n.global_position
		if g.t < 0.35:
			n.scale = Vector3.ONE * lerpf(0.05, 1.0, g.t / 0.35)
			n.global_position.y = lerpf(0.7, 1.35, g.t / 0.35)
			_turn_to(n, g.dir, 10.0, delta)
			continue
		if g.t > 4.5 or not _live():
			n.scale = n.scale.move_toward(Vector3.ZERO, delta * 4.0)
			if n.scale.x < 0.05:
				g.t = -1.0
				n.visible = false
			continue
		var foe: Actor = g.foe if is_instance_valid(g.foe) else null
		if foe == null or not foe.can_be_hit():
			foe = _ghost_pick(at)
			g.foe = foe
		if foe == null:
			continue
		var to := _flat(foe.global_position - at)
		var want := to.normalized().rotated(Vector3.UP, g.side * 0.5 * sin(g.t * 7.0))
		g.dir = (g.dir as Vector3).slerp(want, 1.0 - exp(-(5.0 + g.t * 5.0) * delta)).normalized() if (g.dir as Vector3).dot(want) > -0.98 else want
		n.global_position += (g.dir as Vector3) * GHOST_SPEED * delta
		n.global_position.y = 1.2 + sin(g.t * 9.0) * 0.12
		_turn_to(n, g.dir, 16.0, delta)
		if to.length() < 0.55 + foe.body_r():
			_hit(foe, GHOST_HIT, to, 4.0, 1.4)
			Fx.magic(n.global_position, Color(0.4, 1.0, 0.85), 14)
			Sfx.play("shimmer", 0.3, 1.4)
			g.t = -1.0
			n.visible = false


## The nearest foe no other ghost is after yet (or simply the nearest).
func _ghost_pick(at: Vector3) -> Actor:
	var near := _foes_near(at, 16.0)
	for a in near:
		var free := true
		for g: Dictionary in _ghosts:
			if g.t >= 0.0 and is_instance_valid(g.foe) and g.foe == a and not _boss_of(a):
				free = false
				break
		if free:
			return a
	return near[0] if not near.is_empty() else null


# --- 5. the Siege Crossbow ---

const BOW_EVERY := 1.35
const BOW_REACH := 12.0
const BOW_HIT := 0.6
const BOW_SIZE := 1.9
var _bow: Node3D
var _bow_head: Node3D
var _bow_kick := 0.0
var _bow_drop := 0.0

func _bow_make() -> void:
	_bow = Node3D.new()
	_box.add_child(_bow)
	_piece("RPost", BOW_SIZE, _bow)
	_bow_head = Node3D.new()
	_bow_head.position.y = 0.72 * BOW_SIZE
	_bow.add_child(_bow_head)
	_piece("RBow", BOW_SIZE, _bow_head)
	_glow(_bow, 2.4, Color(1.0, 0.8, 0.35, 0.4), Vector3(0, 0.05, 0))
	for i in 5:
		var n := Node3D.new()
		_box.add_child(n)
		_piece("RBolt", 2.1, n)
		_flier("bolt", n)


## Ahead of the hero, a little to one side, where it sees the most of the room.
func _bow_place() -> void:
	var at := _flat(h.global_position)
	for d: Vector3 in [Vector3(2.4, 0, -2.6), Vector3(-2.4, 0, -2.6), Vector3(3.4, 0, -1.4), Vector3(-3.4, 0, -1.4), Vector3(1.8, 0, -4.0), Vector3(-1.8, 0, -4.0), Vector3(2.0, 0, 0.4), Vector3(-2.0, 0, 0.4), Vector3(1.6, 0, 1.6), Vector3(-1.6, 0, 1.6)]:
		# (nor right behind a pillar, where the camera could not see it)
		if Room.current == null or Room.current.is_walkable(at + d, 0.6) and Room.current.is_walkable(at + d + Vector3(0, 0, 1.3), 0.4) and Room.current.is_walkable(at + d + Vector3(0, 0, 2.2), 0.3):
			at += d
			break
	_bow.global_position = at
	_bow_head.rotation.y = PI
	_bow_drop = 1.0
	_t = 1.0


func _bow_tick(delta: float) -> void:
	if _bow_drop > 0.0:   # (it drops into place)
		_bow_drop = maxf(0.0, _bow_drop - delta * 3.2)
		_bow.position.y = _bow_drop * _bow_drop * 5.0
		if _bow_drop <= 0.0:
			Fx.dust(_flat(_bow.global_position), 10)
			Sfx.play("slam", 0.25, 1.3)
	_t -= delta
	_bow_kick = move_toward(_bow_kick, 0.0, delta * 2.2)
	(_bow_head.get_child(0) as Node3D).position.z = -_bow_kick * 0.5
	if not _live():
		return
	var near := _foes_near(_bow.global_position, BOW_REACH)
	if near.is_empty():
		return
	var to := _flat(near[0].global_position - _bow.global_position)
	_turn_to(_bow_head, to, 12.0, delta)
	if _t > 0.0 or to.length() < 0.1:
		return
	_t = BOW_EVERY
	_bow_kick = 0.5
	var d := to.normalized()
	_launch("bolt", _bow_head.global_position + d * 0.8, d, 21.0, BOW_REACH + 1.0, BOW_HIT, 3.5, 1)
	Sfx.play("shoot_rogue", 0.35, 0.8)
	Fx.sparks(_bow_head.global_position + d * 0.9, Color(1.0, 0.85, 0.5))


# --- 6. the Giant's Fist ---

const FIST_HIT := 1.3
const FIST_BOSS := 1.6
const FIST_CRASH := 0.8
const FIST_SPEED := 24.0
var _fist: Node3D
var _fist_state := 0     # 0 at the shoulder, 1 on its way, 2 coming home
var _fist_hits := 0
var _fist_foe: Actor
var _fist_left := 0.0
var _flung: Actor        # the foe it has sent flying
var _flung_t := 0.0
var _flung_dir := Vector3.ZERO

func _fist_make() -> void:
	_charm_make("RFist", 0.75)
	_fist = Node3D.new()
	_box.add_child(_fist)
	_piece("RFist", 2.4, _fist)
	_fist.visible = false


func _fist_hit(a: Actor) -> void:
	_fist_hits += 1
	if _fist_hits < int(Relics.num("fist")) or _fist_state != 0:
		return
	if not is_instance_valid(a) or a.dead:   # (that hit broke it: the punch is for the next one)
		var near := _foes_near(h.global_position, 10.0)
		if near.is_empty():
			return
		a = near[0]
	_fist_hits = 0
	_fist_state = 1
	_fist_left = 1.0
	_fist_foe = a
	_fist.global_position = _charm.global_position
	_charm_k = 0.0
	Sfx.play("whoosh", 0.5, 0.7)


func _fist_tick(delta: float) -> void:
	_fist.visible = _fist_state == 1
	if _fist_state == 1:
		_fist_left -= delta
		if not is_instance_valid(_fist_foe) or not _fist_foe.can_be_hit():
			var near := _foes_near(_fist.global_position, 6.0)
			_fist_foe = near[0] if not near.is_empty() else null
		if _fist_foe == null or _fist_left <= 0.0:
			_fist_state = 0
		else:
			var to := _fist_foe.global_position + Vector3.UP * minf(_fist_foe.center_height, 1.2) - _fist.global_position
			var gap := _flat(to).length() - _fist_foe.body_r() - 0.35
			_fist.scale = _fist.scale.lerp(Vector3.ONE, 1.0 - exp(-18.0 * delta))
			_fist.rotation = Vector3(0, _yaw(to), 0)
			if gap > FIST_SPEED * delta:
				_fist.global_position += to.normalized() * FIST_SPEED * delta
			else:
				_fist_land(_flat(to))
	else:
		_fist.scale = Vector3.ONE * 0.35
	if _flung_t > 0.0:
		_flung_tick(delta)


func _fist_land(d: Vector3) -> void:
	_fist_state = 0
	var a := _fist_foe
	d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
	Fx.impact(a.center(), Color(1.0, 0.9, 0.75), 2.2)
	Fx.shockwave(_flat(a.global_position), Color(1.0, 0.8, 0.6), 2.0, 0.3)
	Sfx.play("slam", 0.6, 1.1)
	Game.shake(0.16)
	_hit(a, FIST_BOSS if _boss_of(a) else FIST_HIT, d, 5.0, 1.8)
	if is_instance_valid(a) and not a.dead and _plain(a):
		h._toss(a, d, 5.5, 1.3)
		_flung = a
	else:
		_flung = null   # (it broke: its bones fly on and still hit)
	_flung_t = 0.4
	_flung_dir = d
	_fist_left = 0.0
	_next.clear()
	if is_instance_valid(a):
		_next[a.get_instance_id()] = _clock + 2.0
		_flung_at = _flat(a.global_position)


var _flung_at := Vector3.ZERO

func _flung_tick(delta: float) -> void:
	_flung_t -= delta
	if is_instance_valid(_flung) and not _flung.dead:
		_flung_at = _flat(_flung.global_position)
	else:
		_flung_at += _flung_dir * 12.0 * delta
	for a in _foes_near(_flung_at, 0.85):
		if _ready_for(a, 2.0):
			_hit(a, FIST_CRASH, _flung_dir, 7.0, 1.3)
			Fx.bone_chunks(a.center(), 3)


# --- 7. the Grave Bell ---

const FRIENDS := 2
const FRIEND_LIFE := 14.0
const FRIEND_KILLS := 6      # foes that fall before it tolls again
const FRIEND_EVERY := 13.0   # or this long (a boss leaves no dead)
const FRIEND_SPEED := 4.6
const FRIEND_HIT := 0.5
const FRIEND_COL := Color(0.3, 1.0, 0.5)
var _friends: Array = []
var _bell_kills := 0
var _toll := 0.0

func _bell_make() -> void:
	_charm_make("RBell", 0.95)
	var look := Enemy.bones(Art.SKELETON_MINION, 1.8, FRIEND_COL)
	look.sculpt = "skeleton_minion"
	look.weapon = "Skeleton_Blade"
	look.attack_anim = "1H_Melee_Attack_Chop"
	for i in FRIENDS:
		var n := Node3D.new()
		_box.add_child(n)
		var v := CharacterVisual.new()
		n.add_child(v)
		v.build(look)
		var m := RivalGhost.ghost_material()
		m.set_shader_parameter("col", FRIEND_COL)
		for g: GeometryInstance3D in v._meshes:
			if is_instance_valid(g):
				g.material_override = m
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glow(n, 1.6, Color(0.3, 1.0, 0.5, 0.45), Vector3(0, 0.05, 0))
		n.visible = false
		_friends.append({"node": n, "vis": v, "mat": m, "left": 0.0, "age": 0.0, "wait": 0.0, "moving": false})


func _bell_tick(delta: float) -> void:
	_t -= delta
	_toll = maxf(0.0, _toll - delta)
	if _toll > 0.0:
		_charm.rotation.z = sin(_toll * 17.0) * 0.6 * _toll
	if _live() and (_t <= 0.0 or _bell_kills >= FRIEND_KILLS):
		for f: Dictionary in _friends:
			if f.left <= 0.0:
				_t = FRIEND_EVERY
				_bell_kills = 0
				_friend_rise(f)
				break
		if _t <= 0.0:
			_t = 1.0
	for f: Dictionary in _friends:
		if f.left > 0.0:
			_friend_tick(f, delta)


func _friend_rise(f: Dictionary) -> void:
	_toll = 1.2
	Sfx.play("die_bell", 0.45, 1.0)
	Fx.shockwave(_flat(h.global_position), FRIEND_COL, 2.6, 0.5)
	var n: Node3D = f.node
	var near := _foes_near(h.global_position, 12.0)
	var d := _flat(near[0].global_position - h.global_position).normalized() if not near.is_empty() else Vector3.FORWARD
	var at := _flat(h.global_position) + d.rotated(Vector3.UP, 0.7 if f == _friends[0] else -0.7) * 1.6
	n.global_position = Room.current.resolve_move(at, Vector3.ZERO, 0.45) if Room.current else at
	n.rotation = Vector3(0, atan2(-d.x, -d.z), 0)
	n.visible = true
	f.left = FRIEND_LIFE
	f.age = 0.0
	f.wait = 0.5
	Fx.magic(at + Vector3.UP * 0.4, FRIEND_COL, 16)
	Fx.floor_swirl(at, FRIEND_COL, 1.4, 1.0)


func _friend_tick(f: Dictionary, delta: float) -> void:
	var n: Node3D = f.node
	f.age += delta
	f.left -= delta
	f.wait -= delta
	if not _live() and Game.state == Game.State.PLAYING:
		f.left = minf(f.left, 0.5)   # (the room is won: they lie down again)
	var fade := clampf(minf(f.age / 0.4, f.left / 0.5), 0.0, 1.0)
	(f.mat as ShaderMaterial).set_shader_parameter("fade", fade)
	n.position.y = -1.3 * (1.0 - smoothstep(0.0, 1.0, minf(1.0, f.age / 0.45)))
	if f.left <= 0.0:
		n.visible = false
		return
	var v: CharacterVisual = f.vis
	var go := false
	if f.age > 0.45 and _live():
		var near := _foes_near(n.global_position, 14.0)
		if not near.is_empty():
			var a := near[0]
			var to := _flat(a.global_position - n.global_position)
			if to.length() > a.body_r() + 1.0:
				var step := to.normalized()
				if Room.current:
					step = Room.current.steer(_flat(n.global_position), step, 0.4)
					var p := Room.current.resolve_move(n.global_position, step * FRIEND_SPEED * delta, 0.4)
					n.global_position = Vector3(p.x, n.global_position.y, p.z)
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-step.x, -step.z), 1.0 - exp(-12.0 * delta))
				go = true
			else:
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-12.0 * delta))
				if f.wait <= 0.0:
					f.wait = 1.1
					v.attack()
					_hit(a, FRIEND_HIT, to, 3.0, 1.2)
					Sfx.play("swing", 0.25, 1.2)
	if go != f.moving:
		f.moving = go
		v.set_moving(go)


# --- 8. the Cracked Mirror ---

const TURN_EVERY := 1.5
const TURN_HIT := 1.5
const TURN_AHEAD := 0.34     # seconds before a shot would land
const DASH_TURN := 3.0       # a dash turns every shot this near
const SHARDS := 7
const SHARD_HIT := 0.42
const GLASS_COL := Color(0.62, 0.9, 1.0)
var _mirror: Node3D
var _mirror_a := 0.0
var _mirror_guard := 0.0     # it stands where it turned the last one
static var _shard_mesh: PrismMesh

func _mirror_make() -> void:
	_mirror = Node3D.new()
	_box.add_child(_mirror)
	_piece("RMirror", 1.5, _mirror)
	if _shard_mesh == null:
		_shard_mesh = PrismMesh.new()
		_shard_mesh.size = Vector3(0.26, 0.72, 0.05)
	var mat := U.unlit(Color(0.72, 0.94, 1.0))
	for i in SHARDS + 5:
		var n := Node3D.new()
		_box.add_child(n)
		var mi := MeshInstance3D.new()
		mi.mesh = _shard_mesh
		mi.material_override = mat
		mi.rotation.x = PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		_glow(n, 0.9, Color(0.45, 0.8, 1.0, 0.5), Vector3(0, -0.9, 0))
		_flier("glass", n)


func _mirror_tick(delta: float) -> void:
	_t -= delta
	_mirror_guard -= delta
	if _mirror_guard <= 0.0:
		_mirror_a += delta * 2.3
	var out := Vector3(sin(_mirror_a), 0, cos(_mirror_a))
	var want := h.global_position + out * 1.25 + Vector3.UP * (1.15 + sin(_spin * 2.4) * 0.06)
	_mirror.global_position = want if _mirror_guard > 0.0 else _mirror.global_position.lerp(want, 1.0 - exp(-14.0 * delta))
	_mirror.rotation = Vector3(-0.35, _yaw(out * 0.7 + Vector3(0, 0, 0.95)), 0)   # (its glass half to the camera)
	if _t > 0.0 or not _live():
		return
	for p: Projectile in Projectile.danger:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or p.time_to_hit(h.global_position, h.radius) > TURN_AHEAD:
			continue
		_t = TURN_EVERY
		_mirror_a = _yaw(-p.dir)
		_mirror_guard = 0.35
		_turn_shot(p, TURN_HIT)
		break


func _turn_shot(p: Projectile, share: float) -> void:
	var at := p.global_position
	p.shatter()
	var near := _foes_near(h.global_position, 13.0)
	var d := _flat(near[0].global_position - at).normalized() if not near.is_empty() else -p.dir
	_launch("glass", Vector3(at.x, 1.1, at.z), d, 19.0, 13.0, share, 5.0, 1, 1.5)
	Fx.impact(at, GLASS_COL, 1.5)
	Sfx.play("clink", 0.6, 1.2)
	Sfx.play("shimmer", 0.3, 1.7)


func _mirror_dash() -> void:
	if not _live():
		return
	var turned := 0
	for p: Projectile in Projectile.danger.duplicate():
		if turned < 5 and is_instance_valid(p) and not p.is_queued_for_deletion() and _flat(p.global_position - h.global_position).length() < DASH_TURN:
			turned += 1
			_turn_shot(p, TURN_HIT * 0.7)
	var near := _foes_near(h.global_position, 13.0)
	if near.is_empty():
		return
	var d := _flat(near[0].global_position - h.global_position).normalized()
	for i in SHARDS:
		_launch("glass", _flat(h.global_position) + Vector3.UP * 1.0 + d * 0.5, d.rotated(Vector3.UP, (i - (SHARDS - 1) * 0.5) * 0.2), 17.0, 9.0, SHARD_HIT, 3.0)
	Sfx.play("shatter", 0.4, 1.4)


# --- 9. the Web Spinner ---

const WEB_EVERY := 3.0
const WEB_REACH := 8.0
const WEB_R := 1.75
const WEB_HOLD := 1.9
const WEB_HIT := 0.55
const WEB_BOSS := 0.95
const WEB_FLY := 0.32
var _spin_dog := {}
var _spin_gait := 0.0
var _webs: Array = []
static var _web_tex: ImageTexture

func _spider_make() -> void:
	_spin_dog = spider(_box, 1.55)
	_lined(_spin_dog.node)
	_glow(_spin_dog.node, 1.6, Color(0.7, 0.4, 1.0, 0.45), Vector3(0, 0.05, 0))
	var ball := U.unlit(Color(0.95, 0.93, 1.0))
	for i in 3:
		var n := Node3D.new()
		_box.add_child(n)
		var net := U.floor_quad(n, Vector2(WEB_R * 2.3, WEB_R * 2.3), U.unlit(Color(0.96, 0.93, 1.0, 0.95), _web()), Vector3(0, 0.09, 0))
		var b := U.sphere(n, 0.2, ball, Vector3.ZERO)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_webs.append({"node": n, "net": net, "ball": b, "left": 0.0, "fly": 0.0, "from": Vector3.ZERO})


## The web on the floor, drawn once: eight threads and five rings that sag between them.
static func _web() -> ImageTexture:
	if _web_tex == null:
		var s := 192
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		for y in s:
			for x in s:
				var p := Vector2(x - s * 0.5 + 0.5, y - s * 0.5 + 0.5) / (s * 0.5)
				var r := p.length()
				var a := fposmod(p.angle(), TAU / 8.0) / (TAU / 8.0)
				var line := 0.0
				if r < 0.98:
					var side := minf(a, 1.0 - a) * TAU / 8.0 * r
					line = clampf(1.4 - side / 0.014, 0.0, 1.0)
					var sag := r / (1.0 - 0.17 * sin(a * PI))
					for k in 5:
						line = maxf(line, clampf(1.4 - absf(sag - (0.2 + k * 0.19)) / 0.012, 0.0, 1.0))
				img.set_pixel(x, y, Color(1, 1, 1, maxf(line, 0.2 * clampf((1.0 - r) * 3.0, 0.0, 1.0))))
		img.generate_mipmaps()
		_web_tex = ImageTexture.create_from_image(img)
	return _web_tex


func _spider_tick(delta: float) -> void:
	var n: Node3D = _spin_dog.node
	var far := _flat(h.global_position - n.global_position).length()
	var moved := 0.0
	if far > 1.7:
		moved = _trot(n, h.global_position, minf(8.5, 2.0 + far * 1.8), delta)
	_spin_gait += moved * 9.0
	var legs: Array[Node3D] = _spin_dog.legs
	for i in 8:
		var k := sin(_spin_gait + (0.0 if i % 2 == 0 else PI))
		legs[i].rotation.z = (0.22 * maxf(0.0, k) if moved > 0.0 else 0.03 * sin(_spin * 3.0 + i))
	_t -= delta
	if _t <= 0.0 and _live():
		var none: Array[Vector3] = []
		var near := _foes_near(h.global_position, WEB_REACH)
		var spot = h._pack_spot(none, WEB_R) if not near.is_empty() else null
		if spot != null and _flat(spot - h.global_position).length() > WEB_REACH + 1.0:
			spot = near[0].global_position
		if spot != null:
			for w: Dictionary in _webs:
				if w.left > 0.0 or w.fly > 0.0:
					continue
				_t = WEB_EVERY
				w.fly = WEB_FLY
				w.from = n.global_position + Vector3.UP * 0.5
				var wn: Node3D = w.node
				wn.global_position = _flat(spot)
				wn.rotation.y = randf() * TAU
				wn.visible = true
				(w.net as Node3D).visible = false
				(w.ball as Node3D).visible = true
				(w.ball as Node3D).global_position = w.from
				Sfx.play("spore", 0.35, 1.5)
				break
	for w: Dictionary in _webs:
		var wn: Node3D = w.node
		if w.fly > 0.0:
			w.fly -= delta
			var k := clampf(1.0 - w.fly / WEB_FLY, 0.0, 1.0)
			(w.ball as Node3D).global_position = (w.from as Vector3).lerp(wn.global_position + Vector3.UP * 0.2, k) + Vector3.UP * sin(k * PI) * 1.2
			if w.fly <= 0.0:
				_web_land(w)
		elif w.left > 0.0:
			w.left -= delta
			var age := WEB_HOLD - float(w.left)
			var s := minf(1.0, age / 0.12) * (1.0 if w.left > 0.25 else maxf(0.05, w.left / 0.25))
			(w.net as Node3D).scale = Vector3(s, 1.0, s)
			if w.left <= 0.0:
				wn.visible = false


func _web_land(w: Dictionary) -> void:
	var at := _flat((w.node as Node3D).global_position)
	w.left = WEB_HOLD
	(w.ball as Node3D).visible = false
	(w.net as Node3D).visible = true
	(w.net as Node3D).scale = Vector3(0.05, 1.0, 0.05)
	Sfx.play("snap", 0.4, 0.8)
	Fx.magic(at + Vector3.UP * 0.3, Color(0.9, 0.8, 1.0), 10)
	if Game.state != Game.State.PLAYING:
		return
	for a in _foes_near(at, WEB_R):
		_hit(a, WEB_BOSS if _boss_of(a) else WEB_HIT, _flat(a.global_position - at), 0.0, 1.0)
		if a is Enemy and is_instance_valid(a) and not a.dead:
			(a as Enemy).stagger(WEB_HOLD)
			a.knockback = Vector3.ZERO


# --- 10. the Guillotine ---

const AXE_EVERY := 6.4
const AXE_MARK := 0.5
const AXE_FALL := 0.16
const AXE_HIT_SHARE := 2.7
const AXE_END := 0.35        # a plain foe left with less than this is done for
const AXE_AURA := Color(0.75, 0.92, 1.0)
var _axe: Node3D
var _axe_mark: MeshInstance3D
var _axe_state := 0          # 0 waiting, 1 hanging over its mark, 2 falling, 3 stuck in the floor
var _axe_foe: Actor
var _axe_at := Vector3.ZERO

func _blade_make() -> void:
	_charm_make("RBlade", 0.6)
	(_charm.get_child(0) as Node3D).rotation.x = PI * 0.5
	_axe = Node3D.new()
	_box.add_child(_axe)
	_piece("RBlade", 2.3, _axe).rotation.x = PI * 0.5
	_axe.visible = false
	_axe_mark = U.floor_quad(_box, Vector2(3.0, 3.0), U.unlit(Color(0.75, 0.93, 1.0, 0.9), U.ring()), Vector3.ZERO)
	_axe_mark.visible = false


func _blade_tick(delta: float) -> void:
	_t -= delta
	match _axe_state:
		0:
			if _t > 0.0 or not _live():
				return
			_axe_foe = _strongest()
			if _axe_foe == null:
				_t = 0.4
				return
			_axe_state = 1
			_t = AXE_MARK
			_charm_k = 0.0
			_axe.visible = true
			_axe.rotation.y = randf_range(-0.35, 0.35)
			_axe_mark.visible = true
			Sfx.play("whoosh", 0.35, 0.6)
		1:
			if is_instance_valid(_axe_foe) and not _axe_foe.dead:
				_axe_at = _flat(_axe_foe.global_position)
			var k := clampf(1.0 - _t / AXE_MARK, 0.0, 1.0)
			_axe.global_position = _axe_at + Vector3.UP * (3.6 + 0.5 * k)
			_axe.scale = Vector3.ONE * smoothstep(0.0, 0.5, k)
			_axe_mark.global_position = _axe_at + Vector3.UP * 0.1
			var s := lerpf(1.5, 0.75, k)
			_axe_mark.scale = Vector3(s, 1.0, s)
			if _t <= 0.0:
				_axe_state = 2
				_t = AXE_FALL
		2:
			var k := clampf(1.0 - _t / AXE_FALL, 0.0, 1.0)
			_axe.global_position = _axe_at + Vector3.UP * lerpf(4.1, 0.95, k * k)
			if _t <= 0.0:
				_axe_state = 3
				_t = 0.55
				_axe_mark.visible = false
				_axe_land()
		3:
			if _t < 0.25:
				_axe.scale = Vector3.ONE * maxf(0.02, _t / 0.25)
			if _t <= 0.0:
				_axe_state = 0
				_axe.visible = false
				_t = AXE_EVERY - AXE_MARK - AXE_FALL - 0.55


func _strongest() -> Actor:
	var best: Actor = null
	for a in _foes_near(h.global_position, 12.0):
		if best == null or a.health > best.health:
			best = a
	return best


func _axe_land() -> void:
	Fx.floor_cuts(_axe_at, AXE_AURA, 1.9, 1.0)
	Fx.slam_wave(_axe_at, AXE_AURA, 2.0, 0.35)
	Fx.dust(_axe_at, 10)
	Sfx.play("slam", 0.6, 0.9)
	Sfx.play("clink", 0.4, 0.7)
	Game.shake(0.2)
	if Game.state != Game.State.PLAYING:
		return
	for a in _foes_near(_axe_at, 0.9):
		_hit(a, AXE_HIT_SHARE, Vector3.FORWARD, 1.0, 1.9)
		if is_instance_valid(a) and not a.dead and _plain(a) and not (a as Enemy).elite and a.health < a.max_health * AXE_END:
			_mine = true
			dealt += a.health
			a.take_damage(a.health + 1.0, Vector3.FORWARD, 1.0, true)
			_mine = false


# --- 11. Stolen Time ---

const GLASS_EVERY := 13.0
const GLASS_STOP := 1.7      # when it turns over by itself
const GLASS_SAVE := 3.2      # when the hero is badly hurt (once a room)
const GLASS_LOW := 0.4
const TIME_COL := Color(1.0, 0.8, 0.32)
var _glass_saved := false
var _stop_left := 0.0
var _stopped: Array = []
var _rings: Array = []
var _flip := 0.0

func _glass_make() -> void:
	_charm_make("RGlass", 0.95)
	for i in 12:
		var r := U.floor_quad(_box, Vector2(1.7, 1.7), U.unlit(Color(1.0, 0.84, 0.4, 0.9), U.ring()), Vector3.ZERO)
		r.visible = false
		_rings.append(r)


func _glass_tick(delta: float) -> void:
	_flip = maxf(0.0, _flip - delta * 2.2)
	(_charm.get_child(0) as Node3D).rotation.z = PI * smoothstep(0.0, 1.0, _flip)
	if _stop_left > 0.0:
		_stop_left -= delta
		if _stop_left <= 0.0 or not _live():
			_stop_left = 0.0
			_time_on()
		else:
			_time_held()
		return
	if not _live():
		return
	_t -= delta
	if not _glass_saved and h.health < h.max_health * GLASS_LOW:
		_glass_saved = true
		_time_stop(GLASS_SAVE)
	elif _t <= 0.0:
		if _foes_near(h.global_position, 11.0).is_empty():
			_t = 0.5
		else:
			_time_stop(GLASS_STOP)


func _time_stop(seconds: float) -> void:
	_t = GLASS_EVERY
	_stop_left = seconds
	_flip = 1.0
	Game._clear_enemy_attacks()
	Fx.slam_wave(_flat(h.global_position), TIME_COL, 9.0, 0.6)
	Fx.floor_swirl(_flat(h.global_position), TIME_COL, 3.2, seconds)
	Sfx.play("hush", 0.6, 0.8)
	Sfx.play("tick", 0.8, 0.8)
	Game.shake(0.08)
	for a in _foes():
		if not a is Enemy:
			continue
		var e := a as Enemy
		if e.is_boss:
			e.reel(minf(seconds, 1.7), _flat(e.global_position - h.global_position))
		else:
			e.stagger(seconds)
			_stopped.append(e)
	_time_held()


func _time_held() -> void:
	var i := 0
	for e in _stopped:
		if not is_instance_valid(e) or (e as Enemy).dead:
			continue
		var v := (e as Enemy).visual
		if v and v._anim:
			v._anim.speed_scale = 0.0
		if i < _rings.size():
			var r: MeshInstance3D = _rings[i]
			r.visible = true
			r.global_position = _flat((e as Enemy).global_position) + Vector3.UP * 0.1
			i += 1
	while i < _rings.size():
		(_rings[i] as MeshInstance3D).visible = false
		i += 1


func _time_on() -> void:
	for e in _stopped:
		if is_instance_valid(e) and not (e as Enemy).dead and (e as Enemy).visual and (e as Enemy).visual._anim:
			(e as Enemy).visual._anim.speed_scale = 1.0
	_stopped.clear()
	for r: MeshInstance3D in _rings:
		if is_instance_valid(r):
			r.visible = false


# --- 12. the Loaded Dice ---
## Every room it lands on another of the eleven. The die itself turns at the hero's other shoulder.

var _die: Node3D
var _die_roll := 0.0
var _die_last := ""

func _die_make() -> void:
	_die = Node3D.new()
	add_child(_die)
	_piece("RDie", 0.85, _die)


func _roll() -> void:
	var pick := _die_last
	while pick == _die_last:
		pick = Relics.LIST[randi_range(0, Relics.LIST.size() - 2)].id
	_die_last = pick
	_die_roll = 1.0
	_charm = null
	_use(pick)
	_charm = _box.get_meta("charm") if _box.has_meta("charm") else null
	if _charm != null:
		_charm_size = float(_box.get_meta("size"))
		_charm.global_position = _shoulder()
	_die_say = 0.7


var _die_say := 0.0

func _die_tick(delta: float) -> void:
	_die_roll = maxf(0.0, _die_roll - delta * 1.1)
	_die.global_position = h.global_position + Vector3(-1.1, 1.4 + sin(_spin * 2.1) * 0.08 + sin(_die_roll * PI) * 0.9, 0.25)
	_die.rotation = Vector3(_die_roll * 11.0, 0.5 + _spin * 0.5 + _die_roll * 7.0, 0.0)
	if _die_say > 0.0 and Game.state == Game.State.PLAYING:
		_die_say -= delta
		if _die_say <= 0.0:
			DamageNumber.word(h, str(Relics.def(kind).title).to_upper() + "!", Color(0.9, 0.62, 1.0), 0.8)
			Sfx.play("clack", 0.6, 1.2)
