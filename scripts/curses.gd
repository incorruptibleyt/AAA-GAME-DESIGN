class_name Curses
## Crypt Pass extras.
##
## Curses make a run harder for a bigger score. Each has a level, and the levels of the
## curses you switch on add up to your Curse Level (+15% score per level). Beating the floor
## 5 boss at a Curse Level earns that hero a reward (MASTERY). Restless Dead is free for
## everyone; the rest come with the Crypt Pass.
##
## The Daily Crypt is 3 floors with the same rooms, hero and three rules for everyone each
## day. It turns over at 07:00 UTC. Everyone gets the day's Official run; Practice runs
## after it come with the Crypt Pass.

const LIST := [
	{"id": "heroic", "title": "Hard Mode", "text": "The crypt rages, skeletons {0}% stronger, +{1}% coins", "n": [35, 75], "short": "Skeletons {0}% stronger, +{1}% coins", "level": 2, "free": true, "unlock_boss": 2},
	{"id": "restless", "title": "Restless Dead", "text": "Skeletons move {0}% faster", "n": [20], "short": "Skeletons {0}% faster", "level": 1, "free": true},
	{"id": "gilded", "title": "Gilded Horde", "text": "Twice as many elites", "short": "Twice the elites", "level": 1},
	{"id": "narrow", "title": "Narrow Path", "text": "Pick from two blessings, no rerolls", "short": "Two blessing picks, no rerolls", "level": 1},
	{"id": "blood", "title": "Blood Price", "text": "Your special costs {0}% of your health", "n": [25], "short": "Special costs {0}% health", "level": 1},
	{"id": "fragile", "title": "Fragile Chain", "text": "The Chain runs out twice as fast", "short": "Chain runs out twice as fast", "level": 2},
	{"id": "famine", "title": "Famine", "text": "Skeletons never drop hearts", "short": "No hearts from skeletons", "level": 2},
	# (hard-pass fix 2: the boss's longer timer and the harder hits after it were in the code
	# only; all three numbers are on the card now and read from here)
	{"id": "hourglass", "title": "Hourglass", "text": "{0} s a room, {1} s a boss, then fast Chain, foes hit +{2}%", "n": [45, 75, 25], "short": "A {0} s timer in every room", "level": 2},
	{"id": "gravepact", "title": "Grave Pact", "text": "The Chain only grows right after a dash", "short": "Chain grows only after a dash", "level": 2},
	{"id": "twin", "title": "Twin Wardens", "text": "Two bosses at once, each a bit weaker", "short": "Two bosses at once", "level": 2},
	{"id": "brittle", "title": "Brittle Bones", "text": "Start every run with half health", "short": "Start on half health", "level": 3},
]

const BONUS_PER_LEVEL := 0.15
const SAVE_SECTION := "curses"
const MASTERY_SECTION := "mastery"
## Hourglass: seconds per room (the boss gets longer), then the chain drains fast and
## skeletons hit harder.
const HOURGLASS_BOSS := 75.0   # (= the card's second number; game.gd reads num("hourglass", 1))

## Rewards for beating the floor 5 boss at these Curse Levels, earned per hero.
## Hard-pass fix 7a (Dec 12: "veterans have nothing left to grow after Mastery 20"; "show a
## reward for each Curse level, a look or a title per few levels"): the ladder goes all the
## way to Curse Level 19 (every Curse on). Every 5 levels a hero-only prize: at 5 and 19 a
## title that hero alone can earn (HERO_TITLES), at 10 Golden Shots, at 15 Hex Steps (a
## curse rune burned into the floor every other step). `short`: its name on the ladder.
const MASTERY := [
	{"level": 1, "title": "Cursed", "text": "Title: Cursed", "short": "Cursed"},
	{"level": 2, "title": "Crimson Lantern", "text": "Your hero's light turns blood red", "short": "Red light"},
	{"level": 4, "title": "Bone Crown", "text": "Title: Bone Crown", "short": "Bone Crown"},
	{"level": 5, "hero": 0, "text": "Title: {0}", "short": "{0}"},
	{"level": 6, "title": "Grave Aura", "text": "A red glow at your hero's feet", "short": "Grave Aura"},
	{"level": 8, "title": "Dread", "text": "Title: Dread", "short": "Dread"},
	{"level": 10, "title": "Golden Shots", "text": "Your hero's shots turn gold", "short": "Gold shots"},
	{"level": 12, "title": "Hexbound", "text": "Title: Hexbound", "short": "Hexbound"},
	{"level": 15, "title": "Hex Steps", "text": "Curse runes burn where your hero walks", "short": "Hex Steps"},
	{"level": 19, "hero": 1, "text": "Title: {0}", "short": "{0}"},
]
## The titles each hero alone can earn: at Curse Level 5, and at 19 (every Curse on). Short
## words only: a ladder chip is ~70 game px wide at 16 px text, and "Oathkeeper" broke mid-word.
const HERO_TITLES := {
	"knight": ["Oath Keeper", "The Unbroken"], "barbarian": ["Skull Splitter", "Curse Eater"],
	"mage": ["Hex Weaver", "Archmage"], "rogue": ["Night Blade", "Crypt Shadow"],
	"warden": ["Chain Keeper", "Lord of Chains"],
}
## The Curse Level whose prize is Hex Steps (hero.gd, hero_style.gd).
const HEX_LEVEL := 15


