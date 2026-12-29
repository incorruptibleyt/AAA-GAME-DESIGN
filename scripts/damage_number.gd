class_name DamageNumber
extends Label3D
## Numbers that pop out of whatever got hit and float away. Quick hits on the same target
## add up into one number, which sits up and to the side so it never hides the skeleton,
## and slides down below the top bar so it never covers the health, room or chain.

const LIFE := 0.75
## A hit this soon after the last one joins its number instead of making a new one.
const MERGE := 0.4
## Hits on skeletons join a number for longer, while it's still clearly on screen: a
## special's rings of bolts hit the same skeleton every half second or so, and each ring
## used to stack a new number on top of the last ("13" over "13").
const FOE_MERGE := 0.6
## Where numbers sit, from the middle of whatever was hit: above it and to the right.
const OFFSET := Vector3(0.2, 0.95, 0)   # (v513, review of 509 fix 2: on the skeleton's head, not floating off to its side)
## In a big fight only this many numbers stay up; older ones start fading early (A-7).
const MAX_LIVE := 7   # (round-4 fix 5: "late fights are a soup of numbers"; was 10, and each is bigger now)
## Hits on skeletons this close (metres) to a number still adding up join it: a special
## move hitting a crowd shows one growing total instead of a pile of 5 or more numbers.
const CLUSTER := 1.6
## ...for this long after it first showed, so a long brawl still shows fresh numbers.
const CLUSTER_TIME := 0.8
## Version 278: a number adds up for at most this long, then lets go and fades while the
## next hit starts a fresh one. A boss under steady fire (the Rogue's knives and bolts)
## kept one number growing to 1,700 and more over its head for the whole fight.
const MERGE_SPAN := 1.2

var _age := 0.0
var _shown := 0.0   # seconds since it first showed (never reset by a merge)
var _size := 1.0
var _hot := 0   # (round-2 fix 5: the chain's tier when it was hit: 1 = x2, 2 = full)
var _total := 0.0
var _prefix := ""
var _rise := 0.0
var _lift := 0.0
var _follow: Actor
## A number for damage done to skeletons (crowded ones can share it; the hero's never do).
var _foe := false
var _base := Vector3.ZERO
## The number still adding up for each target ("<id>hit" / "<id>heal").
static var _live := {}
## Version 126 (audit #12): finished numbers wait here (hidden) to show the next hit.
static var _spare: Array = []
const SPARE_CAP := 16
var _key := ""
## Version 213: where the number sits from its target (the hero's sit higher, off to the side).
var _off := OFFSET
## v391: up and to the LEFT of the hero (skeletons' numbers go up and right), so the hero's
## own number never lands on a skeleton's number or health bar.
## Version 403 (re-review of v400, fix 3): just above the hero's head, a little to the left
## (it was 1.2 m off and could be pushed up by other numbers, landing ~250 px from the hero,
## so the hurt read as something happening elsewhere).
const HERO_OFFSET := Vector3(-0.1, 2.3, 0)
## v391 (review v388 fix 3): the colour of damage the hero takes.
const TAKEN := Color(1.0, 0.3, 0.26)
## A boss's number sits beside its head (numbers sat on boss faces), bigger.
const BOSS_OFFSET := Vector3(1.7, 2.1, 0)
const BOSS_SIZE := 1.3
## How high a skeleton's number right by the hero floats up out of the crowd.
const NEAR_UP := 1.1
var _up := 0.0
var _boss := false
## v485 (review of 479, fix 6): a critical hit's number (gold, bigger, allowed a little taller).
var _crit := false


## Damage taken by `who`. Hits on the hero are red; crits turn the number gold and bigger.
## Version 406: while above 0 (seconds, counted down by the hero) hits on skeletons show no
## number: a special is landing, and its one total shows when it ends.
static var hush_left := 0.0

static func hit(who: Actor, amount: float, crit: bool) -> void:
	# Version 213 (hardest review fix #10/#17): the hero's own hits are white on a dark red
	# edge (red on the red and orange floors could not be read), on the hero's far side.
	# Version 386 (visual review of v383, fix 5): one style for every hit. White with the ink
	# edge, gold and bigger for a critical hit; the hero's own hits are the same white with a
	# minus in front (a red edge and numbers growing to nearly twice the size before read as
	# three different styles).
	# v391 (review v388 fix 3): damage you take is red again (on the ink edge, which reads on
	# the red floors too) and shakes as it pops; damage you deal stays white.
	var mine := who.team == Actor.Team.HERO
	if not mine and hush_left > 0.0:
		return   # (v406: a special is landing; its one big total shows when it ends)
	_add(who, "hit", amount, TAKEN if mine else Color.WHITE, "-" if mine else "", crit)


