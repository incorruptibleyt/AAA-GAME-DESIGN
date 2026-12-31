class_name Enemy
extends Actor
## Shared skeleton behaviour: rising out of the floor, pushing apart from each other,
## contact damage, health bar and death. Each type overrides _setup() and _think().

## 745 review fix 5: half the width a boss's body is drawn, for the fight camera, where its
## drawing is much wider than its body for hits (0: worked out from its radius).
var frame_half := 0.0
var move_speed := 2.5
var contact_damage := 10.0
var knockback_scale := 1.0
## Chance of dropping a healing heart when destroyed.
var drop_chance := 0.09
## Bosses use the big bar at the top of the screen instead of a little one.
var is_boss := false
## Version 424 (fix 3): how far a boss's drawn body reaches past `radius` (its crystals,
## its cloak): the hero is kept out to here (Hero.move_by), so it is never seen inside.
var body_extra := 0.2
## Version 251 (review fix 11): each skeleton family dies with its own sound and each boss
## roars in its own voice (audio/sfx/die_<family>_N.ogg and roar_<boss>_N.ogg, made by
## tools/audio/voices.py). Set in a kind's _setup; a name with no files falls back to the
## shared bone crunch ("die") and roar ("roar") in Sfx.play.
var die_sound := "die"
var roar_sound := "roar"
## Elite skeletons are purple, bigger and tougher, and drop more coins.
var elite := false
## Version 237 (whole-game review fix 7): an elite used to be only x2.2 health and a purple
## tint, so a player never had to fight one any differently. Now each elite also has one move
## of its own from ELITE_MOVES, named over its head in that move's colour:
## split: breaks into two small skeletons when it dies.
## burst: a fan of warning strips when it dies, then a bone dart flies down each one (not
## called shards: the Blood Moon's prize is Moon shards, which elites drop).
## fury: at half health it roars, turns red, runs FURY_SPEED times as fast and can hardly be
## pushed back. (Not a faster brain: wind-ups are timed in _think, but their warnings on the
## floor are not, so a faster brain struck before its warning filled in.)
## mender: every MEND_EVERY seconds heals the hurt skeletons around it.
## ward: a bubble that stops WARD_HITS hits, breaks, and grows back WARD_REGROW s later.
var elite_move := ""
const ELITE_MOVES := {
	"split": {"tag": "SPLITTER", "word": "Splitter", "col": Color(1.0, 0.92, 0.22),   # (v447: off lime, the hero's colour)
		"tip": "SPLITTER ELITE: breaks into 2 skeletons when it dies!"},
	"burst": {"tag": "BURST", "word": "Burst", "col": Color(1.0, 0.58, 0.14),
		"tip": "BURST ELITE: fires darts as it dies. Leave the lines!"},
	"fury": {"tag": "FURY", "word": "Fury", "col": Color(0.95, 0.14, 0.24),   # (v508: crimson; red-orange melted into the Burst's orange)
		"tip": "FURY ELITE: fast at half health. Finish it quick!"},
	"mender": {"tag": "MENDER", "word": "Mender", "col": Color(0.2, 1.0, 0.82),
		"tip": "MENDER ELITE: heals the others. Kill it first!"},
	"ward": {"tag": "WARDED", "word": "Warded", "col": Color(0.72, 0.88, 1.0),
		"tip": "WARDED ELITE: its bubble stops 3 hits and regrows twice."},   # (hard-pass fix 2: WARD_HITS, WARD_REGROWS; "then regrows" read as forever)
}
const ELITE_HEALTH := 2.2
const ELITE_BODY := {"burst": Vector3(1.62, 1.1, 1.62), "fury": Vector3(1.62, 1.5, 1.62), "mender": Vector3(1.18, 1.3, 1.18)}
## How high the Mender floats (v508).
const MENDER_FLOAT := 0.5
const WARD_HEALTH := 1.8   # the bubble is extra toughness, so a little less health under it
const SPLIT_HEALTH := 0.5
const DART_LINES := 6
const DART_LENGTH := 7.0
const DART_WARN := 0.8
const DART_SPEED := 9.0
const DART_DAMAGE := 10.0
const FURY_AT := 0.5
const FURY_SPEED := 1.6
const MEND_EVERY := 1.25
const MEND_RANGE := 5.0
const MEND_SHARE := 0.12
const WARD_HITS := 3
const WARD_REGROW := 5.0
const WARD_REGROWS := 2   # v298: then it stays broken (a slow hero was stuck on one for 10 min)
var _ward_regrown := 0
var _tag: Label3D
var _tag_pill: Sprite3D   # v404: its dark pill and picture (children of _tag)
var _tag_icon: Sprite3D
var _tag_tick: Sprite3D   # (a thin line up to its owner when the pill had to step away)
var _tag_shift := 0.0
var _tag_y := 0.0
var _tag_over := 0.0   # (v439: how high the name sits over its feet: just over its tallest piece)
## (766 review fix 1, "elite identity is text only: the name shows once, then it is a plain
## skeleton again"): once it is up, an elite always wears a small mark over its head, its
## kind's picture beside a gold-framed health bar (WorldMarks draws it).
var elite_up := false
var elite_icon: Texture2D
const TAG_LIFE := 5.0   # (v497: seconds an elite's name tag stays up)
var _tag_age := 0.0
var _tag_a := 1.0   # the tag's own fade (under the top bar), before the fade by the hero
var _furious := false
var _mend_left := MEND_EVERY
var _mended_at := -100.0   # (Game._run_time of the last mend it got: menders don't stack)
var _ward_hits := 0
var _ward_left := 0.0
var _bubble: MeshInstance3D
var _pool: MeshInstance3D
var _parts := {}
var _bubble_mat: StandardMaterial3D
## Set when it falls because its boss fell: no split or burst then.
var _crumbling := false

var _slow_left := 0.0
var held_left := 0.0   # a ghost hound has it (hunt_horn.gd)

## Seconds a melee skeleton winds up a swipe before its touch hurts: a small warning circle
## fills in front of it, so a step aside or a Grave Dash answers it (and dashing out of it
## is a PERFECT). 0 = the old instant touch, for attacks that have their own warning
## (a warrior's lunge, a spider's leap, a boss's rush, a Drowned Skeleton's burst).
var swipe_time := 0.0
## A swipe starts this much further out than the touch itself.
const SWIPE_REACH := 0.35
const SWIPE_RADIUS := 0.75
var _swipe: Telegraph
## A big hit staggers a skeleton briefly: it stands still and starts no new attack.
const FLINCH_TIME := 0.12
var _flinch_left := 0.0
var _swipe_dir := Vector3.FORWARD

var _spawn_timer := 0.9
var _contact_cooldown := 0.0
var _bar: HealthBar
var _telegraphs: Array[Telegraph] = []
## Seconds spent somewhere the hero's shots can't reach (past a wall or inside a pillar).
var _out_time := 0.0

## Version 171: the stuck watch. Players told Jesse that skeletons sometimes get stuck in
## places. Every STUCK_WINDOW seconds a skeleton checks how far it got: one that spent most
## of that time walking at the hero, is still out of reach of the hero, and moved less than
## STUCK_MOVE metres (with no friends crowding it) is stuck. Each one goes on the run report
## ("Stuck: ..."), and a skeleton stuck twice in a row climbs out nearer the hero, so the
## player isn't left waiting.
const STUCK_WINDOW := 4.0
const STUCK_MOVE := 0.5
var _stuck_win := 0.0
var _stuck_chase := 0.0
var _stuck_from := Vector3.ZERO
var _stuck_count := 0
var _chasing_now := false
## Version 180: seconds the hero has had no line of fire to this skeleton. Jesse saw one
## stand behind a pillar in a corner of floor 4 that the hero could never shoot. Bone
## Spitters never walk and Archers back away, so the stuck watch (which only looks at
## skeletons walking at the hero) never saw it. After HIDE_LIMIT seconds it steps out.
const HIDE_LIMIT := 7.0
const HIDE_EARLY := 2.0   # (round 6: shooters on floors 1-2)
var _cover_time := 0.0
var _cover_check := randf() * 0.5   # spread out, so a whole wave doesn't check in the same frame


## Bosses wear the cartoon outline, like the hero (character_visual.gd).
func wants_outline() -> bool:
	return is_boss


static func create(kind: String, parent: Node, pos: Vector3) -> Enemy:
	var e: Enemy
	match kind:
		"w": e = SkeletonWarrior.new()
		"a": e = SkeletonArcher.new()
		"g": e = SkeletonMage.new()
		"K": e = SkeletonKing.new()
		"L": e = Lich.new()
		"C": e = CinderColossus.new()
		"x": e = SkeletonBomber.new()
		"t": e = BoneSpitter.new()
		"s": e = BoneSpider.new()
		"f": e = FrostWraith.new()
		"j": e = PageWraith.new()   # the Whispering Library's own spirit (version 466)
		"e": e = CinderSkeleton.new()
		"d": e = DrownedSkeleton.new()
		"T": e = Tidecaller.new()
		"p": e = Sporeling.new()
		"r": e = Rootbinder.new()
		"S": e = Sporemother.new()
		"A": e = StarEater.new()   # the Starfall Abyss's own boss (version 268)
		"v": e = VoidWalker.new()   # the Starfall Abyss's own skeleton (version 269)
		"u": e = ClockworkSkeleton.new()   # the Clockwork Foundry's own skeleton (version 270)
		"l": e = HushKeeper.new()   # the Whispering Library's own skeleton (version 271)
		"z": e = GeodeGuard.new()   # the Amethyst Mine's own skeleton (version 272)
		"y": e = TombMummy.new()   # the Sandfall Tomb's own skeleton (version 273)
		"P": e = SandPharaoh.new()   # the Sandfall Tomb's own boss (version 274)
		"M": e = CrystalTyrant.new()   # the Amethyst Mine's own boss (version 275)
		"B": e = Archivist.new()   # the Whispering Library's own boss (version 276)
		"k": e = InkDouble.new()   # the Archivist's Mirror Page: the hero's ink double (version 276)
		"F": e = Forgemaster.new()   # the Clockwork Foundry's own boss (version 281)
		"J": e = Phylactery.new()   # the Lich's soul gem (hard-pass fix 4b)
		# The Blood Moon event (events.gd, version 134).
		"b": e = Bloodbat.new()
		"h": e = MoonHowler.new()
		"Q": e = BloodQueen.new()
		"q": e = QueenShade.new()
		# The Frostfall event (version 243).
		"o": e = SnowRoller.new()
		"n": e = BellRinger.new()
		"i": e = GiftThief.new()
		"Y": e = Krampus.new()
		# Lantern Night (January 2027).
		"D": e = BoneDragon.new()
		"N": e = DragonLink.new()
		"c": e = LionDancer.new()
		"R": e = Rocketeer.new()
		"E": e = Glutton.new()   # the Bone Feast's own (feast_hall.gd, build 973)
		"H": e = BoneStag.new()   # Hunter's Week's own (hunt_hall.gd, build 984)
		"O": e = Jackalope.new()   # Hunter's Week's prey (hunt_horn.gd, build 985)
		_: e = SkeletonMinion.new()
	e.team = Team.UNDEAD
	parent.add_child(e)
	e.global_position = pos
	e._setup()
	if e.is_boss and e.visual:
		e.visual.set_moves(kind)   # (build 992: its own big moves)
	if kind == "N":
		# (a link of the bone dragon: the dragon dresses it and gives it its health)
		Fx.dust(pos, 4)
		return e
	if not e.is_boss and e.visual:
		# Version 365 (visual review v357 fix 7): skeletons a fifth bigger, near the hero's
		# size; from the run camera they were small grey shapes. (Their reach is unchanged.)
		e.visual.scale *= FOE_GROW
		e.center_height *= FOE_GROW
		# Version 577 (review of 567, fix 5): each one its own size, build, stance and extra.
		CrowdVariety.vary(e)
		e._pick_walk()
	# Deeper floors make skeletons tougher and a little quicker.
	# Bosses get an extra 30% per floor on top, up to 2.2x from floor 5 (version 124: uncapped,
	# the floor 20 King took 18 minutes). The tutorial's King has 50% (version 169, was 70%).
	# (Game.strength_floor(): floor 3's strength in the Free Dive's floor 6, version 280.)
	var boss_scale := minf(2.2, 1.0 + 0.3 * (Game.strength_floor() - 1)) * (0.5 if Game.first_run else 1.0)
	e.init_health(e.max_health * Game.health_scale() * (boss_scale if e.is_boss else (1.0 if kind == "J" else 1.0 + Game.wake(Game.Wakes.TOUGH))))
	e.move_speed *= Game.speed_scale()
	e._bar = HealthBar.attach(e)
	Fx.dust(pos, 18)
	return e


## How much bigger than their build every skeleton but a boss is drawn (version 365).
const FOE_GROW := 1.2

## Version 622 (12-critic review of 609, fix 3: "every grunt moves alike: one KayKit rig with
## one shared walk"; "each with its own walk: drowned shamble, clockwork hop, wraith glide,
## miner scuttle"): a skeleton kind (or a floor's crowd) walks its own way. Each walk is a
## different animation for the legs and its own body motion in _liven:
##  drag     the Sandfall Tomb's mummies: arms out, a lurch onto the good leg and a slow drag
##           of the other, leaning onto the dragging side, a puff of sand behind it,
##  hop      the Foundry's clockworks: feet together, stiff hops with a snap forward at each,
##  glide    wraiths and the Abyss's void walkers: no steps at all, a slow sway, leaning in,
##  stomp    the Mine's geode guards: slow heavy strides, a big roll from side to side,
##  shamble  the Drowned Vault's crowd: a slow lopsided sway, arms out, waterlogged,
##  scuttle  the Mine's crowd: quick short steps, low and hunched.
var walk_style := ""
const WALKS := {
	"drag": "Walking_D_Skeletons",
	"hop": "Jump_Idle",
	"glide": "Idle",
	"stomp": "Walking_A",
	"shamble": "Walking_D_Skeletons",
	"scuttle": "Walking_C",
	# Version 673 (12-critic review of 662, fix 2): the rest of the floors' crowds (PlaceGait)
	"shiver": "Walking_A",          # the Ossuary's: frozen stiff, quick short steps, a shiver
	"stagger": "Walking_D_Skeletons",   # the Catacomb's: slumped, staggering side to side
	"loll": "Walking_C",            # the Grotto's: lopsided, a slow lolling roll
	"hover": "Idle",                # the Library's page wraiths and the Abyss's drifters: no steps
	"clank": "Walking_B",           # the Foundry's clockworks: stiff heavy steps, a puff of steam
}
var _drag_side := 1.0
var _walk_ph := 0.0
## (v673) how high a hovering walk floats (PlaceGait), and the last step of a clanking one
var _hover_lift := 0.0
var _clank_up := 0.0

func _pick_walk() -> void:
	if is_boss or visual == null:
		return
	if walk_style == "":
		# A floor's own crowd: most of it, not all (a few still march the plain way).
		var r := randf()
		if Floors.drowned() and r < 0.7:
			walk_style = "shamble"
		elif Floors.sandfall() and r < 0.6:
			walk_style = "drag"
		elif Floors.index(Game.floor_num) == Floors.MINE and r < 0.6:
			walk_style = "scuttle"
	if walk_style == "" or visual._anim == null:
		return
	_drag_side = 1.0 if randf() < 0.5 else -1.0
	var n: String = WALKS.get(walk_style, "")
	if n != "" and visual._anim.has_animation(n):
		visual._anim_names["run"] = n
		visual._anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		if visual._moving:
			visual._play("run")

## (v708) how much bigger the walk is than it was: the side to side sway, the bob, the lean
const WALK_BIG := 2.2
const WALK_BOB := 1.8
const WALK_LEAN := 1.45
const WALK_WIDE := 1.4   # (the walks that already swayed wide: a stomp, a shamble, a stagger, a loll)
var _live_t := randf() * 10.0
## Version 577 (fix 5): this skeleton's own step speed, lean and hunch (crowd_variety.gd).
var _gait := 1.0
var _lean := 0.0
var _hunch := 0.0
var _live_step := 0.0
var _live_rear := 0.0


## Version 365 (visual review v357 fix 7, "livelier skeletons"): a skeleton bounces on each
## step and leans into its run, swaying side to side; standing, it breathes; winding up a
## swipe, it rears back. (Bosses have their own moves.) Scripts that lift the body (a
## hover, a hop) set or add to visual.position.y after this.
func _liven(delta: float) -> void:
	if is_boss or visual == null:
		return
	_live_t += delta
	var moving := visual._moving and _frozen_left <= 0.0
	_live_step = move_toward(_live_step, 1.0 if moving else 0.0, delta * 5.0)
	_live_rear = move_toward(_live_rear, 1.0 if is_instance_valid(_swipe) else 0.0, delta * 4.0)
	# Version 708 (fix 5 of the 12-critic review of 686: "the 673 walks show in no still or
	# 0.08 s strip": "a head bob two to three times bigger, a lean"): each step bobs, sways
	# and leans about twice as far (WALK_BIG), so the walk shows from the run camera.
	visual.position.y = absf(sin(_live_t * 8.5 * _gait)) * 0.11 * WALK_BOB * _live_step + sin(_live_t * 2.4) * 0.02 * (1.0 - _live_step)
	if elite_move == "mender":
		visual.position.y = MENDER_FLOAT + sin(_live_t * 2.2) * 0.09   # (v508: it floats; no steps)
	visual.rotation.x = -0.17 * WALK_LEAN * _live_step + 0.3 * _live_rear - _hunch
	visual.rotation.z = sin(_live_t * 4.25 * _gait) * 0.09 * WALK_BIG * _live_step + _lean
	if elite and _tell_kind == "" and _m2_run <= 0.0:
		_elite_idle(1.0 - _live_step)
	if walk_style != "" and elite_move != "mender":
		_walk_style(delta)
	if _recoil_left > 0.0:
		# Version 604 (review of 598, fix 6: "no still shows a skeleton shoved or squashed"):
		# a hit snaps the skeleton back away from the blow, and it rights itself.
		# Version 639 (12-critic review of 633, fix 1: "a heavy brute takes 33, then 66, and
		# never moves"; "every blow that doesn't kill tilts the whole body about 15 degrees away
		# and slides it about 0.3 m whatever its weight"): the tip snaps out in two frames,
		# holds for two more, then springs back, so a still a frame or three after the blow
		# shows the body thrown back (the old tip faded from its first frame); and a body too
		# heavy to be shoved that far is slid back by its picture and springs home.
		_recoil_left -= delta
		var rk := _recoil_curve(RECOIL_TIME - maxf(_recoil_left, 0.0))
		visual.rotation.x += _recoil.z * rk
		visual.rotation.z -= _recoil.x * rk
		visual.position.x = _slide.x * rk
		visual.position.z = _slide.z * rk
		if _recoil_left <= 0.0:
			visual.position.x = 0.0
			visual.position.z = 0.0
	if _whirl_left > 0.0:
		# Version 556 (review of 552, fix 2, "the Whirlwind shows no payoff"): caught in the
		# Barbarian's blades, a skeleton is lifted off its feet and tumbles round in the spin
		# until it ends (the blast then throws it out).
		_whirl_left -= delta
		var lift := clampf(_whirl_left / 0.12, 0.0, 1.0)
		visual.position.y += (0.6 + 0.12 * sin(_live_t * 11.0)) * lift
		visual.rotation.z += 0.55 * sin(_live_t * 9.0) * lift
		visual.rotation.x += 0.45 * lift
	if _thrown_left > 0.0:
		# Version 425 (re-review of v420, fix 7): thrown by a special, it flies up in an arc,
		# tipped over backwards, and lands with a bump of dust.
		_thrown_left -= delta
		var k := 1.0 - maxf(_thrown_left, 0.0) / THROWN_TIME
		var up := sin(k * PI)
		visual.position.y += up * _thrown_h
		visual.rotation.x += 1.1 * up
		if _thrown_left <= 0.0 and not dead:
			Fx.dust(global_position, 10)
			Fx.dust_ring(global_position, Color(0.75, 0.7, 0.66, 0.6), 1.3, 18, 0.4)   # (v494: lands in a ring of dust)


## Version 707 (12-critic review of 686, fix 5: "plus an idle with character"): standing, each
## elite kind moves its own way, so it reads before it acts: the Fury's shoulders heave with
## each snorting breath, the Burst rocks on its feet like the keg it is, the Splitter's two
## halves twitch against each other, the Mender sways with its lantern, the Warded shifts its
## weight behind its shield. `k`: how still it stands (1 = standing, 0 = on the move).
func _elite_idle(k: float) -> void:
	if k <= 0.01:
		return
	var t := _live_t
	match elite_move:
		"fury":
			var br := pow(absf(sin(t * 3.1)), 3.0)
			visual.rotation.x += (0.12 * br - 0.04) * k
			visual.position.y += 0.06 * br * k
		"burst":
			visual.rotation.z += 0.11 * sin(t * 2.7) * k
			visual.position.y += 0.035 * absf(sin(t * 5.4)) * k
		"split":
			var ph := fmod(t, 1.9)
			if ph < 0.24:
				visual.rotation.z += sin(ph / 0.24 * PI * 3.0) * 0.16 * k
		"mender":
			visual.rotation.z += 0.07 * sin(t * 1.7) * k
		"ward":
			visual.rotation.z += 0.05 * sin(t * 1.3) * k
			visual.rotation.x += 0.04 * sin(t * 2.6) * k


## v604: how long a hit's snap back lasts, and how far it tips the skeleton (radians).
## (v639: 0.3 s: out in 0.06 s, held to 0.12 s, back by 0.3 s; about 17 degrees)
## (v670, review of 662 fix 1: "push and squash can't be seen at phone distance; struck
## bodies hold their spot": tipped about 23 degrees, held a little longer, back by 0.34 s)
const RECOIL_TIME := 0.34
const RECOIL_TILT := 0.4
const RECOIL_OUT := 0.06
const RECOIL_HOLD := 0.15
## v639: how far a blow seems to slide any body that is not a boss (its picture makes up
## what its weight takes off the real shove), metres. (v670: half a metre, was 0.3; a blow
## landing while the last one still holds slides it half as far, so a hail of knives
## doesn't leave the picture parked away from the body.)
const SLIDE_SEEN := 0.5
var _recoil_left := 0.0
var _recoil := Vector3.ZERO   # the tip, in the model's own turn (x: sideways, z: back)
var _slide := Vector3.ZERO    # (v639) the picture's slide, in the body's own space
var _last_shove := 0.0        # (v639) the speed the last blow shoved it with

