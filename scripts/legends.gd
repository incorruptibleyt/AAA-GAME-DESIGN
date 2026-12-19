class_name Legends
## Version 312 (Jesse: "an amazing list of late game cosmetics that cost crazy amounts of
## coins"): the LEGEND VAULT, the Armory's fourth tab. Twelve looks for players who have
## everything else, at prices from 25,000 to 1,000,000 coins (80-critic review fix 3, Dec 19:
## "3,025,000 coins in all = 500-750 days of play": now 15,000 to 250,000, 1,285,000 in all). Each one is a new kind of look
## the game didn't have, built to be seen from the run camera above the hero: pets that
## follow you, wings, footsteps, finishers (how skeletons fall) and two grand sets.
## Every hero wears them (they are bought once, for the whole crypt), one per kind.
##
## Why: the player panel's Archero fan quit at 50,000 coins with nothing to spend them on,
## and the Bazaar's dearest look is 1,500. A crypt this deep needs prizes worth saving for.

const SECTION := "legends"
const SLOTS := ["pet", "wings", "steps", "finisher", "grand"]
const SLOT_NAMES := {"pet": "PET", "wings": "WINGS", "steps": "FOOTSTEPS", "finisher": "FINISHER", "grand": "GRAND SET"}
## The vault's gold.
const GOLD := Color(1.0, 0.8, 0.3)

## `ready`: built in this version (the rest show as COMING SOON in the vault).
## Version 617 (12-critic review of 609, fix 2, the copy pass: "every card gets a name plus
## one line of at most about 40 characters"): each look's words cut to one short line.
const LIST := [
	{"id": "wisp", "slot": "pet", "name": "Lantern Wisp", "price": 15000, "ready": true,
		"text": "A ghost lantern that drinks a spark per kill."},
	{"id": "ember_steps", "slot": "steps", "name": "Ember Steps", "price": 25000, "ready": true,
		"text": "Magma steps. A dash leaves a line of fire."},
	{"id": "raven", "slot": "pet", "name": "Crypt Raven", "price": 35000, "ready": true,
		"text": "A bird-skull raven that rides your shoulder."},
	{"id": "bone_wings", "slot": "wings", "name": "Bone Wings", "price": 50000, "ready": true,
		"text": "Bat-bone wings that beat hard as you dash."},
	{"id": "gold_rush", "slot": "finisher", "name": "Gold Rush", "price": 65000, "ready": true,
		"text": "Fallen skeletons burst in a shower of gold (a look only)."},
	{"id": "star_steps", "slot": "steps", "name": "Stardust Steps", "price": 80000, "ready": true,
		"text": "Each step leaves a star in a constellation."},
	{"id": "mimic", "slot": "pet", "name": "Mimic", "price": 100000, "ready": true,
		"text": "A fanged chest that hops along and bites."},
	{"id": "soul_harvest", "slot": "finisher", "name": "Soul Harvest", "price": 125000, "ready": true,
		"text": "Each kill sends a ghost flying into you."},
	{"id": "phoenix", "slot": "wings", "name": "Phoenix Wings", "price": 150000, "ready": true,
		"text": "Burning wings. A dash leaves a firebird."},
	{"id": "wyrm", "slot": "pet", "name": "Bone Wyrm", "price": 180000, "ready": true,
		"text": "A bone dragon that breathes fire at bosses."},
	{"id": "starfall", "slot": "grand", "name": "Starfall Mantle", "price": 210000, "ready": true,
		"text": "A night-sky cape. A dash calls down stars."},
	{"id": "emperor", "slot": "grand", "name": "The Bone Emperor", "price": 250000, "ready": true,
		"text": "A bone throne. A dash raises bone spikes."},
]


static func def(id: String) -> Dictionary:
	for d: Dictionary in LIST:
		if d.id == id:
			return d
	return {}


static func owns(cfg: ConfigFile, id: String) -> bool:
	return bool(cfg.get_value(SECTION, "own_" + id, false))


static func give(cfg: ConfigFile, id: String) -> void:
	cfg.set_value(SECTION, "own_" + id, true)


static func owned_count(cfg: ConfigFile) -> int:
	var n := 0
	for d: Dictionary in LIST:
		if owns(cfg, d.id):
			n += 1
	return n


## (Dec 9: the test robot's `legend=emperor,wyrm`, worn whatever the save says.)
static var robot: Array = []

## What is worn: {slot: id}, only looks that are owned and built.
static func worn(cfg: ConfigFile) -> Dictionary:
	var out := {}
	for id: String in robot:
		out[str(def(id).get("slot", ""))] = id
	if not robot.is_empty():
		return out
	for slot: String in SLOTS:
		var id := str(cfg.get_value(SECTION, "wear_" + slot, ""))
		if id != "" and owns(cfg, id) and bool(def(id).get("ready", false)):
			out[slot] = id
	return out


static func is_worn(cfg: ConfigFile, id: String) -> bool:
	var d := def(id)
	return not d.is_empty() and str(cfg.get_value(SECTION, "wear_" + str(d.slot), "")) == id


## Wears `id` (taking off what was worn in its kind), or takes it off if it was worn.
static func toggle(cfg: ConfigFile, id: String) -> void:
	var d := def(id)
	if d.is_empty():
		return
	cfg.set_value(SECTION, "wear_" + str(d.slot), "" if is_worn(cfg, id) else id)


static func wear(cfg: ConfigFile, id: String) -> void:
	var d := def(id)
	if not d.is_empty():
		cfg.set_value(SECTION, "wear_" + str(d.slot), id)


## "1,000,000"
static func price_text(id: String) -> String:
	return Hud.thousands(int(def(id).get("price", 0)))


# ---------------------------------------------------------------- on the hero

## Adds the worn legends to a hero's model (CharacterVisual._dress_model): the pet beside them,
## wings on their back, footsteps behind them, and on a pedestal the finisher played beside
## them (in a run Game.on_enemy_died plays it: LegendFinish).
## `legend` is {slot: id} (HeroStyle.dressed puts it in the style as "legend").
static func dress(visual: Node3D, model: Node3D, legend: Dictionary) -> void:
	var pet := str(legend.get("pet", ""))
	if pet != "":
		var p := LegendPet.new()
		p.kind = pet
		p.name = "LegendPet"
		visual.add_child(p)
	var wings := str(legend.get("wings", ""))
	if wings != "":
		LegendWings.make(visual, model, wings)   # version 313
	var finisher := str(legend.get("finisher", ""))
	if finisher != "" and visual.get_viewport() is SubViewport:
		var show := LegendFinish.Show.new()   # version 314: on a pedestal, played over and over
		show.kind = finisher
		visual.add_child(show)
	var grand := str(legend.get("grand", ""))
	if grand != "":
		LegendGrand.make(visual, model, grand)   # version 315 (its crown: HeroStyle.crown_grand)
	var steps := str(legend.get("steps", ""))
	if steps != "":
		var st := LegendSteps.new()   # version 313
		st.kind = steps
		st.name = "LegendSteps"
		visual.add_child(st)
