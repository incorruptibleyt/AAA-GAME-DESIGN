class_name BoneRoad
## The Bone Road: one long path of rewards on the title screen. Every room cleared adds a
## bone and every boss beaten adds BOSS_BONES more, in any mode, and bones are never lost.
## Each step on the road is claimed by a tap on the Bone Road screen (road_screen.gd).
##
## A run that dies on floor 1 is worth about 3 bones; a whole floor about 9. The first
## steps come in the first runs; the last one takes about a hundred runs.
## Dec 25 2026 (Jesse's own save reached the end): past the last one the road goes on, with a
## prize every ON_EVERY bones for as long as anyone walks it. Bones used to stop paying there.

const SECTION := "road"
const ROOM_BONES := 1
const BOSS_BONES := 4

## at: bones needed. kind: "coins" (n coins), "drop" (n Bone Drops), "lucky" (n Lucky Starts).
## "prize": the last step's look, [slot, key] in HeroStyle.EXTRA (version 254, review fix 14:
## the road ended in 1,000 coins and nothing of its own).
const STEPS := [
	{"at": 3, "kind": "coins", "n": 25},
	{"at": 8, "kind": "drop", "n": 1},
	{"at": 15, "kind": "coins", "n": 40},
	{"at": 24, "kind": "lucky", "n": 1},
	{"at": 35, "kind": "coins", "n": 60},
	{"at": 48, "kind": "drop", "n": 2},
	{"at": 62, "kind": "coins", "n": 80},
	{"at": 78, "kind": "lucky", "n": 1},
	{"at": 95, "kind": "coins", "n": 100},
	{"at": 115, "kind": "drop", "n": 3},
	{"at": 135, "kind": "coins", "n": 120},
	{"at": 158, "kind": "lucky", "n": 1},
	{"at": 182, "kind": "coins", "n": 140},
	{"at": 208, "kind": "drop", "n": 2},
	{"at": 235, "kind": "coins", "n": 160},
	{"at": 265, "kind": "drop", "n": 3},
	{"at": 295, "kind": "coins", "n": 180},
	{"at": 328, "kind": "lucky", "n": 2},
	{"at": 362, "kind": "coins", "n": 200},
	{"at": 400, "kind": "drop", "n": 3},
	{"at": 440, "kind": "coins", "n": 220},
	{"at": 482, "kind": "lucky", "n": 2},
	{"at": 526, "kind": "coins", "n": 250},
	{"at": 572, "kind": "drop", "n": 4},
	{"at": 620, "kind": "coins", "n": 280},
	{"at": 670, "kind": "lucky", "n": 2},
	{"at": 722, "kind": "coins", "n": 320},
	{"at": 776, "kind": "drop", "n": 4},
	{"at": 832, "kind": "coins", "n": 360},
	{"at": 890, "kind": "lucky", "n": 3},
	{"at": 950, "kind": "drop", "n": 5},
	{"at": 1000, "kind": "coins", "n": 1000, "prize": ["aura", "bone_chain"]},
]
const ON_EVERY := 60
const ON := [{"kind": "drop", "n": 3}, {"kind": "coins", "n": 400}, {"kind": "lucky", "n": 2}]
const AHEAD := 3   # how many stops past the last one reached the screen shows


## Stop `i` of the road: one of STEPS, or one of those that go on past them.
static func step(i: int) -> Dictionary:
	if i < STEPS.size():
		return STEPS[i]
	var past := i - STEPS.size()
	var s: Dictionary = ON[past % ON.size()].duplicate()
	s["at"] = int(STEPS[-1].at) + ON_EVERY * (past + 1)
	return s


## How many stops there are to show: the road's own until its end is reached, then a few more
## than have been walked.
static func count(cfg: ConfigFile) -> int:
	return STEPS.size() if bones(cfg) < int(STEPS[-1].at) else next_index(cfg) + AHEAD


static func bones(cfg: ConfigFile) -> int:
	return int(cfg.get_value(SECTION, "bones", 0))


static func add(cfg: ConfigFile, n: int) -> void:
	if n > 0:
		cfg.set_value(SECTION, "bones", bones(cfg) + n)


static func claimed(cfg: ConfigFile, i: int) -> bool:
	return bool(cfg.get_value(SECTION, "got_%d" % i, false))


## Steps reached but not claimed yet.
static func ready_count(cfg: ConfigFile) -> int:
	var b := bones(cfg)
	var n := 0
	for i in next_index(cfg):
		if b >= int(step(i).at) and not claimed(cfg, i):
			n += 1
	return n


## The first step not reached yet.
static func next_index(cfg: ConfigFile) -> int:
	var b := bones(cfg)
	for i in STEPS.size():
		if b < int(STEPS[i].at):
			return i
	return STEPS.size() + (b - int(STEPS[-1].at)) / ON_EVERY


## How far along to the next step, 0..1, for the bar on the title.
static func progress(cfg: ConfigFile) -> float:
	var i := next_index(cfg)
	var from := 0 if i == 0 else int(step(i - 1).at)
	return clampf(float(bones(cfg) - from) / float(int(step(i).at) - from), 0.0, 1.0)


## The Bone Chain aura: the last step claimed.
static func has_prize(cfg: ConfigFile) -> bool:
	return claimed(cfg, STEPS.size() - 1)


## The last step's look, [slot, key].
static func prize() -> Array:
	return STEPS[STEPS.size() - 1].prize


static func reward_text(s: Dictionary) -> String:
	if s.has("prize"):
		return "%s aura + %s coins" % [str(HeroStyle.extra(s.prize[0], s.prize[1]).name), Hud.thousands(int(s.n))]
	match str(s.kind):
		"drop":
			return "Bone Drop" if int(s.n) == 1 else "%d Bone Drops" % int(s.n)
		"lucky":
			return "Lucky Start" if int(s.n) == 1 else "%d Lucky Starts" % int(s.n)
	return "%s coins" % Hud.thousands(int(s.n))


## Claims step `i` into `cfg` (drops and Lucky Starts; the caller adds coins, which it
## holds). Returns the step, or {} if it can't be claimed.
static func claim(cfg: ConfigFile, i: int) -> Dictionary:
	if i < 0 or claimed(cfg, i) or bones(cfg) < int(step(i).at):
		return {}
	var s := step(i)
	cfg.set_value(SECTION, "got_%d" % i, true)
	match str(s.kind):
		"drop":
			Drops.add(cfg, int(s.n))
		"lucky":
			cfg.set_value(Drops.SECTION, "lucky", Drops.lucky(cfg) + int(s.n))
	return s
