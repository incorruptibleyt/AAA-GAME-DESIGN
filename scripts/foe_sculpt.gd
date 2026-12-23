class_name FoeSculpt
extends RefCounted
## Art overhaul (Dec 2026): a foe's whole body as one sculpted model (image-to-3D, then rigged
## in Blender onto the same KayKit skeleton: tools/blender/rig_foe.py). The sculpt is skinned
## to the KayKit bone names, so the KayKit animations move it; the KayKit body is hidden.
## Starting the game with `kaykitfoes` shows the old bodies, for side-by-side pictures.

const DIR := "res://art/original/foes/%s.glb"
## How much bigger a sculpt is drawn than its KayKit skeleton, so it keeps the size the old
## body had with its bone scales and code-built robes (checked side by side in a fight).
const SIZE := {"lich": 1.35, "tidecaller": 1.4, "sporemother": 1.4, "sand_pharaoh": 1.1, "archivist": 1.1, "blood_queen": 1.5, "krampus": 1.63, "cinder_colossus": 1.85, "star_eater": 1.4, "skeleton_warrior": 1.35, "skeleton_mage": 1.15, "skeleton_minion": 1.1, "cinder_skeleton": 1.2, "skeleton_archer": 1.12,
	"shackled_dead": 1.25, "tomb_shambler": 1.25, "boiler_walker": 1.25, "void_wisp": 1.25}
## Critic review of the sculpts (Dec 1): a few were washed out by the rim light or blown out by
## their glow, so both are softer by default, with a few foes set on their own.
const RIM := {"lich": 0.1, "forgemaster": 0.15, "rootbinder": 0.12}
const GLOW := {"forgemaster": 0.9, "blood_queen": 1.0, "archivist": 1.0, "elite_burst": 2.0, "elite_fury": 2.6, "elite_mender": 2.4, "elite_split": 1.8, "elite_ward": 2.0,   # (v578: elites' own parts glow)
	# Weave plan (Dec 11): calmer, the Clockwork Skeleton's brass blew out yellow and the Void
	# Walker read as a white blob.
	"clockwork_skeleton": 0.55, "void_walker": 0.6}
## Matte sculpts: no shine (the Rootbinder's flat leaves caught the top light and went white).
const MATTE := ["rootbinder"]
## Version 672 (12-critic review of 662, fix 1: "a white Warded about twice the hero's size is
## the brightest thing on screen"; "every enemy and elite darker than the hero"): sculpts whose
## pale colours outshine the hero are painted darker (their glowing parts keep their glow).
const SHADE := {"elite_ward": 0.52,
	# (Weave plan, Dec 11: the Clockwork Skeleton's brass blew out yellow, the Void Walker's
	# pale body read as a white blob from the run camera.)
	"clockwork_skeleton": 0.72, "void_walker": 0.7}
## A sculpt's own bone scales (BodyShape), e.g. sturdier legs under a huge iron chest.
const SHAPE := {"forgemaster": {"scale": {"upperleg.l": Vector3(1.35, 1.0, 1.35), "upperleg.r": Vector3(1.35, 1.0, 1.35),
		# (Boss remake, Dec 16: from the run camera the new sculpt's welding mask sank into the
		# clock gear on its back; a bigger head keeps the glowing visor and jaw in front of it.)
		"head": Vector3.ONE * 1.25}},
	# Version 586 (582 review, art ask 6): from the run camera the Pharaoh showed only its
	# headcloth and the Tyrant's skull sank among its spikes; both heads are bigger now
	# (and turn further up to the camera, in their own scripts: FACE_TURN).
	"sand_pharaoh": {"scale": {"head": HEAD_PHARAOH}},
	"crystal_tyrant": {"scale": {"head": HEAD_TYRANT}}}
const HEAD_PHARAOH := 1.3
const HEAD_TYRANT := 1.35
## Code-built extras a sculpt keeps (character_visual.gd drops the rest). (Weave plan wave 3,
## Dec 11: the Cinder Skeleton's new sculpt has its own flaming shoulders: its code embers went.)
const KEEP := {"moon_howler": ["weapon"], "tidecaller": ["weapon"], "skeleton_minion": ["weapon"], "skeleton_warrior": ["weapon"], "skeleton_archer": ["weapon"], "skeleton_mage": ["weapon"],
	"shackled_dead": ["weapon"], "tomb_shambler": ["weapon"], "boiler_walker": ["weapon"], "void_wisp": ["weapon"]}


