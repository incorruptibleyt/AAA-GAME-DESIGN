extends CanvasLayer
## (no class_name: loaded by path, see WM in game.gd, damage_number.gd, health_bar.gd, enemy.gd)
## Version 440 (road to 9.5, Phase 1 rebuild 1: one label layer).
## Every mark that belongs to something in the fight (elite names, skeleton health bars,
## damage numbers and words) is drawn here, flat on the screen, above the 3D world and
## below the HUD. Before, each was its own 3D sign: they sank behind horns and heads, piled
## on top of each other, sat on the hero and faded grey. The 3D signs still do their own
## timing and placing (they are kept, unseen: render layer 0); this layer reads them each
## frame and lays them out together:
##  - nothing is drawn under the top HUD or over DASH and the special,
##  - nothing but the hero's own number is drawn on the hero,
##  - no two marks overlap: a mark that would steps up (or down, or aside) to a free spot,
##    in order of importance (hero > boss > elite name > number > health bar),
##  - an elite's name pill (shown only the first time its kind is met) always reads.

const LAYER := 5   # above the world, below the HUD (10)
## (round-4 fix 5, 40 critics on build 795: "normal hits are small white numbers, 11 and 13,
## that vanish on the sand floor") a quarter bigger on a thicker ink edge and a darker drop
const NUM_PX := 37.0      # a number's size at scale 1 (screen points; the screen is 540 wide) (was 30)
const NUM_EDGE := 9       # its ink edge (was 7)
const BAR_H := 7.0
const PAD := 3.0
## Build 946 (the cheapest phones): the engine keeps a set of letter pictures for every text
## size and edge it has ever drawn, and a number popping from 16 to 66 points in four coats
## (drop, ink, hot line, white) made about 160 sets: 130 MB on the graphics side and as much
## again in plain memory by a run's second room, each made in the middle of a fight. Numbers
## are now drawn from these few sizes only, stretched a little to the size wanted.
const SHEETS := [22, 30, 37, 48, 62]   # (37 = a plain number at rest: drawn exactly)
static var _most := 0   # the biggest of them this phone uses
var _primed := 0

static var me: CanvasLayer
## Robot (frame probe): marks this frame that found no free spot and were drawn anyway,
## and marks drawn over the hero (other than the hero's own number).
var forced := 0
var on_hero := 0
var drawn := 0
var _why_n := 0

var _canvas: Control
var _font: Font
var _named := {}   # enemy id -> msec its name first showed


func _init() -> void:
	layer = LAYER
	me = self
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_marks)
	add_child(_canvas)
	_font = Hud.UI_FONT


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


## Hides a 3D sign from the camera (its logic keeps running; this layer draws it).
static func hide_3d(n: Node) -> void:
	var vi := n as VisualInstance3D
	if vi != null:
		vi.layers = 0
	for c in n.get_children():
		hide_3d(c)


class Mark:
	var kind := ""        # "hero", "boss", "tag", "elite", "num", "bar"
	var at := Vector2.ZERO
	var size := Vector2.ZERO
	var rect := Rect2()
	var alpha := 1.0
	var text := ""
	var col := Color.WHITE
	var px := 22.0
	var fill := 1.0
	var icon: Texture2D
	var short := false
	var edge := Color(0, 0, 0, 0)   # (round-2 fix 5: a hot line inside a number's ink edge)


