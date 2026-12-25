class_name BoneDragon
extends Enemy
## Ninelink, the bone dragon: Lantern Night's own boss (events.gd, January 2027), at the end of
## the Lantern Night run and alone in the Dragon Hunt. A long festival dragon of old bone and
## red lacquer that never stands still: a horned skull with nine great links flying after it
## along its trail, two pairs of claws and a fin of a tail. You break it link by link: every
## link is a target with its own share of the dragon's health (dragon_link.gd), a broken one
## bursts like a firecracker and the body closes up, and the shorter it is the faster it flies.
## Blows on the head wear the last link down, so the skull itself only falls once it is alone.
## Every attack has a warning:
## - Fire Breath: a wedge fills in front of it, then it burns.
## - Firecrackers: a circle under every link, head to tail, that goes off in a row.
## - Coil: it flies a ring round you and the middle erupts. Leave through the gap, or dash
##   through the body. Every link you broke makes the gap wider.
## - Dive: it charges down a strip, over the roof's edge and out of sight, and comes back
##   across the roof from another side.
## - Fireballs: a fan of five.
## Below half health, NEW YEAR'S FIREWORKS: rockets rain on marked circles in a pattern.
## The Dragon Hunt's tiers teach it more: from tier III the Flaming Pearl it chases (a slow
## ball of fire that follows you and bursts into a ring), from tier IV one more dive, and in
## NEW YEAR the fireworks go on all fight long.

const DISPLAY_NAME := "Ninelink"
const LINKS := 9
## How much of its health is in the links; the rest is the head's own, once it is alone.
const LINKS_SHARE := 0.74
const HEAD_K := 1.3
const LINK_K := 1.16
const FIRE := Color(1.0, 0.5, 0.16)
const GOLD := Color(1.0, 0.8, 0.35)
const JADE := Color(0.35, 0.95, 0.7)
const ROCKETS := [Color(1.0, 0.32, 0.2), Color(1.0, 0.8, 0.3), Color(0.35, 0.95, 0.7), Color(0.6, 0.6, 1.0), Color(1.0, 0.5, 0.8)]

const BREATH_R := 5.4
const BREATH_HALF := 0.46
const DIVE_W := 1.9
const DIVE_PACE := 15.0
const EDGE := 1.0          # it keeps this far off the walls

enum Fly { ROAM, HOLD, RING, LINE, AWAY }

static var _pieces := {}

var links: Array[DragonLink] = []
var _grown := false
var _armed := -1.0         # the full health its links were last given their shares of
var _enraged := false
var _started := false
var _busy := false
var _lone := false
var _fly := Fly.ROAM
var _yaw := 0.0
var _pace := 0.0
var _h := 1.1              # the head's height
var _pitch := 0.0
var _aim := Vector3.FORWARD
var _line := Vector3.FORWARD
var _ring_at := Vector3.ZERO
var _ring_r := 2.0
var _ring_pace := 8.0
var _ring_way := 1.0
var _ring_turned := 0.0
var _weave := 0.0
var _way := 1.0
var _t := 0.0
var _storm_t := 6.0
var _trail := PackedVector3Array()
var _run := PackedFloat32Array()   # how far along the flight each trail point is
var _jaw: MeshInstance3D
var _jaw_open := 0.0
var _jaw_left := 0.0
var _hit_t := -1.0
var _hit_who: Actor
var _enter_t := -1.0       # the entrance's clock (real time), -1 when it is over
var _enter_len := 0.6
var _enter_to := Vector3.ZERO
var _eyes: OmniLight3D


static func part(name: String) -> ArrayMesh:
	if _pieces.is_empty():
		var root: Node = (load(LanternDress.DIR % "dragon.glb") as PackedScene).instantiate()
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_pieces[str(m.name)] = m.mesh
		root.free()
	return _pieces.get(name)


static func forget() -> void:
	_pieces.clear()


## Is `p` over the roof (not out past its edge)?
static func inside(p: Vector3) -> bool:
	return absf(p.x) < Room.HALF_W + 0.1 and absf(p.z) < Room.HALF_L + 0.1


## The hunt's tier (the Lantern Night run's dragon fights like tier II).
func _tier() -> int:
	return Game.event_tier if Game.event == "hunt" else 2


func _setup() -> void:
	is_boss = true
	roar_sound = "roar_dragon"
	die_sound = "shatter"
	init_health(980.0)
	drop_chance = 0.0
	move_speed = 2.9
	stride_speed = 0.0   # (it flies on its own: the shared boss stride stays off)
	contact_damage = 14.0
	radius = 0.8
	center_height = 1.2
	knockback_scale = 0.0
	body_extra = 0.25
	var skin := LanternDress.sheet(false, "dragon")
	visual = PartVisual.new()
	visual.outline_me = true
	visual.soft_flash = true
	visual.foe = true
	add_child(visual)
	var made := (visual as PartVisual).wear([[part("Head"), skin, Vector3.ZERO, HEAD_K],
		[part("Jaw"), skin, Vector3(0, 0.14, -0.06) * HEAD_K, HEAD_K]])
	_jaw = made[1]
	_add_blob()
	_eyes = OmniLight3D.new()
	_eyes.light_color = Color(1.0, 0.6, 0.25)
	_eyes.omni_range = 4.0
	_eyes.light_energy = 1.1
	_eyes.shadow_enabled = false
	_eyes.position = Vector3(0, 1.6, -1.2)
	add_child(_eyes)
	_yaw = rotation.y


func display_name() -> String:
	return DISPLAY_NAME


func chunk_col() -> Color:
	return Color(0.96, 0.88, 0.7)


func links_left() -> int:
	return links.size()


## Up and fighting (its links hurt to touch only then).
func awake() -> bool:
	return _started and not dead and Game.state == Game.State.PLAYING


