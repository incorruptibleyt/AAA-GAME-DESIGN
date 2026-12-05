class_name PlaceGait
extends SkeletonModifier3D
## Version 673 (12-critic review of 662, fix 2: "each floor's own body shape and walk"; "665 is
## a skin over the whole body, so the same five models keep the same silhouettes and walks: a
## reskin"; "mummies shuffle arms out with trailing linen, drowned ones lurch, page wraiths
## hover, clockwork ones stomp with a boiler on the back"): the common skeletons (warriors,
## minions, archers, mages, bombers) carry themselves the way the place they rose in made them,
## so each floor's crowd has its own outline and its own walk, not only its own colours:
## - Ossuary (ice): frozen stiff, hunched, hugging itself, short quick steps and a shiver.
## - Catacomb (ember): charred and slumped, long arms hanging and swinging, a stagger.
## - Grotto (fungus): lopsided under the glowcaps on one shoulder, a slow lolling sway.
## - Tomb (sand): the mummy shuffle, both arms out in front, linen trailing from the wrists.
## - Drowned Vault (water): a lurch, bent to one side, one arm reaching and one dangling,
##   weed hanging off the shoulders.
## - Mine (mine): crouched low over its knees, arms forward, quick scuttling steps.
## - Library (library): a page wraith, floating off the floor, legs trailing behind, loose
##   pages fluttering after it.
## - Foundry (foundry): clockwork, upright and stiff, forearms pumping like pistons, a boiler
##   on its back that puffs at each heavy step.
## - Abyss (abyss): drifting off the floor, legs swept back into a wisp of the void.
## The pose is laid over the animation only while the skeleton walks or stands; its swings,
## shots and spells play out as they always did, and it fades back in after.
##
## Each pose: bone -> degrees turned in the body's own space (the model faces +Z; for a bone
## hanging down, x < 0 swings it forward; for the spine, x > 0 bends it forward; for the left
## arm z > 0 swings it out). Each swing: [bone, axis, degrees, rate, phase]: a turn back and
## forth in time with the steps (rate in radians per second, times the skeleton's own gait).
## `walk` is the Enemy walk style; `side` mirrors the pose left to right on half of them.

