class_name PlacePlans
## Version 631 (12-critic review of 609, fix 6: "two hand-built layouts per floor that only
## fit that floor (a lava causeway, a tide basin, a shelf maze, conveyor lanes)"): every
## place has two rooms of its own, drawn by hand below, as well as the pit, chasm, ring and
## shrine rooms every place shares (Room.PLAN_SETS). Rooms 2 and 4 of a floor take them.
## Version 649 (review of 633, fix 3: "rooms of their own"): rooms 1, 3 and 5 of every place
## are built around one big structure of that place (BIG below), so the shared pit and chasm
## rooms retire wherever a place has its own. The title backdrop never uses a dais room.
## A plan is a mask over the room's own layout: the room keeps its skeletons, but its pillars,
## crates and traps give way to the place's own ground. Skeletons standing where the mask
## puts a pit, a wall or a belt are set down on free floor in the far half.
##
##   .  floor        P  a pit in the place's own look (lava, water, ice, void...)
##   =  a bridge     W  a low wall in the place's own look (a fallen log in the Grotto, a
##                      bookcase in the Library, a timber barricade in the Mine)
##   #  the place's pillar               b c  the place's own cover
##   S  a long piece lying along the room, two cells (a sarcophagus in the Crypt, a painted
##      coffin in the Tomb, a reading table in the Library)
##   B  a conveyor belt running across the room (the Foundry): it carries whoever stands on
##      it, one way on one belt and the other way on the next

const P = preload("res://scripts/props.gd")
const C = preload("res://scripts/centre_piece.gd")

const PLANS := {
	"bone": ["graves", "trenches"],
	"ice": ["crevasse", "ice_holes"],
	"ember": ["causeway", "lava_pools"],
	"fungus": ["bog", "roots"],
	"sand": ["coffins", "quicksand"],
	"water": ["basin", "canals"],
	"mine": ["shafts", "barricades"],
	"library": ["shelf_maze", "reading_hall"],
	"foundry": ["belts", "coolant"],
	"abyss": ["twin_bridges", "fallen_plates"],
	"furnace": ["casting_floor", "lava_fork"],
}

