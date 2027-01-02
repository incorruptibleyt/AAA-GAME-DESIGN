class_name HeroStyle
## Hero looks: how a hero is dressed. Each hero has five slots (outfit, head, weapon, glow,
## and a Master aura only that hero has),
## and a look for each slot is picked on the Style screen from the ones Hero Mastery has
## unlocked (hero_mastery.gd). Looks never change how a hero plays.
##
## The KayKit heroes are painted from one small texture of colour swatches, so an outfit is
## a recolour of the pixels of the hero's cloth (channel "a") and trim or armour ("b") with a
## shader. Hats, helmets, capes and weapons can be hidden, and borrowed from another hero's
## model (they share one skeleton), and a crown, horns or a halo can be added.

const SECTION := "hero_style"
const SLOTS := ["outfit", "head", "hold", "glow", "aura"]

## Which pixels of each hero's texture are their cloth ("a") and their trim or armour ("b"):
## [hue, hue width (1 = any hue), lowest saturation, highest saturation, the saturation and
## brightness the new colour is matched to, and the lowest brightness (the Knight's dark
## visor stays dark)]. Measured from the KayKit textures.
const CHANNELS := {
	"rogue": {"a": [0.60, 0.05, 0.6, 1.1, 1.0, 0.55], "b": [0.045, 0.025, 0.47, 0.72, 0.6, 0.62]},
	"knight": {"a": [0.995, 0.04, 0.45, 1.1, 0.7, 0.85], "b": [0.0, 1.0, 0.0, 0.17, 0.1, 0.55, 0.36]},
	"barbarian": {"a": [0.07, 0.04, 0.13, 0.3, 0.2, 0.42], "b": [0.57, 0.04, 0.28, 0.55, 0.4, 0.5]},
	"mage": {"a": [0.68, 0.05, 0.22, 0.7, 0.4, 0.5], "b": [0.92, 0.04, 0.6, 1.1, 0.85, 0.65]},
	"warden": {"a": [0.60, 0.05, 0.6, 1.1, 1.0, 0.55], "b": [0.045, 0.025, 0.47, 0.72, 0.6, 0.62]},   # (v729: the Rogue's file)
}
## The meshes of each model that take the outfit colours (not the weapons).
const Painted := preload("res://scripts/painted.gd")
const PREFIX := {"rogue": "Rogue_", "knight": "Knight_", "barbarian": "Barbarian_", "mage": "Mage_", "warden": "Warden_"}
## Each hero's own hat or helmet.
## Outfits that bring their own helmet, in place of the hero's hat (Dec 23: the Jade Dragon's).
const OUTFIT_HEAD := {"jade_dragon": {"name": "Jade Helm", "hat": false, "extras": ["jade_helm"]}, "toxic": {"name": "Toxic Hood", "hat": false, "extras": ["toxic_hood"]},
	"prism": {"name": "Prism Crown", "hat": false, "extras": ["prism_crown"]}, "abyssal": {"name": "Abyss Hood", "hat": false, "extras": ["abyss_hood"]},
	"plaguebone": {"name": "Plague Hat", "hat": false, "extras": ["plague_hat"]}, "nightbloom": {"name": "Bloom Hood", "hat": false, "extras": ["bloom_hood"]},
	"bonecarved": {"name": "Dragon Skull", "hat": false, "extras": ["dragon_skull"]}, "frostbite": {"name": "Yeti Hood", "hat": false, "extras": ["yeti_hood"]},
	"magma": {"name": "Cinder Crown", "hat": false, "extras": ["cinder_crown"]}, "ghostwalk": {"name": "Ghost Hood", "hat": false, "extras": ["ghost_hood"]},
	"thunder": {"name": "Storm Hood", "hat": false, "extras": ["storm_hood"]}, "shadowflame": {"name": "Shade Helm", "hat": false, "extras": ["shade_helm"]},
	"starweave": {"name": "Star Hood", "hat": false, "extras": ["star_hood"]}, "pacesetter": {"name": "Race Helm", "hat": false, "extras": ["race_helm"]},
	"crystal_sprint": {"name": "Sprint Helm", "hat": false, "extras": ["sprint_helm"]},
	"blood_moon": {"name": "Bat Hood", "hat": false, "extras": ["bat_hood"]}, "silver_moon": {"name": "Wolf Hood", "hat": false, "extras": ["wolf_hood"]},
	"yule_knit": {"name": "Yule Hat", "hat": false, "extras": ["yule_hat"]}, "polar_night": {"name": "Aurora Crown", "hat": false, "extras": ["aurora_crown"]},
	"feast_lord": {"name": "Feast Hood", "hat": false, "extras": ["feast_hat"]},
	"hunt_master": {"name": "Stag Hood", "hat": false, "extras": ["stag_hood"]}}
## (Build 958, Jesse: "outfits and heads.. are getting confusing") The head pick of a hero who wears
## a costume with a head of its own but their own hood, helmet or hat on it: "" is the costume's
## head then (its first card on the HEAD tab), OWN_HEAD the hero's usual one (the second).
const OWN_HEAD := "own"
const OWN_HAT := {"knight": "Knight_Helmet", "barbarian": "Barbarian_Hat", "mage": "Mage_Hat"}

## The top of each hero's head, in the head bone's space (where a crown sits).
const HEAD_TOP := {"rogue": 0.74, "knight": 0.86, "barbarian": 0.74, "mage": 0.72, "warden": 0.74}

# ---------------------------------------------------------------- the looks

## Version 172: every Mastery outfit has its own woven pattern too ("pat" 21-32: brocade,
## leaf scales, stars, pearl, smoke, pinstripes, coals, hoarfrost, petals, waves, polished
## gold, bone plates); they were plain recolours of the cloth before.
## Outfit colours: the cloth ("a"), the trim ("b": the Mage's cape lining and collar, the
## Barbarian's shirt), the Knight's armour and the Rogue's leather. null = as painted.
const OUTFITS := {
	"crimson": {"name": "Velvet", "a": Color(0.3, 0.13, 0.09), "b": Color(1.0, 0.8, 0.32), "armor": Color(0.38, 0.17, 0.11), "leather": Color(0.24, 0.17, 0.14), "pat": 21},
	"forest": {"name": "Forest", "a": Color(0.16, 0.46, 0.2), "b": Color(0.85, 0.7, 0.3), "armor": Color(0.28, 0.54, 0.26), "leather": Color(0.5, 0.33, 0.18), "pat": 22},
	"midnight": {"name": "Midnight", "a": Color(0.11, 0.13, 0.32), "b": Color(0.82, 0.86, 0.95), "armor": Color(0.2, 0.26, 0.62), "pat": 23},
	"ivory": {"name": "Ivory", "a": Color(0.94, 0.91, 0.83), "b": Color(0.35, 0.6, 0.95), "armor": Color(0.88, 0.88, 0.86), "leather": Color(0.62, 0.45, 0.3), "pat": 24},
	"shadow": {"name": "Shadow", "a": Color(0.08, 0.07, 0.1), "b": Color(0.6, 0.25, 0.9), "armor": Color(0.2, 0.19, 0.23), "leather": Color(0.16, 0.14, 0.16), "pat": 25},
	"royal": {"name": "Royal", "a": Color(0.44, 0.17, 0.7), "b": Color(1.0, 0.78, 0.3), "armor": Color(0.55, 0.3, 0.85), "pat": 26},
	"ember": {"name": "Ember Garb", "a": Color(0.17, 0.14, 0.15), "b": Color(1.0, 0.5, 0.12), "armor": Color(0.22, 0.19, 0.2), "pat": 27},
	"frost": {"name": "Frost Garb", "a": Color(0.55, 0.85, 1.0), "b": Color(0.95, 0.97, 1.0), "armor": Color(0.6, 0.88, 1.0), "pat": 28},
	"rose": {"name": "Lilac", "a": Color(0.74, 0.66, 1.0), "b": Color(1.0, 0.95, 1.0), "armor": Color(0.7, 0.64, 0.98), "leather": Color(0.55, 0.34, 0.28), "pat": 29},
	"sea": {"name": "Sea", "a": Color(0.1, 0.55, 0.6), "b": Color(1.0, 0.78, 0.3), "armor": Color(0.2, 0.66, 0.68), "pat": 30},
	"gold": {"name": "Gilded", "a": Color(0.95, 0.75, 0.25), "b": Color(1.0, 0.97, 0.9), "armor": Color(0.95, 0.76, 0.3), "leather": Color(0.45, 0.3, 0.16), "pat": 31},
	"bone": {"name": "Bone", "a": Color(0.86, 0.83, 0.74), "b": Color(0.2, 0.2, 0.23), "armor": Color(0.84, 0.8, 0.68), "leather": Color(0.2, 0.19, 0.2), "pat": 32},
	# Version 132, the Legend road (Mastery 12, 17 and 19): outfits with their own moving
	# pattern, like Feat outfits ("pat", the outfit shader).
	"diamond": {"name": "Diamond Garb", "a": Color(0.86, 0.88, 0.94), "b": Color(0.55, 0.62, 0.8), "armor": Color(0.8, 0.83, 0.9), "leather": Color(0.4, 0.44, 0.56), "pat": 11},
	"mythic": {"name": "Mythic Garb", "a": Color(0.04, 0.18, 0.22), "b": Color(0.4, 0.9, 1.0), "armor": Color(0.06, 0.24, 0.28), "leather": Color(0.08, 0.12, 0.14), "pat": 12},
	"legend": {"name": "Legend Garb", "a": Color(0.07, 0.06, 0.09), "b": Color(1.0, 0.8, 0.35), "armor": Color(0.12, 0.1, 0.13), "leather": Color(0.14, 0.1, 0.08), "pat": 13},   # (Dec 9 look-over fix 5: black and gold; the brown-red matched Velvet in a fight)
}

## Each hero's own colours, for the Classic outfit's swatch on the Style screen.
const CLASSIC_OUTFIT := {"rogue": Color(0.2, 0.4, 0.85), "knight": Color(0.85, 0.2, 0.25), "barbarian": Color(0.45, 0.36, 0.28), "mage": Color(0.45, 0.4, 0.7), "warden": Color(0.1, 0.45, 0.45)}
const CLASSIC_TRIM := {"rogue": Color(0.6, 0.38, 0.25), "knight": Color(0.7, 0.72, 0.78), "barbarian": Color(0.4, 0.55, 0.65), "mage": Color(0.6, 0.62, 1.0), "warden": Color(0.85, 0.65, 0.25)}   # (hard-pass fix 2: the Mage's was magenta, pink being danger only; now the periwinkle of the Mage's own trim, PLAIN_PART_DYE)

## Head looks. hat: keep the hero's own hat or helmet; borrow: wear another hero's;
## extras: a crown, horns or a halo.
const HEADS := {
	"bare": {"name": "Bare head", "hat": false},
	"crown": {"name": "Crown", "hat": false, "extras": ["crown"]},
	"halo": {"name": "Halo", "hat": true, "extras": ["halo"]},
	"horns": {"name": "Horns", "hat": false, "extras": ["horns"]},
	"horned_hat": {"name": "Horned hat", "hat": true, "extras": ["horns"]},
	"wizard": {"name": "Wizard hat", "hat": false, "borrow": ["Mage", "Mage_Hat"]},
	"helm": {"name": "Knight helm", "hat": false, "borrow": ["Knight", "Knight_Helmet"]},
	"bear": {"name": "Bear hat", "hat": false, "borrow": ["Barbarian", "Barbarian_Hat"]},
	# The Mage's own: a deep hood with only shadow and glowing eyes inside (mage_hood.gd).
	"shadow_hood": {"name": "Shadow Hood", "hat": false, "hide": ["Mage_Head"], "extras": ["mage_hood"]},
}

## What each hero holds (parts of their own model: hide, show).
const HOLDS := {
	"rogue": {
		"heavy": {"name": "Heavy crossbow", "hide": ["1H_Crossbow"], "show": ["2H_Crossbow"]},
		"knife": {"name": "Crossbow and knife", "show": ["Knife_Offhand"]},
		"twin_knives": {"name": "Twin knives", "hide": ["1H_Crossbow"], "show": ["Knife", "Knife_Offhand"]},
		"frostforged": {"name": "Frostforged crossbow", "hide": ["1H_Crossbow"], "show": ["2H_Crossbow"], "finish": "frost"},
		"emberforged": {"name": "Emberforged knives", "hide": ["1H_Crossbow"], "show": ["Knife", "Knife_Offhand"], "finish": "ember"},
	},
	"knight": {
		"badge": {"name": "Crest shield", "hide": ["Round_Shield"], "show": ["Badge_Shield"]},
		"spike": {"name": "Spiked shield", "hide": ["Round_Shield"], "show": ["Spike_Shield"]},
		"tower": {"name": "Tower shield", "hide": ["Round_Shield"], "show": ["Rectangle_Shield"]},
		"greatsword": {"name": "Greatsword", "hide": ["1H_Sword", "Round_Shield"], "show": ["2H_Sword"]},
		"twin_swords": {"name": "Twin swords", "hide": ["Round_Shield"], "show": ["1H_Sword_Offhand"]},
		"frostforged": {"name": "Frostforged blade", "hide": ["Round_Shield"], "show": ["Badge_Shield"], "finish": "frost"},
		"emberforged": {"name": "Emberforged greatsword", "hide": ["1H_Sword", "Round_Shield"], "show": ["2H_Sword"], "finish": "ember"},
	},
	"barbarian": {
		"twin_axes": {"name": "Twin axes", "show": ["1H_Axe_Offhand"], "arms": "twin"},
		"axe_shield": {"name": "Axe and shield", "show": ["Barbarian_Round_Shield"]},
		"great_axe": {"name": "Great axe", "hide": ["1H_Axe"], "show": ["2H_Axe"], "arms": "great"},
		"tankard": {"name": "Axe and tankard", "show": ["Mug"], "arms": "tankard"},
		"frostforged": {"name": "Frostforged twin axes", "show": ["1H_Axe_Offhand"], "finish": "frost"},
		"emberforged": {"name": "Emberforged great axe", "hide": ["1H_Axe"], "show": ["2H_Axe"], "finish": "ember"},
	},
	"mage": {
		"wand": {"name": "Wand", "hide": ["2H_Staff"], "show": ["1H_Wand"]},
		"tome": {"name": "Wand and tome", "hide": ["2H_Staff"], "show": ["1H_Wand", "Spellbook"]},
		"open_tome": {"name": "Open spellbook", "hide": ["2H_Staff"], "show": ["1H_Wand", "Spellbook_open"]},
		"frostforged": {"name": "Frostforged staff", "finish": "frost"},
		"emberforged": {"name": "Emberforged tome", "hide": ["2H_Staff"], "show": ["1H_Wand", "Spellbook_open"], "finish": "ember"},
	},
	# v729: the Warden's chain ends (WardenArms builds them; "chain" is the kind).
	"warden": {
		"heavy": {"name": "Iron ball", "chain": "ball"},
		"hook": {"name": "Grapple hook", "chain": "hook"},
		"keys": {"name": "Ring of keys", "chain": "keys"},
		"twin": {"name": "Twin chains", "chain": "twin"},
		"frostforged": {"name": "Frostforged chain", "chain": "ball", "finish": "frost"},
		"emberforged": {"name": "Emberforged lantern", "chain": "lantern", "finish": "ember"},   # (40-critic review of 759 fix 3: was a second grapple hook)
	},
}

## A weapon finish any hero can carry (EXTRA "hold", version 172): it is worn on the hero's
## grandest weapon (the parts hidden and shown for it).
const GRAND := {
	"rogue": {"hide": ["1H_Crossbow"], "show": ["2H_Crossbow", "Knife_Offhand"]},
	"knight": {"hide": ["1H_Sword", "Round_Shield"], "show": ["2H_Sword"]},
	"barbarian": {"hide": ["1H_Axe"], "show": ["2H_Axe"]},
	"mage": {},
	"warden": {},
}

## (Version 175: the red looks were moved off red-pink too. Crimson and Blood Moon are a
## blood orange-red, Rose is a rose-gold peach, and the Blood Eclipse shots are gold.)
## Glow: the ring at the hero's feet, the glow on their edges and their shots. None is
## red-pink, which is what danger looks like (ShotLook.DANGER).
## Version 232 (whole-game review, fix 9): no two glows look alike any more. Each glow has
## its own main colour, or its own second colour where two share one; a second colour now
## shows on wide arcs of the ring (LookFx "two"). Inferno burns purple and orange (it was
## Ember again), Silver Moon is night blue and silver like its outfit (it was Silver), Mythic
## orchid with cyan (Violet), Diamond white with cyan (Frost), Sulfur yellow with blue (Lime),
## Abyss deep blue with sea green (Azure), Candlelight gold with white flames (Gold). The
## glows that were near-twins of a free one got a second colour too: Aurora green and violet,
## Eclipse indigo and cyan, Venom lime and purple, Mirage aqua and sand, Glacier ice and deep
## blue, Spectral pale green and white, Sapphire blue and gold, Photon white and orchid.
## Version 560 (review of 552, fix 6: "the glows still carry colour names, so they sell as
## recolours"): the six free ones are named by their shape now (the save keys stay), and
## Gold is a burst of sixteen needle rays, no longer a five-point star beside Ember's six.
const GLOWS := {
	"emerald": {"name": "Hexweave", "fx": "flow", "shape": "hex", "ring": Color(0.3, 1.0, 0.55), "bolt": Color(0.55, 1.0, 0.7)},
	"azure": {"name": "Ripple Tide", "fx": "wave", "shape": "ripple", "ring": Color(0.4, 0.68, 1.0), "bolt": Color(0.62, 0.84, 1.0)},
	"ember": {"name": "Ember", "fx": "flame", "shape": "star6", "ring": Color(1.0, 0.52, 0.16), "bolt": Color(1.0, 0.68, 0.28)},
	"frost": {"name": "Frost", "fx": "frost", "shape": "spikes", "ring": Color(0.4, 0.94, 1.0), "bolt": Color(0.62, 1.0, 1.0)},
	"gold": {"name": "Sunburst", "fx": "stars", "shape": "rays", "ring": Color(1.0, 0.82, 0.3), "bolt": Color(1.0, 0.9, 0.55)},
	"violet": {"name": "Rune Square", "fx": "runes", "shape": "square", "ring": Color(0.58, 0.45, 1.0), "bolt": Color(0.84, 0.66, 1.0)},
	"silver": {"name": "Pearl Ring", "fx": "beads", "shape": "scallop", "ring": Color(0.86, 0.9, 1.0), "bolt": Color(1.0, 1.0, 1.0)},
	"lime": {"name": "Storm Triad", "fx": "storm", "shape": "triangle", "ring": Color(0.72, 1.0, 0.3), "bolt": Color(0.86, 1.0, 0.55)},
	# Version 132, the Legend road (Mastery 11, 16 and 18): glows that shimmer between two
	# colours on the hero's edges ("ring2"), bright like Feat glows.
	"diamond": {"name": "Diamond", "fx": "flow", "shape": "rhombus", "ring": Color(0.95, 0.97, 1.0), "ring2": Color(0.3, 0.9, 1.0), "bolt": Color(0.92, 1.0, 1.0)},
	"mythic": {"name": "Mythic", "fx": "storm", "shape": "star8", "ring": Color(0.92, 0.4, 1.0), "ring2": Color(0.3, 0.92, 1.0), "bolt": Color(0.92, 0.7, 1.0)},
	"legend": {"name": "Legend", "fx": "rays", "shape": "sun", "ring": Color(1.0, 0.5, 0.18), "ring2": Color(1.0, 0.86, 0.32), "bolt": Color(1.0, 0.82, 0.45)},
}

