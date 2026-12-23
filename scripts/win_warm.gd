class_name WinWarm
extends Node
## Build 958 (Dec 23 2026: a likely freeze at a new player's first VICTORY): a new player's launch
## prepares the tutorial only (Warmup.Part.TUTORIAL), so the boss's chest and the hero on the win
## screen were prepared as they first showed, some twenty kinds of material in two frames.
## This does it while the player reads their blessing cards, a piece every other frame and so
## small that nobody sees it: first the chest in the room's light, then the win screen's hero.
## What the first cards leave undone goes on behind the next ones.

const WAIT := 0.9          # the cards are dealt first (seconds)
const EVERY := 2           # frames a piece
const TINY := 0.004        # how large the chest is while it is prepared

var _cards_t := 0.0
var _frame := 0
var _step := 0
var _spot: Node3D          # the tiny chest
var _bits: Array[GeometryInstance3D] = []
var _at := 0
var _stage: HeroStage


func _ready() -> void:
	name = "WinWarm"
	process_mode = Node.PROCESS_MODE_ALWAYS   # (the room is paused behind the cards)


func _process(delta: float) -> void:
	if Game.state in [Game.State.TITLE, Game.State.VICTORY, Game.State.DEAD]:
		queue_free()   # (too late for this win: the stage is put back as it was, _exit_tree)
		return
	if Game.state != Game.State.UPGRADE or not Game.hud.cards_visible() or Game.hero == null:
		_cards_t = 0.0
		_rest()
		return
	_cards_t += delta
	_frame += 1
	if _cards_t < WAIT or _frame % EVERY != 0:
		return
	match _step:
		0: _chest()
		1: _next_bit()
		2: _hero_on_stage()
		3: _next_bit()
		_:
			print("[warmup] the first win is ready")
			queue_free()


## Between the cards nothing of it draws.
func _rest() -> void:
	if _at > 0 and _at <= _bits.size() and is_instance_valid(_bits[_at - 1]):
		_bits[_at - 1].visible = false
		_at -= 1   # (drawn again behind the next cards)
	if _stage != null:
		_stage._start_drawing(false)


## The boss's chest (boss_chest.gd builds it just so), at the hero's chest.
func _chest() -> void:
	_spot = Node3D.new()
	Game.world.add_child(_spot)
	_bits = chest(_spot)
	# (the win's Bone Drop may be an aura, put on at once: its bubbles, motes and light)
	var worn := _dressed()
	for n: Node3D in [Fx.aura_motif(worn.aura, 1.4, true, true), LookFx.aura_fx(worn.aura)]:
		_spot.add_child(n)
		_bits.append_array(_seen(n))
	_start()


## The run's hero in an aura of a kind that a first Bone Drop holds.
func _dressed() -> Dictionary:
	var p := HeroStyle.picks(Game._load_save(), Game.hero.hero_id)
	p["aura"] = "bubbles"
	return HeroStyle.dressed(Heroes.get_hero(Game.hero.hero_id), p)


## A tiny chest at `spot`, everything on it that shows while it is shut or open (Warmup draws it
## whole, for everyone whose launch prepares more than the tutorial).
static func chest(spot: Node3D) -> Array[GeometryInstance3D]:
	spot.scale = Vector3.ONE * TINY
	var rel := Reliquary.new()
	rel.visible = false
	spot.add_child(rel)
	var root: Node3D = rel._root
	root.get_parent().remove_child(root)
	spot.add_child(root)
	rel.reset()
	var bits := _seen(root)
	rel.open_up(Color(1.0, 0.8, 0.36), 2, true)
	for g in _seen(root):
		if not bits.has(g):
			bits.append(g)
	return bits


## The win screen's hero on their pedestal.
func _hero_on_stage() -> void:
	_stage = Game.hud._end_hero
	_stage.show_hero(_dressed())
	_bits = _seen(_stage._root)
	_start()


func _start() -> void:
	for g in _bits:
		g.visible = false
	_at = 0
	_step += 1


## One more piece drawn, the last one put away.
func _next_bit() -> void:
	if _spot != null:
		_spot.global_position = Game.hero.global_position + Vector3.UP
	if _stage != null:
		_stage._start_drawing(true)
	if _at > 0 and is_instance_valid(_bits[_at - 1]):
		_bits[_at - 1].visible = _stage != null   # (the stage is left as it was)
	if _at < _bits.size():
		if is_instance_valid(_bits[_at]):
			_bits[_at].visible = true
			if _bits[_at] is CPUParticles3D:
				(_bits[_at] as CPUParticles3D).emitting = true
		_at += 1
		return
	_put_away()
	_step += 1


func _put_away() -> void:
	_bits.clear()
	_at = 0
	if _spot != null:
		_spot.queue_free()
		_spot = null
	if _stage != null:
		_stage._start_drawing(false)
		_stage = null


func _exit_tree() -> void:
	for g in _bits:
		if is_instance_valid(g) and _stage != null:
			g.visible = true
	_put_away()


## Every piece under `root` that would show, whatever stands over it.
static func _seen(root: Node3D) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var n: Node = g
		var on := true
		while n != root and n != null:
			if n is Node3D and not (n as Node3D).visible:
				on = false
				break
			n = n.get_parent()
		if on:
			out.append(g)
	return out
