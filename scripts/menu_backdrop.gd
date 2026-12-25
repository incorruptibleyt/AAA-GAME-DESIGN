class_name MenuBackdrop
extends Control
## The lit crypt behind every full-screen menu (version 130), in place of the flat purple
## glow: a stone wall with real bumps (one small picture whose colours hold each stone's
## slope, so lights catch the edges of the blocks), lit by a coloured key light, two
## flickering torches and a soft shaft of light from above, with dust (or embers) drifting
## through it. A screen that shows something (a hero on a pedestal, the Bone Drop chest)
## gets a stone archway behind it and a floor under it, the key light on it and the torches
## on the wall beside the arch; a screen of lists gets the light from above and torches
## just off the sides. Each screen has its own colour of light (gold for rewards, forge
## orange in the Armory, the hero's own colour on the hero screens...).
##
## Cheap on a phone: one picture lookup and four lights a pixel, no 3D, and nothing runs
## while the menu is closed. On Low graphics the lights skip the stones' slopes and the
## shaft of light (set_cheap).

const WALL := preload("res://art/ui/crypt_wall.png")   # (the floor, the back of the archway, and Low graphics' stand-in)
## BUILD 2026-12-20t (Jesse, Dec 23: "Improve anything and everything that looks cheesy"): the
## places' walls and the things on them were drawn in code as flat shapes, next to sculpted
## heroes. Now they are sculpted scenes too (tools/blender/menu_art): each wall a picture that
## repeats (its colour, and its slopes and shine), lit here by the menu's own lights; each
## thing on it a picture of a real object. A place's pictures load when its menu opens.
const PLACES := "res://art/ui/places/"
const WALLS := ["crypt", "forge", "vault", "bones", "library", "planks", "hall", "cave", "gate", "keep"]
## Canvas pixels per repeat of a place's wall.
const PLACE_TILE := [560.0, 600.0, 560.0, 640.0, 600.0, 560.0, 520.0, 680.0, 520.0, 600.0]
## Canvas pixels per repeat of the wall picture (five rows of stones).
const TILE := 300.0

const THEMES := {
	"crypt": {"key": Color(0.55, 0.45, 1.0), "stone": Color(0.62, 0.58, 0.78), "ambient": Color(0.075, 0.06, 0.13), "dust": Color(1.0, 0.85, 0.65)},
	"gold": {"key": Color(1.0, 0.72, 0.32), "stone": Color(0.7, 0.6, 0.72), "ambient": Color(0.085, 0.06, 0.12), "dust": Color(1.0, 0.85, 0.45)},
	"forge": {"key": Color(1.0, 0.42, 0.14), "stone": Color(0.7, 0.56, 0.58), "ambient": Color(0.09, 0.05, 0.07), "dust": Color(1.0, 0.55, 0.2), "embers": true, "wall": 1, "pieces": "chains"},
	"teal": {"key": Color(0.3, 0.9, 1.0), "stone": Color(0.56, 0.64, 0.74), "ambient": Color(0.05, 0.075, 0.11), "dust": Color(0.65, 1.0, 1.0)},
	"blood": {"key": Color(1.0, 0.28, 0.3), "stone": Color(0.66, 0.56, 0.64), "ambient": Color(0.09, 0.04, 0.07), "dust": Color(1.0, 0.6, 0.55)},
	"frost": {"key": Color(0.5, 0.82, 1.0), "stone": Color(0.6, 0.66, 0.8), "ambient": Color(0.045, 0.065, 0.12), "dust": Color(0.92, 0.97, 1.0)},   # v243: Frostfall
	"lantern": {"key": Color(1.0, 0.62, 0.24), "stone": Color(0.66, 0.5, 0.66), "ambient": Color(0.085, 0.035, 0.1), "dust": Color(1.0, 0.78, 0.4), "pieces": "lanterns"},   # Lantern Night
	"bone": {"key": Color(0.8, 0.86, 1.0), "stone": Color(0.62, 0.62, 0.74), "ambient": Color(0.07, 0.065, 0.12), "dust": Color(0.9, 0.95, 1.0), "wall": 3},
	# Version 357 (visual review fix 10, "menus with places of their own"): every screen sat
	# on the same stone wall. Now some are places: the Armory a forge of riveted iron plates
	# with glowing seams and chains, the Crypt Pass a vault of gold bricks with vault wheels,
	# the Bone Road an ossuary wall of skulls and bones, Records a library's shelves, the
	# Crypt Race strung with pennants, Mastery hung with banners in the hero's colour.
	"vault": {"key": Color(1.0, 0.78, 0.4), "stone": Color(0.7, 0.6, 0.72), "ambient": Color(0.09, 0.065, 0.06), "dust": Color(1.0, 0.88, 0.5), "wall": 2, "pieces": "wheels"},
	"library": {"key": Color(1.0, 0.72, 0.42), "stone": Color(0.7, 0.6, 0.6), "ambient": Color(0.08, 0.06, 0.07), "dust": Color(1.0, 0.9, 0.7), "wall": 4},
	"race": {"key": Color(0.3, 0.9, 1.0), "stone": Color(0.56, 0.64, 0.74), "ambient": Color(0.05, 0.075, 0.11), "dust": Color(0.65, 1.0, 1.0), "pieces": "pennants"},
	"hall": {"key": Color(0.55, 0.45, 1.0), "stone": Color(0.62, 0.58, 0.78), "ambient": Color(0.075, 0.06, 0.13), "dust": Color(1.0, 0.85, 0.65), "pieces": "banners"},
	# Version 364 (visual review v357 fix 6): the last menus on the plain wall get places too:
	# Today's Goals a board of planks with the day's notes pinned up, Rewards a trophy hall of
	# red velvet in a gold lattice with shields and swords, the Bone Drops a treasure cave
	# (rock veined with gold, gems twinkling), Modes the iron gate of a passage with signs
	# hung at its sides, the hero screens a castle keep with shields in the hero's colour.
	"board": {"key": Color(1.0, 0.78, 0.45), "stone": Color(0.7, 0.6, 0.6), "ambient": Color(0.085, 0.065, 0.06), "dust": Color(1.0, 0.88, 0.6), "wall": 5, "pieces": "notes"},
	"trophy": {"key": Color(1.0, 0.72, 0.36), "stone": Color(0.7, 0.6, 0.72), "ambient": Color(0.09, 0.05, 0.06), "dust": Color(1.0, 0.85, 0.45), "wall": 6, "pieces": "trophies"},
	"cave": {"key": Color(1.0, 0.74, 0.36), "stone": Color(0.7, 0.6, 0.72), "ambient": Color(0.075, 0.06, 0.1), "dust": Color(1.0, 0.85, 0.45), "wall": 7},
	"gate": {"key": Color(0.6, 0.5, 1.0), "stone": Color(0.62, 0.58, 0.78), "ambient": Color(0.07, 0.06, 0.12), "dust": Color(0.9, 0.85, 1.0), "wall": 8, "pieces": "signs"},
	"keep": {"key": Color(0.55, 0.45, 1.0), "stone": Color(0.7, 0.66, 0.66), "ambient": Color(0.08, 0.07, 0.1), "dust": Color(1.0, 0.9, 0.7), "wall": 9, "pieces": "heraldry"},
	"keep_bare": {"key": Color(0.55, 0.45, 1.0), "stone": Color(0.7, 0.66, 0.66), "ambient": Color(0.08, 0.07, 0.1), "dust": Color(1.0, 0.9, 0.7), "wall": 9},   # (Heroes: its tabs are where the shields hang)
	# Version 408 (re-review fix 8): the Daily Crypt and the Curses borrowed other screens'
	# walls. The Daily Crypt is played in the Sundial Court, so its screen is that court in
	# warm sun: sandstone, a great sundial set in the floor and the sun at the corner. The
	# Curses are a cursed shrine: dark stone in red light, a ring of runes round the title,
	# skull lanterns on chains and red embers.
	"sundial": {"key": Color(1.0, 0.8, 0.42), "stone": Color(0.86, 0.72, 0.56), "ambient": Color(0.1, 0.075, 0.06), "dust": Color(1.0, 0.92, 0.65), "pieces": "sundial"},
	"curse": {"key": Color(1.0, 0.16, 0.22), "stone": Color(0.6, 0.48, 0.58), "ambient": Color(0.08, 0.03, 0.07), "dust": Color(1.0, 0.3, 0.3), "embers": true, "pieces": "runes"},
	# Version 606 (12-critic review of 598, fix 8: "all 12 vault pages and all Bazaar offer
	# pages use the same stage, so price is the only thing that tells a 25k look from a 1M
	# look"): a look on sale stands in a place of its own. The Legend Vault by price: its
	# cheaper looks in the vault of gold bricks, the middle ones in a treasury heaped with
	# gold, the dearest in a throne hall between great bone pillars; wings under an opening
	# to the night sky with its light falling through. The Bazaar's looks by what they are:
	# a sea cave for the sea outfits, a night garden for the flowering ones, a plague crypt.
	"treasury": {"key": Color(1.0, 0.76, 0.36), "stone": Color(0.72, 0.6, 0.6), "ambient": Color(0.1, 0.065, 0.05), "dust": Color(1.0, 0.86, 0.45), "wall": 2, "pieces": "hoard"},
	"throne": {"key": Color(1.0, 0.7, 0.42), "stone": Color(0.66, 0.6, 0.66), "ambient": Color(0.08, 0.05, 0.06), "dust": Color(1.0, 0.75, 0.4), "embers": true, "wall": 3, "pieces": "pillars"},
	"sky": {"key": Color(0.75, 0.85, 1.0), "stone": Color(0.6, 0.62, 0.78), "ambient": Color(0.05, 0.055, 0.11), "dust": Color(0.9, 0.95, 1.0), "pieces": "oculus"},
	"sea": {"key": Color(0.25, 0.85, 0.9), "stone": Color(0.5, 0.66, 0.7), "ambient": Color(0.03, 0.07, 0.09), "dust": Color(0.7, 1.0, 1.0), "embers": true, "wall": 7, "pieces": "kelp"},
	"grove": {"key": Color(0.72, 0.45, 1.0), "stone": Color(0.6, 0.6, 0.7), "ambient": Color(0.05, 0.05, 0.09), "dust": Color(0.85, 1.0, 0.5), "pieces": "vines"},
	"plague": {"key": Color(0.55, 0.95, 0.35), "stone": Color(0.6, 0.64, 0.56), "ambient": Color(0.04, 0.06, 0.04), "dust": Color(0.7, 1.0, 0.45), "embers": true, "wall": 3},
	# Version 607 (12-critic review of 598, fix 9: "all four heroes share the same empty arch,
	# torches and disc; only the ring colour changes"): each hero has a place of their own on
	# the Heroes screen. The Knight in his castle keep under his own shields, the Barbarian in
	# a fire-lit cave hung with chains, the Mage in a library under a shaft of starlight, the
	# Rogue in a plank-walled hideout with wanted notes pinned up.
	"hero_knight": {"key": Color(0.55, 0.45, 1.0), "stone": Color(0.72, 0.68, 0.66), "ambient": Color(0.08, 0.07, 0.1), "dust": Color(1.0, 0.9, 0.7), "wall": 9},
	"hero_barbarian": {"key": Color(1.0, 0.5, 0.2), "stone": Color(0.7, 0.58, 0.56), "ambient": Color(0.09, 0.05, 0.05), "dust": Color(1.0, 0.55, 0.2), "embers": true, "wall": 7, "pieces": "chains"},
	"hero_mage": {"key": Color(0.6, 0.5, 1.0), "stone": Color(0.66, 0.6, 0.7), "ambient": Color(0.07, 0.06, 0.11), "dust": Color(0.8, 0.85, 1.0), "wall": 4, "pieces": "oculus"},
	"hero_rogue": {"key": Color(0.4, 0.6, 1.0), "stone": Color(0.62, 0.6, 0.66), "ambient": Color(0.05, 0.055, 0.09), "dust": Color(0.75, 0.85, 1.0), "wall": 5, "pieces": "wanted"},
}
const TORCH := Color(1.0, 0.52, 0.2)

