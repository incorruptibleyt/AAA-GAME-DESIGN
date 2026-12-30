class_name BoneStag
extends HallFoe
## The Bone Stag (Hunter's Week's own foe, in the Wildwood, hunt_hall.gd): the skeleton of a
## great stag, taller than a horse, foxfire in its ribs.
##
## The rule: it charges in a straight line. The line follows the hero while it paws the ground,
## then holds still, bright, just before it goes, and shows where it will end. If that is a
## tree, its antlers stick in the trunk: it is yours for a few seconds, and struck half again as
## hard. When it tears loose the tree comes down (on whoever stands there) and one antler stays
## behind. With both gone it grows ghost antlers, and the herd it once led charges beside it.
## A charge that finds no tree is not the last: it turns on its heel and comes again.
##  - stand in front of a tree, and step aside,
##  - keep off its flanks: it rears up at whoever stands close,
##  - and mind the lanes when it calls: the ghosts of its herd run through them.

enum Mode { ENTER, ROAR, PROWL, AIM, CHARGE, SKID, STUCK, STOMP, CALL, BAY }

const FILE := "stag"
const K := 1.08              # the sculpt's size (Enemy.create draws every foe 1.2 times bigger)
const HEALTH := 560.0
const ENTER_TIME := 1.15
const AIM_TIME := 0.85
const LOCK := 0.36           # seconds before it goes that its line stops following the hero
const AIM_AGAIN := 0.62       # when it turns on its heel and comes again
const SPEED := 17.0          # metres a second in a charge
const LONGEST := 15.0        # metres a charge goes
const LANE := 1.9            # how wide its charge is
const NOSE := 1.85           # metres from its middle to the points of its lowered antlers
const STUCK_TIME := 2.7
const STUCK_DAMAGE := 1.5
const BAY_TIME := 2.6        # held by the ghost hounds (hunt_horn.gd)
const SKID_TIME := 0.5
const STOMP_TIME := 0.6
const STOMP_R := 2.7
const CALL_TIME := 1.0
const CALL_EVERY := 8.5
const HERD_LANE := 1.45
const HERD_GAP := 2.75       # between the middles of two lanes
const KEEP := 5.6            # metres it keeps from the hero while it circles
const COLOR := Color(0.45, 1.0, 0.72)

var _mode := Mode.ENTER
var _t := 0.0
var _cool := 0.5
var _close := 0.0            # seconds the hero has stood at its side
var _call_wait := 7.5
var _stomp_wait := 1.0
var _dir := Vector3.FORWARD
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _run := 0.0              # metres left of this charge
var _lane: Telegraph         # its line on the floor
var _locked := false
var _tree: HuntTree          # the one it will hit
var _again := 0              # charges since it last stood still: it comes again after a wall
var _hit_hero := false
var _hit_dead: Array[Enemy] = []
var _spin := 1.0
var _spot := Vector3.ZERO    # where it circles to
var _spot_at := 0.0
var _antlers := 2
var _stuck := 0              # times it has been caught
var _charges := 0
var _stuck_hurt := 0.0
var _beat := 0.0             # till the next hoofbeat's sound
var _puff := 0.0
var _ph := 0.0
var _step := 0.0
var _gallop := 0.0
var _body := {}
var _pose := {"neck": 0.0, "head": 0.0, "twist": 0.0, "jaw": 0.05, "rear": 0.0, "sink": 0.0, "brace": 0.0, "paw": 0.0}


func _setup() -> void:
	die_sound = "die"
	# (on deeper floors it keeps pace with their bosses, as Enemy.create does for those)
	init_health(HEALTH * minf(2.2, 1.0 + 0.3 * (Game.strength_floor() - 1)))
	move_speed = 3.1
	contact_damage = 0.0     # (its antlers and its hooves do it)
	drop_chance = 1.0
	knockback_scale = 0.03
	radius = 0.95
	center_height = 1.05
	_spawn_timer = 0.0
	visual = PartVisual.new()
	visual.foe = true
	visual.soft_flash = true
	add_child(visual)
	_body = build(visual as PartVisual)
	_add_blob()


