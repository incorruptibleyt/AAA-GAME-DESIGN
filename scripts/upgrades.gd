class_name Upgrades
## The blessing cards offered after each cleared room. To add one, copy an entry in LIST,
## give it a new id, and say what it changes in `apply` below.
##
## Every blessing belongs to a family (Shot, Flame, Frost, Bone) and has a rarity.
## Rarer cards turn up less often. "needs" means the card only appears once you own that
## blessing. "hero" means only that hero is offered it. "vault" means it is bought with
## coins in the Armory's Vault before it can turn up. Owning both halves of a SYNERGY
## puts its gold card in the next pick.

const FAMILIES := {
	"bolt": {"name": "Shot", "color": Color(1.0, 0.85, 0.35)},
	"flame": {"name": "Flame", "color": Color(1.0, 0.52, 0.2)},
	"frost": {"name": "Frost", "color": Color(0.55, 0.9, 1.0)},
	"bone": {"name": "Bone", "color": Color(0.88, 0.92, 0.72)},
	# The Blood Moon event's own blessings (events.gd): only offered in its runs.
	"moon": {"name": "Blood Moon", "color": Color(1.0, 0.38, 0.34)},
	# Version 246: Frostfall's own, each about its Blizzard (blizzard.gd).
	"yule": {"name": "Frostfall", "color": Color(0.5, 1.0, 0.72)},
	# Lantern Night's own, about its Dragon Dance (dragon_dance.gd) and its fireworks.
	"lantern": {"name": "Lantern", "color": Color(1.0, 0.68, 0.28)},
}

const RARITIES := {
	"common": {"name": "COMMON", "color": Color(0.62, 0.64, 0.7), "weight": 60},
	"rare": {"name": "RARE", "color": Color(0.35, 0.62, 1.0), "weight": 30},
	"epic": {"name": "EPIC", "color": Color(0.78, 0.42, 1.0), "weight": 10},
	"synergy": {"name": "SYNERGY", "color": Color(1.0, 0.78, 0.25), "weight": 0},
	"form": {"name": "FINAL FORM", "color": Color(1.0, 0.55, 0.16), "weight": 0},   # (final_forms.gd: never a card)
}

