# Foger vape

A three.js model of the device in the reference video, built in code (no scans or downloaded meshes).

- `model.js` – `createDevice()` returns `{ root, battery, pod, screen, materials }`, in millimetres, +Y up.
- `screen.set({ on, mode, bars, count, value })` drives the display: `mode` is `'NORM'` or `'BOOST'`, `bars` is 0 to 4, `count` and `value` are the upper and lower numbers.
- `viewer.js`, `index.html` – turntable viewer. Serve the folder over HTTP, for example `npx serve foger-vape`.
- `foger-vape.glb` – the same model in metres, about 30,000 triangles, for a game engine. Its screen is lit in normal mode; set the screen material’s emissive strength to 0 to turn it off.

The outer dimensions (52 × 98 × 30 mm) come from fitting camera poses to six video frames and three photos, with the battery height assumed to be 80 mm. Proportions are measured, absolute scale is not.
