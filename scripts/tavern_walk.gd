class_name TavernWalk
extends Node
## Walking round the Bone Tavern through the hero's eyes (Dec 22 2026, Jesse picked it over a
## camera behind the hero: "it has to be done well.. its where u spawn. I have controls to move
## around and pick what you wanna do"). The game opens with the hero coming in from the snow, or
## climbing back up out of the crypt after a run. The pad (tavern_pad.gd) walks, looks and
## names what is faced; everything in the room that answers is a spot here: the doors, the
## stairs and their signs, the MODES board, the trophies, the Feats, the fire, the cat, the
## barkeep, the resting heroes, the mirror and the front door. Game (game.gd) does what a spot
## asks for (Game._walk_use) and takes the camera from `pose`.

const EYE := 1.32               # the eyes over the floor (a person here is about 1.6 m)
const SPEED := 2.9              # m/s
const BACKWARD := 0.65          # of it, stepping back
const TURN := [1.1, 2.3]        # rad/s with the stick right over: at first, and once it is held there
const TURN_GROWS := 0.55        # seconds from the one to the other (a nudge is exact, a held push swings round)
const STRAIGHT := 14.0          # degrees off straight up that still walk dead ahead (a thumb is never quite straight)
static var turning := 1.0       # (Settings, Turning: slow, normal, fast)
const SOFT := 11.0              # how fast the feet and the turn pick up and stop (they jerked)
const SPIN := 4.4               # rad/s, the fastest the eyes turn by themselves (a quicker whip round is sickening)
const LOOK := 0.0027            # rad a pixel (at the menu's own scale; .0046 threw five first-time players past what they wanted)
const FLICK := 1.8              # times LOOK, for a quick swipe (slow ones stay exact)
const START := Vector3(0.0, 0, 4.25)   # (from 3.8 the MODES sign's end was off a tall screen)
const BODY := 0.32
# how far the feet may go (the doors' signs and the walls stay whole)
const WALL_X := BoneTavern.HALF_W - 0.5
const WALL_BACK := BoneTavern.BACK + 1.55
const WALL_FRONT := BoneTavern.FRONT_IN - 0.7
const HANDS_AT := {"r": Vector3(0.27, -0.6, -0.8), "l": Vector3(-0.27, -0.66, -0.8)}

var room: BoneTavern
var pad: TavernPad
var hero: Node3D
var pos := START                # (in the room's own space)
var yaw := 0.0                  # 0 looks at the hearth
var pitch := -0.03
var lift := 0.0                 # (the climb out of the stairs, and the way down)
var busy := false               # walking by itself: a tap, an arrival
var faced := ""                 # the spot in front of the hero
var arrived := false

var _spots := {}                # id -> {at, stand, title, verb, near, wide}
var _spots_age := 9.0
var _signs_n := -1
var _bob := 0.0
var _bob_k := 0.0
var _hands: Node3D
var _hands_for: Node
var _rest := 0.0
var _push := 0.0                # how long a doorway has been walked into
var _rise: Tween
var _seq := 0                   # (a new walk ends the one before)
var _note_at := Vector3.ZERO    # (where the message on the screen was read)
var _note_age := 0.0
var _told := ""                 # the trophy looked at just now, and the floor of its REMATCH (0: none)
var _told_floor := 0
var _told_age := 0.0
var _by_mirror := false
# (Dec 26 2026, Jesse: "Is there a way to make walk around controls easier to use and control")
var _vel := Vector3.ZERO
var _swing := 0.0               # how fast the stick is turning the eyes
var _held := 0.0                # how long it has been pushed over
var _glide := 0.0               # what is left of a swipe after the finger is up
var _pressed := 0.0             # how long it has been pushed against that stop
var _own_look := 9.0            # seconds since a finger moved the eyes: they are left where it put them
var _walked := 9.0              # seconds since the stick was let go
var _drawn := ""                # the thing the eyes are easing to
var _crossed := ""              # the last thing the eyes were on, and how long ago: let go just past it, they go back
var _crossed_age := 9.0
var _way_round := 0.0           # the side taken round what is in the way


func setup(tavern: BoneTavern, controls: TavernPad) -> void:
	room = tavern
	pad = controls
	pad.lefty = Game.hud.left_handed()
	pad.tapped.connect(_on_tap)
	pad.used.connect(func(): use(faced, true))
	pad.play_tapped.connect(func(): Game.hud.title_door("play"))


func _exit_tree() -> void:
	if is_instance_valid(_hands):
		_hands.queue_free()


# ---------------------------------------------------------------- the camera

## Taller screens see less to the sides, so they get a wider lens. (Dec 22, Jesse's recording on a
## screen nearly square: the FEATS sign was cut there; the lens narrows more slowly now.)
static func lens(vp: Vector2) -> float:
	return lerpf(76.0, 63.0, clampf((vp.x / maxf(vp.y, 1.0) - 0.46) / 0.7, -0.1, 1.0))


