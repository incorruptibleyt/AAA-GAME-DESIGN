# Rebuilding the film

Run from this folder. Needs Node with Playwright, ffmpeg, fluidsynth with the FluidR3 GM soundfont, and Python with `kokoro-onnx soundfile scipy mido` (kokoro-onnx is only used to work out mouth shapes).

The finished dialogue is in `voice/`, one file per line, so you can start at step 3.

1. To replace a line with your own recording, save it over the file in `voice/` (mono, 24 kHz WAV). If the words change, update them in `voice/text.json`.
2. To cast or record new synthetic takes, get the Qwen3-TTS 1.7B VoiceDesign and Base models (Apache 2.0) into `models/`, then `pip install qwen-tts`. `casting.py` creates the character voices from a description, `takes.py` records takes of each line using `refs.json`, and `voices.py` picks and trims the best ones.
   Very short lines sound better inside a longer sentence. `g9.wav` (“Uh, yeah?”) and `g10.wav` (“Ah, it was just a wrong number.”) were recorded separately, so running `voices.py` again would replace them.
3. `python mix.py` builds the score, effects and mouth timing (`mix.wav`, `lines.json`, `env.json`).
4. `node render.js video 0 2448 picture.mp4` draws every frame. Split the range across processes to go faster.
5. `ffmpeg -i picture.mp4 -i mix.wav -c:v copy -c:a aac line-four.mp4`

- `kit.js`: drawing and painting tools
- `rig.js`: the characters and their costumes
- `scenes.js`: the sets
- `sets.js` and `lives.js`: the other lives in the wall of windows, and the four callers seen up close
- `shots.js`: the cut list, camera moves and acting

To check single frames: `mkdir -p st && node render.js stills 7 27 63.9`.

Fonts: Shrikhand, Bungee and Patrick Hand (SIL Open Font License).
