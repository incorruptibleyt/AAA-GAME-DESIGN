class_name Hero
extends Actor
## The player's hero. Drag your thumb to move; stand still and the hero automatically
## fires at the nearest skeleton.

# Starting numbers. Blessings (upgrades.gd) change these during a run.
var move_speed := 5.2
var damage := 12.0
var shots_per_second := 1.8
var bolt_speed := 17.0
var front_bolts := 1
var diagonal_bolts := 0
var rear_bolts := 0
var pierce := 0
var crit_chance := 0.05
var burn_dps := 0.0
## Healing per kill (the Barbarian), up to 4% of max health per point in each
## room: 8% for the Barbarian (uncapped, it healed back most of the damage taken on
## floors 1-4). (Version 239: the Bloodlust blessing that raised it became Thunder Catch.)
var heal_on_kill := 0.0
var kill_heal_left := 0.0
## From Bone Harvest: only heals while the Bone Chain is x2 or higher, and only up to 4% of
## max health per pick in each room (three picks used to heal back about 80% of all damage).
var harvest_heal := 0.0
var harvest_left := 0.0
## Soul Siphon's healing left in this room: 12% of max health per pick.
var siphon_left := 0.0
## Set by the chosen hero (heroes.gd).
var hero_id := "rogue"
## Version 314: the Legend Vault finisher this hero wears ("" for none): LegendFinish plays it
## when a skeleton falls (Game.on_enemy_died).
var finisher := ""
var bolt_size := 0.22
var bolt_color := Color(0.55, 0.85, 1.0)
## The colour of the solid shape under each of this hero's shots: their ring's colour
## (version 402, see Projectile.fire and ShotLook.hero).
var shot_tint := Color(0.3, 0.6, 1.0)
## Version 525 (review of 519, fix 2): the hero's own colour (their ring, or the glow worn),
## for the specials' screen edge and the Whirlwind, which drew in the Barbarian's pale ice
## shot colour and read as a white smear.
var hero_col := Color(0.35, 1.0, 0.5)
var _finish_col = null   # a weapon finish's sparks when it fires (version 174)
var chain_end: Array = []   # (766 review fix 4) the Warden's chain end [kind, finish, glow] (WardenArms)
var _finish_ms := 0
var bolt_push := 4.0
var splash := 0.0
var armor := 0.0
var _dash_ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _ring_aura := false   # (Dec 14 fix 3: the ring at the feet is in the aura's colour, HeroStyle.feet_ring)
## From the Armory: survive one killing blow per run.
var second_wind := false
## Crypt Race (race.gd): seconds left lying down after a fall. A racer is never out.
var down_left := 0.0
## Blessings that aren't plain numbers.
var frost := false
var frost_time := 1.5
## Blessings taken this run, by id, for the ones that change rules rather than numbers.
var perks := {}
var _volleys := 0
## The special move fills from kills (elites and perfect dodges count more).
var special_charge := 0.0
var _spin_left := 0.0
var _spin_tick := 0.0
var magnet := 1.0
var coin_bonus := 0.0
## Frozen slow by a Frost Wraith's beam: seconds left.
var chill_left := 0.0
## Held in place by roots (Glowcap Grotto): seconds left. A dash tears free.
var snare_left := 0.0
## After the roots let go (or a dash tears free), a moment when roots can't take hold again,
## so two crawls in a row can't keep the hero pinned under the next attack.
var snare_guard := 0.0
## Version 271: inside a Hush Keeper's circle of letters (the Whispering Library) the weapon
## is silent: seconds left, topped up while the hero stays inside. Step out to fight again.
var hush_left := 0.0
var _hush_said := 0.0
## Version 274: wading through the Sand Pharaoh's sand (SandMound): seconds left, topped up
## while the hero stands in it. Slower until out.
var mired_left := 0.0
var _mired_said := 0.0
## Version 290: sliding on the Frozen Ossuary's black ice (IcePatch): the speed carried.
var _ice_vel := Vector3.ZERO
## Version 243, Frostfall's Blizzard (blizzard.gd): how cold the hero is (0..1; slower as it
## rises), and the block of ice they are frozen in (held like roots; a dash breaks it).
var cold := 0.0
var _ice: MeshInstance3D
## Hero blessings (upgrades.gd) tune these.
var dash_cooldown_time := DASH_COOLDOWN
var crit_mult := 2.0
var volley_rings := 3
var slam_reach := 5.0
var whirl_time := 2.5
var meteor_count := 5
## Bone Ward: hits blocked per room, and how many are left in this room.
var ward_max := 0
var ward := 0
var _ward_bubble: MeshInstance3D

## Dash: flick your thumb (or press Space) to zip a short way, untouchable while dashing.
const DASH_SPEED := 21.0
const DASH_TIME := 0.17
const DASH_COOLDOWN := 1.1
## Seconds after getting free of roots before they can take hold again.
const SNARE_GUARD := 1.5
## Twin Shots' extra damage, shared by the forward shots (v675: the card's own number).
static func twin_gain() -> float:
	return 1.0 + Upgrades.pct("multishot", 1)
var _dash_left := 0.0
## Version 292: thrown through the air by a Glowcap Grotto bounce cap (BounceCap): no
## steering, no shooting, out of reach until it lands.
## The most of the hero's full health one hit can take (deep review fix 2).
const HIT_CAP := 0.45
var fling_left := 0.0
var _fling_dur := 0.0
var _fling_vel := Vector3.ZERO
var _dash_cooldown := 0.0
## A dash asked for just before the dash recharged (DASH_BUFFER seconds early) goes off as
## soon as it's ready, instead of being lost (version 140).
const DASH_BUFFER := 0.12
var _dash_wanted := Vector3.ZERO
var _dash_wanted_t := 0.0
var _last_dash_ms := -100000
var _aura: MeshInstance3D
var _dash_dir := Vector3.ZERO
var _trail_t := 0.0
var _master := false
## A Master aura worn (hero_style.gd): its colours colour the dash trail and the dash ring.
var _master_aura := {}
var _ring_was_ready := true

var _shot_timer := 0.4
var _target: Actor
var _retarget := 0.0
var _invulnerable := 0.0
var _moving := false
## Fix 4 of the Jan 1 2027 review ("no footsteps"): metres walked since the last step.
var _step_left := 0.0
## Metres between footsteps at walking speed (about three steps a second at 5.2 m/s).
const STRIDE := 1.7

## Version 233 (whole-game review, fix 2: the heroes fought the same way). The Knight fights
## up close. A skeleton within sword reach (melee_reach) is cut by a SWING: one wide arc in
## front that hits every skeleton in it at once and knocks enemy shots out of the air.
## Farther off he still throws his sword wave. Standing still he holds his shield up
## (guard): shots that come at him from the front clang off it.
var melee_reach := 0.0
var guard := false
var _guard_mark: MeshInstance3D
var _guard_mat: StandardMaterial3D
var _guard_flash := 0.0
var blocked := 0   # shots the shield has stopped this run
const SWING_MULT := 1.5   # a swing hits harder than a wave, and hits everything in the arc
const SWING_ARC := 65.0   # degrees either side of straight ahead (+15 for each Side Shots)
const GUARD_COS := 0.5    # the shield stops shots from within 60 degrees of straight ahead
static var _arc_meshes := {}

## Version 234 (fix 2, the Barbarian). His axes are boomerangs: each flies out a little past
## its target (boomerang = the least it flies, in metres), or until it runs out of cuts or
## hits a wall, then turns and flies back to his hand, cutting skeletons on the way back
## too. Piercing Shot means one more cut each way.
var boomerang := 0.0
var caught := 0   # axes caught this run
var _throw_reach := 0.0

## Version 235 (fix 2, the Mage). Moving (or dashing) in a fight builds arcane charge, full
## after CHARGE_TIME seconds; the first orb after stopping carries it: a big, slower orb that
## hits up to 2.2x as hard with a blast up to 1.7x as wide. Standing still doesn't charge.
## So the Mage plays a dance: dodge, stop, BOOM.
var charges := false
var arcane := 0.0
var charged_shots := 0   # big orbs thrown this run
var _charge_orb: MeshInstance3D
var _charge_full := false
const CHARGE_TIME := 1.2
const CHARGE_MIN := 0.25   # less than this and the next orb is a plain one

## Version 236 (fix 2, the Rogue). The only hero who fights on the run: while moving, the
## Rogue throws knives at the nearest skeleton (run_fire times the crossbow's rate, each
## KNIFE_SHARE of a bolt, Twin Shots and the other hit blessings count); standing still,
## the crossbow fires as before.
var run_fire := 0.0
var knives := 0   # thrown this run
var _knife_timer := 0.35
const KNIFE_SHARE := 0.6

## Version 729 (Jesse, Dec 8 2026: a fifth hero for Crypt Pass holders, who "plays
## differently, not stronger"): the Chain Warden. A skeleton within her chain's reach
## (chain_reach) is LASHED: the chain shoots out in a straight line, hits every skeleton
## along it and yanks them toward her (PULL metres; bosses only take the hit). Farther off
## she throws a hook (a weaker shot). So she drags packs into a line in front of her,
## where the next lash hits them all: the opposite of the Rogue's dance away.
var chain_reach := 0.0
var lashes := 0   # this run
const LASH_WIDTH := 1.0   # the line the chain sweeps is this wide (plus each body)
const LASH_MULT := 1.15   # a lash hits a little harder than a hook, and hits the whole line
const PULL := 1.8         # metres a lash drags a skeleton toward her (never into her)
const BOSS_LASH := 1.3   # (Dec 19 2026, 80-critic review bug 4: was 2.4, 2.35x a free Rogue on every boss; 1.3 = about 27.5 a second, level with the others)
const HOOK_SHARE := 0.75   # a hook thrown past the chain, of a lash's damage
const GRIP_TIME := 0.6    # Iron Grip: a pulled skeleton stands dazed this long
const FLAIL_EVERY := 3    # Flail: every third lash swings the chain all the way round her
## Her special, Chain Slam: chains hook every skeleton within SLAM_GRAB, drag them into one
## heap in front of her in SLAM_DRAG seconds, and she brings the chain down on the heap.
const SLAM_GRAB := 7.5
const SLAM_MAX := 12
const SLAM_DRAG := 0.3
const SLAM_HIT_R := 2.8
const CAGE_TIME := 2.0    # Iron Cage: the heap stays chained in place this long

## Version 239 (whole-game review fix 8): each hero's own blessings change how that hero
## attacks. They are looked up in `perks` (so a saved run brings them back by itself).
##   Knight:    Riposte (blocked shots fly back as sword waves), Cutting Wind (a swing
##              also throws a wide wave through the skeletons behind).
##   Barbarian: Thunder Catch (catching an axe slams the ground), Buzzsaw (axes hang
##              and grind at the far end: Projectile.hang).
##   Mage:      Burning Ground (charged orbs leave fire: Projectile._explode), Frost
##              Orbit (ice orbs circle the Mage while moving).
##   Rogue:     Shadow Step (a dash leaves a knife-throwing shadow: shadow_step.gd),
##              Ricochet (shots bounce on: Projectile.bounce).
const WIND_SHARE := 0.8      # Cutting Wind's wave, of a sword wave's damage
const WIND_LIFE := 0.5       # seconds it flies (about 7.5 m)
const RIPOSTE_COL := Color(1.0, 0.97, 0.82)
const THUNDER_R := 2.6       # Thunder Catch reaches this far round him
const THUNDER_SHARE := 0.6
var _thunder_cd := 0.0
const BUZZ_HANG := 0.6       # Buzzsaw: seconds an axe hangs at the far end
const ORBIT_N := 3
const ORBIT_R := 1.7
const ORBIT_SPIN := 4.2      # radians a second
const ORBIT_SHARE := 0.45
const ORBIT_COL := Color(0.62, 0.92, 1.0)
var _orbit: Node3D
var _orbit_a := 0.0
var _orbit_on := 0.0
var _orbit_next := {}        # skeleton's instance id -> when an ice orb may hit it again (ms)

## Version 307 (player panel fix 2): shared blessings that change how a run plays.
## Static Shots: a hit throws a spark of lightning on to the nearest other skeleton within
## SPARK_R (a second pick: on again to a third), for SPARK_SHARE of the hero's damage. At most
## one spark every SPARK_GAP seconds, so a fan of shots doesn't light up the room every frame.
const SPARK_R := 4.5
const SPARK_SHARE := 0.4
const SPARK_GAP_MS := 200
const SPARK_COL := Color(0.72, 0.9, 1.0)
var _spark_ms := -100000
## Spinning Bones: bone blades circle the hero in every fight (two, three with a second pick).
const BONES_R := 1.3
const BONES_SPIN := 5.2      # radians a second (the other way round from Frost Orbit)
const BONES_SHARE := 0.5
const BONES_EVERY_MS := 400
const BONE_COL := Color(0.97, 0.94, 0.84)
var _bones: Node3D
var _bones_n := 0
var _bones_a := 0.0
var _bones_next := {}
## Blazing Dash: patches of fire along the dash. Phantom Dash: each skeleton the dash
## passes through is cut once (PHANTOM_MULT of the hero's damage).
const BLAZE_STEP := 1.1
const PHANTOM_MULT := 2.0
var _dash_from := Vector3.ZERO
var _phantom_cut: Array[Actor] = []
## Cold Snap: the special freezes every skeleton within COLD_SNAP_R solid for COLD_SNAP_TIME.
const COLD_SNAP_R := 4.5
const COLD_SNAP_TIME := 2.0
# Version 308 (player panel fix 2, part 2): the epics change the special, and three new pairs.
const QUIVER_TURN := 0.42   # Shadow Quiver: the volley's knives turn for home after this long
const AFTERSHOCK_DELAY := 0.9
const AFTERSHOCK_REACH := 1.35
const AFTERSHOCK_COL := Color(1.0, 0.8, 0.45, 0.6)
const WHIRL_LONGER := 1.4
const WHIRL_PULL_R := 7.0
const WHIRL_PULL := 6.5
const CRATER_R := 1.5
const CRATER_TIME := 4.0
const FROST_GHOST_TIME := 1.2
const STORM_R := 6.0
const STORM_GAP_MS := 150
var _storm_ms := 0
var _shadow: ShadowStep
## Build 960: the Final Form this hero has grown into (form_attack.gd), made from the perks, so
## a saved run brings it back too.
var form: FormAttack
var _form_perks := 0
## Build 962: the relic carried this run ("" for none; relics.gd), and it at work
## (relic_fight.gd). The id is in the saved run, so CONTINUE brings it back.
var relic := ""
var relic_fight: RelicFight


static func spawn(parent: Node, pos: Vector3, id := "rogue") -> Hero:
	U.hero_at_param()   # (hero_at and busy, before any shader that reads them is made)
	var cfg := Game._load_save()
	var def := HeroStyle.styled(cfg, Heroes.get_hero(id))   # the looks picked on the Style screen
	var h := Hero.new()
	h.name = "Hero"
	h.team = Team.HERO
	h.radius = 0.45
	h.center_height = 1.0
	h.hero_id = def.id
	h.finisher = str(def.get("style", {}).get("legend", {}).get("finisher", ""))
	h.init_health(def.health)
	h.move_speed = def.move_speed
	h.damage = def.damage
	h.shots_per_second = def.rate
	h.bolt_speed = def.bolt_speed
	h.bolt_size = def.bolt_size
	h.bolt_color = def.bolt_color
	h.hero_col = def.ring
	h.shot_tint = def.get("shot", def.ring)   # (v698, review of 686 fix 3: the Barbarian's axes are his own deep green; the pale blue read as "mint splats")
	h._finish_col = LookFx.FINISH_SPARK.get(str(def.get("style", {}).get("finish", "")))
	h.bolt_push = def.get("push", 4.0)
	h.pierce = def.get("pierce", 0)
	h.armor = def.get("armor", 0.0)
	h.splash = def.get("splash", 0.0)
	h.heal_on_kill = def.get("heal_on_kill", 0.0)
	h.melee_reach = def.get("melee", 0.0)
	h.guard = def.get("guard", false)
	h.boomerang = def.get("boomerang", 0.0)
	h.charges = def.get("charge", false)
	h.run_fire = def.get("run_fire", 0.0)
	h.chain_reach = def.get("chain", 0.0)
	if h.chain_reach > 0.0:
		# (766 review fix 4: a lash ends in the end piece his look gives his chain, as in his fist)
		var st: Dictionary = def.get("style", {})
		h.chain_end = [str(st.get("chain", "ball")), str(st.get("finish", "")), st.get("enchant")]
	parent.add_child(h)
	h.global_position = pos
	# Version 401: hidden in a crowd, the hero is a solid figure in their own colour. (The
	# Knight is silver with a gold edge: all gold, a silver knight looked like a missing picture.)
	# (Version 421: the Knight's was pale silver, the colour of bone, so behind a skeleton he
	# looked like one more skeleton. Now a deep gold under the hard white edge every hero has.)
	h.xray_tint = def.get("sil", def.ring)
	h.make_visual(_run_look(def))
	HeadFit.put(h.visual, _run_look(def))   # (build 982: a big hat is smaller in a fight)
	h._build_key_light()
	h._add_chin(0.0)   # (off on the title, which has its own: _hero_lights_tick)
	# (Version 182: with an aura on, the glow's ring is fainter, so the two don't stack into
	# one sparkling blob round the feet.)
	var fr := HeroStyle.feet_ring(def)   # (Dec 14 fix 3: with no Glow worn, in the aura's colour)
	h._ring_aura = def.get("ring_aura", false)
	h._build_feet_marker(fr[0], fr[1], str(def.get("ring_fx", "flow")), int(def.get("ring_tier", 0)), 0.5 if def.has("aura") else 1.0)
	if HeroMastery.has_frame(cfg, def.id):
		h._build_gold_ring(HeroMastery.frame_color(HeroMastery.level(cfg, def.id)))   # Hero Mastery level 10 (+ tiers)
		h._master = true
	h._master_aura = def.get("aura", {})
	if not h._master_aura.is_empty():
		h._build_motif()   # a Master aura's own trail of light, instead of the gold sparkles
		if h._master_aura.get("sigil", false):
			h._rings.append(CryptSigil.make(h, 1.5, 0.45))   # the Crypt King's turning gold sigil (2.4 m before v142: it hid the hero's feet and nearby shots)
	elif def.get("glow_on", false) and HeroStyle.worn(cfg, def.id, "glow") != HeroStyle.PASS_KEY:
		h._build_glow_trail(def)   # (Dec 16 fix 5: a worn Glow's own light round the hero)
	elif h._master or HeroStyle.worn(cfg, def.id, "glow") == HeroStyle.PASS_KEY:
		h._build_sparkles()   # Masters (and the Crypt King's glow) leave a trail of gold sparkles
	h._build_dash_ring()
	h._build_find_ring()
	h._build_you_disc()
	if h.guard:
		h._build_guard_mark()
	if h.charges:
		h._build_charge_orb()
	# Curse mastery rewards (curses.gd): a red lantern, a grave aura, golden bolts.
	var mastery := Curses.mastery(cfg, def.id)
	if mastery >= 10 and HeroStyle.worn(cfg, def.id, "glow") == "":
		h.bolt_color = Color(1.0, 0.8, 0.3)   # a glow picked on the Style screen wins
		h.shot_tint = h.bolt_color
	if mastery >= 6:
		h._build_aura()
	# A soft light that travels with the hero so they never get lost in the dark.
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.45, 0.42) if mastery >= 2 else Color(0.75, 0.85, 1.0)
	lantern.light_energy = LANTERN_ENERGY
	lantern.omni_range = LANTERN_RANGE
	lantern.position = Vector3(0, 3.6, 0.6)   # high and slightly behind, so the hood isn't blown out
	h.add_child(lantern)
	h.lantern = lantern
	return h


## v642: the hero's head in a run: how much bigger, and how far the chin lifts to the camera.
const HEAD_BIG := 1.12
const RUN_CHIN := deg_to_rad(24.0)
var _chin: Node
var _lean: Node   # (v715, lean_camera.gd: the body tipped to face the run camera)


## The look `def` as worn in a run.
## Version 642 (12-critic review of 633, fix 1: "from the run camera every hero is the top of
## a hat or helmet with no face"; "the head scaled up and tilted toward the camera so a
## face reads from above"): in a run the hero's head is a little bigger, and the hero lifts
## their chin to the camera (face_camera.gd, chin only, as the title does), so the high
## camera sees the face under the hat or helmet.
static func _run_look(def: Dictionary) -> Dictionary:
	var hl := Heroes.look(def)
	var hs: Dictionary = (hl.get("shape", {}) as Dictionary).duplicate(true)
	var hsc: Dictionary = hs.get("scale", {})
	hsc["head"] = HEAD_BIG
	hs["scale"] = hsc
	hl["shape"] = hs
	return hl


func _add_chin(weight: float) -> void:
	# (v715: first the body tipped to face the high camera, then the chin lift on top of it)
	_lean = load("res://scripts/lean_camera.gd").add_to(visual)
	if _lean != null:
		_lean.set("weight", weight)
	_chin = load("res://scripts/face_camera.gd").add_to(visual)
	if _chin != null:
		_chin.set("pitch_only", true)
		_chin.set("max_turn", RUN_CHIN)
		_chin.set("weight", weight)


## Version 710 (12-critic review of 708, fix 1, "payoffs you can see": "the boss chest says
## EPIC NEW LOOK! on a plate but the won look never appears in the room"): the hero puts on a
## look in the middle of a run, without being made again (their health, blessings and rings
## stay): a new body in the new look (lit by the hero's own key light, chin up as before),
## the Glow's ring and shot colour, and the aura's trail.
func wear_now(def: Dictionary, slot: String) -> void:
	var old := visual
	var w := 0.0
	if _chin != null and is_instance_valid(_chin):
		w = float(_chin.get("weight"))
	if slot == "glow":
		xray_tint = def.get("sil", def.ring)   # (the colour seen through walls: set before the body is made)
	make_visual(_run_look(def))
	HeadFit.put(visual, _run_look(def))
	if old and is_instance_valid(old):
		visual.transform = old.transform
		old.queue_free()   # (the old chin goes with it)
	_light_layer()
	_add_chin(w)
	if slot == "glow":
		# The Glow: the ring at the feet and the shots.
		hero_col = def.ring
		bolt_color = def.bolt_color
		shot_tint = def.get("shot", def.ring)
	if slot == "glow" or (slot == "aura" and (def.get("ring_aura", false) or _ring_aura)):
		# (Dec 14 fix 3: an aura won with no Glow worn brings the ring's colour with it)
		_ring_aura = def.get("ring_aura", false)
		for n in get_children():
			if n.name.begins_with("GlowRing"):
				_rings.erase(n)
				remove_child(n)   # (Dec 13: at once, so the new ring gets the name and a second swap finds it)
				n.queue_free()
		var fr := HeroStyle.feet_ring(def)
		var ring := LookFx.ring(fr[0], fr[1], str(def.get("ring_fx", "flow")), GLOW_RING_R, 0.48, 0.5 if def.has("aura") else 1.0, int(def.get("ring_tier", 0)))
		ring.name = "GlowRing"
		ring.position = Vector3(0, 0.04, 0)
		add_child(ring)
		_rings.append(ring)
	var aura: Dictionary = def.get("aura", {})
	if slot == "aura" and aura != _master_aura:
		# The aura's trail of light.
		for n in get_children():
			if n.name.begins_with("AuraMotif") or n == _aura_fx:
				_rings.erase(n)
				remove_child(n)   # (Dec 13: a second aura won in one run left the first one's trail on)
				n.queue_free()
		_aura_fx = null
		_chain_mat = null
		_master_aura = aura
		if not aura.is_empty():
			_build_motif()
		if _ring_mat != null:   # (Dec 14 fix 3: the dash ring kept the colour it was made with)
			var c := _dash_color()
			_ring_mat.albedo_color = Color(c.r, c.g, c.b, _ring_mat.albedo_color.a)
	if slot == "glow" or slot == "aura":
		_build_glow_trail(def)   # (Dec 16 fix 5: the Glow's light, gone while an aura is worn)
var _key_l: DirectionalLight3D
var _rim_l: DirectionalLight3D
## Version 642 (12-critic review of 633, fix 1: "the hero is not the brightest, clearest thing
## on screen"; "a hero-only key light with a warm rim"): two lights that touch the hero alone
## (on their own light layer, so the skeletons and the floor are not lit by them): a soft warm
## key from the camera's side, and a strong warm rim from behind and above that lines the top
## of the head and shoulders in gold, so the hero stands off the floor and the skeletons.
const HERO_LIGHT_LAYER := 1 << 19

## (Dec 20, the look-over after Hollis's weapons: a weapon a forged one replaces is hidden by
## render layers 0, ForgedArms.dress; adding the hero light's layer to it made it drawn again
## in a run, so Bjorn's Gilded, Emberforged and Crypt King axes showed his great axe too, a
## glowing blade over his face, and the Knight's his greatsword. Hidden parts stay hidden.)
func _light_layer() -> void:
	for gi in visual.find_children("*", "GeometryInstance3D", true, false):
		var g := gi as GeometryInstance3D
		if g.layers != 0:
			g.layers |= HERO_LIGHT_LAYER

func _build_key_light() -> void:
	if visual == null:
		return
	_light_layer()
	var key := DirectionalLight3D.new()
	key.name = "HeroKey"
	key.light_color = Color(1.0, 0.94, 0.84)
	key.light_energy = KEY_ENERGY
	key.light_cull_mask = HERO_LIGHT_LAYER
	key.shadow_enabled = false
	key.top_level = true
	add_child(key)
	key.rotation_degrees = Vector3(-50.0, 0.0, 0.0)   # (from the camera's side, down onto the front)
	key.visible = Game.state != Game.State.TITLE or Warmup.busy   # (as _hero_lights_tick: from its first frame)
	_key_l = key
	var rim := DirectionalLight3D.new()
	rim.name = "HeroRim"
	rim.light_color = Color(1.0, 0.74, 0.42)
	rim.light_energy = 1.25
	rim.light_cull_mask = HERO_LIGHT_LAYER
	rim.shadow_enabled = false
	rim.top_level = true
	add_child(rim)
	rim.rotation_degrees = Vector3(-30.0, 180.0, 0.0)   # (from behind, toward the camera)
	rim.visible = key.visible
	_rim_l = rim
	_build_floor_pool()


## Version 699 (12-critic review of 686, fix 3: "a lighting pass just for the hero. A key light
## follows her and the floor around her dims"; "the hero is not the brightest thing on screen"):
## her own key light is half as strong again, and the floor round her darkens from about a
## stride out, so she stands in a pool of her own light (v706: on Low too, at no cost; see
## FloorShade.hero_pool), but not in the dark (Omen of Night, Dark Rooms: her lantern is the light there).
const KEY_ENERGY := 0.62   # (v642: 0.4)
## (v706: the pool was a multiply blend, and on Medium and High this renderer multiplies a
## multiply blend's colour down again, so even its untouched middle and edges halved the floor
## and the 15 m square's corners showed as straight dark edges. It is now a see-through black,
## which every graphics level draws the same, at the strength first meant, a little deeper.)
const POOL_DIM := 0.64
const POOL_SIZE := 15.0
var _pool: MeshInstance3D
static var _pool_mat: ShaderMaterial

func _build_floor_pool() -> void:
	if _pool_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float dim = 0.78;
