# Cell Rush (working title)

A one-thumb neon hover racer in three.js. All models, textures, sounds and music are generated in code; there are no imported art files.

- `rules.js` – the race: movement, energy, districts, hazards, chains, collisions. No graphics.
- `progress.js` – sparks, ships, upgrades, missions, the daily course and saved data. Costs and mission targets live here.
- `cell.js` – the power cell and the loose energy capsules.
- `ships.js` – the four ships: hulls, wings, engines, painted liveries and flames.
- `obstacles.js` – barriers, towers, drones, glass gates, beams, haulers, launch pads and capsules.
- `city.js` – buildings for each district, signs, street lamps, air traffic and the ground.
- `shapes.js` – shared modelling tools: lofted surfaces, painted panels, joining.
- `world.js` – sky, road, scenery over the road, effects, camera. Puts everything together.
- `sound.js` – synthesised music and effects.
- `main.js`, `index.html` – controls, screens, main loop.
- `test.mjs` – bots that check the course can always be cleared, that skill pays and that ships unlock at a fair pace: `node racer/test.mjs`.

Everything is earned by playing. Nothing is sold and no reward is random. Progress is kept in the browser on that device.

Serve the folder over HTTP to play, for example `npx serve racer`. three.js 0.178 (MIT licence) is included in `lib/`; the Oxanium font (Open Font License) loads from Google Fonts.
