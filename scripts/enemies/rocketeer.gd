class_name Rocketeer
extends Enemy
## The Rocketeer (Lantern Night): a skeleton in a wide straw hat with a frame of fireworks on
## its back. It keeps its distance, lights three rockets with its punk stick, and they come
## down one after the other on marked rings: on you, then on where you are heading. Break it
## and the rest of its rockets go off a moment later, on you or on its friends: kill it in a
## crowd and step away.

const RELOAD := 3.6
const LIGHT := 0.7       # seconds it takes to light them (they rise at the end of it)
const RING := 1.2
const DAMAGE := 12.0
const PACK_R := 1.9
const PACK_WARN := 0.85
const PACK_DAMAGE := 14.0
const PACK_FOES := 0.55   # of a skeleton's full health

var _reload := 1.4
var _lighting := 0.0
var _side := 1.0
var _hero_at := Vector3.INF
var _hero_v := Vector3.ZERO   # how the hero is moving (metres a second, smoothed)


func _setup() -> void:
	init_health(30.0)
	move_speed = 2.1
	contact_damage = 8.0
	swipe_time = 0.45
	drop_chance = 0.08
	radius = 0.5
	center_height = 0.9
	_side = 1.0 if randf() < 0.5 else -1.0
	var look := bones(Art.SKELETON_MINION, 1.75, Color(1.0, 0.62, 0.25))
	look.sculpt = "skeleton_minion"
	look.sculpt_keep = ["parts"]
	look.parts = "rocketeer"
	look.attack_anim = "1H_Melee_Attack_Chop"
	make_visual(look)


func display_name() -> String:
	return "Rocketeer"


func _think(hero: Hero, delta: float) -> void:
	var to := hero.global_position - global_position
	to.y = 0.0
	if _hero_at != Vector3.INF and delta > 0.0:
		_hero_v = _hero_v.lerp(((hero.global_position - _hero_at) / delta).limit_length(5.0), minf(1.0, delta * 6.0))
	_hero_at = hero.global_position
	if _lighting > 0.0:
		_lighting -= delta
		stand(delta)
		face(to, 8.0, delta)
		if _lighting <= 0.0:
			_fire(hero)
		return
	if hidden_from_hero():
		walk(to, delta)
		return
	_reload -= delta
	var d := to.length()
	if d > 8.0:
		walk(to, delta)
	elif d < 4.2:
		walk(-to + to.cross(Vector3.UP) * _side * 0.5, delta)
	else:
		walk(to.cross(Vector3.UP) * _side, delta, 0.55)
		if fmod(_reload + 20.0, 2.2) < delta:
			_side = -_side
	if _reload <= 0.0 and d < 11.0 and _in_view():
		_lighting = LIGHT
		visual.attack()
		Sfx.play("ignite", 0.5)
		Fx._burst(center() + global_basis.z * 0.35 + Vector3.UP * 0.3, 10, Color(1.0, 0.8, 0.4, 0.95), 0.1, 2.6, 0.5, 3.0)


func _fire(hero: Hero) -> void:
	_reload = RELOAD + randf() * 1.2
	var from := global_position + global_basis.z * 0.35 + Vector3.UP * 1.6
	var ahead := _hero_v.limit_length(4.0)
	ahead.y = 0.0
	Sfx.play("rocket", 0.5, 1.0 + randf() * 0.15)
	for i in 3:
		Firework.rise(from + global_basis.x * (0.22 * (i - 1)), i * 0.09)
		var at := hero.global_position + ahead * (0.42 * i)
		if i > 0 and ahead.length() < 0.5:   # (standing still: one either side)
			at += global_basis.x * (1.7 if i == 1 else -1.7)
		at.x = clampf(at.x, -Room.HALF_W + 0.7, Room.HALF_W - 0.7)
		at.z = clampf(at.z, -Room.HALF_L + 0.9, Room.HALF_L - 0.9)
		at.y = 0.0
		Firework.fall(null, at, RING, 1.05 + i * 0.22, DAMAGE * elite_mult(), kind_name(), 0.4 if i == 0 else 0.0)


## The rest of its pack goes off where it fell.
func _on_death() -> void:
	if not _crumbling and Game.state == Game.State.PLAYING and Room.current:
		var at := Vector3(global_position.x, 0.0, global_position.z)
		var src := kind_name()
		Sfx.play("ignite", 0.5, 1.2)
		Telegraph.circle(at, PACK_R, PACK_WARN, func():
			for i in 3:
				Fx._burst(at + Vector3(randf_range(-0.6, 0.6), 0.7, randf_range(-0.6, 0.6)), 10, Color(Firework.COLS[i], 0.95), 0.24, 6.5, 0.6, 4.0)
			Firework.burst(at, PACK_R, PACK_DAMAGE, src, Firework.COLS[1], PACK_FOES), 0.4)
	super()