varying vec2 q;
void vertex() { q = VERTEX.xz; }
void fragment() {
	float r = length(q);
	float k = smoothstep(1.0, 3.4, r) * (1.0 - smoothstep(5.6, 7.4, r));
	ALBEDO = vec3(0.0);
	ALPHA = (1.0 - dim) * k;
}
"""
		_pool_mat = ShaderMaterial.new()
		_pool_mat.shader = sh
		_pool_mat.set_shader_parameter("dim", POOL_DIM)
		_pool_mat.render_priority = -2   # (under the rings and marks on the floor)
	var pm := PlaneMesh.new()
	pm.size = Vector2(POOL_SIZE, POOL_SIZE)
	_pool = MeshInstance3D.new()
	_pool.name = "HeroPool"
	_pool.mesh = pm
	_pool.material_override = _pool_mat
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pool.position = Vector3(0, 0.022, 0)
	_pool.visible = false
	add_child(_pool)


func _pool_wanted() -> bool:
	if Game.state == Game.State.TITLE and not Warmup.busy:
		return false
	return lantern == null or lantern.light_energy <= LANTERN_ENERGY + 0.01


## The hero's own lights are on, so they count in the room's light (Game._still_tick).
func lights_on() -> bool:
	return is_instance_valid(_key_l) and _key_l.is_visible_in_tree()


## v642: the run's chin lift and the hero's own lights are off on the title (it has its own
## lamp, key and chin lift, tuned for the title picture) and come up as the run starts.
func _hero_lights_tick(delta: float) -> void:
	var on := Game.state != Game.State.TITLE
	if is_instance_valid(_chin):
		_chin.set("weight", move_toward(float(_chin.get("weight")), 1.0 if on else 0.0, delta * 3.0))
	if is_instance_valid(_lean):
		_lean.set("weight", move_toward(float(_lean.get("weight")), 1.0 if on else 0.0, delta * 3.0))
	# (Dec 23 2026: and while everything is warmed up. This renderer makes a program of its own
	# for a scene lit by a light like these, so what was warmed without them on the title was
	# made again the first time a run drew it: a stutter for each new thing since v642.)
	var lit := on or Warmup.busy
	if is_instance_valid(_key_l) and _key_l.visible != lit:
		_key_l.visible = lit
		_rim_l.visible = lit
	if is_instance_valid(_pool):
		var want := _pool_wanted()
		# (v706: on Medium and Low the floor's shadow layer, drawn anyway, darkens round her
		# too, so Low gets her pool of light for nothing; the extra card is for High only)
		if FloorShade.hero_pool(Room.current, global_position, (1.0 - POOL_DIM) if want else 0.0):
			want = false
		if _pool.visible != want:
			_pool.visible = want


## The hero's lantern, and how it burns in a normal room. Under the Omen of Night (v241) it
## is the main light of the room (Game._night_light).
const LANTERN_ENERGY := 0.9
const LANTERN_RANGE := 8.0
var lantern: OmniLight3D


## The Bone Tavern (Dec 21 2026): walking to a door on the title (Game moves them; this shows the walk).
var tavern_walk := false
var held := false   # (the title moves them: the trapdoor's steps, a hop. The room set them back on its floor every frame, so they never left it)
var in_mirror := false   # (Dec 22: standing behind the tavern's mirror: TavernWalk puts them there)


func place_at(pos: Vector3) -> void:
	visible = true   # hidden on the VICTORY screen
	global_position = pos
	rotation = Vector3.ZERO
	knockback = Vector3.ZERO
	_shot_timer = 0.4
	# A Whirlwind or a chill still running when the last room ended doesn't follow the hero
	# into the next one (the spin used to start the new room by itself, half a turn round).
	_spin_left = 0.0
	chill_left = 0.0
	mired_left = 0.0
	snare_left = 0.0
	snare_guard = 0.0
	cold = 0.0
	_thaw()
	_safe_left = 0.0
	if visual:
		visual.rotation.y = 0.0
	if is_instance_valid(_shadow):
		_shadow.vanish()


func can_be_hit() -> bool:
	return not dead and down_left <= 0.0 and _invulnerable <= 0.0 and _dash_left <= 0.0 and _safe_left <= 0.0 and fling_left <= 0.0 and Game.state == Game.State.PLAYING and not FeastPlate.giant()


## Nothing hurts the hero for `seconds` (no blinking).
func safe_for(seconds: float) -> void:
	_safe_left = maxf(_safe_left, seconds)


func heal(amount: float, show := true) -> float:
	var got := super.heal(amount, show)
	Game.report_event("healed", got)
	return got


func is_dashing() -> bool:
	return _dash_left > 0.0


## Version 424 (re-review of v420, fix 3, "bosses you can't walk through"): a boss's body is
## solid. Walking into one stops at its edge, and a boss that steps onto the hero shoves them
## aside, so the hero is never seen standing inside the Colossus or the Star Eater. A dash
## still goes through (that is what it is for), and a hero who ends a dash inside is pushed
## out at once.
## Dec 20 glitch hunt: against a side wall the hero's floor ring and feet were drawn over the
## foot of the wall (on most floors); the hero keeps this far from the side walls instead of
## a body's width. (Skeletons still go right up to them.)
const SIDE_PAD := 0.3

func move_by(delta_move: Vector3, delta: float) -> void:
	if in_mirror or held:
		return
	super.move_by(delta_move, delta)
	if Room.current:
		var lim := Room.HALF_W - radius - SIDE_PAD
		global_position.x = clampf(global_position.x, -lim, lim)
	if _dash_left > 0.0 or fling_left > 0.0 or dead:
		return
	for b in Game._bosses:
		if not is_instance_valid(b):
			continue
		var e := b as Enemy
		if e == null or e.dead or not e.is_visible_in_tree():
			continue
		# (v432: also while it can't be hurt, so the hero never walks into its body; a dash
		# still passes through, see above)
		e.fit_body()
		var d := global_position - e.global_position
		d.y = 0.0
		var m := e.radius + e.body_extra + radius
		var sq := d.length_squared()
		if sq >= m * m:
			continue
		var dist := sqrt(sq)
		var dir := d / dist if dist > 0.001 else Vector3(0, 0, 1)
		var step := dir * (m - dist)
		var was := global_position
		global_position = Room.current.resolve_move(global_position, step, radius) if Room.current else global_position + step
		# (v432: a hero against a wall can't be pushed out, and the boss walked on over them;
		# then the boss is the one moved back)
		var left := step.length() - (global_position - was).length()
		if left > 0.05:
			var back := -dir * left
			e.global_position = Room.current.resolve_move(e.global_position, back, e.radius) if Room.current else e.global_position + back


## For the Grave Pact curse: a dash in the last 1.5 seconds.
func dashed_recently() -> bool:
	return Time.get_ticks_msec() - _last_dash_ms < 1500


## Throws the hero through the air at `vel` for `dur` seconds (BounceCap).
func fling(vel: Vector3, dur: float) -> void:
	fling_left = dur
	_fling_dur = dur
	_fling_vel = vel
	face(vel, 100.0, 1.0)


func dash_ready() -> bool:
	return _dash_cooldown <= 0.0


## Hot Links (round-2 fix 5): a kill takes `share` of the whole wait off the dash's wait.
func hasten_dash(share: float) -> void:
	if _dash_cooldown > 0.0:
		_dash_cooldown = maxf(0.0, _dash_cooldown - dash_cooldown_time * share)


## Start a dash along `dir` (on the floor). Does nothing while it's recharging.
func dash(dir: Vector3) -> void:
	dir.y = 0.0
	# (Version 164: not before the tutorial teaches it in room 2, a flick used to dash in room 1.)
	if dead or down_left > 0.0 or fling_left > 0.0 or dir.length_squared() < 0.01 or Game.state != Game.State.PLAYING or not Game.dash_unlocked():
		return
	if not dash_ready():
		if _dash_cooldown <= DASH_BUFFER:
			_dash_wanted = dir
			_dash_wanted_t = DASH_BUFFER + 0.02
		return
	_dash_wanted_t = 0.0
	if perks.has("shadowstep"):
		_shadow_step()
	_dash_dir = dir.normalized()
	_dash_left = DASH_TIME
	_dash_from = global_position
	_phantom_cut.clear()
	if snare_left > 0.0:
		snare_left = 0.0   # tearing free of the roots
		snare_guard = SNARE_GUARD
		Fx.magic(center(), RootCrawl.LIME if _ice == null or not _ice.visible else Color(0.75, 0.92, 1.0), 12)
		if _ice and _ice.visible:
			Fx.impact(center(), Color(0.8, 0.95, 1.0))
			Sfx.play("crack", 0.6, 1.3)
		_thaw()
	_last_dash_ms = Time.get_ticks_msec()
	AuraThings.react_in(self, "dash")   # (re-score 2 fix 2: the aura's things swing out with the dash)
	PrizePiece.react_in(self, "dash")   # (re-score 2 fix 4: the mane flares, the wings beat, the cape lifts)
	_dash_cooldown = dash_cooldown_time
	_trail_t = 0.0
	_print_t = 0.0
	knockback = Vector3.ZERO
	rotation.y = atan2(-_dash_dir.x, -_dash_dir.z)
	Sfx.play("dash", 0.7)
	Game.report_event("dash")
	Fx.dust(global_position, 10)
	if relic_fight != null:
		relic_fight.on_dash()
	if str(_master_aura.get("piece", "")) == "storm":
		# (Dec 14 aura fix 5: Stormcaller's cloud strikes where the dash began)
		Fx.zap(global_position + Vector3(0.0, 2.8, -0.7), global_position + Vector3(randf_range(-0.3, 0.3), 0.05, randf_range(-0.3, 0.3)), Color(1.0, 1.0, 0.85), Color(1.0, 0.78, 0.15, 0.9))
	_perfect_done = false
	_check_perfect(PERFECT_WINDOW)


## Grave Dash: dashing through a red shot just before it lands is a perfect dodge, and
## so is dashing out of any warning on the floor (a beam, a blast circle, a lunge) as it lands.
## Time slows, nearby shots shatter, and the hero answers with a ring of bolts.
const PERFECT_WINDOW := 0.22
## A plain shot gives a PERFECT only in the last 0.14 s before it would hit (version 119: it
## was 0.22 s like the floor warnings, and PERFECTs came about 12 a minute on floor 1).
const SHOT_WINDOW := 0.14
var _perfect_done := false
## A PERFECT is only for an attack you really avoided: none in the moment after you were
## hurt (a blast that already hit you used to still count as you dashed out of it), and after
## a perfect dash a short safety covers the gap between the dash (DASH_TIME) and the window,
## so "PERFECT!" and your own damage never show together.
const HURT_GRACE_MS := 350
var _hurt_ms := -100000
var _safe_left := 0.0
## The dark disc and coloured ring at the hero's feet (hidden when they die).
var _rings: Array[Node3D] = []
## The aura's circling lights and sunburst: kept from turning with the hero (a dash turns
## the hero's node, and they jumped round with it).
var _aura_fx: Node3D
var _chain_mat: ShaderMaterial   # the Bone Chain aura's links (version 254), lit by the run's chain
var _chain_lit := 0.0


func _check_perfect(window: float) -> void:
	if _perfect_done or Time.get_ticks_msec() - _hurt_ms < HURT_GRACE_MS:
		return
	for p in Projectile.danger:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.time_to_hit(global_position, radius + 0.15) <= minf(window, SHOT_WINDOW):
			_perfect_dodge()
			return
	for b in MoltenBoulder.all:   # (hard-pass fix 4a: the Cinder Colossus's rolling boulder)
		if is_instance_valid(b) and b.time_to_hit(global_position, radius + 0.15) <= minf(window, SHOT_WINDOW):
			b.perfect_taken()
			_perfect_dodge()
			return
	var kind := Telegraph.dodged(global_position, radius, window)
	if kind > 0:
		_perfect_dodge(kind == 2)


func _perfect_dodge(big := true) -> void:
	Game.buzz(25 if big else 12)
	_perfect_done = true
	_safe_left = maxf(_safe_left, PERFECT_WINDOW - DASH_TIME + 0.05)
	# An elite's swipe (the light kind) is worth less: no free dash, a smaller special charge.
	if big:
		_dash_cooldown = 0.0
	add_charge(0.25 if big else 0.1)
	for p in Projectile.danger.duplicate():
		if is_instance_valid(p) and p.global_position.distance_to(global_position) < 3.0:
			p.shatter()
	Game.perfect_dodge(center(), big)
	# Soul Siphon heals; Frozen Ground chills every skeleton within 5 m.
	if perks.has("siphon"):
		var h := minf(minf(Upgrades.num("siphon") * perks.siphon, siphon_left), max_health - health)
		if h > 0.0:
			siphon_left -= h
			heal(h)
	if perks.has("frozen_ground"):
		Fx.shockwave(global_position, Color(0.6, 0.92, 1.0), 5.0)
		for a: Actor in Actor.all:
			if a is Enemy and not a.dead and a.global_position.distance_to(global_position) < 5.0:
				(a as Enemy).chill(maxf(frost_time, 2.0))
	var col := bolt_color.lerp(Color.WHITE, 0.4)
	for i in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0 + rotation.y)
		var p := Projectile.fire(Team.HERO, global_position + Vector3.UP * 1.1 + d * 1.1, d, damage * 1.5 * Game.chain_damage(), bolt_speed, col, bolt_size)
		p.pierce = pierce + 1
		p.push = bolt_push
		# (v613, review of 609 fix 1: "the PERFECT dash bloom eats the hero's body for two
		# frames": eight muzzle flashes at once round the hero; these leave without one, a step out)
		if p._glow:
			p._glow.scale = Vector3(p._glow_size, p._glow_size, 1.0)
			p._age = 0.12   # (and no settle from 2.2x either)


func wants_outline() -> bool:
	return true


func special_ready() -> bool:
	return special_charge >= 1.0


func add_charge(amount: float) -> void:
	if Game.curses.has("quick"):
		amount *= 2.0   # Daily Crypt rule: Quick Hands
	var was := special_ready()
	special_charge = minf(1.0, special_charge + amount)
	if special_ready() and not was:
		Sfx.play("upgrade", 0.5)


## Each hero has one big move, used from the button on the right.
## (745 review fix 1) How long after the wind-up the hero's edge burns hot (_star_left, _star_k).
const STAR_HOLD := 1.4
var _star_left := 0.0
var _star_k := 0.0


func use_special() -> void:
	if dead or down_left > 0.0 or not special_ready() or Game.state != Game.State.PLAYING or not Game.special_unlocked():
		return
	# Version 219 (review 4 fix 30): a full chain feeds the special. Cast at the chain's cap
	# and half the charge comes straight back.
	var full_chain := Game.chain >= Game.CHAIN_FULL - 0.01   # v220: x3 for every build
	special_charge = 0.5 if full_chain else 0.0
	if full_chain:
		Fx.magic(center(), Color(1.0, 0.9, 0.5), 18)
	Game.report_event("special")
	if Game.curses.has("blood"):
		# Blood Price: the special costs a quarter of max health, but never kills.
		# (v694: the share read from the Curse's own number, as its words are)
		health = maxf(1.0, health - max_health * Curses.num("blood") / 100.0)
		Game.hud.flash(Color(0.9, 0.1, 0.1), 0.3)
	Game.hud.tip("", 0.0)
	AuraThings.react_in(self, "special")   # (re-score 2 fix 2)
	if _aura_top():
		_burst_ms = Time.get_ticks_msec()
		if not _aura_shake(true) and not PrizePiece.react_in(self, "special", global_position):   # (re-score 2 fix 4: the cage, the soul flames)
			LookFx.throw_prints(_master_aura, global_position, 8, true)   # (Dec 13 aura fix 4)
	if _master_aura.get("blast", false):
		LookFx.horn_blast(global_position, _master_aura.get("ink", Color(1.0, 0.7, 0.3)))   # (Dec 14 fix 4: the Warhorn is blown)
	# Version 612 (12-critic review of 609, fix 1: "rebuild each special in three beats: a
	# 0.25 s wind-up pose in slow time, then the impact with the camera pulled back to show
	# the whole radius, then bodies thrown in arcs and landing"): time slows to a third while
	# the hero gathers in their own pose, light drawn in to them; then it lands (_cast_special).
	_invulnerable = maxf(_invulnerable, WINDUP + 0.15)
	if hero_id == "mage":
		# (v640, review of 633 fix 1: "she stands hurt inside the pack": she is safe until her
		# great rock has landed and thrown it)
		# (not by _invulnerable, whose blink would fade her out for most of the cast)
		_safe_left = maxf(_safe_left, WINDUP + BIG_WARN + BIG_FALL + 0.2)
	_winding = true
	_star_left = WINDUP + STAR_HOLD   # (745 review fix 1: the hero's edge burns through the blast)
	Game.slow_beat(WINDUP_SCALE, WINDUP)
	_windup_pose()
	Sfx.play("shimmer", 0.7, 0.8)
	get_tree().create_timer(WINDUP, false, false, true).timeout.connect(_cast_special)


const WINDUP := 0.26   # real seconds
const WINDUP_SCALE := 0.3
var _winding := false
var _wind_scale := Vector3.ONE

## v612: each hero's wind-up. The Knight rises with the shield up, the Barbarian coils back
## low with the axes behind, the Mage lifts the staff and draws fire into it, the Rogue
## crouches with knives fanned in the hand; round each, lines of their colour pull in.
func _windup_pose() -> void:
	if visual == null:
		return
	_wind_scale = visual.scale
	var tw := visual.create_tween()
	tw.set_ignore_time_scale(true)
	match hero_id:
		"knight":
			visual.play_named("Block")
			tw.tween_property(visual, "position:y", 0.75, WINDUP).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		"barbarian":
			# (v683, review of 662 fix 6: "the Barbarian's axe wound back": the spin's own swing,
			# held with the axe drawn back behind him; the rest of it plays as the spin starts)
			if not visual.snap_pose("1H_Melee_Attack_Slice_Horizontal", WHIRL_POSE_AT):
				visual.play_named("2H_Melee_Idle")
			tw.tween_property(visual, "rotation:y", visual.rotation.y - 1.1, WINDUP).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(visual, "scale", _wind_scale * Vector3(1.08, 0.86, 1.08), WINDUP)
		"mage":
			visual.play_named("Spellcast_Raise")
			Fx.magic(center() + Vector3.UP * 1.2, bolt_color.lerp(Color.WHITE, 0.3), 14)
			# (v638, review of 633: this tween had nothing to do for the Mage, and every cast
			# logged "Tween started with no Tweeners"; it holds the staff up for the wind-up)
			tw.tween_interval(WINDUP)
		"warden":
			# (v729: the chain whirled overhead, arm raised, before the hooks fly)
			if not visual.snap_pose("1H_Melee_Attack_Chop", 0.25):
				visual.play_named("2H_Melee_Idle")
			tw.tween_property(visual, "scale", _wind_scale * Vector3(1.05, 1.08, 1.05), WINDUP)
		_:
			# (v683: her arm drawn back to throw and held; the knives fan out round her, below)
			if not visual.snap_pose("Throw", VOLLEY_POSE_AT):
				visual.play_named("1H_Ranged_Aiming")
			tw.tween_property(visual, "scale", _wind_scale * Vector3(1.06, 0.88, 1.06), WINDUP)
	# Version 640 (12-critic review of 633, fix 1: "the wind-up is the same eight-ray gather
	# recoloured four ways"): each hero gathers in a way of their own, no shared rays. The
	# Knight's shield flares gold as a ring of light closes on his feet; the Barbarian's coil
	# kicks up a swirl of dust and his colour round his boots; the Mage's staff tip swells into
	# a violet star; the Rogue's fanned knives glint and a puff of shadow wraps her.
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	match hero_id:
		"knight":
			Fx.impact(global_position + Vector3.UP * 1.5 + fwd * 0.45, Color(1.0, 0.86, 0.42), 2.0, 0.08)
			Fx.shockwave(global_position, Color(1.0, 0.84, 0.4), 1.4, WINDUP * WINDUP_SCALE + 0.12)
		"barbarian":
			Fx.floor_swirl(global_position, hero_col, 1.7, 0.5)
			Fx.dust(global_position, 10)
			for i in 4:
				Fx.skid(global_position + fwd.rotated(Vector3.UP, TAU * i / 4.0) * 0.6, fwd.rotated(Vector3.UP, TAU * i / 4.0 + 1.2))
			_whirl_warn_ring()
		"mage":
			Fx.impact(global_position + Vector3.UP * 2.3 + fwd * 0.35, ARCANE_HOT, 1.7, 0.1)
			Fx.magic(global_position + Vector3.UP * 2.2, ARCANE, 16)
		"warden":
			Fx.floor_swirl(global_position, hero_col, 1.4, 0.45)
			Fx.impact(global_position + Vector3.UP * 2.1, hero_col.lerp(Color.WHITE, 0.3), 1.5, 0.08)
		_:
			Fx.dust_ring(global_position, Color(0.12, 0.08, 0.16, 0.7), 1.2, 14, 0.35)
			_fan_out()


## v612: the special itself, after its wind-up (lost if the run ended or the hero fell).
func _cast_special() -> void:
	_winding = false
	# (v683: a held wind-up pose plays on as the blow: the spin's swing, the throw)
	var held := visual != null and visual.is_winding()
	if held:
		visual.wind_release()
	if visual and hero_id != "knight":
		visual.scale = _wind_scale
	if dead or Game.state != Game.State.PLAYING:
		if visual:
			visual.position.y = 0.0
		_fan_drop(false)
		_warn_drop()
		return
	if visual and hero_id != "knight" and not held:
		visual.attack(hero_id == "mage")   # (the release: a swing, a cast, a throw)
	# Version 218 (review 4): the special's name only for the first 3 casts of a run (the
	# button already shows it; every cast put big words over the fight), and nearly white
	# so it reads on any floor (2.7:1 before).
	if int(Game._rep.get("special", 0)) <= 3:
		# (v406: over the hero's head, not a banner across the top over the targets)
		Game.hud.callout_at_hero(Heroes.get_hero(hero_id).special.to_upper() + "!", bolt_color.lerp(Color.WHITE, 0.7))
	Game.shake(0.25)
	Game.hud.special_edge(hero_col)   # v525 (review of 519, fix 2): a screen reaction a still keeps
	Game.calm_glow(2.2)
	# Version 406 (re-review of v400, fix 6): every special ends the same way: a white flash
	# as it lands, the skeletons thrown outward, and one big number for all it did.
	var lasts := 0.45
	match hero_id:
		"knight": lasts = 0.45 + (AFTERSHOCK_DELAY if perks.has("aftershock") else 0.0)
		"barbarian": lasts = _spin_time_now()
		"mage": lasts = BIG_WARN + BIG_FALL + 0.05 + SHARD_GAP * maxf(0.0, meteor_count - 2) + SHARD_FLY + 0.1   # (v640)
		"warden": lasts = SLAM_DRAG + 0.5
		_: lasts = 0.22 * maxf(0.0, volley_rings - 1) + 0.8
	_payoff_begin(lasts)
	_show_until = maxf(_show_until, Time.get_ticks_msec() / 1000.0 + lasts + 0.8)   # (round-6 fix 3: the line stays on over the special)
	match hero_id:
		"knight": _shield_slam()
		"barbarian":
			_spin_left = whirl_time * (WHIRL_LONGER if perks.has("whirl") else 1.0)
			_spin_waves = 0
			_invulnerable = maxf(_invulnerable, _spin_left)   # (v612, review of 609 fix 1: "the hero takes hits" in the spin)
			Sfx.play("dash", 0.9)
			# Version 386: the spin starts with a wave, a pop of light and cracks, like a slam.
			Fx.slam_wave(global_position, hero_col, WHIRL_R, 0.4)
			Fx.floor_swirl(global_position, hero_col, WHIRL_R * 0.85, 1.4)   # v393: its own mark
			Fx.impact(center(), hero_col.lerp(Color.WHITE, 0.35), 2.0)
			_warn_drop()
			_whirl_fling()   # v640: the spin opens by throwing the ring round him out (v525 dragged them in)
			# (v406: the white flash of _payoff_begin)
		"mage": _meteors()
		"warden": _chain_slam()
		_: _shadow_volley()
	if perks.has("cold_snap"):
		_cold_snap()
	if perks.has("new_year_fire"):
		Firework.salute(self, int(Upgrades.num("new_year_fire")))


## `share`: Version 696 (12-critic review of 686, fix 3, "specials that kill"): at least this
## share of a plain skeleton's health comes off with the blow (Enemy.special_share), so each
## special finishes a normal pack: the Slam and the great rock at once, the Whirlwind with its
## last blast, the Volley with its knives (volley_pin).
func _special_hit(a: Actor, amount: float, from: Vector3, push: float, share := 0.0, throw := true) -> void:
	var d := a.global_position - from
	d.y = 0.0
	var before := a.health
	Enemy.special_hit = true   # (v546: a special shatters a Warded bubble, never BLOCKED)
	Enemy.special_share = share
	a.take_damage(amount * Game.chain, d, push * PAYOFF_PUSH)   # specials get the full chain
	Enemy.special_hit = false
	Enemy.special_share = 0.0
	_payoff_sum += maxf(0.0, before - maxf(a.health, 0.0))
	if a.dead and before > 0.0:
		_special_kill(a)
	# Version 425 (re-review of v420, fix 7, "specials that hit"): the skeletons it hits fly
	# up and back, and the first hit of each cast stops time for a blink with a hard shake.
	if a is Enemy and not a.dead and throw:
		(a as Enemy).thrown(1.6 if hero_id != "barbarian" else 0.9)   # (v494, fix 5: higher, so the throw-back shows)
	# (v484, review of 479 fix 5: no still showed a special land on anyone; every skeleton it
	# hits now bursts white where it stands)
	if is_instance_valid(a):
		Fx.impact(a.global_position + Vector3.UP * 0.9, Color(1.0, 0.98, 0.9), 1.3)
		_special_land(a.global_position)


## Version 696 (12-critic review of 686, fix 3: "add a 0.3 s hold on the kill and a camera
## punch"): the first skeleton a cast kills holds the moment, time at a fifth for 0.3 s, and the
## camera punches in on it.
var _kill_held := -1

func _special_kill(a: Actor) -> void:
	if _kill_held == _payoff_id or not is_instance_valid(a):
		return
	_kill_held = _payoff_id
	Game.slow_beat(0.2, 0.3)
	Game.camera_punch(a.global_position.lerp(global_position, 0.35), 0.22)
	Game.shake(0.45)


## The first blow of each cast: time stops for a blink, a hard shake, a white flash, and
## (v604, review of 598 fix 6: "a camera punch and freeze-frame on every special's impact")
## the camera pushes in on where it landed.
func _special_land(at: Vector3) -> void:
	if _payoff_landed == _payoff_id:
		return
	_payoff_landed = _payoff_id
	Game.hit_stop(0.08)
	Game.shake(0.55)
	# Version 723 (review of 708, fix 4: "one knockout frame, not a white wash"): the screen's
	# edges drop dark for a blink as it lands, so the lit blow and the bodies thrown out of it
	# read bright in the middle (a white flash over the whole picture turned the pack chalky).
	Game.hud.knockout(1.0, 0.12 if hero_id == "knight" or hero_id == "mage" else 0.08)
	# (v612, review of 609 fix 1: the camera pulls BACK on the impact, so the whole radius and
	# the bodies thrown out of it are in the picture; the v604 push-in cut them off)
	Game.camera_wide(0.75, 0.32)


## v604 (review of 598, fix 6: "Volley shows no landed hit"): a Shadow Volley knife that
## strikes counts towards the cast's big number, lands the cast's freeze and camera punch
## like every other special, and knocks a skeleton up and back.
func volley_hit(a: Actor, dealt: float) -> void:
	_payoff_sum += maxf(0.0, dealt)
	if not is_instance_valid(a):
		return
	# (v683, review of 662 fix 6: the first knife into each skeleton throws it up and back a
	# set distance, white-hot, and cuts a star of gashes into the floor where it stood)
	var id := a.get_instance_id()
	if not _tossed.has(id):
		_tossed[id] = true
		var away := a.global_position - global_position
		Fx.floor_cuts(a.global_position, FAN_STEEL, a.radius + 0.75, VOLLEY_MARK_LIFE)
		Fx.impact(a.center(), Color(1.0, 0.98, 0.9), 1.3)
		if not a.dead and not a.has_meta("pinned"):   # (v696: a pinned one stands, then shatters)
			_toss(a, away, VOLLEY_TOSS, 1.6)
	if a is Enemy and not a.dead:
		(a as Enemy)._flinch_left = maxf((a as Enemy)._flinch_left, 1.1)   # (v612: it reels, it doesn't strike back)
	_special_land(a.global_position)

const VOLLEY_MARK_LIFE := 1.4   # v683: how long the knife cuts stay in the floor
## v696 (review of 686, fix 3): the share of health a knife takes at least (Enemy.special_share;
## halved for an elite, a quarter of its health a knife; a plain skeleton is pinned instead)
const VOLLEY_SHARE := 0.5
const PIN_TIME := 0.22   # game seconds a pinned skeleton stands before it shatters (v723: 0.3; kills inside half a second)

## Version 696 (12-critic review of 686, fix 3: "the Volley's knives hit for 1.4x a shot, so
## all six health bars stay near 85%"; "the Volley pins skeletons before they shatter"): a knife
## into a plain skeleton (not an elite or a boss) pins it: it stops dead with the knife in it,
## shaking, and PIN_TIME later it shatters (share 1). True when the knife was taken here.
func volley_pin(e: Enemy, dir: Vector3) -> bool:
	if e == null or not is_instance_valid(e) or e.dead or e.is_boss or e.elite:
		return false
	if e.has_meta("pinned"):
		return true   # (another knife into one already pinned: it sticks, the shatter is coming)
	e.set_meta("pinned", true)
	e.knockback = Vector3.ZERO
	e._thrown_left = 0.0
	e._flinch_left = maxf(e._flinch_left, PIN_TIME + 0.3)
	if e.visual:
		e.visual.hit()
	Fx.impact(e.center(), FAN_STEEL.lerp(Color.WHITE, 0.4), 1.0)
	var id := _payoff_id
	var eid := e.get_instance_id()   # (hard-pass fix 1c: by id; a room change frees the pinned skeleton first)
	get_tree().create_timer(PIN_TIME, false).timeout.connect(func():
		var e2 := instance_from_id(eid) as Enemy
		if e2 == null or e2.dead:
			return
		var before := e2.health
		Enemy.special_hit = true
		Enemy.special_share = 1.0
		e2.take_damage(e2.max_health, dir, 6.0)
		Enemy.special_hit = false
		Enemy.special_share = 0.0
		if id == _payoff_id:
			_payoff_sum += maxf(0.0, before - maxf(e2.health, 0.0))
		Fx.hit_spray(e2.center(), dir, FAN_STEEL.lerp(Color.WHITE, 0.3), 1.5)
		Fx.impact(e2.center(), bolt_color.lerp(Color.WHITE, 0.3), 1.7)
		Sfx.play("crack", 0.5, 1.2)
		if e2.dead:
			_special_kill(e2))
	return true


## Version 406 (fix 6): the special's pay-off. While it lasts the small white numbers are
## hushed and what it does is added up; when it ends one big gold number shows it all.
const PAYOFF_PUSH := 1.4   # (the skeletons it hits fly further, outward)
var _payoff_sum := 0.0
var _payoff_id := 0
var _payoff_landed := -1

func _payoff_begin(lasts: float) -> void:
	_payoff_id += 1
	var id := _payoff_id
	_payoff_sum = 0.0
	# (critic: numbers came back over the foes just after: the spin's last tick and the
	# meteor's burning ground are hushed too; the total waits for the last tick)
	DamageNumber.hush_left = lasts + (3.2 if hero_id == "mage" else 0.4)
	# (v683, review of 662 fix 6: "Whirlwind's flash turns the pack chalky grey": the spin and
	# the volley land in the same instant they are cast, so their one white flash is the
	# landing's (_special_land); two at once washed the whole picture out)
	# (v723, review of 708 fix 4: no white flash at the cast; the landing's knockout frame,
	# _special_land, is the one screen beat)
	get_tree().create_timer(lasts + (0.08 if hero_id == "mage" else 0.3), false).timeout.connect(func():
		if id != _payoff_id or dead:
			return
		if _payoff_sum >= 1.0:
			Game.hud.callout_at_hero(_comma(int(round(_payoff_sum))), Color(1.0, 0.85, 0.3), true))


static func _comma(n: int) -> String:
	var t := str(n)
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


func _spin_time_now() -> float:
	return whirl_time * (WHIRL_LONGER if perks.has("whirl") else 1.0)


func _shadow_volley() -> void:
	# v437 (12-critic review fix 6, "the volley has no cast moment"): the Rogue throws it from
	# a burst of shadow: a dark violet swirl on the floor, a pop of light, and each ring of
	# knives leaves with its own violet ring racing out, so the move is seen to start.
	var shadow := Color(0.78, 0.88, 1.0)   # (v464, review of 456 fix 5: cold steel; violet-pink read as danger in a fight)
	_invulnerable = maxf(_invulnerable, 0.22 * maxf(0.0, volley_rings - 1) + 0.9)   # (v612: "the pack keeps hitting her" while she throws)
	Fx.floor_swirl(global_position, shadow, 2.4, 1.0)
	Fx.magic(center(), Color(0.12, 0.14, 0.22), 16)
	var aim_at = _pack_spot([], 3.0)
	if aim_at == null:
		# (v472: nobody within 11 m: the fan still flies at the nearest skeleton, not a ring of
		# knives round the Rogue into bare floor)
		var nf := _nearest_foe(global_position)
		if nf != global_position:
			aim_at = nf
	if aim_at != null and (aim_at as Vector3).distance_to(global_position) < 0.8:
		aim_at = null   # (a pack all round the Rogue: the full ring hits more)
	# v472 (review of 469, fix 3): the pop of light no longer sits on the Rogue (it whited the
	# hero out); it bursts a step towards the pack, where the knives go.
	var pop_at := center()
	if aim_at != null:
		var fw: Vector3 = (aim_at as Vector3) - global_position
		fw.y = 0.0
		pop_at += fw.normalized() * 1.3
	Fx.impact(pop_at, shadow.lerp(Color.WHITE, 0.4), 1.4)
	_tossed.clear()
	# (v683: the fan from the wind-up is the first ring: every knife at its mark at once)
	var struck := _volley_strike()
	for wave in volley_rings:
		if wave == 0 and struck:
			continue
		get_tree().create_timer(0.22 * wave, false).timeout.connect(func():
			if dead:
				return
			Sfx.play("shoot", 0.9)
			Fx.shockwave(global_position, Color(0.85, 0.93, 1.0), 2.6 + wave * 0.6, 0.28)
			# v595 (12-critic review of 582, fix 7: "20 knives fly into the empty middle while the
			# skeletons stand at both sides, untouched"): the first ring goes at the pack, each
			# next ring at the next skeleton in another direction, and a knife with a skeleton
			# close to its path flies straight at it.
			var foes := _volley_foes()
			var ring_aim = aim_at
			if wave > 0 and not foes.is_empty():
				ring_aim = foes[(wave - 1) % foes.size()]
			for i in 12:
				# v467 (fix 8, "Shadow Volley a fan of blades"): the knives fan out towards the
				# biggest pack (a full ring before, two thirds of it into bare floor); with nobody
				# near, the ring as before.
				# v604 (review of 598, fix 6: "a peacock tail of knives, mostly into pillars"): a
				# tight cone of VOLLEY_CONE degrees at the pack, not a 120-degree fan, so the
				# knives are seen to fly at the skeletons and stick in them.
				var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + wave * 0.33) / 12.0)
				if ring_aim != null:
					var to: Vector3 = ring_aim - global_position
					to.y = 0.0
					if to.length_squared() > 0.01:
						d = to.normalized().rotated(Vector3.UP, deg_to_rad(VOLLEY_CONE * (-0.5 + (i + wave * 0.33) / 11.0)))
				d = _volley_snap(d, foes)
				var p := Projectile.fire(Team.HERO, global_position + Vector3.UP * 1.1 + d * 0.5, d, damage * 1.4 * Game.chain, bolt_speed, bolt_color.lerp(Color(0.9, 0.95, 1.0), 0.45), bolt_size, "Shot", "volley")
				p.pierce = pierce + 1
				p.stick = true   # (v504: the knife stays stuck in the first it hits, a moment)
				# (v472: each knife shoved what it hit, 6; v683: the strike throws each skeleton
				# once, a set distance, so the rings after it only nudge, and nobody is knocked
				# out of the picture by a stack of knives)
				p.push = 1.5
				p.recall_after(QUIVER_TURN if perks.has("quiver") else 0.0))   # Shadow Quiver (version 308)
	if perks.has("quiver"):
		get_tree().create_timer(QUIVER_TURN + 0.05, false).timeout.connect(func():
			Game._teach("quiver", "SHADOW QUIVER: knives fly back, cutting again!"))


const VOLLEY_CONE := 44.0   # v604: degrees across the knives' cone at a pack

## Version 683 (12-critic review of 662, fix 6: "give Volley the Meteor's three beats: a 0.3 s
## readable pose, knives fanned round the Rogue; one impact frame with a pause where all six
## bodies fly inside the frame; a floor mark lasting 1 s"; it was "~1 s of ordinary knife hits,
## no bodies thrown"). In the wind-up her twelve knives fan out round her, each pointed at a
## skeleton she has marked with a thin line on the floor and a ring under it; on the release
## every knife flies at its mark and all of them land in the same instant (one freeze for all),
## each skeleton thrown up and back a set distance so it lands in the picture; where each was
## struck a star of knife cuts stays in the floor. With nobody near, the fan is a ring.
const VOLLEY_KNIVES := 12
const VOLLEY_REACH := 8.5      # metres: who the fan marks
const VOLLEY_MARKS := 8        # at most this many skeletons marked
const VOLLEY_STRIKE_T := 0.09  # game seconds from the release to every knife landing
const VOLLEY_TOSS := 1.7       # metres a struck skeleton is thrown back
const VOLLEY_POSE_AT := 0.32   # the Throw drawn back
const FAN_R := 0.95            # metres from her middle to each knife in the fan
const FAN_STEEL := Color(0.85, 0.93, 1.0)
var _fan: Node3D
var _fan_marks: Array = []     # the skeleton each knife is for (null: none)
var _fan_lines: Array = []     # the floor lines and rings to the marks
var _tossed := {}              # skeletons this cast has thrown already
static var _line_box: BoxMesh


## The skeletons the fan marks: those with a clear throw first, nearest first.
func _volley_marks() -> Array:
	var near: Array = []
	for a: Actor in Actor.all:
		if a.team != Team.UNDEAD or not a.can_be_hit() or a.dead:
			continue
		var to := a.global_position - global_position
		to.y = 0.0
		if to.length() < VOLLEY_REACH:
			near.append(a)
	near.sort_custom(func(x: Actor, y: Actor): return x.global_position.distance_squared_to(global_position) < y.global_position.distance_squared_to(global_position))
	var clear: Array = []
	var hidden: Array = []
	for a: Actor in near:
		if Room.current == null or Room.current.clear_shot(center(), a.center()):
			clear.append(a)
		else:
			hidden.append(a)
	return (clear + hidden).slice(0, VOLLEY_MARKS)


func _fan_out() -> void:
	_fan_drop(false)
	if Room.current == null:
		return
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	var marks := _volley_marks()
	var dirs: Array = []
	_fan_marks.clear()
	if marks.is_empty():
		for i in VOLLEY_KNIVES:
			dirs.append(fwd.rotated(Vector3.UP, TAU * i / VOLLEY_KNIVES))
			_fan_marks.append(null)
	else:
		# the knives shared round the marks (nearest first), each mark's knives side by side
		var per: Array = []
		per.resize(marks.size())
		per.fill(0)
		for i in VOLLEY_KNIVES:
			per[i % marks.size()] += 1
		for j in marks.size():
			var to: Vector3 = (marks[j] as Actor).global_position - global_position
			to.y = 0.0
			var base := to.normalized() if to.length_squared() > 0.01 else fwd
			for k in per[j]:
				dirs.append(base.rotated(Vector3.UP, (k - (per[j] - 1) * 0.5) * deg_to_rad(9.0)))
				_fan_marks.append(marks[j])
			_fan_lines.append_array(_mark_line(marks[j] as Actor))
	_fan = Node3D.new()
	Room.current.add_child(_fan)
	_fan.global_position = Vector3(global_position.x, global_position.y + 1.05, global_position.z)
	var mesh := Projectile.knife_mesh()
	for i in dirs.size():
		var d: Vector3 = dirs[i]
		var k := MeshInstance3D.new()
		k.mesh = mesh
		k.set_surface_override_material(0, Projectile._knife_mats[0])
		k.set_surface_override_material(1, Projectile._knife_mats[1])
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fan.add_child(k)
		k.position = d * 0.2
		k.basis = Basis.looking_at(d + Vector3.UP * 0.12, Vector3.UP)
		k.scale = Vector3.ONE * 0.5
		# (real time: the wind-up runs in slow motion) they spread out of her hand into the fan
		var tw := k.create_tween().set_ignore_time_scale(true).set_parallel(true)
		tw.tween_property(k, "position", d * FAN_R, WINDUP * 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(k, "scale", Vector3.ONE * 2.3, WINDUP * 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.glints(_fan.global_position, FAN_STEEL, 8)


## A thin line of cold light on the floor from the Rogue to a marked skeleton, and a ring
## under it: where the knives will go (the Meteor's target ring, the Volley's way).
func _mark_line(a: Actor) -> Array:
	var span := a.global_position - global_position
	span.y = 0.0
	var dist := span.length() - a.radius
	if dist < 0.6:
		return []
	var dir := span.normalized()
	var line := MeshInstance3D.new()
	if _line_box == null:
		_line_box = BoxMesh.new()
		_line_box.size = Vector3.ONE
	line.mesh = _line_box
	var m := U.unlit(Color(FAN_STEEL.r, FAN_STEEL.g, FAN_STEEL.b, 0.0)).duplicate() as StandardMaterial3D
	m.render_priority = 2
	line.material_override = m
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Room.current.add_child(line)
	var from := global_position + dir * 0.45
	var mid := from + dir * (dist - 0.45) * 0.5
	mid.y = 0.13
	line.look_at_from_position(mid, mid + dir, Vector3.UP)
	line.scale = Vector3(0.07, 0.01, maxf(dist - 0.45, 0.1))
	var rm := U.unlit(Color(FAN_STEEL.r, FAN_STEEL.g, FAN_STEEL.b, 0.0), U.ring()).duplicate() as StandardMaterial3D
	rm.render_priority = 2
	var ring := U.floor_quad(Room.current, Vector2(1.0, 1.0), rm, Vector3(a.global_position.x, 0.12, a.global_position.z))
	ring.scale = Vector3.ONE * (a.radius * 2.0 + 0.9) * 1.4
	var tw := line.create_tween().set_ignore_time_scale(true).set_parallel(true)
	tw.tween_property(m, "albedo_color:a", 0.85, WINDUP * 0.6)
	tw.tween_property(rm, "albedo_color:a", 0.95, WINDUP * 0.6)
	tw.tween_property(ring, "scale", Vector3.ONE * (a.radius * 2.0 + 0.9), WINDUP * 0.8)
	return [line, ring]


## The fan's knives fly: each at its mark, timed so that all of them land in the same instant.
## Returns false when there was no fan (the wind-up was cut short): the old first ring flies.
func _volley_strike() -> bool:
	if _fan == null or not is_instance_valid(_fan):
		return false
	var col := bolt_color.lerp(Color(0.9, 0.95, 1.0), 0.45)
	var kids := _fan.get_children()
	for i in kids.size():
		var k := kids[i] as Node3D
		var from := k.global_position
		var aim := -k.global_basis.z
		aim.y = 0.0
		var speed := 60.0
		var m = _fan_marks[i] if i < _fan_marks.size() else null
		if m != null and is_instance_valid(m) and not (m as Actor).dead:
			var to: Vector3 = (m as Actor).global_position - from
			to.y = 0.0
			if to.length() > 0.05:
				aim = to.normalized()
				speed = clampf(to.length() / VOLLEY_STRIKE_T, 30.0, 140.0)
		var p := Projectile.fire(Team.HERO, Vector3(from.x, global_position.y + 1.1, from.z), aim, damage * 1.4 * Game.chain, speed, col, bolt_size, "Shot", "volley")
		p.pierce = pierce + 1
		p.stick = true
		p.push = 0.0   # (the throw is the strike's own: _toss, once a skeleton)
		p.recall_after(QUIVER_TURN if perks.has("quiver") else 0.0)
	Sfx.play("shoot", 1.0, 0.9)
	Fx.shockwave(global_position, Color(0.85, 0.93, 1.0), 2.6, 0.28)
	_fan_drop(true)
	return true


## The fan is gone: its knives are in flight (`thrown`), or the cast was lost. The lines on the
## floor flash as the knives run along them and fade out over a second, scored into the floor.
func _fan_drop(thrown: bool) -> void:
	if _fan != null and is_instance_valid(_fan):
		_fan.queue_free()
	_fan = null
	for n in _fan_lines:
		if not is_instance_valid(n):
			continue
		var mat := (n as MeshInstance3D).material_override as StandardMaterial3D
		if not thrown or mat == null:
			n.queue_free()
			continue
		mat.albedo_color = Color(1, 1, 1, 0.95)
		var tw := (n as Node).create_tween()
		tw.tween_property(mat, "albedo_color", Color(0.1, 0.08, 0.14, 0.7), 0.25)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.85)
		tw.tween_callback(n.queue_free)
	_fan_lines.clear()


## v683: a special throws a skeleton `dist` metres (before walls) up in an arc, so every body
## it throws lands inside the picture: knockback slows at 40 m/s each second (actor.gd), so a
## throw of d metres starts at sqrt(80 d) m/s. It replaces the shove the blow itself gave (the
## blow's shove times SHOVE times PAYOFF_PUSH threw skeletons 10-30 m, out of the picture).
func _toss(a: Actor, dir: Vector3, dist: float, height: float) -> void:
	if a == null or not is_instance_valid(a) or a.dead or not a is Enemy or (a as Enemy).is_boss:
		return
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = -global_basis.z
		dir.y = 0.0
	var e := a as Enemy
	e.knockback = dir.normalized() * sqrt(80.0 * dist * clampf(e.knockback_scale, 0.55, 1.0))
	e.thrown(height)

## v595: the skeletons a volley can reach, nearest first, one per direction (each at least
## 35 degrees from the ones before), at most 6.
func _volley_foes() -> Array:
	var near: Array = []
	for a: Actor in Actor.all:
		if a.team != Team.UNDEAD or not a.can_be_hit() or a.dead:
			continue
		var to := a.global_position - global_position
		to.y = 0.0
		if to.length() < 11.0 and to.length() > 0.5:
			near.append(a.global_position)
	near.sort_custom(func(x: Vector3, y: Vector3): return x.distance_squared_to(global_position) < y.distance_squared_to(global_position))
	var out: Array = []
	for p: Vector3 in near:
		var dp := p - global_position
		dp.y = 0.0
		var apart := true
		for q: Vector3 in out:
			var dq := q - global_position
			dq.y = 0.0
			if absf(dp.signed_angle_to(dq, Vector3.UP)) < deg_to_rad(35.0):
				apart = false
				break
		if apart:
			out.append(p)
			if out.size() >= 6:
				break
	return out


## v595: a knife whose path passes within 18 degrees of a skeleton flies straight at it.
func _volley_snap(d: Vector3, foes: Array) -> Vector3:
	var best := deg_to_rad(18.0)
	var out := d
	for p: Vector3 in foes:
		var to := p - global_position
		to.y = 0.0
		var ang := absf(d.signed_angle_to(to, Vector3.UP))
		if ang < best:
			best = ang
			out = to.normalized()
	return out


const SHIELD_GHOST_SIZE := 2.6   # metres across (v406 was about 4.4)


func _shield_slam() -> void:
	visual.attack()
	# Version 436 (re-review of v428, fix 7: "a real slam shockwave instead of the shield
	# disc"): no great shield in the sky; the Knight hops and drives the shield into the
	# floor, and the shockwave is a crisp ring with dust thrown out along the ground and
	# chunks of floor flung up (_slam).
	# (v612: the hop is the wind-up's rise now; the Knight comes down from it in a blink)
	if visual and visual.position.y > 0.05:
		var dn := visual.create_tween()
		dn.tween_property(visual, "position:y", 0.0, 0.06).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	else:
		_hop()
	# (Version 663, re-review of 662: "the Slam close-up is so tight the thrown pack leaves
	# the frame by 0.6 s": the camera eases back instead, like the other specials)
	Game.finisher(global_position, 0.35, 0.3, Color(1, 0.95, 0.7), 0.12, false)
	Game.camera_wide(0.9, 0.32)
	_invulnerable = maxf(_invulnerable, 1.2)
	_slam(slam_reach, 3.0, 14.0)
	# (766 review fix 4: the impact frame: his own shields stand up round the whole reach at
	# once, so a still shows where the blow landed; the rings above race out from small)
	SlamStamp.shields(global_position, slam_reach, _held_shield(), hero_col)
	if perks.has("aftershock"):
		# Aftershock (version 308): the floor answers a second later with a bigger slam,
		# reaching the skeletons the first one threw back.
		Fx.slam_wave(global_position, AFTERSHOCK_COL, slam_reach * AFTERSHOCK_REACH, 0.7)
		get_tree().create_timer(AFTERSHOCK_DELAY, false).timeout.connect(func():
			if dead or Game.state != Game.State.PLAYING:
				return
			visual.attack()
			Game.shake(0.3)
			Sfx.play("boom", 0.55, 0.8)
			_slam(slam_reach * AFTERSHOCK_REACH, 2.0, 9.0, 0.6)
			Game._teach("aftershock", "AFTERSHOCK: Shield Slam hits a second time!"))


## Round-6 fix 3: the white-gold of the Chain Slam's blow (see _chain_slam).
const SLAM_CORE := Color(1.0, 0.86, 0.42)

## The Chain Warden's special, Chain Slam (v729): a chain hooks every skeleton within
## SLAM_GRAB (the nearest SLAM_MAX), all are dragged into one heap in front of her in
## SLAM_DRAG seconds, and the chain comes down on the heap. Bosses are hooked and hit but
## not dragged. Iron Cage: the ones left standing stay chained in place.
func _chain_slam() -> void:
	var fwd := -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	var spot := global_position + fwd * 2.0
	if Room.current and not Room.current.clear_shot(global_position, spot):
		spot = global_position + fwd * 0.9
	var near: Array = []
	for a: Actor in Actor.all:
		if a.team == Team.UNDEAD and a.can_be_hit():
			var dd := a.global_position.distance_to(global_position)
			if dd < SLAM_GRAB + a.body_r():
				near.append([dd, a])
	near.sort_custom(func(x, y): return x[0] < y[0])
	near = near.slice(0, SLAM_MAX)
	_invulnerable = maxf(_invulnerable, SLAM_DRAG + 0.5)
	Sfx.play("dash", 0.8, 0.7)
	var i := 0
	for n in near:
		var a: Actor = n[1]
		ChainLash.hook(self, a, hero_col, SLAM_DRAG)
		if a is Enemy and not (a as Enemy).is_boss:
			(a as Enemy).stagger(SLAM_DRAG + 0.2)
			# into a small ring round the spot, so the heap is a heap and not one point
			var to := spot + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.5 + 0.18 * i)
			var tw := a.create_tween()
			tw.tween_property(a, "global_position", Vector3(to.x, a.global_position.y, to.z), SLAM_DRAG).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.06)
			i += 1
	get_tree().create_timer(SLAM_DRAG + 0.08, false).timeout.connect(func():
		if dead or Game.state != Game.State.PLAYING:
			return
		if visual:
			visual.play_named("1H_Melee_Attack_Chop")
		ChainLash.lash(self, fwd, 2.0, hero_col, 1.6, 1.4, chain_end)
		Game.shake(0.35)
		Sfx.play("boom", 0.7, 0.9)
		# Round-6 fix 3 ("Hollis's Chain Slam is teal on a teal floor (floor 6) and turns into
		# grey mush with bodies; you cannot read the hit"): the blow lands white-gold, a hot core
		# on any floor: the chain ring, the cracks and the flash burn white-gold, with only a
		# thin ring of her teal racing out round it.
		Fx.shockwave(spot, Color(1.0, 0.97, 0.88), SLAM_HIT_R * 1.05, 0.32)
		Fx.shockwave(spot, hero_col, SLAM_HIT_R * 0.8, 0.45)
		SlamStamp.chain(spot, SLAM_HIT_R, SLAM_CORE)   # (766 review fix 4: the impact frame, a ring of chain at the true reach)
		Fx.dust_ring(spot, Color(0.78, 0.72, 0.66, 0.75), SLAM_HIT_R * 0.9)
		Fx.floor_cracks(spot, SLAM_CORE, SLAM_HIT_R * 0.65, 4.0)
		Fx.impact(spot + Vector3.UP * 0.8, SLAM_CORE.lerp(Color.WHITE, 0.35), 2.6)
		Fx.hit_star(spot + Vector3.UP * 0.9, 1.4)
		_debris(spot, false)
		for a: Actor in Actor.all.duplicate():
			if a.team != Team.UNDEAD or not a.can_be_hit():
				continue
			var hooked := false
			for n in near:
				if n[1] == a:
					hooked = true
			if hooked or a.global_position.distance_to(spot) < SLAM_HIT_R + a.body_r():
				# Iron Cage (hard-pass fix 2: "chains the heap in place", yet the blow threw the
				# heap apart before the hold began): with it the heap takes the blow where it
				# lies, no push and no throw, and the ones left standing stay chained there.
				var caged := perks.has("cage") and a is Enemy and not (a as Enemy).is_boss
				_special_hit(a, damage * 3.0, spot, 0.0 if caged else 12.0, 1.0, not caged)
				if perks.has("cage") and not a.dead and a is Enemy:
					(a as Enemy).stagger(CAGE_TIME)
					Fx.magic(a.center(), hero_col, 8)
		if perks.has("cage"):
			Game._teach("cage", "IRON CAGE: the heap stays chained!"))


## The shield the Knight carries (any look's), or null.
func _held_shield() -> MeshInstance3D:
	if visual == null:
		return null
	for n in visual.find_children("*Shield*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null:
			return n
	return null


## Version 406 (fix 6): a great shield, the Knight's own, comes down from the sky and drives
## its point into the floor behind the Knight, then sinks.
## Version 411: the re-review called the v406 shield (flat unlit plates) a road sign covering a
## third of the screen. Now it is a big copy of the shield the Knight really carries (lit, real
## depth, any look's shield), about a third smaller.
func _shield_ghost() -> void:
	if Room.current == null or visual == null:
		return
	var src := _held_shield()
	if src == null:
		return
	var root := Node3D.new()
	Room.current.add_child(root)
	root.global_position = global_position + Vector3(0, 3.6, -2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	for i in src.mesh.get_surface_count():
		mi.set_surface_override_material(i, src.get_active_material(i))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the thinnest side of the shield's box is its depth: turn it to face the camera
	var ab := src.mesh.get_aabb()
	var s := ab.size
	var b := Basis()
	if s.x <= s.y and s.x <= s.z:
		b = Basis(Vector3.UP, -PI * 0.5)
	elif s.y <= s.x and s.y <= s.z:
		b = Basis(Vector3.RIGHT, PI * 0.5)
	var k := SHIELD_GHOST_SIZE / maxf(s.x, maxf(s.y, s.z))
	b = b.scaled(Vector3.ONE * k)
	mi.transform = Transform3D(b, -(b * ab.get_center()))
	root.add_child(mi)
	root.scale = Vector3.ONE * 0.7
	var tw := root.create_tween()
	tw.set_parallel(true)
	# (it stands behind the Knight, leaning back to face the camera)
	tw.tween_property(root, "global_position", global_position + Vector3(0, SHIELD_GHOST_SIZE * 0.5, -2.0), 0.12).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "rotation", Vector3(-0.75, 0, 0), 0.12)
	tw.tween_property(root, "scale", Vector3.ONE, 0.12)
	tw.set_parallel(false)
	tw.tween_interval(0.32)
	tw.tween_property(root, "global_position", global_position + Vector3(0, -SHIELD_GHOST_SIZE, -2.0), 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)


## Version 436: the Knight jumps a little and comes down hard (the model only, the body
## stays where it is).
func _hop() -> void:
	if visual == null:
		return
	var tw := visual.create_tween()
	tw.tween_property(visual, "position:y", 0.7, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(visual, "position:y", 0.0, 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## A solid colour no light changes (v406: the shield and the meteor's chunks).
static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _slam(reach: float, mult: float, push: float, share := 1.0) -> void:
	# Version 386 (visual review of v383, fix 5): a thick wave in the hero's colour, a pop of
	# light, a quick tint over the screen and cracks torn in the floor (a thin see-through
	# ring before, which no picture of the fight could find).
	# Version 436: the thick wave read as a yellow haze over the room: now a crisp white ring
	# racing out with one in the hero's colour behind it, dust thrown flat along the ground
	# and chunks of floor flung up, over the cracks.
	Fx.shockwave(global_position, Color(1.0, 0.97, 0.88), reach * 1.05, 0.32)
	Fx.shockwave(global_position, bolt_color, reach * 0.8, 0.45)
	Fx.dust_ring(global_position, Color(0.78, 0.72, 0.66, 0.75), reach * 0.9)
	Fx.floor_cracks(global_position, bolt_color, minf(reach * 0.65, 2.8), 4.0)   # (v467, fix 8: a lasting mark, was 1.5 s)
	Fx.impact(center(), bolt_color.lerp(Color.WHITE, 0.35), 2.2)
	_debris(global_position, false)
	for a: Actor in Actor.all.duplicate():
		if a.team != Team.UNDEAD or not a.can_be_hit():
			continue
		if a.global_position.distance_to(global_position) < reach + a.body_r():
			_special_hit(a, damage * mult, global_position, push, share)
			if not a.dead and a is Enemy:
				(a as Enemy).chill(2.5)


## Version 640 (12-critic review of 633, fix 1: "Meteor's boulders hang above the pack from
## 1.3 s to past 2.6 s while skeletons keep hitting the Mage; the landing comes about 3 s
## after the cast"; "its target rings use the enemy red-orange"; "one big rock lands on the
## pack within 0.5 s of release, with a crater, bodies thrown and a camera punch"): one great
## rock burning in the Mage's own violet drops on the biggest pack BIG_WARN + BIG_FALL
## (0.44 s) after the release, onto a violet target that is there from the first frame. It
## blows a crater, throws the pack, and bursts: its burning shards fly on to the next packs
## (one per further meteor), so the whole cast is over in about a second.
func _meteors() -> void:
	# v467 (review of 456, fix 8, "specials aim at groups"): each meteor falls on the middle of
	# the biggest pack not yet hit (it used to fall on the nearest skeletons one by one, so a
	# meteor often hit one skeleton beside a crowd it missed).
	var spots: Array[Vector3] = []
	for i in meteor_count:
		var spot = _pack_spot(spots, 2.6)
		if spot == null:
			break
		# v472 (review of 469, fix 3): onto the skeleton nearest the middle of the pack (the middle
		# itself was sometimes a pillar between two skeletons, and the rock landed on its top)
		spots.append(_nearest_foe(spot))
	if spots.is_empty():
		# (v484, review of 479 fix 5: nobody within 11 m fell back to "3 m in front", often a
		# pillar's top; now the nearest skeleton anywhere, and in front only in an empty room)
		var nf := _nearest_foe(global_position)
		if nf == global_position:
			# (skeletons still rising out of the floor count too: the rock waits for them)
			var bd := INF
			for a: Actor in Actor.all:
				if a.team == Team.UNDEAD and not a.dead and a.global_position.distance_to(global_position) < bd:
					bd = a.global_position.distance_to(global_position)
					nf = a.global_position
		spots.append(nf if nf != global_position else global_position - basis.z * 3.0)
	for i in spots.size():
		spots[i].y = 0.0
	# Version 663 (re-review of 662: "the Meteor's rock lands on the Mage and covers half of
	# her"): a pack hugging her is hit from a step away, on its far side (the great rock still
	# reaches round her, BIG_R).
	var off := spots[0] - global_position
	off.y = 0.0
	if off.length() < METEOR_GAP:
		var dir := off.normalized() if off.length() > 0.3 else Vector3(0, 0, 1)
		spots[0] = Vector3(global_position.x, 0.0, global_position.z) + dir * METEOR_GAP
	# (the shards: the other packs; with one pack only, they rain round its edge)
	var rest: Array[Vector3] = spots.slice(1)
	var ring := 0
	while rest.size() < meteor_count - 1:
		var ang := TAU * ring / float(meteor_count - 1) + 0.4
		rest.append(spots[0] + Vector3(cos(ang), 0.0, sin(ang)) * (BIG_R + 0.6))
		ring += 1
	_meteor(spots[0], rest)


func _nearest_foe(at: Vector3) -> Vector3:
	var best := at
	var bd := INF
	for a: Actor in Actor.all:
		if a.team == Team.UNDEAD and a.can_be_hit():
			var d := a.global_position.distance_to(at)
			if d < bd:
				bd = d
				best = a.global_position
	return best


## v467 (fix 8): the middle of the biggest pack of skeletons in reach (within 11 m; a boss
## counts as three), away from the spots in `taken`; null when nobody is left to aim at.
func _pack_spot(taken: Array[Vector3], spread: float):
	var foes := Actor.all.filter(func(a: Actor): return a.team == Team.UNDEAD and a.can_be_hit() \
		and a.global_position.distance_to(global_position) < 11.0)
	var best = null
	var best_score := 0.0
	for a: Actor in foes:
		var far := true
		for t in taken:
			if a.global_position.distance_to(t) < spread:
				far = false
		if not far:
			continue
		var sum := Vector3.ZERO
		var weight := 0.0
		for b: Actor in foes:
			if b.global_position.distance_to(a.global_position) < spread:
				var w := 3.0 if (b is Enemy and (b as Enemy).is_boss) else 1.0
				sum += b.global_position * w
				weight += w
		# (a pack a little nearer wins a tie: it is on screen and in front of the hero)
		var score := weight - a.global_position.distance_to(global_position) * 0.02
		if best == null or score > best_score:
			best_score = score
			best = sum / weight
	return best


## Version 378 (visual review of 375, fix 3): a meteor looked like two flat orange balls
## dropping straight down. Now a dark, faceted rock glowing like an ember falls at a slant
## out of the back of the room inside a burning flame, trailing fire. Its shadow grows on the
## floor under a thin warning ring while it falls, and where it lands it leaves a short
## scorch with sparks, dust and the old shockwave.
# v393 (review v388 fix 6, "a real meteor rock"): it fell from 10 m up at the back of the
# room, above the top of the screen, so it was on screen for a frame or two and the move
# read as an orange disc. Now it comes in from just above the screen at a steeper slant,
# bigger, and takes a little longer, so you watch the rock come down.
const METEOR_FALL := 0.62
const METEOR_WARN := 0.3   # v453: the shadow spreads this long before the rock appears
const METEOR_FROM := Vector3(-1.6, 5.6, -1.4)   # where it falls from, seen from the landing spot
## v640: the great rock: its warning, its fall (0.44 s from the release to the landing), what
## it hits, how big it is; and its shards: what each hits, how long each flies, and when.
## v696 (12-critic review of 686, fix 3: "the Meteor's first rock lands 1.3 s after the tap";
## "the first meteor lands by 0.5 s"): a shorter warning and a faster fall (0.1 and 0.34 before).
const BIG_WARN := 0.06
const METEOR_GAP := 2.3   # v663: the great rock lands at least this far from the Mage
const BIG_FALL := 0.18   # (v723, review of 708 fix 4: 0.24; the rock is down by 0.4 s after the release)
const BIG_R := 3.3
const BIG_SIZE := 2.5
const SHARD_R := 1.9
const SHARD_FLY := 0.34
const SHARD_GAP := 0.08
## v640: the Mage's violet fire (her ring colour), for the rock's veins, the target and the flame.
const ARCANE := Color(0.72, 0.46, 1.0)
const ARCANE_HOT := Color(0.97, 0.9, 1.0)
## Round-6 fix 3: the Meteor's craters and burning ground burn ember-gold (pink is for danger only).
const EMBER_GOLD := Color(1.0, 0.6, 0.16)
static var _meteor_mesh: Mesh
static var _meteor_glow: ShaderMaterial
static var _arcane_flame: ShaderMaterial

const MOLTEN_SHADER := """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform vec3 lava_a = vec3(1.0, 0.36, 0.04);
uniform vec3 lava_b = vec3(1.0, 0.86, 0.5);
uniform vec3 crust_a = vec3(0.12, 0.06, 0.04);
uniform vec3 crust_b = vec3(0.46, 0.27, 0.18);
varying vec3 opos;
void vertex() { opos = VERTEX; }
vec3 h3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}
float cracks(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		float d = length(g + h3(i + g) - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(fn, VIEW) < 0.0) { fn = -fn; }
	float lit = clamp(dot(fn, normalize(vec3(-0.4, 0.8, 0.45))), 0.0, 1.0);
	float rim = 1.0 - clamp(dot(fn, normalize(VIEW)), 0.0, 1.0);
	float vein = 1.0 - smoothstep(0.03, 0.12, cracks(opos * 3.4 + vec3(0.0, opos.x * 1.3, 0.0)));
	vec3 crust = mix(crust_a, crust_b, lit);
	vec3 lava = mix(lava_a, lava_b, vein * 0.7);
	float heat = max(vein, smoothstep(0.5, 0.85, rim));
	ALBEDO = mix(crust, lava, heat);
}
"""

## A lumpy rock: a sphere pushed in and out by a few big bumps, the same bump for the
## same point so the faces stay closed.
static func _molten_rock_mesh() -> Mesh:
	var sm := SphereMesh.new()
	sm.radius = 0.8
	sm.height = 1.45
	sm.radial_segments = 12
	sm.rings = 7
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bumps := [Vector3(0.7, 0.3, 0.6), Vector3(-0.6, 0.5, -0.2), Vector3(0.1, -0.8, 0.5), Vector3(-0.3, -0.2, -0.9), Vector3(0.5, 0.8, -0.4)]
	for i in v.size():
		var p := v[i]
		var n := p.normalized() if p.length() > 0.001 else Vector3.UP
		var k := 1.0
		for j in bumps.size():
			var b: Vector3 = (bumps[j] as Vector3).normalized()
			k += (0.16 if j % 2 == 0 else -0.12) * pow(maxf(0.0, n.dot(b)), 3.0)
		k += 0.05 * sin(p.x * 9.0 + p.y * 7.0) * cos(p.z * 8.0)
		v[i] = p * k
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func _meteor(spot: Vector3, rest: Array[Vector3] = []) -> void:
	if Room.current == null:
		return
	# Version 436 (re-review of v428, fix 7: "a shadow ring before it lands"): the rock's own
	# shadow, a hard dark disc, grows on the spot as it falls, and a bright target ring
	# closes in on it, so you see where it will hit before it does.
	# (v640: the target is the Mage's violet, never the skeletons' danger red, and as wide as
	# what the great rock hits)
	var shadow := U.floor_quad(Room.current, Vector2(1.0, 1.0), U.unlit(Color(0.04, 0.01, 0.04, 0.9), U.soft_circle()).duplicate(), spot + Vector3.UP * 0.14)   # (over the ring's fill)
	var warn := U.floor_quad(Room.current, Vector2(BIG_R * 2.0, BIG_R * 2.0), U.unlit(Color(ARCANE.r, ARCANE.g, ARCANE.b, 1.0), U.ring()).duplicate(), spot + Vector3.UP * 0.12)
	var fill := U.floor_quad(Room.current, Vector2(BIG_R * 2.0, BIG_R * 2.0), U.unlit(Color(ARCANE.r, ARCANE.g, ARCANE.b, 0.26), U.soft_circle()).duplicate(), spot + Vector3.UP * 0.11)
	var rock := Node3D.new()
	Room.current.add_child(rock)
	if _meteor_mesh == null:
		_meteor_mesh = _molten_rock_mesh()
	var body := MeshInstance3D.new()
	body.mesh = _meteor_mesh
	# (v663: smaller the nearer the Mage it lands, so it never hides her; full size 3.6 m away)
	var near := Vector2(spot.x - global_position.x, spot.z - global_position.z).length()
	var size := BIG_SIZE * clampf(near / 3.6, 0.62, 1.0)
	body.scale = Vector3(1.0, 0.82, 1.18) * size   # (a lump, not a ball; v640: one great rock, 1.4 before)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rock.add_child(body)
	# Version 546 (review of 539, fix 4, "the Meteor is a flat black lump"): molten rock. Dark
	# crust plates split by glowing veins, burning white-hot at its edges, on a lumpy rock.
	# (v640: the veins burn the Mage's violet, white at their hottest)
	body.material_override = _arcane_rock()
	if Game._high_graphics:
		var glow := OmniLight3D.new()
		glow.light_color = ARCANE
		glow.light_energy = 3.4
		glow.omni_range = 6.0
		glow.shadow_enabled = false
		rock.add_child(glow)
	# (v393: the flame trails up behind the rock, the way it came, not over its face)
	# (v663: it comes in from the side away from the Mage, so its fall never crosses her)
	var from_off := METEOR_FROM
	if global_position.x < spot.x:
		from_off.x = -from_off.x
	var fl := Fx.flame(rock, Vector2(2.8, 5.0) * size / 1.4, from_off.normalized() * 0.75 * size / 1.4, false, false)
	if fl:
		fl.material_override = _arcane_fire()
	var from := spot + from_off
	rock.global_position = from
	var tw := rock.create_tween()
	var last := [0.0]
	rock.visible = false
	shadow.scale = Vector3.ONE * 0.6
	warn.scale = Vector3.ONE * 1.4   # (the ring closes onto what the rock will hit)
	tw.tween_method(func(t: float):
		if is_instance_valid(shadow) and is_instance_valid(warn):
			shadow.scale = Vector3.ONE * lerpf(0.6, 1.6, ease(t, 0.5))
			warn.scale = Vector3.ONE * lerpf(1.4, 1.2, t), 0.0, 1.0, BIG_WARN)
	tw.tween_callback(func(): rock.visible = true)
	tw.tween_method(func(t: float):
		if not is_instance_valid(rock):
			return
		rock.global_position = from.lerp(spot + Vector3.UP * 0.6, pow(t, 1.5))
		body.rotation += Vector3(0.25, 0.4, 0.1)
		shadow.scale = Vector3.ONE * lerpf(1.6, 4.2, t)
		warn.scale = Vector3.ONE * lerpf(1.2, 1.0, t)
		if t - last[0] > 0.12:
			last[0] = t
			Fx.trail(rock.global_position + Vector3.UP * 0.6, ARCANE.lerp(Color.WHITE, 0.3)), 0.0, 1.0, BIG_FALL)
	tw.tween_callback(func():
		rock.queue_free()
		warn.queue_free()
		fill.queue_free()
		shadow.queue_free()
		_rock_lands(spot, BIG_R, 4.5, true)
		# the rock bursts: its burning shards fly on to the next packs
		for i in rest.size():
			var to: Vector3 = rest[i]
			get_tree().create_timer(0.05 + SHARD_GAP * i, false).timeout.connect(func(): _shard_rock(spot, to)))


## v640: where a rock of the Meteor lands: a wave of violet fire and a cracked, burnt crater,
## everything within `reach` hit for `mult` times her damage, thrown and set burning.
func _rock_lands(spot: Vector3, reach: float, mult: float, big: bool) -> void:
	var k := reach / BIG_R
	Fx.slam_wave(spot, ARCANE.lerp(Color.WHITE, 0.15), reach + 1.0, 0.5 if big else 0.35)
	# (round-6 fix 3, "Meteor's end craters are pink-orange rings, close to the danger pink;
	# the floor looks full of enemy warnings": the violet glow under the orange fire mixed to
	# pink. The rock is the Mage's violet; where it lands burns ember-gold.)
	Fx.floor_crater(spot, EMBER_GOLD, reach + 0.3, 3.6 if big else 2.4)
	# (v532, review of 519 fix 5: on Low the grey dust hung over the room as a milky veil:
	# there it is a thin dark ring and no cloud)
	Fx.dust_ring(spot, Color(0.5, 0.42, 0.5, 0.7) if Game._high_graphics else Color(0.26, 0.2, 0.28, 0.45), reach + 0.4, (36 if big else 18) if Game._high_graphics else 12, 0.5)
	Fx.impact(spot + Vector3.UP * 0.6, ARCANE_HOT, 2.6 * k + 0.4)
	Fx.magic(spot + Vector3.UP * 0.5, ARCANE, 22 if big else 10)
	Fx.sparks(spot + Vector3.UP * 0.4, ARCANE_HOT)
	if Game._high_graphics and big:
		Fx.dust(spot, 12)
	if big:
		Game.hud.knockout(0.85, 0.1)   # (v723: it lands with the knockout frame, not a white flash)
		Sfx.play("boom", 0.8)
		Game.shake(0.5)
	else:
		Sfx.play("boom", 0.45, 1.3)
		Game.shake(0.2)
	_debris(spot)
	_scorch(spot, reach + 0.5, 4.2 if big else 2.6)   # (v514, review of 509 fix 3: the burn and its fire ring stay long enough to be seen)
	for a: Actor in Actor.all.duplicate():
		if a.team == Team.UNDEAD and a.can_be_hit() and a.global_position.distance_to(spot) < reach + a.radius:
			_special_hit(a, damage * mult, spot, 8.0 if big else 6.0, 1.0 if big else 0.6)
			if not a.dead:
				Burning.apply(a, maxf(burn_dps, 8.0), 3.0)
	if perks.has("meteors"):
		_crater(spot)


## v640: a burning shard of the great rock, thrown from where it burst onto the next pack in
## a high arc, landing with its own small blast.
func _shard_rock(from: Vector3, to: Vector3) -> void:
	if Room.current == null or dead:
		return
	var rock := Node3D.new()
	Room.current.add_child(rock)
	var body := MeshInstance3D.new()
	body.mesh = _meteor_mesh
	body.scale = Vector3(1.0, 0.82, 1.18) * 0.75
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.material_override = _arcane_rock()
	rock.add_child(body)
	var mark := U.floor_quad(Room.current, Vector2(SHARD_R * 2.0, SHARD_R * 2.0), U.unlit(Color(ARCANE.r, ARCANE.g, ARCANE.b, 0.9), U.ring()).duplicate(), to + Vector3.UP * 0.12)
	var a0 := from + Vector3.UP * 1.0
	var b0 := to + Vector3.UP * 0.4
	var h := 2.2 + a0.distance_to(b0) * 0.25
	rock.global_position = a0
	var tw := rock.create_tween()
	var last := [0.0]
	tw.tween_method(func(t: float):
		if not is_instance_valid(rock):
			return
		rock.global_position = a0.lerp(b0, t) + Vector3.UP * h * 4.0 * t * (1.0 - t)
		body.rotation += Vector3(0.35, 0.5, 0.2)
		if is_instance_valid(mark):
			mark.scale = Vector3.ONE * lerpf(1.3, 1.0, t)
		if t - last[0] > 0.2:
			last[0] = t
			Fx.trail(rock.global_position, ARCANE.lerp(Color.WHITE, 0.3)), 0.0, 1.0, SHARD_FLY)
	tw.tween_callback(func():
		rock.queue_free()
		if is_instance_valid(mark):
			mark.queue_free()
		_rock_lands(to, SHARD_R, 2.4, false))


## v640: the Meteor rock's look: dark crust split by violet veins, white-hot at the edges.
static func _arcane_rock() -> ShaderMaterial:
	if _meteor_glow == null:
		var gs := Shader.new()
		gs.code = MOLTEN_SHADER
		_meteor_glow = ShaderMaterial.new()
		_meteor_glow.shader = gs
		_meteor_glow.set_shader_parameter("lava_a", Vector3(0.62, 0.24, 1.0))
		_meteor_glow.set_shader_parameter("lava_b", Vector3(0.98, 0.9, 1.0))
		_meteor_glow.set_shader_parameter("crust_a", Vector3(0.08, 0.05, 0.1))
		_meteor_glow.set_shader_parameter("crust_b", Vector3(0.34, 0.26, 0.4))
	return _meteor_glow


## v640: the flame round the falling rock, in her violet (the fire's own orange before).
static func _arcane_fire() -> ShaderMaterial:
	if _arcane_flame == null and Fx._flame_mat != null:
		_arcane_flame = (Fx._flame_mat as ShaderMaterial).duplicate()
		_arcane_flame.set_shader_parameter("hot", ARCANE_HOT)
		_arcane_flame.set_shader_parameter("cool", Color(0.5, 0.18, 1.0))
	return _arcane_flame


## Version 406 (fix 6): chunks of the meteor's rock, glowing at one end, thrown out in
## arcs from where it lands, and gone.
static var _shard_mesh: PrismMesh
static var _slab_mesh: ArrayMesh
static var _deb_mats := {}

func _debris(spot: Vector3, hot_rock := true) -> void:
	if Room.current == null:
		return
	# (v406 critic: small dark chunks read as dirt specks on brown floors: twice the size,
	# lighter grey stone, half of each glowing hot, and a dark edge round every chunk)
	# (v411 re-review: the light stone read as beige sugar cubes: dark basalt now, split by a
	# glowing seam and a hot corner, so it reads as burning rock on any floor)
	# v437 (12-critic review fix 6, "each special its own impact"): the slam and the meteor
	# threw the same dark cubes with a glowing seam, read as cardboard boxes. A meteor now
	# throws spinning shards of molten rock (white-hot inside, a dark edge), a slam flat slabs
	# of pale grey floor stone, and each lands differently (see the arcs below).
	if _shard_mesh == null:
		_shard_mesh = PrismMesh.new()
		_shard_mesh.size = Vector3(1.0, 1.0, 1.0)
		# v604 (review of 598, fix 6: "the Slam's rocks are flat pink boxes with black
		# outlines"): torn-up lumps of dark floor stone, each a broken rock with flat faces,
		# a thin dark edge, not pale boxes (pale grey went pink under the warm room light).
		_slab_mesh = _rock_chunk_mesh()
		_deb_mats = {
			"molten": U.mat(Color(0.95, 0.34, 0.07), 0.55, 1.1),   # (lit, so each face of a shard shades: flat unlit read as cut paper)
			"core": _flat(Color(1.0, 0.92, 0.6)),
			"slab": U.mat(Color(0.3, 0.28, 0.27), 0.9),
			"ink": _flat(Color(0.05, 0.03, 0.03)),
		}
		(_deb_mats.ink as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_FRONT
	for i in 10:
		var ch := Node3D.new()
		Room.current.add_child(ch)
		var s := randf_range(0.3, 0.5) if hot_rock else randf_range(0.44, 0.66)   # (a blind critic found the slam's slabs sparse and weak)
		var mesh: Mesh = _shard_mesh if hot_rock else _slab_mesh
		for layer in [["ink", 1.22 if hot_rock else 1.1], ["molten" if hot_rock else "slab", 1.0]]:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = _deb_mats[layer[0]]
			mi.scale = Vector3(s, s * (1.5 if hot_rock else 0.62), s * (0.7 if hot_rock else 0.85)) * float(layer[1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.add_child(mi)
		if hot_rock:   # the white-hot heart of each shard
			var c := MeshInstance3D.new()
			c.mesh = _shard_mesh
			c.material_override = _deb_mats.core
			c.scale = Vector3(s, s * 1.5, s * 0.7) * 0.5
			c.position = Vector3(0, -s * 0.2, s * 0.2)
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.add_child(c)
		ch.global_position = spot + Vector3.UP * 0.5
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + randf() * 0.6) / 10.0)
		var to := spot + dir * randf_range(2.2, 3.6)
		var spin := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var tw := ch.create_tween()
		tw.tween_method(func(t: float):
			if not is_instance_valid(ch):
				return
			var p := (spot + Vector3.UP * 0.5).lerp(to, t)
			p.y = 0.15 + 0.35 * (1.0 - t) + (2.0 if hot_rock else 0.75) * sin(t * PI)   # (v437: shards fly high, slabs skid low)
			ch.global_position = p
			ch.rotation = spin * t, 0.0, 1.0, 0.42)
		tw.tween_property(ch, "scale", Vector3(0.01, 0.01, 0.01), 0.35).set_delay(0.25)
		tw.tween_callback(ch.queue_free)


## v604: a broken lump of stone, about 1 m across: a squashed ball of 7 sides by 4 rings,
## each corner pushed in or out, every face flat.
static func _rock_chunk_mesh() -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 7
	sm.rings = 4
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var k := 1.0 + 0.22 * sin(p.x * 13.0 + p.z * 7.0) * cos(p.y * 11.0 + p.x * 5.0)
		v[i] = Vector3(p.x * k, p.y * k * (0.75 if p.y < 0.0 else 1.0), p.z * k)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for j in idx:
		st.add_vertex(v[j])
	st.generate_normals()
	return st.commit()


## A dark burn mark on the floor that fades away (a meteor's landing).
func _scorch(spot: Vector3, size: float, life: float) -> void:
	if Room.current == null:
		return
	var mark := U.floor_quad(Room.current, Vector2(size, size) * 1.9, U.unlit(Color(0.06, 0.02, 0.01, 1.0), U.soft_circle()).duplicate(), spot + Vector3.UP * 0.1)
	var mat := mark.material_override as StandardMaterial3D
	var tw := mark.create_tween()
	tw.tween_interval(life * 0.5)
	tw.tween_property(mat, "albedo_color:a", 0.0, life * 0.5)
	tw.tween_callback(mark.queue_free)
	# the ground still glowing like an ember inside the burn, cooling from yellow to red
	var ember := U.floor_quad(Room.current, Vector2(size, size), U.unlit(Color(1.0, 0.75, 0.25, 1.0), U.soft_circle()).duplicate(), spot + Vector3.UP * 0.12)
	var em := ember.material_override as StandardMaterial3D
	em.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var te := ember.create_tween()
	te.tween_property(em, "albedo_color", Color(0.75, 0.34, 0.02, 0.0), life * 0.85)   # (round-6 fix 3: cools to orange, not red-pink)
	te.tween_callback(ember.queue_free)
	# v514 (review of 509, fix 3): a ring of fire burns round the crater's edge a while, so
	# where a meteor landed reads in any still after it
	var rim := U.floor_quad(Room.current, Vector2(size, size) * 1.25, U.unlit(Color(EMBER_GOLD, 0.8), U.ring()).duplicate(), spot + Vector3.UP * 0.13)
	var rm := rim.material_override as StandardMaterial3D
	rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tr := rim.create_tween()
	tr.tween_interval(life * 0.55)
	tr.tween_property(rm, "albedo_color", Color(0.7, 0.32, 0.02, 0.0), life * 0.45)
	tr.tween_callback(rim.queue_free)
	# a flash of fire rushing out over the floor where it struck
	var flash := U.floor_quad(Room.current, Vector2(size, size), U.unlit(Color(1.0, 0.6, 0.15, 1.0), U.ring()).duplicate(), spot + Vector3.UP * 0.14)
	var fm := flash.material_override as StandardMaterial3D
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash.scale = Vector3.ONE * 0.4
	var tf := flash.create_tween().set_parallel()
	tf.tween_property(flash, "scale", Vector3.ONE * 1.5, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tf.tween_property(fm, "albedo_color:a", 0.0, 0.35).set_ease(Tween.EASE_IN)
	tf.chain().tween_callback(flash.queue_free)


## Meteor Storm (version 308): a scorched crater where the meteor struck, burning for a while.
func _crater(spot: Vector3) -> void:
	if Room.current == null:
		return
	FirePatch.spawn_hero(spot, CRATER_R, CRATER_TIME, maxf(burn_dps, 8.0 + 0.4 * damage))
	var scorch := U.floor_quad(Room.current, Vector2(CRATER_R * 2.6, CRATER_R * 2.6), U.unlit(Color(0.1, 0.05, 0.03, 0.7), U.soft_circle()).duplicate(), spot + Vector3.UP * 0.02)
	var mat := scorch.material_override as StandardMaterial3D
	var tw := scorch.create_tween()
	tw.tween_interval(CRATER_TIME - 0.8)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.8)
	tw.tween_callback(scorch.queue_free)
	Game._teach("meteors", "METEOR STORM: meteors leave burning craters!")


## Version 378 (visual review of 375, fix 3): Whirlwind showed only the Barbarian turning,
## with a few sparks. Now a storm of wind blades sweeps round him on the floor while he
## spins, out to the edge of what it hits (2.8 m), with a faint ring on that edge.
const WHIRL_R := 2.8
static var _storm_mat: ShaderMaterial
var _storm: MeshInstance3D
var _spin_waves := 0

## v393 (review v388 fix 6, "the Barbarian visibly spins with axe trails"): at waist height,
## two bright axe trails sweep round him, the blades' path drawn as a blur, so a still
## picture shows a spin and not a man standing on a pattern.
static var _blades_mat: ShaderMaterial
var _blades: MeshInstance3D

## Version 436 (re-review of v428, fix 7: "real spinning axes in the whirlwind"): the painted
## crescents read as a paper fan. Now three copies of the axe the Barbarian really holds (any
## look's axe) whirl round him at waist height, laid flat, blades out; the painted trails on
## the floor stay under them. Falls back to the painted blades if no axe is found.
const WHIRL_AXES := 3
const WHIRL_AXE_R := 1.95
const WHIRL_AXE_LEN := 1.75   # metres, handle to head
var _axes: Node3D


var _held_axe: MeshInstance3D

## The axe in the Barbarian's hand now (kept, and looked for again when the look changed).
func held_axe() -> MeshInstance3D:
	if not (is_instance_valid(_held_axe) and _held_axe.is_inside_tree() and _held_axe.is_visible_in_tree() and _held_axe.mesh != null):
		_held_axe = _axe_source()
	return _held_axe


func _axe_source() -> MeshInstance3D:
	if visual == null:
		return null
	for pat in ["*Axe*", "*axe*"]:
		for n in visual.find_children(pat, "MeshInstance3D", true, false):
			if (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null:
				return n
	for b in visual.find_children("*", "BoneAttachment3D", true, false):
		if str((b as BoneAttachment3D).bone_name) == "handslot.r":
			for n in b.find_children("*", "MeshInstance3D", true, false):
				if (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null:
					return n
	return null


func _axes_show(on: bool) -> bool:
	if not on:
		if _axes:
			_axes.visible = false
		return true
	if _axes == null:
		var src := _axe_source()
		if src == null:
			return false
		_axes = Node3D.new()
		_axes.name = "WhirlAxes"
		add_child(_axes)
		_axes.position = Vector3.UP * 0.95
		var ab := src.mesh.get_aabb()
		var sz := ab.size
		# its longest side is the handle: lay that out along +X (away from the Barbarian,
		# head outward), its thinnest side up, so from above you see the whole axe
		var ax := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
		var lens := [sz.x, sz.y, sz.z]
		var order := [0, 1, 2]
		order.sort_custom(func(a: int, b: int): return lens[a] > lens[b])
		var long_v: Vector3 = ax[order[0]]
		var wide_v: Vector3 = ax[order[1]]
		var thin_v: Vector3 = ax[order[2]]
		# a basis that takes the mesh's long axis to +X, its wide axis to -Z, its thin axis to +Y
		var to_mesh := Basis(long_v, thin_v, -wide_v)   # columns: where X, Y, Z of the axe come from
		if to_mesh.determinant() < 0.0:   # (a turn, never a mirror)
			to_mesh = Basis(long_v, thin_v, wide_v)
		var b := to_mesh.inverse()
		var k := WHIRL_AXE_LEN / maxf(lens[order[0]], 0.01)
		b = b.scaled(Vector3.ONE * k)
		# the head is the end farther from the grip (the mesh's origin)
		var head_out := 1.0 if ab.get_center().dot(long_v) >= 0.0 else -1.0
		for i in WHIRL_AXES:
			var arm := Node3D.new()
			_axes.add_child(arm)
			arm.rotation.y = TAU * i / WHIRL_AXES
			# (Dec 9, review of 759 fix 1: his painted steel, or the forged axe he holds, never a
			# hit flash caught mid-blink; his colour only on the edges)
			var mi := ShotLook.held_copy(src, ShotLook.axe_glow(hero_col))   # (v641: his colour, glowing edges, never skeleton grey)
			var flip := Basis(Vector3.UP, PI) if head_out < 0.0 else Basis.IDENTITY
			var bb := flip * b
			# the grip sits at WHIRL_AXE_R - half the axe, so the axe spans out to the edge
			mi.transform = Transform3D(Basis(Vector3.RIGHT, -0.35) * bb, Vector3(WHIRL_AXE_R - WHIRL_AXE_LEN * 0.45, 0, 0))
			arm.add_child(mi)
			# Version 604 (review of 598, fix 6: "translucent green copies of the axes read as
			# motion blur"): no after-images. Behind each solid axe its blade cuts a bright
			# swoosh through the air: a white cutting edge on an amber sweep that thins and
			# fades over a third of a turn, with a dark line along its outer rim.
			var sw := MeshInstance3D.new()
			sw.mesh = _swoosh_mesh()
			sw.material_override = _swoosh_mat(shot_tint)
			sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sw.position = Vector3(0, 0.05, 0)
			arm.add_child(sw)
	_axes.visible = true
	return true


static var _swoosh_plane: PlaneMesh
static var _swoosh_sh: Shader
static var _swoosh_mats := {}

static func _swoosh_mesh() -> PlaneMesh:
	if _swoosh_plane == null:
		_swoosh_plane = PlaneMesh.new()
		_swoosh_plane.size = Vector2(5.4, 5.4)
	return _swoosh_plane


static func _swoosh_mat(col: Color) -> ShaderMaterial:
	var key := col.to_html()
	if not _swoosh_mats.has(key):
		if _swoosh_sh == null:
			_swoosh_sh = Shader.new()
			_swoosh_sh.code = SWOOSH_CODE
		var m := ShaderMaterial.new()
		m.shader = _swoosh_sh
		m.set_shader_parameter("col", col)
		m.render_priority = 4
		_swoosh_mats[key] = m
	return _swoosh_mats[key]


## The axe sits on +X of its arm and turns towards -Z (rotation.y grows), so the air it has
## just cut is at angles from 0 towards +Z.
const SWOOSH_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float busy;
uniform vec4 col : source_color = vec4(1.0, 0.7, 0.3, 1.0);
varying vec2 lp;
void vertex() { lp = VERTEX.xz; }
void fragment() {
	float r = length(lp);
	float ph = atan(lp.y, lp.x);
	float t = clamp(ph / 1.9, 0.0, 1.0);
	float lead = smoothstep(-0.05, 0.03, ph) * step(ph, 1.9);
	float outer = 2.5 - 0.22 * t;
	float inner = 1.55 + 0.55 * t;
	float band = smoothstep(inner, inner + 0.1, r) * (1.0 - smoothstep(outer - 0.04, outer, r));
	float edge = 1.0 - smoothstep(0.0, 0.08 * (1.0 - t) + 0.02, abs(r - (outer - 0.12)));
	float ink = smoothstep(outer - 0.01, outer + 0.02, r) * (1.0 - smoothstep(outer + 0.05, outer + 0.09, r));
	float fade = pow(1.0 - t, 1.7) * lead;
	vec3 c = mix(col.rgb, vec3(1.0, 0.98, 0.94), clamp(edge + (1.0 - t) * 0.25, 0.0, 1.0));
	float a = max(band * 0.8, edge * step(inner, r)) * fade;
	float ai = ink * fade * 0.8;
	ALBEDO = mix(vec3(0.06, 0.03, 0.02), c, a / max(a + ai, 0.001));
	ALPHA = clamp(a + ai, 0.0, 1.0) * (1.0 - 0.45 * busy);
}
"""


