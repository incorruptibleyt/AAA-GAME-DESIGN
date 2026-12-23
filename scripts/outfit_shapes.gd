class_name OutfitShapes
extends RefCounted
## Version 353 (visual review fix 9, "outfits that change shape"): the outfits were one body
## recoloured. Each now adds its own shapes where the run camera (above and behind the hero)
## sees them: on the shoulders, round the collar and down the back. They take the outfit's
## own two colours (OUTFITS a and b in hero_style.gd), whatever the hero.

static var _mats := {}


## A material for an outfit's part: `tone` is "a" (its main colour), "b" (its trim), or a
## fixed one (gold, white...), lit a little so it reads from far above.
static func _m(outfit: String, tone: String, rough := 0.7, glow := 0.12) -> Material:
	var key := outfit + "/" + tone
	if not _mats.has(key):
		var o: Dictionary = HeroStyle.OUTFITS.get(outfit, HeroStyle.extra("outfit", outfit))   # (v445: the prize outfits too)
		if outfit == "crypt":   # (v397: the Crypt King's own parts: obsidian, trimmed in gold)
			o = {"a": HeroStyle.PASS_OUTFIT.obsidian.lightened(0.08), "b": HeroStyle.PASS_OUTFIT.gold}
		var c: Color
		match tone:
			"a": c = o.get("a", Color.GRAY)
			"b": c = o.get("b", Color.WHITE)
			"a_dark": c = (o.get("a", Color.GRAY) as Color).darkened(0.35)
			"a_light": c = (o.get("a", Color.GRAY) as Color).lightened(0.3)
			"gold": c = Color(1.0, 0.78, 0.3)
			"silver": c = Color(0.85, 0.88, 0.95)
			"leaf_light": c = Color(0.45, 0.75, 0.3)
			"bark": c = Color(0.42, 0.28, 0.16)
			"ermine": c = Color(0.97, 0.96, 0.93)
			"black": c = Color(0.06, 0.06, 0.08)
			# (v687, review of 686: Plaguebone's hats drew as flat black holes with no shape; an
			# oiled leather dark enough to read as black, light enough to show its folds)
			"leather": c = Color(0.19, 0.18, 0.17)
			"coal": c = Color(0.12, 0.1, 0.1)
			# (v709, review of 708: "Plaguebone still renders as flat unlit black slabs": crow
			# feathers, blue-black with a sheen, so their shape shows on a dark shop shelf)
			"crow": c = Color(0.16, 0.2, 0.3)
			"crow_green": c = Color(0.12, 0.26, 0.2)
			"fire": c = Color(1.0, 0.55, 0.12)
			"fire_hot": c = Color(1.0, 0.85, 0.4)
			"ice": c = Color(0.65, 0.9, 1.0)
			"glacier": c = Color(0.18, 0.45, 0.95)   # (v354: pale ice vanished on the pale Frost outfit)
			"bone": c = Color(0.92, 0.88, 0.78)
			"shell": c = Color(0.97, 0.82, 0.7)
			"shell_in": c = Color(0.95, 0.5, 0.55)
			"diamond_deep": c = Color(0.35, 0.6, 1.0)
			# (v445: the prize outfits' glowing parts, cached apart from their plain ones)
			"a_glow": c = o.get("a", Color.GRAY)
			"b_glow": c = o.get("b", Color.WHITE)
			"white_glow": c = Color(0.85, 0.95, 1.0)
			"ghost": c = Color(0.45, 0.95, 0.78)
			"sea_flesh": c = Color(0.3, 0.55, 0.75)
			"brew": c = Color(0.35, 0.85, 0.15)
			"cloud": c = Color(0.72, 0.74, 0.8)
			"cloud_dark": c = Color(0.5, 0.52, 0.6)
			"iron": c = Color(0.28, 0.24, 0.24)
			"ghost_deep": c = Color(0.25, 0.7, 0.6)
			"b_dark": c = (o.get("b", Color.WHITE) as Color).darkened(0.4)
			"ice_crack": c = Color(0.3, 0.7, 1.0)
			"pink": c = Color(1.0, 0.62, 0.82)
			"mint": c = Color(0.55, 1.0, 0.8)
			"sky": c = Color(0.55, 0.78, 1.0)
			"violet": c = Color(0.72, 0.45, 1.0)
			"lily": c = Color(0.92, 0.82, 1.0)
			_: c = Color.WHITE
		_mats[key] = U.mat(c, rough, glow)
	return _mats[key]


static func _on(skel: Skeleton3D, bone: String) -> BoneAttachment3D:
	return HeroStyle._attachment(skel, bone) if skel.find_bone(bone) >= 0 else null


## A fresh holder for an outfit's parts on `att` (one dressed before is taken off first).
static func _root(att: Node3D) -> Node3D:
	for n in att.get_children():
		if str(n.name).begins_with("OutfitShape"):
			att.remove_child(n)
			n.queue_free()
	var root := Node3D.new()
	root.name = "OutfitShape"
	root.scale = Vector3.ONE * 1.45   # (the heroes' big heads hide anything smaller from above)
	var sid := sculpt_of(att.get_parent())
	if sid != "":
		root.scale *= float(SCULPT_CHEST_SCALE.get(sid, 0.9))
		root.position = SCULPT_CHEST.get(sid, Vector3.ZERO)
	att.add_child(root)
	return root


## Version 709 (12-critic review of 708, step-back 2: "the add-ons don't fit the new sculpted
## head: Forest sticks an acorn over Bram's mouth, Ghostwalk's collar is a black bar across
## Bjorn's mouth, Plaguebone's goggles sit on the hair"): the shapes were placed on KayKit's
## heroes, whose big square heads sit high over a deep chest. The sculpted heroes (v700) have
## round heads that come down to the shoulders, a slimmer chest, and the face lower on the
## head bone. On them the chest shapes sit lower, a little smaller and nearer the body
## (offset in the chest bone's space: up, forward), and the face masks sit on the sculpt's own
## face, sized to its head (HeroSculpt.HEAD_FIT).
## Production lookover (Dec 8, every outfit pictured on every sculpted hero): at 0.9 the
## collars still stood round the chin and mouth (Frost, Bonecarved, Frostbite) and the
## shoulder shells stood off the sculpts' narrower shoulders (Ivory, Gilded, Sunforged, Sea).
## Smaller and lower, the collars sit on the shoulders under the chin and the shells on the
## arms.
const SCULPT_CHEST_SCALE := {"knight": 0.75, "barbarian": 0.75, "mage": 0.75, "rogue": 0.75, "warden": 0.75}
## Hard-pass fix 6a: 0.2 down put the shells on the belly and the collars round the waist of
## Wren and Hollis (their chins are higher than Bram's helmet); 0.12 down sits them on the
## shoulders of all five.
const SCULPT_CHEST := {"knight": Vector3(0, -0.12, -0.04), "barbarian": Vector3(0, -0.12, -0.04),
	"mage": Vector3(0, -0.12, -0.04), "rogue": Vector3(0, -0.12, -0.04), "warden": Vector3(0, -0.12, -0.04)}
## Hard-pass fix 6a: the hip pieces (belt, skirt, kilt, coat tails) on each sculpt, sized to
## its waist (measured in the lab, arms left out: the sculpts are a fifth slimmer than
## KayKit's heroes there, and the Knight's belt stood off Wren's waist as a ring).
const SCULPT_HIPS := {"knight": 0.85, "barbarian": 0.85, "mage": 0.8, "rogue": 0.78, "warden": 0.9}
## ... deeper front to back, and forward (Quill's coat hangs in front of her hips: a robe
## any slimmer lets its front panel show through).
const SCULPT_HIPS_Z := {"mage": [1.35, 0.05]}
## Hard-pass fix 6a: where a cloak hangs on each sculpt, from the chest bone: KayKit's cloak
## top stood level with the sculpts' chins and, on Hollis (no cape of his own), a hand behind
## his back. Measured in the lab from the meshes (shoulder top, back at the chest): the top
## comes down to each sculpt's shoulders and forward onto its back. [offset, scale]
const SCULPT_BACK := {"knight": [Vector3(0, -0.09, 0.0), 0.9], "barbarian": [Vector3(0, -0.12, 0.02), 0.9],
	"mage": [Vector3(0, -0.11, 0.0), 0.9], "rogue": [Vector3(0, -0.06, 0.0), 0.9], "warden": [Vector3(0, -0.05, 0.14), 0.85]}
## The middle of the face on a sculpt, from the head bone (up, forward); KayKit's is FACE_Y, FACE_Z.
const SCULPT_FACE := {"knight": Vector2(0.26, 0.39), "barbarian": Vector2(0.15, 0.35),
	"mage": Vector2(0.36, 0.42), "rogue": Vector2(0.33, 0.38), "warden": Vector2(0.33, 0.38)}


## Whether the hero being dressed is a sculpt (set by dress(); the shapes' own builders read it).
static var _sc := false


## The sculpted hero (HeroSculpt) whose skeleton `n` is ("knight"), or "" for KayKit's.
static func sculpt_of(n: Node) -> String:
	return str(n.get_meta("sculpt", "")) if n != null else ""


## A cone (a spike, a flame, a strip) from `from` pointing along `dir`. (U.cone turns
## round its middle: this one grows out of where it starts.)
static func _ray(parent: Node3D, r: float, length: float, mat: Material, from: Vector3, dir: Vector3, top := 0.0) -> MeshInstance3D:
	var c := U.cone(parent, r, length, mat, Vector3.ZERO, top)
	var d := dir.normalized()
	var b := Basis(Vector3.RIGHT, PI) if d.dot(Vector3.UP) < -0.999 else Basis(Quaternion(Vector3.UP, d))
	c.transform = Transform3D(b, from + d * length * 0.5)
	return c


## The outfit's parts keep their own colours: the hero's outfit pattern, glow line and hit
## flash (CharacterVisual) leave them alone.
static func _keep(root: Node3D) -> void:
	for n in root.get_children():
		n.set_meta("fx", true)
		n.set_meta("mark", true)   # (but they hide the hero's body: see CharacterVisual._marked)


## The outfits whose shapes are switched on (the rest come one build at a time).
const READY := ["crimson", "forest", "midnight", "ivory", "shadow", "royal", "ember", "frost",
	"rose", "sea", "gold", "bone", "diamond", "mythic", "legend", "crypt"]


## Dec 8 2026 (Jesse, before production: "the game has terrible outfits... both how they fit
## and are designed"): the shapes were built for KayKit's square heroes and stuck onto the
## sculpted ones (spikes over Hollis's face, the Crypt King set a pile of balls). On a sculpt
## an outfit was its colours and pattern only.
## Hard-pass fix 6a (Dec 12, "146 of 175 outfit slots are recolours"): the shapes are refitted
## to the sculpts (the chest pieces higher, on the shoulders; the cloaks on each sculpt's own
## back, under the head; no flat collar discs round the neck), and each outfit's shapes are
## switched on only for the heroes they were checked to fit, one at a time (pictured from
## four sides and judged by a fresh critic: nothing stuck on, floating or through the body).
## The rest stay colours and pattern. An outfit with a sculpt of its own (HeroSculpt) takes
## no shapes: its body is already its own.
## outfit -> the sculpted heroes its body shapes (shoulders, collar, cloak, hips) go on.
## (Dec 12: none yet. Two fresh critics failed every shoulder, collar, cloak, skirt, kilt and
## coat on the sculpts: plain balls and boxes, stiff board cloaks, the hero's own clothes
## poking through. Those need pieces sculpted for each hero, not built from shapes.)
const SCULPT_READY := {}
## outfit -> the sculpted heroes its head shapes go on (the piece on Bram's helmet or Wren's
## hood, the crest on top, the dressed wizard hat, a face mask). Only the ones a fresh critic
## passed from all four sides (Dec 12): fins, horns, wings and small crowns seated on Bram's
## helmet, a crown, ears or a spike on Wren's hood, a wreath or ermine on Quill's hat.
const SCULPT_HEAD := {
	"bonecarved": ["knight"], "crystal_sprint": ["knight"], "diamond": ["knight"], "frost": ["knight"],
	"frostbite": ["knight"], "ivory": ["knight"], "magma": ["knight"], "pacesetter": ["knight"],
	"prism": ["knight"], "royal": ["knight", "rogue", "mage"], "shadow": ["knight"],
	"shadowflame": ["knight", "rogue"], "silver_moon": ["knight"], "sunforged": ["knight"],
	"thunder": ["knight", "rogue"], "forest": ["mage"],
}
## ... but not its piece round the head (OutfitHeads): Royal's fur ruff, a ring of round
## puffs round the neck, failed; its crown passed.
const SCULPT_NO_PIECE := {"royal": ["knight", "rogue"]}
## outfit -> the sculpted heroes that wear only its cut (the robe, skirt or coat at the hips
## and the cloak down the back), when the rest of its body shapes stay off.
const SCULPT_CUT := {}


## Whether outfit `key`'s body shapes go on sculpted hero `sid` ("" = a KayKit hero: always).
static func body_ok(sid: String, key: String) -> bool:
	return sid == "" or (not HeroSculpt.has_outfit(sid, key) and (SCULPT_READY.get(key, []) as Array).has(sid))


## ... and only its cut.
static func cut_ok(sid: String, key: String) -> bool:
	return body_ok(sid, key) or (not HeroSculpt.has_outfit(sid, key) and (SCULPT_CUT.get(key, []) as Array).has(sid))


## ... and its head shapes.
static func head_ok(sid: String, key: String) -> bool:
	return sid == "" or (not HeroSculpt.has_outfit(sid, key) and (SCULPT_HEAD.get(key, []) as Array).has(sid))


## ... and its piece round the helmet or hood (OutfitHeads).
static func piece_ok(sid: String, key: String) -> bool:
	return head_ok(sid, key) and not (sid != "" and (SCULPT_NO_PIECE.get(key, []) as Array).has(sid))


## Takes every outfit shape (chest, cut, cloak, mask, hat, crest) off a hero.
static func strip(skel: Skeleton3D) -> void:
	for n in skel.find_children("Outfit*", "Node3D", true, false):
		if is_instance_valid(n) and str(n.name).begins_with("Outfit"):
			n.get_parent().remove_child(n)
			n.queue_free()


## Puts outfit `key`'s shapes on a hero's skeleton. `wings`: the hero wears Legend wings
## (nothing hangs down the back then: it would go through them).
static func dress(skel: Skeleton3D, key: String, wings := false, id := "", no_cloak := false) -> void:
	var sid := sculpt_of(skel)
	_sc = sid != ""
	if LanternLooks.BACKS.has(key):   # (a whole sculpted costume, the same on every hero)
		strip(skel)
		LanternLooks.dress(skel, key, id, wings or no_cloak)
		return
	var body := body_ok(sid, key)
	var head := head_ok(sid, key)
	var cut := cut_ok(sid, key)
	if _sc:   # (fix 6a: each part below puts back only what is on for this sculpt)
		strip(skel)
		if not cut and not head:
			return
	if cut:
		_cut(skel, id, key, wings or no_cloak)
	if head:
		_face(skel, key)
	if key in MORE:
		if body:
			_more(skel, key, wings or no_cloak)
		if head:
			_hat(skel, key)
		return
	if key not in READY:
		return
	if body:
		match key:
			"crimson": _velvet(skel, key, wings)
			"forest": _forest(skel, key)
			"midnight": _midnight(skel, key, wings)
			"ivory": _ivory(skel, key)
			"shadow": _shadow(skel, key)
			"royal": _royal(skel, key, wings)
			"ember": _ember(skel, key)
			"frost": _frost(skel, key)
			"rose": _lilac(skel, key)
			"sea": _sea(skel, key)
			"gold": _gilded(skel, key, wings)
			"bone": _bone(skel, key)
			"diamond": _diamond(skel, key)
			"mythic": _mythic(skel, key)
			"legend": _legend(skel, key)
			"crypt": _crypt(skel, key, wings)
	if head:
		_hat(skel, key)
		_crest(skel, key, id)


