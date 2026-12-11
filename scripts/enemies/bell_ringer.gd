class_name BellRinger
extends Enemy
## The Bell Ringer (version 243, the Frostfall event): a skeleton in a frosted hood with a
## great gold handbell. It keeps back and swings the bell, which glows as it winds up; then
## it rings, and a ring of frost spreads out from it across the hall. The ring can't be
## walked round: get far enough away, or dash through it as it passes (a dash can't be hit).
## Caught by it, you are hurt and chilled.

const EVERY := 4.2
const WIND := 0.8
const ICE := Color(0.55, 0.88, 1.0)
const GOLD := Color(1.0, 0.8, 0.35)

var _ring := 2.2
var _winding := 0.0
var _bell: Hang


func _setup() -> void:
	die_sound = "die_bell"
	init_health(36.0)
	move_speed = 1.7
	contact_damage = 8.0
	radius = 0.5
	center_height = 1.0
	_ring = randf_range(1.8, 3.0)
	var look := bones(Art.SKELETON_MAGE, 2.0, ICE)
	look.hood = true
	look.accent = Color(0.25, 0.4, 0.55)
	look.attack_anim = "Spellcast_Shoot"
	look.hide = ["Skeleton_Mage_Hat"]
	look.shape = {"scale": {"chest": 0.85, "head": 0.9, "upperarm.l": 1.2, "upperarm.r": 1.2, "upperleg.l": 1.4, "upperleg.r": 1.4}}   # (v347: tall and thin)
	look.parts = "yoke"
	make_visual(look)
	_dress()


func display_name() -> String:
	return "Bell Ringer"


static var _bell_mesh: ArrayMesh


func _dress() -> void:
	var skel := Art._find_skeleton(visual)
	if skel == null or skel.find_bone("handslot.r") < 0:
		return
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = "handslot.r"
	_bell = Hang.new()
	att.add_child(_bell)
	var m := MeshInstance3D.new()
	m.mesh = _mesh()
	# (Weave plan wave 2, Dec 11: the new sculpt's hands are empty and it rings this bell again;
	# its swing is the warning that the frost ring is coming.)
	_bell.add_child(m)


## A great gold handbell on a wooden handle, mouth down.
## Weave plan wave 2 (Dec 11): turned on a lathe with a waist, shoulder and flared lip, a dark
## mouth and a clapper, and painted gold that is lit by the room (it glowed flat yellow and
## read as a blob in the new sculpt's hand); a little smaller, to sit in that hand.
static func _mesh() -> ArrayMesh:
	if _bell_mesh:
		return _bell_mesh
	var gold := U.mat(Color(0.93, 0.7, 0.26), 0.45, 0.22)
	var mouth := U.mat(Color(0.16, 0.1, 0.05), 0.9)
	var wood := U.mat(Color(0.35, 0.2, 0.1), 0.8)
	var parts := []
	parts.append([Props._cone(0.04, 0.045, 0.22, 8), Props._xf(Vector3(0, 0.0, 0), Vector3.ONE), wood])
	parts.append([Props._cone(0.06, 0.06, 0.035, 12), Props._xf(Vector3(0, -0.12, 0), Vector3.ONE), gold])
	var prof := [Vector2(0.0, -0.1), Vector2(0.055, -0.105), Vector2(0.082, -0.125), Vector2(0.094, -0.16),
		Vector2(0.098, -0.2), Vector2(0.108, -0.255), Vector2(0.132, -0.31), Vector2(0.168, -0.355),
		Vector2(0.2, -0.385), Vector2(0.218, -0.405), Vector2(0.212, -0.418), Vector2(0.19, -0.415)]
	var body := gold.duplicate() as StandardMaterial3D   # both sides: the turned shell drew nothing culled
	body.cull_mode = BaseMaterial3D.CULL_DISABLED
	parts.append([_lathe(prof, 20), Transform3D.IDENTITY, body])
	parts.append([Props._cone(0.19, 0.19, 0.012, 16), Props._xf(Vector3(0, -0.405, 0), Vector3.ONE), mouth])
	parts.append([Props._sphere(), Props._xf(Vector3(0, -0.44, 0), Vector3.ONE * 0.05), gold])
	_bell_mesh = Props._bake(parts)
	return _bell_mesh


## Weave plan wave 2 (Dec 11): the bell hangs mouth down from the hand whatever the arm does
## (the KayKit moves held it mouth forward, so it read as a flat disc); `swing` rocks it from
## side to side while the Bell Ringer winds up.
class Hang extends Node3D:
	var swing := 0.0

	func _process(_delta: float) -> void:
		var p := get_parent() as Node3D
		if p == null:
			return
		var sc := p.global_basis.get_scale().x
		var fwd := p.global_basis.z
		fwd.y = 0.0
		if fwd.length() < 0.01:
			fwd = Vector3.FORWARD
		global_basis = Basis(fwd.normalized(), swing) * Basis.from_scale(Vector3.ONE * sc)


## Rings round the Y axis through `prof` (Vector2(radius, height), top first).
static func _lathe(prof: Array, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := prof.size()
	for i in m - 1:
		for j in n:
			for q in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
				var k: int = q[0]
				var d: Vector2 = ((prof[mini(k + 1, m - 1)] as Vector2) - (prof[maxi(k - 1, 0)] as Vector2)).normalized()
				var nr := Vector2(-d.y, d.x)
				if nr.x < 0.0:
					nr = -nr
				var a := TAU * float(q[1]) / n
				var p: Vector2 = prof[k]
				st.set_uv(Vector2(float(q[1]) / n, float(k) / (m - 1)))
				st.set_normal(Vector3(cos(a) * nr.x, nr.y, sin(a) * nr.x))
				st.add_vertex(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	st.generate_tangents()   # (the same vertex format as the CylinderMesh parts it is baked with)
	return st.commit()


func _think(hero: Hero, delta: float) -> void:
	var to := hero.global_position - global_position
	to.y = 0.0
	if _winding > 0.0:
		_winding -= delta
		stand(delta)
		face(to, 8.0, delta)
		if _bell:
			_bell.swing = sin(_winding * 26.0) * 0.6
		if randf() < delta * 30.0:
			Fx.magic(center() + Vector3.UP * 0.6, GOLD if randf() < 0.5 else ICE, 1)
		if _winding <= 0.0:
			if _bell:
				_bell.swing = 0.0
			FrostRing.ring(global_position, ICE, kind_name())
		return
	# (bug-fix pass Dec 1: behind a pillar it steps round until the hero can see it, instead of
	# keeping its distance out of reach until the 7 s rescue jumps it out)
	if hidden_from_hero():
		walk(to, delta)
		return
	_ring -= delta
	if to.length() > 8.0:
		walk(to, delta)
	elif to.length() < 5.0:
		walk(-to, delta)
	else:
		stand(delta)
		face(to, 8.0, delta)
	if _ring <= 0.0 and to.length() < 10.0:
		_ring = EVERY + randf() * 0.8
		_winding = WIND
		visual.attack(true)
		Sfx.play("shimmer", 0.5, 1.4)
