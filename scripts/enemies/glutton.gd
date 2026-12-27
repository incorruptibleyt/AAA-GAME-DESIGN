class_name Glutton
extends Enemy
## The Glutton (Bone Feast's own foe, in the Feast Hall, feast_hall.gd): a huge skeleton king
## of the table. He is no boss, but he fights with a bar at the top of the screen.
##
## The rule: skeletons you fell leave their bones, he walks over and eats them, and each meal
## makes him a size bigger: more health, a longer fork, a wider belly flop. Three answers:
##  - step on the bones before he gets there (BoneHeap),
##  - hit him hard while he eats: he chokes, spits it out and shrinks a size,
##  - or let him grow: the bigger he is, the more he is worth.
## When he falls, the skeletons that served him fall too.

enum Mode { ENTER, ROAR, CHASE, STAB, FLOP, AIR, DOWN, SEEK, EAT, BURP, CHOKE }

const FILE := "glutton"
const K := 1.18              # the sculpt's size (Enemy.create draws every foe 1.2 times bigger)
const MOST := 5              # sizes he can grow
const GROW := 0.08          # how much taller each makes him
const HEALTH := 560.0
const MEAL_HEALTH := 0.16    # of his first health, added by a meal
const MEAL_HEAL := 0.10
const EAT_TIME := 1.35
const CHOKE_AT := 0.10       # of his health, dealt while he eats: he chokes (never on his first meal)
const CHOKE_TIME := 2.0
const CHOKE_DAMAGE := 1.25
const STAB_TIME := 0.8
const FLOP_TIME := 0.7
const AIR_TIME := 0.62
const DOWN_TIME := 1.25
const BURP_TIME := 0.75
const ENTER_TIME := 1.05
const FIT := [0.25, 3.0]
const LASTS := [13.0, 21.0]  # seconds the fight should take (_pace)
const PACE_AT := [1.5, 3.0, 4.5, 6.5, 9.0, 12.0, 17.0, 22.0, 26.0, 30.0, 35.0]   # seconds into it when that is looked at
# Dec 26 2026: in a five-floor feast run on a real phone he landed nothing at all: a strong hero felled him
# in about 9 s, and he had spent most of them walking to his meals (one or two attacks a fight, counted
# with the robot). So he opens with a belly flop, strikes between two meals, and once he has eaten
# he bounces: a second flop right after the first, at where the hero went.
const FLOP_REST := 4.2       # seconds between two flops
const FULL_TIME := 3.8       # seconds after a meal before he looks for the next
const BOUNCE_AT := 1         # sizes
const BOUNCE_TIME := 0.38    # crouched before the bounce (and his time in the air comes on top)
const LEAP := 10.0           # metres his belly flop reaches
const SPECIAL_MOST := 0.16   # of his health, the most one special takes
const SECOND_MOST := 0.075   # of his health in one second: blows past it do a quarter
const COLOR := Color(1.0, 0.52, 0.2)
const GIRTH := 1.0          # how wide he stands, in metres from his middle

var size := 0
var _mode := Mode.ENTER
var _t := 0.0
var _cool := 0.6
var _full := 3.4             # seconds before he looks for bones (again): he strikes first
var _flop_wait := 0.0
var _bounced := false
var _landed := 0              # his blows that found the hero
var _first_health := HEALTH
var _big := 1.0              # how big he is drawn (it swells after a meal)
var _swell := 0.0
var _dir := Vector3.FORWARD
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _meal: Node3D        # a BoneHeap or a FeastFood
var _meals := 0
var _air := AIR_TIME
var _fight := 0.0
var _paced := 0
var _taken := 0.0            # blows he took, all told
var _eat_hurt := 0.0
var _bite := 0
var _special_at := -9.0
var _special_took := 0.0
var _second_at := -9.0
var _second_took := 0.0
var _ph := 0.0
var _step := 0.0
var _body := {}
var _pose := {"lean": 0.0, "arm_r": -0.55, "arm_l": -0.75, "poke": 0.0, "head": 0.0, "jaw": 0.1, "sink": 0.0}


