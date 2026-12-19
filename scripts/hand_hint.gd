class_name HandHint
extends Control
## Fix 6 of the 80-critic review (Dec 19, first-ten-minutes and launch critics: "no hand
## picture: the first minute is words only"): in the first room of a newcomer's run a cartoon
## hand shows the controls over and over: it presses down (a ring at the fingertip), drags
## (a line follows it: DRAG), then lifts away (the ring pops: LIFT = the hero's verb). It
## goes once the player has dragged and lifted twice, or when the room's hint goes.

const LOOP := 3.0
const DRAG_PX := 130.0
const TEX := "res://art/ui/hand_point.png"
const SIZE := 112.0
const INK := Color(0.08, 0.04, 0.03, 0.85)
const GOLD := Color(1.0, 0.86, 0.42)

var verb := "shoot"
var _t := 0.0
var _tex: Texture2D
var _lifts := 0
var _age := 0.0   # (repair 19i: shown at least MIN_SHOW s, even if the player lifts at once)
const MIN_SHOW := 2.5
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex = load(TEX) as Texture2D
	_font = get_theme_default_font()
	visible = false


func start(v: String) -> void:
	verb = v
	_t = 0.0
	_lifts = 0
	_age = 0.0
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


func running() -> bool:
	return visible and _lifts < 2


func stop() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): visible = false)


## The player let go of the screen (not on a button).
func lifted() -> void:
	if not visible:
		return
	_lifts += 1
	if _lifts >= 2 and _age >= MIN_SHOW:
		stop()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _lifts >= 2 and _age >= MIN_SHOW and modulate.a >= 0.99:
		stop()
	_t = fmod(_t + delta, LOOP)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var start := c + Vector2(-DRAG_PX * 0.5, 0.0)
	var t := _t
	var tip := start
	var down := 0.0   # 1 pressed .. 0 lifted
	var lift := 0.0   # 0 .. 1 how far it has risen
	var word := ""
	if t < 0.3:
		down = t / 0.3
		word = "DRAG"
	elif t < 1.5:
		down = 1.0
		var u := (t - 0.3) / 1.2
		u = u * u * (3.0 - 2.0 * u)
		tip = start + Vector2(DRAG_PX * u, -sin(u * PI) * 26.0)
		word = "DRAG"
	elif t < 1.8:
		var u2 := (t - 1.5) / 0.3
		tip = start + Vector2(DRAG_PX, 0.0)
		lift = u2
		word = "LIFT"
	else:
		tip = start + Vector2(DRAG_PX, 0.0)
		lift = 1.0
		word = "LIFT = " + verb.to_upper()
	var fade := 1.0 - clampf((t - (LOOP - 0.3)) / 0.3, 0.0, 1.0)
	# the path the finger drags (dots), while it is down
	if down > 0.0 and t < 1.8:
		var n := 10
		var upto := clampf((t - 0.3) / 1.2, 0.0, 1.0)
		for i in n:
			var k := float(i) / float(n - 1)
			if k > upto:
				break
			var e := k * k * (3.0 - 2.0 * k)
			var p := start + Vector2(DRAG_PX * e, -sin(e * PI) * 26.0)
			draw_circle(p, 5.5, Color(1, 1, 1, 0.75 * fade), true, -1.0, true)
	# the press ring under the fingertip; it pops outward as the finger lifts
	if lift <= 0.0:
		draw_arc(tip, 22.0 * (0.6 + 0.4 * down), 0.0, TAU, 32, Color(GOLD, 0.95 * down * fade), 5.0, true)
		draw_circle(tip, 9.0 * down, Color(GOLD, 0.35 * down * fade), true, -1.0, true)
	elif lift < 1.0 or t < 2.2:
		var k2 := clampf((t - 1.5) / 0.7, 0.0, 1.0)
		draw_arc(tip, 18.0 + 30.0 * k2, 0.0, TAU, 40, Color(GOLD, (1.0 - k2) * fade), 4.0, true)
	# the hand, its fingertip on `tip` (raised and a little bigger while lifted)
	if _tex:
		var s := SIZE * (1.0 + 0.12 * lift - 0.06 * down)
		var at := tip + Vector2(-s * 0.44, -s * 0.06 - 34.0 * lift)
		draw_texture_rect(_tex, Rect2(at + Vector2(3, 4), Vector2(s, s)), false, Color(0, 0, 0, 0.3 * fade))
		draw_texture_rect(_tex, Rect2(at, Vector2(s, s)), false, Color(1, 1, 1, fade))
	# its word over the move
	if word != "" and _font:
		var fs := 34
		var w := _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p2 := Vector2(maxf(c.x - w * 0.5, 4.0), start.y - 50.0)
		draw_string_outline(_font, p2, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(INK, INK.a * fade))
		draw_string(_font, p2, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(GOLD, fade))
