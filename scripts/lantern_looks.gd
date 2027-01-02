class_name LanternLooks
extends RefCounted
## Lantern Night's prizes to wear, sculpted in code (tools/blender/code_sculpt/lantern/). Built
## anew Dec 23 2026 (Jesse: "Cosmetics need to be way better, especially for events"):
##  - the Lion Dance outfit: a southern lion dancer from the ruff to the paws, with the lion's
##    back and tail (lion.*; the body itself is HeroSculpt.OUTFIT_SHARED);
##  - the Dance Lion: the lion's great head and mane, the hero's face in its open mouth;
##  - the Dragon Dance aura: a paper dragon, red and gold and lit from inside, that dances round
##    its owner (drakes.*);
##  - the Jade Dragon set (the Pass row): carved jade armour with a dragon looking out over each
##    shoulder, its helmet and its tail (jade.*), and a great dragon of jade that winds round the
##    hero and looks out over their shoulder.

## Dec 23 2026, later the same day: the Bone Drop's looks too (Toxic, Prism, Abyssal; Antlers,
## Phantom Horns, Bone Mask), the Bazaar's (Plaguebone, Nightbloom), the Feats' seven (Bonecarved to
## Starweave) and the Race Road's two (Pacesetter, Crystal Sprint), made the same way
## (tools/blender/code_sculpt/lantern/). They were a dye on the hero's own clothes and a few plain
## tubes. A new one goes here (BACKS, HATS) and in HeroSculpt.OUTFIT_SHARED, HeroStyle.OUTFIT_HEAD
## and SCULPT_DYE, and LanternDress.COSTUMES.

## The event outfits' four (Blood Moon's bat lord, Silver Moon's wolf, Yule Knit's king, Polar
## Night's ice king) came the same night, in place of one bought sculpt a hero. Jesse: "Event
## outfits should be better", so they are the ones that MOVE: wings beat, a tail sways, a ring of
## moons turns, bulbs twinkle and the northern lights ripple (MOVES, one small shader).

## Dec 30: the Hunt Master (hunter.*), Hunter's Week's own prize: a stag's skull over a green hood,
## lanterns swinging from its antlers, a cape of leaves, a horn bow and a quiver, and three ghost
## pups that run after a Jackalope round its owner's feet (HuntChase).

## Dec 25: the Feast Lord (lord.*), the Bone Feast's own prize (light_events.gd): a roast on a
## silver dish for a hat with its candles burning, a tablecloth for a cape, the great knife and
## fork crossed on it, and a feast that circles its owner.

## outfit -> the piece on its back [file, part, and more parts of the same file].
const BACKS := {"lion_dance": ["lion", "LTrain"], "jade_dragon": ["jade", "JBack"], "toxic": ["toxic", "TTank"],
	"prism": ["prism", "PWing"], "abyssal": ["abyss", "AArms"], "plaguebone": ["plague", "KBack"],
	"nightbloom": ["bloom", "NWing"],
	"bonecarved": ["bonek", "BSpine"], "frostbite": ["frost", "FBack"], "magma": ["cinder", "CBack"],
	"ghostwalk": ["ghost", "GBack"], "thunder": ["storm", "SBolt"], "shadowflame": ["shade", "DBack"],
	"starweave": ["star", "WMoon"], "pacesetter": ["pace", "RJet"], "crystal_sprint": ["sprint", "VFin"],
	"blood_moon": ["bat", "MWing"], "silver_moon": ["wolf", "YTail", "YRing"], "yule_knit": ["yule", "USack"],
	"polar_night": ["polar", "OVeil"], "feast_lord": ["lord", "ECape", "EFork", "ERing"],
	"hunt_master": ["hunter", "QCape", "QBow"]}
## A whole head to wear (FeatHeads): an outfit's own helmet (HeroStyle.OUTFIT_HEAD) or a head look.
const HATS := {"jade_helm": ["jade", "JHelm"], "toxic_hood": ["toxic", "THood"], "prism_crown": ["prism", "PCrown"],
	"abyss_hood": ["abyss", "AHood"], "antlers": ["crowns", "CAntler"], "phantom_horns": ["crowns", "CPhantom"],
	"bone_crown": ["crowns", "CMask"], "plague_hat": ["plague", "KHat"], "bloom_hood": ["bloom", "NHood"],
	"dragon_skull": ["bonek", "BSkull"], "yeti_hood": ["frost", "FHood"], "cinder_crown": ["cinder", "CHead"],
	"ghost_hood": ["ghost", "GHood"], "storm_hood": ["storm", "SHood"], "shade_helm": ["shade", "DHelm"],
	"star_hood": ["star", "WHood"], "race_helm": ["pace", "RHelm"], "sprint_helm": ["sprint", "VHelm"],
	"bat_hood": ["bat", "MBat"], "wolf_hood": ["wolf", "YHood"], "yule_hat": ["yule", "UHat"], "aurora_crown": ["polar", "OCrown"],
	"feast_hat": ["lord", "EHat"], "stag_hood": ["hunter", "QHood"]}
## How an event outfit's pieces move and how their light does (LIVE's `move` and `light`).
const MOVES := {"MWing": Vector2i(1, 1), "MBat": Vector2i(0, 1), "YTail": Vector2i(2, 1), "YHood": Vector2i(0, 1), "YRing": Vector2i(3, 1),
	"USack": Vector2i(0, 2), "UHat": Vector2i(0, 2), "OVeil": Vector2i(4, 3), "OCrown": Vector2i(0, 3),
	"LTrain": Vector2i(2, 1), "JBack": Vector2i(2, 1), "JHelm": Vector2i(0, 1),   # (Lantern Night's two: the lion's train, the dragon's tail and pearl)
	"ECape": Vector2i(4, 1), "EHat": Vector2i(0, 4), "ERing": Vector2i(5, 4), "EFork": Vector2i(0, 4),   # (the Feast Lord's: the cloth, the candles, the dishes that circle)
	"QCape": Vector2i(4, 1), "QHood": Vector2i(6, 4), "QBow": Vector2i(0, 1)}   # (the Hunt Master's: the cape of leaves, the lanterns on the antlers, the bowstring)
