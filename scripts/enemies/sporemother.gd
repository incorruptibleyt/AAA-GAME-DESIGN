class_name Sporemother
extends Enemy
## The boss of the Glowcap Grotto (floor 4, then every fifth floor from 10): a towering
## mossy skeleton sorceress under a huge glowing toadstool cap, with mushrooms growing out
## of her back and a staff budding with a pink spore bulb. Where the Colossus fills the floor
## with fire, she seeds it with spores and roots. Every attack has a warning:
## - Spore Pods: she lobs glowing pods; circles show where they land. Each bursts and leaves
##   a spore cloud behind for a few seconds.
## - Choking Spores (hard-pass fix 4b, her own move in place of the Root Snare, which was the
##   Rootbinder's own crawling roots): a fog of spores rolls over the whole floor, and only the
##   circles of clean air she leaves are safe. Get into one before the fog sets.
## - Fairy Ring: a ring of little mushrooms springs up around you; everything inside it
##   bursts. Get out before it does.
## - Brood (every other round; more pods in between): Sporelings sprout beside her.
## Below half health she blooms: three rings of spore bursts roll out from her one after
## another, with gaps to slip through (her new move, Spore Bloom), and everything gets
## quicker and bigger.

const DISPLAY_NAME := "The Sporemother"
const PINK := Color(1.0, 0.42, 0.82)
const LIME := Color(0.72, 1.0, 0.3)
## (Round-6 fix 3: her body stays pink, but what she throws, the pods and their spores, is the
## spores' lime, SporeCloud.SPORE: pink on the floor is only ever a warning.)

var _enraged := false
var _started := false
var _busy := false
var _cap: Node3D
var _bulb: MeshInstance3D
static var _pod_mat: StandardMaterial3D
static var _back_baked: ArrayMesh


## On the free floor (4) she is a little gentler, like the Lich was there: less health and
## fewer pods; deeper Sporemothers (10, 15...) are the full fight.
func _gentle() -> bool:
	return Game.floor_num <= 4


func _setup() -> void:
	is_boss = true
	act_poses = {"pods": ["Throw", 0.3], "spores": ["Spellcast_Long", 0.4], "ring": ["Spellcast_Raise", 0.55], "brood": ["Spellcast_Summon", 0.45], "bloom": ["Taunt", 0.4], "encore": ["Taunt_Longer", 0.3]}   # (v684, review of 662 fix 6: its own wind-up per move: arm cocked to lob the pods, both arms up to drive the roots)
	act_col = PINK
	roar_sound = "roar_spore"
	init_health(560.0 if _gentle() else 640.0)
	drop_chance = 0.0
	move_speed = 1.3
	contact_damage = 16.0
	radius = 1.15
	center_height = 1.8
	knockback_scale = 0.06
	var look := bones(Art.SKELETON_MAGE, 3.9, FungalLook.VIOLET)   # (round-2 fix 4: violet eyes; its moves stay pink, as they are danger)
	look.overlay = FungalLook.overlay(0.22)
	look.accent = Color(0.3, 0.16, 0.34)
	look.weapon = "Skeleton_Staff"
	look.attack_anim = "Spellcast_Shoot"
	look.hide = ["Skeleton_Mage_Hat"]
	look.shape = {"scale": {"chest": 0.9, "upperarm.l": 1.35, "upperarm.r": 1.35}, "lift": 0.25}   # (v349: growing from a mushroom)
	look.parts = "fungal"
	make_visual(look)
	_dress()


func _dress() -> void:
	var skel := Art._find_skeleton(visual)
	if skel == null:
		return
	# (Art overhaul: the sculpted Sporemother wears her own cap and mushrooms; the old ones
	# sat over her face and through her collar.)
	var sculpted := FoeSculpt.has("sporemother")
	if skel.find_bone("head") >= 0 and not sculpted:
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "head"
		# The great cap, worn on the back of the skull and tipped back, so from the
		# top-down camera the skull, eyes and body still show under it.
		_cap = Node3D.new()
		_cap.position = Vector3(0, 0.6, -0.16)
		_cap.rotation = Vector3(-0.38, 0, -0.08)
		att.add_child(_cap)
		var cap := MeshInstance3D.new()
		cap.mesh = FungalLook.cap_mesh(0.64, 7)
		_cap.add_child(cap)
	if skel.find_bone("chest") >= 0 and not sculpted:
		var back := BoneAttachment3D.new()
		skel.add_child(back)
		back.bone_name = "chest"
		var mi := MeshInstance3D.new()
		mi.mesh = _back_mesh()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		back.add_child(mi)
	if skel.find_bone("handslot.r") >= 0:
		var hand := BoneAttachment3D.new()
		skel.add_child(hand)
		hand.bone_name = "handslot.r"
		var glow := U.unlit(Color(PINK.r, PINK.g, PINK.b, 0.9), U.soft_circle(), true).duplicate()
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_bulb = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		_bulb.mesh = q
		_bulb.material_override = glow
		_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand.add_child(_bulb)
		_bulb.position = Vector3(0, 1.2, 0)
		# (Dec 25 2026: her sculpted hands are empty, so the staff's light hung in the air beside
		# her, down by the floor. It glows in her hand now, as the Rootbinder's does.)
		if sculpted:
			q.size = Vector2(0.6, 0.6)
			_bulb.position = Vector3(0, 0.08, 0)


