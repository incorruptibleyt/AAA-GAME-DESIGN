class_name Autoplay
extends Node
## A simple robot player used to test the game without a person holding the phone.
## Start Godot with:  -- autoplay [god] [shop] [shots=<folder>]
## `startfloor=N` (version 309) starts the run on floor N the way the title's button does.
## `quick` (version 310) plays Quick Play: the last stand and a boss on a place already reached.
## `legend=wisp,raven` (version 312) owns and wears those Legend Vault looks.
## `shop` buys what it can afford in the Armory and its Vault before the first run (`coins=N`
## gives it N coins first). `vault` owns every Vault blessing without paying.
## `quittest` quits the first run from the pause menu and starts again.
## After a blessing it picks one of the two doors at random.
## It walks through every room, picks the first blessing each time, and prints what happened.
## Crypt Pass: `pass` plays as if it were owned, `daily` starts the Daily Crypt, `curses=a,b`
## switches curses on, `passmenu` / `cursemenu` take pictures of those screens, and
## `freeend` buys the Pass on the end-of-free-game screen (try with `floor=5`).
## Saved runs: `killat=N` closes the game as room N starts (like Android killing it), and
## `continue` presses CONTINUE on the title screen. `trial=mage` plays a free trial run,
## `dailymenu` takes a picture of the Daily Crypt screen, and `share` prints the first share
## text offered (a Daily Crypt, a first boss kill or a new best score).
## Endless loops: at the end of a loop it descends and takes the first Omen while `runs` lasts,
## then banks. `bank` banks at once, and `loopquit` closes the game on the end-of-loop screen.
## `loopmenu` (with `floor=5 room=6 runs=2 shots=...`) fells the boss at once and takes
## pictures of the end-of-loop screen, the Omens and the first room of loop 2.
## `die` lets the hero fall a second into the run (for pictures of the end screens).
## `endback` presses Android Back on the first end screen (death, victory or the end of the
## free game) and prints what the title offers afterwards.
## `intro` plays the opening animation first (other robot runs skip it) and, with `shots=`, takes
## pictures through it (`intromarks=1.2,1.5` picks the moments); `introskip` taps the screen half a second in.
## `slowphone` feeds the frame-rate watcher 30 frames a second, to check the switch to Low graphics.
## `heromenu` pictures every hero on the Heroes screen (then taps UNLOCK on the Mage); `modesmenu` pictures the title and
## the Modes screen, `newfoes` (with `floor=2 god`) the Frost Wraith and Cinder Skeleton up
## close, `props` (with `floor=N`) the floor's own props, and `bigshots` draws at half size
## between pictures (for 1080 x 1920 store screenshots). `chains=1.2,2,3` (with `die`)
## fills in the chain reached in each room before, to picture the Daily Crypt share card.

var _blizzard_runs := 0   # v243: times it headed for a brazier (the report line)
var _surge_held := 0.0
var god := false
var start_room := 1
var runs := 1
var gallery := false
var elites := false
var hero_lineup := false
var hero_menu := false
var spider_shot := false
var _hero_choice := ""
var shop := false
var quit_test := false
var _quit_done := false
var _more_shot := false
var _more_busy := false
var _shopped := false
var _gallery_t := -1.0
var _pile: PackedStringArray = []
var _speclab := false   # v604: a pack ahead of the hero, the special cast, pictures through it
var _spec_spin := 0
var _paused_once := false
var _card_pause := 0   # v600 'cardpause': 1 = waiting, 2 = paused over the cards, 3 = done
var _dumped_room := -1
var shots_dir := ""
var _t := 0.0
var _next_shot := 1.0
var _shot_n := 0
var _dodge := Vector3.ZERO
var _last_state := -1
var _dashes := 0
var _perfect_shots := 0
var _special_shots := 0
var _force_special := false
var _perks: PackedStringArray = []
var _omens: PackedStringArray = []   # v241: `omens=graves,stalker,night` from the first room
var _card_shot := false
var _intro_shots := OS.get_environment("INTRO_AT") != ""
var _intro_at := float(OS.get_environment("INTRO_AT"))
var _intro_from := 0
var _intro_last := 0
var _cards_shot := false
var _door_kind := ""
var _door_shot := false
var _pass_menu := false
var _curse_menu := false
var _free_end_test := false
var _free_end_done := false
var _kill_at := 0
var _plate := 0
var _continue := false
var _trial := ""
var _daily_menu := false
var _modes_menu := false
var _cloud_test := false
var _weekly_shot := false
var _stars_menu := false   # Dec 16 fix 4: `starsmenu` a level-20 hero with 3 Legend Stars to give   # Dec 16 fix 2: `cloudtest` pictures the cloud save offer, then loads it
var _chains: Array = []
var _new_foes := false
var _props := false
## "bigshots": draw the 3D at half size between pictures, so a 1080 x 1920 window plays
## fast enough to reach the blessing and door screens (store screenshots).
var _big_shots := false
var _shot_gap := 4.0   # shotgap=<s>: seconds between run pictures (v730: store screenshots)
var _title_shot := false
var _share := false
var _bank := false
var _loop_quit := false
var _loop_menu := false
var _answering := false
var _die := false
var _end_back := false
## "icons": a picture of every blessing's badge, then quit.
var _icons := false
var _intro_skip := false
var _intro_seen := false
## Moments of the opening animation to picture (seconds into it).
var _intro_marks: Array = [0.1, 0.3, 0.6, 1.0, 1.3, 1.7, 1.95, 2.06, 2.2, 2.6, 3.0, 3.4, 3.6, 3.75]
## "slowphone": pretends the phone only manages 30 frames a second, to check that the game
## switches itself to Low graphics (and that a chosen setting is left alone).
var _slow_phone := false
var _slow_t := -1.0
## "doorkind=treasure" (or champion, spring, shrine): always take a door of that kind.
## "cards=a,b,c": the first blessing pick offers exactly these cards (for pictures).
var _force_cards: Array = []
## "cardframes": pictures of the first blessing deal part way through (version 157).
var _card_frames: Array = []
## The Blood Moon (events.gd): `eday=N` plays day N of the event, `event=run` or
## `event=hunt tier=N` starts it, `eventmenu` takes pictures of the event screens and
## `shards=N caskets=N` fill the event save first. `eid=frostfall` (version 243) makes
## `eday` pick the Frostfall event instead.
var _event_menu := false
## Version 218 (review 4): `days=N` moves the game's clock N days on (to test the
## once-a-day prizes on the next day), and `fastboss` drops a boss to 1 health 3 s in.
var _fast_boss := false
var _boss_hp := 0.0   # `bosshp=0.15` starts the boss at 15% health (the store video's boss going down)
var _event_lobby := false
## The Crypt Race (race.gd): `race` races (with `runs=N`, N races in a row), `trophies=N` sets
## the trophies first, `racemenu` takes pictures of the lobby, search, VS card, the race,
## the result and the Race Road, `raceskill=hard` forces the rival's skill, `racelose` stands
## still so the rival wins, and `racedown` knocks the hero down once in room 1.
var _race := false
var _race_menu := false
var _race_started := false
var _race_skill := ""
var _race_lose := false
var _race_down := false
var _race_wins := 0
var _dealt_said := ""
var _form_shot := false
var _chase_form := false
var _race_count := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if "pacttest" in OS.get_cmdline_user_args():
		# Dec 19 2026 (80-critic review fix 4): 3,000 picks of three on floor 3, without a Pact
		# and with each one: how often each family comes, and how often a Pact is offered.
		Game.floor_num = 3
		Game.first_run = false
		for pact in ["", "pact_flame", "pact_frost", "pact_shot", "pact_bone"]:
			var taken := {} if pact == "" else {pact: 1}
			var fam := {}
			var pacts := 0
			for i in 3000:
				for u: Dictionary in Upgrades.roll(taken, 3):
					fam[u.family] = int(fam.get(u.family, 0)) + 1
					if u.has("pact"):
						pacts += 1
			print("[pacttest] %s: families %s, pacts offered %d" % [pact if pact != "" else "none", fam, pacts])
		get_tree().quit()
		return
	if "wordcheck" in OS.get_cmdline_user_args():
		# Version 675: the word robot (word_check.gd) only, then quit (1 if anything failed).
		await get_tree().create_timer(0.5).timeout
		var fails := WordCheck.run(Game.hud)
		get_tree().quit(1 if fails > 0 else 0)
		return
	for a in OS.get_cmdline_user_args():
		if a == "god":
			god = true
		elif a == "slowphone":
			_slow_phone = true
		elif a == "introskip":
			_intro_skip = true
		elif a.begins_with("intromarks="):
			_intro_marks = Array(a.substr(11).split(",")).map(func(m): return float(m))
		elif a.begins_with("floor="):
			Game.floor_num = int(a.substr(6))
		elif a.begins_with("startfloor="):
			# Version 309: a new run on this start floor, as if picked on the title (and reached).
			var scfg := Game._load_save()
			var sf := int(a.substr(11))
			scfg.set_value("settings", "start_floor", sf)
			if int(scfg.get_value("stats", "best_floor", 1)) < sf:
				scfg.set_value("stats", "best_floor", sf)
			Game.write_save(scfg)
		elif a == "shop":
			shop = true
		elif a == "vault":
			# Every Vault blessing owned, so they can turn up in the blessing picks.
			var cfg := Game._load_save()
			for v: Dictionary in Armory.VAULT:
				cfg.set_value(Armory.VAULT_SECTION, v.id, true)
			Game.write_save(cfg)
		elif a == "quittest":
			quit_test = true
		elif a.begins_with("coins="):
			Game.coins = int(a.substr(6))
		elif a == "elites":
			elites = true
		elif a.begins_with("pile="):   # v603: a still pile of skeletons on the hero (kinds, the first ones elites)
			gallery = true
			_pile = a.substr(5).split(",")
		elif a == "spiderroom":
			# Test the spider rooms: make the first rooms the spider nest and spider hall.
			Game._run[0] = Layouts.MEDIUM[0]
			Game._run[1] = Layouts.HARD[0]
		elif a == "spiders":
			spider_shot = true
		elif a == "heromenu":
			hero_menu = true
		elif a == "heroes":
			hero_lineup = true
		elif a.begins_with("hero="):
			_hero_choice = a.substr(5)
		elif a.begins_with("outfit="):
			HeroStyle.robot_outfit = a.substr(7)   # (version 353: the outfits' own shapes in a run)
		elif a.begins_with("legend="):
			Legends.robot = Array(a.substr(7).split(","))
		elif a.begins_with("look="):
			for kv in a.substr(5).split(","):
				var p := kv.split(":")
				if p.size() == 2:
					HeroStyle.robot_looks[p[0]] = p[1]
		elif a == "chaseform":
			_chase_form = true
		elif a.begins_with("perks="):
			_perks = a.substr(6).split(",")
		elif a.begins_with("omens="):
			_omens = a.substr(6).split(",")
		elif a == "special":
			_force_special = true
		elif a == "gallery":
			gallery = true
		elif a == "speclab":   # v604 (review of 598, fix 6): the special landing on a pack
			gallery = true
			_speclab = true
		elif a == "newfoes":
			gallery = true
			_new_foes = true
		elif a.begins_with("shotgap="):
			_shot_gap = float(a.substr(8))
		elif a == "fastclock":   # (hard-pass fix 1a) no slow-phone slow-down in this run
			GameClock.on = false
		elif a.begins_with("maxfps="):   # (hard-pass fix 1a) act like a slow phone: at most N frames a second
			Engine.max_fps = int(a.substr(7))
		elif a == "bigshots":
			_big_shots = true
			get_viewport().scaling_3d_scale = 0.5
		elif a == "props":
			gallery = true
			_props = true
		elif a == "pass":
			Store.test_owned = true
		elif a == "cardpause":   # v600: pause once over the blessing cards, picture it, resume
			_card_pause = 1
		elif a == "daily":
			Game._daily_requested = true
			_skip_first_run()
		elif a.begins_with("legend="):   # version 312: owns and wears these Legend Vault looks
			var lcfg := Game._load_save()
			for id: String in a.substr(7).split(","):
				Legends.give(lcfg, id)
				Legends.wear(lcfg, id)
			Game.write_save(lcfg)
			if Game.hero:
				Game._swap_hero.call_deferred(Game.hero.hero_id, true)   # (the title's hero was built already)
		elif a == "quick":   # version 310: Quick Play (2 rooms and a boss on a reached place)
			Game._quick_requested = true
			_skip_first_run()
		elif a == "rush":   # Dec 16 2026: Boss Rush (every place's boss back to back)
			Game._rush_requested = true
		elif a.begins_with("duel="):   # Dec 22 2026: a REMATCH with this floor's boss
			Game._duel_requested = int(a.substr(5))
			_skip_first_run()
		elif a.begins_with("weekrule="):   # Dec 23 2026: this Weekly Crypt rule whatever the week (weekly.gd RULES)
			Weekly.rule_test = a.substr(9)
		elif a.begins_with("week="):   # and this week (its Sunday, 2026-12-27)
			Weekly.key_test = a.substr(5)
		elif a == "weekly":   # Dec 16 2026: the Weekly Crypt (the week's hero, place and rooms)
			Game._weekly_requested = true
			_skip_first_run()
		elif a == "dive":   # version 280: the Free Dive (floor 6 at floor 3's strength)
			Game._dive_requested = true
			_skip_first_run()
			var dcfg := Game._load_save()
			if Game.record(dcfg, "runs") < 2:   # (FREE DIVE shows from the second run on)
				dcfg.set_value(Game.RECORDS, "runs", 2)
				Game.write_save(dcfg)
		elif a.begins_with("curses="):
			var cfg := Game._load_save()
			for id in a.substr(7).split(","):
				cfg.set_value(Curses.SAVE_SECTION, id, true)
			Game.write_save(cfg)
			_skip_first_run()
		elif a == "passmenu":
			_pass_menu = true
		elif a == "cursemenu":
			_curse_menu = true
		elif a == "freeend":
			_free_end_test = true
		elif a.begins_with("killat="):
			_kill_at = int(a.substr(7))
		elif a == "continue":
			_continue = true
		elif a.begins_with("trial="):
			_trial = a.substr(6)
			_skip_first_run()
		elif a.begins_with("chains="):
			_chains = Array(a.substr(7).split(",")).map(func(c): return float(c))
		elif a == "modesmenu":
			_modes_menu = true
			_skip_first_run()
		elif a == "dailymenu":
			_daily_menu = true
			_skip_first_run()
		elif a == "starsmenu":
			_stars_menu = true
			_skip_first_run()
		elif a == "cloudtest":
			_cloud_test = true
			_skip_first_run()
		elif a == "share":
			_share = true
		elif a == "bank":
			_bank = true
		elif a == "loopquit":
			_loop_quit = true
		elif a == "loopmenu":
			_loop_menu = true
		elif a == "die":
			_die = true
		elif a == "endback":
			_end_back = true
		elif a == "icons":
			_icons = true
		elif a.begins_with("days="):
			TrustClock.offset += int(a.substr(5)) * 86400
			print("[autoplay] clock moved %s days: today is %s" % [a.substr(5), Curses.today()])
		elif a.begins_with("bosshp="):
			_boss_hp = float(a.substr(7))
		elif a == "fastboss":
			_fast_boss = true
		elif a.begins_with("eid="):
			Events.forced_id = a.substr(4)
		elif a.begins_with("eday="):
			Events.forced_day = int(a.substr(5))
			_skip_first_run()
			_event_lobby = true
			# (Version 244: as a returning player, who gets the title taken over by the event.)
			var cfg := Game._load_save()
			cfg.set_value("stats", "wins", maxi(2, int(cfg.get_value("stats", "wins", 0))))
			Game.write_save(cfg)
		elif a.begins_with("event="):
			Game._event_requested = a.substr(6)
			_skip_first_run()
		elif a.begins_with("plate="):   # (Bone Feast: start with so many dishes on the plate)
			_plate = int(a.substr(6))
		elif a == "light":   # Dec 25 2026: a run of the one-week event that is on
			Game._light_requested = true
			_skip_first_run()
		elif a.begins_with("tier="):
			Game._event_tier_requested = int(a.substr(5))
		elif a.begins_with("shards="):
			var cfg := Game._load_save()
			cfg.set_value(Events.section(), "shards", int(a.substr(7)))
			Game.write_save(cfg)
		elif a.begins_with("caskets="):
			var cfg := Game._load_save()
			Events.add_caskets(cfg, int(a.substr(8)))
			Game.write_save(cfg)
		elif a == "eventmenu":
			_event_menu = true
		elif a == "race" or a == "racemenu":
			_race = true
			_race_menu = a == "racemenu"
			_skip_first_run()
			var cfg := Game._load_save()
			cfg.set_value(Game.ASSIST, "f1_clears", maxi(Game.f1_clears(cfg), Race.UNLOCK_CLEARS))
			Game.write_save(cfg)
		elif a.begins_with("trophies="):
			var cfg := Game._load_save()
			cfg.set_value(Race.SECTION, "trophies", int(a.substr(9)))
			cfg.set_value(Race.SECTION, "best", maxi(Race.best(cfg), int(a.substr(9))))
			Game.write_save(cfg)
		elif a.begins_with("raceskill="):
			_race_skill = a.substr(10)
		elif a == "racelose":
			_race_lose = true
		elif a == "racedown":
			_race_down = true
		elif a.begins_with("doorkind="):
			_door_kind = a.substr(9)
		elif a == "cardframes":
			_card_frames = [0.2, 0.36, 0.5, 0.7]
		elif a.begins_with("cards="):
			_force_cards = Array(a.substr(6).split(","))
		elif a.begins_with("runs="):
			runs = int(a.substr(5))
		elif a.begins_with("weather="):   # version 396: the Daily Crypt's weather, whatever the day
			Curses.weather_test = int(a.trim_prefix("weather="))
		elif a.begins_with("room="):
			start_room = int(a.substr(5))
		elif a.begins_with("shots="):
			shots_dir = a.substr(6)
			DirAccess.make_dir_recursive_absolute(shots_dir)
	# The framing probe (robot only, FRAMEPROBE=1): counts, every fifth of a second of a
	# fight, where the hero sits against the HUD, how much of the screen is past the walls,
	# whether a boss hides the hero, and HUD words drawn over other HUD words.
	if OS.get_environment("FRAMEPROBE") != "" and ResourceLoader.exists("res://scripts/frame_probe.gd"):
		var probe: Node = load("res://scripts/frame_probe.gd").new()
		probe.set("out_dir", shots_dir)
		add_child(probe)


