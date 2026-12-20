class_name Lich
extends Enemy
## The boss of every second floor. A floating sorcerer who never walks: it spins spirals
## of bolts, teleports (a red circle shows where it will appear), fires aimed volleys
## and raises archers. Faster and nastier below half health.
## Hard-pass fix 4b: its own move, the Phylactery: it drives its soul gem into the floor and is
## warded until the hero breaks it (Phylactery).

const DISPLAY_NAME := "The Lich"

var _enraged := false
var _started := false
var _float_t := 0.0
var _hidden := false
## Its soul gem while one stands (hard-pass fix 4b), the bubble round it, and how long it
## still reels after the gem broke.
var _gem: Enemy
var _ward: MeshInstance3D
var _reel := 0.0


## In the free floors (2 and 4) the Lich is about 10% gentler: a little less health and
## one or two fewer bolts in each ring, so the gaps are easier to slip through. It ended
## the deepest free runs of the closed test on floor 4; deeper Liches are unchanged.
func _gentle() -> bool:
	return Game.floor_num <= 4


func _setup() -> void:
	is_boss = true
	act_poses = {"spiral": ["Spellcast_Long", 0.4], "volleys": ["Spellcast_Shoot", 0.35], "raise": ["Spellcast_Summon", 0.45], "encore": ["Spellcast_Raise", 0.55], "phylactery": ["Spellcast_Raise", 0.55]}   # (v684, review of 662 fix 6: its own wind-up per move: staff drawn back for the volleys, arms up to raise the dead)
	act_col = GREEN
	roar_sound = "roar_lich"
	init_health(590.0 if _gentle() else 650.0)
	move_speed = 0.0
	stride_speed = 0.85   # (fix 5 of the 80-critic review: it glides round the hero while it casts)
	stride_walks = false
	contact_damage = 14.0
	radius = 1.15
	center_height = 2.2   # (v413: the Lich stood barely taller than the Knight)
	knockback_scale = 0.0
	drop_chance = 0.0
	var look := bones(Art.SKELETON_MAGE, 4.5, GREEN)
	look.hide = ["Skeleton_Mage_Hat"]   # (v348: a bare crowned skull, not a big mage)
	look.accent = Color(0.18, 0.12, 0.32)
	look.weapon = "Skeleton_Staff"
	# Version 387 (visual review of v383, fix 7): the Lich in its own colours. It was the
	# Frost Wraith's blue with a crown; now a violet-black robe trimmed in soul-fire green,
	# green souls, green eyes and a burning green phylactery on its chest (BossBodies._lich).
	# Version 394 (visual review of v388, fix 5): no crown and no violet wash (it turned its
	# bones pink); a hood and a faint pale edge glow (BossBodies._lich).
	look.rim = Color(0.78, 0.66, 1.0, 0.35)   # (pale violet: a green edge tinted its skull green)
	look.shape = {"scale": {"chest": 0.85, "upperarm.l": 1.4, "upperarm.r": 1.4}, "lift": 0.4}   # (v348: floating, long-armed)
	look.parts = "lich"
	make_visual(look)
	poses = {"far": ["Spellcast_Long", 0.4], "near": ["Spellcast_Raise", 0.5]}   # (v619: its own wind-up poses)
	_near_start.call_deferred()


## Version 583 (12-critic review of 582, fix 1): it used to wait at the far end of the room,
## where on a tall phone its face sat under the boss bar for the fight's first seconds. It now
## starts no more than 5 m beyond the hero (it floats, so there is no walk to undo).
func _near_start() -> void:
	var hero := Game.hero
	if hero == null or not is_instance_valid(hero) or Room.current == null:
		return
	var at := global_position
	at.z = maxf(at.z, hero.global_position.z - 5.0)
	global_position = Room.current.resolve_move(at, Vector3.ZERO, radius)


func can_be_hit() -> bool:
	return super.can_be_hit() and not _hidden and not warded()


## Its soul gem stands: nothing hurts it (hard-pass fix 4b).
func warded() -> bool:
	return is_instance_valid(_gem) and not _gem.dead


func display_name() -> String:
	return DISPLAY_NAME