var look := "crypt"
var _rect: ColorRect
var _mat: ShaderMaterial
var _dust: CPUParticles2D
var _torches: Array[_Torch] = []
## What the key light shines on (a hero's pedestal, a chest); null on a screen of lists.
var _foci: Array[Control] = []
var _focus: Control
var _light_at := Vector2(0.5, 0.45)   # where in the focus the light points
var _floor_at := 0.86                 # where in the focus the floor meets the wall
## Version 676 (12-critic review of 662, fix 3: "on wide the Daily loses its seal altar"): how
## tall the empty floor must be for the seal and its candles (the Daily asks for less).
var shrine_min := 300.0
var _arch := 0.0                      # the archway's width, as a part of the focus's width
var _key := Color.WHITE
var _key_to := Color.WHITE
## On a screen of lists with a big empty stretch below them (version 136): a shrine fills
## it, the Bone Chain carved in the wall and glowing, with candles on the floor before it.
var _shrine: _Shrine
var _pieces: _Pieces   # version 357: a place's own things (chains, vault wheels, pennants, banners)
var _t := 0.0

static var _shader: Shader
static var _dot: GradientTexture2D
static var _cheap := false
static var _all: Array[MenuBackdrop] = []
static var _kept: Array = []   # the last walls shown, so going back to a menu doesn't load them again
var _worn := ""                # the wall this backdrop has on
var _up := 1.0                 # how far the wall has come up out of the dark (it was on its way)
static var _asked := {}        # the walls on their way from storage


## Low graphics: flatter, cheaper light on every backdrop.
static func set_cheap(on: bool) -> void:
	_cheap = on
	for b in _all:
		if is_instance_valid(b):
			b._mat.set_shader_parameter("cheap", on)


## Puts a lit backdrop at the back of `r` (a full-screen menu).
static func add_to(r: Control, theme_name := "crypt") -> MenuBackdrop:
	if theme_name == "crypt" and Events.active():
		theme_name = str(EventArt.pal().menu)   # an event takes the menus over while it's on (version 134)
	var b := MenuBackdrop.new()
	b.look = theme_name
	r.add_child(b)
	r.move_child(b, 0)
	return b