## Version 675 (12-critic review of 662, fix 3): a Curse's or Daily rule's numbers live in
## its "n" list, shown in its words as {0}, {1} and read by the game from the same list.
static func num(id: String, i := 0) -> float:
	var n: Array = get_curse(id).get("n", [])
	if i >= n.size():
		push_error("curse %s has no number %d" % [id, i])
		return 0.0
	return float(n[i])


static func pct(id: String, i := 0) -> float:
	return num(id, i) / 100.0


static func words(c: Dictionary) -> String:
	return str(c.get("text", "")).format(c.get("n", []))


## Version 693 (12-critic review of 686, fix 2: "Curse tiles show only a name, LEVEL 1 and
## OFF, so what each Curse does is hidden"): the line on a Curse's tablet, two short lines at
## most, from the same numbers as its full words.
static func short_words(c: Dictionary) -> String:
	return str(c.get("short", c.get("text", ""))).format(c.get("n", []))


static func get_curse(id: String) -> Dictionary:
	for c: Dictionary in LIST:
		if c.id == id:
			return c
	for c: Dictionary in RULES:
		if c.id == id:
			return c
	return {}


static func is_curse(id: String) -> bool:
	for c: Dictionary in LIST:
		if c.id == id:
			return true
	return false


## Free players get the free curses; the Crypt Pass opens them all.
static func available(id: String, owned: bool) -> bool:
	return owned or bool(get_curse(id).get("free", false))


## Version 151 (coins review fix 6): Heroic opens for everyone, free, once the floor 5 boss
## has fallen. It gives players who cleared the free floors a harder run that pays more,
## and a free Curse Level 2 (with Restless Dead, 3) for the hero rewards.
static func unlock_boss(id: String) -> int:
	return int(get_curse(id).get("unlock_boss", 0))


static func unlocked(id: String, cfg: ConfigFile) -> bool:
	return Game._best_boss(cfg) >= unlock_boss(id)


## The curses the player switched on in the Curses screen (and is allowed to use).
static func chosen(cfg: ConfigFile, owned := true) -> Array:
	var ids := []
	for c: Dictionary in LIST:
		if bool(cfg.get_value(SAVE_SECTION, c.id, false)) and available(c.id, owned) and unlocked(c.id, cfg):
			ids.append(c.id)
	return ids


## Curse Level: the levels of the curses in `ids` added up (daily rules that aren't curses
## count nothing).
static func level_of(ids: Array) -> int:
	var n := 0
	for id in ids:
		if is_curse(id):
			n += int(get_curse(id).level)
	return n


static func max_level() -> int:
	return level_of(LIST.map(func(c): return c.id))


## Score multiplier for a set of curses: +15% per Curse Level.
static func score_mult(ids: Array) -> float:
	return 1.0 + BONUS_PER_LEVEL * level_of(ids)


static func names(ids: Array) -> String:
	return ", ".join(ids.map(func(id): return get_curse(id).get("title", id)))


# ---------------------------------------------------------------- hero rewards

## The highest Curse Level this hero has beaten the floor 5 boss at.
static func mastery(cfg: ConfigFile, hero_id: String) -> int:
	return int(cfg.get_value(MASTERY_SECTION, hero_id, 0))