func _think(hero: Hero, delta: float) -> void:
	if not _started:
		_started = true
		Sfx.play(roar_sound)
		Game.shake(0.5)
		_brain()
	if not _enraged and health < max_health * 0.5:
		_enraged = true
		phase_two(GREEN, "blink", "Blink Volley")
	_float_t += delta
	visual.position.y = 0.35 + sin(_float_t * 2.0) * 0.15
	if _ward:
		_ward.visible = warded() and not _hidden   # (it blinks away with the Lich)
	var to := hero.global_position - global_position
	face(to, 4.0, delta)
	stand(delta)
	_drift_into_frame(hero, delta)


## Version 584 (12-critic review of 582, fix 1: "the Lich's face is out of the picture for
## seconds at a time"): it only checked between spells, so during a long volley a hero who ran
## to the other side left it off the edge of the screen. Now, once its face has been out of the
## picture for a moment, it floats back toward the hero (a slow ghostly glide, not a walk) until
## the face is clear of the edges again.
var _off_for := 0.0

func _drift_into_frame(hero: Hero, delta: float) -> void:
	if _hidden or dead:
		_off_for = 0.0
		return
	_off_for = _off_for + delta if _off_frame() else 0.0
	if _off_for < 0.35:
		return
	var to := hero.global_position - global_position
	to.y = 0.0
	if to.length() < 2.5:
		return
	var step := to.normalized() * minf(4.5 * delta, to.length() - 2.5)
	global_position = Room.current.resolve_move(global_position, step, radius) if Room.current else global_position + step


func _off_frame() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var head := global_position + Vector3.UP * center_height * 1.6
	if cam.is_position_behind(head):
		return true
	var p := cam.unproject_position(head)
	var vs := get_viewport().get_visible_rect().size
	# Version 583 (12-critic review of 582, fix 1: "the Lich opens its fight with its face under
	# the boss bar"): the top edge is the boss bar's real bottom, not a guess at 12% of the screen
	# (on a tall phone the bar reaches lower than that).
	var top := vs.y * 0.12
	if Game.hud != null:
		top = maxf(top, Game.hud.arrow_top() + 20.0)
	return p.x < vs.x * 0.06 or p.x > vs.x * 0.94 or p.y < top or p.y > vs.y * 0.78


func _wait(seconds: float) -> void:
	await GameClock.wait(self, seconds)   # (hard-pass fix 1a: game time, like the hero)


func _alive() -> bool:
	return is_instance_valid(self) and not dead and Game.state == Game.State.PLAYING


func _brain() -> void:
	await _wait(1.2)
	encore_first()
	# (v583: if the fight opens with it out of the picture, its first move is to blink in front
	# of the hero, at once, not after its roar and a first spell cast from under the bar)
	if _alive() and _off_frame():
		await _teleport()
		await _wait(0.4)
	while _alive():
		await roar_done()
		if not _alive():
			break
		# Version 460 (review of 456, fix 1): it never moves on foot, so a hero who ran off
		# left it out of the picture until its next blink. Out of frame, it blinks first.
		if _off_frame():
			await _teleport()
			await _wait(0.6)
			continue
		if _reel > 0.0:
			# (its gem just broke: it reels, hittable and doing nothing, for a moment)
			var r := _reel
			_reel = 0.0
			await _wait(r)
			continue
		var moves := ["spiral", "teleport", "volleys", "raise", "phylactery"]
		if _enraged:
			moves.append("blink")   # phase 2's own move
		if returning():
			moves.append("encore")   # Seeking Souls (version 238)
		var pick := next_move(moves)
		var acts: bool = pick != "teleport" and pick != "blink"   # (a blink stays sudden)
		if acts:
			await act_begin(pick, false)   # (v684, review of 662 fix 6: a body wind-up before every move, its own pose)
			if not _alive():
				break
		match pick:
			"spiral": await _spiral()
			"teleport": await _teleport()
			"volleys": await _volleys()
			"raise": await _raise()
			"blink": await _blink_volley()
			"encore": await _seeking_souls()
			"phylactery":
				if warded():
					await _spiral()   # (one gem at a time: a bag drawn while one stands)
				else:
					await _phylactery()
		await _wait((0.9 if _enraged else 1.4) - (ACT_PACE if acts else 0.0))