## `endback`: Android Back on the end screen, then what the title offers.
func _back_at_end() -> void:
	set_process(false)
	print("[autoplay] back button on %s, floor %d: saved run %s, first run %s, end text: %s" % [Game.State.keys()[Game.state], Game.floor_num,
		not RunSave.read().is_empty(), Game.first_run, Game.hud._end_stats.text.replace("\n", " / ")])
	if shots_dir != "":
		await _shot()
	Game._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await get_tree().create_timer(1.5).timeout
	print("[autoplay] after back: state=%s, title CONTINUE '%s'" % [Game.State.keys()[Game.state], Game.continue_text()])
	if shots_dir != "":
		await _shot()
	if "thenplay" in OS.get_cmdline_user_args():
		# Dec 19 2026 (80-critic review bug 1): PLAY from the title after a side mode; the run
		# must be a normal floor 1 (5 rooms), not the mode's last crypt.
		Game._on_play_pressed()
		await get_tree().create_timer(4.0).timeout
		print("[autoplay] then PLAY: state=%s floor %d, rooms %d, rush %s, weekly %s, quick %s" % [Game.State.keys()[Game.state],
			Game.floor_num, Game._run.size(), Game.rush, Game.weekly, Game.quick])
		if shots_dir != "":
			await _shot()
		get_tree().quit()
		return
	if "remindask" in OS.get_cmdline_user_args():
		# Version 143: the reminders question comes a moment after the title is back.
		for i in 30:
			if Game.hud.reminders_ask_visible():
				break
			await get_tree().create_timer(0.2).timeout
		print("[autoplay] reminders question shown: ", Game.hud.reminders_ask_visible())
		if Game.hud.reminders_ask_visible():
			await get_tree().create_timer(0.5).timeout
			if shots_dir != "":
				await _shot()
			Game.hud.reminders_answered.emit("remindyes" in OS.get_cmdline_user_args())
			await get_tree().create_timer(0.3).timeout
			print("[autoplay] reminders now: ", PhoneReminders.on(Game._load_save()), "\n", PhoneReminders.describe(PhoneReminders.last_list))
			if shots_dir != "":
				await _shot()
	get_tree().quit()


