class_name CinderColossus
extends Enemy
## The boss of the Ember Catacomb (floor 3, then every third floor), in place of the King
## or the Lich: a giant charred skeleton with two axes and a burning skull. Where the King
## fights with shots and charges, it fills the floor with fire. Every attack has a warning:
## - Eruption: circles open at you and around you, then burst and leave fire behind.
## - Burning Rush: a long line shows where it will run; the path it ran stays on fire.
## - Fire Nova: a circle around it fills, it leaps and slams, and rings of slow fireballs
##   roll out with gaps to slip through.
## - Kindle (every other round; a second rush in between): a Cinder Skeleton climbs out of
##   the floor beside it, two when it is angry. They shield it, so not too many.
## Below half health it gets angrier: faster, more of everything, and fire under its feet.

const DISPLAY_NAME := "The Cinder Colossus"
## Its fire (sparks, bursts). Its fireballs are brighter, so they stand out on the Ember floor.
const FIRE := Color(1.0, 0.5, 0.15)
const SHOT := Color(1.0, 0.78, 0.32)

var _enraged := false
var _started := false
var _busy := false
var _trail := 0.0
var _flame: MeshInstance3D


func _setup() -> void:
	is_boss = true
	act_poses = {"eruption": ["Dualwield_Melee_Attack_Chop", 0.35], "rush": ["1H_Melee_Attack_Stab", 0.3], "nova": ["Taunt", 0.4], "kindle": ["Spellcast_Summon", 0.45], "firestorm": ["Spellcast_Raise", 0.55], "encore": ["2H_Melee_Attack_Spin", 0.2]}   # (v684, review of 662 fix 6: its own wind-up per move: both fists up before the eruption, chest thrown out for the nova)
	act_col = FIRE
	roar_sound = "roar_colossus"
	init_health(540.0)
	drop_chance = 0.0
	move_speed = 1.6
	contact_damage = 18.0
	radius = 1.2
	body_extra = 0.4   # v424: its drawn body is wider than its hit circle
	center_height = 1.9
	knockback_scale = 0.06
	var look := bones(Art.SKELETON_WARRIOR, 4.3, Color(1.0, 0.65, 0.15))
	look.overlay = CinderSkeleton._charred(true)   # lighter, with a glowing rim: readable on lava
	look.accent = Color(0.5, 0.2, 0.1)
	look.horns = true
	look.weapon = "Skeleton_Axe"
	look.offhand = "Skeleton_Axe"
	look.attack_anim = "Dualwield_Melee_Attack_Chop"
	look.hide = ["Skeleton_Warrior_Cloak"]
	look.shape = {"scale": {"chest": 1.5, "head": 0.92, "upperarm.l": 1.5, "upperarm.r": 1.5, "upperleg.l": 0.72, "upperleg.r": 0.72},
		"turn": {"spine": Vector3(18, 0, 0), "head": Vector3(-16, 0, 0)}}   # (v348: an ape of a giant)
	look.parts = "magma"
	make_visual(look)
	poses = {"near": ["Dualwield_Melee_Attack_Chop", 0.35]}   # (v619: its own wind-up poses)
	_dress()
	# v434 (fix 4 of the v428 re-review): it stoops, so its face turns further up to the
	# camera than other bosses' (it showed its face in 12% of a fight, 58% at the usual turn).
	var skel := Art._find_skeleton(visual)
	if skel:
		for c in skel.get_children():
			if "max_turn" in c:
				c.max_turn = deg_to_rad(62.0)