## v485 (review of 479, fix 9, "the item is the thing you see"): a mask worn ON THE FACE,
## for the outfits whose story is a mask: Plaguebone's long bone-white plague-doctor beak with
## brass-ringed lenses (it hung at the chest, behind the weapon), and Toxic's gas mask with two
## filter drums (the outfit was a lime body wash). Parts sit on the head bone, in front of the
## face; one worn before is taken off first.
static func _face(skel: Skeleton3D, o: String) -> void:
	if skel.find_bone("head") < 0:
		return
	var att := _on(skel, "head")
	for n in att.get_children():
		if str(n.name).begins_with("OutfitFace"):
			att.remove_child(n)
			n.queue_free()
	if o != "plaguebone" and o != "toxic":
		return
	var root := Node3D.new()
	root.name = "OutfitFace"
	att.add_child(root)
	var fy := FACE_Y
	var fz := FACE_Z
	var sid := sculpt_of(skel)
	if sid != "":   # (v709: on the sculpt's own face, sized to its head; the parts stay as baked)
		var k := HeroSculpt.head_fit(sid)
		var at: Vector2 = SCULPT_FACE.get(sid, Vector2(FACE_Y, FACE_Z))
		root.scale = Vector3.ONE * k
		root.position = Vector3(0, at.x - FACE_Y * k, at.y - FACE_Z * k)
	if o == "plaguebone":
		var bone := _m(o, "bone", 0.55, 0.06)
		var beak := _ray(root, 0.24, 0.8, bone, Vector3(0, fy - 0.08, fz - 0.1), Vector3(0, -0.4, 1.0), 0.02)
		beak.scale = Vector3(0.85, 1.0, 1.0)
		_ray(root, 0.05, 0.5, _m(o, "a_dark", 0.6, 0.0), Vector3(0, fy - 0.02, fz + 0.02), Vector3(0, -0.36, 1.0), 0.01)   # (the seam down its top)
		for sd in [-1.0, 1.0]:
			var brass := U.cylinder(root, 0.11, 0.05, _m(o, "gold", 0.35, 0.3), Vector3.ZERO)
			brass.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sd * 0.17, fy + 0.14, fz + 0.06))
			var lens := U.sphere(root, 0.085, _m(o, "b_glow", 0.15, 1.3), Vector3(sd * 0.17, fy + 0.14, fz + 0.09))
			lens.scale = Vector3(1.0, 1.0, 0.45)
	else:
		var rubber := _m(o, "black", 0.8, 0.0)
		var snout := U.sphere(root, 0.2, rubber, Vector3(0, fy - 0.08, fz - 0.02))
		snout.scale = Vector3(1.1, 0.9, 0.8)
		for sd in [-1.0, 1.0]:
			var d := Vector3(sd * 0.75, -0.35, 0.6).normalized()
			_ray(root, 0.11, 0.2, _m(o, "b", 0.5, 0.2), Vector3(sd * 0.12, fy - 0.12, fz + 0.04), d, 0.11)   # the filter drum
			U.sphere(root, 0.085, _m(o, "brew", 0.25, 1.3), Vector3(sd * 0.12, fy - 0.12, fz + 0.04) + d * 0.22)   # its glowing grille
			var eye := U.sphere(root, 0.1, _m(o, "brew", 0.15, 1.1), Vector3(sd * 0.15, fy + 0.13, fz - 0.03))
			eye.scale = Vector3(1.0, 0.85, 0.4)
			var rim := U.cylinder(root, 0.12, 0.04, rubber, Vector3.ZERO)
			rim.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sd * 0.15, fy + 0.13, fz - 0.05))
	FeatHeads.bake(root, "face " + o)
	_keep(root)


## Where the face is from the head bone (the heroes' heads are KayKit's: about 0.9 m tall).
const FACE_Y := 0.42
const FACE_Z := 0.42


## The wizard's hat (the Mage's own, or one borrowed): its brim hides the shoulders from the
## camera above, so the outfit dresses the hat too. Parts sit in the hat mesh's own space
## (brim about 1.05 round, the tip about 1 up), so they follow the brim when it narrows in a run.
## Version 668 (12-critic review of 633, art: "the Mastery outfits read as colour swaps"):
## the Mastery outfits recoloured the Knight's helm, the Barbarian's bear hat and the Rogue's
## hood and hung small shapes on the shoulders, so seen from the run camera every tier was
## the same head in a new colour. Each now crowns that head with a crest of its own (the
## Mage's hat already had one, the Barbarian a helm per outfit): a plume, antlers, a moon, wings, horns, a crown, a flame, ice,
## a flower circlet, a fin, a sun, a ram's bone horns, crystals, rings and a phoenix. Only on
## the hero's own hat or hood: another head look worn takes the crest off.
const CREST_ON := {"knight": "Knight_Helmet", "rogue": "Rogue_Head_Hooded"}   # (the Barbarian has a helm per outfit, HeroTops)


static func _crest(skel: Skeleton3D, o: String, id: String) -> void:
	if not CREST_ON.has(id):
		return
	var own := skel.find_child(CREST_ON[id], true, false) as MeshInstance3D
	if own == null:
		return
	for n in own.get_children():
		if str(n.name).begins_with("OutfitCrest"):
			own.remove_child(n)
			n.queue_free()
	if o == "crypt" or o not in READY or not own.visible or own.mesh == null:
		return
	# Sized and placed from the hat's own mesh: its top middle, a head about 0.9 wide.
	var box := OutfitHeads.head_box(id, own)
	var fit := box.size.x / 0.9
	var root := Node3D.new()
	root.name = "OutfitCrest"
	root.scale = Vector3.ONE * fit
	root.position = Vector3(box.get_center().x, box.end.y - (0.14 if id == "rogue" else 0.05) * fit, box.get_center().z)
	own.add_child(root)
	var a := _m(o, "a", 0.5, 0.15)
	var b := _m(o, "b", 0.4, 0.45)
	var gold := _m(o, "gold", 0.3, 0.45)
	match o:
		"crimson":   # a tall plume combed front to back in a gold holder
			U.cylinder(root, 0.07, 0.12, gold, Vector3(0, -0.02, 0.12))
			for k in 6:
				var f := float(k) / 5.0
				var pl := U.sphere(root, 0.13, gold if k % 2 == 0 else b, Vector3(0, 0.2 + sin(f * PI) * 0.16, 0.14 - f * 0.62))
				pl.scale = Vector3(0.45, 1.0, 1.5)
				pl.rotation.x = -0.4 - f * 0.6
		"forest":   # two antler branches in leaf
			for sd in [-1.0, 1.0]:
				var base := Vector3(sd * 0.16, 0.0, 0.0)
				var mid := base + Vector3(sd * 0.12, 0.26, -0.02)
				_ray(root, 0.04, 0.3, _m(o, "bark"), base, mid - base)
				for t in 2:
					var tip := mid + Vector3(sd * (0.08 + 0.12 * t), 0.2 - 0.06 * t, -0.04 + 0.08 * t)
					_ray(root, 0.03, (tip - mid).length(), _m(o, "bark"), mid, tip - mid)
					var leaf := U.sphere(root, 0.09, _m(o, "leaf_light" if t == 0 else "a", 0.6, 0.2), tip)
					leaf.scale = Vector3(0.6, 0.25, 1.3)
		"midnight":   # an upright silver crescent with stars at its horns
			var moon := Node3D.new()
			moon.position = Vector3(0, 0.22, -0.02)
			root.add_child(moon)
			_arc(moon, _m(o, "silver", 0.3, 0.9), Vector3.ZERO, Vector3.RIGHT, Vector3.UP, 0.2, -PI * 0.9, PI * 0.1, 9, 0.035, 0.09)
			for sd in [-1.0, 1.0]:
				_star(root, _m(o, "silver", 0.3, 0.9), Vector3(sd * 0.26, 0.42, -0.02), 0.09, Vector3(0, 0, 1))
		"ivory":   # a winged helm: white feathers fanned up from each side
			for sd in [-1.0, 1.0]:
				for k in 4:
					var ang := 0.35 + k * 0.28
					var fe := U.sphere(root, 0.07, _m(o, "ermine", 0.6, 0.2) if k < 3 else b, Vector3.ZERO)
					fe.scale = Vector3(0.35, 3.2 - k * 0.45, 0.9)
					var dir := Vector3(sd * sin(ang), cos(ang), -0.25)
					fe.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())) * Basis.from_scale(fe.scale), Vector3(sd * 0.36, -0.14, -0.02) + dir.normalized() * 0.2)
		"shadow":   # two dark horns sweeping back, violet at the tips
			for sd in [-1.0, 1.0]:
				var p := Vector3(sd * 0.18, -0.02, 0.06)
				var dirs := [Vector3(sd * 0.5, 1.0, -0.2), Vector3(sd * 0.2, 0.7, -1.0), Vector3(0.0, -0.1, -1.0)]
				var r := 0.08
				for k in 3:
					var d: Vector3 = dirs[k]
					_ray(root, r, 0.2, _m(o, "black", 0.5, 0.05) if k < 2 else b, p, d, r * 0.7)
					p += d.normalized() * 0.2
					r *= 0.7
		"royal":   # a gold crown with five points and gems
			var band := U.cylinder(root, 0.27, 0.1, gold, Vector3(0, -0.06, 0))
			band.scale = Vector3(1.0, 1.0, 0.92)
			for k in 5:
				var ang := TAU * k / 5.0
				var at := Vector3(sin(ang) * 0.26, 0.04, cos(ang) * 0.24)
				_ray(root, 0.06, 0.2, gold, at, Vector3.UP)
				U.sphere(root, 0.04, b, at + Vector3(0, 0.22, 0))
				U.sphere(root, 0.035, _m(o, "a_light", 0.3, 0.5), at * 1.06 + Vector3(0, -0.01, 0))
		"ember":   # a crest of flames
			for k in 5:
				var f := (k - 2) / 2.0
				var h := 0.42 - absf(f) * 0.14
				_ray(root, 0.09, h, _m(o, "fire", 0.5, 1.4), Vector3(f * 0.13, -0.02, 0.06 - absf(f) * 0.08), Vector3(f * 0.35, 1.0, -0.25))
				_ray(root, 0.05, h * 0.6, _m(o, "fire_hot", 0.5, 1.8), Vector3(f * 0.13, 0.0, 0.1 - absf(f) * 0.08), Vector3(f * 0.35, 1.0, -0.25))
		"frost":   # a crown of ice spikes
			for k in 7:
				var ang := TAU * k / 7.0
				var at := Vector3(sin(ang) * 0.22, -0.04, cos(ang) * 0.2)
				_ray(root, 0.06, 0.3 if k % 2 == 0 else 0.18, _m(o, "glacier", 0.2, 0.6), at, Vector3(sin(ang) * 0.4, 1.0, cos(ang) * 0.4))
			_ray(root, 0.07, 0.42, _m(o, "ice", 0.2, 0.7), Vector3(0, 0.0, 0), Vector3.UP)
		"rose":   # a circlet of blossoms
			for k in 7:
				var ang := TAU * k / 7.0
				var at := Vector3(sin(ang) * 0.27, -0.02, cos(ang) * 0.25)
				for pt in 5:
					var pa := TAU * pt / 5.0
					var petal := U.sphere(root, 0.055, _m(o, "pink", 0.6, 0.25), at + Vector3(cos(pa) * 0.055, 0.03, sin(pa) * 0.055))
					petal.scale = Vector3(1.0, 0.5, 1.0)
				U.sphere(root, 0.035, gold, at + Vector3(0, 0.06, 0))
			for k in 3:
				U.sphere(root, 0.08, _m(o, "pink" if k != 1 else "lily", 0.6, 0.25), Vector3((k - 1) * 0.1, 0.12, 0.02 - absf(k - 1) * 0.05))
		"sea":   # a fish's fin crest, ribbed
			for k in 7:
				var f := float(k) / 6.0
				_ray(root, 0.03, 0.42 - absf(f - 0.35) * 0.4, b, Vector3(0, -0.02, 0.16 - f * 0.4), Vector3(0, 1.0, -0.6 - f * 0.8))
			var web := U.sphere(root, 0.2, a, Vector3(0, 0.14, -0.1))
			web.scale = Vector3(0.12, 1.0, 1.3)
		"gold":   # a sun halo standing behind the head, its rays glowing
			var sun := Node3D.new()
			sun.position = Vector3(0, 0.04, -0.3)
			root.add_child(sun)
			var t := TorusMesh.new()
			t.inner_radius = 0.3
			t.outer_radius = 0.36
			var rm := MeshInstance3D.new()
			rm.mesh = t
			rm.material_override = _m(o, "gold", 0.3, 0.9)
			rm.rotation.x = PI * 0.5
			sun.add_child(rm)
			for k in 12:
				var ang := TAU * k / 12.0
				var d := Vector3(cos(ang), sin(ang), 0)
				_ray(sun, 0.04, 0.2 if k % 2 == 0 else 0.12, _m(o, "gold", 0.3, 0.9), d * 0.36, d)
		"bone":   # a ram's horns of bone and a small skull at the brow
			for sd in [-1.0, 1.0]:
				var p := Vector3(sd * 0.22, -0.06, 0.0)
				var r := 0.08
				for k in 5:
					var ang := k * 0.9
					var d := Vector3(sd * cos(ang) * 0.8, sin(ang) * 0.9 + 0.2, -0.3 + sin(ang) * 0.6)
					_ray(root, r, 0.13, _m(o, "bone", 0.6, 0.12), p, d, r * 0.82)
					p += d.normalized() * 0.13
					r *= 0.82
			var sk := U.sphere(root, 0.1, _m(o, "bone", 0.6, 0.12), Vector3(0, 0.02, 0.2))
			sk.scale = Vector3(1.0, 0.9, 0.9)
			for sd in [-1.0, 1.0]:
				U.sphere(root, 0.028, _m(o, "black"), Vector3(sd * 0.04, 0.03, 0.29))
		"diamond":   # a crown of crystal shards
			for k in 5:
				var ang := TAU * k / 5.0 + PI
				var at := Vector3(sin(ang) * 0.16, 0.0, cos(ang) * 0.14)
				var h := 0.36 if k == 0 else 0.24
				var d := Vector3(sin(ang) * 0.3, 1.0, cos(ang) * 0.3)
				_ray(root, 0.08, h * 0.3, _m(o, "diamond_deep", 0.15, 0.7), at, -d)
				_ray(root, 0.08, h, _m(o, "ice", 0.15, 0.8), at, d)
		"mythic":   # two glowing rings turning over the head round an orb
			U.sphere(root, 0.08, b, Vector3(0, 0.28, 0))
			for k in 2:
				var t2 := TorusMesh.new()
				t2.inner_radius = 0.22 + 0.06 * k
				t2.outer_radius = 0.25 + 0.06 * k
				var ring := MeshInstance3D.new()
				ring.mesh = t2
				ring.material_override = _m(o, "b_glow", 0.3, 1.2)
				ring.position = Vector3(0, 0.28, 0)
				ring.rotation = Vector3(0.6 if k == 0 else -0.5, 0.0, 0.3 if k == 0 else -0.4)
				root.add_child(ring)
		"legend":   # a phoenix crest: fire feathers swept back in a fan, gold at the root
			U.sphere(root, 0.1, gold, Vector3(0, 0.02, 0.1))
			for k in 7:
				var f := (k - 3) / 3.0
				var d := Vector3(f * 0.7, 0.9 - absf(f) * 0.3, -0.7)
				var fe := _ray(root, 0.07, 0.5 - absf(f) * 0.14, _m(o, "fire", 0.5, 1.2), Vector3(f * 0.05, 0.02, 0.08), d)
				fe.scale = Vector3(1.0, 1.0, 0.4)
				_ray(root, 0.035, 0.3 - absf(f) * 0.08, _m(o, "fire_hot", 0.5, 1.6), Vector3(f * 0.05, 0.06, 0.06), d)
	FeatHeads.bake(root, "crest %s %s" % [o, id])
	_keep(root)


## Production lookover (Dec 8): the hat pieces were placed for KayKit's wizard hat (brim
## 2.09 across, -0.15 to 0.99 high). The sculpted hat (v700) is 1.46 across and 0.06 to 0.89
## high, so Midnight's brim spread to twice the hat (a navy disc over the whole Mage from the
## run camera) and Ivory's, Lilac's and Velvet's puffs ringed the air round it. The pieces
## are fitted to the hat they are on.
const KAYKIT_HAT := AABB(Vector3(-1.046, -0.145, -1.071), Vector3(2.093, 1.133, 2.094))

static func fit_hat(root: Node3D, hat: MeshInstance3D) -> void:
	if hat.mesh == null:
		return
	var box := hat.mesh.get_aabb()
	if absf(box.size.x - KAYKIT_HAT.size.x) < 0.05:
		return
	var sx := box.size.x / KAYKIT_HAT.size.x
	var sy := box.size.y / KAYKIT_HAT.size.y
	var sz := box.size.z / KAYKIT_HAT.size.z
	root.scale = Vector3(sx, sy, sz)
	root.position = Vector3(box.get_center().x, box.position.y - KAYKIT_HAT.position.y * sy, box.get_center().z)


static func _wizard_hat(skel: Skeleton3D) -> MeshInstance3D:
	for h in skel.find_children("*Mage_Hat*", "MeshInstance3D", true, false):
		if (h as MeshInstance3D).visible:
			return h
	return null


