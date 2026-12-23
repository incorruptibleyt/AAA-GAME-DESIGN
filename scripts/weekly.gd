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
## Dec 23 2026 (Jesse: "do everything numbered on both lists"; the critics' "Weekly = Quick"):
## each week has a rule of its own that changes how the fight is played (RULES, never the
## Daily's curses), and a clear earns a mug for the Bone Tavern's bar: tin, silver or gold.

const SECTION := "weekly"
const FIRST_WEEK := "2026-12-13"   # Weekly Crypt #1 (a Sunday)
const HEROES := ["knight", "rogue", "barbarian", "mage"]   # the free four (no Pass hero)
const ROOMS := [1, 1, 1]   # one easy, one medium, one hard room, then the place's boss
const GIFTS := 3           # blessings everyone starts with (the same three)

## The rule of the week, in turn (six weeks before one comes back). `name` fits a room sign,
## `text` is one line under 44 letters, `card` a shorter one for its MODES card, `silver` and `gold` are the scores for those mugs.
const RULES := [
	{"id": "giants", "name": "ELITES ONLY", "text": "Every skeleton is an elite, but fewer come.", "card": "fewer foes, all of them elites.", "silver": 4200, "gold": 5400},
	{"id": "powder", "name": "POWDER KEGS", "text": "The fallen blow up. Blasts hit them too!", "card": "the fallen blow up.", "silver": 3500, "gold": 4600},
	{"id": "dark", "name": "LIGHTS OUT", "text": "You see only what your lantern reaches.", "card": "only your lantern shines.", "silver": 3500, "gold": 4600},
	{"id": "storm", "name": "STAR STORM", "text": "Three kills fill your star button.", "card": "3 kills fill your star button.", "silver": 3500, "gold": 4600},
	{"id": "glass", "name": "GLASS HERO", "text": "You hit three times as hard and break easily.", "card": "you hit hard and break easily.", "silver": 3400, "gold": 4500},
	{"id": "twin", "name": "TWO BOSSES", "text": "Two bosses wait at the end, not one.", "card": "both wait at the end.", "silver": 4800, "gold": 6000},
]
const PAR := 240.0            # a clear earns PER_SECOND points for each second under this
const PER_SECOND := 10.0
const CLEAN := 250            # and this for each room (the boss's too) won without a hit
const POWDER_R := 2.1         # POWDER KEGS: the blast's reach, metres
const POWDER_WARN := 0.6
const POWDER_FOE := 0.5       # its share of a skeleton's full health
const POWDER_HERO := 9.0
const STORM_CHARGE := 0.34    # STAR STORM: a kill's share of the star button
const GLASS_DAMAGE := 3.0
const GLASS_HEALTH := 0.4
const MUG_PIC := "res://art/ui/mug_%d.png"
const MUGS := ["", "TIN MUG", "SILVER MUG", "GOLD MUG"]
const MUG_COLS := [Color.WHITE, Color(0.72, 0.66, 0.6), Color(0.86, 0.92, 1.0), Color(1.0, 0.8, 0.3)]
const MUG_SECTION := "weekly_mugs"
## Lab hook (autoplay's weekrule=ID): this rule whatever the week.
static var rule_test := ""
static var key_test := ""      # and this week (autoplay's week=2026-12-27)


## The week's Sunday ("2026-12-13"): the week's name in the save and its seed.
static func key(date := "") -> String:
	if key_test != "" and date == "":
		return key_test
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


## The week's rule (a row of RULES).
static func rule(k := "") -> Dictionary:
	if rule_test != "":
		for r: Dictionary in RULES:
			if r.id == rule_test:
				return r
	return RULES[(number(k) - 1) % RULES.size()]


static func speed_bonus(seconds: float) -> int:
	return maxi(0, roundi((PAR - seconds) * PER_SECOND))


