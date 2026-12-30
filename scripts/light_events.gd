class_name LightEvents
## Round-6 fix 6 ("reasons to come back": the keeping critics found nothing new to play in
## month two, after Frostfall). A light event: one week long, one every two weeks from
## Christmas Day, made from parts the game already has, so each needs no new art:
##
##   * three Daily rule cards and one Curse, on for any run started from the event's screen
##     (a normal run otherwise: its floors, saves, CONTINUE and records);
##   * a five-step road filled by the rooms cleared in those runs: coins, Bone Drops, and at
##     the end a named look (a drop-only look the player may not have found yet).
##
## The big events (events.gd) take over the whole game for two weeks; a light event is a
## chip on the title and its own small screen. It never runs while a big event is on.
## Everything runs offline by the date, at 07:00 UTC like the Daily Crypt (Curses.today).

const SECTION := "light"
const FIRST := "2026-12-25"   # the day after Frostfall ends
const EVERY := 14   # days from one light event's start to the next
const DAYS := 7
const TEASE_DAYS := 7   # (the whole gap: the title says when the next one begins)

## The road: rooms cleared with the event's rules on.
const STEPS := [
	{"at": 5, "kind": "coins", "n": 150},
	{"at": 12, "kind": "drop", "n": 1},
	{"at": 20, "kind": "coins", "n": 300},
	{"at": 30, "kind": "drop", "n": 1},
	{"at": 45, "kind": "look"},
]
## The looks only a light event gives (HeroStyle.EXTRA, "light"), kept apart from the Bone Drop's
## (Drops counts those).
const LOOK_SECTION := "light_looks"
## A look already found pays this instead.
const LOOK_COINS := 600

## The events in turn. "rules": three Daily rule cards (Curses.DAILY_RULES ids), "curse": one
## Curse (never a pair Curses.CLASHES forbids), "look": [slot, key] of a drop-only look
## (HeroStyle.EXTRA, "drop"); no dyes (a recolour isn't a prize worth a week). Build 975: or an
## outfit of its own (EXTRA, "light") that nothing else gives; "scene": the picture its screen
## opens on (LightScene), "news": what is new in its runs, [picture, heading, words].
const THEMES := [
	{"id": "bone_feast", "name": "BONE FEAST", "color": Color(1.0, 0.78, 0.4),
		"story": "The dead throw a feast: more skeletons, more coins, twice the elites, and hearts that heal double.",
		"rules": ["swarm", "rich", "hearty"], "curse": "gilded", "look": ["outfit", "feast_lord"],
		"scene": "feast", "play": "JOIN THE FEAST", "news": [
			["res://art/ui/bosses/Glutton.png", "THE GLUTTON", "Third room of every floor. He eats the skeletons you fell and grows, so step on their bones first."],
			["res://art/ui/feast_plate.png", "FILL YOUR PLATE", "The dead drop food. Eat six dishes and you turn giant for a few seconds."]]},
	{"id": "hunters_week", "name": "HUNTER'S WEEK", "color": Color(0.55, 0.95, 0.5),
		"story": "Elites roam every hall, each worth triple points. Free rerolls and a longer Chain to hunt them.",
		"rules": ["hunt", "dice", "longlinks"], "curse": "restless", "look": ["outfit", "hunt_master"],
		"scene": "hunt", "play": "JOIN THE HUNT", "news": [
			["res://art/ui/bosses/BoneStag.png", "THE BONE STAG", "Third room of every floor. Make it charge into a tree, then hit it while its antlers are stuck."],
			["res://art/ui/hunt_horn.png", "THE HUNTING HORN", "Elites and Jackalopes fill it, but Jackalopes run from you. Full, it calls ghost hounds that hunt with you."]]},
	{"id": "glass_nights", "name": "GLASS NIGHTS", "color": Color(0.62, 0.55, 1.0),
		"story": "You hit half again as hard, but you break like glass and the Chain burns out fast.",
		"rules": ["glass", "quick", "hearty"], "curse": "fragile", "look": ["glow", "eclipse"]},
	{"id": "viper_week", "name": "VIPER WEEK", "color": Color(0.75, 1.0, 0.25),
		"story": "Venom in the bones: the dead run wild and every kill scores double, but your special costs health.",
		"rules": ["frenzy", "longlinks", "dice"], "curse": "blood", "look": ["glow", "venom"]},
	{"id": "phantom_week", "name": "PHANTOM WEEK", "color": Color(0.6, 1.0, 0.95),
		"story": "Your special charges fast and elites score triple, but each blessing pick has only two cards.",
		"rules": ["quick", "hunt", "hearty"], "curse": "narrow", "look": ["head", "phantom_horns"]},
	{"id": "deep_water", "name": "DEEP WATER", "color": Color(0.35, 0.75, 1.0),
		"story": "Treasure washes in: more coins and harder hits, but the dead move fast to guard it.",
		"rules": ["rich", "glass", "longlinks"], "curse": "restless", "look": ["glow", "abyss"]},
]