## The body on `v`, piece by piece: neck > head > jaw, two antlers; four legs of two parts.
static func build(v: PartVisual) -> Dictionary:
	var skin := HuntHall.sheet(FILE)
	var parts := [["SBody", Vector3.ZERO, 1.0], ["SNeck", Vector3(0, 1.50, 0.62), 1.0], ["SHead", Vector3(0, 0.62, 0.40), 1.15],
		["SJaw", Vector3(0, -0.02, 0.06), 1.0], ["SAnt", Vector3(0.127, 0.29, -0.022), 1.0], ["SAnt", Vector3(-0.127, 0.29, -0.022), 1.0],
		["SLegF", Vector3(0.29, 1.20, 0.60), 1.0], ["SLegF", Vector3(-0.29, 1.20, 0.60), 1.0],
		["SLegB", Vector3(0.22, 1.40, -0.68), 1.0], ["SLegB", Vector3(-0.22, 1.40, -0.68), 1.0],
		["SShinF", Vector3(0, -0.52, -0.02), 1.0], ["SShinF", Vector3(0, -0.52, -0.02), 1.0],
		["SShinB", Vector3(0, -0.64, -0.18), 1.0], ["SShinB", Vector3(0, -0.64, -0.18), 1.0]]
	var worn := []
	for p: Array in parts:
		worn.append([HuntHall.part(p[0], FILE), skin, p[1], p[2]])
	var m := v.wear(worn)
	(m[2] as Node3D).reparent(m[1], false)
	for i in [3, 4, 5]:
		(m[i] as Node3D).reparent(m[2], false)
	(m[5] as Node3D).scale.x = -1.0
	for i in 4:
		(m[10 + i] as Node3D).reparent(m[6 + i], false)
	v._model.scale = Vector3.ONE * K
	return {"body": m[0], "neck": m[1], "head": m[2], "jaw": m[3], "ants": [m[4], m[5]],
		"legs": [m[6], m[7], m[8], m[9]], "shins": [m[10], m[11], m[12], m[13]]}


func display_name() -> String:
	return "The Bone Stag"


func kind_name() -> String:
	return "Bone Stag"


func tag() -> String:
	return "hunt"


## A charge, a tree, a charge: it needs a little longer than the Glutton to show what it does.
func lasts() -> Array:
	return [16.0, 24.0]


func report() -> String:
	return "Bone Stag %.0f s charges %d stuck %d landed %d" % [_fight, _charges, _stuck, _landed]


func over_line() -> String:
	return "THE HUNT IS OVER!"


func bar_name() -> String:
	return display_name() + (" · GHOST ANTLERS" if _antlers == 0 else "")


func boss_color() -> Color:
	return COLOR


func chunk_col() -> Color:
	return Color(0.9, 1.0, 0.9)


func coin_value() -> int:
	return 8 + 5 * (2 - _antlers) + 2 * Game.strength_floor()


func can_be_hit() -> bool:
	return super() and _mode != Mode.ENTER


# ---------------------------------------------------------------- the fight

## It gallops in from the far end, over whatever lies in the way.
func come_in(to: Vector3) -> void:
	_mode = Mode.ENTER
	_t = ENTER_TIME
	_from = global_position
	_to = Room.current.resolve_move(to, Vector3.ZERO, radius) if Room.current else to
	face(_to - _from, 100.0, 1.0)
	Sfx.play("bellow", 0.8, 1.1)