func _setup() -> void:
	die_sound = "die"
	# (on deeper floors he keeps pace with their bosses, as Enemy.create does for those)
	init_health(HEALTH * minf(2.2, 1.0 + 0.3 * (Game.strength_floor() - 1)))
	move_speed = 2.3
	contact_damage = 0.0     # (his fork and his belly do it)
	drop_chance = 1.0
	knockback_scale = 0.04
	radius = GIRTH
	center_height = 0.95 * K
	_spawn_timer = 0.0
	visual = PartVisual.new()
	visual.foe = true
	visual.soft_flash = true   # (struck nearly every frame: a bosses' glow at his edge. The skeletons' solid white frame made a grey clay statue of him)
	add_child(visual)
	_body = build(visual as PartVisual)
	_add_blob()


## The body on `v`, piece by piece: [arms, legs, head, jaw, belly].
static func build(v: PartVisual) -> Dictionary:
	var skin := FeastHall.sheet(FILE)
	var parts := [["GBody", Vector3.ZERO, 1.0], ["GBelly", Vector3(0, 0.93, 0.12), 1.0], ["GHead", Vector3(0, 1.5, 0.10), 1.12],
		["GJaw", Vector3(0, 0.13, 0.06), 1.0], ["GArmR", Vector3(-0.74, 1.38, 0.02), 1.0], ["GArmL", Vector3(0.74, 1.38, 0.02), 1.0],
		["GLeg", Vector3(0.24, 0.5, 0), 1.0], ["GLeg", Vector3(-0.24, 0.5, 0), 1.0]]
	var worn := []
	for p: Array in parts:
		worn.append([FeastHall.part(p[0], FILE), skin, p[1], p[2]])
	var made := v.wear(worn)
	(made[3] as Node3D).reparent(made[2], false)
	# (the stew in his ribs glows brighter the more he has eaten: his own copy of the sheet)
	var stew := skin.duplicate() as StandardMaterial3D
	(made[1] as MeshInstance3D).material_override = stew
	v._model.scale = Vector3.ONE * K
	return {"body": made[0], "belly": made[1], "head": made[2], "jaw": made[3], "arm_r": made[4], "arm_l": made[5],
		"leg_l": made[6], "leg_r": made[7], "stew": stew}


func display_name() -> String:
	return "The Glutton"


func kind_name() -> String:
	return "Glutton"


func boss_color() -> Color:
	return COLOR


func chunk_col() -> Color:
	return Color(1.0, 0.9, 0.7)


## No special finishes him off whatever health he has left.
func one_shots() -> bool:
	return false


func coin_value() -> int:
	return 8 + 5 * size + 2 * Game.strength_floor()


func freeze_solid(seconds: float) -> void:
	chill(seconds + 1.0)     # (cold slows him, but there is too much of him to freeze)


func can_be_hit() -> bool:
	return super() and _mode != Mode.ENTER


# ---------------------------------------------------------------- the fight

## His health for this hero: `want`, kept between a third and three times his usual.
func fit(want: float) -> void:
	var usual := max_health
	init_health(clampf(want, usual * FIT[0], usual * FIT[1]))
	_first_health = max_health
	print("[feast] health %d (usual %d, asked %d)" % [max_health, usual, want])


## How hard this hero hits him shows only once they fight: his health, full and left alike (so
## the bar at the top stays where it is), moves so that the fight takes about LASTS seconds.
func _pace() -> void:
	if dead or health <= 0.0:
		return
	var rate := _taken / _fight
	var whole := _fight + (health / rate if rate > 0.0 else 999.0)   # (at this rate, first blow to last)
	var k := 1.0
	if whole > LASTS[1]:
		k = clampf(maxf(3.0, LASTS[1] - _fight) / (whole - _fight), 0.4, 1.0)
	elif whole < LASTS[0]:
		k = minf(1.6 if _paced == 1 else 2.5, (LASTS[0] - _fight) / maxf(0.5, whole - _fight))
	if absf(k - 1.0) < 0.05:
		return
	max_health *= k
	health *= k
	_first_health *= k
	print("[feast] pace at %.0f s: heading for %.0f s, health x%.2f" % [_fight, whole, k])


## He leaves the high seat in one leap over the table and lands by the gate.
func leap_in(to: Vector3) -> void:
	_mode = Mode.ENTER
	_t = ENTER_TIME
	_from = global_position
	_to = Room.current.resolve_move(to, Vector3.ZERO, radius) if Room.current else to
	face(_to - _from, 100.0, 1.0)
	Sfx.play("dash", 0.7, 0.55)
	track(Telegraph.circle(_to, 2.6, ENTER_TIME, _land.bind(_to, 2.6, 14.0), 0.5))


