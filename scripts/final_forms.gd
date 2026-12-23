class_name FinalForms
## The ten Final Forms (build 960, Jesse Dec 23 2026: "what would make the game addictive",
## pick "All three, in that order", part 2). Two blessings make a recipe; the moment a hero
## holds both halves their attack turns into something huge for the rest of the run. Two forms
## a hero, one form a run. How each fights is in form_attack.gd; the screen that shows a new
## one is hud.show_form; the ones found are kept in the save's "forms" section and shown in the
## tavern's book (form_book.gd).
##
## An entry is a blessing like those in Upgrades.LIST (it sits in the hero's perks and in the
## run's blessings, so a saved run brings it back), with rarity "form": it is never dealt as a card.

const LIST := [
	{"id": "form_ballista", "col": Color(0.55, 0.85, 1.0), "hero": "rogue", "family": "bolt", "rarity": "form", "title": "Bone Ballista", "text": "One giant bolt that drags foes to the wall", "max": 1, "parts": ["pierce", "multishot"]},
	{"id": "form_shadows", "col": Color(0.62, 0.42, 1.0), "hero": "rogue", "family": "bone", "rarity": "form", "title": "Shadow Host", "text": "Three shadows fight at your side", "max": 1, "parts": ["shadowstep", "speed"]},
	{"id": "form_titan", "col": Color(1.0, 0.84, 0.4), "hero": "knight", "family": "bolt", "rarity": "form", "title": "Titan Blade", "text": "A giant sword cuts all around you", "max": 1, "parts": ["cutting_wind", "damage"]},
	{"id": "form_aegis", "col": Color(1.0, 0.42, 0.32), "hero": "knight", "family": "bone", "rarity": "form", "title": "Aegis", "text": "A giant shield bounces from foe to foe", "max": 1, "parts": ["riposte", "ward"]},
	{"id": "form_splitter", "col": Color(1.0, 0.5, 0.16), "hero": "barbarian", "family": "bolt", "rarity": "form", "title": "Worldsplitter", "text": "One giant axe grinds through everything", "max": 1, "parts": ["buzzsaw", "damage"]},
	{"id": "form_thunder", "col": Color(0.45, 0.72, 1.0), "hero": "barbarian", "family": "bone", "rarity": "form", "title": "Thunder King", "text": "Your axes call lightning from the sky", "max": 1, "parts": ["thunder_catch", "spark"]},
	{"id": "form_star", "col": Color(1.0, 0.55, 0.14), "hero": "mage", "family": "flame", "rarity": "form", "title": "Dying Star", "text": "A sun drags foes in, then explodes", "max": 1, "parts": ["burning_ground", "fire"]},
	{"id": "form_winter", "col": Color(0.5, 0.88, 1.0), "hero": "mage", "family": "frost", "rarity": "form", "title": "Winter's Breath", "text": "A beam of ice freezes all it touches", "max": 1, "parts": ["frost_orbit", "frost"]},
	{"id": "form_hydra", "col": Color(0.2, 0.85, 0.62), "hero": "warden", "family": "bolt", "rarity": "form", "title": "Hydra", "text": "Five chain heads bite five foes at once", "max": 1, "parts": ["flail", "multishot"]},
	{"id": "form_moon", "col": Color(0.3, 0.92, 0.85), "hero": "warden", "family": "bone", "rarity": "form", "title": "Wrecking Moon", "text": "A great skull swings round you nonstop", "max": 1, "parts": ["iron_grip", "damage"]},
]

const GOLD := Color(1.0, 0.8, 0.3)
const PRIZE := 100          # coins, the first time each is found
const SECTION := "forms"    # in the save: id -> how many runs it was taken in
## In free play the cards lean toward a recipe: a half while none is held, and more so the
## missing half of one half held (Upgrades.roll).
const LEAN_HALF := 1.5
const LEAN_REST := 2.0


static func get_form(id: String) -> Dictionary:
	for f: Dictionary in LIST:
		if f.id == id:
			return f
	return {}


static func of_hero(hero_id: String) -> Array:
	return LIST.filter(func(f: Dictionary) -> bool: return f.hero == hero_id)


