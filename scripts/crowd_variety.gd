class_name CrowdVariety
extends RefCounted
## Version 577 (12-critic review of 567, fix 5, "crowds of clones"): every critic saw rows of
## identical skeletons, the same horned skull on the same body, floor after floor. Each
## common skeleton now comes out of the floor a little different from the one beside it:
## - its own size (a runt, a big one, most in between) and build (stocky or lanky),
## - a smaller skull on most (the sculpts read as bobbleheads from the run camera),
## - its own stance: a cocked head, a lean, a hunch, a quicker or slower step (enemy.gd _liven),
## - its bones a shade older or fresher,
## - and most carry one thing of their own: a rusty blade through the back, arrows from an
##   old fight, a shoulder plate, a shackle with its chain, a candle stub on the skull, a rag
##   of a cape.
## Bosses and elites keep their own bodies: make_elite() calls undo() (an elite's sculpt also
## hides the extras).

const EXTRAS := ["blade", "arrows", "pauldron", "shackle", "candle", "rag", "banner", "banner"]
## How much bigger the extras are drawn than first built (v577 check: too small from the run camera).
const EXTRA_SIZE := 1.5
const EXTRA_CHANCE := 0.8

static var _mats := {}


static func _m(key: String) -> Material:
	if not _mats.has(key):
		match key:
			"rust": _mats[key] = U.mat(Color(0.5, 0.22, 0.12), 0.75)
			"iron": _mats[key] = U.mat(Color(0.3, 0.3, 0.34), 0.45)
			"iron_dark": _mats[key] = U.mat(Color(0.13, 0.12, 0.13), 0.5)
			"leather": _mats[key] = U.mat(Color(0.36, 0.22, 0.12), 0.85)
			"shaft": _mats[key] = U.mat(Color(0.5, 0.36, 0.2), 0.85)
			"fletch": _mats[key] = U.mat(Color(0.75, 0.16, 0.12), 0.7, 0.2)
			"wax": _mats[key] = U.mat(Color(0.92, 0.86, 0.66), 0.8, 0.15)
			"flame": _mats[key] = U.unlit(Color(1.0, 0.7, 0.25))
			"rag": _mats[key] = U.mat(Color(0.3, 0.12, 0.1), 0.95)
			"rag_edge": _mats[key] = U.mat(Color(0.2, 0.08, 0.07), 0.95)
			"flag_a": _mats[key] = U.mat(Color(0.62, 0.1, 0.12), 0.9)
			"flag_b": _mats[key] = U.mat(Color(0.12, 0.3, 0.55), 0.9)
			"flag_c": _mats[key] = U.mat(Color(0.75, 0.55, 0.15), 0.9)
			"skull": _mats[key] = U.mat(Color(0.88, 0.84, 0.74), 0.8)
	return _mats[key]


## Makes `e` (a common skeleton just built by Enemy.create) its own skeleton.
static func vary(e: Enemy) -> void:
	if e.is_boss or e.visual == null or e.visual._model == null:
		return
	var skel := Art._find_skeleton(e.visual._model)
	if skel == null or skel.find_bone("head") < 0 or skel.find_bone("chest") < 0:
		return   # (bats, spores and the like: no skeleton to vary)
	var r := RandomNumberGenerator.new()
	r.randomize()
	# Size: one in six a runt, one in six a big one, the rest in between.
	var roll := r.randf()
	var k := r.randf_range(0.76, 0.84) if roll < 0.18 else (r.randf_range(1.14, 1.24) if roll > 0.82 else r.randf_range(0.9, 1.08))
	# Build: stocky, lanky or plain.
	var build := r.randi() % 3
	var w := 1.1 if build == 0 else (0.92 if build == 1 else 1.0)
	var h := 0.94 if build == 0 else (1.07 if build == 1 else 1.0)
	e.visual.scale *= Vector3(k * w, k * h, k * w)
	e.center_height *= k * h
	e.set_meta("vary_scale", Vector3(k * w, k * h, k * w))
	# Stance (read each frame by Enemy._liven).
	e._gait = r.randf_range(0.82, 1.2)
	e._lean = r.randf_range(-0.12, 0.12)
	e._hunch = r.randf_range(0.0, 0.16) if r.randf() < 0.5 else 0.0
	# Bones: a smaller skull on most, the chest a touch broad or narrow, the head cocked.
	var shape := _shape_of(skel)
	var head := skel.find_bone("head")
	var hk := r.randf_range(0.8, 0.94) if r.randf() < 0.75 else 1.0
	var old: Vector3 = shape.scales.get(head, Vector3.ONE)
	shape.scales[head] = old * Vector3(hk, hk, hk)
	var tilt := Vector3(r.randf_range(-6.0, 10.0), r.randf_range(-14.0, 14.0), r.randf_range(-14.0, 14.0))
	if not shape.turns.has(head):
		shape.turns[head] = Quaternion.from_euler(tilt * (PI / 180.0))
	_age(e.visual._model, r)
	# Version 637 (review of 609, art 2): the place it rose in, on its head and in its colours
	if Game.event == "" and not Floors.lobby and PlaceDress.dress(e):
		e.visual.rescan_meshes()
	if r.randf() < EXTRA_CHANCE:
		var pick := _free_extra(skel, r)
		if pick != "":
			_extra(skel, pick, r)
			e.visual.rescan_meshes()