## Where a piece that turns stands from the chest bone: the ring of moons, round the back of the head.
const STANDS := {"YRing": Vector3(0.0, 0.78, -0.27)}   # (nearer the back and it lay across the hood from a run's camera)
## The wolf's midnight fur against its silver ruff, deepened: a run's lights washed them to one white.
const DEEP := {"YHood": 1.6, "YTail": 1.6, "EHat": 1.45, "ECape": 1.4, "EFork": 1.4, "ERing": 1.4, "QCape": 1.15, "QHood": 1.2, "QBow": 1.2}
const LIVE := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear_mipmap;
uniform int move = 0;     // 1 wings beat, 2 a tail and a cape sway, 3 a ring turns, 4 a curtain ripples, 5 a table of dishes goes round, 6 two lanterns swing
uniform float deep = 1.0;
uniform int light = 1;    // 1 breathes, 2 twinkles bulb by bulb, 3 runs like the northern lights, 4 candles flicker
varying vec3 at;
void vertex() {
	at = VERTEX;
	vec3 v = VERTEX;
	if (move == 1) {
		float r = max(abs(v.x) - 0.07, 0.0);
		float a = 0.10 + 0.30 * sin(TIME * 3.2 - r * 1.3);
		v.x = sign(v.x) * (min(abs(v.x), 0.07) + r * cos(a));
		v.z -= r * sin(a);
		v.y += r * 0.05 * cos(TIME * 3.2 - r * 1.3);
	} else if (move == 2) {
		float far = smoothstep(0.3, 1.1, -v.z);
		v.x += far * 0.17 * sin(TIME * 2.7 + v.z * 1.8);
		v.y += far * 0.05 * sin(TIME * 2.1 + 1.0);
	} else if (move == 3) {
		float a = TIME * 0.35;
		mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		v.xy = m * v.xy;
		NORMAL.xy = m * NORMAL.xy;
		TANGENT.xy = m * TANGENT.xy;
	} else if (move == 4) {
		float t = clamp((0.13 - v.y) / 0.98, 0.0, 1.0);
		v.z -= t * (0.03 + 0.055 * sin(TIME * 2.4 + v.x * 6.5 - v.y * 4.0));
		v.x += t * t * 0.055 * sin(TIME * 1.7 + v.y * 3.0);
	} else if (move == 5) {
		// six dishes on one ring: each keeps its own bob, by which sixth of the ring it stands in
		float k = floor(fract(atan(v.x, v.z) / 6.2832 + 1.0 / 12.0) * 6.0);
		v.y += 0.05 * sin(TIME * 2.2 + k * 2.1);
		float a = TIME * 0.7;
		mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
		v.xz = m * v.xz;
		NORMAL.xz = m * NORMAL.xz;
		TANGENT.xz = m * TANGENT.xz;
	} else if (move == 6) {
		// what hangs from the hood's antlers, below its hook
		vec3 hook = vec3(0.779, 1.862, -0.099);
		vec2 q = vec2(abs(v.x), v.z) - hook.xz;
		float down = (hook.y - v.y) * step(length(q), 0.095) * step(v.y, hook.y) * step(hook.y - 0.36, v.y);
		float side = sign(v.x);
		v.x += down * (0.34 * sin(TIME * 2.3 + side) + 0.10 * sin(TIME * 5.1));
		v.z += down * 0.26 * sin(TIME * 1.9 + side * 0.7);
	}
	VERTEX = v;
}
void fragment() {
	float g = 1.0;
	if (light == 1) {
		g = 1.0 + 0.32 * sin(TIME * 1.9 - at.y * 2.4);
	} else if (light == 2) {
		vec3 c = floor(at * 9.0);
		g = 0.75 + 0.6 * sin(TIME * 3.1 + fract(sin(dot(c, vec3(12.99, 78.23, 37.72))) * 4375.85) * 6.283);
	} else if (light == 4) {
		vec3 c = floor(at * 4.0);
		float p = fract(sin(dot(c, vec3(12.99, 78.23, 37.72))) * 4375.85) * 6.283;
		g = 1.15 + 0.22 * sin(TIME * 9.0 + p) + 0.16 * sin(TIME * 14.3 + p * 2.0);
	} else {
		g = 0.95 + 0.38 * sin(at.x * 7.0 + TIME * 1.5) + 0.27 * sin(at.x * 13.0 - at.y * 3.0 - TIME * 2.3);
	}
	ALBEDO = pow(texture(tex, UV).rgb, vec3(deep)) * vec3(0.88, 0.88, 0.92);
	NORMAL_MAP = texture(nrm, UV).rgb;
	vec3 shine = texture(glow, UV).rgb;
	float hot = smoothstep(0.15, 0.6, max(shine.r, max(shine.g, shine.b)));
	ROUGHNESS = mix(0.62, 1.0, hot);
	SPECULAR = 0.45 * (1.0 - hot);   // (what is lit from inside has no gloss: the moon looked like a glass ball)
	EMISSION = shine * 0.95 * g;
}
"""
## How far the lion's head moves on each hero's head bone (up, back) and its size: the upper jaw
## comes down to the brow and the teeth stand out over the face.
const HOOD := {"knight": Vector3(0.0, 0.0, 1.0), "barbarian": Vector3(0.0, 0.0, 1.0), "mage": Vector3(0.0, 0.0, 1.0),
	"rogue": Vector3(0.0, 0.0, 1.0), "warden": Vector3(0.0, 0.0, 1.0)}
const HELM := {"knight": Vector3(0.0, 0.0, 0.96), "barbarian": Vector3(0.0, 0.0, 0.96), "mage": Vector3(-0.02, 0.0, 1.08),
	"rogue": Vector3(0.02, 0.02, 1.05), "warden": Vector3(0.0, 0.0, 0.96)}
## Wren's hood is wide at the back, and its two corners came through the closest helmets as dark
## dots (measured, Dec 23): those sit a little bigger on her.
const HELM_ROGUE := {"plague": 1.045, "crowns": 1.03, "storm": 1.045, "toxic": 1.03, "jade": 1.02, "polar": 1.02, "lord": 1.02, "hunter": 1.02, "bonek": 1.015, "shade": 1.015, "star": 1.01}
## The pieces on the chest bone: how far up and how big on each hero.
const CHEST := {"knight": Vector2(0.0, 1.0), "barbarian": Vector2(0.0, 1.0), "mage": Vector2(-0.02, 0.95),
	"rogue": Vector2(0.0, 0.95), "warden": Vector2(0.0, 0.95)}

static var _drake: Shader
static var _drake_mats := {}
static var _live: Shader


static func _piece(parent: Node3D, name: String, lit := false, file := "lion") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Lantern" + name
	mi.mesh = LanternDress.part(name, file)
	mi.material_override = _living(name, file) if MOVES.has(name) else LanternDress.sheet(lit, file)
	mi.set_meta("fx", true)     # (their own colours: not the outfit's dye, pattern or hit flash)
	mi.set_meta("mark", true)   # (they hide the hero's body: CharacterVisual._marked)
	parent.add_child(mi)
	return mi


## An event outfit's piece in its own colours, with LIVE's motion. (Not kept: it holds the big
## sheets, and LanternDress lets those go when other costumes come.)
static func _living(name: String, file: String) -> ShaderMaterial:
	if _live == null:
		_live = Shader.new()
		_live.code = LIVE
	var flat := LanternDress.sheet(false, file)
	var m := ShaderMaterial.new()
	m.shader = _live
	m.set_shader_parameter("tex", flat.albedo_texture)
	m.set_shader_parameter("nrm", flat.normal_texture)
	m.set_shader_parameter("glow", flat.emission_texture)
	m.set_shader_parameter("deep", DEEP.get(name, 1.0))
	m.set_shader_parameter("move", MOVES[name].x)
	m.set_shader_parameter("light", MOVES[name].y)
	return m


## Gets the moving pieces' shader ready on a hero stage, whose lights differ from the room's
## (Warmup): on a small square, without the sheets of a costume.
static func prime(stage: HeroStage) -> void:
	if _live == null:
		_live = Shader.new()
		_live.code = LIVE
	var m := ShaderMaterial.new()
	m.shader = _live
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.material_override = m
	mi.position = Vector3(0.0, 0.4, 0.8)
	mi.scale = Vector3.ONE * 0.1
	stage._root.add_child(mi)


## Puts the outfit's pieces on a hero's skeleton. `bare_back`: Legend wings or a cape of a grand
## set hang there, so the tail stays off.
static func dress(skel: Skeleton3D, key: String, id: String, bare_back := false) -> void:
	if skel.find_bone("chest") < 0:
		return
	var root := Node3D.new()
	root.name = "OutfitLantern"
	var fit: Vector2 = CHEST.get(id, Vector2(0.0, 1.0))
	root.position.y = fit.x
	root.scale = Vector3.ONE * fit.y
	HeroStyle._attachment(skel, "chest").add_child(root)
	if not bare_back:
		var back: Array = BACKS[key]
		for i in range(1, back.size()):
			_piece(root, back[i], false, back[0]).position = STANDS.get(back[i], Vector3.ZERO)
	if key == "hunt_master":
		skel.add_child(HuntChase.new())
	_signature(skel, root, key, id)


## Dec 31 2026 (Higgsfield review item 8): each hero's own piece of an event outfit, so the five
## heroes do not wear one costume five times: outfit -> hero -> [file in sig/, where from the chest
## bone, turn in degrees (x, y, z), size, and where it goes if not on the back]: "shield" = over the
## hero's own shield, a bone name = held in that hand.
const SIGNATURE := {
	"lion_dance": {
		"knight": ["lion_shield", Vector3(0.0, 0.0, 0.26), Vector3(0, 0, 0), 0.95, "shield"],
		"barbarian": ["lion_drum", Vector3(0.0, 0.05, -0.55), Vector3(0, 180, 0), 1.0],
		"mage": ["lion_lantern", Vector3(0.0, 0.12, 0.05), Vector3(0, 0, -90), 1.05, "handslot.l"],
		"rogue": ["lion_cymbals", Vector3(-0.56, -0.3, -0.1), Vector3(0, -90, 0), 1.25],
		"warden": ["lion_fan", Vector3(0.0, 0.62, -0.5), Vector3(-12, 180, 0), 1.6],
	},
	"jade_dragon": {   # (the dragon's helm and frill cover the back, so these are held, worn on a shoulder or rise above it)
		"knight": ["jade_shield", Vector3(0.0, 0.0, 0.26), Vector3(0, 0, 0), 0.95, "shield"],
		"barbarian": ["jade_pauldron", Vector3(0.5, 0.12, 0.1), Vector3(0, 20, -30), 0.75],
		"mage": ["jade_censer", Vector3(0.0, 0.12, 0.05), Vector3(0, 0, -90), 0.9, "handslot.l"],
		"rogue": ["jade_banner", Vector3(0.3, 1.0, -0.6), Vector3(0, 180, 0), 2.3],
		"warden": ["jade_staff", Vector3(-0.45, 0.9, -0.6), Vector3(0, 180, 18), 1.8],
	},
	"hunt_master": {   # (the cape and bow hang on the back, so these are held, worn at the hip or on a shoulder)
		"knight": ["hunt_shield", Vector3(0.0, 0.0, 0.26), Vector3(0, 0, 0), 0.95, "shield"],
		"barbarian": ["hunt_horn", Vector3(-0.6, -0.3, 0.25), Vector3(0, 60, -20), 0.85],
		"mage": ["hunt_totem", Vector3(0.0, 0.2, 0.05), Vector3(0, 0, -90), 1.25, "handslot.l"],
		"rogue": ["hunt_falcon", Vector3(0.05, 0.12, 0.7), Vector3(0, 0, 0), 0.85],
		"warden": ["hunt_spear", Vector3(-0.6, 0.9, -0.4), Vector3(0, 0, 15), 2.4],
	},
}
const SIG_DIR := "res://art/original/lantern/sig/%s.glb"


static func _signature(skel: Skeleton3D, root: Node3D, key: String, id: String) -> void:
	var s: Array = SIGNATURE.get(key, {}).get(id, [])
	if s.is_empty() or not ResourceLoader.exists(SIG_DIR % s[0]):
		return
	var piece: Node3D = (load(SIG_DIR % s[0]) as PackedScene).instantiate()
	piece.name = "OutfitSig"
	for m in piece.find_children("*", "MeshInstance3D", true, false):
		m.set_meta("fx", true)     # (its own colours: not the outfit's dye or the hit flash)
	piece.rotation_degrees = s[2]
	piece.scale = Vector3.ONE * float(s[3])
	piece.position = s[1]
	if s.size() > 4 and s[4] == "shield":
		_on_shield.call_deferred(skel, piece)
	elif s.size() > 4 and skel.find_bone(str(s[4])) >= 0:   # (held: the Mage carries the lantern in the free hand)
		HeroStyle._attachment(skel, str(s[4])).add_child(piece)
	else:
		root.add_child(piece)


## The Knight's lion face goes on the front of the shield he holds (it comes with his weapon,
## after the outfit, hence deferred); with no shield in hand it hangs on his back.
static func _on_shield(skel: Skeleton3D, piece: Node3D) -> void:
	if not is_instance_valid(skel):
		piece.free()
		return
	for att in skel.get_children():
		if att is BoneAttachment3D and str((att as BoneAttachment3D).bone_name) == "handslot.l":
			for m in att.find_children("*", "MeshInstance3D", true, false):
				if str(m.name).contains("Shield") and m.visible:
					m.add_child(piece)
					return
	var root := skel.find_child("OutfitLantern", true, false)
	if root:
		piece.position = Vector3(0.0, 0.15, -0.3)
		piece.rotation_degrees = Vector3(0, 180, 0)
		root.add_child(piece)
	else:
		piece.free()


## A head from HATS. An outfit's own helmet comes with it, in place of the hero's own hat (a
## head look the player picked goes before it: HeroStyle.dress).
static func helm(id: String, kind := "jade_helm") -> Node3D:
	var root := Node3D.new()
	root.name = "LanternHelm"
	var at: Vector3 = HELM.get(id, Vector3(0.0, 0.0, 1.0))
	var what: Array = HATS[kind]
	var m := _piece(root, what[1], false, what[0])
	m.position = Vector3(0, at.x, -at.y)
	m.scale = Vector3.ONE * at.z * (float(HELM_ROGUE.get(what[0], 1.0)) if id == "rogue" else 1.0)
	return root


## The dance lion's head for a hood, its jaw under the hero's chin.
static func hood(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "LanternHood"
	var at: Vector3 = HOOD.get(id, Vector3(0.0, 0.0, 1.0))
	var head := _piece(root, "LHood")
	head.position = Vector3(0, at.x, -at.y)
	head.scale = Vector3.ONE * at.z
	return root


# ---------------------------------------------------------------- the two dragons

## Both are sculpted straight, nose to tail, in one piece (drakes.glb), and bent along a path of
## POINTS places here: one mesh and one draw each, so a body never shows gaps.
const POINTS := 36
const DRAKE := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear_mipmap;
uniform vec3 path[36];
uniform vec3 ups[36];
uniform float len = 6.0;      // metres of sculpt from the first point to the last
uniform float neck = 0.5;     // its head keeps its shape up to here
uniform float size = 1.0;
uniform float shut = 100.0;   // metres of sculpt from its nose: the rest is still in the envelope, thin
uniform vec2 look = vec2(0.0);
uniform vec3 rim : source_color = vec3(1.0);
uniform float rim_k = 0.6;
uniform float lit = 1.0;
uniform float flash = 0.0;
uniform float tone = 1.0;     // under a run's stronger lights the painted colours would wash out
varying float along;
void vertex() {
	float s = -VERTEX.z;
	along = s / len;
	float t = max(s, neck);
	float f = t / len * 35.0;
	int i = int(clamp(floor(f), 1.0, 33.0));
	float u = f - float(i);
	vec3 a = path[i - 1];
	vec3 b = path[i];
	vec3 c = path[i + 1];
	vec3 d = path[i + 2];
	vec3 p = 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u);
	vec3 to_tail = normalize((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * u + 3.0 * (3.0 * b - a - 3.0 * c + d) * u * u);
	vec3 zz = -to_tail;
	vec3 xx = normalize(cross(mix(ups[i], ups[i + 1], u), zz));
	vec3 yy = cross(zz, xx);
	vec3 v = vec3(VERTEX.xy, t - s);
	vec3 n = NORMAL;
	vec3 tn = TANGENT;
	vec3 bn = BINORMAL;
	// the head looks about from its neck
	float w = 1.0 - smoothstep(neck - 0.05, neck + 0.12, s);
	float cy = cos(look.x * w); float sy = sin(look.x * w);
	float cp = cos(look.y * w); float sp = sin(look.y * w);
	mat3 r = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cp, sp), vec3(0.0, -sp, cp));
	v = r * v; n = r * n; tn = r * tn; bn = r * bn;
	VERTEX = p + (xx * v.x + yy * v.y + zz * v.z) * size * (1.0 - 0.85 * smoothstep(shut - 0.30, shut - 0.05, s));
	NORMAL = normalize(xx * n.x + yy * n.y + zz * n.z);
	TANGENT = normalize(xx * tn.x + yy * tn.y + zz * tn.z);
	BINORMAL = normalize(xx * bn.x + yy * bn.y + zz * bn.z);
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	ALBEDO = mix(c, c * c, (1.0 - tone) * 1.2) * tone;
	NORMAL_MAP = texture(nrm, UV).rgb;
	ROUGHNESS = 0.5;
	SPECULAR = 0.5;
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	float run = smoothstep(0.86, 1.0, sin(along * 9.0 - TIME * 2.2) * 0.5 + 0.5);
	EMISSION = texture(glow, UV).rgb * (1.1 + 1.6 * flash) * lit + c * run * 0.45 * lit + rim * edge * (rim_k + flash);
}
"""