static func _hat(skel: Skeleton3D, o: String) -> void:
	var hat := _wizard_hat(skel)
	if hat == null:
		return
	for n in hat.get_children():
		if str(n.name).begins_with("OutfitHat"):
			hat.remove_child(n)
			n.queue_free()
	var root := Node3D.new()
	root.name = "OutfitHat"
	hat.add_child(root)
	fit_hat(root, hat)
	if o in MORE:
		_more_hat(root, o)
		FeatHeads.bake(root, "hat " + o)
		_keep(root)
		return
	match o:
		"crimson":   # a cavalier's hat: puffed, slashed band and a great gold plume
			for k in 7:
				var a := TAU * k / 7.0
				var at := Vector3(cos(a) * 0.64, 0.14, sin(a) * 0.64)
				var puff := U.sphere(root, 0.2, _m(o, "a_light"), at)
				puff.scale = Vector3(1.0, 0.75, 1.0)
				var sl := U.box(root, Vector3(0.06, 0.08, 0.3), _m(o, "b", 0.4, 0.4), at + Vector3(0, 0.13, 0))
				sl.rotation.y = -a
			for k in 3:
				var pl := U.sphere(root, 0.26, _m(o, "gold" if k != 1 else "b", 0.5, 0.3), Vector3.ZERO)
				pl.scale = Vector3(0.8, 0.3, 3.4 - 0.6 * k)
				pl.position = Vector3(0.38 + 0.16 * k, 0.4 + 0.05 * k, -0.45 - 0.08 * k)
				pl.rotation = Vector3(0.25, -0.65 - 0.3 * k, 0.25)
		"forest":   # leaves all round the brim and a sprig at the tip
			for k in 12:
				var a := TAU * k / 12.0
				var leaf := U.sphere(root, 0.2, _m(o, "a" if k % 2 == 0 else "leaf_light"), Vector3.ZERO)
				leaf.scale = Vector3(0.6, 0.14, 1.6)
				leaf.position = Vector3(cos(a), 0.04, sin(a)) * Vector3(1.02, 1.0, 1.02)
				leaf.rotation = Vector3(-0.15, PI * 0.5 - a, 0.0)
				var vein := U.box(root, Vector3(0.025, 0.025, 0.5), _m(o, "bark"), leaf.position + Vector3(0, 0.035, 0))
				vein.rotation = leaf.rotation
			for k in 3:
				var a := TAU * k / 3.0
				var sp := U.sphere(root, 0.15, _m(o, "leaf_light" if k == 1 else "a"), Vector3(cos(a) * 0.14, 0.95, -0.22 + sin(a) * 0.14))
				sp.scale = Vector3(0.6, 0.18, 1.4)
				sp.rotation = Vector3(-0.5, PI * 0.5 - a, 0.0)
		"midnight":   # silver stars round the brim and a crescent moon on the tip
			for k in 7:
				var a := TAU * k / 7.0 + 0.3
				var at := Vector3(cos(a) * 0.76, 0.08, sin(a) * 0.76)
				for t in 2:
					var arm := U.box(root, Vector3(0.24, 0.04, 0.06), _m(o, "silver", 0.3, 0.9), at)
					arm.rotation.y = a + PI * 0.25 + PI * 0.5 * t
			var moon := U.cylinder(root, 0.3, 0.06, _m(o, "silver", 0.3, 0.9), Vector3(0, 0.94, -0.2))
			moon.rotation.x = 0.2
			var bite := U.cylinder(root, 0.26, 0.08, _m(o, "a"), Vector3(0.12, 0.95, -0.12))
			bite.rotation.x = 0.2
		"ivory":   # a plated brim: rounded ivory scales, blue trim, gold studs, gold knob
			for k in 10:
				var a := TAU * k / 10.0
				var at := Vector3(cos(a) * 0.92, 0.06, sin(a) * 0.92)
				var plate := U.sphere(root, 0.24, _m(o, "a", 0.35, 0.1), at)
				plate.scale = Vector3(1.0, 0.32, 1.0)
				var trim := U.sphere(root, 0.255, _m(o, "b", 0.4, 0.35), at - Vector3(0, 0.02, 0))
				trim.scale = Vector3(1.0, 0.14, 1.0)
				U.sphere(root, 0.055, _m(o, "gold", 0.3, 0.3), at * 0.78 + Vector3(0, 0.1, 0))
			U.sphere(root, 0.13, _m(o, "gold", 0.3, 0.3), Vector3(0, 1.0, -0.22))
		"shadow":   # a brim torn into ragged strips, violet-tipped, wisps rising off the tip
			for k in 11:
				var a := TAU * k / 11.0
				var out := Vector3(cos(a), 0.0, sin(a))
				_ray(root, 0.13, 0.42 + 0.12 * (k % 2), _m(o, "a" if k % 2 == 0 else "b", 0.6, 0.0 if k % 2 == 0 else 0.6), out * 0.88 + Vector3(0, 0.03, 0), out + Vector3(0, -0.45, 0))
			for k in 3:
				_ray(root, 0.08, 0.5 + 0.12 * (k % 2), _m(o, "b", 0.4, 0.8), Vector3(0, 0.9, -0.2), Vector3(0.6 * (k - 1), 1.0, -0.5))
		"royal":   # an ermine trim all round the brim and a small gold crown on the tip
			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.84
			torus.outer_radius = 1.12
			ring.mesh = torus
			ring.material_override = _m(o, "ermine", 0.9, 0.1)
			ring.position = Vector3(0, 0.02, 0)
			ring.scale = Vector3(1.0, 0.6, 1.0)
			root.add_child(ring)
			for k in 14:
				var a := TAU * k / 14.0
				var sp := U.sphere(root, 0.04, _m(o, "black"), Vector3(cos(a) * 0.98, 0.11, sin(a) * 0.98))
				sp.scale = Vector3(1.0, 0.6, 1.8)
				sp.rotation.y = -a
			U.cylinder(root, 0.22, 0.1, _m(o, "gold", 0.3, 0.35), Vector3(0, 0.82, -0.18))
			for k in 5:
				var a := TAU * k / 5.0
				U.cone(root, 0.06, 0.2, _m(o, "gold", 0.3, 0.35), Vector3(cos(a) * 0.2, 0.86, -0.18 + sin(a) * 0.2))
				U.sphere(root, 0.04, _m(o, "a_light", 0.3, 0.5), Vector3(cos(a) * 0.2, 1.08, -0.18 + sin(a) * 0.2))
		"ember":   # lumps of glowing coal on the brim, flames licking up, a flame for a tip
			for k in 7:
				var a := TAU * k / 7.0 + 0.2
				var at := Vector3(cos(a) * 0.82, 0.08, sin(a) * 0.82)
				var lump := U.sphere(root, 0.17, _m(o, "coal", 0.9, 0.0), at)
				lump.scale = Vector3(1.2, 0.7, 1.0)
				lump.rotation.y = a
				var crack := U.box(root, Vector3(0.28, 0.03, 0.04), _m(o, "fire", 0.4, 1.4), at + Vector3(0, 0.1, 0))
				crack.rotation.y = -a + 0.6
				if k % 2 == 0:
					U.cone(root, 0.09, 0.32, _m(o, "fire_hot" if k % 4 == 0 else "fire", 0.4, 1.6), at + Vector3(0, 0.1, 0))
			U.cone(root, 0.14, 0.45, _m(o, "fire", 0.4, 1.6), Vector3(0, 0.85, -0.2))
			U.cone(root, 0.08, 0.32, _m(o, "fire_hot", 0.4, 1.8), Vector3(0, 0.9, -0.2))
		"frost":   # a white fur band, ice crystals on the brim, icicles hanging from its edge
			U.cylinder(root, 0.55, 0.2, _m(o, "ermine", 0.95, 0.1), Vector3(0, 0.14, 0))
			for k in 6:
				var a := TAU * k / 6.0 + 0.5
				var at := Vector3(cos(a) * 0.78, 0.05, sin(a) * 0.78)
				var out := Vector3(cos(a), 0.0, sin(a))
				_ray(root, 0.1, 0.45, _m(o, "glacier", 0.2, 0.6), at, out * 0.5 + Vector3(0, 1.0, 0))
				_ray(root, 0.07, 0.3, _m(o, "ice", 0.2, 0.6), at, out + Vector3(0.4, 0.6, 0))
			for k in 12:
				var a := TAU * k / 12.0
				_ray(root, 0.06, 0.22 + 0.1 * (k % 2), _m(o, "ice", 0.2, 0.6), Vector3(cos(a), -0.02, sin(a)) * Vector3(0.98, 1.0, 0.98), Vector3.DOWN)
		"rose":   # the brim opens into a lilac flower, a little flower on the tip
			for k in 10:
				var a := TAU * k / 10.0
				var petal := U.sphere(root, 0.26, _m(o, "a" if k % 2 == 0 else "b", 0.6, 0.15), Vector3.ZERO)
				petal.transform = Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3(0.8, 0.12, 1.3)), Vector3(cos(a), 0.1, sin(a)) * Vector3(0.95, 1.0, 0.95))
			for k in 5:
				var a := TAU * k / 5.0
				var pt := U.sphere(root, 0.12, _m(o, "a_light", 0.6, 0.2), Vector3.ZERO)
				pt.transform = Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3(0.8, 0.2, 1.4)), Vector3(cos(a) * 0.14, 0.9, -0.2 + sin(a) * 0.14))
			U.sphere(root, 0.08, _m(o, "gold", 0.4, 0.4), Vector3(0, 0.95, -0.2))
		"sea":   # a spiral shell and a starfish on the brim, fins round its edge
			for k in 4:
				var sh := U.sphere(root, 0.26 - 0.05 * k, _m(o, "shell" if k % 2 == 0 else "a", 0.5, 0.1), Vector3(-0.62 + 0.03 * k, 0.12 + 0.12 * k, -0.35 - 0.02 * k))
				sh.scale = Vector3(1.0, 0.75, 1.0)
			_ray(root, 0.07, 0.3, _m(o, "shell", 0.5, 0.1), Vector3(-0.58, 0.5, -0.4), Vector3(-0.3, 1.0, -0.2))
			for k in 8:
				var a := TAU * k / 8.0 + 0.4
				var out := Vector3(cos(a), 0.0, sin(a))
				_ray(root, 0.09, 0.36, _m(o, "a", 0.4, 0.3), out * 0.9 + Vector3(0, 0.03, 0), out + Vector3(0, 0.15, 0))
			for i in 5:
				var ang := TAU * i / 5.0
				var arm := U.box(root, Vector3(0.1, 0.05, 0.3), _m(o, "b", 0.4, 0.4), Vector3(0.55 + cos(ang) * 0.13, 0.1, -0.45 + sin(ang) * 0.13))
				arm.rotation.y = -ang + PI * 0.5
		"gold":   # a sunburst: white and gold rays all round the brim
			for k in 14:
				var a := TAU * k / 14.0
				var out := Vector3(cos(a), 0.0, sin(a))
				_ray(root, 0.1 if k % 2 == 0 else 0.07, 0.5 if k % 2 == 0 else 0.34, _m(o, "b" if k % 2 == 0 else "gold", 0.3, 0.5), out * 0.92 + Vector3(0, 0.03, 0), out + Vector3(0, 0.1, 0))
			U.cylinder(root, 0.58, 0.12, _m(o, "gold", 0.25, 0.4), Vector3(0, 0.12, 0))
		"bone":   # bone spikes standing round the brim, a skull on the back of the hat
			for k in 9:
				var a := TAU * k / 9.0
				var out := Vector3(cos(a), 0.0, sin(a))
				_ray(root, 0.08, 0.34 + 0.1 * (k % 2), _m(o, "bone", 0.7, 0.1), out * 0.86 + Vector3(0, 0.04, 0), out * 0.5 + Vector3(0, 1.0, 0))
			var skull := U.sphere(root, 0.2, _m(o, "bone", 0.7, 0.1), Vector3(0, 0.32, -0.55))
			skull.scale = Vector3(1.0, 0.9, 0.9)
			for e in [-1.0, 1.0]:
				U.sphere(root, 0.05, _m(o, "black"), Vector3(e * 0.075, 0.35, -0.72))
			U.box(root, Vector3(0.14, 0.05, 0.08), _m(o, "black"), Vector3(0, 0.22, -0.68))
		"diamond":   # a crown of diamonds turning round the brim, a big one over the tip
			var spin := _hat_spin(hat, 0.7)
			for i in 7:
				var ang := TAU * i / 7.0
				var g := Node3D.new()
				spin.add_child(g)
				g.position = Vector3(cos(ang) * 0.86, 0.3, sin(ang) * 0.86)
				_gem(g, o, 1.7 if i % 2 == 0 else 1.3)
			var top := Node3D.new()
			spin.add_child(top)
			top.position = Vector3(0, 1.35, -0.2)
			_gem(top, o, 2.4)
		"mythic":   # a glowing rune ring round the crown and a small one round the tip
			for r in 2:
				var tilt := Node3D.new()
				tilt.name = "OutfitHatRing%d" % r
				hat.add_child(tilt)
				tilt.position = Vector3(0, 0.3 + 0.5 * r, -0.1 * r)
				tilt.rotation = Vector3(0.2 * (1 - 2 * r), 0, 0.12)
				var spin := FoeBodies.Spin.new()
				spin.speed = 1.1 * (1 - 2 * r)
				tilt.add_child(spin)
				var rad := 0.82 - 0.5 * r
				var ring := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = rad - 0.05
				tm.outer_radius = rad
				tm.rings = 32
				tm.ring_segments = 4
				ring.mesh = tm
				ring.material_override = _m(o, "b", 0.3, 1.0)
				ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				ring.set_meta("fx", true)
				spin.add_child(ring)
				for i in 10 - 5 * r:
					var ang := TAU * i / (10.0 - 5.0 * r)
					var rune := U.box(spin, Vector3(0.07, 0.17, 0.03), _m(o, "b", 0.3, 1.4), Vector3(cos(ang) * rad, 0.0, sin(ang) * rad))
					rune.rotation.y = -ang + PI * 0.5
					rune.set_meta("fx", true)
		"legend":   # gold flames rising all round the brim and off the tip
			for k in 10:
				var a := TAU * k / 10.0
				var out := Vector3(cos(a), 0.0, sin(a))
				_ray(root, 0.11 if k % 2 == 0 else 0.08, 0.55 if k % 2 == 0 else 0.38, _m(o, "b" if k % 2 == 0 else "fire", 0.5, 1.6), out * 0.88 + Vector3(0, 0.03, 0), out * 0.35 + Vector3(0, 1.0, 0))
			_ray(root, 0.13, 0.5, _m(o, "b", 0.5, 1.6), Vector3(0, 0.85, -0.2), Vector3(0, 1.0, -0.2))
	if root.get_child_count() == 0:
		hat.remove_child(root)
		root.free()
		return
	FeatHeads.bake(root, "outfit hat %s" % o)
	_keep(root)


## A turning holder on a wizard's hat for parts that go round (not baked: it moves).
static func _hat_spin(hat: Node3D, speed: float) -> Node3D:
	var spin := FoeBodies.Spin.new()
	spin.name = "OutfitHatSpin"
	spin.speed = speed
	hat.add_child(spin)
	return spin


## A cut diamond (a short deep blue crown on a long pale point), `k` times its size.
static func _gem(g: Node3D, o: String, k: float) -> void:
	# (v356: the deep blue on top: the camera looks down, and pale crowns vanished on the
	# white Diamond outfit)
	U.cone(g, 0.1 * k, 0.12 * k, _m(o, "diamond_deep", 0.1, 0.9), Vector3.ZERO)
	var low := U.cone(g, 0.1 * k, 0.2 * k, _m(o, "ice", 0.1, 0.9), Vector3.ZERO)
	low.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, -0.1 * k, 0))
	FeatHeads.bake(g, "outfit diamond %.1f" % k)
	_keep(g)


## Velvet: big puffed and slashed sleeves at the shoulders, gold showing through the slashes,
## and a tailcoat's two long tails behind.
static func _velvet(skel: Skeleton3D, o: String, wings: bool) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		var puff := U.sphere(root, 0.24, _m(o, "a"), Vector3(side * 0.46, 0.16, 0.0))
		puff.scale = Vector3(1.0, 0.85, 1.0)
		for k in 3:   # gold slashes round the puff
			var ang := -0.9 + 0.9 * k
			var sl := U.box(root, Vector3(0.05, 0.3, 0.05), _m(o, "b", 0.4, 0.3), Vector3(side * (0.46 + sin(ang) * 0.02), 0.18, cos(ang) * 0.22))
			sl.position = Vector3(side * 0.46, 0.16, 0) + Vector3(side * 0.2 * cos(ang * 0.6), 0.02, 0.2 * sin(ang))
			sl.rotation = Vector3(0, 0, side * 0.5)
		var cuff := U.cylinder(root, 0.2, 0.06, _m(o, "b", 0.4, 0.3), Vector3(side * 0.48, -0.04, 0.0))
		cuff.rotation.z = side * 0.35
	if not wings:
		for side in [-1.0, 1.0]:
			var t := U.box(root, Vector3(0.22, 0.48, 0.05), _m(o, "a_dark"), Vector3(side * 0.12, -0.42, -0.24))
			t.rotation = Vector3(0.22, 0, side * 0.12)
			var e := U.box(root, Vector3(0.23, 0.06, 0.06), _m(o, "b", 0.4, 0.3), Vector3(side * 0.15, -0.65, -0.29))
			e.rotation = Vector3(0.22, 0, side * 0.12)
	FeatHeads.bake(root, "outfit velvet %s" % wings)
	_keep(root)


