class_name BlessingIcon
extends Control
## A small drawn badge for a blessing. Every blessing has its own picture (an eye for
## Keen Eye, a magnet for Treasure Magnet...) inside a ring in its family colour.
## Synergies get a gold star behind the picture. A blessing with no picture of its own
## falls back to its family's: a bolt, a flame, a snowflake or a bone.

const DARK := Color(0.1, 0.08, 0.12)
const HOT := Color(1, 0.92, 0.5)

var id := ""
var family := "bolt"
var color := Color.WHITE
var synergy := false
var _form_pic: Texture2D   # (a Final Form's: held here, as a drawing alone doesn't keep it)
## Build 991: every blessing has a painted picture (art/ui/blessings/<id>.webp, made on
## Higgsfield in the charms' painted manner); the drawings below stay for doors and anything
## without one.
var _paint: Texture2D
## Jan 2 2027 (review of 1002, fix 6): at row size (40 px or less) the painted picture sits
## big on a plain disc of its family's colour with a thick ink edge, instead of the dark lit
## badge: the small ones were muddy blobs.
var small := false
## Draws the badge bigger (the doors use 1.6). Set before adding it to a container.
var zoom := 1.0:
	set(v):
		zoom = v
		custom_minimum_size = Vector2(64, 64) * v
		size = custom_minimum_size
		queue_redraw()
# Where and how big the picture is drawn; the helpers below work in a 40 x 40 box around it.
var _c := Vector2.ZERO
var _k := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(64, 64)
	size = Vector2(64, 64)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # (a Final Form's picture is a real one, drawn small)


func show_for(u: Dictionary) -> void:
	id = u.id
	family = u.family
	color = Upgrades.color(u)
	synergy = u.rarity == "synergy"
	_form_pic = FinalForms.picture(id) if FinalForms.is_form(id) else null
	_paint = painted(id)
	queue_redraw()


## A picture that isn't a blessing's own: the doors (doors.gd) use these. An empty
## `icon_id` draws the family's picture.
func show_icon(icon_id: String, fam: String, col: Color) -> void:
	id = icon_id
	family = fam
	color = col
	synergy = false
	_form_pic = null
	_paint = painted(icon_id)
	queue_redraw()


## The shaded badge the picture sits on: a dark ball in the blessing's colour, lit from
## above (a soft glow high on it and a shine), with an ink edge and a drop shadow.
static func painted(pic_id: String) -> Texture2D:
	var path := "res://art/ui/blessings/%s.webp" % pic_id
	return load(path) as Texture2D if pic_id != "" and ResourceLoader.exists(path) else null


func _badge(c: Vector2) -> void:
	draw_circle(c + Vector2(0, 3), 31.0, Color(0, 0, 0, 0.4))
	draw_circle(c, 30.0, Hud.INK)
	var dark := color.darkened(0.82)
	var lit := color.darkened(0.5)
	for i in 8:
		var t := i / 7.0
		draw_circle(c + Vector2(0, -7.0 * t), lerpf(28.5, 9.0, t), dark.lerp(lit, t * t))
	var shine := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		shine.append(c + Vector2(cos(a) * 19.0, -12.0 + sin(a) * 9.0))
	draw_colored_polygon(shine, Color(1, 1, 1, 0.13))


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(zoom, zoom))
	var c := size / 2.0 / zoom
	if _form_pic != null:   # (build 960: a form's own picture bursts out of a gold ring)
		_badge(c)
		draw_arc(c, 28.5, 0.0, TAU, 40, Color(1.0, 0.8, 0.3), 4.0, true)
		draw_texture_rect(_form_pic, Rect2(c - Vector2(36, 36), Vector2(72, 72)), false)
		return
	if small and _paint != null and not synergy:
		draw_circle(c + Vector2(0, 3), 31.0, Color(0, 0, 0, 0.45))
		draw_circle(c, 31.0, Hud.INK)
		draw_circle(c, 26.5, color.darkened(0.15))
		draw_circle(c + Vector2(0, -5), 19.0, color.lightened(0.1))
		_c = c
		_k = 1.0
		draw_texture_rect(_paint, Rect2(c - Vector2(36, 36), Vector2(72, 72)), false)
		return
	_badge(c)
	if synergy:
		var star := PackedVector2Array()
		for i in 16:
			var r := 31.0 if i % 2 == 0 else 22.0
			var a := TAU * i / 16.0 - PI / 2.0
			star.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(star, Color(1.0, 0.78, 0.25, 0.85))
		draw_circle(c, 21.0, Color(0.1, 0.08, 0.12))
	draw_arc(c, 27.5, 0.0, TAU, 40, color, 2.5, true)
	_c = c
	_k = 0.72 if synergy else 1.0
	if _paint != null:   # (it spills a little past the ring, as the charms do)
		var half := 31.0 * _k
		draw_texture_rect(_paint, Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), false)
		return
	match id:
		"damage", "deep_power": _damage()
		"speed", "deep_haste": _speed()
		"crit": _eye()
		"multishot": _twin()
		"rear": _u_turn()
		"pierce": _pierce()
		"diagonal": _fan()
		"fire": _flame(Vector2.ZERO, 1.0)
		"kindling": _kindling()
		"pyre": _pyre()
		"frost": _snowflake()
		"frostbite": _frozen_skull()
		"deepfreeze": _ice_block()
		"vitality", "deep_vigor": _heart()
		"deep_glass": _sword()
		"opening_volley": _rings()
		"last_stand": _blood_drop()
		"blood_rush": _heart()
		"chain_echo": _chain()
		"deep_pierce": _pierce()
		"deep_ward": _shield()
		"deep_steady": _chain()
		"deep_stride": _boot()
		"boots": _boot()
		"magnet": _magnet()
		"greed": _coins()
		"harvest": _scythe()
		"ward": _shield()
		"links": _chain()
		"chain_step": _chain_step()
		"hot_links": _hot_links()
		"marrow": _spine()
		"bounce": _bounce()
		"spark": _spark()
		"orbit": _spinning_bones()
		"blaze_dash": _blaze_dash()
		"phantom": _phantom_dash()
		"cold_snap": _cold_snap()
		"thunder_bones": _thunder_bones()
		"frost_ghost": _frost_ghost()
		"storm_bounce": _storm_bounce()
		"shatter": _shards()
		"bonestorm": _shard_ring()
		"ossuary": _skull()
		"shadowstep": _shadow_step()
		"ricochet": _ricochet()
		"quiver": _returning_knives()
		"riposte": _riposte()
		"cutting_wind": _cutting_wind()
		"aftershock": _double_quake()
		"thunder_catch": _thunder_catch()
		"buzzsaw": _buzzsaw()
		"whirl": _vortex()
		"burning_ground": _burning_ground()
		"frost_orbit": _frost_orbit()
		"meteors": _meteor_crater()
		"iron_grip": _chain()
		"flail": _vortex()
		"cage": _double_quake()
		"wildfire": _wildfire()
		"glacier": _glacier()
		"deadeye": _crosshair()
		"siphon": _siphon()
		"frozen_ground": _frozen_ground()
		"executioner": _executioner()
		"flashfire": _flashfire()
		"splinters": _splinters()
		"overcharge": _overcharge()
		"bloodpact": _blood_drop()
		"shardhunter": _shard()
		"hearth": _brazier()
		"furs": _mitten()
		"gifthunter": _gift()
		"winters_heart": _ice_heart()
		"lead_dance": _dance_dragon()
		"long_fuse": _crackers()
		"lantern_keeper": EventArt.draw_lantern(self, _v(Vector2(0, -1)), 40.0 * _k, 0.8)
		"new_year_fire": _rockets()
		"door_shrine": _shrine()
		"door_curse": _skull()
		"door_champion": _crown()
		"door_dark": _lantern()
		"door_traps": _spike_row()
		# Version 396: the Curses and the Daily Crypt's rules ("c_" + its id).
		"c_heroic": _c_heroic()
		"c_restless": _c_restless()
		"c_gilded": _c_gilded()
		"c_narrow": _c_narrow()
		"c_blood": _c_blood()
		"c_fragile": _c_fragile()
		"c_famine": _c_famine()
		"c_hourglass": _c_hourglass()
		"c_gravepact": _c_gravepact()
		"c_twin": _c_twin()
		"c_brittle": _c_brittle()
		"c_blessed": _c_blessed()
		"c_rich": _coins()
		"c_dice": _c_dice()
		"c_quick": _c_quick()
		"c_hearty": _c_hearty()
		"c_longlinks": _chain()
		"c_glass": _c_glass()
		"c_frenzy": _c_frenzy()
		"c_swarm": _c_swarm()
		"c_hunt": _c_hunt()
		"w_clear": _w_clear()
		"w_rain": _w_rain()
		"w_sand": _w_sand()
		"w_petals": _w_petals()
		"w_snow": _snowflake()
		"w_fireflies": _w_fireflies()
		_:
			match family:
				"bolt": _bolt()
				"flame": _flame(Vector2.ZERO, 1.0)
				"frost": _snowflake()
				"bone": _bone()
				"moon": _crescent()
				"yule": _snowflake()
				"lantern": EventArt.draw_lantern(self, _v(Vector2(0, -1)), 40.0 * _k, 0.8)


