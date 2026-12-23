# Our copy of the Godot engine

The game runs on Godot 4.7.2 (MIT licence, https://godotengine.org) with one change:
`free-parse-trees.patch`.

**Why.** Godot reads every script when the game opens and keeps its working notes (the "parse
trees") for scripts that use each other. It never throws them away, about 2 KB for each line
of code: https://github.com/godotengine/godot/issues/125836. Bone Chain has 142,000 lines, so
that was about 300 MB on every phone, and a 3 to 4 GB phone closes a game that big.

**The change.** Once nothing has been loading for 60 frames, the notes are thrown away. The
scripts themselves stay, so nothing plays differently. A script that is loaded later, in the
middle of a run, would make Godot read its neighbours again (a hitch), so the game loads all
of its scripts at the start (`LATE_SCRIPTS` in scripts/game.gd).

**How it is built.** `.github/workflows/build-engine.yml` builds it when the patch changes and
posts the files on the "engine" release. `.github/workflows/android-build.yml` checks them
against `SHA256SUMS` and puts them into Godot's own Android templates (`use_engine.py`).

**Going back to the plain engine.** Delete `engine/SHA256SUMS`: the Android build then uses
Godot's own files. When a Godot release has the fix (pull request 124242), do that for good.