static func _drake_mat(jade: bool) -> ShaderMaterial:
	if _drake == null:
		_drake = Shader.new()
		_drake.code = DRAKE
	var m := ShaderMaterial.new()
	m.shader = _drake
	m.set_shader_parameter("tex", load(LanternDress.DIR % "drakes_diffuse.webp"))
	m.set_shader_parameter("nrm", load(LanternDress.DIR % "drakes_normal.webp"))
	m.set_shader_parameter("glow", load(LanternDress.DIR % "drakes_glow.webp"))
	m.set_shader_parameter("rim", Color(0.35, 1.0, 0.7) if jade else Color(1.0, 0.62, 0.25))
	m.set_shader_parameter("rim_k", 0.55 if jade else 0.35)
	return m


## A dragon that is bent along `pts` (head first) every frame.
class Drake extends Node3D:
	var size := 1.0
	var length := 6.0      # (metres of the sculpt, nose to the end of its body)
	var pulse := 0.0       # (a dash or a kill)
	var mat: ShaderMaterial
	var pts := PackedVector3Array()
	var ups := PackedVector3Array()
	var in_run := false
	var _t := 0.0

	func _setup(part: String, jade: bool) -> void:
		_t = randf() * 20.0
		pts.resize(LanternLooks.POINTS)
		ups.resize(LanternLooks.POINTS)
		ups.fill(Vector3.UP)
		mat = LanternLooks._drake_mat(jade)
		mat.set_shader_parameter("len", length)
		mat.set_shader_parameter("size", size)
		if in_run:
			mat.set_shader_parameter("tone", 0.78 if jade else 0.62)
			mat.set_shader_parameter("lit", 0.6)
			mat.set_shader_parameter("rim_k", 0.3 if jade else 0.15)
		var mi := MeshInstance3D.new()
		mi.name = part
		mi.mesh = LanternDress.part(part, "drakes")
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(-2.2, -0.6, -2.2), Vector3(4.4, 4.4, 4.4))   # (the shader moves it)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("fx", true)
		add_child(mi)

	func _send(look: Vector2) -> void:
		mat.set_shader_parameter("path", pts)
		mat.set_shader_parameter("ups", ups)
		mat.set_shader_parameter("look", look)
		mat.set_shader_parameter("flash", sin(PI * minf(pulse, 1.0)))