const LIST := [
	{"id": "damage", "family": "bolt", "rarity": "common", "title": "Sharpened Shots", "text": "+{0}% damage, bigger shots", "n": [20], "max": 10},
	{"id": "speed", "family": "bolt", "rarity": "common", "title": "Quick Draw", "text": "+{0}% attack speed, faster shots", "n": [15], "max": 10},
	{"id": "crit", "family": "bolt", "rarity": "common", "title": "Keen Eye", "text": "+{0}% chance of a critical hit", "n": [15], "max": 3},
	{"id": "multishot", "family": "bolt", "rarity": "rare", "title": "Twin Shots", "text": "+{0} shot ahead, +{1}% damage", "n": [1, 40], "max": 3},
	{"id": "rear", "family": "bolt", "rarity": "rare", "title": "Eyes in the Back", "text": "+{0} shot behind you", "n": [1], "max": 1},
	{"id": "pierce", "family": "bolt", "rarity": "rare", "title": "Piercing Shot", "text": "Shots go through {0} more enemy", "n": [1], "max": 2},
	{"id": "diagonal", "family": "bolt", "rarity": "epic", "title": "Fan of Shots", "text": "+{0} shots out at an angle", "n": [2], "max": 2},
	{"id": "fire", "family": "flame", "rarity": "rare", "title": "Fire Shots", "text": "Hits set enemies on fire", "max": 2},
	# Version 307 (player panel fix 2): Kindling, Frostbite and Deep Freeze were number cards
	# (fire twice as hot, chill twice as long, +30% damage); now each changes what happens.
	{"id": "kindling", "family": "flame", "rarity": "common", "title": "Kindling", "text": "Burning enemies leave fire behind", "max": 1, "needs": "fire"},
	{"id": "pyre", "family": "flame", "rarity": "epic", "title": "Pyre", "text": "Burning enemies explode on death", "max": 1, "needs": "fire"},
	{"id": "frost", "family": "frost", "rarity": "rare", "title": "Frost Shots", "text": "Hits chill enemies, slowing them", "max": 1},
	{"id": "frostbite", "family": "frost", "rarity": "common", "title": "Frostbite", "text": "{0} hits freeze a chilled enemy", "n": [3], "max": 1, "needs": "frost"},
	{"id": "deepfreeze", "family": "frost", "rarity": "rare", "title": "Deep Freeze", "text": "Chilled enemies below {0}% shatter", "n": [20], "max": 1, "needs": "frost"},
	{"id": "vitality", "family": "bone", "rarity": "common", "title": "Vitality", "text": "+{0} max health and heal {0}", "n": [30], "max": 12},
	{"id": "boots", "family": "bone", "rarity": "common", "title": "Swift Boots", "text": "+{0}% move speed, dash back sooner", "n": [12], "max": 3},
	{"id": "magnet", "family": "bone", "rarity": "common", "title": "Treasure Magnet", "text": "Hearts fly to you, heal {0}% more", "n": [30], "max": 1},
	{"id": "greed", "family": "bone", "rarity": "common", "title": "Golden Touch", "text": "+{0}% coins from skeletons", "n": [30], "max": 2},
	{"id": "harvest", "family": "bone", "rarity": "rare", "title": "Bone Harvest", "text": "Chain x{0}+ kills heal {1}% (max {2}% a room)", "n": [2, 1, 4], "max": 3},
	{"id": "ward", "family": "bone", "rarity": "rare", "title": "Bone Ward", "text": "Block the first hit in every room", "max": 2},
	{"id": "links", "family": "bone", "rarity": "rare", "title": "Long Links", "text": "Your Chain lasts {0} second longer", "n": [1], "max": 1},
	{"id": "marrow", "family": "bone", "rarity": "epic", "title": "Marrow", "text": "Chain to x{0}, shots go through {1} more", "n": [4, 1], "max": 1},
	# Version 307 (player panel fix 2): six cards that change how a run plays, for every hero
	# but Bouncing Shots ("heroes": only those heroes are offered it; the Knight's sword and
	# the Barbarian's axes, which already come back off walls, have no use for it, and
	# hard-pass fix 2: nor the Warden, whose lash never flies to a wall).
	{"id": "bounce", "heroes": ["rogue", "mage"], "family": "bolt", "rarity": "rare", "title": "Bouncing Shots", "text": "Shots bounce off walls once", "max": 1},
	{"id": "spark", "family": "bolt", "rarity": "rare", "title": "Static Shots", "text": "Hits spark to the nearest enemy", "max": 2},
	{"id": "orbit", "family": "bone", "rarity": "rare", "title": "Spinning Bones", "text": "Two bone blades circle you", "max": 2},
	{"id": "blaze_dash", "family": "flame", "rarity": "rare", "title": "Blazing Dash", "text": "Your dash leaves a trail of fire", "max": 1},
	{"id": "phantom", "family": "bone", "rarity": "rare", "title": "Phantom Dash", "text": "Your dash cuts enemies", "max": 1},
	{"id": "cold_snap", "family": "frost", "rarity": "rare", "title": "Cold Snap", "text": "Your special freezes enemies nearby", "max": 1},
	# Round-2 review fix 5 ("blessings that feed the chain and the dash"): the dash feeds the
	# Chain, and the Chain feeds the dash (Game.perfect_dodge, Game.on_enemy_killed).
	{"id": "chain_step", "family": "bone", "rarity": "rare", "title": "Chain Step", "text": "Perfect dashes give +{0} more Chain", "n": [0.5], "max": 2},
	{"id": "hot_links", "family": "bolt", "rarity": "rare", "title": "Hot Links", "text": "Kills at Chain x{0}+ cut dash wait {1}%", "n": [2, 40], "max": 1},
	# Hero blessings: only the named hero is offered these. Version 239 (whole-game review fix
	# 8): two of each hero's three were plain number bumps (Nimble, Backstab, Bulwark, Broad
	# Swing, Bloodlust, Heavy Axes, Volatile Orbs, Arcane Flow). Now each one changes how that
	# hero's own attack works (see hero.gd and projectile.gd).
	{"id": "shadowstep", "hero": "rogue", "family": "bone", "rarity": "rare", "title": "Shadow Step", "text": "Dash leaves a knife-throwing shadow", "max": 1},
	{"id": "ricochet", "hero": "rogue", "family": "bolt", "rarity": "rare", "title": "Ricochet", "text": "Your shots hop on to {0} more enemy", "n": [1], "max": 2},
	{"id": "quiver", "hero": "rogue", "family": "bolt", "rarity": "epic", "title": "Shadow Quiver", "text": "Volley knives fly back and cut", "max": 1},
	{"id": "riposte", "hero": "knight", "family": "bone", "rarity": "rare", "title": "Riposte", "text": "Blocking throws a sword wave", "max": 1},
	{"id": "cutting_wind", "hero": "knight", "family": "bolt", "rarity": "common", "title": "Cutting Wind", "text": "Each swing throws a wide wave too", "max": 1},
	{"id": "aftershock", "hero": "knight", "family": "bone", "rarity": "epic", "title": "Aftershock", "text": "Shield Slam hits twice, wider", "max": 1},
	{"id": "thunder_catch", "hero": "barbarian", "family": "bone", "rarity": "rare", "title": "Thunder Catch", "text": "Catching an axe slams the ground", "max": 1},
	{"id": "buzzsaw", "hero": "barbarian", "family": "bolt", "rarity": "common", "title": "Buzzsaw", "text": "Axes spin far out, then return", "max": 1},
	{"id": "whirl", "hero": "barbarian", "family": "bolt", "rarity": "epic", "title": "Endless Whirl", "text": "Longer Whirlwind pulls enemies in", "max": 1},
	{"id": "burning_ground", "hero": "mage", "family": "flame", "rarity": "rare", "title": "Burning Ground", "text": "Charged orbs leave a pool of fire", "max": 1},
	{"id": "frost_orbit", "hero": "mage", "family": "frost", "rarity": "common", "title": "Frost Orbit", "text": "Ice orbs circle you as you move", "max": 1},
	{"id": "meteors", "hero": "mage", "family": "flame", "rarity": "epic", "title": "Meteor Storm", "text": "Meteors leave burning craters", "max": 1},
	# Version 729: the Chain Warden's (hero.gd _lash, _chain_slam).
	{"id": "iron_grip", "hero": "warden", "family": "bone", "rarity": "rare", "title": "Iron Grip", "text": "Foes your chain drags stand dazed", "max": 1},
	{"id": "flail", "hero": "warden", "family": "bolt", "rarity": "common", "title": "Flail", "text": "Every third lash sweeps round you", "max": 1},
	{"id": "cage", "hero": "warden", "family": "bone", "rarity": "epic", "title": "Iron Cage", "text": "Chain Slam chains the heap in place", "max": 1},
	# Event blessings: only offered in that event's runs and hunts ("event" is its id). The
	# Blood Moon's (version 134):
	{"id": "bloodpact", "event": "blood_moon", "family": "moon", "rarity": "rare", "title": "Blood Pact", "text": "+{0}% damage, -{1}% max health", "n": [30, 15], "max": 1},
	{"id": "moonstep", "event": "blood_moon", "family": "moon", "rarity": "common", "title": "Moonlit Step", "text": "Dash ready {0}% sooner, +{1}% speed", "n": [25, 8], "max": 2},
	{"id": "shardhunter", "event": "blood_moon", "family": "moon", "rarity": "rare", "title": "Shard Hunter", "text": "Moon Surge kills drop {0} more shards", "n": [2], "max": 1},
	{"id": "eclipse_heart", "event": "blood_moon", "family": "moon", "rarity": "epic", "title": "Eclipse Heart", "text": "Moon Surge: +{0}% damage, kills heal", "n": [25], "max": 1},
	# Frostfall's (version 246; its runs used to be offered the Moon Surge ones):
	{"id": "hearth", "event": "frostfall", "family": "yule", "rarity": "common", "title": "Hearthkeeper", "text": "Bigger fires that heal you", "max": 1},
	{"id": "furs", "event": "frostfall", "family": "yule", "rarity": "common", "title": "Thick Furs", "text": "The cold builds {0}% slower", "n": [40], "max": 2},
	{"id": "gifthunter", "event": "frostfall", "family": "yule", "rarity": "rare", "title": "Gift Hunter", "text": "Gift thieves never get away", "max": 1},
	{"id": "winters_heart", "event": "frostfall", "family": "yule", "rarity": "epic", "title": "Winter's Heart", "text": "Blizzards chill enemies, not you", "max": 1},
	# Lantern Night's:
	{"id": "lead_dance", "event": "lantern", "family": "lantern", "rarity": "common", "title": "Lead the Dance", "text": "Dragon Dances come {0}% sooner", "n": [35], "max": 1},
	{"id": "long_fuse", "event": "lantern", "family": "lantern", "rarity": "common", "title": "Long Fuse", "text": "Dance firecrackers hit {0}% harder", "n": [80], "max": 1},
	{"id": "lantern_keeper", "event": "lantern", "family": "lantern", "rarity": "rare", "title": "Lantern Keeper", "text": "Dance kills drop +{0} lanterns", "n": [2], "max": 1},
	{"id": "new_year_fire", "event": "lantern", "family": "lantern", "rarity": "epic", "title": "New Year's Fire", "text": "Your special fires {0} rockets at foes", "n": [3], "max": 1},
	# Vault blessings: bought once with coins in the Armory, then they can turn up in runs.
	{"id": "siphon", "vault": true, "family": "bone", "rarity": "rare", "title": "Soul Siphon", "text": "Perfect dashes heal {0}, {1}% a room max", "badge": "Perfect dashes heal {0}", "n": [10, 12], "max": 2},
	{"id": "frozen_ground", "vault": true, "family": "frost", "rarity": "rare", "title": "Frozen Ground", "text": "Perfect dashes chill enemies", "max": 1},
	{"id": "executioner", "vault": true, "family": "bolt", "rarity": "rare", "title": "Executioner", "text": "Foes under {1}% health take +{0}%", "n": [50, 30], "max": 1},
	{"id": "flashfire", "vault": true, "family": "flame", "rarity": "rare", "title": "Flashfire", "text": "Critical hits set enemies on fire", "max": 1},
	{"id": "splinters", "vault": true, "family": "bone", "rarity": "epic", "title": "Bone Splinters", "text": "Kills burst into {0} bone shards", "n": [3], "max": 1},
	{"id": "overcharge", "vault": true, "family": "bolt", "rarity": "epic", "title": "Overcharge", "text": "+{0}% damage at Chain x{1} or more", "n": [25, 2], "max": 1},
	# Version 219 (review 4 fix 29): more Vault cards that change how a run plays, so coins
	# have something worth saving for.
	{"id": "opening_volley", "vault": true, "family": "bolt", "rarity": "rare", "title": "Opening Volley", "text": "Special ready at each room's start", "max": 1},
	{"id": "last_stand", "vault": true, "family": "bone", "rarity": "rare", "title": "Last Stand", "text": "+{0}% damage under {1}% health", "n": [40, 30], "max": 1},
	{"id": "blood_rush", "vault": true, "family": "bone", "rarity": "rare", "title": "Blood Rush", "text": "Kills at a full Chain heal you", "max": 1},
	{"id": "chain_echo", "vault": true, "family": "bolt", "rarity": "epic", "title": "Chain Echo", "text": "Lost Chains keep half their power", "max": 1},
	# Dec 19 2026 (80-critic review, fix 4 "runs that differ": "no banish, no build-defining
	# pick; every run is the same pile"): a Pact, one a run, from floor 2: twice the cards of
	# one family and none of another, for the rest of the run (Upgrades.roll, family_left).
	{"id": "pact_flame", "family": "flame", "rarity": "rare", "title": "Flame Pact", "text": "More Flame cards, no Frost cards", "max": 1, "pact": ["flame", "frost"]},
	{"id": "pact_frost", "family": "frost", "rarity": "rare", "title": "Frost Pact", "text": "More Frost cards, no Flame cards", "max": 1, "pact": ["frost", "flame"]},
	{"id": "pact_shot", "family": "bolt", "rarity": "rare", "title": "Shot Pact", "text": "More Shot cards, no Bone cards", "max": 1, "pact": ["bolt", "bone"]},
	{"id": "pact_bone", "family": "bone", "rarity": "rare", "title": "Bone Pact", "text": "More Bone cards, no Shot cards", "max": 1, "pact": ["bone", "bolt"]},
]