## v639: how far into its snap back a hit is, `t` seconds after it landed (0..1).
static func _recoil_curve(t: float) -> float:
	if t < RECOIL_OUT:
		return ease(t / RECOIL_OUT, 0.4)
	if t < RECOIL_HOLD:
		return 1.0
	var u := clampf((t - RECOIL_HOLD) / (RECOIL_TIME - RECOIL_HOLD), 0.0, 1.0)
	return 1.0 - u * u * (3.0 - 2.0 * u)

## Tips the model away from a blow along `dir` (world), `k` times the usual, and squashes it.
func _recoil_from(dir: Vector3, k := 1.0) -> void:
	if is_boss or visual == null or dir.length_squared() < 0.0001:
		return
	dir.y = 0.0
	var local := (global_basis.orthonormalized() * Basis(Vector3.UP, visual.rotation.y)).inverse() * dir.normalized()
	_recoil = local * RECOIL_TILT * k
	var still_held := _recoil_left > RECOIL_TIME - RECOIL_HOLD
	_recoil_left = RECOIL_TIME
	# (v639: the real shove slides it v*v/80 m; the picture makes up the rest of SLIDE_SEEN,
	# so an elite or a brute is seen to give as much as a plain skeleton)
	var v := _last_shove
	var real := v * v / 80.0
	var seen := SLIDE_SEEN * (0.5 if still_held else 1.0)
	var extra := clampf(seen * minf(k, 1.3) - real, 0.0, SLIDE_SEEN * 1.3)
	_slide = global_basis.orthonormalized().inverse() * (dir.normalized() * extra)
	_slide.y = 0.0
	if _vis_scale == Vector3.ZERO:
		_vis_scale = visual.scale
	if _scale_tw:
		_scale_tw.kill()
	_scale_tw = visual.create_tween()
	_scale_tw.tween_property(visual, "scale", _vis_scale * Vector3(1.0 + 0.13 * k, 1.0 - 0.15 * k, 1.0 + 0.13 * k), 0.035)
	_scale_tw.tween_property(visual, "scale", _vis_scale, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


var _whirl_left := 0.0

## Version 556: held up in the Whirlwind for `t` more seconds (renewed each spin tick).
func whirled(t: float) -> void:
	if not is_boss:
		_whirl_left = maxf(_whirl_left, t)


## Version 425 (fix 7): how long a skeleton a special hits is in the air.
const THROWN_TIME := 0.7   # (v494, review of 489 fix 5: 0.5 s in the air was missed by most stills)
var _thrown_left := 0.0
var _thrown_h := 0.0

## Thrown up and back by a hero's special (bosses only rock, see _liven).
func thrown(height: float) -> void:
	if is_boss or dead or visual == null:
		return
	_thrown_left = THROWN_TIME
	_thrown_h = height


func _setup() -> void:
	pass


func display_name() -> String:
	return "Skeleton"


## A readable name for this kind of skeleton, e.g. "Skeleton Warrior" (for the run report).
func kind_name() -> String:
	if is_boss:
		return display_name()
	var n := str(get_script().get_global_name())
	var out := ""
	for i in n.length():
		if i > 0 and n[i] == n[i].to_upper() and n[i] != n[i].to_lower():
			out += " "
		out += n[i]
	if elite and elite_move != "":
		return "Elite %s %s" % [ELITE_MOVES[elite_move].word, out]
	return ("Elite " if elite else "") + out


## Turns this skeleton into a purple elite (gold until version 116, the colour of coins and
## of the Crypt Pass hero). `pick` chooses its move (ELITE_MOVES); left empty, one is drawn
## from the room's dice, so the Daily Crypt's elites are the same for everyone.
## How much bigger a sculpted elite is drawn than its skeleton (the code-built elites' own
## builds are in ELITE_BODY).
const ELITE_SCULPT_SCALE := 1.42   # (766 review fix 1: was 1.3; "the Warded is the same size as its neighbours")

## Puts the elite kind's sculpted body (art/original/foes/elite_<move>.glb) on this
## skeleton's bones; false when there is none (or the game runs with `kaykitfoes`).
func _elite_sculpt() -> bool:
	var sid := "elite_" + elite_move
	if elite_move == "" or not FoeSculpt.has(sid) or visual == null or visual._model == null:
		return false
	var skel := Art._find_skeleton(visual._model)
	if skel == null or not FoeSculpt.dress_skel(skel, FoeSculpt.path(sid)):
		return false
	# Version 578 (fix 6, "the Mender looks like a stretched green tube"): the sculpt is its
	# own build. The skeleton kind's bone shape (the Drowned Skeleton's wide chest and short
	# legs, the crowd's smaller skull) pulled the sculpt out of shape, so it goes, and the
	# bones get their own size back.
	for c in skel.get_children():
		if c is BodyShape:
			for i: int in (c as BodyShape).scales:
				skel.set_bone_pose_scale(i, skel.get_bone_rest(i).basis.get_scale())
			c.queue_free()
	skel.scale *= float(FoeSculpt.SIZE.get(sid, 1.0))
	visual.rescan_meshes()
	return true


func make_elite(pick := "") -> void:
	elite = true
	elite_move = pick if pick != "" else _pick_move()
	init_health(max_health * (WARD_HEALTH if elite_move == "ward" else ELITE_HEALTH))
	contact_damage *= 1.3
	knockback_scale *= 0.5
	radius *= 1.3   # (v437: was 1.15 under a 1.38x body, so it stood half inside the hero)
	drop_chance = maxf(drop_chance, 0.5)
	# Version 404 (re-review of v400, fix 4): a third bigger (was 1.22), and its edges glow
	# in its own kind's colour, wider, so a Fury, Splitter or Burst reads from across the room
	# (all five had the same faint purple edge).
	# Version 436 (re-review of v428, fix 8, "elites by body, not only a crown"): bigger still
	# (1.32 before), a bold outline in its kind's colour round the whole body (the dark
	# ink line the hero and bosses wear, pulsing toward white), and a solid ring of that
	# colour round its floor sign.
	# Version 508 (review of 499, fix 9, "elite bodies"): each kind its own build, not one
	# skeleton scaled up: the Burst squat and wide (a walking keg), the Fury a hulk, the
	# Mender slight and floating off the floor (see _liven), the Splitter and the Warded as before.
	# Version 554 (12-critic review of 539, art: "a sculpted body for each elite type"): each
	# kind wears its own sculpted body over the skeleton it was (the Fury a horned berserker,
	# the Burst a quill-backed keg bomber, the Splitter a skeleton cracked in two, the Mender a
	# hooded healer with a lantern staff, the Warded a crystal-armoured guard), so its own
	# body names it and the code-built pieces stay off.
	CrowdVariety.undo(self)   # (v577: an elite keeps its kind's own build, not a runt's)
	var sculpted := _elite_sculpt()
	visual.scale *= (Vector3.ONE * ELITE_SCULPT_SCALE) if sculpted else ELITE_BODY.get(elite_move, Vector3.ONE * 1.38)
	# Version 372 (visual review fix 5): no purple wash. A purple glow round its edges and a
	# purple pool with the kind's sign on the floor, and the kind's own pieces (EliteParts).
	var own: Color = ELITE_MOVES[elite_move].col if ELITE_MOVES.has(elite_move) else Color(0.78, 0.38, 1.0)
	# Version 578 (12-critic review of 567, fix 6: "three elites side by side read as yellow,
	# orange and red static"): a sculpted elite keeps its own colours. No wash of the kind's
	# colour over the whole body and no jagged coloured line round every spike: the plain dark
	# ink line, a thin edge of its colour, and its own parts glowing (the Burst's fuses, the
	# Fury's ember eyes, the Mender's runes, the Splitter's seam, the Warded's ice runes:
	# art/original/foes/elite_*_glow.webp, tools/blender/elite_glow.py). The floor ring and
	# its sign still carry the kind's colour.
	visual.line_ink = Color(0, 0, 0, 0) if sculpted else own
	visual.hit_ink = own   # (v596: its hits and its faded edge in its kind's colour)
	visual.outline_me = true
	if sculpted:
		# (v648, 12-critic review of 633, fix 3: "a rim colour that stands off the floor": the
		# faint thin edge (0.4, power 4) was lost on busy floors; a clear edge of its kind's
		# colour, still no wash over the body)
		visual.set_rim(Color(own, 0.45 if elite_move == "ward" else 0.72), 2.8)   # (v672: the Warded's pale edge dimmer)
	else:
		visual.set_rim(Color(own, 0.85), 2.3)
	_pool = U.floor_quad(self, Vector2(EliteParts.SIGN, EliteParts.SIGN), EliteParts.sign_mat(elite_move), Vector3(0, 0.05, 0))
	_parts = {} if sculpted else EliteParts.dress(self, elite_move)
	# Version 439 (12-critic review fix 7): no floating crown (v424-v438). It hung under the
	# top bar and piled onto the hero; the kind's own body part (flaming horns, a powder keg,
	# a split skull and its twin, a healer's standard, shield plates) names it instead.
	_tag_over = EliteParts.top_of(self) + 0.5
	if _bar:
		_bar.queue_free()
		_bar = HealthBar.attach(self)
	if elite_move == "":
		return
	var info: Dictionary = ELITE_MOVES[elite_move]
	_tag = Label3D.new()
	_tag.text = info.tag
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.fixed_size = true
	_tag.pixel_size = 0.0006
	_tag.font_size = 25   # (v395: was 34, and it sat on the elite's own helmet)
	_tag.outline_size = 13   # (a heavy dark edge: green on a green floor still reads)
	_tag.modulate = info.col
	_tag.outline_modulate = Color(0.06, 0.02, 0.08)
	if Hud.UI_FONT:
		_tag.font = Hud.UI_FONT
	# Version 395 (visual review of v388, fix 8): the tag is smaller and lies at its feet, on
	# the screen under the body (see _place_tag), not on its head: the body parts name it.
	_tag.top_level = true
	# Version 387 (visual review of v383, fix 7): drawn after the bodies and shots, so a
	# skeleton walking past never covers it.
	_tag.render_priority = 30
	_tag.outline_render_priority = 29
	_tag.visible = false   # shown once it has climbed out of the floor
	add_child(_tag)
	# Version 404 (re-review of v400, fix 4): the name sits on a dark pill with the kind's
	# own little picture (tags in colour straight on the floor were unreadable on some floors).
	var font: Font = Hud.UI_FONT if Hud.UI_FONT else ThemeDB.fallback_font
	var tw := font.get_string_size(str(info.tag), HORIZONTAL_ALIGNMENT_LEFT, -1, _tag.font_size).x + float(_tag.outline_size)
	_tag_pill = Sprite3D.new()
	_tag_pill.texture = _pill_texture(int(tw) + 64, info.col)
	_tag_icon = Sprite3D.new()
	var icon := Hud.tip_picture("elite_" + elite_move)
	elite_icon = icon
	_tag_icon.texture = icon
	for sp: Sprite3D in [_tag_pill, _tag_icon]:
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.no_depth_test = true
		sp.fixed_size = true
		sp.top_level = true
		sp.shaded = false
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		_tag.add_child(sp)
	_tag_pill.pixel_size = _tag.pixel_size
	_tag_pill.render_priority = 28
	_tag_icon.render_priority = 31
	_tag_icon.visible = icon != null
	if icon:
		_tag_icon.pixel_size = _tag.pixel_size * 44.0 / float(icon.get_height())
	_tag_shift = 22.0   # the name moves right of the picture
	_tag_tick = Sprite3D.new()
	_tag_tick.texture = _tick_texture()
	_tag_tick.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag_tick.no_depth_test = true
	_tag_tick.fixed_size = true
	_tag_tick.top_level = true
	_tag_tick.shaded = false
	_tag_tick.pixel_size = _tag.pixel_size
	_tag_tick.render_priority = 27
	_tag_tick.modulate = Color(info.col, 1.0)
	_tag_tick.visible = false
	_tag.add_child(_tag_tick)
	preload("res://scripts/world_marks.gd").hide_3d(_tag)   # (v440: the name is drawn flat by WorldMarks)
	if elite_move == "ward":
		_ward_hits = WARD_HITS
		# (v372: clear in the middle, bright at the edge, so the skeleton inside still shows)
		_bubble_mat = U.unlit(Color(info.col, 0.14)).duplicate() as StandardMaterial3D
		# Version 387 (fix 7): a solid band of the ward's colour round the bubble's edge,
		# painted over the floor (added light vanished on pale floors), with a dark line out.
		_bubble_mat.next_pass = EliteParts.ward_rim(Color(0.3, 0.68, 1.0))   # (deeper than the pale tag, so it reads on pale floors)
		_bubble = U.sphere(self, maxf(0.85, radius * 1.55), _bubble_mat, Vector3(0, center_height * 1.05, 0))
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bubble.visible = false   # with the tag, once it is out of the floor


## The tutorial's elites stay plain. Bloodbats come in threes and never split.
func _pick_move() -> String:
	if Game.first_run:
		return ""
	var bag := ELITE_MOVES.keys()
	if self is Bloodbat:
		bag.erase("split")
	# Version 278: a move already on the field is drawn last, so the elites of a wave differ
	# (floor 10's 30% elites drew four Menders at once in the review run).
	var fresh := bag.duplicate()
	for a: Actor in Actor.all:
		if a != self and a is Enemy and not a.dead:
			fresh.erase((a as Enemy).elite_move)
	if not fresh.is_empty():
		bag = fresh
	return bag[Game._room_rng.randi() % bag.size()]


## v622: the body's own motion for this skeleton's walk (see WALKS), over the plain one.
func _walk_style(delta: float) -> void:
	var s := _live_step
	match walk_style:
		"drag":
			var was := _walk_ph
			_walk_ph = fposmod(_walk_ph + delta * 1.7 * _gait, 1.0)
			var lurch := sin(clampf(_walk_ph / 0.35, 0.0, 1.0) * PI)   # (up on the good leg, quick)
			visual.position.y = lurch * 0.12 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = (0.15 + 0.07 * WALK_BIG * (1.0 - lurch)) * _drag_side * s + _lean
			visual.rotation.x = -0.22 * s + 0.3 * _live_rear - _hunch
			if s > 0.5 and was < 0.5 and _walk_ph >= 0.5 and Game.alive_enemies < 14:
				Fx.dust(global_position - global_basis.z * -0.35 + global_basis.x * 0.25 * _drag_side, 3)   # (the dragged foot)
		"hop":
			_walk_ph = fposmod(_walk_ph + delta * 2.3 * _gait, 1.0)
			var up := pow(sin(_walk_ph * PI), 0.7)
			visual.position.y = up * 0.26 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = _lean   # (stiff: no sway)
			visual.rotation.x = (-0.06 - 0.16 * (1.0 if _walk_ph < 0.18 else 0.0)) * s + 0.3 * _live_rear - _hunch   # (a snap forward as it springs)
		"glide":
			visual.position.y = sin(_live_t * 1.8) * 0.04
			visual.rotation.x = -0.26 * s + 0.3 * _live_rear - _hunch
			visual.rotation.z = sin(_live_t * 1.3 * _gait) * 0.06 + _lean
		"stomp":
			var ph := _live_t * 4.6 * _gait
			visual.position.y = absf(sin(ph)) * 0.07 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(ph) * 0.15 * WALK_WIDE * s + _lean
			visual.rotation.x = -0.08 * s + 0.3 * _live_rear - _hunch
		"shamble":
			visual.position.y = absf(sin(_live_t * 5.2 * _gait)) * 0.06 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(_live_t * 2.6 * _gait) * 0.19 * WALK_WIDE * s + _lean
			visual.rotation.x = -0.1 * s + 0.3 * _live_rear - _hunch
		"scuttle":
			visual.position.y = absf(sin(_live_t * 13.0 * _gait)) * 0.05 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(_live_t * 6.5 * _gait) * 0.05 * WALK_BIG * s + _lean
			visual.rotation.x = -0.3 * s + 0.3 * _live_rear - _hunch
		# Version 673 (12-critic review of 662, fix 2: "each floor's own body shape and walk"):
		# the body's motion under each floor's carriage (PlaceGait poses the limbs).
		"hover":   # floating off the floor, bobbing slowly, leaning into its drift
			visual.position.y = _hover_lift + sin(_live_t * 1.8) * 0.07 * WALK_BOB
			visual.rotation.x = -0.14 * s + 0.3 * _live_rear - _hunch
			visual.rotation.z = sin(_live_t * 1.3 * _gait) * 0.07 * WALK_BIG + _lean
		"clank":   # upright and stiff; each heavy step drops hard, with a puff from the boiler
			var ph := _live_t * 4.0 * _gait
			var up := absf(sin(ph))
			visual.position.y = pow(up, 0.6) * 0.1 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(ph) * 0.05 * WALK_BIG * s + _lean
			visual.rotation.x = 0.03 * s + 0.3 * _live_rear - _hunch * 0.3
			if s > 0.5 and up < 0.12 and _clank_up >= 0.12 and Game.alive_enemies < 14:
				var puff = get_meta("gait_puff", null)
				if puff is Node3D and is_instance_valid(puff):
					Fx.dust((puff as Node3D).global_position, 3)
			_clank_up = up
		"shiver":   # quick short stiff steps, trembling all over
			visual.position.y = absf(sin(_live_t * 11.0 * _gait)) * 0.04 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(_live_t * 40.0) * 0.03 + _lean
			visual.rotation.x = -0.12 * s + 0.3 * _live_rear - _hunch
		"stagger":   # slumped forward, staggering from side to side
			visual.position.y = absf(sin(_live_t * 4.2 * _gait)) * 0.07 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(_live_t * 2.1 * _gait) * 0.16 * WALK_WIDE * s + _lean
			visual.rotation.x = -0.24 * s + 0.3 * _live_rear - _hunch
		"loll":   # a slow, heavy roll from side to side under its growths
			visual.position.y = absf(sin(_live_t * 3.2 * _gait)) * 0.05 * WALK_BOB * s + sin(_live_t * 2.4) * 0.02 * (1.0 - s)
			visual.rotation.z = sin(_live_t * 1.6 * _gait) * 0.2 * WALK_WIDE * s + _lean
			visual.rotation.x = -0.08 * s + 0.3 * _live_rear - _hunch


## Version 621 (12-critic review of 609, fix 3: "the elites have no move of their own: the
## Burst walks, gets hit and flashes exactly like a grunt"; "one signature animated move per
## elite with a 0.5 s body tell"): before its move an elite stops and shows it with its body.
## The Fury beats its chest and swells before it goes berserk; the Mender raises its lantern
## staff high before each mend; the Warded plants its shield before its bubble regrows. (The
## Burst's keg swells and spits from its fuse as it dies, the Splitter's halves crawl apart:
## see _keg_swell and _split.)
const TELL := 0.5
var _tell_left := 0.0
var _tell_kind := ""
var _tell_t := 0.0
const TELL_POSES := {
	"fury": ["Taunt", 0.55],          # the chest beat, arms flexed
	"mend": ["Spellcast_Raise", 0.5],  # the staff up high
	"ward": ["Block", 0.6],            # the shield planted
	# (v648: each elite kind's second move, see _second_tick)
	"leap": ["2H_Melee_Attack_Chop", 0.3],   # the Fury crouched, weapon up, to spring
	"toss": ["Throw", 0.35],                 # the Burst's arm back with a keg
	"shards": ["Spellcast_Shoot", 0.35],     # the Splitter's arms thrown forward
	"flare": ["Spellcast_Raise", 0.55],      # the Mender's lantern raised high
	"bash": ["Block", 0.6],                  # the Warded's shield set to charge
}

## Version 674: each move's wind-up as a body shape: [scale, lean, draw back, rise] (lean > 0
## rears back, < 0 leans in; draw back: metres it pulls its body back from where it faces;
## rise: metres it lifts), reached over WIND_TIME and held to the end of the tell. From the
## game's high camera a crouch alone hardly shows, so the bodies also swell and step back.
const WIND_TIME := 0.4
const WIND_SHAPE := {
	"fury": [Vector3(1.26, 1.14, 1.26), 0.28, 0.0, 0.0],     # swelling, chest out
	# (v707, review of 686, fix 5: "one hand-keyed signature move per elite with 25-30% squash
	# and stretch"; "a wind-up that changes the shape seen from above": wider, lower, further)
	"leap": [Vector3(1.42, 0.56, 1.42), -0.52, 0.45, 0.0],   # squashed low and wide, horns forward
	"toss": [Vector3(0.88, 1.24, 0.88), 0.4, 0.22, 0.14],    # drawn up tall, the keg lifted overhead
	"shards": [Vector3(1.46, 0.86, 1.46), 0.0, 0.0, 0.0],    # bulging round its glowing crack
	"flare": [Vector3(0.9, 1.24, 0.9), 0.18, 0.0, 0.22],     # drawn up tall, lifting, the lantern high
	"mend": [Vector3(0.9, 1.18, 0.9), 0.14, 0.0, 0.16],
	"ward": [Vector3(1.18, 0.82, 1.18), -0.2, 0.12, 0.0],    # set low behind the shield
	"bash": [Vector3(1.2, 0.74, 1.2), -0.44, 0.4, 0.0],      # head down, low, drawn back to charge
}
var _stamped := false


func _tell(kind: String) -> void:
	_tell_kind = kind
	_tell_left = TELL
	_tell_t = 0.0
	_flinch_left = maxf(_flinch_left, TELL + 0.05)   # (it stands still for it: the opening)
	var col: Color = ELITE_MOVES[elite_move].col if ELITE_MOVES.has(elite_move) else Color.WHITE
	if visual:
		var p: Array = TELL_POSES[kind]
		visual.wind_pose(str(p[0]), float(p[1]))
	# Version 674 (12-critic review of 662, fix 2: "both moves are a slide or pop over a floor
	# marking"; "a 0.4 s body wind-up: the Fury crouches, the Burst rears back, the Warded
	# stamps, the Mender lifts its lantern high"): the whole body winds up (WIND_SHAPE).
	if visual:
		if _scale_tw:
			_scale_tw.kill()
		if _vis_scale == Vector3.ZERO:
			_vis_scale = visual.scale
		visual.scale = _vis_scale
	_stamped = false
	match kind:
		"toss":
			_lift_keg()
		"shards":
			_open_crack()
		"fury":
			Sfx.play("roar", 0.22, 0.75)   # (a low growl first; the roar comes when it breaks loose)
		"mend":
			Sfx.play("shimmer", 0.12, 0.9)
			Fx.magic(global_position + Vector3.UP * 0.3, col, 6)
		"ward":
			Sfx.play("shimmer", 0.15, 0.7)
			if _bubble:
				_bubble.visible = true
				_bubble.scale = Vector3.ONE * 0.08
				_bubble.create_tween().tween_property(_bubble, "scale", Vector3.ONE * 0.3, TELL).set_trans(Tween.TRANS_SINE)


func _tell_tick(delta: float) -> void:
	_tell_t += delta
	var col: Color = ELITE_MOVES[elite_move].col if ELITE_MOVES.has(elite_move) else Color.WHITE
	var k := clampf(_tell_t / TELL, 0.0, 1.0)
	if visual:
		visual.rotation.z = sin(_tell_t * 48.0) * 0.05 * k   # (trembling harder as it builds)
		# (v674) the body's own wind-up, eased in over the first 0.4 s and held
		var w: Array = WIND_SHAPE.get(_tell_kind, [Vector3.ONE, 0.0, 0.0, 0.0])
		var e := 1.0 - pow(1.0 - clampf(_tell_t / WIND_TIME, 0.0, 1.0), 2.0)
		if _vis_scale != Vector3.ZERO:
			visual.scale = _vis_scale * Vector3.ONE.lerp(w[0], e)
		visual.rotation.x += float(w[1]) * e
		if w.size() > 3:
			visual.position.y += float(w[3]) * e
			# (drawn back from where it faces; the model faces +Z, so back is -Z; on top of a
			# hit's slide while one shows)
			var back := Vector3(0, 0, -float(w[2]) * e)
			if _recoil_left > 0.0:
				visual.position.x += back.x
				visual.position.z += back.z
			else:
				visual.position.x = back.x
				visual.position.z = back.z
		if _tell_kind in ["bash", "ward"] and not _stamped and _tell_t > WIND_TIME * 0.75:
			# the Warded drops its shield to the floor and stamps
			_stamped = true
			Fx.dust_ring(global_position, Color(0.78, 0.74, 0.7, 0.7), 1.3, 18, 0.3)
			Fx.shockwave(global_position, col, 1.2, 0.25)
			Sfx.play("slam", 0.25, 1.3)
			Game.shake(0.05)
	match _tell_kind:
		"toss":
			# (v707) the lifted keg's fuse spits a fountain of sparks, faster as it burns down
			if is_instance_valid(_held_keg):
				var fz := _held_keg.get_node_or_null("Fuse") as Node3D
				if fz:
					if randf() < delta * (30.0 + 50.0 * k):
						Fx.sparks(fz.global_position, Color(1.0, 0.82, 0.32))
					fz.scale = Vector3.ONE * (1.4 + 0.9 * k + 0.4 * sin(_tell_t * 40.0))
		"shards":
			# (v707) the crack down its middle glows and opens wider as it builds
			if is_instance_valid(_crack):
				var e2 := 1.0 - pow(1.0 - clampf(_tell_t / WIND_TIME, 0.0, 1.0), 2.0)
				_crack.scale = Vector3(lerpf(0.3, 1.0, e2) * (0.85 + 0.15 * sin(_tell_t * 37.0)), 1.0, 1.0)
				for g in _crack_glow:
					if is_instance_valid(g[0]):
						(g[0] as StandardMaterial3D).emission_energy_multiplier = g[1] * (1.0 + 3.2 * e2 * (0.8 + 0.2 * sin(_tell_t * 31.0)))
				if randf() < delta * 20.0:
					Fx.magic(center() + Vector3(0, randf_range(-0.4, 0.5), 0), col, 1)
		"fury":
			if randf() < delta * 24.0:
				Fx.magic(center() + Vector3(randf_range(-0.4, 0.4), 0.3, randf_range(-0.4, 0.4)), col, 1)
		"mend":
			if randf() < delta * 18.0:
				Fx.magic(global_position + Vector3.UP * (center_height * 2.4 + 0.4), col, 1)   # (light gathers at the staff's head)
		"ward":
			if randf() < delta * 14.0:
				Fx.sparks(global_position + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)), col)
	_tell_left -= delta
	if _tell_left <= 0.0:
		var kind := _tell_kind
		_tell_kind = ""
		if visual:
			visual.rotation.z = 0.0
			visual.wind_release()
			if _recoil_left <= 0.0:
				visual.position.x = 0.0
				visual.position.z = 0.0
			# (v674) and lets go: a quick stretch out of the wind-up, then its own shape
			if _vis_scale != Vector3.ZERO:
				_scale_tw = visual.create_tween()
				_scale_tw.tween_property(visual, "scale", _vis_scale * Vector3(0.88, 1.2, 0.88), 0.06)
				_scale_tw.tween_property(visual, "scale", _vis_scale, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		match kind:
			"fury":
				_fury()
			"mend":
				_mend()
			"ward":
				_ward_up()
			"leap", "toss", "shards", "flare", "bash":
				_second_go(kind)


## A hurt skeleton the Mender would heal right now (so it only raises its staff for a mend).
func _mend_wanted() -> bool:
	for a: Actor in Actor.all:
		if a == self or a.team != team or a.dead or not (a is Enemy) or (a as Enemy).is_boss or not a.can_be_hit():
			continue
		if a.health >= a.max_health - 0.5 or (a as Enemy).elite_move == "mender":
			continue
		if Game._run_time - (a as Enemy)._mended_at < MEND_EVERY * 0.9:
			continue
		var d := a.global_position - global_position
		d.y = 0.0
		if d.length() <= MEND_RANGE + a.radius:
			return true
	return false


## Each frame once it is up and the fight is on: the move's own timers.
func _elite_tick(delta: float) -> void:
	elite_up = true
	if _tell_kind != "":
		_tell_tick(delta)
	elif _held_keg != null or _crack != null:
		_drop_held()   # (v707: a wind-up cut short leaves nothing hanging in the air)
	if _tag and not _tag.visible:
		# Version 296: the tag only until this kind of elite has been explained once.
		# v497 (review of 489, fix 8, "fewer words in fights"): and only on the first elite of
		# its kind in a run, for TAG_LIFE seconds; after that the body names it.
		_tag.visible = not Game.taught("elite_" + elite_move) and not Game.elite_tags_done.has(elite_move)
		if _tag.visible:
			Game.elite_tags_done[elite_move] = true
		if not _tag.visible:
			_tag.queue_free()
			_tag = null
		if _bubble and _ward_hits > 0:
			_bubble.visible = true
		if _in_view():
			Game._teach("elite_" + elite_move, ELITE_MOVES[elite_move].tip, 4.0, "elite_" + elite_move)
	elif _tag and Engine.get_process_frames() % 15 == 0 and not Game.taught("elite_" + elite_move) and _in_view():
		# Version 298: the line may have waited for a calmer moment (Game.TIP_GAP); try again.
		Game._teach("elite_" + elite_move, ELITE_MOVES[elite_move].tip, 4.0, "elite_" + elite_move)
	if _tag:
		_tag_age += delta
		_place_tag()
		_fade_tag(delta)
		if _tag_age > TAG_LIFE and _tag_a <= 0.0:
			_tag.queue_free()
			_tag = null
	if _parts.has("crown"):
		var cr := _parts.crown as Node3D
		# leaned back toward the camera's slant so it reads side-on as a crown (from above it
		# was a ring), turning slowly on its own axis whichever way the elite faces
		# (v437, fix 2: right by the hero the crown shrinks away, so it never sits on the hero)
		var near_k := 1.0 - 0.5 * HealthBar.near_hero(global_position)
		cr.global_basis = Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, Time.get_ticks_msec() * 0.0009) * Basis.from_scale(Vector3.ONE * near_k)
		cr.position.y = float(cr.get_meta("base_y", 3.0)) + sin(Time.get_ticks_msec() * 0.0025 + get_instance_id()) * 0.07
	if _parts.has("plates"):   # (v395) the Warded elite's shield plates are up while its bubble is
		(_parts.plates as Node3D).visible = _bubble != null and _bubble.visible
	_second_tick(delta)
	match elite_move:
		"fury":
			if not _furious and health < max_health * FURY_AT and _tell_kind == "":
				_tell("fury")
			elif _furious and randf() < delta * 10.0:
				Fx.magic(center(), ELITE_MOVES.fury.col, 1)
		"mender":
			if _parts.has("halo"):
				var halo := _parts.halo as Node3D
				halo.position.y = float(halo.get_meta("base_y", center_height * 2.0 + EliteParts.HALO_Y)) + sin(Time.get_ticks_msec() * 0.003 + get_instance_id()) * 0.06
			_mend_left -= delta
			if _mend_left <= TELL and _tell_kind == "" and _mend_wanted():
				_mend_left = MEND_EVERY + TELL
				_tell("mend")
			elif _mend_left <= 0.0:
				_mend_left = MEND_EVERY
		"ward":
			if _ward_hits <= 0 and _ward_regrown < WARD_REGROWS:
				_ward_left -= delta
				if _ward_left <= TELL and _tell_kind == "":
					_ward_left = 999.0   # (the tell brings the bubble up)
					_tell("ward")
			elif _bubble:
				var s := 1.0 + sin(Time.get_ticks_msec() * 0.004 + get_instance_id()) * 0.04
				_bubble.scale = Vector3(s, s, s)
				# (v483, review of 479 fix 4: the hero inside or by the bubble was washed pale
				# blue by it, a ghost under an arrow; it clears away as the hero comes close)
				_bubble.transparency = clampf(HealthBar.near_hero(global_position) * 1.2, 0.0, 0.85)


