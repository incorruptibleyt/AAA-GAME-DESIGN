class_name FeastPlate
extends RefCounted
## The hero's plate (Bone Feast, second of the three; Jesse, Dec 25 2026: "Food that makes you
## a giant ... skeletons drop roast and cake. Fill your plate and your hero turns giant for a
## few seconds"). Every few skeletons drop a dish (feast_food.gd). FULL of them on the plate and
## the hero grows to TALL times their size for LASTS seconds: nothing hurts them, every step
## stamps on the skeletons near it, and what they shoot is as big as they are. Then a burp,
## and the plate is empty again.

const FULL := 6
const LASTS := 7.0
const TALL := 1.9
const KILLS := 3             # skeletons to a dish (an elite counts as two)
const GAP := 1.5             # seconds between dishes, whatever falls
const REACH := 2.5           # metres round a giant's foot
const STAMP := 1.7           # of the hero's damage
const STAMP_SHARE := 0.55    # at least this share of a plain skeleton's health
const SHOTS := 1.45          # how much harder a giant shoots
const SHOT_SIZE := 1.7
const GOLD := Color(1.0, 0.76, 0.3)

static var plate := 0
static var left := 0.0       # seconds the hero is still a giant
static var k := 1.0          # how big the hero is drawn
static var _v := 0.0
static var _kills := 0
static var _wait := 0.0
static var _step := 0.0
static var _side := 1.0
static var _stamped := false # the Glutton has been stamped on by this giant


static func on() -> bool:
	return FeastHall.due() and Game.state != Game.State.TITLE


static func giant() -> bool:
	return left > 0.0


## A run begins: an empty plate (or the saved run's).
static func reset(dishes := 0) -> void:
	plate = clampi(dishes, 0, FULL)
	left = 0.0
	k = 1.0
	_v = 0.0
	_kills = 0
	_wait = 0.0


## What a giant's shots do to a skeleton, and how big they fly.
static func shot_gain() -> float:
	return SHOTS if left > 0.0 else 1.0


static func shot_size() -> float:
	return SHOT_SIZE if left > 0.0 else 1.0


## A skeleton fell: now and then it drops a dish.
static func on_kill(e: Enemy) -> void:
	if not on() or left > 0.0 or e.is_boss or e is Glutton:
		return
	_kills += 2 if e.elite else 1
	if _kills < KILLS or _wait > 0.0:
		return
	_kills = 0
	_wait = GAP
	FeastFood.drop(e.global_position)


## The hero took a dish.
static func add() -> void:
	if left > 0.0:
		return
	plate = mini(plate + 1, FULL)
	Sfx.play("chomp", 0.6, 1.0 + 0.05 * plate)
	if Game.hud:
		Game.hud.plate_pop()


## The room is won: a giant shrinks, and what was left of the time goes back on the plate.
static func room_over() -> void:
	if left > 0.0:
		var share := left / LASTS
		_shrink(Game.hero)
		plate = floori(FULL * share)


## Every frame of the hero's (game time).
static func tick(hero: Hero, delta: float) -> void:
	if left > 0.0 or absf(k - 1.0) > 0.001 or absf(_v) > 0.001:
		# (a spring: they shoot up past their new size and settle)
		var want := TALL if left > 0.0 else 1.0
		var dt := minf(delta, 0.033)
		_v += ((want - k) * 260.0 - _v * 17.0) * dt
		k = maxf(0.7, k + _v * dt)
		if left <= 0.0 and absf(k - 1.0) < 0.004 and absf(_v) < 0.05:
			k = 1.0
			_v = 0.0
	if Game.state != Game.State.PLAYING:
		if left > 0.0 and Game.state != Game.State.PAUSED and Game.state != Game.State.UPGRADE:
			room_over()
		return
	if not on():
		left = 0.0
		return
	_wait -= delta
	if left <= 0.0:
		if plate >= FULL and _foe_near(hero):
			_grow(hero)
		return
	left -= delta
	if left <= 0.0:
		_shrink(hero)
		return
	_step -= delta * (1.0 if hero._moving else 0.6)
	if _step <= 0.0:
		_step = 0.42
		_stamp(hero)


static func _foe_near(hero: Hero) -> bool:
	for a: Actor in Actor.all:
		if a is Enemy and a.can_be_hit() and a.global_position.distance_squared_to(hero.global_position) < 64.0:
			return true
	return false


static func _grow(hero: Hero) -> void:
	left = LASTS
	plate = 0
	_step = 0.5
	_stamped = false
	Game.slow_beat(0.35, 0.35)
	Game.hud.callout_at_hero("GIANT!", GOLD, true)
	Sfx.play("roar_glutton", 0.7, 1.5)
	Sfx.play("upgrade", 0.8, 0.8)
	Fx.magic(hero.center(), GOLD, 40)
	Fx.slam_wave(hero.global_position, GOLD, 4.4, 0.5)
	Fx.dust_ring(hero.global_position, Color(1.0, 0.85, 0.6, 0.6), 2.6, 26, 0.5)
	Game.shake(0.35)
	_hit(hero, hero.global_position, 4.2, 0.8, 15.0)
	print("[feast] the hero is a giant")
	Game.note_feast("giant")


static func _shrink(hero: Hero) -> void:
	left = 0.0
	if hero == null or not is_instance_valid(hero):
		return
	hero.safe_for(1.0)
	Fx.magic(hero.center(), Color(0.7, 0.9, 0.4), 22)
	Fx.dust_ring(hero.global_position, Color(0.75, 0.9, 0.5, 0.5), 1.8, 18, 0.45)
	Sfx.play("burp", 0.8, 1.35)
	if Game.hud and Game.state == Game.State.PLAYING:
		Game.hud.callout_at_hero("BURP!", Color(0.8, 1.0, 0.55))
	print("[feast] the hero shrinks")


## One foot comes down.
static func _stamp(hero: Hero) -> void:
	_side = -_side
	var fwd := -hero.global_basis.z
	var at := hero.global_position + fwd * (0.55 if hero._moving else 0.2) + fwd.cross(Vector3.UP).normalized() * 0.42 * _side
	at.y = 0.0
	Fx.shockwave(at, GOLD, REACH, 0.28)
	Fx.dust(at, 9)
	Fx.floor_cracks(at, Color(1.0, 0.6, 0.25), 1.1, 0.7)
	Sfx.play("slam", 0.45, randf_range(1.1, 1.25))
	Game.shake(0.12)
	_hit(hero, at, REACH, STAMP, 8.0)


static func _hit(hero: Hero, at: Vector3, reach: float, gain: float, push: float) -> void:
	for a: Actor in Actor.all.duplicate():
		if not is_instance_valid(a) or not a is Enemy or not a.can_be_hit():
			continue
		var e := a as Enemy
		var d := e.global_position - at
		d.y = 0.0
		if d.length() > reach + e.body_r():
			continue
		var plain := e.one_shots() and not e.is_boss
		Enemy.special_hit = plain          # (a Warded elite's bubble breaks under a foot)
		Enemy.special_share = STAMP_SHARE if plain else 0.0
		e.take_damage(hero.damage * gain * Game.chain_damage(), d, push)
		Enemy.special_hit = false
		Enemy.special_share = 0.0
		if is_instance_valid(e) and not e.dead:
			if e is Glutton:
				if not _stamped:
					_stamped = true
					(e as Glutton).stamped()
			else:
				e.thrown(0.9)