const SYNERGIES := [
	{"id": "shatter", "family": "frost", "rarity": "synergy", "title": "Shatter", "text": "Chilled enemies burst when they die", "max": 1, "parts": ["fire", "frost"]},
	{"id": "bonestorm", "family": "bolt", "rarity": "synergy", "title": "Bone Storm", "text": "A ring of shards every {0} volleys", "n": [3], "max": 1, "parts": ["diagonal", "pierce"]},
	{"id": "ossuary", "family": "bone", "rarity": "synergy", "title": "Ossuary", "text": "Reaching Chain x{0} refills your Ward", "n": [2], "max": 1, "parts": ["ward", "vitality"]},
	{"id": "wildfire", "family": "flame", "rarity": "synergy", "title": "Wildfire", "text": "Fire spreads from enemy to enemy", "max": 1, "parts": ["fire", "multishot"]},
	{"id": "glacier", "family": "frost", "rarity": "synergy", "title": "Glacier", "text": "Blocking freezes enemies nearby", "max": 1, "parts": ["frost", "ward"]},
	{"id": "deadeye", "family": "bolt", "rarity": "synergy", "title": "Deadeye", "text": "Critical hits pierce every enemy", "max": 1, "parts": ["crit", "pierce"]},
	# Version 308 (player panel fix 2, part 2): pairs made from version 307's new cards.
	{"id": "thunder_bones", "family": "bolt", "rarity": "synergy", "title": "Thunder Bones", "text": "Your spinning bones zap enemies", "max": 1, "parts": ["spark", "orbit"]},
	{"id": "frost_ghost", "family": "frost", "rarity": "synergy", "title": "Frost Ghost", "text": "Dashes freeze enemies you pass", "max": 1, "parts": ["phantom", "cold_snap"]},
	{"id": "storm_bounce", "family": "bolt", "rarity": "synergy", "title": "Storm Bounce", "text": "Wall bounces zap nearby enemies", "max": 1, "parts": ["bounce", "spark"]},
]