## Forest (v573, art list of the 567 review: the old leaves were squashed balls that read as
## white blobs): a mantle of real leaves, each pointed and folded along its midrib, fanning
## over the shoulders and down the back, dark and light, held by an acorn clasp at the chest.
static func _forest(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		for k in 5:   # fanning out and down over the shoulder, front to back
			var a := -0.5 + 0.25 * k
			var dir := Vector3(side * 0.85, -0.35 - 0.1 * absf(a), a * 0.9).normalized()
			_leaf(root, _m(o, "a" if k % 2 == 0 else "leaf_light", 0.6, 0.15), Vector3(side * 0.3, 0.3, 0.2 - 0.09 * k), dir, side, 0.55 - 0.04 * absf(k - 2), 0.32)
	for k in 4:   # and down the back
		var x := 0.15 * (k - 1.5)
		_leaf(root, _m(o, "a" if k % 2 == 0 else "a_dark", 0.6, 0.1), Vector3(x * 0.6, 0.28, -0.3), Vector3(x * 0.8, -0.9, -0.35).normalized(), 1.0 if x > 0 else -1.0, 0.62, 0.3, Vector3(x, 0.2, -1.0))
	# the acorn clasp (v709: on a sculpt it is pinned lower, on the chest: at the KayKit
	# collar's height it sat on the sculpted face's mouth)
	var ay := 0.0 if _sc else 0.18
	var az := 0.27 if _sc else 0.31
	var nut := U.sphere(root, 0.07, _m(o, "b", 0.5, 0.15), Vector3(0, ay, az))
	nut.scale = Vector3(0.9, 1.15, 0.9)
	var cap := U.sphere(root, 0.075, _m(o, "bark", 0.85, 0.0), Vector3(0, ay + 0.055, az))
	cap.scale = Vector3(1.05, 0.55, 1.05)
	U.cylinder(root, 0.012, 0.05, _m(o, "bark", 0.85, 0.0), Vector3(0, ay + 0.08, az))
	FeatHeads.bake(root, "outfit forest v573" + (" sc" if _sc else ""))
	_keep(root)


## Midnight (v573, art list of the 567 review: the stiff collar panels read as a grey board
## behind the head): a curved high collar flaring up behind the head, night blue outside,
## starred in silver, a silver rim, and a silver crescent moon pinned at the chest.
static func _midnight(skel: Skeleton3D, o: String, wings: bool) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	var hat := _wizard_hat(skel) != null   # (the tall collar would stick up through its brim)
	if not hat and not _sc:   # (hard-pass fix 6a: on a sculpt its stars floated round the head)
		var xf := Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.2, -0.02))
		_mesh(root, _collar_mesh(0.0, 0.9), _m(o, "a_light", 0.55, 0.2), xf)
		_mesh(root, _collar_mesh(0.88, 1.0, 1.04), _m(o, "silver", 0.3, 0.9), xf)
		for k in 5:   # a silver star on each point of the collar
			var ang := -1.4 + 0.7 * k
			var r := (0.36 + 0.26) * 1.0
			var pk := pow(absf(cos(ang * 5.0 / 3.5 * PI / 2.0)), 3.0)
			var at := xf * Vector3(sin(ang) * r, 0.8 + 0.12 * pk + 0.04, -cos(ang) * r)
			_star(root, _m(o, "silver", 0.3, 0.9), at, 0.1 if k % 2 == 0 else 0.075, (xf.basis * Vector3(0, 0.3, 1.0)).normalized())
	# the crescent moon at the chest
	_mesh(root, _crescent_mesh(), _m(o, "silver", 0.3, 0.9), Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0, 0.16, 0.31)))
	if not wings:   # a short shoulder cape, its hem silver
		var cape := U.cone(root, 0.55, 0.5, _m(o, "a_dark"), Vector3(0, -0.35, -0.12), 0.38)
		cape.scale = Vector3(1.0, 1.0, 0.72)
		var hem := U.cylinder(root, 0.56, 0.04, _m(o, "b", 0.3, 0.5), Vector3(0, -0.37, -0.12))
		hem.scale = Vector3(1.0, 1.0, 0.73)
	FeatHeads.bake(root, "outfit midnight v573 %s %s%s" % [wings, hat, " sc" if _sc else ""])
	_keep(root)


## Ivory (v573, art list of the 567 review: the stacked plates read as layered cakes): a
## paladin's domed pauldrons, one smooth shell on each shoulder with a gold rim and a gold
## boss, and a blue winged crest of three feathers rising off each.
static func _ivory(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		var xf := Transform3D(Basis(Vector3.BACK, -side * 0.38), Vector3(side * 0.42, 0.14, 0.0))
		var shell := SphereMesh.new()
		shell.radius = 0.26; shell.height = 0.26; shell.is_hemisphere = true
		shell.radial_segments = 24; shell.rings = 8
		_mesh(root, shell, _m(o, "a", 0.3, 0.12), xf * Transform3D(Basis.from_scale(Vector3(1.0, 1.25, 1.1)), Vector3.ZERO))
		var rim := TorusMesh.new()
		rim.inner_radius = 0.24; rim.outer_radius = 0.3; rim.rings = 24; rim.ring_segments = 8
		_mesh(root, rim, _m(o, "gold", 0.3, 0.3), xf * Transform3D(Basis.from_scale(Vector3(1.05, 0.7, 1.15)), Vector3(0, 0.0, 0)))
		U.sphere(root, 0.05, _m(o, "gold", 0.3, 0.3), xf * Vector3(0, 0.33, 0))
		for k in 3:   # the winged crest
			var d := (xf.basis * Vector3(side * (0.25 + 0.3 * k), 1.0, -0.15 * (k - 1))).normalized()
			var f := _ray(root, 0.05, 0.28 - 0.04 * k, _m(o, "b", 0.4, 0.35), xf * Vector3(0, 0.3, -0.05 * (k - 1)), d)
			f.scale = Vector3(1.0, 1.0, 0.35) * f.scale
	FeatHeads.bake(root, "outfit ivory v573")
	_keep(root)


## Version 354 (part 2). Shadow: a mantle torn into ragged strips hanging off the shoulders,
## their tips glowing violet, and wisps of shadow rising off the back.
static func _shadow(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		for k in 4:   # strips fanning down and out over the arm, front to back
			var base := Vector3(side * 0.4, 0.22, 0.2 - 0.14 * k)
			var len := 0.55 - 0.08 * (k % 2)
			var dir := Vector3(side * 0.6, -0.8, 0.1 * (k - 1.5))
			_ray(root, 0.11, len, _m(o, "a" if k % 2 == 0 else "b", 0.6, 0.0 if k % 2 == 0 else 0.6), base, dir)
	for k in 3:   # wisps rising behind
		_ray(root, 0.09, 0.55 + 0.1 * (k % 2), _m(o, "b", 0.4, 0.8), Vector3(0.2 * (k - 1), 0.2, -0.3), Vector3(0.4 * (k - 1), 1.0, -0.6))
	FeatHeads.bake(root, "outfit shadow")
	_keep(root)


## Royal: an ermine collar round the shoulders (white, spotted black) and a royal mantle down
## the back, gold edged.
static func _royal(skel: Skeleton3D, o: String, wings: bool) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	# (hard-pass fix 6a: on a sculpt the collar was a flat white plate floating round the
	# chest, its clasps in the air; the mantle and the hood's ermine carry the look there)
	for side in [-1.0, 1.0] if _sc else []:   # an ermine mantle over each shoulder
		var sh := U.sphere(root, 0.24, _m(o, "ermine", 0.9, 0.1), Vector3(side * 0.4, 0.1, -0.04))
		sh.scale = Vector3(1.0, 0.7, 1.1)
		for k in 3:
			var sp := U.sphere(root, 0.03, _m(o, "black"), Vector3(side * (0.32 + 0.08 * k), 0.24 - 0.02 * k, 0.06 - 0.08 * k))
			sp.scale = Vector3(1.0, 1.8, 1.0)
	if not _sc:
		var collar := U.cylinder(root, 0.52, 0.16, _m(o, "ermine", 0.9, 0.1), Vector3(0, 0.12, -0.02))
		collar.scale = Vector3(1.0, 1.0, 0.82)
		for i in 10:
			var ang := TAU * i / 10.0
			var sp := U.sphere(root, 0.035, _m(o, "black"), Vector3(cos(ang) * 0.5, 0.25, sin(ang) * 0.41))
			sp.scale = Vector3(1.0, 1.8, 1.0)
		for side in [-1.0, 1.0]:   # gold clasps
			U.sphere(root, 0.07, _m(o, "gold", 0.3, 0.3), Vector3(side * 0.22, 0.2, 0.4))
	if not wings:
		var cape := U.cone(root, 0.62, 0.62, _m(o, "a"), Vector3(0, -0.52, -0.2), 0.45)
		cape.scale = Vector3(1.0, 1.0, 0.45)
		var hem := U.cylinder(root, 0.63, 0.05, _m(o, "b", 0.3, 0.3), Vector3(0, -0.54, -0.2))
		hem.scale = Vector3(1.0, 1.0, 0.46)
	FeatHeads.bake(root, "outfit royal %s%s" % [wings, " sc" if _sc else ""])
	_keep(root)


## Ember: lumps of coal on the shoulders, cracked and glowing, little flames licking up.
static func _ember(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		var lump := U.sphere(root, 0.25, _m(o, "coal", 0.9, 0.0), Vector3(side * 0.46, 0.14, 0.0))
		lump.scale = Vector3(1.1, 0.75, 1.0)
		for k in 3:   # glowing cracks
			var cr := U.box(root, Vector3(0.025, 0.03, 0.38), _m(o, "fire", 0.5, 1.6), Vector3(side * (0.4 + 0.07 * k), 0.29 - 0.03 * k, 0.0))
			cr.rotation = Vector3(0, 0.6 * (k - 1), -side * 0.3)
		for k in 3:   # flames
			_ray(root, 0.08 - 0.015 * k, 0.42 - 0.08 * k, _m(o, "fire" if k != 1 else "fire_hot", 0.5, 2.0), Vector3(side * (0.4 + 0.08 * k), 0.24, -0.1 + 0.1 * k), Vector3(side * 0.3, 1.0, 0.0))
	FeatHeads.bake(root, "outfit ember")
	_keep(root)


## Frost: clusters of ice crystals on the shoulders, icicles hanging under them, a white fur
## collar.
static func _frost(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	if not _sc:   # (hard-pass fix 6a: on a sculpt the fur ring floated round the chest)
		var fur := U.cylinder(root, 0.42, 0.12, _m(o, "b", 0.95, 0.1), Vector3(0, 0.12, -0.02))
		fur.scale = Vector3(1.0, 1.0, 0.85)
	for side in [-1.0, 1.0]:
		for k in 4:
			_ray(root, 0.1 - 0.012 * k, 0.55 - 0.08 * k, _m(o, "glacier" if k % 2 == 0 else "ice", 0.15, 0.6), Vector3(side * (0.4 + 0.04 * k), 0.2, -0.15 + 0.12 * k), Vector3(side * (0.5 + 0.3 * k), 1.0, -0.4 + 0.3 * k))
		for k in 3:
			_ray(root, 0.04, 0.2 - 0.04 * (k % 2), _m(o, "ice", 0.15, 0.6), Vector3(side * (0.4 + 0.07 * k), 0.1, -0.08 + 0.1 * k), Vector3.DOWN)
	FeatHeads.bake(root, "outfit frost" + (" sc" if _sc else ""))
	_keep(root)


## Version 355 (part 3). Lilac: a ruff of big petals round the neck, opening out like a flower
## (from above, the hero's head sits in a lilac bloom), and a flower on each shoulder.
static func _lilac(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for i in 10:
		var ang := TAU * i / 10.0
		var d := Vector3(cos(ang), 0.0, sin(ang) * 0.85)
		var petal := U.sphere(root, 0.22, _m(o, "a" if i % 2 == 0 else "b", 0.6, 0.15), Vector3.ZERO)
		petal.transform = Transform3D(Basis(Vector3.UP, -ang + PI * 0.5) * Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.75, 0.12, 1.3)), d * 0.5 + Vector3(0, 0.2, 0))
	for side in [-1.0, 1.0]:
		for k in 5:
			var ang := TAU * k / 5.0
			var p2 := U.sphere(root, 0.13, _m(o, "a", 0.6, 0.15), Vector3(side * 0.52 + cos(ang) * 0.14, 0.3, sin(ang) * 0.14))
			p2.scale = Vector3(1.0, 0.35, 1.0)
		U.sphere(root, 0.08, _m(o, "gold", 0.4, 0.4), Vector3(side * 0.52, 0.34, 0.0))
	for k in 6:   # (v355: and a big bloom pinned on the back, where the camera looks)
		var ang := TAU * k / 6.0
		var pt := U.sphere(root, 0.17, _m(o, "a" if k % 2 == 0 else "b", 0.6, 0.15), Vector3.ZERO)
		pt.transform = Transform3D(Basis(Vector3.BACK, ang) * Basis.from_scale(Vector3(0.75, 1.3, 0.15)), Vector3(-sin(ang) * 0.2, -0.02 + cos(ang) * 0.2, -0.42))
	U.sphere(root, 0.09, _m(o, "gold", 0.4, 0.4), Vector3(0, -0.02, -0.46))
	FeatHeads.bake(root, "outfit lilac")
	_keep(root)


## Sea: a spiral shell on each shoulder and a gold starfish pinned on the back.
static func _sea(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		for k in 4:
			var r := 0.24 - 0.05 * k
			var sh := U.sphere(root, r, _m(o, "shell" if k % 2 == 0 else "a", 0.5, 0.1), Vector3(side * (0.44 + 0.03 * k), 0.14 + 0.1 * k, -0.03 * k))
			sh.scale = Vector3(1.0, 0.72, 1.0)
		_ray(root, 0.06, 0.3, _m(o, "shell", 0.5, 0.1), Vector3(side * 0.5, 0.5, -0.1), Vector3(side * 0.3, 1.0, -0.2))
		for k in 3:   # a fan of fins
			_ray(root, 0.07, 0.4, _m(o, "a", 0.4, 0.3), Vector3(side * 0.5, 0.1, 0.12 - 0.12 * k), Vector3(side * 1.0, 0.15, 0.4 * (1 - k)))
	for i in 5:   # the starfish
		var ang := TAU * i / 5.0 + PI * 0.5
		var arm := U.box(root, Vector3(0.07, 0.2, 0.04), _m(o, "b", 0.4, 0.4), Vector3(cos(ang) * 0.1, 0.05 + sin(ang) * 0.1, -0.4))
		arm.rotation.z = ang - PI * 0.5
	FeatHeads.bake(root, "outfit sea")
	_keep(root)


## Gilded: a great gold sunburst standing behind the shoulders, rays all round it (above
## the head from behind), gold shoulder plates.
static func _gilded(skel: Skeleton3D, o: String, wings: bool) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		var p := U.sphere(root, 0.23, _m(o, "gold", 0.3, 0.3), Vector3(side * 0.45, 0.15, 0.0))
		p.scale = Vector3(1.1, 0.6, 1.1)
		U.sphere(root, 0.06, _m(o, "b", 0.3, 0.5), Vector3(side * 0.5, 0.27, 0.0))
	if not wings:
		var disc := U.cylinder(root, 0.32, 0.05, _m(o, "b", 0.3, 0.6), Vector3.ZERO)   # (white: the gold outfit is gold already)
		disc.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.3), Vector3(0, 0.55, -0.42))
		for i in 12:
			var ang := TAU * i / 12.0
			var d := Vector3(cos(ang), sin(ang), 0.0)
			var len := 0.36 if i % 2 == 0 else 0.22
			var ray := _ray(root, 0.06, len, _m(o, "gold", 0.3, 0.45), Vector3.ZERO, d)
			ray.transform = Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.55, -0.42)) * ray.transform.translated(d * 0.3)
	FeatHeads.bake(root, "outfit gilded %s" % wings)
	_keep(root)


## Version 634 (review of 609, art 3, "Crypt Gold in the $4.99 Pass is a gold recolour"): the
## Crypt King's own regalia, the one outfit sold for money, so it changes the hero's shape the
## most. Great obsidian pauldrons split by molten gold seams, each crowned by three gold crown
## points with a teal soul gem; the game's own bone chain in gold slung across the chest from
## the left shoulder to the right hip, held by a gold skull clasp; and a tall spiked obsidian
## collar standing up behind the head (the run camera, above and behind, sees it first).
static func _crypt(skel: Skeleton3D, o: String, wings: bool) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	var obs := _m(o, "a", 0.25, 0.08)
	var gold := _m(o, "gold", 0.25, 0.35)
	var molten := _m(o, "b_glow", 0.3, 1.5)
	var soul := _m(o, "mint", 0.2, 1.2)
	for side in [-1.0, 1.0]:
		# one great obsidian dome with a thin gold rim, a smaller plate under it
		var low := U.sphere(root, 0.17, obs, Vector3(side * 0.5, 0.05, 0.0))
		low.scale = Vector3(1.05, 0.5, 1.1)
		var at := Vector3(side * 0.42, 0.17, 0.0)
		var edge := U.sphere(root, 0.235, gold, at - Vector3(0, 0.035, 0))
		edge.scale = Vector3(1.12, 0.16, 1.17)
		var pl := U.sphere(root, 0.23, obs, at)
		pl.scale = Vector3(1.1, 0.6, 1.15)
		var seam := U.box(root, Vector3(0.05, 0.03, 0.4), molten, Vector3(side * 0.42, 0.29, 0.0))
		seam.rotation.z = -side * 0.35
		for k in 3:   # the crown points
			var z := -0.12 + 0.12 * k
			var tall := 0.26 if k == 1 else 0.18
			var from := Vector3(side * 0.43, 0.26, z)
			var dir := Vector3(side * 0.3, 1.0, 0.0).normalized()
			_ray(root, 0.05, tall, gold, from, dir)
			U.sphere(root, 0.035, gold, from + dir * tall)
		U.sphere(root, 0.055, soul, Vector3(side * 0.43, 0.27, 0.17))
	# the bone chain: gold links, every other one turned a quarter, shoulder to hip
	var a := Vector3(0.3, 0.24, 0.22)
	var b := Vector3(-0.26, -0.34, 0.24)
	var along := (b - a).normalized()
	var fwd := Vector3(0, 0, 1)
	var flat := Basis(along, fwd, along.cross(fwd).normalized())
	var edge_on := Basis(along, along.cross(fwd).normalized(), -fwd)
	var n := 11
	for i in n:
		var t := float(i) / float(n - 1)
		var at := a.lerp(b, t) + fwd * (0.04 * sin(t * PI))
		var link := TorusMesh.new()
		link.inner_radius = 0.026
		link.outer_radius = 0.052
		var basis := flat if i % 2 == 0 else edge_on
		_mesh(root, link, gold, Transform3D(basis.scaled(Vector3(1.5, 1.0, 1.0)), at))
	var clasp := U.sphere(root, 0.075, gold, Vector3(0.02, -0.04, 0.27))
	clasp.scale = Vector3(1.0, 0.95, 0.7)
	for e in [-1.0, 1.0]:
		U.sphere(root, 0.022, molten, Vector3(0.02 + e * 0.03, -0.03, 0.32))
	if not wings:
		_crypt_collar(root, obs, gold, molten)
	FeatHeads.bake(root, "outfit crypt %s" % wings)
	_keep(root)


