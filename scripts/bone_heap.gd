class_name BoneHeap
extends Node3D
## The bones of a skeleton that fell in the Feast Hall (feast_hall.gd). The Glutton walks to
## them, eats them and grows. Step on them first and they are yours: a coin or two, and he
## goes hungry.

const TAKE := 1.05       # how near the hero takes them
const RISE := 0.25
const BIG := 1.25
const LAST := 14.0

static var all: Array[BoneHeap] = []

var claimed := false     # he is eating this one now
var _t := 0.0
var _bones: MeshInstance3D
var _ring: MeshInstance3D


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func _ready() -> void:
	_bones = MeshInstance3D.new()
	_bones.mesh = FeastHall.part("FBones")
	_bones.material_override = FeastHall.sheet()
	_bones.rotation.y = randf() * TAU
	_bones.scale = Vector3.ONE * 0.01
	add_child(_bones)
	# (a warm ring on the boards, so it reads as something to go to, never as a warning)
	_ring = U.floor_quad(self, Vector2(2.1, 2.1), _ring_mat(), Vector3(0, 0.035, 0))


static var _mat: ShaderMaterial

static func _ring_mat() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float beat = 0.5 + 0.5 * sin(TIME * 4.0);
	float ring = smoothstep(0.07, 0.0, abs(r - 0.8)) * (0.45 + 0.55 * step(0.5, fract(a * 6.0 / 6.2832 + TIME * 0.25)));
	float pool = smoothstep(0.8, 0.0, r) * (0.2 + 0.12 * beat);
	ALBEDO = vec3(1.0, 0.74, 0.32) * (ring * 0.8 + pool);
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / RISE, 0.0, 1.0)
	_bones.scale = Vector3.ONE * lerpf(0.01, 1.0, 1.0 - pow(1.0 - k, 3.0)) * (BIG if _t < LAST - 2.0 else BIG * clampf((LAST - _t) * 0.5, 0.01, 1.0))
	if _t >= LAST and not claimed:
		queue_free()
		return
	var hero := Game.hero
	if _t < 0.45 or hero == null or hero.dead or Game.state != Game.State.PLAYING:
		return
	var d := hero.global_position - global_position
	d.y = 0.0
	if d.length() < TAKE:
		_take()


## The hero got here first.
func _take() -> void:
	Pickup.drop_coins(global_position, FeastHall.HEAP_COINS)
	Fx.bone_chunks(global_position + Vector3.UP * 0.2, 5)
	Fx.glints(global_position + Vector3.UP * 0.5, Color(1.0, 0.82, 0.4), 6)
	Sfx.play("chomp", 0.5, 1.35)
	var g := EventHall.foe as Glutton if is_instance_valid(EventHall.foe) else null
	if claimed and g != null:
		g.robbed()
	queue_free()


## He ate it.
func eaten() -> void:
	Fx.bone_chunks(global_position + Vector3.UP * 0.4, 6)
	queue_free()