## The synergy that taking `u` now would unlock (its other half is already held), or {}.
## Version 143: the blessing cards wear a badge for it.
static func completes(u: Dictionary, taken: Dictionary) -> Dictionary:
	if taken.has(u.id):
		return {}
	for s in SYNERGIES:
		if taken.has(s.id) or not (s.parts as Array).has(u.id):
			continue
		var other: String = s.parts[1] if s.parts[0] == u.id else s.parts[0]
		if taken.has(other):
			return s
	return {}


## Version 213 (hardest review fix #11): cards that never run out. Long runs used up every
## blessing around floor 14, then the pick screen had fewer than 3 cards or none. These only
## fill empty slots, so they never crowd out a real blessing.
const ENDLESS := [
	{"id": "deep_power", "family": "bolt", "rarity": "common", "title": "Deep Power", "text": "+{0}% damage", "n": [8], "max": 999, "endless": true},
	{"id": "deep_vigor", "family": "bone", "rarity": "common", "title": "Deep Vigor", "text": "+{0}% max health and heal it", "n": [8], "max": 999, "endless": true},
	{"id": "deep_haste", "family": "bolt", "rarity": "common", "title": "Deep Haste", "text": "+{0}% attack speed", "n": [6], "max": 999, "endless": true},
	# Version 219 (review 4 fix 30): deep cards with a choice in them. Three of these are
	# dealt at random once the blessings run out (they were the same three every time).
	{"id": "deep_glass", "family": "bolt", "rarity": "common", "title": "Glass Edge", "text": "+{0}% damage, but -{1}% max health", "n": [15, 6], "max": 5, "endless": true},
	{"id": "deep_pierce", "family": "bolt", "rarity": "common", "title": "Deep Pierce", "text": "Shots go through {0} more enemy", "n": [1], "max": 3, "endless": true},
	{"id": "deep_ward", "family": "bone", "rarity": "common", "title": "Deep Ward", "text": "Block {0} more hit in every room", "n": [1], "max": 3, "endless": true},
	{"id": "deep_steady", "family": "bone", "rarity": "common", "title": "Steady Chain", "text": "Your Chain lasts {0}% longer", "n": [10], "max": 5, "endless": true},
	{"id": "deep_stride", "family": "bone", "rarity": "common", "title": "Deep Stride", "text": "+{0}% move speed, but -{1}% damage", "n": [8, 4], "max": 4, "endless": true},
]


