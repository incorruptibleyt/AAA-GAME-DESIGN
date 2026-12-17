class_name SkeletonKing
extends Enemy
## The boss at the end of the floor. Five attacks in a shuffled order, each with a clear
## warning; below half health it gets faster and adds the Royal Rush (three charges and a ring).
## Hard-pass fix 4b: his own blow, the Royal Sweep (a wedge his greatsword swings through).

const DISPLAY_NAME := "The Skeleton King"
const KEEP_X := 3.4

const SWORD := "res://art/original/king/king_sword.glb"   # (Dec 17 remake: the sculpted sword of the phase-2 fan)
var _enraged := false
var _started := false
var _busy := false
## How high the body is in the air (the King's Leap); _think puts it there each frame.
var _hop := 0.0


func _setup() -> void:
	is_boss = true
	act_poses = {"ring": ["2H_Melee_Attack_Chop", 0.36], "charge": ["1H_Melee_Attack_Stab", 0.3], "meteors": ["Spellcast_Summon", 0.45], "summon": ["Spellcast_Raise", 0.55], "rush": ["Taunt", 0.4], "encore": ["Jump_Start", 0.6], "sweep": ["2H_Melee_Attack_Slice", 0.22]}   # (v684, review of 662 fix 6: its own wind-up per move: sword hauled up for the ring, a crouch for the leap)
	act_col = Color(1.0, 0.3, 0.18)
	roar_sound = "roar_king"
	init_health(750.0)
	drop_chance = 0.0
	move_speed = 1.8
	contact_damage = 18.0
	radius = 1.15
	center_height = 2.3   # (v405: he is taller now; the camera keeps his head under the top bar)
	knockback_scale = 0.08
	var key := Art.SKELETON_GOLEM if Art.has_model(Art.SKELETON_GOLEM) else Art.SKELETON_WARRIOR
	var look := bones(key, 5.2 if KingModel.use_ai() else 4.7, Color(1.0, 0.25, 0.15))   # (v405: 4.0; he was barely bigger than the hero) (Dec 17 King remake: a tenth bigger again, the boss of bosses; his radius, so his hit area, stays)
	look.crown = not KingModel.available()   # (art overhaul: the modelled crown is part of KingModel)
	look.horns = true
	# Version 405 (re-review of v400, fix 5): he was the brute grown big with a crown (the
	# brute's axe and shield). His own greatsword now (BossBodies._king), held high, and a
	# tall crown, so his outline from above is a king's.
	look.hide = ["Skeleton_Warrior_Helmet", "Skeleton_Warrior_Eyes"]   # (the brute's horned helmet: the crown alone on his skull)
	look.crown_y = 0.92
	look.crown_s = 0.85
	look.crown_tall = 1.6
	look.attack_anim = "2H_Melee_Attack_Chop"
	look.shape = {"scale": {"chest": Vector3(1.35, 1.1, 1.2), "head": 0.9, "upperarm.l": 1.25, "upperarm.r": 1.25, "upperleg.l": 0.9, "upperleg.r": 0.9}}   # (v348: a broad king)
	look.parts = "king"
	if KingModel.use_ai():   # (art overhaul: the sculpt brings its own crown and bulk)
		look.horns = false
		look.erase("shape")
	make_visual(look)


## (King remake, Dec 17: his raised greatsword and crown made head_top() so high that the
## phase-2 cracks ran over his skull; they fade out by his chin now, from his sculpt's own height.)
func crack_face_y() -> float:
	if visual:
		for mi in visual.find_children("KingAI*", "MeshInstance3D", true, false):
			var box := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			return maxf(box.end.y - global_position.y, 0.5) * 0.86
	return head_top()


func display_name() -> String:
	return DISPLAY_NAME