## `eventmenu`: the title taken over, the event screen (top and bottom), the event road,
## a claim, and Moon Caskets opened.
func _event_pictures() -> void:
	var e := Events.current()
	print("[autoplay] event day %d active=%s chapter=%d eclipse=%s double=%s lobby=%s floor_theme=%d" % [Events.day(), Events.active(),
		Events.chapter(), Events.eclipse(), Events.double_today(), Floors.lobby, Floors.index(1)])
	await _shot()   # the title
	# Version 135: the splash when the event (or a chapter) begins.
	await Game._maybe_event_splash(true)
	await get_tree().create_timer(0.6).timeout
	await _shot()
	await get_tree().create_timer(2.6).timeout
	await _shot()
	Game.hud.hide_event_splash()
	Game._open_event()
	await get_tree().create_timer(0.6).timeout
	await _shot()
	var ev: EventScreen = Game.hud._event
	ev._scroll.scroll_vertical = 520
	await get_tree().create_timer(0.3).timeout
	await _shot()
	ev._scroll.scroll_vertical = 2000
	await get_tree().create_timer(0.3).timeout
	await _shot()
	ev.show_road()
	await get_tree().create_timer(0.6).timeout
	await _shot()
	var cfg := Game._load_save()
	for i in Events.road().size():
		if Events.shards(cfg) >= int(Events.road()[i].at) and not Events.claimed(cfg, i):
			Game._claim_event_road(i)
			cfg = Game._load_save()
	for j in Events.pass_road().size():   # version 222: the Crypt Pass row too (with the Pass)
		if Store.owned() and Events.shards(cfg) >= int(Events.pass_road()[j].at) and not Events.pass_claimed(cfg, j):
			Game._claim_event_road(EventScreen.PASS_INDEX + j)
			cfg = Game._load_save()
	print("[autoplay] event road: shards %d, claimed to %d, caskets %d, looks %s, coins %d" % [Events.shards(cfg), Events.next_index(cfg),
		Events.caskets(cfg), str(Events.missing_looks(cfg)), Game.coins])
	await get_tree().create_timer(0.4).timeout
	await _shot()
	ev.back()
	await get_tree().create_timer(0.3).timeout
	if Events.caskets(cfg) > 0:
		Game._open_caskets()
		for k in mini(Events.caskets(cfg), 3):
			await get_tree().create_timer(0.4).timeout
			Game.hud._drops._tap()
			await get_tree().create_timer(4.6).timeout
			await _shot()
			Game.hud._drops._tap()
		await get_tree().create_timer(0.4).timeout
	print("[autoplay] event done: %s" % ("ok" if not e.is_empty() else "no event on"))


## Daily Crypt and Curses aren't offered on the very first run.
func _skip_first_run() -> void:
	var cfg := Game._load_save()
	cfg.set_value("stats", "first_run_done", true)
	Game.write_save(cfg)


var _quit_played := false


## A relic won (build 962): a picture of it, then its big button, or LATER with `reliclater`.
func _shot_relic() -> void:
	var go := not "reliclater" in OS.get_cmdline_user_args()
	print("[autoplay] relic shown: %s, %s, note '%s', state %s" % [Game.hud._relic_won._name.text, Game.hud._relic_won._go.text, Game.hud._relic_won._note.text, Game.State.keys()[Game.state]])
	if shots_dir != "":
		_shot()
	Game.hud._relic_won._choose(go)


## `quitplay` (Dec 19 2026, 80-critic review bug 1): a few seconds into the mode's run, back to
## the title (as the pause menu's TITLE does), then PLAY: the new run must be a plain floor 1.
func _quit_then_play() -> void:
	set_process(false)
	print("[autoplay] quit to title from: rush %s, weekly %s, quick %s, dive %s, floor %d, rooms %d" % [Game.rush, Game.weekly, Game.quick, Game.dive, Game.floor_num, Game._run.size()])
	await Game._back_to_title()
	print("[autoplay] at title: state=%s" % Game.State.keys()[Game.state])
	await get_tree().create_timer(2.0).timeout
	Game._on_play_pressed()
	print("[autoplay] PLAY pressed: state=%s" % Game.State.keys()[Game.state])
	await get_tree().create_timer(6.0).timeout
	print("[autoplay] then PLAY: state=%s floor %d, rooms %d, rush %s, weekly %s, quick %s, dive %s" % [Game.State.keys()[Game.state],
		Game.floor_num, Game._run.size(), Game.rush, Game.weekly, Game.quick, Game.dive])
	if shots_dir != "":
		await _shot()
	get_tree().quit()


