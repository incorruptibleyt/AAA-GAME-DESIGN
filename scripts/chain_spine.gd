class_name ChainSpine
extends Control
## The Bone Chain meter across the top: six vertebrae, one lighting up for every 0.5 of
## chain above x1 (four at x3, all six at x4 with Marrow). The next one fills in as you
## kill. Bone-white, then ember, then red-hot (v593: never gold). When the chain breaks the spine shatters.

const COUNT := 6
const BONE := Color(0.96, 0.93, 0.84)
const GOLD := Color(1.0, 0.76, 0.28)
const HOT := Color(1.0, 0.28, 0.12)

var mult := 1.0
var drain := 0.0          # 0..1, how long the chain has left
## v392 (review v388 fix 4): the fight's meter is a plain fuse bar under the big number
## (seven grey bones at phone size read as nothing). The bones stay for other screens.
var bar := false
var _shards: Array = []   # {p, v, rot, spin, col, life}
var _pop := 0.0
## Version 615 (12-critic review of 609, fix 2: "the chain multiplier, the game's namesake, is a
## grey x2.2 chip with a thin timer line"; "make it a real bone-chain meter that grows a link
## per kill, glows at high counts and visibly snaps"): the fight's meter is a chain of bone
## links beside the big number. One link per kill (every 0.1 of chain), up to MAX_LINKS; the
## links glow in the chain's colour, cool from the far end as its time runs out (a fuse
## burning back along the chain), and when it breaks every link snaps in two and falls.
var links := false
const MAX_LINKS := 20
const LINK_H := 24.0
var _count := 0
var _w := 0.0          # the shown length of the chain (eases toward the real one)
var _new_pop := 0.0    # the newest link's pop
var _halves: Array = []   # {p, v, rot, spin, col, life, side, rx, face}
var _blank := false       # nothing to show, and that is drawn


## (Version 416, re-review of v410 fix 6: gold by x1.25, not still bone-white, so the number
## reads as the chain's colour from the first kills; red-hot by x4.)
## Version 593 (12-critic review of 582, fix 5: "the chain turns coin-gold, so a long chain
## reads as treasure"): bone-white, then ember orange, then red-hot. Never gold: gold is coins.
const EMBER := Color(1.0, 0.56, 0.22)

## Round-2 review fix 5 ("x2.4 looks like x1.0 on the hero"): the chain shows on the fight
## itself in two steps: 1 from x2 (shots a size up and warm, the hero's edge warm, hit numbers
## bigger), 2 from a full chain (shots bigger again and ember, embers off the hero).
## (Round-3 review fix 2, 40 critics on build 791: "no frame of normal play reaches x2, so the
## heat never shows": step 1 starts at HOT_FROM, x1.5, was x2.)
const HOT_FROM := 1.5

static func tier(m: float) -> int:
	if m >= Game.CHAIN_FULL - 0.01:
		return 2
	return 1 if m >= HOT_FROM - 0.01 else 0


## A hero shot's colour and size at chain tier `t` (see tier).
## The burning wake behind a hero's shot at Chain x2 and, deeper, at a full chain. The shot
## itself keeps the hero's own colour (a whole ember shot read as gold, and gold is coins),
## and the wake stays orange, never the red-pink that marks danger.
static func wake_col(t: int) -> Color:
	return EMBER if t <= 1 else Color(1.0, 0.45, 0.16)


static func shot_size(size: float, t: int) -> float:
	return size * (1.0 if t <= 0 else (1.2 if t == 1 else 1.4))


static func color_for(m: float) -> Color:
	if m <= 1.5:
		return BONE
	if m <= 3.0:
		return BONE.lerp(EMBER, clampf((m - 1.5) / 1.5, 0.0, 1.0))
	return EMBER.lerp(HOT, clampf(m - 3.0, 0.0, 1.0))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_chain(m: float) -> void:
	if m > mult + 0.01:
		_pop = 1.0
	mult = m
	if links:
		var n := clampi(roundi((m - 1.0) / 0.1), 0, MAX_LINKS)
		if n > _count:
			_new_pop = 1.0
		_count = n