const GAITS := {
	"ice": {"walk": "shiver", "part": "frost",
		"pose": {"spine": Vector3(12, 0, 0), "upperarm.l": Vector3(-32, 0, -20), "upperarm.r": Vector3(-32, 0, 20),
			"lowerarm.l": Vector3(-62, -42, 0), "lowerarm.r": Vector3(-62, 42, 0)},
		"swing": [["chest", Vector3.BACK, 2.5, 38.0, 0.0], ["spine", Vector3.RIGHT, 2.0, 31.0, 1.0]]},
	"ember": {"walk": "stagger", "part": "cinders",
		"pose": {"spine": Vector3(26, 0, 0), "chest": Vector3(10, 0, 0), "upperarm.l": Vector3(8, 0, 10), "upperarm.r": Vector3(8, 0, -10)},
		"swing": [["upperarm.l", Vector3.RIGHT, 18.0, 4.25, 0.0], ["upperarm.r", Vector3.RIGHT, 18.0, 4.25, PI], ["spine", Vector3.BACK, 6.0, 2.1, 0.0]]},
	"furnace": {"walk": "stagger", "part": "cinders",
		"pose": {"spine": Vector3(26, 0, 0), "chest": Vector3(10, 0, 0), "upperarm.l": Vector3(8, 0, 10), "upperarm.r": Vector3(8, 0, -10)},
		"swing": [["upperarm.l", Vector3.RIGHT, 18.0, 4.25, 0.0], ["upperarm.r", Vector3.RIGHT, 18.0, 4.25, PI], ["spine", Vector3.BACK, 6.0, 2.1, 0.0]]},
	"fungus": {"walk": "loll", "part": "glowcaps", "side": true,
		"pose": {"spine": Vector3(10, 0, 12), "chest": Vector3(0, 0, 10), "upperarm.l": Vector3(-6, 0, 26), "upperarm.r": Vector3(10, 0, -4)},
		"swing": [["spine", Vector3.BACK, 9.0, 1.6, 0.0], ["chest", Vector3.RIGHT, 5.0, 3.2, 0.5]]},
	"sand": {"walk": "drag", "part": "linen",
		"pose": {"spine": Vector3(14, 0, 0), "upperarm.l": Vector3(-74, 0, -6), "upperarm.r": Vector3(-74, 0, 6),
			"lowerarm.l": Vector3(-8, 0, 0), "lowerarm.r": Vector3(-8, 0, 0)},
		"swing": [["upperarm.l", Vector3.RIGHT, 6.0, 3.4, 0.0], ["upperarm.r", Vector3.RIGHT, 6.0, 3.4, PI]]},
	"water": {"walk": "shamble", "part": "weed", "side": true,
		"pose": {"spine": Vector3(16, 0, 14), "chest": Vector3(0, 0, -6), "upperarm.l": Vector3(-46, 0, -8), "lowerarm.l": Vector3(-24, 0, 0),
			"upperarm.r": Vector3(10, 0, -6)},
		"swing": [["chest", Vector3.BACK, 8.0, 2.6, 1.6], ["upperarm.r", Vector3.RIGHT, 16.0, 5.2, 0.0]]},
	"mine": {"walk": "scuttle", "part": "",
		"pose": {"spine": Vector3(30, 0, 0), "upperarm.l": Vector3(-38, 0, 10), "upperarm.r": Vector3(-38, 0, -10)},
		"swing": [["upperarm.l", Vector3.RIGHT, 10.0, 13.0, 0.0], ["upperarm.r", Vector3.RIGHT, 10.0, 13.0, PI]]},
	"library": {"walk": "hover", "part": "pages", "lift": 0.42,
		"pose": {"spine": Vector3(16, 0, 0), "upperleg.l": Vector3(42, 0, 4), "upperleg.r": Vector3(42, 0, -4),
			"lowerleg.l": Vector3(50, 0, 0), "lowerleg.r": Vector3(50, 0, 0),
			"upperarm.l": Vector3(-30, 0, 24), "upperarm.r": Vector3(-30, 0, -24), "lowerarm.l": Vector3(-18, 0, 0), "lowerarm.r": Vector3(-18, 0, 0)},
		"swing": [["upperleg.l", Vector3.RIGHT, 9.0, 1.8, 0.0], ["upperleg.r", Vector3.RIGHT, 9.0, 1.8, 1.4], ["upperarm.l", Vector3.BACK, 7.0, 1.3, 0.0], ["upperarm.r", Vector3.BACK, 7.0, 1.3, 0.0]]},
	"foundry": {"walk": "clank", "part": "boiler",
		"pose": {"spine": Vector3(-8, 0, 0), "upperarm.l": Vector3(-12, 0, 16), "upperarm.r": Vector3(-12, 0, -16),
			"lowerarm.l": Vector3(-78, 0, 0), "lowerarm.r": Vector3(-78, 0, 0)},
		"swing": [["lowerarm.l", Vector3.RIGHT, 20.0, 4.6, 0.0], ["lowerarm.r", Vector3.RIGHT, 20.0, 4.6, PI], ["spine", Vector3.UP, 6.0, 2.3, 0.0]]},
	"abyss": {"walk": "hover", "part": "wisp", "lift": 0.3,
		"pose": {"spine": Vector3(20, 0, 0), "upperleg.l": Vector3(52, 0, 0), "upperleg.r": Vector3(52, 0, 0),
			"lowerleg.l": Vector3(36, 0, 0), "lowerleg.r": Vector3(36, 0, 0), "upperarm.l": Vector3(-20, 0, 32), "upperarm.r": Vector3(-20, 0, -32)},
		"swing": [["upperarm.l", Vector3.BACK, 10.0, 1.3, 0.0], ["upperarm.r", Vector3.BACK, 10.0, 1.3, 0.0], ["upperleg.l", Vector3.RIGHT, 10.0, 1.8, 0.0], ["upperleg.r", Vector3.RIGHT, 10.0, 1.8, PI]]},
}

var host_id := 0
var order: Array[int] = []    # bones, parents first
var aims := {}                 # bone -> Quaternion, in the skeleton's space
var swings: Array = []         # [bone, axis, radians, rate, phase]
var _w := 0.0
var _wrote := {}
var _base := {}


## Puts `where`'s carriage on `e` (a common skeleton PlaceDress has just dressed for it).
static func apply(e: Enemy, skel: Skeleton3D, where: String) -> void:
	if not GAITS.has(where) or e.is_boss:
		return
	var g: Dictionary = GAITS[where]
	var side := -1.0 if g.get("side", false) and randf() < 0.5 else 1.0
	var m := PlaceGait.new()
	m.name = "PlaceGait"
	m.host_id = e.get_instance_id()
	var pose: Dictionary = g.pose
	var bones := []
	for b: String in pose:
		var d: Vector3 = pose[b]
		var nb := b
		if side < 0.0:
			nb = b.replace(".l", ".x").replace(".r", ".l").replace(".x", ".r")
			d = Vector3(d.x, -d.y, -d.z)
		var i := skel.find_bone(nb)
		if i >= 0:
			m.aims[i] = Quaternion.from_euler(d * (PI / 180.0))
			bones.append(i)
	for sw: Array in g.swing:
		var nb: String = sw[0]
		var ax: Vector3 = sw[1]
		if side < 0.0:
			nb = nb.replace(".l", ".x").replace(".r", ".l").replace(".x", ".r")
			ax = Vector3(ax.x, -ax.y, -ax.z)
		var i := skel.find_bone(nb)
		if i >= 0:
			m.swings.append([i, ax, deg_to_rad(float(sw[2])), float(sw[3]), float(sw[4])])
			if i not in bones:
				bones.append(i)
	bones.sort()
	m.order.assign(bones)
	skel.add_child(m)
	e.walk_style = str(g.walk)
	e._hover_lift = float(g.get("lift", 0.0))
	e.set_meta("place_gait", where)
	_part(e, skel, str(g.get("part", "")), side)