# ---------------------------------------------------------------- drawing helpers

func _v(p: Vector2) -> Vector2:
	return _c + p * _k


func _ln(a: Vector2, b: Vector2, w: float, col := color) -> void:
	draw_line(_v(a), _v(b), col, w * _k, true)


func _poly(pts: Array, col := color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(_v(p))
	draw_colored_polygon(out, col)


func _outline(pts: Array, w: float, col := color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in pts + [pts[0]]:
		out.append(_v(p))
	draw_polyline(out, col, w * _k, true)


func _dot(p: Vector2, r: float, col := color) -> void:
	draw_circle(_v(p), r * _k, col)


func _arc(p: Vector2, r: float, from: float, to: float, w: float, col := color) -> void:
	draw_arc(_v(p), r * _k, from, to, 24, col, w * _k, true)


func _oval(p: Vector2, rx: float, ry: float, rot: float, w: float, col := color) -> void:
	var pts := []
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(p + Vector2(cos(t) * rx, sin(t) * ry).rotated(rot))
	_outline(pts, w, col)


## A bolt from a to b with a pointed head at b.
func _arrow(a: Vector2, b: Vector2, w: float, head: float, col := color) -> void:
	var d := (b - a).normalized()
	var n := d.orthogonal()
	_ln(a, b - d * head * 0.6, w, col)
	_poly([b, b - d * head + n * head * 0.55, b - d * head - n * head * 0.55], col)


## A four-pointed twinkle.
func _sparkle(p: Vector2, r: float, col := Color.WHITE) -> void:
	var s := r * 0.25
	_poly([p + Vector2(0, -r), p + Vector2(s, -s), p + Vector2(r, 0), p + Vector2(s, s),
		p + Vector2(0, r), p + Vector2(-s, s), p + Vector2(-r, 0), p + Vector2(-s, -s)], col)


## A ring of `points` spikes, alternating between radius r1 and r2.
func _star(p: Vector2, points: int, r1: float, r2: float, turn: float, col: Color) -> void:
	var pts := []
	for i in points * 2:
		var a := TAU * i / (points * 2.0) + turn
		pts.append(p + Vector2(cos(a), sin(a)) * (r1 if i % 2 == 0 else r2))
	_poly(pts, col)


# ---------------------------------------------------------------- family pictures

func _bolt() -> void:
	# A crossbow bolt flying up and to the right.
	_arrow(Vector2(-13, 13), Vector2(17, -17), 4.0, 10.0)
	_ln(Vector2(-13, 13), Vector2(-19, 11), 3.0)
	_ln(Vector2(-13, 13), Vector2(-11, 19), 3.0)


func _flame(at: Vector2, s: float) -> void:
	var outer := []
	var inner := []
	for i in 24:
		var t := TAU * i / 24.0
		# A teardrop: round at the bottom, pulled to a point at the top.
		var p := Vector2(sin(t) * (1.0 - 0.55 * max(0.0, -cos(t))), cos(t))
		outer.append(at + Vector2(p.x * 13.0, p.y * 11.0 + 4.0 - max(0.0, -p.y) * 9.0) * s)
		inner.append(at + Vector2(p.x * 6.5, p.y * 6.0 + 8.0 - max(0.0, -p.y) * 4.0) * s)
	_poly(outer)
	_poly(inner, HOT)


func _snowflake() -> void:
	for i in 3:
		var d := Vector2.UP.rotated(PI / 3.0 * i) * 17.0
		_ln(-d, d, 3.5)
		for s in [-1.0, 1.0]:
			var tip: Vector2 = d * s
			var mid: Vector2 = d * s * 0.6
			_ln(mid, mid + (tip - mid).rotated(0.8) * 0.9, 2.5)
			_ln(mid, mid + (tip - mid).rotated(-0.8) * 0.9, 2.5)
	_dot(Vector2.ZERO, 3.5)


func _bone() -> void:
	var a := Vector2(-11, 11)
	var b := Vector2(11, -11)
	_ln(a, b, 7.0)
	var side := (b - a).normalized().orthogonal() * 4.5
	for e: Vector2 in [a, b]:
		_dot(e + side, 5.0)
		_dot(e - side, 5.0)


# ---------------------------------------------------------------- one picture per blessing

func _damage() -> void:
	# Sharpened Shots: a bolt with a big gleaming head.
	_ln(Vector2(-14, 14), Vector2(4, -4), 4.0)
	_poly([Vector2(16, -16), Vector2(-1, -9), Vector2(5, -5), Vector2(9, 1)])
	_ln(Vector2(-14, 14), Vector2(-19, 12), 3.0)
	_ln(Vector2(-14, 14), Vector2(-12, 19), 3.0)
	_sparkle(Vector2(-7, -10), 7.0)


func _speed() -> void:
	# Quick Draw: a bolt racing right, with speed lines behind it.
	_arrow(Vector2(-3, 0), Vector2(18, 0), 4.0, 11.0)
	var trail := Color(color, 0.75)
	_ln(Vector2(-17, -7), Vector2(-5, -7), 2.5, trail)
	_ln(Vector2(-19, 0), Vector2(-7, 0), 2.5, trail)
	_ln(Vector2(-17, 7), Vector2(-5, 7), 2.5, trail)


func _eye() -> void:
	# Keen Eye: an open eye with a gleam.
	var pts := []
	for i in 13:
		var t := i / 12.0
		pts.append(Vector2(lerpf(-17, 17, t), -sin(t * PI) * 10.0))
	for i in range(11, 0, -1):
		var t := i / 12.0
		pts.append(Vector2(lerpf(-17, 17, t), sin(t * PI) * 10.0))
	_poly(pts)
	_dot(Vector2.ZERO, 7.0, DARK)
	_dot(Vector2.ZERO, 3.0, color.darkened(0.2))
	_dot(Vector2(2.5, -2.5), 2.0, Color.WHITE)
	_ln(Vector2(0, -13), Vector2(0, -18), 2.5)
	_ln(Vector2(0, 13), Vector2(0, 18), 2.5)


func _twin() -> void:
	# Twin Shots: two bolts side by side.
	for x in [-7.0, 7.0]:
		_arrow(Vector2(x, 15), Vector2(x, -17), 3.5, 9.0)
		_ln(Vector2(x, 15), Vector2(x - 3.5, 18.5), 2.5)
		_ln(Vector2(x, 15), Vector2(x + 3.5, 18.5), 2.5)


func _u_turn() -> void:
	# Eyes in the Back: an arrow that turns round.
	_arc(Vector2(0, -3), 9.0, PI, TAU, 4.0)
	_ln(Vector2(9, -3), Vector2(9, 15), 4.0)
	_arrow(Vector2(-9, -3), Vector2(-9, 17), 4.0, 10.0)


func _pierce() -> void:
	# Piercing Shot: a bolt straight through a target.
	_arc(Vector2.ZERO, 10.0, 0.0, TAU, 3.0)
	_dot(Vector2.ZERO, 3.5)
	_arrow(Vector2(-17, 11), Vector2(18, -11), 3.5, 10.0, HOT)


func _fan() -> void:
	# Fan of Shots: three bolts spreading out.
	for tip: Vector2 in [Vector2(-15, -10), Vector2(0, -18), Vector2(15, -10)]:
		_arrow(Vector2(0, 15), tip, 3.0, 8.0)


func _kindling() -> void:
	# Kindling: crossed logs with a fire on top.
	var wood := color.darkened(0.45)
	_ln(Vector2(-15, 15), Vector2(10, 5), 6.0, wood)
	_ln(Vector2(15, 15), Vector2(-10, 5), 6.0, wood)
	_dot(Vector2(-15, 15), 3.0, HOT.darkened(0.2))
	_dot(Vector2(15, 15), 3.0, HOT.darkened(0.2))
	_flame(Vector2(0, -5), 0.65)


func _pyre() -> void:
	# Pyre: an explosion.
	_star(Vector2.ZERO, 8, 19.0, 9.0, 0.2, color)
	_star(Vector2.ZERO, 8, 10.0, 5.0, 0.6, HOT)


func _icicles() -> void:
	# Frostbite: icicles hanging from a ledge.
	_ln(Vector2(-16, -12), Vector2(16, -12), 6.0)
	_poly([Vector2(-15, -10), Vector2(-6, -10), Vector2(-10.5, 6)])
	_poly([Vector2(-5, -10), Vector2(5, -10), Vector2(0, 17)])
	_poly([Vector2(6, -10), Vector2(15, -10), Vector2(10.5, 2)])
	_dot(Vector2(10.5, 8), 1.8)


func _ice_block() -> void:
	# Deep Freeze: a cracked block of ice.
	var hex := []
	for i in 6:
		var a := -PI / 2.0 + i * PI / 3.0
		hex.append(Vector2(cos(a), sin(a)) * 16.0)
	_poly(hex, Color(color, 0.4))
	_outline(hex, 3.0)
	var crack := Color(1, 1, 1, 0.9)
	_ln(Vector2(-2, -15), Vector2(2, -5), 2.0, crack)
	_ln(Vector2(2, -5), Vector2(-3, 2), 2.0, crack)
	_ln(Vector2(-3, 2), Vector2(3, 9), 2.0, crack)
	_ln(Vector2(3, 9), Vector2(1, 15), 2.0, crack)
	_ln(Vector2(2, -5), Vector2(10, -2), 2.0, crack)
	_ln(Vector2(-3, 2), Vector2(-11, 5), 2.0, crack)


func _heart() -> void:
	# Vitality: a red heart with a plus.
	var pts := []
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(Vector2(x, y) * 0.95 + Vector2(0, -2))
	_poly(pts, Color(0.95, 0.3, 0.35))
	_ln(Vector2(-6, 0), Vector2(6, 0), 3.5, Color.WHITE)
	_ln(Vector2(0, -6), Vector2(0, 6), 3.5, Color.WHITE)


func _boot() -> void:
	# Swift Boots: a boot with a little wing.
	_poly([Vector2(-6, -15), Vector2(5, -15), Vector2(5, 2), Vector2(16, 6), Vector2(17, 13), Vector2(-6, 13)])
	_ln(Vector2(-7, 14), Vector2(17, 14), 3.0, color.darkened(0.45))
	_ln(Vector2(-6, -11), Vector2(5, -11), 2.0, color.darkened(0.35))
	var wing := Color(1, 1, 1, 0.9)
	_ln(Vector2(-9, -12), Vector2(-18, -16), 2.5, wing)
	_ln(Vector2(-9, -6), Vector2(-19, -7), 2.5, wing)
	_ln(Vector2(-9, 0), Vector2(-17, 2), 2.5, wing)


func _magnet() -> void:
	# Treasure Magnet: a horseshoe magnet.
	_arc(Vector2(0, 2), 10.0, 0.0, PI, 7.0)
	_ln(Vector2(-10, 2), Vector2(-10, -11), 7.0)
	_ln(Vector2(10, 2), Vector2(10, -11), 7.0)
	_ln(Vector2(-10, -11), Vector2(-10, -17), 7.0, Color.WHITE)
	_ln(Vector2(10, -11), Vector2(10, -17), 7.0, Color.WHITE)


func _coins() -> void:
	# Golden Touch: a pile of shining coins.
	var gold := Color(1.0, 0.8, 0.3)
	_dot(Vector2(-5, 5), 11.0, gold.darkened(0.3))
	_dot(Vector2(4, -3), 11.0, gold)
	_arc(Vector2(4, -3), 7.5, 0.0, TAU, 2.0, gold.darkened(0.35))
	_ln(Vector2(4, -7), Vector2(4, 1), 2.5, gold.darkened(0.35))
	_sparkle(Vector2(13, -13), 6.0)


func _scythe() -> void:
	# Bone Harvest: a scythe.
	_ln(Vector2(-11, 17), Vector2(8, -14), 3.5, color.darkened(0.35))
	_poly([Vector2(9, -14), Vector2(2, -19), Vector2(-6, -19), Vector2(-13, -15), Vector2(-17, -8), Vector2(-18, 1),
		Vector2(-12, -5), Vector2(-7, -9), Vector2(0, -10), Vector2(6, -8)])


func _shield() -> void:
	# Bone Ward: a shield.
	var pts := [Vector2(-14, -13), Vector2(0, -17), Vector2(14, -13), Vector2(14, 0), Vector2(8, 10),
		Vector2(0, 17), Vector2(-8, 10), Vector2(-14, 0)]
	_poly(pts)
	var inner := pts.map(func(p: Vector2): return p * 0.6 + Vector2(0, 0.5))
	_outline(inner, 2.0, DARK)


func _chain() -> void:
	# Long Links: three chain links.
	_oval(Vector2(-10, 10), 7.5, 4.5, -PI / 4.0, 3.5)
	_oval(Vector2(0, 0), 7.5, 2.5, PI / 4.0, 3.5)
	_oval(Vector2(10, -10), 7.5, 4.5, -PI / 4.0, 3.5)


func _chain_step() -> void:
	# Chain Step (round-2 fix 5): a dash streak ending in two chain links.
	for k in 3:
		var y := -2.0 + k * 7.0
		_ln(Vector2(-19, y + 6), Vector2(-5, y - 2), 2.5, Color(1, 1, 1, 0.75 - 0.2 * k))
	_oval(Vector2(2, -2), 7.0, 4.0, -PI / 4.0, 3.5)
	_oval(Vector2(11, -11), 7.0, 2.5, PI / 4.0, 3.5)


func _hot_links() -> void:
	# Hot Links (round-2 fix 5): an ember chain link and the dash arrow coming round again.
	_oval(Vector2(-6, 6), 8.0, 4.5, -PI / 4.0, 3.5, ChainSpine.EMBER)
	_arc(Vector2(4, -4), 12.0, -PI * 0.95, PI * 0.35, 3.5, Color.WHITE)
	var tip := Vector2(4, -4) + Vector2(cos(PI * 0.35), sin(PI * 0.35)) * 12.0
	_poly([tip + Vector2(5, -3), tip + Vector2(-4, -5), tip + Vector2(-1, 5)], Color.WHITE)


func _spine() -> void:
	# Marrow: a stack of vertebrae.
	for y in [-12.0, 0.0, 12.0]:
		_ln(Vector2(-6, y), Vector2(6, y), 7.0)
		_dot(Vector2(-6, y), 3.5)
		_dot(Vector2(6, y), 3.5)
		_ln(Vector2(-7, y), Vector2(-14, y - 3), 3.0)
		_ln(Vector2(7, y), Vector2(14, y - 3), 3.0)
		_dot(Vector2(0, y), 2.0, DARK)


func _shards() -> void:
	# Shatter: ice and fire shards bursting outwards.
	for i in 6:
		var d := Vector2.UP.rotated(TAU * i / 6.0 + 0.3)
		var n := d.orthogonal()
		var col := color if i % 2 == 0 else Color(1.0, 0.52, 0.2)
		_poly([d * 19.0, d * 6.0 + n * 3.5, d * 6.0 - n * 3.5], col)
	_dot(Vector2.ZERO, 4.0, Color.WHITE)


func _shard_ring() -> void:
	# Bone Storm: a ring of bone shards flying out.
	for i in 8:
		var d := Vector2.UP.rotated(TAU * i / 8.0)
		var n := d.orthogonal()
		_poly([d * 19.0, d * 12.0 + n * 3.0, d * 6.0, d * 12.0 - n * 3.0], color if i % 2 == 0 else Color(0.88, 0.92, 0.72))
	_dot(Vector2.ZERO, 3.5, HOT)


func _skull() -> void:
	# Ossuary: a skull.
	_dot(Vector2(0, -4), 13.0)
	_poly([Vector2(-8, 3), Vector2(8, 3), Vector2(7, 14), Vector2(-7, 14)])
	_dot(Vector2(-5, -3), 4.0, DARK)
	_dot(Vector2(5, -3), 4.0, DARK)
	_poly([Vector2(0, 2), Vector2(-2.5, 6), Vector2(2.5, 6)], DARK)
	for x in [-3.5, 0.0, 3.5]:
		_ln(Vector2(x, 9), Vector2(x, 14), 1.5, DARK)


# ---------------------------------------------------------------- version 307 cards

func _frozen_skull() -> void:
	# Frostbite: a skull shut in a block of ice.
	var hex := []
	for i in 6:
		var a := -PI / 2.0 + i * PI / 3.0
		hex.append(Vector2(cos(a), sin(a)) * 18.0)
	_poly(hex, Color(color, 0.3))
	_dot(Vector2(0, -3), 8.5, Color(0.93, 0.95, 0.88))
	_poly([Vector2(-5, 2), Vector2(5, 2), Vector2(4.5, 9), Vector2(-4.5, 9)], Color(0.93, 0.95, 0.88))
	_dot(Vector2(-3.2, -3), 2.6, DARK)
	_dot(Vector2(3.2, -3), 2.6, DARK)
	_outline(hex, 3.0)
	_ln(Vector2(-12, -9), Vector2(-7, -14), 2.0, Color(1, 1, 1, 0.85))


func _bounce() -> void:
	# Bouncing Shots: a bolt that hits the wall and flies back out.
	_ln(Vector2(15, -18), Vector2(15, 18), 5.0, STEEL)
	_ln(Vector2(-17, 13), Vector2(11, 0), 3.0, Color(color, 0.75))
	_arrow(Vector2(11, 0), Vector2(-14, -14), 3.5, 8.0)
	_sparkle(Vector2(12, 0), 5.0, HOT)


func _spark() -> void:
	# Static Shots: lightning jumping between two skeleton heads.
	_dot(Vector2(-12, 11), 6.0, Color(0.88, 0.92, 0.72))
	_dot(Vector2(12, -11), 6.0, Color(0.88, 0.92, 0.72))
	for p in [Vector2(-14, 10), Vector2(-10, 10), Vector2(10, -12), Vector2(14, -12)]:
		_dot(p, 1.4, DARK)
	var zig := [Vector2(-8, 6), Vector2(-1, 2), Vector2(-4, -2), Vector2(4, -4), Vector2(1, -8), Vector2(8, -8)]
	for i in zig.size() - 1:
		_ln(zig[i], zig[i + 1], 4.5, Color(color, 0.6))
		_ln(zig[i], zig[i + 1], 2.0, Color.WHITE)


func _spinning_bones() -> void:
	# Spinning Bones: two bone blades on a circle round the hero.
	_arc(Vector2.ZERO, 15.0, 0.0, TAU, 2.0, Color(color, 0.45))
	_dot(Vector2.ZERO, 4.5, STEEL)
	for t in [0.6, 0.6 + PI]:
		var at := Vector2(cos(t), sin(t)) * 15.0
		var d := Vector2(-sin(t), cos(t))
		var n := d.orthogonal()
		_poly([at + d * 9.0, at + n * 3.5, at - d * 7.0, at - n * 3.5], Color(0.97, 0.94, 0.84))


func _blaze_dash() -> void:
	# Blazing Dash: a dash streak with flames left along it.
	for y in [-6.0, 0.0, 6.0]:
		_ln(Vector2(-18, y + 6), Vector2(4, y - 6), 2.0, Color(STEEL, 0.6))
	_arrow(Vector2(-6, 6), Vector2(17, -10), 3.5, 8.0, STEEL)
	_flame(Vector2(-12, 10), 0.55)
	_flame(Vector2(0, 4), 0.45)


func _phantom_dash() -> void:
	# Phantom Dash: a violet dash cutting through a skeleton.
	_dot(Vector2(4, -4), 9.0, Color(0.88, 0.92, 0.72))
	_dot(Vector2(1, -5), 2.5, DARK)
	_dot(Vector2(7, -5), 2.5, DARK)
	_poly([Vector2(-1, 2), Vector2(9, 2), Vector2(8, 8), Vector2(0, 8)], Color(0.88, 0.92, 0.72))
	_ln(Vector2(-18, 16), Vector2(18, -16), 5.0, Color(ARCANE, 0.55))
	_arrow(Vector2(-18, 16), Vector2(18, -16), 2.5, 7.0, Color.WHITE)


func _cold_snap() -> void:
	# Cold Snap: a burst of ice spikes from a star.
	for i in 8:
		var d := Vector2.UP.rotated(TAU * i / 8.0)
		var n := d.orthogonal()
		var r := 19.0 if i % 2 == 0 else 13.0
		_poly([d * r, d * 5.0 + n * 3.0, d * 5.0 - n * 3.0], color if i % 2 == 0 else Color(color, 0.6))
	_star(Vector2.ZERO, 6, 6.0, 3.0, 0.0, Color.WHITE)


# ---------------------------------------------------------------- version 308 pairs and epics

func _zig(pts: Array) -> void:
	for i in pts.size() - 1:
		_ln(pts[i], pts[i + 1], 4.5, Color(0.45, 0.75, 1.0, 0.75))
		_ln(pts[i], pts[i + 1], 2.0, Color.WHITE)


func _thunder_bones() -> void:
	# Thunder Bones: a bone blade on its circle, throwing a bolt of lightning.
	_arc(Vector2.ZERO, 14.0, 0.0, TAU, 2.0, Color(color, 0.4))
	var t := 2.4
	var at := Vector2(cos(t), sin(t)) * 14.0
	var d := Vector2(-sin(t), cos(t))
	var n := d.orthogonal()
	_poly([at + d * 9.0, at + n * 3.5, at - d * 7.0, at - n * 3.5], Color(0.97, 0.94, 0.84))
	_zig([at, Vector2(-3, -2), Vector2(2, 2), Vector2(6, -6), Vector2(11, -2), Vector2(17, -12)])


func _frost_ghost() -> void:
	# Frost Ghost: a violet dash through a skeleton shut in ice.
	var hex := []
	for i in 6:
		var a := -PI / 2.0 + i * PI / 3.0
		hex.append(Vector2(4, -3) + Vector2(cos(a), sin(a)) * 12.0)
	_poly(hex, Color(0.62, 0.92, 1.0, 0.4))
	_dot(Vector2(4, -5), 6.5, Color(0.93, 0.95, 0.88))
	_dot(Vector2(1.6, -5.5), 1.8, DARK)
	_dot(Vector2(6.4, -5.5), 1.8, DARK)
	_outline(hex, 2.5, Color(0.62, 0.92, 1.0))
	_ln(Vector2(-18, 16), Vector2(18, -16), 5.0, Color(ARCANE, 0.55))
	_arrow(Vector2(-18, 16), Vector2(18, -16), 2.5, 7.0, Color.WHITE)


func _storm_bounce() -> void:
	# Storm Bounce: a shot bouncing off a wall, lightning leaping from the bounce.
	_ln(Vector2(15, -18), Vector2(15, 18), 5.0, STEEL)
	_ln(Vector2(-17, 15), Vector2(11, 4), 3.0, Color(color, 0.75))
	_arrow(Vector2(11, 4), Vector2(-12, -6), 3.0, 7.0)
	_zig([Vector2(11, 2), Vector2(6, -6), Vector2(10, -10), Vector2(3, -17)])
	_sparkle(Vector2(12, 3), 5.0, Color.WHITE)


func _returning_knives() -> void:
	# Shadow Quiver: knives flying out in a ring, then back in to the middle.
	_arc(Vector2.ZERO, 15.0, 0.0, TAU, 2.0, Color(ARCANE, 0.6))
	for i in 6:
		var d := Vector2.UP.rotated(TAU * i / 6.0 + PI / 6.0)
		_arrow(d * 17.0, d * 7.0, 2.5, 6.0, Color.WHITE if i % 2 == 0 else color)
	_dot(Vector2.ZERO, 3.5, ARCANE)


func _double_quake() -> void:
	# Aftershock: two shockwaves, the second one bigger.
	_arc(Vector2(0, 8), 7.0, PI, TAU, 3.0, Color.WHITE)
	_arc(Vector2(0, 8), 12.0, PI + 0.1, TAU - 0.1, 2.5, Color(color, 0.7))
	_arc(Vector2(0, 8), 18.0, PI + 0.12, TAU - 0.12, 3.5)
	_ln(Vector2(-19, 9), Vector2(19, 9), 3.0)
	_ln(Vector2(0, 9), Vector2(3, 13), 2.5)
	_ln(Vector2(3, 13), Vector2(-1, 17), 2.5)


func _vortex() -> void:
	# Endless Whirl: a spiral with skeleton heads drawn into it.
	_spiral()
	for t in [0.4, 2.5, 4.6]:
		var d := Vector2(cos(t), sin(t))
		_dot(d * 17.0, 3.0, Color(0.88, 0.92, 0.72))
		_arrow(d * 13.5, d * 8.0, 2.0, 4.0, Color.WHITE)


func _meteor_crater() -> void:
	# Meteor Storm: a meteor coming down on a burning crater (its rim gold, as in the game).
	_oval(Vector2(-3, 11), 14.0, 5.5, 0.0, 3.0, Color(1.0, 0.8, 0.3))
	_flame(Vector2(-7, 6), 0.5)
	_flame(Vector2(2, 7), 0.42)
	var at := Vector2(9, -9)
	var r := 6.0
	var d := Vector2(-1, 1).normalized()
	var n := d.orthogonal()
	_poly([at + n * r, at - n * r, at - d * r * 2.8], Color(EMBER, 0.75))
	_dot(at, r, EMBER)
	_dot(at - Vector2(r, r) * 0.25, r * 0.45, HOT)


# ---------------------------------------------------------------- hero blessings

const STEEL := Color(0.86, 0.9, 0.96)
const ARCANE := Color(0.8, 0.5, 1.0)
const BLOOD := Color(0.88, 0.14, 0.18)
const EMBER := Color(1.0, 0.55, 0.2)


func _shadow_step() -> void:
	# Shadow Step: the Rogue dashing on, the violet shadow left behind throwing a knife.
	var shade := Color(0.55, 0.36, 1.0, 0.85)
	_dot(Vector2(-9, -9), 5.0, shade)
	_poly([Vector2(-15, 15), Vector2(-14, -2), Vector2(-9, -5), Vector2(-4, -2), Vector2(-3, 15)], shade)
	_arrow(Vector2(-6, 3), Vector2(4, -13), 2.5, 6.0, Color.WHITE)
	for y in [-2.0, 4.0, 10.0]:
		_ln(Vector2(-1, y), Vector2(5, y), 2.0, Color(color, 0.6))
	_dot(Vector2(11, -6), 5.0, STEEL)
	_poly([Vector2(6, 15), Vector2(7, -1), Vector2(11, -3), Vector2(15, -1), Vector2(17, 15)], STEEL)


func _ricochet() -> void:
	# Ricochet: a knife glancing off one skeleton on to the next.
	_ln(Vector2(-18, 14), Vector2(-3, -4), 3.0, Color(color, 0.8))
	_arrow(Vector2(-3, -4), Vector2(17, 9), 3.0, 8.0, STEEL)
	_sparkle(Vector2(-3, -6), 6.0, HOT)
	_dot(Vector2(-3, -14), 4.5, Color(0.88, 0.92, 0.72))
	_dot(Vector2(-4.5, -14.5), 1.2, DARK)
	_dot(Vector2(-1.5, -14.5), 1.2, DARK)


func _rings() -> void:
	# Shadow Quiver: rings of shots spreading out.
	for r in [6.0, 11.0, 16.0]:
		_arc(Vector2.ZERO, r, 0.0, TAU, 2.5, ARCANE if r == 11.0 else color)
	for i in 6:
		var d := Vector2.UP.rotated(TAU * i / 6.0)
		_dot(d * 16.0, 2.5, Color.WHITE)
	_dot(Vector2.ZERO, 3.0, Color.WHITE)


func _riposte() -> void:
	# Riposte: a shot clanging off the shield, sent flying back.
	_poly([Vector2(-17, -13), Vector2(-5, -15), Vector2(-5, 3), Vector2(-11, 14), Vector2(-17, 3)])
	_ln(Vector2(-11, -12), Vector2(-11, 10), 2.5, DARK)
	_dot(Vector2(17, 9), 3.5, ShotLook.DANGER)
	_ln(Vector2(14, 7), Vector2(-3, 1), 1.5, Color(ShotLook.DANGER, 0.6))
	_arc(Vector2(-3, -3), 14.0, -PI * 0.5, 0.0, 3.5, HOT)
	_arrow(Vector2(9, -5), Vector2(18, -16), 3.5, 7.0, HOT)
	_sparkle(Vector2(-4, 0), 5.0, Color.WHITE)


func _cutting_wind() -> void:
	# Cutting Wind: a sword with its swing flying on as waves.
	_poly([Vector2(-13, 16), Vector2(-15, 13), Vector2(-3, 1), Vector2(-1, 3)], STEEL)
	_ln(Vector2(-16, 9), Vector2(-8, 17), 3.0)
	_ln(Vector2(-14, 15), Vector2(-18, 19), 3.0, color.darkened(0.35))
	for r in [9.0, 15.0, 21.0]:
		_arc(Vector2(-6, 8), r, -PI * 0.5 - 0.15, 0.15, 4.0 - r * 0.12, Color(1, 1, 1, 1.0 - r * 0.025) if r < 12.0 else color)


func _sword() -> void:
	# Glass Edge: a sword with a sweeping arc.
	_arc(Vector2(0, 3), 17.0, PI + 0.35, TAU - 0.35, 3.0, Color(1, 1, 1, 0.75))
	_poly([Vector2(0, -16), Vector2(3, -12), Vector2(3, 5), Vector2(-3, 5), Vector2(-3, -12)], STEEL)
	_ln(Vector2(-8, 6), Vector2(8, 6), 3.5)
	_ln(Vector2(0, 7), Vector2(0, 14), 3.0, color.darkened(0.35))
	_dot(Vector2(0, 15.5), 2.5)


func _quake() -> void:
	# Aftershock: shockwaves over a cracked floor.
	_arc(Vector2(0, 8), 8.0, PI, TAU, 3.0, Color.WHITE)
	_arc(Vector2(0, 8), 15.0, PI + 0.15, TAU - 0.15, 3.0)
	_ln(Vector2(-18, 9), Vector2(18, 9), 3.0)
	_ln(Vector2(0, 9), Vector2(3, 13), 2.5)
	_ln(Vector2(3, 13), Vector2(-1, 17), 2.5)
	_ln(Vector2(-9, 9), Vector2(-11, 14), 2.0)
	_ln(Vector2(9, 9), Vector2(12, 13), 2.0)


func _crescent() -> void:
	# A Blood Moon blessing: a red crescent moon.
	draw_circle(_v(Vector2.ZERO), 13.0 * _k, color)
	draw_circle(_v(Vector2(6, -5)), 11.0 * _k, color.darkened(0.82))
	_dot(Vector2(-6, 4), 2.0, Color(1, 1, 1, 0.6))


## Version 246, Frostfall's blessings.
func _brazier() -> void:
	# Hearthkeeper: a fire bowl on three legs, a warm ring under it.
	_arc(Vector2(0, 14), 15.0, PI * 0.08, PI * 0.92, 2.5, Color(1.0, 0.55, 0.2, 0.8))
	_ln(Vector2(-7, 2), Vector2(-10, 15), 2.5, Color(0.6, 0.58, 0.6))
	_ln(Vector2(7, 2), Vector2(10, 15), 2.5, Color(0.6, 0.58, 0.6))
	_ln(Vector2(0, 3), Vector2(0, 15), 2.5, Color(0.6, 0.58, 0.6))
	_poly([Vector2(-14, -3), Vector2(14, -3), Vector2(9, 5), Vector2(-9, 5)], Color(0.45, 0.43, 0.45))
	var ring := color
	color = Color(1.0, 0.5, 0.15)   # (a real fire, not the family's green)
	_flame(Vector2(0, -12), 0.75)
	color = ring


func _mitten() -> void:
	# Thick Furs: a woolly mitten with a white fur cuff.
	var pts := []
	for i in 16:
		var t := PI * i / 15.0
		pts.append(Vector2(-cos(t) * 10.0 + 2.0, -sin(t) * 12.0 - 4.0))
	pts.append(Vector2(12, 8))
	pts.append(Vector2(-8, 8))
	_poly(pts, Color(0.85, 0.22, 0.25))
	_poly([Vector2(-8, 2), Vector2(-15, -6), Vector2(-12, -10), Vector2(-6, -4)], Color(0.85, 0.22, 0.25))
	for x in [-4.0, 2.0, 8.0]:
		_ln(Vector2(x - 2.0, -6), Vector2(x + 2.0, -2), 1.5, Color(1, 1, 1, 0.55))
	_poly([Vector2(-10, 7), Vector2(14, 7), Vector2(14, 16), Vector2(-10, 16)], Color(0.95, 0.96, 1.0))


func _gift() -> void:
	# Gift Hunter: a present, gold ribbon and bow.
	var gold := Color(1.0, 0.8, 0.3)
	_poly([Vector2(-14, -4), Vector2(14, -4), Vector2(14, 16), Vector2(-14, 16)], Color(0.25, 0.55, 0.95))
	_poly([Vector2(-16, -10), Vector2(16, -10), Vector2(16, -3), Vector2(-16, -3)], Color(0.78, 0.9, 1.0))
	_poly([Vector2(-3, -10), Vector2(3, -10), Vector2(3, 16), Vector2(-3, 16)], gold)
	_oval(Vector2(-6, -14), 6.0, 3.5, -0.4, 3.0, gold)
	_oval(Vector2(6, -14), 6.0, 3.5, 0.4, 3.0, gold)
	_dot(Vector2(0, -12), 3.0, gold)


func _dance_dragon() -> void:
	# Lead the Dance: the paper dragon winding along on its poles.
	var pole := Color(0.5, 0.3, 0.16)
	var red := Color(0.95, 0.24, 0.16)
	var gold := Color(1.0, 0.82, 0.36)
	var back := []
	for i in 13:
		back.append(Vector2(-19.0 + i * 2.5, -3.0 + 5.5 * sin(i * 0.72)))
	for i: int in [1, 6, 10]:
		_ln(back[i], back[i] + Vector2(-1.5, 17), 2.2, pole)
	for i in 12:
		_ln(back[i], back[i + 1], 9.0, red)
	for i in 6:
		_dot(back[i * 2 + 1], 2.4, gold)
	var h := Vector2(13, -6)
	for a in 5:   # its mane
		_poly([h + Vector2(-1, -6).rotated(-a * 0.55), h + Vector2(-13, -3).rotated(0.5 - a * 0.42), h + Vector2(-1, 6).rotated(-a * 0.2)], gold)
	_dot(h, 7.0, red)
	_poly([h + Vector2(2, -4), h + Vector2(10, -2), h + Vector2(10, 1), h + Vector2(3, 2)], red)
	_poly([h + Vector2(2, 4), h + Vector2(9, 5), h + Vector2(3, 7)], gold)
	_dot(h + Vector2(2, -4), 2.6, Color.WHITE)
	_dot(h + Vector2(2.8, -4), 1.3, Color(0.1, 0.03, 0.05))


func _crackers() -> void:
	# Long Fuse: a string of firecrackers, its long fuse burning.
	var red := Color(0.92, 0.2, 0.16)
	var gold := Color(1.0, 0.82, 0.36)
	_ln(Vector2(-6, -8), Vector2(-6, 19), 2.0, Color(0.75, 0.6, 0.4))
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var p := Vector2(-6, -4 + i * 9)
			var q := p + Vector2(side * 10, 5)
			_ln(p, q, 6.0, red)
			_ln(p.lerp(q, 0.78), q, 6.4, gold)
	var was := Vector2(-6, -8)
	for i in range(1, 9):   # the fuse, curling up to its spark
		var t := i / 8.0
		var at := Vector2(-6 + t * 18, -8 - 9.0 * sin(t * 2.6))
		_ln(was, at, 2.0, Color(0.85, 0.7, 0.5))
		was = at
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0) * (8.0 if i % 2 == 0 else 5.0)
		_ln(was, was + d, 2.0, gold)
	_dot(was, 3.0, Color.WHITE)


func _rockets() -> void:
	# New Year's Fire: three rockets climbing, a flower of sparks over them.
	var cols := [Color(0.95, 0.26, 0.2), Color(1.0, 0.8, 0.32), Color(0.35, 0.9, 0.7)]
	for i in 10:
		var d := Vector2.from_angle(TAU * i / 10.0)
		_ln(Vector2(0, -11) + d * 4.0, Vector2(0, -11) + d * (10.0 if i % 2 == 0 else 7.0), 2.0, cols[i % 3])
	for i in 3:
		var x := (i - 1) * 12.0
		var y := 6.0 + absf(i - 1) * 3.0
		var tilt := (i - 1) * 0.35
		var at := func(p: Vector2) -> Vector2: return Vector2(x, y) + p.rotated(tilt)
		_ln(at.call(Vector2(0, 2)), at.call(Vector2(0, 13)), 1.8, Color(0.75, 0.6, 0.4))
		_ln(at.call(Vector2(0, -5)), at.call(Vector2(0, 5)), 7.0, cols[i])
		_poly([at.call(Vector2(-5, -5)), at.call(Vector2(5, -5)), at.call(Vector2(0, -12))], cols[i].lightened(0.35))


func _ice_heart() -> void:
	# Winter's Heart: a heart of ice with a snowflake in it.
	var pts := []
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(Vector2(x, y) * 0.95 + Vector2(0, -2))
	_poly(pts, Color(0.45, 0.78, 1.0))
	for i in 3:
		var d := Vector2.UP.rotated(PI / 3.0 * i) * 7.5
		_ln(-d + Vector2(0, -1), d + Vector2(0, -1), 2.0, Color.WHITE)
	_sparkle(Vector2(-8, -9), 3.5)


func _shard() -> void:
	# Shard Hunter: a Moon Shard.
	EventArt.draw_shard(self, _v(Vector2.ZERO), 30.0 * _k)


func _blood_drop() -> void:
	# Last Stand and Blood Pact: a drop of blood.
	var pts := []
	for i in 24:
		var t := TAU * i / 24.0
		var p := Vector2(sin(t) * (1.0 - 0.55 * max(0.0, -cos(t))), cos(t))
		pts.append(Vector2(p.x * 12.0, p.y * 10.0 + 5.0 - max(0.0, -p.y) * 9.0))
	_poly(pts, BLOOD)
	_dot(Vector2(-4, 6), 2.5, Color(1, 1, 1, 0.8))


func _thunder_catch() -> void:
	# Thunder Catch: an axe slammed into the floor, rings shaking out of it.
	_arc(Vector2(0, 10), 9.0, PI, TAU, 2.5, Color.WHITE)
	_arc(Vector2(0, 10), 16.0, PI + 0.12, TAU - 0.12, 2.5)
	_ln(Vector2(-19, 11), Vector2(19, 11), 3.0)
	_ln(Vector2(4, 9), Vector2(-6, -16), 4.0, color.darkened(0.4))
	_poly([Vector2(2, 5), Vector2(11, 3), Vector2(15, 9), Vector2(10, 11), Vector2(3, 10)], STEEL)
	_ln(Vector2(11, 3), Vector2(15, 9), 2.0, Color.WHITE)


func _buzzsaw() -> void:
	# Buzzsaw: an axe spun into a blur of a blade, hanging on the spot.
	_star(Vector2.ZERO, 10, 17.0, 12.0, 0.15, STEEL)
	_dot(Vector2.ZERO, 10.0, color.darkened(0.55))
	_dot(Vector2.ZERO, 4.0, color)
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		_arc(Vector2.ZERO, 21.0, a, a + 0.9, 2.5, Color(1, 1, 1, 0.7))


func _spiral() -> void:
	# Endless Whirl: a spinning spiral.
	var pts := PackedVector2Array()
	for i in 41:
		var a := i * 0.36
		pts.append(_v(Vector2(cos(a), sin(a)) * (2.0 + i * 0.4)))
	draw_polyline(pts, color, 3.5 * _k, true)
	var end := Vector2(cos(40 * 0.36), sin(40 * 0.36)) * 18.0
	_dot(end, 3.0, Color.WHITE)


func _burning_ground() -> void:
	# Burning Ground: a pool of fire with a gold rim, flames standing in it (round-6 fix 3: the
	# patch in the game burns ember-gold now, violet over fire read as the danger pink).
	_oval(Vector2(0, 9), 18.0, 7.0, 0.0, 3.0, Color(1.0, 0.8, 0.3))
	_flame(Vector2(-8, -1), 0.7)
	_flame(Vector2(6, -5), 0.95)
	_flame(Vector2(11, 5), 0.5)
	_dot(Vector2(-15, -14), 4.0, ARCANE)
	_dot(Vector2(-16, -15), 1.4, Color.WHITE)


func _frost_orbit() -> void:
	# Frost Orbit: ice orbs circling the Mage's own orb.
	_oval(Vector2.ZERO, 18.0, 9.0, -0.25, 2.0, Color(color, 0.55))
	_dot(Vector2.ZERO, 6.5, ARCANE)
	_dot(Vector2(-2, -2), 2.0, Color.WHITE)
	for t in [0.3, 2.4, 4.4]:
		var p := Vector2(cos(t) * 18.0, sin(t) * 9.0).rotated(-0.25)
		_dot(p, 4.5, color)
		_dot(p + Vector2(-1.2, -1.2), 1.5, Color.WHITE)


func _meteor_storm() -> void:
	# Meteor Storm: falling meteors with fiery tails.
	for m in [[Vector2(7, -7), 7.0], [Vector2(-9, -12), 3.5], [Vector2(13, 7), 3.5]]:
		var at: Vector2 = m[0]
		var r: float = m[1]
		var d := Vector2(-1, 1).normalized()
		var n := d.orthogonal()
		_poly([at + n * r, at - n * r, at + d * r * 3.2], Color(EMBER, 0.75))
		_dot(at, r, EMBER)
		_dot(at - Vector2(r, r) * 0.25, r * 0.45, HOT)


func _wildfire() -> void:
	# Wildfire: one flame catching another.
	_flame(Vector2(-6, 2), 0.75)
	_flame(Vector2(8, -2), 0.6)
	_ln(Vector2(-1, -8), Vector2(5, -12), 2.0, HOT)


func _glacier() -> void:
	# Glacier: a shield of ice.
	var pts := [Vector2(-14, -13), Vector2(0, -17), Vector2(14, -13), Vector2(14, 0), Vector2(8, 10),
		Vector2(0, 17), Vector2(-8, 10), Vector2(-14, 0)]
	_poly(pts, Color(color, 0.35))
	_outline(pts, 2.5)
	for i in 3:
		var d := Vector2.UP.rotated(PI / 3.0 * i) * 9.0
		_ln(-d, d, 2.5, Color.WHITE)


func _crosshair() -> void:
	# Deadeye: a crosshair locked on.
	_arc(Vector2.ZERO, 13.0, 0.0, TAU, 3.0)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_ln(d * 8.0, d * 19.0, 3.0)
	_dot(Vector2.ZERO, 3.5, Color(1, 0.3, 0.3))


# ---------------------------------------------------------------- Vault blessings

func _siphon() -> void:
	# Soul Siphon: a pale wisp curling down into a heart.
	var pts := []
	for i in 32:
		var t := TAU * i / 32.0
		pts.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * 0.55 + Vector2(3, 7))
	_poly(pts, Color(0.95, 0.3, 0.35))
	var wisp := Color(0.75, 0.95, 1.0, 0.9)
	_arc(Vector2(-6, -8), 8.0, PI * 0.9, PI * 2.2, 3.0, wisp)
	_arc(Vector2(-1, -6), 13.0, PI * 1.05, PI * 1.6, 2.5, Color(wisp, 0.6))
	_dot(Vector2(-13, -12), 3.0, wisp)