## The gap between links: closer together as the chain grows, so all of them fit.
func pitch() -> float:
	return lerpf(12.0, 9.0, clampf((_count - 8.0) / 12.0, 0.0, 1.0))   # (v644: was 11 to 8)


## How long the chain of links is now (the HUD sizes its plate to it).
func chain_width() -> float:
	return _w


func _link_x(i: int, p: float) -> float:
	return 10.0 + p * i


## Every lit vertebra flies apart.
func shatter() -> void:
	if links:
		# every link snaps: two halves knocked apart, spinning as they fall
		# Version 638 (12-critic review of 633, a step-back of 615: "the broken links spray over
		# CHAIN BROKEN's own words and out past the plate onto the edge arrow"): they drop and
		# are gone in under half a second, without leaping up over the words.
		var p := pitch()
		var lit_col := color_for(mult)
		for i in _count:
			var cx := _link_x(i, p)
			var face := i % 2 == 0
			for side: float in [-1.0, 1.0]:
				_halves.append({"p": Vector2(cx + side * 2.0, size.y * 0.5), "v": Vector2(side * randf_range(25, 60), randf_range(-50, 20)),
					"rot": 0.0, "spin": side * randf_range(6, 14), "col": lit_col, "life": 1.0, "side": side,
					"rx": link_half(p), "face": face})
		_count = 0
		mult = 1.0
		return
	if bar:
		var n := 8
		for k in n:
			_shards.append({"p": Vector2(size.x * (k + 0.5) / n, size.y * 0.5),
				"v": Vector2(randf_range(-120, 120), randf_range(-240, -60)), "rot": randf() * TAU,
				"spin": randf_range(-12, 12), "col": color_for(mult), "life": 1.0})
		mult = 1.0
		return
	var lit := _lit()
	for i in COUNT:
		var amount := clampf(lit - i, 0.0, 1.0)
		if amount <= 0.05:
			continue
		var c := _center(i)
		for k in 4:
			_shards.append({"p": c + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
				"v": Vector2(randf_range(-160, 160), randf_range(-260, -60)), "rot": randf() * TAU,
				"spin": randf_range(-12, 12), "col": color_for(mult), "life": 1.0})
	mult = 1.0


func _lit() -> float:
	return clampf((mult - 1.0) / 0.5, 0.0, COUNT)


func _step() -> float:
	return size.x / COUNT


func _center(i: int) -> Vector2:
	return Vector2(_step() * (i + 0.5), size.y * (0.5 if bar else 0.42))


func _process(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 4.0)
	if links:
		_new_pop = move_toward(_new_pop, 0.0, delta * 5.0)
		var want := (_link_x(_count - 1, pitch()) + 12.0) if _count > 0 else 0.0
		_w = move_toward(_w, want, delta * maxf(240.0, absf(want - _w) * 10.0))
		for h in _halves:
			h.v.y += 760.0 * delta
			h.p += h.v * delta
			h.rot += h.spin * delta
			h.life -= delta * 2.3   # (v638: was 1.1)
		_halves = _halves.filter(func(h): return h.life > 0.0)
	for s in _shards:
		s.v.y += 700.0 * delta
		s.p += s.v * delta
		s.rot += s.spin * delta
		s.life -= delta * 1.3
	_shards = _shards.filter(func(s): return s.life > 0.0)
	# (an empty chain is drawn once, not every frame)
	var empty := links and _count == 0 and _halves.is_empty()
	if not (empty and _blank):
		queue_redraw()
	_blank = empty