static func _crypt_collar(root: Node3D, obs: Material, gold: Material, molten: Material) -> void:
	# the high collar: a fan of obsidian blades behind the head, gold tipped, molten at the root
	var base := Vector3(0, 0.3, -0.2)
	for i in 7:
		var ang := lerpf(-1.05, 1.05, float(i) / 6.0)
		var d := Vector3(sin(ang), cos(ang), -0.35).normalized()
		var tall := 0.5 - 0.1 * absf(ang)
		_ray(root, 0.08, tall, obs, base + Vector3(sin(ang) * 0.2, 0, 0), d)
		_ray(root, 0.035, 0.12, gold, base + Vector3(sin(ang) * 0.2, 0, 0) + d * (tall - 0.02), d)
	var band := TorusMesh.new()
	band.inner_radius = 0.2
	band.outer_radius = 0.25
	_mesh(root, band, molten, Transform3D(Basis(Vector3.RIGHT, 0.35).scaled(Vector3(1.15, 1.0, 0.9)), base + Vector3(0, 0.02, 0.06)))


## Bone: ribs curving over each shoulder, bone spikes standing up from them, a little skull
## on each.
static func _bone(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		for k in 3:   # ribs
			var rib := U.box(root, Vector3(0.36, 0.06, 0.07), _m(o, "bone", 0.7, 0.1), Vector3(side * 0.42, 0.18 - 0.05 * k, 0.14 - 0.14 * k))
			rib.rotation.z = -side * 0.45
		for k in 3:
			_ray(root, 0.07, 0.45 - 0.08 * absf(k - 1), _m(o, "bone", 0.7, 0.1), Vector3(side * 0.5, 0.28, 0.14 - 0.14 * k), Vector3(side * 0.6, 1.0, 0.2 * (1 - k)))
		var skull := U.sphere(root, 0.12, _m(o, "bone", 0.7, 0.1), Vector3(side * 0.55, 0.16, 0.18))
		skull.scale = Vector3(1.0, 0.9, 1.0)
		for e in [-1.0, 1.0]:
			U.sphere(root, 0.03, _m(o, "black"), Vector3(side * 0.55 + e * 0.045, 0.18, 0.29))
	FeatHeads.bake(root, "outfit bone")
	_keep(root)


## Version 356 (part 4, the Legend road's three). Diamond: diamonds floating round the
## shoulders, turning slowly.
static func _diamond(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	var spin := FoeBodies.Spin.new()
	spin.speed = 0.8
	root.add_child(spin)
	for i in 6:
		var ang := TAU * i / 6.0
		var g := Node3D.new()
		spin.add_child(g)
		g.position = Vector3(cos(ang) * 0.6, 0.3 + 0.08 * (i % 2), sin(ang) * 0.55)
		var k := 1.6 if i % 2 == 0 else 1.2
		_gem(g, o, k)


## Mythic: two rings of glowing runes circling the hero, tilted, turning opposite ways.
static func _mythic(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for r in 2:
		var tilt := Node3D.new()
		root.add_child(tilt)
		tilt.position = Vector3(0, 0.15 - 0.45 * r, 0)
		tilt.rotation = Vector3(0.25 * (1 - 2 * r), 0, 0.15)
		var spin := FoeBodies.Spin.new()
		spin.speed = 1.1 * (1 - 2 * r)
		tilt.add_child(spin)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.66 - 0.06 * r
		tm.outer_radius = 0.7 - 0.06 * r
		tm.rings = 32
		tm.ring_segments = 4
		ring.mesh = tm
		ring.material_override = _m(o, "b", 0.3, 1.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.set_meta("fx", true)
		spin.add_child(ring)
		for i in 8:   # runes on it
			var ang := TAU * i / 8.0
			var rune := U.box(spin, Vector3(0.05, 0.12, 0.02), _m(o, "b", 0.3, 1.4), Vector3(cos(ang) * (0.68 - 0.06 * r), 0.0, sin(ang) * (0.68 - 0.06 * r)))
			rune.rotation.y = -ang + PI * 0.5
			rune.set_meta("fx", true)


## Legend: tall flames of gold rising off the shoulders, as if the hero burned.
static func _legend(skel: Skeleton3D, o: String) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	for side in [-1.0, 1.0]:
		var p := U.sphere(root, 0.22, _m(o, "a", 0.5, 0.15), Vector3(side * 0.44, 0.14, 0.0))
		p.scale = Vector3(1.1, 0.65, 1.1)
		for k in 4:
			var tone := "b" if k % 2 == 0 else "fire"
			_ray(root, 0.1 - 0.012 * k, 0.6 - 0.08 * k, _m(o, tone, 0.5, 1.6), Vector3(side * (0.38 + 0.06 * k), 0.24, -0.15 + 0.1 * k), Vector3(side * (0.15 + 0.12 * k), 1.0, -0.25))
	FeatHeads.bake(root, "outfit legend")
	_keep(root)


# ------------------------------------------------------------ each hero's own cut (v397)

## Version 397 (visual review of 388, fix 7, "looks with real shapes"): an outfit was the
## same shoulder pieces on every hero. Three outfits of each hero now have a cut only that
## hero wears, below the shoulders where nothing was: the Knight a plated battle skirt and
## a long cloak, the Mage a robe to the ankles, the Rogue a long coat and a sash, the
## Barbarian a kilt and a fur cloak. The Crypt King set is cut for each hero the same way.
## [what hangs from the hips, what hangs down the back] ("" = nothing).
## Version 516 (review of 509, fix 8, "stop selling tints"): every outfit now has a cut on
## every hero (the critics still read Midnight, Forest, Ivory and Velvet as "the same body in
## another colour", and the Mastery outfits Gilded, Diamond, Mythic and Legend as tints).
## (Sea's starfish and Gilded's sun rays sit on the back, so those two take no cloak.)
const CUTS := {
	"knight": {"crimson": ["", "train"], "forest": ["tassets", ""], "midnight": ["", "long"], "ivory": ["tassets", ""],
		"shadow": ["", "ragged"], "royal": ["tassets", "train"], "ember": ["tassets", "ragged"], "frost": ["tassets", "long"],
		"rose": ["tassets", ""], "sea": ["tassets", ""], "gold": ["tassets", ""], "bone": ["tassets", "ragged"],
		"diamond": ["tassets", "long"], "mythic": ["tassets", "ragged"], "legend": ["tassets", "train"], "crypt": ["tassets", "long"]},
	"mage": {"crimson": ["robe", ""], "forest": ["robe", ""], "midnight": ["robe", "long"], "ivory": ["robe", ""],
		"shadow": ["robe_rag", ""], "royal": ["robe", "train"], "ember": ["robe_rag", "ragged"], "frost": ["robe_ice", ""],
		"rose": ["robe", ""], "sea": ["robe", ""], "gold": ["robe", ""], "bone": ["robe_rag", ""],
		"diamond": ["robe_ice", "long"], "mythic": ["robe", "ragged"], "legend": ["robe", "train"], "crypt": ["robe", ""]},
	"rogue": {"crimson": ["coat", ""], "forest": ["coat", ""], "midnight": ["sash", "long"], "ivory": ["coat", ""],
		"shadow": ["sash", "ragged"], "royal": ["coat", "long"], "ember": ["sash", "ragged"], "frost": ["coat", ""],
		"rose": ["sash", ""], "sea": ["coat", ""], "gold": ["coat", ""], "bone": ["sash", "ragged"],
		"diamond": ["coat", "long"], "mythic": ["sash", "ragged"], "legend": ["coat", "train"], "crypt": ["coat", "ragged"]},
	"warden": {"crimson": ["coat", ""], "forest": ["coat", ""], "midnight": ["coat", "long"], "ivory": ["coat", ""],
		"shadow": ["sash", "ragged"], "royal": ["coat", "long"], "ember": ["sash", "ragged"], "frost": ["coat", ""],
		"rose": ["coat", ""], "sea": ["coat", ""], "gold": ["coat", ""], "bone": ["sash", "ragged"],
		"diamond": ["coat", "long"], "mythic": ["sash", "ragged"], "legend": ["coat", "train"], "crypt": ["coat", "long"]},
	"barbarian": {"crimson": ["kilt", ""], "forest": ["", ""], "midnight": ["kilt", "long"], "ivory": ["kilt", ""],
		"shadow": ["kilt", "ragged"], "royal": ["kilt", "train"], "ember": ["kilt", "fur"], "frost": ["", "fur"],
		"rose": ["kilt", ""], "sea": ["kilt", ""], "gold": ["kilt", ""], "bone": ["kilt", "fur"],
		"diamond": ["kilt", "long"], "mythic": ["kilt", "ragged"], "legend": ["kilt", "fur"], "crypt": ["kilt", "fur"]},
}


static func has_cut(id: String, key: String) -> bool:
	return CUTS.get(id, {}).has(key)


static func _cut(skel: Skeleton3D, id: String, key: String, wings: bool) -> void:
	_sc = sculpt_of(skel) != ""
	var hips := _on(skel, "hips")
	var chest := _on(skel, "chest")
	for att in [hips, chest]:
		if att:
			for n in att.get_children():
				if str(n.name).begins_with("OutfitCut"):
					att.remove_child(n)
					n.queue_free()
	var cut: Array = CUTS.get(id, {}).get(key, [])
	if cut.is_empty():
		return
	if hips and str(cut[0]) != "":
		var root := Node3D.new()
		root.name = "OutfitCut"
		hips.add_child(root)
		root.scale = Vector3.ONE * float(SCULPT_HIPS.get(sculpt_of(skel), 1.0))   # (hard-pass fix 6a)
		var deep: Array = SCULPT_HIPS_Z.get(sculpt_of(skel), [])
		if not deep.is_empty():
			root.scale.z *= float(deep[0])
			root.position.z = float(deep[1])
		match str(cut[0]):
			"tassets": _tassets(root, key)
			"robe", "robe_ice", "robe_rag": _robe(root, key, str(cut[0]))
			"coat": _coat(root, key, true)
			"sash": _coat(root, key, false)
			"kilt": _kilt(root, key)
		FeatHeads.bake(root, "cut %s %s %s%s" % [id, key, cut[0], " sc" if _sc else ""])
		_keep(root)
	if chest and str(cut[1]) != "" and not wings:
		var root := Node3D.new()
		root.name = "OutfitCutBack"
		chest.add_child(root)
		_cloak(root, key, str(cut[1]))
		FeatHeads.bake(root, "cloak %s %s %s%s" % [id, key, cut[1], " sc" if _sc else ""])
		var fit: Array = SCULPT_BACK.get(sculpt_of(skel), [])
		if not fit.is_empty():   # (hard-pass fix 6a: on the sculpt's own back)
			root.position = fit[0]
			root.scale *= float(fit[1])
		_keep(root)


## The Knight's battle skirt: a broad belt with a round buckle, and six plates hanging
## from it, each edged in the outfit's trim.
static func _tassets(root: Node3D, o: String) -> void:
	var belt := U.cylinder(root, 0.36, 0.09, _m(o, "a_dark"), Vector3(0, 0.02, 0))
	belt.scale = Vector3(1.0, 1.0, 0.82)
	U.cylinder(root, 0.09, 0.05, _m(o, "gold", 0.3, 0.4), Vector3(0, 0.02, 0.3)).rotation.x = PI * 0.5
	for i in 6:
		var ang := TAU * (i + 0.5) / 6.0
		var out := Vector3(sin(ang), 0, cos(ang) * 0.82)
		var plate := U.box(root, Vector3(0.3, 0.36, 0.05), _m(o, "a", 0.4, 0.12), Vector3.ZERO)
		var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, -0.32)
		plate.transform = Transform3D(b, out * 0.37 + Vector3(0, -0.2, 0))
		var rim := U.box(root, Vector3(0.31, 0.06, 0.06), _m(o, "b", 0.4, 0.35), Vector3.ZERO)
		rim.transform = Transform3D(b, out * 0.43 + Vector3(0, -0.37, 0))
		var stud := U.sphere(root, 0.035, _m(o, "gold", 0.3, 0.4), Vector3.ZERO)
		stud.position = out * 0.4 + Vector3(0, -0.12, 0)


## The Mage's robe: a long skirt widening to the ankles, a band of trim at the hem and a
## stripe down the front. "robe_ice": icicles hanging from the hem; "robe_rag": the hem torn
## into points that glow at their tips.
static func _robe(root: Node3D, o: String, kind: String) -> void:
	var skirt := U.cone(root, 0.52, 0.66, _m(o, "a"), Vector3(0, -0.33, 0), 0.3)
	skirt.scale = Vector3(1.0, 1.0, 0.9)
	var sash := U.cylinder(root, 0.32, 0.08, _m(o, "b", 0.4, 0.3), Vector3(0, 0.0, 0))
	sash.scale = Vector3(1.0, 1.0, 0.9)
	if not _sc:   # (fix 6a: on the sculpt, the coat's own front panel is the stripe)
		var stripe := U.box(root, Vector3(0.1, 0.62, 0.04), _m(o, "b", 0.4, 0.3), Vector3(0, -0.33, 0.37))
		stripe.rotation.x = 0.33
	if kind == "robe":
		var hem := U.cone(root, 0.55, 0.08, _m(o, "b", 0.4, 0.3), Vector3(0, -0.64, 0), 0.52)
		hem.scale = Vector3(1.0, 1.0, 0.9)
	var n := 9
	for i in n:
		var ang := TAU * i / float(n)
		var at := Vector3(sin(ang) * 0.5, -0.66, cos(ang) * 0.45)
		if kind == "robe_ice":
			var ic := U.cone(root, 0.07, 0.26 if i % 2 == 0 else 0.16, _m(o, "glacier", 0.2, 0.5), Vector3.ZERO)
			ic.transform = Transform3D(Basis(Vector3.RIGHT, PI), at + Vector3(0, -0.06, 0))
			U.sphere(root, 0.05, _m(o, "b", 0.3, 0.4), at + Vector3(0, 0.04, 0))
		elif kind == "robe_rag":
			var tail := U.cone(root, 0.13, 0.3, _m(o, "a"), Vector3.ZERO)
			tail.transform = Transform3D(Basis(Vector3.RIGHT, PI), at + Vector3(0, -0.1, 0))
			var tip := U.cone(root, 0.05, 0.12, _m(o, "b", 0.4, 0.8), Vector3.ZERO)
			tip.transform = Transform3D(Basis(Vector3.RIGHT, PI), at + Vector3(0, -0.24, 0))
		else:
			U.sphere(root, 0.045, _m(o, "gold", 0.3, 0.4), at + Vector3(sin(ang) * 0.04, 0.03, cos(ang) * 0.04))


## The Rogue's long coat: two tails to the knees behind and a short skirt of leather at the
## sides (`tails`), under a sash knotted at the hip, its two ends hanging.
static func _coat(root: Node3D, o: String, tails: bool) -> void:
	var sash := U.cylinder(root, 0.34, 0.1, _m(o, "b", 0.5, 0.3), Vector3(0, 0.02, 0))
	sash.scale = Vector3(1.0, 1.0, 0.82)
	U.sphere(root, 0.09, _m(o, "b", 0.5, 0.3), Vector3(0.3, 0.02, 0.12))
	for k in 2:
		var end := U.box(root, Vector3(0.09, 0.4 - 0.1 * k, 0.03), _m(o, "b", 0.5, 0.3), Vector3(0.34 + 0.07 * k, -0.2 + 0.04 * k, 0.12 - 0.07 * k))
		end.rotation = Vector3(0.0, 0.3, 0.22 + 0.2 * k)
	if not tails:
		return
	# The coat's skirt: five long panels round the sides and back, open at the front.
	for i in 5:
		var ang := PI * 0.42 + (TAU - PI * 0.84) * i / 4.0
		var out := Vector3(sin(ang), 0, cos(ang) * 0.82)
		var b := Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, -0.26)
		var panel := U.box(root, Vector3(0.36, 0.62, 0.05), _m(o, "a" if i % 2 == 0 else "a_dark"), Vector3.ZERO)
		panel.transform = Transform3D(b, out * 0.4 + Vector3(0, -0.32, 0))
		var edge := U.box(root, Vector3(0.37, 0.06, 0.06), _m(o, "b", 0.5, 0.3), Vector3.ZERO)
		edge.transform = Transform3D(b, out * 0.48 + Vector3(0, -0.61, 0))
	for side in [-1.0, 1.0]:   # the front edges, turned back to show the lining
		var lapel := U.box(root, Vector3(0.1, 0.6, 0.04), _m(o, "b", 0.5, 0.3), Vector3(side * 0.33, -0.32, 0.2))
		lapel.rotation = Vector3(0.24, side * 0.5, side * 0.1)


## The Barbarian's kilt: a wide belt with a great round buckle, pleats in the outfit's two
## tones all round, and a fur tail hanging at each hip.
static func _kilt(root: Node3D, o: String) -> void:
	var belt := U.cylinder(root, 0.4, 0.12, _m(o, "bark"), Vector3(0, 0.03, 0))
	belt.scale = Vector3(1.0, 1.0, 0.85)
	var buckle := U.cylinder(root, 0.13, 0.06, _m(o, "gold", 0.3, 0.4), Vector3(0, 0.03, 0.34))
	buckle.rotation.x = PI * 0.5
	U.sphere(root, 0.06, _m(o, "b", 0.3, 0.6), Vector3(0, 0.03, 0.38))
	var n := 12
	for i in n:
		var ang := TAU * (i + 0.5) / float(n)
		var out := Vector3(sin(ang), 0, cos(ang) * 0.85)
		var pleat := U.box(root, Vector3(0.2, 0.42, 0.05), _m(o, "a" if i % 2 == 0 else "b", 0.7, 0.1), Vector3.ZERO)
		pleat.transform = Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.RIGHT, -0.3), out * 0.4 + Vector3(0, -0.22, 0))
	for side in [-1.0, 1.0]:
		var fur := U.cone(root, 0.11, 0.45, _m(o, "ermine", 0.95, 0.1), Vector3.ZERO)
		fur.transform = Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.FORWARD, side * 0.25), Vector3(side * 0.46, -0.22, 0.05))
		U.sphere(root, 0.1, _m(o, "ermine", 0.95, 0.1), Vector3(side * 0.42, 0.02, 0.05))


