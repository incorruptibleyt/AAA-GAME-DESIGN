class_name Burning
extends Node
## Damage over time from the Fire Shots blessing.

var dps := 0.0
var remaining := 0.0
var _tick := 0.0
## Wildfire: once a second the fire jumps to the nearest skeleton that isn't burning.
var _spread := 1.0


static func apply(a: Actor, damage_per_second: float, seconds: float) -> void:
	var b: Burning = a.get_node_or_null("Burning")
	if b == null:
		b = Burning.new()
		b.name = "Burning"
		a.add_child(b)
	b.dps = maxf(b.dps, damage_per_second)
	b.remaining = maxf(b.remaining, seconds)   # (v239: a short burn never cuts a longer one short)


func _process(delta: float) -> void:
	delta = GameClock.step(delta)   # (hard-pass fix 1a: steps like the hero, even through a hitch)
	var a := get_parent() as Actor
	remaining -= delta
	_tick -= delta
	if a == null or a.dead or remaining <= 0.0:
		queue_free()
		return
	if _tick <= 0.0:
		_tick = 0.5
		# Version 147: counted against Fx.BURSTS_PER_FRAME (a fire build can have every skeleton burning).
		Fx._burst(a.center(), 6, Color(1, 0.5, 0.1), 1.0, 4.0, 0.6, -0.2, true, "glint")
		# Version 124 (audit fix 3): burn grows with skeleton health, so Fire Shots keep their
		# worth deep down (a flat 8 a second was 0.7% of a floor 10 warrior's health).
		# Version 163 (Tweaks report #5): x health^0.85, so deep floors don't turn every build into
		# a fire build (burn was 62% of a floor-20 fire build's damage); floors 1-4 barely change.
		a.take_damage(dps * 0.5 * (pow(Game.health_scale() / Game.heroic_mult(), 0.85) if a is Enemy else 1.0), Vector3.ZERO, 0.0)
	_spread -= delta
	if _spread <= 0.0 and a is Enemy and Game.hero and Game.hero.perks.has("wildfire"):
		_spread = 1.0
		_jump(a)


func _jump(from: Actor) -> void:
	var best: Actor = null
	var best_d := 3.0
	for o: Actor in Actor.all:
		if o == from or o.team != from.team or not o.can_be_hit() or o.get_node_or_null("Burning"):
			continue
		var d := o.global_position.distance_to(from.global_position)
		if d < best_d:
			best_d = d
			best = o
	if best:
		Fx.trail(best.center(), Color(1, 0.55, 0.15))
		Burning.apply(best, dps, 2.5)