## Saves a floor 5 (or deeper) boss win at `level` and returns the rewards it newly earned.
static func record_mastery(cfg: ConfigFile, hero_id: String, level: int) -> Array:
	var before := mastery(cfg, hero_id)
	if level <= before:
		return []
	cfg.set_value(MASTERY_SECTION, hero_id, level)
	return ladder(hero_id).filter(func(m): return m.level > before and m.level <= level)


## Reward `m` of MASTERY as hero `hero_id` earns it: a hero's own title filled in.
static func reward(m: Dictionary, hero_id: String) -> Dictionary:
	if not m.has("hero"):
		return m
	var r := m.duplicate()
	var names: Array = HERO_TITLES.get(hero_id, ["Cursebearer", "Curse-Eater"])
	r.title = str(names[int(m.hero)])
	r.text = str(m.text).format([r.title])
	r.short = str(m.short).format([r.title])
	return r


## Hero `hero_id`'s whole ladder of Curse rewards, in order.
static func ladder(hero_id: String) -> Array:
	return MASTERY.map(func(m): return reward(m, hero_id))


## The best title a hero has earned ("" before the first reward).
static func mastery_title(level: int, hero_id := "") -> String:
	var t := ""
	for m: Dictionary in ladder(hero_id):
		if level >= m.level and str(m.text).begins_with("Title"):
			t = m.title
	return t


static func next_reward(level: int, hero_id := "") -> Dictionary:
	for m: Dictionary in ladder(hero_id):
		if m.level > level:
			return m
	return {}


# ---------------------------------------------------------------- Daily Crypt

const DAILY_FLOORS := 3
## The daily day starts at 07:00 UTC, when Google Play's daily leaderboards reset too.
const DAY_START_HOURS := 7
## Daily Crypt #1.
const FIRST_DAY := "2026-10-24"

## Today's rules come one from each slot: "help" makes the run easier, "harm" is a curse,
## "trade" is a bit of both.
const RULES := [
	{"id": "blessed", "kind": "help", "title": "Blessed Start", "text": "Begin with today's blessing"},
	{"id": "rich", "kind": "help", "title": "Rich Veins", "text": "+{0}% coins", "n": [50]},
	{"id": "dice", "kind": "help", "title": "Loaded Dice", "text": "{0} free rerolls", "n": [3]},
	{"id": "quick", "kind": "help", "title": "Quick Hands", "text": "Your special charges twice as fast"},
	{"id": "hearty", "kind": "help", "title": "Hearty", "text": "Hearts heal twice as much"},
	{"id": "longlinks", "kind": "help", "title": "Long Links", "text": "The Chain lasts {0} seconds longer", "n": [1.5]},
	{"id": "glass", "kind": "trade", "title": "Glass Shots", "text": "+{0}% damage, but {1}% less health", "n": [50, 30]},
	{"id": "frenzy", "kind": "trade", "title": "Frenzy", "text": "Skeletons {0}% faster, kills worth double", "n": [25]},
	{"id": "swarm", "kind": "trade", "title": "Swarm", "text": "One more skeleton a wave, kills worth +{0}%", "n": [50]},
	{"id": "hunt", "kind": "trade", "title": "Elite Hunt", "text": "Twice the elites, each worth triple"},
]
## Curses that can be the daily's "harm" rule (Gilded Horde is left out: Elite Hunt does it).
const DAILY_CURSES := ["restless", "narrow", "blood", "fragile", "famine", "hourglass", "gravepact", "twin", "brittle"]
## Rules that cancel each other out never come on the same day.
const CLASHES := [["dice", "narrow"], ["hearty", "famine"]]

