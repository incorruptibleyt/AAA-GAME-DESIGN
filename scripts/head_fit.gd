class_name HeadFit
extends SkeletonModifier3D
## Build 982 (13 of the thirty new players: "the dragon skull is so big it hides my whole
## hero", "a giant egg with horns"): the fight camera looks steeply down, so a big hat, hood or
## crown was all there was to see of the hero. In a fight the head and what is on it are drawn
## smaller, just enough for the hero's shoulders, arms and weapon to show; in the tavern, the
## menus and on the win screen the look is its full size.

## How much of the screen each head look covers from the fight camera (square metres, on the
## Knight), as measured on the models. Looks that aren't here are small enough as they are.
const AREA := {"jade_helm": 2.10, "lion_head": 2.09, "antlers": 2.03, "abyss_hood": 1.91, "plague_hat": 1.89, "bloom_hood": 1.82,
	"mage_hood": 1.79, "wolf_hood": 1.67, "star_hood": 1.64, "storm_halo": 1.4, "prism_crown": 1.60, "bat_hood": 1.59, "aurora_crown": 1.55,
	"phantom_horns": 1.55, "yeti_hood": 1.51, "storm_hood": 1.42, "dragon_skull": 1.70, "bone_crown": 1.35, "shade_helm": 1.33, "feast_hat": 1.30, "stag_hood": 1.30,
	"sprint_helm": 1.16, "cinder_crown": 1.13, "yule_hat": 1.10, "race_helm": 1.10, "toxic_hood": 0.99, "ghost_hood": 0.94}
## (the dragon skull is one solid dome, 1.39 measured: it hides more than horns that size)
const HERO_K := {"rogue": 1.4, "knight": 1.0, "barbarian": 1.05, "mage": 0.87, "warden": 1.18}
const ROOM := 0.95     # what a plain helmet covers
const LEAST := 0.62
const SPEED := 1.6

var fit := 1.0
var base := 1.0   # the run's own head size (Hero.HEAD_BIG)
var now := 1.0
var bone := -1


## The size of `id`'s head in a fight, in this style (HeroStyle.dressed).
static func size_for(id: String, style: Dictionary) -> float:
	var worst := 0.0
	for k: String in style.get("extras", []):
		worst = maxf(worst, float(AREA.get(k, 0.0)))
	if worst <= 0.0:
		return 1.0
	return clampf(sqrt(ROOM / (worst * float(HERO_K.get(id, 1.0)))), LEAST, 1.0)


## Fits the head of `v`, a hero dressed in `look`, for fights.
static func put(v: CharacterVisual, look: Dictionary) -> void:
	var style: Dictionary = look.get("style", {})
	var k := size_for(str(style.get("id", "")), style)
	if k > 0.97 or v._model == null:
		return
	var skel := Art._find_skeleton(v._model)
	var b := skel.find_bone("head") if skel else -1
	if b < 0:
		return
	var m := HeadFit.new()
	m.fit = k
	m.bone = b
	m.base = float(((look.get("shape", {}) as Dictionary).get("scale", {}) as Dictionary).get("head", 1.0))
	skel.add_child(m)
	m.now = k if in_run() else 1.0


static func in_run() -> bool:
	return Game._lobby < 0.5 and not Game.state in [Game.State.TITLE, Game.State.VICTORY]


func _process_modification_with_delta(delta: float) -> void:
	now = move_toward(now, fit if in_run() else 1.0, delta * SPEED)
	var s := get_skeleton()
	if s != null:
		s.set_bone_pose_scale(bone, Vector3.ONE * now * base)