## The backdrop that add_to gave `r`, or null.
static func of(r: Control) -> MenuBackdrop:
	for c in r.get_children():
		if c is MenuBackdrop:
			return c
	return null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = shader()
	_mat.set_shader_parameter("wall", WALL)
	_mat.set_shader_parameter("cheap", _cheap)
	_rect.material = _mat
	add_child(_rect)
	_all.append(self)
	tree_exiting.connect(func(): _all.erase(self))
	_dust = CPUParticles2D.new()
	_dust.texture = dot()
	_dust.amount = 26
	_dust.lifetime = 7.0
	_dust.preprocess = 7.0
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.direction = Vector2(0, -1)
	_dust.spread = 180.0
	_dust.initial_velocity_min = 3.0
	_dust.initial_velocity_max = 12.0
	_dust.gravity = Vector2(0, -5)
	_dust.scale_amount_min = 0.12
	_dust.scale_amount_max = 0.42
	_dust.local_coords = false
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dust.material = add
	add_child(_dust)
	for i in 2:
		var t := _Torch.new()
		t.visible = false
		add_child(t)
		_torches.append(t)
	_shrine = _Shrine.new()
	_shrine.visible = false
	add_child(_shrine)
	_pieces = _Pieces.new()
	add_child(_pieces)
	resized.connect(_layout)


func _ready() -> void:
	_apply()
	_on_shown()
	_layout()


## Turns this backdrop into another place (one box that shows two screens: the Armory's
## forge and the Curses' shrine).
func set_look(theme_name: String) -> void:
	if theme_name == look:
		return
	look = theme_name
	if is_node_ready():
		_apply()
		_layout()


func _apply() -> void:
	var th: Dictionary = THEMES.get(look, THEMES.crypt)
	_key = th.key
	_key_to = th.key
	_mat.set_shader_parameter("stone", th.stone)
	_mat.set_shader_parameter("ambient", th.ambient)
	_mat.set_shader_parameter("kind", int(th.get("wall", 0)))
	_mat.set_shader_parameter("ptile", float(PLACE_TILE[int(th.get("wall", 0))]))
	if is_visible_in_tree():
		_wear()
	_pieces.kind = str(th.get("pieces", ""))
	_pieces.visible = _pieces.kind != ""
	var ramp := Gradient.new()
	var dc: Color = th.dust
	ramp.set_color(0, Color(dc, 0.0))
	ramp.add_point(0.2, Color(dc, 0.55))
	ramp.add_point(0.75, Color(dc, 0.4))
	ramp.set_color(ramp.get_point_count() - 1, Color(dc, 0.0))
	_dust.color_ramp = ramp
	if th.get("embers", false):
		# The forge: sparks rising from below instead of dust hanging in the air.
		_dust.amount = 34
		_dust.lifetime = 4.5
		_dust.preprocess = 4.5
		_dust.gravity = Vector2(0, -26)
		_dust.initial_velocity_min = 8.0
		_dust.initial_velocity_max = 26.0
		_dust.scale_amount_min = 0.1
		_dust.scale_amount_max = 0.28
	else:
		# (v606: one backdrop now changes place, from an offer's ember-lit throne hall back
		# to the treasure cave: the dust goes back to hanging in the air)
		_dust.amount = 26
		_dust.lifetime = 7.0
		_dust.preprocess = 7.0
		_dust.gravity = Vector2(0, -5)
		_dust.initial_velocity_min = 3.0
		_dust.initial_velocity_max = 12.0
		_dust.scale_amount_min = 0.12
		_dust.scale_amount_max = 0.42


## Puts this place's wall on (a menu that is hidden holds none: they are big pictures). One that
## is not in memory comes up out of the dark a moment later: _process asks again.
func _wear() -> void:
	var w := str(WALLS[int((THEMES.get(look, THEMES.crypt) as Dictionary).get("wall", 0))])
	if w == _worn:
		return
	var pair := place_wall(w)
	_worn = w if not pair.is_empty() else ""
	if pair.is_empty():
		_up = 0.0
	else:
		_mat.set_shader_parameter("wall_c", pair[0])
		_mat.set_shader_parameter("wall_n", pair[1])
	_mat.set_shader_parameter("up", _up)


## Wall `w`'s two pictures, or [] while they are on their way (then ask again next frame).
## Build 965: they are read beside the game; read at the tap, two pictures this big held the
## screen still for up to a tenth of a second as a menu opened.
static func place_wall(w: String) -> Array:
	for k in _kept:
		if k[0] == w:
			_kept.erase(k)
			_kept.append(k)
			return [k[1], k[2]]
	var files := [PLACES + w + "_c.webp", PLACES + w + "_n.webp"]
	if not fetch(files):
		return []
	var got := [w, load(files[0]), load(files[1])]
	for f: String in files:
		_asked.erase(f)
	_kept.append(got)
	if _kept.size() > 2:
		_kept.pop_front()
	return [got[1], got[2]]


## True once every picture in `files` is in memory (held in _asked until it is taken: erase it
## there); before that it asks storage for them, and a later call sees them arrive.
static func fetch(files: Array) -> bool:
	var all := true
	for f: String in files:
		if _asked.get(f) is Texture2D:
			continue
		if not _asked.has(f) and ResourceLoader.has_cached(f):
			_asked[f] = load(f)
			continue
		match ResourceLoader.load_threaded_get_status(f):
			ResourceLoader.THREAD_LOAD_LOADED:
				_asked[f] = ResourceLoader.load_threaded_get(f)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				all = false
			_:
				if _asked.has(f) or ResourceLoader.load_threaded_request(f) != OK:
					_asked[f] = load(f)   # (it could not be read that way)
				else:
					_asked[f] = true
					all = false
	return all


func _notification(what: int) -> void:
	# (Not the menu's visibility_changed signal: during it, this still reads as hidden.)
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_on_shown()


## Lights `c` (a hero's pedestal, a chest) as the thing this screen shows: the key light at
## `light_at` (a point inside it, 0-1), the floor meeting the wall at `floor_at` of its
## height, and an archway `arch` times its width behind it (0 for none).
## `c` can be a list: the first one showing is lit (the Bone Drop's chest, then its prize).
func show_off(c, light_at := Vector2(0.5, 0.45), floor_at := 0.86, arch := 0.62) -> void:
	_foci.clear()
	for f in (c if c is Array else [c]):
		_foci.append(f)
	_light_at = light_at
	_floor_at = floor_at
	_arch = arch
	_layout()


## Turns the key light toward `c` over a moment (a new hero picked).
func set_key(c: Color, now := false) -> void:
	_key_to = c
	_pieces.key = c
	_pieces.queue_redraw()
	if now:
		_key = c


func _on_shown() -> void:
	var on := is_visible_in_tree()
	set_process(on)
	_dust.emitting = on
	if on:
		_wear()
		_dust.restart()
		_layout()
		# Lists fill in as the screen opens, so look at the empty space again a moment later.
		get_tree().create_timer(0.15).timeout.connect(_layout)
	else:
		_worn = ""
		_up = 1.0
		_mat.set_shader_parameter("wall_c", null)
		_mat.set_shader_parameter("wall_n", null)
	_shrine.set_process(on and _shrine.visible)
	for t in _torches:
		t.set_process(on and t.visible)