func _blades_show(on: bool) -> void:
	if _axes_show(on) and on:
		if _blades:
			_blades.visible = false
		return
	if not on:
		if _blades:
			_blades.visible = false
		return
	if _blades == null:
		if _blades_mat == null:
			var sh := Shader.new()
			sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
global uniform float busy;
uniform vec4 col : source_color = vec4(1.0, 0.82, 0.55, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	// two trails, each a bright steel head with a long fading tail behind it
	// v406 (re-review fix 6): six big bright axe blades round the hero (two small grey ones read as wedges)
	float b = fract(a * 6.0 - TIME * 1.5);
	// (the blade's edge is a rounded tip, not a cut: the front fades over its last few degrees)
	// v393 (critic): the axe at the front of each trail is a crescent, widest across the
	// middle of the band and coming to points at its edges, with a white cutting edge.
	float m = clamp(1.0 - pow((r - 0.76) / 0.2, 2.0), 0.0, 1.0);
	float hw = 0.3 * sqrt(m);
	float front = 1.0 - smoothstep(0.985, 1.0, b);
	float tail = pow(b, 3.0) * (1.0 - smoothstep(1.0 - hw - 0.02, 1.0 - hw, b)) * 0.75;
	float head = smoothstep(1.0 - hw - 0.006, 1.0 - hw, b) * front * step(0.001, m);
	float lip = smoothstep(0.93, 0.96, b) * front * step(0.001, m);
	float band = smoothstep(0.54, 0.6, r) * (1.0 - smoothstep(0.92, 0.97, r));
	float inkb = smoothstep(0.5, 0.55, r) * (1.0 - smoothstep(0.97, 1.0, r)) * (1.0 - band);
	// steel-white at the axe, the hero's colour along the blur behind it
	// (v406 critic: flat white read as a paper fan: steel now darker at the hub, light at
	// the rim, a white cutting edge and a dark line along the back of each blade)
	vec3 steel = mix(vec3(0.42, 0.47, 0.56), vec3(0.88, 0.92, 0.98), smoothstep(0.6, 0.9, r));
	steel = mix(steel, vec3(1.0), lip);
	float back = smoothstep(1.0 - hw - 0.03, 1.0 - hw - 0.012, b) * (1.0 - smoothstep(1.0 - hw - 0.012, 1.0 - hw + 0.004, b)) * step(0.001, m);
	vec3 c = head > 0.5 ? steel : mix(col.rgb, vec3(0.92, 0.96, 1.0), smoothstep(0.7, 0.95, b) * 0.5);
	float al = max(band * tail * 0.9, head);
	float ai = max(inkb * tail * 0.7, back * 0.95);
	ALBEDO = mix(vec3(0.06, 0.03, 0.03), c, al / max(al + ai, 0.001));
	ALPHA = clamp(al + ai, 0.0, 1.0) * (1.0 - 0.45 * busy);
}
"""
			_blades_mat = ShaderMaterial.new()
			_blades_mat.shader = sh
			_blades_mat.render_priority = 3
		_blades = U.floor_quad(self, Vector2(WHIRL_R * 1.7, WHIRL_R * 1.7), _blades_mat, Vector3.UP * 0.95)
	_blades_mat.set_shader_parameter("col", shot_tint)   # (v406: the ring colour; brown on brown floors)
	_blades.visible = true


func _storm_show(on: bool) -> void:
	_blades_show(on)
	_funnel_show(on)
	if not on:
		if _storm:
			_storm.visible = false
		return
	if _storm == null:
		if _storm_mat == null:
			var sh := Shader.new()
			sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float busy;
uniform vec4 col : source_color = vec4(1.0, 0.82, 0.55, 1.0);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	// Version 386: three thick curved blades in the hero's colour race round, white on
	// their leading edge with a dark line ahead (beige light added to the floor before,
	// which disappeared on orange floors), and a solid rim where the spin reaches.
	float blade = fract(a * 3.0 + r * 0.9 + TIME * 3.2);
	float arcs = smoothstep(0.05, 0.09, blade) * (1.0 - smoothstep(0.12, 0.5, blade));
	float ink = smoothstep(0.0, 0.025, blade) * (1.0 - smoothstep(0.035, 0.07, blade));
	float body = smoothstep(0.22, 0.6, r) * (1.0 - smoothstep(0.9, 0.99, r));
	float edge = smoothstep(0.88, 0.92, r) * (1.0 - smoothstep(0.95, 0.99, r));
	float a1 = max(arcs * body * 0.85, edge * 0.85);   // (v393: lighter, the axe trails above carry the spin; v514: full colour again, the spin read as a faint pattern)
	float ai = ink * body * 0.55;
	vec3 c = mix(col.rgb * 1.15, vec3(1.0), (1.0 - smoothstep(0.08, 0.2, blade)) * 0.35 * body);
	ALBEDO = mix(vec3(0.05, 0.03, 0.03), c, a1 / max(a1 + ai, 0.001));
	ALPHA = clamp(a1 + ai, 0.0, 1.0) * (1.0 - 0.45 * busy);
}
"""
			_storm_mat = ShaderMaterial.new()
			_storm_mat.shader = sh
		_storm = U.floor_quad(self, Vector2(WHIRL_R * 2.0, WHIRL_R * 2.0), _storm_mat, Vector3.UP * 0.12)
	_storm_mat.set_shader_parameter("col", hero_col)   # (v525: the hero's colour, not the pale ice shot)
	_storm.visible = true


