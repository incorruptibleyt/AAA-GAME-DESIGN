# Bone Chain opening cinematic: storyboard

**Length:** about 25 seconds. **Mood:** dark and epic: slow, heavy, torch-lit, then one burst of speed.
**Shape:** portrait 1080 x 1920 at 30 fps (the game is played upright on phones).
**How it is made:** every shot is filmed inside the game with the real KayKit models, so the heroes,
skeletons and crypts look exactly like the game in every cut. No AI video, so nothing changes shape
between shots and no credits are spent. Words (logo, tagline) are drawn as crisp pictures, never by a
video model.

**Sound:** the game's own boss music (`audio/music/bc_boss.ogg`) cut to the shots, with the game's own
sound effects (torches, skeleton waking, war cry, bolt, chain, slam).

| # | Time | Shot | What you see | Built from (real game art) |
|---|------|------|--------------|----------------------------|
| 0 | 0.0 to 2.0 s | **Logo bumper** | Black. One link of a red-hot iron chain fades up, glows, and cools to gold. No words (you chose "game logo only", no studio name, for the first intro). | Chain link from the app icon colours and the in-game chain effect |
| 1 | 2.0 to 5.5 s | **The crypt wakes** | Pitch dark. Two torches catch, one after the other. The camera drifts down over the floor 1 flagstones onto the crowned-skull Bone Chain seal in the floor. Dust in the torchlight. | Floor 1 Bone Crypt (flagstones, grave slabs, seal), torches |
| 2 | 5.5 to 8.5 s | **Eyes in the dark** | Rows of skeletons stand in the gloom. Their eyes light up one pair at a time, front to back. At the very back, on a throne, a crown starts to glow. | Skeleton minions, warriors, archers with the glowing-eye look; Skeleton King's crown |
| 3 | 8.5 to 11.5 s | **The way down** | The camera falls through the floor and down the levels: a quick cut through the Sandfall Tomb, the Amethyst Mine, the Clockwork Foundry, and the Starfall Abyss, each about 0.7 s, each darker and stranger. | Floors 5, 7, 9, 10 rooms and their own skeletons |
| 4 | 11.5 to 14.5 s | **The heroes** | Back at the top of the stairs. Low camera. Knight, Barbarian, Mage and Rogue step into the torchlight side by side, weapons up. | The 4 heroes in their default outfits |
| 5 | 14.5 to 19.0 s | **The chain** | The skeletons charge. The Rogue dashes through, time slows for a moment, one bolt bursts the first skeleton and a burning chain leaps from it to the next, and the next, five in a row, bones flying. | Real game attack, dash, chain and bone-burst effects |
| 6 | 19.0 to 21.5 s | **The King rises** | The Skeleton King stands up from the throne, roars, and the camera slams in on its burning eyes. Cut to black on the roar. | Skeleton King boss model and roar |
| 7 | 21.5 to 25.0 s | **Title card** | The BONE CHAIN logo slams down with a shockwave and embers. Under it: "Dash. Chain. Descend." Then the title screen fades in behind it. | `art/ui/logo.png` (the real logo), the game's tagline |

## In the game

- Plays on the **first launch only**, with a **"Tap to skip"** button in the corner from the first second.
- After that, the game keeps its quick 5-second logo intro so it still opens fast. (A "Watch intro" button in Settings can replay the cinematic.)
- Godot can't play .mp4 inside the game, so there are two files: `cinematic/intro.mp4` (1080p, to watch and share) and a game copy in Godot's own video format (.ogv). The game copy is 720 x 1280 to keep the download small, about 4 to 6 MB.
- It ends on the same logo spot as the title screen, so the hand-off to the menu is seamless.

## Files

- `cinematic/clips/` : one video per shot (filmed in the game)
- `cinematic/intro.mp4` : the finished video
- `cinematic/storyboard.md` : this plan
