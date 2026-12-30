class_name Today
## Version 311 (player panel fix 3, short sessions, part 3): TODAY'S GOALS. Three small goals
## a day, picked from GOALS for the day (the same for everyone, as the Daily Crypt is), each
## worth GOAL_COINS coins when it's done, and the three together open the Today Chest
## (CHEST_COINS coins and a Bone Drop). They change when the Daily Crypt does.
##
## Why: the player panel's casual player had nothing to do in a five-minute visit, and nothing
## said "come back tomorrow". Goals any run can finish (Quick Play too) give a short visit a
## reason and a finish line.
##
## Progress is counted in `pending` as it happens (Game calls add / best) and is saved with the
## run's other numbers at the end screens (Game._bank_today), like the Bone Road's bones.

const SECTION := "today"
const GOAL_COINS := 100
const CHEST_COINS := 250
const COUNT := 3

## Each goal: what it counts, the amounts by difficulty (easy, middle, hard) and its words.
## "best" goals keep the day's best instead of a total.
const GOALS := [
	{"id": "kills", "need": [50, 90, 140], "text": "Destroy %d skeletons"},
	{"id": "elites", "need": [2, 3, 5], "text": "Destroy %d elite skeletons"},
	{"id": "specials", "need": [6, 10, 16], "text": "Use your special %d times"},
	{"id": "rooms", "need": [5, 8, 12], "text": "Clear %d rooms"},
	{"id": "bosses", "need": [1, 2, 3], "text": "Beat %d bosses", "one": "Beat a boss"},
	{"id": "chain", "need": [15, 20, 25], "best": true, "text": "Reach a x%s Bone Chain"},
	{"id": "coins", "need": [150, 300, 500], "text": "Pick up %d coins in runs"},
	# Bug-fix pass (Dec 1): two goals that ask for skill, not just more of the same grind.
	{"id": "perfect", "need": [4, 8, 14], "text": "Make %d PERFECT dashes", "one": "Make a PERFECT dash"},
	{"id": "untouched", "need": [1, 2, 4], "text": "Clear %d rooms without a hit", "one": "Clear a room without a hit"},
	# Round-6 fix 6 ("reasons to come back": the goals sent every run down the same road). One
	# of the day's three is a MODE goal (below), pointing at a mode the player has open, a
	# different one each day; its card has a GO button that opens that mode.
	{"id": "quick", "need": [1, 2, 3], "mode": true, "text": "Win %d Quick Plays", "one": "Win a Quick Play"},
	{"id": "daily", "need": [2, 3, 5], "mode": true, "text": "Clear %d rooms in the Daily Crypt"},
	{"id": "race", "need": [1, 2, 3], "mode": true, "text": "Finish %d Crypt Races", "one": "Finish a Crypt Race"},
	{"id": "event", "need": [3, 5, 8], "mode": true, "text": "Clear %d rooms in %s"},
]

## Counted since the last save (Game banks them at the end screens and the title).
static var pending := {}
## The best Bone Chain this run (x10, so x2.5 is 25), for the "chain" goal.
static var best_chain := 0


static func add(id: String, n := 1) -> void:
	if n > 0:
		pending[id] = int(pending.get(id, 0)) + n


static func best(id: String, v: int) -> void:
	if v > int(pending.get(id, 0)):
		pending[id] = v


static func def(id: String) -> Dictionary:
	for g: Dictionary in GOALS:
		if g.id == id:
			return g
	return {}


## Today's three goals: [{id, need, text}], one easy, one middle and one hard, three different
## kinds. Picked once a day (from the day's own seed) and kept in the save. Quick Play goals
## only once Quick Play is open.
static func goals(cfg: ConfigFile, day := "") -> Array:
	if day == "":
		day = Curses.today()
	if str(cfg.get_value(SECTION, "day", "")) != day:
		_new_day(cfg, day)
	var out := []
	for g: Dictionary in cfg.get_value(SECTION, "goals", []):
		out.append({"id": g.id, "need": int(g.need), "text": text_of(g.id, int(g.need))})   # (words from this version)
	return out