func _think(hero: Hero, delta: float) -> void:
	var to := hero.global_position - global_position
	to.y = 0.0
	_t -= delta
	_cool -= delta
	_full -= delta
	_flop_wait -= delta
	if _mode != Mode.ENTER:
		_fight += delta
		if _paced < PACE_AT.size() and _fight >= PACE_AT[_paced]:
			_paced += 1
			_pace()
	match _mode:
		Mode.ENTER:
			var k := clampf(1.0 - _t / ENTER_TIME, 0.0, 1.0)
			global_position = _from.lerp(_to, k)
			(visual as PartVisual).lift.position.y = sin(k * PI) * 3.4 + lerpf(0.35, 0.0, k)
			if _t <= 0.0:
				(visual as PartVisual).lift.position.y = 0.0
				_mode = Mode.ROAR
				_t = 1.0
				Sfx.play("roar_glutton", 0.9)
		Mode.ROAR:
			stand(delta)
			face(to, 6.0, delta)
			if _t <= 0.0:
				_mode = Mode.CHASE
				_cool = 0.3
		Mode.CHASE:
			_choose(hero, to, delta)
		Mode.STAB:
			stand(delta)
			face(_dir, 14.0, delta)
			if _t <= -0.4:
				_rest(0.75)
		Mode.FLOP:
			stand(delta)
			face(_to - global_position, 12.0, delta)
			if _t <= 0.0:
				_mode = Mode.AIR
				_t = _air
				_from = global_position
				Sfx.play("dash", 0.6, 0.6)
				Fx.dust(global_position, 10)
		Mode.AIR:
			var k := clampf(1.0 - _t / _air, 0.0, 1.0)
			global_position = _from.lerp(_to, k)
			(visual as PartVisual).lift.position.y = sin(k * PI) * (1.2 + 1.3 * _air)
			if _t <= 0.0:
				if size >= BOUNCE_AT and not _bounced and not hero.dead:
					_flop(hero, true)
				else:
					_mode = Mode.DOWN
					_t = DOWN_TIME
		Mode.DOWN:
			stand(delta)
			if _t <= 0.0:
				_rest(0.5)
		Mode.SEEK:
			_seek(delta)
		Mode.EAT:
			stand(delta)
			_eat()
		Mode.BURP:
			stand(delta)
			face(_dir, 8.0, delta)
			if _t <= -0.35:
				_rest(0.6)
		Mode.CHOKE:
			stand(delta)
			if _t <= 0.0:
				_rest(0.2)


func _rest(seconds: float) -> void:
	_mode = Mode.CHASE
	_cool = seconds


func _choose(hero: Hero, to: Vector3, delta: float) -> void:
	var far := to.length()
	if _cool <= 0.0 and _full <= 0.0 and size < MOST:
		_meal = _nearest_meal()
		if _meal != null:
			_mode = Mode.SEEK
			_t = 6.0
			return
	if _cool <= 0.0:
		if far < _reach() - 0.5:
			_stab(to)
			return
		if _flop_wait <= 0.0 or (far > 7.0 and _flop_wait <= 3.2):   # (nobody shoots him from the far wall for long)
			_flop(hero)
			return
	if far > _reach() * 0.62:
		_go(hero.global_position, delta, 1.0)
	else:
		stand(delta)
		face(to, 6.0, delta)


## Walks to `goal` round the tables.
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


func _nearest_meal() -> Node3D:
	var best: Node3D = null
	var best_d := 11.0
	for h: BoneHeap in BoneHeap.all:
		if h.claimed or h.is_queued_for_deletion():
			continue
		var d := h.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = h
	for f: FeastFood in FeastFood.all:
		if f.claimed or f.is_queued_for_deletion():
			continue
		var d := f.global_position.distance_to(global_position) - 1.5   # (roast before bones)
		if d < best_d:
			best_d = d
			best = f
	return best


func _seek(delta: float) -> void:
	if not is_instance_valid(_meal) or _meal.is_queued_for_deletion() or _t <= 0.0:
		_rest(0.0)
		return
	var d := _meal.global_position - global_position
	d.y = 0.0
	if d.length() > radius + 0.55:
		_go(_meal.global_position, delta, 1.55)   # (he hurries to a meal)
		return
	_mode = Mode.EAT
	_t = EAT_TIME
	_dir = d.normalized() if d.length_squared() > 0.001 else -global_basis.z
	_meal.claimed = true
	_meals += 1
	_eat_hurt = 0.0
	_bite = 0