## The paper dragon of the dance: it swims round its owner on a leaning ring, high on the far
## side and low on the side the camera is, so it never crosses the hero's face.
class Paper extends Drake:
	var radius := 1.05
	var height := 1.1
	var lean := 0.7        # (+: low in front, on the Heroes screen; -: in a run, where the camera is at +Z)
	var speed := 1.5
	var _a := 0.0

	func _init() -> void:
		name = "PrizePaperDragon"

	func _ready() -> void:
		_a = randf() * TAU
		length = 5.2
		mat = null
		_setup("PDrake", false)
		mat.set_shader_parameter("neck", 0.62)
		_process(0.0)

	func _at(a: float) -> Vector3:
		return Vector3(cos(a) * radius, height + lean * sin(a) + 0.10 * sin(a * 3.0 + _t * 2.4), sin(a) * radius)

	func _process(delta: float) -> void:
		_t += delta
		pulse = maxf(0.0, pulse - delta * 1.6)
		_a += delta * speed * (1.0 + 2.2 * pulse)
		var step := length * size / (LanternLooks.POINTS - 1)
		var a := _a
		for i in LanternLooks.POINTS:
			var p := _at(a)
			pts[i] = p
			ups[i] = (Vector3.UP + Vector3(cos(a), 0.0, sin(a)) * (0.35 + 0.35 * sin(a * 2.0 + _t * 3.0))).normalized()
			a -= step / maxf(0.3, (_at(a + 0.02) - p).length() / 0.02)
		_send(Vector2(0.18 * sin(_t * 2.6), 0.12 * sin(_t * 3.4)))


