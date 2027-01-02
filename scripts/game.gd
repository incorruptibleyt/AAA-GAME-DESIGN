extends Node
## The game manager (loaded automatically as "Game"). Runs the title screen, the rooms of
## a floor, blessing picks, the boss, and the win/lose screens. It builds the whole world
## from code, so there is nothing to set up by hand.

enum State { TITLE, PLAYING, UPGRADE, TRANSITION, PAUSED, DEAD, VICTORY }

const EASY_ROOMS := 2
const MEDIUM_ROOMS := 2
const HARD_ROOMS := 1
## Dec 24 2026 (review of 968, fix 1): those five layouts make four longer rooms (LongFloor).
const LongFloor := preload("res://scripts/long_floor.gd")
const Wakes := preload("res://scripts/crypt_wakes.gd")
const TUTORIAL_ROOMS := 2   # version 169: room 1 move and shoot, room 2 dash, then the boss
const SAVE_PATH := "user://save.cfg"
const SAVE_BACKUP := "user://save.cfg.bak"

## Version 336 (visual review fix 1): 52 degrees, was 58. From higher up the run camera saw
## the tops of hats and skulls; a little lower it sees the skeletons' faces and more of the
## hero's body, and the room still fits the same way (the follow math works from the angle).
const CAMERA_PITCH := 52.0
const CAMERA_FOV := 42.0

var state := State.TITLE
var world: Node3D
var hud: Hud
var hero: Hero
var boss: Enemy
var alive_enemies := 0
## Which floor of the crypt we're on. Each Skeleton King beaten takes you one floor deeper.
var floor_num := 1
## Coins kept between runs (spent in the Armory), and the ones picked up this run.
var coins := 0
var run_coins := 0
## Extra chance for skeletons to drop hearts, from the Armory's Lucky Bones.
var heart_bonus := 0.0

var _camera: Camera3D
var _cam_focus := Vector3.ZERO
## 0..1: how far the camera has moved in on the hero for the title screen's lobby.
var _lobby := 0.0
var _lobby_light: SpotLight3D
var _lobby_on := false
var _lobby_key: SpotLight3D
## Version 419 (re-review of v410, fix 9: "the new player's title is dark and empty"): the
## Skeleton King looms behind the title hero, half again their height, a red light behind
## him: the first boss, shown before the first run.
var _lobby_boss: CharacterVisual
var _lobby_red: OmniLight3D
var _shake := 0.0
var shake_scale := 1.0   # the Screen shake setting
var flash_scale := 1.0   # v219: the Flashes setting (full, reduced to 0.3, off)
var light_dark := false  # v219: Darkness: Light (the Eclipse dims a third as much)
var vibration := true    # the Vibration setting
var colorblind := false  # the Colour-blind setting (attack warnings, version 148)
var _run: Array = []
## Version 171: which layout each room of _run came from ("E3", "M12 +rows M4 +right M7",
## "Boss"), for the stuck reports.
var _run_ids: Array = []
var _room_index := 0
var _taken := {}
var rerolls := 1
var _kills := 0
var _run_time := 0.0
## v497 (review of 489, fix 8): the elite kinds whose name tag has been shown this run.
var elite_tags_done := {}
var _state_time := 0.0
var _state_before_pause := State.PLAYING
## Set when the app loses focus (or Back is pressed) during a room fade or boss intro, which
## can't pause; the game pauses as soon as play starts instead of starting without the player.
var _pause_wanted := false
## Counts rooms loaded, so a wait that began in one room never acts in the next.
var _room_serial := 0
## Stuck-room watchdog: seconds since a skeleton was last hit or killed, and the room
## whose clear has already started (so the watchdog never clears a room twice).
var _stall_time := 0.0
var _stall_step := 0
var _cleared_serial := -1
var _no_enemies_time := 0.0
## The save already had stats when the game opened, so this isn't the very first launch.
var _hit_stop_left := 0.0
var _choices: Array = []
var _exit_arrow: Node3D
var _start_blessing := {}
## A Lucky Start (from a Bone Drop) given at the start of this run, for its banner.
var _lucky_blessing := {}
## Bone Drops earned this run (drops.gd: at most Drops.MAX_PER_RUN).
var _drops_run := 0
## Feats (feats.gd) already done, or found this run: each check is one look-up.
var _feats_got := {}
var _floor_hits := 0   # hits taken before this floor began (Flawless)
var _continued_floor := -1   # the floor a CONTINUE came back to (no Flawless there)
var _room_special := 0   # specials used before this room began (Specialist: in one boss fight)
var _top_chain_t := 0.0   # seconds the chain has stayed at x3 (Iron Chain)
var _best_chain_hold := 0.0
var _best_chain4 := 1.0   # the best chain on floor 4 or deeper (Chain Lord)
## Feats done during a fight: shown at once, written to the save when the room ends (or the
## game leaves the screen), so a kill never waits on a save file.
var _feats_unsaved: Array[String] = []
var _feats_run: Array[String] = []   # won this run, for the reveal after it
var _feat_start := {}   # Feat stat -> its best when the run started (fix 4 of the 759 review)
var _today_start := {}   # today's goal id -> its count when the run started
var _room_hits := 0    # ...and before this room began (Untouched, Clean Kill)
## Bone Road bones (bone_road.gd): not yet in the save, and earned since the last end
## screen (which shows them). They're saved with the coins (_save_coins, after every room),
## so leaving the game mid-run never loses them.
var _road_unsaved := 0
var _road_shown := 0
## Hero Mastery points (hero_mastery.gd), kept like the bones: not yet saved, earned since
## the last end screen, and earned this whole run (for the run report), for _mastery_hero.
var _mastery_unsaved := 0
var _mastery_shown := 0
var _mastery_run := 0
var _mastery_callout := ""   # a mid-run level-up, for the blessing screen to show
var _mastery_hero := ""
var _env: Environment
## Run report: numbers collected during a run so Jesse can paste them back for balancing.
const KillChainFx := preload("res://scripts/kill_chain.gd")
## Build 947 (engine/README.md): once the game has loaded, our engine throws away its working
## notes on the scripts, so a script first loaded in the middle of a run would make it read
## that script's neighbours all over again. These are only ever fetched by load(): they are
## read with the rest at the start. (tools: engine/README.md says how to look for new ones.)
const LATE_SCRIPTS := [preload("res://scripts/face_camera.gd"), preload("res://scripts/lean_camera.gd"), preload("res://scripts/form_attack.gd"), preload("res://scripts/form_warm.gd"), preload("res://scripts/relic_fight.gd")]
const BUILD := "2027-01-01m"
var hit_source := ""
var _last_report := ""
var _rep := {}
var _fps_sum := 0.0
var _fps_n := 0
var _fps_low := 999.0
var _fps_t := 0.0
var _hitch_second := false   # a frame in this second took over 250 ms
## The longest single frame during play and where it was: a one-second "lowest" can't
## tell one long freeze from a slow second.
var _frame_us := 0
var _longest_ms := 0.0
var _longest_at := ""
var _longest_new := ""   # what appeared during the longest frame
var _added_now := {}
var _added_before := {}
var _spare_added := {}
var _high_graphics := true   # Medium or High: glow, outlines, colour grading
## Graphics: 3 High (everything), 2 Medium (no shadows or edge smoothing, a slightly smaller
## 3D picture), 1 Low (no glow or outlines either), 0 Low held at a steady 30 frames a second.
## A steady 30 looks smoother than a frame rate that jumps between 30 and 50.
const GRAPHICS_NAMES := ["Low · 30 FPS", "Low", "Medium", "High"]
var graphics_level := 3
## Every frame's length during play, in whole milliseconds,
## for the run report's "1% low": the frame rate of the slowest 1% of frames.
## (The last box holds 250 ms and longer.)
var _frame_hist := PackedInt32Array()
## The SPEED TEST is running (speed_test.gd): nothing is saved, so the test can't change
## coins, records, Mastery, the Bone Road or a saved run.
static var bench := false
var speed_card: Control   # the SPEED TEST's result card, while it shows
## Slow phones: until the player picks a graphics setting, the game watches the frame rate
## during play, and if it can't keep up it steps down a level by itself (and remembers it).
var _auto_graphics := false
var _auto_fps: Array[float] = []
var _auto_seen := 0
## The frame-rate check runs again for a minute after every 10 minutes of play, while the
## player hasn't chosen a setting: a phone that heats up in a long session slows down later.
var _auto_rewatch := false
var _auto_play_t := 0.0
## The robot's "slowphone" test sets this to pretend the phone is slow (-1 = really measure).
var fps_override := -1.0
## The opening animation while it plays.
var intro: Intro
var _back_ms := -10000   # when Back was last pressed on the title (twice to leave)
var _combo := 0
## Bone Chain: kills close together grow a multiplier on damage and coins.
## +0.1 per kill (+0.3 for elites), up to x3, gone after 2.5 s without a kill.
var chain := 1.0

func chain_max() -> float:
	return Upgrades.num("marrow") if hero and hero.perks.has("marrow") else 3.0


## Version 220 (v219 review): a "full chain" for the special's refund and Blood Rush is x3 for
## every build (Marrow's x4 cap made them harder to reach with an epic card).
const CHAIN_FULL := 3.0


## Fix 3 (Dec 19): the deep Armory upgrades the game reads (Long Chain, Second Look, Mender,
## Ready Special): their totals this run, {} in the Daily, Weekly and Race.
var _armory_bonus := {}

func _read_armory_bonus(cfg: ConfigFile) -> void:
	_armory_bonus = {}
	if daily or race or weekly:
		return
	for id in ["long_chain", "second_look", "mender", "ready_special"]:
		_armory_bonus[id] = Armory.total(cfg, id)


func chain_time() -> float:
	var t := 2.5 + (Upgrades.num("links") if hero and hero.perks.has("links") else 0.0) + float(_armory_bonus.get("long_chain", 0.0))
	if curses.has("longlinks"):
		t += Curses.num("longlinks")
	if curses.has("fragile"):
		t *= 0.5
	if _hourglass_out:
		t *= 0.4
	if hero:
		t *= pow(1.0 + Upgrades.pct("deep_steady"), int(hero.perks.get("deep_steady", 0)))   # v219: Steady Chain
	# Round-4 review fix 1 ("CHAIN BROKEN in the Lich fight"): a boss walks off, blinks and
	# leaps out of reach, so in a boss fight the chain waits twice as long for the next blow.
	if boss_fight_on():
		t *= BOSS_CHAIN_TIME
	return t


## Damage gets a share of the chain's bonus: x1.7 at the cap (version 219, review 4 fix 30:
## was a quarter, x1.5, and the chain felt like a score meter more than a weapon).
func chain_damage() -> float:
	var d := 1.0 + (chain - 1.0) * 0.35
	if hero and hero.perks.has("last_stand") and hero.health < hero.max_health * Upgrades.pct("last_stand", 1):
		d *= 1.0 + Upgrades.pct("last_stand")   # Last Stand (a Vault card, v219)
	if hero and hero.perks.has("overcharge") and chain >= Upgrades.num("overcharge", 1):
		d *= 1.0 + Upgrades.pct("overcharge")   # Overcharge
	if surge > 0.5 and hero and hero.perks.has("eclipse_heart"):
		d *= 1.0 + Upgrades.pct("eclipse_heart")   # Eclipse Heart (a Blood Moon blessing)
	return d * FeastPlate.shot_gain()


## Coins get the same quarter share of the chain: up to x1.5 (x1.75 with Marrow).
func chain_coins() -> float:
	return 1.0 + (chain - 1.0) * 0.25
var _combo_left := 0.0
var _last_kill_at := Vector3.INF   # (v574: where the last kill in the chain fell)
var _link_ms := -100000   # (v663: when the last chain was thrown, real time)

## Run score: every kill is worth points times the full Bone Chain.
var score := 0
const KILL_POINTS := 10
const ELITE_POINTS := 30
const BOSS_POINTS := 500


## First run: each room adds one system (FTUE = first-time user experience).
## Room 1 just move and shoot, 2 dash, 3 the Bone Chain, 4 the special, 5 synergies, 6 boss.
var first_run := false
var _tutorial_requested := false

## Crypt Pass modes. `daily`: today's Daily Crypt. `curses`: curse ids active this run.
var daily := false
var curses: Array = []
var _score_mult := 1.0
var _daily_requested := false
## The free game ends after the boss of floor Store.FREE_FLOORS; this is that screen.
var _free_end := false
var _deal_checked := ""   # version 279: the deal pop-up already handled this session
## Version 280: the Free Dive. A player without the Crypt Pass can play floor 6 (the Drowned
## Vault, its own skeletons and the Tidecaller) once, at floor 3's strength and with
## DIVE_GIFTS blessings to start. It is used up once the Tidecaller's room is reached (a fall
## before that keeps it), and it never touches a saved run, records or the leaderboard.
var dive := false
var _dive_requested := false
var _dive_done := false   # the Tidecaller fell: the end screen offers the Pass, then the title
const DIVE_FLOOR := 6
const DIVE_STRENGTH := 3
const DIVE_GIFTS := 5
const DIVE_BOSS_HP := 0.85
## Version 309 (player panel fix 3, short sessions): a new run can start on a floor the player
## has already reached, every second floor (the Crypt Pass's floors with the Pass). The casual
## player quit when a fall on floor 3 sent them back to floor 1 room 1, ten minutes again.
## Starting deeper brings CATCHUP_GIFTS random blessings and one reroll for each floor skipped.
const CHECKPOINTS := [1, 3, 5, 7, 9]
const CATCHUP_GIFTS := 3
var start_floor := 1   # the floor this run began on
## Version 310 (short sessions, part 2): QUICK PLAY on the title. A last stand on a place
## already reached (STAND_SECONDS of waves in one room), then that place's boss, with
## QUICK_GIFTS blessings to start. About two minutes. Like the Free Dive it leaves a saved run,
## records and the leaderboard alone; coins, bones and Mastery count, and the day's first
## QUICK_DROPS wins pay a Bone Drop. A win's tap plays another one, on another place.
var quick := false
var _quick_requested := false
var _quick_done := false   # a Quick Play was won: the end screen offers another
## Dec 16 2026 (fixes 4b + 5): the Weekly Crypt (weekly.gd). It runs as a Quick Play (quick is
## true too) on the week's own crypt: the week's hero, place, rooms, blessings, cards and doors.
var weekly := false
var _weekly_requested := false
var _weekly_key := ""
var _weekly_new_best := false
## Dec 16 2026 (Jesse's pick): Boss Rush (boss_rush.gd). Each place's boss back to back.
var rush := false
var _rush_requested := false
var _rush_done := false     # the last boss fell: the end screen offers another rush
var _rush_beaten := 0       # bosses beaten this rush
var _rush_splits: Array = []   # (Dec 19 2026, re-review: each boss's time this rush, seconds)
var _rush_clock_t := 0.0
var _rush_new_best := false
var _rush_order: Array = []   # the floors whose bosses come, in today's order (BossRush.order)
## Dec 22 2026 (Jesse: "Do everything numbered on both lists"): REMATCH, on a beaten boss's
## trophy in the tavern: only that boss, a few blessings, against your own fastest win.
var duel := false
var _duel_requested := 0    # the floor whose boss it is
var _duel_floor := 1
var _duel_done := false
## The last boss fight's time, the best before it, and whether it beat it (every win against
## the full boss counts: not the tutorial's, nor Quick Play's, the Weekly's and the Dive's weaker ones).
var _boss_time := 0.0
var _boss_time_was := 0.0
var _boss_time_new := false
## Dec 23 2026 (Jesse: "Do everything numbered on both lists"; critics: "Weekly = Quick"):
## QUICK PLAY is a LAST STAND now. One room, STAND_SECONDS on the clock, wave after wave with
## no doors and no cards: every new wave brings a blessing by itself, so the faster you clear,
## the stronger you get. At 0:00 the rest crumble and the place's boss comes. What counts is
## how many skeletons fell in time (the best is kept). `quick and not weekly` is this mode.
const STAND_SECONDS := 75.0
const STAND_PUSH := 9.0      # a wave this old brings the next one, with up to STAND_ROOM still up
const STAND_ROOM := 6
const STAND_CROWD := 9       # never more than this many up at once (cheap phones)
const STAND_BREATH := 0.35   # health back before the boss
const STAND_TOUGH := 0.22    # each wave has this much more health than the one before (blessings pile up)
const STAND_SHARP := 0.07    # and hits this much harder
const STAND_BOSS := 0.22     # the boss's health per blessing on the hero
var _stand_left := 0.0
var _stand_wave := 1
var _stand_wave_t := 0.0     # seconds since the last wave came
var _stand_kills := -1       # the count at 0:00 (-1 while the clock runs)
var _stand_was := 0          # the best before this run
var _stand_new := false
var _stand_clock_t := 0.0
var _stand_tick := 0
## The Weekly Crypt's rule of the week (weekly.gd RULES), read with week_rule().
var _week_rule := ""
var _weekly_first := false   # this win was the week's first clear
var _weekly_mug := 0         # the mug this run won (0 none)
var _weekly_mug_new := false # better than the one the week had
var _weekly_clean := 0       # rooms (and the boss) won without a hit
var _weekly_speed := 0       # the clear's points for speed
const QUICK_GIFTS := 1
const QUICK_STRENGTH := 2   # skeletons and the boss as strong as floor 2's, on any place
const QUICK_BOSS_HP := 0.75
const QUICK_DROPS := 2
const QUICK_MAX_FLOOR := 10   # the ten places (the endless floors past it remix them)
const QUICK_SECTION := "quick"
## This run's hero when it isn't the chosen one: the Daily Crypt's hero, or a free trial.
var _run_hero_id := ""
## A locked hero picked on the Heroes screen for one free trial run, used by the next run.
var _trial_hero := ""
const TRIAL_SECTION := "trials"
## Daily Crypt: the day being played, whether it's a Practice run (the Official one is
## used up), and whether its last floor has been beaten.
var _daily_date := ""
var _daily_practice := false
var _daily_done := false
## (round-2 Archero 2 review fix 3) this Official run is the second try a first-room fall gave
var _daily_second := false
## Events (events.gd, version 134). `event` is "run" in the Blood Moon run (three floors of
## the event crypt, the Blood Moon Queen at the end), "hunt" in the Queen Hunt (her throne
## room only, on tier `event_tier`, 1-5), "" otherwise. Moon Shards earned this run wait
## in _shards_unsaved until a room clear or an end screen banks them. A Blood Moon run is saved
## at each room like a normal one (version 140), and dropped if the event has ended by the time
## it's continued. The Queen Hunt is one room, so it isn't.
var event := ""
var event_tier := 0
var _event_requested := ""
var _event_tier_requested := 0
var _event_done := false
## Version 221: the end of an event run was left by BACK TO EVENT: the title opens the event screen.
var _to_event := false
var _shards_unsaved := 0
var _shards_shown := 0
var _caskets_run := 0
## The Moon Surge (event crypt only): every SURGE_EVERY seconds of fighting the moon flares
## for SURGE_TIME seconds (after SURGE_WARN seconds of warning): skeletons run 40% faster,
## and each one killed in it is worth an extra Moon Shard. `surge` is 0..1, how strong it is.
var surge := 0.0
var _surge_t := 0.0
var _surge_on := false
var _flocking := false
var _moon_energy := 1.0
const SURGE_EVERY := 22.0
const SURGE_WARN := 1.8
const SURGE_TIME := 6.0
## Hourglass curse: seconds left in this room, and whether they've run out.
var _hourglass_left := 0.0
var _hourglass_out := false
## The bosses of this room still standing (two with Twin Wardens).
var _bosses: Array = []
## Twin Wardens: the health of bosses already beaten, so the shared bar keeps going down.
var _boss_lost := 0.0
## After a death on floor 3 or deeper, free players see one line about the Pass, once a session.
var _pass_note_shown := false
## Endless loops (Crypt Pass): the Omens taken so far ({id: stacks}), whether the end-of-loop
## choice (descend or bank) is showing, and the three Omens on offer.
var omens := {}
var _loop_choice := false
var _omen_choices: Array = []
## Blessings bought in the Armory's Vault, which can turn up in runs.
var vault: Array = []
## Doors (doors.gd): the two on offer after a blessing, and the one picked for the next room.
var _doors: Array = []
var _door := {}
## The blessing just picked, named on a banner once the door is chosen too.
var _picked := {}
## What the door before this room promised the blessing pick after it.
var _pick_family := ""
var _pick_better := false
## Version 242: a Dark Room was won, so one more blessing pick follows this one.
var _extra_pick := false
var _cards_line := ""   # the line over the blessing cards (kept in the save, _checkpoint_won)
## In the Daily Crypt these are seeded, so everyone gets the same blessing cards (and
## rerolls), elites and waves; in other runs they're random (_pick_rng null).
var _pick_rng: RandomNumberGenerator
var _room_rng := RandomNumberGenerator.new()


## The Crypt Race (race.gd, version 153): `race` is on in a race; _race is the race itself
## (the rival, the clock, surges, the result). The clock (Race.Clock) runs on real time from
## GO (_race_live) to the finish, also over the blessing cards and the pause menu.
var race := false
## Round-6 fix 6: the light event (light_events.gd) whose rules this run plays, -1 if none.
var light := -1
var _light_requested := false
var _race_requested := false
var _race: Race.Match
var _race_clock: Race.Clock
var _race_live := false
var _race_kills_room := 0
var _race_goal := 1
var _race_room_t := 0.0
var _race_note := ""
## The title's WELCOME BACK line (set at launch by _welcome_back, kept while the drop waits).
var _welcome_note := ""
## Hard-pass fix 2: "Kept from yesterday's chest" on the title, for this launch.
var _kept_note := ""
## Hard-pass fix 3a: the Official Daily's try is marked used for this run (_mark_daily_try), and
## the day an Official run was ended by the game closing mid-room, with its line for the title.
var _daily_try_marked := false
var _closed_day := ""
var _closed_note := ""
var _race_ghost: RivalGhost   # the rival, seen, while it's in your room (rival_ghost.gd)
var _race_lead := 0        # who leads on the track: 1 you, -1 the rival, 0 not yet said
var _race_lead_t := 0.0    # race time of the last lead callout
## Version 166 (Tweaks report #3): true while the phone has taken the screen (the notification
## shade, a call, the Play purchase sheet). The race clock stops; RESUME or focus back clears it.
var away := false
## Version 213: the clock node, asked again for Google's time each time the game comes back.
var _clock: TrustClock


## How many times Omen `id` has been taken this run.
func _omen(id: String) -> int:
	return int(omens.get(id, 0)) + (1 if _curse_omen == id else 0)


## Version 219 (review 4 fix 30): a Cursed Door's Omen, until the floor ends ("" for none).
var _curse_omen := ""


## True until the first run has ended. Older saves that already got somewhere count as done.
func first_run_pending() -> bool:
	var cfg := _load_save()
	if bool(cfg.get_value("stats", "first_run_done", false)):
		return false
	if int(cfg.get_value("stats", "tutorial_deaths", 0)) > 0:
		return true   # died in the tutorial once: it starts again
	return int(cfg.get_value("stats", "best_room", 0)) == 0 and int(cfg.get_value("stats", "wins", 0)) == 0


## Version 598 (review of 582, fix 10: "button names always show"): DASH and the special's
## name under their buttons in the first run only (and while a dash lesson is up).
var _button_names := -1

func button_names() -> bool:
	if _button_names < 0:
		_count_button_names()
	return _button_names == 1


func _count_button_names() -> void:
	_button_names = 1 if roundi(record(_load_save(), "runs")) <= 1 else 0


## Version 170 (teaching review, change 1): a one-line tip the first time something happens
## (the chain, the special move, a synergy card, each new skeleton). Each shows once ever,
## kept in the save's [taught] section. Waits (returns false) while another tip is up.
var _taught_cache: Dictionary = {}

func taught(key: String) -> bool:
	if _taught_cache.is_empty():
		var cfg := _load_save()
		_taught_cache["_"] = true
		if cfg.has_section("taught"):
			for k in cfg.get_section_keys("taught"):
				_taught_cache[k] = true
	return _taught_cache.has(key)


var _taught_unsaved: Array[String] = []


func mark_taught(key: String) -> void:
	if taught(key):
		return
	_taught_cache[key] = true
	if state == State.PLAYING:
		# Version 283 (Tweaks report #4): not a whole save in the middle of a fight; it goes
		# with the next one (_save_coins: the room's end, pause, death; or leaving the app).
		_taught_unsaved.append(key)
		return
	var cfg := _load_save()
	cfg.set_value("taught", key, true)
	write_save(cfg)


## Review fix 1 (build 295): a floor danger is explained once ever, in a long line at the
## bottom (saved, like the skeleton lines); after that only a one-word reminder at the hero,
## at most once a room for each danger (no more mid-screen sentences every room, or one for
## every plate of the Abyss).
var _danger_said := {}

## The floor's own danger (hard review fix 5, versions 284-293): quicksand, mine gas, rolling
## shelves, magnets, loose plates, black ice, fire seams, bounce caps or the tide.
func _lay_floor_danger(room: Room) -> void:
	if EventHall.on():
		return   # (an event's hall has its own danger: he waits at the far end)
	_lay_danger_of(Floors.index(floor_num), room)
	# Version 299: from loop 3 a second place's danger joins (not in the boss room, where the
	# boss calls in only its own floor's).
	var partner := Floors.remix_partner(floor_num)
	if partner >= 0 and not _in_boss_room():
		var before := room.get_child_count()
		_lay_danger_of(partner, room)
		print("[run] remix danger %s laid %d" % [Floors.DANGER_WORD[partner], room.get_child_count() - before])


func _lay_danger_of(idx: int, room: Room) -> void:
	if idx == Floors.SANDFALL:
		Quicksand.lay(room)  # v284: the Sandfall Tomb's quicksand pits
	elif idx == Floors.MINE:
		MineGas.lay(room)    # v285: the Amethyst Mine's firedamp
	elif idx == Floors.LIBRARY:
		RollingStacks.lay(room)   # v286: the Whispering Library's rolling bookcases
	elif idx == Floors.FOUNDRY:
		ElectroMagnet.lay(room)   # v287: the Clockwork Foundry's magnets
	elif idx == Floors.ABYSS:
		FallingPlates.lay(room)   # v288: the Starfall Abyss's loose plates
	elif idx == 1 and not first_run:
		IcePatch.lay(room)   # v290: the Frozen Ossuary's black ice
	elif idx == 2 and event == "" and not first_run:
		FireSeam.lay(room)   # v291: the Ember Catacomb's fire seams
	elif idx == Floors.GROTTO and not first_run:
		BounceCap.lay(room)   # v292: the Glowcap Grotto's bounce caps
	elif idx == Floors.DROWNED:
		TideSurge.lay(room)   # v293: the Drowned Vault's tide


## Version 297 (deep review fix 5): each floor builds up. Its danger is gentle in the first
## room (step 0: fewer pieces, a slower beat), as before in the middle rooms (1), stronger
## in the last two (2), and the boss calls it in when it turns at half health (3).
var _boss_turned := false
var _boss_danger := false

func danger_step() -> int:
	if _in_boss_room():
		return 3 if _boss_turned else 2
	if _room_index == 0:
		return 0
	return 2 if _room_index >= _run.size() - (2 if LongFloor.is_long(_run) else 3) else 1


## How fast the danger's beat runs at this step (its waits between eruptions, waves, rolls).
func danger_pace() -> float:
	return float([0.75, 1.0, 1.15, 1.3][danger_step()])


## Whether `p` is within `r` metres of the hero (a danger laid mid-fight keeps clear of them).
func near_hero(p: Vector3, r: float) -> bool:
	if hero == null or not is_instance_valid(hero):
		return false
	var d := hero.global_position - p
	d.y = 0.0
	return d.length() < r


## A boss has reached half health (Enemy.phase_two): on floors with a danger of their own it
## calls it in, laid at full strength around the fight, so the last test of the floor uses
## what the floor has taught.
func boss_turned() -> void:
	if not _in_boss_room() or _boss_danger or race or Room.current == null:
		return
	_boss_turned = true
	_boss_danger = true
	_danger_said.clear()
	var before := Room.current.get_child_count()
	_lay_floor_danger(Room.current)
	if Room.current.get_child_count() > before:
		print("[run] the floor's danger joins the boss fight")
		# (v505, review of 499 fix 6, "quiet fights": no "THE FLOOR FIGHTS BACK!" across the
		# fight; the danger's own picture pulses over the hero when it first bites: danger_warn)


func danger_warn(key: String, word: String, lesson: String, col: Color) -> void:
	if state != State.PLAYING or _danger_said.has(key):
		return
	_danger_said[key] = true
	if boss_fight_on():
		# Version 505 (review of 499, fix 6): in a boss fight its picture pulses over the
		# hero, with no words; its lesson still waits for a room without a boss.
		hud.danger_pulse("danger_" + key)
		return
	if not taught("danger_" + key) and not race:
		if hud.tip_busy():
			hud.tip("", 0.0)   # this matters more than a tip already showing
		mark_taught("danger_" + key)
		_tip_shown()   # (a danger is never held back, but the next tip waits after it)
		hud.tip(lesson, 3.0 if boss_fight_on() else 5.0, 0.0, true, "danger_" + key)   # (repair 19i: low, off the strip where the danger is; seats 40/47)   # (v497, fix 8: short in a boss fight, off the boss's feet sooner)
		print("[teach] " + lesson)
	hud.callout_at_hero(word, col)


## Version 298 (deep review fix 6, calmer second run): a new player's second run taught
## fifteen things in 99 seconds, five of them in one room. Now a tip waits TIP_GAP seconds of
## play after the last one, and a room gives at most ROOM_TIPS; the rest wait for later rooms
## (an elite keeps its name tag, a new skeleton stays in the queue, until its line is shown).
const TIP_GAP := 8.0
const ROOM_TIPS := 2
var _tip_clock := 0.0      # seconds of play, for the gap between tips
var _last_tip_at := -100.0
var _room_tips := 0


func _tip_room() -> bool:
	return _tip_clock - _last_tip_at >= TIP_GAP and _room_tips < ROOM_TIPS


func _tip_shown() -> void:
	_last_tip_at = _tip_clock
	_room_tips += 1


var _boss_room_won := false

func _teach(key: String, text: String, seconds := 3.5, pic := "hero") -> bool:
	if taught(key) or first_run or race or hud.tip_busy() or state != State.PLAYING or not _tip_room():
		return false
	# v497 (review of 489, fix 8, "fewer words in fights"): no enemy lines while a boss is up;
	# they wait for the next room.
	if boss_fight_on() and not key.begins_with("boss"):
		return false
	# Version 600 (12-critic review of 598, fix 2: "the first boss win is covered by the CHAIN
	# card, a speech bubble and a stray number"): the boss's last blow raised the chain just
	# after the fight ended, so its lesson fired over the win. Nothing is taught from the
	# boss's death until the next room.
	if _boss_room_won or (not _bosses.is_empty() and not boss_fight_on()):
		return false
	mark_taught(key)
	_tip_shown()
	# (repair 19i, re-review seats 42/47/59: a tip about a skeleton stays low, as a new
	# skeleton's does since Dec 19; high, it sat on the very elite it named)
	var about_foe := key.begins_with("elite_") or key.begins_with("geode") or key == "frostbite"
	hud.tip(text, seconds, 0.0, about_foe, pic)
	print("[teach] " + text)
	return true


## Round-6 fix 3 ("hide each tip after the player has seen it once or twice"; "tip bubbles
## sit at the bottom in almost every room"): a door's line ("Treasure Room: +50% coins here")
## shows the first two times that kind of door is taken, then the door's own card says it.
## A Cursed door's line names its omen, which changes, so it always shows. (The skeletons'
## and dangers' lines already show once a save.)
func _door_tip_left(kind: String) -> bool:
	if kind == "cursed":
		return true
	for i in 2:
		var key := "door_%s_%d" % [kind, i]
		if not taught(key):
			mark_taught(key)
			return true
	return false


## Version 170 (change 2): the first time each kind of skeleton shows up, one line on what it
## does and what to do about it (the tutorial's minions, warriors and archers are already
## taught there; bosses have their own title card).
## Version 373 (visual review v366 fix 6): every line fits on ONE line of the tip card,
## beside a small picture of the skeleton (art/ui/tips/foe_<class>.png).
const MEET_LINES := {
	"SkeletonArcher": "ARCHER: shoots arrows. Dash through them!",
	"BoneSpitter": "BONE SPITTER: spits shards. Hide behind pillars!",
	"SkeletonMage": "SKELETON MAGE: blows up circles. Keep moving!",
	"BoneSpider": "BONE SPIDER: pounces down its strip. Step aside!",
	"SkeletonBomber": "BOMBER: runs in and explodes. Kill it first!",
	"FrostWraith": "FROST WRAITH: fires an ice beam. Step off its line!",
	"PageWraith": "PAGE WRAITH: blows pages that throw you. Step off its line!",
	"CinderSkeleton": "CINDER SKELETON: leaves fire. Don't stand in it!",
	"DrownedSkeleton": "DROWNED SKELETON: bursts up in a circle. Step out!",
	"Sporeling": "SPORELING: bursts into spores. Step back!",
	"Rootbinder": "ROOTBINDER: roots crawl after you. Step aside!",
	"VoidWalker": "VOID WALKER: steps out of a rift by you. Get away!",
	"ClockworkSkeleton": "CLOCKWORK SKELETON: charges, then stops to wind up. Hit it then!",
	"HushKeeper": "HUSH KEEPER: its circle silences you. Step out!",
	"GeodeGuard": "GEODE GUARD: blocks hits from the front. Hit its back!",   # (766 review fix 5: "hits", it blocks a sword or a chain too)
	"TombMummy": "TOMB MUMMY: its bandage reels you in. DASH free!",
	"InkDouble": "INK DOUBLE: mirrors your steps. Break it!",
	"Bloodbat": "BLOODBATS: swoop along a strip. Dash through!",
	"MoonHowler": "MOON HOWLER: pounces along a strip. Step aside!",
	# Version 278: Frostfall's own skeletons had no line (the Blood Moon's two did).
	"SnowRoller": "SNOW ROLLER: rolls a snowball. Step aside!",
	"BellRinger": "BELL RINGER: rings out frost. Dash through it!",
	"GiftThief": "GIFT THIEF: runs off with gifts. Catch it!",
	"Glutton": "THE GLUTTON eats bones and grows. Step on the bones first!",
	"FeastFood": "DISHES: eat six and you turn GIANT!",
	"BoneStag": "THE BONE STAG: make it charge into a tree!",
	"Jackalope": "JACKALOPE: it runs! Catch it to fill your horn.",
	"LionDancer": "LION DANCER: leaps on you. Hit it as it poses!",
	"Rocketeer": "ROCKETEER: its rockets go off when it falls. Step away!",
}
var _meet_queue: Array[String] = []

func _meet(e: Enemy) -> void:
	if first_run or race or e.is_boss:
		return
	var n := str(e.get_script().get_global_name())
	if MEET_LINES.has(n) and not taught("meet_" + n) and not _meet_queue.has(n):
		_meet_queue.append(n)


## The first dish a skeleton drops (Bone Feast).
func met_food() -> void:
	if not taught("meet_FeastFood") and not _meet_queue.has("FeastFood"):
		_meet_queue.push_front("FeastFood")   # (a new rule first, then the skeletons)


func _meet_tick() -> void:
	if _meet_queue.is_empty() or state != State.PLAYING or hud.tip_busy() or hud.banner_busy() or not _tip_room():
		return
	var n: String = _meet_queue.pop_front()
	if not taught("meet_" + n):
		mark_taught("meet_" + n)
		_tip_shown()
		hud.tip(MEET_LINES[n], 2.6, 0.0, true, "foe_" + n)   # (v598, review of 582 fix 10: 2.6 s, was 3.5)
		print("[teach] " + MEET_LINES[n])


## Version 170 (change 3): the death screen names what hurt most and gives one tip for it.
func death_tip() -> String:
	if _rep.is_empty() or (_rep.damage as Dictionary).is_empty():
		return ""
	var top := ""
	var most := 0.0
	for k in _rep.damage:
		if float(_rep.damage[k]) > most:
			most = float(_rep.damage[k])
			top = str(k)
	# Review fix 1 (build 295): the final blow names the lesson when there is one, so a
	# player the tide finished off on floor 6 learns about the tide, not floor 1's skeletons.
	var final_blow := str(_rep.get("killed_by", ""))
	var name := (final_blow if final_blow != "" and state == State.DEAD else top).replace("Elite ", "")
	var tip := "Keep moving. A mark on the floor hits when it FILLS IN: dash out."
	if name == "Other" or name == "":
		return tip
	if "Archer" in name or "Lich" in name or "Shade" in name:
		tip = "Dash through shots: you can't be hit mid-dash."
	elif "Spitter" in name:
		tip = "Hide behind pillars, or dash through the shards."
	elif "Mage" in name:
		tip = "Keep moving: its circles blow up where you stood."
	elif "Bomber" in name:
		tip = "Kill bombers first, or dash away when they stop."
	elif "Spider" in name or "Howler" in name or "bat" in name:
		tip = "Step off a strip before it FILLS IN."
	elif "Spike" in name or "fire" in name or "Spore" in name:
		tip = "Watch the floor: don't stand in traps or flames."
	elif "The tide" in name:
		tip = "When the tide rumbles, get right behind a pillar or crate, or dash through the wave."
	elif "Fire seam" in name:
		tip = "When a crack in the floor glows, a wall of fire is coming. Step off it, or dash through. The fire stops shots too."
	elif "Fall into the void" in name:
		tip = "Cracked plates with starlight in them fall away when stood on. Keep moving, or dash over the holes."
	elif "Magnet" in name:
		tip = "When a magnet hums, it is about to pull you in. Keep walking away from it, or dash."
	elif "Rolling shelves" in name:
		tip = "When a bookcase's books rattle, it rolls along its rails. Keep off the rails, or hide behind it."
	elif "Mine gas" in name:
		tip = "Mine gas blows up when %s flies through it. Step out the moment it flashes bright and swells." % Heroes.flying(Upgrades._hero_id())
	elif "Quicksand" in name:
		tip = "Quicksand drags you in: walk or dash out, and lead skeletons across it."
	elif "Archivist" in name:
		tip = "Its words and footprints burn when they FILL IN. Keep moving, and don't turn back."
	elif "Ink Double" in name:
		tip = "Your double throws when you stand still. Break it, or keep moving."
	# Version 278: the places' own bosses and skeletons (versions 268 to 275) each get their
	# own lesson; they all fell to the general one, or to "a circle or strip".
	elif "Pharaoh" in name or "Mummy" in name:
		tip = "When a bandage catches you, DASH to snap it. Wade out of the sand fast."
	elif "Tyrant" in name:
		tip = "Crystals rise where their marks FILL IN. Step off the cart lanes."
	elif "Forgemaster" in name:
		tip = "Presses stamp one colour of tiles, then the other: step onto a stamped tile."
	elif "Star Eater" in name:
		tip = "Stand inside the constellation, not on its lines. Dash out of the star's pull."
	elif "Geode" in name:
		tip = "Its geode blocks hits from the front. Walk round it and hit its side or back."
	elif "Hush" in name:
		tip = "You can't attack inside its circle of letters. Step out first, then fight."
	elif "Clockwork" in name:
		tip = "It charges in a straight line. Step aside, then hit it while it winds down."
	elif "Void Walker" in name:
		tip = "It steps out of a rift beside you. When a rift opens, move away."
	elif "Page Wraith" in name:
		tip = "Its gust of pages throws you down its line. Step off the line, and keep away from walls."
	elif "Wraith" in name:
		tip = "Its ice beam fills in along a line first. Step off the line."
	elif "Snow Roller" in name:
		tip = "Its snowball rolls down the strip it shows. Step off the strip."
	elif "Bell Ringer" in name:
		tip = "Its ring of frost can't be walked round. Dash through it, or get far away."
	elif "King" in name or "Warrior" in name or "Minion" in name or "Skeleton" in name:
		tip = "A circle or strip hits when it FILLS IN. Step or dash out."
	if final_blow != "" and state == State.DEAD:
		return "%s finished you.\n%s" % [name, tip]
	return "%s hurt you most.\n%s" % [name, tip]


## Version 170 (change 4): after the tutorial the title opens one thing at a time, by how
## many runs a player has started (the tutorial is run 1): Heroes and the Armory at once,
## the Bone Road from run 2, Modes, Records and events from run 3, the Crypt Pass from run 4.
## Saves from before the Records screen (records/since) and anyone with a floor boss beaten
## twice see everything.
func unlock_stage(cfg: ConfigFile = null) -> int:
	if first_run_pending():
		return 0
	if cfg == null:
		cfg = _load_save()
	# Build 983: a step a visit (home_steps.gd). Two boss wins opened everything, and the
	# tutorial's King is one: the floor 2 boss put the whole tavern up at once.
	if HomeSteps.step(cfg) > 0:
		return HomeSteps.ALL if Store.owned(cfg) else HomeSteps.open(cfg)
	if str(cfg.get_value(RECORDS, "since", "")) != "" or int(cfg.get_value("stats", "wins", 0)) >= 2:
		return 99
	return maxi(1, roundi(record(cfg, "runs")))


## Version 306 (player panel fix 1): the first two runs after install stay calm. No event
## splash or title banner and no reminders question until the third run (the reports
## question comes on the tutorial's win screen from version 568)
## has begun (unlock_stage counts runs started, the tutorial included).
const CALM_RUNS := HomeSteps.EVENT


## A gold title line the first time a new part opens (version 170).
func unlock_note(cfg: ConfigFile) -> String:
	return "" if Store.owned(cfg) else HomeSteps.news(cfg)


## A visit home (the title after a run, or at the launch): the next thing opens.
func _home_visit() -> void:
	if first_run_pending():
		return
	var cfg := _load_save()
	if HomeSteps.visit(cfg, unlock_stage(cfg), _event_near()):
		write_save(cfg)
		print("[home] step %d" % HomeSteps.step(cfg))


func _event_near() -> bool:
	return Events.active() or LightEvents.live() or not Events.coming().is_empty() or not LightEvents.coming().is_empty()


## The thing that was new at home was opened: its tag and line are done.
func home_seen(s: int) -> void:
	var cfg := _load_save()
	if HomeSteps.seen(cfg, s):
		write_save(cfg)
		if state == State.TITLE and hud.title_visible():
			hud.show_title.call_deferred(true, _best_text(), coins)   # (its line and its tag go)


## Archero 2 review repairs (Dec 10): a player who comes back after three days or more finds a
## free Bone Drop waiting, at most once a week (Archero 2 greets a returning player with a
## gift; here a break cost nothing but there was no hello). The days come from the clock's
## latest day in the save, which every save writes (TrustClock.note).
const WELCOME_DAYS := 3
const WELCOME_EVERY_DAYS := 7


## The save's latest day as the game started (read in _setup before any write).
var _seen_day := 0


func _welcome_back(cfg: ConfigFile) -> void:
	var seen := _seen_day if _seen_day > 0 else int(cfg.get_value(TrustClock.SECTION, "latest_day", 0))
	if seen <= 0 or not bool(cfg.get_value("stats", "first_run_done", false)):
		return
	var now := TrustClock.guard_day(Curses.day_start_now())
	var last_gift := int(cfg.get_value(Drops.SECTION, "welcome_day", 0))
	if now - seen < WELCOME_DAYS * 86400 or now - last_gift < WELCOME_EVERY_DAYS * 86400:
		return
	Drops.add(cfg)
	cfg.set_value(Drops.SECTION, "welcome_day", now)
	_welcome_note = "WELCOME BACK! Here's a free Bone Drop"
	print("[welcome] back after %d days: free Bone Drop" % ((now - seen) / 86400))


## Google's clock answered (on launch and on each return to the game).
## Round-6 fix 4: until it answers, a new day waits (TrustClock.held), so a player back after
## days away is greeted now, when the true day is known, and the title and Today's goals turn
## to the new day while they look at them.
func _on_clock_synced() -> void:
	if hud == null:
		return
	hud.refresh_event_banner()
	var cfg := _load_save()
	_welcome_back(cfg)
	Today.goals(cfg)   # (the new day opens here: a finished chest left shut is paid with this save)
	if _kept_note == "":
		_kept_note = Today.kept_line(cfg)
	write_save(cfg)
	if state == State.TITLE and hud.title_visible():
		# (build 966: an event over is only paid out on Google's word, which comes after the title
		# shows: opening the game on Christmas Day paid nothing until a run had been played)
		if not _settle_events():
			hud.show_title(true, _best_text(), coins)
	if hud.today_visible():
		hud.refresh_today()


## Which room of the first run this is (1-6), or 99 outside the first run.
func ftue_room() -> int:
	return _room_index + 1 if first_run and floor_num == 1 else 99


func dash_unlocked() -> bool:
	return ftue_room() >= 2


## 40-critic review of 759, fix 5 ("the game is named after the chain, yet the tutorial only
## turns it on in the boss room"): the chain runs from the very first kill, and the tutorial
## stages its first x1.5 (_chain_moment). (It waited for the boss room from version 169.)
func chain_unlocked() -> bool:
	return true


func special_unlocked() -> bool:
	return ftue_room() >= 3


## A new player who dies in the tutorial gets it once more from room 1. A second death (or
## dying in a replay from Modes) ends it, and everything opens as after a win.
func _tutorial_retry() -> bool:
	var cfg := _load_save()
	if bool(cfg.get_value("stats", "first_run_done", false)):
		return false
	var deaths := int(cfg.get_value("stats", "tutorial_deaths", 0)) + 1
	cfg.set_value("stats", "tutorial_deaths", deaths)
	write_save(cfg)
	return deaths < 2


func _finish_first_run() -> void:
	if not first_run:
		return
	var cfg := _load_save()
	cfg.set_value("stats", "first_run_done", true)
	HomeSteps.begin(cfg)
	write_save(cfg)
	# Version 298: the tutorial already showed archers and the star button, so the next
	# run does not explain them again.
	for k in ["special", "meet_SkeletonArcher"]:
		mark_taught(k)


## Round-3 review fix 2 (40 critics on build 791: "the chain dies in boss fights": "CHAIN
## BROKEN x2.0" a few seconds into the Lich fight; "the store shows x3.0 and play sits at x1.0
## to x1.6"): a kill adds CHAIN_KILL_STEP (0.12, was 0.1), and a blow on a boss keeps the
## chain alive without growing it (a boss fight has few kills to feed it).
const CHAIN_KILL_STEP := 0.12

## Round-4 review fix 1 (40 critics on build 795: "the Lich fight still shows CHAIN BROKEN";
## "normal rooms sit at x1.0 to x1.5, so the chain's heat is never seen"): the chain is about
## keeping the fight going. Kills grow it, and every blow on a skeleton keeps it alive (it
## only ran from kill to kill, and a tough skeleton on a deep floor takes longer than 2.5 s to
## fall). Its clock stops while nothing can be hit (_chain_target_up), and a boss's blows also
## grow it: one step for each BOSS_CHUNK of its health (a boss fight has few kills to feed it).
const BOSS_CHUNK := 0.08
const BOSS_CHAIN_TIME := 2.0
var _boss_chunk := 0.0   # boss health taken since the last chunk, as a share of its health
var _chain_held := false   # the clock is stopped: nothing can be hit just now
var _hot_chain_t := 0.0   # seconds this run at x2 or more (the end screen's BEST CHAIN note)

func hit_keeps_chain(e: Enemy, dealt: float) -> void:
	if state != State.PLAYING or not chain_unlocked():
		return
	if chain > 1.01 and _combo_left > 0.0:
		_combo_left = maxf(_combo_left, chain_time())
	if not e.is_boss or e.max_health <= 0.0:
		return
	_boss_chunk += dealt / e.max_health
	if _boss_chunk < BOSS_CHUNK:
		return
	_boss_chunk -= BOSS_CHUNK
	# Grave Pact: only blows right after a dash grow it, as with kills.
	if curses.has("gravepact") and not (hero and hero.dashed_recently()):
		return
	var before := chain
	if _combo_left <= 0.0:
		chain = 1.0
	chain = minf(chain_max(), chain + CHAIN_KILL_STEP)
	_combo_left = chain_time()
	hud.show_chain(chain)
	_chain_grew(before)
	if not _rep.is_empty():
		_rep.best_chain = maxf(_rep.best_chain, chain)
		_rep.room_chain = maxf(_rep.room_chain, chain)


## Round-4 fix 1: the chain says when it reaches x2 and x3 (and x4 with Marrow), big, over
## the hero, in its own colour: in the review's pictures it changed only as a small number
## in the corner, so nobody saw it climb.
func _chain_grew(before: float) -> void:
	# Ossuary: reaching Chain x2 refills the Bone Ward, as its card says. Hard-pass fix 2: it
	# gave one charge, and only when a kill took the chain there (never a perfect dash or a
	# boss blow, the way most boss fights reach it).
	var oss := Upgrades.num("ossuary")
	if hero and not hero.dead and hero.perks.has("ossuary") and before < oss and chain >= oss and hero.ward < hero.ward_max:
		hero.ward = hero.ward_max
		Fx.magic(hero.center(), Color(0.8, 0.9, 1.0), 20)
		hud.callout("WARD!", Color(0.85, 0.92, 1.0), true)
	var step := floori(chain + 0.001)
	if step < 2 or floori(before + 0.001) >= step:
		return
	# (a step hotter than the plate's own colour, so x2 already reads as fire, not bone)
	var col := ChainSpine.color_for(chain + 0.8)
	hud.callout_at_hero("CHAIN x%d!" % step, col, true)
	print("[chain] up to x%d" % step)
	hud.flash(col, 0.1 if step < 3 else 0.16)
	if chain < chain_max():
		Sfx.play("crack", 0.45)


## Is there anything the hero could hit? Not while a wave is still climbing out of the
## floor, a boss blinks away or hides, or the room is empty (round-4 fix 1).
func _chain_target_up() -> bool:
	if alive_enemies <= 0:
		return false
	for a: Actor in Actor.all:
		if a is Enemy and a.can_be_hit():
			return true
	return false


## A new room starts the chain again from x1.0, quietly: the last room's chain ended with
## its last kill, not with a slip (it used to run out under the door's light and flash
## CHAIN BROKEN as the next room opened).
## 80-critic review fix 4 (Dec 19, "the game is called Bone Chain but the chain restarts every
## room and nothing but the clock can break it"): through a floor the chain now comes along
## into the next room (its clock waits until there is something to hit, then starts full), and
## a hit taken costs a third of it (chain_hit). A new floor, a run's start, the tutorial and
## the Crypt Race still start at x1.0, and so does a boss room (bosses already fall fast).
func _chain_new_room(index := 0) -> void:
	_combo = 0
	_boss_chunk = 0.0
	_chain_held = false
	if index > 0 and index < _run.size() - 1 and chain > 1.01 and not first_run and not race and state != State.TITLE:
		# (repair 19i, seat 17: a carried x3 chain keeps its Iron Chain seconds too)
		_combo_left = chain_time()
		_chain_held = true   # (waits for the first skeleton that can be hit, then refills)
		hud.show_chain(chain)
		print("[chain] carried into room %d at x%.1f" % [index + 1, chain])
		return
	_combo_left = 0.0
	_top_chain_t = 0.0
	if chain > 1.01:
		chain = 1.0
		hud.show_chain(1.0)


## Fix 4: a hit on the hero costs the chain a third of what it has over x1.0 (at least 0.2);
## down to x1.0 it breaks.
func chain_hit() -> void:
	if state != State.PLAYING or chain <= 1.01 or first_run:
		return
	var was := chain
	chain = maxf(1.0, chain - maxf(0.2, (chain - 1.0) / 3.0))
	if chain <= 1.01:
		chain = was   # (_break_chain shows the break from where it was)
		_break_chain()
		return
	hud.show_chain(chain)
	hud.callout_at_hero("CHAIN -%.1f" % (was - chain), Color(1, 0.55, 0.45), false)
	Sfx.play("crack", 0.22)   # (repair 19i, sound seat 26: the chain's loss was silent; a small crack)


## Ends the chain. The spine shatters on screen if it had got anywhere.
func _break_chain() -> void:
	var was := chain
	_combo = 0
	chain = 1.0
	if hero and hero.perks.has("chain_echo") and was >= 1.5:
		# Chain Echo (a Vault card, v219): half of it stays, and starts its timer again.
		chain = 1.0 + (was - 1.0) * 0.5
		_combo_left = chain_time()
		hud.chain_broken(was)   # v220: it still breaks where you can see and hear it
		Sfx.play("crack", 0.4)
		hud.show_chain(chain)
		return
	if was > 1.01:
		hud.chain_broken(was)
		if was >= 2.0:
			Sfx.play("crack", 0.6)
## Camera close-ups: finishing blows and the boss entrance.
var _zoom := 0.0
var _zoom_hold := 0.0
var _zoom_point := Vector3.ZERO
var _intro_focus := false
## Waves: normal rooms send 2-3 waves; the next arrives when only a few are left.
var _waves_left := 0
var _wave_total := 1
var _wave_kinds: Array = []
var _wave_pending := false
## Dec 24 2026 (review of 968, fix 1, LongFloor): on a floor of longer rooms the waves keep
## coming until the room has lasted about as long as it should.
var _long := false        # this fight is one of those
var _part_t := 0.0        # seconds of fighting in the room (a long hall: in this part of it)
var _part_wave := 1       # the wave this part began with
var _part_dealt := 0.0    # the damage dealt in it (how hard this hero hits: the Glutton's health)
var _packs: Array = []    # the packs its waves take turns with
var _far_packs: Array = []   # and the ones past a long hall's gate
var _wave_form := "any"   # where the last wave climbed out
var _moon: DirectionalLight3D
var _still: DirectionalLight3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Version 384: on a screen wider than 1080 the game moves into a 1080-wide picture first
	# (SharpScreen); it can only move once the root has finished adding its children.
	if SharpScreen.needed(get_window().size) and SharpScreen.view == null:
		process_mode = Node.PROCESS_MODE_DISABLED
		_wrap_then_setup.call_deferred()
		return
	_setup()


func _wrap_then_setup() -> void:
	SharpScreen.wrap(self)
	_setup()


func _setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Dec 17: a folding phone opened or closed mid-game changes the picture's size; the 3D
	# world's scale follows it (it was only worked out when Graphics were set).
	get_tree().root.size_changed.connect(_rescale_3d.call_deferred)
	# First 30 seconds polish (Dec 16 2026): the launch screen goes up first, so the first frame
	# the game draws is the logo and a loading chain (not black for 8-12 s on update day).
	add_child(LoadScreen.new(true))
	# Hard-pass fix 2: the last day this phone played, read before anything writes the save
	# (Telemetry's session note, a moment from now, stamps today into it, which hid every
	# "Welcome back" gift on Play installs).
	_seen_day = int(_load_save().get_value(TrustClock.SECTION, "latest_day", 0))
	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	add_child(Sfx.new())
	add_child(GameClock.new())   # hard-pass fix 1a: one clock for everything on a slow phone
	add_child(Music.new())
	add_child(Ambience.new())
	add_child(Blizzard.new())   # version 243: Frostfall's rule
	add_child(DragonDance.new())   # Lantern Night's rule
	var clock := TrustClock.new()   # version 212: Google's time for the event days
	_clock = clock
	add_child(clock)
	clock.synced.connect(_on_clock_synced)
	add_child(Telemetry.new())
	add_child(Leaders.new())   # version 137: Google Play Games leaderboards
	add_child(CloudSave.new())   # Dec 16 fix 2: the save kept in Play Games (Saved Games)
	add_child(UpdateGate.new())   # asks Google Play for a newer version straight away
	get_tree().node_added.connect(_count_added)
	add_child(Store.new())
	Store.instance.changed.connect(_on_store_changed)
	_setup_environment()
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.near = 0.3
	_camera.far = 120.0
	world.add_child(_camera)
	_camera.make_current()
	# A warm spotlight on the hero in the title screen's lobby.
	_lobby_light = SpotLight3D.new()
	_lobby_light.light_color = Color(1.0, 0.86, 0.62)
	_lobby_light.spot_range = 9.0
	_lobby_light.spot_angle = 26.0
	_lobby_light.spot_attenuation = 0.6
	_lobby_light.light_energy = 0.0
	_lobby_light.shadow_enabled = false
	_lobby_light.rotation = Vector3(-PI * 0.5, 0, 0)
	world.add_child(_lobby_light)
	# Version 398 (visual review of 388, fix 10): a warm lamp from the front too. The lamp
	# above lit hats and shoulders and left the face and chest in shade, so the title hero
	# read as dim (worst for a new player, and under the Blood Moon).
	_lobby_key = SpotLight3D.new()
	_lobby_key.light_color = Color(1.0, 0.8, 0.56)
	_lobby_key.spot_range = 11.0
	_lobby_key.spot_angle = 13.0
	_lobby_key.spot_attenuation = 0.5
	_lobby_key.light_energy = 0.0
	_lobby_key.light_specular = 0.2
	_lobby_key.shadow_enabled = false
	world.add_child(_lobby_key)

	hud = Hud.new()
	add_child(hud)
	add_child(preload("res://scripts/world_marks.gd").new())   # (v440: elite names, bars and numbers, flat over the world)
	add_child(preload("res://scripts/hero_clear.gd").new())   # (v442: skeletons in front of the hero turn see-through)
	hud.card_picked.connect(_on_card_picked)
	hud.form_done.connect(_on_form_done)
	hud.reroll_pressed.connect(_on_reroll)
	hud.door_picked.connect(_on_door_picked)
	hud.special_pressed.connect(func(): if hero: hero.use_special())
	hud.dash_pressed.connect(_dash_from_button)
	hud.screen_tapped.connect(_on_screen_tapped)
	hud.pause_pressed.connect(_on_pause_pressed)
	hud.play_pressed.connect(_on_play_pressed)
	hud.tutorial_pressed.connect(func():
		if state == State.TITLE:
			_tutorial_requested = true
			_on_play_pressed())
	hud.armory_pressed.connect(_open_armory)
	hud.armory_buy.connect(_buy_upgrade)
	hud.bazaar_look.connect(_bazaar_preview)
	hud.bazaar_buy.connect(_bazaar_buy)
	hud.heroes_pressed.connect(_open_heroes)
	hud.records_pressed.connect(_open_records)
	hud.drops_pressed.connect(_open_drops)
	hud.drops_closed.connect(_drops_closed)
	hud.road_pressed.connect(_open_road)
	hud.road_claim.connect(_claim_road)
	hud.road_claim_all.connect(_claim_road_all)
	hud.road_closed.connect(_drops_closed)
	hud.mastery_pressed.connect(_open_mastery)
	hud.mastery_train.connect(_train_hero)
	hud.style_pressed.connect(_open_style)
	hud.feats_pressed.connect(_open_feats)
	hud.feats_hero_pressed.connect(func(id: String): _open_feats(id))
	hud.prize_worn.connect(_on_prize_worn)
	hud.prize_opened.connect(_on_prize_opened)
	hud.see_looks.connect(func(id: String, lv: int):
		_open_style(id)
		hud.style_show_new(lv))
	hud.style_wear.connect(_wear_look)
	hud.style_closed.connect(func(id: String):
		var cfg := _load_save()
		HeroStyle.mark_seen(cfg, id)
		write_save(cfg)
		hud.refresh_looks_badge()
		if hud._heroes_box.visible:
			hud.show_heroes(true, _hero_rows(), coins))
	hud.found_wear.connect(_wear_found)
	hud.copy_report_pressed.connect(func():
		DisplayServer.clipboard_set(_last_report)
		Sfx.play("click"))
	hud.hero_pick.connect(_pick_hero)
	hud.resume_pressed.connect(func(): if state == State.PAUSED: _resume())
	hud.quit_run_pressed.connect(_quit_to_title)
	# Version 164: TRY AGAIN answers after 0.3 s (a tap anywhere else still waits 1 s), with a click.
	hud.retry_pressed.connect(func(): if state == State.DEAD and not race and _state_time > 0.3 and not hud.armory_visible() and not hud.heroes_visible():
		Sfx.play("click")
		_restart())
	hud.music_toggled.connect(_set_music)
	hud.sounds_toggled.connect(_set_sounds)
	hud.graphics_toggled.connect(_set_graphics)
	hud.speed_test_pressed.connect(start_speed_test)
	hud.shake_changed.connect(_set_shake)
	hud.flashes_changed.connect(_set_flashes)
	hud.left_hand_toggled.connect(_set_left_hand)
	hud.tavern_walk_toggled.connect(_set_tavern_walk)
	hud.tavern_turn_changed.connect(_set_tavern_turn)
	hud.button_size_changed.connect(_set_button_size)
	hud.darkness_toggled.connect(_set_darkness)
	hud.pass_lost_restore.connect(func():
		Store.instance.restore()
		_open_pass())
	hud.vibration_toggled.connect(_set_vibration)
	hud.colorblind_toggled.connect(_set_colorblind)
	hud.text_big_toggled.connect(_set_text_big)
	hud.calm_toggled.connect(_set_calm)
	hud.reports_toggled.connect(_set_reports)
	hud.dash_flicked.connect(func(d: Vector2): if hero: hero.dash(Vector3(d.x, 0, d.y)))
	hud.pass_pressed.connect(_open_pass)
	hud.pass_buy.connect(func(): Sfx.play("click"); Store.instance.buy())
	hud.pass_restore.connect(func(): Sfx.play("click"); Store.instance.restore())
	hud.daily_pressed.connect(_open_daily)
	hud.daily_start.connect(func():
		if state == State.TITLE and Curses.can_play(Store.owned(), _load_save()):
			_daily_requested = true
			_on_play_pressed())
	hud.event_pressed.connect(_open_event)
	hud.race_pressed.connect(_open_race)
	hud.race_find.connect(_race_find)
	hud.race_go.connect(_race_go)
	hud.race_again.connect(_race_again)
	hud.race_claim.connect(_claim_race_road)
	hud.race_to_title.connect(_race_to_title)
	hud.race_surge_pressed.connect(race_fire_surge)
	_race_clock = Race.Clock.new()
	_race_clock.on_tick = _race_tick
	add_child(_race_clock)
	hud.event_run.connect(func(): start_event("run"))
	hud.event_hunt.connect(func(t: int): start_event("hunt", t))
	hud.event_claim.connect(_claim_event_road)
	hud.event_caskets.connect(_open_caskets)
	hud.event_closed.connect(func(): if state == State.TITLE and hud.title_visible(): hud.show_title(true, _best_text(), coins))
	hud.curses_pressed.connect(_open_curses)
	hud.curse_toggled.connect(_toggle_curse)
	hud.title_pressed.connect(_end_to_title)
	hud.relic_chosen.connect(_on_relic_chosen)   # build 962
	hud.relic_picked.connect(_pick_relic)
	hud.pass_dive.connect(_start_dive)   # version 280: the Free Dive
	hud.continue_pressed.connect(_on_continue_pressed)
	hud.start_floor_pressed.connect(cycle_start_floor)   # version 309
	hud.modes_pressed.connect(func(): _tavern_go("modes", func(): hud.show_modes(true)))   # (Dec 21: the Bone Tavern's Modes door)
	hud.title_world_tapped.connect(_tavern_tapped)
	hud.title_world_swiped.connect(_tavern_swiped)
	hud.tavern_corner_pressed.connect(_tavern_look)
	hud.tavern_rematch_pressed.connect(_tavern_rematch)
	hud.heroic_pressed.connect(_switch_heroic)
	hud.quick_pressed.connect(start_quick)   # version 310
	hud.rush_pressed.connect(start_rush)   # Dec 16 2026: Boss Rush
	hud.weekly_pressed.connect(start_weekly)   # Dec 16 2026: the Weekly Crypt
	hud.today_chest_pressed.connect(open_today_chest)   # version 311
	hud.today_go.connect(_today_go)   # round-6 fix 6: a mode goal's GO
	hud.light_run.connect(func():   # round-6 fix 6: PLAY on a light event's screen
		if state == State.TITLE and LightEvents.live():
			_light_requested = true
			hud.show_light(false)
			_on_play_pressed())
	hud.light_claim.connect(_claim_light)
	hud.hero_trial.connect(_try_hero)
	hud.share_pressed.connect(_share)
	hud.loop_deeper.connect(_open_omens)
	hud.loop_bank.connect(_bank_run)
	hud.omen_picked.connect(_pick_omen)
	hud.reminders_toggled.connect(_set_reminders)
	hud.reminders_answered.connect(func(on: bool):
		hud.show_reminders_ask(false)
		_set_reminders(on))
	hud.reports_answered.connect(func(on: bool):
		hud.show_reports_ask(false)
		_set_reports(on)
		if on:
			Telemetry.instance.daily_open()
		if on and state in [State.DEAD, State.VICTORY] and _last_report != "":
			# The run that brought the question up wasn't sent (reports were still off), and
			# many testers only ever play that one.
			Telemetry.instance.send("run", _last_report))

	var cfg := _load_save()
	coins = int(cfg.get_value("stats", "coins", 0))
	_end_closed_daily(cfg)   # (hard-pass fix 3a; before the held coins, as it replays no room)
	_note_saved_rush()
	var spendable := RunSave.hold_replayed(coins)
	if spendable != coins:
		coins = spendable
		cfg.set_value("stats", "coins", coins)
	cfg.set_value("stats", "launches", int(cfg.get_value("stats", "launches", 0)) + 1)
	# Players from before Bone Drops find one waiting, so they see what the new button
	# does. (New players get their first for winning the tutorial.)
	if not cfg.has_section_key(Drops.SECTION, "gift"):
		cfg.set_value(Drops.SECTION, "gift", true)
		if bool(cfg.get_value("stats", "first_run_done", false)):
			Drops.add(cfg)
	_welcome_back(cfg)
	# Build 962: a player from before the relics finds the first one waiting (shown at PLAY).
	if bool(cfg.get_value("stats", "first_run_done", false)) and Relics.start(cfg, maxi(roundi(record(cfg, "runs")),
			maxi(int(cfg.get_value("stats", "wins", 0)), int(cfg.get_value("stats", "best_floor", 0)) - 1))):
		_relic_due = Relics.def(Relics.worn(cfg))
	# Hard-pass fix 2: a new day opens here, so a finished Today Chest left shut yesterday is
	# opened for the player (Today._keep_unopened) and paid with this launch's save.
	Today.goals(cfg)
	_kept_note = Today.kept_line(cfg)
	# Hero Mastery levels reached in a run the app was closed during (points are saved after
	# every room, rewards at the end screen) are given now.
	for h: Dictionary in Heroes.LIST:
		var g := HeroMastery.grant(cfg, h.id)
		if int(g.coins) > 0:
			coins += int(g.coins)
			cfg.set_value("stats", "coins", coins)
		for l: Dictionary in g.levels:
			print("[mastery] %s level %d (on launch): %s" % [h.id, l.level, HeroMastery.level_text(l.level, h.id)])
	# A Crypt Race left by closing the game counts as a loss (so leaving can't dodge one).
	var left := Race.settle_left(cfg)
	if not left.is_empty():
		# Version 520: the match report saved when the game went to the background mid-race.
		var pending := str(cfg.get_value(Race.SECTION, "pending_match", ""))
		cfg.set_value(Race.SECTION, "pending_match", "")
		if pending != "":
			Telemetry.instance.send("match", pending)
		_race_note = "Your last Crypt Race was left before the end, so it counted as a loss%s." % \
			(" (%d trophies)" % int(left.delta) if int(left.delta) < 0 else "")
		print("[race] left race settled as a loss: %s" % left)
	write_save(cfg)
	_set_music(bool(cfg.get_value("settings", "music", true)), false)
	_set_sounds(bool(cfg.get_value("settings", "sounds", true)), false)
	_set_graphics(_saved_graphics(cfg), false)
	_set_shake(int(cfg.get_value("settings", "shake", 2)), false)
	# Flashes followed shake before v219: a player who turned shake down keeps fewer flashes,
	# and shake Off means Flashes Off (v219 review: it was Reduced, brighter than before).
	_set_flashes(clampi(int(cfg.get_value("settings", "flashes", int(cfg.get_value("settings", "shake", 2)))), 0, 2), false)
	_set_left_hand(bool(cfg.get_value("settings", "left_hand", false)), false)
	_set_tavern_walk(bool(cfg.get_value("settings", "tavern_walk", false)) and not "tavernstill" in OS.get_cmdline_user_args(), false)   # (lab arg)
	_set_tavern_turn(int(cfg.get_value("settings", "tavern_turn", 1)), false)
	_set_button_size(int(cfg.get_value("settings", "button_size", 0)), false)
	_set_darkness(bool(cfg.get_value("settings", "darkness_light", false)), false)
	_set_vibration(bool(cfg.get_value("settings", "vibration", true)), false)
	_set_colorblind(bool(cfg.get_value("settings", "colorblind", false)) or "colorblind" in OS.get_cmdline_user_args(), false)   # (lab arg colorblind)
	_set_calm(bool(cfg.get_value("settings", "calm", false)), false)
	_set_text_big(bool(cfg.get_value("settings", "text_big", false)) or "textbig" in OS.get_cmdline_user_args(), false)   # (lab arg "textbig")
	_auto_graphics = (bool(cfg.get_value("settings", "graphics_auto", false)) or not (cfg.has_section_key("settings", "graphics")
			or cfg.has_section_key("settings", "high_graphics"))) and not "autoplay" in OS.get_cmdline_user_args()
	_auto_rewatch = _auto_graphics
	hud.set_reports_label(bool(cfg.get_value("settings", "reports", false)), Telemetry.configured())
	_rem_blocked_said = PhoneReminders.blocked(cfg)   # (said only when it changes in a session)
	hud.set_reminders_label(PhoneReminders.on(cfg), _rem_blocked_said)
	PhoneReminders.refresh(cfg)
	if "reminders" in OS.get_cmdline_user_args():
		print("[reminders]\n" + PhoneReminders.describe(PhoneReminders.build(cfg, int(Time.get_unix_time_from_system()))))
	Telemetry.instance.daily_open()
	hud.set_coins(coins)

	if _straight_wanted():
		_straight_in()
		return
	Floors.lobby = Events.active() and not first_run_pending() and unlock_stage() >= CALM_RUNS
	_build_run()
	_load_room(0, false)
	hero.place_at(Vector3(0, 0, 2))
	_snap_camera()
	_set_state(State.TITLE)
	hud.show_hud(false)
	# While the screen is still black, before the title can be tapped. Version 165: a short
	# one for a new player (and on launches after this build's full one), see warmup.gd.
	var wcfg := _load_save()
	var short_warm := Warmup.core_only(wcfg)
	var warmed: bool = await Warmup.run(short_warm, 0 if short_warm else Warmup.resume_step(wcfg))
	if not short_warm:
		wcfg = _load_save()
		Warmup.mark_full(wcfg, warmed)   # v221: only a finished one; else where it stopped
		write_save(wcfg)
	_home_visit()
	hud.show_title(true, _best_text(), coins)
	Telemetry.step("title")   # (version 157: loading finished on a new install)
	_settle_events()
	_check_pass_lost()
	note_spot()
	_title_hero_line(hero.hero_id)
	var args := OS.get_cmdline_user_args()
	var plays_intro := (not "autoplay" in args and int(_load_save().get_value("stats", "launches", 1)) <= 1 \
			and Warmup.last_ms <= 6000) or "intro" in args
	if is_instance_valid(LoadScreen.current):
		# (Dec 17: with no opening, its logo glides up onto the title's)
		LoadScreen.current.finish(0.5, null if plays_intro else hud.title_logo())
	_fade(1.0, 0.0, 0.6)
	if not "autoplay" in args or "intro" in args:
		# Version 164: the whole opening plays on the first launch only.
		var first_launch := int(_load_save().get_value("stats", "launches", 1)) <= 1
		var after: Array[Callable] = []
		# Version 168 (first 5 minutes): a brand-new player goes from the opening straight
		# into the tutorial. First 30 seconds polish (Dec 16 2026): on a slow phone too.
		if first_launch and first_run_pending() and not "autoplay" in args:
			after.append(_straight_to_tutorial)
		after.append(_ask_reports_on_title)
		after.append(func(): Telemetry.step("intro_end"))
		after.append(_ask_reminders_on_title)
		after.append(_maybe_event_splash.bind(false))
		# Version 568 (report check of Dec 2): a phone that needed over 6 s to load would play
		# the opening in slow motion too, so it doesn't play there.
		if plays_intro:
			_play_intro()
			for f: Callable in after:
				intro.finished.connect(f)
		else:
			# Dec 17 (Jesse's Fold recordings): every later launch used to play the opening's
			# last second (the old crypt with its cartoon skeletons, BONE CHAIN and "Dash.
			# Chain. Descend.") gliding onto the title, crossfading with the loading screen's
			# logo: for a moment three logos sat on top of each other. Now the loading screen
			# fades straight into the title (its logo and music) and that's all.
			Music.play(title_track())
			get_tree().create_timer(0.7, true, false, true).timeout.connect(func():
				for f: Callable in after:
					f.call())
	else:
		Music.play("dungeon")
	if "speedtest" in args:
		get_tree().create_timer(1.0).timeout.connect(start_speed_test)
	elif "autoplay" in args:
		add_child(Autoplay.new())


## Dec 23 2026 ("first fight sooner for new players", Jesse's pick): a brand-new player's
## launch opens the tutorial's first room straight from the loading screen. It used to make the
## title and its room ready, show them for two seconds, then load the crypt behind a second
## loading screen: 15 s from opening the game to the first room on a fast phone (a Galaxy Fold,
## Dec 22), 5 of them after the title was up, and a third of the loading was for the title.
## The title, with the tavern, is there when the tutorial ends.
var _straight := false   # (the launch screen is still up, the first room is on its way)
var _win_warmed := false
var _warm_second := false   # (this launch prepared only the tutorial: see _descend)

func _straight_wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	if "autoplay" in args and not "straight" in args or "intro" in args or "speedtest" in args:
		return false
	return first_run_pending() and int(_load_save().get_value("stats", "tutorial_deaths", 0)) == 0


func _straight_in() -> void:
	print("[run] straight into the tutorial")
	_straight = true
	hud.show_title(false)
	hero = Hero.spawn(world, Vector3(0, 0, 2), Heroes.selected(_load_save()))
	if "autoplay" in OS.get_cmdline_user_args():
		add_child(Autoplay.new())   # (the lab's robot, "autoplay straight")
	_start_run()


## Version 168: the first launch's opening hands over to the tutorial's first room, after a
## short look at the title (PLAY still works if they tap it first).
func _straight_to_tutorial() -> void:
	await get_tree().create_timer(0.9).timeout
	if state == State.TITLE and first_run_pending() and hud.title_visible() and not hud.covers_world():
		print("[run] straight into the tutorial")
		_start_run()


## The opening scene, which hands over to the title screen (the music starts on its big hit).
func _play_intro() -> void:
	intro = Intro.new()
	intro.logo = hud.title_logo()
	intro.logo.modulate.a = 0.0
	intro.music.connect(func(): Music.play(title_track()))
	add_child(intro)


func _setup_environment() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.19, 0.28)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Version 367 (visual review of 366, fix 1): whites roll off instead of clipping, so a
	# silver helmet or a skull keeps its shading under bright light (exposure up to match).
	env.tonemap_exposure = 1.2
	env.tonemap_white = 2.5
	# A touch more colour and contrast, so the brighter rooms stay rich, not milky.
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.12
	env.glow_enabled = true
	env.glow_intensity = GLOW
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	# Tight glow (the small levels) around bright things, and only a touch of the wide
	# level that used to spread a white haze over big moments.
	for i in 7:
		env.set_glow_level(i, [0.0, 0.5, 1.0, 0.0, 0.3, 0.0, 0.0][i])
	env.fog_enabled = true
	env.fog_light_color = Color(0.03, 0.03, 0.06)
	env.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var moon := DirectionalLight3D.new()
	_moon = moon
	moon.rotation = Vector3(deg_to_rad(-55), deg_to_rad(-35), 0)
	moon.light_color = Color(0.55, 0.6, 0.9)
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	# Version 422 (speed pass): one shadow map, not four. With 4 splits every skeleton, wall
	# and prop was drawn into the shadows up to four times: 43% of all draw calls in the Speed
	# Test. The camera looks down from one height, so the splits bought nothing you can see.
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(moon)
	# Build 958 (the freeze at the first VICTORY): this renderer makes other programs for a scene
	# whose every sun throws shadows. In a run the hero's own two lights (hero.gd) throw none; as
	# the win screen hides the hero they went out with them, and on High everything in the room
	# was prepared again in one frame. This one, which lights nothing, stands in for them.
	_still = DirectionalLight3D.new()
	_still.name = "StillSun"
	_still.light_energy = 0.0
	_still.light_cull_mask = Hero.HERO_LIGHT_LAYER
	_still.shadow_enabled = false
	_still.visible = false
	world.add_child(_still)


## The stand-in sun is up whenever a run's room shows without the hero's lights.
func _still_tick() -> void:
	var want := state != State.TITLE and not (hero != null and is_instance_valid(hero) and hero.lights_on())
	if _still.visible != want:
		_still.visible = want


# ---------------------------------------------------------------- per frame

## Counts what's added to the game during play, so the run report can say what appeared
## in the longest frame (a hitch the first time something is drawn names its culprit).
func _count_added(n: Node) -> void:
	if state != State.PLAYING:
		return
	var key := n.get_class()
	var s: Script = n.get_script()
	if s and s.resource_path != "":
		key = s.resource_path.get_file().get_basename()
	_added_now[key] = int(_added_now.get(key, 0)) + 1


## "projectile 3, CPUParticles3D 2" from the last two frames' additions, most first.
static func _added_text(a: Dictionary, b: Dictionary) -> String:
	var all := a.duplicate()
	for k in b:
		all[k] = int(all.get(k, 0)) + int(b[k])
	var keys := all.keys()
	keys.sort_custom(func(x, y): return all[x] > all[y])
	var parts := []
	for k in keys.slice(0, 5):
		parts.append("%s %d" % [k, all[k]])
	return ", ".join(parts)


func _process(delta: float) -> void:
	_state_time += delta
	# Version 279: the deal's pop-up waits for the bare title (Play's answer often comes while
	# the splash still shows).
	if state == State.TITLE and fmod(_state_time, 1.0) < delta and _deal_checked != _deal_key():
		_deal_pop()
	if state == State.PLAYING:
		_tip_clock += delta
	if not _meet_queue.is_empty():
		_meet_tick()   # version 170: one new-skeleton line at a time
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _frame_us) / 1000.0 if _frame_us > 0 else 0.0
	_frame_us = now
	var added := _added_now
	var added_before := _added_before
	_added_before = added
	# Version 163 (Tweaks report #11): three Dictionaries take turns instead of a new one each
	# frame (added_before is still read below this frame, so it is emptied next frame).
	_spare_added.clear()
	_added_now = _spare_added
	_spare_added = added_before
	if _pause_wanted:
		if state == State.PLAYING:
			_pause_wanted = false
			_pause()
		elif state not in [State.TRANSITION, State.UPGRADE]:
			_pause_wanted = false
	_still_tick()
	var cover := state != State.PLAYING and hud.covers_world()
	if get_viewport().disable_3d != cover:
		get_viewport().disable_3d = cover
	_update_surge(delta)
	# (hard-pass fix 1a: the chain, the Hourglass and the rest of the run's rules step like the
	# hero, so one long frame never runs them ahead of the hero)
	var gdt := GameClock.step(delta)
	if state == State.PLAYING:
		_run_time += delta
		# Dec 19 2026 (80-critic re-review, modes panel: "Boss Rush says against the clock, but
		# no clock is on screen"): the room plate shows the boss count and the running clock.
		if rush and not _rush_done:
			_rush_clock_t -= delta
			if _rush_clock_t <= 0.0:
				_rush_clock_t = 0.25
				hud.set_rush_clock("BOSS %d/%d · %s" % [_rush_beaten + 1, _rush_order.size(), BossRush.clock(_run_time)])
		elif duel and not _duel_done:
			_rush_clock_t -= delta
			if _rush_clock_t <= 0.0:
				_rush_clock_t = 0.25
				hud.set_rush_clock("%s · %s" % [BossRush.clock(_run_time), "BEST " + BoneTavern.clock(_boss_time_was) if _boss_time_was > 0.0 else "REMATCH"])
		elif stand_on():
			_stand_step(delta)
		elif hud.has_rush_clock() and (_in_boss_room() or not quick or weekly):   # (Quick Play's count stays up to the boss's door)
			hud.set_rush_clock("")
		# Fix 5 of the 80-critic review: the Daily and the Weekly show the score and the best to beat.
		if (daily or weekly) and not race:
			_race_score_t -= delta
			if _race_score_t <= 0.0:
				_race_score_t = 0.25
				hud.set_score_race(_score_race_text())
		elif hud.has_score_race():
			hud.set_score_race("")
		record_add("time", delta)
		_place_t -= delta
		if _place_t <= 0.0:
			_note_place()
		if _long and alive_enemies > 0:
			_part_t += gdt   # (LongFloor: how long this room's fight has been going)
		if curses.has("hourglass") and not _hourglass_out and alive_enemies > 0:
			_hourglass_left -= gdt
			if _hourglass_left <= 0.0:
				_hourglass_out = true
				hud.callout("TIME'S UP!", Color(1, 0.4, 0.35))
				Sfx.play("warn")
			hud.set_timer(_hourglass_left)
		if frame_ms > _longest_ms and _state_time > 0.5:   # not the room's own loading
			_longest_ms = frame_ms
			_longest_at = "F%d R%d" % [floor_num, _room_index + 1]
			_longest_new = _added_text(added_before, added)
		_fps_t += delta
		_auto_play_t += delta
		if _auto_rewatch and not _auto_graphics and graphics_level > 0 and _auto_play_t >= 600.0:
			_auto_play_t = 0.0
			_auto_graphics = true
			_auto_seen = 120   # watch for one more minute
			_auto_fps.clear()
		if frame_ms > 250.0:
			_hitch_second = true
		if _state_time > 0.5 and _frame_hist.size() == 251:
			_frame_hist[mini(int(frame_ms), 250)] += 1
		if _fps_t >= 1.0:
			_fps_t = 0.0
			var f := Engine.get_frames_per_second() if fps_override < 0.0 else fps_override
			_fps_sum += f
			_fps_n += 1
			_fps_low = minf(_fps_low, f)
			# Not a room's first-draw hitches, and not a second with one long freeze in it: on a
			# new install a fast phone still prepares a few looks the first time they're drawn,
			# and that once switched a Galaxy S23 Ultra to Low graphics. A slow phone is slow
			# every second, with no single freeze needed.
			if _auto_graphics and _state_time >= 3.0 and (not _hitch_second or fps_override >= 0.0):
				_watch_frame_rate(f)
			_hitch_second = false
		if _combo_left > 0.0:
			# (round-4 fix 1: the clock waits while nothing can be hit, and starts again full)
			var up := _chain_target_up()
			if up and _chain_held:
				_combo_left = maxf(_combo_left, chain_time())
			_chain_held = not up
			if up:
				_combo_left -= gdt
				if _combo_left <= 0.0:
					_break_chain()
		if chain >= 2.0:
			_hot_chain_t += gdt
		_room_watchdog(delta)
		if chain >= 2.999:
			_top_chain_t += gdt
			_best_chain_hold = maxf(_best_chain_hold, _top_chain_t)
			if _top_chain_t >= 30.0:
				_feat("linked")
		else:
			_top_chain_t = 0.0
	if _hit_stop_left > 0.0:
		_hit_stop_left -= delta / maxf(Engine.time_scale, 0.01)
		if _hit_stop_left <= 0.0:
			Engine.time_scale = 0.12 if _lesson_left > 0.0 else 1.0
	_update_dash_lesson(delta / maxf(Engine.time_scale, 0.01))
	if _nudge_left > 0.0:
		_nudge_left = 0.0 if hero == null or hero.is_dashing() else _nudge_left - delta
	_tick_dash_drill(delta)
	_special_nudge_check(delta)
	_update_glow(delta / maxf(Engine.time_scale, 0.01))
	_update_camera(delta / maxf(Engine.time_scale, 0.01))
	_update_exit_arrow()
	if state == State.TITLE and Engine.get_process_frames() % 60 == 0:
		_check_new_day()


## The Daily day turns over at 07:00 UTC, often while the game waits on the title or in the
## background. The title's gold lines (streak, today's coin bonus), the Daily's PLAYED or
## READY tag and an open Daily Crypt screen are worked out again for the new day; before,
## they said "played" and offered no START until the screen was opened again.
var _shown_day := ""


func _check_new_day() -> void:
	var day := Curses.today()
	if day == _shown_day or hud == null:
		return
	var first := _shown_day == ""
	_shown_day = day
	if first or state != State.TITLE:
		return
	print("[run] a new Daily day: %s" % day)
	if hud.title_visible():
		if not _settle_events():   # (an event that ended while the title was up)
			hud.show_title(true, _best_text(), coins)
	if hud.modes_visible():
		hud.show_modes(true)
	if hud.daily_visible():
		_show_daily()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		away = true
		if what == NOTIFICATION_APPLICATION_PAUSED:
			_keep_daily_health()
			_keep_rush_clock()
			_report_left()
			PhoneReminders.refresh(_load_save())
			if not _feats_unsaved.is_empty() or not _taught_unsaved.is_empty():
				var fcfg := _load_save()
				_flush_feats(fcfg)
				write_save(fcfg)
		if state == State.PLAYING:
			_pause()
		elif state == State.TRANSITION:
			_pause_wanted = true
		if Telemetry.instance:
			Telemetry.instance.set_away(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		away = false
		if is_instance_valid(_room_veil):
			# (Dec 23 2026: back before the loading screen has gone, e.g. from the phone's own
			# welcome bubble at launch: the room opens as it would have, not on the pause menu)
			_pause_wanted = false
		if Telemetry.instance:
			Telemetry.instance.set_away(false)
		if Store.instance:
			Store.instance.recheck()
		if what == NOTIFICATION_APPLICATION_RESUMED and _clock:
			_clock.ask()   # version 213: Google's time again after the phone slept
		_check_new_day()
		_check_reminders_allowed()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		PhoneReminders.refresh(_load_save())
		if Telemetry.instance:
			Telemetry.instance.session_open(false)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and _tavern_view != "" and not hud.covers_world():
		# (Dec 24: a screen over the corner closes first; a relic shown over the stairs ignored Back.)
		if _tavern_view != "stairs":
			_tavern_look("")   # (Bone Tavern: back from a corner to the room's middle)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android's back button pauses the game and resumes it again; from the end screens it
		# goes to the title, and from the title it leaves.
		if UpdateGate.instance and UpdateGate.instance.showing():
			if not UpdateGate.instance.forced():
				UpdateGate.instance.later()   # the update can still wait: back is LATER
				return
			if Telemetry.instance:
				Telemetry.instance.session_open(false)
			get_tree().quit()   # a version days out of date can't be played, so back leaves
			return
		if hud.give_up_visible():
			hud.close_give_up()   # (Back keeps the saved run)
			return
		if hud.pass_lost_visible():
			hud.show_pass_lost(false)   # (Dec 24: Back on this box used to leave the game)
			return
		if hud.feedback_visible():
			hud.show_feedback(false)
			return
		if hud.race_screen.back_pressed():
			return
		if hud.leaders_visible():
			hud.close_leaders()
			return
		if is_instance_valid(speed_card):
			speed_card.queue_free()
			speed_card = null
			return
		if hud.reminders_ask_visible():
			hud.show_reminders_ask(false)
			_set_reminders(false)   # backing out is a no
			return
		if hud.reports_ask_visible():
			hud.show_reports_ask(false)
			_set_reports(false)   # backing out of the question is a no
			return
		if hud.armory_visible():
			hud.show_armory(false)
			return
		if hud.pass_visible():
			hud.show_pass(false)
			return
		if hud.daily_visible():
			hud.show_daily(false)
			return
		if hud.omens_visible():
			hud.show_omens(false)
			return
		if hud.feats_visible():
			hud.close_feats()
			return
		if hud.relic_won_visible():
			hud.relic_won_back()
			return
		if hud.relics_visible():
			hud.close_relics()
			return
		if hud.form_book_visible():
			hud.close_form_book()
			return
		if hud.style_visible():
			hud.close_style()
			return
		if hud.mastery_visible():
			hud.close_mastery()
			return
		if hud.heroes_visible():
			hud.show_heroes(false)
			return
		if hud.modes_visible():
			hud.show_modes(false)
			return
		if hud.drops_visible():
			hud.back_drops()
			return
		if hud.splash_visible():
			hud.hide_event_splash()
			return
		if hud.event_visible():
			hud.event_back()
			return
		if hud.road_visible():
			hud.close_road()
			return
		if hud.records_visible():
			hud.show_records(false)
			return
		if hud.light_visible():
			hud.show_light(false)
			return
		if hud.today_visible():
			hud.show_today(false)   # version 311
			return
		if hud.rewards_visible():
			hud.show_rewards(false)
			return
		if hud.settings_visible():
			hud.show_settings(false)
			return
		match state:
			State.PLAYING:
				_pause()
			State.TRANSITION:
				_pause_wanted = true
			State.PAUSED:
				_resume()
			State.UPGRADE:
				# Version 211 (Tweaks report #4): Back on the blessing cards or the doors did nothing.
				if hud.form_visible():
					hud.form_next()
				else:
					hud.menu_note("Pick a door to go on" if hud.doors_visible() else "Pick a card to go on", 1.8)
			State.DEAD, State.VICTORY:
				_end_to_title()
			State.TITLE:
				# Version 164: Back skips the intro, and the title needs Back twice to leave
				# (one stray Back used to close the game).
				if is_instance_valid(intro):
					intro.skip()
					return
				if _walk != null and hud.title_visible() and _walk.go_home():
					return   # (from anywhere in the tavern, Back is back to the door's view)
				if Time.get_ticks_msec() - _back_ms > 2000:
					_back_ms = Time.get_ticks_msec()
					hud.menu_note("Press Back again to leave", 2.0)
					return
				if Telemetry.instance:
					Telemetry.instance.session_open(false)
				get_tree().quit()


## Testers often leave mid-run (Home, or another app), and a run report only went out
## when a run ended, so those runs never showed. Once a run, leaving the game during it
## sends the run so far (if they come back and finish, the end report follows as usual).
func _report_left() -> void:
	if not (state in [State.PLAYING, State.PAUSED, State.UPGRADE, State.TRANSITION]) or hero == null or hero.dead \
			or _rep.get("left", false) or Telemetry.instance == null:
		return
	_rep["left"] = true
	if race and _race and not _race.over:
		# Version 520: if Android closes the game now, the race counts as a loss next launch;
		# this match report goes then (finishing the race replaces it).
		var cfg := _load_save()
		cfg.set_value(Race.SECTION, "pending_match", match_report(_race, "loss", "I disconnected (left the game mid-race)"))
		write_save(cfg)
	if first_run:
		Telemetry.step("left_" + _step_room())
	Telemetry.instance.send("run", run_report("Left the game on floor %d, room %d" % [floor_num, _room_index + 1]))


## The room for a first-week step (version 157): "room1" to "room5", or "boss".
func _step_room() -> String:
	return "boss" if _in_boss_room() else "room%d" % (_room_index + 1)


## The privacy policy (the same pinned page as the Play listing), opened from the pause
## menu, the reports question and the Crypt Pass screen.
const PRIVACY_URL := "https://github.com/incorruptibleyt/AAA-GAME-DESIGN/blob/9e5032cbbb548270be8253d71494a6af003075f9/PRIVACY.md"


## The game's Google Play page, for the share text.
const PLAY_URL := "https://play.google.com/store/apps/details?id=com.Bone_Chain_Dungeon_Roguelite.myapp"

## The first run each Daily day (from 07:00 UTC) to end pays this much more of its coins:
## a death, a cleared Daily Crypt, the end of the free floors, or BANK AND LEAVE.
const DAY_BONUS := 0.5
## Normal runs show SHARE RESULT too when a floor's boss falls for the first time ("boss")
## or a death sets a new best score ("best"). Set on each end screen; empty for none.
var _share_reason := ""
## Floors shown on the share card of a normal run (the last ones reached).
const SHARE_FLOORS := 3


## How much tougher skeletons are on the current floor.
## Skeleton health grows 55% per floor (compounding), so it keeps pace with a hero whose
## blessings stack up. Floor 4 skeletons have about 3.7x their floor 1 health.
## Floor 5 adds 60%, because a hero that deep is very strong. The endless loops below it
## add 45% a floor to floor 10, then 25% a floor, and each Omen of Bones 25%.
## (Version 124, audit fix 1: the damage blessings stop at 10 picks each, so a hero's damage
## stops growing around floor 13; at 45% a floor forever, floor 20 skeletons took 13 s each.)
func health_scale() -> float:
	var f := strength_floor()
	return heroic_mult() * pow(1.55, mini(f, 4) - 1) * pow(1.6, clampi(f - 4, 0, 1)) \
		* pow(1.45, clampi(f - 5, 0, 5)) * pow(1.25, clampi(f - 10, 0, 5)) \
		* pow(1.12, maxi(f - 15, 0)) * pow(1.0 + Loops.pct("bones"), _omen("bones"))
	# (v219 fix 30 made it 35% a floor past 15. Version 283, Tweaks report #2: with the damage
	# cards maxed by then, that made floor 20 skeletons take 21 s each, a slog, not a danger.
	# Now 12% a floor, and damage_scale makes them hit harder instead.)


## The floor whose strength skeletons, bosses and coins have: the floor itself, or floor 3
## in the Free Dive (version 280), whose floor 6 is a taste, not a wall. Quick Play (version
## 310) is floor 2's strength on every place: three blessings and two picks don't make a
## floor-5 hero, and the robot's mage took over a minute on the Sand Pharaoh alone.
func strength_floor() -> int:
	if rush or duel:
		return mini(floor_num, BossRush.STRENGTH)
	return DIVE_STRENGTH if dive else (mini(floor_num, QUICK_STRENGTH) if quick else floor_num)


## Skeletons hit 35% harder per floor, and 50% per floor below floor 5 (the endless loops).
## When the Hourglass runs out they hit 25% harder still, and each Omen of Blades adds 25%.
## (Floor 5 used to jump by 50% too, and the free game ended on a wall of King hits.)
## The very first run's floor hits a quarter softer: a brand-new player who hadn't found
## the dash yet could fall in the first room in 17 seconds.
func damage_scale() -> float:
	var f := strength_floor()
	# (Version 283, Tweaks report #2: +30% a floor more past floor 15, so the deep end stays
	# deadly through danger instead of long fights.)
	return (1.0 + 0.35 * (f - 1) + 0.15 * maxi(f - 5, 0) + 0.3 * maxi(f - 15, 0)) * (1.0 + Curses.num("hourglass", 2) / 100.0 if _hourglass_out else 1.0) \
		* pow(1.0 + Loops.pct("blades"), _omen("blades")) * newcomer_mult() * heroic_mult() \
		* (1.0 + STAND_SHARP * (_stand_wave - 1) if quick and not weekly else 1.0) * (1.0 + (0.0 if _in_boss_room() else wake(Wakes.HARD)))
	# (Dec 29 2026: a boss is not made harder by it: bosses already cost a new player half their
	# health, the rooms next to none)


## How awake the crypt is in this run (crypt_wakes.gd, Dec 29 2026): 0 asleep to Wakes.MOST.
var wakes := 0
var _wake_told := false
var _wake_news := false   # it woke a step just now, not yet said
var _room_health := 0.0   # health lost in this room so far


## Whether the crypt wakes at all in this run.
func can_wake() -> bool:
	return not (first_run or daily or weekly or race or event != "" or bench or _side_run())


## What the crypt's step adds on this floor, from one of Wakes' lists.
func wake(list: Array) -> float:
	var n := wake_level()
	return float(list[n]) * Wakes.share(floor_num) if n > 0 else 0.0


## Heroic has it raging from the first room on.
func wake_level() -> int:
	if not can_wake() or Wakes.share(floor_num) <= 0.0:
		return 0
	return Wakes.MOST if curses.has("heroic") else wakes


## How many small skeletons may spring at the hero at the same time (skeleton_minion.gd).
func springs() -> int:
	if first_run:
		return 0
	if hero != null and hero.health < hero.max_health * 0.3:
		return 1   # (nearly down: one at a time)
	return int(Wakes.SPRINGS[wake_level() if can_wake() and Wakes.share(floor_num) > 0.0 else 1])


## How far it may wake here (not at all for someone who keeps falling on floor 1).
func _wake_most() -> int:
	return 0 if floor_num == 1 and _struggling else Wakes.MOST


## The first room after the crypt woke a step says so: a banner in place of the room's number
## (the corner has that) and what it means.
func _wake_said() -> void:
	var n := wake_level()
	hud.banner(Wakes.WORDS[n], Wakes.COLS[n])
	hud._wake_flames.pop()
	Sfx.play("roar", 0.35, 0.7)
	var pct := roundi(100.0 * wake(Wakes.COINS))
	if not taught("wakes"):
		mark_taught("wakes")
		_wake_told = true
		hud.tip("That was too easy for you, so the crypt stirs: tougher skeletons, but +%d%% coins" % pct, 5.0, 0.8)
	elif Doors.room_tip(_door) == "":
		hud.tip(str(Wakes.NOTES[n]) % pct, 3.0, 0.8)


## A room (or a boss) is won: the crypt wakes a step, settles a step, or stays as it is.
func _wake_step() -> void:
	if not can_wake() or hero == null or curses.has("heroic"):
		return
	var was := wakes
	wakes = Wakes.after(wakes, _room_health / maxf(hero.max_health, 1.0), hero.health / maxf(hero.max_health, 1.0), _wake_most())
	_wake_news = wakes > was
	if not _rep.is_empty():
		(_rep.get_or_add("wakes", []) as Array).append("%d" % wakes)
	if wakes != was:
		print("[wakes] F%dR%d lost %d, %d left: %d to %d" % [floor_num, _room_index + 1, roundi(_room_health), roundi(hero.health), was, wakes])
	_room_health = 0.0


## Heroic (a free curse after the floor 5 boss, version 151): skeletons and bosses have 35%
## more health and hit 35% harder, and coins come 50% faster (v675: both numbers are the
## Curse's own, curses.gd).
func heroic_mult() -> float:
	return 1.0 + Curses.pct("heroic") if curses.has("heroic") else 1.0


## "  (Heroic +50%)" after the run's coins on the end screens.
func _heroic_tag() -> String:
	return "  (Hard Mode +%d%%)" % roundi(Curses.num("heroic", 1)) if curses.has("heroic") else ""


## Version 152 (Heroic polish): is Heroic switched on for the next run? (The title's PLAY
## pill.) And has it opened but not been looked at yet? (The MODES pill and the Curses card.)
func heroic_on() -> bool:
	var cfg := _load_save()
	return Curses.chosen(cfg, Store.owned()).has("heroic")


func heroic_new() -> bool:
	var cfg := _load_save()
	return Curses.unlocked("heroic", cfg) and not bool(cfg.get_value(Curses.SAVE_SECTION, "heroic_seen", false))


## Version 147 (hard review of v143, item 2): a new tester fell in the tutorial's first room
## in 49 s. The tutorial's first room now hits at half strength (the rest of the tutorial
## floor 0.75, as before).
## Version 149 (difficulty review, fix 1): the help after the tutorial lasts until a player
## has beaten floor 1 twice (the tutorial counts), not just their first runs: 23 of 30 deaths
## of players with a small Armory were on floor 1, some long after their 4th run. Two floor-1
## falls in a row make floor 1 softer still, with more hearts, until it's beaten.
## Never in the Daily Crypt or the event, so those stay the same for everyone.
const NEWCOMER_CLEARS := 2   # floor-1 wins before the help ends
const NEWCOMER_MULT := 0.85
const STRUGGLE_FALLS := 2    # floor-1 falls in a row before the extra help
const STRUGGLE_MULT := 0.75
const STRUGGLE_HEARTS := 1.5
const ASSIST := "assist"
var _newcomer := false
var _struggling := false


## Version 169: the tutorial is now 3 rooms, so a player who goes straight on to floor 2
## has 2 blessings instead of 5. They get the 3 missing ones as they go down (_tutorial_gifts),
## and that floor hits a little softer, like a newcomer's floor 1.
var _after_tutorial := false

func newcomer_mult() -> float:
	if floor_num == 2 and _after_tutorial and not daily and event == "":
		return NEWCOMER_MULT
	if floor_num != 1:
		return 1.0
	if first_run:
		return 0.5 if _room_index == 0 else 0.75
	if daily or event != "":
		return 1.0
	return STRUGGLE_MULT if _struggling else (NEWCOMER_MULT if _newcomer else 1.0)


## Hearts drop this much more often while the extra floor-1 help is on.
func assist_hearts() -> float:
	return STRUGGLE_HEARTS if _struggling and floor_num == 1 and not first_run and not daily and event == "" else 1.0


## Floor-1 wins so far. Saves from before version 149 didn't count them: a player whose
## best boss is floor 2 or deeper has plainly beaten floor 1 enough, and one whose best is
## floor 1 has won there as often as they've won at all.
func f1_clears(cfg: ConfigFile) -> int:
	if cfg.has_section_key(ASSIST, "f1_clears"):
		return int(cfg.get_value(ASSIST, "f1_clears"))
	var best := _best_boss(cfg)
	if best >= 2:
		return NEWCOMER_CLEARS
	return mini(int(cfg.get_value("stats", "wins", 0)), NEWCOMER_CLEARS) if best == 1 else 0


## Is the run starting now one that gets the floor-1 help?
func _check_newcomer() -> void:
	var cfg := _load_save()
	_newcomer = f1_clears(cfg) < NEWCOMER_CLEARS
	_struggling = int(cfg.get_value(ASSIST, "f1_falls", 0)) >= STRUGGLE_FALLS


## Version 150 (coins review, fix 2): a floor-1 death in rooms 1-2 paid about 10 coins, so
## the players who most need the Armory could barely buy it. While the floor-1 help is on, a
## floor-1 death pays at least BRAVE_BASE coins plus BRAVE_ROOM for each room cleared (the
## run's own coins count toward it). It ends with the help, after two floor-1 wins.
const BRAVE_BASE := 30
const BRAVE_ROOM := 10


func _brave_coins() -> int:
	if floor_num != 1 or first_run or daily or event != "" or not (_newcomer or _struggling):
		return 0
	# (a long hall counts as the two rooms it is)
	var rooms := _room_index + (1 if LongFloor.is_long(_run) and _room_index > LongFloor.HALL else 0)
	return maxi(0, BRAVE_BASE + BRAVE_ROOM * rooms - run_coins)


## Counts a floor-1 win or fall (not the Daily Crypt or the event). `cfg` is written by the caller.
func _note_floor_one(cfg: ConfigFile, won: bool) -> void:
	if floor_num != 1 or daily or event != "":
		return
	if won:
		cfg.set_value(ASSIST, "f1_clears", mini(f1_clears(cfg) + 1, 99))
		cfg.set_value(ASSIST, "f1_falls", 0)
	elif not first_run:
		cfg.set_value(ASSIST, "f1_falls", int(cfg.get_value(ASSIST, "f1_falls", 0)) + 1)


func speed_scale() -> float:
	return minf(1.3, 1.0 + 0.05 * (strength_floor() - 1)) * (1.0 + Curses.pct("restless") if curses.has("restless") else 1.0) * (1.0 + Curses.pct("frenzy") if curses.has("frenzy") else 1.0) * (1.0 + (0.0 if _in_boss_room() else wake(Wakes.QUICK)))


## Daily Crypt rules and Omens that change coins and hearts.
func coin_mult() -> float:
	var treasure := 1.0 + Doors.TREASURE_COINS if _door.get("kind", "") == "treasure" else 1.0
	return (1.0 + Curses.pct("rich") if curses.has("rich") else 1.0) * (1.0 + Curses.pct("heroic", 1) if curses.has("heroic") else 1.0) * pow(1.0 + Loops.pct("gold"), _omen("gold")) * treasure \
		* (1.0 + Doors.CURSED_COINS if _curse_omen != "" else 1.0) * _wave_worth(LongFloor.COINS) * (1.0 + (0.0 if curses.has("heroic") else wake(Wakes.COINS)))   # (Heroic pays its own)


## Hearts heal 20% more per floor, so they keep up with skeletons that hit harder deeper
## down (a flat 12 healed nearly every hit on floor 1 and barely dented floor 5).
## How much hearts and Vitality grow with the floor: +20% a floor up to floor 5 (the tuned
## early game, unchanged), then +35% a floor, like enemy hits, so deep floors stay fair.
func heal_scale() -> float:
	# Version 282 (Tweaks report #3): the strength floor, like health and damage, so the Free
	# Dive's floor 6 heals like the floor 3 its skeletons are (it healed like floor 6).
	var f := strength_floor()
	return 1.0 + 0.2 * (mini(f, 5) - 1) + 0.35 * maxi(f - 5, 0)


func heart_mult() -> float:
	return heal_scale() * (2.0 if curses.has("hearty") else 1.0)


## A golden arrow at the hero's feet pointing to the open door, so nobody gets lost.
func _update_exit_arrow() -> void:
	var show := state == State.PLAYING and hero != null and Room.current != null and Room.current.door_open
	if not show:
		if _exit_arrow:
			_exit_arrow.visible = false
		return
	if _exit_arrow == null:
		_exit_arrow = Node3D.new()
		world.add_child(_exit_arrow)
		var tri := CylinderMesh.new()
		tri.radial_segments = 3
		tri.rings = 1
		tri.top_radius = 0.38
		tri.bottom_radius = 0.38
		tri.height = 0.04
		var m := MeshInstance3D.new()
		m.mesh = tri
		m.material_override = U.unlit(Color(1.0, 0.8, 0.3, 0.85))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.scale = Vector3(0.7, 1, 1.2)
		m.rotation.y = PI   # put one corner of the triangle at -Z (forward)
		_exit_arrow.add_child(m)
	var door := Vector3(0, 0, -Room.HALF_L)
	var to := door - hero.global_position
	to.y = 0.0
	if to.length() < 2.0:
		_exit_arrow.visible = false
		return
	var d := to.normalized()
	var pulse := 1.3 + sin(Time.get_ticks_msec() * 0.008) * 0.2
	_exit_arrow.visible = true
	_exit_arrow.global_position = hero.global_position + d * pulse + Vector3.UP * 0.06
	_exit_arrow.rotation = Vector3(0, atan2(-d.x, -d.z), 0)


func _unhandled_input(event: InputEvent) -> void:
	# Space dashes on a keyboard (handy when testing on a computer).
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E and hero:
		hero.use_special()
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_SPACE and hero:
		var m := keyboard_move()
		var d := Vector3(m.x, 0, m.y) if m != Vector2.ZERO else -hero.global_transform.basis.z
		hero.dash(d)


func keyboard_move() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1
	return v.normalized()


# ---------------------------------------------------------------- camera and juice

## How much of the room's width the camera shows (the room is 12 wide). Showing about two
## thirds of it keeps the skeletons big on a phone; the camera follows the hero instead.
## Version 336 (visual review fix 1): 4.0, was 4.4, so everyone is a tenth bigger on a phone.
const VIEW_HALF_WIDTH := 4.0
## Version 430 (re-review of v428, fix 1): the fight camera's framing, as shares of the
## screen's height (0 top, 1 bottom). The camera aims to keep the hero's feet at FRAME_AIM,
## and never lets them go above FRAME_HIGH (under the top bar: v428 critics, "pinned under
## the score panel") or below FRAME_LOW, nor nearer than FRAME_ABOVE_DECK to the top of the
## DASH and special buttons (v423: "the ring touching DASH"). FRAME_DECK is where the
## buttons start when there are none on the screen. These replace HERO_ABOVE_CENTRE,
## TOP_SAFE, NEAR_EXTRA, NEAR_FEET_PX, HERO_LOWEST and FOE_HERO_LOW.
const FRAME_AIM := 0.56
const FRAME_HIGH := 0.36
const FRAME_LOW := 0.75
const FRAME_LEAN_LOW := 0.62
const FRAME_WIDE_LOW := 0.68   # (v501: the lowest the feet go on a 3:4 screen)
const FRAME_BOSS_LOW := 0.66
const FRAME_ABOVE_DECK := 0.085
const FRAME_DECK := 0.83
const HERO_HEAD := 1.9
## The title screen's lobby camera looks down at this angle (the fight camera is steeper),
## so the hero is seen from the front, and makes the hero this tall (a share of the free space).
const LOBBY_PITCH := 19.0   # (v623: was 24; lower, so faces show under brims and the King upstage stands lower)
## v580 (review of 567, fix 8: "with the Mage the camera looks down on the hat brim, so the
## hero has no face"): lower for the Mage, so the face shows under the brim.
const LOBBY_PITCH_MAGE := 14.0

func _lobby_pitch() -> float:
	if OS.has_environment("LOBBY_PITCH"):   # (lab only)
		return float(OS.get_environment("LOBBY_PITCH"))
	if hero != null and is_instance_valid(hero) and hero.hero_id == "mage":
		return float(OS.get_environment("LOBBY_PITCH_MAGE")) if OS.has_environment("LOBBY_PITCH_MAGE") else LOBBY_PITCH_MAGE
	return LOBBY_PITCH


const LOBBY_FILL := 0.86   # (v537: was 0.95, for the King raising his sword over them; v410: was 0.8)
const LOBBY_CAP := 0.6   # (v623: the hero at most this share of the screen's width tall; was 0.46)
const LOBBY_FACE_KING := 0.5
## Version 658 (12-critic review of 633, fix 6: "menus as key art"; critics G and H on the
## title: "a lineup, not a staged scene: the hero and the King both face the camera, the hero
## pressed against the King's legs, no gap and no dramatic light between them ... rebuild it as
## key art: the hero in a three-quarter back view on the near side, the King looming centre-back
## across a lit gap, the chain pulled tight; back light, fog and embers up to the logo; a
## 3-second loop: the King lifts his sword and the chain jerks"): the hero turns their back
## three-quarters to us, squaring up to him; he faces them across a pool of firelight.
const LOBBY_BACK := 2.3   # (radians from facing us; PI is their back)

## Version 677 (12-critic review of 662, fix 4: "the hero is a faceless back-turned blob";
## "re-stage each hero three-quarter over the shoulder, so the profile shows, weapon posed away
## from the King"): each hero turns this far from facing us, nearer a profile than v658's back
## view; their weapon hand stays on the far side, away from the King's face.
## Version 701 (12-critic review of 686, fix 4: "re-stage as a three-quarter front shot: the
## hero faces the camera in a held battle pose, face lit, the King looming behind with the chain
## pulled tight"): with the sculpted heroes' faces the title shows them, turned three-quarters to
## us (was 1.6-1.9, over the shoulder, so the new faces were never seen on the title).
const LOBBY_BACK_HERO := {"knight": 0.55, "barbarian": 0.55, "mage": 0.55, "rogue": 0.55, "warden": 0.55}

func _lobby_back() -> float:
	if OS.has_environment("LOBBY_BACK"):
		return float(OS.get_environment("LOBBY_BACK"))   # (lab: env)
	if hero != null and is_instance_valid(hero):
		return float(LOBBY_BACK_HERO.get(hero.hero_id, LOBBY_BACK))
	return LOBBY_BACK
## v557: each hero's guard against the title's King (as on the Heroes screen's stage).
const LOBBY_GUARD := {"knight": "Blocking", "barbarian": "2H_Melee_Idle", "mage": "2H_Melee_Idle", "rogue": "1H_Ranged_Aiming", "warden": "2H_Melee_Idle"}   # (the Mage's Spellcasting turned their back to us)
const LOBBY_TURN := -0.42   # v410: the title hero turned three-quarters to us, face toward the lamp
## Version 367: the lobby lamp's strength (was 5) and how much of the moon is left under it.
const LOBBY_LAMP := 2.2
const LOBBY_MOON := 0.3
const LOBBY_KEY := 3.2   # v398: the warm lamp from the front (v602, review of 598 fix 4: was 2.3; the King outshone the hero)
const LOBBY_RIM := 0.25   # v382: the edge glow on the title hero (1 = as in a run)
var _lobby_rim := 1.0


## Where the lobby camera stands (looking down at `pitch` radians) so the hero, facing it,
## fills the free space between the title's words and its buttons (Hud.title_hero_space).
func _lobby_camera_position(pitch: float) -> Vector3:
	var vp := get_viewport().get_visible_rect().size
	var space: Rect2 = hud.title_hero_space()
	var tan_half := tan(deg_to_rad(CAMERA_FOV) * 0.5)
	# (v451, review of 446 fix 5: and never taller than 0.46 of the screen's WIDTH: on a tall
	# phone the hero filled the tall gap and the King beside them fell off the screen's edge)
	# Version 623 (12-critic review of 609, fix 4: "the hero is only about 18% of the screen
	# height"; "push the camera in so the hero is about a third of the screen tall"): the King
	# stands behind them now, looming over them, not beside them, so the width cap is looser.
	var cap := float(OS.get_environment("LOBBY_CAP")) if OS.has_environment("LOBBY_CAP") else LOBBY_CAP
	var px := clampf(minf(space.size.y * LOBBY_FILL, vp.x * cap), vp.y * 0.16, vp.y * (0.38 if _tavern == null else TAVERN_HERO))
	var d := 1.9 * cos(pitch) * vp.y / (2.0 * tan_half * px)
	var b := Basis.from_euler(Vector3(-pitch, 0, 0))
	var centre := hero.global_position + Vector3(_lobby_shift(), 0.95, 0)
	if _tavern != null:
		centre.x = _tavern.global_position.x + BoneTavern.EYE_X   # (the room's middle, not the hero's)
	var below := (space.get_center().y - vp.y * 0.5) / vp.y * 2.0 * d * tan_half
	var pos := centre + b.z * d + b.y * below
	# Version 388 (visual review of v383, fix 10): a safe box. Everything the hero wears and
	# holds (a hat's tip, a staff held out toward the camera, a crown) is projected through
	# this camera; if it spills out of the free space the camera steps back, then centres it.
	# On a tall phone the Mage's staff reached down over the hero's name and into PLAY.
	var box := _lobby_points()
	if not box.is_empty():
		# (Version 398: a tenth of the space stays free, most of it under the logo; a tall
		# phone's hero stood with their horns in the logo and bare floor under their feet.)
		var room := Vector2(vp.x * 0.94, minf(space.size.y * 0.93, vp.x * (cap + 0.04)))   # (v451: the width cap, as for px above; v623: looser)
		for step in 2:
			var ext := _lobby_extent(box, pos, b, vp, tan_half)
			if ext.size.x <= 0.0:
				break
			var k := clampf(maxf(ext.size.y / room.y, ext.size.x / room.x), 0.88, 1.65)   # (v398: was 1.4; the Barbarian's shield still spilled on a tall phone)
			# (Version 399: a small hero, the Rogue on a wide phone, also steps a little closer.)
			if step == 0 and absf(k - 1.0) > 0.001:
				pos = centre + b.z * (d * k) + b.y * (below * k)
				d *= k
				continue
			# (v451: on a tall phone the hero, capped by the width, is smaller than the gap; they
			# stand in its lower part so the King upstage has the top part, under the logo, and
			# need not step forward onto the hero's head)
			var spare := maxf(space.size.y * 0.93 - ext.size.y, 0.0)
			# (v537, review of 519 fix 9: on the floor of the gap, spare * 0.5, not 0.4: a tall
			# phone had dead floor between their feet and the NEXT line)
			var shift := (ext.get_center().y - (space.get_center().y + space.size.y * 0.035 + spare * 0.5)) / vp.y * 2.0 * d * tan_half
			pos -= b.y * shift
			# (v537: and their feet near the floor of the gap. The box above holds flat things
			# on the floor round them too (an aura's ring), so on a tall phone the hero still
			# stood high, with dead floor down to the NEXT line under them.)
			var feet := _lobby_extent(PackedVector3Array([Vector3.ZERO]), pos, b, vp, tan_half)
			var want_feet := space.end.y - space.size.y * 0.07
			if feet.position != Vector2.ZERO and feet.position.y < want_feet:
				pos -= b.y * ((feet.position.y - want_feet) / vp.y * 2.0 * d * tan_half)
			# (Dec 9, 40-critic review of build 759: "Hollis is cut off at the left edge of the
			# title". The box above only ever moved the camera up and down, so a hero whose body
			# reached past the screen's side, Hollis with his ball and chain held out, stood half
			# off it. Now the camera also slides sideways until the whole hero is a step inside.)
			var side := _lobby_extent(box, pos, b, vp, tan_half)
			var edge := vp.x * 0.04
			var dx := 0.0
			if side.size.x > 0.0 and side.position.x < edge:
				dx = side.position.x - edge
			elif side.size.x > 0.0 and side.end.x > vp.x - edge:
				dx = side.end.x - (vp.x - edge)
			if dx != 0.0:
				pos += b.x * (dx / vp.y * 2.0 * d * tan_half)
			break
	# The Bone Tavern (Dec 21 2026): the room is half the picture, so the hero is never taller
	# than TAVERN_HERO of the screen; on a wide screen the camera steps back (about the hero's
	# middle, which stays where it was on the screen) until the trophy wall is under the logo.
	if _tavern != null:
		var tall := _lobby_extent(PackedVector3Array([Vector3.ZERO, Vector3.UP * HERO_HEAD]), pos, b, vp, tan_half)
		var want := vp.y * lerpf(TAVERN_HERO, TAVERN_HERO_WIDE, clampf((vp.x / vp.y - 0.45) / 0.35, 0.0, 1.0))
		if tall.size.y > want:
			pos = centre + (pos - centre) * (tall.size.y / want)
		# (and on a wide screen, where the logo is big, further back until the plaques' top
		# row is under it: the 5:6 screen had the top row behind the words)
		var logo := hud.title_logo()
		if logo != null and logo.is_visible_in_tree():
			var top := logo.get_global_rect().end.y + vp.y * 0.01
			var wall := PackedVector3Array([_tavern.global_position + Vector3(0, BoneTavern.WALL_TOP, BoneTavern.BACK + BoneTavern.CHIMNEY_DEEP) - hero.global_position])
			var mid := PackedVector3Array([centre - hero.global_position])
			var back := 1.0
			for i in 3:
				var w := _lobby_extent(wall, pos, b, vp, tan_half)
				var c := _lobby_extent(mid, pos, b, vp, tan_half)
				if w.position == Vector2.ZERO or c.position == Vector2.ZERO or w.position.y >= top or c.position.y <= top + 1.0:
					break
				var k := clampf((c.position.y - w.position.y) / (c.position.y - top), 1.0, TAVERN_BACK / back)
				if k <= 1.001:
					break
				back *= k
				pos = centre + (pos - centre) * k
			# (no further back than TAVERN_BACK, or the hero is a speck: the rest is a step up,
			# which lowers the room on the screen, as far as the floor of the hero's space)
			var w2 := _lobby_extent(wall, pos, b, vp, tan_half)
			if w2.position != Vector2.ZERO and w2.position.y < top:
				var depth := -(b.transposed() * (hero.global_position + wall[0] - pos)).z
				var up := (top - w2.position.y) / vp.y * 2.0 * depth * tan_half
				var feet := _lobby_extent(PackedVector3Array([Vector3.ZERO]), pos + b.y * up, b, vp, tan_half)
				var floor_y := space.end.y - space.size.y * 0.03
				if feet.position != Vector2.ZERO and feet.position.y > floor_y:
					var hd := -(b.transposed() * (hero.global_position - pos)).z
					up = maxf(0.0, up - (feet.position.y - floor_y) / vp.y * 2.0 * hd * tan_half)
				pos += b.y * up
		# (19zs, five critics on build 934: "the barkeep and the hero on the left are cut by the
		# screen's edge" with Sir Bram, whose camera stood nearer than Wren's) and back until the
		# barkeep is whole at the left edge
		var side := _lobby_extent(PackedVector3Array([_tavern.global_position + BoneTavern.LEFT_EDGE - hero.global_position]), pos, b, vp, tan_half)
		var far := _lobby_extent(PackedVector3Array([_tavern.global_position + BoneTavern.RIGHT_EDGE - hero.global_position]), pos, b, vp, tan_half)
		var half := vp.x * 0.5
		var k := 1.0
		if side.position != Vector2.ZERO:
			k = maxf(k, (half - side.position.x) / half)
		if far.position != Vector2.ZERO:
			k = maxf(k, (far.position.x - half) / (half * 0.985))
		pos = centre + (pos - centre) * minf(k, 1.5)
	return pos


const WIDEST := 0.5625


# ---------------------------------------------------------------- the Bone Tavern

## Dec 21 2026 (Jesse: a "hero sanctuary or home world, a place to chill and look at trophies",
## that "takes over the menu too"): the title shows the Bone Tavern round the hero (bone_tavern.gd)
## in place of the crypt room and the Skeleton King. The title's room is still built under it
## (hidden) and let go when a run starts, as before; the tavern goes with it.
var _tavern: BoneTavern
var _tavern_room: Room
var _tavern_cam := Vector3.INF   # (the camera's place while the hero walks)
var _tavern_walking := false:
	set(on):
		_tavern_walking = on
		if hero != null and is_instance_valid(hero):
			hero.held = on
const TAVERN_HELP := 3   # (visits with the arrow over PLAY and its note)
const TAVERN_ARRIVE := 3.0
const TAVERN_RISE := 0.45   # (s up the trapdoor's steps)
const TAVERN_HOP := 0.5   # (s for the hop back over the main sign)   # (metres the hero walks up from the trapdoor, at 3.2 m a second)
const TAVERN_WALK := 0.45   # (seconds the hero walks toward a door before its screen opens)
const TAVERN_STEP := 1.5   # (and at most this far)
const TAVERN_VEIL := 0.14   # (how much of the title's dark veil is left over the room's middle)
const TAVERN_HERO_WIDE := 0.2   # (on a 4:5 screen: its logo and buttons leave less room between them)
const TAVERN_HERO := 0.24   # (the hero at most this share of the screen's height: on a wide screen the camera came so close that the trophy wall stood behind the logo)
const TAVERN_BACK := 1.2   # (the most a wide screen's camera steps back to show the trophy wall; past it, a step up)

func _tavern_wanted() -> bool:
	if _tavern != null and not is_instance_valid(_tavern):
		_tavern = null   # (let go with the world's other nodes)
		_walk = null
	if hero == null or not is_instance_valid(hero) or "notavern" in OS.get_cmdline_user_args():
		return false
	if Warmup.busy:
		return false   # (the launch's warm-up builds and lets go of everything; the tavern comes after it)
	if state == State.TITLE:
		return true
	# (after PLAY it stays up under the loading curtain until the title's room is let go)
	return _tavern != null and Room.current != null and Room.current == _tavern_room


## Lets go of the tavern (a run began, or it is to be built the other way).
func _tavern_close() -> void:
	_tavern_unsweep()
	if _walk != null and is_instance_valid(hero) and state == State.TITLE:
		hero.global_position = _tavern.to_global(BoneTavern.HERO_AT)   # (out from behind the mirror)
	_walk = null
	_camera.fov = CAMERA_FOV
	_tavern.queue_free()
	_tavern = null
	if is_instance_valid(_tavern_room):
		_tavern_room.visible = true
	_tavern_room = null
	_moon.visible = true
	hud.title_veil(1.0, 0.0)
	hud.set_tavern(false)
	hud.title_wall = Rect2()
	_tavern_cam = Vector3.INF
	_tavern_walking = false
	_tavern_view = ""
	_view_k = 0.0
	if hero != null and is_instance_valid(hero):
		hero.visible = true
		hero.tavern_walk = false
		hero.in_mirror = false


## Dec 22 2026: the hero's own eyes in the tavern (tavern_walk.gd), or null for the still picture.
var _walk: TavernWalk

## Still the same walker after a wait? (A walker let go of counts as equal to null: with the
## tavern shut in the meantime "_walk == w" was true, and the call into it closed the game.)
func _walk_same(w: Variant) -> bool:
	return is_instance_valid(w) and is_instance_valid(_walk) and _walk == w

var _tavern_seen := false   # (the first time in comes from the street, the others from the crypt)


## What was still flying when the last run ended (bones, blades, a broken chain) hung in the air
## in front of the eyes on the way up the stairs. It is kept out of sight till it is over.
var _swept: Array[Node3D] = []

func _tavern_sweep() -> void:
	for c in world.get_children():
		var n := c as Node3D
		if n == null or not n.visible or n == hero or n == _tavern or n is Light3D or n is Camera3D or n is Room or n is CharacterVisual:
			continue
		n.visible = false
		_swept.append(n)
	get_tree().create_timer(3.0).timeout.connect(_tavern_unsweep)


func _tavern_unsweep() -> void:
	for n: Variant in _swept:
		if is_instance_valid(n):
			n.visible = true
	_swept.clear()


## What the gold button (or a tap) does at spot `id` of the tavern.
func _walk_use(id: String) -> void:
	if _tavern == null or _walk == null or state != State.TITLE:
		return
	hud.pad.used_one()
	if id.begins_with("plaque_"):
		_tavern_plaque(id.trim_prefix("plaque_"))
		return
	if id.begins_with("feat_"):
		_tavern_feat(id.trim_prefix("feat_"))
		return
	if id.begins_with("guest_"):
		var who := id.trim_prefix("guest_")
		_tavern_guest(who)   # (the new hero says hello as a note: _tavern_hero_poke)
		return
	match id:
		"continue", "play", "quick", "start", "pass":
			Sfx.play("click")
			hud.press_title(id)
		"hard":
			_switch_heroic()
		"armory", "heroes", "modes":
			hud.title_door(id)
		"mirror":
			Sfx.play("click")
			hud.title_door("heroes")
		"tally":
			Sfx.play("click")
			_open_records()
		"skull":
			_tavern.poke("skull")
			hud.title_note(_skull_line(), 6.0)
		"cat":
			_tavern.poke("cat")
			_cat_taps += 1
			if _cat_taps > 1:
				hud.title_note("The cat bites. The barkeep warned you.", 3.0)
		"book":
			_open_form_book()
		"relic":
			_open_relics()
		"feast":
			_open_light()
		"feats":
			hud.title_note("One prize for every Feat you win. Tap one.", 3.5)
		"keeper":
			_tavern.poke("keeper")
			var goal := next_goal()
			if goal != "":
				hud.title_note(goal, 5.0)
		"door":
			if _tavern.front != null:
				_tavern.front.open_door()
				await get_tree().create_timer(0.7).timeout
				if _tavern != null and _walk != null:
					_tavern.say("keeper", _tavern.to_global(Vector3(-2.2, 1.4, -3.75)), "Shut that door!")
					hud.title_note("Barkeep: Shut that door! You'll let the cold in.", 3.0)
		_:
			_tavern.poke(id)


func _tavern_update() -> void:
	if not _tavern_wanted():
		if _tavern != null:
			_tavern_close()
		return
	if _tavern == null:
		var cfg := _load_save()
		BoneTavern.fill_old(cfg)
		var fresh := BoneTavern.take_new(cfg)
		var new_mug := Weekly.take_new_mug(cfg)
		write_save(cfg)
		_tavern = BoneTavern.new()
		world.add_child(_tavern)
		_tavern.global_position = Vector3(hero.global_position.x, 0.0, hero.global_position.z) - BoneTavern.HERO_AT
		_tavern.build(cfg, fresh)
		var visits := int(cfg.get_value(BoneTavern.SECTION, "visits", 0)) + 1
		cfg.set_value(BoneTavern.SECTION, "visits", visits)
		write_save(cfg)
		_tavern.show_arrow = visits <= TAVERN_HELP
		print("[tavern] built, %d trophies, new %s, visit %d" % [BoneTavern.count(cfg), str(fresh), visits])
		hud.set_tavern(true, BoneTavern.walk_in)
		if BoneTavern.walk_in:
			_walk = TavernWalk.new()
			_tavern.add_child(_walk)
			_walk.setup(_tavern, hud.pad)
			_walk.hero = hero
			_walk.arrive(_tavern_seen)
			_tavern_sweep()
			hud.pad.hints(visits <= TAVERN_HELP)
			if not hud.pad.tip_read.is_connected(_tap_tip_read):
				hud.pad.tip_read.connect(_tap_tip_read)
			hud.pad.tap_tip = not bool(cfg.get_value(BoneTavern.SECTION, "tap_tip", false))
			_walk_arrive(fresh, _tavern_seen)
		else:
			if not fresh.is_empty():
				_tavern_new_trophy(fresh)
			elif visits <= TAVERN_HELP:
				_tavern_help()
			_tavern_arrive()
		if new_mug > 0 and fresh.is_empty():
			_tavern_new_mug(new_mug)
		_tavern_seen = true
	if Room.current != _tavern_room:
		_tavern_room = Room.current
		if _tavern_room != null:
			_tavern_room.visible = false
		BoneTavern.dress_env(_env)
	_moon.visible = false
	hud.title_veil(TAVERN_VEIL, 1.0)
	if _tavern.guests_for != hero.hero_id:
		_tavern_seat_guests()
	var cam := get_viewport().get_camera_3d()
	if _walk != null:
		_walk.hero = hero
		if state == State.TITLE:
			_tavern.stand_props(hud.title_props())
			_tavern.set_hard.callv(hud.title_hard())
			_tavern.set_loud(hud.loud)
			_tavern.set_door_tags({"heroes": hud.title_door_tag("heroes"), "armory": hud.title_door_tag("armory"), "modes": hud.title_door_tag("modes")})
			hud.walk_play_words()
		_walk.update(get_process_delta_time())
		return
	hud.title_wall = _tavern.wall_rect(cam) if cam != null and state == State.TITLE else Rect2()
	# the title's buttons as signs in the room, over their places (the camera holds still
	# while the hero walks, so they do too)
	if _tavern_view != "" and _tavern_view != "stairs" and (state != State.TITLE or hud.covers_world()):
		_tavern_look("", true)   # (a screen opened, or a run began, from a corner: back to the middle)
	if _look_poke != "" and _view_k > 0.9 and _view_glide < 0.1:
		_close_poke(_look_poke)   # (there: the thing that was tapped answers)
	if cam != null:
		_tavern.turn_bubbles(cam)
	if cam != null and state == State.TITLE and _view_k <= 0.0 and _tavern_view == "":
		_tavern.place_props(cam, hud.title_props(), hud.title_hatch())
		_tavern.set_hard.callv(hud.title_hard())
		_tavern.set_loud(hud.loud)
		_tavern.place_book(cam, hud.title_name_rect())
		_tavern.place_relic(cam, hud.title_name_rect())
		if not _tavern_walking:
			_tavern.frame_guests(cam)
		_tavern.set_door_tags({"heroes": hud.title_door_tag("heroes"), "armory": hud.title_door_tag("armory"), "modes": hud.title_door_tag("modes")})


## In through the door or up from the crypt, once the loading curtain and any news screen are
## gone; then the logo leaves, and a head hung since the last visit is looked up at.
func _walk_arrive(fresh: Array, from_crypt: bool) -> void:
	var w := _walk
	var t := _tavern
	for k in fresh:
		t.bare_shield(str(k))
	var wait := 0.0
	while _walk_same(w) and wait < 60.0 and (is_instance_valid(LoadScreen.current) or hud.covers_world() or not hud.title_visible()):
		await get_tree().create_timer(0.1).timeout
		wait += 0.1
	if not _walk_same(w) or state != State.TITLE:
		return
	hud.walk_clear_top(0.6 if from_crypt else 2.4)
	await w.come_in(from_crypt)
	if not _walk_same(w) or state != State.TITLE or hud.covers_world():
		return
	if fresh.is_empty():
		_walk_stands_note()
		return
	hud.walk_clear_top(0.0)   # (the note takes the logo's place)
	var k := str(fresh[0])
	if fresh.size() > 1:
		hud.title_note("%d new trophies on the wall!" % fresh.size(), 3.0)
	await w.go("plaque_" + k)
	for f in fresh:   # (each head flies onto its bare shield, the one looked at first)
		if not is_instance_valid(t):
			return
		t.hang_head(str(f))
		await get_tree().create_timer(BoneTavern.HANG_TIME).timeout
		if str(f) == k and _walk_same(w) and state == State.TITLE and not hud.covers_world():
			Sfx.play("slam", 0.9)
			Sfx.play("upgrade", 0.8)
			_room_note("NEW TROPHY! " + _plaque_note(k), 5.0)


## The Book of Forms and the relics stand at the sides of the way in, outside a tall screen's
## view: told once each, and again when something new waits there.
func _walk_stands_note() -> void:
	var cfg := _load_save()
	var here := (1 if _tavern.has_book() else 0) + (2 if _tavern.has_relic() else 0)
	var told := int(cfg.get_value(BoneTavern.SECTION, "stands_told", 0))
	if here & ~told:
		cfg.set_value(BoneTavern.SECTION, "stands_told", here | told)
		write_save(cfg)
		hud.title_note(["", "The Book of Forms stands on your left.", "Your relics are on your right.",
				"The Book of Forms stands on your left, your relics on your right."][here], 5.0)
	elif _tavern.has_book() and FinalForms.has_news(cfg):
		hud.title_note("The Book of Forms has a new page. It stands on your left.", 4.0)
	elif _tavern.has_relic() and Relics.has_news(cfg):
		hud.title_note("A new relic waits on the stand on your right.", 4.0)


## A new player's first visits: where PLAY went (an arrow bobs over its sign too).
func _tavern_help() -> void:
	await get_tree().create_timer(1.4).timeout
	if _tavern == null or state != State.TITLE or not hud.title_visible() or hud.covers_world():
		return
	if HomeSteps.news(_load_save()) != "" and not Store.owned():
		return   # (the line says what is new at home)
	hud.title_note("Tap %s by the trapdoor to go down into the crypt!" % ("CONTINUE" if _tavern.is_main("continue") else "PLAY"), 4.5)


## Back from the crypt (or in from the first launch): the hero climbs up out of the trapdoor
## and walks to their spot, the camera holding still.
func _tavern_arrive() -> void:
	if "autoplay" in OS.get_cmdline_user_args():
		return
	# (once the loading curtain is gone and the camera has settled on the room: started at
	# once, it ran under the curtain while the signs stood where the camera was swinging from)
	# (Dec 22 2026: until then they stood on the rug, then were gone from it and climbed out of
	# the trapdoor: the rug is empty till they come)
	hero.visible = false
	var wait := 0.0
	while wait < 4.0 and state == State.TITLE and (_lobby < 0.97 or is_instance_valid(LoadScreen.current)):
		await get_tree().create_timer(0.1).timeout
		wait += 0.1
	if state == State.TITLE:
		await get_tree().create_timer(0.25).timeout
	if hero != null and is_instance_valid(hero):
		hero.visible = true
	if _tavern == null or hero == null or not is_instance_valid(hero) or state != State.TITLE or _tavern_walking \
			or not hud.title_visible() or hud.covers_world():
		return
	# (five critics on 19w: "he appears as a back-turned blob on the rug, then flips round in one
	# frame; the trapdoor is hidden": he climbs the steps up out of the open trapdoor facing us,
	# walks round the end of the sign, turning as he goes, and turns to face us at his spot)
	var home := _tavern.global_position + BoneTavern.HERO_AT
	var path := _tavern.climb_path()
	if path.size() < 2:
		return
	var hop := _tavern.hop_height()
	_tavern_walking = true
	hud.title_words(false)   # (19zt: he rose through the NEXT line and his name)
	hero.global_position = path[0]
	hero.rotation.y = PI * 1.2   # (up the steps to the right, half facing us)
	hero.tavern_walk = true
	var face := PI + LOBBY_TURN
	# up the steps, facing us
	var tw := create_tween()
	tw.tween_property(hero, "global_position", path[1], TAVERN_RISE).set_ease(Tween.EASE_OUT)
	await tw.finished
	# and a hop back over the sign to their spot, turning to their pose on the way
	var from := path[1] if is_instance_valid(hero) else home
	var t := 0.0
	while t < TAVERN_HOP and is_instance_valid(hero) and _tavern != null and state == State.TITLE:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t = minf(t + dt, TAVERN_HOP)
		var k := t / TAVERN_HOP
		var p := from.lerp(home, k)
		p.y = home.y + hop * 4.0 * k * (1.0 - k)
		hero.global_position = p
		hero.rotation.y = lerp_angle(PI * 1.2, face, k)
	if is_instance_valid(hero):
		hero.tavern_walk = false
		if state == State.TITLE:
			hero.global_position = home
	hud.title_words(true)
	_tavern_walking = false


## A head hung since the last visit. Dec 22 2026 (Jesse: "Do everything numbered on both
## lists"; until then a line at the top of the screen, and the head was simply there): once the
## hero is home the camera goes up to its bare shield, the head slams onto it, and its plate
## says whose it is and how fast it fell. Then back to the middle, unless a finger touched
## something up there.
const TROPHY_LOOK := 4.2   # s on each new head
const TROPHY_MOST := 3     # heads shown one by one; more are only named

func _tavern_new_trophy(fresh: Array) -> void:
	var t := _tavern
	var show: Array = fresh.slice(0, TROPHY_MOST)
	if "autoplay" in OS.get_cmdline_user_args():
		show = []
	for k in show:
		t.bare_shield(str(k))
	await get_tree().create_timer(1.6).timeout
	var wait := 0.0
	while _tavern_still(t) and wait < 60.0 and (is_instance_valid(LoadScreen.current) or _tavern_walking or not hero.visible or hud.covers_world() \
			or not hud.title_visible()):
		await get_tree().create_timer(0.1).timeout
		wait += 0.1
	if not is_instance_valid(t):
		return
	if not _tavern_still(t) or _tavern_view != "" or hud.covers_world():
		for k in show:
			t.hang_head(str(k))
		return
	_look_touched = false
	for k in show:
		var side := "plaque_" + str(k)
		_tavern_look(side, true)
		_look_poke = ""   # (the head's landing says it)
		var up := 0.0
		while _tavern_still(t) and _tavern_view == side and (_view_k < 0.97 or _view_glide > 0.05) and up < 3.0:
			await get_tree().process_frame
			up += get_process_delta_time()
		if not is_instance_valid(t):
			return
		t.hang_head(str(k))
		if not _tavern_still(t) or _tavern_view != side:
			break
		await get_tree().create_timer(BoneTavern.HANG_TIME).timeout
		if not _tavern_still(t) or _tavern_view != side:
			break
		Sfx.play("slam", 0.9)
		Sfx.play("upgrade", 0.8)
		hud.corner_note(_plaque_note(str(k)))
		hud.corner_title("NEW TROPHY!")
		await get_tree().create_timer(TROPHY_LOOK).timeout
		if not _tavern_still(t) or _tavern_view != side or _look_touched:
			break
	if not is_instance_valid(t):
		return
	for k in show:
		t.hang_head(str(k))   # (one the eyes never got to)
	if _tavern_still(t) and _tavern_view.begins_with("plaque_") and not _look_touched:
		_tavern_look("", true)
	if not show.is_empty() or not _tavern_still(t) or hud.covers_world():
		return
	var names := []
	for k: String in fresh:
		names.append(DoorHall.boss_title(str(k)))
	var who := " and ".join(names) if names.size() <= 2 else "%d new heads" % names.size()
	hud.title_note("New trophy on the wall: %s!" % who, 4.0)
	Sfx.play("coin")


## A Weekly Crypt mug won: the line says where it stands.
func _tavern_new_mug(tier: int) -> void:
	var t := _tavern
	await get_tree().create_timer(1.6).timeout
	if not is_instance_valid(t) or t != _tavern or hud.covers_world() or state != State.TITLE:
		return
	hud.title_note("%s for the week! It stands over the fire." % str(Weekly.MUGS[tier]).capitalize(), 4.0)
	Sfx.play("clink", 0.8)


## A button or its door: the hero walks toward the door, then its screen opens (Jesse's pick,
## "doors and buttons both"). Straight away for the robot, or without the tavern.
func _tavern_go(id: String, f: Callable) -> void:
	if hero != null and is_instance_valid(hero) and _tavern != null:
		hero.visible = true   # (a tap before they had climbed up)
	if _walk != null and state == State.TITLE and hud.title_visible() and not "autoplay" in OS.get_cmdline_user_args():
		if _walk.busy and _walk.arrived:
			return   # (on the way there already)
		var w := _walk
		await w.go(id if id != "play" else ("continue" if _tavern.is_main("continue") else "play"), true)
		if not _walk_same(w) or state != State.TITLE:
			return
		if id == "play":
			await w.descend()
			if not _walk_same(w) or state != State.TITLE:
				return
		f.call()
		await get_tree().create_timer(0.35).timeout
		if _walk_same(w) and state == State.TITLE:
			w.step_back(id)
		return
	if _tavern == null or state != State.TITLE or _tavern_walking or not hud.title_visible() \
			or "autoplay" in OS.get_cmdline_user_args():
		f.call()
		return
	if id == "play" and _tavern.climb_path().size() > 1:
		_tavern_down(f)
		return
	_tavern_walking = true
	var home := hero.global_position
	var spot := _tavern.door_spot(id)
	var d := spot - home
	d.y = 0.0
	var to := home + d.limit_length(TAVERN_STEP)
	if d.length_squared() > 0.01:
		hero.rotation.y = atan2(-d.x, -d.z)
	hero.tavern_walk = true
	var tw := create_tween()
	tw.tween_property(hero, "global_position", to, TAVERN_WALK)
	await tw.finished
	if not is_instance_valid(hero):
		_tavern_walking = false
		return
	hero.tavern_walk = false
	if state == State.TITLE:
		f.call()
	# (back at their spot behind the screen it opened; a run places them itself)
	await get_tree().create_timer(0.3).timeout
	if is_instance_valid(hero) and state == State.TITLE:
		hero.global_position = home
	_tavern_walking = false


## PLAY: the hero hops over the sign and down the crypt's steps, and the eyes go after them.
## (Ten critics on the walk, Dec 22: "Play diving down the trapdoor was great too".)
const TAVERN_DOWN := 0.6

func _tavern_down(f: Callable) -> void:
	var path := _tavern.climb_path()
	var hop := _tavern.hop_height()
	var home := hero.global_position
	_tavern_look("stairs", true)
	_tavern_walking = true
	hud.title_dive(true)
	hero.tavern_walk = true
	var d := path[1] - home
	if Vector2(d.x, d.z).length() > 0.05:
		hero.rotation.y = atan2(-d.x, -d.z)
	var t := 0.0
	while t < TAVERN_DOWN and is_instance_valid(hero) and _tavern != null and state == State.TITLE:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := clampf(t / TAVERN_DOWN, 0.0, 1.0)
		if not is_instance_valid(hero):
			break
		if k < 0.5:
			var u := k / 0.5
			var p := home.lerp(path[1], u)
			p.y = home.y + hop * 4.0 * u * (1.0 - u)
			hero.global_position = p
		else:
			hero.global_position = path[1].lerp(path[0] + Vector3(0, -0.8, 0), (k - 0.5) / 0.5)   # (right out of sight)
	_tavern_walking = false
	if is_instance_valid(hero):
		hero.tavern_walk = false
		hero.global_position = home   # (a run places them itself)
	if state == State.TITLE:
		f.call()
	await get_tree().create_timer(0.3).timeout
	if state == State.TITLE and _tavern_view == "stairs":   # (it asked something first)
		_tavern_look("", true)
	hud.title_dive(false)


## A tap on the room round the title's buttons: a door does what its button does; a plaque
## says whose head it is or what it waits for.
func _tavern_tapped(pos: Vector2) -> void:
	_look_touched = true
	if _tavern == null or state != State.TITLE or _tavern_walking or _walk != null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _tavern_view != "":
		if _view_k < 0.95:
			return   # (still turning)
		var fid := _tavern.feat_at(cam, pos) if _tavern_view == "feats" else ""
		if fid != "":
			_tavern_feat(fid)
			return
		var th := _tavern.thing_at(cam, pos)
		if not BoneTavern.is_close(_tavern_view):
			if th != "":
				_tavern.poke(th)
			return
		# close to something: it answers again, another takes the eyes to it, and a tap past
		# them all is BACK
		var head := _tavern.plaque_at(cam, pos)
		if head != "" and (th == "" or _tavern_view.begins_with("plaque_")):
			th = "plaque_" + head
		if th == "" or th == _tavern_view:
			if th == "":
				_tavern_look("")
			else:
				_close_poke(th)
			return
		_tavern_look(th)
		return
	hud.end_title_note()
	if _tavern.book_at(cam, pos):
		_open_form_book()
		return
	if _tavern.relic_at(cam, pos):
		_open_relics()
		return
	if _tavern.keeper_at(cam, pos):
		_tavern_look("keeper")
		return
	var door := _tavern.door_at(cam, pos)
	if door != "":
		hud.title_door(door)
		return
	var k := _tavern.plaque_at(cam, pos)
	if k != "":
		_tavern_look("plaque_" + k)
		return
	# (five critics on 19w: "tapping the hero should get a quip"; "a thing in the room that
	# reacts when tapped"): the hero, then the cat, the barkeep and the fire
	var hc := hero.global_position + Vector3(0, 0.95, 0)
	if not cam.is_position_behind(hc):
		var sp := cam.unproject_position(hc)
		var r := cam.unproject_position(hc + cam.global_transform.basis.x * 0.6).distance_to(sp)
		if sp.distance_to(pos) < maxf(r, 30.0):
			_tavern_hero_poke()
			return
	var guest := _tavern.guest_at(cam, pos)
	if guest != "":
		_tavern_guest(guest)
		return
	var thing := _tavern.thing_at(cam, pos)
	if thing in ["", "fire"] and _tavern.feast != null and _tavern.feast.at(cam, pos):
		_open_light()   # (build 975: the laid table is the event; it stands before the fire)
	elif thing != "":
		_tavern_look(thing)


## A sideways swipe on the room, the way pages turn: from the middle to the TALLY (the finger
## goes right) or the FEATS (left), from a corner back, and up close to the next trophy.
func _tavern_swiped(dir: int) -> void:
	_look_touched = true
	if _tavern == null or state != State.TITLE or _tavern_walking or _walk != null:
		return
	if _tavern_view == "":
		if hud.corners_open():
			hud.end_title_note()
			_tavern_look("bar" if dir > 0 else "feats")
	elif _view_k < 0.95:
		return
	elif _tavern_view.begins_with("plaque_"):
		var wall := BoneTavern.on_wall(_load_save())
		var i := wall.find(_tavern_view.trim_prefix("plaque_")) - dir
		_tavern_look("plaque_" + str(wall[i]) if i >= 0 and i < wall.size() else "")
	elif BoneTavern.is_close(_tavern_view) or (_tavern_view == "bar") == (dir < 0):
		_tavern_look("")


## What the camera went up to answers the tap: a trophy says whose head it is, the cat, the
## barkeep and the fire each do their own thing (BoneTavern.poke).
var _look_poke := ""   # (waits for the camera to be nearly there)

func _close_poke(id: String) -> void:
	_look_poke = ""
	if _tavern == null:
		return
	if id.begins_with("plaque_"):
		_tavern_plaque(id.trim_prefix("plaque_"))
		return
	_tavern.poke(id)
	if id == "keeper":
		hud.corner_note(next_goal())
	elif id == "skull":
		hud.corner_note(_skull_line())
	elif id == "cat":
		_cat_taps += 1
		hud.corner_note("" if _cat_taps < 2 else "The cat bites. The barkeep warned you.")

var _cat_taps := 0
var _skull_at := -1


## The skull over the hearth whispers how to beat the next boss without a trophy; tapped
## again, the boss after that. With every plaque full, any of them.
func _skull_line() -> String:
	var cfg := _load_save()
	var left := []
	for k: String in BoneTavern.TROPHIES.slice(0, 10):
		if BoneTavern.flags(cfg, k) & BoneTavern.FLAG_BEATEN == 0:
			left.append(k)
	if left.is_empty():
		left = BoneTavern.TROPHIES.slice(0, 10)
	_skull_at = (_skull_at + 1) % left.size()
	var k: String = left[_skull_at]
	return "%s, floor %d. %s" % [DoorHall.boss_title(k), BoneTavern.TROPHIES.find(k) + 1, BoneTavern.WHISPERS[k]]


## A line about what was tapped: under the logo's place up close, else over the hero's name.
func _room_note(line: String, secs: float) -> void:
	if _walk == null and _tavern_view != "":
		hud.corner_note(line)
	else:
		hud.title_note(line.replace(".\n", ". ").replace("\n", " · "), secs)


var _look_touched := false   # (a finger on the room since the new trophy moment began)


func _tavern_still(t) -> bool:   # (no type: a run begun right after a new trophy has freed the room by then)
	return is_instance_valid(t) and _tavern == t and _walk == null and state == State.TITLE and is_instance_valid(hero)


## The floor of the boss whose trophy `k` is, if it can be fought again from the tavern: one
## of the ten places' bosses, beaten, on a floor this player may still play. 0 if not.
func _rematch_floor(k: String, cfg: ConfigFile = null) -> int:
	var i := BoneTavern.TROPHIES.find(k)
	if i < 0 or i >= 10 or first_run_pending():
		return 0
	if cfg == null:
		cfg = _load_save()
	if BoneTavern.flags(cfg, k) & BoneTavern.FLAG_BEATEN == 0 or (i + 1 > Store.FREE_FLOORS and not Store.owned(cfg)):
		return 0
	return i + 1


## REMATCH under a trophy: down the stairs to that boss, and nothing else.
func _tavern_rematch() -> void:
	if state != State.TITLE or not _tavern_view.begins_with("plaque_") or _view_k < 0.5:
		return
	var f := _rematch_floor(_tavern_view.trim_prefix("plaque_"))
	if f <= 0:
		return
	_look_touched = true
	Sfx.play("click")
	_duel_requested = f
	_tavern_go("play", _start_run)


## The same, walking round the room: the gold button under a trophy's name (TavernWalk.use).
func _walk_rematch(f: int) -> void:
	if state != State.TITLE or _walk == null or f <= 0:
		return
	hud.pad.used_one()
	hud.end_title_note()
	Sfx.play("click")
	_duel_requested = f
	_tavern_go("play", _start_run)


## A trophy looked at: whose head it is and how it was won, or what the empty plaque waits for.
func _tavern_plaque(k: String) -> void:
	_tavern.poke_plaque(k)
	var cfg := _load_save()
	var f := BoneTavern.flags(cfg, k)
	var title := DoorHall.boss_title(k)
	var i := BoneTavern.TROPHIES.find(k)
	if f & BoneTavern.FLAG_BEATEN:
		_room_note(_plaque_note(k, cfg), 3.0)
	else:
		_room_note("Empty plaque: beat %s%s. %s" % [title, " on floor %d" % (i + 1) if i < 10 else {"Q": " during the Blood Moon", "Y": " during Frostfall", "D": " during Lantern Night"}.get(k, ""), BoneTavern.WHISPERS[k]], 4.0)
	Sfx.play("click")


## (five critics: "tapping a trophy should tell me more"): where, how fast and by whom, and the
## gold rim won or still to win.
func _plaque_note(k: String, cfg: ConfigFile = null) -> String:
	if cfg == null:
		cfg = _load_save()
	var f := BoneTavern.flags(cfg, k)
	var i := BoneTavern.TROPHIES.find(k)
	var out := DoorHall.boss_title(k) + (" · floor %d" % (i + 1) if i >= 0 and i < 10 else " · event")
	if f & BoneTavern.FLAG_HEROIC:
		out += " · Hard Mode"
	var by := str(cfg.get_value(BoneTavern.SECTION, "by_" + k, ""))
	var timed := false
	for rematch: bool in [false, true]:
		var best := BoneTavern.best_time(cfg, k, rematch)
		if best > 0.0:
			var who := Heroes.get_hero(BoneTavern.best_time_hero(cfg, k, rematch))
			out += "\nFastest %s %s%s" % ["rematch" if rematch else "in a run", BoneTavern.clock(best), " with " + Heroes.hero_name(who) if not who.is_empty() else ""]
			timed = true
	if timed:
		pass
	elif by != "" and not Heroes.get_hero(by).is_empty():
		out += "\nSlain by " + Heroes.hero_name(Heroes.get_hero(by))
	elif _rematch_floor(k, cfg) > 0:
		out += "\nNo time yet: win a rematch to set one."
	out += "\nGold rim: won without a hit." if f & BoneTavern.FLAG_CLEAN else "\nWin without a hit for a gold rim."
	return out


## A Feat's prize looked at: what it was for, and the look it gives or how far off it is.
func _tavern_feat(id: String) -> void:
	_tavern.poke_feat(id)
	var f := Feats.get_feat(id)
	var cfg := _load_save()
	var line := "%s: %s.  %s" % [str(f.name), str(f.text), "WON! Its look: " + HeroStyle.item_name(Heroes.selected(cfg), str(f.look[0]), str(f.look[1])) if Feats.done(cfg, id) else Feats.progress(cfg, f)]
	if _walk != null:
		hud.title_note(line, 4.0)
	else:
		hud.corner_note(line)
	Sfx.play("click")


## Bone Tavern step 3: the camera turns to one of the room's back corners ("bar": the
## chalkboard of records; "feats": the Feats cabinet), or back to the middle with "".
var _tavern_view := ""
var _view_side := "bar"   # (the corner being looked at, kept while the camera turns back)
var _view_k := 0.0

var _view_was := Transform3D.IDENTITY   # (gliding from one close look to the next: where from)
var _view_glide := 0.0
var _view_at := Transform3D.IDENTITY

func _tavern_look(side: String, quiet := false) -> void:
	if _tavern == null or (side != "" and (state != State.TITLE or _tavern_walking)):
		side = ""
	if side == _tavern_view:
		return
	_tavern_view = side
	if side in ["bar", "feats"]:
		home_seen(HomeSteps.CORNERS)
	_look_poke = side if BoneTavern.is_close(side) else ""
	_tavern.hush()
	_cat_taps = 0
	if side != "":
		if _view_k > 0.0:
			_view_was = _view_at
			_view_glide = 1.0
		_view_side = side
	_tavern.looking = side
	if side != "stairs":
		hud.tavern_corner(side, _rematch_floor(side.trim_prefix("plaque_")) > 0 if side.begins_with("plaque_") else false)
	if not quiet:
		Sfx.play("click")


## Bone Tavern step 2: the player's other heroes, in their own looks, resting round the room
## (none on a phone short of memory: each is a whole dressed model).
func _tavern_seat_guests() -> void:
	var defs := []
	if not low_memory_phone() or "tavernguests" in OS.get_cmdline_user_args():
		var cfg := _load_save()
		for h: Dictionary in Heroes.LIST:
			if h.id != hero.hero_id and Heroes.unlocked(cfg, h.id):
				defs.append(HeroStyle.dressed(h, HeroStyle.picks(cfg, h.id)))
	_tavern.set_guests(defs, hero.hero_id)
	if hero.visual != null:
		_tavern.light_person(hero.visual)   # (19zi: the room's people lights, on the hero too)


## A resting hero tapped: they become the hero (as picking them on HEROES does); the one who
## stood ready takes a seat, and the new one says hello.
func _tavern_guest(id: String) -> void:
	if _tavern_walking or hero == null or state != State.TITLE:
		return
	var cfg := _load_save()
	if not Heroes.unlocked(cfg, id):
		return
	var was := _tavern.guest_pos(id)
	_tavern_walking = true   # (the camera holds still while the new hero settles)
	get_tree().create_timer(0.8).timeout.connect(func(): _tavern_walking = false)
	cfg.set_value(Heroes.SAVE_SECTION, "selected", id)
	write_save(cfg)
	_trial_hero = ""
	_title_hero_line(id)
	Sfx.play("upgrade")
	if was != Vector3.INF:
		Fx.magic(was + Vector3(0, 0.7, 0), Heroes.get_hero(id).bolt_color, 18)
	if _swap_hero(id):
		hero.rotation.y = PI + LOBBY_TURN   # (a new hero stood back to us for a moment, then turned)
		if _walk == null:
			Fx.magic(hero.center(), hero.bolt_color, 30)
		_tavern_hero_poke.call_deferred()


## (19zu, the critics: "the room is still"; "the hero holds one pose") the hero on the rug looks
## round the room now and then, and every third time tries a move of their own. Returns how far
## to turn from their usual pose.
var _fidget_wait := 5.0
var _fidget_n := 0
var _glance := 0.0

func _tavern_fidget(delta: float) -> float:
	_fidget_wait -= delta
	if _fidget_wait <= 0.0:
		_fidget_n += 1
		if _glance != 0.0:
			_glance = 0.0
			_fidget_wait = randf_range(3.5, 6.0)
		elif _fidget_n % 3 == 0 and _view_k <= 0.0 and not hud.covers_world():
			var moves: Array = Heroes.get_hero(hero.hero_id).get("emote", [])
			if not moves.is_empty() and is_instance_valid(hero.visual) and hero.visual.has_method("emote"):
				hero.visual.emote([moves[-1]])
			_fidget_wait = randf_range(4.0, 7.0)
		else:
			_glance = 0.5 if _fidget_n % 2 == 0 else -0.35
			_fidget_wait = randf_range(1.6, 2.4)
	return _glance


## The hero, tapped in the tavern: a line of theirs over their head and a little hop.
func _tavern_hero_poke() -> void:
	var h := Heroes.get_hero(hero.hero_id)
	var lines: Array = h.get("pick", []) + h.get("hello", [])
	if not lines.is_empty():
		var line := str(lines[randi() % lines.size()])
		if _walk != null:   # (through the hero's own eyes: their line comes as a note)
			hud.title_note("%s: %s" % [Heroes.hero_name(Heroes.get_hero(hero.hero_id)), line], 3.0)
		else:
			_tavern.say("hero", hero.global_position + Vector3(0, HERO_HEAD, 0), line)
		if not Heroes.speak(h, line):   # (build 989: their own recorded voice)
			Sfx.play("voice", 0.7, float(h.get("voice", 1.0)))
	# (19zu, the critics: "taps give only a bubble") and their own cheer
	if is_instance_valid(hero.visual) and hero.visual.has_method("emote"):
		hero.visual.emote(["Spellcast_Raise" if hero.hero_id == "mage" else "Cheer"])
		_fidget_wait = maxf(_fidget_wait, 4.0)
	if _tavern_walking:
		return
	_tavern_walking = true
	var home := hero.global_position
	var tw := create_tween()
	tw.tween_property(hero, "global_position", home + Vector3(0, 0.35, 0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(hero, "global_position", home, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	if is_instance_valid(hero) and state == State.TITLE:
		hero.global_position = home
	_tavern_walking = false


## A boss beaten: its trophy for the tavern (any mode but the race; the tutorial's King too).
func _boss_trophy() -> void:
	_wake_step()
	if race or hero == null:
		return
	var cfg := _load_save()
	var clean := not _rep.is_empty() and int(_rep.hits) == _room_hits
	if BoneTavern.record_win(cfg, boss_kind(), clean, curses.has("heroic"), hero.hero_id):
		print("[tavern] new trophy: %s" % boss_kind())
	_boss_time = 0.0
	# (Dec 25 2026: a Boss Rush has its own clock, and a rematch its own list: _time_key there)
	if not first_run and not quick and not dive and not rush and not bench and not _rep.is_empty():
		_boss_time = _run_time - float(_rep.room_start)
		_boss_time_was = BoneTavern.best_time(cfg, boss_kind(), duel)
		_boss_time_new = BoneTavern.record_time(cfg, boss_kind(), _boss_time, hero.hero_id, duel)
		print("[tavern] %s beaten in %.1f s (best before %.1f%s)" % [boss_kind(), _boss_time, _boss_time_was, ", NEW BEST" if _boss_time_new else ""])
	write_save(cfg)


## The win screen's line about the fight just won: "Boss fight 0:38.4 · NEW BEST (was 0:42.0)".
func _boss_time_line() -> String:
	if _boss_time <= 0.0:
		return ""
	var out := "Boss fight %s" % BoneTavern.clock(_boss_time)
	if _boss_time_new and _boss_time_was > 0.0:
		return out + "  ·  NEW BEST (was %s)" % BoneTavern.clock(_boss_time_was)
	if _boss_time_new:
		return out + "  ·  your time to beat"
	return out + "  ·  best %s" % BoneTavern.clock(_boss_time_was)


## The Skeleton King behind the title hero (see _lobby_boss), made the first time.
func _lobby_looming(on: bool) -> void:
	if not on or hero == null:
		if _lobby_boss:
			_lobby_boss.visible = false
			_lobby_red.visible = false
			_lobby_clash.visible = false
			_lobby_keyart(null, false)
			if _lobby_chain:
				_lobby_chain.visible = false
		_lobby_pillars(false)
		return
	if _lobby_boss == null:
		_lobby_boss = CharacterVisual.new()
		world.add_child(_lobby_boss)
		var key := Art.SKELETON_GOLEM if Art.has_model(Art.SKELETON_GOLEM) else Art.SKELETON_WARRIOR
		var look := Enemy.bones(key, 4.7, Color(1.0, 0.25, 0.15))
		look.crown = true
		look.horns = true
		look.hide = ["Skeleton_Warrior_Helmet", "Skeleton_Warrior_Eyes"]
		look.crown_y = 0.92
		look.crown_s = 0.85
		look.crown_tall = 1.6
		look.shape = {"scale": {"chest": Vector3(1.35, 1.1, 1.2), "head": 0.9, "upperarm.l": 1.25, "upperarm.r": 1.25, "upperleg.l": 0.9, "upperleg.r": 0.9}}
		look.parts = "king"
		if KingModel.use_ai():   # (the sculpted King brings his own crown and bulk)
			look.crown = false
			look.horns = false
			look.erase("shape")
		_lobby_boss.build(look)
		_lobby_red = OmniLight3D.new()
		_lobby_red.light_color = Color(1.0, 0.22, 0.1)
		_lobby_red.light_energy = _lk("KRED", LOBBY_RED)
		_lobby_red.omni_range = 5.5
		_lobby_red.shadow_enabled = false
		world.add_child(_lobby_red)
		_lobby_clash = OmniLight3D.new()
		_lobby_clash.light_color = Color(1.0, 0.62, 0.32)   # (v597, review of 582 fix 9: a warm rim between them, the chain's ember; was cold blue)
		_lobby_clash.light_energy = 1.6
		_lobby_clash.omni_range = 4.0
		_lobby_clash.shadow_enabled = false
		world.add_child(_lobby_clash)
	# Version 540 (review of 539): he shows once the title camera has nearly arrived (0.9, was
	# 0.5) and is fitted at once; in between he stood unfitted, huge, cut by the screen's edge
	# and through the logo, the first thing a new player saw on a 3:4 phone.
	var vis := _lobby > 0.9 and state == State.TITLE and not daily and event == "" and _tavern == null   # (the Bone Tavern has its own wall of beaten bosses)
	var first_show := vis and not _lobby_boss.visible
	_lobby_boss.visible = vis
	_lobby_red.visible = vis
	_lobby_clash.visible = vis
	if not vis:
		_lobby_keyart(null, false)
	_lobby_pillars(vis)
	if vis:
		# (v537: on a wide 3:4 phone he stands further out to the side: he was pressed behind
		# the hero's shoulder there and the two read as one shape)
		var vpw := get_viewport().get_visible_rect().size
		var wide := vpw.x / maxf(vpw.y, 1.0) > 0.62
		var at := _lobby_boss_at()
		var up := at.z < -1.0
		var side := at.x + (0.8 if wide and not up else (LOBBY_KING_WIDE_UP if wide else 0.0))
		var wz := 1.0 if wide and not up else 0.0
		_lobby_boss.global_position = hero.global_position + Vector3(side + _lobby_boss_dx, 0, at.z + _lobby_boss_dz + wz)
		_lobby_boss.scale = Vector3.ONE * _lobby_boss_s
		_lobby_face_clear()
		if first_show:
			for i in 48:   # (settle his size and step before the first frame he is seen)
				_lobby_boss.global_position = hero.global_position + Vector3(side + _lobby_boss_dx, 0, at.z + _lobby_boss_dz + wz)
				_lobby_boss.scale = Vector3.ONE * _lobby_boss_s
				_lobby_face_clear()
		# Version 537 (review of 519, fix 9: "the King just stands beside the hero; stage a
		# confrontation"): he is caught with his greatsword raised over his head, about to
		# bring it down on the hero, turned toward them. (Held low, the sword ran across in
		# front of the hero, so it was put away; raised, it stands clear above them.)
		# (v658: every LOBBY_LOOP seconds he lifts the sword higher, and the chain jerks)
		_lobby_posed = _lobby_boss.hold_pose(OS.get_environment("KING_POSE") if OS.has_environment("KING_POSE") else LOBBY_KING_POSE, _lobby_pose_at() + LOBBY_LIFT * _lobby_lift())
		var ks := Art._find_skeleton(_lobby_boss)
		if ks and not _lobby_left_done and (LOBBY_KING_LEFT or OS.has_environment("KING_LEFT")):
			_lobby_left_done = true
			_lobby_sword_to_left(ks)
		if ks:
			for c in ks.get_children():
				if c is BoneAttachment3D and str((c as BoneAttachment3D).bone_name).begins_with("handslot"):
					for w in c.get_children():
						if w is Node3D:
							(w as Node3D).visible = _lobby_posed
		# (a slow menacing sway, so the still pose breathes)
		var t := Time.get_ticks_msec() * 0.001
		_lobby_boss.rotation = Vector3(-0.05 + 0.025 * sin(t * 1.3), PI - _lobby_king_turn(), 0.02 * sin(t * 0.9))
		_lobby_red.global_position = _lobby_boss.global_position + Vector3(0.4, 2.4, -1.3)   # (behind him: a red edge round his shape)
		# (v537: a cold light between them, low on the hero's side: it rims the hero's back
		# and the King's raised blade, the line the eye follows from one to the other)
		_lobby_clash.visible = _lobby_posed
		_lobby_clash.global_position = hero.global_position.lerp(_lobby_boss.global_position, 0.45) + Vector3(0, 2.6, 0)
		_lobby_chain_update(ks)
		_lobby_king_eyes(ks)
		_lobby_keyart(ks, true)
		if _lobby_eye_light != null and is_instance_valid(_lobby_eye_light):
			var beat := 0.8 + 0.2 * pow(0.5 + 0.5 * sin(t * 2.3), 3.0)
			_lobby_eye_light.light_energy = _eye_light() * beat
			for e in _lobby_eyes:
				if is_instance_valid(e):
					e.scale = Vector3.ONE * beat


## Version 716 (12-critic review of 686/708, fix 2 part b: "the King is dim, red-washed and as
## bright as the skull wallpaper"; "rebuild the scene as key art, rim-light both"): the title is
## lit like a poster. A neutral key light falls on the King's face from our side, so his sculpt
## reads as bone and gold rather than red; a cold light behind him draws his crown and shoulders
## off the wall; the red behind him is half as strong (2.5 was a red wash over all of him).
const LOBBY_RED := 1.4
const LOBBY_KFACE := 1.8
const LOBBY_KBACK := 24.0
const LOBBY_HRIM := 9.0
const LOBBY_KSIDE := -1.2   # (from the hero's side, high: a straight-on key flattened his face and drowned his eyes)
var _lobby_kface: SpotLight3D
var _lobby_kback: SpotLight3D
var _lobby_hrim: SpotLight3D

func _lobby_keyart(ks: Skeleton3D, on: bool) -> void:
	if _lobby_kface == null:
		if not on:
			return
		_lobby_kface = SpotLight3D.new()
		_lobby_kface.light_color = Color(1.0, 0.93, 0.84)
		_lobby_kface.spot_range = 8.0
		_lobby_kface.spot_angle = 15.0
		_lobby_kface.spot_attenuation = 0.5
		_lobby_kface.light_specular = 0.35
		_lobby_kface.shadow_enabled = false
		world.add_child(_lobby_kface)
		_lobby_kback = SpotLight3D.new()
		_lobby_kback.light_color = Color(0.55, 0.72, 1.0)
		_lobby_kback.spot_range = 7.0
		_lobby_kback.spot_angle = 34.0
		_lobby_kback.spot_attenuation = 0.5
		_lobby_kback.light_specular = 0.8
		_lobby_kback.shadow_enabled = false
		world.add_child(_lobby_kback)
		# (and the hero: the same cold edge from behind and above, on hair, hat and shoulders, so
		# they stand off the warm floor the way the King stands off the wall)
		_lobby_hrim = SpotLight3D.new()
		_lobby_hrim.light_color = Color(0.6, 0.76, 1.0)
		_lobby_hrim.spot_range = 6.0
		_lobby_hrim.spot_angle = 22.0
		_lobby_hrim.spot_attenuation = 0.4
		_lobby_hrim.light_specular = 0.8
		_lobby_hrim.shadow_enabled = false
		world.add_child(_lobby_hrim)
	_lobby_kface.visible = on
	_lobby_kback.visible = on
	_lobby_hrim.visible = on and hero != null
	if not on or _lobby_boss == null:
		return
	var head := _lobby_boss.global_position + Vector3(0, 3.3 * _lobby_boss_s, 0)
	var hb := ks.find_bone("head") if ks != null else -1
	if hb >= 0:
		head = ks.global_transform * ks.get_bone_global_pose(hb).origin
	var cam := get_viewport().get_camera_3d()
	var toward := Vector3(0, 0, 1)
	if cam != null:
		toward = cam.global_position - head
		toward.y = 0.0
		toward = toward.normalized() if toward.length() > 0.01 else Vector3(0, 0, 1)
	var right := toward.cross(Vector3.UP).normalized() * -1.0
	_lobby_kface.light_energy = _lk("KFACE", LOBBY_KFACE) * _lobby
	_lobby_kface.global_position = head + toward * 3.6 + right * _lk("KSIDE", LOBBY_KSIDE) + Vector3(0, _lk("KHIGH", 1.6), 0)
	_lobby_kface.look_at(head + Vector3(0, -0.15, 0))
	_lobby_kback.light_energy = _lk("KBACK", LOBBY_KBACK) * _lobby
	_lobby_kback.global_position = head - toward * 2.2 + right * _lk("KBSIDE", 1.8) + Vector3(0, _lk("KBHIGH", 0.6), 0)
	_lobby_kback.look_at(head + Vector3(0, -0.9, 0))
	if hero != null:
		var tall := _lobby_hero_tall()
		_lobby_hrim.light_energy = _lk("HRIM", LOBBY_HRIM) * _lobby
		_lobby_hrim.global_position = hero.global_position - toward * 2.4 + right * 0.6 + Vector3(0, tall * 1.6, 0)
		_lobby_hrim.look_at(hero.global_position + Vector3(0, tall * 0.65, 0))


## Version 623 (12-critic review of 609, fix 4: "the King's eyes are hidden under a red brim:
## the villain has no look"; "the King above them with glowing eye sockets"): embers burn in his
## eye sockets and glow out from under the crown's brim, throwing a red light on his face; they
## pulse slowly. They sit where the sculpt's own small ember eyes are (tools/blender/
## king_ai_rig.py), carried into the head bone's space by the sculpt's skin.
const KING_EYE := Vector3(0.19, 1.638, 0.135)
const LOBBY_EYE_LIGHT := 1.2   # (v677, review of 662 fix 4: "tone down bloom on the King's face so the sculpt reads"; was 2.2)

func _lk(env: String, v: float) -> float:   # (lab: a light's strength from the environment)
	return float(OS.get_environment(env)) if OS.has_environment(env) else v


func _eye_light() -> float:
	return float(OS.get_environment("EYE_LIGHT")) if OS.has_environment("EYE_LIGHT") else LOBBY_EYE_LIGHT
var _lobby_eyes: Array[Node3D] = []
var _lobby_eye_light: OmniLight3D

func _lobby_king_eyes(ks: Skeleton3D) -> void:
	if (_lobby_eye_light != null and is_instance_valid(_lobby_eye_light)) or ks == null or ks.find_bone("head") < 0 or OS.has_environment("NOEYES"):
		return
	# Version 638 (12-critic review of 633: on two phone shapes the King was rebuilt on a
	# resize and his old eyes, freed with him, stayed in the list: every frame errored and the
	# new eyes never pulsed): a rebuilt King starts a new pair.
	_lobby_eyes.clear()
	_lobby_eye_light = null
	var hb := ks.find_bone("head")
	var bind := Transform3D.IDENTITY
	var found := false
	for c in ks.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.skin == null or not mi.visible:
			continue
		for i in mi.skin.get_bind_count():
			if str(mi.skin.get_bind_name(i)) == "head" or mi.skin.get_bind_bone(i) == hb:
				bind = mi.skin.get_bind_pose(i)
				found = true
				break
		if found:
			break
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	ks.add_child(att)
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 1.0])
	gr.colors = PackedColorArray([Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.55, 0.2, 0.95), Color(1.0, 0.18, 0.05, 0.35), Color(1.0, 0.1, 0.0, 0.0)])
	tex.gradient = gr
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.no_depth_test = true   # (it glows out from under the brim)
	halo.albedo_texture = tex
	halo.disable_fog = true
	halo.render_priority = 2
	var eye_r := float(OS.get_environment("EYE_R")) if OS.has_environment("EYE_R") else 0.22   # (v677: was 0.34, its glow spread over his cheeks)
	for side in [-1.0, 1.0]:
		var p: Vector3 = (bind * Vector3(KING_EYE.x * side, KING_EYE.y, KING_EYE.z + 0.04)) if found else Vector3(side * 0.16, 0.44, 0.38)
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(eye_r, eye_r)
		q.mesh = quad
		q.material_override = halo
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.position = p
		att.add_child(q)
		_lobby_eyes.append(q)
	_lobby_eye_light = OmniLight3D.new()
	_lobby_eye_light.light_color = Color(1.0, 0.32, 0.1)
	_lobby_eye_light.omni_range = 2.2
	_lobby_eye_light.light_energy = _eye_light()
	_lobby_eye_light.shadow_enabled = false
	_lobby_eye_light.position = (bind * Vector3(0, KING_EYE.y - 0.05, KING_EYE.z + 0.5)) if found else Vector3(0, 0.42, 0.7)
	att.add_child(_lobby_eye_light)
	print("[title] King's eyes %s at %s" % ["from the skin" if found else "plain", str(_lobby_eyes[0].position)])


## Version 597 (review of 582, fix 9: "a bone chain strung between them"): the King's chain,
## red-hot bone links running from his free fist, sagging to the floor and shackled round the
## hero's ankle; the game's name, between the two of them. One MultiMesh, the kill chain's
## links and its ember colour, bent anew each frame as he sways.
const LOBBY_CHAIN_LINKS := 48
const LOBBY_CHAIN_END := "hand.l"   # (v677: the hero's wrist; was "foot.l")
const LOBBY_LINK_SIZE := 1.0
const LOBBY_LINK_STEP := 0.3
static var _iron_mesh: Mesh
static var _iron_mat: StandardMaterial3D

## (v677) A forged iron link, thick and a little long (the kill chain's bone ring was thin and
## round and, lit, read as a gold ring).
static func _iron_link_mesh() -> Mesh:
	if _iron_mesh == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.075
		t.outer_radius = 0.185
		t.rings = 12
		t.ring_segments = 8
		_iron_mesh = t
	return _iron_mesh

## (v677) Dark iron; the fire between them catches its edges, and a little heat glows in it as
## the King pulls (so the chain never sinks into the dark floor).
static func _iron_link_mat() -> StandardMaterial3D:
	if _iron_mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.24, 0.2, 0.19)
		m.metallic = 0.7
		m.roughness = 0.38
		m.emission_enabled = true
		m.emission = Color(1.0, 0.34, 0.1)
		m.emission_energy_multiplier = float(OS.get_environment("IRON_GLOW")) if OS.has_environment("IRON_GLOW") else 0.22
		m.rim_enabled = true
		m.rim = 0.6
		m.rim_tint = 0.6
		_iron_mat = m
	return _iron_mat
const LOBBY_CHAIN_SAG := 0.05   # (v623: taut; it hung to the floor before)
var _lobby_chain: MultiMeshInstance3D

func _lobby_chain_update(ks: Skeleton3D) -> void:
	var hs := Art._find_skeleton(hero.visual) if hero != null and is_instance_valid(hero.visual) else null
	var fist := ks.find_bone("hand.l") if ks else -1
	if fist < 0 or hs == null or OS.has_environment("NOCHAIN"):
		if _lobby_chain:
			_lobby_chain.visible = false
		return
	if _lobby_chain == null:
		var kc: GDScript = load("res://scripts/kill_chain.gd")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _iron_link_mesh()
		mm.instance_count = LOBBY_CHAIN_LINKS
		_lobby_chain = MultiMeshInstance3D.new()
		_lobby_chain.multimesh = mm
		_lobby_chain.material_override = _iron_link_mat()   # (v677: forged iron, lit at its edges by the fire; was red-hot bone rings that read as gold)
		_lobby_chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lobby_chain.extra_cull_margin = 8.0
		world.add_child(_lobby_chain)
	_lobby_chain.visible = true
	var a := ks.global_transform * ks.get_bone_global_pose(fist).origin
	# Version 677 (review of 662, fix 4: "run the iron chain taut from the hero's wrist to the
	# King's fist"): shackled to the hero's wrist (it ran to the ankle, lost behind their legs).
	var end_bone := OS.get_environment("CHAIN_END") if OS.has_environment("CHAIN_END") else LOBBY_CHAIN_END
	var ankle := hs.find_bone(end_bone)
	var b := (hs.global_transform * hs.get_bone_global_pose(ankle).origin) if ankle >= 0 else hero.global_position + Vector3(0.25, 0.2, 0)
	b.y = maxf(b.y, hero.global_position.y + 0.14)
	var floor_y := hero.global_position.y + 0.09
	# Version 623 (review of 609, fix 4: "the chain pulled tight between them"): it no longer
	# lies slack on the floor; it runs taut from his fist to the hero's ankle, quivering.
	var lift := _lobby_lift()
	var sag := a.distance_to(b) * LOBBY_CHAIN_SAG * (1.0 - 0.8 * lift)   # (v658: snapped tight as he lifts)
	var curve: Array[Vector3] = []
	var lens: Array[float] = [0.0]
	for i in 65:
		var u := float(i) / 64.0
		var p := a.lerp(b, u) - Vector3(0, 4.0 * u * (1.0 - u) * sag, 0)
		p.y += sin(Time.get_ticks_msec() * 0.045 + u * 9.0) * (0.012 + 0.06 * lift * (1.0 - lift) * 4.0) * sin(u * PI)   # (it quivers with the pull; v658: whips as it jerks)
		p.y = maxf(p.y, floor_y)
		if i > 0:
			lens.append(lens[-1] + p.distance_to(curve[-1]))
		curve.append(p)
	# (links an even step apart along it, each about its own length)
	var size := clampf(_lobby_boss_s, 0.8, 1.4) * LOBBY_LINK_SIZE
	var n := clampi(int(lens[-1] / (LOBBY_LINK_STEP * size)), 6, LOBBY_CHAIN_LINKS)
	var pts: Array[Vector3] = []
	var j := 0
	for i in n + 1:
		var want := lens[-1] * float(i) / float(n)
		while j < 63 and lens[j + 1] < want:
			j += 1
		var f := clampf((want - lens[j]) / maxf(lens[j + 1] - lens[j], 0.0001), 0.0, 1.0)
		pts.append(curve[j].lerp(curve[j + 1], f))
	var mm := _lobby_chain.multimesh
	mm.visible_instance_count = n
	for i in n:
		var d := pts[i + 1] - pts[i]
		var bs := Basis.looking_at(d.normalized() if d.length() > 0.001 else Vector3.FORWARD, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		if i % 2 == 1:
			bs = bs * Basis(Vector3.FORWARD, PI * 0.5)
		mm.set_instance_transform(i, Transform3D(bs.scaled(Vector3(size, size, size * 1.4)), (pts[i] + pts[i + 1]) * 0.5))


## Version 597 (review of 582, fix 9: "stage a face-off: the hero lunges or braces toward the
## King"): on the title the hero is caught squaring up to him, weapon drawn back to strike
## (an attack's wind-up, `at` of the way in), breathing a little so the still pose lives. The
## Knight's shield block had hidden his face; the guard idle stays under it for other screens.
## Version 602 (12-critic review of 598, fix 4: "every hero's face clear: the Mage's staff off
## the face, the Rogue aiming at the King's skull"): the Mage holds the staff out to the side,
## its orb toward the King (Spellcast_Raise held it up in front of the face), and the Rogue
## raises the crossbow in both hands to aim at him (held low across the body before).
## Version 623 (review of 609, fix 4: "the Rogue's crossbow lies across her mouth"): she aims
## it one-handed, arm out at the King, her face clear behind it (was 2H_Ranged_Aiming).
## Version 638 (review of 633: "the Knight's raised sword crosses his face on 1200x1920", face
## 58% seen): the Knight holds his sword earlier in the chop, upright beside his face (80-86%).
## Version 664 (12-critic review of 662: "on 1080x1920 the Knight's own sword cuts across the
## King's jaw and eye; the sword-over-face fault 638 repaired is back"): the raised chop still
## crossed his face at some breaths. The Knight stands in his combat guard, sword low and pointed
## at the King, so the King's face is always clear.
## Version 701: facing us, the Knight's combat guard held the shield over his face (19-30% seen);
## he holds his sword out two-handed toward the King instead, face clear (100%).
const LOBBY_HERO_POSE := {"knight": ["2H_Melee_Idle", 0.3], "barbarian": ["2H_Melee_Attack_Chop", 0.3], "mage": ["1H_Melee_Attack_Stab", 0.3], "rogue": ["1H_Ranged_Aiming", 0.5], "warden": ["1H_Melee_Attack_Chop", 0.3]}
var _lobby_hero_held: CharacterVisual

func _lobby_hero_pose(on: bool) -> void:
	var v: CharacterVisual = hero.visual if hero != null and is_instance_valid(hero.visual) and hero.visual is CharacterVisual else null
	if is_instance_valid(_lobby_hero_held) and (not on or _lobby_hero_held != v):
		_lobby_hero_held.release_pose()
		_lobby_hero_held = null
	if not on or v == null:
		return
	var pick: Array = LOBBY_HERO_POSE.get(hero.hero_id, [])
	if OS.has_environment("HPOSE"):   # (lab only: name:at)
		var hp := OS.get_environment("HPOSE").split(":")
		pick = [hp[0], float(hp[1]) if hp.size() > 1 else 0.3]
	if pick.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	if v.hold_pose(str(pick[0]), float(pick[1]) + 0.018 * sin(t * 2.3)):
		_lobby_hero_held = v


## Version 602 (12-critic review of 598, fix 4: "every hero's face clear: the Barbarian's bear
## hood sat over his eyes"): the title camera looks down on the hero, so a hood or a hat's brim
## hid the eyes. On the title the hero lifts their chin to the camera (face_camera.gd, chin
## only: they still face the King), faded out as the title goes.
const LOBBY_CHIN := deg_to_rad(26.0)
var _lobby_chin: Node
var _lobby_chin_on: Node   # (the hero's visual it was put on)

func _lobby_chin_lift(k: float) -> void:
	var v: Node = hero.visual if hero != null and is_instance_valid(hero.visual) else null
	if not is_instance_valid(_lobby_chin) or _lobby_chin_on != v:
		if is_instance_valid(_lobby_chin):
			_lobby_chin.queue_free()
		_lobby_chin = null
		_lobby_chin_on = v
		if v == null or k <= 0.0:
			return
		_lobby_chin = load("res://scripts/face_camera.gd").add_to(v)
		if _lobby_chin == null:
			return
		_lobby_chin.set("pitch_only", true)
		_lobby_chin.set("max_turn", LOBBY_CHIN)
	_lobby_chin.set("weight", k)


## Version 602 (fix 4): the title veil's opening, round the hero: a little wider than them
## and as tall, centred on their middle (Hud.title_spot).
func _lobby_spot() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or hero == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var tall := _lobby_hero_tall()
	if (cam.global_position - hero.global_position).dot(cam.global_basis.z) < 0.1:
		return   # (the camera is at the hero or past them, close up to something in the tavern)
	var feet := cam.unproject_position(hero.global_position)
	var top := cam.unproject_position(hero.global_position + Vector3.UP * tall)
	var h := maxf(feet.y - top.y, 8.0)
	var mid := Vector2(feet.x, (feet.y + top.y) * 0.5)
	hud.title_spot(mid / vp, Vector2(h * 0.8 / vp.x, h * 0.75 / vp.y), 0.0 if hud.title_covered() else _lobby)


## Version 658 (review of 633, fix 6): a pool of firelight on the floor between the hero and
## the King (the gap the two face each other across), and a red haze rising behind him up to
## the logo (on a tall phone the wall there was a dead black band).
const LOBBY_POOL := 7.0
const LOBBY_FOG_A := 0.26   # (v716: was 0.42; with the veil under it, it is the glow behind him, not a red wall)
const LOBBY_VEIL := Color(0.12, 0.04, 0.05, 1.0)   # (its soft edge fades it out; full only behind him)
var _lobby_pool: SpotLight3D
var _lobby_fog: MeshInstance3D
var _lobby_veil: MeshInstance3D

func _lobby_haze(k: float) -> void:
	if _lobby_pool == null:
		if k <= 0.0:
			return
		_lobby_pool = SpotLight3D.new()
		_lobby_pool.light_color = Color(1.0, 0.58, 0.28)
		_lobby_pool.spot_range = 9.0
		_lobby_pool.spot_angle = 24.0
		_lobby_pool.spot_attenuation = 0.6
		_lobby_pool.shadow_enabled = false
		world.add_child(_lobby_pool)
		_lobby_fog = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(11.0, 8.0)
		var fm := U.unlit(Color(1.0, 0.24, 0.12, 0.5), U.soft_circle()).duplicate() as StandardMaterial3D
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fm.no_depth_test = false
		q.material = fm
		_lobby_fog.mesh = q
		_lobby_fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(_lobby_fog)
		# Version 716 (fix 2 part b: "haze on the skull wall"): a smoky veil over the wall
		# behind him, under the red glow: it flattens the rows of skulls into a dim backdrop, so
		# the King, lit, is the brightest thing up there and not the wallpaper.
		_lobby_veil = MeshInstance3D.new()
		var vq := QuadMesh.new()
		vq.size = Vector2(15.0, 10.0)
		var vm := U.unlit(LOBBY_VEIL, U.soft_circle()).duplicate() as StandardMaterial3D
		vm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		vm.no_depth_test = false
		vm.render_priority = -1
		vq.material = vm
		_lobby_veil.mesh = vq
		_lobby_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(_lobby_veil)
	_lobby_pool.visible = k > 0.0
	_lobby_fog.visible = k > 0.0
	_lobby_veil.visible = k > 0.0
	if k <= 0.0 or hero == null or _lobby_boss == null:
		return
	var mid := hero.global_position.lerp(_lobby_boss.global_position, 0.5)
	_lobby_pool.global_position = mid + Vector3(0, 6.0, 0.4)
	_lobby_pool.look_at(mid, Vector3.FORWARD)
	_lobby_pool.light_energy = _lk("POOL", LOBBY_POOL) * k * (1.0 + 0.25 * _lobby_lift())
	_lobby_fog.global_position = _lobby_boss.global_position + Vector3(0, 3.6 * _lobby_boss_s + 1.0, -1.6)
	_lobby_veil.global_position = _lobby_boss.global_position + Vector3(0, 3.6 * _lobby_boss_s + 1.2, -2.0)
	var fm := (_lobby_fog.mesh as QuadMesh).material as StandardMaterial3D
	var beat := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.0017)
	fm.albedo_color = Color(1.0, 0.24, 0.12, _lk("FOGA", LOBBY_FOG_A) * k * beat)
	var vm := (_lobby_veil.mesh as QuadMesh).material as StandardMaterial3D
	vm.albedo_color = Color(LOBBY_VEIL, _lk("VEILA", LOBBY_VEIL.a) * k)


## Version 602 (fix 4: "a key light and an edge light on the hero so they match the King in
## brightness; embers filling the lower floor"): a warm light behind the hero's far shoulder
## draws their outline off the dark wall, and embers drift up off the floor in front of them,
## round the chain's foot. Title only.
const LOBBY_EDGE := 9.0
var _lobby_edge: SpotLight3D
var _lobby_embers: CPUParticles3D

func _lobby_glamour(k: float) -> void:
	if _lobby_edge == null:
		_lobby_edge = SpotLight3D.new()
		_lobby_edge.light_color = Color(1.0, 0.8, 0.5)
		_lobby_edge.spot_range = 6.0
		_lobby_edge.spot_angle = 16.0
		_lobby_edge.spot_attenuation = 0.4
		_lobby_edge.light_specular = 0.6
		_lobby_edge.shadow_enabled = false
		world.add_child(_lobby_edge)
		_lobby_embers = CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.13, 0.13)
		var sm := U.unlit(Color.WHITE, U.soft_circle()).duplicate() as StandardMaterial3D
		sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		sm.vertex_color_use_as_albedo = true
		q.material = sm
		_lobby_embers.mesh = q
		_lobby_embers.amount = 56
		_lobby_embers.lifetime = 3.2
		_lobby_embers.preprocess = 3.2
		_lobby_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_lobby_embers.emission_box_extents = Vector3(3.4, 0.05, 1.2)
		_lobby_embers.direction = Vector3.UP
		_lobby_embers.spread = 30.0
		_lobby_embers.initial_velocity_min = 0.25
		_lobby_embers.initial_velocity_max = 0.7
		_lobby_embers.gravity = Vector3(0.12, 0.12, 0)
		_lobby_embers.scale_amount_min = 0.5
		_lobby_embers.scale_amount_max = 1.4
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.75, 0.35, 0.0))
		ramp.set_color(1, Color(1.0, 0.3, 0.08, 0.0))
		ramp.add_point(0.15, Color(1.0, 0.7, 0.3, 1.0))
		ramp.add_point(0.7, Color(1.0, 0.42, 0.12, 0.8))
		_lobby_embers.color_ramp = ramp
		_lobby_embers.local_coords = false
		world.add_child(_lobby_embers)
	var on := k > 0.0 and hero != null
	_lobby_edge.visible = on
	_lobby_embers.visible = on and k > 0.5 and _tavern == null   # (no embers on the tavern's planks)
	_lobby_embers.emitting = _lobby_embers.visible
	_lobby_haze(k if on and _lobby_boss != null and _lobby_boss.visible else 0.0)
	if not on:
		return
	var tall := _lobby_hero_tall()
	_lobby_edge.light_energy = LOBBY_EDGE * k
	_lobby_edge.global_position = hero.global_position + Vector3(-1.4, tall * 1.25, -2.6)
	_lobby_edge.look_at(hero.global_position + Vector3(0, tall * 0.6, 0))
	_lobby_embers.global_position = hero.global_position + Vector3(_lobby_shift() * 0.8, 0.05, 1.4)


## v537: the King's raised-sword moment (an animation and how far into it), and how far he
## turns from facing us toward the hero.
## (v548, review of 539 fix 6: the blade drawn back at his side for a sweep, not raised
## over his head; raised, its tip reached the logo first and he had to shrink smaller than
## the hero on 16:9 and wide phones; v549: caught at the end of the sweep, the blade out
## level behind the hero's head, since drawn back at 0.25 it lay across the hero's body)
const LOBBY_KING_POSE := "Cheer"   # (v580, review of 567 fix 8: his sword raised high and his jaw open in a roar, beside the hero; the swept blade lay across the hero on every hero)
const LOBBY_KING_AT := 0.4
const LOBBY_KING_TURN := -0.3   # (v550: turned a little away from the hero, so the swept blade points back past them; v549 0.0 still crossed the hero on 19.5:9; was 0.32)
const LOBBY_KING_LOOM := 1.7   # (v557: how many times the hero's height he stands, crown to boots)
const LOBBY_KING_MAX := 1.5   # (v548: was 0.85, v537: 0.7; looming over the hero, not beside them)
var _lobby_posed := false
var _lobby_clash: OmniLight3D

## v658: he turns toward the hero across the gap (was LOBBY_KING_TURN, turned away from them).
const LOBBY_KING_FACE := 0.35
const LOBBY_LOOP := 3.0
const LOBBY_LIFT := 0.1   # (how much further into his pose the sword goes at the top of the loop)

func _lobby_king_turn() -> float:
	return float(OS.get_environment("KING_TURN")) if OS.has_environment("KING_TURN") else LOBBY_KING_FACE


## 0 to 1 and back once every LOBBY_LOOP seconds, quickly up and slowly down.
func _lobby_lift() -> float:
	var ph := fmod(Time.get_ticks_msec() * 0.001, LOBBY_LOOP) / LOBBY_LOOP
	return smoothstep(0.55, 0.66, ph) * (1.0 - smoothstep(0.72, 0.98, ph))


func _lobby_pose_at() -> float:
	return float(OS.get_environment("KING_POSE_AT")) if OS.has_environment("KING_POSE_AT") else LOBBY_KING_AT   # (lab only)


## v580: the King holds his sword in his far hand on the title (his right hand is on our left,
## the hero's side, so any pose put the blade across the hero).
const LOBBY_KING_LEFT := false
var _lobby_left_done := false

func _lobby_sword_to_left(ks: Skeleton3D) -> void:
	var right: BoneAttachment3D = null
	var left: BoneAttachment3D = null
	for c in ks.get_children():
		if c is BoneAttachment3D:
			var b := str((c as BoneAttachment3D).bone_name)
			if b == "handslot.r":
				right = c
			elif b == "handslot.l":
				left = c
	if right == null or ks.find_bone("handslot.l") < 0:
		return
	if left == null:
		left = BoneAttachment3D.new()
		ks.add_child(left)
		left.bone_name = "handslot.l"
	for w in right.get_children():
		if w is Node3D:
			var keep := (w as Node3D).transform
			w.reparent(left, false)
			(w as Node3D).transform = keep


## Version 580 (12-critic review of 567, fix 8: "the hero stands in front of the King and the
## two merge into one lump; his blade runs through the hero"): the camera looks a little to
## the hero's right, so the hero stands left of the middle and the King beside them, not
## behind them (LOBBY_BOSS_AT), with his sword in his far hand.
const LOBBY_SHIFT := 1.2   # (v677, review of 662 fix 4: "every phone gets the wide-phone layout: hero lower-left third, King centre-right"; v658: 0.9, the hero on the near left, the King in the middle; v623: 0.6, was 1.2)
## v658: on a wide phone (wider than 0.62) the hero stands further left and the King further
## right (LOBBY_KING_WIDE_UP): close together, the Knight's raised sword ran across his face.
const LOBBY_SHIFT_WIDE := 1.2
const LOBBY_KING_WIDE_UP := 0.0   # (v677: every phone stands him at LOBBY_BOSS_AT now, 2.2 to the side as a wide phone did; was 0.9 added on a wide phone, 0.5 before)

func _lobby_shift() -> float:
	if OS.has_environment("LOBBY_SHIFT"):
		return float(OS.get_environment("LOBBY_SHIFT"))   # (lab: env)
	var vp := get_viewport().get_visible_rect().size
	return LOBBY_SHIFT_WIDE if vp.x / maxf(vp.y, 1.0) > 0.62 else LOBBY_SHIFT


func _lobby_boss_at() -> Vector3:
	if OS.has_environment("KING_AT"):   # (lab only: "x,z")
		var p := OS.get_environment("KING_AT").split(",")
		return Vector3(float(p[0]), 0.0, float(p[1]))
	# (v664: on a tall phone, narrower than 1:2, he keeps v658's place; one step further right
	# his raised sword reached into the logo there)
	var vp := get_viewport().get_visible_rect().size
	if vp.x / maxf(vp.y, 1.0) < 0.5:
		return Vector3(LOBBY_BOSS_AT_TALL_X, LOBBY_BOSS_AT.y, LOBBY_BOSS_AT.z)
	return LOBBY_BOSS_AT


## Version 623 (12-critic review of 609, fix 4: "one full-screen face-off: the King above them"):
## he stands upstage, a step behind the hero and to the side, so he looms over their shoulder;
## the hero stands in front of him (was (3.0, -0.8), beside them).
const LOBBY_BOSS_AT := Vector3(2.2, 0, -3.0)   # (v677: across a gap from the hero, as on a wide phone)   # (v664: a little further right, so the Knight's helmet no longer overlapped his jaw on 1080x1920; v658: 1.0, centre-back across the gap; v623: (1.4, -2.3))
const LOBBY_BOSS_AT_TALL_X := 1.6   # (v677; v664: 1.0)
const LOBBY_KING_LOOM_UP := 1.3   # (v623: upstage, he stands this many times the hero's height)
const LOBBY_BOSS_AT_V580 := Vector3(3.0, 0, -0.8)   # (v580: beside the hero, was (1.8, -1.9) behind their shoulder)   # (v548, review of 539 fix 6: nearly beside the hero, so his feet sit low and he can stand big under the logo on every phone; was -3.7, a small figure far behind on 16:9 and wide phones)
var _lobby_boss_s := 0.85
## v441: how far he steps toward us (lower on the screen) when shrinking alone can't bring
## his face under the logo (the Rogue's title on 16:9 and wide phones).
var _lobby_boss_dz := 0.0
var _lobby_gap := INF   # (v597: room between the King's body and the hero's, in hero heights; the title probe reads it)
var _lobby_boss_dx := 0.0   # (v557: how far he comes in toward the middle, on a narrow phone)
var _lobby_cover_t := 0
var _lobby_hid: Array[Node3D] = []
var _lobby_hid_room: Node


## v427: on the title, a pillar standing between us and the King (or crowding the hero) steps
## aside, only while the title shows; it is back before any fight.
func _lobby_pillars(hide: bool) -> void:
	if not hide:
		for n in _lobby_hid:
			if is_instance_valid(n):
				n.visible = true
		_lobby_hid.clear()
		_lobby_hid_room = null
		return
	if Room.current == null or hero == null or Room.current == _lobby_hid_room:
		return
	_lobby_hid_room = Room.current
	_lobby_hid.clear()
	for c in Room.current.get_children():
		if c is Node3D and c.has_meta("pillar") and (c as Node3D).visible:
			var d := (c as Node3D).global_position - hero.global_position
			if absf(d.x) < 3.4 and d.z > -5.0 and d.z < 2.5:
				(c as Node3D).visible = false
				_lobby_hid.append(c)


## v427 (re-review of v420, fix 10): on a tall phone the hero is drawn bigger and the King's
## face hid behind the BONE CHAIN logo (only his jaw showed). His size follows the screen:
## he shrinks until his face sits in the gap between the logo and the hero's head.
func _lobby_face_clear() -> void:
	var cam := get_viewport().get_camera_3d()
	var sk := Art._find_skeleton(_lobby_boss)
	if cam == null or sk == null or _lobby < 0.9:
		return
	var vp := get_viewport().get_visible_rect().size
	# (v437, 12-critic review: on every phone shape now; on 16:9 and wide phones the logo hid
	# his eyes too, so only his fangs showed under it)
	var hb := sk.find_bone("head")
	if hb < 0:
		return
	var feet := cam.unproject_position(_lobby_boss.global_position)
	var head := cam.unproject_position(sk.global_transform * sk.get_bone_global_pose(hb).origin)
	var want := hud.title_hero_space().position.y + vp.y * 0.085   # (v548: 0.105 kept him smaller than the hero; the crown has its own check below)   # (his eyes clear of the logo; the head bone sits at his jaw)
	if feet.y - head.y < 4.0:
		return
	# Version 451 (review of 446, fix 5): all of him, crown to boots, in the picture: the
	# crown's tip under the logo's letters and his shoulders inside the screen's edge (on a
	# tall phone his crown spikes sat in the logo's "N" and the edge cut him in half).
	var kr := lobby_king_rect()
	var lr: Rect2 = hud.title_logo().get_global_rect() if hud.title_logo() else Rect2()
	var crown_in_logo := kr.size.y > 0.0 and lr.size.y > 0.0 and kr.position.y < lr.position.y + lr.size.y * 0.86 + 12.0 \
		and kr.end.x > lr.position.x and kr.position.x < lr.end.x
	var off_side := kr.size.x > 0.0 and kr.end.x > vp.x * 0.97
	var high := head.y < want or crown_in_logo
	if feet.y > want and (high or off_side or _lobby_boss_s < LOBBY_KING_MAX):
		var s := clampf(_lobby_boss_s * (feet.y - want) / (feet.y - head.y), 0.35, LOBBY_KING_MAX)
		# Version 557 (review of 552, fix 3): the size that just fits, worked out at once. He
		# grows about his feet, so his far edge and his crown move with his size: the edge that
		# spills sets the size (it shrank 0.02 a frame before and never caught up on tall phones).
		if kr.size.x > 0.0:
			var edge := vp.x * 0.96
			if kr.end.x > feet.x + 8.0:
				s = minf(s, _lobby_boss_s * (edge - feet.x) / (kr.end.x - feet.x))
			if kr.position.x < feet.x - 8.0:   # (his blade, swept out toward the far side)
				s = minf(s, _lobby_boss_s * (feet.x - vp.x * 0.04) / (feet.x - kr.position.x))
			var over_logo := lr.size.y > 0.0 and kr.end.x > lr.position.x and kr.position.x < lr.end.x
			var top_lim := (lr.position.y + lr.size.y * 0.86 + 14.0) if over_logo else vp.y * 0.02
			if kr.position.y < feet.y - 8.0:
				s = minf(s, _lobby_boss_s * (feet.y - top_lim) / (feet.y - kr.position.y))
		# (he may shrink a little further for his crown than for his face: 0.35, not 0.42)
		_lobby_boss_s = lerpf(_lobby_boss_s, clampf(s, 0.35, LOBBY_KING_MAX), 0.5)
	# (v441, road to 9.5: when shrinking to the floor still leaves his face behind the logo,
	# he steps toward us, which brings him lower on the screen; back again when well clear)
	# (v557, review of 552 fix 3: measured whole, crown and all, he came out no taller than
	# the hero; he steps toward us, lower on the screen, until he looms a head and more over
	# them, as long as his feet stay above the hero's name)
	var hf := cam.unproject_position(hero.global_position)
	var hero_h := hf.y - cam.unproject_position(hero.global_position + Vector3.UP * _lobby_hero_tall()).y
	var kh := feet.y - kr.position.y
	var floor_y := hud.title_hero_space().end.y - vp.y * 0.05
	# Version 597 (review of 582, fix 9: "lock the hero to the King's open side on every shape
	# and state"): on a tall phone he had come in and forward over the hero, and the King's cape
	# and arm hid half of a new player's Barbarian. His body (not his raised blade) keeps clear
	# of the hero's: he steps out to the side (and shrinks for the edge) instead.
	var gap := INF
	if hero_h > 4.0 and not OS.has_environment("OLDKING"):
		var hx := cam.unproject_position(hero.global_position + Vector3.UP * _lobby_hero_tall() * 0.5).x
		gap = ((feet.x + head.x) * 0.5 - kh * 0.36) - (hx + hero_h * 0.36)   # (his cape spreads wide of his ribs)
	_lobby_gap = gap / maxf(hero_h, 1.0)
	# Version 623 (review of 609, fix 4): upstage he stands behind the hero on purpose, so what
	# must stay clear is his face, not his body: the room between his face and the side of the
	# hero's head, in hero heights (the title probe reads it).
	if hero_h > 4.0 and _lobby_boss_at().z < -1.0:
		var hx_head := cam.unproject_position(hero.global_position + Vector3.UP * _lobby_hero_tall() * 0.8).x
		_lobby_gap = (head.x - (hx_head + hero_h * 0.2)) / hero_h
	var crowd := gap < 0.0
	var room_in := gap > hero_h * 0.12   # (a little play, so he doesn't rock in and out)
	# Version 623 (review of 609, fix 4): upstage he stands behind the hero, so the hero is
	# never behind his cape: he may come in over their shoulder, but never steps in front.
	var at_z := _lobby_boss_at().z
	var upstage := at_z < -1.0
	var dz_max := (-at_z - 1.0) if upstage else 2.6
	var loom := (float(OS.get_environment("KING_LOOM")) if OS.has_environment("KING_LOOM") else LOBBY_KING_LOOM_UP) if upstage else LOBBY_KING_LOOM
	if upstage:
		crowd = false
		room_in = true
	if crowd:
		_lobby_boss_dx = minf(_lobby_boss_dx + 0.06, 3.0)
		_lobby_boss_dz = maxf(_lobby_boss_dz - 0.06, 0.0)
	elif high and (_lobby_boss_s <= 0.36 or feet.y <= want):
		_lobby_boss_dz = minf(_lobby_boss_dz + 0.12, dz_max)
	elif kr.size.y > 0.0 and hero_h > 4.0 and kh < hero_h * loom and _lobby_boss_s < LOBBY_KING_MAX - 0.01:
		# (held small by the screen's side, on a narrow phone: he comes in behind the hero,
		# looming over their shoulder; otherwise held by the logo: he steps toward us)
		if kr.end.x > vp.x * 0.94 and _lobby_boss_dx > -1.3:
			if room_in:
				_lobby_boss_dx = maxf(_lobby_boss_dx - 0.06, -1.3)
		elif feet.y < floor_y and room_in:
			_lobby_boss_dz = minf(_lobby_boss_dz + 0.06, dz_max)
	elif _lobby_boss_dz > 0.0 and not crown_in_logo and (feet.y > floor_y + vp.y * 0.02 or (hero_h > 4.0 and kh > hero_h * (loom + 0.35))):
		_lobby_boss_dz = maxf(_lobby_boss_dz - 0.04, 0.0)
	_lobby_cover_t += 1
	if _lobby_cover_t % 15 == 0:
		_lobby_uncover(cam, sk.global_transform * sk.get_bone_global_pose(hb).origin + Vector3.UP * sk.global_transform.basis.y.length() * 0.3)


## v451: where the title's King is drawn on the screen, crown to boots (his meshes' corners).
func lobby_king_rect() -> Rect2:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _lobby_boss == null or not _lobby_boss.visible:
		return Rect2()
	var r := Rect2()
	var first := true
	var pts: Array[Vector3] = []
	# (a skinned body's box is its rest pose, arms straight out: its bones are used instead,
	# grown by a little for the flesh round them; pieces worn on it, the crown, use their box)
	var sk := Art._find_skeleton(_lobby_boss)
	if sk:
		# Version 557 (review of 552, fix 3): his skin itself, bone by bone (each bone's share
		# of the body as a box in its own space, built once). The bones alone missed the
		# sculpted King's big skull and crown: the check passed while the screen's edge cut
		# his crown on tall phones.
		if _king_hull.is_empty() and not _king_hull_done:
			_king_hull_build(sk)
		if not _king_hull.is_empty():
			for bone in _king_hull:
				var t := sk.global_transform * sk.get_bone_global_pose(bone)
				var bb: AABB = _king_hull[bone]
				for i in 8:
					pts.append(t * bb.get_endpoint(i))
		else:
			var grow := sk.global_transform.basis.x.length() * 0.12
			for i in sk.get_bone_count():
				var o := sk.global_transform * sk.get_bone_global_pose(i).origin
				pts.append_array([o + Vector3(grow, 0, 0), o - Vector3(grow, 0, 0)])
	for m in _lobby_boss.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null or mi.get_parent() == sk:
			continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.size.length() > 6.0:
			continue
		for i in 8:
			pts.append(bb.get_endpoint(i))
	for c in pts:
		if cam.is_position_behind(c):
			continue
		var p := cam.unproject_position(c)
		r = Rect2(p, Vector2.ZERO) if first else r.expand(p)
		first = false
	return r


## v557: how tall the title hero stands, hat or hood to boots, from their meshes (once per hero).
var _hero_tall := {}

func _lobby_hero_tall() -> float:
	if _hero_tall.has(hero.hero_id):
		return _hero_tall[hero.hero_id]
	var top := 0.0
	var shown := hero.visible
	hero.visible = true   # (measured as they are when seen: _tavern_arrive hides them for a moment)
	for m in hero.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.size.length() > 8.0:
			continue
		top = maxf(top, bb.end.y - hero.global_position.y)
	hero.visible = shown
	top = clampf(top, 1.2, 4.0) if top > 0.0 else 1.8
	_hero_tall[hero.hero_id] = top
	return top


var _king_hull := {}   # skeleton bone -> AABB of the skin that follows it, in the bone's space
var _king_hull_done := false

func _king_hull_build(sk: Skeleton3D) -> void:
	_king_hull_done = true
	_king_hull.clear()
	for m in _lobby_boss.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.is_visible_in_tree():
			continue
		var skin := mi.skin
		var binds := {}
		for b in skin.get_bind_count():
			var bone := skin.get_bind_bone(b)
			if bone < 0:
				bone = sk.find_bone(skin.get_bind_name(b))
			if bone >= 0:
				binds[b] = [bone, skin.get_bind_pose(b)]
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_WEIGHTS or arr[Mesh.ARRAY_VERTEX] == null or arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null:
				continue
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			if vs.is_empty() or bs.size() < vs.size():
				continue
			var per := bs.size() / vs.size()
			for vi in range(0, vs.size(), 3):   # (a third of the points is plenty for a box)
				var best := -1
				var bw := -1.0
				for k in per:
					if ws[vi * per + k] > bw:
						bw = ws[vi * per + k]
						best = bs[vi * per + k]
				if not binds.has(best):
					continue
				var bone: int = binds[best][0]
				var lp: Vector3 = (binds[best][1] as Transform3D) * vs[vi]
				if _king_hull.has(bone):
					_king_hull[bone] = (_king_hull[bone] as AABB).expand(lp)
				else:
					_king_hull[bone] = AABB(lp, Vector3.ZERO)


## v451: on the title, a small prop between us and the King's face (the new player's skull
## altar and its candles) steps aside like the pillars do, only while the title shows.
func _lobby_uncover(cam: Camera3D, face: Vector3) -> void:
	if Room.current == null:
		return
	var eye := cam.unproject_position(face)
	var face_d := cam.global_position.distance_to(face)
	for c in Room.current.get_children():
		var n := c as Node3D
		if n == null or not n.visible or n in _lobby_hid or n == hero:
			continue
		var bb := AABB()
		var any := false
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			var b := mi.global_transform * mi.get_aabb()
			bb = b if not any else bb.merge(b)
			any = true
		if (n is MeshInstance3D) and (n as MeshInstance3D).mesh != null:
			var b0 := n.global_transform * (n as MeshInstance3D).get_aabb()
			bb = b0 if not any else bb.merge(b0)
			any = true
		if not any or bb.size.x > 4.0 or bb.size.z > 4.0 or bb.size.y < 0.3:
			continue
		if cam.global_position.distance_to(bb.get_center()) > face_d - 0.5:
			continue
		if absf(bb.get_center().x - hero.global_position.x) < 0.9 and absf(bb.get_center().z - hero.global_position.z) < 0.9:
			continue
		var r := Rect2()
		for i in 8:
			var p := cam.unproject_position(bb.get_endpoint(i))
			r = Rect2(p, Vector2.ZERO) if i == 0 else r.expand(p)
		if r.grow(6.0).has_point(eye):
			n.visible = false
			_lobby_hid.append(n)


var _lobby_pts := PackedVector3Array()
var _lobby_of := 0
var _lobby_frames := 0


## The corners of everything the title hero wears and holds, relative to their feet, taken on
## a few frames of their first second and a half (the pose sways, and held things only reach
## the hands after a frame), then kept.
func _lobby_points() -> PackedVector3Array:
	if hero == null or hero.visual == null:
		return PackedVector3Array()
	if _lobby_of != hero.get_instance_id():
		_lobby_of = hero.get_instance_id()
		_lobby_pts = PackedVector3Array()
		_lobby_frames = 0
	_lobby_frames += 1
	if not _lobby_frames in [3, 30, 60, 90]:
		return _lobby_pts
	for mi in hero.visual.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var bx := m.global_transform * m.get_aabb()
		if bx.size.length() > 6.0:
			continue   # (a ground effect, not the hero)
		for i in 8:
			_lobby_pts.append(bx.get_endpoint(i) - hero.global_position)
	return _lobby_pts


## Where `pts` (relative to the hero's feet) land on screen, in pixels, seen from `pos`.
func _lobby_extent(pts: PackedVector3Array, pos: Vector3, b: Basis, vp: Vector2, tan_half: float) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var inv := b.transposed()
	var aspect := vp.x / maxf(vp.y, 1.0)
	for p in pts:
		var r := inv * (hero.global_position + p - pos)
		if r.z > -0.05:
			return Rect2()
		var sp := Vector2(vp.x * 0.5 * (1.0 + r.x / (-r.z * tan_half * aspect)), vp.y * 0.5 * (1.0 - r.y / (-r.z * tan_half)))
		lo = lo.min(sp)
		hi = hi.max(sp)
	return Rect2(lo, hi - lo)


func _cam_distance() -> float:
	# The same visible width on every phone shape, so characters are the same size.
	var vp := get_viewport().get_visible_rect().size
	# Version 388 (visual review of v383, fix 10): no nearer than on a 9:16 phone. On a wide
	# screen (a tablet, a folding phone) the same width filled less height, so the camera came
	# in until the hero filled a third of the screen; now it shows more of the room instead.
	var aspect := minf(vp.x / maxf(vp.y, 1.0), WIDEST)
	var half_h := atan(tan(deg_to_rad(CAMERA_FOV) * 0.5) * aspect)
	# Version 463 (review of 456, fix 4): on a wide screen (3:4) the hero was small in a big
	# room and lost in piles; up to 10% nearer there (none on 9:16 and taller).
	var wide := clampf((vp.x / maxf(vp.y, 1.0) - WIDEST) / (0.75 - WIDEST), 0.0, 1.0)
	return VIEW_HALF_WIDTH / tan(half_h) * _boss_pull * (1.0 - 0.1 * wide)


const WIN_WALL_GAP := 2.6

func _focus_goal() -> Vector3:
	if hero == null:
		return Vector3.ZERO
	if _intro_focus and is_instance_valid(boss):
		if _intro_wide:   # (Version 366: then pulled back to show the boss and the hero together)
			# (Version 490, review of v489 fix 1: solved, not guessed: the boss's crown under
			# the card's top bar and the hero's feet over its bottom bar; the fixed lerp cut the
			# King's crown and the hero's body)
			return Vector3(lerpf(boss.global_position.x, hero.global_position.x, 0.5) * 0.5, 0, _intro_wide_z)
		return Vector3(boss.global_position.x * 0.5, 0, boss.global_position.z + _intro_near)
	var goal := _room_focus()
	if _zoom_hold > 0.0:
		# (v595, review of 582 fix 7: "the Shield Slam close-up pushes the Knight half off the
		# left edge": a close-up on the hero's own move, a slam at their feet, centres on them;
		# the 0.6 pull to the room's middle is only for a kill somewhere else)
		var on_hero := Vector2(_zoom_point.x - hero.global_position.x, _zoom_point.z - hero.global_position.z).length() < 1.5
		var aim := Vector3(hero.global_position.x if on_hero else _zoom_point.x * 0.6, 0, _zoom_point.z)
		# Dec 17 (Jesse's Boss Rush recording): the boss chest's close-up centred on a hero by
		# a wall, so half the screen was the flat wall and the black outside the room (after
		# the Cinder Colossus and the Star Eater). The win's close-up aims no nearer a wall
		# than WIN_WALL_GAP; _keep_hero still keeps the hero well inside the picture.
		if state == State.VICTORY:
			aim.x = clampf(aim.x, -Room.HALF_W + WIN_WALL_GAP, Room.HALF_W - WIN_WALL_GAP)
			aim.z = clampf(aim.z, -Room.HALF_L + WIN_WALL_GAP, Room.HALF_L - WIN_WALL_GAP)
		goal = goal.lerp(aim, 1.0 if on_hero else 0.7)
		goal = _keep_hero(goal, 1.0 - 0.32 * maxf(_zoom, shake_scale))
	return goal


## Version 219 (review 4 fix 20): moves the camera's aim `goal` sideways just enough that the
## hero stays 18% of the screen inside each edge (v386; 12% before). The width seen at the hero's own screen row
## counts (rows nearer the camera see less), and `near` is the close-up's distance factor.
func _keep_hero(goal: Vector3, near := 1.0) -> Vector3:
	var p := deg_to_rad(CAMERA_PITCH)
	var d := _cam_distance() * near
	var depth := d + (goal.z - hero.global_position.z) * cos(p)
	# (Version 386, review of v383 fix 3: 18% inside each edge, was 12%; a hero by the wall
	# was lost at the screen's edge in close fights.)
	var room := maxf(0.0, VIEW_HALF_WIDTH * near * depth / d * 0.64)
	goal.x = clampf(goal.x, hero.global_position.x - room, hero.global_position.x + room)
	return goal


func _room_focus() -> Vector3:
	# Follow the hero, but never show past the walls: no empty black space at the edges.
	var p := deg_to_rad(CAMERA_PITCH)
	var half_v := deg_to_rad(CAMERA_FOV) * 0.5
	var d := _cam_distance()
	var top := d * (cos(p) - sin(p) / tan(p - half_v))
	# Version 430 (re-review of v428, fix 1, "one framing rule"): the camera used to stack
	# eight rules from eight fixes (v142 to v423), each pushing the problem to another edge of
	# the screen. Now it is worked out in one order, from the HUD's real edges:
	#  1. aim: the hero's feet a little below the middle of the screen (FRAME_AIM),
	#  2. the room: never further toward the near wall than puts that wall at the top of
	#     the button deck (the floor past it would sit behind DASH and the special), never
	#     past the far end as before,
	#  3. leans: toward the farthest skeleton ahead, and toward a boss, so they come in under
	#     the top bar,
	#  4. last, and always winning: the hero's head under the top bar (or the boss bar), the
	#     feet no higher than FRAME_HIGH and no lower than FRAME_LOW, above the buttons.
	var vis := get_viewport().get_visible_rect().size
	var deck := FRAME_DECK
	var head_min := 0.12
	if hud != null and vis.y > 0.0:
		var br: Rect2 = hud.button_rect()
		if br.size != Vector2.ZERO:
			deck = br.position.y / vis.y
		head_min = (hud.fight_top() + 10.0) / vis.y
	var feet_low := minf(FRAME_LOW, deck - FRAME_ABOVE_DECK)
	# Version 501 (review of 499, fix 2): on a wide screen (3:4) the hero's feet stay well
	# above the bottom quarter; at FRAME_LOW the near parapet and a pile in front hid them.
	var wide_k := clampf((vis.x / maxf(vis.y, 1.0) - WIDEST) / (0.75 - WIDEST), 0.0, 1.0) if vis.y > 0.0 else 0.0
	feet_low = minf(feet_low, lerpf(FRAME_LOW, FRAME_WIDE_LOW, wide_k))
	var hz := hero.global_position.z
	var z := _focus_for(hz, 0.0, FRAME_AIM)
	var lo := -Room.HALF_L - 2.5 - top
	var hi := _focus_for(Room.HALF_L + 0.6, 0.0, deck)
	# (a tall phone sees more than the room's length: the near wall stays at the deck and the
	# spare screen goes to the far end, where the tall far wall fills it)
	z = hi if lo > hi else clampf(z, lo, hi)
	# (a lean never takes the hero's feet below FRAME_LEAN_LOW, FRAME_BOSS_LOW with a boss:
	# leaning to the band's bottom kept the hero low on the screen most of the time)
	if _foe_k > 0.0 and not _intro_focus:
		var foe_z := maxf(minf(z, _focus_for(_foe_far, 0.0, head_min + 0.04)), minf(z, _focus_for(hz, 0.0, FRAME_LEAN_LOW)))
		z = lerpf(z, foe_z, _foe_k)
	# (v437, 12-critic review fix 3: the top of the boss's real head, as drawn, well under the
	# boss bar; the old guess, a floor point behind the boss, left the King's eyes and the
	# Pharaoh's crown under the bar)
	var boss_z := INF
	var watched: Array = _bosses if not _bosses.is_empty() or not is_instance_valid(mini_foe) else [mini_foe]
	for b in watched:
		if is_instance_valid(b) and not b.dead:
			boss_z = minf(boss_z, _focus_for((b as Enemy).cam_spot().z, (b as Enemy).head_top(), head_min + BOSS_HEAD_GAP))
	if boss_z != INF and not _intro_focus:
		z = maxf(minf(z, boss_z), minf(z, _focus_for(hz, 0.0, FRAME_BOSS_LOW)))
		# Version 450 (review of 446, fix 4): a boss nearer the camera than the hero (the Lich
		# blinked to the near end, the Colossus chasing up the room) keeps its face above the
		# thumb buttons too: the aim moves toward it, as far as the hero's band below allows.
		for b in watched:
			if is_instance_valid(b) and not b.dead and (b as Enemy).cam_spot().z > hz + 1.0:
				z = maxf(z, _focus_for((b as Enemy).cam_spot().z, (b as Enemy).head_top() * 0.85, deck - 0.08))
	# (a long hall's gate: the camera looks up the hall to it, the hero low on the screen)
	if _gate_k > 0.0 and Room.current != null and Room.is_hall():
		feet_low = lerpf(feet_low, maxf(feet_low, deck - 0.02), _gate_k)
		z = lerpf(z, minf(z, _focus_for(Room.current.gate_z(), 1.0, head_min + GATE_LOOK_Y)), _gate_k)
	# 4. the hero's band, last
	var z_low := _focus_for(hz, 0.0, feet_low)   # (a smaller aim puts the hero lower on the screen)
	var z_high := minf(_focus_for(hz, 0.0, FRAME_HIGH), _focus_for(hz, HERO_HEAD, head_min))
	z = (z_low + z_high) * 0.5 if z_low > z_high else clampf(z, z_low, z_high)
	var vp := get_viewport().get_visible_rect().size
	var seen := VIEW_HALF_WIDTH * maxf(1.0, vp.x / maxf(vp.y, 1.0) / WIDEST)   # (v388: wider on a wide screen)
	var x_room := maxf(0.0, Room.HALF_W + 0.6 - seen)
	# Version 219 (review 4 fix 20): the wall clamp used the width seen at the middle of the
	# screen, but rows nearer the camera see less, so a hero in a near corner sat half off the
	# edge. Keeping the hero in view now wins over hiding the wall.
	# Version 394 (visual review of v388, fix 5): in a boss fight the camera also leans
	# sideways toward the nearest boss, so a big one to the side (the Cinder Colossus by a
	# wall) isn't cut off at the screen's edge; _keep_hero still keeps the hero well inside.
	var x := hero.global_position.x
	var near_boss: Enemy = null
	for b in _bosses:
		if is_instance_valid(b) and not b.dead and (near_boss == null or b.global_position.distance_squared_to(hero.global_position) < near_boss.global_position.distance_squared_to(hero.global_position)):
			near_boss = b
	if near_boss != null and not _intro_focus:
		var k := clampf((_boss_pull - 1.0) / (BOSS_PULL - 1.0), 0.0, 1.0)
		# Version 620 (12-critic review of 609, fix 3: "the Forgemaster drifts half off the
		# left edge mid-fight"; "a camera that keeps the whole boss framed all fight"): the aim
		# is the middle of the span that holds the boss's whole body and the hero, not a fixed
		# lean toward the boss's middle (60% of the way, held 2 m from the hero, left a big boss
		# at the far wall half off the screen); the pull solver then steps back until both fit.
		var hx := hero.global_position.x
		var bx := near_boss.cam_spot().x
		var rb := maxf(maxf(0.9, near_boss.radius * 1.1), near_boss.frame_half)
		var mid := (minf(hx - 1.0, bx - rb) + maxf(hx + 1.0, bx + rb)) * 0.5
		x = lerpf(x, mid, k)
		# (the hero never nearer than about 40% of the way to the screen's edge)
		var lim := VIEW_HALF_WIDTH * _boss_pull * 0.6
		x = clampf(x, hx - lim, hx + lim)
		# (and the walls: what is seen at this pull, not at the plain distance, at most a
		# little over a metre past the wall's line, so stepping back recentres the room)
		x_room = maxf(0.0, Room.HALF_W + 1.2 - seen * _boss_pull)
	elif is_instance_valid(mini_foe) and not mini_foe.dead and not _intro_focus:
		# (the Glutton: a lean towards him, so he is not cut in half at the screen's edge)
		var hx := hero.global_position.x
		x = lerpf(hx, clampf((hx + mini_foe.global_position.x) * 0.5, hx - VIEW_HALF_WIDTH * 0.55, hx + VIEW_HALF_WIDTH * 0.55), 0.85)
	return _keep_hero(Vector3(clampf(x, -x_room, x_room), 0, z))


## Version 430: where the camera's aim must be (along the room) for a point `h` metres up at
## `z` to show `y` of the way down the screen (0 top, 1 bottom). A farther aim (smaller)
## shows the point lower down.
func _focus_for(z: float, h: float, y: float, dmul := 1.0) -> float:
	var lo := z - 40.0
	var hi := z + 40.0
	for i in 28:
		var m := (lo + hi) * 0.5
		if _screen_y(m, z, h, dmul) > y:
			lo = m
		else:
			hi = m
	return (lo + hi) * 0.5


## How far down the screen (0 top, 1 bottom) a point `h` metres up at `z` shows with the
## camera's aim at `focus` (the fight camera, no close-up).
func _screen_y(focus: float, z: float, h: float, dmul := 1.0) -> float:
	var p := deg_to_rad(CAMERA_PITCH)
	var d := _cam_distance() * dmul
	var cam_h := d * sin(p)
	var cam_z := focus + d * cos(p)
	var a := atan2(cam_h - h, cam_z - z)   # below the horizon
	return 0.5 + tan(a - p) / (2.0 * tan(deg_to_rad(CAMERA_FOV) * 0.5))


## Version 441 (rebuild 2): where a world point shows on the screen (0..1 each way) with the
## fight camera aimed at `focus` (no close-up, no shake). Same maths as the camera itself.
func _screen_at(focus: Vector3, at: Vector3) -> Vector2:
	var p := deg_to_rad(CAMERA_PITCH)
	var d := _cam_distance()
	var back := Vector3(0, sin(p), cos(p))
	var up := Vector3(0, cos(p), -sin(p))
	var r := at - (focus + back * d)
	var depth := -r.dot(back)
	if depth < 0.05:
		return Vector2(0.5, -1.0)
	var vp := get_viewport().get_visible_rect().size
	var tv := tan(deg_to_rad(CAMERA_FOV) * 0.5)
	var th := tv * vp.x / maxf(vp.y, 1.0)
	return Vector2(0.5 + r.x / (depth * th * 2.0), 0.5 - r.dot(up) / (depth * tv * 2.0))


## The least step back (BOSS_PULL..BOSS_PULL_MAX) at which every living boss's head is under
## the boss bar (BOSS_HEAD_GAP clear) and inside the screen's sides, framed as _room_focus
## would frame it. The most when none fits.
func _solve_pull() -> float:
	var vis := get_viewport().get_visible_rect().size
	if vis.y <= 0.0 or hero == null:
		return BOSS_PULL
	var want := hud.fight_top() / vis.y + BOSS_HEAD_GAP
	# Version 490 (review of v489, fix 1): the face must also stay above the thumb buttons.
	# The Lich blinked to the near corner while the hero stood at the far end, and the
	# hero's band won, so its face sat behind DASH and METEOR for a third of one fight.
	var deck := FRAME_DECK
	var br: Rect2 = hud.button_rect()
	if br.size != Vector2.ZERO:
		deck = br.position.y / vis.y
	var low := deck - BOSS_DECK_GAP
	var keep := _boss_pull
	var best := BOSS_PULL_MAX
	var pull := BOSS_PULL
	while pull <= BOSS_PULL_MAX + 0.001:
		_boss_pull = pull
		var f := _room_focus()
		var ok := true
		for b in _bosses:
			if not is_instance_valid(b) or b.dead or not b.is_visible_in_tree():
				continue
			var e := b as Enemy
			var s := _screen_at(f, e.global_position + Vector3.UP * e.head_top())
			var eye := _screen_at(f, e.global_position + Vector3.UP * e.head_top() * 0.8)
			if s.y < want or s.x < 0.07 or s.x > 0.93 or eye.y > low:
				ok = false
				break
			# Version 509 (review of 499, fix 10): the whole head on the screen, both sides of it
			# (only its middle was asked for: the phase-2 Colossus by a side wall showed a
			# sliver of its eye stripe while the probe said its face was clear).
			var half := maxf(maxf(0.6, e.radius * 0.75), e.frame_half * 0.8)
			var lx := _screen_at(f, e.global_position + Vector3(-half, e.head_top() * 0.8, 0))
			var rx := _screen_at(f, e.global_position + Vector3(half, e.head_top() * 0.8, 0))
			if lx.x < 0.03 or rx.x > 0.97:
				ok = false
				break
			# Version 620 (fix 3): the whole body, not only the head: both sides of it at the
			# waist and at the feet, and the feet on the screen.
			var body := maxf(maxf(0.7, e.radius * 0.95), e.frame_half)
			var waist := e.head_top() * 0.45
			var ok_body := true
			for at: Vector3 in [Vector3(-body, waist, 0), Vector3(body, waist, 0), Vector3(-body, 0, 0), Vector3(body, 0, 0)]:
				var sp := _screen_at(f, e.global_position + at)
				if sp.x < 0.02 or sp.x > 0.98 or sp.y > 0.985:
					ok_body = false
					break
			if not ok_body:
				ok = false
				break
		if ok:
			best = pull
			break
		pull += 0.03
	_boss_pull = keep
	return best


var _dolly_from := Transform3D.IDENTITY
var _dolly_k := -1.0   # (v616: 0..1 while the camera flies from the room to the doors)
var _dolly_done := Callable()
const DOLLY_TIME := 0.75


func _place_camera() -> void:
	if DoorHall.showing():
		DoorHall.current.pose(_camera)   # v374: the two doors, in the passage beyond the room
		if _dolly_k >= 0.0:
			_dolly_blend()
		return
	var p := deg_to_rad(CAMERA_PITCH)
	_camera.rotation = Vector3(-p, 0, 0)
	var pos := _cam_focus + Vector3(0, sin(p), cos(p)) * _cam_distance() * (1.0 - 0.32 * _zoom)
	if _walk != null and is_instance_valid(_walk):   # (the tavern through the hero's eyes)
		_camera.global_transform = _walk.pose()
		_camera.fov = TavernWalk.lens(get_viewport().get_visible_rect().size)
		return
	if _lobby > 0.0:
		# The title screen's lobby: lower and in close, the hero filling the space between
		# the words at the top and the buttons at the bottom.
		var lp := deg_to_rad(_lobby_pitch())
		var lpos := _lobby_camera_position(lp)
		# (the Bone Tavern: the camera holds still while the hero walks to a door or up out of
		# the crypt, so the room's signs stay over their buttons)
		if _tavern != null:
			if _tavern_walking and _tavern_cam != Vector3.INF:
				lpos = _tavern_cam
			elif _tavern_cam != Vector3.INF and _tavern_cam.distance_to(lpos) < 3.0:
				# (19zb: a hero swapped in the room framed for a few frames before their pose
				# settled, and the whole room jumped: the camera glides to its place instead)
				_tavern_cam = _tavern_cam.lerp(lpos, minf(1.0, get_process_delta_time() * 5.0))
				lpos = _tavern_cam
			else:
				_tavern_cam = lpos
		pos = pos.lerp(lpos, _lobby)
		_camera.rotation = Vector3(-lerpf(p, lp, _lobby), 0, 0)
		if _tavern != null:
			_view_k = move_toward(_view_k, 1.0 if _tavern_view != "" else 0.0, get_process_delta_time() * (1.6 if _view_side in ["bar", "feats"] else 1.9))
			_tavern.turned = _view_k
			_view_glide = move_toward(_view_glide, 0.0, get_process_delta_time() * 2.6)
			if _view_k > 0.0:
				var k := smoothstep(0.0, 1.0, _view_k)
				var vp := get_viewport().get_visible_rect().size
				_view_at = _tavern.view_pose(_view_side, vp.x / maxf(vp.y, 1.0))
				if _view_glide > 0.0:
					_view_at = _view_at.interpolate_with(_view_was, smoothstep(0.0, 1.0, _view_glide))
				var t := Transform3D(Basis.from_euler(_camera.rotation), pos).interpolate_with(_view_at, k)
				if BoneTavern.is_close(_view_side):
					t.origin.y += sin(PI * k) * 0.8   # (over the hero's head, not through it)
				_camera.global_transform = t
				_camera.fov = lerpf(CAMERA_FOV, BoneTavern.VIEW_FOV, k)
				return
			_camera.fov = CAMERA_FOV
	if _shake > 0.001:
		pos += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
	_camera.global_position = pos


func _snap_camera() -> void:
	_cam_focus = _focus_goal()
	_place_camera()


## Version 616 (fix 2): the fly from the room to the hall. The camera leaves where it was
## over the room, eases forward over the far wall and down the passage, turning from looking
## down at the floor to looking ahead at the doors, and lands on the hall's own pose.
func _dolly_blend() -> void:
	var to := _camera.global_transform
	var k := clampf(_dolly_k, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var p0 := _dolly_from.origin
	var p2 := to.origin
	var p1 := Vector3(lerpf(p0.x, p2.x, 0.5), lerpf(p0.y, p2.y, 0.3) + 1.5, -Room.HALF_L - 3.0)
	var pos := p0.lerp(p1, e).lerp(p1.lerp(p2, e), e)
	var q0 := _dolly_from.basis.get_rotation_quaternion()
	var q1 := to.basis.get_rotation_quaternion()
	_camera.global_transform = Transform3D(Basis(q0.slerp(q1, e)), pos)


## Version 305 (Supercell review fix 2): in a boss fight the camera stands 12% further back,
## so the boss, the hero and the warnings fit together under the top bars (eased in and out).
const BOSS_PULL := 1.12
## v437 (12-critic review fix 3): how far under the boss bar the top of the boss's head stays
## (a share of the screen: about 140 pixels on a 1920 phone), and how far back the camera may
## step, past BOSS_PULL, when the boss and the hero won't both fit (a tall boss at the far end).
const BOSS_HEAD_GAP := 0.075
const BOSS_DECK_GAP := 0.03   # (v490: the boss's eyes stay this far above the buttons' top)
const BOSS_PULL_MAX := 1.8   # (v441: was 1.34; the Lich far off and the hero near both fit. v490: was 1.55, the Lich 11 m up the room left its face under the bar)
## v441: set when a boss entrance ends: the fight's framing starts at once, not eased into.
var _snap_pull := false
var _boss_pull_goal := BOSS_PULL
## Version 394: how far the camera leans sideways toward the boss (0 none, 1 centred on it).
# (v620: was BOSS_SIDE_LEAN := 0.6   # (v405: was 0.45), the lean is the middle of boss and hero now)
# (v620: was BOSS_LEAN_HERO := 0.5   # (v405: was 0.4; the Skeleton King by a side wall was half off), the lean is the middle of boss and hero now)
var _boss_pull := 1.0
## Version 368: the farthest skeleton ahead of the hero (its head), followed slowly, and how
## much the camera leans toward it (see _room_focus).
const FOE_HEAD := 1.5
var _foe_far := 0.0
var _foe_k := 0.0


## Where the head of the farthest living skeleton ahead of the hero is (INF: none).
## Round-2 review fix 6: the camera's step back in a run (RUN_PULL, about 8% more room on
## every side), and up to CROWD_PULL more while CROWD_FROM to CROWD_FULL skeletons stand
## within CROWD_NEAR m of the hero. Out over about a second, back in over about three.
## (Round-3 review fix 4, 40 critics on build 791: "the camera still sits close; the top of the
## room hides under the bars": 1.12, was 1.08.)
const RUN_PULL := 1.12
## Dec 25 2026 (LongFloor): how much further back the camera stands in a wide court and while
## it shows a long hall's gate (as the hall begins, and as the gate opens), and how far under
## the top bar the gate is then.
const COURT_PULL := 0.07
const GATE_PULL := 0.16
const GIANT_PULL := 0.15     # (Bone Feast: while the hero is a giant)
const GATE_LOOK_Y := 0.15
var _gate_look := 0.0   # seconds left
var _gate_k := 0.0
const CROWD_PULL := 0.1
const CROWD_NEAR := 6.0
const CROWD_FROM := 2
const CROWD_FULL := 6
const CROWD_OUT := 1.0
const CROWD_IN := 0.35
const CROWD_WIDE_CUT := 0.4
var _crowd_k := 0.0

## 0..1: how much of a pack is round the hero now.
func _crowd_goal() -> float:
	if state != State.PLAYING or hero == null:
		return _crowd_k if state == State.PAUSED or state == State.UPGRADE else 0.0
	var n := 0
	var hp := hero.global_position
	for a in Actor.all:
		var e := a as Enemy
		if e == null or e.dead or e.is_boss or not e.is_visible_in_tree():
			continue
		if Vector2(e.global_position.x - hp.x, e.global_position.z - hp.z).length_squared() < CROWD_NEAR * CROWD_NEAR:
			n += 1
	return clampf(float(n - CROWD_FROM) / float(CROWD_FULL - CROWD_FROM), 0.0, 1.0)


func _far_foe_z() -> float:
	var far := INF
	for a in Actor.all:
		var e := a as Enemy
		if e == null or e.dead or e.is_boss or not e.is_visible_in_tree():
			continue
		if e.global_position.z < hero.global_position.z:
			far = minf(far, e.global_position.z - FOE_HEAD)
	return far


## Version 603 (12-critic review of 598, fix 5: "in boss rooms the camera pulls back and the
## hero shrinks to a hat-sized disc, a quarter of the boss's width"): while a boss fight holds
## the camera back, the hero is drawn bigger by as much as the camera stepped back, up to
## HERO_BOSS_MAX, so they keep about the size they have from the camera's own height. Only the
## drawing grows: their reach, their body for hits and their ring stay as they are.
const HERO_BOSS_FROM := 1.2    # (the pull at which the hero starts to grow)
const HERO_BOSS_MAX := 1.32
var _hero_grow := 1.0

func _hero_boss_size(real_delta: float) -> void:
	if hero == null or not is_instance_valid(hero.visual):
		return
	var want := 1.0
	if (state == State.PLAYING or state == State.TRANSITION or state == State.PAUSED) and boss_fight_on():
		want = clampf(_boss_pull / HERO_BOSS_FROM, 1.0, HERO_BOSS_MAX)
	if absf(want - _hero_grow) < 0.002 and is_equal_approx(hero.visual.scale.x, _hero_grow * FeastPlate.k):
		return
	_hero_grow = lerpf(_hero_grow, want, 1.0 - exp(-3.0 * real_delta)) if absf(want - _hero_grow) >= 0.002 else want
	hero.visual.scale = Vector3.ONE * _hero_grow * FeastPlate.k   # (Bone Feast: a giant)


func _update_camera(real_delta: float) -> void:
	var pull_goal := 1.0
	# Version 599 (12-critic review of 598, fix 1: "the Cinder Colossus opens its fight with
	# its head under the boss bar"): the entrance ends in TRANSITION, and the snap there took
	# the plain pull (1.0), so the first frames of play eased out from too close. The fight's
	# own pull is solved from the moment the entrance's close-up lets go.
	if (state == State.PLAYING or (state == State.TRANSITION and not _intro_focus)) and boss_fight_on():
		# (v437, fix 3: the camera looks where the boss's head is drawn; if it is still under
		# the bar, as the hero's band won, it steps back a little more, slowly, and comes back
		# once the head is well clear)
		# Version 441 (road to 9.5, rebuild 2: one camera director): the step back is solved
		# each frame (the least pull that shows every boss's head under the boss bar and on
		# the screen, with the hero in their band), not felt for slowly from the last frame:
		# the slow feel left the King's and the Lich's faces under the bar for the first
		# seconds of the fight, and the Lich off the screen.
		if hud != null and not _intro_focus:
			_boss_pull_goal = _solve_pull()
		pull_goal = _boss_pull_goal
	else:
		_boss_pull_goal = BOSS_PULL
		if state != State.TITLE:
			# Round-2 review fix 6 ("the camera sits close; a pack round you fills the
			# screen"): in a run the camera stands a little further back, and steps back more
			# while a pack closes round the hero, slowly, so it never pumps.
			var cg := _crowd_goal()
			_crowd_k = move_toward(_crowd_k, cg, real_delta * (CROWD_OUT if cg > _crowd_k else CROWD_IN))
			# (on a wide screen, a tablet or an open Fold, the hero is already smaller in a
			# bigger view: there it steps back a little less)
			var vs := get_viewport().get_visible_rect().size
			var wide := clampf((vs.x / maxf(vs.y, 1.0) - WIDEST) / (0.75 - WIDEST), 0.0, 1.0)
			pull_goal = 1.0 + (RUN_PULL - 1.0 + CROWD_PULL * _crowd_k) * (1.0 - CROWD_WIDE_CUT * wide)
			# (a wide court is seen from a little further back; so is a long hall's gate)
			if Room.cols > Layouts.COLUMNS:
				pull_goal += COURT_PULL * (1.0 - wide)
			pull_goal += GATE_PULL * _gate_k
			if FeastPlate.giant():
				pull_goal += GIANT_PULL
			elif HuntHorn.hunting():
				pull_goal += HuntHorn.PULL
		else:
			_crowd_k = 0.0
	# (out quickly, so a face never waits under the bar; back in slowly, so it doesn't pump)
	_boss_pull = lerpf(_boss_pull, pull_goal, 1.0 - exp(-(7.0 if pull_goal > _boss_pull else 1.2) * real_delta))
	if _snap_pull:
		_snap_pull = false
		_boss_pull = pull_goal
		_cam_focus = _focus_goal()
	_hero_boss_size(real_delta)
	var lobby := state == State.TITLE and hud.title_visible() and hero != null
	_tavern_update()
	_lobby = lerpf(_lobby, 1.0 if lobby else 0.0, 1.0 - exp(-5.0 * real_delta))
	if _lobby < 0.002:
		_lobby = 0.0
	var was_lobby := _lobby_on
	_lobby_on = _lobby > 0.0
	# (Dec 23 2026: the title's spotlights go out as the run's own lights come on. They faded
	# for the run's first 1.2 s, and a scene with a spotlight needs programs of its own: the
	# whole first room was made ready twice, in the first seconds of every run.)
	_lobby_light.visible = _lobby_on and state == State.TITLE and not Warmup.busy
	_lobby_key.visible = _lobby_light.visible
	if _lobby_on:
		# Version 367 (visual review of 366, fix 1): the hero on the title was lit by the
		# room's moon, the lobby lamp and its own lantern at once, and a silver Knight came out
		# flat white. The lamp is the light there now: the moon dims under it, the lamp is softer.
		_lobby_light.light_energy = LOBBY_LAMP * _lobby
		_lobby_light.global_position = hero.global_position + Vector3(0, 6.5, 0.4)
		_lobby_key.light_energy = _lk("KEY", LOBBY_KEY) * _lobby
		_lobby_key.global_position = hero.global_position + Vector3(-1.6, 3.4, 5.2)
		_lobby_key.look_at(hero.global_position + Vector3(0, 1.0, 0))
		_lobby_looming(true)
		_lobby_glamour(_lobby if state == State.TITLE else 0.0)
		if _moon:
			_moon.light_energy = _moon_energy * lerpf(1.0, LOBBY_MOON, _lobby)
	elif was_lobby and _moon:
		_moon.light_energy = _moon_energy
	if not _lobby_on and _lobby_boss != null:
		_lobby_looming(false)
	if not _lobby_on and _lobby_edge != null and _lobby_edge.visible:
		_lobby_glamour(0.0)
	if state != State.TITLE or Warmup.busy:
		# (Dec 25 2026: no type here. The warm-up's clean-up takes the ones made while it ran, and a
		# freed one in a typed list wrote two errors to the phone's log every frame of every run.)
		for l in [_lobby_kface, _lobby_kback, _lobby_hrim, _lobby_pool, _lobby_edge]:
			if is_instance_valid(l):
				l.visible = false
	if lobby:
		# (v410: a three-quarter turn, not straight on: the hero reads as a figure, not a badge)
		# (v548, review of 539 fix 6, "the hero faces the camera without reacting"): with the
		# King on the title the hero turns three-quarters toward him, into the face-off.
		var king_up := _lobby_boss != null and _lobby_boss.visible
		var turn := _lobby_back() if king_up else LOBBY_TURN
		if not _tavern_walking and _walk == null:
			if _tavern != null:
				turn += _tavern_fidget(real_delta)
			hero.rotation.y = lerp_angle(hero.rotation.y, PI + turn, 1.0 - exp(-6.0 * real_delta))   # turned to face us
		# Version 557 (review of 552, fix 3): and on guard against him, in their own stance.
		if is_instance_valid(hero.visual) and hero.visual.has_method("set_guard"):
			hero.visual.set_guard(str(LOBBY_GUARD.get(hero.hero_id, "")) if king_up else "")
		_lobby_hero_pose(king_up)
		_lobby_chin_lift(_lobby if king_up and _lobby_back() < 1.5 else 0.0)   # (v658: no chin to lift with their back to us)
		_lobby_spot()
	elif hero != null and is_instance_valid(hero.visual) and hero.visual.has_method("set_guard"):
		hero.visual.set_guard("")
		_lobby_hero_pose(false)
		_lobby_chin_lift(0.0)
		hud.title_spot(Vector2(0.5, 0.5), Vector2(0.3, 0.2), 0.0)
	# Version 382 (visual review of 375, fix 7): on the title the hero is seen up close from
	# the front, where the run's bright edge glow (added light) washed a silver Knight milky
	# and the bright cyan "this is you" line read as a sticker's cut edge. Both belong to the
	# run camera: in the lobby the glow is a quarter as strong and the line is the dark ink.
	if hero != null and is_instance_valid(hero.visual):
		var rim_k := lerpf(1.0, LOBBY_RIM, clampf(_lobby, 0.0, 1.0))
		if absf(rim_k - _lobby_rim) > 0.01 or (rim_k == 1.0 and _lobby_rim != 1.0):
			_lobby_rim = rim_k
			hero.visual.rim_boost(rim_k)
		hero.visual.set_run_marks(_lobby < 0.5)
	_zoom_hold -= real_delta
	# The close-up punch follows the Screen shake setting (the boss intro's camera move doesn't).
	if _intro_wide and _intro_focus:
		_solve_intro_wide()   # (each frame: the boss is still finishing its rise when the card shows)
	_wide_hold -= real_delta
	if _zoom_hold <= 0.0 or state != State.VICTORY:
		_push_in = 0.0
	var zoom_goal := shake_scale * (1.0 + _push_in) if _zoom_hold > 0.0 else ((_intro_wide_zoom if _intro_wide else _intro_near_zoom) if _intro_focus else (-_wide_amt if _wide_hold > 0.0 else 0.0))
	# (v490: the boss card's wide shot pulls out as fast as the card slides in, so the crown
	# and the hero are framed by the time the name shows)
	_zoom = lerpf(_zoom, zoom_goal, 1.0 - exp(-(10.0 if zoom_goal > _zoom or _intro_wide or _wide_hold > 0.0 else 4.0) * real_delta))
	var foe := _far_foe_z() if state == State.PLAYING and hero != null else INF
	if foe != INF:
		_foe_far = foe if _foe_k <= 0.0 else lerpf(_foe_far, foe, 1.0 - exp(-2.5 * real_delta))
	_foe_k = move_toward(_foe_k, 1.0 if foe != INF else 0.0, real_delta * 1.2)
	_gate_look -= real_delta
	_gate_k = move_toward(_gate_k, 1.0 if _gate_look > 0.0 else 0.0, real_delta * (5.0 if _gate_look > 0.0 else 1.6))
	_cam_focus = _cam_focus.lerp(_focus_goal(), 1.0 - exp(-8.0 * real_delta))
	_shake = move_toward(_shake, 0.0, real_delta * 2.5)
	if _dolly_k >= 0.0:
		_dolly_k += real_delta / DOLLY_TIME
		if _dolly_k >= 1.0 or not DoorHall.showing():
			_dolly_k = -1.0
			var done := _dolly_done
			_dolly_done = Callable()
			if done.is_valid():
				done.call()
	_place_camera()


## Version 612 (12-critic review of 609, fix 1: "the camera punch pushes the knives out of
## frame"; "the impact with the camera pulled back to show the whole radius"): for `seconds`
## of real time the camera eases back by `amount` (0.3 = about a third further), quickly,
## then settles in again.
var _wide_hold := 0.0
var _wide_amt := 0.0

func camera_wide(seconds: float, amount := 0.3) -> void:
	if state != State.PLAYING or hero == null:
		return
	_wide_hold = maxf(_wide_hold, seconds)
	_wide_amt = amount


## v612: time runs at `time_scale` for `seconds` of real time (a special's wind-up), unless
## a deeper pause is already running.
func slow_beat(time_scale: float, seconds: float) -> void:
	if state != State.PLAYING:
		return
	if _hit_stop_left > seconds and GameClock.wanted() <= time_scale:
		return
	Engine.time_scale = time_scale
	_hit_stop_left = maxf(_hit_stop_left, seconds)


## Version 604 (review of 598, fix 6: "a camera punch on every special's impact"): the camera
## pushes in on `pos` for `seconds` of real time and eases back (the kill close-up's move,
## without its slow motion). Follows the Screen shake setting, like the close-up.
func camera_punch(pos: Vector3, seconds := 0.16) -> void:
	if state != State.PLAYING or hero == null:
		return
	_zoom_point = pos
	_zoom_hold = maxf(_zoom_hold, seconds)


## Slow motion and a close-up on the last kill of a room. Time runs at `time_scale`
## for `seconds` of real time.
## Version 663 (re-review of 662: the flight read "Foes hit 25% harder +40% coins", and "An
## elite waits. Then a rare pick" ended without a stop): a door card's two lines as one line,
## a second fact kept apart by a dot, two sentences both closed.
static func flight_line(text: String) -> String:
	var parts := text.split("\n", false)
	if parts.is_empty():
		return ""
	var line := str(parts[0])
	for i in range(1, parts.size()):
		var p := str(parts[i])
		line += ("  ·  " if p.begins_with("+") else " ") + p
	if line.contains(". ") and not line.ends_with("."):
		line += "."
	return line


## `close_up` false: no push-in (v663: the Shield Slam pulls back instead, so the pack it
## throws stays in the picture).
func finisher(pos: Vector3, time_scale: float, seconds: float, col := Color(1, 0.85, 0.5), flash := 0.35, close_up := true) -> void:
	Engine.time_scale = time_scale
	_hit_stop_left = maxf(_hit_stop_left, seconds)
	if close_up:
		_zoom_point = pos
		_zoom_hold = seconds + 0.25
	Fx.shockwave(pos, col)
	hud.flash(Color(1, 0.85, 0.6), flash * 0.5)   # version 213: half as strong, warm (it hid the hero)
	Sfx.play("slam", 0.8)
	shake(0.35)


## Grave Dash landed: a short slow-motion beat, a callout and a bone crack.
## `big`: the full slow-motion (shots, lunges, blasts, bosses); a lighter one for an elite's swipe.
func perfect_dodge(pos: Vector3, big := true) -> void:
	Engine.time_scale = 0.3 if big else 0.55
	_hit_stop_left = maxf(_hit_stop_left, 0.4 if big else 0.18)
	Fx.shockwave(pos, Color(0.6, 0.95, 1.0), 2.5 if big else 1.6)
	hud.flash(Color(0.7, 0.95, 1.0), 0.25 if big else 0.12)
	hud.callout_at_hero("PERFECT!")
	Sfx.play("crack", 0.9)
	shake(0.2)
	report_event("perfect")
	# A perfect dodge feeds the chain and resets its timer.
	if chain_unlocked():
		var before := chain
		var step := (0.5 if big else 0.25) + (Upgrades.num("chain_step") * int(hero.perks.get("chain_step", 0)) if hero else 0.0)   # Chain Step (round-2 fix 5)
		chain = minf(chain_max(), chain + step)
		_combo_left = chain_time()
		hud.show_chain(chain)
		_chain_grew(before)
		if before < chain_max() and chain >= chain_max():
			Sfx.play("vo_combo", 0.8)
		if not _rep.is_empty():
			_rep.best_chain = maxf(_rep.best_chain, chain)
			_rep.room_chain = maxf(_rep.room_chain, chain)
	if _perfect_total < 0:
		_perfect_total = int(_load_save().get_value("stats", "perfect_total", 0))
	_perfect_total += 1   # saved with the coins (_save_coins), not on every dodge
	if not bench:
		Today.add("perfect")   # (bug-fix pass Dec 1: a skill goal)


## The DASH button dashes the way you're moving (or were moving a moment ago, before the
## thumb left the stick to tap it). Standing still, it dashes the way you last moved, or
## (after a while) straight back from the skeleton you're shooting. It used to go the way
## the hero faced, which while shooting is right into that skeleton.
func _dash_from_button() -> void:
	if hero == null:
		return
	var m := hud.joystick + keyboard_move()
	var since := Time.get_ticks_msec() - hud.last_move_ms
	if m.length() <= 0.2 and since < 2000 and hud.last_move.length() > 0.2:
		m = hud.last_move
	if m.length() > 0.2:
		hero.dash(Vector3(m.x, 0, m.y))
	else:
		# Shooting, the hero faces its target: dash away from it. Otherwise the way it faces.
		var back := is_instance_valid(hero._target) and alive_enemies > 0
		hero.dash(hero.global_transform.basis.z * (1.0 if back else -1.0))


## Dash lessons: until you've pulled off a few perfect dodges, a shot about to hit you
## freezes time for a moment and the game tells you to dash through it.
var _lesson_left := 0.0
var _lessons_this_run := 0
var _perfect_total := -1
var _save_fell_back := false


func dash_lesson_active() -> bool:
	return _lesson_left > 0.0


func _update_dash_lesson(real_delta: float) -> void:
	if _lesson_left > 0.0:
		_lesson_left -= real_delta
		if _lesson_left <= 0.0 or state != State.PLAYING or hero == null or hero.is_dashing():
			_end_dash_lesson()
		return
	if state != State.PLAYING or hero == null or not hero.dash_ready() or _lessons_this_run >= 1 or _hit_stop_left > 0.0 or not dash_unlocked():
		return
	# (v471, review of 469 fix 2: the dash lesson is for the first floors. On floor 8 its tip
	# covered the room's own danger line, "HUSHED! STEP OUT!")
	# (v558, review of 552 fix 4: floor 1 only; a dash lesson still up in wave 2 of floor 2
	# stacked on the wave call, the chain chip and the damage numbers)
	if floor_num > 1 or hud.danger_caption_up():
		return
	if _perfect_total < 0:
		_perfect_total = int(_load_save().get_value("stats", "perfect_total", 0))
	if _perfect_total >= 3:
		return
	for p in Projectile.danger:
		if is_instance_valid(p) and p.time_to_hit(hero.global_position, hero.radius + 0.15) < 0.5:
			_lessons_this_run += 1
			_lesson_left = 1.8
			Engine.time_scale = 0.12
			# Version 219 (review 4 fix 15): no "DASH THROUGH IT!" callout any more. With the
			# NEW: DASH card and this tip it made three messages at once.
			# Version 217 (review 3 fix #9): the how-to line in the tip slot at the top. The
			# bottom hint box (moved up in v216) sat on the hero mid-room, over the very dodge
			# it teaches.
			hud.tip("Flick to dash, or tap DASH!", 2.5)
			return


## Version 149 (difficulty review, fix 2): 9 of 23 floor-1 deaths dashed once or never.
## Four hits in one room without a single dash makes the DASH button pulse with a short
## reminder. Once a run at most, and never again after DASH_NUDGES runs that showed it.
const DASH_NUDGE_HITS := 4
const DASH_NUDGES := 3
const DASH_NUDGE_TIME := 4.0
var _room_dashes := 0
var _nudged_run := false
var _nudge_left := 0.0
const TUTORIAL_DASH_PULSE := 8.0   # version 169: the DASH button pulses as the dash room starts


func dash_nudge_active() -> bool:
	return _nudge_left > 0.0


## Round-6 next fix 2a ("teach me to dash by making me do it once, not just telling me"; a new
## player on a Galaxy S24+ made 0 dashes and 0 specials in a 46 s run): the tutorial's dash
## room ends only after one dash. If its last skeleton falls first, a pink mark fills under the
## hero, again and again, with the DASH button pulsing, until they dash out of one (after
## DRILL_MARKS marks the door opens anyway, and a mark never takes the last of their health).
const DRILL_EVERY := 2.4
const DRILL_R := 1.7
const DRILL_FILL := 1.5
const DRILL_HIT := 4.0
const DRILL_MARKS := 5   # (a player who never dashes is let go after this many marks)
var _drill_on := false
var _drill_t := 0.0
var _drill_at := Vector3.ZERO
var _drill_mark: Telegraph = null
var _drill_hits := 0
var _drill_room := -1   # (one lesson a room)


func _dash_drill_needed() -> bool:
	return ftue_room() == 2 and not _in_boss_room() and int(_rep.get("dash", 0)) <= _room_dashes \
			and _drill_room != _room_serial and hero != null and not hero.dead and state == State.PLAYING


func _start_dash_drill(at: Vector3) -> void:
	_drill_on = true
	_drill_at = at
	_drill_t = 0.8
	_drill_hits = 0
	_drill_room = _room_serial
	_clear_enemy_attacks()
	_nudge_left = 1.0
	hud.tip("One last lesson: DASH out of the pink mark!", 5.0, 0.3, false, "hero")
	print("[teach] dash drill: the dash room was won without a dash")


func _end_dash_drill() -> void:
	_drill_on = false
	if _drill_mark != null and is_instance_valid(_drill_mark):
		_drill_mark.cancel()
	_drill_mark = null


func _tick_dash_drill(delta: float) -> void:
	if not _drill_on or state != State.PLAYING or hero == null or hero.dead:
		return
	if int(_rep.get("dash", 0)) > _room_dashes:
		var at := _drill_at
		_end_dash_drill()
		_nudge_left = 0.0
		hud.tip("That's a dash! Dash just as a mark fills in for a PERFECT.", 3.5, 0.2, false, "hero")
		print("[teach] dash drill: dashed")
		get_tree().create_timer(0.9, false, false, true).timeout.connect(_drill_done.bind(_room_serial, at))
		return
	_nudge_left = maxf(_nudge_left, 0.5)   # (the DASH button keeps pulsing)
	_drill_t -= delta
	if _drill_t <= 0.0 and (_drill_mark == null or not is_instance_valid(_drill_mark)):
		_drill_t = DRILL_EVERY
		var p := hero.global_position
		_drill_mark = Telegraph.circle(p, DRILL_R, DRILL_FILL, _drill_land.bind(p))


func _drill_land(p: Vector3) -> void:
	_drill_mark = null
	if not _drill_on or hero == null or hero.dead:
		return
	Fx.dust(p, 12)
	var d := hero.global_position - p
	d.y = 0.0
	# (a lesson never kills: the mark only stings while there is health to spare)
	if d.length() < DRILL_R + hero.radius * 0.5 and hero.health > DRILL_HIT * 3.0:
		hit_source = "Tutorial mark"
		hero.take_damage(DRILL_HIT, d.normalized(), 2.0)
		hit_source = ""
	_drill_hits += 1
	if _drill_hits >= DRILL_MARKS:
		# (no one is kept in a room: after a few marks the door opens anyway)
		var at := _drill_at
		_end_dash_drill()
		_nudge_left = 0.0
		hud.tip("Tap DASH any time to leap out of danger.", 3.5, 0.2, false, "hero")
		print("[teach] dash drill: let go without a dash")
		get_tree().create_timer(0.9, false, false, true).timeout.connect(_drill_done.bind(_room_serial, at))


func _drill_done(serial: int, at: Vector3) -> void:
	if serial == _room_serial and state == State.PLAYING:
		_finish_room(at)


## Round-6 next fix 2a: in the first runs a full special that waits unused for
## SPECIAL_NUDGE_WAIT seconds of fighting makes its button pulse hard, with a short tip.
## Once a run, for SPECIAL_NUDGES runs after the tutorial (and in the tutorial itself).
const SPECIAL_NUDGE_WAIT := 6.0
const SPECIAL_NUDGES := 3
const SPECIAL_NUDGE_TIME := 5.0
var _special_idle := 0.0
var _special_nudged_run := false
var _special_nudge_left := 0.0


func special_nudge_active() -> bool:
	return _special_nudge_left > 0.0


func _special_nudge_check(delta: float) -> void:
	if _special_nudge_left > 0.0:
		_special_nudge_left = 0.0 if hero == null or not hero.special_ready() else _special_nudge_left - delta
	if _special_nudged_run or hero == null or hero.dead or state != State.PLAYING or not special_unlocked() \
			or not hero.special_ready() or alive_enemies <= 0 or floor_num > 2 or (boss_fight_on() and not first_run):
		_special_idle = 0.0
		return
	_special_idle += delta
	if _special_idle < SPECIAL_NUDGE_WAIT:
		return
	_special_nudged_run = true
	if not first_run:
		var cfg := _load_save()
		var shown := int(cfg.get_value("tips", "special_nudges", 0))
		if shown >= SPECIAL_NUDGES:
			return
		cfg.set_value("tips", "special_nudges", shown + 1)
		write_save(cfg)
	_special_nudge_left = SPECIAL_NUDGE_TIME
	hud.tip("Special ready! Tap the big button.", 3.0, 0.0, false, "hero")
	print("[teach] special nudge")


func _dash_nudge_check() -> void:
	if _nudged_run or first_run or hero == null or hero.dead or not dash_unlocked() or state != State.PLAYING:
		return
	if floor_num > 4 or boss_fight_on():
		return   # (v465, review of 456 fix 6: deep in the game the dash is known; no tip over the fight; v505: never in a boss fight)
	if int(_rep.hits) - _room_hits < DASH_NUDGE_HITS or int(_rep.dash) > _room_dashes:
		return
	_nudged_run = true
	var cfg := _load_save()
	var shown := int(cfg.get_value("tips", "dash_nudges", 0))
	if shown >= DASH_NUDGES:
		return
	cfg.set_value("tips", "dash_nudges", shown + 1)
	write_save(cfg)
	_nudge_left = DASH_NUDGE_TIME
	hud.tip("DASH: tap it. You can't be hit mid-dash!", DASH_NUDGE_TIME, 0.0, false, "hero")


func _end_dash_lesson() -> void:
	_lesson_left = 0.0
	hud.show_hint("")
	if _hit_stop_left <= 0.0:
		Engine.time_scale = 1.0


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * shake_scale)


## Each floor's light (floors.gd): its own colours, made brighter and a little warmer so
## the arena reads like a lit stage. The sun is the strong light, so characters keep their
## shadows and shape.
const SUN_WARM := Color(1.0, 0.86, 0.68)


## Archero 2 review fix 2 ("brighter dark floors"): the darkest places get more soft light,
## so the skeletons' dark edges and the floor between them read. Round-2 review fix 4: the
## critics still found floors 4, 7 and 10 dark, so those three get more again, and a brighter
## key light too. Place: [soft light x, key light x].
const PLACE_LIFT := {"Drowned Vault": [1.2, 1.0], "Whispering Library": [1.2, 1.0],
	"Clockwork Foundry": [1.2, 1.0], "Starfall Abyss": [1.7, 1.3],
	"Glowcap Grotto": [1.5, 1.2], "Amethyst Mine": [1.45, 1.15]}


func _light_room(look: Dictionary) -> void:
	var light: Array = look.get("light", [1.0, 0.5, 0.0, 0.0])
	var amb: Color = look.ambient
	var lum := amb.get_luminance()
	_env.ambient_light_color = amb.lerp(Color(lum * 1.15, lum, lum * 0.85), light[3])
	var lift: Array = PLACE_LIFT.get(str(look.get("name", "")), [1.0, 1.0])
	_env.ambient_light_energy = light[0] * float(lift[0])
	_env.fog_light_color = look.fog
	_env.background_color = look.background
	_moon.light_color = (look.moon as Color).lerp(SUN_WARM, light[2])
	_moon.light_energy = light[1] * float(lift[1])
	_moon_energy = light[1] * float(lift[1])
	if _eclipse_tw:
		_eclipse_tw.kill()   # v218: a half-done Eclipse never re-dims the new room
	_eclipse_k = 0.0
	_eclipse_eff = 0.0


## Specials fill the screen with bright bolts and shockwaves; for a moment the bloom is
## turned down so the hero doesn't vanish in a white blur.
const GLOW := 0.6
const GLOW_CALM := 0.25
var _glow_calm_left := 0.0


func calm_glow(seconds: float) -> void:
	_glow_calm_left = maxf(_glow_calm_left, seconds)


func _update_glow(delta: float) -> void:
	if _env == null or not _env.glow_enabled:
		return
	_glow_calm_left -= delta
	var target := GLOW_CALM if _glow_calm_left > 0.0 else GLOW
	_env.glow_intensity = move_toward(_env.glow_intensity, target, delta * (3.0 if target < _env.glow_intensity else 0.6))


## A tiny freeze when something is hit hard. Small touches like this make combat feel good.
func hit_stop(seconds: float) -> void:
	if state != State.PLAYING:
		return
	# A longer slow motion is already running (a PERFECT: 30% speed for 0.4 s). Keep it: a kill
	# inside it used to drop the rest of it to 5%, a near freeze (audit fix 1).
	if _hit_stop_left > seconds and GameClock.wanted() > 0.05:
		return
	Engine.time_scale = 0.05
	_hit_stop_left = maxf(_hit_stop_left, seconds)


# ---------------------------------------------------------------- run flow

## Rooms are dealt like cards: one played this run doesn't come back until its pile
## runs out (after floor 5), so the first five floors never repeat a room.
## Each entry is "<pile>:<index>", for example "1:4" for the fifth medium room.
var _seen_rooms: Array = []


## Fix 4 (Dec 19, "every floor of a place lays its rooms out in the same order"): the order
## of a floor's room plans (Room.plan_for) is shuffled by this, new each run and floor; the
## same for everyone in the Daily, the Weekly and the Race. 0 = the old fixed order.
var _plan_seed := 0

func _build_run() -> void:
	_run.clear()
	_run_ids.clear()
	if first_run:
		_plan_seed = 0
	elif daily or race or weekly:
		_plan_seed = Curses.daily_rng(300 + floor_num, _daily_date).randi() | 1
	else:
		_plan_seed = randi() | 1
	if event == "hunt":
		floor_num = int(Events.tiers()[event_tier - 1].floor)
		_run.append(Layouts.BOSS)
		_run_ids.append("Boss")
		return
	if rush:
		if not _rush_order.is_empty():
			floor_num = int(_rush_order[mini(_rush_beaten, _rush_order.size() - 1)])   # the day's next boss
		_run.append(Layouts.BOSS)   # Boss Rush: only the place's throne room
		_run_ids.append("Boss")
		return
	if duel:
		floor_num = _duel_floor   # a rematch: that boss's throne room and nothing else
		_run.append(Layouts.BOSS)
		_run_ids.append("Boss")
		return
	if floor_num <= 1 or weekly:
		_seen_rooms.clear()   # (the Weekly Crypt deals from the full piles, as everyone's does)
	# The Daily Crypt picks the same rooms for everyone that day.
	var rng := Curses.daily_rng(100 + floor_num, _daily_date) if daily or race or weekly else null
	var piles := [[Layouts.EASY, EASY_ROOMS], [Layouts.MEDIUM, MEDIUM_ROOMS], [Layouts.HARD, HARD_ROOMS]]
	if race:
		piles = [[Layouts.EASY, Race.ROOMS[0]], [Layouts.MEDIUM, Race.ROOMS[1]], [Layouts.HARD, Race.ROOMS[2]]]
	if first_run:
		# Version 169 (teaching review, change 1): the tutorial is two easy rooms and the boss
		# (move, dash, boss). Real new players needed 5 to 9 minutes for 5 rooms and a boss.
		piles = [[Layouts.EASY, TUTORIAL_ROOMS], [Layouts.MEDIUM, 0], [Layouts.HARD, 0]]
	elif weekly:
		piles = [[Layouts.EASY, Weekly.ROOMS[0]], [Layouts.MEDIUM, Weekly.ROOMS[1]], [Layouts.HARD, Weekly.ROOMS[2]]]
	elif quick:
		var open_room := randf() < 0.5
		piles = [[Layouts.EASY, 1 if open_room else 0], [Layouts.MEDIUM, 0 if open_room else 1], [Layouts.HARD, 0]]   # Quick Play: the one room of the stand
	for p in piles.size():
		var all: Array = piles[p][0]
		var count: int = piles[p][1]
		var left: Array = []
		for i in all.size():
			if not _seen_rooms.has("%d:%d" % [p, i]):
				left.append(i)
		if left.size() < count:
			# This pile is used up: shuffle it back in.
			_seen_rooms = _seen_rooms.filter(func(k): return not (k as String).begins_with("%d:" % p))
			left = range(all.size())
		if rng:
			for i in range(left.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = left[i]
				left[i] = left[j]
				left[j] = tmp
		else:
			left.shuffle()
		for i in mini(count, left.size()):
			_seen_rooms.append("%d:%d" % [p, left[i]])
			_twist_id = "EMH"[p] + str(left[i])
			_run.append(_twist_room(all[left[i]], all, rng))
			_run_ids.append(_twist_id)
	if not (first_run or race or weekly or quick):
		_run = LongFloor.rooms(_run)
		_run_ids = LongFloor.names(_run_ids)
	_run.append(Layouts.BOSS)
	_run_ids.append("Boss")


## Who rules this floor: the Ember Catacomb (floor 3, then every Ember floor) has the
## Cinder Colossus, the Drowned Vault (floor 6, 11, 16...) the Tidecaller, the Glowcap
## Grotto (floor 4) the Sporemother, the Starfall Abyss (floor 10, 15...; its "boss" key) the
## Star Eater (version 268; it had the Sporemother before), the Sandfall Tomb (floor 5) the
## Sand Pharaoh (version 274; the King and the Lich together before), the Amethyst Mine
## (floor 7) the Crystal Tyrant (version 275; the King before), the Whispering Library
## (floor 8) the Archivist (version 276; the Lich before), the Clockwork Foundry (floor 9)
## the Forgemaster (version 281; the Cinder Colossus before);
## elsewhere the Skeleton King and the Lich take turns (the King on odd floors).
func boss_kind() -> String:
	# An event: its own boss on floor 3 and alone in its hunt (the Blood Moon Queen, Krampus);
	# two of the crypt's bosses guard floors 1 and 2 (events.gd "guards").
	if event == "hunt" or (event == "run" and floor_num >= Events.RUN_FLOORS):
		return str(Events.ev().get("boss", "Q"))
	if event == "run":
		return str(Events.ev().get("guards", "KL"))[clampi(floor_num - 1, 0, 1)]
	# Version 250: a place can name its own boss ("boss" in Floors.THEMES): the Clockwork
	# Foundry (floor 9) was the Cinder Colossus's, as the Ember Catacomb relit was before it;
	# from version 281 it has its own, the Forgemaster.
	var own := str(Floors.theme(floor_num).get("boss", ""))
	if own != "" and not first_run:
		return own
	if Floors.ember() and not first_run:
		return "C"
	if floor_num > Floors.REMIX_FROM and Floors.index(floor_num) == 1:
		return "L"   # v299: the Frozen Ossuary back in the remix brings its own Lich
	if floor_num > Floors.REMIX_FROM and Floors.index(floor_num) == 0:
		return "K"   # v304: the Bone Crypt back in the remix brings the Skeleton King (King's Leap)
	if Floors.drowned() and not first_run:
		return "T"
	if Floors.grotto() and not first_run:
		return "S"
	return "L" if floor_num % 2 == 0 else "K"


## The skeletons only this floor's theme has, one letter each: Frost Wraiths on the Frozen
## Ossuary ("f"), Cinder Skeletons in the Ember Catacomb ("e"), Drowned Skeletons in the
## Drowned Vault ("d"), Sporelings and Rootbinders in the Glowcap Grotto ("pr"), none in
## the Bone Crypt. The events' crypts: Bloodbats and Moon Howlers ("bh"); in Frostfall Hall
## Snow Rollers, Bell Ringers and a Gift Thief ("noi"). The places past floor 4 name theirs
## ("guests", floors.gd): the Sandfall Tomb (floor 5) its own Tomb Mummies (version 273) and
## floor 5's Frost Wraiths (its spirits; from version 247 they took turns with scorched Cinder
## Skeletons, both borrowed), the Amethyst Mine its own Geode
## Guards (version 272) and the Drowned Skeletons (from its flooded shafts; until then beside
## the Rootbinders its floor had before), the Whispering Library its own
## Hush Keepers (version 271) and the Frost Wraiths (the ghosts of its readers; until then
## beside Cinder Skeletons, book burners, both borrowed), and the
## Clockwork Foundry its own Clockwork Skeletons (version 270) and the Cinder Skeletons (its
## stokers; until then beside the Sporelings its floor had before),
## and the Starfall Abyss its own Void Walkers (version 269; from version 255 it borrowed the
## Sporelings and Rootbinders of the Grotto it replaced).
## Hard-pass fix 4c: the borrowed kinds are gone (floor 5's Frost Wraiths, the Mine's Drowned,
## the Foundry's Cinder Skeletons): those places bring only their own, and in the Crypt Pass
## places about half of every room is their own (OWN_SHARE).
func theme_enemy() -> String:
	if first_run:
		return ""
	if Floors.remixed(floor_num):
		return str(Floors.PASS_REMIX[Floors.index(floor_num)].guests)   # v219: the Pass's own mix
	return str(Floors.theme(floor_num).get("guests", ["", "f", "e", "d", "pr", "bh", "noi", "fe"][mini(Floors.index(floor_num), 7)]))


## Hard-pass fix 4c: the share of a room that is the place's own skeletons in the Crypt Pass
## places (the Drowned Vault, Amethyst Mine, Whispering Library, Clockwork Foundry and
## Starfall Abyss), wherever they come (floors 6-10, the endless remix); not in events.
const OWN_SHARE := 0.5


func _own_half() -> bool:
	return event == "" and not first_run and not Floors.remixed(floor_num) \
			and Floors.PASS_ORDER.has(Floors.index(floor_num))


## The health of the place's own skeletons past its usual one of each a wave: they have more
## health than the minions and archers they stand in for, and moves that make them slow to
## kill (a geode, a dive, the void), so the robot's rooms ran about half as long again.
const OWN_LIGHT := 0.7


func _own_light(e: Enemy) -> void:
	e.max_health *= OWN_LIGHT
	e.health = e.max_health


## Deeper floors don't replay rooms exactly: from floor 2 a room may take its right-hand side
## from another room, and from floor 3 its far half may be joined to the near half of another
## room from the same pool.
var _twist_id := ""


func _twist_room(layout: Array, pool: Array, rng: RandomNumberGenerator) -> Array:
	var roll := func() -> float: return rng.randf() if rng else randf()
	var out := layout.duplicate()
	if floor_num >= 3 and pool.size() > 1 and roll.call() < 0.35:
		var other: Array = pool[(pool.find(layout) + 1 + int(roll.call() * (pool.size() - 1))) % pool.size()]
		if other != layout:
			_twist_id += " +rows " + _twist_id.left(1) + str(pool.find(other))
			for row in range(7, Layouts.ROWS):
				out[row] = other[row]
	# Every room is drawn the same on both sides, so a plain mirror would change nothing:
	# instead the right-hand side comes from another room, making a lopsided new one.
	if floor_num >= 2 and pool.size() > 1 and roll.call() < 0.5:
		var right: Array = pool[(pool.find(layout) + 1 + int(roll.call() * (pool.size() - 1))) % pool.size()]
		if right != layout:
			_twist_id += " +right " + _twist_id.left(1) + str(pool.find(right))
			for row in out.size():
				out[row] = (out[row] as String).substr(0, 5) + (right[row] as String).substr(5)
	return out


func _combat_rooms() -> int:
	return _run.size() - 1


func _in_boss_room() -> bool:
	return _room_index == _run.size() - 1


## A boss is up and fighting (version 305: the HUD drops the chain and score, the camera
## stands back).
func boss_fight_on() -> bool:
	for b in _bosses:
		if is_instance_valid(b) and not b.dead:
			return true
	return false


func _on_screen_tapped() -> void:
	if race and state != State.PAUSED:
		return   # a race's result has its own buttons
	if state in [State.DEAD, State.VICTORY] and _state_time > 1.0 and not _celebrating and not _loop_choice and _relic_first(_on_screen_tapped, _relic_again()):
		return
	match state:
		State.TITLE:
			_start_run()
		State.DEAD:
			if _state_time > 1.0:
				_restart()
		State.VICTORY:
			if _state_time > 1.5 and not _loop_choice and not _celebrating:   # the end of a loop has its own buttons
				Sfx.play("click")
				if _dive_done:
					# Version 280: the Free Dive's win has the offer's own buttons; once the Pass is
					# bought there, a tap goes back to the title.
					if Store.owned():
						_back_to_title(true)
				elif _quick_done or _rush_done or _duel_done:
					_restart()   # version 310: another Quick Play, on another place
				elif _daily_done or _event_done:
					_to_event = _event_done and Events.active()   # v221: BACK TO EVENT
					_back_to_title()
				else:
					_descend()
		State.PAUSED:
			_resume()


func _on_play_pressed() -> void:
	if state == State.TITLE:
		if _relic_first(_on_play_pressed, false):
			return
		Sfx.play("click")
		_tavern_go("play", _start_run)


## The title's music: the Blood Moon's while the event is on.
func title_track() -> String:
	if Floors.lobby:
		return Events.pick("moon", "frost", "lantern")
	# (Bone Tavern step 3: the title is the tavern, so its band plays; not under the first
	# launch's film or a lab run without the room)
	return "tavern" if not first_run_pending() and not "notavern" in OS.get_cmdline_user_args() else "title"


func _start_run() -> void:
	# (build 962) A relic that is still to be shown comes first, whichever mode was picked; the
	# race has its own countdown and is fought without one.
	if state == State.TITLE and not _race_requested and _relic_first(_start_run, false):
		return
	Floors.lobby = false
	race = _race_requested and _race != null and not first_run_pending()
	_race_requested = false
	dive = _dive_requested and not race and not first_run_pending()
	_dive_requested = false
	if dive:
		_count_dive_try()
	_dive_done = false
	quick = _quick_requested and not race and not dive and not first_run_pending()
	_quick_requested = false
	_quick_done = false
	weekly = _weekly_requested and not race and not dive and not first_run_pending()
	_weekly_requested = false
	if weekly:
		quick = true   # (a Quick Play on the week's own crypt: short, a side run, ends at the boss)
		_weekly_key = Weekly.key()
	rush = _rush_requested and not race and not dive and not quick and not first_run_pending()
	_rush_requested = false
	_rush_done = false
	_rush_beaten = 0
	_rush_splits = []
	_rush_new_best = false
	if rush:
		_rush_order = BossRush.order(Store.owned())
		RunSave.clear(RunSave.RUSH_PATH)
		var rcfg := _load_save()
		BossRush.add_try(rcfg)
		write_save(rcfg)
		Telemetry.step("rush_start")
	duel = _duel_requested > 0 and not race and not dive and not quick and not rush and not first_run_pending()
	if duel:
		_begin_duel(_duel_requested)
	_duel_requested = 0
	_duel_done = false
	if not race and not _side_run():   # (a Crypt Race, the Free Dive or Quick Play leaves a saved run alone: CONTINUE is still there after it)
		var dcfg := _load_save()
		_end_closed_daily(dcfg, true)   # (a saved Official Daily keeps its score when given up)
		write_save(dcfg)
		_closed_note = ""
		var held := RunSave.held()
		if held > 0:
			coins += held   # giving up the saved run gives its held-back coins back
			hud.set_coins(coins)
			_save_coins()
		RunSave.clear()   # starting something new gives up a saved run
	first_run = (first_run_pending() or _tutorial_requested) and not race
	_best_floor_seen = -1
	_tutorial_requested = false
	_after_tutorial = false
	wakes = 0
	_gift_names = []
	daily = _daily_requested and Curses.can_play(Store.owned(), _load_save()) and not first_run and not _side_run()
	_daily_requested = false
	_daily_done = false
	event = _event_requested if not first_run and not _side_run() and Events.active() else ""
	event_tier = clampi(_event_tier_requested, 1, Events.tiers().size())
	_event_requested = ""
	_event_done = false
	if event != "" or race:
		daily = false
	if race:
		event = ""
		_daily_date = _race.date   # the race's seed: the same rooms, cards and doors for both
	if weekly:
		_daily_date = Weekly.seed_date(_weekly_key)   # the week's seed: the same for everyone
	var le := LightEvents.current()
	light = int(le.n) if _light_requested and not le.is_empty() and not first_run and not daily \
			and event == "" and not race and not _side_run() else -1
	_light_requested = false
	_run_hero_id = ""
	if daily:
		_begin_daily()
	elif weekly:
		_begin_weekly()
	elif _trial_hero != "" and not first_run and not race and not _side_run():
		_run_hero_id = _trial_hero
		var cfg := _load_save()
		cfg.set_value(TRIAL_SECTION, _trial_hero, true)
		write_save(cfg)
		_trial_hero = ""
	hud.show_title(false)
	hud.show_armory(false)
	hud.show_pass(false)
	hud.show_daily(false)
	hud.show_hud(true)
	_reset_run_stats()
	if dive:
		floor_num = DIVE_FLOOR
		Telemetry.step("dive_start")
	if quick:
		floor_num = Weekly.place(_weekly_key) if weekly else quick_floor()
		Telemetry.step("weekly_start" if weekly else "quick_start")
	start_floor = chosen_start() if _normal_run() else 1
	if start_floor > 1:
		floor_num = start_floor
	record_add("runs", 1)
	_count_button_names()
	if race:
		Telemetry.step("race1")
	elif not first_run:
		Telemetry.step("run2")   # the first run after the tutorial (version 157)
	_check_newcomer()
	if race:
		_newcomer = false   # the same crypt for both racers: no floor-1 help
		_struggling = false
	_pick_curses()
	# Version 169: the tutorial too. The run built for the title had 5 rooms (medium and hard
	# ones too), so a first launch played that instead of the tutorial's own easy rooms.
	if daily or event != "" or race or first_run or _side_run() or start_floor > 1:
		_build_run()   # the day's rooms; the event's crypt or the Queen's throne room; the race crypt; the tutorial; the Drowned Vault or Quick Play; a deeper start
	_use_run_hero()
	_apply_armory()
	_relic_counted = false
	_give_relic()
	_catch_up()
	_go_to_room(0)
	_mode_banner()


## Today's Daily Crypt: its date and hero, and whether this is the day's Official run
## (one a day counts for the day's best; after that it's Practice).
func _begin_daily() -> void:
	_daily_date = Curses.today()
	var cfg := _load_save()
	_daily_practice = not Curses.official_open(cfg, _daily_date)
	# (round-2 Archero 2 review fix 3) the second try a first-room fall gave back
	_daily_second = not _daily_practice and Curses.retry_waiting(cfg, _daily_date)
	# Hard-pass fix 3a ("one honest try"): nothing is used up or paid at START any more. The try
	# is marked used once the first room is built and saved (_mark_daily_try, from _checkpoint),
	# so a crash while it loads gives it back; the day counts for the streak, its gift and the
	# Week Chest once the first room is cleared (_daily_credit), so START then QUIT fills nothing.
	_daily_try_marked = _daily_practice
	_run_hero_id = Curses.daily_hero(_daily_date)
	_daily_done = false


## Hard-pass fix 3a: the Official try is used from the moment its first room is saved (a run
## saved mid-room can't be continued, see _end_closed_daily). The run's save is written first,
## so a crash between the two still ends that run with its score at the next launch.
func _mark_daily_try() -> void:
	if not daily or _daily_practice or _daily_try_marked:
		return
	_daily_try_marked = true
	var cfg := _load_save()
	if _daily_second:
		Curses.take_retry(cfg, _daily_date)
	else:
		Curses.take_official(cfg, _daily_date)
	write_save(cfg)


## Hard-pass fix 3a: the Official run cleared its first room, so the day counts: the streak, its
## coins on day 3 and every 7th day, and the fifth Daily of the week fills the Week Chest (it is
## opened for real on the Daily screen after the run, WeekChest.reveal_waiting). These were paid
## at START before, so START then QUIT on five days filled the chest without a fight.
func _daily_credit() -> void:
	var cfg := _load_save()
	var lines := _daily_credit_pay(cfg, _daily_date)
	write_save(cfg)
	hud.set_coins(coins)
	var wait := 0.3
	for line: String in lines:
		get_tree().create_timer(wait, false).timeout.connect(func():
			hud.banner(line, Color(1.0, 0.82, 0.3))
			Sfx.play("coin", 0.9))
		wait += 2.8


## Counts Daily day `date` in `cfg` (once) and pays what it brings; returns the banner lines.
func _daily_credit_pay(cfg: ConfigFile, date: String) -> Array[String]:
	var lines: Array[String] = []
	if Curses.official_used(cfg, date):
		return lines
	Curses.use_official(cfg, date)
	var day := Curses._count_streak(cfg, Curses.day_number(date) - Curses.day_number())   # (as of the run's own day)
	var gift := Curses.streak_reward(day)
	if gift > 0 and not bool(cfg.get_value("daily", date + "_streak_paid", false)):
		cfg.set_value("daily", date + "_streak_paid", true)
		coins += gift
		cfg.set_value("stats", "coins", coins)
		lines.append("Daily streak day %d: +%d coins!" % [day, gift])
	if WeekChest.claim(cfg, date):
		coins += WeekChest.COINS
		cfg.set_value("stats", "coins", coins)
		print("[week] chest filled: %d days in the week of %s" % [WeekChest.count(cfg, date), WeekChest.monday(date)])
		lines.append("WEEK CHEST FULL! Open it after the run")
	print("[daily] day %s counted (streak %d, gift %d)" % [date, Curses.streak(cfg), gift])
	return lines


## Hard-pass fix 3a ("closing the app retried a room of the one-try Daily": CONTINUE put the
## player back at the room's start, with the same rooms and score): an Official Daily run saved
## inside a floor (the game was closed, or crashed, mid-room) ends here with the score of its
## last finished room, which goes to the board, and the title says so. One saved at a floor's
## end (SAVE AND QUIT on that end screen) has nothing in it to play again, and still continues.
## `giving_up` (repair 19i, re-review seat 11): NEW RUN over a saved Official Daily ends it here
## too, so its score still reaches the day's best (it was cleared with no score kept).
func _end_closed_daily(cfg: ConfigFile, giving_up := false) -> void:
	var s := RunSave.read()
	if s.is_empty() or not bool(s.get("daily", false)) or bool(s.get("practice", true)) or str(s.get("event", "")) != "":
		return
	if not giving_up and bool(s.get("floor_end", (s.get("rooms", []) as Array).is_empty())):
		return
	if not giving_up and not (s.get("won", {}) as Dictionary).is_empty():
		return   # (build 979: its room is won, so there is nothing to play again)
	var date := str(s.get("daily_date", ""))
	var sc := int(s.get("score", 0))
	# Dec 19 2026 (80-critic review bug 8, commuter and cheap-phone seats): a phone call or the
	# phone closing the game ended the day's one Official run. Once a day it goes on instead,
	# from the start of the room it was in (as any saved run does); a second close ends it.
	if not giving_up and str(cfg.get_value("daily", "closed_back", "")) != date and date == Curses.today():
		cfg.set_value("daily", "closed_back", date)
		_closed_note = "The game closed: your Official Daily goes on from that room (once a day)"
		print("[daily] closed mid-room: the official run of %s goes on (the day's one return)" % date)
		return
	if not Curses.official_taken(cfg, date):
		Curses.take_official(cfg, date)
	if Curses.retry_waiting(cfg, date):
		Curses.take_retry(cfg, date)
	if sc > Curses.daily_best(cfg, date):
		cfg.set_value("daily", date, sc)
	if int(s.get("floor", 1)) > 1 or int(s.get("room", 0)) > 0:
		_daily_credit_pay(cfg, date)   # (counted as room 1 was cleared, unless the game closed right then)
	var back := RunSave.give_back(-1)
	if back > 0:
		coins += back
		cfg.set_value("stats", "coins", coins)
	RunSave.clear()
	_closed_day = date
	_closed_note = "Official Daily ended when the game closed: %s kept" % Hud.thousands(sc)
	print("[daily] closed mid-room: the official run of %s ended on floor %d room %d, score %d kept" % [date, int(s.get("floor", 1)), int(s.get("room", 0)) + 1, sc])
	if date == Curses.today() and sc > 0 and not "autoplay" in OS.get_cmdline_user_args():
		# (after this launch's save is written: the board keeps its own waiting score in it)
		get_tree().create_timer(2.0).timeout.connect(func():
			if Leaders.instance:
				Leaders.instance.submit("daily", sc))


## Repair 19i (re-review of 19h, seats 11/12/18/75: closing the app mid-room was a free retry
## of the Official Daily's room or boss, at the health it started with): when the phone puts the
## game away mid-room, the saved Official run keeps the hero's health as it is now, if lower. The
## once-a-day return still plays the room again, but it can't undo the hits taken in it.
func _keep_daily_health() -> void:
	if not daily or _daily_practice or event != "" or hero == null or not is_instance_valid(hero) or hero.dead:
		return
	if state != State.PLAYING and state != State.PAUSED and state != State.UPGRADE:
		return
	var s := RunSave.read()
	if s.is_empty() or not bool(s.get("daily", false)) or bool(s.get("practice", true)):
		return
	var h: Dictionary = s.get("hero", {})
	if h.is_empty():
		return
	# (Dec 25 2026: a Second Wind already used in that room came back with the return)
	var wind_gone := bool(h.get("second_wind", false)) and not hero.second_wind
	if hero.health >= float(h.get("health", 0.0)) and not wind_gone:
		return
	h.health = maxf(1.0, minf(hero.health, float(h.get("health", 0.0))))
	h.second_wind = hero.second_wind
	s.hero = h
	RunSave.write(s)
	print("[daily] app put away mid-room: saved health %d" % roundi(hero.health))


## Swaps the hero standing on the title screen for this run's hero, if that's a different one.
func _use_run_hero() -> void:
	_swap_hero(_run_hero_id if _run_hero_id != "" else Heroes.selected(_load_save()))


## Puts hero `id` where the current hero stands. Returns false if it's already that hero.
func _swap_hero(id: String, again := false) -> bool:
	if hero and hero.hero_id == id and not again:
		return false
	var at := hero.global_position if hero else Vector3.ZERO
	if hero:
		hero.queue_free()
	hero = Hero.spawn(world, at, id)
	return true


## Curses chosen on the Curses screen, or the day's rules in the Daily Crypt.
func _pick_curses() -> void:
	if first_run or event != "" or race or _side_run():
		curses = []
	elif daily:
		curses = Curses.daily_rules(_daily_date)
	elif light >= 0:
		curses = LightEvents.rules(LightEvents.get_n(light))   # round-6 fix 6: the light event's rules
	else:
		curses = Curses.chosen(_load_save(), Store.owned())
	_update_score_mult()


## Curses (or the day's rules) and Omens both raise the score.
func _update_score_mult() -> void:
	_score_mult = Curses.score_mult(curses) + Loops.score_total(omens)   # (759 fix 4: each Omen its own share)


func _mode_banner() -> void:
	if race:
		hud.tip("CRYPT RACE  ·  vs %s (BOT)\nRace Kit: %s" % [_race.rival.name, Race.kit_text(_race.kit)], 4.0, 0.3)
	elif event == "run":
		if Floors.frostfall():
			hud.tip("FROSTFALL  ·  %s\nKill in a Blizzard for bonus snowflakes!" % str(Events.chapter_info().name), 5.5, 1.8)
		elif Floors.lantern():
			hud.tip("LANTERN NIGHT  ·  %s\nFight beside the dancing dragon for bonus lanterns!" % str(Events.chapter_info().name), 5.5, 1.8)
		else:
			hud.tip("BLOOD MOON  ·  %s\nKill in a Moon Surge for bonus shards!" % str(Events.chapter_info().name), 5.0, 1.8)
	elif event == "hunt":
		hud.tip("%s  ·  %s\n%d blessings to start. %s" % [Events.word("hunt").to_upper(), str(Events.tiers()[event_tier - 1].name), int(Events.tiers()[event_tier - 1].gifts), Events.word("down")], 4.5, 1.8)
	elif daily:
		hud.tip("DAILY CRYPT #%d%s  ·  Score x%s\n%s" % [Curses.day_number(_daily_date), "  ·  Practice" if _daily_practice else "",
			_mult_text(_score_mult), Curses.names(curses)], 5.0, 1.8)
	elif light >= 0:   # round-6 fix 6
		hud.tip("%s  ·  one-week event\n%s" % [LightEvents.name_of(light), Curses.names(curses)], 5.0, 1.8)
	elif not curses.is_empty():
		var others := curses.filter(func(c): return c != "heroic")
		hud.tip("%sCURSE LEVEL %d  ·  Score x%s\n%s" % ["HARD MODE  ·  " if curses.has("heroic") else "", Curses.level_of(curses), _mult_text(_score_mult),
			Curses.names(others) if others else "The crypt rages, +%d%% coins" % roundi(Curses.num("heroic", 1))], 4.0, 1.8)
	elif rush:
		hud.tip("BOSS RUSH  ·  %d bosses back to back\n%d blessings to start, one more after each boss!" % [BossRush.last_floor(Store.owned()), BossRush.GIFTS], 4.5, 1.8)
	elif duel:
		hud.tip("REMATCH  ·  %s\n%d blessings to start. %s" % [DoorHall.boss_title(boss_kind()).to_upper(), duel_gifts(_duel_floor),
			"Beat %s!" % BoneTavern.clock(_boss_time_was) if _boss_time_was > 0.0 else "Win to set your time!"], 4.0, 1.8)
	elif weekly:
		var wr := Weekly.rule(_weekly_key)
		hud.tip("WEEKLY CRYPT #%d  ·  %s\n%s" % [Weekly.number(_weekly_key), str(wr.name), str(wr.text)], 5.0, 1.8)
	elif dive:
		hud.tip("FREE DIVE  ·  THE DROWNED VAULT\n%d blessings to start. Find the Tidecaller!" % DIVE_GIFTS, 4.5, 1.8)
	elif quick:
		hud.tip("QUICK PLAY  ·  LAST STAND\nHold out %d seconds. Every wave brings a blessing!" % int(STAND_SECONDS), 4.5, 0.6)
	elif _run_hero_id != "":
		hud.tip("FREE TRIAL RUN  ·  %s" % Heroes.full_name(Heroes.get_hero(_run_hero_id)), 4.0, 1.8)


## 1.3 -> "1.3", 1.45 -> "1.45"
static func _mult_text(m: float) -> String:
	return str(snappedf(m, 0.01))


func _reset_report() -> void:
	_rep = {"damage": {}, "hits": 0, "healed": 0.0, "dash": 0, "ward": 0, "second_wind": 0,
		"best_combo": 0, "best_chain": 1.0, "perfect": 0, "special": 0, "rooms": [], "room_start": 0.0, "killed_by": "",
		"chains": [], "room_chain": 1.0, "stuck": [], "stuck_n": 0, "dealt": 0.0}
	_fps_sum = 0.0
	_fps_n = 0
	_fps_low = 999.0
	_longest_ms = 0.0
	_longest_at = ""
	_longest_new = ""


func report_damage(amount: float) -> void:
	if amount > 0.0:
		_room_health += amount
		chain_hit()   # (fix 4: a hit costs some of the chain)
	if _rep.is_empty() or amount <= 0.0:
		return
	var src := hit_source if hit_source != "" else "Other"
	hit_source = ""
	_rep.damage[src] = _rep.damage.get(src, 0.0) + amount
	_rep.hits += 1
	_rep.killed_by = src
	_dash_nudge_check()


## Version 171: the stuck watch (enemy.gd _stuck_watch, and the room watchdog) found a
## skeleton that couldn't reach the hero. The run report keeps the first STUCK_KEEP of them
## as "Stuck:" lines (floor, room, layout, who, where it stood, where the hero stood), so
## the report sheet shows which rooms trap skeletons.
const STUCK_KEEP := 6

func report_stuck(e: Enemy, h: Hero, moved: float, freed: bool, how := "") -> void:
	if _rep.is_empty() or not _rep.has("stuck"):
		return
	var room_id := str(_run_ids[_room_index]) if _room_index < _run_ids.size() else "?"
	var cell := Room.cell_of(e.global_position)
	var line := "F%d R%d %s | %s at (%.1f, %.1f) cell %d,%d | hero at (%.1f, %.1f) | %s" % [floor_num,
		_room_index + 1, room_id, e.kind_name() + (" (boss)" if e.is_boss else ""), e.global_position.x, e.global_position.z,
		cell.x, cell.y, h.global_position.x if h else 0.0, h.global_position.z if h else 0.0,
		how if how != "" else ("moved %.1f m in %d s%s" % [moved, int(Enemy.STUCK_WINDOW), ", freed" if freed else ""])]
	_rep.stuck_n += 1
	print("[stuck] " + line)
	if (_rep.stuck as Array).size() < STUCK_KEEP:
		_rep.stuck.append(line)


func report_event(what: String, amount := 1.0) -> void:
	if what == "dealt":
		_part_dealt += amount
	if _rep.is_empty() or not _rep.has(what):
		return
	_rep[what] += amount
	if what == "special" and not bench:
		Today.add("specials")   # version 311
	if what == "perfect" or what == "special":
		_feat_check()


## `worth`: how many rooms it counts as in the day's goals and a light event's road.
func _report_room_done(label: String, worth := 1) -> void:
	if _rep.is_empty():
		return
	_rep.rooms.append("%s %s" % [label, _format_time(_run_time - _rep.room_start)])
	if not bench:
		Today.add("rooms", worth)   # version 311
		if daily:
			Today.add("daily", worth)   # round-6 fix 6: the day's mode goal
		if event != "" or light >= 0:
			Today.add("event", worth)
		if light >= 0:
			LightEvents.pending += worth   # round-6 fix 6: the light event's road
	_rep.chains.append(_rep.room_chain)


## The text that the COPY REPORT button puts on the clipboard.
## `was_first`: the run that just won the tutorial floor (first_run is already cleared then).
func run_report(result: String, was_first := false) -> String:
	var cfg := _load_save()
	var lines := []
	lines.append("Bone Chain run report (build %s, install %s)" % [BUILD, Telemetry.install_id(cfg)])
	# Version 568 (report check of Dec 2): a race's run report said "Time 1:41" while its match
	# report said "length 138.3 s". Both were right: run time counts only fighting (game time,
	# slowed in slow motion), the race clock counts everything from GO (room changes, blessing
	# picks). A race's run report now gives both, named.
	var race_t := "" if not race or _race == null else " (race clock %s from GO, with room changes and blessing picks)" % _format_time(_race.t)
	lines.append("Hero: %s | %s | Time %s%s" % [Heroes.get_hero(hero.hero_id).title if hero else "?", result, _format_time(_run_time), race_t])
	lines.append("Score %d | First run %s | Floor-1 help %s" % [score, "yes" if first_run or was_first else "no",
		"tutorial" if first_run or was_first else ("extra" if _struggling else ("yes" if _newcomer else "no"))])
	lines.append("Bone Road %d bones (%d to claim) | Bone Drops waiting %d, opened %d, this run %d | Lucky Starts %d" % [BoneRoad.bones(cfg),
		BoneRoad.ready_count(cfg), Drops.waiting(cfg), int(cfg.get_value(Drops.SECTION, "opened", 0)), _drops_run, Drops.lucky(cfg)])
	var masteries := []
	for h: Dictionary in Heroes.LIST:
		var p := HeroMastery.points(cfg, h.id) + (_mastery_unsaved if h.id == _mastery_hero else 0)
		if p > 0:
			masteries.append("%s %d (%d)" % [h.title, HeroMastery.level_for(p), p])
	lines.append("Hero Mastery +%d this run | %s" % [_mastery_run, ", ".join(masteries) if masteries else "none yet"])
	if hero:
		var p := HeroStyle.picks(cfg, hero.hero_id)
		var worn := HeroStyle.SLOTS.map(func(slot: String) -> String: return str(p[slot]) if p[slot] != "" else "-")
		lines.append("Look %s (outfit/head/weapon/glow/aura)" % "/".join(worn))
	if race and _race:
		lines.append("Mode: Crypt Race vs %s (bot, %s) | trophies %d | kit %s | t %.1f s | rival at %.2f | surges sent %d got %d | falls %d (rival %d)" % [
			_race.rival.name, _race.rival.skill, _race.trophies, Race.kit_text(_race.kit), _race.t, _race.them(), _race.sent, _race.got, _race.falls, _race.rival.falls])
	if daily or not curses.is_empty():
		lines.append("Mode: %s | %s: %s (Curse Level %d, score x%s)" % ["Daily Crypt #%d %s%s" % [Curses.day_number(_daily_date), _daily_date, " practice" if _daily_practice else (" second try" if _daily_second else "")] if daily else "Normal" if light < 0 else str(LightEvents.get_n(light).get("name", "Event")),
			"Rules" if daily else "Curses", Curses.names(curses) if curses else "none", Curses.level_of(curses), _mult_text(_score_mult)])
	if floor_num > Loops.FLOORS or not omens.is_empty():
		lines.append("Loop %d | Omens: %s" % [Loops.loop_of(floor_num), Loops.names(omens) if omens else "none"])
	lines.append("Kills %d | Coins +%d | Best combo x%d | Health %d/%d" % [_kills, run_coins, _rep.get("best_combo", 0),
		ceili(hero.health) if hero else 0, roundi(hero.max_health) if hero else 0])
	var dmg: Dictionary = _rep.get("damage", {})
	var srcs := dmg.keys()
	srcs.sort_custom(func(a, b): return dmg[a] > dmg[b])
	var parts := []
	var total := 0.0
	for k in srcs:
		parts.append("%s %d" % [k, roundi(dmg[k])])
		total += dmg[k]
	lines.append("Damage taken %d in %d hits: %s" % [roundi(total), _rep.get("hits", 0), ", ".join(parts) if parts else "none"])
	if _rep.get("killed_by", "") != "" and state == State.DEAD:
		lines.append("Final blow: " + _rep.killed_by)
	lines.append("Healed %d | Dashes %d | Perfect dodges %d | Specials %d | Best chain x%.1f | Ward blocks %d | Second Wind used %d" % [roundi(_rep.get("healed", 0.0)), _rep.get("dash", 0), _rep.get("perfect", 0), _rep.get("special", 0), _rep.get("best_chain", 1.0), _rep.get("ward", 0), _rep.get("second_wind", 0)])
	var bl := []
	for id in _taken:
		var u := Upgrades.get_def(id)
		if not u.is_empty():
			bl.append(u.title + ("" if _taken[id] == 1 else " x%d" % _taken[id]))
	lines.append("Blessings: " + (", ".join(bl) if bl else "none"))
	if _rep.get("relic", "") != "":
		lines.append("Relic: " + str(_rep.relic))   # (build 962)
	if _rep.get("form", "") != "":
		lines.append("Final form: " + str(_rep.form))   # (Dec 23 2026: how often they come, and when)
	var arm := []
	for u in Armory.LIST:
		var lv := Armory.level(cfg, u.id)
		if lv > 0:
			arm.append("%s %d" % [u.title, lv])
	lines.append("Armory: " + (", ".join(arm) if arm else "none"))
	lines.append("Rooms: " + ", ".join(_rep.get("rooms", [])))
	if not (_rep.get("feast", []) as Array).is_empty():
		lines.append("Feast: " + ", ".join(_rep.feast))
	if not (_rep.get("armor", []) as Array).is_empty():
		lines.append("Boss armor: " + ", ".join(_rep.armor))   # (Dec 23 2026: how thick, as a share of the boss's health)
	if not (_rep.get("wakes", []) as Array).is_empty():
		lines.append("Crypt awake: " + " ".join(_rep.wakes))   # (Dec 29 2026: its step after each room, crypt_wakes.gd)
	if int(_rep.get("stuck_n", 0)) > 0:
		var more := int(_rep.stuck_n) - (_rep.stuck as Array).size()
		lines.append("Stuck: %d time%s%s" % [int(_rep.stuck_n), "" if int(_rep.stuck_n) == 1 else "s", " (first %d below)" % STUCK_KEEP if more > 0 else ""])
		for l in _rep.stuck:
			lines.append("Stuck: " + str(l))
	lines.append("Graphics %s (3D %s) | FPS avg %d, lowest %d, 1%% low %d, steady %d%% | longest frame %d ms%s | warm-up %d ms (%s)" % [GRAPHICS_NAMES[graphics_level], _draw_size_text(),
		roundi(_fps_sum / maxf(1.0, _fps_n)), roundi(_fps_low if _fps_low < 999.0 else 0.0), roundi(one_percent_low(_frame_hist)),
		roundi(steady_share(_frame_hist) * 100.0), roundi(_longest_ms),
		(" (%s%s)" % [_longest_at, "; added " + _longest_new if _longest_new != "" else ""]) if _longest_at != "" else "", Warmup.last_ms, Warmup.last_slow])
	lines.append("Memory: most %d MB (graphics %d MB) | phone RAM %s" % [_mem_peak, _mem_peak_video, ram_text()])
	if _build_line() != "":
		lines.append(_build_line())
	if int(cfg.get_value("stats", "review_n", 0)) > 0:
		lines.append("Rating card: asked %d time%s, last on build %s | Play said: %s" % [int(cfg.get_value("stats", "review_n", 0)),
			"" if int(cfg.get_value("stats", "review_n", 0)) == 1 else "s", str(cfg.get_value("stats", "review_build", "before 2026-11-16")),
			str(cfg.get_value("stats", "review_result", "nothing yet"))])
	return "\n".join(lines)


var _race_best := -1      # (fix 5) the best to beat in this Daily or Weekly, read once a run
var _race_score_t := 0.0

func _score_race_text() -> String:
	if _race_best < 0:
		var cfg := _load_save()
		_race_best = Weekly.best(cfg, _weekly_key) if weekly else Curses.daily_best(cfg, _daily_date)
	if weekly and score < int(Weekly.rule(_weekly_key).gold):
		# (Dec 23 2026: the score to beat is the next mug's, so a week has a goal from the first try)
		var wr := Weekly.rule(_weekly_key)
		var silver := score < int(wr.silver)
		return "SCORE %s · %s %s" % [Hud.thousands(score), "SILVER" if silver else "GOLD", Hud.thousands(int(wr.silver if silver else wr.gold))]
	if _race_best <= 0:
		return "SCORE %s" % Hud.thousands(score)
	if score > _race_best:
		return "SCORE %s · NEW BEST!" % Hud.thousands(score)
	return "SCORE %s · BEST %s" % [Hud.thousands(score), Hud.thousands(_race_best)]


func _reset_run_stats() -> void:
	FeastPlate.reset()
	HuntHorn.reset()
	_stand_left = STAND_SECONDS
	_weekly_clean = 0
	_stand_wave = 1
	_stand_wave_t = 0.0
	_stand_kills = -1
	_stand_new = false
	_stand_tick = 0
	_race_best = -1
	_race_score_t = 0.0
	_reset_report()
	_build_worst = {}
	Upgrades.resting.clear()
	# Version 218: dying in the Queen's Eclipse left its dark veil up on TRY AGAIN (her move
	# stops when the hero dies, before it turns the Eclipse off).
	if _eclipse_tw:
		_eclipse_tw.kill()
	_eclipse_k = 0.0
	_eclipse_eff = 0.0
	hud.set_surge(0.0, false, true)
	_shards_shown = 0
	_caskets_run = 0
	_surge_t = 0.0
	surge = 0.0
	_surge_on = false
	hud.set_shards(0 if event != "" else -1)
	_frame_hist = PackedInt32Array()
	_frame_hist.resize(251)
	_feats_got.clear()
	_feats_unsaved.clear()
	_feats_run.clear()
	_chain_shown = false
	var fcfg := _load_save()
	FinalForms.read(fcfg)
	for f: Dictionary in Feats.LIST:
		if Feats.done(fcfg, f.id):
			_feats_got[f.id] = true
	# (40-critic review of 759, fix 4) where the counted Feats and today's goals stood, so the
	# end screen can say how much closer this run got (_progress_lines)
	_feat_start = {}
	for f: Dictionary in Feats.LIST:
		if f.has("stat"):
			_feat_start[str(f.stat)] = Feats.best(fcfg, str(f.stat))
	_today_start = {}
	for g: Dictionary in Today.goals(fcfg):
		_today_start[str(g.id)] = Today.have(fcfg, str(g.id))
	_floor_hits = 0
	_continued_floor = -1
	_room_special = 0
	_top_chain_t = 0.0
	_best_chain_hold = 0.0
	_hot_chain_t = 0.0
	_best_chain4 = 1.0
	_room_hits = 0
	_room_dashes = 0
	_nudged_run = false
	_special_nudged_run = false
	_special_nudge_left = 0.0
	_swipe_tips = 0
	elite_tags_done.clear()
	_run_time = 0.0
	_kills = 0
	run_coins = 0
	_drops_run = 0
	_road_shown = 0
	_mastery_shown = 0
	_mastery_run = 0
	_mastery_callout = ""
	_combo = 0
	chain = 1.0
	score = 0
	hud.show_chain(1.0)
	_lessons_this_run = 0
	floor_num = 1
	_taken.clear()
	rerolls = 1
	omens.clear()
	_curse_omen = ""
	_loop_choice = false
	_omen_choices = []
	_doors = []
	_door = {}
	_picked = {}
	_pick_family = ""
	_pick_better = false
	_extra_pick = false


## Gives the hero everything bought in the Armory. Called once at the start of each run.
func _apply_armory() -> void:
	var cfg := _load_save()
	_armory_bonus = {}
	if race:
		# The Crypt Race leaves the Armory, the Vault and Lucky Starts at home: both racers start
		# the same, with the race's two-blessing Race Kit.
		vault = []
		heart_bonus = 0.0
		for id: String in _race.kit:
			_taken[id] = _taken.get(id, 0) + 1
			Upgrades.apply(id, hero)
		return
	if weekly:
		# The Weekly Crypt too: everyone starts the same, with the week's three blessings.
		vault = []
		heart_bonus = 0.0
		var names := []
		for id: String in Weekly.gifts(_weekly_key):
			_taken[id] = _taken.get(id, 0) + 1
			Upgrades.apply(id, hero)
			names.append(Upgrades.title_of(Upgrades.get_def(id)))
		if week_rule() == "glass":
			hero.damage *= Weekly.GLASS_DAMAGE
			hero.max_health = roundf(hero.max_health * Weekly.GLASS_HEALTH)
			hero.health = minf(hero.health, hero.max_health)
		if not names.is_empty():
			var line := "Blessed: " + ", ".join(names)
			get_tree().create_timer(1.4, false).timeout.connect(func(): hud.banner(line, Color(1.0, 0.55, 0.45)))
		return
	# Dec 19 2026 (80-critic review bug 10): the Daily Crypt says "the same for everyone", so,
	# as in the Weekly and the Race, the Armory and the Vault stay at home there.
	if daily:
		vault = []
		heart_bonus = 0.0
	else:
		vault = Armory.vault_owned(cfg)
		Armory.apply_to_hero(cfg, hero)
		heart_bonus = Armory.heart_bonus(cfg)
	_read_armory_bonus(cfg)
	# The Daily Crypt's own gifts come first, so the Armory's Blessed Start below can't roll a
	# blessing the day already gives (Marrow twice on a Marrow Monday was one wasted).
	if daily:
		var gifts := []
		if curses.has("blessed"):
			gifts.append(Curses.daily_blessing(_daily_date).id)
		if Curses.theme(_daily_date).has("perk"):
			gifts.append(Curses.theme(_daily_date).perk)
		for id in gifts:
			_taken[id] = _taken.get(id, 0) + 1
			Upgrades.apply(id, hero)
	# The Queen Hunt starts with a handful of blessings, more on higher tiers.
	if event == "hunt" or _side_run():
		var names := []
		for i in (DIVE_GIFTS if dive else (QUICK_GIFTS if quick else (BossRush.GIFTS if rush else duel_gifts(_duel_floor) if duel else int(Events.tiers()[event_tier - 1].gifts)))):
			var g := Upgrades.roll(_taken, 4, false, "", false, null).filter(func(x: Dictionary):
				return x.rarity != "synergy" and not x.has("pact") and not str(x.id) in Events.HUNT_NO_GIFT)
			if g.is_empty():
				continue
			var u: Dictionary = g[0]
			_taken[u.id] = _taken.get(u.id, 0) + 1
			Upgrades.apply(u.id, hero)
			names.append(Upgrades.title_of(u))
		if not names.is_empty():
			var line := "Blessed: " + ", ".join(names)
			get_tree().create_timer(1.4, false).timeout.connect(func(): hud.banner(line, Color(1.0, 0.55, 0.45)))
	if Armory.level(cfg, "blessed") > 0 and not daily:
		# (Two rolled, so a synergy the day's gifts complete can't be the start blessing.)
		var pick := Upgrades.roll(_taken, 2, false, "", false, Curses.daily_rng(499, _daily_date) if daily else null) \
				.filter(func(x: Dictionary): return x.rarity != "synergy" and not x.has("pact"))
		if not pick.is_empty():
			var u: Dictionary = pick[0]
			_taken[u.id] = _taken.get(u.id, 0) + 1
			Upgrades.apply(u.id, hero)
			_start_blessing = u
	# A Lucky Start from a Bone Drop: one more blessing, in the next normal run.
	if not daily and not first_run and not _side_run() and Drops.lucky(cfg) > 0:
		var lucky := Upgrades.roll(_taken, 2, false, "", false, null) \
				.filter(func(x: Dictionary): return x.rarity != "synergy" and not x.has("pact"))
		if not lucky.is_empty():
			var u: Dictionary = lucky[0]
			_taken[u.id] = _taken.get(u.id, 0) + 1
			Upgrades.apply(u.id, hero)
			_lucky_blessing = u
			Drops.use_lucky(cfg)
			write_save(cfg)
	if curses.has("brittle"):
		hero.max_health = roundf(hero.max_health * 0.5)
		hero.health = minf(hero.health, hero.max_health)
	if curses.has("glass"):
		hero.damage *= 1.0 + Curses.pct("glass")
		hero.max_health = roundf(hero.max_health * (1.0 - Curses.pct("glass", 1)))
		hero.health = minf(hero.health, hero.max_health)
	if curses.has("dice"):
		rerolls = int(Curses.num("dice"))
	rerolls += int(_armory_bonus.get("second_look", 0.0))   # (fix 3: the Armory's Second Look)
	if curses.has("narrow"):
		rerolls = 0


func _restart() -> void:
	if dive and not dive_ready():
		_back_to_title(true)   # version 280: the Free Dive is used up, so no second one
		return
	_after_tutorial = false
	wakes = 0
	_gift_names = []
	_set_state(State.TRANSITION)
	# Version 164: a tutorial retry starts in the room the player fell in, with the same rooms
	# and the blessings they had, instead of from room 1 again.
	var fell_room := _room_index
	var fell_taken := _taken.duplicate()
	var fell_run := _run.duplicate(true)
	var fell_ids := _run_ids.duplicate()
	var again_floor := _retry_floor()   # (before the run's numbers are reset)
	var again_quick := floor_num
	await _fade(0.0, 1.0, 0.4)
	hud.show_end(false)
	if hero:
		hero.queue_free()
		hero = null
	_reset_run_stats()
	if dive:
		floor_num = DIVE_FLOOR   # the Free Dive again (the Tidecaller wasn't reached)
		_count_dive_try()
	if quick:
		# Version 310: after a fall, the same place again; after a win, another place.
		# (The Weekly Crypt: always the week's place, for a better score.)
		floor_num = Weekly.place(_weekly_key) if weekly else (quick_floor() if _quick_done else again_quick)
		_quick_done = false
		Telemetry.step("weekly_start" if weekly else "quick_start")
		if weekly:
			_weekly_key = Weekly.key()   # (a new week began on the end screen: this week's crypt)
			_daily_date = Weekly.seed_date(_weekly_key)
			floor_num = Weekly.place(_weekly_key)
			_begin_weekly()
	if rush:
		_rush_done = false
		_rush_beaten = 0
		_rush_splits = []
		_rush_new_best = false
		_rush_order = BossRush.order(Store.owned())
		RunSave.clear(RunSave.RUSH_PATH)
		var rcfg := _load_save()
		BossRush.add_try(rcfg)
		write_save(rcfg)
		Telemetry.step("rush_start")
	if duel:
		_duel_done = false
		_begin_duel(_duel_floor)
	record_add("runs", 1)
	_count_button_names()
	if event != "" and not Events.active():
		event = ""   # the event ended while on the end screen: a normal run
	if light >= 0 and not LightEvents.live_n(light):
		light = -1   # (round-6 fix 6: a light event that ended: a normal run, its own curses)
		EventHall.forget()
	_event_done = false
	if daily and _daily_date != Curses.today():
		# A new day started while on the end screen: retry on today's Daily Crypt.
		daily = Curses.can_play(Store.owned(), _load_save())
		if daily:
			_begin_daily()
		else:
			_run_hero_id = ""
	elif daily and Curses.retry_waiting(_load_save(), _daily_date):
		_begin_daily()   # (round-2 review fix 3) SECOND TRY: the Official run a first-room fall gave back
	elif daily and not Store.owned():
		# Practice runs come with the Crypt Pass, so TRY AGAIN starts a normal run.
		daily = false
		_run_hero_id = ""
	elif daily:
		_daily_practice = true   # the Official run is used up
		_daily_done = false
	elif not weekly:
		_run_hero_id = ""   # a free trial is one run
	first_run = first_run_pending()   # true only after a first death in the tutorial
	var again_at := fell_room if first_run and fell_room > 0 and fell_room < fell_run.size() else 0
	start_floor = again_floor if _normal_run() else 1
	if start_floor > 1:
		floor_num = start_floor
		_save_start_floor(start_floor)
	_check_newcomer()
	_build_run()
	if again_at > 0:
		_run = fell_run
		_run_ids = fell_ids
	_pick_curses()
	hud.show_hud(true)
	_drop_old_room()   # (hard pass fix 1c)
	_load_room(0, false)
	_apply_armory()
	_relic_counted = false
	_give_relic()
	_catch_up()
	if again_at > 0:
		# Only the blessings the Armory didn't just give back.
		for id in fell_taken:
			for k in int(fell_taken[id]) - int(_taken.get(id, 0)):
				_taken[id] = _taken.get(id, 0) + 1
				Upgrades.apply(id, hero)
	_drop_old_room()   # (the room above only put the hero back on its feet)
	# Repair 19i (re-review seats 21/22/72: TRY AGAIN built two rooms in one frame, the worst
	# room swap left, and the crash note called it "PLAYING, room 1"): a frame for the graphics
	# chip to let the first room go, then the real room a part a frame, as a door's change does.
	loading = "try again: clearing"
	note_spot()
	await get_tree().process_frame
	loading = "try again: building"
	note_spot()
	var pre: Array = await _build_staged(again_at)
	_load_room(again_at, true, pre)
	loading = "try again: first frame"
	note_spot()
	await get_tree().process_frame
	loading = ""
	await _fade(1.0, 0.0, 0.4)
	_mode_banner()


## From the pause menu: give up this run and go back to the title (coins are kept).
func _quit_to_title() -> void:
	if state != State.PAUSED:
		return
	hud.show_pause(false)
	get_tree().paused = false
	if race:
		_race_end(false, true)   # leaving a race is a loss
		_back_to_title(true)
		hud.menu_note("You left the Crypt Race: it counted as a loss.", 4.0, 1.0)
		return
	if first_run:
		Telemetry.step("quit_" + _step_room())
	Telemetry.instance.send("run", run_report("Quit on floor %d, room %d" % [floor_num, _room_index + 1]))
	# Hard-pass fix 3a: QUIT RUN on the Official Daily keeps its score, as a fall does (it was
	# thrown away, while the day had already counted at START).
	var kept_line := ""
	if daily and not _daily_practice:
		var cfg := _load_save()
		_save_score(cfg)
		write_save(cfg)
		kept_line = "Official Daily over: %s points kept." % Hud.thousands(score)
		print("[daily] official run quit on floor %d room %d: score %d kept" % [floor_num, _room_index + 1, score])
	if rush and _rush_beaten > 0:
		kept_line = "Boss Rush over: %d of %d bosses.%s" % [_rush_beaten, _rush_order.size(), " That's your best!" if _rush_new_best else ""]
	_back_to_title()   # (its _save_coins keeps the Bone Road bones)
	if kept_line != "":
		hud.menu_note(kept_line, 4.0, 1.0)


# ---------------------------------------------------------------- speed test

## SPEED TEST (title Settings): one minute of fighting that plays itself (speed_test.gd).
func start_speed_test() -> void:
	if state != State.TITLE or bench or get_node_or_null("SpeedTest"):
		return
	hud.show_settings(false)
	var t := SpeedTest.new()
	t.name = "SpeedTest"
	add_child(t)


## The test's start: like a run's, but with nothing from the Armory, no curses or saved-run
## changes, and the hero that's on the title. Feats are counted as already earned, so none
## is announced (or saved) during the test.
func bench_begin() -> void:
	bench = true
	first_run = false
	daily = false
	_trial_hero = ""
	_run_hero_id = ""
	hud.show_title(false)
	hud.show_armory(false)
	hud.show_pass(false)
	hud.show_daily(false)
	hud.show_hud(true)
	_reset_run_stats()
	curses = []
	_update_score_mult()
	_start_blessing = {}
	_lucky_blessing = {}
	_door = {}
	for f: Dictionary in Feats.LIST:
		_feats_got[f.id] = true


## One of the test's rooms: the same room (the spider nest) on floor `f`, with no skeletons
## of its own (the test brings them). Returns once the room is showing.
func bench_room(f: int) -> void:
	_set_state(State.TRANSITION)
	if Room.current:
		await _fade(0.0, 1.0, 0.25)
	_clear_enemy_attacks()
	floor_num = f
	_build_run()
	_run[0] = Layouts.MEDIUM[0]
	_run_ids[0] = "M0"
	_load_room(0, false)
	_wave_total = 1
	_waves_left = 0
	_wave_pending = false
	hud.set_room(1, 1, false, floor_num)
	hud.set_wave(1, 1)
	hud.banner("Speed test · " + str(Floors.current().name))
	Music.play("dungeon")
	_set_state(State.PLAYING)
	await _fade(1.0, 0.0, 0.25)


## The test's end: back to the title with nothing kept. Coins, records, Mastery points and
## Bone Road bones picked up in the test are dropped, and the save is read again.
func bench_end() -> void:
	if get_tree().paused:
		hud.show_pause(false)
		get_tree().paused = false
	run_coins = 0
	_road_unsaved = 0
	_mastery_unsaved = 0
	_mastery_run = 0
	_mastery_hero = ""
	_feats_unsaved.clear()
	_perfect_total = -1
	coins = int(_load_save().get_value("stats", "coins", coins))
	await _back_to_title()
	_rec_add.clear()
	_rec_max.clear()
	coins = int(_load_save().get_value("stats", "coins", coins))
	hud.set_coins(coins)
	bench = false


## TITLE (or Android Back) on the end screens. A won run stays saved, so CONTINUE on the
## title picks it up again.
func _end_to_title() -> void:
	if not hud.end_visible() or _relic_first(_end_to_title, false):
		return
	if state == State.DEAD:
		_back_to_title()
	elif state == State.VICTORY:
		_back_to_title(true)


## Hard-pass fix 2: coins held back at launch for a room CONTINUE would replay come back when
## that saved run ends without the replay (RunSave.give_back); they used to be deleted.
func _give_back_held(run_coins_now: int) -> void:
	var back := RunSave.give_back(run_coins_now)
	if back <= 0:
		return
	coins += back
	hud.set_coins(coins)
	var cfg := _load_save()
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	print("[coins] %d held coins given back (the saved run ended)" % back)


func _back_to_title(keep_run := false) -> void:
	_set_state(State.TRANSITION)
	_save_coins()
	var mastery_note := _give_mastery_on_title()   # before the hero is made again, in a new color
	if not keep_run and not _side_run():
		_give_back_held(run_coins)
		RunSave.clear()
	if rush and not keep_run:
		RunSave.clear(RunSave.RUSH_PATH)   # (quit from the pause menu, or fallen)
	_closed_note = ""
	_free_end = false
	await _fade(0.0, 1.0, 0.4)
	hud.show_end(false)
	hud.show_pass(false)
	hud.show_omens(false)
	daily = false
	_daily_done = false
	event = ""
	light = -1
	EventHall.forget()
	_event_done = false
	race = false
	dive = false
	_dive_done = false
	quick = false
	_quick_done = false
	# Dec 19 2026 (80-critic review, bug 1): Boss Rush and the Weekly Crypt were never switched
	# off here, so the run built for the title below was still a Boss Rush (one boss room) or the
	# week's crypt, and the next plain PLAY walked into it.
	weekly = false
	rush = false
	_rush_done = false
	_rush_beaten = 0
	duel = false
	_duel_done = false
	_race = null
	_race_live = false
	hud.race_bar.visible = false
	hud.race_surge.visible = false
	_end_surge()
	omens.clear()
	_loop_choice = false
	_omen_choices = []
	_run_hero_id = ""
	_trial_hero = ""
	curses = []
	_score_mult = 1.0
	_hourglass_out = false
	_clear_enemy_attacks()
	if hero:
		hero.queue_free()
		hero = null
	floor_num = 1
	Floors.lobby = Events.active() and not first_run_pending() and unlock_stage() >= CALM_RUNS
	_build_run()
	_drop_old_room()   # (hard pass fix 1c)
	FoeSculpt.forget()   # (and the last floor's skeleton kinds aren't kept at the title)
	_load_room(0, false)
	hero.place_at(Vector3(0, 0, 2))
	_snap_camera()
	# Version 165: after the tutorial, while the screen is black, the rest of the warm-up
	# that a new player's first launch left out (every floor, skeleton and look).
	# Version 221 (v219 review): only when this session hasn't shown the full one yet. After
	# an update a slow phone showed it again after each run (up to 3 times); now the next
	# launch carries on from where it stopped.
	if not Warmup.core_only(_load_save()) and not Warmup.full_tried:
		var warmed: bool = await Warmup.run(false, Warmup.resume_step(_load_save()))
		var wcfg := _load_save()
		Warmup.mark_full(wcfg, warmed)
		write_save(wcfg)
	_title_hero_line(hero.hero_id)
	hud.show_hud(false)
	hud.hide_boss()
	hud.show_hint("")
	_home_visit()
	hud.show_title(true, _best_text(), coins)
	if mastery_note != "":
		hud.set_drops(Drops.waiting(_load_save()))
		hud.menu_note(mastery_note, 4.5, 0.5)
	Music.play(title_track())
	_set_state(State.TITLE)
	_check_pass_lost()
	_settle_events()
	if _to_event:
		_to_event = false
		_open_event()
	await _fade(1.0, 0.0, 0.4)
	_maybe_event_splash()
	_ask_reports_on_title(1.2)   # v591: after a win, the reports question comes here, not over VICTORY
	_ask_reminders_on_title()


## After beating the king: keep your blessings and go one floor deeper, where it's harder.
## Every new floor brings a free reroll; a new loop gives full health and two more.
func _descend() -> void:
	if _free_end or _dive_done or _quick_done or _rush_done or _duel_done:
		return
	_set_state(State.TRANSITION)
	hud.hero_quiet()   # (Dec 17: the last word goes with the room, not into the next floor)
	await _fade(0.0, 1.0, 0.5)
	hud.show_end(false)
	floor_num += 1
	_depth_prize()
	_curse_omen = ""   # a Cursed Door lasts its own floor
	if _door.get("kind", "") != "path":
		_door = {}   # a treasure door before the boss paid out in the boss room
	var new_loop := Loops.loop_end(floor_num - 1) and not rush   # (Boss Rush heals its own way)
	if new_loop:
		hero.heal(hero.max_health)
		if not curses.has("narrow"):   # Narrow Path means no rerolls at all
			rerolls += Loops.LOOP_REROLLS
	elif not rush:   # (repair 19i, seat 13: Boss Rush heals its own way only, in _rush_next; both gave ~65% back)
		# 30% back, and never fewer than 60% to start the floor: a hero who scraped past the
		# boss used to walk into a harder floor's first room on a sliver and die there
		# (run reports: Rogue 25/100 after the Lich, dead in floor 3's first room).
		hero.heal(maxf(hero.max_health * 0.3, hero.max_health * 0.6 - hero.health))
		if not curses.has("narrow"):
			rerolls += 1
	_build_run()
	loading = "new floor %d: clearing" % floor_num
	note_spot()
	_drop_old_room()   # (hard pass fix 1c: the boss room goes before the new floor comes in)
	# 80-critic review fix 2 (Dec 19): a new floor is the biggest change (all new props, new
	# skeletons, a new centre piece). On a phone with little memory the last floor's props go
	# too (they only went when a run began from the title), and the graphics chip gets a frame
	# to let go of the boss room before the new floor is made, as a door's change does.
	if low_memory_phone():
		Art.forget_places()
	await get_tree().process_frame
	loading = "new floor %d: building" % floor_num
	note_spot()
	var pre: Array = await _build_staged(0)
	_give_relic()   # (the one the floor's win just gave)
	if _warm_second and not Warmup.full_tried:
		# (Dec 23 2026: a new player's launch prepared the tutorial only; the rest of what the
		# first floors draw is prepared here, once, behind the black screen before floor 2)
		_warm_second = false
		_light_room(Floors.current())
		hero.place_at(Vector3(0, 0, 2))   # (the middle: everything stands round them, in view)
		_snap_camera()
		await Warmup.run(true, 0, Warmup.Part.SECOND)
		loading = "new floor %d: building" % floor_num
	var t0 := Time.get_ticks_usec()
	_load_room(0, true, pre)
	_note_build(0, (Time.get_ticks_usec() - t0) / 1000.0)
	loading = "new floor %d: first frame" % floor_num
	note_spot()
	_show_gifts()
	var loop := Loops.loop_of(floor_num)
	hud.banner(("Loop %d · " % loop if loop > 1 else "") + "Floor %d: %s" % [floor_num, Floors.current().name], Floors.current().banner)
	var partner := Floors.remix_partner(floor_num)
	if partner >= 0:
		# Version 299: the remix names the danger that has come along.
		print("[run] remix: %s + %s" % [Floors.current().name, Floors.DANGER_WORD[partner]])
		get_tree().create_timer(2.2, false).timeout.connect(func():
			if state == State.PLAYING:
				hud.callout("+ " + str(Floors.DANGER_WORD[partner]).to_upper() + "!", Color(1.0, 0.6, 0.3)))
	if new_loop and not omens.is_empty():
		hud.tip("LOOP %d  ·  Score x%s\nOmens: %s" % [loop, _mult_text(_score_mult), Loops.names(omens)], 4.0, 1.8)
	await get_tree().process_frame
	loading = ""
	await _fade(1.0, 0.0, 0.5)


## 80-critic review fix 3 (Dec 19, "a long chase": "after floor 10 nothing new is ever
## earned for going deeper; the day-30 player stops on day 38"): the first time a plain run
## reaches each of these floors it pays coins and a Bone Drop, with a banner.
const DEPTH_PRIZES := {12: 2000, 15: 4000, 20: 8000, 25: 15000, 30: 25000}
const DEPTH_SECTION := "depth"

func _depth_prize() -> void:
	if not _normal_run() or not DEPTH_PRIZES.has(floor_num):
		return
	var cfg := _load_save()
	if bool(cfg.get_value(DEPTH_SECTION, str(floor_num), false)):
		return
	cfg.set_value(DEPTH_SECTION, str(floor_num), true)
	var n := int(DEPTH_PRIZES[floor_num])
	Drops.add(cfg)   # (not _earn_drop: a run's drop limit doesn't take this one away)
	# Repair 19i (re-review of 19h, seats 9/11/79): straight into the purse, in the same save
	# write as its "taken" mark. Through add_coins it was run coins, so the Pass bank and the
	# day bonus paid it again at the run's end, and a crash before the next save lost it.
	coins += n
	record_add("coins", n)
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	hud.set_coins(coins)
	_save_coins()
	print("[run] depth prize: floor %d, %d coins and a Bone Drop" % [floor_num, n])
	get_tree().create_timer(3.4, false).timeout.connect(func():
		if state == State.PLAYING:
			Sfx.play("chest_rattle", 0.8)
			hud.banner("DEPTH PRIZE: +%s coins + Bone Drop" % Hud.thousands(n), Hud.GOLD))


## The next depth prize this save hasn't taken: [floor, coins], or [] when all are taken.
static func next_depth_prize(cfg: ConfigFile) -> Array:
	var keys := DEPTH_PRIZES.keys()
	keys.sort()
	for f: int in keys:
		if not bool(cfg.get_value(DEPTH_SECTION, str(f), false)):
			return [f, int(DEPTH_PRIZES[f])]
	return []


## A plain run: not the tutorial, a Daily Crypt, an event, a Crypt Race, the Free Dive or the
## speed test. Only these can start deeper (version 309).
func _normal_run() -> bool:
	return not (first_run or daily or event != "" or race or _side_run() or bench)


## The start floors this save has opened: floor 1, and every checkpoint floor already reached
## (floors past the free crypt only with the Crypt Pass).
func start_checkpoints(cfg: ConfigFile = null) -> Array:
	if cfg == null:
		cfg = _load_save()
	var best := int(cfg.get_value("stats", "best_floor", 1))
	var out := []
	for f: int in CHECKPOINTS:
		if f == 1 or (f <= best and (f <= Store.FREE_FLOORS or Store.owned(cfg))):
			out.append(f)
	return out


## The start floor picked on the title (the deepest open one at or above it).
func chosen_start(cfg: ConfigFile = null) -> int:
	if cfg == null:
		cfg = _load_save()
	var want := int(cfg.get_value("settings", "start_floor", 1))
	var out := 1
	for f: int in start_checkpoints(cfg):
		if f <= want:
			out = f
	return out


func _save_start_floor(f: int) -> void:
	var cfg := _load_save()
	cfg.set_value("settings", "start_floor", f)
	write_save(cfg)


## The title's start-floor button: "" while only floor 1 is open.
func start_text() -> String:
	if first_run_pending() or start_checkpoints().size() <= 1:
		return ""
	return "START ON FLOOR %d  >" % chosen_start()


## A tap on the start-floor button: the next open floor (back to 1 after the deepest).
func cycle_start_floor() -> void:
	if state != State.TITLE:
		return
	var open := start_checkpoints()
	var i := open.find(chosen_start())
	var next: int = open[(i + 1) % open.size()]
	_save_start_floor(next)
	Sfx.play("click")
	hud.show_title(true, _best_text(), coins)


## TRY AGAIN after a fall: the deepest open start floor at or above the floor of the fall,
## so a fall on floor 4 tries again from floor 3, not floor 1.
func _retry_floor() -> int:
	if not _normal_run():
		return 1
	var out := 1
	for f: int in start_checkpoints():
		if f <= floor_num:
			out = f
	return out


## A deeper start's blessings: CATCHUP_GIFTS random ones and a reroll for each floor skipped,
## and full health (the skipped floors' gifts and hearts).
func _catch_up() -> void:
	if floor_num <= 1 or not _normal_run() or hero == null:
		return
	var skipped := floor_num - 1
	var names := []
	for i in skipped * CATCHUP_GIFTS:
		var g := Upgrades.roll(_taken, 4, false, "", false, null).filter(func(x: Dictionary) -> bool:
			return x.rarity != "synergy" and not x.has("pact") and not x.get("endless", false))
		if g.is_empty():
			break
		var u: Dictionary = g[0]
		_taken[u.id] = _taken.get(u.id, 0) + 1
		Upgrades.apply(u.id, hero)
		names.append(Upgrades.title_of(u))
	if not curses.has("narrow"):
		rerolls += skipped
	hero.heal(hero.max_health)
	print("[run] start on floor %d: %s" % [floor_num, ", ".join(names)])
	# (759 review fix 5: "24 blessings" beside a row of 18: the row shows each blessing once,
	# a stacked one with its count, so the line counts them the same way)
	var line := "Floor %d start: %d blessings for the road" % [floor_num, _taken.size()]
	get_tree().create_timer(2.4, false).timeout.connect(func(): hud.banner(line, Color(1.0, 0.82, 0.3)))


## A run that leaves a saved run, the records and the leaderboard alone: the Free Dive
## (version 280) and Quick Play (version 310).
func _side_run() -> bool:
	return dive or quick or rush or duel


## A rematch's blessings to start. (Measured with the robot: with four on every floor the King
## fell in 10 s and the Forgemaster in 1:55; a normal run brings far more to the deep bosses.)
static func duel_gifts(f: int) -> int:
	return 3 + f / 2


## A rematch with the boss of floor `f` begins: the time to beat is read once, for the clock.
func _begin_duel(f: int) -> void:
	_duel_floor = f
	_rush_clock_t = 0.0
	_boss_time_was = BoneTavern.best_time(_load_save(), BoneTavern.TROPHIES[f - 1], true)
	Telemetry.step("rematch_start")


## Version 310: Quick Play opens with the second run (unlock stage 2), as the Pass row does.
func quick_open(cfg: ConfigFile = null) -> bool:
	return not first_run_pending() and unlock_stage(cfg) >= HomeSteps.MODES


## MODES > BOSS RUSH starts one (Dec 16 2026).
func start_rush() -> void:
	if state != State.TITLE or not rush_open():
		return
	Sfx.play("click")
	hud.show_modes(false)
	if not BossRush.saved(Store.owned()).is_empty():
		_continue_rush()
		return
	_rush_requested = true
	_start_run()


## Dec 25 2026: a Boss Rush is one long run (ten bosses, five minutes), and a phone call or the
## phone closing the game lost all of it. It is saved as each boss falls and as each next one's
## room opens, in a file of its own (a saved run stays as it is), and MODES > BOSS RUSH goes on
## from the boss it stood at. `won`: saved as a boss falls, before the health and the blessing
## that come with the next room.
func _save_rush(won: bool) -> void:
	if hero == null or hero.dead:
		return
	RunSave.write({"order": _rush_order.duplicate(), "beaten": _rush_beaten, "splits": _rush_splits.duplicate(),
		"time": _run_time, "won": won, "hero_id": hero.hero_id, "hero": RunSave.hero_state(hero), "taken": _taken.duplicate(),
		"score": score, "kills": _kills, "run_coins": run_coins, "relic_counted": _relic_counted, "best": _rush_new_best}, RunSave.RUSH_PATH)


## The phone puts the game away in the middle of a rush: its clock runs on from here, so the
## seconds already fought against this boss still count when the fight starts again.
func _keep_rush_clock() -> void:
	if not rush or _rush_done or hero == null or not is_instance_valid(hero) or hero.dead:
		return
	var s := RunSave.read(RunSave.RUSH_PATH)
	if s.is_empty() or int(s.get("beaten", 0)) != _rush_beaten or _run_time <= float(s.time):
		return
	s.time = _run_time
	RunSave.write(s, RunSave.RUSH_PATH)


## The title says once where a rush the phone closed can be found.
func _note_saved_rush() -> void:
	var s := BossRush.saved(Store.owned())
	if s.is_empty() or bool(s.get("noted", false)) or _closed_note != "":
		return
	s.noted = true
	RunSave.write(s, RunSave.RUSH_PATH)
	_closed_note = "Your Boss Rush is saved: MODES goes on at boss %d of %d" % [int(s.beaten) + 1, (s.order as Array).size()]


## Back into a saved Boss Rush, at the door of the boss it stood at (as _continue_run does it).
func _continue_rush() -> void:
	if state == State.TITLE and _relic_first(_continue_rush, false):
		return
	var s := BossRush.saved(Store.owned())
	if s.is_empty() or state != State.TITLE:
		return
	Floors.lobby = false
	first_run = false
	_tutorial_requested = false
	_after_tutorial = false
	wakes = 0
	_gift_names = []
	race = false
	dive = false
	quick = false
	weekly = false
	duel = false
	daily = false
	event = ""
	light = -1
	EventHall.forget()
	_run_hero_id = ""
	rush = true
	_rush_done = false
	_rush_new_best = bool(s.get("best", false))
	_rush_order = (s.order as Array).duplicate()
	_rush_beaten = int(s.beaten)
	_rush_splits = (s.splits as Array).duplicate()
	hud.show_title(false)
	hud.show_armory(false)
	hud.show_pass(false)
	hud.show_daily(false)
	hud.show_hud(true)
	_reset_run_stats()
	_check_newcomer()
	_pick_curses()   # (none, as in any side run)
	_taken = (s.taken as Dictionary).duplicate()
	score = int(s.score)
	run_coins = int(s.run_coins)
	_kills = int(s.kills)
	_run_time = float(s.time)
	start_floor = 1
	var cfg := _load_save()
	vault = Armory.vault_owned(cfg)
	heart_bonus = Armory.heart_bonus(cfg)
	_read_armory_bonus(cfg)
	_build_run()
	if hero:
		hero.queue_free()
		hero = null
	_swap_hero(str(s.hero_id))
	RunSave.apply_hero(hero, s.hero)
	_relic_counted = bool(s.get("relic_counted", false))
	_give_relic()
	_continued_floor = floor_num
	var gift := ""
	if bool(s.get("won", false)):
		hero.heal(maxf(hero.max_health * BossRush.HEAL, hero.max_health * 0.5 - hero.health))
		gift = _free_blessing()
		_save_rush(false)
	Telemetry.step("rush_back")
	_go_to_room(0)
	hud.tip("BOSS RUSH GOES ON  ·  %s\n%s" % [BossRush.saved_line(s), ("New blessing: " + gift) if gift != "" else "Next: the " + BossRush.boss_name(floor_num)], 4.0, 1.2)
	print("[rush] goes on at boss %d of %d (%s), %.1f s, hp %d/%d" % [_rush_beaten + 1, _rush_order.size(), BossRush.boss_name(floor_num), _run_time, hero.health, hero.max_health])


func rush_open(cfg: ConfigFile = null) -> bool:
	if cfg == null:
		cfg = _load_save()
	return not first_run_pending() and _best_boss(cfg) >= BossRush.OPEN_BOSS


## Between two Boss Rush fights: a little health back, one more blessing, the next place's boss.
func _rush_next() -> void:
	await _descend()
	if not rush or hero == null or hero.dead:
		return
	hero.heal(maxf(hero.max_health * BossRush.HEAL, hero.max_health * 0.5 - hero.health))
	var gift := _free_blessing()
	_save_rush(false)
	hud.tip("BOSS %d OF %d  ·  %s  ·  %s\n%s" % [_rush_beaten + 1, _rush_order.size(), BossRush.boss_name(floor_num).to_upper(), BossRush.clock(_run_time),
		("New blessing: " + gift) if gift != "" else "Keep going!"], 3.0, 0.6)
	_form_as_room_opens()   # (this gift may be a form's other half)


## One more blessing, picked and put on by itself (Boss Rush, Quick Play's waves). Its title.
func _free_blessing() -> String:
	var g := Upgrades.roll(_taken, 4, false, "", false, null).filter(func(x: Dictionary):
		return x.rarity != "synergy" and not x.has("pact") and not str(x.id) in Events.HUNT_NO_GIFT)
	if g.is_empty():
		return ""
	var u: Dictionary = g[0]
	_taken[u.id] = _taken.get(u.id, 0) + 1
	Upgrades.apply(u.id, hero)
	if quick:   # (Quick Play's waves never stop: the form comes without its screen; Boss Rush's next room shows it)
		var f := _take_form()
		if not f.is_empty():
			Fx.magic(hero.center(), Upgrades.color(f), 40)
			Fx.shockwave(hero.global_position, Upgrades.color(f), 5.0, 0.6)
			Sfx.play("boom", 0.7, 0.9)
			hud.banner.call_deferred("FINAL FORM: %s!" % str(f.title).to_upper(), Upgrades.color(f))
	return Upgrades.title_of(u)


## Quick Play's room, while its clock runs.
func stand_on() -> bool:
	return quick and not weekly and _stand_kills < 0 and not _in_boss_room() and _wave_total > 1


## The stand's clock, every frame of the fight: the room line's time and count, the last
## seconds' ticks, a new wave when the last one is old, and the end at 0:00.
func _stand_step(delta: float) -> void:
	_stand_left = maxf(0.0, _stand_left - delta)
	_stand_wave_t += delta
	_stand_clock_t -= delta
	if _stand_clock_t <= 0.0:
		_stand_clock_t = 0.2
		hud.set_rush_clock("%s · %d DOWN" % [BossRush.clock(ceilf(_stand_left)), _kills], _stand_left <= 10.0)
	var sec := ceili(_stand_left)
	if sec != _stand_tick:
		_stand_tick = sec
		if sec == 10:
			hud.callout("10 SECONDS!", Color(1.0, 0.6, 0.35), true)
		if sec <= 5 and sec > 0:
			Sfx.play("click", 0.8, 1.0 + 0.08 * (5 - sec))
	if _stand_left <= 0.0:
		_stand_end()
	elif not _wave_pending and _stand_left > 2.0 and (alive_enemies <= 2 or (_stand_wave_t >= STAND_PUSH and alive_enemies <= STAND_ROOM)):
		_wave_pending = true
		_next_wave()


## 0:00: the rest crumble, the count is kept, and the boss is next.
func _stand_end() -> void:
	_stand_kills = _kills
	hud.set_rush_clock("%d DOWN" % _stand_kills)
	_waves_left = 0
	_wave_pending = true   # (so the crumbling ones don't end the room one by one)
	for a: Actor in Actor.all.duplicate():
		if a is Enemy and not a.dead:
			(a as Enemy).crumble()
	_wave_pending = false
	alive_enemies = 0
	_note_stand()
	print("[quick] time: %d down, wave %d, blessings %s, health %d/%d" % [_stand_kills, _stand_wave, _taken, roundi(hero.health) if hero else 0, roundi(hero.max_health) if hero else 0])
	hud.callout("TIME!  %d DOWN" % _stand_kills, Color(1.0, 0.85, 0.35), true)
	if hero and not hero.dead:
		hero.heal(hero.max_health * STAND_BREATH)
	_finish_room(hero.global_position if hero else Vector3.ZERO)


## Keeps the most skeletons put down in one stand (a fall before 0:00 counts what it got).
func _note_stand() -> void:
	var n := _stand_kills if _stand_kills >= 0 else _kills
	var cfg := _load_save()
	_stand_was = int(cfg.get_value(QUICK_SECTION, "stand_best_%d" % floor_num, 0))
	_stand_new = n > _stand_was
	if _stand_new:
		cfg.set_value(QUICK_SECTION, "stand_best_%d" % floor_num, n)
		write_save(cfg)


## The end screen's big count: [the number, the line under it, a new best].
func _stand_big() -> Array:
	var n := _stand_kills if _stand_kills >= 0 else _kills
	return ["%d DOWN" % n, "NEW BEST!  (was %d)" % _stand_was if _stand_new and _stand_was > 0
			else ("The count to beat in this place" if _stand_new else "Best here  %d" % _stand_was), _stand_new]


## MODES > WEEKLY CRYPT starts the week's crypt (fixes 4b + 5, Dec 16 2026).
func start_weekly() -> void:
	if state != State.TITLE or not quick_open():
		return
	Sfx.play("click")
	hud.show_modes(false)
	_weekly_requested = true
	_start_run()


## The week's hero, and one more try counted.
func _begin_weekly() -> void:
	_run_hero_id = Weekly.hero(_weekly_key)
	_weekly_new_best = false
	_week_rule = str(Weekly.rule(_weekly_key).id)
	_weekly_mug = 0
	_weekly_mug_new = false
	_weekly_first = false
	_weekly_speed = 0
	var cfg := _load_save()
	Weekly.add_try(cfg, _weekly_key)
	write_save(cfg)


## The rule of the week this run is played with ("" outside the Weekly Crypt).
func week_rule() -> String:
	return _week_rule if weekly else ""


## "New best this week!" or "Your best this week: 1,240" on the end screen, and the next mug.
func _weekly_best_line() -> String:
	var cfg := _load_save()
	var b := Weekly.best(cfg, _weekly_key)
	var line := "" if _weekly_new_best else ("Your best this week: %s  (try %d)" % [Hud.thousands(b), Weekly.tries(cfg, _weekly_key)] if b > 0 else "Try %d this week" % Weekly.tries(cfg, _weekly_key))   # (a new best says so under the score)
	var next := Weekly.next_mug(Weekly.mug(cfg, _weekly_key), _weekly_key)
	return line + ("\n" if line != "" and next != "" else "") + next


## The title's QUICK PLAY button starts one.
func start_quick() -> void:
	if state != State.TITLE or not quick_open():
		return
	Sfx.play("click")
	_quick_requested = true
	_tavern_go("play", _start_run)


## A place already reached (the ten places at most; the Crypt Pass's floors with the Pass),
## never the one played last, so Quick Play after Quick Play moves around the crypt.
func quick_floor(cfg: ConfigFile = null) -> int:
	if cfg == null:
		cfg = _load_save()
	var best := int(cfg.get_value("stats", "best_floor", 1))
	var top := mini(best, QUICK_MAX_FLOOR)
	if not Store.owned(cfg):
		top = mini(top, Store.FREE_FLOORS)
	top = maxi(top, 1)
	var last := int(cfg.get_value(QUICK_SECTION, "last_floor", 0))
	var f := randi_range(1, top)
	if top > 1 and f == last:
		f = (f % top) + 1
	cfg.set_value(QUICK_SECTION, "last_floor", f)
	write_save(cfg)
	return f


## Today's Quick Play wins so far, and whether this win still pays a Bone Drop (the day's
## first QUICK_DROPS do). Counts the win either way (the caller saves `cfg`).
func _quick_drop(cfg: ConfigFile) -> bool:
	var day := Curses.today()
	var wins := quick_wins(cfg) if str(cfg.get_value(QUICK_SECTION, "day", "")) == day else 0
	cfg.set_value(QUICK_SECTION, "day", day)
	cfg.set_value(QUICK_SECTION, "wins", wins + 1)
	cfg.set_value(QUICK_SECTION, "total", int(cfg.get_value(QUICK_SECTION, "total", 0)) + 1)
	return wins < QUICK_DROPS


func quick_wins(cfg: ConfigFile = null) -> int:
	if cfg == null:
		cfg = _load_save()
	if str(cfg.get_value(QUICK_SECTION, "day", "")) != Curses.today():
		return 0
	return int(cfg.get_value(QUICK_SECTION, "wins", 0))


## The win screen's line: whether this win paid one of the day's Bone Drops.
func _quick_text(cfg: ConfigFile) -> String:
	if weekly:
		return "Bone Drop opened  (first clear this week)" if _weekly_first else ""
	var wins := quick_wins(cfg)
	if wins <= QUICK_DROPS:
		return "Bone Drop opened  (Quick Play drop %d of %d today)" % [wins, QUICK_DROPS]   # (v688: opened out of the boss's chest)
	return "Coins, bones and Mastery count.\nQuick Play's Bone Drops come back tomorrow."


## Version 311: today's goals (today.gd). Goals finished since the last end screen, for its lines.
var _today_done: Array = []


## Banks today's goal progress into `cfg` (called by _save_coins, which saves it): each goal
## just finished pays Today.GOAL_COINS and gets a banner (and a line on the next end screen).
func _bank_today(cfg: ConfigFile) -> void:
	if bench:
		Today.pending.clear()
		return
	if not _rep.is_empty():
		Today.best("chain", roundi(float(_rep.get("best_chain", 1.0)) * 10.0))
	if first_run_pending():
		return   # (kept in `pending` until the tutorial is won: the goals show from then)
	var done: Array = Today.bank(cfg)
	if done.is_empty():
		return
	coins += Today.GOAL_COINS * done.size()
	hud.set_coins(coins)
	_today_done.append_array(done)
	var all: bool = Today.done_count(cfg) >= Today.COUNT
	for g: Dictionary in done:
		print("[today] goal done: %s (+%d coins)%s" % [g.text, Today.GOAL_COINS, "  ALL DONE: chest ready" if all else ""])
	if state == State.PLAYING or state == State.UPGRADE or state == State.TRANSITION:
		# Release check (Dec 16 2026): "TODAY'S GOAL DONE!  Clear a room without a hit  +100
		# coins" was cut off at "without a" on every phone (the screen is 540 wide to the game),
		# and the all-done case put a second line in a one-line strip. One short line now; the
		# coins show on the counter and the end screen.
		var line := "GOAL DONE: %s" % str(done[0].text)
		if all:
			line = "ALL 3 GOALS DONE: Today Chest in REWARDS"
		hud.banner(line, Color(0.55, 1.0, 0.6))
		Sfx.play("coin", 1.2)


## 40-critic review of 759, fix 4 ("the end screen should pay off: Today goals and Feat
## ticks"): up to `most` lines for what this run moved on but did not finish, closest to done
## first: "Today: Clear 12 rooms  7 / 12", "Centurion Feat  46 / 150". Their first number
## counts up on the end screen like the coins.
func _progress_lines(most := 2) -> String:
	if first_run or _side_run() or bench:
		return ""
	var cfg := _load_save()
	var rows := []
	for g: Dictionary in Today.goals(cfg):
		var now := Today.have(cfg, str(g.id))
		if now > int(_today_start.get(str(g.id), now)) and not Today.done(cfg, g):
			rows.append([float(now) / maxf(1.0, float(g.need)), "Today: %s  %s" % [str(g.text), Today.progress_text(cfg, g)]])
	for f: Dictionary in Feats.LIST:
		if not f.has("stat") or Feats.done(cfg, str(f.id)) or str(f.stat) in ["streak", "heroes", "mastery"]:
			continue
		var b := Feats.best(cfg, str(f.stat))
		if b > int(_feat_start.get(str(f.stat), b)):
			rows.append([float(b) / maxf(1.0, float(f.goal)), "%s Feat  %s" % [str(f.name), Feats.progress(cfg, f).trim_prefix("best ")]])
	# (fix 3, Dec 19: the next depth prize, once a run gets past floor 7)
	var dp := next_depth_prize(cfg)
	if not dp.is_empty() and _normal_run() and floor_num >= 8:
		rows.append([float(floor_num) / float(dp[0]), "Depth prize: reach floor %d for %s coins" % [int(dp[0]), Hud.thousands(int(dp[1]))]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var out := ""
	for r: Array in rows.slice(0, most):
		out += "\n" + str(r[1])
	return out


## Round-2 review fix 5: the run's skill on the end screen, "Best chain  x2.4  ·  Perfect
## dashes  3" (the chain always with its decimal, so the tally shows it at once and never
## counts "x0" up to "x3").
func _skill_line() -> String:
	if _rep.is_empty():
		return ""
	var best := float(_rep.get("best_chain", 1.0))
	var perfect := int(_rep.get("perfect", 0)) if dash_unlocked() else 0
	if best < 1.05 and perfect <= 0:
		return ""   # (no chain and no perfect dash: an x1.0 tile says nothing)
	# A BEST CHAIN tile beside TIME and SKELETONS where there is room (Hud.END_TILES), its
	# perfect dashes the small note under it; a plain line under the tiles where there isn't.
	var out := "\nBest chain  x%.1f" % best
	# (round-4 fix 1: how long the chain was hot, the end screen's proof that it was used)
	if _hot_chain_t >= 1.0:
		out += "  (%d s at x2+)" % roundi(_hot_chain_t)
	if perfect > 0:
		out += "  (%d perfect dash%s)" % [perfect, "" if perfect == 1 else "es"]
	return out


## The end screen's lines for the goals finished this time, then cleared.
func _today_lines() -> String:
	if _today_done.is_empty():
		return ""
	var out := ""
	for g: Dictionary in _today_done:
		out += "\nToday's goal done: %s  +%d coins" % [str(g.text), Today.GOAL_COINS]
	_today_done.clear()
	var cfg := _load_save()
	if Today.chest_ready(cfg):
		out += "\nAll 3 done: open the Today Chest in REWARDS!"
	return out


## REWARDS > TODAY'S GOALS > OPEN THE CHEST.
func open_today_chest() -> void:
	var cfg := _load_save()
	if not Today.open_chest(cfg):
		return
	coins += Today.CHEST_COINS
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	hud.set_coins(coins)
	Sfx.play("victory")
	print("[today] chest opened: +%d coins, +1 Bone Drop" % Today.CHEST_COINS)
	hud.today_opened(Today.CHEST_COINS)
	_ask_reminders_after_chest()


## Round-6 fix 6: GO on the day's mode goal closes REWARDS and opens that mode.
func _today_go(id: String) -> void:
	if state != State.TITLE:
		return
	var cfg := _load_save()
	if not Today.mode_open(id, cfg):
		return
	hud.show_today(false)
	if hud.rewards_visible():
		hud.show_rewards(false)
	match id:
		"daily":
			_open_daily()
		"race":
			_open_race()
		"event":
			if Events.active():
				_open_event()
			else:
				_open_light()
		"quick":
			start_quick()


## Round-6 fix 6: a light event's screen (its title chip, or GO on its Today goal).
func _open_light() -> void:
	if state != State.TITLE or (LightEvents.current().is_empty() and LightEvents.coming().is_empty()):
		return
	hud.show_light(true)


## Claims step `i` of the light event's road.
func _claim_light(i: int) -> void:
	var e := LightEvents.current()
	var cfg := _load_save()
	var got := LightEvents.claim(cfg, e, i)
	if got.is_empty():
		return
	coins += int(got.get("coins", 0))
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	hud.set_coins(coins)
	hud.set_drops(Drops.waiting(cfg))
	Sfx.play("coin" if str(got.kind) == "coins" else "victory", 1.1)
	match str(got.kind):
		"coins":
			hud.banner(("You have that look: +%d coins instead" if got.get("had", false) else "+%d coins") % int(got.coins), Hud.GOLD)
		"drop":
			hud.banner("+%d Bone Drop%s: open %s in REWARDS" % [int(got.n), "" if int(got.n) == 1 else "s", "it" if int(got.n) == 1 else "them"], Hud.GOLD)
		"look":
			if LightEvents.own_look(e):
				_reveal_light_look(cfg, e)
			else:
				hud.banner("NEW LOOK: %s!  Wear it in Style." % LightEvents.look_label(cfg, e), Hud.GOLD)
	print("[light] claimed step %d of %s: %s" % [i + 1, str(e.name), str(got)])
	if hud.light_visible():
		hud.refresh_light()


## The outfit only this event gives: the hero in it on the pedestal, with WEAR IT.
func _reveal_light_look(cfg: ConfigFile, e: Dictionary) -> void:
	var id := hero.hero_id if hero else Heroes.selected(cfg)
	var lk: Array = e.look
	var picks := HeroStyle.picks(cfg, id)
	for slot: String in HeroStyle.PASS_SLOTS:
		if picks.get(slot, "") == HeroStyle.pass_key(slot):
			picks[slot] = ""
	picks = HeroStyle.with_look(picks, str(lk[0]), str(lk[1]))   # (its own hood too, as WEAR IT puts it on)
	hud.reveal_light({"head": str(e.name), "name": HeroStyle.item_label(id, str(lk[0]), str(lk[1])), "look": lk, "hero": id,
		"text": "All %d rooms cleared" % int(LightEvents.STEPS[-1].at), "label": HeroStyle.item_label(id, str(lk[0]), str(lk[1])),
		"won": "Only %s gives it." % LightEvents.the(e), "preview": HeroStyle.dressed(Heroes.get_hero(id), picks)})


## Round-6 fix 6 ("reasons to come back"): the reminders question at a happy moment, right
## after the first Today Chest opens, while tomorrow's goals are on the player's mind (the
## keeping critics: with reminders off, the night-before streak warning reaches nobody, and
## the title only asked after two boss wins). Once, like the title's question, which stays as
## the fallback; never over the reports question.
func _ask_reminders_after_chest() -> void:
	var cfg := _load_save()
	if PhoneReminders.asked(cfg) or cfg.has_section_key("settings", PhoneReminders.KEY):
		return
	if Telemetry.configured() and not cfg.has_section_key("settings", "reports"):
		return   # (the reports question comes first; the title asks this one later)
	await get_tree().create_timer(2.4, true, false, true).timeout
	cfg = _load_save()
	if not hud.today_visible() or hud.reports_ask_visible() or hud.reminders_ask_visible() \
			or PhoneReminders.asked(cfg) or cfg.has_section_key("settings", PhoneReminders.KEY):
		return
	cfg.set_value("settings", PhoneReminders.ASKED, true)   # asked once, whatever the answer
	write_save(cfg)
	hud.show_reminders_ask(true, "", true)


## Version 169: the 3-room tutorial gives 2 blessings where the old 5 rooms gave 5. Going
## on to floor 2 straight after it adds the 3 missing ones, so floor 2 isn't harder than before.
const TUTORIAL_GIFTS := 3
const EARLY_RUNS := 4   # (round 6: the tutorial and the next three runs end on the quiet death screen)
## The gifts' names, for floor 2's banner (saved with the run, so CONTINUE shows it too).
var _gift_names: Array = []

## Given on the tutorial's win screen (version 211; it was on the way down to floor 2, so a
## player who went to the title first never got them).
func _tutorial_gifts() -> void:
	if not _after_tutorial or hero == null:
		return
	var names: Array[String] = []
	# Version 306: three different cards that change how the hero fights (Upgrades.roll_gifts),
	# not three random ones (mostly number cards, sometimes one twice).
	for u: Dictionary in Upgrades.roll_gifts(_taken, TUTORIAL_GIFTS):
		_taken[u.id] = _taken.get(u.id, 0) + 1
		Upgrades.apply(u.id, hero)
		names.append(Upgrades.title_of(u))
	hero.heal(hero.max_health)   # and a full heal: the old tutorial's 5 rooms dropped more hearts
	_gift_names = names.duplicate()
	if not names.is_empty():
		print("[run] Gifts for the road: " + ", ".join(names))


## The gifts' banner as floor 2 starts (straight down, or by CONTINUE).
func _show_gifts() -> void:
	if floor_num != 2 or _gift_names.is_empty():
		_gift_names = []
		return
	var line := "Gifts for the road: " + ", ".join(_gift_names)
	_gift_names = []
	get_tree().create_timer(1.6, false).timeout.connect(func(): hud.banner(line, Color(1.0, 0.82, 0.3)))


## The coins BANK AND LEAVE pays on top of the run's own.
func _bank_bonus() -> int:
	return roundi(run_coins * (Loops.BANK_BONUS + Loops.OMEN_BANK * Loops.total(omens)))


## BANK AND LEAVE at the end of a loop: the run ends here, paying its coins again (and a
## quarter more for each Omen).
func _bank_run() -> void:
	if state != State.VICTORY or not _loop_choice:
		return
	var bonus := _bank_bonus()
	_loop_choice = false
	_claim_day_bonus()   # before the bank adds to this run's coins
	add_coins(bonus)
	Sfx.play("upgrade")
	print("[run] banked after loop %d: +%d coins, %d in all" % [Loops.loop_of(floor_num), bonus, coins])
	_count_relic_run()
	if not _relic_first(_back_to_title, false):
		_back_to_title()


## DESCEND DEEPER at the end of a loop: first pick one of three Omens.
func _open_omens() -> void:
	if state != State.VICTORY or not _loop_choice:
		return
	Sfx.play("click")
	if _omen_choices.is_empty():
		_omen_choices = Loops.choices()   # kept if the player backs out, so BACK can't reroll them
	hud.show_omens(true, _omen_choices, Loops.loop_of(floor_num) + 1, Loops.names(omens))


func _pick_omen(id: String) -> void:
	if state != State.VICTORY or not _loop_choice or Loops.get_omen(id).is_empty():
		return
	Sfx.play("upgrade")
	omens[id] = int(omens.get(id, 0)) + 1   # v219 review: a Cursed Door's Omen is not saved into the loop's
	_omen_choices = []
	_loop_choice = false
	_update_score_mult()
	hud.show_omens(false)
	print("[run] omen %s, now %s, score x%s" % [id, Loops.names(omens), _mult_text(_score_mult)])
	_descend()


## A run saved on the end-of-loop screen comes back to that screen.
func _resume_loop_end() -> void:
	_drop_old_room()   # (hard pass fix 1c: the title room goes first)
	_load_room(_run.size() - 1, false)
	_set_state(State.VICTORY)
	if not Store.owned() and floor_num >= Store.FREE_FLOORS:
		# Floor 5 cleared without the Crypt Pass: its offer again; buying it carries on.
		_free_end = true
		hud.show_end(true, true, "Run continued.\n\n" + _free_end_text(),
			"", false, score, int(_load_save().get_value("stats", "best_score", 0)), true)
		return
	_loop_choice = true
	hud.show_end(true, true, "Run continued.\n\n" + _loop_text(), "", false, score, int(_load_save().get_value("stats", "best_score", 0)))
	hud.show_end_loop(true, _bank_bonus(), Loops.loop_of(floor_num) + 1)


func _free_end_text() -> String:
	return "You beat the free crypt!\nBelow lies the Drowned Vault.\nThe Crypt Pass opens floor %d and beyond.\nThis run stays saved until you get it." % (floor_num + 1)


## Version 280: true while this save can still take its one Free Dive (no Crypt Pass, past
## the first runs, and the Tidecaller's room not reached in a dive yet).
func dive_ready(cfg: ConfigFile = null) -> bool:
	if cfg == null:
		cfg = _load_save()
	return not Store.owned(cfg) and unlock_stage(cfg) >= 2 and not bool(cfg.get_value("pass", "dive_used", false)) \
		and dive_tries_left(cfg) > 0


## Review fix 1 (build 295): a fall before the Tidecaller used to leave the Free Dive for
## another go, as often as you liked, and the coins from it were kept (a free floor-6 farm).
## Now it has three tries.
const DIVE_TRIES := 3

func _count_dive_try() -> void:
	var cfg := _load_save()
	cfg.set_value("pass", "dive_tries", int(cfg.get_value("pass", "dive_tries", 0)) + 1)
	write_save(cfg)


func dive_tries_left(cfg: ConfigFile = null) -> int:
	if cfg == null:
		cfg = _load_save()
	return maxi(DIVE_TRIES - int(cfg.get_value("pass", "dive_tries", 0)), 0)


## FREE DIVE on the Crypt Pass screen (or on the title's Pass button's card): floor 6 now.
func _start_dive() -> void:
	if state != State.TITLE or not dive_ready():
		return
	hud.show_pass(false)
	_dive_requested = true
	_start_run()


## The Tidecaller's room uses the Free Dive up (a fall before it leaves it for another go).
func _use_dive() -> void:
	var cfg := _load_save()
	if bool(cfg.get_value("pass", "dive_used", false)):
		return
	cfg.set_value("pass", "dive_used", true)
	write_save(cfg)
	Telemetry.step("dive_boss")


## The Free Dive's end-screen words: after the Tidecaller fell (`won`), or after a fall.
func _dive_text(won: bool) -> String:
	if won:
		return "The Tidecaller has fallen!\nThat was the Drowned Vault, floor 6.\nThe Crypt Pass opens it for good,\nand 4 more places, each with its own boss."
	if dive_ready():
		var left := dive_tries_left()
		return "Your Free Dive is still there:\n%d %s left to reach the Tidecaller." % [left, "try" if left == 1 else "tries"]
	return "That was your Free Dive.\nThe Crypt Pass opens the Drowned Vault\nfor good, plus 4 more places and bosses."


func _loop_text() -> String:
	var loop := Loops.loop_of(floor_num)
	return "Loop %d cleared! Bank the run for +%s coins,\nor descend into loop %d." % [loop, Hud.thousands(_bank_bonus()), loop + 1]


func enter_next_room() -> void:
	if state != State.PLAYING:
		return
	_go_to_room(_room_index + 1)


func _go_to_room(index: int) -> void:
	_set_state(State.TRANSITION)
	# Dec 17 (Jesse's recordings): the hero's last word ("Should've stayed buried.") rode the
	# fade into the next room and sat over the next boss's entrance and name card.
	hud.hero_quiet()
	# Version 605 (review of 598, fix 7): after a door, the door's light already covers the
	# screen (no cut to black), and the next room opens under the chain wipe.
	var hand_off := _hand_off and index > 0
	_hand_off = false
	if _flood_tw != null and _flood_tw.is_valid():
		_flood_tw.kill()
	if hand_off:
		hud.door_flood(1.0)
	else:
		hud.door_flood(0.0)
	if index > 0 and not hand_off:
		await _fade(0.0, 1.0, 0.35)
	# Version 568 (report check of Dec 2): the Nokia G310 closed twice while changing rooms
	# (floor 1 and 4, into room 6). Each part of the change is noted, so a report from a
	# closed game says which part it was in.
	# First 30 seconds polish (Dec 16 2026): a run's first room is built under the launch
	# screen's look (logo, chain, a tip), faded in over the title, not a cut to black that
	# stays black while the room and its first frame are made (seconds on a slow phone).
	var veil: LoadScreen = null
	if _straight and is_instance_valid(LoadScreen.current):
		veil = LoadScreen.current   # (a new player's launch: the loading screen is up already)
		_room_veil = veil
		await get_tree().process_frame
	elif index == 0 and not hand_off:
		veil = LoadScreen.new(false, "Into the crypt")
		_room_veil = veil
		add_child(veil)
		await veil.appear(0.18)
		await get_tree().process_frame   # (drawn before the build holds the frame)
	if not hand_off:
		# Hard pass fix 1c: a run's first room (from the title, or a saved run) is built only
		# once the room before it is gone, under a black screen (see _drop_old_room).
		hud.set_fade(1.0)
		loading = "room change to %d: clearing" % (index + 1)
		note_spot()
		_drop_old_room()
		if index == 0 and low_memory_phone():
			Art.forget_places()   # (80-critic fix 1: the last floors' props go with them)
	else:
		# 80-critic review fix 1 (Dec 18): the Nokia G310 (3.4 GB) still closed on "room change
		# to N: first frame" (12 times Dec 9-17, nearly all mid-floor, through a door: the last at
		# 985 MB with 339 MB of the phone free). A door's change only queue_freed the room
		# before, so for the new room's first frame both rooms (props, skeletons, the batch of
		# still pieces) were in memory and on the graphics chip together. The door's light
		# covers the whole screen now, so the old room goes first, as a new floor's does.
		loading = "room change to %d: clearing" % (index + 1)
		note_spot()
		_drop_old_room()
	# (and one frame for the graphics chip to let go of the old room's meshes and textures,
	# which it does at a frame's end, before the new room's are made)
	await get_tree().process_frame
	loading = "room change to %d: building" % (index + 1)
	note_spot()
	var pre: Array = await _build_staged(index)
	if state != State.TRANSITION:
		loading = ""
		if state == State.DEAD:
			# Repair 19i (re-review seats 22/72): a Crypt Race lost while the room was being
			# built (the rival finished) left the black fade or the door's light over DEFEAT.
			hud.set_fade(0.0)
			hud.door_flood(0.0)
			hud.chain_wipe(1.0)   # (1 = fully revealed, hidden)
		return   # (quit to the title while it was being built: the title has its own room)
	if _straight:
		_straight = false
		_light_room(Floors.current())
		hero.place_at(Vector3(0, 0, 2))   # (the middle: everything stands round them, in view)
		_snap_camera()
		await Warmup.run(true, 0, Warmup.Part.TUTORIAL)
		_warm_second = true
		Telemetry.step("title")   # (loading finished on a new install, as before)
	var t0 := Time.get_ticks_usec()
	_load_room(index, true, pre)
	_note_build(index, (Time.get_ticks_usec() - t0) / 1000.0)
	loading = "room change to %d: first frame" % (index + 1)
	note_spot()
	await get_tree().process_frame
	loading = ""
	if hand_off:
		await _chain_wipe(0.6)
		# (v610, review of 609: the HUD comes back as one piece after the wipe; a boss room's
		# entrance brings it back itself when the entrance ends)
		if not _intro_focus and state != State.TITLE:
			hud.fade_hud(true)
	else:
		if veil:
			await get_tree().process_frame   # (the room's first frame is done under it)
			veil.finish(0.4)
		await _fade(1.0, 0.0, 0.35)
	_room_veil = null
	room_shown.emit()
	if not _back_at.is_empty():
		_show_where_left()


## Dec 19 2026 (80-critic review, fix 2): the slowest room change of the run, for the run
## report: "Room build: slowest 420 ms (F4 R6; shell 40, ... = 330 ms)". The rest of the time
## is the room's lights, air, hero and skeletons (_load_room after Room.build).
var _build_worst := {}

## `rest`: _load_room's own time after the room was built (lights, air, hero, first wave).
## The room's parts are each their own frame; the rest is one frame.
func _note_build(index: int, rest: float) -> void:
	var parts := Room.build_ms.duplicate()
	parts["rest"] = rest
	var ms := 0.0
	for k in parts:
		ms += float(parts[k])
	print("[roomtime] F%d R%d %d ms (%s)" % [floor_num, index + 1, roundi(ms), Room.build_text(parts)])
	if ms > float(_build_worst.get("ms", -1.0)):
		_build_worst = {"ms": ms, "at": "F%d R%d" % [floor_num, index + 1], "parts": parts}


## The crash note's "In play" (Telemetry.place): floor, room, wave, skeletons up, memory.
var _place_t := 0.0

func _note_place() -> void:
	_place_t = 20.0
	_note_memory()
	Telemetry.place("F%d R%d%s, wave %d%s, %d skeletons, %s" % [floor_num, _room_index + 1, " boss" if _in_boss_room() else "",
		_wave_total - _waves_left, "" if _long else "/%d" % _wave_total, alive_enemies, memory_text()])


func _build_line() -> String:
	if _build_worst.is_empty():
		return ""
	return "Room build: slowest %d ms (%s; %s)" % [roundi(float(_build_worst.ms)), _build_worst.at, Room.build_text(_build_worst.parts)]


## Dec 19 2026 (80-critic review, bug 2): a room is built, drawn and faded in. The Crypt Race's
## 3-2-1 waits for it.
signal room_shown


var _hand_off := false   # (v605: the door's light is coming up over the screen)
var _flood_tw: Tween


## Version 605: the chain is drawn up across the door's light and the room opens under it.
func _chain_wipe(seconds: float) -> void:
	Sfx.play("chest_rattle", 0.5, 1.2)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	tw.tween_method(hud.chain_wipe, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


## Hard pass fix 1c (the Nokia G310 closed twice on "room change to room 1: first frame",
## starting runs at floors 5 and 7): Room.build only queue_freed the room before, so for that
## frame the title room with its lobby skeletons (or the last floor's boss room) and the new
## floor's room, its new skeleton sculpts and its centre piece were all in memory together.
## Called under a black screen, before a room is built, never from inside the room's own
## signals: the old room and everything in it go now, before the new floor loads.
func _drop_old_room() -> void:
	var old := Room.current
	Room.current = null
	if old == null or not is_instance_valid(old) or old.is_queued_for_deletion():
		return
	if old == _lobby_hid_room:
		_lobby_hid_room = null
	old.free()


const BOSS_ADDS_PAID := 12   # (bug 10: skeletons killed while a boss stands that still score)
var _boss_adds_paid := 0


## Dec 19 2026 (fix 2): the room's layout and plan, before it is built (so a room change can
## build it a part a frame first, then hand it to _load_room).
func _room_plan(index: int) -> Array:
	var keep := _room_index
	_room_index = index
	var lay: Array = _run[index]
	var plan := ""
	EventHall.open(LongFloor.is_hall(lay) and state != State.TITLE)
	if EventHall.on():
		plan = "hall"
		lay = EventHall.layout(lay.slice(0, Layouts.ROWS), lay.slice(Layouts.ROWS))   # (Bone Feast, build 973; Hunter's Week, 984)
	elif LongFloor.is_hall(lay):
		# (two of the floor's five plans, one in each part)
		plan = "hall"
		lay = LongFloor.join(Room.plan_layout(lay.slice(0, Layouts.ROWS), Room.plan_for(index + 1, floor_num)),
			Room.plan_layout(lay.slice(Layouts.ROWS), Room.plan_for(index, floor_num)))
	elif not _in_boss_room() and ftue_room() >= 99:
		# (v507, review of 499 fix 8: each place its own three plans, a pit, a chasm or a ring)
		var plans := Room.plan_set()
		var long := LongFloor.is_long(_run)
		plan = Room.plan_for(index + (1 if long and index > LongFloor.HALL else 0), floor_num)   # (v631: rooms 2 and 4 are the place's own, PlacePlans)
		if plan == "shrine" and state == State.TITLE:
			plan = plans[(index + floor_num + 1) % plans.size()]   # (v549: the title hero stands where the shrine's piece would hide him)
		elif state == State.TITLE and PlacePlans.has_dais(plan):
			plan = Room.plan_for(index + 1, floor_num)   # (v649: nor a place's own dais room; the next room's plan)
		lay = Room.plan_layout(lay, plan)
		if long and index == LongFloor.wide_room(_plan_seed, floor_num):
			lay = LongFloor.widen(lay)
	elif not _in_boss_room() and ftue_room() == 2:
		# Version 549 (review of 539, fix 7, "floor 1, the floor every player sees first, has
		# no standing centre piece"): the tutorial's second room is built round the King's
		# empty throne on its altar (the shrine plan only takes a free 3 x 3 in the middle).
		plan = "shrine"
		lay = Room.plan_layout(lay, plan)
	_room_index = keep
	return [lay, plan, "Boss" if index == _run.size() - 1 else str(index + 1)]


## Fix 2: the next room built a part a frame (Room.build_staged), for _load_room's `pre`.
func _build_staged(index: int) -> Array:
	var lp := _room_plan(index)
	var room: Room = await Room.build_staged(world, lp[0], lp[2])
	return [room, lp]


## Which of a pack's skeletons (`kinds`, one letter each) become the place's own (`theme_kind`,
## its letters in this room's order): [{index: letter}, {index: true} for the lighter ones].
func _own_swaps(kinds: Array, theme_kind: String) -> Array:
	# Version 295 (deep review fix 3): the floor's own skeletons used to replace minions only,
	# and 7 of the 11 hard rooms have none, so the floor's own skeleton was missing from about
	# two rooms in three. Now every room gets each of them: a minion changes first, then a
	# warrior, archer, mage, spitter or spider (never the boss or a bomber).
	# Hard-pass fix 4c: in the Crypt Pass places (floors 6-10, and when they come back in the
	# endless remix) about half of every room is the place's own skeletons, not one a room
	# (about 1 in 5); the Library's two of its own take turns.
	var own := theme_kind
	if own != "" and _own_half():
		var can := 0
		for k in kinds:
			if str(k) in ["m", "w", "a", "g", "t", "s"]:
				can += 1
		own = ""
		for i in maxi(theme_kind.length(), roundi(can * OWN_SHARE)):
			own += theme_kind[i % theme_kind.length()]
	var swap := {}
	var taken := {}
	var light := {}
	for n in own.length():
		var k := own[n]
		var got := -1
		# (fix 4c: the extra ones stand in for the toughest skeletons first and come in
		# lighter, so a room takes about as long as before)
		var order := ["m", "w", "a", "g", "t", "s"] if n < theme_kind.length() else ["w", "m", "t", "g", "a", "s"]
		for want: String in order:
			for i in kinds.size():
				if not taken.has(i) and str(kinds[i]) == want:
					got = i
					break
			if got >= 0:
				break
		if got >= 0:
			taken[got] = true
			swap[got] = k
			if n >= theme_kind.length():
				light[got] = true
	return [swap, light]


func _load_room(index: int, spawn_enemies: bool, pre: Array = []) -> void:
	_room_index = index
	_boss_adds_paid = 0
	_room_health = 0.0
	if hud != null:
		hud.hero_quiet()   # (Dec 17: no bubble carried into a new room)
	_room_serial += 1
	ShotLook.refresh_danger()   # (fix 6: the colour-blind shot colour follows the floor)
	_chain_new_room(index)
	if spawn_enemies and hero and hero.perks.has("opening_volley"):
		hero.special_charge = 1.0   # Opening Volley (a Vault card, v219)
	elif spawn_enemies and hero and float(_armory_bonus.get("ready_special", 0.0)) > 0.0:
		hero.special_charge = maxf(hero.special_charge, float(_armory_bonus.ready_special) / 100.0)   # (fix 3: Ready Special)
	if daily or race or weekly:
		_room_rng = Curses.daily_rng(700 + floor_num * 10 + index, _daily_date)
	else:
		_room_rng.randomize()
	alive_enemies = 0
	_stall_time = 0.0
	_stall_step = 0
	_no_enemies_time = 0.0
	_end_dash_drill()
	_special_idle = 0.0
	boss = null
	_bosses.clear()
	mini_foe = null
	_boss_room_won = false
	_boss_lost = 0.0
	_hourglass_out = false
	_hourglass_left = Curses.num("hourglass", 1) if index == _run.size() - 1 else Curses.num("hourglass")
	hud.set_timer(_hourglass_left if spawn_enemies and curses.has("hourglass") else -1.0)
	# Version 425 (re-review of v420, fix 8): each combat room takes one of three plans (an
	# open hall, an aisle of low walls, a shrine in the middle), so a floor's rooms differ.
	# (fix 2: a room change hands over a room already built a part a frame, with its plan)
	var built: Room = pre[0] if pre.size() == 2 and is_instance_valid(pre[0]) and pre[0] == Room.current else null
	var lp: Array = pre[1] if built != null else _room_plan(index)
	var lay: Array = lp[0]
	var plan: String = lp[1]
	var room: Room = built if built != null else Room.build(world, lay, lp[2])
	if (plan == "hall" or plan == "ring") and state != State.TITLE and not Room.is_hall():
		room.hall_seal()   # (v427: the open hall's floor seal; not under the title hero)
	if event != "" and Floors.frostfall():
		Blizzard.dress(room)   # version 243: two braziers against the Blizzard
	var look := Floors.current()
	_light_room(look)
	# Version 143: every room gets its own mood (gold treasure, the champion's ring, the lit
	# boss gate, light shafts and ritual circles), so a floor's rooms stop looking alike.
	var mood := RoomMood.pick(index, _run.size(), _door, floor_num)
	RoomMood.apply(room, mood, lay)
	room.shut_gate()   # (a long hall: dressed from end to end first)
	_gate_look = 1.7 if room.gate_shut() and spawn_enemies else 0.0
	if mood == "approach":
		_env.ambient_light_energy *= 0.6
	var air := Fx.ambience(room, Room.HALF_W - 0.5, Room.HALF_L - 0.5, [14, 14, 24, 36][graphics_level], look.motes, look.motes_fall, look.get("motes_size", 1.0))
	# Version 396: the Daily Crypt's weather in the air. Rain falls fast and straight, in
	# twice the drops; blown sand streams across the court.
	match str(look.get("motes_kind", "")):
		"rain":
			air.amount *= 3
			air.lifetime = 0.8
			air.preprocess = 0.8
			air.spread = 3.0
			air.initial_velocity_min = 4.5
			air.initial_velocity_max = 6.0
			air.gravity = Vector3(0.3, -3.0, 0)
			air.position.y = 3.6
		"wind":
			air.amount *= 2
			air.lifetime = 4.0
			air.preprocess = 4.0
			air.direction = Vector3(1, 0, 0.15)
			air.spread = 10.0
			air.initial_velocity_min = 2.2
			air.initial_velocity_max = 3.6
			air.gravity = Vector3(0.4, -0.05, 0)
			air.emission_box_extents = Vector3(Room.HALF_W + 3.0, 1.0, Room.HALF_L - 0.5)
			air.position = Vector3(-5.0, 1.2, 0)
	if not _in_boss_room():   # (v593, review of 582 fix 5: no drifting glows in a boss fight, where every glow could be a shot)
		Fx.wisps(room, look.get("wisp", Color(0.6, 1.0, 0.85)), [2, 3, 4, 5][graphics_level], Room.HALF_W - 0.8, Room.HALF_L - 0.8)
	if hero == null:
		hero = Hero.spawn(world, room.player_start(), _run_hero_id if _run_hero_id != "" else Heroes.selected(_load_save()))
	hero.place_at(room.player_start())
	hero.new_room()
	_night_light()
	_snap_camera()
	if not spawn_enemies:
		return
	hud.set_room(index + 1, _combat_rooms(), _in_boss_room(), 0 if event == "hunt" else floor_num)   # (the hunt has no floors: 0, no tag)
	if first_run and floor_num == 1:
		Telemetry.step(_step_room())   # version 157: how far new players get
	elif index == 0 and floor_num == 2 and not race and event == "":
		Telemetry.step("floor2")
	if not _back_at.is_empty():
		_room_back(room)
		return
	if not _rep.is_empty():
		_rep.room_start = _run_time
		_rep.room_chain = chain
		_room_hits = int(_rep.hits)
		_room_dashes = int(_rep.dash)
		_room_special = int(_rep.special)
		if index == 0:
			_floor_hits = int(_rep.hits)
	if not _in_boss_room() and not (race and index == 0) and not (quick and not weekly):   # (a race's first room has its 3-2-1)
		if _wake_news and wake_level() > 0 and not EventHall.on():
			_wake_said()
		else:
			hud.banner("Room %d" % (index + 1) if not Room.is_hall() else EventHall.title() if EventHall.on() else "The Long Hall")
	_wake_news = false
	# A new run (not the tutorial): the hero says something as they step in (version 129).
	# (Version 211, Tweaks report #3: no "hello" line in room 1 any more. Its speech card sat
	# right over the first wave; the hero still speaks on the title.)
	if _wake_told:
		_wake_told = false   # (the crypt's own news, the first time, has the tip's place)
	elif Doors.room_tip(_door) != "" and _door_tip_left(str(_door.get("kind", ""))):
		hud.tip(Doors.room_tip(_door), 3.5, 1.4)
	_form_as_room_opens()
	if first_run:
		hud.show_hint(("Drag to move. Lift to %s." % Heroes.verb(hero.hero_id)) if index == 0 else "")
		if index == 0:
			hud.show_hand(Heroes.verb(hero.hero_id))   # (fix 6 of the 80-critic review: a moving hand shows it)
		_ftue_room_intro()
	else:
		# Version 148: only in a player's first few runs (it showed on every floor 1 forever).
		# (759 review fix 5: one wording for the controls everywhere, "Drag to move. Lift to X.")
		hud.show_hint(("Drag to move. Lift to %s. Flick to dash." % Heroes.verb(hero.hero_id)) if floor_num == 1 and index == 0 and _newcomer and not _side_run() else "")
		if floor_num == 1 and index == 0 and _newcomer and not _side_run():
			hud.show_hand(Heroes.verb(hero.hero_id))
	var boss_track := Events.word("music") if event != "" and boss_kind() == str(Events.ev().get("boss", "Q")) else "boss_" + boss_kind()
	Music.play((boss_track if Music.TRACKS.has(boss_track) else "boss") if _in_boss_room() else "dungeon")
	if race and _race and not _race.over and _in_boss_room():
		Sfx.play("race_final", 0.9)   # the last leg (version 155)
	if not _start_blessing.is_empty():
		var u := _start_blessing
		_start_blessing = {}
		get_tree().create_timer(1.6, false).timeout.connect(func(): hud.banner("Blessed: " + Upgrades.title_of(u), Upgrades.color(u)))
	if not _lucky_blessing.is_empty():
		var u := _lucky_blessing
		_lucky_blessing = {}
		get_tree().create_timer(3.4, false).timeout.connect(func(): hud.banner("Lucky Start: " + Upgrades.title_of(u), Upgrades.color(u)))
	_wave_kinds.clear()
	_wave_elites = 0
	_long = LongFloor.is_long(_run) and not _in_boss_room()
	_part_t = 0.0
	_part_dealt = 0.0
	_part_wave = 1
	_packs = []
	_far_packs = []
	_wave_form = "any"
	_room_tips = 0
	var mages := 0
	var spitters := 0
	var theme_kind := theme_enemy()
	# With two kinds (the Glowcap Grotto), every other room puts the second one first, so a
	# room with a single minion still meets both over a floor.
	if theme_kind.length() > 1 and index % 2 == 1:
		theme_kind = theme_kind.reverse()
	# The Sandfall Tomb's two took turns, one a room (version 247), as floor 5 had one before.
	# Version 273: its own Tomb Mummy comes to every room, its Frost Wraiths every other one.
	# (Hard-pass fix 4c: a second mummy in place of the borrowed Frost Wraiths.)
	if Floors.sandfall() and index % 2 == 0:
		theme_kind = theme_kind.left(1)
	# The tutorial teaches the basics first: bone spiders and bombers wait for floor 2. They
	# are left out (they used to turn into extra minions, a bigger pack for a new player),
	# unless that would leave fewer than two skeletons in the room.
	var plain := 0
	for s in room.spawns:
		if s.kind != "s" and s.kind != "x":
			plain += 1
	var swaps := _own_swaps(room.spawns.map(func(sp): return str(sp.kind)), theme_kind)
	var swap: Dictionary = swaps[0]
	var light: Dictionary = swaps[1]
	var spawn_i := -1
	var giants := week_rule() == "giants"
	for s in room.spawns:
		spawn_i += 1
		var kind: String = s.kind
		if giants and kind != "K":
			if spawn_i % 2 == 1 and room.spawns.size() > 2:
				continue   # ELITES ONLY: half as many, each of them an elite
			if kind == "x":
				kind = "w"
		if first_run and (kind == "s" or kind == "x"):
			if plain >= 2:
				continue
			kind = "m"
		# Version 149 (difficulty review, fix 3): nothing shoots in the tutorial's first room.
		# Arrows and shards arrive in room 2, with the dash lesson.
		if ftue_room() == 1 and (kind == "a" or kind == "t"):
			kind = "m"
		# Version 169: the dash room always has an archer to dash through.
		if ftue_room() == 2 and kind == "m" and not _wave_kinds.has("a"):
			kind = "a"
		if first_run and kind == "t":
			spitters += 1
			if spitters > 1:
				kind = "m"
		# Each themed floor swaps one skeleton in every room for each of its own (see swap).
		if swap.has(spawn_i):
			kind = swap[spawn_i]
		if kind == "K":
			kind = boss_kind()
		# Floor 1 is for learning: never more than one skeleton mage in a wave.
		if kind == "g" and floor_num == 1:
			mages += 1
			if mages > 1:
				kind = "m"
		var e := spawn_enemy(kind, s.pos)
		if light.has(spawn_i):
			_own_light(e)
		if _roll_elite(e, index):
			e.make_elite()
		_wave_kinds.append(kind)
		# Twin Wardens: a second boss beside the first, each with 35% less health.
		# Version 164: the last free floor ends with the King and the Lich together (floor 5
		# had the same theme and boss as floor 1 and 2), the same way. Since version 274 the
		# Sandfall Tomb has its own boss (the Sand Pharaoh), so this is only for a floor 5
		# without a place's own boss.
		var duo := e.is_boss and kind == "K" and floor_num == Store.FREE_FLOORS and not first_run \
			and event == "" and not race and not daily and not twin_bosses()
		if e.is_boss and (twin_bosses() or duo):
			var twin := spawn_enemy("L" if duo else kind, s.pos + Vector3(2.4, 0, 0))
			e.global_position = s.pos - Vector3(2.4, 0, 0)
			for b: Enemy in [e, twin]:
				b.max_health *= 0.65
				b.health = b.max_health
	# The Queen Hunt's tiers: the Queen's health by tier (her toughness by floor is already in).
	if event == "hunt" and is_instance_valid(boss):
		boss.max_health *= float(Events.tiers()[event_tier - 1].hp)
		boss.health = boss.max_health
	# Version 280: the Free Dive's Tidecaller has 85% of its health (as the Hunt's Tier II), so a
	# player who got there has a fair go: the robot won its first dive with 15 health of 100.
	if dive and is_instance_valid(boss):
		boss.max_health *= DIVE_BOSS_HP
		boss.health = boss.max_health
	if rush and is_instance_valid(boss):
		boss.max_health *= BossRush.boss_hp(_rush_beaten)
		boss.health = boss.max_health
	if quick and is_instance_valid(boss):
		boss.max_health *= QUICK_BOSS_HP   # version 310: a two-minute run's boss
		if not weekly:
			boss.max_health *= 1.0 + STAND_BOSS * _taken.values().reduce(func(a, b): return a + b, 0)
		boss.health = boss.max_health
	# Champion's Door: a purple elite is waiting.
	if _door.get("kind", "") == "champion":
		for a: Actor in Actor.all:
			if a is Enemy and not (a as Enemy).elite and not (a as Enemy).is_boss and not (a is SkeletonBomber) and not a.dead:
				(a as Enemy).make_elite()
				break
	# Swarm, and each Omen of the Horde: the first wave gets its extra skeletons too.
	var extras := (1 if curses.has("swarm") else 0) + _omen("horde")
	if extras > 0 and not _in_boss_room() and not _wave_kinds.is_empty():
		var spots := _wave_spots(extras)
		for i in spots.size():
			var extra := spawn_enemy(_wave_kinds[i % _wave_kinds.size()], spots[i])
			extra.rotation.y = PI
	_wave_pending = false
	if _in_boss_room() or _wave_kinds.is_empty():
		_wave_total = 1
	else:
		# The first room is gentle (the tutorial's first room is a single wave, so a new
		# player isn't swarmed before the dash lesson); later and deeper rooms get three waves.
		if first_run and index == 0:
			_wave_total = 1
		elif _long:
			_wave_total = 20   # (_plan_wave says which is the last)
			var pools := [Layouts.EASY, Layouts.MEDIUM, Layouts.EASY, Layouts.HARD]
			_packs = _deal_packs(_wave_kinds, pools[index], theme_kind)
			if Room.is_hall():
				var past := _with_own(room.far_spawns.map(func(sp): return str(sp.kind)), theme_kind)
				_far_packs = _deal_packs(past, Layouts.MEDIUM, theme_kind)
		else:
			_wave_total = 2 if first_run or (index == 0 and floor_num == 1) else (3 if index >= 2 or floor_num > 1 else 2)
	if quick and not weekly and _wave_total > 1:
		_wave_total = 99   # the stand: they come until 0:00
	_waves_left = _wave_total - 1
	hud.set_wave(1, _wave_total if not _long else Hud.OPEN_WAVES)
	if is_instance_valid(boss):
		_boss_intro()
	elif race and not _race_live:
		# (bug 2: the race's first room is built behind the loading screen now, after _race_go
		# had already said "stand still"; PLAYING here ended the 3-2-1 before GO, so the race
		# clock and the rival never started. Nobody moves until GO.)
		_set_state(State.TRANSITION)
	else:
		_set_state(State.PLAYING)
	if alive_enemies == 0:
		room.open_door()
	if race:
		# For the race track: about how many skeletons this room holds (later waves bring one more).
		_race_kills_room = 0
		_race_room_t = 0.0
		_race_goal = maxi(1, alive_enemies * _wave_total + _wave_total - 1)
	if _omen("stalker") > 0 and alive_enemies > 0:
		Stalker.rise_in(room, _omen("stalker"), _in_boss_room())   # v241: the Omen of the Stalker
	_danger_said.clear()
	_boss_turned = false
	_boss_danger = false
	if _door.get("kind", "") == "traps" and alive_enemies > 0:
		TrapHall.lay(room)   # v242: the Trap Hall door
	elif not _in_boss_room() and alive_enemies > 0:
		_lay_floor_danger(room)
	if dive and _in_boss_room():
		_use_dive()
	_checkpoint()
	note_spot()
	_place_t = 1.0   # (the crash note's "In play", a second into the room)


## Saves the run as it is at the start of this room (or of the next floor, after a boss),
## so it can be continued if the game is closed. Not during the first run or the Queen Hunt.
## `loop_end`: saved on the end-of-loop screen, which CONTINUE comes back to.
## `won` (build 979): this room is won, and where the player is after it: {"at": "cards"} with
## the cards dealt, "picked" (a Final Form is being shown), "doors" with the doors on offer, or
## "go" (on the way to the next room). Before, a game closed on the cards or the doors came
## back to a room full of skeletons, and the blessing just picked was gone.
func _checkpoint(next_floor := false, loop_end := false, won := {}) -> void:
	if first_run or race or _side_run() or event == "hunt" or hero == null or hero.dead:
		return
	var h := RunSave.hero_state(hero)
	if next_floor:
		# As _descend heals: 30% back and at least 60% to start the floor (a full heal at the end
		# of a loop). Before, only the 30% was saved, so a closed and continued game started the
		# floor weaker than one played straight through.
		var back := hero.max_health if Loops.loop_end(floor_num) else maxf(hero.max_health * 0.3, hero.max_health * 0.6 - hero.health)
		h.health = minf(hero.max_health, hero.health + back)
	RunSave.write({"floor": floor_num + (1 if next_floor else 0), "room": 0 if next_floor else _room_index + (1 if won.get("at", "") == "go" else 0),
		"won": won, "hero_id": hero.hero_id, "hero": h, "taken": _taken.duplicate(), "score": score,
		"rerolls": rerolls + (1 if next_floor and not curses.has("narrow") else 0),   # as _descend adds
		"run_coins": run_coins, "banked": run_coins, "kills": _kills, "time": _run_time, "curses": curses.duplicate(),
		"daily": daily, "daily_date": _daily_date, "practice": _daily_practice, "run_hero": _run_hero_id,
		"heart_bonus": heart_bonus, "omens": omens.duplicate(), "loop_end": loop_end, "seen_rooms": _seen_rooms.duplicate(), "balance": 2,
		"feat_counts": {} if _rep.is_empty() else {"perfect": int(_rep.perfect), "special": int(_rep.special),
			"best_chain": float(_rep.best_chain), "hits": int(_rep.hits),
			# version 158: the run report after CONTINUE kept the hit count but lost the damage
			# and room times ("94 damage in 27 hits"); they carry on now too
			"damage": (_rep.damage as Dictionary).duplicate(), "room_times": (_rep.rooms as Array).duplicate(),
			"dash": int(_rep.dash), "healed": float(_rep.healed)},
		"rooms": [] if next_floor or loop_end else _run.duplicate(true),   # this floor's rooms, to come back to
		"door": _door.duplicate() if not (next_floor or loop_end) or _door.get("kind", "") == "path" else {},
		"curse": "" if next_floor or loop_end else _curse_omen,
		"event": event, "event_id": str(Events.current().get("id", "")) if event != "" else "",
		"light": light,   # round-6 fix 6
		"plate": FeastPlate.plate,
		"horn": HuntHorn.fill,
		"start_floor": start_floor,   # (fix 3, Dec 19: Curse Rank counts only runs from floor 1)
		"plan_seed": _plan_seed,   # (fix 4: this floor's room plans, in their shuffled order)
		# version 211: the softer floor 2 after the tutorial, and its gifts' banner, survive CONTINUE
		"after_tutorial": _after_tutorial, "gifts": _gift_names.duplicate(),
		"wakes": wakes,
		"relic_counted": _relic_counted,   # (or every CONTINUE would let one run count toward a relic again)
		# hard-pass fix 3a: saved at a floor's end (nothing in it to play again), not inside one
		"floor_end": next_floor or loop_end})
	_mark_daily_try()


## Saves where the player stands after a won room (see _checkpoint), with the same cards or
## doors, so that closing the game never deals new ones.
func _checkpoint_won(at: String) -> void:
	var won := {"at": at, "picked": str(_picked.get("id", "")), "extra": _extra_pick}
	if at == "cards":
		won.cards = _choices.map(func(c): return str(c.id))
		won.line = _cards_line
		won.family = _pick_family
		won.better = _pick_better
	elif at == "doors":
		won.doors = _doors.duplicate(true)
	if _pick_rng != null:
		won.rng = _pick_rng.state   # (a Daily's second pick is still the one everybody gets)
	_checkpoint(false, false, won)


## Build 979: a run continued after a won room. Its room stands open and empty (_load_room),
## and once it shows, the same cards or doors come back.
var _back_at := {}

func _room_back(room: Room) -> void:
	_cleared_serial = _room_serial   # (it was won: the watchdog leaves it alone)
	_wave_kinds.clear()
	_packs = []
	_far_packs = []
	_long = LongFloor.is_long(_run) and not _in_boss_room()
	_wave_total = 1
	_waves_left = 0
	_wave_pending = false
	_danger_said.clear()
	hud.set_wave(0, 0)
	hud.show_hint("")
	Music.play("dungeon")
	room.open_gate()
	room.open_door()
	note_spot()


func _show_where_left() -> void:
	var at := _back_at
	_back_at = {}
	if state != State.TRANSITION or hero == null or hero.dead:
		return
	_picked = Upgrades.get_def(str(at.get("picked", "")))
	_extra_pick = bool(at.get("extra", false))
	_pick_family = str(at.get("family", ""))
	_pick_better = bool(at.get("better", false))
	_pick_rng = null
	if at.has("rng"):
		_pick_rng = RandomNumberGenerator.new()
		_pick_rng.state = int(at.rng)
	_set_state(State.UPGRADE)
	get_tree().paused = true
	hud.clear_banner()
	print("[run] back at the %s of floor %d room %d" % [at.at, floor_num, _room_index + 1])
	match str(at.at):
		"cards":
			_choices = (at.get("cards", []) as Array).map(func(id): return Upgrades.get_def(str(id))).filter(func(c): return not c.is_empty())
			if _choices.is_empty():
				_choices = Upgrades.roll(_taken, 2 if curses.has("narrow") else 3, false, _pick_family, _pick_better, _pick_rng)
			_cards_line = str(at.get("line", ""))
			hud.show_cards(_choices, rerolls, true, _cards_line, _taken)
			DoorHall.fetch()
		"doors":
			_doors = (at.get("doors", []) as Array).duplicate(true)
			if _doors.is_empty():
				_after_pick()
			else:
				_show_doors()
		_:
			_after_pick()


## The saved run's hero, by name, when it isn't the one standing on the title ("" when it is).
func continue_hero() -> String:
	var s := RunSave.read()
	var id := str(s.get("hero_id", ""))
	if id == "" or Heroes.get_hero(id).is_empty() or id == Heroes.selected(_load_save()):
		return ""
	return Heroes.hero_name(Heroes.get_hero(id))


## "Floor 3 · Room 2" for the CONTINUE button, or "" when there's no saved run.
func continue_text() -> String:
	var s := RunSave.read()
	if s.is_empty():
		return ""
	if _event_save_stale(s):
		return ""   # a Blood Moon run whose event has ended (the next run replaces it)
	var where := "Floor %d · %s" % [s.floor, "Boss" if s.room > 0 and s.room >= (s.get("rooms", []) as Array).size() - 1 else "Room %d" % (s.room + 1)]
	if str((s.get("won", {}) as Dictionary).get("at", "go")) != "go":
		where += " won"   # (build 979: back at its cards or its doors)
	if s.get("loop_end", false):
		where = "Loop %d cleared" % Loops.loop_of(int(s.floor))
		if not Store.owned() and int(s.floor) <= Store.FREE_FLOORS:
			where = "Floor %d cleared" % int(s.floor)
	if _save_needs_pass(s):
		where += " · Crypt Pass"
	if str(s.get("event", "")) != "":
		return str(Events.ev().name).capitalize() + " · " + where
	return ("Daily Crypt · " if s.daily else "") + where


## A saved Blood Moon run from an event that has since ended.
func _event_save_stale(s: Dictionary) -> bool:
	return str(s.get("event", "")) != "" and (not Events.active()
			or str(Events.current().get("id", "")) != str(s.get("event_id", "")))


## A saved run only the Crypt Pass can carry on (past the free floors, a practice Daily or
## a Pass-only curse). After a refund, CONTINUE opens the Pass screen instead of resuming it.
func _save_needs_pass(s: Dictionary) -> bool:
	if Store.owned() or str(s.get("event", "")) != "":
		return false
	if bool(s.daily):
		return bool(s.practice)
	if s.get("loop_end", false) and int(s.floor) <= Store.FREE_FLOORS:
		return false   # the free end: CONTINUE shows it again, with its Pass offer
	if int(s.floor) > Store.FREE_FLOORS:
		return true
	if int(s.get("light", -1)) >= 0:
		return false   # (build 984) a one-week event is free, its rules too: a free player who left one was sent to the Pass
	for c in s.curses:
		if not Curses.available(str(c), false):
			return true
	return false


## CONTINUE on the title screen.
func _on_continue_pressed() -> void:
	if state == State.TITLE and _relic_first(_on_continue_pressed, false):
		return
	_tavern_go("play", _continue_run)   # (down the stairs first)


## Back into the saved run, at the start of its room (or after it, once the room is won).
func _continue_run() -> void:
	var s := RunSave.read()
	if s.is_empty() or state != State.TITLE:
		return
	if _save_needs_pass(s):
		_open_pass()
		return
	var ev := str(s.get("event", ""))
	if _event_save_stale(s):
		# The event ended while the title was up: its run can't go on.
		_give_back_held(-1)
		RunSave.clear()
		hud._title_continue.visible = false
		hud.menu_note("%s That run ended with it." % Events.word("over"), 4.0)
		return
	Sfx.play("click")
	Floors.lobby = false
	first_run = false
	_tutorial_requested = false
	_daily_requested = false
	hud.show_title(false)
	hud.show_armory(false)
	hud.show_pass(false)
	hud.show_daily(false)
	hud.show_hud(true)
	weekly = false   # (Dec 19 2026, bug 1: a saved run is never a side run)
	rush = false
	duel = false
	quick = false
	dive = false
	event = ev   # before the run's counters reset, so the Moon Shard counter shows
	event_tier = 1
	_event_done = false
	_reset_run_stats()
	floor_num = int(s.floor)
	_taken = (s.taken as Dictionary).duplicate()
	rerolls = int(s.rerolls)
	score = int(s.score)
	run_coins = int(s.run_coins)
	_kills = int(s.kills)
	_run_time = float(s.time)
	curses = (s.curses as Array).duplicate()
	light = int(s.get("light", -1))   # (round-6 fix 6: its rules are the curses just above)
	FeastPlate.reset(int(s.get("plate", 0)))
	HuntHorn.reset(int(s.get("horn", 0)))
	daily = bool(s.daily)
	_daily_date = str(s.daily_date)
	_daily_practice = bool(s.practice)
	_daily_try_marked = true   # (only a floor-end save of an Official run gets here: already used)
	_daily_done = false
	_run_hero_id = str(s.run_hero)
	omens = (s.get("omens", {}) as Dictionary).duplicate()
	_door = (s.get("door", {}) as Dictionary).duplicate()
	_curse_omen = str(s.get("curse", ""))
	# v241: a run saved before the rule Omens may hold Haste or Ash, which are gone.
	for id in omens.keys():
		if Loops.get_omen(str(id)).is_empty():
			omens.erase(id)
	if _curse_omen != "" and Loops.get_omen(_curse_omen).is_empty():
		_curse_omen = "blades"
	vault = [] if daily else Armory.vault_owned(_load_save())   # (bug 10: no Vault in the Daily)
	start_floor = int(s.get("start_floor", 1))   # (fix 3: Curse Rank counts runs from floor 1 only)
	_read_armory_bonus(_load_save())   # (fix 3: the deep upgrades the game reads)
	_update_score_mult()
	heart_bonus = float(s.get("heart_bonus", Armory.heart_bonus(_load_save())))
	# (Coins from the room being replayed were held back when the game started: RunSave.hold_replayed.)
	if hero:
		hero.queue_free()
		hero = null
	_swap_hero(str(s.hero_id))
	RunSave.apply_hero(hero, s.hero)
	_relic_counted = bool(s.get("relic_counted", false))
	_give_relic()   # (the one carried now: it may have been swapped in the tavern since)
	if int(s.get("balance", 1)) < 2 and hero.perks.has("multishot"):
		hero.damage /= pow(0.9, hero.perks.multishot)   # Twin Shots used to cut damage 10% a pick
	_seen_rooms = (s.get("seen_rooms", []) as Array).duplicate()
	# The run's PERFECT dodges, specials, best chain and hits carry on, so counted Feats keep
	# their progress. Flawless can't be won on a continued floor: hits taken before the game
	# was closed were never saved.
	var fc: Dictionary = s.get("feat_counts", {})
	if not _rep.is_empty() and not fc.is_empty():
		_rep.perfect = int(fc.get("perfect", 0))
		_rep.special = int(fc.get("special", 0))
		_rep.best_chain = float(fc.get("best_chain", 1.0))
		_rep.hits = int(fc.get("hits", 0))
		_rep.damage = (fc.get("damage", {}) as Dictionary).duplicate()
		_rep.rooms = (fc.get("room_times", []) as Array).duplicate()
		_rep.dash = int(fc.get("dash", 0))
		_rep.healed = float(fc.get("healed", 0.0))
	_continued_floor = floor_num
	_after_tutorial = bool(s.get("after_tutorial", false))
	wakes = clampi(int(s.get("wakes", 0)), 0, Wakes.MOST)
	_gift_names = (s.get("gifts", []) as Array).duplicate()
	# The same rooms as before the game was closed. Building new ones would change the rest
	# of the floor (and of a Daily Crypt) and use up five more rooms each time.
	var rooms: Array = s.get("rooms", [])
	# (a run saved before the longer rooms plays its floor out in the five it had)
	if (rooms.size() == EASY_ROOMS + MEDIUM_ROOMS + HARD_ROOMS + 1 or LongFloor.is_long(rooms)) and int(s.room) < rooms.size():
		_run = rooms.duplicate(true)
		_plan_seed = int(s.get("plan_seed", 0))
	else:
		_build_run()
	if s.get("loop_end", false):
		_resume_loop_end()
	else:
		var won: Dictionary = s.get("won", {})
		if str(won.get("at", "go")) != "go":
			_back_at = won.duplicate(true)
			_door = {}
			_go_to_room(int(s.room))
			print("[run] continued floor %d after room %d hp %d/%d score %d" % [floor_num, int(s.room) + 1, hero.health, hero.max_health, score])
			return
		_go_to_room(int(s.room))
		_show_gifts()
		hud.tip(((str(Events.ev().name).capitalize() + " run continued: floor %d") if event != "" else "Run continued: floor %d") % floor_num, 3.0, 1.2)
	print("[run] continued floor %d room %d hp %d/%d score %d omens %s door %s" % [floor_num, int(s.room) + 1, hero.health, hero.max_health, score, Loops.names(omens), Doors.describe(_door).get("title", "none")])


## The tutorial explains a skeleton's red swipe circle the first time one shows: step out
## of it in room 1 (before the dash is taught), then once more with the dash. It waits
## while another tip is up, so the room's own lesson isn't covered.
var _swipe_tips := 0

func on_swipe_warning() -> void:
	if not first_run or floor_num != 1 or hud.tip_busy():
		return
	# (v481, review of 479 fix 2: in the King's fight the tip sat on his sword sweep)
	if is_instance_valid(boss) and not boss.dead:
		return
	if dash_unlocked():
		if _swipe_tips < 2:
			_swipe_tips = 2
			# version 212 (critic fix #4): a Warrior's red strip often shows at the same time
			hud.tip("Mark filling in? DASH out!", 3.0)
	elif _swipe_tips < 1:
		_swipe_tips = 1
		hud.tip("Mark filling in? Step out!", 3.0)


## The one new thing each first-run room teaches.
func _ftue_room_intro() -> void:
	match ftue_room():
		# Version 169 (teaching review, changes 3 and 4): one short line a room, and the
		# button itself pulses. Room 2 is the dash room: slow arrows, the slow-motion lesson,
		# and the hero can't fall anywhere in the tutorial.
		2:
			hud.tip("NEW: Flick to dash, or tap DASH.", 4.0, 1.8, false, "hero")
			_nudge_left = TUTORIAL_DASH_PULSE
		3:
			hero.special_charge = 1.0
			# (build 979: it said "Star button", but each hero's button has a sign of its own)
			hud.tip("NEW: tap the glowing %s button!" % str(Heroes.get_hero(hero.hero_id).special).to_upper(), 4.0, 3.5, false, "hero")
		_: hud.tip("", 0.0)


var _chain_shown := false


## 759 review fix 5: the tutorial's chain moment. The first time the chain reaches x1.5 the
## fight slows for a beat, the chain number pops over the hero and the plate in the top bar
## pulses while a tip says what it does.
func _chain_moment() -> void:
	_chain_shown = true
	Engine.time_scale = 0.45
	_hit_stop_left = maxf(_hit_stop_left, 0.45)
	hud.callout_at_hero("CHAIN x%.1f!" % chain)
	hud.chain_lesson()
	hud.tip("CHAIN: kills grow it and you hit harder. Keep hitting or it breaks.", 4.5, 0.25, false, "hero")
	Sfx.play("vo_combo", 0.6)


## The camera swings to the boss, which roars, and its name slams onto the screen.
## Version 366 (visual review fix 8, boss entrances): the fight bars fade, the floor shakes
## and a ring in the boss's colour opens where it stands; it bursts up out of the floor in
## rubble, and as it lands the torches blaze in its colour, a shockwave rolls out and the
## camera pulls back to show it and the hero together, while its name rides in on a band.
const INTRO_WAIT := 0.75   # the ground shaking before it bursts out
const INTRO_RISE := 0.6
const INTRO_ZOOM := 0.55   # the close-up on the spot a boss breaks out of
const INTRO_AIM := 1.5       # and how far in front of that spot it aims
var _intro_near := INTRO_AIM
var _intro_near_zoom := INTRO_ZOOM


## Dec 25 2026: on a Fold's square screen a boss burst out with its head above the picture. The
## close-up aims farther back there and, for the tallest ones, stands farther off, so the crown
## the boss will have fits. (A head as high as the camera has no aim that fits: farther off.)
func _solve_close(b: Enemy) -> void:
	_intro_near = INTRO_AIM
	_intro_near_zoom = INTRO_ZOOM
	var z := b.global_position.z
	var top := b.head_top()
	var zoom := INTRO_ZOOM
	while zoom > -1.0:
		var dmul := 1.0 - 0.32 * zoom
		var aim := _focus_for(z, top, 0.045, dmul)
		if absf(_screen_y(aim, z, top, dmul) - 0.045) < 0.01 and aim - z >= 0.3:
			_intro_near = minf(INTRO_AIM, aim - z)
			_intro_near_zoom = zoom
			return
		zoom -= 0.05
var _intro_wide := false
var _intro_wide_zoom := -0.5
var _intro_wide_z := 0.0


## Version 490 (review of v489, fix 1): the boss card's wide shot. The least step back
## (zoom -0.5 and further) at which the top of every boss's head shows under the card's top
## bar and the hero, head to feet, over its bottom bar; the aim splits the spare room.
func _solve_intro_wide() -> void:
	_intro_wide_zoom = -0.5
	_intro_wide_z = boss.global_position.z if is_instance_valid(boss) else 0.0
	if hero == null or not is_instance_valid(boss):
		return
	var vis := get_viewport().get_visible_rect().size
	var bar := (hud.BOSS_BAR if hud != null else 110.0) / maxf(vis.y, 1.0)
	var top_y := bar + 0.035
	var bot_y := 1.0 - bar - 0.03
	var hz := hero.global_position.z
	var zoom := -0.5
	while true:
		var dmul := 1.0 - 0.32 * zoom
		var f_top := INF   # (any aim nearer than this cuts a crown)
		for b in _bosses:
			if is_instance_valid(b) and not b.dead:
				var e := b as Enemy
				f_top = minf(f_top, _focus_for(e.global_position.z, e.head_top(), top_y, dmul))
		f_top = minf(f_top, _focus_for(hz, HERO_HEAD, top_y, dmul))
		var f_bot := _focus_for(hz, 0.0, bot_y, dmul)   # (any aim farther than this cuts the feet)
		_intro_wide_zoom = zoom
		_intro_wide_z = (f_top + f_bot) * 0.5
		if f_bot <= f_top or zoom <= -1.6:
			return
		zoom -= 0.1
var _intro_stage := 0   # 1 the ground shakes, 2 it bursts out, 3 it lands (the robot's pictures)
## INTRO_PACE=k runs the entrance k times slower, so the robot's slow frames can picture it.
var _intro_pace := maxf(1.0, float(OS.get_environment("INTRO_PACE")))

var _room_veil: LoadScreen = null   # (the launch-screen look a run's first room is built under)

func _boss_intro() -> void:
	_set_state(State.TRANSITION)
	_intro_focus = true
	_intro_wide = false
	var b := boss
	var col := b.boss_color()
	var spot := b.global_position
	for e: Enemy in _bosses:
		if is_instance_valid(e):
			e.hold_under()
	_solve_close(b)
	hud.fade_hud(false)
	# Dec 20 glitch hunt (Boss Rush): a run whose first room is a boss room built under the
	# launch screen's look; the entrance ran on its own clock while the room's first frames
	# were made, so on a slow phone the boss's name card came up under the fading logo, chain
	# and tip, unreadable. The entrance waits for the room to be shown.
	if is_instance_valid(_room_veil):
		await room_shown
		await get_tree().create_timer(0.2, true, false, true).timeout
		if not is_instance_valid(b) or state != State.TRANSITION:
			return
	_intro_stage = 1
	var sigil := _intro_sigil(spot, col)
	BossArmor.warm(spot)
	Sfx.play("slam", 0.55, 0.55)
	for i in 3:
		get_tree().create_timer(0.25 * i * _intro_pace, true, false, true).timeout.connect(func():
			shake(0.14)
			Fx.dust(spot + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.0, 1.0)), 10))
	await get_tree().create_timer(INTRO_WAIT * _intro_pace, true, false, true).timeout
	if not is_instance_valid(b) or state != State.TRANSITION:
		_end_intro(sigil)
		return
	# It bursts out: rubble, dust and a first ring.
	_intro_stage = 2
	for e: Enemy in _bosses:
		if is_instance_valid(e):
			e.burst_up(INTRO_RISE * _intro_pace, (0.0 if e == b else 0.18) * _intro_pace)
	Sfx.play("crack", 1.0, 0.6)
	Fx.bone_chunks(spot + Vector3.UP * 0.3, 12, Color(0.55, 0.5, 0.5))
	Fx.dust(spot, 26)
	Fx.shockwave(spot, col, 4.0)
	shake(0.3)
	await get_tree().create_timer(INTRO_RISE * 0.8 * _intro_pace, true, false, true).timeout
	if not is_instance_valid(b) or state != State.TRANSITION:
		_end_intro(sigil)
		return
	# It lands and roars.
	_intro_stage = 3
	Sfx.play(b.roar_sound)   # each boss in its own voice (version 251)
	Sfx.play("slam")
	# Build 989: the boss speaks (one of its two lines) once its roar has died down; a boss
	# with no lines of its own (the hunt's beasts) gets the announcer, as before.
	var taunt: String = b.roar_sound.replace("roar", "taunt")
	if Sfx.has(taunt):
		get_tree().create_timer(1.1, true, false, true).timeout.connect(func(): Sfx.play(taunt, 1.0))
	else:
		get_tree().create_timer(0.7, true, false, true).timeout.connect(func(): Sfx.play("vo_prepare", 0.8))
	shake(0.6)
	hud.flash(col, 0.3)
	Fx.shockwave(spot, col, 9.0)
	_intro_burst_light(spot, col)
	if Room.current:
		Room.current.flare(col, 1.4)
	for e: Enemy in _bosses:
		if is_instance_valid(e):
			e._head_top = -1.0   # (measured fresh from here: it was measured half under the floor)
	_solve_intro_wide()
	_intro_wide = true
	# Version 278: the card names the boss's place too, now that each place has its own.
	var sub := "Ruler of the %s  ·  floor %d" % [str(Floors.current().get("name", "Crypt")), floor_num]
	if event == "hunt":
		sub = "%s  ·  %s" % [Events.word("hunt"), str(Events.tiers()[event_tier - 1].name)]
	elif event != "":
		sub = Events.word("ruler") if boss_kind() == str(Events.ev().get("boss", "Q")) else Events.word("guardian")
	# Dec 22 2026: a boss beaten before shows the time to beat (_boss_trophy's rules).
	var mine := BoneTavern.best_time(_load_save(), boss_kind(), duel) if event != "hunt" and not race and not quick and not dive and not rush else 0.0
	if duel:
		sub = "Rematch  ·  " + ("your best %s" % BoneTavern.clock(mine) if mine > 0.0 else "set your time")
	elif mine > 0.0:
		sub = "Floor %d  ·  your best %s" % [floor_num, BoneTavern.clock(mine)] if event == "" else "%s  ·  your best %s" % [sub, BoneTavern.clock(mine)]
	# Version 238: a boss met again brings an attack it never used before, and says so.
	if b.encore_name() != "" and not duel:
		sub = "Back with a new attack: %s" % b.encore_name()
	var title := b.display_name()
	if _bosses.size() > 1 and not twin_bosses():
		var other: Enemy = _bosses[1] if _bosses[0] == b else _bosses[0]
		if is_instance_valid(other):
			title = "%s & %s" % [b.display_name(), other.display_name()]
			sub = "Together, on floor %d" % floor_num
			if b.encore_name() != "":
				sub = "Together  ·  new attack: %s" % b.encore_name()
			hud.set_boss_name(title)
	var face_pic := "res://art/ui/bosses/%s.png" % str(b.get_script().get_global_name())
	hud.show_boss_card(title, sub, col, load(face_pic) as Texture2D if ResourceLoader.exists(face_pic) else null)
	await get_tree().create_timer(1.9 * _intro_pace, true, false, true).timeout
	hud.hide_boss_card()
	_end_intro(sigil)
	await get_tree().create_timer(0.35, true, false, true).timeout
	if state == State.TRANSITION:
		_set_state(State.PLAYING)


## (`sigil` has no type: after a quit to the title mid-entrance it is already gone, and a freed
## one can't be handed over as a Node3D, so none of this was done)
func _end_intro(sigil: Variant) -> void:
	_intro_stage = 0
	for e: Enemy in _bosses:
		if is_instance_valid(e) and e._entrance_held:
			e.release_up()
	_intro_focus = false
	_intro_wide = false
	_snap_pull = true   # (v441: the fight's own framing from its first frame)
	if state == State.TRANSITION:   # (not after a quit to the title mid-entrance)
		hud.fade_hud(true)
	if is_instance_valid(sigil):
		var ring := sigil as Node3D
		var tw := ring.create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(ring, "scale", ring.scale * 1.25, 0.4)
		tw.parallel().tween_property(ring.get("material_override"), "albedo_color:a", 0.0, 0.4)
		tw.tween_callback(ring.queue_free)


## A glowing ring in the boss's colour that opens on the floor where it will come up.
func _intro_sigil(spot: Vector3, col: Color) -> Node3D:
	var m := U.unlit(Color(col.r, col.g, col.b, 0.0), RoomMood._ring_tex()).duplicate() as StandardMaterial3D
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.render_priority = -1
	var q := U.floor_quad(Room.current if Room.current else world, Vector2(1.0, 1.0), m, Vector3(spot.x, 0.05, spot.z))
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.material_override = m
	q.scale = Vector3(1.2, 1.0, 1.2)
	var tw := q.create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_property(q, "scale", Vector3(5.2, 1.0, 5.2), (INTRO_WAIT + INTRO_RISE) * _intro_pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.95, 0.35)
	return q


## A flash of the boss's colour lighting the room as it lands.
func _intro_burst_light(spot: Vector3, col: Color) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 6.0
	l.omni_range = 9.0
	l.shadow_enabled = false
	world.add_child(l)
	l.global_position = spot + Vector3.UP * 2.0
	var tw := l.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(l, "light_energy", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## How full the boss health bar is (both bosses together with Twin Wardens).
## Version 386: the health the boss (or bosses) have left, for the number on the boss bar.
func boss_hp_left() -> float:
	var hp := 0.0
	for b in _bosses:
		if is_instance_valid(b):
			hp += maxf(0.0, b.health)
	return hp


## How many bosses are still standing.
func bosses_up() -> int:
	return _bosses.filter(func(b): return is_instance_valid(b) and not b.dead).size()


## The armor the boss (or bosses) wear now: (what is left of it, how much it was).
func boss_armor() -> Vector2:
	var out := Vector2.ZERO
	for b in _bosses:
		if is_instance_valid(b) and not b.dead and is_instance_valid(b.armor) and b.armor.left > 0.0:
			out += Vector2(b.armor.left, b.armor.full)
	return out


## How close this fall was, for the death screen (CloseCall): the boss's health as its bar showed
## it, or the rooms still to go to it. `cfg` remembers the nearest try at each boss, floor by floor;
## a win against it wipes that (_close_beaten).
const CLOSE := "close"

func close_call(cfg: ConfigFile) -> Dictionary:
	if first_run or race or bench or stand_on():
		return {}
	if not _in_boss_room():
		if quick or rush or event == "hunt" or _combat_rooms() < 2:
			return {}
		var info: Array = DoorHall.BOSS_INFO.get(boss_kind(), ["", ""])
		return {"boss": DoorHall.boss_title(boss_kind()), "pic": info[0], "col": DoorHall.boss_col(boss_kind()),
			"rooms": _combat_rooms(), "room": _room_index}
	var up: Array = _bosses.filter(func(b): return is_instance_valid(b) and not b.dead)
	if up.is_empty():
		return {}
	var b: Enemy = up[0]
	var worn := boss_armor()
	var done := 0.0
	var secs := 0.0
	for e: Enemy in up:
		done += e.max_health - e.health + e.armor_taken
		secs = maxf(secs, e._fight_t)
	var out := {"boss": b.display_name() if up.size() == 1 else "The bosses", "pair": up.size() > 1, "pic": str(b.get_script().get_global_name()), "col": b.boss_color(),
		"left": boss_bar(), "armor": worn.x / worn.y if worn.y > 0.0 else 0.0,
		# (not before half health: the armor it would still pull on isn't known yet)
		"secs": (boss_hp_left() + worn.x) / (done / secs) if done > 0.0 and secs > 2.0 and up.all(func(e: Enemy): return e._half_met or not e.takes_armor()) else 0.0}
	if not _side_run():
		var key := "%s%d" % [boss_kind(), floor_num]
		var now := CloseCall.percent(out.left)
		var was := int(cfg.get_value(CLOSE, key, 0))
		out["closest"] = was > 0 and now < was
		if was == 0 or now < was:
			cfg.set_value(CLOSE, key, now)
		cfg.set_value(CLOSE, "last_" + key, now)
	return out


## The win screen's word on a boss that had felled the hero before: "Last time it had 8% left."
func _close_beaten(cfg: ConfigFile) -> String:
	var key := "%s%d" % [boss_kind(), floor_num]
	var was := int(cfg.get_value(CLOSE, "last_" + key, 0))
	for k in [key, "last_" + key]:
		if cfg.has_section_key(CLOSE, k):
			cfg.erase_section_key(CLOSE, k)
	return "Revenge! It had %d%% left last time." % was if was > 0 else ""


## (Dec 26 2026: a run report said nothing of the feast, so whether the Glutton is a fight at all
## could only be read from who had hurt the hero)
func note_feast(what: String) -> void:
	if not _rep.is_empty():
		(_rep.get_or_add("feast", []) as Array).append("F%d %s" % [floor_num, what])


func note_armor(what: String) -> void:
	if not _rep.is_empty():
		(_rep.get_or_add("armor", []) as Array).append("F%d %s" % [floor_num, what])


func boss_bar() -> float:
	var hp := 0.0
	var top := _boss_lost
	for b in (_bosses if not _bosses.is_empty() or not is_instance_valid(mini_foe) else [mini_foe]):
		if is_instance_valid(b):
			hp += maxf(0.0, b.health)
			top += b.max_health
	return clampf(hp / top, 0.0, 1.0) if top > 0.0 else 0.0


func spawn_enemy(kind: String, pos: Vector3) -> Enemy:
	var e := Enemy.create(kind, Room.current, pos)
	alive_enemies += 1
	_meet(e)
	# Bloodbats come in flocks of three: two more beside the first.
	if kind == "b" and not _flocking:
		_flocking = true
		for i in 2:
			var off := Vector3(1.1 if i == 0 else -1.1, 0, 0.8)
			var at := Room.current.resolve_move(pos + off, Vector3.ZERO, 0.4) if Room.current else pos + off
			spawn_enemy("b", at)
		_flocking = false
	if e.is_boss:
		_bosses.append(e)
		if not is_instance_valid(boss):
			boss = e
			hud.set_boss_name(e.display_name())
	return e


## Now and then a skeleton is a purple elite. Never in the very first room, and more
## often the deeper you go.
var _wave_elites := 0   # elites rolled in the wave being spawned

var _best_floor_seen := -1

## Two of the place's boss at once: the Twin Wardens curse, or the Weekly's TWO BOSSES.
func twin_bosses() -> bool:
	return curses.has("twin") or week_rule() == "twin"


## Version 298 (deep review fix 6): floor 1 has no surprise elites until the player has
## reached floor 3 once; a Champion's Door still brings its own.
func _elites_here() -> bool:
	if floor_num == 1 and not (curses.has("gilded") or curses.has("hunt")):
		if _best_floor_seen < 0:
			_best_floor_seen = int(_load_save().get_value("stats", "best_floor", 1))
		if _best_floor_seen < 3:
			return false
	return true


func _roll_elite(e: Enemy, room_index: int) -> bool:
	if week_rule() == "giants":
		return not e.is_boss and not (e is SkeletonBomber)
	if e.is_boss or e is SkeletonBomber or (floor_num == 1 and room_index == 0):
		return false
	if not _elites_here():
		return false
	# Version 295 (deep review fix 2): it was up to 30% (27% on floor 5), so a deep wave was
	# often half purple and an elite stopped being special. Now 5% on floor 1 up to 12%, and
	# never more than two elites in one wave.
	if _wave_elites >= 2 and not (curses.has("gilded") or curses.has("hunt")):
		return false
	var chance := minf(0.12, 0.05 + 0.0175 * (strength_floor() - 1))
	if curses.has("gilded") or curses.has("hunt"):
		chance *= 2.0
	var yes := _room_rng.randf() < minf(0.6, chance * pow(2.0, _omen("gold")))
	if yes:
		_wave_elites += 1
	return yes


## Points for a kill, before the chain and curse multipliers.
func _kill_points(e: Enemy) -> float:
	var p := float(BOSS_POINTS if e.is_boss else (ELITE_POINTS * (3 if curses.has("hunt") else 1) if e.elite else KILL_POINTS))
	if curses.has("frenzy"):
		p *= 2.0
	if curses.has("swarm"):
		p *= 1.0 + Curses.pct("swarm")
	return p * _wave_worth(LongFloor.POINTS)


## What the skeletons standing now are worth on a long floor (LongFloor.POINTS and COINS): the
## waves every hero gets, or the ones that only a strong hero's speed brings.
func _wave_worth(pay: Array) -> float:
	if not _long:
		return 1.0
	var usual: int = (LongFloor.HALL_WAVES if Room.is_hall() else LongFloor.FIRST_WAVES if floor_num == 1 and _room_index < 2 else LongFloor.WAVES)[0]
	return pay[0] if _wave_total - _waves_left - _part_wave < usual else pay[1]


## A skeleton that got away (a Gift Thief): the room stops waiting for it, but it is no kill.
## (Version 244: and the next wave comes, or the room clears, as after a kill. A thief that
## got away last left the room waiting for the watchdog, 1.5 s later.)
func enemy_escaped(e: Enemy) -> void:
	alive_enemies = maxi(0, alive_enemies - 1)
	note_progress()
	print("[run] %s got away, %d left" % [e.kind_name(), alive_enemies])
	if state != State.PLAYING or _in_boss_room():
		return
	if stand_on():
		return   # (its own clock sends the next wave)
	if _wave_due():
		_wave_pending = true
		_next_wave()
	elif alive_enemies == 0 and _waves_left == 0 and not _wave_pending:
		_finish_room(e.global_position)


## Whether so few are left standing that the next wave should climb out.
func _wave_due() -> bool:
	return _waves_left > 0 and not _wave_pending and alive_enemies <= (1 if _wave_kinds.size() <= 4 else 2)


func on_enemy_died(e: Enemy) -> void:
	alive_enemies = maxi(0, alive_enemies - 1)
	note_progress()
	_kills += 1
	record_add("kills", 1)
	if hero and hero.relic_fight != null:
		hero.relic_fight.on_kill(e)
	if not bench:
		Today.add("kills")   # version 311: today's goals
		if e.elite:
			Today.add("elites")
	if _kills == 1 and first_run:
		Telemetry.step("kill1")
	# (repair 19i, re-review of 19h: the auto-shot's first kill came ~2 s in and took the
	# moving hand with it, so it was seen in 0 of 9 frames; the hand and its line stay until
	# the player has lifted twice or the room ends)
	if not hud.hand_running():
		hud.show_hint("")
	if hero and hero.finisher != "" and not e.is_boss:
		LegendFinish.play(hero.finisher, e.global_position, world, hero)   # version 314: Legend Vault
	if state != State.PLAYING:
		return
	FeastPlate.on_kill(e)
	HuntHorn.on_kill(e)
	if _omen("graves") > 0 and not e.is_boss:
		GraveSpikes.mark(e.global_position, _omen("graves"))   # v241: the Omen of Graves
	if week_rule() == "powder" and not e.is_boss and not e.crumbled():
		Weekly.powder(e.global_position)
	if race and not e.is_boss:
		_race_kill(e)
	if event != "" and e is GiftThief:
		_add_shards(GiftThief.SHARDS)   # its sack of stolen gifts (Frostfall)
		EventArt.shard_pop(e.global_position + Vector3(0, 1.2, 0), GiftThief.SHARDS)
	if event != "" and not e.is_boss:
		# (v243: a Blizzard pays like a Surge; Lantern Night's dance pays for kills beside it)
		var in_surge := surge > 0.5 or Blizzard.blowing() or DragonDance.beside(e.global_position)
		var n := (Events.ELITE_SHARDS if e.elite else 0) + (Events.SURGE_SHARDS if in_surge else 0)
		if in_surge and hero and (hero.perks.has("shardhunter") or hero.perks.has("gifthunter") or hero.perks.has("lantern_keeper")):
			n += int(Upgrades.num("shardhunter"))   # Shard Hunter, Gift Hunter (Frostfall), Lantern Keeper
		if in_surge and hero and hero.perks.has("eclipse_heart") and not hero.dead:
			hero.heal(1.0)   # Eclipse Heart
		if n > 0:
			_add_shards(n)
			EventArt.shard_pop(e.global_position + Vector3(0, 1.2, 0), n)
	# Kills close together build a combo, and the combo feeds the Bone Chain.
	if _combo_left <= 0.0:
		_combo = 0
		chain = 1.0
	_combo += 1
	record_max("best_combo", _combo)
	_combo_left = chain_time()
	if hero and not hero.dead and hero.perks.has("blood_rush") and chain >= CHAIN_FULL - 0.01:
		hero.heal(hero.max_health * 0.01)   # Blood Rush (a Vault card, v219)
	var before := chain
	# Grave Pact: only kills right after a dash grow the chain (others still keep it alive).
	if chain_unlocked() and (not curses.has("gravepact") or (hero and hero.dashed_recently())):
		# (759 fix 5: the tutorial's first rooms grow it faster, so a new player sees it climb)
		chain = minf(chain_max(), chain + (0.3 if e.elite else (0.25 if ftue_room() <= TUTORIAL_ROOMS else CHAIN_KILL_STEP)))
	# Dec 19 2026 (80-critic review bug 10): skeletons a boss calls up paid full points for ever,
	# so the best Daily or Weekly score came from never killing the boss. The first few still pay.
	var pts := _kill_points(e)
	if not e.is_boss and is_instance_valid(boss) and not boss.dead:
		_boss_adds_paid += 1
		if _boss_adds_paid > BOSS_ADDS_PAID:
			pts = 0.0
	score += roundi(pts * chain * _score_mult)
	if hero and not hero.dead and hero.perks.has("hot_links") and chain >= Upgrades.num("hot_links") - 0.01:
		hero.hasten_dash(Upgrades.pct("hot_links", 1))   # Hot Links (round-2 fix 5): the Chain feeds the dash
	_feat_check()
	hud.show_chain(chain)
	_chain_grew(before)
	if hero and not hero.dead:
		hero.harvest_kill()   # (hard-pass fix 2: after the kill's Chain step, so the kill that reaches x2 heals)
		hero.aura_kill(e.global_position)   # (Dec 13 aura fix 4: a top aura's burst)
	# Version 574 (review of 567, fix 2): the chain you can see, kill to kill (kill_chain.gd).
	# (Version 663, re-review of 662: a Shield Slam killing a pack threw a chain between every
	# two of its kills, all round the Knight, a heap of white links that read as "0000" over
	# him. Kills that come together throw one chain: the first of them.)
	if _combo >= 2 and chain_unlocked() and _last_kill_at.is_finite() and Time.get_ticks_msec() - _link_ms >= 350:
		KillChainFx.link(_last_kill_at, e.global_position, chain)
		_link_ms = Time.get_ticks_msec()
	_last_kill_at = e.global_position
	if hero:
		hero.add_charge(Weekly.STORM_CHARGE if week_rule() == "storm" else (0.3 if e.elite else 0.1))
	# (round-4 fix 1: the line comes with the first step up, not at x1.5, and says the new
	# rule; "chain" was its old key, so players who had it see the new line once too)
	if chain > 1.05 and chain_unlocked():
		_teach("chain_carry", "CHAIN: kills grow it, it carries on. A hit costs some!")   # (fix 4: a new key, so everyone hears the new rule once)
	if chain >= 1.5 and chain_unlocked():
		if first_run and not _chain_shown:
			_chain_moment()
	if hero and special_unlocked() and hero.special_ready():
		_teach("special", "%s is ready. Tap its button!" % str(Heroes.get_hero(hero.hero_id).special).to_upper())
	if before < chain_max() and chain >= chain_max():
		Sfx.play("vo_combo", 0.8)
	if not _rep.is_empty():
		_rep.best_combo = maxi(_rep.best_combo, _combo)
		_rep.best_chain = maxf(_rep.best_chain, chain)
		_rep.room_chain = maxf(_rep.room_chain, chain)
	if e.is_boss:
		_bosses.erase(e)
		_boss_lost += e.max_health
		_bosses = _bosses.filter(func(b): return is_instance_valid(b) and not b.dead)
		if not _bosses.is_empty():
			# Twin Wardens: one down, one to go.
			boss = _bosses[0]
			hud.set_boss_name(boss.display_name())
			hud.callout("ONE DOWN!", Color(1, 0.6, 0.4), true)
			print("[run] one boss down, %d to go" % _bosses.size())
			return
		_boss_room_won = true
		if Room.current != null:
			BossArena.fall(Room.current)   # (build 987: its throne goes down with it)
		# Any minions left crumble with their master, even ones still climbing out of the floor
		# or swimming under the water (those used to be left standing on the victory screen).
		for a: Actor in Actor.all.duplicate():
			if a != e and a is Enemy and not a.dead:
				(a as Enemy).crumble()
		_win()
	elif e is HallFoe:
		_hall_over(e as HallFoe)
	elif stand_on():
		pass   # (Quick Play: its own clock sends the next wave)
	elif not _in_boss_room() and _wave_due():
		_wave_pending = true
		_next_wave()
	elif alive_enemies == 0 and not _in_boss_room() and _waves_left == 0 and not _wave_pending:
		_finish_room(e.global_position)


## The foe of an event's hall fell: no more waves, and those who served him crumble.
func _hall_over(e: HallFoe) -> void:
	mini_foe = null
	hud.hide_boss()
	_waves_left = 0
	_wave_pending = false
	for a: Actor in Actor.all.duplicate():
		if a != e and a is Enemy and not a.dead:
			(a as Enemy).crumble()
	for h: BoneHeap in BoneHeap.all.duplicate():
		h.eaten()
	hud.callout(e.over_line(), Color(1.0, 0.78, 0.36), true)
	note_feast(e.report())
	print("[%s] %s falls, %.1f s after the gate (%s)" % [e.tag(), e.display_name(), _part_t, e.report()])
	_finish_room(e.global_position)


## A foe that is no boss but fights with its health at the top of the screen (the Glutton, the Bone Stag).
var mini_foe: Enemy = null

func show_mini_foe(e: Enemy) -> void:
	mini_foe = e
	if hud != null:
		hud.show_mini(e, e.display_name())


## He ate, or choked: his bar says how big he is now.
func mini_foe_changed(e: HallFoe) -> void:
	if hud != null and mini_foe == e:
		hud.show_mini(e, e.bar_name())


func _finish_room(at: Vector3) -> void:
	if bench:
		return   # the SPEED TEST's room never ends
	if _cleared_serial == _room_serial or _drill_on:
		return
	if _dash_drill_needed():
		_start_dash_drill(at)
		return
	_cleared_serial = _room_serial
	if hero and not hero.dead and float(_armory_bonus.get("mender", 0.0)) > 0.0:
		hero.heal(float(_armory_bonus.mender) * (2.0 if _long and Room.is_hall() else 1.0))   # (fix 3: the Armory's Mender)
	if _long and _room_index == LongFloor.ROOMS - 1 and hero and not hero.dead:
		# (the old fifth room had a door here, often a Healing Spring)
		hero.heal(maxf(0.0, hero.max_health * LongFloor.BOSS_DOOR_HEALTH - hero.health))
	finisher(at, 0.25, 0.6)
	_clear_enemy_attacks()
	Pickup.collect_all()
	FeastPlate.room_over()
	HuntHorn.room_over()
	FeastFood.collect_all()
	_room_cleared()


## A skeleton was hit or killed: the room is moving.
func note_progress() -> void:
	_stall_time = 0.0
	_stall_step = 0


## Where a skeleton that ended up out of reach climbs back in: the free wave spot nearest
## to where it was (still well away from the hero).
func rescue_spot(from: Vector3, in_sight := false) -> Vector3:
	var best := Vector3.ZERO
	var best_d := INF
	for p in _wave_spots(40):
		if in_sight and hero and not Room.current.clear_shot(hero.global_position, p):
			continue   # version 180: a skeleton moved out of cover must be one the hero can shoot
		var d: float = from.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best


## Makes sure every fight room can end. If a wave was never sent or the last skeleton died
## without clearing the room, it does so. If nothing has been hit for 20 seconds, any
## skeleton the hero can't reach is moved into the open; after 40 seconds the rest crumble.
func _room_watchdog(delta: float) -> void:
	if Room.current == null or Room.current.door_open or _in_boss_room() or _cleared_serial == _room_serial or _wave_total == 0 or _drill_on:
		return
	if alive_enemies <= 0 and not _wave_pending:
		_no_enemies_time += delta
		if _no_enemies_time > 1.5:
			_no_enemies_time = 0.0
			if _waves_left > 0:
				print("[watchdog] wave %d was never sent; sending it" % (_wave_total - _waves_left + 1))
				_wave_pending = true
				_next_wave()
			else:
				print("[watchdog] room had no skeletons left but never cleared; clearing it")
				_finish_room(hero.global_position if hero else Vector3.ZERO)
		return
	_no_enemies_time = 0.0
	# Version 163 (Tweaks report #4): only a hero who stands (and so shoots) and still hits
	# nothing counts as stuck. Heroes don't shoot while moving, so one who kept running got
	# the room crumbled for them after 40 s, with full coins.
	if hero == null or not hero._moving:
		_stall_time += delta
	if _stall_time > 20.0 and _stall_step == 0:
		_stall_step = 1
		for a: Actor in Actor.all.duplicate():
			if a is Enemy and not a.dead and not (a as Enemy).is_boss and not _reachable(a as Enemy):
				print("[watchdog] %s out of reach for 20 s; moving it" % (a as Enemy).kind_name())
				report_stuck(a as Enemy, hero, 0.0, true, "out of reach 20 s, moved")
				a.global_position = rescue_spot(a.global_position)
	elif _stall_time > 40.0 and _stall_step == 1:
		_stall_step = 2
		var n := 0
		for a: Actor in Actor.all.duplicate():
			if a is Enemy and not a.dead and not (a as Enemy).is_boss:
				if n == 0:
					report_stuck(a as Enemy, hero, 0.0, true, "nothing hit for 40 s, room crumbled")
				(a as Enemy).crumble()
				n += 1
		print("[watchdog] nothing hit for 40 s; %d skeletons crumbled" % n)
		if n == 0:
			# The count of living skeletons drifted from the real number: end the room anyway.
			alive_enemies = 0
			if _waves_left <= 0:
				_finish_room(hero.global_position if hero else Vector3.ZERO)


## True when the hero could shoot this skeleton from somewhere: it stands in the open,
## inside the walls and clear of pillars.
func _reachable(e: Enemy) -> bool:
	return Room.current.is_walkable(e.global_position, e.radius)


## The next wave climbs out of the floor away from the hero, after a short warning.
func _next_wave() -> void:
	var wave := _wave_total - _waves_left + 1
	var last := false
	var form := "any"
	if _long:
		last = _plan_wave(wave)
		form = _wave_form
	# Version 544 (review of 539, fix 2: "Wave 2" was stamped mid-screen over the Tide's danger
	# strip and an elite): the wave is called in the slim strip at the top, clear of the fight.
	# (40-critic review of 766, fix 6: the wave is told on the room line, which stays up, with
	# a punch; its call took the chain's plate, then the notice strip)
	hud.set_wave(wave, _wave_total if not _long else (Hud.LAST_WAVE if last else Hud.OPEN_WAVES))
	Sfx.play("warn")
	# (the last wave of a floor's long hall and of its last room is led by an elite)
	var led := last and _room_index >= LongFloor.HALL and _elites_here() and not EventHall.on()
	_wave_elites = 1 if led else 0
	var kinds: Array = (_wave_kinds if _packs.is_empty() else _packs[(wave - _part_wave) % _packs.size()]).duplicate()
	U.shuffle(kinds, _room_rng)
	# Later waves bring one extra skeleton (two with the Swarm rule, and one per Omen of the Horde).
	# Version 168: not in the tutorial, where new players took 1-3 minutes a room.
	if not first_run:
		kinds.append(kinds[0])
	if week_rule() == "giants" and kinds.size() > 2:
		kinds.pop_back()   # (ELITES ONLY: no extra one)
	if quick and not weekly:
		_stand_pack(kinds)
	if curses.has("swarm"):
		kinds.append(kinds[1 % kinds.size()])
	for i in _omen("horde"):
		kinds.append(kinds[(2 + i) % kinds.size()])
	# First run, room 2: there's always an archer, so the dash lesson has arrows to teach with.
	if ftue_room() == 2 and not kinds.has("a"):
		kinds[0] = "a"
	_one_spitter(kinds)
	if floor_num == 1:
		var first := kinds.find("g")
		for i in kinds.size():
			if kinds[i] == "g" and i != first:
				kinds[i] = "m"
	_mix_pack(kinds)
	if EventHall.on() and Room.zone == 1:
		kinds = kinds.slice(0, EventHall.pack())   # (few enough to see him, enough to feed the Glutton)
	var spots := _wave_spots(kinds.size(), form)
	for p in spots:
		Fx.dust(p, 10)
	await get_tree().create_timer(0.8, false).timeout
	if state != State.PLAYING or Room.current == null or _cleared_serial == _room_serial:
		_wave_pending = false
		return
	# One skeleton a frame: each is a full 3D model, and building a whole wave in one frame
	# was a visible hitch on phones. They still climb out of the floor together.
	var serial := _room_serial
	var own_kinds := theme_enemy() if _own_half() else ""
	var own_n := 0
	for i in mini(kinds.size(), spots.size()):
		if i > 0:
			await get_tree().process_frame
			if state == State.DEAD or _room_serial != serial or _cleared_serial == serial or not is_instance_valid(Room.current):
				break
		var e := spawn_enemy(kinds[i], spots[i])
		if quick and not weekly:
			e.init_health(e.max_health * (1.0 + STAND_TOUGH * (_stand_wave - 1)))
		# (fix 4c: as in the first wave, past the place's usual one of each, its own come lighter)
		if own_kinds != "" and own_kinds.contains(str(kinds[i])):
			own_n += 1
			if own_n > own_kinds.length():
				_own_light(e)
		var leads := led and not (e is SkeletonBomber)
		if leads:
			led = false
		if leads or _roll_elite(e, _room_index) or (stand_on() and i == 0 and wave % 4 == 0 and not (e is SkeletonBomber)):
			e.make_elite()   # (the stand: every fourth wave brings one for sure)
	if HuntHorn.prey_due(wave) and _cleared_serial != serial and _room_serial == serial and state == State.PLAYING:
		spawn_enemy("O", _wave_spots(1, "any")[0])   # (Hunter's Week: a Jackalope to catch)
	if _cleared_serial == serial:
		_wave_pending = false
		return   # (0:00 came while they climbed out)
	_waves_left -= 1
	_wave_pending = false
	if not _long:
		hud.set_wave(wave, _wave_total)
	_note_place()


# ------------------------------------------------ longer rooms (LongFloor, Dec 24 2026)

## How long this room (or this part of a long hall) should last, and its fewest and most waves.
func _wave_rules() -> Array:
	var hall := Room.is_hall()
	if daily:
		# (the same for everyone, however strong)
		var n: int = LongFloor.DAILY_HALL[Room.zone] if hall else LongFloor.DAILY_WAVES - (1 if floor_num == 1 and _room_index == 0 else 0)
		return [0.0, n, n]
	if hall:
		return [LongFloor.HALL_TIME[Room.zone]] + LongFloor.HALL_WAVES
	if floor_num == 1 and _room_index < 2:
		return [LongFloor.FIRST_TIME if _room_index == 0 else LongFloor.ROOM_TIME] + LongFloor.FIRST_WAVES
	return [LongFloor.ROOM_TIME] + LongFloor.WAVES


## Wave `wave` is due: whether it is the room's last. In a long hall whose near part has gone
## on for long enough, the gate opens and the wave comes from past it.
func _plan_wave(wave: int) -> bool:
	var rules := _wave_rules()
	var n := wave - _part_wave + 1
	if wave == 4 and _part_wave == 1 and _part_t < 10.0 and floor_num >= 2 and not _rep.is_empty():
		_feat("rusher")   # (three waves in ten seconds)
	var was := _wave_form
	while _wave_form == was:
		_wave_form = LongFloor.FORMS[_room_rng.randi() % LongFloor.FORMS.size()]
	if Room.is_hall() and Room.zone == 0:
		var least: int = rules[1]
		var most: int = rules[2]
		if not LongFloor.drags(n, _part_t, rules[0]) and (n <= least or (n <= most and _part_t + 0.5 * _part_t / maxf(n - 1, 1.0) < float(rules[0]))):
			return false
		_open_gate()
		_part_wave = wave
		_part_t = 0.0
		_wave_form = "beyond"
		return false
	if EventHall.on():
		if EventHall.more(n):
			return false   # (his servants keep coming while he lives)
	elif not LongFloor.last(n, _part_t, rules[0], rules[1], rules[2]):
		return false
	_wave_total = wave
	_waves_left = 1
	return true


## The gate of a long hall goes down: its far part counts as a new room for the hero (wards,
## heals and the like are ready again), with the place's danger laid in it too.
func _open_gate() -> void:
	var room := Room.current
	_rest_dangers(room)
	_gate_look = 1.5
	room.open_gate()
	_lay_floor_danger(room)
	_packs = _far_packs
	_wave_kinds = _packs[0].duplicate()
	if EventHall.on():
		EventHall.begin(room, _part_dealt / maxf(_part_t, 4.0))
	hero.new_room()
	if hero.perks.has("opening_volley"):
		hero.special_charge = 1.0
	elif float(_armory_bonus.get("ready_special", 0.0)) > 0.0:
		hero.special_charge = maxf(hero.special_charge, float(_armory_bonus.ready_special) / 100.0)
	if curses.has("hourglass"):
		_hourglass_out = false
		_hourglass_left = Curses.num("hourglass")
		hud.set_timer(_hourglass_left)
	if not EventHall.on():   # (there the name of who sits past it comes up instead)
		hud.banner("The gate opens!", Color(1.0, 0.82, 0.45))
	buzz(40)
	print("[run] the hall's gate opens after %d waves, %.1f s" % [_wave_total - _waves_left, _part_t])


## The dangers of a long hall's near part stop once the gate is open: the fight moves on, and
## those with a beat of their own (fire seams, gas, shelves, magnets) would share it.
func _rest_dangers(room: Room) -> void:
	for c in room.get_children():
		if c is FireSeam:
			(c as FireSeam)._calm()
			FireSeam.all.erase(c)
		elif c is MineGas:
			for cl in MineGas.all.duplicate():
				if is_instance_valid(cl.node) and (cl.node as Node).get_parent() == c:
					MineGas.all.erase(cl)
					(cl.node as Node).queue_free()
		elif c is ElectroMagnet:
			(c as ElectroMagnet).rest()
		elif not (c is RollingStacks):
			continue
		c.process_mode = Node.PROCESS_MODE_DISABLED


## The packs a longer room's waves take turns with: the room's own, and another room's of the
## same strength, so six waves are not the same six skeletons six times.
func _deal_packs(own_pack: Array, pool: Array, theme_kind: String) -> Array:
	var other: Array = LongFloor.kinds(pool[_room_rng.randi() % pool.size()])
	U.shuffle(other, _room_rng)
	while other.size() > own_pack.size():
		other.pop_back()
	for i in range(other.size(), own_pack.size()):
		other.append(own_pack[i])
	return [own_pack.duplicate(), _with_own(other, theme_kind)]


func _with_own(kinds: Array, theme_kind: String) -> Array:
	var out := kinds.duplicate()
	var swap: Dictionary = _own_swaps(kinds, theme_kind)[0]
	for i: int in swap:
		out[i] = swap[i]
	# (floor 1 is for learning: never more than one skeleton mage in a wave, as in _load_room)
	if floor_num == 1:
		for i in range(out.find("g") + 1, out.size() if out.has("g") else 0):
			if str(out[i]) == "g":
				out[i] = "m"
	return out


## Quick Play's waves: a new blessing with each one, and packs that grow and mix as the clock
## runs down (never more than STAND_CROWD up at once).
func _stand_pack(kinds: Array) -> void:
	_stand_wave += 1
	_stand_wave_t = 0.0
	var gift := _free_blessing() if hero and not hero.dead else ""
	if gift != "":
		hud.tip("WAVE %d\n%s" % [_stand_wave, gift], 2.6)
		Fx.magic(hero.center(), Color(1.0, 0.82, 0.35), 24)
		Sfx.play("upgrade", 0.6)
	print("[quick] wave %d at %.1f s left: %d down, health %d, gift %s" % [_stand_wave, _stand_left, _kills, roundi(hero.health) if hero else 0, gift])
	var more := ["m", "w", "a", "s", "w", "a", "g", "m"]
	for i in mini(4, _stand_wave / 2):
		kinds.append(more[(_stand_wave + i * 3) % more.size()])
	while kinds.size() > maxi(2, STAND_CROWD - alive_enemies):
		kinds.pop_back()


## Free floor spots at least 4.5 away from the hero, spread around the room.
## Version 168: Bone Spitters dealt the most damage in the tutorial deaths of real new
## players (75 and 68 of their health). The tutorial has at most one a wave.
## Version 577 (12-critic review of 567, fix 5: "F9 is a row of identical bombers"): no wave is
## mostly one kind. Past two of a kind (two bombers at most, and fewer than half of any big
## wave) the rest become the room's other kinds, in turn. A room of one kind stays as it is.
func _mix_pack(kinds: Array) -> void:
	var others := []
	for k in kinds:
		if not others.has(k):
			others.append(k)
	if others.size() < 2:
		return
	var cap_all := maxi(2, int(ceil(kinds.size() * 0.45)))
	var seen := {}
	var turn := 0
	for i in kinds.size():
		var k: String = kinds[i]
		seen[k] = int(seen.get(k, 0)) + 1
		var cap := 2 if k == "x" else cap_all
		if int(seen[k]) <= cap:
			continue
		for j in others.size():
			var o: String = others[(turn + j) % others.size()]
			var o_cap := 2 if o == "x" else cap_all
			if o != k and int(seen.get(o, 0)) < o_cap:
				kinds[i] = o
				seen[k] = int(seen[k]) - 1
				seen[o] = int(seen.get(o, 0)) + 1
				turn += j + 1
				break


func _one_spitter(kinds: Array) -> void:
	# (Round-6 next fix 2b: a new player's third run died on floor 1 room 3 in 46 s, 60 of 100
	# damage from Bone Spitters. Floor 1 keeps one Spitter a wave in every run now, not only
	# in the tutorial; the rest of the wave walks.)
	if not first_run and floor_num > 1:
		return
	var first := kinds.find("t")
	for i in kinds.size():
		if kinds[i] == "t" and i != first:
			kinds[i] = "m"


## `form` (LongFloor.FORMS): how a longer room's wave stands; "beyond" is past the gate that
## has just opened, nearest first. In a long hall every wave from then on climbs out past the
## gate, so the fight draws the hero on into the far part and none comes up behind them.
func _wave_spots(count: int, form := "any") -> Array:
	var room := Room.current
	var spots := []
	var past := room.gate_z() - 1.0 if Room.is_hall() and Room.zone == 1 else INF
	if past != INF and hero and hero.global_position.z > past:
		form = "beyond"
	for row in Room.rows:
		for col in Room.cols:
			var p := Room.cell_to_world(col, row)
			if absf(p.x) > Room.HALF_W - 1.0 or absf(p.z) > Room.HALF_L - 1.2:
				continue
			if room.blocks_shot(p, 0.7) or not room.is_walkable(p, 0.7):
				continue   # (v507: not in a pit either)
			var far := p.distance_to(hero.global_position) if hero else 9.0
			if far < 4.5 - wake(Wakes.NEAR):
				continue
			if p.z > past or (past != INF and form != "beyond" and far > HALL_REACH):
				continue   # (never so far off that they are a walk away)
			spots.append(p)
	spots.shuffle()
	if (form != "any" or wake_level() > 0) and hero:
		var at := hero.global_position
		var fit := {}
		var reach: float = Wakes.REACH[wake_level()]
		for p: Vector3 in spots:
			var off := p.distance_to(at)
			fit[p] = randf() * 1.6 + (off if form == "beyond" else (LongFloor.suits(form, p, at, Room.HALF_W) if form != "any" else 0.0))
			if form != "beyond" and off > reach:
				fit[p] += 6.0 + off - reach   # (an awake crypt sends them up close by)
		spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return fit[a] < fit[b])
	return spots.slice(0, count)


const HALL_REACH := 12.0


func _room_cleared() -> void:
	_wake_step()
	if not _rep.is_empty() and floor_num >= 2:
		if _run_time - float(_rep.room_start) < 10.0:
			_feat("rusher")
		if int(_rep.hits) == _room_hits:
			_feat("untouched")
	var hall := _long and Room.is_hall()   # (a long hall is two rooms' worth, and pays as two)
	if not _rep.is_empty() and not bench and int(_rep.hits) == _room_hits:
		Today.add("untouched", 2 if hall else 1)   # (bug-fix pass Dec 1: a skill goal)
		_weekly_clean += 1
	_report_room_done("F%dR%d" % [floor_num, _room_index + 1], 2 if hall else 1)
	if daily and not _daily_practice and floor_num == 1 and _room_index == 0:
		_daily_credit()   # hard-pass fix 3a: the day counts once the Official run clears room 1
	if race and _race and not _race.over:
		_race.legs = _room_index + 1
		_race.leg_frac = 0.0
	_add_bones(BoneRoad.ROOM_BONES * (2 if hall else 1))
	_add_shards(Events.ROOM_SHARDS * (2 if hall else 1))
	_add_mastery(HeroMastery.ROOM_POINTS * (2 if hall else 1), true)
	_save_coins()
	hud.set_wave(0, 0)
	# Straight to the blessing cards once the slow-motion finish has played. The wait stops
	# while the game is paused, so pausing here (II, Back, leaving the app) only delays the
	# cards instead of losing them.
	var serial := _room_serial
	await get_tree().create_timer(0.75, false, false, true).timeout
	if state != State.PLAYING or serial != _room_serial:
		return
	if quick and not weekly:
		# The stand has no cards and no doors: straight to the boss.
		_door = {}
		Pickup.grant_all()
		_save_coins()
		enter_next_room()
		return
	var step := ftue_room()
	# The door picked before this room shapes the blessings after it.
	_pick_family = str(_door.get("family", ""))
	_pick_better = _door.get("kind", "") == "champion"
	# Version 242: the room doors pay out once their room is won.
	match str(_door.get("kind", "")):
		"traps":
			if hero and not hero.dead:
				print("[run] trap hall won: full heal from %d" % roundi(hero.health))
				hero.heal(hero.max_health)
				Fx.magic(hero.center(), Color(0.5, 1.0, 0.6), 30)
				if _mastery_callout == "":
					_mastery_callout = "TRAP HALL WON: full heal!"
		"dark":
			_extra_pick = true
			if _mastery_callout == "":
				_mastery_callout = "DARK ROOM WON: pick two blessings!"
	if hall:
		_extra_pick = true
		if _mastery_callout == "":
			_mastery_callout = "%s WON: pick two blessings!" % (EventHall.won() if EventHall.on() else "LONG HALL")
	_door = {}
	_pick_rng = Curses.daily_rng(500 + floor_num * 10 + _room_index, _daily_date) if daily or race or weekly else null
	_choices = Upgrades.roll_first(_taken) if step == 1 else Upgrades.roll(_taken, 2 if curses.has("narrow") else 3, step == 4, _pick_family, _pick_better, _pick_rng)
	var lv_line := _mastery_callout
	_mastery_callout = ""
	# Build 960: the first half of a Final Form says what it is half of.
	if lv_line == "" and not first_run and not taught("form_half") and _choices.any(func(c): return not FinalForms.half_of(c, _taken).is_empty()):
		mark_taught("form_half")
		lv_line = "½ FINAL FORM: find its other half and your attack transforms!"
		print("[teach] " + lv_line)
	# Version 170: the first gold card says what a synergy is.
	if lv_line == "" and not first_run and not taught("synergy") and _choices.any(func(c): return str(c.get("rarity", "")) == "synergy"):
		mark_taught("synergy")
		lv_line = "GOLD CARD: two of your blessings join into a SYNERGY!"
		print("[teach] " + lv_line)
	# (What still lies on the floor counts now: the save below is made with it.)
	var before := coins
	Pickup.grant_all()
	if coins != before:
		_save_coins()
	if _choices.is_empty():
		_checkpoint_won("go")
		enter_next_room()
		if lv_line != "":
			hud.banner(lv_line.get_slice("\n", 0), Color(1.0, 0.82, 0.3))
		return
	_set_state(State.UPGRADE)
	get_tree().paused = true
	hud.clear_banner()
	hud.show_cards(_choices, rerolls if step >= 3 else 0, step >= 2, lv_line, _taken)
	_cards_line = lv_line
	_checkpoint_won("cards")
	DoorHall.fetch()   # (what stands behind the two doors that come next)
	if _warm_second and not _win_warmed:
		_win_warmed = true
		add_child(WinWarm.new())   # (the first win's chest and hero, prepared behind the cards)
		RelicFight.fetch_relics()  # (and the hound that win gives)


## One free reroll per run swaps all three cards.
func _on_reroll() -> void:
	# (Version 663: only while the cards are up. After the pick, the doors and their flight are
	# still a pick (UPGRADE); a reroll then dealt the cards again over the next room's fight.)
	if state != State.UPGRADE or rerolls <= 0 or ftue_room() < 3 or not hud.cards_visible() or hud.doors_visible():
		return
	rerolls -= 1
	if _pick_rng == null:
		Upgrades.note_reroll(_choices)
	_choices = Upgrades.roll(_taken, 2 if curses.has("narrow") else 3, false, _pick_family, _pick_better, _pick_rng)
	Sfx.play("click")
	hud.show_cards(_choices, rerolls, true, null, _taken)
	_checkpoint_won("cards")


func _on_card_picked(i: int) -> void:
	if state != State.UPGRADE or i >= _choices.size():
		return
	var u: Dictionary = _choices[i]
	Upgrades.note_pick(_choices, u)   # v219 (review 4 fix 33): passed-over commons rest
	_taken[u.id] = _taken.get(u.id, 0) + 1
	Upgrades.apply(u.id, hero)
	_feat_check()
	_pick_family = ""
	_pick_better = false
	_picked = u
	Sfx.play("upgrade")
	# Build 960: two blessings that make a Final Form: it is shown off first.
	var form := _take_form()
	if not form.is_empty():
		_picked = form
		_form_then = _after_pick
		_checkpoint_won("picked")
		hud.show_form(form, _form_first, FinalForms.found_now())
		return
	_after_pick()


## Build 960: the Final Form that this run's blessings have just made (final_forms.gd), put on
## the hero and noted in the save, or {}. The first time each is found pays coins.
var _form_first := false
var _form_then := Callable()   # what the tap on the reveal goes on with

func _take_form() -> Dictionary:
	var f := FinalForms.ready(_taken)
	if f.is_empty() or bench:
		return {}
	_taken[f.id] = 1
	Upgrades.apply(f.id, hero)
	hero.grow_form()
	var cfg := _load_save()
	_form_first = FinalForms.note(cfg, f.id)
	write_save(cfg)
	if _form_first:
		add_coins(FinalForms.PRIZE)
		_save_coins()
	if not _rep.is_empty():
		_rep["form"] = "%s (F%dR%d%s)" % [f.title, floor_num, _room_index + 1, ", first time" if _form_first else ""]
	print("[run] final form: %s%s, %d found" % [f.id, " (new)" if _form_first else "", FinalForms.found_now()])
	return f


## A form that blessings given without a card have made (a deeper start's, the Daily's or the
## Weekly's gifts, Boss Rush): shown off as its room opens, before anyone reaches the hero.
func _form_as_room_opens() -> void:
	if FinalForms.ready(_taken).is_empty():
		return
	FinalForms.fetch(FinalForms.ready(_taken).id)
	var serial := _room_serial
	await get_tree().create_timer(0.5, false).timeout
	var tries := 0
	while state != State.PLAYING and serial == _room_serial and tries < 60:   # (a boss still walking in)
		tries += 1
		await get_tree().create_timer(0.25, false).timeout
	if state != State.PLAYING or serial != _room_serial or hero == null or hero.dead:
		return
	var f := _take_form()
	if f.is_empty():
		return
	_set_state(State.UPGRADE)
	get_tree().paused = true
	_form_then = func():
		get_tree().paused = false
		_set_state(State.PLAYING)
		Fx.magic(hero.center(), Upgrades.color(f), 30)
	hud.show_form(f, _form_first, FinalForms.found_now())


func _on_form_done() -> void:
	var then := _form_then
	_form_then = Callable()
	if state == State.UPGRADE and then.is_valid():
		then.call()


func _after_pick() -> void:
	# Version 242: a won Dark Room gives a second pick straight after the first.
	if _extra_pick:
		_extra_pick = false
		_choices = Upgrades.roll(_taken, 2 if curses.has("narrow") else 3, false, "", false, _pick_rng)
		if not _choices.is_empty():
			print("[run] second pick after %s" % _picked.get("id", ""))
			_cards_line = "%s: pick one more blessing!" % (EventHall.place() if EventHall.on() else "LONG HALL" if Room.is_hall() else "DARK ROOM")
			hud.show_cards(_choices, rerolls, true, _cards_line, _taken)
			_checkpoint_won("cards")
			return
	# Then two doors to the next room (still paused), except in the first run.
	_doors = _door_offer()
	if not _doors.is_empty():
		_checkpoint_won("doors")
		_show_doors()
		return
	_checkpoint_won("go")
	_leave_room()


## Two doors to the next room, in the passage beyond this one.
func _show_doors() -> void:
	var shown := _doors.map(func(d): return Doors.describe(d, rerolls))
	# Version 374: the doors stand in the passage beyond this room (DoorHall), and the
	# camera looks at them there until the next room is built.
	var boss_next := _room_index + 2 >= _run.size()
	# Version 616 (12-critic review of 609, fix 2: "room to door hall is still a fade up from
	# near black, with no camera move"): the camera flies from the cleared room, over its
	# far wall and down the passage, to the doors (_dolly_blend); the words come up as it
	# lands. Before a boss the hall is the boss's own (DoorHall._boss).
	var from := _camera.global_transform
	var hall := DoorHall.open(Room.current, shown.map(func(d): return d.color), _doors.map(func(d): return str(d.get("kind", "")) + (":" + str(d.family) if str(d.get("family", "")) != "" else "")),
		boss_kind() if boss_next else "")
	if hall != null:
		_dolly_from = from
		_dolly_k = 0.0
		_dolly_done = func(): hud.show_doors(shown, boss_next, true)
		_place_camera()
		return
	_place_camera()
	hud.show_doors(shown, boss_next)


## The two doors after this room's blessing. The Daily Crypt offers everyone the same ones.
func _door_offer() -> Array:
	if first_run or _room_index + 1 >= _run.size():
		return []
	if LongFloor.is_long(_run) and not LongFloor.DOORS_AFTER.has(_room_index):
		return []   # (review of 968, fix 1: doors twice a floor, not after every room)
	var rng := RandomNumberGenerator.new()
	if daily or race or weekly:
		rng = Curses.daily_rng(300 + floor_num * 10 + _room_index, _daily_date)
	else:
		rng.randomize()
	var full := not (daily or race or weekly) and hero != null and hero.health >= hero.max_health * 0.9
	return Doors.offer(rng, _room_index + 2 >= _run.size(), not curses.has("narrow"), _taken, full)


func _on_door_picked(i: int) -> void:
	if state != State.UPGRADE or i >= _doors.size():
		return
	_door = _doors[i]
	_doors = []
	Sfx.play("door", 0.7)
	match str(_door.kind):
		"spring":
			hero.heal(hero.max_health * Doors.SPRING_HEAL)
		"shrine":
			rerolls += 1
		"cursed":
			_curse_omen = str(_door.get("omen", "blades"))
	_checkpoint_won("go")   # (the next room, with this door's promise)
	print("[run] door: %s%s" % [Doors.describe(_door).title, (" (%s)" % _curse_omen) if _curse_omen != "" else ""])
	# Version 506 (review of 499, fix 7): the hero walks through the chosen doorway first.
	if DoorHall.showing():
		# Version 605 (12-critic review of 598, fix 7, "a designed hand-off"): the chosen door's
		# light swells and the other's dims (DoorHall), the hero walks in with the camera
		# pushing after them, and over the last half of the walk the door's light grows out
		# of the doorway until it fills the screen. The next room then opens under a chain
		# wipe (_go_to_room), not a cut to black.
		var cam := get_viewport().get_camera_3d()
		var vs := get_viewport().get_visible_rect().size
		var from := Vector2(0.5, 0.55)
		if cam != null and vs.x > 0.0 and vs.y > 0.0:
			from = (DoorHall.current.door_rect(cam, i).get_center() / vs).lerp(Vector2(0.5, 0.5), 0.45)
		var dd := Doors.describe(_door)
		# (v687, review of 686: "the Dark Room floods the screen almost white"; its light is the
		# dark it leads into, with one faint lantern glow at the doorway)
		hud.door_flood(0.0, Color(0.1, 0.11, 0.26) if _door.get("kind", "") == "dark" else dd.color, from)
		hud.door_name(str(dd.title), flight_line(str(dd.text)), dd.color)   # (v643: the room's name in its light)
		hud.hand_off_out()   # (v610: the whole HUD goes down together as they walk in)
		_hand_off = true
		if _flood_tw != null and _flood_tw.is_valid():
			_flood_tw.kill()
		_flood_tw = create_tween()
		_flood_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_flood_tw.set_ignore_time_scale(true)
		_flood_tw.tween_interval(DoorHall.WALK_TIME * 0.42)
		_flood_tw.tween_callback(func(): Sfx.play("shimmer", 0.55))
		_flood_tw.tween_method(func(k: float): hud.door_flood(k), 0.0, 1.0, DoorHall.WALK_TIME * 0.58).set_ease(Tween.EASE_IN)
		DoorHall.current.walk_through(i, func():
			if state == State.UPGRADE:
				_leave_room()
			else:
				_hand_off = false
				if _flood_tw != null and _flood_tw.is_valid():
					_flood_tw.kill()
				hud.door_flood(0.0)
				hud.hud_alpha_back())
		return
	_leave_room()


## After the blessing (and the door): anything left on the floor is picked up and the
## next room starts. No walk to the door.
func _leave_room() -> void:
	get_tree().paused = false
	_set_state(State.PLAYING)
	if not _picked.is_empty():
		Fx.magic(hero.center(), Upgrades.color(_picked), 30)
		hud.banner(_picked.title, Upgrades.color(_picked))
		_picked = {}
	var before := coins
	Pickup.grant_all()
	# The room clear already saved; save again only if coins were still on the floor (or
	# Bone Road / Mastery points came in since). Saves are slow on cheap phones' storage.
	if coins != before or _road_unsaved > 0 or _mastery_unsaved > 0:
		_save_coins()
	enter_next_room()


## Removes skeleton arrows and warning markers still in the air once a fight is over.
func _clear_enemy_attacks() -> void:
	if Room.current == null:
		return
	for n in Room.current.get_children():
		if n is Projectile and (n as Projectile).owner_team == Actor.Team.UNDEAD:
			(n as Projectile).finish()   # back to the shot pool (version 126)
		elif n is FirePatch:
			n.queue_free()
		elif n is Telegraph:
			(n as Telegraph).cancel()


## Version 688 (12-critic review of 686, fix 1, "payoffs worth the grind"): the beaten boss's
## chest arcs out of its last blast onto the floor in front of the hero (boss_chest.gd). What
## it holds (a Bone Drop's rarity) is set once the win's rewards are counted.
var chest_coins := 0

func _boss_chest(from: Vector3) -> BossChest:
	if hero == null or not is_instance_valid(hero) or hero.dead or Room.current == null or bench:
		return null
	var to := BossChest.drop_spot(hero.global_position)
	var c := BossChest.spawn(Room.current, from + Vector3.UP * 1.3, to, -1)
	_zoom_point = hero.global_position.lerp(to, 0.4)
	_zoom_hold = 3.2
	return c


## Version 710 (12-critic review of 708, fix 1, "payoffs you can see": "the boss chest puts the
## look on the hero in the room, with a push-in"): a look won from the chest is worn at once
## (the run's hero, from now on: the Style screen changes it back), and the chest sends it
## flying onto the hero (BossChest.give_look). Not when it would take off a paid look: the
## Crypt King set's piece in that place, or a Legend Vault grand set's crown for a head look.
## Then it is only found, as before ("Wear it from Style").
## How much further the camera pushes in on the hero as the look lands (on top of the win's).
const LOOK_PUSH := 0.45
var _push_in := 0.0
var _look_shown := false

func _chest_look(chest: BossChest, drop: Dictionary) -> void:
	if str(drop.get("kind", "")) != "look" or hero == null or not is_instance_valid(hero) or hero.dead:
		return
	var look: Array = drop.get("look", [])
	if look.size() < 2:
		return
	var slot := str(look[0])
	var key := str(look[1])
	var id := hero.hero_id
	var cfg := _load_save()
	if not HeroStyle.has_look(cfg, id, slot, key):
		return
	var now := HeroStyle.worn(cfg, id, slot)
	if now != "" and now == HeroStyle.pass_key(slot):
		return
	if slot == "head" and str(Legends.worn(cfg).get("grand", "")) != "":
		return
	HeroStyle.wear(cfg, id, slot, key)
	write_save(cfg)
	print("[style] %s wears %s %s (boss chest)" % [id, slot, key])
	drop.text = "NEW LOOK: %s.\nYou're wearing it!" % HeroStyle.item_label(id, slot, key)
	drop.worn = true
	chest.give_look(HeroStyle.styled(cfg, Heroes.get_hero(id)), slot)
	_look_shown = true


## The coins pour out of the open chest into the coin counter (they were held off it).
func _chest_payout(c: BossChest, coins_n: int, _bones_n: int) -> void:
	if coins_n <= 0:
		return
	var pieces := clampi(coins_n / 4, 4, 10)
	for i in pieces:
		var v := coins_n / pieces + (1 if i < coins_n % pieces else 0)
		var at := c.top + Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.2, 0.2))
		get_tree().create_timer(0.04 + 0.055 * i, true, false, true).timeout.connect(func():
			if state == State.VICTORY:
				hud.fly_coin(at, v, true)
				Sfx.coin(0.35)
			else:
				hud.release_coins())


## True when the boss `e` dying now is the last of the room's bosses: its coins go into the
## chest it leaves (not onto the floor).
func boss_chest_takes(e: Enemy) -> bool:
	if race or bench or state != State.PLAYING or not _bosses.has(e):
		return false
	for b in _bosses:
		if b != e and is_instance_valid(b) and not b.dead:
			return false
	return true


## After the slow-motion finish on a boss: the camera moves in on the hero, who celebrates in
## their own way (their emote, a burst in their colour) and says one of their "win" lines
## (version 129; from version 122 to 128 everyone did the same cheer, mostly hidden by the
## end screen a moment later). The end screen waits CELEBRATE seconds for it.
const CELEBRATE := 1.8
## True from the boss's fall until the end screen shows: taps don't descend yet.
var _celebrating := false

func _celebrate() -> void:
	if hero == null or not is_instance_valid(hero) or hero.dead or state != State.VICTORY:
		return
	var h := Heroes.get_hero(hero.hero_id)
	var em: Array = h.get("emote", ["Cheer"])
	if _look_shown:
		# (v710) In a look just won the hero shows it off: no shield raised in front of it.
		em = em.filter(func(n): return n != "Block")
		_look_shown = false
	if hero.visual:
		hero.visual.emote(em if not em.is_empty() else ["Cheer"])
	Fx.magic(hero.center() + Vector3.UP * 0.6, h.ring, 18)
	Fx.shockwave(hero.global_position, h.ring, 2.2)
	_zoom_point = hero.global_position
	_zoom_hold = CELEBRATE + 0.4
	hud.hero_says("win")


## Version 476 (review of 469, fix 7, "deaths you feel"): the boss falls apart over the slow
## finish: bursts of light and bone climb its body from the feet to the head, the floor
## cracks under it, then one last blast as it goes, before the camera turns to the hero.
func _boss_collapse(at: Vector3, tall: float) -> void:
	var col := Color(1.0, 0.6, 0.3)
	Fx.floor_cracks(at, col, 3.2, 4.0)
	for i in 4:
		await get_tree().create_timer(0.24, true, false, true).timeout
		if state != State.VICTORY:
			return
		var y := tall * (0.2 + 0.22 * i)
		var p := at + Vector3(randf_range(-0.5, 0.5), y, randf_range(-0.3, 0.3))
		Fx.impact(p, col.lerp(Color.WHITE, 0.3), 1.6 + 0.3 * i)
		Fx.bone_chunks(p, 10)
		Fx.bones(at, 5)
		Sfx.play("crack", 0.7, 0.8 + 0.1 * i)
		shake(0.18)
	await get_tree().create_timer(0.2, true, false, true).timeout
	if state != State.VICTORY:
		return
	Fx.shockwave(at, Color(1.0, 0.95, 0.85), 6.0, 0.4)
	Fx.dust_ring(at, Color(0.8, 0.72, 0.62, 0.8), 4.5)
	Fx.magic(at + Vector3.UP * tall * 0.5, col, 40)
	hud.flash(Color(1, 0.9, 0.75), 0.3)
	Sfx.play("boom", 0.9, 0.7)
	shake(0.5)


func _win() -> void:
	if race:
		_race_finish_line()
		return
	var boss_name := boss.display_name() if is_instance_valid(boss) else "The boss"
	var where := boss.global_position if is_instance_valid(boss) else hero.global_position
	_look_shown = false
	_boss_feats()
	_report_room_done("F%d Boss" % floor_num)
	Today.add("bosses")   # version 311 (banked with the coins just below)
	if quick and not weekly:
		Today.add("quick")
	_set_state(State.VICTORY)
	finisher(where, 0.3, 1.4, Color(1, 0.5, 0.3))
	_clear_enemy_attacks()
	Pickup.collect_all()
	hud.hide_boss()
	_celebrating = true
	_boss_collapse(where, boss.head_top() if is_instance_valid(boss) else 3.0)
	# Version 688 (12-critic review of 686, fix 1, "payoffs worth the grind"): the boss's coins
	# are inside its chest. They are counted (and saved just below) now; the coin counter
	# shows them as they fly out of it.
	if duel:
		chest_coins = ceili(chest_coins / 3.0)   # (one boss a minute: a third of the pay, like a repeat Hunt)
	var in_chest := chest_coins
	chest_coins = 0
	if in_chest > 0:
		hud.hold_coins(in_chest)
		add_coins(in_chest)
	# (v688: 1.2 s, was 1.4: the chest arcs out of the boss's last blast, at 1.16 s)
	await get_tree().create_timer(1.2, true, false, true).timeout
	var chest := _boss_chest(where)
	if chest == null:
		hud.release_coins()
	Pickup.grant_all()   # coins still flying to the hero count, and are saved
	_save_coins()
	var drops_before := _drops_run
	var cfg := _load_save()
	# A floor's boss beaten for the first time (not in the Daily Crypt): worth sharing,
	# unless it's the tutorial.
	var prev_boss := _best_boss(cfg)
	_share_reason = "boss" if not daily and event == "" and not first_run and not _side_run() and floor_num > prev_boss else ""
	if weekly:
		_share_reason = "weekly"
	_note_floor_one(cfg, true)
	var revenge := "" if _side_run() or first_run else _close_beaten(cfg)
	if not daily and event == "" and not _side_run() and floor_num > prev_boss:
		cfg.set_value("stats", "best_boss", floor_num)
	# The event: shards for the boss, the Queen's fall counted, a hunt's win saved (the day's
	# first on a tier pays a Moon Casket too), and a casket for every Blood Moon run cleared.
	var hunt := {}
	_event_done = event == "hunt" or (event == "run" and floor_num >= Events.RUN_FLOORS)
	if event != "":
		if boss_kind() == str(Events.ev().get("boss", "Q")):
			cfg.set_value(Events.section(), "queen_kills", Events.queen_kills(cfg) + 1)
		if event == "hunt":
			hunt = Events.record_hunt(cfg, event_tier)
			_add_shards(int(hunt.shards))
			var el: Array = Events.top_look()
			if event_tier == Events.tiers().size() and not Events.has_look(cfg, el[0], el[1]):
				Events.give_look(cfg, el[0], el[1])
				hunt.eclipse_look = true
			if hunt.casket:
				_caskets_run += 1
		elif _event_done:
			_add_shards(Events.QUEEN_SHARDS)
			if Events.claim_run_casket(cfg):   # version 216: once a day
				_caskets_run += 1
		else:
			_add_shards(Events.BOSS_SHARDS)
	var shards := _bank_shards(cfg)
	cfg.set_value("stats", "wins", int(cfg.get_value("stats", "wins", 0)) + 1)
	# Version 217 (review 3 fix #2): in the Queen Hunt only the day's first win (the one with
	# the Hunt casket) pays a Bone Drop; it paid one per 1-2 minute fight with no cap.
	# Version 310: Quick Play pays one on the day's first QUICK_DROPS wins only (a two-minute
	# win every time would be the fastest Bone Drops in the game).
	if rush:
		var before := 0.0
		for t in _rush_splits:
			before += float(t)
		_rush_splits.append(_run_time - before)
		_rush_beaten += 1
		print("[rush] boss %d down in %.1f s (hero %s)" % [_rush_beaten, _run_time - before, hero.hero_id if hero else "-"])
		_rush_done = _rush_beaten >= _rush_order.size()
		# (Dec 25 2026: the best counts as each boss falls, with the clock as it stood then: it was
		# kept only at a fall or at the end, so a rush that was left had never happened)
		_rush_new_best = BossRush.record(cfg, Store.owned(), _rush_beaten, _run_time)
		if not _rush_done:
			_save_rush(true)
		else:
			RunSave.clear(RunSave.RUSH_PATH)
			if BossRush.first_clear_today(cfg):
				_earn_drop(cfg)   # the day's first full Boss Rush
	elif duel:
		_duel_done = true   # (a rematch pays no Bone Drop)
	elif weekly:
		# (every clear scored about the same, 61 kills at the chain's cap; how fast and how
		# cleanly it was done is what tells a gold week from a tin one)
		if not _rep.is_empty() and int(_rep.hits) == _room_hits:
			_weekly_clean += 1
		_weekly_speed = Weekly.speed_bonus(_run_time)
		score += _weekly_speed + _weekly_clean * Weekly.CLEAN
		_weekly_mug = Weekly.mug_for(score, true, _weekly_key)
		_weekly_mug_new = Weekly.give_mug(cfg, _weekly_key, _weekly_mug)
		_weekly_first = Weekly.first_clear(cfg, _weekly_key)
		if _weekly_first:
			_earn_drop(cfg)   # the week's first clear
	elif quick:
		if _quick_drop(cfg):
			_earn_drop(cfg)
	elif event != "hunt" or bool(hunt.get("casket", false)):
		_earn_drop(cfg)   # every boss beaten, the tutorial's too (saved just below)
	# Version 218: a repeat Hunt win (no casket) pays a third of the bones and Mastery too;
	# both ladders pay Bone Drops, so full pay kept the drop farm open.
	var repeat_hunt := duel or (event == "hunt" and not bool(hunt.get("casket", false)))
	var chest_bones := roundi(BoneRoad.BOSS_BONES / 3.0) if repeat_hunt else BoneRoad.BOSS_BONES
	_add_bones(chest_bones)
	var boss_points := roundi(HeroMastery.BOSS_POINTS / 3.0) if repeat_hunt else HeroMastery.BOSS_POINTS
	# Version 306 (player panel fix 1): the tutorial win promises Mastery level 2, but its two
	# rooms and the boss came to 14 of the 20 points. The tutorial boss tops the hero up to level 2.
	if first_run and hero:
		var have := HeroMastery.points(cfg, hero.hero_id) + _mastery_unsaved
		boss_points = maxi(boss_points, int(HeroMastery.LEVELS[1]) - have)
	_add_mastery(boss_points)
	var bones := _bank_bones(cfg)
	_take_road(cfg, bones)
	var mastery := _bank_mastery(cfg)
	var best := _save_score(cfg)
	_save_best(cfg, _run.size())
	var heroic_new := prev_boss < Curses.unlock_boss("heroic") and Curses.unlocked("heroic", cfg)
	# The floor-1 win that opens the Crypt Race says so, once.
	# (build 983: not before the MODES board it sends them to is up at home)
	var race_new := unlock_stage(cfg) >= HomeSteps.MODES and not race and not daily and event == "" and Race.unlocked(cfg) \
		and not duel and Race.stat(cfg, "races") == 0 and not bool(cfg.get_value(Race.SECTION, "told", false))
	if race_new:
		cfg.set_value(Race.SECTION, "told", true)
	# Curse mastery: beating the floor 5 boss (or a deeper one) at a Curse Level.
	var rewards := []
	# (80-critic review fix 3, Dec 19: "Curse Rank 19 in one floor": a run started at floor 5
	# beat one boss with every curse on. Only a run from floor 1 counts now.)
	if not daily and event == "" and light < 0 and floor_num >= Store.FREE_FLOORS and Curses.level_of(curses) > 0 and hero \
			and start_floor <= 1 and not race and not _side_run():
		rewards = Curses.record_mastery(cfg, hero.hero_id, Curses.level_of(curses))
	write_save(cfg)
	# Version 688 (12-critic review of 686, fix 1: "merge the victory and the drop"): the Bone
	# Drop this win paid is opened right here, out of the boss's chest, in the room.
	var drop := {}
	if _drops_run > drops_before and chest:
		drop = _open_one_drop()
		if int(drop.get("coins", 0)) > 0:
			hud.hold_coins(int(drop.coins))   # (they fly out of the chest with the boss's)
		chest.set_drop(int(drop.get("tier", -1)) if not drop.is_empty() else -1)
		_chest_look(chest, drop)
	var was_first := first_run
	if was_first:
		Telemetry.step("won")
		_after_tutorial = true
		wakes = 1            # (the King is down: the crypt stirs)
		_wake_news = true
		# Version 211 (Tweaks report #1): the gifts are given here, before _checkpoint(true)
		# saves the run, so a player who goes to the title and presses CONTINUE keeps them too.
		_tutorial_gifts()
	_finish_first_run()
	first_run = false   # from here it's a normal run: saved, with doors and each floor's own skeletons
	_daily_done = daily and floor_num >= Curses.DAILY_FLOORS
	_free_end = not daily and event == "" and not _side_run() and floor_num >= Store.FREE_FLOORS and not Store.owned()
	if _free_end:
		Telemetry.step("free_end_seen")   # v219 (review 4 fix 22): how many reach the Pass offer
	_dive_done = dive
	if _dive_done:
		Telemetry.step("dive_won")
	_quick_done = quick
	_loop_choice = not daily and event == "" and not _side_run() and not _free_end and Loops.loop_end(floor_num)
	# (build 962) A run counts toward the next relic when its first boss falls, or in the other
	# modes when it is done; a run that never got there counts at its death (on_hero_died).
	if not duel and not (rush and not _rush_done) and not (daily and not _daily_done) and (event == "" or _event_done):
		_count_relic_run(was_first)
	_bank_relic_kills()
	if _side_run():
		pass   # the Free Dive and Quick Play save nothing, and a saved run stays as it was
	elif _daily_done or _event_done:
		RunSave.clear()
	elif _loop_choice or _free_end:
		# At the free end the run is kept too: a Pass bought later (a pending payment, or
		# after going back to the title) carries it on from here.
		_checkpoint(false, true)
	else:
		_checkpoint(true)
	var day_bonus := _claim_day_bonus() if _daily_done or _free_end else 0
	var extra := "  (+%d first run today)" % day_bonus if day_bonus > 0 else ""
	if was_first:
		extra += "\n\nHeroes and the Armory are open:\nfind them on the title screen."
	elif _daily_done:
		extra += "\n\nDaily Crypt #%d cleared!%s" % [Curses.day_number(_daily_date), " (Practice)" if _daily_practice else ""]
	elif event == "hunt":
		extra += "\n\n%s %s won!%s" % [Events.word("hunt"), str(Events.tiers()[event_tier - 1].name), ("  +1 %s (today's Hunt %s)" % [Events.word("casket"), Events.word("casket").get_slice(" ", 1).to_lower()]) if hunt.get("casket", false) else ""]
		if hunt.get("eclipse_look", false):
			extra += "\nNew glow: %s! Wear it in Style." % Events.word("top")
	elif _event_done:
		extra += "\n\n" + Events.word("fallen") + (("  +1 %s (today's)" % Events.word("casket")) if _caskets_run > 0 else "")
	elif _loop_choice:
		pass   # (v645 copy pass, review of 633: "+21 coins" was said twice; the two buttons say it)
	elif _quick_done:
		var paid := _quick_text(cfg)
		extra += "\n\n" + paid if paid != "" else ""
	var today := _today_lines().strip_edges()
	# Build 981: with prizes to show, the news are cards among them (_run_prizes); they
	# were one line of text before.
	var cards := []
	if heroic_new:
		cards.append({"kind": "news", "name": "Hard Mode is open", "words": "Hard Mode: its switch is right by PLAY. Tougher from the first room, +75% coins!", "flame": true})
	if race_new:
		cards.append({"kind": "news", "name": "Crypt Race is open", "words": "Crypt Race: race a rival through the crypt. Find it in MODES!", "prize": "league_1"})
	for m: Dictionary in rewards:
		cards.append({"kind": "news", "name": str(m.title), "words": "New Curse reward: %s!" % m.title, "prize": "feats"})
	if today.contains("Today Chest"):
		cards.append({"kind": "coins", "name": "Today Chest is ready", "words": "All three goals done: open the Today Chest in REWARDS!", "prize": "goals"})
	elif today != "":
		cards.append({"kind": "coins", "name": "Goal done: +%d" % (Today.GOAL_COINS * today.count("Today's goal done")), "words": today.get_slice("\n", 0), "prize": "coins"})
	# The chest bursts in front of the hero; then the hero's moment before the end screen
	# covers them (version 129).
	if chest:
		var waited := 0.0
		while is_instance_valid(chest) and not chest.is_open and waited < 4.0 and state == State.VICTORY:
			await get_tree().create_timer(0.05, true, false, true).timeout
			waited += 0.05
		if is_instance_valid(chest) and state == State.VICTORY:
			_chest_payout(chest, in_chest + int(drop.get("coins", 0)), chest_bones)
			hud.chest_count(chest, in_chest + int(drop.get("coins", 0)), chest_bones, drop)
		else:
			hud.release_coins()
		await get_tree().create_timer(0.35, true, false, true).timeout
		# (v710) A won look flies out of it onto the hero, the camera pushing in on them.
		if is_instance_valid(chest) and not chest.look_def.is_empty() and state == State.VICTORY and hero:
			_zoom_point = hero.global_position
			_zoom_hold = maxf(_zoom_hold, BossChest.LOOK_FLY + CELEBRATE + 0.6)
			_push_in = LOOK_PUSH
			var w := 0.0
			while is_instance_valid(chest) and not chest.look_done and w < 1.6 and state == State.VICTORY:
				await get_tree().create_timer(0.05, true, false, true).timeout
				w += 0.05
			await get_tree().create_timer(0.15, true, false, true).timeout
	_celebrate()
	Sfx.play("victory")
	Sfx.play("vo_win", 0.8)
	await get_tree().create_timer(CELEBRATE - 0.2, true, false, true).timeout
	Music.play("dungeon")
	hud.chest_count(null, 0, 0, {})
	hud.release_coins()
	_celebrating = false
	if rush and not _rush_done and state == State.VICTORY and hero and not hero.dead:
		_rush_next()
		return
	hud.hero_quiet()   # the bubble would show through the end screen
	var tap := "Tap to return to the title" if _daily_done or _event_done or _dive_done else "Tap to descend to floor %d" % (floor_num + 1)
	if _quick_done:
		tap = "Tap to try for a better score" if weekly else "Tap for another Quick Play"
	if _event_done and Events.active():
		tap = Hud.EVENT_TAP   # v221: a green BACK TO EVENT (the road and the next Hunt)
	if shards > 0:
		extra = "\n%s  +%d" % [Events.word("shards"), shards] + extra
	var fallen := "%s has fallen." % boss_name if event == "hunt" or quick else "%s of floor %d has fallen." % [boss_name, floor_num]
	if rush:
		fallen = "BOSS RUSH CLEARED!\n%d bosses in %s%s" % [_rush_beaten, BossRush.clock(_run_time), "  ·  NEW BEST!" if _rush_new_best else "\n" + BossRush.best_text(_load_save(), Store.owned())]
		fallen += _rush_split_line()
		tap = "Tap to rush again"
	elif duel:
		fallen = "REMATCH WON!\n" + fallen.replace(" of floor %d" % floor_num, "")
		tap = "Tap to fight again"
	elif weekly:
		fallen = ("WEEKLY CRYPT #%d CLEARED!\n%s" % [Weekly.number(_weekly_key), _weekly_best_line()]).strip_edges()
		hud.end_mug = _weekly_mug
		fallen += "\nSpeed +%s  ·  Unhurt rooms +%s" % [Hud.thousands(_weekly_speed), Hud.thousands(_weekly_clean * Weekly.CLEAN)]
	elif quick:
		fallen = "QUICK PLAY WON!\n" + fallen
		hud.end_big = _stand_big()
	if duel:
		hud.end_big = [BoneTavern.clock(_boss_time), "NEW BEST!  (was %s)" % BoneTavern.clock(_boss_time_was) if _boss_time_new and _boss_time_was > 0.0 \
				else ("Your time to beat" if _boss_time_new else "Best  %s" % BoneTavern.clock(_boss_time_was)), _boss_time_new]
	elif not rush and _boss_time_line() != "":
		fallen += "\n" + _boss_time_line()
	if revenge != "":
		fallen += "\n" + revenge
	# Version 213 (hardest review fix #18): at the end of the free game, what the Pass opens
	# comes first (it was the last line, ~3.6 s after the counts).
	if _free_end:
		fallen = _free_end_text() + "\n\n" + fallen
	elif _dive_done:
		fallen = _dive_text(true)
	var offer := _free_end or (_dive_done and not Store.owned())
	hud.end_hide_best = _side_run() and not weekly
	if hero and is_instance_valid(hero):
		hud.end_hero_def = HeroStyle.styled(_load_save(), Heroes.get_hero(hero.hero_id))   # v388: the hero cheers on the win screen
		if str(drop.get("kind", "")) == "look" and str(drop.get("hero", "")) == hero.hero_id:
			hud.end_hero_def = drop.preview   # (v688: in the look the chest just gave)
	var prizes := _run_prizes(cards, drop, mastery)
	var told := "%s\n\nTime  %s\nSkeletons destroyed  %d\nCoins this run  %s%s\nBone Road  +%d bones%s%s" % [fallen, _format_time(_run_time), _kills, Hud.thousands(run_coins), _heroic_tag(), bones, _skill_line() if prizes.is_empty() else "", extra]
	if _free_end:   # (build 981: its counts in one line, so the prizes fit above the Crypt Pass)
		told = "%s\n%s  ·  %d skeleton%s  ·  +%s coins  ·  +%d bones" % [fallen, _format_time(_run_time), _kills, "" if _kills == 1 else "s", Hud.thousands(run_coins), bones + day_bonus]
	hud.show_end(true, true, told,
		tap, false, score if not duel and not (quick and not weekly) else -1, best, offer)
	if _dive_done:
		hud.set_offer_back("BACK TO TITLE")   # (nothing of the dive is saved)
	# The hero and the rings at their feet would show between the end screen's buttons
	# (as YOU DIED hides them); they come back as the next room starts (place_at).
	if hero:
		hero.visible = false
		_still_tick()
	hud.show_prizes(prizes, "YOU WON")
	hud.show_mastery(mastery)
	# Version 122: once, after the first boss win past the tutorial, the Pass card shows the
	# hero in the Crypt King set (a win is when the set means most).
	# Version 213 (hardest review fix #18): the end of the free game always shows the card (it
	# was hidden exactly there).
	if _free_end or (_dive_done and not Store.owned()):
		hud.show_pass_card(true, pass_hero_def())
	elif not Store.owned() and floor_num >= 3 and not daily and event == "":   # (build 981: not on the first big win, floor 2's)
		var pcfg := _load_save()
		if not bool(pcfg.get_value("shown", "pass_card_win", false)):
			pcfg.set_value("shown", "pass_card_win", true)
			write_save(pcfg)
			hud.show_pass_card(true, pass_hero_def())
	hud.show_end_title(not _daily_done and not _free_end and not _event_done and not _dive_done, "TITLE" if quick or rush or duel else "SAVE AND QUIT")   # (v436 copy pass: was "TITLE  (RUN SAVED)")
	hud.show_end_loop(_loop_choice, _bank_bonus(), Loops.loop_of(floor_num) + 1)
	if _daily_done:
		_ask_end_friends()
		hud.set_end_goal(_daily_goal())
	elif event != "":
		hud.set_end_goal(_event_goal())
	hud.set_drops(Drops.waiting(_load_save()))
	_show_share_card()
	_state_time = 0.0
	var won := "Beat floor %d%s" % [floor_num, " (end of the free game)" if _free_end else (" (Daily Crypt cleared)" if _daily_done else (" (the Free Dive)" if dive else (" (Boss Rush, %d bosses in %s)" % [_rush_beaten, BossRush.clock(_run_time)] if rush else "") + (" (Weekly Crypt #%d)" % Weekly.number(_weekly_key) if weekly else (" (Quick Play)" if quick else (" (Rematch in %s)" % BoneTavern.clock(_boss_time) if duel else "")))))]
	if event == "hunt":
		won = "Won the %s %s (event day %d)" % [Events.word("hunt"), str(Events.tiers()[event_tier - 1].name), Events.day()]
	elif event != "":
		won = "%s run: beat floor %d of %d (event day %d)" % [str(Events.ev().name).capitalize(), floor_num, Events.RUN_FLOORS, Events.day()]
	_last_report = run_report(won, was_first)
	print("[report]\n" + _last_report)
	Telemetry.instance.send("run", _last_report)
	_reveal_feats_soon()
	_reveal_relic_soon()
	# Version 568 (report check of Dec 2): asked on the tutorial's win screen again. Waiting
	# for the third run (v306) meant 5 of 12 new players left before being asked, so the
	# reports never said which phone they had. (Version 142 had moved it off this screen.)
	# Version 591 (12-critic review of 582, fix 3: "HELP FIX BUGS? covers the first VICTORY"):
	# the win screen is the player's own moment, so the question now waits until they tap
	# back to the title (still the same visit, so it is still asked early: _back_to_title).
	_ask_review(was_first)


func on_hero_died() -> void:
	if state == State.DEAD or state == State.VICTORY:
		return
	if race:
		_race_end(false)   # (a racer is knocked down, not killed: this is only a safety net)
		return
	_set_state(State.DEAD)
	if not _side_run():
		_give_back_held(run_coins)
		RunSave.clear()
	var brave := _brave_coins()
	if brave > 0:
		add_coins(brave)
		hud.set_coins(coins)
	_save_coins()
	Sfx.play("vo_lose", 0.8)
	await get_tree().create_timer(0.9, true, false, true).timeout   # (1.4 s before version 164)
	var cfg := _load_save()
	# A Bone Drop for getting somewhere: room 3 or further, or any deeper floor. Not in the
	# tutorial (its win gives the first one). Never for losing a Queen Hunt (version 218: the
	# Hunt sets floor_num to its tier's floor, so every quick loss paid a drop).
	# (Version 280: in the Free Dive only room 3 or further, or a fall in room 1 paid one each time.)
	if not first_run and event != "hunt" and not quick and not rush and not duel and (_room_index >= 2 or (floor_num > 1 and not dive)):
		_earn_drop(cfg)   # (version 310: never for a Quick Play fall, only its wins)
	var bones := _bank_bones(cfg)
	_take_road(cfg, bones)
	var shards := _bank_shards(cfg)
	var mastery := _bank_mastery(cfg)
	# (round-2 Archero 2 review fix 3: "the Official run can end in 9 seconds, no retry") a fall
	# in the Daily's first room gives the Official run back, once a day
	var second := daily and not _daily_practice and not _daily_second and _daily_date == Curses.today() \
			and Curses.retry_ok(cfg, _daily_date, floor_num, _room_index)
	if second:
		Curses.give_retry(cfg, _daily_date)
	var best := _save_score(cfg)
	_note_floor_one(cfg, false)
	_save_best(cfg, _room_index + 1)
	var near := close_call(cfg)
	hud.end_close = near
	write_save(cfg)
	# (as for a Bone Drop: a run that got somewhere, so falling at once over and over wins nothing)
	if not first_run and event != "hunt" and not duel and (not quick or weekly) \
			and (_room_index >= 2 or (floor_num > 1 and not dive and not rush) or _rush_beaten > 0):
		_count_relic_run()
	_bank_relic_kills()
	var was_first := first_run
	if was_first and not bool(cfg.get_value("stats", "first_run_done", false)):
		Telemetry.step("died%d_%s" % [int(cfg.get_value("stats", "tutorial_deaths", 0)) + 1, _step_room()])
	_share_reason = "best" if not daily and event == "" and not _side_run() and not was_first and score > best and score > 0 else ""
	if weekly:
		_share_reason = "weekly"   # every Weekly Crypt run can dare a friend
	var day_bonus := _claim_day_bonus()
	var tutorial_again := first_run and _tutorial_retry()
	if not tutorial_again:
		_finish_first_run()
	var where := "the throne room" if _in_boss_room() else "room %d of %d" % [_room_index + 1, _combat_rooms()]
	if quick and not weekly:
		if _stand_kills < 0:
			_note_stand()
			where = "wave %d, %d seconds to go" % [_stand_wave, ceili(_stand_left)]
		if maxi(_stand_kills, _kills) > 0:
			hud.end_big = _stand_big()
	if rush:
		where = "Boss Rush, boss %d of %d" % [_rush_beaten + 1, BossRush.last_floor(Store.owned())]
		RunSave.clear(RunSave.RUSH_PATH)   # (its best was kept as each boss fell)
	if duel:
		where = "the rematch with the " + DoorHall.boss_title(boss_kind()).trim_prefix("The ")
	if quick:
		where = ("Weekly Crypt #%d, " % Weekly.number(_weekly_key) if weekly else "Quick Play, ") + where
	if event == "hunt":
		where = "the %s (%s)" % [Events.word("hunt"), str(Events.tiers()[event_tier - 1].name).capitalize()]
	elif floor_num > 1 and not rush and not duel:
		where += " on floor %d" % floor_num
	# (The brave-try top-up has its own line below, so "Coins kept" is what the run found.)
	var coin_line := "You earned %s coins.\nSpend them in the Armory!" % Hud.thousands(run_coins) if was_first else "Coins kept  %s%s" % [Hud.thousands(run_coins - brave), _heroic_tag()]
	if day_bonus > 0:
		coin_line += ("  (+%d first run today)" if was_first else "\nFirst run today  +%d coins") % day_bonus
	if brave > 0:
		coin_line += "\nBrave try  +%d coins" % brave
	if bones > 0:
		coin_line += "\nBone Road  +%d bones" % bones
	if shards > 0:
		coin_line += "\n%s  +%d" % [Events.word("shards"), shards]
	coin_line += _today_lines()
	coin_line += _progress_lines()
	if weekly:
		coin_line = (_weekly_best_line() + "\n" + coin_line).strip_edges()
	if rush:
		var rbest := BossRush.best_text(_load_save(), Store.owned())
		coin_line = ("NEW BEST: %d bosses in %s!" % [_rush_beaten, BossRush.clock(BossRush.best_time(_load_save(), Store.owned()))] if _rush_new_best else (rbest if rbest != "" else "Beat a boss to set your best.")) + _rush_split_line() + "\n" + coin_line
	if duel:
		coin_line = ("Your best  %s\n" % BoneTavern.clock(_boss_time_was) if _boss_time_was > 0.0 else "") + coin_line
	if tutorial_again:
		coin_line = "You keep the %s coins for the Armory,\nwhich opens after the tutorial.\nYou start again in this room." % Hud.thousands(run_coins)
	# Free players who got deep hear about the Pass once a session, never mid-run.
	# (Round-6 next fix 2b: a player's first runs end on a quiet screen: one tip, a big TRY
	# AGAIN, smaller HEROES, ARMORY and TITLE, and no Crypt Pass card.)
	var early := roundi(record(_load_save(), "runs")) <= EARLY_RUNS
	hud.end_quiet = early
	var note := not Store.owned() and floor_num >= 3 and event == "" and not duel and (not _pass_note_shown or dive) and not early
	if note:
		_pass_note_shown = true
	var why := death_tip()
	print("[death tip] " + why.replace("\n", " / "))
	if why != "":
		why = "\n\n" + why
	var again := not tutorial_again
	if second:
		# (40-critic round 3, fix 3: "say one thing: Free retry. Go again.") no tip, no streak
		# line and no result card under it: the run that counts is still to come
		why = "\n\nFree retry. Go again!\nA fall in the first room doesn't count."
	if dive:
		why = "\n\n" + _dive_text(false) + why
		again = dive_ready()   # TRY AGAIN only while the Free Dive is still there
	hud.end_hide_best = _side_run() and not weekly
	hud.show_end(true, false, "You fell in %s.%s\n\nTime  %s\nSkeletons destroyed  %d%s\n%s" % [where, why, _format_time(_run_time), _kills, _skill_line(), coin_line],
		"Tap to try again" if again or not dive else "Tap to return to the title", again, score if not quick or weekly else 0, best)
	hud.show_prizes(_run_prizes([], {}, mastery), "YOU STILL WON")
	hud.show_mastery(mastery)
	hud.set_retry_floor(_retry_floor() if again else 1)
	if second:
		hud.set_retry_text("SECOND TRY")
	if again and _retry_floor() > 1:
		_save_start_floor(_retry_floor())   # the title starts there next time too (its button can change it)
	hud.show_end_title(true)
	_ask_end_friends()
	hud.set_end_goal("" if second else (_daily_goal() if daily else (_event_goal() if event != "" else next_goal())))
	hud.set_drops(Drops.waiting(_load_save()))
	if second:
		hud.show_share(false)
	else:
		_show_share_card()
	if note:
		hud.show_pass_card(true, pass_hero_def())   # version 122: a card with the hero in the set
	_state_time = 0.0
	_last_report = run_report("Died on floor %d, %s" % [floor_num, "boss room" + (" (%s %d%% left)" % [near.boss, CloseCall.percent(near.left)] if near.has("left") else "") if _in_boss_room() else "room %d of %d" % [_room_index + 1, _combat_rooms()]])
	print("[report]\n" + _last_report)
	Telemetry.instance.send("run", _last_report)
	_reveal_feats_soon()
	_reveal_relic_soon()
	_ask_reports()


func _on_pause_pressed() -> void:
	if state == State.PLAYING:
		_pause()


func _pause() -> void:
	_save_coins()
	_state_before_pause = state
	_set_state(State.PAUSED)
	get_tree().paused = true
	hud.show_pause(true)


func _resume() -> void:
	away = false   # (a safety net: a tap on RESUME means the player is here)
	hud.show_pause(false)
	get_tree().paused = false
	_set_state(_state_before_pause)


func _set_state(s: int) -> void:
	var was_title := state == State.TITLE
	state = s
	if graphics_level == 3 and was_title != (s == State.TITLE) and is_inside_tree():
		get_viewport().scaling_3d_scale = _scale_3d(graphics_level)   # (title draws bigger, see MENU_PIXELS_HIGH)
	_state_time = 0.0
	if TextSize.scale != 1.0 and s != State.PLAYING and is_inside_tree():
		TextSize.refresh.call_deferred(get_tree())   # (Dec 19 2026, bug 6: screens filled while hidden)
	if hud and (s == State.DEAD or s == State.TITLE):
		hud.hero_quiet()
	if s != State.PLAYING:
		Engine.time_scale = 1.0
		_hit_stop_left = 0.0


func _fade(from: float, to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_ignore_time_scale(true)
	tw.tween_method(hud.set_fade, from, to, seconds)
	await tw.finished


# ---------------------------------------------------------------- saving

func _load_save() -> ConfigFile:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err == OK and cfg.has_section_key("saved", "complete"):
		return cfg
	# save.cfg is missing its end mark (cut off mid-write, or written by an older version)
	# or unreadable: the last good copy is the better bet, if there is one.
	var bak := ConfigFile.new()
	if FileAccess.file_exists(SAVE_BACKUP) and bak.load(SAVE_BACKUP) == OK:
		if not _save_fell_back:
			_save_fell_back = true
			print("[save] save.cfg unreadable or cut off (error %d): using save.cfg.bak" % err)
			if Telemetry.instance:
				Telemetry.instance.catch_error("save.cfg was cut off (error %d); restored the backup" % err)
		return bak
	return cfg


## Writes save.cfg safely: the new file is written beside it and then swapped in, keeping
## the last good one as save.cfg.bak, so a crash or a flat battery mid-write can't wipe
## coins, heroes or the Armory. The "saved" section goes last and marks a complete file.
static func write_save(cfg: ConfigFile) -> void:
	if bench:
		return   # the SPEED TEST changes nothing
	if cfg.has_section("saved"):
		cfg.erase_section("saved")
	cfg.set_value("saved", "complete", true)
	_merge_records(cfg)
	Today.settle_kept(cfg)   # (hard-pass fix 2: a Today Chest kept at the reset pays with this save)
	TrustClock.note(cfg, Curses.day_start_now())
	var tmp := SAVE_PATH + ".tmp"
	if cfg.save(tmp) != OK:
		push_error("couldn't write " + tmp)
		return
	_rec_add.clear()
	_rec_max.clear()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.rename_absolute(SAVE_PATH, SAVE_BACKUP)
	DirAccess.rename_absolute(tmp, SAVE_PATH)
	Store.note_saved(cfg)
	CloudSave.note_changed()


# ---------------------------------------------------------------- records

## Lifetime records for the RECORDS screen (runs, skeletons, time played, best combo...).
## They're counted as they happen and added to the save with its next write, so a busy
## room never writes the save on every kill.
const RECORDS := "records"
static var _rec_add := {}
static var _rec_max := {}


static func record_add(key: String, n: float) -> void:
	_rec_add[key] = float(_rec_add.get(key, 0.0)) + n


static func record_max(key: String, v: int) -> void:
	if v > int(_rec_max.get(key, 0)):
		_rec_max[key] = v


## A record as saved plus what's counted since the last write.
static func record(cfg: ConfigFile, key: String) -> float:
	return float(cfg.get_value(RECORDS, key, 0.0)) + float(_rec_add.get(key, 0.0))


static func record_best(cfg: ConfigFile, key: String) -> int:
	return maxi(int(cfg.get_value(RECORDS, key, 0)), int(_rec_max.get(key, 0)))


static func _merge_records(cfg: ConfigFile) -> void:
	if not cfg.has_section_key(RECORDS, "since"):
		# Saves from before version 79 played without counting: the screen says from when.
		var played := int(cfg.get_value("stats", "best_room", 0)) > 0 or int(cfg.get_value("stats", "wins", 0)) > 0
		cfg.set_value(RECORDS, "since", Time.get_date_string_from_system() if played else "")
	if not cfg.has_section_key(RECORDS, "heroes_filled"):
		_fill_hero_bests(cfg)
	for k: String in _rec_add:
		cfg.set_value(RECORDS, k, float(cfg.get_value(RECORDS, k, 0.0)) + float(_rec_add[k]))
	for k: String in _rec_max:
		cfg.set_value(RECORDS, k, maxi(int(cfg.get_value(RECORDS, k, 0)), int(_rec_max[k])))


## Round-6 fix 6 ("Records fill each hero's best from past runs": a veteran saw "-" by every
## hero, as each hero's own bests were only kept from December 9). Once, on the first save
## after this version, the bests the save can prove are filled in:
## - a player who has only ever played one hero (Hero Mastery points name the heroes played
##   since November 6) gets the save's best score and deepest floor on that hero;
## - a run saved to CONTINUE is that hero's, its floor and score so far.
static func _fill_hero_bests(cfg: ConfigFile) -> void:
	cfg.set_value(RECORDS, "heroes_filled", 1)
	var played := []
	for h: Dictionary in Heroes.LIST:
		if HeroMastery.points(cfg, str(h.id)) > 0:
			played.append(str(h.id))
	if played.size() == 1:
		_raise_hero_best(cfg, played[0], int(cfg.get_value("stats", "best_floor", 0)),
			int(cfg.get_value("stats", "best_score", 0)), "only hero played")
	var run := RunSave.read()
	if not run.is_empty() and not bool(run.get("daily", false)) and str(run.get("event", "")) == "" \
			and Heroes.get_hero(str(run.get("hero_id", ""))).get("id", "") == str(run.get("hero_id", "")):
		var f := int(run.get("floor", 0)) - (1 if bool(run.get("floor_end", false)) else 0)
		_raise_hero_best(cfg, str(run.hero_id), f, int(run.get("score", 0)), "saved run")


static func _raise_hero_best(cfg: ConfigFile, id: String, f: int, sc: int, why: String) -> void:
	if f > int(cfg.get_value(RECORDS, "floor_" + id, 0)):
		cfg.set_value(RECORDS, "floor_" + id, f)
	if sc > int(cfg.get_value(RECORDS, "score_" + id, 0)):
		cfg.set_value(RECORDS, "score_" + id, sc)
	print("[records] %s filled from the save (%s): floor %d, score %d" % [id, why, f, sc])


## Round-6 fix 6: each hero's best Daily Crypt score, from every Daily the save holds. Each
## day's Daily is played with that day's hero (Curses.daily_hero, the same rule since the
## Daily began in October), so the scores the save has always kept ("daily" / date) name
## their hero.
static func daily_bests(cfg: ConfigFile) -> Dictionary:
	var out := {}
	if not cfg.has_section("daily"):
		return out
	for k: String in cfg.get_section_keys("daily"):
		if k.length() != 10 or k[4] != "-" or k[7] != "-":
			continue
		var sc := int(cfg.get_value("daily", k, 0))
		if sc <= 0:
			continue
		var id := Curses.daily_hero(k)
		out[id] = maxi(int(out.get(id, 0)), sc)
	return out


func _open_records() -> void:
	if state != State.TITLE:
		return
	Sfx.play("click")
	var cfg := _load_save()
	var perfect := _perfect_total if _perfect_total >= 0 else int(cfg.get_value("stats", "perfect_total", 0))
	var dailies := 0
	if cfg.has_section("daily"):
		for k: String in cfg.get_section_keys("daily"):
			if k.ends_with("_official"):
				dailies += 1
	# A fresh save shows "-" for the floor and the combo, not "1" and "x0".
	# (bug-fix pass Dec 1: a save from before the records began has wins and a deepest floor
	# but no runs record, and its Deepest floor was dropped as "-")
	var played := roundi(record(cfg, "runs")) > 0 or int(cfg.get_value("stats", "best_score", 0)) > 0 \
			or int(cfg.get_value("stats", "wins", 0)) > 0 or int(cfg.get_value("stats", "best_floor", 1)) > 1
	var combo := record_best(cfg, "best_combo")
	var rows := [
		["Best score", Hud.thousands(int(cfg.get_value("stats", "best_score", 0)))],
		["Deepest floor", str(int(cfg.get_value("stats", "best_floor", 1))) if played else "-"],
		["Bosses defeated", Hud.thousands(int(cfg.get_value("stats", "wins", 0)))],
		# (v456 copy pass: "Runs played 0" beside "Bosses defeated 23": the runs record began
		# after the wins count; never fewer runs than wins)
		["Runs played", Hud.thousands(maxi(roundi(record(cfg, "runs")), int(cfg.get_value("stats", "wins", 0))))],
		["Skeletons destroyed", Hud.thousands(roundi(record(cfg, "kills")))],
		["Time in the crypt", _long_time(record(cfg, "time"))],
		# (hard-pass fix 2: kills in a row, not a multiplier: no "x" beside the Bone Chain's)
		["Most kills in a row", Hud.thousands(combo) if combo > 0 else "-"],
		# (759 review fix 4) the longest Bone Chain, kept for the Feats since version 160
		["Best Bone Chain", "x%.1f" % (Feats.best(cfg, "chain") / 10.0) if Feats.best(cfg, "chain") > 10 else "-"],
		["Perfect dashes", Hud.thousands(perfect)],
		["Coins found", Hud.thousands(roundi(record(cfg, "coins")))],
		["Daily Crypts played", str(dailies)],
		["Bone Drops opened", Hud.thousands(int(cfg.get_value(Drops.SECTION, "opened", 0)))],
		["Daily Crypt streak", "%d day%s" % [Curses.streak(cfg), "" if Curses.streak(cfg) == 1 else "s"]],
	]
	# v469 (review of 456, fix 10: "Records with no zeros next to 23 wins"): once anything is
	# on the board, a record still at nothing is left off the list (a 0, "-", "0m 00s" or
	# "0 days" read as a broken count beside 23 bosses defeated); a new player sees them all.
	var any := false
	for r: Array in rows:
		any = any or not _blank_record(str(r[1]))
	if any:
		rows = rows.filter(func(r: Array) -> bool: return not _blank_record(str(r[1])))
	var since := str(cfg.get_value(RECORDS, "since", ""))
	var note := ""
	if since.length() == 10:
		const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
		var m := clampi(since.substr(5, 2).to_int(), 1, 12)
		note = "Counted since %s %d, %s." % [   # (v562: it promised five stats over the three shown)
			MONTHS[m - 1], since.substr(8, 2).to_int(), since.substr(0, 4)]
	# (759 review fix 4) a row per hero: Mastery, best score and deepest floor with them,
	# kept from this version on (_save_best); a hero never taken down says so
	var heroes := []
	var blank := 0
	var dailies_by_hero := daily_bests(cfg)
	for h: Dictionary in Heroes.LIST:
		var id := str(h.id)
		var lvl := HeroMastery.level(cfg, id)
		var best_score := int(cfg.get_value(RECORDS, "score_" + id, 0))
		var deepest := int(cfg.get_value(RECORDS, "floor_" + id, 0))
		var locked := not Heroes.unlocked(cfg, id)
		var sub := "%s · Mastery %d" % [str(h.title), lvl]
		if bool(cfg.get_value(Feats.SECTION, "won_" + id, false)):
			sub += " · boss beaten"
		if best_score <= 0 and deepest <= 0 and not locked:
			blank += 1
		if locked:
			sub = str(h.title) + (" · Crypt Pass hero" if Heroes.pass_only(id) else " · not hired yet")
		var day_best := int(dailies_by_hero.get(id, 0))
		heroes.append({"id": id, "name": Heroes.hero_name(h), "sub": sub, "locked": locked,
			"score": Hud.thousands(best_score) if best_score > 0 else "-", "floor": str(deepest) if deepest > 0 else "-",
			"daily": Hud.thousands(day_best) if day_best > 0 else "-"})
	# (Archero 2 review repairs, Dec 10: rows of dashes read as broken. Each hero's bests are
	# kept since version 764, so a hero not played since then shows "-" until their next run.)
	if blank > 0:
		note = "A hero's BEST and FLOOR fill in from their next run." + ("\n" + note if note != "" else "")
	hud.show_records(true, rows, note, heroes)


static func _blank_record(v: String) -> bool:
	return v in ["0", "-", "0m 00s", "0 days", "x0"]


## "2h 05m" or "12m 30s".
static func _long_time(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%dh %02dm" % [s / 3600, (s % 3600) / 60]
	return "%dm %02ds" % [s / 60, s % 60]


## One Bone Drop earned, into `cfg` (the caller saves it). At most Drops.MAX_PER_RUN a run.
func _earn_drop(cfg: ConfigFile) -> void:
	if _drops_run >= Drops.MAX_PER_RUN:
		return
	_drops_run += 1
	Drops.add(cfg)


func _add_bones(n: int) -> void:
	_road_unsaved += n
	_road_shown += n


## Unsaved Bone Road bones into `cfg` (the caller saves it). Returns the bones earned since
## the last end screen, for this one to show.
func _bank_bones(cfg: ConfigFile) -> int:
	BoneRoad.add(cfg, _road_unsaved)
	_road_unsaved = 0
	var n := _road_shown
	_road_shown = 0
	return n


## Build 983 (thirty new players: "what are bones for?"): the Bone Road's prizes this run's
## `n` bones reached are the player's at once, as cards on the end screen; they waited behind
## REWARDS, BONE ROAD and CLAIM. (The road's last prize, a look, is still taken there.)
func _take_road(cfg: ConfigFile, n: int) -> void:
	_road_won = []
	var now := BoneRoad.bones(cfg)
	for i in BoneRoad.next_index(cfg):
		var s := BoneRoad.step(i)
		if int(s.at) <= now - n or s.has("prize") or BoneRoad.claim(cfg, i).is_empty():
			continue
		if s.kind == "coins":
			coins += int(s.n)
			cfg.set_value("stats", "coins", coins)
			record_add("coins", s.n)
		_road_won.append(s)
		print("[road] won %d: %s" % [i, BoneRoad.reward_text(s)])


var _road_won: Array = []   # for the end screen's shelf


## Moon Shards (events.gd), boosted on double days and with the Crypt Pass. Shown on the
## HUD as they come in.
func _add_shards(n: int) -> void:
	if event == "" or n <= 0 or bench:
		return
	var k := Events.boosted(n, Store.owned())
	_shards_unsaved += k
	_shards_shown += k
	hud.set_shards(_shards_shown)


## Unsaved Moon Shards into `cfg` (the caller saves it). Returns the shards since the last
## end screen.
func _bank_shards(cfg: ConfigFile) -> int:
	Events.add_shards(cfg, _shards_unsaved)
	_shards_unsaved = 0
	var n := _shards_shown
	_shards_shown = 0
	return n


## The gold line on an event's end screens: how far to the next event road prize.
func _event_goal() -> String:
	var cfg := _load_save()
	var i := Events.next_index(cfg)
	if Events.ready_count(cfg) > 0:
		return "Event road: %d prize%s to claim!" % [Events.ready_count(cfg), "" if Events.ready_count(cfg) == 1 else "s"]
	if i >= Events.road().size():
		var bl := Events.bonus_line(cfg)   # v218: says "tomorrow" once today's is paid
		return "Event road complete! " + bl.left(1).to_upper() + bl.substr(1)
	# (40-critic round 3, fix 5: "I can't find the prize outfits") the set's next look, while
	# there is one (the small prizes before it are on the road's bar)
	var nl := Events.next_look(cfg)
	if int(nl[0]) >= 0:
		return "Event road: %d more %s to the %s" % [int((nl[1] as Dictionary).at) - Events.shards(cfg), Events.word("unit"), Events.step_text(nl[1])]
	return "Event road: %d more %s to %s" % [int(Events.road()[i].at) - Events.shards(cfg), Events.word("unit"), Events.step_text(Events.road()[i])]


## Starts the Blood Moon run ("run") or the Queen Hunt ("hunt") on tier `tier`, from the
## event screen.
func start_event(kind: String, tier := 1) -> void:
	if state != State.TITLE or not Events.active():
		return
	_event_requested = kind
	_event_tier_requested = tier
	hud.show_event(false)
	_start_run()


## Version 135: the big splash, once when an event begins and once at each new chapter,
## shown on the title a moment after it appears (and not over another screen).
func _maybe_event_splash(force := false) -> void:
	await get_tree().create_timer(0.9, true, false, true).timeout
	var e := Events.current()
	# Version 306 (player panel fix 1): not before the third run (it was the first title after
	# the tutorial, a full-screen story before the player had seen floor 2).
	if e.is_empty() or unlock_stage() < CALM_RUNS or state != State.TITLE or not hud.title_visible() or hud.covers_world():
		return
	var cfg := _load_save()
	var c := Events.chapter(e)
	var seen := int(cfg.get_value(Events.section(e), "splash", 0))
	if seen >= c + 1 and not force:
		return
	cfg.set_value(Events.section(e), "splash", c + 1)
	write_save(cfg)
	var ch: Dictionary = Events.chapter_info(e)
	var clock := "Ends in %s" % Events.time_text(Events.seconds_left(e))
	if seen == 0:
		# The event's first splash: its name, the story, and the chapter on now.
		hud.show_event_splash("THE EVENT HAS BEGUN", str(e.name), "CHAPTER %d  ·  %s\n%s" % [c + 1, ch.name, ch.text],
				str(e.story), "%d days  ·  %s" % [int(e.days), clock], Events.eclipse(e))
	else:
		hud.show_event_splash("%s  ·  CHAPTER %d" % [e.name, c + 1], str(ch.name), str(ch.text), "", clock, Events.eclipse(e))


## Version 135: an event that ended pays out what was left on it, with a note on the title.
## True when something was paid (the title is shown again then, with the new coins).
func _settle_events() -> bool:
	var cfg := _load_save()
	var r := Events.settle(cfg)
	var small := r.is_empty()
	if small:
		r = LightEvents.settle(cfg)   # (build 968: a one-week event's prizes left unclaimed)
	if r.is_empty():
		return false
	coins += int(r.coins)
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	record_add("coins", r.coins)
	if hud.title_visible():
		hud.show_title(true, _best_text(), coins)   # (before the note: it clears the last one)
	hud.set_coins(coins)
	var parts := []
	if int(r.prizes) > 0:
		parts.append("%d road prize%s" % [r.prizes, "" if int(r.prizes) == 1 else "s"])
	if small and str(r.look) != "":
		parts[0] = "the " + str(r.look) if int(r.prizes) == 1 else "%s, the %s among them" % [parts[0], str(r.look)]
	if not small and int(r.caskets) > 0:
		parts.append("%d %s" % [r.caskets, r.casket if int(r.caskets) == 1 else r.casket_n])
	# (build 966: "The Frostfall is over. Unclaimed 21 road prizes: +675 coins" said nothing of the
	# looks and Bone Drops among them)
	hud.menu_note("%s\nPaid out to you: %s%s" % ["%s is over." % str(r.name) if small else str(r.over), " and ".join(parts), " (+%s coins)" % Hud.thousands(int(r.coins)) if int(r.coins) > 0 else ""], 6.0, 1.2)
	hud.set_drops(Drops.waiting(_load_save()))
	return true


func _open_event() -> void:
	home_seen(HomeSteps.EVENT)
	if state == State.TITLE and (Events.active() or (not Events.coming().is_empty() and not LightEvents.live())):
		hud.show_event(true)
	else:
		_open_light()   # (round-6 fix 6: between the big events the title's event chip is the light event's)


## Claims event road step `i` (events.gd), like the Bone Road's.
func _claim_event_road(i: int) -> void:
	var cfg := _load_save()
	# v219 (review 4 fix 26): the road's Crypt Pass row (EventScreen.PASS_INDEX + step)
	var on_pass := i >= EventScreen.PASS_INDEX
	var s := Events.claim_pass(cfg, i - EventScreen.PASS_INDEX) if on_pass else Events.claim(cfg, i)
	if s.is_empty():
		return
	if s.kind == "coins":
		coins += int(s.n)
		cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	if s.kind == "coins":
		record_add("coins", s.n)
	hud.set_coins(coins)
	Sfx.play("upgrade")
	if s.kind == "look":
		Sfx.play("sting", 0.9)
		hud.callout("%s: %s!" % [Events.word("pass_set" if on_pass else "set").to_upper(), Events.step_text(s)], Color(0.8, 0.88, 1.0) if on_pass else Events.ev().color.lightened(0.15))
		hud.refresh_looks_badge()   # (Version 192: the new look shows on the Style button)
	else:
		Sfx.play("coin", 0.6, 1.2)
	print("[event road] claimed %d: %s" % [i, Events.step_text(s)])
	hud.set_drops(Drops.waiting(_load_save()))
	hud.refresh_event()


func _open_caskets() -> void:
	if state in [State.TITLE, State.DEAD, State.VICTORY]:
		var n := Events.caskets(_load_save())
		if n > 0:
			Sfx.play("click")
			hud.open_caskets(n, _open_one_casket)


## Opens one Moon Casket and gives what's inside (the drop screen shows it).
func _open_one_casket() -> Dictionary:
	var cfg := _load_save()
	var r := Events.open_casket(cfg)
	if r.is_empty():
		return r
	if int(r.coins) > 0:
		coins += int(r.coins)
		cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	if int(r.coins) > 0:
		record_add("coins", r.coins)
	hud.set_coins(coins)
	print("[casket] %s %s" % [r.name, str(r.text).replace("\n", " ")])
	hud.refresh_looks_badge.call_deferred()
	return r


## The Moon Surge, run every frame (_process).
func _update_surge(delta: float) -> void:
	var fighting := event != "" and Floors.blood_moon() and state == State.PLAYING and not _in_boss_room() and alive_enemies > 0
	if not fighting:
		if surge > 0.0 or _surge_on:
			surge = move_toward(surge, 0.0, delta * 1.5)
			if surge <= 0.0:
				_surge_on = false
			_show_surge(false)
		return
	_surge_t += delta
	var t := fmod(_surge_t, SURGE_EVERY + SURGE_TIME)
	var on := t >= SURGE_EVERY
	var warn := t >= SURGE_EVERY - SURGE_WARN and not on
	if on and not _surge_on:
		_surge_on = true
		hud.callout("BLOOD MOON SURGE!", Color(1.0, 0.3, 0.25))
		Sfx.play("roar", 0.7)
		shake(0.35)
		buzz(60)
	elif not on:
		_surge_on = false
	surge = move_toward(surge, 1.0 if on else 0.0, delta * (2.5 if on else 1.2))
	_show_surge(warn)


func _show_surge(warn: bool) -> void:
	hud.set_surge(surge, warn)
	if _moon:
		_moon.light_energy = _moon_energy * (1.0 + 0.7 * surge)


func _end_surge() -> void:
	surge = 0.0
	_surge_t = 0.0
	_surge_on = false
	if hud:
		hud.set_surge(0.0, false)
		hud.set_surge(0.0, false, true)
		hud.set_shards(-1)


## True while the room's fight is still on: skeletons standing, or waves still to come.
func fight_on() -> bool:
	return alive_enemies > 0 or _waves_left > 0 or _wave_pending


## Version 241 (whole-game review fix 12), the Omen of Night (and from version 242 the Dark
## Room door): the room's own light nearly goes out and the hero's lantern becomes the light of the room, so skeletons come out of the
## dark (their eyes, shots and every warning on the floor still glow). Darkness: Light (the
## comfort setting) keeps more of the room's light.
const NIGHT_AMBIENT := 0.08
const NIGHT_SUN := 0.05
const NIGHT_LANTERN := 2.4
const NIGHT_RANGE := 6.0   # it hangs 3.6 m up, so it lights about 4.8 m of floor round the hero


func _night_light() -> void:
	var night: bool = _omen("night") > 0 or _door.get("kind", "") == "dark" or week_rule() == "dark"   # v242: the Dark Room
	if hero and hero.lantern:
		hero.lantern.light_energy = NIGHT_LANTERN if night else Hero.LANTERN_ENERGY
		hero.lantern.omni_range = NIGHT_RANGE if night else Hero.LANTERN_RANGE
	if not night or _env == null:
		return
	var keep := 2.0 if light_dark else 1.0
	_env.ambient_light_energy *= minf(1.0, NIGHT_AMBIENT * keep)
	_moon_energy *= minf(1.0, NIGHT_SUN * keep)
	if _moon:
		_moon.light_energy = _moon_energy


## The Blood Moon Queen's Eclipse: the moon goes dark (the room's light dims) and comes back.
const ECLIPSE_AMBIENT := 0.2   # v219 review: 0.35 + the darker v219 floor grid made it -58%
var _eclipse_k := 0.0
var _eclipse_eff := 0.0   # v219: how dark it really is (Darkness: Light dims a third as much)
var _eclipse_tw: Tween


func set_eclipse(on: bool) -> void:
	if _eclipse_tw:
		_eclipse_tw.kill()
	# Version 217 (review 3 fix #7): a lighter Eclipse (ambient -35%, moon -70%; it was -55%
	# and -85% under a 0.35 black veil, and the room went nearly black in every Queen fight).
	var amb := _env.ambient_light_energy / maxf(1.0 - ECLIPSE_AMBIENT * _eclipse_eff, 0.01)
	_eclipse_tw = create_tween()
	var dim := 0.33 if light_dark else 1.0   # v219: Darkness: Light
	_eclipse_tw.tween_method(func(k: float):
		_eclipse_k = k
		k *= dim
		_eclipse_eff = k
		if _moon:
			_moon.light_energy = _moon_energy * (1.0 - 0.45 * k)   # v219 review: was 0.7
		_env.ambient_light_energy = amb * (1.0 - ECLIPSE_AMBIENT * k)
		hud.set_surge(k * 0.7, false, true), _eclipse_k, 1.0 if on else 0.0, 0.6)


## Skeletons walk faster in a Moon Surge (enemy.gd walk).
func surge_mult() -> float:
	return 1.0 + 0.4 * surge


## Hero Mastery points for this run's hero, saved with the coins like the bones.
func _add_mastery(n: int, callout := false) -> void:
	if hero == null:
		return
	if hero.hero_id != _mastery_hero and _mastery_unsaved > 0:
		_save_coins()   # (never happens mid-run, but points always go to the hero who earned them)
	_mastery_hero = hero.hero_id
	var before := HeroMastery.points(_load_save(), hero.hero_id) + _mastery_unsaved
	_mastery_unsaved += n
	_mastery_shown += n
	_mastery_run += n
	# A level reached in the middle of a run gets its moment straight away: a gold burst and a
	# chime as the room ends, then a gold line over the blessing cards (the rewards themselves
	# come with the end screen). A boss's level-up is the end screen's to show.
	var lv := HeroMastery.step_for(before + n)   # (Dec 16: a Legend Star past 20 too)
	if callout and lv > HeroMastery.step_for(before):
		_mastery_callout = "%s %s!\n%s" % [str(Heroes.get_hero(hero.hero_id).title).to_upper(), HeroMastery.step_name(lv),
			HeroMastery.level_text(lv, hero.hero_id)]
		Sfx.play("upgrade", 0.8, 1.0 + 0.04 * mini(lv, HeroMastery.MAX_LEVEL))
		Fx.magic(hero.center(), Color(1.0, 0.82, 0.3), 30)


## Saves this run's unsaved mastery points into `cfg`, gives the rewards of any level reached
## (coins straight into the purse) and returns what the end screen shows: {id, name, color,
## before, after, gained, levels} (see Hud.show_mastery), or {} with no hero.
func _bank_mastery(cfg: ConfigFile) -> Dictionary:
	var id := _mastery_hero if _mastery_hero != "" else (hero.hero_id if hero else "")
	if id == "":
		return {}
	HeroMastery.add(cfg, id, _mastery_unsaved)
	_mastery_unsaved = 0
	var gained := _mastery_shown
	_mastery_shown = 0
	var after := HeroMastery.points(cfg, id)
	var g := _give_mastery(cfg, id)
	var def := HeroStyle.styled(cfg, Heroes.get_hero(id))
	return {"id": id, "name": def.title, "color": def.ring, "before": after - gained, "after": after, "gained": gained, "levels": g.levels}


## Gives the rewards of levels reached since the last time into `cfg` (the caller saves it).
func _give_mastery(cfg: ConfigFile, id: String) -> Dictionary:
	var g := HeroMastery.grant(cfg, id)
	if int(g.coins) > 0:
		coins += int(g.coins)
		cfg.set_value("stats", "coins", coins)
		record_add("coins", g.coins)
		hud.set_coins(coins)
	for l: Dictionary in g.levels:
		print("[mastery] %s level %d: %s" % [id, l.level, HeroMastery.level_text(l.level, id)])
	return g


## Back on the title after leaving a run mid-way (or the end screen): levels reached on the
## way that weren't given yet are given here. Returns the note to show on the title ("").
func _give_mastery_on_title() -> String:
	_mastery_shown = 0
	if _mastery_hero == "":
		return ""
	var cfg := _load_save()
	var g := _give_mastery(cfg, _mastery_hero)
	if g.levels.is_empty():
		return ""
	write_save(cfg)
	var last: Dictionary = g.levels[-1]
	return "%s %s!\n%s" % [Heroes.get_hero(_mastery_hero).title.to_upper(), HeroMastery.step_name(last.level),
		", ".join(g.levels.map(func(l): return HeroMastery.level_text(l.level, _mastery_hero)))]


func _title_hero_line(id: String, trial := false) -> void:
	var cfg := _load_save()
	hud.set_title_hero(Heroes.full_name(Heroes.get_hero(id)) + (" (free trial run)" if trial else ""), HeroMastery.level(cfg, id), HeroMastery.has_frame(cfg, id))
	_prewarm_looks(id)


## Version 375 (visual review of 366, fix 8): the pictures the menus will ask for are made
## ahead of time while the title is up (LookShots.prewarm): the Legend Vault's twelve on
## this hero first (each takes about a second), then this hero's looks for the Style cards
## (v383: Style first for anyone who can't buy a Vault look yet). Before the first run only
## the Style ones, after a longer wait; on Low graphics only the Vault's (a slow phone keeps
## its frames for the title).
var _prewarmed := ""

func _prewarm_looks(id: String) -> void:
	if id == _prewarmed or bench:
		return
	# Version 383 (visual review of 375, fix 8): a new player's Style cards (Glow, Aura) opened
	# on drawn symbols, as nothing was made ahead before the first run. Now this hero's own
	# looks are made ahead for everyone (after a longer wait before the first run, while the
	# phone warms up), and first for anyone who can't buy a Legend Vault look yet: those are
	# the cards they open.
	var first := first_run_pending()
	if first and graphics_level <= 0:
		return
	_prewarmed = id
	var vault: Array = []
	if not first:
		for d: Dictionary in Legends.LIST:
			if d.get("ready", false):
				vault.append([id, "legend", str(d.id)])
	var style: Array = []
	if graphics_level > 0:
		var event_on := Events.active() or not Events.coming().is_empty()
		for it: Dictionary in HeroStyle.items(id):
			if it.has("event") and not event_on or it.has("light") and not LightEvents.near(str(it.light)):
				continue
			style.append([id, str(it.slot), str(it.key)])
	var jobs: Array = vault + style if coins >= Legends.LIST[0].price else style + vault
	LookShots.prewarm(jobs, 6.0 if first else 1.5)


func _open_road() -> void:
	if state == State.TITLE:
		Sfx.play("click")
		hud.open_road(_load_save())


func _claim_road(i: int) -> void:
	var cfg := _load_save()
	var s := BoneRoad.claim(cfg, i)
	if s.is_empty():
		return
	if s.kind == "coins":
		coins += int(s.n)
		cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	if s.kind == "coins":
		record_add("coins", s.n)
	hud.set_coins(coins)
	Sfx.play("upgrade")
	Sfx.play("coin", 0.6, 1.2)
	if s.has("prize"):   # (v254: the road's last prize, a look found nowhere else)
		hud.callout("NEW %s AURA!" % str(HeroStyle.extra(s.prize[0], s.prize[1]).name).to_upper(), Color(1.0, 0.85, 0.55))
	print("[road] claimed %d: %s" % [i, BoneRoad.reward_text(s)])
	hud.open_road(_load_save())


## Version 399 (fix 10 critic): CLAIM ALL on the Bone Road, one save for the lot.
func _claim_road_all() -> void:
	var cfg := _load_save()
	var gained := 0
	var n := 0
	var prize := []
	for i in BoneRoad.next_index(cfg):
		var s := BoneRoad.claim(cfg, i)
		if s.is_empty():
			continue
		n += 1
		if s.kind == "coins":
			gained += int(s.n)
		if s.has("prize"):
			prize = s.prize
	if n == 0:
		return
	coins += gained
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	if gained > 0:
		record_add("coins", gained)
	hud.set_coins(coins)
	Sfx.play("upgrade")
	Sfx.play("coin", 0.6, 1.2)
	if not prize.is_empty():
		hud.callout("NEW %s AURA!" % str(HeroStyle.extra(prize[0], prize[1]).name).to_upper(), Color(1.0, 0.85, 0.55))
	print("[road] claimed all: %d rewards, %d coins" % [n, gained])
	hud.open_road(_load_save())


func _open_drops() -> void:
	if state in [State.TITLE, State.DEAD, State.VICTORY]:
		Sfx.play("click")
		hud.open_drops(Drops.waiting(_load_save()), _open_one_drop)


## Opens one waiting Bone Drop and gives what's inside (the drop screen shows it).
func _open_one_drop() -> Dictionary:
	var cfg := _load_save()
	var r := Drops.open(cfg)
	if r.is_empty():
		return r
	if int(r.coins) > 0:
		coins += int(r.coins)
		cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	if int(r.coins) > 0:
		record_add("coins", r.coins)
	hud.set_coins(coins)
	print("[drop] %s %s" % [r.name, str(r.text).replace("\n", " ")])
	return r


func _drops_closed() -> void:
	hud.set_drops(Drops.waiting(_load_save()))
	if hud.prizes_shown():
		_prizes_worn()   # (a look put on in there)
	if hud.armory_visible():
		hud.show_armory(true, _armory_rows(), coins)   # (v606: opened from the Armory's Bone Drop row)
	hud.refresh_event()
	if state == State.TITLE and hud.title_visible():
		hud.show_title(true, _best_text(), coins)


func add_coins(n: int) -> void:
	coins += n
	run_coins += n
	record_add("coins", n)
	if not bench:
		Today.add("coins", n)   # version 311
	hud.set_coins(coins)


# ---------------------------------------------------------------- Feats

## Feats that can happen any moment in a run: counted in one run (perfect dodges, specials,
## kills, the chain, blessings, the score).
func _feat_check() -> void:
	if first_run or _rep.is_empty():
		return
	# Version 218: the floor Feats need a real floor. The Queen Hunt sets floor_num to its
	# tier's floor (2-6), so Quick Feet and Chain Lord came from one Hunt fight.
	# (Version 280: the Free Dive's floor 6 counts as the floor 3 it is as strong as.)
	var fl := strength_floor() if event == "" else 0
	if int(_rep.perfect) >= 15 and fl >= 3:
		_feat("dodger")
	if int(_rep.perfect) >= 40:
		_feat("perfectionist")
	if _kills >= 150:
		_feat("centurion")
	if fl >= 4:
		_best_chain4 = maxf(_best_chain4, chain)
		if chain >= 2.999:
			_feat("chainlord")
	if score >= 20000:
		_feat("highscore")
	var held := 0
	for k in _taken:
		held += int(_taken[k])
	if held >= 12:
		_feat("blessed")


## Feats for a boss beaten (called before anything else in _win).
func _boss_feats() -> void:
	_boss_trophy()
	if first_run or _rep.is_empty() or not hero:
		return
	var cfg := _load_save()
	var no_hit := int(_rep.hits) == _room_hits
	# Version 217 (review 3 fix #3): the floor Feats need a normal run. The Queen Hunt sets
	# floor_num to its tier's floor, so one Hunt fight gave "Beat the boss of floor 5".
	var normal := event == "" and not _side_run()   # (v280: the Free Dive's floor 6 isn't one reached; v310 nor Quick Play's)
	if normal and floor_num >= 3 and _run_time - float(_rep.room_start) < 30.0:
		_feat("bossbreaker", cfg)
	var specials := int(_rep.special) - _room_special
	Feats.note_best(cfg, "boss_special", specials)
	if specials >= 4:
		_feat("specialist", cfg)
	if no_hit:
		_feat("cleankill", cfg)
	if normal and floor_num != _continued_floor and int(_rep.hits) == _floor_hits:
		_feat("flawless", cfg)
	if hero.health <= hero.max_health * 0.15:
		_feat("laststand", cfg)
	if normal and floor_num >= 3 and not daily:
		_feat("halfway", cfg)
	if normal and floor_num >= 5 and not daily:
		_feat("conqueror", cfg)
	if daily and not _daily_practice and floor_num >= Curses.DAILY_FLOORS:
		_feat("dailywin", cfg)
	cfg.set_value(Feats.SECTION, "won_" + hero.hero_id, true)
	_feat_account(cfg)
	write_save(cfg)


## Feats kept across runs (the Daily streak, a boss with every hero, Mastery 10), and the
## best counts towards the counted Feats, for the Feats screen. Into `cfg` (saved by the caller).
func _feat_bests(cfg: ConfigFile) -> void:
	if not _rep.is_empty() and not first_run:
		var fl := strength_floor() if event == "" else 0   # v218 (and v280's Free Dive): see _feat_check
		Feats.note_best(cfg, "perfect", int(_rep.perfect))
		if fl >= 3:
			Feats.note_best(cfg, "perfect3", int(_rep.perfect))
		Feats.note_best(cfg, "chain_hold", int(_best_chain_hold))
		if fl >= 4:
			Feats.note_best(cfg, "chain4", roundi(_best_chain4 * 10.0))
		Feats.note_best(cfg, "special", int(_rep.special))
		Feats.note_best(cfg, "kills", _kills)
		Feats.note_best(cfg, "chain", roundi(maxf(float(_rep.best_chain), chain) * 10.0))
		Feats.note_best(cfg, "score", score)
		var held := 0
		for k in _taken:
			held += int(_taken[k])
		Feats.note_best(cfg, "blessings", held)
	_feat_account(cfg)


func _feat_account(cfg: ConfigFile) -> void:
	var streak := Curses.streak(cfg)
	Feats.note_best(cfg, "streak", streak)
	if streak >= 7:
		_feat("faithful", cfg)
	var won := 0
	var top := 0
	for h: Dictionary in Heroes.LIST:
		if bool(cfg.get_value(Feats.SECTION, "won_" + str(h.id), false)):
			won += 1
		top = maxi(top, HeroMastery.level(cfg, h.id))
	Feats.note_best(cfg, "heroes", won)
	Feats.note_best(cfg, "mastery", top)
	if won >= 4:
		_feat("fourheroes", cfg)
	if top >= 10:
		_feat("legend", cfg)


## Feat `id` done: saved (into `cfg` when given, the caller saves; otherwise now), with a
## gold toast naming the look it gave.
func _feat(id: String, cfg: ConfigFile = null) -> void:
	if _feats_got.get(id, false) or (first_run and state != State.TITLE):
		return
	_feats_got[id] = true
	var f: Dictionary
	if cfg == null and state == State.PLAYING:
		# Mid-fight: the toast now, the save at the end of the room (_save_coins). Feats already
		# won were put in _feats_got at the run's start, so no save file is read on a kill frame.
		f = Feats.get_feat(id)
		_feats_unsaved.append(id)
	else:
		var own := cfg == null
		if own:
			cfg = _load_save()
		f = Feats.complete(cfg, id)
		if f.is_empty():
			return
		if own:
			write_save(cfg)
	if state != State.TITLE:
		_feats_run.append(id)
	report_event("feat")
	hud.feat_toast(str(f.name), Feats.reward_label(f))
	if vibration:
		Input.vibrate_handheld(40)


## Feats done mid-fight go into `cfg` (the caller saves).
func _flush_feats(cfg: ConfigFile) -> void:
	for id in _feats_unsaved:
		Feats.complete(cfg, id)
	_feats_unsaved.clear()
	for k in _taught_unsaved:   # (version 283: tips learned mid-fight, mark_taught)
		cfg.set_value("taught", k, true)
	_taught_unsaved.clear()


func _save_coins() -> void:
	var cfg := _load_save()
	_bank_today(cfg)   # version 311: before the coins, which a finished goal adds to
	LightEvents.bank(cfg, light)
	cfg.set_value("stats", "coins", coins)
	_flush_feats(cfg)
	BoneRoad.add(cfg, _road_unsaved)
	_road_unsaved = 0
	Events.add_shards(cfg, _shards_unsaved)   # (the end screen shows _shards_shown)
	_shards_unsaved = 0
	HeroMastery.add(cfg, _mastery_hero, _mastery_unsaved)
	_mastery_unsaved = 0
	_feat_bests(cfg)   # after the Mastery points, so Legend sees the new level
	if _perfect_total >= 0:
		cfg.set_value("stats", "perfect_total", _perfect_total)
	write_save(cfg)
	if state != State.TITLE and not race and not _side_run():
		RunSave.bank(run_coins)   # (v280: a race or the Free Dive set a saved run's coins to its own)


func _set_music(on: bool, save := true) -> void:
	Music.set_enabled(on)
	hud.set_toggles(Music.enabled, Sfx.enabled)
	if save:
		var cfg := _load_save()
		cfg.set_value("settings", "music", on)
		write_save(cfg)


func _set_sounds(on: bool, save := true) -> void:
	Sfx.enabled = on
	hud.set_toggles(Music.enabled, Sfx.enabled)
	if save:
		var cfg := _load_save()
		cfg.set_value("settings", "sounds", on)
		write_save(cfg)


## Screen shake: 2 full, 1 reduced (a third as strong), 0 off.
func _set_shake(level: int, save := true) -> void:
	level = clampi(level, 0, 2)
	shake_scale = [0.0, 0.35, 1.0][level]
	hud.set_shake_label(level)
	if save:
		var cfg := _load_save()
		cfg.set_value("settings", "shake", level)
		write_save(cfg)


## Version 219 (review 4 fix 32): the comfort settings.
func _set_flashes(level: int, save := true) -> void:
	level = clampi(level, 0, 2)
	flash_scale = [0.0, 0.3, 1.0][level]
	hud.set_flashes_label(level)
	_save_setting("flashes", level, save)


func _set_left_hand(on: bool, save := true) -> void:
	hud.set_left_hand(on)
	_save_setting("left_hand", on, save)


## Settings > Tavern: walk round it through the hero's eyes, or the still picture with its
## buttons. Changed on the title, the room is built again the other way.
func _set_tavern_walk(on: bool, save := true) -> void:
	var was := BoneTavern.walk_in
	BoneTavern.walk_in = on
	hud.set_tavern_walk_label(on)
	_save_setting("tavern_walk", on, save)
	if on != was and _tavern != null and is_instance_valid(_tavern):
		_tavern_close()


func _set_tavern_turn(level: int, save := true) -> void:
	level = clampi(level, 0, 2)
	TavernWalk.turning = [0.75, 1.0, 1.4][level]
	hud.set_tavern_turn_label(level)
	_save_setting("tavern_turn", level, save)


## "Tap anything and you walk to it" has been seen, or done.
func _tap_tip_read() -> void:
	var cfg := _load_save()
	cfg.set_value(BoneTavern.SECTION, "tap_tip", true)
	write_save(cfg)


func _set_button_size(level: int, save := true) -> void:
	level = clampi(level, 0, 2)
	hud.set_button_size(level)
	_save_setting("button_size", level, save)


func _set_darkness(light: bool, save := true) -> void:
	light_dark = light
	hud.set_darkness_label(light)
	if _eclipse_k > 0.0 and save:
		set_eclipse(true)   # v220: changed mid-Eclipse, it takes effect now
	_save_setting("darkness_light", light, save)


func _save_setting(key: String, value: Variant, save: bool) -> void:
	if save:
		Sfx.play("click")
		var cfg := _load_save()
		cfg.set_value("settings", key, value)
		write_save(cfg)


## The short buzz when the hero is hit.
## A short buzz when Vibration is on (version 122: PERFECT, Phase 2, level ups, rewards).
func buzz(ms: int) -> void:
	if Game.vibration:
		Input.vibrate_handheld(ms)


## Dec 19 2026 (80-critic re-review): the Text size setting (TextSize: Big = 20% bigger
## small text, nothing under 15 px), on every screen at once.
## Dec 19 2026: each boss's time this Boss Rush, for the end screen ("Boss times 0:14 · 0:22 ...").
func _rush_split_line() -> String:
	if _rush_splits.is_empty():
		return ""
	var parts: Array = []
	for t in _rush_splits:
		parts.append(BossRush.clock(float(t)))
	return "\nBoss times  " + " · ".join(parts)


## Build 982: Settings > Calm fights: short trails, few numbers and soft sparks all the time.
func _set_calm(on: bool, save := true) -> void:
	Calm.always = on
	hud.set_calm_label(on)
	if save:
		Sfx.play("click")
		var cfg := _load_save()
		cfg.set_value("settings", "calm", on)
		write_save(cfg)


func _set_text_big(on: bool, save := true) -> void:
	TextSize.set_big(on, get_tree())
	hud.set_text_big_label(on)
	if save:
		var cfg := _load_save()
		cfg.set_value("settings", "text_big", on)
		write_save(cfg)


func _set_colorblind(on: bool, save := true) -> void:
	colorblind = on
	hud.set_colorblind_label(on)
	ShotLook.refresh_danger()   # (fix 6 of the 80-critic review: enemy shots too)
	if save:
		var cfg := _load_save()
		cfg.set_value("settings", "colorblind", on)
		write_save(cfg)


func _set_vibration(on: bool, save := true) -> void:
	vibration = on
	hud.set_vibration_label(on)
	if save:
		var cfg := _load_save()
		cfg.set_value("settings", "vibration", on)
		write_save(cfg)


## Send reports on or off, from Settings or the pause menu. Off also deletes any reports
## still waiting on the phone.
func _set_reports(on: bool) -> void:
	var cfg := _load_save()
	cfg.set_value("settings", "reports", on)
	write_save(cfg)
	hud.set_reports_label(on, Telemetry.configured())
	if not on and Telemetry.instance:
		Telemetry.instance.clear_queue()   # nothing waiting goes out after a no
	Sfx.play("click")


## Version 143: phone reminders (PhoneReminders), off until the player says yes.
func _set_reminders(on: bool) -> void:
	var cfg := _load_save()
	if on:
		PhoneReminders.enable(cfg)
	else:
		PhoneReminders.disable(cfg)
	write_save(cfg)
	PhoneReminders.refresh(cfg)
	hud.set_reminders_label(on)
	if on:
		hud.menu_note("Reminders on: at most one a day, in the evening.", 3.0, 0.3)
	Sfx.play("click")


## Back in the game (after Android's notification question, or the phone's settings): say
## so if reminders are on but the phone blocks them, once per change.
var _rem_blocked_said := false
func _check_reminders_allowed() -> void:
	var cfg := _load_save()
	var blocked := PhoneReminders.blocked(cfg)
	hud.set_reminders_label(PhoneReminders.on(cfg), blocked)
	if blocked and not _rem_blocked_said and state != State.PLAYING:
		hud.menu_note("Reminders are blocked: allow notifications in your phone's Settings.", 5.0, 0.3)
	_rem_blocked_said = blocked


## Asked once, on the title after a boss win that wasn't the tutorial's (the player knows
## the game by then), or from the third run while an event is near (v306). Never on
## top of the reports question, a splash or a menu.
func _ask_reminders_on_title() -> void:
	var cfg := _load_save()
	if PhoneReminders.asked(cfg) or first_run_pending():
		return
	var wins := int(cfg.get_value("stats", "wins", 0))
	var event_near := not Events.current().is_empty() or not Events.coming().is_empty()
	if unlock_stage(cfg) < HomeSteps.MODES or wins < 2 and not (event_near and wins >= 1 and unlock_stage(cfg) >= CALM_RUNS) and not "remindask" in OS.get_cmdline_user_args():
		return
	await get_tree().create_timer(2.2, true, false, true).timeout
	if state != State.TITLE or not hud.title_visible() or hud.covers_world() or hud.reports_ask_visible() \
			or hud.settings_visible() or hud.feedback_visible() or _load_save().has_section_key("settings", PhoneReminders.KEY):
		return
	if Telemetry.configured() and not _load_save().has_section_key("settings", "reports"):
		return   # the reports question comes first; this one waits for the next title
	cfg = _load_save()
	cfg.set_value("settings", PhoneReminders.ASKED, true)   # asked once, whatever the answer
	write_save(cfg)
	var e := Events.current() if not Events.current().is_empty() else Events.coming()
	hud.show_reminders_ask(true, "" if e.is_empty() else str(e.name).capitalize())


## Reports are off until the player says yes. The game asks once: on the title after the
## opening scene (below), or a moment after a run ends if that question was skipped by
## starting a run, unless they've already chosen in the pause menu.
func _ask_reports() -> void:
	if not Telemetry.configured() or _load_save().has_section_key("settings", "reports"):
		return
	# Version 116: not before the first boss win (a new player's first screen used to be an
	# 80-word data question). After that, any run's end can ask. (Version 306 waited for the
	# third run; version 568 asks from the tutorial win on, see above.)
	if int(_load_save().get_value("stats", "wins", 0)) <= 0:
		return
	await get_tree().create_timer(1.6, true, false, true).timeout
	while (hud.relic_won_visible() or not _relic_due.is_empty()) and state in [State.DEAD, State.VICTORY]:
		await get_tree().create_timer(0.4, true, false, true).timeout   # (build 962: a new relic first)
	if hud.prizes_shown():
		return   # (build 981: never over what the run won; the title asks)
	if state in [State.DEAD, State.VICTORY] and not hud.armory_visible() and not hud.pass_visible() and not hud.heroes_visible() \
			and not hud.drops_visible() and not _load_save().has_section_key("settings", "reports"):
		hud.show_reports_ask(true)


## Google Play's rating card: a moment after a boss win past the tutorial (a happy moment,
## never after a death). Not while the reports question is still waiting, so the two never
## pile up; the next boss win asks instead.
## Version 171: asked up to REVIEW_MAX times, at least REVIEW_GAP_DAYS apart (it used to be
## once ever, so everyone asked during open testing, when reviews stay private, would never
## be asked again after the public launch). Google still decides whether the card shows.
const REVIEW_MAX := 3
const REVIEW_GAP_DAYS := 21

func _ask_review(was_first: bool) -> void:
	var cfg := _load_save()
	# Version 217 (review 3 fix #5): never at the end of the free floors, where the Crypt
	# Pass offer is (a star rating asked at the paywall invites angry reviews).
	if was_first or _free_end or not _review_due(cfg):
		return
	if Telemetry.configured() and not cfg.has_section_key("settings", "reports"):
		return
	await get_tree().create_timer(2.5, true, false, true).timeout
	if state != State.VICTORY or (UpdateGate.instance and UpdateGate.instance.showing()) or hud.relic_won_visible():
		return
	if "autoplay" in OS.get_cmdline_user_args():
		print("[review] would ask for a rating now (floor %d, ask %d)" % [floor_num, int(cfg.get_value("stats", "review_n", 0)) + 1])
		return
	if UpdateGate.ask_review():
		cfg = _load_save()
		cfg.set_value("stats", "review_asked", true)
		cfg.set_value("stats", "review_n", int(cfg.get_value("stats", "review_n", 0)) + 1)
		cfg.set_value("stats", "review_at", int(Time.get_unix_time_from_system()))
		cfg.set_value("stats", "review_build", BUILD)
		write_save(cfg)


## Whether a boss win now may bring up the rating card.
static func _review_due(cfg: ConfigFile) -> bool:
	var n := int(cfg.get_value("stats", "review_n", 0))
	if n == 0 and bool(cfg.get_value("stats", "review_asked", false)):
		# Asked once before version 171 (on a test build): count that ask from now, so the
		# next one comes REVIEW_GAP_DAYS later.
		n = 1
		cfg.set_value("stats", "review_n", 1)
		cfg.set_value("stats", "review_at", int(Time.get_unix_time_from_system()))
		write_save(cfg)
	if n >= REVIEW_MAX:
		return false
	return n == 0 or Time.get_unix_time_from_system() - float(cfg.get_value("stats", "review_at", 0)) >= REVIEW_GAP_DAYS * 86400.0


## What Google Play said after the rating card was asked for (play_update.gd), for the
## run report. Google never says whether the card showed or what was rated.
func note_review(ok: int, detail: String) -> void:
	var cfg := _load_save()
	cfg.set_value("stats", "review_result", ("done" if ok == 1 else "failed: ") + ("" if ok == 1 else detail.left(80)))
	write_save(cfg)


## Asked as soon as the opening scene hands over to the title, from the very first launch:
## testers often open the game without finishing a run, so the end-of-run question alone
## left almost everyone unasked.
func _ask_reports_on_title(wait := 0.6) -> void:
	var cfg := _load_save()
	if not Telemetry.configured() or cfg.has_section_key("settings", "reports"):
		return
	if int(cfg.get_value("stats", "wins", 0)) <= 0:
		return   # asked after the first boss win instead (_ask_reports)
	await get_tree().create_timer(wait, true, false, true).timeout
	# (v591: after a run a Mastery card or event splash may be up first: it waits for the
	# title to be clear, up to 40 s, rather than skipping the question until the next run)
	for tries in 40:
		if state != State.TITLE or _load_save().has_section_key("settings", "reports"):
			return
		if hud.title_visible() and not hud.covers_world() and not hud.armory_visible() and not hud.pass_visible() \
				and not hud.heroes_visible() and not hud.daily_visible() and not hud.modes_visible() and not hud.records_visible():
			hud.show_reports_ask(true)
			return
		if wait < 1.0:
			return   # (the launch ask keeps its old once-only check)
		await get_tree().create_timer(1.0, true, false, true).timeout


## The note sent once a day when the game opens (with reports on), so the developer can
## see who is playing even when nobody finishes a run.
func open_text() -> String:
	var cfg := _load_save()
	return "Opened the game (launch %d) | Runs started %d | Tutorial done %s | Best floor %d | Wins %d | Crypt Pass %s | Hero %s" % [
		int(cfg.get_value("stats", "launches", 1)), roundi(record(cfg, "runs")), "no" if first_run_pending() else "yes",
		int(cfg.get_value("stats", "best_floor", 1)), int(cfg.get_value("stats", "wins", 0)),
		"yes" if Store.owned(cfg) else "no", Heroes.get_hero(Heroes.selected(cfg)).title]


## A short "where are we" line for error and crash reports.
func where_text() -> String:
	return "%s%s, floor %d room %d, %s, %s into the run | %d s after launch, %s" % [State.keys()[state],
		" (" + loading + ")" if loading != "" else "", floor_num, _room_index + 1,
		hero.hero_id if hero else "no hero", _format_time(_run_time), Time.get_ticks_msec() / 1000, memory_text()]


## Saves where the game is now, so if it crashes the next launch's report says where (only
## with reports on). Called at launch, during loading, on the title and as each room starts.
func note_spot() -> void:
	_note_memory()
	if Telemetry.instance:
		Telemetry.instance.session_open(true)


# ---------------------------------------------------------------- memory

## Phones with less memory than this start on Low graphics, which needs less graphics memory
## (no glow, shadows or smoothing, and a smaller 3D picture). On version 59 a vivo Y27 crashed
## when its graphics driver ran out of memory. Players can still pick High in Pause.
const LOW_MEMORY_GB := 5.0
## What the loading screen is doing ("loading 3/6"), for crash reports (and, from round-6
## fix 5, the "last step" note: Telemetry.crumb).
var loading := "":
	set(v):
		loading = v
		Telemetry.crumb(v)
var _mem_peak := 0
var _mem_peak_video := 0
static var _ram_gb := -2.0


## The phone's memory in GB (-1 if unknown).
static func ram_gb() -> float:
	if _ram_gb > -2.0:
		return _ram_gb
	var bytes := float(OS.get_memory_info().get("physical", -1))
	if bytes <= 0.0:
		bytes = _proc_kb("/proc/meminfo", "MemTotal:") * 1024.0
	_ram_gb = bytes / 1073741824.0 if bytes > 0.0 else -1.0
	return _ram_gb


static func ram_text() -> String:
	var gb := ram_gb()
	return "%.1f GB" % gb if gb > 0.0 else "unknown"


static func low_memory_phone() -> bool:
	if "lowmem" in OS.get_cmdline_user_args():
		return true   # (the lab: test a 3-4 GB phone's savings on a computer)
	var gb := ram_gb()
	return gb > 0.0 and gb < LOW_MEMORY_GB


## Memory the game is using right now, as Android counts it, and the graphics part.
## (Dec 15 crash check: and how much the phone still has free, so a report from a game that
## closed says whether Android ran out of memory and shut it.)
static func memory_text() -> String:
	var t := "memory %d MB (graphics %d MB)" % [_proc_kb("/proc/self/status", "VmRSS:") / 1024, _video_mb()]
	var free_kb := _proc_kb("/proc/meminfo", "MemAvailable:")
	if free_kb > 0:
		t += ", phone free %d MB" % (free_kb / 1024)
	return t


static func _video_mb() -> int:
	return int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)


func _note_memory() -> void:
	_mem_peak = maxi(_mem_peak, _proc_kb("/proc/self/status", "VmRSS:") / 1024)
	_mem_peak_video = maxi(_mem_peak_video, _video_mb())


## A number (in kB) from a /proc file line such as "VmRSS:   123456 kB"; 0 if unreadable.
## Dec 15 crash check: on Android Godot's own file reader can't open /proc (it only opens the
## game's own folders), so since version 77 every phone sent "memory 0 MB" and "RAM unknown",
## and low_memory_phone() was never true: the Nokia G310's (4 GB) memory savings in the
## warm-up, the Style screen and the Bone Drop never ran on the phone they were made for.
## There the line is read through Java (java.io.RandomAccessFile), which can.
static func _proc_kb(path: String, key: String) -> int:
	if OS.get_name() == "Android":
		return _proc_kb_java(path, key)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	for i in 80:
		var line := f.get_line()
		if line.begins_with(key):
			return _kb_of(line, key)
		if f.eof_reached():
			break
	return 0


static func _kb_of(line: String, key: String) -> int:
	return int(line.substr(key.length()).strip_edges().get_slice(" ", 0))


static var _raf_class = null
static var _raf_broken := false


static func _proc_kb_java(path: String, key: String) -> int:
	if _raf_broken:
		return 0
	if _raf_class == null:
		_raf_class = JavaClassWrapper.wrap("java.io.RandomAccessFile")
		if _raf_class == null:
			_raf_broken = true
			return 0
	var f = _raf_class.RandomAccessFile(path, "r")
	if f == null:
		_raf_broken = true   # (try once: a phone that refuses says "unknown", not an error a second)
		return 0
	var kb := 0
	for i in 80:
		var line = f.readLine()
		if not line is String:
			break
		if (line as String).begins_with(key):
			kb = _kb_of(line, key)
			break
	f.close()
	return kb


## Called once a second of play, after a room's first 3 seconds. When most of the last eight
## seconds ran under 45 frames a second (the median, so one hitch can't do it), graphics step
## down one level (High, Medium, Low); on Low, under 38 holds the game at a steady 30. It
## keeps watching after a step, and three good minutes and it stops until next time.
func _watch_frame_rate(fps: float) -> void:
	_auto_fps.append(fps)
	if _auto_fps.size() > 8:
		_auto_fps.pop_front()
	_auto_seen += 1
	if _auto_fps.size() == 8 and graphics_level > 0:
		var sorted := _auto_fps.duplicate()
		sorted.sort()
		if sorted[4] < (45.0 if graphics_level > 1 else 38.0):
			var first := graphics_level == 3 or not bool(_load_save().get_value("settings", "graphics_auto", false))
			# Version 165: far too slow (under 28) goes straight to Low · 30 FPS.
			_set_graphics(0 if sorted[4] < 28.0 else graphics_level - 1, true, true)
			_auto_fps.clear()
			_auto_seen = 0
			print("[graphics] frame rate %d: stepped down to %s" % [roundi(sorted[4]), GRAPHICS_NAMES[graphics_level]])
			if not first_run and first:
				hud.tip("GRAPHICS: set to %s for a smoother game." % GRAPHICS_NAMES[graphics_level], 4.0)
			return
	if _auto_seen >= 180:
		_auto_graphics = false


## Graphics level from the save: the new setting, or the old High/Low one (version 132 and
## before). Phones with little memory start on Low.
static func _saved_graphics(cfg: ConfigFile) -> int:
	if cfg.has_section_key("settings", "graphics"):
		return clampi(int(cfg.get_value("settings", "graphics", 3)), 0, 3)
	if cfg.has_section_key("settings", "high_graphics"):
		return 3 if bool(cfg.get_value("settings", "high_graphics", true)) else 1
	if weak_gpu():
		return 0   # version 165: Low · 30 FPS (a Nokia G310 ran Medium at 20 FPS, Low · 30 steady)
	return 1 if low_memory_phone() else 3


## Version 165: graphics chips too slow for this game's High or Medium, so a new install
## starts on Low · 30 FPS (the frame-rate watch can't be relied on to get there: a Nokia G310
## with an Adreno 619 played its whole tutorial on Medium at 20 FPS). Older and budget
## Adreno (600 to 619 and the 500s), Mali G31 to G57 and T-series, PowerVR and software ones.
static func weak_gpu(gpu := "") -> bool:
	if gpu == "":
		gpu = RenderingServer.get_video_adapter_name()
	var g := gpu.to_lower()
	if g.contains("swiftshader") or g.contains("llvmpipe") or g.contains("powervr"):
		return OS.has_feature("mobile")
	var adreno := g.find("adreno")
	if adreno >= 0:
		var digits := ""
		for ch in g.substr(adreno):
			if ch >= "0" and ch <= "9":
				digits += ch
			elif digits != "":
				break
		var n := int(digits) if digits != "" else 0
		return n > 0 and n <= 619
	for m in ["mali-g31", "mali-g51", "mali-g52", "mali-g57", "mali-t"]:
		if g.contains(m):
			return true
	return false


## The frame rate of the slowest 1% of frames, from a run's frame-length counts (0 if none).
static func one_percent_low(hist: PackedInt32Array) -> float:
	var n := 0
	for c in hist:
		n += c
	if n == 0:
		return 0.0
	var left := maxi(1, n / 100)
	for ms in range(hist.size() - 1, -1, -1):
		left -= hist[ms]
		if left <= 0:
			return 1000.0 / maxf(1.0, ms + 0.5)
	return 0.0


## The share of frames that came on time (within a quarter of the frame-rate limit's frame):
## 1.0 = perfectly steady.
static func steady_share(hist: PackedInt32Array) -> float:
	var n := 0
	var ok := 0
	var limit := 1000.0 / maxf(1.0, Engine.max_fps) * 1.25
	for ms in hist.size():
		n += hist[ms]
		if ms + 0.5 <= limit:
			ok += hist[ms]
	return float(ok) / n if n > 0 else 0.0


## How sharp the 3D world is drawn: 0.85 of the screen on High (0.7 on Low), but never more
## than about 1.9 million pixels (1.2 on Low). A phone set to its sharpest screen mode (a
## Galaxy S23 Ultra at 1440 x 3088 has 4.4 million pixels) would otherwise draw almost twice
## as much as at its usual 1080 x 2316, for a difference too small to see on a phone.
## Medium sits between: 1.55 million pixels, at most 0.78 of the screen.
## (Dec 17: 2.75 million for one build, 17d-17f, so a 1080 x 2520 screen drew at its own size;
## the Fold's and S23 Ultra's speed tests fell from 57-59 FPS to 41-48, so back to 1.9.)
const PIXELS_HIGH := 1.9e6
const PIXELS_MEDIUM := 1.55e6
const PIXELS_LOW := 1.2e6
## Round-6 fix 5: "Low · 30 FPS", the weakest phones' level, draws the world smaller again
## (about a fifth fewer pixels: 0.64 of a 720 x 1612 screen, not 0.7).
const PIXELS_LOWEST := 1.0e6

## 3D edge smoothing (MSAA) only off phones. Version 141: on a phone, Godot 4.7's
## Compatibility renderer makes a new framebuffer EVERY frame when MSAA is used with a
## smaller-than-screen 3D picture (the "render to texture" path in
## RenderSceneBuffersGLES3::_check_render_buffers never counts as set up), and never frees
## them. After some play there are tens of thousands; changing Graphics then deletes the
## picture they all point at, and on Jesse's Galaxy S23 Ultra (Adreno 740) the screen broke:
## v139 drew the world small in the top-left corner (High to Medium mid-run), v140 (MSAA kept
## on) froze the screen after switching to Low. Without MSAA nothing piles up.
static func msaa_ok() -> bool:
	return not OS.has_feature("mobile")


## Dec 17 (Jesse's Fold screenshot: "heroes on home screen look like shit... and bosses in
## fight too", stair-stepped pixel edges): on a screen wider than SharpScreen.MAX_WIDTH (the
## Galaxy Z Fold's 1968-wide inner screen) the game draws into a 1080-wide picture first, and
## High then drew the 3D world at only 0.85 of THAT (918 x 1019 on a 1968 x 2184 screen, every
## 3D pixel blown up more than twice, with no edge smoothing on phones). There the 3D world now
## uses the whole pixel budget: drawn bigger than the 1080 picture and shrunk into it
## (supersampling, which smooths the edges), at the same pixel count an ordinary 1080 x 2400
## phone already draws on High. Other screens keep the old caps except High's, now 1.0.
const WRAPPED_CAP_HIGH := 1.25
const WRAPPED_CAP_MEDIUM := 1.1

## Dec 17 (Jesse: "double check you can't do any better"): the title screen (hero and King
## close up, nothing else to run) draws its 3D world bigger than the screen on High and shrinks
## it in (supersampling: smooth edges, the only edge smoothing that works on phones here, as
## MSAA leaks and FXAA/SMAA do nothing in the Compatibility renderer). Fights keep PIXELS_HIGH.
const MENU_PIXELS_HIGH := 4.7e6
const MENU_CAP_HIGH := 1.4
const MENU_WRAPPED_CAP_HIGH := 1.6

func _rescale_3d() -> void:
	if is_inside_tree():
		get_viewport().scaling_3d_scale = _scale_3d(graphics_level)


func _scale_3d(level: int) -> float:
	var win := SharpScreen.draw_size(self)
	var px := maxf(1.0, float(win.x) * float(win.y))
	var budget: float = [PIXELS_LOWEST, PIXELS_LOW, PIXELS_MEDIUM, PIXELS_HIGH][level]
	var caps := [0.64, 0.7, 0.78, 1.0]
	if SharpScreen.view != null:
		caps = [0.64, 0.7, WRAPPED_CAP_MEDIUM, WRAPPED_CAP_HIGH]
	if level == 3 and state == State.TITLE:
		budget = MENU_PIXELS_HIGH
		caps[3] = MENU_WRAPPED_CAP_HIGH if SharpScreen.view != null else MENU_CAP_HIGH
	if level == 0 and weak_gpu():
		# 80-critic review fix 1 (Dec 18): the Nokia G310 (Adreno 619) on Low · 30 still ran
		# real runs at 19-25 frames a second, steady only 15-85% of the time (its speed test 28).
		# A weak chip on the lowest setting draws the world at 0.56 (a quarter fewer pixels than
		# 0.64); the menus and the HUD stay full size and sharp.
		caps[0] = 0.56
	return clampf(sqrt(budget / px), 0.5, caps[level])


## The size the 3D world is drawn at, and the screen's, for run reports ("918x1969 of 1080x2316").
func _draw_size_text() -> String:
	var win := SharpScreen.draw_size(self)
	var k := get_viewport().scaling_3d_scale
	var scr := get_window().size
	if scr != win:   # version 384: "918x1969 of 1080x2316 on 1440x3088"
		return "%dx%d of %dx%d on %dx%d" % [roundi(win.x * k), roundi(win.y * k), win.x, win.y, scr.x, scr.y]
	return "%dx%d of %dx%d" % [roundi(win.x * k), roundi(win.y * k), win.x, win.y]


## High looks best. Medium drops the moon's shadows (soft shadow discs stand in) and (off
## phones) edge smoothing and draws a little smaller; Low also turns off glow, outlines and colour grading
## and draws the 3D world smaller still, for smoother play on older phones. The lowest level
## holds the game at 30 frames a second.
func _set_graphics(level: int, save := true, by_watch := false) -> void:
	level = clampi(level, 0, 3)
	var high := level >= 2
	graphics_level = level
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if level == 3 and msaa_ok() else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = _scale_3d(level)
	# (Dec 9, Jesse's friends at 9 FPS: the Nokia G310's speed test on Low went from 28 FPS
	# and 218k triangles (Nov 28) to 15 FPS and 760k since the sculpted skeletons, 12k
	# triangles each. The sculpts carry simpler versions of themselves (import LODs); the
	# lower the setting, the sooner a body far enough away is drawn with one)
	vp.mesh_lod_threshold = [8.0, 4.0, 2.0, 1.0][level]
	_env.glow_enabled = high
	_env.adjustment_enabled = high   # an extra full-screen pass; Low skips it
	LowGlow.set_high(get_tree(), high)   # (v633: Low's halo cards stand in for the glow pass)
	_moon.shadow_enabled = level == 3
	_high_graphics = high
	Engine.max_fps = 30 if level == 0 else 60   # no need to drain the battery past what phones show
	Actor.show_blobs(level < 3)
	ActorShade.ensure(self)   # (v705: on Medium and Low each body throws its own shadow; it hides their spots)
	# Version 384 (review of v383, fix 2): Low keeps the dark edge, so crowds of the same
	# skeleton (the Tomb's mummies) don't melt into one shape. Only "Low · 30 FPS", for the
	# weakest phones, goes without.
	CharacterVisual.outlines = level >= 1
	MenuBackdrop.set_cheap(not high)
	for a: Actor in Actor.all:
		if is_instance_valid(a) and a.visual:
			a.visual.refresh_outline()
	if Room.current:
		Room.current.apply_graphics(high)
	hud.set_graphics_label(level)
	if save:
		if not by_watch:
			_auto_graphics = false   # the player has chosen
			_auto_rewatch = false
		var cfg := _load_save()
		cfg.set_value("settings", "graphics", level)
		cfg.set_value("settings", "graphics_auto", by_watch)
		if cfg.has_section_key("settings", "high_graphics"):
			cfg.erase_section_key("settings", "high_graphics")
		write_save(cfg)


# ---------------------------------------------------------------- armory

func _open_armory() -> void:
	if state != State.TITLE and state != State.DEAD:
		return
	Sfx.play("click")
	_tavern_go("armory", func(): hud.show_armory(true, _armory_rows(), coins))


func _open_heroes() -> void:
	if state != State.TITLE and state != State.DEAD:
		return
	Sfx.play("click")
	_tavern_go("heroes", func(): hud.show_heroes(true, _hero_rows(), coins))


func _hero_rows() -> Array:
	var cfg := _load_save()
	var chosen := Heroes.selected(cfg)
	var rows := []
	for h: Dictionary in Heroes.LIST:
		var m := Curses.mastery(cfg, h.id)
		var badge := Curses.mastery_title(m, h.id)
		var unlocked := Heroes.unlocked(cfg, h.id)
		rows.append({"id": h.id, "name": h.title, "badge": badge, "mastery": m, "cost": h.cost,
			"unlocked": unlocked, "selected": h.id == chosen and _trial_hero == "",
			"trial": state == State.TITLE and not unlocked and not bool(cfg.get_value(TRIAL_SECTION, h.id, false)),
			"trying": h.id == _trial_hero, "def": HeroStyle.styled(cfg, h), "points": HeroMastery.points(cfg, h.id),
			"frame": HeroMastery.has_frame(cfg, h.id), "frame_color": HeroMastery.frame_color(HeroMastery.level(cfg, h.id)),
			"new_looks": HeroStyle.unseen(cfg, h.id) if unlocked else 0})   # a locked hero's tab doesn't count looks
	return rows


## The Mastery screen for hero `id` (from the Heroes screen).
func _open_mastery(id: String) -> void:
	hud.open_mastery(_load_save(), id, coins if state == State.TITLE else -1)


## Training (version 132): HeroMastery.TRAIN_COST coins buy hero `id` TRAIN_POINTS mastery
## points, TRAIN_PER_DAY times a day, on the title only. Levels reached give their rewards
## at once, as after a run.
func _train_hero(id: String) -> void:
	var cfg := _load_save()
	var today := Curses.today()
	if state != State.TITLE or not Heroes.unlocked(cfg, id) \
			or HeroMastery.train_left(cfg, today) <= 0 or coins < HeroMastery.TRAIN_COST:
		Sfx.play("hurt")
		return
	var before := HeroMastery.points(cfg, id)
	coins -= HeroMastery.TRAIN_COST
	cfg.set_value("stats", "coins", coins)
	HeroMastery.train(cfg, id, today)
	var g := _give_mastery(cfg, id)
	write_save(cfg)
	hud.set_coins(coins)
	Sfx.play("coin", 0.7, 0.9)
	Sfx.play("upgrade", 0.6)
	buzz(25)
	print("[train] %s +%d points for %d coins (%d left today)" % [id, HeroMastery.TRAIN_POINTS, HeroMastery.TRAIN_COST, HeroMastery.train_left(cfg, today)])
	hud.mastery_trained(cfg, id, before, coins, g.levels)
	# The hero on the title: its Mastery line, and its frame in the new rank's colour.
	if hero and hero.hero_id == id and _trial_hero == "":
		_title_hero_line(id)
		if not g.levels.is_empty():
			_swap_hero(id, true)
	if hud.heroes_visible():
		hud.show_heroes(true, _hero_rows(), coins)
	hud.show_title(hud.title_visible(), _best_text(), coins)


## The Feats screen (from the Style screen); opening it clears the NEW tag.
func _open_feats(for_hero := "") -> void:
	var cfg := _load_save()
	cfg.set_value(Feats.SECTION, "new", false)
	write_save(cfg)
	var id := for_hero if for_hero != "" else hud.style_hero()
	hud.open_feats(cfg, id if id != "" else str(cfg.get_value("heroes", "selected", "rogue")))


# ---------------------------------------------------------------- the relics (build 962)

var _relic_due := {}            # won, and not shown yet
var _relic_then := Callable()   # what goes on once it was shown
var _relic_counted := false     # this run has counted toward the next one
var _relic_replay := false      # its big button says TRY IT NOW


## The relic this run is fought with: the player's own; in the Daily and the Weekly the same one
## for everybody; none in the tutorial and the Crypt Race.
func _give_relic() -> void:
	if hero == null or bench or race or first_run:
		return
	var id := Relics.of_day(Curses.daily_rng(961, _daily_date)) if daily or weekly else Relics.worn(_load_save())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("relic="):
			id = a.substr(6)   # (the robot)
	if id != hero.relic:
		hero.take_relic(id)


## A run has ended that got somewhere: one more toward the next relic, and the relic if that was
## the last one it needed. (The tutorial's win counts, and so does the run that goes on from it.)
func _count_relic_run(tutorial := false) -> void:
	if _relic_counted or race or bench:
		return
	_relic_counted = not tutorial   # (what the tutorial's run goes on to do counts as well)
	var cfg := _load_save()
	var r := Relics.run_done(cfg)
	write_save(cfg)
	if not r.is_empty():
		_relic_due = r
		print("[run] relic won: %s, %d of %d" % [r.id, Relics.won(cfg), Relics.LIST.size()])


func _bank_relic_kills() -> void:
	if hero == null or not is_instance_valid(hero) or hero.relic_fight == null or bench:
		return
	var f := hero.relic_fight
	if not _rep.is_empty():
		_rep["relic"] = "%s, %d of %d foes, %d hits" % [Relics.def(hero.relic).title, f.kills_run, _kills, f._hits]
	if f.kills <= 0:
		return
	var cfg := _load_save()
	Relics.add_kills(cfg, hero.relic, f.kills)
	write_save(cfg)
	f.kills = 0


## Whether the next run can start right from this end screen with the relic just won.
func _relic_again() -> bool:
	return not daily and not weekly and not dive and event != "hunt" and (state == State.DEAD or _quick_done or _rush_done)


## The relic that was just won is shown before `then` goes on. False: there is none.
func _relic_first(then: Callable, again: bool) -> bool:
	if hud.relic_won_visible():
		return true
	if _relic_due.is_empty():
		return false
	_relic_then = then
	_show_relic(again)
	return true


func _show_relic(again: bool) -> void:
	RelicFight.fetch_relics()   # (its sculpt, for the run that comes next)
	var r := _relic_due
	_relic_due = {}
	var n := Relics.won(_load_save())
	var note := ""
	if state == State.VICTORY and not again and not daily and event == "" and not _free_end and not _side_run():
		note = "It joins you on the next floor."
	elif n >= 2:
		note = "Swap relics at their stand in the tavern."
	_relic_replay = again
	hud.show_relic_won(r, n, again, note)


## After the end screen has come up (and its Feats or the drop, if they show).
func _reveal_relic_soon() -> void:
	if _relic_due.is_empty():
		return
	await get_tree().create_timer(1.4, true, false, true).timeout
	while state in [State.DEAD, State.VICTORY] and hud.covers_world():
		await get_tree().create_timer(0.3, true, false, true).timeout
	if _relic_due.is_empty() or not state in [State.DEAD, State.VICTORY] or not hud.end_visible():
		return
	_relic_then = Callable()
	_show_relic(_relic_again())


func _on_relic_chosen(go: bool) -> void:
	var then := _relic_then
	_relic_then = Callable()
	if not _relic_replay:
		if then.is_valid():
			then.call()
	elif go:
		_state_time = maxf(_state_time, 2.0)
		_on_screen_tapped()


## The relics, from their stand in the tavern.
func _open_relics() -> void:
	var cfg := _load_save()
	if Relics.has_news(cfg):
		Relics.read_all(cfg)
		write_save(cfg)
	if _tavern != null:
		_tavern.set_relic(cfg)
		hud.retag()
	Sfx.play("pickup", 0.8, 0.8)
	hud.open_relics(cfg)


func _pick_relic(id: String) -> void:
	var cfg := _load_save()
	Relics.wear(cfg, id)
	write_save(cfg)
	print("[relic] carries %s" % id)
	hud.refresh_relics(cfg)
	if _tavern != null:
		_tavern.set_relic(cfg)


## The Book of Forms, from its stand in the tavern; opening it takes the NEW PAGE! tag away.
func _open_form_book() -> void:
	var cfg := _load_save()
	if FinalForms.has_news(cfg):
		FinalForms.read_all(cfg)
		write_save(cfg)
	if _tavern != null:
		_tavern.set_book(FinalForms.found(cfg), false)
		hud.retag()
	Sfx.play("flutter", 0.9, 0.8)
	hud.open_form_book(cfg, hero.hero_id)


## The Style screen for hero `id` (from the Heroes or Mastery screen).
func _open_style(id: String) -> void:
	# (Version 185: the new looks stay NEW while the Style screen shows them, on their own
	# NEW tab and with a NEW tag on each card; they are marked seen when it closes.)
	var cfg := _load_save()
	hud.open_style(cfg, id)
	if hud._heroes_box.visible:
		hud.show_heroes(true, _hero_rows(), coins)


## A look picked on the Style screen: worn from now on, and on the hero on the title too.
func _wear_look(id: String, slot: String, key: String) -> void:
	var cfg := _load_save()
	if slot == "set":
		# WEAR THE FULL CRYPT KING SET (the Style screen, Pass owners).
		if not Store.owned(cfg):
			return
		for s: String in HeroStyle.PASS_SLOTS:
			HeroStyle.wear(cfg, id, s, HeroStyle.pass_key(s))
	else:
		if not HeroStyle.has_look(cfg, id, slot, key):
			return
		HeroStyle.wear(cfg, id, slot, key)
	write_save(cfg)
	hud.open_style(cfg, id)
	if _wear_in_run(id, ["glow", "aura"] if slot == "set" else [slot], cfg):
		hud.style_note("Your hero wears it now")
	elif state != State.TITLE:
		hud.style_note("Saved: your hero wears it from the next run")   # (a fallen hero keeps its look)
	if hud._heroes_box.visible:
		hud.show_heroes(true, _hero_rows(), coins)
	if state == State.TITLE and hero and hero.hero_id == id and _swap_hero(id, true):
		Fx.magic(hero.center(), hero.bolt_color, 24)


## Build 979 (thirty new players: "picked the new outfit and pressed done, but the victory
## screen right after still showed the old blue hood"): the hero in a run puts it on at once,
## as a look out of a boss's chest does (_chest_look). False: no run's hero to put it on.
func _wear_in_run(id: String, slots: Array, cfg: ConfigFile) -> bool:
	if not state in [State.VICTORY, State.PAUSED] or hero == null or not is_instance_valid(hero) or hero.dead or hero.hero_id != id:
		return false
	for slot: String in slots:
		hero.wear_now(HeroStyle.styled(cfg, Heroes.get_hero(id)), slot)
	Fx.magic(hero.center(), hero.bolt_color, 24)
	if state == State.VICTORY and hero.visual:
		hero.visual.emote(["Cheer"])
	hud.dress_end_hero(HeroStyle.styled(cfg, Heroes.get_hero(id)))
	print("[style] %s puts it on in the run" % id)
	return true


## WEAR IT on a found or earned look (the drop screen): worn from now on, by the hero in a run
## too, without leaving the screen.
func _wear_found(id: String, slot: String, key: String) -> void:
	if slot == "legend":
		_legend_wear(key)
		return
	if id == "":
		id = str(_load_save().get_value("heroes", "selected", "rogue"))
	var cfg := _load_save()
	if not HeroStyle.has_look(cfg, id, slot, key):
		_flush_feats(cfg)   # a Feat won this run is saved by now, but make sure
		if not HeroStyle.has_look(cfg, id, slot, key):
			return
	HeroStyle.wear(cfg, id, slot, key)
	write_save(cfg)
	print("[style] %s wears %s %s" % [id, slot, key])
	if state == State.TITLE and hero and hero.hero_id == id:
		_swap_hero(id, true)
	else:
		_wear_in_run(id, [slot], cfg)


## Build 981 (thirty new players on 978: "nine taps and a minute" from the floor 2 boss to the
## next fight, a full screen for every Feat and one for the relic): everything the run won, for
## the cards on its end screen, the best first. `cards` are the screen's own news.
func _run_prizes(cards: Array, drop: Dictionary, mastery: Dictionary) -> Array:
	var cfg := _load_save()
	var id := hero.hero_id if hero else str(cfg.get_value("heroes", "selected", "rogue"))
	_prize_was = {}
	var out := []
	if not _relic_due.is_empty():
		var r := _relic_due
		_relic_due = {}
		RelicFight.fetch_relics()   # (its sculpt, for the run that comes next)
		out.append({"kind": "relic", "name": str(r.title), "words": Relics.words(r) + "!", "relic": r, "n": Relics.won(cfg)})
	out.append_array(cards.filter(func(c): return c.kind == "news"))
	if str(drop.get("kind", "")) == "look" and (drop.get("look", []) as Array).size() >= 2:
		var l: Array = drop.look
		var who := str(drop.get("hero", id))
		out.append({"kind": "look", "name": HeroStyle.item_label(who, str(l[0]), str(l[1])), "look": l, "hero": who, "text": "Out of the boss's chest",
			"feat": "Bone Drop", "worn": who == id and HeroStyle.worn(cfg, id, str(l[0])) == str(l[1])})
	elif not str(drop.get("kind", "coins")) in ["coins", "look"]:
		# (its own first line, "LUCKY START" or "FREE ARMORY UPGRADE"; its rarity says nothing)
		var got := str(drop.text).split("\n")
		out.append({"kind": "coins", "name": "Lucky Start" if got[0].begins_with("LUCKY") else "Free upgrade", "words": ("%s: %s" % [got[0].capitalize(), " ".join(got.slice(1))]).strip_edges(), "prize": "drop"})
	for s: Dictionary in _road_won:
		if s.kind != "drop":   # (those are on the Bone Drops' card)
			out.append({"kind": "road", "name": "Bone Road: " + (BoneRoad.reward_text(s) if s.kind != "coins" else "+%s" % BoneRoad.reward_text(s)), "prize": "coins" if s.kind == "coins" else "lucky",
				"words": "Your bones won this on the Bone Road!" if s.kind == "coins" else "Your bones won this: your next new run starts with a free blessing!"})
	_road_won = []
	var looks := []
	if not first_run:
		for fid: String in _feats_run:
			var f := Feats.get_feat(fid)
			if not f.is_empty():
				looks.append({"kind": "look", "name": Feats.reward_label(f), "look": f.look, "hero": id, "text": f.text, "feat": f.name,
					"worn": HeroStyle.worn(cfg, id, str(f.look[0])) == str(f.look[1])})
		_feats_run.clear()
	# (whole outfits and heads before the rings and glows at the feet)
	var order := ["outfit", "head", "hold", "aura", "glow"]
	looks.sort_custom(func(a, b): return order.find(str(a.look[0])) < order.find(str(b.look[0])))
	var n := Drops.waiting(cfg)
	if n > 0:
		out.append({"kind": "drops", "name": EndPrizes.drops_name(n), "n": n, "prize": "drop"})
	for l: Dictionary in looks:   # (never the same look twice: a Feat's can come out of the chest too)
		if not out.any(func(o): return o.kind == "look" and str(o.look) == str(l.look)):
			out.append(l)
	for lv: Dictionary in mastery.get("levels", []):
		var won := HeroStyle.level_items(str(mastery.id), int(lv.level))
		if not won.is_empty():
			out.append({"kind": "mastery", "name": "%d look%s from Mastery %d" % [won.size(), "" if won.size() == 1 else "s", int(lv.level)],
				"look": [str(won[0].slot), str(won[0].key)], "hero": str(mastery.id), "level": int(lv.level)})
	out.append_array(cards.filter(func(c): return c.kind != "news"))
	print("[prizes] ", out.map(func(it): return str(it.kind) + ":" + str(it.name)))
	return out


var _prize_was := {}   # what the hero wore before a card of the shelf was tapped, for taking it off again


## A look on the shelf, tapped: the hero on the same screen puts it on, or takes it off again.
func _on_prize_worn(it: Dictionary, on: bool) -> void:
	var id := str(it.hero)
	var slot := str(it.look[0])
	var key := str(it.look[1])
	if not hud.end_hero_shown() or hero == null or id != hero.hero_id:
		_show_prize(it)   # (nobody on this screen to dress: its own picture, with WEAR IT)
		return
	var cfg := _load_save()
	if not HeroStyle.has_look(cfg, id, slot, key):
		_flush_feats(cfg)
	if _prize_was.is_empty():
		for s in ["outfit", "head", "hold", "aura", "glow"]:
			_prize_was[s] = HeroStyle.worn(cfg, id, s)
	if on:
		_wear_found(id, slot, key)
	else:
		cfg = _load_save()
		var back := str(_prize_was.get(slot, ""))
		HeroStyle.wear(cfg, id, slot, "" if back == key else back)
		if slot == "outfit" and HeroStyle.worn(cfg, id, "head") == "":
			cfg.set_value(HeroStyle.SECTION, "%s_head" % id, str(_prize_was.get("head", "")))
		write_save(cfg)
		_wear_in_run(id, [slot, "head"] if slot == "outfit" else [slot], cfg)
	Sfx.play("upgrade" if on else "click", 0.8)
	_prizes_worn("%s: on! Tap it again to take it off." % str(it.name) if on else "")


func _prizes_worn(said := "") -> void:
	var cfg := _load_save()
	hud.refresh_prizes(func(it: Dictionary) -> bool:
		return HeroStyle.worn(cfg, str(it.hero), str(it.look[0])) == str(it.look[1]), said)


## A look's own big picture, with WEAR IT: for a card with no hero beside it to dress.
func _show_prize(it: Dictionary) -> void:
	hud.reveal_feats([_reveal_of(it)])


func _reveal_of(it: Dictionary) -> Dictionary:
	var cfg := _load_save()
	var id := str(it.hero)
	var picks := HeroStyle.picks(cfg, id)
	for slot: String in HeroStyle.PASS_SLOTS:
		if picks.get(slot, "") == HeroStyle.pass_key(slot):
			picks[slot] = ""
	picks[str(it.look[0])] = str(it.look[1])
	return {"name": it.feat, "text": it.text, "look": it.look, "hero": id, "label": it.name,
		"preview": HeroStyle.dressed(Heroes.get_hero(id), picks)}


func _on_prize_opened(it: Dictionary) -> void:
	match str(it.kind):
		"relic":
			_relic_then = Callable()
			_relic_replay = false
			var note := "It is with you from the next floor on." if state == State.VICTORY and not _relic_again() else "It is with you in the next run."
			hud.show_relic_won(it.relic, int(it.n), false, note if int(it.n) < 2 else note + "\nSwap relics at their stand in the tavern.", "DONE")
		"more":
			var looks: Array = (it.rest as Array).filter(func(x): return x.kind == "look")
			if not looks.is_empty():
				hud.reveal_feats(looks.map(_reveal_of))
			hud.refresh_prizes(func(x: Dictionary) -> bool: return bool(x.get("worn", false)),
				"Also yours: " + ", ".join((it.rest as Array).map(func(x): return str(x.name))))


## After a run's end screen: each Feat won in it gets the big reveal, with WEAR IT.
## (Build 981: only where there is no shelf of prizes: the race, and the end of the free floors.)
func _reveal_feats_soon() -> void:
	if _feats_run.is_empty() or first_run:
		return
	var ids := _feats_run.duplicate()
	_feats_run.clear()
	# Version 218 (review 4): at the end of the free game the Feat screen never covers the
	# Crypt Pass offer (v216 waited 4.5 s, then covered it). It waits until the offer is
	# gone: shown on the title, or over the loop choice once the Pass is bought.
	var from_offer := _free_end
	if from_offer:
		while (_free_end and state == State.VICTORY) or state == State.TRANSITION:
			await get_tree().create_timer(0.3, true, false, true).timeout
	await get_tree().create_timer(1.1, true, false, true).timeout
	while hud.drops_visible() and state in [State.DEAD, State.VICTORY, State.TITLE]:
		await get_tree().create_timer(0.3, true, false, true).timeout   # a drop opening now: after it
	if state not in [State.DEAD, State.VICTORY] and not (from_offer and state == State.TITLE):
		return
	var cfg := _load_save()
	var id := hero.hero_id if hero else str(cfg.get_value("heroes", "selected", "rogue"))
	var list := []
	for fid: String in ids:
		var f := Feats.get_feat(fid)
		if f.is_empty():
			continue
		var picks := HeroStyle.picks(cfg, id)
		for slot: String in HeroStyle.PASS_SLOTS:
			if picks.get(slot, "") == HeroStyle.pass_key(slot):
				picks[slot] = ""
		picks[str(f.look[0])] = str(f.look[1])
		list.append({"name": f.name, "text": f.text, "look": f.look, "hero": id, "label": Feats.reward_label(f),
			"preview": HeroStyle.dressed(Heroes.get_hero(id), picks)})
	hud.reveal_feats(list)


## Bought the Crypt Pass on the Style screen: that hero puts on the whole Crypt King set
## (once; after that the screen just shows the set as theirs).
func _dress_crypt_king(id: String) -> void:
	var cfg := _load_save()
	if Store.owned(cfg) and not bool(cfg.get_value(HeroStyle.SECTION, "crypt_dressed", false)):
		cfg.set_value(HeroStyle.SECTION, "crypt_dressed", true)
		for slot: String in HeroStyle.PASS_SLOTS:
			HeroStyle.wear(cfg, id, slot, HeroStyle.pass_key(slot))
		write_save(cfg)
		if state == State.TITLE and hero and hero.hero_id == id:
			_swap_hero(id, true)
	hud.open_style(cfg, id)


## TRY FREE on a locked hero: the next run is played as them, once.
func _try_hero(id: String) -> void:
	var cfg := _load_save()
	if state != State.TITLE or Heroes.unlocked(cfg, id) or bool(cfg.get_value(TRIAL_SECTION, id, false)):
		return
	Sfx.play("upgrade")
	_trial_hero = id
	var def := Heroes.get_hero(id)
	_title_hero_line(id, true)
	hud.show_heroes(false)
	if _swap_hero(id):
		Fx.magic(hero.center(), def.bolt_color, 30)


## Tap a hero: unlock it if you can afford it, then make it your hero.
func _pick_hero(id: String) -> void:
	var cfg := _load_save()
	var def := Heroes.get_hero(id)
	if not Heroes.unlocked(cfg, id) and Heroes.pass_only(id):
		_open_pass()   # (v729: the Warden comes only with the Crypt Pass)
		return
	if not Heroes.unlocked(cfg, id):
		if def.cost > coins:
			Sfx.play("hurt")
			return
		coins -= def.cost
		cfg.set_value("stats", "coins", coins)
		cfg.set_value(Heroes.SAVE_SECTION, id, true)
		Sfx.play("victory", 0.7)
		hud.set_coins(coins)
	else:
		Sfx.play("upgrade")
	cfg.set_value(Heroes.SAVE_SECTION, "selected", id)
	write_save(cfg)
	_trial_hero = ""
	_title_hero_line(id)
	hud.show_heroes(true, _hero_rows(), coins)
	# On the title screen, swap the hero standing in the room straight away.
	if state == State.TITLE and _swap_hero(id):
		Fx.magic(hero.center(), hero.bolt_color, 30)   # (in the mastery color if worn)


## The chosen hero dressed in the whole Crypt King set, for the Pass card.
func pass_hero_def() -> Dictionary:
	var cfg := _load_save()
	var id := hero.hero_id if hero else Heroes.selected(cfg)
	var p := HeroStyle.picks(cfg, id)
	for slot: String in HeroStyle.PASS_SLOTS:
		p[slot] = HeroStyle.pass_key(slot)
	return HeroStyle.dressed(Heroes.get_hero(id), p)


## Version 279: the Early Access Deal opens the Pass screen by itself once when it starts and
## once more on its last day: only over the bare title, and only for a player who has
## already been shown the Pass button (never in the first runs).
func _deal_pop() -> void:
	var key := _deal_key()
	if key == "" or key == _deal_checked or state != State.TITLE or not hud.title_visible() or hud.title_covered():
		return
	_deal_checked = key   # (the save is read once per key and launch, not every second)
	var cfg := _load_save()
	if unlock_stage(cfg) < HomeSteps.PASS:
		return
	if bool(cfg.get_value("shown", key, false)):
		return
	cfg.set_value("shown", key, true)
	write_save(cfg)
	_open_pass()


## The save key of the deal's next pop-up ("" without a deal): one for its start, one for its
## last day.
func _deal_key() -> String:
	var d := Store.deal_now()
	if d.is_empty():
		return ""
	var end := int(d.get("end_ms", 0))
	var last := end > 0 and float(end) - Time.get_unix_time_from_system() * 1000.0 < 86400000.0
	return "deal_%d%s" % [end, "_last" if last else ""]


func _open_pass() -> void:
	if state != State.TITLE and state != State.DEAD and state != State.VICTORY:
		return
	Sfx.play("click")
	Store.instance.refresh()
	home_seen(HomeSteps.PASS)
	if not Store.owned():
		Telemetry.step("pass_open")   # v219 (review 4 fix 22): opened the Crypt Pass card
	hud.show_pass(true, Store.owned(), Store.instance.price, Store.instance.status)


func _open_curses() -> void:
	if state != State.TITLE:
		return
	Sfx.play("click")
	_show_curses()


## The Curses screen: each curse with its level, the Curse Level they add up to, and the
## next reward the chosen hero can earn with them.
func _show_curses() -> void:
	var cfg := _load_save()
	if Curses.unlocked("heroic", cfg) and not bool(cfg.get_value(Curses.SAVE_SECTION, "heroic_seen", false)):
		cfg.set_value(Curses.SAVE_SECTION, "heroic_seen", true)
		write_save(cfg)
	var owned := Store.owned()
	var on := Curses.chosen(cfg, owned)
	var rows := []
	for c: Dictionary in Curses.LIST:
		var shut := not Curses.unlocked(c.id, cfg)
		rows.append({"id": c.id, "title": c.title, "text": "Beat the floor %d boss to open it" % Curses.unlock_boss(c.id) if shut else Curses.words(c),
			"short": "Beat the floor %d boss" % Curses.unlock_boss(c.id) if shut else Curses.short_words(c),
			"level": c.level, "on": on.has(c.id), "locked": shut or not Curses.available(c.id, owned),
			"lock": "LOCKED" if shut else "PASS", "gold": c.id == "heroic"})
	var hero_id := _trial_hero if _trial_hero != "" else Heroes.selected(cfg)
	var m := Curses.mastery(cfg, hero_id)
	var next := Curses.next_reward(m, hero_id)
	# Version 509 (review of 499, fix 10): one sentence, no "beaten 0" line.
	# (v608, review of 598 fix 10: "Beat the floor 5 boss at Curse Level 1 to earn Cursed."
	# read like a rule book: the step, then the prize, in plain words)
	var goal := "Every Curse reward earned!"
	if not next.is_empty():
		# (hard-pass fix 7a: "earn the title Crimson Lantern" for a light; a title says title)
		var prize := ("the title " if str(next.text).begins_with("Title") else "") + str(next.title)
		# (fix 3, Dec 19: only a run from floor 1 counts, and the line says so)
		goal = ("Turn on a Curse, start at floor 1, beat floor %d: earn %s." % [Store.FREE_FLOORS, prize]) if int(next.level) <= 1 \
				else ("From floor 1, beat floor %d at Curse Level %d: earn %s." % [Store.FREE_FLOORS, next.level, prize])
	if m > 0:
		goal = "%s's best: Curse Level %d.  " % [Heroes.get_hero(hero_id).title, m] + goal
	# version 227: with none on, the head says how to turn one on (the rows only said OFF)
	var head := "CURSE LEVEL %d  ·  Score x%s" % [Curses.level_of(on), _mult_text(Curses.score_mult(on))]
	if on.is_empty():
		head = "CURSE LEVEL 0  ·  Tap a Curse to turn it on."   # (v562, review of 552 fix 8: one level system, the same words as the rows)
	hud.show_curses(true, rows, head, goal, {"hero": Heroes.get_hero(hero_id).title, "level": m,
		"max": Curses.max_level(), "ladder": Curses.ladder(hero_id)})


func _toggle_curse(id: String) -> void:
	if not Curses.unlocked(id, _load_save()):
		Sfx.play("click")   # its row already says how to open it
		return
	if not Curses.available(id, Store.owned()):
		_open_pass()
		return
	var cfg := _load_save()
	var on := not bool(cfg.get_value(Curses.SAVE_SECTION, id, false))
	cfg.set_value(Curses.SAVE_SECTION, id, on)
	write_save(cfg)
	Sfx.play("hurt" if on else "click", 0.6)
	_show_curses()


## The switch on the title's PLAY: the hard mode on or off, and what that means.
func _switch_heroic() -> void:
	if state != State.TITLE:
		return
	var cfg := _load_save()
	if not Curses.unlocked("heroic", cfg):
		return
	var on := not bool(cfg.get_value(Curses.SAVE_SECTION, "heroic", false))
	cfg.set_value(Curses.SAVE_SECTION, "heroic", on)
	cfg.set_value(Curses.SAVE_SECTION, "heroic_seen", true)
	write_save(cfg)
	Sfx.play("roar" if on else "click", 0.5)
	hud.show_title(true, _best_text(), coins)
	var saved := continue_text() != ""   # (a saved run stays as it was begun)
	hud.title_note(("%s\n+%d%% coins and more points!" % ["HARD MODE for your next new run:" if saved else "HARD MODE ON: the crypt rages from room 1.",
			roundi(Curses.num("heroic", 1))]) if on else "Hard mode off: a normal run.", 4.0)


## The Daily Crypt screen: today's theme, hero and rules, and START (or how to get it).
# ---------------------------------------------------------------- the Crypt Race (race.gd)

## CRYPT RACE on the MODES screen: the race lobby, once floor 1 is won twice.
func _open_race() -> void:
	if state != State.TITLE:
		return
	var cfg := _load_save()
	Sfx.play("click")
	if not Race.unlocked(cfg):
		hud.menu_note("The Crypt Race opens after %d floor 1 wins. You have %d." % [Race.UNLOCK_CLEARS, mini(f1_clears(cfg), Race.UNLOCK_CLEARS)], 3.5)
		return
	hud.race_screen.open_lobby(cfg, _race_note)
	_race_note = ""


## RACE!: a rival is found (a bot, in part A) and the VS card shows.
func _race_find() -> void:
	if state != State.TITLE:
		return
	var cfg := _load_save()
	_race = Race.new_match(cfg)
	_race.found_ms = Time.get_ticks_msec()
	write_save(cfg)   # (the rival's name, so the next one is someone else)
	print("[race] vs %s (%s, %s) kit %s, rival legs %s, falls at %s" % [_race.rival.name, _race.rival.skill, _race.rival.hero_id,
		Race.kit_text(_race.kit), _race.rival.ends.map(func(x: float) -> String: return "%.1f" % x), _race.rival.downs])
	hud.race_screen.start_search(_race)


## The VS card is done: into the race crypt, a 3-2-1 countdown, and GO.
func _race_go() -> void:
	if state != State.TITLE or _race == null:
		return
	hud.race_screen.close()
	hud.show_modes(false)
	_race.wait = (Time.get_ticks_msec() - _race.found_ms) / 1000.0
	var cfg := _load_save()
	Race.mark_running(cfg, true)   # closing the game from here on counts as a loss
	write_save(cfg)
	hud.set_fade(1.0)
	_race_requested = true
	_race_live = false
	var m := _race
	_start_run()
	if not race:
		return
	_set_state(State.TRANSITION)   # nobody moves until GO
	hud.race_bar.setup(hero.hero_id, _race.rival.hero_id, _race.rival.name)
	hud.race_bar.visible = true
	_race_tick(0.0)
	# (Dec 19 2026, bug 2: the first room is built under the loading screen, a few frames to a
	# few seconds from here. The count starts once it is on screen.)
	await room_shown
	if _race != m or state != State.TRANSITION:
		return
	_race_lead = 0
	_race_lead_t = 0.0
	Sfx.play("vo_prepare", 0.8)
	for n: String in ["3", "2", "1"]:
		if _race != m:
			return
		hud.callout(n, Color.WHITE)
		Sfx.play("race_count")
		if vibration:
			Input.vibrate_handheld(30)
		await get_tree().create_timer(0.7).timeout
	if _race != m or state != State.TRANSITION:
		return
	hud.callout("GO!", RaceScreen.TEAL.lightened(0.3))
	Sfx.play("race_go")
	Sfx.play("door", 0.7)
	Sfx.play("vo_combo", 0.6)
	_race_live = true
	_set_state(State.PLAYING)


## Every frame of a race, on real time (Race.Clock): the rival's run, surges, the track.
func _race_tick(dt: float) -> void:
	if not race or _race == null or _race.over:
		return
	var r := _race.rival
	if _race_live:
		_race.t += dt
		_race_room_t += dt
		match r.tick(dt * _race.pull()):   # v218: kept close until the boss
			"down":
				if state == State.PLAYING:
					hud.banner("%s FELL!" % r.name.to_upper(), RaceScreen.TEAL)
				_race_quip(["Ouch!", "Oof!", "My bones!"], true)
			"surge":
				_race_incoming()
			"boss":
				if state == State.PLAYING and _race.legs < Race.LEGS - 1:
					hud.banner("%s REACHED THE BOSS!" % r.name.to_upper(), RaceScreen.RIVAL)
					Sfx.play("race_final", 0.9)
					_race_quip(["Boss time!", "Nearly there!"], true)
			"finish":
				_race_end(false)
				return
		if _race.queued > 0 and _race_room_t > 2.0 and _race_can_spawn():
			_race.queued -= 1
			_race_spawn()
		_race_ghost_check()
	# Where the player is on the track: rooms cleared, and how far through this one.
	if _race.legs <= _room_index:
		if _in_boss_room():
			_race.leg_frac = 1.0 - boss_bar() if not _bosses.is_empty() else 0.0
		else:
			_race.leg_frac = float(_race_kills_room) / float(_race_goal)
	else:
		_race.leg_frac = 0.0
	var b := hud.race_bar
	b.me = _race.me()
	b.them = r.progress()
	b.t = _race.t
	b.surge = _race.surge / Race.SURGE_POINTS
	var sb := hud.race_surge
	sb.visible = _race_live and state in [State.PLAYING, State.UPGRADE, State.PAUSED]
	sb.fill = b.surge
	sb.big = r.room() >= Race.LEGS - 1 and not r.done()
	b.gap = _race.gap()
	b.stunned = r.stun > 0.0
	b.down = r.down > 0.0
	b.me_down = hero != null and hero.down_left > 0.0
	# Version 156 (deeper review fix 3): the cards say the clock is running.
	if _race_live and state == State.UPGRADE:
		var g := _race.gap()
		var who := "" if absf(g) < 1.0 else ("  ·  %s %ds" % ["AHEAD" if g > 0.0 else "BEHIND", roundi(absf(g))])
		hud.set_cards_clock("RACE CLOCK RUNNING  %s%s" % [RaceScreen._clock(_race.t), who])
	else:
		hud.set_cards_clock("")
	_race_lead_check()


## The rival's ghost: shown while the rival is in the room you're in, gone out of the far
## door when it moves on. It comes in at the entrance when it has only just reached the room.
func _race_ghost_check() -> void:
	var r := _race.rival
	var here := not r.done() and r.room() == _room_index and Room.current != null
	if is_instance_valid(_race_ghost):
		if _race_ghost.get_parent() != Room.current:
			_race_ghost = null   # (an old room's, freed with it)
		elif not here:
			_race_ghost.leave()
			_race_ghost = null
		return
	if here and state == State.PLAYING:
		_race_ghost = RivalGhost.make(r, _room_index, r.progress() - _room_index < 0.12)
		print("[race] ghost of %s in room %d at %.2f" % [r.name, _room_index, r.progress()])


## A lead change on the track gets called out: "YOU TOOK THE LEAD!" / "RORY TOOK THE LEAD!".
## Two seconds either way before it counts, and at most one call every eight seconds.
func _race_lead_check() -> void:
	if not _race_live or state != State.PLAYING or _race.t < 6.0 or _race.t - _race_lead_t < 8.0:
		return
	var g := _race.gap()
	var now := 1 if g > 2.0 else (-1 if g < -2.0 else 0)
	if now == 0 or now == _race_lead or hud._banner_time > 0.4:
		return
	var first := _race_lead == 0
	_race_lead = now
	_race_lead_t = _race.t
	if first and now == 1:
		return   # ahead from the start: nothing has changed yet
	if now == 1:
		hud.banner("YOU TOOK THE LEAD!", RaceScreen.TEAL.lightened(0.3))
		Sfx.play("race_lead")
		_race_quip(["Hey!", "Not for long!", "Lucky..."], true)
	else:
		hud.banner("%s TOOK THE LEAD!" % _race.rival.name.to_upper(), RaceScreen.RIVAL)
		Sfx.play("race_lost")
		_race_quip(["Catch me!", "See ya!", "Too slow!"], true)


## The rival's chatter by its marker on the track (a bot, so a few short canned lines).
func _race_quip(lines: Array, force := false) -> void:
	if race and _race and not _race.over:
		hud.race_bar.quip(str(lines.pick_random()), force)


## A skeleton killed in a race fills the SURGE meter (an elite 3, double at Chain x2 or more);
## a full meter stuns the rival.
func _race_kill(e: Enemy) -> void:
	_race_kills_room += 1
	if _race.over:
		return
	var pts := 3.0 if e.elite else 1.0
	if chain >= 2.0:
		pts *= 2.0
	# Version 155 (Supercell review fix 3): a full meter waits for you to press SURGE, and
	# while it waits, kills fill nothing.
	var was := _race.surge
	_race.surge = minf(Race.SURGE_POINTS, _race.surge + pts)
	if was < Race.SURGE_POINTS and _race.surge >= Race.SURGE_POINTS:
		hud.callout_at_hero("SURGE READY!", RaceScreen.TEAL.lightened(0.3))
		Sfx.play("upgrade", 0.45, 1.6)
		if vibration:
			Input.vibrate_handheld(25)


## SURGE pressed: the rival is stunned (half as long again while it fights its boss).
func race_fire_surge() -> void:
	if not race or _race == null or _race.over or not _race_live or state != State.PLAYING or _race.surge < Race.SURGE_POINTS:
		return
	_race.surge = 0.0
	_race.sent += 1
	var big := _race.rival.room() >= Race.LEGS - 1
	_race.rival.stun += Race.SURGE_STUN * (Race.BIG_SURGE if big else 1.0)
	hud.race_bar.sent()
	_race_quip(["Argh!", "Zapped!", "No fair!"] if not big else ["NOT NOW!", "My boss!", "Argh!"], true)
	hud.callout_at_hero("BIG SURGE!" if big else "SURGE!", Color(1.0, 0.85, 0.4) if big else RaceScreen.TEAL.lightened(0.3))
	Sfx.play("race_surge", 1.0, 0.9 if big else 1.0)
	if vibration:
		Input.vibrate_handheld(60)
	if hero:
		Fx.magic(hero.center(), RaceScreen.TEAL, 24)
		Fx.shockwave(hero.global_position, RaceScreen.TEAL, 3.0)


## The rival's surge: skeletons thrown into this room now, or at the next fight.
func _race_incoming() -> void:
	_race.got += 1
	hud.race_bar.got()
	_race_quip(["Incoming!", "Surprise!", "Have some!"])
	if _race_can_spawn():
		_race_spawn()
	else:
		_race.queued = mini(_race.queued + 1, 2)


func _race_can_spawn() -> bool:
	return state == State.PLAYING and alive_enemies > 0 and _cleared_serial != _room_serial and Room.current != null \
		and hero != null and hero.down_left <= 0.0


func _race_spawn() -> void:
	var n := 1 if _in_boss_room() else Race.SURGE_FOES
	var spots := _wave_spots(n)
	hud.banner("%s SENT A SURGE!" % _race.rival.name.to_upper(), RaceScreen.RIVAL)
	Sfx.play("race_hit")
	if vibration:
		Input.vibrate_handheld(50)
	for p: Vector3 in spots:
		Fx.dust(p, 14)
		Fx.magic(p + Vector3.UP * 0.5, RaceScreen.RIVAL, 16)
	var serial := _room_serial
	await get_tree().create_timer(0.6, false).timeout
	if not race or _race == null or _race.over or state != State.PLAYING or serial != _room_serial or _cleared_serial == _room_serial:
		return
	var kinds := ["m", "a"]
	for i in spots.size():
		spawn_enemy(kinds[i % kinds.size()], spots[i])
		_race_goal += 1


## Knocked down (hero.gd _knock_down): the rival keeps going.
func race_knocked_down() -> void:
	if _race == null:
		return
	_race.falls += 1
	report_event("knocked_down")
	hud.callout("KNOCKED DOWN!", RaceScreen.RIVAL)
	hud.banner("Up in %d..." % int(Race.DOWN_TIME), Color(1, 0.8, 0.75))
	if vibration:
		Input.vibrate_handheld(80)


func race_down_tick(left: int) -> void:
	if race and _race and not _race.over:
		hud.banner("Up in %d..." % left, Color(1, 0.8, 0.75))


func race_got_up() -> void:
	if race and _race and not _race.over:
		hud.banner("BACK UP! GO!", RaceScreen.TEAL.lightened(0.3))


## The boss fell in a race: across the line first.
func _race_finish_line() -> void:
	var where := boss.global_position if is_instance_valid(boss) else hero.global_position
	_race.legs = Race.LEGS
	_race.leg_frac = 0.0
	_boss_feats()
	_report_room_done("Race boss")
	_set_state(State.VICTORY)
	finisher(where, 0.2, 1.0, RaceScreen.TEAL)
	_clear_enemy_attacks()
	Pickup.collect_all()
	hud.hide_boss()
	_race_end(true)
	Sfx.play("race_win")
	Sfx.play("vo_win", 0.8)
	await get_tree().create_timer(1.0, true, false, true).timeout
	_celebrate()
	await get_tree().create_timer(0.2, true, false, true).timeout
	Pickup.grant_all()
	_save_coins()


## The race is over: the result is saved, the fight stops, and the result screen follows.
## `left`: the player left from the pause menu (no result screen; the title follows).
func _race_end(won: bool, left := false) -> void:
	if _race == null or _race.over:
		return
	var m := _race
	m.over = true
	m.won = won
	_race_live = false
	hud.race_surge.visible = false
	hud.set_cards_clock("")
	if is_instance_valid(_race_ghost):
		_race_ghost.leave()
	_race_ghost = null
	# Version 156: a race win pays the Bone Road like a boss win (rooms already pay theirs).
	if won:
		_add_bones(BoneRoad.BOSS_BONES)
	if not left and not bench:
		Today.add("race")   # round-6 fix 6: a race run to the end, won or lost (banked just below)
	var bones := _road_shown
	_road_shown = 0
	_save_coins()
	var cfg := _load_save()
	# This race's pace (projected to the line when the rival got there first) sets how quick
	# the next rivals are. A race left from the pause menu says nothing about it.
	var pace := 0.0 if left else (m.t if won else Race.pace_of(m.t, m.me()))
	var res := Race.record(cfg, won, pace, left)
	res.bones = bones
	coins += int(res.coins)
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	record_add("coins", int(res.coins))
	hud.set_coins(coins)
	var r := m.rival
	var ahead := maxf(0.0, r.ends[Race.LEGS - 1] - r.clock) + r.stun + maxf(0.0, r.down)
	if won:
		res.line = "You crossed the line %s ahead of %s!" % ["%.1f s" % ahead if ahead < 10.0 else "%d s" % roundi(ahead), r.name] if ahead >= 0.5 \
			else "A photo finish! You beat %s by a hair." % r.name
	else:
		var close := m.me() >= Race.LEGS - 0.15
		var where := "fighting the boss" if m.legs >= Race.LEGS - 1 else "in room %d of %d" % [m.legs + 1, Race.LEGS - 1]
		res.line = ("So close! %s crossed the line first." % r.name) if close else ("%s crossed the line first.\nYou were %s." % [r.name, where])
		if left:
			res.line = "You left the race."
	_last_report = run_report("Crypt Race %s vs %s (%s): %s, trophies %d -> %d" % ["WON" if won else ("LEFT" if left else "LOST"), r.name, r.skill,
		res.line.replace("\n", " "), int(res.before), int(res.after)])
	print("[report]\n" + _last_report)
	Telemetry.instance.send("run", _last_report)
	var mr := match_report(m, "win" if won else "loss", "I quit" if left else "normal")
	print("[match]\n" + mr)
	Telemetry.instance.send("match", mr)
	cfg = _load_save()
	cfg.set_value(Race.SECTION, "pending_match", "")   # (it finished: nothing left to send next launch)
	write_save(cfg)
	print("[race] %s in %.1f s (sent %d, got %d, falls %d; rival falls %d, at %.2f), trophies %d -> %d" % ["won" if won else "lost",
		m.t, m.sent, m.got, m.falls, r.falls, r.progress(), int(res.before), int(res.after)])
	if left:
		return
	if state == State.UPGRADE:
		hud.hide_choices()
	if state == State.PAUSED:
		hud.show_pause(false)
	get_tree().paused = false
	if not won:
		_set_state(State.DEAD)
		for a: Actor in Actor.all.duplicate():
			if a is Enemy and not a.dead:
				(a as Enemy).crumble()
		_clear_enemy_attacks()
		hud.hide_boss()
		hud.callout("%s WINS" % r.name.to_upper(), RaceScreen.RIVAL)
		if not left:
			Sfx.play("race_lose")
		Sfx.play("vo_lose", 0.8)
	_reveal_feats_soon()
	await get_tree().create_timer(2.6 if won else 2.0).timeout
	if _race != m:
		return
	hud.race_bar.visible = false
	hud.race_surge.visible = false
	hud.race_screen.show_result(res, m)


## Version 520: the "match" report, sent at the end of every Crypt Race (and ready for online
## PvP). Today the rival is a bot raced offline, so the rival's fight numbers, ping and
## matchmaking say "n/a"; the lines keep the same shape when a real player is on the other end.
## `result`: win / loss / draw. `ended`: normal, I quit, opponent quit, I disconnected,
## opponent disconnected.
func match_report(m: Race.Match, result: String, ended: String) -> String:
	var cfg := _load_save()
	var r := m.rival
	var na := "n/a"
	var lines := []
	lines.append("Mode: Crypt Race (offline, bot rival) | Match %s | Matchmaking wait %.1f s (bot found, no online queue yet)" % [m.id(), m.wait])
	var bl := []
	for id in _taken:
		var u := Upgrades.get_def(id)
		if not u.is_empty():
			bl.append(u.title + ("" if _taken[id] == 1 else " x%d" % _taken[id]))
	var arm := []
	for u in Armory.LIST:
		var lv := Armory.level(cfg, u.id)
		if lv > 0:
			arm.append("%s %d" % [u.title, lv])
	lines.append("Me: %s | trophies %d | blessings: %s | armory: off in races (owned: %s)" % [Heroes.get_hero(m.hero_id).title,
		m.trophies, ", ".join(bl) if bl else "none", ", ".join(arm) if arm else "none"])
	lines.append("Opponent: %s (bot, %s) | %s | trophies %d | blessings: %s (Race Kit) | armory: %s" % [r.name, r.skill,
		Heroes.get_hero(r.hero_id).title, r.trophies, Race.kit_text(m.kit), na])
	lines.append("Result: %s | length %.1f s from GO (fighting time %.1f s) | health me %d/%d, opponent %s" % [result, m.t, _run_time,
		ceili(hero.health) if hero else 0, roundi(hero.max_health) if hero else 0, na])
	var took := 0.0
	for k in _rep.get("damage", {}):
		took += float(_rep.damage[k])
	lines.append("Damage: me dealt %d, took %d | opponent dealt %s, took %s" % [roundi(float(_rep.get("dealt", 0.0))), roundi(took), na, na])
	lines.append("Kills: me %d, opponent %s | Specials: me %d, opponent %s | Perfect dodges: me %d, opponent %s" % [_kills, na,
		int(_rep.get("special", 0)), na, int(_rep.get("perfect", 0)), na])
	lines.append("Race: me at %.2f of %d legs, opponent at %.2f | surges sent %d, got %d | falls me %d, opponent %d" % [m.me(),
		Race.LEGS, m.them(), m.sent, m.got, m.falls, r.falls])
	lines.append("Ended by: %s at %.1f s" % [ended, m.t])
	lines.append("Ping: avg %s, worst %s (offline)" % [na, na])
	return "\n".join(lines)


## RACE AGAIN: back to the title, and straight on to the next rival.
func _race_again() -> void:
	if not race:
		return
	hud.race_screen.close()
	await _back_to_title(true)
	if state == State.TITLE:
		_race_find()


func _race_to_title() -> void:
	if not race:
		return
	hud.race_screen.close()
	_back_to_title(true)


func _claim_race_road(i: int) -> void:
	var cfg := _load_save()
	var s := Race.claim(cfg, i)
	if s.is_empty():
		return
	if s.kind == "coins":
		coins += int(s.n)
		cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	if s.kind == "coins":
		record_add("coins", s.n)
	hud.set_coins(coins)
	Sfx.play("upgrade")
	Sfx.play("coin", 0.6, 1.2)
	if s.kind == "look":
		hud.callout("NEW %s!" % str(HeroStyle.extra(s.slot, s.key).name).to_upper(), RaceScreen.TEAL.lightened(0.3))
	print("[race] claimed road %d: %s" % [i, Race.road_text(s)])
	hud.race_screen.open_road(_load_save())
	hud.set_drops(Drops.waiting(_load_save()))


func _open_daily() -> void:
	if state != State.TITLE:
		return
	Sfx.play("click")
	_show_daily()


func _show_daily() -> void:
	var cfg := _load_save()
	_closed_note = ""   # (seen: the Daily screen says it now)
	var owned := Store.owned()
	var rules := []
	for id in Curses.daily_rules():
		var r := Curses.get_curse(id)
		rules.append({"id": id, "title": r.title, "text": Curses.words(r), "kind": r.get("kind", "harm")})
	var used := not Curses.official_open(cfg)
	var best := Curses.daily_best(cfg)
	# (hard-pass fix 3a) it says so: closing the game ends the Official run, its score kept
	# (Round-6 next fix 2c: "Closing ends it" read as a threat to new players; it says what
	# happens and that the score stays.)
	var status := "Your Official run: one try today.\nLeaving ends it, score kept."
	var gift := Curses.streak_reward(Curses.streak(cfg) + 1)
	# (v657, review of 633 fix 5: the streak gift stands on a plinth beside these words now)
	var shown_gift := gift if Curses.official_open(cfg) and not Curses.official_used(cfg) and gift > 0 else 0
	var best_text := "  ·  best\u00a0" + Hud.thousands(best) if best > 0 else ""
	# (round-2 Archero 2 review fix 3: "the done screen should say what tomorrow brings") the
	# next day's theme and hero, and the next event's countdown under the timer
	var tomorrow := Curses.today(1)
	var soon := "Tomorrow: %s with %s." % [Curses.theme(tomorrow).name, Heroes.hero_name(Heroes.get_hero(Curses.daily_hero(tomorrow)))]
	if Curses.retry_waiting(cfg):
		status = "Free retry. Go again!\nA fall in the first room doesn't count."
	elif used:
		# (40-critic round 3, fix 3: "the Daily ends on a locked door") done: what's left today,
		# and a run to play; the Pass is a small line under the run button (Hud.show_daily).
		# Round-4 fix 2 ("the done screen is ten lines"): three lines and the button. The run's
		# place among your Dailies joins its score; tomorrow and its clock share the last line;
		# the rules (played already) and the event countdown (the title has it) step aside.
		var place := _daily_place(cfg)
		if place[1] > 1:
			best_text += " (#%d\u00a0of\u00a0%d)" % place
		var goals_left := Today.COUNT - Today.done_count(cfg)
		var left_today := "\n%d of today's goals left." % goals_left if goals_left > 0 else ""
		var done := "Official run done%s." % best_text
		if _closed_day == Curses.today():   # (hard-pass fix 3a) a run the game's closing ended says so
			done = "Official run ended as the game closed.\nScore kept: %s%s." % [Hud.thousands(best), best_text.substr(best_text.find(" (#")) if best_text.contains(" (#") else ""]
		status = done + left_today
		if owned:
			status = done + "\nPlay again for practice."
	var left := Curses.seconds_left()
	var next := "Next Daily Crypt in %dh %02dm" % [left / 3600, (left % 3600) / 60]
	if used:
		next = "%s, in\u00a0%dh\u00a0%02dm" % [soon.trim_suffix("."), left / 3600, (left % 3600) / 60]
	if TrustClock.held():   # (round-6 fix 4: the next day waits for Google's clock)
		next = "Next Daily Crypt once you're online"
	var t := Curses.theme()
	hud.show_daily(true, {"title": "DAILY CRYPT #%d" % Curses.day_number(), "theme": t.name, "theme_text": Heroes.shot_words(str(t.text), Curses.daily_hero()),
		"hero": Heroes.get_hero(Curses.daily_hero()).title, "hero_def": HeroStyle.styled(cfg, Heroes.get_hero(Curses.daily_hero())),
		"weather": Curses.weather(), "mult": _mult_text(Curses.score_mult(Curses.daily_rules())),
		"rules": rules, "status": status, "open": Curses.can_play(owned, cfg), "practice": used,
		"gift": shown_gift, "day": Curses.streak(cfg) + 1,
		"next": next, "rank": "" if used else _daily_rank(cfg)})
	# (round-2 Archero 2 review fix 3: "the Week Chest's payoff is a thin banner") a full chest
	# opens here, for real
	if WeekChest.reveal_waiting(cfg):
		var wk := str(cfg.get_value(WeekChest.SECTION, WeekChest.REVEAL, ""))
		WeekChest.reveal_done(cfg)
		write_save(cfg)
		hud.open_week_chest(WeekChest.COINS, func() -> void: _open_drops(), wk)


## "\nFrostfall begins in 10h 17m" / "\nFrostfall: 6d 4h left" (once events show on the title).
func _event_tease() -> String:
	if unlock_stage() < CALM_RUNS:
		return ""
	var e := Events.current()
	if not e.is_empty():
		return "\n%s: %s left" % [str(e.name).capitalize(), Events.time_text(Events.seconds_left(e))]
	e = Events.coming()
	if not e.is_empty():
		return "\n%s begins in %s" % [str(e.name).capitalize(), Events.time_text(Events.seconds_left(e))]
	return ""


## (40-critic review of 759, fix 4: "the Daily shows no rank") where today's Official run
## stands among all your Dailies, or your best one before today's run; the friends board
## takes over when Play Games has it (Hud._on_daily_friends).
static func _daily_rank(cfg: ConfigFile) -> String:
	var place := _daily_place(cfg)
	if place[0] > 0 and place[1] > 1:
		return "Today's run: your #%d Daily of\u00a0%d" % place
	if place[0] > 0:
		return "Your first Daily scored: the next ones rank against it"
	var scores := _daily_scores(cfg)
	if scores.is_empty():
		return ""
	return "Your best Daily: %s\n%d Dailies played" % [Hud.thousands(scores.max()), scores.size()]


## Every Daily's Official score kept in the save.
static func _daily_scores(cfg: ConfigFile) -> Array:
	var scores := []
	if cfg.has_section("daily"):
		for k: String in cfg.get_section_keys("daily"):
			if k.length() == 10 and k.count("-") == 2 and int(cfg.get_value("daily", k, 0)) > 0:
				scores.append(int(cfg.get_value("daily", k, 0)))
	return scores


## [today's place among your Dailies, how many] ([0, n] before today's scores).
static func _daily_place(cfg: ConfigFile) -> Array:
	var scores := _daily_scores(cfg)
	var today_s := Curses.daily_best(cfg)
	if today_s <= 0 or scores.is_empty():
		return [0, scores.size()]
	return [1 + scores.filter(func(v: int) -> bool: return v > today_s).size(), scores.size()]


## The result to paste anywhere: the result first, then one square per room (coloured by
## the chain, a skull per boss), the streak and where to get the game.
func _share_text() -> String:
	if weekly:
		return _weekly_share_text()
	if not daily:
		return _run_share_text()
	var num := Curses.day_number(_daily_date)
	var head := ""
	if _daily_done:
		head = "🏆 Bone Chain Daily #%d: CLEARED!" % num
	elif state == State.VICTORY:
		head = "⚔️ Bone Chain Daily #%d: floor %d of %d beaten" % [num, floor_num, Curses.DAILY_FLOORS]
	else:
		head = "☠️ Bone Chain Daily #%d: fell on floor %d" % [num, floor_num]
	if _daily_practice:
		head += " (practice)"
	var about := [_share_hero(), Curses.theme(_daily_date).name]
	var days := Curses.streak(_load_save())
	if days >= 2:
		about.append("🔥 %d-day streak" % days)
	# (Archero 2 review fix 3: a share that asks a friend in) everyone gets the same crypt today
	var dare := "Same crypt for everyone today. Can you beat me?"
	if _friends_brag():
		dare = _end_friends.trim_suffix("!") + "! " + dare
	return "%s\n%s points · best chain x%.1f\n%s\n%s\n%s\nPlay: %s" % [head, Hud.thousands(score), _rep.get("best_chain", 1.0),
		ShareCard.emoji(_share_rows()), " · ".join(about.filter(func(s): return s != "")), dare, PLAY_URL]


## The Weekly Crypt's dare: the same crypt is waiting for the friend until Saturday ends.
func _weekly_share_text() -> String:
	var num := Weekly.number(_weekly_key)
	var head := "🏆 Bone Chain Weekly Crypt #%d: cleared!" % num if state == State.VICTORY else "☠️ Bone Chain Weekly Crypt #%d" % num
	var b := maxi(score, Weekly.best(_load_save(), _weekly_key))
	return "%s\n%s points (my best this week: %s)\n%s\n%s · %s\nSame crypt and hero for everyone until Saturday. Beat my score: MODES > WEEKLY CRYPT\nPlay: %s" % [
		head, Hud.thousands(score), Hud.thousands(b), ShareCard.emoji(_share_rows()),
		str(Heroes.get_hero(Weekly.hero(_weekly_key)).title), Weekly.place_name(_weekly_key), PLAY_URL]


## The hero's name for a share, with their Hero Mastery title ("Master Knight").
func _share_hero() -> String:
	if hero == null:
		return ""
	var hero_title: String = Heroes.get_hero(hero.hero_id).title
	var t := HeroMastery.title(_load_save(), hero.hero_id)
	return hero_title if t == "" else "%s %s" % [t, hero_title]


## A normal run's share text: a floor's boss beaten for the first time, or a new best score.
func _run_share_text() -> String:
	var head := "🏆 Bone Chain: beat the floor %d boss for the first time!" % floor_num
	if _share_reason == "best":
		head = "⭐ Bone Chain: new best score! (fell on floor %d)" % floor_num
	var about := [_share_hero(), Floors.theme(floor_num).name]
	return "%s\n%s points · best chain x%.1f\n%s\n%s\nPlay: %s" % [head, Hud.thousands(score), _rep.get("best_chain", 1.0),
		ShareCard.emoji(_share_rows()), " · ".join(about.filter(func(t): return t != "")), PLAY_URL]


## The same result for the share picture: [text, size, colour] lines under the game's name.
func _share_lines() -> Array:
	if weekly:
		var won := state == State.VICTORY
		return [["Weekly Crypt #%d" % Weekly.number(_weekly_key), 34, Color(0.95, 0.9, 0.8)],
			["CLEARED!" if won else "Beat my score!", 50, Color(0.55, 1.0, 0.6) if won else Color(1.0, 0.85, 0.45)],
			["%s points · best chain x%.1f" % [Hud.thousands(score), _rep.get("best_chain", 1.0)], 28, Hud.GOLD],
			["%s · %s · same crypt for everyone this week" % [str(Heroes.get_hero(Weekly.hero(_weekly_key)).title), Weekly.place_name(_weekly_key)], 22, Color(0.8, 0.78, 0.9)]]
	if not daily:
		var hero_name: String = _share_hero()
		var head := ["Floor %d boss beaten!" % floor_num, 46, Color(1.0, 0.85, 0.45)]
		if _share_reason == "best":
			head = ["New best score!", 50, Color(0.55, 1.0, 0.6)]
		var top_col := Hud.GOLD if hero and hero._master else Color(0.95, 0.9, 0.8)   # a Master shows in gold
		return [[" · ".join([hero_name, Floors.theme(floor_num).name].filter(func(t): return t != "")), 30, top_col],
			head,
			["%s points · best chain x%.1f" % [Hud.thousands(score), _rep.get("best_chain", 1.0)], 28, Hud.GOLD]]
	var num := Curses.day_number(_daily_date)
	var result := "Fell on floor %d" % floor_num
	var col := Color(1.0, 0.55, 0.45)
	if _daily_done:
		result = "CLEARED!"
		col = Color(0.55, 1.0, 0.6)
	elif state == State.VICTORY:
		result = "Floor %d of %d beaten" % [floor_num, Curses.DAILY_FLOORS]
		col = Color(1.0, 0.85, 0.45)
	var about := [_share_hero(), Curses.theme(_daily_date).name]
	return [["Daily Crypt #%d%s" % [num, " (practice)" if _daily_practice else ""], 34, Color(0.95, 0.9, 0.8)],
		[result, 50, col],
		["%s points · best chain x%.1f" % [Hud.thousands(score), _rep.get("best_chain", 1.0)], 28, Hud.GOLD],
		[" · ".join(about.filter(func(t): return t != "")), 24, Color(0.8, 0.78, 0.9)]]


## SHARE RESULT: the phone's share menu with the result as words and as a picture.
func _share() -> void:
	Sfx.play("click")
	var picture: Image = await Share.picture(hud, _share_lines(), _share_rows(), _share_caption())
	hud.share_done(Share.send(_share_text(), picture, "Share your Daily Crypt" if daily else ("Dare a friend" if weekly else "Share your run")))


## The run as ShareCard codes: one row per floor, one code per room. The Daily Crypt shows
## all its floors; a normal run the last SHARE_FLOORS it reached.
func _share_rows() -> Array:
	var per_floor := _run.size()
	if weekly:
		# (the Weekly Crypt is one floor, whatever place it's on)
		var done := _room_index + (1 if state == State.VICTORY else 0)
		var wch: Array = _rep.get("chains", [])
		var row := []
		for r in per_floor:
			if r < done:
				row.append(ShareCard.BOSS if r == per_floor - 1 else ShareCard.bucket(wch[r] if r < wch.size() else 1.0, chain_max()))
			elif r == done and state == State.DEAD:
				row.append(ShareCard.FELL)
			else:
				row.append(ShareCard.DARK)
		return [row]
	var cleared := (floor_num - 1) * per_floor + _room_index + (1 if state == State.VICTORY else 0)
	var chains: Array = _rep.get("chains", [])
	var first := cleared - chains.size()   # rooms before a continued run have no chain on record
	var rows := []
	var last := Curses.DAILY_FLOORS if daily else floor_num
	for f in range(maxi(0, last - (Curses.DAILY_FLOORS if daily else SHARE_FLOORS)), last):
		var row := []
		for r in per_floor:
			var i := f * per_floor + r
			if i < cleared:
				row.append(ShareCard.BOSS if r == per_floor - 1 else ShareCard.bucket(chains[i - first] if i >= first else 1.0, chain_max()))
			elif i == cleared and state == State.DEAD:
				row.append(ShareCard.FELL)
			else:
				row.append(ShareCard.DARK)
		rows.append(row)
	return rows


## End screens show the result card and SHARE RESULT: every Daily Crypt one, and normal
## runs that beat a floor's boss for the first time or died with a new best score.
func _show_share_card() -> void:
	if not daily and _share_reason == "":
		hud.show_share(false)
		return
	# v389 (review v388 fix 1): the beige grid of squares is the Daily's result card; on
	# other wins (new best, boss) only the SHARE button shows.
	hud.show_share(true, _share_rows() if daily or weekly else [], "Dare a friend: same crypt all week" if weekly else _share_caption())


func _share_caption() -> String:
	if daily and _friends_brag():
		return _end_friends
	var days := Curses.streak(_load_save())
	if days >= 2:
		return "%d-day Daily streak!" % days
	# (40-critic round 3, fix 3: "Daily streak: 1 day" sat over "Play tomorrow to start a
	# streak") day 1 is said once, in the line under the stats
	return ""


## The Pass was bought, restored or refunded, or Google Play sent the price.
func _on_store_changed() -> void:
	_check_pass_lost()
	if hud.pass_visible():
		hud.show_pass(true, Store.owned(), Store.instance.price, Store.instance.status)
	if hud.title_visible():
		hud.show_title(true, _best_text(), coins)
	if hud.heroes_visible():
		hud.show_heroes(true, _hero_rows(), coins)
	if hud.style_visible():
		_dress_crypt_king(hud._style._id)
	if hud.armory_visible() and hud._shop_curses:
		_show_curses()
	if hud.daily_visible():
		_show_daily()
	_deal_pop.call_deferred()
	# v219 review: bought from the event road's PASS button, the event screen shows the Pass row as owned.
	hud.refresh_event()
	if Store.owned() and hud.end_visible():
		hud.show_pass_card(false)   # version 123: bought from the card, it no longer offers the Pass
	if Store.owned() and _dive_done and state == State.VICTORY:
		hud.set_end_stats("Crypt Pass unlocked. Thank you!\n\nThe Drowned Vault and 4 more places are open:\nfind them below floor 5.")
		hud.end_offer_done("Tap to return to the title")
	if Store.owned() and _free_end and state == State.VICTORY:
		_free_end = false
		if Loops.loop_end(floor_num):
			_loop_choice = true
			_checkpoint(false, true)
			hud.set_end_stats("Crypt Pass unlocked. Thank you!\n\nThe Drowned Vault waits below.")
			hud.show_end_loop(true, _bank_bonus(), Loops.loop_of(floor_num) + 1, true)
		else:
			hud.set_end_stats("Crypt Pass unlocked. Thank you!")
			hud.end_offer_done("Tap to descend to floor %d" % (floor_num + 1))


func _armory_rows() -> Array:
	var cfg := _load_save()
	var rows := []
	for u: Dictionary in Armory.LIST:
		rows.append({"id": u.id, "title": u.title, "text": Armory.words(u), "level": Armory.level(cfg, u.id),
			"max": u.max, "cost": Armory.next_cost(cfg, u)})
	if Drops.armory_full(cfg):
		var left := Drops.buys_left(cfg, Curses.today())
		var waiting := Drops.waiting(cfg)
		rows.append({"id": "buy_drop", "title": "Bone Drop", "text": "Spare coins buy a drop  ·  %d left today" % left,
			"level": 0, "max": 1, "cost": Drops.BUY_COST if left > 0 and waiting < Drops.MAX_WAITING else -1,
			"done": "TOMORROW" if left <= 0 else "FULL"})
		if waiting >= Drops.MAX_WAITING:
			# Version 606 (12-critic review of 598, fix 8: "the title says buy a Bone Drop in the
			# Armory; the Armory shows Bone Drop as FULL and 77 drops sit unopened: a dead
			# end"): a full row says why and opens the waiting drops.
			rows[-1].text = "%d drops are waiting for you. Open them first!" % waiting
			rows[-1].done = "OPEN"
			rows[-1].open = true
	for v: Dictionary in Armory.VAULT:
		var u := Upgrades.get_def(v.id)
		var has := Armory.vault_has(cfg, v.id)
		rows.append({"id": v.id, "title": u.title, "text": Upgrades.words(u), "level": 1 if has else 0, "max": 1,
			"cost": -1 if has else int(v.cost), "vault": u})
	# The Bone Bazaar (version 152): today's three looks.
	var day := str(cfg.get_value(Bazaar.SECTION, "day", ""))
	var offer := Bazaar.today(cfg)
	if day != Curses.today():
		write_save(cfg)   # the day's looks are picked once and kept
	var hero_id := Heroes.selected(cfg)
	# Version 418 (re-review of v410, fix 8: "the Bazaar shows the same Knight three times"):
	# the day's looks are for every hero, so each is shown on a different one, the player's
	# own hero first.
	var shown_on: Array[String] = [hero_id]
	for h: Dictionary in Heroes.LIST:
		if str(h.id) != hero_id:
			shown_on.append(str(h.id))
	var nth := 0
	for l: Array in offer:
		var slot: String = l[0]
		var key: String = l[1]
		var on_id: String = shown_on[nth % shown_on.size()]
		nth += 1
		rows.append({"id": "bazaar", "look": l, "title": HeroStyle.item_name(hero_id, slot, key),
			"text": "%s  ·  every hero" % Bazaar.slot_name(slot), "level": 0, "max": 1,
			"cost": -1 if Bazaar.has(cfg, slot, key) else Deals.bazaar_price(cfg, slot, key),
			"hero": on_id, "base": Heroes.get_hero(on_id), "preview": _bazaar_def(cfg, on_id, slot, key),
			"try": _bazaar_def(cfg, hero_id, slot, key)})   # (v712: the player's own hero in it, in the Bazaar's stall)
		var e := HeroStyle.extra(slot, key)
		if e.has("drop"):
			var tier: Dictionary = Drops.TIERS[int(e.drop)]
			rows[-1].from = "Also in %s drops" % str(tier.name).capitalize()   # (v562, review of 552 fix 8: "a Bone Drop look sold here" read against "drops are never sold")
			rows[-1].from_color = Color(tier.color).lightened(0.25)
		else:
			rows[-1].from = "Only in the Bazaar"
			rows[-1].from_color = Color(1.0, 0.75, 0.45)
	# Version 606 (review of 598, fix 8): today's deals (Deals), kept in the save from the
	# first look at them, so buying one doesn't swap in another until tomorrow.
	var had_deals := str(cfg.get_value(Deals.SECTION, "day", "")) == Deals.week()
	var deals := Deals.today(cfg)
	if not had_deals:
		write_save(cfg)
	# The Legend Vault (version 312): the dearest looks, for players with everything else.
	for d: Dictionary in Legends.LIST:
		rows.append({"id": "legend", "legend": d.id, "title": d.name, "text": d.text, "slot": d.slot,
			"cost": -1 if Legends.owns(cfg, d.id) else Deals.legend_price(cfg, d.id), "ready": bool(d.ready),
			"worn": Legends.is_worn(cfg, d.id), "level": 0, "max": 1, "hero": Heroes.selected(cfg)})
		if str(deals.vault) == str(d.id) and not Legends.owns(cfg, d.id):
			rows[-1].deal = true
			rows[-1].full = int(d.price)
	# The Bazaar's back room (v606): a look off today's shelf, a fifth off, on the deal shelf.
	var back: Array = deals.back
	if back.size() == 2 and not Bazaar.has(cfg, back[0], back[1]):
		var bslot := str(back[0])
		var bkey := str(back[1])
		var on_id := Heroes.selected(cfg)
		rows.append({"id": "bazaar", "look": [bslot, bkey], "back_room": true, "title": HeroStyle.item_name(on_id, bslot, bkey),
			"text": "%s  ·  every hero" % Bazaar.slot_name(bslot), "level": 0, "max": 1,
			"cost": Deals.bazaar_price(cfg, bslot, bkey), "full": Bazaar.price(bslot, bkey), "deal": true,
			"hero": on_id, "base": Heroes.get_hero(on_id), "preview": _bazaar_def(cfg, on_id, bslot, bkey),
			"try": _bazaar_def(cfg, on_id, bslot, bkey),   # (766 review fix 3: on the Bazaar's shelf and in its stall now)
			"from": "This week's back-room pick", "from_color": Color(1.0, 0.75, 0.45)})
	return rows


## The Bone Bazaar: a look on show, worn by the chosen hero, with its price and BUY.
func _bazaar_preview(slot: String, key: String) -> void:
	if slot == "legend":
		_legend_preview(key)
		return
	var cfg := _load_save()
	var id := Heroes.selected(cfg)
	var price := Deals.bazaar_price(cfg, slot, key)
	hud.show_offer({"name": HeroStyle.item_name(id, slot, key), "kind": Bazaar.slot_name(slot), "look": [slot, key],
		"hero": id, "preview": _bazaar_def(cfg, id, slot, key), "price": price, "full": Bazaar.price(slot, key),
		"owned": Bazaar.has(cfg, slot, key), "afford": coins >= price, "text": Bazaar.says(slot, key)})


## Hero `id` wearing Bazaar look [slot, key] over their own looks, for its picture.
func _bazaar_def(cfg: ConfigFile, id: String, slot: String, key: String) -> Dictionary:
	var picks := HeroStyle.picks(cfg, id)
	for s: String in HeroStyle.PASS_SLOTS:
		if picks.get(s, "") == HeroStyle.pass_key(s):
			picks[s] = ""
	# Version 175: the look for sale is the star. The hero's own Glow and Aura are taken off
	# for the picture (they flooded the hero with light, and the weapon or hat for sale
	# could hardly be seen).
	for s: String in ["glow", "aura"]:
		if s != slot:
			picks[s] = ""
	picks[slot] = key
	return HeroStyle.dressed(Heroes.get_hero(id), picks)


## Version 312: a Legend Vault look on show: the chosen hero with it (and nothing else from
## the vault), its kind and its huge price, with BUY, or WEAR IT / TAKE OFF once it is yours.
func _legend_preview(id: String) -> void:
	var d := Legends.def(id)
	if d.is_empty() or not d.ready:
		return
	var cfg := _load_save()
	var hero_id := Heroes.selected(cfg)
	var legend := {str(d.slot): id}
	var picks := HeroStyle.grand_head(HeroStyle.picks(cfg, hero_id), legend)
	for s: String in ["glow", "aura"]:
		picks[s] = ""   # (as in the Bazaar: the look for sale is the star)
	var def := HeroStyle.dressed(Heroes.get_hero(hero_id), picks)
	def.style.legend = legend
	HeroStyle.crown_grand(def, legend)   # (version 315: a grand set's crown)
	var price := Deals.legend_price(cfg, id)
	hud.show_offer({"name": d.name, "kind": str(Legends.SLOT_NAMES.get(str(d.slot), "")).capitalize(),
		"look": ["legend", id], "hero": hero_id, "preview": def, "price": price, "full": int(d.price), "legend": true, "text": str(d.get("text", "")),
		"worn": Legends.is_worn(cfg, id), "owned": Legends.owns(cfg, id), "afford": coins >= price})


func _legend_buy(id: String) -> void:
	var cfg := _load_save()
	var d := Legends.def(id)
	var price := Deals.legend_price(cfg, id)   # (v606: a quarter off on the day's Vault deal)
	if d.is_empty() or not d.ready or Legends.owns(cfg, id) or coins < price or price <= 0:
		Sfx.play("hurt")
		return
	coins -= price
	cfg.set_value("stats", "coins", coins)
	Legends.give(cfg, id)
	# (v469: no longer worn at once; the vault moment ends on WEAR IT, DropScreen._vault_moment)
	write_save(cfg)
	print("[legend] bought %s for %d" % [id, price])
	Telemetry.step("legend_" + id)
	hud.set_coins(coins)
	hud.offer_bought(coins)
	hud.show_armory(true, _armory_rows(), coins)
	hud.show_title(hud.title_visible(), _best_text(), coins)
	_refresh_end_goal()
	if state == State.TITLE and hero:
		_swap_hero(hero.hero_id, true)


## WEAR IT on a Legend Vault look that is yours: wears it, or takes it off if it was worn.
func _legend_wear(id: String) -> void:
	var cfg := _load_save()
	if not Legends.owns(cfg, id):
		return
	Legends.toggle(cfg, id)
	write_save(cfg)
	print("[legend] %s %s" % ["wears" if Legends.is_worn(cfg, id) else "took off", id])
	hud.show_armory(true, _armory_rows(), coins)
	if state == State.TITLE and hero:
		_swap_hero(hero.hero_id, true)


func _bazaar_buy(slot: String, key: String) -> void:
	if slot == "legend":
		_legend_buy(key)
		return
	var cfg := _load_save()
	var price := Deals.bazaar_price(cfg, slot, key)   # (v606: the back room's look is a fifth off)
	if price <= 0 or Bazaar.has(cfg, slot, key) or coins < price or not Deals.bazaar_on_sale(cfg, slot, key):
		Sfx.play("hurt")
		return
	coins -= price
	cfg.set_value("stats", "coins", coins)
	Bazaar.give(cfg, slot, key)
	write_save(cfg)
	print("[bazaar] bought %s/%s for %d" % [slot, key, price])
	hud.set_coins(coins)
	hud.offer_bought(coins)
	hud.show_armory(true, _armory_rows(), coins)
	hud.show_title(hud.title_visible(), _best_text(), coins)
	_refresh_end_goal()


func _buy_upgrade(id: String) -> void:
	var cfg := _load_save()
	if id == "buy_drop":
		if Drops.buys_left(cfg, Curses.today()) <= 0 or coins < Drops.BUY_COST or Drops.waiting(cfg) >= Drops.MAX_WAITING:
			Sfx.play("hurt")
			return
		coins -= Drops.BUY_COST
		cfg.set_value("stats", "coins", coins)
		Drops.buy(cfg, Curses.today())
		write_save(cfg)
		Sfx.play("upgrade")
		hud.set_coins(coins)
		hud.set_drops(Drops.waiting(cfg))
		hud.show_armory(true, _armory_rows(), coins)
		hud.show_title(hud.title_visible(), _best_text(), coins)
		print("[drop] bought one for %d coins" % Drops.BUY_COST)
		return
	# The Vault: a new blessing, bought once.
	var price := Armory.vault_cost(id)
	if price > 0:
		if Armory.vault_has(cfg, id) or price > coins:
			Sfx.play("hurt")
			return
		coins -= price
		cfg.set_value("stats", "coins", coins)
		cfg.set_value(Armory.VAULT_SECTION, id, true)
		write_save(cfg)
		Sfx.play("victory", 0.6)
		hud.set_coins(coins)
		hud.show_armory(true, _armory_rows(), coins)
		hud.show_title(hud.title_visible(), _best_text(), coins)
		_refresh_end_goal()
		return
	for u: Dictionary in Armory.LIST:
		if u.id != id:
			continue
		var cost := Armory.next_cost(cfg, u)
		if cost < 0 or cost > coins:
			Sfx.play("hurt")
			return
		coins -= cost
		cfg.set_value("stats", "coins", coins)
		cfg.set_value(Armory.SAVE_SECTION, id, Armory.level(cfg, id) + 1)
		write_save(cfg)
		Sfx.play("upgrade")
		hud.set_coins(coins)
		hud.show_armory(true, _armory_rows(), coins)
		hud.show_title(hud.title_visible(), _best_text(), coins)
		_refresh_end_goal()
		return


## After shopping from the death screen, its NEXT line moves on too.
func _refresh_end_goal() -> void:
	if state == State.DEAD and not daily:
		hud.set_end_goal(next_goal())


## Saves the best score and returns the best from before this run.
## The Daily Crypt keeps its own best for each day.
func _save_score(cfg: ConfigFile) -> int:
	if daily:
		var day_best := Curses.daily_best(cfg, _daily_date)
		if _daily_practice:
			return maxi(day_best, score)   # Practice never counts, so it's never a new best
		if score > day_best:
			cfg.set_value("daily", _daily_date, score)
		if _daily_date == Curses.today():   # a run that went past midnight missed its day's board
			_submit_score("daily")
		return day_best
	if weekly:
		var week_best := Weekly.record(cfg, _weekly_key, score)
		_weekly_new_best = score > week_best and score > 0
		if _weekly_key == Weekly.key():   # (a run that went past Saturday missed its week's board)
			_submit_score("weekly")
		return week_best
	var best := int(cfg.get_value("stats", "best_score", 0))
	if _side_run():
		return best   # version 280: the Free Dive's score is no best and goes on no board (v310: nor Quick Play's)
	if event == "" and light < 0 and not first_run:   # (round-6 fix 6: a light event's rules make no board score)
		_submit_score("best")
	if score > best:
		cfg.set_value("stats", "best_score", score)
	return best


## Version 137: puts the run's score on the Google Play leaderboard (kept until it can be sent).
## Robot runs never send.
func _submit_score(key: String) -> void:
	if Leaders.instance and not "autoplay" in OS.get_cmdline_user_args():
		Leaders.instance.submit.call_deferred(key, score)


func _save_best(cfg: ConfigFile, room_reached: int) -> void:
	if _side_run():
		write_save(cfg)   # version 280: the Free Dive's floor 6 is no record (v310: nor Quick Play's floor)
		return
	if floor_num > int(cfg.get_value("stats", "best_floor", 1)):
		cfg.set_value("stats", "best_floor", floor_num)
	# (759 review fix 4) each hero's own bests, for RECORDS > YOUR HEROES
	if hero and not first_run and event == "" and light < 0 and not daily:
		var id := hero.hero_id
		cfg.set_value(RECORDS, "floor_" + id, maxi(int(cfg.get_value(RECORDS, "floor_" + id, 0)), floor_num))
		cfg.set_value(RECORDS, "score_" + id, maxi(int(cfg.get_value(RECORDS, "score_" + id, 0)), score))
	if room_reached > int(cfg.get_value("stats", "best_room", 0)):
		cfg.set_value("stats", "best_room", room_reached)
	write_save(cfg)


## The deepest floor whose boss has fallen outside the Daily Crypt. Saves from before
## version 76 don't have it, so the floor before the deepest one reached stands in.
func _best_boss(cfg: ConfigFile) -> int:
	if cfg.has_section_key("stats", "best_boss"):
		return int(cfg.get_value("stats", "best_boss"))
	if int(cfg.get_value("stats", "wins", 0)) <= 0:
		return 0
	return maxi(0, int(cfg.get_value("stats", "best_floor", 1)) - 1)


## Version 213 (hardest review fix #14): on the title, once, after the Pass was taken away.
func _check_pass_lost() -> void:
	if not hud.title_visible() or hud.pass_lost_visible():
		return
	var cfg := _load_save()
	if Store.owned(cfg) or not bool(cfg.get_value("pass", "removed_note", false)):
		return
	cfg.erase_section_key("pass", "removed_note")
	write_save(cfg)
	hud.show_pass_lost(true)


## True while today's first-run coin bonus (DAY_BONUS) is still to be had.
## Version 213 (hardest review fix #1): only a day later than the last one paid counts, so
## moving the date back and forth can't pay it twice.
func day_bonus_ready() -> bool:
	return Curses.today() > str(_load_save().get_value("stats", "bonus_day", ""))


## Pays today's first-run bonus on the coins this run picked up, once per Daily day. The
## tutorial doesn't use it up. Returns the coins added (0 if there were none to add).
func _claim_day_bonus() -> int:
	if first_run or run_coins <= 0 or not day_bonus_ready():
		return 0
	var bonus := ceili(run_coins * DAY_BONUS)
	coins += bonus
	var cfg := _load_save()
	cfg.set_value("stats", "bonus_day", Curses.today())
	cfg.set_value("stats", "coins", coins)
	write_save(cfg)
	hud.set_coins(coins)
	print("[run] first run today: +%d coins" % bonus)
	return bonus


## The closest thing to work toward, in one line, for the death screen and the title:
## something the coins can buy in the Armory now, else the next floor's boss (up to the
## end of the free floors), else what the cheapest upgrade still needs, else a deeper
## Version 150 (coins review, fix 4): with the Armory and the Vault full, the NEXT line points
## to where spare coins go: Training the chosen hero, or a Bone Drop from the Armory.
func _spare_coins_goal(cfg: ConfigFile) -> String:
	var today := Curses.today()
	var id := Heroes.selected(cfg)
	if coins >= HeroMastery.TRAIN_COST and HeroMastery.train_left(cfg, today) > 0:   # (Dec 16: past 20, Legend Stars)
		return "NEXT: train %s on the Heroes screen (%d coins)" % [Heroes.hero_name(Heroes.get_hero(id)), HeroMastery.TRAIN_COST]
	if coins >= Drops.BUY_COST and Drops.buys_left(cfg, today) > 0 and Drops.waiting(cfg) < Drops.MAX_WAITING:
		return "NEXT: buy a Bone Drop in the Armory (%d coins)" % Drops.BUY_COST
	return ""


## The cheapest Armory upgrade or Vault blessing still to buy: {name, cost}, or {} if all bought.
func _cheapest_upgrade(cfg: ConfigFile) -> Dictionary:
	var cheapest := {}
	for u: Dictionary in Armory.LIST:
		var cost := Armory.next_cost(cfg, u)
		if cost > 0 and (cheapest.is_empty() or cost < int(cheapest.cost)):
			var named: String = u.title if int(u.max) == 1 else "%s level %d" % [u.title, Armory.level(cfg, u.id) + 1]
			cheapest = {"name": named, "cost": cost}
	for v: Dictionary in Armory.VAULT:
		if not Armory.vault_has(cfg, v.id) and (cheapest.is_empty() or int(v.cost) < int(cheapest.cost)):
			cheapest = {"name": str(Upgrades.get_def(v.id).get("title", v.id)), "cost": int(v.cost)}
	return cheapest


## True when the player can afford something in the Armory (the UPGRADE tag). Never during
## the tutorial, while the Armory is still closed.
func armory_ready() -> bool:
	if first_run_pending():
		return false
	var cheapest := _cheapest_upgrade(_load_save())
	return not cheapest.is_empty() and coins >= int(cheapest.cost)


## floor or the best score. Empty until the tutorial is done.
func next_goal() -> String:
	if first_run_pending():
		return ""
	var cfg := _load_save()
	var cheapest := _cheapest_upgrade(cfg)
	var beaten := _best_boss(cfg)
	# Version 398 (visual review of 388, fix 10): a new player's first goal is in the crypt,
	# not in the shop ("NEXT: buy Vigor level 1 in the Armory" sent them shopping before
	# they had beaten one boss; the ARMORY button's UPGRADE tag still says coins can buy).
	# From the third run the shop comes first again: a tester once kept 900 coins unspent
	# while falling on floor 1 over and over (version 150).
	if beaten < 1 and roundi(record(cfg, "runs")) < 3:
		return "NEXT: beat the floor 1 boss"
	# Build 962: a relic that is one run away comes first (it takes turns with the shop's line).
	if Relics.left(cfg) == 1 and (cheapest.is_empty() or coins < int(cheapest.cost) or roundi(record(cfg, "runs")) % 2 == 0):
		return "NEXT: finish 1 run to win a relic"
	if not cheapest.is_empty() and coins >= int(cheapest.cost):
		return "NEXT: buy %s in the Armory" % cheapest.name
	if cheapest.is_empty():
		# Version 606 (review of 598, fix 8): drops waiting come before buying more (the line
		# sent a player with 77 unopened drops to buy one, and the Armory said FULL).
		var waiting := Drops.waiting(cfg)
		if waiting > 0:
			return "NEXT: open your %s Bone Drop%s" % [Hud.thousands(waiting), "" if waiting == 1 else "s"]
		var spare := _spare_coins_goal(cfg)
		if spare != "":
			return spare
	if beaten < Store.FREE_FLOORS:
		return "NEXT: beat the floor %d boss" % (beaten + 1)
	# The hero's next Curse reward (the free curse earns the first one; the Crypt Pass opens
	# the rest). With the Pass it takes turns with the other goals, run by run.
	var reward := Curses.next_reward(Curses.mastery(cfg, Heroes.selected(cfg)), Heroes.selected(cfg))
	if not reward.is_empty() and (Store.owned() or int(reward.level) <= 1) \
			and (not Store.owned() or roundi(record(cfg, "runs")) % 2 == 0):
		# Version 306 (player panel fix 1): plain words. It read "NEXT: Curse Level 1 on the
		# floor 5 boss: Cursed", which a returning player couldn't follow.
		# (Version 398: one short line. It was two lines, "NEXT: turn on a Curse in MODES,
		# then beat the floor 5 boss to win the title Cursed", the longest thing on the title.)
		if int(reward.level) <= 1:
			return "NEXT: turn on a Curse, beat floor %d" % Store.FREE_FLOORS   # (v608: the step first)
		return "NEXT: beat floor %d on Curse Level %d" % [Store.FREE_FLOORS, int(reward.level)]
	if not cheapest.is_empty():
		return "NEXT: %d more coins for %s" % [int(cheapest.cost) - coins, cheapest.name]
	if Store.owned():
		return "NEXT: beat the floor %d boss" % (beaten + 1)
	var top := int(cfg.get_value("stats", "best_score", 0))
	return "NEXT: beat your best score of %s" % Hud.thousands(top) if top > 0 else ""


## The title's gold lines (two at most): the Daily streak while today's run is still to
## play (or once it's two days or more), today's first-run coin bonus, then the next goal.
func title_goal() -> String:
	if first_run_pending():
		return ""
	var cfg := _load_save()
	var lines := []
	if _welcome_note != "" and Drops.waiting(cfg) > 0:
		lines.append(_welcome_note)
	else:
		_welcome_note = ""
	if _kept_note != "" and Today.kept_line(cfg) != "":
		lines.append(_kept_note)
	else:
		_kept_note = ""
	if _closed_note != "":
		lines.push_front(_closed_note)   # (hard-pass fix 3a: the run that just ended, first)
	var fresh := unlock_note(cfg)
	if fresh != "":
		lines.append(fresh)
		return "\n".join(lines)   # (build 983: what is new at home says it alone)
	var days := Curses.streak(cfg)
	var played := not Curses.official_open(cfg)   # (hard-pass fix 3a: a try used counts as played here)
	# (Round-2 Archero 2 review fix 3) the Daily has its own tile on the lobby, with the Week
	# Chest's days: these lines keep to the streak and its gift.
	if days >= 1 and not played:
		var gift := Curses.streak_reward(days + 1)
		# (40-critic round 3, fix 3) the streak forgives a missed day once a week: the line says
		# so, and asks for today's run only when a miss would cost the streak
		# (round-4 fix 2, "5 critics never saw the forgiveness rule": it showed only on safe
		# days) the rule is on the line every day, with the gift when there is one
		var safe := Curses.streak_safe(cfg)
		if gift > 0:
			lines.append(("Daily streak %d · +%d coins today · 1 miss a week forgiven" % [days, gift]) if safe
				else "Daily streak %d · play today for +%d coins and to keep it" % [days, gift])
		else:
			lines.append(("Daily streak %d · 1 missed day a week is forgiven" % days) if safe
				else "Daily streak %d · free miss used: play today to keep it" % days)
	elif days >= 2:
		lines.append("Daily streak %d · 1 missed day a week is forgiven" % days)
	if day_bonus_ready():
		lines.append("Today's first run: +%d%% coins" % roundi(DAY_BONUS * 100))
	if lines.size() < 2:
		var goal := next_goal()
		if goal != "":
			lines.append(goal)
	if (_welcome_note != "" or _kept_note != "" or _closed_note != "") and lines.size() > 2:
		lines = lines.slice(0, 2)   # (the welcome line never pushes the title to three lines)
	return "\n".join(lines)


## After the Daily Crypt: the streak and when the next one opens.
## (Archero 2 review fix 3) with the Week Chest's days, and how many friends today's best beat
## when Play Games has the friends board (then the time to the next Daily makes way).
func _daily_goal() -> String:
	var left := Curses.seconds_left()
	var cfg := _load_save()
	var days := Curses.streak(cfg)
	var streak_text := "Daily streak: %d day%s" % [days, "" if days == 1 else "s"] if days >= 1 else ""
	var next_text := "Next Daily Crypt in %dh %02dm" % [left / 3600, (left % 3600) / 60]
	if TrustClock.held():
		next_text = "Next Daily Crypt once you're online"
	var first := streak_text + ("  ·  " if streak_text != "" else "") + WeekChest.short_line(cfg, _daily_date if daily else "")
	if _end_friends != "" and not _friends_brag():
		return _end_friends + "\n" + first
	return first + "\n" + next_text


## "You beat 2 of 5 friends today": said on the share card (and in the shared words) rather than
## twice on the end screen. Who leads, before beating anyone, stays in the end screen's lines.
func _friends_brag() -> bool:
	return _end_friends.begins_with("You beat")


## (Archero 2 review fix 3: "You beat 2 of 5 friends today") after an Official Daily, signed in
## to Play Games: today's friends board, then how many of them today's best beat (end screen
## and share card). Empty when there is no board or no friend on it.
var _end_friends := ""


func _ask_end_friends() -> void:
	_end_friends = ""
	if not daily or _daily_practice or not Leaders.available() or Leaders.instance == null:
		return
	if not Leaders.instance.scores.is_connected(_on_end_friends):
		Leaders.instance.scores.connect(_on_end_friends)
	Leaders.instance.load_scores("end_friends", "daily", Leaders.SPAN_DAILY, Leaders.FRIENDS)


func _on_end_friends(tag: String, list: Array, error: String) -> void:
	if tag != "end_friends" or error != "" or not daily or not hud.end_visible():
		return
	_end_friends = Hud.friends_line(list, Curses.daily_best(_load_save(), _daily_date))
	print("[week] end friends: '%s'" % _end_friends)
	if _end_friends != "":
		hud.set_end_goal(_daily_goal())
		_show_share_card()


func _best_text() -> String:
	var cfg := _load_save()
	var wins := int(cfg.get_value("stats", "wins", 0))
	var best := int(cfg.get_value("stats", "best_room", 0))
	var deepest := int(cfg.get_value("stats", "best_floor", 1))
	# A saved run counts too, so the line never says floor 1 next to CONTINUE Floor 2.
	var saved := RunSave.read()
	if not saved.is_empty() and not bool(saved.get("daily", false)):
		deepest = maxi(deepest, int(saved.get("floor", 1)))
	var top := int(cfg.get_value("stats", "best_score", 0))
	if Curses.daily_best(cfg) > 0:
		return "Best score %s  ·  Deepest floor %d\nToday's Daily Crypt best %s" % [Hud.thousands(top), deepest, Hud.thousands(Curses.daily_best(cfg))]
	if top > 0:
		return "Best score %s  ·  Deepest floor %d" % [Hud.thousands(top), deepest]
	if wins > 0:
		return "Bosses defeated: %d  ·  Deepest floor: %d" % [wins, deepest]
	if best > 0:
		return "Deepest room reached: %d" % best
	return ""


static func _format_time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
