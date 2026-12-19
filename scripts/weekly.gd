class_name Weekly
extends RefCounted
## Dec 16 2026 ("what else can make the game better", fixes 4b + 5): the Weekly Crypt.
## One short crypt that is the same for everyone from Sunday to Saturday: the week's hero,
## the week's place, the same three rooms, blessings, cards and doors. No Armory, Vault or
## Lucky Start, so a friend who plays it starts exactly as you did. Play it as often as you
## like: your best score of the week counts (and goes on the Weekly board once Google's is
## set up). The first clear of each week pays a Bone Drop. SHARE dares a friend to beat it.
## Weeks start with the Daily Crypt's day on Sunday (07:00 UTC), when Google's weekly
## leaderboards turn over too.

const SECTION := "weekly"
const FIRST_WEEK := "2026-12-13"   # Weekly Crypt #1 (a Sunday)
const HEROES := ["knight", "rogue", "barbarian", "mage"]   # the free four (no Pass hero)
const ROOMS := [1, 1, 1]   # one easy, one medium, one hard room, then the place's boss
const GIFTS := 3           # blessings everyone starts with (the same three)


## The week's Sunday ("2026-12-13"): the week's name in the save and its seed.
static func key(date := "") -> String:
	if date == "":
		date = Curses.today()
	var t := Curses._unix(date) - Curses.weekday(date) * 86400
	return Time.get_date_string_from_unix_time(t)


## Weekly Crypt #N.
static func number(k := "") -> int:
	if k == "":
		k = key()
	return maxi(1, (Curses._unix(k) - Curses._unix(FIRST_WEEK)) / (7 * 86400) + 1)


## The seed the rooms, cards and doors are picked with (Game._daily_date during the run).
static func seed_date(k := "") -> String:
	return "weekly-" + (k if k != "" else key())


static func hero(k := "") -> String:
	return HEROES[(number(k) - 1) % HEROES.size()]


## The week's place: one of the free game's five, in turn (2 steps a week, so all five
## come round before one repeats).
static func place(k := "") -> int:
	return 1 + ((number(k) - 1) * 2) % Store.FREE_FLOORS


static func place_name(k := "") -> String:
	# (not Floors.theme: on the title that's the event's lobby, the Frostfall Hall)
	return str(Floors.THEMES[Floors.FREE_ORDER[(place(k) - 1) % Floors.FREE_ORDER.size()]].name)


## The three blessings everyone starts with this week (the Race Kit's plain pool).
static func gifts(k := "") -> Array:
	var rng := Curses.daily_rng(88, seed_date(k))
	var pool: Array = Upgrades.LIST.filter(func(u: Dictionary) -> bool:
		return u.rarity != "epic" and u.rarity != "synergy" and not u.has("hero") and not u.has("vault") \
			and not u.has("event") and not u.has("needs") and not u.has("pact"))
	var out := []
	while out.size() < GIFTS and not pool.is_empty():
		var u: Dictionary = pool[rng.randi() % pool.size()]
		out.append(str(u.id))
		pool.erase(u)
	return out


static func best(cfg: ConfigFile, k := "") -> int:
	return int(cfg.get_value(SECTION, "best_" + (k if k != "" else key()), 0))


static func tries(cfg: ConfigFile, k := "") -> int:
	return int(cfg.get_value(SECTION, "tries_" + (k if k != "" else key()), 0))


static func cleared(cfg: ConfigFile, k := "") -> bool:
	return bool(cfg.get_value(SECTION, "cleared_" + (k if k != "" else key()), false))


static func add_try(cfg: ConfigFile, k: String) -> void:
	cfg.set_value(SECTION, "tries_" + k, tries(cfg, k) + 1)


## Saves `score` if it's the week's best. Returns the best from before.
static func record(cfg: ConfigFile, k: String, score: int) -> int:
	var before := best(cfg, k)
	if score > before:
		cfg.set_value(SECTION, "best_" + k, score)
	_forget_old(cfg, k)
	return before


## The first clear of week `k`: true once (it pays a Bone Drop).
static func first_clear(cfg: ConfigFile, k: String) -> bool:
	if cleared(cfg, k):
		return false
	cfg.set_value(SECTION, "cleared_" + k, true)
	return true


## Keeps the save small: only this week's and last week's keys stay.
static func _forget_old(cfg: ConfigFile, k: String) -> void:
	if not cfg.has_section(SECTION):
		return
	var keep := [k, Time.get_date_string_from_unix_time(Curses._unix(k) - 7 * 86400)]
	for name: String in cfg.get_section_keys(SECTION):
		var parts := name.split("_", true, 1)
		if parts.size() == 2 and not parts[1] in keep:
			cfg.erase_section_key(SECTION, name)


## "3 days 4 h left" until the next Weekly Crypt.
static func time_left() -> String:
	var days := 6 - Curses.weekday()
	var h := Curses.seconds_left() / 3600
	if days > 0:
		return "%d day%s %d h left" % [days, "" if days == 1 else "s", h]
	return "%d h %d min left" % [h, (Curses.seconds_left() % 3600) / 60]


## The Modes card's line: the week's hero and place, and your best.
static func card_line(cfg: ConfigFile) -> String:
	var b := best(cfg)
	var mine := "Your best: %s" % Hud.thousands(b) if b > 0 else "Same for everyone"
	return "%s in the %s.\n%s · %s" % [str(Heroes.get_hero(hero()).title), place_name(), mine, time_left()]
