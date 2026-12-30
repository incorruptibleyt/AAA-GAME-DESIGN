class_name HomeSteps
## Build 983 (thirty new players on build 978, fix 5: 21 of them called the home screen too full:
## "so many signs at once that I didn't know what most were for"). The tavern was meant to open
## one thing at a time, but two boss wins opened all of it, and since the tutorial's King counts
## as one, the floor 2 boss put sixteen signs and seven tags up at once. Now each visit home after
## some rooms in the crypt opens the next one, with one line that says what it is and the only
## tag in the room. Saves from before this build keep everything they had.

const SECTION := "home"

## In order. (The Book of Forms, the relics' stand and the Hard Mode lantern come when they are won.)
const DOORS := 1     # the Armory and the Heroes
const ROAD := 2      # REWARDS: the bones' road, Bone Drops, the day's goals
const MODES := 3     # the notice board, and Quick Play's sign
const EVENT := 4     # the event of the week
const CORNERS := 5   # the tally and the feats, left and right
const PASS := 6      # the Crypt Pass
const ALL := 99

const NEWS := {
	ROAD: "NEW: REWARDS. Rooms give bones, bones win prizes!",
	MODES: "NEW: MODES. A new crypt each day, races, quick runs!",
	EVENT: "NEW: an event is on. Its sign is at the top!",
	CORNERS: "NEW: TALLY on the left, FEATS on the right!",
	PASS: "NEW: CRYPT PASS, floors 6 to 10. Try one free!",
}
## The thing that wears NEW! at that step (hud.gd _trim_title_badges).
const TAG := {ROAD: "rewards", MODES: "modes", PASS: "pass"}


static func step(cfg: ConfigFile) -> int:
	return int(cfg.get_value(SECTION, "step", 0))


## The tutorial is over: the first visit finds the two doors.
static func begin(cfg: ConfigFile) -> void:
	if step(cfg) <= 0:
		cfg.set_value(SECTION, "step", DOORS)


## How much is open: a step's number, or ALL.
static func open(cfg: ConfigFile) -> int:
	var s := step(cfg)
	return ALL if s > PASS else s


## A visit home: true when `cfg` changed. `had` is what a save from before this build had open.
static func visit(cfg: ConfigFile, had: int, event_near: bool) -> bool:
	var s := step(cfg)
	if s <= 0:
		cfg.set_value(SECTION, "step", ALL if had >= MODES else maxi(had, DOORS))
		cfg.set_value(SECTION, "bones", BoneRoad.bones(cfg))
		return true
	if s > PASS:
		return false
	var b := BoneRoad.bones(cfg)
	if not cfg.has_section_key(SECTION, "bones"):   # (the first one)
		cfg.set_value(SECTION, "bones", b)
		return true
	if b <= int(cfg.get_value(SECTION, "bones", 0)):
		return false   # (nothing played since: a look at the title is no visit)
	cfg.set_value(SECTION, "bones", b)
	s += 1
	if s == EVENT and not event_near:   # (its sign will be there when one is)
		s += 1
	cfg.set_value(SECTION, "step", ALL if s > PASS else s)
	return true


## The line that says what is new at home ("" once everything has been there a visit).
static func news(cfg: ConfigFile) -> String:
	return str(NEWS.get(step(cfg), "")) if not bool(cfg.get_value(SECTION, "seen_%d" % step(cfg), false)) else ""


## The new thing was opened: its tag and line go.
static func seen(cfg: ConfigFile, s: int) -> bool:
	if step(cfg) != s or bool(cfg.get_value(SECTION, "seen_%d" % s, false)):
		return false
	cfg.set_value(SECTION, "seen_%d" % s, true)
	return true