func _process(delta: float) -> void:
	if is_instance_valid(Game.intro):
		_watch_intro()
		return
	if not _quit_played and "quitplay" in OS.get_cmdline_user_args() and Game.state == Game.State.PLAYING and Game._run_time > 5.0:
		_quit_played = true
		_quit_then_play()
		return
	if _intro_seen:
		_intro_seen = false
		print("[autoplay] intro finished, logo alpha %.2f, state %s" % [Game.hud.title_logo().modulate.a, Game.State.keys()[Game.state]])
	if _hero_choice != "" and Game.hero:
		# Pick (and if needed unlock) a hero before the first run.
		Game.coins += Heroes.get_hero(_hero_choice).cost
		Game._pick_hero(_hero_choice)
		Game.hud.show_heroes(false)
		if HeroStyle.robot_outfit != "" or not HeroStyle.robot_looks.is_empty() or not Legends.robot.is_empty():
			Game._swap_hero(_hero_choice, true)   # (built before the outfit was read: dress it again)
		print("[autoplay] hero %s hp=%d" % [Game.hero.hero_id, Game.hero.max_health])
		_hero_choice = ""
	_t += delta
	if Game.hud.relic_won_visible():
		if Game.hud._relic_won._age > 2.0:
			_shot_relic()
		return
	if _slow_phone and Game.state == Game.State.PLAYING:
		if _slow_t < 0.0:
			Game._auto_graphics = true   # the robot normally switches the watcher off
			Game.fps_override = 30.0
			_slow_t = 0.0
		_slow_t += delta
		if _slow_t >= 1.0:
			_slow_t = 0.0
			print("[autoplay] slow phone: graphics %s, watching %s" % [Game.GRAPHICS_NAMES[Game.graphics_level], Game._auto_graphics])
			if not Game._auto_graphics or Game.graphics_level == 0:
				_slow_phone = false
				Game.fps_override = -1.0
	if _icons and _t > 0.5:
		_icons = false
		await _icon_sheet()
		get_tree().quit()
		return
	if Game.hud.reminders_ask_visible() and not _answering:
		# Version 143: the once-only reminders question on the title: picture it, then answer.
		_answering = true
		print("[autoplay] reminders question shown")
		if shots_dir != "":
			await _shot()
		Game.hud.reminders_answered.emit("remindyes" in OS.get_cmdline_user_args())
		print("[autoplay] reminders now: ", PhoneReminders.on(Game._load_save()), "\n", PhoneReminders.describe(PhoneReminders.last_list))
		_answering = false
	if Game.hud.reports_ask_visible() and not _answering:
		# The once-only "send reports?" question after a run: picture it, then say no.
		_answering = true
		print("[autoplay] reports question shown after a run")
		if shots_dir != "":
			await _shot()
		Game.hud.reports_answered.emit(false)
		_answering = false
		return
	if not _perks.is_empty() and Game.state == Game.State.PLAYING and Game.hero:
		for id in _perks:
			Game._taken[id] = Game._taken.get(id, 0) + 1
			Upgrades.apply(id, Game.hero)
		print("[autoplay] perks %s" % ", ".join(_perks))
		_perks = []
	if not _omens.is_empty() and Game.state == Game.State.PLAYING and Game.hero:
		for id in _omens:
			Game.omens[id] = int(Game.omens.get(id, 0)) + 1
		Game._update_score_mult()
		Game._night_light()
		if Game._omen("stalker") > 0:
			Stalker.rise_in(Room.current, Game._omen("stalker"), Game._in_boss_room())
		print("[autoplay] omens %s" % Loops.names(Game.omens))
		_omens = []
	if Game.state != _last_state:
		_last_state = Game.state
		print("[autoplay] t=%.1f state=%s room=%d hp=%s" % [_t, Game.State.keys()[Game.state], Game._room_index + 1, str(Game.hero.health) if Game.hero else "-"])
		if Floors.frostfall() and Game.event != "" and Blizzard.instance:
			print("[autoplay] blizzard: braziers %d, k %.2f, cold %.2f, frames heading to a fire %d" % [Room.current.get_meta("braziers", []).size() if Room.current else -1,
					Blizzard.instance.k, Blizzard.instance.cold, _blizzard_runs])
		if Game.state == Game.State.UPGRADE and not _force_cards.is_empty():
			Game._choices = _force_cards.map(func(id): return Upgrades.get_def(id))
			Game.hud.show_cards(Game._choices, Game.rerolls, true, null, Game._taken)
			_force_cards = []
		if shots_dir != "" and Game.state in [Game.State.VICTORY, Game.State.DEAD, Game.State.PAUSED]:
			_shot.call_deferred()
			if Game.state != Game.State.PAUSED:
				get_tree().create_timer(3.0, true, false, true).timeout.connect(_shot)   # after the end screen has settled
		if shots_dir != "" and Game.state == Game.State.PLAYING and Room.current and Room.current.door_open:
			_next_shot = _t + 0.3   # catch the exit arrow right after a blessing
	if shots_dir != "" and _t > _next_shot and Game.state == Game.State.PLAYING:
		_next_shot = _t + _shot_gap
		_shot()

	if shots_dir != "" and _perfect_shots < 2 and Game.hud._callout_time > 0.85:
		_perfect_shots += 1
		_shot()
	if shots_dir != "" and not _card_shot and not _intro_shots and Game.hud._boss_card.visible and absf(Game.hud._boss_slide.position.x) < 2.0 \
			and Game.hud._boss_card_title.scale.x < 1.02 and absf(Game._zoom - Game._intro_wide_zoom) < 0.06:
		_card_shot = true
		_shot()
	# INTRO_AT=s: one picture s seconds into a boss's entrance (to check each moment of it).
	if shots_dir != "" and _intro_shots and Game._intro_stage == 1 and _intro_last == 0:
		_intro_last = 1
		_intro_from = Time.get_ticks_msec()
	if shots_dir != "" and _intro_shots and _intro_last == 1 and Time.get_ticks_msec() - _intro_from >= _intro_at * 1000.0:
		_intro_last = 2
		print("[intro] picture at %.2f s, stage %d" % [(Time.get_ticks_msec() - _intro_from) / 1000.0, Game._intro_stage])
		_shot()

	match Game.state:
		Game.State.TITLE:
			if shots_dir != "" and _shot_n == 0 and _t > 1.0 and not _title_shot:
				_title_shot = true
				_shot_n = -1
				_shot()
			if hero_menu and _t > 1.2 and not _shopped:
				_shopped = true
				Game._open_heroes()
				for i in Heroes.LIST.size():
					Game.hud._heroes_box.show_index(i)
					await get_tree().create_timer(1.2).timeout
					await _shot()
					print("[autoplay] heroes screen: %s" % Heroes.LIST[i].title)
				# UNLOCK without enough coins shows how many more are needed (the Mage costs the most).
				Game.hud._heroes_box.show_index(Heroes.LIST.size() - 1)
				await get_tree().create_timer(0.6).timeout
				Game.hud._heroes_box._on_action()
				await get_tree().create_timer(0.5).timeout
				await _shot()
				print("[autoplay] heroes screen: unlock without coins says \"%s\"" % Game.hud._heroes_box._badge.text)
				get_tree().quit()
				return
			if hero_menu:
				return
			if (_pass_menu or _curse_menu) and _t > 1.2 and not _shopped:
				_shopped = true
				if _pass_menu:
					Game._open_pass()
				else:
					Game._open_curses()
				await get_tree().create_timer(0.5).timeout
				_shot()
				await get_tree().create_timer(0.3).timeout
				if _pass_menu:
					Game.hud.pass_buy.emit()
				else:
					Game.hud.curse_toggled.emit(Curses.LIST[3].id)
				await get_tree().create_timer(0.5).timeout
				_shot()
				print("[autoplay] pass owned=%s curses=%s" % [Store.owned(), Curses.chosen(Game._load_save())])
				if _pass_menu:
					Game.hud.show_pass(false)
					await get_tree().create_timer(0.3).timeout
					_shot()   # the title with Daily Crypt and Curses
				get_tree().quit()
				return
			if _pass_menu or _curse_menu:
				return
			if _modes_menu and _t > 1.2 and not _shopped:
				_shopped = true
				Game.hud.show_title(true, Game._best_text(), Game.coins)   # with MODES, now the first run is done
				await get_tree().create_timer(0.3).timeout
				await _shot()
				Game.hud.show_modes(true)
				await get_tree().create_timer(0.5).timeout
				_shot()
				print("[autoplay] modes: daily %s, curses %s" % [Game.hud._mode_daily_tag.text, Game.hud._mode_curses_tag.text])
				get_tree().quit()
				return
			if _modes_menu:
				return
			if _event_lobby:
				# The title was made before `eday` took effect: make it again, taken over.
				_event_lobby = false
				_shopped = false
				var req := Game._event_requested
				Game._back_to_title(true)   # keeping a saved run (the "continue" test)
				Game._event_requested = req
				_t = 0.0
				return
			if _event_menu and _t > 2.0 and not _shopped:
				_shopped = true
				await _event_pictures()
				get_tree().quit()
				return
			if _event_menu:
				return
			if _race:
				if _t > 1.5 and not _race_started:
					_race_started = true
					await _race_start()
				return
			if _stars_menu and _t > 1.2 and not _shopped:
				_shopped = true
				var id: String = Game.hero.hero_id
				var cfg := Game._load_save()
				cfg.set_value(HeroMastery.SECTION, id, 3600 + 3 * HeroMastery.STAR_POINTS + 150)
				cfg.set_value(HeroMastery.SECTION, id + "_given", 20)
				var drops_before := Drops.waiting(cfg)
				var g: Dictionary = Game._give_mastery(cfg, id)
				Game.write_save(cfg)
				print("[autoplay] stars: %d, given %s, coins +%d, drops %d -> %d, title '%s'" % [HeroMastery.stars(cfg, id),
					str(g.levels.map(func(l): return HeroMastery.step_name(l.level))), int(g.coins), drops_before, Drops.waiting(cfg), HeroMastery.title(cfg, id)])
				Game._open_mastery(id)
				await get_tree().create_timer(1.0).timeout
				await _shot()
				print("[autoplay] stars level text: %s" % HeroMastery.level_text(HeroMastery.MAX_LEVEL + 5, id))
				get_tree().quit()
				return
			if _stars_menu:
				return
			if _cloud_test and _t > 1.2 and not _shopped:
				_shopped = true
				var before := Game._load_save()
				print("[autoplay] cloud: this phone coins %d, time %d" % [int(before.get_value("stats", "coins", 0)), Game.record(before, "time")])
				CloudSave.instance.robot_offer()
				await get_tree().create_timer(0.8).timeout
				await _shot()
				print("[autoplay] cloud offer shown: %s" % (CloudSave.instance._box != null))
				CloudSave.instance._load_offer()
				await get_tree().create_timer(0.4).timeout
				await _shot()
				var after := Game._load_save()
				print("[autoplay] cloud: after load coins %d, time %d, best floor %d, graphics kept %s" % [int(after.get_value("stats", "coins", 0)),
					Game.record(after, "time"), int(after.get_value("stats", "best_floor", 0)), str(after.get_value("settings", "graphics", "-"))])
				return
			if _cloud_test:
				return
			if _daily_menu and _t > 1.2 and not _shopped:
				_shopped = true
				Game._open_daily()
				await get_tree().create_timer(0.5).timeout
				_shot()
				print("[autoplay] daily #%d %s hero=%s rules=%s" % [Curses.day_number(), Curses.theme().name, Curses.daily_hero(), Curses.daily_rules()])
				await get_tree().create_timer(0.3).timeout
				get_tree().quit()
				return
			if _daily_menu:
				return
			if _continue and _t > 1.2:
				_continue = false
				if Game._rush_requested:   # (Dec 25 2026: "rush continue" goes on with a Boss Rush the game closed on)
					Game._rush_requested = false
					Game._continue_rush()
					return
				print("[autoplay] title says CONTINUE %s" % Game.continue_text())
				if shots_dir != "":
					_shot()
					await get_tree().create_timer(0.3).timeout
				Game.hud.continue_pressed.emit()
				return
			if _trial != "" and _t > 1.2:
				Game._try_hero(_trial)
				print("[autoplay] trying %s for free: %s" % [_trial, Game._trial_hero])
				_trial = ""
			if shop and not _shopped and _t > 1.2:
				_shopped = true
				Game._open_armory()
				for u: Dictionary in Armory.LIST + Armory.VAULT:
					Game._buy_upgrade(u.id)
				print("[autoplay] shop: coins left %d, hero hp before run %d, vault %s" % [Game.coins, Game.hero.max_health, Armory.vault_owned(Game._load_save())])
				if shots_dir != "":
					await _shot()
					Game.hud._armory_tab = "vault"
					Game.hud._fill_shop(Game.hud._shop_rows, Game.hud._shop_coins)
					await _shot()
					Game.hud._armory_tab = "upgrades"
					return   # later frames start the run
			if shop and _t < 3.0:
				return
			if Game.hud.armory_visible():
				Game.hud.show_armory(false)
			if _t > 1.5:
				if start_room > 1 or Game.floor_num > 1:
					Game.hud.show_title(false)
					Game.hud.show_hud(true)
					# v284: a jump skips Game._start_run, which takes the title's event crypt
					# away; without this, while an event was on, every jumped-to floor was the
					# event's crypt.
					Floors.lobby = false
					if Game._daily_requested:
						Game.daily = true
						Game._begin_daily()
					if Game._light_requested and not LightEvents.current().is_empty():
						Game.light = int(LightEvents.current().n)   # (build 973: a jump inside the one-week event)
						Game._light_requested = false
					Game._reset_report()   # so the run report counts damage from the jumped-to room
					Game._pick_curses()
					Game._apply_armory()
					Game._give_relic()
					Game._go_to_room(start_room - 1)
					Game._mode_banner()
				else:
					Game._on_screen_tapped()
		Game.State.UPGRADE when Game.hud.doors_visible():
			if shots_dir != "" and not _door_shot and Game.hud._doors_age > 0.5:
				_door_shot = true
				_shot()
			if Game.hud._doors_age > 1.0:
				var pick := randi() % Game._doors.size()
				if _door_kind != "":
					# "doorkind=treasure": always take that kind of door (for pictures of its room).
					Game._doors[0] = {"kind": _door_kind, "family": ""}
					pick = 0
				print("[autoplay] doors: %s -> %s" % [" or ".join(Game._doors.map(func(d): return Doors.describe(d).title)), Doors.describe(Game._doors[pick]).title])
				Game.hud._on_door(pick)
		Game.State.UPGRADE when Game.hud.form_visible():
			if shots_dir != "" and not _form_shot and Game.hud._form._age > 1.6:
				_form_shot = true
				_shot()
			elif Game.hud._form._age > 1.9:
				_form_shot = false
				Game.hud.form_next()
		Game.State.UPGRADE when not Game.hud.cards_visible():
			pass   # (Version 663: the door flight after the pick; it used to reroll here and deal the cards again over the boss)
		Game.State.UPGRADE:
			# Version 157: the cards are dealt and flipped over about 0.8 s, then a glint
			# sweeps the rare ones; picture them once all that is done.
			if shots_dir != "" and not _card_frames.is_empty() and Game.hud._cards_age >= _card_frames[0]:
				_card_frames.pop_front()
				_shot()
				return
			if shots_dir != "" and Game.hud._cards_age < 1.25:
				return
			if shots_dir != "" and not _cards_shot:
				_cards_shot = true
				_shot()
				if _card_pause == 1:
					_card_pause = 2
					print("[autoplay] pause over the cards")
					Game._pause()   # (as leaving the app does; the pause button needs PLAYING)
					get_tree().create_timer(0.8, true, false, true).timeout.connect(_shot)
					get_tree().create_timer(1.6, true, false, true).timeout.connect(func():
						_card_pause = 3
						Game.hud._on_resume_pressed())
				return
			_cards_shot = false
			if Game.rerolls > 0 and Game.hud._cards_age >= 0.45:
				print("[autoplay] reroll: %s" % ", ".join(Game._choices.map(func(u): return u.title)))
				Game._on_reroll()
				print("[autoplay] rerolled: %s" % ", ".join(Game._choices.map(func(u): return u.title)))
				Game.hud._cards_age = 0.45
			var dealt := ", ".join(Game._choices.map(func(u): return "%s (%s)" % [u.title, u.family]))
			if dealt != _dealt_said:
				_dealt_said = dealt
				print("[autoplay] cards: %s" % dealt)
			Game.hud._on_card(_form_card())
		Game.State.VICTORY when Game._free_end and _end_back:
			if Game._state_time > 2.5:
				_back_at_end()
		Game.State.VICTORY when Game._free_end:
			if Game._state_time > 2.5 and not _free_end_done:
				_free_end_done = true
				print("[autoplay] free game over on floor %d" % Game.floor_num)
				if shots_dir != "":
					_shot()
				if _free_end_test:
					Game.hud.pass_pressed.emit()
					Game.hud.pass_buy.emit()
					Game.hud.show_pass(false)
					print("[autoplay] bought the Pass: owned=%s free_end=%s" % [Store.owned(), Game._free_end])
				else:
					get_tree().quit()
		Game.State.VICTORY when Game._loop_choice:
			if Game.hud.omens_visible():
				if Game._state_time > 3.5:
					if shots_dir != "":
						_shot()
					var pick: Dictionary = Game._omen_choices[0]
					print("[autoplay] omen picked: %s (of %s)" % [pick.title, ", ".join(Game._omen_choices.map(func(o): return o.title))])
					Game.hud.omen_picked.emit(pick.id)
			elif Game._state_time > 2.5:
				print("[autoplay] loop %d cleared on floor %d: score %d, run coins %d, bank bonus %d" % [Loops.loop_of(Game.floor_num), Game.floor_num, Game.score, Game.run_coins, Game._bank_bonus()])
				if shots_dir != "":
					_shot()
				if _loop_quit:
					_loop_quit = false
					print("[autoplay] closing the game on the end-of-loop screen")
					get_tree().quit()
				elif _bank or runs <= 1:
					var before := Game.coins
					Game.hud.loop_bank.emit()
					print("[autoplay] banked: coins %d -> %d" % [before, Game.coins])
					get_tree().create_timer(1.5).timeout.connect(func():
						print("[autoplay] after bank: state=%s saved run=%s coins in save=%d" % [Game.State.keys()[Game.state], not RunSave.read().is_empty(), int(Game._load_save().get_value("stats", "coins", 0))])
						get_tree().quit())
					set_process(false)
				else:
					runs -= 1
					Game.hud.loop_deeper.emit()
		Game.State.DEAD, Game.State.VICTORY when Game.race:
			var rs: RaceScreen = Game.hud.race_screen
			if rs.visible and rs._result.visible and rs._shown_t > 2.2 and not _answering:
				_answering = true
				_race_count += 1
				if Game._race.won:
					_race_wins += 1
				var cfg := Game._load_save()
				print("[autoplay] RACE %d %s vs %s (%s) in %.1f s: %s | trophies %d (best %d), coins %d, wins %d of %d, road ready %d" % [_race_count,
					"WON" if Game._race.won else "LOST", Game._race.rival.name, Game._race.rival.skill, Game._race.t, rs._r_sub.text.replace("\n", " "),
					Race.trophies(cfg), Race.best(cfg), Game.coins, _race_wins, _race_count, Race.road_ready(cfg)])
				if shots_dir != "":
					await _shot()
				if _race_menu:
					await _race_road_pictures()
					get_tree().quit()
					return
				runs -= 1
				if runs <= 0:
					get_tree().quit()
					return
				_race_started = true
				Game._race_again()
				await get_tree().create_timer(0.5).timeout
				_force_skill()
				_answering = false
		Game.State.DEAD, Game.State.VICTORY:
			if Game.rush and not Game._rush_done and Game.state == Game.State.VICTORY:
				return   # (Boss Rush: the next boss comes by itself)
			if _end_back and Game._state_time > 2.5:
				_back_at_end()
				return
			if runs > 1 and (Game._state_time < 1.8 or Game._celebrating):
				return   # (the game takes no tap yet: `runs` counted down without going on)
			if _share and (Game.daily or Game._share_reason != "") and Game._state_time > 2.0:
				_share = false
				print("[autoplay] share text:\n" + Game._share_text())
				if shots_dir != "":
					_shot()
					_share_picture()
			if (Game.weekly or Game._rush_done) and shots_dir != "" and not _weekly_shot and Game.hud.end_visible() and Game._state_time > 2.2:
				_weekly_shot = true   # Dec 16 2026: the Weekly Crypt's end screen, after the chest
				_shot()
			if (Game.weekly or Game._rush_done) and shots_dir != "" and not _weekly_shot:
				return
			if Game._state_time > 2.5:
				if Game.hud._end_goal.visible:
					print("[autoplay] end goal: " + Game.hud._end_goal.text)
				if Game.dive:
					var dcfg := Game._load_save()
					print("[autoplay] free dive %s: used=%s ready=%s best_floor=%d best_score=%d saved run=%s" % ["WON" if Game.state == Game.State.VICTORY else "LOST",
						dcfg.get_value("pass", "dive_used", false), Game.dive_ready(dcfg), int(dcfg.get_value("stats", "best_floor", 1)),
						int(dcfg.get_value("stats", "best_score", 0)), Game.continue_text()])
				var tcfg := Game._load_save()   # version 311: today's goals
				print("[autoplay] today %d/%d (chest %s): %s" % [Today.done_count(tcfg), Today.COUNT,
					"opened" if Today.chest_open(tcfg) else ("READY" if Today.chest_ready(tcfg) else "shut"),
					" | ".join(Today.goals(tcfg).map(func(g: Dictionary) -> String: return "%s %s" % [g.text, Today.progress_text(tcfg, g)]))])
				if Today.chest_ready(tcfg):
					var before := Game.coins
					Game.open_today_chest()
					print("[autoplay] opened the Today Chest: coins %d -> %d, drops waiting %d" % [before, Game.coins, Drops.waiting(Game._load_save())])
				if Game.rush:
					var rcfg := Game._load_save()
					print("[autoplay] boss rush %s: beaten %d of %d in %.1f s, floor %d, best %s, tries %d, drops waiting %d, best_floor %d, saved run '%s'" % [
						"CLEARED" if Game._rush_done else ("WON" if Game.state == Game.State.VICTORY else "LOST"), Game._rush_beaten, BossRush.last_floor(Store.owned()),
						Game._run_time, Game.floor_num, BossRush.best_text(rcfg, Store.owned()), BossRush.tries(rcfg), Drops.waiting(rcfg),
						int(rcfg.get_value("stats", "best_floor", 1)), Game.continue_text()])
				if Game.weekly:
					var wcfg := Game._load_save()
					print("[autoplay] weekly rule %s, mug %d, speed %d, clean rooms %d" % [Game.week_rule(), Game._weekly_mug, Game._weekly_speed, Game._weekly_clean])
					print("[autoplay] weekly #%d %s: hero %s place %d (%s) rooms %s gifts %s | score %d week best %d tries %d cleared %s drops waiting %d best_floor %d saved run '%s'" % [
						Weekly.number(Game._weekly_key), "WON" if Game.state == Game.State.VICTORY else "LOST", Game.hero.hero_id if Game.hero else "?",
						Game.floor_num, Weekly.place_name(Game._weekly_key), Game._run_ids, Weekly.gifts(Game._weekly_key), Game.score,
						Weekly.best(wcfg, Game._weekly_key), Weekly.tries(wcfg, Game._weekly_key), Weekly.cleared(wcfg, Game._weekly_key),
						Drops.waiting(wcfg), int(wcfg.get_value("stats", "best_floor", 1)), Game.continue_text()])
				if Game.quick:
					var qcfg := Game._load_save()
					print("[autoplay] quick play %s on floor %d in %.1f s: quick wins today %d, drops waiting %d, best_floor %d, best_boss %d, saved run '%s'" % ["WON" if Game.state == Game.State.VICTORY else "LOST",
						Game.floor_num, Game._run_time, Game.quick_wins(qcfg), Drops.waiting(qcfg), int(qcfg.get_value("stats", "best_floor", 1)),
						int(qcfg.get_value("stats", "best_boss", 0)), Game.continue_text()])
					if not Game.weekly:
						print("[autoplay] last stand: %d down at 0:00, wave %d, best %d, blessings %d, hero health %d/%d" % [Game._stand_kills, Game._stand_wave,
							int(qcfg.get_value("quick", "stand_best_%d" % Game.floor_num, 0)), Game._taken.values().reduce(func(x, y): return x + y, 0),
							roundi(Game.hero.health) if Game.hero else 0, roundi(Game.hero.max_health) if Game.hero else 0])
				print("[autoplay] END objects=%d nodes=%d state=%s floor=%d room=%d kills=%d time=%.1f perfect=%d chain=%.1f" % [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Game.State.keys()[Game.state], Game.floor_num, Game._room_index + 1, Game._kills, Game._run_time, Game._rep.get("perfect", 0), Game._rep.get("best_chain", 1.0)])
				runs -= 1
				_weekly_shot = false
				if runs <= 0:
					get_tree().quit()
				else:
					Game._on_screen_tapped()   # try again
		Game.State.PAUSED:
			if Game._state_time > 1.0 and not _more_busy:
				if quit_test and not _quit_done:
					_quit_done = true
					_t = 0.0
					Game.hud._on_quit_pressed()
					print("[autoplay] quit run test: first tap %s" % ("asks" if Game.state == Game.State.PAUSED else "QUIT TOO EARLY"))
					Game.hud._on_quit_pressed()
				elif shots_dir != "" and not _more_shot:
					# Version 221: the short pause menu, then with MORE SETTINGS open.
					_more_shot = true
					_more_busy = true
					await _shot()
					Game.hud._more_button.pressed.emit()
					await get_tree().create_timer(0.3, true, false, true).timeout
					await _shot()
					print("[autoplay] pause menu: more settings %s" % ("open" if Game.hud._pause_rows[0].visible else "STILL HIDDEN"))
					_more_busy = false
				else:
					# Android's Back button on the pause menu goes back into the run.
					Game._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
					print("[autoplay] back button on pause: %s" % ("resumed" if Game.state != Game.State.PAUSED else "STILL PAUSED"))

		Game.State.PLAYING when gallery:
			_gallery_step(delta)
		Game.State.TRANSITION when gallery and _gallery_t >= 0.0:
			_gallery_step(delta)
		Game.State.PLAYING when _die:
			# (Waits out the hero's start-of-room shield, or the fall would be shrugged off.)
			if Game._state_time > 1.0 and Game.hero and Game.hero.can_be_hit():
				if not _chains.is_empty():
					if Game._rep.is_empty():
						Game._reset_report()
					Game._rep.chains = _chains   # a made-up chain in each room so far, for the share card
				Game.hero.ward = 0   # (a Bone Ward would block it)
				Game.hero.health = 1.0   # (one hit takes at most 45% of full health since version 295)
				Game.hero.take_damage(1e9, Vector3.ZERO, 0.0)
				_die = not Game.hero.dead   # (again next time if a Second Wind got up)
		Game.State.PLAYING when _loop_menu:
			if is_instance_valid(Game.boss) and not Game.boss.dead and Game._state_time > 1.0:
				Game.boss.take_damage(1e9, Vector3.ZERO, 0.0)
			elif Loops.loop_of(Game.floor_num) > 1 and Game._state_time > 2.5:
				_loop_menu = false
				await _shot()
				get_tree().quit()
		Game.State.PLAYING when Game.race and _race_lose:
			pass   # stands still: the rival wins
		Game.State.PLAYING:
			if _boss_hp > 0.0 and is_instance_valid(Game.boss) and not Game.boss.dead and Game._state_time > 0.3:
				Game.boss.health = minf(Game.boss.health, Game.boss.max_health * _boss_hp)
				_boss_hp = 0.0
			if _fast_boss and is_instance_valid(Game.boss) and not Game.boss.dead and Game._state_time > 3.0 \
					and Game.boss.health > 1.0:
				Game.boss.health = 1.0
			if _race_down and Game.race and Game._room_index == 0 and Game._state_time > 3.0:
				_race_down = false
				Game.hero.take_damage(1e9, Vector3.ZERO, 0.0)
				print("[autoplay] race: knocked down on purpose, down_left %.1f, hp %.0f" % [Game.hero.down_left, Game.hero.health])
				if shots_dir != "":
					_shot.call_deferred()
					get_tree().create_timer(2.0).timeout.connect(_shot)
					get_tree().create_timer(4.6).timeout.connect(_shot)
			if _kill_at > 0 and (Game._rush_beaten if Game.rush else Game._room_index) == _kill_at - 1 and Game._state_time > (4.0 if Game.rush else 1.0):
				if Game.rush:
					Game._keep_rush_clock()   # (as when the phone puts the game away)
					print("[autoplay] closing the rush at boss %d: %.1f s, %d blessings" % [Game._rush_beaten + 1, Game._run_time, Game._taken.size()])
				print("[autoplay] closing the game on floor %d room %d: hp %d/%d score %d coins %d run coins %d" % [Game.floor_num, Game._room_index + 1, Game.hero.health, Game.hero.max_health, Game.score, Game.coins, Game.run_coins])
				get_tree().quit()
				return
			if _plate > 0:
				FeastPlate.reset(_plate)
				HuntHorn.reset(_plate)
				_plate = 0
			if not _paused_once and Game._room_index == 1 and Game._state_time > 2.0:
				_paused_once = true
				print("[autoplay] pause test")
				Game._on_pause_pressed()
				return
			if Game._state_time > 60.0 and _dumped_room != Game._room_index:
				_dumped_room = Game._room_index
				print("[autoplay] SLOW time_scale=%.2f dashes=%d room=%d alive_enemies=%d door=%s" % [Engine.time_scale, _dashes, Game._room_index + 1, Game.alive_enemies, Room.current.door_open])
				for a: Actor in Actor.all:
					print("   ", a.get_script().get_global_name(), " pos=", a.global_position, " hp=", a.health)
			_drive(delta)
	if _t > 600.0:
		print("[autoplay] TIMEOUT room=%d hero=%s" % [Game._room_index + 1, Game.hero.global_position])
		for a: Actor in Actor.all:
			print("   ", a.name, " ", a.get_script().get_global_name(), " pos=", a.global_position, " hp=", a.health, " dead=", a.dead)
		get_tree().quit(1)


