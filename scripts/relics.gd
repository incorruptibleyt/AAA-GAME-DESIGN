class_name Relics
## The twelve relics (build 961, Jesse Dec 23 2026: "what would make the game addictive", pick
## "All three, in that order", part 3: most of the first 20 runs win something to fight with).
## A hero carries one relic into a run and it fights beside them (relic_fight.gd). They are won
## one after another by finishing runs, win or lose; the one just won is carried at once, so the
## next run is always the one to try it in. Another can be picked on the relic screen
## (relic_screen.gd) from the stand in the tavern.
##
## "at" is how many finished runs win it (the tutorial counts as the first). A player from
## before build 961 gets the first at once and then one for every run finished.

const LIST := [
	{"id": "hound", "at": 1, "col": Color(0.36, 0.78, 1.0), "title": "Grave Hound", "text": "A bone hound hunts at your side and bites"},
	{"id": "skull", "at": 2, "col": Color(0.62, 0.95, 0.22), "title": "Rolling Skull", "text": "A great skull rolls round every room"},
	{"id": "keg", "at": 3, "col": Color(1.0, 0.66, 0.2), "title": "Powder Keg", "text": "Throws a bomb into the biggest crowd"},
	{"id": "jar", "at": 4, "col": Color(0.25, 0.95, 0.75), "title": "Soul Jar", "text": "Every kill frees a ghost that hunts another"},
	{"id": "bow", "at": 5, "col": Color(1.0, 0.76, 0.25), "title": "Siege Crossbow", "text": "Stands in the room and shoots on its own"},
	{"id": "fist", "at": 7, "col": Color(1.0, 0.32, 0.42), "title": "Giant's Fist", "text": "Every {0}th hit punches a foe into the others", "n": [6]},
	{"id": "bell", "at": 9, "col": Color(0.4, 0.95, 0.5), "title": "Grave Bell", "text": "Calls up skeletons that fight for you"},
	{"id": "mirror", "at": 11, "col": Color(0.6, 0.86, 1.0), "title": "Cracked Mirror", "text": "Turns enemy shots round. A dash throws glass"},
	{"id": "spider", "at": 13, "col": Color(0.74, 0.42, 1.0), "title": "Web Spinner", "text": "Its webs hold foes fast"},
	{"id": "blade", "at": 15, "col": Color(1.0, 0.3, 0.36), "title": "Guillotine", "text": "Falls on the strongest foe, over and over"},
	{"id": "glass", "at": 17, "col": Color(1.0, 0.78, 0.28), "title": "Stolen Time", "text": "Stops time for you, again and again"},
	{"id": "die", "at": 20, "col": Color(0.8, 0.4, 1.0), "title": "Loaded Dice", "text": "Every room rolls you a different relic"},
]

## In the save: "won" how many are won, "runs" finished runs that counted, "fast" one a run,
## "worn" the one carried ("" for none), "read" how many were won when the screen was last open,
## "k_<id>" the foes each has destroyed.
const SECTION := "relics"


static func def(id: String) -> Dictionary:
	for r: Dictionary in LIST:
		if r.id == id:
			return r
	return {}


static func words(r: Dictionary) -> String:
	return str(r.get("text", "")).format(r.get("n", []))


static func num(id: String) -> float:
	return float((def(id).get("n", [0]) as Array)[0])


static func won(cfg: ConfigFile) -> int:
	return clampi(int(cfg.get_value(SECTION, "won", 0)), 0, LIST.size())


static func owns(cfg: ConfigFile, id: String) -> bool:
	for i in won(cfg):
		if LIST[i].id == id:
			return true
	return false


## The relic carried into the next run: one that is won, or "".
static func worn(cfg: ConfigFile) -> String:
	var id := str(cfg.get_value(SECTION, "worn", ""))
	return id if owns(cfg, id) else ""


static func wear(cfg: ConfigFile, id: String) -> void:
	cfg.set_value(SECTION, "worn", id if owns(cfg, id) else "")


static func has_news(cfg: ConfigFile) -> bool:
	return won(cfg) > int(cfg.get_value(SECTION, "read", 0))


static func read_all(cfg: ConfigFile) -> void:
	cfg.set_value(SECTION, "read", won(cfg))


static func kills(cfg: ConfigFile, id: String) -> int:
	return int(cfg.get_value(SECTION, "k_" + id, 0))


static func add_kills(cfg: ConfigFile, id: String, n: int) -> void:
	if n > 0 and not def(id).is_empty():
		cfg.set_value(SECTION, "k_" + id, kills(cfg, id) + n)


## A player from before the relics: the first one is theirs at once. True when the save changed.
static func start(cfg: ConfigFile, runs: int) -> bool:
	if cfg.has_section(SECTION) or runs < 2:
		return false
	cfg.set_value(SECTION, "fast", true)
	cfg.set_value(SECTION, "runs", 1)
	_give(cfg)
	return true


## A finished run. Answers the relic it won, or {}.
static func run_done(cfg: ConfigFile) -> Dictionary:
	var n := int(cfg.get_value(SECTION, "runs", 0)) + 1
	cfg.set_value(SECTION, "runs", n)
	return _give(cfg) if left(cfg) == 0 else {}


static func _give(cfg: ConfigFile) -> Dictionary:
	var i := won(cfg)
	if i >= LIST.size():
		return {}
	cfg.set_value(SECTION, "won", i + 1)
	cfg.set_value(SECTION, "worn", LIST[i].id)
	return LIST[i]


## Finished runs still to go for the next relic (0 = it is due, -1 = all are won).
static func left(cfg: ConfigFile) -> int:
	var i := won(cfg)
	if i >= LIST.size():
		return -1
	if bool(cfg.get_value(SECTION, "fast", false)):
		return 0 if int(cfg.get_value(SECTION, "runs", 0)) > i else 1
	return maxi(0, int(LIST[i].at) - int(cfg.get_value(SECTION, "runs", 0)))


## Finished runs still to go for the relic at place `i` of the list.
static func runs_to(cfg: ConfigFile, i: int) -> int:
	if i < won(cfg):
		return 0
	if bool(cfg.get_value(SECTION, "fast", false)):
		return i - won(cfg) + 1
	return maxi(1, int(LIST[i].at) - int(cfg.get_value(SECTION, "runs", 0)))


## The relic everyone gets in the Daily or the Weekly Crypt (nobody's own counts there): one of
## all but the dice, by its date.
static func of_day(rng: RandomNumberGenerator) -> String:
	return LIST[rng.randi_range(0, LIST.size() - 2)].id


const PICTURE := "res://art/ui/relics/%s.webp"

static func picture(id: String) -> Texture2D:
	return load(PICTURE % id) as Texture2D if ResourceLoader.exists(PICTURE % id) else null