static func _new_day(cfg: ConfigFile, day: String) -> void:
	_keep_unopened(cfg)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("today" + day)
	var pool := GOALS.filter(func(g: Dictionary) -> bool: return not g.get("mode", false))
	# Round-6 fix 6: one goal a day points at a mode that is open to this player, the modes
	# taking turns by day; it takes the easy, middle or hard slot by the day's seed.
	var modes := GOALS.filter(func(g: Dictionary) -> bool: return g.get("mode", false) and mode_open(str(g.id), cfg))
	var mode_tier := rng.randi() % COUNT if not modes.is_empty() else -1
	var out := []
	for tier in COUNT:
		var g: Dictionary
		if tier == mode_tier:
			g = modes[posmod(Curses.day_number(day), modes.size())]
		else:
			g = pool[rng.randi() % pool.size()]
			pool.erase(g)
		var need := int(g.need[tier])
		out.append({"id": g.id, "need": need, "text": text_of(g.id, need)})
	cfg.set_value(SECTION, "day", day)
	cfg.set_value(SECTION, "goals", out)
	cfg.set_value(SECTION, "have", {})
	cfg.set_value(SECTION, "paid", [])
	cfg.set_value(SECTION, "chest", false)


## Hard-pass fix 2 ("never take what a player earned"): the reset used to wipe a finished
## Today Chest that wasn't opened. Now it is opened for the player: its Bone Drop goes into
## the same save at once, and its coins wait in "kept" until that save is written
## (Game.write_save calls settle_kept), so a copy of the save that is only read, never
## written, can't pay twice.
static var _kept_days: Array[String] = []   # old days whose coins this session already paid


static func _keep_unopened(cfg: ConfigFile) -> void:
	var old := str(cfg.get_value(SECTION, "day", ""))
	if old == "" or bool(cfg.get_value(SECTION, "chest", false)):
		return
	var list: Array = cfg.get_value(SECTION, "goals", [])
	var h: Dictionary = cfg.get_value(SECTION, "have", {})
	if list.size() < COUNT:
		return
	for g: Dictionary in list:
		if int(h.get(str(g.id), 0)) < int(g.need):
			return
	var paid := _kept_days.has(old)   # (a stale copy of a save already written: no second pay)
	cfg.set_value(SECTION, "kept", {"day": old, "coins": CHEST_COINS, "paid": paid})
	if not paid:
		Drops.add(cfg)
	print("[today] the %s chest wasn't opened: kept for the player (+%d coins, +1 Bone Drop)" % [old, CHEST_COINS])


## Pays the kept chest's coins into `cfg` and Game.coins, once (from Game.write_save).
static func settle_kept(cfg: ConfigFile) -> void:
	var k: Dictionary = cfg.get_value(SECTION, "kept", {})
	if k.is_empty() or bool(k.get("paid", false)):
		return
	k = k.duplicate()
	k.paid = true
	cfg.set_value(SECTION, "kept", k)
	var n := int(k.get("coins", 0))
	if not _kept_days.has(str(k.day)):
		_kept_days.append(str(k.day))
		cfg.set_value("stats", "coins", int(cfg.get_value("stats", "coins", 0)) + n)
		Game.coins += n
		if Game.hud:
			Game.hud.set_coins(Game.coins)


## "Kept from yesterday's chest: +250 coins + a Bone Drop", while the chest kept at the last
## reset is yesterday's ("" otherwise).
static func kept_line(cfg: ConfigFile) -> String:
	var k: Dictionary = cfg.get_value(SECTION, "kept", {})
	if k.is_empty() or str(k.get("day", "")) != Curses.today(-1):
		return ""
	return "Kept from yesterday's chest: +%d coins + a Bone Drop" % int(k.get("coins", CHEST_COINS))