## Version 708 (fix 5 of the 12-critic review of 686, "one outline per floor that reads at play
## distance": "floor 1 still uses the plain skeletons: a red hood and a grey helmet hide their
## faces"; "the floor 5 mummies melt into one beige heap"; "floor 9's clank skeleton is the
## standard skeleton painted brass"; "floor 10's is a plain pale skeleton"): the warriors and
## minions of four places rise in a body of the place, sculpted for it, bare-skulled so the face
## shows from above: the Shackled Dead in the Bone Crypt (iron collar, shackles and chains), the
## Tomb Shamblers in the Sandfall Tomb (hunched and wide, wound in dark linen, a turquoise and
## gold collar), the Boiler Walkers in the Clockwork Foundry (a copper boiler and smokestack on
## the back, pistons on the limbs) and the Void Wisps in the Starfall Abyss (no legs: a tail of
## starry smoke). The archers, mages and bombers keep their kinds' bodies, so a shot or a
## spell is still read by its body.
const FLOOR_BODY := {"bone": "shackled_dead", "sand": "tomb_shambler", "foundry": "boiler_walker", "abyss": "void_wisp"}
const FLOOR_BODY_KINDS := ["skeleton_warrior", "skeleton_minion"]


## The place's own body for a common skeleton of kind `kind` (its script's name), or "".
static func floor_body(kind: String) -> String:
	if kind not in FLOOR_BODY_KINDS or Game.event != "" or Floors.lobby:
		return ""
	var id: String = FLOOR_BODY.get(str(Floors.current().get("props", "")), "")
	return id if has(id) else ""


## v533: the sculpts first made on the KayKit bodies (the 11 bosses, Version 521-522).
## From Version 525 on, Art found art/original/foes/skeleton_warrior.glb (and the Mage's and
## Minion's) under the KayKit names, so the later sculpts were set up and checked standing on
## those three sculpts' skeletons, while the bosses built on the KayKit Warrior (the Skeleton
## King, Star Eater, Forgemaster...) crumpled into a heap. Art no longer looks in the sculpt
## folders; base() gives the later sculpts the body they were made on.
const ON_KAYKIT := ["lich", "tidecaller", "sporemother", "sand_pharaoh", "crystal_tyrant", "archivist", "forgemaster", "krampus", "blood_queen", "cinder_colossus", "star_eater"]
static var _bases := {}


## The body a sculpted foe `id` stands on, when it is not the KayKit file `key` (null then).
static func base(id: String, key: String) -> PackedScene:
	if not has(id) or id in ON_KAYKIT:
		return null
	var p := path(key.to_lower())
	if not ResourceLoader.exists(p):
		return null
	if not _bases.has(p):
		var sc := load(p) as PackedScene
		if sc:
			Art._share_textures(sc)
		_bases[p] = sc
	return _bases[p]


static func path(id: String) -> String:
	return DIR % id


static func has(id: String) -> bool:
	return id != "" and ResourceLoader.exists(path(id)) and not "kaykitfoes" in OS.get_cmdline_user_args()


## Puts the sculpt `id` on the skeleton in `model`; false if there is none.
static func dress(model: Node, id: String) -> bool:
	if not has(id):
		return false
	var skel := Art._find_skeleton(model)
	if skel == null or not dress_skel(skel, path(id)):
		return false
	skel.scale *= float(SIZE.get(id, 1.0))
	BossBodies.sculpt_extras(skel, id)
	return true


## Hard-pass fix 1c (50 critics on build 798; the Nokia G310's crashes and a run's graphics
## memory climbing with play time): every skeleton of a kind wears the same polished materials
## (each one had its own copy, and the bone-age and place-tint caches keyed on that copy held
## every copy, and every texture, of every floor ever visited) and the kind's file is read
## once a floor, not once a skeleton. All of it is let go when the floor changes (forget()).
## At the title and during the warm-up nothing is kept (the warm-up builds every kind).
static var _kit := {}   # sculpt file -> {"scene": PackedScene, "mats": {surface: material}}
static var _kit_floor := -1