func _draw_marks() -> void:
	forced = 0
	on_hero = 0
	drawn = 0
	_prime()
	if Game.world == null or Game.hud == null or not Game.hud.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or Game._lobby > 0.5 or Game.loading != "":
		return   # (the warm-up's test numbers and names stay unseen)
	var vs := get_viewport().get_visible_rect().size
	var marks: Array = []
	_gather_numbers(cam, marks)
	_gather_tags(cam, marks)
	_gather_elites(cam, marks)
	_gather_bars(cam, marks)
	if marks.is_empty():
		return
	var order := {"hero": 0, "boss": 1, "tag": 2, "elite": 3, "num": 4, "bar": 5}
	marks.sort_custom(func(a: Mark, b: Mark) -> bool: return order[a.kind] < order[b.kind])
	# keep-out zones
	var top := Game.hud.fight_top() + 2.0   # (the top bar, or the boss bar; not top_band, which is the old, deeper lane for numbers)
	var zones: Array = [Rect2(0, 0, vs.x, top)]
	var br: Rect2 = Game.hud.button_rect()
	if br.size != Vector2.ZERO:
		zones.append(br.grow(4.0))
	# (40-critic review of 766, fix 6: "keep the race widgets in a reserved lane"): no name tag
	# or number over the Crypt Race's column of clock, track and faces.
	var rb: Control = Game.hud.race_bar
	if rb != null and rb.is_visible_in_tree():
		zones.append(rb.get_global_rect().grow(4.0))
	var hero_box := _hero_box(cam)
	var placed: Array = []
	for m: Mark in marks:
		var keep_out: Array = zones.duplicate()
		if hero_box.size != Vector2.ZERO:
			keep_out.append(hero_box)   # (766 review fix 2: the hero's own number too, "-56 sits on his face")
		if m.at.y < top - 4.0 or m.at.y > vs.y or m.at.x < -20.0 or m.at.x > vs.x + 20.0:
			continue   # its owner is off the screen or up under the top bar (the edge arrows point to it)
		var spot: Variant = _find_spot(m, keep_out, placed, vs, hero_box)
		if spot == null:
			if m.kind == "bar" or m.kind == "elite":
				continue   # a bar with nowhere to go waits for the next frame
			forced += 1
			if OS.has_environment("FRAMEPROBE") and _why_n < 12:
				_why_n += 1
				print("MARKS forced %s '%s' at %s size %s top %.0f buttons %s hero %s placed %d" % [m.kind, m.text, str(m.at.round()), str(m.size.round()), top, str(br), str(hero_box), placed.size()])
			m.rect = Rect2(m.at - m.size * 0.5, m.size)
			if hero_box.size != Vector2.ZERO and m.rect.intersects(hero_box):
				continue   # never a faded mark over the hero: it waits for a free spot
			m.alpha *= 0.45
		else:
			m.rect = spot
		if m.kind != "hero" and hero_box.size != Vector2.ZERO and m.rect.intersects(hero_box):
			on_hero += 1
		placed.append(m.rect.grow(PAD))
		_paint(m)
		drawn += 1


## The size whose letters a number `px` tall is drawn from: the nearest one.
static func sheet(px: float) -> int:
	if _most == 0:
		_most = 48 if Game.low_memory_phone() else 99   # (the biggest needs pictures four times the size)
	var best: int = SHEETS[0]
	for s: int in SHEETS:
		if s > _most:
			break
		if absf(log(px / s)) < absf(log(px / best)):
			best = s
	return best


## While the game loads (behind the loading screen) every size's digits are drawn once, so
## none is made in the middle of a fight.
func _prime() -> void:
	if Game.loading == "" or _primed >= SHEETS.size() * 4:
		return
	var size: int = SHEETS[_primed / 4]
	var edge: int = [0, NUM_EDGE, NUM_EDGE + 3, NUM_EDGE - 2][_primed % 4]
	_primed += 1
	if size != sheet(size):
		return
	if edge > 0:
		_canvas.draw_string_outline(_font, Vector2(0, 80), "0123456789-+", HORIZONTAL_ALIGNMENT_LEFT, -1, size, edge, Color(0, 0, 0, 0.01))
	else:
		_canvas.draw_string(_font, Vector2(0, 80), "0123456789-+", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.01))