func _think(hero: Hero, delta: float) -> void:
	visual.position.y = _hop
	if not _started:
		_started = true
		Sfx.play(roar_sound)
		KingJaw.shout(self, 1.1)
		Game.shake(0.5)
		_brain()
	if not _enraged and health < max_health * 0.5:
		_enraged = true
		move_speed *= 1.35
		phase_two(Color(1, 0.3, 0.2), "rush", "Royal Rush")
	if not _busy:
		# (v405: he walks back toward the middle, never far to the side, where the camera
		# lost half of him off the screen's edge)
		var goal := hero.global_position
		goal.x = clampf(goal.x, -KEEP_X, KEEP_X)
		var to := goal - global_position
		if to.length() > 2.5:
			walk(to, delta)
		else:
			stand(delta)


func _wait(seconds: float) -> void:
	await GameClock.wait(self, seconds)   # (hard-pass fix 1a: game time, like the hero)


func _alive() -> bool:
	return is_instance_valid(self) and not dead and Game.state == Game.State.PLAYING


func _brain() -> void:
	await _wait(1.2)
	encore_first()
	while _alive():
		await roar_done()
		if not _alive():
			break
		_busy = true
		var moves := ["ring", "charge", "meteors", "summon", "sweep"]
		if _enraged:
			moves.append("rush")   # phase 2's own move
		if returning():
			moves.append("encore")   # King's Leap (version 238)
		var pick := next_move(moves)
		await act_begin(pick, false)   # (v684, review of 662 fix 6: a body wind-up before every move, its own pose)
		if not _alive():
			break
		match pick:
			"ring": await _bone_ring()
			"charge": await _charge()
			"meteors": await _meteors()
			"summon": await _summon()
			"rush": await _royal_rush()
			"encore": await _kings_leap()
			"sweep": await _royal_sweep()
		_busy = false
		await _wait((1.0 if _enraged else 1.6) - ACT_PACE)


func _bone_ring() -> void:
	visual.attack(true)
	Fx.magic(center(), Color(1, 0.3, 0.2), 20)
	await _wait(0.6)
	var waves := 4 if _enraged else 3
	var count := 20 if _enraged else 16
	for w in waves:
		if not _alive():
			return
		var offset := w * (PI / count)
		for i in count:
			var d := Vector3.FORWARD.rotated(Vector3.UP, offset + i * TAU / count)
			Projectile.fire(Team.UNDEAD, global_position + Vector3.UP + d * 1.1, d, 12.0, 6.5, Color(1, 0.35, 0.25), 0.28, DISPLAY_NAME, "crown")
		Sfx.play("shoot", 0.8)
		await _wait(0.45)


## Phase 2: three charges back to back, each aimed again, the last one ending in a ring.
## In the tutorial (version 121) it is two slower charges and no ring, so a new player
## sees the idea without being overwhelmed.
## Version 149 (difficulty review, fix 5): every King fight shows this move since version
## 147, and the King lands the most final blows. A longer breath between charges (0.35 s,
## was 0.15) means the dash (1.1 s to recharge) is always back for the next one, and each
## charge in the Rush hits for 20 (a single charge still hits for 24).
const RUSH_REST := 0.35
const RUSH_HIT := 20.0
func _royal_rush() -> void:
	Sfx.play(roar_sound, 0.7)
	KingJaw.shout(self, 1.1)
	var tutorial: bool = Game.first_run and Game.floor_num == 1
	for i in (2 if tutorial else 3):
		if not _alive():
			return
		await _charge(0.8 if tutorial else 0.55, 0.45 if tutorial else RUSH_REST, RUSH_HIT)
	if _alive() and not tutorial:
		await _bone_ring_once()


## One quick ring of bones (the end of the Royal Rush).
func _bone_ring_once() -> void:
	var count := 18
	for i in count:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / count)
		Projectile.fire(Team.UNDEAD, global_position + Vector3.UP + d * 1.1, d, 12.0, 6.5, Color(1, 0.35, 0.25), 0.28, DISPLAY_NAME, "crown")
	Sfx.play("shoot", 0.8)
	await _wait(0.6)


