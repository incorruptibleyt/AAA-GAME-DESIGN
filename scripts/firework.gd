class_name Firework
## Lantern Night's firework rockets: Ninelink's volleys and the Rocketeer's. A marked ring on
## the roof, a rocket that comes down on it trailing sparks, and a burst in its own colour.

const COLS := [Color(1.0, 0.42, 0.3), Color(1.0, 0.8, 0.32), Color(0.35, 0.95, 0.75), Color(0.75, 0.5, 1.0), Color(0.45, 0.75, 1.0)]
const FALL := 0.36   # seconds a rocket is seen coming down

static var _shader: Shader
static var _quad: QuadMesh


static func _root() -> Node:
	return Room.current if Room.current else Game.world


## The streak's look: a white-hot head and a tail of its colour that thins and flickers out.
static func streak(col: Color) -> MeshInstance3D:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.6, 0.3);
void vertex() {
	// the quad stands along its own Y (the way it flies) and turns about it to the camera
	vec3 along = normalize(MODEL_MATRIX[1].xyz);
	vec3 side = normalize(cross(along, INV_VIEW_MATRIX[2].xyz + vec3(0.0001)));
	vec3 w = MODEL_MATRIX[3].xyz + along * VERTEX.y + side * VERTEX.x;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float up = 1.0 - UV.y;               // 0 at the tail, 1 at the head
	float x = abs(UV.x - 0.5) * 2.0;
	float w = mix(0.08, 0.55, up * up);
	float body = smoothstep(w, 0.0, x) * up;
	float sp = step(0.86, fract(sin(floor(up * 26.0 - TIME * 60.0) * 12.98 + floor(UV.x * 7.0) * 78.2) * 437.5)) * smoothstep(0.75, 0.1, x) * (1.0 - up);
	float head = smoothstep(0.5, 0.0, length(vec2(x, (up - 0.9) * 7.0)));
	ALBEDO = col * (body * 1.5 + sp * 1.3) + vec3(1.0, 0.95, 0.85) * (head * 1.6 + body * body * 0.6);
}
"""
		_quad = QuadMesh.new()
		_quad.size = Vector2(0.7, 3.0)
		_quad.center_offset = Vector3(0, -1.2, 0)   # (its own point is the head)
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	return mi


## Flies a streak from `a` to `b` in `time` seconds, after `wait`.
static func _fly(a: Vector3, b: Vector3, time: float, wait: float, col: Color, rising := false) -> void:
	var s := streak(col)
	s.visible = false
	_root().add_child(s)
	var up := (b - a).normalized()
	var x := up.cross(Vector3.FORWARD).normalized() if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
	s.global_transform = Transform3D(Basis(x, up, x.cross(up)), a)
	var tw := s.create_tween()
	if wait > 0.0:
		tw.tween_interval(wait)
	tw.tween_callback(s.show)
	var t := tw.tween_property(s, "global_position", b, time)
	if rising:
		t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


## A rocket goes up from `from` and out of the picture.
static func rise(from: Vector3, wait := 0.0) -> void:
	_fly(from, from + Vector3(randf_range(-1.4, 1.4), 11.0, randf_range(-2.0, 0.6)), 0.55, wait, COLS.pick_random(), true)


## A rocket falls on `at` and bursts after `warn` seconds: a hero in the ring takes `dmg`.
## `foes`: how much of a skeleton's health it takes too (a Rocketeer's are not fussy).
static func fall(from: Enemy, at: Vector3, r: float, warn: float, dmg: float, source: String, volume := 0.4, foes := 0.0) -> Telegraph:
	var col: Color = COLS.pick_random()
	_fly(at + Vector3(1.6, 9.0, -2.4), at + Vector3.UP * 0.3, FALL, maxf(0.0, warn - FALL), col)
	var t := Telegraph.circle(at, r, warn, func(): burst(at, r, dmg, source, col, foes), volume)
	if from != null and is_instance_valid(from):
		from.track(t)
	return t


static func burst(at: Vector3, r: float, dmg: float, source: String, col: Color, foes := 0.0) -> void:
	var up := at + Vector3.UP * 0.6
	Fx._burst(up, 13, Color(col, 0.95), 0.26, 7.0, 0.65, 4.0)
	Fx._burst(up, 7, Color(1.0, 0.95, 0.8, 0.95), 0.15, 8.5, 0.5, 5.0)
	Fx.hit_burst(up, r * 1.8, col)
	Fx.shockwave(at, col, r * 1.2, 0.32)
	Sfx.play("boom", 0.5, 1.25 + randf() * 0.4)
	Game.shake(0.1)
	var hero := Game.hero
	if dmg > 0.0 and hero != null and is_instance_valid(hero) and hero.can_be_hit():
		var d := hero.global_position - at
		d.y = 0.0
		if d.length() < r + hero.radius * 0.5:
			Game.hit_source = source
			hero.take_damage(dmg, d, 7.0)
	if foes > 0.0:
		scorch(at, r, foes)


## Skeletons (not bosses) within `r` of `at` lose `share` of their full health.
static func scorch(at: Vector3, r: float, share: float) -> void:
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and not (a as Enemy).is_boss and a.can_be_hit():
			var e := a.global_position - at
			e.y = 0.0
			if e.length() < r + a.radius * 0.6:
				a.take_damage(a.max_health * share, e.normalized(), 6.0)


## New Year's Fire (a Lantern Night blessing): `n` rockets go up from the hero and come down one
## after another on the skeletons nearest them (all on the same one when it is alone, or a boss).
static func salute(hero: Hero, n: int) -> void:
	var foes: Array[Actor] = []
	for a: Actor in Actor.all:
		if a is Enemy and a.can_be_hit():
			foes.append(a)
	if foes.is_empty():
		return
	var from := hero.global_position
	foes.sort_custom(func(a: Actor, b: Actor): return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	Sfx.play("rocket", 0.7)
	for i in n:
		_fly(from + Vector3((i - 1) * 0.35, 1.2, 0), from + Vector3((i - 1) * 1.6, 11.0, -1.5), 0.4, i * 0.07, COLS[i % COLS.size()], true)
		_strike(hero, foes[i % foes.size()], 0.42 + i * 0.16, COLS[i % COLS.size()])


const SALUTE_R := 1.9
const SALUTE := 2.6   # times the hero's own hit

static func _strike(hero: Hero, foe: Actor, wait: float, col: Color) -> void:
	var at := foe.global_position
	await Game.get_tree().create_timer(wait, false).timeout
	if not is_instance_valid(hero) or hero.dead or Room.current == null:
		return
	if is_instance_valid(foe) and not foe.dead:
		at = foe.global_position
	at.y = 0.0
	_fly(at + Vector3(1.2, 9.0, -2.0), at + Vector3.UP * 0.3, FALL * 0.7, 0.0, col)
	await Game.get_tree().create_timer(FALL * 0.7, false).timeout
	if not is_instance_valid(hero) or hero.dead or Room.current == null:
		return
	burst(at, SALUTE_R, 0.0, "", col)
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and a.can_be_hit():
			var d := a.global_position - at
			d.y = 0.0
			if d.length() < SALUTE_R + a.radius:
				a.take_damage(hero.damage * SALUTE, d.normalized(), 7.0)


## Only the light of one, hurting nothing: a flower of sparks over `at` (the Lantern Night
## auras, on a kill or a special).
static func flower(at: Vector3, col: Color, big := false) -> void:
	var up := at + Vector3.UP * 1.3
	Fx._burst(up, 14 if big else 9, Color(col, 0.95), 0.24 if big else 0.18, 6.5 if big else 4.5, 0.6, 4.0)
	Fx._burst(up, 5, Color(1.0, 0.97, 0.88, 0.95), 0.12, 6.0, 0.4, 5.0)