## How many rare-or-better blessings the hero could still be offered (the Champion's Door
## promises one, so it is only offered while some are left).
static func rares_left(taken: Dictionary) -> int:
	var n := 0
	for u in LIST:
		if u.rarity != "common" and taken.get(u.id, 0) < u.max and (not u.has("needs") or taken.has(u.needs)) and fits_hero(u) and unlocked(u):
			n += 1
	return n


static func get_def(id: String) -> Dictionary:
	for u in LIST + SYNERGIES + ENDLESS + FinalForms.LIST:
		if u.id == id:
			return u
	return {}


## Only the hero a blessing is made for is offered it.
static func fits_hero(u: Dictionary) -> bool:
	if u.has("heroes"):
		return Game.hero != null and (u.heroes as Array).has(Game.hero.hero_id)
	return not u.has("hero") or (Game.hero != null and Game.hero.hero_id == u.hero)


## Vault blessings only turn up once they're bought; an event's own only in its runs.
## (Archero 2 review repairs, Dec 10: a dash card only once the dash is there. The first pick
## of the tutorial offered Shadow Step a room before the DASH button appeared.)
static func unlocked(u: Dictionary) -> bool:
	var ev := str(u.get("event", ""))
	if ev != "" and (Game.event == "" or str(Events.ev().get("id", "")) != ev):
		return false
	if DASH_CARDS.has(str(u.get("id", ""))) and not Game.dash_unlocked():
		return false
	return not u.get("vault", false) or Game.vault.has(u.id)


## The cards that only do something when the hero dashes.
const DASH_CARDS := ["blaze_dash", "phantom", "shadowstep", "moonstep", "chain_step", "hot_links"]


## What Vitality gives on this floor (see Game.heal_scale): 30 on floor 1, 54 on floor 5,
## then it keeps pace with enemy hits deeper down.
static func vitality_amount() -> float:
	return roundf(num("vitality") * Game.heal_scale())


## A card's text, with this floor's real numbers where they change.
static func card_text(u: Dictionary) -> String:
	if u.id == "vitality":
		var v := int(vitality_amount())
		return "+%d max health and heal %d" % [v, v]
	return Heroes.shot_words(words(u), _hero_id())


## A blessing's name as the hero playing says it (759 review fix 5: "Twin Shots" is "Twin
## Waves" for the Knight's sword waves, "Twin Axes" for the Barbarian).
static func title_of(u: Dictionary) -> String:
	return Heroes.shot_words(str(u.get("title", "")), _hero_id())


static func _hero_id() -> String:
	return str(Game.hero.hero_id) if is_instance_valid(Game.hero) else ""


## Version 675 (12-critic review of 662, fix 3: "every number read from the item's own
## data"): a blessing's numbers live in its "n" list. Its words show them as {0}, {1}, and
## the code that does the blessing reads the same list (num, pct), so a card can't say one
## thing while the game does another. The word robot (word_check.gd, run by every build)
## fails a line with a number typed in by hand, or one that runs past 2 lines on its card.
static var _by_id := {}