## Master auras: looks only one hero has, one at each of Mastery levels 8, 9 and 10. An aura's
## colours (ink; ink2 makes it pulse between two colours, cycle runs it through the colours of
## the rainbow, skipping red-pink) light the dash ring and dash trail, its column and charms, and
## (Dec 13 aura review: no longer the hero's outline, which stays the plain dark line), and
## gives the hero their own trail of light (MOTIFS): the Rogue's shadow wisps, the Knight's
## rising motes, the Barbarian's embers, the Mage's stars. All of it reads from the top-down
## camera, where hats and outfits are small.
## Version 252 (whole-game review fix 6): the level-20 auras, the top Mastery prize, each have
## a colour and a shape of their own (they were all one orange-gold column): the Rogue's
## Nightlord shadow daggers circling him (violet and silver), the Knight's Lionheart mane of
## gold flame round his head, the Barbarian's Worldbreaker lightning striking the floor
## round him (electric cyan and violet), the Mage's Starsage gold stars running round two
## turning green rings. Their "motif" names the shape (Fx.motif).
## Version 415 (re-review of v410, fix 5: "the auras are three purple columns"): no two of a
## hero's auras share a column ("shell"), and no hero has three of one colour: the Rogue's
## Duskblade leads with cyan, the Mage's Starfire burns orange.
## Dec 13 aura review fix 5 (8 critics: "five storms, two suns, two snows, two ghosts, two
## moons with the same bats, the same rune disc twice"; "Grapple is magenta, Shadow King and
## Bone King Comet pulse through pink"): one idea and one main colour each. The extra storms,
## suns, snows, ghosts and runes have ideas of their own (Polestar, Warhorn, Galeforce, Laurel,
## Lucky Clover, Coldfire Lanterns, Grimoire, Hourglass), Blood Moon wears a red moon, and no
## aura's colours meet in pink (aura_ink pulses its one colour lighter, never into the second).
## Version 607 (review of 598, fix 9): each aura under level 20 has a "charm" too, a small
## shape of its own moving its own way round the hero (Fx.charm), so no two look alike.
const AURAS := {
	"rogue": {
		"nightshade": {"name": "Nightshade", "level": 8, "shell": 3, "ink": Color(0.58, 0.32, 1.0), "ink2": Color(0.8, 1.0, 0.35), "spark": Color(0.85, 1.0, 0.42), "charm": {"form": "crescent", "pic": "nightshade", "move": "trail", "n": 3, "r": 0.8, "h": 1.45, "s": 0.5, "v": 1.0, "rock": 0.3}},   # (Dec 14 fix 5: nightshade flowers and berries; its moons were Silver Moon's)
		"venom": {"name": "Venom", "level": 9, "shell": 4, "ink": Color(0.42, 1.0, 0.22), "spark": Color(0.66, 1.0, 0.36), "print": "puddle", "charm": {"form": "drop", "pic": "venom_dagger", "move": "pop", "n": 3, "r": 0.85, "h": 1.25, "s": 0.3, "v": 1.0}},   # (Dec 14 fix 4: fangs, not drops: the enemies' shot is a drop. Re-score 2 repair: the fangs read as "lettuce, tulips, jester hats": three poison vials, dripping)
		"shadow_king": {"name": "Shadow King", "level": 10, "shell": 1, "ink": Color(1.0, 0.74, 0.24), "ink2": Color(0.2, 0.12, 0.3), "spark": Color(1.0, 0.82, 0.4), "piece": "shadow_crown", "charm": {}},   # (Dec 14 fix 5: a black crown edged in gold, smoking; "grey pods, no shadow and no king")
		"duskblade": {"name": "Duskblade", "level": 15, "shell": 2, "ink": Color(0.3, 0.95, 1.0), "ink2": Color(0.7, 0.3, 1.0), "spark": Color(0.6, 1.0, 1.0), "charm": {"form": "feather", "move": "rise", "n": 5, "r": 0.72, "h": 1.9, "s": 0.4, "v": 1.0, "rock": 0.5}},
		"nightlord": {"name": "Nightlord", "level": 20, "shell": 0, "ink": Color(0.38, 0.42, 1.0), "ink2": Color(0.9, 0.93, 1.0), "shine": true, "spark": Color(0.86, 0.88, 1.0), "motif": "blades"},
	},
	"knight": {
		# (40-critic review of 759, fix 3: "Sunguard = Sunflare", both four little suns going
		# round: his is one great sun rising behind his helmet, turning slowly, a halo)
		"sunguard": {"name": "Sunguard", "level": 8, "shell": 0, "ink": Color(1.0, 0.64, 0.16), "spark": Color(1.0, 0.8, 0.4), "charm": {"form": "sun", "move": "halo", "n": 1, "r": 0.0, "h": 1.85, "s": 0.92, "v": 1.0, "spin": 0.05, "run_lift": 0.5, "run_k": 1.15, "run_screen": 2.65}},
		"stormplate": {"name": "Polestar", "level": 9, "shell": 3, "ink": Color(0.3, 0.64, 1.0), "spark": Color(0.36, 0.58, 1.0), "motif": "wisps", "piece": "pole_star", "charm": {}},   # (re-score 2 repair: the Knight's white four-point motes round it "look exactly like hit sparkles": soft blue motes)
			   # (Dec 14 fix 5: one great north star over the head, three small ones round; "loose gems, Arcane Frost's shards")
		"paladin": {"name": "Paladin", "level": 10, "shell": 4, "ink": Color(0.55, 0.76, 1.0), "ink2": Color(1.0, 0.8, 0.34), "spark": Color(0.8, 0.9, 1.0), "charm": {"form": "sword", "move": "stand", "n": 4, "r": 0.95, "h": 0.7, "s": 0.54, "v": 1.0, "tilt": 3.14159}},
		"dawnshield": {"name": "Dawnshield", "level": 15, "shell": 2, "ink": Color(0.85, 0.97, 1.0), "ink2": Color(0.4, 0.75, 1.0), "spark": Color(0.85, 0.95, 1.0), "charm": {"form": "shield", "move": "flip", "n": 3, "r": 0.92, "h": 1.0, "s": 0.48, "v": 0.9}},
		"lionheart": {"name": "Lionheart", "level": 20, "shell": 1, "ink": Color(1.0, 0.58, 0.12), "ink2": Color(1.0, 0.93, 0.62), "shine": true, "spark": Color(1.0, 0.82, 0.4), "motif": "mane"},
	},
	"barbarian": {
		"wildfire": {"name": "Wildfire", "level": 8, "shell": 0, "ink": Color(1.0, 0.46, 0.08), "spark": Color(1.0, 0.62, 0.22), "print": "scorch", "charm": {"form": "flame", "move": "stand", "n": 5, "r": 0.8, "h": 1.15, "s": 0.46, "v": 1.5}},   # (Dec 14 fix 4: at the waist; fire on the floor read as a fire hazard)
		"thunder": {"name": "Warhorn", "level": 9, "shell": 4, "ink": Color(1.0, 0.7, 0.28), "spark": Color(1.0, 0.84, 0.48), "blast": true, "charm": {"form": "spike", "pic": "horn", "move": "trail", "n": 3, "r": 0.8, "h": 1.5, "s": 0.48, "v": 0.8, "rock": 0.2}},   # (Dec 13 fix 5: was Thunder, bolts falling, Worldbreaker's lightning again)
		"warlord": {"name": "Warlord", "level": 10, "shell": 1, "ink": Color(1.0, 0.42, 0.06), "ink2": Color(1.0, 0.78, 0.45), "spark": Color(1.0, 0.72, 0.3), "piece": "war_banner", "charm": {}},   # (Dec 14 fix 5: two great-axes crossed behind the back; "the same gold weapons going round as Paladin". Re-score 2 repair: from the fight camera the axes were "a thin dark X, a close icon": a war banner on a pole at his back, the crossed axes on it)
		"stormrage": {"name": "Galeforce", "level": 15, "shell": 2, "ink": Color(0.72, 0.95, 1.0), "ink2": Color(0.95, 1.0, 1.0), "spark": Color(0.85, 0.97, 1.0), "charm": {"form": "swirl", "move": "rise", "n": 4, "r": 0.78, "h": 1.8, "s": 0.46, "v": 0.9, "spin": -0.8}},
		"worldbreaker": {"name": "Worldbreaker", "level": 20, "shell": 3, "ink": Color(0.3, 0.95, 1.0), "ink2": Color(0.88, 0.96, 1.0), "shine": true, "spark": Color(0.3, 0.95, 1.0), "motif": "lightning", "no_shell": true},   # (re-score 4: no cyan veil over him)
	},
	"mage": {
		"starfire": {"name": "Starfire", "level": 8, "shell": 3, "ink": Color(1.0, 0.48, 0.12), "spark": Color(1.0, 0.75, 0.35), "charm": {"form": "star5", "pic": "starfire", "move": "swoop", "n": 3, "r": 0.95, "h": 1.3, "s": 0.34, "v": 1.1, "spin": 0.25}},   # (re-score 2 fix 5: "gold reward stars, pickups": burning stars, white-hot, a size smaller)
		"arcane_frost": {"name": "Arcane Frost", "level": 9, "shell": 4, "ink": Color(0.28, 0.7, 1.0), "ink2": Color(0.75, 0.94, 1.0), "spark": Color(0.78, 0.95, 1.0), "print": "frost", "charm": {"form": "shard", "move": "pop", "n": 4, "r": 0.95, "h": 1.15, "s": 0.42, "v": 0.9}},   # (Dec 14 fix 5: deeper ice blue, frozen patches where you dash; "no frost touches the ground")
		# (759 review fix 3: "Archmage = Arcane", both three rune stones going round: hers is a
		# spell wheel, six runes standing in a ring behind her and turning)
		"archmage": {"name": "Archmage", "level": 10, "shell": 1, "ink": Color(0.78, 0.62, 1.0), "ink2": Color(0.96, 0.93, 1.0), "spark": Color(0.92, 0.86, 1.0), "charm": {"form": "rune", "pic": "glyph", "move": "halo", "n": 6, "r": 0.62, "h": 1.35, "s": 0.3, "v": 0.9}},   # (re-score 2 fix 5, all 8 critics: "the gold rune discs look exactly like the coins that drop": runes drawn in light, white in a violet line, no disc)
		"voidweave": {"name": "Voidweave", "level": 15, "shell": 0, "ink": Color(0.2, 0.9, 0.45), "ink2": Color(0.6, 1.0, 0.7), "spark": Color(0.55, 1.0, 0.65), "charm": {"form": "eye", "pic": "rift", "move": "stand", "n": 3, "r": 0.95, "h": 1.3, "s": 0.4, "v": 0.8, "breathe": 0.7}},   # (Re-score 2 repair: green eye discs were "Archmage's discs recoloured, poker chips": three tears in the air, an eye in each, opening and closing)
		"starsage": {"name": "Starsage", "level": 20, "shell": 2, "ink": Color(0.55, 0.75, 1.0), "ink2": Color(1.0, 0.85, 0.4), "shine": true, "spark": Color(1.0, 0.88, 0.5), "motif": "orrery"},
	},
	# v729: the Warden's, keys and links and locks.
	"warden": {
		"turnkey": {"name": "Turnkey", "level": 8, "shell": 3, "ink": Color(0.95, 0.52, 0.26), "spark": Color(1.0, 0.72, 0.5), "charm": {"form": "key", "pic": "iron_key", "move": "orbit", "n": 3, "r": 0.92, "h": 1.15, "s": 0.46, "v": 0.9, "rock": 0.35}},   # (re-score 2 fix 5: "gold keys sit in coin colour": iron keys with copper bits, a copper glow)
		"shackle": {"name": "Shackle", "level": 9, "shell": 4, "ink": Color(0.48, 0.52, 1.0), "spark": Color(0.74, 0.78, 1.0), "charm": {"form": "link", "move": "rise", "n": 5, "r": 0.72, "h": 1.9, "s": 0.38, "v": 1.1, "spin": 0.4}},
		"lockdown": {"name": "Lockdown", "level": 10, "shell": 1, "ink": Color(0.55, 0.85, 1.0), "ink2": Color(0.85, 0.92, 1.0), "spark": Color(0.8, 0.92, 1.0), "charm": {"form": "padlock", "pic": "alarm_bell", "move": "swing", "n": 3, "r": 0.62, "h": 0.75, "s": 0.44, "v": 1.0}},   # (re-score 2 fix 5: steel, not gold)
		"grapple": {"name": "Grapple", "level": 15, "shell": 2, "ink": Color(0.7, 0.8, 0.92), "ink2": Color(0.25, 0.85, 0.8), "spark": Color(0.85, 0.93, 1.0), "charm": {"form": "hook", "move": "fall", "n": 4, "r": 0.82, "h": 2.2, "s": 0.42, "v": 1.2}},
		"gaoler": {"name": "Gaoler", "level": 20, "shell": 0, "ink": Color(1.0, 0.66, 0.25), "ink2": Color(1.0, 0.9, 0.6), "shine": true, "spark": Color(1.0, 0.85, 0.5), "motif": "gaol"},
	},
}
## Each hero's own trail of light for their auras (Fx.motif).
const MOTIFS := {"rogue": "wisps", "knight": "motes", "barbarian": "embers", "mage": "stars", "warden": "rust"}

## The Crypt King set: five looks every hero gets with the Crypt Pass, one for each of the
## outfit, head, glow and aura slots, the grandest in the game. Free players can try them on
## (the Style screen shows them first, on every tab). Their keys start with "crypt".
## The outfit is obsidian black veined with glowing molten gold, trimmed in polished gold,
## and a band of light runs up the hero every couple of seconds. It is the opposite of the
## all-gold Gilded outfit (Mastery 10), so the two are never mistaken for each other: the
## big part of each hero is obsidian (the Rogue's and Mage's cloth, the Knight's armour,
## the Barbarian's furs) and the trim is gold.
const PASS_KEY := "crypt"
const PASS_OUTFIT := {"name": "Crypt Gold", "pass": true,
	"gold": Color(1.0, 0.77, 0.26), "obsidian": Color(0.1, 0.075, 0.14),
	"gold_on": {"rogue": "b", "knight": "none", "barbarian": "none", "mage": "b", "warden": "b"}}
const PASS_HEAD := {"name": "Crypt Crown", "hat": false, "extras": ["crypt_crown"], "pass": true}
const PASS_GLOW := {"name": "King's Ring", "fx": "crown", "ring": Color(1.0, 0.84, 0.38), "bolt": Color(1.0, 0.92, 0.6), "pass": true}
## The set's weapon (version 198): the hero's grandest weapon in obsidian, edged in gold,
## with teal soul fire burning along it. Until then the paid set carried a plain grey weapon.
## Version 253: whole weapons of their own instead (CryptArms, built by ForgedArms.dress).
const PASS_HOLD := {"name": "Crypt King's arms", "finish": "crypt", "pass": true}
## The aura: a gold outline a white glint runs round, gold crowns of light rising, and a
## turning gold sigil on the floor under the hero, the one thing seen from anywhere in a room.
const PASS_AURA := {"name": "Crypt King", "pass": true, "ink": Color(1.0, 0.78, 0.22), "ink2": Color(1.0, 0.95, 0.72),
	"spark": Color(1.0, 0.86, 0.42), "motif": "regal", "shine": true, "sigil": true}

