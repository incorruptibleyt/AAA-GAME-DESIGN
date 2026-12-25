class_name Tidecaller
extends Enemy
## The boss of the Drowned Vault (floor 6, then every fifth floor; Crypt Pass only): a huge
## hooded skeleton with a staff, grown over with weed, that commands the water. Where the
## Cinder Colossus fills the floor with fire, it moves the water itself. Every attack has
## a warning:
## - Spray: fans of water bolts aimed at you.
## - Tidal Wave: the whole room lights up except one lane, then a wave sweeps from the far
##   wall to the near one. Stand in the lane (or dash through the wave).
## - Dive: it sinks out of reach and swims at you as a big ripple, then a circle marks where
##   it bursts up, throwing a ring of water bolts.
## - Call (every other round; a second spray in between): Drowned Skeletons climb out
##   beside it, two when it is angry. They shield it, so not too many.
## Below half health it gets angrier: quicker waves with a narrower lane, more bolts.

const DISPLAY_NAME := "The Tidecaller"
const WATER := Color(0.5, 1.0, 0.92)
## Its bolts: pale and bright, so they stand out on the dark water.
const SHOT := Color(0.75, 1.0, 1.0)
const DEPTH := 4.5

var _enraged := false
var _started := false
var _busy := false
## Under water: can't be hit, no touch damage, body hidden.
var _under := false
## How far it has sunk: 0 standing, 1 out of sight (set every frame in _think, because the
## shared skeleton code puts the body back on the floor each frame).
var _depth := 0.0
var _staff_glow: MeshInstance3D


func _setup() -> void:
	is_boss = true
	act_poses = {"spray": ["Spellcast_Shoot", 0.35], "wave": ["2H_Melee_Attack_Slice", 0.3], "dive": ["Jump_Start", 0.6], "call": ["Spellcast_Summon", 0.45], "riptide": ["2H_Melee_Attack_Spin", 0.2], "encore": ["Spellcast_Raise", 0.55]}   # (v684, review of 662 fix 6: its own wind-up per move: trident swung back for the wave, a crouch before the dive)
	act_col = WATER
	roar_sound = "roar_tide"
	init_health(820.0)
	drop_chance = 0.0
	move_speed = 1.5
	contact_damage = 16.0
	radius = 1.15
	frame_half = 2.2   # (745 review: its horns and arms are drawn far wider than its body)
	center_height = 1.8
	knockback_scale = 0.06
	var look := bones(Art.SKELETON_ROGUE, 4.1, Color(0.45, 1.0, 0.9))
	look.overlay = WetLook.overlay(0.3)
	look.accent = Color(0.1, 0.24, 0.2)
	look.weapon = "Skeleton_Staff"
	look.attack_anim = "Spellcast_Shoot"
	look.shape = {"scale": {"chest": 1.4, "head": 0.85, "upperarm.l": 1.45, "upperarm.r": 1.45},
		"turn": {"spine": Vector3(14, 0, 0), "head": Vector3(-12, 0, 0)}, "lift": 0.25}   # (v349: a hulk rising from a whirlpool)
	look.parts = "tide"
	if FoeSculpt.has("tidecaller"):
		# (Dec 20 look-over, outside critic: "a large shell sits across the chest, bigger than
		# it; with the crown it hides the face". The v349 hulk swell was made for the KayKit
		# body; on the Dec 16 sculpt it blew up the shell on its shoulder. Gentler here.)
		look.shape.scale = {"chest": 1.12, "head": 0.95, "upperarm.l": 1.1, "upperarm.r": 1.1}
	make_visual(look)
	_dress()


