class_name HeroSculpt
extends RefCounted
## Fix 4 of the 12-critic review of Version 686 (the heroes were the last KayKit plastic in a
## sculpted world; Jesse: "Make sure the heroes are amazing ... they're the character itself
## and people have to pick one"): each hero's body, bare head and own hat sculpted from new
## design art (image-to-3D), then rigged in Blender onto the KayKit hero skeleton
## (tools/blender/rig_hero.py, hat_fit.py; configs in tools/blender/heroes/).
##
## The sculpt's meshes go into the KayKit model's own parts of the same names (<Hero>_Body,
## <Hero>_Head, the hat), so every look still finds them: outfits dye them, head looks hide
## the hat, other heroes borrow it, Mastery tops and crowns hang on it. The KayKit arms and
## legs are hidden (the sculpt's body has its own); capes and weapons stay KayKit.
## Art.get_model hands out the dressed model, so every screen shows the sculpt.
## Starting the game with `kaykitheroes` shows the old heroes, for side-by-side pictures.

const DIR := "res://art/original/heroes/hero_%s.glb"
const ID := {"Knight": "knight", "Barbarian": "barbarian", "Mage": "mage", "Rogue_Hooded": "rogue", "Warden": "warden"}
## The sculpt parts, by the KayKit part they go into.
const PARTS := {
	"knight": ["Knight_Body", "Knight_Head", "Knight_Helmet"],
	"barbarian": ["Barbarian_Body", "Barbarian_Head", "Barbarian_Hat"],
	"mage": ["Mage_Body", "Mage_Head", "Mage_Hat"],
	"rogue": ["Rogue_Body", "Rogue_Head_Hooded"],
	"warden": ["Warden_Body", "Warden_Head_Hooded"],
}
const HIDE := ["ArmLeft", "ArmRight", "LegLeft", "LegRight"]
## Dec 10 (Jesse's recording of the Heroes screen: "Helmet needs resized"): Sir Bram's
## sculpted helmet came out as wide as his shoulders and, from the side, a deep bucket far
## past his head. It is drawn smaller everywhere (borrowed helms too): [width, height and
## depth], shrunk about a point HAT_PIVOT [down, back] of its middle (in its own size), so
## the back of the shell stays round the back of his head and the rim stays on his brow.
## (Shrunk about its middle, his hair came through the back and sides of the shell.)
const HAT_SCALE := {"Knight_Helmet": Vector2(0.93, 0.86)}
const HAT_PIVOT := Vector2(0.15, 0.38)
## Fix 2 part c of the 12-critic review of Version 708 ("the heroes' weapons are still KayKit
## plastic in sculpted hands"): each hero's own weapon sculpted from new design art (Sir
## Bram's winged sword, Bjorn's bearded axe with its bone charm, Quill's green orb staff,
## Wren's crossbow), fitted in Blender into the KayKit weapon's own space
## (tools/blender/weapon_fit.py, configs in tools/blender/weapons/), so the hand slot, the
## run size (HeroStyle.WEAPON_SIZE_RUN), the weapon material and the forged weapons that
## replace it all still work. The twin looks hold the same weapon in the other hand.
const WEAPON_DIR := "res://art/original/heroes/weapon_%s.glb"
const WEAPONS := {
	"knight": {"1H_Sword": "1H_Sword", "1H_Sword_Offhand": "1H_Sword"},
	"barbarian": {"1H_Axe": "1H_Axe", "1H_Axe_Offhand": "1H_Axe"},
	"mage": {"2H_Staff": "2H_Staff"},
	"rogue": {"1H_Crossbow": "1H_Crossbow"},
}
## KayKit parts that go too (Bjorn's flat brown cape stood off his sculpted fur like a board).
const HIDE_PARTS := {"barbarian": ["Barbarian_Cape"]}