## Mushrooms growing out of her shoulders and back.
static func _back_mesh() -> ArrayMesh:
	if _back_baked:
		return _back_baked
	var parts := []
	var plan := [[0.42, 0.2, 0.6, Vector3(0.3, 0.25, -0.22), 0.6], [0.36, 0.17, 0.75, Vector3(-0.32, 0.22, -0.2), 2.6],
		[0.3, 0.14, 0.4, Vector3(0.05, 0.1, -0.32), 1.6], [0.26, 0.12, 0.9, Vector3(0.42, 0.42, -0.05), 0.1]]
	for m in plan:
		parts.append_array(FungalLook.mushroom_parts(m[0], m[1], m[2], m[3], m[4], 3))
	_back_baked = Props._bake(parts)
	return _back_baked


func display_name() -> String:
	return DISPLAY_NAME


func _think(hero: Hero, delta: float) -> void:
	if not _started:
		_started = true
		Sfx.play(roar_sound)
		Sfx.play("spore", 1.0, 0.7)
		Game.shake(0.5)
		_brain()
	if not _enraged and health < max_health * 0.5:
		_enraged = true
		move_speed *= 1.25
		Sfx.play("spore", 1.0, 0.6)
		phase_two(PINK, "bloom", "Spore Bloom")
		if _bulb:
			_bulb.create_tween().tween_property(_bulb, "scale", Vector3.ONE * 1.7, 0.4)
	if randf() < delta * 3.0:
		Fx.magic(center() + Vector3(randf_range(-0.9, 0.9), randf_range(0.0, 1.6), randf_range(-0.9, 0.9)), PINK if randf() < 0.75 else LIME, 2)
	if _cap:
		_cap.scale = Vector3.ONE * (1.0 + 0.025 * sin(Time.get_ticks_msec() * 0.003))
	if _busy:
		stand(delta)
		return
	# She keeps a middle distance: close enough to reach, far enough to lob.
	var to := hero.global_position - global_position
	to.y = 0.0
	if to.length() > 5.5:
		walk(to, delta)
	elif to.length() < 3.0:
		walk(-to, delta, 0.8)
	else:
		stand(delta)
		face(to, 6.0, delta)


func _wait(seconds: float) -> void:
	await GameClock.wait(self, seconds)   # (hard-pass fix 1a: game time, like the hero)


func _alive() -> bool:
	return is_instance_valid(self) and not dead and Game.state == Game.State.PLAYING


func _brain() -> void:
	await _wait(1.2)
	encore_first()
	var bags := 0
	while _alive():
		await roar_done()
		if not _alive():
			break
		_busy = true
		var moves := ["pods", "spores", "ring", "pods"]
		if bags % 2 == 0:   # every other round of moves
			moves.append("brood")
		if _enraged:
			moves.append("bloom")   # phase 2's own move
		if returning():
			moves.append("encore")   # Deep Breath (version 238)
		var m := next_move(moves)
		if _bag.is_empty():
			bags += 1
		await act_begin(m, false)   # (v684, review of 662 fix 6: a body wind-up before every move, its own pose)
		if not _alive():
			break
		match m:
			"pods": await _pods()
			"spores": await _choking_spores()
			"ring": await _ring()
			"brood": await _brood()
			"bloom": await _bloom()
			"encore": await _deep_breath()
		_busy = false
		await _wait((0.9 if _enraged else 1.4) - ACT_PACE)


