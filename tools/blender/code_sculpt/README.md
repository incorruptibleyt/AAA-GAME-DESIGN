Code-only sculpts (Opus 5.6), lab test Dec 22 2026. Both are in the game since BUILD 2026-12-19zn.
kit.py + build.py = helpers; cat.py, spore.py = the two models (need bpy 5.x, numpy, scikit-image, fast_simplification; go.sh shows the call). ../models = finished GLBs.
Sporemother: art/original/foes/sporemother.glb + sporemother_glow.webp (BUILD 19zn).
Cat: art/original/tavern/tavern_cat.glb, made smaller by strip_glow.py; bone_tavern.gd _make_cat, _cat_tick.
