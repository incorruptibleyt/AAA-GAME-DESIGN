class_name FormWarm
extends Node
## Build 960: a Final Form's weapon and fire are kinds of material the run has not drawn yet, and
## the first one of each stalls a phone for a moment. While a blessing card that would make the
## form is up, one of each is drawn at the hero's chest, too small to see, a piece at a time
## (as win_warm.gd does for the first VICTORY).

const WAIT := 0.8          # the cards are dealt first (seconds)
const TINY := 0.004
const LONGEST := 6.0       # seconds to wait for storage

static var _done := {}     # form id -> true: drawn once since the launch
var _id := ""
var _t := 0.0
var _frame := 0
var _spot: Node3D
var _bits: Array = []


static func behind_cards(id: String) -> void:
	if _done.has(id) or not is_instance_valid(Game.world):
		return
	_done[id] = true
	var w := FormWarm.new()
	w.name = "FormWarm"
	w._id = id
	w.process_mode = Node.PROCESS_MODE_ALWAYS   # (the room is paused behind the cards)
	Game.add_child(w)


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(Game.world) or Game.hero == null or not is_instance_valid(Game.hero) or _t > LONGEST:
		queue_free()
		return
	if _t < WAIT or not FormAttack.fetched():
		return
	_frame += 1
	if _spot == null:
		_spot = Node3D.new()
		Game.world.add_child(_spot)
		_spot.scale = Vector3.ONE * TINY
		FormAttack.samples(_id, _spot)
		_bits = _spot.find_children("*", "GeometryInstance3D", true, false)
		for b: GeometryInstance3D in _bits:
			b.visible = false
	_spot.global_position = Game.hero.global_position + Vector3.UP
	if _frame % 2 != 0:
		return
	var i := _frame / 2 - 1
	if i < _bits.size():
		(_bits[i] as GeometryInstance3D).visible = true
	else:
		queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_spot):
		_spot.queue_free()
