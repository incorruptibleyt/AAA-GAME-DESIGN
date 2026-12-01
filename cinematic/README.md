# Opening cinematic

- `intro.mp4`: the finished video (1080 x 1920, 30 fps, 18 s). Version 2, waiting for Jesse's OK before it goes into the game.
- `storyboard.md`: the shot list.
- `clips/`: each shot on its own (filmed inside the game with the real art).
- `src/`: how it was made. `cine.gd` + `trailer.gd` are extra autoloads for a SCRATCH copy of the game only
  (never add them to this project), `override.cfg` sets a 1080x1920 window, `film.sh SHOT SECONDS` films a shot,
  `foot.sh` records gameplay, `edit.py` builds the video, `mix.py` the sound (game music + game sound effects).

This folder has a `.gdignore` so Godot skips it, and it is left out of the app exports.
