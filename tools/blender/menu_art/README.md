# Menu art (December 2026, build 2026-12-20t)

Real 3D scenes written in code (Blender, no picture generator), rendered flat on, for the walls and
props behind the menus. They replaced decorations that were drawn with polygons in the game.

Needs bpy 5.x, numpy, scipy, scikit-image (see ../code_sculpt/README.md). Every file writes to the
folder in the variable OUT, for example `OUT=/tmp/art python walls.py crypt`.

| File | What it makes | Where the game uses it |
| --- | --- | --- |
| mkit.py | the kit: materials, lights, tile(), prop(), show() | all of the files below |
| walls.py | ten walls that repeat, NAME_c (colour) and NAME_n (slope and shine) | art/ui/places, menu_backdrop.gd |
| props.py | what hangs on them or stands before them | art/ui/places, menu_backdrop.gd, curse_altar.gd |
| sky.py | the night sky, the moon | art/ui/places, menu_backdrop.gd, event_art.gd, event_launch.gd |
| scenes.py | the Crypt Race hall and the places on the MODES cards | art/ui/places, start_line.gd, hud.gd |
| modes.py | puts the game's own heroes and bosses into them, and the Crypt Pass cards | art/ui/places |
| prizes.py | coin, coins, purse, bones, gems, clover, scroll, cup, league medals | art/ui/prizes, hud.gd, race_screen.gd |
| event.py | snowflake, moon shard, snow globe, jade disc, crystal points | art/ui/prizes, event_art.gd, hunt_stage.gd |
| sets.py | each hero's room, the shop's window, awning, shelves and stands | art/ui/sets (set_cards.gd holds their edges), art/ui/places |
| button.py | the button: an iron tray, a gold bead, enamel in greys that the game tints | art/ui/places/plate*, plate_box.gd |

art/ui/prizes/box_* and dragon_* are pictures of the game's own chests and dragons, art/ui/heroes/stand_*
and the people on the MODES cards are pictures of its own heroes and bosses, all taken in the game.