func _charge(wind_time := -1.0, rest := 0.7, hit := 24.0) -> void:
	var hero := Game.hero
	if hero == null:
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	d = d.normalized()
	var wind := wind_time if wind_time > 0.0 else (0.6 if _enraged else 0.85)
	track(Telegraph.line(global_position, d, 11.0, radius * 2.2, wind, Callable()))
	var t := 0.0
	while t < wind:
		if not _alive():
			return
		face(d, 20.0, GameClock.step(get_process_delta_time()))
		await frame()
		t += GameClock.step(get_process_delta_time())
	visual.attack()
	contact_damage = hit   # 24 (was 28): on floor 5 one rush took 45% of a Mage's health
	t = 0.0
	while t < 0.6:
		if not _alive():
			contact_damage = 18.0   # a pause mid-rush must not leave the charge's touch damage on
			return
		var dt := GameClock.step(get_process_delta_time())
		move_by(d * 17.0 * dt, dt)
		await frame()
		t += dt
	contact_damage = 18.0
	Game.shake(0.3)
	Fx.dust(global_position, 25)
	await _wait(rest)


func _meteors() -> void:
	var hero := Game.hero
	if hero == null:
		return
	visual.attack(true)
	var n := 4 if _enraged else 3
	var source := kind_name()   # reported as the King's damage, not a skeleton mage's
	for i in n:
		if not _alive():
			return
		var spot := hero.global_position
		if i > 0:
			spot += Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		spot = Room.current.resolve_move(spot, Vector3.ZERO, 0.5)
		track(Telegraph.circle(spot, 1.9, 1.1, func(): SkeletonMage.explode(spot, 1.9, 20.0, source)))
		await _wait(0.25)
	await _wait(0.9)


func _summon() -> void:
	visual.attack(true)
	Sfx.play(roar_sound, 0.6)
	KingJaw.shout(self, 1.1)
	var n := 4 if _enraged else 2
	for i in n:
		if Game.alive_enemies >= 7:
			break
		var off := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n + randf_range(-0.3, 0.3)) * 3.0
		var spot := Room.current.resolve_move(global_position + off, Vector3.ZERO, 0.4)
		Game.spawn_enemy("m", spot)
	await _wait(1.0)


## Hard-pass fix 4b, the King's own blow: the Royal Sweep. His other moves were shared (a ring
## of shots, a charge, meteors, raising the dead); this one is a swordsman's. He hauls his
## greatsword back over one shoulder and a wide wedge in front of him fills, sweeping across
## the way the sword will go; then he swings it round through the whole wedge. Out of reach or
## behind him is safe. Angry, he swings on round: the wedge behind him fills, and the
## backswing comes the other way.
const SWEEP_R := 5.2
const SWEEP_HALF := 1.4   # (80 degrees either side: a wedge of 160)
const SWEEP_HIT := 22.0
func _royal_sweep() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var aim := hero.global_position - global_position
	aim.y = 0.0
	aim = aim.normalized() if aim.length_squared() > 0.01 else Vector3.FORWARD
	var way := 1.0 if randf() < 0.5 else -1.0
	var tutorial: bool = Game.first_run and Game.floor_num == 1
	var warn := 1.25 if tutorial else (0.85 if _enraged else 1.05)
	KingJaw.shout(self, 0.8)
	track(Telegraph.arc(global_position, aim, SWEEP_R, SWEEP_HALF, warn, _sweep_blow.bind(aim, SWEEP_HALF, way), way))
	await _sweep_hold(aim.rotated(Vector3.UP, SWEEP_HALF * way * 0.75), warn)
	if not _alive():
		return
	if _enraged and not tutorial:
		# the backswing: round through the wedge behind him, the other way
		var back := -aim
		var bwarn := 0.7
		track(Telegraph.arc(global_position, back, SWEEP_R, PI - SWEEP_HALF + 0.12, bwarn, _sweep_blow.bind(back, PI - SWEEP_HALF + 0.12, -way), -way, 0.4))
		await _sweep_hold(back, bwarn, true)
		if not _alive():
			return
	await _wait(0.7)