## Outfit dye channels on the sculpts' own paint (the HeroStyle.CHANNELS format: hue, hue
## half-width, lowest and highest saturation, the saturation and brightness the outfit
## colour is matched to, the lowest brightness), by the sculpt texture's part. Measured from
## the sculpt textures (medians of each region). A null channel is never dyed.
const CHANNELS := {
	# Sir Bram: the crimson tabard (and plume) take the outfit's cloth, the steel its armour.
	"Knight_Body": {"a": [0.975, 0.035, 0.45, 1.1, 0.78, 0.31], "b": [0.0, 1.0, 0.0, 0.22, 0.12, 0.49, 0.36]},
	"Knight_Helmet": {"a": [0.975, 0.035, 0.45, 1.1, 0.85, 0.45], "b": [0.0, 1.0, 0.0, 0.22, 0.1, 0.51, 0.36]},
	# Bjorn: the blue tunic takes the cloth, the cream fur trim the trim colour.
	"Barbarian_Body": {"a": [0.565, 0.045, 0.2, 1.1, 0.31, 0.33], "b": [0.0, 1.0, 0.0, 0.16, 0.11, 0.68, 0.6]},
	# (his bear pelt takes the cloth colour; its horns stay horn)
	"Barbarian_Hat": {"a": [0.06, 0.04, 0.3, 0.85, 0.5, 0.25], "b": null},
	# Wren: the violet robe and hat take the cloth, the magenta trim and band the trim.
	"Mage_Body": {"a": [0.72, 0.05, 0.25, 1.1, 0.63, 0.25], "b": [0.9, 0.06, 0.4, 1.1, 0.64, 0.36]},
	"Mage_Hat": {"a": [0.72, 0.05, 0.25, 1.1, 0.54, 0.34], "b": [0.9, 0.06, 0.4, 1.1, 0.61, 0.46]},
	# Quill: the blue hood, cape and tunic take the cloth, the brown leather the leather.
	"Rogue_Body": {"a": [0.61, 0.05, 0.35, 1.1, 0.68, 0.36], "b": [0.07, 0.035, 0.45, 0.8, 0.59, 0.32]},
	# Hollis (v729): the teal coat takes the cloth, the gold sash the trim (skin, a redder
	# orange under 0.06, is left alone).
	"Warden_Body": {"a": [0.545, 0.035, 0.45, 1.1, 0.78, 0.31], "b": [0.085, 0.025, 0.42, 1.1, 0.52, 0.46]},
}
## Where a crown sits on the sculpt's head, in the head bone's space (HeroStyle.HEAD_TOP):
## the KayKit value scaled by the sculpt's head top over the KayKit one (measured in Godot:
## Knight 0.775, Barbarian 0.735, Mage 1.027, Rogue 0.898).
const HEAD_TOP := {"knight": 0.667, "barbarian": 0.544, "mage": 0.739, "rogue": 0.665, "warden": 0.665}
## How wide the sculpt's head is next to the KayKit head (hair in), for looks made to fit
## the old head: a crown on the bare head shrinks by this much.
const HEAD_FIT := {"knight": 0.9, "barbarian": 0.82, "mage": 1.0, "rogue": 0.96, "warden": 0.96}

