class_name GameClock
extends Node
## Hard-pass fix 1a (one fair clock, Dec 11 2026).
##
## Since version 282 the hero, the skeletons and the shots move at most Actor.MAX_STEP
## (0.05 s) a frame, so below 20 FPS they run slower than real time. Warnings, boss timers,
## hazards and the chain kept real time, so on a slow phone (the Nokia G310 plays at 16-19
## FPS) a lunge could land after its warning had gone, and a boss's next charge could come
## before the dash was back.
##
## Now the whole game slows down together. While frames take longer than MAX_STEP on
## average, Engine.time_scale is lowered to match, so warnings, timers, tweens, animations,
## the chain and the hero all run at the same speed. One long frame (a hitch) is handled
## where it counts: warnings, hazards and boss moves take their step through step() and wait
## through wait(), both capped like the hero.
##
## Other code still sets Engine.time_scale for hit stop and slow motion. This node keeps
## the speed the game asked for (wanted()) and multiplies the slow-phone factor into it,
## once a frame, before anything else runs.

## Never slower than this (5 FPS and below just stays slow).
const MIN_SPEED := 0.4

## False turns the slow-phone factor off (the test robot does, unless asked: see autoplay).
static var on := true
## The slow-phone factor now (1 = full speed).
static var speed := 1.0
static var _wanted := 1.0    # the speed the game asked for (hit stop, slow motion, 1)
static var _written := 1.0   # what this node last wrote into Engine.time_scale
var _avg := 1.0 / 60.0       # a slow average of the real frame length


func _init() -> void:
	name = "GameClock"
	process_priority = -1000   # first each frame, before anything reads the time scale
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	var ts := Engine.time_scale
	# This frame's real length (the engine scaled it by the time scale in force; under
	# --fixed-fps it is the fixed step, so filming never slows down).
	var raw := delta / maxf(ts, 0.001)
	_avg = lerpf(_avg, minf(raw, 0.5), 0.1)
	if not is_equal_approx(ts, _written):
		_wanted = ts   # someone set a new speed since last frame
	speed = clampf(Actor.MAX_STEP / maxf(_avg, 0.001), MIN_SPEED, 1.0) if on else 1.0
	_written = _wanted * speed
	Engine.time_scale = _written


## The speed the game asked for, without the slow-phone factor ("is this slow motion?").
static func wanted() -> float:
	return _wanted if is_equal_approx(Engine.time_scale, _written) else Engine.time_scale


## One step of game time, capped like the hero's, so a hitch never runs a warning ahead.
static func step(delta: float) -> float:
	return minf(delta, Actor.MAX_STEP)


## A signal that fires after `seconds` of game time: a boss's pause between moves. It
## pauses with the game, counts capped steps, and goes away with `owner` (so a freed boss
## never wakes up).
static func wait(owner: Node, seconds: float) -> Signal:
	var w := _Wait.new()
	w.left = seconds
	owner.add_child(w)
	return w.done


class _Wait extends Node:
	signal done
	var left := 0.0

	func _process(delta: float) -> void:
		left -= GameClock.step(delta)
		if left <= 0.0:
			set_process(false)
			done.emit()
			queue_free()
