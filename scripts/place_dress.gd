class_name PlaceDress
extends RefCounted
## Version 637 (12-critic review of 609, art 2, "own body per floor: the same red-hooded
## skeleton leads floors 3, 6, 8 and 10"): the common skeletons (archers, warriors, minions,
## mages, bombers) take on the place they rose in. Their bones and cloth take the place's
## light (frosted in the Ossuary, charred in the Catacomb, waterlogged in the Drowned Vault,
## mossy in the Grotto, sand-bleached in the Tomb...), and each wears the place on its head,
## where the run camera sees it first:
## - Ossuary: a crown of ice shards, icicles hanging from the jaw.
## - Catacomb (and the furnaces): its skull burning, a crest of flame and glowing cracks.
## - Drowned Vault: kelp hanging over the skull, a starfish stuck to it, barnacles.
## - Grotto: glowcaps sprouting out of the skull.
## - Tomb: burial linen wound round the skull, a gold scarab on the brow.
## - Mine: a miner's helmet with its lamp still burning, an amethyst grown out of the shoulder.
## - Library: an old tome worn like a hat, a quill through it, a candle stub.
## - Foundry: a riveted iron welding mask with a glowing slit, a cog on the shoulder.
## - Abyss: horns of the starry void, a little star burning over the skull.
## - Bone Crypt, Sandfall Tomb, Clockwork Foundry, Starfall Abyss (Version 708): the warriors and
##   minions rise in a body sculpted for the place (FoeSculpt.FLOOR_BODY), which keeps only the walk;
##   in the Bone Crypt the archers lose their hoods.

const COMMON := ["skeleton_archer", "skeleton_warrior", "skeleton_minion", "skeleton_mage", "skeleton_bomber"]
## The place's light on the body: the bone and cloth colours are multiplied by this.
const TINT := {
	"ice": Color(0.8, 0.95, 1.18), "ember": Color(0.78, 0.6, 0.52), "furnace": Color(0.78, 0.6, 0.52),
	"water": Color(0.72, 0.95, 0.88), "fungus": Color(0.8, 1.0, 0.82), "sand": Color(1.06, 0.94, 0.74),
	"mine": Color(0.9, 0.82, 1.0), "library": Color(1.0, 0.9, 0.76), "foundry": Color(0.78, 0.76, 0.78),
	"abyss": Color(0.72, 0.72, 1.05),
}
## How big the head pieces are drawn (the heads vary in size, crowd_variety.gd).
const SIZE := 1.0
## Mages wear a tall hat: their head piece sits this much higher.
const HAT_LIFT := {"skeleton_mage": 0.35, "skeleton_archer": 0.45, "skeleton_bomber": 0.3}

static var _mats := {}
static var _tinted := {}

## (hard-pass fix 1c) Lets go of the tinted copies (FoeSculpt.forget, at a new floor).
static func forget() -> void:
	_tinted.clear()



static func place() -> String:
	var look := Floors.current()
	if str(look.get("set", "")) == "furnace":
		return "furnace"
	return str(look.get("props", ""))