func pose() -> Transform3D:
	var sway := 0.02 * _bob_k * clampf(0.25 + Game.shake_scale * 0.75, 0.0, 1.0) * signf(Game.shake_scale)
	var p := pos + Vector3(0, EYE + lift + sin(_bob * 2.0) * sway, 0) + Vector3(cos(yaw), 0, -sin(yaw)) * sin(_bob) * sway * 0.7
	return room.global_transform * Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0)), p)


# ---------------------------------------------------------------- each frame (Game._tavern_update)

func update(delta: float) -> void:
	var open := Game.state == Game.State.TITLE and Game.hud.title_visible() and not Game.hud.covers_world()
	_spots_age += delta
	if not open:
		_spots_age = 9.0   # (a screen over the room: look again as soon as it shuts)
	elif _spots_age > 0.5 or room.stood.size() != _signs_n:
		_signs_n = room.stood.size()
		_spots_age = 0.0
		_list_spots()
	if open and not busy:
		_steer(delta)
	elif busy:
		pad.take_look()
	_face()
	_leave_note(delta)
	room.turn_bubbles(get_viewport().get_camera_3d())
	_reflect()
	_carry()
	_bob_k = move_toward(_bob_k, 1.0 if pad.stick.length() > 0.15 and not busy and open else 0.0, delta * 5.0)


## A message is about the thing it was read at: walk on, and it goes. (Jesse's recording: a Feat's
## words still hung over the HEROES door, and the barkeep's over the cat.)
func _leave_note(delta: float) -> void:
	if not pad.noting() or busy:
		_note_at = pos
		_note_age = 0.0
		return
	if pad.note_new:
		pad.note_new = false
		_note_at = pos
		_note_age = 0.0
	_note_age += delta
	if _note_age > 1.0 and pos.distance_to(_note_at) > 1.1:
		pad.end_note()


func _steer(delta: float) -> void:
	var k := get_viewport().get_visible_rect().size.x / 540.0
	var l := pad.take_look() / maxf(minf(k, 1.6), 0.6)
	_look_by(l, delta)
	var st := (pad.stick + Game.keyboard_move()).limit_length(1.0)
	var push := st.length()
	if push < 0.12:
		st = Vector2.ZERO
		push = 0.0
	_walked = 0.0 if push > 0.0 else _walked + delta
	# (one thumb does it all. Up walks dead ahead, a little off it too; to the side turns, on the spot)
	var off := absf(rad_to_deg(atan2(st.x, absf(st.y)))) if push > 0.0 else 0.0
	var over := smoothstep(STRAIGHT, 72.0, off) * push
	_held = _held + delta if over > 0.55 else 0.0
	var goal := -signf(st.x) * over * lerpf(TURN[0], TURN[1], smoothstep(0.0, TURN_GROWS, _held)) * turning
	var near := _draw_eyes(st, over, delta)
	if near != 0.0 and absf(near) < 0.4:
		goal *= lerpf(0.35, 1.0, absf(near) / 0.4)   # (the turn slows over a thing, so it is not swung past)
	var soft := 1.0 - exp(-SOFT * delta)
	_swing = lerpf(_swing, goal, soft)
	if absf(_swing) > 0.002:
		yaw += _swing * delta
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var fore := -st.y if st.y < 0.0 else -st.y * BACKWARD
	var room_left := _room_left(_drawn) if fore > 0.0 and over < 0.35 and _drawn != "" else 1.0
	_pressed = _pressed + delta if room_left < 0.5 else 0.0
	fore *= lerpf(room_left, 1.0, smoothstep(0.45, 0.8, _pressed))   # (still pushed: then on it goes)
	var v := (ahead * fore + side * st.x * 0.4 * smoothstep(0.2, 0.7, absf(st.y))) * SPEED
	_vel = _vel.lerp(v, soft)
	if push == 0.0 and _vel.length() < 0.05:
		_vel = Vector3.ZERO
		_way_round = 0.0
		return
	_bob += _vel.length() * delta * 2.6
	_step(delta)
	# (walked on into the open doorway of ARMORY or HEROES: in you go, no button needed)
	var way := "armory" if absf(pos.x + 1.8) < 0.6 else ("heroes" if absf(pos.x - 1.8) < 0.6 else "")
	if way != "" and pos.z < BoneTavern.BACK + 1.6 and ahead.z < -0.8 and st.y < -0.5 and over < 0.35 and _way_round == 0.0:
		_push += delta
		if _push > 0.25:
			_push = 0.0
			use(way)
	else:
		_push = 0.0
	# (the eyes come level again on the way, unless a finger is looking or a thing has them)
	if l == Vector2.ZERO and absf(st.y) > 0.4 and _drawn == "":
		pitch = lerpf(pitch, -0.03, 1.0 - exp(-1.1 * delta))


## How freely the feet still go toward the thing the eyes are on, 1 to 0: they stop where it is seen
## best (walked on, the MODES board or a face filled the whole screen). A doorway is walked through.
func _room_left(id: String) -> float:
	if id in ["armory", "heroes", "door"]:
		return 1.0
	var s: Dictionary = _spots[id]
	var far := Vector2(s.at.x - pos.x, s.at.z - pos.z).length()
	var best := Vector2(s.at.x - s.stand.x, s.at.z - s.stand.z).length()
	return smoothstep(0.62, 0.95, far / maxf(best, 0.4))


