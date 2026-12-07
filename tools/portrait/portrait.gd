extends SceneTree
## Front and 3/4 portraits of one foe on a plain grey stage (art overhaul: input pictures for
## image-to-3D, and before/after checks). Run:
## godot --path . -s tools/portrait/portrait.gd -- foe=lich out=DIR [kaykitking]
var foe := "lich"
var out := "user://"
var _t := 0
var dist := 8.6
var px := 1024
var elite := ""
var jaw := false   # (opens the Crypt King's jaw for the picture)
var floor_at := 0   # (v708: the floor it rose on, for the places' own bodies: FoeSculpt.FLOOR_BODY)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foe="): foe = a.substr(4)
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("dist="): dist = float(a.substr(5))
		if a.begins_with("px="): px = int(a.substr(3))
		if a.begins_with("elite="): elite = a.substr(6)
		if a == "jaw": jaw = true
		if a.begins_with("floor="): floor_at = int(a.substr(6))

func _process(_d: float) -> bool:
	_t += 1
	if _t == 30:
		_stage()
	if _t == 60:
		_frame()
	if _t == 90:
		_shot("front")
		_cam.position = Vector3(3.2, 2.6, -6.2) * _k * dist / 8.6; _cam.look_at(Vector3(0, _h * 0.5, 0))
	if _t == 96:
		_shot("three")
		_cam.position = Vector3(0, 9.0, -6.0) * _k; _cam.look_at(Vector3(0, _h * 0.45, 0))
	if _t == 102:
		_shot("top")
		return true
	return false

var _cam: Camera3D
var _k := 1.0
var _h := 2.0
var _vp: SubViewport

func _stage() -> void:
	var g = root.get_node_or_null("Game")
	if g and g.get("world"):
		g.world.visible = false
	for c in root.get_children():
		if c is CanvasLayer or c is Control:
			c.visible = false
	_vp = SubViewport.new(); _vp.size = Vector2i(px, px); _vp.own_world_3d = true
	_vp.transparent_bg = false; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.42, 0.45)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.75, 0.75, 0.8); e.ambient_light_energy = 0.9
	env.environment = e; _vp.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -25, 0); sun.light_energy = 1.3; _vp.add_child(sun)
	var fill := DirectionalLight3D.new(); fill.rotation_degrees = Vector3(-20, 150, 0); fill.light_energy = 0.5; _vp.add_child(fill)
	if floor_at > 0 and g:
		g.floor_num = floor_at
	var scr: Script = load("res://scripts/enemies/%s.gd" % foe)
	var n: Node3D = scr.new()
	n.set("team", 1)
	_vp.add_child(n)
	n.call("_setup")
	if elite != "":
		n.call("make_elite", elite)
	n.set_process(false); n.set_physics_process(false)
	if jaw:
		KingJaw.shout(n, 99.0)

	var aabb := _aabb(n)
	_h = max(aabb.size.y, 0.5); _k = _h / 2.4
	print("PORTRAIT ", foe, " h=", _h, " aabb=", aabb)
	_cam = Camera3D.new(); _vp.add_child(_cam); _cam.fov = 30
	_cam.position = Vector3(0, _h * 0.55, -dist * _k); _cam.look_at(Vector3(0, _h * 0.5, 0))

func _frame() -> void:
	var n := _vp.get_child(_vp.get_child_count() - 2)
	var aabb := _aabb(n)
	_h = max(aabb.size.y, 0.5); _k = _h / 2.4
	print("PORTRAIT ", foe, " h=", _h, " aabb=", aabb)
	_cam.position = Vector3(aabb.get_center().x, _h * 0.55, -dist * _k); _cam.look_at(Vector3(aabb.get_center().x, _h * 0.5, 0))

func _aabb(n: Node) -> AABB:
	var box := AABB(); var first := true
	for m in n.find_children("*", "VisualInstance3D", true, false):
		var vi := m as VisualInstance3D
		if not vi.is_visible_in_tree() or vi is Light3D: continue
		var b := vi.global_transform * vi.get_aabb()
		if b.size.length() > 30: continue
		if first: box = b; first = false
		else: box = box.merge(b)
	return box

func _shot(tag: String) -> void:
	var img := _vp.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [out, foe, tag])