## Rooms cleared in a light event's run since the last save (Game banks them with its coins).
static var pending := 0
## LAB: a light event number to treat as on today (-1: by the date).
static var forced := -1


static func _unix(date: String) -> int:
	return Time.get_unix_time_from_datetime_string(date)


## Light event `n` (0 the first): {n, id, name, story, color, rules, curse, look, start}.
static func get_n(n: int) -> Dictionary:
	if n < 0:
		return {}
	var t: Dictionary = (THEMES[n % THEMES.size()] as Dictionary).duplicate()
	t.n = n
	t.start = Time.get_date_string_from_unix_time(_unix(FIRST) + n * EVERY * 86400)
	return t


## Days since light event `n` began (0 on its first day).
static func _day_of(n: int, date := "") -> int:
	if date == "":
		date = Curses.today()
	return (_unix(date) - _unix(str(get_n(n).start))) / 86400


## The light event on today, or {} (none while a big event is on).
static func current(date := "") -> Dictionary:
	if forced >= 0:
		return get_n(forced)
	if Events.active():
		return {}
	if date == "":
		date = Curses.today()
	var since := (_unix(date) - _unix(FIRST)) / 86400
	if _unix(date) < _unix(FIRST):
		return {}
	var n := since / EVERY
	if since - n * EVERY < DAYS:
		return get_n(n)
	return {}


## A big event (events.gd) is on that day: no light event then.
static func big_on(date: String) -> bool:
	for e: Dictionary in Events.LIST:
		var d := (_unix(date) - _unix(str(e.start))) / 86400 + 1
		if d >= 1 and d <= int(e.days):
			return true
	return false


static func live() -> bool:
	return not current().is_empty()


static func live_n(n: int) -> bool:
	return n >= 0 and int(current().get("n", -1)) == n


## The next light event to begin, within TEASE_DAYS, or {}.
static func coming(date := "") -> Dictionary:
	if forced >= 0 or not current(date).is_empty():
		return {}
	if date == "":
		date = Curses.today()
	var since := (_unix(date) - _unix(FIRST)) / 86400
	var n := 0 if since < 0 else since / EVERY + 1
	var e := get_n(n)
	var wait := (_unix(str(e.start)) - _unix(date)) / 86400
	return e if wait > 0 and wait <= TEASE_DAYS else {}


## Seconds until light event `e` ends (or, before it, begins).
static func seconds_left(e: Dictionary) -> int:
	var into := clampi(TrustClock.now() - (_unix(Curses.today()) + Curses.DAY_START_HOURS * 3600), 0, 86400)
	var d := _day_of(int(e.n))
	if forced >= 0:
		d = 0
	if d < 0:
		return -d * 86400 - into
	return (DAYS - d) * 86400 - into


## The run's rules: the three rule cards, then the Curse.
static func rules(e: Dictionary) -> Array:
	return (e.rules as Array) + [str(e.curse)]


static func name_of(n: int) -> String:
	return str(get_n(n).get("name", ""))


## "Bone Feast"
static func title(e: Dictionary) -> String:
	return str(e.get("name", "")).capitalize().replace("Hunter S", "Hunter's")


## The same inside a sentence: "the Bone Feast", but "Hunter's Week".
static func the(e: Dictionary) -> String:
	var t := title(e)
	return t if "'" in t else "the " + t


# ---------------------------------------------------------------- the road

static func rooms(cfg: ConfigFile, n: int) -> int:
	return int(cfg.get_value(SECTION, "%d_rooms" % n, 0))


static func claimed(cfg: ConfigFile, n: int) -> Array:
	var c: Array = cfg.get_value(SECTION, "%d_claimed" % n, [])
	# (build 975: whoever claimed the Bone Feast's old last prize, the Bone Mask that Bone Drops
	# give too, can claim the outfit that took its place)
	var e := get_n(n)
	var last := STEPS.size() - 1
	if c.has(last) and own_look(e) and not look_owned(cfg, e):
		return c.filter(func(i: int) -> bool: return i != last)
	return c


## Event `e`'s look at the road's end is an outfit of its own (nothing else gives it).
static func own_look(e: Dictionary) -> bool:
	return HeroStyle.extra(str(e.look[0]), str(e.look[1])).has("light")