## Version 687 (12-critic review of 686: "the SPLITTER ELITE tip card plays while the only elite
## on screen is a BURST"): an elite's lesson waits until that elite is in the picture.
func _in_view() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and cam.is_position_in_frustum(global_position + Vector3.UP * 0.8)


## Version 278: the name tag fades out while it is up under the top bar (health, room and
## chain), so elites at the far wall don't write over the Bone Chain; it comes back as
## they walk down the room.
## The tag's place: on the floor just in front of its feet (toward the camera), whichever
## way the elite faces.
## Where an elite's name and its mark sit: just over its tallest piece (or its halo).
func elite_mark_at() -> Vector3:
	var over := (float((_parts.halo as Node3D).get_meta("base_y", 0.0)) + 1.3) if _parts.has("halo") and is_instance_valid(_parts.halo) \
		else (_tag_over if _tag_over > 0.0 else center_height * 2.0 + 0.8)
	return global_position + Vector3(0, over, 0)


func _place_tag() -> void:
	# Version 424 (re-review of v420, fix 5): over its head (over its crown), where the eye looks
	# for a name; on the floor at its feet it slid under the hero and the thumb buttons.
	# (v439: pinned just over its head, no crown in between, so the name sits on its owner)
	var over := (float((_parts.halo as Node3D).get_meta("base_y", 0.0)) + 1.3) if _parts.has("halo") and is_instance_valid(_parts.halo) \
		else (_tag_over if _tag_over > 0.0 else center_height * 2.0 + 0.8)
	_tag.global_position = global_position + Vector3(0, over, 0)
	if _tag_pill:
		_tag_pill.global_position = _tag.global_position
		_tag_icon.global_position = _tag.global_position
		_tag_tick.global_position = _tag.global_position


static var _pills := {}
static var _tick: ImageTexture

## A thin line 6 x 32 pixels, pale in the middle with dark edges (tinted by the elite's colour).
static func _tick_texture() -> ImageTexture:
	if _tick == null:
		var img := Image.create(6, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 6:
				img.set_pixel(x, y, Color(1, 1, 1, 1) if x in [2, 3] else Color(0.05, 0.03, 0.08, 0.85))
		_tick = ImageTexture.create_from_image(img)
	return _tick


## How far (pill pixels) this pill must move so it isn't on the hero (0 if it isn't): up over
## the elite's own head.
func _tag_off_hero(cam: Camera3D, base: float) -> float:
	var hero := Game.hero
	if hero == null or not is_instance_valid(hero) or hero.dead:
		return 0.0
	var vh := get_viewport().get_visible_rect().size.y
	var k := _tag.pixel_size * vh * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var me := cam.unproject_position(_tag.global_position) + Vector2(base * k, 0.0)
	var feet := cam.unproject_position(hero.global_position)
	var head := cam.unproject_position(hero.global_position + Vector3.UP * 2.2)
	var half_w := float(_tag_pill.texture.get_width()) * k * 0.5
	if absf(me.x - feet.x) > half_w + 34.0:
		return 0.0
	if me.y + 20.0 * k < head.y or me.y - 20.0 * k > feet.y + 14.0:
		return 0.0
	# Version 414 (re-review of v410, fix 4): up over the elite's own head, away from the hero
	# (under the hero's feet, it lay in the hero's ring)
	var top := cam.unproject_position(global_position + Vector3.UP * (center_height * 2.0 * visual.scale.y / 1.32 + 0.5))
	return (me.y - top.y) / k + 24.0

## A dark rounded pill `w` x 40 pixels with a thin edge in `col` (version 404).
static func _pill_texture(w: int, col: Color) -> ImageTexture:
	var key := "%d%s" % [w, col.to_html()]
	if _pills.has(key):
		return _pills[key]
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := h * 0.5
	var fill := Color(0.05, 0.03, 0.08, 0.9)
	var edge := Color(col.r, col.g, col.b, 0.85)
	for y in h:
		for x in w:
			var cx := clampf(float(x) + 0.5, r, float(w) - r)
			var d := Vector2(float(x) + 0.5 - cx, float(y) + 0.5 - r).length()
			var a := clampf(r - d, 0.0, 1.0)
			if a <= 0.0:
				continue
			var c := edge if d > r - 2.5 else fill
			img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * a))
	var t := ImageTexture.create_from_image(img)
	_pills[key] = t
	return t


