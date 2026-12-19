class_name Armory
## Permanent upgrades bought with coins on the title screen. They stay between runs.
## Later levels cost more (Oct 30 balance pass: the whole Armory was 1,590 coins, about one
## good run; it's now 2,425, with coins dropping at 60%).
## To add one: copy an entry in LIST, then say what it does in `apply_to_hero` (or where
## the game checks it).
##
## The Vault sells new blessings (the "vault" ones in upgrades.gd): bought once, they can
## turn up in the blessing picks of every run after.

const LIST := [
	{"id": "vigor", "title": "Vigor", "text": "+{0} max health", "n": [10], "max": 5, "costs": [15, 40, 80, 130, 200]},
	{"id": "might", "title": "Might", "text": "+{0}% damage", "n": [8], "max": 5, "costs": [15, 40, 80, 130, 200]},
	{"id": "haste", "title": "Haste", "text": "+{0}% attack speed", "n": [6], "max": 5, "costs": [20, 50, 90, 140, 210]},
	{"id": "swift", "title": "Fleet Foot", "text": "+{0}% move speed", "n": [5], "max": 3, "costs": [20, 60, 120]},
	{"id": "luck", "title": "Lucky Bones", "text": "Hearts drop more often", "max": 3, "costs": [25, 70, 140]},
	{"id": "blessed", "title": "Blessed Start", "text": "Begin each run with a blessing", "max": 1, "costs": [250]},
	{"id": "second_wind", "title": "Second Wind", "text": "Once per run, survive a killing blow", "max": 1, "costs": [300]},
	# Dec 19 2026 (80-critic review, fix 3 "a long chase": "the whole Armory is 2,425 coins,
	# done in two hours, then nothing to buy between 1,500 and 25,000"): eight deep upgrades,
	# 500 to 30,000 coins, half of them changing how a run plays (a reroll, the dash, the
	# special, the chain). "deep" ones don't count for the Bone Drop shop (Drops.armory_full)
	# or a Legendary's free level (Drops.FREE_LEVELS).
	{"id": "gold_sense", "title": "Gold Sense", "text": "+{0}% coins", "n": [5], "max": 4, "costs": [500, 1500, 4000, 9000], "deep": true},
	{"id": "quick_dash", "title": "Quick Dash", "text": "Dash comes back {0}% sooner", "n": [8], "max": 3, "costs": [1500, 5000, 14000], "deep": true, "play": true},
	{"id": "iron_hide", "title": "Iron Hide", "text": "-{0}% damage taken", "n": [3], "max": 3, "costs": [1000, 3500, 9000], "deep": true},
	{"id": "long_chain", "title": "Long Chain", "text": "Chain waits {0} s longer", "n": [0.25], "max": 3, "costs": [2000, 8000, 30000], "deep": true, "play": true},
	{"id": "sharp_eye", "title": "Sharp Eye", "text": "+{0}% critical hit chance", "n": [3], "max": 3, "costs": [1200, 4000, 10000], "deep": true},
	{"id": "second_look", "title": "Second Look", "text": "+{0} card reroll each run", "n": [1], "max": 2, "costs": [2500, 12000], "deep": true, "play": true},
	{"id": "mender", "title": "Mender", "text": "Heal {0} when a room is clear", "n": [4], "max": 3, "costs": [2000, 6000, 15000], "deep": true},
	{"id": "ready_special", "title": "Ready Special", "text": "Special {0}% charged each room", "n": [25], "max": 2, "costs": [3000, 15000], "deep": true, "play": true},
]

const SAVE_SECTION := "armory"

const VAULT := [
	{"id": "siphon", "cost": 300},
	{"id": "frozen_ground", "cost": 400},
	{"id": "executioner", "cost": 450},
	{"id": "flashfire", "cost": 450},
	{"id": "splinters", "cost": 600},
	{"id": "overcharge", "cost": 650},
	{"id": "opening_volley", "cost": 500},   # v219 (review 4 fix 29)
	{"id": "last_stand", "cost": 550},
	{"id": "blood_rush", "cost": 600},
	{"id": "chain_echo", "cost": 800},
]
const VAULT_SECTION := "vault"


static func level(cfg: ConfigFile, id: String) -> int:
	return int(cfg.get_value(SAVE_SECTION, id, 0))


static func next_cost(cfg: ConfigFile, u: Dictionary) -> int:
	var lv := level(cfg, u.id)
	return -1 if lv >= u.max else int(u.costs[lv])


static func apply_to_hero(cfg: ConfigFile, h: Hero) -> void:
	var vigor := level(cfg, "vigor")
	h.max_health += num("vigor") * vigor
	h.health = h.max_health
	h.damage *= 1.0 + num("might") / 100.0 * level(cfg, "might")
	h.shots_per_second *= 1.0 + num("haste") / 100.0 * level(cfg, "haste")
	h.move_speed *= 1.0 + num("swift") / 100.0 * level(cfg, "swift")
	h.second_wind = level(cfg, "second_wind") > 0
	# (fix 3: the deep upgrades the hero carries; the game reads the rest, Game._armory_bonus)
	h.coin_bonus += num("gold_sense") / 100.0 * level(cfg, "gold_sense")
	h.dash_cooldown_time *= 1.0 - num("quick_dash") / 100.0 * level(cfg, "quick_dash")
	h.armor += num("iron_hide") / 100.0 * level(cfg, "iron_hide")
	h.crit_chance += num("sharp_eye") / 100.0 * level(cfg, "sharp_eye")


## What a deep upgrade adds up to now (level x its number): 0 when not bought.
static func total(cfg: ConfigFile, id: String) -> float:
	return num(id) * level(cfg, id)


## Version 675 (12-critic review of 662, fix 3): an upgrade's number lives in its "n" list,
## shown in its words as {0} and read by apply_to_hero from the same list.
static func num(id: String) -> float:
	for u: Dictionary in LIST:
		if u.id == id:
			return float((u.get("n", [0]) as Array)[0])
	return 0.0


static func words(u: Dictionary) -> String:
	return str(u.get("text", "")).format(u.get("n", []))


## (766 review fix 3) What upgrade `u` adds up to at its top level ("+50 max health").
static func total_words(u: Dictionary) -> String:
	var n: Array = u.get("n", [])
	if n.is_empty():
		return str(u.get("text", ""))
	return str(u.get("text", "")).format(n.map(func(x) -> Variant: return x * int(u.get("max", 1))))


## Upgrade `id`'s entry in LIST, or {}.
static func def(id: String) -> Dictionary:
	for u: Dictionary in LIST:
		if u.id == id:
			return u
	return {}


## What a Vault blessing costs (0 if `id` isn't one).
static func vault_cost(id: String) -> int:
	for v: Dictionary in VAULT:
		if v.id == id:
			return int(v.cost)
	return 0


static func vault_has(cfg: ConfigFile, id: String) -> bool:
	return bool(cfg.get_value(VAULT_SECTION, id, false))


## The Vault blessings bought so far.
static func vault_owned(cfg: ConfigFile) -> Array:
	return VAULT.filter(func(v): return vault_has(cfg, v.id)).map(func(v): return v.id)


static func heart_bonus(cfg: ConfigFile) -> float:
	return 0.03 * level(cfg, "luck")