## Row 0 is the far end (the door, column 4); the hero comes in at row 11, column 4.
const MASKS := {
	# The Bone Crypt: burial rows, two lines of stone sarcophagi down the room.
	"graves": [
		".........",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Bone Crypt: two open mass graves, bones deep in them, down either side.
	"trenches": [
		".........",
		".........",
		".........",
		".PP...PP.",
		".PP...PP.",
		".PP...PP.",
		".PP...PP.",
		".PP...PP.",
		".PP...PP.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Frozen Ossuary: a crevasse that splits the ice twice, from either wall.
	"crevasse": [
		".........",
		".........",
		".........",
		"PPPPP....",
		"PPPPP....",
		".........",
		".........",
		"....PPPPP",
		"....PPPPP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Frozen Ossuary: a frozen lake broken by holes in the ice.
	"ice_holes": [
		".........",
		".........",
		".........",
		".PP......",
		".PP...P..",
		"......P..",
		"...P.....",
		".........",
		".....PP..",
		".PP..PP..",
		".PP......",
		".........",
		".........",
		".........",
		".........",
	],
	# The Ember Catacomb: a lake of lava either side of one long stone causeway, the length of
	# the fight: skeletons come down it at you, and shots cross the lava from the sides.
	"causeway": [
		".........",
		".........",
		"PPP...PPP",
		"PPP...PPP",
		"PPP...PPP",
		"PPP...PPP",
		"PPP...PPP",
		"PPP...PPP",
		"PPP...PPP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Ember Catacomb: four lava wells round a basalt column.
	"lava_pools": [
		".........",
		".........",
		".........",
		".PP...PP.",
		".PP...PP.",
		".........",
		"....#....",
		".........",
		".PP...PP.",
		".PP...PP.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Furnace Catacomb: two rivers of molten glass, each crossed at the other end.
	"lava_fork": [
		".........",
		".........",
		".........",
		"===PPPPPP",
		"===PPPPPP",
		".........",
		".........",
		".........",
		"PPPPPP===",
		"PPPPPP===",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# Version 704 (review of 686, fix 6: "floor 12's room 2 repeats floor 3's causeway"): the
	# Furnace Catacomb's casting floor, rows of ingot moulds full of molten glass, lanes between.
	"casting_floor": [
		".........",
		".........",
		".P.P.P.P.",
		".P.P.P.P.",
		".........",
		"..P.P.P..",
		"..P.P.P..",
		".........",
		".P.P.P.P.",
		".P.P.P.P.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Glowcap Grotto: glowing bog pools between the mossy ground.
	"bog": [
		".........",
		".........",
		".........",
		".PP......",
		".PP..PPP.",
		".....PPP.",
		".........",
		".........",
		"..PP.....",
		"..PP..PP.",
		"......PP.",
		".........",
		".........",
		".........",
		".........",
	],
	# The Glowcap Grotto: fallen trunks across the room, to go round.
	"roots": [
		".........",
		".........",
		".........",
		"WWW......",
		".........",
		"......WWW",
		".........",
		".........",
		"..WWWWW..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Sandfall Tomb: a hall of painted coffins laid out on their plinths.
	"coffins": [
		".........",
		".........",
		".........",
		".S..S..S.",
		".S..S..S.",
		".........",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Sandfall Tomb: two channels of quicksand, each crossed at the other end.
	"quicksand": [
		".........",
		".........",
		".........",
		"PPPPPP===",
		"PPPPPP===",
		".........",
		".........",
		".........",
		"===PPPPPP",
		"===PPPPPP",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Drowned Vault: a tide basin filling the middle of the room, to fight round.
	"basin": [
		".........",
		".........",
		".........",
		".........",
		"..PPPPP..",
		"..PPPPP..",
		"..PPPPP..",
		"..PPPPP..",
		"..PPPPP..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Drowned Vault: flooded aisles, two canals down the room, broken in the middle.
	"canals": [
		".........",
		".........",
		"..P...P..",
		"..P...P..",
		"..P...P..",
		"..P...P..",
		".........",
		"..P...P..",
		"..P...P..",
		"..P...P..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Amethyst Mine: old shafts sunk into the floor, crystals glowing down them.
	"shafts": [
		".........",
		".........",
		".........",
		".PP......",
		".PP...PP.",
		"......PP.",
		".........",
		"..PP.....",
		"..PP.....",
		".......P.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Amethyst Mine: timber barricades from the walls, a winding way between them.
	"barricades": [
		".........",
		".........",
		".........",
		"WWWW.....",
		".........",
		".........",
		".....WWWW",
		".........",
		".........",
		"WWW......",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Whispering Library: a maze of low bookcases.
	"shelf_maze": [
		".........",
		".........",
		".........",
		"WWW...WWW",
		".........",
		".........",
		"..WWWWW..",
		".........",
		".........",
		"WWW...WWW",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Whispering Library: a reading hall of long tables, books open on them.
	"reading_hall": [
		".........",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		"....S....",
		"....S....",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Clockwork Foundry: conveyor lanes across the room, running opposite ways.
	"belts": [
		".........",
		".........",
		".c.....c.",
		".........",
		"BBBBBBBBB",
		".........",
		".........",
		"BBBBBBBBB",
		".........",
		"..c...c..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Clockwork Foundry: coolant tanks let into the floor, glowing blue.
	"coolant": [
		".........",
		".........",
		".P.....P.",
		".P.....P.",
		".P.....P.",
		".P.....P.",
		".........",
		"...PPP...",
		"...PPP...",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Starfall Abyss: the floor fallen into the stars between two bridges.
	"twin_bridges": [
		".........",
		".........",
		".........",
		".........",
		".........",
		"===PPP===",
		"===PPP===",
		"===PPP===",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Starfall Abyss: plates fallen away here and there, stars below.
	"fallen_plates": [
		".........",
		".........",
		"......PP.",
		"P.....PP.",
		"P........",
		"...PP....",
		"...PP....",
		".........",
		".P.....P.",
		".P.....P.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# ---- Version 649 (12-critic review of 633, fix 3, "rooms 1, 3 and 5 of every place get their
	# own plan around a big structure; the shared pit and chasm retire"): BIG, below.
	# The Bone Crypt: the ossuary's altar on its dais, sarcophagi laid either side and four pillars round it.
	"ossuary": [
		".........",
		".........",
		".........",
		"..#...#..",
		".........",
		".S.....S.",
		".S.ooo.S.",
		"...oOo...",
		"...ooo...",
		".........",
		"..#...#..",
		".........",
		".........",
		".........",
		".........",
	],
	# The Bone Crypt: a great wall across the crypt, its gate between two pillars, the dead laid out beyond it.
	"bone_gate": [
		".........",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		"WW#...#WW",
		".........",
		".........",
		".#.....#.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Bone Crypt: a ring of open graves round an island and its pillar, crossed by four bridges.
	"bone_moat": [
		".........",
		".........",
		".........",
		"..PP=PP..",
		"..P...P..",
		"..=.#.=..",
		"..P...P..",
		"..PP=PP..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Frozen Ossuary: a frozen lake round the island of its dais, one ice bridge out to it.
	"ice_isle": [
		".........",
		".........",
		".........",
		".........",
		"..PPPPP..",
		"..PoooP..",
		"..PoOoP..",
		"..PoooP..",
		"..P...P..",
		"..PP=PP..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Frozen Ossuary: a colonnade of ice pillars across the hall, holes in the ice before and after it.
	"ice_colonnade": [
		".........",
		".........",
		".........",
		"..P...P..",
		"..P...P..",
		".........",
		"#...#...#",
		".........",
		".........",
		".PP...PP.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Frozen Ossuary: four great holes in the ice, a cross of solid ice between them.
	"ice_cross": [
		".........",
		".........",
		".........",
		"PPP...PPP",
		"PPP...PPP",
		".........",
		".........",
		"PPP...PPP",
		"PPP...PPP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Ember Catacomb: a fortress wall with its gate open, a moat of lava in front of it.
	"ember_gate": [
		".........",
		".........",
		".........",
		".#.....#.",
		"WWW...WWW",
		".........",
		"PPP...PPP",
		"PPP...PPP",
		".........",
		".#.....#.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Ember Catacomb: the fire altar on its dais, lava welling up at the four corners round it.
	"ember_altar": [
		".........",
		".........",
		".........",
		".........",
		"PP.....PP",
		"P..ooo..P",
		"...oOo...",
		"P..ooo..P",
		"PP.....PP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Ember Catacomb: a horseshoe of lava round a basalt column, open towards the way in.
	"ember_ring": [
		".........",
		".........",
		".........",
		"..PPPPP..",
		"..P...P..",
		"..P.#.P..",
		"..P...P..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Glowcap Grotto: the great glowcap on its mound, fallen trunks lying round it.
	"grotto_heart": [
		".........",
		".........",
		".........",
		"..WWW....",
		".........",
		"...ooo...",
		"W..oOo..W",
		"W..ooo..W",
		".........",
		"....WWW..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Glowcap Grotto: a bog filling the cave, crossed by a long trunk bridge, logs along its banks.
	"grotto_bog": [
		".........",
		".........",
		".WWW.....",
		".........",
		"PPP===PPP",
		"PPP===PPP",
		"PPP===PPP",
		".........",
		".....WWW.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Glowcap Grotto: a fairy ring of trunks round an open glade, gaps on four sides.
	"grotto_ring": [
		".........",
		".........",
		".........",
		"..WW.WW..",
		".W.....W.",
		".W..#..W.",
		".........",
		".W.....W.",
		"..WW.WW..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Sandfall Tomb: an avenue of painted coffins on their plinths up to the sun altar.
	"tomb_avenue": [
		".........",
		".........",
		".........",
		"...ooo...",
		"...oOo...",
		"...ooo...",
		"..S...S..",
		"..S...S..",
		"..S...S..",
		"..S...S..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Sandfall Tomb: the tomb's sealed wall with its gate, quicksand pouring in on both sides.
	"tomb_gate": [
		".........",
		".........",
		".PP...PP.",
		".PP...PP.",
		".........",
		"WW#...#WW",
		".........",
		".........",
		"..#...#..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Sandfall Tomb: a great quicksand pit like a sunken pyramid, a column at each corner.
	"tomb_pyramid": [
		".........",
		".........",
		".........",
		".#.....#.",
		"...PPP...",
		"..PPPPP..",
		"...PPP...",
		".#.....#.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Drowned Vault: a flooded hall round an island of two columns, two broad bridges across.
	"vault_isle": [
		".........",
		".........",
		".........",
		"PPP===PPP",
		"PP.....PP",
		"PP.#.#.PP",
		"PP.....PP",
		"PPP===PPP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Drowned Vault: the great fountain on its dais, pools at the corners and walls of the old cistern.
	"vault_fountain": [
		".........",
		".........",
		".........",
		"PP.....PP",
		"PP.....PP",
		"...ooo...",
		"W..oOo..W",
		"W..ooo..W",
		".........",
		".PP...PP.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Drowned Vault: lock walls across the flood, each opened at the other end.
	"vault_locks": [
		".........",
		".........",
		".........",
		"WWWWWW...",
		"PPPPPP...",
		".........",
		"...PPPPPP",
		"...WWWWWW",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Amethyst Mine: the great geode on its dais, shafts sunk by the walls and props round it.
	"mine_crystal": [
		".........",
		".........",
		".........",
		"..#...#..",
		"P.......P",
		"P..ooo..P",
		"...oOo...",
		"...ooo...",
		".........",
		"..#...#..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Amethyst Mine: a timber stope wall across the cut, its way through between rock columns.
	"mine_stope": [
		".........",
		".........",
		".........",
		".PP...PP.",
		".........",
		"WW#...#WW",
		".........",
		"..W...W..",
		"..W...W..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Amethyst Mine: a hall of rock columns left standing to hold the roof, in two rows.
	"mine_columns": [
		".........",
		".........",
		".........",
		".#..#..#.",
		".........",
		".........",
		".#..#..#.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Whispering Library: the reading lectern on its dais under the dome, bookcases round it.
	"library_dome": [
		".........",
		".........",
		".........",
		".WWW.WWW.",
		".........",
		"...ooo...",
		"W..oOo..W",
		"W..ooo..W",
		".........",
		".WW...WW.",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Whispering Library: a wall of tall stacks across the hall, a gate in the middle and tables beyond.
	"library_stacks": [
		".........",
		".........",
		"..S...S..",
		"..S...S..",
		".........",
		"WWW...WWW",
		"..#...#..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Whispering Library: a long gallery of tables down the middle, shelves along both walls.
	"library_gallery": [
		".........",
		".........",
		".........",
		"W...S...W",
		"W...S...W",
		"W.......W",
		"W...S...W",
		"W...S...W",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Clockwork Foundry: the great anvil on its dais between two conveyor belts.
	"foundry_press": [
		".........",
		".........",
		".........",
		"BBBBBBBBB",
		".........",
		"...ooo...",
		"...oOo...",
		"...ooo...",
		".........",
		"BBBBBBBBB",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Clockwork Foundry: four coolant tanks round an iron column, walkways between.
	"foundry_tanks": [
		".........",
		".........",
		".........",
		".PP...PP.",
		".PP...PP.",
		"....#....",
		".PP...PP.",
		".PP...PP.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Clockwork Foundry: the furnace wall across the floor, iron columns at its gate, a belt beyond.
	"foundry_wall": [
		".........",
		".........",
		"BBBBBBBBB",
		".........",
		".........",
		"WW#...#WW",
		".........",
		".........",
		".#.....#.",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Starfall Abyss: the star well on its dais, the floor fallen into the stars at the corners.
	"abyss_well": [
		".........",
		".........",
		".........",
		"PPP...PPP",
		"PP.....PP",
		"...ooo...",
		"...oOo...",
		"...ooo...",
		"PP.....PP",
		"PPP...PPP",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Starfall Abyss: a floating island in the stars, reached by two bridges.
	"abyss_island": [
		".........",
		".........",
		".........",
		"PPP==PPPP",
		"P.......P",
		"P..#.#..P",
		"P.......P",
		"PPPP==PPP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Starfall Abyss: a field of broken floor, holes into the stars round two floating columns.
	"abyss_steps": [
		".........",
		".........",
		".........",
		".P.....P.",
		"....#....",
		"..P...P..",
		".........",
		"P...#...P",
		"..P...P..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Furnace Catacomb: the great crucible on its dais, a river of molten glass behind it.
	"furnace_crucible": [
		".........",
		".........",
		".........",
		"..PPPPP..",
		"P.......P",
		"P..ooo..P",
		"...oOo...",
		"...ooo...",
		".........",
		"..#...#..",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Furnace Catacomb: a wall of furnace mouths across the hall, its gate between two columns.
	"furnace_gate": [
		".........",
		".........",
		".........",
		".P.....P.",
		".........",
		"WW#...#WW",
		".........",
		".........",
		"PP.....PP",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
	# The Furnace Catacomb: three flues of molten glass down the hall, a column at the head of each.
	"furnace_flues": [
		".........",
		".........",
		"..#.#.#..",
		"..P.P.P..",
		"..P.P.P..",
		"..P.P.P..",
		"..P.P.P..",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
		".........",
	],
}

## The ground a mask lays (everything else in a layout is a skeleton, which stays).
const TERRAIN := ".#bcWoO^P=SB"


## Version 649 (12-critic review of 633, fix 3): rooms 1, 3 and 5 of each place, each built
## round one big structure of the place's own (its altar on a dais, a fortress wall and gate,
## a moat round an island, an avenue of coffins, a colonnade...), in place of the pit, chasm,
## ring and shrine every place shared (Room.PLAN_SETS, still used where a place has none).
const BIG := {
	"bone": ["ossuary", "bone_gate", "bone_moat"],
	"ice": ["ice_isle", "ice_colonnade", "ice_cross"],
	"ember": ["ember_gate", "ember_altar", "ember_ring"],
	"fungus": ["grotto_heart", "grotto_bog", "grotto_ring"],
	"sand": ["tomb_avenue", "tomb_gate", "tomb_pyramid"],
	"water": ["vault_isle", "vault_fountain", "vault_locks"],
	"mine": ["mine_crystal", "mine_stope", "mine_columns"],
	"library": ["library_dome", "library_stacks", "library_gallery"],
	"foundry": ["foundry_press", "foundry_tanks", "foundry_wall"],
	"abyss": ["abyss_well", "abyss_island", "abyss_steps"],
	"furnace": ["furnace_crucible", "furnace_gate", "furnace_flues"],
}


## This place's three big-structure rooms ([] for a place with none).
static func big() -> Array:
	var look := Floors.current()
	var key := str(look.get("set", ""))
	if not BIG.has(key):
		key = str(look.get("props", ""))
	return BIG.get(key, [])


## True when the plan has a dais (its centre piece) in it.
static func has_dais(plan: String) -> bool:
	if not MASKS.has(plan):
		return plan == "shrine"
	for row: String in MASKS[plan]:
		if row.contains("O"):
			return true
	return false


## This place's two plans ([] for a place with none: the Daily Crypt, the events).
static func own() -> Array:
	var look := Floors.current()
	var key := str(look.get("set", ""))
	if not PLANS.has(key):
		key = str(look.get("props", ""))
	return PLANS.get(key, [])


static func has(plan: String) -> bool:
	return MASKS.has(plan)


## `layout` with the plan's ground laid over it.
static func apply(layout: Array, plan: String) -> Array:
	var mask: Array = MASKS[plan]
	var out: Array = []
	var moved: Array[String] = []
	for row in Layouts.ROWS:
		var base: String = layout[row] if row < layout.size() else ".".repeat(Layouts.COLUMNS)
		var m: String = mask[row]
		var line := ""
		for col in Layouts.COLUMNS:
			var b := base[col] if col < base.length() else "."
			var mc := m[col]
			var ground := TERRAIN.contains(b)
			if mc != ".":
				line += mc
				if not ground:
					moved.append(b)
			else:
				line += "." if ground else b
		out.append(line)
	for ch in moved:
		_set_down(out, ch)
	return out


## Puts a skeleton on a free cell of the far half, clear of the plan's pits, walls and belts.
static func _set_down(out: Array, ch: String) -> void:
	for row: int in [2, 3, 1, 4, 5, 6, 7, 8, 9]:
		for col: int in [4, 2, 6, 1, 7, 3, 5, 0, 8]:
			var line: String = out[row]
			if line[col] != "." or _near(out, Vector2i(col, row), "P=WSB"):
				continue
			out[row] = line.substr(0, col) + ch + line.substr(col + 1)
			return


static func _near(out: Array, c: Vector2i, chars: String) -> bool:
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var r := c.y + dr
			var k := c.x + dc
			if r >= 0 and r < out.size() and k >= 0 and k < (out[r] as String).length() and chars.contains((out[r] as String)[k]):
				return true
	return false


# ---------------------------------------------------------------- the pieces

## A long piece lying along the room over two cells, `top` the far one: the place's own.
static func long_piece(room: Room, top: Vector3) -> void:
	var at := top + Vector3(0, 0, Room.CELL * 0.5)
	var kind := str(Floors.current().get("props", ""))
	# Jan 2 2027 (fix 7 of the build 1002 review, "floor 5 is the same coffin six times"): in the
	# Tomb the painted coffin takes turns with two sculpts, the Pharaoh's stepped burial altar
	# and a toppled giant statue, picked by where each stands so a row never repeats.
	if kind == "sand":
		var turn := int(roundf(at.z / Room.CELL) + roundf(at.x / Room.CELL) * 2.0)
		var pick: int = posmod(turn, LONG_SAND.size())
		if pick > 0:
			var sn := P._place(room, at, false)
			sn.rotation.y = float(LONG_SAND[pick][2]) + (PI if at.x > 0.0 else 0.0)
			if P._sculpt(sn, str(LONG_SAND[pick][0]), float(LONG_SAND[pick][1])):
				return
			sn.queue_free()
	var key := "long_" + kind
	if not P._baked.has(key):
		var parts := []
		match kind:
			"sand": C._coffin(parts)
			"library": _table(parts)
			_: _sarcophagus(parts)
		P._baked[key] = P._bake(parts)
	var n := P._place(room, at, false)
	n.rotation.y = PI if (int(absf(at.x) * 3.0 + absf(at.z) * 5.0) % 2 == 0) and kind != "sand" else 0.0
	P._mesh(n, P._baked[key])
	if kind == "library" or kind == "bone" or kind == "moon":
		var tc: Color = Floors.current().get("torch", Color(1.0, 0.7, 0.35))
		P._glow_pool(n, 2.6, Color(tc.r, tc.g * 0.85, tc.b * 0.6, 0.16))


## The Tomb's long pieces in turn: [sculpt, height, turn]; 0 is the drawn painted coffin.
const LONG_SAND := [["", 0.0, 0.0], ["tomb_altar", 1.05, PI / 2], ["fallen_pharaoh", 0.85, PI / 2]]


## The Bone Crypt's sarcophagus: a black stone chest on a step, its lid carved with a
## skull and crossed bones, candles burning at its head.
static func _sarcophagus(parts: Array) -> void:
	var stone := C._m(Color(0.24, 0.23, 0.26), 0.9)
	var lid := C._m(Color(0.34, 0.32, 0.35), 0.85)
	var edge := C._m(Color(0.55, 0.47, 0.34), 0.6)
	var bone := C._m(Color(0.9, 0.86, 0.75), 0.7)
	var dark := C._m(Color(0.04, 0.03, 0.03), 1.0)
	var wax := C._m(Color(0.95, 0.9, 0.78), 0.8)
	var flame := C._m(Color(1.0, 0.7, 0.25), 0.5, 3.0)
	C._box(parts, Vector3(0, 0.05, 0), Vector3(1.25, 0.1, 2.5), edge)
	C._box(parts, Vector3(0, 0.38, 0), Vector3(1.0, 0.6, 2.2), stone)
	C._box(parts, Vector3(0, 0.72, 0), Vector3(1.1, 0.1, 2.32), lid)
	C._box(parts, Vector3(0, 0.8, 0), Vector3(0.9, 0.08, 2.1), lid)
	C._box(parts, Vector3(0, 0.665, 0), Vector3(1.12, 0.03, 2.34), edge)
	C._skull(parts, Vector3(0, 0.98, -0.62), 0.5, bone, dark)
	for s: float in [-1.0, 1.0]:
		C._cyl(parts, Vector3(0, 0.87, 0.25), 0.035, 0.035, 0.9, bone, 6, Basis(Vector3.UP, s * 0.6) * Basis(Vector3.RIGHT, PI / 2))
	for sx: float in [-1.0, 1.0]:
		C._cyl(parts, Vector3(sx * 0.42, 0.92, -0.98), 0.05, 0.06, 0.16, wax, 8)
		C._ball(parts, Vector3(sx * 0.42, 1.05, -0.98), Vector3(0.035, 0.07, 0.035), flame)
	# a carved band of little skulls along each side
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			C._ball(parts, Vector3(sx * 0.51, 0.4, -0.75 + k * 0.5), Vector3(0.07, 0.08, 0.07), bone)


## The Library's reading table: dark oak on turned legs, open books, a candle and a skull.
static func _table(parts: Array) -> void:
	var oak := P._lib_mat("oak")
	var dark := P._lib_mat("oak_dark")
	var paper := P._lib_mat("paper")
	var wax := P._lib_mat("wax")
	var flame := P._lib_mat("flame")
	C._box(parts, Vector3(0, 0.78, 0), Vector3(1.15, 0.08, 2.35), oak)
	C._box(parts, Vector3(0, 0.7, 0), Vector3(1.0, 0.1, 2.2), dark)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			C._cyl(parts, Vector3(sx * 0.46, 0.36, sz * 1.0), 0.05, 0.065, 0.72, dark, 8)
	C._box(parts, Vector3(0, 0.18, 0), Vector3(0.08, 0.06, 1.9), dark)
	# open books, each two pages at a shallow V, and a closed stack
	for k in 2:
		var z := -0.55 + k * 1.0
		for s: float in [-1.0, 1.0]:
			C._box(parts, Vector3(s * 0.14, 0.845, z), Vector3(0.28, 0.025, 0.36), paper, Basis(Vector3.FORWARD, s * 0.12))
		C._box(parts, Vector3(0, 0.83, z), Vector3(0.6, 0.02, 0.4), P._lib_mat(P.BOOK_COLOURS[k]))
	for k in 3:
		C._box(parts, Vector3(0.3, 0.85 + k * 0.07, 0.05), Vector3(0.3, 0.065, 0.4), P._lib_mat(P.BOOK_COLOURS[(k + 2) % 4]), Basis(Vector3.UP, k * 0.25))
	C._cyl(parts, Vector3(-0.32, 0.92, 0.05), 0.05, 0.06, 0.2, wax, 8)
	C._ball(parts, Vector3(-0.32, 1.07, 0.05), Vector3(0.035, 0.07, 0.035), flame)


## A low wall in the place's own look, from column `a` to `b` of `row`. False where the
## place keeps the plain low wall.
static func low_wall(room: Room, row: int, a: int, b: int) -> bool:
	var kind := str(Floors.current().get("props", ""))
	if not kind in ["fungus", "library", "mine"]:
		return false
	var x0 := Room.cell_to_world(a, row).x - Room.CELL * 0.5
	var x1 := Room.cell_to_world(b, row).x + Room.CELL * 0.5
	if a == 0:
		x0 = -Room.HALF_W
	if b == Room.cols - 1:
		x1 = Room.HALF_W
	var z := Room.cell_to_world(a, row).z
	var w := x1 - x0
	var parts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = row * 31 + a * 7 + b
	match kind:
		"fungus": _log(parts, w, rng)
		"library": _bookcase(parts, w, rng)
		"mine": _barricade(parts, w, rng)
	var n := P._place(room, Vector3((x0 + x1) * 0.5, 0, z), false)
	var mi := P._mesh(n, P._bake(parts))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if kind == "fungus":
		P._glow_pool(n, maxf(w, 2.5), Color(0.45, 0.75, 1.0, 0.16))
	return true


## The Grotto: a great fallen trunk, mossy along its back, glowcaps growing out of it.
static func _log(parts: Array, w: float, rng: RandomNumberGenerator) -> void:
	var bark := P._grotto_mat("bark")
	var moss := P._grotto_mat("moss")
	var heart := P._grotto_mat("heart")
	var rings := P._grotto_mat("rings")
	var cap := C._m(Color(0.45, 0.75, 1.0), 0.5, 1.6)
	var stem := C._m(Color(0.8, 0.82, 0.72), 0.8)
	var along := Basis(Vector3.FORWARD, PI / 2)
	parts.append([P._cone(0.5, 0.56, w - 0.1, 10), P._xf(Vector3(0, 0.52, 0), Vector3.ONE, along), bark])
	parts.append([P._cone(0.36, 0.38, w - 0.5, 10), P._xf(Vector3(0, 0.78, 0.06), Vector3(1.0, 1.0, 0.7), along), moss])
	for e: float in [-1.0, 1.0]:
		parts.append([P._cone(0.4, 0.4, 0.02, 10), P._xf(Vector3(e * (w * 0.5 - 0.04), 0.52, 0), Vector3.ONE, along), heart])
		parts.append([P._cone(0.47, 0.47, 0.03, 10), P._xf(Vector3(e * (w * 0.5 - 0.05), 0.52, 0), Vector3(1, 1, 1), along), rings])
	var n := int(w / 0.7)
	for i in n:
		var x := -w * 0.5 + 0.5 + i * (w - 1.0) / maxf(1.0, n - 1)
		var h := rng.randf_range(0.12, 0.3)
		var at := Vector3(x + rng.randf_range(-0.15, 0.15), 1.0, rng.randf_range(-0.2, 0.25))
		C._cyl(parts, at + Vector3(0, h * 0.5, 0), 0.04, 0.05, h, stem, 6)
		C._ball(parts, at + Vector3(0, h, 0), Vector3(0.16, 0.08, 0.16) * rng.randf_range(0.8, 1.4), cap)
	# roots and a few stones at its foot
	for i in int(w / 1.4):
		C._ball(parts, Vector3(-w * 0.5 + 0.7 + i * 1.4, 0.1, rng.randf_range(-0.55, 0.55)), Vector3(0.22, 0.14, 0.2), P._grotto_mat("stone"))


## The Library: a low double-sided bookcase, books on both faces, a brass lamp on top.
static func _bookcase(parts: Array, w: float, rng: RandomNumberGenerator) -> void:
	var oak := P._lib_mat("oak")
	var dark := P._lib_mat("oak_dark")
	var h := 1.25
	C._box(parts, Vector3(0, h * 0.5, 0), Vector3(w - 0.06, h, 0.5), dark)
	C._box(parts, Vector3(0, h + 0.04, 0), Vector3(w, 0.08, 0.64), oak)
	C._box(parts, Vector3(0, 0.06, 0), Vector3(w, 0.12, 0.64), oak)
	var posts := int(w / 1.33) + 1
	for i in posts:
		var x := -w * 0.5 + 0.04 + i * (w - 0.08) / maxf(1.0, posts - 1)
		C._box(parts, Vector3(x, h * 0.5, 0), Vector3(0.08, h, 0.62), oak)
	for y0: float in [0.12, 0.66]:
		C._box(parts, Vector3(0, y0 + 0.52, 0), Vector3(w - 0.1, 0.03, 0.6), oak)
		for face: float in [-1.0, 1.0]:
			var x := -w * 0.5 + 0.12
			while x < w * 0.5 - 0.12:
				var bw := rng.randf_range(0.06, 0.11)
				var bh := rng.randf_range(0.3, 0.46)
				if rng.randf() < 0.07:
					x += bw
					continue
				var col: String = P.BOOK_COLOURS[rng.randi() % 4] if rng.randf() > 0.025 else "ghost"
				C._box(parts, Vector3(x + bw * 0.5, y0 + bh * 0.5 + 0.02, face * 0.2), Vector3(bw, bh, 0.2), P._lib_mat(col))
				x += bw + rng.randf_range(0.0, 0.01)
	# a reading lamp at one end and a skull at the other
	var lx := w * 0.5 - 0.35
	C._cyl(parts, Vector3(lx, h + 0.2, 0), 0.03, 0.06, 0.32, P._lib_mat("brass"), 8)
	C._ball(parts, Vector3(lx, h + 0.42, 0), Vector3(0.1, 0.1, 0.1), P._lib_mat("flame"))
	C._skull(parts, Vector3(-w * 0.5 + 0.35, h + 0.17, 0), 0.3, P._lib_mat("bone"), P._lib_mat("dark"))


## The Mine: a barricade of planks nailed across timber posts, a crate of ore at its foot.
static func _barricade(parts: Array, w: float, rng: RandomNumberGenerator) -> void:
	var wood := P._mine_mat("wood")
	var iron := P._mine_mat("iron")
	var crystal := P._mine_mat("crystal")
	var posts := int(w / 1.33) + 1
	for i in posts:
		var x := -w * 0.5 + 0.1 + i * (w - 0.2) / maxf(1.0, posts - 1)
		C._box(parts, Vector3(x, 0.65, 0), Vector3(0.2, 1.3, 0.2), wood)
		C._box(parts, Vector3(x, 1.32, 0), Vector3(0.26, 0.06, 0.26), iron)
	for k in 3:
		var y := 0.3 + k * 0.38
		C._box(parts, Vector3(0, y, 0.12), Vector3(w - 0.05, 0.22, 0.07), wood, Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)))
		C._box(parts, Vector3(0, y, -0.12), Vector3(w - 0.05, 0.22, 0.07), wood, Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)))
	# a cross brace on each bay, and nails
	for i in posts - 1:
		var x0 := -w * 0.5 + 0.1 + i * (w - 0.2) / maxf(1.0, posts - 1)
		var x1 := -w * 0.5 + 0.1 + (i + 1) * (w - 0.2) / maxf(1.0, posts - 1)
		var mid := Vector3((x0 + x1) * 0.5, 0.68, 0.17)
		var ln := Vector2(x1 - x0, 0.8).length()
		C._box(parts, mid, Vector3(ln, 0.14, 0.05), wood, Basis(Vector3.BACK, atan2(0.8, x1 - x0)))
	var cx := rng.randf_range(-w * 0.3, w * 0.3)
	C._box(parts, Vector3(cx, 0.22, 0.45), Vector3(0.55, 0.44, 0.45), wood)
	for k in 4:
		P._prism(parts, Vector3(cx - 0.15 + k * 0.1, 0.42, 0.45), Vector3(rng.randf_range(-0.4, 0.4), 1.0, rng.randf_range(-0.3, 0.3)), 0.2, 0.05, crystal)


# ---------------------------------------------------------------- the Foundry's belts

const BELT_PUSH := 1.7

## The belt lanes of a room (built by Room._read_layout): each {"z", "dir"}.
static func build_belt(room: Room, row: int, dir: float) -> Dictionary:
	var z := Room.cell_to_world(0, row).z
	var q := PlaneMesh.new()
	q.size = Vector2(Room.HALF_W * 2.0, Room.CELL * 0.92)
	var b := MeshInstance3D.new()
	b.mesh = q
	var mat := Forgemaster._belt_mat(dir).duplicate() as ShaderMaterial
	mat.set_shader_parameter("speed", BELT_PUSH)
	mat.set_shader_parameter("fade", 1.0)
	b.material_override = mat
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(b)
	b.position = Vector3(0, 0.035, z)
	# iron rails along both edges, and the rollers' ends showing at the walls
	var iron := P._iron_mat("iron_dark")
	var brass := P._iron_mat("brass")
	for s: float in [-1.0, 1.0]:
		var r := U.box(room, Vector3(Room.HALF_W * 2.0, 0.1, 0.12), iron, Vector3(0, 0.05, z + s * Room.CELL * 0.5))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-Room.HALF_W + 0.25, Room.HALF_W - 0.25]:
		var c := U.cylinder(room, 0.22, Room.CELL * 0.95, brass)
		c.position = Vector3(x, 0.12, z)
		c.rotation.x = PI / 2
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"z": z, "dir": dir, "w": Room.CELL}


## Carries whoever stands on a belt (the hero unless dashing, and skeletons).
static func carry(room: Room, belts: Array, dt: float) -> void:
	for a: Actor in Actor.all:
		if not is_instance_valid(a) or a.dead:
			continue
		if a is Hero and (a as Hero).is_dashing():
			continue
		if a is Enemy and (a as Enemy).is_boss:
			continue
		for l: Dictionary in belts:
			if absf(a.global_position.z - float(l.z)) < float(l.w) * 0.5:
				var step := Vector3(float(l.dir) * BELT_PUSH * dt, 0, 0)
				a.global_position = room.resolve_move(a.global_position, step, a.radius)
				break