static func _shape_of(skel: Skeleton3D) -> BodyShape:
	for c in skel.get_children():
		if c is BodyShape:
			return c
	var m := BodyShape.new()
	skel.add_child(m)
	return m


## Older or fresher bones: each skeleton's colours a shade lighter or darker, warmer or cooler.
## Version 584 (review of 582, fix 1): the tinted copies are kept here (5 shades x 3 warmths
## per bone material) and shared, not one fresh copy per skeleton. Fresh copies were freed while
## the renderer still used them ("Parameter material is null" in every run since v577), and
## each one was another material for the phone to draw.
static var _aged := {}

## (hard-pass fix 1c) Lets go of the tinted copies (FoeSculpt.forget, at a new floor).
static func forget() -> void:
	_aged.clear()


static func _age(model: Node, r: RandomNumberGenerator) -> void:
	var vi := r.randi() % 5
	var wi := r.randi() % 3
	var v: float = [0.76, 0.84, 0.92, 0.99, 1.05][vi]
	var warm: float = [-0.09, 0.01, 0.11][wi]
	var mul := Color(v * (1.0 + warm), v, v * (1.0 - warm))
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.visible or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is StandardMaterial3D:
				var key := "%d|%d|%d" % [m.get_instance_id(), vi, wi]
				var sm: StandardMaterial3D = _aged.get(key)
				if sm == null:
					sm = (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					sm.albedo_color = Color(sm.albedo_color.r * mul.r, sm.albedo_color.g * mul.g, sm.albedo_color.b * mul.b, sm.albedo_color.a)
					_aged[key] = sm
					_aged["src" + key] = m   # (holds the source too, so its id is never reused)
				mi.set_surface_override_material(i, sm)


## One extra that doesn't fight with what the skeleton already wears (a hat, a quiver).
static func _free_extra(skel: Skeleton3D, r: RandomNumberGenerator) -> String:
	var worn := {}
	for c in skel.get_children():
		if c is BoneAttachment3D and (c as BoneAttachment3D).get_child_count() > 0:
			worn[(c as BoneAttachment3D).bone_name] = true
	var ok := []
	for x: String in EXTRAS:
		match x:
			"candle":
				if not worn.has("head"):
					ok.append(x)
			"blade", "arrows", "rag", "banner":
				if not worn.has("chest"):
					ok.append(x)
			"pauldron":
				if not worn.has("upperarm.l") and not worn.has("upperarm.r"):
					ok.append(x)
			_:
				ok.append(x)
	return "" if ok.is_empty() else str(ok[r.randi() % ok.size()])


static func _on(skel: Skeleton3D, bone: String) -> Node3D:
	if skel.find_bone(bone) < 0:
		return null
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = bone
	var n := Node3D.new()
	att.add_child(n)
	return n


static func _extra(skel: Skeleton3D, kind: String, r: RandomNumberGenerator) -> void:
	var side := 1.0 if r.randf() < 0.5 else -1.0
	var s := ".l" if side > 0.0 else ".r"
	var n: Node3D = null
	match kind:
		"blade":
			# A broken sword run through its back, the hilt standing up over a shoulder.
			n = _on(skel, "chest")
			if n == null:
				return
			n.position = Vector3(0.12 * side, 0.2, -0.22)
			n.rotation = Vector3(-0.45, 0.0, -0.4 * side)
			U.box(n, Vector3(0.09, 0.62, 0.025), _m("iron"), Vector3(0, 0.05, 0))
			U.box(n, Vector3(0.34, 0.06, 0.08), _m("rust"), Vector3(0, 0.39, 0))
			U.cylinder(n, 0.035, 0.24, _m("leather"), Vector3(0, 0.42, 0))
			U.sphere(n, 0.06, _m("rust"), Vector3(0, 0.69, 0))
		"arrows":
			# Two or three arrows from an old fight, stuck in its back and shoulder.
			n = _on(skel, "chest")
			if n == null:
				return
			n.position = Vector3(0.0, 0.25, -0.2)
			var count := 2 + r.randi() % 2
			for i in count:
				var a := Node3D.new()
				n.add_child(a)
				a.position = Vector3((-0.18 + 0.18 * i) * side, 0.04 * i, 0.0)
				a.rotation = Vector3(-0.7 + 0.15 * i, 0.0, (0.35 - 0.3 * i) * side)
				U.cylinder(a, 0.018, 0.5, _m("shaft"), Vector3.ZERO)
				U.box(a, Vector3(0.12, 0.14, 0.012), _m("fletch"), Vector3(0, 0.44, 0))
				U.box(a, Vector3(0.012, 0.14, 0.12), _m("fletch"), Vector3(0, 0.44, 0))
				for c in a.get_children():
					var mi := c as MeshInstance3D
					mi.reparent(n)
				a.free()
		"pauldron":
			# One rusty shoulder plate with a spike, on one side only.
			n = _on(skel, "upperarm" + s)
			if n == null:
				return
			n.position = Vector3(0.0, 0.08, 0.0)
			var dome := U.sphere(n, 0.24, _m("iron"), Vector3.ZERO)   # (iron: a rust dome read as an orange ball)
			dome.scale = Vector3(1.0, 0.62, 1.05)
			var rim := U.cylinder(n, 0.25, 0.05, _m("rust"), Vector3(0, -0.04, 0))
			rim.scale = Vector3(1.0, 1.0, 1.05)
			U.cone(n, 0.07, 0.26, _m("iron"), Vector3(0, 0.1, 0))
		"shackle":
			# An iron cuff on one wrist with a length of broken chain swinging from it.
			n = _on(skel, "lowerarm" + s)
			if n == null:
				return
			n.position = Vector3(0.0, 0.2, 0.0)
			U.cylinder(n, 0.11, 0.12, _m("iron_dark"), Vector3(0, -0.06, 0))
			for i in 3:
				var link := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 0.035
				t.outer_radius = 0.075
				t.rings = 8
				t.ring_segments = 6
				link.mesh = t
				link.material_override = _m("iron")
				n.add_child(link)
				link.position = Vector3(0.0, -0.17 - 0.11 * i, 0.04 * i)
				link.rotation = Vector3(PI * 0.5, (PI * 0.5) * (i % 2), 0.0)
		"candle":
			# A candle stub stuck on its skull, still lit.
			n = _on(skel, "head")
			if n == null:
				return
			n.position = Vector3(0.12 * side, 0.6, -0.04)
			n.rotation = Vector3(0.0, 0.0, -0.2 * side)
			U.cylinder(n, 0.07, 0.2, _m("wax"), Vector3.ZERO)
			var drip := U.sphere(n, 0.08, _m("wax"), Vector3(0, 0.02, 0))
			drip.scale = Vector3(1.2, 0.5, 1.2)
			var f := U.sphere(n, 0.05, _m("flame"), Vector3(0, 0.27, 0))
			f.scale = Vector3(0.8, 1.6, 0.8)
		"banner":
			# A torn war banner on a pole strapped to its back, standing up over its head: from
			# the run camera this is what sets it apart from the one beside it.
			n = _on(skel, "chest")
			if n == null:
				return
			n.position = Vector3(0.1 * side, 0.0, -0.26)
			n.rotation = Vector3(-0.12, 0.0, -0.12 * side)
			var flag := _m(["flag_a", "flag_b", "flag_c"][r.randi() % 3])
			U.cylinder(n, 0.025, 1.5, _m("shaft"), Vector3(0, -0.2, 0))
			U.box(n, Vector3(0.5, 0.035, 0.035), _m("shaft"), Vector3(0.0, 1.22, 0))
			U.box(n, Vector3(0.46, 0.5, 0.02), flag, Vector3(0.0, 0.95, -0.01))
			U.box(n, Vector3(0.14, 0.14, 0.02), flag, Vector3(-0.16, 0.63, -0.01))
			U.box(n, Vector3(0.14, 0.1, 0.02), flag, Vector3(0.16, 0.65, -0.01))
			U.sphere(n, 0.08, _m("skull"), Vector3(0, 0.98, -0.04))
			U.sphere(n, 0.05, _m("skull"), Vector3(0, 1.34, 0))
		"rag":
			# A rag of a cape hanging down its back, torn at the hem.
			n = _on(skel, "chest")
			if n == null:
				return
			n.position = Vector3(0.0, 0.22, -0.22)
			n.rotation = Vector3(0.18, 0.0, 0.0)
			U.box(n, Vector3(0.56, 0.08, 0.06), _m("rag_edge"), Vector3(0, 0.02, 0))
			U.box(n, Vector3(0.5, 0.62, 0.025), _m("rag"), Vector3(0, -0.3, 0))
			for i in 3:
				U.box(n, Vector3(0.13, 0.16 + 0.07 * ((i + 1) % 2), 0.025), _m("rag"), Vector3(-0.17 + 0.17 * i, -0.66, 0))
	if n == null:
		return
	n.scale = Vector3.ONE * EXTRA_SIZE
	for c in n.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FeatHeads.bake(n, "crowd " + kind + ("" if kind in ["blade", "pauldron", "rag", "shackle"] else s + str(n.get_child_count())) + (str(n.get_child(2).material_override.get_instance_id()) if kind == "banner" else ""))


## A skeleton made an elite goes back to its kind's own size and stance (the elite build and
## its 1.3 sculpt scale go on top of that).
static func undo(e: Enemy) -> void:
	if not e.has_meta("vary_scale") or e.visual == null:
		return
	var v: Vector3 = e.get_meta("vary_scale")
	e.visual.scale /= v
	e.center_height /= v.y
	e.remove_meta("vary_scale")
	PlaceDress.undo(e)   # (v637: an elite keeps its kind's own look)
	e._gait = 1.0
	e._lean = 0.0
	e._hunch = 0.0
