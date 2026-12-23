class_name DragonShow
extends Node3D
## Ninelink, the bone dragon, on show and not in a fight: whole on the Dragon Hunt card, and in
## the opening of Lantern Night, where it flies in over the roofs and rears up (HuntStage,
## EventLaunch). The fight's own pieces (BoneDragon.part) laid along a line in the air, each
## link facing the next. It faces +Z, the way a camera looks at it.

## The line it rests on, its tail's end first and its head last.
const REST := [Vector3(-2.0, 2.3, -1.6), Vector3(-1.55, 0.95, -1.0), Vector3(-0.25, 0.5, 0.05), Vector3(1.2, 0.8, 0.05),
	Vector3(1.75, 1.8, -0.7), Vector3(0.85, 2.7, -1.25), Vector3(-0.55, 3.0, -1.1), Vector3(-0.85, 3.75, -0.35), Vector3(-0.05, 3.85, 0.75)]
## ...and the way it flies there from far over the city.
const FLIGHT := [Vector3(7.0, 12.0, -52.0), Vector3(-5.0, 9.0, -34.0), Vector3(1.0, 5.4, -19.0), Vector3(4.2, 3.4, -11.0),
	Vector3(0.6, 2.6, -5.8), Vector3(-2.6, 3.2, -3.6)]

## 0 far away .. 1 at rest, reared up.
var at := 1.0
## Seconds its jaws stay wide open.
var roar := 0.0
var _line := Curve3D.new()
var _bits: Array[Node3D] = []
var _back: PackedFloat32Array = []
var _head: Node3D
var _jaw: Node3D
var _open := 0.12
var _t := 0.0


func _init(flies := false) -> void:
	var pts: Array = (FLIGHT if flies else [REST[0] + Vector3(-0.2, 1.4, -0.5)]) + REST
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var hand := (b - a) / 6.0
		_line.add_point(pts[i], -hand, hand)
	var skin := LanternDress.sheet(false, "dragon")
	_head = Node3D.new()
	add_child(_head)
	_mesh(_head, "Head", skin, Vector3.ZERO, BoneDragon.HEAD_K)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, 0.14, -0.06) * BoneDragon.HEAD_K
	_head.add_child(_jaw)
	_mesh(_jaw, "Jaw", skin, Vector3.ZERO, BoneDragon.HEAD_K)
	var back := 1.12
	var n := BoneDragon.LINKS
	for i in n:
		var k := BoneDragon.LINK_K * lerpf(1.0, 0.66, float(i) / (n - 1))
		var l := Node3D.new()
		add_child(l)
		_mesh(l, "Link", skin, Vector3.ZERO, k)
		if i == 1 or i == 5:
			_mesh(l, "Legs", skin, Vector3.ZERO, k)
		if i == n - 1:
			_mesh(l, "Tail", skin, Vector3(0, 0.05, -0.62) * k, k * 1.1)
		_bits.append(l)
		_back.append(back)
		back += 0.93 * BoneDragon.LINK_K * lerpf(1.0, 0.7, float(i) / (n - 1))
	_place()


func _mesh(parent: Node3D, part: String, skin: Material, p: Vector3, k: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoneDragon.part(part)
	mi.material_override = skin
	mi.position = p
	mi.scale = Vector3.ONE * k
	parent.add_child(mi)


func _process(delta: float) -> void:
	_t += delta
	roar = maxf(0.0, roar - delta)
	_open = move_toward(_open, 0.68 if roar > 0.0 else 0.13 + 0.07 * sin(_t * 1.7), delta * 4.5)
	_place()


func _place() -> void:
	var long := _line.get_baked_length()
	var s := lerpf(4.0, long, clampf(at, 0.0, 1.0))
	var still := smoothstep(0.86, 1.0, at)
	var p := _line.sample_baked(s, true)
	var sway := Vector3(0.12 * sin(_t * 0.8), 0.07 * sin(_t * 1.3), 0.06 * sin(_t * 1.0)) * still
	_head.position = p + sway
	var way := (p - _line.sample_baked(maxf(s - 0.4, 0.0), true)).normalized()
	var look := way.lerp(Vector3(0.14 * sin(_t * 0.6), -0.2 + 0.05 * sin(_t * 1.1), 1.0).normalized(), still).normalized()
	_head.basis = Basis.looking_at(look, Vector3.UP, true) * Basis(Vector3.BACK, 0.07 * sin(_t * 0.9))
	_head.rotation.x -= 0.2 * smoothstep(0.0, 0.5, roar)
	_jaw.rotation.x = _open
	var ahead := _head.position
	for i in _bits.size():
		var l := _bits[i]
		var q := _line.sample_baked(maxf(s - _back[i], 0.0), true)
		var wave := sin(_t * 1.9 - i * 0.75)
		q += Vector3(0.05 * wave, 0.07 * sin(_t * 1.5 - i * 0.6), 0.0) + sway * maxf(0.0, 1.0 - i * 0.3)
		l.position = q
		var d := ahead - q
		if d.length_squared() > 0.0001:
			var up := Vector3.UP if absf(d.normalized().y) < 0.96 else Vector3.BACK
			l.basis = Basis.looking_at(d.normalized(), up, true) * Basis(Vector3.BACK, 0.1 * wave)
		ahead = q
