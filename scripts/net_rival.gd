class_name NetRival
extends Race.Rival
## A real rival, online (net_race.gd). It looks like the bot Rival to the rest of the game
## (progress, room, falls, surges, the boss, the finish), but every step comes from the
## other phone through the race server instead of a plan.

var net_legs := 0
var net_frac := 0.0
var events: Array[String] = []
var won_by_server := false   # the server says we won (the rival left or dropped out)
var away := false


func _init() -> void:
	online = true
	skill = "medium"
	ends = [0.0, 0.0, 0.0, 0.0, 0.0]


func plan(_rng: RandomNumberGenerator) -> void:
	pass   # nothing to plan: the rival is a person


## Advances the rival's clock and hands over what the server said happened, one at a time:
## "down", "up", "surge", "boss", "finish" (they crossed the line first), "won" (they
## left), "away", "back", "void" or "".
func tick(dt: float) -> String:
	if not done():
		clock += dt
	if stun > 0.0:
		stun -= dt
	if down > 0.0:
		down -= dt
		if down <= 0.0:
			return "up"
	if events.is_empty():
		return ""
	var e: String = events.pop_front()
	match e:
		"down":
			down = Race.DOWN_TIME + 1.0
			falls += 1
		"up":
			down = 0.0
		"surge":
			surge_in = 0.0
		"boss":
			net_legs = maxi(net_legs, Race.LEGS - 1)
			net_frac = 0.0
		"finish":
			net_legs = Race.LEGS
			net_frac = 0.0
		"won":
			won_by_server = true
		"rival_away":
			away = true
			return "away"
		"rival_back":
			away = false
			return "back"
	return e


func done() -> bool:
	return net_legs >= Race.LEGS


func progress() -> float:
	if done():
		return float(Race.LEGS)
	return minf(float(Race.LEGS), net_legs + clampf(net_frac, 0.0, 0.97))


## When the rival reaches place `p`, guessed from its speed so far (for AHEAD / BEHIND).
func time_at(p: float) -> float:
	var at := progress()
	var per := clock / maxf(at, 0.25) if at > 0.05 else 25.0
	return clock + (p - at) * per
