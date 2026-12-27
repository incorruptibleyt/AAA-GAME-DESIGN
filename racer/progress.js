// What carries over between races: sparks, ships, upgrades, missions and the daily course.
// Everything is earned by playing. Nothing is sold and nothing is random.
import { GEAR } from './rules.js';

export const SHIPS = {
  comet: { name: 'Comet', cost: 0, about: 'Steady all‑rounder.', gear: {} },
  kite: { name: 'Kite', cost: 1500, about: 'Changes lanes much faster, but its cell holds less.', gear: { quick: 24, max: 86 } },
  bulwark: { name: 'Bulwark', cost: 4000, about: 'Starts with a shield and shrugs off crashes, but boosting costs more.', gear: { shield: true, hit: 15, boost: 9.5 } },
  volt: { name: 'Volt', cost: 7500, about: 'Boosts for far longer, but crashes hurt more.', gear: { boost: 5, hit: 36 } },
};
export const UPGRADES = {
  cell: { name: 'Deeper cell', about: 'Holds more charge', apply: (g, n) => { g.max += 7 * n; } },
  power: { name: 'Longer powers', about: 'Shield, magnet and jump last longer', apply: (g, n) => { g.power += .15 * n; } },
  boost: { name: 'Cooler boost', about: 'Boosting drains less', apply: (g, n) => { g.boost *= 1 - .06 * n; } },
  pull: { name: 'Spark pull', about: 'Draws in sparks from the next lane', apply: (g, n) => { g.pull = n ? 4 + 3 * n : 0; } },
};
export const COSTS = [400, 1000, 2000, 3600];

// once: must happen in a single race. Otherwise progress adds up over several.
const n = v => v.toLocaleString();
export const GOALS = {
  dist: { once: true, tiers: [1500, 3000, 5000, 7500, 10000], text: v => `Travel ${n(v)} m in one race`, of: r => r.dist },
  smash: { tiers: [3, 10, 25, 50, 100], text: v => `Smash ${v} glass walls`, of: r => r.stats.smash },
  close: { tiers: [5, 20, 50, 100, 200], text: v => `Make ${v} close calls`, of: r => r.stats.close },
  capsule: { tiers: [10, 30, 70, 150, 300], text: v => `Grab ${v} capsules`, of: r => r.stats.capsule },
  mult: { once: true, tiers: [2, 3, 4, 5], text: v => `Reach a ×${v} chain`, of: r => r.stats.mult },
  trail: { tiers: [10, 30, 80, 160, 320], text: v => `Collect ${v} whole spark trails`, of: r => r.stats.trail },
  clean: { once: true, tiers: [1000, 2000, 3500, 5000], text: v => `Go ${n(v)} m without a crash`, of: r => r.stats.clean },
  boosted: { tiers: [1000, 4000, 10000, 25000], text: v => `Boost for ${n(v)} m`, of: r => r.stats.boosted },
  pad: { tiers: [3, 10, 25, 60], text: v => `Hit ${v} launch pads`, of: r => r.stats.pad },
  saves: { tiers: [1, 3, 8, 15], text: v => `Refill an empty cell ${v === 1 ? 'before you stop' : v + ' times'}`, of: r => r.stats.saves },
};
const ORDER = Object.keys(GOALS);
export const reward = tier => 60 + 50 * tier;
export const DAILY_BONUS = 100;

export const fresh = () => ({ sparks: 0, ship: 'comet', ships: ['comet'], up: {}, tiers: {}, active: ORDER.slice(0, 3).map(k => ({ k, have: 0 })), best: 0, far: 0, races: 0, daily: { day: '', best: 0 } });

// Saved data may be old, half written or edited by hand, so keep only what makes sense.
export function repair(s) {
  const f = fresh(); if (!s || typeof s !== 'object') return f;
  const num = (v, d = 0, top = 1e9) => Number.isFinite(v) && v >= 0 ? Math.min(top, Math.floor(v)) : d;
  f.sparks = num(s.sparks); f.best = num(s.best); f.far = num(s.far); f.races = num(s.races);
  f.ships = Object.keys(SHIPS).filter(k => k === 'comet' || (Array.isArray(s.ships) && s.ships.includes(k))); f.ship = f.ships.includes(s.ship) ? s.ship : 'comet';
  for (const k in UPGRADES) f.up[k] = num(s.up?.[k], 0, COSTS.length);
  for (const k of ORDER) f.tiers[k] = num(s.tiers?.[k], 0, GOALS[k].tiers.length - 1);
  const seen = new Set(), a = (Array.isArray(s.active) ? s.active : []).filter(m => m && GOALS[m.k] && !seen.has(m.k) && seen.add(m.k)).slice(0, 3).map(m => ({ k: m.k, have: num(m.have) }));
  for (const k of ORDER) if (a.length < 3 && !seen.has(k)) { seen.add(k); a.push({ k, have: 0 }); }
  f.active = a; if (typeof s.daily?.day === 'string') f.daily = { day: s.daily.day, best: num(s.daily.best) };
  return f;
}

export function gearFor(s) {
  const g = { ...GEAR, ...SHIPS[s.ship].gear }; for (const k in UPGRADES) UPGRADES[k].apply(g, s.up[k] ?? 0); return g;
}
export function buyShip(s, k) { const it = SHIPS[k]; if (!it || s.ships.includes(k) || s.sparks < it.cost) return false; s.sparks -= it.cost; s.ships.push(k); s.ship = k; return true; }
export function buyUpgrade(s, k) { const at = s.up[k] ?? 0; if (!UPGRADES[k] || at >= COSTS.length || s.sparks < COSTS[at]) return false; s.sparks -= COSTS[at]; s.up[k] = at + 1; return true; }

export function mission(s, m, run) {
  const g = GOALS[m.k], tier = s.tiers[m.k] ?? 0, goal = g.tiers[tier], now = run ? g.of(run) : 0, have = Math.min(goal, Math.floor(g.once ? now : m.have + now));
  return { text: g.text(goal), goal, have, done: have >= goal, reward: reward(tier), once: g.once };
}

// Banks a finished race. Returns what to show on the results card.
export function finish(s, run, day = null) {
  const score = Math.floor(run.score), out = { score, sparks: run.sparks, bonus: 0, done: [], record: false, daily: false };
  for (let i = 0; i < 3; i++) {
    const m = s.active[i], v = mission(s, m, run);
    if (!v.done) { if (!v.once) m.have = v.have; continue; }
    out.done.push(v); out.bonus += v.reward; s.tiers[m.k] = Math.min(GOALS[m.k].tiers.length - 1, (s.tiers[m.k] ?? 0) + 1);
    const busy = s.active.map(a => a.k), at = ORDER.indexOf(m.k); let k = m.k; for (let j = 1; j < ORDER.length; j++) { const c = ORDER[(at + j) % ORDER.length]; if (!busy.includes(c)) { k = c; break; } }
    s.active[i] = { k, have: 0 };
  }
  if (day) {
    if (s.daily.day !== day) { s.daily = { day, best: 0 }; out.bonus += DAILY_BONUS; out.first = true; }
    if (score > s.daily.best) { s.daily.best = score; out.record = true; } out.daily = true;
  } else if (score > s.best) { s.best = score; out.record = true; }
  s.far = Math.max(s.far, Math.floor(run.dist)); s.races++; s.sparks += out.sparks + out.bonus;
  return out;
}

export const dayKey = (d = new Date()) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
export const daySeed = key => { let h = 7; for (const c of key) h = (h * 31 + c.charCodeAt(0)) % 2147483629; return h * 7 + 13; };