## The Crypt Race from the title: MODES, the lobby, RACE!, and (with `racemenu`) pictures
## of each screen on the way.
func _race_start() -> void:
	if _race_menu:
		Game.hud.show_title(true, Game._best_text(), Game.coins)
		Game.hud.show_modes(true)
		await get_tree().create_timer(0.6).timeout
		await _shot()
	Game._open_race()
	await get_tree().create_timer(0.6).timeout
	print("[autoplay] race lobby: %s / %s / %s" % [Game.hud.race_screen._l_league.text, Game.hud.race_screen._l_trophies.text, Game.hud.race_screen._l_road_line.text])
	if _race_menu:
		await _shot()
	Game.hud.race_screen.race_pressed.emit()
	await get_tree().process_frame
	_force_skill()
	if _race_menu:
		await get_tree().create_timer(0.7).timeout
		await _shot()
		while not Game.hud.race_screen._vs.visible:
			await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		await _shot()


## `raceskill=`: this race's rival has that skill (planned again).
func _force_skill() -> void:
	if _race_skill == "" or Game._race == null:
		return
	var r: Race.Rival = Game._race.rival
	r.skill = _race_skill
	var k := Race.match_scale(Game._load_save(), r.skill)
	r.scale = k if k > 0.0 else 1.0
	r.ends.clear()
	r.downs.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	r.plan(rng)