## The first free spot for a mark: where it wants to be, else a step up, two up, a step
## down, a step left or right. Null when every one is taken.
func _find_spot(m: Mark, keep_out: Array, placed: Array, vs: Vector2, hero_box := Rect2()) -> Variant:
	var h := m.size.y + PAD * 2.0
	var w := m.size.x * 0.6 + PAD * 2.0
	var tries: Array = [Vector2.ZERO, Vector2(0, -h), Vector2(0, -h * 2.0), Vector2(0, h), Vector2(-w, 0), Vector2(w, 0), Vector2(0, -h * 3.0),
		# Version 463 (review of 456, fix 4): wider and diagonal steps, so a number by the
		# hero finds room beside them (on a wide screen 6% of marks found none and were
		# laid over another, faded)
		Vector2(-w, -h), Vector2(w, -h), Vector2(-w * 2.0, 0), Vector2(w * 2.0, 0), Vector2(-w * 2.0, -h), Vector2(w * 2.0, -h), Vector2(0, h * 2.0), Vector2(-w, h), Vector2(w, h)]
	if m.kind == "hero":
		tries = [Vector2.ZERO, Vector2(0, -h), Vector2(-w, 0), Vector2(w, 0)]
		if hero_box.size != Vector2.ZERO:
			# (766 review fix 2) beside the hero's head, right then left, else just over the
			# 'you' arrow: never on the hero's face
			var side_y := hero_box.position.y + hero_box.size.y * 0.25 - m.at.y
			var right := hero_box.end.x + 4.0 + m.size.x * 0.5 - m.at.x
			var left := hero_box.position.x - 4.0 - m.size.x * 0.5 - m.at.x
			var over := hero_box.position.y - 4.0 - m.size.y * 0.5 - m.at.y
			tries = [Vector2(right, side_y), Vector2(left, side_y), Vector2(hero_box.get_center().x - m.at.x, over), Vector2(right, side_y - h), Vector2(left, side_y - h)]
	for t: Vector2 in tries:
		var r := Rect2(m.at + t - m.size * 0.5, m.size)
		# inside the screen, with a margin
		r.position.x = clampf(r.position.x, 6.0, vs.x - r.size.x - 6.0)
		if r.position.y < 0.0 or r.end.y > vs.y:
			continue
		var ok := true
		for z: Rect2 in keep_out:
			if z.intersects(r):
				ok = false
				break
		if ok:
			for p: Rect2 in placed:
				if p.intersects(r):
					ok = false
					break
		if ok:
			return r
	return null


func _hero_box(cam: Camera3D) -> Rect2:
	var h := Game.hero
	if h == null or not is_instance_valid(h) or h.dead or cam.is_position_behind(h.global_position):
		return Rect2()
	var feet := cam.unproject_position(h.global_position)
	var head := cam.unproject_position(h.global_position + Vector3.UP * 1.9)
	var tall := maxf(feet.y - head.y, 10.0)
	# (with the 'you are here' arrow over the head, and the ring at the feet)
	return Rect2(Vector2(feet.x - tall * 0.42, head.y - tall * 0.3), Vector2(tall * 0.84, tall * 1.38))


func _gather_numbers(cam: Camera3D, out: Array) -> void:
	for c in Game.world.get_children():
		var dn := c as DamageNumber
		if dn == null or not dn.visible or dn.modulate.a < 0.03 or dn.text == "" or dn.get_viewport() != get_viewport():
			continue
		if cam.is_position_behind(dn.global_position):
			continue
		var m := Mark.new()
		var mine := dn._follow != null and is_instance_valid(dn._follow) and dn._follow.team == Actor.Team.HERO
		m.kind = "hero" if mine else ("boss" if dn._boss else "num")
		m.text = dn.text
		m.col = Color(dn.modulate, 1.0)
		if dn._hot > 0 and not dn._crit:
			m.edge = DamageNumber.CHAIN_EDGE[dn._hot - 1]
		# solid until the last quarter of its life, then a quick fade (never a grey ghost)
		m.alpha = clampf(dn.modulate.a * 1.6, 0.0, 1.0)
		m.px = clampf(NUM_PX * dn.scale.x, 16.0, 66.0 if dn._crit else 54.0)   # (v485: a crit may be bigger) (round-4 fix 5: 60/46)
		m.at = cam.unproject_position(dn.global_position)
		var sh := sheet(m.px)
		var tw := _font.get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sh).x * m.px / sh
		m.size = Vector2(tw + NUM_EDGE, m.px * 1.05)
		out.append(m)