func _fade_tag(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.hud == null:
		return
	var under := cam.unproject_position(_tag.global_position).y < Game.hud.top_band()
	_tag_a = move_toward(_tag_a, 0.0 if under or _tag_age > TAG_LIFE else 1.0, delta * (6.0 if _tag_age <= TAG_LIFE else 2.0))
	# Version 387 (fix 7): by the side of the screen the tag slides in, so it is never cut off.
	var vw := get_viewport().get_visible_rect().size.x
	if vw > 0.0:
		var sx := cam.unproject_position(_tag.global_position).x / vw
		var half := _tag.text.length() * 11.0 + 12.0
		_tag.offset.x = half if sx < 0.2 else (-half if sx > 0.8 else 0.0)
	if _tag_pill:
		var base := _tag.offset.x
		_tag.offset.x = base + _tag_shift
		_tag_pill.offset.x = base
		var icon_k := maxf(_tag_icon.pixel_size / _tag.pixel_size, 0.001)
		_tag_icon.offset.x = (base - _tag_pill.texture.get_width() * 0.5 + 26.0) / icon_k
		# Two elites side by side: the later one's pill steps down a row, so the names
		# never run into each other.
		# And a pill that would lie on the hero moves down under the hero's feet instead
		# (it used to fade over the hero, unreadable, and hid the hero's ring).
		var goal := 46.0 * _tag_row(cam)   # (v424: a second elite's pill one row higher)
		_tag_y = move_toward(_tag_y, goal, delta * 400.0)
		_tag.offset.y = _tag_y
		_tag_pill.offset.y = _tag_y
		_tag_icon.offset.y = _tag_y / icon_k
		var gap := -_tag_y - 20.0
		_tag_tick.visible = gap > 6.0
		if _tag_tick.visible:
			_tag_tick.scale = Vector3(1.0, gap / 32.0, 1.0)
			_tag_tick.offset = Vector2(base, (_tag_y + 20.0) * 0.5 * 32.0 / gap)
	# Version 386 (fix 3): see-through right by the hero, so a crowd's tags don't bury it.
	# (v424: it stays over the head and fades as the hero comes close, so it never covers them)
	_tag.modulate.a = _tag_a * (1.0 - 0.55 * HealthBar.near_hero(global_position))   # (v437: was 0.3; next to the hero the name gives way)
	_tag.outline_modulate.a = _tag.modulate.a
	if _tag_pill:
		_tag_pill.modulate.a = _tag.modulate.a
		_tag_icon.modulate.a = _tag.modulate.a
		_tag_tick.modulate.a = _tag.modulate.a * 0.9


## How many rows down this elite's pill sits: the first row where no earlier elite's pill
## would overlap it on the screen (version 404).
func _tag_row(cam: Camera3D) -> int:
	var vh := get_viewport().get_visible_rect().size.y
	var k := _tag.pixel_size * vh * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var me := cam.unproject_position(_tag.global_position) + Vector2(_tag_pill.offset.x * k, 0.0)   # (with its slide in from the screen edge)
	var my_w := float(_tag_pill.texture.get_width()) * k
	var gaps: Array[float] = []
	for a: Actor in Actor.all:
		if a == self or not (a is Enemy):
			continue
		var o := a as Enemy
		if o.dead or o._tag == null or o._tag_pill == null or not o._tag.visible or o.get_instance_id() > get_instance_id():
			continue
		var p := cam.unproject_position(o._tag.global_position) + Vector2(o._tag_pill.offset.x * k, 0.0)
		if absf(p.x - me.x) < (my_w + float(o._tag_pill.texture.get_width()) * k) * 0.5 + 4.0:
			gaps.append(me.y - (p.y - o._tag_y * k))   # (screen y grows down; offset y grows up)
	for r in 4:
		var clash := false
		for g in gaps:
			if absf(g - 46.0 * r * k) < 44.0 * k:
				clash = true
				break
		if not clash:
			return r
	return 0


## Fury: half health. It stops to roar, turns red and from then on runs FURY_SPEED times as
## fast, and shrugs off most of the push of a hit.
func _fury() -> void:
	var col: Color = ELITE_MOVES.fury.col
	_furious = true
	move_speed *= FURY_SPEED
	knockback_scale *= 0.5
	_flinch_left = maxf(_flinch_left, 0.35)
	Sfx.play("roar", 0.4, 1.5)
	Fx.magic(center(), col, 26)
	Fx.shockwave(global_position, col, 2.2)
	if visual:
		visual.set_rim(Color(col, 0.75), 2.6)   # its edge turns an angry red (v578: an edge, not a wash)
		_punch_scale(1.14, 0.08, 0.25)
	if _parts.has("flames"):
		(_parts.flames as Node3D).visible = true   # (v372) a mane of flames
	if _pool:
		_pool.material_override = EliteParts.sign_mat("fury_hot")
	if _tag:
		_tag.text = "FURY!"


## Version 648 (12-critic review of 633, fix 3, "elites become whole creatures with two moves
## of their own"): besides the move it was named for, each kind has an attack of its own
## that it shows coming (the same half-second tell and a floor warning): the Fury springs
## onto the hero and slams the ground; the Burst lobs a lit keg; the Splitter throws a fan
## of three bone shards; the Mender flares its lantern and throws back anyone close; the
## Warded charges behind its shield. Not in the first run or on floor 1 (they teach there).
const SECOND := {"fury": "leap", "burst": "toss", "split": "shards", "mender": "flare", "ward": "bash"}
const SECOND_FIRST := Vector2(2.5, 4.5)    # seconds before the first one
const SECOND_EVERY := Vector2(5.5, 7.5)    # and between them
const M2_LEAP_R := 1.5
const LEAP_TIME := 0.42
## (v707) the Fury's body in flight, and as it lands (times its own size)
const LEAP_STRETCH := Vector3(0.78, 1.34, 0.78)
const LEAP_SLAM := Vector3(1.46, 0.58, 1.46)
const TOSS_R := 1.6
const TOSS_FLY := 0.6
const SHARD_LEN := 6.5
const SHARD_W := 0.7
const FLARE_R := 2.7
const BASH_LEN := 4.6
const BASH_TIME := 0.26
var _m2_left := -1.0
var _m2_run := 0.0
var _m2_kind := ""
var _m2_from := Vector3.ZERO
var _m2_to := Vector3.ZERO
var _m2_dirs: Array = []
var _m2_hit := false

func _second_tick(delta: float) -> void:
	var kind: String = SECOND.get(elite_move, "")
	if kind == "" or Game.first_run or Game.floor_num <= 1:
		return
	if _m2_run > 0.0:
		_second_run(delta)
		return
	if _m2_left < 0.0:
		_m2_left = randf_range(SECOND_FIRST.x, SECOND_FIRST.y)
	_m2_left -= delta
	if _m2_left > 0.0 or _tell_kind != "" or _frozen_left > 0.0 or _thrown_left > 0.0 or _whirl_left > 0.0 \
			or is_instance_valid(_swipe) or not can_be_hit():
		return
	var hero := Game.hero
	if hero == null or hero.dead:
		return
	var to := hero.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var ok := false
	match kind:
		"leap": ok = d > 2.6 and d < 7.5
		"toss": ok = d > 2.8 and d < 8.5
		"shards": ok = d > 2.0 and d < SHARD_LEN
		"flare": ok = d < FLARE_R + 0.4
		"bash": ok = d > 1.8 and d < BASH_LEN + 0.6
	if not ok:
		_m2_left = 0.4   # (look again shortly)
		return
	_m2_left = randf_range(SECOND_EVERY.x, SECOND_EVERY.y)
	_m2_kind = kind
	var dir := to / maxf(d, 0.01)
	face(dir, 100.0, 1.0)
	var col: Color = ELITE_MOVES[elite_move].col
	var src := kind_name()
	match kind:
		"leap":
			_m2_to = _in_reach(hero.global_position, d)
			track(Telegraph.circle(_m2_to, M2_LEAP_R, TELL + LEAP_TIME, _leap_land.bind(src)))
		"toss":
			_m2_to = hero.global_position
			_m2_to.y = 0.0
			track(Telegraph.circle(_m2_to, TOSS_R, TELL + TOSS_FLY, _toss_land.bind(src)))
		"shards":
			_m2_dirs = []
			for a in [-0.36, 0.0, 0.36]:
				var sd := dir.rotated(Vector3.UP, a)
				_m2_dirs.append(sd)
				track(Telegraph.line(global_position, sd, SHARD_LEN, SHARD_W, TELL + 0.12, Callable()))
		"flare":
			track(Telegraph.circle(global_position, FLARE_R, TELL + 0.1, _flare_go.bind(src)))
		"bash":
			_m2_dirs = [dir]
			track(Telegraph.line(global_position, dir, BASH_LEN, 1.3, TELL + 0.05, Callable()))
	_tell(kind)
	Fx.magic(center(), col, 8)


## Where the Fury lands: on the hero, but never past the room's edge.
func _in_reach(p: Vector3, _d: float) -> Vector3:
	p.y = 0.0
	if Room.current:
		p.x = clampf(p.x, -Room.HALF_W + 1.0, Room.HALF_W - 1.0)
		p.z = clampf(p.z, -Room.HALF_L + 1.0, Room.HALF_L - 1.0)
	return p


## The tell is over: the move itself.
func _second_go(kind: String) -> void:
	if dead:
		return
	var col: Color = ELITE_MOVES[elite_move].col if ELITE_MOVES.has(elite_move) else Color.WHITE
	match kind:
		"leap":
			_m2_from = global_position
			_m2_run = LEAP_TIME
			_flinch_left = maxf(_flinch_left, LEAP_TIME + 0.25)
			if _scale_tw:
				_scale_tw.kill()   # (v707: the flight's own stretch below, not the release's)
			Sfx.play("roar", 0.3, 1.4)
			Fx.dust_ring(global_position, Color(0.78, 0.72, 0.64, 0.7), 1.2, 16, 0.3)   # (v674: the push off)
			_leap_shadow()
			if visual:
				visual.attack()
		"toss":
			_toss_keg(col)
			if visual:
				visual.attack()
		"shards":
			if visual:
				visual.attack(true)
			if is_instance_valid(_crack):
				Fx.impact(center(), col, 1.4)   # (v707: the crack bursts open and the shards fly out of it)
			_drop_held()
			_shards_go(col)
		"flare":
			pass   # (the floor ring's own callback throws them back)
		"bash":
			_m2_from = global_position
			_m2_run = BASH_TIME
			_m2_hit = false
			_flinch_left = maxf(_flinch_left, BASH_TIME + 0.3)
			Sfx.play("swing", 0.5, 0.7)
			if visual:
				visual.attack()


func _second_run(delta: float) -> void:
	_m2_run -= delta
	match _m2_kind:
		"leap":
			var k := 1.0 - clampf(_m2_run / LEAP_TIME, 0.0, 1.0)
			var p := _m2_from.lerp(_m2_to, k)
			move_by(Vector3(p.x - global_position.x, 0.0, p.z - global_position.z), delta)
			if is_instance_valid(_shadow2):
				_shadow2.global_position = Vector3(global_position.x, 0.04, global_position.z)
				_shadow2.scale = Vector3.ONE * lerpf(0.55, 1.25, k)
				if _m2_run <= 0.0:
					_shadow2.queue_free()
			if visual:
				visual.position.y += sin(k * PI) * 1.6
				visual.rotation.x -= 0.5 * sin(k * PI)
				# (v707) stretched thin and long as it flies, back to its size as it comes down
				if _vis_scale != Vector3.ZERO:
					visual.scale = _vis_scale * Vector3.ONE.lerp(LEAP_STRETCH, sin(minf(k * 1.25, 1.0) * PI))
		"bash":
			var dir: Vector3 = _m2_dirs[0] if not _m2_dirs.is_empty() else -global_basis.z
			move_by(dir * (BASH_LEN / BASH_TIME) * delta, delta)
			if visual:
				visual.rotation.x -= 0.3
			var hero := Game.hero
			if not _m2_hit and hero != null and not hero.dead:
				var d := hero.global_position - global_position
				d.y = 0.0
				if d.length() < radius + hero.radius + 0.5:
					_m2_hit = true
					Game.hit_source = kind_name()
					hero.take_damage(15.0 * elite_mult(), dir, 11.0)
					Fx.shockwave(global_position + dir * radius, ELITE_MOVES.ward.col, 1.6, 0.35)
					Game.shake(0.12)
			if _m2_run <= 0.0:
				Fx.dust(global_position, 10)
	if _m2_run <= 0.0:
		_m2_run = 0.0
		_m2_kind = ""


## Version 674: a dark shadow under the leaping Fury, small as it rises, growing as it falls.
var _shadow2: Node3D

func _leap_shadow() -> void:
	if is_instance_valid(_shadow2):
		_shadow2.queue_free()
	var room: Node = Room.current if is_instance_valid(Room.current) else get_parent()
	var q := U.floor_quad(room as Node3D, Vector2(radius * 3.2, radius * 3.2), U.unlit(Color(0, 0, 0, 0.55), U.soft_circle()), Vector3.ZERO)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.global_position = Vector3(global_position.x, 0.04, global_position.z)
	_shadow2 = q


func _leap_land(src: String) -> void:
	if is_instance_valid(_shadow2):
		_shadow2.queue_free()
	if dead:
		return
	var col: Color = ELITE_MOVES.fury.col
	var at := global_position
	# (v707) it slams down: squashed flat and wide for a moment, then springs back up
	if visual and _vis_scale != Vector3.ZERO:
		if _scale_tw:
			_scale_tw.kill()
		_scale_tw = visual.create_tween()
		_scale_tw.tween_property(visual, "scale", _vis_scale * LEAP_SLAM, 0.05)
		_scale_tw.tween_interval(0.07)
		_scale_tw.tween_property(visual, "scale", _vis_scale, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.shockwave(at, col, M2_LEAP_R * 2.0, 0.45)
	Fx.dust_ring(at, Color(0.8, 0.72, 0.62, 0.8), M2_LEAP_R * 1.4, 26, 0.45)
	Fx.floor_cracks(at, col, M2_LEAP_R, 1.2)
	Sfx.play("slam", 0.55, 1.1)
	Game.shake(0.22)
	_m2_hurt(at, M2_LEAP_R, 16.0, 9.0, src)


func _toss_keg(col: Color) -> void:
	var keg := _make_keg()
	var room: Node = Room.current if is_instance_valid(Room.current) else get_parent()
	room.add_child(keg)
	var a := global_position + Vector3.UP * (center_height * 1.15)
	if is_instance_valid(_held_keg):
		a = _held_keg.global_position   # (v707: thrown from over its head, where it was lifted)
		_held_keg.queue_free()
		_held_keg = null
	var b := _m2_to + Vector3.UP * 0.3
	keg.global_position = a
	var tw := keg.create_tween()
	tw.tween_method(_keg_fly.bind(keg, a, b, col), 0.0, 1.0, TOSS_FLY)
	tw.tween_callback(keg.queue_free)


## Version 674 (12-critic review of 662, fix 2: "the Burst lobs a real keg with a sparking
## fuse"): a wooden keg with two iron bands and a lit fuse (it was a brown ball).
static func _make_keg() -> MeshInstance3D:
	var keg := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.31
	sm.bottom_radius = 0.31
	sm.height = 0.66
	sm.radial_segments = 10
	sm.rings = 1
	keg.mesh = sm
	keg.material_override = U.unlit(Color(0.52, 0.28, 0.12))
	keg.material_overlay = ShotLook.danger_edge()
	keg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y in [-0.19, 0.19]:
		var band := U.cylinder(keg, 0.33, 0.07, U.unlit(Color(0.18, 0.17, 0.2)), Vector3(0, y - 0.03, 0))
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fuse := U.cylinder(keg, 0.035, 0.18, U.unlit(Color(0.85, 0.78, 0.6)), Vector3(0, 0.33, 0))
	fuse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tip := U.sphere(keg, 0.08, U.unlit(Color(1.0, 0.85, 0.35)), Vector3(0, 0.53, 0))
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.name = "Fuse"
	return keg


## Version 707 (12-critic review of 686, fix 5: "the Burst lifts its keg overhead with a big
## fuse spark"; "the Burst's keg doesn't show from the camera"): over its wind-up the Burst
## swings a keg up from behind its back to high over its head, the fuse fizzing, and throws
## it from there.
var _held_keg: Node3D
## (v707) the Splitter's crack: a slab of light down its middle that opens as it winds up
var _crack: Node3D
var _crack_glow: Array = []   # [material, its own glow] of the sculpt, while the crack burns

func _lift_keg() -> void:
	_drop_held()
	var keg := _make_keg()
	add_child(keg)
	keg.scale = Vector3.ONE * 1.2
	# (over its real head: a sculpted Burst stands well over center_height * 2, and the wind-up
	# stretches it a quarter taller again)
	var head := (_tag_over - 0.5) if _tag_over > 0.0 else center_height * 2.0
	var top := head * 1.06 + 0.22   # (just over the skull: higher, it left the top of the screen)
	keg.position = Vector3(0, center_height * 1.1, -0.45)
	keg.rotation.x = 0.9
	var tw := keg.create_tween().set_parallel(true)
	tw.tween_property(keg, "position", Vector3(0, top, -0.08), WIND_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(keg, "rotation:x", 0.0, WIND_TIME)
	_held_keg = keg
	Sfx.play("ignite", 0.35, 1.3)   # (the fuse catches)


func _open_crack() -> void:
	_drop_held()
	var col: Color = ELITE_MOVES.split.col
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.9)
	m.albedo_texture = U.soft_circle()
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.34, center_height * 2.6)
	q.mesh = qm
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0, center_height * 1.15, 0.25)
	q.scale = Vector3(0.3, 1.0, 1.0)
	add_child(q)
	_crack = q
	# and the cracks painted into its sculpted body (the glow map) blaze up with it
	_crack_glow.clear()
	for mi in (visual.find_children("*", "MeshInstance3D", true, false) if visual else []):
		var g := mi as MeshInstance3D
		if g.mesh == null or not g.visible:
			continue
		for i in g.mesh.get_surface_count():
			var sm := g.get_surface_override_material(i) as StandardMaterial3D
			if sm and sm.emission_enabled:
				# (hard-pass fix 1c: a kind's skeletons share their materials now; this one's
				# glow burns in a copy of its own, and the shared one goes back after)
				var own := sm.duplicate() as StandardMaterial3D
				g.set_surface_override_material(i, own)
				_crack_glow.append([own, own.emission_energy_multiplier, g, i, sm])
	Sfx.play("crack", 0.3, 1.25)


## Puts down whatever a wind-up left in its hands (a cancelled or finished move, or death).
func _drop_held() -> void:
	if is_instance_valid(_held_keg):
		_held_keg.queue_free()
	_held_keg = null
	if is_instance_valid(_crack):
		_crack.queue_free()
	_crack = null
	for g in _crack_glow:
		if is_instance_valid(g[2]):
			(g[2] as MeshInstance3D).set_surface_override_material(g[3], g[4])
	_crack_glow.clear()


## (v674: was 2.4 from higher up, which carried the keg off the top of the screen)
const KEG_ARC := 1.3

static func _keg_fly(k: float, keg: Node3D, a: Vector3, b: Vector3, col: Color) -> void:
	if not is_instance_valid(keg):
		return
	keg.global_position = a.lerp(b, k) + Vector3.UP * sin(k * PI) * KEG_ARC
	keg.rotation.x = k * 9.0
	if randf() < 0.5:
		Fx.magic(keg.global_position, col, 1)
	if randf() < 0.6:   # (v674: the fuse spits sparks all the way)
		var f := keg.get_node_or_null("Fuse") as Node3D
		Fx.sparks(f.global_position if f else keg.global_position, Color(1.0, 0.8, 0.3))


func _toss_land(src: String) -> void:
	var col: Color = ELITE_MOVES.burst.col
	Fx._burst(_m2_to + Vector3.UP * 0.4, 26, col, 0.5, 4.0, 0.5, 4.0)
	Fx.shockwave(_m2_to, col, TOSS_R * 2.0, 0.4)
	Fx.dust(_m2_to, 12)
	Sfx.play("boom", 0.45, 1.2)
	Game.shake(0.15)
	_m2_hurt(_m2_to, TOSS_R, 14.0, 8.0, src)


func _shards_go(col: Color) -> void:
	var hero := Game.hero
	var from := global_position + Vector3.UP * 0.9
	for sd: Vector3 in _m2_dirs:
		var shard := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.22, 0.7, 0.22)
		shard.mesh = pm
		shard.material_override = U.unlit(Color(0.97, 0.94, 0.84))
		shard.material_overlay = ShotLook.danger_edge()
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var room: Node = Room.current if is_instance_valid(Room.current) else get_parent()
		room.add_child(shard)
		shard.global_position = from
		shard.look_at(from + sd, Vector3.UP)
		shard.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
		var tw := shard.create_tween()
		tw.tween_property(shard, "global_position", from + sd * SHARD_LEN, 0.28)
		tw.tween_callback(shard.queue_free)
		if hero != null and not hero.dead:
			var rel := hero.global_position - global_position
			rel.y = 0.0
			var along := rel.dot(sd)
			var side := (rel - sd * along).length()
			if along > 0.0 and along < SHARD_LEN and side < SHARD_W * 0.5 + hero.radius * 0.5:
				Game.hit_source = kind_name()
				hero.take_damage(11.0 * elite_mult(), sd, 5.0)
				hero = null   # (one shard's worth, however many lines it stood in)
	Fx.bone_chunks(from, 6, col.lerp(Color(0.95, 0.91, 0.8), 0.6))
	Sfx.play("swing", 0.45, 1.3)


func _flare_go(src: String) -> void:
	if dead:
		return
	var col: Color = ELITE_MOVES.mender.col
	Fx.shockwave(global_position, col, FLARE_R * 2.0, 0.45)
	Fx.magic(center() + Vector3.UP * 0.8, col, 22)
	Sfx.play("shimmer", 0.5, 1.4)
	_m2_hurt(global_position, FLARE_R, 8.0, 14.0, src)


## The hero, if within `r` of `at`: `amount` (times the elite's 30%) and thrown back by `push`.
func _m2_hurt(at: Vector3, r: float, amount: float, push: float, src: String) -> void:
	var hero := Game.hero
	if hero == null or hero.dead:
		return
	var d := hero.global_position - at
	d.y = 0.0
	if d.length() < r + hero.radius * 0.5:
		Game.hit_source = src
		hero.take_damage(amount * elite_mult(), d.normalized() if d.length() > 0.05 else -global_basis.z, push)


## Mender: heals each hurt skeleton within MEND_RANGE (never a boss, never itself) by
## MEND_SHARE of its health, with a green ring out of the mender so you can see who did it.
## Version 278: never another mender, and a skeleton is mended once a beat however many
## menders stand near it. Before, two or more menders healed each other faster than a
## hero could hurt them and the wave never ended (floor 10 review run, 7 minutes in room 1).
func _mend() -> void:
	var col: Color = ELITE_MOVES.mender.col
	var healed := 0
	var total := 0.0
	for a: Actor in Actor.all:
		if a == self or a.team != team or a.dead or not (a is Enemy) or (a as Enemy).is_boss or not a.can_be_hit():
			continue
		if a.health >= a.max_health - 0.5 or (a as Enemy).elite_move == "mender":
			continue
		if Game._run_time - (a as Enemy)._mended_at < MEND_EVERY * 0.9:
			continue
		var d := a.global_position - global_position
		d.y = 0.0
		if d.length() > MEND_RANGE + a.radius:
			continue
		# v534 (review of 519, fix 6, "merged Mender heals"): the healed skeletons show no
		# numbers of their own; one total rises over the Mender, so a mend reads as its doing
		# and a pile isn't sprinkled with +7 +9 +7.
		total += a.heal(a.max_health * MEND_SHARE, false)
		(a as Enemy)._mended_at = Game._run_time
		Fx.magic(a.center(), col, 10)
		healed += 1
	if healed == 0:
		return
	if total >= 0.5:
		DamageNumber.healed(self, total)
	Fx.shockwave(global_position, col, MEND_RANGE)
	Fx.magic(center() + Vector3.UP * 0.5, col, 14)
	Sfx.play("shimmer", 0.25, 1.5)
	_punch_scale(1.06, 0.06, 0.2)


## Ward: a hit on the bubble does nothing but use up one of its WARD_HITS.
func _ward_block() -> void:
	var col: Color = ELITE_MOVES.ward.col
	_ward_hits -= 1
	Game.note_progress()
	Fx.sparks(center(), col)
	# v434 (re-review of v428, fix 6): a hit on the bubble says so: a flash in the ward's
	# colour and BLOCKED over the skeleton (it showed nothing but a few sparks).
	Fx.impact(center(), col, 1.5)
	# v724 (review of 708, fix 4: "a shield spark instead of BLOCKED spam"): every blocked
	# hit throws a ring of sparks off the bubble in its colour; the word shows once a while.
	Fx.hit_burst(center(), 1.2, col.lerp(Color.WHITE, 0.3))
	if Time.get_ticks_msec() - _blocked_ms > 1600:
		_blocked_ms = Time.get_ticks_msec()
		DamageNumber.word(self, "BLOCKED", col)
	if _bar:
		_bar.reveal()
	if _ward_hits > 0:
		Sfx.play("block", 0.4, 1.3)
		_bubble_mat.albedo_color.a = 0.05 + 0.03 * _ward_hits
		if _bubble:
			var tw := _bubble.create_tween()
			_bubble.scale = Vector3.ONE * 1.15
			tw.tween_property(_bubble, "scale", Vector3.ONE, 0.15)
		return
	# Broken: now it can be hurt, until the bubble grows back.
	_ward_left = WARD_REGROW
	Sfx.play("crack", 0.7, 1.25)
	Fx.magic(center(), col, 28)
	Fx.shockwave(global_position, col, 1.8)
	if _bubble:
		_bubble.visible = false
	if _tag:
		_tag.modulate = Color(col, 0.45)


## Version 546: set by the hero while a special's blow lands (see Hero._special_hit).
static var special_hit := false
## Version 696 (12-critic review of 686, fix 3, "specials that kill": "Whirlwind and the Volley
## are light shows with no kill; the pack walks back in with most of its health"): with a
## special's blow, at least this share of a plain skeleton's health comes off (half for an
## elite; a boss takes the blow as it is). 1.0 kills.
static var special_share := 0.0
static var _shard_mesh: PrismMesh

func _ward_shatter() -> void:
	var col: Color = ELITE_MOVES.ward.col
	_ward_hits = 0
	_ward_left = WARD_REGROW
	Game.note_progress()
	Sfx.play("crack", 0.85, 1.1)
	Fx.impact(center(), Color(1, 1, 1).lerp(col, 0.3), 2.6)
	Fx.magic(center(), col, 36)
	Fx.shockwave(global_position, col, 2.6)
	Fx.hit_burst(center(), 2.2, col)
	DamageNumber.word(self, "SHATTER!", Color(1.0, 0.95, 0.7))
	_ward_shards(col)
	if _bubble:
		_bubble.visible = false
	if _tag:
		_tag.modulate = Color(col, 0.45)
	if _bar:
		_bar.reveal()


## Pieces of the broken bubble, glass in the ward's colour, flung out and fading.
func _ward_shards(col: Color) -> void:
	if Room.current == null:
		return
	if _shard_mesh == null:
		_shard_mesh = PrismMesh.new()
		_shard_mesh.size = Vector3(0.5, 0.7, 0.06)
	var n := 14 if Game._high_graphics else 8
	var c := center()
	for i in n:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(col.lerp(Color.WHITE, 0.55), 0.9)
		var sh := MeshInstance3D.new()
		sh.mesh = _shard_mesh
		sh.material_override = m
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Room.current.add_child(sh)
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf() * 0.7) / float(n))
		dir.y = randf_range(0.2, 0.9)
		sh.global_position = c + dir.normalized() * 0.8
		sh.scale = Vector3.ONE * randf_range(0.7, 1.3)
		var to := c + dir.normalized() * randf_range(2.2, 3.4)
		to.y = maxf(0.15, to.y - 1.0)
		var spin := Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		var tw := sh.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sh, "global_position", to, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sh, "rotation", spin * 0.5, 0.5)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.35).set_delay(0.3)
		tw.chain().tween_callback(sh.queue_free)


func _ward_up() -> void:
	var col: Color = ELITE_MOVES.ward.col
	_ward_regrown += 1
	_ward_hits = WARD_HITS
	_bubble_mat.albedo_color.a = 0.14
	Sfx.play("shimmer", 0.3, 1.2)
	Fx.magic(center(), col, 16)
	if _bubble:
		_bubble.visible = true
		_bubble.scale = Vector3.ONE * 0.3
		_bubble.create_tween().tween_property(_bubble, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _tag:
		_tag.modulate = col


## Splitter: two small, half-health skeletons pop out either side of it, across the hero's
## line of fire, so both can be seen at once.
func _split() -> void:
	var at := global_position
	var side := Vector3.RIGHT
	if Game.hero:
		var to := Game.hero.global_position - at
		to.y = 0.0
		if to.length_squared() > 0.01:
			side = to.normalized().cross(Vector3.UP)
	Fx.magic(center(), ELITE_MOVES.split.col, 24)
	Sfx.play("crack", 0.6, 0.8)
	# Version 621 (fix 3): the crack flashes down its middle and the two halves crawl apart
	# from it, each leaning away, instead of popping up already a step apart.
	Fx.impact(center(), ELITE_MOVES.split.col, 1.3)
	for k in [-1.0, 1.0]:
		var off: Vector3 = side * k * 0.8
		var spot: Vector3 = Room.current.resolve_move(at, off, 0.4) if Room.current else at + off
		var m := Game.spawn_enemy("m", at + side * k * 0.12)
		m.init_health(m.max_health * SPLIT_HEALTH)
		m._spawn_timer = 0.42   # (it crawls out, rather than climbing out of the floor)
		m.radius *= 0.85
		m.visual.scale *= 0.8
		m.drop_chance = 0.0
		m.rotation.y = rotation.y
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", Vector3(spot.x, m.global_position.y, spot.z), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var lean := m._lean   # (each half leans away from the crack, and rights itself)
		m._lean = lean - k * 0.45
		m.create_tween().tween_property(m, "_lean", lean, 0.45).set_delay(0.1)


## Burst: DART_LINES strips fan out from where it fell, one straight at the hero, and a
## bone dart flies down each when they fill. Static, so the darts still fly once the body
## has gone.
static func _dart_fan(at: Vector3, hero_at: Vector3, src: String) -> void:
	var col: Color = ELITE_MOVES.burst.col
	var to := hero_at - at
	to.y = 0.0
	var turn := atan2(-to.x, -to.z) if to.length_squared() > 0.01 else randf() * TAU
	for i in DART_LINES:
		var d := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / DART_LINES)
		var fly := func():
			var p := Projectile.fire(Team.UNDEAD, at + Vector3.UP * 0.9 + d * 0.4, d, DART_DAMAGE, DART_SPEED, col, 0.24, src, "dart")
			p.life = DART_LENGTH / DART_SPEED
		Telegraph.line(at + d * 0.3, d, DART_LENGTH, 0.45, DART_WARN, fly, 0.6 if i == 0 else 0.0)


