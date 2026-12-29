class_name SkeletonMinion
extends Enemy
## Small, fast and fragile. Comes in groups and runs straight at you.
## Dec 29 2026 (thirty new players, fix 1: "standing still costs nothing"): from a few steps
## away it crouches, a circle shows where it will land, and it SPRINGS at where the hero was.
## Stepping aside is enough. Only so many spring at once (Game.springs), and it lies open for
## a moment after it lands. Not in the tutorial's first rooms.

enum Mode { RUN, CROUCH, FLY, REST }
const SPRING_NEAR := 1.9
const SPRING_FAR := 4.6
const CROUCH_TIME := 0.5
const CROUCH_NEW := 0.65      # on floor 1
const FLY_TIME := 0.34
const FLY_HIGH := 1.25
const LAND_R := 1.25          # (wider than the ring under the hero, or the mark hides in it)
const LAND_HURT := 11.0
const REST_TIME := 0.7
const AGAIN := [2.6, 4.2]     # seconds until the same one springs again

var _wobble := 0.0
var _mode := Mode.RUN
var _left := 0.0
var _again := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO


func _setup() -> void:
	init_health(22.0)
	move_speed = 3.1
	contact_damage = 10.0
	swipe_time = 0.5 if Game.floor_num == 1 else 0.4   # a short warning before each swipe
	drop_chance = 0.05
	radius = 0.45
	center_height = 0.75
	_wobble = randf() * 10.0
	_again = randf_range(0.3, 1.8)
	var look := bones(Art.SKELETON_MINION, 1.55, Color(0.4, 1.0, 0.5))
	# Version 343: a hunched little imp, all skull and long arms on short legs.
	# Version 384: the head a little smaller (1.35 -> 1.2) and two horn stubs on the crown;
	# a crowd of big bare skulls read as buns from above and hid the hero.
	look.parts = "imp"
	look.shape = {"scale": {"head": 1.2, "upperarm.l": 1.2, "upperarm.r": 1.2, "upperleg.l": 0.75, "upperleg.r": 0.75},
		"turn": {"spine": Vector3(16, 0, 0), "head": Vector3(-12, 0, 0)}}
	look.weapon = "Skeleton_Blade"
	look.attack_anim = "1H_Melee_Attack_Chop"
	make_visual(look)


func _think(hero: Hero, delta: float) -> void:
	_wobble += delta
	_again -= delta
	var away := hero.global_position - global_position
	away.y = 0.0
	match _mode:
		Mode.CROUCH:
			_left -= delta
			stand(delta)
			face(_to - global_position, 25.0, delta)
			var k := 1.0 - clampf(_left / 0.3, 0.0, 1.0)
			visual.position.y -= 0.16 * k
			visual.rotation.x -= 0.3 * k
			if _left <= 0.0:
				_mode = Mode.FLY
				_left = FLY_TIME
				_from = global_position
				visual.attack()
				Fx.dust(global_position, 5)
			return
		Mode.FLY:
			_left -= delta
			var k := 1.0 - clampf(_left / FLY_TIME, 0.0, 1.0)
			var p := _from.lerp(_to, k)
			move_by(Vector3(p.x - global_position.x, 0.0, p.z - global_position.z), delta)
			visual.position.y += sin(k * PI) * FLY_HIGH
			visual.rotation.x -= 0.4 * sin(k * PI)
			return   # (it lands with its circle, _land)
		Mode.REST:
			_left -= delta
			stand(delta)
			if _left <= 0.0:
				_mode = Mode.RUN
			return
	var d := away.length()
	if _again <= 0.0 and d > SPRING_NEAR and d < SPRING_FAR and _may_spring():
		_spring(hero)
		return
	var to := away.normalized()
	# A little side-to-side weave so a pack doesn't move as one blob.
	var side := to.cross(Vector3.UP) * sin(_wobble * 3.0) * 0.4
	walk(to + side, delta)


func _may_spring() -> bool:
	if elite or Game.springs() <= 0 or _slow_left > 0.0 or hidden_from_hero():
		return false
	var n := 0
	for a: Actor in Actor.all:
		if a != self and a is SkeletonMinion and not a.dead and (a as SkeletonMinion)._mode in [Mode.CROUCH, Mode.FLY]:
			n += 1
	if n >= Game.springs():
		_again = randf_range(0.25, 0.6)
		return false
	return true


func _spring(hero: Hero) -> void:
	_mode = Mode.CROUCH
	_left = CROUCH_NEW if Game.floor_num == 1 else CROUCH_TIME
	_to = hero.global_position
	_to.y = 0.0
	var t := track(Telegraph.circle(_to, LAND_R, _left + FLY_TIME, _land, 0.3))
	t.perfectable = false


## It comes down where its circle was: a hero still inside is hurt.
func _land() -> void:
	if dead:
		return
	_mode = Mode.REST
	_left = REST_TIME
	_again = randf_range(AGAIN[0], AGAIN[1])
	Fx.dust(global_position, 9)
	var hero := Game.hero
	var off := global_position - _to
	off.y = 0.0
	if hero == null or hero.dead or off.length() > LAND_R + 0.5:
		return   # (something stood in its way)
	var d := hero.global_position - _to
	d.y = 0.0
	if d.length() < LAND_R:
		Game.hit_source = kind_name()
		hero.take_damage(LAND_HURT, d if d.length() > 0.1 else _to - _from, 8.0)


## Blows don't stop it once it crouches (a special, ice or a fall does): a stream of shots
## used to keep every skeleton flinching until it fell, so none ever got to strike.
func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	var set_on := _mode in [Mode.CROUCH, Mode.FLY]
	super(amount, direction, push * (0.25 if set_on else 1.0), crit)
	if not set_on or dead:
		return
	if special_hit:
		_cancel_attacks()
	elif _frozen_left <= 0.0:
		_flinch_left = 0.0


func _cancel_attacks() -> void:
	super()
	if _mode != Mode.RUN:
		_mode = Mode.REST
		_left = 0.3
	_again = maxf(_again, 1.0)