static func num(id: String, i := 0) -> float:
	if _by_id.is_empty():
		for u in LIST + SYNERGIES + ENDLESS + FinalForms.LIST:
			_by_id[u.id] = u
	var n: Array = (_by_id.get(id, {}) as Dictionary).get("n", [])
	if i >= n.size():
		push_error("blessing %s has no number %d" % [id, i])
		return 0.0
	return float(n[i])


## A number that is a share: 20 (as in "+20% damage") is 0.2.
static func pct(id: String, i := 0) -> float:
	return num(id, i) / 100.0


## The words with their numbers in.
static func words(u: Dictionary) -> String:
	return str(u.get("text", "")).format(u.get("n", []))


## Hard-pass fix 2: the words on the Armory's small Vault badge (two lines, 140 px), a blessing's
## "badge" when its full words (the card's and the Vault row's) don't fit there.
static func badge_words(u: Dictionary) -> String:
	return str(u.get("badge", u.get("text", ""))).format(u.get("n", []))


## The colour a card's title uses.
static func color(u: Dictionary) -> Color:
	return u.col if u.has("col") else FAMILIES[u.family].color   # (a Final Form has its own)


static func apply(id: String, h: Hero) -> void:
	h.perks[id] = h.perks.get(id, 0) + 1
	match id:
		# 80-critic review fix 4 ("blessings you can see"): the common number cards also change
		# how the shots look and feel, the first 5 picks (so 10 picks don't make giant shots).
		"damage":
			h.damage *= 1.0 + pct("damage")
			if h.perks[id] <= 5:
				h.bolt_size *= 1.07
				h.bolt_push += 0.8
		"speed":
			h.shots_per_second *= 1.0 + pct("speed")
			if h.perks[id] <= 5:
				h.bolt_speed *= 1.07
		"multishot": h.front_bolts += int(num("multishot"))   # the forward shots share the extra damage (Hero.front_share)
		"diagonal": h.diagonal_bolts += roundi(num("diagonal") / 2.0)   # (one each side)
		"rear": h.rear_bolts += int(num("rear"))
		"pierce": h.pierce += int(num("pierce"))
		"crit": h.crit_chance += pct("crit")
		"fire": h.burn_dps += 8.0   # (Kindling no longer doubles it: version 307)
		"vitality":
			var v := vitality_amount()
			h.max_health += v
			h.heal(v)
		"harvest": h.harvest_heal += 2.0   # version 213: per kill it heals 1% of max health a pick
		"marrow": h.pierce += int(num("marrow", 1))   # version 213: the chain to x4 alone was weaker than a common card
		# Version 219 (review 4 fix 30): +8% of the damage the hero had at the first deep
		# card, added (x1.08 compounded, and the endless floors got easier the deeper you went).
		"deep_power": h.damage += _deep_base(h, "damage") * pct("deep_power")
		"deep_vigor":
			var add := roundf(_deep_base(h, "max_health") * pct("deep_vigor"))
			h.max_health += add
			h.heal(add)
		"deep_haste": h.shots_per_second += _deep_base(h, "shots_per_second") * pct("deep_haste")
		# Version 219 review (Phase 0): Glass Edge and Deep Stride add a share of the base too
		# (Glass multiplied, x4 damage after 10 picks), and Glass stops at 5.
		"deep_glass":
			h.damage += _deep_base(h, "damage") * pct("deep_glass")
			h.max_health = maxf(20.0, roundf(h.max_health - _deep_base(h, "max_health") * pct("deep_glass", 1)))
			h.health = minf(h.health, h.max_health)
		"deep_pierce": h.pierce += int(num("deep_pierce"))
		"deep_ward":
			h.ward_max += int(num("deep_ward"))
			h.ward += int(num("deep_ward"))
		"deep_stride":
			h.move_speed += _deep_base(h, "move_speed") * pct("deep_stride")
			h.damage -= _deep_base(h, "damage") * pct("deep_stride", 1)
		"boots":
			h.move_speed *= 1.0 + pct("boots")
			h.dash_cooldown_time *= 0.9
		"frost": h.frost = true
		"magnet": h.magnet = 2.0
		"greed": h.coin_bonus += pct("greed")
		"ward":
			h.ward_max += 1
			h.ward += 1
		"ossuary":
			h.ward = h.ward_max
		# (Version 239's hero blessings, and from version 308 the four epics, work from
		# h.perks: hero.gd and projectile.gd look them up, so a saved run brings them back
		# with no number of their own to save.)
		"bloodpact":
			h.damage *= 1.0 + pct("bloodpact")
			h.max_health = roundf(h.max_health * (1.0 - pct("bloodpact", 1)))
			h.health = minf(h.health, h.max_health)
		"moonstep":
			h.dash_cooldown_time *= 1.0 - pct("moonstep")
			h.move_speed *= 1.0 + pct("moonstep", 1)