## Feat and Bone Drop looks: any hero can wear them. A Feat look is earned by its challenge
## (feats.gd: "feat" is the Feat), a drop look only comes out of a Bone Drop (drops.gd:
## "drop" is the drop's rarity). Outfits here have their own animated pattern ("pat", drawn
## by the outfit shader over the cloth and trim); heads are built by feat_heads.gd.
const EXTRA := {
	"outfit": {
		"bonecarved": {"name": "Bonecarved", "a": Color(0.62, 0.5, 0.34), "b": Color(0.16, 0.12, 0.1),   # (Dec 9: old yellowed bone; it matched Bone and Ivory)
			 "pat": 6, "feat": "centurion"},
		"frostbite": {"name": "Frostbite", "a": Color(0.1, 0.24, 0.52),   # (Dec 9: deep ice; it matched Frost Garb)
			 "b": Color(0.95, 0.98, 1.0), "pat": 4, "feat": "halfway"},
		"magma": {"name": "Cinder Ice", "a": Color(0.12, 0.15, 0.22), "b": Color(0.62, 0.84, 1.0), "pat": 2, "feat": "laststand"},
		"ghostwalk": {"name": "Ghostwalk", "a": Color(0.27, 0.3, 0.33), "b": Color(0.82, 1.0, 0.95), "pat": 1, "feat": "cleankill"},
		"thunder": {"name": "Thunder Garb", "a": Color(0.32, 0.33, 0.36), "b": Color(1.0, 0.86, 0.3), "pat": 5, "feat": "highscore"},
		"shadowflame": {"name": "Shadowflame", "a": Color(0.04, 0.045, 0.06), "b": Color(0.25, 0.58, 1.0), "pat": 7, "feat": "faithful"},
		"starweave": {"name": "Starweave", "a": Color(0.06, 0.06, 0.12), "b": Color(0.95, 0.8, 0.35), "pat": 3, "feat": "flawless"},
		"toxic": {"name": "Toxic", "a": Color(0.2, 0.22, 0.17), "b": Color(0.36, 0.12, 0.5), "pat": 8, "drop": 3},   # (v485, review of 479 fix 9: a dark rubber hazmat suit splashed with lime, not a lime body wash)
		"prism": {"name": "Prism", "a": Color(0.13, 0.12, 0.18), "b": Color(0.85, 0.8, 1.0),   # (Dec 9: the prism light on black cloth; on white it matched Lilac)
			 "pat": 9, "drop": 3},
		"abyssal": {"name": "Abyssal", "a": Color(0.02, 0.2, 0.16), "b": Color(0.45, 1.0, 0.55),   # (Dec 9: deep-sea green; it matched Crystal Sprint)
			 "pat": 10, "drop": 3},
		# The Blood Moon event set (events.gd, version 134): "event" is the event's id.
		"blood_moon": {"name": "Blood Moon", "a": Color(0.2, 0.12, 0.42), "b": Color(1.0, 0.76, 0.38), "pat": 14, "event": "blood_moon"},
		# Version 219 (review 4 fix 26): the Silver Moon set, the event road's Crypt Pass row
		# ("passroad"). Night blue and moon silver, so it never reads as a red danger mark.
		"silver_moon": {"name": "Silver Moon", "a": Color(0.06, 0.16, 0.4), "b": Color(0.84, 0.9, 1.0), "pat": 14, "own": true, "event": "blood_moon", "passroad": true},
		# Version 244: the Frostfall set (the winter event's road) and its Pass row, Polar
		# Night. Each has a pattern of its own: a knitted jumper strung with fairy lights, and
		# night cloth with the northern lights rippling up it.
		"yule_knit": {"name": "Yule Knit", "a": Color(0.05, 0.3, 0.17), "b": Color(0.97, 0.93, 0.84), "pat": 37, "own": true, "event": "frostfall"},
		"polar_night": {"name": "Polar Night", "a": Color(0.03, 0.06, 0.2), "b": Color(0.3, 1.0, 0.7), "pat": 38, "own": true, "event": "frostfall", "passroad": true},
		# Lantern Night (the New Year event): a lion dancer's plum cloth hung with rows of white
		# fringe under a sculpted shawl, and its Pass row's jade scale mail (LanternLooks).
		"lion_dance": {"name": "Lion Dance", "a": Color(0.42, 0.13, 0.4), "b": Color(1.0, 0.78, 0.34), "pat": 39, "own": true, "event": "lantern"},
		"jade_dragon": {"name": "Jade Dragon", "a": Color(0.04, 0.36, 0.27), "b": Color(1.0, 0.8, 0.38), "pat": 40, "own": true, "event": "lantern", "passroad": true},
		# A one-week event's own outfit (light_events.gd): "light" is the event's id.
		"feast_lord": {"name": "Feast Lord", "a": Color(0.2, 0.08, 0.42), "b": Color(1.0, 0.78, 0.34), "pat": 21, "own": true, "light": "bone_feast"},
		"hunt_master": {"name": "Hunt Master", "a": Color(0.13, 0.3, 0.12), "b": Color(0.95, 0.6, 0.2), "pat": 21, "own": true, "light": "hunters_week"},
		# The Bone Bazaar (bazaar.gd, version 152): "bazaar" is the price in coins.
		"tidecaller": {"name": "Tidecaller", "a": Color(0.93, 0.7, 0.38), "b": Color(0.08, 0.66, 0.72), "pat": 33, "own": true, "bazaar": 900},
		"sunforged": {"name": "Sunforged", "a": Color(0.8, 0.42, 0.08), "b": Color(1.0, 0.72, 0.2), "pat": 34, "own": true, "bazaar": 900},
		"plaguebone": {"name": "Plaguebone", "a": Color(0.07, 0.15, 0.09), "b": Color(0.85, 0.95, 0.25), "pat": 35, "own": true, "bazaar": 900},
		"nightbloom": {"name": "Nightbloom", "a": Color(0.02, 0.36, 0.2), "b": Color(0.72, 0.42, 1.0), "pat": 36, "own": true, "bazaar": 900},
		# The Crypt Race (race.gd, version 153): "race" is the Race Road step's trophies.
		"pacesetter": {"name": "Pacesetter", "a": Color(0.1, 0.1, 0.13), "b": Color(0.95, 0.95, 0.97),   # (Dec 9: black and white racing; orange matched Ember Garb)
			 "pat": 15, "race": 275},
		"crystal_sprint": {"name": "Crystal Sprint", "a": Color(0.05, 0.12, 0.26), "b": Color(0.45, 0.95, 1.0), "pat": 16, "race": 900},
	},
	"head": {
		"storm_halo": {"name": "Storm Halo", "hat": true, "extras": ["storm_halo"], "feat": "bossbreaker"},
		"star_circlet": {"name": "Star Circlet", "hat": false, "extras": ["star_circlet"], "feat": "fourheroes"},
		"flame_crown": {"name": "Flame Horns", "hat": false, "extras": ["flame_crown"], "feat": "conqueror"},
		"skull_helm": {"name": "Skull Helm", "hat": false, "hide_head": true, "extras": ["skull_helm"], "feat": "legend"},
		"antlers": {"name": "Antlers", "hat": false, "extras": ["antlers"], "drop": 4},
		"phantom_horns": {"name": "Phantom Horns", "hat": false, "extras": ["phantom_horns"], "drop": 4},
		"bone_crown": {"name": "Bone Mask", "hat": false, "extras": ["bone_crown"], "drop": 4},
		"moon_crown": {"name": "Moon Crown", "hat": false, "extras": ["moon_crown"], "event": "blood_moon"},
		"candle_crown": {"name": "Candle Crown", "hat": false, "extras": ["candle_crown"], "event": "frostfall"},
		"lion_head": {"name": "Dance Lion", "hat": false, "extras": ["lion_head"], "event": "lantern"},
	},
	"glow": {
		"mirage": {"name": "Mirage", "fx": "storm", "shape": "pentagon", "ring": Color(0.35, 1.0, 0.95), "ring2": Color(1.0, 0.8, 0.45), "bolt": Color(1.0, 1.0, 1.0), "feat": "dodger"},
		"inferno": {"name": "Witchfire", "fx": "flame", "shape": "drop", "ring": Color(0.6, 0.22, 1.0), "ring2": Color(1.0, 0.55, 0.15), "bolt": Color(0.85, 0.6, 1.0), "feat": "linked"},
		"glacier": {"name": "Glacier", "fx": "rays", "shape": "crystal", "ring": Color(0.72, 0.88, 1.0), "ring2": Color(0.15, 0.3, 0.95), "bolt": Color(0.4, 0.75, 1.0), "feat": "untouched"},
		"aurora": {"name": "Aurora", "fx": "wave", "shape": "flower", "ring": Color(0.35, 1.0, 0.6), "ring2": Color(0.55, 0.45, 1.0), "bolt": Color(0.75, 0.5, 1.0), "feat": "blessed"},
		"eclipse": {"name": "Eclipse", "fx": "eclipse", "ring": Color(0.42, 0.28, 1.0), "ring2": Color(0.3, 0.92, 1.0), "bolt": Color(1.0, 0.82, 0.3), "drop": 2},
		"venom": {"name": "Viper", "fx": "beads", "shape": "trefoil", "ring": Color(0.7, 1.0, 0.15), "ring2": Color(0.8, 0.3, 1.0), "bolt": Color(0.7, 0.35, 1.0), "drop": 2},
		"abyss": {"name": "Abyss", "fx": "wave", "shape": "eye", "ring": Color(0.1, 0.22, 0.85), "ring2": Color(0.35, 1.0, 0.55), "bolt": Color(0.5, 1.0, 0.7), "drop": 2},
		# Moon-white edges shimmering to blood-moon orange; pale moonlight shots.
		"moonlight": {"name": "Moonlight", "fx": "beads", "shape": "star4", "ring": Color(1.0, 0.9, 0.65), "ring2": Color(1.0, 0.48, 0.12), "bolt": Color(1.0, 0.94, 0.82), "event": "blood_moon"},
		"silver_moon": {"name": "Twin Moons", "fx": "eclipse", "shape": "moons2", "ring": Color(0.22, 0.32, 0.95), "ring2": Color(0.9, 0.93, 1.0), "bolt": Color(0.9, 0.95, 1.0), "event": "blood_moon", "passroad": true},
		# Version 142: the Queen Hunt's ECLIPSE prize (Events.ECLIPSE_LOOK). A dark blood-orange
		# ring with a night-violet crescent (version 232; it was gold, the Legend glow's colours).
		"blood_eclipse": {"name": "Blood Eclipse", "fx": "eclipse", "shape": "moons3", "ring": Color(0.72, 0.3, 0.03), "ring2": Color(0.5, 0.22, 0.95), "bolt": Color(1.0, 0.62, 0.28), "event": "blood_moon", "hunt": true},
		# Frostfall (version 244): frost white and candle gold with snowflakes turning round the
		# ring; the Pass row's northern lights hanging off it; and the Krampus Hunt's WHITEOUT
		# prize, a blizzard whirling round it.
		"snowbound": {"name": "Snowbound", "fx": "snowflake", "ring": Color(0.86, 0.95, 1.0), "ring2": Color(1.0, 0.8, 0.42), "bolt": Color(0.92, 0.97, 1.0), "event": "frostfall"},
		"polar_night": {"name": "Northern Lights", "fx": "aurora", "ring": Color(0.55, 0.95, 1.0), "ring2": Color(0.3, 1.0, 0.5), "bolt": Color(0.6, 1.0, 0.8), "event": "frostfall", "passroad": true},
		"whiteout": {"name": "Whiteout", "fx": "whirl", "ring": Color(1.0, 1.0, 1.0), "ring2": Color(0.3, 0.85, 1.0), "bolt": Color(0.92, 0.98, 1.0), "event": "frostfall", "hunt": true},
		# Lantern Night: paper lanterns hung round the ring; the Pass row's dragon chasing its
		# pearl round it; and the Dragon Hunt's NEW YEAR prize, fireworks going off all round.
		"lanterns": {"name": "Lantern Light", "fx": "lantern", "ring": Color(1.0, 0.62, 0.22), "ring2": Color(1.0, 0.92, 0.62), "bolt": Color(1.0, 0.86, 0.55), "event": "lantern"},
		"jade_dragon": {"name": "Dragon Pearl", "fx": "dragon", "ring": Color(0.12, 0.85, 0.55), "ring2": Color(1.0, 0.86, 0.42), "bolt": Color(0.6, 1.0, 0.78), "event": "lantern", "passroad": true},
		"new_year": {"name": "New Year", "fx": "fireworks", "ring": Color(1.0, 0.36, 0.62), "ring2": Color(1.0, 0.85, 0.35), "bolt": Color(1.0, 0.8, 0.9), "event": "lantern", "hunt": true},
		"candle": {"name": "Candlelight", "fx": "flame", "shape": "clover", "ring": Color(1.0, 0.76, 0.32), "ring2": Color(1.0, 0.97, 0.88), "bolt": Color(1.0, 0.95, 0.8), "bazaar": 450},
		"sulfur": {"name": "Sulfur", "fx": "runes", "shape": "cog", "ring": Color(1.0, 0.93, 0.2), "ring2": Color(0.3, 0.5, 1.0), "bolt": Color(1.0, 1.0, 0.6), "bazaar": 450},
		"spectral": {"name": "Spectral", "fx": "runes", "shape": "broken", "ring": Color(0.75, 1.0, 0.62), "ring2": Color(1.0, 1.0, 1.0), "bolt": Color(0.85, 1.0, 0.8), "bazaar": 600},
		"sapphire": {"name": "Sapphire", "fx": "beads", "shape": "cross", "ring": Color(0.2, 0.45, 1.0), "ring2": Color(1.0, 0.82, 0.35), "bolt": Color(0.6, 0.8, 1.0), "bazaar": 600},
		# Crypt Race glows: Photon (white light with orchid lightning, version 232; it was the
		# blue of Azure and Sapphire), Afterburn (flame orange to jet blue).
		"photon": {"name": "Photon", "fx": "storm", "ring": Color(0.95, 0.95, 1.0), "ring2": Color(0.85, 0.4, 1.0), "bolt": Color(0.95, 0.85, 1.0), "race": 100},
		"afterburn": {"name": "Afterburn", "fx": "flame", "shape": "pinwheel", "ring": Color(1.0, 0.45, 0.08), "ring2": Color(0.3, 0.75, 1.0), "bolt": Color(1.0, 0.8, 0.45), "race": 800},
	},
	# Weapon finishes sold in the Bone Bazaar (version 172): the hero's grandest weapon in
	# polished gold, or in night-violet steel with stars in it.
	"hold": {
		"gilded": {"name": "Gilded arms", "finish": "gold", "bazaar": 900},
		"voidsteel": {"name": "Voidsteel arms", "finish": "void", "bazaar": 1300},
	},
	"aura": {
		"quickstep": {"name": "Hourglass", "ink": Color(1.0, 0.88, 0.35), "spark": Color(1.0, 0.95, 0.6), "motif": "quick", "feat": "rusher", "charm": {"form": "shard", "pic": "hourglass", "move": "flip", "turn": "roll", "n": 3, "r": 0.92, "h": 1.25, "s": 0.46, "v": 1.1}},   # (Dec 13 fix 5: was gold feathers, Duskblade's in another colour)
		"arcane": {"name": "Grimoire", "ink": Color(0.3, 0.75, 1.0), "ink2": Color(0.6, 0.95, 1.0), "spark": Color(0.6, 0.9, 1.0), "motif": "arcane", "feat": "specialist", "piece": "grimoire", "charm": {}},   # (re-score 2 fix 5, the critics: "closed blue books read as UI cards, the same orbit as Hourglass"; "one big open tome floating behind the head, pages flapping, runes rising": PrizePiece.grimoire)   # (Dec 13 fix 5: was Arcane, Archmage's rune stones again)
		"stormcaller": {"name": "Stormcaller", "ink": Color(0.4, 0.68, 1.0), "ink2": Color(1.0, 0.9, 0.35), "spark": Color(1.0, 0.92, 0.5), "motif": "storm", "feat": "chainlord", "piece": "storm", "charm": {}},   # (Dec 14 fix 5: one dark storm cloud striking the floor with yellow lightning; "no storm in any frame")
		"phantom": {"name": "Phantom", "ink": Color(0.45, 0.88, 1.0), "ink2": Color(0.3, 0.75, 1.0), "spark": Color(0.75, 0.97, 1.0), "motif": "souls", "feat": "perfectionist"},
		"sunflare": {"name": "Laurel", "ink": Color(1.0, 0.78, 0.26), "ink2": Color(1.0, 0.92, 0.58), "spark": Color(1.0, 0.88, 0.45), "motif": "laurel", "feat": "dailywin", "piece": "wreath", "charm": {}},   # (Dec 13 fix 5: the Daily winner's laurels; was Sunflare. Dec 14 fix 5: a gold laurel wreath worn round the head; green sprigs "read as wheat")
		"snowfall": {"name": "Lucky Clover", "ink": Color(0.35, 0.95, 0.45), "spark": Color(0.7, 1.0, 0.6), "motif": "clover", "drop": 3, "charm": {"form": "drop", "pic": "clover", "move": "fall", "n": 3, "r": 0.86, "h": 2.2, "s": 0.32, "v": 0.7, "spin": 0.3}},   # (re-score 2 fix 5: "almost hero-sized, gaudy": three, smaller)   # (Dec 13 fix 5: was Snowfall, the Snow Globe's snow again)
		"bubbles": {"name": "Bubbles", "ink": Color(0.35, 0.88, 1.0), "spark": Color(0.6, 0.95, 1.0), "motif": "bubbles", "drop": 3},
		"fireflies": {"name": "Fireflies", "ink": Color(0.85, 1.0, 0.3), "spark": Color(0.95, 1.0, 0.45), "motif": "fireflies", "drop": 3},
		# The set's crown jewel: a swarm of little bats circling the hero, and a blood moon on
		# the floor under them. (Dec 13 fix 5: "Blood Moon has no red moon": a great red moon
		# rises behind the head, and the colours are blood orange, not gold.)
		"blood_moon": {"name": "Bat Moon", "ink": Color(0.9, 0.36, 0.06), "ink2": Color(1.0, 0.7, 0.26), "spark": Color(1.0, 0.62, 0.2), "ring": Color(0.58, 0.34, 0.07), "emblem_sym": true,   # (Re-score 2 repair, all 8 critics: the red ring and red floor circles "read as enemy danger telegraphs": red stays on the moon alone; the ring dark amber, the sparks embers, crescents on the floor, not red discs)
			 "motif": "bats", "shine": true, "event": "blood_moon", "charm": {"form": "sun", "pic": "blood_moon", "move": "halo", "n": 1, "r": 0.0, "h": 1.95, "s": 1.0, "v": 1.0, "spin": 0.02, "run_lift": 0.35, "back": 0.35}},   # (Dec 14 fix 4: higher and further back, deep crimson, no rose light)
		"silver_moon": {"name": "Crescent Light", "ink": Color(0.72, 0.82, 1.0), "ink2": Color(0.95, 0.97, 1.0), "spark": Color(0.85, 0.92, 1.0), "motif": "moonlight", "shine": true, "event": "blood_moon", "passroad": true, "charm": {"form": "crescent", "pic": "silver_moon", "move": "halo", "n": 1, "r": 0.0, "h": 1.95, "s": 1.0, "v": 1.0, "spin": 0.0, "run_lift": 0.35, "back": 0.35}},   # (Dec 14 fix 5: one great silver crescent behind the head and silver bats, the Blood Moon's night twin; its crescents were Nightshade's)
		# Frostfall (version 244): a snow globe round the hero (snowflakes swirling in a glass
		# dome on a gold base, a snowflake on the floor), and the Pass row's northern lights
		# hanging round them under a compass star.
		"snow_globe": {"name": "Snow Globe", "ink": Color(0.78, 0.9, 1.0), "ink2": Color(1.0, 0.82, 0.45), "spark": Color(1.0, 1.0, 1.0), "motif": "globe", "shine": true, "event": "frostfall"},
		"polar_night": {"name": "Sky Ribbons", "ink": Color(0.3, 1.0, 0.7), "ink2": Color(0.68, 0.45, 1.0), "spark": Color(0.6, 1.0, 0.85), "motif": "aurora", "shine": true, "event": "frostfall", "passroad": true},
		# Lantern Night: a little paper dragon that dances round its owner, and the Pass row's
		# great dragon of jade light, rearing up behind them (LanternLooks).
		"paper_dragon": {"name": "Dragon Dance", "ink": Color(0.2, 0.85, 0.72), "ink2": Color(1.0, 0.85, 0.45), "spark": Color(1.0, 0.9, 0.6), "motif": "dance", "shine": true, "event": "lantern", "piece": "paper_dragon", "charm": {}, "no_shell": true, "alone": true},
		"jade_dragon": {"name": "Spirit Dragon", "ink": Color(0.1, 0.8, 0.5), "ink2": Color(0.75, 1.0, 0.7), "spark": Color(1.0, 0.9, 0.5), "motif": "jade", "shine": true, "event": "lantern", "passroad": true, "piece": "jade_dragon", "charm": {}, "no_shell": true, "alone": true},
		"wisp": {"name": "Coldfire Lanterns", "ink": Color(0.35, 0.75, 1.0), "ink2": Color(0.6, 1.0, 0.95), "spark": Color(0.6, 0.9, 1.0), "motif": "wisp", "bazaar": 1500},   # (v553: its own flame-spirits, LookFx.wisp_ring; it was the Fireflies drop aura in blue)
		"golden_souls": {"name": "Golden Souls", "ink": Color(1.0, 0.6, 0.2), "ink2": Color(1.0, 0.88, 0.5), "spark": Color(1.0, 0.8, 0.45), "motif": "skulls", "bazaar": 1500},   # (v582: a halo of gold skulls, LookFx.skull_halo; it was Phantom's souls in gold. Re-score 2 fix 5: amber soul-flames with ghost tails that gulp a soul on kills; pale cream read as bone skulls)
		# Crypt Race auras: a comet's tail of teal glints streaming behind the hero, and the Bone
		# King league's own, violet and gold, with the shine.
		# Version 660 (12-critic review of 633, fix 6: "Comet and Bone King Comet are the same
		# effect in two colours"; "Silver Moon ... a faint light column"): each its own charm.
		# The Comet's teal stars shoot up round the hero; the Bone King Comet wears a crown of
		# gold stars wheeling round the head; the Silver Moon is circled by silver crescents.
		"comet": {"name": "Comet", "ink": Color(1.0, 0.78, 0.32), "ink2": Color(1.0, 0.97, 0.84), "spark": Color(1.0, 0.9, 0.55), "motif": "comet", "race": 500, "piece": "comets", "charm": {}},   # (Dec 14 fix 5: three white-hot comets going round with long gold tails; falling in they looked like enemy shots, cyan on the Warden's teal)
		"bone_comet": {"name": "Crowned Comet", "ink": Color(0.36, 0.48, 1.0), "ink2": Color(1.0, 0.84, 0.4), "spark": Color(1.0, 0.88, 0.55), "motif": "comet", "shine": true, "race": 1400, "piece": "crowned_comet", "charm": {}},   # (Dec 14 fix 5: was Bone King Comet, "no bone and no king, Comet with another sprite": one great royal-blue comet with a gold crown riding its head)
		# Version 254 (whole-game review fix 14): the Bone Road's last prize, found nowhere else.
		# A chain of bone vertebrae circling the hero that burns gold, then red-hot, with the
		# run's Bone Chain (Fx.motif "bonechain").
		"bone_chain": {"name": "Bone Chain", "ink": Color(0.95, 0.88, 0.7), "ink2": Color(1.0, 0.45, 0.12), "spark": Color(1.0, 0.9, 0.7), "motif": "bonechain", "shine": true, "road": true},
	},
}
## Each hero's own head (hidden under a Skull Helm).
const HEAD_MESH := {"rogue": "Rogue_Head_Hooded", "knight": "Knight_Head", "barbarian": "Barbarian_Head", "mage": "Mage_Head", "warden": "Warden_Head_Hooded"}


static func extra(slot: String, key: String) -> Dictionary:
	return EXTRA.get(slot, {}).get(key, {})


## The order each hero's looks are unlocked in: three for each Mastery level from 2 to 10
## (27 each), the grandest last. [slot, key].
const ORDER := {
	"rogue": [["outfit", "crimson"], ["glow", "emerald"], ["hold", "knife"],
		["outfit", "forest"], ["head", "horns"], ["glow", "ember"],
		["outfit", "midnight"], ["hold", "heavy"], ["glow", "violet"],
		["outfit", "shadow"], ["head", "wizard"], ["glow", "frost"],
		["outfit", "ivory"], ["hold", "twin_knives"], ["glow", "lime"],
		["outfit", "rose"], ["head", "bear"], ["glow", "silver"],
		["outfit", "sea"], ["outfit", "ember"], ["outfit", "bone"],
		["outfit", "royal"], ["head", "helm"], ["head", "halo"],
		["glow", "gold"], ["outfit", "gold"], ["head", "crown"]],
	"knight": [["outfit", "midnight"], ["glow", "azure"], ["hold", "badge"],
		["outfit", "forest"], ["head", "bare"], ["glow", "ember"],
		["outfit", "ivory"], ["hold", "tower"], ["glow", "emerald"],
		["outfit", "shadow"], ["head", "horned_hat"], ["glow", "frost"],
		["outfit", "royal"], ["hold", "spike"], ["glow", "violet"],
		["outfit", "sea"], ["head", "bear"], ["glow", "silver"],
		["outfit", "ember"], ["hold", "twin_swords"], ["head", "wizard"],
		["outfit", "frost"], ["hold", "greatsword"], ["glow", "lime"],
		["outfit", "gold"], ["head", "halo"], ["head", "crown"]],
	"barbarian": [["outfit", "crimson"], ["glow", "ember"], ["hold", "tankard"],
		["outfit", "forest"], ["head", "bare"], ["glow", "azure"],
		["outfit", "midnight"], ["hold", "twin_axes"], ["glow", "gold"],
		["outfit", "ivory"], ["head", "horned_hat"], ["glow", "frost"],
		["outfit", "shadow"], ["hold", "axe_shield"], ["glow", "violet"],
		["outfit", "sea"], ["head", "helm"], ["glow", "silver"],
		["outfit", "ember"], ["head", "wizard"], ["outfit", "royal"],
		["outfit", "frost"], ["hold", "great_axe"], ["glow", "lime"],
		["outfit", "gold"], ["head", "halo"], ["head", "crown"]],
	"mage": [["outfit", "crimson"], ["glow", "frost"], ["hold", "wand"],
		["outfit", "forest"], ["head", "bare"], ["glow", "emerald"],
		["outfit", "midnight"], ["head", "shadow_hood"], ["glow", "ember"],
		["outfit", "ivory"], ["head", "horned_hat"], ["glow", "gold"],
		["outfit", "shadow"], ["hold", "open_tome"], ["glow", "azure"],
		["outfit", "sea"], ["hold", "tome"], ["glow", "silver"],
		["outfit", "rose"], ["head", "horns"], ["head", "bear"],
		["outfit", "ember"], ["outfit", "frost"], ["glow", "lime"],
		["outfit", "gold"], ["head", "halo"], ["head", "crown"]],
	"warden": [["outfit", "midnight"], ["glow", "frost"], ["hold", "heavy"],
		["outfit", "forest"], ["head", "horns"], ["glow", "ember"],
		["outfit", "crimson"], ["hold", "keys"], ["glow", "violet"],
		["outfit", "shadow"], ["head", "helm"], ["glow", "emerald"],
		["outfit", "ivory"], ["hold", "hook"], ["glow", "lime"],
		["outfit", "sea"], ["head", "bear"], ["glow", "silver"],
		["outfit", "rose"], ["hold", "twin"], ["outfit", "bone"],
		["outfit", "royal"], ["head", "wizard"], ["head", "halo"],
		["glow", "gold"], ["outfit", "gold"], ["head", "crown"]],
}
const PER_LEVEL := 3
## The Legend road (version 132): one look at each of these Mastery levels for every hero,
## besides each hero's own auras at 15 and 20 (AURAS). Levels 13 and 14 give the forged
## weapons (version 172).
const LEGEND := {11: ["glow", "diamond"], 12: ["outfit", "diamond"], 13: ["hold", "frostforged"], 14: ["hold", "emberforged"], 16: ["glow", "mythic"],
	17: ["outfit", "mythic"], 18: ["glow", "legend"], 19: ["outfit", "legend"]}


## (Build 966: made once a hero and kept. Counting the NEW looks made this list again
## for every look a Mastery level gives, 60 ms on each title, end screen and look put on.)
static var _items := {}
static var _item_levels := {}   # hero -> "slot/key" -> level

## Every look of hero `id`: [{slot, key, name, level}], the plain one of each slot (level 1)
## first. Read only.
static func items(id: String) -> Array:
	if not _items.has(id):
		var made := _make_items(id)
		var lv := {}
		for it: Dictionary in made:
			it.make_read_only()
			var k := "%s/%s" % [it.slot, it.key]
			if not lv.has(k):
				lv[k] = int(it.level)
		made.make_read_only()
		_items[id] = made
		_item_levels[id] = lv
	return _items[id]


static func _make_items(id: String) -> Array:
	var out := []
	for slot: String in SLOTS:
		out.append({"slot": slot, "key": "", "name": item_name(id, slot, ""), "level": 1})
	var order: Array = ORDER.get(id, [])
	for i in order.size():
		var slot: String = order[i][0]
		var key: String = order[i][1]
		out.append({"slot": slot, "key": key, "name": item_name(id, slot, key), "level": 2 + i / PER_LEVEL})
	for lv: int in LEGEND:
		var it: Array = LEGEND[lv]
		out.append({"slot": it[0], "key": it[1], "name": item_name(id, it[0], it[1]), "level": lv})
	var auras: Dictionary = AURAS.get(id, {})
	for key: String in auras:
		out.append({"slot": "aura", "key": key, "name": auras[key].name, "level": int(auras[key].level), "only": true})
	for slot: String in EXTRA:
		for key: String in EXTRA[slot]:
			var e: Dictionary = EXTRA[slot][key]
			var it := {"slot": slot, "key": key, "name": item_name(id, slot, key), "level": 1}
			if e.has("feat"):
				it.feat = e.feat
			elif e.has("event"):
				it.event = e.event
			elif e.has("light"):
				it.light = e.light
			elif e.has("bazaar"):
				it.bazaar = int(e.bazaar)
			elif e.has("race"):
				it.race = int(e.race)
			elif e.has("road"):
				it.road = true
			else:
				it.drop = int(e.drop)
			out.append(it)
	for slot: String in PASS_SLOTS:
		out.append({"slot": slot, "key": pass_key(slot), "name": item_name(id, slot, pass_key(slot)), "level": 1, "pass": true})
	return out


## A Mastery look (not a Crypt King, Feat or Bone Drop look).
static func is_mastery(it: Dictionary) -> bool:
	return it.key != "" and not it.get("pass", false) and not is_special(it)


## A Feat, Bone Drop, event or Bone Bazaar look: won or bought, not a Mastery level.
static func is_special(it: Dictionary) -> bool:
	return it.has("feat") or it.has("drop") or it.has("event") or it.has("light") or it.has("bazaar") or it.has("race") or it.has("road")


## How much there is to a glow's ring (LookFx.set_ring): 0 a Mastery glow, 1 a Feat, Bone
## Drop or Bazaar glow, 2 a Legend road, Crypt Race, event or Crypt King glow.
## The Barbarian's tunic is the big block of his chest. Given an outfit's trim colour it
## became a yellow bib on every gold-trimmed outfit, so it takes a brighter shade of the
## main colour with only a touch of the trim.
## Red or pink (the colour of danger in this game, kept off the heroes' looks).
static func _reddish(c: Color) -> bool:
	return c.s > 0.45 and c.v > 0.25 and (c.h < 0.045 or c.h > 0.9)


static func _tunic(main: Color, trim: Color) -> Color:
	return main.lerp(trim, 0.22)