## Dresses `e` for the place it rose in; false if it isn't one of the common crowd or the
## place has no dress.
static func dress(e: Enemy, where := "") -> bool:
	if where == "":
		where = place()
	if e.visual == null or e.visual._model == null:
		return false
	var kind := (e.get_script() as Script).resource_path.get_file().get_basename()
	if kind not in COMMON:
		return false
	var skel := Art._find_skeleton(e.visual._model)
	if skel == null or skel.find_bone("head") < 0:
		return false
	if where == "bone" and _bare_head(e):
		# Version 708 (fix 5 of the 12-critic review of 686: "on floor 1 a red hood hides the
		# face, so it reads as a hat"): the Bone Crypt's archers lose their hoods.
		e.set_meta("place_dress", where)
		return true
	if not TINT.has(where):
		return false
	if e.has_meta("floor_body"):
		# Version 708: a body sculpted for the place (FoeSculpt.FLOOR_BODY) already wears it;
		# it keeps only the place's walk.
		PlaceGait.apply(e, skel, where)
		e.set_meta("place_dress", where)
		return true
	_tint(e.visual._model, where)
	if SKIN.has(where):
		# Version 665 (12-critic review of 633, art: "F5 commons are helmeted skeletons, not
		# mummies"; "the hooded wraith on F8 and F9"): in the Tomb, the Library and the Foundry
		# the whole body wears the place, not only the head, and the archers lose the hood.
		for mi in e.visual._model.find_children("*", "MeshInstance3D", true, false):
			if mi.visible and (str(mi.name).ends_with("_Hood") or str(mi.name).ends_with("_Cape")):
				mi.visible = false
				mi.set_meta("place_hid", true)
		# Version 663 (12-critic review of 662: "the F9 soot leaves faceless black crackle, no
		# eyes in 3 of 3 frames"; "the skin washes out the mage's red hat and the bomber's
		# orange, beige on a beige floor"): the eyes, the mage's hat and whatever the skeleton
		# carries stay bare, so every skin keeps a face and its kind's colour.
		e.visual._skin_free.clear()
		for g in e.visual._meshes:
			if not is_instance_valid(g):
				continue
			var nm := str(g.name)
			if nm.ends_with("_Eyes") or nm.ends_with("_Hat") or not nm.begins_with("Skeleton_"):
				e.visual._skin_free.append(g)
		e.visual.wear_overlay(_skin(where))
	var head := _on(skel, "head")
	head.position.y += float(HAT_LIFT.get(kind, 0.0))
	var r := RandomNumberGenerator.new()
	r.randomize()
	_head(head, skel, where, r)
	# Version 673 (12-critic review of 662, fix 2): its body and walk take on the place too.
	PlaceGait.apply(e, skel, where)
	e.set_meta("place_dress", where)
	return true


## Hides the hood and cape of a hooded skeleton (the archers); false if it wears none.
static func _bare_head(e: Enemy) -> bool:
	var hid := false
	for mi in e.visual._model.find_children("*", "MeshInstance3D", true, false):
		if mi.visible and (str(mi.name).ends_with("_Hood") or str(mi.name).ends_with("_Cape")):
			mi.visible = false
			mi.set_meta("place_hid", true)
			hid = true
	return hid


static func undo(e: Enemy) -> void:
	PlaceGait.undo(e)
	if not e.has_meta("place_dress") or e.visual == null or e.visual._model == null:
		return
	e.remove_meta("place_dress")
	e.visual.drop_overlay()
	for mi in e.visual._model.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("place_hid"):
			mi.remove_meta("place_hid")
			mi.visible = true
	for att in e.visual._model.find_children("PlaceDress*", "BoneAttachment3D", true, false):
		att.get_parent().remove_child(att)
		att.queue_free()


## Version 665: the places whose common skeletons wear the place on the whole body: the
## Tomb's burial linen wound from skull to toe (torn to the bone here and there, like its
## Tomb Mummies), the Library's ink (black ink soaked down from the skull in runs, lines of
## glowing script written along the bones), the Foundry's soot (blackened bone split by
## glowing seams, a brass plate riveted over the ribs).
const SKIN := ["sand", "library", "foundry"]