func _frozen_ground() -> void:
	# Frozen Ground: ice spikes bursting out of the floor.
	_oval(Vector2(0, 11), 18.0, 5.0, 0.0, 2.5)
	_poly([Vector2(-13, 10), Vector2(-9, -6), Vector2(-5, 10)], Color(color, 0.85))
	_poly([Vector2(-5, 10), Vector2(0, -17), Vector2(5, 10)])
	_poly([Vector2(5, 10), Vector2(10, -4), Vector2(14, 10)], Color(color, 0.85))
	_ln(Vector2(0, -12), Vector2(0, 4), 1.5, Color.WHITE)


func _executioner() -> void:
	# Executioner: a heavy blade over a nearly empty health bar.
	_poly([Vector2(-15, 9), Vector2(15, 9), Vector2(15, 16), Vector2(-15, 16)], DARK)
	_poly([Vector2(-14, 10), Vector2(-6, 10), Vector2(-6, 15), Vector2(-14, 15)], Color(0.9, 0.2, 0.2))
	_ln(Vector2(-15, -2), Vector2(9, -16), 3.5, color.darkened(0.4))
	_poly([Vector2(2, -14), Vector2(13, -20), Vector2(19, -8), Vector2(10, 0)], STEEL)
	_ln(Vector2(13, -20), Vector2(19, -8), 2.0, Color.WHITE)