func can_be_hit() -> bool:
	return super.can_be_hit() and inside(global_position)


func fit_body() -> void:
	pass   # (its reach is the skull's own; the body behind it is not one shape)


## Where the camera should frame it: on the roof, also while it is out over the city.
func cam_spot() -> Vector3:
	var p := global_position
	return Vector3(clampf(p.x, -Room.HALF_W + 1.0, Room.HALF_W - 1.0), 0.0, clampf(p.z, -Room.HALF_L + 2.0, Room.HALF_L - 2.0))


func head_top() -> float:
	return clampf(_h + 1.3 * HEAD_K, 2.4, 3.6)


# ---------------------------------------------------------------- the body

func _grow() -> void:
	_grown = true
	_yaw = rotation.y
	if _trail.is_empty():
		_lay_trail(global_position, _fwd(), 0.9)
	for i in LINKS:
		var l: DragonLink = (Game.spawn_enemy("N", global_position) if Room.current != null and Game.boss == self else Enemy.create("N", get_parent(), global_position)) as DragonLink
		l.dress(self, i, LINK_K * lerpf(1.0, 0.66, float(i) / (LINKS - 1)))
		l.back = _place_back(i)
		links.append(l)
	links[-1].wear_tail()
	_arm()
	_body(0.0)


## Gives each link its share of the dragon's full health (which the hunt's tier, twins and
## the like change after it is made).
func _arm() -> void:
	_armed = max_health
	for l in links:
		l.init_health(max_health * LINKS_SHARE / LINKS)


## How far behind the head the link in place `i` hangs.
func _place_back(i: int) -> float:
	var s := 1.12
	for j in i:
		s += 0.93 * LINK_K * lerpf(1.0, 0.7, float(j) / (LINKS - 1))
	return s


## Lays the trail straight out behind `at`, as if it had flown in along `dir`.
func _lay_trail(at: Vector3, dir: Vector3, y: float) -> void:
	_trail.clear()
	_run.clear()
	for i in 17:
		_trail.append(Vector3(at.x, y, at.z) - dir * (16.0 - i))
		_run.append(float(i))


func _mark_trail() -> void:
	var p := Vector3(global_position.x, _h, global_position.z)
	var n := _trail.size()
	if n == 0:
		_trail.append(p)
		_run.append(0.0)
		return
	var d := p.distance_to(_trail[n - 1])
	if d < 0.1:
		return
	_trail.append(p)
	_run.append(_run[n - 1] + d)
	if n > 420:
		_trail = _trail.slice(200)
		_run = _run.slice(200)


## Puts every link on the head's trail, waving a little from side to side and up and down.
func _body(delta: float) -> void:
	if _trail.size() < 2:
		return
	var head := Vector3(global_position.x, _h, global_position.z)
	var last := _trail.size() - 1
	var end := _run[last] + head.distance_to(_trail[last])
	var at := last
	var ahead := head
	var small := Game.graphics_level < 2
	for i in links.size():
		var l := links[i]
		if not is_instance_valid(l) or l.dead:
			continue
		l.back = move_toward(l.back, _place_back(i), 3.4 * delta)
		var s := end - l.back
		while at > 0 and _run[at] > s:
			at -= 1
		var a := _trail[at]
		var b := _trail[at + 1] if at < last else head
		var ra := _run[at]
		var rb := _run[at + 1] if at < last else end
		var p := a.lerp(b, clampf((s - ra) / maxf(rb - ra, 0.001), 0.0, 1.0))
		var way := ahead - p
		var flat := Vector3(way.x, 0.0, way.z)
		var side := Vector3(-flat.z, 0.0, flat.x).normalized() if flat.length_squared() > 0.0001 else Vector3.RIGHT
		var wave := sin(_t * 2.6 - i * 0.8)
		var calm := 0.35 if _fly == Fly.LINE else 1.0
		var q := p + side * wave * 0.13 * calm
		l.global_position = Vector3(q.x, 0.0, q.z)
		l.h = p.y + sin(_t * 3.1 - i * 0.7) * 0.12 * calm
		l.center_height = clampf(l.h, 0.6, 2.2)
		if flat.length_squared() > 0.0004:
			l.rotation.y = lerp_angle(l.rotation.y, atan2(-way.x, -way.z), 1.0 if delta <= 0.0 else 1.0 - exp(-14.0 * delta))
		var lift := (l.visual as PartVisual).lift
		lift.position.y = l.h
		lift.rotation.x = atan2(way.y, maxf(flat.length(), 0.01)) * 0.8
		lift.rotation.z = wave * 0.16 * calm
		var seen := l.h > -3.5 and not _entrance_held or l.h > 0.2
		l.visual.visible = seen
		if l._blob and small:
			l._blob.visible = seen and inside(l.global_position)
		ahead = p


func _fwd() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


static func _yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


# ---------------------------------------------------------------- how it flies

func _process(delta: float) -> void:
	super._process(delta)
	if dead or not is_inside_tree():
		return
	delta = minf(delta, MAX_STEP)
	_t += delta
	if not _grown:
		_grow()
	if absf(max_health - _armed) > 0.5 and health >= max_health - 0.1:
		_arm()
	if _enter_t >= 0.0:
		_enter(delta)
	_mark_trail()
	_body(delta)
	_pose(delta)


func _pose(delta: float) -> void:
	_jaw_left -= delta
	var want := 0.62 if _jaw_left > 0.0 else 0.1 + 0.07 * sin(_t * 2.3)
	_jaw_open = move_toward(_jaw_open, want, delta * 4.5)
	if _jaw:
		_jaw.rotation.x = _jaw_open
	var lift := (visual as PartVisual).lift
	lift.position.y = _h
	lift.rotation.x = lerpf(lift.rotation.x, _pitch, 1.0 - exp(-9.0 * delta))
	lift.rotation.z = sin(_t * 1.9) * 0.07
	center_height = clampf(_h + 0.35, 0.8, 2.6)
	_eyes.position.y = _h + 0.5
	rotation.y = _yaw


