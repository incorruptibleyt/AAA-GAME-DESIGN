class_name BossArmor
extends Node3D
## The armor a boss pulls on at half health (Dec 23 2026, Jesse: "What would make the game
## addictive, feels it's really misses that"). His run reports of December: the bosses of floors
## 1 to 3 fell in 6 to 9 seconds and he walked out with four fifths of his health, so no fight was
## ever close. A flat health bump would have hurt the weak hero and still bored the strong one, so
## the boss answers what it has just felt: the time its first half lasted says how hard this hero
## hits, and the armor is as thick as that hero needs for the fight to last as long as the floor's
## AIM. A hero who already fights that long meets no armor at all.
##
## Six plates (sculpted: tools/blender/code_sculpt/lantern/plate.py) rise out of the floor and
## stand round the boss; each sixth of the armor lost, the plate facing the hero breaks off. When
## the last one goes the boss reels for a moment and coins fly out of it.

const DIR := "res://art/original/armor/%s"
const PLATES := 6
const AIM: Array[float] = [18.0, 21.0, 24.0, 27.0, 30.0]   # seconds a boss should last, by floor
const FORM_AIM := 0.85    # a hero in their Final Form (final_forms.gd) should feel it here too
const NEW_AIM := 0.7      # a new player's floor-1 boss, while the floor-1 help is on
const NEXT_AIM := 0.85    # and the floor-2 boss right after the tutorial (it fell in 14 s: too easy, 29 of 30)
# Dec 25 2026: the second half is mostly quicker than the first, by nothing or by 1.8 times (80 robot
# fights: the chain, burns and specials build up in some and not in others), so this first guess is
# only that: _refit sizes the plates that are left each time one breaks.
const PACE := 1.0
const MOST := 4.0         # at most this many whole health bars, as it goes on
# Dec 26 2026: a Warden with Wrecking Moon felled the floor-1 boss in 8 s and a Rogue with Bone Ballista
# the floor-2 boss in 11 s (their own reports): a Final Form breaks plates by the pair, some of them in the
# first second, when no refit was made, and 1.75 was too thin for the rest.
const REFIT := [0.5, 3.0]   # how much thinner or thicker than planned the later plates may get
const REFIT_SOON := 0.8     # seconds: plates gone quicker than this count as this long
const LEAST := 0.15       # thinner than this isn't worth putting on
const REEL := 1.7         # seconds a boss reels when the last plate breaks
const COINS := 0.5        # of the boss's own coins, for breaking it

var boss: Enemy
var col := Color.WHITE
var left := 0.0
var full := 1.0
var _planned := 1.0       # what a plate was to take when it went on
var _aim := 18.0          # seconds this fight should last
var _from := 0.0          # seconds into the fight when it went on
var _taken := 0.0         # what it has taken since
var _plates: Array[MeshInstance3D] = []
var _rise: Array[Tween] = []   # what brings them up round the boss
var _mat: StandardMaterial3D
var _ring := 1.4          # how far from the boss's middle they stand
var _k := 1.0             # their size
var _on := false          # snapped shut (they gather for half a second first)
var _flash := 0.0
var _t := 0.0

static var _mesh: ArrayMesh


## How thick the armor of `e` would be, when its first half took `secs` of fighting. 0 = none.
static func size_for(e: Enemy, secs: float) -> float:
	if not e.takes_armor() or Game.first_run or Game.race or Game.rush or Game.duel or Game.weekly or Game.dive or Game.bench or Game.event == "hunt":
		return 0.0   # (a rematch, Boss Rush, the Weekly and the Hunts are timed or tuned on their own)
	var rate := (e.max_health - e.health) / maxf(secs, 1.5)
	if rate <= 0.0:
		return 0.0
	var hp := minf(rate * PACE * (aim() - secs) - e.health, e.max_health * MOST)
	hp /= maxf(1.0, Game.bosses_up())   # (two bosses at once share it)
	return hp if hp >= e.max_health * LEAST else 0.0


## How long this boss should last, against this hero.
static func aim() -> float:
	var secs := AIM[clampi(Game.strength_floor(), 1, AIM.size()) - 1]
	if Game.newcomer_mult() < 1.0:
		secs *= NEW_AIM if Game.floor_num == 1 else NEXT_AIM
	if Game.hero.form != null:
		secs *= FORM_AIM
	return secs


