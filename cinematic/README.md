# Opening cinematic

- `intro.mp4`: the finished video (1080 x 1920, 30 fps, 18 s). Version 2, waiting for Jesse's OK before it goes into the game.
- `storyboard.md`: the shot list.
- `clips/`: each shot on its own (filmed inside the game with the real art).
- `src/`: how it was made. `cine.gd` + `trailer.gd` are extra autoloads for a SCRATCH copy of the game only
  (never add them to this project), `override.cfg` sets a 1080x1920 window, `film.sh SHOT SECONDS` films a shot,
  `foot.sh` records gameplay, `edit.py` builds the video, `mix.py` the sound (game music + game sound effects).

This folder has a `.gdignore` so Godot skips it, and it is left out of the app exports.

## AI version (v3, Dec 1 2026)
`intro_ai.mp4` (18.1 s, 1080x1920, 30 fps). The first 15.1 s is an AI clip made in Canva (H3 Max, 9:16, 768x1344 24 fps,
raw copy in `ai/canva_h3max_raw.mp4`) from the game's own art as reference pictures (`refs/`). It is upscaled to
1080x1920 30 fps, the top of the skeleton-rows shot is darkened, and the hook line and the real BONE CHAIN logo
title card are drawn in code (`src/edit_ai.py`, which reuses the title card from `src/edit.py`). Sound: the AI clip's own
score plus the game's King roar, slam, boom and burn sounds (`src/mix_ai.py`).

## Polished in-game film (v4) + startup sting (v2), Dec 1 2026
Jesse: "people shouldn't think it's AI, it should look like the game". The text-free v2 film (`ai/v2_clean_720.mp4`)
was relit by Runway Aleph 2 with a light-touch prompt (same models, shots, moves; only lighting, fog, glow,
materials): `ai/runway_aleph2_film_raw.mp4`. Runway lost the red-hot chain, so the first 1.5 s uses the chain from the
Kling o3 run (`ai/kling_o3_sting_raw.mp4`). `src/edit_rw.py film|sting` adds eye bloom on the King, the hook line and
the code-drawn logo title. `intro_polished.mp4` (18.5 s, first launch; sound = v2 mix) and `startup_sting.mp4`
(5.5 s, every launch: hot chain, King's eyes, logo slam; sound `src/sting_mix.py`).

## v5 "Wake-Up Call" (script_v3.md) — all in-engine, no AI
- `intro_wake_up_call.mp4` (21.4 s, first launch): King asleep on floor 10 → gate bursts on floor 1, eyes wake in a wave →
  the chain kills, the last skeleton is knocked into a pit → falls past Tomb, Mine, Foundry, Abyss → lands on the King,
  crown flies, eyes ignite, roar, "You woke the King." → the Rogue gulps and jumps in → BONE CHAIN logo slam.
- `startup_sting_v3.mp4` (5.0 s, every launch): the bonk + short logo.
- Shots: `src/cine.gd` (king_sleep, door_top, chain_pit, fall, bonk, rogue_jump), filmed with `film.sh shot secs`.
- Edit: `python3 src/edit_v3.py OUT.mp4 film|sting|clean`; sound: `python3 src/mix_v3.py OUT.wav film|sting`.