## Version 238, the returning Lich's own attack: big pale souls drift out of it and then
## hunt the hero, turning toward them all the time (Projectile.seek) for a few seconds. They
## are slower than the hero: keep running and turn sharply, or dash through them.
const SOUL := Color(0.75, 1.0, 0.95)
## Version 387: the Lich's own colour, soul-fire green (it shared the Frost Wraith's ice blue).
## Version 460 (review of 456, fix 1): soul-fire violet. Since v442 lime is the hero's own
## "you" colour, and the Lich's green orbs, gem and shots read as the hero's.
const GREEN := Color(0.78, 0.5, 1.0)
const SOUL_SPEED := 4.0
const SOUL_TURN := 2.0
func _seeking_souls() -> void:
	await _volley_glow()
	var n := 4 if _enraged else 3
	var aim := Vector3.FORWARD
	if Game.hero:
		aim = Game.hero.global_position - global_position
		aim.y = 0.0
		aim = aim.normalized() if aim.length_squared() > 0.01 else Vector3.FORWARD
	for i in n:
		if not _alive():
			return
		visual.attack(true)
		# A wide fan toward the hero: the outer souls swing in from the sides.
		var d := aim.rotated(Vector3.UP, (i - (n - 1) * 0.5) * 0.95)
		var p := Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.2 + d * 1.2, d, 12.0, SOUL_SPEED, SOUL, 0.36, "Lich", "skull")
		p.seek = SOUL_TURN
		p.life = 5.0
		Fx.magic(global_position + Vector3.UP * 1.2 + d * 1.2, SOUL, 14)
		Sfx.play("cast", 0.5, 0.7)
		await _wait(0.35)
	await _wait(1.4)


## Hard-pass fix 4b, the Lich's own move: the Phylactery. Its other moves were shared ones
## (rings and fans of shots, a blink, raising the dead). It tears its soul gem out of its
## chest and drives it into the floor out in the room, away from itself and near the hero;
## while the gem stands the Lich is warded. Go and break it (Phylactery).
func _phylactery() -> void:
	var hero := Game.hero
	if hero == null or Room.current == null:
		return
	Sfx.play(roar_sound, 0.6, 1.2)
	Fx.magic(center() + Vector3.UP * 0.3, GREEN, 30)
	# Where: open floor a few metres from the hero, never next to the Lich, and well inside
	# what a phone's camera shows round the hero: no more than 3 m to either side of them (at
	# 4.5 m it sat cut by the screen's edge) and level with them or a little beyond (below
	# them it sat under the buttons).
	var hp := hero.global_position
	var spot := Vector3.INF
	for tries in 40:
		var c := Vector3(hp.x + randf_range(-3.0, 3.0), 0.0, hp.z + randf_range(-4.2, 0.6))
		c.x = clampf(c.x, -3.6, 3.6)
		c.z = clampf(c.z, -Room.HALF_L + 1.6, Room.HALF_L - 2.0)
		c = Room.current.resolve_move(c, Vector3.ZERO, 0.8)
		var dh := c.distance_to(hp)
		if dh > 2.4 and dh < 4.8 and c.distance_to(global_position) > 3.2:
			spot = c
			break
	if spot == Vector3.INF:
		var side := 1.0 if hp.x < 0.0 else -1.0
		spot = Room.current.resolve_move(hp + Vector3(side * 2.8, 0, -1.0), Vector3.ZERO, 0.8)
	var mark := Telegraph.circle(spot, 1.1, 0.75, Callable())
	mark.harmless = true   # (only shows where the gem comes down)
	track(mark)
	# The gem, torn out of its chest, flies over to the spot.
	var bolt := Fx.flame(Room.current, Vector2(0.5, 0.7), center() + Vector3.UP * 0.3, true, true)
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "global_position", spot + Vector3.UP * 1.2, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(bolt.queue_free)
	await _wait(0.75)
	if not _alive():
		return
	_gem = Game.spawn_enemy("J", spot)
	if _gem:
		(_gem as Phylactery).lich = self
		_ward_on()
		if not Game.taught("boss_gem"):
			Game.mark_taught("boss_gem")
			Game.hud.callout("BREAK ITS SOUL GEM!", Phylactery.VIOLET, true)
	await _wait(0.6)