func _eat() -> void:
	if not is_instance_valid(_meal) or _meal.is_queued_for_deletion():
		_rest(0.3)
		return
	face(_dir, 12.0, get_process_delta_time())
	var bites := int((EAT_TIME - _t) / (EAT_TIME / 3.0))
	if bites > _bite and bites < 3:
		_bite = bites
		Sfx.play("chomp", 0.6, 0.9 + 0.08 * bites)
		Fx.bone_chunks(_meal.global_position + Vector3.UP * 0.4, 3)
	if _t <= 0.0:
		_meal.eaten()
		_meal = null
		_grow()


func _grow() -> void:
	size = mini(size + 1, MOST)
	_swell = 1.0
	max_health += _first_health * MEAL_HEALTH
	health = minf(max_health, health + _first_health * (MEAL_HEALTH + MEAL_HEAL))
	_girth()
	_full = FULL_TIME
	Sfx.play("gulp", 0.8, 1.0 - 0.05 * size)
	Fx.shockwave(global_position, COLOR, 2.2, 0.35)
	Fx.magic(center(), Color(1.0, 0.7, 0.3), 14)
	DamageNumber.word(self, "BIGGER!" if size < MOST else "STUFFED!", Color(1.0, 0.72, 0.3))
	Game.shake(0.12)
	Game.glutton_grew(self)
	print("[feast] he eats, size %d, health %d / %d" % [size, health, max_health])
	var hero := Game.hero
	if hero and not hero.dead and hero.global_position.distance_to(global_position) < _gas() + 1.0:
		_burp(hero.global_position - global_position)
	else:
		_rest(0.35)


## The hero took the bones from under his fork.
func robbed() -> void:
	if _mode == Mode.EAT or _mode == Mode.SEEK:
		_meal = null
		DamageNumber.word(self, "HEY!", Color(1.0, 0.85, 0.5))
		_rest(0.5)


## A giant hero's foot came down on him: the wind goes out of him.
func stamped() -> void:
	if not dead and _mode != Mode.ENTER and _mode != Mode.AIR:
		_choke()


func _choke() -> void:
	if is_instance_valid(_meal):
		_meal.eaten()
	_meal = null
	_mode = Mode.CHOKE
	_t = CHOKE_TIME
	_full = 3.0
	if size > 0:
		size -= 1
		max_health -= _first_health * MEAL_HEALTH
		health = minf(health, max_health)
		_girth()
	Sfx.play("choke", 0.9)
	Fx.hit_burst(center() + Vector3.UP * 0.4, 2.4, Color(1.0, 0.8, 0.4))
	Fx.bone_chunks(center() + Vector3.UP * 0.5, 9)
	Pickup.drop_coins(global_position - global_basis.z * 0.9, 3)
	DamageNumber.word(self, "CHOKES!", Color(0.65, 1.0, 0.6), 1.0)
	Game.glutton_grew(self)
	print("[feast] he chokes, size %d, health %d" % [size, health])


func _girth() -> void:
	radius = minf(GIRTH + 0.06 * size, 1.18)
	center_height = 0.95 * K * FOE_GROW * (1.0 + GROW * size)


func _reach() -> float:
	return 4.7 + 0.4 * size


func _gas() -> float:
	return 5.0 + 0.35 * size


func _stab(to: Vector3) -> void:
	_mode = Mode.STAB
	_t = STAB_TIME
	_dir = to.normalized() if to.length_squared() > 0.001 else -global_basis.z
	var w := 1.4 + 0.14 * size
	track(Telegraph.line(global_position + _dir * 0.5, _dir, _reach(), w, STAB_TIME, _stabbed.bind(global_position, _dir, _reach() + 0.5, w), 0.4))