static func undo(e: Enemy) -> void:
	if not e.has_meta("place_gait"):
		return
	e.remove_meta("place_gait")
	if e.has_meta("gait_puff"):
		e.remove_meta("gait_puff")
	e.walk_style = ""
	e._hover_lift = 0.0
	if e.visual == null or e.visual._model == null:
		return
	var skel := Art._find_skeleton(e.visual._model)
	if skel:
		for c in skel.get_children():
			if c is PlaceGait:
				skel.remove_child(c)
				c.queue_free()
	# Back to its kind's own walk.
	if e.visual._anim:
		for n: String in CharacterVisual.ANIMS.run:
			if e.visual._anim.has_animation(n):
				e.visual._anim_names["run"] = n
				break
		if e.visual._moving:
			e.visual._play("run")


func _process_modification_with_delta(delta: float) -> void:
	var s := get_skeleton()
	var e := instance_from_id(host_id) as Enemy
	if s == null or e == null or e.visual == null:
		return
	var cv := e.visual
	var ok := not cv._dead and not cv._held and not cv.is_winding()
	if ok and cv._anim:
		var cur := cv._anim.current_animation
		ok = cur == "" or cur == str(cv._anim_names.get("idle", "")) or cur == str(cv._anim_names.get("run", ""))
	_w = move_toward(_w, 1.0 if ok else 0.0, delta * 6.0)
	if _w <= 0.0:
		_wrote.clear()
		return
	var step := e._live_step
	var t := e._live_t * e._gait
	for i: int in order:
		var now := s.get_bone_pose_rotation(i)
		if _wrote.has(i) and now.is_equal_approx(_wrote[i]):
			now = _base[i]   # (the animation left this bone alone since: start from its own pose)
		_base[i] = now
		var aim: Quaternion = aims.get(i, Quaternion.IDENTITY)
		for sw: Array in swings:
			if sw[0] == i:
				aim = Quaternion(sw[1], float(sw[2]) * sin(t * float(sw[3]) + float(sw[4])) * step) * aim
		var par := s.get_bone_parent(i)
		var p := s.get_bone_global_pose(par).basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
		var q: Quaternion = now.slerp(p.inverse() * aim * p * now, _w)
		s.set_bone_pose_rotation(i, q)
		_wrote[i] = q


# ---------------------------------------------------------------- the place's own pieces

static func _att(skel: Skeleton3D, bone: String) -> Node3D:
	if skel.find_bone(bone) < 0:
		return null
	var att := BoneAttachment3D.new()
	att.name = "PlaceDressGait"   # (PlaceDress.undo takes every PlaceDress* piece off)
	skel.add_child(att)
	att.bone_name = bone
	return att


