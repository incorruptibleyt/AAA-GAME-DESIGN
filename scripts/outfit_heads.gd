class_name OutfitHeads
extends RefCounted
## Version 679 (12-critic review of 662, fix 4: "Midnight, Forest and Ivory are still the same
## knight in new colours"; "at card size the Rogue's Frostbite reads as a blue-white recolour
## of Classic"; "rebuild every recolour outfit with its own silhouette: new helmet, shoulders
## and cape built in code"): the Knight's helmet and the Rogue's hood were the one shape under
## every outfit, so a card showed the same head in new paint. Each outfit now changes the
## head's outline with a piece of its own, in its own colours: a wide brim, a mantle of scales
## or fur flaring to the shoulders, wings, tall ears, horns, a crescent, spikes out to the sides,
## fins, a spike (a star on Starweave's) or a ball on top, or a plume swept to one side. The Mastery outfits keep their
## crest on top (v668) and take a piece at the sides; no two outfits that looked alike take
## the same piece. (The Barbarian has a helm per outfit since v542; the Mage's hat brim hides
## the head, so his hat is dressed instead, OutfitShapes._hat.)

const ON := {"knight": "Knight_Helmet", "rogue": "Rogue_Head_Hooded"}

## The piece each outfit puts on the Knight's helmet and the Rogue's hood.
const PIECE := {
	# the Mastery outfits (their crest stays on top)
	"crimson": "brim", "forest": "mantle", "midnight": "brim", "ivory": "wings",
	"shadow": "ears", "royal": "mantle", "ember": "spikes", "frost": "spikes",
	"rose": "wings", "sea": "fins", "gold": "horns", "bone": "mantle",
	"diamond": "fins", "mythic": "plume", "legend": "wings",
	# the Crypt King's own (the Pass)
	"crypt": "horns",
	# the prize outfits (no crest: a piece on top is free)
	"bonecarved": "horns", "frostbite": "spikes", "magma": "horns", "ghostwalk": "plume",
	"thunder": "spike", "shadowflame": "ears", "starweave": "spike", "toxic": "plume",
	"prism": "fins", "abyssal": "fins", "blood_moon": "ears", "silver_moon": "crescent",
	"yule_knit": "ball", "polar_night": "mantle", "tidecaller": "fins", "sunforged": "spikes",
	"plaguebone": "brim", "nightbloom": "plume", "pacesetter": "wings", "crystal_sprint": "spikes",
}

## Each piece's colours per outfit where its own two don't suit: [main, trim].
const TONES := {
	"crimson": ["a", "gold"], "forest": ["leaf_light", "a"], "midnight": ["a_light", "silver"],
	"ivory": ["ermine", "gold"], "shadow": ["a_dark", "b"], "royal": ["ermine", "gold"],
	"ember": ["fire", "fire_hot"], "frost": ["glacier", "ice"], "rose": ["pink", "b"],
	"sea": ["b", "a"], "gold": ["gold", "b"], "bone": ["bone", "a_dark"], "diamond": ["ice", "diamond_deep"],
	"mythic": ["b", "a_light"], "legend": ["fire", "gold"], "crypt": ["black", "gold"],
	"bonecarved": ["bone", "b"], "frostbite": ["ice", "b"], "magma": ["coal", "fire"],
	"ghostwalk": ["ghost", "white_glow"], "thunder": ["cloud", "b"], "shadowflame": ["a", "b"],
	"starweave": ["gold", "b"], "toxic": ["b", "a_light"], "prism": ["b", "a_light"],
	"abyssal": ["a", "b"], "blood_moon": ["a_dark", "b"], "silver_moon": ["silver", "a"],
	"yule_knit": ["b", "a"], "polar_night": ["ermine", "a"], "tidecaller": ["b", "a"],
	"sunforged": ["fire_hot", "b"], "plaguebone": ["black", "b"], "nightbloom": ["lily", "a"],
	"pacesetter": ["b", "a_light"], "crystal_sprint": ["b", "a_light"],
}


static func _m(o: String, tone: String, rough := 0.55, glow := 0.18) -> Material:
	return OutfitShapes._m(o, tone, rough, glow)