func _whirlwind(delta: float) -> void:
	_spin_left -= delta
	if _spin_left <= WHIRL_GATHER and _spin_left + delta > WHIRL_GATHER and not dead:
		_whirl_gather()
	_storm_show(_spin_left > 0.0 and not dead)
	visual.rotation.y += delta * 22.0
	if _axes and _axes.visible:
		_axes.rotation.y += delta * 14.0
	_spin_tick -= delta
	if _spin_tick <= 0.0:
		_spin_tick = 0.16
		Fx.trail(center(), bolt_color)
		_spin_waves += 1
		if _spin_waves % 3 == 0:
			# (v612, review of 609 fix 1: "2.6 s of green disc": a thin bright ring every half
			# second; the thick v386 wave filled the spin with green)
			Fx.shockwave(global_position, bolt_color.lerp(Color.WHITE, 0.4), WHIRL_R + 0.4, 0.3)
		var hit_any := false
		for a: Actor in Actor.all.duplicate():
			if a.team == Team.UNDEAD and a.can_be_hit() and a.global_position.distance_to(global_position) < WHIRL_R + 0.6 + a.radius:   # (v556: 2.8 left skeletons touching the ring untouched)
				var boss := not a is Enemy or (a as Enemy).is_boss
				if not boss and (a as Enemy)._thrown_left > 0.2:
					continue   # (v683: already batted out and on its way: it flies, it lands)
				# (v683: push 0: the bat below is the throw; the blow's own shove sent it 11 m)
				_special_hit(a, damage * (0.75 if boss else WHIRL_BAT_HIT), global_position, 0.0, WHIRL_BAT_SHARE)   # (0.8 of 16 before version 234)
				hit_any = true
				# Version 612 (12-critic review of 609, fix 1: "Whirlwind is 2.6 s of green disc and
				# smeared ghosts; nothing is flung"): a skeleton the blades catch is batted OUT
				# of the spin in an arc, sideways along the blades' turn and away, and lands; the
				# pull drags the next ones in. (v546-v556 carried it round inside the spin, where
				# it blurred into the blades.)
				if is_instance_valid(a) and not a.dead and a is Enemy and not (a as Enemy).is_boss:
					var r := a.global_position - global_position
					r.y = 0.0
					if r.length_squared() > 0.01:
						var out := (r.normalized() + Vector3(-r.z, 0.0, r.x).normalized() * 0.6).normalized()
						# (v683: tossed up and out a set way, to land in the picture and be dragged
						# back in: the tornado juggles the pack for the whole spin)
						_toss(a, out, WHIRL_BAT_TOSS, 1.5)
						Fx.hit_spray(a.center(), out, hero_col.lerp(Color.WHITE, 0.3), 1.0)
		# One heal per spin tick, not one per enemy caught (a big crowd healed to full).
		if hit_any:
			heal(1.0)
		# (v640: only Endless Whirl dragged skeletons into the spin, and the plain spin threw
		# them out and kept them out: "~2 s of a green ring spinning on empty floor" (review of
		# 662). v683: every spin drags the thrown pack back in as it lands, and bats it out
		# again as it reaches the blades; Endless Whirl drags harder and further.)
		_whirl_pull(perks.has("whirl"))
	if _spin_left <= 0.0:
		visual.rotation.y = 0.0
		if _spin_waves > 0:
			_spin_waves = 0
			Fx.floor_swirl(global_position, hero_col, WHIRL_R * 0.85, 3.5)   # (v467, fix 8: the spin leaves its mark where it ends)
			# v472 (review of 469, fix 3): the spin ends in a blast that throws the ring of
			# skeletons round it back (they stood just outside the blades, untouched).
			if not dead:
				Fx.shockwave(global_position, hero_col.lerp(Color.WHITE, 0.3), WHIRL_R + 1.4, 0.3)
				Game.hud.special_edge(hero_col, 0.7)   # (v525: the end burst gets its own screen reaction)
				Game.shake(0.4)
				# (v604, review of 598 fix 6: "pulls them in and flings them out": the fling is
				# the spin's real impact, so it freezes a blink and the camera punches in)
				Game.hit_stop(0.07)
				Game.hud.knockout(0.8, 0.08)   # (v723: the last blast's own knockout frame)
				Game.camera_wide(0.7, 0.3)   # (v612: back, so the ring of bodies thrown out is seen)
				Fx.impact(center(), Color(1.0, 0.96, 0.85), 2.6)
				Fx.dust_ring(global_position, Color(0.78, 0.72, 0.66, 0.75), WHIRL_R + 1.0)
				Sfx.play("boom", 0.5, 1.2)
				for a: Actor in Actor.all.duplicate():
					if a.team == Team.UNDEAD and a.can_be_hit() and a.global_position.distance_to(global_position) < WHIRL_R + WHIRL_BLAST_R + a.radius:
						# v595 (review of 582, fix 7: "Whirlwind has no impact"): each skeleton the
						# last spin flings out sprays shards in the hero's colour as it goes.
						var out := a.global_position - global_position
						out.y = 0.0
						Fx.hit_spray(a.center(), out, hero_col.lerp(Color.WHITE, 0.3), 1.3)
						_special_hit(a, damage * WHIRL_END_HIT, global_position, 0.0, 1.0)
						_toss(a, out, WHIRL_END_TOSS, 2.0)   # (v683: thrown out into the picture, not 20 m)
				Fx.floor_cracks(global_position, hero_col, WHIRL_R + 0.6, 2.4)   # (v595: the ground scar the last spin leaves)