func _layout() -> void:
	var s := size
	if s.x < 2.0 or s.y < 2.0:
		return
	_mat.set_shader_parameter("size", s)
	_mat.set_shader_parameter("tile", TILE)
	_pieces.size = s
	_pieces.key = _key_to
	_pieces.queue_redraw()
	_dust.position = s * 0.5
	_dust.emission_rect_extents = s * 0.5
	var key_pos: Vector3
	var torch_l: Vector2
	var torch_r: Vector2
	var show_torches := false
	var horizon := -1.0
	var arch := Vector3(0, 0, 0)   # centre x, spring line y, half width
	_focus = null
	for f in _foci:
		if is_instance_valid(f) and f.is_visible_in_tree():
			_focus = f
			break
	if _focus and is_instance_valid(_focus) and _focus.is_visible_in_tree() and _focus.size.y > 4.0:
		var r := _focus.get_global_rect()
		var o := get_global_rect().position
		r.position -= o
		var lp := r.position + r.size * _light_at
		key_pos = Vector3(lp.x, lp.y, 150.0)
		horizon = r.position.y + r.size.y * _floor_at
		if _arch > 0.0:
			var hw := r.size.x * _arch * 0.5
			# Version 618 (12-critic review of 609, fix 2, phone shapes: "the Vault dome is cut
			# off on wide"): the arch never wider than its height allows, and its crown always
			# on the screen.
			hw = minf(hw, maxf(80.0, (horizon - 60.0) * 0.5))
			var top := maxf(r.position.y + hw * 0.55, horizon - r.size.y * 1.1 + hw)
			top = maxf(top, hw + 6.0)
			arch = Vector3(lp.x, top, hw)
			var ty := clampf(top - hw * 0.4, 60.0, horizon - 40.0)
			torch_l = Vector2(lp.x - hw - 48.0, ty)
			torch_r = Vector2(lp.x + hw + 48.0, ty)
			show_torches = torch_l.x > 28.0 and torch_r.x < s.x - 28.0
		else:
			torch_l = Vector2(-30.0, r.position.y)
			torch_r = Vector2(s.x + 30.0, r.position.y)
	else:
		key_pos = Vector3(s.x * 0.5, -s.y * 0.04, 260.0)
		torch_l = Vector2(-26.0, s.y * 0.16)
		torch_r = Vector2(s.x + 26.0, s.y * 0.16)
	var gap := _empty_band(s) if _focus == null else Vector2(-1, -1)
	_shrine.visible = gap.y - gap.x > shrine_min
	_shrine.set_process(_shrine.visible and is_visible_in_tree())
	if _shrine.visible:
		horizon = gap.y - 64.0
		_shrine.place(Rect2(0, gap.x, s.x, gap.y - gap.x), horizon, _key_to)
	_mat.set_shader_parameter("key_pos", key_pos)
	_mat.set_shader_parameter("key_radius", s.y * (0.42 if horizon > 0.0 else 0.75))
	_mat.set_shader_parameter("torch_l", Vector3(torch_l.x, torch_l.y, 46.0))
	_mat.set_shader_parameter("torch_r", Vector3(torch_r.x, torch_r.y, 46.0))
	_mat.set_shader_parameter("torch_radius", s.x * (0.55 if show_torches else 0.75))
	_horizon = horizon
	_horizon_h = _focus.size.y if _focus else 0.0
	_mat.set_shader_parameter("horizon", _horizon + _lean * _horizon_h * LEAN_DROP)
	_mat.set_shader_parameter("arch", arch)
	_torches[0].position = torch_l
	_torches[1].position = torch_r
	for t in _torches:
		t.visible = show_torches
		t.set_process(show_torches and is_visible_in_tree())


## (Dec 25 2026: with the camera in close on a new hat, the floor stayed where it was, and the
## hero looked buried in it to the neck) `k`, 0 to 1: how far the stage's camera has leaned in;
## the floor sinks out of the picture with it.
const LEAN_DROP := 0.32
var _horizon := -1.0
var _horizon_h := 0.0
var _lean := 0.0

func lean(k: float) -> void:
	if k == _lean:
		return
	_lean = k
	if _horizon > 0.0:
		_mat.set_shader_parameter("horizon", _horizon + _lean * _horizon_h * LEAN_DROP)


func _process(delta: float) -> void:
	_t += delta
	if _worn == "":
		_wear()
	elif _up < 1.0:
		_up = minf(1.0, _up + delta / 0.22)
		_mat.set_shader_parameter("up", _up)
	_key = _key.lerp(_key_to, minf(1.0, delta * 4.0))
	# Torch flicker: a few slow waves on top of each other, a different mix for each torch.
	var f1 := 1.0 + 0.09 * sin(_t * 7.3) + 0.06 * sin(_t * 13.1 + 1.7) + 0.04 * sin(_t * 23.0)
	var f2 := 1.0 + 0.09 * sin(_t * 6.1 + 2.0) + 0.06 * sin(_t * 14.7) + 0.04 * sin(_t * 21.0 + 0.5)
	_mat.set_shader_parameter("key_col", Vector3(_key.r, _key.g, _key.b) * (1.0 + 0.03 * sin(_t * 1.3)))
	_mat.set_shader_parameter("torch_col_l", Vector3(TORCH.r, TORCH.g, TORCH.b) * f1)
	_mat.set_shader_parameter("torch_col_r", Vector3(TORCH.r, TORCH.g, TORCH.b) * f2)
	_torches[0].flicker = f1
	_torches[1].flicker = f2
	if not _foci.is_empty():
		_layout()   # the pedestal or chest can move as the screen settles


## The empty stretch on a screen of lists, between the bottom of what it shows and the top
## of its buttons at the bottom (top, bottom), or (-1, -1) if there is none.
func _empty_band(s: Vector2) -> Vector2:
	var host := get_parent() as Control
	if host == null:
		return Vector2(-1, -1)
	var o := get_global_rect().position
	var low := 0.0
	var high := s.y
	var stack: Array = host.get_children()
	var seen := 0
	while not stack.is_empty() and seen < 400:
		seen += 1
		var c = stack.pop_back()
		if c == self or not (c is Control) or not c.visible:
			continue
		var r: Rect2 = c.get_global_rect()
		r.position -= o
		if r.size.x < 1.0 or r.size.y < 1.0:
			continue
		if c is Container and not c is ScrollContainer and r.size.y > s.y * 0.4:
			stack.append_array(c.get_children())   # a frame around everything: look inside
			continue
		if c.get_class() == "Control" or c is ColorRect and c.color.a > 0.9 and r.size.y > s.y * 0.9:
			stack.append_array(c.get_children())
			continue
		if c is Label and c.text == "":
			continue
		if r.get_center().y < s.y * 0.72:
			low = maxf(low, r.end.y)
		else:
			high = minf(high, r.position.y)
	if low <= 0.0:
		return Vector2(-1, -1)
	return Vector2(low + 28.0, high - 16.0)


static func dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot


