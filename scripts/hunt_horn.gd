class_name HuntHorn
extends RefCounted
## The hunting horn (Hunter's Week, second of the three). Trophies fill it: a Jackalope
## (enemies/jackalope.gd), which runs from the hero and has to be caught, is worth the most;
## elites and every few skeletons count too. Full, it sounds by itself the next time there is
## something to hunt: for LASTS seconds the hero runs faster and four ghost hounds
## (ghost_hound.gd) run ahead, leap on skeletons and hold them down. Whoever a hound holds
## takes HELD times the damage, so the pack and the hero hunt together.

const FULL := 8
const LASTS := 7.5
const PREY := 3              # what a Jackalope is worth
const KILLS := 5             # skeletons to one trophy (an elite is one by itself)
const PACK := 4              # hounds
const SPEED := 1.28          # how much faster the hero runs
const HELD := 1.4
const PULL := 0.07           # how much further back the camera stands
const MINT := Color(0.5, 1.0, 0.78)
const GOLD := Color(1.0, 0.8, 0.32)

static var fill := 0
static var left := 0.0       # seconds the hunt goes on
static var brought := false  # the pack has brought the Bone Stag to bay (once a hunt)
static var _kills := 0
static var _loaded := false
static var _prey_in := -1    # the room (Game._room_serial) a Jackalope has come into


static func on() -> bool:
	return HuntHall.due() and Game.state != Game.State.TITLE


static func hunting() -> bool:
	return left > 0.0


## The next trophy of a Jackalope's size fills it.
static func ready() -> bool:
	return left <= 0.0 and fill + PREY >= FULL


static func speed() -> float:
	return SPEED if left > 0.0 else 1.0


## A run begins: an empty horn (or the saved run's).
static func reset(trophies := 0) -> void:
	fill = clampi(trophies, 0, FULL)
	left = 0.0
	brought = false
	_kills = 0
	_prey_in = -1
	_loaded = false
	GhostHound.all.clear()


## Whether a Jackalope comes with this wave: one in every room but the boss's, with its
## second wave.
static func prey_due(wave: int) -> bool:
	if not on() or wave < 2 or Room.zone != 0 or _prey_in == Game._room_serial or hunting():
		return false
	_prey_in = Game._room_serial
	return true


static func on_kill(e: Enemy) -> void:
	if not on() or e.is_boss or e is HallFoe:
		return
	if e is Jackalope:
		add(PREY, e.global_position)
		return
	if left > 0.0:
		return
	if e.elite:
		add(1, e.global_position)
		return
	_kills += 1
	if _kills >= KILLS:
		_kills = 0
		add(1, e.global_position)


## Trophies fly to the hero, and into the horn.
static func add(n: int, from: Vector3) -> void:
	Trophy.fly(from + Vector3.UP * 0.8, n)
	if left > 0.0:
		left = minf(left + 0.6 * n, LASTS)   # (caught during a hunt: the hunt goes on longer)
		return
	fill = mini(fill + n, FULL)
	Sfx.play("clack", 0.55, 0.9 + 0.06 * fill)
	if Game.hud:
		Game.hud.plate_pop()


static func room_over() -> void:
	if left > 0.0:
		fill = floori(FULL * left / LASTS)
		_end()


## Every frame of the hero's (game time).
static func tick(hero: Hero, delta: float) -> void:
	if not _loaded and on():
		# (its art, before the first room is seen and not in the middle of a fight)
		_loaded = true
		HuntHall.part("Horn", "pack")
		HuntHall.part("SAnt", "stag")
		HuntHall.sheet("pack")
		HuntHall.ghost_mat(true)
		HuntHall.gold_mat()
	if Game.state != Game.State.PLAYING:
		if left > 0.0 and Game.state != Game.State.PAUSED and Game.state != Game.State.UPGRADE:
			room_over()
		return
	if not on():
		left = 0.0
		return
	if left <= 0.0:
		if fill >= FULL and FeastPlate._foe_near(hero):
			_sound(hero)
		return
	left -= delta
	if left <= 0.0:
		_end()