func _stabbed(at: Vector3, dir: Vector3, long: float, wide: float) -> void:
	if dead or _mode != Mode.STAB:
		return
	Sfx.play("swing", 0.8, 0.7)
	Fx.dust(at + dir * (long - 0.4), 10)
	Fx.hit_burst(at + dir * (long - 0.5) + Vector3.UP * 0.5, 1.6, Color(1.0, 0.9, 0.6))
	Game.shake(0.1)
	var hero := Game.hero
	if hero == null or not is_instance_valid(hero) or not hero.can_be_hit():
		return
	var d := hero.global_position - at
	d.y = 0.0
	var ahead := d.dot(dir)
	if ahead > -0.2 and ahead < long + hero.radius * 0.5 and absf(d.cross(dir).y) < wide * 0.5 + hero.radius * 0.5:
		_landed += 1
		Game.hit_source = kind_name()
		hero.take_damage(15.0 + 1.5 * size, dir, 9.0)


func _flop(hero: Hero, again := false) -> void:
	_bounced = again
	(visual as PartVisual).lift.position.y = 0.0
	var way := hero.global_position - global_position
	way.y = 0.0
	var at := global_position + way.limit_length(LEAP)
	at.x = clampf(at.x, -Room.HALF_W + 1.0, Room.HALF_W - 1.0)
	at.z = clampf(at.z, Room.far_z + 1.2, Room.HALF_L - 1.2)
	if Room.current:
		at = Room.current.resolve_move(at, Vector3.ZERO, radius)
	_to = at
	_air = AIR_TIME + 0.035 * maxf(0.0, at.distance_to(global_position) - 4.0)
	_mode = Mode.FLOP
	var crouch := BOUNCE_TIME if again else FLOP_TIME
	_t = crouch
	_flop_wait = FLOP_REST
	var r := 2.1 + 0.24 * size
	track(Telegraph.circle(at, r, crouch + _air, _land.bind(at, r, 20.0 + 2.0 * size), 0.5))


func _land(at: Vector3, r: float, hurt: float) -> void:
	if dead:
		return
	Fx.dust(at, 22)
	Fx.dust_ring(at, Color(1.0, 0.82, 0.6, 0.6), r, 26, 0.45)
	Fx.shockwave(at, COLOR, r, 0.32)
	Fx.floor_cracks(at, Color(1.0, 0.55, 0.2), r * 0.8, 1.2)
	Sfx.play("slam", 0.9, 0.85)
	Game.shake(0.3)
	var hero := Game.hero
	if hero != null and is_instance_valid(hero) and hero.can_be_hit():
		var d := hero.global_position - at
		d.y = 0.0
		if d.length() < r + hero.radius * 0.5:
			_landed += 1
			Game.hit_source = kind_name()
			hero.take_damage(hurt, d, 13.0)


func _burp(to: Vector3) -> void:
	_mode = Mode.BURP
	_t = BURP_TIME
	to.y = 0.0
	_dir = to.normalized() if to.length_squared() > 0.001 else -global_basis.z
	track(Telegraph.arc(global_position, _dir, _gas(), 0.5, BURP_TIME, _burped.bind(global_position, _dir, _gas()), 1.0, 0.3))


func _burped(at: Vector3, dir: Vector3, long: float) -> void:
	if dead or _mode != Mode.BURP:
		return
	Sfx.play("burp", 1.0, 1.05 - 0.05 * size)
	Game.shake(0.14)
	var side := dir.cross(Vector3.UP)
	for i in 5:
		var out := long * (0.25 + 0.17 * i)
		for s: float in [-0.28, 0.28]:
			Fx._burst(at + dir * out + side * s * out + Vector3.UP * 0.9, 5, Color(0.62, 0.85, 0.3, 0.55), 0.55, 1.5, 0.7, -0.4)
	var hero := Game.hero
	if hero == null or not is_instance_valid(hero) or not hero.can_be_hit():
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < long + hero.radius * 0.5 and (d.length() < 0.6 or absf(d.signed_angle_to(dir, Vector3.UP)) < 0.5 + 0.06):
		_landed += 1
		Game.hit_source = kind_name()
		hero.take_damage(12.0 + 1.5 * size, dir, 15.0)


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if _mode == Mode.CHOKE and amount < Actor.KILL:
		amount *= CHOKE_DAMAGE
	if special_hit and amount < Actor.KILL:
		# (a special's many blades all find so big a body at once: together they take a share)
		if _fight - _special_at > 1.5:
			_special_at = _fight
			_special_took = 0.0
		amount = clampf(max_health * SPECIAL_MOST - _special_took, 1.0, amount)
		_special_took += amount
	elif amount < Actor.KILL:
		# (nor does a storm of blades end the feast before he has eaten a thing)
		if _fight - _second_at > 1.0:
			_second_at = _fight
			_second_took = 0.0
		# (one huge blow, like Wrecking Moon's, is cut the same way past that line)
		var room := maxf(0.0, max_health * SECOND_MOST - _second_took)
		if amount > room:
			amount = room + (amount - room) / 4.0
		_second_took += amount
	var had := health
	super(amount, direction, push, crit)
	_taken += maxf(0.0, had - health)
	_flinch_left = 0.0       # (too much of him to flinch: only choking stops him)
	if dead or _mode != Mode.EAT:
		return
	_eat_hurt += maxf(0.0, had - health)
	if _meals > 1 and _eat_hurt >= max_health * CHOKE_AT:
		_choke()