## Version 621 (fix 3: "the Burst: no swell before its darts"): where the Burst fell, its keg
## of powder swells red-hot while its fuse spits, and bursts as the darts fly.
static func _keg_swell(at: Vector3) -> void:
	var world := Game.world
	if world == null:
		return
	var col: Color = ELITE_MOVES.burst.col
	var keg := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	keg.mesh = ball
	var mat := U.unlit(Color(col.r, col.g * 0.7, col.b * 0.4, 0.85)).duplicate() as StandardMaterial3D   # (its own: the cached one is shared)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	keg.material_override = mat
	keg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(keg)
	keg.global_position = at
	keg.scale = Vector3.ONE * 0.35
	var tw := keg.create_tween()
	tw.tween_property(keg, "scale", Vector3.ONE * 1.25, DART_WARN * 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		Fx.impact(keg.global_position, col, 1.6)
		Sfx.play("slam", 0.35, 1.5)
		keg.queue_free())
	for i in 6:
		keg.get_tree().create_timer(DART_WARN * 0.12 * i, false).timeout.connect(func():
			if is_instance_valid(keg):
				Fx.sparks(keg.global_position + Vector3.UP * 0.55 * keg.scale.y, Color(1.0, 0.85, 0.4)))


## Elites hit 30% harder (make_elite). Skeletons that change their touch damage mid-fight
## (a pounce, a lunge, coming up out of the water) multiply by this so elites keep it.
func elite_mult() -> float:
	return 1.3 if elite else 1.0


## Hard-pass fix 4c: in the Crypt Pass places about half of a room is the place's own
## skeletons, so their big moves take turns: at most `room` of them at once per `key` (one
## Void Walker in the void, one Hush circle, one bandage, one charge, one Drowned under the
## water), each holding its turn for `seconds` of play or until it falls. False: wait a little.
static var _turns := {}
func take_turn(key: String, seconds: float, room := 1) -> bool:
	var now: float = Game._run_time
	var live: Array = []
	for h: Array in _turns.get(key, []):
		var who: Variant = h[0]
		if is_instance_valid(who) and who != self and not (who as Enemy).dead and float(h[1]) > now:
			live.append(h)
	if live.size() >= room:
		_turns[key] = live
		return false
	live.append([self, now + seconds])
	_turns[key] = live
	return true


## Its boss has fallen: it crumbles at once, even while still climbing out of the floor
## (or, for a Drowned Skeleton, under the water), when it can't otherwise be hit.
func crumbled() -> bool:
	return _crumbling


func crumble() -> void:
	if dead:
		return
	_crumbling = true
	_spawn_timer = 0.0
	visual.position.y = 0.0
	_surface()
	take_damage(Actor.KILL, Vector3.ZERO, 0.0)


## Back up where it can be hit (only Drowned Skeletons ever go under).
func _surface() -> void:
	pass


## Pyre and Shatter: burning or chilled skeletons take their neighbours with them.
func _death_burst(h: Hero) -> void:
	var burning := get_node_or_null("Burning") != null
	# Version 307: Kindling, a burning skeleton leaves a patch of fire where it falls.
	if burning and h.perks.has("kindling") and Room.current:
		FirePatch.spawn_hero(global_position, 1.1, 3.0, maxf(h.burn_dps, 6.0))
	var pyre := burning and h.perks.has("pyre")
	var shatter := _slow_left > 0.0 and h.perks.has("shatter")
	if not pyre and not shatter:
		return
	var at := global_position
	var col := Color(1, 0.5, 0.15) if pyre else Color(0.6, 0.92, 1.0)
	Fx.shockwave(at, col, 2.4)
	Fx.magic(center(), col, 18)
	Sfx.play("boom" if pyre else "crack", 0.5)
	for a: Actor in Actor.all.duplicate():
		if a == self or a.team != Team.UNDEAD or not a.can_be_hit():
			continue
		var d := a.global_position - at
		d.y = 0.0
		if d.length() > 2.4 + a.radius:
			continue
		a.take_damage(15.0 + h.damage * 0.8, d, 3.0)
		if a.dead:
			continue
		if pyre:
			Burning.apply(a, h.burn_dps, 2.5)
		if shatter and a is Enemy:
			(a as Enemy).chill(h.frost_time)


## Bone Splinters: three bone shards fly out of a destroyed skeleton.
func _splinters(h: Hero) -> void:
	var turn := randf() * TAU
	var count := int(Upgrades.num("splinters"))
	for i in count:
		var d := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / float(count))
		var p := Projectile.fire(Team.HERO, global_position + Vector3.UP * 0.9 + d * 0.4, d, h.damage * 0.6 * Game.chain_damage(),
			h.bolt_speed * 0.8, Color(0.95, 0.92, 0.8), h.bolt_size * 0.8, "Shot", "shard")
		p.pierce = 1


## Version 307: frozen solid (Frostbite, Cold Snap): shut in a block of ice for `seconds`, it
## can't move or attack (the flinch keeps it standing). Bosses are only chilled.
var _frozen_left := 0.0
var _frost_hits := 0
var _ice_block: MeshInstance3D
static var _ice_mat: StandardMaterial3D
const ICE_COL := Color(0.62, 0.92, 1.0)

func freeze_solid(seconds: float) -> void:
	if dead or not can_be_hit():
		return
	chill(seconds + 1.0)
	if is_boss:
		return
	_frozen_left = maxf(_frozen_left, seconds)
	_flinch_left = maxf(_flinch_left, seconds)
	_cancel_attacks()
	if _ice_block == null:
		if _ice_mat == null:
			_ice_mat = U.unlit(Color(0.72, 0.95, 1.0, 0.45)).duplicate() as StandardMaterial3D
		_ice_block = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(radius * 2.6, 2.0, radius * 2.6)
		_ice_block.mesh = box
		_ice_block.material_override = _ice_mat
		_ice_block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ice_block.position = Vector3(0, 1.0, 0)
		_ice_block.rotation.y = randf() * TAU
		add_child(_ice_block)
		# A frosted white lid: the camera looks down on the block, so its top is what shows.
		U.box(_ice_block, Vector3(radius * 2.3, 0.08, radius * 2.3), U.unlit(Color(0.94, 0.99, 1.0, 0.7)), Vector3(0, 1.0, 0))
	_ice_block.visible = true
	Fx.impact(center(), ICE_COL, 1.6)
	Fx.magic(center(), ICE_COL, 14)
	Sfx.play("crack", 0.45, 1.4)


## The Chain Warden's Iron Grip and Iron Cage (v729): stands dazed, its attack dropped
## (bosses shrug it off).
func stagger(seconds: float) -> void:
	if dead or is_boss:
		return
	_flinch_left = maxf(_flinch_left, seconds)
	_cancel_attacks()


## A hero's frost hit (Frost Shots, the Blizzard's Winter's Heart): it chills, and with
## Frostbite every 3rd hit on a skeleton that is already chilled freezes it solid.
func frost_hit(seconds: float, h: Hero) -> void:
	if h and h.perks.has("frostbite") and _slow_left > 0.0 and _frozen_left <= 0.0:
		_frost_hits += 1
		if _frost_hits >= int(Upgrades.num("frostbite")):
			_frost_hits = 0
			freeze_solid(1.5)
			Game._teach("frostbite", "FROSTBITE: %d hits on a chilled skeleton freeze it solid!" % int(Upgrades.num("frostbite")))
	chill(seconds)


## Frost Shots: walk slower for a moment.
func chill(seconds: float) -> void:
	if _slow_left <= 0.0:
		Fx.magic(center(), Color(0.6, 0.9, 1.0), 8)
	_slow_left = maxf(_slow_left, seconds)


## Every drop is cut to 60%, rounded up or down at random so a single coin keeps its
## worth on average. Before, one full run of floors 1-5 bought the whole Armory.
const COIN_RATE := 0.6
## The tutorial drops hearts a third more often (as every floor did before the Nov 2 update).
const FIRST_RUN_HEARTS := 4.0 / 3.0


## Coins dropped when destroyed. Deeper floors pay a little more.
func coin_value() -> int:
	if elite:
		return 4 + Game.strength_floor()
	if is_boss:
		return 15 + 5 * (Game.strength_floor() - 1)
	return 1


func _think(_hero: Hero, _delta: float) -> void:
	pass


## Version 475 (review of 469, fix 6, "faces on every floor"): two eyes burning in the skull,
## on the head bone, drawn unlit, so a face reads from the run camera on a dark or burning
## floor (a charred Cinder skull or a skull in a deep hood was a dark lump).
func glow_eyes(col: Color, size := 0.1, at := Vector3(0.16, 0.5, 0.4)) -> void:
	if FoeSculpt.has((get_script() as Script).resource_path.get_file().get_basename()):
		return   # a sculpted body has its own glowing eyes (art overhaul)
	var skel := Art._find_skeleton(visual)
	if skel == null or skel.find_bone("head") < 0:
		return
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "head"
	var m := U.unlit(col)
	for side: float in [-1.0, 1.0]:
		var eye := U.sphere(att, size, m, Vector3(side * at.x, at.y, at.z))
		eye.scale = Vector3(1.0, 0.8, 0.6)
		eye.set_meta("fx", true)


static func bones(key: String, height: float, eyes: Color) -> Dictionary:
	return {"key": key, "height": height, "body": Color(0.88, 0.86, 0.78), "accent": Color(0.3, 0.27, 0.3), "eyes": eyes, "skull_paint": eyes}


func ready_to_fight() -> bool:
	return _spawn_timer <= 0.0


## Version 272: whether a shot (or the Knight's sword) travelling along `dir` is stopped
## before it hurts: the Geode Guard's shield. Most skeletons block nothing.
func blocks_shot(_dir: Vector3) -> bool:
	return false


## A blocked shot's spark and sound (see blocks_shot).
func on_block(_at: Vector3) -> void:
	pass


## How far out the body reaches for blows and shots (a boss adds body_extra, v432).
func body_r() -> float:
	return radius + (body_extra if is_boss else 0.0)


## Version 432 (re-review of v428, fix 3): a boss's body_extra is measured from its own
## model (Sight.body_reach) the first time the hero comes near, and again if it grows, so the
## hero is pushed out where the drawn body ends instead of a guessed circle inside it.
func fit_body() -> void:
	var s := visual.scale.x if visual else 1.0
	if absf(float(get_meta("fit_s", -1.0)) - s) < 0.02:
		return
	if _scale_tw != null and _scale_tw.is_valid() and _scale_tw.is_running():
		return   # (80-critic fix 2: not mid-punch, when the body is drawn bigger for a blink)
	# (not while it rises out of the floor or before its body is built: tried again in 0.5 s)
	var now := Time.get_ticks_msec()
	if now < int(get_meta("fit_t", 0)) or (visual != null and visual.position.y < -0.05):
		return
	set_meta("fit_t", now + 500)
	var r: float = SightLib.body_reach(self)
	if r <= 0.0:
		return
	set_meta("fit_s", s)
	# (80-critic fix 2: the reach follows the body as it is now. It only ever grew before, so
	# one measure taken mid-swing, sword out, kept the King's reach at the 2.2 m limit.)
	if not has_meta("extra_base"):
		set_meta("extra_base", body_extra)
	body_extra = clampf(r - radius, float(get_meta("extra_base")), 2.2)
	print("[boss] %s body reach %.2f m (walk circle %.2f, extra %.2f)" % [get_script().get_global_name(), r, radius, body_extra])


const SightLib = preload("res://scripts/sight.gd")


## Can't be hit (or targeted) while still climbing out of the floor.
func can_be_hit() -> bool:
	return not dead and ready_to_fight()


func _process(delta: float) -> void:
	delta = minf(delta, MAX_STEP)   # v282 (Tweaks report #7): a long frame is a short slow-down, never a jump
	if is_boss:
		_note_path()
	if dead:
		if visual and visual.rotation.x != 0.0:
			visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)
		return
	if _entrance_held:
		return
	if _spawn_timer > 0.0:
		_spawn_timer -= delta
		var k := 1.0 - clampf(_spawn_timer / 0.9, 0.0, 1.0)
		# (Version 365: it bursts up out of the floor and overshoots a little, a hop.)
		var e := 1.0 + 2.70158 * pow(k - 1.0, 3.0) + 1.70158 * pow(k - 1.0, 2.0)
		visual.position.y = -(1.0 - e) * 1.8
		return
	visual.position.y = 0.0
	_liven(delta)
	if is_boss:
		_live_t += delta
		_boss_windup(delta)
		if health < max_health and Game.state == Game.State.PLAYING:
			_fight_t += delta
	_slow_left -= delta
	held_left -= delta
	if _frozen_left > 0.0:
		_frozen_left -= delta
		if _frozen_left <= 0.0 and _ice_block:
			_ice_block.visible = false
			Fx.sparks(center(), ICE_COL)
	_roar_left -= delta
	_guard_left -= delta
	_reel_left -= delta

	var hero := Game.hero
	if Game.state != Game.State.PLAYING or hero == null or hero.dead:
		stand(delta)
		return
	if elite_move != "":
		_elite_tick(delta)
	if _flinch_left > 0.0:
		_flinch_left -= delta
		stand(delta)
	elif is_instance_valid(_swipe):
		# Rooted while the swipe winds up, facing where it will land.
		stand(delta)
		face(_swipe_dir, 20.0, delta)
	else:
		_think(hero, delta)
		if is_boss:
			_boss_stride(hero, delta)
	_separate()
	_touch(hero, delta)
	_check_reach(delta)
	_stuck_watch(hero, delta)
	_hide_watch(hero, delta)


## Version 238 (whole-game review fix 5): ten floors share five bosses, so the King came back
## on floors 5 and 7, the Lich on 5 and 8, the Colossus on 9, the Sporemother on 10 and the
## Tidecaller on 11, each the very same fight. A boss met again (past the floor it is first
## met on in a normal run; never in an event) brings an attack of its own that it never used
## before (ENCORES): its first move, then one more in its shuffled bag.
const BOSS_FIRST := {"SkeletonKing": 1, "Lich": 2, "CinderColossus": 3, "Sporemother": 4, "Tidecaller": 6, "StarEater": 10, "SandPharaoh": 5, "CrystalTyrant": 7, "Archivist": 8, "Forgemaster": 9}
const ENCORES := {"SkeletonKing": "King's Leap", "Lich": "Seeking Souls", "CinderColossus": "Flame Wheel",
	"Sporemother": "Deep Breath", "Tidecaller": "Geyser Chase", "StarEater": "Black Hole", "SandPharaoh": "Hourglass", "CrystalTyrant": "Rolling Geode", "Archivist": "Turning Page", "Forgemaster": "Iron Casting"}


func returning() -> bool:
	if not is_boss or Game.event != "" or Game.first_run:
		return false
	# Two bosses at once (floor 5, or Twin Wardens): only the first brings its new attack,
	# or the hardest free fight got both at once (the robot lasted 20 s there, was 34 s).
	if is_instance_valid(Game.boss) and Game.boss != self:
		return false
	var first: int = BOSS_FIRST.get(str(get_script().get_global_name()), 0)
	return first > 0 and Game.floor_num > first


## The new attack's name when this boss is back (for its title card), or "".
## Version 366 (visual review fix 8, boss entrances): a boss waits under the floor while
## the ground shakes (hold_under), then bursts up out of it (burst_up). The entrance runs on
## real time, like the rest of the boss intro, so a slow phone can't leave it half-risen.
var _entrance_held := false
var _rise_depth := 1.8

func hold_under() -> void:
	_entrance_held = true
	# (v411 re-review: the Skeleton King rose with his back to the camera, his new face unseen:
	# a boss rises facing the hero, who stands nearer the camera)
	if is_instance_valid(Game.hero):
		var d := Game.hero.global_position - global_position
		d.y = 0.0
		if d.length() > 0.1:
			rotation.y = atan2(-d.x, -d.z)
	_rise_depth = maxf(3.0, center_height * 3.2)
	_spawn_timer = 1.0   # (can't be hit while it is down there)
	visual.position.y = -_rise_depth


func burst_up(rise: float, delay := 0.0) -> void:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_interval(delay)
	tw.tween_property(visual, "position:y", 0.0, rise).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(release_up)


func release_up() -> void:
	_entrance_held = false
	_spawn_timer = 0.0
	if visual:
		visual.position.y = 0.0


## Each boss's own colour, for its entrance (the light, the rings and its name card).
const BOSS_COLORS := {"SkeletonKing": Color(1.0, 0.36, 0.26), "Lich": Color(0.5, 1.0, 0.55),
	"CinderColossus": Color(1.0, 0.52, 0.16), "Sporemother": Color(1.0, 0.45, 0.82),
	"Tidecaller": Color(0.32, 0.9, 1.0), "StarEater": Color(0.62, 0.55, 1.0),
	"SandPharaoh": Color(1.0, 0.77, 0.3), "CrystalTyrant": Color(0.9, 0.45, 1.0),
	"Archivist": Color(0.35, 1.0, 0.82), "Forgemaster": Color(1.0, 0.64, 0.26),
	"BloodQueen": Color(1.0, 0.24, 0.2), "Krampus": Color(0.55, 0.9, 1.0),
	"BoneDragon": Color(1.0, 0.5, 0.16)}

func boss_color() -> Color:
	return BOSS_COLORS.get(str(get_script().get_global_name()), Color(1.0, 0.36, 0.26))


func encore_name() -> String:
	return str(ENCORES.get(str(get_script().get_global_name()), "")) if returning() else ""


## A returning boss opens with its new attack (call at the start of its brain).
func encore_first() -> void:
	if returning():
		_bag = ["encore"]


## Is `p` (radius `r`) on a strip from `origin` going `length` along `dir`, `width` wide?
static func in_strip(p: Vector3, origin: Vector3, dir: Vector3, length: float, width: float, r: float) -> bool:
	var d := p - origin
	d.y = 0.0
	dir.y = 0.0
	dir = dir.normalized()
	var along := d.dot(dir)
	if along < -r or along > length + r:
		return false
	return absf(d.dot(dir.cross(Vector3.UP))) <= width * 0.5 + r


## A strip warning has filled in: the hero standing on it is hit.
static func strike_strip(origin: Vector3, dir: Vector3, length: float, width: float, dmg: float, source: String) -> void:
	var hero := Game.hero
	if hero == null or hero.dead:
		return
	if in_strip(hero.global_position, origin, dir, length, width, hero.radius * 0.6):
		Game.hit_source = source
		hero.take_damage(dmg, dir, 7.0)


## Bosses (version 119): the next move comes from a shuffled bag instead of a fixed loop,
## so the order changes every fight, and never the same move twice in a row.
var _bag: Array = []
var _last_move := ""


func next_move(moves: Array) -> String:
	if _bag.is_empty():
		_bag = moves.duplicate()
		for tries in 12:   # a few shuffles until no move follows itself
			_bag.shuffle()
			var ok: bool = _bag[0] != _last_move
			for i in _bag.size() - 1:
				if _bag[i] == _bag[i + 1]:
					ok = false
			if ok:
				break
	_last_move = str(_bag.pop_front())
	if _guard_move != "" and _last_move == _guard_move:
		# Phase 2's own move has begun: the boss can fall once players have seen it start.
		_guard_move = ""
		_guard_left = minf(_guard_left, GUARD_AFTER_MOVE)
	return _last_move


## Half health: the boss's second phase begins. Version 121 makes it a moment: the boss
## stops and roars for a second under a big PHASE 2 banner, glows in its colour for the rest
## of the fight, and its new move (`move`, called `move_name` on the banner) comes next.
var _roar_left := 0.0
## Version 147 (hard review of the Tweaks report, #4): strong heroes killed bosses in 6-11 s,
## often before phase 2's own move ever came. Now a boss can't fall below 1 health until
## that move has started (and GUARD_AFTER_MOVE more), and never for more than GUARD_TIME;
## during the roar shots still hit but do a quarter of their damage.
const GUARD_TIME := 5.0
const GUARD_AFTER_MOVE := 1.5
const ROAR_DAMAGE := 0.25
## Dec 23 2026 (Jesse: "what would make the game addictive": his own reports say floor 1-3 bosses
## fell in 6-9 s with 80% of the hero's health left): a boss that is losing its first half too fast
## pulls on a suit of armor at half health (BossArmor), as thick as this hero's own blows need.
## And no blow, however strong, takes a boss past its change (one King died in 1 s, unseen).
var armor: BossArmor
var armor_taken := 0.0   # what the hero has beaten off it so far
var _fight_t := 0.0      # seconds of fighting since the first blow landed
var _half_met := false   # phase two has begun
const HALF_STOP := 0.42  # the lowest a boss can be hit to before it
var _guard_left := 0.0
var _guard_move := ""


func phase_two(col: Color, move := "", move_name := "") -> void:
	_bag.clear()
	_half_met = true
	var plates := BossArmor.size_for(self, _fight_t)
	if plates > 0.0:
		armor = BossArmor.put_on(self, plates, col)
	if move != "":
		_bag = [move]   # the new attack comes right after the roar
		_guard_move = move
		_guard_left = GUARD_TIME
	_roar_left = 1.0
	_flinch_left = maxf(_flinch_left, 1.0)   # stands still while it roars
	# Version 561 (review of 552, fix 7: "a wind-up before the change"): a boss first hunches
	# down, low and wide, while sparks of its colour are drawn in to it, then bursts up into
	# its second phase (it went from one frame to the next).
	if is_boss and visual:
		_roar_left = 1.55
		_flinch_left = maxf(_flinch_left, 1.55)
		# (v619, fix 3: "a stagger before the change": the blow that broke it knocks it reeling)
		if _wind_left > 0.0:
			_wind_left = 0.0
		if _acting:   # (v647: and out of its big pose)
			_acting = false
			_posed("act", false)
		visual.wind_release()
		if not visual.play_named("Hit_B"):
			visual.play_named("Hit_A")
		if _vis_scale == Vector3.ZERO:
			_vis_scale = visual.scale
		if _scale_tw:
			_scale_tw.kill()
		_scale_tw = visual.create_tween()
		_scale_tw.tween_property(visual, "scale", _vis_scale * Vector3(1.12, 0.8, 1.12), 0.4).set_trans(Tween.TRANS_SINE)
		Game.shake(0.2)
		for i in 3:
			get_tree().create_timer(0.12 * i, false).timeout.connect(func():
				if is_instance_valid(self) and not dead:
					Fx.magic(center(), col, 14))
		Fx.dust_ring(global_position, Color(col, 0.6), 2.4)
		GameClock.wait(self, 0.48).connect(_phase_burst.bind(col, move_name))   # (hard-pass fix 1a: game time)
		return
	_phase_burst(col, move_name)