## Puts outfit `key`'s head piece on hero `id`'s own helmet or hood (one put on before is
## taken off first). Nothing for a hero wearing another head look: the helmet is hidden then,
## and its pieces with it.
static func dress(skel: Skeleton3D, key: String, id: String) -> void:
	if not ON.has(id):
		return
	var own := skel.find_child(ON[id], true, false) as MeshInstance3D
	if own == null:
		return
	for n in own.get_children():
		if str(n.name).begins_with("OutfitHead"):
			own.remove_child(n)
			n.queue_free()
	if not PIECE.has(key) or own.mesh == null or not own.visible:
		return
	# The head's own frame, as the crests (v668): x across, y up from the top of the helmet
	# or hood, z to the front; a head 0.9 wide. `hu`: how far down the head goes.
	var box := own.mesh.get_aabb()
	var fit := box.size.x / 0.9
	var hu := box.size.y / fit
	var root := Node3D.new()
	root.name = "OutfitHead"
	root.scale = Vector3.ONE * fit
	root.position = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	own.add_child(root)
	var t: Array = TONES.get(key, ["a", "b"])
	var a := _m(key, str(t[0]))
	var b := _m(key, str(t[1]), 0.4, 0.4)
	var kind: String = PIECE[key]
	var rogue := id == "rogue"
	match kind:
		"brim": _brim(root, a, b, hu, key)
		"mantle": _mantle(root, a, b, hu, key)
		"wings": _wings(root, a, b, hu)
		"ears": _ears(root, a, b, hu)
		"horns": _horns(root, a, b, hu, key)
		"crescent": _crescent(root, a, b, hu)
		"spikes": _spikes(root, a, b, hu)
		"fins": _fins(root, a, b, hu)
		"spike": _spike(root, a, b, hu, key == "starweave")
		"ball": _ball(root, a, b, hu)
		"plume": _plume(root, a, b, hu)
	if rogue and kind in ["brim", "spike"]:
		root.position.y -= 0.1 * fit   # (the hood's point stands above the head)
	FeatHeads.bake(root, "outfit head %s %s" % [id, key])
	OutfitShapes._keep(root)


## A wide brim round the brow, turned down a little, a band of trim above it: a cavalier's
## hat on the Rogue, a kettle helm on the Knight. Plaguebone's is the plague doctor's: wider,
## its crown tall and flat.
static func _brim(root: Node3D, a: Material, b: Material, hu: float, o: String) -> void:
	var y := -0.3 * hu
	var wide := 0.86 if o == "plaguebone" else 0.76
	var brim := U.cone(root, wide, 0.1, a, Vector3(0, y - 0.05, 0), wide * 0.62)
	brim.scale = Vector3(1.0, 1.0, 0.95)
	U.cylinder(root, 0.49, 0.1, b, Vector3(0, y + 0.02, 0)).scale = Vector3(1.0, 1.0, 0.96)
	if o == "plaguebone":   # the tall flat crown
		U.cylinder(root, 0.44, 0.34, a, Vector3(0, y + 0.08, 0))
	elif o == "crimson":   # the brim cocked up at one side, pinned with gold
		var up := U.cone(root, 0.36, 0.08, a, Vector3.ZERO, 0.2)
		up.transform = Transform3D(Basis(Vector3.BACK, 1.15), Vector3(0.66, y + 0.16, 0.02))
		U.sphere(root, 0.07, b, Vector3(0.56, y + 0.08, 0.2))