## Coins, dishes and bones: he bursts.
func _on_death() -> void:
	var at := global_position
	(visual as PartVisual).lift.position.y = 0.0
	last_blow = Vector3.ZERO   # (nobody throws him: he bursts where he stands)
	if is_instance_valid(_meal):
		_meal.claimed = false
	super()
	Game.note_feast("Glutton %.0f s size %d landed %d" % [_fight, size, _landed])
	Sfx.play("burp", 0.9, 0.62)
	Fx.shockwave(at, COLOR, 4.5, 0.55)
	Fx.slam_wave(at, Color(1.0, 0.7, 0.3), 3.6, 0.5)
	Fx.bone_chunks(at + Vector3.UP * 0.9, 16, chunk_col())
	Fx._burst(at + Vector3.UP * 1.1, 26, Color(1.0, 0.6, 0.18, 0.95), 0.22, 6.5, 0.8, 8.0)
	Game.shake(0.4)


# ---------------------------------------------------------------- the body

func _liven(delta: float) -> void:
	super(delta)
	var v := visual as PartVisual
	v.rotation.x += 0.17 * WALK_LEAN * 0.8 * _live_step   # (he carries his belly upright)
	_step = move_toward(_step, 1.0 if visual._moving else 0.0, delta * 4.0)
	_ph += delta * lerpf(2.0, 7.0 if _mode != Mode.SEEK else 10.0, _step)
	_swell = maxf(0.0, _swell - delta * 1.6)
	_big = lerpf(_big, 1.0 + GROW * size, minf(1.0, delta * 5.0))
	var want := {"lean": 0.0, "arm_r": -0.55, "arm_l": -0.75, "poke": 0.0, "head": 0.0, "jaw": 0.08, "sink": 0.0}
	var quick := 9.0
	match _mode:
		Mode.ENTER:
			want.merge({"lean": -0.35, "arm_r": -2.3, "arm_l": -2.3, "jaw": 0.55}, true)
		Mode.ROAR:
			want.merge({"lean": 0.16, "arm_r": -1.7, "arm_l": -1.8, "jaw": 0.62, "head": -0.3}, true)
		Mode.STAB:
			if _t > 0.0:
				want.merge({"lean": 0.14, "arm_r": -0.25, "poke": -0.5, "arm_l": -0.4}, true)
			else:
				want.merge({"lean": -0.34, "arm_r": 0.1, "poke": 0.75, "jaw": 0.4}, true)
				quick = 30.0
		Mode.FLOP:
			want.merge({"sink": -0.22, "lean": -0.2, "arm_r": 0.5, "arm_l": 0.5, "head": 0.15}, true)
		Mode.AIR:
			want.merge({"lean": -1.1, "arm_r": -2.0, "arm_l": -2.0, "jaw": 0.6, "sink": 0.1}, true)
		Mode.DOWN:
			var up := clampf(1.0 - _t / 0.45, 0.0, 1.0)
			want.merge({"lean": lerpf(-1.32, 0.0, up), "sink": lerpf(0.48, 0.0, up), "arm_r": lerpf(-1.9, -0.55, up), "arm_l": lerpf(-1.9, -0.75, up), "jaw": 0.35}, true)
			quick = 16.0
		Mode.EAT:
			var u := (EAT_TIME - _t) / EAT_TIME * 3.0
			var dip := absf(sin(u * PI))
			want.merge({"lean": -0.3 - 0.35 * dip, "arm_r": lerpf(0.5, -1.25, 1.0 - dip), "arm_l": lerpf(0.4, -1.3, dip), "jaw": 0.12 + 0.5 * absf(sin(u * PI * 1.5)), "head": 0.25 * dip}, true)
			quick = 18.0
		Mode.BURP:
			if _t > 0.0:
				want.merge({"lean": 0.24, "head": -0.35, "arm_r": -0.1, "arm_l": -0.1, "jaw": 0.05}, true)
			else:
				want.merge({"lean": -0.3, "head": 0.1, "arm_r": -0.3, "arm_l": -0.3, "jaw": 0.7}, true)
				quick = 26.0
		Mode.CHOKE:
			var c := sin(_t * 26.0)
			want.merge({"lean": -0.22 + 0.12 * c, "arm_r": -1.5, "arm_l": -1.5, "head": 0.2 * c, "jaw": 0.55}, true)
			quick = 22.0
	for key: String in want:
		_pose[key] = lerpf(_pose[key], want[key], minf(1.0, delta * quick))
	pose(v, _body, _pose, _ph, _step, _big, _swell, size)
	if _blob:
		_blob.scale = Vector3.ONE * radius * 3.1