static func paper_dragon(k: float, stage: bool) -> Node3D:
	var d := Paper.new()
	d.in_run = not stage
	d.size = 0.86 * k if stage else 0.76   # (smaller in a run: it must not hide a skeleton or a danger line)
	d.radius = 1.08 if stage else 0.98
	d.height = 1.12 if stage else 1.05
	d.lean = 0.86 if stage else -0.5
	return d


## The great dragon of jade: its tail in front of the hero's feet, once round behind them, and up
## over their shoulder, where it looks out at the camera. It roars on a kill.
class Jade extends Drake:
	## its spine from the tail up (+Z is behind the hero), and which way its back faces there
	const RISE := [[Vector3(0.92, 0.62, 0.66), Vector3(-0.3, 1.0, 0.5)], [Vector3(1.22, 1.22, 0.62), Vector3(0.1, 0.35, 1.0)],
		[Vector3(1.10, 1.84, 0.50), Vector3(0.0, 0.35, 1.0)], [Vector3(0.98, 2.16, 0.12), Vector3(0, 1.0, 0.35)],
		[Vector3(0.94, 2.12, -0.42), Vector3(0, 1.0, 0.0)], [Vector3(0.92, 2.02, -0.95), Vector3(0, 1.0, 0.0)]]
	static var _rest := PackedVector3Array()
	static var _back := PackedVector3Array()

	func _init() -> void:
		name = "PrizeJadeDragon"

	func _ready() -> void:
		length = 5.95
		if _rest.is_empty():
			_make_path()
		_setup("JDrake", true)
		mat.set_shader_parameter("neck", 0.56)
		_process(0.0)

	static func _make_path() -> void:
		var c: Array = []
		for i in 15:
			var v := i / 14.0
			var a := deg_to_rad(lerpf(-20.0, -298.0, v))
			var r := 0.98 + 0.08 * sin(v * 15.0)
			c.append([Vector3(cos(a) * r, 0.10 + 0.10 * v + 0.05 * sin(v * 12.0) * (1.0 - v) + 0.16 * smoothstep(0.75, 1.0, v), sin(a) * r), Vector3.UP])
		c.append_array(RISE)
		var fine := PackedVector3Array()
		var ups_ := PackedVector3Array()
		for i in c.size() - 1:
			var p0: Vector3 = c[maxi(i - 1, 0)][0]
			var p3: Vector3 = c[mini(i + 2, c.size() - 1)][0]
			for j in 12:
				var u := j / 12.0
				fine.append((c[i][0] as Vector3).cubic_interpolate(c[i + 1][0], p0, p3, u))
				ups_.append((c[i][1] as Vector3).lerp(c[i + 1][1], u))
		fine.append(c[-1][0])
		ups_.append(c[-1][1])
		fine.reverse()
		ups_.reverse()
		var total := 0.0
		for i in fine.size() - 1:
			total += fine[i].distance_to(fine[i + 1])
		var n := LanternLooks.POINTS
		var j := 0
		var gone := 0.0
		for i in n:
			var want := total * i / (n - 1)
			while j < fine.size() - 2 and gone + fine[j].distance_to(fine[j + 1]) < want:
				gone += fine[j].distance_to(fine[j + 1])
				j += 1
			var u := clampf((want - gone) / maxf(0.0001, fine[j].distance_to(fine[j + 1])), 0.0, 1.0)
			_rest.append(fine[j].lerp(fine[j + 1], u))
			_back.append(ups_[j].lerp(ups_[j + 1], u).normalized())

	func _process(delta: float) -> void:
		_t += delta
		pulse = maxf(0.0, pulse - delta * 1.4)
		var up := sin(PI * minf(pulse * 1.2, 1.0))
		var n := LanternLooks.POINTS
		for i in n:
			var u := float(i) / (n - 1)
			var w := smoothstep(0.42, 0.0, u)   # (the neck sways most)
			var p := _rest[i]
			p += Vector3(0.07 * sin(_t * 0.9 + u * 5.0), 0.05 * sin(_t * 1.5 + u * 6.0) + 0.14 * up, -0.05 * sin(_t * 1.1 + u * 4.0) - 0.12 * up) * w
			var flat := Vector3(p.x, 0.0, p.z) * (1.0 - w)
			p += flat * 0.035 * sin(u * 26.0 + _t * 2.2)   # (a wave runs down to its tail)
			p.y += 0.02 * (1.0 - w) * sin(u * 20.0 + _t * 2.0)
			pts[i] = p
			ups[i] = _back[i]
		_send(Vector2(0.24 * sin(_t * 0.7), 0.10 * sin(_t * 1.3) - 0.25 * up))