## The ward: a bubble of violet soul fire round it.
func _ward_on() -> void:
	if _ward == null:
		_ward = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 24
		ball.rings = 12
		_ward.mesh = ball
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.albedo_color = Color(0.7, 0.45, 1.0, 0.22)
		m.rim_enabled = false
		_ward.material_override = m
		_ward.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ward)
		_ward.position = Vector3(0, center_height * 0.85, 0)
	_ward.visible = true
	_ward.scale = Vector3.ONE * 0.1
	var tw := _ward.create_tween()
	tw.tween_property(_ward, "scale", Vector3(2.1, 2.5, 2.1), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var pulse := _ward.create_tween().set_loops()
	pulse.tween_property(_ward.material_override, "albedo_color:a", 0.32, 0.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_ward.material_override, "albedo_color:a", 0.18, 0.6).set_trans(Tween.TRANS_SINE)


## Its gem broke (Phylactery._on_death): the ward shatters and it reels.
func ward_broken() -> void:
	if _ward:
		_ward.visible = false
	if dead:
		return
	Sfx.play(roar_sound, 0.7, 0.8)
	Sfx.play("shatter", 0.8, 0.8)
	Fx._burst(center(), 30, Color(0.8, 0.55, 1.0, 0.9), 0.32, 6.5, 0.8, 4.0)
	Fx.shockwave(global_position, GREEN, 4.0)
	Game.shake(0.3)
	visual.play_named("Hit_B")
	_reel = 1.4 if _gentle() else 1.1


## Phase 2: vanish, come back, and fire twin fans from both hands at once.
func _blink_volley() -> void:
	await _teleport()
	if not _alive():
		return
	await _volley_glow()
	var rounds := 2 if _gentle() else 3
	for r in rounds:
		var hero := Game.hero
		if not _alive() or hero == null:
			return
		visual.attack(true)
		var d := hero.global_position - global_position
		d.y = 0.0
		d = d.normalized()
		for side in [-0.5, 0.5]:
			for angle in [-0.12, 0.0, 0.12]:
				var dir := d.rotated(Vector3.UP, side + angle)
				Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.2 + dir * 1.0, dir, 12.0, 9.0, Color(0.7, 0.5, 1.0), 0.24, "Lich", "hex")
		Sfx.play("shoot", 0.8)
		await _wait(0.6)


func _spiral() -> void:
	visual.attack(true)
	var arms := 3 if _enraged else 2
	var spin := 0.0
	var shots := 21 if _gentle() else 24
	for i in shots:
		if not _alive():
			return
		for a in arms:
			var d := Vector3.FORWARD.rotated(Vector3.UP, spin + a * TAU / arms)
			Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.2 + d * 1.0, d, 11.0, 6.0, GREEN, 0.25, "Lich", "wisp")
		spin += 0.33
		if i % 3 == 0:
			Sfx.play("shoot", 0.5)
		await _wait(0.12)