static func put_on(e: Enemy, hp: float, color: Color) -> BossArmor:
	var a := BossArmor.new()
	a.boss = e
	a.col = color
	a.left = hp
	a.full = hp
	a._planned = hp / PLATES
	a._aim = aim()
	a._from = e._fight_t
	e.add_child(a)
	print("[armor] %s: half gone in %.1f s, armor %.0f%% of its health" % [e.display_name(), e._fight_t, 100.0 * hp / e.max_health])
	Game.note_armor("%d%%" % roundi(100.0 * hp / e.max_health))
	return a


static func mesh() -> ArrayMesh:
	if _mesh == null:
		var root: Node = (load(DIR % "plate.glb") as PackedScene).instantiate()
		_mesh = (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		root.free()
	return _mesh


## The plates' iron and bone, the cracks and the skull's eyes shining in the boss's colour.
static func skin(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR % "plate_diffuse.webp")
	m.normal_enabled = true
	m.normal_texture = load(DIR % "plate_normal.webp")
	m.albedo_color = Color(1.35, 1.35, 1.35).lerp(color * 1.5, 0.10)   # (brighter than the boss behind them)
	m.roughness = 0.6
	m.metallic_specular = 0.5
	m.emission_enabled = true
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = color.lerp(Color.WHITE, 0.12)
	m.emission_texture = load(DIR % "plate_glow.webp")
	m.emission_energy_multiplier = GLOW
	return m

const GLOW := 2.4
const LEAN := -0.5   # leaning in at the top, so the camera high above sees their faces


## One plate drawn very small where the boss is about to come up, so the graphics program it needs
## is made during the entrance and not at half health.
static func warm(at: Vector3) -> void:
	if Room.current == null:
		return
	var mi := _plate(skin(Color.WHITE))
	Room.current.add_child(mi)
	mi.global_position = at + Vector3.UP * 0.1
	mi.scale = Vector3.ONE * 0.02
	mi.create_tween().tween_callback(mi.queue_free).set_delay(0.5)


static func _plate(m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("fx", true)         # (not part of the body when its height is measured)
	mi.set_meta("no_reach", true)   # (nor when its reach is)
	return mi


func _ready() -> void:
	var top := clampf(boss.head_top(), 1.6, 4.6)
	_k = clampf(top * 0.46, 1.0, 1.9)
	_ring = clampf(boss.body_r() + 0.5, 1.15, 2.7)
	position.y = top * 0.52
	_mat = skin(col)
	for i in PLATES:
		var piv := Node3D.new()
		add_child(piv)
		piv.rotation.y = TAU * i / PLATES
		var mi := _plate(_mat)
		piv.add_child(mi)
		mi.scale = Vector3.ONE * _k
		mi.rotation = Vector3(-0.9, 0.0, 0.5 if i % 2 == 0 else -0.5)
		mi.position = Vector3(0.0, -position.y - 0.9, _ring + 1.3)
		_plates.append(mi)
		var tw := mi.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(mi, "position:y", 0.25, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi, "rotation", Vector3(LEAN, 0.0, 0.0), 0.34)
		tw.tween_interval(0.62 - 0.05 * i)
		tw.tween_property(mi, "position", Vector3(0.0, 0.0, _ring), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_rise.append(tw)
	Fx.dust_ring(boss.global_position, Color(0.8, 0.74, 0.66, 0.8), _ring + 1.2)
	Sfx.play("crack", 0.7, 0.7)
	await get_tree().create_timer(1.06, false).timeout
	if not is_instance_valid(boss) or boss.dead or left <= 0.0:
		return
	_on = true
	_flash = 1.0
	Sfx.play("slam", 0.8, 1.35)
	Game.shake(0.35)
	Fx.shockwave(boss.global_position, col, _ring + 1.4, 0.4)
	Fx.hit_sparks(boss.center(), col.lerp(Color.WHITE, 0.4))


func _process(delta: float) -> void:
	_t += delta
	rotation.y += delta * (2.6 if not _on else 0.75)
	if _on:
		for i in _plates.size():
			_plates[i].position.y = 0.06 * sin(_t * 2.2 + i * 1.7)
	_flash = move_toward(_flash, 0.0, delta * 5.0)
	_mat.emission_energy_multiplier = GLOW + 2.6 * _flash


## A blow of `amount` lands on it, going along `dir`.
func hit(amount: float, dir: Vector3) -> void:
	if left <= 0.0:
		return
	boss.armor_taken += minf(left, amount)
	_taken += minf(left, amount)
	left = maxf(0.0, left - amount)
	_flash = 1.0
	var were := _plates.size()
	while _plates.size() > ceili(left / full * PLATES):
		_shatter(dir)
	if left <= 0.0:
		_broken(dir)
	elif _plates.size() < were:
		_refit()


## A plate has broken: the ones that are left are made for the pace the hero has shown against the
## armor itself, so the fight ends near its AIM however much quicker (or slower) that is than the
## first half was. The bar over the boss's health doesn't jump: it counts plates.
func _refit() -> void:
	if Game.bosses_up() > 1:
		return
	var secs := maxf(boss._fight_t - _from, REFIT_SOON)
	var rate := _taken / secs
	var part := left / full
	# (what is left of its health goes quicker than the armor did: it reels when the last plate breaks)
	var each := (rate * (_aim - boss._fight_t) - 0.7 * boss.health) / (part * PLATES)
	each = clampf(each, _planned * REFIT[0], _planned * REFIT[1])
	full = each * PLATES
	left = part * full


## The plate that faced the blow breaks off and goes tumbling along it.
func _shatter(dir: Vector3) -> void:
	var out := -dir
	out.y = 0.0
	var best: MeshInstance3D = _plates[0]
	var most := -INF
	for p in _plates:
		var d := p.global_position - boss.global_position
		d.y = 0.0
		if d.dot(out) > most:
			most = d.dot(out)
			best = p
	_plates.erase(best)
	if not _on:   # (knocked off before it had closed: its rising would have pulled it to the room's middle)
		for r in _rise:
			if r.is_valid():
				r.custom_step(2.0)
	var at := best.global_position
	Fx.bone_chunks(at, 5, Color(0.93, 0.87, 0.74))
	Fx.hit_burst(at, 1.5, col.lerp(Color.WHITE, 0.35))
	Fx.magic(at, col, 12)
	Sfx.play("crack", 0.75, 0.9 + 0.05 * (PLATES - _plates.size()))
	Game.shake(0.16)
	Game.hit_stop(0.05)
	var world: Node = Room.current if Room.current else Game.world
	if world == null:
		best.queue_free()
		return
	best.reparent(world)
	var side := (at - boss.global_position)
	side.y = 0.0
	side = side.normalized() if side.length() > 0.05 else Vector3.BACK
	side = side.rotated(Vector3.UP, 0.7 if _plates.size() % 2 == 0 else -0.7)
	var tw := best.create_tween()
	tw.tween_property(best, "global_position", at + side * 2.0 + Vector3.UP * 0.7, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(best, "rotation", best.rotation + Vector3(-3.4, 1.2, 1.6), 0.6)
	tw.tween_property(best, "global_position:y", 0.1, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(best, "scale", Vector3.ONE * 0.05, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(best.queue_free)


func _broken(dir: Vector3) -> void:
	print("[armor] broken after %.1f s of the fight, it took %.0f%% of its health, hero at %d of %d" % [boss._fight_t, 100.0 * _taken / boss.max_health, roundi(Game.hero.health), roundi(Game.hero.max_health)])
	boss.reel(REEL, dir)
	DamageNumber.word(boss, "ARMOR BROKEN!", Color(1.0, 0.86, 0.4), 1.25)
	Fx.impact(boss.center(), Color(1.0, 0.95, 0.8), 3.0, 0.06)
	Fx.shockwave(boss.global_position, col, _ring + 2.6, 0.5)
	Sfx.play("slam", 0.8, 0.8)
	Sfx.play("upgrade", 0.45, 1.2)
	Game.shake(0.5)
	Game.hit_stop(0.16)
	Game.buzz(60)
	Pickup.drop_coins(boss.global_position, U.round_random(boss.coin_value() * COINS * Enemy.COIN_RATE * (1.0 + Game.hero.coin_bonus) * Game.coin_mult()))
	Game.hud.armor_gone()
	queue_free()