static func is_form(id: String) -> bool:
	return id.begins_with("form_")


## The form this run already has (its id), or "".
static func held(taken: Dictionary) -> String:
	for f: Dictionary in LIST:
		if taken.has(f.id):
			return f.id
	return ""


## Whether this run can grow into a form at all: not the tutorial, nor the Crypt Race (both
## racers fight alike there).
static func on() -> bool:
	return not Game.first_run and not Game.race and is_instance_valid(Game.hero)


## The form whose two halves are both held, while the run has none yet, or {}.
static func ready(taken: Dictionary) -> Dictionary:
	if not on() or held(taken) != "":
		return {}
	for f: Dictionary in of_hero(Game.hero.hero_id):
		if taken.has(f.parts[0]) and taken.has(f.parts[1]):
			return f
	return {}


## The form that taking `u` now would make (its other half is held), or {}.
static func completes(u: Dictionary, taken: Dictionary) -> Dictionary:
	if not on() or held(taken) != "" or taken.has(u.id):
		return {}
	for f: Dictionary in of_hero(Game.hero.hero_id):
		var parts: Array = f.parts
		if parts.has(u.id) and taken.has(parts[1] if parts[0] == u.id else parts[0]):
			return f
	return {}


## The form `u` is one half of while neither half is held, or {}.
static func half_of(u: Dictionary, taken: Dictionary) -> Dictionary:
	if not on() or held(taken) != "" or taken.has(u.id):
		return {}
	for f: Dictionary in of_hero(Game.hero.hero_id):
		var parts: Array = f.parts
		if parts.has(u.id) and not taken.has(parts[0]) and not taken.has(parts[1]):
			return f
	return {}


## How much likelier than usual `u` is dealt, for the forms' sake.
static func lean(u: Dictionary, taken: Dictionary) -> float:
	if not completes(u, taken).is_empty():
		return LEAN_REST
	if not half_of(u, taken).is_empty():
		return LEAN_HALF
	return 1.0


const PICTURE := "res://art/ui/forms/%s.webp"

static func picture(id: String) -> Texture2D:
	var p := PICTURE % id.trim_prefix("form_")
	if ResourceLoader.load_threaded_get_status(p) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		return ResourceLoader.load_threaded_get(p) as Texture2D   # (asked for by fetch)
	return load(p) as Texture2D


## Read ahead, behind the cards, when one of them would make form `id`.
static func fetch(id: String) -> void:
	var p := PICTURE % id.trim_prefix("form_")
	if not ResourceLoader.has_cached(p) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(p)
	FormAttack.fetch()


# --- the book ---

static var _seen := {}   # form id -> true: found in an earlier run or this one (read as a run starts)

static func read(cfg: ConfigFile) -> void:
	_seen.clear()
	for f: Dictionary in LIST:
		if times(cfg, f.id) > 0:
			_seen[f.id] = true


static func found_now() -> int:
	return _seen.size()


## Whether its name may be told: a form never found is a mystery on the cards and in the book.
static func known(id: String) -> bool:
	return _seen.has(id)


static func times(cfg: ConfigFile, id: String) -> int:
	return int(cfg.get_value(SECTION, id, 0))


static func found(cfg: ConfigFile) -> int:
	var n := 0
	for f: Dictionary in LIST:
		if times(cfg, f.id) > 0:
			n += 1
	return n


## The book lies open in the tavern from the third run on (a new player has enough to look at),
## or as soon as one form is found.
static func book_out(cfg: ConfigFile) -> bool:
	return roundi(Game.record(cfg, "runs")) >= 2 or found(cfg) > 0


## True until the book is opened after a form was found for the first time.
static func has_news(cfg: ConfigFile) -> bool:
	return found(cfg) > int(cfg.get_value(SECTION, "read", 0))


static func read_all(cfg: ConfigFile) -> void:
	cfg.set_value(SECTION, "read", found(cfg))


## Notes a form taken in this run. True the first time ever.
static func note(cfg: ConfigFile, id: String) -> bool:
	var n := times(cfg, id)
	cfg.set_value(SECTION, id, n + 1)
	_seen[id] = true
	return n == 0
