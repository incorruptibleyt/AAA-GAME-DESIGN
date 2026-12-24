class_name Events
## Big limited-time events (version 134). Jesse, Nov 10 2026: events have to be
## extraordinary, big and flashy, like a Supercell event, not a small weekly twist. So an
## event takes over the whole game for two weeks:
##
##   * its own crypt, skeletons, rule (the Moon Surge) and boss, in an event run of three
##     floors (Game.event == "run");
##   * a boss hunt with five difficulty tiers, each paying out again every day (Game.event
##     == "hunt");
##   * Moon Shards, earned by both, filling a 30-step event road whose prizes end in a full
##     event set every hero can wear (hero_style.gd EXTRA "event");
##   * Moon Caskets, event chests opened with a big reveal (drop_screen.gd), by rarity;
##   * three chapters with a story, each opening something new, and a double-shard weekend;
##   * the title screen and menus taken over (menu_backdrop.gd), with its own music.
##
## Everything runs offline: an event starts and ends by the date, at 07:00 UTC like the
## Daily Crypt, the same for everyone. An event ships inside an update before its start.
## `forced_day` (the robot's `event=N`, or the lab) plays any day of it.

const BLOOD_MOON := {
	"id": "blood_moon",
	"name": "BLOOD MOON",
	"start": "2026-11-20",
	"days": 14,
	"theme": 5,   # Floors.BLOOD_MOON
	"boss": "Q",
	"guards": "KL",   # the bosses of the run's floors 1 and 2
	"color": Color(1.0, 0.24, 0.2),
	"gold": Color(1.0, 0.78, 0.4),
	"story": "Once in a hundred years the moon bleeds, and the Blood Moon Queen wakes.",   # (v608: two lines at most)
	"chapters": [
		{"name": "MOONRISE", "day": 1, "text": "The Blood Moon run opens, with the Queen Hunt's first two tiers: Crescent and Half Moon.", "tiers": 2},
		{"name": "THE HUNT", "day": 6, "text": "Full Moon and Red Moon open. Double shards on the weekend!", "tiers": 4},
		{"name": "ECLIPSE", "day": 11, "text": "The moon goes black. The Queen at full power.", "tiers": 5},
	],
	# Event days (1 = the first) worth double Moon Shards: Saturday and Sunday, Nov 28-29.
	"double": [9, 10],
	# Version 243: what this event calls things (word()).
	"words": {"shard": "Moon Shard", "shards": "Moon Shards", "unit": "shards", "casket": "Moon Casket",
		"caskets": "Moon Caskets", "hunt": "Queen Hunt", "foe": "the Queen", "Foe": "The Queen",
		"set": "Blood Moon set", "pass_set": "Silver Moon set", "rule": "Moon Surge", "top": "Blood Eclipse",
		"music": "queen", "ruler": "Ruler of the Blood Moon", "guardian": "Guardian of the Blood Moon",
		"down": "Bring her down!", "over": "The Blood Moon has set.", "fallen": "The Blood Moon Queen has fallen!",
		"kills": "Queen kills",
		"rise_title": "The Blood Moon has risen!", "rise_text": "A new event crypt is open for 14 days. The Queen wakes tonight.",
		"last_title": "Last day of the Blood Moon", "last_text": "Spend your Moon Shards and claim the road before the moon sets."},
}
## Version 243 (whole-game review fix 3): the second big event, for midwinter. Its own
## crypt (Frostfall Hall, Floors.FROSTFALL), rule (the Blizzard), skeletons and boss
## (Krampus), road and set. Starts the week after the Blood Moon ends, teased in between.
const FROSTFALL := {
	"id": "frostfall",
	"name": "FROSTFALL",
	"start": "2026-12-11",
	"days": 14,
	"theme": 6,   # Floors.FROSTFALL
	"boss": "Y",
	"guards": "LK",
	"color": Color(0.5, 0.85, 1.0),
	"gold": Color(1.0, 0.8, 0.45),
	"story": "Each midwinter the snow finds its way into the crypt, and Krampus comes to collect.",   # (v608: two lines at most)
	"chapters": [
		{"name": "FIRST SNOW", "day": 1, "text": "The Frostfall run opens, and the Krampus Hunt's First Frost and Snowdrift.", "tiers": 2},
		{"name": "THE LONG NIGHT", "day": 6, "text": "Ice Storm and Deep Winter open. Double snowflakes on the weekend!", "tiers": 4},
		{"name": "WHITEOUT", "day": 11, "text": "The great storm comes. Krampus at full power.", "tiers": 5},
	],
	# Saturday and Sunday, Dec 19-20.
	"double": [9, 10],
	"words": {"shard": "Snowflake", "shards": "Snowflakes", "unit": "snowflakes", "casket": "Frost Gift",
		"caskets": "Frost Gifts", "hunt": "Krampus Hunt", "foe": "Krampus", "Foe": "Krampus",
		"set": "Frostfall set", "pass_set": "Polar Night set", "rule": "Blizzard", "top": "Whiteout",
		"music": "krampus", "ruler": "Thief of Midwinter", "guardian": "Guardian of the Frostfall Hall",
		"down": "Bring him down!", "over": "The snow has stopped: Frostfall is over.", "fallen": "Krampus has fallen!",
		"kills": "Krampus beaten",
		"rise_title": "Frostfall has begun!", "rise_text": "The snow is falling into the crypt for 14 days. Krampus comes down with it tonight.",
		"last_title": "Last day of Frostfall", "last_text": "Spend your Snowflakes and claim the road before the snow stops."},
}
## Lantern Night (the third big event, for the New Year by the moon: February 6, 2027 falls on
## its double weekend). Its own crypt (the Lantern Rooftops, Floors.LANTERN), rule (the Dragon
## Dance), skeletons and boss: Ninelink, a dragon of nine links of bone, broken one by one.
const LANTERN := {
	"id": "lantern",
	"name": "LANTERN NIGHT",
	"start": "2027-01-29",
	"days": 14,
	"theme": 12,   # Floors.LANTERN
	"boss": "D",
	"guards": "KL",
	"color": Color(1.0, 0.6, 0.24),
	"gold": Color(1.0, 0.82, 0.42),
	"story": "When the year turns, the dead hang lanterns on the crypt's roofs, and the bone dragon comes to dance.",
	"chapters": [
		{"name": "FIRST LANTERNS", "day": 1, "text": "The Lantern Night run opens, and the Dragon Hunt's First Lantern and Red Street.", "tiers": 2},
		{"name": "THE LONG DANCE", "day": 6, "text": "Fireworks and Dragon Gate open. Double lanterns on New Year's weekend!", "tiers": 4},
		{"name": "NEW YEAR", "day": 11, "text": "Every lantern is lit. Ninelink at full power.", "tiers": 5},
	],
	# Saturday and Sunday, Feb 6-7: the New Year itself.
	"double": [9, 10],
	"words": {"shard": "Paper Lantern", "shards": "Paper Lanterns", "unit": "lanterns", "casket": "Red Envelope",
		"caskets": "Red Envelopes", "hunt": "Dragon Hunt", "foe": "Ninelink", "Foe": "Ninelink",
		"set": "Lantern Night set", "pass_set": "Jade Dragon set", "rule": "Dragon Dance", "top": "New Year",
		"music": "dragon", "ruler": "The Last Dance of the Year", "guardian": "Guardian of the Lantern Rooftops",
		"down": "Break every link!", "over": "The lanterns are out: Lantern Night is over.", "fallen": "Ninelink has fallen!",
		"kills": "Dragons broken",
		"rise_title": "Lantern Night has begun!", "rise_text": "Lanterns are lit on the crypt's roofs for 14 days. The bone dragon dances tonight.",
		"last_title": "Last night of the lanterns", "last_text": "Spend your Paper Lanterns and claim the road before they go out."},
}
const LIST := [BLOOD_MOON, FROSTFALL, LANTERN]

