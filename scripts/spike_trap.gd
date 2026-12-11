class_name SpikeTrap
extends Node3D
## A floor tile that shoots up spikes every few seconds. It glows red just before,
## so watch the floor.

const DAMAGE := 14.0
const HALF := 0.62
const REST := 1.8
const WARN := 0.6
const UP := 0.8

var _t := 0.0
var _hit_this_time := false
var _turned := false
var _spikes: Node3D
var _glow_mat: StandardMaterial3D
var _edge: MeshInstance3D   # v452: the danger edge round the tile while it is armed


func _ready() -> void:
	# Neighbouring traps fire at slightly different times.
	_t = fmod(absf(global_position.x * 0.37 + global_position.z * 0.21), 1.0) * REST
	# Version 687 (12-critic review of 686: "two solid black squares beside the throne on Low,
	# they read as holes"): the resting trap is an iron grate, not a dark tile. A worn plate, a
	# raised steel rim that catches a little light of its own (Low has no lamp near it), and the
	# nine holes the spikes come up through.
	U.floor_quad(self, Vector2(HALF * 2, HALF * 2), U.mat(Color(0.24, 0.22, 0.23), 0.55), Vector3(0, 0.02, 0))
	var rim := U.mat(Color(0.56, 0.52, 0.48), 0.4, 0.18)
	for side in [-1.0, 1.0]:
		U.box(self, Vector3(HALF * 2.0, 0.05, 0.08), rim, Vector3(0, 0.035, side * (HALF - 0.04)))
		U.box(self, Vector3(0.08, 0.05, HALF * 2.0 - 0.16), rim, Vector3(side * (HALF - 0.04), 0.035, 0))
	var hole := U.unlit(Color(0.02, 0.01, 0.02, 0.92), U.soft_circle())
	for x in 3:
		for z in 3:
			U.floor_quad(self, Vector2(0.22, 0.22), hole, Vector3((x - 1) * 0.38, 0.03, (z - 1) * 0.38))
	_glow_mat = U.unlit(Color(1, 0.15, 0.1, 0.0), U.soft_circle()).duplicate()
	var glow := U.floor_quad(self, Vector2(HALF * 2.4, HALF * 2.4), _glow_mat, Vector3(0, 0.04, 0))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge = ShotLook.danger_outline(self, Vector2(HALF * 2, HALF * 2), false, 0.09, 0.06)
	_spikes = Node3D.new()
	add_child(_spikes)
	var steel := U.mat(Color(0.7, 0.7, 0.75), 0.3)
	for x in 3:
		for z in 3:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.1
			cone.height = 0.55
			cone.radial_segments = 6
			var m := MeshInstance3D.new()
			m.mesh = cone
			m.material_override = steel
			m.position = Vector3((x - 1) * 0.38, 0.27, (z - 1) * 0.38)
			_spikes.add_child(m)
	_spikes.position.y = -0.6


func _process(delta: float) -> void:
	delta = GameClock.step(delta)   # (hard-pass fix 1a: steps like the hero, even through a hitch)
	_t += delta
	var cycle := REST + WARN + UP
	var k := fmod(_t, cycle)
	if k < REST:
		_spikes.position.y = move_toward(_spikes.position.y, -0.6, delta * 3.0)
		_glow_mat.albedo_color.a = 0.0
		ShotLook.danger_outline_set(_edge, 0.0)
		_hit_this_time = false
		_turned = false
	elif k < REST + WARN:
		var w := (k - REST) / WARN
		_glow_mat.albedo_color.a = 0.35 + 0.35 * sin(w * 25.0)
		_spikes.position.y = -0.45
		ShotLook.danger_outline_set(_edge, 0.55 + 0.45 * w)
		_try_turn()
	else:
		_try_turn()
		_glow_mat.albedo_color.a = 0.25
		ShotLook.danger_outline_set(_edge, 1.0 if _spikes.position.y > -0.3 else 0.8)
		_spikes.position.y = move_toward(_spikes.position.y, 0.0, delta * 12.0)
		if not _hit_this_time and _spikes.position.y > -0.2:
			var hero := Game.hero
			if hero and hero.can_be_hit():
				var d := hero.global_position - global_position
				if absf(d.x) < HALF + hero.radius * 0.5 and absf(d.z) < HALF + hero.radius * 0.5:
					_hit_this_time = true
					Game.hit_source = "Spike trap"
					hero.take_damage(DAMAGE, Vector3.ZERO, 0.0)


## Dash across an armed trap and it fires on the skeletons around it instead of you.
func _try_turn() -> void:
	var hero := Game.hero
	if _turned or hero == null or not hero.is_dashing():
		return
	var d := hero.global_position - global_position
	if absf(d.x) > HALF + hero.radius or absf(d.z) > HALF + hero.radius:
		return
	_turned = true
	_hit_this_time = true
	_spikes.position.y = 0.0
	Fx.shockwave(global_position, Color(1, 0.5, 0.3), 2.6)
	Sfx.play("crack", 0.8)
	for a: Actor in Actor.all.duplicate():
		if a.team == Actor.Team.UNDEAD and a.can_be_hit():
			var e := a.global_position - global_position
			e.y = 0.0
			if e.length() < 2.6 + a.radius:
				a.take_damage(DAMAGE * 2.5, e, 6.0)