## Black horns and a crown of fire on its skull (like its Cinder Skeletons, but bigger).
func _dress() -> void:
	var skel := Art._find_skeleton(visual)
	if skel == null or skel.find_bone("head") < 0:
		return
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	# (Art overhaul: the sculpted Colossus has its own horns, basalt mask, burning face and
	# molten heart; only the crown of fire is kept.)
	if FoeSculpt.has("cinder_colossus"):
		_flame = Fx.flame(att, Vector2(0.45, 0.65), Vector3(0, 0.3, -0.05))
		return
	var horn_mat := U.mat(Color(0.1, 0.07, 0.06), 0.6)
	for side in [-1.0, 1.0]:
		var horn := U.capsule(att, 0.07, 0.55, horn_mat, Vector3(side * 0.43, 0.9, -0.05))
		horn.rotation.z = -side * 0.6
	# (sizes here grow with the model, which is 2.5 times a Cinder Skeleton)
	_flame = Fx.flame(att, Vector2(0.45, 0.65), Vector3(0, 0.8, 0))
	# Version 387 (visual review of v383, fix 7): a face lit from inside. It was a black blob
	# from the run camera: now two slanted eyes and a mouth burn white-hot in the skull, with
	# a glow on the face, and a molten heart burns in its chest between the vents.
	# Version 475 (review of 469, fix 6): the face melted into its own lava cracks and the lava
	# floor. Now a mask of dark cooled basalt sits over the face, with the eyes and mouth
	# burning white-hot in it: a clean face on any frame.
	var mask := U.sphere(att, 0.4, U.mat(Color(0.09, 0.06, 0.06), 0.7), Vector3(0, 0.36, 0.34))
	mask.scale = Vector3(1.05, 1.0, 0.5)
	mask.set_meta("fx", true)
	for side in [-1.0, 1.0]:
		var eye := U.box(att, Vector3(0.22, 0.1, 0.08), BossBodies._m("lava_hot"), Vector3(side * 0.16, 0.46, 0.53))
		eye.rotation.z = side * 0.35
		eye.set_meta("fx", true)
	var mouth := U.box(att, Vector3(0.36, 0.08, 0.08), BossBodies._m("lava_hot"), Vector3(0, 0.2, 0.52))
	mouth.set_meta("fx", true)
	if skel.find_bone("chest") >= 0:
		var ch := BoneAttachment3D.new()
		skel.add_child(ch)
		ch.bone_name = "chest"
		var heart := U.sphere(ch, 0.26, BossBodies._m("lava_hot"), Vector3(0, 0.12, 0.42))
		heart.set_meta("fx", true)
		var shell := U.sphere(ch, 0.36, BossBodies._m("lava"), Vector3(0, 0.12, 0.38))
		shell.set_meta("fx", true)
		var hg := U.sphere(ch, 0.5, BossBodies._m("ember_glow"), Vector3(0, 0.12, 0.5))   # (v413: 0.85 read as a sun ball, not a heart)
		hg.set_meta("fx", true)


func display_name() -> String:
	return DISPLAY_NAME


func _think(hero: Hero, delta: float) -> void:
	if not _started:
		_started = true
		Sfx.play(roar_sound)
		Sfx.play("ignite", 0.8)
		Game.shake(0.5)
		_brain()
	if not _enraged and health < max_health * 0.5:
		_enraged = true
		move_speed *= 1.35
		Sfx.play("ignite", 0.9)
		phase_two(FIRE, "firestorm", "Firestorm")
		if _flame:
			_flame.create_tween().tween_property(_flame, "scale", Vector3.ONE * 1.4, 0.4)
	if randf() < delta * 3.0:
		Fx.magic(center() + Vector3(randf_range(-0.8, 0.8), randf_range(0.0, 1.5), randf_range(-0.8, 0.8)), FIRE, 2)
	if _busy:
		return
	var to := hero.global_position - global_position
	if to.length() > 3.0:
		walk(to, delta)
		# Angry, it leaves fire where it walks.
		if _enraged:
			_trail -= delta
			if _trail <= 0.0:
				_trail = 1.2
				FirePatch.spawn(global_position, 0.9, 2.5)
	else:
		stand(delta)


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
		# Kindle (calling Cinder Skeletons) at most every other bag, as before (every 8th move).
		var moves := ["eruption", "rush", "nova", "rush"]
		if bags % 2 == 0:   # every other round of moves, about as often as before
			moves.append("kindle")
		if _enraged:
			moves.append("firestorm")   # phase 2's own move
		if returning():
			moves.append("encore")   # Flame Wheel (version 238)
		var m := next_move(moves)
		if _bag.is_empty():
			bags += 1
		await act_begin(m, false)   # (v684, review of 662 fix 6: a body wind-up before every move, its own pose)
		if not _alive():
			break
		match m:
			"eruption": await _eruption()
			"rush": await _rush()
			"nova": await _nova()
			"kindle":
				await _kindle()
			"firestorm": await _firestorm()
			"encore": await _flame_wheel()
		_busy = false
		await _wait((1.0 if _enraged else 1.6) - ACT_PACE)


## Phase 2: the floor erupts, and the Colossus rushes through it before the fire dies,
## ending in a nova.
func _firestorm() -> void:
	await _eruption()
	if _alive():
		await _rush()
	if _alive():
		await _nova()