## What event `e` calls a thing (its currency, chests, hunt, boss, set): see "words".
static func word(key: String, e: Dictionary = {}) -> String:
	if e.is_empty():
		e = ev()
	return str(e.get("words", BLOOD_MOON.words).get(key, BLOOD_MOON.words.get(key, key)))


## The event with id `id` (a look's "event"), the Blood Moon when unknown.
static func by_id(id: String) -> Dictionary:
	for e: Dictionary in LIST:
		if str(e.id) == id:
			return e
	return BLOOD_MOON


static func frost(e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return str(e.id) == "frostfall"


## Lantern Night (the New Year event).
static func lantern(e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return str(e.id) == "lantern"


## One of three things by whose event it is: the Blood Moon's, Frostfall's or Lantern Night's.
static func pick(moon: Variant, snow: Variant, lamp: Variant, e: Dictionary = {}) -> Variant:
	return snow if frost(e) else (lamp if lantern(e) else moon)


## Each event's own road, Pass row, hunt tiers and top hunt prize (version 243).
static func road(e: Dictionary = {}) -> Array:
	return pick(ROAD, FROST_ROAD, LANTERN_ROAD, e)


static func pass_road(e: Dictionary = {}) -> Array:
	return pick(PASS_ROAD, FROST_PASS_ROAD, LANTERN_PASS_ROAD, e)


static func tiers(e: Dictionary = {}) -> Array:
	return pick(TIERS, FROST_TIERS, LANTERN_TIERS, e)


static func top_look(e: Dictionary = {}) -> Array:
	return pick(ECLIPSE_LOOK, ["glow", "whiteout"], ["glow", "new_year"], e)


## Days before the start when the title shows what's coming.
const TEASE_DAYS := 7

## Moon Shards: a room cleared, an elite, a skeleton killed during a Moon Surge, a floor
## boss, the Queen. A full event run (3 floors) is worth about 200; a hunt win 35-95.
const ROOM_SHARDS := 3
const ELITE_SHARDS := 2
const SURGE_SHARDS := 1
const BOSS_SHARDS := 15
const QUEEN_SHARDS := 40
const RUN_FLOORS := 3
## (40-critic round 3, fix 3: "the Pass gives +50% snowflakes, a small paid edge in a free
## event") the Pass earns the same as everyone; its event perk is the winter set alone.
const PASS_BONUS := 0.0

## The Queen Hunt: straight to the Queen, with blessings to start, on one of five tiers.
## hp: the Queen's health; floor: how deep the hunt counts as (skeleton toughness);
## gifts: blessings to start with; shards: a win (half again for the day's first).
## Version 142: the top tiers were a 5-7 minute slog (the Queen's health grows with the
## floor too: Eclipse had 18,900). Now her health climbs evenly, about 1,600 / 2,800 / 4,100
## / 5,300 / 7,100, for fights of roughly 1 to 2 minutes; the floor still makes her hit harder.
## Version 689 (12-critic review of 686, fix 1: "both events are one template ... hunt tier names for
## each event"): each Hunt's tiers have names of their own, the moon waxing to its eclipse for
## the Queen, the winter deepening to its whiteout for Krampus; `short` under the ladder's crowns.
const TIERS := [
	{"name": "CRESCENT", "short": "CRESCENT", "hp": 0.75, "floor": 2, "gifts": 4, "shards": 35},
	{"name": "HALF MOON", "short": "HALF", "hp": 0.85, "floor": 3, "gifts": 5, "shards": 50},
	{"name": "FULL MOON", "short": "FULL", "hp": 0.8, "floor": 4, "gifts": 6, "shards": 65},
	{"name": "RED MOON", "short": "RED", "hp": 0.65, "floor": 5, "gifts": 7, "shards": 80},
	{"name": "ECLIPSE", "short": "ECLIPSE", "hp": 0.6, "floor": 6, "gifts": 8, "shards": 100},
]
## The Queen Hunt's own prize: a glow found nowhere else, for beating ECLIPSE once.
const ECLIPSE_LOOK := ["glow", "blood_eclipse"]
## Blessings never given as the Queen Hunt's starting gifts: they do little or nothing in a
## fight with one Queen (coins, hearts, the chain, Moon Surge shards).
const HUNT_NO_GIFT := ["greed", "magnet", "harvest", "links", "marrow", "shardhunter", "ossuary", "gifthunter",
		"lead_dance", "long_fuse", "lantern_keeper"]   # (the dance never comes to a boss room)

## The event road: 30 steps, about 2,400 shards in all (a couple of runs a day for the two
## weeks). kind: casket (n Moon Caskets), coins, drop (Bone Drops), lucky (Lucky Starts) or
## look (an event look: [slot, key] in HeroStyle.EXTRA).
const ROAD := [
	{"at": 40, "kind": "casket", "n": 1},
	{"at": 85, "kind": "coins", "n": 40},
	{"at": 130, "kind": "casket", "n": 1},
	{"at": 180, "kind": "drop", "n": 1},
	{"at": 230, "kind": "casket", "n": 1},
	{"at": 285, "kind": "coins", "n": 50},
	{"at": 340, "kind": "lucky", "n": 1},
	{"at": 400, "kind": "casket", "n": 1},
	{"at": 460, "kind": "coins", "n": 60},
	{"at": 525, "kind": "look", "look": ["outfit", "blood_moon"]},
	{"at": 595, "kind": "casket", "n": 1},
	{"at": 665, "kind": "drop", "n": 2},
	{"at": 740, "kind": "coins", "n": 75},
	{"at": 815, "kind": "casket", "n": 2},
	{"at": 895, "kind": "lucky", "n": 1},
	{"at": 975, "kind": "coins", "n": 100},
	{"at": 1060, "kind": "casket", "n": 1},
	{"at": 1145, "kind": "look", "look": ["head", "moon_crown"]},
	{"at": 1235, "kind": "drop", "n": 2},
	{"at": 1325, "kind": "casket", "n": 2},
	{"at": 1420, "kind": "coins", "n": 110},
	{"at": 1520, "kind": "lucky", "n": 2},
	{"at": 1620, "kind": "casket", "n": 1},
	{"at": 1725, "kind": "look", "look": ["glow", "moonlight"]},
	{"at": 1830, "kind": "coins", "n": 125},
	{"at": 1940, "kind": "drop", "n": 3},
	{"at": 2050, "kind": "casket", "n": 2},
	{"at": 2165, "kind": "coins", "n": 150},
	{"at": 2280, "kind": "casket", "n": 3},
	{"at": 2400, "kind": "look", "look": ["aura", "blood_moon"]},
]

## Version 219 (review 4 fix 26): the road's Crypt Pass row. Looks only (no coins, caskets
## or drops, so the event's economy is the same with or without it): the Silver Moon set,
## claimed with the Crypt Pass once the shards reach each step. A Pass bought late still
## claims every step already reached.
const PASS_ROAD := [
	{"at": 525, "kind": "look", "look": ["outfit", "silver_moon"]},
	{"at": 1725, "kind": "look", "look": ["glow", "silver_moon"]},
	{"at": 2400, "kind": "look", "look": ["aura", "silver_moon"]},
]

## Version 243: Frostfall's road. The same pace and prizes as the Blood Moon's (so the economy
## stays as reviewed), with Frost Gifts for caskets and its own set (version 244): the Yule
## Knit outfit, the Candle Crown, the Snowbound glow and the Snow Globe aura. Its Pass row is
## the Polar Night set (outfit, glow, aura).
const FROST_ROAD := [
	{"at": 40, "kind": "casket", "n": 1},
	{"at": 85, "kind": "coins", "n": 40},
	{"at": 130, "kind": "casket", "n": 1},
	{"at": 180, "kind": "drop", "n": 1},
	{"at": 230, "kind": "casket", "n": 1},
	{"at": 285, "kind": "coins", "n": 50},
	{"at": 340, "kind": "lucky", "n": 1},
	{"at": 400, "kind": "casket", "n": 1},
	{"at": 460, "kind": "coins", "n": 60},
	{"at": 525, "kind": "look", "look": ["outfit", "yule_knit"]},
	{"at": 595, "kind": "casket", "n": 1},
	{"at": 665, "kind": "drop", "n": 2},
	{"at": 740, "kind": "coins", "n": 75},
	{"at": 815, "kind": "casket", "n": 2},
	{"at": 895, "kind": "lucky", "n": 1},
	{"at": 975, "kind": "coins", "n": 100},
	{"at": 1060, "kind": "casket", "n": 1},
	{"at": 1145, "kind": "look", "look": ["head", "candle_crown"]},
	{"at": 1235, "kind": "drop", "n": 2},
	{"at": 1325, "kind": "casket", "n": 2},
	{"at": 1420, "kind": "coins", "n": 110},
	{"at": 1520, "kind": "lucky", "n": 2},
	{"at": 1620, "kind": "casket", "n": 1},
	{"at": 1725, "kind": "look", "look": ["glow", "snowbound"]},
	{"at": 1830, "kind": "coins", "n": 125},
	{"at": 1940, "kind": "drop", "n": 3},
	{"at": 2050, "kind": "casket", "n": 2},
	{"at": 2165, "kind": "coins", "n": 150},
	{"at": 2280, "kind": "casket", "n": 3},
	{"at": 2400, "kind": "look", "look": ["aura", "snow_globe"]},
]
const FROST_PASS_ROAD := [
	{"at": 525, "kind": "look", "look": ["outfit", "polar_night"]},
	{"at": 1725, "kind": "look", "look": ["glow", "polar_night"]},
	{"at": 2400, "kind": "look", "look": ["aura", "polar_night"]},
]
## The Krampus Hunt: the Queen Hunt's tiers, and from tier III up Krampus learns more
## (krampus.gd: Bell Toll from III, a second avalanche from IV, the storm all fight in
## WHITEOUT).
const FROST_TIERS := [
	{"name": "FIRST FROST", "short": "FROST", "hp": 0.75, "floor": 2, "gifts": 4, "shards": 35},
	{"name": "SNOWDRIFT", "short": "DRIFT", "hp": 0.85, "floor": 3, "gifts": 5, "shards": 50},
	{"name": "ICE STORM", "short": "STORM", "hp": 0.8, "floor": 4, "gifts": 6, "shards": 65},
	{"name": "DEEP WINTER", "short": "WINTER", "hp": 0.65, "floor": 5, "gifts": 7, "shards": 80},
	{"name": "WHITEOUT", "short": "WHITEOUT", "hp": 0.6, "floor": 6, "gifts": 8, "shards": 100},
]
## Lantern Night's road: the same pace and prizes again (the economy stays as reviewed), with Red
## Envelopes for caskets and its own set (LanternLooks): the Lion Dance outfit, the Dance Lion
## worn as a hood, the Lantern Light glow and the Dragon Dance aura. Its Pass row is the Jade
## Dragon set (outfit, glow, aura).
const LANTERN_ROAD := [
	{"at": 40, "kind": "casket", "n": 1},
	{"at": 85, "kind": "coins", "n": 40},
	{"at": 130, "kind": "casket", "n": 1},
	{"at": 180, "kind": "drop", "n": 1},
	{"at": 230, "kind": "casket", "n": 1},
	{"at": 285, "kind": "coins", "n": 50},
	{"at": 340, "kind": "lucky", "n": 1},
	{"at": 400, "kind": "casket", "n": 1},
	{"at": 460, "kind": "coins", "n": 60},
	{"at": 525, "kind": "look", "look": ["outfit", "lion_dance"]},
	{"at": 595, "kind": "casket", "n": 1},
	{"at": 665, "kind": "drop", "n": 2},
	{"at": 740, "kind": "coins", "n": 75},
	{"at": 815, "kind": "casket", "n": 2},
	{"at": 895, "kind": "lucky", "n": 1},
	{"at": 975, "kind": "coins", "n": 100},
	{"at": 1060, "kind": "casket", "n": 1},
	{"at": 1145, "kind": "look", "look": ["head", "lion_head"]},
	{"at": 1235, "kind": "drop", "n": 2},
	{"at": 1325, "kind": "casket", "n": 2},
	{"at": 1420, "kind": "coins", "n": 110},
	{"at": 1520, "kind": "lucky", "n": 2},
	{"at": 1620, "kind": "casket", "n": 1},
	{"at": 1725, "kind": "look", "look": ["glow", "lanterns"]},
	{"at": 1830, "kind": "coins", "n": 125},
	{"at": 1940, "kind": "drop", "n": 3},
	{"at": 2050, "kind": "casket", "n": 2},
	{"at": 2165, "kind": "coins", "n": 150},
	{"at": 2280, "kind": "casket", "n": 3},
	{"at": 2400, "kind": "look", "look": ["aura", "paper_dragon"]},
]
const LANTERN_PASS_ROAD := [
	{"at": 525, "kind": "look", "look": ["outfit", "jade_dragon"]},
	{"at": 1725, "kind": "look", "look": ["glow", "jade_dragon"]},
	{"at": 2400, "kind": "look", "look": ["aura", "jade_dragon"]},
]
## The Dragon Hunt: from tier III up Ninelink learns more (bone_dragon.gd).
const LANTERN_TIERS := [
	{"name": "FIRST LANTERN", "short": "FIRST", "hp": 0.75, "floor": 2, "gifts": 4, "shards": 35},
	{"name": "RED STREET", "short": "STREET", "hp": 0.85, "floor": 3, "gifts": 5, "shards": 50},
	{"name": "FIREWORKS", "short": "SPARKS", "hp": 0.8, "floor": 4, "gifts": 6, "shards": 65},
	{"name": "DRAGON GATE", "short": "GATE", "hp": 0.65, "floor": 5, "gifts": 7, "shards": 80},
	{"name": "NEW YEAR", "short": "NEW YEAR", "hp": 0.6, "floor": 6, "gifts": 8, "shards": 100},
]


static func pass_claimed(cfg: ConfigFile, i: int, e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return bool(cfg.get_value(section(e), "pass_%d" % i, false)) or has_look(cfg, pass_road(e)[i].look[0], pass_road(e)[i].look[1])


## Pass row steps reached and not claimed (none without the Crypt Pass).
static func pass_ready(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	if not Store.owned():
		return 0
	var n := 0
	for i in pass_road(e).size():
		if shards(cfg, e) >= int(pass_road(e)[i].at) and not pass_claimed(cfg, i, e):
			n += 1
	return n


static func claim_pass(cfg: ConfigFile, i: int, e: Dictionary = {}) -> Dictionary:
	if e.is_empty():
		e = ev()
	if i < 0 or i >= pass_road(e).size() or not Store.owned() or pass_claimed(cfg, i, e) or shards(cfg, e) < int(pass_road(e)[i].at):
		return {}
	var s: Dictionary = pass_road(e)[i]
	cfg.set_value(section(e), "pass_%d" % i, true)
	give_look(cfg, s.look[0], s.look[1])
	return s


## Moon Caskets: weight out of 100, by rarity (drop_screen.gd shows them in the colours of
## the blessing cards, and Mythic in the event's own crimson).
const CASKETS := [
	{"id": "rare", "name": "RARE", "weight": 52, "color": Color(0.35, 0.9, 0.45)},
	{"id": "super", "name": "SUPER RARE", "weight": 28, "color": Color(0.35, 0.65, 1.0)},
	{"id": "epic", "name": "EPIC", "weight": 13, "color": Color(0.75, 0.4, 1.0)},
	{"id": "mythic", "name": "MYTHIC", "weight": 5, "color": Color(1.0, 0.25, 0.3)},
	{"id": "legendary", "name": "LEGENDARY", "weight": 2, "color": Color(1.0, 0.78, 0.25)},
]
## Every casket earned is kept (version 140; before, any past 20 were lost).
const MAX_CASKETS := 999

## Dec 23 2026: the test app (the APK, export feature "testapk"; never the Play build) can play an
## event before its date: Settings > Preview writes its id to a file, read once as the game opens.
## Its progress is kept apart, so the real event starts from nothing there too.
const PREVIEW_ID := "lantern"
const PREVIEW_FILE := "user://preview_event.txt"
static var previewing := _preview()


## Lab and robot: play this day (0 = the real date) of the event with this id (`eday=N`
## and `eid=ID`); every other event is then far off.
static var forced_day := int(_arg("eday=", "9" if previewing != "" else "0"))
static var forced_id := _arg("eid=", previewing if previewing != "" else "blood_moon")

static func can_preview() -> bool:
	return OS.has_feature("testapk") or "testapk" in OS.get_cmdline_user_args()


static func _preview() -> String:
	if not can_preview() or not FileAccess.file_exists(PREVIEW_FILE):
		return ""
	return PREVIEW_ID


static func set_preview(on: bool) -> void:
	if not on:
		DirAccess.remove_absolute(PREVIEW_FILE)
		return
	var f := FileAccess.open(PREVIEW_FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(PREVIEW_ID)


## Version 243: read straight from the command line too, so screens built before the robot
## starts (the HUD) already belong to the event it plays.
static func _arg(key: String, default: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(key):
			return a.substr(key.length())
	return default


## The event the game is about now: the one on, or else the one coming, or else the last
## one that has started (the Blood Moon before any).
static func ev() -> Dictionary:
	var e := current()
	if e.is_empty():
		e = coming()
	if e.is_empty():
		e = LIST[0]
		for x: Dictionary in LIST:
			if day(x) >= 1:
				e = x
	return e


# ---------------------------------------------------------------- the calendar

static func _unix(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date)


## Day of event `e` today: 1 on its first day, 0 or less before it, past e.days after it.
static func day(e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	if forced_day != 0:
		return forced_day if str(e.id) == forced_id else -999
	return (_unix(Curses.today()) - _unix(e.start)) / 86400 + 1


## The event on now, or {}.
static func current() -> Dictionary:
	for e: Dictionary in LIST:
		var d := day(e)
		if d >= 1 and d <= int(e.days):
			return e
	return {}


static func active() -> bool:
	return not current().is_empty()


## The next event within TEASE_DAYS of starting, or {}.
static func coming() -> Dictionary:
	for e: Dictionary in LIST:
		var d := day(e)
		if d <= 0 and d > -TEASE_DAYS:
			return e
	return {}


## Seconds until the event on now ends (or the coming one starts).
static func seconds_left(e: Dictionary) -> int:
	var d := day(e)
	# Seconds since today's event day started (07:00 UTC).
	var into := clampi(TrustClock.now() - (_unix(Curses.today()) + Curses.DAY_START_HOURS * 3600), 0, 86400)
	if d <= 0:
		return (1 - d) * 86400 - into
	return (int(e.days) - d + 1) * 86400 - into


## "6d 4h", "3h 20m", "12m".
static func time_text(s: int) -> String:
	s = maxi(s, 0)
	if s >= 86400:
		return "%dd %dh" % [s / 86400, (s % 86400) / 3600]
	if s >= 3600:
		return "%dh %dm" % [s / 3600, (s % 3600) / 60]
	return "%dm" % maxi(1, s / 60)


## The chapter on now (0, 1, 2).
static func chapter(e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var d := day(e)
	var c := 0
	for i in e.chapters.size():
		if d >= int(e.chapters[i].day):
			c = i
	return c


static func chapter_info(e: Dictionary = {}) -> Dictionary:
	if e.is_empty():
		e = ev()
	return e.chapters[chapter(e)]


## The Eclipse: the last chapter, when the moon goes black.
static func eclipse(e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return chapter(e) == e.chapters.size() - 1


## Days until the next chapter (0 in the last one).
static func days_to_next_chapter(e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var c := chapter(e)
	if c + 1 >= e.chapters.size():
		return 0
	return int(e.chapters[c + 1].day) - day(e)


static func double_today(e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return e.double.has(day(e))


## Shards for `n` earned: doubled on double days (the same with or without the Crypt Pass).
static func boosted(n: int, owned: bool, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var m := (2.0 if double_today(e) else 1.0) * (1.0 + PASS_BONUS if owned else 1.0)
	return roundi(n * m)


# ---------------------------------------------------------------- the save

static func section(e: Dictionary = {}) -> String:
	if e.is_empty():
		e = ev()
	return "event_" + str(e.id) + ("_preview" if previewing == str(e.id) else "")


static func shards(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	return int(cfg.get_value(section(e), "shards", 0))


static func add_shards(cfg: ConfigFile, n: int, e: Dictionary = {}) -> void:
	if e.is_empty():
		e = ev()
	if n > 0:
		cfg.set_value(section(e), "shards", shards(cfg, e) + n)
		# Past the road's end, a bonus Moon Casket for every BONUS_EVERY shards more.
		# Version 217 (review 3 fix #2): at most one bonus casket a day. Any more wait for a
		# later day (the event paid more coins than the whole Armory and Vault).
		var due := bonus_earned(cfg, e) - int(cfg.get_value(section(e), "bonus_given", 0))
		if due > 0 and Curses.today() > str(cfg.get_value(section(e), "bonus_day", "")):
			add_caskets(cfg, 1, e)
			cfg.set_value(section(e), "bonus_given", int(cfg.get_value(section(e), "bonus_given", 0)) + 1)
			cfg.set_value(section(e), "bonus_day", Curses.today())


## Version 135: the road ends at 2,400 shards, which a keen player reaches in the first
## week. After it, every BONUS_EVERY shards more is a bonus Moon Casket, so the second week
## still pays. Version 217: 400 (was 150), at most one a day (add_shards).
const BONUS_EVERY := 400


static func road_end(e: Dictionary = {}) -> int:
	var r := road(e)
	return int(r[r.size() - 1].at)


## Bonus caskets earned past the road's end.
static func bonus_earned(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	return maxi(0, shards(cfg, e) - road_end(e)) / BONUS_EVERY


## Shards to the next bonus casket (0 before the road's end).
static func to_next_bonus(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var over := shards(cfg, e) - road_end(e)
	if over < 0:
		return 0
	return BONUS_EVERY - over % BONUS_EVERY


## Version 218: the bonus casket line, true to the one-a-day cap ("in N shards" counted to
## a casket that could not come until tomorrow).
static func bonus_line(cfg: ConfigFile, e: Dictionary = {}) -> String:
	if e.is_empty():
		e = ev()
	var due := bonus_earned(cfg, e) - int(cfg.get_value(section(e), "bonus_given", 0))
	if str(cfg.get_value(section(e), "bonus_day", "")) >= Curses.today():
		# (hard-pass fix 2: on the last day there is no tomorrow; the ones still due are paid
		# with the rest when the event closes, in settle)
		if day(e) >= int(e.days):
			return "more bonus %s pay out as the event ends" % word("caskets", e)
		return "next bonus %s tomorrow" % word("casket", e)
	if due > 0:
		return "a bonus %s waits: win any %s" % [word("casket", e), word("unit", e)]
	return "next bonus %s in %d %s" % [word("casket", e), to_next_bonus(cfg, e), word("unit", e)]


static func caskets(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	return int(cfg.get_value(section(e), "caskets", 0))


static func add_caskets(cfg: ConfigFile, n: int, e: Dictionary = {}) -> void:
	if e.is_empty():
		e = ev()
	cfg.set_value(section(e), "caskets", clampi(caskets(cfg, e) + n, 0, MAX_CASKETS))


# ---------------------------------------------------------------- the road

static func claimed(cfg: ConfigFile, i: int, e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return bool(cfg.get_value(section(e), "got_%d" % i, false))


static func ready_count(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var s := shards(cfg, e)
	var n := 0
	for i in road(e).size():
		if s >= int(road(e)[i].at) and not claimed(cfg, i, e):
			n += 1
	return n + pass_ready(cfg, e)


## The first step not reached yet (road().size() when the road is done).
static func next_index(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var s := shards(cfg, e)
	var r := road(e)
	for i in r.size():
		if s < int(r[i].at):
			return i
	return r.size()


static func progress(cfg: ConfigFile, e: Dictionary = {}) -> float:
	if e.is_empty():
		e = ev()
	var i := next_index(cfg, e)
	var r := road(e)
	if i >= r.size():
		return 1.0
	var from := 0 if i == 0 else int(r[i - 1].at)
	return clampf(float(shards(cfg, e) - from) / float(int(r[i].at) - from), 0.0, 1.0)


## (40-critic round 3, fix 5: "I can't find the Frostfall prize outfits: the event screen is
## story text") the next look on the road not reached or found yet: [step index, step], or
## [-1, {}] once every look is the player's.
static func next_look(cfg: ConfigFile, e: Dictionary = {}) -> Array:
	if e.is_empty():
		e = ev()
	var r := road(e)
	var s := shards(cfg, e)
	for i in r.size():
		var st: Dictionary = r[i]
		if str(st.kind) == "look" and s < int(st.at) and not has_look(cfg, st.look[0], st.look[1]):
			return [i, st]
	return [-1, {}]


## "Yule Knit outfit" for the next look's step (`short`: "Yule Knit"), or "".
static func next_look_name(cfg: ConfigFile, short := false, e: Dictionary = {}) -> String:
	var nl := next_look(cfg, e)
	if int(nl[0]) < 0:
		return ""
	var st: Dictionary = nl[1]
	return HeroStyle.item_name("rogue", st.look[0], st.look[1]) if short else step_text(st, e)


static func step_text(s: Dictionary, e: Dictionary = {}) -> String:
	match str(s.kind):
		"casket":
			return word("casket", e) if int(s.n) == 1 else "%d %s" % [int(s.n), word("caskets", e)]
		"drop":
			return "Bone Drop" if int(s.n) == 1 else "%d Bone Drops" % int(s.n)
		"lucky":
			return "Lucky Start" if int(s.n) == 1 else "%d Lucky Starts" % int(s.n)
		"look":
			return HeroStyle.item_label("rogue", s.look[0], s.look[1])
	return "%s coins" % Hud.thousands(int(s.n))


## Version 145 (round 2 review): a Legendary Moon Casket can hand out a set look before
## the road gets to it. That road step then pays this many coins instead of nothing.
const EARLY_LOOK_COINS := 250   # version 213: halved with the other event coins


## What road step `i` pays: the step itself, or coins in place of a look already found.
static func step_for(cfg: ConfigFile, i: int, e: Dictionary = {}) -> Dictionary:
	var s: Dictionary = road(e)[i]
	if str(s.kind) == "look" and has_look(cfg, s.look[0], s.look[1]):
		return {"at": s.at, "kind": "coins", "n": EARLY_LOOK_COINS, "early": s.look}
	return s


## Claims road step `i` into `cfg` (the caller adds coins, which it holds). Returns the
## step, or {} if it can't be claimed.
static func claim(cfg: ConfigFile, i: int, e: Dictionary = {}) -> Dictionary:
	if e.is_empty():
		e = ev()
	if i < 0 or i >= road(e).size() or claimed(cfg, i, e) or shards(cfg, e) < int(road(e)[i].at):
		return {}
	var s := step_for(cfg, i, e)
	cfg.set_value(section(e), "got_%d" % i, true)
	match str(s.kind):
		"casket":
			add_caskets(cfg, int(s.n), e)
		"drop":
			Drops.add(cfg, int(s.n))
		"lucky":
			cfg.set_value(Drops.SECTION, "lucky", Drops.lucky(cfg) + int(s.n))
		"look":
			give_look(cfg, s.look[0], s.look[1])
	return s


## Version 135: an event that has ended pays out, once, what was left on it: every road
## prize reached but not claimed, and the Moon Caskets not opened (50 coins each, as the
## casket screen is gone with the event). Writes into `cfg` (the caller adds the coins, which
## it holds, and saves). Returns {name, coins, prizes, caskets}, or {} if nothing was left.
static func settle(cfg: ConfigFile) -> Dictionary:
	for e: Dictionary in LIST:
		if day(e) <= int(e.days) or not cfg.has_section(section(e)) or bool(cfg.get_value(section(e), "settled", false)):
			continue
		# version 212 (critic fix #9): only on Google's clock, or well after the end, so a
		# phone clock moved past the end doesn't close the event for good
		if not TrustClock.confirmed and day(e) <= int(e.days) + TrustClock.SETTLE_OFFLINE_DAYS:
			continue
		cfg.set_value(section(e), "settled", true)
		var coins := 0
		var prizes := 0
		for i in road(e).size():
			var st := claim(cfg, i, e)
			if not st.is_empty():
				prizes += 1
				if st.kind == "coins":
					coins += int(st.n)
		for i in pass_road(e).size():
			if not claim_pass(cfg, i, e).is_empty():
				prizes += 1
		var n := caskets(cfg, e)
		cfg.set_value(section(e), "caskets", 0)
		# Hard-pass fix 2: bonus caskets earned but held back by the one-a-day rule were lost
		# at the end; they pay as unopened ones do.
		var due := maxi(0, bonus_earned(cfg, e) - int(cfg.get_value(section(e), "bonus_given", 0)))
		if due > 0:
			cfg.set_value(section(e), "bonus_given", int(cfg.get_value(section(e), "bonus_given", 0)) + due)
			n += due
		coins += n * 20   # v218: was 50, with the casket coins halved
		if prizes + n > 0:
			return {"name": e.name, "over": word("over", e), "coins": coins, "prizes": prizes, "caskets": n, "casket": word("casket", e), "casket_n": word("caskets", e)}
	return {}


# ---------------------------------------------------------------- event looks

const LOOK_SECTION := "event_looks"


static func has_look(cfg: ConfigFile, slot: String, key: String) -> bool:
	return bool(cfg.get_value(LOOK_SECTION, slot + "/" + key, false))


static func give_look(cfg: ConfigFile, slot: String, key: String) -> void:
	cfg.set_value(LOOK_SECTION, slot + "/" + key, true)


## The event set's looks not found yet, in road order: [[slot, key]].
static func missing_looks(cfg: ConfigFile, e: Dictionary = {}) -> Array:
	var out := []
	for s: Dictionary in road(e):
		if s.kind == "look" and not has_look(cfg, s.look[0], s.look[1]):
			out.append(s.look)
	return out


# ---------------------------------------------------------------- Moon Caskets

## Opens one waiting casket: rolls it and writes the prize into `cfg` (the caller adds the
## coins). Returns what drop_screen.gd shows: {tier, name, color, coins, kind, text, ...}.
static func open_casket(cfg: ConfigFile, rng: RandomNumberGenerator = null, e: Dictionary = {}) -> Dictionary:
	if e.is_empty():
		e = ev()
	if caskets(cfg, e) <= 0:
		return {}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var roll := rng.randi_range(1, 100)
	var i := 0
	for k in CASKETS.size():
		roll -= int(CASKETS[k].weight)
		i = k
		if roll <= 0:
			break
	var t: Dictionary = CASKETS[i]
	var out := {"tier": [1, 2, 3, 4, 4][i], "name": t.name, "color": t.color, "coins": 0, "kind": "coins", "text": "", "casket": true}
	cfg.set_value(section(e), "caskets", caskets(cfg, e) - 1)
	cfg.set_value(section(e), "opened", int(cfg.get_value(section(e), "opened", 0)) + 1)
	# Version 213 (hardest review fix #16): casket coins halved. The event paid ~5,450 coins,
	# more than the whole Armory and Vault (5,275), in two weeks.
	# Version 218 (review 4): halved again, with the road's coin steps (1,425 -> 710): a
	# typical player still got about 6,900 coins' worth, more than every power upgrade.
	match str(t.id):
		"rare":
			out.coins = 15
			add_shards(cfg, 15, e)
			out.text = "+15 COINS\n+15 %s" % word("shards", e).to_upper()
		"super":
			if rng.randi_range(0, 1) == 0:
				Drops.add(cfg, 1)
				out.coins = 15
				out.text = "BONE DROP\n+15 COINS"
			else:
				out.coins = 40
				add_shards(cfg, 25, e)
				out.text = "+40 COINS\n+25 %s" % word("shards", e).to_upper()
		"epic":
			Drops.add(cfg, 1)
			out.coins = 55
			add_shards(cfg, 40, e)
			out.text = "BONE DROP\n+55 COINS\n+40 %s" % word("shards", e).to_upper()
		"mythic":
			Drops.add(cfg, 2)
			cfg.set_value(Drops.SECTION, "lucky", Drops.lucky(cfg) + 1)
			out.coins = 90
			out.text = "2 BONE DROPS\nLUCKY START\n+90 COINS"
		"legendary":
			# The next piece of the event set, early; once all are found, a fortune.
			var miss := missing_looks(cfg, e)
			if miss.is_empty():
				out.coins = 400
				add_shards(cfg, 100, e)
				out.text = "+400 COINS\n+100 %s" % word("shards", e).to_upper()
			else:
				var look: Array = miss[0]
				give_look(cfg, look[0], look[1])
				var id := str(cfg.get_value("heroes", "selected", "rogue"))
				var picks := HeroStyle.picks(cfg, id)
				for slot: String in HeroStyle.PASS_SLOTS:
					if picks.get(slot, "") == HeroStyle.pass_key(slot):
						picks[slot] = ""
				picks[look[0]] = look[1]
				out.kind = "look"
				out.look = look
				out.preview = HeroStyle.dressed(Heroes.get_hero(id), picks)
				out.hero = id
				out.text = "NEW LOOK: %s\nThe %s, early! Find it in Style." % [HeroStyle.item_label(id, look[0], look[1]), word("set", e)]
	return out


## What a casket can hold, for the "?" on the casket screen: [[name, chance, prize]].
static func casket_odds(e: Dictionary = {}) -> Array:
	var prizes := ["15 coins and 15 %s" % word("unit", e), "A Bone Drop, or 40 coins", "A Bone Drop and 55 coins",
		"2 Bone Drops, a Lucky Start and 90 coins", "A %s look, early" % word("set", e).trim_suffix(" set")]
	var out := []
	for i in CASKETS.size():
		out.append([CASKETS[i].name, int(CASKETS[i].weight), prizes[i]])
	return out


# ---------------------------------------------------------------- the Queen Hunt

## Tiers open now: by chapter, and each needs the one before beaten once.
static func tiers_open(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	var n := int(chapter_info(e).tiers)
	var beaten := best_tier(cfg, e)
	return mini(n, beaten + 1)


## The highest tier ever beaten (0 = none).
static func best_tier(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	return int(cfg.get_value(section(e), "best_tier", 0))


## Whether tier `t` (1-5) was beaten today: the day's first win pays a casket too.
## Version 213: a win saved on a later date (a clock moved forward, then back) counts too.
static func won_today(cfg: ConfigFile, t: int, e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return str(cfg.get_value(section(e), "won_%d" % t, "")) >= Curses.today()


## A hunt won on tier `t`: saves it and returns {shards, casket} (shards before boosts).
static func record_hunt(cfg: ConfigFile, t: int, e: Dictionary = {}) -> Dictionary:
	if e.is_empty():
		e = ev()
	var first := not won_today(cfg, t, e)
	if first:
		cfg.set_value(section(e), "won_%d" % t, Curses.today())
	cfg.set_value(section(e), "best_tier", maxi(best_tier(cfg, e), t))
	cfg.set_value(section(e), "hunts", int(cfg.get_value(section(e), "hunts", 0)) + 1)
	var n := int(tiers(e)[t - 1].shards)
	var casket := false
	if not first:
		n = roundi(n / 3.0)   # version 217: a repeat win on a tier the same day pays a third
	if first:
		n = roundi(n * 1.5)
		# Version 216 (review 2 fix #1): one Hunt casket a day on any tier (it was one per tier
		# per day: about 50 caskets over the event, more coins than the whole Armory and Vault).
		if casket_ready(cfg, "hunt", e):
			casket = true
			cfg.set_value(section(e), "hunt_casket_day", Curses.today())
			add_caskets(cfg, 1, e)
	return {"shards": n, "casket": casket}


## Version 216: true while today's Moon Casket of `kind` ("hunt" or "run") is still to be had.
static func casket_ready(cfg: ConfigFile, kind: String, e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	return Curses.today() > str(cfg.get_value(section(e), kind + "_casket_day", ""))


## Version 216: the event run's casket, once a day. Returns true if it was given.
static func claim_run_casket(cfg: ConfigFile, e: Dictionary = {}) -> bool:
	if e.is_empty():
		e = ev()
	if not casket_ready(cfg, "run", e):
		return false
	cfg.set_value(section(e), "run_casket_day", Curses.today())
	add_caskets(cfg, 1, e)
	return true


## Event runs played and the Queen's defeats, for the event screen.
static func queen_kills(cfg: ConfigFile, e: Dictionary = {}) -> int:
	if e.is_empty():
		e = ev()
	return int(cfg.get_value(section(e), "queen_kills", 0))