## A cloak down the back, in the chest's space. "long": to the ankles, a trim hem and a
## clasp on each shoulder; "train": longer and wider, an ermine hem, sweeping out behind;
## "ragged": torn into long points; "fur": short and broad with a thick fur collar.
static func _cloak(root: Node3D, o: String, kind: String) -> void:
	root.scale = Vector3.ONE * 1.45
	var len: float = {"long": 1.0, "train": 1.12, "ragged": 0.86, "fur": 0.62}.get(kind, 1.0)
	var wide: float = {"long": 0.5, "train": 0.62, "ragged": 0.46, "fur": 0.56}.get(kind, 0.5)
	var lean: float = {"train": 0.34, "fur": 0.16}.get(kind, 0.2)
	var top := Vector3(0, 0.22, -0.26)
	var b := Basis(Vector3.RIGHT, lean)
	var mid := top + b * Vector3(0, -len * 0.5, 0)
	var body := U.cone(root, wide, len, _m(o, "a_dark" if kind != "fur" else "bark"), Vector3.ZERO, 0.3)
	body.transform = Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, 0.22)), mid)
	var lining := U.cone(root, wide * 0.93, len * 0.98, _m(o, "a"), Vector3.ZERO, 0.27)
	lining.transform = Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, 0.2)), mid + Vector3(0, 0, -0.03))
	for k in 3:   # folds
		var fold := U.box(root, Vector3(0.035, len * 0.86, 0.03), _m(o, "a_dark"), Vector3.ZERO)
		fold.transform = Transform3D(b * Basis(Vector3.FORWARD, 0.11 * (k - 1)), mid + b * Vector3(0.17 * (k - 1), -0.03, -0.11))
	var foot := top + b * Vector3(0, -len, 0)
	match kind:
		"long", "train":
			var hem := U.cone(root, wide * 1.03, 0.08, _m(o, "ermine" if kind == "train" else "b", 0.5, 0.35), Vector3.ZERO, wide * 0.98)
			hem.transform = Transform3D(b * Basis.from_scale(Vector3(1.0, 1.0, 0.24)), foot + b * Vector3(0, 0.05, 0))
			if kind == "train":
				for i in 5:
					U.sphere(root, 0.035, _m(o, "black"), foot + b * Vector3((i - 2) * 0.22, 0.05, -0.14))
		"ragged":
			for i in 5:
				var tail := U.cone(root, 0.11, 0.34 + 0.1 * (i % 2), _m(o, "a_dark"), Vector3.ZERO)
				tail.transform = Transform3D(b * Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(1.0, 1.0, 0.3)), foot + b * Vector3((i - 2) * 0.19, -0.12, 0))
				var tip := U.cone(root, 0.045, 0.14, _m(o, "b", 0.4, 0.8), Vector3.ZERO)
				tip.transform = Transform3D(b * Basis(Vector3.RIGHT, PI), foot + b * Vector3((i - 2) * 0.19, -0.3 - 0.05 * (i % 2), 0))
		"fur":
			for i in 6:
				var tuft := U.cone(root, 0.1, 0.26, _m(o, "ermine", 0.95, 0.1), Vector3.ZERO)
				tuft.transform = Transform3D(b * Basis(Vector3.RIGHT, PI), foot + b * Vector3((i - 2.5) * 0.2, -0.06, 0))
	if kind == "fur":
		for i in 7:   # the fur collar over the shoulders
			var ang := PI * (i / 6.0)
			var puff := U.sphere(root, 0.17, _m(o, "ermine", 0.95, 0.1), Vector3(cos(ang) * 0.42, 0.24, -0.08 - sin(ang) * 0.24))
			puff.scale = Vector3(1.0, 0.8, 1.0)
	elif not _sc:   # (hard-pass fix 6a: on a sculpt the clasps floated by the ears)
		for side in [-1.0, 1.0]:
			U.sphere(root, 0.075, _m(o, "gold", 0.3, 0.4), Vector3(side * 0.3, 0.26, -0.16))


# ------------------------------------------------------ the Feat, Drop, event, Bazaar and Race outfits (v445)

## Version 445 (road to 9.5, rebuild 6, "cut the recolours"): the 20 outfits won from Feats,
## Bone Drops, events, the Bazaar and the Crypt Race were the one body in two new colours
## and a pattern. Each now has shapes of its own, none like a base outfit's, seen from the
## run camera: on the shoulders, round the collar and on the back. (`wings`: nothing on the
## back then.)
const MORE := ["bonecarved", "frostbite", "magma", "ghostwalk", "thunder", "shadowflame", "starweave",
	"toxic", "prism", "abyssal", "blood_moon", "silver_moon", "yule_knit", "polar_night", "tidecaller",
	"sunforged", "plaguebone", "nightbloom", "pacesetter", "crystal_sprint"]


static func _more(skel: Skeleton3D, o: String, wings: bool) -> void:
	var c := _on(skel, "chest")
	if c == null:
		return
	var root := _root(c)
	match o:
		"bonecarved": _x_bonecarved(root, o, wings)
		"frostbite": _x_frostbite(root, o, wings)
		"magma": _x_basalt(root, o)
		"ghostwalk": _x_ghost(root, o, wings)
		"thunder": _x_thunder(root, o)
		"shadowflame": _x_shadowflame(root, o)
		"starweave": _x_starweave(root, o, wings)
		"toxic": _x_toxic(root, o, wings)
		"prism": _x_prism(root, o)
		"abyssal": _x_abyssal(root, o)
		"blood_moon": _x_blood_moon(root, o, wings)
		"silver_moon": _x_silver_moon(root, o)
		"yule_knit": _x_yule(root, o, wings)
		"polar_night": _x_polar(root, o, wings)
		"tidecaller": _x_tide(root, o, wings)
		"sunforged": _x_sunforged(root, o, wings)
		"plaguebone": _x_plague(root, o, wings)
		"nightbloom": _x_nightbloom(root, o, wings)
		"pacesetter": _x_fins(root, o, false)
		"crystal_sprint": _x_fins(root, o, true)
	FeatHeads.bake(root, "outfit %s %s%s" % [o, wings, " sc" if _sc else ""])
	_keep(root)


## A row of balls along an arc (a crescent, a tentacle, a scarf): `n` balls from radius r0
## to r1, round `centre` in the plane of `bx` and `by`, from angle a0 to a1.
static func _arc(root: Node3D, mat: Material, centre: Vector3, bx: Vector3, by: Vector3, rad: float, a0: float, a1: float, n: int, r0: float, r1: float) -> void:
	for i in n:
		var f := float(i) / float(maxi(n - 1, 1))
		var a := lerpf(a0, a1, f)
		U.sphere(root, lerpf(r0, r1, f), mat, centre + (bx * cos(a) + by * sin(a)) * rad)


## A flat five-pointed star facing `normal`.
static func _star(root: Node3D, mat: Material, at: Vector3, size: float, normal := Vector3.UP) -> void:
	var b := Basis(Quaternion(Vector3.UP, normal.normalized())) if normal.normalized().dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	for i in 5:
		var ang := TAU * i / 5.0
		var d := b * Vector3(cos(ang), 0, sin(ang))
		_ray(root, size * 0.32, size, mat, at, d)
	U.sphere(root, size * 0.3, mat, at)


## A zigzag bolt from `from` going `dir`, `n` steps.
static func _bolt(root: Node3D, mat: Material, from: Vector3, dir: Vector3, side: Vector3, n: int, step: float) -> void:
	var p := from
	for i in n:
		var q := p + dir.normalized() * step + side * (step * 0.6 if i % 2 == 0 else -step * 0.6)
		var mid := (p + q) * 0.5
		var seg := U.box(root, Vector3(0.05, (q - p).length(), 0.05), mat, Vector3.ZERO)
		seg.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), mid)
		p = q


## Bonecarved: a carved bone yoke laid across the shoulders (dark grooves cut in it), a
## spine of vertebrae down the back, and a jaw-bone on each shoulder.
static func _x_bonecarved(root: Node3D, o: String, wings: bool) -> void:
	var yoke := U.cylinder(root, 0.5, 0.1, _m(o, "a", 0.6, 0.12), Vector3(0, 0.14, -0.04))
	yoke.scale = Vector3(1.0, 1.0, 0.8)
	for i in 8:   # the carved grooves, like spokes round the neck
		var ang := TAU * (i + 0.5) / 8.0
		var g := U.box(root, Vector3(0.04, 0.03, 0.3), _m(o, "b"), Vector3(cos(ang) * 0.36, 0.25, sin(ang) * 0.29 - 0.04))
		g.rotation.y = -ang + PI * 0.5
	for side in [-1.0, 1.0]:   # a jaw-bone, teeth up
		var jaw := U.box(root, Vector3(0.12, 0.08, 0.42), _m(o, "a", 0.6, 0.12), Vector3(side * 0.5, 0.24, 0.0))
		jaw.rotation.z = -side * 0.3
		for k in 4:
			_ray(root, 0.035, 0.12, _m(o, "a", 0.6, 0.12), Vector3(side * 0.52, 0.28, -0.15 + 0.1 * k), Vector3(side * 0.3, 1.0, 0))
	if not wings:
		for k in 6:   # the spine
			var v := U.box(root, Vector3(0.2 - 0.015 * k, 0.07, 0.1), _m(o, "a", 0.6, 0.12), Vector3(0, 0.05 - 0.14 * k, -0.36 - 0.01 * k))
			v.rotation.x = 0.15
			U.box(root, Vector3(0.05, 0.05, 0.08), _m(o, "b"), Vector3(0, 0.05 - 0.14 * k, -0.42 - 0.01 * k))


## Frostbite: a great six-armed snowflake standing on the back, drifts of snow on the
## shoulders, and a frosted hood bunched round the neck.
static func _x_frostbite(root: Node3D, o: String, wings: bool) -> void:
	var hood := U.cylinder(root, 0.4, 0.16, _m(o, "b", 0.95, 0.15), Vector3(0, 0.12, -0.08))
	hood.scale = Vector3(1.0, 1.0, 0.9)
	for side in [-1.0, 1.0]:
		for k in 3:   # snow drifts
			var s := U.sphere(root, 0.17 - 0.03 * k, _m(o, "b", 0.95, 0.15), Vector3(side * (0.42 + 0.06 * k), 0.24 - 0.02 * k, 0.08 - 0.14 * k))
			s.scale = Vector3(1.2, 0.6, 1.0)
	if not wings:
		var at := Vector3(0, 0.42, -0.46)
		for i in 6:
			var ang := TAU * i / 6.0
			var d := Vector3(cos(ang), sin(ang), 0.0)
			var arm := U.box(root, Vector3(0.06, 0.5, 0.04), _m(o, "a_glow", 0.2, 0.9), Vector3.ZERO)
			arm.transform = Transform3D(Basis(Vector3.BACK, ang - PI * 0.5), at + d * 0.25)
			for s in [-1.0, 1.0]:   # its little branches
				var tw := U.box(root, Vector3(0.04, 0.16, 0.04), _m(o, "a_glow", 0.2, 0.9), Vector3.ZERO)
				tw.transform = Transform3D(Basis(Vector3.BACK, ang - PI * 0.5 + s * 0.8), at + d * 0.34 + Vector3(-d.y, d.x, 0) * s * 0.05)
		U.sphere(root, 0.08, _m(o, "b", 0.95, 0.15), at)


## Cinder Ice: clusters of black basalt columns on the shoulders, flat-topped like a lava
## field, their tops glowing ice blue.
static func _x_basalt(root: Node3D, o: String) -> void:
	for side in [-1.0, 1.0]:
		for k in 6:
			var ang := TAU * k / 6.0
			var at := Vector3(side * 0.46 + cos(ang) * 0.13, 0.08, sin(ang) * 0.15) if k < 5 else Vector3(side * 0.46, 0.08, 0)
			var h := 0.26 + 0.12 * ((k * 7 + int(side + 1.0)) % 3)
			var col := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.095
			cm.bottom_radius = 0.095
			cm.height = h
			cm.radial_segments = 6
			col.mesh = cm
			col.material_override = _m(o, "a", 0.9, 0.0)
			col.position = at + Vector3(0, h * 0.5, 0)
			root.add_child(col)
			U.cylinder(root, 0.06, 0.03, _m(o, "ice_crack", 0.3, 0.9), at + Vector3(0, h, 0))


## Ghostwalk: mint ghost-light trailing off the shoulders and back like a long veil in the
## wind, and two will-o'-wisps floating by the head.
static func _x_ghost(root: Node3D, o: String, wings: bool) -> void:
	# (v709, review of 708: "Ghostwalk's collar is a black bar across Bjorn's mouth, two white
	# balls float beside his head": a sculpt's head comes down over the collar, so it wears
	# no cowl, and no wisps by the head; the ghost-light trails carry the look)
	if not _sc:
		var cowl := U.cylinder(root, 0.42, 0.14, _m(o, "a", 0.8, 0.05), Vector3(0, 0.12, -0.06))
		cowl.scale = Vector3(1.0, 1.0, 0.85)
	for side in [-1.0, 1.0]:   # trails of ghost-light drifting off, waving, thinning out
		for k in 2:
			for j in 8:
				var t := float(j) / 7.0
				var at := Vector3(side * (0.42 + 0.1 * k + 0.25 * t), 0.24 + 0.2 * t + 0.08 * sin(t * 7.0 + k), -0.05 - 0.15 * k - 0.75 * t)
				U.sphere(root, lerpf(0.11, 0.03, t), _m(o, "ghost" if j % 2 == 0 else "ghost_deep", 0.5, 0.45), at)
	if not wings:
		for j in 8:
			var t := float(j) / 7.0
			U.sphere(root, lerpf(0.13, 0.04, t), _m(o, "ghost" if j % 2 == 0 else "ghost_deep", 0.5, 0.45), Vector3(0.1 * sin(t * 6.0), 0.1 + 0.15 * t, -0.34 - 0.7 * t))
	for side in [-1.0, 1.0]:   # will-o'-wisps
		if not _sc:
			U.sphere(root, 0.08, _m(o, "b_glow", 0.4, 1.0), Vector3(side * 0.62, 0.6, -0.18))


## Thunder: a dark storm cloud on each shoulder, yellow lightning forking down out of it,
## and a lightning rod on the back.
static func _x_thunder(root: Node3D, o: String) -> void:
	for side in [-1.0, 1.0]:
		for k in 4:
			var ang := TAU * k / 4.0
			U.sphere(root, 0.15 + 0.03 * (k % 2), _m(o, "cloud" if k % 2 == 0 else "cloud_dark", 0.9, 0.05), Vector3(side * 0.47 + cos(ang) * 0.12, 0.36 + 0.04 * (k % 2), sin(ang) * 0.12))
		_bolt(root, _m(o, "b_glow", 0.3, 1.8), Vector3(side * 0.52, 0.3, 0.06), Vector3(side * 0.4, -1.0, 0.1), Vector3(side, 0, 0), 3, 0.16)
		_bolt(root, _m(o, "b_glow", 0.3, 1.8), Vector3(side * 0.44, 0.3, -0.1), Vector3(side * 0.2, -1.0, -0.3), Vector3(0, 0, 1), 3, 0.14)
	U.cylinder(root, 0.03, 0.6, _m(o, "silver", 0.3, 0.2), Vector3(0.16, 0.1, -0.36))
	U.sphere(root, 0.07, _m(o, "b_glow", 0.3, 1.8), Vector3(0.16, 0.72, -0.36))