## Endless Whirl (version 308): the whirlwind drags skeletons (not bosses) in towards the
## Barbarian, harder the closer they are, so a crowd is pulled into the blades.
## Version 514 (review of 509, fix 3, "specials you can see"): every Whirlwind drags (Endless
## Whirl drags harder and further), and each skeleton being dragged scrapes a dust trail and
## a stream of glints in the hero's colour runs from it into the spin, so the pull shows in a
## still.
const WHIRL_CARRY := 7.0   # (v546: how hard the blades carry a caught skeleton round)
const WHIRL_PULL_BASE := 5.5   # (v556: 3.6 left the crowd standing outside the ring)
const WHIRL_PULL_R_BASE := 6.5

func _whirl_pull(endless := true) -> void:
	var reach := WHIRL_PULL_R if endless else WHIRL_PULL_R_BASE
	var pull := WHIRL_PULL if endless else WHIRL_PULL_BASE
	_pull_fx = not _pull_fx
	for a: Actor in Actor.all:
		if a.team != Team.UNDEAD or not a.can_be_hit() or not a is Enemy or (a as Enemy).is_boss:
			continue
		if (a as Enemy)._thrown_left > 0.0:
			continue   # (v683: in the air, thrown out: it lands before it is dragged back)
		var to := global_position - a.global_position
		to.y = 0.0
		var d := to.length()
		if d > reach or d < 1.3:
			continue
		a.knockback += to / d * pull * (a as Enemy).knockback_scale * (1.2 - 0.6 * d / reach)
		if _pull_fx and d > 2.4:
			Fx.skid(a.global_position, to)
			Fx.hit_spray(a.center(), to, hero_col, 0.7)
			Fx.drag_streak(a.global_position, global_position, hero_col)   # v525: a stream into the spin
	if endless:
		Game._teach("whirl", "ENDLESS WHIRL: your whirlwind drags skeletons in!")

var _pull_fx := false

## Version 696 (12-critic review of 686, fix 3: "Whirlwind leaves the pack standing"; "give
## it its own finisher: Whirlwind spirals the pack in and bursts it"): half a second before the
## spin ends, every plain skeleton within WHIRL_SUCK_R is swept round and in towards the blades
## (a spiral: in, and along the blades' turn), each with a streak in the hero's colour, so the
## last blast (WHIRL_BLAST_R, share 1) bursts the whole pack at once.
const WHIRL_BLAST_R := 2.2   # (1.4 before: the blast reached just past the blades)

func _whirl_gather() -> void:
	Fx.shockwave(global_position, hero_col.lerp(Color.WHITE, 0.25), WHIRL_SUCK_R * 0.8, 0.45)
	Sfx.play("dash", 0.7, 0.7)
	for a: Actor in Actor.all:
		if a.team != Team.UNDEAD or not a.can_be_hit() or not a is Enemy or (a as Enemy).is_boss:
			continue
		var e := a as Enemy
		var to := global_position - e.global_position
		to.y = 0.0
		var d := to.length()
		if d > WHIRL_SUCK_R or d < 0.2:
			continue
		e._thrown_left = minf(e._thrown_left, 0.05)
		var inward := to / d
		var along := Vector3(inward.z, 0.0, -inward.x)   # (the blades' turn)
		var go := maxf(0.0, d - 1.7)
		# (knockback slows at 40 m/s each second: v*v/80 metres. Bigger skeletons move less.)
		e.knockback = (inward + along * 0.45).normalized() * sqrt(80.0 * go) * clampf(e.knockback_scale, 0.6, 1.0)
		e._flinch_left = maxf(e._flinch_left, WHIRL_GATHER + 0.2)
		Fx.drag_streak(e.global_position, global_position, hero_col)
		Fx.skid(e.global_position, to)

## Version 525 (review of 519, fix 2, "Whirlwind spins in empty air"): the spin opens with
## a hard drag on every skeleton (not bosses) within WHIRL_SUCK_R, each leaving a stream in
## the hero's colour into the spin, so the pull reads in a still even when the crowd stood
## back. Elites and big skeletons move less (knockback_scale).
const WHIRL_SUCK_R := 8.5
const WHIRL_SUCK := 20.0

func _whirl_suck() -> void:
	for a: Actor in Actor.all:
		if a.team != Team.UNDEAD or not a.can_be_hit() or not a is Enemy or (a as Enemy).is_boss:
			continue
		var to := global_position - a.global_position
		to.y = 0.0
		var d := to.length()
		if d > WHIRL_SUCK_R or d < 1.3:
			continue
		a.knockback += to / d * WHIRL_SUCK * (a as Enemy).knockback_scale * clampf(d / WHIRL_SUCK_R + 0.35, 0.5, 1.0)
		Fx.skid(a.global_position, to)
		Fx.drag_streak(a.global_position, global_position, hero_col, 0.55)


## Version 640 (12-critic review of 633, fix 1: "Whirlwind flings nothing visible until it
## ends"; "the pack hugs the Barbarian from 0.8 to 1.8 s"; "throw the ring of bodies outward
## in its first 0.3 s"): the spin's first turn bats every skeleton round him (not bosses)
## up and out of the ring in a high arc, each spraying shards of his colour as it goes,
## with the cast's freeze and the camera pulled back (_special_land), so the payoff is seen at
## the start of the spin, not only at its end.
const WHIRL_FLING_R := 1.9
## v683: the spin's throws in metres (the opening fling, each bat out of the blades, the last
## blast), what each blow does (times his damage), and the held swing of its wind-up.
const WHIRL_TOSS := 1.8
const WHIRL_BAT_TOSS := 1.5
const WHIRL_END_TOSS := 2.2
const WHIRL_FLING_HIT := 0.7   # (1.0 before; a thrown skeleton comes back now and is hit again)
const WHIRL_BAT_HIT := 0.5     # (0.75 a tick before)
const WHIRL_END_HIT := 1.0     # (1.2 before)
## v696 (review of 686, fix 3): the shares of a plain skeleton's health each blow takes; the
## spin wears the pack down and its last blast (share 1) finishes it.
const WHIRL_BAT_SHARE := 0.34   # (v723: 0.16; a skeleton batted three times in a lap breaks)
const WHIRL_FLING_SHARE := 0.3
## v696: the spin's last half second drags the whole pack in hard (the finisher's spiral)
const WHIRL_GATHER := 0.55
const WHIRL_POSE_AT := 0.3   # (the horizontal slice with the axe swung out behind him)

## v683 (review of 662, fix 6, the Meteor's three beats for the Whirlwind): in the wind-up a
## ring in his colour closes in on the floor round him, as far as the spin will throw from
## (the Meteor's target ring); the spin opens as it lands.
var _warn_ring: MeshInstance3D
static var _warn_mat: ShaderMaterial

func _whirl_warn_ring() -> void:
	_warn_drop()
	if Room.current == null:
		return
	if _warn_mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(0.4, 1.0, 0.5, 1.0);
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float rim = smoothstep(0.86, 0.92, r) * (1.0 - smoothstep(0.95, 1.0, r));
	float inner = smoothstep(0.55, 0.9, r) * (1.0 - smoothstep(0.92, 0.95, r)) * 0.22;
	ALBEDO = mix(col.rgb, vec3(1.0), rim * 0.3);
	ALPHA = max(rim, inner) * col.a;
}
"""
		_warn_mat = ShaderMaterial.new()
		_warn_mat.shader = sh
		_warn_mat.render_priority = 2
	var m := _warn_mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("col", Color(hero_col.r, hero_col.g, hero_col.b, 0.95))
	var r := WHIRL_R + 0.9
	_warn_ring = U.floor_quad(Room.current, Vector2(r * 2.0, r * 2.0), m, Vector3(global_position.x, 0.12, global_position.z))
	_warn_ring.scale = Vector3.ONE * 1.3
	var tw := _warn_ring.create_tween().set_ignore_time_scale(true)
	tw.tween_property(_warn_ring, "scale", Vector3.ONE, WINDUP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _warn_drop() -> void:
	if _warn_ring != null and is_instance_valid(_warn_ring):
		_warn_ring.queue_free()
	_warn_ring = null


## v683 (review of 662, fix 6: "Whirlwind as a tornado dragging and tossing bodies for the
## whole spin"): the far wall of a funnel of wind round him, dust streaked with his colour
## racing round; only its back half is drawn (the side away from the camera), so it never
## hides him or what is in front of him.
static var _funnel_mat: ShaderMaterial
static var _funnel_mesh: CylinderMesh
var _funnel: MeshInstance3D

func _funnel_show(on: bool) -> void:
	if not on:
		if _funnel:
			_funnel.visible = false
		return
	if _funnel == null:
		if _funnel_mat == null:
			var sh := Shader.new()
			sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled;
global uniform float busy;
uniform vec4 col : source_color = vec4(0.4, 1.0, 0.5, 1.0);
void fragment() {
	float a = UV.x;
	float h = UV.y;
	float s1 = fract(a * 6.0 + h * 1.4 + TIME * 2.4);
	float s2 = fract(a * 10.0 - h * 0.7 + TIME * 3.4 + 0.37);
	float streak = smoothstep(0.0, 0.06, s1) * (1.0 - smoothstep(0.1, 0.5, s1));
	float wisp = smoothstep(0.0, 0.04, s2) * (1.0 - smoothstep(0.06, 0.28, s2));
	float fade = smoothstep(0.0, 0.3, h) * (1.0 - smoothstep(0.75, 1.0, h));
	vec3 dust = vec3(0.8, 0.74, 0.66);
	vec3 c = mix(dust, mix(col.rgb, vec3(1.0), 0.3), streak * (1.0 - smoothstep(0.02, 0.2, s1)) + streak * 0.55);
	ALBEDO = c;
	ALPHA = clamp((streak * 0.85 + wisp * 0.45) * fade, 0.0, 1.0) * (1.0 - 0.45 * busy);
}
"""
			_funnel_mat = ShaderMaterial.new()
			_funnel_mat.shader = sh
			_funnel_mat.render_priority = 2
			_funnel_mesh = CylinderMesh.new()
			_funnel_mesh.top_radius = WHIRL_R + 0.7
			_funnel_mesh.bottom_radius = WHIRL_R - 0.4
			_funnel_mesh.height = 2.8
			_funnel_mesh.radial_segments = 40
			_funnel_mesh.rings = 2
			_funnel_mesh.cap_top = false
			_funnel_mesh.cap_bottom = false
		_funnel = MeshInstance3D.new()
		_funnel.mesh = _funnel_mesh
		_funnel.material_override = _funnel_mat
		_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_funnel.top_level = true
		add_child(_funnel)
	_funnel_mat.set_shader_parameter("col", hero_col)
	_funnel.global_position = global_position + Vector3.UP * 1.4
	_funnel.global_rotation = Vector3.ZERO
	_funnel.visible = true


