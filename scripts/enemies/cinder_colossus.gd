class_name CinderColossus
extends Enemy
## The boss of the Ember Catacomb (floor 3, then every third floor), in place of the King
## or the Lich: a giant charred skeleton with two axes and a burning skull. Where the King
## fights with shots and charges, it breaks the floor open. Every attack has a warning.
## Hard-pass fix 4a ("its 4 moves are the King's moves with fire": circles at you, a charge
## down a line, a ring of shots, minions): its moves are its own now, all lava:
## - Fault Lines: it drives its axes into the floor and cracks run out from it across the
##   room, piece by piece, one at you. Each bursts as its strip fills and stays open as a
##   line of lava for a few seconds, cutting the room up.
## - Molten Boulder: it tears a boulder of molten rock out of the floor and hurls it. The
##   boulder rolls fast and bounces off the walls and pillars twice (three times when angry)
##   before it bursts. Its road shows ahead of it: the leg it rolls and the next one.
## - Magma Vents: vent mouths open all over the floor like the squares of a chessboard and
##   erupt in two sets, one after the other. Step onto a vent that has just erupted, or come
##   to its feet: none open right beside it.
## - Kindle (every other round): Cinder Skeletons climb out of its open cracks (or beside it),
##   two when it is angry. They shield it, so not too many.
## - Spent: after breaking the floor open it stands smoking for a moment: hit it then.
## Below half health it gets angrier: faster, more of everything, fire under its feet, and the
## Firestorm (cracks, then a boulder down the cracked floor).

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
	act_poses = {"faults": ["Dualwield_Melee_Attack_Chop", 0.35], "boulder": ["Spellcast_Raise", 0.55], "vents": ["Taunt", 0.4], "kindle": ["Spellcast_Summon", 0.45], "firestorm": ["Dualwield_Melee_Attack_Chop", 0.35], "encore": ["2H_Melee_Attack_Spin", 0.2]}   # (v684, review of 662 fix 6: its own wind-up per move; fix 4a: both axes up to split the floor, arms up to lift the boulder, chest thrown out for the vents)
	act_col = FIRE
	roar_sound = "roar_colossus"
	init_health(430.0)   # (hard-pass fix 4a: 540 with the old moves; its own moves keep a hero on the move, so less of it, for about the same fight time)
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
	GroundKit.cool_veins()   # (hard-pass fix 4a: the floor's painted lava goes cold; only live cracks glow)
	await _wait(1.2)
	encore_first()
	var bags := 0
	while _alive():
		await roar_done()
		if not _alive():
			break
		_busy = true
		# Kindle (calling Cinder Skeletons) at most every other bag, as before (every 8th move).
		# (hard-pass fix 4a: its own moves; the boulder twice a round, as the rush was)
		var moves := ["faults", "boulder", "vents", "boulder"]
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
			"faults":
				await _fault_lines()
				await _spent()
			"boulder": await _boulder()
			"vents":
				await _vents()
				await _spent()
			"kindle":
				await _kindle()
			"firestorm":
				await _firestorm()
				await _spent()
			"encore": await _flame_wheel()
		_busy = false
		await _wait((1.0 if _enraged else 1.6) - ACT_PACE)


## Spent: breaking the floor open takes its fire out of it. After the Fault Lines, the Vents
## and the Firestorm it stands smoking for a moment, its skull fire low: the time to hit it
## (the old Fire Nova and Eruption kept it standing still, and a sword got a fifth of its
## health in each time; without a moment like it the robot's fights ran half again as long).
const SPENT := 1.6
func _spent() -> void:
	if not _alive():
		return
	var t := SPENT * (0.75 if _enraged else 1.0)
	hold_still_left = t   # (fix 5 of the 80-critic review: it rests where it stands)
	visual.play_named("Hit_B")   # (a stagger, where its rig has one; else it just stands)
	Sfx.play("ignite", 0.35, 0.55)
	if _flame:   # (its skull fire all but goes out, then roars back; Fx.flame keeps its size in its scale)
		var fire := _flame.scale
		var tw := _flame.create_tween()
		tw.tween_property(_flame, "scale", fire * 0.12, 0.2)
		tw.tween_interval(t - 0.5)
		tw.tween_property(_flame, "scale", fire * 1.25, 0.2)
		tw.tween_property(_flame, "scale", fire, 0.15)
	# Thick grey smoke rolls off its shoulders the whole time (a fresh critic saw no Spent at
	# all in the first version: one small puff).
	var puffs := int(t / 0.4) + 1
	for k in puffs:
		if not _alive():
			return
		for i in 3:
			var side := Vector3(-1.0 + 1.0 * i, 0, 0).rotated(Vector3.UP, rotation.y)
			Fx._burst(global_position + side + Vector3.UP * 2.4, 5, Color(0.55, 0.52, 0.5, 0.8), 1.7, 1.6, 1.2, -0.8, false, "soft")
		await _wait(minf(0.4, t - k * 0.4))