func _think(hero: Hero, delta: float) -> void:
	var to := hero.global_position - global_position
	to.y = 0.0
	_t -= delta
	_cool -= delta
	_call_wait -= delta
	if _mode != Mode.ENTER:
		_fight_tick(delta)
	match _mode:
		Mode.ENTER:
			var k := clampf(1.0 - _t / ENTER_TIME, 0.0, 1.0)
			global_position = _from.lerp(_to, k)
			(visual as PartVisual).lift.position.y = absf(sin(k * PI * 2.5)) * 0.8 * (1.0 - k)
			_hooves(delta)
			if _t <= 0.0:
				_mode = Mode.ROAR
				_t = 1.0
				_spin = 1.0 if randf() < 0.5 else -1.0
				Sfx.play("bellow", 1.0, 0.9)
				Game.shake(0.2)
				Fx.shockwave(global_position, COLOR, 3.2, 0.45)
		Mode.ROAR:
			stand(delta)
			face(to, 6.0, delta)
			if _t <= 0.0:
				_rest(0.5)
		Mode.PROWL:
			_prowl(hero, to, delta)
		Mode.AIM:
			stand(delta)
			if _t > LOCK:
				_take_aim(hero)
				if is_instance_valid(_lane):
					_lane.lay(global_position + _dir * 0.6, _dir, _run + NOSE - 0.6)
			elif not _locked:
				_lock()
			face(_dir, 14.0, delta)
			if _t <= 0.0:
				_mode = Mode.CHARGE
				_hit_hero = false
				_hit_dead.clear()
				_beat = 0.0
				Sfx.play("dash", 0.7, 0.6)
				Fx.dust(global_position - _dir * 0.8, 12)
		Mode.CHARGE:
			_charge(hero, delta)
		Mode.SKID:
			var v := SPEED * 0.45 * clampf(_t / SKID_TIME, 0.0, 1.0)
			if Room.current:
				global_position = Room.current.resolve_move(global_position, _dir * v * delta, radius)
			visual.set_moving(false)
			if _t <= 0.0:
				if hero.dead or _again >= (2 if _antlers == 0 else 1) or not _aim(hero, _again + 1):
					_rest(0.7)
		Mode.STUCK:
			visual.set_moving(false)
			if _t <= 0.0 or _stuck_hurt >= max_health * 0.3:
				_tear_loose()
		Mode.BAY:
			visual.set_moving(false)
			face(to, 1.2, delta)
			if _t <= 0.0:
				_rest(0.6)
		Mode.STOMP:
			stand(delta)
			face(to, 3.0, delta)
			if _t <= -0.35:
				_rest(0.4)
		Mode.CALL:
			stand(delta)
			face(to, 4.0, delta)
			if _t <= 0.0:
				_rest(0.2)


func _rest(seconds: float) -> void:
	_mode = Mode.PROWL
	_cool = seconds
	_spot_at = 0.0
	_open = 1.0


## It circles, and looks for a spot with the hero between itself and a tree.
func _prowl(hero: Hero, to: Vector3, delta: float) -> void:
	var far := to.length()
	_close = _close + delta if far < STOMP_R - 0.2 else maxf(0.0, _close - delta * 2.0)
	_stomp_wait -= delta
	if _close > 0.45 and _stomp_wait <= 0.0:
		_stomp()
		return
	if _call_wait <= 0.0 and _cool <= 0.0:
		_call(hero)
		return
	_spot_at -= delta
	if _spot_at <= 0.0:
		_spot_at = 0.35
		_spot = _pick_spot(hero, to)
	var left := _spot - global_position
	left.y = 0.0
	# (a charge when it stands where it wants to, and in any case before long)
	if _cool <= 0.0 and far > 2.6 and (left.length() < 0.9 or _cool < -1.6 or far > 9.0) and _aim(hero):
		return
	if left.length() > 0.5:
		_go(_spot, delta, 1.9)
		_beat -= delta
		if _beat <= 0.0:
			_beat = 0.34
			Sfx.play("hoof", 0.22, randf_range(0.9, 1.1))
	else:
		stand(delta)
		face(to, 6.0, delta)


func _pick_spot(hero: Hero, to: Vector3) -> Vector3:
	var h := hero.global_position
	var room := Room.current
	var best := Vector3.ZERO
	var best_d := INF
	if room != null:
		for t in HuntTree.all:
			var back := h - t.global_position
			back.y = 0.0
			var d := back.length()
			if d < 0.9 or d > 8.5:
				continue
			var out := back / d
			if not room.clear_walk(h, t.global_position + out * (HuntHall.TREE_R + 0.7), 0.4):
				continue
			for keep: float in [KEEP, KEEP - 1.5, KEEP + 1.6, KEEP - 2.6]:
				var p := h + out * keep
				if not room.is_walkable(p, radius) or not room.clear_walk(p, h, 0.45):
					continue
				var way := p.distance_to(global_position)
				if way < best_d:
					best_d = way
					best = p
				break
	if best_d < 12.0:
		return best
	# no tree will do: round the hero, the way it was going
	var a := atan2(-to.x, -to.z) + _spin * 0.7
	for i in 4:
		var p := h + Vector3(sin(a), 0, cos(a)) * KEEP
		if room == null or room.is_walkable(p, radius):
			return p
		if i == 1:
			_spin = -_spin
		a += _spin * 0.8
	return global_position