func _flashfire() -> void:
	# Flashfire: a critical spark lighting a flame.
	_flame(Vector2(4, 4), 0.85)
	_sparkle(Vector2(-11, -11), 9.0, Color(1, 1, 0.8))
	_ln(Vector2(-6, -6), Vector2(-1, -1), 2.0, HOT)


func _splinters() -> void:
	# Bone Splinters: a skull bursting into three shards.
	_dot(Vector2(0, 1), 8.0, Color(0.92, 0.9, 0.82))
	_dot(Vector2(-3, 0), 2.5, DARK)
	_dot(Vector2(3, 0), 2.5, DARK)
	for i in 3:
		var d := Vector2.UP.rotated(TAU * i / 3.0 + 0.5)
		var n := d.orthogonal()
		_poly([d * 20.0, d * 12.0 + n * 3.5, d * 12.0 - n * 3.5], color)


func _overcharge() -> void:
	# Overcharge: a lightning bolt through a chain link.
	_oval(Vector2(-4, 4), 9.0, 6.0, -0.6, 3.0, Color(0.88, 0.92, 0.72))
	_poly([Vector2(4, -19), Vector2(-6, -1), Vector2(1, -1), Vector2(-4, 18), Vector2(10, -4), Vector2(3, -4), Vector2(9, -19)], HOT)


