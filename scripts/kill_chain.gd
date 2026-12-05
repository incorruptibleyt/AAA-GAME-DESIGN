extends Node3D
## Version 574 (review of 567, fix 2): the Bone Chain you can see.
##
## The game is called Bone Chain, but all 11 critics who checked found no chain anywhere in
## a fight: the chain was a number ("x1.1") and a fuse bar. Now every kill that keeps the
## chain going throws a real chain of bone links from the last kill to this one. The links
## snap out one after another along a raised arc, glow in the chain's colour (bone, then
## gold, then red-hot), hold for a moment, then break apart and drop. One draw per chain
## (a MultiMesh of oval links, each turned a quarter from the last like a real chain).

const LINK_LEN := 0.4        # metres between links
const MAX_LINKS := 34
const LOW_LINKS := 16
const SNAP_TIME := 0.16       # the whole chain snaps out in this long
const HOLD := 0.55
const BREAK := 0.45
const LIFT := 0.85            # how high the middle of the arc rides (plus a little per metre)
const MAX_SPAN := 13.0        # longer jumps aren't drawn (a kill across the room)
const LIVE_MAX := 3   # (v663: was 4)

static var _mesh: Mesh
static var _mats := {}
static var _live: Array = []

var _mm: MultiMeshInstance3D
var _pts: Array = []          # [Transform3D] at rest
var _drop: Array = []         # [Vector3] how each link falls when the chain breaks
var _t := 0.0


## A chain from `from` to `to` (world positions of the two kills), in the colour of `mult`.
static func link(from: Vector3, to: Vector3, mult: float) -> void:
	var world: Node = Game.world
	if world == null or not is_instance_valid(world):
		return
	var span := from.distance_to(to)
	if span < 0.6 or span > MAX_SPAN:
		return
	_live = _live.filter(func(c): return is_instance_valid(c))
	while _live.size() >= LIVE_MAX:
		var old: Node = _live.pop_front()
		old.queue_free()
	var c: Node3D = load("res://scripts/kill_chain.gd").new()
	world.add_child(c)
	c._build(from, to, mult)
	_live.append(c)


static func _link_mesh() -> Mesh:
	if _mesh == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.085
		t.outer_radius = 0.17
		t.rings = 10
		t.ring_segments = 6
		_mesh = t
	return _mesh


## Bone links lit from inside in the chain's colour (cached per colour step).
static func _mat(mult: float) -> StandardMaterial3D:
	var step := roundi(clampf(mult, 1.0, 4.0) * 4.0)
	if not _mats.has(step):
		var col := ChainSpine.color_for(step / 4.0)
		var m := StandardMaterial3D.new()
		# (Version 663, re-review of 662: under x1.5 the links glowed bone-white, brighter than
		# the hero, and read as a string of zeros: now old bone, lit only a little, warming to
		# a glow as the chain climbs to gold and red-hot)
		var heat := clampf((step / 4.0 - 1.5) / 1.5, 0.0, 1.0)
		m.albedo_color = Color(0.72, 0.64, 0.5).lerp(col, 0.35 + 0.2 * heat)
		m.roughness = 0.7
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = lerpf(0.25, 1.3, heat)
		m.rim_enabled = true
		m.rim = lerpf(0.2, 0.6, heat)
		_mats[step] = m
	return _mats[step]


func _build(from: Vector3, to: Vector3, mult: float) -> void:
	var span := from.distance_to(to)
	var low: bool = Game.graphics_level <= 0
	var n := clampi(int(span / LINK_LEN), 3, LOW_LINKS if low else MAX_LINKS)
	var a := from + Vector3(0, 0.55, 0)
	var b := to + Vector3(0, 0.55, 0)
	var lift := LIFT + span * 0.06
	# Version 663 (re-review of 662: "the Knight sits under a band of white bone rings reading
	# like 0000, brighter than he is"): links that would be drawn over the hero are left out,
	# so the chain runs behind them.
	var cam: Camera3D = get_viewport().get_camera_3d()
	var hero = Game.hero
	var hc := Vector2.INF
	var hr := Vector2.ONE
	if cam != null and hero != null and is_instance_valid(hero):
		var feet := cam.unproject_position(hero.global_position)
		var head := cam.unproject_position(hero.global_position + Vector3.UP * 1.9)
		hc = (feet + head) * 0.5
		var hh := absf(feet.y - head.y) * 0.5 + 8.0
		hr = Vector2(hh * 0.8, hh)
	var prev := a
	for i in n + 1:
		var u := float(i) / float(n)
		var p := a.lerp(b, u) + Vector3(0, 4.0 * u * (1.0 - u) * lift, 0)
		if i > 0 and hc.is_finite() and ((cam.unproject_position((prev + p) * 0.5) - hc) / hr).length() < 1.0:
			prev = p
			continue
		if i > 0:
			var mid := (prev + p) * 0.5
			var dir := (p - prev).normalized()
			var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
			# (v663: every other link faces the camera, open, and the next is edge-on to it, a
			# bar: from the game's camera both lay open and the chain read as "0000")
			if cam != null:
				var to_cam := (cam.global_position - mid).normalized()
				var side := to_cam - dir * to_cam.dot(dir)
				if side.length() > 0.2:
					up = side.normalized()
			var basis := Basis.looking_at(dir, up)
			if i % 2 == 0:
				basis = basis * Basis(Vector3.FORWARD, PI * 0.5)
			basis = basis.scaled(Vector3(1.0, 1.0, 1.4))
			_pts.append(Transform3D(basis, mid))
			_drop.append(Vector3(randf_range(-1.2, 1.2), randf_range(1.0, 2.6), randf_range(-1.2, 1.2)))
		prev = p
	if _pts.is_empty():
		set_process(false)
		queue_free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _link_mesh()
	mm.instance_count = _pts.size()
	mm.visible_instance_count = 0
	for i in _pts.size():
		mm.set_instance_transform(i, _pts[i])
	_mm = MultiMeshInstance3D.new()
	_mm.multimesh = mm
	_mm.material_override = _mat(mult)
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mm)


func _process(delta: float) -> void:
	_t += delta
	var mm := _mm.multimesh
	var n := _pts.size()
	if _t < SNAP_TIME:
		mm.visible_instance_count = clampi(int(ceil(_t / SNAP_TIME * n)), 1, n)
		return
	mm.visible_instance_count = n
	if _t < SNAP_TIME + HOLD:
		return
	var k := (_t - SNAP_TIME - HOLD) / BREAK
	if k >= 1.0:
		queue_free()
		return
	# Breaking: each link lets go a little after the one before it, tumbles and shrinks.
	for i in n:
		var ki := clampf(k * 1.6 - float(i) / float(n) * 0.6, 0.0, 1.0)
		if ki <= 0.0:
			continue
		var t: Transform3D = _pts[i]
		var v: Vector3 = _drop[i]
		var off := Vector3(v.x * ki, v.y * ki - 7.0 * ki * ki, v.z * ki) * 0.5
		var s := 1.0 - ki
		var bt := Transform3D(t.basis.rotated(Vector3(v.z, 0, -v.x).normalized() if v.length() > 0.01 else Vector3.UP, ki * 3.0).scaled(Vector3.ONE * maxf(s, 0.01)), t.origin + off)
		mm.set_instance_transform(i, bt)