func _gather_tags(cam: Camera3D, out: Array) -> void:
	var now := Time.get_ticks_msec()
	for a in Actor.all:
		var en := a as Enemy
		if en == null or en.dead or en._tag == null or not en._tag.visible or en.get_viewport() != get_viewport():
			continue
		if cam.is_position_behind(en._tag.global_position):
			continue
		var id := en.get_instance_id()
		if not _named.has(id):
			_named[id] = now
		var m := Mark.new()
		m.kind = "tag"
		if en._bar != null and en._bar.visible:
			m.fill = clampf(en.health / en.max_health, 0.0, 1.0)
		else:
			m.fill = -1.0
		m.text = en._tag.text
		m.col = Color(en._tag.modulate, 1.0)
		m.alpha = 1.0 if en._tag_age <= Enemy.TAG_LIFE else clampf(en._tag_a, 0.0, 1.0)   # (the 3D tag faded under top_band; here the keep-out zones place it; v497: it fades away after TAG_LIFE)
		m.icon = en._tag_icon.texture if en._tag_icon != null and en._tag_icon.visible else null
		m.short = false   # (an elite's tag only shows the first time its kind is met, so the name stays)
		m.px = 17.0
		m.at = cam.unproject_position(en._tag.global_position)
		var tw := 0.0 if m.short else _font.get_string_size(m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(m.px)).x
		var icon_w := 20.0 if m.icon != null else 0.0
		m.size = Vector2(tw + icon_w + (26.0 if not m.short else 10.0), 27.0)
		out.append(m)
	if _named.size() > 200:
		_named.clear()


## (766 review fix 1, "elite identity is text only: once the name has gone it reads as a
## plain skeleton"): every elite that is up wears a small mark over its head for its whole
## life: its kind's picture in a ring of the kind's colour, beside a gold-framed health bar
## a little wider than a skeleton's. The name pill (first meeting only) still comes first.
const ELITE_BAR_W := 60.0
const ELITE_H := 24.0

func _gather_elites(cam: Camera3D, out: Array) -> void:
	for a in Actor.all:
		var en := a as Enemy
		if en == null or en.dead or not en.elite or not en.elite_up or en.is_boss or en.get_viewport() != get_viewport():
			continue
		if not en.can_be_hit():
			continue   # (under the water, in the void, or not yet out of the floor: no body to mark)
		if en._tag != null and en._tag.visible:
			continue   # (its name pill is up, with its health along it)
		var at := en.elite_mark_at()
		if cam.is_position_behind(at):
			continue
		var m := Mark.new()
		m.kind = "elite"
		m.at = cam.unproject_position(at)
		m.fill = clampf(en.health / en.max_health, 0.0, 1.0)
		m.col = Color(Enemy.ELITE_MOVES[en.elite_move].col, 1.0) if Enemy.ELITE_MOVES.has(en.elite_move) else Color(0.78, 0.38, 1.0)
		m.icon = en.elite_icon
		m.alpha = 1.0 - 0.6 * HealthBar.near_hero(en.global_position)
		m.size = Vector2(ELITE_H + 4.0 + ELITE_BAR_W, ELITE_H)
		out.append(m)


func _gather_bars(cam: Camera3D, out: Array) -> void:
	for a in Actor.all:
		var en := a as Enemy
		if en == null or en.dead or en._bar == null or not en._bar.visible or en.get_viewport() != get_viewport():
			continue
		if en._tag != null and en._tag.visible:
			continue   # (an elite with its name up shows its health along the name pill)
		if en.elite and en.elite_up:
			continue   # (766 review fix 1: an elite's own mark carries its health)
		var b: HealthBar = en._bar
		if cam.is_position_behind(b.global_position):
			continue
		var m := Mark.new()
		m.kind = "bar"
		m.at = cam.unproject_position(b.global_position)
		var right := cam.unproject_position(b.global_position + cam.global_transform.basis.x * b._width * 0.5)
		var w := clampf((right.x - m.at.x) * 2.0, 26.0, 70.0)
		m.size = Vector2(w + 4.0, BAR_H + 4.0)
		m.fill = clampf(en.health / en.max_health, 0.0, 1.0)
		m.alpha = b._keep
		out.append(m)