## A finger's drag. Slow, it is exact; quick, it goes further and the view glides on a little, so one
## swipe or two looks right round (it took three or four).
func _look_by(l: Vector2, delta: float) -> void:
	_own_look += delta
	if l != Vector2.ZERO:
		_own_look = 0.0
		var by := -l.x * LOOK * turning * lerpf(1.0, FLICK, smoothstep(700.0, 2400.0, l.length() / maxf(delta, 0.001)))
		yaw += by
		pitch = clampf(pitch - l.y * LOOK, -0.75, 0.8)
		_glide = lerpf(_glide, clampf(by / maxf(delta, 0.001), -SPIN * 0.75, SPIN * 0.75), 0.5)
	elif pad.looking() or pad.stick != Vector2.ZERO or absf(_glide) < 0.7:
		_glide = 0.0
	else:
		yaw += _glide * delta
		_glide *= exp(-5.0 * delta)


## Walking up to a thing, or stopping by one, the eyes ease onto it by themselves, so its button is
## there without any aiming. Never against a finger, nor while the stick turns away.
## Returns how far off it is (radians, + to the left), 0 for nothing near.
func _draw_eyes(st: Vector2, over: float, delta: float) -> float:
	var was := _drawn
	_drawn = ""
	_crossed_age += delta
	if faced != "":
		_crossed = faced
		_crossed_age = 0.0
	var still := st == Vector2.ZERO
	var back := _crossed if still and _crossed_age < 0.7 else ""
	if pad.looking() or _own_look < 0.8 or _walked > 0.9:
		return 0.0
	var best_c := INF
	var by := 0.0
	var up := 0.0
	for id: String in _spots:
		if float(_spots[id].near) < 0.0 or (pitch < 0.22 and id != back and (id.begins_with("plaque_") or id.begins_with("feat_") or id == "skull")):
			continue   # (what hangs high is for eyes already up)
		if not still and id in ["continue", "play", "quick", "start", "pass"]:
			continue   # (walked past, the signs by the stairs would pull the eyes down)
		var s: Dictionary = _spots[id]
		var d: Vector3 = s.at - (pos + Vector3(0, EYE, 0))
		var far := Vector2(d.x, d.z).length()
		if far > float(s.near) or far < 0.3 or not _in_front(s, pos):
			continue
		var off := wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI)
		if absf(off) > (1.0 if id == back else (0.62 if id == was else 0.5)):
			continue
		var c := absf(off) + far * 0.12 - (0.35 if id == back else (0.15 if id == was else 0.0))
		if c < best_c:
			best_c = c
			_drawn = id
			by = off
			up = clampf(atan2(d.y, far), -0.5, 0.45) * (0.6 if id in ["armory", "heroes", "modes", "keeper"] else 1.0)
	if _drawn == "":
		return 0.0
	if over > 0.4:   # (the thumb is turning: it knows where)
		_drawn = "" if signf(by) == signf(st.x) else _drawn
		return by
	yaw += clampf(by * (1.0 - exp(-(7.0 if still else 3.0) * delta)), -1.7 * delta, 1.7 * delta)
	pitch = lerpf(pitch, up, 1.0 - exp(-(6.0 if still else 3.0) * delta))
	return by


## One step. What stands in the way is walked round, by its nearer side (the feet stuck to it).
func _step(delta: float) -> void:
	var by := _vel * delta
	var to := clear(pos + by)
	var out := to - (pos + by)
	out.y = 0.0
	if out.length() < 0.0005 or (to - pos).length() > by.length() * 0.8:
		pos = to
		if out.length() < 0.0005:
			_way_round = 0.0
		return
	var along := Vector3(-out.z, 0, out.x).normalized()
	if _way_round == 0.0:
		var lean := along.dot(by.normalized())
		var ways := [0.0, 0.0]   # (how far on a step to either side would let the feet go)
		for i in 2:
			var from := clear(pos + along * (0.9 if i == 0 else -0.9))
			ways[i] = (clear(from + by.normalized() * 0.5) - from).dot(by.normalized())
		var side := (0 if lean > 0.0 else 1) if absf(lean) > 0.2 else (0 if ways[0] >= ways[1] else 1)
		if ways[side] < 0.35 and absf(lean) < 0.85 and ways[1 - side] >= 0.35:
			side = 1 - side   # (a dead end that way, as behind the MODES board: back out round the other)
		if ways[side] < 0.35:   # (a wall, the long bar: no way past, so no gliding along it)
			pos = to
			return
		_way_round = 1.0 if side == 0 else -1.0
	pos = clear(to + along * _way_round * by.length() * 0.85)