## He stands with the sword drawn back, his body wound round toward where the swing starts
## (`aim`), until the wedge fills. `turned`: the backswing (he keeps facing where the first
## blow ended).
func _sweep_hold(aim: Vector3, seconds: float, turned := false) -> void:
	var t := 0.0
	while t < seconds + 0.05:
		if not _alive():
			return
		var dt := GameClock.step(get_process_delta_time())
		if not turned:
			face(aim, 20.0, dt)
		await frame()
		t += dt


## The blow lands: the sword goes round through the wedge (his body turns with it), a bright
## arc of the blade's path is left on the floor, and anyone in the wedge is hit.
func _sweep_blow(aim: Vector3, half: float, way: float) -> void:
	if dead:
		return
	if not visual.play_named("2H_Melee_Attack_Spin"):
		visual.attack()
	var a0 := atan2(-aim.x, -aim.z)
	var tw := create_tween()
	rotation.y = a0 + half * way
	tw.tween_property(self, "rotation:y", a0 - half * way, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play("swing", 1.0, 0.6)
	Sfx.play("slam", 0.5, 1.3)
	Game.shake(0.35)
	_sweep_trail(aim, half, way)
	for i in 7:
		var d := aim.rotated(Vector3.UP, (float(i) / 6.0 - 0.5) * 2.0 * half * 0.9)
		Fx.dust(global_position + d * SWEEP_R * 0.8, 4)
	var hero := Game.hero
	if hero == null or hero.dead:
		return
	var p := hero.global_position - global_position
	p.y = 0.0
	var reach := p.length()
	if reach > SWEEP_R + hero.radius * 0.5:
		return
	if reach > 0.8 and absf(aim.signed_angle_to(p, Vector3.UP)) > half + asin(minf(1.0, hero.radius * 0.5 / reach)):
		return
	Game.hit_source = DISPLAY_NAME
	hero.take_damage(SWEEP_HIT, p, 9.0)


## The blade's path, left on the floor for a moment: a bright arc of steel and fire.
static var _trail_mat: StandardMaterial3D
func _sweep_trail(aim: Vector3, half: float, way: float) -> void:
	var parent: Node = Room.current if Room.current else Game.world
	if parent == null:
		return
	if _trail_mat == null:
		_trail_mat = StandardMaterial3D.new()
		_trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_trail_mat.vertex_color_use_as_albedo = true
		_trail_mat.no_depth_test = false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var r0 := SWEEP_R * 0.3
	var r1 := SWEEP_R * 1.02
	for i in n:
		var k0 := float(i) / n
		var k1 := float(i + 1) / n
		# (brightest where the blade ended its swing, fading back along its path)
		var c0 := Color(1.0, 0.9, 0.7, 0.25 + 0.75 * k0)
		var c1 := Color(1.0, 0.9, 0.7, 0.25 + 0.75 * k1)
		var d0 := aim.rotated(Vector3.UP, (k0 * 2.0 - 1.0) * half * way * -1.0)
		var d1 := aim.rotated(Vector3.UP, (k1 * 2.0 - 1.0) * half * way * -1.0)
		var inner := Color(1.0, 0.45, 0.2, 0.0)
		for v in [[d0 * r0, inner], [d0 * r1, c0], [d1 * r1, c1], [d0 * r0, inner], [d1 * r1, c1], [d1 * r0, inner]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
		# the blade's edge: a white-hot band along the outside of the arc
		var e0 := d0 * (r1 - 0.28)
		var e1 := d1 * (r1 - 0.28)
		var w0 := Color(1.0, 1.0, 0.95, 0.4 + 0.6 * k0)
		var w1 := Color(1.0, 1.0, 0.95, 0.4 + 0.6 * k1)
		for v in [[e0, w0], [d0 * r1, w0], [d1 * r1, w1], [e0, w0], [d1 * r1, w1], [e1, w1]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _trail_mat.duplicate()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = Vector3(global_position.x, 0.08, global_position.z)
	var m := mi.material_override as StandardMaterial3D
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.5).set_delay(0.25)
	tw.tween_callback(mi.queue_free)


## Version 238, the returning King's own attack: a circle marks where he will land, he leaps
## over everything onto it and slams, and bone spikes burst out of the floor in a cross from
## where he landed (one arm at the hero). Angry, a second cross follows, turned halfway.
const LEAP_R := 2.3
const LEAP_AIR := 0.5
const SPIKE_LEN := 9.0
const SPIKE_W := 1.0
func _kings_leap() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var spot: Vector3 = Room.current.resolve_move(hero.global_position, Vector3.ZERO, radius) if Room.current else hero.global_position
	var warn := 0.85 if _enraged else 1.05
	visual.attack(true)
	Sfx.play(roar_sound, 0.5, 1.25)
	KingJaw.shout(self, 1.1)
	track(Telegraph.circle(spot, LEAP_R, warn, Callable()))
	var from := global_position
	var t := 0.0
	while t < warn:
		if not _alive():
			_hop = 0.0
			return
		var dt := GameClock.step(get_process_delta_time())
		var k := clampf((t - (warn - LEAP_AIR)) / LEAP_AIR, 0.0, 1.0)
		if k > 0.0:
			contact_damage = 0.0   # in the air: only the landing hurts
			global_position = from.lerp(spot, k)
			_hop = sin(k * PI) * 3.2
		face(spot - from, 12.0, dt)
		await frame()
		t += dt
	global_position = spot
	_hop = 0.0
	contact_damage = 18.0
	SkeletonMage.explode(spot, LEAP_R, 22.0, DISPLAY_NAME)
	Sfx.play("slam", 0.9)
	Game.shake(0.5)
	Fx.dust(spot, 30)
	Fx.shockwave(spot, Color(1, 0.85, 0.6), LEAP_R + 1.0)
	await _wait(0.15)
	var aim := Vector3.FORWARD
	if Game.hero:
		aim = Game.hero.global_position - spot
		aim.y = 0.0
		aim = aim.normalized() if aim.length_squared() > 0.01 else Vector3.FORWARD
	for cross in (2 if _enraged else 1):
		if not _alive():
			return
		for i in 4:
			var d := aim.rotated(Vector3.UP, i * PI / 2.0 + cross * PI / 4.0)
			var o := spot + d * 0.6
			track(Telegraph.line(o, d, SPIKE_LEN, SPIKE_W, 0.65, func(): _spikes(o, d), 0.6 if i == 0 else 0.0))
		await _wait(0.4)
	await _wait(0.9)


## Bone spikes burst along a strip.
func _spikes(o: Vector3, d: Vector3) -> void:
	SkeletonKing.strike_strip(o, d, SPIKE_LEN, SPIKE_W, 16.0, DISPLAY_NAME)
	for i in 4:
		Fx.bones(o + d * (1.2 + i * 2.2))
	Sfx.play("crack", 0.35)


func _on_death() -> void:
	Sfx.play(roar_sound, 0.8)
	KingJaw.shout(self, 1.1)
	Game.hit_stop(0.25)
	Game.shake(0.8)
	for i in 4:
		Fx.bones(global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	super._on_death()


## Version 685 (12-critic review of 662, fix 6: "phase two is the same crown of shards on
## seven bosses"): in phase two a fan of seven great blades breaks open behind his back like a
## throne of swords, points up, edged in red fire and swaying: the king draws every sword he
## has.
func _own_phase_two(col: Color) -> bool:
	var hk := _p2_back(0.62)
	if hk.is_empty():
		return false
	var k: float = hk[1]
	var fan := Node3D.new()
	(hk[0] as Node3D).add_child(fan)
	fan.position = Vector3(0, 0.3 * k, -0.5 * k)
	fan.rotation.x = -0.4   # (tipped back, so the camera above sees the blades' faces)
	# Version 686 (repair): real swords, not spikes. v685's seven tapering white spikes round a
	# ring of gold guards read from the game's camera as a sunburst (the Pharaoh's crown):
	# now five flat steel blades with a bright ridge and a point, each with its own crossguard,
	# grip and pommel, spaced so the hilts stand apart.
	if ResourceLoader.exists(SWORD):
		# (King remake, Dec 17: five sculpted royal greatswords, crown guards and glowing blades,
		# in place of the flat code blades, and no flat glow card behind them.)
		var sword: PackedScene = load(SWORD)
		for i in 5:
			var t := (float(i) - 2.0) / 2.0
			var piv := Node3D.new()
			fan.add_child(piv)
			piv.rotation.z = -t * 1.0
			var s := sword.instantiate() as Node3D
			piv.add_child(s)
			s.position = Vector3(0, 1.0 * k, 0)
			s.scale = Vector3.ONE * (1.75 - 0.3 * absf(t)) * k
			for m in s.find_children("*", "GeometryInstance3D", true, false):
				(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_code_swords(fan, k, col)
	var sway := fan.create_tween().set_loops()
	sway.tween_property(fan, "rotation:z", 0.07, 1.1).set_trans(Tween.TRANS_SINE)
	sway.tween_property(fan, "rotation:z", -0.07, 1.1).set_trans(Tween.TRANS_SINE)
	_p2_reveal(fan, col)
	return true


## The fan's five flat code blades (before the sculpted sword, Dec 17 2026).
func _code_swords(fan: Node3D, k: float, col: Color) -> void:
	var ink := _p2_ink(Color(0.1, 0.02, 0.03))
	var edge := _p2_solid(col.lerp(Color(1.0, 0.55, 0.4), 0.3))
	var steel := _p2_solid(Color(0.66, 0.7, 0.8), 1.0)
	var ridge := _p2_solid(Color(0.95, 0.97, 1.0), 1.0)
	var gold := _p2_solid(Color(1.0, 0.76, 0.28), 0.8)
	var grip := _p2_solid(Color(0.32, 0.1, 0.08))
	_p2_glow(fan, Vector3(0, 1.7 * k, -0.15 * k), Vector2(3.8, 2.8) * k, Color(col, 0.45))
	for i in 5:
		var t := (float(i) - 2.0) / 2.0
		var piv := Node3D.new()
		fan.add_child(piv)
		piv.rotation.z = -t * 1.0
		var ln := (1.75 - 0.3 * absf(t)) * k   # blade, guard to point
		var g := 1.0 * k                        # the guard's distance from the fan's middle
		var pt := 0.42 * k                      # the point's length
		var mid := g + (ln - pt) * 0.5
		var bl := ln - pt
		_p2_box(piv, Vector3(0, mid, 0), Vector3(0.42 * k, bl + 0.1 * k, 0.12 * k), ink)
		var pk := BossBodies._shard(piv, Vector3(0, g + bl - 0.02 * k, 0), Vector3(0, g + ln + 0.1 * k, 0), 0.21 * k, ink, 4, 0.02)
		pk.scale.z = 0.1 * k
		_p2_box(piv, Vector3(0, mid, -0.01 * k), Vector3(0.36 * k, bl, 0.07 * k), edge)
		_p2_box(piv, Vector3(0, mid, 0.0), Vector3(0.29 * k, bl, 0.08 * k), steel)
		_p2_box(piv, Vector3(0, mid + 0.05 * k, 0.045 * k), Vector3(0.06 * k, bl - 0.1 * k, 0.02 * k), ridge)
		var ps := BossBodies._shard(piv, Vector3(0, g + bl - 0.01 * k, 0), Vector3(0, g + ln, 0), 0.145 * k, steel, 4, 0.02)
		ps.scale.z = 0.06 * k
		_p2_box(piv, Vector3(0, g - 0.02 * k, 0.02 * k), Vector3(0.62 * k, 0.12 * k, 0.16 * k), gold)
		_p2_box(piv, Vector3(0, g - 0.25 * k, 0.0), Vector3(0.1 * k, 0.36 * k, 0.1 * k), grip)
		_p2_box(piv, Vector3(0, g - 0.47 * k, 0.0), Vector3(0.18, 0.14, 0.18) * k, gold, Vector3(0, PI / 4.0, 0))