# ---------------------------------------------------------------- doors

func _shrine() -> void:
	# Shrine: two arrows chasing each other round a circle (a reroll).
	for start: float in [-0.95 * PI, 0.05 * PI]:
		var end := start + 0.8 * PI
		_arc(Vector2.ZERO, 13.0, start, end, 3.5)
		var tip := Vector2(cos(end), sin(end)) * 13.0
		var along := Vector2(-sin(end), cos(end))
		var out := tip.normalized()
		_poly([tip + along * 7.0, tip + out * 5.5, tip - out * 5.5])
	_dot(Vector2.ZERO, 3.5, Color.WHITE)


func _lantern() -> void:
	# Dark Room (v242): a lit lantern in the dark.
	var glow := Color(1.0, 0.85, 0.45)
	_dot(Vector2(0, 2), 15.0, Color(1.0, 0.8, 0.4, 0.18))
	_arc(Vector2(0, -13), 5.0, PI, TAU, 2.5, Color(0.75, 0.75, 0.85))
	_poly([Vector2(-8, -9), Vector2(8, -9), Vector2(6, -5), Vector2(-6, -5)], Color(0.5, 0.5, 0.6))
	_poly([Vector2(-7, -5), Vector2(7, -5), Vector2(8, 10), Vector2(-8, 10)], glow)
	_poly([Vector2(-3, 7), Vector2(0, -2), Vector2(3, 7)], Color(1.0, 0.55, 0.2))
	_ln(Vector2(-7.5, -5), Vector2(-8.5, 10), 2.0, Color(0.5, 0.5, 0.6))
	_ln(Vector2(7.5, -5), Vector2(8.5, 10), 2.0, Color(0.5, 0.5, 0.6))
	_poly([Vector2(-10, 10), Vector2(10, 10), Vector2(9, 14), Vector2(-9, 14)], Color(0.5, 0.5, 0.6))


