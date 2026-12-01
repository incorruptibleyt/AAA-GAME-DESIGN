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