## Version 238, the returning Sporemother's own attack: she breathes in. A big circle round
## her fills while the air drags the hero toward her (slower than the hero can walk away);
## when it fills she breathes out a blast of spores over the whole circle and leaves a cloud.
## Walk out against the pull, or dash.
const BREATH_R := 3.4
const BREATH_TIME := 2.3
const BREATH_PULL := 2.1
func _deep_breath() -> void:
	var at := global_position
	var r := BREATH_R + (0.5 if _enraged else 0.0)
	visual.attack(true)
	Sfx.play("spore", 0.9, 0.55)
	track(Telegraph.circle(at, r, BREATH_TIME, func(): _breathe_out(at, r)))
	var t := 0.0
	var puff := 0.0
	while t < BREATH_TIME:
		if not _alive():
			return
		var dt := GameClock.step(get_process_delta_time())
		var hero := Game.hero
		if hero and not hero.dead and not hero.is_dashing():
			var d := at - hero.global_position
			d.y = 0.0
			if d.length() > 0.6 and d.length() < r + 6.0:
				var step := d.normalized() * BREATH_PULL * dt
				hero.global_position = Room.current.resolve_move(hero.global_position, step, hero.radius) if Room.current else hero.global_position + step
		puff -= dt
		if puff <= 0.0:
			# Motes drawn in from all round toward her mouth.
			puff = 0.08
			var from := at + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * (r + randf() * 2.5) + Vector3.UP * 0.6
			_drift(from, center() + Vector3.UP * 1.0, 0.5)
		await frame()
		t += dt
	await _wait(0.8)


## A lime spore mote that floats from `from` to `to` over `seconds` (the breath drawing in).
func _drift(from: Vector3, to: Vector3, seconds: float) -> void:
	if _pod_mat == null:
		_pod_mat = U.mat(SporeCloud.SPORE, 0.4, 0.7)
	var parent: Node = Room.current if Room.current else Game.world
	var mote := U.sphere(parent, 0.1, _pod_mat)
	mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mote.global_position = from
	var tw := mote.create_tween()
	tw.tween_property(mote, "global_position", to, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mote.queue_free)


func _breathe_out(at: Vector3, r: float) -> void:
	Sfx.play("spore", 1.0, 0.8)
	Sfx.play("boom", 0.6)
	Game.shake(0.4)
	Fx.shockwave(at, SporeCloud.SPORE, r + 0.5)
	Fx.magic(at + Vector3.UP * 0.6, SporeCloud.SPORE, 40)
	SporeCloud.spawn(at, r * 0.6, 3.0, 5.0)
	var hero := Game.hero
	if hero == null or dead:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = DISPLAY_NAME
		hero.take_damage(16.0, d, 14.0)


## Lobs glowing pods high over the room; a circle shows where each will land, at you and
## around you. Each bursts where it lands and leaves a spore cloud for a few seconds.
func _pods(count := 0) -> void:
	var hero := Game.hero
	if hero == null:
		return
	if count == 0:
		count = 3 + (1 if _enraged else 0) + (0 if _gentle() else 1)
	visual.attack(true)
	face(hero.global_position - global_position, 30.0, 0.1)
	Sfx.play("spore", 0.7, 1.2)
	var flight := 1.05 if _enraged else 1.2
	var turn := randf() * TAU
	for i in count:
		var spot := hero.global_position
		if i > 0:
			spot += Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / maxf(count - 1, 1)) * randf_range(2.0, 2.8)
		spot.x = clampf(spot.x, -Room.HALF_W + 0.8, Room.HALF_W - 0.8)
		spot.z = clampf(spot.z, -Room.HALF_L + 0.8, Room.HALF_L - 0.8)
		var at := spot
		track(Telegraph.circle(at, 1.25, flight, func(): _pod_lands(at), 0.4 if i > 0 else 0.6))
		_lob(center() + Vector3.UP * 1.2, at, flight)
		await _wait(0.12)
	await _wait(flight)


## A pod flying in an arc from her staff to `to`, over `seconds`.
func _lob(from: Vector3, to: Vector3, seconds: float) -> void:
	if _pod_mat == null:
		_pod_mat = U.mat(SporeCloud.SPORE, 0.4, 0.7)
	var parent: Node = Room.current if Room.current else Game.world
	var pod := U.sphere(parent, 0.28, _pod_mat)
	pod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pod.global_position = from
	var fly := func(k: float) -> void:
		if is_instance_valid(pod):
			pod.global_position = from.lerp(to, k) + Vector3.UP * (4.5 * k * (1.0 - k) * 4.0 * 0.5)
			pod.rotation.y = k * 9.0
	var tw := pod.create_tween()
	tw.tween_method(fly, 0.0, 1.0, seconds)
	tw.tween_callback(pod.queue_free)