## The body as it stands now (the fight's, and the one at the table's head).
static func pose(v: PartVisual, b: Dictionary, p: Dictionary, ph: float, step: float, big: float, swell: float, sizes: int) -> void:
	var s := sin(ph)
	v._model.scale = Vector3.ONE * K * big * (1.0 + 0.16 * sin(swell * PI) * swell)
	v.lift.rotation.x = float(p.lean)
	v.lift.rotation.z = s * 0.10 * step
	v._model.position.y = float(p.sink) * K * big + absf(cos(ph)) * 0.05 * step
	var arm_r: Node3D = b.arm_r
	arm_r.rotation.x = float(p.arm_r) + s * 0.16 * step
	arm_r.position = Vector3(-0.74, 1.38, 0.02 + float(p.poke))
	(b.arm_l as Node3D).rotation.x = float(p.arm_l) - s * 0.2 * step
	(b.leg_l as Node3D).rotation.x = s * 0.6 * step
	(b.leg_r as Node3D).rotation.x = -s * 0.6 * step
	var head: Node3D = b.head
	head.rotation = Vector3(float(p.head), sin(ph * 0.5) * 0.12, -s * 0.09 * step)
	(b.jaw as Node3D).rotation.x = maxf(0.0, float(p.jaw))
	var belly: Node3D = b.belly
	var wob := sin(ph * 2.0 + 0.6) * (0.03 + 0.03 * step)
	var full := 1.0 + 0.085 * sizes + 0.25 * swell
	belly.scale = Vector3(full * (1.0 + wob), full * (1.0 - wob), full * (1.0 + wob * 0.6))
	(b.stew as StandardMaterial3D).emission_energy_multiplier = 1.0 + 0.45 * sizes + 2.5 * swell + 0.15 * sin(ph * 0.7)


# ---------------------------------------------------------------- at the table

## Before the gate opens he sits at the head of the table and eats (nothing can touch him).
static func seat(room: Room, at: Vector3) -> void:
	var s := Seated.new()
	s.name = "GluttonSeat"
	room.add_child(s)
	s.position = at


class Seated extends Node3D:
	var _v: PartVisual
	var _b := {}
	var _ph := randf() * 6.0

	func _ready() -> void:
		_v = PartVisual.new()
		_v.foe = true
		add_child(_v)
		_v.scale = Vector3.ONE * Enemy.FOE_GROW
		_b = Glutton.build(_v)
		rotation.y = PI   # (he faces the hall)

	func _process(delta: float) -> void:
		_ph += delta * 2.2
		var u := sin(_ph)
		var chew := absf(sin(_ph * 3.0))
		Glutton.pose(_v, _b, {"lean": -0.06 + 0.04 * u, "arm_r": -0.6 - 0.75 * maxf(0.0, u), "arm_l": -0.7 - 0.7 * maxf(0.0, -u),
			"poke": 0.0, "head": 0.1 * u, "jaw": 0.05 + 0.3 * chew, "sink": 0.16}, _ph * 0.6, 0.0, 1.0, 0.0, 0)
		(_b.leg_l as Node3D).rotation.x = -1.25
		(_b.leg_r as Node3D).rotation.x = -1.25