func _draw() -> void:
	if links:
		_draw_links()
		return
	if bar:
		_draw_bar()
		return
	var lit := _lit()
	var col := color_for(mult)
	var at_cap := mult >= Game.chain_max() - 0.01 and mult > 1.01
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012) if at_cap else 0.0
	var h := size.y * 0.62
	# The spinal cord behind the bones, which drains like a fuse.
	var cord_y := size.y * 0.42
	draw_line(Vector2(6, cord_y), Vector2(size.x - 6, cord_y), Color(0, 0, 0, 0.75), 9.0)
	if mult > 1.01:
		draw_line(Vector2(6, cord_y), Vector2(6 + (size.x - 12) * drain, cord_y), Color(col.r, col.g, col.b, 1.0), 5.0)
	for i in COUNT:
		var amount := clampf(lit - i, 0.0, 1.0)
		var c := _center(i)
		var s := 1.0
		if amount >= 1.0 and i == floori(lit) - 1:
			s += _pop * 0.35
		s += glow * 0.08 * amount
		var w := _step() * 0.62 * s
		var hh := h * s
		# Version 386 (visual review of v383, fix 4): an empty vertebra is a faint bone with a
		# pale edge, not a black one on the dark pill, so the six slots to fill always read;
		# the one filling up now glows brighter as it fills.
		var empty := Color(0.55, 0.5, 0.45, 0.42)
		var fill := empty.lerp(col, amount)
		if amount > 0.0 and amount < 1.0:
			fill = empty.lerp(col, 0.3 + amount * 0.45)
		var edge := Color(0.95, 0.9, 0.8, 0.55) if amount < 1.0 else col.lerp(Color.WHITE, 0.45 + glow * 0.4)
		_vertebra(c, w, hh, fill, edge)
	for sh in _shards:
		var a: float = sh.life
		var pts := PackedVector2Array()
		for k in 3:
			pts.append(sh.p + Vector2(9, 0).rotated(sh.rot + TAU * k / 3.0) * (0.6 + k * 0.3))
		draw_colored_polygon(pts, Color(sh.col.r, sh.col.g, sh.col.b, a))


## The fuse: a dark rounded track; the fill is the time the chain has left, in the chain's
## colour (bone, gold, red-hot), with a white-hot tip. It glows at the cap.
func _draw_bar() -> void:
	var col := color_for(mult)
	var at_cap := mult >= Game.chain_max() - 0.01 and mult > 1.01
	var glow := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012) if at_cap else 0.0
	var r := Rect2(Vector2.ZERO, size)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.8)
	track.set_corner_radius_all(int(size.y * 0.5))
	track.border_color = Color(1.0, 0.92, 0.8, 0.35)
	track.set_border_width_all(1)
	draw_style_box(track, r)
	if mult > 1.01 and drain > 0.0:
		var w := maxf(size.y, (size.x - 2.0) * drain)
		var fill := StyleBoxFlat.new()
		# (v416: the last third of the fuse flashes, so running out is seen, not read)
		var low := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.016) if drain < 0.34 else 0.0
		fill.bg_color = col.lerp(Color.WHITE, glow * 0.35 + low * 0.45)
		fill.set_corner_radius_all(int(size.y * 0.5))
		draw_style_box(fill, Rect2(Vector2(1, 1), Vector2(w, size.y - 2.0)))
		var tip := Vector2(1.0 + w - size.y * 0.5, size.y * 0.5)
		# a burning spark at the fuse's end: a soft halo in the chain's colour round a white core
		var flick := 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.03)
		draw_circle(tip, size.y * 0.85 * flick, Color(col.r, col.g, col.b, 0.35))
		draw_circle(tip, size.y * 0.42 * (1.0 + _pop * 0.5), Color(1, 1, 0.95, 0.95))
	for sh in _shards:
		var a: float = sh.life
		var pts := PackedVector2Array()
		for k in 3:
			pts.append(sh.p + Vector2(7, 0).rotated(sh.rot + TAU * k / 3.0) * (0.6 + k * 0.3))
		draw_colored_polygon(pts, Color(sh.col.r, sh.col.g, sh.col.b, a))


## One vertebra: a rounded body with a wing on each side and a spike on top.
func _vertebra(c: Vector2, w: float, h: float, fill: Color, edge: Color) -> void:
	var body := PackedVector2Array([
		c + Vector2(-w * 0.28, -h * 0.5), c + Vector2(0, -h * 0.62), c + Vector2(w * 0.28, -h * 0.5),
		c + Vector2(w * 0.32, -h * 0.12), c + Vector2(w * 0.5, -h * 0.2), c + Vector2(w * 0.56, h * 0.05),
		c + Vector2(w * 0.32, h * 0.12), c + Vector2(w * 0.26, h * 0.48), c + Vector2(0, h * 0.4),
		c + Vector2(-w * 0.26, h * 0.48), c + Vector2(-w * 0.32, h * 0.12), c + Vector2(-w * 0.56, h * 0.05),
		c + Vector2(-w * 0.5, -h * 0.2), c + Vector2(-w * 0.32, -h * 0.12)])
	draw_colored_polygon(body, fill)
	var closed := body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, edge, 2.5, true)