static func text_of(id: String, need: int) -> String:
	var g := def(id)
	if g.get("best", false):
		return str(g.text) % str(snappedf(need / 10.0, 0.1))
	if id == "event":
		var e := Events.current()
		var le := LightEvents.current()
		var nm := str(e.name).capitalize() if not e.is_empty() else (LightEvents.title(le) if not le.is_empty() else "the event")
		return str(g.text) % [need, nm]
	if need == 1 and g.has("one"):
		return str(g.one)
	return str(g.text) % need


## A mode goal's mode is open to this player (round-6 fix 6): Quick Play from the second run,
## the Daily Crypt once MODES opens (or with the Pass), the Crypt Race once it unlocks, the
## event's run (big or light) while an event is on and the calm first runs are past.
static func mode_open(id: String, cfg: ConfigFile) -> bool:
	if Game.first_run_pending():
		return false
	match id:
		"quick":
			return Game.quick_open(cfg)
		"daily":
			return Game.unlock_stage(cfg) >= HomeSteps.MODES or Store.owned(cfg)
		"race":
			return Race.unlocked(cfg)
		"event":   # a big event's run, or a light event's rules (light_events.gd)
			return (Events.active() or LightEvents.live()) and Game.unlock_stage(cfg) >= Game.CALM_RUNS
	return false


static func is_mode(id: String) -> bool:
	return bool(def(id).get("mode", false))


static func have(cfg: ConfigFile, id: String) -> int:
	return int((cfg.get_value(SECTION, "have", {}) as Dictionary).get(id, 0))


static func done(cfg: ConfigFile, g: Dictionary) -> bool:
	return have(cfg, g.id) >= int(g.need)


static func done_count(cfg: ConfigFile) -> int:
	var n := 0
	for g: Dictionary in goals(cfg):
		if done(cfg, g):
			n += 1
	return n


## "45/90", or "x2.1/x2.5" for the chain.
static func progress_text(cfg: ConfigFile, g: Dictionary) -> String:
	var h := mini(have(cfg, g.id), int(g.need))
	if def(g.id).get("best", false):
		return "x%s / x%s" % [str(snappedf(maxi(h, 10) / 10.0, 0.1)), str(snappedf(int(g.need) / 10.0, 0.1))]
	return "%d / %d" % [h, int(g.need)]


## The three goals are done and the chest not opened yet.
static func chest_ready(cfg: ConfigFile) -> bool:
	return done_count(cfg) >= COUNT and not bool(cfg.get_value(SECTION, "chest", false))


static func chest_open(cfg: ConfigFile) -> bool:
	return bool(cfg.get_value(SECTION, "chest", false))


## Moves `pending` into today's goals in `cfg` (the caller saves it). Returns the goals this
## finished, each paid GOAL_COINS (added to the save's coins by the caller).
static func bank(cfg: ConfigFile) -> Array:
	var list := goals(cfg)
	var h: Dictionary = (cfg.get_value(SECTION, "have", {}) as Dictionary).duplicate()
	for id: String in pending:
		if def(id).get("best", false):
			h[id] = maxi(int(h.get(id, 0)), int(pending[id]))
		else:
			h[id] = int(h.get(id, 0)) + int(pending[id])
	pending.clear()
	cfg.set_value(SECTION, "have", h)
	var paid: Array = (cfg.get_value(SECTION, "paid", []) as Array).duplicate()
	var finished := []
	for g: Dictionary in list:
		if int(h.get(g.id, 0)) >= int(g.need) and not paid.has(g.id):
			paid.append(g.id)
			finished.append(g)
	cfg.set_value(SECTION, "paid", paid)
	return finished


## Opens the Today Chest in `cfg` (the caller pays the coins and saves). False if it isn't ready.
static func open_chest(cfg: ConfigFile) -> bool:
	if not chest_ready(cfg):
		return false
	cfg.set_value(SECTION, "chest", true)
	Drops.add(cfg)
	return true