# what is walked round: [x, z, half width, half depth]
const SOLID := [
	[0.0, -4.0, 1.0, 1.05], [1.62, -1.9, 0.42, 0.13], [-4.35, -3.2, 2.0, 0.35], [4.45, -4.6, 1.25, 0.4],
	[-1.0, -0.6, 0.62, 0.5], [-1.0, -1.3, 0.85, 0.08],   # (the little signs by the stairs are stepped over)
	[-3.3, 1.2, 0.68, 0.46], [3.3, 1.0, 0.68, 0.46], [3.9, 3.5, 0.68, 0.46],
	[-5.4, -0.35, 0.5, 0.5], [-5.1, 4.55, 0.8, 0.45], [5.2, 4.45, 0.75, 0.5], [5.55, 0.35, 0.35, 0.5], [-6.0, -1.3, 0.25, 0.6],
]

## `p` moved out of the walls, the furniture and the people.
func clear(p: Vector3) -> Vector3:
	p.y = 0.0
	# (twice: what pushes off one thing can push into the next)
	for pass_n in 2:
		for c: Vector3 in room.people():
			var d := Vector2(p.x - c.x, p.z - c.z)
			if d.length() < 0.62:
				d = (d if d.length() > 0.01 else Vector2(0, 1)).normalized() * 0.62
				p.x = c.x + d.x
				p.z = c.z + d.y
		for b: Array in SOLID + room.stands():
			var dx: float = p.x - b[0]
			var dz: float = p.z - b[1]
			var ox: float = b[2] + BODY - absf(dx)
			var oz: float = b[3] + BODY - absf(dz)
			if ox <= 0.0 or oz <= 0.0:
				continue
			var to_x: float = p.x + ox * (1.0 if dx >= 0.0 else -1.0)
			var to_z: float = p.z + oz * (1.0 if dz >= 0.0 else -1.0)
			# (never out through the wall it stands against: a barrel in the corner did that)
			var x_ok := absf(to_x) <= WALL_X
			var z_ok := to_z >= WALL_BACK and to_z <= WALL_FRONT
			if x_ok and (ox < oz or not z_ok):
				p.x = to_x
			elif z_ok:
				p.z = to_z
			else:   # (a corner piece, come at from behind: out toward the middle)
				p.x = b[0] - signf(b[0]) * (b[2] + BODY)
		p.x = clampf(p.x, -WALL_X, WALL_X)
		p.z = clampf(p.z, WALL_BACK, WALL_FRONT)
	return p


# ---------------------------------------------------------------- what is in the room

