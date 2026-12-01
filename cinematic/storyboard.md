# Bone Chain opening cinematic: storyboard

**Length:** about 18 seconds (tightened Nov 30: hook line + ends inside the first room). **Mood:** dark and epic: slow, heavy, torch-lit, then one burst of speed.
**Shape:** portrait 1080 x 1920 at 30 fps (the game is played upright on phones).
**How it is made:** every shot is filmed inside the game with the real KayKit models, so the heroes,
skeletons and crypts look exactly like the game in every cut. No AI video, so nothing changes shape
between shots and no credits are spent. Words (logo, tagline) are drawn as crisp pictures, never by a
video model.

**Sound:** the game's own boss music (`audio/music/bc_boss.ogg`) cut to the shots, with the game's own
sound effects (torches, skeleton waking, war cry, bolt, chain, slam).

| # | Time | Shot | What you see | Built from (real game art) |
|---|------|------|--------------|----------------------------|
| 0 | 0.0 to 1.5 s | **Logo bumper** | Black. One link of a red-hot iron chain fades up, glows, and cools to gold. No words. | Chain link in the app icon colours and the in-game chain effect |
| 1 | 1.5 to 4.0 s | **The crypt wakes** | Pitch dark. Two torches catch. The camera drifts down onto the crowned-skull Bone Chain seal in the floor. | Floor 1 Bone Crypt (flagstones, grave slabs, seal), torches |
| 2 | 4.0 to 6.5 s | **Eyes in the dark** | Rows of skeletons light their eyes one pair at a time, front to back. | Skeleton minions, warriors, archers with glowing eyes |
| 3 | 6.5 to 8.5 s | **The way down** | Fast fall through the Sandfall Tomb, Amethyst Mine, Clockwork Foundry and Starfall Abyss, 0.5 s each. | Floors 5, 7, 9, 10 rooms and their skeletons |
| 4 | 8.5 to 11.0 s | **The King waits** | At the very bottom the Skeleton King rises from its throne and roars; the camera slams in on its eyes. Hook line fades in: *"The Skeleton King waits at the bottom."* | Skeleton King boss model and roar; text drawn as a crisp picture |
| 5 | 11.0 to 15.0 s | **The chain** | Smash cut to the Rogue dashing in. Time slows, one bolt bursts a skeleton and a burning chain leaps through five in a row, bones flying. | Real game dash, chain and bone-burst effects |
| 6 | 15.0 to 18.0 s | **Title, then play** | The BONE CHAIN logo slams down with "Dash. Chain. Descend.", glides away, and the camera settles into the first tutorial room with the Rogue ready: the player is now in control. | `art/ui/logo.png` (the real logo), the game's tagline, tutorial room 1 |

## In the game

- Plays on the **first launch only**, with a **"Tap to skip"** button in the corner from the first second.
- After that, the game keeps its quick 5-second logo intro so it still opens fast. (A "Watch intro" button in Settings can replay the cinematic.)
- Godot can't play .mp4 inside the game, so there are two files: `cinematic/intro.mp4` (1080p, to watch and share) and a game copy in Godot's own video format (.ogv). The game copy is 720 x 1280 to keep the download small, about 4 to 6 MB.
- On the first launch it ends inside the first tutorial room, so the player goes straight from the video into play.

## Files

- `cinematic/clips/` : one video per shot (filmed in the game)
- `cinematic/intro.mp4` : the finished video
- `cinematic/storyboard.md` : this plan