## One theme per weekday (0 = Sunday), so the week has a rhythm.
const THEMES := [
	{"name": "Hero Swap Sunday", "text": "Try a hero you may not own", "hero": ""},
	{"name": "Marrow Monday", "text": "Start with Marrow: the Chain climbs higher", "hero": "rogue", "perk": "marrow"},
	{"name": "Tough Tuesday", "text": "Two curses, no help", "hero": "knight", "slots": ["harm", "harm", "trade"]},
	{"name": "Wild Wednesday", "text": "Two trade-offs", "hero": "barbarian", "slots": ["help", "trade", "trade"]},
	{"name": "Twin Thursday", "text": "Start with Twin Shots", "hero": "mage", "perk": "multishot"},
	{"name": "Frenzy Friday", "text": "The dead are restless tonight", "hero": "rogue", "force": "frenzy"},
	{"name": "Swarm Saturday", "text": "The crypt is packed", "hero": "knight", "force": "swarm"},
]
## Version 396 (visual review of v388, fix 9): the Daily Crypt's weather, one a day in turn.
## It changes how the Sundial Court looks and nothing else: what lies on the floor ("weather",
## room.gd floor style 12), what drifts in the air and a little of the light.
const WEATHER := [
	{"id": "clear", "name": "Clear Skies", "text": "Sun on the stone", "look": {}},
	{"id": "rain", "name": "Golden Rain", "text": "The court shines wet", "look": {"weather": 1.0, "motes_kind": "rain",
		"motes": [Color(1.0, 0.88, 0.55, 0.7), Color(0.85, 0.9, 1.0, 0.4)], "motes_fall": true, "motes_size": 0.45}},
	{"id": "sand", "name": "Sand Wind", "text": "Sand blows across the court", "look": {"weather": 2.0, "motes_kind": "wind",
		"motes": [Color(0.9, 0.72, 0.42, 0.7), Color(0.7, 0.55, 0.32, 0.3)], "motes_size": 0.55, "fog": Color(0.1, 0.075, 0.04)}},
	{"id": "petals", "name": "Petal Fall", "text": "Petals on the wind", "look": {"weather": 3.0,
		"motes": [Color(1.0, 0.6, 0.72, 0.45), Color(1.0, 0.86, 0.88, 0.25)], "motes_fall": true, "motes_size": 0.6}},
	{"id": "snow", "name": "First Snow", "text": "Snow on the sundial", "look": {"weather": 4.0,
		"motes": [Color(1.0, 1.0, 1.0, 0.9), Color(0.8, 0.88, 1.0, 0.5)], "motes_fall": true, "motes_size": 0.9}},
	{"id": "fireflies", "name": "Firefly Night", "text": "Lights drift over the court", "look": {"wisp": Color(0.8, 1.0, 0.4),
		"ambient": Color(0.13, 0.16, 0.25), "moon": Color(0.56, 0.66, 0.96), "floor_tint": Color(0.72, 0.8, 1.0), "banner": Color(0.8, 1.0, 0.5),
		"motes": [Color(0.8, 1.0, 0.45, 0.5), Color(1.0, 0.9, 0.5, 0.25)], "motes_size": 0.4}},
]
## Test hook: this weather whatever the day (autoplay's weather=N).
static var weather_test := -1


static func weather(date := "") -> Dictionary:
	if weather_test >= 0:
		return WEATHER[weather_test % WEATHER.size()]
	return WEATHER[day_number(date) % WEATHER.size()]


## Sunday's hero takes turns, so free players get to try a hero they don't own.
const SUNDAY_HEROES := ["knight", "barbarian", "mage"]


## Seconds since 1970, shifted so the daily day starts at 07:00 UTC.
## Version 212 (critic fix #9): by TrustClock (Google's time when the phone is online).
static func _day_clock() -> int:
	return TrustClock.now() - DAY_START_HOURS * 3600


## The start of today on _day_clock (a whole number of days).
static func day_start_now() -> int:
	return floori(_day_clock() / 86400.0) * 86400


## The daily's date ("2026-10-25"). `offset` -1 is yesterday's. Never before the latest day
## this phone has seen, unless Google's clock says so (TrustClock).
static func today(offset := 0) -> String:
	return Time.get_date_string_from_unix_time(TrustClock.guard_day(day_start_now()) + offset * 86400)


static func _unix(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date)


## Daily Crypt #1 was FIRST_DAY.
static func day_number(date := "") -> int:
	if date == "":
		date = today()
	return (_unix(date) - _unix(FIRST_DAY)) / 86400 + 1


static func weekday(date := "") -> int:
	if date == "":
		date = today()
	return int(Time.get_date_dict_from_unix_time(_unix(date)).weekday)


static func theme(date := "") -> Dictionary:
	return THEMES[weekday(date)]


## Everyone gets the day's Official run; Practice runs after it come with the Crypt Pass.
static func can_play(owned: bool, cfg: ConfigFile) -> bool:
	return owned or official_open(cfg)