func _list_spots() -> void:
	_spots.clear()
	var add := func(id: String, at: Vector3, stand: Vector3, title: String, verb: String, near := 2.0, wide := 0.5) -> void:
		_spots[id] = {"at": at, "stand": stand, "title": title, "verb": verb, "near": near, "wide": wide}
	var words := Game.hud.title_props()
	for p: Dictionary in words:
		var id: String = p.id
		if not room.stood.has(id):
			continue
		var foot: Vector3 = room.stood[id]
		var main: bool = room.is_main(id)
		var at := foot + Vector3(0, 0.34, 0)
		var verb: String = {"continue": "GO DOWN", "play": "GO DOWN" if main else ("NEW RUN" if str(p.look) != "armed" else "ABANDON?"), "quick": "QUICK RUN", "start": "CHANGE", "pass": "LOOK"}.get(id, "USE")
		var title: String = {"continue": "CONTINUE", "play": "THE CRYPT" if main else "START OVER", "quick": "2 MINUTES", "start": "STARTING FLOOR", "pass": "CRYPT PASS"}.get(id, "")
		add.call(id, at if not main else BoneTavern.CRYPT_IN + Vector3(0, 0.2, -0.3), foot + Vector3(sin(room.sign_turn(id)), 0, cos(room.sign_turn(id))) * 1.7 if not main else BoneTavern.CRYPT_IN + Vector3(0.1, 0, 1.75), title, verb, 2.6 if main else 2.3, 0.7 if main else 0.34)
	if room.hard_open:
		var lamp: Vector3 = room.lamp_place()
		add.call("hard", lamp + Vector3(0, 0.42, 0), lamp + Vector3(1.0, -lamp.y, 1.45), "HARD MODE: %s" % ("ON" if room.hard_on else "OFF"), "TURN OFF" if room.hard_on else "TURN ON", 2.4, 0.42)
	add.call("armory", Vector3(-1.8, 1.15, -4.9), Vector3(-1.62, 0, -2.2), "ARMORY", "GO IN", 3.2, 0.62)
	add.call("heroes", Vector3(1.8, 1.15, -4.9), Vector3(1.95, 0, -2.4), "HEROES", "GO IN", 3.1, 0.62)
	# (their hanging signs take a tap too: they are what is seen of a door from across the room)
	_spots.armory.sign = Vector3(-1.8, BoneTavern.SIGN_Y, -4.55)
	_spots.heroes.sign = Vector3(1.8, BoneTavern.SIGN_Y, -4.55)
	add.call("modes", BoneTavern.MODES_IN + Vector3(0, 0.9, 0.1), BoneTavern.MODES_IN + Vector3(-0.15, 0, 1.75), "OTHER WAYS TO PLAY", "READ", 2.6, 0.5)
	add.call("fire", Vector3(0, 0.5, -4.5), Vector3(-0.4, 0, -1.85), "THE FIRE", "STOKE", 3.1, 0.6)
	add.call("skull", BoneTavern.SKULL_AT, Vector3(-0.45, 0, -1.9), "THE CARVED SKULL", "ASK", 3.1, 0.3)
	add.call("cat", Vector3(-0.45, 1.5, -4.25), Vector3(-0.2, 0, -2.45), "THE CAT", "PET", 2.8, 0.42)
	add.call("keeper", Vector3(-2.5, 1.15, -3.75), Vector3(-2.2, 0, -1.65), "BARKEEP", "TALK", 2.8, 0.5)
	add.call("tally", BoneTavern.CHALK_AT, Vector3(-3.98, 0, -2.45), "THE TALLY", "RECORDS", 2.9, 0.75)
	add.call("mirror", Vector3(BoneTavern.HALF_W, 1.15, BoneTavern.MIRROR_Z), Vector3(4.2, 0, BoneTavern.MIRROR_Z), Heroes.hero_name(Heroes.get_hero(str(Game.hero.hero_id))).to_upper(), "MY LOOK", 2.8, 0.6)
	add.call("door", Vector3(0, 1.1, BoneTavern.FRONT_IN), Vector3(0, 0, 2.7), "THE WAY OUT", "OPEN", 3.0, 0.75)
	if room.has_book():
		add.call("book", BoneTavern.BOOK_IN + Vector3(0, 0.95, 0), BoneTavern.BOOK_IN + _aside(BoneTavern.BOOK_IN), "BOOK OF FORMS", "READ", 2.7, 0.46)
	if room.has_relic():
		add.call("relic", BoneTavern.RELIC_IN + Vector3(0, 0.95, 0), BoneTavern.RELIC_IN + _aside(BoneTavern.RELIC_IN), "RELICS", "CHOOSE", 2.7, 0.46)
	if room.feast != null:
		var tb := TavernFront.TABLES[2] as Vector3
		add.call("feast", tb + Vector3(0, 0.95, 0), tb + Vector3(-1.7, 0, 0.2), "BONE FEAST", "JOIN", 2.4, 0.6)
	for k: String in BoneTavern.TROPHIES:
		var c := room.plaque_place(k)
		if c != Vector3.INF:
			add.call("plaque_" + k, c, Vector3(clampf(c.x, -2.2, 0.85), 0, -1.6 if c.x < 1.0 else -2.25), DoorHall.boss_title(k).to_upper(), "LOOK", 4.0, 0.4)
	for id: String in room.feat_places():
		var c: Vector3 = room.feat_places()[id]
		add.call("feat_" + id, c, Vector3(clampf(c.x, 4.1, 4.8), 0, -2.1), str(Feats.get_feat(id).name).to_upper(), "LOOK", 3.2, 0.2)
	# (the whole cabinet: only for a tap from across the room, never faced)
	add.call("feats", BoneTavern.CABINET_AT + Vector3(0, 1.35, 0), Vector3(4.4, 0, -2.1), "FEATS", "LOOK", -1.0, 1.0)
	for g: Array in room.guest_places():
		add.call("guest_" + str(g[0]), g[1] + Vector3(0, 0.85, 0), g[1] + _toward(g[1]) * 1.65, Heroes.hero_name(Heroes.get_hero(str(g[0]))).to_upper(), "PLAY AS", 2.5, 0.45)


## Before a stand by the way in: the side it is turned to (BoneTavern._stand_in).
func _aside(at: Vector3) -> Vector3:
	return (Vector3(0, 0, 4.0) - at).normalized() * 1.95


## From a seat toward the room's open middle.
func _toward(at: Vector3) -> Vector3:
	return (Vector3(0.0, 0, 1.2) - at).normalized()


## The spot being faced: near enough, and nearest the middle of the view.
func _face() -> void:
	var best := ""
	var best_c := INF
	var eye := pos + Vector3(0, EYE, 0)
	var ahead := -Basis.from_euler(Vector3(pitch, yaw, 0)).z
	for id: String in _spots:
		var s: Dictionary = _spots[id]
		var d: Vector3 = s.at - eye
		var far := Vector2(d.x, d.z).length()
		if far > float(s.near) + (0.25 if id == faced else 0.0):
			continue
		if not _in_front(s, pos):
			continue
		var off := ahead.angle_to(d)
		var reach := atan2(float(s.wide), maxf(d.length(), 0.3)) + (0.16 if id == faced else 0.08)
		if off > reach:
			continue
		var c := off / reach + far * 0.05
		if c < best_c:
			best_c = c
			best = id
	if busy or lift < -0.05:
		best = ""
	faced = best
	pad.ring = Vector2.INF
	if _told != "":
		_told_age += get_process_delta_time()
		if best != _told and not busy:
			_told = ""
	if best == "":
		pad.face("", "")
		return
	var s: Dictionary = _spots[best]
	if _told == best and _told_floor > 0:
		pad.face(s.title, "REMATCH", true)
	else:
		pad.face(s.title, s.verb)
	var cam := get_viewport().get_camera_3d()
	var at := room.global_transform * (s.at as Vector3)
	if cam != null and not cam.is_position_behind(at) and not Game.hud.covers_world():
		pad.ring = cam.unproject_position(at)