func _whirl_fling() -> void:
	for a: Actor in Actor.all.duplicate():
		if a.team != Team.UNDEAD or not a.can_be_hit():
			continue
		var out := a.global_position - global_position
		out.y = 0.0
		if out.length() > WHIRL_R + WHIRL_FLING_R + a.radius:
			continue
		var dir := out.normalized() if out.length_squared() > 0.01 else -global_basis.z
		# (v683, review of 662 fix 6: "Whirlwind throws the pack off screen by +0.45 s": the
		# blow's shove, x2.4 and x1.4, threw them 20-30 m; now a set throw that lands each
		# just outside the spin, in the picture, for the spin to drag back in)
		# (v723, review of 708 fix 4: "kills inside half a second": the blades' first sweep
		# finishes each plain skeleton they touch; the ring further out is thrown and hurt)
		var inside := out.length() < WHIRL_R + a.radius
		_special_hit(a, damage * WHIRL_FLING_HIT, global_position, 0.0, 1.0 if inside else WHIRL_FLING_SHARE)
		if not is_instance_valid(a) or a.dead or not a is Enemy or (a as Enemy).is_boss:
			continue
		var e := a as Enemy
		_toss(e, dir, WHIRL_TOSS, 2.0)
		Fx.hit_spray(e.center(), dir, hero_col.lerp(Color.WHITE, 0.3), 1.3)
		Fx.skid(e.global_position, dir)


## Bone Harvest, from Game.on_enemy_died once the kill's Chain step is in (hard-pass fix 2:
## it ran before it, so the kill that took the Chain to x2 didn't heal). Version 213: 1% of
## max health per kill per pick, up to 4% a room per pick (both on the card, from its "n").
func harvest_kill() -> void:
	if harvest_heal <= 0.0 or harvest_left <= 0.0 or Game.chain < Upgrades.num("harvest") - 0.001:
		return
	var picks := harvest_heal / 2.0   # (harvest_heal is 2 a pick, as saved runs keep it)
	var h := minf(minf(max_health * Upgrades.pct("harvest", 1) * picks, harvest_left), max_health - health)
	if h > 0.0:
		harvest_left -= h
		heal(h)


## Kill healing. Only what actually heals is taken from the room's allowance, so kills at
## full health don't use it up (three Bone Harvests used to heal about 13 a floor).
## Dec 13 aura fix 4 (the prize ladder): a top aura (Mastery 20, the events', the Race's and
## the Bone Road's top prizes, the Crypt King: LookFx.grade 4) leaves its own prints on a dash
## and throws its pictures out on a kill (at most every BURST_GAP_MS) and on the special.
var _print_t := 0.0
var _burst_ms := -100000
const BURST_GAP_MS := 1400

func _aura_top() -> bool:
	return not _master_aura.is_empty() and LookFx.grade(_master_aura) >= 4


## (Dec 14) The Snow Globe leaves no prints: a dash, a special or a kill shakes the snow up
## inside its glass instead (LookFx.SnowGlobe). False when the aura has no globe.
func _aura_shake(big: bool) -> bool:
	if not is_instance_valid(_aura_fx):
		return false
	var g := _aura_fx.get_node_or_null("SnowGlobe") as LookFx.SnowGlobe
	if g == null:
		return false
	g.shake(big)
	return true


## foe: where the foe fell (Gaoler's cell slams round it, re-score 4 fix 1), INF when unknown.
func aura_kill(foe := Vector3.INF) -> void:
	if dead:
		return
	# (re-score 5, all 8 critics: "a kill beat per aura that reads at phone size") one of the
	# aura's things flies at the foe that fell and bursts there in its own shape
	var struck := AuraThings.react_in(self, "kill", foe)
	if not _aura_top():
		return
	var now := Time.get_ticks_msec()
	if now - _burst_ms < BURST_GAP_MS:
		return
	_burst_ms = now
	if not _aura_shake(true) and not PrizePiece.react_in(self, "kill", global_position, foe) and not struck:
		LookFx.throw_prints(_master_aura, global_position, 5)


func on_kill() -> void:
	var missing := max_health - health
	var amount := minf(minf(heal_on_kill, kill_heal_left), missing)
	kill_heal_left -= amount
	if amount > 0.0:
		heal(amount)


## Version 336 (visual review fix 1): the run camera looks down on the hero, and the Mage's
## own hat brim covered the whole body: from above the Mage was a lilac disc. In a run the
## brim draws narrower (the cone keeps its height); on the title, where the camera sees the
## Mage from the front, it eases back to full size (Game._lobby).
const RUN_BRIM := 0.68
var _brim: Node3D
var _brim_base := Vector3.ONE
var _brim_looked := false

func _update_brim() -> void:
	if not _brim_looked:
		_brim_looked = true
		if visual:
			var hats := visual.find_children("Mage_Hat", "MeshInstance3D", true, false)
			if not hats.is_empty():
				_brim = hats[0] as Node3D
				_brim_base = _brim.scale
	if _brim == null or not is_instance_valid(_brim):
		return
	var k := lerpf(RUN_BRIM, 1.0, clampf(Game._lobby, 0.0, 1.0))
	_brim.scale = Vector3(_brim_base.x * k, _brim_base.y, _brim_base.z * k)
	OutfitHeads.run_brim(_brim, clampf(Game._lobby, 0.0, 1.0))   # (v680: a wide outfit brim too)


func _process(delta: float) -> void:
	if Game.hero == self:
		U.set_hero_at(global_position)   # (v539: the shared sparks and shots dim over the hero)
		Calm.tick(delta, Game.alive_enemies, Game.state == Game.State.PLAYING and not dead)
		_hide_watch(delta)
	if DamageNumber.hush_left > 0.0:
		DamageNumber.hush_left -= delta   # (game time: a slow frame never cuts the hush short)
	_update_brim()
	_hero_lights_tick(delta)
	delta = minf(delta, MAX_STEP)   # v282 (Tweaks report #7): a long frame is a short slow-down, never a jump
	if dead:
		return
	if down_left > 0.0:
		_lie_down(delta)
		return
	FeastPlate.tick(self, delta)
	HuntHorn.tick(self, delta)
	_update_ward_bubble()
	_update_dash_ring()
	_update_find_ring(delta)
	_update_guard_mark(delta)
	_update_charge(delta)
	_thunder_cd -= delta
	if perks.has("frost_orbit"):
		_update_orbit(delta)
	if perks.has("orbit"):
		_update_bones(delta)
	if perks.size() != _form_perks:
		_form_perks = perks.size()
		grow_form()
	if form != null:
		form.tick(delta)
	if relic != "":
		if relic_fight == null:
			take_relic(relic)
		if relic_fight != null:
			relic_fight.tick(delta)
	if is_instance_valid(_aura_fx):
		_aura_fx.rotation.y = -rotation.y
	if _chain_mat:
		_update_chain_aura(delta)
	_dash_cooldown -= delta
	if _dash_wanted_t > 0.0:
		_dash_wanted_t -= delta
		if dash_ready() and _dash_wanted_t > 0.0:
			dash(_dash_wanted)
	if _safe_left > 0.0 and _dash_left <= 0.0:
		_safe_left -= delta
	if _dash_left > 0.0:
		_dash_left -= delta
		move_by(_dash_dir * DASH_SPEED * delta, delta)
		if perks.has("phantom"):
			_phantom_cuts()
		if _dash_left <= 0.0:
			_ice_vel = _dash_dir * move_speed * 1.3   # v290: a dash that ends on ice slides on
			if perks.has("blaze_dash"):
				_blaze_trail()
		visual.set_moving(true)
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = 0.025
			Fx.trail(center(), _trail_color())
		if _aura_top():
			_print_t -= delta
			if _print_t <= 0.0:
				_print_t = 0.07
				if not _aura_shake(false):
					LookFx.trail_print(_master_aura, global_position, rotation.y)
		elif _master_aura.has("print"):   # (Dec 14 fix 4: Venom's puddles, Wildfire's scorch marks)
			_print_t -= delta
			if _print_t <= 0.0:
				_print_t = 0.08
				LookFx.dash_mark(str(_master_aura.print), _master_aura.get("ink", Color.WHITE), global_position)
		_shot_timer = maxf(_shot_timer, 0.1)
		_check_perfect(0.0)
		return
	if fling_left > 0.0:
		# v292: flying from a bounce cap: carried along an arc, then a stamp on landing.
		fling_left -= delta
		move_by(_fling_vel * delta, delta)
		visual.position.y = sin(PI * clampf(1.0 - fling_left / _fling_dur, 0.0, 1.0)) * BounceCap.HEIGHT
		visual.set_moving(false)
		_shot_timer = maxf(_shot_timer, 0.1)
		if fling_left <= 0.0:
			visual.position.y = 0.0
			_ice_vel = Vector3.ZERO
			BounceCap.land(self)
		return
	if _invulnerable > 0.0:
		_invulnerable -= delta
		visual.set_visible_blink(_invulnerable <= 0.0 or fmod(_invulnerable, 0.12) > 0.05)

	var playing := Game.state == Game.State.PLAYING
	if _spin_left > 0.0 and playing:
		_whirlwind(delta)
		_shot_timer = maxf(_shot_timer, 0.1)
	elif _storm and _storm.visible:
		_storm_show(false)
	var stick := Vector2.ZERO
	if playing:
		stick = Game.hud.joystick + Game.keyboard_move()
		stick = stick.limit_length(1.0)
	var move := Vector3(stick.x, 0, stick.y)
	_moving = move.length_squared() > 0.02
	visual.set_moving(_moving or tavern_walk)

	if chill_left > 0.0:
		chill_left -= delta
		if randf() < delta * 8.0:
			Fx.magic(center(), Color(0.6, 0.9, 1.0), 2)
	_mired_said -= delta
	if mired_left > 0.0:
		mired_left -= delta
		if _moving and randf() < delta * 10.0:
			Fx.dust(global_position, 2)
	_hush_said -= delta
	if hush_left > 0.0:
		hush_left -= delta
		if randf() < delta * 7.0:
			Fx.magic(global_position + Vector3.UP * 1.6, HushCircle.TEAL, 1)
	if snare_guard > 0.0:
		snare_guard -= delta
	if snare_left > 0.0:
		snare_left -= delta
		if snare_left <= 0.0:
			snare_guard = SNARE_GUARD
			_thaw()
		if _moving:
			# Held by the roots: it can turn and strain, but not move (shooting goes on).
			face(move, 18.0, delta)
			_moving = false
			visual.set_moving(false)
	var want := Vector3.ZERO
	if _moving:
		want = move * move_speed * (1.3 if _spin_left > 0.0 else 1.0) * (0.6 if chill_left > 0.0 else 1.0) * (SandMound.SLOW if mired_left > 0.0 else 1.0) * (1.0 - Blizzard.SLOW * cold) * HuntHorn.speed()
	var on_ice := not IcePatch.all.is_empty() and _dash_left <= 0.0 and snare_left <= 0.0 and IcePatch.under(global_position) != null
	if on_ice:
		# v290: on ice the stick only slowly changes the slide, and a slide carries on.
		if _ice_vel.length() > 1.0:
			Game.danger_warn("ice", "ICE!", "BLACK ICE: you slide and keep gliding on it!", IcePatch.ICE)
		_ice_vel = _ice_vel.move_toward(want, (IcePatch.GRIP if _moving else IcePatch.DRAG) * delta)
		if not _moving and _ice_vel.length() > 0.3:
			move_by(_ice_vel * delta, delta)
			if randf() < delta * 12.0:
				Fx.magic(global_position + Vector3.UP * 0.1, IcePatch.ICE, 1)
	else:
		_ice_vel = want
	if _moving:
		move_by((_ice_vel if on_ice else want) * delta, delta)
		face(move, 18.0, delta)
		if playing and not on_ice:
			_footsteps(want.length() * delta)
		# The reload keeps counting while you move (it used to wait), and firing resumes
		# shortly after you stop.
		_shot_timer = maxf(_shot_timer - delta, 0.12)
		_retarget = 0.0   # and aims from where you stopped
		if run_fire > 0.0 and playing:
			_run_knives(delta)
	else:
		move_by(Vector3.ZERO, delta)
		if playing:
			_auto_attack(delta)

	if playing and Room.current and Room.current.is_at_exit(global_position):
		Game.enter_next_room()


func _auto_attack(delta: float) -> void:
	_shot_timer -= delta
	# Checking every skeleton's line of fire is costly, so the target is re-picked a few
	# times a second, or straight away when it dies.
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(_target) or not _target.can_be_hit():
		_target = _pick_target()
		_retarget = 0.15
	var target := _target
	if target == null:
		return
	var to := target.global_position - global_position
	face(to, 30.0, delta)
	if hush_left > 0.0:
		# Hushed (version 271): it still turns to its target but can't fire, and fires
		# almost at once after stepping out.
		_shot_timer = maxf(_shot_timer, 0.15)
		return
	if _shot_timer > 0.0:
		return
	# The time left over this frame counts toward the next shot (at most 0.1 s of it, so a
	# long wait doesn't fire a burst). Resetting to a full gap threw away about half a frame a
	# shot: 3-11% fewer shots at 30 FPS on cheap phones (audit fix 3).
	_shot_timer = maxf(_shot_timer, -0.1) + 1.0 / shots_per_second
	to.y = 0.0
	if form != null:
		var took := form.attack(to.normalized(), target)
		if took == FormAttack.WAIT:
			_shot_timer = 0.0
			return
		if took != FormAttack.NORMAL:
			_shot_timer += (took - 1.0) / shots_per_second
			return
	if melee_reach > 0.0 and to.length() < melee_reach + target.body_r():
		_swing(to.normalized())
	elif chain_reach > 0.0:
		if to.length() < chain_reach + target.body_r():
			_lash(to.normalized())
		else:
			_hook(to.normalized())
	else:
		_shoot(to.normalized())


## The Final Form among the perks comes to life (once; the reveal calls it early, while the
## blessing cards still cover the room).
func grow_form() -> void:
	if form != null:
		return
	var id := FinalForms.held(perks)
	if id != "":
		form = FormAttack.make(self, id)


## The relic `id` fights beside this hero from now on ("" puts it away).
func take_relic(id: String) -> void:
	if relic_fight != null:
		relic_fight.queue_free()
		relic_fight = null
	relic_fight = RelicFight.carry(self, id)
	relic = id if relic_fight != null else ""


## The nearest skeleton the hero can actually hit; if every one is behind cover, just the nearest.
## Lines of fire are checked nearest first, so usually only one is.
func _pick_target() -> Actor:
	var near: Array = []
	for a: Actor in Actor.all:
		if a.team == Team.UNDEAD and a.can_be_hit():
			# (a Jackalope runs: it is aimed at from further off than what comes by itself)
			near.append([(a.global_position - global_position).length_squared() * (0.3 if a is Jackalope else 1.0), a])
	if near.is_empty():
		return null
	near.sort_custom(func(x, y): return x[0] < y[0])
	if Room.current:
		for n in near:
			if Room.current.clear_shot(global_position, n[1].global_position):
				return n[1]
	return near[0][1]


func _shoot(fwd: Vector3) -> void:
	visual.attack()
	var shot := "shoot_" + hero_id
	Sfx.play(shot if Sfx.has(shot) else "shoot", 0.5)
	var right := fwd.cross(Vector3.UP).normalized()
	var origin := global_position + Vector3.UP * 1.1 + fwd * 0.6
	if hero_id == "mage" or hero_id == "knight":
		origin = _tip_origin(fwd)   # (766 review fix 4: from the staff's or the sword's tip)
	# Version 174: a Frostforged, Emberforged, Gilded or Voidsteel weapon throws sparks of its
	# own colour as it fires (at most four times a second).
	if _finish_col != null and Time.get_ticks_msec() - _finish_ms > 250:
		_finish_ms = Time.get_ticks_msec()
		Fx.sparks(origin, _finish_col)
	var col := Color(1.0, 0.55, 0.2) if burn_dps > 0.0 else bolt_color
	if boomerang > 0.0:
		# Axes fly 2.5 m past the target (never short of `boomerang`), so a miss still turns
		# behind it and can cut it from behind on the way back.
		var far := 0.0
		if is_instance_valid(_target):
			far = Vector2(_target.global_position.x - global_position.x, _target.global_position.z - global_position.z).length()
		_throw_reach = clampf(far + 2.5, boomerang, 14.0)
	var share := front_share()
	# The Mage's charged orb: the volley straight ahead carries the charge (in quarter steps,
	# so the orb looks stay few and pooled).
	var boost := 0.0
	if charges and arcane >= CHARGE_MIN:
		boost = snappedf(arcane, 0.25)
		arcane = 0.0
		_charge_full = false
		charged_shots += 1
		Sfx.play("cast", 0.4 + 0.3 * boost, 1.15 - 0.2 * boost)
		Fx.magic(origin, bolt_color, int(8 + 14 * boost))
		Game._teach("mage_charge", "CHARGE: move to charge, stop for a big blast!")
	for i in front_bolts:
		var offset := (i - (front_bolts - 1) * 0.5) * 0.35
		_fire(origin + right * offset, fwd, col, share, boost)
	for i in diagonal_bolts:
		var angle := deg_to_rad(30.0 + i * 15.0)
		_fire(origin, fwd.rotated(Vector3.UP, angle), col)
		_fire(origin, fwd.rotated(Vector3.UP, -angle), col)
	for i in rear_bolts:
		_fire(global_position + Vector3.UP * 1.1 - fwd * 0.6, -fwd, col)
	_bone_storm(fwd, origin)


## 40-critic review of 766, fix 4 ("Quill's star appears over her hat, Bram's wave out of his
## chest"): a shot leaves from the tip of the weapon in the right hand: the far end of its
## box from the grip, along its longest side. Kept between knee and chest high and a step in
## front, so from the camera above it never starts on the hat or inside the body.
var _held_tool: MeshInstance3D

func weapon_tip() -> Vector3:
	if visual == null:
		return Vector3.INF
	if not (is_instance_valid(_held_tool) and _held_tool.is_visible_in_tree() and _held_tool.mesh != null):
		_held_tool = null
		var best := 0.0
		for b in visual.find_children("*", "BoneAttachment3D", true, false):
			if str((b as BoneAttachment3D).bone_name) != "handslot.r":
				continue
			for n in b.find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				if mi.is_visible_in_tree() and mi.mesh != null:
					var sz := mi.mesh.get_aabb().size.length() * mi.global_basis.get_scale().x
					if sz > best:
						best = sz
						_held_tool = mi
	if _held_tool == null:
		return Vector3.INF
	var ab := _held_tool.mesh.get_aabb()
	var axis := Vector3.ZERO
	var s := ab.size
	if s.x >= s.y and s.x >= s.z:
		axis = Vector3(s.x * 0.5, 0, 0)
	elif s.y >= s.z:
		axis = Vector3(0, s.y * 0.5, 0)
	else:
		axis = Vector3(0, 0, s.z * 0.5)
	var c := ab.get_center()
	var xf := _held_tool.global_transform
	var grip := (_held_tool.get_parent() as Node3D).global_position if _held_tool.get_parent() is Node3D else xf.origin
	var a := xf * (c + axis)
	var b := xf * (c - axis)
	return a if a.distance_squared_to(grip) > b.distance_squared_to(grip) else b


func _tip_origin(fwd: Vector3) -> Vector3:
	var base := global_position + Vector3.UP * 0.85 + fwd * 1.1
	var tip := weapon_tip()
	if tip == Vector3.INF:
		return base
	var o := tip
	o.y = global_position.y + clampf(tip.y - global_position.y, 0.7, 0.9)
	var rel := o - global_position
	rel.y = 0.0
	var ahead := rel.dot(fwd)
	var side := rel - fwd * ahead
	if side.length() > 0.4:
		side = side.normalized() * 0.4
	# (1.1 m ahead: walking up the screen, a wave born nearer crossed the big helmet; the
	# camera looks down from the south, so a step ahead is a head's height up the picture)
	return Vector3(global_position.x, o.y, global_position.z) + fwd * maxf(ahead, 1.1) + side


## The Rogue's knives on the run: one at the nearest skeleton in sight whenever the knife
## hand is ready. The body keeps facing the way it runs.
func _run_knives(delta: float) -> void:
	_knife_timer -= delta
	if hush_left > 0.0:
		return
	if _knife_timer > 0.0:
		return
	var t := _pick_target()
	if t == null:
		_knife_timer = 0.1
		return
	var to := t.global_position - global_position
	to.y = 0.0
	if to.length() > 13.0:
		_knife_timer = 0.1
		return
	_knife_timer = 1.0 / maxf(shots_per_second * run_fire, 0.1)
	knives += 1
	var d := to.normalized()
	var origin := global_position + Vector3.UP * 1.1 + d * 0.5
	var p := Projectile.fire(Team.HERO, origin, d, damage * KNIFE_SHARE * pow(twin_gain(), front_bolts - 1) * Game.chain_damage(), bolt_speed * 1.15, Color(0.86, 0.92, 1.0), bolt_size * 0.85, "Shot", "shard")
	p.pierce = pierce
	p.push = bolt_push * 0.5
	p.crit_chance = crit_chance
	p.crit_mult = crit_mult
	p.burn_dps = burn_dps
	p.frost = frost
	p.bounce = int(perks.get("ricochet", 0)) * int(Upgrades.num("ricochet"))
	p.wall_bounce = int(perks.get("bounce", 0))
	Sfx.play("swing", 0.25, 1.6)
	Game._teach("rogue_knives", "KNIVES: knives on the run, crossbow standing!")


## Bone Storm: every third volley (or swing) also throws a ring of piercing bone shards.
func _bone_storm(fwd: Vector3, origin: Vector3) -> void:
	_volleys += 1
	if perks.has("bonestorm") and _volleys % int(Upgrades.num("bonestorm")) == 0:
		for i in 10:
			var d := fwd.rotated(Vector3.UP, TAU * (i + 0.5) / 10.0)
			var p := Projectile.fire(Team.HERO, origin - fwd * 0.6 + d * 0.5, d, damage * 0.7 * Game.chain_damage(), bolt_speed * 0.85, Color(0.95, 0.92, 0.8), bolt_size * 0.9, "Shot", "shard")
			p.pierce = 2
			p.push = bolt_push * 0.5


## The Knight's sword swing (version 233): every skeleton within reach in the arc in front
## is hit at once, for more than a sword wave. Blessings still count: each Twin Shots adds
## the same 40% it adds to a volley and a little reach, each Side Shots widens the arc, Back
## Shots cuts behind too; crits, burning, frost and Bone Storm work as they do on shots.
func _swing(fwd: Vector3) -> void:
	visual.attack()
	Sfx.play("swing", 0.7, randf_range(0.92, 1.08))
	var half := deg_to_rad(minf(SWING_ARC + 15.0 * diagonal_bolts, 180.0))
	var reach := melee_reach + 0.25 * (front_bolts - 1)
	var col := Color(1.0, 0.55, 0.2) if burn_dps > 0.0 else bolt_color
	_slash(fwd, half, reach, col)
	var back_cos := cos(deg_to_rad(50.0))
	if rear_bolts > 0:
		_slash(-fwd, deg_to_rad(50.0), reach, col)
	if _finish_col != null and Time.get_ticks_msec() - _finish_ms > 250:
		_finish_ms = Time.get_ticks_msec()
		Fx.sparks(global_position + Vector3.UP * 1.1 + fwd * 0.8, _finish_col)
	var dmg := damage * SWING_MULT * pow(twin_gain(), front_bolts - 1) * Game.chain_damage()
	var cos_half := cos(half)
	var hits := 0
	var cut: Array[Actor] = []
	for a: Actor in Actor.all.duplicate():
		if a.team != Team.UNDEAD or not a.can_be_hit():
			continue
		var d := a.global_position - global_position
		d.y = 0.0
		var dist := d.length()
		if dist > reach + a.body_r():
			continue
		var dn := d / maxf(dist, 0.001)
		var ahead := dn.dot(fwd)
		# (Anything pressed right against him is hit whichever side it is on.)
		if dist > a.body_r() + radius + 0.2 and ahead < cos_half and not (rear_bolts > 0 and ahead < -back_cos):
			continue
		# Version 272: a Geode Guard's shield turns the blade from the front too.
		if a is Enemy and (a as Enemy).blocks_shot(dn):
			(a as Enemy).on_block(a.center() - dn * a.radius)
			continue
		var crit := randf() < crit_chance
		Fx.impact(a.center(), Color.WHITE.lerp(col, 0.5) if crit else col, 1.6 if crit else 1.1)
		# (v641, review of 633 fix 1: "each hero its own impact: a cleave slash for the Knight"):
		# every body the blade meets takes his curved cut across it, toward the camera
		var cam := get_viewport().get_camera_3d()
		var at := a.center() + ((cam.global_position - a.center()).normalized() * a.body_r() if cam else Vector3.ZERO)
		Fx.hero_mark("knight", at, dn, Color(1.0, 0.8, 0.28) if crit else col, 1.9 if crit else 1.55)
		a.take_damage(dmg * crit_mult if crit else dmg, dn, bolt_push * 1.4, crit)
		hits += 1
		cut.append(a)
		if burn_dps > 0.0 and not a.dead:
			Burning.apply(a, burn_dps, 2.5)
		elif crit and perks.has("flashfire") and not a.dead:
			Burning.apply(a, 8.0, 2.5)   # Flashfire
		if (frost or Blizzard.heart_chill()) and not a.dead and a is Enemy:
			(a as Enemy).frost_hit(frost_time, self)
	if hits > 0:
		spark_from(cut[0])
		Sfx.play("hit", 0.7)
		Game.shake(0.05 + 0.03 * mini(hits, 4))
	# The blade knocks enemy shots out of the air.
	for p: Projectile in Projectile.danger.duplicate():
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			continue
		var d: Vector3 = p.global_position - global_position
		d.y = 0.0
		if d.length() < reach + 0.4 and (d.length() < 0.9 or d.normalized().dot(fwd) >= cos_half):
			p.shatter()
	if perks.has("cutting_wind"):
		_cutting_wind(fwd, col, cut)
	_bone_storm(fwd, global_position + Vector3.UP * 1.1 + fwd * 0.6)
	Game._teach("knight_swing", "SWORD: up close, one swing cuts them all!")