## Long strands of weed hanging from its head and a pale light on its staff.
func _dress() -> void:
	var skel := Art._find_skeleton(visual)
	if skel == null:
		return
	# (Art overhaul: the sculpted Tidecaller has its own hood; the old weed strands went
	# straight through its face.)
	if skel.find_bone("head") >= 0 and not FoeSculpt.has("tidecaller"):
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "head"
		var weed := U.mat(Color(0.1, 0.3, 0.15), 0.55, 0.2)
		for i in 5:
			var side := (i - 2) * 0.22
			var strand := U.capsule(att, 0.05, 0.55 + 0.15 * (2 - absi(i - 2)), weed, Vector3(side, 0.55, 0.25 - absf(side) * 0.3))
			strand.rotation.x = 0.35
	if skel.find_bone("handslot.r") >= 0:
		var hand := BoneAttachment3D.new()
		skel.add_child(hand)
		hand.bone_name = "handslot.r"
		# Version 296 (deep review fix 4): a warm amber lantern, not a pale sea-green light: a
		# teal boss on the teal Drowned Vault floor was hard to pick out.
		var glow := U.unlit(Color(1.0, 0.62, 0.2, 0.9), U.soft_circle(), true).duplicate()
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_staff_glow = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		_staff_glow.mesh = q
		_staff_glow.material_override = glow
		_staff_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand.add_child(_staff_glow)
		# (Dec 25 2026: it hung 0.4 past the wrong end of his staff, a flat orange disc in the
		# air. The pearl sits in his trident's fork now, BossBodies._trident, and has a shape.)
		var up := BossBodies.PEARL_AT if FoeSculpt.has("tidecaller") else 1.2
		_staff_glow.position = Vector3(0, up, 0)
		var core := U.sphere(hand, 0.17, BossBodies.orb(Color(0.62, 0.2, 0.03), Color(1.0, 0.62, 0.2), Color(1.0, 0.95, 0.78)), Vector3(0, up, 0))
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func display_name() -> String:
	return DISPLAY_NAME


func can_be_hit() -> bool:
	return super.can_be_hit() and not _under


func _think(hero: Hero, delta: float) -> void:
	if not _started:
		_started = true
		Sfx.play(roar_sound)
		Sfx.play("splash", 0.9, 0.7)
		Game.shake(0.5)
		_brain()
	if not _enraged and health < max_health * 0.5:
		_enraged = true
		move_speed *= 1.3
		Sfx.play("splash", 1.0, 0.8)
		phase_two(WATER, "riptide", "Riptide")
		if _staff_glow:
			_staff_glow.create_tween().tween_property(_staff_glow, "scale", Vector3.ONE * 1.6, 0.4)
	visual.position.y = -DEPTH * _depth
	if _under:
		return
	if randf() < delta * 3.0:
		Fx.magic(center() + Vector3(randf_range(-0.8, 0.8), randf_range(-0.6, 1.2), randf_range(-0.8, 0.8)), WATER, 2)
	if _busy:
		return
	# It keeps a middle distance: close enough to reach, far enough to shoot.
	var to := hero.global_position - global_position
	if to.length() > 5.0:
		walk(to, delta)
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
		var moves := ["spray", "wave", "dive", "spray"]
		if bags % 2 == 0:   # every other round of moves, about as often as before
			moves.append("call")
		if _enraged:
			moves.append("riptide")   # phase 2's own move
		if returning():
			moves.append("encore")   # Geyser Chase (version 238)
		var m := next_move(moves)
		if _bag.is_empty():
			bags += 1
		await act_begin(m, false)   # (v684, review of 662 fix 6: a body wind-up before every move, its own pose)
		if not _alive():
			break
		match m:
			"spray": await _spray()
			"wave": await _wave()
			"dive": await _dive()
			"call":
				await _call()
			"riptide": await _riptide()
			"encore": await _geyser_chase()
		_busy = false
		await _wait((0.9 if _enraged else 1.4) - ACT_PACE)


## Phase 2: a wave sweeps the room, and the Tidecaller fires its fans while you are still
## dodging it.
func _riptide() -> void:
	await _wave()
	if _alive():
		await _spray()


## Version 238, the returning Tidecaller's own attack: it raises its staff and geysers chase
## the hero. Every third of a second a circle opens where the hero stands, and bursts a moment
## later: keep moving and never double back.
const GEYSER_R := 1.25
func _geyser_chase() -> void:
	face((Game.hero.global_position - global_position) if Game.hero else Vector3.FORWARD, 30.0, 0.1)
	visual.attack(true)
	Sfx.play("splash", 0.9, 0.7)
	Fx.magic(center() + Vector3.UP * 1.0, WATER, 24)
	await _wait(0.3)
	var n := 12 if _enraged else 9
	for i in n:
		var hero := Game.hero
		if not _alive() or hero == null:
			return
		var spot: Vector3 = Room.current.resolve_move(hero.global_position, Vector3.ZERO, 0.6) if Room.current else hero.global_position
		track(Telegraph.circle(spot, GEYSER_R, 0.8, func(): _geyser(spot), 0.3 if i % 3 == 0 else 0.0))
		await _wait(0.32)
	await _wait(1.0)