static func _skin(where: String) -> ShaderMaterial:
	var key := "skin_" + where
	if _mats.has(key):
		return _mats[key]
	var sh := Shader.new()
	var head := """
shader_type spatial;
render_mode depth_draw_never, cull_back;
varying vec3 lp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	// (in metres, on the body: the bands stay put as it turns and runs)
	lp = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}
"""
	match where:
		"sand":
			sh.code = head + """
void fragment() {
	float wind = lp.y * 11.0 + (lp.x * 0.9 - lp.z * 0.55) * 2.6;
	float band = floor(wind);
	float fr = fract(wind);
	float seam = 1.0 - smoothstep(0.0, 0.07, fr) * (1.0 - smoothstep(0.88, 0.98, fr));
	float ang = atan(lp.z, lp.x);
	float torn = step(0.84, hash(vec2(band, floor(ang * 1.6 + band * 0.7))));
	float stain = smoothstep(0.6, 0.98, hash(floor(lp.xz * 7.0) + band * 0.13));
	vec3 linen = vec3(0.78, 0.69, 0.53) * (0.86 + 0.14 * hash(vec2(band, 1.0)));
	linen = mix(linen, vec3(0.55, 0.44, 0.3), stain * 0.45);
	vec3 col = mix(linen, vec3(0.33, 0.24, 0.15), seam * 0.75);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	col *= 1.0 - 0.45 * smoothstep(0.5, 0.95, edge);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = vec3(0.3, 0.95, 0.85) * pow(edge, 2.6) * 0.25;
	ALPHA = (1.0 - torn) * 0.97;
}
"""
		"library":
			sh.code = head + """
void fragment() {
	// torn pages pasted over the bones, each written in glowing script
	vec2 q = vec2((lp.x * 0.8 + lp.z * 0.6) * 5.0, lp.y * 4.0);
	vec2 cell = floor(q + vec2(0.5 * floor(q.y), 0.0));
	vec2 f = fract(q + vec2(0.5 * floor(q.y), 0.0));
	float page = step(0.42, hash(cell));
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	page *= smoothstep(0.02, 0.06, edge + 0.03 * hash(floor(q * 9.0)));
	float rf = fract(f.y * 6.0);
	float line = smoothstep(0.35, 0.42, rf) * (1.0 - smoothstep(0.58, 0.65, rf)) * step(0.12, f.x) * step(f.x, 0.88);
	float glyph = step(0.38, hash(vec2(floor(f.x * 18.0) + cell.x * 31.0, floor(f.y * 6.0) + cell.y * 13.0)));
	float script = page * line * glyph;
	// ink run down from the skull
	float col_x = floor((lp.x * 0.8 + lp.z * 0.6) * 26.0);
	float run_end = 1.15 + 1.0 * hash(vec2(col_x, 3.0));
	float ink = smoothstep(run_end - 0.05, run_end + 0.02, lp.y) * step(0.84, hash(vec2(col_x, 7.0))) * step(0.3, abs(NORMAL.y - 1.0));
	vec3 paper = vec3(0.86, 0.78, 0.6) * (0.85 + 0.15 * hash(cell + 4.0));
	vec3 col = mix(paper, vec3(0.25, 0.16, 0.08), script * 0.0);
	col = mix(col, vec3(0.04, 0.035, 0.08), ink);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	ALBEDO = col * (1.0 - 0.4 * rim);
	ROUGHNESS = mix(0.9, 0.2, ink);
	EMISSION = vec3(1.0, 0.66, 0.24) * script * 1.8 * (1.0 - ink);
	ALPHA = clamp(max(page * 0.96, ink * 0.95), 0.0, 1.0);
}
"""
		"foundry":
			sh.code = head + """
void fragment() {
	vec2 q = vec2((lp.x * 0.8 + lp.z * 0.6) * 7.0, lp.y * 7.0);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float d = 1.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 pnt = o + vec2(hash(cell + o), hash(cell + o + 17.3));
			d = min(d, length(pnt - f));
		}
	}
	// cracks where two cells meet
	float d2 = 1.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 pnt = o + vec2(hash(cell + o), hash(cell + o + 17.3));
			float l = length(pnt - f);
			if (l > d + 0.001) { d2 = min(d2, l); }
		}
	}
	float crack = 1.0 - smoothstep(0.0, 0.07, d2 - d);
	float soot = 0.75 + 0.25 * hash(cell);
	// a brass plate riveted over the ribs
	float plate = step(1.02, lp.y) * step(lp.y, 1.32);
	vec2 rv = fract(vec2((lp.x) * 9.0, (lp.y - 1.02) * 9.0)) - 0.5;
	float rivet = plate * (1.0 - smoothstep(0.12, 0.2, length(rv))) * step(abs(lp.y - 1.17), 0.12);
	vec3 col = vec3(0.07, 0.06, 0.055) * soot;
	col = mix(col, vec3(0.55, 0.38, 0.14), plate);
	col = mix(col, vec3(0.95, 0.78, 0.4), rivet);
	ALBEDO = col;
	METALLIC = plate * 0.8;
	ROUGHNESS = mix(0.9, 0.35, plate);
	EMISSION = vec3(1.0, 0.45, 0.08) * crack * (1.0 - plate) * 1.8;
	ALPHA = mix(0.86, 1.0, max(crack, plate));
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_mats[key] = m
	return m


static func _on(skel: Skeleton3D, bone: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.name = "PlaceDress"
	skel.add_child(att)
	att.bone_name = bone
	var n := Node3D.new()
	n.scale = Vector3.ONE * SIZE
	att.add_child(n)
	return n


static func _tint(model: Node, where: String) -> void:
	var mul: Color = TINT[where]
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.visible or mi.mesh == null or mi.has_meta("fx"):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if str(mi.name).ends_with("_Hood") or str(mi.name).ends_with("_Cape"):
				mi.set_surface_override_material(i, _cloth(where))   # (the archer's red hood and cape)
				continue
			if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("tint") != null:
				var skey := "%d|%s" % [m.get_instance_id(), where]
				var shm: ShaderMaterial = _tinted.get(skey)
				if shm == null:
					shm = (m as ShaderMaterial).duplicate() as ShaderMaterial
					var t: Color = shm.get_shader_parameter("tint")
					shm.set_shader_parameter("tint", Color(t.r * mul.r, t.g * mul.g, t.b * mul.b, t.a))
					_tinted[skey] = shm
					_tinted["src" + skey] = m
				mi.set_surface_override_material(i, shm)
				continue
			if m is StandardMaterial3D:
				var key := "%d|%s" % [m.get_instance_id(), where]
				var sm: StandardMaterial3D = _tinted.get(key)
				if sm == null:
					sm = (m as StandardMaterial3D).duplicate() as StandardMaterial3D
					sm.albedo_color = Color(sm.albedo_color.r * mul.r, sm.albedo_color.g * mul.g, sm.albedo_color.b * mul.b, sm.albedo_color.a)
					_tinted[key] = sm
					_tinted["src" + key] = m   # (holds the source, so its id is never reused)
				mi.set_surface_override_material(i, sm)


## The place's own cloth for hoods and capes (the archers' red hoods led every floor).
const CLOTH := {
	"ice": Color(0.78, 0.86, 0.95), "ember": Color(0.16, 0.12, 0.11), "furnace": Color(0.16, 0.12, 0.11),
	"water": Color(0.12, 0.36, 0.3), "fungus": Color(0.36, 0.22, 0.5), "sand": Color(0.86, 0.76, 0.56),
	"mine": Color(0.4, 0.28, 0.18), "library": Color(0.14, 0.2, 0.42), "foundry": Color(0.3, 0.2, 0.14),
	"abyss": Color(0.12, 0.1, 0.3),
}

static func _cloth(where: String) -> Material:
	return _m("cloth_" + where)


static func _m(key: String) -> Material:
	if key.begins_with("cloth_") and not _mats.has(key):
		_mats[key] = U.mat(CLOTH.get(key.substr(6), Color.GRAY), 0.9)
	if not _mats.has(key):
		match key:
			"ice": _mats[key] = U.mat(Color(0.62, 0.88, 1.0), 0.15, 0.55)
			"ice_deep": _mats[key] = U.mat(Color(0.3, 0.6, 1.0), 0.15, 0.6)
			"flame": _mats[key] = U.mat(Color(1.0, 0.52, 0.12), 0.5, 2.4)
			"flame_hot": _mats[key] = U.mat(Color(1.0, 0.85, 0.35), 0.5, 2.6)
			"coal": _mats[key] = U.mat(Color(0.1, 0.07, 0.06), 0.8)
			"kelp": _mats[key] = U.mat(Color(0.14, 0.5, 0.24), 0.7, 0.1)
			"kelp_dark": _mats[key] = U.mat(Color(0.08, 0.32, 0.18), 0.8)
			"star": _mats[key] = U.mat(Color(1.0, 0.5, 0.35), 0.7, 0.15)
			"barnacle": _mats[key] = U.mat(Color(0.72, 0.74, 0.68), 0.9)
			"stalk": _mats[key] = U.mat(Color(0.9, 0.85, 0.74), 0.8)
			"cap": _mats[key] = U.mat(Color(0.22, 0.34, 0.8), 0.6, 0.35)
			"cap2": _mats[key] = U.mat(Color(0.55, 0.25, 0.75), 0.6, 0.35)
			"spot": _mats[key] = U.mat(Color(0.6, 0.95, 1.0), 0.5, 2.0)
			"linen": _mats[key] = U.mat(Color(0.92, 0.84, 0.66), 0.95)
			"linen_dark": _mats[key] = U.mat(Color(0.7, 0.6, 0.44), 0.95)
			"gold": _mats[key] = U.mat(Color(1.0, 0.76, 0.3), 0.3, 0.3)
			"turq": _mats[key] = U.mat(Color(0.3, 0.95, 0.85), 0.35, 0.8)
			"helm": _mats[key] = U.mat(Color(0.85, 0.62, 0.15), 0.45, 0.1)
			"helm_dark": _mats[key] = U.mat(Color(0.3, 0.24, 0.16), 0.7)
			"lamp": _mats[key] = U.mat(Color(1.0, 0.9, 0.55), 0.3, 3.0)
			"amethyst": _mats[key] = U.mat(Color(0.52, 0.45, 1.0), 0.2, 0.9)
			"book": _mats[key] = U.mat(Color(0.45, 0.12, 0.12), 0.8)
			"page": _mats[key] = U.mat(Color(0.95, 0.9, 0.76), 0.9)
			"quill": _mats[key] = U.mat(Color(0.95, 0.95, 0.92), 0.8)
			"wax": _mats[key] = U.mat(Color(0.92, 0.86, 0.66), 0.8, 0.15)
			"candle": _mats[key] = U.unlit(Color(1.0, 0.75, 0.3))
			"iron": _mats[key] = U.mat(Color(0.26, 0.25, 0.28), 0.4)
			"rivet": _mats[key] = U.mat(Color(0.55, 0.5, 0.45), 0.35)
			"slit": _mats[key] = U.mat(Color(1.0, 0.55, 0.15), 0.5, 3.0)
			"lens": _mats[key] = U.unlit(Color(1.0, 0.92, 0.45))
			"void": _mats[key] = U.mat(Color(0.1, 0.08, 0.25), 0.4, 0.15)
			"void_star": _mats[key] = U.mat(Color(0.85, 0.82, 1.0), 0.4, 2.2)
			"wstar": _mats[key] = U.mat(Color(0.7, 0.62, 1.0), 0.4, 2.0)
	return _mats[key]


## A cone from `from` along `dir` (grows out of where it starts).
static func _ray(n: Node3D, r: float, length: float, mat: Material, from: Vector3, dir: Vector3, top := 0.0) -> MeshInstance3D:
	var c := U.cone(n, r, length, mat, Vector3.ZERO, top)
	var d := dir.normalized()
	var b := Basis(Vector3.RIGHT, PI) if d.dot(Vector3.UP) < -0.999 else Basis(Quaternion(Vector3.UP, d))
	c.transform = Transform3D(b, from + d * length * 0.5)
	return c


static func _ball(n: Node3D, r: float, mat: Material, at: Vector3, s := Vector3.ONE) -> MeshInstance3D:
	var b := U.sphere(n, r, mat, at)
	b.scale = s
	return b


## The head piece (head-bone space: +Y up, +Z the face; the skull's top is near y 0.6).
static func _head(n: Node3D, skel: Skeleton3D, where: String, r: RandomNumberGenerator) -> void:
	match where:
		"ice":
			for i in 5:
				var a := lerpf(-1.0, 1.0, i / 4.0)
				var tall := 0.38 if i == 2 else (0.28 if i % 2 == 1 else 0.2)
				_ray(n, 0.06, tall, _m("ice" if i % 2 == 0 else "ice_deep"), Vector3(a * 0.26, 0.55 - 0.08 * absf(a), 0.02 - 0.05 * absf(a)), Vector3(a * 0.5, 1.0, -0.1))
			for i in 3:
				_ray(n, 0.035, 0.18 + 0.05 * (i % 2), _m("ice"), Vector3(-0.12 + 0.12 * i, -0.02, 0.3), Vector3.DOWN)
		"ember", "furnace":
			for i in 3:
				var x := -0.12 + 0.12 * i
				_ray(n, 0.11 - 0.02 * absf(i - 1), 0.42 if i == 1 else 0.3, _m("flame"), Vector3(x, 0.5, -0.02), Vector3(x * 0.8, 1.0, -0.25))
				_ray(n, 0.05, 0.26 if i == 1 else 0.18, _m("flame_hot"), Vector3(x, 0.52, 0.02), Vector3(x * 0.8, 1.0, -0.25))
			_ball(n, 0.035, _m("flame_hot"), Vector3(0.14, 0.42, 0.33), Vector3(0.5, 1.6, 0.4))
			_ball(n, 0.035, _m("flame_hot"), Vector3(-0.1, 0.48, 0.32), Vector3(1.6, 0.5, 0.4))
		"water":
			for i in 5:
				var a := lerpf(-1.1, 1.1, i / 4.0)
				var strand := U.box(n, Vector3(0.09, 0.5, 0.02), _m("kelp" if i % 2 == 0 else "kelp_dark"), Vector3.ZERO)
				strand.transform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.25), Vector3(sin(a) * 0.3, 0.38, cos(a) * 0.18 - 0.08))
			for k in 5:   # the starfish on the brow
				var d := Vector3(cos(k / 5.0 * TAU + 0.3), sin(k / 5.0 * TAU + 0.3), 0.0)
				var arm := _ball(n, 0.05, _m("star"), Vector3(0.12, 0.5, 0.25) + d * 0.07, Vector3(0.8, 1.6, 0.5))
				arm.rotation.z = atan2(d.y, d.x) - PI / 2
			for k in 4:
				_ray(n, 0.035, 0.05, _m("barnacle"), Vector3(-0.2 + 0.1 * k, 0.56 - 0.03 * (k % 2), 0.05), Vector3(0, 1, 0.3), 0.015)
		"fungus":
			var caps := [[Vector3(0.12, 0.52, 0.0), 0.36, 0.2, "cap"], [Vector3(-0.16, 0.48, -0.05), 0.22, 0.13, "cap2"], [Vector3(0.0, 0.5, 0.18), 0.14, 0.09, "cap"]]
			for c in caps:
				var at: Vector3 = c[0]
				var h: float = c[1]
				var rr: float = c[2]
				var lean := Vector3(at.x * 1.2, 1.0, at.z * 0.8).normalized()
				_ray(n, rr * 0.22, h, _m("stalk"), at, lean)
				var top := at + lean * h
				_ball(n, rr, _m(c[3]), top + Vector3(0, rr * 0.2, 0), Vector3(1.0, 0.55, 1.0))
				for k in 3:
					var a := k * 2.1 + rr * 10.0
					_ball(n, rr * 0.18, _m("spot"), top + Vector3(cos(a) * rr * 0.5, rr * 0.62, sin(a) * rr * 0.5), Vector3(1.0, 0.5, 1.0))
		"sand":
			for i in 4:
				var band := U.cylinder(n, 0.43 - 0.03 * absf(i - 1.5), 0.08, _m("linen" if i % 2 == 0 else "linen_dark"), Vector3.ZERO)
				band.transform = Transform3D(Basis(Vector3.BACK, 0.12 * (i - 1.5)) * Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.2 + 0.11 * i, -0.02))
			var tail := U.box(n, Vector3(0.1, 0.4, 0.03), _m("linen"), Vector3.ZERO)
			tail.transform = Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.BACK, 0.3), Vector3(-0.22, 0.25, -0.35))
			_ball(n, 0.07, _m("gold"), Vector3(0, 0.46, 0.4), Vector3(1.0, 0.8, 0.5))
			_ball(n, 0.04, _m("turq"), Vector3(0, 0.47, 0.43), Vector3(1.0, 0.8, 0.5))
		"mine":
			_ball(n, 0.42, _m("helm"), Vector3(0, 0.42, 0.0), Vector3(1.0, 0.62, 1.05))
			var brim := U.cylinder(n, 0.48, 0.04, _m("helm_dark"), Vector3(0, 0.4, 0.02))
			brim.scale = Vector3(1.0, 1.0, 1.1)
			var lamp := U.cylinder(n, 0.08, 0.1, _m("helm_dark"), Vector3.ZERO)
			lamp.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.55, 0.42))
			_ball(n, 0.07, _m("lamp"), Vector3(0, 0.55, 0.48), Vector3(1.0, 1.0, 0.5))
			var sh := _on(skel, "upperarm.l" if r.randf() < 0.5 else "upperarm.r")
			for k in 3:
				_ray(sh, 0.06 - 0.01 * k, 0.24 - 0.05 * k, _m("amethyst"), Vector3(0.04 * k, 0.12, -0.03 * k), Vector3(0.3 * (k - 1), 1.0, -0.2), 0.0)
		"library":
			var tilt := Basis(Vector3.BACK, 0.18)
			for sx in [-1.0, 1.0]:
				var half := U.box(n, Vector3(0.31, 0.05, 0.46), _m("book"), Vector3.ZERO)
				half.transform = Transform3D(Basis(Vector3.BACK, -sx * 0.55), Vector3(sx * 0.14, 0.62, 0.0))
				var pages := U.box(n, Vector3(0.28, 0.06, 0.42), _m("page"), Vector3.ZERO)
				pages.transform = Transform3D(Basis(Vector3.BACK, -sx * 0.55), Vector3(sx * 0.13, 0.59, 0.0))
			var quill := U.cylinder(n, 0.012, 0.42, _m("quill"), Vector3.ZERO)
			quill.transform = Transform3D(tilt * Basis(Vector3.RIGHT, -0.5), Vector3(0.08, 0.78, -0.05))
			var vane := U.box(n, Vector3(0.07, 0.24, 0.01), _m("quill"), Vector3.ZERO)
			vane.transform = Transform3D(tilt * Basis(Vector3.RIGHT, -0.5), Vector3(0.1, 0.86, -0.1))
			U.cylinder(n, 0.05, 0.14, _m("wax"), Vector3(-0.2, 0.66, 0.05))
			_ball(n, 0.04, _m("candle"), Vector3(-0.2, 0.85, 0.05), Vector3(0.8, 1.6, 0.8))
		"foundry":
			var mask := U.box(n, Vector3(0.56, 0.42, 0.1), _m("iron"), Vector3(0, 0.28, 0.4))
			mask.rotation.x = -0.12
			U.box(n, Vector3(0.4, 0.06, 0.04), _m("slit"), Vector3(0, 0.33, 0.46))
			# (v663, review of 662: "faceless black crackle on a dark floor": two round goggle
			# lenses burning yellow-white on the mask, seen from the run camera above it)
			for sx in [-1.0, 1.0]:
				_ball(n, 0.1, _m("iron"), Vector3(sx * 0.13, 0.36, 0.45), Vector3(1.0, 1.0, 0.5))
				_ball(n, 0.075, _m("lens"), Vector3(sx * 0.13, 0.37, 0.49), Vector3(1.0, 1.0, 0.45))
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					_ball(n, 0.03, _m("rivet"), Vector3(sx * 0.23, 0.28 + sy * 0.16, 0.46))
				var strap := U.box(n, Vector3(0.05, 0.06, 0.5), _m("iron"), Vector3(sx * 0.3, 0.34, 0.15))
				strap.rotation.y = sx * 0.2
			var sh := _on(skel, "upperarm.l" if r.randf() < 0.5 else "upperarm.r")
			var cog := U.cylinder(sh, 0.16, 0.05, _m("iron"), Vector3(0, 0.12, 0))
			cog.rotation.z = 0.3
			for k in 8:
				var a := k / 8.0 * TAU
				var tooth := U.box(sh, Vector3(0.07, 0.05, 0.06), _m("iron"), Vector3(cos(a) * 0.18, 0.145, sin(a) * 0.18))
				tooth.rotation = Vector3(0, -a, 0.3)
		"abyss":
			for sx in [-1.0, 1.0]:
				for k in 4:
					var t := k / 3.0
					var at := Vector3(sx * (0.25 + 0.12 * t), 0.5 + 0.22 * t, -0.05 - 0.05 * t)
					_ball(n, 0.07 - 0.012 * k, _m("void"), at)
				_ball(n, 0.03, _m("void_star"), Vector3(sx * 0.32, 0.62, 0.0))
			_ray(n, 0.04, 0.12, _m("wstar"), Vector3(0, 0.82, 0.0), Vector3.UP)
			_ray(n, 0.04, 0.12, _m("wstar"), Vector3(0, 0.82, 0.0), Vector3.DOWN)
			_ray(n, 0.04, 0.12, _m("wstar"), Vector3(0, 0.82, 0.0), Vector3.RIGHT)
			_ray(n, 0.04, 0.12, _m("wstar"), Vector3(0, 0.82, 0.0), Vector3.LEFT)
			_ball(n, 0.07, _m("void_star"), Vector3(0, 0.82, 0.0))
	for c in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
