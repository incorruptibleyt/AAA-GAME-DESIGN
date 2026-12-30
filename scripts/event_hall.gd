class_name EventHall
extends RefCounted
## An event's own hall (build 984): on a light event's run the long hall of every floor is that
## event's place, with its own foe at the far end of it. The Bone Feast has the Feast Hall and
## the Glutton (feast_hall.gd); Hunter's Week has the Wildwood and the Bone Stag
## (hunt_hall.gd). The game asks here, and the event of this run answers.

static var kind := ""               # "feast", "hunt": the room being built, or stood in, is that hall
static var foe: HallFoe = null      # its foe, once the gate has opened


static func on() -> bool:
	return kind != ""


## The next room is a long hall (`hall`) or not: this run's event makes it its own.
static func open(hall: bool) -> void:
	kind = "" if not hall else "feast" if FeastHall.due() else "hunt" if HuntHall.due() else ""
	foe = null
	FeastHall.open(kind == "feast")
	HuntHall.open(kind == "hunt")
	Floors.own = FeastHall.LOOK if kind == "feast" else HuntHall.LOOK if kind == "hunt" else {}


## Back at the title: the crypt's own look again.
static func forget() -> void:
	open(false)
	FeastHall.forget()
	HuntHall.forget()


static func layout(far: Array, near: Array) -> Array:
	return HuntHall.layout(far, near) if kind == "hunt" else FeastHall.layout(far, near)


static func title() -> String:
	return "The Wildwood" if kind == "hunt" else "The Feast Hall"


## In "X WON: pick two blessings!".
static func won() -> String:
	return "HUNT" if kind == "hunt" else "FEAST"


## In "X: pick one more blessing!".
static func place() -> String:
	return "WILDWOOD" if kind == "hunt" else "FEAST HALL"


## Skeletons in each wave past the gate.
static func pack() -> int:
	return HuntHall.PACK if kind == "hunt" else FeastHall.PACK


## Whether another wave should come after this one (the `n`th past the gate).
static func more(n: int) -> bool:
	var least: int = (HuntHall.WAVES if kind == "hunt" else FeastHall.WAVES)[0]
	var most: int = (HuntHall.WAVES if kind == "hunt" else FeastHall.WAVES)[1]
	return n < least or (n < most and is_instance_valid(foe) and not foe.dead)


## The gate opened: its foe leaves his place at the far end (his stand-in there, `seat`) and
## lands on this side of it. `rate`: the damage a second this hero dealt in the hall's near
## part. He is as tough as that hero needs for the fight to last, as a boss's armor is
## (boss_armor.gd): never a two-second foe for a strong hero, nor a five-minute one for a weak one.
static func begin(room: Room, rate: float) -> void:
	var hunt := kind == "hunt"
	var from := Room.cell_to_world(4, 2)
	var seat := room.get_node_or_null("HallSeat")
	if seat != null:
		from = (seat as Node3D).global_position
		seat.queue_free()
	foe = Game.spawn_enemy("H" if hunt else "E", from) as HallFoe
	if foe._bar != null:
		foe._bar.queue_free()   # (his health is at the top of the screen)
		foe._bar = null
	foe.fit(rate * (HuntHall.AIM if hunt else FeastHall.AIM) * (0.8 if Game.newcomer_mult() < 1.0 else 1.0))
	var x := clampf(Game.hero.global_position.x, -2.0, 2.0) if Game.hero else 0.0
	var z: float = room.gate_z() - (4.4 if hunt else 3.4)
	if Game.hero:
		z = maxf(z, minf(Game.hero.global_position.z - (6.4 if hunt else 5.2), Room.HALF_L - 6.0))   # (in front of a hero who hangs back)
	foe.come_in(Vector3(x, 0, z))
	Game.show_mini_foe(foe)
	Game.hud.banner(foe.display_name().to_upper(), foe.boss_color().lerp(Color(1, 0.9, 0.7), 0.4))
