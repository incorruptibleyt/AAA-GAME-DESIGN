# Rebuilding the film

Run from this folder. Needs Node with Playwright, ffmpeg, fluidsynth with the FluidR3 GM soundfont, and Python with `kokoro-onnx soundfile scipy mido`.

1. Put `kokoro-v1.0.onnx` and `voices-v1.0.bin` (from the kokoro-onnx GitHub releases, `model-files-v1.0`) in `kok/`.
2. `mkdir -p voice && python voices.py` records the dialogue: one unprocessed voice per character, a set pace for each line, and breaths between thoughts.
3. `python mix.py` builds the score, effects and mouth timing (`mix.wav`, `lines.json`, `env.json`).
4. `node render.js video 0 2448 picture.mp4` draws every frame. Split the range across processes to go faster.
5. `ffmpeg -i picture.mp4 -i mix.wav -c:v copy -c:a aac line-four.mp4`

- `kit.js`: drawing and painting tools
- `rig.js`: the characters and their costumes
- `scenes.js`: the sets
- `shots.js`: the cut list, camera moves and acting

To check single frames: `mkdir -p st && node render.js stills 7 27 63.9`.

Fonts: Shrikhand, Bungee and Patrick Hand (SIL Open Font License).