static func shader() -> Shader:
	if _shader:
		return _shader
	_shader = Shader.new()
	_shader.code = """
shader_type canvas_item;
uniform sampler2D wall : repeat_enable, filter_linear;
uniform vec2 size = vec2(540.0, 1200.0);
uniform float tile = 300.0;
uniform vec3 stone = vec3(0.62, 0.58, 0.78);
uniform vec3 ambient = vec3(0.075, 0.06, 0.13);
uniform vec3 key_pos = vec3(270.0, -40.0, 260.0);
uniform vec3 key_col = vec3(0.55, 0.45, 1.0);
uniform float key_radius = 800.0;
uniform vec3 torch_l = vec3(-26.0, 190.0, 46.0);
uniform vec3 torch_r = vec3(566.0, 190.0, 46.0);
uniform vec3 torch_col_l = vec3(1.0, 0.52, 0.2);
uniform vec3 torch_col_r = vec3(1.0, 0.52, 0.2);
uniform float torch_radius = 400.0;
uniform float horizon = -1.0;
uniform vec3 arch = vec3(0.0);
uniform bool cheap = false;
uniform int kind = 0;   // the wall (WALLS): 0 the crypt's stones, 1 forge, 2 vault, 3 bones, 4 library, 5 planks, 6 hall, 7 cave, 8 gate, 9 keep
uniform sampler2D wall_c : repeat_enable, filter_linear_mipmap;               // its colour, shade in the joints
uniform sampler2D wall_n : hint_default_black, repeat_enable, filter_linear_mipmap;         // its slope (r, g) and shine (b)
uniform float ptile = 560.0;
uniform float up = 1.0;   // 0: the wall's picture is not here yet

vec3 lamp(vec3 lp, vec3 col, float radius, vec3 p, vec3 n, float gloss, inout vec3 shine) {
	vec3 l = lp - p;
	float d = length(l.xy) / radius;
	float att = clamp(1.0 - d, 0.0, 1.0);
	att = att * att + 0.06 / (1.0 + d * d * 8.0);
	if (cheap) {
		return col * att * (0.75 + 0.3 * (n.x * sign(l.x) + n.y * sign(l.y)));
	}
	l = normalize(l);
	float ndl = max(dot(n, l), 0.0);
	// metal and gilt catch the light (looked at straight on)
	shine += col * att * gloss * pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 20.0);
	return col * att * (0.3 + 0.9 * ndl);
}

void fragment() {
	vec2 p = UV * size;
	vec3 n = vec3(0.0, 0.0, 1.0);
	float alb;
	float depth = 0.0;     // how far back (the floor's far end, the arch's inside)
	float lift = 0.0;      // light that the floor pool and the arch rim add
	vec3 tint = stone;     // the wall's own colour
	vec3 emit = vec3(0.0); // what glows by itself (the forge's hot seams, the vault's shine)
	float gloss = 0.0;
	vec3 shine = vec3(0.0);
	if (horizon > 0.0 && p.y > horizon) {
		// The floor: the same stones laid flat, in perspective, fading into the dark far off.
		float dy = p.y - horizon;
		float z = 90.0 / (dy + 6.0);
		vec2 fuv = vec2((p.x - arch.x) * z, z * 260.0) / tile;
		vec3 t = texture(wall, fuv).rgb;
		float far = clamp(1.0 - dy / 90.0, 0.0, 1.0);
		alb = mix(t.r, 0.3, far * 0.85);
		vec2 nn = t.gb * 2.0 - 1.0;
		n = normalize(vec3(nn.x, 0.55, nn.y * 0.5 + 0.8));
		depth = far * 0.55;
		// a pool of light on the floor under the key light
		vec2 q = (p - vec2(key_pos.x, horizon + 34.0)) / vec2(size.x * 0.38, 70.0);
		lift = exp(-dot(q, q) * 1.6) * 0.75;
	} else {
		vec3 t = texture(wall, p / tile).rgb;
		vec3 c = texture(wall_c, p / ptile).rgb * up;
		vec3 m = texture(wall_n, p / ptile).rgb * vec3(1.0, 1.0, up);
		alb = 1.0;
		// (the crypt's own wall takes the stone of its screen: sand, ice, blood)
		tint = kind == 0 ? c * stone * 1.5 : c * 1.15;
		gloss = m.b;
		if (kind == 1) {   // the forge: the fire behind its plates shows in the seams
			float hot = smoothstep(0.5, 0.8, (c.r - c.b) / (c.r + 0.04));
			emit += vec3(1.0, 0.32, 0.05) * hot * c.r * (1.5 + 0.7 * sin(TIME * 1.5 + p.x * 0.011 + p.y * 0.017));
		} else if (kind == 2 || kind == 7) {   // gold: a slow gleam goes over it
			float sh = smoothstep(0.9, 1.0, sin((p.x + p.y * 0.6) * 0.008 - TIME * 0.5));
			emit += c * gloss * sh * 0.5;
		}
		vec2 nn = m.xy * 2.0 - 1.0;
		n = vec3(nn, sqrt(max(1.0 - dot(nn, nn), 0.0)));
		if (arch.z > 0.0) {
			vec2 q = p - arch.xy;
			float d = q.y > 0.0 ? abs(q.x) - arch.z : length(q) - arch.z;
			float band = 22.0;
			if (d < 0.0) {
				// Inside the archway: the back of the niche, further away and darker at its edges.
				vec3 b = texture(wall, p / (tile * 0.8) + vec2(0.37, 0.11)).rgb;
				alb = b.r * 0.9;
				tint = stone;
				emit = vec3(0.0);
				gloss = 0.0;
				vec2 bn = b.gb * 2.0 - 1.0;
				n = vec3(bn, sqrt(max(1.0 - dot(bn, bn), 0.0)));
				depth = 0.25 + 0.5 * (1.0 - smoothstep(0.0, 42.0, -d));
			} else if (d < band) {
				// The arch's own stones: a rounded frame with joints like the spokes of a wheel.
				tint = stone;
				emit = vec3(0.0);
				gloss = 0.0;
				float k = d / band;
				vec2 g = q.y > 0.0 ? vec2(sign(q.x), 0.0) : normalize(q);
				float slope = cos(k * 3.14159) * 1.2;
				n = normalize(vec3(g * slope, 1.0));
				// (an odd number of stones over the top, so one keystone sits in the middle)
				float seg = q.y > 0.0 ? q.y / 40.0 + 0.5 : atan(q.x, -q.y) / 0.2856 + 0.5;
				float sid = floor(seg);
				float joint = smoothstep(0.36, 0.46, abs(fract(seg) - 0.5));
				joint = max(joint, smoothstep(0.8, 1.0, k));
				float tone = 0.5 + 0.22 * fract(sin(sid * 12.9898) * 43758.5453);
				tone += q.y <= 0.0 && abs(sid) < 0.5 ? 0.12 : 0.0;
				alb = mix(tone + t.r * 0.2, 0.08, joint);
				lift = 0.05;
			} else {
				// the arch's shadow on the wall just outside it
				alb *= mix(0.45, 1.0, smoothstep(0.0, 26.0, d - band));
			}
		}
	}
	vec3 p3 = vec3(p, 0.0);
	vec3 light = ambient * 2.2;
	light += lamp(key_pos, key_col, key_radius, p3, n, gloss, shine);
	light += lamp(torch_l, torch_col_l, torch_radius, p3, n, gloss, shine);
	light += lamp(torch_r, torch_col_r, torch_radius, p3, n, gloss, shine);
	light += key_col * lift;
	vec3 c = alb * tint * light * (1.0 - depth) + emit + shine * (tint * 1.6 + 0.12);
	// A soft shaft of light from above, in the air in front of the wall.
	if (!cheap) {
		float sx = abs(p.x - size.x * 0.5) / (size.x * 0.16 + p.y * 0.3);
		float shaft = (1.0 - smoothstep(0.35, 1.0, sx)) * pow(1.0 - clamp(p.y / size.y, 0.0, 1.0), 1.6);
		shaft *= 0.8 + 0.2 * sin((p.x - size.x * 0.5) / (p.y + 120.0) * 30.0 + TIME * 0.35);
		c += key_col * shaft * 0.07;
	}
	// The corners fall away into the dark.
	vec2 v = (UV - 0.5) * vec2(1.25, 1.0);
	c *= 1.0 - 0.6 * smoothstep(0.32, 0.78, length(v));
	COLOR = vec4(c, 1.0);
}
"""
	return _shader