## Phase 2 (hard-pass fix 4a): the floor cracks open, then a boulder comes rolling down the
## cracked floor before the lava cools.
func _firestorm() -> void:
	await _fault_lines()
	if _alive():
		await _boulder()


## Fault Lines: it drives its axes into the floor and cracks run out from its feet across the
## room, one at the hero and the rest spread round it. Each crack is a few straight pieces,
## each turned a little, and each piece's strip fills a moment after the one before it (the
## crack running outward). As a piece's strip fills it bursts (a hit on anyone on it) and
## stays open as a line of lava for a few seconds.
const FAULT_W := 1.0
const FAULT_PIECE := 3.0
func _fault_lines() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var source := kind_name()
	var here := global_position
	visual.attack(true)
	Sfx.play("boom", 0.7, 0.8)
	Game.shake(0.3)
	Fx.floor_cracks(here, FIRE, radius * 2.4, 1.6, 0.8)
	var n := 4 if _enraged else 3
	var to := hero.global_position - here
	to.y = 0.0
	var aim := atan2(to.x, to.z) if to.length() > 0.1 else randf() * TAU
	var open_for := 4.0 if _enraged else 3.0
	for c in n:
		var a := aim + c * TAU / n
		# (the cracks open a step out from its body: a sword can still reach it while they burn)
		var at := here + Vector3(sin(a), 0, cos(a)) * (radius + 1.1)
		var bend := 1.0 if randf() < 0.5 else -1.0
		for k in 3:
			var d := Vector3(sin(a), 0, cos(a))
			var length := _fault_room(at, d, FAULT_PIECE)
			if length < 0.6:
				break
			var from := at
			track(Telegraph.line(from, d, length, FAULT_W, 0.85 + k * 0.17,
				func(): _fault_burst(from, d, length, open_for - k * 0.17, source), 0.6 if c == 0 and k == 0 else 0.0))
			at = from + d * length
			a += bend * randf_range(0.25, 0.5)   # the crack jags, one way then the other
			bend = -bend
	await _wait(1.35)


## How far a crack piece from `at` along `d` can run before the wall (at most `want`).
func _fault_room(at: Vector3, d: Vector3, want: float) -> float:
	var length := want
	for i in 2:
		var lim := Room.HALF_W - 0.3 if i == 0 else Room.HALF_L - 0.3
		var v := d.x if i == 0 else d.z
		var p := at.x if i == 0 else at.z
		if absf(v) > 0.01:
			var t := ((lim if v > 0.0 else -lim) - p) / v
			length = minf(length, maxf(t, 0.0))
	return length


func _fault_burst(from: Vector3, d: Vector3, length: float, open_for: float, source: String) -> void:
	if not _alive():
		return
	Enemy.strike_strip(from, d, length, FAULT_W, 16.0, source)
	LavaCrack.open(from, d, length, FAULT_W, open_for)
	Fx.impact(from + d * length * 0.5 + Vector3.UP * 0.3, FIRE, 0.9)
	Fx.magic(from + d * length * 0.5 + Vector3.UP * 0.4, FIRE, 10)
	Sfx.play("ignite", 0.35)


