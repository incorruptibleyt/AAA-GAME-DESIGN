class_name RunSave
## Saves the run in progress at the start of every room, so a phone call, or Android closing
## the game in the background, doesn't lose it. CONTINUE on the title screen picks the run up
## again at the start of that room (so closing the game can't undo a death, only replay the
## room). Dying, quitting or reaching the end of a run deletes the save.
##
## It lives in its own file, next to save.cfg.

const PATH := "user://run.cfg"
const VERSION := 1
## Dec 25 2026: a Boss Rush has a file of its own, so it never costs the player their saved run
## (Game._save_rush; MODES > BOSS RUSH goes on with it).
const RUSH_PATH := "user://rush.cfg"

## The hero's numbers that the Armory and blessings change during a run.
const HERO_PROPS := ["max_health", "health", "move_speed", "damage", "shots_per_second", "bolt_speed",
	"front_bolts", "diagonal_bolts", "rear_bolts", "pierce", "crit_chance", "burn_dps", "heal_on_kill",
	"harvest_heal", "bolt_size", "bolt_push", "splash", "armor", "second_wind", "frost", "frost_time",
	"perks", "special_charge", "magnet", "coin_bonus", "ward_max", "dash_cooldown_time", "relic"]


## The saved run, or {} if there isn't one (or it's from an older version of the game).
static func read(path := PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK or int(cfg.get_value("run", "version", 0)) != VERSION:
		return {}
	var data = cfg.get_value("run", "data", {})
	return data if data is Dictionary else {}


static func write(data: Dictionary, path := PATH) -> void:
	if Game.bench:
		return   # the SPEED TEST leaves a saved run alone
	var cfg := ConfigFile.new()
	cfg.set_value("run", "version", VERSION)
	cfg.set_value("run", "data", data)
	# Written beside it and then swapped in (like save.cfg), so a crash or a flat battery
	# mid-write can't leave half a file, which would lose the run and any coins held for it.
	var tmp := path + ".tmp"
	if cfg.save(tmp) != OK:
		push_error("couldn't write " + tmp)
		return
	DirAccess.rename_absolute(tmp, path)


static func clear(path := PATH) -> void:
	if Game.bench:
		return
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Coins are saved as soon as they're picked up. Remembering how many this run had when they
## were last saved tells us which ones came from the room that CONTINUE replays.
static func bank(run_coins: int) -> void:
	var data := read()
	if data.is_empty():
		return
	data.banked = run_coins
	write(data)


## Called as the game starts. Coins from the room that CONTINUE will replay drop again
## when it's replayed, so they're held back now (they can't be spent and then earned a
## second time). Returns the coins the player has to spend; `held()` gives the rest back
## if the saved run is given up.
static func hold_replayed(coins: int) -> int:
	var data := read()
	if data.is_empty():
		return coins
	var take := mini(coins, int(data.get("banked", data.run_coins)) - int(data.run_coins))
	if take <= 0:
		return coins
	# Hard-pass fix 2: set, not added. They are the same room's coins each launch (picked up
	# again in the replay, then held again), so adding made every relaunch one more copy.
	data.held = maxi(int(data.get("held", 0)), take)
	data.banked = data.run_coins
	write(data)
	return coins - take


static func held() -> int:
	return int(read().get("held", 0))


## Hard-pass fix 2: the coins to give back when the saved run ends without its room being
## played through (quit, a fall, its event over): the held ones, less any picked up again in
## the replay so far (`run_coins_now`, the run's coins; -1 at the title, where none were).
static func give_back(run_coins_now := -1) -> int:
	var data := read()
	var h := int(data.get("held", 0))
	if h <= 0:
		return 0
	var again := 0 if run_coins_now < 0 else maxi(0, run_coins_now - int(data.get("run_coins", 0)))
	return maxi(0, h - again)


static func hero_state(h: Hero) -> Dictionary:
	var out := {}
	for p in HERO_PROPS:
		var v = h.get(p)
		out[p] = v.duplicate() if v is Dictionary else v
	# Version 219 review (Phase 0): the deep cards' base stats (upgrades.gd _deep_base), so
	# CONTINUE doesn't take the boosted numbers as a new base.
	var deep := {}
	for k in h.get_meta_list():
		if str(k).begins_with("deep_base_"):
			deep[str(k)] = float(h.get_meta(k))
	out["deep_base"] = deep
	return out


static func apply_hero(h: Hero, state: Dictionary) -> void:
	for p in HERO_PROPS:
		if state.has(p):
			var v = state[p]
			h.set(p, v.duplicate() if v is Dictionary else v)
	var deep = state.get("deep_base", {})
	if deep is Dictionary:
		for k in deep:
			h.set_meta(StringName(k), float(deep[k]))
	h.health = minf(h.health, h.max_health)