## Circles at the hero and around them that burst into lingering fire.
func _eruption() -> void:
	var hero := Game.hero
	if hero == null:
		return
	if not visual.play_named("Spellcast_Raise"):
		visual.attack(true)
	Sfx.play("ignite", 0.7)
	var n := 6 if _enraged else 4
	var source := kind_name()
	for i in n:
		if not _alive() or Game.hero == null:
			return
		var spot := Game.hero.global_position
		if i > 0:
			spot += Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5))
		spot = Room.current.resolve_move(spot, Vector3.ZERO, 0.5)
		track(Telegraph.circle(spot, 1.7, 1.1, func(): _burst(spot, 1.7, 18.0, source)))
		await _wait(0.3)
	await _wait(1.0)


static func _burst(spot: Vector3, r: float, dmg: float, source: String) -> void:
	Fx.magic(spot + Vector3.UP * 0.3, FIRE, 30)
	Fx.shockwave(spot, FIRE, r)
	Sfx.play("boom", 0.7)
	Game.shake(0.15)
	FirePatch.spawn(spot, r * 0.65, 3.0)
	var hero := Game.hero
	if hero == null:
		return
	var d := hero.global_position - spot
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = source
		hero.take_damage(dmg, d, 8.0)


## A long run at the hero that leaves its path on fire.
func _rush() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	d = d.normalized()
	var wind := 0.65 if _enraged else 0.9
	track(Telegraph.line(global_position, d, 12.0, radius * 2.2, wind, Callable()))
	Sfx.play(roar_sound, 0.5)
	var t := 0.0
	while t < wind:
		if not _alive():
			return
		face(d, 20.0, GameClock.step(get_process_delta_time()))
		await frame()
		t += GameClock.step(get_process_delta_time())
	visual.attack()
	contact_damage = 22.0
	t = 0.0
	var drop := 0.0
	while t < 0.75:
		if not _alive():
			contact_damage = 18.0   # a pause mid-rush must not leave the rush's touch damage on
			return
		var dt := GameClock.step(get_process_delta_time())
		move_by(d * 15.0 * dt, dt)
		drop -= dt
		if drop <= 0.0:
			drop = 0.11
			FirePatch.spawn(global_position, 0.85, 3.5 if _enraged else 2.5)
		await frame()
		t += dt
	contact_damage = 18.0
	Game.shake(0.3)
	Fx.dust(global_position, 25)
	await _wait(0.7)


## Version 238, the returning Colossus's own attack: it plants its axes and two arms of fire
## (three when angry) wheel round it like the hands of a clock, each a run of strips that
## fill one after another. Stand further out than the arms reach, or dash through an arm
## (the Grave Dash can't be hurt) into the ground it has already burned.
const WHEEL_LEN := 6.5
const WHEEL_W := 1.3
const WHEEL_STEPS := 14
func _flame_wheel() -> void:
	var source := kind_name()
	var here := global_position
	visual.attack(true)
	Sfx.play(roar_sound, 0.6, 0.9)
	Fx.shockwave(here, FIRE, WHEEL_LEN)
	await _wait(0.3)
	var arms := 3 if _enraged else 2
	var length := WHEEL_LEN + (0.8 if _enraged else 0.0)
	var start := randf() * TAU
	if Game.hero:
		var to := Game.hero.global_position - here
		start = atan2(-to.x, -to.z) + PI / 2.0   # the first strips land beside the hero, not on them
	var way := 1.0 if randf() < 0.5 else -1.0
	var step := TAU / arms / WHEEL_STEPS
	for k in WHEEL_STEPS:
		if not _alive():
			return
		for a in arms:
			var d := Vector3.FORWARD.rotated(Vector3.UP, start + way * k * step + a * TAU / arms)
			var o := here + d * 0.8
			track(Telegraph.line(o, d, length, WHEEL_W, 0.75, func(): _wheel_burn(o, d, length, source), 0.5 if k == 0 and a == 0 else 0.0))
		if k % 3 == 0:
			Sfx.play("ignite", 0.35)
		await _wait(0.13)
	await _wait(1.1)


func _wheel_burn(o: Vector3, d: Vector3, length: float, source: String) -> void:
	CinderColossus.strike_strip(o, d, length, WHEEL_W, 14.0, source)
	for i in 3:
		Fx.impact(o + d * (1.2 + i * length / 3.0) + Vector3.UP * 0.3, FIRE, 0.8)


