# Is everything a run draws made ready at launch?

A phone makes a small graphics program for each new kind of material, for the lights it is drawn
in, the first time it is drawn: a stutter of 50 to 200 ms if that happens in a fight. The loading
screen (`scripts/warmup.gd` and `scripts/warm_more.gd`) draws one of each first. New art can bring
new kinds. This finds the ones it misses. Work in a lab copy, never in the game's folder.

**1. Which kinds are missing** (no screen needed). `trace_keys.gd` lists the kinds of material on
screen, each once. In the lab copy, print `keys_of(Game.get_tree().root)` after each warm-up step,
and every few frames in the robot's `_process` once a run has begun. Play every floor, boss,
special, race and event with the robot (`--headless --fixed-fps 30 -- autoplay god ...`). A kind
seen in a run and not in the warm-up is missing: add it to `warm_more.gd`.

**2. Are they made for the right lights?** Draw a robot run on a real screen (xvfb) at 270x600
with an empty `user://shader_cache`, one frame in 15, and read the store afterwards with
`shader_cache.py`: it lists every program by its lights. Compare with the store after a full
warm-up. Use the robot for both: a lab script that opens the title during the warm-up puts the
title's spotlights in the picture, and everything is then prepared for lights a run never has.

What it found on Dec 23 2026: the warm-up ran without the hero's own two lights, which a run has
had since version 642 (Dec 4), so nearly everything was made twice, the second time in fights.
Floor 3 made 122 programs while playing before the change, 15 after it. **A new light in a run
must also be on during the warm-up** (`Warmup.busy`), and a title light must be off in a run.