## Shadowflame: a crown of tall blue flames burning all round the neck, from a black iron
## collar.
static func _x_shadowflame(root: Node3D, o: String) -> void:
	if not _sc:   # (hard-pass fix 6a: on a sculpt the iron ring floated round the chest)
		var collar := U.cylinder(root, 0.38, 0.08, _m(o, "a", 0.6, 0.0), Vector3(0, 0.14, -0.04))
		collar.scale = Vector3(1.0, 1.0, 0.85)
	for i in 9:
		var ang := TAU * i / 9.0 + 0.2
		var out := Vector3(cos(ang), 0, sin(ang) * 0.85)
		var tall := 0.5 + 0.18 * float(i % 3 == 0) + (0.15 if sin(ang) < -0.3 else 0.0)
		_ray(root, 0.1, tall, _m(o, "b_glow", 0.4, 2.0), out * 0.36 + Vector3(0, 0.2, -0.04), out * 0.35 + Vector3(0, 1.0, 0))
		_ray(root, 0.05, tall * 0.6, _m(o, "white_glow", 0.4, 2.0), out * 0.36 + Vector3(0, 0.2, -0.04), out * 0.35 + Vector3(0, 1.0, 0))


## Starweave: gold stars on the shoulders and a constellation stitched across the back,
## its stars joined by gold thread.
static func _x_starweave(root: Node3D, o: String, wings: bool) -> void:
	for side in [-1.0, 1.0]:
		_star(root, _m(o, "b_glow", 0.3, 0.9), Vector3(side * 0.47, 0.32, 0.0), 0.22)
	if not wings:
		var pts := [Vector3(-0.22, 0.25, -0.42), Vector3(0.0, 0.42, -0.45), Vector3(0.24, 0.2, -0.42), Vector3(0.12, -0.08, -0.4), Vector3(-0.16, -0.14, -0.4)]
		for i in pts.size():
			_star(root, _m(o, "b_glow", 0.3, 0.9), pts[i], 0.1 if i != 1 else 0.15, Vector3.BACK)
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[(i + 1) % pts.size()]
			var th := U.box(root, Vector3(0.018, (q - p).length(), 0.018), _m(o, "b_glow", 0.3, 0.9), Vector3.ZERO)
			th.transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())), (p + q) * 0.5)


## Toxic: two glass tanks of glowing green on the back, tubes running to the shoulders,
## bubbles rising out of their purple caps.
## Version 468 (review of 456, fix 9, "Toxic gets real tanks and tubes"): the tanks were small
## and hid behind the body; seen from the front the look was two purple balls on a lime hero.
## Now two tall tanks of bright brew lean out past the shoulders (their glowing tops show from
## the front and from the run camera), banded in dark metal, each with a valve wheel; a thick
## hose arcs from each tank over the shoulder to a glowing canister strapped to the chest.
static func _x_toxic(root: Node3D, o: String, wings: bool) -> void:
	var frame := _m(o, "b", 0.4, 0.2)
	var brew := _m(o, "brew", 0.25, 1.3)
	var hose := _m(o, "b_dark", 0.6, 0.1)
	var y := 0.0 if not wings else 0.25
	var z := -0.42 if not wings else -0.05
	var h := 0.8 if not wings else 0.55
	var tops: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		var foot := Vector3(side * 0.2, y - 0.25, z)
		var up := Vector3(side * 0.32, 1.0, -0.05).normalized()   # (leaning out past the shoulder)
		_ray(root, 0.165, h, brew, foot, up, 0.165)   # the brew glowing through the glass
		for k in 3:   # dark metal bands, top, middle and foot
			_ray(root, 0.185, 0.07, frame, foot + up * (h * [0.0, 0.5, 0.93][k] - 0.02), up, 0.185)
		var top := foot + up * (h + 0.05)
		_ray(root, 0.12, 0.08, frame, top - up * 0.04, up, 0.07)   # the cap
		_ray(root, 0.11, 0.03, _m(o, "a", 0.4, 0.3), top + up * 0.06, up, 0.11)   # a valve wheel
		tops.append(top)
		for k in 2:   # bubbles rising out of it
			U.sphere(root, 0.06 - 0.015 * k, _m(o, "a_glow", 0.2, 1.4), top + up * (0.18 + 0.16 * k) + Vector3(side * 0.03 * k, 0, 0))
	# (v485, review of 479 fix 9: no chest canister, the weapon went through it; the hoses
	# run over the shoulders up to the gas mask's drums, _face)
	var can := Vector3(0, 0.38, 0.22)
	# The hoses: from each tank's top, up over the shoulder and in under the chin.
	for t in tops.size():
		var side := -1.0 if t == 0 else 1.0
		var a: Vector3 = tops[t] - Vector3(0, 0.05, 0)
		var pts: Array[Vector3] = [a, Vector3(side * 0.42, 0.42, -0.12), Vector3(side * 0.36, 0.42, 0.12), can + Vector3(side * 0.14, 0.0, 0)]
		for n in pts.size() - 1:
			var p: Vector3 = pts[n]
			var q: Vector3 = pts[n + 1]
			_ray(root, 0.05, p.distance_to(q) + 0.04, hose, p - (q - p).normalized() * 0.02, q - p, 0.05)
			U.sphere(root, 0.06, frame, q)   # (a clamp at each bend)


## Prism: clusters of tall crystal prisms in pastel pink, mint and sky standing off the
## shoulders and the back.
static func _x_prism(root: Node3D, o: String) -> void:
	var tones := ["pink", "mint", "sky"]
	for side in [-1.0, 1.0]:
		for k in 4:
			var pr := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.09
			cm.height = 0.5 - 0.07 * k
			cm.radial_segments = 3
			pr.mesh = cm
			pr.material_override = _m(o, tones[k % 3], 0.1, 0.6)
			var d := Vector3(side * (0.25 + 0.2 * k), 1.0, 0.3 * (k - 1.5)).normalized()
			pr.transform = Transform3D(Basis(Quaternion(Vector3.UP, d)), Vector3(side * (0.42 + 0.04 * k), 0.2, -0.12 + 0.1 * k) + d * cm.height * 0.5)
			root.add_child(pr)
	for k in 3:
		var pr := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.1
		cm.height = 0.6 - 0.12 * (k % 2)
		cm.radial_segments = 3
		pr.mesh = cm
		pr.material_override = _m(o, tones[(k + 1) % 3], 0.1, 0.6)
		var d := Vector3(0.45 * (k - 1), 1.0, -0.5).normalized()
		pr.transform = Transform3D(Basis(Quaternion(Vector3.UP, d)), Vector3(0.12 * (k - 1), 0.15, -0.34) + d * cm.height * 0.5)
		root.add_child(pr)


## Abyssal: tentacles curling over each shoulder, and a deep-sea angler's lure arching up
## from the back over the head, its bulb glowing teal.
static func _x_abyssal(root: Node3D, o: String) -> void:
	for side in [-1.0, 1.0]:
		for k in 2:
			var z := 0.1 - 0.22 * k
			_arc(root, _m(o, "sea_flesh", 0.5, 0.2), Vector3(side * 0.44, 0.2, z), Vector3(side, 0, 0), Vector3.UP, 0.16, PI * 0.85, -PI * 0.2, 8, 0.1, 0.04)
			for j in 3:   # suckers
				U.sphere(root, 0.03, _m(o, "b_glow", 0.4, 1.2), Vector3(side * (0.44 + 0.16 * cos(PI * 0.5 - 0.5 * j)), 0.2 + 0.16 * sin(PI * 0.5 - 0.5 * j) + 0.06, z))
	_arc(root, _m(o, "sea_flesh", 0.5, 0.2), Vector3(0, 0.55, -0.12), Vector3(0, 0, -1), Vector3.UP, 0.45, 0.0, PI * 0.75, 10, 0.05, 0.03)
	U.sphere(root, 0.12, _m(o, "b_glow", 0.4, 1.2), Vector3(0, 0.55 + 0.45 * sin(PI * 0.75), -0.12 - 0.45 * cos(PI * 0.75)))


## Blood Moon: a great golden moon rising behind the shoulders, and bat wings folded over
## each shoulder.
static func _x_blood_moon(root: Node3D, o: String, wings: bool) -> void:
	for side in [-1.0, 1.0]:
		for k in 3:   # the wing's fingers fanning out, a web between
			var d := Vector3(side * (0.9 - 0.3 * k), 0.5 - 0.2 * k, -0.2 - 0.3 * k)
			_ray(root, 0.035, 0.45, _m(o, "a_dark", 0.6, 0.0), Vector3(side * 0.42, 0.26, 0.0), d)
			var web := U.box(root, Vector3(0.02, 0.36, 0.2), _m(o, "a", 0.6, 0.05), Vector3.ZERO)
			web.transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), Vector3(side * 0.42, 0.26, -0.04) + d.normalized() * 0.2)
	if not wings:
		var moon := U.cylinder(root, 0.34, 0.04, _m(o, "b_glow", 0.3, 1.0), Vector3.ZERO)
		moon.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.25), Vector3(0, 0.5, -0.5))
		for k in 3:   # its dark seas
			var sea := U.cylinder(root, 0.07 + 0.03 * k, 0.05, _m(o, "b_dark", 0.7, 0.3), Vector3.ZERO)
			sea.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.25), Vector3(-0.12 + 0.13 * k, 0.48 + 0.08 * (k % 2), -0.53))


## Silver Moon: a silver crescent standing up on each shoulder, horns to the sky, small
## silver stars between them on the collar.
static func _x_silver_moon(root: Node3D, o: String) -> void:
	for side in [-1.0, 1.0]:
		# (a crescent facing the camera behind: a bowl of light, thick in the middle, horns up)
		var bx := Vector3(1, 0, 0)
		var by := Vector3(0, 0.8, 0.6)
		_arc(root, _m(o, "b_glow", 0.3, 0.9), Vector3(side * 0.5, 0.5, -0.06), bx, by, 0.24, -PI * 0.08, -PI * 0.92, 11, 0.04, 0.04)
		_arc(root, _m(o, "b_glow", 0.3, 0.9), Vector3(side * 0.5, 0.5, -0.06), bx, by, 0.22, -PI * 0.3, -PI * 0.7, 5, 0.075, 0.075)
		var plate := U.sphere(root, 0.2, _m(o, "a", 0.5, 0.1), Vector3(side * 0.47, 0.16, 0.0))
		plate.scale = Vector3(1.1, 0.5, 1.1)
	for k in 4:
		var ang := PI * (0.15 + 0.7 * k / 3.0)
		_star(root, _m(o, "b_glow", 0.3, 0.9), Vector3(cos(ang) * 0.3, 0.24, -sin(ang) * 0.3 - 0.04), 0.07)


## Yule Knit: a chunky striped scarf wound round the neck, one long end down the back with
## a pom-pom, and a gold bell on each shoulder.
static func _x_yule(root: Node3D, o: String, wings: bool) -> void:
	for i in 12:
		var ang := TAU * i / 12.0
		U.sphere(root, 0.12, _m(o, "a" if i % 2 == 0 else "b", 0.95, 0.1), Vector3(cos(ang) * 0.34, 0.2, sin(ang) * 0.3 - 0.04))
	var n := 3 if wings else 6
	for k in n:   # the long end
		U.box(root, Vector3(0.2, 0.12, 0.08), _m(o, "a" if k % 2 == 0 else "b", 0.95, 0.1), Vector3(0.1 + 0.02 * k, 0.12 - 0.13 * k, -0.36 - 0.02 * k))
	U.sphere(root, 0.1, _m(o, "b", 0.95, 0.1), Vector3(0.1 + 0.02 * n, 0.12 - 0.13 * n, -0.38 - 0.02 * n))
	for side in [-1.0, 1.0]:
		U.sphere(root, 0.09, _m(o, "gold", 0.3, 0.5), Vector3(side * 0.46, 0.25, 0.08))
		U.sphere(root, 0.07, _m(o, "a", 0.95, 0.1), Vector3(side * 0.46, 0.36, 0.08))   # its holly bow


## Polar Night: ribbons of the northern lights rising off the shoulders and rippling back.
static func _x_polar(root: Node3D, o: String, wings: bool) -> void:
	var tones := ["b_glow", "violet"]
	for side in [-1.0, 1.0]:
		for r in 2:
			for k in 6:
				var t := float(k) / 5.0
				var at := Vector3(side * (0.36 + 0.12 * r + 0.08 * sin(t * 5.0 + r)), 0.25 + 0.55 * t, -0.05 - 0.45 * t - 0.12 * r)
				var seg := U.box(root, Vector3(0.03, 0.14, 0.18), _m(o, tones[r], 0.3, 1.4), at)
				seg.rotation = Vector3(-0.6, side * 0.25 * sin(t * 4.0 + r), 0)
	if not wings:   # a curtain of the lights hanging down the back
		for k in 9:
			var x := -0.32 + 0.08 * k
			var h := 0.32 + 0.14 * sin(k * 1.3)
			var strip := U.box(root, Vector3(0.05, h, 0.03), _m(o, "b_glow" if k % 3 != 1 else "violet", 0.3, 1.4), Vector3(x, 0.15 + h * 0.5 + 0.06 * sin(k * 0.9), -0.4 - 0.04 * sin(k * 1.7)))
			strip.rotation.x = -0.25


## Tidecaller: scallop shells for pauldrons (ribbed, fanned), sea-green coral growing up the
## back.
static func _x_tide(root: Node3D, o: String, wings: bool) -> void:
	# Version 477 (review of 469, fix 9, "nothing sold is just a tint"): a great scallop shell
	# worn on the back like a shield, ribbed in sand-gold, its hinge a teal pearl; branching
	# teal coral growing up behind each shoulder; shell pauldrons; a starfish on the chest.
	var sand := _m(o, "a", 0.45, 0.15)
	var sand_l := _m(o, "a_light", 0.45, 0.2)
	var teal := _m(o, "b_glow", 0.35, 0.9)
	for side in [-1.0, 1.0]:
		for k in 7:   # the scallop pauldron's ribs, fanning out from its hinge at the neck
			var ang := -0.9 + 1.8 * k / 6.0
			var d := Vector3(side * cos(ang), 0.3, sin(ang))
			var rib := U.box(root, Vector3(0.11, 0.06, 0.5), sand if k % 2 == 0 else sand_l, Vector3.ZERO)
			rib.transform = Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, -0.3), Vector3(side * 0.3, 0.24, 0.0) + d.normalized() * 0.24)
		U.sphere(root, 0.08, teal, Vector3(side * 0.3, 0.3, 0.0))
	# the starfish on the chest
	for i in 5:
		var ang := TAU * i / 5.0 + PI * 0.5
		_ray(root, 0.06, 0.2, _m(o, "shell_in", 0.6, 0.2), Vector3(0, 0.02, 0.37), Vector3(cos(ang), sin(ang), 0.15), 0.02)
	U.sphere(root, 0.06, _m(o, "shell_in", 0.6, 0.2), Vector3(0, 0.02, 0.38))
	if wings:
		return
	# the great shell on the back: eleven ribs fanning up from a hinge between the shoulder blades
	var hinge := Vector3(0, -0.28, -0.42)
	var lean := Basis(Vector3.RIGHT, 0.32)   # (tipped back so the camera behind sees its face)
	for k in 11:
		var ang := PI * (0.08 + 0.84 * k / 10.0)
		var d := lean * Vector3(cos(ang), sin(ang), 0.0)
		var rl := 0.78 - 0.1 * absf(k - 5.0) / 5.0
		var rib := _ray(root, 0.1, rl, sand if k % 2 == 0 else sand_l, hinge, d, 0.13)
		rib.scale = Vector3(1.0, 1.0, 0.45)
		var ridge := _ray(root, 0.025, rl * 0.95, _m(o, "a_dark", 0.5, 0.1), hinge + lean * Vector3(0, 0, -0.04), d, 0.03)
		ridge.position += lean * Vector3(0, 0, -0.035)
	var rim := U.sphere(root, 0.09, teal, hinge + Vector3(0, 0.02, 0.02))
	rim.scale = Vector3(1.6, 1.0, 1.0)
	# branching coral rising behind each shoulder
	for side in [-1.0, 1.0]:
		var base := Vector3(side * 0.3, 0.1, -0.36)
		var up := Vector3(side * 0.35, 1.0, -0.3)
		_ray(root, 0.055, 0.62, teal, base, up, 0.03)
		for b in 3:
			var at := base + up.normalized() * (0.18 + 0.15 * b)
			_ray(root, 0.035, 0.28 - 0.05 * b, teal, at, Vector3(side * (0.9 - 0.4 * b), 0.7, -0.2 + 0.25 * (b % 2)), 0.015)
			U.sphere(root, 0.04, _m(o, "b_glow", 0.3, 1.4), at + Vector3(side * (0.9 - 0.4 * b), 0.7, -0.2 + 0.25 * (b % 2)).normalized() * (0.28 - 0.05 * b))