func _teleport() -> void:
	var hero := Game.hero
	if hero == null:
		return
	var spot := global_position
	# Version 450 (review of 446, fix 4): it comes back where the camera can hold its face:
	# no more than 4 m to either side of the hero (at one wall with the hero at the other it
	# was cut by the screen's edge) and, when there is room, beyond the hero, not below them.
	var hp := hero.global_position
	# (v476, review of 469 fix 7: 4 m still put it on the screen's edge beside a hero at a wall: 3 m)
	var x0 := maxf(-Room.HALF_W + 1.5, hp.x - 3.0)
	var x1 := minf(Room.HALF_W - 1.5, hp.x + 3.0)
	# (and no more than 6 m beyond: further up the room its face went under the boss bar)
	var z0 := maxf(-Room.HALF_L + 2.0, hp.z - 5.0)   # (v583: 6 m beyond still put its face under the bar on a tall phone)
	var z1 := minf(Room.HALF_L - 3.0, hp.z - 1.0)
	if z1 < z0 + 1.0:
		# Version 460 (review of 456, fix 1): with the hero at the far wall it fell back to
		# the whole room and came back at the near end, off the bottom of the screen for
		# seconds (the Lich's face was on screen 62% of a Mage fight). Now just in front.
		z0 = maxf(-Room.HALF_L + 2.0, hp.z + 1.0)
		z1 = minf(Room.HALF_L - 3.0, hp.z + 4.0)
	# Version 579 (12-critic review of 567, fix 7: "the Lich in phase 2 is off the bottom of the
	# screen, then on the DASH button"): with the hero at the far wall no spot in that box was
	# 4.5 m from them, so it stayed where it was, often off the bottom of the screen. Now it
	# takes the farthest spot in the box it found (still at least 2.5 m away), never its old one.
	var best := -1.0
	for tries in 16:
		var c := Vector3(randf_range(x0, x1), 0, randf_range(z0, z1))
		c = Room.current.resolve_move(c, Vector3.ZERO, radius)
		var far := c.distance_to(hero.global_position)
		if far > 4.5:
			spot = c
			break
		if far > 2.5 and far > best and absf(c.z - hp.z) < 4.5:
			best = far
			spot = c
	var mark := Telegraph.circle(spot, 1.6, 0.8, Callable())
	mark.harmless = true   # only shows where it comes back; it never hurts
	track(mark)
	Fx.magic(center(), GREEN, 25)
	visual.visible = false
	_hidden = true
	await _wait(0.8)
	_hidden = false
	visual.visible = true   # even if the fight ended meanwhile, so it isn't left invisible
	if not _alive():
		return
	global_position = spot
	Fx.magic(center(), GREEN, 25)
	Sfx.play("boom", 0.6)
	var count := (12 if _enraged else 9) if _gentle() else (14 if _enraged else 10)
	for i in count:
		var d := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / count)
		Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.2 + d * 1.0, d, 11.0, 7.0, Color(0.85, 0.66, 1.0), 0.25, "Lich", "wisp")
	await _wait(0.5)


## Version 149 (difficulty review, fix 6): the fans used to leave the moment the move began,
## the one big attack in the game with no warning. Now the Lich's hands glow first, with the
## same warning sound as the Bone Spitter.
const VOLLEY_WARN := 0.35


func _volley_glow() -> void:
	visual.attack(true)
	Fx.magic(center() + Vector3.UP * 0.3, Color(0.95, 0.75, 1.0), 36)
	Fx.shockwave(global_position, Color(1.0, 0.8, 1.0), 3.0)
	Sfx.play("warn", 0.4)
	await _wait(VOLLEY_WARN)


func _volleys() -> void:
	await _volley_glow()
	if not _alive():
		return
	var rounds := 4 if _enraged else 3
	for r in rounds:
		var hero := Game.hero
		if not _alive() or hero == null:
			return
		visual.attack(true)
		var d := hero.global_position - global_position
		d.y = 0.0
		d = d.normalized()
		for angle in [-0.36, -0.18, 0.0, 0.18, 0.36]:
			var dir := d.rotated(Vector3.UP, angle)
			Projectile.fire(Team.UNDEAD, global_position + Vector3.UP * 1.2 + dir * 1.0, dir, 12.0, 9.0, Color(0.7, 0.5, 1.0), 0.24, "Lich", "hex")
		Sfx.play("shoot", 0.8)
		await _wait(0.55)


func _raise() -> void:
	visual.attack(true)
	Sfx.play(roar_sound, 0.6)
	var kinds := ["a", "m", "m"] if _enraged else ["a", "m"]
	for i in kinds.size():
		if Game.alive_enemies >= 7:
			break
		var off := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / kinds.size() + randf_range(-0.4, 0.4)) * 3.0
		var spot := Room.current.resolve_move(global_position + off, Vector3.ZERO, 0.5)
		Game.spawn_enemy(kinds[i], spot)
	await _wait(1.0)


func _on_death() -> void:
	visual.visible = true
	if _ward:
		_ward.visible = false
	if is_instance_valid(_gem) and not _gem.dead:
		_gem.crumble()
	Sfx.play(roar_sound, 0.8)
	Game.hit_stop(0.25)
	Game.shake(0.8)
	Fx.magic(center(), GREEN, 60)
	super._on_death()


