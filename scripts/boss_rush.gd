class_name BossRush
extends RefCounted
## Dec 16 2026 (Jesse's pick "Boss Rush mode"): MODES > BOSS RUSH. Every place's boss back to
## back, the King first, the rest in the day's order (order()): the five of the free game, all ten with the Crypt Pass. Four
## blessings to start, one more after each boss, a little health back between fights. No
## rooms, no doors: the clock runs from the first boss to the last. Your best is the most
## bosses beaten, then the fastest time for them. The day's first full clear pays a Bone Drop.
## A side run (like Quick Play): a saved run, records and the leaderboard stay as they were.

const SECTION := "rush"
const GIFTS := 4            # blessings to start
# 80-critic review fix 2 (Dec 18): Jesse's Fold beat all ten bosses in 2:06 (13-17 s a boss,
# "no wall to master"). The bosses are as strong as floor 5's now (was 3's), with more health,
# and each boss beaten adds a little more, as the blessings pile up: about 30-45 s a boss.
# Dec 19 2026 (80-critic review bug 4): the 2:06 came from the Warden's chain doing 2.4x on
# bosses (now 1.3x). Floor 5 strength made each rush boss 5-6x fatter for the free heroes too, so
# it comes back to floor 4's, with a little less health on top.
const STRENGTH := 4         # skeletons and bosses at most as strong as floor 4's
const BOSS_HP := 1.15       # the first boss's health
const BOSS_HP_STEP := 0.06  # and more for each boss beaten before it


static func boss_hp(beaten: int) -> float:
	return BOSS_HP + BOSS_HP_STEP * beaten
const HEAL := 0.35          # health back after each boss (and at least half to start the next)
const OPEN_BOSS := 1        # opens once the floor 1 boss has been beaten in a normal run


## The last boss of a rush: floor 5 free, floor 10 with the Pass.
static func last_floor(owned: bool) -> int:
	return Game.QUICK_MAX_FLOOR if owned else Store.FREE_FLOORS


## Each floor's boss, for the order line and the between-fights tip.
const NAMES := ["Skeleton King", "Lich", "Cinder Colossus", "Sporemother", "Sand Pharaoh",
	"Tidecaller", "Crystal Tyrant", "Archivist", "Forgemaster", "Star Eater"]


## Jesse's pick (Dec 16): the King always opens; the others come in a new order each day, the
## same order for everyone that day (so best times stay fair).
static func order(owned: bool, day := "") -> Array:
	var rng := Curses.daily_rng(66, "rush-" + (day if day != "" else Curses.today()))
	var rest := range(2, last_floor(owned) + 1)
	for i in range(rest.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = rest[i]
		rest[i] = rest[j]
		rest[j] = t
	return [1] + rest


static func boss_name(floor_num: int) -> String:
	return str(NAMES[clampi(floor_num, 1, NAMES.size()) - 1])


## "Today: King, Pharaoh, Lich, ..." (the first few).
static func order_line(owned: bool) -> String:
	var o := order(owned)
	var names := o.slice(0, 3).map(func(f): return boss_name(f).get_slice(" ", boss_name(f).get_slice_count(" ") - 1))
	return "Today: " + ", ".join(names) + ("..." if o.size() > 3 else "")


static func _key(owned: bool) -> String:
	return "pass" if owned else "free"


## Most bosses beaten in one rush (of this length).
static func best_count(cfg: ConfigFile, owned: bool) -> int:
	return int(cfg.get_value(SECTION, "count_" + _key(owned), 0))


## Fastest time for the best count, in seconds (0 = none yet).
static func best_time(cfg: ConfigFile, owned: bool) -> float:
	return float(cfg.get_value(SECTION, "time_" + _key(owned), 0.0))


static func tries(cfg: ConfigFile) -> int:
	return int(cfg.get_value(SECTION, "tries", 0))


static func add_try(cfg: ConfigFile) -> void:
	cfg.set_value(SECTION, "tries", tries(cfg) + 1)


## Saves a rush that beat `count` bosses in `secs`. True if it's a new best (more bosses, or
## the same number faster).
static func record(cfg: ConfigFile, owned: bool, count: int, secs: float) -> bool:
	if count <= 0:
		return false
	var bc := best_count(cfg, owned)
	var bt := best_time(cfg, owned)
	if count > bc or (count == bc and (bt <= 0.0 or secs < bt)):
		cfg.set_value(SECTION, "count_" + _key(owned), count)
		cfg.set_value(SECTION, "time_" + _key(owned), snappedf(secs, 0.1))
		return true
	return false


## The day's first full clear: true once a day (it pays a Bone Drop).
static func first_clear_today(cfg: ConfigFile) -> bool:
	var day := Curses.today()
	if str(cfg.get_value(SECTION, "cleared_day", "")) == day:
		return false
	cfg.set_value(SECTION, "cleared_day", day)
	return true


static func clock(secs: float) -> String:
	var s := roundi(secs)
	return "%d:%02d" % [s / 60, s % 60]


## "Best: 5 of 5 in 4:12" / "Best: 3 of 5".
static func best_text(cfg: ConfigFile, owned: bool) -> String:
	var bc := best_count(cfg, owned)
	if bc <= 0:
		return ""
	var n := last_floor(owned)
	return "Best: %d of %d in %s" % [bc, n, clock(best_time(cfg, owned))]


## Dec 25 2026 (Jesse's own report: a Boss Rush was left after seven bosses, and all of it was gone,
## the best included): a rush the phone closed, as Game._save_rush left it, or {} if there is none
## that can go on (one of ten bosses can't once the Crypt Pass is gone).
static func saved(owned: bool) -> Dictionary:
	var s := RunSave.read(RunSave.RUSH_PATH)
	var o: Array = s.get("order", [])
	if o.size() != last_floor(owned) or int(s.get("beaten", 0)) <= 0 or int(s.beaten) >= o.size():
		return {}
	return s


## "Boss 8 of 10, 3:12 on the clock"
static func saved_line(s: Dictionary) -> String:
	return "Boss %d of %d, %s on the clock" % [int(s.beaten) + 1, (s.order as Array).size(), clock(float(s.time))]


## The Modes card's line.
static func card_line(cfg: ConfigFile, owned: bool) -> String:
	var n := last_floor(owned)
	var s := saved(owned)
	if not s.is_empty():
		return "Goes on. Next: the %s.\n%s." % [boss_name(int(s.order[int(s.beaten)])), saved_line(s)]
	var best := best_text(cfg, owned)
	return "%s\n%s" % [order_line(owned), best if best != "" else "All %d bosses, a new order every day." % n]