## v434 (re-review of v428, fix 6): a short word over a skeleton instead of a number
## ("BLOCKED" when a ward bubble takes the hit), in `col`, a little smaller.
static func word(who: Actor, text: String, col: Color, big := 0.8) -> void:
	_add(who, "word", 0.0, col, "", false)
	var n: Variant = _live.get("%dword" % who.get_instance_id())
	if is_instance_valid(n):
		(n as DamageNumber).text = text
		(n as DamageNumber)._size = big
		(n as DamageNumber)._off = OFFSET + Vector3(-0.75, 1.3, 0)   # (over the skeleton, above its numbers)


## 19t glitch hunt ("HOLDING ON!" stayed over the King's face through his fall): a word over
## `who` goes at once (a boss's death calls it).
static func drop_word(who: Actor) -> void:
	var n: Variant = _live.get("%dword" % who.get_instance_id())
	if is_instance_valid(n):
		(n as DamageNumber)._done()


static func healed(who: Actor, amount: float) -> void:
	_add(who, "heal", amount, Color(0.45, 0.95, 1.0), "+", false)   # cyan (was green: red/green pair)


static func _add(who: Actor, kind: String, amount: float, col: Color, prefix: String, crit: bool) -> void:
	if Game.world == null:
		return
	# Version 638 (12-critic review of 633: a big gold "368" printed over the middle blessing
	# card): no number from the fight shows while the blessing cards or the doors are up.
	if Game.hud != null and Game.hud.picking():
		return
	var key := "%d%s" % [who.get_instance_id(), kind]
	var got: Variant = _live.get(key)
	var n: DamageNumber = got if is_instance_valid(got) else null
	var foe := kind == "hit" and who.team != Actor.Team.HERO
	var merge := FOE_MERGE if foe else MERGE
	if is_instance_valid(n) and n._shown >= MERGE_SPAN:
		n._age = maxf(n._age, LIFE * 0.6)   # it fades out now, under the fresh one
		n = null
	if foe and not (is_instance_valid(n) and n._age < merge):
		n = _nearby(who.center())
	if is_instance_valid(n) and n._age < merge:
		n._total += amount
		n._age = 0.0
		n._size = minf(n._size + 0.03, maxf(n._size, 1.2))   # v386: a growing total only grows a little (1.8 before)
	else:
		_trim()
		n = null
		while n == null and not _spare.is_empty():
			var o: Variant = _spare.pop_back()
			if is_instance_valid(o):
				n = o
		if n == null:
			n = DamageNumber.new()
			# The cartoon font with a thick ink edge, like the rest of the game's big text.
			n.font = Hud.UI_FONT
			# (never seen itself: WorldMarks draws it. Its letters are small so their pictures
			# are too; 32 x 0.0185625 is the 66 x 0.009 its size on screen is worked out from)
			n.outline_size = 0
			n.font_size = 32
			n.pixel_size = 0.0185625
			n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			n.no_depth_test = true
			# v391 (critic of fix 3): drawn after every see-through thing (crystal shards, the
			# boss's glow), so nothing washes a number out.
			n.render_priority = 120
			n.outline_render_priority = 119
			n.fixed_size = false
			Game.world.add_child(n)
			preload("res://scripts/world_marks.gd").hide_3d(n)   # (v440: drawn flat by WorldMarks)
			n.tree_exiting.connect(n._gone)
		n.modulate = col
		n.outline_modulate = Hud.INK
		n._age = 0.0
		n._shown = 0.0
		n._size = 1.0
		n._rise = 0.0
		n.scale = Vector3.ONE
		n.visible = true
		n.set_process(true)
		n._follow = who
		n._foe = foe
		n._prefix = prefix
		n._total = amount
		n._base = who.center()
		n._boss = who is Enemy and (who as Enemy).is_boss
		n._off = HERO_OFFSET if who.team == Actor.Team.HERO else (BOSS_OFFSET if n._boss else OFFSET)
		n._up = 0.0
		n._crit = false
		n._hot = 0
		if n._boss:
			n._size = BOSS_SIZE
			# A boss on the right half of the screen gets its number on its left side.
			var cam := n.get_viewport().get_camera_3d()
			if cam != null and cam.unproject_position(who.center()).x > n.get_viewport().get_visible_rect().size.x * 0.55:
				n._off.x = -BOSS_OFFSET.x
		elif not foe and prefix == "-":
			n._size = 1.0   # v403: the hurt you take sits on the hero, one size (a "-15" was ~300 px wide)
		# (v403: the hero's own number is never lifted out of the way: it stays on the hero)
		n._lift = 0.0 if who.team == Actor.Team.HERO else _free_lift(n._base + n._off)
		n.position = n._base + n._off + Vector3(0, n._lift, 0)
		n._keep_below_hud()   # (v434: placed under the HUD from its first frame, not the next)
		n._key = key
		_live[key] = n
	if foe:
		# Round-2 review fix 5 ("show the power"): from Chain x2 a hit's number is a size up on
		# an ember edge, at a full chain bigger again on a red-hot edge, so the chain shows in
		# the hits themselves. The number stays white (gold is a critical hit).
		var t := ChainSpine.tier(Game.chain)
		if t > 0:
			n._hot = t
			n._size = maxf(n._size, CHAIN_SIZE[t - 1] * (BOSS_SIZE if n._boss else 1.0))
	if foe and who.max_health > 0.0:
		# 80-critic review fix 5 ("easy to read"): a number's size says how big the hit was.
		# A hit taking a big bite of a skeleton (a boss: a smaller share, it has far more
		# health) shows up to a size bigger; chip hits on a fresh skeleton sit a little smaller,
		# so the hits that matter stand out of the crowd.
		var share := n._total / who.max_health * (4.0 if n._boss else 1.0)
		var big := 1.0 + clampf((share - 0.4) * 0.6, 0.0, 0.35)
		if share < 0.12 and n._hot == 0 and not n._boss:
			n._size = 0.88
		n._size = maxf(n._size, big * (BOSS_SIZE if n._boss else 1.0))
	if crit:
		n.modulate = Color(1, 0.8, 0.12)
		n._crit = true
		n._size = maxf(n._size, 1.75 * (BOSS_SIZE if n._boss else 1.0))   # (v485: was 1.4, a crit hardly stood out)
	n.text = n._prefix + str(maxi(1, roundi(n._total)))