## `racemenu`: the Race Road after the result, a claim, and the lobby again.
func _race_road_pictures() -> void:
	var rs: RaceScreen = Game.hud.race_screen
	rs._r_road.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	await _shot()
	var cfg := Game._load_save()
	for i in Race.ROAD.size():
		if Race.best(cfg) >= int(Race.ROAD[i].at) and not Race.road_claimed(cfg, i):
			Game._claim_race_road(i)
			cfg = Game._load_save()
	await get_tree().create_timer(0.5).timeout
	await _shot()
	print("[autoplay] race road claimed up to best %d: coins %d, drops %d, looks photon %s pacesetter %s comet %s" % [Race.best(cfg), Game.coins,
		Drops.waiting(cfg), Race.has_look(cfg, "glow", "photon"), Race.has_look(cfg, "outfit", "pacesetter"), Race.has_look(cfg, "aura", "comet")])


## Lines up one of every skeleton type for a close look, takes a picture and quits.
func _gallery_step(delta: float) -> void:
	if _gallery_t < 0.0:
		_gallery_t = 0.0
		for a: Actor in Actor.all.duplicate():
			if a is Enemy:
				a.queue_free()
		if hero_lineup:
			var ids := ["rogue", "knight", "barbarian", "mage", "warden"]
			for i in ids.size():
				var h := Hero.spawn(Room.current, Vector3(-4.5 + i * 3.0, 0, 3.0), ids[i])
				h.rotation.y = PI
			Game.hero.place_at(Vector3(0, 0, 30))
			Game.state = Game.State.TRANSITION
			return
		if not _pile.is_empty():
			# Version 603 (review of 598, fix 5: "the hero lost in elite piles"): the hero at the
			# room's middle with skeletons pressed round them (one on the camera's side, one each
			# side, one behind), elites where the kind ends in "!" (burst, ward, fury); a hit on the
			# camera-side one and on the hero after a second; pictures at 1.0, 1.5 and 2.2 s.
			Game.hero.place_at(Vector3(0, 0, 3.0))
			var spots := [Vector3(0.15, 0, 3.95), Vector3(-0.95, 0, 3.2), Vector3(0.95, 0, 2.9), Vector3(-0.2, 0, 2.0)]
			var moves := ["burst", "ward", "fury", "split"]
			var made: Array = []
			for i in mini(_pile.size(), spots.size()):
				var k := _pile[i]
				var e := Game.spawn_enemy(k.trim_suffix("!"), spots[i])
				if k.ends_with("!"):
					e.make_elite(moves[i])
				e.look_at(Vector3(0, e.global_position.y, 3.0), Vector3.UP, true)
				made.append(e)
			Game.state = Game.State.TRANSITION   # everyone stands still
			Game._snap_camera()
			get_tree().create_timer(1.0).timeout.connect(_shot)
			get_tree().create_timer(1.2).timeout.connect(func():
				if not made.is_empty() and is_instance_valid(made[0]):
					made[0].take_damage(1.0, Vector3(0, 0, 1), 0.0)
				Game.hero.take_damage(1.0, Vector3(0, 0, -1), 0.0))
			get_tree().create_timer(1.3).timeout.connect(_shot)
			get_tree().create_timer(2.2).timeout.connect(_shot)
			get_tree().create_timer(2.6).timeout.connect(get_tree().quit)
			_gallery_t = 200.0
			return
		if _speclab:
			# Version 604 (review of 598, fix 6: "no still shows a special land"): six skeletons
			# 2-3.5 m ahead of the hero (and one each side), the special cast at 1.8 s, and
			# pictures through its wind-up, impact and aftermath (game time, so hit-stops count).
			Game.hero.place_at(Vector3(0, 0, 4.6))
			var spots := [Vector3(-0.9, 0, 2.4), Vector3(0.5, 0, 2.1), Vector3(1.5, 0, 2.8), Vector3(-0.3, 0, 1.2),
				Vector3(-2.6, 0, 4.4), Vector3(2.7, 0, 5.4)]
			var foes: Array = []
			for i in spots.size():
				var e := Game.spawn_enemy(["w", "m", "a", "w", "m", "g"][i], spots[i])
				e.look_at(Vector3(0, e.global_position.y, 4.6), Vector3.UP, true)
				foes.append(e)
			Game.hero.look_at(Vector3(0, Game.hero.global_position.y, 2.0), Vector3.UP, true)
			Game.state = Game.State.TRANSITION
			Game._snap_camera()
			get_tree().create_timer(1.6).timeout.connect(_shot)
			get_tree().create_timer(1.8).timeout.connect(func():
				Game.state = Game.State.PLAYING
				for e: Enemy in foes:
					if is_instance_valid(e):
						e._spawn_timer = 0.0
				Game.hero.special_charge = 1.0
				Game.hero.use_special()
				print("[autoplay] speclab: special cast")
				for t in [0.02, 0.05, 0.08, 0.12, 0.16, 0.22, 0.3, 0.45, 0.62, 0.8, 1.0, 1.3, 1.8, 2.6]:   # (v612: more frames round the wind-up and impact)
					get_tree().create_timer(t, true, false, false).timeout.connect(_shot)
				if Game.hero.hero_id == "barbarian":
					_spec_spin = 1   # (and the spin's last blast, the fling: see below)
				else:
					get_tree().create_timer(3.1, true, false, false).timeout.connect(get_tree().quit))
			_gallery_t = 200.0
			return
		if _props:
			# The floor's own props: a near corner and wall, the other wall, then the far end
			# and a far corner.
			var spots := [Vector3(-4.6, 0, 8.4), Vector3(4.6, 0, 2.0), Vector3(-2.5, 0, -7.0), Vector3(3.8, 0, -6.5)]
			for i in spots.size():
				get_tree().create_timer(0.6 + i * 1.4).timeout.connect(func():
					Game.hero.place_at(spots[i])
					Game._snap_camera())
				get_tree().create_timer(1.4 + i * 1.4).timeout.connect(_shot)
			get_tree().create_timer(6.4).timeout.connect(get_tree().quit)
			_gallery_t = 200.0
			return
		if _new_foes:
			# The two theme skeletons up close and attacking: pictures at 1.3, 2.3, 3.3 and 4.45 s
			# (the last as the first ice beams fire).
			Game.spawn_enemy("f", Vector3(-2.2, 0, 1.5))
			Game.spawn_enemy("f", Vector3(2.4, 0, 0.5))
			Game.spawn_enemy("e", Vector3(-1.0, 0, 3.5))
			Game.spawn_enemy("e", Vector3(1.4, 0, 3.0))
			Game.hero.place_at(Vector3(0, 0, 7.0))
			for t in [1.3, 2.3, 3.3, 4.45]:
				get_tree().create_timer(t).timeout.connect(_shot)
			get_tree().create_timer(4.9).timeout.connect(get_tree().quit)
			_gallery_t = 200.0
			return
		if spider_shot:
			for i in 3:
				var sp := Game.spawn_enemy("s", Vector3(-2.5 + i * 2.5, 0, 4.0 - absf(i - 1) * 1.0))
				sp.rotation.y = PI
			Game.spawn_enemy("w", Vector3(0, 0, 0.5))
			Game.hero.place_at(Vector3(0, 0, 8.0))
			Game.state = Game.State.TRANSITION
			for a in Actor.all:
				a.rotation.y = PI
			return
		var kinds := ["m", "w", "a", "g", "x", "t", "f", "e"]
		for i in kinds.size():
			var e := Game.spawn_enemy(kinds[i], Vector3(-4.5 + (i % 4) * 3.0, 0, 1.5 + (i / 4) * 3.0))
			if elites and i < 5:
				# One of each kind of elite (version 296; v372: its own pieces and floor sign).
				e.make_elite(["split", "burst", "fury", "mender", "ward"][i])
				e.global_position = Vector3(-3.2 + i * 1.6, 0, 4.2 + (i % 2) * 0.8)
				if e._tag:
					e._tag.visible = false   # the pieces alone, as players see them after the first time
				if e._bubble:
					e._bubble.visible = true
		if elites:
			Game.hero.ward = 1
		Game.spawn_enemy("K", Vector3(-3, 0, -5))
		Game.spawn_enemy("L", Vector3(3, 0, -5))
		Game.hero.place_at(Vector3(0, 0, 7.5))
		Game.state = Game.State.TRANSITION   # everyone stands still
		for a: Actor in Actor.all:
			a.rotation.y = PI   # face the camera
		return
	_gallery_t += delta
	if _gallery_t > 2.0 and _gallery_t < 100.0:
		_gallery_t = 100.0
		_shot()
		await get_tree().create_timer(0.5).timeout
		get_tree().quit()