## Whether `p` is on the side of a thing that shows (a board or a sign is not used from behind).
func _in_front(s: Dictionary, p: Vector3, least := 0.25) -> bool:
	var out: Vector3 = (s.stand - s.at) * Vector3(1, 0, 1)
	var d: Vector3 = (p - s.at) * Vector3(1, 0, 1)
	return out.length() < 0.2 or out.normalized().dot(d.normalized()) > least


## A quick touch: the thing under it (walk over and use it), or the floor (walk there).
func _on_tap(p: Vector2) -> void:
	if busy or not arrived:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	Game.hud.end_title_note()
	var best := ""
	var best_c := INF
	for id: String in _spots:
		var s: Dictionary = _spots[id]
		var at := room.global_transform * (s.at as Vector3)
		var far := cam.global_position.distance_to(at)
		if cam.is_position_behind(at) or far > (12.0 if not id.begins_with("feat_") else 4.5) or (id == "feats" and far < 3.4):
			continue
		var sp := cam.unproject_position(at)
		var r := maxf(cam.unproject_position(at + cam.global_transform.basis.x * float(s.wide)).distance_to(sp), 24.0)
		var c := sp.distance_to(p) / r
		if s.has("sign"):
			var sg := room.global_transform * (s.sign as Vector3)
			if not cam.is_position_behind(sg):
				var q := cam.unproject_position(sg)
				var half := Vector2(cam.unproject_position(sg + cam.global_transform.basis.x * 0.78).distance_to(q), 0.0)
				half.y = maxf(half.x * 0.36, 22.0)
				if absf(p.x - q.x) < half.x and absf(p.y - q.y) < half.y:
					c = 0.0
		if c < 1.0:
			c += cam.global_position.distance_to(at) * 0.03   # (the nearer of two)
			if c < best_c:
				best_c = c
				best = id
	if best != "":
		Sfx.play("click")
		pad.tip_done()
		await go(best)
		if arrived and not busy:
			use(best)
		return
	var f := room.floor_under(cam, p)
	if f != Vector3.INF:
		var to := clear(f)
		var d := to - pos
		if d.length() > 0.3:
			await _walk(to, atan2(-d.x, -d.z), -0.03, clampf(d.length() / 4.2, 0.25, 1.1))


func use(id: String, by_button := false) -> void:
	if id == "" or busy or not _spots.has(id):
		return
	# (a trophy looked at offers its boss again, on the same button; not to the same touch twice)
	if id == _told and _told_floor > 0:
		if by_button and _told_age > 0.45:
			Game._walk_rematch(_told_floor)
		return
	Game._walk_use(id)
	if id.begins_with("plaque_") and not busy:
		_told = id
		_told_age = 0.0
		_told_floor = Game._rematch_floor(id.trim_prefix("plaque_"))


## Walks to spot `id` and turns to it.
func go(id: String, quick := false) -> void:
	if not _spots.has(id):
		return
	_cut()
	var s: Dictionary = _spots[id]
	var to := clear(s.stand)
	# (already as near, and in front of it: only the eyes move)
	var here := Vector2(s.at.x - pos.x, s.at.z - pos.z).length()
	var good := Vector2(s.at.x - s.stand.x, s.at.z - s.stand.z).length()
	if here < float(s.near) * 0.92 and here > good * 0.8 and _in_front(s, pos, 0.9):
		to = pos
	var d: Vector3 = s.at - (to + Vector3(0, EYE, 0))
	var up := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.75)
	if id in ["armory", "heroes", "modes", "keeper"]:
		up *= 0.6
	var way := pos.distance_to(to)
	var turn := atan2(-d.x, -d.z)
	# (a tap walked there already: the door opens at once)
	if not quick or way > 0.12 or absf(wrapf(turn - yaw, -PI, PI)) > 0.12:
		await _walk(to, turn, up, clampf(way / (7.0 if quick else 5.2), 0.2, 0.6 if quick else 0.8))
	if not busy:
		faced = id   # (of two side by side, the one asked for)


## Goes to `to` in `secs`, turning to look (`to_yaw`, `to_pitch`), round what stands between.
func _walk(to: Vector3, to_yaw: float, to_pitch: float, secs: float) -> void:
	_seq += 1
	var my := _seq
	busy = true
	_still()
	pad.drop()
	var from := pos
	var y0 := yaw
	var y1 := yaw + wrapf(to_yaw - yaw, -PI, PI)
	secs = maxf(secs, absf(y1 - y0) * 1.875 / SPIN)   # (1.875: how much faster than its average the turn is at its fastest)
	var p0 := pitch
	var t := 0.0
	var last := from
	while t < secs:
		await get_tree().process_frame
		if my != _seq or not is_inside_tree():
			return
		var dt := get_process_delta_time()
		t = minf(t + dt, secs)
		var k := smoothstep(0.0, 1.0, t / secs)
		pos = clear(from.lerp(to, k))
		_bob += pos.distance_to(last) * 2.6
		_bob_k = move_toward(_bob_k, 1.0 if pos.distance_to(last) > 0.002 else 0.0, dt * 6.0)
		last = pos
		yaw = lerpf(y0, y1, smoothstep(0.0, 1.0, minf(k * 1.25, 1.0)))
		pitch = lerpf(p0, to_pitch, k)
	busy = false