## Version 685 (12-critic review of 662, fix 6: "phase two is the same crown of shards on
## seven bosses"): in phase two a wide ring of six ghost skulls breaks out of its chest and
## circles it at shoulder height, staring up with burning eyes and trailing soul fire: the
## dead it has bound crowding round it.
func _own_phase_two(col: Color) -> bool:
	var hk := _p2_back(0.5)
	if hk.is_empty():
		return false
	var k: float = hk[1]
	var halo := Node3D.new()
	(hk[0] as Node3D).add_child(halo)
	halo.position = Vector3(0, 0.55 * k, 0)
	var ring := Node3D.new()
	halo.add_child(ring)
	# (boss photo shoot, Dec 16 2026: old ivory bone, lit, with a nose, teeth and glowing
	# sockets, so the six read as skulls and not white balls)
	var bone := _p2_solid(Color(0.8, 0.8, 0.7), 0.3)
	bone.emission = Color(0.12, 0.16, 0.14)
	var dark := _p2_solid(Color(0.06, 0.02, 0.1))
	var eye := _p2_solid(col.lerp(Color.WHITE, 0.35))
	var trail := U.unlit(Color(col, 0.42), U.soft_circle(), true)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var rr := 1.6 * k
	for i in 6:
		var a := TAU * float(i) / 6.0
		var sk := Node3D.new()
		ring.add_child(sk)
		sk.position = Vector3(cos(a), 0.0, sin(a)) * rr
		sk.rotation = Vector3(-0.75, PI * 0.5 - a, 0)   # (facing out, tipped up at the camera)
		# (Dec 20 look-over, outside critic: "each about torso size, toy-like"; the one in
		# front sat over its robe. Two thirds the size, and the ring at shoulder height.)
		sk.scale = Vector3.ONE * 0.62
		for part in [[bone, Vector3(0, 0, 0), Vector3(0.64, 0.58, 0.64)], [bone, Vector3(0, -0.3, 0.1), Vector3(0.36, 0.16, 0.3)],
				[dark, Vector3(-0.13, 0.0, 0.25), Vector3(0.2, 0.22, 0.12)], [dark, Vector3(0.13, 0.0, 0.25), Vector3(0.2, 0.22, 0.12)],
				[eye, Vector3(-0.13, 0.0, 0.3), Vector3(0.09, 0.09, 0.06)], [eye, Vector3(0.13, 0.0, 0.3), Vector3(0.09, 0.09, 0.06)],
				[dark, Vector3(0.0, -0.13, 0.29), Vector3(0.07, 0.09, 0.06)],
				[dark, Vector3(0.0, -0.27, 0.24), Vector3(0.26, 0.05, 0.08)],
				[bone, Vector3(-0.07, -0.31, 0.23), Vector3(0.06, 0.09, 0.06)], [bone, Vector3(0.07, -0.31, 0.23), Vector3(0.06, 0.09, 0.06)],
				[bone, Vector3(0.0, -0.31, 0.25), Vector3(0.06, 0.09, 0.06)]]:
			var mi := MeshInstance3D.new()
			mi.mesh = ball
			mi.material_override = part[0]
			mi.position = (part[1] as Vector3) * k
			mi.scale = (part[2] as Vector3) * k
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sk.add_child(mi)
		for j in 3:   # soul fire trailing it round the ring
			var b := a + 0.16 * float(j + 1)
			var tr := MeshInstance3D.new()
			tr.mesh = q
			tr.material_override = trail
			tr.position = Vector3(cos(b), 0.05, sin(b)) * rr
			tr.scale = Vector3.ONE * (0.7 - 0.17 * j) * k
			tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.add_child(tr)
	ring.create_tween().set_loops().tween_property(ring, "rotation:y", TAU, 5.5).from(0.0)
	var bob := halo.create_tween().set_loops()
	bob.tween_property(halo, "position:y", 0.45 * k, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(halo, "position:y", 0.3 * k, 0.9).set_trans(Tween.TRANS_SINE)
	_p2_reveal(halo, col)
	return true