## Lantern Light's own lanterns: paper lanterns that hang in the air round whoever wears it, each
## swaying on its own, turning slowly, warm light round each (Fx.glow_trail). One mesh drawn
## five times.
class Lamps extends MultiMeshInstance3D:
	const N := 5
	const SIZE := 1.5
	var run := false
	var _t := randf() * 20.0
	var _light: MultiMeshInstance3D
	static var _halo: StandardMaterial3D

	func _init(in_run := false) -> void:
		name = "GlowLamps"
		run = in_run
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = LanternDress.part("Lamp", "prizes")
		multimesh.instance_count = N
		material_override = LanternDress.sheet(true, "prizes")
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-1.6, -0.3, -1.6), Vector3(3.2, 2.8, 3.2))
		set_meta("fx", true)
		var q := QuadMesh.new()
		q.size = Vector2(0.95, 0.95)
		_light = MultiMeshInstance3D.new()
		_light.multimesh = MultiMesh.new()
		_light.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_light.multimesh.mesh = q
		_light.multimesh.instance_count = N
		_light.material_override = _halo_mat()
		_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light.custom_aabb = custom_aabb
		_light.set_meta("fx", true)
		add_child(_light)

	## (Its own: the hall's halo writes no alpha, and on the see-through hero stage it left black
	## squares.)
	static func _halo_mat() -> StandardMaterial3D:
		if _halo == null:
			_halo = StandardMaterial3D.new()
			_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_halo.albedo_color = Color(1.0, 0.5, 0.16, 0.42)
			_halo.albedo_texture = U.soft_circle()
			_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			_halo.disable_fog = true
		return _halo

	func _process(delta: float) -> void:
		_t += delta
		for i in N:
			var a := TAU * i / N + _t * 0.42
			var r := (1.02 if run else 1.0) + 0.05 * sin(_t * 0.9 + i * 2.1)
			# (on the pedestal the far ones hang high and the near ones low, clear of the face)
			var h := (0.6 + 0.16 * sin(_t * 1.1 + i * 1.7)) if run else (0.92 + 0.52 * sin(a) + 0.07 * sin(_t * 1.2 + i * 1.7))
			var b := Basis(Vector3(cos(a), 0, sin(a)), 0.2 * sin(_t * 1.7 + i * 1.3)) * Basis(Vector3.UP, a + 0.4 * sin(_t * 0.7 + i))
			var at := Vector3(cos(a) * r, h, sin(a) * r)
			multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * SIZE), at))
			_light.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))