## A torch on the wall: an iron cup on a bracket, a flame of sparks and a warm glow.
class _Torch extends Node2D:
	var flicker := 1.0
	var _flame: CPUParticles2D
	var _glow: Sprite2D
	var _cup: Texture2D   # (held: a picture nobody holds draws as a white box)

	func _init() -> void:
		_cup = MenuBackdrop.thing("torch")
		_glow = Sprite2D.new()
		_glow.texture = MenuBackdrop.dot()
		_glow.scale = Vector2(4.4, 4.4)
		_glow.position = Vector2(0, -22)
		_glow.modulate = Color(1.0, 0.55, 0.2, 0.32)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = add
		add_child(_glow)
		_flame = CPUParticles2D.new()
		_flame.texture = MenuBackdrop.dot()
		_flame.amount = 26
		_flame.lifetime = 0.6
		_flame.position = Vector2(0, -12)
		_flame.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_flame.emission_sphere_radius = 6.0
		_flame.direction = Vector2(0, -1)
		_flame.spread = 14.0
		_flame.gravity = Vector2(0, -70)
		_flame.initial_velocity_min = 14.0
		_flame.initial_velocity_max = 30.0
		_flame.scale_amount_min = 0.75
		_flame.scale_amount_max = 1.15
		var sc := Curve.new()
		sc.add_point(Vector2(0, 1))
		sc.add_point(Vector2(1, 0.15))
		_flame.scale_amount_curve = sc
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
		g.add_point(0.3, Color(1.0, 0.7, 0.25, 0.9))
		g.set_color(g.get_point_count() - 1, Color(0.9, 0.2, 0.05, 0.0))
		_flame.color_ramp = g
		_flame.material = add
		_flame.local_coords = false
		add_child(_flame)

	func _process(_delta: float) -> void:
		_glow.scale = Vector2.ONE * 4.4 * flicker
		_glow.modulate.a = 0.3 * flicker

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED:
			_flame.emitting = is_visible_in_tree()

	func _draw() -> void:
		var t := _cup
		var h := 84.0
		draw_texture_rect(t, Rect2(-h * 0.5 * t.get_width() / t.get_height(), -20.0, h * t.get_width() / t.get_height(), h), false, Color(1.0, 0.9, 0.84))


## The shrine under a short list: the Bone Chain (a ring of linked bones around a skull)
## carved in the wall, its edges glowing in the screen's light, and a row of candles on the
## floor in front of it.
class _Shrine extends Control:
	const CANDLES := [Vector3(-0.30, 34, 0), Vector3(-0.19, 50, 18), Vector3(-0.08, 28, 6), Vector3(0.08, 30, 8),
		Vector3(0.19, 46, 20), Vector3(0.30, 36, 2)]   # x (part of the width), height, how far forward
	## The candle pictures (thing "candle_N"): where the wick is and where the wax stands, as
	## parts of the picture's height.
	const WAX := [Vector2(0.115, 0.905), Vector2(0.16, 0.86), Vector2(0.2, 0.81)]
	var _emblem: TextureRect
	var _mat: ShaderMaterial
	var _glows: _Glows
	var _floor := 0.0
	var _t := 0.0
	var _wax: Array[Texture2D] = []   # (held, see _Torch)
	static var _shader: Shader

	func _init() -> void:
		for k in WAX.size():
			_wax.append(MenuBackdrop.thing("candle_%d" % k))
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_emblem = TextureRect.new()
		_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if _shader == null:
			_shader = Shader.new()
			_shader.code = EMBLEM
		_mat = ShaderMaterial.new()
		_mat.shader = _shader
		_emblem.material = _mat
		add_child(_emblem)
		_glows = _Glows.new()
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glows.material = add
		add_child(_glows)

	## Fills `band` (in the backdrop's space), with the floor at `floor_y`, lit in `key`.
	func place(band: Rect2, floor_y: float, key: Color) -> void:
		position = Vector2.ZERO
		size = band.end
		_floor = floor_y
		if _emblem.texture == null:
			_emblem.texture = MenuBackdrop.thing("bone_ring")
		var d := minf(band.size.x * 0.6, (floor_y - band.position.y) * 0.92)
		_emblem.size = Vector2(d, d)
		_emblem.position = Vector2(band.size.x * 0.5 - d * 0.5, band.position.y + (floor_y - band.position.y - d) * 0.45)
		_mat.set_shader_parameter("col", Vector3(key.r, key.g, key.b).lerp(Vector3(1.0, 0.9, 0.75), 0.35))
		_glows.spots.clear()
		for c in CANDLES:
			_glows.spots.append(Vector3(band.size.x * (0.5 + c.x), floor_y + 14.0 + c.z, c.y))
		_glows.queue_redraw()
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		_glows.t = _t
		_glows.queue_redraw()

	func _draw() -> void:
		for c in _glows.spots:
			var k := 0 if c.z > 42.0 else (1 if c.z > 31.0 else 2)
			var t := _wax[k]
			var w: Vector2 = WAX[k]
			var h: float = c.z / (w.y - w.x)   # (the wick's tip `c.z` above the floor)
			var sz := Vector2(h * t.get_width() / t.get_height(), h)
			draw_texture_rect(MenuBackdrop.dot(), Rect2(c.x - sz.x * 0.75, c.y - 7.0, sz.x * 1.5, 16.0), false, Color(0, 0, 0, 0.6))
			draw_texture_rect(t, Rect2(Vector2(c.x - sz.x * 0.5, c.y - h * w.y), sz), false)

	const EMBLEM := """
shader_type canvas_item;
uniform vec3 col = vec3(1.0, 0.85, 0.6);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float lum = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float r = length(UV * 2.0 - 1.0);
	// carved stone in the screen's own light; a slow light goes round the ring in its edges
	float run = 0.5 + 0.5 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 2.0 - TIME * 0.7);
	float edge = smoothstep(0.38, 0.85, lum);
	vec3 c = t.rgb * (0.16 + col * 0.42) + col * edge * (0.22 + 0.4 * run) * (0.85 + 0.15 * sin(TIME * 1.4));
	COLOR = vec4(c, t.a * (1.0 - smoothstep(0.93, 1.0, r)));
}
"""


