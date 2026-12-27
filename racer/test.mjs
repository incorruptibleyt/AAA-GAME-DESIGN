// Plays the course with simple bots and checks the saved progress. Run with: node racer/test.mjs
import { Run, LANES, ZONE, isHard, GEAR } from './rules.js';
import * as P from './progress.js';
import assert from 'node:assert';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

// The parts do not depend on each other, so run them side by side: node racer/test.mjs, or name one part.
const part = process.argv[2], parts = {};
if (!part) {
  const all = ['fair', 'fairBoost', 'rules', 'players', 'ships', 'progress'], codes = await Promise.all(all.map(p => new Promise(done => { let t = ''; const c = spawn(process.execPath, [fileURLToPath(import.meta.url), p]); c.stdout.on('data', d => t += d); c.stderr.on('data', d => t += d); c.on('close', code => { console.log(`-- ${p}: ${code ? 'FAILED' : 'passed'}\n${t.trim()}`); done(code); }); })));
  if (codes.some(Boolean)) process.exit(1); console.log('all checks passed'); process.exit(0);
}

// look: seconds between glances; slip: how often it daydreams; boost: 'never' | 'glass' | 'smart' | 'always'
function play(seed, { look = .12, boost = 'glass', lesson = false, limit = 900, perfect = false, slip = 0, gear, keep } = {}) {
  const r = new Run({ seed, lesson, gear }), rs = [seed % 2147483646 + 1], rnd = () => (rs[0] = (rs[0] * 16807) % 2147483647) / 2147483647, by = {}; let t = 0;
  while (!r.over && r.time < limit) {
    if ((t += 1 / 60) > look) {
      t = 0;
      const near = r.items.filter(i => i.at + (i.len ?? 0) > r.dist - 1.6 && i.at < r.dist + r.speed * .95).sort((a, b) => a.at - b.at);
      const glass = near.find(i => i.kind === 'glass'); r.toggleBoost(boost === 'always' || (boost === 'smart' && r.full > .8) || (boost !== 'never' && !!glass));
      const daydream = Math.sin(Math.floor(r.dist / 45) * 91.7 + seed) * .5 + .5 < slip, pad = daydream ? null : near.find(i => i.kind === 'pad' && i.at > r.dist);
      const wall = daydream ? null : near.find(i => isHard(i) && !(i.kind === 'low' && r.y > 0 && i.at - r.dist < 16));
      let open = [0, 1, 2];
      if (wall) { const row = near.filter(i => isHard(i) && i.at < wall.at + (wall.len ?? 0) + 1 && i.at + (i.len ?? 0) > wall.at - 1); open = open.filter(l => !row.some(i => i.kind === 'drone' ? [i.from, i.to].includes(LANES[l]) : i.x === LANES[l])); }
      const go = goal => { if (goal !== r.lane) r.steer(Math.sign(goal - r.lane)); };
      if (pad && (!wall || pad.at < wall.at + 1)) go(LANES.indexOf(pad.x));
      else if (!open.length) { const low = near.find(i => i.kind === 'low'); if (low && low.at - r.dist < r.speed * .3) r.jump(); }
      else {
        const prize = near.find(i => i.kind === 'capsule' && i.at > r.dist && rnd() > slip * 2) || near.find(i => i.kind === 'spark' && !i.rich && i.at > r.dist + 3), like = prize ? LANES.indexOf(prize.x) : r.lane;
        const first = prize && (!wall || (prize.at < wall.at - r.speed * .4 && wall.at > r.dist + 2));
        go(first || open.includes(like) ? (like < 0 ? r.lane : like) : open.sort((a, b) => Math.abs(a - r.lane) - Math.abs(b - r.lane))[0]);
      }
    }
    r.step(1 / 60); for (const e of r.events) if (e.type === 'crash') by[e.kind] = (by[e.kind] ?? 0) + 1; r.events = [];
    assert(r.energy <= r.gear.max && r.items.length < 400 && Number.isFinite(r.x + r.y + r.score) && r.mult >= 1 && r.mult <= 5);
    if (perfect) r.energy = r.gear.max;
  }
  return { ...r.stats, by, run: keep && r, dist: r.dist, time: r.time, score: r.score, sparks: r.sparks, over: r.over };
}
const many = (o, n = 60) => Array.from({ length: n }, (_, i) => play(i * 7919 + 11, o));
const mid = (a, k) => a.map(r => r[k]).sort((x, y) => x - y)[a.length >> 1], sum = (a, k) => a.reduce((s, r) => s + r[k], 0);
const line = (name, a) => console.log(name.padEnd(25), ...['time', 'dist', 'score', 'sparks', 'crash', 'close', 'mult', 'saves'].map(k => k + String(mid(a, k).toFixed(0)).padStart(6)));