static func glow_tier(glow: Dictionary) -> int:
	if glow.get("pass", false) or glow.has("race") or glow.has("event") or (glow.has("ring2") and not is_special(glow)):
		return 2
	return 1 if is_special(glow) else 0


## The slots the Crypt King set fills, and each look's key ("crypt", "crypt_crown"...).
const PASS_SLOTS := ["outfit", "head", "hold", "glow", "aura"]

static func pass_key(slot: String) -> String:
	return "crypt_crown" if slot == "head" else ("crypt_king" if slot == "aura" else PASS_KEY)


static func is_pass(key: String) -> bool:
	return key.begins_with(PASS_KEY)


## Dec 20 2026 (the outfit fix: "recolours become free colour choices"): the 12 plain
## Mastery colours are the hero's own garb dyed, not outfits, so every hero may wear them from
## the start. Their Mastery levels pay coins instead (HeroMastery.level_rewards); the printed
## prizes (Feats, Diamond and Mythic, Bone Drop, Bazaar, Race) stay earned.
const FREE_COLOURS := ["crimson", "forest", "midnight", "ivory", "shadow", "royal", "ember", "frost", "rose", "sea", "gold", "bone"]


static func is_free(slot: String, key: String) -> bool:
	return slot == "outfit" and key in FREE_COLOURS


## Whether hero `id` may wear `key` in `slot`: a Mastery look once its level is reached, a
## Crypt King look with the Crypt Pass.
static func has_look(cfg: ConfigFile, id: String, slot: String, key: String) -> bool:
	if key == "" or is_free(slot, key) or (slot == "head" and key == OWN_HEAD):
		return true
	if is_pass(key):
		return pass_key(slot) == key and Store.owned(cfg)
	var e := extra(slot, key)
	if e.has("feat"):
		return Feats.done(cfg, e.feat)
	if e.has("drop"):
		return Drops.has_look(cfg, slot, key)
	if e.has("bazaar"):
		return Bazaar.owns(cfg, slot, key)
	if e.has("race"):
		return Race.has_look(cfg, slot, key)
	if e.has("road"):
		return BoneRoad.has_prize(cfg)
	if e.has("light"):
		return LightEvents.has_look(cfg, slot, key)
	if e.has("event"):
		# v220 (v219 review): the Silver Moon set from the Pass row goes with the Pass (a
		# refund used to leave it on).
		return Events.has_look(cfg, slot, key) and (not e.get("passroad", false) or Store.owned(cfg))
	return item_level(id, slot, key) <= HeroMastery.level(cfg, id)


## The looks hero `id` gets at Mastery level `lv`.
static func level_items(id: String, lv: int) -> Array:
	return items(id).filter(func(it: Dictionary) -> bool: return it.level == lv and is_mastery(it) and not is_free(str(it.slot), str(it.key)))


## How many free colours hero `id`'s Mastery level `lv` used to give (it pays coins for them).
static func free_at(id: String, lv: int) -> int:
	return items(id).filter(func(it: Dictionary) -> bool: return it.level == lv and is_mastery(it) and is_free(str(it.slot), str(it.key))).size()


## v496 (review of 489, fix 7): the weapon looks were named "... arms", which read as
## limbs. Each is named by the weapon it is on that hero (a Gilded hammer, a Voidsteel scythe).
const ARMS_WORD := {
	"gold": {"rogue": "crossbow", "knight": "hammer", "barbarian": "mace", "mage": "staff", "warden": "chain"},
	"void": {"rogue": "crossbow", "knight": "blade", "barbarian": "axe", "mage": "scythe", "warden": "chain"},
	"crypt": {"rogue": "bow", "knight": "blade", "barbarian": "axe", "mage": "staff", "warden": "chain"},
}

static func item_name(id: String, slot: String, key: String) -> String:
	var n := _item_name(id, slot, key)
	if slot == "hold" and n.ends_with(" arms"):
		var h: Dictionary = PASS_HOLD if is_pass(key) else HOLDS.get(id, {}).get(key, extra(slot, key))
		n = n.trim_suffix(" arms") + " " + str(ARMS_WORD.get(str(h.get("finish", "")), {}).get(id, "weapon"))
	return n


static func _item_name(id: String, slot: String, key: String) -> String:
	if key == "" or (slot == "head" and key == OWN_HEAD):
		return "No aura" if slot == "aura" else "Classic"
	if is_pass(key):
		return str({"outfit": PASS_OUTFIT, "head": PASS_HEAD, "hold": PASS_HOLD, "glow": PASS_GLOW, "aura": PASS_AURA}.get(slot, {}).get("name", key))
	if not extra(slot, key).is_empty():
		return extra(slot, key).name
	match slot:
		"outfit":
			return OUTFITS.get(key, {}).get("name", key)
		"head":
			return HEADS.get(key, {}).get("name", key)
		"hold":
			return HOLDS.get(id, {}).get(key, {}).get("name", key)
		"glow":
			return GLOWS.get(key, {}).get("name", key)
		"aura":
			return AURAS.get(id, {}).get(key, {}).get("name", key)
	return key


## "Crimson outfit", "Crown", "Ember glow".
static func item_label(id: String, slot: String, key: String) -> String:
	var n := item_name(id, slot, key)
	match slot:
		"outfit":
			# (40-critic review of 766, fix 5: a recolour of the hero's own garb is a dye,
			# in the unlock pop-ups too, not an "outfit")
			if is_dye(id, slot, key):
				return n.trim_suffix(" Garb") + " dye"
			# (v536, review of 519 fix 8: outfits that share a glow's or aura's name are
			# "... Garb", so a Style row never shows two tiles both called "Legend")
			return n if n.ends_with(" Garb") else n + " outfit"
		"glow":
			return n + " glow"
		"aura":
			if is_pass(key) or not extra(slot, key).is_empty():
				return n + " aura"
			return n if key == "" else n + " aura (%s only)" % str(Heroes.get_hero(id).title)
	return n


static func item_level(id: String, slot: String, key: String) -> int:
	if key == "" or is_pass(key) or not extra(slot, key).is_empty():
		return 1
	items(id)   # (makes _item_levels)
	return int((_item_levels[id] as Dictionary).get("%s/%s" % [slot, key], 99))


# ---------------------------------------------------------------- what's worn

## The look hero `id` wears in `slot` ("" = Classic). A look that isn't unlocked (an edited
## save) is worn as Classic.
## The test robot's `outfit=KEY` (autoplay.gd, version 353): every hero wears it.
static var robot_outfit := ""
## (Dec 9 cosmetic look-over: `look=glow:mirage,aura:comet`, any slot, every hero.)
static var robot_looks := {}


static func worn(cfg: ConfigFile, id: String, slot: String) -> String:
	if slot == "outfit" and robot_outfit != "":
		return robot_outfit
	if robot_looks.has(slot):
		return str(robot_looks[slot])
	var key := str(cfg.get_value(SECTION, "%s_%s" % [id, slot], ""))
	if not has_look(cfg, id, slot, key):
		return ""   # (a Crypt King look after a refund, too)
	return key


static func picks(cfg: ConfigFile, id: String) -> Dictionary:
	var out := {}
	for slot: String in SLOTS:
		out[slot] = worn(cfg, id, slot)
	if out.head == OWN_HEAD and not OUTFIT_HEAD.has(out.outfit):
		out.head = ""   # (the hero's own head is just Classic when the outfit has none)
	return out


## (Build 958: "what the card shows is what you get") Putting on a costume that has a head of its
## own puts on all of it: a hat worn before comes off. (It used to stay on, so with the Storm Halo
## worn every costume came without its helmet.) Another head can go on it after, on the HEAD tab.
static func wear(cfg: ConfigFile, id: String, slot: String, key: String) -> void:
	cfg.set_value(SECTION, "%s_%s" % [id, slot], key)
	if slot == "outfit" and OUTFIT_HEAD.has(key):
		cfg.set_value(SECTION, "%s_head" % id, "")


## The picks `p` with look `key` tried on in `slot`, by the same rule as wear().
static func with_look(p: Dictionary, slot: String, key: String) -> Dictionary:
	var q := p.duplicate()
	q[slot] = key
	if slot == "outfit" and OUTFIT_HEAD.has(key):
		q["head"] = ""
	return q


## The name of what is on the head with the picks `p`: "Classic", or the costume's own helmet.
static func head_name(id: String, p: Dictionary) -> String:
	var key := str(p.get("head", ""))
	if key == "" and OUTFIT_HEAD.has(str(p.get("outfit", ""))):
		return str(OUTFIT_HEAD[str(p.outfit)].name)
	return item_name(id, "head", key)


## Version 185: which looks are NEW is kept look by look ("seen_keys" in the save), for
## every way a look is won (Mastery, Feats, Bone Drops, the Bazaar, the Crypt Race, events
## and the Crypt Pass). Before, only Mastery looks counted, and the count was wiped the
## moment the Style screen opened, with nothing on the cards to say which looks were new.
## A look every hero can wear is kept once ("head/antlers"); a Mastery look per hero
## ("rogue/outfit/crimson").
static func _seen_id(id: String, it: Dictionary) -> String:
	if is_special(it) or it.get("pass", false):
		return "%s/%s" % [it.slot, it.key]
	return "%s/%s/%s" % [id, it.slot, it.key]


## The looks seen so far. A save from before version 185 starts with every look it owns as
## seen, but for the Mastery looks the old count still called new.
static func _seen(cfg: ConfigFile) -> Dictionary:
	var out := {}
	if cfg.has_section_key(SECTION, "seen_keys"):
		for k in cfg.get_value(SECTION, "seen_keys", []):
			out[str(k)] = true
		return out
	for h: Dictionary in Heroes.LIST:
		var id: String = h.id
		var seen_lv := int(cfg.get_value(SECTION, id + "_seen", 1))
		for it: Dictionary in items(id):
			if it.key == "" or not has_look(cfg, id, it.slot, it.key):
				continue
			if is_mastery(it) and int(it.level) > seen_lv:
				continue
			out[_seen_id(id, it)] = true
	return out


## Writes the first "seen_keys" into an older save. True when `cfg` changed (save it).
static func migrate_seen(cfg: ConfigFile) -> bool:
	if cfg.has_section_key(SECTION, "seen_keys"):
		return false
	cfg.set_value(SECTION, "seen_keys", _seen(cfg).keys())
	return true


## (40-critic review of 766, fix 5: ""Bare head" and "No aura" are counted as new looks"): a
## look that takes something off rather than putting something on. It is never new.
static func is_blank(it: Dictionary) -> bool:
	return str(it.key) == "" or (str(it.slot) == "head" and str(it.key) in ["bare", OWN_HEAD])


## (40-critic review of 766, fix 5: "the NEW tab still calls recolours OUTFIT"): an outfit
## that is the hero's own garb in another colour, with no sculpt of its own, is a dye. With no
## hero (`id` ""), a dye on every hero.
static func is_dye(id: String, slot: String, key: String) -> bool:
	if slot != "outfit" or key == "":
		return false
	if id != "":
		return not HeroSculpt.has_outfit(id, key)
	for h: Dictionary in Heroes.LIST:
		if HeroSculpt.has_outfit(str(h.id), key):
			return false
	return true


## The looks hero `id` owns and hasn't been shown on the Style screen yet.
static func new_looks(cfg: ConfigFile, id: String) -> Array:
	var seen := _seen(cfg)
	var out := []
	for it: Dictionary in items(id):
		if not is_blank(it) and not is_free(str(it.slot), str(it.key)) and not seen.has(_seen_id(id, it)) and has_look(cfg, id, it.slot, it.key):
			out.append(it)
	return out


## How many cards hero `id`'s new looks make on the NEW tab: new dyes fold into one card.
static func new_cards(looks: Array, id: String) -> int:
	var n := 0
	var dye := false
	for it: Dictionary in looks:
		if is_dye(id, str(it.slot), str(it.key)):
			dye = true
		else:
			n += 1
	return n + (1 if dye else 0)


## How many different new looks the unlocked heroes have between them. A look every hero
## can wear counts once (it was counted once per hero: one Bone Drop look read "4 NEW LOOKS").
static func new_count_all(cfg: ConfigFile) -> int:
	var seen := _seen(cfg)
	var fresh := {}
	for h: Dictionary in Heroes.LIST:
		if not Heroes.unlocked(cfg, h.id):
			continue
		for it: Dictionary in items(h.id):
			var k := _seen_id(h.id, it)
			if not is_blank(it) and not is_free(str(it.slot), str(it.key)) and not seen.has(k) and has_look(cfg, h.id, it.slot, it.key):
				# (766 review fix 5: a hero's new dyes are one card on the NEW tab, so one look here)
				fresh["%s/dyes" % h.id if is_dye(h.id, it.slot, it.key) else k] = true
	return fresh.size()


## How many new looks hero `id` has (the STYLE button, the NEW LOOKS tags).
static func unseen(cfg: ConfigFile, id: String) -> int:
	return new_cards(new_looks(cfg, id), id)


## Hero `id`'s Style screen has shown its new looks: they are new no longer.
static func mark_seen(cfg: ConfigFile, id: String) -> void:
	var seen := _seen(cfg)
	for it: Dictionary in new_looks(cfg, id):
		seen[_seen_id(id, it)] = true
	cfg.set_value(SECTION, "seen_keys", seen.keys())
	cfg.set_value(SECTION, id + "_seen", HeroMastery.level(cfg, id))
	cfg.set_value(SECTION, id + "_auras_seen", true)
	cfg.set_value(SECTION, id + "_holds_seen", true)


## `def` (an entry of Heroes.LIST) as this player has dressed them.
static func styled(cfg: ConfigFile, def: Dictionary) -> Dictionary:
	# Version 312: the Legend Vault's looks (legends.gd) are worn by every hero.
	var legend := Legends.worn(cfg)
	if Curses.mastery(cfg, def.id) >= Curses.HEX_LEVEL and str(legend.get("steps", "")) == "":
		legend = legend.duplicate()
		legend.steps = "hex_steps"   # (hard-pass fix 7a: the Curse Level 15 prize, this hero's own)
	var d := dressed(def, grand_head(picks(cfg, def.id), legend))
	if not legend.is_empty():
		d.style.legend = legend
		crown_grand(d, legend)
	return d


## Version 315: a Legend Vault grand set brings its own crown, so the hero's own head look
## comes off for it: the picks with no head look (the class hat comes back, see crown_grand).
static func grand_head(p: Dictionary, legend: Dictionary) -> Dictionary:
	if str(legend.get("grand", "")) == "":
		return p
	var q := p.duplicate()
	q.head = ""
	return q


## ... and the grand set's crown on the bare head, in the class hat's place.
static func crown_grand(d: Dictionary, legend: Dictionary) -> void:
	var g := str(legend.get("grand", ""))
	if g == "":
		return
	var id := str(d.style.id)
	if OWN_HAT.has(id):
		d.style.hide.append(OWN_HAT[id])
	d.style.hat = false
	d.style.extras = [g + "_crown"]


## `def` in the looks `p` ({slot: key}): its glow colours, and a "style" for the model.
static func dressed(def: Dictionary, p: Dictionary) -> Dictionary:
	var d := def.duplicate()
	var id: String = def.id
	var glow: Dictionary = PASS_GLOW if is_pass(p.get("glow", "")) else GLOWS.get(p.get("glow", ""), extra("glow", p.get("glow", "")))
	if not glow.is_empty():
		d.ring = glow.ring
		d.ring_fx = str(glow.get("fx", "flow")) + ":" + str(glow.get("shape", ""))
		d.ring_tier = glow_tier(glow)
		d.bolt_color = glow.bolt
		d.glow_on = true   # (Dec 16 fix 5: its light rises round the hero too, Fx.glow_trail)
		# Feat, Bone Drop and Pass glows shine brighter and wider on the hero's edges, so the
		# player can see what they won (version 119: the Eclipse reveal showed a faint rim).
		if is_special(glow) or is_pass(p.get("glow", "")):
			d.rim_strong = true
		if glow.has("ring2"):
			# A Legend road glow shimmers between two colours; a little stronger than a plain
			# glow but not the wide Feat rim (with the bright Legend outfits it hid the hero).
			d.ring2 = glow.ring2
			d.rim_legend = true
	var style := {"id": id, "hide": [], "show": [], "borrow": [], "extras": []}
	var outfit: Dictionary = OUTFITS.get(p.get("outfit", ""), {})
	var xo := extra("outfit", p.get("outfit", ""))
	if not xo.is_empty():
		# The Knight is mostly armour (his "b"): it takes the main colour, his cloth the trim.
		style.outfit = {"a": xo.b, "b": xo.a, "pat": int(xo.pat)} if id == "knight" else {"a": xo.a, "b": xo.b, "pat": int(xo.pat)}
		if id == "barbarian":
			style.outfit.b = _tunic(xo.a.lightened(0.2), xo.b)
		if xo.get("own", false):
			style.outfit.own = true
			style.outfit.own_a = xo.a
			style.outfit.own_b = xo.b
		style.outfit.key = str(p.get("outfit", ""))   # its own shapes too (v445, OutfitShapes.MORE)
	elif is_pass(p.get("outfit", "")):
		var on: String = PASS_OUTFIT.gold_on.get(id, "a")
		style.outfit = {"a": PASS_OUTFIT.gold if on == "a" else PASS_OUTFIT.obsidian,
			"b": PASS_OUTFIT.gold if on == "b" else PASS_OUTFIT.obsidian, "gold": on}
		style.outfit.cut = "crypt"   # (v397: cut for each hero, OutfitShapes.CUTS)
	elif not outfit.is_empty():
		var b = outfit.get("b")
		if id == "knight":
			b = outfit.get("armor")
		elif id == "rogue" or id == "warden":
			b = outfit.get("leather")
		elif id == "barbarian":
			b = _tunic(outfit.get("armor", outfit.a.lightened(0.2)), outfit.b)
		style.outfit = {"a": outfit.a, "b": b}
		if outfit.has("pat"):
			style.outfit.pat = int(outfit.pat)
		style.outfit.key = str(p.get("outfit", ""))   # its own shapes (outfit_shapes.gd, v353)
	var head: Dictionary = PASS_HEAD if is_pass(p.get("head", "")) else HEADS.get(p.get("head", ""), extra("head", p.get("head", "")))
	if head.is_empty() and str(p.get("head", "")) != OWN_HEAD:   # (an outfit with a helmet of its own wears it, unless a head look is picked)
		head = OUTFIT_HEAD.get(str(p.get("outfit", "")), {})
	var has_hat := OWN_HAT.has(id)
	if not head.is_empty():
		if not head.get("hat", true) and OWN_HAT.has(id):
			style.hide.append(OWN_HAT[id])
			has_hat = false
		if head.has("borrow"):
			style.borrow.append(head.borrow)
			has_hat = true
		style.extras = head.get("extras", [])
		style.hide.append_array(head.get("hide", []))
		if head.get("hide_head", false) and HEAD_MESH.has(id):
			style.hide.append(HEAD_MESH[id])
	style.hat = has_hat
	style.eye = d.get("ring", Color(0.6, 0.8, 1.0))
	# How far a halo floats over the hat: high over a wizard's hat, just over a helmet.
	var wizard: bool = (id == "mage" and head.get("hat", true)) or p.get("head", "") == "wizard"
	# (Dec 8: the sculpted wizard hat is a quarter shorter than KayKit's; the halo floated
	# a hand's width over its tip)
	style.hat_h = (0.56 if HeroSculpt.on("mage") else 0.8) if wizard else 0.42
	var hold: Dictionary = HOLDS.get(id, {}).get(p.get("hold", ""), {})
	var xh := extra("hold", p.get("hold", ""))
	if is_pass(p.get("hold", "")):
		xh = PASS_HOLD
	if not xh.is_empty():
		hold = GRAND.get(id, {}).duplicate()
		hold.finish = xh.finish
	if not hold.is_empty():
		style.hide.append_array(hold.get("hide", []))
		style.show = hold.get("show", [])
	# The weapon's material (LookFx.weapon): its finish, and a worn Glow's colour running
	# along it (version 172: a Glow was only a ring and a faint edge light).
	style.finish = str(hold.get("finish", ""))
	style.arms = str(hold.get("arms", ""))   # v587: a plain hold's own weapon shape (ForgedArms)
	# v729: the end of the Warden's chain (WardenArms); (40-critic review of 759 fix 3: his
	# Classic chain ends in a jailer's manacle, no longer the Iron ball's spiked ball)
	style.chain = str(hold.get("chain", "cuff" if str(p.get("hold", "")) == "" else "ball"))
	# A pale outfit (ivory, bone, ghost white, polished gold) is close to white already: the
	# glow's line is softer on it, or the two add up to a white blob (version 175).
	if style.has("outfit"):
		var pale := 0.0
		for ch in ["a", "b"]:
			var oc = style.outfit.get(ch)
			if oc is Color:
				pale = maxf(pale, oc.v * (1.0 - oc.s * 0.8) * (1.0 if ch == ("b" if id == "knight" else "a") else 0.6))
		d.rim_soft = lerpf(1.0, 0.55, smoothstep(0.55, 0.9, pale))
		# (Version 188: the Crypt King outfit is obsidian veined with gold. Under the full
		# rim light and aura it bleached to a yellow-white blob in a run and hid itself.)
		if style.outfit.get("gold", "") != "":
			d.rim_soft = 0.45
		if int(style.outfit.get("pat", 0)) == 14:
			d.rim_soft = 0.5   # (v192) the Blood Moon outfit: its own aura washed it to brown
	if not glow.is_empty():
		style.enchant = glow.ring
	d.style = style
	var aura: Dictionary = PASS_AURA if is_pass(p.get("aura", "")) else AURAS.get(id, {}).get(p.get("aura", ""), extra("aura", p.get("aura", "")))
	if not aura.is_empty():
		d.aura = aura.duplicate()
		d.aura.soft = float(d.get("rim_soft", 1.0))   # a fainter column of light on a pale outfit
		if not d.aura.has("motif"):
			d.aura.motif = MOTIFS.get(id, "wisps")
		if glow.is_empty():
			d.ring_aura = true   # (Dec 14 fix 3: no Glow worn, so the ring at the feet is the aura's, feet_ring)
	return d