## The mug a cleared run with this score earns: 1 tin, 2 silver, 3 gold (0 for a fall).
static func mug_for(score: int, won: bool, k := "") -> int:
	if not won:
		return 0
	var r := rule(k)
	return 3 if score >= int(r.gold) else (2 if score >= int(r.silver) else 1)


static func mug(cfg: ConfigFile, k := "") -> int:
	return int(cfg.get_value(MUG_SECTION, k if k != "" else key(), 0))


## Keeps the week's best mug. True when this one is better than the last.
static func give_mug(cfg: ConfigFile, k: String, tier: int) -> bool:
	if tier <= mug(cfg, k):
		return false
	cfg.set_value(MUG_SECTION, k, tier)
	cfg.set_value(BoneTavern.SECTION, "new_mug", tier)
	return true


## The mug won since the tavern was last seen (0 none), and it is seen now.
static func take_new_mug(cfg: ConfigFile) -> int:
	var t := clampi(int(cfg.get_value(BoneTavern.SECTION, "new_mug", 0)), 0, 3)
	if t > 0:
		cfg.set_value(BoneTavern.SECTION, "new_mug", 0)
	return t


## Every mug earned, newest week first: [[week, tier], ...].
static func mugs(cfg: ConfigFile) -> Array:
	var out := []
	if cfg.has_section(MUG_SECTION):
		for k: String in cfg.get_section_keys(MUG_SECTION):
			var t := clampi(int(cfg.get_value(MUG_SECTION, k, 0)), 0, 3)
			if t > 0:
				out.append([k, t])
	out.sort_custom(func(a: Array, b: Array) -> bool: return str(a[0]) > str(b[0]))
	return out


## POWDER KEGS: a fallen skeleton's spot warns, then blows: the skeletons near it are hurt
## badly (and blow up in turn), the hero a little.
static func powder(at: Vector3) -> void:
	Telegraph.circle(at, POWDER_R, POWDER_WARN, func(): _powder_blow(at), 0.25)


static func _powder_blow(at: Vector3) -> void:
	Fx.magic(at + Vector3.UP * 0.5, Color(1.0, 0.6, 0.2), 18)
	Fx.shockwave(at, Color(1.0, 0.55, 0.18), POWDER_R)
	Sfx.play("boom", 0.5)
	Game.shake(0.12)
	if Game.state != Game.State.PLAYING:
		return
	for a: Actor in Actor.all.duplicate():
		if a.dead or not a.can_be_hit():
			continue
		var d := a.global_position - at
		d.y = 0.0
		if d.length() > POWDER_R + a.radius * 0.5:
			continue
		if a == Game.hero:
			Game.hit_source = "Powder keg"
			a.take_damage(POWDER_HERO, d, 6.0)
		elif a.team == Actor.Team.UNDEAD:
			var big: bool = a is Enemy and (a as Enemy).is_boss
			a.take_damage(a.max_health * (0.03 if big else POWDER_FOE), d, 4.0)


## What the next mug takes: "Silver mug at 3,000", or "" with the gold one won.
static func next_mug(have: int, k := "") -> String:
	var r := rule(k)
	match have:
		0: return "Clear it for a tin mug"
		1: return "Silver mug at %s" % Hud.thousands(int(r.silver))
		2: return "Gold mug at %s" % Hud.thousands(int(r.gold))
	return ""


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


## The Modes card's line: the week's rule, then the hero, what to beat and the days left.
static func card_line(cfg: ConfigFile) -> String:
	var r := rule()
	var have := mug(cfg)
	var goal := next_mug(have) if have < 3 else "Your best: %s" % Hud.thousands(best(cfg))
	var days := 6 - Curses.weekday()
	var left := "%d day%s left" % [days, "" if days == 1 else "s"] if days > 0 else "%d h left" % (Curses.seconds_left() / 3600)
	return "%s: %s\n%s · %s · %s" % [str(r.name), str(r.card), str(Heroes.get_hero(hero()).title), goal, left]