func _pod_lands(at: Vector3) -> void:
	Sfx.play("spore", 0.75, randf_range(0.85, 1.1))
	Fx.magic(at + Vector3.UP * 0.4, SporeCloud.SPORE, 18)
	Fx.shockwave(at, SporeCloud.SPORE, 1.6)
	SporeCloud.spawn(at, 1.1, 2.6 if _gentle() else 3.0, 5.0)
	var hero := Game.hero
	if hero == null or dead:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < 1.25 + hero.radius * 0.5:
		Game.hit_source = DISPLAY_NAME
		hero.take_damage(12.0, d, 6.0)


## Hard-pass fix 4b, her own move: Choking Spores. She shakes out her cap and a fog of spores
## rolls over the whole floor, thickening; a few circles of clean air stay clear in it, each
## lit pale gold, one always within a short run of the hero. When the fog sets, anyone out in
## it chokes. (It took the place of the Root Snare: lines of roots crawling after the hero,
## the Rootbinder's own attack.)
const CLEAN_R := 1.55
const CHOKE_HIT := 18.0
const CLEAN := Color(1.0, 0.93, 0.66)
## The clean circles while the fog rolls (the test robot heads for the nearest).
static var clean_spots: Array[Vector3] = []
static var _fog_sh: Shader
func _choking_spores() -> void:
	var hero := Game.hero
	if hero == null or Room.current == null:
		return
	if not visual.play_named("Spellcast_Raise"):
		visual.attack(true)
	Sfx.play("spore", 1.0, 0.7)
	Sfx.play(roar_sound, 0.5, 1.2)
	if _cap:
		var tw := _cap.create_tween()
		tw.tween_property(_cap, "rotation:z", 0.25, 0.12)
		tw.tween_property(_cap, "rotation:z", -0.25, 0.12)
		tw.tween_property(_cap, "rotation:z", -0.08, 0.12)
	Fx._burst(center() + Vector3.UP * 1.2, 30, Color(SporeCloud.SPORE, 0.8), 0.4, 3.5, 1.2, -0.5, false, "soft")
	var n := 2 if _enraged else 3
	var warn := (2.5 if _gentle() else 2.2) - (0.3 if _enraged else 0.0)
	# Where the air stays clean: the first a short run from the hero (never on them: they
	# must move), the rest spread round the room, none at her feet.
	var spots: Array[Vector3] = []
	var hp := hero.global_position
	for tries in 60:
		if spots.size() >= n:
			break
		var c: Vector3
		if spots.is_empty():
			c = hp + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(2.6, 4.0)
		else:
			# (where a phone shows them: off the walls, and not far below the hero, where a
			# critic found one cut by the wall and the buttons)
			c = Vector3(randf_range(-Room.HALF_W + 2.3, Room.HALF_W - 2.3), 0, hp.z + randf_range(-5.0, 2.2))
		c.x = clampf(c.x, -Room.HALF_W + 2.3, Room.HALF_W - 2.3)
		c.z = clampf(c.z, -Room.HALF_L + 1.8, Room.HALF_L - 2.2)
		c = Room.current.resolve_move(c, Vector3.ZERO, CLEAN_R * 0.7)
		c.y = 0.0
		if c.distance_to(global_position) < radius + CLEAN_R + 1.8:
			continue
		if spots.is_empty() and c.distance_to(hp) < 2.2:
			continue
		var apart := true
		for o in spots:
			if o.distance_to(c) < CLEAN_R * 2.0 + 2.0:
				apart = false
		if apart:
			spots.append(c)
	if spots.is_empty():
		spots.append(Room.current.resolve_move(hp + Vector3(3.0, 0, 0), Vector3.ZERO, 1.0))
	clean_spots = spots.duplicate()   # (a copy: clearing it later must not empty `spots`)
	var fog := _fog(spots)
	(fog.material_override as ShaderMaterial).set_shader_parameter("origin", Vector2(global_position.x, global_position.z))
	var marks: Array[Node3D] = []
	for c in spots:
		marks.append(_clean_mark(c))
	# The fog thickens until it sets.
	var t := 0.0
	var m := fog.material_override as ShaderMaterial
	while t < warn:
		if not _alive():
			break
		m.set_shader_parameter("k", clampf(t / warn, 0.0, 1.0))
		m.set_shader_parameter("roll", clampf(t / 0.8, 0.0, 1.0))   # (it rolls out from her)
		if randf() < GameClock.step(get_process_delta_time()) * 10.0:
			Fx.magic(Vector3(randf_range(-Room.HALF_W, Room.HALF_W), 0.4, hp.z + randf_range(-6.0, 6.0)), SporeCloud.SPORE, 2)
		await frame()
		t += GameClock.step(get_process_delta_time())
	clean_spots.clear()
	if _alive():
		_choke(spots)
	m.set_shader_parameter("k", 1.0)
	m.set_shader_parameter("roll", 1.0)
	m.set_shader_parameter("flash", 1.0)   # (it sets: a flash through the fog, then it clears)
	var fade := fog.create_tween()
	fade.tween_property(m, "shader_parameter/flash", 0.0, 0.3)
	fade.tween_property(m, "shader_parameter/fade", 0.0, 0.5)
	fade.tween_callback(fog.queue_free)
	for mk in marks:
		var tw := mk.create_tween()
		tw.tween_property(mk, "scale", Vector3(1, 0.02, 1), 0.4).set_delay(0.3)
		tw.tween_callback(mk.queue_free)
	await _wait(0.8)