static func daily_hero(date := "") -> String:
	var t := theme(date)
	if t.hero != "":
		return t.hero
	return SUNDAY_HEROES[(day_number(date) / 7) % SUNDAY_HEROES.size()]


## Seconds until the next Daily Crypt.
static func seconds_left() -> int:
	return 86400 - posmod(_day_clock(), 86400)


## A random number generator that gives everyone the same numbers on `date`.
static func daily_rng(salt := 0, date := "") -> RandomNumberGenerator:
	if date == "":
		date = today()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [date, salt])
	return rng


static func _pool(kind: String) -> Array:
	if kind == "harm":
		return DAILY_CURSES.duplicate()
	return RULES.filter(func(r): return r.kind == kind).map(func(r): return r.id)


static func _clash(a: String, b: String) -> bool:
	return CLASHES.any(func(pair): return pair.has(a) and pair.has(b) and a != b)


## Rules worked out so far, by date. Each day avoids the rules really shown the day before,
## so days are worked out in order from Daily Crypt #1.
static var _rules_by_day := {}


## The three rules for `date` (today by default). No rule comes back on two days running.
static func daily_rules(date := "") -> Array:
	if date == "":
		date = today()
	if _unix(date) < _unix(FIRST_DAY):
		return _pick_rules(date, [])
	if not _rules_by_day.has(date):
		var prev := []
		var day := _unix(FIRST_DAY)
		while day <= _unix(date):
			var d := Time.get_date_string_from_unix_time(day)
			if not _rules_by_day.has(d):
				_rules_by_day[d] = _pick_rules(d, prev)
			prev = _rules_by_day[d]
			day += 86400
	return (_rules_by_day[date] as Array).duplicate()


static func _pick_rules(date: String, avoid: Array) -> Array:
	var t := theme(date)
	var slots: Array = t.get("slots", ["help", "harm", "trade"])
	var force: String = t.get("force", "")
	# Tomorrow's set rule (Frenzy Friday, Swarm Saturday) isn't picked today, so it isn't on two days running.
	var tomorrow: String = theme(Time.get_date_string_from_unix_time(_unix(date) + 86400)).get("force", "")
	var rng := daily_rng(1, date)
	var out := []
	for i in slots.size():
		if force != "" and i == slots.size() - 1:
			out.append(force)
			continue
		var pool := _pool(slots[i]).filter(func(id): return not out.has(id) and not avoid.has(id) and id != force and id != tomorrow \
				and not out.any(func(o): return _clash(o, id)) and not _clash(force, id))
		out.append(pool[rng.randi() % pool.size()])
	return out


## Today's starting blessing (with Blessed Start): any blessing that doesn't need another
## first and that today's hero can use.
static func daily_blessing(date := "") -> Dictionary:
	var hero := daily_hero(date)
	var pool := Upgrades.LIST.filter(func(u: Dictionary): return not u.has("needs") and u.id != "vitality" \
			and u.get("hero", hero) == hero and not u.has("vault") and not u.has("pact"))
	var rng := daily_rng(2, date)
	var pick: Dictionary = pool[rng.randi() % pool.size()]
	var perk: String = theme(date).get("perk", "")
	if pick.id == perk and pick.max <= 1:
		# Not the blessing the day already gives (Marrow on a Marrow Monday): the next one.
		pool.erase(pick)
		pick = pool[rng.randi() % pool.size()]
	return pick


## The best Official score on `date`.
static func daily_best(cfg: ConfigFile, date := "") -> int:
	return int(cfg.get_value("daily", date if date != "" else today(), 0))


## The day counts for the streak and the Week Chest: its Official run cleared its first room
## (hard-pass fix 3a; before, the day counted the moment START was pressed, so START then QUIT
## filled both without playing). Saves from before keep their played days.
static func official_used(cfg: ConfigFile, date := "") -> bool:
	return bool(cfg.get_value("daily", (date if date != "" else today()) + "_official", false))


## Each day has one Official run that counts; after that it's Practice. Hard-pass fix 3a: the
## try is used once its first room is built and saved (take_official), so a crash while that
## room loads doesn't use it up; the day only counts later (official_used).
static func official_taken(cfg: ConfigFile, date := "") -> bool:
	var d := date if date != "" else today()
	return official_used(cfg, d) or bool(cfg.get_value("daily", d + "_try", false))