## Where a charge from `from` along `dir` ends: [metres, the tree it hits or null].
static func path(from: Vector3, dir: Vector3) -> Array:
	var most := LONGEST
	var edge := 1.0
	if absf(dir.x) > 0.001:
		most = minf(most, ((Room.HALF_W - edge) * signf(dir.x) - from.x) / dir.x)
	if absf(dir.z) > 0.001:
		most = minf(most, ((Room.HALF_L - edge if dir.z > 0.0 else Room.far_z + edge) - from.z) / dir.z)
	most = maxf(0.6, most)
	var hit: HuntTree = null
	for t in HuntTree.all:
		var d := t.global_position - from
		d.y = 0.0
		var ahead := d.dot(dir)
		if ahead < 1.0 or absf(d.dot(dir.cross(Vector3.UP))) > HuntHall.TREE_R + 0.42:
			continue
		var stop := maxf(0.2, ahead - NOSE)
		if stop < most:
			most = stop
			hit = t
	return [most, hit]


## It lowers its head. (No, false, with a wall right behind the hero and no run-up: it circles on.)
func _aim(hero: Hero, again := 0) -> bool:
	_take_aim(hero)
	if _run < 2.4 and _tree == null and _cool > -3.0:
		return false
	_again = again
	_mode = Mode.AIM
	_t = AIM_AGAIN if again > 0 else AIM_TIME
	_locked = false
	_charges += 1
	Sfx.play("hoof", 0.6, 0.8)
	_lane = track(Telegraph.line(global_position + _dir * 0.6, _dir, _run + NOSE - 0.6, LANE, _t, Callable(), 0.5))
	return true


## Where it would go now: at the hero, and at the tree behind them if one is all but in line.
func _take_aim(hero: Hero) -> void:
	_dir = hero.global_position - global_position
	_dir.y = 0.0
	_dir = _dir.normalized() if _dir.length_squared() > 0.001 else -global_basis.z
	var way := path(global_position, _dir)
	if way[1] == null:
		# (it goes for both, as long as the hero stays in its lane)
		for t in HuntTree.all:
			var at := t.global_position - global_position
			at.y = 0.0
			var d := at.normalized()
			var h := hero.global_position - global_position
			h.y = 0.0
			if at.length() < h.length() + 0.8 or absf(h.dot(d.cross(Vector3.UP))) > LANE * 0.4 or h.dot(d) < 0.0:
				continue
			var other := path(global_position, d)
			if other[1] == t:
				_dir = d
				way = other
				break
	_run = way[0]
	_tree = way[1]


## The line holds still: that way it goes. Its herd takes the lanes beside it once the ghost
## antlers have grown.
func _lock() -> void:
	_locked = true
	print("[hunt] charge %d at %.1f s: %s, %.1f m" % [_charges, _fight, "tree" if _tree != null else "wall", _run])
	Sfx.play("hoof", 0.5, 1.2)
	if _antlers > 0:
		return
	var side := _dir.cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var at := global_position + side * s * HERD_GAP
		if absf(at.x) < Room.HALF_W - 0.4 and at.z < Room.HALF_L - 0.4 and at.z > Room.far_z + 0.4:
			_ghost_run(at - _dir * 1.5, _dir, minf(LONGEST, path(at, _dir)[0] + 3.0), _t, 0.0)