## Version 615 (fix 2): the chain of links. Face-on rings and edge-on links take turns, the
## way a real chain lies; a soft glow of the chain's colour sits behind the lit ones.
## Build 946 (the cheapest phones): the engine draws every little piece of a soft-edged line
## as nine shapes, so a long chain was 7,000 shapes a frame, nine in ten of all the screen
## drew. Now each kind of link is worked out once as a Stamp and pressed down where it is
## needed: one triangle list for the edge-on links, one for the loops, one for the crossings.
func _draw_links() -> void:
	var cy := size.y * 0.5
	var col := color_for(mult)
	var at_cap := mult >= Game.chain_max() - 0.01 and mult > 1.01
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
	var hot := clampf((mult - HOT_FROM) / (Game.CHAIN_FULL - HOT_FROM), 0.0, 1.0)   # (the glow grows with the chain; round-3: from x1.5)
	var p := pitch()
	var n := _count
	# how many links are still burning: they cool from the far end as the time runs out
	var lit_n := n * drain if mult > 1.01 else 0.0
	var low := drain < 0.34
	var flick := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	var cool := Color(0.36, 0.33, 0.31)
	if n > 0 and lit_n > 0.0:
		# the glow behind the burning part of the chain
		var gl := Color(col.r, col.g, col.b, 0.16 + 0.18 * hot + (0.14 * beat if at_cap else 0.0))
		var x1 := _link_x(maxi(ceili(lit_n) - 1, 0), p)
		draw_rect(Rect2(Vector2(4.0, cy - LINK_H * 0.42), Vector2(x1 - 4.0 + 8.0, LINK_H * 0.84)), gl)
		var dots: Array[Transform2D] = []
		var disc := _stamp("disc", 0.0)
		var disc_cols := disc.plain(Color(col.r, col.g, col.b, 0.1 + 0.1 * hot))
		var wide := Vector2.ONE * LINK_H * (0.5 + 0.12 * hot)
		var inks: Array[PackedColorArray] = []
		for i in ceili(lit_n):
			dots.append(Transform2D(0.0, wide, 0.0, Vector2(_link_x(i, p), cy)))
			inks.append(disc_cols)
		disc.press(self, dots, inks)
	# Version 644 (12-critic review of 633, fix 2: "the chain meter's bone links read as a row of
	# zeros: x3.0 000000000 looks like a score counter, not a chain"; "real iron links"): the
	# links are a real chain seen from the side. Face-on links are long flat loops (wider than
	# tall, never round like a 0) and the edge-on links between them pass through their holes,
	# in front of one loop's wire and behind the next one's, so they read as hooked together.
	if n > 0:
		var ha := link_half(p)
		var edge := _stamp("edge", ha)
		var loop := _stamp("loop", ha)
		var cross := _stamp("cross", 0.0)
		var at: Array = [[] as Array[Transform2D], [] as Array[Transform2D], [] as Array[Transform2D]]   # edge-on links, loops, crossings
		var ink: Array = [[] as Array[PackedColorArray], [] as Array[PackedColorArray], [] as Array[PackedColorArray]]
		var was_sz := 1.0
		var was_col := col
		for i in n:
			var lit := float(i) < lit_n
			var c := col if lit else cool
			# (the flicker and the newest link's flash move in eighths: their colours are kept)
			if lit and low and i == ceili(lit_n) - 1:
				c = c.lerp(Color.WHITE, 0.5 * roundf(flick * 8.0) / 8.0)   # (the last burning link flickers: keep killing)
			var sz := 1.0
			if i == n - 1 and _new_pop > 0.0:
				sz += _new_pop * 0.7
				c = c.lerp(Color.WHITE, ceilf(_new_pop * 8.0) / 8.0 * 0.8)
			if at_cap and lit:
				sz += 0.06 * beat
			var x := _link_x(i, p)
			var k := 1 - i % 2   # 0 = edge-on, 1 = a loop
			at[k].append(Transform2D(0.0, Vector2(sz, sz), 0.0, Vector2(x, cy)))
			ink[k].append((edge if k == 0 else loop).tinted(c))
			if k == 1 and i > 0:
				# the edge-on link before this loop again, where it crosses in front of its near wire
				at[2].append(Transform2D(0.0, Vector2(1.0, was_sz), 0.0, Vector2(x - ha * sz, cy)))
				ink[2].append(cross.tinted(was_col))
			was_sz = sz
			was_col = c
		edge.press(self, at[0], ink[0])    # whole (their far halves stay behind the loops)
		loop.press(self, at[1], ink[1])
		cross.press(self, at[2], ink[2])
	# a spark where the burning part ends
	if n > 0 and lit_n > 0.0 and mult > 1.01:
		var tip := Vector2(_link_x(maxi(ceili(lit_n) - 1, 0), p) + p * 0.5, cy)
		draw_circle(tip, 7.0 * (1.0 + 0.2 * flick), Color(col.r, col.g, col.b, 0.4))
		draw_circle(tip, 3.2, Color(1, 1, 0.95, 0.95))
	if not _halves.is_empty():
		# (all the halves of one snap share its colour and fade together)
		var kinds := {}   # [half a loop?, its size] -> [stamp, places, colours]
		for h in _halves:
			var key := "%s %.1f" % [h.face, h.rx]
			if not kinds.has(key):
				var st := _stamp("half" if h.face else "half edge", h.rx)
				var hc := Color(h.col, clampf(h.life * 1.4, 0.0, 1.0))
				kinds[key] = [st, [] as Array[Transform2D], [] as Array[PackedColorArray], st.flat(Color(0.06, 0.04, 0.05, hc.a), hc)]
			var kind: Array = kinds[key]
			kind[1].append(Transform2D(h.rot, Vector2(h.side, 1.0), 0.0, h.p))
			kind[2].append(kind[3])
		for key in kinds:
			kinds[key][0].press(self, kinds[key][1], kinds[key][2])


