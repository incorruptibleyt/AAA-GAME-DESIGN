extends RefCounted
## Dec 24 2026 (hard review of build 968, fix 1, Jesse: "Longer rooms, fewer stops"): a room's
## fight took about 11 s and then the run stopped for a blessing and a door, so a floor was
## half menus, and every room was the same 9 x 15 cells. A floor now has four rooms before its
## boss, not five, made of the same five layouts:
##   1. a usual room (easy)
##   2. a usual room (medium)
##   3. the LONG HALL: two rooms joined end to end (easy near, medium far) with a gate across
##      the middle that opens in the middle of the fight
##   4. a usual room (hard)
## and one of rooms 2 and 4 is a WIDE COURT, two cells wider. Doors come after rooms 1 and 3.
## Waves keep coming until a room has lasted about ROOM_TIME, however strong the hero is: a
## strong run gets more waves, and a new player gets the three they always had.
## The tutorial, the Crypt Race, the Weekly Crypt, Quick Play, Boss Rush, a rematch and the
## Queen Hunt keep their own rooms. A run saved by an older build finishes its floor as it was.

const ROOMS := 4            # before the boss
const HALL := 2             # which room (from 0) is the hall
const DOORS_AFTER := [0, 2] # the rooms followed by two doors
## Winning the last room brings a hurt hero back up to this much health before the boss.
const BOSS_DOOR_HEALTH := 0.75

## Seconds of fighting aimed for: a usual room, floor 1's first room, and a hall's two parts.
const ROOM_TIME := 19.5
const FIRST_TIME := 14.0
const HALL_TIME := [10.5, 12.5]
## Waves, fewest and most: a usual room, floor 1's first two rooms, and each part of a hall.
const WAVES := [3, 6]
const FIRST_WAVES := [2, 5]
const HALL_WAVES := [2, 4]
## A wave this many times as long as its whole room should be: the room ends a wave sooner.
const DRAG := 1.1
## The Daily Crypt is the same for everyone: always this many (a hall: each part).
const DAILY_WAVES := 5
const DAILY_HALL := [3, 3]

## What a skeleton is worth, in points and in coins: [in the waves every room has, in the waves
## that only come because a strong hero cleared those quickly]. A floor has 13 of the first kind
## where it had 15, so a slower hero earns what they did and a strong one a little more, and
## old best scores stay fair.
const POINTS := [1.0, 0.2]
const COINS := [1.2, 0.6]

## The gate row across a hall: a low wall from each side to a pillar, and the gate between.
const GATE := "WW#GGG#WW"
## What stands or lies in a layout's cell, other than open floor and skeletons.
const GROUND := "#bcWoO^P=SB"


## Whether a floor's rooms (Game._run) are a long floor's.
static func is_long(run: Array) -> bool:
	return run.size() == ROOMS + 1 and is_hall(run[HALL])


## A hall is kept as its two layouts one under the other, the far one first.
static func is_hall(layout: Array) -> bool:
	return layout.size() == Layouts.ROWS * 2


## A floor's five dealt layouts (two easy, two medium, one hard) as its four rooms.
static func rooms(dealt: Array) -> Array:
	return [dealt[0], dealt[2], (dealt[3] as Array) + (dealt[1] as Array), dealt[4]]


## The same for the layouts' names (run reports).
static func names(ids: Array) -> Array:
	return [ids[0], ids[2], "%s | %s" % [ids[1], ids[3]], ids[4]]


## Which room of the floor is the wide court: the second or the fourth.
static func wide_room(plan_seed: int, floor_num: int) -> int:
	return 1 if (plan_seed / 3 + floor_num) % 2 == 0 else 3


## Two rooms joined into one hall: the far one's content rows, a clear row, the gate, a clear
## row and the near one's rows down to where the hero comes in.
static func join(far: Array, near: Array) -> Array:
	var out: Array = far.slice(0, 11)
	out.append(".".repeat(Layouts.COLUMNS))
	out.append(GATE)
	var first := ""
	for ch in str(near[2]):
		first += "." if GROUND.contains(ch) else ch
	# (the skeletons of the two rows left out stand guard at the gate)
	for ch: String in kinds(near.slice(0, 2)):
		for col: int in [4, 1, 7, 2, 6, 0, 8, 3, 5]:
			if first[col] == ".":
				first = first.substr(0, col) + ch + first.substr(col + 1)
				break
	out.append(first)
	out.append_array(near.slice(3, Layouts.ROWS))
	_mend(out)
	return out


## `layout` two cells wider: what lies along a side wall (a pit, a low wall, a belt) runs on
## to the new wall; what stands against it moves out with it.
static func widen(layout: Array) -> Array:
	var out := []
	for row: String in layout:
		var a := row[0]
		var b := row[row.length() - 1]
		var mid := row.substr(1, row.length() - 2)
		out.append(_edge(a, true) + mid + _edge(b, false))
	return out


static func _edge(ch: String, left: bool) -> String:
	if ch in ["P", "=", "W", "B"]:
		return ch + ch
	if ch != "." and not GROUND.contains(ch):
		return "." + ch if left else ch + "."   # (skeletons stay where the screen shows them)
	return ch + "." if left else "." + ch


## A long piece ("S") takes two cells, one under the other; one cut in half goes.
static func _mend(out: Array) -> void:
	for col in Layouts.COLUMNS:
		var row := 0
		while row < out.size():
			if (out[row] as String)[col] != "S":
				row += 1
				continue
			var end := row
			while end + 1 < out.size() and (out[end + 1] as String)[col] == "S":
				end += 1
			if (end - row + 1) % 2 == 1:
				var bad := end if row > 0 and row < 11 else row
				var line: String = out[bad]
				out[bad] = line.substr(0, col) + "." + line.substr(col + 1)
			row = end + 1


## The skeletons in a layout, one letter each.
static func kinds(layout: Array) -> Array:
	var out := []
	for row: String in layout:
		for ch in row:
			if ch in ["m", "w", "a", "g", "x", "t", "s"]:
				out.append(ch)
	return out


## Whether the wave about to be sent (the `n`th of this part, `t` seconds in) should be its last.
static func last(n: int, t: float, aim: float, least: int, most: int) -> bool:
	if n < least:
		return drags(n, t, aim)
	if n >= most:
		return true
	return t + 1.5 * t / float(maxi(n - 1, 1)) >= aim


## Dec 25 2026 (Jesse: "Bugs and fixes whole game"): one wave has taken as long as the whole room
## should, so the next is the last, even short of the fewest. A hero without upgrades who starts
## on floor 8 or 9 fought over a minute for each room. (The Daily has no aim: always all of them.)
static func drags(n: int, t: float, aim: float) -> bool:
	return n >= 2 and aim > 0.0 and t >= aim * DRAG


## Where a wave climbs out, so it is not always the same scatter: how well `p` suits `form`
## (the lowest are taken). "any" anywhere, "front" a pack ahead of the hero, "sides" along
## both walls, "ring" close round them.
const FORMS := ["any", "front", "sides", "ring"]

static func suits(form: String, p: Vector3, hero: Vector3, half_w: float) -> float:
	match form:
		"front":
			return absf(p.x) * 0.5 + absf((hero.z - p.z) - 7.0)
		"sides":
			return (half_w - absf(p.x)) * 2.0 + maxf(p.distance_to(hero) - 9.0, 0.0)
		"ring":
			return absf(p.distance_to(hero) - 5.6)
	return 0.0
