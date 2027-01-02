class_name Hud
extends CanvasLayer
## Everything on screen that isn't the 3D world: the floating thumb joystick, health,
## room counter, boss bar, blessing cards, title and end screens, and fades.
## Laid out for a portrait phone.

signal tutorial_pressed
signal card_picked(index: int)
signal reroll_pressed
signal door_picked(index: int)
signal special_pressed
signal dash_pressed
signal screen_tapped
signal pause_pressed
signal play_pressed
signal armory_pressed
signal armory_buy(id: String)
## Version 152: a look on the Bone Bazaar tab was tapped (its preview), or bought there.
signal bazaar_look(slot: String, key: String)
signal bazaar_buy(slot: String, key: String)
signal heroes_pressed
signal records_pressed
signal drops_pressed
signal road_pressed
signal road_claim(index: int)
signal road_claim_all
signal road_closed
signal drops_closed
signal mastery_pressed(id: String)
## Training on the Mastery screen (version 132): coins buy this hero mastery points.
signal mastery_train(id: String)
signal style_pressed(id: String)
signal feats_pressed
signal found_wear(id: String, slot: String, key: String)
signal feats_hero_pressed(id: String)
signal see_looks(id: String, level: int)
signal prize_worn(item: Dictionary, on: bool)   # build 981: a look on the end screen's shelf put on or taken off
signal prize_opened(item: Dictionary)
signal style_wear(id: String, slot: String, key: String)
signal style_closed(id: String)   # the Style screen shut: its new looks have been seen
signal hero_pick(id: String)
signal copy_report_pressed
signal resume_pressed
signal quit_run_pressed
signal retry_pressed
signal start_floor_pressed   # version 309: the title's start-floor button
signal heroic_pressed   # Dec 29 2026: the hard mode's switch on the title's PLAY
signal quick_pressed   # version 310: the title's QUICK PLAY button
signal title_world_tapped(pos: Vector2)   # Dec 21 2026: a tap on the Bone Tavern round the title's buttons
signal title_world_swiped(dir: int)   # a sideways swipe there: -1 the finger went left, 1 right
signal modes_pressed   # Dec 21 2026: the title's MODES button (the Bone Tavern walks the hero to its door)
signal weekly_pressed   # Dec 16 2026: MODES > WEEKLY CRYPT
signal rush_pressed   # Dec 16 2026: MODES > BOSS RUSH
signal today_chest_pressed   # version 311: OPEN THE CHEST on TODAY'S GOALS
signal today_go(id: String)   # round-6 fix 6: GO on the day's mode goal
signal light_run   # round-6 fix 6: PLAY on a light event's screen
signal light_claim(index: int)
signal music_toggled(on: bool)
signal sounds_toggled(on: bool)
signal graphics_toggled(level: int)
signal speed_test_pressed
signal shake_changed(level: int)
# Version 219 (review 4 fix 32): more comfort settings.
signal flashes_changed(level: int)
signal left_hand_toggled(on: bool)
signal tavern_walk_toggled(on: bool)
signal tavern_turn_changed(level: int)   # (Dec 26 2026: how fast the eyes turn in there: slow, normal, fast)
var _walk_button: Button
var _turn_button: Button
var _turn_level := 1
signal button_size_changed(level: int)
signal darkness_toggled(light: bool)
signal vibration_toggled(on: bool)
signal colorblind_toggled(on: bool)
signal calm_toggled(on: bool)   # (build 982: Calm fights)
signal text_big_toggled(on: bool)   # (Dec 19 2026: the Text size setting, TextSize)
signal reports_toggled(on: bool)
signal dash_flicked(dir: Vector2)
signal pass_pressed
signal pass_buy
signal pass_restore
signal pass_dive   # version 280: FREE DIVE on the Crypt Pass screen
signal daily_pressed
signal curses_pressed
signal curse_toggled(id: String)
signal title_pressed
signal relic_chosen(go: bool)   # build 962: the relic just won was seen (true: straight into the next run)
signal relic_picked(id: String)
signal daily_start
signal continue_pressed
signal hero_trial(id: String)
signal share_pressed
signal loop_deeper
signal loop_bank
signal omen_picked(id: String)
signal reports_answered(on: bool)
## Version 143: phone reminders, asked once and switched in Settings.
signal reminders_answered(on: bool)
signal pass_lost_restore   # version 213: RESTORE on the "Crypt Pass not found" note
signal reminders_toggled(on: bool)
## The Blood Moon event (events.gd, version 134).
signal event_pressed
signal event_run
signal event_hunt(tier: int)
signal event_claim(index: int)
signal event_caskets
signal event_closed
## The Crypt Race (race.gd, version 153).
signal race_pressed
signal race_find
signal race_go
signal race_again
signal race_claim(index: int)
signal race_to_title
signal race_surge_pressed

## A quick flick of the thumb (short and fast) is a dash rather than a step.
const FLICK_TIME := 0.22
const FLICK_DISTANCE := 70.0   # 45 before version 140: a small step often dashed

const BAZAAR_AMBER := Color(1.0, 0.62, 0.3)   # the Bone Bazaar (version 152)
const SHOP_WELL := Color(0.04, 0.03, 0.06, 0.88)   # the Armory's card window (version 225)
const DOOR_TEXT_PAD := 34.0   # the door's words keep this far in from the archway's sides (v227)
const END_TEXT_W := 468.0   # the end screen's lines wrap at this width, clear of the edges (v227)
## Each Armory upgrade's picture on its card (version 225): a BlessingIcon picture and colour.
const ARMORY_ICONS := {
	"vigor": ["vitality", Color(0.95, 0.38, 0.42)],
	"might": ["damage", Color(1.0, 0.56, 0.28)],
	"haste": ["speed", Color(1.0, 0.84, 0.32)],
	"swift": ["boots", Color(0.42, 0.82, 1.0)],
	"luck": ["marrow", Color(0.52, 0.92, 0.56)],
	"blessed": ["door_shrine", Color(0.76, 0.58, 1.0)],
	"second_wind": ["ward", Color(0.6, 0.92, 0.95)],
	"gold_sense": ["greed", Color(1.0, 0.8, 0.3)],   # (fix 3, Dec 19: the deep upgrades)
	"quick_dash": ["shadowstep", Color(0.55, 0.75, 1.0)],
	"iron_hide": ["deep_ward", Color(0.75, 0.78, 0.85)],
	"long_chain": ["links", Color(1.0, 0.55, 0.35)],
	"sharp_eye": ["crit", Color(1.0, 0.45, 0.6)],
	"second_look": ["c_dice", Color(0.7, 0.9, 0.55)],
	"mender": ["harvest", Color(0.5, 0.95, 0.6)],
	"ready_special": ["overcharge", Color(0.85, 0.6, 1.0)],
	"buy_drop": ["ossuary", Color(0.93, 0.88, 0.76)],
}
const GOLD := Color(1.0, 0.8, 0.3)
const WEEKLY_COL := Color(0.55, 0.85, 1.0)   # the Weekly Crypt's ice blue
const RUSH_COL := Color(1.0, 0.6, 0.25)   # Boss Rush's forge orange
## The chunky cartoon font for titles, buttons and big numbers (fonts/OFL-LilitaOne.txt).
const UI_FONT := preload("res://fonts/LilitaOne-Regular.ttf")
## The dark outline round chunky text and buttons.
const INK := Color(0.1, 0.05, 0.14)
## Button colours by job: [face, dark edge]. green = go, gold = buy and rewards, blue = normal,
## purple = looks, slate = quiet choices (later, back to title), red = danger.
## (Dec 24 2026: calmer enamels; gold is the one bright one, for a screen's main button.)
const ROLES := {
	"green": [Color(0.3, 0.58, 0.18), Color(0.1, 0.32, 0.05)],
	"gold": [Color(0.94, 0.62, 0.14), Color(0.48, 0.24, 0.02)],
	"blue": [Color(0.19, 0.34, 0.58), Color(0.06, 0.15, 0.42)],
	"purple": [Color(0.42, 0.24, 0.66), Color(0.22, 0.07, 0.42)],
	"slate": [Color(0.24, 0.24, 0.32), Color(0.1, 0.1, 0.17)],
	"red": [Color(0.72, 0.18, 0.14), Color(0.4, 0.06, 0.04)],
}
## The game's name on the title screen (and in the opening animation, which lands on it), drawn
## by tools/store/make_logo.py at twice the size it is shown, glow and edge included.
const LOGO := preload("res://art/ui/logo.png")
const LOGO_WIDTH := 490.0

const STICK_RADIUS := 70.0

var joystick := Vector2.ZERO
## Where the stick last pointed, and when (Time.get_ticks_msec()): DASH uses it for a moment
## after the thumb lifts, since one thumb can't hold the stick and tap the button.
var last_move := Vector2.ZERO
var last_move_ms := -100000

var _safe: MarginContainer
var _hp_shown := Vector2i(-1, -1)
var _hp_fill: Control
var _hp_label: Label
var _room_label: Label
var _wake_flames: Control
var _heroic_crest: Label   # version 152: a gold HEROIC under the pause button while Heroic is on
var _title_heroic: Button
var _title_lamp: Button
var _title_play_badge: Label   # HEROIC on PLAY while it's switched on
const BOSS_BADGE_ROOM := 52.0
## Version 695 (review of 686, fix 2, critic E: "a one-line boss bar, the name inside it, a
## small portrait"): the boss bar is one line now, the face a small ring at its right end.
const BOSS_FACE := 46.0
const BOSS_BAR_H := 36.0
var _boss_bar_holder: Control
var _armor_strip: HudKit.ArmorStrip   # the armor a boss pulls on at half health, over its bar
var _boss_name_size := 20
var _boss_badge: BossBadge
var _boss_phase: Label
var _boss_box: Control
var _boss_fill: Control
## Version 386 (visual review of v383, fix 4): a pale trail behind the boss bar's fill that
## catches up a moment after each hit, so every hit shows as a chunk coming off, and the
## health left as a number on the bar.
var _boss_trail: Panel
var _boss_hp: Label
var _trail_hold := 0.0
var _trail_last := 1.0
var _banner: Label
var _banner_w := 0.0   # the banner's text width, so its pop-in can stay on screen
var _wave_label: Label
var _wave_pips: Control
var _wave_now := 0
var _wave_total := 0
var _banner_time := 0.0
var _shown_hp := 1.0
var _hp_trail: Panel
var _hp_hold := 0.0
var _hp_last := 1.0
var _phase_link: HudKit.PhaseLink
var _room_age := 0.0
const ROOM_TAG_TIME := 4.0   # v614: the floor and room plate shows this long at a room's start

var _stick: Joystick
var _stick_touch := -1
## Version 164: touches that began on DASH, the special or SURGE. Sliding off a button
## no longer turns that thumb into the stick.
var _button_touches := {}
var _stick_origin := Vector2.ZERO

var _cards_box: Control
var _cards_head: Label   # v497: "CHOOSE A BLESSING" (or the Dark Room's own header)
var _cards_mastery: Label   # "WIZARD MASTERY 3!" over the cards after a mid-run level-up
var _cards_clock: Label     # in a race (version 156): the race clock, still running
var _cards: Array[Button] = []
var _cards_have: PanelContainer   # the row of blessings already held, over the cards
var _cards_row: HBoxContainer
var _cards_ready: Array[bool] = [false, false, false]   # a card can be picked once it's face up
var _cards_picking := false
var _cards_choices: Array = []   # (v427: the blessings on the cards, for the badge that flies to the tray)
var _cards_tweens: Array = []
const CARD_SIZE := Vector2(160, 368)
const CARD_GAP := 10
var _cards_have_row: HFlowContainer
var _reroll_button: Button
## Doors (doors.gd): two to pick from after a blessing.
var _doors_box: Control
var _door_buttons: Array[Button] = []
var _door_arches: Array[DoorArch] = []
var _doors_next: Label
var _doors_title: Label   # (v616: the boss's name before a boss)
var _doors_clock: Label     # in a race: the race clock, as on the blessing cards
var _doors_age := 0.0
var _special: SpecialButton
var _dash_button: DashButton
var _quit_button: Button
var _rate_button: Button   # v220: hidden in the tutorial
## Version 221 (v219 review): the pause menu shows RESUME, Music, Sounds, MORE SETTINGS and
## Quit; MORE SETTINGS opens the rest in place (the title's Settings always shows them all).
var _pause_more := false
var _pause_rows: Array[Control] = []
var _pause_col: VBoxContainer   # (v692: the wide layout below)
var _pause_card: Control
var _pause_sc: VBoxContainer
var _pause_pairs: Array = []    # [music/sounds, shake/flashes, vibration/colour-blind, left hand/buttons, reports/reminders, dark rooms/calm]
var _pause_wide := false
var _pause_act: HBoxContainer   # (v692: RESUME and QUIT RUN side by side on a wide phone)
var _more_button: Button
var _quit_armed := false
var _pause_title: Label
const PAUSE_VEIL := Color(0.02, 0.015, 0.06, 0.5)   # v374: over a paused room (was black at 0.7 and a purple wash)
const PAUSE_SOLID := Color(0.03, 0.025, 0.06, 0.985)
var _pause_run: Control       # v374: the run card (hero, place, room, coins, blessings)
var _pause_hero: Label
var _pause_where: Label
var _pause_room: Label
var _pause_coins: Label
var _pause_score: Label
var _pause_bless_head: Label
var _pause_bless: HFlowContainer
var _pause_hp: Label
var _pause_hp_fill: Control
var _room_text := ""          # "Room 3 / 5" or "Boss room", as the top bar counts it
var _hud_before_pause := true
var _pause_head: Label   # SETTINGS over the switches' card (hidden on the title's Settings)
var _resume_button: Button
var _settings_back: Button
## The pause menu opened from the title screen as Settings: BACK instead of RESUME, no Quit run.
var _settings_only := false
var _title_box: Control
var _title_logo: TextureRect
var _title_best: Label
## Gold lines under the best score: the Daily streak, today's coin bonus, the next goal.
var _title_goal: Label
var _title_band: TextureRect   # v597: the dark band behind the NEXT and name lines
var _end_box: Control
var _end_col: VBoxContainer
var _pause_build: Label
var _end_title: Label
var _end_stats: Label
## A gold line under the stats: the next goal after a death, the streak after the Daily.
var _end_goal: Label
var _pause_box: Control
var _pause_button: Button
var _score_shown := -1
var _danger: TextureRect
## The dark edge shade round the screen. Low graphics goes without it (v398): it is a
## see-through layer over every pixel of the screen, every frame.
var _vignette: TextureRect
var _edge_shade: Control   # (v633: Low's painted edge shade)
var _beat_phase := 0.0
var _hint: Label
var _hand: HandHint
var _end_tap: Label
var _boss_name: Label
var _boss_flash: ColorRect
var _phase_box: Control
var _phase_title: Label
var _phase_sub: Label
var _phase_tw: Tween
var _cards_age := 0.0
var _fade: ColorRect
var _wipe: ColorRect   # (v605: the door hand-off's light and chain wipe)
var _coin_label: Label
var _coins_box: Control
var _title_coins: Label
var _armory_box: Control
var _armory_coins: Label
var _armory_rows: VBoxContainer
var _curses_was_on: Array = []   # (v626: the Curses on at the last showing, for the altar's flare)
var _shop_title: Label
var _shop_sub: Label
## The Armory's two tabs: UPGRADES and the VAULT (new blessings), and the rows last shown.
var _armory_tabs: Control
var _shop_front: ShopFront   # (v630: the shop window over the Armory's tabs, with the day's featured look alive in it)
var _armory_col: VBoxContainer   # (v676: the Armory's own wide layout)
var _armory_frame: Control
var _armory_split: HBoxContainer
var _shop_feat := {}
## Version 225: the cards scroll in a window; the coins sit in a purse by BACK.
var _armory_scroll: ScrollContainer
var _armory_purse: Control
var _armory_fades: Array = []
var _shop_down_at := 0
var _tab_buttons := {}
var _armory_tab := "upgrades"
var _bazaar_tab_badge: Label
var _shop_rows: Array = []
var _shop_coins := 0
var _title_hero: Label
var _copy_button: Button
var _end_buttons: Control
var _end_title_button: Control
var _end_title_btn: Button
var _music_button: Button
var _sounds_button: Button
var _music_on := true
var _sounds_on := true
var _graphics_button: Button
var _graphics_level := 3
var _speed_button: Button
var _shake_button: Button
var _shake_level := 2
var _flashes_button: Button
var _flashes_level := 2
var _calm_button: Button
var _left_button: Button
var _left_on := false
var _size_button: Button
var _size_level := 0
var _dark_button: Button
var _dark_light := false
var _vibration_button: Button
var _vibration_on := true
var _colorblind_button: Button
var _colorblind_on := false
var _text_button: Button
var _text_big := false
var _reports_button: Button
var _fb_box: Control
var _fb_text: TextEdit
var _fb_note: Label
var _fb_send: Button
var _reports_on := false
var _hud_before_end := false
var _stick_start := Vector2.ZERO
## When the stick's touch began (Time.get_ticks_msec()). Real time, not game time: in slow
## motion a slow drag used to count as a quick flick and fire a dash (audit fix 2).
var _stick_start_ms := 0
var _chain_box: Control
## Where the slim chain row sits under the top bar, and how tall it is (version 135).
const TOP_SHADE := 118.0   # v380: how far down the shade behind the top row reaches
const CHAIN_TOP := 52.0   # v358: up in the top bar, beside the coins (v338: 90)
const CHAIN_H := 46.0   # v416: 34 -> 46, a bigger number over a fuse the whole width
const CHAIN_X := 158.0
const CHAIN_W := 216.0
const CHAIN_BOSS_DROP := 64.0   # how far the chain plate drops under the boss bar in a boss fight
## Version 527 (review of 519, fix 3, "a quieter fight screen"): the chain pill shows only
## the chain ("x1.2") over its fuse; the running score ("SCORE 56", three numbers fighting
## the coins and the wave) waits for the end screen.
const CHAIN_ONLY := true
const CHAIN_PILL_W := 96.0
const CHAIN_REST := Color(0.62, 0.6, 0.58)   # (766 review fix 6) the chain's number when no chain runs
const CHAIN_NUM_W := 84.0   # v615: the number's part of the plate; the links grow right of it
## Coins, the wave and full health show only when they change, then fade (seconds).
const QUIET_AFTER := 3.0
var _coins_quiet := 0.0
var _chain_slide := 1.0   # (v614: no longer used; the chain stays in its slot)
var _coins_fit := ""
var _wave_quiet := 0.0
var _coins_last := 0   # v392: 200 -> 216, the score on one line
var _chain_label: Label
var _chain_pop := 0.0
var _spine: ChainSpine
var _score_label: Label
var _score_cap: Control   # (v429: the SCORE word, faded with the number under CHAIN BROKEN)
var _chain_pill: Panel   # v392: grows with the score, so no empty end on the pill
var _broken_label: Label
## Version 717 (12-critic review of 708, fix 3, critic E: "one top-centre slot. Wave calls and
## CHAIN BROKEN swap text inside the Chain plate instead of hanging a second plate"): in a
## fight the chain plate is the one place the fight's words go. A wave call or a fight word
## takes the plate for its beat (it widens to fit and the chain steps behind it), then the
## chain comes back. The notice ribbon is kept for boss fights (under the boss bar, where the
## plate steps aside), the Crypt Race and the screens between rooms.
var _slot_lbl: Label
var _slot_banner := false   # the banner showing now is in the plate
var _slot_callout := false  # the callout showing now is in the plate
var _slot_pend := false     # a banner set between rooms, waiting for the fight to say where it goes
var _slot_col := Color.WHITE
var _slot_a := 0.0          # how much of the plate the words have now
var _slot_w := 0.0          # the plate's width for those words
var _chain_vis := 0.0       # the chain's own share of the plate (it was the plate's alpha)
const SLOT_WORDS := false   # (766 review fix 6: fight words no longer take the chain plate, see _slot_ok)
const SLOT_LEFT := 60.0     # (the plate may slide left to here for long words: the portrait ends at 56)
const SLOT_RIGHT := 88.0    # (and never reaches under the pause button)
var _broken_time := 0.0
var _top_shade: TextureRect
var _tip: Label
var _tip_time := 0.0
var _tip_tag: Label
var _tip_pic: TextureRect
var _tip_sb: StyleBoxFlat
var _tip_delay := 0.0
var _shown_score := 0.0
var _end_score: Label
var _end_best: Label
var _end_target := 0
var _end_count := -1.0
var _end_best_value := 0
## Version 280: the Free Dive's score is no best, so its end screen shows no "Best" line.
var end_hide_best := false
## Round-6 next fix 2b ("the first death screen has 7 things to press"): set before
## show_end for a player's first few runs. HEROES, ARMORY and TITLE get smaller, so TRY AGAIN
## and the one tip lead; nothing is taken away.
var end_quiet := false
var _end_heroes_btn: Button
var _end_armory_btn: Button
## Version 122: the run's numbers fill in one line at a time after the score, each counting
## up with ticks and a little buzz, the way Archero and Brawl Stars hand out rewards.
var _tally: PackedStringArray = []
var _tally_i := -1          # the line counting up now (-1: not started or done)
var _payout: Control         # v446: the win screen's coins flying into the purse (end_payout.gd)
var _tally_t := 0.0
var _tally_wait := false    # waiting for the score to finish counting
## Version 388 (v383 review fix 10): after a boss win the end screen is a reward moment: the
## hero cheering on a pedestal in gold light, the run's numbers in tiles that count up, and
## DESCEND as the one big button (the looks and Bone Drop buttons are small, side by side).
## Game sets `end_hero_def` (the hero as dressed) just before show_end of a win.
var end_hero_def := {}
var _end_hero: HeroStage
var _end_mug: TextureRect
var _end_mug_name: Label
var end_mug := 0   # the Weekly Crypt mug (1 tin, 2 silver, 3 gold) the next show_end hands over
var _end_hero_box: Control
var _end_tiles: HBoxContainer
var _end_tile_vals: Array = []   # [value Label, note Label] per tile
var _end_after: Label   # the lines under the tiles (tips, unlocks)
var _end_prizes: EndPrizes
var _end_bones: BonesBar
var _end_foot: HBoxContainer
var _mastery_wanted := false   # (the bar gives way to a tall shelf of prizes on a short screen)
var _end_extras: HFlowContainer   # SEE NEW LOOKS, OPEN BONE DROP and SHARE, side by side (v389: wraps)
var _tile_of := {}   # tally line index -> tile index (this end screen)
const END_TILES := {"Time": "TIME", "Skeletons destroyed": "SKELETONS", "Coins this run": "COINS", "Coins kept": "COINS KEPT", "Bone Road": "BONES", "Best chain": "BEST CHAIN"}
var _title_heroes: Control
var _title_armory: Control
var _title_lock: Label
var _title_shop_row: Control
var _title_pass_row: Control
var _title_modes_row: Control
var _title_modes_badge: Label
var _title_heroes_badge: Label
var _end_heroes_badge: Label   # the same tag on the end screen's HEROES button
var _title_armory_badge: Label   # UPGRADE: something in the Armory is affordable (version 150)
var _end_armory_badge: Label
var _modes_box: Control
var _records_box: Control
var _records_grid: GridContainer
var _records_note: Label
var _records_heroes: VBoxContainer   # (759 review fix 4) a row per hero: Mastery, best score, deepest floor
var _title_records: Control
var _leaders: LeaderScreen   # version 137: Daily Crypt and best-run leaderboards
var _rw_leaders: Control
var _daily_board: Button
## (773 bug sweep) on a short phone the leaderboard button sits by BACK, not under it
var _daily_board_corner: Button
var _daily_board_on := false
var _title_settings: Control
var _title_drops: Button
var _end_drop: Button
var _end_looks: Button   # SEE 3 NEW LOOKS after a run that reached a Mastery level
var _end_looks_for := {}
var _end_mastery: MasteryBar
var _mastery: MasteryScreen
var _style: StyleScreen
var _drops: DropScreen
var _event: EventScreen
var _splash: EventArt.Splash   # version 135: an event or chapter beginning
var _title_event: EventArt.Banner
var _shard_box: Control
var _shard_label: Label
var _shard_icon: EventArt.ShardIcon
var _shard_pop := 0.0
var _surge_edge: TextureRect
var frost_edge: TextureRect   # version 243: the Blizzard
var _eclipse_dim: ColorRect
var _surge_warn := false
var _feats: FeatsScreen
var _form_book: FormBook
var _relics: RelicScreen
var _relic_won: RelicReveal
var _toast: PanelContainer
var _toast_name: Label
var _toast_look: Label
var _toast_tween: Tween
var _title_road: RoadScreen.Bar
var _title_hint: Label
var _title_top: Control   # the words at the top of the title screen
var _title_bottom: Control   # the hero's name and the buttons at the bottom
var _title_gap: Control
var _title_build: Label   # version 520: the build line (7 taps = test phone)
var _build_taps := 0
var _build_tap_ms := 0
var _road: RoadScreen
var _mode_daily_text: Label
var _mode_daily_tag: Label
var _mode_weekly_line: Label
var _mode_weekly_mugs: Array[TextureRect] = []
var _mode_weekly_tag: Label
var _mode_rush_line: Label
var _mode_rush_tag: Label
var _mode_curses_tag: Label
var _mode_race_line: Label
var _mode_race_tag: Label
## The Crypt Race's screens, and its track on the left of the screen in a race.
var race_screen: RaceScreen
var race_bar: RaceScreen.Bar
var race_surge: SurgeButton   # the Crypt Race's SURGE button, left of the special
var _mode_curses_line: Label
var _modes_tutorial: Button
var _heroes_box: HeroScreen
var _end_offer: Control
var _end_offer_back: Button   # version 280: its words change for the Free Dive
var _end_get_pass: Button   # v218: shows the price
var _pass_card_btn: Control
var _pass_more: Label
var _pass_box: Control
var _pass_buy: Button
var _pass_status: Label
var _pass_restore: Button
var _pass_col: VBoxContainer   # v279: shrunk to fit on short phones
var _pass_hero: HeroStage      # v618: on a tall phone, your hero in the Crypt King set heads the screen
var _pass_head: HBoxContainer  # v728: your hero beside the CRYPT PASS title, on every phone
var _pass_tag: PanelContainer  # v728: the sticker on UNLOCK (SAVE 40% / ONE-TIME)
var _pass_tag_label: Label
var _pass_boss_imgs: Array[TextureRect] = []
var _pass_tile_imgs: Array[TextureRect] = []
var _daily_gaps: Array[Control] = []   # v618: the Daily screen's spare height, shared out
var _pass_deal: PanelContainer   # v279: the Early Access Deal ribbon
var _pass_was: Control   # v279: "Normally $4.99", struck through
var _pass_was_price: Label
var _deal_ribbons: Array[PanelContainer] = []   # v279: every deal ribbon, beating while shown
var _deal_tick := 0.0
var _title_pass_badge: Label   # v279: "40% OFF · 13 DAYS LEFT" on the title's CRYPT PASS
var _end_pass_badge: Label
var _end_deal: PanelContainer   # v279: the deal over the end-of-free-game offer
var _shop_curses := false
var _title_free: Label
var _title_play: Button
var _title_play_floor: Label   # (round-2 review) "FLOOR 3" under PLAY's word
var _title_daily: DailyTile   # (round-2 review fix 3) today's Daily, one tap from the lobby
var _title_daily_tag: Label
var _title_start: Button   # version 309
var _title_quick: Button   # version 310
var _title_small_row: Control   # version 310: START ON FLOOR and QUICK PLAY side by side (v623: PLAY's row, they on its sides)
var _title_lpad: Control   # v623: holds QUICK PLAY's place when only the start floor shows
var _title_rpad: Control
var _title_lowrow: Array = []   # v623: PASS, HEROES, ARMORY, MODES
## Version 311: TODAY'S GOALS (today.gd), a row on REWARDS and its own screen.
var _rw_today: Button
var _rw_today_sub: Label
var _today_box: Control
var _light_box: Control   # round-6 fix 6: a light event's screen
var _light_title: Label
var _light_when: Label
var _light_story: Label
var _light_rules: VBoxContainer
var _light_count: Label
var _light_bar: ProgressBar
var _light_steps: VBoxContainer
var _light_play: Button
var _light_scroll: ScrollContainer
var _light_view: Control        # (build 975) the picture of an event that has one
var _light_gap: Control
var _light_road: VBoxContainer
var _light_news: VBoxContainer
var _today_rows: VBoxContainer
var _today_chest: Button
var _today_chest_note: Label
var _today_clock: Label
var _end_retry: Button   # version 309
var _title_continue: Control
var _continue_where: Label
var _title_spacer: Control
var _timer_label: Label
var _share_button: Button
var _share_card: ShareCard
var _end_pass: Control
var _end_pass_btn: Button   # (round-2 review) its words carry the price
var _pass_card: Control
var _pass_card_line: Label
var _end_spacer: Control
var _daily_box: Control
var _daily_title: Label
var _daily_theme: Label
var _daily_info: Label
var _daily_meta: Label   # (v719: the hero, floors and score, a label of its own under the day's line)
var _daily_hero: HeroStage   # v396: the day's hero on the Daily screen
var _daily_hero_box: Control
var _daily_sky: Label   # the day's weather
var _daily_sky_icon: BlessingIcon
var _daily_rules: HBoxContainer   # (v657: three rule medallions in a row; was a list of rows)
var _daily_tip: Label   # (v657: the rule tapped last, in words)
var _daily_tip_t := 0.0
var _daily_week: WeekChest.Strip   # (Archero 2 review fix 3: the Week Chest's days)
var _daily_prize: Stall.Plinth   # (v657: today's streak gift on a plinth)
var _daily_status: Label
var _daily_go: Button
var _daily_go_box: VBoxContainer   # (round 3 fix 3) the run button, and the small Pass line under it
var _daily_pass: Button
var _daily_next: Label
var _daily_open := false
var _daily_col: VBoxContainer   # (v676: the Daily's own wide layout)
var _daily_pair: HBoxContainer
var _daily_left: VBoxContainer
var _daily_right: VBoxContainer
var _daily_top: HBoxContainer
var _daily_words: VBoxContainer
const DAILY_HERO_WIDE := 256.0    # (v721: the day's hero in its gate on a wide phone; 176 on a tall one)
const DAILY_WORDS_WIDE := 280.0   # (v721: the words under it; were 226, four lines)
const DAILY_MEDAL_WIDE := 112.0   # (v721: a rule medal beside them; was 132)
var _daily_prize_row: HBoxContainer
var _pass_tiles: Array[Label] = []
var _pass_dev: Label
var _pass_back: Button
var _pass_dive: Button   # version 280
var _end_loop: Control
var _loop_deeper_button: Button
var _loop_bank_button: Button
var _omen_box: Control
var _ask_box: Control
var _rem_box: Control
var _lost_box: Control   # version 213: "Crypt Pass not found"
var _rem_text: Label
var _reminders_button: Button
var _reminders_on := false
var _omen_info: Label
var _omen_rows: VBoxContainer
var _omen_have: Label
var _callout: Label
var _callout_time := 0.0
# Version 694 (12-critic review of 686, fix 2, "a quiet HUD"): the calls and the room's caption
# on one forged ribbon that drops from the top bar and is drawn back up (NoticeRibbon).
var _callout_rib: NoticeRibbon
var _banner_rib: NoticeRibbon
var _callout_age := 0.0
var _banner_age := 0.0
var _rib_cx := -1.0   # where the ribbon's middle is now (it steps aside from the hero)
# (v694) the blessings held, a small row of badges under the coins
var _bless_row: HBoxContainer
var _bless_sig := ""
var _bless_new := ""
var _boss_card: Control
## Jan 2 2027 (review of 1002, fix 6): the boss's own face on its entrance card (it was a text strip).
var _boss_face: BossBadge
var _boss_card_title: Label
var _boss_card_sub: Label
var _flash: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build_danger()
	_build_hud()
	_stick = Joystick.new()
	_stick.radius = STICK_RADIUS
	_stick.visible = false
	add_child(_stick)
	_build_cards()
	_build_doors()
	_form = FormReveal.new()   # (build 960: over the cards and doors, under the pause menu)
	add_child(_form)
	_form.done.connect(func(): form_done.emit())
	_build_title()
	_build_rewards()
	_build_end()
	_build_pause()
	_build_feedback()
	_build_modes()
	_build_records()
	_build_today()
	_build_light()
	_build_armory()
	_build_heroes()
	_event = EventScreen.new()
	add_child(_event)
	_event.run_pressed.connect(func(): event_run.emit())
	_event.hunt_pressed.connect(func(t: int): event_hunt.emit(t))
	_event.claim.connect(func(i: int): event_claim.emit(i))
	_event.pass_pressed.connect(func(): pass_pressed.emit())
	_event.caskets_pressed.connect(func(): event_caskets.emit())
	_event.closed.connect(func(): event_closed.emit())
	_splash = EventArt.Splash.new()
	add_child(_splash)
	_splash.enter.connect(func():
		_splash.visible = false
		event_pressed.emit())
	_splash.later.connect(func():
		Sfx.play("click")
		_splash.visible = false)
	_splash.hunt.connect(func():
		_splash.visible = false
		event_hunt.emit(maxi(1, Events.tiers_open(Game._load_save()))))
	_drops = DropScreen.new()
	add_child(_drops)
	_drops.closed.connect(func():
		drops_closed.emit()
		if _light_after:   # (back to the light event it was claimed on: reveal_light)
			_light_after = false
			refresh_light()
			_light_box.visible = true)
	_drops.wear.connect(func(id: String, slot: String, key: String): found_wear.emit(id, slot, key))
	_drops.buy_look.connect(func(slot: String, key: String): bazaar_buy.emit(slot, key))
	_road = RoadScreen.new()
	add_child(_road)
	_road.claim.connect(func(i: int): road_claim.emit(i))
	_road.claim_all.connect(func(): road_claim_all.emit())
	_road.closed.connect(func(): road_closed.emit())
	race_screen = RaceScreen.new()
	add_child(race_screen)
	race_screen.race_pressed.connect(func(): race_find.emit())
	race_screen.go.connect(func(): race_go.emit())
	race_screen.again.connect(func(): race_again.emit())
	race_screen.claim.connect(func(i: int): race_claim.emit(i))
	race_screen.to_title.connect(func(): race_to_title.emit())
	race_screen.closed.connect(func(): show_modes(true))
	_mastery = MasteryScreen.new()
	add_child(_mastery)
	_mastery.style.connect(func(id: String): style_pressed.emit(id))
	_mastery.see_new.connect(func(id: String, lv: int): see_looks.emit(id, lv))
	_mastery.train.connect(func(id: String): mastery_train.emit(id))
	_style = StyleScreen.new()
	add_child(_style)
	_style.wear.connect(func(id: String, slot: String, key: String): style_wear.emit(id, slot, key))
	_style.get_pass.connect(func(): pass_pressed.emit())
	_style.feats.connect(func(): feats_pressed.emit())
	_feats = FeatsScreen.new()
	add_child(_feats)
	_form_book = FormBook.new()
	add_child(_form_book)
	_relics = RelicScreen.new()
	add_child(_relics)
	_relics.picked.connect(func(id: String): relic_picked.emit(id))
	_relic_won = RelicReveal.new()
	add_child(_relic_won)
	_relic_won.chosen.connect(func(go: bool): relic_chosen.emit(go))
	# Back on the Style screen after the Feats screen: its button no longer says NEW!.
	_feats.closed.connect(func():
		if _style.visible:
			_style.refresh_feats_button()
		refresh_rewards())
	_style.closed.connect(func():
		# The Heroes screen's pedestal draws again once the Style screen is gone.
		if _heroes_box.visible:
			_heroes_box._stage.set_active(true)
		style_closed.emit(_style.hero_id()))
	_build_daily()
	_leaders = LeaderScreen.new()
	add_child(_leaders)
	_build_omens()
	_build_reports_ask()
	_build_reminders_ask()
	_build_pass_lost()
	_build_pass()
	_build_boss_card()
	_build_phase_banner()
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Big hits flash the edges of the screen, not the middle, so the hero never vanishes
	# in a white wash.
	var fsh := Shader.new()
	fsh.code = """
shader_type canvas_item;
void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	COLOR.a *= mix(0.2, 1.0, smoothstep(0.35, 1.15, r));
}
"""
	var fm := ShaderMaterial.new()
	fm.shader = fsh
	_flash.material = fm
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	# (Dec 9, review of 759 fix 2: "Sir Bram's special fogs the HP bar and pause button
	# pale pink": the flash, strongest at the screen's edges, lights the world under the
	# fight HUD, never the HUD itself)
	if _safe != null and _safe.get_parent() == self:
		move_child(_flash, _safe.get_index())
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.z_index = 3   # (v437: over the coin count, z 2, which floated alone on the black between rooms)
	add_child(_fade)
	# Version 605 (12-critic review of 598, fix 7: "the door is a menu, then a black cut"):
	# the chosen door's light floods the screen, and the next room opens under a chain that
	# is drawn up across it.
	_wipe = ColorRect.new()
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe.z_index = 3
	var wsh := Shader.new()
	wsh.code = WIPE_CODE
	var wm := ShaderMaterial.new()
	wm.shader = wsh
	_wipe.material = wm
	_wipe.visible = false
	add_child(_wipe)
	get_viewport().size_changed.connect(_apply_safe_area)
	get_viewport().size_changed.connect(func() -> void: _reshape.call_deferred())
	_apply_safe_area()


## (Dec 23 2026: a Fold closed inside Settings, Rewards, the Curses or the Crypt Pass kept the
## wide page: its right side, the UNLOCK button too, ran off the narrow screen) Screens laid out
## for the phone's shape as they open are laid out again when the shape changes under them.
func _reshape() -> void:
	if not is_inside_tree():
		return
	if _pause_box.visible:
		_show_pause_rows()
		_clear_build_line()
	if _pass_box.visible:
		_fit_pass()
	if _rewards_box.visible:
		_fit_rewards_tall()
	if _explain != null and _explain.visible:
		_fit_explain()
	if _doors_box.visible and not _doors_shown.is_empty():
		show_doors(_doors_shown[0], _doors_shown[1], true)
	if _armory_box.visible:
		# (first no wider than any phone, so the window they stand in can take its new width)
		var grids: Array = [_curse_grid, _badges].filter(func(g) -> bool: return is_instance_valid(g) and g.is_inside_tree())
		for g: GridContainer in grids:
			g.columns = 2
		if _badges in grids:
			_size_badges(_badges, 0.0)   # (grown to fill the other shape: measured afresh)
		if not grids.is_empty():
			for i in 2:
				await get_tree().process_frame
			_fit_curse_grid()
			_fit_badge_grid()
			_fit_badges(_badges)


# ---------------------------------------------------------------- building

## The smallest text size (version 148, accessibility review item 2): 16 game px is about
## 12 sp on a phone, Android's smallest size for reading text. 14-15 px lines were ~10-11 sp.
const MIN_TEXT := 16


## Version 617 (12-critic review of 609, fix 2, the copy pass: "orphan words, burns / away.",
## "coins." alone on its second line): narrows a wrapping label, at most `max_w` wide, to the
## width that splits its words into even lines, so no line is left with one word. Returns the
## width it chose (the label's minimum width is set to it).
static func balance(l: Label, max_w: float, least := 0.0) -> float:
	var font := l.label_settings.font if l.label_settings and l.label_settings.font else l.get_theme_font("font")
	var fs := l.label_settings.font_size if l.label_settings else l.get_theme_font_size("font_size")
	var sb := l.get_theme_stylebox("normal")
	var pad := sb.get_minimum_size().x if sb else 0.0
	var inner := max_w - pad
	var tp := TextParagraph.new()
	tp.add_string(l.text, font, fs)
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	tp.width = inner
	var n := tp.get_line_count()
	var w := inner
	if n >= 2 and not l.text.contains("\n"):
		# the narrowest width that still keeps n lines: an even split
		var lo := inner * 0.4
		var hi := inner
		for k in 9:
			var mid := (lo + hi) * 0.5
			tp.width = mid
			if tp.get_line_count() > n:
				lo = mid
			else:
				hi = mid
		w = minf(inner, hi + 2.0)
	elif n <= 1:
		w = minf(inner, font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0)
	var out := maxf(least, w + pad)
	l.custom_minimum_size.x = out
	return out


## Version 617 (the copy pass): for a wrapping label whose width its card decides. When its
## words wrap to two lines with one word left alone on the second, the break moves earlier so
## the two lines come out even ("Skeletons never drop / hearts" -> "Skeletons never / drop
## hearts"). Follows the label's size and any new words given to it.
static func even(l: Label) -> Label:
	l.set_meta("even_src", l.text)
	l.resized.connect(func(): _even_now(l))
	return l


static func _even_now(l: Label) -> void:
	if not is_instance_valid(l) or l.size.x < 20.0:
		return
	if l.text != str(l.get_meta("even_out", "")):
		l.set_meta("even_src", l.text)   # new words since the last split
	var src := str(l.get_meta("even_src", l.text))
	var font := l.label_settings.font if l.label_settings and l.label_settings.font else l.get_theme_font("font")
	var fs := l.label_settings.font_size if l.label_settings else l.get_theme_font_size("font_size")
	var tp := TextParagraph.new()
	tp.add_string(src, font, fs)
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	tp.width = l.size.x
	var out := src
	if tp.get_line_count() == 2 and not src.contains("\n"):
		var rg := tp.get_line_range(1)
		if src.substr(rg.x).strip_edges().split(" ", false).size() == 1:
			var lo := l.size.x * 0.4
			var hi := l.size.x
			for k in 9:
				var mid := (lo + hi) * 0.5
				tp.width = mid
				if tp.get_line_count() > 2:
					lo = mid
				else:
					hi = mid
			tp.width = hi
			var cut := tp.get_line_range(0).y
			out = src.substr(0, cut).strip_edges() + "\n" + src.substr(cut).strip_edges()
	l.set_meta("even_out", out)
	if l.text != out:
		l.text = out


## 745 review fix 3 ("Phantom Hor..." on the Bazaar's offer, the item you pay for): a
## one-line name shrinks to fit its box (down to MIN_TEXT) instead of being cut, on every
## phone shape, whenever the box changes size.
static func shrink_fit(l: Label) -> void:
	if not l.has_meta("fit_top"):
		l.set_meta("fit_top", l.label_settings.font_size)
		l.resized.connect(refit.bind(l))
	refit.call_deferred(l)


## Shrinks `l` (set up by shrink_fit) to its box again: call after changing its text.
static func refit(l: Label) -> void:
	if not is_instance_valid(l) or l.size.x < 20.0 or not l.has_meta("fit_top"):
		return
	var f: Font = l.label_settings.font if l.label_settings.font else ThemeDB.fallback_font
	var fs := int(l.get_meta("fit_top"))
	while fs > MIN_TEXT and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + l.label_settings.outline_size > l.size.x:
		fs -= 1
	if l.label_settings.font_size != fs:
		l.label_settings.font_size = fs


static func label(text: String, size: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	size = maxi(size, MIN_TEXT)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := LabelSettings.new()
	s.font_size = size
	s.font_color = col
	s.outline_size = maxi(4, size / 8)
	s.outline_color = Color(0, 0, 0, 0.85)
	if size >= 26:
		chunky(s)   # titles and big numbers: the cartoon font with a thick edge and a drop shadow
	l.label_settings = s
	return l


## Big text in the chunky look: the cartoon font, a thick dark edge and a soft drop shadow.
static func chunky(s: LabelSettings) -> void:
	s.font = UI_FONT
	s.outline_size = maxi(6, s.font_size / 5)
	s.outline_color = INK
	s.shadow_size = s.outline_size
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_offset = Vector2(0, maxf(2.0, s.font_size / 11.0))


## Behind a full-screen menu (solid, `r.color.a` over 0.93): the lit crypt wall, in
## `theme`'s light (MenuBackdrop, version 130). Behind a see-through one (pause, the end of a
## run, cards and doors over the room): a deep blue-purple glow, so the room still shows.
## Version 159: the glow takes the moment's mood: "crypt" blue-purple, "death" a deep blood
## red from the top (YOU DIED), "victory" warm gold. Three tiny cached textures, no shader.
static var _glow_tex := {}
const GLOWS := {
	"crypt": [Color(0.22, 0.16, 0.4), Color(0.05, 0.035, 0.11)],
	"death": [Color(0.27, 0.045, 0.08), Color(0.04, 0.012, 0.035)],
	"victory": [Color(0.42, 0.28, 0.1), Color(0.07, 0.04, 0.06)],
}

static func glow_texture(mood: String) -> GradientTexture2D:
	if not GLOWS.has(mood):
		mood = "crypt"
	if not _glow_tex.has(mood):
		var g := Gradient.new()
		g.set_color(0, GLOWS[mood][0])
		g.set_color(1, GLOWS[mood][1])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.28 if mood == "crypt" else 0.12)
		t.fill_to = Vector2(1.15, 1.0)
		t.width = 128
		t.height = 256
		_glow_tex[mood] = t
	return _glow_tex[mood]


## Swaps the mood of a see-through overlay's glow (see backdrop).
static func set_glow(r: ColorRect, mood: String) -> void:
	var t := r.get_node_or_null("Glow") as TextureRect
	if t:
		t.texture = glow_texture(mood)


static func backdrop(r: ColorRect, theme := "crypt") -> void:
	if r.color.a > 0.93:
		MenuBackdrop.add_to(r, theme)
		return
	var t := TextureRect.new()
	t.name = "Glow"
	t.texture = glow_texture("crypt")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate.a = r.color.a
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.add_child(t)


## A soft dark panel behind teaching text, so it reads on any floor.
## Version 360 (review of 357, fix 3): tips are a designed card, not a black box: deep
## violet with a warm gold edge and a soft shadow, a little name tag on top (Hud.tip).
static func _tip_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.08, 0.22, 0.94)
	sb.set_corner_radius_all(18)
	sb.border_color = Color(0.98, 0.78, 0.42, 0.95)
	sb.set_border_width_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 9
	return sb


static func _text_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.01, 0.04, 0.62)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


## The logo picture's size on screen.
static func logo_size() -> Vector2:
	return Vector2(LOGO_WIDTH, LOGO_WIDTH * LOGO.get_height() / LOGO.get_width())


## The logo picture, at its size on screen.
static func logo_rect() -> TextureRect:
	var r := TextureRect.new()
	r.texture = LOGO
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = logo_size()
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func title_logo() -> Control:
	return _title_logo


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func overlay(dim: Color, theme := "crypt") -> ColorRect:
	var r := ColorRect.new()
	r.color = dim
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	r.visible = false
	if dim.a > 0.69:   # (not 0.7: colours are stored as 32-bit floats)
		backdrop(r, theme)
		# First 30 seconds polish (Dec 16 2026): a full screen (menus, pause, the door
		# choice) fades in over 0.16 s instead of cutting in, and a menu screen opening or
		# closing whooshes softly.
		var menu := dim.a > 0.9
		r.visibility_changed.connect(func():
			if menu:
				_whoosh(r.visible)
			if r.visible and r.is_inside_tree():   # (a card shown before it is added fades as it is added)
				# (the fade starts a frame later: the frame that builds the screen can be long
				# on a phone, and it would use up the whole fade at once)
				r.modulate.a = 0.0
				await r.get_tree().process_frame
				if not is_instance_valid(r) or not r.visible:
					return
				var tw := r.create_tween()
				tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.set_ignore_time_scale(true)
				tw.tween_property(r, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
	return r


static var _whoosh_at := -10.0


## A menu screen opening (higher) or closing (lower); several at once sound as one.
static func _whoosh(opening: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _whoosh_at < 0.3 or Warmup.busy:
		return
	_whoosh_at = now
	Sfx.play("whoosh", 0.8, 1.12 if opening else 0.88)


## The buttons that start a run: their tap is the heavier "play".
const TAP_HEAVY := ["PLAY", "TRY AGAIN", "CONTINUE", "START", "PLAY AGAIN", "RACE", "GO", "FIGHT"]


static func button(text: String, size := 28, bg := Color(0.16, 0.12, 0.2, 0.95), border := Color(1, 0.8, 0.45, 0.6)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	# First 30 seconds polish (Dec 16 2026): every button answers the touch itself with a
	# chunky tap (PLAY and the other ways into a run with a heavier clank), the moment the
	# finger lands, not only the screens that remembered to play one on release.
	b.button_down.connect(func(): Sfx.play("play" if b.text.strip_edges().to_upper() in TAP_HEAVY else "click"))
	b.custom_minimum_size = Vector2(300, 74)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color(1, 0.93, 0.8))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_hover_color", Color(1, 0.93, 0.8))
	var role := _role_for(text, bg, border)
	if role != "":
		# A chunky cartoon button: bright face, dark edge and lip, white outlined letters.
		b.add_theme_font_override("font", UI_FONT)
		b.add_theme_font_size_override("font_size", size + 2)
		b.add_theme_constant_override("outline_size", maxi(6, size / 4))
		b.add_theme_color_override("font_outline_color", INK)
		for c in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color.WHITE)
		b.add_theme_color_override("font_disabled_color", Color(0.8, 0.8, 0.85))
		paint(b, role)
		squash(b)
		return b
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(14)
	normal.set_border_width_all(2)
	normal.border_color = border
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.lightened(0.2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", normal)
	return b


## Which colour job a button has, from the colours the screen asked for (rows and cards
## with their own content, "" or several lines on a dark box, keep their flat look).
static func _role_for(text: String, bg: Color, border: Color) -> String:
	if text == "" or ("\n" in text and bg.v < 0.25):
		return ""
	if bg.g > bg.r and bg.g > bg.b and bg.s > 0.3:
		return "green"
	if bg.r >= 0.28 and bg.b < 0.15 and bg.g >= 0.5 * bg.r:
		return "gold"
	if bg.r >= 0.3 and bg.g < 0.5 * bg.r:
		return "green"   # PLAY, TRY AGAIN, RESUME: the main way on
	if bg.b > bg.r and bg.r > bg.g and bg.s > 0.45:
		return "purple"
	if bg.v < 0.13 and border.v < 0.7:
		return "slate"
	return "blue"


## Gives button `b` the chunky look in colour `role` (see ROLES); used again to recolour
## tabs and the hero screen's action button.
static func paint(b: Button, role: String) -> void:
	var face: Color = ROLES[role][0]
	var edge: Color = ROLES[role][1]
	var normal := PlateBox.make(face, edge)
	var pressed := normal.pressed_one()
	var off := normal.off_one()
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # (its plate is drawn far smaller than its picture)


## A quick squash when pressed and a bounce back on release.
static func squash(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func():
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2(0.95, 0.93), 0.06))
	b.button_up.connect(func():
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))


## A chunky round button drawn on `c` (the DASH and special buttons): a darker lip under a
## coloured face, an ink edge and a shine on top. `lit` false draws it dark and quiet.
## (`c`: a CanvasItem or, round-6 fix 5, a ShapeBatch so the button is one draw.)
static func draw_round_button(c: Variant, centre: Vector2, r: float, face: Color, lit: bool) -> void:
	var f := face if lit else Color(0.16, 0.13, 0.22, 0.85)
	var lip := f.darkened(0.45)
	lip.a = f.a
	c.draw_circle(centre + Vector2(0, 5), r + 3.0, Color(0, 0, 0, 0.3))   # shadow
	c.draw_circle(centre + Vector2(0, 4), r, lip)
	c.draw_circle(centre, r, f)
	# The shine: a soft lighter cap on the top half of the face.
	var cap := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		cap.append(centre + Vector2(cos(a) * r * 0.8, sin(a) * r * 0.72 - r * 0.02))
	c.draw_colored_polygon(cap, Color(1, 1, 1, 0.16 if lit else 0.06))
	# Version 614 (review of 609, fix 2: one frame family): a bone rim inside an iron collar
	# with four bone rivets, as on the health bar, the boss plate and pause.
	c.draw_arc(centre + Vector2(0, 4), r, 0.15, PI - 0.15, 32, HudKit.IRON_LIP, 3.5, true)
	c.draw_arc(centre, r + 3.5, 0.0, TAU, 56, Color(HudKit.IRON.r, HudKit.IRON.g, HudKit.IRON.b, 0.95), 6.0, true)
	c.draw_arc(centre, r + 0.5, 0.0, TAU, 56, HudKit.BONE if lit else HudKit.BONE_SHADE, 2.6, true)
	c.draw_arc(centre, r + 6.8, 0.0, TAU, 56, Color(0, 0, 0, 0.45), 1.5, true)
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * k
		HudKit.rivet(c, centre + Vector2(cos(a), sin(a)) * (r + 3.5), 2.2)


## A little gold coin drawn with a rounded box.
static func coin_icon(size: float) -> Control:
	var p := Control.new()
	p.custom_minimum_size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func(): draw_coin(p, p.size * 0.5, minf(p.size.x, p.size.y) * 0.5))
	return p


## The game's gold coin (Dec 24 2026: a struck coin with the skull on it, as in the chests and on
## the goals; it was a yellow button with a ring), on an ink edge so it reads on any wall.
static var _coin_pic: Texture2D

static func draw_coin(c: CanvasItem, centre: Vector2, r: float) -> void:
	if _coin_pic == null:
		_coin_pic = load("res://art/ui/prizes/coin.webp")
	RenderingServer.canvas_item_set_default_texture_filter(c.get_canvas_item(), RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	c.draw_circle(centre + Vector2(0, r * 0.12), r, Color(0, 0, 0, 0.35))
	c.draw_circle(centre, r, INK)
	var h := r * 0.97
	c.draw_texture_rect(_coin_pic, Rect2(centre - Vector2(h, h), Vector2(h, h) * 2.0), false, Color(1.5, 1.28, 0.9))


## A coin icon with a number next to it.
## A small "Privacy policy" button that opens the policy page in the browser.
static func privacy_button(text_size := 18) -> Button:
	var b := button("Privacy policy", text_size, Color(0.08, 0.07, 0.1, 0.85), Color(0.6, 0.55, 0.6, 0.4))
	b.add_theme_color_override("font_color", Color(0.75, 0.72, 0.78))
	b.custom_minimum_size = Vector2(200, 64)
	b.pressed.connect(func(): OS.shell_open(Game.PRIVACY_URL))
	return b


static func coin_row(text_size: int, parent: Control, centered := false) -> Label:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	if centered:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	var icon := coin_icon(text_size * 0.9)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var l := label("0", text_size, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(l)
	return l


## A chunky bar (the hero's health, a boss's health): a dark rounded trough with an ink
## edge, a glossy fill with a darker lip under it. Returns the fill; its anchor_right is
## how full the bar is.
func _bar(parent: Control, fill_col: Color, notches := 0) -> Control:
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Version 614 (review of 609, fix 2: "a flat red strip"): the bar is an iron plate with a
	# bone rim (HudKit), like every other piece of the fight's HUD.
	var fb := HudKit.plate_box(10, 0.94, 3)
	frame.add_theme_stylebox_override("panel", fb)
	parent.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var trough := Control.new()
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.clip_contents = true
	frame.add_child(trough)
	trough.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trough.offset_left = 4
	trough.offset_top = 4
	trough.offset_right = -4
	trough.offset_bottom = -4
	var fill := Panel.new()
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill_col
	sb.border_color = fill_col.darkened(0.35)
	sb.border_width_bottom = 4   # the darker lip
	sb.set_corner_radius_all(6)
	fill.add_theme_stylebox_override("panel", sb)
	trough.add_child(fill)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shine := ColorRect.new()
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.color = Color(1, 1, 1, 0.22)
	fill.add_child(shine)
	shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shine.offset_left = 4
	shine.offset_right = -4
	shine.offset_top = 2
	shine.offset_bottom = 5
	# (v614: notches cut across the fill, so a quarter of health reads at a glance)
	for i in range(1, notches):
		var cut := ColorRect.new()
		cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cut.color = Color(HudKit.IRON_LIP.r, HudKit.IRON_LIP.g, HudKit.IRON_LIP.b, 0.7)
		cut.anchor_left = float(i) / notches
		cut.anchor_right = cut.anchor_left
		cut.anchor_bottom = 1.0
		cut.offset_left = -1.5
		cut.offset_right = 1.5
		cut.offset_top = 2.0
		cut.offset_bottom = -2.0
		trough.add_child(cut)
	return fill


func _build_hud() -> void:
	add_child(EdgeMarkers.new())
	add_child(HeroBehindMark.new())   # v424 (re-review of v420, fix 3)
	_safe = MarginContainer.new()
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_safe)
	add_child(_safe)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(root)
	# Version 380 (visual review of 375, fix 5): a soft dark shade behind the top row, so
	# health, coins, chain, score and the room's name read as one bar instead of stickers
	# over whatever walks under them. It reaches up past the top (the notch strip).
	var shade := TextureRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.01, 0.05, 0.62))
	grad.set_color(1, Color(0.02, 0.01, 0.05, 0.0))
	grad.add_point(0.55, Color(0.02, 0.01, 0.05, 0.4))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.offset_top = -80
	shade.offset_bottom = TOP_SHADE
	root.add_child(shade)
	_top_shade = shade

	var hp := Control.new()
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Version 338 (visual review fix 3, clean HUD): the bar starts under the hero badge.
	hp.position = Vector2(46, 14)
	hp.size = Vector2(212, 36)
	root.add_child(hp)
	_hp_fill = _bar(hp, Color(0.92, 0.2, 0.24), 4)
	# Version 614 (fix 2): a pale trail behind the fill waits a moment after a hit, then
	# slides down, so a hit shows as a chunk coming off (as on the boss bar).
	_hp_trail = Panel.new()
	_hp_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var htsb := StyleBoxFlat.new()
	htsb.bg_color = Color(1.0, 0.93, 0.85, 0.92)
	htsb.set_corner_radius_all(6)
	_hp_trail.add_theme_stylebox_override("panel", htsb)
	_hp_fill.get_parent().add_child(_hp_trail)
	_hp_fill.get_parent().move_child(_hp_trail, 0)
	_hp_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	HudKit.trim(hp.get_child(0) as Control, 0.0, 0.0, true)
	_hp_label = label("100 / 100", 20)
	chunky(_hp_label.label_settings)
	_hp_label.label_settings.outline_size = 5
	_hp_label.label_settings.shadow_size = 0
	full(_hp_label)
	hp.add_child(_hp_label)
	# The hero's face at the left end of the health bar (hero_badge.gd).
	var badge := HeroBadge.new()
	badge.position = Vector2(6, 5)
	badge.size = Vector2(54, 54)
	root.add_child(badge)

	var coins := Control.new()
	_coins_box = coins
	coins.z_index = 2   # (v404: drawn over the boss plate, which it sits in during a boss fight)
	coins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins.position = Vector2(64, 54)
	coins.size = Vector2(200, 30)
	root.add_child(coins)
	_coin_label = coin_row(24, coins)
	chunky(_coin_label.label_settings)
	_coin_label.label_settings.outline_size = 6

	# Moon Shards earned this run, in an event (events.gd), under the coins.
	_shard_box = HBoxContainer.new()
	_shard_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shard_box.position = Vector2(64, BLESS_Y)   # v358: under the coins (the chain strip sits beside them) (Dec 9: under the plate's row)
	_shard_box.size = Vector2(200, 32)
	(_shard_box as HBoxContainer).add_theme_constant_override("separation", 6)
	_shard_box.visible = false
	root.add_child(_shard_box)
	_shard_icon = EventArt.ShardIcon.new(30.0)
	_shard_icon.glow = 1.0
	_shard_box.add_child(_shard_icon)
	_shard_label = label("0", 24, Color(1.0, 0.78, 0.76), HORIZONTAL_ALIGNMENT_LEFT)
	chunky(_shard_label.label_settings)
	_shard_label.label_settings.outline_size = 6
	_shard_label.label_settings.outline_color = Color(0.25, 0.0, 0.04)
	_shard_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_shard_label.pivot_offset = Vector2(0, 16)
	_shard_box.add_child(_shard_label)

	# Version 694 (12-critic review of 686, fix 2; critic E: "fix the blessing icons as a small
	# row under the health bar"): the blessings held, small badges under the coins, a picked one
	# landing there with a pop as the fight comes back (_tick_bless_row).
	_bless_row = HBoxContainer.new()
	_bless_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bless_row.add_theme_constant_override("separation", 1)
	_bless_row.position = Vector2(BLESS_X, BLESS_Y)
	_bless_row.visible = false
	root.add_child(_bless_row)

	_heroic_crest = label("HARD", 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	chunky(_heroic_crest.label_settings)
	_heroic_crest.label_settings.outline_size = 5
	_heroic_crest.label_settings.outline_color = Color(0.25, 0.14, 0.0)
	_heroic_crest.autowrap_mode = TextServer.AUTOWRAP_OFF
	_heroic_crest.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_heroic_crest.offset_left = -92
	_heroic_crest.offset_right = 0
	_heroic_crest.offset_top = 72
	_heroic_crest.offset_bottom = 94
	_heroic_crest.visible = false
	root.add_child(_heroic_crest)
	_wake_flames = Game.Wakes.Flames.new()   # (Dec 29 2026: how awake the crypt is, crypt_wakes.gd)
	_wake_flames.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_wake_flames.offset_left = -14 - Game.Wakes.Flames.W * Game.Wakes.MOST
	_wake_flames.offset_right = -14
	_wake_flames.offset_top = 72
	_wake_flames.offset_bottom = 94
	root.add_child(_wake_flames)
	_room_label = label("", 24, Color(1, 0.97, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)   # v388: 22 -> 24
	chunky(_room_label.label_settings)
	_room_label.label_settings.outline_size = 6
	_room_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_room_label.offset_left = -284
	_room_label.offset_right = -84
	_room_label.offset_top = 12
	_room_label.offset_bottom = 48
	root.add_child(_room_label)
	race_bar = RaceScreen.Bar.new()
	race_bar.position = Vector2(4, 92)   # v358: under the top bar (the chain strip moved up into it)
	race_bar.visible = false
	root.add_child(race_bar)

	_wave_label = label("", 20, Color(1, 0.62, 0.45), HORIZONTAL_ALIGNMENT_RIGHT)
	chunky(_wave_label.label_settings)
	_wave_label.label_settings.outline_size = 5
	_wave_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_wave_label.offset_left = -284
	_wave_label.offset_right = -84
	_wave_label.offset_top = 44
	_wave_label.offset_bottom = 74
	_wave_label.visible = false
	root.add_child(_wave_label)
	# Version 471 (review of 469, fix 2): a soft dark plate behind the floor and wave words,
	# hugging the words (skeletons walked under them: "WAVE 1/3" across the Page Wraith's face).
	for l: Label in [_room_label, _wave_label]:
		var pl := HudKit.plate_box(10, 0.8, 2)   # (v614, fix 2: the kit's plate)
		pl.shadow_size = 2
		pl.content_margin_left = 14
		pl.content_margin_right = 14
		HudKit.trim(l, 6.0, 2.1)
		l.add_theme_stylebox_override("normal", pl)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		l.offset_left = l.offset_right
	# Version 338: waves as a row of pips under the room name instead of "Wave 2 / 3" words.
	_wave_pips = Control.new()
	_wave_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_pips.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_wave_pips.offset_left = -284
	_wave_pips.offset_right = -84
	_wave_pips.offset_top = 47
	_wave_pips.offset_bottom = 71
	_wave_pips.visible = false
	_wave_pips.draw.connect(_draw_wave_pips)
	root.add_child(_wave_pips)

	# The Hourglass curse's countdown, under the wave counter.
	_timer_label = label("", 20, Color(1, 0.75, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
	_timer_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_timer_label.offset_left = -284
	_timer_label.offset_right = -84
	_timer_label.offset_top = 96   # (v429: under the WAVE word, which it was written over)
	_timer_label.offset_bottom = 124
	_timer_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_timer_label.visible = false
	root.add_child(_timer_label)

	_special = SpecialButton.new()
	_special.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_special.offset_left = -124
	_special.offset_right = -24
	# Version 213 (hardest review fix #7): the buttons sit in the dark strip under the room's
	# near wall, so the hero is never fighting under them (they were at y 820-1040, where the
	# hero stands near the bottom of a room).
	_special.offset_top = -144
	_special.offset_bottom = -44
	root.add_child(_special)
	race_surge = SurgeButton.new()
	race_surge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	race_surge.offset_left = -318
	race_surge.offset_right = -234
	race_surge.offset_top = -136
	race_surge.offset_bottom = -52
	race_surge.visible = false
	root.add_child(race_surge)

	_dash_button = DashButton.new()
	_dash_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_dash_button.offset_left = -224
	_dash_button.offset_right = -144
	_dash_button.offset_top = -134
	_dash_button.offset_bottom = -54
	root.add_child(_dash_button)

	_pause_button = Button.new()
	_pause_button.text = "II"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.add_theme_font_size_override("font_size", 22)
	_pause_button.add_theme_font_override("font", UI_FONT)
	_pause_button.add_theme_constant_override("outline_size", 6)
	_pause_button.add_theme_color_override("font_outline_color", INK)
	# Version 614 (review of 609, fix 2: "pause a grey box"): an iron plate with a bone rim and
	# rivets, bone-white bars, the same family as the health bar and the boss plate.
	for st in ["normal", "hover", "pressed"]:
		var pb := HudKit.plate_box(16, 0.92 if st != "pressed" else 1.0, 3)
		if st == "pressed":
			pb.bg_color = HudKit.IRON_LIP
		pb.content_margin_left = 0
		pb.content_margin_right = 0
		_pause_button.add_theme_stylebox_override(st, pb)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_pause_button.add_theme_color_override(cn, HudKit.BONE)
	_pause_button.add_theme_color_override("font_outline_color", HudKit.IRON_LIP)
	HudKit.trim(_pause_button, 9.0, 2.6)
	squash(_pause_button)
	_pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_button.offset_left = -78   # 64 x 64 (version 147; 60 in version 125, audit #9): a thumb-sized target
	_pause_button.offset_right = -14
	_pause_button.offset_top = 6
	_pause_button.offset_bottom = 70
	_pause_button.mouse_filter = Control.MOUSE_FILTER_IGNORE   # v282: _input takes its presses (any finger)
	_pause_button.pressed.connect(func():
		if Game.state == Game.State.PLAYING:
			Sfx.play("click")
		pause_pressed.emit())
	root.add_child(_pause_button)

	# A tip in the empty space at the bottom of the screen during the first room.
	_hint = label("", 27, Color(1, 0.94, 0.78))
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -210
	_hint.offset_right = 210
	# (Version 211, Tweaks report #3: 48 px lower. At -128 it covered the hero where each
	# run starts, and the special button's name.)
	# (Version 216: DASH and the special sit at y ~1066-1156 and the hero just above them, so
	# the tip goes above the hero.)
	# (Version 360, review of 357 fix 3: down in the tip's place, over the strip past the near
	# wall; at -446 it sat on the hero's head where each run starts. A tip takes its place
	# while one shows.)
	_hint.offset_top = -198
	_hint.offset_bottom = -158
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN   # two lines grow up, never off the bottom
	_hint.label_settings.outline_size = 7
	_hint.add_theme_stylebox_override("normal", _tip_panel())
	_hint.set_script(Pulse)
	_hint.set("low", 0.75)   # a lesson must stay readable at every point of the pulse
	_hint.visible = false
	root.add_child(_hint)
	# Fix 6 of the 80-critic review: the moving hand that shows drag and lift (HandHint),
	# over the floor at the lower left, above the hint, clear of the hero where a run starts.
	_hand = HandHint.new()
	_hand.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hand.offset_left = 8
	_hand.offset_right = 248
	_hand.offset_top = -400
	_hand.offset_bottom = -220
	root.add_child(_hand)

	_boss_box = Control.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_box.offset_left = 30
	_boss_box.offset_right = -96   # (v614: clear of the pause button; was -30)
	_boss_box.offset_top = 60
	_boss_box.offset_bottom = 60 + BOSS_BAR_H   # (v695: one line, was 112 with the name on its own row)
	root.add_child(_boss_box)
	# Version 404 (re-review of v400, fix 4): the name and bar sit on a solid dark plate, so a
	# bright boss or a flash behind never washes the bar out (the Lich's did, mid-fight).
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plsb := HudKit.plate_box(14, 0.92, 2)   # (v614, fix 2: the kit's plate)
	plate.add_theme_stylebox_override("panel", plsb)
	HudKit.trim(plate, 8.0, 2.4)
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	plate.offset_left = -8
	plate.offset_right = 8
	plate.offset_top = -6
	plate.offset_bottom = 6
	_boss_box.add_child(plate)
	# Version 413 (re-review of v410, fix 3): the boss's own badge at the plate's right end,
	# a crowned skull in its colour, so the bar says whose it is at a glance.
	# Version 695 (review of 686, fix 2): a small ring the bar's height, on the plate's end
	# (it was a big face hanging under the bar, the name on a row of its own above).
	_boss_badge = BossBadge.new()
	_boss_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_badge.anchor_left = 1.0
	_boss_badge.anchor_right = 1.0
	_boss_badge.offset_left = -BOSS_FACE - 2.0
	_boss_badge.offset_right = 6.0
	_boss_badge.offset_top = -7.0
	_boss_badge.offset_bottom = BOSS_BAR_H + 5.0
	_boss_box.add_child(_boss_badge)
	var bar_holder := Control.new()
	_boss_bar_holder = bar_holder
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_holder.offset_right = -BOSS_FACE - 8.0
	_boss_box.add_child(bar_holder)
	_boss_fill = _bar(bar_holder, Color(0.75, 0.1, 0.12))
	_boss_trail = Panel.new()
	_boss_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(1.0, 1.0, 0.97, 0.95)   # (v424: a white chunk, plain to see)
	tsb.set_corner_radius_all(6)
	_boss_trail.add_theme_stylebox_override("panel", tsb)
	_boss_fill.get_parent().add_child(_boss_trail)
	_boss_fill.get_parent().move_child(_boss_trail, 0)
	_boss_trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boss_hp = label("", 22, Color(1, 0.98, 0.95))
	chunky(_boss_hp.label_settings)
	_boss_hp.label_settings.outline_size = 7
	_boss_hp.label_settings.outline_color = Color(0.1, 0.02, 0.03)
	_boss_hp.autowrap_mode = TextServer.AUTOWRAP_OFF
	full(_boss_hp)
	_boss_hp.offset_top = -2
	_boss_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT   # (v413: off the middle, where Phase 2's tick runs)
	_boss_hp.offset_right = -10
	# Version 121: a notch at half health shows from the start where Phase 2 begins.
	# Version 431 (re-review of v428, fix 2): only inside the bar now, a dark cut with a pale
	# line in it. The v389 diamond under the bar and the v413 tick ran from the boss's name
	# down past the bar, "a pin through the name".
	# Version 614 (review of 609, fix 2: "chain-link phase notches"): the half mark is a bone
	# chain link across the bar, which snaps open when Phase 2 begins.
	_phase_link = HudKit.PhaseLink.new()
	_phase_link.anchor_left = 0.5
	_phase_link.anchor_right = 0.5
	_phase_link.anchor_bottom = 1.0
	_phase_link.offset_left = -15.0
	_phase_link.offset_right = 15.0
	_phase_link.offset_top = -1.0   # (v617: at -4 its top crossed the boss's name)
	_phase_link.offset_bottom = 1.0
	bar_holder.add_child(_phase_link)
	_armor_strip = HudKit.ArmorStrip.new()
	full(_armor_strip)
	bar_holder.add_child(_armor_strip)
	_boss_flash = ColorRect.new()
	_boss_flash.color = Color(1, 1, 1, 0)
	_boss_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_boss_flash)
	bar_holder.add_child(_boss_flash)
	bar_holder.add_child(_boss_hp)
	# Version 695 (review of 686, fix 2): the boss's name rides inside the bar, at its left end,
	# bone on the boss's colour with a dark edge; the share left stays at the right end.
	_boss_name = label(SkeletonKing.DISPLAY_NAME, 20, HudKit.BONE, HORIZONTAL_ALIGNMENT_LEFT)
	chunky(_boss_name.label_settings)
	_boss_name.label_settings.outline_size = 6
	_boss_name.label_settings.outline_color = Color(0.08, 0.02, 0.03)
	_boss_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_boss_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_boss_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	full(_boss_name)
	_boss_name.offset_left = 12
	_boss_name.offset_top = -1
	_boss_name.offset_right = -64   # (clear of "100%")
	bar_holder.add_child(_boss_name)
	_boss_name.pivot_offset = Vector2(0, BOSS_BAR_H * 0.5)
	bar_holder.resized.connect(_fit_boss_name)
	# Version 424 (fix 4): which phase the fight is in, at the bar's left end (the share left
	# is at its right end).
	# Version 594 (12-critic review of 582, fix 6: "below 22% the PHASE 2 pill hides all the
	# health left, so the bar looks empty at the tensest moment"): the phase word sits on the
	# name row, at its left end, never over the bar.
	_boss_phase = label("PHASE 1", 18, Color(1.0, 0.86, 0.5))
	chunky(_boss_phase.label_settings)
	_boss_phase.label_settings.outline_size = 6
	_boss_phase.label_settings.outline_color = Color(0.1, 0.02, 0.03)
	_boss_phase.autowrap_mode = TextServer.AUTOWRAP_OFF
	_boss_phase.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_boss_phase.offset_left = 4
	_boss_phase.offset_right = 140
	_boss_phase.offset_top = 0
	_boss_phase.offset_bottom = 26
	_boss_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_boss_phase.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_phase)
	# (v695: no name row any more; the phase is two pips on the face's ring, BossBadge.phase)
	_boss_phase.visible = false
	# (Version 380 told a broken chain in a boss fight on a plate hung under the boss bar.
	# Version 695, review of 686 fix 2, critic E: "CHAIN BROKEN x2.0 hanging under the boss
	# bar": it comes on the notice ribbon now, like every other fight word. See chain_broken.)
	_boss_box.visible = false

	# Bone Chain: a spine of six vertebrae across the top with the multiplier beside it, and
	# the run score under them. The cord behind the bones drains until the next kill.
	# Version 135: one slim row (it used to stack three rows down into the room).
	_chain_box = Control.new()
	_chain_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Version 358 (review of 357, fix 2): the strip moved up into the top bar, between the
	# coins and the room's name, at about half its old size, so nothing of it hangs over
	# the far end of the room where skeletons walk in (it sat 180-276 px down the phone).
	_chain_box.position = Vector2(CHAIN_X, CHAIN_TOP)
	_chain_box.size = Vector2(CHAIN_W, CHAIN_H)
	_chain_box.modulate.a = 0.0
	root.add_child(_chain_box)
	var pill := Panel.new()
	_chain_pill = pill
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := HudKit.plate_box(16, 0.86, 2)   # (v614, fix 2: the kit's plate)
	pill.add_theme_stylebox_override("panel", psb)
	pill.position = Vector2(-4, -2)
	pill.size = Vector2(CHAIN_PILL_W, CHAIN_H + 4)
	_chain_box.add_child(pill)
	# Version 695 (12-critic review of 686, fix 2; critic E: "a forged frame, the chain meter
	# fixed into the health bar"): two iron straps rivet the chain plate to the health bar's
	# frame above it, so the two read as one piece of the same iron.
	for sx: float in [10.0, 64.0]:
		var strap := HudKit.Strap.new()
		strap.position = Vector2(sx, -9.0)
		strap.size = Vector2(11.0, 18.0)
		_chain_box.add_child(strap)
	# v392 (review v388 fix 4): the chain is one big number with a fuse bar under it (seven
	# little grey bones read as nothing on a phone), and the score sits on one line,
	# "SCORE 1,234", instead of a tiny word over a small number.
	_spine = ChainSpine.new()
	# Version 615 (review of 609, fix 2): a chain of bone links beside the number, one link
	# per kill, glowing, cooling from its far end as time runs out, snapping when it breaks.
	_spine.links = true
	# (v404, re-review of v400 fix 4: a thicker fuse and a bigger number)
	# Version 416 (re-review of v410, fix 6: "the chain number is the dimmest thing on the top
	# bar"): the fuse runs the whole width of the pill under the number and the score, 12 px
	# thick, and the number is bigger, always in the chain's colour.
	_spine.position = Vector2(CHAIN_NUM_W - 4.0, 0)
	_spine.size = Vector2(ChainSpine.MAX_LINKS * 11.0 + 24.0, CHAIN_H)
	_chain_box.add_child(_spine)
	_chain_label = label("x1.0", 38, ChainSpine.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	chunky(_chain_label.label_settings)   # v386: big chunky number, like the score
	_chain_label.label_settings.outline_size = 8
	_chain_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_chain_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chain_label.position = Vector2(0, 2)   # (v615: centred on the plate; the links stand beside it)
	_chain_label.size = Vector2(84, 42)
	_chain_label.pivot_offset = Vector2(42, 22)
	_chain_box.add_child(_chain_label)
	var divider := ColorRect.new()
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = Color(1, 1, 1, 0.14)
	divider.position = Vector2(85, 4)
	divider.size = Vector2(2, 26)
	divider.visible = false   # (v527: the chain stands alone, see CHAIN_PILL_W)
	_chain_box.add_child(divider)
	var caption := label("SCORE", 13, Color(1.0, 0.85, 0.55, 0.95))
	chunky(caption.label_settings)
	caption.label_settings.outline_size = 3
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.position = Vector2(91, 2)
	caption.size = Vector2(46, 30)
	_chain_box.add_child(caption)
	_score_cap = caption
	_score_label = label("", 21, Color(1.0, 0.97, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
	chunky(_score_label.label_settings)
	_score_label.label_settings.outline_size = 5
	_score_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_score_label.position = Vector2(139, 1)
	_score_label.size = Vector2(CHAIN_W - 141, 32)
	_chain_box.add_child(_score_label)
	# Version 227: chunky and edged like the number it replaces (thin red letters were hard
	# to read over a busy floor).
	_broken_label = label("", 19, Color(1, 0.38, 0.32))
	chunky(_broken_label.label_settings)
	_broken_label.label_settings.outline_size = 6
	_broken_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_broken_label.position = Vector2(0, 0)
	_broken_label.size = Vector2(CHAIN_W, CHAIN_H)
	_broken_label.modulate.a = 0.0
	_chain_box.add_child(_broken_label)
	_slot_lbl = label("", 26, Color(1, 0.9, 0.7))
	_slot_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_slot_lbl.position = Vector2(-4, -2)
	_slot_lbl.size = Vector2(CHAIN_PILL_W, CHAIN_H + 4)
	_slot_lbl.pivot_offset = Vector2(CHAIN_PILL_W * 0.5, (CHAIN_H + 4) * 0.5)
	_slot_lbl.self_modulate.a = 0.0
	_chain_box.add_child(_slot_lbl)

	# First-run tips ("Kill fast. Your chain grows.") and the first-meeting lines ("BOMBER:
	# runs in and explodes"). Big, short and on a dark panel, so young players and anyone on
	# a small screen can read them over the fight. Version 240 (whole-game review fix 15):
	# low on the screen, just over DASH and the special. Under the chain meter they were a
	# dark strip over the top of the room, just where new skeletons come in.
	# Version 338 (clean HUD): a smaller pill (was 27 over 500 wide) so it covers less fight.
	_tip = label("", 23, Color(1, 0.96, 0.84))
	_tip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_tip.offset_left = -220
	_tip.offset_right = 220
	_tip.offset_top = -198
	_tip.offset_bottom = -158
	_tip.grow_vertical = Control.GROW_DIRECTION_BEGIN   # longer tips grow up, clear of the buttons
	_tip.label_settings.outline_size = 5
	_tip.label_settings.outline_color = Color(0.06, 0.02, 0.1, 0.9)
	_tip.autowrap_mode = TextServer.AUTOWRAP_OFF   # v373: a tip is one line (_fit_tip)
	_tip_sb = _tip_panel()
	_tip.add_theme_stylebox_override("normal", _tip_sb)
	_tip.visible = false
	root.add_child(_tip)
	# Version 373 (visual review v366 fix 6): a small round picture of the skeleton, danger
	# or hero the tip is about, standing out of the card's left end.
	_tip_pic = TextureRect.new()
	_tip_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tip_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tip_pic.size = TIP_PIC
	_tip_pic.visible = false
	_tip.add_child(_tip_pic)
	_tip_tag = label("", 15, Color(1, 0.97, 0.9))
	chunky(_tip_tag.label_settings)
	_tip_tag.label_settings.outline_size = 4
	_tip_tag.label_settings.outline_color = Color(0.2, 0.04, 0.04)
	_tip_tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tip_tag.position = Vector2(16, -15)
	_tip.add_child(_tip_tag)

	_callout = label("", 46, Color(0.6, 0.95, 1.0))
	# v392 (review v388 fix 4): callouts have their own lane just under the top bar (or the
	# boss bar), where no hero or skeleton number goes; in the middle of the room they sat
	# on the skeletons coming in. See _show_callout.
	_callout.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_callout.offset_left = 40
	_callout.offset_right = -40
	_callout.offset_top = CALLOUT_LANE
	_callout.offset_bottom = CALLOUT_LANE + 56
	# On a dark see-through strip, so a word over a boss's head still reads and the boss
	# still shows through (critic of fix 4).
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.03, 0.02, 0.06, 0.62)
	cb.set_corner_radius_all(18)
	cb.content_margin_left = 18
	cb.content_margin_right = 18
	cb.content_margin_top = 2
	cb.content_margin_bottom = 2
	_callout.add_theme_stylebox_override("normal", cb)
	_callout.autowrap_mode = TextServer.AUTOWRAP_OFF
	_callout.modulate.a = 0.0
	root.add_child(_callout)
	# (v694: the forged ribbon under the words in place of the see-through strip)
	var rb := StyleBoxEmpty.new()
	rb.content_margin_left = 22
	rb.content_margin_right = 22
	rb.content_margin_top = 0
	rb.content_margin_bottom = 4
	_callout.add_theme_stylebox_override("normal", rb)
	_callout_rib = NoticeRibbon.new()
	_callout.add_child(_callout_rib)

	_banner = label("", 48, Color(1, 0.9, 0.7))
	# Version 594 (12-critic review of 582, fix 6: "the big Room 1 · Wave 1/3 caption is drawn
	# mid-field, exactly where wave 1 comes in"): the room's caption sits in the top band, in
	# the callout lane under the top bar (see banner()), never over the fight.
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_left = 20
	_banner.offset_right = -20
	_banner.offset_top = CALLOUT_LANE
	_banner.offset_bottom = CALLOUT_LANE + 60
	_banner.modulate.a = 0.0
	_banner.add_theme_stylebox_override("normal", rb)   # (v644: on the callouts' strip; v694: the ribbon)
	root.add_child(_banner)
	_banner_rib = NoticeRibbon.new()
	_banner.add_child(_banner_rib)
	_make_slide_groups(root)


## Version 643 (12-critic review of 633, fix 2: "the full combat HUD stays up during the door
## flight"; "a combat-only HUD that slides away in door flights and picks"): the top bar (and
## everything along the top) and the buttons along the bottom are put in two layers of their
## own, so that in a pick, the flight to the doors and the change of room the top slides up
## out of the screen and the buttons slide down, and both come back as the next fight starts.
var _hud_top: Control
var _hud_bot: Control
var _hud_away := 0.0
var _hud_set := Vector2(-1.0, -1.0)   # (the slide and screen height last laid out)

func _make_slide_groups(root: Control) -> void:
	_hud_top = full(Control.new())
	_hud_top.name = "FightTop"
	_hud_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_bot = full(Control.new())
	_hud_bot.name = "FightButtons"
	_hud_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tops: Array[Control] = []
	var bots: Array[Control] = []
	for c in root.get_children():
		# (the words in the middle lanes stay: tips, callouts and the room's caption)
		if not c is Control or c == _hint or c == _tip or c == _callout or c == _banner:
			continue
		var cc := c as Control
		if cc.anchor_top >= 0.5:
			bots.append(cc)
		elif cc.anchor_bottom <= 0.5:
			tops.append(cc)
	root.add_child(_hud_top)
	root.move_child(_hud_top, 0)
	root.add_child(_hud_bot)
	root.move_child(_hud_bot, 1)
	for c in tops:
		c.reparent(_hud_top, false)
	for c in bots:
		c.reparent(_hud_bot, false)


## Each frame: away in a pick (cards, doors), in the flight to the doors and while the room
## changes; home in the fight. 0.3 s each way, eased, fading as it goes.
func _slide_tick(delta: float) -> void:
	if _hud_top == null:
		return
	var away := Game.state == Game.State.UPGRADE or Game.state == Game.State.TRANSITION or DoorHall.showing()
	_hud_away = move_toward(_hud_away, 1.0 if away else 0.0, minf(delta, 0.05) / 0.3)
	var h := get_viewport().get_visible_rect().size.y
	if _hud_away == _hud_set.x and h == _hud_set.y:
		return
	_hud_set = Vector2(_hud_away, h)
	var k := smoothstep(0.0, 1.0, _hud_away)
	_hud_top.position.y = -k * h * 0.2
	_hud_bot.position.y = k * h * 0.2
	_hud_top.modulate.a = 1.0 - k
	_hud_bot.modulate.a = 1.0 - k


## True while the blessing cards are up.
func cards_visible() -> bool:
	return _cards_box != null and _cards_box.visible


## How far the fight HUD has slid away (0 home, 1 gone), for the robot's checks.
func hud_away() -> float:
	return _hud_away


## The big title card when a boss appears: black bars, the name, and a line under it.
## Version 366 (visual review fix 8, boss entrances): the black bars slide in like a film,
## and the name rides in on a slanted band in the boss's own colour, under a BOSS tag,
## with a shine passing over it.
var _boss_bars: Array[ColorRect] = []
var _boss_slide: Control
var _boss_band_sb: StyleBoxFlat
var _boss_tag: Label
var _boss_tag_sb: StyleBoxFlat
var _boss_shine: ColorRect
var _boss_tw: Tween
const BOSS_BAR := 110.0

func _build_boss_card() -> void:
	_boss_card = Control.new()
	_boss_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_boss_card)
	_boss_card.visible = false
	add_child(_boss_card)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0, 0, 0, 0.9)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		_boss_card.add_child(bar)
		_boss_bars.append(bar)
	_boss_slide = Control.new()
	_boss_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_boss_slide)
	_boss_card.add_child(_boss_slide)
	var band := Panel.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.clip_contents = true
	band.set_anchors_preset(Control.PRESET_CENTER)
	band.offset_left = -430
	band.offset_right = 430
	band.offset_top = 30
	band.offset_bottom = 160
	_boss_band_sb = StyleBoxFlat.new()
	_boss_band_sb.bg_color = Color(0.035, 0.02, 0.05, 0.9)
	_boss_band_sb.border_width_top = 5
	_boss_band_sb.border_width_bottom = 5
	_boss_band_sb.skew = Vector2(0.2, 0.0)
	_boss_band_sb.shadow_color = Color(0, 0, 0, 0.5)
	_boss_band_sb.shadow_size = 10
	band.add_theme_stylebox_override("panel", _boss_band_sb)
	_boss_slide.add_child(band)
	_boss_shine = ColorRect.new()
	_boss_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_shine.size = Vector2(70, 260)
	_boss_shine.position = Vector2(-200, -60)
	_boss_shine.rotation = 0.35
	band.add_child(_boss_shine)
	_boss_tag = label("BOSS", 20, Color(0.08, 0.03, 0.04))
	_boss_tag.set_anchors_preset(Control.PRESET_CENTER)
	_boss_tag.offset_left = -62
	_boss_tag.offset_right = 62
	_boss_tag.offset_top = 10
	_boss_tag.offset_bottom = 46
	_boss_tag.label_settings.outline_size = 0
	_boss_tag_sb = StyleBoxFlat.new()
	_boss_tag_sb.set_corner_radius_all(8)
	_boss_tag_sb.skew = Vector2(0.2, 0.0)
	_boss_tag.add_theme_stylebox_override("normal", _boss_tag_sb)
	_boss_slide.add_child(_boss_tag)
	_boss_card_title = label("", 50, Color(1, 0.35, 0.25))
	_boss_card_title.set_anchors_preset(Control.PRESET_CENTER)
	_boss_card_title.offset_left = -300
	_boss_card_title.offset_right = 300
	_boss_card_title.offset_top = 46
	_boss_card_title.offset_bottom = 112
	_boss_slide.add_child(_boss_card_title)
	_boss_card_sub = label("", 20, Color(0.93, 0.89, 0.84))
	_boss_card_sub.set_anchors_preset(Control.PRESET_CENTER)
	_boss_card_sub.offset_left = -300
	_boss_card_sub.offset_right = 300
	_boss_card_sub.offset_top = 110
	_boss_card_sub.offset_bottom = 150
	_boss_slide.add_child(_boss_card_sub)
	_boss_face = BossBadge.new()
	_boss_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_face.set_anchors_preset(Control.PRESET_CENTER)
	_boss_face.offset_left = -352
	_boss_face.offset_right = -186
	_boss_face.offset_top = 12
	_boss_face.offset_bottom = 178
	_boss_face.pivot_offset = Vector2(83, 83)
	_boss_face.visible = false
	_boss_slide.add_child(_boss_face)


## Version 121: Phase 2 gets its own banner across the screen, on a dark plate so it reads
## over bullet rings and the lava floor (it used to share the small callout with the tutorial).
func _build_phase_banner() -> void:
	_phase_box = Control.new()
	_phase_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_box.set_anchors_preset(Control.PRESET_CENTER)
	_phase_box.offset_left = -340
	_phase_box.offset_right = 340
	_phase_box.offset_top = -330
	_phase_box.offset_bottom = -190
	_phase_box.pivot_offset = Vector2(340, 70)
	_phase_box.visible = false
	add_child(_phase_box)
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.7)
	sb.set_corner_radius_all(18)
	sb.border_width_top = 4
	sb.border_width_bottom = 4
	sb.border_color = Color(1.0, 0.3, 0.2)
	plate.add_theme_stylebox_override("panel", sb)
	full(plate)
	_phase_box.add_child(plate)
	_phase_title = label("PHASE 2", 64, Color.WHITE)
	chunky(_phase_title.label_settings)
	_phase_title.label_settings.outline_size = 12
	_phase_title.label_settings.outline_color = Color(0.55, 0.05, 0.05)
	_phase_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_phase_title.offset_top = 6
	_phase_title.offset_bottom = 92
	_phase_box.add_child(_phase_title)
	_phase_sub = label("", 24, Color(1.0, 0.85, 0.6))
	chunky(_phase_sub.label_settings)
	_phase_sub.label_settings.outline_size = 6
	_phase_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_phase_sub.offset_top = -48
	_phase_sub.offset_bottom = -10
	_phase_box.add_child(_phase_sub)


## The boss reached half health: the banner pops in (scale 1.6 to 1.0), holds, and fades;
## the boss bar flashes white and the boss's name turns red for the rest of the fight.
## `move` names the new attack that comes next.
func phase_banner(move: String, col := Color(1.0, 0.3, 0.2)) -> void:
	_callout_time = 0.0
	_callout.modulate.a = 0.0
	# (v471, review of 469 fix 2: one message at a time; a tip under it overlapped NEW ATTACK)
	_tip_time = 0.0
	_tip.visible = false
	# Version 505 (review of 499, fix 6, "quiet fights"): PHASE 2 is a strip on the boss bar
	# itself, over the name row, not a big box in the middle of the fight.
	if _boss_box != null and _boss_box.visible:
		_phase_strip_show(move, col)
		_boss_flash.color.a = 0.85 * Game.flash_scale
		create_tween().tween_property(_boss_flash, "color:a", 0.0, 0.25)
		return   # (v614: the name keeps its colour; the half link snapping tells Phase 2)
	_phase_sub.text = ("NEW ATTACK: " + move.to_upper()) if move != "" else ""
	(_phase_box.get_child(0).get_theme_stylebox("panel") as StyleBoxFlat).border_color = col
	_phase_title.label_settings.outline_color = col.darkened(0.55)
	_place_phase_box()
	_phase_box.visible = true
	_phase_box.modulate.a = 1.0
	_phase_box.scale = Vector2(1.6, 1.6)
	if _phase_tw:
		_phase_tw.kill()
	_phase_tw = create_tween()
	_phase_tw.tween_property(_phase_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_phase_tw.tween_interval(1.4)
	_phase_tw.tween_property(_phase_box, "modulate:a", 0.0, 0.3)
	_phase_tw.tween_callback(func(): _phase_box.visible = false)
	_boss_flash.color.a = 0.85 * Game.flash_scale   # v219 review: the Flashes setting covers it
	create_tween().tween_property(_boss_flash, "color:a", 0.0, 0.25)
	_boss_name.label_settings.font_color = Color(1.0, 0.35, 0.3)


## A boss's armor has broken: the bar flashes and says so where the name stands.
func armor_gone() -> void:
	_armor_strip.set_left(0.0)
	_boss_flash.color.a = 0.85 * Game.flash_scale
	create_tween().tween_property(_boss_flash, "color:a", 0.0, 0.3)


var _phase_strip: Panel
var _phase_strip_tw: Tween
var _boss_name_text := ""

## Version 505 (review of 499, fix 6): Phase 2 is told on the boss bar itself.
## Version 695 (review of 686, fix 2, critic E: "one line, attack names inside the bar"): the
## Phase 2 words take the name's place inside the bar for a moment, the bar ringed in the
## boss's colour, and the share left stays in view all the while (the strip covered the name
## row). Then the name comes back.
func _phase_strip_show(move: String, col: Color) -> void:
	if _phase_strip == null:
		_phase_strip = Panel.new()
		_phase_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_corner_radius_all(9)
		sb.set_border_width_all(3)
		sb.anti_aliasing = true
		_phase_strip.add_theme_stylebox_override("panel", sb)
		_phase_strip.set_anchors_preset(Control.PRESET_FULL_RECT)
		_phase_strip.offset_left = -3
		_phase_strip.offset_right = 3
		_phase_strip.offset_top = -3
		_phase_strip.offset_bottom = 3
		_boss_bar_holder.add_child(_phase_strip)
		_boss_bar_holder.move_child(_phase_strip, _boss_name.get_index())
	(_phase_strip.get_theme_stylebox("panel") as StyleBoxFlat).border_color = col.lightened(0.3)
	_phase_strip.visible = true
	_phase_strip.modulate.a = 1.0
	if _boss_name_text == "":
		_boss_name_text = _boss_name.text
	_boss_name.text = ("PHASE 2  ·  " + move.to_upper()) if move != "" else "PHASE 2"
	_boss_name.label_settings.font_color = Color(1.0, 0.88, 0.5)
	_phase_link.visible = false   # (its snapped halves lay across the words; they show after)
	_boss_name.modulate.a = 1.0
	_fit_boss_name()
	_boss_name.scale = Vector2(1.3, 1.3)
	if _phase_strip_tw:
		_phase_strip_tw.kill()
	_phase_strip_tw = create_tween()
	_phase_strip_tw.tween_property(_boss_name, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_phase_strip_tw.tween_interval(2.4)
	_phase_strip_tw.tween_property(_boss_name, "modulate:a", 0.0, 0.12)
	_phase_strip_tw.parallel().tween_property(_phase_strip, "modulate:a", 0.0, 0.12)
	_phase_strip_tw.tween_callback(_phase_strip_done)
	_phase_strip_tw.tween_property(_boss_name, "modulate:a", 1.0, 0.15)


func _phase_strip_done() -> void:
	_phase_strip.visible = false
	_phase_link.visible = true
	_boss_name.text = _boss_name_text
	_boss_name.label_settings.font_color = HudKit.BONE
	_boss_name.scale = Vector2.ONE
	_fit_boss_name()


## Version 695: the boss's name (or the Phase 2 words) fits inside the bar: 20 px, down to 16;
## then without its "The"s ("Crystal Tyrant & Cinder Colossus"), then cut short with "...".
func _fit_boss_name() -> void:
	if _boss_name == null or _boss_bar_holder == null:
		return
	var room := _boss_bar_holder.size.x - 12.0 - 66.0
	if room < 40.0:
		return
	var f: Font = _boss_name.label_settings.font if _boss_name.label_settings.font else ThemeDB.fallback_font
	var t := _boss_name.text
	var fs := 20
	while fs > Hud.MIN_TEXT and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room and t.contains("The "):
		var short := t.replace("The ", "")
		_boss_name.text = short
		fs = 20
		while fs > Hud.MIN_TEXT and f.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
	_boss_name.label_settings.font_size = fs
	# (a long name runs over the half link: the link steps aside under it. v709, 12-critic
	# review of 708: even faint, its ring crossed the end of "Colossus" and "Pharaoh"; the
	# face's ring keeps the phase pips, so under a long name the link is not drawn at all)
	var name_end := 12.0 + f.get_string_size(_boss_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_phase_link.modulate.a = 0.0 if name_end > _boss_bar_holder.size.x * 0.5 - 22.0 else 1.0


## Version 442 (road to 9.5, rebuild 3): the banner never lands on the hero. Its usual
## place (a little above the middle) is kept when the hero is clear of it; otherwise it
## goes just above the buttons, or else just under the boss bar.
func _place_phase_box() -> void:
	var vs := get_viewport().get_visible_rect().size
	var tall := _phase_box.offset_bottom - _phase_box.offset_top
	var hero := Rect2()
	var cam := get_viewport().get_camera_3d()
	var h := Game.hero
	if cam != null and h != null and is_instance_valid(h) and not cam.is_position_behind(h.global_position):
		var feet := cam.unproject_position(h.global_position)
		var head := cam.unproject_position(h.global_position + Vector3.UP * 1.9)
		var px := maxf(feet.y - head.y, 10.0)
		hero = Rect2(feet.x - px * 0.5, head.y - px * 0.35, px, px * 1.5)
	# Version 460 (review of 456, fix 1): and clear of every boss's face (the PHASE 2 box
	# sat on the Lich's face at the very moment its second phase began).
	var faces: Array[Rect2] = []
	if cam != null:
		for a: Actor in Actor.all:
			var e := a as Enemy
			if e == null or e.dead or not e.is_boss or not e.is_visible_in_tree():
				continue
			var top3 := e.global_position + Vector3.UP * e.head_top()
			var mid3 := e.global_position + Vector3.UP * e.head_top() * 0.6
			if cam.is_position_behind(top3) or cam.is_position_behind(mid3):
				continue
			var t2 := cam.unproject_position(top3)
			var m2 := cam.unproject_position(mid3)
			var hh := maxf(m2.y - t2.y, 30.0)
			faces.append(Rect2(t2.x - hh, t2.y - 10.0, hh * 2.0, hh + 20.0))
	var br := button_rect()
	var low := (br.position.y if br.size != Vector2.ZERO else vs.y * 0.83) - tall - 8.0
	var tops: Array = [vs.y * 0.5 - 330.0, low, fight_top() + 8.0, vs.y * 0.5 - 90.0, vs.y * 0.5 + 150.0]
	var pick: float = -1.0
	var fallback: float = -1.0
	for y: float in tops:
		var r := Rect2(0, y, vs.x, tall)
		if hero.size != Vector2.ZERO and r.intersects(hero):
			continue
		if fallback < 0.0:
			fallback = y
		var clash := false
		for f in faces:
			if r.intersects(f):
				clash = true
				break
		if not clash:
			pick = y
			break
	if pick < 0.0:
		pick = fallback if fallback >= 0.0 else float(tops[0])
	_phase_box.offset_top = pick - vs.y * 0.5
	_phase_box.offset_bottom = _phase_box.offset_top + tall


## A soft dark vignette round the screen edges, under everything else on the HUD (it
## frames the crypt like a lantern's reach), then a red glow there when health is low.
func _build_danger() -> void:
	var v := Gradient.new()
	v.set_color(0, Color(0, 0, 0, 0))
	v.set_color(1, Color(0, 0, 0, 0.5))
	v.add_point(0.55, Color(0, 0, 0, 0))
	v.add_point(0.8, Color(0, 0, 0, 0.16))
	var vt := GradientTexture2D.new()
	vt.gradient = v
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(0.97, 0.97)
	vt.width = 128
	vt.height = 128
	var vig := TextureRect.new()
	_vignette = vig
	vig.texture = vt
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(vig)
	add_child(vig)
	# Version 633 (12-critic review of 609, fix 6: "Low drops the dark edge shade, so rooms are
	# evenly lit to the screen edges"): on Low the full-screen vignette (a blend over every
	# pixel) gives way to a shade painted only along the sides and the top, a third of the
	# screen's pixels, darker where two meet in the corners. The fight deck darkens the bottom.
	_edge_shade = Control.new()
	_edge_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_edge_shade)
	add_child(_edge_shade)
	for side in ["left", "right", "top"]:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.46))
		g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.45, Color(0, 0, 0, 0.16))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 64 if side != "top" else 4
		gt.height = 4 if side != "top" else 64
		gt.fill_from = Vector2(1, 0) if side == "right" else Vector2(0, 0)
		gt.fill_to = Vector2(0, 0) if side == "right" else (Vector2(0, 1) if side == "top" else Vector2(1, 0))
		var strip := TextureRect.new()
		strip.texture = gt
		strip.stretch_mode = TextureRect.STRETCH_SCALE
		strip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match side:
			"left":
				strip.anchor_bottom = 1.0
				strip.anchor_right = 0.13
			"right":
				strip.anchor_left = 0.87
				strip.anchor_right = 1.0
				strip.anchor_bottom = 1.0
			_:
				strip.anchor_right = 1.0
				strip.anchor_bottom = 0.09
		_edge_shade.add_child(strip)
	add_child(FightDeck.new())   # v430 (re-review of v428, fix 1)
	var g := Gradient.new()
	g.set_color(0, Color(0.7, 0, 0, 0))
	g.set_color(1, Color(0.7, 0, 0, 0.75))
	g.add_point(0.6, Color(0.7, 0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 1.05)
	tex.width = 128
	tex.height = 128
	_danger = TextureRect.new()
	_danger.texture = tex
	_danger.stretch_mode = TextureRect.STRETCH_SCALE
	_danger.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_danger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_danger)
	_danger.modulate.a = 0.0
	add_child(_danger)
	# The Blood Moon's Eclipse darkens the screen; a Moon Surge burns red at the edges.
	_eclipse_dim = ColorRect.new()
	_eclipse_dim.color = Color(0.03, 0.0, 0.02, 0.0)
	_eclipse_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_eclipse_dim)
	_eclipse_dim.visible = false
	add_child(_eclipse_dim)
	var sg := Gradient.new()
	sg.set_color(0, Color(1.0, 0.08, 0.05, 0))
	sg.set_color(1, Color(1.0, 0.08, 0.05, 0.8))
	sg.add_point(0.5, Color(1.0, 0.08, 0.05, 0))
	sg.add_point(0.78, Color(1.0, 0.1, 0.05, 0.22))
	var st := GradientTexture2D.new()
	st.gradient = sg
	st.fill = GradientTexture2D.FILL_RADIAL
	st.fill_from = Vector2(0.5, 0.5)
	st.fill_to = Vector2(1.02, 1.02)
	st.width = 128
	st.height = 128
	_surge_edge = TextureRect.new()
	_surge_edge.texture = st
	_surge_edge.stretch_mode = TextureRect.STRETCH_SCALE
	_surge_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_surge_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_surge_edge)
	_surge_edge.modulate.a = 0.0
	add_child(_surge_edge)
	# Version 243, Frostfall's Blizzard: the edges of the screen frost over (blizzard.gd).
	var fg := Gradient.new()
	fg.set_color(0, Color(0.85, 0.95, 1.0, 0))
	fg.set_color(1, Color(0.9, 0.97, 1.0, 0.95))
	fg.add_point(0.55, Color(0.8, 0.92, 1.0, 0))
	fg.add_point(0.8, Color(0.82, 0.94, 1.0, 0.3))
	var ft := GradientTexture2D.new()
	ft.gradient = fg
	ft.fill = GradientTexture2D.FILL_RADIAL
	ft.fill_from = Vector2(0.5, 0.5)
	ft.fill_to = Vector2(1.02, 1.02)
	ft.width = 128
	ft.height = 128
	frost_edge = TextureRect.new()
	frost_edge.texture = ft
	frost_edge.stretch_mode = TextureRect.STRETCH_SCALE
	frost_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frost_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(frost_edge)
	frost_edge.modulate.a = 0.0
	add_child(frost_edge)


func _build_cards() -> void:
	# Version 143 (review change 4): the room stays in view behind the cards, dimmed, so the
	# pick feels like a moment in the crypt rather than a menu (it was an opaque purple
	# page). Below 0.7 the overlay gets no painted backdrop.
	_cards_box = overlay(Color(0.02, 0.01, 0.04, 0.42))
	add_child(_cards_box)
	# Version 157: the room shows more, with candlelight pooled behind the cards and the
	# corners sunk in shadow, so the pick happens in the lit crypt.
	_cards_box.add_child(_radial_light(Color(0, 0, 0, 0.0), Color(0.01, 0.0, 0.03, 0.72), Vector2(0.5, 0.55), Vector2(1.25, 1.1)))
	_cards_box.add_child(_radial_light(Color(1.0, 0.62, 0.28, 0.2), Color(1.0, 0.5, 0.2, 0.0), Vector2(0.5, 0.56), Vector2(0.5, 0.86)))
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 16
	col.offset_right = -16
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	_cards_box.add_child(col)
	# What you already hold, as a row of small badges, so a card's "completes" badge and
	# the build it adds to can be read at a glance.
	_cards_have = PanelContainer.new()
	_cards_have.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards_have.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cards_have.custom_minimum_size = Vector2(440, 0)   # (a flow row has no width of its own)
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(0.05, 0.03, 0.08, 0.82)
	hb.border_color = Color(1, 0.85, 0.55, 0.35)
	hb.set_border_width_all(2)
	hb.set_corner_radius_all(14)
	hb.content_margin_left = 12
	hb.content_margin_right = 12
	hb.content_margin_top = 4
	hb.content_margin_bottom = 6
	_cards_have.add_theme_stylebox_override("panel", hb)
	var hv := VBoxContainer.new()
	hv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (v536, review of 519 fix 8: "YOU●BLESSINGS": the badge landing with its pop rose into
	# the words; now a clear gap under them, and a smaller pop)
	hv.add_theme_constant_override("separation", 16)
	_cards_have.add_child(hv)
	var have_t := label("YOUR BLESSINGS", 14, Color(0.8, 0.74, 0.9))
	have_t.autowrap_mode = TextServer.AUTOWRAP_OFF
	hv.add_child(have_t)
	_cards_have_row = HFlowContainer.new()
	_cards_have_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards_have_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_cards_have_row.add_theme_constant_override("h_separation", 2)
	_cards_have_row.add_theme_constant_override("v_separation", 0)
	_cards_have_row.custom_minimum_size = Vector2(0, 40)
	hv.add_child(_cards_have_row)
	_cards_have.visible = false
	col.add_child(_cards_have)
	_cards_mastery = label("", 28, GOLD)
	_cards_mastery.visible = false
	col.add_child(_cards_mastery)
	_cards_head = label("CHOOSE A BLESSING", 40, Color(1, 0.85, 0.55))
	col.add_child(_cards_head)
	_cards_clock = label("", 20, Color(1.0, 0.62, 0.62))
	chunky(_cards_clock.label_settings)
	_cards_clock.label_settings.outline_size = 5
	_cards_clock.visible = false
	col.add_child(_cards_clock)
	# Version 157 (review fix 5): three tall cards side by side, dealt face down over the
	# lit crypt and flipped over one by one (they were a list of wide rows).
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", CARD_GAP)
	for i in 3:
		var holder := Control.new()   # keeps the card's place in the row while it flies in
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = CARD_SIZE
		row.add_child(holder)
		var b := Button.new()
		b.size = CARD_SIZE
		b.pivot_offset = CARD_SIZE * 0.5
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(st, StyleBoxFlat.new())
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		holder.add_child(b)
		# A soft glow round the card: gold and breathing for a synergy, the rarity colour
		# for rare and epic ones.
		var aura := Panel.new()
		aura.name = "Aura"
		aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		aura.position = Vector2(4, 6)
		aura.size = CARD_SIZE - Vector2(8, 12)
		aura.show_behind_parent = true
		b.add_child(aura)
		# Jan 2 2027 (review of 1002, fix 6): a painted frame for each kind of blessing
		# (art/ui/cards/<kind>.webp): bone and skulls, blue steel, charred iron, ice, gold,
		# bat wings, holly, red lacquer. Drawn at half size so the 360 px picture stays sharp.
		var paint := NinePatchRect.new()
		paint.name = "Paint"
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.visible = false
		b.add_child(paint)
		# Version 162: light of the blessing's own colour falls from the top of the card and
		# glows behind its badge, so even a common card has colour (two tiny shared textures).
		var sheen := TextureRect.new()
		sheen.name = "Sheen"
		sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheen.texture = _card_sheen_tex()
		sheen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sheen.stretch_mode = TextureRect.STRETCH_SCALE
		sheen.position = Vector2(4, 30)
		sheen.size = Vector2(CARD_SIZE.x - 8, CARD_SIZE.y * 0.62)
		b.add_child(sheen)
		var halo := TextureRect.new()
		halo.name = "Halo"
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.texture = _card_halo_tex()
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.stretch_mode = TextureRect.STRETCH_SCALE
		halo.size = Vector2(196, 196)
		halo.position = Vector2((CARD_SIZE.x - 196) * 0.5, 16)
		b.add_child(halo)
		# v427 (re-review of v420, fix 10): the rarity is loud. A wash of its colour rises
		# from the bottom of a rare or epic card, and an epic card has rays turning behind
		# its badge.
		var wash := TextureRect.new()
		wash.name = "Wash"
		wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wash.texture = _card_sheen_tex()
		wash.flip_v = true
		wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wash.stretch_mode = TextureRect.STRETCH_SCALE
		wash.position = Vector2(4, CARD_SIZE.y * 0.38)
		wash.size = Vector2(CARD_SIZE.x - 8, CARD_SIZE.y * 0.62 - 10)
		b.add_child(wash)
		var bclip := Control.new()   # (keeps the rays inside the card)
		bclip.name = "BurstClip"
		bclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bclip.clip_contents = true
		bclip.position = Vector2(4, 4)
		bclip.size = CARD_SIZE - Vector2(8, 14)
		b.add_child(bclip)
		var burst := RarityBurst.new()
		burst.name = "Burst"
		burst.size = Vector2(260, 260)
		burst.position = Vector2((CARD_SIZE.x - 260) * 0.5 - 4, -16)
		burst.pivot_offset = Vector2(130, 130)
		bclip.add_child(burst)
		var band := Panel.new()
		band.name = "Band"
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.position = Vector2(4, 4)
		band.size = Vector2(CARD_SIZE.x - 8, 38)
		b.add_child(band)
		# Version 420 (review fix 10): each kind of blessing has its own frame ornaments
		# (bone knuckles, arrowheads, flames, icicles, a hero's gold corners).
		var orn := KindFrame.new()
		orn.name = "Frame"
		orn.size = CARD_SIZE
		b.add_child(orn)
		# (v427) A cut gem on the card's top corner in the rarity's colour: one for rare,
		# a bigger sparkling one for epic.
		var gem := RarityGem.new()
		gem.name = "Gem"
		gem.size = Vector2(44, 44)
		gem.position = Vector2(CARD_SIZE.x - 46, -10)
		gem.pivot_offset = Vector2(22, 22)
		b.add_child(gem)
		var kind := label("", 16, INK)
		kind.name = "Kind"
		kind.label_settings.outline_size = 0
		kind.autowrap_mode = TextServer.AUTOWRAP_OFF
		kind.clip_text = true
		kind.position = Vector2(6, 4)
		kind.size = Vector2(CARD_SIZE.x - 12, 38)
		b.add_child(kind)
		# The badge sits on a lit disc, like a relic in a niche.
		var niche := Panel.new()
		niche.name = "Niche"
		niche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# (Version 357: a bigger badge, and the words centred in the space under it: the
		# bottom half of every card stood empty.)
		niche.size = Vector2(136, 136)
		niche.position = Vector2((CARD_SIZE.x - 136) * 0.5, 46)
		b.add_child(niche)
		var icon := BlessingIcon.new()
		icon.name = "Icon"
		icon.zoom = 1.85
		icon.position = Vector2((CARD_SIZE.x - 64 * 1.85) * 0.5, 55)
		b.add_child(icon)
		# The name (one or two lines) with the words straight under it.
		var words := VBoxContainer.new()
		words.name = "Words"
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_constant_override("separation", 4)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.position = Vector2(6, 186)
		words.size = Vector2(CARD_SIZE.x - 12, CARD_SIZE.y - 186 - 52)
		b.add_child(words)
		var t := label("", 24, Color.WHITE)
		t.name = "Title"
		chunky(t.label_settings)   # (the cartoon font, below its usual size)
		t.label_settings.line_spacing = -5
		t.custom_minimum_size.x = CARD_SIZE.x - 12
		words.add_child(t)
		var d := label("", 16, Color(0.9, 0.88, 0.95))
		d.name = "Desc"
		d.label_settings.line_spacing = -2
		d.custom_minimum_size.x = CARD_SIZE.x - 12
		words.add_child(d)
		var r := label("", 16, INK)
		r.name = "Rarity"
		r.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.label_settings.outline_size = 0
		var pill := StyleBoxFlat.new()
		pill.set_corner_radius_all(12)
		pill.content_margin_left = 12
		pill.content_margin_right = 12
		r.add_theme_stylebox_override("normal", pill)
		b.add_child(r)
		# "UNLOCKS WILDFIRE": this card is the missing half of a synergy you half own. A
		# gold sticker hung over the card's top edge.
		var combo := label("", 16, INK)
		combo.name = "Combo"
		combo.autowrap_mode = TextServer.AUTOWRAP_OFF
		combo.label_settings.outline_size = 0
		combo.label_settings.line_spacing = -3
		var cp := StyleBoxFlat.new()
		cp.bg_color = GOLD
		cp.border_color = Color(1, 0.96, 0.75)
		cp.set_border_width_all(2)
		cp.set_corner_radius_all(12)
		cp.content_margin_left = 10
		cp.content_margin_right = 10
		cp.content_margin_top = 1
		cp.content_margin_bottom = 2
		cp.shadow_color = Color(0, 0, 0, 0.45)
		cp.shadow_size = 2
		cp.shadow_offset = Vector2(0, 3)
		combo.add_theme_stylebox_override("normal", cp)
		combo.visible = false
		b.add_child(combo)
		var shine := Panel.new()
		shine.name = "Shine"
		shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ss := StyleBoxFlat.new()
		ss.bg_color = Color(1, 1, 1, 0.2)
		ss.skew = Vector2(-0.5, 0)
		shine.add_theme_stylebox_override("panel", ss)
		shine.size = Vector2(40, CARD_SIZE.y + 20)
		shine.position = Vector2(-90, -10)
		shine.visible = false
		var clip := Control.new()   # keeps the glint inside the card
		clip.name = "ShineClip"
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.clip_contents = true
		clip.position = Vector2(4, 4)
		clip.size = CARD_SIZE - Vector2(8, 14)
		clip.add_child(shine)
		b.add_child(clip)
		# The back, shown while the card is dealt: bone-gold frame, crossed bones and chain.
		var back := Control.new()
		back.name = "Back"
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.size = CARD_SIZE
		back.draw.connect(_draw_card_back.bind(back))
		b.add_child(back)
		var idx := i
		b.pressed.connect(func(): _on_card(idx))
		_cards.append(b)
	var gap := Control.new()   # room for a synergy sticker over a card's top edge
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size = Vector2(0, 10)
	col.add_child(gap)
	col.add_child(row)
	_cards_row = row
	_reroll_button = button("Reroll", 22)
	_reroll_button.custom_minimum_size = Vector2(220, 64)
	_reroll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll_button.pressed.connect(func():
		if _cards_age >= 0.45 and not _cards_picking:
			reroll_pressed.emit())
	col.add_child(_reroll_button)


## A full-screen radial glow (or shadow) from `from` (0-1 across the screen) to `to`.
static func _radial_light(inner: Color, outer: Color, from: Vector2, to: Vector2) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = from
	tex.fill_to = to
	tex.width = 128
	tex.height = 228
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	return t


## A blessing card's back: deep purple, a bone-gold frame, crossed bones in a ring and a
## chain running top to bottom.
func _draw_card_back(c: Control) -> void:
	var sz := c.size
	var r := Rect2(Vector2(2, 2), sz - Vector2(4, 10))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.1, 0.24)
	sb.border_color = Color(0.93, 0.8, 0.52)
	sb.set_border_width_all(4)
	sb.border_width_bottom = 10
	sb.border_color = Color(0.82, 0.68, 0.42)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 5)
	sb.anti_aliasing_size = 1.2
	c.draw_style_box(sb, r)
	var bone := Color(0.93, 0.85, 0.66)
	var dim := Color(0.93, 0.85, 0.66, 0.28)
	# an inner frame with little diamonds at the corners
	var ir := r.grow(-12)
	ir.size.y -= 6
	c.draw_rect(ir, dim, false, 2.0)
	for p: Vector2 in [ir.position, ir.position + Vector2(ir.size.x, 0), ir.position + Vector2(0, ir.size.y), ir.end]:
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), bone)
	var mid := Vector2(sz.x * 0.5, r.get_center().y)
	# the chain: links above and below the ring
	for k in range(-5, 6):
		if absi(k) < 2:
			continue
		var y := mid.y + k * 24.0
		var w := 7.0 if k % 2 == 0 else 3.0
		c.draw_rect(Rect2(Vector2(mid.x - w, y - 10), Vector2(w * 2, 20)), dim if absi(k) > 3 else Color(bone, 0.55), false, 3.0)
	c.draw_circle(mid, 40, Color(0.1, 0.06, 0.16))
	c.draw_arc(mid, 40, 0, TAU, 40, bone, 4.0, true)
	c.draw_arc(mid, 32, 0, TAU, 40, dim, 2.0, true)
	for dir: Vector2 in [Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]:
		var a := mid - dir * 20
		var b := mid + dir * 20
		c.draw_line(a, b, bone, 6.0, true)
		var n := Vector2(-dir.y, dir.x) * 4.5
		for e: Vector2 in [a, b]:
			c.draw_circle(e + n, 5.0, bone)
			c.draw_circle(e - n, 5.0, bone)


## Two tall arched doors side by side, each with a picture, a name and what it promises.
## Version 374 (visual review of 366, fix 7): the doors are real archways now, standing in a
## hall of the floor's own stone (DoorHall, seen by the game's camera); this screen only
## writes the words into the two doorways. The drawn arches on a dark screen stay as the
## fallback when there is no hall.
var _doors_head: VBoxContainer
var _doors_shade: TextureRect
var _doors_curtain: ColorRect
var _door_names: Array[Label] = []
var _door_texts: Array[Label] = []
var _door_plates: Array[StyleBoxFlat] = []

func _build_doors() -> void:
	_doors_box = overlay(Color(0.02, 0.01, 0.04, 0.8))
	add_child(_doors_box)
	# Over the hall: the top of the screen darkens behind the title.
	_doors_shade = TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.01, 0.05, 0.92))
	grad.set_color(1, Color(0.02, 0.01, 0.05, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	_doors_shade.texture = gt
	_doors_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_doors_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_doors_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_doors_shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_doors_box.add_child(_doors_shade)
	var col := VBoxContainer.new()
	_doors_head = col
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_preset(Control.PRESET_TOP_WIDE)
	col.offset_left = 20
	col.offset_right = -20
	col.add_theme_constant_override("separation", 8)
	_doors_box.add_child(col)
	_doors_title = label("CHOOSE YOUR DOOR", 40, Color(1, 0.85, 0.55))
	col.add_child(_doors_title)
	# (Dec 24: grey words lying on the skulls and stones of the wall; a dark plate of its own now)
	_doors_next = label("", 18, Color(0.95, 0.94, 0.98))
	_doors_next.autowrap_mode = TextServer.AUTOWRAP_OFF
	_doors_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_doors_next.label_settings.outline_size = 0
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.03, 0.02, 0.06, 0.86)
	nsb.set_corner_radius_all(10)
	nsb.content_margin_left = 14
	nsb.content_margin_right = 14
	nsb.content_margin_top = 2
	nsb.content_margin_bottom = 3
	_doors_next.add_theme_stylebox_override("normal", nsb)
	col.add_child(_doors_next)
	_doors_clock = label("", 20, Color(1.0, 0.62, 0.62))
	chunky(_doors_clock.label_settings)
	_doors_clock.label_settings.outline_size = 5
	_doors_clock.visible = false
	col.add_child(_doors_clock)
	for i in 2:
		# Version 161: each door is a carved stone archway (DoorArch) glowing with the
		# colour of what waits behind it; the button itself is invisible, only for the tap.
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		for sb_name in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(sb_name, StyleBoxEmpty.new())
		var arch := DoorArch.new()
		full(arch)
		b.add_child(arch)
		var idx := i
		b.button_down.connect(func(): _door_press(idx, true))
		b.button_up.connect(func(): _door_press(idx, false))
		_door_arches.append(arch)
		var inner := VBoxContainer.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		full(inner)
		inner.add_theme_constant_override("separation", 12)
		b.add_child(inner)
		var icon := BlessingIcon.new()
		icon.zoom = 1.6
		inner.add_child(_centered(icon))
		# Version 410 (re-review fix 10): the words sit on a dark plate, so they read over the
		# hall's light and over the hero standing in front of the doors.
		var plate := PanelContainer.new()
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.03, 0.02, 0.06, 0.94)   # (v645: F2's icicles showed through the words at 0.78)
		psb.border_color = Color(1, 1, 1, 0.14)
		psb.set_border_width_all(2)
		psb.set_corner_radius_all(12)
		psb.content_margin_left = 6
		psb.content_margin_right = 6
		psb.content_margin_top = 4
		psb.content_margin_bottom = 8
		plate.add_theme_stylebox_override("panel", psb)
		inner.add_child(plate)
		_door_plates.append(psb)
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_constant_override("separation", 2)
		plate.add_child(words)
		var name_l := label("", 25, Color.WHITE)
		chunky(name_l.label_settings)
		name_l.label_settings.outline_size = 6
		words.add_child(name_l)
		_door_names.append(name_l)
		var text_l := label("", 16, Color(0.93, 0.93, 0.97))
		# (v693, review of 686 fix 2: "the subtitle's thick outline fills the gaps between
		# words": the plate behind is dark, so a thin edge is enough)
		text_l.label_settings.outline_size = 2
		text_l.label_settings.outline_color = Color(0.03, 0.02, 0.06, 0.95)
		words.add_child(text_l)
		_door_texts.append(text_l)
		b.pressed.connect(func(): _on_door(idx))
		_doors_box.add_child(b)
		_door_buttons.append(b)
	# The hall comes up out of the dark.
	_doors_curtain = ColorRect.new()
	_doors_curtain.color = Color(0.01, 0.005, 0.02, 0.0)
	_doors_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Version 447 (review of 446, fix 1): over the coin count (z 2) too, which floated alone on
	# the black as the hall came up, the way it once did on the room fade (v437).
	_doors_curtain.z_index = 3
	full(_doors_curtain)
	_doors_box.add_child(_doors_curtain)


func _door_press(i: int, on: bool) -> void:
	_door_arches[i].set_pressed(on)
	if DoorHall.showing():
		DoorHall.current.press(i, on)


## doors: Doors.describe() of each door. `boss_next`: the boss waits behind them.
var _doors_shown: Array = []   # the doors standing now, for a screen that changes shape under them

func show_doors(doors: Array, boss_next := false, dolly := false) -> void:
	_doors_shown = [doors, boss_next]
	DamageNumber.clear_all()
	_park_toast()   # v526 (as show_cards)
	# (v645 copy pass, review of 633: "Pick a door: each one leads deeper" said nothing; now how
	# far the boss is)
	var left := _room_at.y - _room_at.x
	_doors_next.text = "Waits behind both doors. Take one gift in." if boss_next else \
		("One more room, then the boss" if left <= 1 else "%d rooms to the boss" % left)
	# Version 616 (review of 609, fix 2): before a boss the title is the boss's own name, in
	# its colour, over its face in the hall's medallion.
	var bk := Game.boss_kind() if boss_next else ""
	_doors_title.text = DoorHall.boss_title(bk).to_upper() if boss_next else "CHOOSE YOUR DOOR"
	_doors_title.label_settings.font_color = DoorHall.boss_col(bk).lerp(Color(1, 0.95, 0.85), 0.35) if boss_next else Color(1, 0.85, 0.55)
	var tfs := 40
	var tf: Font = _doors_title.label_settings.font if _doors_title.label_settings.font else ThemeDB.fallback_font
	while tfs > 26 and tf.get_string_size(_doors_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tfs).x > get_viewport().get_visible_rect().size.x - 60.0:
		tfs -= 2
	_doors_title.label_settings.font_size = tfs
	var screen := get_viewport().get_visible_rect().size
	# Where each doorway is: in the hall the camera shows (DoorHall), or two drawn arches
	# side by side in the middle of a dark screen.
	var hall := DoorHall.showing() and get_viewport().get_camera_3d() != null
	var rects: Array[Rect2] = []
	if hall:
		var cam := get_viewport().get_camera_3d()
		DoorHall.current.pose(cam, true)
		for i in 2:
			rects.append(DoorHall.current.door_rect(cam, i))
	else:
		# Version 160: on a tall phone the doors stand taller (up to half the screen).
		var tall := clampf(screen.y * 0.5, 400.0, 620.0)
		for i in 2:
			rects.append(Rect2(screen.x * 0.5 - 246.0 + 252.0 * i, (screen.y - tall) * 0.5 + 50.0, 240.0, tall))
	(_doors_box as ColorRect).color.a = 0.0 if hall else 0.8
	var bg := _doors_box.get_node_or_null("Glow") as CanvasItem
	if bg:
		bg.visible = not hall
	_doors_shade.visible = hall
	_doors_shade.offset_bottom = maxf(rects[0].position.y - 10.0, 160.0)
	# The title sits over the stone above the doorways.
	_doors_head.offset_top = maxf(rects[0].position.y - (178.0 if hall else 130.0), _safe.offset_top + 54.0)   # (Dec 24: was 150, the line lay over the skulls on the frames)
	for i in _door_buttons.size():
		var b := _door_buttons[i]
		b.visible = i < doors.size()
		if not b.visible:
			continue
		var d: Dictionary = doors[i]
		var r := rects[i]
		b.position = r.position
		b.size = r.size
		var inner := b.get_child(1) as Control
		_door_arches[i].visible = not hall
		# Version 227: the words stay inside the doorway (they ran onto the stones).
		var pad := 10.0 if hall else DOOR_TEXT_PAD
		inner.offset_left = pad
		inner.offset_right = -pad
		# (a door with four lines of words, the Cursed Door, starts higher with a smaller
		# badge, so its last line stays inside the doorway; the door beside it matches)
		var long: bool = hall and doors.any(func(x: Dictionary) -> bool: return str(x.text).count("\n") >= 3)
		inner.offset_top = r.size.y * (0.1 if long else 0.15) if hall else 62.0   # (v410: was 0.19; clear of the hero's head)
		inner.offset_bottom = -30.0
		inner.add_theme_constant_override("separation", 7 if long else 12)
		# v456 (review of 446, fix 10): in the hall the words come first, at the top of the
		# doorway, and the badge under them: the hero's head and horns, standing in front of
		# the doors, covered the words' last line ("(you have 0)").
		var plate_node := _door_plates_node(inner)
		var icon_node := inner.get_child(0) if inner.get_child(0) != plate_node else inner.get_child(1)
		inner.move_child(plate_node, 0 if hall else 1)
		(icon_node.get_child(0) as BlessingIcon).zoom = (1.15 if long else 1.35) if hall else (1.3 if long else 1.6)
		if hall:
			inner.offset_top = r.size.y * 0.05
		(inner as VBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
		_door_arches[i].color = d.color
		_door_arches[i].press = 0.0
		_door_arches[i].lit = -0.2 * i   # the light comes on behind each door in turn
		(icon_node.get_child(0) as BlessingIcon).show_icon(d.icon, d.family, d.color)
		var t := _door_names[i]
		t.text = d.title
		_door_plates[i].border_color = Color((d.color as Color).lightened(0.2), 0.55)
		# (v411 re-review: a dark door colour, the Healing Spring's green, left its name dim on
		# the black plate: lightened until it reads)
		var nc := (d.color as Color).lightened(0.25)
		while nc.get_luminance() < 0.62:
			nc = nc.lightened(0.15)
		t.label_settings.font_color = nc
		# a long name ("Champion's Door") shrinks to one line inside the doorway
		var fs := 25
		var font: Font = t.label_settings.font if t.label_settings.font else ThemeDB.fallback_font
		var room := r.size.x - pad * 2.0 - 20.0
		while fs > 17 and font.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + t.label_settings.outline_size > room:
			fs -= 1
		t.label_settings.font_size = fs
		# (v410: both doors' words the same size and their plates the same height)
		var fs_all := 25
		var lines_all := 0
		for j in doors.size():
			var tj := str(doors[j].title)
			var fj := 25
			while fj > 17 and font.get_string_size(tj, HORIZONTAL_ALIGNMENT_LEFT, -1, fj).x + t.label_settings.outline_size > room:
				fj -= 1
			fs_all = mini(fs_all, fj)
			lines_all = maxi(lines_all, str(doors[j].text).count("\n"))
		t.label_settings.font_size = fs_all
		_door_texts[i].text = str(d.text) + "\n".repeat(lines_all - str(d.text).count("\n"))
		if hall:
			# the words come up as the light does
			inner.modulate.a = 0.0
			var tw := inner.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_interval(0.25 + 0.1 * i)
			tw.tween_property(inner, "modulate:a", 1.0, 0.35)
		else:
			inner.modulate.a = 1.0
	# Version 447: the hall comes up out of a deep dusk, not a whole black screen (a still
	# taken on the cut was nothing but black).
	# (v616: after the camera's fly in from the room there is no dusk at all)
	_doors_curtain.color.a = 0.8 if hall and not dolly else 0.0
	if hall and not dolly:
		var cw := _doors_curtain.create_tween()
		cw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		cw.tween_property(_doors_curtain, "color:a", 0.0, 0.3)
	_doors_box.visible = true
	_doors_age = 0.0


## The door's word plate among `inner`'s children (v456: the plate and badge swap places).
static func _door_plates_node(inner: Control) -> Control:
	for c in inner.get_children():
		if c is PanelContainer:
			return c
	return inner.get_child(1)


func doors_visible() -> bool:
	return _doors_box.visible


func _on_door(i: int) -> void:
	# The same short guard as the blessing cards, so a moving thumb doesn't pick by accident.
	if not _doors_box.visible or _doors_age < 0.45:
		return
	_doors_box.visible = false
	door_picked.emit(i)


## Version 602 (12-critic review of 598, fix 4: "the King is the brightest, biggest thing on
## the title and the hero sits in his shadow"): the title's veil, which darkens the room under
## its words, opens softly round the hero (Game sets where, each frame), so the hero stands in
## the light and the room and the King round them stay dimmer.
const TITLE_SPOT_CODE := """shader_type canvas_item;
uniform vec2 hole = vec2(0.4, 0.5);
uniform vec2 radii = vec2(0.3, 0.15);
uniform float inner = 1.0;
uniform float outer = 1.0;
uniform float low = 0.0;
void fragment() {
	float k = smoothstep(0.55, 1.3, length((UV - hole) / max(radii, vec2(0.001))));
	// (the Bone Tavern: the room round the hero is lit, so the veil thins over its middle band
	// and stays under the words at the top and the buttons at the bottom)
	// (and, its buttons being signs in the room, down to the bottom too: low 1)
	float band = smoothstep(0.12, 0.28, UV.y) * max(smoothstep(0.86, 0.68, UV.y), low);
	COLOR = vec4(COLOR.rgb, COLOR.a * mix(inner, mix(1.0, outer, band), k));
}
"""
const TITLE_SPOT_OPEN := 0.2   # (how much of the veil is left over the hero)
var _title_spot: ShaderMaterial


## Version 602: where the title veil's opening is (`centre` and `radii` in fractions of the
## screen) and how far open (0 shut, 1 open).
func title_spot(centre: Vector2, radii: Vector2, k: float) -> void:
	if _title_spot == null:
		return
	_title_spot.set_shader_parameter("hole", centre)
	_title_spot.set_shader_parameter("radii", radii)
	_title_spot.set_shader_parameter("inner", lerpf(1.0, TITLE_SPOT_OPEN, clampf(k, 0.0, 1.0)))


## The Bone Tavern (Dec 21 2026): how much of the title's veil is left over the room round the
## hero (1 = all of it, as over the crypt room it used to show).
func title_veil(outer: float, low := 0.0) -> void:
	if _title_spot != null:
		_title_spot.set_shader_parameter("outer", outer)
		_title_spot.set_shader_parameter("low", low)


## The Bone Tavern, "doors for everything" (Jesse, Dec 21 2026): the title's buttons are
## signs standing in the room (bone_tavern.gd draws them over each button's place, from
## title_props). The buttons stay where they were, unseen, so a tap on a sign is a tap on its
## button; HEROES, ARMORY and MODES are the doors and the notice board, so theirs take none.
var tavern_on := false
var _title_cont_btn: Button


func set_tavern(on: bool, walk := false) -> void:
	if on == tavern_on or _title_play == null:
		return
	tavern_on = on
	_set_walk(on and walk)
	if on and _corner_l == null:
		_make_corners()
	if _corner_l != null:
		_corner_l.visible = on and not walk and _corners_on
		_corner_r.visible = on and not walk and _corners_on
	if not on:
		tavern_corner("")
	for c: Control in [_title_play, _title_quick, _title_start, _title_cont_btn, _continue_where, _title_pass_row]:
		c.modulate.a = 0.0 if on else 1.0
	for c: Control in [_title_heroes, _title_armory, _title_modes_row]:
		c.modulate.a = 0.0 if on else 1.0
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	_tavern_layout()


## Dec 22 2026: the tavern walked through the hero's eyes (tavern_walk.gd). The title's words and
## buttons at the bottom give way to the pad (tavern_pad.gd): the stick, PLAY and the gold button
## for what is faced. The buttons themselves stay, unseen and out of the way of the thumbs: the
## signs in the room and PLAY press them. The logo shows as you come in, then leaves the view.
var pad: TavernPad
var _logo_tween: Tween


func _set_walk(on: bool) -> void:
	if on and pad == null:
		pad = TavernPad.new()
		(_title_box.get_child(0) as Control).add_child(pad)
	if pad != null:
		pad.visible = on
	for b: Control in [_title_play, _title_quick, _title_start, _title_cont_btn, _title_pass_row]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	_title_bottom.modulate.a = 0.0 if on else 1.0
	if _logo_tween != null:
		_logo_tween.kill()
	for c: CanvasItem in [_title_logo, _title_hint, _title_free, _title_best]:
		c.modulate.a = 1.0
	if on:
		_title_hint.modulate.a = 0.0   # ("Drag to move. Lift to shoot." is the fight's: the pad says how to walk)


func walking() -> bool:
	return pad != null and pad.visible


## The logo and the lines under it leave once the hero is in.
func walk_clear_top(after: float) -> void:
	if _logo_tween != null:
		_logo_tween.kill()
	_logo_tween = create_tween().set_parallel()
	for c: CanvasItem in [_title_logo, _title_free, _title_best]:
		_logo_tween.tween_property(c, "modulate:a", 0.0, 0.6).set_delay(after)


## A sign in the room was used: its title button is pressed.
func press_title(id: String) -> void:
	var b: Button = {"continue": _title_cont_btn, "play": _title_play, "quick": _title_quick, "start": _title_start, "pass": _title_pass_row}.get(id)
	if b != null and b.is_visible_in_tree() and not b.disabled:
		b.pressed.emit()


## The pad's green button says what the way down does now.
func walk_play_words() -> void:
	if not walking():
		return
	if _title_continue.visible:
		pad.play_words("CONTINUE", _continue_where.text)
	else:
		pad.play_words("PLAY", _title_play_floor.text.capitalize() if _title_play_floor.visible else "")


## True where one of the title's top buttons is under a touch (the pad leaves it alone).
func title_button_at(p: Vector2) -> bool:
	for b: Control in [_title_settings, _title_records, _title_event]:
		if b != null and b.is_visible_in_tree() and b.get_global_rect().grow(6.0).has_point(p):
			return true
	return false


func left_handed() -> bool:
	return _left_on


## Bone Tavern step 3: the room's two back corners, a look away (game.gd _tavern_look): the
## bar's chalkboard of records (TALLY) and the Feats cabinet (FEATS). Two small gold tabs at
## the screen's sides go there; in a corner the title's words and signs give way to the
## corner's name, a line about what was tapped, and BACK.
signal tavern_corner_pressed(side: String)
signal tavern_rematch_pressed   # Dec 22 2026: REMATCH under a beaten boss's trophy
var _corner_l: Button
var _corner_r: Button
var _corner_box: Control
var _corner_head: Label
var _corner_note: Label
var _close_note: Label
var _corner_back: Button
var _corner_rematch: Button
var corner := ""
var _corners_on := true   # (build 983: the fifth thing to open at home, home_steps.gd)


## (19zr, "calmer buttons": the bright orange tabs lay over the resting heroes) TALLY and FEATS
## are small dark tabs up at the back wall, over the trophies' top corners, where the bar and the
## cabinet they look at are; on a short screen that is beside the logo.
const TAB_SIZE := Vector2(88, 50)   # (19zu: was 78, 46, with small letters)

func _place_corner_tabs() -> void:
	if not is_instance_valid(_corner_l) or not _corner_l.is_visible_in_tree():
		return
	var par := _corner_l.get_parent() as Control
	var h := par.size.y
	if h <= 0.0 or not title_wall.has_area():
		return
	var y := title_wall.position.y - par.global_position.y - TAB_SIZE.y * 0.5 - 12.0
	y = clampf(y, 118.0, h * 0.5)   # (under the top row's buttons and their tags)
	for b: Control in [_corner_l, _corner_r]:
		b.add_theme_font_size_override("font_size", 18 if TextSize.scale <= 1.0 else 20)
		b.anchor_top = y / h
		b.anchor_bottom = y / h


## A dark plate with a thin gold edge, like the NEXT chip.
func _quiet_tab(b: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.04, 0.02, 0.84)
	sb.border_color = Color(1.0, 0.76, 0.3, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	var down := sb.duplicate() as StyleBoxFlat
	down.bg_color = Color(0.25, 0.15, 0.05, 0.95)
	for st in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, down)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color(1.0, 0.9, 0.68))


func _make_corners() -> void:
	var holder := _title_box.get_child(0) as Control
	for side: String in ["bar", "feats"]:
		var b := button("TALLY" if side == "bar" else "FEATS", 16, Color(0.3, 0.2, 0.06, 0.97), GOLD)
		_quiet_tab(b)
		b.custom_minimum_size = TAB_SIZE
		b.size = b.custom_minimum_size
		var left := side == "bar"
		b.anchor_left = 0.0 if left else 1.0
		b.anchor_right = b.anchor_left
		b.anchor_top = 0.2   # (_place_corner_tabs)
		b.anchor_bottom = 0.2
		b.offset_left = 6.0 if left else -6.0 - TAB_SIZE.x
		b.offset_right = b.offset_left + TAB_SIZE.x
		b.offset_top = -TAB_SIZE.y * 0.5
		b.offset_bottom = TAB_SIZE.y * 0.5
		b.pressed.connect(func(): tavern_corner_pressed.emit(side))
		b.draw.connect(func():   # (a small arrow on the screen's side of the tab)
			var y := b.size.y * 0.5 - 3.0
			var x := 9.0 if left else b.size.x - 9.0
			var d := -1.0 if left else 1.0
			b.draw_colored_polygon(PackedVector2Array([Vector2(x + d * 5.0, y), Vector2(x - d * 3.0, y - 8.0), Vector2(x - d * 3.0, y + 8.0)]), Color(1.0, 0.82, 0.42)))
		holder.add_child(b)
		if left:
			_corner_l = b
		else:
			_corner_r = b
	_corner_box = Control.new()
	_corner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(_corner_box)
	_corner_box.visible = false
	_title_box.add_child(_corner_box)
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 40
	top.offset_left = 24
	top.offset_right = -24
	top.add_theme_constant_override("separation", 6)
	_corner_box.add_child(top)
	_corner_head = label("", 40, GOLD)
	top.add_child(_corner_head)
	_corner_note = label("", 20, Color(1.0, 0.93, 0.8))
	top.add_child(_corner_note)
	var back := button("BACK", 26, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	back.custom_minimum_size = Vector2(220, 76)
	back.anchor_left = 0.5
	back.anchor_right = 0.5
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.offset_left = -110
	back.offset_right = 110
	back.offset_top = -150
	back.offset_bottom = -74
	back.pressed.connect(func(): tavern_corner_pressed.emit(""))
	_corner_box.add_child(back)
	_corner_back = back
	_corner_rematch = button("REMATCH", 28, ROLES.green[0], ROLES.green[1])
	paint(_corner_rematch, "green")
	_corner_rematch.custom_minimum_size = Vector2(240, 76)
	_corner_rematch.anchor_left = 0.5
	_corner_rematch.anchor_right = 0.5
	_corner_rematch.anchor_top = 1.0
	_corner_rematch.anchor_bottom = 1.0
	_corner_rematch.offset_left = 6
	_corner_rematch.offset_right = 246
	_corner_rematch.offset_top = -150
	_corner_rematch.offset_bottom = -74
	_corner_rematch.visible = false
	_corner_rematch.pressed.connect(func(): tavern_rematch_pressed.emit())
	_corner_box.add_child(_corner_rematch)
	# (up close to a trophy or the barkeep the line about them is on a plate over BACK: at the
	# screen's top it was small words over a boss's face)
	_close_note = label("", 24, Color(1.0, 0.93, 0.8))
	_close_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_close_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.07, 0.04, 0.02, 0.88)
	plate.border_color = Color(1.0, 0.76, 0.3, 0.9)
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(16)
	plate.content_margin_left = 18
	plate.content_margin_right = 18
	plate.content_margin_top = 8
	plate.content_margin_bottom = 10
	_close_note.add_theme_stylebox_override("normal", plate)
	_close_note.anchor_left = 0.5
	_close_note.anchor_right = 0.5
	_close_note.anchor_top = 1.0
	_close_note.anchor_bottom = 1.0
	_close_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_close_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_close_note.offset_bottom = -166
	_close_note.offset_top = -166
	_corner_box.add_child(_close_note)


## (19zh, five critics on 19zd: "the NEXT line looks like a button but isn't one") in the
## tavern the gold NEXT line sits on a dark gold-rimmed chip with an arrow, and a tap on it goes
## where it says: the Armory, the Heroes screen, the Bone Drops, MODES (Curses, the Daily) or
## down the crypt. A tavern note over it (a tapped shield) is no chip.
var _goal_chip: Panel


func _goal_target() -> String:
	if not tavern_on or walking() or _note_until > 0.0 or _title_goal == null:
		return ""
	if not _title_goal.is_visible_in_tree() or _title_goal.text == "":
		return ""
	for line in _title_goal.text.split("\n"):
		if "Armory" in line:
			return "armory"
		if "Heroes screen" in line:
			return "heroes"
		if "Bone Drop" in line:
			return "drops"
		if "Curse" in line or line.begins_with("Daily streak"):
			return "modes"
		if line.begins_with("NEXT: beat") or line.begins_with("Today's first run"):
			return "play"
	return ""


func _place_goal_chip() -> void:
	var tgt := _goal_target()
	if _goal_chip == null:
		if tgt == "":
			return
		_make_goal_chip()
	_goal_chip.visible = tgt != ""
	if tgt == "":
		return
	var ls := _title_goal.label_settings
	var font: Font = ls.font if ls.font != null else _title_goal.get_theme_font("font")
	var wide := 0.0
	for line in _title_goal.text.split("\n"):
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x)
	var r := _title_goal.get_global_rect()
	wide = minf(wide, r.size.x)
	var cx := r.get_center().x
	var left := cx - wide * 0.5 - 16.0
	var right := cx + wide * 0.5 + 34.0   # (room for the arrow)
	var view := get_viewport().get_visible_rect().size.x
	if right > view - 4.0:
		left -= right - (view - 4.0)
		right = view - 4.0
	var par := (_goal_chip.get_parent() as Control).get_global_rect().position
	_goal_chip.position = Vector2(maxf(left, 4.0), r.position.y - 4.0) - par
	_goal_chip.size = Vector2(right - maxf(left, 4.0), r.size.y + 8.0)


func _make_goal_chip() -> void:
	var col := _title_goal.get_parent()
	var hp := col.get_parent()
	_goal_chip = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.04, 0.02, 0.84)
	sb.border_color = Color(1.0, 0.76, 0.3, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	_goal_chip.add_theme_stylebox_override("panel", sb)
	_goal_chip.mouse_filter = Control.MOUSE_FILTER_STOP
	hp.add_child(_goal_chip)
	hp.move_child(_goal_chip, col.get_index())   # (behind the words)
	_goal_chip.draw.connect(func():   # (an arrow at its right end: it goes somewhere)
		var y := _goal_chip.size.y * 0.5
		var x := _goal_chip.size.x - 18.0
		_goal_chip.draw_colored_polygon(PackedVector2Array([Vector2(x + 6.0, y), Vector2(x - 3.0, y - 8.0), Vector2(x - 3.0, y + 8.0)]), Color(1.0, 0.82, 0.42)))
	_goal_chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var tgt := _goal_target()
			if tgt == "drops":
				drops_pressed.emit()
			elif tgt != "":
				title_door(tgt)
			_goal_chip.accept_event())


## Shows corner `side` ("bar", "feats") or, with "", the room's middle and its title again.
## `rematch`: a beaten boss's trophy, with REMATCH beside BACK.
func tavern_corner(side: String, rematch := false) -> void:
	corner = side
	if _corner_box == null:
		return
	_corner_rematch.visible = rematch
	_corner_back.offset_left = -110 if not rematch else -234
	_corner_back.offset_right = 110 if not rematch else -6
	var holder := _title_box.get_child(0) as Control
	holder.visible = side == ""
	if side == "" and not _corner_box.visible:
		return
	if side != "" and not _corner_box.visible:
		# (BACK comes once the eyes have left CONTINUE: Jesse's recording has it on top of the sign)
		for b: Button in [_corner_back, _corner_rematch]:
			b.modulate.a = 0.0
			var tb := b.create_tween()
			tb.tween_interval(0.28)
			tb.tween_property(b, "modulate:a", 1.0, 0.14)
	_corner_box.visible = side != ""
	if side == "":   # (the title's words come back once the eyes are nearly home)
		holder.modulate.a = 0.0
		var tw := holder.create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(holder, "modulate:a", 1.0, 0.2)
	_corner_head.text = {"bar": "THE TALLY", "feats": "FEATS"}.get(side, "")
	# (19zh, five critics on 19zd: "the corner's name shows twice", here and on the board's own
	# sign in the room) the room's sign says it; the line about it stays
	_corner_head.visible = false
	_corner_note.text = {"bar": "Your records, chalked up by the barkeep.", "feats": "One prize for every Feat you win. Tap one."}.get(side, "")
	corner_note(_corner_note.text)


## Big gold words over a close look, till the eyes move on: a new trophy hung.
func corner_title(text: String) -> void:
	if _corner_head == null:
		return
	_corner_head.text = text
	_corner_head.visible = true
	_corner_head.label_settings.font_size = 54
	_corner_head.pivot_offset = Vector2(_corner_head.size.x * 0.5, 30.0)
	_corner_head.scale = Vector2(1.6, 1.6)
	_corner_head.create_tween().tween_property(_corner_head, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func corner_note(text: String) -> void:
	if _corner_note == null:
		return
	var close := BoneTavern.is_close(corner)
	_corner_note.text = "" if close else text
	_close_note.visible = close and text != ""
	if close and text != "":
		var ls := _close_note.label_settings
		var wide := 0.0
		for line in text.split("\n"):
			wide = maxf(wide, (ls.font if ls.font != null else _close_note.get_theme_font("font")).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x + 44.0)
		wide = minf(wide, minf(get_viewport().get_visible_rect().size.x - 32.0, 620.0))
		_close_note.text = text
		_close_note.offset_left = -wide * 0.5
		_close_note.offset_right = wide * 0.5
		_close_note.offset_top = -166


## The signs to stand in the room: each title button shown now, where it is on the screen,
## its words and its tag.
func title_props() -> Array:
	var out := []
	if not tavern_on or not _title_box.visible:
		return out
	var add := func(id: String, b: Control, text: String, sub: String, tag: Label) -> void:
		if b.is_visible_in_tree():
			out.append({"id": id, "rect": b.get_global_rect(), "text": text, "sub": sub,
					"tag": tag.text.trim_suffix(" MODE") if tag != null and tag.visible and not tag.text.begins_with("NEW: HARD") else ""})   # (that news is the lantern's here)
	add.call("continue", _title_cont_btn, "CONTINUE", _continue_where.text, null)
	var floor_line := _title_play_floor.text if _title_play_floor.visible else ""
	add.call("play", _title_play, _title_play.text, floor_line, _title_play_badge)
	add.call("quick", _title_quick, _title_quick.text, "", null)
	add.call("start", _title_start, _title_start.text, "", null)
	# (19zg, the critics on 19zd: "PASS reads like skip"; its tag was too small to read)
	add.call("pass", _title_pass_row, "CRYPT\nPASS", "", _title_pass_badge)
	for e: Dictionary in out:
		e["look"] = e.id
		if e.id == "play":
			# (five critics on 19w: "NEW RUN is the biggest green slab and it throws the saved
			# run away"): beside CONTINUE it is plain oak, and it asks first (ask_give_up)
			if _title_continue.visible:
				e["look"] = "plain"
				var t := str(e.text)
				e.text = "NEW\nRUN"
				if ": " in t and str(e.sub) == "":   # (19zg: "NEW RUN: FLOOR 3" was a line of small words)
					e.sub = t.get_slice(": ", 1).capitalize()
	return out


## The hard mode's switch for the tavern's lantern: [open yet, on, not looked at yet].
var _hard_open := false
var _hard_on := false
var _hard_news := false

func title_hard() -> Array:
	return [tavern_on and _hard_open, _hard_on, _hard_news and loud == "hard"]


## Where the hero's name stands over the title's signs (the Book of Forms stands beside it), or none.
func title_name_rect() -> Rect2:
	return _title_hero.get_global_rect() if tavern_on and _title_box.visible and _title_hero.is_visible_in_tree() else Rect2()


## Where the trapdoor opens: the gap left for it in front of the main sign, or none.
func title_hatch() -> Rect2:
	if _hatch_gap != null and _hatch_gap.is_visible_in_tree():
		return _hatch_gap.get_global_rect()
	return Rect2()


## Five critics on the tavern (Dec 21 2026, build 19w): one big sign, the rest small, and a gap in
## front of the main sign where the trapdoor opens (they "could not find the trapdoor behind the
## signs"). 19zr (Jesse: "Calmer button layout"; critics: "one fixed play block for PLAY and
## CONTINUE"): one arrangement, with a run saved or not. The big sign in the middle is PLAY or
## CONTINUE, at one place and size; QUICK is on its left, CHANGE FLOOR or NEW RUN on its right;
## the trapdoor under it, with CRYPT PASS (while there is one) standing beside the hole.
var _hatch_gap: Control
var _shop_open := false
const HATCH_GAP := 84.0
const MAIN_SIGN := Vector2(288, 96)
const SIDE_SIGN := Vector2(98, 78)
const SIDE_SIGN_BIG := Vector2(110, 90)   # (the Big text setting)


## (19zu: the hero's name follows Big text too, as far as the screen is wide)
func _size_title_hero() -> void:
	var wide := _title_box.size.x
	if wide <= 0.0:
		return
	var ls := _title_hero.label_settings
	var font: Font = ls.font if ls.font != null else _title_hero.get_theme_font("font")
	var w := font.get_string_size(_title_hero.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	ls.font_size = clampi(int(26.0 * wide * 0.93 / maxf(w, 1.0)), 20, 26 if TextSize.scale <= 1.0 else 31)


func _tavern_layout() -> void:
	if _title_play == null or _hatch_gap == null:
		return
	var cont := _title_continue.visible
	# CONTINUE stands in PLAY's place in the row; out of the tavern it is over the row
	var cont_home: Control = _title_small_row if tavern_on else _title_bottom
	if _title_continue.get_parent() != cont_home:
		_title_continue.get_parent().remove_child(_title_continue)
		cont_home.add_child(_title_continue)
		cont_home.move_child(_title_continue, (_title_play if tavern_on else _title_small_row).get_index())
	_continue_where.visible = not tavern_on   # (on the sign)
	var by_hole := tavern_on and _title_pass_row.visible and not _title_start.visible
	var want: Control = _hatch_gap if by_hole else _title_shop_row
	if _title_pass_row.get_parent() != want:
		_title_pass_row.get_parent().remove_child(_title_pass_row)
		want.add_child(_title_pass_row)
		if not by_hole:
			want.move_child(_title_pass_row, 0)
	_hatch_gap.visible = tavern_on
	if _title_lamp.get_parent() == null:
		_hatch_gap.add_child(_title_lamp)
	_title_lamp.visible = tavern_on and _hard_open and not walking()
	_title_lamp.anchor_left = 0.5
	_title_lamp.anchor_right = 0.5
	_title_lamp.anchor_top = 1.0
	_title_lamp.anchor_bottom = 1.0
	_title_lamp.offset_left = -MAIN_SIGN.x * 0.5 - 24.0
	_title_lamp.offset_right = _title_lamp.offset_left + 112.0
	_title_lamp.offset_top = -80.0
	_title_lamp.offset_bottom = 6.0
	_title_play.clip_text = tavern_on and cont   # (unseen: its long words must not widen NEW RUN's sign)
	_title_cont_btn.custom_minimum_size = MAIN_SIGN if tavern_on else Vector2(300, 86)
	var side := (SIDE_SIGN if TextSize.scale <= 1.0 else SIDE_SIGN_BIG) if tavern_on else Vector2(104, 92)
	for b: Control in [_title_quick, _title_start]:
		b.custom_minimum_size = side
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER if tavern_on else Control.SIZE_FILL
	_title_lpad.custom_minimum_size.x = side.x
	_title_rpad.custom_minimum_size.x = side.x
	_title_play.size_flags_vertical = Control.SIZE_SHRINK_CENTER if tavern_on else Control.SIZE_FILL
	if not tavern_on:
		_title_play.custom_minimum_size.y = 92.0
		_title_shop_row.visible = _shop_open
		return
	_title_play.custom_minimum_size = side if cont else MAIN_SIGN
	_size_title_hero()
	_title_lpad.visible = not _title_quick.visible
	_title_rpad.visible = not cont and not _title_start.visible
	_title_spacer.visible = false
	if by_hole:
		_title_pass_row.anchor_left = 0.5
		_title_pass_row.anchor_right = 0.5
		_title_pass_row.anchor_top = 1.0
		_title_pass_row.anchor_bottom = 1.0
		_title_pass_row.offset_left = MAIN_SIGN.x * 0.5 - 16.0   # (clear of the screen's edge: it stands nearer than the row)
		_title_pass_row.offset_right = _title_pass_row.offset_left + side.x
		_title_pass_row.offset_top = -70.0
		_title_pass_row.offset_bottom = 0.0
	_title_shop_row.visible = _shop_open and not by_hole and _title_pass_row.visible


## A door's tag in the room (UPGRADE, NEW LOOKS, DAILY READY), or "".
func title_door_tag(id: String) -> String:
	var l: Label = {"heroes": _title_heroes_badge, "armory": _title_armory_badge, "modes": _title_modes_badge}.get(id)
	if l == null or not l.visible or not (l.get_parent() as Control).visible:
		return ""
	return l.text


## Bone Tavern (Dec 21 2026): a short line in the gold goal line's place over the title, for
## a tapped plaque or a new head on the wall (fight tips sit under the title and never show).
var _note_until := 0.0
var _note_keep := ""


## The NEXT line and the hero's name, away while they climb out of the trapdoor through them.
func title_words(on: bool) -> void:
	for c: CanvasItem in [_title_goal, _title_hero, _goal_chip]:
		if c == null:
			continue
		if on:
			c.create_tween().tween_property(c, "self_modulate:a", 1.0, 0.3)
		else:
			c.self_modulate.a = 0.0


## PLAY in the tavern: the logo and the buttons clear off while the hero goes down the stairs.
func title_dive(on: bool) -> void:
	var holder := _title_box.get_child(0) as Control
	if on:
		holder.create_tween().tween_property(holder, "modulate:a", 0.0, 0.15)
	else:
		holder.modulate.a = 1.0


## (19zs: "Empty plaque: beat Krampus" stayed up while the cat, the barkeep and the fire
## answered) the next tap in the room ends a note early.
func end_title_note() -> void:
	if walking():
		pad.end_note()
		return
	if _note_until <= 0.0 or _title_goal == null:
		return
	_note_until = 0.0
	_title_goal.text = _note_keep
	_title_goal.visible = _note_keep != ""


func title_note(text: String, seconds := 3.0) -> void:
	if _title_goal == null or not _title_box.visible:
		return
	if walking():
		pad.note(text, seconds)
		return
	if _note_until <= 0.0:
		_note_keep = _title_goal.text
	_title_goal.text = text
	_title_goal.visible = true
	_title_goal.modulate = Color(1.6, 1.5, 1.2)
	var tw := create_tween()
	tw.tween_property(_title_goal, "modulate", Color.WHITE, 0.45)
	var until := Time.get_ticks_msec() / 1000.0 + seconds
	_note_until = until
	_place_title_band()
	await get_tree().create_timer(seconds).timeout
	if _note_until != until:
		return
	_note_until = 0.0
	_title_goal.text = _note_keep
	_title_goal.visible = _note_keep != ""
	_place_title_band()


## The Bone Tavern: a door in the room was tapped; it does what its title button does (the
## button's own checks too), or says why it is shut.
func title_door(id: String) -> void:
	if not _title_box.visible or title_covered() or covers_world():
		return
	var b: Button = {"play": _title_play, "heroes": _title_heroes, "armory": _title_armory, "modes": _title_modes_row}.get(id)
	if id == "play" and tavern_on and _title_continue.visible:
		b = _title_cont_btn   # (the trapdoor opens in front of CONTINUE: down it is the saved run)
	# (in the tavern the row of HEROES, ARMORY and MODES is folded away: the doors are theirs)
	var shown := b != null and (b.is_visible_in_tree() or (tavern_on and b != _title_play and b.visible and _shop_open))
	if shown and not b.disabled:
		b.pressed.emit()
	elif id == "heroes" or id == "armory":
		title_note("Finish the tutorial to open Heroes and the Armory", 3.0)
	elif id == "modes":
		title_note("Finish the tutorial to open the other ways to play" if Game.first_run_pending() else "More ways to play go up here soon. Play one more run!", 3.0)


## A finger on the tavern: lifted where it came down it is a tap, drawn sideways it is a swipe.
## (Ten critics, Dec 22 2026: a swipe that began on the MODES board opened MODES, and swiping
## toward the TALLY and FEATS arrows did nothing. The tap was read as the finger came down.)
const TAP_SLIP := 26.0
const SWIPE_MIN := 60.0
var _world_from := Vector2.INF

func _world_touched(at: Vector2, down: bool) -> void:
	if down:
		_world_from = at
		return
	if _world_from == Vector2.INF:
		return
	var from := _world_from
	var d := at - from
	_world_from = Vector2.INF
	if d.length() <= TAP_SLIP:
		title_world_tapped.emit(from)
	elif absf(d.x) >= SWIPE_MIN and absf(d.x) > absf(d.y) * 1.4:
		title_world_swiped.emit(int(signf(d.x)))


## The two corners can be looked into now (their tabs show).
func corners_open() -> bool:
	return _corner_l != null and _corner_l.is_visible_in_tree()


func _build_title() -> void:
	_title_box = overlay(Color(0.01, 0.01, 0.03, 0.55))
	add_child(_title_box)
	_title_box.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:   # (a touch arrives as this too)
			_world_touched(_title_box.get_global_transform() * (e.position as Vector2), e.pressed))
	var spot := Shader.new()
	spot.code = TITLE_SPOT_CODE
	_title_spot = ShaderMaterial.new()
	_title_spot.shader = spot
	_title_box.material = _title_spot
	# The hero stands in the middle of the screen, so the words sit above them (anchored
	# to the top) and the buttons below (anchored to the bottom), on any phone shape.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(holder)
	_title_box.add_child(holder)
	# Sound, screen shake, vibration and reports can be set before the first run too.
	# Version 342 (visual review fix 6): a gear, not a word, so the top bar has room for the
	# Crypt Pass and the middle of the screen stays the hero's.
	# (Dec 21, five critics on 19w: "the top bar is four styles"): the gear is gold like
	# REWARDS beside it, and the coins sit on a dark plate with the same gold rim
	var settings := button(" ", 18, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	settings.custom_minimum_size = Vector2(66, 66)
	settings.position = Vector2(20, 20)
	settings.draw.connect(func(): _draw_gear(settings))
	settings.pressed.connect(func(): show_settings(true))
	holder.add_child(settings)
	# REWARDS (version 116): the Bone Road, Bone Drops, Feats and Records in one place, so
	# the returning title has 7 buttons, not 9.
	var records := button("REWARDS", 17, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	records.custom_minimum_size = Vector2(122, 66)
	records.position = Vector2(96, 20)
	records.pressed.connect(func(): show_rewards(true))
	holder.add_child(records)
	_rewards_badge = _badge_pill("")
	_rewards_badge.offset_left = -84
	records.add_child(_rewards_badge)
	_title_records = records
	_title_settings = settings
	# The Crypt Pass sits in the top bar (version 342), its deal tag hanging under it.
	# Version 623 (review of 609, fix 4: "cut the buttons to PLAY plus one row"; the top to one
	# strip): the Crypt Pass is in the row of HEROES, ARMORY and MODES now, gold, first in it,
	# its deal tag over its top edge.
	var pass_button := button("PASS", 21, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	pass_button.custom_minimum_size = Vector2(118, 72)
	pass_button.pressed.connect(func(): pass_pressed.emit())
	_title_pass_badge = _deal_pill()
	_title_pass_badge.label_settings.font_size = 13
	_title_pass_badge.anchor_left = 0.0
	_title_pass_badge.anchor_right = 0.0
	_title_pass_badge.offset_left = -6
	_title_pass_badge.offset_right = 110
	_title_pass_badge.offset_top = -14
	_title_pass_badge.offset_bottom = 8
	pass_button.z_index = 1   # (its tag hangs over the next button's corner)
	_title_pass_badge.grow_horizontal = Control.GROW_DIRECTION_END
	pass_button.add_child(_title_pass_badge)
	_title_pass_row = pass_button
	_place_title_buttons()
	var top := VBoxContainer.new()
	_title_top = top
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 30
	top.add_theme_constant_override("separation", 10)
	holder.add_child(top)
	var coin_end := HBoxContainer.new()
	coin_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_end.alignment = BoxContainer.ALIGNMENT_END
	top.add_child(coin_end)
	var coin_plate := PanelContainer.new()
	coin_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cp := StyleBoxFlat.new()
	cp.bg_color = Color(0.12, 0.08, 0.04, 0.88)
	cp.border_color = GOLD.darkened(0.15)
	cp.set_border_width_all(3)
	cp.set_corner_radius_all(18)
	cp.content_margin_left = 14
	cp.content_margin_right = 16
	cp.content_margin_top = 6
	cp.content_margin_bottom = 6
	coin_plate.add_theme_stylebox_override("panel", cp)
	coin_end.add_child(coin_plate)
	_title_coins = coin_row(24, coin_plate)
	(_title_coins.get_parent() as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	# Version 623 (12-critic review of 609, fix 4: "a dev 'Build 2026-12-03zo' string shows
	# on every title: it reads as a menu, not key art"): the build line is in Settings now,
	# under the menu (its 7 taps for a test phone with it).
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 40)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (hard-pass fix 2: it sat over the lower edge of SETTINGS and REWARDS and ate their taps)
	top.add_child(gap)
	_title_gap = gap
	_title_logo = logo_rect()
	top.add_child(_title_logo)
	# The Blood Moon (events.gd): the event's banner under the logo while it's on, and a
	# countdown to it the week before.
	# Version 342: a slim strip above the logo, not a big card over the hero's head.
	# Version 623 (review of 609, fix 4: "put REWARDS and the event in one slim strip"): the
	# event is a chip in the top row, beside REWARDS (placed each frame, _place_title_chip).
	_title_event = EventArt.Banner.new()
	_title_event.chip()
	_title_event.visible = false
	_title_event.pressed.connect(func(): event_pressed.emit())
	holder.add_child(_title_event)
	# (Round-2 Archero 2 review fix 3: "the free Daily is the best come-back hook and it is two
	# taps deep, under MODES") today's Daily on the lobby's left, under the logo, with the
	# week's days; a tap opens it (placed each frame, _place_title_daily).
	_title_daily = DailyTile.new()
	_title_daily.visible = false
	_title_daily.pressed.connect(func(): daily_pressed.emit())
	_title_daily_tag = _badge_pill("PLAY")
	_title_daily_tag.label_settings.font_size = 16
	_title_daily_tag.offset_left = -70
	_title_daily_tag.offset_right = 8
	_title_daily_tag.offset_top = -12
	_title_daily_tag.offset_bottom = 12
	_title_daily.add_child(_title_daily_tag)
	holder.add_child(_title_daily)
	_title_hint = label("Drag to move. Lift to shoot.", 20, Color(0.85, 0.85, 0.9))   # (the hero's own verb: refresh_title)
	top.add_child(_title_hint)
	# Said up front, so nobody is surprised when the free floors end.
	_title_free = label("Free to try: floors 1-%d. The Crypt Pass opens the rest." % Store.FREE_FLOORS, 17, Color(0.95, 0.78, 0.45))
	top.add_child(_title_free)
	_title_best = label("", 18, Color(0.7, 0.7, 0.8))
	top.add_child(_title_best)
	# The Bone Road's bar (bone_road.gd): bones so far, and the next reward.
	# Side by side, so the hero below stays in view on short phones.
	_title_road = RoadScreen.Bar.new()
	_title_road.custom_minimum_size = Vector2(250, 64)
	_title_road.pressed.connect(func(): road_pressed.emit())
	# Bone Drops waiting to be opened (drops.gd).
	_title_drops = _drop_button()
	_title_drops.custom_minimum_size = Vector2(240, 64)
	_title_drops.add_theme_font_size_override("font_size", 17)
	var row := _pair(_title_road, _title_drops)
	(row as HBoxContainer).add_theme_constant_override("separation", 10)
	row.visible = false   # (in the REWARDS screen now)
	_title_rewards_row = row
	top.add_child(row)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_top = -40
	col.offset_bottom = -40
	col.add_theme_constant_override("separation", 16)
	# Version 597 (review of 582, fix 9: "clear a dark band behind the NEXT and name lines"):
	# they sat on the floor's bones and skulls. A soft dark band, full width, fading out above
	# and below, sits behind just those two lines (placed each frame, _place_title_band).
	var band := TextureRect.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var gt := GradientTexture2D.new()
	gt.width = 4
	gt.height = 64
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	gr.colors = PackedColorArray([Color(0.02, 0.01, 0.02, 0.0), Color(0.02, 0.01, 0.02, 0.74), Color(0.02, 0.01, 0.02, 0.74), Color(0.02, 0.01, 0.02, 0.0)])
	gt.gradient = gr
	band.texture = gt
	band.visible = false
	# (build 960: in the tavern it fades out to its sides too, or it buried the Book of Forms)
	var sides := Shader.new()
	sides.code = """shader_type canvas_item;
uniform float side = 0.0;
void fragment() {
	if (side > 0.0) COLOR.a *= smoothstep(0.0, side, UV.x) * smoothstep(1.0, 1.0 - side, UV.x);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sides
	band.material = sm
	holder.add_child(band)
	_title_band = band
	holder.add_child(col)
	_title_bottom = col
	# Gold lines under the hero, just above PLAY: why to play today and what's next.
	_title_goal = label("", 18, Color(1.0, 0.82, 0.42))
	col.add_child(_title_goal)
	_title_hero = label("", 26, Color(0.75, 0.85, 1.0))
	col.add_child(_title_hero)
	_title_spacer = Control.new()
	_title_spacer.custom_minimum_size = Vector2(0, 24)
	col.add_child(_title_spacer)
	# A saved run (run_save.gd) can be picked up again.
	var cont_col := VBoxContainer.new()
	cont_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont_col.add_theme_constant_override("separation", 2)
	var cont := button("CONTINUE", 36, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	cont.custom_minimum_size = Vector2(300, 86)
	cont.pressed.connect(func(): continue_pressed.emit())
	_title_cont_btn = cont
	cont_col.add_child(_centered(cont))
	_continue_where = label("", 17, Color(0.95, 0.85, 0.6))
	cont_col.add_child(_continue_where)
	_title_continue = cont_col
	col.add_child(cont_col)
	var play := button("PLAY", 38, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
	play.custom_minimum_size = Vector2(300, 92)
	play.pressed.connect(func(): _guarded(play, play_pressed))
	_title_play = play
	_title_play_badge = _badge_pill("HARD MODE")
	_title_play_badge.offset_left = -84
	play.add_child(_title_play_badge)
	# Dec 29 2026 (thirty new players: "a free hard mode after the first win"): Heroic was only
	# in MODES, behind the floor 5 boss. Its switch sits on PLAY itself from the floor 2 boss on.
	_title_heroic = Game.Wakes.Switch.new()
	_title_heroic.anchor_left = 1.0
	_title_heroic.anchor_right = 1.0
	_title_heroic.anchor_top = 0.5
	_title_heroic.anchor_bottom = 0.5
	_title_heroic.offset_left = -Game.Wakes.Switch.SIZE - 10
	_title_heroic.offset_right = -10
	_title_heroic.offset_top = -Game.Wakes.Switch.SIZE * 0.5 - 1
	_title_heroic.offset_bottom = Game.Wakes.Switch.SIZE * 0.5 - 1
	_title_heroic.visible = false
	_title_heroic.pressed.connect(func(): heroic_pressed.emit())
	play.add_child(_title_heroic)
	# (in the tavern it is the lantern by the trapdoor, and this, unseen, takes its tap)
	_title_lamp = Button.new()
	_title_lamp.focus_mode = Control.FOCUS_NONE
	_title_lamp.modulate.a = 0.0
	_title_lamp.visible = false
	_title_lamp.pressed.connect(func(): heroic_pressed.emit())
	# Version 309: which floor a new run starts on, once floor 3 has been reached (a tap
	# goes on to the next open floor, then back to floor 1).
	# Version 623 (12-critic review of 609, fix 4: "cut the buttons to PLAY plus one row"): it
	# and QUICK PLAY are small square buttons on either side of PLAY, in PLAY's own row (they
	# were a row of their own under it).
	var start := button("START\nFLOOR 1 >", 16, Color(0.1, 0.09, 0.12, 0.95), Color(0.55, 0.5, 0.45))   # (slate: a quiet choice)
	start.custom_minimum_size = Vector2(104, 92)
	# Round-2 Archero 2 review (Dec 10 2026: "START FLOOR 3 > looks like a label; does PLAY
	# start floor 1? Two start buttons"): PLAY names the floor it starts on, and this is a
	# real (slate) button that changes it.
	paint(start, "slate")
	_title_play_floor = label("", 20, Color(1.0, 0.95, 0.8))
	chunky(_title_play_floor.label_settings)   # (the button's own inked look, readable on green)
	_title_play_floor.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_title_play_floor.offset_top = -38
	_title_play_floor.offset_bottom = -12
	_title_play_floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_play_floor.visible = false
	play.add_child(_title_play_floor)
	start.pressed.connect(func(): start_floor_pressed.emit())
	start.visible = false
	_title_start = start
	# Version 310 (short sessions, part 2): QUICK PLAY beside it, two rooms and a boss.
	var quick := button("QUICK\n2 MIN", 17, Color(0.25, 0.1, 0.6, 0.95), Color(0.85, 0.7, 1.0))   # (purple)
	quick.custom_minimum_size = Vector2(104, 92)
	quick.pressed.connect(func(): quick_pressed.emit())   # (no guard: a saved run stays saved)
	quick.visible = false
	_title_quick = quick
	var prow := HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_theme_constant_override("separation", 8)
	_title_lpad = Control.new()
	_title_lpad.custom_minimum_size = Vector2(104, 0)
	_title_lpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_rpad = Control.new()
	_title_rpad.custom_minimum_size = Vector2(104, 0)
	_title_rpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(quick)
	prow.add_child(_title_lpad)
	prow.add_child(play)
	prow.add_child(_title_rpad)
	prow.add_child(start)
	_title_small_row = prow
	col.add_child(prow)
	_hatch_gap = Control.new()
	_hatch_gap.custom_minimum_size = Vector2(0, HATCH_GAP)
	_hatch_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hatch_gap.visible = false
	col.add_child(_hatch_gap)
	# Version 342: HEROES, ARMORY and MODES in one row (two rows of big buttons covered the
	# hero's feet; the Pass moved to the top bar).
	var heroes := button("HEROES", 21)
	heroes.custom_minimum_size = Vector2(152, 72)
	_title_lowrow = [pass_button, heroes]
	heroes.pressed.connect(func(): heroes_pressed.emit())
	_title_heroes = heroes
	# A gold tag when a hero has new looks to try on the Style screen.
	_title_heroes_badge = _badge_pill("NEW LOOKS")
	heroes.add_child(_title_heroes_badge)
	var armory := button("ARMORY", 21)
	armory.custom_minimum_size = Vector2(152, 72)
	armory.pressed.connect(func(): armory_pressed.emit())
	_title_armory = armory
	_title_armory_badge = _badge_pill("UPGRADE")
	armory.add_child(_title_armory_badge)
	_title_shop_row = _pair(heroes, armory)
	(_title_shop_row as HBoxContainer).add_theme_constant_override("separation", 8)
	_title_shop_row.add_child(pass_button)
	_title_shop_row.move_child(pass_button, 0)
	_title_lowrow.append(armory)
	col.add_child(_title_shop_row)
	# MODES holds the Daily Crypt, Curses and the tutorial run; then the Crypt Pass.
	var modes := button("MODES", 21)
	modes.custom_minimum_size = Vector2(152, 72)
	modes.pressed.connect(func(): modes_pressed.emit())   # (the Bone Tavern: the hero walks to its door first)
	# A little gold tag when today's Daily Crypt is waiting.
	_title_modes_badge = _badge_pill("DAILY READY")
	modes.add_child(_title_modes_badge)
	_title_shop_row.add_child(modes)
	_title_modes_row = modes
	_title_lowrow.append(modes)
	_title_lock = label("Finish the tutorial to open\nHeroes and the Armory", 20, Color(0.7, 0.68, 0.62))
	col.add_child(_title_lock)


## The gold OPEN BONE DROP button (title and end screens), hidden until one is earned.
func _drop_button() -> Button:
	var b := button("OPEN BONE DROP", 22, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	b.custom_minimum_size = Vector2(320, 64)
	b.visible = false
	b.pressed.connect(func(): drops_pressed.emit())
	return b


## Shows or hides the OPEN BONE DROP buttons for `n` waiting drops.
func set_drops(n: int) -> void:
	for b in [_title_drops, _end_drop]:
		b.visible = n > 0
		b.text = "OPEN BONE DROP" if n == 1 else "OPEN %d BONE DROPS" % n
	if _end_prizes.has_kind("drops"):
		_end_drop.visible = false
		_end_prizes.set_drops(n)
	if _rewards_box and (_rewards_box.visible or _title_box.visible):
		refresh_rewards()
	_fit_end_soon()


## The Bone Drop screen (drop_screen.gd); `opener` opens one and returns what was inside.
func open_drops(n: int, opener: Callable) -> void:
	_drops.opener = opener
	_drops.open_screen(n)
	_park_toast()   # v218


## The Bone Road screen (road_screen.gd), filled from `cfg`.
func open_road(cfg: ConfigFile) -> void:
	_road.open_road(cfg)


func close_road() -> void:
	if _road.visible:
		_road.visible = false
		road_closed.emit()


func road_visible() -> bool:
	return _road.visible


func close_drops() -> void:
	_drops.close()


func back_drops() -> void:
	_drops.back()


func drops_visible() -> bool:
	return _drops.visible


## Daily Crypt, Curses and the tutorial run, all behind MODES on the title screen.
## The screens they open sit on top, so BACK from them lands here again.
const MODES_TUT_W := 240.0   # "Replay tutorial", in the bottom-right corner

func _build_modes() -> void:
	_modes_box = overlay(Color(0.03, 0.02, 0.05, 0.95), "gate")
	add_child(_modes_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 20
	col.offset_right = -20
	col.offset_top = 24
	col.offset_bottom = -24
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	_modes_box.add_child(col)
	col.add_child(label("MODES", 46, Color(1, 0.85, 0.55)))
	col.add_child(label("More ways to run the crypt.", 18, Color(0.8, 0.8, 0.85)))
	# Boss Rush (Dec 16 2026) made it five cards: they sit in a scrolling window, so a 9:16
	# phone scrolls them instead of squeezing them under BACK; a tall phone still fits all five.
	var scroll := ScrollContainer.new()
	col.add_child(scroll_window(scroll))
	var cards := VBoxContainer.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 8)
	scroll.add_child(cards)
	var race := _mode_card("race", "CRYPT RACE", RaceScreen.TEAL, func(): race_pressed.emit())
	cards.add_child(race[0])
	_mode_race_line = race[1]
	_mode_race_tag = race[2]
	var weekly := _mode_card("weekly", "WEEKLY CRYPT", WEEKLY_COL, func(): weekly_pressed.emit())
	cards.add_child(weekly[0])
	_mode_weekly_line = weekly[1]
	_mode_weekly_tag = weekly[2]
	# (Dec 23 2026) the week's three mugs on its card, the ones won
	var shelf := HBoxContainer.new()
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.add_theme_constant_override("separation", -4)
	shelf.position = Vector2(14, 12)
	for tier in [1, 2, 3]:
		var mug := TextureRect.new()
		mug.texture = load(Weekly.MUG_PIC % tier)
		mug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mug.custom_minimum_size = Vector2(46, 46)
		mug.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shelf.add_child(mug)
		_mode_weekly_mugs.append(mug)
	(weekly[0] as Control).add_child(shelf)
	var rush := _mode_card("rush", "BOSS RUSH", RUSH_COL, func(): rush_pressed.emit())
	cards.add_child(rush[0])
	_mode_rush_line = rush[1]
	_mode_rush_tag = rush[2]
	var daily := _mode_card("daily", "DAILY CRYPT", GOLD, func(): daily_pressed.emit())
	cards.add_child(daily[0])
	_mode_daily_text = daily[1]
	_mode_daily_tag = daily[2]
	var curses := _mode_card("curses", "CURSES", Color(0.95, 0.35, 0.4), func(): curses_pressed.emit())
	cards.add_child(curses[0])
	_mode_curses_line = curses[1]
	_mode_curses_tag = curses[2]
	_modes_tutorial = button("Replay tutorial", 20, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	_modes_tutorial.pressed.connect(func(): _guarded(_modes_tutorial, tutorial_pressed))
	var back := button("BACK", 26)
	back.pressed.connect(func(): show_modes(false))
	_frame(_modes_box, col, back)
	# Release check (Dec 16 2026): with the Weekly Crypt's fourth card the column no longer fit
	# a 9:16 phone and BACK sat on top of "Replay tutorial". The button now has the bottom-right
	# corner, level with BACK (moved clear of a notch with it, in the safe-area pass).
	_modes_tutorial.custom_minimum_size = Vector2(MODES_TUT_W, 72)
	_modes_tutorial.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_modes_tutorial.offset_left = -24 - MODES_TUT_W
	_modes_tutorial.offset_right = -24
	_modes_tutorial.offset_top = -96
	_modes_tutorial.offset_bottom = -24
	_modes_box.add_child(_modes_tutorial)


## A big mode button: a picture (art/ui/places/mode_<pic>.webp), the name, a line about it and a tag.
## Returns [button, line, tag].
func _mode_card(pic: String, title: String, col: Color, on_press: Callable) -> Array:
	var b := button("", 20, Color(0.12, 0.1, 0.16, 0.98), Color(col, 0.75))
	b.custom_minimum_size = Vector2(0, 160)   # 228 before the Crypt Race made it three cards, 200 before the Weekly Crypt made it four, 160 before Boss Rush made it five
	# Version 159: on a tall phone the cards share the empty space below them, and the
	# picture grows with its card, so the heroes' heads are no longer cut off.
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for state in ["normal", "pressed"]:
		var sb := b.get_theme_stylebox(state) as StyleBoxFlat
		sb.set_border_width_all(3)
	b.pressed.connect(on_press)
	# BUILD 2026-12-20t (Jesse: "Improve anything and everything that looks cheesy"): the picture
	# was a thin strip of flat shapes over the words; each mode is a sculpted place now that
	# fills its card, with the game's own heroes or bosses in it (art/ui/places/mode_*.webp),
	# and the words stand on its dark lower left.
	var img := PlacePic.new("mode_" + pic, Vector2(0.6, 0.42), 14.0, 1.12)
	full(img)
	img.offset_left = 3
	img.offset_right = -3
	img.offset_top = 3
	img.offset_bottom = -7   # (over the button's thick lower edge)
	b.add_child(img)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	full(m)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_END
	m.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	var t := label(title, 26, col.lightened(0.15), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(t)
	var line := label("", 15, Color(0.8, 0.8, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	texts.add_child(line)
	var tag := label("", 18, col)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Version 159: the tag (READY, LOCKED...) sits in a little pill of the card's colour.
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(col.darkened(0.6), 0.85)
	psb.border_color = Color(col, 0.8)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(14)
	psb.content_margin_left = 12
	psb.content_margin_right = 12
	psb.content_margin_top = 2
	psb.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", psb)
	pill.add_child(tag)
	h.add_child(pill)
	return [b, line, tag]


func show_modes(v: bool) -> void:
	if v and not _modes_box.visible:
		Sfx.play("click")
		Game.home_seen(HomeSteps.MODES)
	_modes_box.visible = v
	# The title's own buttons would show faintly through; hide them while MODES is open.
	_title_box.get_child(0).visible = not v
	if not v:
		return
	var owned := Store.owned()
	var cfg := Game._load_save()
	var theme := Curses.theme()
	# (v709: Marrow Monday's long line wrapped to two, which pushed the third line out under
	# the card's edge; a day line too long for one line now stands alone)
	# (round-2 Archero 2 review: Modes said "Start with Twin Shots" while the Daily said "Twin
	# Orbs": the day's hero names its own shot here too)
	var day_line := "%s: %s." % [theme.name, Heroes.shot_words(str(theme.text), Curses.daily_hero())]
	# (Archero 2 review fix 3) free, the same for everyone, and the Week Chest's days
	_mode_daily_text.text = day_line if day_line.length() > 48 else day_line + "\nFree, once a day · " + WeekChest.short_line(cfg)
	_mode_daily_tag.text = "READY" if Curses.official_open(cfg) else "PLAYED"
	_mode_weekly_line.text = Weekly.card_line(cfg)
	for i in _mode_weekly_mugs.size():
		_mode_weekly_mugs[i].visible = Weekly.mug(cfg) > i
	_mode_weekly_tag.text = "NEW" if Weekly.tries(cfg) == 0 else ("BEAT IT" if Weekly.cleared(cfg) else "CLEAR IT")
	if not Game.quick_open(cfg):
		_mode_weekly_line.text = "The same crypt for everyone all week.\nOpens after your first run."
		_mode_weekly_tag.text = "LOCKED"
	_mode_rush_line.text = BossRush.card_line(cfg, owned)
	_mode_rush_tag.text = "GO ON" if not BossRush.saved(owned).is_empty() else "NEW" if BossRush.tries(cfg) == 0 else ("BEAT IT" if BossRush.best_count(cfg, owned) > 0 else "RUSH!")
	if not Game.rush_open(cfg):
		_mode_rush_line.text = "Every boss back to back, against the clock.\nOpens after you beat the floor 1 boss."
		_mode_rush_tag.text = "LOCKED"
	var level := Curses.level_of(Curses.chosen(cfg, owned))
	_mode_curses_tag.text = "NEW" if Game.heroic_new() else ("LEVEL %d" % level if level > 0 else "OFF")
	if Race.unlocked(cfg):
		var t := Race.trophies(cfg)
		_mode_race_line.text = "Race a rival through the same crypt.\n%s League  ·  %d trophies" % [str(Race.league(t).name).capitalize(), t]
		_mode_race_tag.text = "NEW" if Race.stat(cfg, "races") == 0 else ("CLAIM!" if Race.road_ready(cfg) > 0 else "RACE")
	else:
		_mode_race_line.text = "Race a rival through the same crypt.\nOpens after %d floor 1 wins." % Race.UNLOCK_CLEARS
		_mode_race_tag.text = "LOCKED"
	# (v562, review of 552 fix 8: "free and open" here, "No curses on" there: Heroic is one
	# Curse among the others, said the same way on every screen)
	_mode_curses_line.text = ("Hard Mode is a free Curse: stronger skeletons,\n+%d%% coins. Each Curse adds to your score." % roundi(Curses.num("heroic", 1)) if Curses.unlocked("heroic", cfg)
			else "Turn on curses for harder runs, more score\nand rewards for your hero.")


## RECORDS on the title: lifetime bests and totals (rows of [name, value] from game.gd).
## 40-critic review of 759, fix 4 ("Records promises best runs but shows three numbers"):
## the totals panel, then YOUR HEROES: each hero's face, Mastery level, best score and
## deepest floor, in a scrolling window like the Armory's.
func _build_records() -> void:
	_records_box = overlay(Color(0.03, 0.02, 0.05, 0.95), "library")
	add_child(_records_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 28
	col.offset_right = -28
	col.offset_top = 24
	col.offset_bottom = -24
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	_records_box.add_child(col)
	col.add_child(label("RECORDS", 46, Color(1, 0.85, 0.55)))
	col.add_child(label("Your best runs, your heroes and your totals.", 18, Color(0.8, 0.8, 0.85)))
	var scroll := ScrollContainer.new()
	col.add_child(scroll_window(scroll))
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 12)
	scroll.add_child(inner)
	var panel := _records_panel()
	inner.add_child(panel)
	_records_grid = GridContainer.new()
	_records_grid.columns = 2
	_records_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_records_grid.add_theme_constant_override("h_separation", 12)
	_records_grid.add_theme_constant_override("v_separation", 10)
	panel.add_child(_records_grid)
	var hp := _records_panel()
	inner.add_child(hp)
	_records_heroes = VBoxContainer.new()
	_records_heroes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_records_heroes.add_theme_constant_override("separation", 8)
	hp.add_child(_records_heroes)
	_records_note = label("", 15, Color(0.65, 0.63, 0.7))
	col.add_child(_records_note)
	var back := button("BACK", 26)
	back.pressed.connect(func(): show_records(false))
	_frame(_records_box, col, back)


func _records_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Color(GOLD, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	return panel


## `heroes`: [{id, name, title, mastery, score, floor, locked}] (game.gd _open_records).
const REC_COL_W := {"BEST": 62.0, "FLOOR": 50.0, "DAILY": 62.0}


func show_records(v: bool, rows := [], note := "", heroes := []) -> void:
	_records_box.visible = v   # (_process hides the title's buttons behind it)
	if not v:
		return
	for c in _records_grid.get_children():
		c.free()
	for r: Array in rows:
		var what := label(str(r[0]), 21, Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.autowrap_mode = TextServer.AUTOWRAP_OFF
		_records_grid.add_child(what)
		var value := label(str(r[1]), 22, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		_records_grid.add_child(value)
	for c in _records_heroes.get_children():
		c.free()
	_records_heroes.get_parent().visible = not heroes.is_empty()
	if not heroes.is_empty():
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 6)
		var ht := label("YOUR HEROES", 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
		chunky(ht.label_settings)
		ht.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(ht)
		# (round-6 fix 6: DAILY, each hero's best Daily Crypt, filled from every Daily played; the
		# three columns are narrower so "Barbarian · Mastery 13" still fits on one line at 720)
		for cap: String in ["BEST", "FLOOR", "DAILY"]:
			var c := label(cap, 14, Color(0.75, 0.72, 0.8))
			c.autowrap_mode = TextServer.AUTOWRAP_OFF
			c.custom_minimum_size.x = REC_COL_W[cap]
			head.add_child(c)
		_records_heroes.add_child(head)
	for h: Dictionary in heroes:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		row.modulate.a = 0.6 if h.get("locked", false) else 1.0
		var face := HeroBadge.new()
		face.fixed_id = str(h.id)
		face.custom_minimum_size = Vector2(48, 48)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(face)
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override("separation", -2)
		var nm := label(str(h.name), 21, Color(1.0, 0.94, 0.84), HORIZONTAL_ALIGNMENT_LEFT)
		nm.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.add_child(nm)
		# (hard-pass fix 2: "Barbarian · Mastery 7 · boss beaten" ran the row off a 720 px
		# screen; it wraps to a second line instead, only between its parts)
		var parts := []
		for part: String in str(h.get("sub", "")).split(" · "):
			parts.append(part.replace(" ", "\u00a0"))
		var sub := label("\u00a0· ".join(parts), 15, Color(0.75, 0.72, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(sub)
		row.add_child(words)
		for k: String in ["score", "floor", "daily"]:
			var val := label(str(h.get(k, "-")), 18, GOLD if str(h.get(k, "-")) != "-" else Color(0.55, 0.53, 0.6))
			val.custom_minimum_size.x = REC_COL_W[{"score": "BEST", "floor": "FLOOR", "daily": "DAILY"}[k]]
			val.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(val)
		_records_heroes.add_child(row)
	_records_note.text = note
	_records_note.visible = note != ""


func records_visible() -> bool:
	return _records_box.visible


# ---------------------------------------------------------------- today's goals (version 311)

const TODAY_PICS := [["coins", 120.0], ["drop", 170.0]]

func _build_today() -> void:
	_today_box = overlay(Color(0.03, 0.02, 0.05, 1.0), "board")
	add_child(_today_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 28
	col.offset_right = -28
	col.add_theme_constant_override("separation", 14)
	_today_box.add_child(col)
	col.add_child(label("TODAY'S GOALS", 46, GOLD))
	col.add_child(label("Three new goals a day. Every run counts.", 18, Color(0.8, 0.78, 0.85)))
	_today_rows = VBoxContainer.new()
	_today_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_today_rows.add_theme_constant_override("separation", 12)
	col.add_child(_today_rows)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	# Version 363 (visual review v357 fix 5): what the Today Chest holds, as pictures: a heap of
	# coins and a Bone Drop.
	var inside := HBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", -10)
	col.add_child(inside)
	for pic: Array in TODAY_PICS:
		inside.add_child(LookShots.prize_rect(pic[0], pic[1]))
	# (Big text on a short phone, or a chest kept from yesterday: the page was too tall and its
	# last line stood behind BACK. The pictures give up height until it fits.)
	var fit := func():
		var over := col.get_combined_minimum_size().y - inside.get_combined_minimum_size().y + TODAY_PICS[1][1] - (_today_box.size.y - FRAME_TOP - FRAME_BOTTOM)
		var k := clampf(1.0 - over / TODAY_PICS[1][1], 0.4, 1.0)
		for i in TODAY_PICS.size():
			var px := roundf(float(TODAY_PICS[i][1]) * k)
			var pic := inside.get_child(i) as Control
			if absf(pic.custom_minimum_size.x - px) > 1.0:
				pic.custom_minimum_size = Vector2(px, px)
	col.minimum_size_changed.connect(fit)
	_today_box.resized.connect(fit)
	_today_chest = button("OPEN DAILY CHEST", 24, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	_today_chest.custom_minimum_size = Vector2(420, 78)
	_today_chest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_today_chest.pressed.connect(func(): today_chest_pressed.emit())
	col.add_child(_today_chest)
	_today_chest_note = label("", 18, Color(1.0, 0.85, 0.5))
	col.add_child(_today_chest_note)
	_today_clock = label("", 16, Color(0.65, 0.63, 0.7))
	col.add_child(_today_clock)
	var back := button("BACK", 26)
	back.pressed.connect(func(): show_today(false))
	_frame(_today_box, col, back)
	_today_box.visible = false


func show_today(v: bool) -> void:
	if v:
		Sfx.play("click")
		refresh_today()
	_today_box.visible = v
	if not v and _rewards_box.visible:
		refresh_rewards()


func today_visible() -> bool:
	return _today_box != null and _today_box.visible


## The three goal cards, each with its bar and a tick once it's done, and the chest.
func refresh_today() -> void:
	var cfg := Game._load_save()
	for c in _today_rows.get_children():
		c.free()
	for g: Dictionary in Today.goals(cfg):
		_today_rows.add_child(_today_card(g, Today.done(cfg, g), Today.progress_text(cfg, g),
			clampf(float(Today.have(cfg, g.id)) / maxf(float(g.need), 1.0), 0.0, 1.0)))
	var ready := Today.chest_ready(cfg)
	var opened := Today.chest_open(cfg)
	_today_chest.disabled = not ready
	_today_chest.text = "CHEST OPENED" if opened else "OPEN DAILY CHEST"
	_today_chest_note.text = "All done for today! Three new goals come tomorrow." if opened else \
		("Inside: %d coins and a Bone Drop" % Today.CHEST_COINS if ready else \
		"Finish all 3 to open it: %d coins and a Bone Drop" % Today.CHEST_COINS)
	_today_clock.text = "New goals in %s" % _clock_text(Curses.seconds_left())
	if TrustClock.held():   # (round-6 fix 4: a new day waits for Google's clock)
		_today_clock.text = "Offline: new goals come once you're online"
	var kept := Today.kept_line(cfg)   # (hard-pass fix 2: a chest left shut is opened at the reset)
	if kept != "" and not opened:
		_today_clock.text = kept + "\n" + _today_clock.text


func _today_card(g: Dictionary, done: bool, progress: String, k: float) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.16, 0.09, 0.97) if done else Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Color(0.5, 1.0, 0.6, 0.85) if done else Color(GOLD, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var what := label(("DONE  " if done else "") + str(g.text), 22, Color(0.6, 1.0, 0.65) if done else Color(0.95, 0.93, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(what)
	top.add_child(LookShots.prize_rect("coin", 30))   # (v363: the prize as a picture)
	var pay := label("+%d" % Today.GOAL_COINS, 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	pay.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(pay)
	var bar_row := HBoxContainer.new()
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_theme_constant_override("separation", 12)
	v.add_child(bar_row)
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = k
	bar.custom_minimum_size = Vector2(0, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	back.set_corner_radius_all(8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.95, 0.5) if done else Color(1.0, 0.75, 0.25)
	fill.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	bar_row.add_child(bar)
	var p := label(progress, 18, Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
	p.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.custom_minimum_size = Vector2(100, 0)
	bar_row.add_child(p)
	# Round-6 fix 6: the mode goal's card opens its mode (the Daily Crypt, the Crypt Race, the
	# event or a Quick Play) instead of leaving the player to find it.
	if not done and Today.is_mode(str(g.id)):
		var go := button("GO", 20, Color(0.12, 0.3, 0.16, 0.97), Color(0.6, 1.0, 0.65))
		go.custom_minimum_size = Vector2(92, 46)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var id := str(g.id)
		go.pressed.connect(func(): today_go.emit(id))
		bar_row.add_child(go)
	return panel


## After OPEN DAILY CHEST: the screen again, and a banner.
func today_opened(chest_coins: int) -> void:
	refresh_today()
	set_drops(Drops.waiting(Game._load_save()))
	banner("TODAY CHEST!  +%d coins  +1 Bone Drop" % chest_coins, GOLD)


## 18000 -> "5h 0m", 600 -> "10m".
static func _clock_text(seconds: int) -> String:
	var h := seconds / 3600
	var m := (seconds % 3600) / 60
	return "%dh %dm" % [h, m] if h > 0 else "%dm" % maxi(m, 1)


func modes_visible() -> bool:
	return _modes_box.visible


## The Heroes screen (hero_screen.gd).
func _build_heroes() -> void:
	_heroes_box = HeroScreen.new()
	add_child(_heroes_box)
	_heroes_box.pick.connect(func(id: String): hero_pick.emit(id))
	_heroes_box.trial.connect(func(id: String): hero_trial.emit(id))
	_heroes_box.closed.connect(func(): show_heroes(false))
	_heroes_box.mastery.connect(func(id: String): mastery_pressed.emit(id))
	_heroes_box.style.connect(func(id: String): style_pressed.emit(id))
	_heroes_box.feats.connect(func(id: String): feats_hero_pressed.emit(id))


## With a saved run waiting, starting a new one asks first, on a card of its own.
## (Build 979: it was the button itself saying "Tap again: new run" for 3 seconds. Three of
## thirty new players took the button for broken, and one lost a run on floor 3 to the Daily.)
func _guarded(_b: Button, sig: Signal) -> void:
	if not _title_continue.visible:
		sig.emit()
		return
	Sfx.play("click")
	if sig == daily_start:
		ask_give_up(sig.emit, "Starting today's Daily Crypt", "START THE DAILY")
	elif sig == tutorial_pressed:
		ask_give_up(sig.emit, "Starting the tutorial", "START THE TUTORIAL")
	else:
		ask_give_up(sig.emit, "Starting a new run", "START A NEW RUN")


var _give_box: ColorRect
var _give_text: Label
var _give_yes: Button
var _give_then := Callable()

func ask_give_up(then: Callable, what: String, yes: String) -> void:
	if _give_box == null:
		_give_box = overlay(Color(0.02, 0.01, 0.03, 0.94))
		add_child(_give_box)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 30
		col.offset_right = -30
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 20)
		_give_box.add_child(col)
		var head := label("GIVE UP YOUR RUN?", 40, GOLD)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(head)
		_give_text = label("", 24, Color(0.95, 0.92, 0.86))
		_give_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(_give_text)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 10)
		col.add_child(gap)
		var keep := button("KEEP MY RUN", 30)
		paint(keep, "green")
		keep.custom_minimum_size = Vector2(380, 92)
		keep.pressed.connect(func():
			Sfx.play("click")
			_give_box.visible = false)
		col.add_child(_centered(keep))
		_give_yes = button("", 24)
		paint(_give_yes, "red")
		_give_yes.custom_minimum_size = Vector2(380, 76)
		_give_yes.pressed.connect(func():
			_give_box.visible = false
			_give_then.call())
		col.add_child(_centered(_give_yes))
	_give_then = then
	_give_text.text = "Your saved run is waiting:\n%s\n\n%s ends it for good. You keep its coins." % [Game.continue_text(), what]
	_give_yes.text = yes
	move_child(_give_box, get_child_count() - 1)
	_give_box.visible = true


func give_up_visible() -> bool:
	return _give_box != null and _give_box.visible


func close_give_up() -> void:
	if _give_box != null:
		_give_box.visible = false


## Two buttons side by side, centred.
func _pair(a: Control, b: Control) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.add_child(a)
	row.add_child(b)
	return row


## Version 342: the title's settings gear, drawn on its button: eight teeth and a hole.
func _draw_gear(b: Control) -> void:
	var c := b.size * 0.5 - Vector2(0, 3)
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var tooth := fmod(i, 6.0) < 3.0
		pts.append(c + Vector2.from_angle(a) * (19.0 if tooth else 14.5))
	b.draw_colored_polygon(pts, Color.WHITE)
	pts.append(pts[0])
	b.draw_polyline(pts, INK, 3.0, true)
	b.draw_circle(c, 6.5, INK)


func _centered(c: Control) -> Control:
	var box := CenterContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(c)
	return box


func _build_end() -> void:
	_end_box = overlay(Color(0.02, 0, 0.02, 0.75))
	add_child(_end_box)
	_payout = preload("res://scripts/end_payout.gd").new()
	_end_box.add_child(_payout)
	# v479: the hero cheers again as the last coin lands in the purse
	_payout.connect("all_landed", func() -> void:
		if _end_hero != null and _end_box.visible:
			_end_hero.emote(["Cheer"]))
	var col := VBoxContainer.new()
	full(col)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 24)
	_end_box.add_child(col)
	_end_col = col
	_end_box.resized.connect(_fit_end)
	_end_title = label("", 60)
	col.add_child(_end_title)
	_end_close = CloseCall.new()
	_end_close.visible = false
	col.add_child(_end_close)
	_end_hero_box = Control.new()
	_end_hero_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_hero_box.custom_minimum_size = Vector2(400, 300)
	_end_hero_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_hero_box.draw.connect(_draw_end_rays)
	# (fix 5 of the Jan 1 2027 review: the hero up close in their look, bigger, knees up)
	_end_hero = HeroStage.new(Vector2(320, 320))
	_end_hero.soft_edge = true
	_end_hero.portrait = true
	_end_hero.custom_minimum_size = Vector2(320, 320)
	_end_hero.size = Vector2(320, 320)
	_end_hero.position = Vector2(40, -14)
	_end_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_hero_box.add_child(_end_hero)
	_end_hero_box.visible = false
	_end_mug = TextureRect.new()   # (Dec 23 2026) the mug a Weekly Crypt win pays, beside the hero
	_end_mug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_end_mug.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_end_mug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_mug.size = Vector2(124, 124)
	_end_mug.position = Vector2(300, 130)
	_end_mug.pivot_offset = _end_mug.size * Vector2(0.45, 0.95)
	_end_hero_box.add_child(_end_mug)
	_end_mug_name = label("", 21)
	chunky(_end_mug_name.label_settings)
	_end_mug_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_end_mug_name.custom_minimum_size = Vector2(180, 30)
	_end_mug_name.position = Vector2(-28, 118)
	_end_mug.add_child(_end_mug_name)
	col.add_child(_end_hero_box)
	_end_score = label("", 40, Color(1, 0.85, 0.45))
	col.add_child(_end_score)
	_end_best = label("", 20, Color(0.8, 0.78, 0.7))
	col.add_child(_end_best)
	_end_stats = label("", 23, Color(0.97, 0.94, 0.88))   # v388: whiter (it read as grey)
	col.add_child(_end_stats)
	# Version 227: the words keep clear of the screen's edges (a long death tip ran from
	# edge to edge and left one word alone on the last line).
	_end_tiles = HBoxContainer.new()
	_end_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_tiles.add_theme_constant_override("separation", 10)
	_end_tiles.visible = false
	col.add_child(_end_tiles)
	_end_bones = BonesBar.new()   # (build 983: what the run's bones are for)
	col.add_child(_end_bones)
	_end_prizes = EndPrizes.new()   # (build 981: everything the run won, on this one screen)
	_end_prizes.worn.connect(func(it: Dictionary, on: bool): prize_worn.emit(it, on))
	_end_prizes.opened.connect(_open_prize)
	col.add_child(_end_prizes)
	_end_after = label("", 22, Color(0.95, 0.93, 0.88))
	_end_after.visible = false
	col.add_child(_end_after)
	for l: Label in [_end_best, _end_stats, _end_after]:
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		l.custom_minimum_size.x = END_TEXT_W
	# Hero Mastery: the run's points filling the hero's bar (mastery_bar.gd).
	_end_mastery = MasteryBar.new()
	_end_mastery.custom_minimum_size = Vector2(470, 84)
	_end_mastery.visible = false
	col.add_child(_centered(_end_mastery))
	_end_looks = button("SEE 3 NEW LOOKS", 18, Color(0.22, 0.14, 0.3, 0.97), GOLD)
	_end_looks.custom_minimum_size = Vector2(226, 58)
	_end_looks.visible = false
	_end_looks.pressed.connect(func():
		if not _end_looks_for.is_empty():
			see_looks.emit(str(_end_looks_for.id), int(_end_looks_for.level)))
	_end_goal = label("", 22, Color(1.0, 0.82, 0.42))
	_end_goal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_goal.custom_minimum_size.x = END_TEXT_W
	_end_goal.visible = false
	col.add_child(_end_goal)
	_end_drop = _drop_button()
	_end_drop.add_theme_font_size_override("font_size", 20)
	_end_drop.custom_minimum_size = Vector2(226, 58)
	# v389 (fix 1 critic): SHARE RESULT joins this row (it was a row of its own), so the
	# column has fewer stacked buttons and DESCEND stands out; three wrap onto two rows.
	_end_extras = HFlowContainer.new()
	_end_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_extras.alignment = FlowContainer.ALIGNMENT_CENTER
	_end_extras.add_theme_constant_override("h_separation", 14)
	_end_extras.add_theme_constant_override("v_separation", 12)
	_end_extras.add_child(_end_looks)
	_end_extras.add_child(_end_drop)
	# Daily Crypt: the result card (above its SHARE button), and the same as text to paste anywhere.
	_share_card = ShareCard.new()
	_share_card.heading = "YOUR RUN, ROOM BY ROOM"   # (round-2 review: it read as a broken streak)
	_share_card.visible = false
	col.add_child(_share_card)
	col.add_child(_end_extras)
	_share_button = button("SHARE RESULT", 18, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	paint(_share_button, "slate")   # v388: a quiet extra, so DESCEND stays the one big button
	_share_button.custom_minimum_size = Vector2(226, 58)
	_end_extras.add_child(_share_button)
	_share_button.pressed.connect(func():
		_share_button.disabled = true
		share_pressed.emit())
	# Copies a detailed report of the run (with the install number the privacy policy asks
	# for), for players who send reports and want to share one.
	_copy_button = button("COPY REPORT", 20, Color(0.1, 0.12, 0.18, 0.95), Color(0.5, 0.75, 1.0, 0.7))
	_copy_button.custom_minimum_size = Vector2(240, 64)
	_copy_button.pressed.connect(func():
		_copy_button.text = "Copied!"
		copy_report_pressed.emit())
	col.add_child(_centered(_copy_button))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 100)
	_end_spacer = spacer
	col.add_child(spacer)
	_end_tap = label("Tap to try again", 30)
	_end_tap.set_script(Pulse)
	col.add_child(_end_tap)
	var buttons := VBoxContainer.new()
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.add_theme_constant_override("separation", 18)
	col.add_child(buttons)
	var retry := button("TRY AGAIN", 32, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
	retry.custom_minimum_size = Vector2(300, 86)
	_end_retry = retry
	retry.pressed.connect(func(): retry_pressed.emit())
	buttons.add_child(_centered(retry))
	var heroes := button("HEROES", 26)
	heroes.custom_minimum_size = Vector2(222, 74)
	_end_heroes_btn = heroes
	heroes.pressed.connect(func(): heroes_pressed.emit())
	_end_heroes_badge = _badge_pill("NEW LOOKS")
	heroes.add_child(_end_heroes_badge)
	var armory := button("ARMORY", 26)
	armory.custom_minimum_size = Vector2(222, 74)
	_end_armory_btn = armory
	armory.pressed.connect(func(): armory_pressed.emit())
	_end_armory_badge = _badge_pill("UPGRADE")
	armory.add_child(_end_armory_badge)
	buttons.add_child(_pair(heroes, armory))
	var end_pass := button("CRYPT PASS", 24, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	_end_pass_btn = end_pass
	end_pass.pressed.connect(func(): pass_pressed.emit())
	_end_pass_badge = _deal_pill()
	end_pass.add_child(_end_pass_badge)
	_end_pass = _centered(end_pass)
	_end_pass.visible = false
	buttons.add_child(_end_pass)
	_end_buttons = buttons
	_build_pass_card(col)   # v389: a slim strip under the buttons (it pushed the hero off before)
	# Back to the title from the death screen, or after a win (the run stays saved).
	_end_title_btn = button("TITLE", 22, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	_end_title_btn.custom_minimum_size = Vector2(222, 66)
	_end_title_btn.pressed.connect(func():
		Sfx.play("click")
		title_pressed.emit())
	_end_foot = HBoxContainer.new()   # (build 981: after a win SHARE stands here too, so the green button stands alone)
	_end_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_foot.add_theme_constant_override("separation", 14)
	_end_foot.add_child(_end_title_btn)
	_end_title_button = _end_foot
	_end_title_button.visible = false
	col.add_child(_end_title_button)
	# After the last free floor: the Crypt Pass, or back to the title.
	var offer := VBoxContainer.new()
	offer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	offer.add_theme_constant_override("separation", 18)
	col.add_child(offer)
	_end_deal = _deal_ribbon(26)   # version 279
	offer.add_child(_centered(_end_deal))
	var get_pass := button("GET THE CRYPT PASS", 28, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	get_pass.custom_minimum_size = Vector2(340, 86)
	_end_get_pass = get_pass
	get_pass.pressed.connect(func(): pass_pressed.emit())
	offer.add_child(_centered(get_pass))
	var to_title := button("SAVE AND QUIT", 22, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	to_title.pressed.connect(func(): title_pressed.emit())
	offer.add_child(_centered(to_title))
	_end_offer_back = to_title
	_end_offer = offer
	# End of an endless loop: go deeper, or leave with a coin bonus.
	var loop := VBoxContainer.new()
	loop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loop.add_theme_constant_override("separation", 18)
	col.add_child(loop)
	_loop_deeper_button = button("DESCEND DEEPER", 28, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
	_loop_deeper_button.custom_minimum_size = Vector2(380, 86)
	_loop_deeper_button.pressed.connect(func(): loop_deeper.emit())
	loop.add_child(_centered(_loop_deeper_button))
	_loop_bank_button = button("BANK AND LEAVE", 24, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	# (v645, review of 633: "two orange buttons compete": OPEN BONE DROP is the reward, DESCEND
	# the one big way on; banking is the quiet slate choice)
	paint(_loop_bank_button, "slate")
	_loop_bank_button.custom_minimum_size = Vector2(380, 70)
	_loop_bank_button.pressed.connect(func(): loop_bank.emit())
	loop.add_child(_centered(_loop_bank_button))
	_end_loop = loop
	_end_loop.visible = false


func _build_pause() -> void:
	_pause_box = overlay(Color(0, 0, 0, 0.7))
	add_child(_pause_box)
	var col := VBoxContainer.new()
	full(col)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	# Tight enough that the whole menu fits a 16:9 phone.
	col.add_theme_constant_override("separation", 12)
	_pause_box.add_child(col)
	_pause_col = col
	col.minimum_size_changed.connect(func() -> void: _fit_pause.call_deferred())
	_pause_box.resized.connect(func() -> void: _fit_pause.call_deferred())
	_pause_box.visibility_changed.connect(func() -> void: _fit_pause.call_deferred())
	_pause_title = label("PAUSED", 52, Color(1, 0.85, 0.55))
	col.add_child(_pause_title)
	# Version 374 (visual review of 366, fix 7): whose run this is, over the frozen fight.
	_pause_run = _build_pause_run()
	col.add_child(_centered(_pause_run))
	var resume := button("RESUME", 32, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
	resume.custom_minimum_size = Vector2(300, 86)
	resume.pressed.connect(_on_resume_pressed)
	_resume_button = resume
	_pause_act = HBoxContainer.new()
	_pause_act.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_act.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_act.add_theme_constant_override("separation", 20)
	_pause_act.visible = false
	col.add_child(_pause_act)
	col.add_child(_centered(resume))
	# Version 159: the switches sit together on one dark card, so the menu reads as
	# "Resume, your settings, leave" instead of a wall of blue buttons.
	var card := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.06, 0.045, 0.1, 0.82)
	csb.border_color = Color(1, 0.8, 0.45, 0.28)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(22)
	csb.content_margin_left = 16
	csb.content_margin_right = 16
	csb.content_margin_top = 8
	csb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", csb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc := VBoxContainer.new()
	sc.add_theme_constant_override("separation", 10)
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(sc)
	_pause_head = label("SETTINGS", 16, Color(1, 0.85, 0.55, 0.75))
	sc.add_child(_pause_head)
	_pause_card = card
	_pause_sc = sc
	col.add_child(_centered(card))
	# Version 219: Music and Sounds share a row, to make room for the comfort settings.
	_music_button = button("Music: On", 18)
	_music_button.custom_minimum_size = Vector2(212, 66)
	_music_button.pressed.connect(func(): music_toggled.emit(not _music_on))
	_sounds_button = button("Sounds: On", 18)
	_sounds_button.custom_minimum_size = Vector2(212, 66)
	_sounds_button.pressed.connect(func(): sounds_toggled.emit(not _sounds_on))
	var mpair := _pair(_music_button, _sounds_button)
	mpair.add_theme_constant_override("separation", 12)
	sc.add_child(mpair)
	_more_button = button("MORE SETTINGS", 18)
	_more_button.custom_minimum_size = Vector2(436, 66)
	_more_button.pressed.connect(func():
		Sfx.play("click")
		_pause_more = true
		_show_pause_rows())
	sc.add_child(_centered(_more_button))
	_graphics_button = button("Graphics: High", 18)
	_graphics_button.custom_minimum_size = Vector2(250, 66)
	# High, Medium, Low, Low at a steady 30, then back to High.
	_graphics_button.pressed.connect(func(): graphics_toggled.emit((_graphics_level + 3) % 4))
	# 80-critic re-review (Dec 19 2026): Text size beside Graphics (Normal, Big: TextSize).
	_text_button = button("Text: Normal", 18)
	_text_button.custom_minimum_size = Vector2(180, 66)
	_text_button.pressed.connect(func(): text_big_toggled.emit(not _text_big))
	sc.add_child(_pair(_graphics_button, _text_button))
	_pause_rows.append(sc.get_child(sc.get_child_count() - 1))
	# Dec 22 2026: walk round the tavern through the hero's eyes, or see it as one still picture
	# with its buttons (for anyone a moving view makes queasy, or who just wants to play).
	_walk_button = button("Tavern: Walk around", 18)
	_walk_button.custom_minimum_size = Vector2(250, 66)
	_walk_button.pressed.connect(func(): tavern_walk_toggled.emit(not BoneTavern.walk_in))
	_turn_button = button("Turning: Normal", 18)
	_turn_button.custom_minimum_size = Vector2(180, 66)
	_turn_button.pressed.connect(func(): tavern_turn_changed.emit((_turn_level + 1) % 3))
	sc.add_child(_pair(_walk_button, _turn_button))
	_pause_rows.append(sc.get_child(sc.get_child_count() - 1))
	if Events.can_preview():   # (the test app only: play the coming event before its date)
		var pb := button("Preview Lantern Night: " + ("On" if Events.previewing != "" else "Off"), 18)
		pb.custom_minimum_size = Vector2(372, 66)
		pb.pressed.connect(func():
			if pb.disabled:
				return
			Sfx.play("click")
			Events.set_preview(Events.previewing == "")
			pb.text = "Closing. Open the game again!"
			pb.disabled = true
			get_tree().create_timer(1.6, true, false, true).timeout.connect(func():
				if Telemetry.instance:
					Telemetry.instance.session_open(false)   # (closed on purpose: not a crash)
				get_tree().quit()))
		sc.add_child(_centered(pb))
		_pause_rows.append(sc.get_child(sc.get_child_count() - 1))
	# Full, Reduced, Off, then back to Full.
	_shake_button = button("Shake: Full", 18)
	_shake_button.custom_minimum_size = Vector2(212, 66)
	_shake_button.pressed.connect(func(): shake_changed.emit((_shake_level + 2) % 3))
	# Version 219 (review 4 fix 32): screen flashes on their own setting (they followed shake).
	_flashes_button = button("Flashes: Full", 18)
	_flashes_button.custom_minimum_size = Vector2(212, 66)
	_flashes_button.pressed.connect(func(): flashes_changed.emit((_flashes_level + 2) % 3))
	var spair := _pair(_shake_button, _flashes_button)
	spair.add_theme_constant_override("separation", 12)
	sc.add_child(spair)
	_pause_rows.append(spair)
	# Vibration and Colour-blind share a row (version 148), so the menu still fits a 16:9 phone.
	_vibration_button = button("Vibration: On", 18)
	_vibration_button.custom_minimum_size = Vector2(212, 66)
	_vibration_button.pressed.connect(func(): vibration_toggled.emit(not _vibration_on))
	# Colour-blind warnings (accessibility review item 1): attack warnings in a colour that
	# stands out from each floor for every kind of colour blindness.
	_colorblind_button = button("Colour-blind: Off", 18)
	_colorblind_button.custom_minimum_size = Vector2(212, 66)
	_colorblind_button.pressed.connect(func(): colorblind_toggled.emit(not _colorblind_on))
	var vpair := _pair(_vibration_button, _colorblind_button)
	vpair.add_theme_constant_override("separation", 12)
	sc.add_child(vpair)
	_pause_rows.append(vpair)
	# Version 219 (review 4 fix 32): DASH and the special on the left, bigger fight buttons,
	# and a lighter Eclipse.
	# Build 982: two rows of two (it was three small ones), with Calm fights by Dark rooms: a
	# packed fight steps back by itself (Calm); this keeps it that way all the time.
	_left_button = button("Left hand: Off", 18)
	_left_button.custom_minimum_size = Vector2(212, 66)
	_left_button.pressed.connect(func(): left_hand_toggled.emit(not _left_on))
	_size_button = button("Buttons: Normal", 18)
	_size_button.custom_minimum_size = Vector2(212, 66)
	_size_button.pressed.connect(func(): button_size_changed.emit((_size_level + 1) % 3))
	_dark_button = button("Dark rooms: Full", 18)   # (v693: "Darkness" read as a mode)
	_dark_button.custom_minimum_size = Vector2(212, 66)
	_dark_button.pressed.connect(func(): darkness_toggled.emit(not _dark_light))
	_calm_button = button("Calm fights: Off", 18)
	_calm_button.custom_minimum_size = Vector2(212, 66)
	_calm_button.pressed.connect(func(): calm_toggled.emit(not Calm.always))
	var trio := _pair(_left_button, _size_button)
	trio.add_theme_constant_override("separation", 12)
	sc.add_child(trio)
	_pause_rows.append(trio)
	var dpair := _pair(_dark_button, _calm_button)
	dpair.add_theme_constant_override("separation", 12)
	sc.add_child(dpair)
	_pause_rows.append(dpair)
	# Reports and reminders share a row (version 143), so the menu still fits a 16:9 phone.
	_reports_button = button("Send reports: Off", 18)
	_reports_button.custom_minimum_size = Vector2(212, 66)
	_reports_button.pressed.connect(func(): reports_toggled.emit(not _reports_on))
	_reminders_button = button("Reminders: Off", 18)
	_reminders_button.custom_minimum_size = Vector2(212, 66)
	_reminders_button.pressed.connect(func(): reminders_toggled.emit(not _reminders_on))
	var pair := _pair(_reports_button, _reminders_button)
	pair.add_theme_constant_override("separation", 12)
	sc.add_child(pair)
	_pause_rows.append(pair)
	_pause_pairs = [mpair, spair, vpair, trio, pair, dpair]
	# Three small buttons side by side, so the menu still fits a 16:9 phone.
	var small := HBoxContainer.new()
	small.alignment = BoxContainer.ALIGNMENT_CENTER
	small.add_theme_constant_override("separation", 8)
	small.add_child(privacy_button(16))
	var fb := button("SEND FEEDBACK", 16, Color(0.08, 0.07, 0.1, 0.85), Color(1, 0.8, 0.45, 0.5))
	fb.add_theme_color_override("font_color", Color(1, 0.88, 0.62))
	fb.custom_minimum_size = Vector2(160, 64)
	fb.pressed.connect(show_feedback.bind(true))
	small.add_child(fb)
	# Rate us: opens the game's Google Play page (the in-app rating card is only for happy moments).
	var rate := button("RATE US", 16, Color(0.08, 0.07, 0.1, 0.85), Color(1, 0.8, 0.45, 0.5))
	rate.add_theme_color_override("font_color", Color(1, 0.88, 0.62))
	rate.custom_minimum_size = Vector2(150, 64)
	rate.pressed.connect(func():
		Sfx.play("click")
		UpdateGate.open_store_page())
	small.add_child(rate)
	_rate_button = rate
	(small.get_child(0) as Control).custom_minimum_size = Vector2(160, 64)
	col.add_child(small)
	_pause_rows.append(small)
	_quit_button = button("QUIT RUN", 24, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	_quit_button.pressed.connect(_on_quit_pressed)
	col.add_child(_centered(_quit_button))
	_paint_pause(card)
	_toggle_look(_graphics_button, true)
	_toggle_look(_shake_button, true)
	_toggle_look(_flashes_button, true)
	_toggle_look(_size_button, true)
	_toggle_look(_dark_button, true)
	# SPEED TEST, in the same place on the title's Settings (where there's no run to quit).
	_speed_button = button("SPEED TEST", 22, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	_speed_button.pressed.connect(func():
		Sfx.play("click")
		speed_test_pressed.emit())
	col.add_child(_centered(_speed_button))
	(_speed_button.get_parent() as Control).visible = false   # (no gap for it in the pause menu)
	# Testers can say which build they were playing; the install number is what the privacy
	# policy asks for to delete someone's reports (shown even with reports off).
	_pause_build = label("Build " + Game.BUILD, 16, Color(0.6, 0.57, 0.65))
	_pause_build.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_build.mouse_filter = Control.MOUSE_FILTER_STOP   # (v623: 7 taps mark a test phone; it was on the title)
	_pause_build.gui_input.connect(_on_build_tap)
	col.add_child(_pause_build)
	# Version 227: the title's Settings has BACK in the bottom-left corner like every other
	# screen (it used to be the pause menu's big RESUME button, renamed, at the top).
	_settings_back = back_corner(button("BACK", 26))
	_settings_back.pressed.connect(_on_resume_pressed)
	_settings_back.visible = false
	_pause_box.add_child(_settings_back)


## Jan 2 2027 (review of 1002, fix 6: "16 identical blue buttons"): every switch carries its
## own small painted picture (art/ui/settings), and the switches sit on a painted stone slab
## with bone edges and skull studs instead of a flat dark box.
func _paint_pause(card: PanelContainer) -> void:
	var pics := {_music_button: "music", _sounds_button: "sounds", _more_button: "more",
		_graphics_button: "graphics", _text_button: "text", _walk_button: "tavern",
		_turn_button: "tavern", _shake_button: "shake", _flashes_button: "flashes",
		_vibration_button: "vibration", _colorblind_button: "colorblind", _left_button: "left",
		_size_button: "buttons", _dark_button: "dark", _calm_button: "calm",
		_reports_button: "reports", _reminders_button: "reminders"}
	for b: Button in pics:
		var path := "res://art/ui/settings/%s.webp" % str(pics[b])
		if b == null or not ResourceLoader.exists(path):
			continue
		b.icon = load(path) as Texture2D
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_constant_override("h_separation", 5)
	var slab := "res://art/ui/settings/panel.webp"
	if card != null and ResourceLoader.exists(slab):
		var sb := StyleBoxTexture.new()
		sb.texture = load(slab) as Texture2D
		sb.set_texture_margin_all(46)
		sb.content_margin_left = 24
		sb.content_margin_right = 24
		sb.content_margin_top = 24
		sb.content_margin_bottom = 24
		card.add_theme_stylebox_override("panel", sb)


## The pause menu's run card (version 374): the hero's face and name, where the run stands
## (place, floor, room), what it has earned, and every blessing taken so far. The fight
## stays in sight behind a lighter veil, so pausing reads as "the game holds its breath",
## not "a menu opened".
func _build_pause_run() -> Control:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(452, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.07, 0.19, 0.93)
	sb.border_color = Color(1, 0.8, 0.45, 0.8)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 14)
	v.add_child(top)
	var face := HeroBadge.new()
	face.custom_minimum_size = Vector2(88, 88)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(face)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 3)
	top.add_child(words)
	_pause_hero = label("", 24, Color(1, 0.93, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	chunky(_pause_hero.label_settings)
	_pause_hero.label_settings.outline_size = 6
	_pause_hero.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pause_hero.clip_text = true
	words.add_child(_pause_hero)
	# the health, as the bar the fight shows it (the fight's own bars are away while paused)
	var hp := Control.new()
	hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp.custom_minimum_size = Vector2(0, 28)
	words.add_child(hp)
	_pause_hp_fill = _bar(hp, Color(0.92, 0.2, 0.24))
	_pause_hp = label("", 17)
	chunky(_pause_hp.label_settings)
	_pause_hp.label_settings.outline_size = 5
	_pause_hp.label_settings.shadow_size = 0
	_pause_hp.autowrap_mode = TextServer.AUTOWRAP_OFF
	full(_pause_hp)
	hp.add_child(_pause_hp)
	_pause_where = label("", 17, Color(0.86, 0.82, 0.98), HORIZONTAL_ALIGNMENT_LEFT)
	_pause_where.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pause_where.clip_text = true
	words.add_child(_pause_where)
	var stats := HBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation", 16)
	words.add_child(stats)
	_pause_room = label("", 17, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_LEFT)
	_pause_room.autowrap_mode = TextServer.AUTOWRAP_OFF
	stats.add_child(_pause_room)
	_pause_coins = coin_row(17, stats)
	_pause_score = label("", 17, Color(0.75, 0.9, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	_pause_score.autowrap_mode = TextServer.AUTOWRAP_OFF
	stats.add_child(_pause_score)
	# the blessings taken this run
	_pause_bless_head = label("YOUR BLESSINGS", 14, Color(1, 0.85, 0.55, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	v.add_child(_pause_bless_head)
	_pause_bless = HFlowContainer.new()
	_pause_bless.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_bless.add_theme_constant_override("h_separation", 3)
	_pause_bless.add_theme_constant_override("v_separation", 3)
	v.add_child(_pause_bless)
	return card


## Fills the run card for the run as it stands now.
func _fill_pause_run() -> void:
	var h := Game.hero
	if h == null or not is_instance_valid(h):
		return
	_pause_hero.text = Heroes.full_name(Heroes.get_hero(h.hero_id))
	var look := Floors.current()
	_pause_where.text = "Floor %d  ·  %s" % [Game.floor_num, str(look.get("name", "Crypt"))]
	# (Dec 25 2026: a run is saved room by room, most other modes aren't, and nothing said so)
	var mode := "Weekly Crypt" if Game.weekly else "Quick Play" if Game.quick else "Rematch" if Game.duel else "Free Dive" if Game.dive else ""
	if Game.rush:
		_pause_where.text = "Boss Rush  ·  " + ("saved at this boss" if Game._rush_beaten > 0 else "saved once a boss falls")
	elif mode != "":
		_pause_where.text = mode + "  ·  isn't saved"
	_pause_room.text = _room_text
	_pause_hp.text = "%d / %d" % [ceili(h.health), roundi(h.max_health)]
	_pause_hp_fill.anchor_right = clampf(h.health / maxf(h.max_health, 1.0), 0.0, 1.0)
	_pause_coins.text = "+" + Hud.thousands(Game.run_coins)
	_pause_score.text = "Score %d" % Game.score
	for c in _pause_bless.get_children():
		_pause_bless.remove_child(c)
		c.queue_free()
	var taken: Dictionary = Game._taken
	# Round-2 review fix 5 ("a build list you can see"): each blessing with its name (and how
	# many), two to a row, so the build reads as words and not a row of small badges. Past
	# PAUSE_NAMED kinds the rest are badges only, so a long endless run still fits.
	var named := taken.size() <= PAUSE_NAMED
	var half := PAUSE_ENTRY_W
	for id in taken:
		var u := Upgrades.get_def(str(id))
		if u.is_empty():
			continue
		var holder := HBoxContainer.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_theme_constant_override("separation", 4)
		var pic := Control.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.custom_minimum_size = Vector2(31, 31) if named else Vector2(40, 40)
		var ic := BlessingIcon.new()
		ic.small = true
		ic.show_for(u)
		ic.scale = Vector2(0.48, 0.48) if named else Vector2(0.62, 0.62)
		pic.add_child(ic)
		holder.add_child(pic)
		var many := int(taken[id]) > 1
		if named:
			holder.custom_minimum_size.x = half
			var nm := label(Upgrades.title_of(u) + (" x%d" % int(taken[id]) if many else ""), 16, Color(0.95, 0.92, 0.84), HORIZONTAL_ALIGNMENT_LEFT)
			nm.autowrap_mode = TextServer.AUTOWRAP_OFF
			nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.clip_text = true
			holder.add_child(nm)
		elif many:
			var n := label("x%d" % int(taken[id]), 13, Color.WHITE)
			n.position = Vector2(20, 22)
			n.size = Vector2(24, 18)
			pic.add_child(n)
		_pause_bless.add_child(holder)
	var any := _pause_bless.get_child_count() > 0
	_pause_bless.visible = any
	var held := _count_taken(taken)
	_pause_bless_head.text = ("YOUR BUILD  ·  %d BLESSING%s" % [held, "" if held == 1 else "S"]) if any else "No blessings yet: clear a room to choose one."


## Round-2 fix 5: up to this many kinds of blessing show with their names on the pause card.
const PAUSE_NAMED := 10
const PAUSE_ENTRY_W := 198.0   # two to a row on the run card


static func _count_taken(taken: Dictionary) -> int:
	var n := 0
	for id in taken:
		n += int(taken[id])
	return n


## SEND FEEDBACK (pause menu and settings): testers type a note that goes to the
## developer's reports sheet with the build, phone and where they are in the game.
## It sits near the top so the phone's keyboard doesn't cover the box.
const FEEDBACK_MAX := 1500


func _build_feedback() -> void:
	_fb_box = overlay(Color(0.03, 0.02, 0.05, 0.96))
	_fb_box.visible = false
	add_child(_fb_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	col.offset_left = 24
	col.offset_right = -24
	col.offset_top = 56
	col.add_theme_constant_override("separation", 12)
	_fb_box.add_child(col)
	col.add_child(label("SEND FEEDBACK", 40, Color(1, 0.85, 0.55)))
	col.add_child(label("What did you enjoy? What felt too hard, unfair or broken? Every note is read.", 19, Color(0.85, 0.83, 0.9)))
	_fb_text = TextEdit.new()
	_fb_text.custom_minimum_size = Vector2(0, 210)
	_fb_text.placeholder_text = "Type your note here..."
	_fb_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_fb_text.add_theme_font_size_override("font_size", 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.08, 0.13)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 0.8, 0.45, 0.5)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	_fb_text.add_theme_stylebox_override("normal", sb)
	_fb_text.add_theme_stylebox_override("focus", sb)
	_fb_text.text_changed.connect(_on_feedback_changed)
	col.add_child(_fb_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	var cancel := button("CANCEL", 24)
	cancel.custom_minimum_size = Vector2(190, 72)
	cancel.pressed.connect(show_feedback.bind(false))
	row.add_child(cancel)
	_fb_send = button("SEND", 26, Color(0.45, 0.16, 0.12, 0.97), Color(1, 0.75, 0.4))
	_fb_send.custom_minimum_size = Vector2(190, 72)
	_fb_send.pressed.connect(_on_feedback_send)
	row.add_child(_fb_send)
	col.add_child(row)
	_fb_note = label("", 16, Color(0.65, 0.62, 0.7))
	col.add_child(_fb_note)


const FEEDBACK_NOTE := "Sent with the build, your phone model and where you are in the game, even with reports off. No name or account, so please leave out personal details."


func show_feedback(on: bool) -> void:
	_fb_box.visible = on
	if on:
		_fb_note.text = FEEDBACK_NOTE
		_fb_note.label_settings.font_color = Color(0.65, 0.62, 0.7)
		_on_feedback_changed()
		_fb_text.grab_focus()
	else:
		_fb_text.release_focus()
		DisplayServer.virtual_keyboard_hide()


func feedback_visible() -> bool:
	return _fb_box.visible


func _on_feedback_changed() -> void:
	if _fb_text.text.length() > FEEDBACK_MAX:
		_fb_text.text = _fb_text.text.left(FEEDBACK_MAX)
		_fb_text.set_caret_line(_fb_text.get_line_count() - 1)
		_fb_text.set_caret_column(_fb_text.get_line(_fb_text.get_line_count() - 1).length())
	_fb_send.disabled = _fb_text.text.strip_edges().length() < 3


func _on_feedback_send() -> void:
	var note := _fb_text.text.strip_edges()
	if note.length() < 3:
		return
	if Telemetry.instance == null or not Telemetry.instance.send_feedback(note):
		_fb_note.text = "Feedback can only be sent from the Google Play version of the game."
		_fb_note.label_settings.font_color = Color(1, 0.6, 0.5)
		return
	_fb_text.text = ""
	_fb_send.disabled = true
	_fb_text.release_focus()
	DisplayServer.virtual_keyboard_hide()
	_fb_note.text = "Thanks! Your note is on its way (it waits on your phone if you're offline)."
	_fb_note.label_settings.font_color = Color(0.6, 1, 0.65)
	get_tree().create_timer(1.8, true, false, true).timeout.connect(func():
		if _fb_text.text == "":
			show_feedback(false))


func _on_resume_pressed() -> void:
	Sfx.play("click")
	if _settings_only:
		show_settings(false)
	else:
		resume_pressed.emit()


## The blessing cards and doors, put away at once (a Crypt Race ended while they showed).
func hide_choices() -> void:
	_cards_box.visible = false
	_doors_box.visible = false
	_form.close()


## In a Crypt Race the rival doesn't stop, and leaving counts as a loss.
func _quit_text() -> String:
	# v392 (review v388 fix 4, one capitals rule): a button that does something is in
	# capitals (DASH, RESUME, QUIT RUN); a setting is "Name: Value".
	return "LEAVE RACE (A LOSS)" if Game.race else "QUIT RUN"


## Quitting loses the run, so the first tap only asks; a second tap within 3 s quits.
func _on_quit_pressed() -> void:
	Sfx.play("click")
	if _quit_armed:
		_disarm_quit()
		quit_run_pressed.emit()
		return
	_quit_armed = true
	# (hard-pass fix 3a) the Official Daily's score is kept, as a fall keeps it
	_quit_button.text = "TAP AGAIN: SCORE KEPT" if Game.daily and not Game._daily_practice else "TAP AGAIN TO QUIT"
	_quit_button.add_theme_color_override("font_color", Color(1, 0.45, 0.4))
	get_tree().create_timer(3.0, true, false, true).timeout.connect(_disarm_quit)


func _disarm_quit() -> void:
	_quit_armed = false
	_quit_button.text = _quit_text()
	_quit_button.add_theme_color_override("font_color", Color(1, 0.93, 0.8))


## The shop for permanent upgrades, opened from the title or death screen.
func _build_armory() -> void:
	_armory_box = overlay(Color(0.03, 0.02, 0.05, 0.94), "forge")
	add_child(_armory_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 20
	col.offset_right = -20
	col.offset_top = 24
	col.offset_bottom = -24
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	_armory_box.add_child(col)
	_armory_col = col
	_shop_title = label("ARMORY", 46, Color(1, 0.85, 0.55))
	col.add_child(_shop_title)
	_shop_sub = label("Upgrades bought here last forever.", 18, Color(0.8, 0.8, 0.85))
	col.add_child(_shop_sub)
	# Version 630 (12-critic review of 609, fix 5: "the Armory becomes one shop front with a
	# live featured look"): one shop window over all four tabs, the same featured look in it
	# whichever tab is open (it was a different big card on two of them), alive, a tap to try.
	_shop_front = ShopFront.new()
	_shop_front.visible = false
	_shop_front.pressed.connect(func() -> void:
		Sfx.play("click")
		if _shop_front.trying():   # (v712: the look the hero has on in the Bazaar's stall)
			var on: Array = _shop_front.current().look
			bazaar_look.emit(str(on[0]), str(on[1]))
		elif _shop_feat.has("legend"):
			bazaar_look.emit("legend", str(_shop_feat.legend))
		elif _shop_feat.has("look"):
			bazaar_look.emit(str(_shop_feat.look[0]), str(_shop_feat.look[1])))
	col.add_child(_shop_front)
	_shop_front.tried.connect(_mark_tried)
	var tabs := []
	# Version 312: a fourth tab, the Legend Vault (legends.gd); the four share the width.
	# (v456 copy pass: the blessings tab said VAULT, beside the LEGEND VAULT of looks)
	for tab in [["upgrades", "UPGRADES"], ["vault", "BLESSINGS"], ["bazaar", "BAZAAR"], ["legends", "LEGENDS"]]:
		var tb := button(tab[1], 17)
		tb.custom_minimum_size = Vector2(114, 64)
		var id: String = tab[0]
		tb.pressed.connect(func():
			Sfx.play("click")
			_armory_tab = id
			_fill_shop(_shop_rows, _shop_coins)
			_armory_scroll.scroll_vertical = 0)
		_tab_buttons[id] = tb
		if id == "bazaar":
			_bazaar_tab_badge = _badge_pill("NEW")
			_bazaar_tab_badge.offset_left = -52
			tb.add_child(_bazaar_tab_badge)
		tabs.append(tb)
	_armory_tabs = _pair(tabs[0], tabs[1])
	_armory_tabs.add_theme_constant_override("separation", 8)
	_armory_tabs.add_child(tabs[2])
	_armory_tabs.add_child(tabs[3])
	col.add_child(_armory_tabs)
	# Version 225 (Jesse: "I can't even scroll down"): the cards scroll inside a dark window
	# that fills the screen down to BACK, so BACK never covers a card. The window fades at
	# an edge only while there is more to see past it.
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(frame)
	_armory_frame = frame
	# Version 676 (12-critic review of 662, fix 3: "wide Armory: banner and tabs take about 45%
	# of the screen, the shop window shows one and a half shelves"; "a wide-phone two-column
	# layout, hero stage left, shelves right"): on a wide phone the shop window and the shelves
	# stand side by side in this row, under the tabs (see _fit_armory).
	_armory_split = HBoxContainer.new()
	_armory_split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armory_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_armory_split.add_theme_constant_override("separation", 14)
	_armory_split.visible = false
	col.add_child(_armory_split)
	_armory_box.resized.connect(_fit_armory)
	var bg := Panel.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = SHOP_WELL
	sb.border_color = Color(0.24, 0.18, 0.26)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	bg.add_theme_stylebox_override("panel", sb)
	frame.add_child(full(bg))
	_armory_scroll = ScrollContainer.new()
	_armory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	full(_armory_scroll)
	_armory_scroll.offset_left = 4
	_armory_scroll.offset_top = 4
	_armory_scroll.offset_right = -4
	_armory_scroll.offset_bottom = -4
	frame.add_child(_armory_scroll)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 14)
	_armory_scroll.add_child(pad)
	_armory_rows = VBoxContainer.new()
	_armory_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armory_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_armory_rows.add_theme_constant_override("separation", 8)
	pad.add_child(_armory_rows)
	_armory_fades = []
	for top: bool in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(SHOP_WELL, 1.0) if top else Color(SHOP_WELL, 0.0))
		g.set_color(1, Color(SHOP_WELL, 0.0) if top else Color(SHOP_WELL, 1.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 4
		gt.height = 32
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		var fade := TextureRect.new()
		fade.texture = gt
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.anchor_right = 1.0
		fade.anchor_top = 0.0 if top else 1.0
		fade.anchor_bottom = fade.anchor_top
		fade.offset_left = 4
		fade.offset_right = -4
		fade.offset_top = 4.0 if top else -40.0
		fade.offset_bottom = 40.0 if top else -4.0
		frame.add_child(fade)
		_armory_fades.append(fade)
	var bar := _armory_scroll.get_v_scroll_bar()
	bar.value_changed.connect(func(_v: float): _shop_fades())
	bar.changed.connect(_shop_fades)
	var back := button("BACK", 26)
	back.pressed.connect(func(): show_armory(false))
	_frame(_armory_box, col, back)
	# Your coins sit in a purse in the bottom corner, level with BACK (they took a row
	# above the cards before).
	_armory_purse = PanelContainer.new()
	_armory_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.1, 0.07, 0.04, 0.95)
	ps.border_color = Color(GOLD, 0.8)
	ps.set_border_width_all(2)
	ps.border_width_bottom = 4
	ps.set_corner_radius_all(18)
	ps.content_margin_left = 14
	ps.content_margin_right = 18
	ps.content_margin_top = 6
	ps.content_margin_bottom = 8
	_armory_purse.add_theme_stylebox_override("panel", ps)
	_armory_coins = coin_row(28, _armory_purse)
	_armory_purse.anchor_left = 1.0
	_armory_purse.anchor_right = 1.0
	_armory_purse.anchor_top = 1.0
	_armory_purse.anchor_bottom = 1.0
	_armory_purse.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_armory_purse.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_armory_purse.offset_left = -24
	_armory_purse.offset_right = -24
	_armory_purse.offset_top = -36
	_armory_purse.offset_bottom = -36
	_armory_box.add_child(_armory_purse)


## Version 676 (12-critic review of 662, fix 3: "own wide and tall layouts for Daily, Armory,
## Vault, Heroes and Style"): on a wide phone the shop window stands tall on the left, the look
## on its pedestal over its name and price, and the shelves fill the right, under the tabs (it
## was a strip over the tabs, and the shelves showed a shelf and a half). On a tall phone the
## spare height goes to the window, the look bigger in it (it was an empty band under the
## shelves). Every tab and the Curses come here as they fill.
func _fit_armory() -> void:
	if _armory_col == null or not _armory_box.visible:
		return
	var wide := is_wide(_armory_box) and _shop_front.visible
	if wide != _armory_split.visible:
		if wide:
			_shop_front.reparent(_armory_split, false)
			_armory_frame.reparent(_armory_split, false)
		else:
			_shop_front.reparent(_armory_col, false)
			_armory_col.move_child(_shop_front, _armory_tabs.get_index())
			_armory_frame.reparent(_armory_col, false)
			_armory_col.move_child(_armory_frame, _armory_tabs.get_index() + 1)
			_armory_col.move_child(_armory_split, -1)
		_armory_split.visible = wide
		if not _shop_curses:
			_refill_shop_soon()
	_shop_front.stacked = wide
	if wide:
		_shop_front.size_flags_horizontal = Control.SIZE_FILL
		_shop_front.custom_minimum_size = Vector2(clampf(_armory_col.size.x * 0.36, 220.0, 260.0), ShopFront.H)
	else:
		_shop_front.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var extra := clampf((_armory_box.size.y - 1000.0) * 0.75, 0.0, ShopFront.TALL_EXTRA)
		_shop_front.custom_minimum_size = Vector2(0.0, ShopFront.H + extra)
		if extra > 0.0:
			_snap_window()


## (v676, the 6-phone check) On a tall phone the window's foot could fall across a line of
## words as a tab opens ("80,000" with its lower half gone). The shop window above gives or
## takes the few pixels that put the foot between two lines (within its tall-phone range).
func _snap_window() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not _armory_box.visible or _armory_split.visible or _shop_curses or _armory_scroll.scroll_vertical != 0:
		return
	var edge := _armory_scroll.get_global_rect().end.y
	var now := _shop_front.custom_minimum_size.y
	var lo := ShopFront.H - now
	var hi := ShopFront.H + ShopFront.TALL_EXTRA - now
	var spans: Array[Vector2] = []
	_line_spans(_armory_rows, spans)
	for step in 160:
		for d: float in [float(step), -float(step)]:
			if d < lo or d > hi or (step == 0 and d < 0.0):
				continue
			var e := edge - d   # (more shop window, a higher foot over the same lines)
			var ok := true
			for sp: Vector2 in spans:
				if e > sp.x + 1.0 and e < sp.y - 1.0:
					ok = false
					break
			if ok:
				if d != 0.0:
					_shop_front.custom_minimum_size.y = now + d
				return


## Where each line of words under `n` is, top and foot, on the screen.
func _line_spans(n: Node, out: Array[Vector2]) -> void:
	for c in n.get_children():
		if c is Label and (c as Label).is_visible_in_tree() and (c as Label).text != "":
			var l := c as Label
			var r := l.get_global_rect()
			var ls := l.label_settings
			var font: Font = ls.font if ls and ls.font else l.get_theme_font("font")
			var fsz: int = ls.font_size if ls else l.get_theme_font_size("font_size")
			var lh := font.get_height(fsz) + (ls.line_spacing if ls else 0.0)
			var nl := maxi(1, l.get_line_count())
			var th := nl * lh
			var ty := r.position.y + (r.size.y - th) * (0.5 if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else (1.0 if l.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM else 0.0))
			for i in nl:
				out.append(Vector2(ty + i * lh, ty + (i + 1) * lh))
		if c is Control and (c as Control).visible:
			_line_spans(c, out)


## (v676) A tab's shelves and badges count their columns from the window's width, which the
## layout just changed: fill the tab again once the window has its new width.
func _refill_shop_soon() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if _armory_box.visible and not _shop_curses:
		var keep := _armory_scroll.scroll_vertical
		_fill_shop(_shop_rows, _shop_coins)
		_armory_scroll.scroll_vertical = keep


## The window's edge fades show only while there are more cards past that edge.
func _shop_fades() -> void:
	if _armory_scroll == null or _armory_fades.size() < 2:
		return
	var bar := _armory_scroll.get_v_scroll_bar()
	var v := bar.value
	(_armory_fades[0] as Control).visible = v > 2.0
	(_armory_fades[1] as Control).visible = v + bar.page < bar.max_value - 2.0


## A tap on a card in the Armory window counts only if the list wasn't dragged with it
## (the finger can drag the list from on top of a card).
func _shop_tap(b: Button, act: Callable) -> void:
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.button_down.connect(func(): _shop_down_at = _armory_scroll.scroll_vertical)
	b.pressed.connect(func():
		if absi(_armory_scroll.scroll_vertical - _shop_down_at) <= 6:
			act.call())


## The Crypt Pass screen. Version 279: the Early Access Deal ribbon on top while a sale runs
## in Play Console, the Pass's four own bosses in their own places (the biggest thing it
## opens, which the old screen never showed), three smaller tiles, then the price (the full
## one struck through during the deal) and buy / restore. Pictures in art/ui.
func _build_pass() -> void:
	_pass_box = overlay(Color(0.03, 0.02, 0.05, 0.97), "vault")
	add_child(_pass_box)
	_pass_box.set_meta("ts_skip", true)   # (TextSize: the poster fits itself to the screen)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 16
	col.offset_right = -16
	col.offset_top = 16
	col.offset_bottom = -16
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	_pass_box.add_child(col)
	_pass_col = col
	# Version 618 (12-critic review of 609, fix 2, phone shapes: "on tall, the Crypt Pass sales
	# screen keeps bare brick bands top and bottom, about a third of the screen"): on a tall
	# phone your hero stands at the head of the screen in the whole Crypt King set, and the
	# bosses and the tiles grow into what height is left.
	# Version 728 (production lookover, Jesse: "make this page a little more enticing"): your
	# own hero stands in the whole Crypt King set beside the title on every phone (it showed
	# only on tall phones with height to spare), so the page opens on what you will look like.
	_pass_head = HBoxContainer.new()
	_pass_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pass_head.alignment = BoxContainer.ALIGNMENT_CENTER
	_pass_head.add_theme_constant_override("separation", 4)
	col.add_child(_pass_head)
	_pass_hero = HeroStage.new(Vector2(190, 220))
	_pass_hero.soft_edge = true
	_pass_hero.custom_minimum_size = Vector2(190, 220)
	_pass_hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pass_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pass_hero.visible = false
	_pass_head.add_child(_pass_hero)
	# (the words on a dark glass plate: on the bright brick the small lines were hard to read)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.03, 0.06, 0.62)
	psb.set_corner_radius_all(16)
	psb.content_margin_left = 8
	psb.content_margin_right = 8
	psb.content_margin_top = 8
	psb.content_margin_bottom = 10
	plate.add_theme_stylebox_override("panel", psb)
	_pass_head.add_child(plate)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 4)
	plate.add_child(words)
	_pass_deal = _deal_ribbon(24)
	words.add_child(_centered(_pass_deal))
	var pass_title := label("CRYPT PASS", 48, GOLD)
	pass_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.add_child(pass_title)
	var twice := label("FLOORS 6 TO 10", 24, Color(1.0, 0.55, 0.3))
	twice.autowrap_mode = TextServer.AUTOWRAP_OFF
	chunky(twice.label_settings)
	words.add_child(twice)
	words.add_child(label("Pay once. No ads,\nno subscription. Yours forever.", 18, Color(0.88, 0.85, 0.78)))
	col.add_child(_centered(_pass_bosses()))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for tile in [["looks", "Crypt King set"], ["daily", "Daily practice"], ["curses", "All %d Curses" % Curses.LIST.size()]]:
		row.add_child(_pass_tile(tile[0], tile[1]))
	# (v728: the four heroes' faces beside "all 4 heroes now", the value seen, not only read)
	var heroes_row := HBoxContainer.new()
	heroes_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heroes_row.alignment = BoxContainer.ALIGNMENT_CENTER
	heroes_row.add_theme_constant_override("separation", 2)
	var faces := Heroes.LIST.filter(func(h: Dictionary) -> bool: return h.get("pass", false))
	faces.append_array(Heroes.LIST.filter(func(h: Dictionary) -> bool: return not h.get("pass", false)))
	for h: Dictionary in faces:
		var face := HeroBadge.new()
		face.fixed_id = str(h.id)
		face.custom_minimum_size = Vector2(44, 44)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		heroes_row.add_child(face)
	var gap := Control.new()   # (Dec 24: the first "+" touched the last face)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.custom_minimum_size.x = 8
	heroes_row.add_child(gap)
	_pass_more = label("", 17, Color(1.0, 0.9, 0.7))
	_pass_more.custom_minimum_size.x = 250
	_pass_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heroes_row.add_child(_pass_more)
	col.add_child(heroes_row)
	# During the deal: "Normally $4.99", the price struck through in red.
	var was := HBoxContainer.new()
	was.mouse_filter = Control.MOUSE_FILTER_IGNORE
	was.alignment = BoxContainer.ALIGNMENT_CENTER
	was.add_theme_constant_override("separation", 10)
	var normally := label("Normally", 20, Color(0.8, 0.78, 0.74))
	normally.autowrap_mode = TextServer.AUTOWRAP_OFF
	was.add_child(normally)
	_pass_was_price = label("", 24, Color(0.85, 0.83, 0.8))
	_pass_was_price.autowrap_mode = TextServer.AUTOWRAP_OFF
	var strike := ColorRect.new()
	strike.color = Color(1.0, 0.25, 0.2)
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strike.anchor_right = 1.0
	strike.anchor_top = 0.5
	strike.anchor_bottom = 0.5
	strike.offset_left = -4
	strike.offset_right = 4
	strike.offset_top = -2
	strike.offset_bottom = 2
	_pass_was_price.add_child(strike)
	was.add_child(_pass_was_price)
	_pass_was = was
	col.add_child(was)
	_pass_buy = button("UNLOCK", 32, Color(0.45, 0.3, 0.08, 0.98), GOLD)
	_pass_buy.custom_minimum_size = Vector2(340, 88)
	_pass_buy.pressed.connect(func(): pass_buy.emit())
	# (v728) A bright band sweeps across UNLOCK every few seconds, and a red sticker on its
	# corner says the deal (SAVE 40%) or, with no deal, ONE-TIME.
	var shine_clip := Control.new()
	shine_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine_clip.clip_contents = true
	shine_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shine_clip.offset_left = 6
	shine_clip.offset_right = -6
	shine_clip.offset_top = 5
	shine_clip.offset_bottom = -9
	_pass_buy.add_child(shine_clip)
	var shine := ColorRect.new()
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = """
shader_type canvas_item;
void fragment() {
	float t = mod(TIME, 3.2) / 1.1;   // a sweep of 1.1 s, then a rest
	float x = UV.x + (UV.y - 0.5) * 0.35;
	float d = abs(x - (t * 1.6 - 0.3));
	float a = (1.0 - smoothstep(0.0, 0.09, d)) * step(t, 1.0);
	COLOR = vec4(1.0, 1.0, 0.92, a * 0.55);
}
"""
	shine.material = sm
	shine_clip.add_child(shine)
	_pass_tag = PanelContainer.new()
	_pass_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.78, 0.1, 0.1)
	tsb.border_color = Color(1, 0.92, 0.6)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(9)
	tsb.content_margin_left = 9
	tsb.content_margin_right = 9
	tsb.content_margin_top = 1
	tsb.content_margin_bottom = 3
	tsb.shadow_color = Color(0, 0, 0, 0.45)
	tsb.shadow_size = 4
	_pass_tag.add_theme_stylebox_override("panel", tsb)
	_pass_tag_label = label("ONE-TIME", 16, Color(1, 0.97, 0.9))
	_pass_tag_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	chunky(_pass_tag_label.label_settings)
	_pass_tag.add_child(_pass_tag_label)
	_pass_tag.rotation = deg_to_rad(8.0)
	_pass_buy.add_child(_pass_tag)
	_pass_buy.resized.connect(func():
		_pass_tag.reset_size()
		_pass_tag.position = Vector2(_pass_buy.size.x - _pass_tag.size.x * 0.75, -_pass_tag.size.y * 0.55))
	col.add_child(_centered(_pass_buy))
	_pass_status = label("", 18, Color(1, 0.75, 0.6))
	col.add_child(_pass_status)
	_pass_dev = label("Bone Chain is made by one developer.\nThank you for keeping it going!", 15, Color(0.7, 0.68, 0.74))
	col.add_child(_pass_dev)
	_pass_back = button("NOT NOW", 26)
	_pass_back.custom_minimum_size = Vector2(320, 70)
	_pass_back.pressed.connect(func(): show_pass(false))
	_pass_restore = button("Restore purchase", 18, Color(0.1, 0.08, 0.12, 0.9), Color(0.6, 0.55, 0.6, 0.5))
	_pass_restore.custom_minimum_size = Vector2(220, 64)
	_pass_restore.pressed.connect(func(): pass_restore.emit())
	# Version 280: FREE DIVE beside NOT NOW, while this save can still take it (Game.dive_ready).
	_pass_dive = button("FREE DIVE", 26)
	paint(_pass_dive, "green")   # a way in (as PLAY); NOT NOW goes quiet beside it
	_pass_dive.custom_minimum_size = Vector2(240, 70)
	_pass_dive.pressed.connect(func():
		Sfx.play("click")
		pass_dive.emit())
	var last := HBoxContainer.new()
	last.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last.alignment = BoxContainer.ALIGNMENT_CENTER
	last.add_theme_constant_override("separation", 14)
	last.add_child(_pass_dive)
	last.add_child(_pass_back)
	col.add_child(last)
	col.add_child(_pair(_pass_restore, privacy_button()))


## Version 279: the Early Access Deal's ribbon: deep red with a gold edge and glow, the deal
## on top ("EARLY ACCESS DEAL · 40% OFF") and the time left under it (filled in by
## _show_deal). It beats gently while it shows (_beat_deals).
func _deal_ribbon(size: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.6, 0.07, 0.09, 0.98)
	sb.border_color = GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(1.0, 0.7, 0.2, 0.45)
	sb.shadow_size = 12
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	var t := label("EARLY ACCESS DEAL", size, Color(1.0, 0.92, 0.55))
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	var left := label("", maxi(15, size - 10), Color(1, 0.96, 0.9))
	left.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(left)
	panel.visible = false
	_deal_ribbons.append(panel)
	return panel


## Fills a deal ribbon from Store.deal_now() (hidden when no deal runs).
func _show_deal(panel: PanelContainer) -> void:
	var d := Store.deal_now()
	panel.visible = not d.is_empty()
	if d.is_empty():
		return
	var v := panel.get_child(0)
	(v.get_child(0) as Label).text = "EARLY ACCESS DEAL  ·  %d%% OFF" % int(d.pct)
	var left := Store.deal_left(d)
	(v.get_child(1) as Label).text = ("Ends in " + left) if left != "" else "For a short time only"


## Version 279: the deal ribbons beat gently, their countdowns tick, and when the deal ends
## while one shows, the screens under it are filled again (prices back to normal).
func _beat_deals(delta: float) -> void:
	_deal_tick += delta
	# The title's CRYPT PASS button beats with its deal tag too.
	if _title_pass_badge.visible and _title_pass_row.is_visible_in_tree():
		_title_pass_row.pivot_offset = _title_pass_row.size * 0.5
		var kb := 1.0 + 0.04 * maxf(0.0, sin(_deal_tick * 4.2))
		_title_pass_row.scale = Vector2(kb, kb)
	elif _title_pass_row.scale != Vector2.ONE:
		_title_pass_row.scale = Vector2.ONE
	# (v728) UNLOCK on the Crypt Pass beats gently too, a breath every couple of seconds.
	if _pass_buy != null and _pass_buy.is_visible_in_tree() and not _pass_buy.disabled:
		_pass_buy.pivot_offset = _pass_buy.size * 0.5
		var kp := 1.0 + 0.035 * maxf(0.0, sin(_deal_tick * 3.0))
		_pass_buy.scale = Vector2(kp, kp)
	elif _pass_buy != null and _pass_buy.scale != Vector2.ONE:
		_pass_buy.scale = Vector2.ONE
	var any := false
	for r: PanelContainer in _deal_ribbons:
		if r.is_visible_in_tree():
			any = true
			r.pivot_offset = r.size * 0.5
			var k := 1.0 + 0.035 * maxf(0.0, sin(_deal_tick * 4.2))
			r.scale = Vector2(k, k)
	if not any or fmod(_deal_tick, 0.5) > delta:
		return
	var d := Store.deal_now()
	if d.is_empty():
		# It just ended: the ribbons go and every screen shows the plain price again.
		for r: PanelContainer in _deal_ribbons:
			r.visible = false
		for l: Label in [_title_pass_badge, _end_pass_badge]:
			l.visible = false
		_tb(_title_pass_badge, false)
		_trim_title_badges()
		if Store.instance:
			Store.instance.changed.emit()
		return
	for r: PanelContainer in _deal_ribbons:
		if r.is_visible_in_tree():
			_show_deal(r)


## Version 279: the bosses only the Pass opens, each in its own place (pictures taken in the
## game, art/ui/pass_boss_*.png), under "5 NEW PLACES, 5 NEW BOSSES" (version 281: the
## Forgemaster made it five; it was four while the Foundry borrowed the Cinder Colossus).
func _pass_bosses() -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.13, 1)
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 0.8, 0.3, 0.55)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	v.add_child(label("5 NEW PLACES, 5 NEW BOSSES", 26, GOLD))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	v.add_child(row)
	for b in [["tidecaller", "Tidecaller", "Vault"], ["tyrant", "Tyrant", "Mine"],
			["archivist", "Archivist", "Library"], ["forgemaster", "Forgemaster", "Foundry"],
			["star_eater", "Star Eater", "Abyss"]]:
		var cell := VBoxContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_theme_constant_override("separation", 0)
		# Five across (version 281): each as wide as its picture, a two-word name on two lines
		# (every name gets room for two, so the places line up), the place in one word.
		cell.custom_minimum_size.x = 95
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(0.05, 0.04, 0.06)
		fs.border_color = Color(1, 0.8, 0.3, 0.8)
		fs.set_border_width_all(2)
		fs.set_corner_radius_all(10)
		fs.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", fs)
		var img := TextureRect.new()
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img.custom_minimum_size = Vector2(95, 95)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_pass_boss_imgs.append(img)
		var path := "res://art/ui/pass_boss_%s.png" % b[0]
		if ResourceLoader.exists(path):
			img.texture = load(path)
		frame.add_child(img)
		cell.add_child(frame)
		var n := label(b[1], 16, Color(1, 0.93, 0.8))
		n.custom_minimum_size = Vector2(95, 0)
		n.autowrap_mode = TextServer.AUTOWRAP_OFF   # (v608: every name on one line, "Tyrant" for the Crystal Tyrant)
		n.add_theme_constant_override("line_spacing", -4)
		cell.add_child(n)
		var where := label(b[2], 16, Color(0.72, 0.72, 0.8))
		where.autowrap_mode = TextServer.AUTOWRAP_OFF
		cell.add_child(where)
		row.add_child(cell)
	v.add_child(label("Plus 5 new skeletons, then endless loops", 16, Color(0.85, 0.85, 0.9)))
	return panel


## Version 122: the Crypt Pass on the end screen showed your hero in the Crypt King set.
## v389 (review v388 fix 1): it is a slim gold strip under the buttons, words and a small
## SEE button, so the win screen's own hero on its rays always shows (the card hid it).
func _build_pass_card(col: Control) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.04, 0.95)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	row.add_child(v)
	var t := label("CRYPT PASS", 24, GOLD)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(t)
	_pass_card_line = label("", 17, Color(0.97, 0.93, 0.84))
	_pass_card_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pass_card_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(_pass_card_line)
	var b := button("SEE", 22, Color(0.45, 0.3, 0.08, 0.98), GOLD)
	b.custom_minimum_size = Vector2(120, 58)
	b.pressed.connect(func(): pass_pressed.emit())
	_pass_card_btn = b
	row.add_child(b)
	_pass_card = _centered(panel)
	_pass_card.visible = false
	col.add_child(_pass_card)


## Shows the strip (`def`, the hero dressed in the set, says the Pass is worth showing), or hides it.
func show_pass_card(v: bool, def := {}) -> void:
	_pass_card.visible = v and not def.is_empty()
	# v218: on the free-end offer the big priced button below is the only way to the Pass.
	_pass_card_btn.visible = not _end_offer.visible
	if _pass_card.visible:
		_pass_card_line.text = "Floors 6 to 10 and every hero"
		var deal := Store.deal_now()
		if not deal.is_empty():   # version 279
			_pass_card_line.text = "%d%% OFF for a short time!" % int(deal.pct)
	_fit_end_soon()


## One picture tile: the picture, a title and a line of text (filled in by show_pass).
## Version 279: three in a row under the bosses (two rows of two before).
func _pass_tile(pic: String, title: String) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(164, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.13, 1)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 0.8, 0.3, 0.45)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 5
	sb.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	var img := TextureRect.new()
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.custom_minimum_size = Vector2(154, 74)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_pass_tile_imgs.append(img)
	var path := "res://art/ui/places/pass_%s.webp" % pic   # (Dec 24 2026: real scenes, see tools/blender/menu_art)
	if ResourceLoader.exists(path):
		img.texture = load(path)
		# Version 439 (12-critic review fix 10: "Modes banners crop heads"): the picture is
		# cut to the card's shape from near its top, not from its middle, so the heroes'
		# and skeletons' heads stay in.
		var src: Texture2D = img.texture
		var at := AtlasTexture.new()
		at.atlas = src
		at.region = Rect2(Vector2.ZERO, src.get_size())
		img.texture = at
		img.stretch_mode = TextureRect.STRETCH_SCALE
		img.resized.connect(func():
			if img.size.x < 1.0 or img.size.y < 1.0:
				return
			var ts := src.get_size()
			var want := img.size.x / img.size.y
			if ts.x / ts.y < want:
				var rh := ts.x / want
				at.region = Rect2(0.0, (ts.y - rh) * 0.15, ts.x, rh)
			else:
				var rw := ts.y * want
				at.region = Rect2((ts.x - rw) * 0.5, 0.0, rw, ts.y))
	v.add_child(img)
	var t := label(title, 17, Color(1, 0.93, 0.8))
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	var d := label("", 13, Color(0.78, 0.78, 0.84))
	d.custom_minimum_size = Vector2(154, 0)
	v.add_child(d)
	_pass_tiles.append(d)
	return panel


## `price` is Google Play's price text ("" until it arrives), `status` a line under the button.
func show_pass(v: bool, owned := false, price := "", status := "") -> void:
	_pass_box.visible = v
	if v:
		_park_toast()   # v218
	if not v:
		_pass_hero.set_active(false)
		if Store.instance:
			Store.instance.cancel_wait()
		return
	# (hard-pass fix 2: only the heroes this player hasn't hired yet; it said "saves 600
	# coins" to players who had bought them all)
	var coins_of_heroes := 0
	var hcfg := Game._load_save()
	for h: Dictionary in Heroes.LIST:
		if not Heroes.unlocked(hcfg, str(h.id)) and not Heroes.pass_only(str(h.id)):
			coins_of_heroes += int(h.cost)
	# (v608, review of 598 fix 10: "the Crypt Pass is paragraph after paragraph": one line each)
	_pass_tiles[0].text = "for every hero"
	_pass_tiles[1].text = "replay any time"
	_pass_tiles[2].text = "up to Curse\u00a0Level\u00a0%d" % Curses.max_level()   # (v693: one "level" name)
	# (v729: the Pass's own fifth hero leads)
	_pass_more.text = ("+ Hollis, the 5th hero\n+ every other hero unlocked (saves %s coins)" % Hud.thousands(coins_of_heroes)) if coins_of_heroes > 0 \
		else "+ Hollis, the 5th hero\n+ Daily Crypt practice runs"
	# v220 (v219 review): the event perks while an event runs.
	if not Events.current().is_empty():
		# (Hard pass round 6: "+ Hollis + all 4 heroes" read as four heroes in all, with Hollis
		# the fifth; and it said so to players who had every hero already.)
		_pass_more.text = ("+ Hollis and every locked hero" if coins_of_heroes > 0 else "+ Hollis, the 5th hero") \
				+ "\n+ Event look: %s" % Events.word("pass_set")   # (no "the": it wrapped "set" to a third line)
	_pass_buy.disabled = owned
	# On a Play install the button waits for Play's price in the player's own currency;
	# elsewhere (the test build, which can't buy) it shows the US price.
	# Version 279: during the Early Access Deal, the deal's price.
	var d := Store.deal_now()
	var shown_price := price if price != "" else ("" if Store.can_buy() else Store.FALLBACK_PRICE)
	if not d.is_empty():
		shown_price = str(d.price)
	_pass_buy.text = "OWNED - THANK YOU!" if owned else ("UNLOCK  " + shown_price).strip_edges()
	_pass_buy.add_theme_font_size_override("font_size", 26 if owned else 32)
	_pass_tag.visible = not owned
	_pass_tag_label.text = ("SAVE %d%%" % int(d.pct)) if not d.is_empty() else "ONE-TIME"
	(_pass_buy.get_child(0) as Control).visible = not owned   # the shine
	_show_deal(_pass_deal)
	_pass_was.visible = not owned and not d.is_empty() and str(d.get("full", "")) != ""
	_pass_was_price.text = str(d.get("full", ""))
	_pass_status.text = status
	_pass_status.visible = status != ""
	_pass_dev.visible = not owned
	# Version 280: the Free Dive, from the title only (an end screen's run is still on).
	var dive := not owned and Game.state == Game.State.TITLE and Game.dive_ready()
	_pass_dive.visible = dive
	_pass_back.custom_minimum_size.x = 240 if dive else 320
	paint(_pass_back, "slate" if dive else "blue")
	_pass_dev.text = "Not sure yet? Dive into floor 6 once for free:\nthe Drowned Vault and its Tidecaller." if dive \
		else "Bone Chain is made by one developer.\nThank you for keeping it going!"
	_pass_back.text = "BACK" if owned else "NOT NOW"
	_pass_restore.visible = not owned
	_fit_pass.call_deferred()


## Version 279: short phones (16:9) shrink the whole Pass screen a little so its last row of
## buttons stays on screen (it grew with the bosses and the deal).
func _fit_pass() -> void:
	if not _pass_box.visible:
		return
	_pass_col.scale = Vector2.ONE
	_pass_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pass_col.offset_left = 16
	_pass_col.offset_right = -16
	_pass_col.offset_top = 16
	_pass_col.offset_bottom = -16
	var room := _pass_box.size.y - 32.0
	# (v618: the spare height of a tall phone, given to the hero and the pictures)
	_pass_hero.visible = false
	for img in _pass_boss_imgs:
		img.custom_minimum_size.y = 95.0
	for img in _pass_tile_imgs:
		img.custom_minimum_size.y = 74.0
	# Version 692 (12-critic review of 686, fix 2, critic K: "the Crypt Pass stays one centred
	# column on wide phones, with empty bands at the sides"): on a wide phone your hero stands
	# in the whole Crypt King set on the left, full height, and the offer fills the right.
	var side_w := clampf(_pass_box.size.x - 32.0 - 512.0 - 10.0, 0.0, 400.0)
	var side := is_wide(_pass_box) and side_w >= 150.0
	if side:
		if _pass_hero.get_parent() != _pass_box:
			_pass_hero.reparent(_pass_box, false)
		_pass_col.offset_left = 16.0 + side_w + 10.0
		var hh := minf(room * 0.78, side_w * 2.6)
		_pass_hero.min_half_w = 1.4   # (v728: 0.8 showed a close-up, the crossbow across the face and cut at the edges)
		_pass_hero.view_h = 0.0
		_pass_hero.custom_minimum_size = Vector2(side_w, hh)
		_pass_hero.size = Vector2(side_w, hh)
		_pass_hero.position = Vector2(10.0, 16.0 + (room - hh) * 0.5)
		_pass_hero.fit_to(Vector2(side_w, hh))
		_pass_hero.visible = true
		_pass_dress_hero()
	elif _pass_hero.get_parent() != _pass_head:
		_pass_hero.reparent(_pass_head, false)
		_pass_head.move_child(_pass_hero, 0)
	var spare := room - _pass_col.get_combined_minimum_size().y
	if not side:
		# (v728: on every phone, beside the title; a tall phone's spare height makes it bigger)
		_pass_hero.min_half_w = 0.55
		_pass_hero.view_h = 0.0
		var hh := clampf(200.0 + (spare - 30.0) * 0.6, 200.0, 300.0)
		# (v730: no wider than 190, so the plate keeps room for CRYPT PASS on one line; once
		# owned, a tall phone's spare height made the hero 258 wide and the title broke in two)
		var hw := minf(hh * 0.86, 190.0)
		hh = minf(hh, hw / 0.86 + 20.0)
		_pass_hero.custom_minimum_size = Vector2(hw, hh)
		_pass_hero.fit_to(Vector2(hw, hh))
		_pass_hero.visible = true
		_pass_dress_hero()
		spare = room - _pass_col.get_combined_minimum_size().y
	if spare > 40.0:
		for img in _pass_boss_imgs:
			img.custom_minimum_size.y = 95.0 + minf(spare * 0.35, 40.0)
		for img in _pass_tile_imgs:
			img.custom_minimum_size.y = 74.0 + minf(spare * 0.3, 46.0)
	var need := _pass_col.get_combined_minimum_size().y
	var k := minf(1.0, room / maxf(need, 1.0))
	_pass_col.pivot_offset = Vector2(_pass_col.size.x * 0.5, 0.0)
	_pass_col.scale = Vector2(k, k)
	if k < 1.0:
		_pass_col.position.y = 16.0 + (room - need * k) * 0.5


## The Pass screen's hero: the one you play, in the whole Crypt King set.
func _pass_dress_hero() -> void:
	var cfg := Game._load_save()
	var kit := {}
	for slot: String in HeroStyle.PASS_SLOTS:
		kit[slot] = HeroStyle.pass_key(slot)
	# (Version 730: before you own the Pass, Hollis stands there: the hero you get with it)
	var id := Heroes.selected(cfg)
	if not Store.owned(cfg):
		for h: Dictionary in Heroes.LIST:
			if h.get("pass", false):
				id = str(h.id)
				break
	_pass_hero.show_hero(HeroStyle.dressed(Heroes.get_hero(id), kit))
	_pass_hero.set_active(true)


## The Daily Crypt screen: today's theme, hero and three rules, and START.
func _build_daily() -> void:
	_daily_box = overlay(Color(0.03, 0.02, 0.05, 0.96), "sundial")   # (version 408: the Sundial Court)
	add_child(_daily_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 22
	col.offset_right = -22
	col.offset_top = 24
	col.offset_bottom = -24
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	_daily_box.add_child(col)
	_daily_col = col
	_daily_title = label("DAILY CRYPT", 46, GOLD)
	col.add_child(_daily_title)
	# Version 396 (visual review of v388, fix 9): the screen was all words. The day's hero
	# stands on the left in front of a sun, with the day's theme, floors and weather beside.
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	_daily_hero_box = Control.new()
	_daily_hero_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_hero_box.custom_minimum_size = Vector2(176, 176)
	_daily_hero_box.draw.connect(_draw_daily_sun)
	_daily_hero = HeroStage.new(Vector2(176, 176))
	_daily_hero.soft_edge = true
	_daily_hero.custom_minimum_size = Vector2(176, 176)
	_daily_hero.size = Vector2(176, 176)
	_daily_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_hero_box.add_child(_daily_hero)
	top.add_child(_daily_hero_box)
	_daily_top = top
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.custom_minimum_size = Vector2(290, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6)
	top.add_child(words)
	_daily_words = words
	_daily_theme = label("", 24, Color(1, 0.93, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	words.add_child(_daily_theme)
	_daily_info = label("", 18, Color(0.8, 0.8, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	words.add_child(_daily_info)
	# (v719, the two-line copy pass: the day's line and the hero line were one label, three or
	# four lines on a wide phone; each is its own now, two lines at most)
	_daily_meta = label("", 18, Color(0.8, 0.8, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	words.add_child(_daily_meta)
	# (v693: in a narrow column "Knight  ·  3 floors  · / score x1.3" left a dot at a line end:
	# the score goes on its own line when the hero line will not fit)
	_daily_meta.resized.connect(_daily_fit)
	var sky := HBoxContainer.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.add_theme_constant_override("separation", 8)
	words.add_child(sky)
	_daily_sky_icon = BlessingIcon.new()
	_daily_sky_icon.zoom = 0.7
	_daily_sky_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sky.add_child(_daily_sky_icon)
	_daily_sky = label("", 18, Color(1.0, 0.85, 0.5), HORIZONTAL_ALIGNMENT_LEFT)
	_daily_sky.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sky.add_child(_daily_sky)
	# (Archero 2 review fix 3: "a weekly chest for playing any 5 of 7 days") the week under the
	# day's words: a disc a day, gold once played, then the chest; a tap says what it is
	_daily_week = WeekChest.Strip.new()
	_daily_week.pressed.connect(func() -> void:
		Sfx.play("click")
		if not _daily_tip.visible:
			_daily_tip.visible = true
			_fit_daily.call_deferred()
		_daily_tip.text = WeekChest.tip(Game._load_save())
		_daily_tip.label_settings.font_color = GOLD.lightened(0.2)
		_daily_tip_t = 0.0
		var tw := _daily_tip.create_tween()
		_daily_tip.modulate.a = 0.0
		tw.tween_property(_daily_tip, "modulate:a", 1.0, 0.15))
	words.add_child(_daily_week)
	# Version 618 (12-critic review of 609, fix 2, phone shapes: "Daily leaves the lower third
	# as bare floor"): what height the screen has spare, short of room for the shrine, goes
	# between the hero, the rules and the run, a third each, not all under the button.
	for k in 2:
		var gap := Control.new()
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_daily_gaps.append(gap)
	col.add_child(_daily_gaps[0])
	# Version 657 (12-critic review of 633, fix 5: "each mode one picture"; critic I: "The Daily
	# is three rows of rule text, and it never shows what you win ... three rule icons with one
	# word each, and the prize on a plinth"): the day's three rules are medallions, each its
	# picture in a ring of its kind's colour (green helps, red curses, gold trades) and its name;
	# a tap says what it does, under them. Today's streak gift stands on a plinth by the words.
	_daily_rules = HBoxContainer.new()
	_daily_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_rules.alignment = BoxContainer.ALIGNMENT_CENTER
	_daily_rules.add_theme_constant_override("separation", 10)
	col.add_child(_daily_rules)
	_daily_tip = label("", 17, Color(0.86, 0.84, 0.9))
	_daily_tip.custom_minimum_size = Vector2(0, 40)
	col.add_child(_daily_tip)
	col.add_child(_daily_gaps[1])
	var prize_row := HBoxContainer.new()
	prize_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prize_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prize_row.add_theme_constant_override("separation", 12)
	col.add_child(prize_row)
	_daily_prize_row = prize_row
	_daily_prize = Stall.Plinth.new()
	_daily_prize.tint = GOLD
	_daily_prize.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_prize.custom_minimum_size = Vector2(150, Stall.ROW_H - Stall.BOARD)
	prize_row.add_child(_daily_prize)
	_daily_status = label("", 18, Color(1, 0.8, 0.6))
	_daily_status.custom_minimum_size = Vector2(250, 0)
	prize_row.add_child(_daily_status)
	_daily_go = button("START", 30, Color(0.45, 0.3, 0.08, 0.98), GOLD)
	_daily_go.custom_minimum_size = Vector2(340, 86)
	# (40-critic round 3, fix 3: "a big gold CRYPT PASS $4.99 where START was: the Daily ends on
	# a locked door") once today's Official run is done without the Pass, the big button plays
	# a run (or the saved one), and the Pass is a small plain line under it
	_daily_go.pressed.connect(func():
		if _daily_open:
			_guarded(_daily_go, daily_start)
		elif _title_continue.visible:
			continue_pressed.emit()
		else:
			play_pressed.emit())
	_daily_go_box = VBoxContainer.new()
	_daily_go_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_go_box.add_theme_constant_override("separation", 8)
	_daily_go_box.add_child(_centered(_daily_go))
	_daily_pass = button("", 17, Color(0.09, 0.07, 0.11, 0.9), Color(0.7, 0.62, 0.45, 0.45))
	_daily_pass.custom_minimum_size = Vector2(300, 46)
	_daily_pass.add_theme_color_override("font_color", Color(0.86, 0.8, 0.68))
	_daily_pass.pressed.connect(func() -> void: pass_pressed.emit())
	_daily_pass.visible = false
	_daily_go_box.add_child(_centered(_daily_pass))
	col.add_child(_daily_go_box)
	_daily_next = label("", 16, Color(0.92, 0.9, 0.96))
	_daily_next.label_settings.outline_size = 7   # (v646, the phone-shape check: on wide phones the line sits on the bronze sundial; grey on brown was hard to read)
	_daily_next.label_settings.outline_color = Color(0.04, 0.02, 0.06, 0.95)
	col.add_child(_daily_next)
	_daily_board = button("TODAY'S LEADERBOARD", 22, Color(0.05, 0.2, 0.1, 0.97), Color(0.5, 1.0, 0.65))
	_daily_board.custom_minimum_size = Vector2(340, 66)
	_daily_board.pressed.connect(func():
		Sfx.play("click")
		show_leaders("daily"))
	_daily_board.visible = false
	col.add_child(_centered(_daily_board))
	# (773 bug sweep: on a 16:9 phone signed in to Play Games, with a gift on its plinth or a
	# best and a rank to say, the column ran past the bottom and TODAY'S LEADERBOARD slid
	# under BACK) when the column will not fit, the board's button stands in the bottom-right
	# corner, on BACK's row, and the column's gaps close up a little.
	_daily_board_corner = button("LEADERBOARD", 22, Color(0.05, 0.2, 0.1, 0.97), Color(0.5, 1.0, 0.65))
	_daily_board_corner.custom_minimum_size = Vector2(250, 72)
	_daily_board_corner.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_daily_board_corner.offset_left = -274
	_daily_board_corner.offset_right = -24
	_daily_board_corner.offset_top = -96
	_daily_board_corner.offset_bottom = -24
	_daily_board_corner.pressed.connect(func():
		Sfx.play("click")
		show_leaders("daily"))
	_daily_board_corner.visible = false
	_daily_box.add_child(_daily_board_corner)
	# Version 676 (12-critic review of 662, fix 3: "on wide the Daily loses its seal altar
	# entirely and the timer sits on the sundial rim"; "wide: seal altar beside the rules"): on
	# a wide phone the day's hero and its words stand on the left, and the rules, the gift and
	# the run on the right, so the screen is short enough for the seal and its candles on the
	# floor under them, as on a tall phone (and the timer stays off the sundial).
	_daily_pair = HBoxContainer.new()
	_daily_pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_pair.alignment = BoxContainer.ALIGNMENT_CENTER
	_daily_pair.add_theme_constant_override("separation", 20)
	_daily_pair.visible = false
	col.add_child(_daily_pair)
	_daily_left = VBoxContainer.new()
	_daily_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_left.alignment = BoxContainer.ALIGNMENT_CENTER
	_daily_left.add_theme_constant_override("separation", 8)
	var edge := Control.new()   # (the pair's gap keeps the day's words off the screen's edge)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_pair.add_child(edge)
	_daily_pair.add_child(_daily_left)
	_daily_right = VBoxContainer.new()
	_daily_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_right.alignment = BoxContainer.ALIGNMENT_CENTER
	_daily_right.add_theme_constant_override("separation", 10)
	_daily_pair.add_child(_daily_right)
	_daily_box.resized.connect(func() -> void: if _daily_box.visible: _fit_daily())
	MenuBackdrop.of(_daily_box).shrine_min = 240.0
	var back := button("BACK", 26)
	back.pressed.connect(func(): show_daily(false))
	_frame(_daily_box, col, back)


## info: {title, theme, theme_text, hero, mult, rules: [{title, text, kind}], status, open, practice, next}
func show_daily(v: bool, info := {}) -> void:
	_daily_box.visible = v
	var def: Dictionary = info.get("hero_def", {})
	_daily_hero.set_active(v and not def.is_empty())
	if not v:
		return
	explain_once("daily", _daily_box)
	_daily_open = info.open
	_daily_title.text = info.title
	# (v608, review of 598 fix 10: "the Daily header stacks six lines": the day's name, what it
	# does, then hero, floors and score on one line; the weather by its name alone)
	_daily_theme.text = str(info.theme)
	_daily_info.text = no_widow(str(info.theme_text))
	_daily_meta.text = daily_meta(str(info.hero), str(info.mult))
	_daily_fit()
	if not def.is_empty():
		_daily_hero.show_hero(def)
	_daily_week.show_week(Game._load_save())
	var sky: Dictionary = info.get("weather", {})
	_daily_sky.text = str(sky.get("name", ""))
	_daily_sky_icon.show_icon("w_" + str(sky.get("id", "clear")), "bolt", Color(1.0, 0.8, 0.4))
	for c in _daily_rules.get_children():
		c.queue_free()
	# (759 fix 4) on a short phone with a gift on its plinth, the medals drop their names: the
	# rules in words under them say them, and the run button keeps clear of BACK
	var named := not (int(info.get("gift", 0)) > 0 and get_viewport().get_visible_rect().size.y < 1000.0 and not is_wide(_daily_box))
	for r: Dictionary in info.rules:
		_daily_rules.add_child(_rule_medal(r, DAILY_MEDAL_WIDE if is_wide(_daily_box) else 150.0, named))
	# (40-critic review of 759, fix 4: "the Daily's rules are three icons: say them in words")
	# every rule of the day in words under the medals; a tap still lights one up
	_daily_tip.text = _daily_rule_words(info.rules)
	_daily_tip.label_settings.font_color = Color(0.86, 0.84, 0.9)
	_daily_tip.label_settings.font_size = 15
	_daily_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_daily_tip_t = 0.0
	# (round-4 fix 2: "the done screen is ten lines") once today's run is played its rules
	# step aside; a tap on a medal or the week still says what it is
	_daily_tip.visible = not bool(info.get("practice", false))
	_daily_status.text = info.status
	var gift := int(info.get("gift", 0))
	_daily_prize.visible = gift > 0
	_daily_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if gift > 0 else HORIZONTAL_ALIGNMENT_CENTER
	# (773 bug sweep: "Official run done · best / 4,180." broke after "best") with no gift
	# beside it the words take the column's width
	_daily_status.custom_minimum_size.x = 250.0 if gift > 0 else 440.0
	if gift > 0:
		_daily_prize.setup("DAY %d GIFT" % int(info.get("day", 1)), gift, "buy")
		_daily_prize.prize_figure(HaulShelf.coins_kind(gift))
	# (round-2 Archero 2 review: "GET THE CRYPT PASS shows no price") the price on the button
	var pp := pass_price()
	if info.open:
		_daily_go.text = "PLAY PRACTICE" if info.practice else "START OFFICIAL RUN"
	elif _title_continue.visible:
		_daily_go.text = "CONTINUE YOUR RUN"
	else:
		var f := Game.chosen_start(Game._load_save())
		_daily_go.text = "PLAY FLOOR %d" % f if f > 1 else "PLAY A RUN"
	_daily_go.add_theme_font_size_override("font_size", 26)
	# (round 3 fix 3) the Pass in one small line, with its price
	_daily_pass.visible = not info.open
	_daily_pass.text = ("Practice runs: Crypt Pass  " + pp) if pp != "" else "Practice runs come with the Crypt Pass"
	_daily_rank = str(info.get("rank", ""))
	_daily_next_text = str(info.next)
	_daily_status_text = str(info.status)
	_show_daily_rank()
	# (759 review fix 4: "your rank among friends") signed in to Play Games: today's rank on
	# the friends board, when it comes back
	if Leaders.available() and Leaders.instance:
		if not Leaders.instance.scores.is_connected(_on_daily_friends):
			Leaders.instance.scores.connect(_on_daily_friends)
		Leaders.instance.load_scores("daily_friends", "daily", Leaders.SPAN_DAILY, Leaders.FRIENDS)
	_daily_board_on = Leaders.available()
	_daily_board.visible = true
	(_daily_board.get_parent() as Control).visible = _daily_board_on
	_daily_board_corner.visible = false
	_fit_daily.call_deferred()


var _daily_rank := ""
var _daily_next_text := ""


## (round-2 Archero 2 review fix 3) a full Week Chest opens over the Daily screen; its button
## opens the Bone Drop it held (`on_drop`).
func open_week_chest(coins: int, on_drop: Callable, week := "") -> void:
	var o := WeekChestOpen.new(coins, Game._load_save(), week)
	o.open_drop.connect(func() -> void:
		show_daily(false)
		on_drop.call())
	add_child(o)
	if _title_daily:
		refresh_title_daily()


## "Loaded Dice: ...", one line a rule.
static func _daily_rule_words(rules: Array) -> String:
	var out := []
	for r: Dictionary in rules:
		out.append("%s: %s" % [str(r.title), str(r.text)])
	return "\n".join(out)


func _on_daily_friends(tag: String, list: Array, error: String) -> void:
	if tag != "daily_friends" or not _daily_box.visible or error != "" or list.is_empty():
		return
	var line := friends_line(list, Curses.daily_best(Game._load_save()))
	if line == "":
		return
	_daily_rank = line
	_show_daily_rank()


## (Archero 2 review fix 3: "You beat 2 of 5 friends today") today's Daily against the friends
## on the Play Games board `list` (the player's own row left out): how many today's best `mine`
## beat, or who leads before the player has played. Empty with no friend on the board.
static func friends_line(list: Array, mine: int) -> String:
	var others := list.filter(func(e) -> bool: return e is Dictionary and not bool(e.get("me", false)))
	if others.is_empty():
		return ""
	var n := others.size()
	var top: Dictionary = others[0]
	for e: Dictionary in others:
		if int(e.get("score", 0)) > int(top.get("score", 0)):
			top = e
	var who := str(top.get("name", "?"))
	var best := thousands(int(top.get("score", 0)))
	# (kept short: on a wide phone the line shares the right-hand column)
	if mine <= 0:
		return ("%s played today: %s" % [who, best]) if n == 1 else "%s leads %d friends today: %s" % [who, n, best]
	var beat := others.filter(func(e: Dictionary) -> bool: return int(e.get("score", 0)) < mine).size()
	if beat == n:
		return "You beat your friend today!" if n == 1 else "You beat all %d friends today!" % n
	if beat == 0:
		return "Top friend today: %s, %s" % [who, best]
	return "You beat %d of %d friends today" % [beat, n]


var _daily_status_text := ""


## The rank line: beside the gift on its plinth when there is one (a 16:9 phone has no room
## for one more line under the run button then), else over the next Daily's time.
func _show_daily_rank() -> void:
	var beside := _daily_prize.visible and _daily_rank != ""
	_daily_status.text = _daily_status_text + ("\n\n" + _daily_rank if beside else "")
	_daily_next.text = (_daily_rank + "\n" if _daily_rank != "" and not beside else "") + _daily_next_text


## The Daily's hero, floors and score line (v693: "x1.3" alone said nothing; v719: single
## spaces round the dots, so "Barbarian · 3 floors · score x1.45" keeps to one line).
static func daily_meta(hero: String, mult: String) -> String:
	return "%s · %d\u00a0floors · score\u00a0x%s" % [hero, Curses.DAILY_FLOORS, mult]


func _fit_daily() -> void:
	for g in _daily_gaps:
		g.custom_minimum_size.y = 0.0
	# (v676: the wide layout; see _daily_pair)
	var wide := is_wide(_daily_box)
	var run: Array[Control] = [_daily_rules, _daily_tip, _daily_prize_row, _daily_go_box, _daily_next, _daily_board.get_parent() as Control]
	if wide != _daily_pair.visible:
		if wide:
			_daily_top.reparent(_daily_left, false)
			_daily_words.reparent(_daily_left, false)
			for c in run:
				c.reparent(_daily_right, false)
			_daily_col.move_child(_daily_pair, _daily_title.get_index() + 1)
		else:
			_daily_top.reparent(_daily_col, false)
			_daily_col.move_child(_daily_top, _daily_title.get_index() + 1)
			_daily_words.reparent(_daily_top, false)
			var after: Array[Control] = [_daily_gaps[0], _daily_rules, _daily_gaps[1], _daily_prize_row, run[3], _daily_next]
			for i in run.size():
				run[i].reparent(_daily_col, false)
				_daily_col.move_child(run[i], after[i].get_index() + 1)
			_daily_col.move_child(_daily_pair, -1)
		_daily_pair.visible = wide
	# Version 721 (v708 review fix 3c, critic K: "wide Daily: rules squeezed into 4 narrow
	# lines"): on a wide phone the day's hero stands larger in its gate, and the words under it
	# take the column's width (two lines, not four); the medals beside are a little narrower.
	_daily_words.custom_minimum_size.x = DAILY_WORDS_WIDE if wide else 290.0
	# (round-4 fix 2, Fold check: the run's words at 440 made the right column wider than the
	# screen, so its lines ran off the edge) on a wide phone they keep to the medals' width
	if not _daily_prize.visible:
		_daily_status.custom_minimum_size.x = 340.0 if wide else 440.0
	var hs := DAILY_HERO_WIDE if wide else (150.0 if _daily_prize.visible and _daily_box.size.y < 1000.0 else 176.0)   # (759 fix 4: room for the rules in words)
	if not is_equal_approx(_daily_hero_box.custom_minimum_size.x, hs):
		_daily_hero_box.custom_minimum_size = Vector2(hs, hs)
		_daily_hero.custom_minimum_size = Vector2(hs, hs)
		_daily_hero.size = Vector2(hs, hs)
		_daily_hero.fit_to(Vector2(hs, hs))
		_daily_hero_box.queue_redraw()
	_daily_col.add_theme_constant_override("separation", 12)
	await get_tree().process_frame
	if not _daily_box.visible:
		return
	var col := _daily_gaps[0].get_parent() as Control
	var spare := col.size.y - col.get_combined_minimum_size().y
	# (773 bug sweep) the column's room is the screen less the frame's top and BACK's row; a
	# column taller than that grows down under BACK, so look at what it needs, not its size
	var room := _daily_box.size.y - _daily_col.offset_top + _daily_col.offset_bottom
	var wrap := _daily_board.get_parent() as Control
	var sep := 12.0
	var board_h := wrap.get_combined_minimum_size().y + sep
	var need := _daily_col.get_combined_minimum_size().y + (0.0 if wrap.visible else board_h)
	var corner := _daily_board_on and not wide and need > room + 1.0
	wrap.visible = _daily_board_on and not corner
	_daily_board_corner.visible = corner
	if corner:
		need -= board_h
	if not wide and need > room + 1.0:
		var gaps := -1
		for c in _daily_col.get_children():
			if c is Control and (c as Control).visible:
				gaps += 1
		var cut := ceilf((need - room) / float(maxi(gaps, 1)))
		_daily_col.add_theme_constant_override("separation", int(maxf(sep - cut, 2.0)))
	if not wide:
		spare = room - need
	if spare > 40.0 and spare < 300.0 and not wide:   # (from 300 the backdrop's shrine fills the floor; v676: on a wide phone the floor is the shrine's, from 240)
		for g in _daily_gaps:
			g.custom_minimum_size.y = spare / 3.0


## Version 137: the leaderboard screen, on "daily", "weekly" or "best".
func show_leaders(key := "daily") -> void:
	_leaders.open(key)


func leaders_visible() -> bool:
	return _leaders.visible


func close_leaders() -> void:
	_leaders.close()


func daily_visible() -> bool:
	return _daily_box.visible


# ---------------------------------------------------------------- Omens

func _build_omens() -> void:
	_omen_box = overlay(Color(0.03, 0.01, 0.03, 0.96), "blood")
	add_child(_omen_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 22
	col.offset_right = -22
	col.offset_top = 24
	col.offset_bottom = -24
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	_omen_box.add_child(col)
	col.add_child(label("CHOOSE AN OMEN", 44, Color(0.95, 0.4, 0.42)))
	_omen_info = label("", 20, Color(1, 0.9, 0.8))
	col.add_child(_omen_info)
	var gap_top := Control.new()
	gap_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap_top)
	_omen_rows = VBoxContainer.new()
	_omen_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_omen_rows.add_theme_constant_override("separation", 16)
	col.add_child(_omen_rows)
	# (v730: "Your Omens" under the rules, not under the cards: on a tall phone it sat on the
	# blood seal drawn at the foot of the screen)
	_omen_have = label("", 17, Color(0.75, 0.72, 0.8))
	col.add_child(_omen_have)
	col.move_child(_omen_have, _omen_info.get_index() + 1)
	var gap_low := Control.new()   # (v730: the cards in the middle of the screen, not its top half)
	gap_low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap_low.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap_low.size_flags_stretch_ratio = 1.4
	col.add_child(gap_low)
	var back := button("BACK", 24)
	back.pressed.connect(func(): show_omens(false))
	_frame(_omen_box, col, back)


## choices: three Omens ({id, title, text}); `have` lists the Omens already in play.
func show_omens(v: bool, choices := [], next_loop := 2, have := "") -> void:
	_omen_box.visible = v
	if v and _coins_box:   # (the coin count, drawn over overlays, sat on the title; the game may be paused here)
		_coins_box.modulate.a = 0.0
		_coins_box.visible = false
	if not v:
		return
	_omen_info.text = "Loop %d. Omens stack: the harder the Omen,\nthe bigger its reward. Full health and +%d rerolls." % [next_loop, Loops.LOOP_REROLLS]
	for c in _omen_rows.get_children():
		c.queue_free()
	for o: Dictionary in choices:
		# v241: the rule Omens say more, so their line breaks (an unbroken line widened the
		# whole screen past the phone's edge).
		# (Version 730, production lookover polish: a card with its own sigil, the name in
		# big letters and the rule under it; the three plain text buttons sat in the top
		# half of an empty screen)
		# 40-critic review of 759, fix 4 ("the three Omen cards read as one"): a framed card
		# in its danger's colour (amber, ember, blood-violet), the danger in skulls, and its
		# own reward big on the right: more score for the harder ones, coins for Gold.
		var danger := int(o.get("danger", 2))
		var edge: Color = [Color(1.0, 0.72, 0.3), Color(1.0, 0.45, 0.25), Color(0.9, 0.3, 0.75)][clampi(danger, 1, 3) - 1]
		var b := button("", 22, Color(0.16, 0.06, 0.09, 0.98), Color(edge, 0.9))
		b.custom_minimum_size = Vector2(0, 136)
		for st: String in ["normal", "hover", "pressed"]:
			var sb := b.get_theme_stylebox(st) as StyleBoxFlat
			if sb:
				sb = sb.duplicate() as StyleBoxFlat
				sb.set_border_width_all(3)
				sb.border_width_bottom = 6
				sb.border_color = edge if st != "pressed" else edge.lightened(0.3)
				sb.bg_color = Color(0.16, 0.06, 0.09, 0.98).lerp(Color(edge.darkened(0.7), 0.98), 0.25) if st == "normal" else sb.bg_color
				sb.shadow_color = Color(edge, 0.25)
				sb.shadow_size = 6
				b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): omen_picked.emit(o.id))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		full(row)
		row.offset_left = 12
		row.offset_right = -12
		row.offset_top = 10
		row.offset_bottom = -12
		b.add_child(row)
		var sigil := OmenSigil.new()
		sigil.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sigil.show_for(str(o.id))
		row.add_child(sigil)
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 2)
		row.add_child(words)
		var title_l := label(str(o.title).trim_prefix("Omen of ").trim_prefix("the ").to_upper(), 24, Color(1.0, 0.88, 0.74))
		title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		chunky(title_l.label_settings)
		words.add_child(title_l)
		words.add_child(_danger_row(danger, edge))
		var rule := label(Loops.words(o), 18, Color(0.95, 0.9, 0.86))
		rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule.custom_minimum_size.x = 120
		words.add_child(rule)
		row.add_child(_omen_reward(o, edge))
		_omen_rows.add_child(b)
	_omen_have.text = "Your Omens: " + have if have != "" else "No Omens yet"


## "DANGER" and three little skulls, `n` of them lit in `col`.
func _danger_row(n: int, col: Color) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	var w := label("DANGER", 14, Color(col, 0.95), HORIZONTAL_ALIGNMENT_LEFT)
	w.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(w)
	var pips := Control.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.custom_minimum_size = Vector2(66, 20)
	pips.draw.connect(func():
		for k in 3:
			var c := Vector2(10.0 + k * 22.0, 9.0)
			var lit := k < n
			var bone := col.lightened(0.35) if lit else Color(0.4, 0.34, 0.38, 0.6)
			pips.draw_circle(c, 8.0, bone)
			pips.draw_rect(Rect2(c + Vector2(-4.5, 4.0), Vector2(9.0, 5.5)), bone)
			var ink := Color(0.12, 0.04, 0.06)
			pips.draw_circle(c + Vector2(-3.2, -0.5), 2.4, ink)
			pips.draw_circle(c + Vector2(3.2, -0.5), 2.4, ink)
			pips.draw_line(c + Vector2(-1.5, 6.0), c + Vector2(-1.5, 9.5), ink, 1.2)
			pips.draw_line(c + Vector2(1.5, 6.0), c + Vector2(1.5, 9.5), ink, 1.2))
	row.add_child(pips)
	return row


## An Omen card's reward: "+40%" big over SCORE, or Gold's "+50%" over COINS (its score under).
func _omen_reward(o: Dictionary, edge: Color) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.03, 0.05, 0.92)
	sb.border_color = Color(edge, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(96, 0)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	var coins := str(o.id) == "gold"
	var big := label("+%d%%" % roundi((Loops.pct("gold") if coins else Loops.score_of(str(o.id))) * 100.0), 30, GOLD if coins else Color(1.0, 0.82, 0.5))
	chunky(big.label_settings)
	big.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(big)
	var what := label("COINS" if coins else "SCORE", 15, Color(1.0, 0.86, 0.6))
	what.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(what)
	if coins:
		var also := label("+%d%% score" % roundi(Loops.score_of("gold") * 100.0), 13, Color(0.85, 0.78, 0.72))
		also.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_child(also)
	return p


func omens_visible() -> bool:
	return _omen_box.visible


## Breaks `text` into lines of at most about `width` letters, at spaces.
static func _break_line(text: String, width: int) -> String:
	var lines: Array[String] = []
	var line := ""
	for w in text.split(" "):
		if line != "" and line.length() + 1 + w.length() > width:
			lines.append(line)
			line = w
		else:
			line = w if line == "" else line + " " + w
	if line != "":
		lines.append(line)
	return "\n".join(lines)


# ---------------------------------------------------------------- Reports question

## Asked once, at the end of a run: reports stay off unless the player says yes.
func _build_reports_ask() -> void:
	_ask_box = overlay(Color(0.02, 0.01, 0.03, 1.0))
	add_child(_ask_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 30
	col.offset_right = -30
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	_ask_box.add_child(col)
	col.add_child(label("HELP FIX BUGS?", 40, GOLD))
	var text := label("Send anonymous crash and run reports?\nNo name, account or ad ID. Change it any time in Settings.", 21, Color(0.9, 0.88, 0.84))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(text)
	# The full list, for anyone who wants it, one tap away.
	var more := label("Sent: a run summary, a short daily note, a random install number, your phone model, Android version and memory, and error messages with the game's recent log.", 16, Color(0.7, 0.68, 0.66))
	more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	more.visible = false
	var what := button("WHAT'S SENT?", 18, Color(0.08, 0.07, 0.1, 0.9), Color(0.5, 0.48, 0.5, 0.6))
	what.custom_minimum_size = Vector2(240, 64)
	what.pressed.connect(func():
		more.visible = not more.visible
		Sfx.play("click"))
	col.add_child(_centered(what))
	col.add_child(more)
	var yes := button("YES, SEND REPORTS", 26, Color(0.2, 0.32, 0.18, 0.97), Color(0.6, 0.95, 0.55))
	yes.custom_minimum_size = Vector2(360, 80)
	yes.pressed.connect(func(): reports_answered.emit(true))
	col.add_child(_centered(yes))
	var no := button("NO THANKS", 24)
	no.custom_minimum_size = Vector2(360, 70)
	no.pressed.connect(func(): reports_answered.emit(false))
	col.add_child(_centered(no))
	col.add_child(_centered(privacy_button()))


## Version 143: phone reminders, asked once on the title (see Game._ask_reminders_on_title).
func _build_reminders_ask() -> void:
	_rem_box = overlay(Color(0.02, 0.01, 0.03, 0.94))
	add_child(_rem_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 30
	col.offset_right = -30
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	_rem_box.add_child(col)
	col.add_child(label("NEVER MISS A NIGHT", 40, GOLD))
	_rem_text = label("", 22, Color(0.92, 0.9, 0.86))
	_rem_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_rem_text)
	var small := label("At most one a day, in the evening. Turn them off any time in Settings.", 17, Color(0.7, 0.68, 0.66))
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(small)
	var yes := button("YES, REMIND ME", 26, Color(0.2, 0.32, 0.18, 0.97), Color(0.6, 0.95, 0.55))
	yes.custom_minimum_size = Vector2(360, 80)
	yes.pressed.connect(func(): reminders_answered.emit(true))
	col.add_child(_centered(yes))
	var no := button("NO THANKS", 24)
	no.custom_minimum_size = Vector2(360, 70)
	no.pressed.connect(func(): reminders_answered.emit(false))
	col.add_child(_centered(no))
	_rem_box.visible = false


## Version 213 (hardest review fix #14): the Pass was taken away after Google Play stopped
## showing it for 3 days (a refund, or a different Google account). It used to vanish
## without a word.
func _build_pass_lost() -> void:
	_lost_box = overlay(Color(0.02, 0.01, 0.03, 0.94))
	add_child(_lost_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 30
	col.offset_right = -30
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	_lost_box.add_child(col)
	col.add_child(label("CRYPT PASS NOT FOUND", 36, GOLD))
	var t := label("Google Play no longer shows the Crypt Pass on this phone's Google account, so it has been turned off.\n\nIf you bought it, open the Play Store, switch to the account you used, then tap RESTORE.", 21, Color(0.92, 0.9, 0.86))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	var yes := button("RESTORE", 26, Color(0.2, 0.32, 0.18, 0.97), Color(0.6, 0.95, 0.55))
	yes.custom_minimum_size = Vector2(360, 80)
	yes.pressed.connect(func():
		_lost_box.visible = false
		pass_lost_restore.emit())
	col.add_child(_centered(yes))
	var ok := button("OK", 24)
	ok.custom_minimum_size = Vector2(360, 70)
	ok.pressed.connect(func(): _lost_box.visible = false)
	col.add_child(_centered(ok))
	_lost_box.visible = false


func show_pass_lost(v: bool) -> void:
	_lost_box.visible = v


func pass_lost_visible() -> bool:
	return _lost_box != null and _lost_box.visible


## `event_name`: an event on now or coming soon, named in the question. `chest`: asked just
## after the first Today Chest opened (round-6 fix 6).
func show_reminders_ask(v: bool, event_name := "", chest := false) -> void:
	if v:
		_rem_text.text = ("Get a reminder when the %s begins, when each new chapter opens, and when your Daily streak is about to end?" % event_name) \
				if event_name != "" else "Get a reminder when the Daily Crypt is ready, when events begin, and when your streak is about to end?"
		if chest:
			_rem_text.text = "Three new goals and a new Today Chest come every day. Get a reminder when you've been away a day, and before your Daily streak would end?"
	_rem_box.visible = v


func reminders_ask_visible() -> bool:
	return _rem_box.visible


## `blocked`: on in the game, but the phone won't show them (see PhoneReminders.blocked).
func set_reminders_label(on: bool, blocked := false) -> void:
	_reminders_on = on
	_reminders_button.text = ("Reminders: Blocked" if blocked else "Reminders: On") if on else "Reminders: Off"
	_toggle_look(_reminders_button, on and not blocked)


func show_reports_ask(v: bool) -> void:
	_ask_box.visible = v


func reports_ask_visible() -> bool:
	return _ask_box.visible


## A daily rule: green helps, red is a curse, gold is a trade-off.
## Version 657: a rule of the day as a medallion: its picture in a ring of its kind's colour,
## its name under it. A tap writes what it does under the three (_daily_tip).
func _rule_medal(r: Dictionary, w := 150.0, named := true) -> Button:   # (v676: w 132 on a wide phone, the rules beside the hero)
	var kinds := {"help": ["HELPS", Color(0.5, 0.95, 0.55)], "harm": ["CURSE", Color(0.95, 0.4, 0.42)], "trade": ["TRADE", GOLD]}
	var k: Array = kinds.get(r.kind, kinds.harm)
	var col: Color = k[1]
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(w, 156 if named else 126)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = Vector2((w - 112.0) * 0.5, 0)
	ring.size = Vector2(112, 112)
	ring.draw.connect(func() -> void:
		var c := ring.size * 0.5
		ring.draw_circle(c, 54.0, Color(0.06, 0.04, 0.08, 0.96))
		ring.draw_circle(c, 52.0, Color(col, 0.12))
		ring.draw_arc(c, 54.0, 0.0, TAU, 48, col, 5.0, true)
		ring.draw_arc(c, 46.0, 0.0, TAU, 48, Color(col, 0.35), 2.0, true))
	b.add_child(ring)
	if r.has("id"):
		var icon := BlessingIcon.new()
		icon.zoom = 1.15
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.show_icon("c_" + str(r.id), "bone", col)
		ring.add_child(icon)
		icon.resized.connect(func() -> void: icon.position = (ring.size - icon.size) * 0.5)
		icon.position = (ring.size - icon.custom_minimum_size) * 0.5
	var kind := label(str(k[0]), 13, Color(0.08, 0.05, 0.04))
	kind.autowrap_mode = TextServer.AUTOWRAP_OFF
	var ksb := StyleBoxFlat.new()
	ksb.bg_color = col
	ksb.set_corner_radius_all(8)
	ksb.content_margin_left = 7
	ksb.content_margin_right = 7
	kind.add_theme_stylebox_override("normal", ksb)
	b.add_child(kind)
	kind.reset_size()
	kind.position = Vector2(w * 0.5 - kind.size.x * 0.5, 100)
	var t := label(str(r.title), 18, Color.WHITE)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.position = Vector2(0, 124)
	t.size = Vector2(w, 28)
	var font: Font = t.label_settings.font if t.label_settings.font else ThemeDB.fallback_font
	while t.label_settings.font_size > 13 and font.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.label_settings.font_size).x > w - 6.0:
		t.label_settings.font_size -= 1
	t.visible = named
	b.add_child(t)
	var title := str(r.title)
	var text := str(r.text)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		if not _daily_tip.visible:
			_daily_tip.visible = true
			_fit_daily.call_deferred()
		_daily_tip.text = "%s: %s" % [title, text]
		_daily_tip.label_settings.font_color = col.lightened(0.35)
		_daily_tip_t = 0.0
		var tw := _daily_tip.create_tween()
		_daily_tip.modulate.a = 0.0
		tw.tween_property(_daily_tip, "modulate:a", 1.0, 0.15))
	return b


func _rule_row(r: Dictionary) -> Control:
	var kinds := {"help": ["HELP", Color(0.5, 0.95, 0.55)], "harm": ["CURSE", Color(0.95, 0.4, 0.42)], "trade": ["TRADE", GOLD]}
	var k: Array = kinds.get(r.kind, kinds.harm)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.1, 0.16, 0.98)
	sb.set_corner_radius_all(10)
	sb.border_width_left = 8
	sb.border_color = k[1]
	sb.content_margin_left = 18
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	if r.has("id"):   # version 396: each rule's own picture
		var icon := BlessingIcon.new()
		icon.zoom = 0.72
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.show_icon("c_" + str(r.id), "bone", k[1])
		h.add_child(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	var t := label(r.title, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(t)
	texts.add_child(label(r.text, 16, Color(0.78, 0.78, 0.84), HORIZONTAL_ALIGNMENT_LEFT))
	var tag := label(k[0], 18, k[1])
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(tag)
	return panel


func pass_visible() -> bool:
	return _pass_box.visible


## Test hook: pretend the phone has these notch margins (left, top, right, bottom, UI units).
static var fake_safe := Vector4.ZERO


## The space a notch, camera hole or rounded corners take on each side, in UI units:
## x = left, y = top, z = right, w = bottom. Zero off phones.
static func safe_margins(vp: Viewport) -> Vector4:
	if fake_safe != Vector4.ZERO:
		return fake_safe
	if not OS.has_feature("mobile") or vp == null:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	var size := vp.get_visible_rect().size
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0:
		return Vector4.ZERO
	var sx := size.x / win.x
	var sy := size.y / win.y
	return Vector4(maxf(0.0, safe.position.x * sx), maxf(0.0, safe.position.y * sy),
		maxf(0.0, (win.x - safe.end.x) * sx), maxf(0.0, (win.y - safe.end.y) * sy))


## Version 125 (audit #8): moves a control's edges in by the safe margins. The first call
## remembers the control's own offsets, so it can run every time a screen opens. An edge
## anchored to the left or top moves right or down, one anchored right or bottom moves back.
static func safe_pad(c: Control) -> void:
	if c == null or not c.is_inside_tree():
		return
	if not c.has_meta("safe_base"):
		c.set_meta("safe_base", Vector4(c.offset_left, c.offset_top, c.offset_right, c.offset_bottom))
	var b: Vector4 = c.get_meta("safe_base")
	var m := safe_margins(c.get_viewport())
	c.offset_left = b.x + (m.x if c.anchor_left < 0.5 else -m.z)
	c.offset_right = b.z + (m.x if c.anchor_right < 0.5 else -m.z)
	c.offset_top = b.y + (m.y if c.anchor_top < 0.5 else -m.w)
	c.offset_bottom = b.w + (m.y if c.anchor_bottom < 0.5 else -m.w)


func _apply_safe_area() -> void:
	# Keep the HUD clear of notches and rounded corners (phones only).
	var m := safe_margins(get_viewport())
	if m == Vector4.ZERO and not OS.has_feature("mobile"):
		return
	_safe.add_theme_constant_override("margin_left", int(m.x))
	_safe.add_theme_constant_override("margin_top", int(m.y))
	_safe.add_theme_constant_override("margin_right", int(m.z))
	_safe.add_theme_constant_override("margin_bottom", int(m.w))
	_place_title_buttons()
	# Version 123: the framed menus (title at the top, BACK in the corner) keep clear of a
	# camera hole or rounded corners too; they used to sit in the middle, away from the edges.
	var top := float(_safe.get_theme_constant("margin_top"))
	var bottom := float(_safe.get_theme_constant("margin_bottom"))
	var left := float(_safe.get_theme_constant("margin_left"))
	for f: Array in _framed:
		var col: Control = f[0]
		var back: Control = f[1]
		col.offset_top = FRAME_TOP + top
		col.offset_bottom = -FRAME_BOTTOM - bottom
		back.offset_left = 24 + left
		back.offset_right = 204 + left
		back.offset_top = -96 - bottom
		back.offset_bottom = -24 - bottom
	if _modes_tutorial != null:
		var rt := float(_safe.get_theme_constant("margin_right"))
		_modes_tutorial.offset_left = -24 - rt - MODES_TUT_W
		_modes_tutorial.offset_right = -24 - rt
		_modes_tutorial.offset_top = -96 - bottom
		_modes_tutorial.offset_bottom = -24 - bottom
	if _settings_back != null:
		_settings_back.offset_left = 24 + left
		_settings_back.offset_right = 204 + left
		_settings_back.offset_top = -96 - bottom
		_settings_back.offset_bottom = -24 - bottom
	if _armory_purse != null:
		# (grows up and left from its corner, so only that corner moves)
		var right := float(_safe.get_theme_constant("margin_right"))
		_armory_purse.offset_right = -24 - right
		_armory_purse.offset_left = _armory_purse.offset_right
		_armory_purse.offset_bottom = -36 - bottom
		_armory_purse.offset_top = _armory_purse.offset_bottom


## Version 520: the title's build line, and "TEST PHONE" when this install is marked.
func _show_build_line(note := "") -> void:
	if not is_instance_valid(_pause_build):
		return
	var cfg := Game._load_save()
	var dev := bool(cfg.get_value("telemetry", "dev", false))
	# (round-2 Archero 2 review: "the pause screen shows Install 115a10d0 to players") the
	# install code, for crash reports, shows once the build line is tapped, or on a test phone
	var code := dev or note != "" or _build_taps > 0
	_pause_build.text = "Build %s%s%s%s" % [Game.BUILD, ("  ·  Install " + Telemetry.install_id(cfg)) if code else "", "  ·  Tester phone" if dev else "", "  ·  " + note if note != "" else ""]


## 7 taps on the build line, each within 1.5 s of the last, switch the test-phone mark.
func _on_build_tap(e: InputEvent) -> void:
	# (A finger tap arrives as a mouse click too, so only clicks count, never twice.)
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var now := Time.get_ticks_msec()
	_build_taps = _build_taps + 1 if now - _build_tap_ms < 1500 else 1
	_build_tap_ms = now
	if _build_taps >= 7:
		_build_taps = 0
		var on := Telemetry.toggle_dev()
		print("[telemetry] test phone mark %s" % ("on" if on else "off"))
		# (hard-pass fix 2: player words, not "dev=1")
		_show_build_line("marked as a tester phone" if on else "tester mark removed")
	elif _build_taps >= 4:
		_show_build_line("%d more taps for the tester mark" % (7 - _build_taps))
	else:
		_show_build_line()


## The title's SETTINGS and RECORDS sit in the top corner, so they move below a notch or
## camera hole (the game runs full screen; the margins are 0 off phones).
func _place_title_buttons() -> void:
	if _safe == null or _title_settings == null or not is_instance_valid(_title_settings):
		return
	var left := float(_safe.get_theme_constant("margin_left"))
	var top := float(_safe.get_theme_constant("margin_top"))
	_title_settings.position = Vector2(20 + left, 20 + top)
	if is_instance_valid(_title_records):
		_title_records.position = Vector2(96 + left, 20 + top)
	# Version 125: the coins, logo and the button column keep clear of the notch and the
	# gesture bar too (the corner buttons above already did).
	if is_instance_valid(_title_top):
		safe_pad(_title_top)
	if is_instance_valid(_title_bottom):
		safe_pad(_title_bottom)


# ---------------------------------------------------------------- input

func _overlay_open() -> bool:
	return _cards_box.visible or _doors_box.visible or form_visible() or _title_box.visible or _end_box.visible or _pause_box.visible or _armory_box.visible or _pass_box.visible \
		or _daily_box.visible or _omen_box.visible or _ask_box.visible or _rem_box.visible or _modes_box.visible or _heroes_box.visible \
		or _fb_box.visible or _records_box.visible or (_today_box != null and _today_box.visible) or _drops.visible or _road.visible or _mastery.visible or _style.visible \
		or _rewards_box.visible or _feats.visible or _form_book.visible or _relics.visible or _relic_won.visible or _event.visible or _splash.visible or _leaders.visible or race_screen.visible or light_visible() or pass_lost_visible() or give_up_visible()


func _input(event: InputEvent) -> void:
	if UpdateGate.instance and UpdateGate.instance.showing():
		return   # the UPDATE screen covers everything
	if _explain != null and _explain.visible and Time.get_ticks_msec() - _explain_at > 1200 \
			and ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)):
		_explain_away()   # (round 6, fix 2d: a tap after it has been read puts the card away)
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if not t.pressed and _hand != null and _hand.visible and not _button_touches.has(t.index):
			_hand.lifted()   # (fix 6: a drag and lift by the player; two and the hand goes)
		if t.pressed:
			_button_touches.erase(t.index)
			if _end_box.visible and not _end_buttons.visible and not _end_offer.visible and not _end_loop.visible \
					and not _armory_box.visible and not _pass_box.visible and not _omen_box.visible and not _ask_box.visible and not _rem_box.visible \
					and not _heroes_box.visible and not _drops.visible \
					and not (_end_drop.visible and _end_drop.get_global_rect().has_point(t.position)) \
					and not (_end_looks.visible and _end_looks.get_global_rect().has_point(t.position)) and not _style.visible \
					and not _copy_button.get_global_rect().has_point(t.position) \
					and not (_end_title_button.visible and _end_title_btn.get_global_rect().has_point(t.position)) \
					and not (_share_button.visible and _share_button.get_global_rect().has_point(t.position)) \
					and not (_pass_card.visible and _pass_card_btn.is_visible_in_tree() and _pass_card_btn.get_global_rect().has_point(t.position)) \
					and (not _end_tap_button or not _end_tap.is_visible_in_tree() or _end_tap.get_global_rect().grow(14.0).has_point(t.position)):
				screen_tapped.emit()
				return
			# The pause button looks small but answers a little way around it too. Version 282
			# (Tweaks report #8): every press is taken here, by any finger. The Button itself
			# ignores touches: Godot gives Buttons a pretend mouse click only from the first finger
			# down, so with a thumb on the stick a second finger's tap on II did nothing.
			if _safe.visible and _pause_button.get_global_rect().grow(12.0).has_point(t.position):
				if _pause_button.is_visible_in_tree() and not _overlay_open():
					Sfx.play("click")
					var bt := _pause_button.create_tween()
					bt.tween_property(_pause_button, "scale", Vector2(0.95, 0.93), 0.06)
					bt.tween_property(_pause_button, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
					pause_pressed.emit()
				return
			# Version 163 (Tweaks report #7): an empty SURGE lets the touch through to the stick.
			if _safe.visible and race_surge.visible and not _overlay_open() and race_surge.ready_now() \
					and race_surge.get_global_rect().grow(6.0).has_point(t.position):
				_button_touches[t.index] = true
				race_surge_pressed.emit()
				return
			# Version 213 (hardest review fix #12): a button faded for the hero under it lets the
			# touch through to the stick, so steering there never fires a dash or the special.
			if _safe.visible and _special.visible and not _overlay_open() and not _special.get_meta("hero_under", false) \
					and _special.get_global_rect().grow(4.0).has_point(t.position):
				_button_touches[t.index] = true
				special_pressed.emit()
				return
			if _safe.visible and _dash_button.visible and not _overlay_open() and not _dash_button.get_meta("hero_under", false) \
					and _dash_button.get_global_rect().grow(4.0).has_point(t.position):
				_button_touches[t.index] = true
				dash_pressed.emit()
				return
			if _stick_touch == -1 and not _overlay_open() and Game.state == Game.State.PLAYING:
				_stick_touch = t.index
				_stick_origin = t.position
				_stick_start = t.position
				_stick_start_ms = Time.get_ticks_msec()
				_stick.visible = true
				_stick.position = _stick_origin
				_stick.knob = Vector2.ZERO
				joystick = Vector2.ZERO
		elif _button_touches.erase(t.index):
			pass   # a thumb lifted off a button
		elif t.index == _stick_touch:
			var flick := t.position - _stick_start
			if Time.get_ticks_msec() - _stick_start_ms < int(FLICK_TIME * 1000.0) and flick.length() > FLICK_DISTANCE:
				dash_flicked.emit(flick.normalized())
			_release_stick()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		# Version 163 (Tweaks report #2): a thumb already down when the fight began (the race's
		# 3-2-1, a room fade) takes the stick as soon as it moves, instead of having to lift.
		if _stick_touch == -1 and not _overlay_open() and Game.state == Game.State.PLAYING and _safe.visible \
				and not _button_touches.has(d.index) \
				and not (_special.visible and not _special.get_meta("hero_under", false) and _special.get_global_rect().grow(4.0).has_point(d.position)) \
				and not (_dash_button.visible and not _dash_button.get_meta("hero_under", false) and _dash_button.get_global_rect().grow(4.0).has_point(d.position)) \
				and not (race_surge.visible and race_surge.get_global_rect().grow(6.0).has_point(d.position)) \
				and not _pause_button.get_global_rect().grow(12.0).has_point(d.position):
			_stick_touch = d.index
			_stick_origin = d.position
			_stick_start = d.position
			_stick_start_ms = Time.get_ticks_msec()
			_stick.visible = true
			_stick.position = _stick_origin
			_stick.knob = Vector2.ZERO
			joystick = Vector2.ZERO
		if d.index == _stick_touch:
			var delta := d.position - _stick_origin
			if delta.length() > STICK_RADIUS:
				# If the thumb drags past the edge, the stick follows it.
				_stick_origin += delta - delta.normalized() * STICK_RADIUS
				_stick.position = _stick_origin
				delta = delta.normalized() * STICK_RADIUS
			_stick.knob = delta
			var v := delta / STICK_RADIUS
			joystick = Vector2.ZERO if v.length() < 0.15 else v
			if joystick != Vector2.ZERO:
				last_move = joystick.normalized()
				last_move_ms = Time.get_ticks_msec()


func _release_stick() -> void:
	if joystick != Vector2.ZERO:
		last_move_ms = Time.get_ticks_msec()
	_stick_touch = -1
	_stick.visible = false
	joystick = Vector2.ZERO


func _on_card(i: int) -> void:
	# Ignore taps in the first moment so a thumb that was moving doesn't pick by accident.
	if not _cards_box.visible or _cards_age < 0.45 or _cards_picking or i >= _cards.size() or not _cards_ready[i]:
		return
	# Version 157: the chosen card rises and flares while the others drop away.
	_cards_picking = true
	for tw in _cards_tweens:
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_cards_tweens.clear()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel()
	for k in _cards.size():
		var b := _cards[k]
		if k == i:
			b.get_node("Aura").visible = true
			b.get_node("Aura").modulate.a = 1.0
			tw.tween_property(b, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "position:y", -14.0, 0.12)
			tw.tween_property(b, "modulate", Color(1.5, 1.4, 1.2), 0.1)
		else:
			tw.tween_property(b, "position:y", 90.0, 0.22).set_ease(Tween.EASE_IN)
			tw.tween_property(b, "modulate:a", 0.0, 0.2)
	# (v427: the heading and Reroll fade at once: the choice is made)
	for c in _cards_row.get_parent().get_children():
		if c != _cards_row and c != _cards_have and c is CanvasItem:
			tw.tween_property(c, "modulate:a", 0.0, 0.12)
	tw.chain().tween_interval(0.04)
	tw.chain().tween_callback(_fly_to_tray.bind(i))


## v427 (re-review of v420, fix 10): the chosen blessing's badge leaves its card and flies up
## into YOUR BLESSINGS, landing there with a pop, before the cards close (the card used to
## just flare and vanish).
func _fly_to_tray(i: int) -> void:
	if not _cards_box.visible or i >= _cards_choices.size():   # (something closed the cards)
		_cards_picking = false
		if _cards_box.visible:
			_cards_box.visible = false
			card_picked.emit(i)
		return
	var u: Dictionary = _cards_choices[i]
	var b := _cards[i]
	var src := b.get_node("Icon") as BlessingIcon
	var from := src.get_global_rect().get_center()
	# Room for the new badge at the end of the row (the row shows from the first pick on).
	var shown := _cards_have.visible
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.custom_minimum_size = Vector2(40, 40)
	_cards_have_row.add_child(slot)
	_cards_have.visible = true
	_hug_have()
	if not shown:
		_cards_have.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(slot) or not _cards_box.visible:
		_cards_picking = false
		return
	var to := slot.get_global_rect().get_center()
	var fly := BlessingIcon.new()
	fly.show_for(u)
	fly.zoom = 1.85
	fly.pivot_offset = fly.size * 0.5
	fly.top_level = true
	_cards_box.add_child(fly)
	fly.global_position = from - fly.size * 0.5
	src.visible = false
	var trail := _fly_trail(Upgrades.color(u))
	fly.add_child(trail)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel()
	tw.tween_property(b, "scale", Vector2(0.6, 0.6), 0.24).set_ease(Tween.EASE_IN)
	tw.tween_property(b, "modulate:a", 0.0, 0.22)
	tw.tween_property(_cards_have, "modulate:a", 1.0, 0.16)
	# Version 598 (review of 582, fix 10: "the icon lands on YOUR BLESSINGS and covers 'OUR'"):
	# the row was not laid out yet when its slot was measured (the panel had only just shown),
	# so the badge flew to the words. It follows the slot where it is on each frame now.
	# (v646, the phone-shape check: these two held the badge and its slot themselves; a row
	# rebuilt under them (the cards closed) was an engine error. They hold weak references.)
	var wfly: WeakRef = weakref(fly)
	var wslot: WeakRef = weakref(slot)
	tw.tween_method(func(k: float):
		var f: Control = wfly.get_ref()
		if f != null:
			var sl: Control = wslot.get_ref()
			var goal := sl.get_global_rect().get_center() if sl != null else to
			f.global_position = from.lerp(goal, k) - f.size * 0.5
			# (v687, the v686 re-review: "on a wide phone the badge lands on YOUR BLESSINGS".
			# The panel settles a few pixels as the cards fade, so for a frame the badge's goal
			# was where the slot had just been, over the words. It melts into its slot over
			# the last of the flight now and the slot's own badge pops in.)
			f.modulate.a = clampf((1.0 - k) / 0.18, 0.0, 1.0), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(fly, "scale", Vector2(0.62 / 1.85, 0.62 / 1.85), 0.22).set_ease(Tween.EASE_OUT)   # (v437: shrinks early, so it never lands as a big disc over the YOUR BLESSINGS words)
	tw.chain().tween_callback(func():
		Sfx.play("chest_tick", 0.8, 1.5)
		var f: Control = wfly.get_ref()
		if f != null:
			f.queue_free()
		var sl: Control = wslot.get_ref()
		if sl != null:
			var ic := BlessingIcon.new()
			ic.small = true
			ic.show_for(u)
			ic.scale = Vector2(0.62, 0.62)
			sl.add_child(ic)
			sl.pivot_offset = Vector2(20, 20)
			sl.scale = Vector2(1.15, 1.15)
			var pop := sl.create_tween()
			pop.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			pop.tween_property(sl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	tw.chain().tween_interval(0.16)
	var wsrc: WeakRef = weakref(src)
	var wb: WeakRef = weakref(b)
	tw.chain().tween_callback(func():
		_cards_picking = false
		var sr: CanvasItem = wsrc.get_ref()
		if sr != null:
			sr.visible = true
		var bb: Control = wb.get_ref()
		if bb != null:
			bb.scale = Vector2.ONE
		if _cards_box.visible:   # (not if something closed the cards meanwhile)
			_cards_box.visible = false
			card_picked.emit(i))


## A short glowing tail behind the flying badge.
func _fly_trail(c: Color) -> Control:
	var g := Panel.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(c, 0.0)
	st.set_corner_radius_all(64)
	st.shadow_color = Color(c, 0.85)
	st.shadow_size = 22
	g.add_theme_stylebox_override("panel", st)
	g.show_behind_parent = true
	g.position = Vector2(24, 24)
	g.size = Vector2(70, 70)
	return g


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	_event_process(delta)
	_explain_tick()
	_slide_tick(delta)
	_place_status(delta)
	_beat_deals(delta)
	_cards_age += delta
	# Version 158: "SURGE READY!" (or PERFECT!) caught by the pause menu, the cards or an end
	# screen stayed on top of it, frozen.
	if _perfect_lbl and _perfect_lbl.visible and Game.state != Game.State.PLAYING:
		_perfect_lbl.visible = false
	_doors_age += delta
	# The title's words and buttons would show faintly through the screens opened over it.
	if _title_box.visible:
		_title_box.get_child(0).visible = corner == "" and not (_modes_box.visible or _daily_box.visible or _armory_box.visible \
			or _pass_box.visible or _heroes_box.visible or _records_box.visible or _omen_box.visible or _drops.visible or _road.visible \
			or _event.visible or _splash.visible or _leaders.visible or light_visible() or (_settings_only and _pause_box.visible))
		# v375: the PASS button is lifted over the event strip (z 1), which also lifted it
		# over a screen opened straight over the title (Rewards, Today's Goals, Mastery).
		if is_instance_valid(_title_pass_row):
			# (v408: and over the Crypt Race lobby, which isn't one of covers_world's screens)
			_title_pass_row.z_index = 0 if covers_world() or race_screen.visible else 1
	_place_title_band()
	_place_corner_tabs()
	_place_goal_chip()
	_place_title_chip()
	_place_title_daily()
	# The OPEN BONE DROP buttons glow gently, so a drop waiting isn't missed.
	if _title_drops.is_visible_in_tree() or _end_drop.is_visible_in_tree():
		var glow := 1.0 + 0.16 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 3.2))
		_title_drops.modulate = Color(glow, glow, glow)
		_end_drop.modulate = Color(glow, glow, glow)
	if _flash.color.a > 0.0:
		_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 2.5)
	# Version 384: a see-through full-screen layer still costs a pass over every pixel, so
	# each one is hidden while it shows nothing.
	_flash.visible = _flash.color.a > 0.003
	_see_through(delta)
	_chain_box.position.y = CHAIN_TOP + (CHAIN_BOSS_DROP if _boss_box.visible else 0.0)
	if CHAIN_ONLY and _coins_box:
		# (v528: with the coins faded the chain slides in under the health bar, no gap)
		# Version 540 (review of 539): the chain slides by its own clock, and the coins wait
		# until it is aside (it slid out as they faded in, and "x1.9" sat on "105").
		# Version 614 (review of 609, fix 2: "the xN pill slides right when coins appear":
		# fixed slots): the chain always stands in its own slot; the coins have theirs.
		_chain_box.position.x = CHAIN_X
	# Version 404: in a boss fight the coins sit in the boss plate's top left corner (under
	# the plate they were hidden), beside the boss's name.
	# Version 431 (re-review of v428, fix 2): in a boss fight the coins step aside (they sat
	# jammed into the plate's corner beside the boss's name) and come back after it.
	if _coins_box:
		# (Dec 25: a six-figure count touched the chain's plate: it starts nearer the portrait)
		_coins_box.position = Vector2(64 if _coin_label.label_settings.font_size > 15 else 56, 54)
		# (v527: shown for QUIET_AFTER s when the count changes, then gone; "0" sat there all fight)
		# (Dec 24: by the count, not its words, which stay "1.23M" for thousands of coins)
		if _coin_target - _coins_flying != _coins_last:
			_coins_last = _coin_target - _coins_flying
			_coins_quiet = 0.0
		_coins_quiet += delta
		# (production lookover, Dec 8: the coin count, drawn over overlays, sat on the
		# "CHOOSE AN OMEN" title between loops)
		var coins_want := 0.0 if _boss_box.visible or _omen_box.visible or (_coins_quiet > QUIET_AFTER and Game.state == Game.State.PLAYING) \
				or (_slot_a > 0.05 and _chain_pill.position.x < -10.0) else 1.0   # (v717: a long fight word slides the plate over them)
		if _coins_fit != _coin_label.text:
			# (v614: a long count shrinks to fit its slot, clear of the chain's)
			_coins_fit = _coin_label.text
			var cf: Font = _coin_label.label_settings.font if _coin_label.label_settings.font else ThemeDB.fallback_font
			var cw: float = cf.get_string_size(_coins_fit, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			var cfs := clampi(floori(24.0 * minf(1.0, 58.0 / maxf(cw, 1.0))), 14, 24)
			_coin_label.label_settings.font_size = cfs
			# (Dec 24: "109,076" touched the chain's plate: a small count sits closer to its coin)
			(_coin_label.get_parent() as HBoxContainer).add_theme_constant_override("separation", 8 if cfs > 17 else 3)
		_coins_box.modulate.a = move_toward(_coins_box.modulate.a, coins_want, delta * (4.0 if coins_want > 0.0 else 2.0))
		if _omen_box.visible:
			_coins_box.modulate.a = 0.0
		_coins_box.visible = _coins_box.modulate.a > 0.01
	# Version 614 (review of 609, fix 2: "F9 · Room 1/5 stays up every frame"): the floor and
	# room plate shows at the room's start, then steps out of the fight.
	if Game.state == Game.State.PLAYING:
		_room_age += delta
	# (40-critic review of 766, fix 6: "mid-fight you lose your place: the room pill shows for a
	# second, then goes"): outside a boss fight the floor, room and wave line stays up.
	var room_want := 1.0 if _room_age < ROOM_TAG_TIME or Game.state != Game.State.PLAYING or not _room_boss or _rush_clock != "" else 0.0
	# (19t glitch hunt: "F1 · Boss" came back over the boss's fall; a beaten boss's room keeps
	# it down until the next floor's room line.)
	if Game.state == Game.State.VICTORY and _room_boss and _rush_clock == "":
		room_want = 0.0
	if not _room_settled and _room_age >= ROOM_TAG_TIME:
		_room_line()
	_room_label.modulate.a = move_toward(_room_label.modulate.a, room_want, delta * (4.0 if room_want > 0.0 else 1.5))
	# Hidden behind the pause menu, where it would cross "Paused".
	var meter := Game.chain_unlocked() and Game.state in [Game.State.PLAYING, Game.State.UPGRADE]
	# With no chain going it stays faint (it sits over the far end of the room).
	# Version 213: never fainter than 0.7, so the score can be read (0.35 was too faint).
	# Version 465 (review of 456, fix 6): hidden while no chain runs (a big "x1.0" and
	# "SCORE 0" were the loudest words on the fight screen); it rises with the first chain.
	# (40-critic review of 766, fix 6: "the game's title mechanic is missing from most fight
	# frames: at x1.0 the chain has no plate at all"): the plate has a home of its own and is
	# always there in a fight, a greyed x1.0 at rest (it rose with the first chain, v465, and
	# left after a break, v709).
	var want := 1.0 if meter else 0.0
	# Version 219 (review 4 fix 19): a boss at the top of the room (the Queen's throne end)
	# stood under the chain and score. Then they go see-through so she can be read.
	if want > 0.0 and _boss_near_top():
		want = 0.4
	# Version 305 (Supercell review fix 2): in a boss fight the chain, x1.0 and SCORE stood
	# right over the boss in every boss picture. They step aside until the boss is down (the
	# chain still counts; a break still flashes CHAIN BROKEN under the boss bar).
	# (Round-4 review fix 1: a boss's blows grow the chain now, so a running chain shows, under
	# the boss bar; at rest, x1.0, it still stays aside.)
	if Game.boss_fight_on() and Game.chain <= 1.01:
		want = 0.0   # (v695: a break is told on the notice ribbon instead, chain_broken)
	# Version 471 (review of 469, fix 2): gone at once under the PHASE banner (they overlapped
	# on the King's half-health). (766 review fix 6: no longer hidden before the first score.)
	if _phase_showing():
		_chain_vis = 0.0
	# (19t glitch hunt: a faded "x1.5" hung on over the boss's slow-motion fall: the fade runs
	# on game time; the plate goes at once when the boss is beaten.)
	if Game.state == Game.State.VICTORY:
		_chain_vis = 0.0
	_chain_vis = move_toward(_chain_vis, want, delta * (8.0 if want > 0.0 else 5.0))   # (Dec 9: leaves in 0.2 s, was 0.33)
	# (v717: the fight's words in the plate; see _slot_lbl)
	var sa := 0.0
	var s_age := 9.0
	if _slot_banner and _banner_time > 0.0:
		sa = minf(smoothstep(0.0, 0.12, _banner_age), clampf(_banner_time / 0.25, 0.0, 1.0))
		s_age = _banner_age
	if _slot_callout and _callout_time > 0.0:
		var ca := minf(smoothstep(0.0, 0.12, _callout_age), clampf(_callout_time / 0.25, 0.0, 1.0))
		if ca > sa:
			s_age = _callout_age
		sa = maxf(sa, ca)
	if _overlay_open():
		sa = 0.0
	_slot_a = sa
	var box_a := maxf(_chain_vis, _slot_a)
	_chain_box.modulate.a = box_a
	# (the chain leaves before the words come, and the words leave before the chain comes back:
	# both at once in one plate read as a smudge)
	var chain_k := _chain_vis / maxf(box_a, 0.001) * (1.0 - smoothstep(0.0, 0.5, _slot_a))
	for c: CanvasItem in [_chain_label, _spine, _broken_label, _score_label, _score_cap]:
		c.self_modulate.a = chain_k
	var turn := lerpf(1.0, smoothstep(0.5, 1.0, _slot_a), clampf(_chain_vis * 4.0, 0.0, 1.0))
	_slot_lbl.self_modulate.a = _slot_a / maxf(box_a, 0.001) * turn
	# (a little punch as the words land, like the chain number's)
	_slot_lbl.scale = Vector2.ONE * (1.0 + 0.14 * (1.0 - smoothstep(0.0, 0.2, s_age)))
	_spine.drain = clampf(Game._combo_left / Game.chain_time(), 0.0, 1.0) if Game.chain > 1.01 else 0.0
	_chain_pop = move_toward(_chain_pop, 0.0, delta * 3.0)
	var pulse := 1.0 + _chain_pop * 0.5 + (0.05 * sin(Time.get_ticks_msec() * 0.012) if Game.chain >= Game.chain_max() else 0.0)
	# (v416: the last third of the fuse, the number beats like a heart: keep killing)
	if Game.chain > 1.01 and _spine.drain < 0.34:
		pulse += 0.09 * maxf(0.0, sin(Time.get_ticks_msec() * 0.016))
	_chain_label.scale = Vector2(pulse, pulse)
	_shown_score = move_toward(_shown_score, Game.score, maxf(40.0, absf(Game.score - _shown_score) * 8.0) * delta)
	var shown := roundi(_shown_score)
	if shown != _score_shown:   # version 147: new text only when the number changes
		_score_shown = shown
		_score_label.text = Hud.thousands(shown)
		var sf: Font = _score_label.label_settings.font if _score_label.label_settings.font else ThemeDB.fallback_font
		var tw: float = sf.get_string_size(_score_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _score_label.label_settings.font_size).x
		if not CHAIN_ONLY:
			_chain_pill.size.x = clampf(139.0 + tw + 14.0, 190.0, CHAIN_W + 8.0)
	# (v615: the plate grows with the chain of links, and holds CHAIN BROKEN while it shows)
	var plate_w := maxf(CHAIN_PILL_W, CHAIN_NUM_W + _spine.chain_width() + 6.0)
	if _broken_time > 0.0:
		plate_w = maxf(plate_w, CHAIN_W + 8.0)
	# (v717: a fight word widens the plate to fit, sliding it left if it would reach the pause
	# button; the chain's own width comes back as the words go)
	var shift := 0.0
	if _slot_a > 0.001:
		var wk := smoothstep(0.0, 1.0, minf(1.0, _slot_a * 1.6))
		plate_w = lerpf(plate_w if _chain_vis > 0.05 else _slot_w, _slot_w, wk)
		var vw := get_viewport().get_visible_rect().size.x
		shift = clampf(CHAIN_X - 4.0 + plate_w - (vw - SLOT_RIGHT), 0.0, CHAIN_X - 4.0 - SLOT_LEFT)
	_chain_pill.size.x = plate_w
	_chain_pill.position.x = -4.0 - shift
	_slot_lbl.position.x = -4.0 - shift
	_slot_lbl.size.x = plate_w
	_slot_lbl.pivot_offset.x = plate_w * 0.5
	if _broken_time > 0.0:
		_broken_time -= delta
		var fade := clampf(_broken_time / 0.4, 0.0, 1.0)
		var in_boss := Game.boss_fight_on() and _boss_box.visible
		_broken_label.modulate.a = 0.0 if in_boss else fade   # (v695: in a boss fight the ribbon tells it)
		# (v465: a sharp cross-fade, so the two words are never both readable at once)
		_chain_label.modulate.a = clampf(1.0 - _broken_label.modulate.a * 2.0, 0.0, 1.0) if Game.chain > 1.01 else 0.0
		# (v429: the score steps aside too; CHAIN BROKEN was written over SCORE 126)
		_score_label.modulate.a = 0.0 if CHAIN_ONLY else _chain_label.modulate.a
		_score_cap.modulate.a = _score_label.modulate.a
	else:
		# (v465: after a break the box fades out empty; a big "x1.0" no longer shows on the way)
		# (Dec 9: the number it reached, greyed, leaves with the plate: no empty frame)
		_chain_label.modulate.a = 1.0 if Game.chain > 1.01 or _chain_vis > 0.01 else 0.0
		_score_label.modulate.a = 0.0 if CHAIN_ONLY else _chain_label.modulate.a
		_score_cap.modulate.a = _score_label.modulate.a
	# Tips, hints and callouts belong to the action: hide them while a menu or the
	# blessing cards cover it, so they never show through ("PERFECT!" over the cards).
	var covered := 0.0 if _overlay_open() else 1.0
	_tip.self_modulate.a = covered
	_tip_tag.self_modulate.a = covered
	_hint.self_modulate.a = covered
	_hint.visible = _hint_on and not _tip.visible
	_callout.self_modulate.a = covered
	if _tip_delay > 0.0:
		_tip_delay -= 0.0 if danger_caption_up() else delta   # (v471: a waiting tip waits for a danger line)
		_tip.visible = _tip_delay <= 0.0
		if _tip.visible and Game.state == Game.State.PLAYING and Game.boss_fight_on() and not Game.first_run:
			# (v510: a tip asked for before a boss fight never shows up once it has begun. Build
			# 979: but for the tutorial's: a quick phone never showed the special's lesson.)
			_tip.visible = false
			_tip_time = 0.0
		if _tip.visible:
			_pop_tip()
	elif _tip_time > 0.0:
		_tip_time -= delta
		# Version 404 (re-review of v400, fix 4): with the hero behind it, the tip card slides
		# up to just under the top lane instead of fading out across the hero.
		# Round-6 fix 3: in a fight (not the tutorial) the card sits up there from the start,
		# out of the walking area, and only drops to the low spot while the hero is up there.
		var up := _tip_up_goal()
		var goal := 0.0
		if _tip_hi:
			goal = 0.0 if _tip_over_hero(up) else up
		else:
			goal = up if _tip_over_hero() else 0.0
		_tip_see = move_toward(_tip_see, goal, delta * 2600.0)
		# Version 695 (review of 686, fix 2, critic E: "tip cards linger about 40% see-through
		# across the lower play area instead of leaving cleanly"): in its last fifth of a second
		# the card drops into its foot and goes, in one quick move. It faded over 0.4 s, a
		# ghost card over the fight.
		var out := clampf(_tip_time / TIP_OUT, 0.0, 1.0)
		var sink := 16.0 * (1.0 - out)
		_tip.offset_top = -198.0 - _tip_see + sink
		_tip.offset_bottom = -158.0 - _tip_see + sink
		_tip.modulate.a = out * out
		if out < 1.0:
			_tip.pivot_offset = Vector2(_tip.size.x * 0.5, _tip.size.y)
			_tip.scale = Vector2.ONE * lerpf(0.72, 1.0, out)
		if _tip_time <= 0.0:
			_tip.visible = false
			_tip.scale = Vector2.ONE
	_update_menu_note()
	_update_end_count(delta)
	_update_tally(delta)
	if _end_hero_box.visible:
		_end_hero_box.queue_redraw()
	if _daily_box.visible:
		_daily_hero_box.queue_redraw()
	# Version 213 (hardest review fix #9): one word at a time over the action. A callout that
	# came while another word, the room banner or the phase card was up waits its turn.
	# (v216: only during play, and only once the banner is fully gone.)
	if not _banner_wait.is_empty() and (_perfect_lbl == null or not _perfect_lbl.visible):
		var bw: Array = _banner_wait
		_banner_wait = []
		banner(bw[0], bw[1])
	if _callout_time <= 0.0 and not _callout_queue.is_empty() and _banner_time <= 0.0 \
			and not _phase_showing() and Game.state == Game.State.PLAYING:
		var q: Array = _callout_queue.pop_front()
		_show_callout(q[0], q[1], q[2])
	if _callout_fight and _callout_time > 0.25 and Game.state != Game.State.PLAYING \
			and Game.state != Game.State.PAUSED:
		_callout_time = 0.25
	if _callout_time > 0.0:
		_callout_time -= delta
		_callout_age += delta
		if _slot_callout:
			_callout.modulate.a = 0.0   # (v717: told in the chain plate)
		else:
			_drop_ribbon(_callout, _callout_age, _callout_time, 40.0, delta)
	if Game.state != Game.State.PLAYING and _stick_touch != -1:
		_release_stick()
	var hero := Game.hero
	if hero:
		# Version 614 (fix 2): the fill drops at once and the pale trail follows after a moment
		# (a heal still fills smoothly).
		var kh := clampf(hero.health / maxf(hero.max_health, 1.0), 0.0, 1.0)
		if kh < _hp_last - 0.0005:
			_hp_hold = 0.45
		_hp_last = kh
		_shown_hp = kh if kh < _shown_hp else move_toward(_shown_hp, kh, delta * 1.5)
		_hp_fill.anchor_right = clampf(_shown_hp, 0.0, 1.0)
		_hp_hold -= delta
		if _hp_hold <= 0.0:
			_hp_trail.anchor_right = move_toward(_hp_trail.anchor_right, _shown_hp, delta * 0.9)
		_hp_trail.anchor_right = maxf(_hp_trail.anchor_right, _shown_hp)
		var hp_text := Vector2i(ceili(hero.health), roundi(hero.max_health))
		if hp_text != _hp_shown:   # format the text only when the numbers change
			_hp_shown = hp_text
			_hp_label.text = "%d / %d" % [hp_text.x, hp_text.y]
		# (v527: at full health the full bar says it; the numbers come back with the first hit)
		_hp_label.visible = hp_text.x < hp_text.y or Game.state != Game.State.PLAYING
		_wave_quiet += delta
		# Version 544 (review of 539, fix 2): while the top strip calls the wave, the corner
		# word stays out, so the wave is told once.
		if _callout_time > 0.0 and _callout.text.begins_with("Wave "):
			_wave_quiet = QUIET_AFTER
			_wave_pips.modulate.a = 0.0
		if _wave_pips.visible and Game.state == Game.State.PLAYING:
			_wave_pips.modulate.a = move_toward(_wave_pips.modulate.a, 1.0 if _wave_quiet < QUIET_AFTER else 0.0, delta * 2.0)
		var low := 1.0 - clampf(hero.health / hero.max_health / 0.35, 0.0, 1.0)
		if hero.dead or not _safe.visible:
			low = 0.0
		var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
		_danger.modulate.a = move_toward(_danger.modulate.a, low * beat, delta * 3.0)
		# Below about a fifth of health a quiet heartbeat keeps time with the red glow.
		var phase := fmod(Time.get_ticks_msec() * 0.008 / TAU, 1.0)
		if low > 0.4 and Game.state == Game.State.PLAYING and phase < _beat_phase:
			Sfx.play("heart", 0.35 + 0.4 * low)
		_beat_phase = phase
	var boss := _bar_foe()
	if boss and is_instance_valid(boss):
		var k := Game.boss_bar()
		_boss_fill.anchor_right = k
		# Version 386: the pale trail waits a moment after a hit, then slides down to the fill.
		if k < _trail_last - 0.0005:
			_trail_hold = 0.6
		elif k > _boss_trail.anchor_right:
			_boss_trail.anchor_right = k   # (healed, or a new boss)
		_trail_last = k
		_trail_hold -= delta
		if _trail_hold <= 0.0:
			_boss_trail.anchor_right = move_toward(_boss_trail.anchor_right, k, delta * 0.4)
		_boss_trail.anchor_right = maxf(_boss_trail.anchor_right, k)
		# Version 424 (fix 4): how much is left as a share ("62%"); the raw 51,168 barely moved.
		# Version 614 (review of 609, fix 2: "decimals (91.0%) next to whole numbers (86%)"):
		# whole numbers only, rounded down, so the first hit already reads 99% (v600's reason
		# for the tenths) and only an untouched boss shows 100%.
		var worn := Game.boss_armor()
		var left := worn.x / worn.y if worn.y > 0.0 else 0.0
		_armor_strip.set_left(left)
		if left > 0.0:
			k = left   # (the number is the armor's while it is on; the steel over the bar says so)
		_boss_hp.label_settings.font_color = Color(0.82, 0.91, 1.0) if left > 0.0 else Color(1, 0.98, 0.95)
		_boss_hp.text = "%d%%" % (100 if k >= 0.9995 else clampi(floori(k * 100.0), 1 if k > 0.0 else 0, 99))
		k = _boss_fill.anchor_right
		var two := k <= 0.5
		var snap := 1.0 if two else 0.0
		if not is_equal_approx(_phase_link.broken, snap):
			_phase_link.broken = move_toward(_phase_link.broken, snap, delta * 6.0)
			_phase_link.queue_redraw()
		var pips := 0 if not is_instance_valid(Game.boss) and is_instance_valid(Game.mini_foe) else 2 if two else 1   # (the Glutton has no phases)
		if _boss_badge.phase != pips:
			_boss_badge.phase = pips
			_boss_badge.queue_redraw()
		if _boss_phase.text != ("PHASE 2" if two else "PHASE 1"):
			_boss_phase.text = "PHASE 2" if two else "PHASE 1"
			# (a pale yellow over the dark edge: red on the red bar could not be read)
			_boss_phase.label_settings.font_color = HudKit.BONE   # (v614: one colour every phase)
	if _banner_time > 0.0:
		_banner_time -= delta
		_banner_age += delta
		if _slot_pend and (Game.state != Game.State.TRANSITION or _banner_age > 0.25):
			_slot_pend = false
			_slot_banner = _slot_ok()
			_banner.visible = not _slot_banner
			if _slot_banner:
				_slot_set(_banner.text, _slot_col)
				_banner_age = 0.0
		if _slot_banner or _slot_pend:
			_banner.modulate.a = 0.0   # (v717: told in the chain plate)
		else:
			_drop_ribbon(_banner, _banner_age, _banner_time, 44.0, delta)
	_tick_bless_row()


## A-8: the DASH and special buttons and the boss bar sit over the arena. When the hero, an
## enemy, an enemy shot or the hero's own body goes behind one, it turns see-through so the
## fight under it stays readable. The buttons still answer taps.
## Version 143: this used to be two functions (this one and _fade_buttons_over_hero) pulling
## the same alpha in opposite directions, so a hero half under DASH kept it solid.
var _see_pts := PackedVector2Array()


## True when the boss's body is on screen under the chain meter and score (top centre).
func _boss_near_top() -> bool:
	var cam := get_viewport().get_camera_3d()
	var b = Game.boss
	if cam == null or b == null or not is_instance_valid(b) or b.dead:
		return false
	var box := _chain_box.get_global_rect().grow(30.0)
	for h in [0.0, 1.2, 2.4]:
		var at: Vector3 = b.global_position + Vector3.UP * h
		if not cam.is_position_behind(at) and box.has_point(cam.unproject_position(at)):
			return true
	return false


func _see_through(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var fighting := Game.state == Game.State.PLAYING and cam != null
	var hero_box := Rect2()
	var hero_ok := fighting and Game.hero != null and is_instance_valid(Game.hero)
	if hero_ok:
		var feet := cam.unproject_position(Game.hero.global_position)
		var head := cam.unproject_position(Game.hero.global_position + Vector3.UP * 1.6)
		hero_box = Rect2(head, Vector2.ZERO).expand(feet).grow(22.0)
	# Version 166 (Tweaks report #9): every skeleton, enemy shot and warning is put on the
	# screen once a frame, then each button checks that list (it was once per button).
	_see_pts.clear()
	if fighting:
		for a in Actor.all:
			if is_instance_valid(a) and not a.dead and not cam.is_position_behind(a.center()):
				_see_pts.append(cam.unproject_position(a.center()))
		for p in Projectile.danger:
			if is_instance_valid(p) and not cam.is_position_behind(p.global_position):
				_see_pts.append(cam.unproject_position(p.global_position))
		for t in Telegraph.active:
			if is_instance_valid(t) and t.elapsed < t.duration and not cam.is_position_behind(t.global_position):
				_see_pts.append(cam.unproject_position(t.global_position))
	for c: Control in [_special, _dash_button, race_surge, _boss_box]:
		if c == null:
			continue
		var want := 1.0
		# Version 158: while the blessing cards or the doors are up, DASH and the special
		# step back out of the way (they showed through the dimmed room under the cards).
		if c != _boss_box and (_cards_box.visible or _doors_box.visible):
			want = 0.0
		elif fighting and c.is_visible_in_tree():
			var r := c.get_global_rect().grow(14.0)
			if hero_ok and c != _boss_box and r.intersects(hero_box):
				want = 0.3
			if want > 0.5:
				for q in _see_pts:
					if r.has_point(q):
						want = 0.35
						break
		# Version 213: only the hero under a button lets its touches through (a skeleton or a
		# shot passing over it fades it too, but DASH must still work then).
		c.set_meta("hero_under", want == 0.3)
		if c == _boss_box:
			want = maxf(want, 0.88)   # (v404: the boss's bar stays solid; it washed out under shots)
		c.modulate.a = move_toward(c.modulate.a, want, delta * (6.0 if want < c.modulate.a else 3.0))


# ---------------------------------------------------------------- API used by game.gd

var _room_at := Vector2i(1, 5)   # (v645: this room's number and the floor's count, for the doors' line)

func set_room(index: int, total: int, boss: bool, floor_num := 1) -> void:
	_room_age = 0.0
	_room_label.modulate.a = 1.0
	_room_label.text = "Boss" if boss else "Room %d / %d" % [index, total]
	_room_text = "Boss room" if boss else _room_label.text
	_room_at = Vector2i(index, total)
	var heroic := Game.curses.has("heroic")
	_heroic_crest.visible = heroic
	_wake_flames.set_level(0 if heroic else Game.wake_level())
	_room_col = Color(1.0, 0.86, 0.5) if heroic else Color(1, 0.95, 0.85)
	_room_label.label_settings.font_color = _room_col
	if floor_num >= 1:   # (v594, review of 582 fix 6: floor 1 and the Daily said "Room 1/5" with no floor tag; every floor says it now)
		_room_label.text = "F%d · %s" % [floor_num, _room_label.text]
	_room_floor = floor_num
	_room_boss = boss
	_wave_total = 0   # (the room's waves come with set_wave)
	_room_line()
	_boss_box.visible = boss
	_boss_phase.visible = false   # (build 979: 973 showed the old PHASE 1 words over the boss's name; two pips say it)
	_phase_link.visible = true
	_place_score_race()


## Fix 5 of the 80-critic review (Dec 19, "the Daily and Weekly are score races, but the
## score is hidden in the fight": CHAIN_ONLY hid it): in the Daily and the Weekly a small plate
## under the room plate shows the score and the best to beat ("SCORE 1,240 · BEST 3,050", or
## "NEW BEST!" once past it). In a boss fight it sits under the boss bar, on the right.
var _score_race: Label

func set_score_race(t: String) -> void:
	if _score_race == null:
		if t == "" or _room_label == null:
			return
		_score_race = label("", 20, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
		chunky(_score_race.label_settings)
		_score_race.label_settings.outline_size = 5
		_score_race.autowrap_mode = TextServer.AUTOWRAP_OFF
		_score_race.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		var pl := HudKit.plate_box(10, 0.8, 2)
		pl.shadow_size = 2
		pl.content_margin_left = 12
		pl.content_margin_right = 12
		HudKit.trim(_score_race, 6.0, 2.1)
		_score_race.add_theme_stylebox_override("normal", pl)
		_score_race.set_meta("ts_skip", true)
		_room_label.get_parent().add_child(_score_race)
	if _score_race.text != t:
		_score_race.text = t
	_score_race.visible = t != ""
	_place_score_race()


func has_score_race() -> bool:
	return _score_race != null and _score_race.visible


func _place_score_race() -> void:
	if _score_race == null or not _score_race.visible:
		return
	# Repair 19i (re-review of 19h, seats 30/47/53: the plate lay across the chain's x3.0 in
	# every Daily and Weekly fight): it sits under the chain plate on the right, as wide as its
	# words, beside the blessings' row (left) and clear of the pause button (top right).
	var top := CHAIN_TOP + CHAIN_H + 6.0
	if _boss_box != null and _boss_box.visible:
		top = CHAIN_TOP + CHAIN_BOSS_DROP + CHAIN_H + 6.0
	var w := ceilf(_score_race.get_minimum_size().x) + 4.0
	_score_race.offset_right = -8
	_score_race.offset_left = -8 - w
	_score_race.offset_top = top
	_score_race.offset_bottom = top + 28.0


## Dec 19 2026 (80-critic re-review): Boss Rush's "BOSS 3/10 · 1:24" on the room plate.
var _rush_clock := ""
var _room_col := Color(1, 0.95, 0.85)

## `hot`: Quick Play's last ten seconds, in red.
func set_rush_clock(t: String, hot := false) -> void:
	if t == _rush_clock:
		return
	_rush_clock = t
	_room_label.label_settings.font_color = Color(1.0, 0.42, 0.34) if hot else _room_col
	_room_line()


func has_rush_clock() -> bool:
	return _rush_clock != ""


var _room_floor := 1
var _room_boss := false
var _room_settled := false   # (the room line has its fighting words: room and wave)
const ROOM_LEFT := 280.0   # (766 review fix 6) the room line keeps right of the health bar's end

## (40-critic review of 766, fix 6: "move the wave and room count into a separate small line
## that stays up, such as Wave 2/3 · Room 2/5"): the room plate beside the pause button says
## the floor, the room and the wave, sized down (then without the floor) to fit beside the
## health bar.
func _room_line() -> void:
	if _rush_clock != "":
		_room_label.text = _rush_clock
		_room_label.label_settings.font_size = 20
		return
	var base := "Boss" if _room_boss else "Room %d/%d" % [_room_at.x, _room_at.y]
	var wave := "" if _room_boss or _wave_total in [0, 1] else " · Wave %d/%d" % [clampi(_wave_now, 1, _wave_total), _wave_total]
	if _wave_total == OPEN_WAVES:
		wave = " · Wave %d" % _wave_now
	elif _wave_total == LAST_WAVE:
		wave = " · Last wave"
	var floor_tag := "F%d · " % _room_floor if _room_floor >= 1 else ""
	var vw := get_viewport().get_visible_rect().size.x
	var room := vw - 84.0 - ROOM_LEFT
	var f: Font = _room_label.label_settings.font if _room_label.label_settings.font else ThemeDB.fallback_font
	var extra := 28.0 + float(_room_label.label_settings.outline_size) * 2.0
	# All of it when it fits; else at a room's start the floor and room (the room's caption
	# says the wave), and from then on the room and the wave.
	_room_settled = _room_age >= ROOM_TAG_TIME
	var tries: Array = [[floor_tag + base + wave, 20]]
	tries.append([base + wave, 16] if _room_settled else [floor_tag + base, 17])
	for t: Array in tries:
		for fs in range(24, int(t[1]) - 1, -1):
			if f.get_string_size(str(t[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + extra <= room:
				_room_label.text = str(t[0])
				_room_label.label_settings.font_size = fs
				return
	_room_label.text = str(tries[-1][0])
	_room_label.label_settings.font_size = int(tries[-1][1])


## Whose health the bar at the top shows: the boss's, or a foe's that fights with one (the
## Bone Feast's Glutton, Game.show_mini_foe).
func _bar_foe() -> Enemy:
	return Game.boss if is_instance_valid(Game.boss) else Game.mini_foe if is_instance_valid(Game.mini_foe) else null


## The bar for a foe that is no boss: no phases, its name with whatever it has grown to.
func show_mini(e: Enemy, n: String) -> void:
	var fresh := not _boss_box.visible
	_boss_box.visible = true
	_boss_phase.visible = false
	_phase_link.visible = false
	if fresh:
		set_boss_name(n)
		_boss_box.modulate.a = 0.0
		create_tween().tween_property(_boss_box, "modulate:a", 1.0, 0.3)
	else:
		_boss_name_text = n
		_boss_name.text = n
		_fit_boss_name()
	print("[hud] bar: %s (%s)" % [n, e.kind_name()])


func set_boss_name(n: String) -> void:
	_boss_name_text = n
	if _phase_strip != null and _phase_strip.visible:
		return   # (v695: the Phase 2 words hold the bar; the name comes back after them)
	_boss_name.text = n
	_boss_name.modulate.a = 1.0
	_fit_boss_name()
	var foe := _bar_foe()
	if foe != null:
		_boss_badge.col = foe.boss_color()
		var pic := "res://art/ui/bosses/%s.png" % str(foe.get_script().get_global_name())
		_boss_badge.tex = load(pic) as Texture2D if ResourceLoader.exists(pic) else null
		_boss_badge.queue_redraw()
	_boss_trail.anchor_right = 1.0
	_trail_last = 1.0
	_armor_strip.set_left(0.0)
	_boss_badge.phase = 1
	_boss_name.label_settings.font_color = HudKit.BONE
	# Version 431 (re-review of v428, fix 2): the boss's bar is filled in its own colour
	# (it was the same red as the hero's health bar just above it).
	var col := Color(0.75, 0.1, 0.12)
	if foe != null:
		var bc: Color = foe.boss_color()
		col = Color.from_hsv(bc.h, clampf(bc.s * 1.1, 0.55, 0.9), 0.78)
	var sb := _boss_fill.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb = sb.duplicate()
		sb.bg_color = col
		sb.border_color = col.darkened(0.4)
		_boss_fill.add_theme_stylebox_override("panel", sb)


func hide_boss() -> void:
	_boss_box.visible = false
	_hide_phase()
	if _phase_strip_tw:
		_phase_strip_tw.kill()
	if _phase_strip != null and _phase_strip.visible:
		_phase_strip_done()


## Version 123: the Phase 2 banner is drawn above the pause menu and the end screen, so it
## goes at once when either opens (it stayed up to 2 s over YOU DIED or PAUSED).
func _hide_phase() -> void:
	if _phase_tw:
		_phase_tw.kill()
	_phase_box.visible = false


## For `total` in set_wave, in a longer room (LongFloor): how many waves are still to come
## isn't settled, or this one is the last.
const OPEN_WAVES := -1
const LAST_WAVE := -2

## "Wave 2 / 3" under the room name; hidden in one-wave rooms.
func set_wave(wave: int, total: int) -> void:
	_wave_label.visible = false
	_wave_label.text = "Wave %d / %d" % [wave, total]
	# Version 558 (review of 552, fix 4: "the wave is told twice, in two formats"): no small
	# WAVE tag in the corner any more. The room's caption says it once, "Room 2 · Wave 1/3",
	# and each new wave gets a short call in the top strip.
	_wave_pips.visible = false
	if wave == 1 and total > 1 and _banner_time > 1.2 and _banner.text.begins_with("Room ") and not _banner.text.contains("·"):
		banner("%s  ·  Wave 1/%d" % [_banner.text, total], _banner.label_settings.font_color)
	if wave != _wave_now and wave > 1 and _wave_pips.visible:
		var tw := _wave_pips.create_tween()
		_wave_pips.pivot_offset = Vector2(_wave_pips.size.x, 10)
		_wave_pips.scale = Vector2(1.25, 1.25)
		tw.tween_property(_wave_pips, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	var punch := wave != _wave_now and wave > 1
	if wave != _wave_now or total != _wave_total:
		_wave_quiet = 0.0   # (v527: the wave word shows when the wave changes, then fades)
		_wave_pips.modulate.a = 1.0
	_wave_now = wave
	_wave_total = total
	_room_line()
	# (766 review fix 6: a new wave is told on the room line, with a punch and a warm flash,
	# not in the chain's plate)
	if punch:
		_room_label.modulate.a = 1.0
		_room_label.pivot_offset = Vector2(_room_label.size.x, _room_label.size.y * 0.5)
		_room_label.scale = Vector2(1.22, 1.22)
		_room_label.self_modulate = Color(1.0, 0.62, 0.42)
		var rt := _room_label.create_tween().set_parallel(true)
		rt.tween_property(_room_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		rt.tween_property(_room_label, "self_modulate", Color.WHITE, 0.9)
	_wave_pips.queue_redraw()


const WAVE_WORD_ONLY := true

## One pip per wave, right-aligned: done waves dim, this wave big and lit, later ones hollow.
func _draw_wave_pips() -> void:
	var n := _wave_total
	if n < 2:
		return
	# Version 358: closer together for long rooms, so they stay clear of the chain strip.
	# v392 (review v388 fix 4, "room dots too small"): a third bigger, further apart.
	var gap := minf(26.0, 66.0 / float(n - 1))
	var y := 11.0
	# Version 404 (re-review of v400, fix 4): the word WAVES under the pips (under "Room 1/5"
	# they read as rooms; beside them there is no room left of the score).
	var font: Font = UI_FONT if UI_FONT else ThemeDB.fallback_font
	var mid := _wave_pips.size.x - 12.0 - float(n - 1) * gap * 0.5
	var word := "WAVE %d/%d" % [mini(_wave_now, n), n]
	var tw := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var at := Vector2(_wave_pips.size.x - 4.0 - tw, y + 14.0) if WAVE_WORD_ONLY else Vector2(minf(mid - tw * 0.5, _wave_pips.size.x - 4.0 - tw), y + 32.0)
	_wave_pips.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, INK)
	_wave_pips.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.93, 0.82))
	if WAVE_WORD_ONLY:
		return   # (v465, review of 456 fix 6: the wave was told twice, pips and words)
	for i in n:
		var x := _wave_pips.size.x - 12.0 - float(n - 1 - i) * gap
		var w := i + 1
		var p := Vector2(x, y)
		if w < _wave_now:
			_wave_pips.draw_circle(p, 9.0, INK)
			_wave_pips.draw_circle(p, 6.5, Color(1, 0.62, 0.45, 0.6))
		elif w == _wave_now:
			_wave_pips.draw_circle(p, 12.0, INK)
			_wave_pips.draw_circle(p, 9.2, Color(1, 0.62, 0.45))
			_wave_pips.draw_circle(p + Vector2(-2.4, -2.6), 2.9, Color(1, 0.92, 0.8))
		else:
			_wave_pips.draw_circle(p, 9.0, INK)
			_wave_pips.draw_arc(p, 5.8, 0.0, TAU, 20, Color(1, 0.62, 0.45, 0.85), 2.6, true)


## The Hourglass countdown. Below zero hides it.
func set_timer(seconds: float) -> void:
	_timer_label.visible = seconds > -0.5 and Game.curses.has("hourglass")
	if not _timer_label.visible:
		return
	if seconds <= 0.0:
		_timer_label.text = "TIME'S UP"
		_timer_label.label_settings.font_color = Color(1, 0.35, 0.3)
	else:
		_timer_label.text = "Time %d:%02d" % [int(seconds) / 60, int(seconds) % 60]
		_timer_label.label_settings.font_color = Color(1, 0.45, 0.35) if seconds < 10.0 else Color(1, 0.75, 0.5)


func clear_banner() -> void:
	_banner_time = 0.0
	_banner.modulate.a = 0.0


func banner(text: String, col := Color(1, 0.9, 0.7)) -> void:
	# Version 481 (review of 479 fix 2): a word over the hero (WHIRLWIND!, SHIELD SLAM!) and
	# a room or wave banner ("Wave 3") stacked on the hero; the banner now waits for the word.
	if _perfect_lbl != null and _perfect_lbl.visible and _perfect_lbl.modulate.a > 0.05:
		_banner_wait = [text, col]
		return
	_banner_wait = []
	# A-7: the banner takes the spot, so a callout still showing there fades out now.
	_callout_time = minf(_callout_time, 0.25)
	_banner.text = text
	_banner.label_settings.font_color = col
	# Version 600 (12-critic review of 598, fix 2: "Room 1 · Wave 1/3 is still huge and sits
	# over the far end where the first wave walks in"): the same slim size as the callouts,
	# shown for a shorter beat.
	var fs := 30 if text.length() <= 16 else 26
	var lane := _callout_lane()
	_banner.offset_top = lane
	_banner.offset_bottom = lane + 60.0
	# Long banners ("Loop 2 · Floor 6: Drowned Vault") shrink until they fit the screen.
	var room := get_viewport().get_visible_rect().size.x - 40.0 - NoticeRibbon.TAIL * 2.0 - 16.0   # (v694: the ribbon's tails)
	var font: Font = _banner.label_settings.font if _banner.label_settings.font else ThemeDB.fallback_font
	var outline := _banner.label_settings.outline_size
	while fs > 22 and font and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + outline > room:
		fs -= 2
	# Release check (Dec 16 2026): a line still too long at 22 ("GOLD CARD: two of your
	# blessings join into a SYNERGY!") was cut at the strip's edge; it keeps shrinking, to 17.
	while fs > 17 and font and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + outline > room:
		fs -= 1
	_banner.label_settings.font_size = fs
	_banner_w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + outline if font else 0.0
	# Version 644 (12-critic review of 633, fix 2: "Room 1 · Wave 1/3 is bare text over the
	# enemies"): the caption sits on the callouts' dark strip, which hugs the words.
	var vw := get_viewport().get_visible_rect().size.x
	var half := minf(vw * 0.5 - 12.0 - NoticeRibbon.TAIL, _banner_w * 0.5 + 30.0)
	_banner.offset_left = vw * 0.5 - half
	_banner.offset_right = -(vw * 0.5 - half)
	_banner.offset_bottom = lane + 44.0
	_banner_time = 1.5
	_banner_age = 0.0
	_banner_rib.set_accent(col)
	_rib_cx = -1.0
	_slot_banner = _slot_ok()
	# (a room's caption is set while the room is still being built; it takes the plate as the
	# fight starts, a frame later)
	_slot_pend = not _slot_banner and Game.state == Game.State.TRANSITION and _slot_ok(true)
	_slot_col = col
	_banner.visible = not (_slot_banner or _slot_pend)
	if _slot_banner:
		_slot_set(text, col)


## Updates the spine and the big "x2.4" under it. Each step up punches the number.
func show_chain(mult: float) -> void:
	if Game.score == 0:
		_shown_score = 0.0   # a new run starts from zero instead of counting down
	var col := ChainSpine.color_for(mult) if mult > 1.01 else CHAIN_REST   # (766 review fix 6: a greyed x1.0 at rest)
	if mult > _spine.mult + 0.01:
		_chain_pop = 0.35 if mult < Game.chain_max() else 0.6
	_spine.set_chain(mult)
	_chain_label.text = "x%.1f" % mult
	_chain_label.label_settings.font_color = col


## (759 review fix 5) the tutorial's chain moment: the number punches up and glows gold.
func chain_lesson() -> void:
	_chain_pop = 1.4
	_chain_label.modulate = Color(1.7, 1.45, 0.7)
	var tw := _chain_label.create_tween()
	tw.tween_property(_chain_label, "modulate", Color.WHITE, 1.4)


## The chain ran out: the spine shatters and the number it reached flashes in red.
func chain_broken(was: float) -> void:
	_spine.shatter()
	# (Dec 9, review of 759 fix 2: "when the chain runs out the plate hangs on as an empty
	# frame": the number it reached stays, greyed, while the plate leaves)
	_chain_label.text = "x%.1f" % was
	_chain_label.label_settings.font_color = CHAIN_REST
	if was >= 2.0:
		_broken_label.text = "CHAIN BROKEN  x%.1f" % was
		_broken_time = 1.3
		# Version 695 (review of 686, fix 2, critic E): in a boss fight, where the chain plate
		# steps aside, the break drops in on the notice ribbon under the boss bar (it hung
		# there on a plate of its own).
		if Game.boss_fight_on() and _boss_box.visible:
			callout(_broken_label.text, Color(1, 0.6, 0.5), true)


## A short line under the chain meter, for teaching the first run. 0 seconds clears it.
## `delay` waits for the room banner to clear first, so the two don't overlap.
## Version 373 (visual review v366 fix 6, "tips are a paragraph in the middle of a fight"):
## a tip is ONE line, sized to fit the phone, with a small picture of what it is about.
## `pic`: "foe_<class>", "elite_<move>", "danger_<key>" (art/ui/tips/<pic>.png) or "hero"
## (the hero in play); "" for none.
const TIP_PIC := Vector2(60, 67)   # the picture on screen (the files are twice that; round-2 fix 4: was 68 x 76)
const TIP_FONT := 21   # (round-2 review fix 4, "smaller tip boxes": was 23)
const TIP_FONT_SMALL := 18
var _tip_small := false
const TIP_FONT_MIN := 18
const TIP_WIDE := 508.0   # (round-2 fix 4: kept; a narrower card wrapped the longer lines onto two)
const TIP_OUT := 0.2   # v695: how long a tip takes to leave

func tip(text: String, seconds := 5.0, delay := 0.0, foe := false, pic := "") -> void:
	# Round-2 review fix 4 ("smaller tip boxes that leave"): during a fight a tip stays only as
	# long as its line takes to read (about 4 s for ten words), not a flat 5 s over the fight.
	# Not in the first run, where a new player reads every word.
	if text != "" and seconds > 0.0 and Game.state == Game.State.PLAYING and not Game.first_run:
		seconds = minf(seconds, Hud.tip_read_time(text))
	# Version 505 (review of 499, fix 6, "quiet fights"): no words over a boss fight at all.
	# (A floor's danger is shown by its picture pulsing over the hero instead: danger_pulse.)
	if text != "" and Game.state == Game.State.PLAYING and Game.boss_fight_on():
		return
	if text != "" and _phase_box != null and _phase_box.visible:
		delay = maxf(delay, 1.9)   # (v471: after the PHASE banner, not under it)
	var parts := Hud.tip_parts(text)
	var tag: String = parts[0]
	_tip.text = parts[1]
	_tip_tag.text = tag
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.78, 0.2, 0.2) if foe else Color(0.86, 0.6, 0.16)
	tsb.set_corner_radius_all(9)
	tsb.content_margin_left = 9
	tsb.content_margin_right = 9
	tsb.content_margin_top = 1
	tsb.content_margin_bottom = 1
	tsb.border_color = Color(0.06, 0.02, 0.1, 0.9)
	tsb.set_border_width_all(2)
	_tip_tag.add_theme_stylebox_override("normal", tsb)
	_tip_tag.size = Vector2.ZERO
	_tip_small = foe   # (v527: a new skeleton's line is a small chip, not a bar across the fight)
	_tip_pic.texture = Hud.tip_picture(pic) if text != "" else null
	_tip_pic.visible = _tip_pic.texture != null
	_fit_tip()
	# (a line that sends the thumb to a button, "tap DASH", "the big button", stays low by it)
	# (Dec 19 2026, 80-critic review: a new skeleton's chip up high sat on the strip where
	# skeletons walk in, over the very archer it named; it stays low, under the hero's start)
	_tip_hi = Game.state == Game.State.PLAYING and not Game.first_run and not foe \
		and not (text.contains("DASH") or text.contains("button"))
	_tip_see = _tip_up_goal() if _tip_hi else 0.0
	_tip.offset_top = -198.0 - _tip_see
	_tip.offset_bottom = -158.0 - _tip_see
	_tip_delay = delay if text != "" and seconds > 0.0 else 0.0
	var was := _tip.visible
	_tip.visible = text != "" and seconds > 0.0 and _tip_delay <= 0.0
	_tip.modulate.a = 1.0
	_tip.scale = Vector2.ONE   # (v695: a new tip mid-way out of the old one)
	_tip_time = seconds if text != "" else 0.0
	if _tip.visible and not was:
		_pop_tip()


## How long a fight tip stays: long enough to read its line, never long enough to linger.
static func tip_read_time(text: String) -> float:
	var words := text.replace("\n", " ").split(" ", false).size()
	return clampf(1.8 + 0.22 * words, 2.6, 4.5)


## A tip's name tag and its one line. "BOMBER: runs in..." or "Dark Room: lantern..." puts
## the name in the tag (a short name before the first colon of the first line); a card with
## a title line of its own ("DAILY CRYPT #12  ·  Score x1.5", then the curses) puts that
## line in the tag; anything else gets a TIP tag. Later lines join the one line.
static func tip_parts(text: String) -> Array:
	var lines := text.split("\n", false)
	if lines.is_empty():
		return ["TIP", ""]
	var tag := "TIP"
	var first: String = lines[0]
	var colon := first.find(": ")
	var name := first.substr(0, maxi(colon, 0))
	if colon > 0 and colon < 28 and not (name.contains(".") or name.contains("!") or name.contains("?")):
		tag = first.substr(0, colon).to_upper()
		lines[0] = first.substr(colon + 2)
	elif lines.size() > 1:
		tag = first
		lines.remove_at(0)
	var body := " ".join(lines)
	return [tag, body.substr(0, 1).to_upper() + body.substr(1)]


## The picture for a tip (see tip), or null: the file is small and loaded when first shown.
static func tip_picture(pic: String) -> Texture2D:
	if pic == "":
		return null
	if pic == "hero":
		pic = "hero_" + (str(Game.hero.hero_id) if Game.hero and is_instance_valid(Game.hero) else "")
	var path := "res://art/ui/tips/%s.png" % pic
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Sizes the tip card to its one line: the text shrinks (to TIP_FONT_MIN) until it fits the
## phone; only a line too long even then (a long list of curses) wraps to a second line.
func _fit_tip() -> void:
	var has_pic := _tip_pic.visible
	_tip_pic.size = TIP_PIC * (0.78 if _tip_small else 1.0)
	var left := (_tip_pic.size.x * 0.74 if _tip_small else _tip_pic.size.x * 0.88) if has_pic else 18.0   # (50 / 60 beside a 68-wide picture)
	_tip_sb.content_margin_left = left
	# (a centred Label centres on its whole width, margins or not: beside a picture the line
	# starts at the margin instead)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if has_pic else HORIZONTAL_ALIGNMENT_CENTER
	var font := _tip.get_theme_font("font")
	var edge := float(_tip.label_settings.outline_size) * 2.0
	var wide := minf(get_viewport().get_visible_rect().size.x - 28.0, TIP_WIDE)
	var room := wide - left - 18.0
	var fs := TIP_FONT_SMALL if _tip_small else TIP_FONT
	var w := font.get_string_size(_tip.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + edge
	while w > room and fs > TIP_FONT_MIN:
		fs -= 1
		w = font.get_string_size(_tip.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + edge
	var wrap := w > room
	if wrap:
		fs = 20
		w = room
	_tip.label_settings.font_size = fs
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	var tag_font := _tip_tag.label_settings.font if _tip_tag.label_settings.font else font
	var tag_w := tag_font.get_string_size(_tip_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tip_tag.label_settings.font_size).x + 40.0
	var card := clampf(maxf(w, tag_w) + left + 18.0, 200.0, wide)
	_tip.offset_left = -card * 0.5 + (7.0 if has_pic else 0.0)   # (the picture stands 14 out on the left)
	_tip.offset_right = card * 0.5 + (7.0 if has_pic else 0.0)
	_tip.offset_top = -198
	_tip.offset_bottom = -158
	_tip_tag.position = Vector2(left - 2.0 if has_pic else 16.0, -15)
	# The picture's ring (64 across, its middle 44 down the picture) sits on the card's
	# middle line, standing out above, below and to the left of the card.
	var card_h := font.get_height(fs) * (2.0 if wrap else 1.0) + _tip_sb.content_margin_top + _tip_sb.content_margin_bottom
	_tip_extra = maxf(0.0, card_h - 40.0)
	_tip_pic.position = Vector2(-16.0 * _tip_pic.size.x / 68.0, card_h * 0.5 - 44.0 * _tip_pic.size.y / 76.0)   # (the numbers are for a 68 x 76 picture)


## The tip card springs up into place when it appears.
func _pop_tip() -> void:
	_tip.pivot_offset = Vector2(_tip.size.x * 0.5, _tip.size.y)
	_tip.scale = Vector2(0.82, 0.82)
	var tw := _tip.create_tween()
	tw.tween_property(_tip, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Round-6 fix 3 ("tip boxes sit in the bottom third, right where the hero walks"; "move tip
## boxes up out of the walking area"): in a fight, outside the tutorial (where a tip points at
## DASH and the special, low by the thumb), the tip card sits high, just under the lane of
## the room banner and the callouts, clear of them (its name tag and picture stand out above
## it). Version 240 had moved it low, off the strip where skeletons come in; since then the
## card shrank to a slim chip, shows each line once, and steps aside from the hero.
var _tip_hi := false
var _tip_extra := 0.0   # how much taller than one line the card is (it grows upward)
const TIP_UNDER_LANE := 82.0

## How far up from its low spot the tip card slides to sit high (see _tip_hi).
func _tip_up_goal() -> float:
	var vh := get_viewport().get_visible_rect().size.y
	return maxf(0.0, (vh - 198.0) - (_callout_lane() + TIP_UNDER_LANE) - _tip_extra)


## A tip is showing, or waiting to show.
func tip_busy() -> bool:
	return _tip_time > 0.0 or _tip_delay > 0.0


## A count for a narrow place (the coins in a fight): whole up to 999,999, then "1.23M".
static func short_count(n: int) -> String:
	if absi(n) < 1000000:
		return thousands(n)
	var m := absi(n) / 1000000.0
	var t := "%.2f" % (floorf(m * 100.0) / 100.0) if m < 10.0 else ("%.1f" % (floorf(m * 10.0) / 10.0) if m < 100.0 else str(int(m)))
	return ("-" if n < 0 else "") + t + "M"


## 12345 -> "12,345"
static func thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## A short punchy word over the action, like "PERFECT!".
## fight = true: a word about the fight itself (a cast, CHILLED, WARD). It is never shown
## outside play, and it fades the moment play stops (version 219, review 4 fix 15: the
## SHADOW VOLLEY! word leaked onto the victory screen).
func callout(text: String, col := Color(0.6, 0.95, 1.0), fight := false) -> void:
	if fight and Game.state != Game.State.PLAYING:
		return
	if Game.state != Game.State.PLAYING and _overlay_open():
		menu_note(text, 2.4, 0.0, col)   # (a new look claimed on a road, a new league: over the menu)
		return
	if Game.state == Game.State.PLAYING and (_callout_time > 0.35 or _banner_time > 0.0 or _phase_showing()):
		for q in _callout_queue:
			if q[0] == text:
				return
		if _callout_queue.size() < 2:
			_callout_queue.append([text, col, fight])
		return
	_show_callout(text, col)


# ---------------------------------------------------------------- notes over a menu

## Build 966: a line over whatever menu is up. tip() and callout() belong to the fight: they
## lie under the menus and are blanked while one is open, so "Press Back again to leave",
## "REMINDERS BLOCKED", "You left the Crypt Race" and nine more had never been seen by anybody.
## `delay` > 0: it waits for a note already up to go; without one it takes its place.
var _mnote: Panel
var _mnote_text: Label
var _mnote_tween: Tween
var _mnote_wait: Array = []   # ([text, seconds, colour, when] for each that waits)

func menu_note(text: String, seconds := 3.0, delay := 0.0, col := Color(1, 0.96, 0.84)) -> void:
	if delay > 0.0:
		_mnote_wait.append([text, seconds, col, Time.get_ticks_msec() + int(delay * 1000.0)])
		return
	if _mnote == null:
		_mnote = Panel.new()
		_mnote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.05, 0.05, 0.97)
		sb.border_color = Color(0.86, 0.62, 0.24)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = 10
		_mnote.add_theme_stylebox_override("panel", sb)
		_mnote_text = label("", 22)
		_mnote_text.set_meta("fit_top", true)   # (measured below, Big text too)
		_mnote_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_mnote_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		_mnote.add_child(_mnote_text)
		add_child(_mnote)
	move_child(_mnote, -1)   # (over a menu made since)
	var ls := _mnote_text.label_settings
	ls.font_size = TextSize.size_for(22)
	ls.font_color = col
	var vw := get_viewport().get_visible_rect().size.x
	var font: Font = ls.font if ls.font != null else _mnote_text.get_theme_font("font")
	var widest := minf(vw - 32.0, 560.0) - 40.0
	var tall := func(wide: float) -> float:
		return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, ls.font_size).y
	var w := minf(ceilf(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, ls.font_size).x) + 6.0, widest)
	var h: float = tall.call(w)
	while w > 180.0 and h > ls.font_size * 2.0 and tall.call(w - 12.0) <= h:
		w -= 12.0   # (lines of about one length: no single word left over)
	# (the lines are broken here: a wrapping label's first size is as tall as one word a line)
	var para := TextParagraph.new()
	para.width = w
	para.add_string(text, font, ls.font_size)
	var lines := PackedStringArray()
	for i in para.get_line_count():
		var r := para.get_line_range(i)
		lines.append(text.substr(r.x, r.y - r.x).strip_edges())
	_mnote_text.text = "\n".join(lines)
	h = _mnote_text.get_minimum_size().y   # (with the space between lines)
	_mnote_text.position = Vector2(20, 9)
	_mnote_text.size = Vector2(w, h)
	_mnote.size = Vector2(w + 40.0, h + 20.0)
	var top := (float(_safe.get_theme_constant("margin_top")) if _safe else 0.0) + 96.0
	if _toast != null and _toast.visible:
		top += _toast.size.y + 10.0   # (under a Feat's toast)
	_mnote.position = Vector2((vw - _mnote.size.x) * 0.5, top - 26.0)
	_mnote.modulate.a = 0.0
	_mnote.visible = true
	if _mnote_tween:
		_mnote_tween.kill()
	_mnote_tween = create_tween().set_ignore_time_scale(true)
	_mnote_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_mnote_tween.tween_property(_mnote, "modulate:a", 1.0, 0.12)
	_mnote_tween.parallel().tween_property(_mnote, "position:y", top, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mnote_tween.tween_interval(maxf(seconds - 0.4, 0.5))
	_mnote_tween.tween_property(_mnote, "modulate:a", 0.0, 0.25)
	_mnote_tween.tween_callback(_mnote.hide)


## The notes that wait, and a note that a run leaves behind.
func _update_menu_note() -> void:
	var playing: bool = Game.state == Game.State.PLAYING
	if playing and _mnote != null and _mnote.visible:
		_mnote.visible = false
	if _mnote_wait.is_empty() or Time.get_ticks_msec() < int(_mnote_wait[0][3]):
		return
	if playing:
		_mnote_wait.pop_front()   # (its menu is gone)
	elif (_mnote == null or not _mnote.visible) and Game.state != Game.State.TRANSITION and not _splash.visible \
			and not is_instance_valid(LoadScreen.current):
		var n: Array = _mnote_wait.pop_front()
		menu_note(n[0], n[1], 0.0, n[2])


var _callout_queue: Array = []
var _banner_wait: Array = []   # v481: a banner waiting for the word over the hero

## Version 213: true while the boss's half-health card is up.
func _phase_showing() -> bool:
	return _phase_box != null and _phase_box.visible and _phase_box.modulate.a > 0.05


## True while the room banner is up (a teaching line waits for it).
func banner_busy() -> bool:
	return _banner_time > 0.0


var _callout_fight := false

func _show_callout(text: String, col: Color, fight := false) -> void:
	_callout_fight = fight
	_callout.text = text
	_callout.label_settings.font_color = col
	# Version 416 (re-review of v410, fix 6): a slim strip at the top, not a big word over the
	# fight: smaller letters on a thinner band.
	_callout.label_settings.font_size = 30 if text.length() <= 10 else 25
	var top := _callout_lane()
	_callout.offset_top = top
	_callout.offset_bottom = top + 40.0
	# The strip hugs the word (centred), never the whole width.
	var cf: Font = _callout.label_settings.font if _callout.label_settings.font else ThemeDB.fallback_font
	var vw := get_viewport().get_visible_rect().size.x
	var half := minf(vw * 0.5 - 12.0 - NoticeRibbon.TAIL, cf.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _callout.label_settings.font_size).x * 0.5 + 30.0)
	_callout.offset_left = vw * 0.5 - half
	_callout.offset_right = -(vw * 0.5 - half)
	_callout_time = 1.05 if text.begins_with("Wave ") else 1.25   # (v558: a wave's call is gone within a second; v694: + its drop and lift)
	_callout_age = 0.0
	_callout_rib.set_accent(col)
	_rib_cx = -1.0
	_slot_callout = _slot_ok()
	_callout.visible = not _slot_callout
	if _slot_callout:
		_slot_set(text, col)


## (v717) True when a fight word goes in the chain plate: in play, outside a boss fight and
## the Crypt Race (see _slot_lbl).
func _slot_ok(any_state := false) -> bool:
	# (40-critic review of 766, fix 6: "the wave pill and the chain plate share one slot: the
	# chain is gone whenever a wave is called"): the plate is the chain's alone now. Fight words
	# go on the notice ribbon under it, and the room and wave stay on their own line.
	if not SLOT_WORDS:
		return false
	if (Game.state != Game.State.PLAYING and not any_state) or _chain_box == null or OS.has_environment("NOSLOT"):
		return false
	if Game.boss_fight_on() or (_boss_box != null and _boss_box.visible):
		return false
	return race_bar == null or not race_bar.visible


## (v717) Puts the words in the chain plate, sized to fit between the portrait and the pause
## button (long ones shrink a little).
func _slot_set(text: String, col: Color) -> void:
	# (the room plate just above already says "Room 2/5": the slot keeps only the wave)
	if text.begins_with("Room ") and text.contains("·"):
		text = text.get_slice("·", 1).strip_edges()
	_slot_lbl.text = text
	_slot_lbl.label_settings.font_color = col
	var vw := get_viewport().get_visible_rect().size.x
	var room := (vw - SLOT_RIGHT) - SLOT_LEFT - 30.0
	var f: Font = _slot_lbl.label_settings.font if _slot_lbl.label_settings.font else ThemeDB.fallback_font
	var outline := float(_slot_lbl.label_settings.outline_size)
	var fs := 26 if text.length() <= 16 else 23
	while fs > 16 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + outline > room:
		fs -= 1
	_slot_lbl.label_settings.font_size = fs
	_slot_w = maxf(CHAIN_PILL_W, f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + outline + 30.0)


## The callout lane (v392): under the top bar, the boss bar or the race bar, whichever is
## lowest. Nothing else of the fight's words sits there.
const CALLOUT_LANE := 106.0   # v416: under the taller chain pill

func _callout_lane() -> float:
	var y := CALLOUT_LANE
	if _boss_box.visible:
		y = _boss_box.offset_bottom + 28.0   # (v695: the chain plate steps aside in a boss fight; under the bar's plate)
		# (Hard pass round 6: "BREAK ITS SOUL GEM!" and CHAIN BROKEN lay under the chain plate,
		# which shows under the boss bar while a chain runs, round-4 fix 1.) In a boss fight the
		# words have their own line below the plate's place, shown or not, so they never jump.
		y = maxf(y, CHAIN_TOP + CHAIN_BOSS_DROP + CHAIN_H + 10.0)
	if race_bar != null and race_bar.visible:
		y = maxf(y, race_bar.position.y + race_bar.size.y + 6.0)
	if _bless_row != null and _bless_row.visible:
		y = maxf(y, _bless_row.position.y + BLESS_SIZE + 8.0)   # (v694: under the blessings' row)
	return y


## Version 694 (review of 686, fix 2): a notice's ribbon drops from the top bar (its first
## fifth of a second), hangs, then is drawn back up as it fades (its last 0.3 s). While the
## hero stands under the lane the ribbon hangs to the side away from them (critic F: "Wave 3/3
## lands on the hero's head when he is high on screen").
func _drop_ribbon(l: Label, age: float, left: float, h: float, delta: float) -> void:
	var lane := _callout_lane()
	var inn := smoothstep(0.0, 0.2, age)
	var out := clampf(left / 0.3, 0.0, 1.0)
	var y := lane - 46.0 * (1.0 - inn) - 30.0 * (1.0 - out)
	l.scale = Vector2.ONE
	l.modulate.a = minf(clampf(inn * 1.6, 0.0, 1.0), out)
	var vw := get_viewport().get_visible_rect().size.x
	var w := vw - l.offset_left + l.offset_right
	var half := w * 0.5
	var want := _ribbon_centre(half, y, h, vw)
	_rib_cx = want if _rib_cx < 0.0 else move_toward(_rib_cx, want, delta * 900.0)
	var pg := (l.get_parent() as Control).global_position
	var boxes := hud_boxes()
	# Version 709 (12-critic review of 708, critics E and F: "the Wave ribbon's chain runs
	# through the x1.1 on the Chain plate"): dropping in and drawn back up, the ribbon rose
	# past the bottom of the Chain plate hanging over its lane, and its chains then reached
	# for the top bar straight through the plate's number. It never rises above a plate over
	# its lane now (it fades there instead), and a chain stops at any plate it meets.
	var gl := pg.x + _rib_cx - half - NoticeRibbon.TAIL
	var gr := pg.x + _rib_cx + half + NoticeRibbon.TAIL
	for r: Rect2 in boxes:
		if r.end.x > gl and r.position.x < gr and r.position.y < pg.y + lane and r.end.y < pg.y + lane + h:
			y = maxf(y, r.end.y - pg.y + 4.0)
	l.offset_left = _rib_cx - half
	l.offset_right = -(vw - _rib_cx - half)
	l.offset_top = y
	l.offset_bottom = y + h
	# (the chains reach up to the top bar, or to the bottom of a plate hanging under it: they
	# never run across the Chain plate or the coins)
	var rib := l.get_child(-1) as NoticeRibbon
	for side: float in [-1.0, 1.0]:
		var gx := pg.x + l.offset_left + NoticeRibbon.chain_x(w, side)
		var anchor := pg.y + y - maxf(8.0, y - 50.0)
		for r: Rect2 in boxes:
			if gx > r.position.x - 6.0 and gx < r.end.x + 6.0 and r.position.y < pg.y + y and r.end.y > anchor:
				anchor = minf(r.end.y, pg.y + y) - 3.0
		var reach := maxf(6.0, pg.y + y - anchor)
		if side < 0.0:
			rib.chain_up_l = reach
		else:
			rib.chain_up_r = reach
	rib.queue_redraw()


func _ribbon_centre(half: float, top: float, h: float, vw: float) -> float:
	var c := vw * 0.5
	var cam := get_viewport().get_camera_3d()
	var hero := Game.hero
	if cam == null or hero == null or not is_instance_valid(hero) or Game.state != Game.State.PLAYING:
		return c
	var at := (_callout.get_parent() as Control).global_position
	var head := cam.unproject_position(hero.global_position + Vector3.UP * 2.3) - at
	var feet := cam.unproject_position(hero.global_position) - at
	if minf(head.y, feet.y) - 10.0 < top + h + 6.0 and maxf(head.y, feet.y) + 10.0 > top - 6.0 \
			and absf(head.x - c) < half + NoticeRibbon.TAIL + 46.0:
		var side := half + NoticeRibbon.TAIL + 12.0
		c = vw - side if head.x < vw * 0.5 else side
	return c


## Version 694: the blessings held, a row of small badges under the coins (one per kind, the
## last ones first if there are more than fit). A blessing just picked lands there with a pop
## when the fight comes back.
const BLESS_X := 8.0
## Dec 9 (40-critic review of build 759, fix 2: "one shared slot under the HP bar: the Wave
## and Chain plate covers the end of the blessings' row and its +N"): the row has its own
## line under the plate's (the plate hangs 50-100 px down; the row sat at 88).
const BLESS_Y := CHAIN_TOP + CHAIN_H + 8.0
const BLESS_SIZE := 24.0
const BLESS_MAX := 7

func _tick_bless_row() -> void:
	if _bless_row == null:
		return
	# (v695: in a boss fight the Moon Shards and the blessings' row sit under the boss bar's
	# plate; at 86 and 88 px they lay across it)
	var low := 0.0
	if _boss_box != null and _boss_box.visible:
		low = _boss_box.offset_bottom + 14.0
	_shard_box.position.y = maxf(BLESS_Y, low)   # (Dec 9: under the plate's row, was 86)
	var taken: Dictionary = Game._taken
	var on := not taken.is_empty() and (Game.state == Game.State.PLAYING or Game.state == Game.State.PAUSED \
			or Game.state == Game.State.UPGRADE or Game.state == Game.State.TRANSITION)
	_bless_row.visible = on
	if not on:
		_bless_sig = ""
		return
	# under the coins; under the Moon Shards or the race bar while they show
	var y := maxf(BLESS_Y, low)
	if _shard_box.visible:
		y = _shard_box.position.y + _shard_box.size.y + 2.0
	if race_bar != null and race_bar.visible:
		y = maxf(y, race_bar.position.y + race_bar.size.y + 4.0)
	if _boss_box != null and _boss_box.visible:
		# (Dec 19 2026, 80-critic review: in a boss fight the chain plate drops to the row's
		# line from x 158 and hid the 7th badge and its +N; the row goes under the plate, as it
		# does in rooms since Dec 9. The callout lane follows it down.)
		y = maxf(y, CHAIN_TOP + CHAIN_BOSS_DROP + CHAIN_H + 6.0)
	_bless_row.position = Vector2(BLESS_X, y)
	var sig := str(taken)
	if sig != _bless_sig:
		var before := _bless_sig
		_bless_sig = sig
		for id in taken:
			if not before.contains('"%s"' % str(id)) or (before != "" and _bless_count(before, str(id)) < int(taken[id])):
				_bless_new = str(id)
		for c in _bless_row.get_children():
			_bless_row.remove_child(c)
			c.queue_free()
		var ids: Array = taken.keys()
		var more := maxi(0, ids.size() - BLESS_MAX)
		for i in range(more, ids.size()):
			var u := Upgrades.get_def(str(ids[i]))
			if u.is_empty():
				continue
			var holder := Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.custom_minimum_size = Vector2(BLESS_SIZE, BLESS_SIZE)
			holder.pivot_offset = Vector2(BLESS_SIZE, BLESS_SIZE) * 0.5
			holder.set_meta("id", str(ids[i]))
			var ic := BlessingIcon.new()
			ic.small = true
			ic.show_for(u)
			ic.scale = Vector2(BLESS_SIZE / 64.0, BLESS_SIZE / 64.0)
			holder.add_child(ic)
			_bless_row.add_child(holder)
		if more > 0:
			var m := label("+%d" % more, 16, HudKit.BONE)
			chunky(m.label_settings)
			m.label_settings.outline_size = 4
			m.autowrap_mode = TextServer.AUTOWRAP_OFF
			_bless_row.add_child(m)
		if before == "":
			_bless_new = ""   # (a run's first fill, or back from the title: nothing to land)
	if _bless_new != "" and _hud_away < 0.05 and Game.state == Game.State.PLAYING:
		for c in _bless_row.get_children():
			if str(c.get_meta("id", "")) == _bless_new:
				var cc := c as Control
				cc.scale = Vector2(1.9, 1.9)
				cc.modulate = Color(1.8, 1.7, 1.4)
				var tw := cc.create_tween()
				tw.set_parallel()
				tw.tween_property(cc, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(cc, "modulate", Color.WHITE, 0.5)
				Sfx.play("chest_tick", 0.6, 1.5)
		_bless_new = ""


static func _bless_count(sig: String, id: String) -> int:
	var i := sig.find('"%s": ' % id)
	if i < 0:
		return 0
	var j := i + id.length() + 4
	var k := j
	while k < sig.length() and sig[k].is_valid_int():
		k += 1
	return int(sig.substr(j, k - j))


## Version 694 (review of 686, fix 2; critic F: "an off-screen enemy arrow sits on the coin
## counter"): every box of the fight's HUD now showing, for the edge arrows to step round.
func hud_boxes(with_notices := false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _safe == null or not _safe.visible or _safe.modulate.a < 0.05 or _hud_away > 0.5:
		return out
	for c: Control in [_hp_fill.get_parent().get_parent() as Control, _coins_box, _shard_box, _bless_row, _room_label, _wave_pips,
			_timer_label, _pause_button, _heroic_crest, _wake_flames, race_bar, _boss_box]:
		if c == null or not c.is_visible_in_tree() or c.modulate.a < 0.05:
			continue
		var r := c.get_global_rect()
		if c == _coins_box:
			r.size.x = minf(r.size.x, _coin_label.get_minimum_size().x + 40.0)   # (the coins' own width)
		if c == _boss_box:
			r = r.grow_individual(8.0, 7.0, 8.0, 6.0)   # (v695: its plate and the face ring)
		if c is Label and (c as Label).text == "":
			continue
		if r.size.x > 2.0 and r.size.y > 2.0:
			out.append(r)
	var chip := chip_rect()
	if chip.size != Vector2.ZERO:
		out.append(chip)
	# (Dec 9, review of 759 fix 2: "the red edge arrow sits on the Wave plate": the Chain and
	# Wave plate is a box of the HUD too)
	if _chain_box != null and _chain_box.is_visible_in_tree() and _chain_box.modulate.a > 0.05:
		out.append(_chain_pill.get_global_rect().grow_individual(0.0, 9.0, 0.0, 0.0))
	# (the notice ribbons, chains and tails too: an arrow never hangs between the chains)
	if with_notices:
		for l: Label in [_callout, _banner]:
			if l != null and l.visible and l.modulate.a > 0.3 and (_callout_time > 0.0 if l == _callout else _banner_time > 0.0):
				out.append(l.get_global_rect().grow_individual(NoticeRibbon.TAIL, 56.0, NoticeRibbon.TAIL, 0.0))
	return out


## Version 387 (visual review of v383, fix 8): the camera now lets a hero by the near wall
## stand lower on the screen, where the tip card sits; the card turns see-through while the
## hero is behind it. (Version 404: it slides up out of the way instead.)
var _tip_see := 0.0   # (v404: how far the card has slid up, in pixels)


func _tip_over_hero(lift := 0.0) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.hero == null or not is_instance_valid(Game.hero) or not _tip.visible:
		return false
	var head := cam.unproject_position(Game.hero.global_position + Vector3.UP * 2.0)
	var feet := cam.unproject_position(Game.hero.global_position)
	var box := _tip.get_global_rect().grow(6.0)
	box.position.y += _tip_see - lift   # where it sits slid up by `lift` (see _process)
	return box.position.y < feet.y + 8.0 and box.end.y > head.y \
		and absf(feet.x - box.get_center().x) < box.size.x * 0.5 + 24.0


## The hero talking in a run (version 129): one of their lines ("hello" at the start of a
## run, "win" over a beaten boss) in a speech bubble over their head. It sits under every
## other part of the HUD, so a menu or the victory card covers it, never the other way round.
var _hero_bubble: SpeechBubble

func hero_says(kind: String) -> void:
	var h := Game.hero
	if h == null or not is_instance_valid(h) or h.dead:
		return
	var def := Heroes.get_hero(h.hero_id)
	var text := Heroes.line(def, kind)
	if text == "":
		return
	if _hero_bubble == null:
		_hero_bubble = SpeechBubble.new()
		add_child(_hero_bubble)
		move_child(_hero_bubble, 0)
	_hero_bubble.say(str(def.get("name", def.title)), text, def.ring, float(def.get("voice", 1.0)), h, 2.6)
	_hero_bubble.voiced = Heroes.speak(def, text)


func hero_quiet() -> void:
	if _hero_bubble:
		_hero_bubble.hide_now()


## Version 404 (re-review of v400, fix 4, "quieter fight words"): what is happening to the
## hero (CHILLED, ROOTED, CAUGHT...) is a small dark tag just under their feet, where the eye
## already is, not a wide strip across the top of the fight that covered the enemy. The top
## lane is kept for the rare big moments.
var _status_box: PanelContainer
var _status_lbl: Label
var _status_time := 0.0

func status_at_hero(text: String, col := Color(0.6, 0.95, 1.0)) -> void:
	if Game.state != Game.State.PLAYING:
		return
	if Game.hero == null or not is_instance_valid(Game.hero):
		callout(text, col, true)
		return
	if _status_box == null:
		_status_box = PanelContainer.new()
		_status_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.03, 0.08, 0.86)
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(2)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		_status_box.add_theme_stylebox_override("panel", sb)
		_status_lbl = label("", 19, col)
		chunky(_status_lbl.label_settings)
		_status_lbl.label_settings.outline_size = 5
		_status_lbl.label_settings.outline_color = Color(0.02, 0.02, 0.06)
		_status_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		_status_box.add_child(_status_lbl)
		add_child(_status_box)
		move_child(_status_box, 0)   # under the rest of the HUD
	_status_lbl.text = text
	# Lethal ones (stuck: dash or step out now) are bigger, with a red edge and a pulse.
	var urgent := text.contains("DASH") or text.contains("OUT!")
	_status_urgent = urgent
	# Version 471 (review of 469, fix 2: one message at a time): a danger line beats a tip.
	# The tip card goes at once (a dash tip covered "HUSHED! STEP OUT!" on floor 8).
	if urgent and _tip_time > 0.0:
		_tip_time = 0.0
		_tip.visible = false
	_status_lbl.label_settings.font_size = 23 if urgent else 19
	var sbx := _status_box.get_theme_stylebox("panel") as StyleBoxFlat
	sbx.set_border_width_all(3 if urgent else 2)
	sbx.bg_color = Color(0.16, 0.02, 0.03, 0.9) if urgent else Color(0.04, 0.03, 0.08, 0.86)
	col = Color.from_hsv(col.h, minf(col.s, 0.55), maxf(col.v, 0.97))   # (bright on the dark tag, even sand's dull colour)
	_status_lbl.label_settings.font_color = col
	sbx.border_color = Color(1.0, 0.25, 0.2, 0.95) if urgent else Color(col, 0.7)
	_status_box.reset_size()
	if _status_time <= 0.0:
		_status_box.pivot_offset = _status_box.size * 0.5
		_status_box.scale = Vector2(1.25, 1.25)
	_status_time = 1.3
	_status_box.visible = true
	_place_status(0.0)


var _status_urgent := false

func _place_status(delta: float) -> void:
	if _status_box == null or not _status_box.visible:
		return
	_status_time -= delta
	var cam := get_viewport().get_camera_3d()
	if _status_time <= 0.0 or Game.state != Game.State.PLAYING or cam == null or Game.hero == null or not is_instance_valid(Game.hero):
		_status_box.visible = false
		_status_time = 0.0
		return
	_status_box.scale = _status_box.scale.move_toward(Vector2.ONE, delta * 2.5)
	if _status_urgent and _status_box.scale.is_equal_approx(Vector2.ONE):
		_status_box.self_modulate.v = 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.012)
	_status_box.modulate.a = clampf(_status_time / 0.18, 0.0, 1.0)
	var feet := cam.unproject_position(Game.hero.global_position)
	var w := get_viewport().get_visible_rect().size.x
	var pos := feet + Vector2(-_status_box.size.x * 0.5, 22.0)
	pos.x = clampf(pos.x, 22.0, w - _status_box.size.x - 22.0)
	# Version 423 (fix 2): never under DASH or the special (HUSHED! STEP OUT! was cut by the
	# buttons): it goes over the hero's head instead.
	var box := Rect2(pos, _status_box.size * _status_box.scale)
	if box.intersects(button_rect()) or box.end.y > get_viewport().get_visible_rect().size.y - 12.0:
		var head := cam.unproject_position(Game.hero.global_position + Vector3.UP * 2.6)
		pos.y = head.y - _status_box.size.y - 6.0
	_status_box.position = pos


## PERFECT! just above the hero's head, where the eye already is (it used to show at the top
## of the screen, over the gold hero and the pink shots).
var _perfect_lbl: Label
var _perfect_tw: Tween

func callout_at_hero(text: String, col := Color(0.6, 0.95, 1.0), big := false) -> void:
	# Version 423 (fix 2: one banner at a time): a word over the hero clears the room banner
	# ("Room 3") at once, instead of the two big words stacked in the middle of the screen.
	# Version 447 (review of 446, fix 1): gone at once (at 0.25 s it still showed at 60%
	# beside the word, two captions in one picture).
	if _banner_time > 0.0:
		# (v484: gone at once; at 0.1 s it still showed whole in a picture beside the word)
		_banner_time = 0.0
		_banner.modulate.a = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.hero == null:
		callout(text, col)
		return
	if _perfect_lbl == null:
		_perfect_lbl = label("", 40, col)
		_perfect_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		_perfect_lbl.label_settings.outline_size = 10
		_perfect_lbl.label_settings.outline_color = Color(0.02, 0.05, 0.12)
		_perfect_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_perfect_lbl)
	_perfect_lbl.text = text
	_perfect_lbl.label_settings.font_color = col
	# (v406: a special's total is twice a hit number and punches in)
	_perfect_lbl.label_settings.font_size = 62 if big else 40
	_perfect_lbl.label_settings.outline_size = 14 if big else 10
	_perfect_lbl.reset_size()
	# (985: an event's round meter hangs at the left end of this lane: a long word like THE HUNT
	# IS ON! gets a little smaller instead of starting on top of it)
	if big and _plate != null and _plate.is_visible_in_tree():
		var room := get_viewport().get_visible_rect().size.x - 2.0 * (_plate.get_global_rect().end.x + 10.0)
		if room > 100.0 and _perfect_lbl.size.x > room:
			_perfect_lbl.label_settings.font_size = maxi(40, int(62.0 * room / _perfect_lbl.size.x))
			_perfect_lbl.reset_size()
	_perfect_lbl.pivot_offset = _perfect_lbl.size * 0.5
	_place_perfect(0.0)
	_perfect_lbl.visible = true
	_perfect_lbl.modulate.a = 1.0
	_perfect_lbl.scale = Vector2(2.0, 2.0) if big else Vector2(1.5, 1.5)
	if _perfect_tw:
		_perfect_tw.kill()
	_perfect_tw = create_tween().set_ignore_time_scale(true)
	_perfect_tw.tween_property(_perfect_lbl, "scale", Vector2.ONE, 0.24 if big else 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# It rides above the hero as they dash (version 119: it was left behind at the old spot).
	_perfect_tw.parallel().tween_method(_place_perfect, 0.0, 40.0, 1.3 if big else 0.9)
	_perfect_tw.tween_property(_perfect_lbl, "modulate:a", 0.0, 0.25)
	_perfect_tw.tween_callback(func(): _perfect_lbl.visible = false)


func _place_perfect(rise: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game.hero == null or not is_instance_valid(Game.hero) or _perfect_lbl == null:
		return
	# Version 642 (12-critic review of 633, fix 1: "the special's name sits on the hero's head
	# for more than 2.6 s, with damage numbers behind it"; "PERFECT! on his head"; "move all
	# callouts to one fixed banner high on the screen"): the word punches in at the top of the
	# screen, in the callout lane under the top bar (below the slim callout strip when that is
	# up), never over the hero, so the hero is never covered by it.
	var w0 := get_viewport().get_visible_rect().size.x
	var lane := _callout_lane() + (46.0 if _callout != null and _callout.visible and _callout_time > 0.0 else 0.0)
	_perfect_lbl.position = Vector2((w0 - _perfect_lbl.size.x) * 0.5, lane + 6.0 - rise * 0.2)
	_keep_perfect_in()


## Keeps the callout word inside the screen and off the danger line.
func _keep_perfect_in() -> void:
	# Version 213: kept inside the screen ("PERFE" was cut off by the edge).
	var w := get_viewport().get_visible_rect().size.x
	# (v481: 24 px, as the word pops in at up to twice its size from its centre)
	var pad := 24.0 + _perfect_lbl.size.x * maxf(_perfect_lbl.scale.x - 1.0, 0.0) * 0.5
	_perfect_lbl.position.x = clampf(_perfect_lbl.position.x, pad, maxf(pad, w - _perfect_lbl.size.x - pad))
	# Version 471 (review of 469, fix 2): never on top of the danger line over the hero's head.
	if danger_caption_up():
		var st := Rect2(_status_box.position, _status_box.size)
		if Rect2(_perfect_lbl.position, _perfect_lbl.size).intersects(st):
			_perfect_lbl.position.y = st.position.y - _perfect_lbl.size.y - 4.0


## A danger line is up beside the hero (HUSHED! STEP OUT!, STUCK! DASH): tips wait for it.
func danger_caption_up() -> bool:
	return _status_box != null and _status_box.visible and _status_urgent and _status_time > 0.0


## Version 525 (review of 519, fix 2, "no still shows a screen reaction"): every special
## lights the screen's edges in the hero's colour for a moment, softer with flashes turned
## down, so the cast reads in a picture and not only as a one-frame flash or a shake.
var _special_edge: TextureRect
var _special_tw: Tween

func special_edge(col: Color, strength := 0.85) -> void:
	if _special_edge == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0.95))
		g.add_point(0.55, Color(1, 1, 1, 0))
		g.add_point(0.8, Color(1, 1, 1, 0.35))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.02, 1.02)
		t.width = 128
		t.height = 128
		_special_edge = TextureRect.new()
		_special_edge.texture = t
		_special_edge.stretch_mode = TextureRect.STRETCH_SCALE
		_special_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_special_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		full(_special_edge)
		add_child(_special_edge)
		move_child(_special_edge, _flash.get_index())   # (under the flash and every button)
	var c := col.lerp(Color.WHITE, 0.2)
	_special_edge.modulate = Color(c.r, c.g, c.b, strength * Game.flash_scale)
	if _special_tw:
		_special_tw.kill()
	_special_tw = create_tween()
	_special_tw.tween_interval(0.25)
	_special_tw.tween_property(_special_edge, "modulate:a", 0.0, 0.6)


## Version 723 (review of 708, fix 4: "a knockout frame, not a white wash"): the moment a
## special lands the screen's edges drop to near black for a blink and ease back, so the
## lit blow and the bodies it throws stand out bright in the middle. It replaces the white
## flash the specials used, which turned the pack chalky grey. It eases out in real time
## (the landing's freeze doesn't stretch it) and softer with Flashes turned down.
var _knockout: TextureRect
var _knockout_tw: Tween

func knockout(strength := 1.0, hold := 0.1) -> void:
	if _knockout == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0, 0, 0, 0.86))
		g.add_point(0.42, Color(0, 0, 0, 0))
		g.add_point(0.72, Color(0, 0, 0, 0.5))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 1.0)
		t.width = 128
		t.height = 128
		_knockout = TextureRect.new()
		_knockout.texture = t
		_knockout.stretch_mode = TextureRect.STRETCH_SCALE
		_knockout.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_knockout.mouse_filter = Control.MOUSE_FILTER_IGNORE
		full(_knockout)
		add_child(_knockout)
		move_child(_knockout, _flash.get_index())   # (under the flash and every button)
	_knockout.visible = true
	_knockout.modulate.a = clampf(strength, 0.0, 1.0) * lerpf(0.5, 1.0, Game.flash_scale)
	if _knockout_tw:
		_knockout_tw.kill()
	_knockout_tw = create_tween()
	_knockout_tw.set_ignore_time_scale(true)
	_knockout_tw.tween_interval(hold)
	_knockout_tw.tween_property(_knockout, "modulate:a", 0.0, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_knockout_tw.tween_callback(func(): _knockout.visible = false)


## A quick white (or coloured) flash over the whole screen.
## Flashes are softer with Screen shake reduced or off, for anyone who finds them too much.
func flash(col := Color(1, 1, 1), strength := 0.6) -> void:
	# Version 213: with Screen shake off, flashes are almost gone (30% stayed before).
	_flash.color = Color(col.r, col.g, col.b, strength * Game.flash_scale)   # v219: its own setting
	_flash.visible = _flash.color.a > 0.003


func show_boss_card(title: String, subtitle: String, col := Color(1, 0.35, 0.25), face: Texture2D = null) -> void:
	clear_banner()   # a blessing banner from the last pick would sit on top of the card
	_boss_card_title.text = title.to_upper()
	_boss_card_sub.text = subtitle
	# Jan 2 2027 (fix 6): with a face the words move right of it, and a long name shrinks to fit.
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	var face_d := clampf(half_w * 0.42, 120.0, 166.0)
	_boss_face.offset_left = -half_w + 6.0
	_boss_face.offset_right = -half_w + 6.0 + face_d
	_boss_face.offset_top = 95.0 - face_d * 0.5
	_boss_face.offset_bottom = 95.0 + face_d * 0.5
	_boss_face.pivot_offset = Vector2(face_d, face_d) * 0.5
	var left_x := -half_w + face_d + 14.0 if face != null else -half_w + 12.0
	var right_x := minf(half_w - 12.0, 300.0) if face == null else half_w - 12.0
	var shift := (left_x + right_x) * 0.5 if face != null else 0.0
	var room := right_x - left_x
	for l: Control in [_boss_card_title, _boss_card_sub, _boss_tag]:
		var half := (l.offset_right - l.offset_left) * 0.5
		l.offset_left = shift - half
		l.offset_right = shift + half
	var fs := 50
	var font := _boss_card_title.label_settings.font if _boss_card_title.label_settings.font else _boss_card_title.get_theme_font("font")
	while fs > 28 and font.get_string_size(_boss_card_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + _boss_card_title.label_settings.outline_size * 2 > room:
		fs -= 2
	_boss_card_title.label_settings.font_size = fs
	_boss_face.visible = face != null
	_boss_face.tex = face
	_boss_face.col = col.lerp(Color.WHITE, 0.18)
	_boss_face.queue_redraw()
	var bright := col.lerp(Color.WHITE, 0.18)
	_boss_card_title.label_settings.font_color = bright
	_boss_band_sb.border_color = bright
	_boss_tag_sb.bg_color = bright
	_boss_shine.color = Color(bright.r, bright.g, bright.b, 0.3)
	_boss_card.visible = true
	_boss_card.modulate.a = 1.0
	if _boss_tw:
		_boss_tw.kill()
	var w := get_viewport().get_visible_rect().size.x
	_boss_slide.position.x = -w * 1.2
	_boss_slide.modulate.a = 1.0
	_boss_bars[0].offset_top = 0.0
	_boss_bars[0].offset_bottom = 0.0
	_boss_bars[1].offset_top = 0.0
	_boss_bars[1].offset_bottom = 0.0
	_boss_card_title.scale = Vector2(1.5, 1.5)
	_boss_card_title.pivot_offset = _boss_card_title.size * 0.5
	_boss_shine.position.x = -200.0
	_boss_tw = create_tween().set_parallel(true)
	_boss_tw.set_ignore_time_scale(true)
	_boss_tw.tween_property(_boss_bars[0], "offset_bottom", BOSS_BAR, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_boss_tw.tween_property(_boss_bars[1], "offset_top", -BOSS_BAR, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_boss_tw.tween_property(_boss_slide, "position:x", 0.0, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_boss_tw.tween_property(_boss_card_title, "scale", Vector2.ONE, 0.4).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_boss_tw.tween_property(_boss_shine, "position:x", 1000.0, 0.55).set_delay(0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if face != null:
		_boss_face.scale = Vector2(0.4, 0.4)
		_boss_face.rotation = -0.5
		_boss_tw.tween_property(_boss_face, "scale", Vector2.ONE, 0.42).set_delay(0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_boss_tw.tween_property(_boss_face, "rotation", 0.0, 0.42).set_delay(0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_boss_card() -> void:
	if not _boss_card.visible:
		return
	if _boss_tw:
		_boss_tw.kill()
	var w := get_viewport().get_visible_rect().size.x
	_boss_tw = create_tween().set_parallel(true)
	_boss_tw.set_ignore_time_scale(true)
	_boss_tw.tween_property(_boss_slide, "position:x", w * 1.2, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	_boss_tw.tween_property(_boss_bars[0], "offset_bottom", 0.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_boss_tw.tween_property(_boss_bars[1], "offset_top", 0.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_boss_tw.chain().tween_callback(func(): _boss_card.visible = false)


## Version 366: the fight bars fade away while a boss makes its entrance, and come back.
var _hud_tw: Tween

func fade_hud(on: bool) -> void:
	if _hud_tw:
		_hud_tw.kill()
	if on:
		_safe.visible = true
	_hud_tw = _safe.create_tween()
	_hud_tw.set_ignore_time_scale(true)
	_hud_tw.tween_property(_safe, "modulate:a", 1.0 if on else 0.0, 0.25)


## Version 610 (review of 609, "the HUD drops out in pieces" in the door hand-off: the top
## bar stayed sharp while the buttons ghosted in, then the bar was gone): as the hero walks
## into the door's light the whole HUD goes down together, from the dim it had under the
## hall, and comes back together after the chain wipe (fade_hud(true)).
func hand_off_out() -> void:
	if _hud_tw:
		_hud_tw.kill()
	_safe.modulate.a = minf(_safe.modulate.a, 0.4)
	_hud_tw = _safe.create_tween()
	_hud_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_hud_tw.set_ignore_time_scale(true)
	_hud_tw.tween_property(_safe, "modulate:a", 0.0, 0.3)


## (v610) The hand-off was called off: the HUD's own see-through back, its showing untouched.
func hud_alpha_back() -> void:
	if _hud_tw:
		_hud_tw.kill()
	_safe.modulate.a = 1.0


## Version 610 (review of 609: an edge arrow and its pips drew over "CHAIN BROKEN x3.0"):
## where the chain plate is while it shows, for the arrows to step round it (empty if not).
func chip_rect() -> Rect2:
	if _chain_box == null or not _chain_box.is_visible_in_tree() or _chain_box.modulate.a < 0.05 or _safe.modulate.a < 0.05:
		return Rect2()
	return _chain_pill.get_global_rect()   # (v615: the plate grows with the links)


func show_hud(v: bool) -> void:
	if _hud_tw:
		_hud_tw.kill()
	_safe.modulate.a = 1.0
	_safe.visible = v


## How far down the screen the top bar reaches (health, coins, room counter, chain and
## score), so damage numbers can keep below it.
## Version 423 (re-review of v420, fix 2): where DASH and the special sit (screen pixels,
## a little grown), so words and arrows of the fight can stay out from under the thumbs.
func button_rect() -> Rect2:
	var r := Rect2()
	for b: Control in [_dash_button, _special]:
		if b != null and b.is_visible_in_tree():
			r = b.get_global_rect() if r.size == Vector2.ZERO else r.merge(b.get_global_rect())
	if r.size == Vector2.ZERO:
		return r
	r = r.grow(10.0)
	# (and the labels under them; Version 663: while the buttons slide back up from under the
	# screen after a door flight they can still sit below its edge, and setting the bottom to
	# the screen's edge then gave a box of negative height, an engine error in every boss room)
	r.end.y = maxf(r.end.y, get_viewport().get_visible_rect().size.y)
	return r


## The top of the fight's free space: under the top bar, the boss bar or the race bar.
## Version 505: a floor danger in a boss fight is named by its picture alone, popping in
## over the hero's head and pulsing three times (no words over the fight).
var _pulse_pic: TextureRect
var _pulse_tw: Tween
var _pulse_left := 0.0

func danger_pulse(pic: String) -> void:
	var tex := Hud.tip_picture(pic)
	if tex == null:
		return
	if _pulse_pic == null:
		_pulse_pic = TextureRect.new()
		_pulse_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pulse_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pulse_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_pulse_pic.size = Vector2(120, 120)
		_pulse_pic.pivot_offset = Vector2(60, 60)
		add_child(_pulse_pic)
	_pulse_pic.texture = tex
	_pulse_pic.visible = true
	_pulse_left = 2.0
	_pulse_place()
	if _pulse_tw:
		_pulse_tw.kill()
	_pulse_pic.modulate.a = 1.0
	_pulse_pic.scale = Vector2.ONE * 0.3
	_pulse_tw = create_tween()
	_pulse_tw.tween_property(_pulse_pic, "scale", Vector2.ONE * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 3:
		_pulse_tw.tween_property(_pulse_pic, "scale", Vector2.ONE * 0.9, 0.22)
		_pulse_tw.tween_property(_pulse_pic, "scale", Vector2.ONE * 1.12, 0.22)
	_pulse_tw.tween_property(_pulse_pic, "modulate:a", 0.0, 0.3)
	_pulse_tw.tween_callback(func(): _pulse_pic.visible = false)


func _pulse_place() -> void:
	var cam := get_viewport().get_camera_3d()
	var h := Game.hero
	if cam == null or h == null or not is_instance_valid(h) or cam.is_position_behind(h.global_position):
		return
	var head := cam.unproject_position(h.global_position + Vector3.UP * 2.3)
	var at := head - Vector2(60, 125)
	at.y = maxf(at.y, fight_top() + 6.0)
	_pulse_pic.position = at


func fight_top() -> float:
	return _callout_lane()


## Version 579 (12-critic review of 567, fix 7: "arrows pointing up sit about 250px under the
## top bar, inside the field, and land on the enemy they point at"): the screen-edge arrows
## sit right under the top bar (or the boss bar), not under the wave-call lane.
func arrow_top() -> float:
	var y := 60.0
	if _boss_box.visible:
		y = maxf(float(_boss_box.offset_bottom), float(_boss_box.offset_top) + _boss_badge.offset_bottom - 12.0)   # (v594: the face ring hangs lower now)
	if race_bar != null and race_bar.visible:
		y = maxf(y, race_bar.position.y + race_bar.size.y)
	return float(_safe.get_theme_constant("margin_top")) + y + 14.0


func top_band() -> float:
	return float(_safe.get_theme_constant("margin_top")) + 225.0


## Each card shows the family icon, the title in the family colour, and the rarity
## as a tag and border colour. `rerolls` is how many free rerolls are left.
## `mastery` is a mid-run Hero Mastery level-up line to show over the cards ("" for none;
## null keeps what shows, for a reroll).
## The race clock under the blessing title ("" hides it): the race doesn't stop while you
## read the cards, and now the cards say so.
func set_cards_clock(text: String) -> void:
	for l: Label in [_cards_clock, _doors_clock]:
		if l == null:
			continue
		l.visible = text != ""
		if text != "" and l.text != text:
			l.text = text


## The width of the longest piece of `text` that can't be broken over two lines.
static func widest_word(text: String, font: Font, px: int) -> float:
	var widest := 0.0
	for w: String in text.replace("\n", " ").split(" ", false):
		widest = maxf(widest, font.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return widest


## Version 388 (v383 review fix 10): a card's words always fit. The last two words of each
## line of text are held together (no word alone on the last line), a name with a word too
## long for the card steps down in size, and words that would run past the card's bottom
## step down a size or two (never below 14).
const CARD_WORDS_H := CARD_SIZE.y - 186.0 - 52.0


static func no_widow(text: String) -> String:
	var out := []
	for line: String in text.split("\n"):
		var i := line.rfind(" ")
		if i > 0 and line.count(" ") >= 2:
			line = line.substr(0, i) + "\u00a0" + line.substr(i + 1)
		out.append(line)
	return "\n".join(out)


func _fit_card_words(b: Control) -> void:
	var words := b.get_node("Words") as VBoxContainer
	var t := words.get_node("Title") as Label
	var d := words.get_node("Desc") as Label
	t.text = no_widow(t.text)
	d.text = no_widow(d.text)
	var w := CARD_SIZE.x - 12.0
	var font: Font = t.label_settings.font if t.label_settings.font else ThemeDB.fallback_font
	var ts := 24
	while ts > 18:
		var widest := 0.0
		for word: String in t.text.replace("\u00a0", " ").replace("\n", " ").split(" ", false):
			widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x + t.label_settings.outline_size)
		if widest <= w:
			break
		ts -= 2
	t.label_settings.font_size = ts
	var ds := 16
	d.label_settings.font_size = ds
	while ds > 14 and _words_height(t, d, ts, ds, w) > CARD_WORDS_H:
		ds -= 1
		d.label_settings.font_size = ds
	# Version 675 (12-critic review of 662, fix 3: "never more than 2 lines"): the words take
	# 2 lines at most (Piercing Shot ran to 3). The word robot fails a card that needs to go
	# below 15 px for it, so the words get rewritten, not squeezed.
	while ds > 13 and lines_at(d, ds, w) > 2:
		ds -= 1
		d.label_settings.font_size = ds
	while ts > 18 and _words_height(t, d, ts, ds, w) > CARD_WORDS_H:
		ts -= 2
		t.label_settings.font_size = ts


## How many lines a label's words wrap to at this size and width.
static func lines_at(l: Label, px: int, w: float) -> int:
	var f: Font = l.label_settings.font if l.label_settings and l.label_settings.font else ThemeDB.fallback_font
	var sz := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, w, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	return maxi(1, roundi(sz.y / maxf(1.0, f.get_height(px))))


## How tall the card's name and words are at these sizes (what the labels will wrap to).
func _words_height(t: Label, d: Label, ts: int, ds: int, w: float) -> float:
	var h := 4.0
	for pair: Array in [[t, ts], [d, ds]]:
		var l := pair[0] as Label
		var f: Font = l.label_settings.font if l.label_settings.font else ThemeDB.fallback_font
		var sz := f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, w, int(pair[1]), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		var lines := maxf(1.0, roundf(sz.y / maxf(1.0, f.get_height(int(pair[1])))))
		h += sz.y + l.label_settings.line_spacing * (lines - 1.0)
	return h


## Version 638: whether the blessing cards or the doors are on screen (no fight numbers then).
func picking() -> bool:
	return (_cards_box != null and _cards_box.visible) or (_doors_box != null and _doors_box.visible) or form_visible()


## Build 960: a Final Form shown off (form_reveal.gd); `form_done` once the player taps on.
signal form_done
var _form: FormReveal

func show_form(f: Dictionary, first: bool, found: int) -> void:
	DamageNumber.clear_all()
	hero_quiet()
	_park_toast()
	clear_banner()
	_form.open_for(f, first, found)


func form_visible() -> bool:
	return _form != null and _form.visible


func form_next() -> void:
	_form.next()


func show_cards(choices: Array, rerolls := 0, tags := true, mastery: Variant = null, taken: Dictionary = {}) -> void:
	DamageNumber.clear_all()
	hero_quiet()   # v675 (review of 662, fix 3: "no text on text"): no speech bubble under the cards
	_park_toast()   # v526: a Feat toast that slid in as the room cleared sat over CHOOSE A BLESSING
	_fill_have(taken)
	# v497 (review of 489, fix 8): the Dark Room's line is the header itself, not a second
	# headline stacked over CHOOSE A BLESSING.
	_cards_head.text = "CHOOSE A BLESSING"
	if mastery != null and str(mastery).begins_with("DARK ROOM"):
		_cards_head.text = "DARK ROOM: ONE MORE!"
		mastery = ""
	if mastery != null:
		_cards_mastery.text = str(mastery)
		_cards_mastery.visible = str(mastery) != ""
		if _cards_mastery.visible:
			_cards_mastery.pivot_offset = Vector2(_cards_mastery.size.x * 0.5, 34)
			_cards_mastery.scale = Vector2(1.35, 1.35)
			var tw := _cards_mastery.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_cards_mastery, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for tw in _cards_tweens:
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_cards_tweens.clear()
	_cards_picking = false
	_cards_choices = choices
	for c in _cards_row.get_parent().get_children():
		if c is CanvasItem:
			(c as CanvasItem).modulate.a = 1.0
	var partners := {}   # held blessings a card would complete: their badges glow too
	for i in _cards.size():
		var b := _cards[i]
		var holder := b.get_parent() as Control
		holder.visible = i < choices.size()
		_cards_ready[i] = false
		if not holder.visible:
			continue
		var u: Dictionary = choices[i]
		var rar: Dictionary = Upgrades.RARITIES[u.rarity]
		var title := b.get_node("Words/Title") as Label
		title.text = Upgrades.title_of(u)
		title.label_settings.font_color = Upgrades.color(u)
		(b.get_node("Words/Desc") as Label).text = Upgrades.card_text(u)
		_fit_card_words(b)
		(b.get_node("Icon") as BlessingIcon).show_for(u)
		var kind: String = Heroes.get_hero(u.hero).title.to_upper() if u.has("hero") else Heroes.shot_words(str(Upgrades.FAMILIES[u.family].name), Upgrades._hero_id()).to_upper()
		var kind_l := b.get_node("Kind") as Label
		kind_l.text = kind
		# (v480, review of 479 fix 1: the rarity gem in the corner covered the end of a long
		# family name, "BLOOD MOO": a long name gets smaller letters, clear of the gem)
		kind_l.label_settings.font_size = 16
		kind_l.position.x = 6
		kind_l.size.x = CARD_SIZE.x - 12
		# (v550, review of 539 fix 8: the gem still covered the N of "BLOOD MOON" on the
		# Blood Pact card; get_minimum_size() read the old size. Measure the words with the
		# font: a name wider than the space between the corners moves left of the gem and
		# shrinks until it fits there.)
		var kf: Font = kind_l.label_settings.font if kind_l.label_settings.font else ThemeDB.fallback_font
		var kw := kf.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + kind_l.label_settings.outline_size
		if kw > CARD_SIZE.x - 2.0 * 48.0:
			kind_l.position.x = 16   # (clear of the corner mark on the left)
			kind_l.size.x = CARD_SIZE.x - 62   # (centred between the corner mark and the gem)
			var ks := 14
			while ks > 11 and kf.get_string_size(kind, HORIZONTAL_ALIGNMENT_LEFT, -1, ks).x + kind_l.label_settings.outline_size > kind_l.size.x - 4.0:
				ks -= 1
			kind_l.label_settings.font_size = ks
		var rl := b.get_node("Rarity") as Label
		rl.visible = tags
		rl.text = str(rar.name)
		var col: Color = rar.color if tags else Color(0.62, 0.64, 0.7)
		var bright: bool = tags and u.rarity != "common"
		var syn := Upgrades.completes(u, taken) if tags else {}
		# Build 960: the missing half of a Final Form outshines a synergy; a first half says so quietly.
		var form := FinalForms.completes(u, taken) if tags else {}
		var half := FinalForms.half_of(u, taken) if tags and form.is_empty() and syn.is_empty() else {}
		if not form.is_empty():
			FinalForms.fetch(form.id)
			FormWarm.behind_cards(form.id)
		var kk := "hero" if u.has("hero") else str(u.family)
		var hero_col: Color = Heroes.get_hero(u.hero).get("ring", GOLD) if u.has("hero") else GOLD
		_paint_card(b, col, bright, not syn.is_empty() or not form.is_empty(), kk, hero_col)
		var rs := rl.get_minimum_size()
		rl.size = rs
		rl.position = Vector2((CARD_SIZE.x - rs.x) * 0.5, CARD_SIZE.y - 22 - rs.y)
		var combo := b.get_node("Combo") as Label
		combo.visible = not (syn.is_empty() and form.is_empty() and half.is_empty())
		_paint_combo(combo, not form.is_empty(), not half.is_empty())
		if not form.is_empty() or not half.is_empty():
			var f: Dictionary = form if not form.is_empty() else half
			var known := FinalForms.known(f.id)
			combo.text = ("★ FINAL FORM ★\n%s" % (str(f.title).to_upper() if known else "???")) if not form.is_empty() \
					else ("½ %s" % (str(f.title).to_upper() if known else "FINAL FORM"))
			combo.size = combo.get_minimum_size()
			combo.position = Vector2((CARD_SIZE.x - combo.size.x) * 0.5, 8 - combo.size.y)
			combo.pivot_offset = combo.size * 0.5
			if not form.is_empty():
				for part in form.parts:
					if part != u.id:
						partners[str(part)] = true
		elif combo.visible:
			# hung over the card's top edge, above the band; two lines if one is too wide
			# (759 review fix 5: "UNLOCKS OSSUARY" was jargon: it opens a combo card)
			# (hard-pass fix 2: one name for one thing: the gold card it opens is a SYNERGY
			# everywhere else, and "combo" was also the Records kill streak)
			combo.text = "★ OPENS SYNERGY: %s" % Upgrades.title_of(syn).to_upper()
			if combo.get_minimum_size().x > CARD_SIZE.x + 6:
				combo.text = "★ OPENS SYNERGY\n%s" % Upgrades.title_of(syn).to_upper()
			combo.size = combo.get_minimum_size()
			combo.position = Vector2((CARD_SIZE.x - combo.size.x) * 0.5, 8 - combo.size.y)
			combo.pivot_offset = combo.size * 0.5
			for part in syn.parts:
				if part != u.id:
					partners[str(part)] = true
		var shine := b.get_node("ShineClip/Shine") as Panel
		shine.visible = false
		var back := b.get_node("Back") as Control
		back.visible = true
		var face: Array[Node] = []
		var tier: int = 0 if not tags else int({"rare": 1, "epic": 2}.get(str(u.rarity), 0))
		for n in ["Band", "Kind", "Niche", "Icon", "Words", "Rarity", "Combo", "ShineClip", "Sheen", "Halo", "Frame", "Wash", "BurstClip", "Gem", "Paint"]:
			face.append(b.get_node(n))
		# (what shows once it's face up: set here, as a reroll mid-deal finds them hidden)
		var painted := bool(b.get_meta("painted", false))
		var face_vis: Array = [true, true, true, true, true, tags, combo.visible, true, true, true, not painted, tier > 0, tier == 2, tier > 0, painted]
		(b.get_node("Wash") as CanvasItem).modulate = Color(col.lightened(0.1), 0.55 if tier == 2 else 0.38)
		var burst := b.get_node("BurstClip/Burst") as RarityBurst
		burst.col = col
		burst.queue_redraw()
		var gem := b.get_node("Gem") as RarityGem
		gem.col = col
		gem.big = tier == 2
		gem.scale = Vector2.ONE * (1.25 if tier == 2 else 1.0)
		gem.queue_redraw()
		var fam_col := Upgrades.color(u)
		(b.get_node("Sheen") as CanvasItem).modulate = Color(fam_col, 0.55 if bright else 0.4)
		(b.get_node("Halo") as CanvasItem).modulate = Color(fam_col, 0.7 if bright else 0.5)
		for n in face:
			(n as CanvasItem).visible = false
		var aura := b.get_node("Aura") as Panel
		aura.visible = false
		aura.modulate.a = 1.0
		# Dealt face down from below, one after another, then each flips over with a tick that
		# climbs, a shimmer for a rare one and a gold flare for a synergy.
		b.position = Vector2(0, 300 + 40 * i)
		b.rotation = deg_to_rad(-7.0 + 7.0 * i)
		b.scale = Vector2(0.92, 0.92)
		b.modulate = Color(1, 1, 1, 0)
		var tw := b.create_tween()
		_cards_tweens.append(tw)
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_interval(0.04 + 0.1 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.08)
		tw.parallel().tween_property(b, "position", Vector2.ZERO, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "rotation", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "scale", Vector2.ONE, 0.24)
		tw.tween_interval(0.04 + 0.04 * (choices.size() - 1 - i))
		tw.tween_property(b, "scale:x", 0.0, 0.08).set_ease(Tween.EASE_IN)
		var idx := i
		tw.tween_callback(func():
			back.visible = false
			for k in face.size():
				(face[k] as CanvasItem).visible = face_vis[k]
			aura.visible = bright or (combo.visible and half.is_empty())
			Sfx.play("chest_tick", 0.7, 1.0 + 0.15 * idx))
		tw.tween_property(b, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _cards_ready[idx] = true)
		if bright or combo.visible:
			tw.tween_callback(Sfx.play.bind("shimmer", 0.5, 1.1 + 0.1 * i))
		if combo.visible:
			combo.scale = Vector2(0.2, 0.2)
			tw.tween_property(combo, "scale", Vector2(1.15, 1.15), 0.14).set_ease(Tween.EASE_OUT)
			tw.tween_property(combo, "scale", Vector2.ONE, 0.12)
		if combo.visible and half.is_empty():
			# the synergy's gold glow breathes while the cards are up
			var pulse := aura.create_tween().set_loops()
			pulse.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			pulse.tween_property(aura, "modulate:a", 0.45, 0.6).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(aura, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
			_cards_tweens.append(pulse)
		if tier == 2:
			# (v427) An epic lands with a burst: the card pops, the gem flashes, the rays spin up.
			tw.tween_callback(func():
				Sfx.play("shimmer", 0.75, 0.8)
				b.modulate = Color(1.6, 1.4, 1.8))
			tw.tween_property(b, "scale", Vector2(1.1, 1.1), 0.1).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(b, "modulate", Color.WHITE, 0.35)
			tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
			var spin := burst.create_tween().set_loops()
			spin.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			burst.rotation = 0.0
			spin.tween_property(burst, "rotation", TAU, 9.0).from(0.0)
			_cards_tweens.append(spin)
		if bright:
			# A glint sweeps across rare, epic and synergy cards as they land.
			tw.tween_callback(func():
				shine.visible = true
				shine.position.x = -90.0)
			tw.tween_property(shine, "position:x", CARD_SIZE.x + 60.0, 0.4).set_ease(Tween.EASE_IN_OUT)
	_glow_partners(partners)
	_reroll_button.visible = rerolls > 0
	_reroll_button.text = "Reroll (%d left)" % rerolls
	_cards_box.visible = true
	_cards_age = 0.0


## The sticker over a card: gold for a synergy, fire orange for the half that makes a Final
## Form, a quiet dark one with gold letters for a first half.
func _paint_combo(l: Label, form: bool, half: bool) -> void:
	var sb := l.get_theme_stylebox("normal") as StyleBoxFlat
	sb.bg_color = Color(1.0, 0.5, 0.12) if form else (Color(0.13, 0.08, 0.16) if half else GOLD)
	sb.border_color = Color(1.0, 0.92, 0.55) if form else (Color(GOLD, 0.8) if half else Color(1, 0.96, 0.75))
	sb.set_border_width_all(3 if form else 2)
	l.label_settings.font_color = GOLD if half else (Color.WHITE if form else INK)
	l.label_settings.outline_color = INK
	l.label_settings.outline_size = 5 if form else 0
	l.label_settings.font_size = 18 if form else 16


## The "YOUR BLESSINGS" row over the cards: one small badge per blessing held (a stacked one
## shows once with its count). Hidden before the first pick.
func _fill_have(taken: Dictionary) -> void:
	for c in _cards_have_row.get_children():
		_cards_have_row.remove_child(c)
		c.queue_free()
	for id in taken:
		var u := Upgrades.get_def(str(id))
		if u.is_empty():
			continue
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.custom_minimum_size = Vector2(40, 40)
		holder.set_meta("id", str(id))
		var ic := BlessingIcon.new()
		ic.small = true
		ic.show_for(u)
		ic.scale = Vector2(0.62, 0.62)
		holder.add_child(ic)
		if int(taken[id]) > 1:
			var n := label("x%d" % int(taken[id]), 13, Color.WHITE)
			n.position = Vector2(20, 22)
			n.size = Vector2(24, 18)
			holder.add_child(n)
		_cards_have_row.add_child(holder)
	_cards_have.visible = _cards_have_row.get_child_count() > 0
	_hug_have()


## Version 694 (12-critic review of 686, fix 2: "the YOUR BLESSINGS tray is a wide empty
## bar with two icons in it"): the tray is as wide as its badges, from the width of its words
## up to a full row.
func _hug_have() -> void:
	var n := _cards_have_row.get_child_count()
	_cards_have.custom_minimum_size.x = clampf(n * 42.0 + 22.0, 196.0, 440.0)


## A blessing card in its rarity colour: the frame and the thick lip under it, a band across
## the top, the lit niche behind the badge, the ribbon. `bright` (rare and up) gets a deeper
## tint and a glow; `synergy` (it completes one) a gold frame and a gold glow.
## Version 420 (review fix 10): the frame, face and band come from the blessing's kind (a
## Bone card is ivory on dark wood, a Shot card steel on navy, a Flame card ember on
## char, a hero's own card gold on that hero's colour); the rarity keeps the ribbon, the
## glow and the ring round the badge. (Every common card was the same grey box.)
const CARD_KINDS := {
	"bone": {"frame": Color(0.93, 0.86, 0.68), "face": Color(0.22, 0.16, 0.11)},
	"bolt": {"frame": Color(0.56, 0.74, 0.98), "face": Color(0.07, 0.11, 0.23)},
	"flame": {"frame": Color(1.0, 0.5, 0.16), "face": Color(0.26, 0.07, 0.04)},
	"frost": {"frame": Color(0.62, 0.93, 1.0), "face": Color(0.05, 0.15, 0.22)},
	"moon": {"frame": Color(1.0, 0.36, 0.32), "face": Color(0.22, 0.03, 0.06)},
	"yule": {"frame": Color(0.55, 1.0, 0.74), "face": Color(0.04, 0.17, 0.11)},
	"lantern": {"frame": Color(1.0, 0.68, 0.28), "face": Color(0.24, 0.045, 0.06)},
	"hero": {"frame": Color(1.0, 0.8, 0.3), "face": Color(0.14, 0.1, 0.2)},
}

## Jan 2 2027 (fix 6): where the painted banner's middle sits in each card picture (px from
## its top), so the kind's name lands on it.
const CARD_PAINT := {"bone": 56.0, "bolt": 100.0, "flame": 70.0, "frost": 56.0, "hero": 108.0,
	"moon": 108.0, "yule": 90.0, "lantern": 50.0}
static var _card_paints := {}

static func _card_paint(kind_key: String) -> Texture2D:
	if not CARD_PAINT.has(kind_key):
		return null
	if not _card_paints.has(kind_key):
		var path := "res://art/ui/cards/%s.webp" % kind_key
		_card_paints[kind_key] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _card_paints[kind_key]


func _paint_card(b: Button, col: Color, bright: bool, synergy := false, kind_key := "", hero_col := Color.WHITE) -> void:
	var look: Dictionary = CARD_KINDS.get(kind_key, {"frame": col, "face": Color(0.13, 0.1, 0.19)})
	var frame: Color = look.frame
	var face: Color = look.face
	if kind_key == "hero":
		face = face.lerp(hero_col.darkened(0.6), 0.45)
	face = face.lerp(col.darkened(0.5), 0.12 if bright else 0.0)
	var edge := GOLD if synergy else frame
	var orn := b.get_node_or_null("Frame") as KindFrame
	if orn:
		orn.kind = kind_key
		orn.col = frame
		orn.accent = hero_col
		orn.queue_redraw()
	var normal := StyleBoxFlat.new()
	normal.bg_color = face
	normal.border_color = edge
	normal.set_border_width_all(4)
	normal.border_width_bottom = 10   # the card's thick lip
	normal.set_corner_radius_all(18)
	normal.shadow_color = Color(0, 0, 0, 0.45)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 5)
	normal.anti_aliasing_size = 1.2
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = face.lightened(0.08)
	pressed.border_width_bottom = 5
	pressed.border_width_top = 9
	# Jan 2 2027 (fix 6): the painted frame, when the kind has one, takes the place of the
	# flat face, its border and the drawn ornaments (a synergy card keeps its gold glow).
	var paint := b.get_node_or_null("Paint") as NinePatchRect
	var tex := _card_paint(kind_key)
	b.set_meta("painted", tex != null)
	if paint:
		paint.visible = tex != null
	if tex != null and paint:
		var bc: float = CARD_PAINT[kind_key]
		var k := (CARD_SIZE.x + 10.0) / float(tex.get_width())
		var top := 23.0 - bc * k
		paint.texture = tex
		paint.scale = Vector2(k, k)
		paint.position = Vector2(-5.0, top)
		paint.size = Vector2(CARD_SIZE.x + 10.0, CARD_SIZE.y + 6.0 - top) / k
		paint.patch_margin_left = 64
		paint.patch_margin_right = 64
		paint.patch_margin_top = int(bc + 64.0)
		paint.patch_margin_bottom = 96
		paint.modulate = Color(1.12, 1.12, 1.12) if bright else Color.WHITE
		if kind_key == "hero":
			paint.self_modulate = Color.WHITE.lerp(hero_col.lightened(0.3), 0.18)
		else:
			paint.self_modulate = Color.WHITE
		for sb: StyleBoxFlat in [normal, pressed]:
			sb.bg_color = Color(face, 0.0)
			sb.set_border_width_all(0)
			sb.border_color = Color(edge, 0.0)
		if orn:
			orn.visible = false
	elif orn:
		orn.visible = true
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal.duplicate())
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color(GOLD if synergy else col, 0.35)
	glow.set_corner_radius_all(20)
	glow.shadow_color = Color(GOLD if synergy else col, 0.75 if synergy else 0.5)
	glow.shadow_size = 26 if synergy else 16
	(b.get_node("Aura") as Panel).add_theme_stylebox_override("panel", glow)
	var band := StyleBoxFlat.new()
	band.bg_color = Color(frame.darkened(0.08), 0.0 if tex != null else 1.0)
	band.corner_radius_top_left = 14
	band.corner_radius_top_right = 14
	(b.get_node("Band") as Panel).add_theme_stylebox_override("panel", band)
	var niche := StyleBoxFlat.new()
	niche.bg_color = Color(frame.lightened(0.2), 0.12)
	niche.set_corner_radius_all(68)
	niche.border_color = Color(col, 0.85 if bright else 0.45)   # (the rarity's ring)
	niche.set_border_width_all(3 if bright else 2)
	(b.get_node("Niche") as Panel).add_theme_stylebox_override("panel", niche)
	var r := b.get_node("Rarity") as Label
	(r.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = col


static var _sheen_tex: GradientTexture2D
static var _halo_tex: GradientTexture2D

static func _card_sheen_tex() -> GradientTexture2D:
	if _sheen_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.5))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_sheen_tex = GradientTexture2D.new()
		_sheen_tex.gradient = g
		_sheen_tex.fill_from = Vector2(0, 0)
		_sheen_tex.fill_to = Vector2(0, 1)
		_sheen_tex.width = 4
		_sheen_tex.height = 64
	return _sheen_tex


static func _card_halo_tex() -> GradientTexture2D:
	if _halo_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.6))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_halo_tex = GradientTexture2D.new()
		_halo_tex.gradient = g
		_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_halo_tex.fill_from = Vector2(0.5, 0.5)
		_halo_tex.fill_to = Vector2(1.0, 0.5)
		_halo_tex.width = 64
		_halo_tex.height = 64
	return _halo_tex


## The held blessings a card on offer would complete glow gold in YOUR BLESSINGS, so the
## pair reads at a glance.
func _glow_partners(partners: Dictionary) -> void:
	for h in _cards_have_row.get_children():
		if not partners.has(str(h.get_meta("id", ""))):
			continue
		var ring := Panel.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(GOLD, 0.0)
		sb.border_color = GOLD
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(20)
		sb.shadow_color = Color(GOLD, 0.6)
		sb.shadow_size = 8
		ring.add_theme_stylebox_override("panel", sb)
		ring.position = Vector2(-1, -1)
		ring.size = Vector2(42, 42)
		h.add_child(ring)
		h.move_child(ring, 0)
		var pulse := ring.create_tween().set_loops()
		pulse.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		pulse.tween_property(ring, "modulate:a", 0.35, 0.6).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(ring, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)


## A little gold tag for the top right corner of a title button.
func _badge_pill(text: String) -> Label:
	var l := label(text, 13, Color(0.12, 0.08, 0.02))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.label_settings.outline_size = 0
	var pill := StyleBoxFlat.new()
	pill.bg_color = GOLD
	pill.set_corner_radius_all(9)
	pill.content_margin_left = 8
	pill.content_margin_right = 8
	l.add_theme_stylebox_override("normal", pill)
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.offset_left = -104
	l.offset_right = 4
	l.offset_top = -10
	l.offset_bottom = 10
	# Version 226: a long tag ("12 NEW LOOKS") grows to the left, over its own button; it
	# grew to the right before and ran onto the next button.
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return l


## Version 279: the Early Access Deal's tag on a CRYPT PASS button: red with gold letters
## ("40% OFF · 13 DAYS LEFT"), filled in by _fill_deal_pill.
func _deal_pill() -> Label:
	var l := _badge_pill("")
	l.label_settings.font_color = Color(1.0, 0.92, 0.55)
	l.label_settings.font_size = 16
	var pill := (l.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
	pill.bg_color = Color(0.7, 0.08, 0.1)
	pill.border_color = GOLD
	pill.set_border_width_all(2)
	l.add_theme_stylebox_override("normal", pill)
	l.offset_left = -170
	l.offset_top = -16
	l.offset_bottom = 12
	l.visible = false
	return l


func _fill_deal_pill(l: Label) -> void:
	var d := Store.deal_now()
	l.visible = not d.is_empty()
	if d.is_empty():
		# Version 280: without a deal, the title's tag points at the Free Dive while it's there.
		if l == _title_pass_badge and Game.dive_ready():
			l.text = "1 FREE TRY"   # (build 979: "FLOOR 6 FREE" read as if floor 6 cost nothing)
			l.visible = true
		return
	var end := int(d.get("end_ms", 0))
	var left := ""
	if end > 0:
		var days := int((float(end) - Time.get_unix_time_from_system() * 1000.0) / 86400000.0)
		left = "  ·  ENDS TODAY" if days < 1 else ("  ·  1 DAY LEFT" if days == 1 else "  ·  %d DAYS LEFT" % days)
	l.text = "%d%% OFF%s" % [int(d.pct), left]


## Version 398 (visual review of 388, fix 10): the title wore six or seven tags at once
## ("77 DROPS", "TRY FLOOR 6 FREE", "+50% COINS", "139 NEW LOOKS", "NEW LOOKS", "HEROIC!"),
## so none of them read as the thing to do. Every tag says whether it has news (_tb), and
## only the two that matter most are shown (_trim_title_badges).
func _tb(l: Label, on: bool) -> void:
	l.set_meta("want", on)
	l.visible = on


## Build 983 (thirty new players: the book, the relics and the lantern wore tags of their own on
## top of these two, five or six in all): one tag in the whole room, on the thing worth a tap
## most; the next one shows when that is done. PLAY's own (Hard Mode on, today's bonus) is
## about PLAY and stays, once the home is all open.
const TITLE_TAGS := 1
var loud := ""   # the thing in the room itself that has it: "book", "relic", "hard", or none
func _trim_title_badges() -> void:
	if _title_play_badge == null or _title_modes_badge == null or _rewards_badge == null \
			or _title_armory_badge == null or _title_heroes_badge == null or _title_pass_badge == null:
		return
	var deal := not Store.deal_now().is_empty()
	var up := _title_armory_badge.text == "UPGRADE"
	var heroic := _title_play_badge.text in ["HARD MODE", "NEW: HARD MODE"]
	# Most important first: Heroic is switched on, a deal that ends, things to collect,
	# coins that can buy an upgrade, today's coin bonus, then the rest.
	var order: Array = []
	var cfg := Game._load_save()
	var fresh := str(HomeSteps.TAG.get(HomeSteps.step(cfg), "")) if HomeSteps.news(cfg) != "" and not Store.owned(cfg) else ""
	if fresh != "":   # (what has just opened at home comes before all)
		var nl: Label = {"rewards": _rewards_badge, "modes": _title_modes_badge, "pass": _title_pass_badge}[fresh]
		nl.text = "NEW!"
		nl.set_meta("want", true)
		order.append(nl)
	if deal:
		order.append(_title_pass_badge)
	order.append(_rewards_badge)
	# (Archero 2 review fix 3: the free Daily is the day's habit) today's Daily outranks the
	# Pass's one-time free floor-6 try (a Pass deal with an end still comes first)
	var daily_ready := _title_modes_badge.text in ["DAILY READY", "CHEST READY"]
	if daily_ready:
		order.append(_title_modes_badge)
	# (Version 400: the one-time free floor-6 try outranks the daily coin tag.)
	if Relics.has_news(cfg):
		order.append("relic")
	if FinalForms.has_news(cfg) and FinalForms.book_out(cfg):
		order.append("book")
	if _hard_news and _hard_open:
		order.append("hard")
	if not deal:
		order.append(_title_pass_badge)
	if up:
		order.append(_title_armory_badge)
	if not daily_ready:
		order.append(_title_modes_badge)
	order.append(_title_heroes_badge)
	if not up:
		order.append(_title_armory_badge)
	var shown := 0
	loud = ""
	var done := []
	for l in order:
		if l is String:
			if shown < TITLE_TAGS and tavern_on:
				loud = l
				shown += 1
			continue
		if l in done:
			continue
		done.append(l)
		l.visible = bool(l.get_meta("want", false)) and shown < TITLE_TAGS
		if l.visible:
			shown += 1
	_title_play_badge.visible = bool(_title_play_badge.get_meta("want", false)) and (heroic \
			or HomeSteps.news(cfg) == "" and (not _title_continue.visible or Game.unlock_stage(cfg) >= HomeSteps.ALL))   # (not on NEW RUN beside a new player's saved run)


## The tags again, after the thing in the room that wore one was looked at.
func retag() -> void:
	_trim_title_badges()


## The title's NEW LOOKS tag: shown while any hero has looks the Style screen hasn't shown.
func refresh_looks_badge() -> void:
	var cfg := Game._load_save()
	if HeroStyle.migrate_seen(cfg):
		Game.write_save(cfg)
	var n := HeroStyle.new_count_all(cfg)
	for pill: Label in [_title_heroes_badge, _end_heroes_badge]:
		pill.text = "%d NEW LOOKS" % n if n > 1 else "NEW LOOK"
	_tb(_title_heroes_badge, n > 0)
	_end_heroes_badge.visible = n > 0
	refresh_armory_badge()


## Version 150 (coins review, fix 1): a tester kept about 900 coins unspent while falling on
## floor 1 again and again. The ARMORY buttons wear a gold UPGRADE tag whenever something in
## the Armory or the Vault is affordable.
func refresh_armory_badge() -> void:
	var up := Game.armory_ready()
	# Version 152: with nothing to upgrade, the day's new Bazaar looks get the pill instead.
	var cfg := Game._load_save()
	var fresh := not up and Game.f1_clears(cfg) >= Game.NEWCOMER_CLEARS and Bazaar.unseen(cfg)
	for pill: Label in [_title_armory_badge, _end_armory_badge]:
		if pill:
			pill.visible = up or fresh
			pill.text = "UPGRADE" if up else "NEW LOOKS"
	if _title_armory_badge:
		_tb(_title_armory_badge, up or fresh)
	_trim_title_badges()
	if _bazaar_tab_badge:
		_bazaar_tab_badge.visible = Bazaar.unseen(cfg)


var _rewards_box: ColorRect
var _rewards_badge: Label
var _title_rewards_row: Control
var _rw_road: Button
var _rw_drops: Button
var _rw_feats: Button
var _rw_drops_sub: Label
var _rw_feats_sub: Label
var _rw_road_sub: Label


func _build_rewards() -> void:
	_rewards_box = overlay(Color(0.03, 0.02, 0.05, 1.0), "trophy")
	add_child(_rewards_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 30
	col.offset_right = -30
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	_rewards_box.add_child(col)
	col.add_child(label("REWARDS", 46, GOLD))
	col.add_child(label("Everything you've earned, all free.", 19, Color(0.8, 0.78, 0.85)))
	# Version 408 (re-review of v400, fix 8: "the hub is five stacked buttons"): four picture
	# tiles, two by two, each showing the prize it leads to: the Today Chest's coins, the next
	# Bone Road prize, a Bone Drop, the next Feat's look. Records and leaderboards stay rows.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)
	_rw_today = _reward_tile(grid, "today", "TODAY'S GOALS", Color(0.05, 0.24, 0.11, 0.97), Color(0.5, 1.0, 0.65))
	_rw_today.pressed.connect(func(): show_today(true))
	_rw_road = _reward_tile(grid, "road", "BONE ROAD", Color(0.36, 0.22, 0.04, 0.97), GOLD)
	_rw_road.pressed.connect(func(): road_pressed.emit())
	_rw_drops = _reward_tile(grid, "drops", "BONE DROPS", Color(0.24, 0.1, 0.3, 0.97), Color(0.9, 0.7, 1.0))
	_rw_drops.pressed.connect(func(): drops_pressed.emit())
	_rw_feats = _reward_tile(grid, "feats", "FEATS", Color(0.04, 0.17, 0.24, 0.97), Color(0.5, 0.95, 1.0))
	_rw_feats.pressed.connect(func(): feats_pressed.emit())
	_rw_today_sub = _rw_tiles.today.s
	_rw_road_sub = _rw_tiles.road.s
	_rw_drops_sub = _rw_tiles.drops.s
	_rw_feats_sub = even(_rw_tiles.feats.s)   # (v693: "...dodges by / floor 3" split evenly)
	_tile_pic("today", LookShots.prize_rect("goals", 120))
	_tile_pic("drops", LookShots.prize_rect("drop", 124))
	var rec := button("RECORDS", 24)
	rec.pressed.connect(func(): records_pressed.emit())
	col.add_child(_reward_row(rec, "Best runs, bosses beaten and totals"))
	# Version 137: the leaderboards (only once Google Play Games is set up on this phone).
	var lb := button("LEADERBOARDS", 24, Color(0.05, 0.2, 0.1, 0.97), Color(0.5, 1.0, 0.65))
	lb.pressed.connect(func():
		Sfx.play("click")
		show_leaders("best"))
	_rw_leaders = _reward_row(lb, "Daily Crypt, Weekly Crypt and best runs")
	_rw_leaders.visible = false
	col.add_child(_rw_leaders)
	# The same blue BACK as the Feats, Mastery and Armory screens (version 119: it was grey).
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var close := button("BACK", 26)
	close.pressed.connect(func(): show_rewards(false))
	_rw_close = close
	_frame(_rewards_box, col, close)
	_rewards_box.visible = false


## Version 122: one screen frame for the menus. The title sits at the top (44 px gold
## capitals), the list starts under it, and BACK is always the same 180 x 72 button,
## 24 px from the bottom-left corner (it used to be in four different places).
const FRAME_TOP := 40.0
const FRAME_BOTTOM := 112.0

var _framed: Array = []   # [col, back] of each framed screen, moved clear of a notch

func _frame(box: Control, col: VBoxContainer, back: Button) -> void:
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.offset_top = FRAME_TOP
	col.offset_bottom = -FRAME_BOTTOM
	_framed.append([col, back])
	var title := col.get_child(0) as Label
	if title:
		title.text = title.text.to_upper()
		title.label_settings.font_size = 44
	box.add_child(back_corner(back))


## `back` in the bottom-left corner of a full-screen box.
## Version 227 (the "look harder" sweep): every scrolling list sits in the same dark window
## as the Armory, so the list has a clear edge and BACK never seems to cut a card in half.
## The window fades at an edge only while there is more to see past it. Returns the frame
## to add in place of the scroll; the scroll's own content is added to it as before.
static func scroll_window(scroll: ScrollContainer, well := SHOP_WELL) -> Control:
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := Panel.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = well
	sb.border_color = Color(0.24, 0.18, 0.26)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	bg.add_theme_stylebox_override("panel", sb)
	frame.add_child(full(bg))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_FILL
	full(scroll)
	scroll.offset_left = 8
	scroll.offset_top = 8
	scroll.offset_right = -8
	scroll.offset_bottom = -8
	frame.add_child(scroll)
	var fades: Array[Control] = []
	for top: bool in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(well, 1.0) if top else Color(well, 0.0))
		g.set_color(1, Color(well, 0.0) if top else Color(well, 1.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 4
		gt.height = 32
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		var fade := TextureRect.new()
		fade.texture = gt
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.anchor_right = 1.0
		fade.anchor_top = 0.0 if top else 1.0
		fade.anchor_bottom = fade.anchor_top
		fade.offset_left = 4
		fade.offset_right = -4
		fade.offset_top = 4.0 if top else -40.0
		fade.offset_bottom = 40.0 if top else -4.0
		fade.visible = false
		frame.add_child(fade)
		fades.append(fade)
	var bar := scroll.get_v_scroll_bar()
	var show_fades := func() -> void:
		fades[0].visible = bar.value > 2.0
		fades[1].visible = bar.value + bar.page < bar.max_value - 2.0
	bar.value_changed.connect(func(_v: float): show_fades.call())
	bar.changed.connect(show_fades)
	return frame


static func back_corner(back: Button) -> Button:
	back.custom_minimum_size = Vector2(180, 72)
	back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	back.offset_left = 24
	back.offset_right = 204
	back.offset_top = -96
	back.offset_bottom = -24
	return back


## Version 408: one REWARDS tile: a picture of its prize over a word and a status line.
var _rw_tiles := {}

func _reward_tile(grid: GridContainer, key: String, title: String, bg: Color, fg: Color) -> Button:
	var b := button("", 22, bg, Color(fg, 0.75))
	b.custom_minimum_size = Vector2(232, 262)
	grid.add_child(b)
	# BUILD 2026-12-20t (Jesse: "Improve anything and everything that looks cheesy"): the tiles
	# were flat slabs of colour; each prize stands in a niche of the crypt now, lit in its own
	# colour (RevealStage, as when a new Relic is shown).
	var niche := RevealStage.new(13.0)
	full(niche)
	niche.offset_left = 3
	niche.offset_right = -3
	niche.offset_top = 3
	niche.offset_bottom = -7
	niche.col = fg
	niche.rise = 0.5
	niche.resized.connect(func(): niche.place(Vector2(niche.size.x * 0.5, niche.size.y * 0.36), niche.size.x * 0.46))
	b.add_child(niche)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_BEGIN   # (every tile's name on the same line)
	v.add_theme_constant_override("separation", 2)
	full(v)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 6
	v.offset_bottom = -8
	b.add_child(v)
	# (Version 421: room above the picture on a tall phone, the same in every tile, so the
	# names still line up)
	var top_pad := Control.new()
	top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top_pad)
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(0, 128)
	v.add_child(holder)
	var t := label(title, 24, fg)
	chunky(t.label_settings)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	var sub := label("", 16, Color(0.9, 0.88, 0.94))
	sub.custom_minimum_size = Vector2(200, 0)
	v.add_child(sub)
	# Version 421 (re-review of v420): how far along each one is, as a bar (pips for
	# Today's goals) in the tile's colour.
	var bar := TileBar.new()
	bar.col = fg
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bar)
	_rw_tiles[key] = {"b": b, "t": t, "s": sub, "pic": holder, "pad": top_pad, "bar": bar}
	if key == "drops":
		# Drops waiting: an orange OPEN button on the tile, so it reads as the thing to tap.
		var go := label("OPEN", 20, Color.WHITE)
		chunky(go.label_settings)
		go.autowrap_mode = TextServer.AUTOWRAP_OFF
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.98, 0.55, 0.12)
		sb.border_color = Color(1.0, 0.85, 0.4)
		sb.set_border_width_all(2)
		sb.border_width_bottom = 5
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 2
		sb.content_margin_bottom = 4
		go.add_theme_stylebox_override("normal", sb)
		# (v421: hung on the tile's top right corner like a sticker: under the words it ran
		# over the tile's bottom edge)
		go.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		go.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		go.offset_right = 6
		go.offset_top = -8
		go.rotation = deg_to_rad(6)
		go.visible = false
		b.add_child(go)
		_rw_tiles[key]["go"] = go
	return b


## The tile's picture (replacing the one before).
func _tile_pic(key: String, pic: Control) -> void:
	var holder: Control = _rw_tiles[key].pic
	for c in holder.get_children():
		c.queue_free()
	holder.add_child(pic)


## Version 363: a prize's picture over a REWARDS button's left end, sticking out of it.
func _reward_pic(b: Control, kind: String) -> void:
	var pic := LookShots.prize_rect(kind, 84)
	pic.position = Vector2(-34, -6)
	pic.size = Vector2(84, 84)
	b.add_child(pic)


## One REWARDS row: the 420 x 78 button and a small status line under it.
func _reward_row(b: Control, sub: Variant) -> Control:
	b.custom_minimum_size = Vector2(420, 78)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	v.add_child(b)
	var l := label(str(sub) if sub != null else "", 17, Color(0.78, 0.75, 0.84))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(l)
	return v


func show_rewards(v: bool) -> void:
	if v:
		Sfx.play("click")
		Game.home_seen(HomeSteps.ROAD)
		refresh_rewards()
		_fit_rewards_tall()
	_rewards_box.visible = v
	if v:
		explain_once("rewards", _rewards_box, _rw_close)
	_rw_leaders.visible = Leaders.available()


## Version 419 (re-review of v410, fix 9: "tall phones show a 500 px gap on Rewards"): on a
## phone taller than 16:9 the four tiles and their pictures grow into the extra height,
## instead of leaving it empty under RECORDS.
func _fit_rewards_tall() -> void:
	var vs := get_viewport().get_visible_rect().size
	var extra := clampf(vs.y - 960.0, 0.0, 400.0)
	var k := 1.0 + extra / 700.0
	# Version 692 (12-critic review of 686, fix 2, critic K: "Rewards stays one centred column
	# on wide phones, with empty bands at the sides"): on a wide phone the four tiles fill the
	# width, and each picture grows with its tile as far as the height allows.
	var tw := 232.0
	var grow := 0.0
	if vs.x >= vs.y * WIDE_ASPECT:
		tw = clampf((vs.x - 60.0 - 14.0) * 0.5, 232.0, 360.0)
		grow = clampf((tw - 232.0) * 0.32, 0.0, 44.0)
		k = maxf(k, (128.0 + grow) / 128.0)
	for key: String in _rw_tiles:
		var tile: Dictionary = _rw_tiles[key]
		(tile.b as Control).custom_minimum_size.x = tw
		(tile.s as Control).custom_minimum_size.x = tw - 32.0
		(tile.b as Control).custom_minimum_size.y = 262.0 + extra * 0.42 + grow
		(tile.pad as Control).custom_minimum_size.y = extra * 0.26
		var holder := tile.pic as Control
		holder.custom_minimum_size.y = 128.0 * k
		for c in holder.get_children():
			var pic := c as Control
			if pic == null:
				continue
			if not pic.has_meta("base"):
				pic.set_meta("base", pic.custom_minimum_size)
			pic.custom_minimum_size = (pic.get_meta("base") as Vector2) * k


func rewards_visible() -> bool:
	return _rewards_box.visible


## The REWARDS screen's rows and the title button's badge ("CLAIM", "2 DROPS", "NEW").
func refresh_rewards() -> void:
	var cfg := Game._load_save()
	var ni := BoneRoad.next_index(cfg)
	# (v408: the road's tile shows the prize at its next step)
	# (v436, re-review of v428 fix 9: the Bone Road's tile is its heap of bones, not the
	# same coins as every other reward; the next prize is on the road itself)
	var road_kind := "bones"
	if str(_rw_tiles.road.get("kind", "")) != road_kind:
		_rw_tiles.road.kind = road_kind
		_tile_pic("road", LookShots.prize_rect(road_kind, 120))
	_rw_tiles.road.t.text = "CLAIM!" if BoneRoad.ready_count(cfg) > 0 else "BONE ROAD"
	var n := Drops.waiting(cfg)
	_rw_tiles.drops.t.text = "BONE DROPS"
	_rw_tiles.drops.go.text = "OPEN %d" % n
	_rw_tiles.drops.go.visible = n > 0
	_rw_drops.disabled = n <= 0
	var fnew := bool(cfg.get_value(Feats.SECTION, "new", false))
	_rw_tiles.feats.t.text = "FEATS %d/%d" % [Feats.count(cfg), Feats.LIST.size()]
	# (the Feats tile shows the look the next Feat still to do wins, on the chosen hero)
	var next_feat := {}
	for f: Dictionary in Feats.LIST:
		if not Feats.done(cfg, str(f.id)):
			next_feat = f
			break
	var fkey := str(next_feat.get("look", [])) + Heroes.selected(cfg)
	if str(_rw_tiles.feats.get("key", "")) != fkey:
		_rw_tiles.feats.key = fkey
		var fp := TextureRect.new()
		fp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fp.material = HeroStage._see_through()
		# (the look picture has room round the hero: drawn bigger than its box, so the hero
		# stands as big as the other tiles' prizes)
		var fbox := Control.new()
		fbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fbox.custom_minimum_size = Vector2(128, 128)
		# (v421: anchored to its box so it grows with it on a tall phone, and no higher than
		# the box: the hero's head stuck out over the tile's top edge)
		fp.set_anchors_preset(Control.PRESET_FULL_RECT)
		fp.offset_left = -22
		fp.offset_right = 22
		fp.offset_top = 0
		fp.offset_bottom = 30
		fbox.add_child(fp)
		_tile_pic("feats", fbox)
		if not next_feat.is_empty():
			var lk: Array = next_feat.look
			LookShots.want(Heroes.selected(cfg), str(lk[0]), str(lk[1]), func(t: Texture2D) -> void:
				if is_instance_valid(fp):
					fp.texture = t)
		else:
			_tile_pic("feats", LookShots.prize_rect("feats", 120))   # (all done: the cup)
	var ready := BoneRoad.ready_count(cfg)
	if ready > 0:
		_rw_road_sub.text = "%d prize%s ready" % [ready, "" if ready == 1 else "s"]
	else:
		_rw_road_sub.text = "%s / %s bones" % [thousands(BoneRoad.bones(cfg)), thousands(int(BoneRoad.step(ni).at))]
	var road_bar := _rw_tiles.road.bar as TileBar
	road_bar.set_ratio(1.0 if ready > 0 else BoneRoad.progress(cfg))
	(_rw_tiles.feats.bar as TileBar).set_ratio(float(Feats.count(cfg)) / maxf(1.0, float(Feats.LIST.size())))
	(_rw_tiles.drops.bar as TileBar).set_ratio(1.0 if n > 0 else clampf(float(Drops.dry(cfg)) / float(Drops.PITY), 0.0, 1.0))
	(_rw_tiles.today.bar as TileBar).set_pips(Today.done_count(cfg), Today.COUNT)
	var pity := Drops.pity_text(cfg)
	_rw_drops_sub.text = (pity if pity != "" else "%d waiting" % n) if n > 0 else "Win runs to earn more"
	# (v693, review of 686 fix 2: "Quick Feet wins this" named a Feat nobody knows; the tile
	# says what to do for the look in its picture)
	_rw_feats_sub.text = ("NEW look won!" if fnew else (no_widow("Next: " + str(next_feat.get("short", next_feat.get("name", "")))) if not next_feat.is_empty() else "All done"))
	var tdone := Today.done_count(cfg)
	var chest := Today.chest_ready(cfg)
	# (Archero 2 review repairs: once the chest is open the tile says so plainly, so nobody
	# feels they must keep playing for the day.)
	_rw_tiles.today.t.text = "OPEN CHEST!" if chest else ("DONE TODAY" if Today.chest_open(cfg) else "TODAY %d/%d" % [tdone, Today.COUNT])
	_rw_today_sub.text = ("%d coins and a Bone Drop" % Today.CHEST_COINS) if chest else \
		(("New goals once you're online" if TrustClock.held() else "New goals in %s" % _clock_text(Curses.seconds_left())) if Today.chest_open(cfg) else \
		"+%d coins each goal" % Today.GOAL_COINS)
	var badge := ""
	if chest:
		badge = "CHEST!"
	elif BoneRoad.ready_count(cfg) > 0:
		badge = "CLAIM"
	elif n > 0:
		badge = "%d DROP%s" % [n, "" if n == 1 else "S"]
	elif fnew:
		badge = "NEW"
	elif tdone < Today.COUNT and not Game.first_run_pending():
		badge = "TODAY %d/%d" % [tdone, Today.COUNT]   # version 311: a reason to look in each day
	_rewards_badge.text = badge
	_tb(_rewards_badge, badge != "")
	_trim_title_badges()


func show_title(v: bool, best := "", coins := 0) -> void:
	if v:
		_callout_queue.clear()   # v216: old words never show over the next screen
	_title_box.visible = v
	var locked := Game.first_run_pending()
	var has_pass := Store.owned()
	# Version 166 (Tweaks report #10): the save is read once here, not five times.
	var tcfg := Game._load_save()
	# Version 170 (teaching review, change 4): one thing opens at a time after the tutorial.
	var stage := Game.unlock_stage(tcfg)
	if v:
		print("[title] open stage %d, note '%s'" % [stage, Game.unlock_note(tcfg)])
	_shop_open = stage >= 1
	_title_shop_row.visible = _shop_open
	# Version 218 (review 4): the Pass shows from the second run (it hid until the fourth),
	# and a Pass owner always reaches the Daily Crypt and Curses they bought (MODES).
	_title_pass_row.visible = (stage >= HomeSteps.PASS or int(tcfg.get_value("stats", "best_floor", 0)) >= Store.FREE_FLOORS) and not has_pass
	_fill_deal_pill(_title_pass_badge)
	_tb(_title_pass_badge, _title_pass_badge.visible)
	_title_modes_row.visible = stage >= HomeSteps.MODES or has_pass
	_title_records.visible = stage >= HomeSteps.ROAD
	_corners_on = stage >= HomeSteps.CORNERS
	# (v623: four in the row narrower, three or fewer as before)
	var low := 0
	for b: Button in _title_lowrow:
		if b.visible:
			low += 1
	for b: Button in _title_lowrow:
		b.custom_minimum_size.x = 118.0 if low >= 4 else 152.0
		b.add_theme_font_size_override("font_size", 19 if low >= 4 else 21)
	_place_title_buttons()
	_title_road.visible = stage >= HomeSteps.ROAD
	if v:
		var cfg := tcfg
		set_drops(0 if locked else Drops.waiting(cfg))
		refresh_rewards()
		var ni := BoneRoad.next_index(cfg)
		_title_road.set_road(BoneRoad.bones(cfg), int(BoneRoad.step(ni).at),
				BoneRoad.progress(cfg), BoneRoad.ready_count(cfg))
	refresh_title_daily()
	_modes_news(tcfg)
	refresh_looks_badge()
	_title_lock.visible = locked
	if not v:
		show_modes(false)
		show_records(false)
		_rewards_box.visible = false
		_road.visible = false
		_event.visible = false
		_splash.visible = false
		if not _end_box.visible:
			_drops.visible = false
	_title_free.visible = not has_pass and stage >= HomeSteps.PASS   # not before the Pass row shows (version 170)
	refresh_event_banner()
	if _title_event.visible:
		_title_free.visible = false   # (the banner takes its line; the Pass screen still says it)
	_title_best.text = best
	_title_coins.text = Hud.thousands(coins)
	var where := Game.continue_text()
	_title_continue.visible = where != "" and not locked
	# On short screens a saved run's CONTINUE button leaves room for one gold line only.
	var goal := Game.title_goal() if v else ""
	# Version 342: today's first-run bonus is a tag on PLAY, not a line over the hero.
	var heroic := v and not locked and Curses.chosen(tcfg, has_pass).has("heroic")
	var day_tag := v and not locked and not heroic and Game.day_bonus_ready()
	if day_tag:
		var keep := []
		for line in goal.split("\n"):
			if not line.begins_with("Today's first run"):
				keep.append(line)
		goal = "\n".join(keep)
	var view := get_viewport().get_visible_rect().size
	if _title_continue.visible and view.y < view.x * 1.9:
		goal = goal.get_slice("\n", 0).trim_suffix(",")
	if _note_until > 0.0:
		_note_keep = goal   # (a tavern note is up: its line comes back when it ends)
	else:
		_title_goal.text = goal
		_title_goal.visible = goal != ""
	# Short screens: the how-to line makes room for the Bone Road row, so the hero shows.
	var tight := view.y < view.x * 1.9 and _title_rewards_row.visible
	# Version 463 (review of 456, fix 4): not on a wide screen, where it ran across the King's
	# crown (the first room says it again as the run starts).
	_title_hint.visible = locked and not tight and view.x < view.y * 0.68   # the lobby keeps words few once the tutorial is done
	_title_hint.text = "Drag to move. Lift to %s." % Heroes.verb((Upgrades._hero_id() if Upgrades._hero_id() != "" else Heroes.selected(Game._load_save())) if _title_hint.visible else "rogue")
	# Version 342: the records line is in REWARDS > Records; the lobby keeps it off the hero.
	_title_best.visible = not tight and locked and best != ""
	# Version 342: with the event's strip above the logo, the gap only clears the top bar.
	# Version 520: 28, not 8, with the strip, so it clears the build line under the coins.
	# Version 623: the event is in the top row and the build line in Settings, so the logo
	# sits just under the top row, and the hero has the room.
	_title_gap.custom_minimum_size.y = 2.0   # (19z: the coins' plate is 12 taller)
	_continue_words(where)
	_title_spacer.visible = not _title_continue.visible
	_title_play.text = "NEW RUN" if _title_continue.visible else "PLAY"
	_title_play.visible = not _title_continue.visible or stage > HomeSteps.DOORS   # (build 983: the first visit home has one way down)
	# Version 309: the start-floor button under PLAY. With a saved run's CONTINUE there is no
	# room for it (the hero would be hidden), so NEW RUN names the floor instead.
	var start_line := Game.start_text() if v and not locked else ""
	var show_start := start_line != "" and not _title_continue.visible
	_title_start.text = "CHANGE\nFLOOR"
	_title_start.visible = show_start
	_title_play_floor.text = "FLOOR %d" % Game.chosen_start(tcfg) if show_start else ""
	_title_play_floor.visible = show_start
	# Version 310: QUICK PLAY from the second run, also beside a saved run's CONTINUE.
	_title_quick.visible = v and not locked and Game.quick_open(tcfg)
	# (v623: on PLAY's two sides; an empty place keeps PLAY in the middle)
	var sides := show_start or _title_quick.visible
	_title_lpad.visible = sides and not _title_quick.visible
	_title_rpad.visible = sides and not show_start
	_title_play.custom_minimum_size.x = 272.0 if sides else 300.0
	if sides:
		_title_spacer.visible = false
	if start_line != "" and _title_continue.visible and Game.chosen_start(tcfg) > 1:
		_title_play.text = "NEW RUN: FLOOR %d" % Game.chosen_start(tcfg)
	var heroic_new := v and not locked and Game.heroic_new()
	_title_heroic.visible = v and not locked and Curses.unlocked("heroic", tcfg) and _title_play.text.length() <= 8
	_title_heroic.lit = heroic
	_hard_open = v and not locked and Curses.unlocked("heroic", tcfg)
	_hard_on = heroic
	_hard_news = heroic_new
	_title_play_badge.text = "HARD MODE" if heroic else ("NEW: HARD MODE" if heroic_new and _title_heroic.visible and not tavern_on else "+%d%% COINS" % roundi(Game.DAY_BONUS * 100))
	_tb(_title_play_badge, heroic or day_tag or (heroic_new and not tavern_on))
	_trim_title_badges()
	_title_play.add_theme_font_size_override("font_size", (26 if _title_play.text.length() > 8 else 32) if _title_continue.visible else (32 if show_start else 38))
	# (round-2 review) with the floor under it, PLAY's word sits a little higher
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := _title_play.get_theme_stylebox(st) as PlateBox
		if sb:
			sb.second_line(22.0 if show_start else 0.0)
	_tavern_layout()


func title_visible() -> bool:
	return _title_box.visible


## Version 309: TRY AGAIN names the floor it starts on when that isn't floor 1.
func set_retry_floor(f: int) -> void:
	if _end_retry == null:
		return
	_end_retry.text = "TRY AGAIN" if f <= 1 else "TRY AGAIN: FLOOR %d" % f
	_end_retry.add_theme_font_size_override("font_size", 32 if f <= 1 else 27)


## (round-2 Archero 2 review fix 3) the retry button's own words (SECOND TRY).
func set_retry_text(t: String) -> void:
	if _end_retry:
		_end_retry.text = t


## Version 279: true while another screen (or the splash) covers the title.
func title_covered() -> bool:
	return not _title_box.get_child(0).visible


## v623: the event's chip in the title's top row: from beside REWARDS (or the gear) to the coins.
func _place_title_chip() -> void:
	if _title_event == null or not _title_event.visible or not _title_box.visible:
		return
	var left := float(_safe.get_theme_constant("margin_left"))
	var top := float(_safe.get_theme_constant("margin_top"))
	var x := (_title_records.position.x + _title_records.size.x + 8.0) if _title_records.visible else 96.0 + left
	var right := get_viewport().get_visible_rect().size.x - 20.0
	# (19zs, five critics on build 934: "Frostfall covers the coin counter's end") to the edge of
	# the coins' plate, not of the coin in it
	var plate := (_title_coins.get_parent() as Control).get_parent() as Control
	if plate != null and plate.size.x > 0.0:
		right = minf(right, plate.global_position.x - 8.0)
	# (745 review fix 3: on a wide phone the chip ran the whole top bar, its words small in an
	# empty pill with SOON far off at the end; it stops at 340 wide, centred in its room)
	# (19zs: 340 was still "mostly empty blue")
	var w := clampf(right - x, 96.0, 240.0)
	_title_event.position = Vector2(x + maxf(0.0, (right - x - w) * 0.5), 20 + top)
	_title_event.custom_minimum_size.x = w
	_title_event.size = Vector2(w, 66)


## MODES' badge: today's Daily first when its tile is not on the lobby; the one-time news of
## Heroic and the Race shows once it is played.
## (Archero 2 review fix 3: the free Daily is the day's habit)
## (round-2 review fix 3) the Daily has its own tile on the lobby now, so MODES only tells news
func _modes_news(tcfg: ConfigFile) -> void:
	var race_new := Race.unlocked(tcfg) and Race.stat(tcfg, "races") == 0
	var daily_left := Curses.official_open(tcfg) and not _title_daily.visible
	var chest_left := not _title_daily.visible and WeekChest.reveal_waiting(tcfg)   # (first, as on the tile)
	_title_modes_badge.text = "CHEST READY" if chest_left else ("DAILY READY" if daily_left else ("NEW: RACE" if race_new else "DAILY READY"))
	_tb(_title_modes_badge, race_new or daily_left or chest_left)   # (Heroic's news is on PLAY, by its switch)


## Bone Tavern (Dec 21 2026): where the trophy wall is on screen (game.gd, each frame; empty
## without the tavern). On a narrow phone the Daily tile stood over four plaques, so there it
## steps aside and MODES says DAILY READY instead.
var title_wall := Rect2()
var _daily_off_wall := false


## (round-2 review fix 3) the Daily tile: at the screen's left edge, under the words at the top.
func _place_title_daily() -> void:
	if _title_daily == null or not _title_box.visible:
		return
	var left := float(_safe.get_theme_constant("margin_left"))
	var parent_y := (_title_daily.get_parent() as Control).get_global_rect().position.y
	_title_daily.position = Vector2(16.0 + left, _title_top.get_global_rect().end.y + 6.0 - parent_y)
	var tile := Rect2(Vector2(16.0 + left, _title_top.get_global_rect().end.y + 6.0), Vector2(_title_daily.size.x, maxf(_title_daily.size.y, 100.0)))
	# (a wide screen's logo filled the top of the tavern, over the top row of trophies: there
	# it is smaller, so the camera need not step far back)
	var vp := get_viewport().get_visible_rect().size
	# (Dec 21, five critics on 19w: "the logo takes a tenth of the screen on every visit and
	# hides the window and banners": in the tavern it is smaller on every phone too)
	var lk := lerpf(0.8, 0.56, clampf((vp.x / vp.y - 0.45) / 0.35, 0.0, 1.0)) if tavern_on else 1.0
	var want := Hud.logo_size() * lk
	if _title_logo.custom_minimum_size.distance_to(want) > 0.5:
		_title_logo.custom_minimum_size = want
	# (19zl, 3 of 5 critics: in the tavern the tile hid the wall and its PLAY tag stood against
	# the crypt's PLAY: the MODES board carries the Daily there, DAILY READY or CHEST READY)
	var off := tavern_on or (title_wall.has_area() and tile.intersects(title_wall.grow(8.0)))   # (19z: a margin, it touched the King)
	if off != _daily_off_wall:
		_daily_off_wall = off
		refresh_title_daily()
		_modes_news(Game._load_save())
		_trim_title_badges()


## The Daily tile's day, week and tag: PLAY while today's Official run waits (or its second
## try), OPEN! while a full Week Chest waits, DONE after. Shown once the Daily is open (MODES).
func refresh_title_daily() -> void:
	if _title_daily == null:
		return
	var cfg := Game._load_save()
	var on := not Game.first_run_pending() and (Game.unlock_stage(cfg) >= HomeSteps.MODES or Store.owned())
	_title_daily.visible = on and not _daily_off_wall
	if not on:
		return
	var state := "chest" if WeekChest.reveal_waiting(cfg) else ("ready" if Curses.official_open(cfg) else "done")
	_title_daily.show_day(str(Curses.theme().name), WeekChest.days(cfg), WeekChest.today_index(), WeekChest.count(cfg),
		WeekChest.opened(cfg), state)
	_title_daily_tag.text = {"chest": "OPEN!", "ready": "PLAY", "done": "DONE"}[state]
	var pill := _title_daily_tag.get_theme_stylebox("normal") as StyleBoxFlat
	pill.bg_color = Color(0.55, 0.52, 0.6) if state == "done" else GOLD


## v597: the dark band over the title's NEXT and name lines, as tall as they are and a fade
## more above and below; hidden when neither shows.
func _place_title_band() -> void:
	if _title_band == null:
		return
	if walking():
		_title_band.visible = false
		return
	var r := Rect2()
	var any := false
	if _title_box.visible:
		for l: Label in [_title_goal, _title_hero]:
			if l.is_visible_in_tree() and l.text != "":
				var g := l.get_global_rect()
				r = g if not any else r.merge(g)
				any = true
	_title_band.visible = any
	if any:
		var pad := maxf(r.size.y * 0.75, 28.0)
		var top := r.position.y - pad
		var parent_y := (_title_band.get_parent() as Control).get_global_rect().position.y
		var vw := get_viewport().get_visible_rect().size.x
		var wide := minf(vw, 580.0) if tavern_on else vw
		_title_band.position = Vector2((vw - wide) * 0.5, top - parent_y)
		_title_band.size = Vector2(wide, r.size.y + pad * 2.0)
		(_title_band.material as ShaderMaterial).set_shader_parameter("side", 0.18 if tavern_on else 0.0)


## The free space on the title screen between the words at the top and the buttons at the
## bottom, where the lobby camera puts the hero (in the viewport's pixels).
func title_hero_space() -> Rect2:
	var top := _title_top.get_global_rect().end.y + 10.0
	var bottom := _title_bottom.get_global_rect().position.y - 4.0
	var w := get_viewport().get_visible_rect().size.x
	return Rect2(0, top, w, maxf(bottom - top, 1.0))


func set_coins(n: int) -> void:
	_coin_target = n
	_coin_label.text = Hud.short_count(n - _coins_flying)
	_title_coins.text = Hud.thousands(n)


var _coin_target := 0
var _coins_flying := 0
var _flights := 0
const MAX_FLIGHTS := 14


## A coin picked up in the room flies up to the coin counter, and the counter ticks up and
## bounces when it lands. Call before the coins are added (Game.add_coins).
## `held`: coins already kept off the counter by hold_coins (the boss's chest, v688).
func fly_coin(world_pos: Vector3, value: int, held := false) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not visible or _flights >= MAX_FLIGHTS or cam.is_position_behind(world_pos):
		if held:
			_coins_flying = maxi(0, _coins_flying - value)
			_coin_label.text = Hud.short_count(_coin_target - _coins_flying)
		return
	var from := cam.unproject_position(world_pos)
	var to: Vector2 = (_coin_label.get_parent() as Control).get_global_rect().position + Vector2(11, 14)
	var dot := Control.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.size = Vector2(32, 32)
	dot.pivot_offset = dot.size * 0.5
	dot.draw.connect(func(): draw_coin(dot, dot.size * 0.5, 15.0))
	add_child(dot)
	dot.position = from - dot.size * 0.5
	_flights += 1
	if not held:
		_coins_flying += value
	# Up and to the side first, then a swoop into the counter.
	var mid := from.lerp(to, 0.35) + Vector2(randf_range(-60.0, 60.0), -50.0)
	var tw := dot.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(t: float):
		var a := from.lerp(mid, t)
		var b := mid.lerp(to, t)
		dot.position = a.lerp(b, t) - dot.size * 0.5
		dot.scale = Vector2.ONE * lerpf(1.25, 0.8, t), 0.0, 1.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		dot.queue_free()
		_flights -= 1
		_coins_flying = maxi(0, _coins_flying - value)
		_coin_label.text = Hud.short_count(_coin_target - _coins_flying)
		_bump_coins())


## Version 688 (12-critic review of 686, fix 1): coins already won but still inside the
## boss's chest. They are counted (and saved) at once, and the counter shows them only as
## they fly out of it (fly_coin with `held`).
func hold_coins(n: int) -> void:
	_coins_flying += maxi(0, n)
	_coin_label.text = Hud.short_count(_coin_target - _coins_flying)


## Any coins still held show at once (the end screen covers the counter anyway).
func release_coins() -> void:
	_coins_flying = 0
	_coin_label.text = Hud.short_count(_coin_target)


## Where the boss chest's bone tally goes: under the coin counter (under the Moon Shards in
## an event run), in screen points.
func bones_spot() -> Vector2:
	var r := (_coin_label.get_parent() as Control).get_global_rect()
	var y := r.end.y + 6.0
	if _shard_box.visible:
		y = _shard_box.get_global_rect().end.y + 6.0
	return Vector2(r.position.x, y)


## The words over the boss's chest and its bones' flight (chest_count.gd); null clears them.
var _chest_count: ChestCount

func chest_count(c: BossChest, coins_n: int, bones_n: int, drop: Dictionary) -> void:
	if _chest_count and is_instance_valid(_chest_count):
		_chest_count.queue_free()
	_chest_count = null
	if c == null:
		return
	_chest_count = ChestCount.new()
	add_child(_chest_count)
	move_child(_chest_count, _safe.get_index() + 1)   # (over the run's top bar, under every screen)
	_chest_count.setup(c, coins_n, bones_n, drop, bones_spot())


func _bump_coins() -> void:
	var row := _coin_label.get_parent() as Control
	row.pivot_offset = Vector2(14, 15)
	var tw := row.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(row, "scale", Vector2(1.25, 1.25), 0.05)
	tw.tween_property(row, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_toggles(music: bool, sounds: bool) -> void:
	_music_on = music
	_sounds_on = sounds
	_music_button.text = "Music: On" if music else "Music: Off"
	_sounds_button.text = "Sounds: On" if sounds else "Sounds: Off"
	_toggle_look(_music_button, music)
	_toggle_look(_sounds_button, sounds)


## Version 159: a switch reads at a glance, blue when on and grey when off.
static func _toggle_look(b: Button, on: bool) -> void:
	if b and not (b.has_meta("toggle_on") and b.get_meta("toggle_on") == on):
		b.set_meta("toggle_on", on)
		paint(b, "blue" if on else "slate")


## Anonymous run and crash reports (see telemetry.gd). Hidden if no form is set up.
func set_reports_label(on: bool, available: bool) -> void:
	_reports_on = on
	_reports_button.text = "Send reports: On" if on else "Send reports: Off"
	_toggle_look(_reports_button, on)
	_reports_button.get_parent().visible = available


func set_graphics_label(level: int) -> void:
	_graphics_level = level
	_graphics_button.text = "Graphics: " + Game.GRAPHICS_NAMES[level]
	if _vignette:
		_vignette.visible = level >= 2
	if _edge_shade:
		_edge_shade.visible = level < 2


## Screen shake level: 2 full, 1 reduced, 0 off.
func set_shake_label(level: int) -> void:
	_shake_level = level
	_shake_button.text = "Shake: " + ["Off", "Reduced", "Full"][clampi(level, 0, 2)]


func set_calm_label(on: bool) -> void:
	_calm_button.text = "Calm fights: " + ("On" if on else "Off")
	_toggle_look(_calm_button, on)


func set_flashes_label(level: int) -> void:
	_flashes_level = level
	_flashes_button.text = "Flashes: " + ["Off", "Reduced", "Full"][clampi(level, 0, 2)]


func set_tavern_walk_label(on: bool) -> void:
	_walk_button.text = "Tavern: Walk around" if on else "Tavern: Still picture"
	_walk_button.custom_minimum_size.x = 250.0 if on else 372.0
	_turn_button.visible = on


func set_tavern_turn_label(level: int) -> void:
	_turn_level = level
	_turn_button.text = "Turning: " + ["Slow", "Normal", "Fast"][level]


func set_left_hand(on: bool) -> void:
	if pad != null:
		pad.lefty = on
	_left_on = on
	_left_button.text = "Left hand: On" if on else "Left hand: Off"
	_toggle_look(_left_button, on)
	_place_fight_buttons()


func set_button_size(level: int) -> void:
	_size_level = level
	_size_button.text = "Buttons: " + ["Normal", "Big", "Huge"][clampi(level, 0, 2)]
	_place_fight_buttons()


func set_darkness_label(light: bool) -> void:
	_dark_light = light
	_dark_button.text = "Dark rooms: Soft" if light else "Dark rooms: Full"


## DASH, the special and the Race's Surge in the bottom corner: right (or left, mirrored,
## for the left hand), at 100, 115 or 130% (version 219, review 4 fix 32).
func _place_fight_buttons() -> void:
	var k: float = [1.0, 1.15, 1.3][clampi(_size_level, 0, 2)]
	# v219 review: laid out in a row from the corner with their scaled widths (each grew from
	# its own corner before, so Huge pushed the special over DASH and DASH over the Surge).
	# [button, width, gap after it]
	var x := 24.0
	for spec: Array in [[_special, 100.0, 20.0], [_dash_button, 80.0, 10.0], [race_surge, 84.0, 0.0]]:
		var c: Control = spec[0]
		var w: float = spec[1]
		if c == null:
			x += w * k + float(spec[2])
			continue
		c.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if _left_on else Control.PRESET_BOTTOM_RIGHT, true)
		var l := -x - w
		var r := -x
		c.offset_left = -r if _left_on else l
		c.offset_right = -l if _left_on else r
		# Bigger buttons grow from their corner-side edge, so they push inward, not off screen.
		c.pivot_offset = Vector2(0.0 if _left_on else w, c.offset_bottom - c.offset_top)
		c.scale = Vector2(k, k)
		x += w * k + float(spec[2])


func set_text_big_label(on: bool) -> void:
	_text_big = on
	if _text_button:
		_text_button.text = "Text: Big" if on else "Text: Normal"
		_toggle_look(_text_button, on)


func set_colorblind_label(on: bool) -> void:
	_colorblind_on = on
	_colorblind_button.text = "Colour-blind: On" if on else "Colour-blind: Off"
	_toggle_look(_colorblind_button, on)


func set_vibration_label(on: bool) -> void:
	_vibration_on = on
	_vibration_button.text = "Vibration: On" if on else "Vibration: Off"
	_toggle_look(_vibration_button, on)


func armory_visible() -> bool:
	return _armory_box.visible


## rows: [{id, title, text, level, max, cost}] where cost is -1 once maxed out.
func show_armory(v: bool, rows := [], coins := 0) -> void:
	var opening := v and (not _armory_box.visible or _shop_curses)
	_armory_box.visible = v
	if not v:
		refresh_armory_badge()
		return
	_shop_curses = false
	_shop_title.text = "ARMORY"
	MenuBackdrop.of(_armory_box).set_look("forge")
	# After a buy the list stays where it was; a fresh open starts at the top.
	var keep := 0 if opening else _armory_scroll.scroll_vertical
	_fill_shop(rows, coins)
	_armory_scroll.scroll_vertical = keep
	if keep > 0:
		_armory_scroll.set_deferred("scroll_vertical", keep)


## rows: [{id, name, badge, mastery, cost, unlocked, selected, trial, trying}]
func show_heroes(v: bool, rows := [], coins := 0) -> void:
	if v:
		_heroes_box.open(rows, coins)
	else:
		_heroes_box.close()


func heroes_visible() -> bool:
	return _heroes_box.visible


## rows: [{id, title, text, level, on, locked}]. `info` is the Curse Level line, `goal` the
## next hero reward.
var _curse_grid: GridContainer

func _fit_curse_grid() -> void:
	if is_instance_valid(_curse_grid):
		_curse_grid.columns = grid_cols(_armory_rows.size.x if _armory_rows.size.x > 100.0 else 476.0, 4 if is_wide(_armory_box) else 3)


func show_curses(v: bool, rows := [], info := "", goal := "", rank := {}) -> void:
	var again := v and _armory_box.visible and _shop_curses   # a curse switched on or off
	_armory_box.visible = v
	if not v:
		return
	_shop_curses = true
	_shop_title.text = "CURSES"
	MenuBackdrop.of(_armory_box).set_look("curse")   # (version 408: a cursed shrine of its own)
	_shop_sub.text = "%s\n%s" % [info, goal]
	_shop_sub.text = goal   # (v626: the altar carries the Curse Level and the score now)
	_armory_tabs.visible = false
	_shop_front.visible = false   # (v630: no shop window over the Curses)
	_armory_purse.visible = false
	var keep := _armory_scroll.scroll_vertical if again else 0
	for c in _armory_rows.get_children():
		c.queue_free()
	# Version 418 (re-review of v410, fix 8: "Curses is still a list of OFF rows"): the curses
	# are cards, two a row, each a dark stone tablet with its picture big; one that is on
	# cracks open red (CurseCracks) and says CURSED. Heroic, the gold one, keeps its wide row.
	# Version 626 (12-critic review of 609, fix 4: "Curses is a list of cards on the shrine
	# backdrop; an altar of skulls you light"): the altar at the head, a skull for each Curse,
	# lit while it is on; the one just turned on flares up (CurseAltar).
	var on_ids := []
	for r: Dictionary in rows:
		if r.on:
			on_ids.append(str(r.id))
	var lit_now := ""
	if again:
		for id: String in on_ids:
			if not _curses_was_on.has(id):
				lit_now = id
	# Version 658 (12-critic review of 633, fix 5: "each mode one picture"; critic I: "Curses
	# becomes the altar with one tappable skull per Curse and the text in a pop-up"): the
	# Curses are small tablets now, three a row, picture, name and level; what the one just
	# turned on or off does is written on the altar, under its Curse Level.
	var changed := ""
	if again:
		for r: Dictionary in rows:
			if bool(r.on) != _curses_was_on.has(str(r.id)):
				changed = "%s%s: %s" % ["" if r.on else "Off: ", str(r.title), str(r.text)]
	_curses_was_on = on_ids
	var altar := CurseAltar.new()
	_armory_rows.add_child(altar)
	altar.show_curses(rows, Curses.level_of(on_ids), str(snappedf(Curses.score_mult(on_ids), 0.01)), lit_now)
	if changed != "":
		altar.say(changed)
	if not rank.is_empty():
		_curse_ladder(rank)
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (v692, review of 686 fix 2: four a row on a wide phone, so the tablets fill its width)
	_curse_grid = grid
	_fit_curse_grid()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for r: Dictionary in rows:
		if r.get("gold", false):
			_armory_rows.add_child(_curse_row(r))
		else:
			grid.add_child(_curse_card(r))
	_armory_rows.add_child(grid)
	_fit_armory()
	_armory_scroll.scroll_vertical = keep
	if keep > 0:
		_armory_scroll.set_deferred("scroll_vertical", keep)


## "Playing as the Mage  ·  Mastery 4" (in gold once they're a Master, at level 10).
## CONTINUE's small line: where the saved run is, and whose it is when another hero stands on
## the title (it goes on as the hero it began with; critics picked a hero and got another).
func _continue_words(where: String) -> void:
	var who := Game.continue_hero()
	_continue_where.text = where if who == "" else "%s · %s" % [who, where.get_slice(" · Room", 0)]


func set_title_hero(hero_name: String, mastery := 0, master := false) -> void:
	if _title_continue.visible:
		_continue_words(Game.continue_text())
	_title_hero.text = hero_name.to_upper() + ("  ·  MASTERY %d" % mastery if mastery > 1 else "")
	_size_title_hero()
	# A Master's name in gold; on the Legend road (version 132) in that rank's colour.
	_title_hero.label_settings.font_color = (GOLD if mastery <= HeroMastery.FRAME_LEVEL else HeroMastery.frame_color(mastery)) if master else Color(0.75, 0.85, 1.0)


## Shows the rows of the open tab: Armory upgrades, the Vault's blessings or the Bazaar.
## Version 225: what you can still buy comes first (Vault by price), then what you already
## have under its own heading, so an all-bought tab reads as done at a glance.
func _fill_shop(rows: Array, coins: int) -> void:
	_shop_rows = rows
	_shop_coins = coins
	var vault := _armory_tab == "vault"
	var bazaar := _armory_tab == "bazaar"
	var legends := _armory_tab == "legends"
	_shop_title.text = "LEGEND VAULT" if legends else ("BONE BAZAAR" if bazaar else "ARMORY")
	_shop_title.label_settings.font_color = Legends.GOLD if legends else (BAZAAR_AMBER if bazaar else Color(1, 0.85, 0.55))
	_shop_sub.text = "Legendary looks. Bought once, worn by every hero." if legends else \
			(("%s  ·  %s" % ["Three looks a day, a deal a week" if _has_back_room(rows) else "Three new looks a day", Bazaar.refresh_text()]) if bazaar \
			else ("New blessings for your runs. Buy each one once." if vault else "Upgrades bought here last forever."))
	if bazaar:
		var cfg := Game._load_save()
		if Bazaar.unseen(cfg):
			Bazaar.mark_seen(cfg)
			Game.write_save(cfg)
	refresh_armory_badge()
	_armory_tabs.visible = true
	_shop_feat = _featured(rows)
	if bazaar:
		# Version 712 (12-critic review of 708, fix 1): the Bazaar's window is its stall, the
		# player's own hero in it trying the day's looks on, the dearest first.
		# (766 review fix 3: "a Bazaar deal sold outside the Bazaar": the day's back-room deal
		# stands on the Bazaar's own shelf now, and the hero in the stall tries it on too)
		_shop_front.try_on(rows.filter(func(r: Dictionary) -> bool: return r.has("try")),
				coins, _shop_feat.get("look", []))
	else:
		_shop_front.show_look(_shop_feat, coins)
	_fit_armory()
	for id: String in _tab_buttons:
		paint(_tab_buttons[id], "gold" if id == _armory_tab else "slate")
	_armory_purse.visible = true
	_armory_coins.text = thousands(coins)
	for c in _armory_rows.get_children():
		c.queue_free()
	if legends:
		_fill_legends(rows, coins)
		return
	if bazaar:
		var shown := 0
		# Version 397 (visual review of 388, fix 7): the day's dearest look not yet owned is
		# the featured look: a big card with the hero wearing it, alive, above the other two.
		# (The Bazaar was three small cards and a third of an empty panel.)
		# (v630: the featured look stands in the shop window over every tab now, so the day's
		# looks are rows of one size here)
		# Version 655 (review of 633, fix 5: "each tab a stall, 3-4 items standing as 3D figures
		# on priced plinths, no rows"): the day's looks stand on plinths on one shelf (Stall).
		var day := []
		var deal := []
		for r: Dictionary in rows:
			if r.has("look") and not r.get("back_room", false):
				day.append(r)
				shown += 1
			elif r.get("back_room", false) and r.has("look") and int(r.cost) >= 0:
				deal.append(r)
		# (766 review fix 3: the BAZAAR DEAL the shop window names is on this shelf, last, under
		# its "20% OFF" ribbon; before, it was sold only on the Upgrades tab)
		day.append_array(deal)
		if shown > 0:
			_armory_rows.add_child(_stall(day, coins, BAZAAR_AMBER, true))
			_mark_tried(_shop_front.current().get("look", []))
			# Version 661 (the v660 check: "three looks on one shelf over a half-empty panel"):
			# under today's shelf, tomorrow's looks stand smaller under cloth, with the time
			# left till the shelf turns over on their plates.
			var cfg := Game._load_save()
			var left := Bazaar.pool().filter(func(l: Array) -> bool: return not Bazaar.has(cfg, l[0], l[1])).size()
			if left > 0:
				var tm := Stall.new()
				tm.tint = BAZAAR_AMBER
				tm.zoom = 0.6
				var when := Bazaar.refresh_text().trim_prefix("New looks ")
				for i in mini(Bazaar.OFFERS, left):
					var p := Stall.Plinth.new()
					p.tint = BAZAAR_AMBER
					p.setup("Tomorrow", 0, "covered", when)
					tm.add_child(p)
				_armory_rows.add_child(tm)
		if shown == 0:
			_armory_rows.add_child(label("Every look is yours!\nNew ones may come in later updates.", 20, Color(0.8, 0.8, 0.85)))
		else:
			_armory_rows.add_child(_shop_note("Feat looks are never sold: win them in runs."))
		return
	var spare := []
	var buy := []
	var have := []
	for r: Dictionary in rows:
		if r.has("look") or r.has("legend") or r.has("vault") != vault:
			continue
		if r.id == "buy_drop":
			spare.append(r)
		elif int(r.cost) < 0:
			have.append(r)
		else:
			buy.append(r)
	if vault:
		buy.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.cost) < int(b.cost))
	var all := buy.size() + have.size()
	var maxed := not vault and buy.is_empty() and not have.is_empty()
	if not spare.is_empty() and not maxed:
		_armory_rows.add_child(_shop_head("SPARE COINS", "The first seven are maxed"))   # (fix 3, Dec 19: the deep ones may be left)
		for r: Dictionary in spare:
			_armory_rows.add_child(_shop_card(r, coins))
	if not buy.is_empty():
		_armory_rows.add_child(_shop_head("TO BUY", "%d left" % buy.size()))
		for r: Dictionary in buy:
			_armory_rows.add_child(_shop_card(r, coins))
	if not vault and buy.is_empty() and not have.is_empty():
		# Version 408 (re-review of v400, fix 8: "a veteran's Upgrades tab is seven grey MAX
		# pills"): every upgrade maxed folds into one trophy strip, and the room it frees shows
		# what the coins can buy now: the Bazaar's look of the day and the next Legend look.
		# Version 436 (re-review of v428, fix 9: "the Armory leads with the featured look"): the
		# look of the day comes first now, then the next Legend look and the spare-coin Bone
		# Drop, and the maxed upgrades fold to the bottom (a veteran opened on the MAX strip).
		# Version 606 (12-critic review of 598, fix 8: "two tabs each show a different featured
		# look"; "a maxed player's UPGRADES tab is mostly empty panel"): the day's deal shelf,
		# with things no other tab shows: a Legend look a quarter off and a Bazaar look from
		# off today's shelf, a fifth off (Deals). New ones come with the daily reset.
		# (766 review fix 3: "a Bazaar deal sold outside the Bazaar", "the same deal twice on one
		# screen", "seven unnamed icons all stamped MAX": the day's two cosmetic deals stand on
		# their own tabs' shelves only (the Vault's on Legends, the back room's in the Bazaar), and
		# what a veteran built shows by name and by what it adds up to)
		if not spare.is_empty():
			_armory_rows.add_child(_shop_head("SPARE COINS", "Every upgrade is maxed"))
			for r: Dictionary in spare:
				_armory_rows.add_child(_shop_card(r, coins))
		_armory_rows.add_child(_shop_head("MAXED", "%d / %d" % [have.size(), all]))
		var tg := _badge_grid(have)
		_armory_rows.add_child(tg)
		_fit_badges.call_deferred(tg)
		return
	if not have.is_empty():
		_armory_rows.add_child(_shop_head("IN YOUR RUNS" if vault else "MAXED", "%d / %d" % [have.size(), all]))
		if vault and buy.is_empty():
			# (v617, the copy pass: "Buy each one once" sat over "All 10 are yours": one line now)
			_shop_sub.text = "All %d are yours. Each can turn up in your runs." % have.size()
		if vault:
			# Version 418 (re-review of v410, fix 8: "the Vault tab is a plain list"): what is
			# yours is a collection, a grid of badges, three a row, each its blessing's own
			# picture in a ring of its colour with its name under it.
			var bg := _badge_grid(have)
			_armory_rows.add_child(bg)
			_fit_badges.call_deferred(bg)
		else:
			for r: Dictionary in have:
				_armory_rows.add_child(_shop_card(r, coins))


## Version 608 (review of 598, fix 10): how many cards a row a list `width` wide holds, at
## least `base` (3 on a usual phone, 4 on a wide one), each card about as wide as on a phone.
## Version 676 (12-critic review of 662, fix 3; critic K: "wide shop and Style are the portrait
## stack squeezed, not rebuilt"): a screen at least this wide for its height (a Fold's inner
## screen, a 4:3 tablet; 1440 x 1920 is 0.75, a 1080 x 1920 phone 0.56) lays the Armory, Daily,
## Heroes and Style screens out side by side.
const WIDE_ASPECT := 0.7


static func is_wide(c: Control) -> bool:
	if c == null or not c.is_inside_tree():
		return false
	var s := c.get_viewport().get_visible_rect().size
	return s.x >= s.y * WIDE_ASPECT


static func grid_cols(width: float, base := 3) -> int:
	return maxi(base, int(floor((width + 8.0) / 160.0)))


## Version 418: the Vault blessings you own, as a grid of collected badges.
## Version 618 (12-critic review of 609, fix 2, phone shapes: "tall Armory: the panel is
## stretched over an empty quarter"): when the Vault's badges don't fill their window, each
## row grows taller and its picture bigger until they do.
func _fit_badges(grid_ref) -> void:   # (v646: untyped, a grid freed before the deferred call came in was an engine error)
	if not is_instance_valid(grid_ref):
		return
	var grid := grid_ref as GridContainer
	await get_tree().process_frame
	if not is_instance_valid(grid) or not grid.is_visible_in_tree():
		return
	var sc: Node = grid.get_parent()
	while sc != null and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc == null or (sc as ScrollContainer).get_child_count() == 0:
		return
	var content := (sc as ScrollContainer).get_child(0) as Control
	var room := (sc as ScrollContainer).size.y - 12.0
	var spare := room - content.get_combined_minimum_size().y
	var rows := ceili(grid.get_child_count() / float(maxi(1, grid.columns)))
	# (v618 repair: a normal phone was a few px short of the fourth row, cut at the bottom;
	# the badges give a little back so all of them show. Far short, they scroll as before.)
	if rows == 0 or (spare >= 0.0 and spare < 24.0) or spare < -BADGE_GIVE * rows:
		return
	var add := clampf(spare / rows, -BADGE_GIVE, 80.0)
	# (a bigger picture can also make the badge taller than the row we gave it, so measure
	# after each try and give back what spilled, up to three tries)
	for _try in 3:
		_size_badges(grid, add)
		await get_tree().process_frame
		if not is_instance_valid(grid) or not is_instance_valid(content):
			return
		var over := content.get_combined_minimum_size().y - room
		if over <= 0.0:
			return
		var less := maxf(-BADGE_GIVE, add - over / rows - 2.0)
		if less >= add:
			break
		add = less
	_size_badges(grid, 0.0)   # (it would not fit: the plain size, and the window scrolls)


const BADGE_GIVE := 30.0   # (how much shorter than 150 a badge may get to fit the window)

func _size_badges(grid: GridContainer, add: float) -> void:
	for b in grid.get_children():
		(b as Control).custom_minimum_size.y = 150.0 + add
		for icon in (b as Control).find_children("*", "BlessingIcon", true, false):
			(icon as BlessingIcon).zoom = 1.25 + add / 90.0


var _badges: GridContainer

func _fit_badge_grid() -> void:
	if not is_instance_valid(_badges):
		return
	# (v608: four a row on a wide phone; the tenth badge was cut in half under three rows)
	var gw: float = _armory_rows.size.x if _armory_rows.size.x > 100.0 else get_viewport().get_visible_rect().size.x - 60.0   # (v676: the window's own width; on a wide phone it is the right half)
	_badges.columns = grid_cols(gw, 2 if gw < 440.0 else 3)   # (v693: two a row in a narrow window, so each effect line fits in two lines)


func _badge_grid(have: Array) -> Control:
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badges = grid
	_fit_badge_grid()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for r: Dictionary in have:
		var blessing: Dictionary = r.get("vault", {})
		var col: Color = Upgrades.color(blessing) if not blessing.is_empty() else GOLD
		# (766 review fix 3: a maxed upgrade is a badge too, its own icon in its colour, its name
		# and all it adds up to ("+50 max health"), not one of seven icons stamped MAX)
		var up: Dictionary = Armory.def(str(r.id)) if blessing.is_empty() else {}
		var pic: Array = ARMORY_ICONS.get(str(r.id), ["", GOLD])
		if not up.is_empty():
			col = pic[1]
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.custom_minimum_size = Vector2(0, 196)   # (v693: with its effect under the name)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col.r * 0.16, col.g * 0.16, col.b * 0.16, 0.97)
		sb.border_color = col
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(16)
		sb.content_margin_top = 10
		sb.content_margin_bottom = 8
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		badge.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 4)
		badge.add_child(v)
		var icon := BlessingIcon.new()
		icon.zoom = 1.25
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not blessing.is_empty():
			icon.show_for(blessing)
		elif not up.is_empty():
			icon.show_icon(str(pic[0]), "bone", col)
		v.add_child(icon)
		var t := label(str(r.title), 16, col.lightened(0.45))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
		# Version 693 (12-critic review of 686, fix 2: "add a one-line effect to every curse and
		# Armory blessing tile; today they show names only"): what it does, under its name.
		if not blessing.is_empty():
			var fx := label(no_widow(Heroes.shot_words(Upgrades.badge_words(blessing), Upgrades._hero_id())), 16, Color(0.84, 0.82, 0.9))
			fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fx.label_settings.line_spacing = -3
			v.add_child(fx)
		elif not up.is_empty():
			var fx := label(no_widow(Armory.total_words(up)), 16, Color(0.84, 0.82, 0.9))
			fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fx.label_settings.line_spacing = -3
			v.add_child(fx)
			v.add_child(label("MAX", 14, GOLD))
		grid.add_child(badge)
	return grid


## Version 408: every maxed upgrade as a small gold-edged trophy, side by side.
func _trophy_strip(have: Array) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.05, 0.96)
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	panel.add_child(row)
	for r: Dictionary in have:
		var pic: Array = ARMORY_ICONS.get(str(r.id), ["", GOLD])
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		var icon := BlessingIcon.new()
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.show_icon(str(pic[0]), "bone", pic[1])
		icon.zoom = 0.86
		v.add_child(icon)
		var m := label("MAX", 14, GOLD)
		v.add_child(m)
		row.add_child(v)
	return panel


## Version 312: the Legend Vault. What is yours first (tap one to wear it or take it off),
## then the looks to buy from the cheapest up, then those still to come.
func _fill_legends(rows: Array, coins: int) -> void:
	var have := []
	var buy := []
	var soon := []
	for r: Dictionary in rows:
		if not r.has("legend"):
			continue
		if int(r.cost) < 0:
			have.append(r)
		elif r.ready:
			buy.append(r)
		else:
			soon.append(r)
	# Version 655 (review of 633, fix 5): the Vault is a stall of plinths, shelf over shelf,
	# what you can still buy first (critic J: "Vault rows use tiny cropped thumbnails").
	buy.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.cost) < int(b.cost))
	# (Dec 14, Jesse: "can u only wear 1 at a time.. is there a tab somewhere for pets?" The
	# vault never said its looks are worn one of each kind, all five kinds together.)
	# 80-critic review fix 3 (Dec 18: "the Vault shows a 1,000,000 price to a 57,125 player";
	# "show 'next goal: Crypt Raven' first"): the next look to save for leads the Vault, with a
	# bar of how far there the player's coins are.
	var next := buy.filter(func(r: Dictionary) -> bool: return int(r.cost) > coins)
	if not next.is_empty():
		_armory_rows.add_child(_goal_bar(str(next[0].title), coins, int(next[0].cost)))
	_armory_rows.add_child(_shop_note("Wear one of each kind at once: a pet, wings, footsteps, a finisher and a grand set."))
	if not buy.is_empty():
		_armory_rows.add_child(_shop_head("TO BUY", "%d" % buy.size()))
		_armory_rows.add_child(_stall(buy, coins, Legends.GOLD))
	if not have.is_empty():
		_armory_rows.add_child(_shop_head("YOURS", "%d / %d" % [have.size(), Legends.LIST.size()]))
		_armory_rows.add_child(_stall(have, coins, Legends.GOLD))
	if not soon.is_empty():
		_armory_rows.add_child(_shop_head("COMING SOON", "%d" % soon.size()))
		_armory_rows.add_child(_stall(soon, coins, Legends.GOLD))
	_armory_rows.add_child(_shop_note("Save your coins: these are the priciest looks in the crypt."))
	# (Archero 2 review repairs, Dec 10: "some looks cost 1,000,000 coins, and I can't tell how
	# many runs that is") how far away the next look is, in runs, from this player's own runs.



## 80-critic fix 3: "NEXT GOAL  Crypt Raven", a gold bar filled as far as the coins go, and
## "38,400 / 60,000 coins · about 12 runs away".
func _goal_bar(title: String, coins: int, price: int) -> Control:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	v.add_child(_shop_head("NEXT GOAL", title.to_upper()))
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	bar.max_value = float(price)
	bar.value = clampf(float(coins), 0.0, float(price))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.08, 0.06)
	bg.border_color = Color(Legends.GOLD, 0.6)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(10)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Legends.GOLD
	fill.set_corner_radius_all(10)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	var away := _runs_away(price - coins)
	var words := "%s / %s coins" % [thousands(coins), thousands(price)]
	if away != "":
		words += " · " + away
	v.add_child(label(words, 18, Color(0.95, 0.9, 0.8)))
	return v


## "about 12 runs away (640 coins a run)", from the player's own records (coins found over runs); ""
## with fewer than 3 runs played or nothing left to save.
func _runs_away(short: int) -> String:
	var n := _runs_count(short)
	if n <= 0:
		return ""
	return "about %s run%s away (%s coins a run)" % [thousands(n), "" if n == 1 else "s", thousands(roundi(_coins_a_run()))]


## This player's coins found per run, from their own records (0 with fewer than 3 runs).
func _coins_a_run() -> float:
	var cfg := Game._load_save()
	var runs := roundi(Game.record(cfg, "runs"))
	var found := Game.record(cfg, "coins")
	if runs < 3 or found < 1.0:
		return 0.0
	return maxf(1.0, found / float(runs))


## How many of this player's runs `short` coins are (0: none short, or too few runs to tell).
func _runs_count(short: int) -> int:
	var per := _coins_a_run() if short > 0 else 0.0
	if per <= 0.0:
		return 0
	return maxi(1, ceili(float(short) / per))


## A Legend Vault card: its moving picture, name and kind, words, and its huge price (or
## WEARING, OWNED or COMING SOON). A tap shows the hero with it, with BUY or WEAR IT.
func _legend_row(r: Dictionary, coins: int) -> Button:
	var owned: bool = int(r.cost) < 0
	var ready: bool = r.ready
	var afford: bool = ready and not owned and int(r.cost) <= coins
	var gold := Legends.GOLD
	var edge := gold if (afford or r.worn) else (Color(0.5, 0.42, 0.3, 0.8) if ready else Color(0.3, 0.28, 0.34, 0.7))
	var b := button("", 20, Color(0.15, 0.1, 0.04, 0.98) if ready else Color(0.08, 0.07, 0.1, 0.98), edge)
	var n := str(r.text).length()
	b.custom_minimum_size = Vector2(0, 152 if n <= 80 else (176 if n <= 118 else 202))   # (3 or 4 lines of words; v362: the price was cut off under 4)
	if r.get("deal", false) and not owned:
		b.custom_minimum_size.y += 36.0   # (v618 repair: the VAULT DEAL tag pushed the price out under the card)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(4 if r.worn else (3 if afford else 2))
	var id: String = r.legend
	if ready:
		_shop_tap(b, func(): bazaar_look.emit("legend", id))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	full(m)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	m.add_child(h)
	var pic := LegendPet.Icon.new()
	pic.kind = id
	pic.slot = str(r.slot)
	pic.locked = not ready
	pic.custom_minimum_size = Vector2(112, 112)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	if ready and str(r.get("hero", "")) != "":
		# (Version 362: the chosen hero really wearing it, in place of the drawn symbol.)
		LookShots.want(str(r.hero), "legend", id, func(t: Texture2D) -> void:
			if is_instance_valid(pic):
				pic.picture = t)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 1)
	h.add_child(texts)
	if r.get("deal", false) and not owned:
		# (round-2 Archero 2 review: "a crossed-out 60,000 and 25% OFF read as a cash sale to a
		# kid") the week's look says what it is; the price is just the price
		texts.add_child(_deal_tag("LOOK OF THE WEEK", gold))
	var t := label(r.title, 24, gold.lightened(0.3) if ready else Color(0.62, 0.6, 0.66), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(t)
	var kind := label(Legends.SLOT_NAMES.get(str(r.slot), ""), 14, Color(0.85, 0.7, 0.45) if ready else Color(0.5, 0.48, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	kind.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(kind)
	var d := label(r.text, 15, Color(0.82, 0.8, 0.86) if ready else Color(0.58, 0.56, 0.62), HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(even(d))   # (v618 repair: no lone last word on a Legend card)
	var price := HBoxContainer.new()
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(price)
	if owned:
		var tag := label("WEARING  ·  tap to take off" if r.worn else "OWNED  ·  tap to wear", 18, Color(0.6, 1, 0.6) if r.worn else Color(0.8, 0.95, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
		tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		price.add_child(tag)
	else:
		var cost_label := coin_row(26, price)
		cost_label.text = thousands(int(r.cost))
		if not afford:
			cost_label.label_settings.font_color = Color(0.62, 0.56, 0.48) if ready else Color(0.45, 0.42, 0.48)
		if not ready:
			var soon := label("   COMING SOON", 15, Color(0.6, 0.56, 0.66), HORIZONTAL_ALIGNMENT_LEFT)
			soon.autowrap_mode = TextServer.AUTOWRAP_OFF
			price.add_child(soon)
	return b


## A heading over a group of cards: its name on the left, a count on the right, a thin line.
func _shop_head(text: String, count := "") -> Control:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gap)
	var t := label(text, 17, Color(1, 0.85, 0.55), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var n := label(count, 16, Color(0.66, 0.62, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(n)
	var gap2 := gap.duplicate()
	h.add_child(gap2)
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = Color(1, 0.85, 0.55, 0.18)
	line.custom_minimum_size = Vector2(0, 2)
	v.add_child(line)
	return v


## Version 606: a deal's ribbon over a card's name.
func _deal_tag(text: String, col: Color) -> Label:
	var tag := label(text, 14, Color(0.16, 0.08, 0.02), HORIZONTAL_ALIGNMENT_LEFT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col.lightened(0.1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	tag.add_theme_stylebox_override("normal", sb)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return tag


## Round-2 Archero 2 review (Dec 10 2026: "the in-game Pass buttons show no price"): the
## Crypt Pass's price as Play gives it in the player's currency (the Early Access Deal's while
## it runs; the US price on the test build, which can't buy; "" while Play hasn't answered).
static func pass_price() -> String:
	if Store.instance == null:
		return ""
	var d := Store.deal_now()
	if not d.is_empty() and str(d.get("price", "")) != "":
		return str(d.price)
	return Store.instance.price if Store.instance.price != "" else ("" if Store.can_buy() else Store.FALLBACK_PRICE)


## Version 606: the price before the deal, struck through.
func _struck_price(n: int, fs: int) -> Control:
	var l := label("  " + thousands(n), fs, Color(0.7, 0.62, 0.56), HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.draw.connect(func() -> void:
		var font: Font = l.label_settings.font if l.label_settings.font else ThemeDB.fallback_font
		var w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := l.size.y * 0.52
		l.draw_line(Vector2(fs * 0.45, y), Vector2(w + 2.0, y), Color(0.95, 0.35, 0.3), 3.0, true))
	return l


## A quiet line of words in the card window.
func _shop_note(text: String) -> Label:
	var l := label(text, 16, Color(0.66, 0.64, 0.72))
	return l


## v630: the day's featured look for the shop window: the Vault's deal of the day, or else the
## Bazaar's dearest look on today's shelf, or else the back room's look.
## Version 655 (review of 633, fix 5; critics I and J: "the same Crypt Raven fills the shop
## front on all four tabs, including the Bazaar"): each tab puts its own look in the window
## first: the Bazaar its dearest look of the day, the Vault its deal (or the next Legend look
## to save for), Upgrades the Back Room's look. The others follow when a tab has none.
func _featured(rows: Array) -> Dictionary:
	var deal := {}
	var star := {}
	var room := {}
	var next := {}
	for r: Dictionary in rows:
		if int(r.get("cost", -1)) < 0:
			continue
		if r.get("deal", false) and r.has("legend") and r.get("ready", true):
			deal = r
		elif r.has("legend"):
			if r.get("ready", true) and (next.is_empty() or int(r.cost) < int(next.cost)):
				next = r
		elif r.get("back_room", false):
			if r.has("look"):
				room = r
		elif r.has("look") and r.has("preview") and (star.is_empty() or int(r.cost) > int(star.cost)):
			star = r
	if not room.is_empty():
		room = room.duplicate()
		room.tag = "BACK-ROOM PICK"   # (round-2 review: a price, not a sale)
	if not next.is_empty():
		next = next.duplicate()
		next.tag = "NEXT IN THE VAULT"
	var order: Array = [deal, star, room]
	match _armory_tab:
		"bazaar":
			order = [star, room, deal]
		"legends":
			order = [deal, next]
		"upgrades", "vault":
			# (766 review fix 3: "the banner sells a look the tab has no shelf for": a shop window
			# shows only its own tab's things, and Upgrades and Blessings have no look to show:
			# no window there, and their own lists get the room)
			order = []
	for f: Dictionary in order:
		if not f.is_empty():
			return f
	return {}


## (766 review fix 3) Today's back-room deal is still for sale (it stands on the Bazaar's shelf).
func _has_back_room(rows: Array) -> bool:
	for r: Dictionary in rows:
		if r.get("back_room", false) and r.has("look") and int(r.cost) >= 0:
			return true
	return false


## (v712) The plinth whose look the hero has on in the Bazaar's stall shines.
func _mark_tried(look: Array) -> void:
	for st in _armory_rows.get_children():
		if st is Stall and not st.is_queued_for_deletion():
			for p in st.get_children():
				if p is Stall.Plinth and p.has_meta("look"):
					(p as Stall.Plinth).on_stall = str(p.get_meta("look")) == str(look)


## Version 655 (review of 633, fix 5): a shelf of looks on priced plinths (Stall), in `tint`'s
## light. Each is a Legend look or a Bazaar look (a row of the Armory).
## `try`: (v712) a tap on a look puts it on the hero in the Bazaar's stall (the shop window);
## a tap on the look they have on already opens its page.
func _stall(looks: Array, coins: int, tint: Color, try := false) -> Stall:
	var st := Stall.new()
	st.tint = tint
	for r: Dictionary in looks:
		st.add_child(_plinth(r, coins, tint, try))
	return st


func _plinth(r: Dictionary, coins: int, tint: Color, try := false) -> Stall.Plinth:
	var legend := r.has("legend")
	var owned: bool = int(r.cost) < 0
	var ready: bool = r.get("ready", true)
	var p := Stall.Plinth.new()
	p.tint = tint
	var st := "soon" if not ready else ("worn" if r.get("worn", false) else ("owned" if owned else ("buy" if int(r.cost) <= coins else "poor")))
	var ribbon := ""
	# (round-2 Archero 2 review: no "% OFF" on coin looks; the pick says what it is)
	if not owned and (r.get("deal", false) and legend or r.get("back_room", false)):
		ribbon = "TOP PICK"
	p.setup(str(r.title), int(r.cost), st, ribbon)
	if legend:
		var id: String = r.legend
		p.legend_figure(id, str(r.slot), str(r.get("hero", "")), ready)
		var runs := _runs_count(int(r.cost) - coins) if ready and not owned else 0
		if runs > 0:
			p.runs_note("about %s run%s" % [thousands(runs), "" if runs == 1 else "s"])
		if ready:
			_shop_tap(p, func(): bazaar_look.emit("legend", id))
	else:
		var look: Array = r.look
		p.look_figure(str(r.hero), str(look[0]), str(look[1]), r.get("base", {}))
		if try:
			p.set_meta("look", str(look))
		_shop_tap(p, func():
			if try and _shop_front.trying() and str(_shop_front.current().look) != str(look) and _shop_front.try_look(look):
				return
			bazaar_look.emit(str(look[0]), str(look[1])))
	return p


## The Bone Bazaar's featured look (version 397): the hero wearing it on a small stage, under
## a lantern's glow, its name large, and its price on a gold plate.
func _bazaar_feature(r: Dictionary, coins: int) -> Button:
	var afford: bool = r.cost <= coins
	var amber := BAZAAR_AMBER
	var b := button("", 20, Color(0.22, 0.12, 0.05, 0.98), GOLD if afford else amber)
	b.custom_minimum_size = Vector2(0, 240)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(4)
	var look: Array = r.look
	_shop_tap(b, func(): bazaar_look.emit(str(look[0]), str(look[1])))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 6)
	m.add_theme_constant_override("margin_right", 14)
	full(m)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	m.add_child(h)
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(212, 228)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.draw.connect(func() -> void:
		# a lantern's glow behind the hero, and the floor's shadow under them
		var c := Vector2(106, 112)
		for i in 7:
			var k := 1.0 - i / 7.0
			box.draw_circle(c, 40.0 + 70.0 * k, Color(1.0, 0.62, 0.2, 0.05))
		for i in 12:
			var a := TAU * i / 12.0
			box.draw_line(c + Vector2.from_angle(a) * 62.0, c + Vector2.from_angle(a) * (96.0 if i % 2 == 0 else 84.0), Color(1.0, 0.72, 0.3, 0.16), 5.0, true))
	h.add_child(box)
	var stage := HeroStage.new(Vector2(212, 228))
	stage.soft_edge = true
	stage.custom_minimum_size = Vector2(212, 228)
	stage.size = Vector2(212, 228)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(stage)
	stage.show_hero(r.preview)
	stage.set_active(true)
	b.visibility_changed.connect(func() -> void:
		if is_instance_valid(stage):
			stage.set_active(b.is_visible_in_tree()))
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	h.add_child(texts)
	var tag := label(str(r.get("tag", "TODAY'S FEATURED LOOK")), 14, Color(0.16, 0.08, 0.02), HORIZONTAL_ALIGNMENT_LEFT)
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = amber.lightened(0.15)
	tsb.set_corner_radius_all(8)
	tsb.content_margin_left = 8
	tsb.content_margin_right = 8
	tsb.content_margin_top = 1
	tsb.content_margin_bottom = 1
	tag.add_theme_stylebox_override("normal", tsb)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	texts.add_child(tag)
	var t := label(r.title, 32, amber.lightened(0.45), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(t)
	var d := label(r.text, 17, Color(0.86, 0.84, 0.9), HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(d)
	if r.has("from"):
		var f := label(r.from, 16, r.from_color, HORIZONTAL_ALIGNMENT_LEFT)
		f.autowrap_mode = TextServer.AUTOWRAP_OFF
		texts.add_child(f)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	texts.add_child(gap)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.09, 0.05, 0.03, 0.95)
	psb.border_color = GOLD if afford else Color(0.5, 0.4, 0.32)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(22)
	psb.content_margin_left = 12
	psb.content_margin_right = 16
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
	plate.add_theme_stylebox_override("panel", psb)
	texts.add_child(plate)
	var price := HBoxContainer.new()
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(price)
	var cost_label := coin_row(32, price)
	cost_label.text = thousands(int(r.cost))
	if not afford:
		cost_label.label_settings.font_color = Color(0.6, 0.55, 0.5)
	texts.add_child(label("Tap to try it on", 15, Color(0.7, 0.66, 0.7), HORIZONTAL_ALIGNMENT_LEFT))
	return b


## A Bone Bazaar look: its picture, name and kind, and its price (or OWNED). A tap shows the
## hero wearing it, with BUY (drop_screen.gd show_offer).
func _bazaar_row(r: Dictionary, coins: int) -> Button:
	var owned: bool = r.cost < 0
	var afford: bool = not owned and r.cost <= coins
	var amber := BAZAAR_AMBER
	var b := button("", 20, Color(0.16, 0.1, 0.06, 0.98) if not owned else Color(0.1, 0.09, 0.12, 0.98), amber if afford else Color(0.5, 0.4, 0.32, 0.7))
	b.custom_minimum_size = Vector2(0, 140)   # (v397: a little shorter, under the featured look)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(3 if afford else 2)
	var look: Array = r.look
	_shop_tap(b, func(): bazaar_look.emit(str(look[0]), str(look[1])))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 12)
	full(m)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	m.add_child(h)
	var sw := StyleScreen.Swatch.new()
	sw.custom_minimum_size = Vector2(116, 116)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.setup(str(r.hero), str(look[0]), str(look[1]), r.base)
	h.add_child(sw)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	var t := label(r.title, 26, amber.lightened(0.35) if not owned else Color(0.7, 1, 0.7), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(t)
	var d := label(r.text, 16, Color(0.82, 0.8, 0.86), HORIZONTAL_ALIGNMENT_LEFT)
	d.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(d)
	if r.has("from"):
		var f := label(r.from, 15, r.from_color, HORIZONTAL_ALIGNMENT_LEFT)
		f.autowrap_mode = TextServer.AUTOWRAP_OFF
		texts.add_child(f)
	# (v553, review of 552: a long line ("Bone Drop look · Legendary") widened the text
	# column and pushed the price into the card's border; the words now give way, never the price)
	for w in texts.get_children():
		(w as Label).clip_text = true
		(w as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	shrink_fit(t)
	texts.add_child(label("Tap to try it on" if not owned else "Tap to wear it", 15, Color(0.62, 0.6, 0.66), HORIZONTAL_ALIGNMENT_LEFT))
	if owned:
		var tag := label("OWNED", 22, Color(0.6, 1, 0.6))
		tag.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(tag)
	else:
		var price := HBoxContainer.new()
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(price)
		var cost_label := coin_row(28, price)
		cost_label.text = thousands(int(r.cost))
		if not afford:
			cost_label.label_settings.font_color = Color(0.6, 0.55, 0.5)
	return b


const CURSE_TINTS := [Color(1.0, 0.74, 0.32), Color(0.8, 0.52, 1.0), Color(1.0, 0.3, 0.36)]


func _curse_row(r: Dictionary) -> Button:
	var on: bool = r.on
	var locked: bool = r.get("locked", false)
	var red := GOLD if r.get("gold", false) else Color(0.95, 0.35, 0.4)
	var on_bg := Color(0.2, 0.15, 0.04, 0.98) if r.get("gold", false) else Color(0.2, 0.06, 0.09, 0.98)
	var b := button("", 20, on_bg if on else Color(0.12, 0.1, 0.16, 0.98), red if on else Color(0.4, 0.35, 0.45, 0.6))
	b.custom_minimum_size = Vector2(0, 80 if r.get("gold", false) else 64)
	if on or r.get("gold", false):
		(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(4 if on else 2)
	var cid: String = r.id
	_shop_tap(b, func(): curse_toggled.emit(cid))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 16)
	full(m)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	m.add_child(h)
	# Version 396 (visual review of v388, fix 9): each curse has its own picture, coloured
	# by its level (amber, orange, red; Heroic gold), dim while it is locked.
	var icon := BlessingIcon.new()
	icon.zoom = 0.8
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.show_icon("c_" + cid, "bone", GOLD if r.get("gold", false) else CURSE_TINTS[clampi(int(r.level), 1, 3) - 1])
	if locked:
		icon.modulate = Color(0.6, 0.6, 0.66, 0.75)
	h.add_child(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	h.add_child(texts)
	# (v693, review of 686 fix 2: "Lv 2, LEVEL 1 and CURSE LEVEL 0 clash on one screen": every
	# Curse says what it adds to the one Curse Level, "+2 LEVELS")
	var t := label("%s   +%d %s%s" % [r.title, r.level, "LEVEL" if int(r.level) == 1 else "LEVELS", "  ·  FREE" if r.get("gold", false) and not locked else ""], 22 if r.get("gold", false) else 20, red.lightened(0.3) if on else (Color(0.6, 0.58, 0.62) if locked else Color.WHITE), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(t)
	var d := label(r.text, 15, Color(0.78, 0.78, 0.84), HORIZONTAL_ALIGNMENT_LEFT)
	if not r.get("gold", false):   # (v396: Heroic's long line wraps in its taller row, beside its picture)
		d.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(d)
	var tag := label(str(r.get("lock", "PASS")) if locked else ("ON" if on else "OFF"), 20, GOLD.darkened(0.2) if locked else (red if on else Color(0.6, 0.58, 0.62)))
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(tag)
	return b


## Version 418: one curse as a card (show_curses): its picture big at the top, the name, the
## level, the rule in a line or two, and OFF / CURSED / what unlocks it. An "on"
## card is blood red, edged thick, and cracked.
## Hard-pass fix 7a ("heat needs a ladder you can see"): the hero's Curse rank, the highest
## Curse Level they have beaten floor 5 at, and every prize on the way to 19, earned ones lit
## in red and gold, the next one outlined, the rest dim. Two rows of five.
func _curse_ladder(rank: Dictionary) -> void:
	var lv := int(rank.level)
	_armory_rows.add_child(_shop_head("%s'S CURSE RANK" % str(rank.hero).to_upper(), "%d / %d" % [lv, int(rank.max)]))
	var grid := GridContainer.new()
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var red := Color(0.95, 0.3, 0.32)
	var next_shown := false
	for m: Dictionary in rank.ladder:
		var got := lv >= int(m.level)
		var nxt := not got and not next_shown
		next_shown = next_shown or nxt
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(0, 74)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.3, 0.05, 0.07, 0.98) if got else Color(0.11, 0.1, 0.13, 0.96)
		sb.border_color = GOLD if got else (red if nxt else Color(0.34, 0.3, 0.38, 0.7))
		sb.set_border_width_all(3 if (got or nxt) else 1)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		p.add_theme_stylebox_override("panel", sb)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		p.add_child(col)
		var n := label(str(m.level), 22, GOLD if got else (red.lightened(0.3) if nxt else Color(0.55, 0.52, 0.6)))
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(n)
		var t := label(str(m.get("short", m.title)), 13, Color(1.0, 0.9, 0.75) if got else (Color.WHITE if nxt else Color(0.6, 0.58, 0.64)))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
		grid.add_child(p)
	_armory_rows.add_child(grid)


func _curse_card(r: Dictionary) -> Button:
	var on: bool = r.on
	var locked: bool = r.get("locked", false)
	var lv := clampi(int(r.level), 1, 3)
	var tint: Color = CURSE_TINTS[lv - 1]
	var red := Color(0.95, 0.3, 0.32)
	var b := button("", 18, Color(0.26, 0.05, 0.07, 0.98) if on else Color(0.13, 0.11, 0.15, 0.98), red if on else Color(0.42, 0.37, 0.46, 0.7))
	b.custom_minimum_size = Vector2(0, 196)   # (v658: a tablet; v693: with its rule on it)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(4 if on else 2)
	var cid: String = r.id
	_shop_tap(b, func(): curse_toggled.emit(cid))
	if on:
		var cracks := CurseCracks.new()
		cracks.seed_from = cid
		full(cracks)
		b.add_child(cracks)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 8)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	full(m)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	m.add_child(v)
	var icon := BlessingIcon.new()
	icon.zoom = 1.1
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.show_icon("c_" + cid, "bone", red if on else tint)
	if locked:
		icon.modulate = Color(0.6, 0.6, 0.66, 0.75)
	v.add_child(icon)
	var t := label(str(r.title), 19, red.lightened(0.35) if on else (Color(0.6, 0.58, 0.62) if locked else Color.WHITE))
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	var tf: Font = t.label_settings.font if t.label_settings.font else ThemeDB.fallback_font
	while t.label_settings.font_size > 13 and tf.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.label_settings.font_size).x > 132.0:
		t.label_settings.font_size -= 1
	v.add_child(t)
	# Version 693 (12-critic review of 686, fix 2: "Curse tiles show only a name, LEVEL 1 and
	# OFF, so what each Curse does is hidden"): what it does, in two short lines at most, and
	# what it adds to the Curse Level in the altar's own words.
	# (Text size Big: as big on every card, and the card as tall as its words)
	var words := str(r.get("short", r.text))
	var fs := TextSize.size_for(16)
	if widest_word(no_widow(words), ThemeDB.fallback_font, fs) <= 124.0:
		words = no_widow(words)
	var fx := label(words, fs, Color(0.62, 0.6, 0.64) if locked else Color(0.86, 0.84, 0.9))
	fx.set_meta("fit_top", fs)
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fx.custom_minimum_size = Vector2(124, 0)
	fx.label_settings.line_spacing = -3
	v.add_child(fx)
	var pips := label("+%d %s" % [lv, "LEVEL" if lv == 1 else "LEVELS"], 14, tint if not on else red.lightened(0.2))
	chunky(pips.label_settings)
	pips.label_settings.outline_size = 3
	v.add_child(pips)
	var tag := label(str(r.get("lock", "PASS")) if locked else ("CURSED" if on else "OFF"), 17, GOLD.darkened(0.2) if locked else (red.lightened(0.15) if on else Color(0.58, 0.56, 0.6)))
	chunky(tag.label_settings)
	tag.label_settings.outline_size = 4
	v.add_child(tag)
	v.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(196.0, v.get_combined_minimum_size().y + 16.0))
	return b


## Red cracks over a curse card that is on: jagged lines from two edges, a dark core with a
## glowing red edge, seeded by the curse so each card cracks its own way.
## A REWARDS tile's progress (version 421): a rounded bar, or one pip per goal.
class TileBar extends Control:
	var col := Color.WHITE
	var ratio := 0.0
	var pips := 0
	var lit := 0
	var text := ""   # (v439) numbers written across the bar
	var edge := Color(0, 0, 0, 0)   # (v439) a thin rim round the trough
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(176, 14)
	func set_ratio(r: float) -> void:
		ratio = clampf(r, 0.0, 1.0)
		pips = 0
		queue_redraw()
	func set_pips(n: int, of: int) -> void:
		lit = n
		pips = of
		queue_redraw()
	func _draw() -> void:
		# (Dec 24 2026: an empty bar was black on the new dark walls, and could not be seen)
		var ink := Color(0.03, 0.02, 0.05, 0.85)
		var trough := _box(ink, 7)
		trough.border_color = Color(1, 1, 1, 0.24)
		trough.set_border_width_all(2)
		if pips > 0:
			var w := (size.x - (pips - 1) * 8.0) / pips
			for i in pips:
				var r := Rect2(Vector2(i * (w + 8.0), 0), Vector2(w, size.y))
				draw_style_box(trough, r)
				if i < lit:
					draw_style_box(_box(col, 7), r.grow(-3))
			return
		var full := Rect2(Vector2.ZERO, size)
		draw_style_box(trough, full)
		if edge.a > 0.0:
			var e := _box(Color(0, 0, 0, 0), 7)
			e.draw_center = false
			e.border_color = edge
			e.set_border_width_all(2)
			draw_style_box(e, full)
		if ratio > 0.0:
			var f := full.grow(-3)
			f.size.x = maxf(f.size.y, f.size.x * ratio)
			draw_style_box(_box(col, 5), f)
		if text != "":
			# v439: the numbers on the bar itself ("10,000 / 1,000,000"), white with an ink edge
			var font: Font = Hud.UI_FONT if Hud.UI_FONT else ThemeDB.fallback_font
			var fs := int(size.y * 0.7)
			var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := Vector2((size.x - tw) * 0.5, size.y * 0.5 + fs * 0.36)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Hud.INK)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	static func _box(c: Color, r: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(r)
		return sb


## v427: rays turning behind an epic card's badge.
class RarityBurst extends Control:
	var col := Color.WHITE
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (Dec 24 2026, Jesse: "Improve anything and everything that looks "cheesey"": it was
	# twelve flat paper rays; now a glow, with light that thins out to nothing on every side.)
	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.5
		var soft := U.soft_circle()
		draw_texture_rect(soft, Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color(col.lightened(0.25), 0.75))
		draw_texture_rect(soft, Rect2(c - Vector2.ONE * r * 0.6, Vector2.ONE * r * 1.2), false, Color(col.lightened(0.7), 0.6))
		for k in 9:
			var a := TAU * k / 9.0 + 0.21 * sin(k * 2.3)
			var far := r * (0.8 + 0.2 * sin(k * 1.7 + 0.6))
			var w := 0.13 + 0.05 * sin(k * 3.1)
			var hot := Color(col.lightened(0.6), 0.3 + 0.1 * sin(k * 2.1))
			var none := Color(hot, 0.0)
			var tip := c + Vector2.from_angle(a) * far
			for side: float in [-w, w]:   # (brightest down the ray's middle)
				draw_polygon(PackedVector2Array([c, tip, c + Vector2.from_angle(a + side) * far * 0.9]), PackedColorArray([hot, none, none]))


## v427: a cut gem in the rarity's colour on a rare or epic card's top corner.
class RarityGem extends Control:
	var col := Color.WHITE
	var big := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.42
		var top := c + Vector2(0, -r)
		var bot := c + Vector2(0, r)
		var lt := c + Vector2(-r * 0.86, -r * 0.18)
		var rt := c + Vector2(r * 0.86, -r * 0.18)
		var ink := Color(0.06, 0.03, 0.08)
		var o := r + 4.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -o), c + Vector2(o * 0.88, -o * 0.18), c + Vector2(0, o), c + Vector2(-o * 0.88, -o * 0.18)]), ink)
		draw_colored_polygon(PackedVector2Array([top, rt, c, lt]), col.lightened(0.45))
		draw_colored_polygon(PackedVector2Array([lt, c, bot]), col)
		draw_colored_polygon(PackedVector2Array([c, rt, bot]), col.darkened(0.3))
		draw_line(lt + Vector2(r * 0.25, -r * 0.1), top + Vector2(-r * 0.1, r * 0.3), Color(1, 1, 1, 0.8), 3.0)
		if big:   # a four-point sparkle on the epic gem
			var s := c + Vector2(r * 0.5, -r * 0.7)
			draw_texture_rect(U.soft_circle(), Rect2(s - Vector2.ONE * r * 0.7, Vector2.ONE * r * 1.4), false, Color(col.lightened(0.6), 0.8))
			for v: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:   # (thin points, not a plus sign)
				draw_colored_polygon(PackedVector2Array([s - v * r * 0.62, s + v.orthogonal() * r * 0.07, s + v * r * 0.62, s - v.orthogonal() * r * 0.07]), Color.WHITE)


## The ornaments on a blessing card's frame, by kind (version 420).
class KindFrame extends Control:
	var kind := ""
	var col := Color.WHITE
	var accent := Color.WHITE
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x
		var h := size.y - 6.0   # (the card's thick lip)
		var dark := Color(0.05, 0.03, 0.03)
		match kind:
			"bone":
				# a knuckle-bone knob at each corner and vertebrae down both sides
				for p: Vector2 in [Vector2(7, 7), Vector2(w - 7, 7), Vector2(7, h - 4), Vector2(w - 7, h - 4)]:
					draw_circle(p, 9.0, dark)
					draw_circle(p, 7.5, col)
					draw_circle(p + Vector2(-2.5, -1), 1.8, dark)
					draw_circle(p + Vector2(2.5, -1), 1.8, dark)
				for x: float in [2.0, w - 2.0]:
					for k in 4:
						var y := h * 0.42 + k * 15.0
						var r := Rect2(Vector2(x - 6, y - 5), Vector2(12, 10))
						draw_rect(r.grow(1.5), dark)
						draw_rect(r, col)
						draw_line(Vector2(x - 6, y + 5), Vector2(x + 6, y + 5), col.darkened(0.4), 2.0)
			"bolt":
				# arrowheads pointing out of each corner and fletching on both sides
				for c: Vector2 in [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
					var d := (Vector2(w * 0.5, h * 0.5) - c).normalized()
					var tip := c + d * 2.0
					var base := c + d * 20.0
					var n := Vector2(-d.y, d.x) * 9.0
					var tri := PackedVector2Array([tip, base + n, base - n])
					draw_colored_polygon(tri, dark)
					draw_colored_polygon(PackedVector2Array([tip + d * 2.0, base + n * 0.75 - d, base - n * 0.75 - d]), col)
				for x: float in [3.0, w - 3.0]:
					for k in 3:
						var y := h * 0.45 + k * 13.0
						var sx := 1.0 if x < w * 0.5 else -1.0
						draw_polyline(PackedVector2Array([Vector2(x - 6 * sx, y), Vector2(x, y + 7), Vector2(x + 6 * sx, y)]), dark, 6.0, true)
						draw_polyline(PackedVector2Array([Vector2(x - 6 * sx, y), Vector2(x, y + 7), Vector2(x + 6 * sx, y)]), col, 3.0, true)
			"flame":
				# flames licking up from the bottom of the card, tallest at the sides
				var hot := Color(1.0, 0.85, 0.35)
				for i in 9:
					var x := 10.0 + i * (w - 20.0) / 8.0
					var t: float = absf(float(i) - 4.0) / 4.0
					var tall := lerpf(8.0, 30.0, t * t)
					_tongue(Vector2(x, h + 2), tall, 8.0, dark.lerp(col, 0.25))
					_tongue(Vector2(x, h + 1), tall - 3.0, 6.0, col)
					_tongue(Vector2(x, h), (tall - 3.0) * 0.55, 3.2, hot)
				for x: float in [9.0, w - 9.0]:
					_tongue(Vector2(x, 12), 20.0, 7.0, col)
					_tongue(Vector2(x, 11), 11.0, 3.5, hot)
			"frost":
				# icicles hanging off the band and frost stars at the bottom corners
				for x: float in [12.0, 24.0, 36.0, w - 36.0, w - 24.0, w - 12.0]:
					var ln := 10.0 + 8.0 * fmod(x * 0.37, 1.0) + (6.0 if x < 15 or x > w - 15 else 0.0)
					draw_colored_polygon(PackedVector2Array([Vector2(x - 5, 40), Vector2(x + 5, 40), Vector2(x, 40 + ln)]), col)
				for p: Vector2 in [Vector2(12, h - 10), Vector2(w - 12, h - 10)]:
					for a in 3:
						var v := Vector2.from_angle(a * PI / 3.0) * 9.0
						draw_line(p - v, p + v, col, 2.5, true)
			"moon", "yule":
				for p: Vector2 in [Vector2(11, 11), Vector2(w - 11, 11), Vector2(11, h - 8), Vector2(w - 11, h - 8)]:
					draw_circle(p, 10.0, dark)
					if kind == "moon":
						draw_circle(p, 8.0, Color(1.0, 0.82, 0.7))
						draw_circle(p + Vector2(3.5, -2.5), 7.0, dark)
					else:
						for a in 3:
							var v := Vector2.from_angle(a * PI / 3.0) * 7.5
							draw_line(p - v, p + v, Color(0.9, 1.0, 0.95), 2.5, true)
			"lantern":
				# a paper lantern hung in each corner
				for p: Vector2 in [Vector2(13, 15), Vector2(w - 13, 15), Vector2(13, h - 17), Vector2(w - 13, h - 17)]:
					EventArt.draw_lantern(self, p, 30.0, 0.35)
			"hero":
				# gold filigree corners with a gem in the hero's own colour, gems down the sides
				for c: Vector2 in [Vector2(0, 0), Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
					var sx := 1.0 if c.x == 0.0 else -1.0
					var sy := 1.0 if c.y == 0.0 else -1.0
					var o := c + Vector2(6 * sx, 6 * sy)
					for lw: float in [7.0, 3.5]:
						var cc := dark if lw > 5.0 else col
						draw_polyline(PackedVector2Array([o + Vector2(0, 30 * sy), o, o + Vector2(30 * sx, 0)]), cc, lw, true)
					var g := o + Vector2(6 * sx, 6 * sy)
					var gem := PackedVector2Array([g + Vector2(0, -7), g + Vector2(7, 0), g + Vector2(0, 7), g + Vector2(-7, 0)])
					draw_colored_polygon(gem, col)
					draw_colored_polygon(PackedVector2Array([g + Vector2(0, -4.5), g + Vector2(4.5, 0), g + Vector2(0, 4.5), g + Vector2(-4.5, 0)]), accent)
				for x: float in [3.0, w - 3.0]:
					var g := Vector2(x, h * 0.55)
					draw_colored_polygon(PackedVector2Array([g + Vector2(0, -9), g + Vector2(6, 0), g + Vector2(0, 9), g + Vector2(-6, 0)]), col)
					draw_colored_polygon(PackedVector2Array([g + Vector2(0, -6), g + Vector2(3.5, 0), g + Vector2(0, 6), g + Vector2(-3.5, 0)]), accent)
	func _tongue(base: Vector2, tall: float, half: float, c: Color) -> void:
		if tall <= 1.0:
			return
		draw_colored_polygon(PackedVector2Array([base + Vector2(-half, 0), base + Vector2(-half * 0.6, -tall * 0.45),
			base + Vector2(0, -tall), base + Vector2(half * 0.6, -tall * 0.45), base + Vector2(half, 0)]), c)


class CurseCracks extends Control:
	var seed_from := ""
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true   # (the cracks stay on their card)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(seed_from)
		for k in 3:
			var p := Vector2(rng.randf_range(0.1, 0.9) * size.x, 0.0) if k != 1 else Vector2(size.x, rng.randf_range(0.3, 0.8) * size.y)
			if k == 2:
				p = Vector2(0.0, rng.randf_range(0.5, 0.95) * size.y)
			var dir := (size * 0.5 - p).normalized()
			var pts := PackedVector2Array([p])
			var w := 4.0
			for i in 6:
				dir = dir.rotated(rng.randf_range(-0.7, 0.7))
				p += dir * rng.randf_range(12.0, 24.0)
				p = p.clamp(Vector2(4, 4), size - Vector2(4, 4))
				pts.append(p)
			for i in pts.size() - 1:
				var f := 1.0 - float(i) / pts.size()
				draw_line(pts[i], pts[i + 1], Color(1.0, 0.2, 0.15, 0.45), (w + 4.0) * f, true)
				draw_line(pts[i], pts[i + 1], Color(0.12, 0.0, 0.0, 0.9), w * f, true)
				draw_line(pts[i], pts[i + 1], Color(1.0, 0.55, 0.35, 0.8), maxf(1.0, w * f * 0.3), true)
				if i == 2:
					var br := pts[i] + dir.rotated(1.2) * 18.0
					draw_line(pts[i], br, Color(1.0, 0.25, 0.15, 0.6), 2.0, true)


## One Armory or Vault card (version 225): the picture, the name with its level dots, the
## words (they wrap, and the card grows to hold them: they spilled out before) and, on the
## right, the price or what it is now. A PanelContainer holds the button and the words on
## top of it, so the card is always as tall as its words.
func _shop_card(r: Dictionary, coins: int) -> Control:
	var have: bool = int(r.cost) < 0
	var afford: bool = not have and int(r.cost) <= coins
	var blessing: Dictionary = r.get("vault", {})
	var vault := not blessing.is_empty()
	var pic: Array = ARMORY_ICONS.get(str(r.id), ["", GOLD])
	var accent: Color = Upgrades.color(blessing) if vault else pic[1]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var bg := Color(0.08, 0.07, 0.1, 0.96) if have else Color(0.14, 0.11, 0.18, 0.98)
	var edge := GOLD if afford else (Color(0.4, 0.62, 0.45, 0.45) if have else Color(0.42, 0.37, 0.48, 0.65))
	var b := button("", 20, bg, edge)
	b.custom_minimum_size = Vector2(0, 84)
	(b.get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(3 if afford else 2)
	var id := str(r.id)
	if r.get("open", false):
		_shop_tap(b, func(): drops_pressed.emit())   # (v606: FULL opens the waiting drops)
	else:
		_shop_tap(b, func(): armory_buy.emit(id))
	card.add_child(b)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	m.add_child(h)
	var icon := BlessingIcon.new()
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if vault:
		icon.show_for(blessing)
	else:
		icon.show_icon(str(pic[0]), "bone", accent)
	h.add_child(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	h.add_child(texts)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	texts.add_child(top)
	var t := label(str(r.title), 22, accent.lightened(0.25) if not have or vault else Color(0.78, 0.95, 0.78), HORIZONTAL_ALIGNMENT_LEFT)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(t)
	if int(r.max) > 1:
		top.add_child(_level_dots(int(r.level), int(r.max), accent))
	var d := label(str(r.text), 16, Color(0.8, 0.79, 0.86) if not have else Color(0.68, 0.67, 0.74), HORIZONTAL_ALIGNMENT_LEFT)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	even(d)   # (v617: "...rides your / shoulder." left one word alone)
	texts.add_child(d)
	if have:
		var done: String = r.get("done", "IN RUNS" if vault else ("OWNED" if int(r.max) <= 1 else "MAX"))
		var green := Color(0.55, 0.95, 0.6)
		h.add_child(_shop_chip(done, green if r.get("done", "") == "" or r.get("open", false) else Color(0.75, 0.72, 0.8)))
	else:
		h.add_child(_price_pill(int(r.cost), afford))
	return card


## The level dots after an upgrade's name: lit ones in its colour, the rest dark.
static func _level_dots(level: int, most: int, col: Color) -> Control:
	var p := Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(most * 15 - 3, 16)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.draw.connect(func():
		for i in most:
			var c := Vector2(6 + i * 15, p.size.y * 0.5)
			p.draw_circle(c, 6.5, INK)
			if i < level:
				p.draw_circle(c, 5.0, col)
				p.draw_circle(c + Vector2(-1.5, -1.8), 1.6, Color(1, 1, 1, 0.55))
			else:
				p.draw_circle(c, 5.0, Color(0.24, 0.22, 0.28)))
	return p


## A price on a card: a coin and the number in a raised gold pill (grey if you can't pay).
func _price_pill(cost: int, afford: bool) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.4, 0.25, 0.04) if afford else Color(0.17, 0.15, 0.2)
	sb.border_color = GOLD if afford else Color(0.38, 0.35, 0.42)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 9
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(96, 0)   # the prices line up down the list
	var l := coin_row(22, p, true)
	(l.get_parent() as HBoxContainer).add_theme_constant_override("separation", 6)
	l.text = thousands(cost)
	if not afford:
		l.label_settings.font_color = Color(0.62, 0.58, 0.62)
		(l.get_parent().get_child(0) as Control).modulate = Color(1, 1, 1, 0.55)
	return p


## What a card is now, in a small outlined chip: IN RUNS, MAX, OWNED, TOMORROW...
func _shop_chip(text: String, col: Color) -> Label:
	var l := label(text, 16, col)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.12)
	sb.border_color = Color(col, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	l.add_theme_stylebox_override("normal", sb)
	return l


## (fix 6) the moving hand, for a newcomer's first room; show_hint("") puts it away too.
func show_hand(verb: String) -> void:
	if _hand != null:
		_hand.start(verb)


## (repair 19i) the hand is still teaching: not yet two lifts.
func hand_running() -> bool:
	return _hand != null and _hand.running()


func show_hint(text: String) -> void:
	if text == "" and _hand != null:
		_hand.stop()
	_hint.text = text
	# Version 373: the standing hint is one line too, shrunk until it fits the phone.
	var font := _hint.label_settings.font if _hint.label_settings.font else _hint.get_theme_font("font")
	var room := minf(get_viewport().get_visible_rect().size.x - 28.0, TIP_WIDE) - 36.0
	var fs := 27
	while fs > 20 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + _hint.label_settings.outline_size * 2.0 > room:
		fs -= 1
	_hint.label_settings.font_size = fs
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	var half := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 60.0, room + 36.0) * 0.5
	_hint.offset_left = -half
	_hint.offset_right = half
	_hint.offset_top = -198
	_hint.offset_bottom = -158
	_hint_on = text != ""
	_hint.visible = _hint_on and not _tip.visible


var _hint_on := false


## `score` counts up from zero on the end screen; `best` is the best score before this run.
## `offer` swaps the tap line for the Crypt Pass offer (after the last free floor).
func show_end(v: bool, victory := false, stats := "", tap_text := "Tap to try again", buttons := false, score := -1, best := 0, offer := false) -> void:
	if v:
		_callout_queue.clear()   # v216: old words never show over the next screen
		_park_toast()   # v218: a toast that started just before never stays on top
	# The run's top bar would show through the end screen: hide it while it's up.
	if v and not _end_box.visible:
		_hud_before_end = _safe.visible
		_safe.visible = false
	elif not v and _end_box.visible:
		_safe.visible = _hud_before_end
	_end_box.visible = v
	if v:
		_hide_phase()
		refresh_looks_badge()   # NEW LOOKS and UPGRADE, with this run's coins counted
	_end_offer.visible = v and offer
	_end_offer_back.text = "SAVE AND QUIT"   # (the Free Dive's says set_offer_back; v436 copy pass: was "BACK TO TITLE  (RUN SAVED)")
	if offer and Store.instance:
		# v218 (review 4): one priced button ("GET THE CRYPT PASS" had no price).
		# Play's own price in the player's currency; the US price only on the test build.
		var pr := Store.instance.price if Store.instance.price != "" else ("" if Store.can_buy() else Store.FALLBACK_PRICE)
		var deal := Store.deal_now()
		if not deal.is_empty():
			pr = str(deal.price)   # version 279: the Early Access Deal's price, its ribbon above
		_end_get_pass.text = ("UNLOCK FLOOR 6+  " + pr).strip_edges()
	_show_deal(_end_deal)
	_end_deal.visible = _end_deal.visible and v and offer
	_end_loop.visible = false
	_end_prizes.clear()
	_end_bones.stop()
	var big := v and victory and not offer and not end_hero_def.is_empty()
	_end_hero_box.visible = big
	_end_hero.set_active(big)
	_end_mug.visible = big and end_mug > 0
	if _end_mug.visible:
		_end_mug.texture = load(Weekly.MUG_PIC % end_mug)
		_end_mug_name.text = Weekly.MUGS[end_mug]
		_end_mug_name.label_settings.font_color = Weekly.MUG_COLS[end_mug]
		_end_mug.scale = Vector2.ZERO
		var tone := 0.86 + 0.1 * end_mug
		var tw := _end_mug.create_tween()
		tw.tween_interval(0.7)
		tw.tween_callback(func(): Sfx.play("upgrade", 0.7, tone))
		tw.tween_property(_end_mug, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	end_mug = 0
	if big:
		_end_hero.front_turn = 0.6 if str(end_hero_def.get("id", "")) == "knight" else 0.0
		_end_hero.show_hero(end_hero_def)
		_end_hero.emote(end_hero_def.get("emote", ["Cheer"]))
	# (745 review fix 4, "the death screen is a plain text block: no coin icon, no count-up"):
	# a death with its buttons gets the number tiles and the coin payout too
	var paid_end := victory or buttons
	_end_tiles.visible = v and paid_end and not offer
	end_hero_def = {}
	# (v446: after a win the purse shows, top left, the coins you had before this run; the
	# COINS tile pays this run's into it once it has counted up)
	if v:
		_end_box.move_child(_payout, -1)
		_payout.reset(Game.coins - Game.run_coins if paid_end and not offer and Game.run_coins > 0 else -1)
		# (v456, review of 446 fix 10: the coins fly at once, not after the score and three
		# tiles have counted, 2.5 s in)
		_pay_wait = PAY_AFTER if paid_end and not offer and Game.run_coins > 0 else -1.0
		_pay_full = _pay_wait >= 0.0
	else:
		_payout.land_all()
	if not v:
		end_hide_best = false
		_drops.visible = false   # (never left over a run that's starting)
		if _pass_card.visible:
			show_pass_card(false)
		return
	_end_score.visible = score >= 0
	_end_best.visible = score >= 0
	_end_target = maxi(score, 0)
	_end_best_value = best
	_end_count = 0.0 if score >= 0 else -1.0
	_end_score.text = "SCORE  0"
	_end_best.text = ""
	_set_end_tap(tap_text)
	_copy_button.text = "COPY REPORT"
	# A tool for balancing the game, only for players who chose to send reports.
	_copy_button.visible = _reports_on
	_end_tap.visible = not buttons and not offer
	_end_buttons.visible = buttons
	var quiet := v and buttons and end_quiet and not victory
	for b: Button in [_end_heroes_btn, _end_armory_btn, _end_title_btn]:
		if not b.has_meta("fs"):   # (each button's own size, kept to put back)
			b.set_meta("fs", b.get_theme_font_size("font_size"))
			b.set_meta("min", b.custom_minimum_size)
		var m: Vector2 = b.get_meta("min")
		b.custom_minimum_size = Vector2(m.x * 0.8, m.y * 0.8) if quiet else m
		b.add_theme_font_size_override("font_size", int(b.get_meta("fs")) - (5 if quiet else 0))
	if not v:
		end_quiet = false
	if v and buttons:
		refresh_looks_badge.call_deferred()   # (after the run's mastery is saved)
	_end_title_button.visible = false
	_end_pass.visible = false
	if _pass_card.visible:
		show_pass_card(false)
	_share_button.visible = false
	_share_card.visible = false
	_end_spacer.custom_minimum_size.y = 100.0 if not buttons else 24.0
	if victory and not offer:
		_end_spacer.custom_minimum_size.y = 12.0   # v388: the hero and the tiles take that room
	_end_title.text = "VICTORY" if victory else "YOU DIED"
	# Version 219 (review 4 fix 19): after a fall TRY AGAIN is the one bright button; the
	# Bone Drop button goes quiet (slate) so the two don't fight. After a win it stays gold.
	paint(_end_drop, "gold" if victory else "slate")
	set_glow(_end_box, "victory" if victory else "death")
	_end_title.label_settings.font_color = Color(1, 0.85, 0.4) if victory else Color(0.9, 0.2, 0.2)
	# Version 213 (hardest review fix #13): after a fall, what hurt most shows at once (a fast
	# TRY AGAIN never saw it after the score's count-up), and a score of 0 isn't shown.
	if not victory:
		_end_score.visible = score > 0
		_end_best.visible = score > 0
		if score <= 0:
			_end_count = -1.0
	# Version 216 (review 2 fix #3): at the end of the free game the score is shown whole and
	# the text (which opens with what the Crypt Pass gives) comes at once, not after a count-up.
	if offer and score >= 0:
		_end_count = -1.0
		_end_score.text = "SCORE  " + thousands(score)
		_end_best.text = "Best  " + thousands(maxi(best, score))
	if end_hide_best:
		_end_best.visible = false
	# Dec 22 2026: a rematch is about its time, so the time stands where the score does.
	if not end_big.is_empty():
		_end_score.visible = true
		_end_score.text = str(end_big[0])
		_end_best.visible = true
		_end_best.text = str(end_big[1])
		_end_best.label_settings.font_color = Color(1, 0.8, 0.3) if end_big[2] else Color(0.8, 0.78, 0.7)
		if end_big[2]:
			Sfx.play("upgrade", 0.6)
		end_big = []
	_end_close.show_call(end_close if not victory else {})
	end_close = {}
	_start_tally(stats, score >= 0 and victory and not offer)
	_end_goal.visible = false
	_end_mastery.visible = false
	_mastery_wanted = false
	_end_looks.visible = false
	_fit_end_soon()


var end_close := {}   # how close the fall was (CloseCall.show_call), for the next show_end
var _end_close: CloseCall
var end_big: Array = []   # [the big number, the line under it, whether it is a new best], for the next show_end

## The end screen's line after an event run (Game: any tap goes back to the event screen).
## Build 979: a look put on while the win screen is up (WEAR IT on a Feat) shows on it at once.
func dress_end_hero(def: Dictionary) -> void:
	if _end_box.visible and _end_hero_box.visible:
		_end_hero.show_hero(def)
		_end_hero.emote(def.get("emote", ["Cheer"]))


const EVENT_TAP := "Tap to return to the event"


## What the green button at the end of a win says, for each "Tap to ..." line of Game's.
const END_TAPS := {EVENT_TAP: "BACK TO EVENT", "Tap to fight again": "FIGHT AGAIN", "Tap to rush again": "RUSH AGAIN",
	"Tap for another Quick Play": "PLAY AGAIN", "Tap to try for a better score": "PLAY AGAIN", "Tap to return to the title": "BACK TO TITLE"}
var _end_tap_button := false   # (it is a button: only a tap on it goes on)

## The end screen's way on. Going deeper after a win is the main way on, so it looks like a
## bright button (DESCEND TO FLOOR 3) instead of a faint line.
## Build 979 (thirty new players: a tap 10 px above OPEN 2 BONE DROPS began another Quick
## Play): it is a button in every win now, and only a tap on it goes on.
func _set_end_tap(tap_text: String) -> void:
	# Version 221 (v219 review): the end of a Queen Hunt or a Blood Moon run had only a faint
	# "Tap to return to the title"; it is now a green BACK TO EVENT button (to the road and
	# the next Hunt).
	var deeper := tap_text.begins_with("Tap to descend") or END_TAPS.has(tap_text)
	_end_tap_button = deeper
	_end_tap.text = str(END_TAPS.get(tap_text, tap_text.replace("Tap to descend", "DESCEND").to_upper())) if deeper else tap_text
	(_end_tap as Pulse).low = 0.85 if deeper else 0.1
	# Version 147: the green DESCEND button is the main way on, so it is big (about 96 px,
	# 73 dp on a phone; was about 66) with bigger letters.
	_end_tap.label_settings.font_size = 36 if deeper else 30
	_end_tap.custom_minimum_size = Vector2(400, 96) if deeper else Vector2.ZERO
	_end_tap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_tap.autowrap_mode = TextServer.AUTOWRAP_OFF if deeper else TextServer.AUTOWRAP_WORD_SMART
	_end_tap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if deeper else Control.SIZE_FILL
	if deeper:
		var sb := StyleBoxFlat.new()   # the chunky green "go" look of the buttons (paint)
		sb.bg_color = ROLES.green[0]
		sb.border_color = ROLES.green[1]
		sb.set_corner_radius_all(18)
		sb.set_border_width_all(3)
		sb.border_width_bottom = 9
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(0, 4)
		sb.content_margin_left = 40
		sb.content_margin_right = 40
		sb.content_margin_top = 16
		sb.content_margin_bottom = 16
		_end_tap.add_theme_stylebox_override("normal", sb)
	else:
		_end_tap.remove_theme_stylebox_override("normal")


## The end screen's Hero Mastery bar, filling with this run's points (`info` from
## Game._bank_mastery; {} hides it).
func show_mastery(info: Dictionary) -> void:
	_end_mastery.visible = not info.is_empty() and _end_box.visible
	if _end_mastery.visible:
		_end_mastery.play(info)
	# A level reached this run: a button that shows the hero wearing what it unlocked.
	_end_looks_for = {}
	if _end_mastery.visible:
		for l: Dictionary in info.get("levels", []):
			var n := HeroStyle.level_items(str(info.id), int(l.level)).size()
			if n > 0:
				_end_looks_for = {"id": info.id, "level": int(l.level), "n": n}
	_mastery_wanted = _end_mastery.visible
	_end_looks.visible = not _end_looks_for.is_empty() and not _end_prizes.has_kind("mastery")
	if _end_looks.visible:
		var n := int(_end_looks_for.n)
		_end_looks.text = "SEE %d NEW LOOK%s" % [n, "" if n == 1 else "S"]
	_fit_end_soon()


## The Mastery screen for hero `id` (mastery_screen.gd), filled from `cfg`.
## `coins` for Training (-1 hides it).
func open_mastery(cfg: ConfigFile, id: String, coins := -1) -> void:
	_mastery.open_hero(cfg, id, coins)


## After a Training: the bar fills from `before`, levels reached named on the way.
func mastery_trained(cfg: ConfigFile, id: String, before: int, coins: int, levels: Array) -> void:
	_mastery.trained(cfg, id, before, coins, levels)


## The Feats screen (feats_screen.gd), over the Style screen.
## The big reveal for Feats won this run (drop_screen.gd reveal_feats).
func reveal_feats(list: Array) -> void:
	# Version 217 (review 3 fix #4): the big reveal shows these Feats, so their toasts go,
	# and a toast already on screen is put away (it stayed on top of the reveal).
	var names := []
	for it: Dictionary in list:
		names.append(str(it.get("name", "")))
	var keep := []
	for q: Array in _toast_queue:
		if not str(q[0]) in names:
			keep.append(q)
	_toast_queue = keep
	_park_toast(names)
	_drops.reveal_feats(list)
	if not _toast_busy and not _toast_queue.is_empty():
		_next_toast()


## Build 981: everything this run won, as cards on its end screen (end_prizes.gd).
func show_prizes(list: Array, heading: String) -> void:
	var names := []
	for it: Dictionary in list:
		names.append(str(it.get("feat", "")))
	_toast_queue = _toast_queue.filter(func(q): return not str(q[0]) in names)   # (as in reveal_feats)
	_park_toast(names)
	_end_prizes.show_list(list, heading, _end_hero_box.visible, _end_box.size.x >= 720.0)
	_fit_end_soon()


func _open_prize(it: Dictionary) -> void:
	if it.kind == "drops":
		drops_pressed.emit()
	elif it.kind == "mastery":
		see_looks.emit(str(it.hero), int(it.level))
	else:
		prize_opened.emit(it)


func prizes_shown() -> bool:
	return _end_prizes.visible and _end_box.visible


func refresh_prizes(is_on: Callable, said := "") -> void:
	_end_prizes.refresh(is_on, said)


## Whether the end screen has its hero standing on it (a look can be tried on right there).
func end_hero_shown() -> bool:
	return _end_box.visible and _end_hero_box.visible


## A light event's own outfit, claimed on its screen: the same big reveal, then that screen again.
var _light_after := false

func reveal_light(it: Dictionary) -> void:
	_light_after = true
	_light_box.visible = false
	_light_picture("")
	reveal_feats([it])


## The Bone Bazaar's preview of a look (drop_screen.gd show_offer), and after buying it.
func show_offer(o: Dictionary) -> void:
	_drops.show_offer(o)


func offer_bought(coins_left: int) -> void:
	_drops.offer_bought(coins_left)


func open_feats(cfg: ConfigFile, id: String) -> void:
	_feats.open_screen(cfg, id)


## True while a full-screen, opaque menu covers the dungeon (Style, Feats, Mastery, Bone
## Drops, Heroes...): the game then stops drawing the 3D world behind it (battery and heat).
## Version 131: every menu with the lit crypt wall (MenuBackdrop) is solid, so Modes, the
## Daily Crypt, Omens, Feedback, the Bone Road and the reports question count too.
func covers_world() -> bool:
	return _style.visible or _feats.visible or _form_book.visible or _relics.visible or _relic_won.visible or _mastery.visible or _drops.visible or _heroes_box.visible \
			or (_rewards_box != null and _rewards_box.visible) or _armory_box.visible or _records_box.visible or (_today_box != null and _today_box.visible) \
			or _pass_box.visible or _modes_box.visible or _daily_box.visible or _omen_box.visible \
			or _fb_box.visible or _road.visible or _ask_box.visible or _rem_box.visible or _event.visible or _splash.visible \
			or (_leaders != null and _leaders.visible) or light_visible() or pass_lost_visible() or give_up_visible()


func feats_visible() -> bool:
	return _feats.visible


func close_feats() -> void:
	_feats.close()


## The Book of Forms (form_book.gd), from the tavern.
func open_form_book(cfg: ConfigFile, id: String) -> void:
	_form_book.open_book(cfg, id)


func form_book_visible() -> bool:
	return _form_book.visible


func close_form_book() -> void:
	_form_book.close()


## The relics (build 962): their screen, from the stand in the tavern, and the moment one is won.
func open_relics(cfg: ConfigFile) -> void:
	_relics.open_for(cfg)


func refresh_relics(cfg: ConfigFile) -> void:
	_relics.refresh(cfg)


func relics_visible() -> bool:
	return _relics.visible


func close_relics() -> void:
	_relics.close()


func show_relic_won(r: Dictionary, n: int, again: bool, note := "", go := "") -> void:
	hero_quiet()
	_relic_won.move_to_front()
	_relic_won.open_for(r, n, again, note)
	_relic_won.quick = go != ""
	if go != "":
		_relic_won._go.text = go   # (looked at from the end screen's shelf: it is the player's already)


func relic_won_visible() -> bool:
	return _relic_won != null and _relic_won.visible


func relic_won_back() -> void:
	_relic_won.back()


## The hero the Style screen is open for ("" when it's closed).
func style_hero() -> String:
	return _style.hero_id() if _style.visible else ""


## A Feat just done: a gold and cyan card drops in at the top, names it and the look it won,
## and goes after a few seconds (it never stops play).
## Feats done close together (a boss kill can finish four at once) wait their turn: one
## toast and one sound each, about 2.5 seconds apart.
var _toast_queue: Array = []
var _toast_busy := false


func feat_toast(feat_name: String, look: String) -> void:
	_toast_queue.append([feat_name, look])
	if not _toast_busy:
		_next_toast()


## Version 218: a Feat toast never covers the action or a screen that asks for a choice:
## a fight with enemies left, a card pick, a room change, the win celebration, a victory,
## an end or Pass screen, the Bone Drop / Feat reveal or the event splash. It waits.
func _toast_held() -> bool:
	if Game.state in [Game.State.PLAYING, Game.State.PAUSED] \
			and (Game.alive_enemies > 0 or Game._cleared_serial != Game._room_serial):
		return true   # the whole fight, waves and all, until the room is cleared
	if Game.state in [Game.State.VICTORY, Game.State.UPGRADE, Game.State.TRANSITION] or Game._celebrating:
		return true
	return _drops.visible or (_end_box != null and _end_box.visible) \
		or (_pass_box != null and _pass_box.visible) or (_splash != null and _splash.visible)


## Version 218: puts away a toast already on screen (it started a moment before a screen
## opened) and keeps its Feat at the front of the queue for later, unless it is in `skip`.
func _park_toast(skip := []) -> void:
	if _toast == null or not _toast.visible:
		return
	if _toast_tween:
		_toast_tween.kill()
	_toast.visible = false
	if not _toast_name.text in skip:
		_toast_queue.push_front([_toast_name.text, _toast_look.text.trim_prefix("New look: ")])
	_toast_busy = false
	_resume_toasts.call_deferred()   # after the screen is up, so it waits for it


func _resume_toasts() -> void:
	if not _toast_busy and not _toast_queue.is_empty():
		_next_toast()


func _next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	_toast_busy = true
	# Version 218: one rule, checked again after every wait (the old two loops ran one after
	# the other, so a toast held by the end screen could drop into the next fight).
	while _toast_held():
		await get_tree().create_timer(0.3, false).timeout
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	var item: Array = _toast_queue.pop_front()
	_show_toast(str(item[0]), str(item[1]))
	Sfx.play("victory", 0.6, 1.2)


func _show_toast(feat_name: String, look: String) -> void:
	if _toast == null:
		_toast = PanelContainer.new()
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.12, 0.16, 0.94)
		sb.border_color = Color(0.5, 0.95, 1.0)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(16)
		sb.content_margin_left = 22
		sb.content_margin_right = 22
		sb.content_margin_top = 8
		sb.content_margin_bottom = 10
		sb.shadow_color = Color(0.3, 0.9, 1.0, 0.35)
		sb.shadow_size = 12
		_toast.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		_toast.add_child(v)
		v.add_child(label("FEAT COMPLETE", 18, Color(0.5, 0.95, 1.0)))
		_toast_name = label("", 32, GOLD)
		v.add_child(_toast_name)
		_toast_look = label("", 19, Color(0.9, 0.95, 1.0))
		v.add_child(_toast_look)
		# One line each (wrapping labels have no width of their own and would stretch it).
		for l: Label in v.get_children():
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
		_toast.custom_minimum_size = Vector2(400, 0)
		add_child(_toast)
	_toast_name.text = feat_name
	_toast_look.text = "New look: " + look
	var vw := get_viewport().get_visible_rect().size.x
	_toast.custom_minimum_size.x = minf(400.0, vw - 32.0)
	_toast.size = Vector2.ZERO
	_toast.reset_size()
	# Version 121: it slides down from the top edge to just under the corner buttons (title)
	# or the room name and boss bar (a run), never over the hero's face.
	var top := float(_safe.get_theme_constant("margin_top")) if _safe else 0.0
	var y := top + (96.0 if Game.state == Game.State.TITLE else 150.0)
	_toast.position = Vector2((vw - _toast.size.x) * 0.5, -_toast.size.y - 8.0)
	_toast.pivot_offset = _toast.size * 0.5
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast.scale = Vector2.ONE
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween().set_ignore_time_scale(true)
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.parallel().tween_property(_toast, "position:y", y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(2.4 if _toast_queue.is_empty() else 1.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(func():
		_toast.visible = false
		_next_toast())


func close_mastery() -> void:
	_mastery.visible = false


## Round-6 next fix 2d (critic, first time: "a new player meets 15+ made-up words in the first
## menus"; "give each screen a one-line 'what is this?' the first time it opens"): the first
## time a screen with words of its own opens, a card slides down over its top for a few
## seconds and says what the screen is for, in plain words. Once per screen, and only in a
## player's first EXPLAIN_RUNS runs (veterans know the screens). Taps go through it, and it
## goes when its screen closes.
const EXPLAIN_RUNS := 30
const EXPLAIN_TIME := 6.0
var _explain: PanelContainer = null
var _explain_title: Label
var _explain_line: Label
var _explain_tw: Tween
var _explain_for: Control = null
var _explain_at := 0


## The card's title and line for screen `key`, or [] when it has none.
static func explain_text(key: String) -> Array:
	match key:
		"daily":
			return ["DAILY CRYPT", "The same 3 floors, hero and rules for everyone today. Your first run is the Official one: it counts toward the Week Chest."]
		"rewards":
			return ["REWARDS", "All free. Today's goals pay coins, every room you clear adds a bone to the Bone Road, Bone Drops are surprise chests, and Feats win looks."]
		"event":
			var e := Events.current()
			if e.is_empty():
				return []
			return [str(e.name), "A %d-day event. Event runs and the %s earn %s for the event road, whose prizes end in the %s." % [
				int(e.days), Events.word("hunt", e), Events.word("shards", e), Events.word("set", e)]]
	return []


## Shows screen `key`'s card if this player hasn't seen it yet. `screen`: the screen it
## belongs to (the card goes when that screen is hidden).
## `over`: the card comes up from below and stands just over this button instead (build 979:
## at the top of Rewards it lay over the screen's own name and the tops of its tiles).
var _explain_over: Control = null
var _rw_close: Button

func explain_once(key: String, screen: Control, over: Control = null) -> void:
	var t := Hud.explain_text(key)
	if t.is_empty():
		return
	var cfg := Game._load_save()
	if bool(cfg.get_value("tips", "seen_" + key, false)):
		return
	cfg.set_value("tips", "seen_" + key, true)
	Game.write_save(cfg)
	if Game.record(cfg, "runs") >= EXPLAIN_RUNS:
		return
	if _explain == null:
		_explain = PanelContainer.new()
		_explain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.05, 0.1, 0.96)
		sb.border_color = GOLD
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(16)
		sb.content_margin_left = 22
		sb.content_margin_right = 22
		sb.content_margin_top = 8
		sb.content_margin_bottom = 12
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = 12
		_explain.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 2)
		_explain.add_child(v)
		var kick := label("WHAT IS THIS?", 17, Color(0.8, 0.75, 0.9))
		v.add_child(kick)
		_explain_title = label("", 30, GOLD)
		v.add_child(_explain_title)
		_explain_line = label("", 21, Color(0.95, 0.93, 1.0))
		_explain_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(_explain_line)
		add_child(_explain)
	move_child(_explain, get_child_count() - 1)   # over the screen that just opened
	_explain_for = screen
	_explain_at = Time.get_ticks_msec()
	_explain_title.text = str(t[0])
	_explain_title.visible = over == null   # (the screen's own name stands clear of it)
	_explain_line.text = str(t[1])
	_explain_over = over
	# (over a button of the screen's, a tap on the card is a tap on the card)
	_explain.mouse_filter = Control.MOUSE_FILTER_STOP if over != null else Control.MOUSE_FILTER_IGNORE
	_fit_explain()
	_explain_slide(0.0)
	_explain.visible = true
	_explain.modulate.a = 0.0
	if _explain_tw:
		_explain_tw.kill()
	_explain_tw = create_tween().set_ignore_time_scale(true)
	_explain_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_explain_tw.tween_interval(0.35)   # (after the screen's own opening)
	_explain_tw.tween_property(_explain, "modulate:a", 1.0, 0.15)
	_explain_tw.parallel().tween_method(_explain_slide, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_explain_tw.tween_interval(EXPLAIN_TIME)
	_explain_tw.tween_property(_explain, "modulate:a", 0.0, 0.3)
	_explain_tw.tween_callback(func(): _explain.visible = false)
	# (the first card's words wrap only once the container has laid them out: measured again
	# a frame later, or the card stood far taller than its words)
	await get_tree().process_frame
	if is_instance_valid(_explain):
		_explain.reset_size()


## The card `k` of the way (0 to 1) from off the screen to its place.
func _explain_slide(k: float) -> void:
	if is_instance_valid(_explain_over):
		var vh := get_viewport().get_visible_rect().size.y
		_explain.position.y = lerpf(vh + 8.0, _explain_over.get_global_rect().position.y - 12.0 - _explain.size.y, k)
		return
	var top := float(_safe.get_theme_constant("margin_top")) if _safe else 0.0
	_explain.position.y = lerpf(-_explain.size.y - 8.0, top + 14.0, k)


## The card as wide as the screen allows, in its middle.
func _fit_explain() -> void:
	var vw := get_viewport().get_visible_rect().size.x
	var w := minf(680.0, vw - 32.0)
	_explain.custom_minimum_size = Vector2(w, 0)
	_explain_line.custom_minimum_size.x = w - 44.0
	_explain.size = Vector2.ZERO
	_explain.reset_size()
	_explain.position.x = (vw - w) * 0.5


func _explain_tick() -> void:
	if _explain != null and _explain.visible and (_explain_for == null or not is_instance_valid(_explain_for) \
			or not _explain_for.is_visible_in_tree() or _explain_covered()):
		if _explain_tw:
			_explain_tw.kill()
		_explain.visible = false


## Another whole screen was opened over the card's own (TODAY'S GOALS, the Bone Road or a Bone
## Drop from REWARDS): the card stayed up there, over that screen's title and first lines.
func _explain_covered() -> bool:
	if _explain_for.get_parent() != self:
		return false
	for i in range(_explain_for.get_index() + 1, get_child_count()):
		var c := get_child(i) as ColorRect
		if c != null and c.visible and c.color.a > 0.8 and c.modulate.a > 0.5 and c.size.y >= size_y() * 0.9:
			return true
	return false


func size_y() -> float:
	return get_viewport().get_visible_rect().size.y


func _explain_away() -> void:
	if _explain_tw:
		_explain_tw.kill()
	_explain_tw = create_tween().set_ignore_time_scale(true)
	_explain_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_explain_tw.tween_property(_explain, "modulate:a", 0.0, 0.2)
	_explain_tw.tween_callback(func(): _explain.visible = false)


## The Style screen for hero `id` (style_screen.gd). The Heroes screen's pedestal stops
## drawing underneath it.
func open_style(cfg: ConfigFile, id: String) -> void:
	if _heroes_box.visible:
		_heroes_box._stage.set_active(false)
	_style.open_hero(cfg, id)
	refresh_looks_badge()


func style_show_new(lv: int) -> void:
	_style.show_new(lv)


func style_note(text: String) -> void:
	_style.set_note(text)


func close_style() -> void:
	_style.close()


func style_visible() -> bool:
	return _style.visible


func mastery_visible() -> bool:
	return _mastery.visible


## The gold line under the end screen's stats (hidden when empty).
func set_end_goal(text: String) -> void:
	_end_goal.text = text
	_end_goal.visible = text != "" and _end_box.visible
	_fit_end_soon()


## Fits now and again two frames later: a wrapping label that was hidden has no width when it
## first shows and measures one word per line, which shrank the whole end screen for a frame or more.
func _fit_end_soon() -> void:
	_fit_end.call_deferred()
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(self):
		_fit_end()


## Short screens (16:9 phones, tablets): the end screen tightens its gaps and, if it still
## doesn't fit, shrinks as a whole so the last button stays on screen.
func _fit_end() -> void:
	if not _end_box.visible:
		return
	# Version 218 (review 4): the free-end offer is one choice. The looks, drops and share
	# buttons (and the card's own Pass button) wait for the title, so nothing is shrunk.
	if _end_offer.visible:
		for c: Control in [_end_drop, _end_looks, _share_button, _share_card, _pass_card_btn]:
			if c != null:
				c.visible = false
	# Version 219 (review 4 fix 19): the empty SHARE/COPY row took a gap of its own between
	# the Bone Drop button and TRY AGAIN; it now only takes room when it shows something.
	(_copy_button.get_parent() as Control).visible = _copy_button.visible
	_end_extras.visible = _end_looks.visible or _end_drop.visible or _share_button.visible
	# Fill the box again first. Moving the column (below) fixes its size at whatever it was
	# then, so after one tall end screen the next ones stayed stretched past the bottom and
	# their buttons were centred off the screen.
	_end_col.scale = Vector2.ONE
	_end_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var room := _end_box.size.y - 32.0
	var shown_n := func() -> int: return _end_col.get_children().filter(func(c): return (c as Control).visible).size()
	# (build 981: with a tall shelf of prizes on a short screen the Mastery bar gives its room)
	var bar := _end_mastery.get_parent() as Control
	bar.visible = true
	if _end_prizes.visible:
		_end_mastery.visible = _mastery_wanted
		var tight: float = _end_col.get_combined_minimum_size().y - (float(_end_col.get_theme_constant("separation")) - 10.0) * (shown_n.call() - 1)
		_end_mastery.visible = _mastery_wanted and tight <= room
		bar.visible = _end_mastery.visible
	var shown: int = shown_n.call()
	var need := _end_col.get_combined_minimum_size().y - float(_end_col.get_theme_constant("separation")) * (shown - 1)
	var gap := 24.0 if need + 24.0 * (shown - 1) <= room else 10.0
	_end_col.add_theme_constant_override("separation", int(gap))
	need += gap * (shown - 1)
	var k := minf(1.0, room / maxf(need, 1.0))
	_end_col.pivot_offset = Vector2(_end_box.size.x * 0.5, 0.0)
	_end_col.scale = Vector2(k, k)
	_end_col.position.y = 16.0 if k < 1.0 else 0.0
	# (Dec 22 2026: a six-figure purse lay over the last letter of YOU DIED) the title moves over
	_end_title.remove_theme_stylebox_override("normal")
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ls := _end_title.label_settings
	var font: Font = ls.font if ls.font != null else _end_title.get_theme_font("font")
	var half := (font.get_string_size(_end_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size).x + ls.outline_size) * 0.5 * k
	var cx := _end_box.size.x * 0.5
	var stop := maxf(float(_payout.call("purse_left")) - 12.0, 14.0 + half * 2.0)
	if cx + half > stop:
		var sb := StyleBoxEmpty.new()
		sb.content_margin_right = (cx + cx * k - stop) / k
		_end_title.add_theme_stylebox_override("normal", sb)
		_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT   # (a centred label ignores its margins)


var _end_covered := false

func _update_end_count(delta: float) -> void:
	# Build 979: coins spent (or won) on a screen opened over the end screen show in its purse.
	var covered := _end_box.visible and covers_world()
	if _end_covered and not covered and _end_box.visible:
		_payout.settle(Game.coins)
	_end_covered = covered
	if _end_count < 0.0 or not _end_box.visible:
		return
	var was := _end_count
	_end_count = minf(1.0, _end_count + delta / 1.4)
	var shown := roundi(_end_target * ease(_end_count, 0.4))
	_end_score.text = "SCORE  " + thousands(shown)
	if int(was * 20.0) != int(_end_count * 20.0) and _end_count < 1.0:
		Sfx.play("coin", 0.35)
	if _end_count >= 1.0:
		_end_count = -1.0
		if _tally_wait:
			_tally_wait = false
			_tally_i = 0
			_tally_t = 0.0
		if _end_target > _end_best_value and _end_target > 0:
			_end_best.text = "NEW BEST!"
			_end_best.label_settings.font_color = Color(1, 0.8, 0.3)
			Sfx.play("upgrade", 0.6)
		else:
			_end_best.text = "Best  " + thousands(_end_best_value)
			_end_best.label_settings.font_color = Color(0.8, 0.78, 0.7)
		_fit_end.call_deferred()   # the best line has words in it now


func _start_tally(stats: String, after_score: bool) -> void:
	_tally = PackedStringArray()
	# v389 (review v388 fix 1): a tile that would say 0 (BONES +0 on a Daily, COINS 0) is
	# left out with its line; only the time always shows.
	for line: String in stats.split("\n"):
		var cut := line.find("  ")
		if cut > 0 and END_TILES.has(line.substr(0, cut)) and line.substr(0, cut) != "Time":
			var first := line.substr(cut).strip_edges().split(" ", false)
			var num := str(first[0]).trim_prefix("+").replace(",", "") if first.size() > 0 else ""
			# (759 review fix 4: COINS KEPT 0 still shows when bonus lines under it bring coins home)
			if num.is_valid_int() and int(num) == 0 and not (line.begins_with("Coins kept") and _bonus_coins(stats)):
				continue
			if line.begins_with("Bone Road") and _end_tiles.visible:   # (build 983: a bar toward their next prize)
				_play_bones(int(num))
				continue
		_tally.append(line)
	_tally_wait = after_score
	_tally_i = -1 if after_score else 0
	_tally_t = 0.0
	_tile_of = {}
	for c in _end_tiles.get_children():
		c.queue_free()
	_end_tile_vals = []
	if _end_tiles.visible:
		for i in _tally.size():
			var line: String = _tally[i]
			var cut := line.find("  ")
			if cut > 0 and END_TILES.has(line.substr(0, cut)) and _end_tile_vals.size() < 4:
				_tile_of[i] = _end_tile_vals.size()
				_end_tile_vals.append(_end_tile(str(END_TILES[line.substr(0, cut)])))
	_end_tiles.visible = not _tile_of.is_empty()
	_show_tally(_tally_text(-1, 0.0))


func _play_bones(got: int) -> void:
	var cfg := Game._load_save()
	var told := int(cfg.get_value("home", "bones_told", 0))
	var tell := told < BonesBar.TELL and BoneRoad.bones(cfg) < 100
	if tell:
		cfg.set_value("home", "bones_told", told + 1)
		Game.write_save(cfg)
	_end_bones.play(cfg, got, tell)


## One of the win screen's number tiles: a dark gold-edged card, the number big, its name under.
func _end_tile(caption: String) -> Array:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.08, 0.04, 0.9)
	sb.border_color = Color(1.0, 0.78, 0.35, 0.85)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 5
	sb.set_corner_radius_all(14)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	# (round-4 fix 1: BEST CHAIN's notes, "41 s at x2+" and "3 perfect dashes", touched the
	# card's edge at 4 px)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(114, 96)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var val := label(TILE_WAIT, 34, Color.WHITE)
	val.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(val)
	var cap := label(caption, 16, Color(1.0, 0.84, 0.5))
	cap.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(cap)
	var note := label("", 15, Color(0.95, 0.9, 0.75))
	note.autowrap_mode = TextServer.AUTOWRAP_OFF
	note.visible = false
	v.add_child(note)
	_end_tiles.add_child(p)
	return [val, note]


## Puts the tally's text on the end screen: tile lines into their tiles (the number only,
## with what follows it, like "Heroic +50%", as a small note), the lines before the tiles
## above them and the rest under them.
func _show_tally(text: String) -> void:
	if _tile_of.is_empty():
		_end_stats.text = text
		_end_after.visible = false
		return
	var before := []
	var after := []
	var lines := text.split("\n")
	for i in lines.size():
		var line: String = lines[i]
		if _tile_of.has(i):
			var parts := line.substr(line.find("  ")).strip_edges().split("  ", false)
			var t: Array = _end_tile_vals[int(_tile_of[i])]
			(t[0] as Label).text = str(parts[0]).trim_suffix(" bones") if parts.size() > 0 else ""
			var rest := []
			for k in range(1, parts.size()):
				rest.append(str(parts[k]).strip_edges().trim_prefix("(").trim_suffix(")"))
			(t[1] as Label).text = "\n".join(rest)
			(t[1] as Label).visible = not rest.is_empty()
		elif i < int(_tile_of.keys().min()):
			before.append(line)
		else:
			after.append(line)
	_end_stats.text = "\n".join(before).strip_edges()
	_end_after.text = "\n".join(after).strip_edges()
	_end_after.visible = _end_after.text != ""


## The gold light behind the hero on the win screen: soft rays turning slowly.
func _draw_end_rays() -> void:
	var c := _end_hero_box.size * Vector2(0.5, 0.52)
	var t := Time.get_ticks_msec() / 1000.0
	var glow := Color(1.0, 0.8, 0.38)
	for i in 14:
		var a := t * 0.22 + TAU * i / 14.0
		var w := 0.1
		var r := 220.0 if _end_title.text == "VICTORY" else 190.0
		var pts := PackedVector2Array([c, c + Vector2.from_angle(a - w) * r, c + Vector2.from_angle(a + w) * r])
		_end_hero_box.draw_polygon(pts, PackedColorArray([Color(glow, 0.5 if _end_title.text == "VICTORY" else 0.34), Color(glow, 0.0), Color(glow, 0.0)]))
	for k in 4:
		_end_hero_box.draw_circle(c, 120.0 - k * 26.0, Color(glow, 0.06))
	if _end_title.text != "VICTORY":
		return
	# Version 410 (re-review fix 10, "Victory staged as a reward"): the winner stands in a
	# gold laurel wreath, with stars twinkling round it, like a prize just won.
	var gold := Color(1.0, 0.78, 0.3)
	var dark := Color(0.42, 0.26, 0.05)
	var lc := _end_hero_box.size * Vector2(0.5, 0.56)
	var lr := 134.0   # (wide of the hero's sword and shield)
	for sgn in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		for k in 15:
			var a: float = PI * 0.5 + sgn * (0.35 + 2.1 * k / 14.0)
			pts.append(lc + Vector2(cos(a), sin(a)) * lr)
		_end_hero_box.draw_polyline(pts, dark, 7.0, true)
		_end_hero_box.draw_polyline(pts, gold, 3.5, true)
		for k in range(1, 14):
			var a: float = PI * 0.5 + sgn * (0.35 + 2.1 * k / 14.0)
			var p: Vector2 = lc + Vector2(cos(a), sin(a)) * lr
			var along: Vector2 = Vector2(-sin(a), cos(a)) * sgn   # up the branch
			for side in [-1.0, 1.0]:
				var out: Vector2 = Vector2(cos(a), sin(a)) * side
				var tip: Vector2 = p + (along * 0.55 + out * 0.8).normalized() * 22.0
				var mid: Vector2 = (p + tip) * 0.5
				var nrm: Vector2 = (tip - p).normalized().orthogonal() * 6.0
				var leaf := PackedVector2Array([p, mid + nrm, tip, mid - nrm])
				_end_hero_box.draw_colored_polygon(leaf, dark)
				var inner := PackedVector2Array([p.lerp(tip, 0.1), mid + nrm * 0.55, tip.lerp(p, 0.12), mid - nrm * 0.55])
				_end_hero_box.draw_colored_polygon(inner, gold.lightened(0.1 * (k % 2)))
	for i in 7:   # stars twinkling round the wreath
		var a2 := TAU * i / 7.0 + 0.4
		var tw := 0.5 + 0.5 * sin(t * 3.0 + i * 1.9)
		var sp := lc + Vector2(cos(a2) * 168.0, sin(a2) * 118.0)
		var sz := 5.0 + 7.0 * tw
		_end_hero_box.draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -sz), sp + Vector2(sz * 0.3, 0), sp + Vector2(0, sz), sp + Vector2(-sz * 0.3, 0)]), Color(1.0, 0.95, 0.7, 0.4 + 0.6 * tw))
		_end_hero_box.draw_colored_polygon(PackedVector2Array([sp + Vector2(-sz, 0), sp + Vector2(0, sz * 0.3), sp + Vector2(sz, 0), sp + Vector2(0, -sz * 0.3)]), Color(1.0, 0.95, 0.7, 0.4 + 0.6 * tw))


## Version 396: the sun behind the Daily screen's hero, its rays turning slowly.
func _draw_daily_sun() -> void:
	var c := _daily_hero_box.size * Vector2(0.5, 0.5)
	var t := Time.get_ticks_msec() / 1000.0
	var glow := Color(1.0, 0.78, 0.36)
	var k := _daily_hero_box.size.x / 176.0   # (v721: the gate is larger on a wide phone)
	for i in 12:
		var a := t * 0.18 + TAU * i / 12.0
		var r := (96.0 if i % 2 == 0 else 80.0) * k
		var pts := PackedVector2Array([c + Vector2.from_angle(a - 0.16) * 56.0 * k, c + Vector2.from_angle(a) * r, c + Vector2.from_angle(a + 0.16) * 56.0 * k])
		_daily_hero_box.draw_colored_polygon(pts, Color(glow, 0.5))
	_daily_hero_box.draw_circle(c, 62.0 * k, Color(0.34, 0.22, 0.06, 0.95))
	_daily_hero_box.draw_arc(c, 62.0 * k, 0.0, TAU, 48, Color(glow, 0.9), 4.0, true)
	_daily_hero_box.draw_circle(c, 50.0 * k, Color(glow, 0.12))
	# Version 657 (review of 633, fix 5: "the Daily becomes a gate with today's hero"): the
	# crypt's gate round the hero, its stone arch and pillars, the iron teeth of its raised
	# portcullis under the keystone, and today's sun behind.
	var sz := _daily_hero_box.size
	var stone := Color(0.32, 0.29, 0.3)
	var dark := Color(0.12, 0.1, 0.11)
	var ac := Vector2(sz.x * 0.5, sz.y * 0.42)
	var ar := sz.x * 0.44
	for side: float in [-1.0, 1.0]:
		var x := ac.x + side * ar
		_daily_hero_box.draw_rect(Rect2(Vector2(x - 11.0, ac.y), Vector2(22.0, sz.y - ac.y)), dark)
		_daily_hero_box.draw_rect(Rect2(Vector2(x - 9.0, ac.y), Vector2(18.0, sz.y - ac.y - 2.0)), stone)
		for j in 4:
			_daily_hero_box.draw_line(Vector2(x - 9.0, ac.y + 16.0 + j * 22.0), Vector2(x + 9.0, ac.y + 16.0 + j * 22.0), dark, 2.0)
	_daily_hero_box.draw_arc(ac, ar, PI, TAU, 40, dark, 24.0, true)
	_daily_hero_box.draw_arc(ac, ar, PI, TAU, 40, stone, 19.0, true)
	for j in 7:
		var a := PI + PI * (j + 0.5) / 7.0
		_daily_hero_box.draw_line(ac + Vector2.from_angle(a) * (ar - 9.0), ac + Vector2.from_angle(a) * (ar + 9.0), dark, 2.0, true)
	var key := ac + Vector2(0, -ar)
	_daily_hero_box.draw_colored_polygon(PackedVector2Array([key + Vector2(-12, -12), key + Vector2(12, -12), key + Vector2(8, 13), key + Vector2(-8, 13)]), Color(glow, 0.95))
	for j in 7:
		var x := ac.x - ar * 0.62 + ar * 1.24 * j / 6.0
		var top := ac.y - sqrt(maxf(0.0, ar * ar * 0.62 - pow(x - ac.x, 2.0))) + 6.0
		_daily_hero_box.draw_line(Vector2(x, top), Vector2(x, top + 12.0), Color(0.2, 0.18, 0.2), 3.0, true)
		_daily_hero_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, top + 12), Vector2(x + 3, top + 12), Vector2(x, top + 18)]), Color(0.2, 0.18, 0.2))


## A line like "Coins this run  45" or "Bone Road  +12 bones" counts up; text lines (and
## times, like "1:23") just appear.
static func _tally_number(line: String) -> RegExMatch:
	# The first gap, not the last (version 123): "Coins kept  45  (+50 first run today)"
	# counted the 50 and left the 45 still.
	var cut := line.find("  ")
	if cut < 0 or line.substr(cut).contains(":"):
		return null
	var re := RegEx.create_from_string("\\d[\\d,]*")
	var m := re.search(line, cut)
	if m and line.substr(m.get_end(), 1) == ".":
		return null   # (fix 4 of the 759 review: "x2.4 / x3" just appears; it can't count up)
	return m


## The stats with lines before `upto` in full, line `upto` counted `k` (0..1) of the way,
## and the rest still to come. Version 221 (v219 review): the lines still to come showed blank, a
## big empty hole in the middle of the win screen for the first few seconds; now every line
## is there at once and only the numbers count up, in turn (nothing below jumps either).
## 40-critic review of 759, fix 4: a line still to come under the tiles read "First run today
## +0 coins", "Brave try +0 coins" (a bonus of nothing, like a bug): it now keeps its place
## empty (HOLD) until its turn, then counts up. Tiles start at a dash (round 6). And the bonus lines
## under COINS KEPT add into it as they count, so the tile ends on everything you take home.
const TILE_WAIT := "\u2013"   # (an en dash: an end tile still waiting to count)
const HOLD := "\u00a0"   # (a no-break space: strip_edges keeps it, so the line keeps its room)


func _tally_text(upto: int, k: float) -> String:
	var out := []
	var done := upto >= _tally.size()
	var kept := -1
	var add := 0
	for i in _tally.size():
		if _tally[i].begins_with("Coins kept") and _tile_of.has(i):
			kept = i
		elif kept >= 0 and _adds_coins(i) and (done or i <= upto):
			var b := _tally_number(_tally[i])
			var bf := int(b.get_string().replace(",", ""))
			add += bf if (done or i < upto) else roundi(bf * ease(k, 0.5))
	for i in _tally.size():
		var line: String = _tally[i]
		var m := _tally_number(line)
		if m == null:
			out.append(line)
			continue
		var full := int(m.get_string().replace(",", ""))
		var n := full
		if not done and i >= upto and _counts_line(i):
			if i == upto:
				n = roundi(full * ease(k, 0.5))
			elif _tile_of.has(i):
				# (Hard pass round 6: "SKELETONS 0" beside "x2.1" read as a wrong count in a
				# picture taken while the score still counted. A tile waiting its turn shows a
				# dash, never a number it doesn't have yet.)
				out.append(line.substr(0, m.get_start()).trim_suffix("+") + TILE_WAIT + line.substr(m.get_end()))
				continue
			else:
				out.append(HOLD)
				continue
		if i == kept:
			n += add
		out.append(line if n == full else line.substr(0, m.get_start()) + (thousands(n) if m.get_string().contains(",") or n >= 1000 else str(n)) + line.substr(m.get_end()))
	return "\n".join(out)


## The stats have a line that brings coins home besides the run's own ("First run today  +15 coins").
static func _bonus_coins(stats: String) -> bool:
	for line: String in stats.split("\n"):
		if line.contains("  +") and line.ends_with(" coins") and not line.begins_with("Coins"):
			return true
	return false


## A line under COINS KEPT that brings more coins home: "Brave try  +30 coins".
func _adds_coins(i: int) -> bool:
	var line: String = _tally[i]
	return line.contains("  +") and line.ends_with(" coins") and not _tile_of.has(i) and _tally_number(line) != null


var _pay_wait := -1.0
const PAY_AFTER := 0.45
## Version 462 (review of 456, fix 3): on a paid win the COINS tile shows its full count at
## once (it counted up from 0 in turn, so coins poured out of a tile still reading 0 and the
## purse was full before the tile).
var _pay_full := false


func _counts_line(i: int) -> bool:
	if _pay_full and (_tally[i].begins_with("Coins this run") or _tally[i].begins_with("Coins kept")):
		return false
	return _tally_number(_tally[i]) != null


## v456: pays the run's coins from the COINS tile into the purse PAY_AFTER seconds in.
func _update_pay(delta: float) -> void:
	if _pay_wait < 0.0 or not _end_box.visible:
		return
	_pay_wait -= delta
	if _pay_wait > 0.0:
		return
	_pay_wait = -1.0
	for i in _tally.size():
		if _tally[i].begins_with("Bone Road") and _tile_of.has(i):
			# v495 (review of 489, fix 6): the run's bones fly out of their tile into the purse's
			# bone line too, a beat after the coins.
			var m := _tally_number(_tally[i])
			var got := int(m.get_string().replace(",", "")) if m else 0
			if got > 0:
				var bt := ((_end_tile_vals[int(_tile_of[i])][0] as Label).get_parent().get_parent()) as Control
				var at := bt.global_position + Vector2(bt.size.x, bt.size.y * 0.3)
				get_tree().create_timer(0.6).timeout.connect(func():
					if _end_box.visible:
						_payout.pay_bones(at, got, BoneRoad.bones(Game._load_save()) - got))
	for i in _tally.size():
		if (_tally[i].begins_with("Coins this run") or _tally[i].begins_with("Coins kept")) and _tile_of.has(i):
			var tile := ((_end_tile_vals[int(_tile_of[i])][0] as Label).get_parent().get_parent()) as Control
			# (v495: from the tile's right edge, into the gutter at the screen's edge; v517: from
			# its lower edge; v520, review of 519: a real win has a reward line under the tiles
			# ("Bank the run for 22 coins", "+50% coins") and the burst hid it, so the coins now
			# leave from the far end of the tile row, in the empty gutter, level with the tiles)
			var row := tile.get_parent() as Control
			var right := tile.global_position.x + tile.size.x
			for c in row.get_children():
				if c is Control and (c as Control).visible:
					right = maxf(right, (c as Control).global_position.x + (c as Control).size.x)
			_payout.pay(Vector2(right + 4.0, tile.global_position.y + tile.size.y * 0.5), Game.run_coins)
			return


func _update_tally(delta: float) -> void:
	_update_pay(delta)
	if _tally_i < 0 or not _end_box.visible:
		return
	while _tally_i < _tally.size() and _tally[_tally_i].strip_edges() == "":
		_tally_i += 1   # blank lines take no time
	if _tally_i >= _tally.size():
		_show_tally(_tally_text(_tally.size(), 0.0))   # (759 fix 4: with the bonus coins in COINS KEPT)
		_tally_i = -1
		_fit_end.call_deferred()   # a long line that wraps once shown can make it taller
		return
	var counts := _counts_line(_tally_i)
	var dur := 0.5 if counts else 0.12
	var was := _tally_t
	_tally_t += delta
	if counts and int(was * 16.0) != int(_tally_t * 16.0) and _tally_t < dur:
		Sfx.play("tick", 0.35, 1.0 + _tally_t)
	if _tally_t >= dur:
		_show_tally(_tally_text(_tally_i + 1, 0.0))
		if counts:
			Sfx.play("coin", 0.5, 1.25)
			if Game.vibration:
				Input.vibrate_handheld(15)
		_tally_i += 1
		_tally_t = 0.0
	else:
		_show_tally(_tally_text(_tally_i, _tally_t / dur))


## Daily Crypt runs get their result card (rows of ShareCard codes) and a SHARE RESULT
## button on the end screen.
## After SHARE RESULT: the share menu opened (the words are copied too), or they were copied.
func share_done(opened: bool) -> void:
	_share_button.disabled = false
	_share_button.text = "Shared! The words are copied too" if opened else "Copied! Paste it anywhere"
	_share_button.add_theme_font_size_override("font_size", 16)


func show_share(v: bool, rows := [], caption := "") -> void:
	_share_button.visible = v
	_share_card.visible = v and not rows.is_empty()
	if _share_card.visible:
		_share_card.show_rows(rows, caption)
	_share_button.text = "SHARE RESULT"
	_share_button.add_theme_font_size_override("font_size", 20)
	var foot := _end_title_button.visible and _end_tap.visible and _end_tap_button
	var home: Container = _end_foot if foot else _end_extras
	if _share_button.get_parent() != home:
		_share_button.reparent(home, false)
		if foot:
			home.move_child(_share_button, 0)
	_copy_button.custom_minimum_size.x = 240.0 if v else 300.0
	_fit_end_soon()


## Version 280: the words on the offer's way back to the title (the Free Dive saves no run).
func set_offer_back(text: String) -> void:
	_end_offer_back.text = text


## A CRYPT PASS button among the death-screen buttons (after a deep death, once a session).
func show_end_pass(v: bool) -> void:
	_end_pass.visible = v
	_end_pass_btn.text = ("CRYPT PASS  " + pass_price()).strip_edges()
	_fill_deal_pill(_end_pass_badge)
	_fit_end_soon()


## The end of a loop: DESCEND DEEPER into `next_loop`, or BANK AND LEAVE with `bonus` coins.
## The TITLE button under the end screen's other buttons.
func show_end_title(v: bool, text := "TITLE") -> void:
	_end_title_btn.text = text
	_end_title_button.visible = v and _end_box.visible
	_fit_end_soon()


func end_visible() -> bool:
	return _end_box.visible


func show_end_loop(v: bool, bonus := 0, next_loop := 2, just_bought := false) -> void:
	_end_loop.visible = v
	if not v:
		return
	_end_title_button.visible = false
	_end_offer.visible = false
	_end_tap.visible = false
	_end_spacer.custom_minimum_size.y = 24.0
	_loop_deeper_button.text = "DESCEND INTO LOOP %d" % next_loop
	_loop_bank_button.text = "BANK AND LEAVE  (+%s COINS)" % Hud.thousands(bonus)
	# v219 review: right after buying the Pass at the free end, the one way on is down into the
	# Drowned Vault the offer promised. Banking comes back at the next loop end.
	if just_bought:
		_loop_deeper_button.text = "ENTER THE DROWNED VAULT"
	_loop_bank_button.get_parent().visible = not just_bought
	_fit_end_soon()


## Replaces the end screen's middle text (after buying the Pass at the free end).
func set_end_stats(text: String) -> void:
	_tally_i = -1
	_tally_wait = false
	_tile_of = {}
	_end_tiles.visible = false
	_end_after.visible = false
	_end_stats.text = text
	_fit_end_soon()


## The Pass was bought on the end screen: carry on deeper instead.
func end_offer_done(tap_text: String) -> void:
	_end_offer.visible = false
	# v218: the looks and drops buttons held back during the offer come back.
	_end_looks.visible = not _end_looks_for.is_empty()
	set_drops(Drops.waiting(Game._load_save()))
	_pass_card_btn.visible = true
	_set_end_tap(tap_text)
	_end_tap.visible = true
	_fit_end_soon()


func show_pause(v: bool, settings_only := false) -> void:
	if v:
		_callout_queue.clear()   # v216: old words never show over the next screen
	if v:
		_hide_phase()
	var was_run_pause := _pause_box.visible and not _settings_only
	_settings_only = v and settings_only
	# v374: the fight's own bars and buttons step away while a run is paused (the run card
	# shows the hero's health), so the frozen fight is all there is behind the menu.
	if v and not _settings_only and not was_run_pause:
		_hud_before_pause = _safe.visible
		_safe.visible = false
	elif not v and was_run_pause:
		_safe.visible = _hud_before_pause
	_pause_title.text = "SETTINGS" if _settings_only else ("RACE ON!" if Game.race else "PAUSED")
	_resume_button.text = "BACK" if _settings_only else ("BACK TO THE RACE" if Game.race else "RESUME")
	_quit_button.text = _quit_text()
	_quit_button.visible = not _settings_only
	(_resume_button.get_parent() as Control).visible = not _settings_only
	_settings_back.visible = _settings_only
	_clear_build_line()
	if _rate_button:
		_rate_button.visible = not Game.first_run   # v220 (v219 review): no "Rate us" in the tutorial
	_pause_head.visible = not _settings_only
	(_speed_button.get_parent() as Control).visible = _settings_only
	if not v:
		_pause_more = false
	_show_pause_rows()
	# Darker over the busy title screen than over a paused room.
	# v374: a paused room keeps its fight in sight (a lighter, cooler veil with no purple
	# wash); the run card over it says whose run it is.
	(_pause_box as ColorRect).color = Color(0, 0, 0, 0.9) if _settings_only else PAUSE_VEIL
	# Version 600 (12-critic review of 598, fix 2: "pausing during a blessing pick stacks two
	# screens: the cards, their tags and CHOOSE A BLESSING show through the pause menu"): over
	# the blessing cards or the doors the veil is solid, so only the pause menu is seen.
	# (cards still fading out as the next room starts are put away at once)
	if v and not _settings_only and _cards_box.visible and Game._state_before_pause == Game.State.PLAYING:
		_cards_box.visible = false
	if v and not _settings_only and (_cards_box.visible or _doors_box.visible or form_visible()):
		(_pause_box as ColorRect).color = PAUSE_SOLID
	var wash := _pause_box.get_node_or_null("Glow") as CanvasItem
	if wash:
		wash.visible = _settings_only
	if v and not _settings_only:
		_fill_pause_run()
	_pause_box.visible = v
	if v:
		_show_build_line()
	if _quit_armed:
		_disarm_quit()


## The pause menu's longer rows: all of them on the title's Settings or after MORE SETTINGS.
## Version 692 (12-critic review of 686, fix 2, critic K: "Pause stays one centred column on
## wide phones, with empty bands at the sides"): on a wide phone the switches stand three a
## row across the width, so every one of them and the run card show at once (no MORE SETTINGS).
func _show_pause_rows() -> void:
	_lay_pause(is_wide(_pause_box))
	var all := _settings_only or _pause_more or _pause_wide
	for r in _pause_rows:
		r.visible = all
	if _pause_wide:
		(_pause_pairs[2] as Control).visible = false   # (its two switches stand in the rows above)
		(_pause_pairs[5] as Control).visible = false   # (Dark rooms is by Buttons, Calm fights by Reminders)
	if _pause_run:
		(_pause_run.get_parent() as Control).visible = not (_settings_only or _pause_more)   # (the long list needs the room)
	if _more_button:
		(_more_button.get_parent() as Control).visible = not all


## Three switches a row on a wide phone (Vibration joins Music and Sounds, Colour-blind joins
## Shake and Flashes), two a row on any other.
func _lay_pause(wide: bool) -> void:
	if _pause_pairs.size() < 6:
		return
	var vpair := _pause_pairs[2] as HBoxContainer
	if wide != _pause_wide:
		_pause_wide = wide
		var res_h := _resume_button.get_parent() as Control
		var quit_h := _quit_button.get_parent() as Control
		if wide:
			_vibration_button.reparent(_pause_pairs[0], false)
			_colorblind_button.reparent(_pause_pairs[1], false)
			_dark_button.reparent(_pause_pairs[3], false)
			_calm_button.reparent(_pause_pairs[4], false)
			res_h.reparent(_pause_act, false)
			quit_h.reparent(_pause_act, false)
		else:
			_vibration_button.reparent(vpair, false)
			_colorblind_button.reparent(vpair, false)
			_dark_button.reparent(_pause_pairs[5], false)
			_calm_button.reparent(_pause_pairs[5], false)
			res_h.reparent(_pause_col, false)
			_pause_col.move_child(res_h, _pause_act.get_index() + 1)
			quit_h.reparent(_pause_col, false)
			var small := _rate_button.get_parent() as Control
			_pause_col.move_child(quit_h, small.get_index() + 1)
	_pause_act.visible = wide and not _settings_only
	var vs := get_viewport().get_visible_rect().size
	var bw := clampf(floorf((vs.x - 24.0 - 32.0 - 24.0) / 3.0), 170.0, 212.0) if wide else 212.0
	var bh := 58.0 if wide else 66.0
	for p in _pause_pairs:
		for b in (p as Node).get_children():
			if b is Button:
				(b as Button).custom_minimum_size = Vector2(bw, bh)
	_pause_sc.add_theme_constant_override("separation", 8 if wide else 10)
	_pause_col.add_theme_constant_override("separation", 10 if wide else 12)
	_more_button.custom_minimum_size.y = bh
	if _pause_run:
		_pause_run.custom_minimum_size.x = bw * 3.0 + 24.0 + 32.0 if wide else 452.0   # (as wide as the switches under it)


## The pause menu's settings, from the SETTINGS button on the title screen.
## On a short screen the build line comes down beside BACK: then it keeps to the right of it
## (Dec 22 2026: BACK covered its first letters).
func _clear_build_line() -> void:
	_pause_build.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_build.remove_theme_stylebox_override("normal")
	if not _settings_only:
		return
	for i in 2:
		await get_tree().process_frame   # (the column is laid out)
	if _settings_only and _pause_build.get_global_rect().end.y > _settings_back.get_global_rect().position.y - 4.0:
		_pause_build.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var gap := StyleBoxEmpty.new()
		gap.content_margin_right = 28.0
		_pause_build.add_theme_stylebox_override("normal", gap)


## (Dec 23 2026: on the Fold's inner screen a run's pause menu was taller than the screen: PAUSED
## touched the top and the last row of buttons ran off the foot) A menu too tall is drawn smaller.
func _fit_pause() -> void:
	if not _pause_box.is_visible_in_tree():
		return
	var top := float(_safe.get_theme_constant("margin_top")) + 8.0
	var room := _pause_box.size.y - top - float(_safe.get_theme_constant("margin_bottom")) - 8.0
	if _settings_only:
		room -= 104.0   # (build 982: one row more; on a 16:9 phone SPEED TEST ran under BACK)
	var need := _pause_col.get_combined_minimum_size().y
	var k := minf(1.0, room / maxf(need, 1.0))
	if k >= 1.0 and _pause_col.scale.x >= 1.0:
		return
	_pause_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_col.pivot_offset = Vector2(_pause_col.size.x * 0.5, 0.0)
	_pause_col.scale = Vector2(k, k)
	if k < 1.0:
		_pause_col.position.y = top


func show_settings(v: bool) -> void:
	show_pause(v, true)


func settings_visible() -> bool:
	return _settings_only and _pause_box.visible


func set_fade(a: float) -> void:
	_fade.color.a = a
	_fade.visible = a > 0.003   # version 384: no full-screen pass while it's clear


## Version 605 (review of 598, fix 7): the door hand-off. The chosen door's light (`col`)
## grows out of the doorway (`from`, a spot on the screen, 0 to 1) until it fills the
## screen (flood 1); then a chain drawn across the screen rises (reveal 0 to 1) and the next
## room opens under it. The light and the chain are one shader over the whole screen.
const WIPE_CODE := """shader_type canvas_item;
uniform vec4 col : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float flood = 0.0;
uniform float reveal = 0.0;
uniform vec2 from = vec2(0.5, 0.55);
uniform float aspect = 0.5;
uniform float hot_mix = 0.62;   // (v687: how white the light's heart; a dark door's is a faint glow)
const float P = 0.095;      // a link's pitch, in screen heights
const float LEAN = -0.1;    // the chain runs a little uphill to the right

float capsule(vec2 p, float half_len, float r) {
	return length(vec2(max(abs(p.x) - half_len, 0.0), p.y)) - r;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);   // in screen heights
	// The door's light: out of the doorway, white-hot at its heart, until it fills the screen.
	float d = length(p - vec2(from.x * aspect, from.y));
	float reach = flood * 1.65;   // the light's edge, spreading out of the doorway
	float a = (1.0 - smoothstep(reach - 0.32, reach, d)) * smoothstep(0.0, 0.12, flood);
	vec3 hot = mix(col.rgb, vec3(1.0), hot_mix);
	vec3 rgb = mix(col.rgb * 0.55, hot, exp(-d * d * 2.6));
	// rays of it, turning slowly, out of the doorway (a light, not a flat colour card)
	vec2 dv = p - vec2(from.x * aspect, from.y);
	float ang = atan(dv.y, dv.x);
	float rays = 0.5 + 0.5 * sin(ang * 13.0 + TIME * 0.7) * sin(ang * 5.0 - TIME * 0.4);
	rgb *= 1.0 + 0.22 * (rays - 0.5) * smoothstep(0.05, 0.4, d);
	rgb *= 1.0 - 0.28 * smoothstep(0.45, 1.1, d);   // darker toward the corners
	// The chain's line: below the screen at reveal 0, above it at 1.
	float span = 0.5 * aspect * abs(LEAN) + P * 0.9;
	float base = mix(1.0 + span, -span, reveal);
	vec2 t = normalize(vec2(1.0, LEAN));
	vec2 nrm = vec2(-t.y, t.x);
	vec2 o = vec2(aspect * 0.5, base);
	float s = dot(p - o, t) + reveal * 0.55;   // (the chain slides along as it is drawn up)
	float n = dot(p - o, nrm);                 // > 0: below the line, the next room
	float aa = max(fwidth(n), 0.0008);
	// Above the line, the light; just above it, brighter (light spills past the chain);
	// below it, the room, with the chain's soft shadow on it.
	float cover = 1.0 - smoothstep(-aa, aa, n);
	rgb = mix(rgb, vec3(1.0), 0.35 * exp(n * 22.0) * cover);
	vec4 c = vec4(rgb, a * cover);
	c = mix(c, vec4(0.0, 0.0, 0.0, 0.5), (1.0 - cover) * exp(-n * 26.0) * step(0.0005, reveal) * step(reveal, 0.999));
	// The links, round ones seen flat and thin ones seen edge-on, in turn, with a dark ink.
	vec3 iron = vec3(0.13, 0.12, 0.15);
	vec3 shine = mix(col.rgb, vec3(1.0), 0.55);
	float ink = 0.0055;
	float link = floor(s / P + 0.5);
	for (int pass = 0; pass < 2; pass++) {
		for (int k = -1; k <= 1; k++) {
			float li = link + float(k);
			bool flat_link = mod(li, 2.0) < 0.5;
			if (flat_link != (pass == 0)) {
				continue;
			}
			vec2 q = vec2(s - li * P, n);
			float dl;
			float body;
			if (flat_link) {
				float hl = 0.7 * P;
				float hw = 0.33 * P;
				float w = 0.095 * P;
				dl = abs(capsule(q, hl - hw, hw - w)) - w;
				body = clamp(-dl / w, 0.0, 1.0);
			} else {
				float w = 0.11 * P;
				dl = capsule(q, 0.7 * P - w, w);
				body = clamp(-dl / w, 0.0, 1.0);
			}
			if (dl < ink) {
				float lit = clamp(0.5 - q.y / (0.6 * P), 0.0, 1.0);   // lit from above, by the door's light
				vec3 m = mix(iron, shine, (0.22 + 0.75 * body * body) * (0.4 + 0.6 * lit));
				m += vec3(1.0) * 0.5 * pow(body, 6.0) * lit;   // a glint along the top of each link
				float fill = 1.0 - smoothstep(-aa, aa, dl);
				vec3 inked = mix(vec3(0.03, 0.02, 0.05), m, fill);
				float alpha = 1.0 - smoothstep(ink - aa, ink + aa, dl);
				c = mix(c, vec4(inked, 1.0), alpha * step(0.0005, reveal));
			}
		}
	}
	COLOR = c;
}
"""


## The door's light over the screen: `k` 0 to 1 (0 hides it). `col` and `from` (where on the
## screen the light comes out, 0 to 1) are kept from the last call that gave them.
func door_flood(k: float, col: Variant = null, from: Variant = null) -> void:
	var m := _wipe.material as ShaderMaterial
	if col != null:
		# (Round-6 next fix 2c: "the flat white-blue SHRINE card reads as a glitch"; "it looks
		# unfinished in any video". A washed-out blue (the Shrine's) floods the screen in a rich
		# blue now; every other door colour stays as it was.)
		var c := col as Color
		var rich := c.s < 0.45 and c.s > 0.08 and c.v > 0.5 and c.h > 0.55 and c.h < 0.75
		if rich:
			c = Color.from_hsv(c.h, 0.7, 0.62)
		m.set_shader_parameter("col", c)
		# (v687, review of 686: "every door type gets the same pale card": the light keeps its
		# door's own colour now, a warm white only at its heart; the Shrine's blue keeps its
		# colour to the heart too, or it washes back out to the old pale card)
		m.set_shader_parameter("hot_mix", 0.14 if rich else (0.4 if c.get_luminance() > 0.25 else 0.18))
	if from != null:
		m.set_shader_parameter("from", from)
	var size := get_viewport().get_visible_rect().size
	m.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	m.set_shader_parameter("flood", k)
	m.set_shader_parameter("reveal", 0.0)
	_wipe.visible = k > 0.003
	if k <= 0.003 and _flood_name != null:
		_flood_name.text = ""
		_flood_line.text = ""
	_place_flood_name(k, 0.0)


## The chain rises across the light (`r` 0 to 1) and the next room opens under it; 1 hides it.
func chain_wipe(r: float) -> void:
	var m := _wipe.material as ShaderMaterial
	m.set_shader_parameter("flood", 1.0)
	m.set_shader_parameter("reveal", r)
	_wipe.visible = r < 0.999
	_place_flood_name(1.0, r)


## Version 643 (12-critic review of 633, fix 2: "the fade says nothing: the screen floods with
## a colour and a chain, with no word about where you are going"; "stamp the chosen room's
## name into the colour flood"): the chosen door's name, and what it gives, come up large in
## its light as the light fills the screen, and the rising chain wipes them away as the next
## room opens under it.
var _flood_name: Label
var _flood_line: Label

func door_name(title: String, line: String, col: Color) -> void:
	if _flood_name == null:
		_flood_name = label("", 64, Color(1.0, 0.98, 0.93))
		chunky(_flood_name.label_settings)
		_flood_name.autowrap_mode = TextServer.AUTOWRAP_OFF
		_flood_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wipe.add_child(_flood_name)
		_flood_line = label("", 28, Color(1.0, 0.97, 0.9))
		_flood_line.autowrap_mode = TextServer.AUTOWRAP_OFF
		_flood_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wipe.add_child(_flood_line)
	var ink := col.darkened(0.78)
	_flood_name.text = title.to_upper()
	_flood_name.label_settings.outline_size = 14
	_flood_name.label_settings.outline_color = ink
	_flood_line.text = line
	_flood_line.label_settings.outline_size = 9
	_flood_line.label_settings.outline_color = ink
	var w := get_viewport().get_visible_rect().size.x - 70.0
	for pair in [[_flood_name, 64, 34], [_flood_line, 28, 18]]:
		var l: Label = pair[0]
		var fs: int = pair[1]
		var f: Font = l.label_settings.font if l.label_settings.font else ThemeDB.fallback_font
		while fs > int(pair[2]) and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			fs -= 2
		l.label_settings.font_size = fs
		l.reset_size()
	_place_flood_name(door_flood_level(), 0.0)


## The name sits a little above the middle; it comes up as the light passes 55% and goes as
## the chain's line reaches it.
func _place_flood_name(flood: float, reveal: float) -> void:
	if _flood_name == null or _flood_name.text == "":
		return
	var vs := get_viewport().get_visible_rect().size
	var punch := 1.0 + 0.12 * (1.0 - smoothstep(0.55, 0.95, flood))
	_flood_name.pivot_offset = _flood_name.size * 0.5
	_flood_name.scale = Vector2(punch, punch)
	_flood_name.position = Vector2((vs.x - _flood_name.size.x) * 0.5, vs.y * 0.36 - _flood_name.size.y * 0.5)
	_flood_line.position = Vector2((vs.x - _flood_line.size.x) * 0.5, _flood_name.position.y + _flood_name.size.y + 2.0)
	var a := smoothstep(0.55, 0.9, flood)
	if reveal > 0.0:
		# (the chain's line across the middle of the screen, as WIPE_CODE draws it)
		var span := 0.5 * (vs.x / maxf(vs.y, 1.0)) * 0.1 + 0.095 * 0.9
		var line_y := lerpf(1.0 + span, -span, reveal) * vs.y
		a *= clampf((line_y - (_flood_line.position.y + _flood_line.size.y)) / 70.0, 0.0, 1.0)
	_flood_name.modulate.a = a
	_flood_line.modulate.a = a


func door_flood_level() -> float:
	if not _wipe.visible:
		return 0.0
	return float((_wipe.material as ShaderMaterial).get_shader_parameter("flood"))


# ---------------------------------------------------------------- the Blood Moon event

## The event's banner on the title: what's on and the countdown, or the week-before tease.
func refresh_event_banner() -> void:
	if _title_event == null:
		return
	var e := Events.current()
	var live := not e.is_empty()
	if not live:
		e = {} if LightEvents.live() else Events.coming()   # (a light event on now beats a big one's tease)
	if e.is_empty():   # (round-6 fix 6: between the big events, the light event's chip)
		_light_chip()
		return
	# version 212 (critic fix #2): events from the end of the tutorial (was run 3), so a
	# player who installs because of an event finds it. Version 306 (player panel fix 1):
	# back to run 3; a new player's first titles were an event banner and a splash on top of
	# everything else to learn. (An event installer meets it two short runs later.)
	if e.is_empty() or Game.unlock_stage() < Game.CALM_RUNS:
		_title_event.visible = false
		return
	_title_event.visible = true
	var cfg := Game._load_save()
	var badge := ""
	var sub := ""
	if live:
		var ready := Events.ready_count(cfg, e)
		var n := Events.caskets(cfg, e)
		if ready > 0:
			badge = "CLAIM!"
		elif n > 0:
			badge = "%d %s" % [n, Events.word("casket" if n == 1 else "caskets", e).get_slice(" ", 1).to_upper()]
		elif Events.double_today(e):
			badge = "2X " + Events.word("unit", e).to_upper()
		sub = "Ends in %s" % Events.time_text(Events.seconds_left(e))   # (v623: a chip in the top row now; the chapter is on the event's own screen)
		# (40-critic round 3, fix 5: "the prize outfits never appear on the title") the set's
		# next look and how far it is, "Yule Knit 340/525" (the days left are on the event's
		# screen: both didn't fit the chip); in the event's last day the time left again
		var nl := Events.next_look(cfg, e)
		if ready == 0 and int(nl[0]) >= 0 and Events.seconds_left(e) >= 86400:
			sub = "%s %s/%s" % [Events.next_look_name(cfg, true, e), Hud.thousands(Events.shards(cfg, e)), Hud.thousands(int((nl[1] as Dictionary).at))]
	else:
		sub = "Begins in %s" % Events.time_text(Events.seconds_left(e))
	_title_event.set_light(Color(0, 0, 0, 0))
	_title_event.set_info(str(e.name), sub, badge, live and Events.eclipse(e))


## Round-6 fix 6: the title's event chip for a light event: its name and days left, CLAIM!
## when a road step waits; "SOON" with the days to go between two of them.
func _light_chip() -> void:
	var le := LightEvents.current()
	var live := not le.is_empty()
	if not live:
		le = LightEvents.coming()
	if le.is_empty() or Game.unlock_stage() < Game.CALM_RUNS:
		_title_event.visible = false
		return
	_title_event.visible = true
	var badge := ""
	var sub := "Begins in %s" % Events.time_text(LightEvents.seconds_left(le))
	if live:
		badge = "CLAIM!" if LightEvents.ready_count(Game._load_save(), le) > 0 else ""   # (build 983: the line under it says how long)
		sub = "Ends in %s" % Events.time_text(LightEvents.seconds_left(le))
	_title_event.set_light(le.color as Color, str((le.rules as Array)[0]))
	_title_event.set_info(str(le.name), sub, badge, false)


# ---------------------------------------------------------------- light events (round-6 fix 6)

func _build_light() -> void:
	_light_box = overlay(Color(0.03, 0.02, 0.05, 1.0), "hall")
	add_child(_light_box)
	_light_view = Control.new()   # (build 975: the picture an event's screen opens on, behind its name)
	_light_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_view.clip_contents = true
	_light_view.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_light_box.add_child(_light_view)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 28
	col.offset_right = -28
	col.add_theme_constant_override("separation", 10)
	_light_box.add_child(col)
	_light_title = label("EVENT", 46, GOLD)
	col.add_child(_light_title)
	_light_when = label("", 18, Color(0.8, 0.78, 0.85))
	col.add_child(_light_when)
	_light_gap = Control.new()
	_light_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_light_gap)
	var scroll := ScrollContainer.new()
	_light_scroll = scroll
	col.add_child(scroll_window(scroll))
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	scroll.add_child(inner)
	_light_story = label("", 19, Color(0.95, 0.93, 1.0))
	inner.add_child(_light_story)
	var rules := VBoxContainer.new()
	rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rules.add_theme_constant_override("separation", 10)
	inner.add_child(rules)
	rules.add_child(label("THIS WEEK'S RULES, ON FOR EVERY RUN YOU START HERE", 15, GOLD))
	_light_rules = VBoxContainer.new()
	_light_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_rules.add_theme_constant_override("separation", 6)
	rules.add_child(_light_rules)
	_light_road = VBoxContainer.new()
	_light_road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_road.add_theme_constant_override("separation", 10)
	inner.add_child(_light_road)
	_light_road.add_child(label("EVENT ROAD", 15, GOLD))
	_light_count = label("", 18, Color(0.95, 0.93, 1.0))
	_light_road.add_child(_light_count)
	_light_bar = ProgressBar.new()
	_light_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_bar.show_percentage = false
	_light_bar.custom_minimum_size = Vector2(0, 14)
	var back_sb := StyleBoxFlat.new()
	back_sb.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	back_sb.set_corner_radius_all(7)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(1.0, 0.75, 0.25)
	fill_sb.set_corner_radius_all(7)
	_light_bar.add_theme_stylebox_override("background", back_sb)
	_light_bar.add_theme_stylebox_override("fill", fill_sb)
	_light_road.add_child(_light_bar)
	_light_steps = VBoxContainer.new()
	_light_steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_steps.add_theme_constant_override("separation", 8)
	_light_road.add_child(_light_steps)
	_light_news = VBoxContainer.new()
	_light_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_news.add_theme_constant_override("separation", 6)
	inner.add_child(_light_news)
	_light_play = button("PLAY WITH THESE RULES", 26, Color(0.12, 0.3, 0.16, 0.97), Color(0.6, 1.0, 0.65))
	_light_play.custom_minimum_size = Vector2(460, 82)
	_light_play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_light_play.pressed.connect(func(): light_run.emit())
	col.add_child(_light_play)
	var back := button("BACK", 26)
	back.pressed.connect(func(): show_light(false))
	_frame(_light_box, col, back)
	_light_box.visible = false
	_light_box.resized.connect(_place_light)


func show_light(v: bool) -> void:
	if v:
		Sfx.play("click")
		refresh_light()
		_light_scroll.scroll_vertical = 0
		_light_to_claim.call_deferred()
	_light_box.visible = v
	if not v:
		_light_picture("")
		if _title_box.visible:
			refresh_event_banner()


## The event's picture ("" none: the screen is closed, or this event has none). It lives only
## while the screen shows it.
func _light_picture(what: String) -> void:
	var now := _light_view.get_child(0) as LightScene if _light_view.get_child_count() > 0 else null
	if (now.kind if now else "") != what:
		for c in _light_view.get_children():
			_light_view.remove_child(c)
			c.queue_free()
		if what != "":
			_light_view.add_child(full(LightScene.new(what)))
			# (its foot fades into the list under it, its head is darker behind the name)
			for foot: bool in [true, false]:
				var g := Gradient.new()
				g.set_color(0, Color(0.03, 0.02, 0.05, 0.0 if foot else 0.8))
				g.set_color(1, Color(0.03, 0.02, 0.05, 1.0 if foot else 0.0))
				var gt := GradientTexture2D.new()
				gt.gradient = g
				gt.width = 4
				gt.height = 64
				gt.fill_from = Vector2(0, 0)
				gt.fill_to = Vector2(0, 1)
				var shade := TextureRect.new()
				shade.texture = gt
				shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
				shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				shade.stretch_mode = TextureRect.STRETCH_SCALE
				shade.anchor_right = 1.0
				shade.anchor_top = 0.78 if foot else 0.0
				shade.anchor_bottom = 1.0 if foot else 0.34
				_light_view.add_child(shade)
	_light_view.visible = what != ""
	_place_light()


## The picture takes the top of the screen, down to the list: more of a tall phone than of an
## open foldable, where the list needs the room.
func _place_light() -> void:
	if _light_gap == null:
		return
	var h := _light_box.size.y
	var tall := clampf(h * 0.4, 330.0, 640.0) if _light_view.visible else 0.0
	_light_view.offset_bottom = tall
	_light_gap.custom_minimum_size.y = maxf(0.0, tall - 150.0)
	_light_gap.visible = _light_view.visible


## A prize waiting on the road: the list opens scrolled down to its CLAIM (the rules above it
## are what a returning player has read already).
func _light_to_claim() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not light_visible():
		return
	for b in _light_steps.find_children("*", "Button", true, false):
		if (b as Button).text == "CLAIM":
			_light_scroll.scroll_vertical = maxi(0, int(_light_road.position.y) - 8)   # the road from its heading
			_light_scroll.ensure_control_visible(b.get_parent().get_parent() as Control)
			return


func light_visible() -> bool:
	return _light_box != null and _light_box.visible


## The event's name, its days left, its story, its four rules and its road.
func refresh_light() -> void:
	var cfg := Game._load_save()
	var le := LightEvents.current()
	var live := not le.is_empty()
	if not live:
		le = LightEvents.coming()
	if le.is_empty():
		return
	_light_title.text = str(le.name)
	_light_title.label_settings.font_color = (le.color as Color).lerp(GOLD, 0.35)
	_light_when.text = ("One-week event  ·  ends in %s" if live else "One-week event  ·  begins in %s") % Events.time_text(LightEvents.seconds_left(le))
	_light_story.text = no_widow(str(le.story))
	for c in _light_rules.get_children():
		_light_rules.remove_child(c)
		c.queue_free()
	for id: String in LightEvents.rules(le):
		var r := Curses.get_curse(id)
		_light_rules.add_child(_rule_row({"id": id, "title": r.title, "text": Curses.words(r), "kind": r.get("kind", "harm")}))
	# (build 975: an event with a picture opens on it; then its road and its own prize, what is
	# new in its runs, and the rules last. The others keep their words first.)
	var scene := str(le.get("scene", ""))
	_light_picture(scene)
	if scene != "":   # (over a picture its line needs a dark ground of its own)
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(0.03, 0.02, 0.05, 0.72)
		pill.set_corner_radius_all(14)
		pill.content_margin_left = 16
		pill.content_margin_right = 16
		pill.content_margin_top = 2
		pill.content_margin_bottom = 3
		_light_when.add_theme_stylebox_override("normal", pill)
		_light_when.autowrap_mode = TextServer.AUTOWRAP_OFF
		_light_when.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		_light_when.remove_theme_stylebox_override("normal")
	var inner := _light_road.get_parent()
	var rules := _light_rules.get_parent()
	inner.move_child(rules, inner.get_child_count() - 1 if scene != "" else 1)
	_light_story.visible = scene == ""
	for c in _light_news.get_children():
		_light_news.remove_child(c)
		c.queue_free()
	var news: Array = le.get("news", [])
	_light_news.visible = not news.is_empty()
	if not news.is_empty():
		_light_news.add_child(label("ONLY IN THESE RUNS", 15, GOLD))
		for w: Array in news:
			_light_news.add_child(_news_row(str(w[0]), str(w[1]), str(w[2])))
	var n := int(le.n)
	var have := LightEvents.rooms(cfg, n)
	var top := int(LightEvents.STEPS[LightEvents.STEPS.size() - 1].at)
	_light_count.text = "Rooms cleared with these rules: %d / %d" % [mini(have, top), top]
	_light_bar.max_value = float(top)
	_light_bar.value = float(mini(have, top))
	for c in _light_steps.get_children():   # (CLAIM's own press is still running: freed after it)
		_light_steps.remove_child(c)
		c.queue_free()
	var got := LightEvents.claimed(cfg, n)
	var steps := LightEvents.STEPS.size()
	if scene != "":
		# the small prizes side by side, and the outfit on a big card of its own
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		_light_steps.add_child(row)
		for i in steps - 1:
			row.add_child(_light_tile(i, have, got.has(i), live))
		_light_steps.add_child(_light_prize(cfg, le, steps - 1, have, got.has(steps - 1), live))
	else:
		for i in steps:
			_light_steps.add_child(_light_step(cfg, le, i, have, got.has(i), live))
	_light_play.disabled = not live
	_light_play.text = str(le.get("play", "PLAY WITH THESE RULES")) if live else "BEGINS IN " + Events.time_text(LightEvents.seconds_left(le)).to_upper()


## One thing only this event's runs have: its picture, its name and what it does.
func _news_row(pic: String, title: String, text: String) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.17, 0.08, 0.1, 0.97)
	sb.border_color = Color(1.0, 0.62, 0.3, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)
	var img := TextureRect.new()
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.texture = load(pic)
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.custom_minimum_size = Vector2(92, 92)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(img)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	h.add_child(words)
	words.add_child(label(title, 21, Color(1.0, 0.8, 0.5), HORIZONTAL_ALIGNMENT_LEFT))
	words.add_child(label(text, 17, Color(0.9, 0.87, 0.92), HORIZONTAL_ALIGNMENT_LEFT))
	return panel


func _light_plate(claimed: bool, reached: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.16, 0.09, 0.97) if claimed else Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Color(0.5, 1.0, 0.6, 0.85) if claimed else (Color(GOLD, 0.9) if reached else Color(GOLD, 0.35))
	sb.set_border_width_all(3 if reached and not claimed else 2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	return sb


## The foot of a prize: CLAIM once it is reached, CLAIMED after, the rooms it takes before.
func _light_foot(i: int, have: int, claimed: bool, live: bool, wide: float, words := "%d / %d") -> Control:
	var at := int(LightEvents.STEPS[i].at)
	if claimed or have < at or not live:
		var l := label("CLAIMED" if claimed else words % [mini(have, at), at], 16, Color(0.6, 1.0, 0.65) if claimed else Color(0.78, 0.75, 0.84))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		return l
	var b := button("CLAIM", 20, Color(0.3, 0.2, 0.06, 0.97), GOLD)
	b.custom_minimum_size = Vector2(wide, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): light_claim.emit(i), CONNECT_DEFERRED)
	return b


## A small prize of the road: its picture, how much of it, its rooms.
func _light_tile(i: int, have: int, claimed: bool, live: bool) -> Control:
	var st: Dictionary = LightEvents.STEPS[i]
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _light_plate(claimed, have >= int(st.at)))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	var pic := LookShots.prize_rect(str(st.kind), 76, have < int(st.at))
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var what := label("%s coins" % thousands(int(st.n)) if str(st.kind) == "coins" else "Bone Drop", 18, Color(0.6, 1.0, 0.65) if claimed else Color(0.95, 0.93, 1.0))
	what.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(what)
	v.add_child(_light_foot(i, have, claimed, live, 100))
	return panel


## The road's last prize, an outfit of the event's own, big: the player's hero wearing it.
func _light_prize(cfg: ConfigFile, le: Dictionary, i: int, have: int, claimed: bool, live: bool) -> Control:
	var lk: Array = le.look
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _light_plate(claimed, have >= int(LightEvents.STEPS[i].at))
	if not claimed:
		sb.bg_color = Color(0.13, 0.07, 0.2, 0.97)
		sb.border_color = Color(GOLD, 0.95)
		sb.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	panel.add_child(h)
	var pic := TextureRect.new()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.custom_minimum_size = Vector2(200, 250)   # (the square picture's empty sides are cut)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.material = HeroStage._see_through()
	LookShots.want(Heroes.selected(cfg), str(lk[0]), str(lk[1]), func(t: Texture2D) -> void:
		if is_instance_valid(pic):
			pic.texture = t)
	h.add_child(pic)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6)
	h.add_child(words)
	words.add_child(label("THE LAST PRIZE", 15, GOLD))
	words.add_child(label(LightEvents.look_label(cfg, le), 26, Color(0.6, 1.0, 0.65) if claimed else Color.WHITE))
	words.add_child(label("It moves, every hero can wear it, and only this event gives it.", 16, Color(0.85, 0.82, 0.92)))
	words.add_child(_light_foot(i, have, claimed, live, 200, "%d / %d rooms"))
	return panel


func _light_step(cfg: ConfigFile, le: Dictionary, i: int, have: int, claimed: bool, live: bool) -> Control:
	var st: Dictionary = LightEvents.STEPS[i]
	var reached := have >= int(st.at)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.16, 0.09, 0.97) if claimed else Color(0.1, 0.08, 0.13, 0.95)
	sb.border_color = Color(0.5, 1.0, 0.6, 0.85) if claimed else (Color(GOLD, 0.9) if reached else Color(GOLD, 0.35))
	sb.set_border_width_all(3 if reached and not claimed else 2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	panel.add_child(h)
	var what := ""
	match str(st.kind):
		"coins":
			h.add_child(LookShots.prize_rect("coins", 64, not reached))
			what = "%s coins" % thousands(int(st.n))
		"drop":
			h.add_child(LookShots.prize_rect("drop", 64, not reached))
			what = "Bone Drop"
		_:
			var lk: Array = le.look
			var pic := TextureRect.new()
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.custom_minimum_size = Vector2(64, 64)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pic.material = HeroStage._see_through()
			LookShots.want(Heroes.selected(cfg), str(lk[0]), str(lk[1]), func(t: Texture2D) -> void:
				if is_instance_valid(pic):
					pic.texture = t)
			h.add_child(pic)
			what = LightEvents.look_label(cfg, le)
			if LightEvents.look_owned(cfg, le) and not claimed:
				what += " (found: %d coins)" % LightEvents.LOOK_COINS
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	h.add_child(words)
	var top := label(what, 20, Color(0.6, 1.0, 0.65) if claimed else Color(0.95, 0.93, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	words.add_child(top)
	var sub := label("%d rooms" % int(st.at), 16, Color(0.75, 0.72, 0.8), HORIZONTAL_ALIGNMENT_LEFT)
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	words.add_child(sub)
	if claimed:
		var done := label("CLAIMED", 17, Color(0.6, 1.0, 0.65))
		done.autowrap_mode = TextServer.AUTOWRAP_OFF
		done.custom_minimum_size.x = 120
		h.add_child(done)
	elif reached and live:
		var b := button("CLAIM", 20, Color(0.3, 0.2, 0.06, 0.97), GOLD)
		b.custom_minimum_size = Vector2(120, 50)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): light_claim.emit(i), CONNECT_DEFERRED)
		h.add_child(b)
	else:
		var left := label("%d / %d" % [mini(have, int(st.at)), int(st.at)], 17, Color(0.75, 0.72, 0.8))
		left.autowrap_mode = TextServer.AUTOWRAP_OFF
		left.custom_minimum_size.x = 120
		h.add_child(left)
	return panel


func show_event(v: bool) -> void:
	if v:
		Sfx.play("click")
		_event.open_event(Game._load_save())
		if _event._launch_t < 0.0:   # (a first visit's launch shows it when it ends)
			explain_once("event", _event)
	else:
		_event.visible = false


func event_visible() -> bool:
	return _event.visible


## Version 135: the big splash when an event, or a new chapter of it, begins.
func show_event_splash(kicker: String, title: String, line: String, story: String, clock: String, eclipse: bool) -> void:
	_splash.play(kicker, title, line, story, clock, eclipse)


func splash_visible() -> bool:
	return _splash.visible


func hide_event_splash() -> void:
	_splash.visible = false


## Android back on the event screen: the road page first, then the screen.
func event_back() -> void:
	_event.back()


## After a claim or a casket: the event screen and the title banner again.
func refresh_event() -> void:
	if _event.visible:
		_event.refresh(Game._load_save())
	refresh_event_banner()


## Moon Caskets on the Bone Drop screen (drop_screen.gd in casket mode).
func open_caskets(n: int, opener: Callable) -> void:
	_drops.opener = opener
	_drops.open_screen(n, true)


## Moon Shards this run on the HUD (-1 hides them: not an event run).
func set_shards(n: int) -> void:
	_shard_box.visible = n >= 0
	if n < 0:
		return
	var was := _shard_label.text
	_shard_label.text = Hud.thousands(n)
	if was != _shard_label.text and n > 0:
		_shard_pop = 1.0


## The Moon Surge on screen: `k` (0-1) how strong, `warn` the pulse before one starts, and
## `eclipse` the Queen's Eclipse darkening the screen instead.
func set_surge(k: float, warn: bool, eclipse := false) -> void:
	if eclipse:
		_eclipse_dim.color.a = 0.12 * k   # v217: was 0.5 (with k up to 0.7); v219 review: 0.3 -> 0.12
		_eclipse_dim.visible = _eclipse_dim.color.a > 0.003   # version 384
		return
	_surge_warn = warn
	_surge_edge.set_meta("k", k)


## Bone Feast's plate (feast_plate.gd): under the blessings, on the left.
var _plate: PlateMeter

## A dish landed on it.
func plate_pop() -> void:
	if _plate != null:
		_plate.pop = 1.0


func _tick_plate(delta: float) -> void:
	var on := (FeastPlate.on() or HuntHorn.on()) and (Game.state == Game.State.PLAYING or Game.state == Game.State.PAUSED or Game.state == Game.State.TRANSITION)
	if not on:
		if _plate != null:
			_plate.visible = false
		return
	if _plate == null:
		_plate = PlateMeter.new()
		_coins_box.get_parent().add_child(_plate)
	_plate.be(HuntHorn.on())
	_plate.visible = true
	var y := maxf(BLESS_Y, _bless_row.position.y if _bless_row.visible else 0.0) + (BLESS_SIZE + 8.0 if _bless_row.visible else 0.0)
	_plate.position = Vector2(8.0, lerpf(_plate.position.y, y, minf(1.0, delta * 10.0)) if _plate.position.y > 0.0 else y)
	_plate.tick(delta)


func _event_process(delta: float) -> void:
	_tick_plate(delta)
	if _shard_box.visible:
		_shard_pop = move_toward(_shard_pop, 0.0, delta * 3.0)
		var sc := 1.0 + 0.3 * _shard_pop
		_shard_label.scale = Vector2(sc, sc)
		_shard_icon.queue_redraw()
	var k := float(_surge_edge.get_meta("k", 0.0))
	var want := k * (0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * 7.0))
	if _surge_warn:
		want = maxf(want, 0.35 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 14.0)))
	_surge_edge.modulate.a = want


## Version 413 (re-review of v410, fix 3): the boss bar's badge, a crowned skull on a dark
## disc ringed in the boss's own colour.
## Bone Feast (build 974): the hero's plate, a roast on a dish in an iron ring with a notch
## for each dish. Full, the ring turns gold and drains while the hero is a giant.
## Hunter's Week (build 985): the hunting horn in the same ring, filled with trophies; it
## drains while the ghost hounds run.
class PlateMeter extends Control:
	const D := 74.0
	const PICS := ["res://art/ui/feast_plate.png", "res://art/ui/hunt_horn.png"]
	const INKS := [[Color(1.0, 0.62, 0.2), Color(1.0, 0.86, 0.34), Color(0.17, 0.1, 0.1), Color(0.5, 0.2, 0.08), Color(0.24, 0.16, 0.13)],
		[Color(1.0, 0.76, 0.28), Color(0.5, 1.0, 0.76), Color(0.07, 0.14, 0.13), Color(0.08, 0.36, 0.28), Color(0.12, 0.2, 0.18)]]   # (filling, running, dish, dish while it runs, empty ring)
	var pop := 0.0
	var _shown := 0.0
	var _pic: Texture2D
	var _horn := false

	func _init() -> void:
		size = Vector2(D, D)
		pivot_offset = size * 0.5
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Which of the two it is (the HUD outlives the run).
	func be(horn: bool) -> void:
		if _pic == null or horn != _horn:
			_horn = horn
			_shown = 0.0
			_pic = load(PICS[1 if horn else 0]) as Texture2D

	func _runs() -> bool:
		return HuntHorn.hunting() if _horn else FeastPlate.giant()

	func _full() -> int:
		return HuntHorn.FULL if _horn else FeastPlate.FULL

	func _has() -> int:
		return HuntHorn.fill if _horn else FeastPlate.plate

	func tick(delta: float) -> void:
		pop = move_toward(pop, 0.0, delta * 3.2)
		var big := _runs()
		var run := HuntHorn.left / HuntHorn.LASTS if _horn else FeastPlate.left / FeastPlate.LASTS
		var want := run if big else float(_has()) / _full()
		_shown = want if big else move_toward(_shown, want, delta * 1.6)
		var beat := 0.05 * absf(sin(Time.get_ticks_msec() * 0.009)) if big or _has() >= _full() else 0.0
		scale = Vector2.ONE * (1.0 + 0.28 * sin(pop * PI) + beat)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := D * 0.5 - 2.0
		var big := _runs()
		var ink: Array = INKS[1 if _horn else 0]
		draw_circle(c + Vector2(0, 2), r + 1.0, Color(0, 0, 0, 0.45))
		draw_circle(c, r, HudKit.IRON_LIP)
		draw_circle(c, r - 2.0, Color(0.06, 0.035, 0.05))
		var w := 7.0
		var ring := r - 6.0
		draw_arc(c, ring, 0.0, TAU, 48, ink[4], w, true)
		if _shown > 0.001:
			draw_arc(c, ring, -PI * 0.5, -PI * 0.5 + TAU * minf(_shown, 1.0), 48, ink[1] if big else ink[0], w, true)
		if not big:
			for i in _full():
				var v := Vector2.UP.rotated(TAU * i / _full())
				draw_line(c + v * (ring - w * 0.5 - 0.5), c + v * (ring + w * 0.5 + 0.5), Color(0.06, 0.035, 0.05), 2.4)
		draw_circle(c, ring - w * 0.5 - 1.0, ink[3] if big else ink[2])
		if _pic != null:
			var k := (ring - w * 0.5) * 2.0 * (1.06 if big else 0.96)
			var dim := 1.0 if big or _has() > 0 else 0.55
			draw_texture_rect(_pic, Rect2(c - Vector2(k, k) * 0.5, Vector2(k, k)), false, Color(dim, dim, dim))


class BossBadge extends Control:
	var col := Color(1.0, 0.36, 0.26)
	## Version 424 (re-review of v420, fix 4): the boss's own face (art/ui/bosses/<Class>.png),
	## drawn in the round in its colour; null draws the old crowned skull.
	var tex: Texture2D
	## Version 695 (review of 686, fix 2): which phase the fight is in, as two pips on the
	## ring's foot (the PHASE 1 word had a row of its own over the bar).
	var phase := 0

	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, 2)
		var r := minf(size.x, size.y) * 0.5 - 2.0
		draw_circle(c, r, Color(0.06, 0.03, 0.06))
		_face(c, r)
		if phase > 0:
			for i in 2:
				var p := c + Vector2((i - 0.5) * 11.0, r - 1.0)
				draw_circle(p + Vector2(0, 1), 5.2, Color(0, 0, 0, 0.6))
				draw_circle(p, 4.6, Color(0.06, 0.03, 0.06))
				if i < phase:
					draw_circle(p, 3.2, HudKit.BONE if i == 0 else col.lightened(0.35))
				else:
					draw_arc(p, 2.6, 0.0, TAU, 12, HudKit.BONE_SHADE, 1.2, true)

	func _face(c: Vector2, r: float) -> void:
		if tex != null:
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			var ri := r - 3.0
			for i in 40:
				var a := TAU * i / 40.0
				var v := Vector2(cos(a), sin(a))
				pts.append(c + v * ri)
				uvs.append(Vector2(0.5, 0.5) + v * 0.5)
			draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
			draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(0.06, 0.03, 0.06), 6.0, true)
			draw_arc(c, r - 2.0, 0.0, TAU, 48, col, 4.0, true)
			return
		draw_arc(c, r - 1.5, 0.0, TAU, 40, col, 3.0, true)
		var bone := Color(0.96, 0.92, 0.84)
		var s := r / 22.0
		draw_circle(c + Vector2(0, -1) * s, 11.0 * s, bone)
		draw_rect(Rect2(c + Vector2(-6.5, 5) * s, Vector2(13, 7) * s), bone)
		for sx in [-1.0, 1.0]:
			draw_circle(c + Vector2(sx * 4.4, 0) * s, 3.3 * s, col.darkened(0.55))
			draw_circle(c + Vector2(sx * 4.4, 0) * s, 1.4 * s, col.lightened(0.2))
		for k in 3:
			draw_line(c + Vector2(-3.5 + 3.5 * k, 8) * s, c + Vector2(-3.5 + 3.5 * k, 12) * s, Color(0.06, 0.03, 0.06), 1.5 * s)
		var gold := Color(1.0, 0.8, 0.25)
		var base := c + Vector2(0, -11) * s
		draw_colored_polygon(PackedVector2Array([base + Vector2(-9, 2) * s, base + Vector2(-9, -6) * s, base + Vector2(-4.5, -1) * s,
			base + Vector2(0, -8) * s, base + Vector2(4.5, -1) * s, base + Vector2(9, -6) * s, base + Vector2(9, 2) * s]), gold)


## Version 424 (re-review of v420, fix 3): when the hero stands behind a big boss (the
## camera looks down at a slant, so a tall boss covers the floor behind it), a bright ring
## round the hero's feet and a bobbing arrow over their head are drawn over the boss, in the
## hero's own colour with a dark edge. The see-through ghost alone was lost on a pale boss.
class HeroBehindMark extends Control:
	var _on := 0.0
	var _drawn := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	const SightLib = preload("res://scripts/sight.gd")
	var _check := 0.0
	var _hidden := false

	## Version 432 (re-review of v428, fix 3): whether a boss, or a skeleton close by, stands
	## between the camera and the hero, worked out from their meshes (Sight). v424 guessed
	## from a window behind the boss and missed the Crystal Tyrant's spread spikes and the
	## Colossus's arms; a crowd of skeletons on the hero got no mark at all.
	static func hidden_by_boss(h: Hero) -> bool:
		var cam := h.get_viewport().get_camera_3d()
		if cam == null:
			return false
		var eye := cam.global_position
		for a: Actor in Actor.all:
			var e := a as Enemy
			if e == null or e.dead or not e.is_visible_in_tree():
				continue
			if not e.is_boss and e.global_position.distance_squared_to(h.global_position) > 9.0:
				continue
			# (a skeleton hides the hero when it covers two of the three points; a boss with one,
			# its body is big enough that the rest is hard to find)
			if SightLib.hides(e, eye, h) >= (1 if e.is_boss else 2):
				return true
		return false

	## Version 442 (road to 9.5, rebuild 3): three or more skeletons round the hero show the
	## arrow too, hidden or not, so in a pile the eye goes straight to the hero.
	static func _crowded(h: Hero) -> bool:
		var n := 0
		for a: Actor in Actor.all:
			var e := a as Enemy
			if e != null and not e.dead and e.is_visible_in_tree() and e.global_position.distance_squared_to(h.global_position) < 6.25:
				n += 1
				if n >= 3:
					return true
		return false

	func _process(delta: float) -> void:
		var h := Game.hero
		var want := 0.0
		_check -= delta
		if Game.state == Game.State.PLAYING and h != null and is_instance_valid(h) and not h.dead:
			if _check <= 0.0:
				_check = 0.1
				_hidden = hidden_by_boss(h) or _crowded(h)
			want = 1.0 if _hidden else 0.0
		else:
			_hidden = false
		_on = move_toward(_on, want, delta * (8.0 if want > _on else 3.0))
		if _on > 0.0 or _drawn:
			queue_redraw()

	func _draw() -> void:
		_drawn = _on > 0.0
		var h := Game.hero
		var cam := get_viewport().get_camera_3d()
		if _on <= 0.0 or h == null or not is_instance_valid(h) or cam == null:
			return
		var col: Color = h.xray_tint
		col = CharacterVisual.hero_ink(col)
		var ink := Color(0.03, 0.02, 0.06, 0.9 * _on)
		var bright := Color(col.r, col.g, col.b, _on)
		var head := cam.unproject_position(h.global_position + Vector3.UP * 2.1)
		var t := Time.get_ticks_msec() * 0.001
		# (v437, 12-critic review fix 2: the flat ring drawn here sat across the hero's belly
		# like a band; the hero's own floor ring, kept off the hero's body, marks the feet now)
		# the arrow over the head, bobbing
		var tip := head + Vector2(0, -10.0 - 6.0 * absf(sin(t * 5.0)))
		var tri := PackedVector2Array([tip, tip + Vector2(-17, -20), tip + Vector2(-6, -20), tip + Vector2(-6, -34),
			tip + Vector2(6, -34), tip + Vector2(6, -20), tip + Vector2(17, -20)])
		var edge := tri.duplicate()
		edge.append(tip)
		draw_polyline(edge, ink, 8.0, true)
		draw_colored_polygon(tri, bright)


## Version 430 (re-review of v428, fix 1, "dead floor under the buttons"): in a fight a
## dark band rises behind DASH and the special, from a little above the buttons to the
## bottom of the screen, so the strip of floor past the near wall there reads as the control
## deck, not as empty floor. The camera keeps the room's near wall at its top (_room_focus).
class FightDeck extends TextureRect:
	var _on := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.015, 0.035, 0.0))
		g.set_color(1, Color(0.02, 0.015, 0.035, 0.78))
		g.add_point(0.4, Color(0.02, 0.015, 0.035, 0.42))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
		t.width = 4
		t.height = 64
		texture = t
		stretch_mode = TextureRect.STRETCH_SCALE
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		modulate.a = 0.0

	func _process(delta: float) -> void:
		var hud := get_parent() as Hud
		var r: Rect2 = hud.button_rect() if hud != null else Rect2()
		var want := 1.0 if Game.state == Game.State.PLAYING and r.size != Vector2.ZERO else 0.0
		_on = move_toward(_on, want, delta * 3.0)
		modulate.a = _on
		visible = _on > 0.0
		if r.size != Vector2.ZERO:
			var vs := get_viewport().get_visible_rect().size
			position = Vector2(0, r.position.y - 70.0)
			size = Vector2(vs.x, vs.y - position.y)


## Version 693: the Daily hero line ("Knight · 3 floors · score x1.3") breaks before the
## score, not after a dot, when its column is too narrow for it.
func _daily_fit() -> void:
	if _daily_meta == null or _daily_meta.size.x < 40.0:
		return
	var one := _daily_meta.text.replace("\nscore", " · score")
	var font: Font = _daily_meta.label_settings.font if _daily_meta.label_settings.font else ThemeDB.fallback_font
	var t := one
	if font.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, _daily_meta.label_settings.font_size).x > _daily_meta.size.x - 2.0:
		t = one.replace(" · score", "\nscore")
	if t != _daily_meta.text:
		_daily_meta.text = t
