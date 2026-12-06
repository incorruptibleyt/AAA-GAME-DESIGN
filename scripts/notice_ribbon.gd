class_name NoticeRibbon
extends Control
## Version 694 (12-critic review of 686, fix 2, "a quiet HUD"; critic E: "show room and wave
## notices as one ribbon that slides in at the top edge and leaves"; critic F: "one callout lane
## that keeps clear of the hero"): the room's caption and the fight's calls ("Wave 2/3", "ONE
## DOWN!") are words on a forged ribbon of the HUD kit. It hangs from the top bar on two short
## bone chains, drops into place, and is drawn back up when it is done.
##
## It is a child of the words' Label, drawn behind them (show_behind_parent), over the Label's
## whole box; the Label keeps its own words and colours.

var accent := Color(1.0, 0.85, 0.55)   # the words' colour, for the thin line along the ribbon
var chain_up := 48.0   # how far up the chains reach (into the top bar)
var chain_up_l := -1.0   # (each chain's own reach when set: one under the Chain plate hangs from it)
var chain_up_r := -1.0

const TAIL := 16.0   # the forked ends' length


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func set_accent(c: Color) -> void:
	accent = c
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 24.0 or h < 12.0:
		return
	# the chains it hangs from: short bone links from the top bar down to its two ends
	for x: float in [chain_x(w, -1.0), chain_x(w, 1.0)]:
		var reach := chain_up_l if x < w * 0.5 else chain_up_r
		if reach < 0.0:
			reach = chain_up
		var y := 4.0
		var k := 0
		while y > -reach:
			var c := Vector2(x, y - 5.0)
			if k % 2 == 0:
				_link(c, Vector2(4.2, 6.5))
			else:
				_link(c, Vector2(1.6, 6.5))
			y -= 9.0
			k += 1
	# the forked tails, folded back behind the body, a shade darker
	var dark := HudKit.IRON_LIP
	for side: float in [-1.0, 1.0]:
		var x0 := 0.0 if side < 0.0 else w
		var top := 7.0
		var bot := h + 5.0
		var out := x0 + side * TAIL
		var pts := PackedVector2Array([
			Vector2(x0 - side * 6.0, top), Vector2(out, top), Vector2(out - side * 7.0, (top + bot) * 0.5),
			Vector2(out, bot), Vector2(x0 - side * 6.0, bot)])
		draw_colored_polygon(pts, Color(dark.r, dark.g, dark.b, 0.96))
		var rim := pts.duplicate()
		rim.append(pts[0])
		draw_polyline(rim, Color(HudKit.BONE_SHADE.r, HudKit.BONE_SHADE.g, HudKit.BONE_SHADE.b, 0.9), 1.6, true)
	# the body: the kit's iron plate with its bone rim
	var sb := HudKit.plate_box(9, 0.95, 2)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	# a thin line of the words' colour along the bottom, and a bone rivet at each end
	draw_line(Vector2(14.0, h - 6.0), Vector2(w - 14.0, h - 6.0), Color(accent.r, accent.g, accent.b, 0.55), 2.0, true)
	draw_line(Vector2(minf(14.0, w * 0.3), 3.5), Vector2(w - minf(14.0, w * 0.3), 3.5), Color(1, 1, 1, 0.1), 2.0)
	HudKit.rivet(self, Vector2(8.0, h * 0.5), 2.6)
	HudKit.rivet(self, Vector2(w - 8.0, h * 0.5), 2.6)


## Where a chain meets the ribbon, from its left edge (side -1 left, 1 right).
static func chain_x(w: float, side: float) -> float:
	var x := minf(26.0, w * 0.2)
	return x if side < 0.0 else w - x


## One chain link, an oval ring seen side on (`r` its half width and half height).
func _link(c: Vector2, r: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, HudKit.IRON_LIP, 4.2, true)
	draw_polyline(pts, HudKit.BONE_SHADE.lerp(HudKit.BONE, 0.45), 2.0, true)