func _phase_burst(col: Color, move_name: String) -> void:
	if not is_instance_valid(self) or dead:
		return
	Game.buzz(70)
	Sfx.play(roar_sound)
	if visual:   # (v619, fix 3: it rears up and roars with its whole body as the change bursts)
		visual.wind_release()
		if not visual.play_named("Taunt_Longer"):
			visual.play_named("Taunt")
	Game.shake(0.5)
	Game.hit_stop(0.12)
	Fx.magic(center(), col, 40)
	Fx.shockwave(global_position, col, 3.5)
	if visual:
		visual.enrage(col, crack_face_y() if is_boss else 0.0)
		# Version 476 (review of 469, fix 7, "a phase you feel"): a boss stands a tenth taller
		# for the rest of the fight, the floor splits under it in its colour and the room
		# shakes (it was a caption and a tint).
		if is_boss:
			if _vis_scale == Vector3.ZERO:
				_vis_scale = visual.scale
			_vis_scale *= 1.1
			Fx.floor_cracks(global_position, col, 3.0, 5.0)
			Fx.dust_ring(global_position, Color(0.8, 0.72, 0.62, 0.8), 3.5)
			_phase_two_look(col)
			Game.shake(0.7)   # (a camera push-in put the hero under the top bar: a hard shake instead)
		_punch_scale(1.15, 0.12, 0.35)
	Game.hud.phase_banner(move_name, col)
	if is_boss:
		Game.boss_turned()   # v297: the floor's danger joins the fight


## Version 547 (review of 539, fix 5, "give each boss one phase-2 change you can see"):
## besides the cracks of light over its body (CharacterVisual.enrage), a boss in phase 2
## is ringed by a turning circle of burning shards in its colour standing up round its feet
## (a crown over its head hid the face from the game's camera) and a ring of its colour on
## the floor, for the rest of the fight.
var _p2_look: Node3D
var _p2_parts: Array = []   # (v561: the spines, on the body's bones, go with _p2_look)
static var _p2_shard: PrismMesh

