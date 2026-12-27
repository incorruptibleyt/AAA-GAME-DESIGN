// The race itself: movement, energy, spawning and collisions. No graphics, so it can be tested on its own.

export const LANE = 3.2, LANES = [-LANE, 0, LANE], BAR = 25, VIEW = 190;
export const POWERS = {
  shield: { name: 'Shield', time: 14, tip: 'Blocks one crash' },
  magnet: { name: 'Magnet', time: 10, tip: 'Pulls in every spark' },
  jump: { name: 'Jump', time: 12, tip: 'Swipe up to leap low barriers' },
};
const KINDS = Object.keys(POWERS), clamp = (v, a, b) => Math.min(b, Math.max(a, v));

export class Run {
  constructor({ seed = (Math.random() * 1e9) | 0, lesson = false } = {}) {
    Object.assign(this, {
      seed: (seed % 2147483646) + 1, time: 0, dist: 0, speed: 26, energy: 100, lane: 1, x: 0, y: 0, vy: 0, boost: false,
      power: null, left: 0, safe: 0, sparks: 0, smashed: 0, score: 0, over: false, items: [], events: [],
      next: lesson ? 0 : 70, path: 1, sinceCapsule: 0, sinceGlass: 0, id: 0,
    });
    if (lesson) this.lesson();
  }
  rnd() { this.seed = (this.seed * 16807) % 2147483647; return this.seed / 2147483647; }
  pick(a) { return a[(this.rnd() * a.length) | 0]; }
  get cruise() { return 32 + 24 * (1 - Math.exp(-this.dist / 2600)); }  // the pace settles near 56 m/s
  get wear() { return 1 + this.dist / 5200; }                            // energy drains faster the further you go
  get bars() { return Math.ceil(this.energy / BAR - 1e-6); }
  emit(type, data) { this.events.push({ type, ...data }); }
  add(kind, lane, at, more) { const it = { id: ++this.id, kind, x: LANES[lane] ?? 0, y: 0, at, ...more }; this.items.push(it); return it; }

  /* ---------- controls ---------- */
  steer(d) { const l = clamp(this.lane + d, 0, 2); if (l !== this.lane && !this.over) { this.lane = l; this.emit('steer', { d }); } }
  toggleBoost(on = !this.boost) { if (this.over || on === this.boost) return; this.boost = on; this.emit(on ? 'boost' : 'cruise'); }
  jump() { if (this.power === 'jump' && this.y === 0 && !this.over) { this.vy = 13; this.y = .01; this.emit('jump'); } }

  /* ---------- course ---------- */
  // A fixed opening that introduces one idea at a time.
  lesson() {
    this.trail(1, 30, 6); this.add('low', 1, 78); this.trail(2, 66, 5);
    this.add('capsule', 2, 118, { power: 'magnet' }); this.trail(0, 134, 4); this.trail(1, 152, 4);
    this.add('glass', 1, 214); this.trail(1, 224, 5);
    this.add('capsule', 1, 268, { power: 'jump' }); for (const l of [0, 1, 2]) this.add('low', l, 318); this.trail(1, 330, 5);
    this.next = 380; this.path = 1;
  }
  trail(lane, at, n = 5) { for (let i = 0; i < n; i++) this.add('spark', lane, at + i * 3.2); }