## New Year's own fireworks: one after another a spark climbs beside its wearer and opens into a
## flower of stars that hangs, falls and goes out (Fx.glow_trail). One mesh, 66 stars.
class Bursts extends MultiMeshInstance3D:
	const SHELLS := 3
	const STARS := 22
	const TIME := 1.7
	var run := false
	var _t := randf() * TIME
	var _was := PackedInt32Array([-1, -1, -1])
	var _at := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	var _col: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE]

	func _init(in_run := false) -> void:
		name = "GlowBursts"
		run = in_run
		var q := QuadMesh.new()
		q.size = Vector2(0.19, 0.19)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = Reliquary.star_tex()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.disable_fog = true
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = q
		multimesh.instance_count = SHELLS * STARS
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-2, -0.2, -2), Vector3(4, 3.4, 4))
		set_meta("fx", true)

	func _process(delta: float) -> void:
		_t += delta
		for k in SHELLS:
			var ph := _t / TIME + float(k) / SHELLS
			var u := fmod(ph, 1.0)
			if int(ph) != _was[k]:
				_was[k] = int(ph)
				# (beside and behind the hero, never in front of the face)
				var a := randf_range(-0.25, PI + 0.25) if not run else randf() * TAU
				_at[k] = Vector3(cos(a) * randf_range(0.85, 1.1), randf_range(1.35, 2.05) if not run else randf_range(0.5, 1.0), sin(a) * randf_range(0.6, 0.9))
				_col[k] = Firework.COLS[(_was[k] * 2 + k) % Firework.COLS.size()]
			for i in STARS:
				var p := _at[k]
				var s := 0.0
				var c := _col[k]
				if u < 0.22:   # the spark on its way up, a short tail behind it
					var v := u / 0.22 - 0.05 * i
					if v > 0.0 and i < 6:
						p = Vector3(p.x, lerpf(0.05, p.y, 1.0 - (1.0 - v) * (1.0 - v)), p.z)
						s = 1.0 - 0.15 * i
						c = Color(1.0, 0.85, 0.5)
				else:
					var v := (u - 0.22) / 0.78
					var up := acos(1.0 - 2.0 * (i + 0.5) / STARS)
					var rd := i * 2.39996 + _was[k]
					var out := (0.62 if run else 0.56) * (1.0 - pow(1.0 - v, 3.0))
					p += Vector3(sin(up) * cos(rd), cos(up), sin(up) * sin(rd)) * out - Vector3(0, 0.34 * v * v, 0)
					s = (1.0 - smoothstep(0.45, 1.0, v)) * (0.85 + 0.35 * sin(v * 40.0 + i * 2.0)) + 1.5 * exp(-v * 18.0)
					c = c.lerp(Color.WHITE, 0.55 * exp(-v * 6.0))
				var n := k * STARS + i
				multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, s * (1.25 if run else 1.0))), p))
				multimesh.set_instance_color(n, c)


## The Jade Dragon glow's own: three flaming pearls that chase each other round whoever wears it,
## rising and dipping, each drawing a tail of jade fire (Fx.glow_trail).
class Pearls extends MultiMeshInstance3D:
	const N := 3
	const TAIL := 22
	var run := false
	var _t := randf() * 20.0
	var _balls: MultiMeshInstance3D
	static var _nacre: StandardMaterial3D

	func _init(in_run := false) -> void:
		name = "GlowPearls"
		run = in_run
		var q := QuadMesh.new()
		q.size = Vector2(0.34, 0.34)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = U.soft_circle()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.disable_fog = true
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.mesh = q
		multimesh.instance_count = N * TAIL
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		custom_aabb = AABB(Vector3(-1.6, -0.3, -1.6), Vector3(3.2, 2.8, 3.2))
		set_meta("fx", true)
		if _nacre == null:
			_nacre = StandardMaterial3D.new()
			_nacre.albedo_color = Color(0.62, 0.95, 0.8)
			_nacre.roughness = 0.2
			_nacre.emission_enabled = true
			_nacre.emission = Color(0.25, 0.8, 0.55)
			_nacre.emission_energy_multiplier = 0.35
			_nacre.rim_enabled = true
			_nacre.rim = 0.6
		var ball := SphereMesh.new()
		ball.radius = 0.095
		ball.height = 0.19
		ball.radial_segments = 14
		ball.rings = 8
		_balls = MultiMeshInstance3D.new()
		_balls.multimesh = MultiMesh.new()
		_balls.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_balls.multimesh.mesh = ball
		_balls.multimesh.instance_count = N
		_balls.material_override = _nacre
		_balls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_balls.custom_aabb = custom_aabb
		_balls.set_meta("fx", true)
		add_child(_balls)

	func _at(i: int, t: float) -> Vector3:
		var a := TAU * i / N - t * 1.7
		var h := (0.62 + 0.22 * sin(t * 2.3 + i * 2.1)) if run else (0.80 + 0.42 * sin(a) + 0.14 * sin(t * 2.3 + i * 2.1))
		return Vector3(cos(a) * 1.02, h, sin(a) * 1.02)

	func _process(delta: float) -> void:
		_t += delta
		for i in N:
			_balls.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.25 if run else 1.0)), _at(i, _t)))
			for k in TAIL:
				var u := float(k) / TAIL
				var p := _at(i, _t - 0.030 * k)
				p.y += 0.10 * u * sin(_t * 9.0 - k * 0.8) + 0.16 * u * u
				var n := i * TAIL + k
				multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.35, 0.25, u)), p))
				multimesh.set_instance_color(n, Color(0.4, 1.0, 0.6).lerp(Color(0.03, 0.8, 0.42), smoothstep(0.0, 0.4, u)) * (0.5 * (1.0 - u)))