static func take_official(cfg: ConfigFile, date: String) -> void:
	cfg.set_value("daily", date + "_try", true)


## Missing one day of the Daily Crypt doesn't break the streak: one missed day in each
## Monday-to-Sunday week (the weeks the Week Chest strip shows) is forgiven. Hard-pass fix 2:
## it was "misses at least 7 days apart", so a Sunday and the next Saturday, one in each
## week as the title promised, broke the streak.


## Daily Crypt days in the current streak: counted back from today, or from yesterday while
## today's hasn't been played yet. A forgiven day (one a week, see _count_streak) keeps the streak going
## but isn't counted.
static func streak(cfg: ConfigFile) -> int:
	return _count_streak(cfg, 0 if official_used(cfg) else -1)


## Played days counted back from day offset `d` (0 = today), forgiving as `streak` does.
static func _count_streak(cfg: ConfigFile, d: int) -> int:
	var n := 0
	var forgiven_week := ""   # the Monday of the week whose free miss is used ("" = none yet)
	for i in 3650:
		var date := today(d)
		if official_used(cfg, date):
			n += 1
		else:
			var week := WeekChest.monday(date)
			if week == forgiven_week:
				break   # (a second miss in one week ends it)
			forgiven_week = week   # (counting back, the weeks only get older)
		d -= 1
	return n


## Hard-pass fix 2 (the streak reminder came only on days the player opened the game): the day
## offset (0 = today) whose Daily is the last chance to keep the streak if no Daily is played
## from now on, or -1 when there is no streak to lose in the next `ahead` days.
static func streak_last_chance(cfg: ConfigFile, ahead := 8) -> int:
	var now := streak(cfg)
	if now < 1:
		return -1
	for k in range(0 if official_open(cfg) and not official_used(cfg) else 1, ahead + 1):
		# Day k still keeps it if played, and missing it ends it.
		if _count_streak(cfg, k - 1) >= now and _count_streak(cfg, k) < now:
			return k
	return -1


## (40-critic round 3, fix 3: "the title says play today's Daily to keep it, while the Week
## Chest forgives: which one matters?") whether today's Daily can be missed without the streak
## getting any shorter: tomorrow it would forgive today, as long as this week's free miss is
## still unused.
static func streak_safe(cfg: ConfigFile) -> bool:
	return official_used(cfg) or _count_streak(cfg, 0) >= streak(cfg)


## Coins for reaching a Daily streak day: day 3, then every 7th day (7, 14, 21...).
static func streak_reward(day: int) -> int:
	if day == 3:
		return 100
	if day > 0 and day % 7 == 0:
		return 300
	return 0


## The day counts (streak, Week Chest): called as the Official run clears its first room.
static func use_official(cfg: ConfigFile, date: String) -> void:
	cfg.set_value("daily", date + "_official", true)


## Round-2 Archero 2 review fix 3 ("the Official run can end in 9 seconds, with no retry"): a
## fall in the Daily's first room gives the Official run back, once a day. The second try's
## score counts if it is better (hard-pass fix 3a: and the day counts once a try clears room 1).
## The save's "<date>_retry": 0 = not given, 1 = given and waiting, 2 = taken.
static func retry_waiting(cfg: ConfigFile, date := "") -> bool:
	return int(cfg.get_value("daily", (date if date != "" else today()) + "_retry", 0)) == 1


## Whether a fall in floor `floor_num`'s room `room` (0 = the first) gives the Official run back.
static func retry_ok(cfg: ConfigFile, date: String, floor_num: int, room: int) -> bool:
	return floor_num == 1 and room == 0 and official_taken(cfg, date) and int(cfg.get_value("daily", date + "_retry", 0)) == 0


static func give_retry(cfg: ConfigFile, date: String) -> void:
	cfg.set_value("daily", date + "_retry", 1)


static func take_retry(cfg: ConfigFile, date: String) -> void:
	cfg.set_value("daily", date + "_retry", 2)


## Today's Official run is still to play: not played yet, or given back by a first-room fall.
static func official_open(cfg: ConfigFile, date := "") -> bool:
	return not official_taken(cfg, date) or retry_waiting(cfg, date)