## Dec 9 2026 (Jesse: "terrible outfits ... both how they fit and are designed"; "weave with
## 4 looks/outfits each"): four outfits per hero are whole sculpts of their own (Nano Banana
## design sheets -> Rodin -> rig_hero.py on the same skeleton). Wearing one swaps the body
## part's mesh and skin for the outfit's (the Rogue's hooded head too: the hood is the
## outfit's); the hero's own head, hair and hat stay. Files outfit_<hero>_<file key>.glb.
const OUTFIT_DIR := "res://art/original/heroes/outfit_%s_%s.glb"
# (Dec 9 pm: Quill's Legend Garb has a sculpt of its own, "Sunfire" ivory and gold; the other
# heroes have no outfit_<id>_legend file, so has_outfit() keeps theirs a dye. Dec 20: Legend
# Garb sculpted for all five, and Silver Moon and Sunforged for all five: 13 new sculpts.)
const OUTFIT_FILES := {"crypt": "crypt", "tidecaller": "tide", "legend": "legend", "sunforged": "sunforged"}
## Dec 23 2026 (Jesse: "Cosmetics need to be way better, especially for events"): Lantern Night's
## outfits are whole costumes too, one sculpt for all five heroes: they share the KayKit skeleton,
## so one body (made in code, tools/blender/code_sculpt/lantern/) hangs on every one of them. The
## costume's own pieces (heads, backs) go on in LanternLooks. key -> [file, the part in it].
const OUTFIT_SHARED := {"lion_dance": ["lion", "LBody"], "jade_dragon": ["jade", "JBody"],
	"toxic": ["toxic", "TBody"], "prism": ["prism", "PBody"], "abyssal": ["abyss", "ABody"],   # (and the Bone Drop's three,
	"plaguebone": ["plague", "KBody"], "nightbloom": ["bloom", "NBody"],   # the Bazaar's two,
	"bonecarved": ["bonek", "BBody"], "frostbite": ["frost", "FBody"], "magma": ["cinder", "CBody"],
	"ghostwalk": ["ghost", "GBody"], "thunder": ["storm", "SBody"], "shadowflame": ["shade", "DBody"],
	"starweave": ["star", "WBody"], "pacesetter": ["pace", "RBody"], "crystal_sprint": ["sprint", "VBody"],   # the Feats' seven and the Race Road's two,
	"blood_moon": ["bat", "MBody"], "silver_moon": ["wolf", "YBody"], "yule_knit": ["yule", "UBody"], "polar_night": ["polar", "OBody"],   # and the Blood Moon's and Frostfall's two each;
	"feast_lord": ["lord", "EBody"], "hunt_master": ["hunter", "QBody"]}   # and the Bone Feast's and Hunter's Week's own)
const SHARED_FILE := "res://art/original/lantern/%s_body.glb"
## KayKit parts an outfit sculpt goes without (Dec 16: the Yule Knit Mage is a knit coat with
## no cape; her KayKit cape took the frost-white trim and from the run camera her back read
## as a white board).
const OUTFIT_HIDE := {"mage": {"sunforged": ["Mage_Cape"]}}   # (Dec 20: the moon collar and the sun robe go without the cape too)
const OUTFIT_PARTS := {
	"knight": ["Knight_Body"], "barbarian": ["Barbarian_Body"], "mage": ["Mage_Body"],
	"rogue": ["Rogue_Body", "Rogue_Head_Hooded"], "warden": ["Warden_Body"],
}
## Hard-pass fix 1c: the outfit sculpts' meshes and skins (path -> {part: [mesh, skin]}), the
## last OUTFITS_KEPT worn only. Each whole sculpt scene used to be kept, never freed, never in
## the tree: the warm-up dresses every look, so up to 24 of them (a skinned 18-34k triangle
## body and its texture each) stayed in memory all session.
static var _outfit_src := {}
const OUTFITS_KEPT := 2


## Whether hero `id` has its own sculpt of outfit `key` ("polar_night").
static func has_outfit(id: String, key: String) -> bool:
	return on(id) and (OUTFIT_SHARED.has(key) or OUTFIT_FILES.has(key) and ResourceLoader.exists(OUTFIT_DIR % [id, OUTFIT_FILES[key]]))