func _geyser(at: Vector3) -> void:
	Sfx.play("splash", 0.55, randf_range(0.9, 1.15))
	Fx.magic(at + Vector3.UP * 0.6, WATER, 26)
	Fx.shockwave(at, WATER, GEYSER_R + 0.3)
	var hero := Game.hero
	if hero == null or dead:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < GEYSER_R + hero.radius * 0.5:
		Game.hit_source = DISPLAY_NAME
		hero.take_damage(14.0, d, 8.0)


## Fans of water bolts aimed at the hero.
func _spray() -> void:
	var fans := 4 if _enraged else 3
	var count := 7 if _enraged else 5
	for f in fans:
		if not _alive() or Game.hero == null:
			return
		var d := Game.hero.global_position - global_position
		d.y = 0.0
		d = d.normalized()
		face(d, 30.0, 0.1)
		visual.attack(true)
		var spread := deg_to_rad(52.0)
		for i in count:
			var dir := d.rotated(Vector3.UP, -spread * 0.5 + spread * i / (count - 1))
			Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.4 + dir * 1.3, dir, 10.0, 8.0, SHOT, 0.3, DISPLAY_NAME, "trident")
		Sfx.play("shoot", 0.8, 0.8)
		Sfx.play("splash", 0.3, 1.4)
		await _wait(0.5)
	await _wait(0.5)


## The whole room is warned except one lane; then a wave sweeps from the far wall to the near
## one. Its lane is never right against a wall, and never where the hero already stands
## (so they have to move).
func _wave() -> void:
	var hero := Game.hero
	if hero == null:
		return
	if not visual.play_named("Spellcast_Raise"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.5, 0.8)
	var gap := 2.0 if _enraged else 2.6
	var wind := 1.15 if _enraged else 1.45
	var w := Room.HALF_W
	var lane := randf_range(-w + gap, w - gap)
	if absf(lane - hero.global_position.x) < gap:
		lane = clampf(lane + signf(lane - hero.global_position.x + 0.01) * gap * 1.5, -w + gap, w - gap)
	var far := -Room.HALF_L
	var left := (lane - gap * 0.5) + w
	var right := w - (lane + gap * 0.5)
	if left > 0.1:
		track(Telegraph.line(Vector3(-w + left * 0.5, 0, far), Vector3.BACK, Room.HALF_L * 2.0, left, wind, Callable()))
	if right > 0.1:
		track(Telegraph.line(Vector3(w - right * 0.5, 0, far), Vector3.BACK, Room.HALF_L * 2.0, right, wind, Callable()))
	await _wait(wind)
	if not _alive():
		return
	await _sweep(lane, gap)
	await _wait(0.4)