## Sunforged: forged plate pauldrons stacked in three with molten gold between them, a great
## sun disc of gold rays standing on the back, and a forge hammer slung across it.
static func _x_sunforged(root: Node3D, o: String, wings: bool) -> void:
	var iron := _m(o, "iron", 0.35, 0.1)
	var molten := _m(o, "b_glow", 0.3, 1.6)
	for side in [-1.0, 1.0]:
		for k in 3:   # rounded plates of dark forged iron, molten gold glowing between them
			var r := 0.28 - 0.04 * k
			var pl := U.sphere(root, r, _m(o, "a", 0.35, 0.15), Vector3(side * (0.46 + 0.06 * k), 0.22 - 0.11 * k, 0.0))   # (bronze: black and gold bands read as a bee)
			pl.scale = Vector3(1.05, 0.5, 1.1)
			var seam := U.sphere(root, r + 0.01, molten, Vector3(side * (0.46 + 0.06 * k), 0.19 - 0.11 * k, 0.0))
			seam.scale = Vector3(1.05, 0.1, 1.1)
		for k in 3:
			U.sphere(root, 0.04, _m(o, "gold", 0.3, 0.3), Vector3(side * 0.44, 0.34, -0.18 + 0.18 * k))
		# a spike of gold rising off each pauldron, like a sun's ray
		_ray(root, 0.07, 0.3, molten, Vector3(side * 0.5, 0.3, 0.0), Vector3(side * 0.5, 1.0, 0.0), 0.0)
	if wings:
		return
	# the sun disc: a bronze disc ringed in molten gold, twelve rays (long and short) round it
	var at := Vector3(0, 0.42, -0.5)
	var face := Basis(Vector3.RIGHT, PI * 0.5 - 0.3)   # (stood up, tipped back to the camera)
	var disc := U.cylinder(root, 0.34, 0.06, _m(o, "a", 0.4, 0.3), Vector3.ZERO)
	disc.transform = Transform3D(face, at)
	var ring := U.cylinder(root, 0.4, 0.04, molten, Vector3.ZERO)
	ring.transform = Transform3D(face, at - face.y * 0.02)
	var core := U.cylinder(root, 0.16, 0.08, molten, Vector3.ZERO)
	core.transform = Transform3D(face, at + face.y * 0.02)
	for i in 12:
		var ang := TAU * i / 12.0
		var d := face * Vector3(cos(ang), 0.0, sin(ang))
		_ray(root, 0.075 if i % 2 == 0 else 0.055, 0.42 if i % 2 == 0 else 0.26, molten, at + d * 0.38, d, 0.0)
	# the forge hammer across it
	var handle := U.cylinder(root, 0.045, 1.0, _m(o, "bark"), Vector3.ZERO)
	handle.transform = Transform3D(Basis(Vector3.BACK, 0.75), Vector3(0.05, 0.2, -0.6))
	var head := U.box(root, Vector3(0.42, 0.24, 0.24), iron, Vector3.ZERO)
	head.transform = Transform3D(Basis(Vector3.BACK, 0.75), Vector3(-0.3, 0.6, -0.6))
	var hface := U.box(root, Vector3(0.44, 0.07, 0.25), molten, Vector3.ZERO)
	hface.transform = Transform3D(Basis(Vector3.BACK, 0.75), Vector3(-0.34, 0.65, -0.6))


## Plaguebone: a plague doctor's tall stiff collar, great fans of crow feathers sweeping up off
## the shoulders, a bone-white beak mask hanging at the chest, and a censer of lime smoke
## swinging on the back.
static func _x_plague(root: Node3D, o: String, wings: bool) -> void:
	# (v709, review of 708: "Plaguebone puts a flat black block behind the face": the funnel
	# collar stood round a sculpt's lower head; the beak mask and the feathers carry it)
	if not _sc:
		var collar := U.cone(root, 0.34, 0.42, _m(o, "a", 0.7, 0.0), Vector3(0, 0.14, -0.08), 0.48)
		collar.scale = Vector3(1.0, 1.0, 0.85)
	var black := _m(o, "crow", 0.3, 0.12)
	var dark := _m(o, "crow_green", 0.3, 0.12)
	for side in [-1.0, 1.0]:
		for k in 7:   # long crow feathers, fanned up and back from each shoulder
			var ang := -0.25 + 0.2 * k
			var d := Vector3(side * cos(ang) * 0.75, 0.55 + 0.35 * sin(ang), -0.55 - 0.08 * k).normalized()
			_ray(root, 0.09, 0.66 - 0.03 * absf(k - 3.0), black if k % 2 == 0 else dark, Vector3(side * 0.4, 0.22, -0.1), d, 0.012)
			U.sphere(root, 0.045, _m(o, "b_glow", 0.4, 1.0), Vector3(side * 0.4, 0.22, -0.1) + d * (0.62 - 0.03 * absf(k - 3.0)))   # (a lime tip: black plumes vanished on dark floors)
		U.sphere(root, 0.06, _m(o, "b_glow", 0.4, 1.0), Vector3(side * 0.4, 0.24, -0.08))
	# (v485: the beak mask is worn on the face now: _face)
	if wings:
		return
	# the censer: a brass lantern on a chain off the back, lime smoke curling up from it
	_ray(root, 0.015, 0.36, _m(o, "silver", 0.3, 0.2), Vector3(0.12, 0.2, -0.42), Vector3(0.25, -1.0, -0.3), 0.015)
	var cens := U.sphere(root, 0.15, _m(o, "gold", 0.3, 0.3), Vector3(0.2, -0.2, -0.52))
	cens.scale = Vector3(1.0, 1.15, 1.0)
	_ray(root, 0.1, 0.12, _m(o, "gold", 0.3, 0.3), Vector3(0.2, -0.04, -0.52), Vector3.UP, 0.0)
	U.sphere(root, 0.08, _m(o, "b_glow", 0.3, 1.6), Vector3(0.2, -0.2, -0.62))
	for k in 4:
		U.sphere(root, 0.07 + 0.035 * k, _m(o, "b_glow", 0.5, 1.0), Vector3(0.2 + 0.07 * sin(k * 2.0), 0.04 + 0.2 * k, -0.56 - 0.07 * k))


## Nightbloom: vines curling over the shoulders, big night lilies opening on them, and a great
## lily in full bloom standing on the back, its six petals open round a violet glowing heart.
static func _x_nightbloom(root: Node3D, o: String, wings := false) -> void:
	var vine := _m(o, "a", 0.7, 0.1)
	var petal := _m(o, "lily", 0.5, 0.35)   # (pale lilac petals: green ones read as more leaves)
	var heart := _m(o, "b_glow", 0.4, 1.6)
	for side in [-1.0, 1.0]:
		_arc(root, vine, Vector3(side * 0.38, 0.12, -0.05), Vector3(side, 0, 0), Vector3(0, 0.6, -0.8).normalized(), 0.26, -1.2, 2.4, 10, 0.055, 0.035)
		for k in 2:
			var at := Vector3(side * (0.52 - 0.12 * k), 0.3 + 0.08 * k, 0.12 - 0.34 * k)
			for p in 5:
				var ang := TAU * p / 5.0
				var pt := _ray(root, 0.1, 0.34, petal, at, Vector3(cos(ang) * 0.7, 1.0, sin(ang) * 0.7), 0.02)
				pt.scale = Vector3(1.0, 1.0, 0.45)
			U.sphere(root, 0.09, heart, at + Vector3(0, 0.07, 0))
		for k in 3:   # leaves along the vine
			var lf := U.sphere(root, 0.16, vine if k % 2 == 0 else _m(o, "leaf_light", 0.7, 0.1), Vector3(side * (0.36 + 0.06 * k), 0.18 - 0.1 * k, -0.22 + 0.2 * k))
			lf.scale = Vector3(0.5, 0.12, 1.2)
			lf.rotation = Vector3(0.3, side * 0.7, -side * 0.5)
	if wings:
		return
	# the great lily on the back
	var at := Vector3(0, 0.32, -0.5)
	var face := Basis(Vector3.RIGHT, -0.55)   # (opening up and back, to the camera behind)
	_arc(root, vine, Vector3(0, -0.2, -0.38), Vector3(1, 0, 0), Vector3.UP, 0.12, -0.6, 1.4, 6, 0.05, 0.06)
	for p in 6:
		var ang := TAU * p / 6.0
		var d := face * Vector3(cos(ang) * 0.75, 0.75, sin(ang) * 0.75)
		var big := _ray(root, 0.16, 0.6, petal, at, d, 0.03)
		big.scale = Vector3(1.0, 1.0, 0.4)
		var vein := _ray(root, 0.03, 0.5, heart, at + d.normalized() * 0.03, d, 0.01)
		vein.scale = Vector3(1.0, 1.0, 0.5)
	U.sphere(root, 0.14, heart, at + face * Vector3(0, 0.08, 0))
	for k in 5:   # the stamens
		var ang := TAU * k / 5.0
		var d := face * Vector3(cos(ang) * 0.3, 1.0, sin(ang) * 0.3)
		_ray(root, 0.015, 0.26, _m(o, "gold", 0.3, 0.4), at, d, 0.015)
		U.sphere(root, 0.035, _m(o, "gold", 0.3, 0.6), at + d.normalized() * 0.27)


## Pacesetter: racing fins swept back off the shoulders, an orange stripe down each, and
## twin exhausts on the back. Crystal Sprint: the same speed, in shards of glowing crystal.
static func _x_fins(root: Node3D, o: String, crystal: bool) -> void:
	for side in [-1.0, 1.0]:
		if crystal:
			for k in 4:
				_ray(root, 0.08 - 0.012 * k, 0.6 - 0.08 * k, _m(o, "b_glow" if k % 2 == 0 else "a_light", 0.1, 1.2), Vector3(side * (0.4 + 0.03 * k), 0.24 + 0.03 * k, 0.12 - 0.08 * k), Vector3(side * (0.5 + 0.1 * k), 0.35, -1.0))
		else:
			for k in 2:
				var fin := U.box(root, Vector3(0.04, 0.22 - 0.06 * k, 0.6 - 0.12 * k), _m(o, "a", 0.3, 0.1), Vector3.ZERO)
				fin.transform = Transform3D(Basis(Vector3.UP, side * 0.35) * Basis(Vector3.RIGHT, -0.35), Vector3(side * (0.42 + 0.1 * k), 0.32 - 0.04 * k, -0.18))
				var st := U.box(root, Vector3(0.05, 0.05, 0.6 - 0.12 * k), _m(o, "b_glow", 0.3, 1.2), Vector3.ZERO)
				st.transform = Transform3D(Basis(Vector3.UP, side * 0.35) * Basis(Vector3.RIGHT, -0.35), Vector3(side * (0.42 + 0.1 * k), 0.44 - 0.07 * k, -0.2))
	if not crystal:
		for side in [-1.0, 1.0]:
			var ex := U.cylinder(root, 0.08, 0.3, _m(o, "silver", 0.3, 0.2), Vector3.ZERO)
			ex.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.3), Vector3(side * 0.13, 0.05, -0.38))
			var fl := _ray(root, 0.07, 0.3, _m(o, "b_glow", 0.3, 1.2), Vector3(side * 0.13, 0.0, -0.5), Vector3(0, -0.3, -1.0))
			fl.scale = Vector3.ONE
	else:
		for k in 3:
			_ray(root, 0.07, 0.5 - 0.1 * (k % 2), _m(o, "b_glow", 0.1, 1.2), Vector3(0.12 * (k - 1), 0.1, -0.34), Vector3(0.3 * (k - 1), 0.5, -1.0))


## The wizard's hat for these outfits: a band in the outfit's trim and eight of its own
## pieces round the brim.
static func _more_hat(root: Node3D, o: String) -> void:
	var band := U.cylinder(root, 0.62, 0.1, _m(o, "b", 0.5, 0.3), Vector3(0, 0.12, 0))
	band.scale = Vector3(1.0, 1.0, 1.0)
	for k in 8:
		var ang := TAU * k / 8.0
		var out := Vector3(cos(ang), 0, sin(ang))
		var at := out * 0.9 + Vector3(0, 0.06, 0)
		match o:
			"bonecarved", "plaguebone": _ray(root, 0.07, 0.3, _m(o, "a", 0.6, 0.0) if o == "bonecarved" else _m(o, "crow", 0.3, 0.12), at, out * 0.5 + Vector3.UP)
			"frostbite", "prism", "crystal_sprint", "magma": _ray(root, 0.08, 0.36, _m(o, ["pink", "mint", "sky"][k % 3] if o == "prism" else "b_glow", 0.2, 1.0), at, out * 0.3 + Vector3.UP)
			"thunder": _bolt(root, _m(o, "b_glow", 0.3, 1.8), at, Vector3.DOWN + out * 0.4, out.cross(Vector3.UP), 2, 0.14)
			"shadowflame", "ghostwalk", "polar_night": _ray(root, 0.1, 0.45, _m(o, "b_glow", 0.4, 1.4), at, Vector3.UP + out * 0.2)
			"starweave", "silver_moon": _star(root, _m(o, "b_glow", 0.3, 0.9), at, 0.12)
			"toxic", "abyssal", "nightbloom", "blood_moon": U.sphere(root, 0.09, _m(o, "b_glow", 0.4, 1.2), at)
			"yule_knit": U.sphere(root, 0.11, _m(o, "a" if k % 2 == 0 else "b", 0.95, 0.1), at)
			"tidecaller": U.sphere(root, 0.12, _m(o, "a_light", 0.5, 0.15), at).scale = Vector3(1.0, 0.4, 1.0)
			"sunforged", "pacesetter": U.box(root, Vector3(0.08, 0.08, 0.3), _m(o, "b_glow", 0.3, 1.2), at).rotation.y = -ang


## v573 (art list of the 567 review) shaped parts: real meshes where squashed balls and boxes
## read as blobs, boards and cakes.
static var _shaped := {}

static func _mesh(root: Node3D, mesh: Mesh, mat: Material, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	root.add_child(mi)
	return mi


## Adds a triangle seen from both sides (the parts are thin shells).
static func _tri2(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	for v in [[a, n], [b, n], [c, n], [a, -n], [c, -n], [b, -n]]:
		st.set_normal(v[1]); st.add_vertex(v[0])


## A leaf, length 1 along +Z, pointed at both ends, folded up along its midrib and curling
## down towards the tip.
static func _leaf_mesh() -> Mesh:
	if _shaped.has("leaf"):
		return _shaped.leaf
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	var rib := []; var lft := []; var rgt := []
	for i in n + 1:
		var t := float(i) / n
		var w := 0.5 * pow(sin(PI * pow(t, 0.8)), 0.9)
		var y := -0.28 * t * t
		rib.append(Vector3(0, y, t)); lft.append(Vector3(-w, y + 0.22 * w, t)); rgt.append(Vector3(w, y + 0.22 * w, t))
	for i in n:
		_tri2(st, rib[i], lft[i], lft[i + 1]); _tri2(st, rib[i], lft[i + 1], rib[i + 1])
		_tri2(st, rib[i], rib[i + 1], rgt[i + 1]); _tri2(st, rib[i], rgt[i + 1], rgt[i])
	_shaped.leaf = st.commit()
	return _shaped.leaf


static func _leaf(root: Node3D, mat: Material, at: Vector3, dir: Vector3, side: float, length: float, width: float, face := Vector3.ZERO) -> void:
	var z := dir.normalized()
	var nd := face if face != Vector3.ZERO else Vector3(side * 0.6, 0.6, 0.55)   # (faces out, up and forward: seen from the front and from above)
	var x := nd.cross(z).normalized()
	var y := z.cross(x).normalized()
	_mesh(root, _leaf_mesh(), mat, Transform3D(Basis(x * width, y * width, z * length), at))


## A high collar: an arc round the back of the neck, wider at the top, its top edge in five
## soft points; `t0`..`t1` the band of it (0 the base, 1 the top), `grow` pushes it out.
static func _collar_mesh(t0: float, t1: float, grow := 1.0) -> Mesh:
	var key := "collar%.2f%.2f%.2f" % [t0, t1, grow]
	if _shaped.has(key):
		return _shaped[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 20; var nt := 4
	var pts := []
	for j in nt + 1:
		var row := []
		for i in na + 1:
			var a := -1.75 + 3.5 * i / na
			var tt := lerpf(t0, t1, float(j) / nt)
			var pk := pow(absf(cos(a * 5.0 / 3.5 * PI / 2.0)), 3.0)
			var r := (0.36 + 0.26 * tt) * grow
			var h := tt * (0.8 + 0.12 * pk * tt)
			row.append(Vector3(sin(a) * r, h, -cos(a) * r))
		pts.append(row)
	for j in nt:
		for i in na:
			_tri2(st, pts[j][i], pts[j + 1][i], pts[j + 1][i + 1]); _tri2(st, pts[j][i], pts[j + 1][i + 1], pts[j][i + 1])
	_shaped[key] = st.commit()
	return _shaped[key]


## A crescent moon, flat, facing +Z, about 0.2 across.
static func _crescent_mesh() -> Mesh:
	if _shaped.has("crescent"):
		return _shaped.crescent
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var prev_o := Vector3.ZERO; var prev_i := Vector3.ZERO
	for k in n + 1:
		var a := lerpf(0.55, TAU - 0.55, float(k) / n)
		var d := Vector3(cos(a), sin(a), 0)
		var ro := 0.1
		# the inner edge: the circle of radius 0.085 centred 0.045 to the right, along the same ray
		var cx := 0.045; var b := d.x * cx; var disc := b * b - (cx * cx - 0.085 * 0.085)
		var ri := clampf(b + sqrt(maxf(disc, 0.0)), 0.0, ro - 0.012)
		var po := d * ro; var pi := d * ri
		if k > 0:
			_tri2(st, prev_i, prev_o, po); _tri2(st, prev_i, po, pi)
		prev_o = po; prev_i = pi
	_shaped.crescent = st.commit()
	return _shaped.crescent