static func has_look(cfg: ConfigFile, slot: String, key: String) -> bool:
	return bool(cfg.get_value(LOOK_SECTION, slot + "/" + key, false))


## The theme with id `id` (a look's "light"), the first when unknown.
static func theme(id: String) -> Dictionary:
	for t: Dictionary in THEMES:
		if str(t.id) == id:
			return t
	return THEMES[0]


## The event `id` is on, or the next to begin (its look can be seen in Style then).
static func near(id: String) -> bool:
	var e := current()
	return str((coming() if e.is_empty() else e).get("id", "")) == id


## Rooms counted in `pending` go to light event `n` (the run's own, even if it ended mid-run).
static func bank(cfg: ConfigFile, n: int) -> void:
	if pending <= 0 or n < 0:
		pending = 0
		return
	cfg.set_value(SECTION, "%d_rooms" % n, rooms(cfg, n) + pending)
	pending = 0
	# old events' counts go (the two before the last are kept)
	for k: String in cfg.get_section_keys(SECTION):
		var kn := k.get_slice("_", 0).to_int()
		if kn < n - 2:
			cfg.erase_section_key(SECTION, k)


## Steps reached and not claimed, while the event is on.
static func ready_count(cfg: ConfigFile, e: Dictionary) -> int:
	if e.is_empty():
		return 0
	var r := rooms(cfg, int(e.n))
	var c := claimed(cfg, int(e.n))
	var k := 0
	for i in STEPS.size():
		if r >= int(STEPS[i].at) and not c.has(i):
			k += 1
	return k


## The look at the road's end: the event's own, or the coins if it was found already.
static func look_owned(cfg: ConfigFile, e: Dictionary) -> bool:
	var lk: Array = e.look
	return has_look(cfg, str(lk[0]), str(lk[1])) if own_look(e) else Drops.has_look(cfg, str(lk[0]), str(lk[1]))


## "Bone Mask" (its name on the selected hero), "+ hat" words by slot.
static func look_label(cfg: ConfigFile, e: Dictionary) -> String:
	var lk: Array = e.look
	return HeroStyle.item_label(Heroes.selected(cfg), str(lk[0]), str(lk[1]))


## Claims step `i` of light event `e` into `cfg`: a drop or a look goes in the save, coins are
## returned for the caller to add. {} if it can't be claimed. {kind, n, coins, look}.
static func claim(cfg: ConfigFile, e: Dictionary, i: int) -> Dictionary:
	if e.is_empty() or i < 0 or i >= STEPS.size():
		return {}
	var n := int(e.n)
	var c := claimed(cfg, n).duplicate()
	if c.has(i) or rooms(cfg, n) < int(STEPS[i].at):
		return {}
	c.append(i)
	cfg.set_value(SECTION, "%d_claimed" % n, c)
	var s: Dictionary = STEPS[i]
	match str(s.kind):
		"coins":
			return {"kind": "coins", "coins": int(s.n)}
		"drop":
			Drops.add(cfg, int(s.n))
			return {"kind": "drop", "n": int(s.n), "coins": 0}
		_:
			if look_owned(cfg, e):
				return {"kind": "coins", "coins": LOOK_COINS, "had": true}
			var lk: Array = e.look
			cfg.set_value(LOOK_SECTION if own_look(e) else Drops.LOOK_SECTION, "%s/%s" % [str(lk[0]), str(lk[1])], true)
			return {"kind": "look", "look": lk, "coins": 0}


## Build 968: a light event that is over pays what was reached and never claimed, like the big
## events (Events.settle). Before, a player who filled the road on its last evening and came
## back the next morning lost the look at its end. On Google's word only, or well after the
## end. {} if nothing was left; else {name, coins, prizes, look} (coins for the caller to add).
static func settle(cfg: ConfigFile) -> Dictionary:
	if forced >= 0 or not cfg.has_section(SECTION):
		return {}
	for k: String in cfg.get_section_keys(SECTION):
		if not k.ends_with("_rooms"):
			continue
		var n := k.get_slice("_", 0).to_int()
		var over := _day_of(n) - DAYS   # days since its last one (0: the day after)
		if over < 0 or (not TrustClock.confirmed and over < TrustClock.SETTLE_OFFLINE_DAYS):
			continue
		var e := get_n(n)
		var coins := 0
		var prizes := 0
		var look := ""
		for i in STEPS.size():
			var got := claim(cfg, e, i)
			if got.is_empty():
				continue
			prizes += 1
			coins += int(got.get("coins", 0))
			if str(got.kind) == "look":
				look = look_label(cfg, e)
		if prizes > 0:
			return {"name": title(e), "coins": coins, "prizes": prizes, "look": look}
	return {}