## (Dec 14 aura re-score fix 3) The ring at the hero's feet, [colour, second colour or null]:
## the Glow's, or with no Glow worn, the aura's own. The critics read that ring as the aura's
## ("tint the floor ring blue", "green charms on the green ring"), and it was the hero's colour.
## (Re-score 3 fix 1, the critics: "the ring is the same gold the Knight has with no aura on:
## it looks like nothing is equipped"; Lucky Clover on the Barbarian's green, Lockdown on the
## Warden's teal.) An aura's ring whose hue sits within RING_NEAR of the hero's own ring is
## turned RING_AWAY from it, never into the pinks and reds that mean danger.
const RING_NEAR := 0.1
const RING_AWAY := 0.13
static func feet_ring(d: Dictionary) -> Array:
	if d.get("ring_aura", false) and d.has("aura"):
		return [ring_apart(Color(d.aura.get("ring", d.aura.get("ink", d.ring))), Color(d.ring)), null]
	return [Color(d.ring), d.get("ring2")]


static func ring_apart(c: Color, own: Color) -> Color:
	if c.s < 0.3 or own.s < 0.3:
		return c
	var dh := wrapf(c.h - own.h, -0.5, 0.5)
	if absf(dh) >= RING_NEAR:
		return c
	var way := 1.0 if dh >= 0.0 else -1.0
	if own.h < 0.2 and dh < 0.04:
		way = -1.0   # (a gold, an orange or a yellow on the Knight's gold: deep orange, not a lime green)
	var h := fposmod(own.h + RING_AWAY * way, 1.0)
	if _danger_hue(h):
		h = 0.05 if own.h < 0.2 else fposmod(own.h - RING_AWAY * way, 1.0)   # (a warm ring goes deep orange)
	return Color.from_hsv(h, maxf(c.s, 0.75), maxf(c.v, 0.9), c.a)


static func _danger_hue(h: float) -> bool:   # (magenta to red)
	return h > 0.78 or h < 0.04


## An aura's colour right now (`t` in seconds): for the dash trail and the Style screen's
## swatch.
## (Dec 13 aura fix 5: one main colour, pulsing a little lighter. Running it into "ink2"
## put pink between violet and gold: Shadow King, Bone King Comet, Bone Chain.)
static func aura_ink(aura: Dictionary, t := 0.0) -> Color:
	var ink: Color = aura.get("ink", Color.WHITE)
	return ink.lerp(Color.WHITE, 0.22 * (0.5 + 0.5 * sin(t * 3.0)))


## How much bigger than the model's own a hero's weapons are drawn (version 175).
const WEAPON_SIZE := 1.25
## (In a run, by hero: the Rogue's crossbow and the Mage's wand and books are small things,
## the Knight's greatsword is already long.)
## (Version 204: the Rogue's 2.1, times the crossbow's own 1.5-1.7 below, drew the crossbow
## about three times its size in a run: wider than the Rogue, right in front of him, hiding
## the skeletons and arrows coming at him. Found in real run pictures; the Style screen and
## the grey test stage use the smaller pedestal size, so they never showed it. Now 2x like
## the Mage: it shows ahead of the Rogue when he shoots and tucks in at rest.)
const WEAPON_SIZE_RUN := {"rogue": 2.0, "knight": 1.5, "barbarian": 1.6, "mage": 2.0, "warden": 1.6}
## Version 181: in a run some weapons need more again (the crossbows sit tight against the
## Rogue and the wand under the Mage's hat brim) and the long knives less. (Version 204: the
## crossbows no longer get more; see WEAPON_SIZE_RUN.)
## (Dec 20 second look-over, outside critic on close pictures in a room: Quill's wand at 4x
## "longer than she is tall, through her body"; the off-hand pieces "stuck straight out
## sideways, longer than the torso": Wren's knife, Sir Bram's second sword, Bjorn's second
## axe and tankard, Quill's books. The off hand now carries less, the wand 2.8x not 4x.)
const WEAPON_RUN_PART := {"1H_Crossbow": 1.0, "2H_Crossbow": 1.0, "1H_Wand": 1.4, "Knife": 0.8, "Knife_Offhand": 0.6,
	"1H_Sword_Offhand": 0.75, "1H_Axe_Offhand": 0.8, "Mug": 0.7, "Spellbook": 0.8, "Spellbook_open": 0.72}

static var _shaders := {}
static var _mats := {}


## Dresses a KayKit hero `model` (CharacterVisual) in `style`: {id, outfit: {a, b}, hide,
## show, borrow, extras, hat, hat_h} as made by dressed().
static func dress(model: Node3D, style: Dictionary) -> void:
	var id := str(style.get("id", ""))
	var skel := Art._find_skeleton(model)
	if skel == null or not CHANNELS.has(id):
		return
	# Parts shown, hidden, then borrowed.
	for part: String in style.get("show", []):
		var n := model.find_child(part, true, false) as Node3D
		if n:
			n.visible = true
	Art.hide_parts(model, style.get("hide", []))
	for part: Array in style.get("borrow", []):
		_borrow(skel, str(part[0]), str(part[1]), id, style)
	var outfit: Dictionary = style.get("outfit", {})
	if not outfit.is_empty():
		# (Dec 9: under an outfit sculpt the hat or helmet takes the outfit's plain colours;
		# the woven patterns were loud swirls next to the painted sculpt)
		var okey := str(outfit.get("key", "crypt" if str(outfit.get("cut", "")) == "crypt" else ""))
		var dye := outfit
		if HeroSculpt.has_outfit(id, okey):
			dye = outfit.duplicate()
			for k: String in ["pat", "own", "own_a", "own_b", "gold"]:
				dye.erase(k)
			if SCULPT_DYE.has(okey):
				dye.merge(SCULPT_DYE[okey], true)
			if SCULPT_DYE_HERO.get(okey, {}).has(id):
				dye.merge(SCULPT_DYE_HERO[okey][id], true)
		_recolour(skel, id, dye)
	elif HeroSculpt.on(id) and PLAIN_PART_DYE.has(id):
		# (round-3 fix 4: a KayKit part the sculpt keeps, in the sculpt's own colours)
		for part: String in PLAIN_PART_DYE[id]:
			var mi := skel.find_child(part, true, false) as MeshInstance3D
			var src := mi.mesh.surface_get_material(0) as BaseMaterial3D if mi and mi.mesh else null
			if src and src.albedo_texture:
				mi.material_override = _material(id, PLAIN_PART_DYE[id][part], src)
	var legend: Dictionary = style.get("legend", {})
	var wings := str(legend.get("wings", "")) != ""
	var winged := wings or str(legend.get("grand", "")) != ""   # (a grand set has its own mantle)
	if outfit.has("key"):   # version 353 (visual review fix 9): the outfit's own shapes
		OutfitShapes.dress(skel, str(outfit.key), wings, id, winged)
	elif str(outfit.get("cut", "")) == "crypt":   # (v634: the Crypt King's regalia, cut and shapes)
		OutfitShapes.dress(skel, "crypt", wings, id, winged)
	elif OutfitShapes.sculpt_of(skel) != "":   # (the classic look: nothing on a sculpt)
		OutfitShapes.strip(skel)
	else:   # (v397: the Crypt King set's cut for this hero, or none)
		OutfitShapes._cut(skel, id, str(outfit.get("cut", "")), winged)
	# Version 679 (review of 662, fix 4): the outfit's own outline on the Knight's helmet or
	# the Rogue's hood (none under a Legend grand set, which brings its own crown).
	var head_key := str(outfit.get("key", "crypt" if str(outfit.get("cut", "")) == "crypt" else ""))
	# (Dec 9: the outfits with a sculpt of their own swap the hero's body for it, undyed)
	for part in HeroSculpt.wear(skel, id, head_key):
		var worn := skel.find_child(part, true, false) as MeshInstance3D
		if worn:
			worn.material_override = null
	if not OutfitShapes.head_ok(OutfitShapes.sculpt_of(skel), head_key):
		head_key = ""   # (Dec 8: no stuck-on helmet/hood/hat pieces on the sculpts; fix 6a: only those checked)
	var piece := head_key if OutfitShapes.piece_ok(OutfitShapes.sculpt_of(skel), head_key) else ""
	OutfitHeads.dress(skel, "" if str(legend.get("grand", "")) != "" else piece, id)
	OutfitHeads.dress_hat(skel, "" if str(legend.get("grand", "")) != "" else head_key, id)   # (v680)
	# (Version 175: every weapon, with or without a finish or Glow. The weapon material gives
	# it a lit edge, and weapons are a quarter bigger: from the camera above they could not
	# be seen at all.)
	var cover = outfit.get("a") if outfit.get("a") is Color else CLASSIC_OUTFIT.get(id, Color(0.3, 0.22, 0.55))
	_arm(skel, str(style.get("finish", "")), style.get("enchant"), cover, float(style.get("weapon_size", WEAPON_SIZE)), str(style.get("arms", "")))
	if id == "warden":
		WardenArms.dress(skel, str(style.get("chain", "ball")), str(style.get("finish", "")), style.get("enchant"), float(style.get("weapon_size", WEAPON_SIZE)))
	for extra: String in style.get("extras", []):
		_extra(skel, id, extra, bool(style.get("hat", false)), float(style.get("hat_h", 0.45)), style)
	HeroTops.dress(skel, id, style)   # version 369: each hero's own top, seen from the run camera
	# Version 569 (review of 567, fix 1): the hero painted like the sculpted world, not plastic.
	Painted.apply(model, id, outfit.is_empty())


## Everything in the hero's hands takes the weapon material (LookFx.weapon).
static func _arm(skel: Skeleton3D, finish: String, glow: Variant, book: Variant = null, big := WEAPON_SIZE, arms := "") -> void:
	for c in skel.get_children():
		var att := c as BoneAttachment3D
		if att == null or not str(att.bone_name).begins_with("handslot"):
			continue
		for w in att.get_children():
			var mi := w as MeshInstance3D
			if mi and mi.mesh:
				var src := Art.base_material(mi.mesh.surface_get_material(0))
				if src and src.albedo_texture:
					mi.material_override = LookFx.weapon(src, finish, glow, book if str(mi.name).begins_with("Spellbook") else null)
				if str(mi.name) == "1H_Wand" and not mi.has_meta("big"):
					_wand_star(mi, glow if glow is Color else Color(0.6, 0.85, 1.0))
				if not mi.has_meta("big"):
					mi.set_meta("big", true)
					mi.scale *= big * (float(WEAPON_RUN_PART.get(str(mi.name), 1.0)) if big > WEAPON_SIZE else 1.0)
					if big > WEAPON_SIZE and str(mi.name) in ["2H_Staff", "1H_Wand"]:
						var stand := StandUp.new()
						stand.name = "StandUp"
						mi.add_child(stand)
					elif big > WEAPON_SIZE and str(mi.name) != "Mug":
						var tilt := WeaponTilt.new()
						tilt.name = "WeaponTilt"
						mi.add_child(tilt)
					if str(mi.name) == "Badge_Shield":
						_crest(mi, book if book is Color and not _reddish(book) else Color(0.18, 0.36, 0.8))
					elif str(mi.name) == "Mug":
						_tankard(mi, skel)
				# v228-231: forged, gilded and void weapons have their own shapes (last, so a
				# whole new weapon can hide what was added onto the one it replaces)
				ForgedArms.dress(mi, finish if finish != "" else arms)


## The Knight's crest shield (version 177) was a blank cream slab: it gets a crest on its
## face, a diamond in the outfit's colour with a gold boss at its heart.
static func _crest(shield: MeshInstance3D, col: Color) -> void:
	var box := shield.mesh.get_aabb()
	var face := Vector3(box.get_center().x, box.get_center().y + 0.04, box.end.z)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = col
	paint.roughness = 0.5
	paint.emission_enabled = true
	paint.emission = col
	paint.emission_energy_multiplier = 0.25
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.8, 0.32)
	gold.metallic = 0.7
	gold.roughness = 0.25
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.7, 0.22)
	gold.emission_energy_multiplier = 0.4
	for side: float in [1.0, -1.0]:   # both faces: the pedestal shows one, the run camera the other
		var at := Vector3(face.x, face.y, box.end.z if side > 0.0 else box.position.z)
		var d := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(0.4, 0.4, 0.04)
		d.mesh = dm
		d.material_override = paint
		d.position = at
		d.rotation.z = PI * 0.25
		d.scale = Vector3(1.0, 1.25, 1.0)
		shield.add_child(d)
		var b := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.1
		bm.height = 0.2
		bm.radial_segments = 10
		bm.rings = 5
		b.mesh = bm
		b.material_override = gold
		b.position = at + Vector3(0, 0, 0.02 * side)
		b.scale = Vector3(1, 1, 0.6)
		shield.add_child(b)
		for n: MeshInstance3D in [d, b]:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The Barbarian's tankard (version 177) sat in his axe hand, inside the axe, where nobody
## saw it. It moves to his free hand, grows, and gets a head of foam.
static func _tankard(mug: MeshInstance3D, skel: Skeleton3D) -> void:
	for c in skel.get_children():
		var att := c as BoneAttachment3D
		if att and str(att.bone_name) == "handslot.l" and mug.get_parent() != att:
			mug.get_parent().remove_child(mug)
			att.add_child(mug)
			mug.position = Vector3(0, 0.02, 0.05)
			break
	var box := mug.mesh.get_aabb()
	var foam := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.16
	fm.height = 0.2
	fm.radial_segments = 10
	fm.rings = 5
	foam.mesh = fm
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(1.0, 0.97, 0.88)
	white.roughness = 0.9
	white.emission_enabled = true
	white.emission = Color(1.0, 0.95, 0.8)
	white.emission_energy_multiplier = 0.3
	foam.material_override = white
	foam.position = Vector3(0, box.end.y - 0.02, 0)
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mug.add_child(foam)
	# (Dec 20 second look-over, outside critic: "the tankard lies on its side, mouth out,
	# like a rolling pin": the left hand's slot points along the forearm. It is held upright.)
	if mug.get_node_or_null("Upright") == null:
		var up := Upright.new()
		up.name = "Upright"
		mug.add_child(up)


## The Mage's wand (version 176): a star of light at its tip in the Glow's colour. The bare
## stick was the weakest thing a hero could hold.
static func _wand_star(wand: MeshInstance3D, col: Color) -> void:
	var box := wand.mesh.get_aabb()
	var axis := box.get_longest_axis_index()
	var lo := box.position[axis]
	var hi := box.end[axis]
	var tip := box.get_center()
	tip[axis] = hi if absf(hi) > absf(lo) else lo   # the end away from the hand
	var core := U.unlit(Color(col.lightened(0.5), 1.0))
	var halo := U.unlit(Color(col, 0.5), U.soft_circle()).duplicate() as StandardMaterial3D
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.billboard_keep_scale = true
	var s := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	sm.radial_segments = 10
	sm.rings = 5
	s.mesh = sm
	s.material_override = core
	s.position = tip
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wand.add_child(s)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	q.mesh = qm
	q.material_override = halo
	q.position = tip
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.set_meta("fx", true)
	wand.add_child(q)


## A part (hat, cape, weapon) from another hero's model, worn on this skeleton on the same
## bone (in the models they hang from the head, chest and hand bones). A hat made for a
## smaller head grows to fit (the Knight's head is the biggest: his head would poke through).
## The top of hero `id`'s head in the head bone's space (lower on a sculpted head).
static func head_top(id: String) -> float:
	return HeroSculpt.head_top(id) if HeroSculpt.on(id) else float(HEAD_TOP.get(id, 0.74))


static func _borrow(skel: Skeleton3D, model_key: String, part: String, id := "", style := {}) -> void:
	var p := _part(model_key, part)
	if p.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = p.mesh
	mi.material_override = p.material
	# Version 172: a borrowed wizard's hat is dyed to match its wearer (the outfit worn, or
	# the hero's own colour), not left the Mage's purple.
	if part == "Mage_Hat":
		var src := (p.mesh as Mesh).surface_get_material(0) as BaseMaterial3D
		var o: Dictionary = style.get("outfit", {})
		var cloth = o.get("b" if id == "knight" else "a")
		if o.get("gold", "") != "":
			cloth = PASS_OUTFIT.obsidian
		if cloth == null:
			cloth = CLASSIC_OUTFIT.get(id, Color(0.45, 0.4, 0.7))
		# (Version 182: never a red hat. The Knight's classic colour is red, and red is the
		# colour of danger in this game: a red cone on his head read as a warning.)
		if cloth is Color and _reddish(cloth):
			cloth = Color(0.2, 0.3, 0.7)
		if src and src.albedo_texture:
			var dye := {"a": cloth, "b": null}
			if o.has("pat"):
				dye.pat = o.pat
			mi.material_override = _material("mage", dye, src)
	# Version 176: a borrowed bear hat or knight's helm takes the outfit's colour too (they
	# stayed brown and grey over any outfit). With the Classic outfit they stay as made.
	if part in ["Barbarian_Hat", "Knight_Helmet"]:
		var src2 := (p.mesh as Mesh).surface_get_material(0) as BaseMaterial3D
		var o2: Dictionary = style.get("outfit", {})
		var c2 = o2.get("b" if id == "knight" else "a")
		if o2.get("gold", "") != "":
			c2 = PASS_OUTFIT.obsidian
		if c2 is Color and src2 and src2.albedo_texture:
			var dye2 := {"a": c2, "b": null} if part == "Barbarian_Hat" else {"a": null, "b": c2}
			if o2.has("pat"):
				dye2.pat = o2.pat
			mi.material_override = _material("barbarian" if part == "Barbarian_Hat" else "knight", dye2, src2)
	mi.name = "Borrowed_" + part
	mi.transform = p.transform
	var grow := head_top(id) / head_top(HeroSculpt.ID.get(model_key, model_key.to_lower()))
	if p.bone == "head" and grow > 1.01:
		mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * grow), Vector3.ZERO) * mi.transform
	if part == "Mage_Hat":
		# Version 175: a narrower brim on other heroes. On their bigger heads the hat was a
		# wide disc that hid the whole hero from the camera above.
		mi.transform = Transform3D(Basis.from_scale(Vector3(0.74, 0.92, 0.74)), Vector3.ZERO) * mi.transform
	_attachment(skel, p.bone).add_child(mi)


static var _parts := {}


## A part of another hero's model: its mesh, where it sits and on which bone. Looked up once
## (making a whole hero just to find a hat each time a hero appears is slow on a phone).
static func _part(model_key: String, part: String) -> Dictionary:
	var key := model_key + "/" + part
	if not _parts.has(key):
		var found := {}
		var scene := Art.get_model(model_key)
		if scene:
			var other := scene.instantiate()
			var src := other.find_child(part, true, false) as MeshInstance3D
			var holder := src.get_parent() as BoneAttachment3D if src else null
			if src and holder and src.mesh:
				found = {"mesh": src.mesh, "transform": src.transform, "bone": str(holder.bone_name), "material": src.material_override}
			other.free()
		_parts[key] = found
	return _parts[key]


## The bone attachment for `bone` (the model's own, or a new one).
static func _attachment(skel: Skeleton3D, bone: String) -> BoneAttachment3D:
	for c in skel.get_children():
		if c is BoneAttachment3D and (c as BoneAttachment3D).bone_name == bone:
			return c
	var att := BoneAttachment3D.new()
	skel.add_child(att)
	att.bone_name = bone
	return att


