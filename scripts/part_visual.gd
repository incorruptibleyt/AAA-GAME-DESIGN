class_name PartVisual
extends CharacterVisual
## A body built from sculpted pieces with no skeleton inside (Lantern Night's bone dragon and
## its links): it has the skeletons' hit flash, outline, flinch and stagger, and nothing plays.
## `lift` carries the height and the lean of a body that flies, under the flinch.

var lift: Node3D


## Wears `parts`: [mesh, material, position, scale, turn] each. Returns the pieces.
func wear(parts: Array) -> Array[MeshInstance3D]:
	lift = Node3D.new()
	add_child(lift)
	_model = Node3D.new()
	_model.rotation.y = PI   # (the sculpts face +Z; our "forward" is -Z)
	lift.add_child(_model)
	_anim = AnimationPlayer.new()   # (empty: the base class then never plays its placeholder bob)
	_model.add_child(_anim)
	var out: Array[MeshInstance3D] = []
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.material_override = p[1]
		mi.position = p[2]
		mi.scale = Vector3.ONE * float(p[3])
		mi.rotation.y = float(p[4]) if p.size() > 4 else 0.0
		_model.add_child(mi)
		out.append(mi)
	_collect_meshes(_model)
	_set_flash(false)
	return out


## Fewer or other pieces now (a tail moves up to the next link).
func refit() -> void:
	_meshes.clear()
	_outline_set.clear()
	_collect_meshes(_model)
	_set_flash(false)


## It bursts: no fall, no caving in (its own code throws the bones).
func crumble() -> void:
	if _dead:
		return
	_dead = true
	_end_flinch()
	_set_flash(false)
	visible = false


func die() -> void:
	if _dead:
		return
	_dead = true
	_end_flinch()
	if _punch_tw and _punch_tw.is_valid():
		_punch_tw.kill()
	_set_flash(false)