## The fog sets: puffs of spores everywhere, and anyone out in it chokes.
func _choke(spots: Array[Vector3]) -> void:
	Sfx.play("spore", 1.0, 0.55)
	Sfx.play("boom", 0.5, 1.4)
	Game.shake(0.3)
	var hero := Game.hero
	for i in 14:
		var at := Vector3(randf_range(-Room.HALF_W + 0.5, Room.HALF_W - 0.5), 0.3, (hero.global_position.z if hero else 0.0) + randf_range(-7.0, 7.0))
		Fx._burst(at, 6, Color(SporeCloud.SPORE, 0.75), 0.45, 2.0, 0.9, -0.4, true, "soft")
	if hero == null or hero.dead or dead:
		return
	for c in spots:
		var d := hero.global_position - c
		d.y = 0.0
		if d.length() < CLEAN_R + hero.radius * 0.5:
			return
	Game.hit_source = DISPLAY_NAME
	hero.take_damage(CHOKE_HIT, Vector3.ZERO, 0.0)
	Fx.magic(hero.center(), SporeCloud.SPORE, 18)


## The fog over the whole floor, with holes of clean air at `spots`.
func _fog(spots: Array[Vector3]) -> MeshInstance3D:
	if _fog_sh == null:
		_fog_sh = Shader.new()
		_fog_sh.code = FOG_CODE
	var m := ShaderMaterial.new()
	m.shader = _fog_sh
	for i in 3:
		var c: Vector3 = spots[i] if i < spots.size() else Vector3(999, 0, 999)
		m.set_shader_parameter("spot%d" % i, Vector3(c.x, c.z, CLEAN_R))
	m.set_shader_parameter("pink", ShotLook.danger_col())
	m.set_shader_parameter("k", 0.0)
	m.set_shader_parameter("roll", 0.0)
	m.set_shader_parameter("flash", 0.0)
	m.set_shader_parameter("fade", 1.0)   # (set, so the tweens can find them)
	var parent: Node = Room.current if Room.current else Game.world
	var q := U.floor_quad(parent, Vector2(Room.HALF_W * 2 + 2.0, Room.HALF_L * 2 + 2.0), m, Vector3(0, 0.07, 0))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return q