## Molten Boulder: it tears a boulder of molten rock out of the floor beside it and hurls it
## at the hero. It waits while the boulder rolls (it is busy throwing), until it is on its last
## leg, so the next move doesn't land on top of a bounce.
func _boulder() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.1 else Vector3.BACK
	var at := Room.current.resolve_move(global_position + d * (radius + MoltenBoulder.R + 0.2), Vector3.ZERO, MoltenBoulder.R)
	if not visual.play_named("Spellcast_Raise"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.5)
	var b := MoltenBoulder.hurl(at, d, 3 if _enraged else 2, kind_name(), [{"pos": global_position, "r": radius + 0.2}])
	await _wait(MoltenBoulder.WARN)
	if _alive() and not visual.play_named("2H_Melee_Attack_Chop"):
		visual.attack()
	var t := 0.0
	while t < 3.0 and _alive() and is_instance_valid(b) and not b.finished and b._leg < b.legs.size() - 1:
		await frame()
		t += GameClock.step(get_process_delta_time())
	await _wait(0.4)


## Magma Vents: vents all over the floor, in a chessboard of 3 m squares, erupt in two sets,
## one after the other (and the first set again when it is angry). As one set erupts the next
## starts to glow, so step onto a vent that has just erupted (or stand at its feet).
const VENT_R := 1.3
const VENT_STEP := 3.0
func _vents() -> void:
	var source := kind_name()
	var sets := [[], []]
	for ix in 4:
		for iz in 6:
			var p := Vector3(-1.5 * VENT_STEP + ix * VENT_STEP, 0, -2.5 * VENT_STEP + iz * VENT_STEP)
			if not _vent_blocked(p) and not _vent_at_feet(p):
				sets[(ix + iz) % 2].append(p)
	if not visual.play_named("2H_Melee_Attack_Chop"):
		visual.attack()
	Sfx.play("ignite", 0.8)
	var mouths := _vent_mouths(sets[0] + sets[1])
	var first := randi() % 2
	var order := [first, 1 - first]
	if _enraged:
		order.append(first)
	var warn := 0.95 if _enraged else 1.15
	for s in order:
		if not _alive():
			break
		var loud := true
		for p: Vector3 in sets[s]:
			var spot := p
			track(Telegraph.circle(spot, VENT_R, warn, func(): _vent_burst(spot, source), 0.6 if loud else 0.0))
			loud = false
		await _wait(warn)
		if _alive():
			Sfx.play("boom", 0.7)
			Game.shake(0.2)
	for m in mouths:   # (they close again)
		if is_instance_valid(m):
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.3)
			tw.tween_callback(m.queue_free)
	if _alive():
		await _wait(0.6)


## Every vent mouth opens on the floor first, glowing, both sets: the chessboard shows before
## the first set warns (a fresh critic found bare warning circles "look the same as the old
## Eruption").
func _vent_mouths(spots: Array) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var parent: Node = Room.current if Room.current else Game.world
	for p: Vector3 in spots:
		var m := Node3D.new()
		parent.add_child(m)
		m.global_position = Vector3(p.x, 0.012, p.z)   # (under the warnings)
		# (a hot yellow lip round a black hole: on the Ember floor's own orange a soft orange glow
		# didn't show)
		U.floor_quad(m, Vector2.ONE * VENT_R * 2.6, U.unlit(Color(1.0, 0.86, 0.38, 1.0), U.soft_circle()))
		U.floor_quad(m, Vector2.ONE * VENT_R * 2.1, U.unlit(Color(0.03, 0.01, 0.0, 1.0), U.soft_circle()), Vector3(0, 0.004, 0))
		m.scale = Vector3.ONE * 0.05
		m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.3)
		out.append(m)
	return out