## A mantle from below the ears flaring out over the shoulders round the sides and back, the
## face left open, so the head's outline becomes a bell: two tiers of rounded scales (leaves,
## bone, mail), or for Royal and Polar Night a thick ruff of fur.
static func _mantle(root: Node3D, a: Material, b: Material, hu: float, o: String) -> void:
	var y0 := -0.62 * hu
	if o == "royal" or o == "polar_night":
		for i in 13:
			var ang := lerpf(-2.3, 2.3, i / 12.0)
			var out := Vector3(sin(ang), 0, -cos(ang))
			var puff := U.sphere(root, 0.13, a, out * 0.5 + Vector3(0, y0 - 0.2, 0))
			puff.scale = Vector3(1.0, 0.75, 1.0)
			if o == "royal" and i % 2 == 1:
				U.sphere(root, 0.03, _m(o, "black"), out * 0.62 + Vector3(0, y0 - 0.18, 0))
		return
	for tier in 2:
		var n := 9 - tier
		for i in n:
			var ang := lerpf(-2.0, 2.0, (i + 0.5 * tier) / float(n - 1 + tier))
			var out := Vector3(sin(ang), 0, -cos(ang))
			var at := out * (0.56 + 0.16 * tier) + Vector3(0, y0 - 0.04 - 0.24 * tier, 0)
			var sc := U.sphere(root, 0.25, a if (i + tier) % 2 == 0 else b, Vector3.ZERO)
			sc.transform = Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, -0.75) * Basis.from_scale(Vector3(0.8, 1.35, 0.22)), at)


## A wing out of each side of the head: five long pointed feathers fanned up and out, each
## with a stripe of trim down it.
static func _wings(root: Node3D, a: Material, b: Material, hu: float) -> void:
	for sd in [-1.0, 1.0]:
		var base := Vector3(sd * 0.38, -0.34 * hu, -0.08)
		for k in 5:
			var ang := 0.15 + 0.3 * k   # from out-sideways to up
			var dir := Vector3(sd * cos(ang), sin(ang), -0.3)
			var ln := 0.78 - 0.08 * absf(k - 1.5)
			var f := OutfitShapes._ray(root, 0.12, ln, a, base, dir)
			f.scale = Vector3(1.0, 1.0, 0.35)
			var st := OutfitShapes._ray(root, 0.04, ln * 0.8, b, base + Vector3(0, 0, 0.03), dir)
			st.scale = Vector3(1.0, 1.0, 0.5)


## Two tall pointed ears standing up and out, their insides in trim.
static func _ears(root: Node3D, a: Material, b: Material, hu: float) -> void:
	for sd in [-1.0, 1.0]:
		var base := Vector3(sd * 0.3, -0.16 * hu, -0.06)
		var dir := Vector3(sd * 0.55, 1.0, -0.15)
		var e := OutfitShapes._ray(root, 0.13, 0.5, a, base, dir)
		e.scale = Vector3(1.0, 1.0, 0.45)
		var inner := OutfitShapes._ray(root, 0.075, 0.36, b, base + Vector3(0, 0, 0.04), dir)
		inner.scale = Vector3(1.0, 1.0, 0.4)


## Horns from the temples, out to the sides and curling up, thinning to a tip in trim.
static func _horns(root: Node3D, a: Material, b: Material, hu: float, o: String) -> void:
	var up := 1.0 if o != "bonecarved" else 0.6   # (Bonecarved's sweep wider, a ram's)
	for sd in [-1.0, 1.0]:
		var p := Vector3(sd * 0.4, -0.3 * hu, 0.0)
		var n := 6
		for i in n:
			var f := float(i) / n
			var d := Vector3(sd * (1.0 - f * 0.9), (0.25 + 1.3 * f) * up, -0.15).normalized()
			var ln := 0.11
			var r := lerpf(0.11, 0.035, f)
			OutfitShapes._ray(root, r, ln + 0.02, a if i < n - 1 else b, p, d, r * 0.8)
			p += d * ln


## A crescent moon's two horns rising from the sides of the head, thin and curving in over it.
static func _crescent(root: Node3D, a: Material, b: Material, hu: float) -> void:
	for sd in [-1.0, 1.0]:
		var p := Vector3(sd * 0.42, -0.5 * hu, -0.04)
		var n := 8
		for i in n:
			var f := float(i) / n
			var ang := lerpf(0.2, 2.3, f)   # out, up, then in over the head
			var d := Vector3(sd * cos(ang), sin(ang), -0.05).normalized()
			var r := 0.1 * sin(PI * (0.25 + 0.75 * f)) + 0.03
			OutfitShapes._ray(root, r, 0.12, a if i < n - 1 else b, p, d, r * 0.85)
			p += d * 0.1