func gape(seconds: float) -> void:
	_jaw_left = maxf(_jaw_left, seconds)


## Never still: with nothing to think about (a flinch, a roar, the fight over) it glides on.
func stand(delta: float) -> void:
	if _entrance_held:
		return
	if Game.state == Game.State.PLAYING and _roar_left > 0.0:
		_steer(delta, 0.0)
		return
	_steer(delta, 0.45)


func _steer(delta: float, slow := 1.0) -> void:
	var pos := global_position
	var want := _yaw
	var pace := 0.0
	var turn := 2.5
	var push := 13.0
	var h := 1.05 + 0.18 * sin(_t * 1.6)
	match _fly:
		Fly.ROAM:
			want = _yaw_of(_roam(delta))
			pace = move_speed * (1.0 + 0.75 * (1.0 - links.size() / float(LINKS))) * Game.surge_mult()
			if _slow_left > 0.0:
				pace *= 0.6
			turn = 2.3 + pace * 0.22
		Fly.HOLD:
			want = _yaw_of(_aim)
			turn = 4.2
			h = 1.45
		Fly.RING:
			var out := pos - _ring_at
			out.y = 0.0
			var r := maxf(out.length(), 0.05)
			var n := out / r
			var tang := Vector3(-n.z, 0.0, n.x) * _ring_way
			want = _yaw_of((tang + n * clampf((_ring_r - r) * 1.3, -1.6, 1.6)).normalized())
			pace = _ring_pace
			turn = 9.0
			push = 30.0
			h = 0.95
		Fly.LINE:
			want = _yaw_of(_line)
			pace = DIVE_PACE
			turn = 30.0
			push = 60.0
			h = _line_h(pos)
		Fly.AWAY:
			return
	_yaw = rotate_toward(_yaw, want, turn * delta * maxf(slow, 0.3))
	_pace = move_toward(_pace, pace * slow, push * delta)
	var d := _fwd()
	var next := pos + d * _pace * delta
	if _fly == Fly.LINE:
		_h = h
	else:
		if _fly == Fly.RING and _over(next):
			h = 2.9
		_h = move_toward(_h, h, 3.2 * delta)
		var lx := Room.HALF_W - EDGE
		var lz := Room.HALF_L - EDGE - 0.4
		var c := Vector3(clampf(next.x, -lx, lx), 0.0, clampf(next.z, -lz, lz))
		next = c if inside(pos) else next.lerp(c, minf(1.0, 4.0 * delta))
		if _fly == Fly.ROAM and Room.current:
			next = Room.current.resolve_move(next, Vector3.ZERO, 0.95)
	_pitch = clampf((_h - lerpf(_h, h, 0.5)) * -0.5, -0.4, 0.4) if _fly != Fly.LINE else clampf(atan2(_line_h(pos + d * 0.6) - _line_h(pos), 0.6), -1.1, 1.1)
	if _fly == Fly.HOLD:
		_pitch = 0.16
	global_position = Vector3(next.x, 0.0, next.z)
	_own_move_f = Engine.get_process_frames()
	rotation.y = _yaw


## A pillar or cover right under `p`?
func _over(p: Vector3) -> bool:
	if Room.current == null:
		return false
	for o in Room.current.obstacles:
		if o.has("pit"):
			continue
		var q: Vector3 = o.pos
		if Vector2(q.x - p.x, q.z - p.z).length() < float(o.r) + 0.9:
			return true
	return false


## The dive's height: low over the roof, up over the wall, then down past the eaves.
func _line_h(p: Vector3) -> float:
	var o := maxf(absf(p.x) - Room.HALF_W, absf(p.z) - Room.HALF_L)
	if o < -2.0:
		return 2.7 if _over(p) else 0.9
	if o < 0.0:
		return lerpf(0.9, 3.7, smoothstep(-2.0, -0.3, o))
	if o < 1.4:
		return 3.7
	return 3.7 - pow(o - 1.4, 1.35) * 1.5


## Where it wants to fly: round the hero at three or four metres, weaving, off the walls.
func _roam(delta: float) -> Vector3:
	var hero := Game.hero
	var pos := global_position
	if hero == null:
		return _fwd()
	_weave += delta
	if _weave > 5.0:
		_weave = 0.0
		if randf() < 0.5:
			_way = -_way
	var to := hero.global_position - pos
	to.y = 0.0
	var d := maxf(to.length(), 0.05)
	var n := to / d
	var side := Vector3(-n.z, 0.0, n.x) * _way
	var dir := side + n * clampf((d - 3.6) * 0.45, -1.2, 1.2) + side.cross(Vector3.UP) * sin(_t * 1.5) * 0.45
	# (off the walls before it reaches them, so it turns in time)
	var lx := Room.HALF_W - EDGE - 1.2
	var lz := Room.HALF_L - EDGE - 1.8
	if absf(pos.x) > lx:
		dir.x -= signf(pos.x) * (absf(pos.x) - lx) * 1.8
	if absf(pos.z) > lz:
		dir.z -= signf(pos.z) * (absf(pos.z) - lz) * 1.8
	if absf(pos.x) > lx + 0.9 and dir.x * pos.x > 0.0 or absf(pos.z) > lz + 1.0 and dir.z * pos.z > 0.0:
		_way = -_way
	dir = dir.normalized() if dir.length() > 0.05 else _fwd()
	return Room.current.steer(pos, dir, 1.15) if Room.current else dir


# (it flies: none of the walkers' watchdogs, and nothing shoves it)
func _stuck_watch(_hero: Hero, _delta: float) -> void:
	pass