## A circle fills around it, it slams the floor, and rings of slow fireballs roll outward.
func _nova() -> void:
	var source := kind_name()
	var here := global_position
	var r := 3.2
	track(Telegraph.circle(here, r, 0.95, func(): _slam(here, r, source)))
	if not visual.play_named("2H_Melee_Attack_Chop"):   # (v620, review of 609 fix 3: "its lunge pitches the clock face into the floor so you see a hat": an upright overhead blow, the face to the camera, not a diving jump chop)
		visual.attack()
	await _wait(1.0)
	var waves := 3 if _enraged else 2
	var count := 18 if _enraged else 14
	for w in waves:
		if not _alive():
			return
		var offset := w * (PI / count) + randf() * 0.3
		for i in count:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, offset + i * TAU / count)
			Projectile.fire(Team.UNDEAD, global_position + Vector3.UP + dir * 1.2, dir, 11.0, 5.5, SHOT, 0.34, DISPLAY_NAME, "magma")
		Sfx.play("shoot", 0.8)
		await _wait(0.55)
	await _wait(0.6)


func _slam(at: Vector3, r: float, source: String) -> void:
	Game.shake(0.45)
	Sfx.play("boom", 0.9)
	Fx.shockwave(at, FIRE, r)
	Fx.dust(at, 30)
	Fx.magic(at + Vector3.UP * 0.4, FIRE, 30)
	var hero := Game.hero
	if hero == null or not _alive():
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = source
		hero.take_damage(16.0, d, 12.0)


## Cinder Skeletons climb out of the floor beside it.
func _kindle() -> void:
	if not visual.play_named("Spellcast_Summon"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.6)
	Sfx.play("ignite", 0.7)
	var n := 2 if _enraged else 1
	for i in n:
		if Game.alive_enemies >= 3:   # itself and at most two Cinder Skeletons
			break
		var off := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n + randf_range(-0.3, 0.3)) * 3.2
		var spot := Room.current.resolve_move(global_position + off, Vector3.ZERO, 0.4)
		FirePatch.spawn(spot, 0.7, 1.5)
		Game.spawn_enemy("e", spot)
	await _wait(1.0)


func _on_death() -> void:
	Sfx.play(roar_sound, 0.8)
	Sfx.play("ignite", 0.9)
	Game.hit_stop(0.25)
	Game.shake(0.8)
	if _flame:
		_flame.create_tween().tween_property(_flame, "scale", Vector3.ZERO, 0.6)
	Fx.magic(center(), FIRE, 50)
	Fx.shockwave(global_position, FIRE, 5.0)
	for i in 4:
		Fx.bones(global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))
	super._on_death()


## Version 685 (12-critic review of 662, fix 6: "phase two is the same crown of shards on
## seven bosses"): in phase two three horns of black basalt burst up out of its back, their
## tops molten and spitting embers: the mountain erupting.
func _own_phase_two(col: Color) -> bool:
	var hk := _p2_back(0.55)
	if hk.is_empty():
		return false
	var k: float = hk[1]
	var back := Node3D.new()
	(hk[0] as Node3D).add_child(back)
	back.position = Vector3(0, 0.35 * k, -0.45 * k)
	back.rotation.x = -0.25
	var rock := U.mat(Color(0.14, 0.1, 0.09), 0.95)
	var lava := _p2_solid(col.lerp(Color(1.0, 0.82, 0.35), 0.35))
	var hot := _p2_solid(Color(1.0, 0.95, 0.72))
	for i in 3:
		var t := float(i) - 1.0
		var mid := i == 1
		var base := Vector3(t * 0.55 * k, 0, 0)
		var tip := Vector3(t * 1.35 * k, (2.55 if mid else 1.95) * k, -0.2 * k * absf(t))
		BossBodies._shard(back, base, base.lerp(tip, 0.8), (0.58 if mid else 0.46) * k, rock, 6, 0.25)
		BossBodies._shard(back, base.lerp(tip, 0.42), tip, (0.24 if mid else 0.19) * k, lava, 6, 0.3)
		BossBodies._shard(back, base.lerp(tip, 0.72), tip + (tip - base).normalized() * 0.06 * k, 0.11 * k, hot, 6, 0.3)
		var g := _p2_glow(back, tip, Vector2.ONE * (1.2 if mid else 0.9) * k, Color(col, 0.75))
		g.material_override = U.unlit(Color(col, 0.75), U.soft_circle(), true)
		var gl := g.create_tween().set_loops()
		gl.tween_property(g, "scale", Vector3.ONE * 1.3, 0.3 + 0.07 * i).set_trans(Tween.TRANS_SINE)
		gl.tween_property(g, "scale", Vector3.ONE, 0.3 + 0.07 * i).set_trans(Tween.TRANS_SINE)
		_p2_motes(back, tip, col.lerp(Color(1.0, 0.85, 0.4), 0.4), 10 if mid else 7, Vector3(t * 0.6, 2.6, 0), 0.13, 3.0)
	_p2_reveal(back, col)
	return true