## Puts outfit `key`'s sculpt on the hero under `skel`, or the hero's own body back when it
## has none. Returns the parts now wearing an outfit sculpt (they take no dye).
static func wear(skel: Node, id: String, key: String) -> Array:
	var worn := []
	if not OUTFIT_PARTS.has(id) or skel == null:
		return worn
	var src := {}
	if has_outfit(id, key):
		var shared: Array = OUTFIT_SHARED.get(key, []).duplicate()
		# Fix 5 of the Jan 1 2027 review: the Lion Dance and the Jade Dragon are cut for each
		# hero (lion_knight_body.glb ...: tools/blender/code_sculpt/lantern/hero_dress.py), each
		# with one big piece of its own; the shared body stays for any hero without one.
		if not shared.is_empty() and ResourceLoader.exists(SHARED_FILE % (str(shared[0]) + "_" + id)):
			shared[0] = str(shared[0]) + "_" + id
		var path: String = SHARED_FILE % shared[0] if not shared.is_empty() else OUTFIT_DIR % [id, OUTFIT_FILES[key]]
		if _outfit_src.has(path):
			src = _outfit_src[path]
			_outfit_src.erase(path)   # (to the back: the newest worn)
		else:
			var inst := (load(path) as PackedScene).instantiate()
			if not shared.is_empty():
				var f := inst.find_child(str(shared[1]), true, false) as MeshInstance3D
				if f and f.mesh:
					f.mesh.surface_set_material(0, LanternDress.sheet(false, str(shared[0])))
					src["*"] = [f.mesh, f.skin]
			else:
				for part: String in OUTFIT_PARTS[id]:
					var f := inst.find_child(part, true, false) as MeshInstance3D
					if f and f.mesh:
						src[part] = [f.mesh, f.skin]
			inst.free()
		_outfit_src[path] = src
		while _outfit_src.size() > OUTFITS_KEPT:
			_outfit_src.erase(_outfit_src.keys()[0])
	for part: String in OUTFIT_PARTS[id]:
		var dst := skel.find_child(part, true, false) as MeshInstance3D
		if dst == null:
			continue
		if not dst.has_meta("base_mesh"):
			dst.set_meta("base_mesh", dst.mesh)
			dst.set_meta("base_skin", dst.skin)
		var from: Array = src.get(part, src.get("*", []) if part == OUTFIT_PARTS[id][0] else [])
		if not from.is_empty():
			dst.mesh = from[0]
			if from[1]:
				dst.skin = from[1]
			worn.append(part)
		else:
			dst.mesh = dst.get_meta("base_mesh")
			dst.skin = dst.get_meta("base_skin")
	var hide: Array = OUTFIT_HIDE.get(id, {}).get(key, []) if not worn.is_empty() else []
	var capes := [str(HeroStyle.PREFIX[id]) + "Cape"]   # (a whole costume has a back of its own)
	if OUTFIT_SHARED.has(key) and not worn.is_empty():
		hide = capes
	for part: String in OUTFIT_HIDE.get(id, {}).values().reduce(func(acc: Array, l: Array) -> Array: return acc + l, capes):
		var n := skel.find_child(part, true, false) as Node3D
		if n == null:
			continue
		if part in hide and n.visible:
			n.visible = false
			n.set_meta("outfit_hid", true)
		elif not part in hide and n.has_meta("outfit_hid"):
			n.visible = true
			n.remove_meta("outfit_hid")
	return worn


static var _packed := {}
static var _tex := {}   # sculpt colour texture -> the part it paints ("Knight_Body", ...)
static var _arms_tex := {}   # the sculpted weapons' colour textures (LookFx.weapon "painted")


## Whether hero `id` ("knight") wears its sculpt.
static func on(id: String) -> bool:
	return PARTS.has(id) and ResourceLoader.exists(DIR % id) and not "kaykitheroes" in OS.get_cmdline_user_args()