## The wave itself: two walls of foam with the lane between them, rolling towards the camera.
func _sweep(lane: float, gap: float) -> void:
	var w := Room.HALF_W
	var parent: Node = Room.current if Room.current else Game.world
	var wave := Node3D.new()
	parent.add_child(wave)
	var foam := _foam_material()
	for side: float in [-1.0, 1.0]:
		var inner := lane + side * gap * 0.5
		var outer := side * w
		var width := absf(outer - inner)
		if width < 0.1:
			continue
		# (19t glitch hunt: "the wave's foam is a flat pale slab from above, blocky streaks":
		# a rolling tube of water now, round from every side, its crest catching the light.)
		var mi := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.62
		tube.bottom_radius = 0.62
		tube.height = width
		tube.radial_segments = 20
		tube.rings = maxi(4, int(width * 5.0))
		mi.mesh = _lumpy(tube, side)
		mi.material_override = foam
		mi.rotation.z = PI / 2.0
		mi.scale = Vector3(1.05, 1.0, 0.62)   # (taller than deep, as a wave's face is)
		mi.position = Vector3((inner + outer) * 0.5, 0.62, 0)
		wave.add_child(mi)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Version 698 (12-critic review of 686, fix 3: "the Tidecaller's moving foam walls are
		# pale cyan with no danger edge"; "every moving harmful body carries the pink edge"):
		# the pink danger edge over each wall, and the pink line round its foot on the floor.
		ShotLook.mark_danger(mi)
		var ol := ShotLook.danger_outline(wave, Vector2(width, 0.9), false, 0.12)
		ol.position.x = (inner + outer) * 0.5
		ShotLook.danger_outline_set(ol, 1.0)
	Sfx.play("splash", 1.0, 0.6)
	Game.shake(0.25)
	var speed := 11.0 if _enraged else 9.0
	var z := -Room.HALF_L
	var hit := false
	var spray := 0.0
	while z < Room.HALF_L + 0.5:
		if not _alive():
			break
		var dt := GameClock.step(get_process_delta_time())
		z += speed * dt
		wave.global_position = Vector3(0, 0, z)
		spray -= dt
		if spray <= 0.0:
			spray = 0.08
			var x := randf_range(-w, w)
			if absf(x - lane) > gap * 0.5:
				Fx.magic(Vector3(x, 1.2, z), WATER, 3)
		var hero := Game.hero
		if not hit and hero and absf(hero.global_position.z - z) < 0.35 + hero.radius \
				and absf(hero.global_position.x - lane) > gap * 0.5 - hero.radius * 0.5:
			if hero.can_be_hit():
				hit = true
				Game.hit_source = DISPLAY_NAME
				hero.take_damage(16.0, Vector3.BACK, 11.0)
		await frame()
	wave.queue_free()


## (19t) The tube swells and dips along its length, so the wave reads as heaped water, not a
## glass bar (the danger edge follows the same shape, as it is the same mesh).
static func _lumpy(tube: CylinderMesh, seed: float) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tube.get_mesh_arrays())
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(am, 0)
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		var k := 1.0 + 0.2 * sin(v.y * 2.7 + seed * 1.3) + 0.12 * sin(v.y * 6.1 + seed)
		mdt.set_vertex(i, Vector3(v.x * k, v.y, v.z * k))
	am.clear_surfaces()
	mdt.commit_to_surface(am)
	return am


static var _foam: ShaderMaterial