## No vent opens at its own feet: the safe place is right beside the Colossus, hitting it
## (the old Fire Nova's stand-still moment gave a sword about a fifth of its health a time;
## without a safe spot the robot's fights ran twice as long).
const VENT_CLEAR := 3.2
func _vent_at_feet(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius + VENT_CLEAR


## A vent can't open in a pillar or a pit.
func _vent_blocked(p: Vector3) -> bool:
	var room := Room.current
	if room == null:
		return true
	for o: Dictionary in room.obstacles:
		var d: Vector3 = p - o.pos
		d.y = 0.0
		if d.length() < float(o.r) + 0.5:
			return true
	return room.resolve_move(p, Vector3.ZERO, 0.4).distance_to(p) > 0.3


func _vent_burst(spot: Vector3, source: String) -> void:
	if not _alive():
		return
	var jet := Fx._burst(spot + Vector3.UP * 0.1, 14, Color(1.0, 0.62, 0.22), 1.3, 9.0, 0.7, 1.0)
	if jet:
		jet.spread = 14.0   # a jet straight up (the pooled emitter is set back by the next burst)
	Fx.floor_cracks(spot, FIRE, VENT_R, 1.0, 0.5)
	var hero := Game.hero
	if hero == null or hero.dead:
		return
	var d := hero.global_position - spot
	d.y = 0.0
	if d.length() < VENT_R + hero.radius * 0.5:
		Game.hit_source = source
		hero.take_damage(16.0, d, 8.0)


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


## Cinder Skeletons climb out of its open cracks (hard-pass fix 4a; the far end of a crack,
## not beside the hero), or out of the floor beside it.
func _kindle() -> void:
	if not visual.play_named("Spellcast_Summon"):
		visual.attack(true)
	Sfx.play(roar_sound, 0.6)
	Sfx.play("ignite", 0.7)
	var ends := []
	for c in LavaCrack.all:
		if is_instance_valid(c) and (Game.hero == null or c.end().distance_to(Game.hero.global_position) > 3.5):
			ends.append(c.end())
	ends.shuffle()
	var n := 2 if _enraged else 1
	for i in n:
		if Game.alive_enemies >= 3:   # itself and at most two Cinder Skeletons
			break
		var off := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / n + randf_range(-0.3, 0.3)) * 3.2
		var want: Vector3 = ends.pop_back() if not ends.is_empty() else global_position + off
		var spot := Room.current.resolve_move(want, Vector3.ZERO, 0.4)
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
	# (hard-pass fix 4a) its fall cools the floor: the cracks close and a rolling boulder
	# breaks apart, harmless
	for c in LavaCrack.all.duplicate():
		if is_instance_valid(c):
			c.cool()
	for b in MoltenBoulder.all.duplicate():
		if is_instance_valid(b):
			b.crumble()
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
	# (Dec 20 look-over, outside critic: "three huge dark cones cover the head completely,
	# the face is gone". From the game's camera, high and in front, a horn rising from the
	# middle of the back stood over the face. Now two horns break out of the shoulder blades
	# and splay out wide past the head, and a short one rises low behind it, all leaning back.)
	back.position = Vector3(0, 0.2 * k, -0.7 * k)
	var rock := U.mat(Color(0.14, 0.1, 0.09), 0.95)
	var lava := _p2_flat(col.lerp(Color(1.0, 0.82, 0.35), 0.35))
	var hot := _p2_flat(Color(1.0, 0.95, 0.72))
	for i in 3:
		var t := float(i) - 1.0
		var mid := i == 1
		var base := Vector3(t * 0.8 * k, (-0.1 if mid else 0.15) * k, -0.1 * k if mid else 0.0)
		var tip := Vector3(t * 2.0 * k, (1.15 if mid else 1.5) * k, (-0.9 if mid else -0.55) * k)
		BossBodies._shard(back, base, base.lerp(tip, 0.8), (0.34 if mid else 0.4) * k, rock, 8, 0.25)
		BossBodies._shard(back, base.lerp(tip, 0.42), tip, (0.15 if mid else 0.17) * k, lava, 8, 0.3)
		BossBodies._shard(back, base.lerp(tip, 0.72), tip + (tip - base).normalized() * 0.06 * k, 0.11 * k, hot, 6, 0.3)
		var g := _p2_glow(back, tip, Vector2.ONE * (0.7 if mid else 0.85) * k, Color(col, 0.75))
		g.material_override = U.unlit(Color(col, 0.75), U.soft_circle(), true)
		var gl := g.create_tween().set_loops()
		gl.tween_property(g, "scale", Vector3.ONE * 1.3, 0.3 + 0.07 * i).set_trans(Tween.TRANS_SINE)
		gl.tween_property(g, "scale", Vector3.ONE, 0.3 + 0.07 * i).set_trans(Tween.TRANS_SINE)
		_p2_motes(back, tip, col.lerp(Color(1.0, 0.85, 0.4), 0.4), 10 if mid else 7, Vector3(t * 0.6, 2.6, 0), 0.13, 3.0)
	_p2_reveal(back, col)
	return true