## The candle flames and their warm glow, added on top.
class _Glows extends Node2D:
	var spots: Array = []
	var t := 0.0

	func _draw() -> void:
		var dot := MenuBackdrop.dot()
		for i in spots.size():
			var c: Vector3 = spots[i]
			var f := 1.0 + 0.12 * sin(t * 9.0 + i * 1.7) + 0.07 * sin(t * 17.0 + i)
			var tip := Vector2(c.x, c.y - c.z - 13.0)
			var g := 110.0 * f
			draw_texture_rect(dot, Rect2(tip - Vector2(g, g) * 0.5, Vector2(g, g)), false, Color(1.0, 0.5, 0.18, 0.28))
			draw_texture_rect(dot, Rect2(tip - Vector2(7, 11) * f, Vector2(14, 22) * f), false, Color(1.0, 0.72, 0.3, 0.95))
			draw_texture_rect(dot, Rect2(tip - Vector2(3.5, 5) * f + Vector2(0, 3), Vector2(7, 10) * f), false, Color(1.0, 0.97, 0.85, 1.0))


## A picture of one thing (art/ui/places): a shield, a banner, a vault door...
static func thing(n: String) -> Texture2D:
	return load(PLACES + n + ".webp")


## Version 357: a place's own things at the top of the screen, over its wall and behind the
## menu: the forge's hanging chains, the vault's round doors, the race's war pennants, the
## hall's banners in the hero's colour (`key`).
class _Pieces extends Control:
	var kind := "":
		set(v):
			if v != kind:
				_pics.clear()
			kind = v
	var key := Color.WHITE
	var _pics := {}   # (held while the menu is open)
	## The pictures each kind is drawn with: read beside the game (MenuBackdrop.fetch), and shown
	## together when they are all here.
	const NEEDS := {"chains": ["chain"], "wheels": ["vaultdoor"], "pennants": ["pennants"], "lanterns": ["paper_lantern"],
		"banners": ["banner", "banner_paint"], "wanted": ["note_0", "note_1", "note_2"], "notes": ["note_0", "note_2"],
		"trophies": ["shield", "shield_paint"], "heraldry": ["shield", "shield_paint"], "signs": ["sign"], "sundial": ["sundial"],
		"runes": ["skull_lantern"], "pillars": ["pillar", "pillar_top"], "hoard": ["hoard"], "oculus": ["shaft", "night_round", "oculus"],
		"kelp": ["kelp"], "vines": ["vines"]}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED:
			if is_visible_in_tree():
				queue_redraw()
			else:
				_pics.clear()

	func _pic(n: String) -> Texture2D:
		if not _pics.has(n):
			_pics[n] = MenuBackdrop.thing(n)
		return _pics[n]

	## Takes this kind's pictures once they are all here.
	func _here() -> bool:
		var names: Array = NEEDS.get(kind, [])
		if _pics.size() >= names.size():
			return true
		var files := names.map(func(n: String) -> String: return MenuBackdrop.PLACES + n + ".webp")
		if not MenuBackdrop.fetch(files):
			return false
		for n: String in names:
			_pics[n] = MenuBackdrop.thing(n)
		for f: String in files:
			MenuBackdrop._asked.erase(f)
		return true

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			set_process(false)
		elif _here():
			if modulate.a < 0.05:
				queue_redraw()
			modulate.a = minf(1.0, modulate.a + delta / 0.22)
			set_process(modulate.a < 1.0)

	## Draws thing `n` `w` wide with the point `at` (parts of the picture) on `p`, turned by
	## `rot`, mirrored if `flip`. Its shadow falls on the wall behind. `paint` colours the
	## part of it that takes a hero's colour.
	func _put(n: String, p: Vector2, w: float, at := Vector2(0.5, 0.5), flip := false, rot := 0.0, tone := Color(0.9, 0.88, 0.92), paint := Color(0, 0, 0, 0), shade := 0.55) -> void:
		var t := _pic(n)
		var sz := Vector2(w, w * t.get_height() / t.get_width())
		var r := Rect2(-sz * at, sz)
		var m := Vector2(-1.0 if flip else 1.0, 1.0)
		if shade > 0.0:
			draw_set_transform(p + Vector2(w * 0.03 + 2.0, w * 0.05 + 3.0), rot, m)
			draw_texture_rect(t, r, false, Color(0, 0, 0, shade))
		draw_set_transform(p, rot, m)
		draw_texture_rect(t, r, false, tone)
		if paint.a > 0.0:
			draw_texture_rect(_pic(n + "_paint"), r, false, paint)
		draw_set_transform(Vector2.ZERO)

	## The hero's colour as dyed cloth or paint: never brighter than the metal round it.
	func _dye() -> Color:
		var c := key.lerp(Color(key.get_luminance(), key.get_luminance(), key.get_luminance()), 0.12)
		return Color(c.r * 0.8, c.g * 0.8, c.b * 0.8, 1.0)

	func _draw() -> void:
		var s := size
		if s.x < 2.0 or not is_visible_in_tree():
			return
		if not _here():   # (on their way: _process shows them)
			modulate.a = 0.0
			set_process(true)
			return
		match kind:
			"chains":
				var cw := clampf(s.y * 0.36 * 0.149, 30.0, 58.0)
				for side in [0.045, 0.955]:
					_put("chain", Vector2(s.x * side, -14.0), cw, Vector2(0.45, 0.0), side > 0.5)
			"wheels":
				var dw := minf(s.x * 0.46, s.y * 0.3)
				_put("vaultdoor", Vector2(0.0, s.y * 0.075), dw, Vector2(0.5, 0.5), false, 0.2, Color(0.92, 0.86, 0.8))
				_put("vaultdoor", Vector2(s.x, s.y * 0.075), dw, Vector2(0.5, 0.5), true, -0.2, Color(0.92, 0.86, 0.8))
			"pennants":
				var pw := clampf(s.x * 0.4, 150.0, 300.0)
				_put("pennants", Vector2(-pw * 0.02, s.y * 0.052), pw, Vector2(0.01, 0.36))
				_put("pennants", Vector2(s.x + pw * 0.02, s.y * 0.052), pw, Vector2(0.01, 0.36), true)
			"lanterns":
				# (hung in the corners: the screen's title is between them)
				var lw := clampf(s.y * 0.045, 34.0, 62.0)
				for side in [0.0, 1.0]:
					for i in 3:
						var x: float = s.x * (0.045 + 0.095 * i)
						_lantern(Vector2(x if side < 0.5 else s.x - x, s.y * float([0.115, 0.055, 0.02][i])), lw * float([1.0, 0.78, 0.6][i]))
			"banners":
				var bw := clampf(s.x * 0.135, 54.0, 96.0)
				for side in [0.085, 0.915]:
					_put("banner", Vector2(s.x * side, -bw * 0.02), bw, Vector2(0.5, 0.02), false, 0.0, Color(0.9, 0.88, 0.92), _dye())
			"wanted":
				# Version 618 (12-critic review of 609, fix 2, phone shapes: "Heroes on wide: the
				# pinned notes collide with the coin counter and poke out by CHOSEN"): the Rogue's
				# wanted notes hang beside the arch, clear of the coins, the tabs and the buttons.
				var nw := minf(s.x * 0.12, 72.0)
				_put("note_1", Vector2(nw * 0.66, s.y * 0.27), nw, Vector2(0.5, 0.5), false, -0.1)
				# (v693, review of 686 fix 2: "a pinned note covers LEVELS >" on a wide phone, where
				# the right half is the hero's words: the right-hand notes only on a phone)
				if s.x < s.y * Hud.WIDE_ASPECT:
					_put("note_2", Vector2(s.x - nw * 0.6, s.y * 0.2), nw * 0.92, Vector2(0.5, 0.5), false, 0.09)
					# (v638, review of 633: at 0.41 of the height the third note poked out over the
					# Style screen's AURA tab)
					_put("note_0", Vector2(s.x - nw * 0.66, s.y * 0.32), nw * 0.85, Vector2(0.5, 0.5), false, -0.07)
			"notes":
				var nn := minf(s.x * 0.15, 90.0)
				_put("note_0", Vector2(s.x * 0.08, s.y * 0.06), nn, Vector2(0.5, 0.5), false, -0.12)
				_put("note_2", Vector2(s.x * 0.925, s.y * 0.055), nn * 0.95, Vector2(0.5, 0.5), false, 0.09)
			"trophies":
				for side in [0.085, 0.915]:
					_put("shield", Vector2(s.x * side, s.y * 0.062), minf(s.x * 0.22, 130.0), Vector2(0.5, 0.5), side > 0.5, 0.0, Color(0.95, 0.9, 0.88), Color(0.56, 0.07, 0.1))
			"heraldry":
				for side in [0.085, 0.915]:
					_put("shield", Vector2(s.x * side, s.y * 0.062), minf(s.x * 0.21, 125.0), Vector2(0.5, 0.5), side > 0.5, 0.0, Color(0.95, 0.93, 0.96), _dye())
			"signs":
				var gw := clampf(s.x * 0.19, 74.0, 130.0)
				_put("sign", Vector2(s.x * 0.085, -gw * 0.16), gw, Vector2(0.5, 0.0), false, 0.015)
				_put("sign", Vector2(s.x * 0.915, -gw * 0.02), gw, Vector2(0.5, 0.0), true, -0.02)
			"sundial":
				# the low sun in the corner, its light across the wall; the great dial in the floor
				var gl := s.x * 1.1
				draw_texture_rect(MenuBackdrop.dot(), Rect2(Vector2(s.x, 0) - Vector2(gl, gl) * 0.5, Vector2(gl, gl)), false, Color(1.0, 0.74, 0.36, 0.34))
				_put("sundial", Vector2(s.x * 0.56, s.y * 1.03), minf(s.x * 1.25, s.y * 1.1), Vector2(0.5, 0.5), false, 0.0, Color(0.72, 0.64, 0.58))
			"runes":
				# a red glow behind the title, a skull lantern each side of it
				draw_texture_rect(MenuBackdrop.dot(), Rect2(s.x * 0.04, -s.y * 0.05, s.x * 0.92, s.y * 0.22), false, Color(1.0, 0.1, 0.14, 0.34))
				var sw := clampf(s.x * 0.115, 48.0, 84.0)
				for side in [0.075, 0.925]:
					var c := Vector2(s.x * side, s.y * 0.012 + sw * 0.6)
					draw_texture_rect(MenuBackdrop.dot(), Rect2(c - Vector2(sw, sw) * 1.5, Vector2(sw, sw) * 3.0), false, Color(1.0, 0.18, 0.12, 0.4))
					_put("skull_lantern", c, sw, Vector2(0.5, 0.74), side > 0.5)
			"pillars":
				var cw2 := s.x * 0.17
				var t := _pic("pillar")
				var ph := cw2 * t.get_height() / t.get_width()
				for side in [0.06, 0.94]:
					var x: float = s.x * side - cw2 * 0.5
					var y := s.y * 0.26
					draw_rect(Rect2(x + cw2 * 0.12 + 7.0, y, cw2 * 0.8, s.y - y), Color(0, 0, 0, 0.4))   # its shadow on the wall
					while y < s.y:
						draw_texture_rect(t, Rect2(x, y, cw2, ph + 0.5), false, Color(0.86, 0.8, 0.76))
						y += ph
					var c := Vector2(s.x * side, s.y * 0.26 - cw2 * 0.45)
					draw_texture_rect(MenuBackdrop.dot(), Rect2(c - Vector2(cw2, cw2) * 1.3, Vector2(cw2, cw2) * 2.6), false, Color(1.0, 0.5, 0.15, 0.32))
					_put("pillar_top", Vector2(s.x * side, s.y * 0.26 + cw2 * 0.12), cw2 * 1.04, Vector2(0.5, 1.0))
			"hoard":
				var hw := minf(s.x * 0.74, s.y * 0.5)
				_put("hoard", Vector2(-hw * 0.02, s.y * 0.735), hw, Vector2(0.44, 1.0), false, 0.0, Color(0.95, 0.9, 0.85), Color(0, 0, 0, 0), 0.0)
				_put("hoard", Vector2(s.x + hw * 0.02, s.y * 0.735), hw, Vector2(0.44, 1.0), true, 0.0, Color(0.95, 0.9, 0.85), Color(0, 0, 0, 0), 0.0)
			"oculus":
				# a round hole in the vault onto the night, its light falling through to the floor
				var ow := s.x * 0.62
				var c := Vector2(s.x * 0.5, -s.y * 0.012)
				var sh := _pic("shaft")
				draw_texture_rect(sh, Rect2(c.x - ow * 1.0, c.y + ow * 0.1, ow * 2.0, s.y * 0.8), false, Color(0.75, 0.85, 1.0, 0.3))
				draw_set_transform(c, 0.0, Vector2(1.0, 0.46))
				var nr := ow * 0.375
				draw_texture_rect(_pic("night_round"), Rect2(-nr, -nr, nr * 2.0, nr * 2.0), false)
				draw_texture_rect(_pic("oculus"), Rect2(-ow * 0.5, -ow * 0.5, ow, ow), false, Color(0.8, 0.84, 1.0))
				draw_set_transform(Vector2.ZERO)
			"kelp":
				var kh := s.y * 0.3
				for i in 4:
					var x: float = s.x * float([0.02, 0.13, 0.98, 0.88][i])
					_put("kelp", Vector2(x, s.y * 0.72), kh * float([0.42, 0.32, 0.4, 0.33][i]), Vector2(0.5, 1.0), i % 2 == 0, 0.0, Color(0.72, 0.86, 0.86), Color(0, 0, 0, 0), 0.35)
			"vines":
				var vw := clampf(s.x * 0.3, 110.0, 220.0)
				_put("vines", Vector2(-vw * 0.06, -6.0), vw, Vector2(0.0, 0.0), false, 0.0, Color(0.85, 0.82, 0.95))
				_put("vines", Vector2(s.x + vw * 0.06, -6.0), vw, Vector2(0.0, 0.0), true, 0.0, Color(0.85, 0.82, 0.95))

	## Lantern Night: a paper lantern hung from the ceiling, its middle at `p`.
	func _lantern(p: Vector2, w: float) -> void:
		draw_line(Vector2(p.x, -4.0), p - Vector2(0, w * 0.6), Color(0.14, 0.07, 0.08), 2.5, true)
		draw_texture_rect(MenuBackdrop.dot(), Rect2(p - Vector2(w, w) * 1.7, Vector2(w, w) * 3.4), false, Color(1.0, 0.45, 0.14, 0.38))
		_put("paper_lantern", p, w, Vector2(0.5, 0.45), false, 0.0, Color(1, 1, 1), Color(0, 0, 0, 0), 0.0)