  // Every row leaves one lane open, never more than one lane away from the last open lane.
  row() {
    const hard = clamp(this.next / 4500, 0, 1), pace = 32 + 24 * (1 - Math.exp(-this.next / 2600));
    const gap = pace * (1.5 - .55 * hard), at = this.next, old = this.path;
    this.path = clamp(old + this.pick([-1, 0, 1, old < 1 ? 1 : -1]), 0, 2);
    const shut = [0, 1, 2].filter(l => l !== this.path), roll = this.rnd();
    this.sinceCapsule += gap; this.sinceGlass += gap;
    if (this.sinceGlass > 420 && roll < .5) {
      this.sinceGlass = 0; this.add('glass', 1, at); this.path = old; this.trail(old, at + 8, 6);
      this.next = at + gap * 1.25;
    } else {
      if (roll < .14 + .2 * hard && this.path !== 1) {          // a drone patrolling the two closed lanes
        this.add('drone', 1, at, { from: LANES[shut[0]], to: LANES[shut[1]], phase: this.rnd() * 6 });
      } else {
        const both = this.rnd() < .35 + .5 * hard, use = both ? shut : [this.pick(shut)];
        for (const l of use) this.add(this.rnd() < .55 ? 'low' : 'tall', l, at);
      }
      if (this.sinceCapsule > 230) { this.sinceCapsule = 0; this.add('capsule', this.path, at + gap * .5, { power: this.pick(KINDS) }); }
      else if (this.rnd() < .8) this.trail(this.path, at - 6, 5);
      this.next = at + gap;
    }
  }

  /* ---------- one tick ---------- */
  step(dt) {
    if (this.over) return;
    this.time += dt; this.safe = Math.max(0, this.safe - dt);
    const want = this.cruise * (this.boost ? 1.5 : 1), from = this.dist;
    this.speed += (want - this.speed) * (1 - Math.exp(-dt * (this.speed < want ? 2.4 : 3.5)));
    this.dist += this.speed * dt;
    this.x += (LANES[this.lane] - this.x) * (1 - Math.exp(-dt * 15));
    if (this.y > 0) { this.vy -= 34 * dt; this.y = Math.max(0, this.y + this.vy * dt); if (!this.y) this.emit('land'); }
    if (this.power) { this.left -= dt; if (this.left <= 0) { this.emit('powerEnd', { power: this.power }); this.power = null; } }

    this.energy -= (this.boost ? 7.5 : 3) * this.wear * dt;
    this.score += (this.dist - from) * (this.boost ? 3 : 1);

    while (this.next < this.dist + VIEW) this.row();
    for (const it of this.items) this.touch(it, from, dt);
    this.items = this.items.filter(i => !i.gone && i.at > this.dist - 14);
    if (this.energy <= 0) { this.energy = 0; this.over = true; this.boost = false; this.emit('over'); }
  }

  touch(it, from, dt) {
    if (it.kind === 'drone') it.x = (it.from + it.to) / 2 + (it.to - it.from) / 2 * Math.sin(this.time * 1.7 + it.phase);
    const ahead = it.at - this.dist;
    if (it.kind === 'spark' && this.power === 'magnet' && ahead < 20 && ahead > -3) {
      const k = 1 - Math.exp(-dt * 10); it.x += (this.x - it.x) * k; it.y += (this.y - it.y) * k;
    }
    if (it.done || it.at > this.dist + 1.2 || it.at < from - 1.2) return;     // not level with the ship this tick
    const near = Math.abs(it.x - this.x);
    if (it.kind === 'spark') {
      if (near < 1.5 && Math.abs(it.y - this.y) < 2) { it.gone = true; this.sparks++; this.score += 10; this.energy = Math.min(100, this.energy + .4); this.emit('spark', { x: it.x }); }
    } else if (it.kind === 'capsule') {
      if (near < 1.9) {
        it.gone = true; this.energy = Math.min(100, this.energy + BAR); this.power = it.power; this.left = POWERS[it.power].time;
        this.emit('capsule', { power: it.power });
      }
    } else if (it.kind === 'glass') {
      it.done = it.gone = true;
      if (this.boost) { this.smashed++; this.score += 100; this.energy = Math.min(100, this.energy + 6); this.emit('smash'); } else this.crash(it);
    } else if (near < 1.75 && !(it.kind === 'low' && this.y > 1.1)) { it.done = true; this.crash(it); }
  }

  crash(it) {
    if (this.safe > 0) return;
    this.safe = 1.3;
    if (this.power === 'shield') { this.power = null; it.gone = true; this.emit('blocked', { x: it.x }); return; }
    this.energy -= BAR; this.speed *= .45; this.boost = false; if (it.kind !== 'glass') it.gone = true;
    this.emit('crash', { x: it.x, kind: it.kind });
  }
}