## The KayKit hero file `key` dressed in its sculpt (the file itself for anything else).
static func dressed(key: String, scene: PackedScene) -> PackedScene:
	var id: String = ID.get(key, "")
	if scene == null or id == "" or not on(id):
		return scene
	if _packed.has(key):
		return _packed[key]
	var root := scene.instantiate() as Node3D
	# The size the KayKit hero is fitted by (Art.fit_height): the sculpt's head is smaller
	# than the KayKit one, and the hero must keep his size and his skeleton's.
	root.set_meta("fit_box", Art._bounds(root, Transform3D.IDENTITY))
	var src := (load(DIR % id) as PackedScene).instantiate()
	for part: String in PARTS[id]:
		var dst := root.find_child(part, true, false) as MeshInstance3D
		var from := src.find_child(part, true, false) as MeshInstance3D
		if dst == null or from == null or from.mesh == null:
			push_warning("HeroSculpt: %s has no %s" % [key, part])
			continue
		dst.mesh = from.mesh
		if from.skin:
			dst.skin = from.skin
		else:
			dst.transform = from.transform   # (a hat: its place on the head bone)
			if HAT_SCALE.has(part):
				var hs: Vector2 = HAT_SCALE[part]
				var bx := dst.transform * from.mesh.get_aabb()
				var piv := bx.get_center() - Vector3(0, bx.size.y * HAT_PIVOT.x, bx.size.z * HAT_PIVOT.y)
				var sc := Basis.from_scale(Vector3(hs.x, hs.y, hs.y))
				dst.transform = Transform3D(sc, piv - sc * piv) * dst.transform
		var m := from.mesh.surface_get_material(0) as BaseMaterial3D
		if m and m.albedo_texture and not _tex.has(m.albedo_texture):
			_tex[m.albedo_texture] = part
	src.free()
	# (the sculpted weapon goes into the KayKit weapon part, which keeps its place on the hand)
	if ResourceLoader.exists(WEAPON_DIR % id):
		var arms := (load(WEAPON_DIR % id) as PackedScene).instantiate()
		for part: String in WEAPONS.get(id, {}):
			var dst := root.find_child(part, true, false) as MeshInstance3D
			var from := arms.find_child(str(WEAPONS[id][part]), true, false) as MeshInstance3D
			if dst and from and from.mesh:
				dst.mesh = from.mesh
				var wm := from.mesh.surface_get_material(0) as BaseMaterial3D
				if wm and wm.albedo_texture:
					_arms_tex[wm.albedo_texture] = true
		arms.free()
	var pre: String = HeroStyle.PREFIX[id]
	for part: String in HIDE.map(func(l: String) -> String: return pre + l) + HIDE_PARTS.get(id, []):
		var n := root.find_child(part, true, false) as Node3D
		if n:
			n.visible = false
	# (v709: the outfit shapes fit themselves to a sculpt's head and chest, OutfitShapes.sculpt_of)
	var skel := Art._find_skeleton(root)
	if skel:
		skel.set_meta("sculpt", id)
	var out := PackedScene.new()
	if out.pack(root) != OK:
		root.free()
		return scene
	root.free()
	_packed[key] = out
	return out


## Version 729: the Chain Warden has no KayKit file of his own. He is built on the Rogue's
## (same skeleton and animations) with every Rogue_ part renamed Warden_, so his looks and
## sculpt find their own parts, and the Rogue's never change with his.
static var _warden: PackedScene

static func as_warden(scene: PackedScene) -> PackedScene:
	if _warden:
		return _warden
	var root := scene.instantiate()
	for n: Node in root.find_children("Rogue_*", "", true, false):
		n.name = "Warden_" + str(n.name).trim_prefix("Rogue_")
	var out := PackedScene.new()
	if out.pack(root) != OK:
		root.free()
		return scene
	root.free()
	_warden = out
	return out


## The dye channels for a material painted with `tex` (empty: not a sculpt's).
static func channels(tex: Texture2D) -> Dictionary:
	if tex == null or not _tex.has(tex):
		return {}
	return CHANNELS.get(_tex[tex], {"a": null, "b": null})


## Whether `tex` is a sculpted hero's own paint.
static func is_sculpt(tex: Variant) -> bool:
	return tex is Texture2D and _tex.has(tex)


## Whether `tex` is a sculpted weapon's own paint.
static func is_arms(tex: Variant) -> bool:
	return tex is Texture2D and _arms_tex.has(tex)


static func head_top(id: String) -> float:
	return float(HEAD_TOP.get(id, 0.74))


static func head_fit(id: String) -> float:
	return float(HEAD_FIT.get(id, 1.0)) if on(id) else 1.0
