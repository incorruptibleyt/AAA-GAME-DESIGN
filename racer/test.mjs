// Plays the course with simple bots. Run with: node racer/test.mjs
import { Run, LANES } from './rules.js';
import assert from 'node:assert';

// skill: how often it looks; boost: 'never' | 'glass' | 'always'
function play(seed, { look = .12, boost = 'glass', lesson = false, limit = 600, perfect = false, slip = 0 } = {}) {
  const r = new Run({ seed, lesson }), rs = [seed]; r.rnd2 = () => (rs[0] = (rs[0] * 16807) % 2147483647) / 2147483647; const n = { crash: 0, smash: 0, capsule: 0 }; let t = 0;
  while (!r.over && r.time < limit) {
    if ((t += 1 / 60) > look) {
      t = 0;
      const near = r.items.filter(i => i.at > r.dist - 1.6 && i.at < r.dist + r.speed * .95).sort((a, b) => a.at - b.at);
      const glass = near.find(i => i.kind === 'glass'); r.toggleBoost(boost === 'always' || (boost === 'smart' && r.energy > 80) || (boost !== 'never' && !!glass));
      const daydream = Math.sin(Math.floor(r.dist / 45) * 91.7 + seed) * .5 + .5 < slip;
      const wall = daydream ? null : near.find(i => ['low', 'tall', 'drone'].includes(i.kind));
      let open = [0, 1, 2];
      if (wall) { const row = near.filter(i => ['low', 'tall', 'drone'].includes(i.kind) && Math.abs(i.at - wall.at) < 1); open = open.filter(l => !row.some(i => i.kind === 'drone' ? [i.from, i.to].includes(LANES[l]) : i.x === LANES[l])); }
      if (!open.length) { const low = near.find(i => i.kind === 'low'); if (low && low.at - r.dist < r.speed * .3) r.jump(); }
      else {
        const prize = near.find(i => i.kind === 'capsule' && i.at > r.dist && r.rnd2() > slip * 2) || near.find(i => i.kind === 'spark' && i.at > r.dist + 3), like = prize ? LANES.indexOf(prize.x) : r.lane;
        const first = prize && (!wall || (prize.at < wall.at - r.speed * .4 && wall.at > r.dist + 2));
        const goal = first || open.includes(like) ? like : open.sort((a, b) => Math.abs(a - r.lane) - Math.abs(b - r.lane))[0];
        if (goal !== r.lane) r.steer(Math.sign(goal - r.lane));
      }
    }
    r.step(1 / 60); for (const e of r.events) if (e.type in n) n[e.type]++; r.events = [];
    assert(r.energy <= 100 && r.items.length < 400 && Number.isFinite(r.x + r.y + r.score));
    if (perfect) r.energy = 100;
  }
  return { ...n, dist: r.dist, time: r.time, score: r.score, sparks: r.sparks, over: r.over };
}
const many = (o, n = 60) => Array.from({ length: n }, (_, i) => play(i * 7919 + 11, o));
const mid = (a, k) => a.map(r => r[k]).sort((x, y) => x - y)[a.length >> 1];
const line = (name, a) => console.log(name.padEnd(26), 'seconds', mid(a, 'time').toFixed(0).padStart(4), ' metres', mid(a, 'dist').toFixed(0).padStart(6), ' score', mid(a, 'score').toFixed(0).padStart(6), ' crashes', mid(a, 'crash'), ' capsules', mid(a, 'capsule'));

// 1. The course can always be cleared: endless energy, quick reactions, ten minutes each.
const clean = many({ perfect: true, look: .03, limit: 300 }, 40), hits = clean.reduce((s, r) => s + r.crash, 0), km = clean.reduce((s, r) => s + r.dist, 0) / 1000;
console.log(`fairness: ${hits} crashes in ${km.toFixed(0)} km`); assert(hits / km < .05, 'course is not reliably clearable');
// 2. The opening lesson can be finished without a crash.
assert.equal(play(5, { lesson: true, limit: 9, look: .05 }).crash, 0);
// 3. Doing nothing ends the run.
const idle = new Run({ seed: 3 }); while (!idle.over && idle.time < 120) idle.step(1 / 60); assert(idle.over);
const table = {
  'expert, boosts at glass': { look: .05 }, 'expert, always boosts': { look: .05, boost: 'always' },
  'expert, boosts when full': { look: .05, boost: 'smart' }, 'good player': { look: .2, slip: .06 }, 'average player': { look: .3, slip: .14 }, 'beginner': { look: .4, slip: .26 },
  'beginner, never boosts': { look: .4, slip: .26, boost: 'never' },
};
const got = {}; for (const k in table) line(k, got[k] = many(table[k]));
// 4. Everyone's run ends, beginners get a fair go, and skill pays.
for (const k in got) assert(got[k].every(r => r.over), k + ' never ends');
assert(mid(got['beginner'], 'time') > 25 && mid(got['expert, boosts at glass'], 'time') < 300);
assert(mid(got['good player'], 'score') > mid(got['beginner'], 'score') * 1.4);
console.log('idle run lasts', idle.time.toFixed(0), 's\nall checks passed');