## v644: a link's half-length at pitch `p`: a loop's hole is one pitch long, plus its wire.
const LINK_T := 2.4   # the iron's thickness
const LOOP_ASPECT := 1.45   # a loop is this much wider than tall

static func link_half(p: float) -> float:
	return p * 0.5 + LINK_T * 1.15 + 0.6


## Iron tinted by the chain's heat: grey iron when cold, glowing in the chain's colour lit.
static func _iron(col: Color) -> Color:
	return Color(0.4, 0.38, 0.4, col.a).lerp(Color(col.r, col.g, col.b, col.a), 0.8)


## One kind of link worked out once as triangles round its own middle (a Stamp), kept for the
## whole game: "edge" and "loop" for links `a` long each side, "cross" (a piece of edge-on
## link over the next loop's near wire, whose middle is that wire's outer edge), "half" and
## "half edge" (a snapped link's right-hand half) and "disc" (a round soft spot, 1 wide).
static var _stamps := {}

static func _stamp(kind: String, a: float) -> Stamp:
	var key := "%s %.2f" % [kind, a]
	if _stamps.has(key):
		return _stamps[key]
	var s := Stamp.new()
	match kind:
		"loop":
			# a long flat ring of iron, dark-inked, lit along its top, darker underneath
			var r := a / LOOP_ASPECT - LINK_T * 0.5   # (the wire's middle line: a stadium of straight sides and round ends)
			var hx := a - LINK_T * 0.5 - r
			var ring := PackedVector2Array()
			for k in 9:
				var ang := -PI * 0.5 + PI * k / 8.0
				ring.append(Vector2(hx + cos(ang) * r, sin(ang) * r))
			for k in 9:
				var ang := PI * 0.5 + PI * k / 8.0
				ring.append(Vector2(-hx + cos(ang) * r, sin(ang) * r))
			ring.append(ring[0])
			s.line(ring, Stamp.INK, LINK_T + 2.6, true)
			s.line(ring, Stamp.IRON, LINK_T, true)
			s.line([Vector2(-hx, -r - LINK_T * 0.18), Vector2(hx, -r - LINK_T * 0.18)], Stamp.LIGHT, 1.1, true)
			s.line([Vector2(-hx, r + LINK_T * 0.2), Vector2(hx, r + LINK_T * 0.2)], Stamp.SHADE, 1.0, true)
		"edge", "cross":
			# a bar of iron as long as a loop (smooth edges on whole links only)
			var x0 := -a + LINK_T * 0.6 if kind == "edge" else -2.0
			var x1 := a - LINK_T * 0.6 if kind == "edge" else LINK_T + 2.0
			var h := LINK_T * 1.45
			s.line([Vector2(x0, 0), Vector2(x1, 0)], Stamp.INK, h + 2.6, kind == "edge")
			s.line([Vector2(x0, 0), Vector2(x1, 0)], Stamp.IRON, h, kind == "edge")
			s.line([Vector2(x0, -h * 0.28), Vector2(x1, -h * 0.28)], Stamp.LIGHT, 1.0, false)
		"half", "half edge":
			var ry := a / LOOP_ASPECT if kind == "half" else LINK_T * 0.8
			var arc := PackedVector2Array()
			for i in 11:
				var ang: float = -PI * 0.5 + PI * i / 10.0
				arc.append(Vector2(cos(ang) * a, sin(ang) * ry))
			s.line(arc, Stamp.INK, 5.6, true)
			s.line(arc, Stamp.IRON, 3.0, true)
		"disc":
			s.disc(24)
	_stamps[key] = s
	return s


