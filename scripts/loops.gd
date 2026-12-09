class_name Loops
## Endless loops (Crypt Pass). Below the free floors the crypt comes round again in loops
## of five floors. After each loop's last boss the player either banks the run (and gets
## a coin bonus) or descends into the next loop. Going deeper, they pick one Omen out of
## three: Omens stack, each makes the crypt harder in one way and adds to the score.
## Every loop is also a little darker.

const FLOORS := 5
## Banking a run at the end of a loop pays the run's coins again, plus a quarter more
## for every Omen braved.
const BANK_BONUS := 1.0
const OMEN_BANK := 0.25
## Each Omen adds this much to the score multiplier.
const OMEN_SCORE := 0.25
## Rerolls handed out between loops (along with full health).
const LOOP_REROLLS := 2

## Version 241 (whole-game review fix 12): all seven used to be numbers (10% faster, 30% less
## healing, a faster chain drain...). Three now change the rules of a room instead:
## Graves (a fallen skeleton's grave bursts with spikes a moment later), the Stalker (a
## shade you can't hurt comes for you while you stand still, stalker.gd) and Night (the crypt goes
## dark and only the hero's lantern lights it). Haste and Ash are gone; Night keeps its id.
## 40-critic review of 759, fix 4 ("all three Omen cards say +25% score: they read as one"):
## each Omen now has its own danger (1-3 skulls) and its own reward: the harder ones pay more
## score, and Gold pays in coins instead. "score" is its score share (+0.40 = +40%).
const OMENS := [
	{"id": "graves", "title": "Omen of Graves", "text": "Fallen skeletons burst into bone spikes", "short": "Graves burst", "danger": 2, "score": 0.3},
	{"id": "stalker", "title": "Omen of the Stalker", "text": "A shade you can't hurt creeps up while you stand still", "short": "A shade hunts you", "danger": 3, "score": 0.4},
	{"id": "night", "title": "Omen of Night", "text": "The crypt goes dark: only your lantern lights it", "short": "The crypt goes dark", "danger": 3, "score": 0.4},
	{"id": "bones", "title": "Omen of Bones", "text": "Skeletons have {0}% more health", "n": [25], "short": "Foes +{0}% health", "danger": 1, "score": 0.2},
	{"id": "blades", "title": "Omen of Blades", "text": "Skeletons hit {0}% harder", "n": [25], "short": "Foes hit {0}% harder", "danger": 2, "score": 0.3},
	{"id": "horde", "title": "Omen of the Horde", "text": "One more skeleton every wave", "short": "One more foe each wave", "danger": 1, "score": 0.2},
	{"id": "gold", "title": "Omen of Gold", "text": "Twice the elites", "n": [50], "danger": 2, "score": 0.1},
]


## An Omen's own score share (+0.4 for +40%).
static func score_of(id: String) -> float:
	return float(get_omen(id).get("score", OMEN_SCORE))


## The score all the Omens in play add, each as many times as it was picked.
static func score_total(omens: Dictionary) -> float:
	var t := 0.0
	for id in omens:
		t += score_of(str(id)) * int(omens[id])
	return t


## Loop 1 is floors 1-5, loop 2 is floors 6-10, and so on.
static func loop_of(floor_num: int) -> int:
	return (maxi(floor_num, 1) - 1) / FLOORS + 1


## True on the last floor of a loop (5, 10, 15...).
static func loop_end(floor_num: int) -> bool:
	return floor_num % FLOORS == 0


## Version 675 (12-critic review of 662, fix 3): an Omen's numbers live in its "n" list,
## shown in its words as {0} and read by the game from the same list.
static func pct(id: String, i := 0) -> float:
	var n: Array = get_omen(id).get("n", [])
	if i >= n.size():
		push_error("omen %s has no number %d" % [id, i])
		return 0.0
	return float(n[i]) / 100.0


static func words(o: Dictionary, short := false) -> String:
	return str(o.get("short", o.get("text", "")) if short else o.get("text", "")).format(o.get("n", []))


static func get_omen(id: String) -> Dictionary:
	for o: Dictionary in OMENS:
		if o.id == id:
			return o
	return {}


## Three different Omens to choose from.
static func choices() -> Array:
	var pool := OMENS.duplicate()
	pool.shuffle()
	return pool.slice(0, 3)


## How many Omens are in play in total.
static func total(omens: Dictionary) -> int:
	var n := 0
	for id in omens:
		n += int(omens[id])
	return n


## "Bones x2, Haste" for the run report and the Omen screen.
static func names(omens: Dictionary) -> String:
	var parts := []
	for id in omens:
		var title: String = get_omen(id).get("title", id).trim_prefix("Omen of ").trim_prefix("the ")
		parts.append(title + (" x%d" % omens[id] if int(omens[id]) > 1 else ""))
	return ", ".join(parts)