## A circle of clean air: a pale gold glow on the floor and a rim of little glowing caps
## (pale gold, never pink: safe).
static var _clean_cap: StandardMaterial3D
func _clean_mark(c: Vector3) -> Node3D:
	var parent: Node = Room.current if Room.current else Game.world
	var mk := Node3D.new()
	parent.add_child(mk)
	mk.global_position = Vector3(c.x, 0.0, c.z)
	U.floor_quad(mk, Vector2.ONE * CLEAN_R * 2.4, U.unlit(Color(CLEAN, 0.8), U.soft_circle()), Vector3(0, 0.09, 0))
	if _clean_cap == null:
		_clean_cap = U.mat(CLEAN, 0.5, 1.2)
	for i in 6:
		var a := i / 6.0 * TAU + 0.3
		var cap := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.18
		sm.is_hemisphere = true
		cap.mesh = sm
		cap.material_override = _clean_cap
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cap.position = Vector3(cos(a) * CLEAN_R, 0.05, sin(a) * CLEAN_R)
		mk.add_child(cap)
	mk.scale = Vector3(0.1, 1, 0.1)
	mk.create_tween().tween_property(mk, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return mk


const FOG_CODE := """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 spot0 = vec3(999.0, 999.0, 1.5);
uniform vec3 spot1 = vec3(999.0, 999.0, 1.5);
uniform vec3 spot2 = vec3(999.0, 999.0, 1.5);
uniform vec4 pink : source_color = vec4(1.0, 0.12, 0.38, 1.0);
uniform float k = 0.0;
uniform float fade = 1.0;
// it rolls out from her (0..1), from here; and the flash as it sets
uniform vec2 origin = vec2(0.0);
uniform float roll = 1.0;
uniform float flash = 0.0;
varying vec3 wp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 nearest(vec2 p, vec3 s, vec3 best) {
	float d = length(p - s.xy) - s.z;
	return d < best.z ? vec3(s.xy, d) : best;
}

void fragment() {
	// metres to the nearest clean circle's edge (below 0 inside one), and that circle
	vec3 nc = nearest(wp.xz, spot2, nearest(wp.xz, spot1, nearest(wp.xz, spot0, vec3(0.0, 0.0, 1e4))));
	float clean = nc.z;
	float out_ = smoothstep(-0.04, 0.1, clean);
	float n = noise(wp.xz * 0.55 + vec2(TIME * 0.35, TIME * 0.22)) * 0.6 + noise(wp.xz * 1.6 - vec2(TIME * 0.5, -TIME * 0.3)) * 0.4;
	// thin at first, thick when it sets; the last moment it swells
	float rolled = 1.0 - smoothstep(roll * 26.0 - 1.5, roll * 26.0, length(wp.xz - origin));
	float a = (0.16 + 0.34 * k + 0.2 * n + 0.15 * smoothstep(0.85, 1.0, k)) * out_ * rolled;
	vec3 c = mix(pink.rgb * 0.75, vec3(1.0, 0.7, 0.88), n * 0.45);
	c = mix(c, vec3(0.42, 0.02, 0.2), smoothstep(0.55, 1.0, k) * 0.55);   // (darker as it sets)
	// a pale gold rim round each clean circle that fills round like a clock as the fog
	// thickens: when it closes, the fog sets
	vec2 r = wp.xz - nc.xy;
	float turn = fract(atan(r.x, -r.y) / 6.2832 + 1.0);
	float ring = 1.0 - smoothstep(0.0, 0.07, abs(clean - 0.08) - 0.03);
	float filled = step(turn, k);
	float rim = ring * mix(0.35, 1.0, filled) * rolled;
	ALBEDO = mix(mix(c, vec3(1.0, 0.95, 0.78), rim), vec3(1.0, 0.85, 0.95), flash * out_);
	ALPHA = clamp(max(a + flash * 0.35 * out_, rim), 0.0, 1.0) * fade;
}
"""


## A ring of little mushrooms springs up around the hero; then everything inside it bursts.
func _ring() -> void:
	var hero := Game.hero
	if hero == null:
		return
	visual.attack(true)
	Sfx.play(roar_sound, 0.4, 1.3)
	var at := hero.global_position
	at.x = clampf(at.x, -Room.HALF_W + 1.0, Room.HALF_W - 1.0)
	at.z = clampf(at.z, -Room.HALF_L + 1.0, Room.HALF_L - 1.0)
	var r := 2.1 if _gentle() else 2.3
	var wind := 1.6 if _gentle() else 1.45
	if _enraged:
		r += 0.3
		wind -= 0.2
	track(Telegraph.circle(at, r, wind, func(): _ring_bursts(at, r)))
	# The mushrooms themselves, springing up round the edge.
	var parent: Node = Room.current if Room.current else Game.world
	var ring := Node3D.new()
	parent.add_child(ring)
	ring.global_position = Vector3(at.x, 0, at.z)
	var count := 10
	for i in count:
		var a := i / float(count) * TAU
		var m := MeshInstance3D.new()
		m.mesh = FungalLook.cap_mesh(0.28, 3)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(cos(a) * r, 0.1, sin(a) * r)
		m.scale = Vector3.ZERO
		ring.add_child(m)
		m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.25).set_delay(i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw := ring.create_tween()
	tw.tween_interval(wind + 0.35)
	tw.tween_property(ring, "scale", Vector3(1, 0.02, 1), 0.3)
	tw.tween_callback(ring.queue_free)
	await _wait(wind + 0.5)


func _ring_bursts(at: Vector3, r: float) -> void:
	Sfx.play("spore", 1.0, 0.8)
	Sfx.play("boom", 0.5, 1.2)
	Game.shake(0.3)
	Fx.shockwave(at, SporeCloud.SPORE, r + 0.4)
	for i in 8:
		var a := i / 8.0 * TAU
		Fx.magic(at + Vector3(cos(a), 0.3, sin(a)) * r * 0.6, SporeCloud.SPORE, 5)
	var hero := Game.hero
	if hero == null or dead:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = DISPLAY_NAME
		hero.take_damage(16.0, d, 8.0)


## Sporelings sprout from the floor beside her. They shield her, so not too many.
func _brood() -> void:
	if not visual.play_named("Spellcast_Summon"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.6)
	Sfx.play("spore", 0.8, 0.9)
	var n := 2
	var cap := 4 if _enraged else 3   # herself and at most two (three when angry) Sporelings
	for i in n:
		if Game.alive_enemies >= cap:
			break
		var off := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n + randf_range(-0.4, 0.4)) * 3.0
		var spot := Room.current.resolve_move(global_position + off, Vector3.ZERO, 0.4)
		Fx.shockwave(spot, SporeCloud.SPORE, 1.4)
		_cap_pop(spot, 1.3)
		Game.spawn_enemy("p", spot)
	await _wait(1.0)