## Running white water: streaks rolling over the top of the wave.
static func _foam_material() -> ShaderMaterial:
	if _foam:
		return _foam
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 col : source_color = vec4(0.45, 0.95, 0.9, 1.0);
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// (19t glitch hunt: the streaks were cut into hard lanes, floor(x * 6), blocky from above;
	// smooth flowing water now, rolling over the crest, brightest at the tube's rim.)
	float flow = sin(wp.x * 4.3 + sin(wp.x * 1.3 + TIME * 0.7) * 2.2 + wp.y * 3.0 - TIME * 5.5)
			* 0.5 + 0.5;
	float flow2 = sin(wp.x * 9.1 - wp.y * 5.0 + wp.z * 3.0 - TIME * 8.0 + sin(wp.x * 2.3) * 1.5)
			* 0.5 + 0.5;
	float foam = smoothstep(0.55, 0.95, flow * 0.6 + flow2 * 0.5);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float top = smoothstep(0.7, 1.2, wp.y);
	ALBEDO = mix(col.rgb, vec3(0.9, 1.0, 1.0), 0.45 * foam * top) * (0.14 + 0.32 * foam + 0.42 * rim + 0.16 * top);
}
"""
	_foam = ShaderMaterial.new()
	_foam.shader = sh
	return _foam


## Sinks out of reach, swims at the hero as a big ripple, then bursts up where the circle
## shows, throwing a ring of water bolts.
func _dive() -> void:
	Sfx.play("splash", 0.9, 0.7)
	Fx.magic(global_position + Vector3.UP * 0.5, WATER, 30)
	Fx.shockwave(global_position, WATER, 3.0)
	var tw := create_tween()
	tw.tween_property(self, "_depth", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.55)
	if not _alive():
		return
	_under = true
	contact_damage = 0.0
	visual.visible = false
	var t := 0.0
	var ripple := 0.0
	while t < 1.5:
		if not _alive() or Game.hero == null:
			_surface()
			return
		var dt := GameClock.step(get_process_delta_time())
		var to := Game.hero.global_position - global_position
		to.y = 0.0
		if to.length() > 0.6:
			move_by(to.normalized() * 6.0 * dt, dt)
		ripple -= dt
		if ripple <= 0.0:
			ripple = 0.16
			Fx.shockwave(global_position, WATER, 1.8)
			Fx.magic(global_position + Vector3.UP * 0.2, WATER, 4)
		await frame()
		t += dt
	var at := global_position
	var r := 2.3
	var source := DISPLAY_NAME
	track(Telegraph.circle(at, r, 0.75 if _enraged else 0.9, func(): _erupt(at, r, source)))
	await _wait(0.75 if _enraged else 0.9)
	if not _alive():
		_surface()
		return
	# The ring of bolts, after the eruption.
	var count := 16 if _enraged else 12
	var turn := randf() * TAU
	for i in count:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / count)
		Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.0 + dir * 1.4, dir, 10.0, 6.0, SHOT, 0.32, DISPLAY_NAME, "trident")
	Sfx.play("shoot", 0.8, 0.7)
	await _wait(0.9)


func _surface() -> void:
	_under = false
	_depth = 0.0
	contact_damage = 16.0
	if is_instance_valid(visual):
		visual.visible = true
		visual.position.y = 0.0


func _erupt(at: Vector3, r: float, source: String) -> void:
	_surface()
	visual.attack(true)
	Game.shake(0.45)
	Sfx.play("splash", 1.0, 0.75)
	Sfx.play("boom", 0.6, 0.8)
	Fx.shockwave(at, WATER, r)
	Fx.magic(at + Vector3.UP * 0.6, WATER, 40)
	var hero := Game.hero
	if hero == null or not _alive():
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = source
		hero.take_damage(18.0, d, 12.0)


## Drowned Skeletons climb out beside it.
func _call() -> void:
	if not visual.play_named("Spellcast_Summon"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.6)
	Sfx.play("splash", 0.8)
	var n := 2 if _enraged else 1
	for i in n:
		if Game.alive_enemies >= 3:   # itself and at most two Drowned Skeletons
			break
		var off := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n + randf_range(-0.3, 0.3)) * 3.2
		var spot := Room.current.resolve_move(global_position + off, Vector3.ZERO, 0.4)
		Fx.shockwave(spot, WATER, 1.4)
		Game.spawn_enemy("d", spot)
	await _wait(1.0)


func _on_death() -> void:
	_surface()
	Sfx.play(roar_sound, 0.8)
	Sfx.play("splash", 1.0, 0.6)
	Game.hit_stop(0.25)
	Game.shake(0.8)
	if _staff_glow:
		_staff_glow.create_tween().tween_property(_staff_glow, "scale", Vector3.ZERO, 0.6)
	Fx.magic(center(), WATER, 50)
	Fx.shockwave(global_position, WATER, 5.0)
	for i in 4:
		Fx.bones(global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	super._on_death()


## Version 685 (12-critic review of 662, fix 6: "phase two is the same crown of shards on
## seven bosses"): in phase two a great wave rises over its back and stays there, rolling,
## its white crests curling forward over its head and spray falling off them: the sea
## standing up behind it.
func _own_phase_two(col: Color) -> bool:
	var hk := _p2_back(0.5)
	if hk.is_empty():
		return false
	var k: float = hk[1]
	var crest := Node3D.new()
	(hk[0] as Node3D).add_child(crest)
	# (Dec 20 look-over, outside critic: "the boss is mostly hidden behind the wave". Further
	# back and a fifth smaller, so its face shows in front of the curl.)
	crest.position = Vector3(0, 0.3 * k, -1.0 * k)
	crest.rotation.x = -0.3
	var wave := Node3D.new()   # (the reveal tweens the crest's own scale back to 1)
	crest.add_child(wave)
	wave.scale = Vector3.ONE * 0.8
	var foam := _p2_solid(Color(0.95, 1.0, 1.0))
	_p2_glow(wave, Vector3(0, 1.3 * k, -0.15 * k), Vector2(4.0, 2.6) * k, Color(col, 0.42))
	# Boss photo shoot (Dec 16 2026): one smooth curling wall of water. v686 built the wave
	# from fifteen columns of boxes, which read from the game's camera as a stack of blue
	# cubes. Now it is one swept sheet with thickness (deep blue at its foot, bright at the
	# top, white where it curls over), lit and glinting, with a rolling lip of foam.
	var sheet := MeshInstance3D.new()
	sheet.mesh = _wave_mesh(k)
	var wm := _p2_solid(Color.WHITE, 0.75)
	wm.vertex_color_use_as_albedo = true
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wm.emission = col.lerp(Color(0.2, 0.6, 0.9), 0.5) * 0.22
	sheet.material_override = wm
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.add_child(sheet)
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 12
	sm.rings = 6
	for p in _wave_lip:
		var lip := MeshInstance3D.new()
		lip.mesh = sm
		lip.material_override = foam
		lip.position = p
		lip.scale = Vector3(0.34, 0.17, 0.28) * k   # (Dec 20: flatter, foam, not white balls)
		lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.add_child(lip)
	var swell := crest.create_tween().set_loops()
	swell.tween_property(sheet, "scale", Vector3(1.0, 1.06, 1.04), 0.7).set_trans(Tween.TRANS_SINE)
	swell.tween_property(sheet, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_SINE)
	_p2_motes(wave, Vector3(0, 1.9 * k, 0.4 * k), Color(0.85, 1.0, 1.0), 14, Vector3(0, -0.4, 0.7), 0.11, 6.0)
	_p2_reveal(crest, col)
	return true


var _wave_lip: Array = []   # (where the foam rides on the wave's curled edge)

## The phase-2 wave (boss photo shoot, Dec 16 2026): a crescent wall of water `k` units big,
## low at its ends and high in the middle, that rises behind the Tidecaller and curls forward
## over its head. A sheet with a front and a back, coloured from deep blue at the foot to
## white foam at the lip; `_wave_lip` gets the points along the curled edge.
func _wave_mesh(k: float) -> ArrayMesh:
	var cols := 25
	var steps := 16
	var half := 1.9 * k
	_wave_lip.clear()
	var front: Array = []   # [cols][steps+1] of [pos, normal, colour]
	for c in cols:
		var u := (float(c) - float(cols - 1) * 0.5) / (float(cols - 1) * 0.5)
		var h := (0.85 + 1.35 * (1.0 - u * u)) * k
		var basis := Basis(Vector3.UP, -u * 0.55)
		var base := Vector3(u * half, 0, 0.55 * k * u * u)
		var row: Array = []
		var y := 0.0
		var z := 0.0
		var ln := 1.3 * h / float(steps)
		for i in steps + 1:
			var t := float(i) / float(steps)
			var a := 0.12 + 2.1 * pow(t, 2.2)   # (from upright to curled over, forward)
			var th := (0.3 - 0.18 * t) * k * (0.6 + 0.4 * (1.0 - u * u))
			var nrm := Vector3(0, -sin(a), cos(a))
			var col := Color(0.05, 0.28, 0.55).lerp(Color(0.2, 0.72, 0.95), smoothstep(0.0, 0.6, t)).lerp(Color(0.9, 0.98, 1.0), smoothstep(0.72, 1.0, t))
			row.append([base + basis * Vector3(0, y, z), basis * nrm, th, col])
			if i == steps and c % 2 == 0:
				_wave_lip.append(base + basis * Vector3(0, y, z))
			y += cos(a) * ln
			z += sin(a) * ln
		front.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.0, -1.0]:
		for c in cols - 1:
			for i in steps:
				var quad := [front[c][i], front[c + 1][i], front[c + 1][i + 1], front[c][i + 1]]
				var pts: Array = []
				for q in quad:
					pts.append([(q[0] as Vector3) + (q[1] as Vector3) * float(q[2]) * 0.5 * side, (q[1] as Vector3) * side, (q[3] as Color).darkened(0.0 if side > 0.0 else 0.25)])
				var order := [0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]
				for j in order:
					st.set_color(pts[j][2])
					st.set_normal(pts[j][1])
					st.add_vertex(pts[j][0])
	return st.commit()