static func _sound(hero: Hero) -> void:
	left = LASTS
	fill = 0
	brought = false
	Game.slow_beat(0.35, 0.45)
	Game.hud.callout_at_hero("THE HUNT IS ON!", MINT, true)
	Sfx.play("horn", 1.0)
	Sfx.play("hound", 0.8)
	Game.shake(0.25)
	Raised.over(hero)
	Fx.shockwave(hero.global_position, MINT, 7.0, 0.7)
	Fx.slam_wave(hero.global_position, MINT, 4.0, 0.5)
	Fx.magic(hero.center(), MINT, 30)
	for a: Actor in Actor.all.duplicate():
		# (the call alone stops them for a moment)
		if a is Enemy and a.can_be_hit() and a.global_position.distance_to(hero.global_position) < 6.5:
			(a as Enemy).stagger(0.55)
	var back := hero.global_basis.z
	for i in PACK:
		var h := GhostHound.new()
		Room.current.add_child(h)
		var side := (i - (PACK - 1) * 0.5) * 1.15
		h.come(hero.global_position + back * (2.2 + 0.5 * (i % 2)) + back.cross(Vector3.UP).normalized() * side, i)
	print("[hunt] the horn sounds, the pack runs")
	Game.note_feast("hunt")


static func _end() -> void:
	left = 0.0
	for h in GhostHound.all.duplicate():
		h.go_home()
	print("[hunt] the pack goes home")


# ----------------------------------------------------------------

## The horn itself, held up over the hero while it sounds.
class Raised extends Node3D:
	const LAST := 1.25
	var _t := 0.0
	var _horn: MeshInstance3D

	static func over(hero: Hero) -> void:
		var r := Raised.new()
		hero.add_child(r)
		r.top_level = true
		r.global_position = hero.global_position

	func _ready() -> void:
		_horn = MeshInstance3D.new()
		_horn.mesh = HuntHall.part("Horn", "pack")
		_horn.material_override = HuntHall.sheet("pack")
		_horn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_horn)
		_horn.scale = Vector3.ONE * 0.01

	func _process(delta: float) -> void:
		_t += delta
		var hero := Game.hero
		if _t >= LAST or hero == null or not is_instance_valid(hero):
			queue_free()
			return
		global_position = hero.global_position + Vector3(0, 3.1, -0.5)
		var u := clampf(_t / 0.22, 0.0, 1.0)
		var out := clampf((LAST - _t) / 0.2, 0.0, 1.0)
		var beat := 1.0 + 0.07 * sin(_t * 38.0) * (1.0 - _t / LAST)
		_horn.scale = Vector3.ONE * maxf(0.01, (1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)) * out * beat * 1.15)
		_horn.rotation = Vector3(-0.75, 0.0, 0.16 + 0.05 * sin(_t * 24.0))


## A pair of small antlers flying from what fell to the hero.
class Trophy extends Node3D:
	var _t := 0.0
	var _from := Vector3.ZERO
	var _late := 0.0

	static func fly(from: Vector3, n: int) -> void:
		if Room.current == null:
			return
		for i in n:
			var t := Trophy.new()
			t._from = from + (Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)) if n > 1 else Vector3.ZERO)
			t._late = 0.09 * i
			Room.current.add_child(t)
			t.global_position = t._from

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS   # (the last one of a room flies on behind the blessings)
		for side: float in [1.0, -1.0]:
			var m := MeshInstance3D.new()
			m.mesh = HuntHall.part("SAnt", "stag")
			m.material_override = HuntHall.gold_mat()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.scale = Vector3(0.55 * side, 0.55, 0.55)
			m.rotation.x = -0.6
			add_child(m)

	func _process(delta: float) -> void:
		_t += delta
		var hero := Game.hero
		if hero == null or not is_instance_valid(hero):
			queue_free()
			return
		var u := clampf((_t - _late - 0.25) / 0.45, 0.0, 1.0)
		var up := clampf(_t / 0.25, 0.0, 1.0)
		var to := hero.center() + Vector3.UP * 0.4
		global_position = (_from + Vector3.UP * 0.9 * up).lerp(to, u * u)
		scale = Vector3.ONE * (0.4 + 0.6 * up) * (1.0 - 0.6 * u * u)
		rotation.y = _t * 7.0
		if u >= 1.0:
			Fx.glints(to, GOLD, 5)
			queue_free()