## Phase 2: three rings of spore bursts roll out from her, each a moment after the last.
## Every ring has gaps (turned differently each time) to stand in or slip through. Then a
## volley of pods while you are still finding your feet.
func _bloom() -> void:
	if not visual.play_named("Spellcast_Raise"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.8, 0.8)
	Game.shake(0.35)
	var centre := global_position
	var radii := [2.4, 4.3, 6.2]
	for k in radii.size():
		var rad: float = radii[k]
		var count := maxi(4, int(TAU * rad / 3.3))
		var turn := randf() * TAU
		var wind := 1.0 + 0.45 * k
		for i in count:
			var a := turn + i * TAU / count
			var at := centre + Vector3(cos(a), 0, sin(a)) * rad
			if absf(at.x) > Room.HALF_W - 0.4 or absf(at.z) > Room.HALF_L - 0.4:
				continue
			track(Telegraph.circle(at, 0.95, wind, func(): _bloom_burst(at), 0.6 if i == 0 else 0.0))
	await _wait(1.0 + 0.45 * 2 + 0.3)
	if _alive():
		await _pods(3)


func _bloom_burst(at: Vector3) -> void:
	Sfx.play("spore", 0.55, randf_range(0.9, 1.2))
	Fx.magic(at + Vector3.UP * 0.4, SporeCloud.SPORE, 10)
	_cap_pop(at, 1.0)
	var hero := Game.hero
	if hero == null or dead:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < 0.95 + hero.radius * 0.5:
		Game.hit_source = DISPLAY_NAME
		hero.take_damage(14.0, d, 7.0)