func _hide_watch(_hero: Hero, _delta: float) -> void:
	pass


func _check_reach(_delta: float) -> void:
	pass


func _separate() -> void:
	pass


func _touch(hero: Hero, delta: float) -> void:
	if _h < 2.4 and inside(global_position):
		super._touch(hero, delta)
	else:
		_contact_cooldown -= delta


# ---------------------------------------------------------------- its health, link by link

## How much of a blow on `who` counts. One swing, blast or piercing shot that strikes several
## links together counts in full on the first and a quarter on the others.
func share(who: Actor) -> float:
	var k := ROAR_DAMAGE if _roar_left > 0.0 and who != self else 1.0
	if _t - _hit_t < 0.07 and who != _hit_who:
		return k * 0.25
	_hit_t = _t
	_hit_who = who
	return k


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if not can_be_hit():
		return
	if amount < Actor.KILL:
		amount *= share(self)
	var before := health
	super.take_damage(amount, direction, push, crit)
	var took := before - health
	while took > 0.05 and not links.is_empty() and not dead:
		var got := links[-1].drain(took)
		if got <= 0.0:
			break
		took -= got


func takes_armor() -> bool:
	return false


## A link took `amount`: so did the dragon.
func link_hurt(amount: float) -> void:
	if dead or amount <= 0.0:
		return
	health = maxf(1.0, health - amount)
	_on_damaged()


var _telling := false

func link_broke(l: DragonLink) -> void:
	var was_last := not links.is_empty() and links[-1] == l
	links.erase(l)
	if dead:
		return
	print("[dragon] link broken, %d left, %.0f%% health, %.1f s" % [links.size(), 100.0 * health / max_health, _t])
	gape(0.5)
	Game.shake(0.32)
	Game.hit_stop(0.09)
	Game.buzz(35)
	if links.is_empty():
		_lone = true
		move_speed *= 1.15
		Sfx.play(roar_sound, 1.0, 1.15)
		Fx.magic(center(), FIRE, 30)
		Game.hud.callout("ONLY THE HEAD IS LEFT!", FIRE, true)
		return
	for i in links.size():
		links[i].place = i
	if was_last:
		links[-1].wear_tail()
	if not _telling:   # (one blow can break several: one banner, with the count after the last)
		_telling = true
		get_tree().create_timer(0.12).timeout.connect(func() -> void:
			_telling = false
			if not dead and not links.is_empty():
				Game.hud.callout("LINK BROKEN!  %d LEFT" % links.size(), GOLD, true))
	Sfx.play(roar_sound, 0.45, 1.3)


# ---------------------------------------------------------------- the entrance

## It comes over the far wall out of the night, not up out of the floor.
func hold_under() -> void:
	_entrance_held = true
	_spawn_timer = 1.0
	_enter_to = global_position
	if not _grown:
		_grow()
	visual.visible = false
	for l in links:
		l.visual.visible = false
	_h = -6.0


func burst_up(rise: float, delay := 0.0) -> void:
	_enter_len = maxf(rise, 0.1) * 1.25
	_enter_t = -delay
	if _enter_t >= 0.0:
		_enter_t = 0.0
	else:
		get_tree().create_timer(delay, true, false, true).timeout.connect(func(): _enter_t = maxf(_enter_t, 0.0))
		_enter_t = -1.0
	global_position = _enter_spot(0.0)
	_h = _enter_h(0.0)
	_lay_trail(global_position, Vector3.BACK, -9.0)
	visual.visible = true
	Sfx.play("whoosh", 0.9, 0.7)


func _enter_spot(k: float) -> Vector3:
	var from := Vector3(_enter_to.x - 2.6, 0.0, -Room.HALF_L - 5.0)
	var p := from.lerp(_enter_to, k)
	p.x += sin(k * PI) * 2.8
	return p


func _enter_h(k: float) -> float:
	var over := inverse_lerp(-Room.HALF_L - 5.0, _enter_to.z, -Room.HALF_L)   # (where the wall is)
	if k < over:
		return lerpf(-7.0, 4.0, smoothstep(0.0, over, k))
	return lerpf(4.0, 1.35, smoothstep(over, 1.0, k))


func _enter(_delta: float) -> void:
	var real := minf(_delta / maxf(Engine.time_scale, 0.01), 0.05)
	_enter_t += real
	var k := clampf(_enter_t / _enter_len, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 1.7)
	var was := global_position
	var p := _enter_spot(k)
	global_position = p
	var h0 := _h
	_h = _enter_h(k)
	var d := p - was
	if d.length() > 0.01:
		_yaw = _yaw_of(d)
		_pitch = clampf(atan2(_h - h0, d.length()), -1.1, 1.1)
	else:
		_pitch = 0.12
		var hero := Game.hero
		if hero != null:
			_yaw = rotate_toward(_yaw, _yaw_of(hero.global_position - global_position), 2.0 * real)
	if k >= 1.0:
		_h = 1.35 + sin(_t * 1.8) * 0.12
		if _jaw_left <= 0.0 and _enter_t < _enter_len + 0.4:
			gape(1.3)


func release_up() -> void:
	super.release_up()
	_enter_t = -1.0
	visual.visible = true


# ---------------------------------------------------------------- the fight

func _think(_hero: Hero, delta: float) -> void:
	if not _started:
		_started = true
		_brain()
	if _tier() >= 5 and _alive():
		_storm_t += delta
		if _storm_t >= 9.0:
			_storm_t = 0.0
			_volley(4, 1.25)
	if not _enraged and health < max_health * (0.6 if _tier() >= 5 else 0.5):
		_enraged = true
		_fly = Fly.ROAM if _fly == Fly.HOLD else _fly
		phase_two(FIRE, "fireworks", "New Year's Fireworks")
	_steer(delta)