## The Chain Warden's lash (v729): the chain shoots out straight at the target and hits
## every skeleton along its line at once, yanking each toward her. Blessings count as on a
## swing: each Twin Shots adds its damage and half a metre of chain, each Fan of Shots a
## second chain out at an angle either side, Eyes in the Back one behind her; Flail swings
## it all the way round her every third lash; Iron Grip leaves the pulled ones dazed.
func _lash(fwd: Vector3) -> void:
	visual.attack()
	lashes += 1
	Sfx.play("swing", 0.75, randf_range(0.72, 0.84))
	var reach := chain_reach + 0.5 * (front_bolts - 1)
	var col := Color(1.0, 0.55, 0.2) if burn_dps > 0.0 else bolt_color
	var dirs: Array[Vector3] = [fwd]
	for i in diagonal_bolts:
		var ang := deg_to_rad(24.0 + 12.0 * i)
		dirs.append(fwd.rotated(Vector3.UP, ang))
		dirs.append(fwd.rotated(Vector3.UP, -ang))
	if rear_bolts > 0:
		dirs.append(-fwd)
	var flail := perks.has("flail") and lashes % FLAIL_EVERY == 0
	if flail:
		for i in 7:
			dirs.append(fwd.rotated(Vector3.UP, TAU * (i + 1) / 8.0))
	if _finish_col != null and Time.get_ticks_msec() - _finish_ms > 250:
		_finish_ms = Time.get_ticks_msec()
		Fx.sparks(global_position + Vector3.UP * 1.0 + fwd * 0.8, _finish_col)
	var dmg := damage * LASH_MULT * pow(twin_gain(), front_bolts - 1) * Game.chain_damage()
	var hit := {}
	var origin := global_position
	for d: Vector3 in dirs:
		ChainLash.lash(self, d, reach * (0.75 if flail and d != fwd else 1.0), col, 1.0, 1.0 if d == fwd else 0.8, chain_end)
		for a: Actor in Actor.all.duplicate():
			if hit.has(a) or a.team != Team.UNDEAD or not a.can_be_hit():
				continue
			if not Enemy.in_strip(a.global_position, origin, d, reach * (0.75 if flail and d != fwd else 1.0), LASH_WIDTH, a.body_r()):
				continue
			hit[a] = true
			var to := a.global_position - origin
			to.y = 0.0
			var dist := to.length()
			var dn := to / maxf(dist, 0.001)
			if a is Enemy and (a as Enemy).blocks_shot(dn):
				(a as Enemy).on_block(a.center() - dn * a.radius)
				continue
			var crit := randf() < crit_chance
			Fx.impact(a.center(), Color.WHITE.lerp(col, 0.5) if crit else col, 1.5 if crit else 1.05)
			# (Dec 20, "his weapons should look the best": the lash left no mark of its own, the
			# Knight's sword and the shooters' hits do; now the links bite, Fx.MARK_KIND 4)
			Fx.hero_mark("warden", a.center() + Vector3.UP * 0.1, dn, Color(1.0, 0.85, 0.4) if crit else col, 1.7 if crit else 1.4)
			# the pull: as far as PULL, never into her (a blow's knockback, Enemy.SHOVE)
			var gap := maxf(0.0, dist - (radius + a.body_r() + 0.5))
			var pull := minf(PULL, gap)
			var push := sqrt(80.0 * pull) / Enemy.SHOVE if pull > 0.05 else 0.0
			var boss := a is Enemy and (a as Enemy).is_boss
			# (a boss is one foe, never a line to drag: the chain bites harder on it instead, so
			# his boss fights take about as long as the other heroes')
			var hurt := dmg * (BOSS_LASH if boss else 1.0)
			a.take_damage(hurt * crit_mult if crit else hurt, -dn, 0.0 if boss else push, crit)
			if burn_dps > 0.0 and not a.dead:
				Burning.apply(a, burn_dps, 2.5)
			elif crit and perks.has("flashfire") and not a.dead:
				Burning.apply(a, 8.0, 2.5)
			if (frost or Blizzard.heart_chill()) and not a.dead and a is Enemy:
				(a as Enemy).frost_hit(frost_time, self)
			if perks.has("iron_grip") and not a.dead and a is Enemy and not boss:
				(a as Enemy).stagger(GRIP_TIME)
	if not hit.is_empty():
		spark_from(hit.keys()[0])
		Sfx.play("hit", 0.7, 0.85)
		Game.shake(0.05 + 0.03 * mini(hit.size(), 4))
	_bone_storm(fwd, global_position + Vector3.UP * 1.0 + fwd * 0.6)
	Game._teach("warden_lash", "CHAIN: it hits the whole line and drags them in!")


## Past the chain's reach she throws a hook: one weaker shot (blessings count as on bolts).
func _hook(fwd: Vector3) -> void:
	visual.attack()
	Sfx.play("swing", 0.45, 1.3)
	var col := Color(1.0, 0.55, 0.2) if burn_dps > 0.0 else bolt_color
	var origin := global_position + Vector3.UP * 1.0 + fwd * 0.6
	var share := pow(twin_gain(), front_bolts - 1) * HOOK_SHARE
	_fire(origin, fwd, col, share)
	for i in diagonal_bolts:
		var angle := deg_to_rad(30.0 + i * 15.0)
		_fire(origin, fwd.rotated(Vector3.UP, angle), col, HOOK_SHARE)
		_fire(origin, fwd.rotated(Vector3.UP, -angle), col, HOOK_SHARE)


## Cutting Wind: the swing's arc flies on as a wide sword wave through every skeleton behind
## the ones the blade cut (those it already cut are skipped).
func _cutting_wind(fwd: Vector3, col: Color, cut: Array[Actor]) -> void:
	var origin := global_position + Vector3.UP * 1.1 + fwd * 0.9
	var w := Projectile.fire(Team.HERO, origin, fwd, damage * WIND_SHARE * pow(twin_gain(), front_bolts - 1) * Game.chain_damage(),
		bolt_speed * 1.15, col.lerp(Color.WHITE, 0.25), ChainSpine.shot_size(bolt_size * 1.7, ChainSpine.tier(Game.chain)))
	w.radius = bolt_size * 3.2   # it hits as wide as it looks (a plain wave is a narrow one)
	w.pierce = 99
	w.life = WIND_LIFE
	w.push = bolt_push * 0.6
	w.crit_chance = crit_chance
	w.crit_mult = crit_mult
	w.burn_dps = burn_dps
	w.frost = frost
	for a in cut:
		w._hit[a] = true


## A bright arc of the blade's path, swept round and faded in a fifth of a second.
func _slash(fwd: Vector3, half: float, reach: float, col: Color) -> void:
	var world := Game.world
	if world == null:
		return
	var m := MeshInstance3D.new()
	m.mesh = _arc_mesh(half, 0.5, true)
	# v554 (review of 552, fix 1: "the swing is a dull beige smear"): the arc is painted in
	# the hero's own colour (it was light added on, which every warm floor washed to beige),
	# with a white-hot cutting edge along its rim, and it holds a blink longer.
	var rich := Color.from_hsv(col.h, maxf(col.s, 0.92), 1.0)   # (the Knight's pale gold read as beige)
	var mat := _arc_material(Color(rich.r, rich.g, rich.b, 1.0))
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	# v474 (review of 469, fix 5: in a pile the hero turned a washed ghost under the swing's
	# own white arc): the arc draws after the hero's x-ray mark and skips the pixels where the
	# hero's body shows (stencil 2), so the swing never washes over the hero.
	mat.render_priority = 11
	mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	mat.stencil_flags = BaseMaterial3D.STENCIL_FLAG_READ
	mat.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_GREATER   # (v543: 2 > the stored value: off the hero, seen (3) or hidden (2))
	mat.stencil_reference = 2
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	m.global_position = global_position + Vector3.UP * 0.9
	var face_y := atan2(-fwd.x, -fwd.z)
	m.rotation.y = face_y + 0.7
	m.scale = Vector3.ONE * reach * 0.8
	var edge := MeshInstance3D.new()
	edge.mesh = _arc_mesh(half, 0.88, true)
	var emat := _arc_material(Color(1.0, 0.98, 0.9, 1.0))
	emat.render_priority = 12
	emat.stencil_mode = mat.stencil_mode
	emat.stencil_flags = mat.stencil_flags
	emat.stencil_compare = mat.stencil_compare
	emat.stencil_reference = 2
	edge.material_override = emat
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	edge.position = Vector3(0, 0.01, 0)
	m.add_child(edge)
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "rotation:y", face_y, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "scale", Vector3.ONE * reach, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.26).set_delay(0.1)
	tw.tween_property(emat, "albedo_color:a", 0.0, 0.22).set_delay(0.08)
	tw.chain().tween_callback(m.queue_free)


## A flat arc round -Z from -half to +half, between `inner` and 1 m. `sweep` brightens it
## toward the leading edge and the rim, like a blade's path; otherwise it is even.
static func _arc_mesh(half: float, inner: float, sweep: bool) -> Mesh:
	var key := "%d_%d_%s" % [int(rad_to_deg(half)), int(inner * 100.0), sweep]
	if _arc_meshes.has(key):
		return _arc_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	for i in n:
		var k0 := float(i) / n
		var k1 := float(i + 1) / n
		var a0 := lerpf(half, -half, k0)
		var a1 := lerpf(half, -half, k1)
		var o0 := Vector3(-sin(a0), 0.0, -cos(a0))
		var o1 := Vector3(-sin(a1), 0.0, -cos(a1))
		var e0 := (0.35 + 0.65 * k0) if sweep else 1.0
		var e1 := (0.35 + 0.65 * k1) if sweep else 1.0
		var ci := Color(1, 1, 1, 0.0 if sweep else 0.55)
		for v in [[o0 * inner, ci], [o0, Color(1, 1, 1, e0)], [o1, Color(1, 1, 1, e1)],
				[o0 * inner, ci], [o1, Color(1, 1, 1, e1)], [o1 * inner, ci]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	var mesh := st.commit()
	_arc_meshes[key] = mesh
	return mesh


static func _arc_material(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	return mat


## The Knight's guard: a faint arc on the floor in front of him while he stands still,
## showing where his shield covers. It flashes when a shot clangs off it.
func _build_guard_mark() -> void:
	_guard_mark = MeshInstance3D.new()
	_guard_mark.mesh = _arc_mesh(acos(GUARD_COS), 0.84, false)
	_guard_mat = _arc_material(Color(1.0, 0.9, 0.6, 0.0))
	_guard_mark.material_override = _guard_mat
	_guard_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guard_mark.position = Vector3(0, 0.07, 0)
	_guard_mark.scale = Vector3(1.75, 1.0, 1.75)   # just past his body as the run camera sees it
	add_child(_guard_mark)
	_rings.append(_guard_mark)


func _update_guard_mark(delta: float) -> void:
	if _guard_mark == null:
		return
	_guard_flash = maxf(_guard_flash - delta * 3.0, 0.0)
	var up := guarding()
	var goal := (0.5 if up else 0.0) + _guard_flash * 0.5
	_guard_mat.albedo_color.a = move_toward(_guard_mat.albedo_color.a, goal, delta * 4.0)
	var k := 1.75 + _guard_flash * 0.25
	_guard_mark.scale = Vector3(k, 1.0, k)


## The Mage's charge: a magic orb over the hat that swells with moving, and pulses once
## it is full.
func _build_charge_orb() -> void:
	_charge_orb = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_charge_orb.mesh = q
	_charge_orb.material_override = ShotLook.hero_mat(ShotLook.K_ORB, Color(bolt_color.r * 0.8, bolt_color.g * 0.6, bolt_color.b, 1.0), true)
	_charge_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charge_orb.position = Vector3(0, 3.0, 0)
	_charge_orb.visible = false
	add_child(_charge_orb)


func _update_charge(delta: float) -> void:
	if not charges:
		return
	if (_moving or _dash_left > 0.0) and Game.state == Game.State.PLAYING and Game.alive_enemies > 0:
		arcane = minf(arcane + delta / CHARGE_TIME, 1.0)
		if arcane >= 1.0 and not _charge_full:
			_charge_full = true
			Fx.magic(global_position + Vector3.UP * 3.0, bolt_color, 10)
	if _charge_orb == null:
		return
	_charge_orb.visible = arcane >= CHARGE_MIN and not dead
	if _charge_orb.visible:
		var k := 0.5 + 0.8 * arcane
		if _charge_full:
			k *= 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.012)
		_charge_orb.scale = Vector3(k, k, k)


## Whether the shield is up: the Knight standing still in a fight (not dashing, spinning
## or knocked down).
func guarding() -> bool:
	return guard and not _moving and _dash_left <= 0.0 and down_left <= 0.0 and _spin_left <= 0.0 \
		and not dead and Game.state == Game.State.PLAYING and Game.alive_enemies > 0


## Whether a shot flying along `dir` hits the shield: the shield is up and the shot comes
## from in front of him.
func blocks_shot(dir: Vector3) -> bool:
	if not guarding():
		return false
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	var from := -dir
	from.y = 0.0
	return from.normalized().dot(fwd.normalized()) > GUARD_COS


func on_block(at: Vector3) -> void:
	blocked += 1
	_guard_flash = 1.0
	Fx.sparks(at, Color(1.0, 0.92, 0.6))
	Sfx.play("block", 0.75, randf_range(0.94, 1.08))
	add_charge(0.03)   # every blocked shot builds a little toward Shield Slam
	Game._teach("knight_shield", "SHIELD: stand still to block front shots!")
	if perks.has("riposte"):
		_riposte(at)


## Riposte: the blocked shot flies back as a bright sword wave, at the nearest skeleton in
## front of the shield (or straight ahead if there is none).
func _riposte(at: Vector3) -> void:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var aim := fwd
	var best := 16.0 * 16.0
	for a: Actor in Actor.all:
		if a.team != Team.UNDEAD or not a.can_be_hit():
			continue
		var d := a.global_position - global_position
		d.y = 0.0
		var l2 := d.length_squared()
		if l2 < best and l2 > 0.01 and d.normalized().dot(fwd) > GUARD_COS:
			best = l2
			aim = d.normalized()
	var origin := Vector3(at.x, global_position.y + 1.1, at.z) + aim * 0.3
	var p := Projectile.fire(Team.HERO, origin, aim, damage * pow(twin_gain(), front_bolts - 1) * Game.chain_damage(), bolt_speed * 1.3, RIPOSTE_COL, bolt_size * 1.15)
	p.pierce = pierce
	p.push = bolt_push
	p.crit_chance = crit_chance
	p.crit_mult = crit_mult
	p.burn_dps = burn_dps
	p.frost = frost
	Fx.sparks(origin, RIPOSTE_COL)
	Game._teach("knight_riposte", "RIPOSTE: blocked shots fly straight back!")


## Twin Shots: each pick adds a forward shot and 40% to the forward volley, shared between
## its shots (2 shots hit 70% each, 3 hit 65%, 4 hit 69%). Each pick used to add about 80%,
## four times a Sharpened Shots.
func front_share() -> float:
	return pow(twin_gain(), front_bolts - 1) / front_bolts


func _fire(origin: Vector3, d: Vector3, col: Color, share := 1.0, boost := 0.0) -> void:
	# (Round-2 review fix 5: the shot shows the chain, a size up and warmer from x2, bigger and
	# ember at a full chain. It hits as wide as before: only the look grows.)
	var t := ChainSpine.tier(Game.chain)
	var reach := bolt_size * (1.0 + 0.9 * boost)
	var p := Projectile.fire(Team.HERO, origin, d, damage * share * (1.0 + 1.2 * boost) * Game.chain_damage(), bolt_speed * (1.0 - 0.25 * boost), col, ChainSpine.shot_size(reach, t))
	p.radius = reach
	p.pierce = pierce
	p.push = bolt_push * (1.0 + boost)
	p.splash = splash * (1.0 + 0.7 * boost)
	p.charged = boost
	p.crit_chance = crit_chance
	p.crit_mult = crit_mult
	p.burn_dps = burn_dps
	p.frost = frost
	p.bounce = int(perks.get("ricochet", 0)) * int(Upgrades.num("ricochet"))
	p.wall_bounce = int(perks.get("bounce", 0))
	if boomerang > 0.0:
		p.boomerang = _throw_reach
		p._cuts = pierce
		p.life = 6.0
		if perks.has("buzzsaw"):
			p.hang = BUZZ_HANG


## A returning axe is back in the Barbarian's hand.
func catch_axe(at: Vector3) -> void:
	caught += 1
	Sfx.play("catch", 0.35, randf_range(0.9, 1.1))
	Fx.impact(at, Color(1.0, 0.8, 0.5), 0.5)
	if perks.has("thunder_catch") and _thunder_cd <= 0.0:
		_thunder_catch()


## Thunder Catch: the caught axe comes down on the floor. Skeletons close round him are hurt
## and thrown back (only when there are some: an empty slam would just be noise).
func _thunder_catch() -> void:
	var near: Array[Actor] = []
	for a: Actor in Actor.all:
		if a.team == Team.UNDEAD and a.can_be_hit() and a.global_position.distance_to(global_position) < THUNDER_R + a.radius:
			near.append(a)
	if near.is_empty() or dead or Game.state != Game.State.PLAYING:
		return
	_thunder_cd = 0.35
	visual.attack()
	Fx.shockwave(global_position, Color(1.0, 0.72, 0.38), THUNDER_R + 0.4)
	Fx.shockwave(global_position, Color(1.0, 0.95, 0.8), THUNDER_R * 0.6)
	Fx.impact(global_position + Vector3.UP * 0.2, Color(1.0, 0.8, 0.5), 1.8)
	Fx.dust(global_position, 18)
	Sfx.play("slam", 0.45, 1.25)
	Game.shake(0.08)
	var dmg := damage * THUNDER_SHARE * Game.chain_damage()
	for a in near:
		var d := a.global_position - global_position
		d.y = 0.0
		a.take_damage(dmg, d.normalized() if d.length_squared() > 0.01 else -global_transform.basis.z, 12.0)
		Fx.sparks(a.center(), Color(1.0, 0.85, 0.55))
	Game._teach("barbarian_thunder", "THUNDER CATCH: catch your axe by skeletons!")


## Shadow Step: the shadow stands where this dash began.
func _shadow_step() -> void:
	if not is_instance_valid(_shadow):
		_shadow = ShadowStep.make(self)
	_shadow.appear(global_position, rotation.y)
	Game._teach("rogue_shadow", "SHADOW STEP: each dash leaves a knife shadow!")


## Frost Orbit: while the Mage moves in a fight, ice orbs circle round, chilling and hurting
## every skeleton they pass through (each skeleton at most twice a second).
func _update_orbit(delta: float) -> void:
	var on := (_moving or _dash_left > 0.0) and not dead and down_left <= 0.0 and Game.state == Game.State.PLAYING and Game.alive_enemies > 0
	_orbit_on = move_toward(_orbit_on, 1.0 if on else 0.0, delta * (5.0 if on else 3.0))
	if _orbit == null:
		if not on:
			return
		_build_orbit()
	_orbit.visible = _orbit_on > 0.02
	if not _orbit.visible:
		return
	_orbit_a = fmod(_orbit_a + ORBIT_SPIN * delta, TAU)
	_orbit.global_rotation = Vector3(0, _orbit_a, 0)
	for ice: Node3D in _orbit_ice:
		if is_instance_valid(ice):
			ice.rotation.y += delta * 5.0   # (v604: each shard spins as it circles)
	var k := 0.4 + 0.6 * _orbit_on
	_orbit.scale = Vector3(k, 1.0, k)
	if _orbit_on < 0.6:
		return
	var now := Time.get_ticks_msec()
	var dmg := damage * ORBIT_SHARE * Game.chain_damage()
	for m: Node3D in _orbit.get_children():
		var at := m.global_position
		for a: Actor in Actor.all:
			if a.team != Team.UNDEAD or not a.can_be_hit():
				continue
			var d := a.global_position - at
			d.y = 0.0
			if d.length() > 0.45 + a.radius:
				continue
			var key := a.get_instance_id()
			if int(_orbit_next.get(key, 0)) > now:
				continue
			_orbit_next[key] = now + 500
			var away := a.global_position - global_position
			away.y = 0.0
			a.take_damage(dmg, away.normalized() if away.length_squared() > 0.01 else d, 2.5)
			if not a.dead and a is Enemy:
				(a as Enemy).chill(1.2)
			Fx.sparks(at, ORBIT_COL)
			Game._teach("mage_orbit", "FROST ORBIT: keep moving to chill skeletons!")
			break   # (an orb can't spend itself on one crowd in a single frame)


func _build_orbit() -> void:
	_orbit = Node3D.new()
	_orbit.name = "FrostOrbit"
	_orbit.position = Vector3(0, 1.0, 0)
	add_child(_orbit)
	# v604 (review of 598, fix 6: "Frost Orbit orbs are cyan balls with dark rims that read as
	# bombs"): each is a spinning shard of ice, pale and lit, in a soft frost glow with a
	# frost trail, and no dark rim (the round orb was the Mage's own shot, ink rim and all).
	var glow := ShotLook.hero_mat(ShotLook.K_GLOW, Color(ORBIT_COL.r, ORBIT_COL.g, ORBIT_COL.b, 0.6), true)
	var tail := ShotLook.hero_mat(ShotLook.K_TAIL, Color(ORBIT_COL.r, ORBIT_COL.g, ORBIT_COL.b, 0.65))
	_orbit_ice.clear()
	for i in ORBIT_N:
		var a := TAU * i / ORBIT_N
		var m := Node3D.new()
		_orbit.add_child(m)
		m.position = Vector3(cos(a), 0, sin(a)) * ORBIT_R
		m.rotation.y = -a   # its tail trails round the circle behind it
		ShotLook._put(m, ShotLook._card, glow, Vector3(0.95, 0.95, 1.0))
		ShotLook._put(m, ShotLook._flat, tail, Vector3(0.34, 1.0, 1.3), Vector3(0, 0, 0.62))
		var ice := MeshInstance3D.new()
		ice.mesh = _ice_shard()
		ice.material_override = _ice_mat()
		ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ice.rotation = Vector3(0.5, a, 0.35)
		m.add_child(ice)
		_orbit_ice.append(ice)


var _orbit_ice: Array = []
static var _ice_mesh: ArrayMesh
static var _ice_material: StandardMaterial3D

## A six-sided ice shard, pointed at both ends, each face flat (lit on its own).
static func _ice_shard() -> ArrayMesh:
	if _ice_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := Vector3(0, 0.34, 0)
		var bot := Vector3(0, -0.26, 0)
		for i in 6:
			var p0 := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.16
			var p1 := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0)) * 0.16
			for v in [top, p1, p0, bot, p0, p1]:
				st.add_vertex(v)
		st.generate_normals()
		_ice_mesh = st.commit()
	return _ice_mesh


static func _ice_mat() -> StandardMaterial3D:
	if _ice_material == null:
		_ice_material = StandardMaterial3D.new()
		_ice_material.albedo_color = Color(0.82, 0.96, 1.0)
		_ice_material.emission_enabled = true
		_ice_material.emission = Color(0.35, 0.75, 1.0)
		_ice_material.emission_energy_multiplier = 0.9
		_ice_material.roughness = 0.15
		_ice_material.metallic_specular = 0.9
		_ice_material.rim_enabled = true
		_ice_material.rim = 0.8
		_ice_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _ice_material

## Static Shots (version 307): a spark of lightning jumps from `a` to the nearest other
## skeleton (and on again with a second pick). Called on a hero shot's or swing's hit.
func spark_from(a: Actor) -> void:
	if form != null:
		form.on_hit(a)
	if relic_fight != null:
		relic_fight.on_hit(a)
	var jumps := int(perks.get("spark", 0))
	if jumps <= 0 or a == null or not is_instance_valid(a) or Game.state != Game.State.PLAYING:
		return
	var now := Time.get_ticks_msec()
	if now - _spark_ms < SPARK_GAP_MS:
		return
	var from := a.center()
	var done: Array[Actor] = [a]
	var dmg := damage * SPARK_SHARE * Game.chain_damage()
	for j in jumps:
		var best: Actor = null
		var best_d := SPARK_R * SPARK_R
		for b: Actor in Actor.all:
			if b.team != Team.UNDEAD or not b.can_be_hit() or done.has(b):
				continue
			var dd := Vector2(b.global_position.x - from.x, b.global_position.z - from.z).length_squared()
			if dd < best_d:
				best_d = dd
				best = b
		if best == null:
			break
		_spark_ms = now
		var to := best.center()
		Fx.zap(from, to, SPARK_COL)
		var push_dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
		best.take_damage(dmg, push_dir.normalized() if push_dir.length_squared() > 0.01 else Vector3.FORWARD, 1.5)
		done.append(best)
		from = to
	if done.size() > 1:
		Sfx.play("zap", 0.35, randf_range(0.9, 1.15))
		Game._teach("spark", "STATIC SHOTS: hits throw lightning onward!")


## Storm Bounce (version 308): a shot bouncing off a wall or pillar throws lightning at the
## two skeletons nearest the spot.
func storm_bounce(at: Vector3) -> void:
	if not perks.has("storm_bounce") or Game.state != Game.State.PLAYING:
		return
	var now := Time.get_ticks_msec()
	if now - _storm_ms < STORM_GAP_MS:
		return
	var near: Array = Actor.all.filter(func(b: Actor) -> bool:
		return b.team == Team.UNDEAD and b.can_be_hit() and Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() < STORM_R)
	if near.is_empty():
		return
	near.sort_custom(func(x: Actor, y: Actor) -> bool: return x.global_position.distance_squared_to(at) < y.global_position.distance_squared_to(at))
	_storm_ms = now
	var from := Vector3(at.x, 1.0, at.z)
	var dmg := damage * SPARK_SHARE * 1.5 * Game.chain_damage()
	for b: Actor in near.slice(0, 2):
		var to := b.center()
		Fx.zap(from, to, SPARK_COL)
		var push_dir := Vector3(to.x - from.x, 0.0, to.z - from.z)
		b.take_damage(dmg, push_dir.normalized() if push_dir.length_squared() > 0.01 else Vector3.FORWARD, 2.0)
	Sfx.play("zap", 0.45, 0.85)
	Game._teach("storm_bounce", Heroes.shot_words("STORM BOUNCE: bounced shots throw lightning!", hero_id))


## Spinning Bones (version 307): bone blades circling the hero in every fight, each cutting a
## skeleton it touches at most every BONES_EVERY_MS.
func _update_bones(delta: float) -> void:
	var on := not dead and down_left <= 0.0 and Game.state == Game.State.PLAYING and Game.alive_enemies > 0
	var n := 1 + int(perks.get("orbit", 0))
	if _bones == null or _bones_n != n:
		if not on and _bones == null:
			return
		_build_bones(n)
	_bones.visible = on
	if not on:
		return
	_bones_a = fmod(_bones_a - BONES_SPIN * delta, TAU)
	_bones.global_rotation = Vector3(0, _bones_a, 0)
	var now := Time.get_ticks_msec()
	var dmg := damage * BONES_SHARE * Game.chain_damage()
	for m: Node3D in _bones.get_children():
		var at := m.global_position
		for a: Actor in Actor.all:
			if a.team != Team.UNDEAD or not a.can_be_hit():
				continue
			var d := a.global_position - at
			d.y = 0.0
			if d.length() > 0.5 + a.radius:
				continue
			var key := a.get_instance_id()
			if int(_bones_next.get(key, 0)) > now:
				continue
			_bones_next[key] = now + BONES_EVERY_MS
			var away := a.global_position - global_position
			away.y = 0.0
			a.take_damage(dmg, away.normalized() if away.length_squared() > 0.01 else d, 2.0)
			if perks.has("thunder_bones"):
				spark_from(a)   # Thunder Bones (version 308)
			Fx.sparks(at, BONE_COL)
			Sfx.play("swing", 0.2, 1.7)
			Game._teach("orbit", "SPINNING BONES: walk into skeletons to cut!")
			break


func _build_bones(n: int) -> void:
	if _bones:
		_bones.queue_free()
	_bones_n = n
	_bones = Node3D.new()
	_bones.name = "SpinningBones"
	_bones.position = Vector3(0, 0.9, 0)
	add_child(_bones)
	ShotLook._shaders()
	# A cartoon bone (a shaft with two knobs at each end) lying along the circle, with a
	# pale streak trailing behind it so the spin reads.
	var bone := U.mat(BONE_COL, 0.6, 0.6)
	var tail := ShotLook.hero_mat(ShotLook.K_TAIL, Color(BONE_COL.r, BONE_COL.g, BONE_COL.b, 0.6))
	for i in n:
		var ang := TAU * i / n
		var m := Node3D.new()
		_bones.add_child(m)
		m.position = Vector3(cos(ang), 0, sin(ang)) * BONES_R
		m.rotation.y = -ang   # its length along the circle
		var shaft := U.cylinder(m, 0.08, 0.64, bone)
		shaft.rotation.x = PI / 2.0
		shaft.position = Vector3.ZERO
		for z in [-0.32, 0.32]:
			for x in [-0.08, 0.08]:
				U.sphere(m, 0.105, bone, Vector3(x, 0, z))
		ShotLook._put(m, ShotLook._flat, tail, Vector3(0.36, 1.0, 1.1), Vector3(0, -0.05, 0.75))


## Phantom Dash (version 307): each skeleton the dash passes through is cut once.
func _phantom_cuts() -> void:
	for a: Actor in Actor.all.duplicate():
		if a.team != Team.UNDEAD or not a.can_be_hit() or _phantom_cut.has(a):
			continue
		var d := a.global_position - global_position
		d.y = 0.0
		if d.length() > radius + a.radius + 0.45:
			continue
		_phantom_cut.append(a)
		var side := d - _dash_dir * d.dot(_dash_dir)
		a.take_damage(damage * PHANTOM_MULT * Game.chain_damage(), side.normalized() if side.length_squared() > 0.01 else _dash_dir, 6.0)
		if perks.has("frost_ghost") and a is Enemy and not a.dead:
			(a as Enemy).freeze_solid(FROST_GHOST_TIME)   # Frost Ghost (version 308)
		Fx.impact(a.center(), Color(0.75, 0.6, 1.0), 1.6)
		Sfx.play("swing", 0.6, 1.3)
		Game._teach("phantom", "PHANTOM DASH: dash through skeletons to cut!")