// 1. The course can always be cleared: endless energy, quick reactions, with every ship and at full boost.
const fair = set => { for (const [name, o] of Object.entries(set)) {
  const a = many({ perfect: true, look: .03, limit: 260, ...o }, 24), hits = sum(a, 'crash'), km = sum(a, 'dist') / 1000, by = {}; for (const r of a) for (const k in r.by) by[k] = (by[k] ?? 0) + r.by[k];
  console.log(`fairness, ${name}: ${hits} crashes in ${km.toFixed(0)} km`, by, 'pads', sum(a, 'pad')); assert(hits / km < .05, 'course is not reliably clearable');
} };
parts.fair = () => fair({ comet: {}, kite: { gear: { quick: 24 } } }); parts.fairBoost = () => fair({ 'comet boosting': { boost: 'always' } });
parts.rules = () => {
// 2. The opening lesson can be finished without a crash, and ids never repeat inside a race.
assert.equal(play(5, { lesson: true, limit: 9, look: .05 }).crash, 0);
// 3. Doing nothing ends the run, after coasting.
const idle = new Run({ seed: 3 }); let coasted = false; while (!idle.over && idle.time < 120) { idle.step(1 / 60); coasted ||= idle.coast > 0; } assert(idle.over && coasted);
// 4. The course depends only on the seed, not on how it is played.
const layout = steer => { const r = new Run({ seed: 99 }), all = new Map(); while (r.dist < 9000) { r.energy = 100; r.safe = 9; if (steer && Math.random() < .05) r.steer(Math.random() < .5 ? -1 : 1); if (steer && Math.random() < .02) r.toggleBoost(); r.step(1 / 60); for (const i of r.items) all.set(i.id, i.kind + Math.round(i.at) + (i.power ?? '')); } return [...all.values()].slice(0, 700).join(); };
assert.equal(layout(false), layout(true));
// 5. Coasting: a capsule rescues, a crash ends it, sparks do not refill.
const c = new Run({ seed: 1 }); c.items = []; c.next = 1e9; c.energy = .01; c.step(1 / 60); assert(c.coast && !c.over); c.add('spark', 1, c.dist + 3); for (let i = 0; i < 20; i++) c.step(1 / 60); assert.equal(c.energy, 0); assert.equal(c.sparks, 1);
c.toggleBoost(true); assert(!c.boost); c.add('capsule', 1, c.dist + 3, { power: 'jump' }); for (let i = 0; i < 20; i++) c.step(1 / 60); assert(c.energy > 20 && !c.coast && c.stats.saves === 1);
// 6. Close calls: leaving late counts, being two lanes away does not.
const dodge = late => { const r = new Run({ seed: 1 }); r.items = []; r.next = 1e9; r.add('tall', 1, 60); while (r.dist < 64) { if (r.lane === 1 && r.dist > (late ? 52 : 20)) r.steer(1); r.step(1 / 60); } return r.stats; };
assert.deepEqual([dodge(true).close, dodge(true).crash, dodge(false).close], [1, 0, 0]);
// Haulers too: leaving their lane at the last moment counts, at any pace.
for (const at of [2900, 5000, 9000]) for (const late of [true, false]) { const r = new Run({ seed: 3 }); r.items = []; r.next = 1e9; r.dist = at; r.zone = Math.floor(at / ZONE); r.speed = r.cruise; r.add('freight', 1, at + 120, { len: 26 }); while (r.dist < at + 170) { r.energy = 100; if (r.lane === 1 && at + 120 - r.dist < r.speed * (late ? .35 : .9)) r.steer(1); r.step(1 / 120); } assert.deepEqual([r.stats.close, r.stats.crash], [late ? 1 : 0, 0]); }
// The lesson can be cleared from any lane: nobody can miss the jump that its last barriers need.
for (const lane of [0, 1, 2]) { const r = new Run({ lesson: true, seed: 5 }); while (r.dist < 345) { const want = lane === 1 && r.dist > 40 && r.dist < 100 ? 2 : lane; if (r.lane !== want) r.steer(Math.sign(want - r.lane)); if (r.dist > 170) r.toggleBoost(r.dist < 218); if (r.dist > 309) r.jump(); r.step(1 / 120); } assert.equal(r.stats.crash, 0, 'lesson from lane ' + lane); }
console.log('idle run lasts', idle.time.toFixed(0), 's');
};