func _charge(hero: Hero, delta: float) -> void:
	var by := minf(_run, SPEED * (1.12 if _antlers == 0 else 1.0) * (0.75 if _slow_left > 0.0 else 1.0) * delta)
	global_position += _dir * by
	_run -= by
	face(_dir, 30.0, delta)
	visual.set_moving(true)
	_hooves(delta)
	var nose := global_position - _dir * 0.7
	if not _hit_hero and hero.can_be_hit() and in_strip(hero.global_position, nose, _dir, 0.7 + NOSE, LANE * 0.84, hero.radius * 0.4):
		_hit_hero = true
		_landed += 1
		Game.hit_source = kind_name()
		var side := _dir.cross(Vector3.UP)
		var off := signf((hero.global_position - global_position).dot(side))
		hero.take_damage(21.0, (_dir + side * (off if off != 0.0 else 1.0) * 0.8).normalized(), 15.0)
		Fx.hit_burst(hero.center(), 2.0, Color(0.8, 1.0, 0.85))
	# (it runs down its own dead)
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and a != self and not a.dead and not _hit_dead.has(a) and (a as Enemy).can_be_hit() \
				and in_strip(a.global_position, nose, _dir, 0.7 + NOSE, LANE * 0.55, a.radius * 0.5):
			_hit_dead.append(a)
			a.take_damage(a.max_health * 0.34, _dir, 11.0)
	if _run > 0.001:
		return
	if _tree != null and is_instance_valid(_tree) and _tree.stands():
		_stick()
		return
	_mode = Mode.SKID
	_t = SKID_TIME
	Fx.skid(global_position, _dir)
	Fx.dust(global_position + _dir * 0.8, 12)
	Game.shake(0.1)


## Its antlers are in the trunk.
func _stick() -> void:
	_mode = Mode.STUCK
	_t = STUCK_TIME
	_stuck += 1
	_stuck_hurt = 0.0
	_open = 2.2              # (what caps a storm of blades lets more through now)
	_tree.shiver(_dir, 1.3)
	var at := _tree.global_position - _dir * HuntHall.TREE_R + Vector3.UP * 1.1
	Sfx.play("antler_hit", 1.0)
	Fx.hit_burst(at, 2.4, Color(1.0, 0.8, 0.5))
	Fx.bone_chunks(at, 6, Color(0.75, 0.55, 0.32))
	Game.shake(0.3)
	Game.hit_stop(0.05)
	DamageNumber.word(self, "STUCK!", Color(1.0, 0.85, 0.35), 1.05)


## The ghost hounds hang on to it: it stands and shakes, as good as stuck in a tree.
func bayed() -> bool:
	if dead or _mode in [Mode.ENTER, Mode.STUCK, Mode.BAY, Mode.CHARGE, Mode.SKID]:
		return false
	_cancel_attacks()
	_mode = Mode.BAY
	_t = BAY_TIME
	_open = 2.2
	Sfx.play("bellow", 0.8, 1.15)
	DamageNumber.word(self, "AT BAY!", HuntHorn.MINT, 1.05)
	print("[hunt] the hounds bring it to bay")
	return true


## It tears loose: the tree goes over, and an antler goes with it.
func _tear_loose() -> void:
	if is_instance_valid(_tree) and _tree.stands():
		_tree.fall(_dir)
		DamageNumber.word(self, "TIMBER!", Color(1.0, 0.7, 0.3), 1.0)
	_tree = null
	_stomp_wait = maxf(_stomp_wait, 1.6)   # (whoever struck it while it was caught has time to step back)
	var back := global_position - _dir * 1.2
	global_position = Room.current.resolve_move(back, Vector3.ZERO, radius) if Room.current else back
	if _antlers > 0:
		_lose_antler()
	if _antlers == 0 and _stuck == 2:
		_mode = Mode.ROAR
		_t = 0.9
		_open = 1.0
		_grow_ghost()
	else:
		_rest(0.7)


