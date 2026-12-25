class_name LightScene
extends SubViewportContainer
## The picture a one-week event's screen opens on (build 975, Jesse's third pick for Bone Feast:
## "a screen that opens on a picture"). It was four lists of words on the menu's purple wall.
##
## "feast" is the Glutton himself, alive at the head of his table: he eats, his jaw goes, the
## stew glows in his ribs, the candles flicker. Built from the feast hall's own pieces
## (FeastHall, Glutton), only while the screen is open, and gone with it.

const WALL := Color(0.52, 0.36, 0.33)
const WINE := Color(0.34, 0.035, 0.075)

var kind := "feast"
var _vp: SubViewport
var _cam: Camera3D
var _root: Node3D
var _flames: Array[OmniLight3D] = []
var _wall: StandardMaterial3D
var _t := randf() * 10.0


func _init(what := "feast") -> void:
	kind = what
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_2X if Game.graphics_level > 0 else Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.016, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.46, 0.5)
	env.ambient_light_energy = 0.42
	_cam.environment = env
	_vp.add_child(_cam)
	_root = Node3D.new()
	_vp.add_child(_root)
	_feast()


func _ready() -> void:
	resized.connect(_frame)
	_frame()


## The whole of him over the near end of the table, his head just under the event's name. The
## name takes a bigger share of a wide, low picture (an open foldable), so he stands lower there.
func _frame() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var low := clampf((size.x / size.y - 1.2) / 0.9, 0.0, 1.0)
	_cam.look_at_from_position(Vector3(0.0, 3.2, lerpf(8.5, 8.3, low)), Vector3(0.0, lerpf(2.32, 2.98, low), 0.0))


func _feast() -> void:
	# him, on his throne at the head of the table
	FeastHall.put(_root, "FThrone", Vector3(0, 0, -0.75), 1.45)
	var him := Glutton.Seated.new()
	_root.add_child(him)
	him.position = Vector3(0, 0.02, 0.0)
	# the table, laid
	var c := Room.CELL
	for i in 4:
		FeastHall.put(_root, "FTable", Vector3(0, 0, 1.75 + i * c))
	FeastHall.put(_root, "FTableEnd", Vector3(0, 0, 1.75 - c * 0.5))
	var top := 0.8
	for d: Array in [["FRoast", 0.0, 1.85, 1.15, 0.5], ["FCake", -0.36, 2.75, 0.8, 0.0], ["FCheese", 0.38, 2.7, 0.95, 2.6], ["FBread", 0.05, 3.5, 0.95, 0.4],
			["FCandle", -0.42, 1.62, 0.95, 0.3], ["FCandle", 0.42, 1.62, 0.95, 1.1], ["FCandle", 0.0, 2.95, 0.8, 0.7],
			["FGoblet", -0.5, 2.2, 1.0, 0.0], ["FGoblet", 0.52, 2.2, 1.0, 0.0], ["FPlate", -0.46, 3.3, 0.95, 0.0], ["FPlate", 0.5, 3.35, 0.95, 0.0]]:
		FeastHall.put(_root, d[0], Vector3(d[1], top, d[2]), d[3], d[4])
	for s: float in [-1.0, 1.0]:
		FeastHall.put(_root, "FChair", Vector3(s * 1.0, 0, 2.5), 1.0, -s * PI * 0.5 + s * 0.15)
		FeastHall.put(_root, "FKegs", Vector3(s * 2.75, 0, -0.9), 1.25, -s * 0.5)
		FeastHall.put(_root, "FBanner", Vector3(s * 1.75, 2.75, -1.72), 1.35)
	# the hall behind him: planks, the crypt's stone and two oak posts
	var post := FeastHall.post()
	for s: float in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = post
		p.position = Vector3(s * 3.05, 0, -1.3)
		p.scale = Vector3(1, 1.5, 1)
		_root.add_child(p)
	_wall = StandardMaterial3D.new()
	_wall.albedo_color = WALL * 0.35
	_wall.roughness = 0.9
	_wall.uv1_scale = Vector3(3.0, 2.0, 1.0)
	_flat(Vector2(12, 8), Vector3(0, 3.2, -1.85), 0.0, _wall)
	_flat(Vector2(12, 12), Vector3(0, 0, 3.0), -PI * 0.5, U.mat(Color(0.17, 0.085, 0.045), 0.85))
	_flat(Vector2(2.7, 12), Vector3(0, 0.01, 3.0), -PI * 0.5, U.mat(WINE, 0.95))
	# candlelight on his face from the table, and a glow behind him that lifts him off the wall
	_candle(Vector3(-0.75, 1.75, 1.9), Color(1.0, 0.66, 0.34), 2.3, 4.2)
	_candle(Vector3(0.75, 1.75, 1.9), Color(1.0, 0.62, 0.3), 2.3, 4.2)
	_candle(Vector3(0, 2.6, -1.0), Color(1.0, 0.42, 0.2), 2.6, 3.4)
	_candle(Vector3(0, 1.7, 3.6), Color(1.0, 0.72, 0.42), 1.5, 3.2)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-42), deg_to_rad(-28), 0)
	key.light_energy = 0.75
	key.light_color = Color(1.0, 0.9, 0.8)
	_root.add_child(key)


func _flat(sz: Vector2, at: Vector3, tilt: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	mi.material_override = mat
	mi.position = at
	mi.rotation.x = tilt
	_root.add_child(mi)


func _candle(at: Vector3, col: Color, energy: float, far: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = far
	l.set_meta("e", energy)
	_root.add_child(l)
	_flames.append(l)


func _process(delta: float) -> void:
	_t += delta
	for i in _flames.size():
		_flames[i].light_energy = float(_flames[i].get_meta("e")) * (0.9 + 0.07 * sin(_t * 7.0 + i * 2.1) + 0.05 * sin(_t * 17.0 + i * 4.7))
	if _wall.albedo_texture == null:
		var pair := MenuBackdrop.place_wall("crypt")   # (from storage: it comes up a moment later)
		if not pair.is_empty():
			_wall.albedo_texture = pair[0]
			_wall.normal_enabled = true
			_wall.normal_texture = pair[1]
			_wall.albedo_color = WALL