func _own_phase_two(_col: Color) -> bool:
	return true   # (its own change is the fire along its back, _embers, and the pace)


func _phase_burst(col: Color, move_name: String) -> void:
	super._phase_burst(col, move_name)
	if dead:
		return
	gape(1.0)
	_embers(self, 1.0)
	for l in links:
		_embers(l, 0.6)


## Fire burning along its back from the second phase on.
func _embers(on: Node3D, size: float) -> void:
	var f := Fx.flame(on, Vector2(1.0, 1.5) * size, Vector3(0, 1.0, 0), false, false)
	f.position = Vector3(0, 0.75, 0.2)
	var v := (on as Actor).visual as PartVisual
	f.reparent(v.lift, false)
	f.position = Vector3(0, 0.95 * size, 0.35)


func _wait(seconds: float) -> void:
	await GameClock.wait(self, seconds)


func _alive() -> bool:
	return is_instance_valid(self) and not dead and Game.state == Game.State.PLAYING


func _brain() -> void:
	await _wait(1.0)
	while _alive():
		await roar_done()
		if not _alive():
			break
		_busy = true
		var moves := ["breath", "crackers", "dive", "coil", "balls"]
		if _lone:
			moves = ["breath", "dive", "balls", "fireworks"]   # (no body left to coil or to hang crackers on)
		elif links.size() < 3:
			moves.erase("coil")
		if _enraged and not _lone:
			moves.append("fireworks")
		if _tier() >= 3:
			moves.append("pearl")
		match next_move(moves):
			"breath": await _breath()
			"crackers": await _crackers()
			"dive": await _dive()
			"coil": await _coil()
			"balls": await _balls()
			"fireworks": await _fireworks()
			"pearl": await _pearl()
		_busy = false
		if _alive():
			_fly = Fly.ROAM
			contact_damage = 14.0
		await _wait(0.6 if _lone else (0.85 if _enraged else 1.35))


func _to_hero() -> Vector3:
	var hero := Game.hero
	if hero == null:
		return _fwd()
	var to := hero.global_position - global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.01 else _fwd()


## It stops, rears up and turns its face to you.
func _rear(seconds: float) -> void:
	_fly = Fly.HOLD
	var t := 0.0
	while t < seconds and _alive():
		_aim = _to_hero()
		await frame()
		t += GameClock.step(get_process_delta_time())


## Fire Breath: a wedge from its jaws fills, then burns.
func _breath() -> void:
	for k in (2 if _enraged else 1):
		await _rear(0.45 if k == 0 else 0.3)
		if not _alive():
			return
		var d := _to_hero()
		_aim = d
		_yaw = _yaw_of(d)
		var from := global_position
		var warn := (1.0 if k == 0 else 0.8) - (0.15 if _lone else 0.0)
		track(Telegraph.arc(from, d, BREATH_R, BREATH_HALF, warn, Callable(), 1.0 if k % 2 == 0 else -1.0))
		gape(warn + 1.1)
		await _wait(warn)
		if not _alive():
			return
		Sfx.play("ignite", 1.0, 0.7)
		Sfx.play(roar_sound, 0.5, 1.1)
		Game.shake(0.25)
		_flames(d)
		var t := 0.0
		var hit := false
		while t < 0.7 and _alive():
			var hero := Game.hero
			if not hit and hero != null and hero.can_be_hit():
				var to := hero.global_position - from
				to.y = 0.0
				var r := to.length()
				if r < BREATH_R + hero.radius * 0.5 and (r < 1.0 or absf(d.signed_angle_to(to, Vector3.UP)) < BREATH_HALF + 0.35 / r):
					hit = true
					Game.hit_source = DISPLAY_NAME
					hero.take_damage(19.0, to, 7.0)
			await frame()
			t += GameClock.step(get_process_delta_time())
		await _wait(0.25)


static var _flame_mesh: QuadMesh
static var _fan_mat: ShaderMaterial

## The breath itself: a fan of fire over the wedge and a jet of flame licking up out of it.
func _flames(d: Vector3) -> void:
	var root: Node3D = Room.current if Room.current else self
	if _fan_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float k = 0.0;