var _hush_told := false
var _flank_told := false
var _snap_told := false
var _sand_told := false
var _quick_told := false
var _gas_told := false
var _rails_told := false
var _magnet_told := false
var _plate_told := false
var _seam_told := false
var _cap_told := false
var _tide_told := false


var _blocked_for := 0.0
var _cover_told := false

func _drive(delta: float) -> void:
	var hero := Game.hero
	if _speclab and hero and _spec_spin > 0:
		# (the Whirlwind's end is watched, not timed: a slow lab frame stretches the spin)
		if _spec_spin == 1 and hero._spin_left > 0.0:
			_spec_spin = 2
		elif _spec_spin == 2 and hero._spin_left <= 0.0:
			_spec_spin = -1
			for t in [0.0, 0.1, 0.25]:
				get_tree().create_timer(t, true, false, false).timeout.connect(_shot)
			get_tree().create_timer(0.8, true, false, false).timeout.connect(get_tree().quit)
	if hero == null or _speclab:   # (v604: the hero stands and lets the special do its work)
		return
	if god:
		hero.health = hero.max_health
	var move := Vector3.ZERO
	var room := Room.current
	if _force_special and Game.alive_enemies >= 4 and Game._state_time > 2.0:
		_force_special = false
		hero.special_charge = 1.0
	if hero.special_ready() and Game.alive_enemies >= 3 and _special_in_reach(hero):
		hero.use_special()
	# The race's SURGE button: pressed at once while the rival fights its boss, else after a
	# few seconds of holding it (so robot races try both).
	if Game.race and Game.hud.race_surge.visible and Game.hud.race_surge.ready_now():
		_surge_held += get_process_delta_time()
		if Game.hud.race_surge.big or _surge_held > 4.0:
			_surge_held = 0.0
			print("[autoplay] race: SURGE pressed%s" % (" (big)" if Game.hud.race_surge.big else ""))
			Game.race_fire_surge()
		if shots_dir != "" and _special_shots < 2:
			_special_shots += 1
			get_tree().create_timer(0.35, true, false, true).timeout.connect(_shot)
	# Grave Dash: dash sideways through a shot that is about to land.
	if hero.dash_ready():
		for p in Projectile.danger:
			if is_instance_valid(p) and p.time_to_hit(hero.global_position, hero.radius + 0.15) < 0.12:
				hero.dash(p.dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0))
				break
	if room.door_open:
		move = Vector3(0, 0, -Room.HALF_L - 1.0) - hero.global_position
		if absf(hero.global_position.x) > 0.6 and hero.global_position.z < -Room.HALF_L + 2.0:
			move = Vector3(-hero.global_position.x, 0, 0.3)
	elif not god:
		# Step out of any warning marker, and keep away from skeletons that get close.
		for t in room.get_children():
			if t is Telegraph:
				var d: Vector3 = hero.global_position - (t as Telegraph).global_position
				d.y = 0
				if d.length() < 2.4:
					move += d.normalized() * (2.4 - d.length())
				if d.length() < 1.6 and hero.dash_ready():
					hero.dash(d if d.length() > 0.1 else Vector3.RIGHT)
					_dashes += 1
					if _dashes == 1:
						print("[autoplay] first dash")
				# Version 238: big circles and long strips (the returning bosses' attacks) are
				# left the short way: out of a circle from its middle, off a strip sideways,
				# with a dash when it is about to land.
				var tg := t as Telegraph
				if not tg._fired and not tg.harmless and tg._covers(hero.global_position, hero.radius + 0.3):
					var out := d.normalized() if d.length() > 0.1 else Vector3.RIGHT
					if tg._is_line:
						var side := (-tg.global_basis.z).cross(Vector3.UP).normalized()
						var off := d.dot(side)
						out = side * (signf(off) if absf(off) > 0.05 else 1.0)
					elif tg._is_arc:
						# (hard-pass fix 4b, the King's sweep: out of the wedge the short way,
						# sideways past its nearer edge and away)
						var aside := (-tg.global_basis.z).cross(Vector3.UP).normalized()
						var aoff := d.dot(aside)
						out = (aside * (signf(aoff) if absf(aoff) > 0.05 else 1.0) + out).normalized()
					move += out * 2.5
					if tg.duration - tg.elapsed < 0.3 and hero.dash_ready():
						hero.dash(out)
		# Bone Feast: a dish close by is worth a step or two.
		for f: FeastFood in FeastFood.all:
			var fd := f.global_position - hero.global_position
			fd.y = 0.0
			if fd.length() < 5.0 and fd.length() > 0.3:
				move += fd.normalized() * 1.2
				break
		# Glowcap Grotto: keep out of spore clouds and away from crawling roots, and dash
		# free when held.
		for c in SporeCloud.all:
			if is_instance_valid(c):
				var d: Vector3 = hero.global_position - c.global_position
				d.y = 0
				if d.length() < c.radius + 0.9:
					move += d.normalized() * (c.radius + 0.9 - d.length()) * 1.5
		for r in RootCrawl.all:
			if is_instance_valid(r):
				var d: Vector3 = hero.global_position - r.global_position
				d.y = 0
				if d.length() < 3.0:
					move += r.dir.cross(Vector3.UP) * signf(d.dot(r.dir.cross(Vector3.UP)) + 0.01) * (3.0 - d.length())
		# Hard-pass fix 4a, the Cinder Colossus: step off its open lava cracks, and out of a
		# rolling boulder's way (sideways, with a dash when it is close).
		for c in LavaCrack.all:
			if is_instance_valid(c) and c.covers(hero.global_position, hero.radius + 0.5):
				var cs := c.dir.cross(Vector3.UP)
				var coff := (hero.global_position - c.global_position).dot(cs)
				move += cs * (signf(coff) if absf(coff) > 0.05 else 1.0) * 2.5
		for b in MoltenBoulder.all:
			if is_instance_valid(b) and not b.finished and b._leg >= 0:
				var bd: Vector3 = hero.global_position - b.global_position
				bd.y = 0
				if bd.length() < 3.5 and bd.dot(b.dir) > -0.5:
					var bs := b.dir.cross(Vector3.UP)
					var way := signf(bd.dot(bs) + 0.01)
					move += bs * way * (3.5 - bd.length()) * 1.5
					if bd.length() < 1.8 and hero.dash_ready():
						hero.dash(bs * way)
		# Hard-pass fix 4b, the Sporemother's Choking Spores: get into the nearest clean circle.
		if not Sporemother.clean_spots.is_empty():
			var best := Vector3.INF
			for c in Sporemother.clean_spots:
				if best == Vector3.INF or c.distance_to(hero.global_position) < best.distance_to(hero.global_position):
					best = c
			var to_clean := best - hero.global_position
			to_clean.y = 0.0
			if to_clean.length() > 0.5:
				move = to_clean.normalized() * 6.0
			else:
				move = Vector3.ZERO
		if hero.snare_left > 0.0 and hero.dash_ready():
			hero.dash(Vector3.RIGHT if randf() < 0.5 else Vector3.LEFT)
		# v281, the Forgemaster: keep out of a swinging pendulum's strip, and step off its
		# running belts into the gaps between them.
		for z in Forgemaster.swings:
			var dz: float = hero.global_position.z - float(z)
			if absf(dz) < Forgemaster.PEND_WIDTH * 0.5 + 1.0:
				move += Vector3(0, 0, signf(dz) if absf(dz) > 0.05 else 1.0) * 3.0
		for l in Forgemaster.belts:
			var bz: float = hero.global_position.z - float(l.z)
			if absf(bz) < float(l.w) * 0.5 + 0.3:
				move += Vector3(0, 0, signf(bz) if absf(bz) > 0.05 else 1.0) * 2.0
		# v243, Frostfall's Blizzard: getting cold, head for the nearest brazier's warm ring.
		var bz := Blizzard.instance
		if bz and bz.cold > 0.35 and bz.k > 0.3 and not bz.warm(hero.global_position):
			var fire := bz.nearest_fire(hero.global_position)
			if fire != Vector3.INF:
				var d := fire - hero.global_position
				d.y = 0
				move += d.normalized() * 4.0
				_blizzard_runs += 1
		for a: Actor in Actor.all:
			if a.team == Actor.Team.UNDEAD and not a.dead:
				var d := hero.global_position - a.global_position
				d.y = 0
				if d.length() < 2.2:
					move += d.normalized() * (2.2 - d.length())
		# v241: walk away from the Omen of the Stalker's shade before it gets close.
		for c in room.get_children():
			if c is Stalker and c.visible:
				var d: Vector3 = hero.global_position - c.global_position
				d.y = 0
				if d.length() < 2.8:
					move += d.normalized() * (2.8 - d.length()) * 1.5
		# Drift back towards the middle when idle so the hero doesn't get cornered.
		if move.length() > 0.05:
			move += (Vector3(0, 0, 4) - hero.global_position) * 0.08
	# v729: the Chain Warden walks in to his chain's reach, as a player would (his hook past
	# it is weak on purpose).
	if not room.door_open and hero.chain_reach > 0.0:
		var ct := hero._pick_target()
		if ct != null:
			var to: Vector3 = ct.global_position - hero.global_position
			to.y = 0
			# (v730: only when nothing is being dodged; walking in on top of a dodge stood
			# him in fire and under telegraphs, so his robot runs died in the first rooms)
			if to.length() > hero.chain_reach - 0.5 and move.length() < 0.6:
				move += to.normalized() * 1.2
	# v271: walk out of a Hush Keeper's circle of letters, which silences the weapon (even in
	# god mode, or the robot would stand there unable to shoot).
	if not room.door_open:
		for c in HushCircle.all:
			if is_instance_valid(c) and c.covers(hero.global_position, hero.radius + 0.25):
				var d: Vector3 = hero.global_position - c.global_position
				d.y = 0
				move += (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 3.0
				if hero.hush_left > 0.0 and not _hush_told:
					_hush_told = true
					print("[autoplay] hushed: stepping out of a hush circle")
	# v272: a Geode Guard facing the hero blocks its shots: walk round it to its side (even
	# in god mode, or the robot would plink at its geode forever).
	if not room.door_open:
		var gg := hero._pick_target()
		if gg is GeodeGuard:
			var to: Vector3 = gg.global_position - hero.global_position
			to.y = 0
			if to.length() > 0.1 and (gg as GeodeGuard).blocks_shot(to):
				# Round the side towards the middle of the room, so it doesn't circle into a corner.
				var side := to.normalized().cross(Vector3.UP)
				if side.dot(Vector3(0, 0, 2) - hero.global_position) < 0.0:
					side = -side
				move += side * 3.0 + to.normalized() * (1.0 if to.length() > 5.0 else -0.6)
				if not _flank_told:
					_flank_told = true
					print("[autoplay] geode guard blocks: walking round it")
	# v306 (player panel fix 1): every skeleton behind cover: walk round it for a clear shot. A
	# fresh Mage robot once spent five minutes in floor 1's first room shooting a pillar while
	# three minions followed it round the other side (the room watchdog then crumbled them).
	if not room.door_open:
		var tg := hero._pick_target()
		if tg != null and not (tg is GeodeGuard) and not room.clear_shot(hero.global_position, tg.global_position):
			_blocked_for += delta
			if _blocked_for > 1.5:
				var to: Vector3 = tg.global_position - hero.global_position
				to.y = 0
				var side := to.normalized().cross(Vector3.UP)
				if side.dot(Vector3(0, 0, 2) - hero.global_position) < 0.0:
					side = -side
				move += side * 2.5
				if not _cover_told:
					_cover_told = true
					print("[autoplay] target behind cover: walking round for a clear shot")
		else:
			_blocked_for = 0.0
	# v273: held on a Tomb Mummy's bandage, dash to snap it (even in god mode, or the robot
	# would be reeled in every time).
	# v274: the Sand Pharaoh's bandages the same way, and wade out of its mounds of sand
	# (even in god mode, or the robot would wade through them at half speed).
	if not room.door_open:
		for m in SandMound.all:
			if is_instance_valid(m) and m.covers(hero.global_position, hero.radius + 0.2):
				var d: Vector3 = hero.global_position - m.global_position
				d.y = 0
				move += (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 2.5
				if not _sand_told:
					_sand_told = true
					print("[autoplay] in the sand pharaoh's sand: wading out")
	# v288: step off a loose plate of the Abyss that is giving way, or out of its hole.
	if not room.door_open:
		for fp in FallingPlates.all:
			if is_instance_valid(fp) and fp.unsafe() and fp.covers(hero.global_position, hero.radius + 0.2):
				var d: Vector3 = hero.global_position - fp.global_position
				d.y = 0
				move += (d.normalized() if d.length() > 0.1 else Vector3.BACK) * 3.5
				if not _plate_told:
					_plate_told = true
					print("[autoplay] abyss floor giving way: stepping off")
				break
	# v291: step off an Ember Catacomb fire seam that is glowing or burning.
	if not room.door_open:
		var off := FireSeam.away(hero.global_position)
		if off != Vector3.ZERO:
			move += off * 3.5
			if not _seam_told:
				_seam_told = true
				print("[autoplay] fire seam about to burn: stepping off")
	# v292: walk round the Glowcap Grotto's bounce caps (it is thrown when it steps on one).
	if not room.door_open and hero.fling_left <= 0.0:
		var cap := BounceCap.near(hero.global_position, 1.3)
		if cap != null:
			var d: Vector3 = hero.global_position - cap.global_position
			d.y = 0
			move += (d.normalized() if d.length() > 0.1 else Vector3.BACK) * 2.0
			if not _cap_told:
				_cap_told = true
				print("[autoplay] bounce cap ahead: walking round it")
	elif hero.fling_left > 0.0 and not _cap_told:
		_cap_told = true
		print("[autoplay] thrown by a bounce cap")
	# v293: the Drowned Vault's tide: dash through the crest as it reaches the robot, or, with
	# the dash still recharging, get behind the nearest cover.
	if not room.door_open and TideSurge.current != null and is_instance_valid(TideSurge.current):
		var tide := TideSurge.current
		var gap := hero.global_position.z - tide.front
		if tide.front != INF and gap > 0.0 and gap < 4.0 and not tide.sheltered(hero.global_position):
			if gap < 1.4 and hero.dash_ready():
				hero.dash(Vector3.FORWARD)
				if not _tide_told:
					_tide_told = true
					print("[autoplay] tide: dashing through the wave")
			elif not hero.dash_ready():
				var spot := tide.refuge(hero.global_position)
				if spot != Vector3.INF and spot.distance_to(hero.global_position) < 3.0:
					move = (spot - hero.global_position).normalized() * 3.0
	# v287: walk away from a foundry magnet that is on and close.
	if not room.door_open:
		var away := ElectroMagnet.near(hero.global_position)
		if away != Vector3.ZERO:
			move += away.normalized() * 3.0
			if not _magnet_told:
				_magnet_told = true
				print("[autoplay] foundry magnet on: walking away from it")
	# v286: keep off the rails of a library bookcase that is about to roll or rolling.
	if not room.door_open:
		var rs := RollingStacks.danger_at(hero.global_position)
		if rs:
			var off := signf(hero.global_position.z - rs._z + 0.001)
			if absf(hero.global_position.z + off * 1.5) > Room.HALF_L - 1.0:
				off = -off
			move += Vector3(0, 0, off) * 3.5
			if not _rails_told:
				_rails_told = true
				print("[autoplay] library shelves rolling: stepping off the rails")
	# v285: step out of mine gas that is about to blow up.
	if not room.door_open:
		var gas := MineGas.flaring(hero.global_position, hero.radius + 0.3)
		if gas:
			var d: Vector3 = hero.global_position - gas.global_position
			d.y = 0
			move += (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 4.0
			if not _gas_told:
				_gas_told = true
				print("[autoplay] mine gas flaring: stepping out")
	# v284: walk straight out of a pit of quicksand (the Sandfall Tomb's own danger).
	if not room.door_open:
		for q in Quicksand.all:
			if is_instance_valid(q) and q.covers(hero.global_position, hero.radius + 0.3):
				var d: Vector3 = hero.global_position - q.global_position
				d.y = 0
				move += (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 3.0
				if not _quick_told:
					_quick_told = true
					print("[autoplay] in quicksand: walking out")
	if not room.door_open and hero.dash_ready():
		for a: Actor in Actor.all:
			if (a is TombMummy and (a as TombMummy).holding()) or (a is SandPharaoh and (a as SandPharaoh).holding()):
				var away: Vector3 = hero.global_position - a.global_position
				away.y = 0
				var side := away.normalized().cross(Vector3.UP)
				if side.dot(Vector3(0, 0, 2) - hero.global_position) < 0.0:
					side = -side
				hero.dash(side + away.normalized() * 0.5)
				if not _snap_told or a is SandPharaoh:
					_snap_told = true
					print("[autoplay] caught by a %s's bandage: dashing to snap it" % ("sand pharaoh" if a is SandPharaoh else "tomb mummy"))
				break
	if move.length() < 0.05 and not room.door_open and Sporemother.clean_spots.is_empty():
		# No clear shot at anything? Walk towards the target until there is one.
		var target := hero._pick_target()
		if target and not room.clear_shot(hero.global_position, target.global_position):
			move = target.global_position - hero.global_position
			move.y = 0.0
	if move.length() > 0.05:
		if not room.pits.is_empty():
			# (v507: round a pit or over the chasm's bridge, not into its edge)
			var goal := hero.global_position + move.normalized() * 6.0
			goal.x = clampf(goal.x, -Room.HALF_W + 0.6, Room.HALF_W - 0.6)
			goal.z = clampf(goal.z, -Room.HALF_L + 0.6, Room.HALF_L - 0.6)
			if room.door_open and goal.z < -Room.HALF_L + 1.0:
				goal = Vector3(0, 0, -Room.HALF_L + 0.3)
			if not room.clear_walk(hero.global_position, goal, hero.radius):
				move = room.route(hero.global_position, goal, hero.radius)
		move = room.steer(hero.global_position, move.normalized(), hero.radius)
	var stick := Vector2(move.x, move.z)
	Game.hud.joystick = stick.normalized() if stick.length() > 0.05 else Vector2.ZERO


## Every blessing's badge on one page, with its name, to check the pictures.
## Saves the Daily Crypt share picture next to the other pictures.
func _share_picture() -> void:
	var img: Image = await Share.picture(Game.hud, Game._share_lines(), Game._share_rows(), Game._share_caption())
	if img:
		img.save_png(shots_dir.path_join("share_picture.png"))
		print("[autoplay] share picture %dx%d" % [img.get_width(), img.get_height()])


## With `chaseform` the robot takes the cards that make a Final Form, else the first one.
func _form_card() -> int:
	if _chase_form:
		for f: Callable in [FinalForms.completes, FinalForms.half_of]:
			for i in Game._choices.size():
				if not (f.call(Game._choices[i], Game._taken) as Dictionary).is_empty():
					return i
	return 0


func _icon_sheet() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.12, 0.2)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var all: Array = Upgrades.LIST + Upgrades.SYNERGIES + FinalForms.LIST
	for i in all.size():
		var u: Dictionary = all[i]
		var icon := BlessingIcon.new()
		icon.position = Vector2(14 + (i % 6) * 88, 10 + (i / 6) * 104)
		bg.add_child(icon)
		icon.show_for(u)
		var l := Hud.label(u.title, 11)
		l.position = icon.position + Vector2(-14, 66)
		l.size = Vector2(92, 18)
		bg.add_child(l)
	for f in 6:
		await get_tree().process_frame
	if shots_dir != "":
		await _shot()


func _watch_intro() -> void:
	var it := Game.intro
	if not _intro_seen:
		_intro_seen = true
		print("[autoplay] intro playing")
	if _intro_skip and it.t >= 0.5:
		_intro_skip = false
		print("[autoplay] intro skipped at %.2f" % it.t)
		it.skip()
	if shots_dir != "" and not _intro_marks.is_empty() and it.t >= _intro_marks[0]:
		var img := get_viewport().get_texture().get_image()
		if img and not img.is_empty():
			var path := shots_dir.path_join("intro_%.2f.png" % _intro_marks[0])
			img.save_png(path)
			print("[autoplay] intro picture ", path)
		_intro_marks.pop_front()


func _shot() -> void:
	if _big_shots:
		get_viewport().scaling_3d_scale = 1.0
		await get_tree().process_frame
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if _big_shots:
		get_viewport().scaling_3d_scale = 0.5
	if img == null or img.is_empty():
		return
	_shot_n += 1
	var path := shots_dir.path_join("shot_%02d_%s.png" % [_shot_n, Game.State.keys()[Game.state].to_lower()])
	img.save_png(path)
	print("[autoplay] screenshot ", path)


## v494 (review of 489, fix 5): the robot casts a special only when it will land on someone,
## as a player would (a Shield Slam fired with every skeleton out of reach showed nothing).
func _special_in_reach(hero: Hero) -> bool:
	var reach := 11.0
	var need := 1
	match hero.hero_id:
		"knight":
			reach = hero.slam_reach + 0.5
			need = 2
		"barbarian":
			# Version 504 (review of 499, fix 5): the Whirlwind pulls skeletons in from
			# WHIRL_PULL_R, so it is cast at a pack that far off. Within WHIRL_R + 1.5 only,
			# the Barbarian, who fights from range with his axes, never cast it in a whole run.
			reach = Hero.WHIRL_PULL_R + 0.5
			need = 2
	var n := 0
	for a: Actor in Actor.all:
		if a.team == Actor.Team.UNDEAD and a.can_be_hit() and a.global_position.distance_to(hero.global_position) < reach:
			n += 1
	return n >= need or Game._state_time > (20.0 if hero.hero_id == "barbarian" else 40.0)
