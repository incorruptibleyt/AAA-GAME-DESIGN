# Rebuilding the scene

Run from this folder. Needs Node with Playwright, ffmpeg, and Python with `kokoro-onnx soundfile scipy`.

1. Put `kokoro-v1.0.onnx` and `voices-v1.0.bin` (from the kokoro-onnx GitHub releases, `model-files-v1.0`) in `kok/`.
2. `mkdir -p voice && python voices.py` records the dialogue.
3. `python mix.py` builds the score, effects and mouth timing (`mix.wav`, `lines.json`).
4. `node render.js video 0 1440 picture.mp4` draws every frame.
5. `ffmpeg -i picture.mp4 -i mix.wav -c:v copy -c:a aac line-four.mp4`

Characters are in `rig.js`; shots, acting and timing are in `scenes.js`. To check single frames: `mkdir -p st && node render.js stills 7 27 39.2`.

Fonts: Shrikhand, Bungee and Patrick Hand (SIL Open Font License).