## The paper dragon in the Red Envelope (ChestShow): it flies up out of the envelope's mouth, once
## round behind the prize, and looks out over it. `out` 0: all of it still inside .. 1: out.
class Rise extends Drake:
	const WAY := [[Vector3(0.05, 0.90, 0.0), Vector3(-1.0, 0.1, 0.0)], [Vector3(0.26, 1.06, 0.04), Vector3(-0.7, 0.7, 0.0)],
		[Vector3(0.55, 1.20, -0.04), Vector3(0.1, 1.0, 0.2)], [Vector3(0.60, 1.40, -0.34), Vector3(0.5, 1.0, 0.1)],
		[Vector3(0.28, 1.54, -0.60), Vector3(0.2, 1.0, -0.4)], [Vector3(-0.22, 1.66, -0.60), Vector3(-0.2, 1.0, -0.4)],
		[Vector3(-0.60, 1.74, -0.36), Vector3(-0.4, 1.0, 0.0)], [Vector3(-0.72, 1.74, 0.0), Vector3(-0.2, 1.0, 0.0)],
		[Vector3(-0.66, 1.64, 0.34), Vector3(0.0, 1.0, 0.1)]]
	const STEPS := 128
	static var _way := PackedVector3Array()
	static var _way_up := PackedVector3Array()
	static var _long := 1.0

	func _init() -> void:
		name = "EnvelopeDragon"
		size = 0.5
		set_process(false)

	func _ready() -> void:
		length = 5.2
		if _way.is_empty():
			_make_way()
		_setup("PDrake", false)
		mat.set_shader_parameter("neck", 0.62)
		mat.set_shader_parameter("lit", 0.6)
		mat.set_shader_parameter("rim_k", 0.2)

	static func _make_way() -> void:
		var fine := PackedVector3Array()
		var up := PackedVector3Array()
		for i in WAY.size() - 1:
			var p0: Vector3 = WAY[maxi(i - 1, 0)][0]
			var p3: Vector3 = WAY[mini(i + 2, WAY.size() - 1)][0]
			for j in 24:
				var u := j / 24.0
				fine.append((WAY[i][0] as Vector3).cubic_interpolate(WAY[i + 1][0], p0, p3, u))
				up.append((WAY[i][1] as Vector3).lerp(WAY[i + 1][1], u).normalized())
		fine.append(WAY[-1][0])
		up.append((WAY[-1][1] as Vector3).normalized())
		_long = 0.0
		for i in fine.size() - 1:
			_long += fine[i].distance_to(fine[i + 1])
		var j := 0
		var gone := 0.0
		for i in STEPS:
			var want := _long * i / (STEPS - 1)
			while j < fine.size() - 2 and gone + fine[j].distance_to(fine[j + 1]) < want:
				gone += fine[j].distance_to(fine[j + 1])
				j += 1
			var u := clampf((want - gone) / maxf(0.0001, fine[j].distance_to(fine[j + 1])), 0.0, 1.0)
			_way.append(fine[j].lerp(fine[j + 1], u))
			_way_up.append(up[j].lerp(up[j + 1], u).normalized())

	func tint(col: Color) -> void:
		mat.set_shader_parameter("rim", col.lerp(Color(1.0, 0.62, 0.25), 0.4))

	func pose(out: float, t: float, roar := 0.0) -> void:
		var n := LanternLooks.POINTS
		for i in n:
			var s := _long * (out - float(i) / (n - 1))
			if s <= 0.0:   # (still inside: folded up in the envelope)
				pts[i] = _way[0] - Vector3(0, 0.45 * (1.0 - exp(s / 0.45)), 0)
				ups[i] = _way_up[0]
				continue
			var f := s / _long * (STEPS - 1)
			var a := mini(int(f), STEPS - 2)
			var w := smoothstep(0.0, 0.5, s)
			pts[i] = _way[a].lerp(_way[a + 1], f - a) + Vector3(0.03 * sin(t * 1.3 + s * 3.0), 0.035 * sin(t * 1.9 - s * 4.0), 0.02 * sin(t * 1.6 + s * 3.0)) * w
			ups[i] = _way_up[a].lerp(_way_up[a + 1], f - a)
		mat.set_shader_parameter("shut", maxf(0.9, length * out))
		pulse = 0.5 * roar
		_send(Vector2(0.25 + 0.16 * sin(t * 0.9), 0.1 * sin(t * 1.4) - 0.3 * roar))


static func jade_dragon(k: float, stage: bool) -> Node3D:
	var d := Jade.new()
	d.in_run = not stage
	d.size = 1.12
	d.scale = Vector3.ONE * (1.0 if stage else 0.86)   # (smaller in a run, see paper_dragon)
	if not stage:
		d.rotation.y = PI   # (in a run the far side is -Z: it rises there and looks at the camera)
	return d
