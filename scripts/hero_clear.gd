extends Node
## Version 442 (road to 9.5, rebuild 3, "the hero is always found"): any skeleton standing
## between the camera and the hero turns see-through, so the hero shows in their real
## colours through it (the old answer drew the hidden hero over the crowd as a flat figure,
## which critics kept reading as a pale ghost or a jumble). Bosses keep the drawn figure:
## a half-gone boss reads as broken.

const Sight = preload("res://scripts/sight.gd")
const NEAR := 4.5          # only skeletons this close to the hero (metres) are tested
const IN_FRONT := 0.3      # metres nearer the camera than the hero, to count as in front
const HOLD := 0.3          # stays see-through this long after it stops covering the hero
const STEP_TIME := 0.06    # one fade step (3 steps in or out)

const CLOSE := 1.3         # v512: pressed against the hero (metres), half see-through
const FULL := 3            # see-through steps (CharacterVisual.THIN_ALPHA): most
const TARGET := 2          # the one being hit, when it covers the hero
const HALF := 1            # one pressed close on the camera's side

var _held := {}            # enemy -> seconds left see-through
var _cap := {}             # enemy -> how far it last faded
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t < STEP_TIME:
		return
	var dt := _t
	_t = 0.0
	var h := Game.hero
	var cam := get_viewport().get_camera_3d()
	var on := {}
	if h != null and is_instance_valid(h) and not h.dead and cam != null and Game.loading == "":
		var hb := _box(cam, h.global_position, 1.85, 0.5)
		# Version 448 (review of 446, fix 3): only a skeleton really in front, 0.3 m or more
		# nearer the camera than the hero's middle. (From 442 to 447 "in front" reached half a
		# metre BEHIND the hero, so the skeleton beside the hero, the one being hit, went pale
		# and on Low graphics turned into a grey smear.)
		var hd0 := cam.global_position.distance_squared_to(h.global_position + Vector3.UP * 0.9)
		var hd := pow(maxf(sqrt(hd0) - IN_FRONT, 0.0), 2.0)
		for a in Actor.all:
			var en := a as Enemy
			if en == null or en.is_boss or en.dead or en.visual == null or not en.is_visible_in_tree():
				continue
			if en.global_position.distance_squared_to(h.global_position) > NEAR * NEAR:
				continue
			if not hb.intersects(_drawn_box(cam, en)):
				continue
			if en is HallFoe:
				# (build 984: the Glutton and the Bone Stag are as big as bosses, and faded away
				# whenever they stood near the hero, even caught in a tree with their backs open:
				# they fade only when they truly hide the hero, and only half)
				if _covers(cam.global_position, h.global_position, en):
					on[en] = HALF
				continue
			var ed := cam.global_position.distance_squared_to(en.global_position + Vector3.UP * 0.9)
			if ed < hd:
				on[en] = FULL
			elif _covers(cam.global_position, h.global_position, en):
				# One beside the hero whose own body (a helmet, a crystal back) truly covers
				# the hero's chest and head fades too. Version 512 (review of 509, fix 1: the
				# hero lost in piles): the one being hit fades as well when it truly covers the
				# hero, only less far, so its hit flash still reads.
				on[en] = TARGET if en == h._target else FULL
			elif ed < hd0 and en.global_position.distance_squared_to(h.global_position) < CLOSE * CLOSE:
				# Version 512: any skeleton pressed up against the hero on the camera's side
				# goes half see-through, so the hero's outline never breaks up in a pile.
				on[en] = HALF
	for en in on:
		_held[en] = HOLD
		_cap[en] = on[en]
	for en in _held.keys():
		if not is_instance_valid(en) or en.dead or en.visual == null:
			if is_instance_valid(en) and en.visual != null:
				en.visual.set_thin(0)
			_held.erase(en)
			_cap.erase(en)
			continue
		var v: CharacterVisual = en.visual
		if on.has(en):
			var cap: int = on[en]
			if v.see_through > cap:
				v.set_thin(v.see_through - 1)
			elif v.see_through < cap:
				# (v512: one that covers the hero goes two steps at once, so the hero is never
				# lost for the first moments of the fade)
				v.set_thin(maxi(v.see_through + 1, mini(cap, 2)), Sight.body_parts(en) + _hung_parts(en))
		else:
			_held[en] -= dt
			if _held[en] <= 0.0:
				v.set_thin(v.see_through - 1)
				if v.see_through == 0:
					_held.erase(en)
					_cap.erase(en)


## True when the skeleton's meshes lie on the camera's line to the hero's chest AND head.
static func _covers(cam: Vector3, at: Vector3, en: Enemy) -> bool:
	var parts := Sight.body_parts(en)
	for y: float in [0.6, 1.25]:
		var hit := false
		for m: MeshInstance3D in parts:
			if Sight.blocks(m, cam, at + Vector3.UP * y):
				hit = true
				break
		if not hit:
			return false
	return true


## Pieces hung on the skeleton itself rather than its body (an elite's crown, halo, signs).
static func _hung_parts(en: Enemy) -> Array:
	var out: Array = []
	for c in en.get_children():
		if c == en.visual or not (c is Node3D):
			continue
		for m in (c as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh != null and mi.is_visible_in_tree() and mi.layers != 0 and (mi.global_transform * mi.get_aabb()).end.y > 0.15:
				out.append(mi)
	return out


## Where a skeleton's meshes (body, weapon, hat; not its floor marks) cover the screen.
static func _drawn_box(cam: Camera3D, en: Enemy) -> Rect2:
	var r := Rect2()
	for m: MeshInstance3D in Sight.body_parts(en):
		var bb := m.global_transform * m.get_aabb()
		for i in 8:
			var p := cam.unproject_position(bb.get_endpoint(i))
			r = Rect2(p, Vector2.ZERO) if r.size == Vector2.ZERO and r.position == Vector2.ZERO else r.expand(p)
	return r


## A body's box on screen: from its feet up `tall` metres, `wide` times its height across.
static func _box(cam: Camera3D, at: Vector3, tall: float, wide: float) -> Rect2:
	var feet := cam.unproject_position(at)
	var head := cam.unproject_position(at + Vector3.UP * tall)
	var px := maxf(feet.y - head.y, 8.0)
	return Rect2(Vector2(feet.x - px * wide * 0.5, head.y), Vector2(px * wide, px))