## (Dec 9) Under an outfit sculpt the hat, hood or helmet takes the sculpt's own main colours,
## picked off the painted sculpts (Blood Moon's are crimson, Tidecaller's sea teal).
const SCULPT_DYE := {
	"blood_moon": {"a": Color(0.22, 0.09, 0.22), "b": Color(1.0, 0.56, 0.24)},
	"tidecaller": {"a": Color(0.07, 0.42, 0.45), "b": Color(0.95, 0.75, 0.4)},
	"polar_night": {"a": Color(0.07, 0.11, 0.34), "b": Color(0.3, 0.95, 0.75)},
	"crypt": {"a": Color(0.16, 0.1, 0.22), "b": Color(1.0, 0.78, 0.3)},
	"legend": {"a": Color(0.9, 0.84, 0.7), "b": Color(1.0, 0.76, 0.28)},   # (Quill's Sunfire sculpt: ivory hat, gold band)
	"feast_lord": {"a": Color(0.15, 0.07, 0.34), "b": Color(1.0, 0.76, 0.32)},   # (grape velvet and gold)
	"hunt_master": {"a": Color(0.1, 0.24, 0.1), "b": Color(1.0, 0.72, 0.3)},   # (moss-green wool and gold thread)
	"yule_knit": {"a": Color(0.52, 0.06, 0.08), "b": Color(1.0, 0.95, 0.86)},
	# (Dec 20 sculpts) night blue and moon silver; sun gold and white-hot gold
	"silver_moon": {"a": Color(0.07, 0.13, 0.34), "b": Color(0.86, 0.9, 1.0)},
	"sunforged": {"a": Color(0.86, 0.56, 0.14), "b": Color(1.0, 0.82, 0.4)},
	# (Dec 23) the lion dancer's red silk and gold
	"jade_dragon": {"a": Color(0.03, 0.2, 0.17), "b": Color(1.0, 0.76, 0.3)},   # (night-green silk and gold)
	"lion_dance": {"a": Color(0.34, 0.045, 0.05), "b": Color(1.0, 0.74, 0.26)},
	# (the Bone Drop's three) olive rubber and violet; night violet and crystal; deep water
	"toxic": {"a": Color(0.16, 0.2, 0.09), "b": Color(0.42, 0.16, 0.6)},
	"prism": {"a": Color(0.12, 0.08, 0.26), "b": Color(0.45, 0.75, 1.0)},
	"abyssal": {"a": Color(0.03, 0.13, 0.2), "b": Color(0.2, 0.85, 0.85)},
	# (the Bazaar's two) a plague doctor's green coat and sickly glow; leaf green and violet petals
	"plaguebone": {"a": Color(0.1, 0.16, 0.08), "b": Color(0.8, 0.9, 0.25)},
	"nightbloom": {"a": Color(0.06, 0.24, 0.1), "b": Color(0.62, 0.3, 0.95)},
	# (the Feats' seven) old bone and hide; yeti fur and ice; basalt and pale fire; tattered teal;
	# a storm cloud and its bolt; black plate and blue fire; midnight silk and gold
	"bonecarved": {"a": Color(0.2, 0.13, 0.09), "b": Color(0.82, 0.7, 0.48)},
	"frostbite": {"a": Color(0.16, 0.32, 0.5), "b": Color(0.86, 0.94, 1.0)},
	"magma": {"a": Color(0.1, 0.11, 0.14), "b": Color(0.5, 0.9, 1.0)},
	"ghostwalk": {"a": Color(0.1, 0.24, 0.24), "b": Color(0.55, 0.95, 0.82)},
	"thunder": {"a": Color(0.2, 0.22, 0.32), "b": Color(1.0, 0.82, 0.25)},
	"shadowflame": {"a": Color(0.07, 0.08, 0.11), "b": Color(0.22, 0.45, 1.0)},
	"starweave": {"a": Color(0.1, 0.08, 0.28), "b": Color(0.95, 0.76, 0.32)},
	# (the Race Road's two) black and white racing with amber; midnight blue and light
	"pacesetter": {"a": Color(0.09, 0.1, 0.13), "b": Color(0.92, 0.94, 0.98)},
	"crystal_sprint": {"a": Color(0.06, 0.14, 0.32), "b": Color(0.3, 0.88, 1.0)},
}
## (Dec 20) the hat (or Wren's hood) colours of one hero's sculpt where they differ from the
## outfit's own: the Legend Garb sculpts of Bjorn, Wren and the Warden are black and gold, not
## Quill's ivory.
const SCULPT_DYE_HERO := {
	"legend": {
		"barbarian": {"a": Color(0.12, 0.11, 0.12), "b": Color(1.0, 0.76, 0.28)},
		"warden": {"a": Color(0.12, 0.11, 0.12), "b": Color(1.0, 0.76, 0.28)},
		"rogue": {"a": Color(0.06, 0.055, 0.065), "b": Color(1.0, 0.76, 0.28)},
	},
	# (Dec 20, Jesse: "the hood should be the same colour" as the outfit) Wren keeps her own
	# hood over the new sculpts, so it takes each sculpt's main cloth colour, measured from its
	# paint: near-black Legend Garb, bronze-gold Sunforged. (About
	# half the measured value: the dye scales the hood's own bright blue, Rogue_Body ref 0.36.)
	"sunforged": {"rogue": {"a": Color(0.31, 0.19, 0.07), "b": Color(1.0, 0.82, 0.4)}},
	# (Dec 23, double-check of build 954) under a costume's own helmet her hood is only its
	# lining: dyed the costume's full colour it shone round her face, bright red under the Yule
	# hat and royal blue in the wolf's jaws. The dark of each helmet's own inside.
	"silver_moon": {"rogue": {"a": Color(0.055, 0.065, 0.13), "b": Color(0.86, 0.9, 1.0)}},
	"polar_night": {"rogue": {"a": Color(0.03, 0.045, 0.14), "b": Color(0.3, 0.95, 0.75)}},
	"feast_lord": {"rogue": {"a": Color(0.05, 0.025, 0.12), "b": Color(1.0, 0.76, 0.32)}},
	"hunt_master": {"rogue": {"a": Color(0.03, 0.08, 0.035), "b": Color(1.0, 0.72, 0.3)}},
	"yule_knit": {"rogue": {"a": Color(0.025, 0.13, 0.07), "b": Color(1.0, 0.95, 0.86)}},   # (its cap is green inside)
	"blood_moon": {"rogue": {"a": Color(0.11, 0.045, 0.1), "b": Color(1.0, 0.56, 0.24)}},
	"frostbite": {"rogue": {"a": Color(0.075, 0.14, 0.21), "b": Color(0.86, 0.94, 1.0)}},
	"nightbloom": {"rogue": {"a": Color(0.03, 0.11, 0.05), "b": Color(0.62, 0.3, 0.95)}},
	"starweave": {"rogue": {"a": Color(0.05, 0.04, 0.13), "b": Color(0.95, 0.76, 0.32)}},
	"crystal_sprint": {"rogue": {"a": Color(0.03, 0.065, 0.15), "b": Color(0.3, 0.88, 1.0)}},
	"prism": {"rogue": {"a": Color(0.07, 0.045, 0.15), "b": Color(0.45, 0.75, 1.0)}},
}


## Round-3 review fix 4 (40 critics, build 791: "Quill's back is still hot pink, the same pink
## as the danger lines"): with no outfit on, the KayKit cape the sculpted Mage keeps showed its
## magenta lining, and from the run camera her back is mostly cape. In her own look it takes the
## deep violet of her sculpted robe (the trim channel; its purple stays as painted), and the
## robe's and hat's magenta trim turns periwinkle. Pink is only danger.
const PLAIN_PART_DYE := {"mage": {
	"Mage_Cape": {"b": Color(0.25, 0.2, 0.6)},   # (it renders warmer under the run lights)
	"Mage_Body": {"b": Color(0.6, 0.62, 1.0)},
	"Mage_Hat": {"b": Color(0.6, 0.62, 1.0)},
}}


static func _recolour(n: Node, id: String, outfit: Dictionary) -> void:
	var mi := n as MeshInstance3D
	if mi and str(mi.name).begins_with(PREFIX[id]) and mi.mesh:
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		if src and src.albedo_texture:
			# (The trim colour stays off the Rogue's face, where it's the colour of skin in shadow,
			# and the Barbarian's fur colours off his beard.)
			var o := outfit
			if str(mi.name).contains("Head") and id == "rogue":
				o = {"a": outfit.get("a"), "b": null}
				# Version 174: the hood keeps the outfit's pattern (it was left plain, and from
				# above in a run the hood is most of what you see of the Rogue).
				for k: String in ["pat", "gold", "own", "own_a", "own_b"]:
					if outfit.has(k):
						o[k] = outfit[k]
			if str(mi.name).contains("Head") and id == "barbarian":
				o = {}
			if str(mi.name) == OWN_HAT.get(id, "") and id in outfit.get("plain_hat", []):
				o = {}   # (Dec 11: the sculpt's design keeps the hero's own hat colours)
			# (v700: a sculpted bare head is skin, hair and eyes: no dye; the Rogue's hood
			# keeps its cloth colour above.)
			if str(mi.name).contains("Head") and id in ["knight", "mage"] and not HeroSculpt.channels(src.albedo_texture).is_empty():
				o = {}
			if not o.is_empty():
				mi.material_override = _material(id, o, src)
	for c in n.get_children():
		_recolour(c, id, outfit)


## One material per hero and outfit, shared by every copy of that hero.
static func _material(id: String, outfit: Dictionary, src: BaseMaterial3D) -> ShaderMaterial:
	# Capes are single sheets drawn from both sides: the copy must be too, or they vanish.
	var both := src.cull_mode == BaseMaterial3D.CULL_DISABLED
	# (v700: a sculpt's own paint has its own dye channels, HeroSculpt.CHANNELS)
	var sculpt := HeroSculpt.channels(src.albedo_texture)
	var key := "%s %s %s %s %s %s %s %s %s" % [id, outfit.get("a", null), outfit.get("b", null), both, outfit.get("gold", ""), outfit.get("pat", 0), outfit.get("own_a", ""), outfit.get("own_b", ""), src.albedo_texture.get_instance_id() if not sculpt.is_empty() else 0]
	if _mats.has(key):
		return _mats[key]
	# A plain recolour gets a short copy of the shader without the gold and pattern code:
	# every recoloured hero ran all of it before, which costs phones' GPUs even unused.
	# (Version 175: always the full shader. Every outfit has a pattern since version 172, so
	# the short copy was only left for a dyed wizard's hat, and nothing warmed it up.)
	var fancy := true
	var skey := "%s %s" % [both, fancy]
	if not _shaders.has(skey):
		var code := SHADER.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;" if both else "shader_type spatial;")
		code = Painted.outfit_code(code)   # v569: dyed outfits painted like the plain heroes
		if not fancy:
			var a := code.find("\t// <fancy>")
			var b := code.find("\t// </fancy>")
			code = code.substr(0, a) + code.substr(b + "\t// </fancy>".length())
		var sh := Shader.new()
		sh.code = code
		_shaders[skey] = sh
	var m := ShaderMaterial.new()
	m.shader = _shaders[skey]
	m.set_shader_parameter("tex", src.albedo_texture)
	m.set_shader_parameter("rough", src.roughness)
	m.set_shader_parameter("metal", src.metallic)
	var ch: Dictionary = CHANNELS[id] if sculpt.is_empty() else sculpt
	for k in ["a", "b"]:
		var on: bool = outfit.get(k) != null and ch.get(k) != null
		var c: Array = ch[k] if ch.get(k) != null else CHANNELS[id][k]
		m.set_shader_parameter(k + "_src", Vector4(c[0], c[1], c[2], c[3]))
		m.set_shader_parameter(k + "_ref", Vector3(c[4], c[5], c[6] if c.size() > 6 else 0.0))
		var col: Color = outfit.get(k) if on else Color.BLACK
		m.set_shader_parameter(k + "_dst", Vector4(col.h, col.s, col.v, 1.0 if on else 0.0))
		m.set_shader_parameter(k + "_gold", 1.0 if outfit.get("gold", "") == k else 0.0)
		m.set_shader_parameter(k + "_dark", 1.0 if outfit.has("gold") and outfit.get("gold", "") != k else 0.0)
	m.set_shader_parameter("pat", int(outfit.get("pat", 0)))
	if outfit.get("own", false):
		var oa: Color = outfit.get("own_a", Color.GRAY)
		var ob: Color = outfit.get("own_b", Color.WHITE)
		m.set_shader_parameter("own", 1.0)
		m.set_shader_parameter("own_a", Vector3(oa.r, oa.g, oa.b))
		m.set_shader_parameter("own_b", Vector3(ob.r, ob.g, ob.b))
	# The Knight's recoloured armour is metal, not painted plastic (version 172).
	m.set_shader_parameter("b_metal", 0.55 if id == "knight" else 0.0)
	_mats[key] = m
	return m


const CAP_R := 0.6
const CAP_Y := -0.2
const CAP_Z := -0.06

## A crown, horns or a halo on the hero's head.
const SCULPT_SEAT := 0.1
## (the Crypt Crown's band is narrower than Bjorn's thick hair, so it sat on top with a gap)
const SCULPT_CRYPT_SEAT := {"barbarian": 0.12, "warden": 0.2}

static func _extra(skel: Skeleton3D, id: String, kind: String, hat: bool, hat_h := 0.45, style := {}) -> void:
	if skel.find_bone("head") < 0:
		return
	var att := _attachment(skel, "head")
	var y: float = head_top(id)
	# (Version 700: a sculpted head is narrower than the KayKit one it replaced, so a crown,
	# horns or a halo made for the old head would hang round it like a loose ring. On a bare
	# sculpted head the look shrinks to the new head's width; over a hat it stays as it was.)
	var hold: Node3D = att
	var fit := 1.0 if hat or kind == "lion_head" or LanternLooks.HATS.has(kind) else HeroSculpt.head_fit(id)   # (the lion's head has a seat of its own on each: LanternLooks.HOOD)
	# (production lookover, Dec 8: on the sculpts' full hair a crown or circlet stood on the
	# top of the hair with a gap under it; it sits down into the hair now)
	if not hat and HeroSculpt.on(id) and kind != "mage_hood" and kind != "skull_helm":
		y -= SCULPT_SEAT
		if kind == "crypt_crown":
			y -= float(SCULPT_CRYPT_SEAT.get(id, 0.0))
	if fit != 1.0:
		hold = Node3D.new()
		hold.name = "HeadFit"
		hold.scale = Vector3.ONE * fit
		att.add_child(hold)
		y /= fit
	match kind:
		"crown":
			_crown(hold, id, y, hat)
		"crypt_crown":
			hold.add_child(CryptCrown.make(id, y, hat))
		"starfall_crown":
			hold.add_child(LegendGrand.starfall_crown(id, y))   # version 315: Legend Vault
		"emperor_crown":
			hold.add_child(LegendEmperor.crown(id, y))   # version 316: Legend Vault
		"storm_halo", "star_circlet", "flame_crown", "skull_helm", "moon_crown", "candle_crown", "lion_head", "horns", "halo":
			hold.add_child(FeatHeads.make(kind, id, y, hat, style))
		_ when LanternLooks.HATS.has(kind):
			hold.add_child(FeatHeads.make(kind, id, y, hat, style))
		"mage_hood":
			var o: Dictionary = style.get("outfit", {})
			var cloth: Color = o.get("a", CLASSIC_OUTFIT.get(id, Color(0.45, 0.4, 0.7)))
			var trim: Color = o.get("b", Color(0.95, 0.62, 0.28))
			if o.get("gold", "") != "":   # the Crypt King outfit: obsidian hood, gold trim
				cloth = PASS_OUTFIT.obsidian
				trim = PASS_OUTFIT.gold
			hold.add_child(MageHood.make(cloth, trim, style.get("eye", Color(0.6, 0.8, 1.0))))
	# Version 191: under a crown or horns the Knight wears a mail coif and the Barbarian a fur
	# cap, in the outfit's colours. Without their helmet and bear hood these two were a bare
	# head, which from the camera above was a big peach ball that took over the whole look.
	# (Version 315: the Legend Vault crowns bring their own caps instead.)
	# (Version 700: the sculpted heroes have real hair, so a crown sits on the hair and the
	# cap would only hide it under a grey bowl.)
	if not hat and id in ["knight", "barbarian"] and not kind in ["skull_helm", "mage_hood", "starfall_crown", "emperor_crown", "lion_head"] and not LanternLooks.HATS.has(kind) and not HeroSculpt.on(id):
		var oc: Dictionary = style.get("outfit", {})
		var col := Color(0.6, 0.63, 0.7) if id == "knight" else Color(0.4, 0.28, 0.19)
		var pick = oc.get("b" if id == "knight" else "a")
		if pick is Color:
			col = pick
		if kind == "candle_crown" and col.s > 0.25 and col.h > 0.2 and col.h < 0.5:
			# (Version 244: a warm brown fur cap under the green wreath. A green cap (Yule Knit,
			# Forest) and the wreath were one green ball from above; a cream one, a white ball.)
			col = Color(0.48, 0.32, 0.2)
		if kind == "moon_crown" and col.s > 0.35 and col.h > 0.07 and col.h < 0.18:
			# (Version 208: a gold cap (Tidecaller) under the gold Moon Crown made the head
			# one gold ball that read as a coin; the cap goes deep bronze.)
			col = col.darkened(0.55)
		var velvet := false
		if oc.get("gold", "") != "":
			# (Version 200: royal violet velvet under the Crypt Crown. Glossy obsidian with the
			# crown's dark band on it read as a peaked police cap.)
			col = Color(0.26, 0.12, 0.4)
			velvet = true
		var cap := SphereMesh.new()
		cap.radius = CAP_R
		cap.height = CAP_R
		cap.is_hemisphere = true
		cap.radial_segments = 16
		cap.rings = 8
		var cm := StandardMaterial3D.new()
		cm.albedo_color = col
		cm.roughness = 0.45 if id == "knight" else 0.95
		cm.metallic = 0.35 if id == "knight" else 0.0
		if velvet:
			cm.roughness = 1.0
			cm.metallic = 0.0
		var mi := MeshInstance3D.new()
		mi.mesh = cap
		mi.material_override = cm
		mi.position = Vector3(0, y + CAP_Y, CAP_Z)
		mi.scale = Vector3(1.0, 0.9, 1.06)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		att.add_child(mi)


## The Master's crown (level 10), like the one on the app icon: a flared gold band set with
## gems, five points with ball tips and a soft glow, worn over the hero's own hat or helmet
## (around the Mage's hat, just above the brim).
static func _crown(att: Node3D, id: String, y: float, hat: bool) -> void:
	var r := 0.5
	var base := y - 0.08
	if hat:
		match id:
			"knight":
				base = y + 0.02
				r = 0.56
			"barbarian":
				base = y + 0.06
				r = 0.56
			"mage":
				base = y + 0.14
				r = 0.46   # (0.4 before version 175: it looked like a toy on the big hat)
	var gold := U.mat(Color(1.0, 0.78, 0.28), 0.25, 0.55)
	gold.metallic = 0.6
	var band := CylinderMesh.new()
	band.top_radius = r * 1.1
	band.bottom_radius = r
	band.height = 0.2
	band.radial_segments = 20
	# (production lookover, Dec 8: the band was a closed drum, so from the run camera above
	# the crown was a solid gold disc over the whole head. Open, the hair shows inside it.)
	band.cap_top = false
	band.cap_bottom = false
	var bm := MeshInstance3D.new()
	bm.mesh = band
	var inside := gold.duplicate() as StandardMaterial3D
	inside.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.material_override = inside
	bm.position = Vector3(0, base + 0.1, 0)
	att.add_child(bm)
	# (Version 175: emeralds, not rubies. Red-pink is the colour of danger in this game.)
	var gems := [U.mat(Color(0.15, 0.9, 0.5), 0.2, 1.6), U.mat(Color(0.25, 0.55, 1.0), 0.2, 1.6)]
	for i in 5:
		var a := i / 5.0 * TAU
		var dir := Vector3(sin(a), 0, cos(a))
		var point := CylinderMesh.new()
		point.top_radius = 0.0
		point.bottom_radius = 0.1
		point.height = 0.34
		point.radial_segments = 8
		var pm := MeshInstance3D.new()
		pm.mesh = point
		pm.material_override = gold
		pm.position = Vector3(0, base + 0.36, 0) + dir * r * 1.12
		pm.rotation = Vector3(0.22 * dir.z, 0, -0.22 * dir.x)   # leaning out a little
		att.add_child(pm)
		# (version 174: jewels on the points, not gold balls, and a great diamond at the front)
		U.sphere(att, 0.075, gems[(i + 1) % 2], Vector3(0, base + 0.55, 0) + dir * r * 1.22)
		if i == 0:
			var jewel := U.sphere(att, 0.1, U.mat(Color(0.75, 0.95, 1.0), 0.1, 2.2), Vector3(0, base + 0.12, 0) + dir * r * 1.1)
			jewel.scale = Vector3(0.9, 1.25, 0.6)
		var b := i / 5.0 * TAU + TAU / 10.0
		U.sphere(att, 0.06, gems[i % 2], Vector3(0, base + 0.1, 0) + Vector3(sin(b), 0, cos(b)) * r * 1.07)


const SHADER := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform vec4 a_src;
uniform vec3 a_ref;
uniform vec4 a_dst;
uniform vec4 b_src;
uniform vec3 b_ref;
uniform vec4 b_dst;
// The Crypt King outfit: which channel is polished gold, and which obsidian.
uniform float a_gold = 0.0;
uniform float b_gold = 0.0;
uniform float a_dark = 0.0;
uniform float b_dark = 0.0;
// A Feat or Bone Drop outfit's animated pattern (EXTRA "pat"; 0 = none).
uniform int pat = 0;
// 1 while the hero lies dead or knocked down (character_visual.gd): the bands measured by
// height above the floor (Crypt mantle and hem fire, Blood Moon hem) are off, or a lying
// hero would be all hem.
uniform float calm = 0.0;
uniform float own = 0.0;   // 1 = a special pattern takes this outfit's own colours
uniform vec3 own_a = vec3(0.5);
uniform vec3 own_b = vec3(1.0);
uniform float b_metal = 0.0;
varying vec3 wpos;
varying vec3 opos;
varying vec3 mpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	opos = NODE_POSITION_WORLD;
	mpos = VERTEX;   // the model's own space: patterns stay put on the cloth as the hero turns
}

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.03) * 0.3 + vnoise(p * 4.1) * 0.15;
}