static func _part(e: Enemy, skel: Skeleton3D, part: String, side: float) -> void:
	match part:
		"linen":   # long ends of burial linen hanging from both wrists
			for sd in ["l", "r"]:
				var a := _att(skel, "lowerarm." + sd)
				if a == null:
					continue
				for k in 2:
					var s := U.box(a, Vector3(0.1, 0.6 - 0.16 * k, 0.025), PlaceDress._m("linen" if k == 0 else "linen_dark"), Vector3.ZERO)
					s.position = Vector3(0.05 - 0.1 * k, 0.22, 0.06 * k)
					s.rotation = Vector3(PI * 0.5 + 0.25 * k, 0.3 * k, 0)
				FeatHeads.bake(a, "gait linen")
		"weed":   # weed hanging off both shoulders, longest on the low side
			var c := _att(skel, "chest")
			if c:
				for sd in [-1.0, 1.0]:
					for k in 2:
						var s := U.box(c, Vector3(0.09, 0.62 if sd == side else 0.42, 0.02), PlaceDress._m("kelp" if k == 0 else "kelp_dark"), Vector3.ZERO)
						s.position = Vector3(sd * (0.3 + 0.08 * k), 0.12, 0.04 - 0.14 * k)
						s.rotation = Vector3(0.12, 0, sd * 0.22)
				FeatHeads.bake(c, "gait weed")
		"frost":   # a ridge of ice spikes along both shoulders
			var c := _att(skel, "chest")
			if c:
				for sd in [-1.0, 1.0]:
					for k in 3:
						PlaceDress._ray(c, 0.05, 0.2 + 0.06 * (k % 2), PlaceDress._m("ice" if k % 2 == 0 else "ice_deep"),
							Vector3(sd * (0.18 + 0.12 * k), 0.42 - 0.04 * k, -0.05), Vector3(sd * 0.45, 1.0, -0.25))
				FeatHeads.bake(c, "gait frost")
		"cinders":   # tongues of flame licking up off the back and shoulders
			var c := _att(skel, "chest")
			if c:
				for k in 4:
					var sd := -1.0 if k % 2 == 0 else 1.0
					var x := sd * (0.08 + 0.18 * float(k >> 1))
					PlaceDress._ray(c, 0.07, 0.3 - 0.06 * float(k >> 1), PlaceDress._m("flame" if k < 2 else "flame_hot"),
						Vector3(x, 0.36, -0.22), Vector3(sd * 0.2, 1.0, -0.35))
				FeatHeads.bake(c, "gait cinders")
				for n in c.get_children():
					n.set_meta("fx", true)
		"glowcaps":   # a clump of glowcaps grown out of one shoulder, weighing it down
			var c := _att(skel, "chest")
			if c:
				var x := 0.3 * side
				for k in 3:
					var st := U.cylinder(c, 0.04, 0.2 + 0.08 * k, PlaceDress._m("stalk"), Vector3(x + side * 0.07 * k, 0.32, -0.06 - 0.06 * k))
					st.rotation = Vector3(-0.2, 0, -side * 0.35 * k)
					var cap := PlaceDress._ball(c, 0.16 - 0.03 * k, PlaceDress._m("cap" if k != 1 else "cap2"),
						Vector3(x + side * (0.07 * k + 0.08 * k), 0.54 + 0.08 * k, -0.08 - 0.06 * k), Vector3(1.0, 0.5, 1.0))
					cap.rotation = Vector3(-0.2, 0, -side * 0.35 * k)
				FeatHeads.bake(c, "gait glowcaps")
		"pages":   # loose pages streaming out behind it from the hips
			var h := _att(skel, "hips")
			if h:
				for k in 5:
					var s := U.box(h, Vector3(0.24, 0.3, 0.012), PlaceDress._m("page"), Vector3.ZERO)
					var ang := lerpf(-0.9, 0.9, k / 4.0)
					s.position = Vector3(sin(ang) * 0.3, -0.18 - 0.08 * (k % 2), -0.28 - 0.1 * absf(ang))
					s.rotation = Vector3(0.9 + 0.2 * (k % 2), ang * 0.6, ang * 0.5)
				FeatHeads.bake(h, "gait pages")
		"boiler":   # a riveted boiler strapped to its back, a chimney, a glowing firebox
			var c := _att(skel, "chest")
			if c:
				# (a brass drum, so it reads against the Foundry's dark floor)
				U.cylinder(c, 0.24, 0.6, PlaceDress._m("helm"), Vector3(0, -0.08, -0.38))
				for y in [0.0, 0.44]:
					U.cylinder(c, 0.255, 0.06, PlaceDress._m("iron"), Vector3(0, -0.08 + y, -0.38))
				U.box(c, Vector3(0.24, 0.13, 0.05), PlaceDress._m("slit"), Vector3(0, 0.02, -0.63))
				U.cylinder(c, 0.065, 0.62, PlaceDress._m("iron"), Vector3(0.12, 0.52, -0.42))
				U.cylinder(c, 0.1, 0.07, PlaceDress._m("rivet"), Vector3(0.12, 1.02, -0.42))
				FeatHeads.bake(c, "gait boiler")
				var puff := Node3D.new()
				c.add_child(puff)
				puff.position = Vector3(0.12, 1.1, -0.42)
				e.set_meta("gait_puff", puff)
		"wisp":   # its legs trail off into a wisp of the night sky
			var h := _att(skel, "hips")
			if h:
				var t := U.cone(h, 0.1, 0.7, PlaceDress._m("void"), Vector3.ZERO)
				t.position = Vector3(0, -0.42, -0.36)
				t.rotation = Vector3(PI - 1.0, 0, 0)
				for k in 3:
					PlaceDress._ball(h, 0.035, PlaceDress._m("void_star"), Vector3(-0.08 + 0.08 * k, -0.3 - 0.12 * k, -0.3 - 0.12 * k))
				FeatHeads.bake(h, "gait wisp")