## Round-2 fix 5: a skeleton's hit number at Chain x2 and at a full chain: the hot line
## inside its ink edge (drawn by WorldMarks) and its size.
const CHAIN_EDGE := [ChainSpine.EMBER, Color(1.0, 0.36, 0.14)]
const CHAIN_SIZE := [1.15, 1.3]


## A skeleton-damage number still adding up near `at` (the closest), or null.
static func _nearby(at: Vector3) -> DamageNumber:
	var best: DamageNumber = null
	var best_d := CLUSTER * (1.0 + 0.7 * Calm.busy)   # (build 982)
	for o in _live.values():
		if is_instance_valid(o) and o._foe and o._age < FOE_MERGE and o._shown < CLUSTER_TIME:
			var d: float = o._base.distance_to(at)
			if d < best_d:
				best_d = d
				best = o
	return best


## Takes every number off the screen at once (the blessing cards and doors cover the room,
## and a number frozen under them showed through).
static func clear_all() -> void:
	for o in _live.values():
		if is_instance_valid(o):
			(o as DamageNumber)._done()
	_live.clear()


## Makes room for one more number: when MAX_LIVE are still bright, the oldest fade out now.
static func _trim() -> void:
	var bright: Array = []
	for o in _live.values():
		if is_instance_valid(o) and o._age < LIFE * 0.6:
			bright.append(o)
	var most := roundi(lerpf(MAX_LIVE, 4.0, Calm.busy))   # (build 982: fewer in a packed fight)
	if bright.size() < most:
		return
	bright.sort_custom(func(a, b): return a._age > b._age)
	for i in bright.size() - most + 1:
		bright[i]._age = LIFE * 0.6


## How far to raise a new number so it doesn't sit on top of one already showing
## (skeletons crowded together).
static func _free_lift(at: Vector3) -> float:
	var lift := 0.0
	for i in 4:
		var clear := true
		for o in _live.values():
			if is_instance_valid(o) and o.position.distance_to(at + Vector3(0, lift, 0)) < 0.55:
				clear = false
				break
		if clear:
			break
		lift += 0.55
	return lift