## A toadstool pops up out of the floor and sinks again (hard-pass fix 4b: hers, where it was
## the Rootbinder's burst of roots).
func _cap_pop(at: Vector3, size: float) -> void:
	var parent: Node = Room.current if Room.current else Game.world
	if parent == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = FungalLook.cap_mesh(0.32, 4)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = Vector3(at.x, 0.05, at.z)
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3(size, 0.05, size)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * size, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(mi, "scale", Vector3(size, 0.02, size), 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


func _on_death() -> void:
	Sfx.play(roar_sound, 0.8)
	Sfx.play("spore", 1.0, 0.6)
	Game.hit_stop(0.25)
	Game.shake(0.8)
	if _bulb:
		_bulb.create_tween().tween_property(_bulb, "scale", Vector3.ZERO, 0.6)
	if _cap:
		var tw := _cap.create_tween()
		tw.tween_property(_cap, "scale", Vector3.ONE * 1.25, 0.2).set_ease(Tween.EASE_OUT)
		tw.tween_property(_cap, "scale", Vector3.ZERO, 0.5).set_ease(Tween.EASE_IN)
	Fx.magic(center(), PINK, 60)
	Fx.magic(center(), LIME, 20)
	Fx.shockwave(global_position, PINK, 5.0)
	for i in 4:
		Fx.bones(global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	super._on_death()


## Version 685 (12-critic review of 662, fix 6: "phase two is the same crown of shards on
## seven bosses"): in phase two three great toadstools burst up out of her back and spread
## their spotted caps, rims glowing, breathing out clouds of spores: the grove in full bloom.
func _own_phase_two(col: Color) -> bool:
	var hk := _p2_back(0.5)
	if hk.is_empty():
		return false
	var k: float = hk[1]
	var grove := Node3D.new()
	(hk[0] as Node3D).add_child(grove)
	grove.position = Vector3(0, 0.3 * k, -0.45 * k)
	var stem_m := _p2_solid(Color(0.95, 0.9, 0.8))
	var cap_m := _p2_solid(col.lerp(Color(0.7, 0.12, 0.45), 0.4), 0.35)
	var ink := _p2_ink(Color(0.14, 0.03, 0.12))
	var spot := _p2_solid(Color(1.0, 0.97, 0.9))
	var rim_m := _p2_solid(LIME)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.55
	cyl.height = 1.0
	cyl.radial_segments = 12
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 1.0
	dome.is_hemisphere = true
	dome.radial_segments = 24
	dome.rings = 8
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 10
	ball.rings = 5
	var tor := TorusMesh.new()
	tor.inner_radius = 0.9
	tor.outer_radius = 1.0
	tor.rings = 24
	tor.ring_segments = 6
	var i := 0
	# (v686: the middle one taller, smaller and further back: at 1.65 its cap came down over
	# her face from the game's camera; the side ones stand wider to frame her head)
	# (boss photo shoot, Dec 16 2026: smaller caps standing wider and further back, so her
	# head and body show between them; the v686 caps hid most of her from the game's camera)
	# (Dec 20 look-over, outside critic: "two giant pink mushrooms on plain stalks jut out
	# stiffly at about 45 degrees, bigger than the head": smaller caps on shorter stalks that
	# lean out less, a third smaller each.)
	for m in [[-1.15, 1.0, 0.38, -0.2], [0.0, 2.0, 0.42, -0.8], [1.15, 1.0, 0.38, -0.2]]:
		var x: float = m[0]
		var h: float = m[1] * k
		var r: float = m[2] * k
		var shroom := Node3D.new()
		grove.add_child(shroom)
		shroom.position = Vector3(x * k, 0, float(m[3]) * k)
		shroom.rotation.z = -x * 0.24   # (leaning out)
		var st := MeshInstance3D.new()
		st.mesh = cyl
		st.material_override = stem_m
		st.scale = Vector3(0.36 * k, h, 0.36 * k)
		st.position.y = h * 0.5
		shroom.add_child(st)
		var cap := Node3D.new()
		shroom.add_child(cap)
		cap.position.y = h
		cap.rotation.x = 0.45   # (tipped towards the camera)
		for layer in [[ink, Vector3(1.08, 0.62, 1.08), -0.03], [cap_m, Vector3(1.0, 0.56, 1.0), 0.0]]:
			var d := MeshInstance3D.new()
			d.mesh = dome
			d.material_override = layer[0]
			d.scale = (layer[1] as Vector3) * r
			d.position.y = float(layer[2]) * r
			cap.add_child(d)
		var rim := MeshInstance3D.new()
		rim.mesh = tor
		rim.material_override = rim_m
		rim.scale = Vector3(r, r * 0.6, r)
		cap.add_child(rim)
		for s in 5:
			var phi := TAU * float(s) / 5.0 + 0.4 * i
			var psi := 0.45 + 0.35 * float(s % 2)
			var dot := MeshInstance3D.new()
			dot.mesh = ball
			dot.material_override = spot
			dot.position = Vector3(cos(phi) * sin(psi), cos(psi) * 0.56, sin(phi) * sin(psi)) * r
			dot.scale = Vector3(0.26, 0.12, 0.26) * r
			cap.add_child(dot)
		var br := cap.create_tween().set_loops()
		br.tween_property(cap, "scale", Vector3(1.07, 0.93, 1.07), 0.7 + 0.15 * i).set_trans(Tween.TRANS_SINE)
		br.tween_property(cap, "scale", Vector3.ONE, 0.7 + 0.15 * i).set_trans(Tween.TRANS_SINE)
		_p2_motes(grove, shroom.position + Vector3(-sin(shroom.rotation.z), cos(shroom.rotation.z), 0) * (h + 0.3 * r), LIME.lerp(Color.WHITE, 0.3), 7, Vector3(0, 0.7, 0.2), 0.16, -0.2)
		i += 1
	_p2_reveal(grove, col)
	return true
