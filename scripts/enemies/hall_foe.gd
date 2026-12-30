class_name HallFoe
extends Enemy
## The one who waits at the head of an event's own hall (event_hall.gd): the Bone Feast's
## Glutton, Hunter's Week's Bone Stag. No boss, but he fights with a bar at the top of the
## screen, and he is as tough as this hero needs for the fight to last (it was in glutton.gd
## until the Bone Stag came, build 984).

const FIT := [0.25, 3.0]
const PACE_AT := [1.5, 3.0, 4.5, 6.5, 9.0, 12.0, 17.0, 22.0, 26.0, 30.0, 35.0]   # seconds into it when that is looked at
const SPECIAL_MOST := 0.16   # of his health, the most one special takes
const SECOND_MOST := 0.075   # of his health in one second: blows past it do a quarter

var _first_health := 1.0
var _fight := 0.0
var _paced := 0
var _taken := 0.0            # blows he took, all told
var _landed := 0             # his blows that found the hero
var _special_at := -9.0
var _special_took := 0.0
var _second_at := -9.0
var _second_took := 0.0
var _open := 1.0             # how much more of a storm of blades gets through (caught, or choking)


## Seconds the fight should take, fewest and most (_pace).
func lasts() -> Array:
	return [13.0, 21.0]


## What the lab's lines about this hall begin with.
func tag() -> String:
	return "hall"


## Falls: what the run report says, the call across the screen.
func report() -> String:
	return "%s %.0f s landed %d" % [kind_name(), _fight, _landed]


func over_line() -> String:
	return "%s IS DOWN!" % display_name().to_upper()


## His name over his bar, now.
func bar_name() -> String:
	return display_name()


## No special finishes him off whatever health he has left.
func one_shots() -> bool:
	return false


func freeze_solid(seconds: float) -> void:
	chill(seconds + 1.0)     # (cold slows him, but there is too much of him to freeze)


## The gate opened: he comes to `to`.
func come_in(_to: Vector3) -> void:
	pass


## His health for this hero: `want`, kept between a third and three times his usual.
func fit(want: float) -> void:
	var usual := max_health
	init_health(clampf(want, usual * FIT[0], usual * FIT[1]))
	_first_health = max_health
	print("[%s] health %d (usual %d, asked %d)" % [tag(), max_health, usual, want])


func _fight_tick(delta: float) -> void:
	_fight += delta
	if _paced < PACE_AT.size() and _fight >= PACE_AT[_paced]:
		_paced += 1
		_pace()


## How hard this hero hits him shows only once they fight: his health, full and left alike (so
## the bar at the top stays where it is), moves so that the fight takes about lasts() seconds.
func _pace() -> void:
	if dead or health <= 0.0:
		return
	var rate := _taken / _fight
	var whole := _fight + (health / rate if rate > 0.0 else 999.0)   # (at this rate, first blow to last)
	var short: float = lasts()[0]
	var long: float = lasts()[1]
	var k := 1.0
	if whole > long:
		k = clampf(maxf(3.0, long - _fight) / (whole - _fight), 0.4, 1.0)
	elif whole < short:
		k = minf(1.6 if _paced == 1 else 2.5, (short - _fight) / maxf(0.5, whole - _fight))
	if absf(k - 1.0) < 0.05:
		return
	max_health *= k
	health *= k
	_first_health *= k
	print("[%s] pace at %.0f s: heading for %.0f s, health x%.2f" % [tag(), _fight, whole, k])


## What is left of a blow: a special's many blades all find so big a body at once, and together
## they take a share; nor does a storm of blades end the fight before he has done a thing.
func _share(amount: float) -> float:
	if amount >= Actor.KILL:
		return amount
	if special_hit:
		if _fight - _special_at > 1.5:
			_special_at = _fight
			_special_took = 0.0
		amount = clampf(max_health * SPECIAL_MOST - _special_took, 1.0, amount)
		_special_took += amount
		return amount
	if _fight - _second_at > 1.0:
		_second_at = _fight
		_second_took = 0.0
	# (one huge blow, like Wrecking Moon's, is cut the same way past that line)
	var room := maxf(0.0, max_health * SECOND_MOST * _open - _second_took)
	if amount > room:
		amount = room + (amount - room) / 4.0
	_second_took += amount
	return amount


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	var had := health
	super(_share(amount), direction, push, crit)
	_taken += maxf(0.0, had - health)
	_flinch_left = 0.0       # (too much of him to flinch)


## Walks to `goal` round whatever stands in between.
func _go(goal: Vector3, delta: float, k: float) -> void:
	var dir := goal - global_position
	dir.y = 0.0
	if Room.current:
		var r := minf(radius, 0.75)
		var way: Vector3 = Room.current.route(global_position, goal, r)
		dir = way if not Room.current.last_clear else Room.current.steer(global_position, dir.normalized(), r)
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		stand(delta)
		return
	if _slow_left > 0.0:
		k *= 0.6
	move_by(dir.normalized() * move_speed * k * delta, delta)
	face(dir, 7.0, delta)
	visual.set_moving(true)