void fragment() {
	float far = UV.x;
	float side = abs(UV.y * 2.0 - 1.0);
	float n = texture(noise, vec2(UV.y * 1.3, far * 0.8 - TIME * 1.6)).r * 0.6 + texture(noise, vec2(UV.y * 3.1 + 0.4, far * 1.9 - TIME * 2.7)).r * 0.4;
	float reach = min(1.0, k * 4.0) * 1.3;   // (it shoots out to its full reach in a quarter of its life, burns, then dies from the jaws out)
	float front = smoothstep(reach, reach - 0.3, far) * smoothstep(k * 4.6 - 3.7, k * 4.6 - 3.3, far + 0.02);
	float a = front * smoothstep(1.0, 0.55, side + (n - 0.5) * 0.7) * smoothstep(0.25, 0.62, n + 0.32 - far * 0.18);
	vec3 c = mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.78, 0.3), smoothstep(0.35, 0.95, a * (1.25 - far * 0.6)));
	ALBEDO = c * 1.25;
	ALPHA = clamp(a, 0.0, 1.0) * 0.92;
}
"""
		_fan_mat = ShaderMaterial.new()
		_fan_mat.shader = sh
		_fan_mat.set_shader_parameter("noise", U.noise_tex(0.02, 11))
	for layer in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y0 := _h + 0.25 - layer * 0.25
		var y1 := 0.75 - layer * 0.6
		var half := BREATH_HALF * (0.9 + 0.12 * layer)
		for i in 10:
			var a0 := lerpf(-half, half, i / 10.0)
			var a1 := lerpf(-half, half, (i + 1) / 10.0)
			var p0 := Vector3(sin(a0) * 1.0, y0, -cos(a0) * 1.0)
			var p1 := Vector3(sin(a1) * 1.0, y0, -cos(a1) * 1.0)
			var q0 := Vector3(sin(a0) * BREATH_R, y1, -cos(a0) * BREATH_R)
			var q1 := Vector3(sin(a1) * BREATH_R, y1, -cos(a1) * BREATH_R)
			for v: Array in [[p0, 0.0, i], [q0, 1.0, i], [q1, 1.0, i + 1], [p0, 0.0, i], [q1, 1.0, i + 1], [p1, 0.0, i + 1]]:
				st.set_uv(Vector2(v[1], v[2] / 10.0))
				st.add_vertex(v[0])
		var fan := MeshInstance3D.new()
		fan.mesh = st.commit()
		var m := _fan_mat.duplicate() as ShaderMaterial
		fan.material_override = m
		fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fan)
		fan.global_position = global_position
		fan.rotation.y = _yaw_of(d)
		var tw := fan.create_tween()
		tw.tween_method(func(k: float): m.set_shader_parameter("k", k), 0.0, 1.1, 1.0)
		tw.tween_callback(fan.queue_free)
	var p := CPUParticles3D.new()
	p.amount = 40 if Game.graphics_level >= 2 else 20
	p.lifetime = 0.6
	p.one_shot = true
	p.explosiveness = 0.0
	p.direction = Vector3(0, -0.08, -1)
	p.spread = 21.0
	p.flatness = 0.5
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, 2.6, 0)
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(0.6, 1.0))
	grow.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = grow
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.45, 0.8))
	g.set_color(1, Color(0.8, 0.12, 0.02, 0.0))
	g.add_point(0.45, Color(1.0, 0.45, 0.1, 0.7))
	p.color_ramp = g
	if _flame_mesh == null:
		_flame_mesh = QuadMesh.new()
		_flame_mesh.size = Vector2(1.2, 1.2)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.vertex_color_use_as_albedo = true
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		fm.billboard_keep_scale = true
		fm.albedo_texture = U.soft_circle()
		_flame_mesh.material = fm
	p.mesh = _flame_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	p.global_position = global_position + d * 0.9 + Vector3.UP * (_h + 0.2)
	p.rotation.y = _yaw_of(d)
	p.emitting = true
	get_tree().create_timer(1.6, false).timeout.connect(p.queue_free)


## Firecrackers: a circle under every link, head to tail, going off one after another.
func _crackers() -> void:
	_fly = Fly.ROAM
	gape(0.8)
	Sfx.play(roar_sound, 0.5, 1.2)
	var rounds := 2 if _enraged else 1
	for k in rounds:
		var spots: Array[Vector3] = []
		for l in links:
			if inside(l.global_position):
				spots.append(l.global_position)
		var n := 0
		for at in spots:
			if not _alive():
				return
			var c: Color = ROCKETS[n % 2]
			track(Telegraph.circle(at, 1.2, 0.95, func(): _bang(at, 1.2, 13.0, c), 0.5 if n % 3 == 0 else 0.0))
			n += 1
			await _wait(0.075)
		await _wait(1.15 if k == rounds - 1 else 0.7)


## A firework going off on the floor.
func _bang(at: Vector3, r: float, dmg: float, col: Color) -> void:
	var up := at + Vector3.UP * 0.5
	Fx._burst(up, 12, Color(col, 0.95), 0.24, 6.5, 0.6, 5.0)
	Fx._burst(up, 7, Color(1.0, 0.92, 0.65, 0.95), 0.16, 8.0, 0.5, 6.0)
	Fx.hit_burst(up, r * 1.7, col)
	Fx.shockwave(at, col, r * 1.15, 0.3)
	Sfx.play("boom", 0.5, 1.2 + randf() * 0.35)
	Game.shake(0.1)
	var hero := Game.hero
	if hero == null or not hero.can_be_hit():
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = DISPLAY_NAME
		hero.take_damage(dmg, d, 7.0)


## Coil: it flies a ring round you, then the middle erupts.
func _coil() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var body := _place_back(links.size() - 1) + 1.0
	_ring_r = clampf(body / (TAU * 0.68), 1.75, 2.35)
	var lx := Room.HALF_W - _ring_r - 0.9
	var lz := Room.HALF_L - _ring_r - 1.5
	var p := hero.global_position
	_ring_at = Vector3(clampf(p.x, -lx, lx), 0.0, clampf(p.z, -lz, lz))
	var out := global_position - _ring_at
	out.y = 0.0
	_ring_way = 1.0 if Vector3(-out.z, 0.0, out.x).dot(_fwd()) >= 0.0 else -1.0
	_ring_pace = 9.5
	_fly = Fly.RING
	Sfx.play("whoosh", 0.8, 0.8)
	Sfx.play(roar_sound, 0.45, 0.95)
	var ring := U.floor_quad(Room.current if Room.current else self, Vector2(_ring_r * 2.0 + 1.0, _ring_r * 2.0 + 1.0), U.unlit(Color(1.0, 0.62, 0.25, 0.4), U.ring()).duplicate(), _ring_at + Vector3.UP * 0.05)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (until the body has closed round: three quarters of a turn on the ring)
	var turned := 0.0
	var a0 := atan2(out.x, out.z)
	var t := 0.0
	while _alive() and turned < TAU * 0.72 and t < 2.6:
		await frame()
		t += GameClock.step(get_process_delta_time())
		var o := global_position - _ring_at
		var a1 := atan2(o.x, o.z)
		if absf(o.length() - _ring_r) < 0.8:
			turned += absf(angle_difference(a0, a1))
		a0 = a1
	if not _alive():
		if is_instance_valid(ring):
			ring.queue_free()
		return
	_ring_pace = 5.0
	var c := _ring_at
	var r := _ring_r - 0.3
	track(Telegraph.circle(c, r, 1.2, func(): _erupt(c, r)))
	await _wait(1.3)
	if is_instance_valid(ring):
		ring.queue_free()
	_fly = Fly.ROAM
	await _wait(0.4)


func _erupt(at: Vector3, r: float) -> void:
	_bang(at, r, 20.0, FIRE)
	Fx.floor_crater(at, FIRE, r * 0.9)
	Fx.magic(at + Vector3.UP * 0.6, GOLD, 26)
	Game.shake(0.4)
	for i in 5:
		var f := Fx.flame(Room.current if Room.current else self, Vector2(1.1, 2.6), at + Vector3(cos(i * TAU / 5.0), 0, sin(i * TAU / 5.0)) * r * 0.5 + Vector3.UP * 1.1)
		var tw := f.create_tween()
		tw.tween_property(f, "scale", Vector3(0.05, 0.05, 0.05), 0.55).set_delay(0.12)
		tw.tween_callback(f.queue_free)


## How far it is from `from` along `d` to the roof's edge.
func _to_edge(from: Vector3, d: Vector3) -> float:
	var best := 40.0
	if absf(d.x) > 0.001:
		best = minf(best, ((Room.HALF_W if d.x > 0.0 else -Room.HALF_W) - from.x) / d.x)
	if absf(d.z) > 0.001:
		best = minf(best, ((Room.HALF_L if d.z > 0.0 else -Room.HALF_L) - from.z) / d.z)
	return maxf(best, 0.0)


## Dive: down a strip through you and out over the roof's edge, then back in from elsewhere.
func _dive() -> void:
	await _rear(0.4)
	if not _alive():
		return
	var d := _to_hero()
	_aim = d
	var from := global_position
	var warn := 0.95 if not _lone else 0.8
	track(Telegraph.line(from + d * 0.8, d, maxf(_to_edge(from, d) - 0.9, 1.0), DIVE_W, warn, Callable()))
	gape(warn + 0.6)
	await _wait(warn)
	if not _alive():
		return
	contact_damage = 22.0
	_line = d
	_yaw = _yaw_of(d)
	_fly = Fly.LINE
	Sfx.play("whoosh", 1.0, 0.7)
	Sfx.play(roar_sound, 0.6, 1.1)
	await _fly_out()
	var passes := 1 + (1 if _enraged else 0) + (1 if _tier() >= 4 else 0)
	for k in passes:
		if not _alive():
			return
		await _fly_in(k == passes - 1)
	_fly = Fly.ROAM
	contact_damage = 14.0
	await _wait(0.5)


## Until the last of it is over the edge and gone.
func _fly_out() -> void:
	var t := 0.0
	while _alive() and t < 2.6:
		var o := maxf(absf(global_position.x) - Room.HALF_W, absf(global_position.z) - Room.HALF_L)
		if o > 7.0:
			break
		await frame()
		t += GameClock.step(get_process_delta_time())
	# (the body streams on over the edge after the head: the head goes on down, out of sight)
	await _wait((_place_back(maxi(links.size() - 1, 0)) + 1.0) / DIVE_PACE * 0.7)
	if _alive():
		_fly = Fly.AWAY


## In over the edge from a side it did not leave by, down a marked strip through the hero.
func _fly_in(last: bool) -> void:
	var hero := Game.hero
	if hero == null:
		return
	var p := hero.global_position
	p = Vector3(clampf(p.x, -4.5, 4.5), 0.0, clampf(p.z, -7.5, 7.5))
	var d := Vector3.RIGHT
	for tries in 8:
		d = Vector3.RIGHT.rotated(Vector3.UP, (randi() % 2) * PI + randf_range(-0.6, 0.6)) if randf() < 0.6 else Vector3.BACK.rotated(Vector3.UP, randf_range(-0.35, 0.35))
		if d.dot(_line) < 0.75:
			break
	var e := p - d * _to_edge(p, -d)
	var warn := 0.95 if not _enraged else 0.85
	track(Telegraph.line(e + d * 0.6, d, _to_edge(e + d * 0.6, d) - 0.7, DIVE_W, warn, Callable()))
	Sfx.play(roar_sound, 0.35, 1.25)
	var lead := 5.0 / DIVE_PACE
	await _wait(maxf(0.05, warn - lead))
	if not _alive():
		return
	var start := e - d * 5.0
	_line = d
	_yaw = _yaw_of(d)
	global_position = Vector3(start.x, 0.0, start.z)
	_h = _line_h(start)
	_lay_trail(start, d, _h - 6.0)
	_pace = DIVE_PACE
	_fly = Fly.LINE
	Sfx.play("whoosh", 1.0, 0.85)
	var t := 0.0
	var been := false
	while _alive() and t < 2.6:
		await frame()
		t += GameClock.step(get_process_delta_time())
		var o := maxf(absf(global_position.x) - Room.HALF_W, absf(global_position.z) - Room.HALF_L)
		if o < -2.0:
			been = true
		if last and been and (global_position - p).dot(d) > 0.4 and (o > -3.2 or (global_position - p).dot(d) > 2.5):
			_fly = Fly.ROAM
			return
		if not last and been and o > 7.0:
			await _wait((_place_back(maxi(links.size() - 1, 0)) + 1.0) / DIVE_PACE * 0.7)
			if _alive():
				_fly = Fly.AWAY
			return


## Fireballs: a fan of five (seven when it is angry), the middle one at you.
func _balls() -> void:
	for k in (2 if _lone else 1):
		await _rear(0.4)
		if not _alive():
			return
		gape(0.9)
		Sfx.play("ignite", 0.6, 1.2)
		Fx.magic(global_position + _fwd() * 1.3 + Vector3.UP * (_h + 0.2), FIRE, 14)
		await _rear(0.45)
		if not _alive():
			return
		var d := _to_hero()
		var n := 7 if _enraged else 5
		for i in n:
			var dir := d.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.27)
			Projectile.fire(Team.UNDEAD, global_position + dir * 1.1 + Vector3.UP * 1.0, dir, 11.0, 6.2, FIRE, 0.34, DISPLAY_NAME, "fire")
		Sfx.play("shoot", 0.8, 0.6)
		await _wait(0.5)


## New Year's Fireworks: rockets rain on circles, round you and then in a pattern.
func _fireworks() -> void:
	_fly = Fly.ROAM
	gape(1.0)
	Sfx.play(roar_sound, 0.7, 1.0)
	var volleys := 3 if not _lone else 2
	for k in volleys:
		if not _alive():
			return
		_volley(5 + k, 1.15)
		await _wait(0.85)
	await _wait(0.7)


func _volley(n: int, warn: float) -> void:
	var hero := Game.hero
	if hero == null:
		return
	var c := hero.global_position
	var turn := randf() * TAU
	for i in n:
		var at := c
		if i > 0:
			var a := turn + i * TAU / (n - 1)
			at = c + Vector3(cos(a), 0, sin(a)) * randf_range(2.3, 3.4)
		at.x = clampf(at.x, -Room.HALF_W + 0.9, Room.HALF_W - 0.9)
		at.z = clampf(at.z, -Room.HALF_L + 1.2, Room.HALF_L - 1.2)
		Firework.fall(self, at, 1.25, warn + i * 0.05, 13.0, DISPLAY_NAME, 0.5 if i == 0 else 0.0)


## The Flaming Pearl (tier III on): it spits out the pearl it chases, which follows you
## slowly and bursts into a ring of fire.
func _pearl() -> void:
	await _rear(0.6)
	if not _alive():
		return
	gape(0.8)
	Sfx.play("cast", 0.8, 0.7)
	var root: Node3D = Room.current if Room.current else self
	var pearl := Node3D.new()
	root.add_child(pearl)
	U.sphere(pearl, 0.36, BossBodies.orb(Color(0.95, 0.3, 0.25), Color(1.0, 0.74, 0.4), Color(1.0, 0.97, 0.85)), Vector3.ZERO)
	Fx.flame(pearl, Vector2(1.7, 2.1), Vector3(0, 0.35, 0))
	var pool := U.floor_quad(pearl, Vector2(2.0, 2.0), U.unlit(Color(1.0, 0.4, 0.6, 0.55), U.ring()).duplicate(), Vector3(0, -0.95, 0))
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pearl.global_position = global_position + _fwd() * 1.4 + Vector3.UP * 1.0
	_fly = Fly.ROAM
	_chase(pearl)
	await _wait(1.2)


func _chase(pearl: Node3D) -> void:
	var t := 0.0
	var v := _fwd() * 3.0
	while is_instance_valid(pearl) and _alive() and t < 4.4:
		var dt := GameClock.step(get_process_delta_time())
		var hero := Game.hero
		var to := hero.global_position - pearl.global_position
		to.y = 0.0
		v = v.move_toward(to.normalized() * 3.7, 6.0 * dt)
		pearl.global_position += v * dt
		if to.length() < 0.75 and hero.can_be_hit():
			Game.hit_source = DISPLAY_NAME
			hero.take_damage(15.0, to, 8.0)
			break
		await frame()
		t += dt
	if not is_instance_valid(pearl):
		return
	var at := pearl.global_position
	pearl.queue_free()
	if not _alive():
		return
	Fx.magic(at, GOLD, 24)
	Fx.shockwave(Vector3(at.x, 0.0, at.z), FIRE, 2.6)
	Sfx.play("boom", 0.8, 0.9)
	var turn := randf() * TAU
	for i in 10:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 10.0)
		Projectile.fire(Team.UNDEAD, at + dir * 0.4, dir, 10.0, 5.0, FIRE, 0.3, DISPLAY_NAME, "fire")


## The dance is over: the links go off one after another from the tail (DragonLink.crumble),
## and last the great skull.
func _on_death() -> void:
	Sfx.play(roar_sound, 1.0, 0.75)
	Game.hit_stop(0.28)
	Game.shake(0.8)
	gape(3.0)
	Fx.magic(center(), GOLD, 40)
	var v := visual as PartVisual
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(v.lift, "position:y", _h + 1.6, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(v.lift, "rotation:x", 0.85, 0.55)
	# (it lurches in over the hero's side of the picture, so its last bang is on the screen)
	if Game.hero != null:
		var off := global_position - Game.hero.global_position
		off.y = 0.0
		if off.length() > 2.4:
			tw.parallel().tween_property(self, "global_position", Game.hero.global_position + off.normalized() * 2.4, 0.7).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_jaw, "rotation:x", 0.75, 0.3)
	tw.tween_interval(0.25)
	tw.tween_callback(_last_burst)
	super._on_death()


func _last_burst() -> void:
	var at := global_position + Vector3.UP * 2.2
	for i in 6:
		var c: Color = ROCKETS[i % ROCKETS.size()]
		var off := Vector3(randf_range(-1.4, 1.4), randf_range(-0.4, 1.2), randf_range(-1.0, 1.0))
		Fx._burst(at + off, 16, Color(c, 0.95), 0.3, 7.5, 0.9, 3.5)
	Fx.bone_chunks(at, 18, chunk_col())
	Fx.hit_burst(at, 5.0, GOLD)
	Fx.shockwave(global_position, GOLD, 8.0)
	Sfx.play("boom", 1.0, 0.8)
	Game.shake(0.7)
	visual.visible = false
	if _blob:
		_blob.visible = false
	if _eyes:
		_eyes.visible = false