func _process(delta: float) -> void:
	_age += delta
	_shown += delta
	var k := _age / LIFE
	if k >= 1.0:
		_done()
		return
	if is_instance_valid(_follow):
		_base = _follow.center()
	_rise = minf(_rise + delta * 1.4, 0.45 if (not _foe and _prefix == "-") else (0.35 if _foe else 0.9))   # (v513: a skeleton's number stays pinned on its head)
	# v391 (review v388 fix 3): a skeleton's number right by the hero floats up out of the
	# crowd, clear of the hero, instead of fading where it stands.
	if _foe and is_instance_valid(_follow):
		_up = move_toward(_up, NEAR_UP * HealthBar.near_hero(_follow.global_position), delta * 4.0)
	var shake := Vector3.ZERO
	if not _foe and _prefix == "-" and _shown < 0.3:
		shake.x = sin(_shown * 70.0) * 0.09 * (1.0 - _shown / 0.3)   # the hero's own hurt jolts
	position = _base + _off + shake + Vector3(0, _rise + _lift + _up, 0)
	_keep_below_hud()
	# Pops in big, dips a little under its size and settles: a punchy bounce.
	var pop := 1.0
	if k < 0.1:
		pop = lerpf(2.1 if _boss else (1.25 if (not _foe and _prefix == "-") else 1.7), 0.9, k / 0.1)   # a boss hit lands with a bigger pop (v403: the hero's own hurt a small one)
	elif k < 0.2:
		pop = lerpf(0.9, 1.0, (k - 0.1) / 0.1)
	# v485 (review of 479, fix 6, "solid numbers"): a number stays fully solid, then shrinks
	# away in its last fifth and fades only at the very end (it faded from 60% of its life, so
	# most stills caught a see-through grey number on the metal floors).
	var hold := 0.8
	var out := clampf((k - hold) / (1.0 - hold), 0.0, 1.0)
	scale = Vector3.ONE * _size * pop * lerpf(1.0, 0.55, out * out) * (1.0 - 0.22 * Calm.busy if _foe and not _boss else 1.0)   # (build 982)
	_cap_size(pop)
	modulate.a = 1.0 - clampf((k - 0.9) / 0.1, 0.0, 1.0)
	# (Version 386 made a number by the hero see-through, v389 only a quarter; v391 floats
	# it up instead, above.)
	outline_modulate.a = modulate.a


## Version 421 (re-review of v420): a number is never taller than MAX_SCREEN of the screen
## (a little more while it pops). Numbers live in the world, so when the camera came in close
## on a big boss a crit grew to a quarter of the screen's width, right over the boss's face.
const MAX_SCREEN := 0.066   # (round-4 fix 5: 0.055 held the bigger numbers back on close cameras)

func _cap_size(pop: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.unproject_position(global_position)
	var per_m := absf(cam.unproject_position(global_position + cam.global_transform.basis.y).y - at.y)
	if per_m <= 0.01:
		return
	var tall := float(font_size) * pixel_size * scale.y * per_m   # its height on screen now
	var most := get_viewport().get_visible_rect().size.y * MAX_SCREEN * clampf(pop, 1.0, 1.2) * (1.35 if _crit else 1.0)
	if tall > most:
		scale *= most / tall


func _keep_below_hud() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.hud == null or not Game.hud.visible:
		return
	var at := cam.unproject_position(global_position)
	# v434 (re-review of v428, fix 6): the whole number stays under the top HUD (the boss bar
	# too), measured by its real height on screen; a hurt number on a hero near the top used
	# to sit behind the score box.
	var per_m := absf(cam.unproject_position(global_position + cam.global_transform.basis.y).y - at.y)
	var half := float(font_size) * pixel_size * scale.y * per_m * 0.5
	var band := maxf(Game.hud.top_band(), Game.hud.fight_top()) + half + 4.0
	# How many pixels down the screen one step towards the camera's bottom edge moves it.
	var per := cam.unproject_position(global_position + Vector3(0, 0, 1)).y - at.y
	if at.y < band and per > 1.0:
		global_position.z += (band - at.y) / per
	# v434 (fix 6): nor over DASH and the special at the bottom (a BLOCKED sat on DASH).
	var br: Rect2 = Game.hud.button_rect()
	var wide := float(text.length()) * 0.3 * absf(cam.unproject_position(global_position + Vector3(1, 0, 0)).x - at.x) * scale.x
	if br.size != Vector2.ZERO and per > 1.0 and at.x + wide > br.position.x and at.y + half > br.position.y:
		global_position.z -= (at.y + half - br.position.y + 4.0) / per
	# v391 (critic of fix 3): never past the sides of the screen either (a boss by the wall
	# had its number cut in half). Half the number's width plus a margin stays inside.
	var w := get_viewport().get_visible_rect().size.x
	var px := cam.unproject_position(global_position + Vector3(1, 0, 0)).x - at.x
	if px <= 1.0:
		return
	var half_w := float(text.length()) * 0.3 * px * scale.x + w * 0.06
	if at.x < half_w:
		global_position.x += (half_w - at.x) / px
	elif at.x > w - half_w:
		global_position.x -= (at.x - (w - half_w)) / px


## Freed with the world (or anything else): forget it.
func _gone() -> void:
	if _key != "" and _live.get(_key) == self:
		_live.erase(_key)
	_spare.erase(self)


## Off the screen: waits hidden for the next hit (or is freed when enough are waiting).
func _done() -> void:
	if _live.get(_key) == self:
		_live.erase(_key)
	_key = ""
	_follow = null
	if not visible:
		return
	visible = false
	set_process(false)
	if _spare.size() < SPARE_CAP:
		_spare.append(self)
	else:
		queue_free()