## Pick up to `count` different blessings the hero can still take. Rarer cards are
## less likely, and a synergy the hero has just unlocked always takes the first slot.
## `finish_synergy` (first run) also offers the missing half of a synergy you half own,
## Wildfire first.
## `family` (a door's path) makes all but one card that family when it can, and
## `better` (the Champion's Door) leaves out common cards. `rng` (the Daily Crypt's, seeded)
## gives everyone with the same blessings the same cards; without it they're random.
## Version 219 (review 4 fix 33): commons the player just passed over rest for two picks
## (id -> picks left; game.gd fills it), and Vitality isn't offered at full health. Only in
## free play: Daily Crypt and Crypt Race offers (`rng` given) stay the same for everyone.
static var resting := {}


## Notes a pick: the commons on offer that weren't taken rest for the next two picks.
static func note_pick(offered: Array, chosen: Dictionary) -> void:
	for id in resting.keys():
		resting[id] = int(resting[id]) - 1
		if int(resting[id]) <= 0:
			resting.erase(id)
	for u: Dictionary in offered:
		if u.get("rarity", "") == "common" and u.get("id", "") != chosen.get("id", ""):
			resting[u.id] = 2


## A reroll: the cards just swapped away (any rarity) aren't dealt straight back.
static func note_reroll(offered: Array) -> void:
	for u: Dictionary in offered:
		if u.has("id"):
			resting[u.id] = maxi(int(resting.get(u.id, 0)), 1)


static func _fresh(pool: Array, count: int) -> Array:
	var full: bool = Game.hero != null and is_instance_valid(Game.hero) and Game.hero.health >= Game.hero.max_health - 0.5
	var kept := pool.filter(func(u: Dictionary) -> bool: return not resting.has(u.id) and not (full and u.id == "vitality"))
	return kept if kept.size() >= count else pool


static func roll(taken: Dictionary, count := 3, finish_synergy := false, family := "", better := false, rng: RandomNumberGenerator = null) -> Array:
	var out := []
	for s in SYNERGIES:
		if not taken.has(s.id) and taken.has(s.parts[0]) and taken.has(s.parts[1]):
			out.append(s)
			break
	var pool := []
	var pact := pact_of(taken)
	for u in LIST:
		if taken.get(u.id, 0) < u.max and (not u.has("needs") or taken.has(u.needs)) and fits_hero(u) and unlocked(u) and pact_allows(u, pact):
			pool.append(u)
	if better:
		var rarer := pool.filter(func(u): return u.rarity != "common")
		if not rarer.is_empty():
			pool = rarer
	# v220 (v219 review): a Path door's promise and the step-4 synergy come first, so resting
	# cards are only set aside on an ordinary pick.
	if rng == null and family == "" and not finish_synergy:
		pool = _fresh(pool, count)
	if finish_synergy and out.is_empty():
		# Wildfire first: room 1 offered half of it (roll_first), and it's the one you see.
		var order := SYNERGIES.duplicate()
		order.sort_custom(func(a, b): return a.id == "wildfire" and b.id != "wildfire")
		for s in order:
			var half: Array = s.parts.filter(func(id): return not taken.has(id))
			if half.size() == 1:
				var u := get_def(half[0])
				if pool.has(u):
					out.append(u)
					pool.erase(u)
					break
	var lean := count - 1 if family != "" else 0
	while out.size() < count and not pool.is_empty():
		var from := pool
		if lean > 0:
			lean -= 1
			var same := pool.filter(func(x): return x.family == family)
			if not same.is_empty():
				from = same
		var u := _weighted(from, rng, pact, taken if rng == null else {})
		out.append(u)
		pool.erase(u)
		if u.has("pact"):
			pool = pool.filter(func(x: Dictionary) -> bool: return not x.has("pact"))   # (one Pact a pick)
	var deep := ENDLESS.filter(func(e: Dictionary) -> bool: return taken.get(e.id, 0) < int(e.max) and not out.has(e))
	while out.size() < count and not deep.is_empty():
		var e: Dictionary = deep[(rng.randi() if rng else randi()) % deep.size()]
		out.append(e)
		deep.erase(e)
	return out


## A stat as it was when the hero took their first deep card (deep cards add a share of it).
static func _deep_base(h: Hero, stat: String) -> float:
	var key := "deep_base_" + stat
	if not h.has_meta(key):
		h.set_meta(key, float(h.get(stat)))
	return float(h.get_meta(key))