## Three spikes (flames, ice, crystal, rays) out of each side, the middle one longest.
static func _spikes(root: Node3D, a: Material, b: Material, hu: float) -> void:
	for sd in [-1.0, 1.0]:
		for k in 3:
			var ang := -0.15 + 0.45 * k
			var dir := Vector3(sd * cos(ang), sin(ang), -0.12)
			var ln := 0.56 if k == 1 else 0.4
			OutfitShapes._ray(root, 0.1, ln, a, Vector3(sd * 0.4, -0.42 * hu + 0.1 * k, -0.02), dir)
			OutfitShapes._ray(root, 0.04, ln * 0.55, b, Vector3(sd * 0.4, -0.42 * hu + 0.1 * k, 0.03), dir)


## A fin out of each side of the head: four long spines fanned up and back, a webbing between
## them.
static func _fins(root: Node3D, a: Material, b: Material, hu: float) -> void:
	for sd in [-1.0, 1.0]:
		var base := Vector3(sd * 0.4, -0.45 * hu, -0.1)
		for k in 4:
			var ang := 0.35 + 0.3 * k
			var dir := Vector3(sd * cos(ang), sin(ang), -0.35)
			var sp := OutfitShapes._ray(root, 0.06, 0.62 - 0.05 * k, b, base, dir)
			sp.scale = Vector3(1.0, 1.0, 0.6)
			if k < 3:   # the web to the next spine
				var mid := (ang + 0.15)
				var w := OutfitShapes._ray(root, 0.16, 0.46, a, base, Vector3(sd * cos(mid), sin(mid), -0.35))
				w.scale = Vector3(1.0, 1.0, 0.2)


## A tall spike on a ball on top, with a ring of trim under it.
static func _spike(root: Node3D, a: Material, b: Material, hu: float, star := false) -> void:
	U.cylinder(root, 0.13, 0.06, b, Vector3(0, -0.06, 0))
	U.sphere(root, 0.09, a, Vector3(0, 0.03, 0))
	OutfitShapes._ray(root, 0.06, 0.48, b, Vector3(0, 0.06, 0), Vector3(0, 1, -0.05))
	for sd in [-1.0, 1.0]:   # and two short ones aslant
		OutfitShapes._ray(root, 0.045, 0.24, a, Vector3(sd * 0.1, 0.0, 0), Vector3(sd * 0.7, 1, 0))
	if star:   # (Starweave's: a five-point star at the tip)
		for k in 5:
			var ang := TAU * k / 5.0
			var arm := OutfitShapes._ray(root, 0.07, 0.2, a, Vector3(0, 0.56, 0), Vector3(sin(ang), cos(ang), 0))
			arm.scale = Vector3(1.0, 1.0, 0.4)


## A big knitted ball on top and long ear flaps down each side, tasselled.
static func _ball(root: Node3D, a: Material, b: Material, hu: float) -> void:
	U.sphere(root, 0.28, a, Vector3(0, 0.04, 0))
	for sd in [-1.0, 1.0]:
		var flap := U.box(root, Vector3(0.14, 0.6, 0.32), b, Vector3(sd * 0.5, -0.7 * hu, -0.02))
		flap.rotation.z = sd * 0.18
		U.sphere(root, 0.13, a, Vector3(sd * 0.56, -0.7 * hu - 0.38, -0.02))


## A big plume swept from one temple up and over to the side and back.
static func _plume(root: Node3D, a: Material, b: Material, hu: float) -> void:
	U.sphere(root, 0.08, b, Vector3(0.4, -0.22 * hu, 0.05))
	for k in 7:
		var f := k / 6.0
		var at := Vector3(0.46 + 0.42 * f, -0.18 * hu + 0.4 * sin(f * 2.4), 0.02 - 0.3 * f)
		var pl := U.sphere(root, 0.19 - 0.014 * k, a if k % 2 == 0 else b, at)
		pl.scale = Vector3(0.6, 1.5, 0.75)
		pl.rotation = Vector3(-0.3 * f, 0, -0.5 - 0.8 * f)
