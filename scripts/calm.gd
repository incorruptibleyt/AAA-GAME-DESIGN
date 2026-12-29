class_name Calm
## Build 982 (thirty new players, 28 of them: "I can't see my own hero in the big fights"):
## how packed the fight is right now, 0 (quiet) to 1 (packed), and what steps back as it fills
## up so the hero, the skeletons and the danger marks stay in front:
##   the hero's own shots: shorter, softer trails (the shot itself stays as it was)
##   damage numbers: fewer and smaller, neighbours add up into one
##   sparks: softer
##   the things of an Aura and the Rogue's shadows: smaller and paler
## With one or two shots in the air nothing changes: a first bolt is as chunky as ever.
## Settings > Calm fights keeps it at 1 all the time.

const SHOTS := Vector2(3.0, 12.0)   # own shots in the air: from here on, and packed
const FOES := Vector2(5.0, 16.0)    # skeletons awake
const IN := 2.5                     # how fast it steps back, and comes forward again (a second)
const OUT := 0.6

static var busy := 0.0
static var always := false
static var _seen := 0   # own shots that moved since the last count


## Each of the hero's shots says it is there, every frame.
static func shot() -> void:
	_seen += 1


static func tick(delta: float, foes: int, fighting: bool) -> void:
	var want := 0.0
	if fighting:
		want = 1.0 if always else clampf(maxf(inverse_lerp(SHOTS.x, SHOTS.y, float(_seen)), inverse_lerp(FOES.x, FOES.y, float(foes)) * 0.7), 0.0, 1.0)
	_seen = 0
	if want == busy:
		return
	busy = move_toward(busy, want, delta * (IN if want > busy else OUT))
	U.set_busy(busy)


## How long and how bright the hero's shot trails are.
static func trail() -> float:
	return 1.0 - 0.5 * busy