// A star or sparkle in a grid of cells: a soft point in one cell in `rare`, twinkling.
float twinkle(vec3 p, float rare, float speed) {
	vec3 cell = floor(p);
	float h = hash3(cell);
	float d = length(fract(p) - 0.5);
	return step(1.0 - rare, h) * (1.0 - smoothstep(0.0, 0.22, d)) * (0.45 + 0.55 * sin(TIME * speed + h * 40.0));
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

vec3 swap(vec3 col, vec3 hsv, vec4 src, vec3 ref, vec4 dst, inout float mask) {
	if (dst.w < 0.5) {
		return col;
	}
	float m = smoothstep(src.z - 0.05, src.z, hsv.y) * (1.0 - smoothstep(src.w, src.w + 0.05, hsv.y));
	m *= smoothstep(ref.z - 0.04, ref.z, hsv.z);
	if (src.y < 1.0) {
		float hd = abs(fract(hsv.x - src.x + 0.5) - 0.5);
		m *= 1.0 - smoothstep(src.y, src.y + 0.025, hd);
	}
	vec3 n = vec3(dst.x, clamp(dst.y * hsv.y / ref.x, 0.0, 1.0), clamp(dst.z * hsv.z / ref.y, 0.0, 1.0));
	mask = m;
	return mix(col, hsv2rgb(n), m);
}

void fragment() {
	// The game's renderer (Compatibility) hands the texture over as painted (sRGB) and
	// takes ALBEDO the same way, so the colours are judged just as they were measured.
	vec3 c = texture(tex, UV).rgb;
	vec3 hsv = rgb2hsv(c);
	float ma = 0.0;
	float mb = 0.0;
	vec3 o = swap(c, hsv, a_src, a_ref, a_dst, ma);
	o = swap(o, hsv, b_src, b_ref, b_dst, mb);
	ALBEDO = o;
	ROUGHNESS = mix(rough, 0.34, mb * b_metal);
	METALLIC = mix(metal, 1.0, mb * b_metal * 0.9);
	// Version 172: a soft sheen at the edges of dyed cloth and armour, so an outfit has some
	// depth to it instead of one flat colour.
	float sheen = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = o * sheen * 0.45 * clamp(ma + mb, 0.0, 1.0);
	if (pat == 37) {
		EMISSION *= 0.25;   // (Dec 16 free fix: Yule Knit is wool; the cloth sheen made it read as glossy plastic)
	}
	// <fancy>
	float g = ma * a_gold + mb * b_gold;
	float k = ma * a_dark + mb * b_dark;
	if (g + k > 0.001) {
		// Gold: a warm glow at the edges, and a band of light that runs up the hero
		// every 2.2 seconds. Obsidian: glossy black, veined with molten gold that
		// slowly breathes, with a violet sheen at the edges.
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		vec3 lp = wpos - opos;
		float h = lp.y + 0.35 * (lp.x + lp.z);
		// (Version 198: fewer, thicker veins. The thin ones read as a fishnet in a run.)
		float vn = sin(lp.x * 6.0 + lp.y * 4.0 + sin(lp.z * 5.0) * 1.6) * sin(lp.z * 5.5 - lp.y * 3.5 + sin(lp.x * 4.5) * 1.4);
		float vein = (1.0 - smoothstep(0.07, 0.2, abs(vn))) * (0.7 + 0.3 * sin(TIME * 1.7 + lp.y * 3.0));
		// A mantle of polished gold over the shoulders, and teal soul fire burning up from
		// the hem: from the run camera the obsidian body was one black lump with no colour.
		float mantle = k * (1.0 - calm) * smoothstep(0.72, 0.84, wpos.y) * (1.0 - smoothstep(1.12, 1.22, wpos.y));
		float hemf = k * (1.0 - calm) * (1.0 - smoothstep(0.1, 0.62, wpos.y + 0.07 * sin(lp.x * 13.0 + TIME * 3.1) * sin(lp.z * 11.0 - TIME * 2.3)));
		k -= mantle;
		g += mantle;
		float ph = fract(TIME * 0.45 - h * 0.32);
		float band = smoothstep(0.0, 0.03, ph) * (1.0 - smoothstep(0.03, 0.09, ph));
		ALBEDO = mix(ALBEDO, ALBEDO * vec3(1.08, 1.0, 0.86), g);
		ROUGHNESS = mix(ROUGHNESS, 0.28, g + k * 0.6);
		METALLIC = mix(METALLIC, 0.7, g);
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.72, 0.22), k * vein * 0.8);
		EMISSION += vec3(1.0, 0.72, 0.24) * g * (0.22 + edge * 0.85)
			+ vec3(1.0, 0.94, 0.75) * band * (g * 1.5 + k * 0.6)
			+ vec3(1.0, 0.62, 0.16) * k * vein * 1.1
			+ vec3(0.55, 0.35, 0.9) * k * edge * 0.45
			+ vec3(0.08, 0.95, 0.72) * hemf * (0.85 + 0.25 * sin(TIME * 2.6 + lp.x * 5.0));
		ALBEDO = mix(ALBEDO, vec3(0.05, 0.5, 0.42), hemf * 0.7);
	}
	float w = clamp(ma + mb, 0.0, 1.0);
	if (pat > 0 && w > 0.001) {
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		// Version 116: a pattern 3.5 times coarser, so it reads on a hero 150 pixels tall.
		vec3 q = mpos * 0.62;
		vec3 em = vec3(0.0);
		vec3 al = ALBEDO;
		float met = 0.0;
		float ang = atan(mpos.x, mpos.z);
		vec3 gold = vec3(1.0, 0.8, 0.34);
		if (pat == 21) {
			// Crimson: velvet with a gold-thread lattice of diamonds.
			vec2 uv = vec2(ang * 1.27, q.y * 2.6);
			float dia = abs(fract(uv.x + uv.y) - 0.5) + abs(fract(uv.x - uv.y) - 0.5);
			float line = 1.0 - smoothstep(0.012, 0.04, abs(dia - 0.5));
			float gem = 1.0 - smoothstep(0.0, 0.09, dia);
			al = mix(al, gold, line * 0.3 + gem * 0.85);
			em = gold * (line * 0.1 * (0.7 + 0.3 * sin(TIME * 2.0 + q.y * 4.0)) + gem * 0.5 + edge * 0.25);
		} else if (pat == 22) {
			// Forest: overlapping leaf scales, lighter at each tip.
			vec2 uv = vec2(ang * 2.9, q.y * 6.5);
			uv.x += 0.5 * floor(uv.y);
			vec2 f = fract(uv) - vec2(0.5, 1.0);
			float d = length(f);
			float rimline = 1.0 - smoothstep(0.0, 0.07, abs(d - 0.52));
			al = mix(al * (0.72 + 0.5 * (1.0 - fract(uv.y))), al * 0.4, rimline * 0.8);
			em = vec3(0.45, 1.0, 0.5) * edge * 0.32;
		} else if (pat == 23) {
			// Midnight: a night sky, stars coming and going.
			float st = twinkle(q * 5.0, 0.34, 2.5) + twinkle(q * 9.0 + 2.3, 0.22, 4.0) * 0.7;
			al = mix(al, al * 0.7, 0.5);
			em = vec3(0.88, 0.92, 1.0) * st * 2.6 + vec3(0.3, 0.45, 1.0) * edge * 0.65;
		} else if (pat == 24) {
			// Ivory: mother-of-pearl, with bands of gold filigree.
			vec3 iri = hsv2rgb(vec3(fract(edge * 0.9 + q.y * 0.35 + TIME * 0.05), 0.3, 1.0));
			float d = abs(fract(q.y * 2.3 + 0.06 * sin(ang * 8.0)) - 0.5);
			float band = 1.0 - smoothstep(0.02, 0.06, d);
			al = mix(al * mix(vec3(1.0), iri, 0.55), gold, band * 0.8);
			em = iri * edge * 0.3 + gold * band * 0.18;
		} else if (pat == 25) {
			// Shadow: smoke curling up the cloth, violet at the edges.
			float n = fbm(q * 1.8 + vec3(0.0, -TIME * 0.4, 0.0));
			al = mix(al, al * 0.45, n);
			em = vec3(0.58, 0.26, 0.98) * (smoothstep(0.44, 0.7, n) * 0.95 + edge * 0.95);
		} else if (pat == 26) {
			// Royal: gold pinstripes and a gleam running up them.
			float stripe = 1.0 - smoothstep(0.05, 0.12, abs(fract(ang * 2.4) - 0.5));
			float sweep = pow(max(0.0, sin(q.y * 2.4 - TIME * 2.0)), 10.0);
			al = mix(al, gold, stripe * 0.8);
			em = gold * (stripe * (0.16 + sweep * 0.9) + edge * 0.3);
		} else if (pat == 27) {
			// Ember: banked coals glowing through the cloth.
			float n = fbm(q * 2.2 + vec3(0.0, -TIME * 0.25, 0.0));
			float hot = smoothstep(0.52, 0.72, n);
			// (Version 188: charcoal cloth, so the coals are the colour; it was all orange.)
			al = mix(al, vec3(1.0, 0.7, 0.25), hot * 0.6);
			em = vec3(1.0, 0.45, 0.08) * (hot * 1.15 * (0.8 + 0.2 * sin(TIME * 5.0 + q.x * 6.0)) + edge * 0.5);
		} else if (pat == 28) {
			// Frost: hoarfrost creeping over the cloth, and glints.
			float n = vnoise(q * 6.0) * 0.6 + vnoise(q * 13.0) * 0.4;
			float sp = twinkle(q * 7.0 + floor(TIME * 1.5) * 0.3, 0.1, 5.0);
			al = mix(al, vec3(1.0), smoothstep(0.52, 0.75, n) * 0.7);
			em = vec3(0.6, 0.9, 1.0) * edge * 0.6 + vec3(1.0) * sp * 2.2;
		} else if (pat == 29) {
			// Rose: pale petals scattered over it.
			vec2 uv = vec2(ang * 2.4, q.y * 5.2);
			uv.x += 0.5 * floor(uv.y);
			vec2 f = fract(uv) - 0.5;
			float petal = 1.0 - smoothstep(0.16, 0.24, length(f * vec2(1.0, 1.5) + vec2(0.0, 0.1 * sin(f.x * 6.0))));
			al = mix(al, vec3(1.0, 0.97, 0.94), petal * 0.75);
			em = vec3(0.8, 0.7, 1.0) * edge * 0.38;
		} else if (pat == 30) {
			// Sea: waves rolling round the cloth with lines of foam.
			float wv = sin(q.y * 9.0 + sin(ang * 3.0 + TIME * 1.2) * 1.2 - TIME * 0.8);
			float foam = smoothstep(0.82, 1.0, wv);
			al = mix(al, al * 0.6, smoothstep(0.2, -1.0, wv) * 0.5);
			al = mix(al, vec3(0.86, 1.0, 1.0), foam * 0.75);
			em = vec3(0.3, 0.92, 0.9) * (foam * 0.3 + edge * 0.42);
		} else if (pat == 31) {
			// Gilded (Mastery 10): polished gold, a gleam running up it and glints.
			// (version 173: a narrow, softer gleam; the wide one washed the whole hero out to white)
			float sweep = pow(max(0.0, sin(q.y * 2.5 + q.x - TIME * 2.2)), 48.0);
			float sp = twinkle(q * 8.0 + floor(TIME * 2.5) * 0.27, 0.08, 7.0);
			met = 1.0;
			al = al * vec3(1.05, 0.95, 0.7);
			em = vec3(1.0, 0.72, 0.25) * (0.06 + edge * 0.5) + vec3(1.0, 0.96, 0.8) * (sweep * 0.45 + sp * 1.6);
		} else if (pat == 32) {
			// Bone: cracked plates with ribs across them.
			float cracks = 1.0 - smoothstep(0.015, 0.05, abs(fbm(q * 2.6) - 0.5));
			float ribs = 1.0 - smoothstep(0.05, 0.1, abs(fract(q.y * 3.0) - 0.5));
			al = mix(al, vec3(0.2, 0.17, 0.15), max(cracks * 0.8, ribs * 0.4));
			em = vec3(1.0, 0.95, 0.85) * edge * 0.22;
		} else if (pat == 1) {
			// Ghostwalk: pale and see-through-looking, cold light at the edges and wisps rising.
			float n = fbm(q * 1.6 + vec3(0.0, -TIME * 0.7, 0.0));
			float wisp = smoothstep(0.46, 0.72, n);
			al = mix(al, mix(vec3(0.1, 0.32, 0.42), own_a * 0.75, own), 0.6);   // a dark core, so the cold edges stand out
			em = mix(vec3(0.45, 0.95, 1.0), own_b, own) * (edge * 2.4 + wisp * 1.3 + 0.08) * (0.88 + 0.12 * sin(TIME * 9.0));
		} else if (pat == 2) {
			// Cinder Ice (was Magma, too close to the Crypt King's molten veins): dark slate
			// split by cracks of blue-white frost light that breathe.
			float n = fbm(q * 2.2);
			float crack = 1.0 - smoothstep(0.02, 0.075, abs(n - 0.5));
			float pulse = 0.75 + 0.25 * sin(TIME * 2.2 + q.y * 3.0);
			float hot = smoothstep(0.62, 0.82, fbm(q * 1.3 + vec3(0.0, TIME * 0.15, 0.0)));
			al = mix(al, vec3(0.8, 0.95, 1.0), crack * 0.9);
			em = vec3(0.45, 0.8, 1.0) * (crack * 1.7 * pulse + hot * 0.3 + edge * 0.55);
		} else if (pat == 3) {
			// Starweave: the night sky woven in: drifting nebula and twinkling stars.
			float n = fbm(q * 1.2 + vec3(TIME * 0.04, 0.0, 0.0));
			// (Dec 16 lookalike pass: a black night with gold stars, not Midnight's navy)
			vec3 neb = mix(mix(vec3(0.12, 0.08, 0.3), own_a * 1.5, own), mix(vec3(0.05, 0.2, 0.45), own_b * 0.8, own), n);
			float st = twinkle(q * 3.2, 0.4, 3.0) + twinkle(q * 6.0 + 3.1, 0.25, 4.5) * 0.7;   // (Dec 16: more, bigger gold stars)
			al = mix(al, mix(vec3(0.015, 0.015, 0.04), own_a * 0.55, own) + neb * 0.25, 0.95);
			em = neb * 0.25 + vec3(1.0, 0.82, 0.4) * st * 3.5 + mix(vec3(1.0, 0.8, 0.35), own_b, own) * edge * 0.5;
		} else if (pat == 4) {
			// Frostbite: ice crystal facets with sparkles that come and go.
			vec3 r = q * 4.0;
			float facet = abs(fract(r.x + r.y * 0.57) - 0.5) + abs(fract(r.y - r.z * 0.57) - 0.5);
			float line = 1.0 - smoothstep(0.03, 0.09, abs(facet - 0.5));
			float sp = twinkle(q * 9.0 + floor(TIME * 2.0) * 0.37, 0.08, 6.0);
			al = mix(al, vec3(0.92, 0.98, 1.0), line * 0.5);
			em = vec3(0.55, 0.85, 1.0) * (edge * 0.8 + line * 0.3) + vec3(1.0) * sp * 2.5;
		} else if (pat == 5) {
			// Thunder: storm cloth with lightning that crawls over it and flashes.
			float n = vnoise(vec3(q.x * 2.0, q.y * 4.0 + TIME * 3.0, q.z * 2.0));
			float bolt = 1.0 - smoothstep(0.0, 0.035, abs(n - 0.5));
			float flash = pow(max(0.0, sin(TIME * 3.3 + q.y * 1.5)), 10.0);
			al = mix(al, al * 0.85, 0.5);
			em = mix(vec3(0.55, 0.8, 1.0), own_b, own) * bolt * (0.5 + 2.5 * flash) + mix(vec3(0.4, 0.55, 1.0), own_b, own) * edge * (0.4 + flash);
		} else if (pat == 6) {
			// Bonecarved: ivory carved with runes, soul light pulsing in the grooves.
			// Clean runes: carved bands round the body, each with short upright strokes.
			vec3 g = q * vec3(3.0, 3.0, 3.0);
			vec3 f = fract(g);
			float h = hash3(floor(g));
			float band = 1.0 - smoothstep(0.06, 0.1, abs(f.y - 0.5));
			float stroke = (1.0 - smoothstep(0.07, 0.11, abs(fract(atan(mpos.x, mpos.z) * 1.6) - 0.5))) * step(0.25, f.y) * step(f.y, 0.75);
			float groove = clamp(band + stroke * step(0.35, h), 0.0, 1.0);
			al = mix(al, vec3(0.1, 0.35, 0.28), groove * 0.9);
			em = vec3(0.35, 1.0, 0.75) * groove * (1.1 + 0.6 * sin(TIME * 2.0 + h * 6.0)) + vec3(1.0, 0.95, 0.85) * edge * 0.15;
		} else if (pat == 7) {
			// Shadowflame: violet flames licking up a black cloak.
			float n = fbm(vec3(q.x * 2.0, q.y * 1.4 - TIME * 1.6, q.z * 2.0));
			float fl = smoothstep(0.42, 0.72, n) * (0.8 + 0.2 * sin(TIME * 7.0 + q.x * 5.0));
			al = mix(al, al * 0.6, 0.6);
			// (Dec 16 lookalike pass: pale white fire on black, so it is no longer Shadow's violet)
			em = mix(vec3(0.7, 0.78, 0.95), vec3(1.0, 1.0, 1.0), smoothstep(0.65, 0.85, n)) * fl * 1.5 + vec3(0.75, 0.8, 1.0) * edge * 0.5;
		} else if (pat == 8) {
			// Toxic: bubbling slime, bubbles swelling and popping as they rise.
			vec3 r = q * 3.2 + vec3(0.0, -TIME * 0.6, 0.0);
			float h = hash3(floor(r));
			float ph = fract(TIME * 0.45 + h);
			float d = length(fract(r) - 0.5);
			float bub = (1.0 - smoothstep(0.0, 0.05, abs(d - (0.08 + 0.28 * ph)))) * (1.0 - ph) * step(0.45, h);
			float slime = smoothstep(0.45, 0.7, fbm(q * 1.5 + vec3(0.0, TIME * 0.2, 0.0)));
			// (Version 232, fix 9: acid yellow-green, not leaf green: it was Forest's twin.)
			al = mix(al, mix(vec3(0.78, 1.0, 0.12), own_b, own), slime * 0.45);
			em = mix(vec3(0.72, 1.0, 0.1), own_b, own) * (bub * 1.8 + slime * 0.25 + edge * 0.45) * 0.6;   // 60%: it glared
		} else if (pat == 9) {
			// Prism: bands of colour running over pearly cloth (never red-pink: that's danger).
			float t = 0.5 + 0.5 * sin(q.y * 2.4 + q.x * 1.2 - TIME * 1.6);
			vec3 col = hsv2rgb(vec3(0.13 + 0.62 * t, 0.55, 1.0));
			al = mix(al, al * col * 1.15, 0.65);
			em = col * (0.18 + edge * 0.9);
		} else if (pat == 10) {
			// Abyssal: deep water, rippling light from above and glowing creatures drifting.
			float c1 = vnoise(q * 2.6 + vec3(TIME * 0.35, 0.0, TIME * 0.2));
			float c2 = vnoise(q * 2.9 - vec3(0.0, TIME * 0.3, TIME * 0.25));
			float caus = smoothstep(0.55, 0.75, 1.0 - abs(c1 - c2) * 3.0);
			float dots = twinkle(q * 6.0 + vec3(0.0, TIME * 0.25, 0.0), 0.12, 2.0);
			em = vec3(0.15, 0.8, 0.85) * (caus * 0.45 + edge * 0.35) + vec3(0.4, 1.0, 1.0) * dots * 1.8;
		} else if (pat == 11) {
			// Diamond (Mastery 12): cut-gem facets with rainbow fire in the edges, a gleam
			// sweeping up the hero and bright glints.
			vec3 r = q * 3.0;
			float facet = abs(fract(r.x * 0.8 + r.y * 0.5) - 0.5) + abs(fract(r.y * 0.8 - r.z * 0.5) - 0.5)
				+ abs(fract(r.z * 0.8 + r.x * 0.4) - 0.5) * 0.6;
			float line = 1.0 - smoothstep(0.02, 0.07, abs(fract(facet * 2.0) - 0.5));
			float sweep = pow(max(0.0, sin(q.y * 1.5 + q.x * 0.8 - TIME * 2.0)), 12.0);
			vec3 fire = hsv2rgb(vec3(fract(facet * 1.7 + TIME * 0.15), 0.45, 1.0));
			float sp = twinkle(q * 8.0 + floor(TIME * 3.0) * 0.21, 0.07, 7.0);
			al = mix(al, vec3(0.72, 0.76, 0.86), 0.4);   // (v176 bluer, it was plain white from above; v232 silver, the ice blue was Frost again)
			al = mix(al, vec3(1.0), line * 0.6);
			em = fire * (line * 0.5 + edge * 0.35) + vec3(0.8, 0.92, 1.0) * sweep * 0.9 + vec3(1.0) * sp * 2.5;
		} else if (pat == 12) {
			// Mythic (Mastery 17): deep violet cloth, thin rings of light rising round the hero
			// with runes glowing between them, violet turning to cyan. (The first try's wide
			// bright bands and blocks read as a checked shirt.)
			float y = q.y * 2.2 - TIME * 0.45;
			float d = abs(fract(y) - 0.5);
			float ring = 1.0 - smoothstep(0.015, 0.045, d);
			float band = 1.0 - smoothstep(0.08, 0.13, d);
			float glyph = step(0.62, fract(ang * 4.0 + floor(y) * 0.37 + TIME * 0.15)) * band * (1.0 - ring);
			float n = fbm(q * 1.4 + vec3(0.0, -TIME * 0.3, 0.0));
			// (Version 232, fix 9: deep teal-black under orchid light. Violet cloth made it a
			// twin of Shadow and Royal.)
			// The cloth's edge glows cyan and the rings orchid, so it reads as teal and orchid
			// from the run camera, never as Shadow's violet.
			float ring2 = 1.0 - smoothstep(0.06, 0.1, d);
			vec3 c = mix(vec3(0.72, 0.32, 1.0), vec3(0.3, 0.9, 1.0), n * 0.3);
			al = mix(al, vec3(0.03, 0.15, 0.18), 0.75);
			em = vec3(0.2, 0.8, 0.9) * (0.06 + n * 0.14 + edge * 0.55) + c * (ring2 * 1.25 + glyph * 0.55);
		} else if (pat == 13) {
			// Legend (Mastery 19): a sun's rays turning round the hero in red-gold, embers
			// rising through them.
			// (Version 176: it was a plain red outfit with faint rays, weaker than the level 2
			// Crimson. Now black cloth with living flames climbing it from the hem, orange at
			// the root and gold at the tips, the last outfit on the Mastery road.)
			float rays = pow(0.5 + 0.5 * sin(ang * 6.0 + TIME * 1.2), 6.0) * (0.6 + 0.4 * sin(q.y * 3.0 - TIME * 2.0));
			float up = twinkle(q * 5.0 + vec3(0.0, -TIME * 1.2, 0.0), 0.1, 3.0);
			float tong = fbm(vec3(ang * 2.2, q.y * 2.4 - TIME * 1.1, TIME * 0.2));
			float fl = smoothstep(0.52, 0.68, tong) * (1.0 - 0.45 * fract(q.y * 0.9));
			vec3 fire = mix(vec3(1.0, 0.3, 0.04), vec3(1.0, 0.86, 0.4), smoothstep(0.3, 1.0, fl));
			al = mix(al, fire, fl * 0.8);
			em = fire * fl * 0.55 + vec3(1.0, 0.55, 0.15) * rays * 0.35 + vec3(1.0, 0.8, 0.4) * edge * 0.55 + vec3(1.0, 0.7, 0.25) * up * 2.2;
		} else if (pat == 14) {
			// Blood Moon (the event set): black-crimson cloth, veins of blood light throbbing
			// with a heartbeat (two beats, then a rest), and little gold crescent moons
			// drifting up.
			float t = fract(TIME * 1.1);
			float hb = exp(-t * 10.0) + 0.6 * exp(-max(t - 0.2, 0.0) * 10.0) * step(0.2, t);
			float n = fbm(q * 2.0);
			float vein = 1.0 - smoothstep(0.015, 0.06, abs(n - 0.5));
			vec3 r = q * 2.3 + vec3(0.0, -TIME * 0.3, 0.0);
			vec2 f = fract(r.xy + r.z * 0.5) - 0.5;
			float h = hash3(floor(r));
			float mr = 0.2 + 0.06 * own;   // (v232) Silver Moon's moons are bigger
			float moon = (1.0 - smoothstep(mr - 0.04, mr, length(f))) * smoothstep(mr - 0.07, mr - 0.02, length(f - vec2(0.08, 0.07) * (1.0 + own * 0.3)));
			moon *= step(0.5, h) * (0.6 + 0.4 * sin(TIME * 2.0 + h * 30.0));
			// (Version 182: night-purple cloth and amber veins, not black-crimson and red. Red
			// is the colour of danger in this game.)
			// (Version 192: indigo, not near-black, with bigger moons, and the hem burns
			// blood-orange like a moonrise. The outfit was a dark lump with a speck on it.)
			float hem = (1.0 - calm) * (1.0 - smoothstep(0.16, 0.9 + 0.35 * own, wpos.y));   // (v196) height above the floor: a cape or hat has its own origin, and was all hem
			// (Version 232: the Silver Moon set, "own", takes its own night blue and silver here.
			// Every pat-14 outfit was painted indigo and amber, so the Crypt Pass's Silver Moon
			// outfit looked exactly like the free Blood Moon one.)
			vec3 cloth = mix(vec3(0.15, 0.09, 0.32), own_a, own);
			vec3 hem_col = mix(vec3(0.85, 0.3, 0.06), own_b * 0.9, own);
			vec3 vein_col = mix(vec3(1.0, 0.58, 0.14), own_b, own);
			vec3 edge_col = mix(vec3(1.0, 0.62, 0.2), own_b, own);
			vec3 moon_col = mix(vec3(1.0, 0.8, 0.45), vec3(0.95, 0.97, 1.0), own);
			vec3 hem_glow = mix(vec3(1.0, 0.4, 0.08), own_b * 0.85, own);
			al = mix(al, cloth, 0.75);
			al = mix(al, hem_col, hem * 0.75);
			// (Silver Moon also wears a bright silver outline and stronger veins, so from the
			// run camera it is night blue edged in silver, never plain Midnight blue.)
			em = vein_col * vein * (0.3 + 1.0 * hb) * (1.0 - own * 0.35) + edge_col * edge * (0.45 + 0.35 * hb + own * 0.6) + moon_col * moon * 1.9
				+ hem_glow * hem * (0.35 + 0.25 * hb);
		} else if (pat == 33) {
			// Tidecaller (Bone Bazaar, version 183): sand-gold cloth with teal waves rolling
			// round the hero, a line of white foam riding each crest.
			float wv = q.y * 4.0 + sin(ang * 3.0 + TIME * 1.4) * 0.35 + sin(ang * 7.0 - TIME * 0.9) * 0.12;
			float f = fract(wv);
			float sea = smoothstep(0.3, 0.5, f);
			float crest = 1.0 - smoothstep(0.0, 0.07, abs(f - 0.5));
			al = mix(own_a * 0.95, own_b * 0.75, sea * 0.9);
			em = own_b * sea * 0.3 + vec3(0.85, 1.0, 1.0) * crest * (1.0 + 0.6 * sin(TIME * 3.0 + ang * 4.0)) + own_b * edge * 0.7;
			met = (1.0 - sea) * 0.5;
		} else if (pat == 34) {
			// Sunforged: bronze cloth set with gold sun medallions whose rays turn.
			vec2 uv = vec2(ang * 0.95, q.y * 1.7);
			uv.x += 0.5 * floor(uv.y);
			vec2 f = fract(uv) - 0.5;
			float d = length(f);
			float disc = 1.0 - smoothstep(0.15, 0.18, d);
			float rays = pow(abs(sin(atan(f.y, f.x) * 6.0 + TIME * 1.2)), 6.0) * smoothstep(0.15, 0.18, d) * (1.0 - smoothstep(0.28, 0.4, d));
			float pulse = 0.75 + 0.25 * sin(TIME * 2.0 + uv.y * 3.0);
			// (Version 188: dark bronze with white-hot suns, so it is not one more orange.)
			al = mix(own_a, vec3(1.0, 0.92, 0.6), clamp(disc + rays * 0.6, 0.0, 1.0));
			em = vec3(1.0, 0.9, 0.5) * (disc * 2.0 * pulse + rays * 1.6) + own_b * edge * 0.6;
			met = clamp(disc + rays, 0.0, 1.0) * 0.9 + 0.2;
		} else if (pat == 35) {
			// Plaguebone: dark rotten cloth over pale ribs, lime slime dripping down it and
			// bubbles swelling and popping.
			float rib = (1.0 - smoothstep(0.1, 0.16, abs(fract(q.y * 3.0) - 0.5))) * smoothstep(0.04, 0.08, abs(mpos.x));   // bone-white ribs all the way round, split by the spine
			float col = ang * 2.2;
			float h = hash3(vec3(floor(col * 1.6), 2.3, 5.1));
			float drop = fract(q.y * 1.2 + TIME * (0.25 + 0.35 * h) + h * 5.0);
			float drip = (1.0 - smoothstep(0.12, 0.2, abs(fract(col * 1.6) - 0.5))) * smoothstep(0.35, 0.95, drop) * step(0.62, h);   // (v485: fewer, thinner drips: they ran as wasp stripes)
			float slime = smoothstep(0.5, 0.7, fbm(q * 1.5 + vec3(0.0, TIME * 0.2, 0.0)));
			vec3 r = q * 3.2 + vec3(0.0, -TIME * 0.6, 0.0);
			float hb = hash3(floor(r));
			float ph = fract(TIME * 0.45 + hb);
			float bub = (1.0 - smoothstep(0.0, 0.05, abs(length(fract(r) - 0.5) - (0.08 + 0.28 * ph)))) * (1.0 - ph) * step(0.5, hb);
			// (v485, review of 479 fix 9: the ribs at full white read as a wasp's stripes all
			// over; they are faint bone seams now, so the dark cloth, the beak and the feathers lead)
			al = mix(mix(mix(own_a, own_b * 0.35, slime * 0.35), vec3(0.95, 0.93, 0.8), rib * 0.22), own_b, drip * 0.5 * (1.0 - rib));
			em = own_b * (drip * 0.8 * (1.0 - rib) + bub * 1.6 + edge * 0.5) * 0.8;
		} else if (pat == 36) {
			// Nightbloom: deep green cloth on which violet flowers open and glow, a gold
			// light in each heart.
			vec2 uv = vec2(ang * 1.3, q.y * 2.6);
			uv.x += 0.5 * floor(uv.y);
			vec2 f = fract(uv) - 0.5;
			float h = hash3(vec3(floor(uv), 1.3));
			float pa = atan(f.y, f.x);
			float rr = length(f);
			float petal = 0.32 * (0.55 + 0.45 * cos(pa * 5.0 + h * 6.0));
			float bloom = (1.0 - smoothstep(petal - 0.03, petal + 0.02, rr)) * step(0.15, h);
			float heart = (1.0 - smoothstep(0.04, 0.07, rr)) * step(0.15, h);
			float vine = (1.0 - smoothstep(0.02, 0.05, abs(f.x + 0.12 * sin(uv.y * 6.28)))) * (1.0 - bloom);
			al = mix(mix(own_a, own_a * 1.8, vine * 0.6), own_b * 0.85, bloom * 0.85);
			em = own_b * bloom * (1.2 + 0.5 * sin(TIME * 2.0 + h * 20.0)) + vec3(1.0, 0.85, 0.45) * heart * 1.6 + own_b * edge * 0.55;
		} else if (pat == 37) {
			// Yule Knit (Frostfall, version 244): a knitted jumper, evergreen with cream bands.
			// Each band has a green zigzag through it strung with fairy lights (gold, ice blue
			// and warm white) that blink one after another round the hero; between the bands,
			// a row of big cream snowflakes, glinting in turn; and the knit's own stitches.
			float u = ang * 3.82;   // about 24 stitches round
			float v = q.y * 2.0;
			float row = fract(v);
			float rid = floor(v);
			float st = abs(fract(u * 2.0) - 0.5) * 2.0;
			float vs = fract(q.y * 14.0 + st * 0.5);
			float knit = 0.84 + 0.16 * smoothstep(0.15, 0.45, vs) * (1.0 - smoothstep(0.65, 0.95, vs));
			float band = 1.0 - smoothstep(0.27, 0.3, row);
			float zig = abs(fract(u * 0.5) - 0.5) * 2.0;
			float zz = (1.0 - smoothstep(0.025, 0.06, abs(row - 0.05 - zig * 0.17))) * band;
			float lid = floor(u * 0.5);
			vec2 lf = vec2((fract(u * 0.5) - 0.5) * 0.9, (row - 0.14) * 2.4);
			float bulb = (1.0 - smoothstep(0.1, 0.15, length(lf))) * band;
			float which = mod(lid + rid, 3.0);
			vec3 bc = which < 0.5 ? vec3(1.0, 0.78, 0.3) : (which < 1.5 ? vec3(0.45, 0.82, 1.0) : vec3(1.0, 0.95, 0.82));
			float on = 0.25 + 0.75 * smoothstep(0.35, 0.5, fract(TIME * 0.7 - lid / 6.0)) * (1.0 - smoothstep(0.85, 1.0, fract(TIME * 0.7 - lid / 6.0)));
			vec2 sf = vec2(fract(ang * 1.27) - 0.5, (row - 0.64) * 1.5);
			float fr = length(sf);
			float fa = atan(sf.y, sf.x);
			float arms = (1.0 - smoothstep(0.035, 0.07, fr * abs(sin(fa * 3.0)))) * (1.0 - smoothstep(0.3, 0.34, fr));
			float flake = max(arms, 1.0 - smoothstep(0.06, 0.09, fr)) * (1.0 - band);
			float glint = pow(0.5 + 0.5 * sin(TIME * 1.4 - floor(ang * 1.27) * 1.3 - rid * 2.0), 8.0);
			vec3 cloth = mix(own_a * knit, own_b * knit, band * (1.0 - zz));
			al = mix(mix(cloth, own_b * 0.95, flake), bc, bulb);
			em = bc * bulb * on * 2.2 + own_b * flake * (0.12 + 0.9 * glint) + own_b * edge * 0.25;
		} else if (pat == 38) {
			// Polar Night (Frostfall's Pass row, version 244): night-blue cloth with the
			// northern lights rippling up it, green curtains turning violet as they rise, fine
			// rays running through them, and stars twinkling in the dark between.
			float fold = fbm(vec3(ang * 1.2 + TIME * 0.12, q.y * 0.8, TIME * 0.15));
			float hang = q.y * 1.6 + fold * 1.2;
			float bnd = fract(hang - TIME * 0.18);
			float cur = smoothstep(0.0, 0.3, bnd) * (1.0 - smoothstep(0.42, 0.8, bnd));
			float rays = 0.5 + 0.5 * sin(ang * 22.0 + fold * 10.0 + TIME * 0.7);
			float lit = cur * (0.65 + 0.35 * rays);
			vec3 aur = mix(own_b, vec3(0.7, 0.42, 1.0), smoothstep(0.15, 0.7, bnd));
			float star = twinkle(q * 6.0, 0.08, 3.0) * (1.0 - cur);
			al = mix(own_a, aur * 0.55, lit * 0.65);
			em = aur * lit * 1.15 + vec3(0.9, 0.95, 1.0) * star * 2.2 + own_b * edge * 0.4;
		} else if (pat == 39) {
			// Lion Dance (Lantern Night): plum cloth hung with rows of shaggy white fringe, a
			// gold braid over each, and little gold coins glinting between them.
			float v = q.y * 2.5;
			float row = fract(v);
			float rid = floor(v);
			float hair = hash3(vec3(floor(ang * 26.0), rid, 3.7));
			float hang = 0.40 + 0.14 * hair + 0.05 * sin(TIME * 2.4 + ang * 5.0 + rid);
			float top = 0.80;
			float fringe = smoothstep(top - hang - 0.04, top - hang, row) * (1.0 - smoothstep(top - 0.02, top, row));
			float strand = 0.74 + 0.26 * abs(sin(ang * 41.0 + hair * 4.0));
			float braid = smoothstep(top - 0.01, top + 0.01, row) * (1.0 - smoothstep(top + 0.09, top + 0.11, row));
			float twist = 0.7 + 0.3 * step(0.5, fract(ang * 9.0 + row * 6.0));
			vec2 cf = vec2(fract(ang * 1.9 + 0.5 * mod(rid, 2.0)) - 0.5, (row - 0.18) * 1.7);
			float coin = 1.0 - smoothstep(0.10, 0.13, length(cf));
			float hole = 1.0 - smoothstep(0.03, 0.045, max(abs(cf.x), abs(cf.y)));
			vec3 cloth = mix(own_a, own_a * 1.5, 0.5 + 0.5 * sin(ang * 3.0 + v));
			al = mix(cloth, vec3(0.97, 0.95, 0.98) * strand, fringe);
			al = mix(al, own_b * twist, max(braid, coin * (1.0 - hole) * (1.0 - fringe)));
			em = own_b * (braid * 0.25 + coin * (1.0 - fringe) * (0.25 + 0.8 * pow(0.5 + 0.5 * sin(TIME * 1.6 - floor(ang * 1.9) * 1.7), 6.0))) + vec3(1.0, 0.75, 0.85) * edge * 0.18;
			met = braid * 0.4 + coin * (1.0 - fringe) * 0.6;
		} else if (pat == 40) {
			// Jade Dragon (its Pass row): polished jade scales edged in gold, a wave of light
			// running up them.
			float rw = floor(q.y * 5.2);
			vec2 f = vec2(fract(ang * 2.2 + 0.5 * mod(rw, 2.0)) - 0.5, fract(q.y * 5.2));
			float rr = length(vec2(f.x * 1.05, 1.0 - f.y));
			float scale = smoothstep(0.62, 0.0, rr);
			float rim = smoothstep(0.075, 0.03, abs(rr - 0.58));
			float wave = pow(0.5 + 0.5 * sin(rw * 0.9 - TIME * 2.2 + sin(ang * 2.0)), 5.0);
			vec3 jade = mix(own_a * 0.65, vec3(0.16, 0.74, 0.5), 0.25 + 0.6 * scale);
			al = mix(jade, own_b, rim * 0.85);
			em = vec3(0.1, 0.8, 0.5) * (0.06 + 0.55 * wave * scale) + own_b * rim * (0.12 + 0.35 * wave) + vec3(0.4, 1.0, 0.7) * edge * 0.3;
			met = rim * 0.7;
		} else if (pat == 15 || pat == 16) {
			// The Crypt Race outfits (version 153). Pacesetter: black racing cloth with hot
			// orange speed streaks shooting back round the hero, and a chevron stripe down the
			// middle. Crystal Sprint: the same streaks in ice blue over deep navy, with crystal
			// glints riding them.
			vec3 hot = pat == 15 ? vec3(1.0, 0.48, 0.08) : vec3(0.35, 0.92, 1.0);
			vec3 tip = pat == 15 ? vec3(1.0, 0.9, 0.55) : vec3(0.9, 1.0, 1.0);
			float lane = floor(q.y * 6.0);
			float h = hash3(vec3(lane, 1.7, 3.1));
			float run = fract(ang * 0.9 + TIME * (0.9 + h * 0.8) + h * 7.0);
			float streak = smoothstep(0.0, 0.55, run) * (1.0 - smoothstep(0.55, 0.62, run));
			float thin = 1.0 - smoothstep(0.08, 0.22, abs(fract(q.y * 6.0) - 0.5));
			streak *= thin * step(0.35, h);
			float chev = 1.0 - smoothstep(0.04, 0.09, abs(fract(q.y * 2.5 - abs(mpos.x) * 3.0 + TIME * 0.6) - 0.5));
			chev *= 1.0 - smoothstep(0.12, 0.2, abs(mpos.x));
			float glint = pat == 16 ? twinkle(q * 7.0 + vec3(TIME * 0.5, 0.0, 0.0), 0.1, 5.0) : 0.0;
			al = mix(al, pat == 15 ? vec3(0.06, 0.06, 0.08) : vec3(0.04, 0.1, 0.22), 0.65);
			em = mix(hot, tip, streak * streak) * streak * 1.6 + hot * chev * 0.9 + hot * edge * 0.5 + vec3(1.0) * glint * 2.2;
		}
		ALBEDO = mix(ALBEDO, al, w);
		EMISSION += em * w;
		METALLIC = mix(METALLIC, 0.78, met * w);
		ROUGHNESS = mix(ROUGHNESS, 0.24, met * w);
	}
	// </fancy>
}
"""


## Keeps its parent standing up (its +y to the sky), turned the way the hero faces: a
## tankard carried in a hand whose slot points along the forearm.
class Upright extends Node3D:
	var _sk: Node3D = null

	func _ready() -> void:
		var p := get_parent()
		while p != null and not p is Skeleton3D:
			p = p.get_parent()
		_sk = p as Node3D

	func _process(_delta: float) -> void:
		var m := get_parent() as Node3D
		if m == null or not m.is_visible_in_tree():
			return
		var fwd := _sk.global_basis.z if is_instance_valid(_sk) else Vector3.BACK
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
		var sc := m.global_basis.get_scale()
		m.global_basis = Basis(Vector3.UP.cross(fwd), Vector3.UP, fwd).orthonormalized().scaled(sc)


## Dec 20 review of 19q (outside critic, Jesse: "Fix all four"): in a run the heroes' weapons
## are drawn 1.5-2x for the far camera, so a weapon held hanging down went into the floor
## while the hero stood still (Wren's crossbows lay flat under her feet, the Voidsteel axe a
## stub in the floor ring, Quill's staff through the ring). Shrinking it (tried in 19q) made
## the Crypt weapons and Quill's staff half size; this keeps the size and swings the weapon
## about the grip, out the way it already leans (or forward), just far enough that its
## lowest point stays above the hero's feet. It runs after the pose, every frame.
class WeaponTilt extends Node3D:
	var _base := Transform3D.IDENTITY
	var _last := Transform3D.IDENTITY
	var _sk: Node3D = null
	var _box := AABB()

	func _ready() -> void:
		var mi := get_parent() as MeshInstance3D
		var p := get_parent()
		while p != null and not p is Skeleton3D:
			p = p.get_parent()
		_sk = p as Node3D
		if mi == null or mi.mesh == null or _sk == null:
			set_process(false)
			return
		_base = mi.transform
		_last = _base
		process_priority = 100
		_measure.call_deferred()   # (after ForgedArms.dress has built its shape)

	func _measure() -> void:
		var mi := get_parent() as MeshInstance3D
		if mi == null:
			return
		_box = mi.mesh.get_aabb()
		var f := mi.get_node_or_null("ForgedArms") as Node3D
		if f:
			_box = AABB()   # (the forged weapon is the one drawn; the old one is hidden)
			for m in f.find_children("*", "MeshInstance3D", true, false):
				var mm := m as MeshInstance3D
				if mm.mesh != null and not mm.mesh is QuadMesh:   # (not its glows)
					var b := _local(mi, mm) * mm.mesh.get_aabb()
					_box = b if _box.size == Vector3.ZERO else _box.merge(b)
			if _box.size == Vector3.ZERO:
				_box = mi.mesh.get_aabb()

	func _process(_delta: float) -> void:
		var mi := get_parent() as MeshInstance3D
		if mi == null or not is_instance_valid(_sk):
			return
		if not mi.transform.is_equal_approx(_last):
			_base = mi.transform   # (someone else moved it: that is the new rest)
		mi.transform = _base
		_last = _base
		if not mi.is_visible_in_tree() or _box.size == Vector3.ZERO:
			return
		var gt := mi.global_transform
		var grip := gt.origin
		var floor_y := _sk.global_position.y + 0.14   # (19s: 0.05 left tips on the floor ring)
		var low := INF
		var lowp := grip
		for i in 8:
			var q := gt * _box.get_endpoint(i)
			if q.y < low:
				low = q.y
				lowp = q
		if low >= floor_y:
			return
		var v := lowp - grip
		var r := v.length()
		if r < 0.05:
			return
		var s := clampf(-v.y / r, -1.0, 1.0)
		var t := clampf((grip.y - floor_y) / r, 0.0, 1.0)
		var a := asin(s) - asin(t)
		if a <= 0.001:
			return
		var hz := Vector3(v.x, 0.0, v.z)
		if hz.length() < 0.15 * r:   # (hanging straight down: swing it forward)
			hz = _sk.global_basis.z
			hz.y = 0.0
		if hz.length() < 0.001:
			return
		var axis := Vector3.UP.cross(hz.normalized()).normalized()
		if v.rotated(axis, a).y < v.y:
			a = -a
		mi.global_transform = Transform3D(Basis(axis, a) * gt.basis, grip)
		_last = mi.transform

	static func _local(top: Node3D, n: Node3D) -> Transform3D:
		var tr := Transform3D.IDENTITY
		var c: Node = n
		while c != null and c != top:
			tr = (c as Node3D).transform * tr
			c = c.get_parent()
		return tr


## Dec 20 re-review of 19r (outside critic): in a run Quill's staff and wand pointed straight
## at the camera from her hip, "the glowing staff head covers her whole torso" and from the
## side "a long flat plank through her hip". The Mage's hand slot points them forward; this
## stands them up beside her hand (head up, leaning a little out and the way the hand points),
## so the head sits by her shoulder. It turns from the pose each frame, so a cast still moves it.
class StandUp extends Node3D:
	const LEAN_OUT := 0.3
	const KEEP := 0.35   # (how much of the hand's own direction it keeps)
	var _base := Transform3D.IDENTITY
	var _last := Transform3D.IDENTITY
	var _sk: Node3D = null

	func _ready() -> void:
		var mi := get_parent() as Node3D
		var p := get_parent()
		while p != null and not p is Skeleton3D:
			p = p.get_parent()
		_sk = p as Node3D
		if mi == null or _sk == null:
			set_process(false)
			return
		_base = mi.transform
		_last = _base
		process_priority = 100

	func _process(_delta: float) -> void:
		var mi := get_parent() as Node3D
		if mi == null or not is_instance_valid(_sk):
			return
		if not mi.transform.is_equal_approx(_last):
			_base = mi.transform
		mi.transform = _base
		_last = _base
		if not mi.is_visible_in_tree():
			return
		var gt := mi.global_transform
		var d := gt.basis.y.normalized()   # (the weapon runs along its +y, head up)
		var out := gt.origin - _sk.global_position
		out.y = 0.0
		out = out.normalized() if out.length() > 0.01 else Vector3.ZERO
		var hd := Vector3(d.x, 0.0, d.z)
		var want := (Vector3.UP + out * LEAN_OUT + hd * KEEP).normalized()
		var axis := d.cross(want)
		if axis.length() < 0.0001:
			return
		var ang := d.angle_to(want)
		mi.global_transform = Transform3D(Basis(axis.normalized(), ang) * gt.basis, gt.origin)
		_last = mi.transform