## Blazing Dash (version 307): a line of fire patches from where the dash began to where it ended.
func _blaze_trail() -> void:
	var path := global_position - _dash_from
	path.y = 0.0
	var steps := maxi(1, int(path.length() / BLAZE_STEP))
	var dps := maxf(burn_dps, 6.0 + 0.4 * damage)
	for i in steps + 1:
		FirePatch.spawn_hero(_dash_from + path * (float(i) / steps), 0.8, 2.5, dps)
	Game._teach("blaze_dash", "BLAZING DASH: lead skeletons over the fire!")


## Cold Snap (version 307): the special freezes every skeleton near the hero solid.
func _cold_snap() -> void:
	Fx.shockwave(global_position, Enemy.ICE_COL, COLD_SNAP_R)
	Fx.magic(center(), Enemy.ICE_COL, 20)
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and a.can_be_hit() and a.global_position.distance_to(global_position) < COLD_SNAP_R + a.radius:
			(a as Enemy).freeze_solid(COLD_SNAP_TIME)


func take_damage(amount: float, direction: Vector3, push: float, crit := false) -> void:
	if not can_be_hit():
		return
	if Game.bench:
		health = max_health   # the SPEED TEST hero takes hits (and shows them) but can't fall
	if ward > 0:
		ward -= 1
		Game.report_event("ward")
		_invulnerable = 0.7
		Fx.magic(center(), Color(0.8, 0.9, 1.0), 24)
		if perks.has("glacier"):
			# Glacier: the blocked hit freezes every skeleton nearby.
			Fx.shockwave(global_position, Color(0.6, 0.9, 1.0), 5.0)
			for a: Actor in Actor.all:
				if a is Enemy and a.can_be_hit() and a.global_position.distance_to(global_position) < 5.0 + a.radius:
					(a as Enemy).chill(2.5)
		Sfx.play("upgrade", 0.6)
		Game.shake(0.2)
		return
	# Version 295 (deep review fix 2): no single hit takes more than 45% of the hero's full
	# health. On the deep floors one bomber blast was 86 against a Mage's 80: dead from full,
	# with nothing learned. Now it takes at least three hits to fall from full health.
	var scaled := minf(amount * Game.damage_scale() * (1.0 - armor), max_health * HIT_CAP)
	if second_wind and scaled >= health:
		second_wind = false
		Game.report_event("second_wind")
		health = max_health * 0.5
		_invulnerable = 2.0
		Fx.magic(center(), Color(1, 0.9, 0.5), 50)
		Sfx.play("victory", 0.6)
		Game.shake(0.4)
		Game.hud.banner("Second Wind!", Color(1, 0.9, 0.5))
		return
	if Game.race and scaled >= health:
		_knock_down()
		return
	# Version 169 (teaching review, change 2): nobody falls in the tutorial. A hit that would
	# end it leaves the hero on 1 health instead, so the first run always ends in a win.
	if Game.first_run and Game.floor_num == 1 and scaled >= health:
		scaled = maxf(0.0, health - 1.0)
	var before := health
	super.take_damage(scaled, direction, push, crit)
	Game.report_damage(before - health)
	if health < before:
		_hurt_ms = Time.get_ticks_msec()
		AuraThings.react_in(self, "hit")   # (re-score 2 fix 2: they shiver)
	if dead:
		return
	Sfx.play("hurt")
	# Version 671 (12-critic review of 662, fix 1: "the hero flinches"): the hurt hero's body
	# gives a step along the blow and rocks back from it, then rights itself (a bigger blow
	# a little further), with the red flush of CharacterVisual.hit.
	if visual and health < before:
		var big := clampf((before - health) / maxf(max_health * 0.2, 1.0), 0.0, 1.0)
		visual.flinch(direction, 0.22 + 0.16 * big, 0.26 + 0.14 * big)
	if before - health >= max_health * 0.12:
		Music.duck(7.0)
	if Game.vibration:
		Input.vibrate_handheld(45)
	Game.shake(0.35)
	Game.hit_stop(0.06)
	_invulnerable = 0.7


## Crypt Race: a hit that would end the run knocks the hero down instead. They lie still for
## Race.DOWN_TIME (the rival keeps going), then get up with Race.GET_UP of their health and
## a shove that clears the skeletons round them.
func _knock_down() -> void:
	health = 0.0
	down_left = Race.DOWN_TIME
	_dash_left = 0.0
	_spin_left = 0.0
	knockback = Vector3.ZERO
	visual.set_visible_blink(true)
	visual.knock_down()
	Sfx.play("hurt")
	Sfx.play("vo_lose", 0.6)
	if Game.vibration:
		Input.vibrate_handheld(120)
	Game.shake(0.6)
	Game.race_knocked_down()


func _lie_down(delta: float) -> void:
	var was := ceili(down_left)
	down_left -= delta
	# The getting-up count ticks down on screen: 3, 2, 1.
	if ceili(down_left) < was and down_left > 0.0:
		Game.race_down_tick(ceili(down_left))
	move_by(Vector3.ZERO, delta)
	# The health bar fills as they get their breath back.
	health = max_health * Race.GET_UP * clampf(1.0 - down_left / Race.DOWN_TIME, 0.0, 1.0)
	if down_left > 0.0:
		return
	down_left = 0.0
	health = max_health * Race.GET_UP
	_invulnerable = 1.6
	visual.stand_up()
	Fx.shockwave(global_position, Color(0.4, 0.95, 1.0), 4.0)
	Fx.magic(center(), Color(0.5, 0.95, 1.0), 30)
	Sfx.play("upgrade", 0.7)
	for a: Actor in Actor.all:
		if a is Enemy and not a.dead and not (a as Enemy).is_boss:
			var d := a.global_position - global_position
			d.y = 0.0
			if d.length() < 4.0:
				a.knockback += (d.normalized() if d.length() > 0.01 else Vector3.FORWARD) * 10.0
	Game.race_got_up()


## Grave Aura (a Curse mastery reward): a slow red glow on the floor under the hero.
func _build_aura() -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1
	disc.bottom_radius = 1.1
	disc.height = 0.02
	disc.radial_segments = 32
	var m := MeshInstance3D.new()
	m.mesh = disc
	var mat := U.unlit(Color(0.9, 0.12, 0.15, 0.22))
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, 0.03, 0)
	add_child(m)
	_aura = m


const GLOW_RING_R := 1.7

## A dark disc with a ring in the hero's own colour at their feet, so you can always find
## your hero from above, even in a crowd of skeletons on a bright floor.
func _build_feet_marker(col: Color, col2: Variant = null, fx := "flow", tier := 0, power := 1.0) -> void:
	var disc := U.cylinder(self, 0.6, 0.01, U.unlit(Color(0, 0, 0, 0.4)), Vector3(0, 0.02, 0))
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rings.append(disc)
	# Version 172: a ring of light with its Glow's own shape (LookFx.ring), not a flat hoop.
	# (Dec 9 cosmetic look-over fix 2: at 1.15 the ring sat under the hero's own body, so
	# in a fight a Glow was a thin line round the boots and its shape never showed)
	var ring := LookFx.ring(col, col2, fx, GLOW_RING_R, 0.48, power, tier)
	ring.name = "GlowRing"   # (v710: a look put on in a run swaps it, wear_now)
	ring.position = Vector3(0, 0.04, 0)
	add_child(ring)
	_rings.append(ring)


## Version 386 (visual review of v383, fix 3: always find your hero): with skeletons
## pressing in, a bright ring in the "this is you" colour shows at the hero's feet, drawn
## over everything (skulls, bars, numbers), so the hero is found at a glance in a crowd. It
## fades in only while two or more skeletons are close, so open floor stays calm.
var _find_ring: MeshInstance3D
var _find_k := 0.0
var _find_t := 0.0
static var _find_tex: ImageTexture
static var _find_sh: Shader
const FIND_NEAR := 2.6
const FIND_BOSS := 4.5
const FIND_SIZE := 1.9

## (766 review fix 2) The colour of the hero's rings in a fight: their own ring colour, lifted
## toward white so it reads on dark floors (the see-through figure keeps the lime).
func ring_ink() -> Color:
	return Color(xray_tint).lerp(Color.WHITE, 0.3)


func _build_find_ring() -> void:
	if _find_tex == null:
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
				var rim := clampf((1.0 - absf(d - 0.83) / 0.14) * 1.6, 0.0, 1.0)   # v390: thicker
				var halo := clampf(1.0 - absf(d - 0.84) / 0.2, 0.0, 1.0) * 0.4
				img.set_pixel(x, y, Color(1, 1, 1, maxf(rim, halo)))
		_find_tex = ImageTexture.create_from_image(img)
	# v437 (12-critic review fix 2): the ring was pale cyan and drawn over the hero's own body
	# (read as a glass disc or a halo across the chest). It is in the hero's own colour now,
	# and the hero's stencil mark (character_visual.gd _with_xray) keeps it off every pixel of
	# the hero: it shows over skeletons and floor around the feet only.
	if _find_sh == null:
		_find_sh = Shader.new()
		_find_sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
stencil_mode read, compare_greater, 2;
uniform vec4 col : source_color = vec4(1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float k = 1.0;
void fragment() { ALBEDO = col.rgb; ALPHA = texture(tex, UV).a * k; }
"""
	var m := ShaderMaterial.new()
	m.shader = _find_sh
	m.set_shader_parameter("col", ring_ink())   # (766 review fix 2: "every hero's ring turns the same lime in a crowd": the hero's own colour, lifted)
	m.set_shader_parameter("tex", _find_tex)
	m.render_priority = 20
	_find_ring = U.floor_quad(self, Vector2(FIND_SIZE, FIND_SIZE), m, Vector3(0, 0.08, 0))
	_find_ring.visible = false
	_rings.append(_find_ring)


## Round-2 fix 5: how far the hero's edge has warmed for the chain (0 below x2, 0.5 from x2,
## 1 at a full chain), and the embers that rise off the hero at a full chain.
var _chain_k := 0.0
var _ember_t := 0.0
const CHAIN_EMBER_EVERY := 0.16


func _update_find_ring(delta: float) -> void:
	if _find_ring == null:
		return
	var crowd := 0
	if Game.state == Game.State.PLAYING:
		for a: Actor in Actor.all:
			if a is Enemy and not a.dead:
				var d2 := a.global_position.distance_squared_to(global_position)
				# v390 (review v388 fix 2): a boss close by counts as a crowd, so the ring
				# shows while its body hangs over the hero.
				if d2 < FIND_NEAR * FIND_NEAR or ((a as Enemy).is_boss and d2 < FIND_BOSS * FIND_BOSS):
					crowd += 2 if (a as Enemy).is_boss else 1
	_find_k = move_toward(_find_k, 1.0 if crowd >= 2 else 0.0, delta * 3.0)
	if visual != null:
		_star_k = move_toward(_star_k, 1.0 if _star_left > 0.0 else 0.0, delta * (8.0 if _star_left > 0.0 else 2.5))
		_star_left = maxf(_star_left - delta, 0.0)
		# (Round-2 review fix 5: the edge warms toward ember from Chain x2 and burns at a full chain)
		_chain_k = move_toward(_chain_k, ChainSpine.tier(Game.chain) * 0.5 if Game.state == Game.State.PLAYING else 0.0, delta * 3.0)
		visual.you_rim_k(_find_k, _star_k, _chain_k)   # (v501: the white-gold edge burns brighter in a crowd)
		# (round-3 fix 2, "show the chain on the hero": a few embers already from the first heat
		# step, x1.5, a slow trickle; the full stream at a full chain)
		if _chain_k > 0.4 and not dead:
			_ember_t -= delta
			if _ember_t <= 0.0:
				var full := _chain_k > 0.9
				_ember_t = CHAIN_EMBER_EVERY if full else CHAIN_EMBER_EVERY * 2.5
				Fx.magic(global_position + Vector3(randf_range(-0.35, 0.35), randf_range(0.5, 1.6), randf_range(-0.35, 0.35)), ChainSpine.EMBER, 2 if full else 1)
	if _you_disc != null:
		_you_disc.visible = Game.state == Game.State.PLAYING and Game._lobby < 0.5 and not dead
		(_you_disc.material_override as StandardMaterial3D).albedo_color.a = lerpf(0.55, 0.8, _find_k)
	_find_ring.visible = _find_k > 0.01 and not in_mirror   # (it is drawn through walls)
	if _find_ring.visible:
		_find_t += delta
		var beat := 0.85 + 0.15 * sin(_find_t * 6.0)
		(_find_ring.material_override as ShaderMaterial).set_shader_parameter("k", _find_k * beat)
		_find_ring.scale = Vector3.ONE * (1.0 + 0.05 * sin(_find_t * 6.0))


## Version 501 (review of 499, fix 2, "hero never lost, part 2"): a soft white-gold pool of
## light on the floor under the hero in a fight, the colour of their new edge light (no floor
## or skeleton uses it), so the spot where the hero stands is the brightest on the floor.
var _you_disc: MeshInstance3D
static var _you_disc_tex: ImageTexture

func _build_you_disc() -> void:
	if _you_disc_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
				var fill := clampf((1.0 - d) / 0.4, 0.0, 1.0) * 0.16   # (v715: 0.4; a lime pool under the feet read as the old sticker's fill)
				var edge := clampf(1.0 - absf(d - 0.8) / 0.12, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, maxf(fill, edge)))
		_you_disc_tex = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _you_disc_tex
	m.albedo_color = Color(ring_ink(), 0.42)   # (766 review fix 2: the hero's own colour, not the shared lime)   # (v715: the "you" colour lives at the feet now, a soft lime ring, not a line round the body)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_you_disc = U.floor_quad(self, Vector2(1.7, 1.7), m, Vector3(0, 0.035, 0))
	_you_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_you_disc.visible = false
	_rings.append(_you_disc)


## Hero Mastery level 10: a thin gold ring just inside the one in the hero's colour.
func _build_gold_ring(col := Color(1.0, 0.82, 0.32)) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.4
	torus.outer_radius = 0.46
	torus.rings = 32
	torus.ring_segments = 4
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = U.unlit(Color(col.r, col.g, col.b, 0.95))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0, 0.045, 0)
	ring.scale = Vector3(1, 0.12, 1)
	add_child(ring)
	_rings.append(ring)


## Gold sparkles that drift up from the hero and hang in the air behind them as they
## run: a Master can be told apart at a glance. One small emitter, so it costs little.
## Dec 16 fix 5: a worn Glow's light rising round the hero (Fx.glow_trail), not only its ring.
func _build_glow_trail(def: Dictionary) -> void:
	for n in get_children():
		if n.name.begins_with("GlowTrail"):
			_rings.erase(n)
			remove_child(n)
			n.queue_free()
	if not def.get("glow_on", false) or not _master_aura.is_empty():
		return   # (an aura's own trail owns the space round the hero)
	var p := Fx.glow_trail(str(def.get("ring_fx", "flow")), Color(def.ring), def.get("ring2"), int(def.get("ring_tier", 0)), true)
	add_child(p)
	_rings.append(p)


func _build_sparkles() -> void:
	var p := Fx.sparkle_trail(Color(1.0, 0.86, 0.45))
	p.position = Vector3(0, 0.15, 0)   # rising from the rings at the hero's feet
	add_child(p)
	_rings.append(p)


## A Master aura's trail of light (Fx.motif).
func _build_motif() -> void:
	var p := Fx.aura_motif(_master_aura, 1.4, true, true)   # bigger: seen from far above (Dec 13 aura fix 2: its things, as on the Style screen, sized for the fight camera)
	p.name = "AuraMotif"   # (v710: wear_now swaps it)
	add_child(p)
	_rings.append(p)
	for c in p.get_children():
		if c is MultiMeshInstance3D and str(_master_aura.get("motif", "")) == "bonechain":
			_chain_mat = (c as MultiMeshInstance3D).material_override as ShaderMaterial
	# Versions 172-174: the aura's light round the hero, grander with its grade (LookFx.aura_fx).
	var fx := LookFx.aura_fx(_master_aura)
	add_child(fx)
	_rings.append(fx)
	_aura_fx = fx
	LookFx.mark_as_hero(p)   # (Dec 14 aura fix 6: the see-through hero never paints over them)
	LookFx.mark_as_hero(fx)
	# (Version 182: no second floor shape here. LookFx.aura_fx's mark() is the aura's shape;
	# both drawn on the same spot cost twice the drawing and flickered.)


## Version 254: the Bone Chain aura burns as far as the run's Bone Chain has climbed (gold,
## then red-hot, like the spine on the screen). Off a run (the title) it lights link by link.
func _update_chain_aura(delta: float) -> void:
	var playing := Game.state == Game.State.PLAYING
	_chain_mat.set_shader_parameter("demo", 0.0 if playing else 1.0)
	var want := clampf((Game.chain - 1.0) / maxf(Game.chain_max() - 1.0, 0.01), 0.0, 1.0) if playing else 0.0
	_chain_lit = move_toward(_chain_lit, want, delta * (3.0 if want > _chain_lit else 1.5))
	_chain_mat.set_shader_parameter("lit", _chain_lit)


## The dash trail: the aura's colour (as its outline is drawing it right now), gold for a
## Master, otherwise blue.
func _trail_color() -> Color:
	if not _master_aura.is_empty():
		return HeroStyle.aura_ink(_master_aura, Time.get_ticks_msec() / 1000.0)
	return Color(1.0, 0.8, 0.35) if _master else Color(0.45, 0.8, 1.0)


## The dash ring's colour: a Master aura's first colour, otherwise light blue.
func _dash_color() -> Color:
	return _master_aura.get("ink", Color(0.5, 0.85, 1.0)) if not _master_aura.get("cycle", false) else Color(0.62, 0.7, 1.0)


## A ring around that one: bright when the dash is ready, faint while it recharges.
func _build_dash_ring() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.72
	torus.rings = 32
	torus.ring_segments = 4
	_dash_ring = MeshInstance3D.new()
	_dash_ring.mesh = torus
	_ring_mat = U.unlit(Color(_dash_color(), 0.55)).duplicate()   # its own: its glow is animated
	_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_dash_ring.material_override = _ring_mat
	_dash_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dash_ring.position = Vector3(0, 0.05, 0)
	_dash_ring.scale = Vector3(1, 0.15, 1)
	add_child(_dash_ring)


func _update_dash_ring() -> void:
	if _aura:
		var s := 1.0 + sin(Time.get_ticks_msec() * 0.002) * 0.08
		_aura.scale = Vector3(s, 1, s)
	if _dash_ring == null:
		return
	var can_dash := dash_ready()
	var a := 0.12 + 0.12 * (1.0 - clampf(_dash_cooldown / dash_cooldown_time, 0.0, 1.0))
	if can_dash:
		a = 0.45 + sin(Time.get_ticks_msec() * 0.006) * 0.1
	_ring_mat.albedo_color.a = a
	var was_ready := _ring_was_ready
	_ring_was_ready = can_dash
	if can_dash and not was_ready:
		Fx.magic(global_position + Vector3.UP * 0.2, _dash_color(), 10)


## Slowed to 60% speed for a moment (Frost Wraith beams).
func chill(seconds: float) -> void:
	if chill_left <= 0.0:
		Fx.magic(center(), Color(0.6, 0.9, 1.0), 16)
		Game.hud.status_at_hero("CHILLED!", Color(0.6, 0.9, 1.0))
	chill_left = maxf(chill_left, seconds)


## Silenced inside a Hush Keeper's circle (version 271): no shots or swings while
## `hush_left` lasts. The circle tops it up every frame the hero is inside.
func hush(seconds: float) -> void:
	if dead:
		return
	if hush_left <= 0.0:
		Fx.magic(global_position + Vector3.UP * 1.3, HushCircle.TEAL, 10)
		if _hush_said <= 0.0:
			Game.hud.status_at_hero("HUSHED! STEP OUT!", HushCircle.TEAL)
		_hush_said = 3.0
	hush_left = maxf(hush_left, seconds)


## Wading in the Sand Pharaoh's sand (version 274): slower while `mired_left` lasts. The
## sand tops it up every frame the hero is in it.
func mire(seconds: float) -> void:
	if dead:
		return
	if mired_left <= 0.0 and _mired_said <= 0.0:
		Game.hud.status_at_hero("SINKING IN SAND! GET OUT!", SandMound.SAND)
		_mired_said = 4.0
	mired_left = maxf(mired_left, seconds)


## Held in place by roots for a moment (Rootbinders and the Sporemother). A dash tears free.
func snare(seconds: float) -> void:
	if not can_be_snared():
		return
	if snare_left <= 0.0:
		Game.hud.status_at_hero("ROOTED! DASH FREE!", RootCrawl.LIME)
	snare_left = maxf(snare_left, seconds)
	Game.buzz(30)


## Frozen solid in the Blizzard (version 243): held like roots, in a block of ice. A dash
## breaks it.
func freeze(seconds: float) -> void:
	if not can_be_snared() or dead:
		return
	snare_left = maxf(snare_left, seconds)
	if _ice == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.9, 1.0, 0.45)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.35, 0.6, 0.85)
		m.emission_energy_multiplier = 0.6
		m.roughness = 0.1
		m.metallic_specular = 1.0
		_ice = MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(1.25, 2.0, 1.25)
		_ice.mesh = b
		_ice.material_override = m
		_ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ice.position = Vector3(0, 1.0, 0)
		add_child(_ice)
	_ice.visible = true
	_ice.rotation.y = randf_range(-0.4, 0.4)
	Fx.magic(center(), Color(0.75, 0.92, 1.0), 22)
	Sfx.play("crack", 0.7, 0.8)
	Game.hud.status_at_hero("FROZEN! DASH FREE!", Color(0.6, 0.9, 1.0))
	Game.buzz(40)


func _thaw() -> void:
	if _ice:
		_ice.visible = false


## False while held already, or just after getting free (see snare_guard).
func can_be_snared() -> bool:
	return snare_left <= 0.0 and snare_guard <= 0.0


## Refills Bone Ward and the healing allowances at the start of each room.
func new_room() -> void:
	ward = ward_max
	harvest_left = max_health * Upgrades.pct("harvest", 2) * harvest_heal / 2.0   # harvest_heal is 2 per pick
	kill_heal_left = max_health * 0.04 * heal_on_kill   # heal_on_kill: 2 for the Barbarian
	siphon_left = max_health * Upgrades.pct("siphon", 1) * perks.get("siphon", 0)   # (the card's "up to")
	_orbit_next.clear()
	if form != null:
		form.new_room()
	if relic_fight != null:
		relic_fight.new_room()


## A faint bubble around the hero while Bone Ward is up.
func _update_ward_bubble() -> void:
	if ward <= 0 or dead:
		if _ward_bubble:
			_ward_bubble.visible = false
		return
	if _ward_bubble == null:
		var mat := U.unlit(Color(0.7, 0.85, 1.0, 0.18))
		_ward_bubble = U.sphere(self, 0.95, mat, Vector3(0, 1.0, 0))
		_ward_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ward_bubble.visible = true
	var s := 1.0 + sin(Time.get_ticks_msec() * 0.004) * 0.04
	_ward_bubble.scale = Vector3(s, s, s)


func _on_death() -> void:
	# The rings at the hero's feet go with them, so none is left floating on the end screen.
	for r in _rings:
		r.visible = false
	if _dash_ring:
		_dash_ring.visible = false
	if _aura:
		_aura.visible = false
	visual.set_visible_blink(true)
	visual.die()
	Sfx.play("hurt")
	Game.shake(0.6)
	Game.on_hero_died()


## Hard-pass fix 1b (the slowest phones): the hero's see-through figure costs three more draws
## of each of the hero's pieces every frame, but shows only where something hides the hero.
## So it is drawn only while something may: every HIDE_EVERY s, lines from the hero's feet,
## middle and head (where the hero is and a little ahead, where they're going) to the camera
## are tested against the room's tall pieces and the bodies about, and the figure stays on
## HIDE_HOLD s after the last one in the way.
const HIDE_EVERY := 0.08
const HIDE_AHEAD := 0.25
const HIDE_HOLD := 0.6
var _hide_t := 0.0
var _hide_hold := 0.0
var _hide_last := Vector3.INF


func _hide_watch(delta: float) -> void:
	if visual == null or not visual.xray:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	_hide_hold -= real
	_hide_t -= real
	if _hide_t > 0.0:
		return
	_hide_t = HIDE_EVERY
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := global_position
	var way := Vector3.ZERO if _hide_last == Vector3.INF else (at - _hide_last) * (HIDE_AHEAD / HIDE_EVERY)
	_hide_last = at
	if way.length() > 2.0:
		way = way.normalized() * 2.0
	if _may_be_hidden(at, at + way, cam.global_position) or _may_be_lost(at):
		_hide_hold = HIDE_HOLD
	visual.set_xray_live(_hide_hold > 0.0 or dead)


## Round-6 fix 3 ("fights you can read": "I still lose my hero in crowds", "the Tidecaller
## lands on the hero", "Chain Slam turns into grey mush with bodies"): the hero's line drawn
## over everything stays on, as well as while something stands in front, whenever the hero
## could be lost in the fight: a boss is up, SHOW_CROWD or more skeletons crowd round, the
## hero's own special is going off, or a big blast lands on or beside the hero (Fx, show_through).
const SHOW_CROWD := 3
const SHOW_CROWD_R := 2.4
static var _show_until := 0.0

## A big blast at `pos`, `reach` metres across, keeps the hero's line on over it for `hold` s
## (called by Fx's flashes, rings and blasts; cheap: one distance).
static func show_through(pos: Vector3, reach := 1.5, hold := 0.7) -> void:
	var h = Game.hero
	if h == null or not is_instance_valid(h) or Game.state != Game.State.PLAYING:
		return
	var d := Vector2(h.global_position.x - pos.x, h.global_position.z - pos.z).length()
	if d < reach + 1.2:
		_show_until = maxf(_show_until, Time.get_ticks_msec() / 1000.0 + hold)


func _may_be_lost(at: Vector3) -> bool:
	if Game.boss_fight_on() or Time.get_ticks_msec() / 1000.0 < _show_until:
		return true
	var n := 0
	for a: Actor in Actor.all:
		if a == self or not is_instance_valid(a) or a.dead or a.team != Team.UNDEAD:
			continue
		var p := a.global_position
		if Vector2(p.x - at.x, p.z - at.z).length() < SHOW_CROWD_R + a.radius:
			n += 1
			if n >= SHOW_CROWD:
				return true
	return false


func _may_be_hidden(at: Vector3, ahead: Vector3, eye: Vector3) -> bool:
	var pts: Array[Vector3] = [at + Vector3(0, 0.3, 0), at + Vector3(0, 1.0, 0), at + Vector3(0, 1.7, 0),
		ahead + Vector3(0, 0.5, 0), ahead + Vector3(0, 1.5, 0)]
	# everything that can stand in the way lies in the box round these lines
	var lane := AABB(eye, Vector3.ZERO)
	for p in pts:
		lane = lane.expand(p)
	lane = lane.grow(0.4)
	var boxes: Array[AABB] = []
	if Room.current != null and is_instance_valid(Room.current):
		for box in Room.current.tall_boxes():
			if lane.intersects(box):
				boxes.append(box.grow(0.15))
	for a: Actor in Actor.all:
		if a == self or not is_instance_valid(a) or a.dead or not a.is_inside_tree():
			continue
		var b := a.hide_box()
		if lane.intersects(b):
			boxes.append(b)
	for box in boxes:
		for p in pts:
			if box.intersects_segment(p, eye) != null:
				return true
	return false


## A quiet footstep every stride while the hero walks (not while sliding on ice or dashing):
## one of the ten recorded steps, a little higher or lower each time so they never repeat.
func _footsteps(metres: float) -> void:
	_step_left -= metres
	if _step_left <= 0.0:
		_step_left = STRIDE * randf_range(0.92, 1.08)
		Sfx.play("step", 0.22, randf_range(0.9, 1.1))
