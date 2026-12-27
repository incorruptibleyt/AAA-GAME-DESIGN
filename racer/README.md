# Cell Rush (working title)

A one-thumb neon hover racer in three.js. All models, textures, sounds and music are generated in code; there are no imported art files.

- `rules.js` – the race: movement, energy, spawning, collisions. No graphics.
- `cell.js` – the power cell, the ship and the energy capsules.
- `world.js` – sky, city, road, obstacles, effects, camera.
- `sound.js` – synthesised music and effects.
- `main.js`, `index.html` – controls, screens, main loop.
- `test.mjs` – bots that check the course is always clearable and the difficulty is balanced: `node racer/test.mjs`.

Serve the folder over HTTP to play, for example `npx serve racer`. three.js (MIT licence) loads from jsDelivr and the Oxanium font (Open Font License) from Google Fonts.