/* ---------- balance ---------- */
const table = {
  'expert, boosts at glass': { look: .05 }, 'expert, always boosts': { look: .05, boost: 'always' }, 'expert, boosts when full': { look: .05, boost: 'smart' },
  'good player': { look: .2, slip: .06 }, 'average player': { look: .3, slip: .14 }, beginner: { look: .4, slip: .26 }, 'beginner, never boosts': { look: .4, slip: .26, boost: 'never' },
};
parts.players = () => {
const got = {}; for (const k in table) line(k, got[k] = many(table[k]));
for (const k in got) assert(got[k].every(r => r.over), k + ' never ends');
assert(mid(got.beginner, 'time') > 25 && mid(got['expert, boosts at glass'], 'time') < 330);
assert(mid(got['good player'], 'score') > mid(got.beginner, 'score') * 1.4);
assert(mid(got.beginner, 'mult') < 5, 'the top chain is too easy');
};
parts.ships = () => {
const got = {}; for (const k in P.SHIPS) for (const max of [0, 4]) { const s = P.repair({ ship: k, ships: [k], up: Object.fromEntries(Object.keys(P.UPGRADES).map(u => [u, max])) }), a = many({ look: .2, slip: .06, boost: 'smart', gear: P.gearFor(s) }, 40); line(`good, ${k}${max ? ' upgraded' : ''}`, got[k + max] = a); }
for (const k in got) assert(got[k].every(r => r.over), k + ' never ends');
for (const k of ['kite', 'bulwark', 'volt']) { const q = mid(got[k + 0], 'score') / mid(got.comet0, 'score'); assert(q > .75 && q < 1.6, `${k} is out of line: ${q.toFixed(2)}`); }

};

/* ---------- progress ---------- */
parts.progress = () => {
for (const junk of [null, 5, 'x', {}, { sparks: -4, ship: 'nope', active: [{ k: 'zzz' }, null, { k: 'dist' }, { k: 'dist' }], up: { cell: 99 }, ships: 7, tiers: { dist: NaN }, daily: 3 }]) { const s = P.repair(junk); assert(s.ship === 'comet' && s.sparks === 0 && s.active.length === 3 && new Set(s.active.map(m => m.k)).size === 3 && (s.up.cell ?? 0) <= 4); P.gearFor(s); }
const s = P.fresh(); let races = 0, kiteAt = 0, voltAt = 0;
while (races < 400 && s.ships.length < 4) { const g = play(races * 31 + 5, { look: .3, slip: .14, gear: P.gearFor(s), keep: true }); P.finish(s, g.run, races % 5 ? null : 'day' + races); races++; for (const k in P.SHIPS) if (P.buyShip(s, k)) { if (k === 'kite') kiteAt = races; if (k === 'volt') voltAt = races; } assert.deepEqual(P.repair(JSON.parse(JSON.stringify(s))), { ...s, up: P.repair(s).up, tiers: P.repair(s).tiers }); }
console.log(`average player unlocks Kite after ${kiteAt} races, every ship after ${races}`); assert(kiteAt > 1 && kiteAt < 8 && races < 45);
const poor = P.fresh(); assert(!P.buyShip(poor, 'kite') && !P.buyUpgrade(poor, 'cell') && poor.sparks === 0); poor.sparks = P.COSTS[0]; assert(P.buyUpgrade(poor, 'cell') && poor.sparks === 0 && P.gearFor(poor).max === GEAR.max + 7);
assert(P.daySeed('2026-12-27') !== P.daySeed('2026-12-28'));
};
parts[part]();