func _spike_row() -> void:
	# Trap Hall (v242): a row of spikes on a red-lit plate.
	_poly([Vector2(-17, 7), Vector2(17, 7), Vector2(17, 13), Vector2(-17, 13)], Color(0.95, 0.3, 0.2))
	for i in 5:
		var x := -14.0 + i * 7.0
		var tall := 17.0 if i % 2 == 0 else 12.0
		_poly([Vector2(x - 3.4, 7), Vector2(x, 7 - tall), Vector2(x + 3.4, 7)], Color(0.88, 0.88, 0.94))
		_ln(Vector2(x, 7 - tall), Vector2(x - 1.2, 3), 1.0, Color(1, 1, 1, 0.7))


func _crown() -> void:
	# Champion's Door: a golden crown.
	var gold := Color(1.0, 0.8, 0.3)
	_poly([Vector2(-16, 10), Vector2(-16, -10), Vector2(-8, -1), Vector2(0, -15), Vector2(8, -1), Vector2(16, -10), Vector2(16, 10)], gold)
	_poly([Vector2(-16, 10), Vector2(16, 10), Vector2(16, 15), Vector2(-16, 15)], gold.darkened(0.25))
	_dot(Vector2(0, 4), 3.0, Color(0.9, 0.2, 0.25))
	_dot(Vector2(-9, 5), 2.0, Color(0.4, 0.7, 1.0))
	_dot(Vector2(9, 5), 2.0, Color(0.4, 0.7, 1.0))


