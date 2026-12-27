# Foger vape

A three.js model of the device in the reference video, built in code (no scans or downloaded meshes).

- `model.js` – `createDevice()` returns `{ root, battery, pod, materials }`, in millimetres, +Y up.
- `viewer.js`, `index.html` – turntable viewer. Serve the folder over HTTP, for example `npx serve foger-vape`.
- `foger-vape.glb` – the same model in metres, about 27,000 triangles, for a game engine.

The outer dimensions (52 × 98 × 30 mm) come from fitting camera poses to six video frames, with the battery height assumed to be 80 mm. Proportions are measured, absolute scale is not.