func _phase_two_look(col: Color) -> void:
	if _p2_look != null or visual == null:
		return
	var r := clampf(body_r() * 1.05, 0.9, 3.2)
	var k := clampf(body_r() / 1.6, 0.8, 1.5)
	if _p2_shard == null:
		_p2_shard = PrismMesh.new()
		_p2_shard.size = Vector3(0.22, 0.6, 0.22)
	var glow := U.unlit(col.lerp(Color.WHITE, 0.12))
	var ink := U.unlit(Color(0.05, 0.02, 0.03))
	ink = ink.duplicate()
	(ink as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_FRONT
	(ink as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	_p2_look = Node3D.new()
	add_child(_p2_look)
	# Version 647 (12-critic review of 633, fix 3, "phase 2 changes the body"): a boss with
	# its own change (the Pharaoh's sunburst, the Archivist's great book, the Star Eater's
	# eclipse) wears that instead of the shared crown of shards and back spines.
	if _own_phase_two(col):
		var ring2 := U.floor_quad(_p2_look, Vector2(body_r() * 2.6, body_r() * 2.6), U.unlit(Color(col, 0.55), U.ring()).duplicate(), Vector3.UP * 0.05)
		ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Fx.bone_chunks(center(), 12, col.lerp(Color(0.85, 0.8, 0.72), 0.6))
		return
	var crown := Node3D.new()
	_p2_look.add_child(crown)
	crown.position = Vector3(0, 0.3 * k, 0)
	for i in 9:
		var a := TAU * float(i) / 9.0
		var piv := Node3D.new()
		crown.add_child(piv)
		piv.position = Vector3(cos(a), 0, sin(a)) * r
		piv.rotation = Vector3(0, -a, -0.3)
		for layer in [[ink, 1.3], [glow, 1.0]]:
			var mi := MeshInstance3D.new()
			mi.mesh = _p2_shard
			mi.material_override = layer[0]
			mi.scale = Vector3.ONE * k * float(layer[1]) * (1.25 if i % 2 == 0 else 0.85)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(mi)
	var tw := crown.create_tween().set_loops()
	tw.tween_property(crown, "rotation:y", TAU, 3.2).from(0.0)
	var bob := crown.create_tween().set_loops()
	bob.tween_property(crown, "position:y", crown.position.y + 0.15 * k, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(crown, "position:y", crown.position.y, 0.6).set_trans(Tween.TRANS_SINE)
	var ring := U.floor_quad(_p2_look, Vector2(body_r() * 2.6, body_r() * 2.6), U.unlit(Color(col, 0.55), U.ring()).duplicate(), Vector3.UP * 0.05)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pool := U.floor_quad(_p2_look, Vector2(body_r() * 3.2, body_r() * 3.2), U.unlit(Color(col, 0.4), U.soft_circle()).duplicate(), Vector3.UP * 0.04)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.scale = Vector3.ONE * 0.01
	crown.create_tween().tween_property(crown, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_phase_two_spines(col, glow, ink)
	# (v561: and it sheds: a burst of its armour and bone flies off as the spines break out)
	Fx.bone_chunks(center(), 12, col.lerp(Color(0.85, 0.8, 0.72), 0.6))


## A boss's own phase-2 body (v647); returns true when it built one (no shared spines then).
## Parts on its bones go in _p2_parts, so they go with it when it dies.
func _own_phase_two(_col: Color) -> bool:
	return false


## Version 685 (12-critic review of 662, fix 6: "seven bosses share one phase two, the same
## crown of shards"; "its own phase-two change with a 1 s beat"): a boss's own new part breaks
## out of it over about a second. It bursts out a third too big in a spray of the boss's
## colour, settles, and at the second flares once more with a ring on the floor, a roar and a
## shake: hunch, break open, roar (the parts used to pop in over a quarter of a second).
const P2_FLARE_AT := 0.92

func _p2_reveal(part: Node3D, col: Color) -> void:
	_p2_parts.append(part)
	part.scale = Vector3.ONE * 0.01
	var tw := part.create_tween()
	tw.tween_property(part, "scale", Vector3.ONE * 1.35, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(part, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(P2_FLARE_AT - 0.5)
	tw.tween_property(part, "scale", Vector3.ONE * 1.22, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(part, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Fx.magic(part.global_position, col, 26)
	get_tree().create_timer(P2_FLARE_AT, false).timeout.connect(func():
		if not is_instance_valid(self) or dead:
			return
		Fx.shockwave(global_position, col, body_r() * 3.4, 0.55)
		Fx.dust_ring(global_position, Color(col, 0.7), body_r() * 2.2, 30, 0.5)
		Fx.magic(part.global_position if is_instance_valid(part) else center(), col.lerp(Color.WHITE, 0.3), 30)
		Sfx.play(roar_sound, 0.5, 1.2)
		Game.shake(0.3)
		_punch_scale(1.08, 0.08, 0.3))


## A solid colour for a phase-2 part, lit like the bodies it rides on. Boss photo shoot
## (Dec 16 2026, "bosses need to be visually stunning"): the parts were unlit, one flat colour
## from every side, so a fan of steel swords, a toadstool cap or a crystal read as paper cut-outs
## stuck on a sculpted, lit body. Now they take the room's light and shade (a light top, a
## darker underside, a glint on steel and crystal: `shine` 0 matte .. 1 polished), with a little
## of their own colour glowing so they never go muddy in a dark room, and a soft rim on the edge
## facing away from the light so the outline holds against the floor.
static func _p2_solid(c: Color, shine := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.r, c.g, c.b, 1.0)
	m.roughness = lerpf(0.68, 0.22, shine)
	m.metallic = 0.55 * shine
	m.metallic_specular = lerpf(0.35, 0.75, shine)
	m.emission_enabled = true
	m.emission = Color(c.r, c.g, c.b) * 0.3
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.4
	return m


## The old flat unlit colour (only the dark outline layers use it now).
static func _p2_flat(c: Color) -> StandardMaterial3D:
	var m := U.unlit(c).duplicate() as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return m


## Where a boss's own phase-2 part rides (v685): a node on its body (the visual, so it leans,
## rises and swells with it), not on a bone, so its size and place come out the same on every
## sculpt (each sculpt's bones turn their own way: on the King's, a fan built on the chest
## bone came out as a ring of short spikes round his head). `frac` of the way up to the top
## of its head; +y up and -z behind its back, as on the KayKit bones; one unit of size k
## follows the boss's height. [node, k], or [] with no body.
func _p2_back(frac: float) -> Array:
	if visual == null:
		return []
	var vs := maxf(_vis_scale.x if _vis_scale != Vector3.ZERO else visual.scale.x, 0.01)
	var top := head_top()
	var n := Node3D.new()
	visual.add_child(n)
	# 80-critic review fix 2 (Dec 18): a phase-2 piece behind a boss (the King's fan of five
	# swords, the Tyrant's spires, the Forgemaster's cogs) is not its body. Measured as body,
	# the King's fan took his reach to the 2.2 m limit, so he hurt from about 3.4 m away.
	n.set_meta("no_reach", true)
	n.scale = Vector3.ONE / vs
	n.rotation.y = PI
	n.position.y = top * frac / vs
	var k := clampf(top / 3.0, 0.75, 1.6)
	return [n, k]


## A dark outline layer: only its back faces are drawn, so a slightly bigger copy behind a
## shape shows as its rim instead of hiding it.
static func _p2_ink(c: Color) -> StandardMaterial3D:
	var m := _p2_flat(c)
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	return m


## Motes coming off a phase-2 part (PieceLife's sparks): embers, spores, spray, kept their
## true size and speed on a bone whatever the bone's scale.
func _p2_motes(part: Node3D, at: Vector3, col: Color, count: int, vel: Vector3, size: float, grav := 0.0) -> void:
	var bs := maxf(part.get_parent().global_transform.basis.get_scale().x, 0.0001)
	var p := PieceLife._sparks(part, at, 0.18, col, count, 0.9, vel, size, grav)
	p.scale = Vector3.ONE / bs


## A glow card behind a part: a soft disc of the boss's colour, `size` across.
static func _p2_glow(parent: Node3D, at: Vector3, size: Vector2, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = U.unlit(col, U.soft_circle())
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A box of `size` at `at` (rotated `rot`), for guards, teeth and spokes.
static func _p2_box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	mi.scale = size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A node on bone `bone` of this boss's model, and the size one unit of the boss's body has
## there (so parts come out the same size whatever the bone's scale). [node, k] or [].
func _p2_holder(bone: String) -> Array:
	var skel: Skeleton3D = Art._find_skeleton(visual._model) if visual != null and visual._model else null
	var holder: Node3D = FoeBodies._on(skel, bone) if skel else null
	if holder == null:
		return []
	var k := clampf(body_r() / 1.6, 0.8, 1.6) / maxf(holder.global_transform.basis.get_scale().x, 0.05)
	return [holder, k]


## Version 561 (review of 552, fix 7: "phase 2 should change the shape, not only the
## surface"): a fan of great burning spines breaks out of its back and shoulders, in its
## colour with a dark edge, for the rest of the fight. They stand up behind its head, so the
## game's camera, above and in front, sees its outline change.
func _phase_two_spines(col: Color, glow: Material, ink: Material) -> void:
	var skel: Skeleton3D = Art._find_skeleton(visual._model) if visual._model else null
	var holder: Node3D = FoeBodies._on(skel, "chest") if skel else null
	var k := clampf(body_r() / 1.6, 0.8, 1.6)
	if holder == null:
		holder = Node3D.new()
		_p2_look.add_child(holder)
		holder.position = Vector3(0, center_height * 1.35, 0)
	else:
		# (the bone's own size, so the spines come out the same size on every model)
		var bs := holder.global_transform.basis.get_scale().x
		k /= maxf(bs, 0.05)
	var spines := Node3D.new()
	holder.add_child(spines)
	spines.position = Vector3(0, 0.3 * k, -0.3 * k)   # (behind: KayKit bodies face +Z in their own space, so a crest on the back stands up behind the head)
	for i in 7:
		var t := (float(i) - 3.0) / 3.0   # -1 .. 1, left to right
		var piv := Node3D.new()
		spines.add_child(piv)
		piv.position = Vector3(t * 0.55 * k, 0.1 * k * (1.0 - absf(t)), 0)
		piv.rotation = Vector3(-0.45, 0, -t * 0.85)
		var tall := 1.0 + 0.6 * (1.0 - absf(t))
		for layer in [[ink, 1.25], [glow, 1.0]]:
			var mi := MeshInstance3D.new()
			mi.mesh = _p2_shard
			mi.material_override = layer[0]
			mi.scale = Vector3(0.55, 1.8 * tall, 0.55) * k * float(layer[1])
			mi.position = Vector3(0, 0.45 * tall * k, 0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piv.add_child(mi)
	spines.scale = Vector3.ONE * 0.01
	spines.create_tween().tween_property(spines, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_p2_parts.append(spines)


var _big_hit_at := -10000
var _impact_at := -10000   # (v434: the last boss hit flash)
var _vis_scale := Vector3.ZERO
var _scale_tw: Tween

## Grows the model by `k` and settles it back (always to its own size, even if punches overlap).
func _punch_scale(k: float, up: float, down: float) -> void:
	if visual == null:
		return
	if _vis_scale == Vector3.ZERO:
		_vis_scale = visual.scale
	if _scale_tw:
		_scale_tw.kill()
	_scale_tw = visual.create_tween()
	_scale_tw.tween_property(visual, "scale", _vis_scale * k, up).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_scale_tw.tween_property(visual, "scale", _vis_scale, down)


## 80-critic review fix 2 (Dec 18): "the Colossus holds one pose for 12 frames, no reaction
## when hit". A heavy blow (a special, a big crit; 6% of its health, was 8% with less health)
## rocks a boss back on its heels: its whole body tips about 9 degrees away and comes back.
var _flinch_tw: Tween

func _boss_flinch() -> void:
	if visual == null or (_flinch_tw != null and _flinch_tw.is_valid()):
		return
	var rx := visual.rotation.x
	_flinch_tw = visual.create_tween()
	_flinch_tw.tween_property(visual, "rotation:x", rx + 0.16, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flinch_tw.tween_property(visual, "rotation:x", rx, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Its armor has just broken (BossArmor): it reels for `t` seconds and starts nothing new.
var _reel_left := 0.0

func reel(t: float, dir: Vector3) -> void:
	_reel_left = t
	_flinch_left = maxf(_flinch_left, t)
	if _wind_left > 0.0:
		_wind_left = 0.0
	if visual:
		visual.wind_release()
		if not visual.play_named("Hit_B"):
			visual.play_named("Hit_A")
		visual.stagger(dir if dir.length_squared() > 0.01 else Vector3.BACK, clampf(body_r() * 0.9, 0.8, 1.8), 0.6)
	_punch_scale(1.1, 0.06, 0.3)


## Can this boss be stopped at its change and pull on armor there (BossArmor)? All of them but
## the bone dragon, whose health is its links'.
func takes_armor() -> bool:
	return is_boss


## May a special (or Deep Freeze) finish this one off whatever health it has left? Every
## skeleton, no boss, and no piece of one (DragonLink).
func one_shots() -> bool:
	return not is_boss


## A boss's brain waits here before choosing a move, so nothing new starts during the roar.
func roar_done() -> void:
	while is_instance_valid(self) and not dead and (_roar_left > 0.0 or _reel_left > 0.0):
		await get_tree().process_frame


## Version 282 (Tweaks report #1): one frame, and as long as the game is paused. A boss's
## move in flight (saws, belts, beams, carts, a wind-up) waits on the pause menu and carries
## on after RESUME. (The tree's process_frame still fires while paused, so a move that just
## awaited it used to see the PAUSED state and end, or let its wind-up run on.)
func frame() -> void:
	await get_tree().process_frame
	while is_instance_valid(self) and not dead and Game.state == Game.State.PAUSED:
		await get_tree().process_frame


## Watchdog: a skeleton that ends up past a wall or inside a pillar for over a second climbs
## back out at a free spot in the room, so a room can always be cleared.
func _check_reach(delta: float) -> void:
	var room := Room.current
	if room == null or room.is_walkable(global_position, radius):
		_out_time = 0.0
		return
	_out_time += delta
	if _out_time > 1.0:
		_out_time = 0.0
		var spot: Vector3 = Game.rescue_spot(global_position)
		print("[watchdog] %s moved from (%.2f, %.2f) back into the room" % [kind_name(), global_position.x, global_position.z])
		Game.report_stuck(self, Game.hero, 0.0, true, "inside a wall or pillar 1 s, moved")
		global_position = spot
		knockback = Vector3.ZERO
		_cancel_attacks()   # its warning would stay at the old spot
		Fx.dust(spot, 10)


## True while the hero's shots can't reach it (a pillar, crate or wall in between).
func hidden_from_hero() -> bool:
	return _cover_time >= 1.0


func _hide_watch(hero: Hero, delta: float) -> void:
	var room := Room.current
	if room == null or is_boss or not can_be_hit():
		_cover_time = 0.0
		return
	_cover_check -= delta
	if _cover_check > 0.0:
		_cover_time += delta if _cover_time > 0.0 else 0.0
	else:
		_cover_check = 0.5
		if room.clear_shot(hero.global_position, global_position):
			_cover_time = 0.0
		else:
			_cover_time += delta if _cover_time > 0.0 else 0.001
	# Version 568 (report check of Dec 2): the same cover spots came back run after run with a
	# Bone Spitter elite or a Skeleton Mage behind them (they shoot from where they stand, so
	# they never walk out by themselves). Those step out after half the wait.
	var limit := HIDE_LIMIT * (0.5 if elite or self is BoneSpitter or self is SkeletonMage else 1.0)
	# (Round-6 next fix 2b: on floors 1 and 2 a shooter out of reach steps out after 2 s; the
	# new player's 46 s run had six Spitters hiding 3.5 s at a time.)
	if Game.floor_num <= 2 and (self is BoneSpitter or self is SkeletonMage):
		limit = minf(limit, HIDE_EARLY)
	if _cover_time < limit:
		return
	_cover_time = 0.0
	var spot: Vector3 = Game.rescue_spot(global_position.lerp(hero.global_position, 0.4), true)
	if spot == Vector3.ZERO:
		return
	Game.report_stuck(self, hero, 0.0, true, "behind cover %.1f s, moved" % limit)
	Fx.dust(global_position, 8)
	global_position = spot
	knockback = Vector3.ZERO
	_cancel_attacks()
	Fx.dust(spot, 10)


func _stuck_watch(hero: Hero, delta: float) -> void:
	var chased := _chasing_now
	_chasing_now = false
	if _stuck_win <= 0.0:
		_stuck_from = global_position
		_stuck_chase = 0.0
	_stuck_win += delta
	if chased:
		_stuck_chase += delta
	if _stuck_win < STUCK_WINDOW:
		return
	_stuck_win = 0.0
	var moved := Vector2(global_position.x - _stuck_from.x, global_position.z - _stuck_from.z).length()
	var gap := Vector2(hero.global_position.x - global_position.x, hero.global_position.z - global_position.z).length()
	if _stuck_chase < STUCK_WINDOW * 0.75 or moved >= STUCK_MOVE or gap < radius + hero.radius + 1.0 or _crowded():
		_stuck_count = 0
		return
	_stuck_count += 1
	var freed := false
	# Version 568 (report check of Dec 2): an elite (the big ones that got stuck in the same
	# spots run after run) climbs out after 4 seconds instead of 8.
	# 19t glitch hunt (floor 5: two warriors pressed on a low wall for 8 s, 0.1 m moved, the
	# hero 15 m off): one chasing that hasn't moved at all climbs out after 4 seconds too.
	var pinned := moved < STUCK_MOVE * 0.4
	if _stuck_count >= (1 if elite or pinned else 2) and not is_boss:
		# Stuck for about 8 seconds: climb out a few steps nearer the hero.
		var toward := global_position + (hero.global_position - global_position) * 0.5
		var spot: Vector3 = Game.rescue_spot(toward)
		if spot != Vector3.ZERO:
			Fx.dust(global_position, 8)
			global_position = spot
			knockback = Vector3.ZERO
			_cancel_attacks()
			Fx.dust(spot, 10)
			_stuck_count = 0
			freed = true
	Game.report_stuck(self, hero, moved, freed)


## Two or more friends pressed up against it: it is waiting its turn, not stuck on the room.
func _crowded() -> bool:
	var n := 0
	for a in Actor.all:
		if a == self or a.team != team or a.dead:
			continue
		var d := a.global_position - global_position
		d.y = 0.0
		var m := radius + a.radius + 0.25
		if d.length_squared() < m * m:
			n += 1
			if n >= 2:
				return true
	return false


func _cancel_attacks() -> void:
	for t in _telegraphs:
		if is_instance_valid(t):
			t.cancel()
	_telegraphs.clear()
	if _swipe != null and is_instance_valid(_swipe):
		_swipe.cancel()
	_swipe = null
	if _wind_left > 0.0 and visual:   # (v619: no blow comes, so the held pose lets go)
		_wind_left = 0.0
		visual.wind_release()
		_posed("", false)


## v437 (12-critic review fix 3, "boss faces under the boss bar"): how high the top of this
## boss's head is over its feet, as drawn (its meshes, measured every half second; a rising
## or rearing boss changes). The camera keeps this point well under the boss bar.
var _head_top := -1.0
var _head_at := -10.0

## The height the phase-2 cracks fade out by (CharacterVisual.PHASE_CRACKS face_y): the top of
## the boss, unless the boss knows better (the Skeleton King: his raised sword set it too high).
func crack_face_y() -> float:
	return head_top()


## Where the camera frames it (the bone dragon dives off the roof: the camera stays).
func cam_spot() -> Vector3:
	return global_position


func head_top() -> float:
	var now := Time.get_ticks_msec() * 0.001
	if _head_top < 0.0 or now - _head_at > 0.5:
		_head_at = now
		var top := center_height * 2.0
		var cap := center_height * 3.2 + 0.6   # (not a thrown rock or a spell high overhead)
		# (Dec 25 2026: a boss still under the floor is measured as it will stand)
		var floor_y := global_position.y + (minf(visual.position.y, 0.0) if _entrance_held and visual != null else 0.0)
		if visual != null:
			for mi in visual.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh == null or not m.is_visible_in_tree() or m.has_meta("fx") or m.top_level:
					continue
				var box := m.global_transform * m.get_aabb()
				if box.size.length() < 14.0:
					top = maxf(top, box.end.y - floor_y)
		_head_top = clampf(top, 0.5, cap)
	return _head_top


## v437 (12-critic review fix 3, "a boss turned away is a faceless heap"): a boss turns to
## where it walks or charges, but never more than BOSS_TURN_MAX from the camera, so with its
## head turned up (face_camera.gd) the face is what the player sees, even mid-charge. Its
## attacks aim by their own directions, not by the way the body faces.
const BOSS_TURN_MAX := deg_to_rad(68.0)
const BOSS_TURN_BACK := deg_to_rad(42.0)

func face(dir: Vector3, sharpness: float, delta: float) -> void:
	if not is_boss:
		super(dir, sharpness, delta)
		return
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		return
	var goal := atan2(-dir.x, -dir.z)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var to_cam := (cam.global_position - global_position) if cam != null else Vector3(0, 0, 1)
	to_cam.y = 0.0
	if to_cam.length_squared() > 0.0001:
		var front := atan2(-to_cam.x, -to_cam.z)
		# Version 509 (review of 499, fix 10): with the hero behind it (further from the camera)
		# a boss turns no more than BOSS_TURN_BACK from the camera, so its face, not the back of
		# its head, is what shows (the phase-2 Colossus rushed past the hero and showed its back).
		var off := wrapf(goal - front, -PI, PI)
		var lim := BOSS_TURN_MAX if absf(off) < PI * 0.5 else BOSS_TURN_BACK
		goal = front + clampf(off, -lim, lim)
	rotation.y = lerp_angle(rotation.y, goal, 1.0 - exp(-sharpness * delta))


func _separate() -> void:
	# Version 126 (audit #6): in a big crowd each skeleton makes room every other frame (half
	# of them on even frames, half on odd), which halves this all-against-all check.
	if Game.alive_enemies > 16 and (Engine.get_process_frames() + get_instance_id()) % 2 == 1:
		return
	# Add up the push from every overlapping ally, then check the walls once (a pile of 6
	# used to run the wall check 5 times per enemy per frame).
	var push := Vector3.ZERO
	for a in Actor.all:
		if a == self or a.team != team or a.dead:
			continue
		var d := global_position - a.global_position
		d.y = 0.0
		var m := radius + a.radius
		if elite and a is Enemy and (a as Enemy).elite:
			m += ELITE_GAP   # (v648: two elites keep apart, not one knot of bodies on the hero)
		var sq := d.length_squared()
		if sq < m * m and sq > 0.0001:
			var dist := sqrt(sq)
			push += d / dist * (m - dist) * 0.5
	# v437 (12-critic review fix 2, "hero buried under elites"): a skeleton never stands inside
	# the hero's body; it is pushed out to the hero's edge (still close enough to hit, see
	# _touch), so a pile stands round the hero instead of on them. Bosses keep their own rules.
	var h := Game.hero
	if not is_boss and h != null and is_instance_valid(h) and not h.dead:
		var dh := global_position - h.global_position
		dh.y = 0.0
		# Version 622 (12-critic review of 609, fix 3: "the commons walk up and stand inside
		# the hero; a banner skeleton sits on the Knight's head"): a step off the hero's edge,
		# a longer one behind the hero (up the screen), where its body stood on the hero's head.
		var mh := radius + h.radius + STAND_GAP + (STAND_BEHIND if dh.z < -0.2 else 0.0) + (ELITE_STAND if elite else 0.0)
		var sqh := dh.length_squared()
		if sqh < mh * mh:
			var dist_h := sqrt(sqh)
			var away := dh / dist_h if dist_h > 0.0001 else Vector3(cos(get_instance_id()), 0.0, sin(get_instance_id()))
			push += away * (mh - dist_h)
		# Version 491 (review of v489, fix 2, "hero never lost"): a skeleton close by on the
		# camera's side of the hero stood right between the player and their hero (the Rogue
		# was hidden 16% of a floor-5 fight). It slides round the hero, at the same distance,
		# to the side it is already on, so a crowd rings the hero instead of covering them.
		# Version 501 (review of 499, fix 2): elites too (a big Splitter or Mender covered the
		# Rogue on floor 5, 10% of a fight). A wider body keeps a wider lane clear, and from
		# nearer the hero's own row, since its bulk reaches higher up the screen.
		var lane := KEEP_SIDE + (maxf(radius - 0.5, 0.0) * 1.2 if elite else 0.0)
		var front := 0.12 if elite else 0.3
		if (radius <= 0.8 or elite) and dh.z > front and absf(dh.x) < lane and sqh < KEEP_NEAR * KEEP_NEAR:
			var turn := KEEP_TURN * (1.3 if elite else 1.0) * (1.0 - absf(dh.x) / lane)
			var side := signf(dh.x) if absf(dh.x) > 0.02 else (1.0 if get_instance_id() % 2 == 0 else -1.0)
			push += dh.rotated(Vector3.UP, side * turn) - dh
	if push != Vector3.ZERO:
		global_position = Room.current.resolve_move(global_position, push, radius) if Room.current else global_position + push


const STAND_GAP := 0.25   # (v622: how far off the hero's edge a skeleton stands)
const ELITE_GAP := 0.9    # (v648: the extra room two elites keep between them)
const ELITE_STAND := 0.3  # (v648: and an elite's extra step off the hero: its body is wider than its feet)
const STAND_BEHIND := 0.2   # (v622: and further when it stands behind the hero)
const KEEP_SIDE := 0.85   # (v491: how far either side of the hero, across the screen, is kept clear)
const KEEP_NEAR := 2.6
const KEEP_TURN := 0.05   # (radians a frame, at the middle of the lane)


func _touch(hero: Hero, delta: float) -> void:
	_contact_cooldown -= delta
	if contact_damage <= 0.0 or _contact_cooldown > 0.0 or is_instance_valid(_swipe) or (_flinch_left > 0.0 and not is_boss):
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	var reach := radius + (body_extra if is_boss else 0.0) + hero.radius + 0.1   # (v424: a solid boss still hurts at its edge)
	if not is_boss:
		reach += STAND_GAP + 0.1 + (STAND_BEHIND if d.z > 0.2 else 0.0) + (ELITE_STAND if elite else 0.0)   # (v622: it stands a step off, and still reaches)
	if swipe_time > 0.0:
		if d.length_squared() < (reach + SWIPE_REACH) * (reach + SWIPE_REACH):
			_start_swipe(d)
		return
	if d.length_squared() < reach * reach:
		_contact_cooldown = 0.8
		Game.hit_source = kind_name()
		hero.take_damage(contact_damage, d, 9.0)
		if visual and not is_boss:
			visual.attack()   # (v622: the blow is its own swing, not a touch while it stands there)
			face(d, 30.0, 0.1)


func _start_swipe(d: Vector3) -> void:
	_swipe_dir = d.normalized() if d.length_squared() > 0.0001 else -global_basis.z
	var at := global_position + _swipe_dir * (radius + 0.3)
	_swipe = track(Telegraph.circle(at, SWIPE_RADIUS, swipe_time, _land_swipe, 0.22))
	_swipe.perfectable = elite or is_boss
	_swipe.light = not is_boss
	visual.attack()
	Game.on_swipe_warning()


## The swipe lands where its circle was: only a hero still inside it is hurt.
func _land_swipe() -> void:
	var t := _swipe
	_swipe = null
	_contact_cooldown = 0.8
	var hero := Game.hero
	if dead or hero == null or hero.dead or not is_instance_valid(t):
		return
	if t._covers(hero.global_position, hero.radius * 0.6):
		Game.hit_source = kind_name()
		hero.take_damage(contact_damage, _swipe_dir, 9.0)


func walk(dir: Vector3, delta: float, speed_scale := 1.0) -> void:
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		stand(delta)
		return
	dir = dir.normalized()
	if Room.current:
		# Version 165: walking at the hero (not backing off or circling), it finds the way
		# round props instead of only bending at the one in front.
		var routed := false
		var hero := Game.hero
		if hero and radius <= 0.8:
			var at := hero.global_position - global_position
			at.y = 0.0
			if at.length_squared() > 0.01 and dir.dot(at.normalized()) > 0.6:
				_chasing_now = true
				var way: Vector3 = Room.current.route(global_position, hero.global_position, radius)
				if not Room.current.last_clear:
					dir = way
					routed = true
		if not routed:
			dir = Room.current.steer(global_position, dir, radius)
	if _slow_left > 0.0:
		speed_scale *= 0.55
	if not IcePatch.all.is_empty() and IcePatch.under(global_position):
		speed_scale *= IcePatch.FOE_SLOW   # v290: slipping on the Frozen Ossuary's ice
	speed_scale *= Game.surge_mult()   # a Blood Moon surge (events)
	move_by(dir * move_speed * speed_scale * delta, delta)
	face(dir, 10.0, delta)
	visual.set_moving(true)


## Fix 5 of the 80-critic review (Dec 19, "bosses stand still like turrets": ten floors of
## critics saw every boss plant its feet and fire): a boss walks while it fights. Between its
## moves, when it would stand at the hero's side, it circles the hero instead; during a move,
## whenever no floor warning of its own is out and its body is not posed, it steps sideways
## round the hero at half pace, keeping 3.5 to 6.5 m off, flipping side every 2 s or so or at
## the edge of the picture (KEEP_X, the same middle strip the King keeps to). It never moves
## while a warning it cast is on the floor (the danger stays where its body is), while it
## winds up or poses, while its own attack moves it (a charge, a leap) or while it rests
## (hold_still_left).
const STRIDE_BUSY := 0.5     # its pace during a move, times move_speed
const STRIDE_FREE := 0.9     # its pace between moves
var hold_still_left := 0.0   # a boss's rest (the Colossus spent) keeps it put this long
var stride_speed := -1.0     # its stride's own pace, for a boss that never walks (the Lich glides)
var stride_walks := true     # false: it glides (no walking legs)
var _stride_side := 1.0
var _stride_t := 0.0
var _striding := false
var _own_move_f := -10
var _keep_x := -1.0
var _path_t := 0.0
var _path_m := 0.0           # (lab) how far it walked in its fight
var _stride_m := 0.0         # (lab) how much of that was the stride
var _path_last := Vector3.INF
var _path_said := false


func move_by(delta_move: Vector3, delta: float) -> void:
	if not _striding and delta_move.length_squared() > 0.000001:
		_own_move_f = Engine.get_process_frames()
	super(delta_move, delta)


func _stride_keep() -> float:
	if _keep_x < 0.0:
		var m: Dictionary = get_script().get_script_constant_map()
		_keep_x = float(m.get("KEEP_X", Room.HALF_W - 2.6))
	return _keep_x


func _telegraph_out() -> bool:
	for t in _telegraphs:
		if is_instance_valid(t) and not t.harmless:
			return true
	return false


func _boss_stride(hero: Hero, delta: float) -> void:
	var pace := move_speed if stride_speed < 0.0 else stride_speed
	if dead or pace <= 0.0 or not is_inside_tree() or visual == null or not visual.visible:
		return
	if hold_still_left > 0.0:
		hold_still_left -= delta
		return
	if ("_hidden" in self and get("_hidden")) or ("_under" in self and get("_under")):
		return   # blinked away or under the water
	if Engine.get_process_frames() - _own_move_f <= 1:
		return   # it walked, charged or leapt on its own this frame
	if _acting or _wind_left > 0.0 or _frozen_left > 0.0 or _telegraph_out():
		return
	var busy: bool = bool(get("_busy")) if "_busy" in self else true   # (no brain flag, a caster: it keeps its distance)
	var to := hero.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d < 0.05:
		return
	var n := to / d
	_stride_t -= delta
	if _stride_t <= 0.0:
		_stride_t = randf_range(1.6, 2.8)
		_stride_side = -_stride_side
	var keep := _stride_keep()
	var side := Vector3(-n.z, 0.0, n.x) * _stride_side
	if absf(global_position.x) > keep - 0.15 and side.x * signf(global_position.x) > 0.0:
		_stride_side = -_stride_side   # the edge of the picture: back the other way
		side = -side
		_stride_t = randf_range(1.6, 2.8)
	var near := 2.2 + body_r() * 0.5
	var lo := (near if not busy else 3.5 + body_r() * 0.4)
	var hi := (near + 0.6 if not busy else 6.5)
	var radial := 0.0
	if d < lo:
		radial = -clampf((lo - d) / 1.2, 0.3, 1.0)
	elif d > hi:
		radial = clampf((d - hi) / 1.2, 0.3, 1.0)
	var dir := (side + n * radial * 1.4).normalized()
	if Room.current:
		dir = Room.current.steer(global_position, dir, radius)
	var speed := pace * (STRIDE_BUSY if busy else STRIDE_FREE)
	if _slow_left > 0.0:
		speed *= 0.55
	if not IcePatch.all.is_empty() and IcePatch.under(global_position):
		speed *= IcePatch.FOE_SLOW
	speed *= Game.surge_mult()
	var was := global_position
	_striding = true
	move_by(dir * speed * delta, delta)
	if absf(global_position.x) > keep:
		# Repair 19i (re-review seats 4/33/70: outside the middle strip after its own leap or
		# charge, a boss was set back in one frame, up to 1.45 m through pillars and walls):
		# it walks back in, a little faster than its stride, through the room's own collision.
		var back := minf(absf(global_position.x) - keep, speed * 1.5 * delta)
		move_by(Vector3(-signf(global_position.x) * back, 0.0, 0.0), delta)
	_striding = false
	var went := (global_position - was).length()
	_stride_m += went
	if went < speed * delta * 0.25:
		_stride_t = minf(_stride_t, 0.15)   # blocked by a prop: turn about soon
	if not busy:
		face(to, 6.0, delta)   # (during a move its own code turns it: a beam, a breath)
	if stride_walks:
		visual.set_moving(true)


func _note_path() -> void:
	if _path_last != Vector3.INF and not dead:
		_path_m += minf((global_position - _path_last).length(), 3.0)
		if Game.state == Game.State.PLAYING:
			_path_t += get_process_delta_time()
	_path_last = global_position
	if dead and not _path_said:
		_path_said = true
		print("[bosswalk] %s walked %.1f m (%.1f m of it stepping round the hero) in %.0f s" % [kind_name(), _path_m, _stride_m, _path_t])


func stand(delta: float) -> void:
	visual.set_moving(false)
	move_by(Vector3.ZERO, delta)


func track(t: Telegraph) -> Telegraph:
	_telegraphs = _telegraphs.filter(func(x): return is_instance_valid(x))
	_telegraphs.append(t)
	if is_boss and t != null and not t.harmless and t.duration >= 0.35 and _wind_left <= 0.0 and not _acting:   # (v647: an acting boss keeps its pose)
		_wind_len = minf(t.duration, 1.6)
		_wind_left = _wind_len
		_wind_pose(t)
	return t


## Version 619 (12-critic review of 609, fix 3, "monsters that act": "every boss raises the
## same arms for every move"): the body says what is coming. A blow on the ground round the
## boss: it hauls its weapon up overhead and holds it (the chop lands with the blow). A line
## out from it (a charge, a beam, a breath): it draws back, coiled. Marks away from it (a
## rain of spells): it lifts both arms and calls them down. Each boss can set its own
## (POSES), so the Pharaoh spreads its arms like wings, the Star Eater throws its head back
## to open its maw, and the Archivist raises its tome to slam it.
const POSES := {
	"near": ["2H_Melee_Attack_Chop", 0.34],
	"line": ["1H_Melee_Attack_Stab", 0.3],
	"far": ["Spellcast_Summon", 0.42],
}
var poses := {}   # a boss's own: {"near"|"line"|"far": [animation, where to hold]}

func _wind_pose(t: Telegraph) -> void:
	if visual == null:
		return
	var at := t.global_position
	var d := Vector2(at.x - global_position.x, at.z - global_position.z).length()
	var kind := "line" if t._is_line and d < radius + 2.5 else ("near" if d < radius + 2.2 else "far")
	var p: Array = poses.get(kind, POSES[kind])
	if not visual.wind_pose(str(p[0]), float(p[1])):
		visual.wind_pose(str(POSES[kind][0]), float(POSES[kind][1]))
	_posed(kind, true)


## A boss's own flourish on its wind-up (wings out, the star swelling); `on` false at the blow.
## `_kind` "act": the big pose before a floor attack (act_begin), held to its end.
func _posed(_kind: String, _on: bool) -> void:
	pass


## Version 647 (12-critic review of 633, fix 3, "monsters act": "the Pharaoh, Archivist and
## Star Eater stand still while the floor attacks"): a boss calling a floor attack first
## strikes a big pose for half a second, then holds it while the attack plays out, so any
## picture of the attack shows who is making it. It rises off the floor and rears back,
## throws its arms up (act_pose, its own), a ring of its colour bursts out at its feet, a
## pool of its light opens under it and its body is lit in that colour; at the end of the
## move it sinks back down. The boss's brain calls act_begin() before a move (awaiting it)
## and act_end() after.
const ACT_TIME := 0.5
const ACT_PACE := 0.3       # (v684: a boss that poses before each move rests this much less after it)
const ACT_LIFT := 0.24      # how high it rises, times its height scale
const ACT_REAR := 0.12      # how far it rears back (radians)
var act_pose := ["Spellcast_Raise", 0.55]
## Version 684 (12-critic review of 662, fix 6: "7 of 10 floor bosses have no strike pose";
## "the full 647 treatment for the other seven: a 0.5 s body wind-up per attack: raise, rear
## back or coil"): a boss's own pose for each of its moves, so the body says which is coming
## (the King hauls his sword up for the bone ring and crouches for the leap, the Forgemaster
## raises his hammer for the presses). Moves not named here take act_pose.
var act_poses := {}
var act_col := Color(1.0, 0.8, 0.45)
var _acting := false
var _act := 0.0             # 0 standing .. 1 posed
var _act_pool: MeshInstance3D
var _act_light: OmniLight3D

func act_begin(move := "", hold := true) -> void:
	if visual == null or dead or not is_inside_tree():
		return
	if _wind_left > 0.0:
		_wind_left = 0.0
	_strike_left = 0.0
	_acting = true
	_flinch_left = maxf(_flinch_left, ACT_TIME - 0.05)   # (v684: it plants its feet for the pose)
	visual.wind_release()
	var p: Array = act_poses.get(move, act_pose)
	if not visual.wind_pose(str(p[0]), float(p[1])):
		visual.wind_pose("Spellcast_Raise", 0.55)
	_posed("act", true)
	var r := body_r()
	Fx.shockwave(global_position, act_col, r * 2.6, 0.5)
	Fx.dust_ring(global_position, Color(act_col, 0.75), r * 1.9, 30, 0.5)
	Fx.magic(center(), act_col, 16)
	Sfx.play(roar_sound, 0.32, 1.3)
	Game.shake(0.12)
	if _act_pool == null:
		_act_pool = U.floor_quad(self, Vector2(r * 3.4, r * 3.4), U.unlit(Color(act_col, 0.5), U.soft_circle()).duplicate(), Vector3.UP * 0.045)
		_act_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_act_light = OmniLight3D.new()
		_act_light.light_color = act_col
		_act_light.omni_range = r * 3.2 + 2.0
		_act_light.shadow_enabled = false
		add_child(_act_light)
		_act_light.position = Vector3(0, center_height * 0.9, 0.6)
	_act_glow(0.0)
	await GameClock.wait(self, ACT_TIME)   # (hard-pass fix 1a: game time)
	# (v684: `hold` false: the pose is the move's wind-up only; it lets go as the move starts,
	# the rest of the animation playing as the blow, and the body acts out each blow of the
	# move after it (the critics: "the Pharaoh holds one pose for all 12 frames"))
	if not hold and is_instance_valid(self):
		act_end()


func act_end() -> void:
	if not _acting:
		return
	_acting = false
	if visual != null and not dead:
		visual.wind_release()
		_posed("act", false)


## The pool and light follow the pose (`k` 0..1).
func _act_glow(k: float) -> void:
	if _act_pool == null:
		return
	_act_pool.visible = k > 0.01
	_act_light.visible = k > 0.01
	_act_pool.scale = Vector3.ONE * (0.6 + 0.4 * k)
	(_act_pool.material_override as StandardMaterial3D).albedo_color.a = 0.5 * k
	_act_light.light_energy = 2.6 * k


## Version 599 (12-critic review of 598, fix 1: "tells are only floor circles; the body never
## winds up", and "the King's face is lost under his crown near the camera"): while a boss's
## floor warning fills, the boss itself coils for the blow: it sinks and rears back, trembling
## as the warning ends, then lunges forward as the blow lands. And a boss the camera sees
## steeply from above (near the bottom of the screen) leans its head back a little, so its
## face shows instead of the top of its crown. (Leaning back near the bottom only; a boss up
## by the boss bar stays upright, so its face never rises under the bar.)
var _wind_left := 0.0
var _wind_len := 0.0
var _strike_left := 0.0
var _wound := false
var _face_tilt := 0.0
const WIND_REAR := 0.15
const WIND_SINK := 0.12
const STRIKE_TIME := 0.24
const FACE_TILT_MAX := 0.26

func _boss_windup(delta: float) -> void:
	if visual == null:
		return
	var tilt := 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		var head := global_position + Vector3.UP * head_top()
		var to := cam.global_position - head
		var pitch := atan2(to.y, Vector2(to.x, to.z).length())
		tilt = clampf((pitch - deg_to_rad(50.0)) * 0.9, 0.0, FACE_TILT_MAX)
	_face_tilt = move_toward(_face_tilt, tilt, delta * 0.8)
	var h := clampf(center_height / 1.2, 1.0, 3.0)
	# (the face tilt leans the head away from the camera, whichever way the boss faces: in
	# the body's own frame, the world's "away" (-z) split between its two lean axes)
	var away := global_transform.basis.orthonormalized().inverse() * Vector3(0, 0, -1)
	var rx := _face_tilt * away.z
	var rz := -_face_tilt * away.x
	if _acting or _act > 0.0:   # (v647: the big pose of a floor attack)
		_act = move_toward(_act, 1.0 if _acting and not dead else 0.0, delta / (ACT_TIME * 0.7 if _acting else 0.3))
		var ak := _act * _act * (3.0 - 2.0 * _act)
		visual.position.y += (ACT_LIFT + 0.03 * sin(_live_t * 3.0)) * h * ak
		rx += ACT_REAR * ak
		_act_glow(ak)
	if _wind_left > 0.0:
		_wind_left -= delta
		var u := 1.0 - clampf(_wind_left / maxf(_wind_len, 0.01), 0.0, 1.0)
		var k := smoothstep(0.0, 0.6, u)
		rx += WIND_REAR * k
		visual.position.y -= WIND_SINK * h * k
		rz += sin(_live_t * 46.0) * 0.035 * smoothstep(0.55, 1.0, u)
		if _wind_left <= 0.0:
			_strike_left = STRIKE_TIME
			visual.wind_release()   # (v619: the held pose plays out: the blow lands)
			_posed("", false)
	elif _strike_left > 0.0:
		_strike_left -= delta
		var s := clampf(_strike_left / STRIKE_TIME, 0.0, 1.0)
		rx -= 0.16 * s
		visual.position.y += 0.1 * h * s
	if rx != 0.0 or rz != 0.0 or _wound:
		visual.rotation.x = rx
		visual.rotation.z = rz
		_wound = rx != 0.0 or rz != 0.0


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if not can_be_hit():
		return
	if not is_boss and not special_hit:
		push *= 1.0 - Game.wake(Game.Wakes.HEAVY)
	if held_left > 0.0 and amount < Actor.KILL:
		amount *= HuntHorn.HELD
	if _ward_hits > 0 and amount < Actor.KILL:
		# Version 546 (review of 539, fix 4, "the Meteor's payoff was BLOCKED"): a special goes
		# through the bubble: it shatters with its own burst and the blow lands.
		if special_hit:
			_ward_shatter()
		else:
			_ward_block()
			return
	# Version 307: Deep Freeze shatters a chilled skeleton that falls to 20% health (a boss
	# only takes +30%, as the card used to give everyone).
	var shatter := false
	if special_hit and special_share > 0.0 and one_shots() and amount < Actor.KILL:
		amount = maxf(amount, max_health * special_share * (0.5 if elite else 1.0) + 0.5)
	if _slow_left > 0.0 and Game.hero and Game.hero.perks.has("deepfreeze") and amount < Actor.KILL:
		if not one_shots():
			amount *= 1.3
		elif health - amount <= max_health * Upgrades.pct("deepfreeze"):
			amount = maxf(amount, health)
			shatter = true
	if Game.hero and Game.hero.perks.has("executioner") and health < max_health * Upgrades.pct("executioner", 1):
		amount *= 1.0 + Upgrades.pct("executioner")
	var plated := is_instance_valid(armor) and armor.left > 0.0 and amount < Actor.KILL
	if is_boss:
		if _roar_left > 0.0:
			amount *= ROAR_DAMAGE
		if not _half_met and amount < Actor.KILL and takes_armor():
			amount = minf(amount, maxf(health - max_health * HALF_STOP, 1.0))
		if _guard_left > 0.0 and not plated:
			amount = minf(amount, health - 1.0)
			if amount <= 0.0:
				Fx.sparks(center())   # still answers the hit, but holds on to its last health
				if visual:
					visual.hit()
				# Dec 17 (Jesse's outer-screen recording: the King sat at 1% for ~6 s, hits only
				# sparked and the chain broke, "CHAIN BROKEN x2.5", though the hero never stopped
				# hitting): a held blow says so over the boss, rings off him in his colour, and
				# keeps the chain alive like any other blow on a boss.
				var hold_col := boss_color().lerp(Color.WHITE, 0.3)
				Fx.hit_burst(center(), 1.2, hold_col)
				if Time.get_ticks_msec() - _blocked_ms > 1400:
					_blocked_ms = Time.get_ticks_msec()
					DamageNumber.word(self, "HOLDING ON!", hold_col)
				Game.note_progress()
				Game.hit_keeps_chain(self, 0.0)
				return
	# v467 (review of 456, fix 8, "a visible push"): a skeleton is shoved a third further by
	# a hit (it slid about 20 cm, too little to see).
	if plated:
		health += amount   # (the armor takes the whole blow; what is under it is not touched)
	var hp_before := health
	_last_shove = push * knockback_scale * (1.0 if is_boss else SHOVE)
	super.take_damage(amount, direction, push * knockback_scale * (1.0 if is_boss else SHOVE), crit)
	Game.report_event("dealt", maxf(0.0, hp_before - health))   # version 520: damage dealt (match report)
	Game.note_progress()
	if plated:
		armor.hit(hp_before - health, direction)
	# (round-3 fix 2: a blow on a boss kept the chain alive; round-4 fix 1: a blow on any
	# skeleton does, and a boss's blows grow it, see Game.hit_keeps_chain)
	if health < hp_before:
		Game.hit_keeps_chain(self, hp_before - health)
	# v467 (fix 8, "a contact spark"): every hit on a skeleton throws a spark where it lands
	# (on its side towards the blow, a little in front of it), and a hard shove kicks up dust
	# at its feet. At most about 11 a second each.
	if not is_boss and push > 0.0 and amount < Actor.KILL and Time.get_ticks_msec() - _spark_ms > 90:
		_spark_ms = Time.get_ticks_msec()
		var back := -direction
		back.y = 0.0
		var hit_at := center() + (back.normalized() * radius * 0.9 if back.length_squared() > 0.0001 else Vector3.ZERO)
		var eye := get_viewport().get_camera_3d()
		if eye:
			hit_at += (eye.global_position - hit_at).normalized() * 0.3
		Fx.hit_sparks(hit_at, _hit_spark_col())
		# v513 (review of 509, fix 2): the blow throws a spray on along its path and pops a
		# burst of rays where it lands, two to three times the old twinkle, so a hit shows in
		# a still.
		Fx.hit_spray(hit_at, direction, _hit_spark_col(), 1.3 if crit else 1.0)
		Fx.hit_burst(hit_at, 1.5 if crit else 1.15, _hit_spark_col())
		# v724 (review of 708, fix 4: "a hit flash with bone chips"): a blow knocks a couple of
		# chips of bone off where it lands, at most about five times a second each
		if Time.get_ticks_msec() - _chip_ms > 200:
			_chip_ms = Time.get_ticks_msec()
			Fx.bone_chunks(hit_at, 2 if crit else 1, chunk_col())   # (the same bone its kill throws) (round-4 fix 5: 3 / 2)
		_recoil_from(direction, 1.3 if crit else 1.0)   # (v604: the body snaps back and squashes)
		# v485 (review of 479, fix 6): every shove kicks up a puff at its feet (only hard
		# shoves did), so the push-back shows as a skid, not just a slide.
		if not dead:
			Fx.dust(global_position, 5 if push * knockback_scale >= 3.0 else 3)
			Fx.skid(global_position, direction)
	if shatter and dead:
		Fx.impact(center(), ICE_COL, 2.2)
		Fx.magic(center(), Color(0.85, 0.97, 1.0), 22)
		Sfx.play("crack", 0.6, 1.15)
	if _bar:
		_bar.reveal()
	# A hit worth a quarter of its health staggers it and breaks a swing still winding up.
	# Bosses never flinch, and fast weak shots can't lock a skeleton in place.
	# Version 122: a boss shows a big hit (8% of its health or more): a quick size punch and
	# a burst of sparks, at most every 0.4 s.
	# v434 (re-review of v428, fix 6, "a boss hit shows"): every hit on a boss pops a white
	# flash where it lands (on its side towards the hero), at most about 8 a second.
	if not dead and is_boss and amount < Actor.KILL and Time.get_ticks_msec() - _impact_at > 120:
		_impact_at = Time.get_ticks_msec()
		var toward := direction * -1.0
		toward.y = 0.0
		# (v639: a third of the way out to its side, not the whole body width: with the hero
		# below the boss on the screen, the full width put the burst under the body)
		var at := center() + (toward.normalized() * minf(body_r() * 0.35, 0.6) if toward.length_squared() > 0.0001 else Vector3.ZERO)
		var cam := get_viewport().get_camera_3d()
		if cam:
			at += (cam.global_position - at).normalized() * minf(body_r(), 1.2)   # (in front of the body, not inside it)
		# (v437, fix 5: the star was a tenth of the Tyrant; it grows with the boss's body now)
		var big := clampf(body_r() * 1.4, 1.6, 4.2)
		# (v443, rebuild 4: no inked star sticker over the face; the boss's body pops white and
		# a burst of light in the shot's colour flares where the shot lands, at chest height)
		at.y = lerpf(global_position.y, at.y, 0.7)
		# (v639, review of 633 fix 1: "the flash lands below the Pharaoh's body": a boss whose
		# middle sits low, or who floats, took the burst at its feet; it lands at the middle of
		# the body as the camera sees it now, half way up to the top of its head)
		at.y = maxf(at.y, global_position.y + head_top() * 0.5)
		Fx.impact(at, Color(1.0, 0.96, 0.85), big * (1.1 if crit else 0.85), 0.05)
		Fx.hit_burst(at, big * (1.3 if crit else 1.1), _hit_spark_col())
		Fx.hit_sparks(at, _hit_spark_col())
		# Version 611 (12-critic review of 609, fix 1: "boss hits are only a spark, and the
		# boss body never flinches"): the whole body gives a little along the blow, rocks
		# back from it and springs back, so a hit on a boss lands on the body, not beside it.
		# Version 639 (12-critic review of 633, fix 1: "the Pharaoh never flinches"; "bosses
		# snap their head back"): the rock back is a real snap now, about 13 degrees (20 on a
		# critical hit), the body giving a quarter of its width, and the plates flash white-hot
		# for two frames (CharacterVisual.hit).
		# Version 670 (12-critic review of 662, fix 1: "bosses rock back a step on heavy hits";
		# "the Colossus takes four flashes in 1.7 s and never rocks back"): a heavy blow (a
		# critical, a special, or a twentieth of its health) staggers it back a whole step,
		# tipped well back, with dust kicked up where its feet slide; the lighter blows flinch.
		if visual and _roar_left <= 0.0:
			var heavy := crit or special_hit or amount >= max_health * 0.05
			if heavy and visual.stagger(direction, clampf(body_r() * 0.75, 0.7, 1.6), 0.5):
				var back := direction
				back.y = 0.0
				Fx.dust(global_position + back.normalized() * body_r() * 0.4, 10)
				Fx.skid(global_position, direction)
				Game.shake(0.12)
			else:
				visual.flinch(direction, clampf(body_r() * 0.24, 0.25, 0.6), 0.34 if crit else 0.23)
	elif not dead and not is_boss and crit and amount < Actor.KILL:
		# (v437, fix 5: a critical hit on a skeleton pops a small star too, so crits show)
		var cam2 := get_viewport().get_camera_3d()
		var at2 := center()
		if cam2:
			at2 += (cam2.global_position - at2).normalized() * radius
		Fx.impact(at2, Color(1.0, 0.92, 0.6), 1.9, 0.05)   # (v443: a bright burst, not a star sticker)
		Game.hit_stop(0.05)   # (and a pause, so a critical hit is felt; v485: 0.03 was a blink nobody felt)
	elif not dead and not is_boss and amount < Actor.KILL and Game.hero and Time.get_ticks_msec() - _pause_ms > 180 \
			and global_position.distance_squared_to(Game.hero.global_position) < 3.0 * 3.0:
		# v453 (review of 446, fix 7, "every hit is felt"): a hit up close (a swing, a point-
		# blank shot) stops time for a blink too, at most about 6 times a second.
		_pause_ms = Time.get_ticks_msec()
		_any_pause_ms = _pause_ms
		# (v639, review of 633 fix 1: "hit-stop scaled to damage": two frames for a light blow,
		# three for one that takes a third of its health)
		Game.hit_stop(clampf(0.055 + 0.1 * amount / maxf(max_health, 1.0), 0.055, 0.1))   # (v545, review of 539 fix 3: a 2-3 frame pause within 3 m) (v485: 0.025)
	elif not dead and not is_boss and amount < Actor.KILL and Game.hero and Time.get_ticks_msec() - _any_pause_ms > FAR_PAUSE_GAP \
			and _on_screen():
		# Version 697 (12-critic review of 686, fix 3: "hits from more than 3 m get no pause;
		# Rogue and Mage hits are a number and a blink"; "a damage-scaled pause on every on-screen
		# hit, ranged too"): a shot landing anywhere on screen stops time for a frame or two,
		# scaled to the blow, at most about five times a second across all skeletons.
		_any_pause_ms = Time.get_ticks_msec()
		_pause_ms = _any_pause_ms
		Game.hit_stop(clampf(0.042 + 0.08 * amount / maxf(max_health, 1.0), 0.042, 0.075))   # (round-4 fix 5: from 0.035, "tiny freeze on every hit")
	if not dead and is_boss and amount >= max_health * 0.06 and Time.get_ticks_msec() - _big_hit_at > 400:
		_big_hit_at = Time.get_ticks_msec()
		_punch_scale(1.08, 0.06, 0.18)
		_boss_flinch()
		Fx.magic(center(), Color(1.0, 0.9, 0.6), 18)
		Sfx.play("crack", 0.5)
		Game.shake(0.15)
		Game.hit_stop(0.06)   # (v485, fix 6: a big hit on a boss stops time for a beat too)
	elif not dead and is_boss and crit and amount < Actor.KILL and Time.get_ticks_msec() - _pause_ms > 350:
		_pause_ms = Time.get_ticks_msec()
		Game.hit_stop(0.04)   # (v485: and a boss crit, a shorter one)
	elif not dead and is_boss and amount < Actor.KILL and Game.hero and Time.get_ticks_msec() - _pause_ms > 350 \
			and global_position.distance_to(Game.hero.global_position) < body_r() + 3.0:
		# (v639, review of 633 fix 1: "every melee contact gets a two-frame pause": a blow on a
		# boss from up close stops time for two frames too, at most about three times a second)
		_pause_ms = Time.get_ticks_msec()
		Game.hit_stop(0.05)
	if not dead and not is_boss and (amount >= max_health * (0.25 + Game.wake(Game.Wakes.STEADY)) or special_hit):
		# (v612, review of 609 fix 1: "the pack survives the special and keeps hitting her": a
		# special's blow staggers whatever it doesn't kill, so it is seen to land)
		_flinch_left = maxf(_flinch_left, FLINCH_TIME * (2.5 if special_hit else 1.0))
		if is_instance_valid(_swipe):
			_swipe.cancel()
			_swipe = null
			_contact_cooldown = 0.4


## The hero's shot colour, for the sparks of a hit (bright, so they show on any boss).
func _hit_spark_col() -> Color:
	var h := Game.hero
	if h != null and is_instance_valid(h):
		return (h.shot_tint as Color).lightened(0.35)
	return Color(1.0, 0.85, 0.5)


static var _deaths_frame := -1
## v697: the last pause any skeleton's hit gave (ms), and the least gap between far pauses.
static var _any_pause_ms := -100000
const FAR_PAUSE_GAP := 160   # (round-4 fix 5: 190)


func _on_screen() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(global_position):
		return false
	var p := cam.unproject_position(center())
	return get_viewport().get_visible_rect().grow(-20.0).has_point(p)


const SHOVE := 2.4   # (v611, review of 609 fix 1: a blow slides a skeleton about half a metre) (v596, review of 582 fix 8: "no still shows a push": about 0.4 m now, was 0.3)
## v611 (review of 609, fix 1: "the close-hit pause is about one frame"): two frames at 30.
const HIT_PAUSE := 0.07
## v611: how far a killed skeleton is thrown along the blow (a special throws further).
const FLING := 1.05
const FLING_SPECIAL := 1.6
## v611 (review of 609, fix 1: "generic white bones"): what each family breaks into, by the
## sound it dies with (pale bone unless it says otherwise).
const CHUNKS := {"die_bat": Color(0.42, 0.12, 0.16), "die_cinder": Color(0.3, 0.24, 0.22),
	"die_clock": Color(0.66, 0.42, 0.3), "die_drowned": Color(0.6, 0.78, 0.72), "die_frost": Color(0.76, 0.9, 1.0),
	"die_geode": Color(0.62, 0.45, 0.86), "die_hush": Color(0.46, 0.43, 0.52), "ink": Color(0.14, 0.12, 0.22),
	"die_shade": Color(0.55, 0.1, 0.18), "die_root": Color(0.42, 0.32, 0.22), "die_snow": Color(0.92, 0.95, 1.0),
	"die_spore": Color(0.74, 0.55, 0.74), "die_mummy": Color(0.82, 0.72, 0.55), "die_void": Color(0.32, 0.27, 0.46),
	"die_bell": Color(0.72, 0.58, 0.44)}

func chunk_col() -> Color:
	return CHUNKS.get(die_sound, Color(0.95, 0.91, 0.8))
var _spark_ms := -100000
var _chip_ms := -100000
var _blocked_ms := -100000
static var _pause_ms := -100000   # (v453: the last close hit's blink of a pause)
static var _deaths_n := 0

func _on_death() -> void:
	if is_boss:
		DamageNumber.drop_word(self)
	if _ice_block:
		_ice_block.visible = false
	if _p2_look:   # (v547: the phase-2 crown and ring go with it)
		_p2_look.queue_free()
		_p2_look = null
	for n in _p2_parts:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_p2_parts.clear()
	if is_instance_valid(armor):
		armor.queue_free()
	_acting = false
	_act = 0.0
	_act_glow(0.0)   # (v647: its pool and light go out)
	for t in _telegraphs:
		if is_instance_valid(t):
			t.cancel()
	_telegraphs.clear()
	# Version 403 (re-review of v400, fix 3): a plain skeleton breaks apart (CharacterVisual.
	# crumble) with a ring on the floor; bosses keep their long fall.
	# Several kills in one frame (a pierce, a special) throw half the bones each, so a group
	# kill doesn't bury the hero in white.
	var frame := Engine.get_process_frames()
	_deaths_n = _deaths_n + 1 if frame == _deaths_frame else 1
	_deaths_frame = frame
	var bones_k := 1.0 if _deaths_n <= 1 else 0.5
	var ring := ChainSpine.color_for(Game.chain)
	var ring_r := 1.6 if radius < 0.8 else 2.4
	var chunks := chunk_col()
	var n_bones := int((7 if radius < 0.8 else 10) * bones_k)   # (round-4 fix 5: 12 / 17, "bones bury the coins")
	var flung := false
	if is_boss:
		visual.die()
	elif not _crumbling and last_blow.length_squared() > 0.0001 and visual:
		# Version 611 (12-critic review of 609, fix 1: "kills pop: a sculpted skeleton becomes
		# generic white bones in one frame"): the skeleton is thrown along the blow, its own
		# body tumbling back in a low arc with its weapon spinning away, and only breaks where
		# it lands, into bones of its own family's colour, in a ring of dust.
		flung = true
		visual.fling(last_blow, FLING_SPECIAL if special_hit else FLING, func(at: Vector3):
			Fx.bone_chunks(at, n_bones, chunks)
			Fx.dust_ring(at, Color(0.75, 0.7, 0.66, 0.6), ring_r * 0.75, 16, 0.35)
			Fx.shockwave(at, ring, ring_r, 0.26))
	else:
		visual.crumble()
		# (critic: a filled pale disc per kill fogged the floor in a group kill; a thin ring in
		# the chain's colour that rushes out and is gone in a quarter second)
		Fx.shockwave(global_position, ring, ring_r, 0.26)
	# Version 339 (visual review fix 4): real bones fly, and a pop of light at the body.
	# Version 386 (visual review of v383, fix 5): a kill read as a white puff (a big white pop
	# and 22 white dots). Now it is mostly bones: more of them, fewer dots, and a smaller pop
	# in the chain's colour (bone, then gold, then red-hot), so a streak shows in every kill.
	# Version 576 (review of 567, fix 4: round white puffs, "popcorn"): splinters and one sharp
	# star flash in the chain's colour (Fx.kill_burst), never a round pop on the hero.
	Fx.kill_burst(global_position, ChainSpine.color_for(Game.chain).lerp(Color.WHITE, 0.15), int(6 * bones_k), radius >= 0.8, chunks)   # (round-4 fix 5: 10 splinters)
	if not flung:
		Fx.bone_chunks(global_position, n_bones, chunks)
	# The crunch climbs as the chain grows (x3 is about two semitones up), so a good streak
	# sounds like one.
	Sfx.play(die_sound, 0.8, 1.0 + 0.065 * clampf(Game.chain - 1.0, 0.0, 3.0))
	Game.hit_stop(0.075)   # v611 (review of 609 fix 1): two frames and a bit (v339: 0.055, a tiny freeze)
	Game.shake(0.14)
	if _bar:
		_bar.queue_free()
	if Game.hero:
		Game.hero.on_kill()
		_death_burst(Game.hero)
		if Game.hero.perks.has("splinters"):
			_splinters(Game.hero)
	if _tag:
		_tag.visible = false
	if _bubble:
		_bubble.visible = false
	if _parts.has("halo"):
		(_parts.halo as Node3D).visible = false
	if _parts.has("plates"):
		(_parts.plates as Node3D).visible = false
	_drop_held()   # (v707: a keg held up or a crack opening goes with it)
	if _pool:
		_pool.visible = false
	# An elite's last move (not when it crumbles because its boss fell). Before the game
	# counts it as gone, so its split skeletons keep the room from ending.
	if not _crumbling and Game.state == Game.State.PLAYING and Room.current:
		if elite_move == "split":
			_split()
		elif elite_move == "burst":
			_keg_swell(global_position + Vector3.UP * 0.9)
			_dart_fan(global_position, Game.hero.global_position if Game.hero else global_position, kind_name())
	var hearts := (FIRST_RUN_HEARTS if Game.first_run else 1.0) * Game.assist_hearts()
	if randf() < drop_chance * hearts + (Game.heart_bonus if drop_chance > 0.0 else 0.0) and not Game.curses.has("famine"):
		Pickup.drop(global_position)
	var coins := coin_value()
	if Game.hero and coins > 0:
		coins = U.round_random(coins * COIN_RATE * (1.0 + Game.hero.coin_bonus) * Game.chain_coins() * Game.coin_mult())
	if is_boss and Game.boss_chest_takes(self):
		Game.chest_coins += coins   # v688: the last boss's coins are in the chest it leaves (game.gd _win)
	else:
		Pickup.drop_coins(global_position, coins)
	FeastHall.fell(self)
	Game.on_enemy_died(self)
	get_tree().create_timer(2.5, false).timeout.connect(queue_free)