func _lose_antler() -> void:
	_antlers -= 1
	var a: MeshInstance3D = _body.ants[_antlers]
	var at := a.global_position
	Sfx.play("clack", 0.9, 0.7)
	Pickup.drop_coins(at * Vector3(1, 0, 1), 4)
	Fx.bone_chunks(at, 8, chunk_col())
	# (it lies where it broke off, and sinks)
	var left := MeshInstance3D.new()
	left.mesh = a.mesh
	left.material_override = HuntHall.sheet(FILE)
	Room.current.add_child(left)
	left.global_transform = a.global_transform
	a.visible = false
	var down := Vector3(at.x + _dir.x * 0.5, 0.12, at.z + _dir.z * 0.5)
	var tw := left.create_tween()
	tw.tween_property(left, "global_position", down, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(left, "rotation", Vector3(1.4, randf() * TAU, 0.2), 0.4)
	tw.tween_interval(5.0)
	tw.tween_property(left, "position:y", -0.8, 1.0)
	tw.tween_callback(left.queue_free)


## Both antlers are gone: foxfire ones grow in their place, and the herd hears.
func _grow_ghost() -> void:
	Sfx.play("bellow", 1.0, 1.15)
	for i in 2:
		var a: MeshInstance3D = _body.ants[i]
		a.material_override = HuntHall.ghost_mat()
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.visible = true
		a.scale = Vector3(1.25 if i == 0 else -1.25, 1.25, 1.25)
	Fx.shockwave(global_position, COLOR, 4.0, 0.5)
	Fx.magic(center() + Vector3.UP * 1.2, COLOR, 26)
	Game.shake(0.2)
	DamageNumber.word(self, "GHOST ANTLERS!", COLOR, 1.0)
	Game.mini_foe_changed(self)
	_call_wait = minf(_call_wait, 4.0)


## It rears up at whoever stands at its side.
func _stomp() -> void:
	_mode = Mode.STOMP
	_t = STOMP_TIME
	_close = 0.0
	_stomp_wait = 4.5
	var at := global_position
	track(Telegraph.circle(at, STOMP_R, STOMP_TIME, _stomped.bind(at), 0.5))


func _stomped(at: Vector3) -> void:
	if dead or _mode != Mode.STOMP:
		return
	Sfx.play("slam", 0.8, 1.0)
	Fx.dust(at, 18)
	Fx.dust_ring(at, Color(0.7, 1.0, 0.85, 0.6), STOMP_R, 22, 0.4)
	Fx.shockwave(at, COLOR, STOMP_R, 0.3)
	Game.shake(0.24)
	var hero := Game.hero
	if hero != null and is_instance_valid(hero) and hero.can_be_hit():
		var d := hero.global_position - at
		d.y = 0.0
		if d.length() < STOMP_R + hero.radius * 0.5:
			_landed += 1
			Game.hit_source = kind_name()
			hero.take_damage(15.0, d, 13.0)


## Its herd: ghosts of deer run across the wood, wall to wall, three lanes (four later) with
## room to stand between them.
func _call(hero: Hero) -> void:
	_mode = Mode.CALL
	_t = CALL_TIME
	_call_wait = CALL_EVERY
	Sfx.play("bellow", 0.9, 1.0)
	var way := 1.0 if hero.global_position.x < 0.0 else -1.0
	var n := 4 if _antlers == 0 else 3
	var first := randf_range(-0.35, 0.35) - HERD_GAP * (1 if n == 3 else randi_range(1, 2))
	for i in n:
		var z := hero.global_position.z + first + HERD_GAP * i
		if z > Room.HALF_L - 0.8 or z < Room.far_z + 0.8:
			continue
		var w := way if i % 2 == 0 else -way
		_ghost_run(Vector3(-w * Room.HALF_W, 0, z), Vector3(w, 0, 0), Room.HALF_W * 2.0, 0.95 + 0.14 * i, 2.5)


## One ghost of the herd: its lane shows, then it runs it. `back`: metres behind the lane it
## comes from.
func _ghost_run(from: Vector3, dir: Vector3, long: float, seconds: float, back: float) -> void:
	track(Telegraph.line(from, dir, long, HERD_LANE, seconds, Callable(), 0.0))
	var g := GhostDeer.new()
	Room.current.add_child(g)
	g.go(from, dir, long, seconds, back)


func _hooves(delta: float) -> void:
	_beat -= delta
	_puff -= delta
	if _beat <= 0.0:
		_beat = 0.15
		Sfx.play("hoof", 0.55, randf_range(0.92, 1.08))
	if _puff <= 0.0:
		_puff = 0.07
		Fx.dust(global_position - _dir * 0.6, 3)


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if (_mode == Mode.STUCK or _mode == Mode.BAY) and amount < Actor.KILL:
		amount *= STUCK_DAMAGE
	var had := health
	super(amount, direction, push, crit)
	if _mode == Mode.STUCK:
		_stuck_hurt += maxf(0.0, had - health)


## It bursts into bones, leaves and foxfire.
func _on_death() -> void:
	var at := global_position
	(visual as PartVisual).lift.position = Vector3.ZERO
	last_blow = Vector3.ZERO   # (nobody throws it: it bursts where it stands)
	for g in GhostDeer.all.duplicate():
		g.fade()
	if is_instance_valid(_tree) and _mode == Mode.STUCK:
		_tree.fall(_dir)
	super()
	Sfx.play("bellow", 1.0, 0.72)
	Fx.shockwave(at, COLOR, 4.5, 0.55)
	Fx.slam_wave(at, Color(0.6, 1.0, 0.75), 3.6, 0.5)
	Fx.bone_chunks(at + Vector3.UP * 1.1, 16, chunk_col())
	Fx._burst(at + Vector3.UP * 1.2, 26, Color(0.45, 1.0, 0.7, 0.95), 0.22, 6.0, 0.9, 5.0)
	HuntTree._leaves(at + Vector3.UP * 1.4, 26)
	Game.shake(0.4)


# ---------------------------------------------------------------- the body

func _liven(delta: float) -> void:
	super(delta)
	var v := visual as PartVisual
	v.rotation.x = 0.0       # (its back stays level: the legs do the running)
	v.rotation.z = 0.0
	var running := _mode == Mode.CHARGE or _mode == Mode.ENTER
	_step = move_toward(_step, 1.0 if visual._moving or running else 0.0, delta * 5.0)
	_gallop = move_toward(_gallop, 1.0 if running else 0.0, delta * 7.0)
	_ph += delta * lerpf(lerpf(1.6, 8.5, _step), 17.0, _gallop)
	var want := {"neck": 0.0, "head": 0.0, "twist": 0.0, "jaw": 0.05, "rear": 0.0, "sink": 0.0, "brace": 0.0, "paw": 0.0}
	var quick := 9.0
	match _mode:
		Mode.ROAR:
			want.merge({"neck": -0.25, "head": -0.55, "jaw": 0.55, "rear": 0.55 * clampf(_t * 2.0, 0.0, 1.0)}, true)
		Mode.CALL:
			want.merge({"neck": -0.3, "head": -0.7, "jaw": 0.6}, true)
		Mode.AIM:
			want.merge({"neck": 0.72, "head": 0.5, "sink": -0.06, "paw": 1.0}, true)
		Mode.CHARGE:
			want.merge({"neck": 0.85, "head": 0.62, "jaw": 0.2}, true)
			quick = 20.0
		Mode.SKID:
			want.merge({"neck": 0.35, "head": 0.2, "brace": 0.8, "sink": -0.08}, true)
		Mode.STUCK:
			var c := sin(_t * 15.0)
			want.merge({"neck": 0.8 + 0.06 * c, "head": 0.66, "twist": 0.16 * sin(_t * 9.0), "jaw": 0.3 + 0.2 * c, "brace": 0.75 + 0.35 * c, "sink": -0.12}, true)
			quick = 22.0
		Mode.BAY:
			var s := sin(_t * 11.0)
			want.merge({"neck": 0.15 + 0.25 * s, "head": -0.2 + 0.2 * s, "twist": 0.3 * sin(_t * 8.0), "jaw": 0.45, "brace": 0.5 + 0.3 * s, "rear": 0.10 * absf(s), "sink": -0.08}, true)
			quick = 20.0
		Mode.STOMP:
			if _t > 0.12:
				want.merge({"rear": 0.85, "neck": -0.1, "head": 0.35, "jaw": 0.4}, true)
			else:
				want.merge({"rear": -0.05, "neck": 0.5, "head": 0.3, "sink": -0.1}, true)
				quick = 28.0
	for key: String in want:
		_pose[key] = lerpf(_pose[key], want[key], minf(1.0, delta * quick))
	pose(v, _body, _pose, _ph, _step, _gallop, K)
	if _blob:
		_blob.scale = Vector3(radius * 2.5, 1.0, radius * 3.9)


## The body as it stands now (the fight's, the one waiting at the far end, the herd's ghosts).
static func pose(v: PartVisual, b: Dictionary, p: Dictionary, ph: float, step: float, gallop: float, k: float) -> void:
	var rear := float(p.rear)
	var rock := sin(ph) * 0.13 * gallop
	# (it rears about its hind hooves)
	v.lift.rotation.x = rear + rock
	var hind := 0.72 * k
	v._model.position = Vector3(0, sin(rear) * hind + float(p.sink) * k + absf(sin(ph)) * (0.05 * step + 0.10 * gallop), (1.0 - cos(rear)) * hind)
	(b.neck as Node3D).rotation = Vector3(float(p.neck) - rear * 0.35 + 0.05 * sin(ph * 2.0) * step - rock * 0.6, float(p.twist), 0)
	(b.head as Node3D).rotation = Vector3(float(p.head) + 0.03 * sin(ph * 0.7), float(p.twist) * 0.6, float(p.twist))
	(b.jaw as Node3D).rotation.x = maxf(0.0, float(p.jaw))
	var brace := float(p.brace)
	var paw := float(p.paw)
	for i in 4:
		var front := i < 2
		# a trot: the legs across from each other together; a gallop: the front pair, then the back
		var off := lerpf(0.0 if i == 0 or i == 3 else PI, (0.0 if i == 0 else 0.5) + (0.0 if front else PI + 0.5 * (i - 2)), gallop)
		var q := ph + off
		var a := (0.42 + 0.4 * gallop) * step
		var fold := maxf(0.0, cos(q)) * step
		var leg: Node3D = b.legs[i]
		var shin: Node3D = b.shins[i]
		if front:
			leg.rotation.x = -a * sin(q) - 0.45 * brace - 1.15 * maxf(0.0, rear) * (1.0 if i == 0 else 0.7)
			shin.rotation.x = (0.85 + 0.5 * gallop) * fold + 1.7 * maxf(0.0, rear)
			if i == 0 and paw > 0.01:
				var s := sin(ph * 5.0)
				leg.rotation.x += paw * (-0.35 + 0.3 * s)
				shin.rotation.x += paw * (0.6 + 0.4 * s)
		else:
			leg.rotation.x = -a * sin(q) + 0.35 * brace - rear * 0.9
			shin.rotation.x = -(0.6 + 0.4 * gallop) * fold - 0.1 * brace


# ---------------------------------------------------------------- before the gate opens

## It stands at the far end among its stones and looks up now and then (nothing can touch it).
static func wait_at(room: Room, at: Vector3) -> void:
	var s := Waiting.new()
	s.name = "HallSeat"
	room.add_child(s)
	s.position = at


class Waiting extends Node3D:
	var _v: PartVisual
	var _b := {}
	var _ph := randf() * 6.0

	func _ready() -> void:
		_v = PartVisual.new()
		_v.foe = true
		add_child(_v)
		_v.scale = Vector3.ONE * Enemy.FOE_GROW
		_b = BoneStag.build(_v)
		rotation.y = PI   # (it faces the hall)

	func _process(delta: float) -> void:
		_ph += delta
		var up := smoothstep(-0.2, 0.5, sin(_ph * 0.7))   # (it grazes, then looks up)
		BoneStag.pose(_v, _b, {"neck": lerpf(1.05, -0.05, up), "head": lerpf(0.25, 0.0, up), "twist": 0.18 * sin(_ph * 0.45) * up,
			"jaw": 0.04 + 0.12 * absf(sin(_ph * 4.0)) * (1.0 - up), "rear": 0.0, "sink": 0.0, "brace": 0.0, "paw": 0.0}, _ph * 1.4, 0.0, 0.0, BoneStag.K)