func _paint(m: Mark) -> void:
	var r := m.rect
	match m.kind:
		"elite":
			# the kind's picture in a disc ringed with its colour
			var c := Vector2(r.position.x + ELITE_H * 0.5, r.get_center().y)
			_canvas.draw_circle(c, ELITE_H * 0.5 + 1.0, Color(Hud.INK, 0.9 * m.alpha))
			_canvas.draw_circle(c, ELITE_H * 0.5 - 1.0, Color(m.col, 0.95 * m.alpha))
			_canvas.draw_circle(c, ELITE_H * 0.5 - 3.0, Color(0.06, 0.03, 0.09, 0.95 * m.alpha))
			if m.icon != null:
				var s := ELITE_H - 6.0
				_canvas.draw_texture_rect(m.icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, m.alpha))
			# a gold-framed bar, a little taller than a skeleton's
			var b := Rect2(r.position.x + ELITE_H + 3.0, r.get_center().y - 6.5, r.size.x - ELITE_H - 3.0, 13.0)
			_canvas.draw_rect(b.grow(1.0), Color(Hud.INK, 0.9 * m.alpha))
			_canvas.draw_rect(b, Color(1.0, 0.8, 0.32, m.alpha))
			var inner := b.grow(-2.0)
			_canvas.draw_rect(inner, Color(0.08, 0.03, 0.06, m.alpha))
			_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * m.fill, inner.size.y)), Color(1.0, 0.25, 0.22, m.alpha))
		"bar":
			var ink := Color(Hud.INK, 0.85 * m.alpha)
			_canvas.draw_rect(r, ink)
			var inner := r.grow(-2.0)
			_canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * m.fill, inner.size.y)), Color(1.0, 0.25, 0.22, m.alpha))
		"tag":
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.03, 0.08, 0.9 * m.alpha)
			sb.border_color = Color(m.col, 0.95 * m.alpha)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(int(r.size.y * 0.5))
			_canvas.draw_style_box(sb, r)
			if m.fill >= 0.0:   # its health, a strip along the bottom of the pill
				var strip := Rect2(r.position.x + r.size.y * 0.35, r.end.y - 6.0, r.size.x - r.size.y * 0.7, 4.0)
				_canvas.draw_rect(strip, Color(Hud.INK, m.alpha))
				_canvas.draw_rect(Rect2(strip.position, Vector2(strip.size.x * m.fill, strip.size.y)), Color(1.0, 0.25, 0.22, m.alpha))
			var x := r.position.x + (5.0 if m.short else 9.0)
			if m.icon != null:
				var s := 18.0
				_canvas.draw_texture_rect(m.icon, Rect2(Vector2(x, r.get_center().y - s * 0.5), Vector2(s, s)), false, Color(1, 1, 1, m.alpha))
				x += 21.0
			if not m.short:
				var base := r.get_center().y + m.px * 0.36
				_canvas.draw_string_outline(_font, Vector2(x, base), m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(m.px), 5, Color(Hud.INK, m.alpha))
				_canvas.draw_string(_font, Vector2(x, base), m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(m.px), Color(m.col, m.alpha))
		_:
			var base := Vector2(r.position.x + NUM_EDGE * 0.5, r.get_center().y + m.px * 0.36)
			# v485 (review of 479, fix 6): a solid drop under the ink edge, so a number reads as
			# a thick sticker on bright or metal floors, not a thin see-through outline.
			var drop := maxf(2.0, m.px * 0.09)
			var sh := sheet(m.px)
			var by := m.px / sh   # (the letters of the nearest size, stretched: see SHEETS)
			_canvas.draw_set_transform(base, 0.0, Vector2(by, by))
			base = Vector2.ZERO
			_canvas.draw_string_outline(_font, Vector2(drop * 0.5, drop) / by, m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sh, NUM_EDGE + 3, Color(0, 0, 0, 0.8 * m.alpha))   # (round-4 fix 5: 0.55, +2)
			_canvas.draw_string_outline(_font, base, m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sh, NUM_EDGE, Color(Hud.INK, m.alpha))
			if m.edge.a > 0.0:
				# (round-2 fix 5: a hit made on a hot chain has a hot line between ink and white)
				_canvas.draw_string_outline(_font, base, m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sh, NUM_EDGE - 2, Color(m.edge, m.alpha))
			_canvas.draw_string(_font, base, m.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sh, Color(m.col, m.alpha))
			_canvas.draw_set_transform(Vector2.ZERO)