# ---------------------------------------------------------------- in and out

## In from the snow (the game's start), or up the stairs from the crypt.
func arrive(from_crypt: bool) -> void:
	busy = true
	if from_crypt:
		pos = BoneTavern.CRYPT_IN + Vector3(-0.2, 0, 0)
		lift = -1.25
		yaw = -PI * 0.42
		pitch = 0.3
	else:
		pos = Vector3(0, 0, BoneTavern.FRONT_IN - 0.6)
		yaw = 0.0
		pitch = 0.05


func come_in(from_crypt: bool) -> void:
	if from_crypt:
		var tw := create_tween().set_parallel()
		_rise = tw
		tw.tween_property(self, "lift", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "pos", START, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "yaw", 0.0, 0.8).set_delay(0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "pitch", 0.02, 0.9).set_trans(Tween.TRANS_SINE)
		await tw.finished
	else:
		if room.front != null:
			room.front.open_door()
		var my := _seq + 1
		await _walk(START, 0.0, -0.03, 1.15)
		if my != _seq:
			return   # (PLAY was pressed on the way in)
	busy = false
	arrived = true


## An arrival cut short: something was pressed before it was over.
func _cut() -> void:
	if _rise != null and _rise.is_valid() and _rise.is_running():
		_rise.kill()
		lift = 0.0
		pos = clear(pos)
	_rise = null
	arrived = true


## Down the stairs into the crypt.
func descend() -> void:
	busy = true
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "pos", BoneTavern.CRYPT_IN + Vector3(0.0, 0, 0.1), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "lift", -1.15, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "pitch", -0.55, 0.3).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Back in the room behind a screen that opened: a step back from the door, the room in view.
func step_back(id: String) -> void:
	if id == "play":   # (the way down asked something first: back at its top)
		lift = 0.0
		pitch = -0.1
		pos = BoneTavern.CRYPT_IN + Vector3(0.1, 0, 1.75)
		busy = false
		return
	# (always the same view to come back to, with every sign in it: five of five first-time
	# players lost HEROES when a shut door left them somewhere new)
	if id in ["armory", "heroes", "modes", "mirror", "tally"]:
		home()


## The feet and the eyes at rest.
func _still() -> void:
	_vel = Vector3.ZERO
	_swing = 0.0
	_glide = 0.0
	_way_round = 0.0
	_drawn = ""
	_walked = 9.0


## Where the game opens: just in from the door, the whole room ahead.
func home() -> void:
	_still()
	pos = clear(START)
	yaw = 0.0
	pitch = -0.03


func at_home() -> bool:
	return pos.distance_to(START) < 0.7 and absf(wrapf(yaw, -PI, PI)) < 0.3


## The phone's Back button, away from the door: back to that view. False when already there.
func go_home() -> bool:
	if busy or not arrived or at_home():
		return false
	_walk(clear(START), 0.0, -0.03, clampf(pos.distance_to(START) / 5.2, 0.3, 0.8))
	return true


# ---------------------------------------------------------------- the hero you are

## The hero stands behind the mirror's frame as its reflection of where you stand.
func _reflect() -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var glass := BoneTavern.HALF_W
	var x := clampf(glass * 2.0 - pos.x, glass + 0.55, glass + TavernFront.DEEP - 0.5)
	# (as deep behind the glass as you stand before it, right across from you: from the side
	# the wall hides it, as it would. A little nearer the middle than a mirror has it: stood
	# half a step off, the frame cut your face in two)
	var z := lerpf(pos.z, BoneTavern.MIRROR_Z, 0.6 * smoothstep(1.7, 0.6, absf(pos.z - BoneTavern.MIRROR_Z)))
	hero.set("in_mirror", true)
	# (not truly the other way round, the weapon in the other hand: a body turned inside out like
	# that takes its light from behind)
	hero.global_position = room.to_global(Vector3(x, 0, z))
	hero.rotation.y = -yaw
	var by := pos.distance_to(Vector3(glass, 0, BoneTavern.MIRROR_Z)) < 3.4
	if by and not _by_mirror and room.front != null:
		room.front.look_in()
	_by_mirror = by
	hero.set("tavern_walk", (pad.stick.length() > 0.15 or busy) and pos.x > 2.5 and not Game.hud.covers_world())