static func _kit_for(res: String) -> Dictionary:
	if Floors.lobby or Game.state == Game.State.TITLE or Warmup.busy:
		return {"scene": load(res) as PackedScene, "mats": {}}
	if Game.floor_num != _kit_floor:
		forget()
		_kit_floor = Game.floor_num
	if not _kit.has(res):
		_kit[res] = {"scene": load(res) as PackedScene, "mats": {}}
	return _kit[res]


## Lets go of the kept kinds and the bone-age, place-tint, edge and see-through copies made
## from them.
static func forget() -> void:
	_kit.clear()
	_kit_floor = -1
	CrowdVariety.forget()
	PlaceDress.forget()
	if not Floors.lantern():
		LanternDress.forget()
	CharacterVisual.forget_foe_mats()
	RoomBatch.forget()   # (round-6 fix 5: the shared room materials hold the place's pictures)


static func dress_skel(skel: Skeleton3D, res: String) -> bool:
	var kit := _kit_for(res)
	var sc: PackedScene = kit.scene
	if sc == null:
		return false
	var root: Node = sc.instantiate()
	var mi := _first_mesh(root)
	if mi == null:
		root.free()
		return false
	# Every KayKit mesh goes, also the ones hung on bones (the Rogue's red hood showed through
	# the Tidecaller's sculpted one once its sea-green overlay was gone).
	for c in skel.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).visible = false
	mi.get_parent().remove_child(mi)
	root.free()
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mats: Dictionary = kit.mats
	for i in mi.mesh.get_surface_count():
		if mats.has(i):
			mi.set_surface_override_material(i, mats[i])
			continue
		var m := mi.mesh.surface_get_material(i)
		if m is StandardMaterial3D:
			var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
			mats[i] = sm
			sm.metallic = minf(sm.metallic, 0.2)   # no reflections in this renderer: full metal reads black
			polish(sm, res.get_basename() + "_glow.webp", res.get_file().get_basename())
			var k := float(SHADE.get(res.get_file().get_basename(), 1.0))
			if k < 1.0:
				sm.albedo_color = Color(sm.albedo_color.r * k, sm.albedo_color.g * k, sm.albedo_color.b * k, sm.albedo_color.a)
				sm.rim = minf(sm.rim, 0.12)
				# (and no glassy white sheen: the painted gloss map and the specular kept the
				# armour's highlights white even with the paint darker)
				sm.roughness_texture = null
				sm.roughness = 0.9
				sm.metallic_specular = 0.15
			mi.set_surface_override_material(i, sm)
	return true


## The polish pass (Jesse, Dec 1: "a little visual improvements, just so it looks better"):
## a soft rim of light round the edges, so the sculpt stands off the floor like the painted
## heroes, and its eyes, gems and spots glowing (the glow map tools/blender/polish_tex.py
## makes from the colour texture; the texture itself is cleaned of the AI's speckle there).
static func polish(sm: StandardMaterial3D, glow: String, id := "") -> void:
	sm.rim_enabled = true
	sm.rim = float(RIM.get(id, 0.25))
	sm.rim_tint = 0.65
	sm.roughness = clampf(sm.roughness * 0.85, 0.35, 1.0)
	# Weave plan (Dec 11, Jesse: "all enemies need to look as good as heroes currently do"):
	# every sculpt is painted matte like the heroes (painted.gd: rough 0.86 and up, little
	# shine). The AI's gloss maps left plastic highlights on the Mage, Lich, Queen Shade and
	# Sporemother; the painted look comes from the colour, the rim and the glow.
	if not id.begins_with("piece_"):   # (the room centre pieces keep their own finish)
		sm.roughness_texture = null
		sm.roughness = 0.86
		sm.metallic_specular = minf(sm.metallic_specular, 0.25)
	if id in MATTE:
		sm.roughness = 1.0
		sm.metallic = 0.0
		sm.metallic_specular = 0.0
	if ResourceLoader.exists(glow):
		sm.emission_enabled = true
		sm.emission = Color.BLACK
		sm.emission_texture = load(glow)
		sm.emission_energy_multiplier = float(GLOW.get(id, 1.6))
		sm.emission_operator = BaseMaterial3D.EMISSION_OP_ADD


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and (n as MeshInstance3D).skin != null:
		return n
	for c in n.get_children():
		var m := _first_mesh(c)
		if m:
			return m
	return null
