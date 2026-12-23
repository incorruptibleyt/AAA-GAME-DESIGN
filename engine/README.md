# Our copy of the Godot engine

The game runs on Godot 4.7.2 (MIT licence, https://godotengine.org) with two changes, one
patch file each.

## free-parse-trees.patch: about 230 MB less memory

**Why.** Godot reads every script when the game opens and keeps its working notes (the "parse
trees") for scripts that use each other. It never throws them away, about 2 KB for each line
of code: https://github.com/godotengine/godot/issues/125836. Bone Chain has 142,000 lines, so
that was about 300 MB on every phone, and a 3 to 4 GB phone closes a game that big.

**The change.** Once nothing has been loading for 60 frames, the notes are thrown away. The
scripts themselves stay, so nothing plays differently. A script that is loaded later, in the
middle of a run, would make Godot read its neighbours again (a hitch), so the game loads all
of its scripts at the start (`LATE_SCRIPTS` in scripts/game.gd).

## skip-unused-shader-variants.patch: shorter loading

**Why.** A phone turns every material into small graphics programs the first time it is drawn, one
for each mix of lights. Godot's Compatibility renderer also makes four more for every material,
with every kind of light at once, as a spare to draw with while the right one is being made. It
never does (the line that would use them says `if (false)`, "TODO"). Measured in our game: 832
of the 1,329 programs the loading screen made were these, and they are the biggest ones. They
were also read back from the phone's storage at every launch and kept in memory.

**The change.** For the 3D scene's shader only, those four are not made, and the ones an older
engine left in the phone's store are skipped. What is really drawn is made as before.

Pretend phone (engine/phone_test), build 955 with and without it: a new player's first loading
28 s instead of 72 s, the second one 12 s instead of 22 s; no shader errors, same pictures.

## Building it

**How it is built.** `.github/workflows/build-engine.yml` builds it when a patch changes and
posts the files on the "engine" release. `.github/workflows/android-build.yml` checks them
against `SHA256SUMS` and puts them into Godot's own Android templates (`use_engine.py`).

**Going back to the plain engine.** Delete `engine/SHA256SUMS`: the Android build then uses
Godot's own files. When a Godot release has the fix (pull request 124242), do that for good.