## The hero's own arms, held low at the bottom of the view.
func _carry() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or hero == null or not is_instance_valid(hero) or hero.get("visual") == null:
		return
	var v: Node = hero.get("visual")
	if _hands_for != v or not is_instance_valid(_hands):
		_hands_for = v
		if is_instance_valid(_hands):
			_hands.queue_free()
		_hands = Node3D.new()
		_hands.name = "TavernHands"
		cam.add_child(_hands)
		var hold: Dictionary = HOLD.get(str(hero.get("hero_id")), HOLD.knight)
		for side: String in ["r", "l"]:
			var h: Array = hold.get(side, [])
			if h.is_empty():
				continue
			for b in v.find_children("*", "BoneAttachment3D", true, false):
				if str((b as BoneAttachment3D).bone_name) != "handslot." + side:
					continue
				for c in b.get_children():
					if c is Node3D and (c as Node3D).visible:
						var n := Node3D.new()
						_hands.add_child(n)
						n.position = h[0]
						n.rotation = h[1]
						n.scale = Vector3.ONE * float(h[2])
						var copy: Node3D = c.duplicate(0)
						copy.transform = _rest_of(c)
						n.add_child(copy)
		if hold.has("arm"):
			_arm(hold.arm)
	if _hands_for != null and not _hands.has_meta("layer"):   # (not in the mirror's picture of the room)
		_hands.set_meta("layer", true)
		for n in _hands.find_children("*", "VisualInstance3D", true, false):
			(n as VisualInstance3D).layers = TavernFront.HANDS_LAYER
	_hands.visible = lift > -0.4 and not Game.hud.covers_world() and Game.state == Game.State.TITLE
	var sway := 0.013 * _bob_k
	# (they sink out of the way while something is looked at)
	_rest = move_toward(_rest, 1.0 if faced != "" else 0.0, get_process_delta_time() * 3.0)
	_hands.position = Vector3(sin(_bob) * sway, absf(cos(_bob)) * sway - 0.55 * smoothstep(0.0, 1.0, _rest), 0)


## A held weapon's own place in the hand: in the room a helper swings it up off the floor
## (HeroStyle.WeaponTilt, StandUp), so where it is just now depends on the moment.
func _rest_of(weapon: Node3D) -> Transform3D:
	for k in weapon.get_children():
		var b: Variant = k.get("_base")
		if b is Transform3D:
			return b
	return weapon.transform


## A gloved fist and a sleeve down out of the view, for what would hang in the air without
## them: [fist, elbow, glove, sleeve].
func _arm(a: Array) -> void:
	var fist := SphereMesh.new()
	fist.radius = 0.05
	fist.height = 0.095
	fist.radial_segments = 14
	fist.rings = 8
	var d: Vector3 = a[1] - a[0]
	var sleeve := CylinderMesh.new()
	sleeve.top_radius = 0.05
	sleeve.bottom_radius = 0.085
	sleeve.height = d.length() - 0.05
	sleeve.radial_segments = 14
	var cuff := CylinderMesh.new()
	cuff.top_radius = 0.056
	cuff.bottom_radius = 0.062
	cuff.height = 0.05
	cuff.radial_segments = 14
	var up := -d.normalized()
	var turned := Basis(Quaternion(Vector3.UP, up))
	for p: Array in [[fist, a[0], a[2]], [cuff, a[0] + d.normalized() * 0.075, (a[2] as Color).darkened(0.3)], [sleeve, a[0] + d * 0.5 + d.normalized() * 0.05, a[3]]]:
		for rim in [true, false]:   # (an ink line round it, like the heroes' own)
			var mi := MeshInstance3D.new()
			mi.mesh = p[0]
			if rim:
				var ink := StandardMaterial3D.new()
				ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				ink.albedo_color = Color(0.03, 0.02, 0.03)
				ink.cull_mode = BaseMaterial3D.CULL_FRONT
				ink.grow = true
				ink.grow_amount = 0.006
				mi.material_override = ink
			else:
				mi.material_override = U.mat(p[2], 0.8)
			mi.transform = Transform3D(turned, p[1])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hands.add_child(mi)


## How each hero's arms are held: where, turned how, how big ("r" and "l" hand).
const HOLD := {
	"knight": {"r": [Vector3(0.31, -0.62, -0.8), Vector3(-0.55, 0.6, 0.12), 0.22], "l": [Vector3(-0.27, -0.66, -0.8), Vector3(-0.2, 2.9, -0.1), 0.3]},
	"rogue": {"r": [Vector3(0.235, -0.45, -0.8), Vector3(0, PI * 0.5 + 0.2, 0.1), 0.2], "l": [],
		"arm": [Vector3(0.25, -0.5, -0.7), Vector3(0.42, -0.93, -0.5), Color(0.42, 0.25, 0.14), Color(0.2, 0.3, 0.55)]},
	"barbarian": {"r": [Vector3(0.32, -0.62, -0.8), Vector3(-0.45, 0.6, 0.12), 0.21], "l": [Vector3(-0.32, -0.66, -0.8), Vector3(-0.45, -0.6, -0.12), 0.21]},
	"mage": {"r": [Vector3(0.27, -0.64, -0.8), Vector3(-0.3, 0.4, 0.1), 0.24], "l": []},
	"warden": {"r": [Vector3(0.21, -0.41, -0.8), Vector3(-0.1, 0.35, 0.12), 0.32], "l": [],
		"arm": [Vector3(0.235, -0.345, -0.86), Vector3(0.52, -0.85, -0.98), Color(0.45, 0.3, 0.17), Color(0.13, 0.42, 0.33)]},
}