# ---------------------------------------------------------------- version 396: Curses and Daily rules

## A small skull at `at`, `s` times the size of _skull's.
func _mini_skull(at: Vector2, s: float, col := color) -> void:
	_dot(at + Vector2(0, -3) * s, 10.0 * s, col)
	_poly([at + Vector2(-6, 2) * s, at + Vector2(6, 2) * s, at + Vector2(5, 10) * s, at + Vector2(-5, 10) * s], col)
	_dot(at + Vector2(-4, -2.5) * s, 3.0 * s, DARK)
	_dot(at + Vector2(4, -2.5) * s, 3.0 * s, DARK)
	_poly([at + Vector2(0, 2) * s, at + Vector2(-2, 5) * s, at + Vector2(2, 5) * s], DARK)


## A heart round `at`, `s` times the size of _heart's.
func _heart_pts(at: Vector2, s: float) -> Array:
	var pts := []
	for i in 32:
		var t := TAU * i / 32.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(at + Vector2(x, y) * 0.95 * s)
	return pts


func _c_heroic() -> void:
	# Heroic: a skull wearing a gold crown.
	_mini_skull(Vector2(0, 5), 1.25)
	var gold := Color(1.0, 0.8, 0.3)
	_poly([Vector2(-12, -8), Vector2(-13, -19), Vector2(-6, -13), Vector2(0, -21), Vector2(6, -13), Vector2(13, -19), Vector2(12, -8)], gold)
	_dot(Vector2(0, -11), 1.8, BLOOD)


func _c_restless() -> void:
	# Restless Dead: a skull rushing, speed lines behind it.
	_mini_skull(Vector2(6, 0), 1.2)
	for y in [-9.0, 0.0, 9.0]:
		_ln(Vector2(-19, y), Vector2(-9 - absf(y) * 0.3, y), 3.0, HOT)


func _c_gilded() -> void:
	# Gilded Horde: the elites' gold stars, twice.
	# (Two elite stars, one behind the other: the skulls of Heroic and Restless Dead looked the same.)
	var gold := Color(1.0, 0.8, 0.3)
	_star(Vector2(7, -6), 5, 13.0, 5.5, -PI / 2.0, gold.darkened(0.4))
	_star(Vector2(-4, 3), 5, 16.0, 6.5, -PI / 2.0, gold)
	_dot(Vector2(-4, 3), 3.0, Color.WHITE)


func _c_narrow() -> void:
	# Narrow Path: only two cards to choose from.
	# (Two big cards and nothing else: with a third struck out it was too small to read.)
	for q in [[-8.0, -0.22, color.darkened(0.3)], [7.0, 0.18, color]]:
		var pts := []
		for p in [Vector2(-8, -15), Vector2(8, -15), Vector2(8, 15), Vector2(-8, 15)]:
			pts.append(Vector2(q[0], 0) + (p as Vector2).rotated(q[1]))
		_poly(pts, q[2])
		_outline(pts, 1.5, DARK)
	_sparkle(Vector2(7, 0), 6.0, DARK)


func _c_blood() -> void:
	# Blood Price: a drop of blood with the special's bolt in it.
	_blood_drop()
	_poly([Vector2(2, -4), Vector2(-5, 6), Vector2(-1, 6), Vector2(-3, 14), Vector2(5, 3), Vector2(1, 3)], HOT)


func _c_fragile() -> void:
	# Fragile Chain: a chain link snapped in two.
	_arc(Vector2(-7, 5), 8.0, PI * 0.35, PI * 1.65, 4.0)
	_arc(Vector2(7, -5), 8.0, -PI * 0.65, PI * 0.65, 4.0)
	_ln(Vector2(-3, -6), Vector2(1, -2), 2.5, HOT)
	_ln(Vector2(-2, 3), Vector2(3, 6), 2.5, HOT)
	_sparkle(Vector2(0, 0), 5.0)


func _c_famine() -> void:
	# Famine: a heart struck through.
	_outline(_heart_pts(Vector2(0, -1), 0.95), 3.0, color.darkened(0.2))
	_ln(Vector2(-15, 14), Vector2(15, -15), 4.5, BLOOD)