class Stamp:
	enum { INK, IRON, LIGHT, SHADE }
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	var part := PackedByteArray()      # each corner's part of the link (INK, IRON, ...)
	var solid := PackedFloat32Array()  # 1, or 0 on a soft edge's outside
	var _many := PackedInt32Array()    # the triangles of _made of them in a row
	var _made := 0
	var _tints := {}                   # a chain colour -> every corner's colour

	func line(path: PackedVector2Array, what: int, width: float, smooth: bool) -> void:
		var b := ShapeBatch.new(null)
		b.draw_polyline(path, Color.WHITE, width, smooth)
		var base := pts.size()
		pts.append_array(b._pts)
		for c in b._cols:
			part.append(what)
			solid.append(c.a)
		for i in b._idx:
			idx.append(base + i)

	func disc(sides: int) -> void:
		pts.append(Vector2.ZERO)
		for k in sides:
			pts.append(Vector2.from_angle(TAU * k / sides))
			idx.append_array([0, 1 + k, 1 + (k + 1) % sides])

	## Every corner's colour for a link of colour `col`. Kept: a chain has few colours at a time.
	func tinted(col: Color) -> PackedColorArray:
		if _tints.has(col):
			return _tints[col]
		if _tints.size() >= 48:
			_tints.clear()
		var out := _coloured([Color(0.05, 0.035, 0.045, 0.96), ChainSpine._iron(col), Color(1, 1, 1, 0.55 if part.has(SHADE) else 0.5), Color(0, 0, 0, 0.35)])
		_tints[col] = out
		return out

	func flat(ink: Color, body: Color) -> PackedColorArray:
		return _coloured([ink, body, body, body])

	func plain(col: Color) -> PackedColorArray:
		var out := PackedColorArray()
		out.resize(pts.size())
		out.fill(col)
		return out

	func _coloured(by_part: Array[Color]) -> PackedColorArray:
		var out := PackedColorArray()
		out.resize(pts.size())
		for i in pts.size():
			var c := by_part[part[i]]
			out[i] = Color(c, c.a * solid[i])
		return out

	## Draws one at every place in `at`, each with its corners' colours: one triangle list.
	func press(item: CanvasItem, at: Array[Transform2D], cols: Array[PackedColorArray]) -> void:
		if at.is_empty():
			return
		while _made < at.size():
			for i in idx:
				_many.append(_made * pts.size() + i)
			_made += 1
		var all := PackedVector2Array()
		var ink := PackedColorArray()
		for i in at.size():
			all.append_array(at[i] * pts)
			ink.append_array(cols[i])
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), _many.slice(0, at.size() * idx.size()), all, ink)