## How many blessings of `family` the hero could still be offered (a door's path promises
## 2 of 3 cards of one family, so it is only offered while at least 2 are left).
static func family_left(taken: Dictionary, family: String) -> int:
	var n := 0
	for u in LIST:
		if u.family == family and taken.get(u.id, 0) < u.max and (not u.has("needs") or taken.has(u.needs)) and fits_hero(u) and unlocked(u) \
				and pact_allows(u, pact_of(taken)) and not u.has("pact"):
			n += 1
	return n


## Fix 4 (Dec 19): the Pact taken this run, [twice family, no family], or [].
static func pact_of(taken: Dictionary) -> Array:
	for u: Dictionary in LIST:
		if u.has("pact") and taken.has(u.id):
			return u.pact
	return []


## A card a Pact still lets come: none of its banned family, no second Pact, and the Pacts
## themselves only from floor 2, outside the tutorial and the Crypt Race.
static func pact_allows(u: Dictionary, pact: Array) -> bool:
	if u.has("pact"):
		return pact.is_empty() and Game.floor_num >= 2 and not Game.first_run and not Game.race
	return pact.is_empty() or str(u.family) != str(pact[1])


static func _weight(u: Dictionary, pact: Array) -> int:
	var w := int(RARITIES[u.rarity].weight)
	if u.has("pact"):
		return maxi(1, w / 6)   # (about 6 picks in 100 offer one: about half the runs from floor 2 meet a Pact)
	if not pact.is_empty() and str(u.family) == str(pact[0]):
		w *= 2
	return w


## One blessing from `pool`, rarer ones less likely (and, with a Pact, its family twice as likely).
## In free play (`taken` given) the halves of the hero's Final Forms come up a little more often.
static func _weighted(pool: Array, rng: RandomNumberGenerator = null, pact: Array = [], taken := {}) -> Dictionary:
	var total := 0
	var each: Array[int] = []
	for u in pool:
		var w := _weight(u, pact)
		if not taken.is_empty():
			w = int(w * FinalForms.lean(u, taken))
		each.append(w)
		total += w
	var r := (rng.randi() if rng else randi()) % maxi(1, total)
	for i in pool.size():
		r -= each[i]
		if r < 0:
			return pool[i]
	return pool[0]


## The very first pick (tutorial room 1). Version 240 (whole-game review fix 15): three cards
## that each change how the hero fights, so the first choice is a real one. It used to be
## Vitality and a plain common beside one card you could see (version 142). Now: a new shot
## (Twin Shots or Fire Shots, half of Wildfire), one of the hero's own (version 239), and one
## more you can see at work (Frost Shots, Eyes in the Back or Bone Ward).
## Version 306 (player panel fix 1): the tutorial's "Gifts for the road" were three cards
## picked at random, so mostly number cards and sometimes the same one twice ("Sharpened
## Shots, Quick Draw, Sharpened Shots"). Now they are `n` different cards that each change how
## the hero fights: one of the hero's own blessings, then shot, fire, frost or ward cards,
## from different families where possible. Nothing the hero already holds.
const GIFT_RULES := ["multishot", "fire", "frost", "pierce", "rear", "ward", "diagonal", "spark", "orbit", "phantom"]

static func roll_gifts(taken: Dictionary, n := 3) -> Array:
	var can := func(id: String) -> bool: return not taken.has(id)
	var out := []
	var own := LIST.filter(func(u): return u.has("hero") and u.rarity != "epic" and fits_hero(u) and unlocked(u) and can.call(u.id))
	own.shuffle()
	if not own.is_empty():
		out.append(own[0])
	var rules := GIFT_RULES.filter(func(id: String) -> bool: return can.call(id) and fits_hero(get_def(id)))
	rules.shuffle()
	for fresh_family in [true, false]:
		for id in rules:
			var u := get_def(id)
			if out.size() >= n or out.has(u):
				continue
			if fresh_family and out.any(func(o): return o.family == u.family):
				continue
			out.append(u)
	return out


static func roll_first(taken: Dictionary) -> Array:
	var can := func(id: String) -> bool: return taken.get(id, 0) < int(get_def(id).get("max", 1))
	var out := []
	var shots := ["multishot", "fire"].filter(can)
	shots.shuffle()
	if not shots.is_empty():
		out.append(get_def(shots[0]))
	var own := LIST.filter(func(u): return u.has("hero") and u.rarity != "epic" and fits_hero(u) and unlocked(u) and can.call(u.id))
	own.shuffle()
	if not own.is_empty():
		out.append(own[0])
	var seen := ["frost", "rear", "ward"].filter(can)
	seen.shuffle()
	for id in seen:
		if out.size() < 3:
			out.append(get_def(id))
	if out.size() < 3:
		var pool := LIST.filter(func(u): return u.rarity == "common" and not u.has("needs") and not u.has("hero") and not u.has("vault") and not u.has("event") and can.call(u.id) and not out.has(u))
		pool.shuffle()
		out += pool.slice(0, 3 - out.size())
	out.shuffle()
	return out