func _c_hourglass() -> void:
	# Hourglass: the sand nearly run out.
	var gold := Color(1.0, 0.8, 0.3)
	_ln(Vector2(-11, -16), Vector2(11, -16), 4.0, gold)
	_ln(Vector2(-11, 16), Vector2(11, 16), 4.0, gold)
	_outline([Vector2(-9, -14), Vector2(9, -14), Vector2(1.5, 0), Vector2(9, 14), Vector2(-9, 14), Vector2(-1.5, 0)], 2.5, Color.WHITE)
	_poly([Vector2(-7, 13), Vector2(7, 13), Vector2(0, 3)], HOT)
	_poly([Vector2(-3, -7), Vector2(3, -7), Vector2(0, -2)], HOT)
	_ln(Vector2(0, -2), Vector2(0, 5), 1.5, HOT)


func _c_gravepact() -> void:
	# Grave Pact: a gravestone and the dash that feeds the chain.
	var stone := Color(0.72, 0.72, 0.8)
	var pts := [Vector2(-3, 16), Vector2(-3, -6)]
	for i in 9:
		var a := PI + PI * i / 8.0
		pts.append(Vector2(6 + cos(a) * 9.0, -6 + sin(a) * 9.0))
	pts.append(Vector2(15, 16))
	_poly(pts, stone)
	_ln(Vector2(6, -6), Vector2(6, 6), 2.5, DARK)
	_ln(Vector2(2, -2), Vector2(10, -2), 2.5, DARK)
	_arrow(Vector2(-19, 6), Vector2(-5, 6), 3.5, 8.0, HOT)
	_ln(Vector2(-19, -2), Vector2(-12, -2), 2.5, HOT)


func _c_twin() -> void:
	# Twin Wardens: two crowned skulls side by side.
	var gold := Color(1.0, 0.8, 0.3)
	for x in [-10.0, 10.0]:
		_mini_skull(Vector2(x, 4), 0.9)
		_poly([Vector2(x - 7, -6), Vector2(x - 8, -14), Vector2(x - 3, -10), Vector2(x, -16), Vector2(x + 3, -10), Vector2(x + 8, -14), Vector2(x + 7, -6)], gold)


func _c_brittle() -> void:
	# Brittle Bones: half a heart, the other half gone, a crack between.
	var pts := _heart_pts(Vector2(0, -1), 1.0)
	var left := []
	for p: Vector2 in pts:
		left.append(Vector2(minf(p.x, 0.0), p.y))
	_poly(left, Color(0.95, 0.3, 0.35))
	_outline(pts, 2.0, color.darkened(0.3))
	_zig([Vector2(0, -9), Vector2(4, -3), Vector2(-3, 3), Vector2(3, 9), Vector2(0, 15)])


func _c_blessed() -> void:
	# Blessed Start: a blessing's light.
	_sparkle(Vector2(-2, 1), 16.0, HOT)
	_sparkle(Vector2(12, -12), 6.0)
	_sparkle(Vector2(-13, -11), 4.5)
	_dot(Vector2(-2, 1), 3.0, Color.WHITE)


func _c_dice() -> void:
	# Loaded Dice: a die showing five.
	var pts := []
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		for i in 4:
			var a: float = atan2(corner.y, corner.x) - PI / 4.0 + PI / 2.0 * i / 3.0
			pts.append(corner * 10.0 + Vector2(cos(a), sin(a)) * 5.0)
	_poly(pts, Color(0.95, 0.95, 1.0))
	for p in [Vector2(-7, -7), Vector2(7, -7), Vector2(0, 0), Vector2(-7, 7), Vector2(7, 7)]:
		_dot(p, 2.6, DARK)


func _c_quick() -> void:
	# Quick Hands: a stopwatch with a bolt across it.
	_arc(Vector2(0, 2), 13.0, 0.0, TAU, 3.0, Color.WHITE)
	_ln(Vector2(0, -15), Vector2(0, -11), 5.0, Color.WHITE)
	_ln(Vector2(-4, -17), Vector2(4, -17), 3.0, Color.WHITE)
	_poly([Vector2(3, -8), Vector2(-6, 4), Vector2(-1, 4), Vector2(-3, 12), Vector2(6, 0), Vector2(1, 0)], HOT)


func _c_hearty() -> void:
	# Hearty: a heart, and a second one for the double.
	_poly(_heart_pts(Vector2(6, -6), 0.55), Color(0.95, 0.3, 0.35).darkened(0.3))
	_poly(_heart_pts(Vector2(-3, 3), 0.85), Color(0.95, 0.3, 0.35))
	_dot(Vector2(-9, -3), 2.5, Color(1, 1, 1, 0.8))


func _c_glass() -> void:
	# Glass Shots: a shot of glass, sharp and cracked.
	var glass := Color(0.7, 0.92, 1.0)
	_poly([Vector2(14, -16), Vector2(4, 4), Vector2(-4, -4)], glass)
	_poly([Vector2(4, 4), Vector2(-4, -4), Vector2(-15, 15)], glass.darkened(0.3))
	_ln(Vector2(14, -16), Vector2(-15, 15), 1.5, Color.WHITE)
	_zig([Vector2(4, -6), Vector2(0, -1), Vector2(4, 1), Vector2(-2, 6)])


func _c_frenzy() -> void:
	# Frenzy: three claw marks.
	for x in [-10.0, 0.0, 10.0]:
		_poly([Vector2(x + 6, -16), Vector2(x + 2.5, 0), Vector2(x - 6, 16), Vector2(x - 2, 0)], BLOOD.lightened(0.15))


func _c_swarm() -> void:
	# Swarm: three skulls crowding in.
	_mini_skull(Vector2(-9, -6), 0.8, color.darkened(0.25))
	_mini_skull(Vector2(9, -6), 0.8, color.darkened(0.25))
	_mini_skull(Vector2(0, 6), 0.95)


func _c_hunt() -> void:
	# Elite Hunt: an elite's crown in the sights.
	var gold := Color(1.0, 0.8, 0.3)
	_poly([Vector2(-8, 5), Vector2(-9, -6), Vector2(-4, -1), Vector2(0, -8), Vector2(4, -1), Vector2(9, -6), Vector2(8, 5)], gold)
	_arc(Vector2(0, 0), 15.0, 0.0, TAU, 2.5, Color.WHITE)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		_ln(d * 12.0, d * 19.0, 2.5, Color.WHITE)


# ---------------------------------------------------------------- version 396: the Daily Crypt's weather

func _w_clear() -> void:
	# Clear Skies: the sun.
	_star(Vector2.ZERO, 10, 19.0, 11.0, 0.0, HOT)
	_dot(Vector2.ZERO, 9.5, Color(1.0, 0.75, 0.25))


func _cloud(at: Vector2, col: Color) -> void:
	_dot(at + Vector2(-8, 2), 7.0, col)
	_dot(at + Vector2(0, -3), 9.0, col)
	_dot(at + Vector2(9, 2), 6.5, col)
	_poly([at + Vector2(-8, 2), at + Vector2(9, 2), at + Vector2(9, 8.5), at + Vector2(-8, 9)], col)


func _w_rain() -> void:
	# Golden Rain: a cloud and gold drops.
	_cloud(Vector2(0, -7), Color(0.82, 0.84, 0.92))
	for x in [-9.0, 0.0, 9.0]:
		_ln(Vector2(x + 2, 5), Vector2(x - 2, 15), 3.0, HOT)


func _w_sand() -> void:
	# Sand Wind: gusts curling across.
	var sand := Color(0.95, 0.76, 0.45)
	_ln(Vector2(-17, -8), Vector2(6, -8), 3.0, sand)
	_arc(Vector2(6, -13), 5.0, -PI / 2.0, PI / 2.0, 3.0, sand)
	_ln(Vector2(-13, 1), Vector2(12, 1), 3.0, sand)
	_arc(Vector2(12, 6), 5.0, -PI / 2.0, PI / 2.0, 3.0, sand)
	_ln(Vector2(-17, 11), Vector2(0, 11), 3.0, sand)
	for p in [Vector2(-6, -15), Vector2(15, -5), Vector2(6, 15), Vector2(-15, 5)]:
		_dot(p, 1.6, sand)


func _w_petals() -> void:
	# Petal Fall: petals tumbling down.
	var pink := Color(1.0, 0.62, 0.74)
	for q in [[Vector2(-9, -9), 0.5], [Vector2(8, -11), -0.7], [Vector2(0, 2), 1.2], [Vector2(-11, 11), -0.3], [Vector2(11, 10), 0.9]]:
		var pts := []
		for i in 12:
			var t := TAU * i / 12.0
			pts.append((q[0] as Vector2) + Vector2(cos(t) * 6.5, sin(t) * 3.4 * (1.0 + 0.5 * cos(t))).rotated(q[1]))
		_poly(pts, pink if (q[1] as float) > 0.0 else pink.lightened(0.3))


func _w_fireflies() -> void:
	# Firefly Night: little lights adrift.
	var lime := Color(0.8, 1.0, 0.4)
	for q in [[Vector2(-10, -8), 4.0], [Vector2(9, -11), 2.8], [Vector2(2, 3), 4.6], [Vector2(-9, 12), 3.0], [Vector2(13, 9), 3.4]]:
		_dot(q[0], (q[1] as float) * 2.1, Color(lime, 0.25))
		_dot(q[0], q[1], lime)
		_dot(q[0], (q[1] as float) * 0.45, Color.WHITE)
