// The race itself: movement, energy, spawning, chains and collisions. No graphics, so it can be tested on its own.

export const LANE = 3.2, LANES = [-LANE, 0, LANE], BAR = 25, VIEW = 190, ZONE = 1400;
export const POWERS = {
  shield: { name: 'Shield', time: 14, tip: 'Blocks one crash' },
  magnet: { name: 'Magnet', time: 10, tip: 'Pulls in every spark' },
  jump: { name: 'Jump', time: 12, tip: 'Swipe up to leap low barriers' },
};
// Each district brings its own hazard. After one lap of the city they are all mixed together.
export const ZONES = [{ name: 'Neon Row' }, { name: 'Violet Works', hazard: 'pulse' }, { name: 'Low Tide', hazard: 'freight' }, { name: 'Sky Bridge', hazard: 'pad' }];
export const zoneAt = m => Math.max(0, Math.floor(m / ZONE));
// What a ship and its upgrades change. progress.js builds these.
export const GEAR = { quick: 15, max: 100, boost: 7.5, cruise: 3, hit: 25, shield: false, power: 1, pull: 0 };

const KINDS = Object.keys(POWERS), HARD = new Set(['low', 'tall', 'drone', 'pulse', 'freight']), clamp = (v, a, b) => Math.min(b, Math.max(a, v));
const PAD_GAP = 13, FREIGHT = 26, CLOSE = .42, HOLD = 6.5, COAST = 3.6, LINKS = 5;   // risky moves add links; whole spark trails only keep a chain alive
export const isHard = it => HARD.has(it.kind);
export const pulseOn = (it, time) => ((time * .5 + it.phase) % 1) < .62;     // lit for 1.24 s, dark for 0.76 s

export class Run {
  constructor({ seed = (Math.random() * 1e9) | 0, lesson = false, gear = {} } = {}) {
    this.gear = { ...GEAR, ...gear };
    Object.assign(this, {
      seed: (seed % 2147483646) + 1, time: 0, dist: 0, speed: 26, energy: this.gear.max, lane: 1, x: 0, y: 0, vy: 0, boost: false,
      power: null, left: 0, safe: 0, sparks: 0, score: 0, over: false, coast: 0, items: [], events: [],
      chain: 0, chainLeft: 0, leftLane: [-9, -9, -9], wantJump: 0, trails: {}, zone: 0,
      stats: { close: 0, smash: 0, capsule: 0, trail: 0, pad: 0, boosted: 0, clean: 0, mult: 1, saves: 0, crash: 0 }, cleanFrom: 0,
      next: lesson ? 0 : 70, path: 1, sinceCapsule: 0, sinceGlass: 0, id: 0,
    });
    if (this.gear.shield) { this.power = 'shield'; this.left = POWERS.shield.time * this.gear.power; }
    if (lesson) this.lesson();
  }
  rnd() { this.seed = (this.seed * 16807) % 2147483647; return this.seed / 2147483647; }
  pick(a) { return a[(this.rnd() * a.length) | 0]; }
  get cruise() { return 32 + 24 * (1 - Math.exp(-this.dist / 2600)); }  // the pace settles near 56 m/s
  get wear() { return 1 + this.dist / 4200; }                            // energy drains faster the further you go
  get full() { return this.energy / this.gear.max; }                     // 0 to 1, shown as four bars
  get mult() { return Math.min(5, 1 + Math.floor(this.chain / LINKS)); }
  emit(type, data) { this.events.push({ type, ...data }); }
  add(kind, lane, at, more) { const it = { id: ++this.id, kind, x: LANES[lane] ?? 0, y: 0, at, ...more }; this.items.push(it); return it; }
  points(n) { this.score += n * this.mult; }
  charge(n) { this.energy = Math.min(this.gear.max, this.energy + n); }

  /* ---------- controls ---------- */
  steer(d) { const l = clamp(this.lane + d, 0, 2); if (l !== this.lane && !this.over) { this.leftLane[this.lane] = this.time; this.lane = l; this.emit('steer', { d }); } }
  toggleBoost(on = !this.boost) { if (this.over || this.coast || on === this.boost) return; this.boost = on; this.emit(on ? 'boost' : 'cruise'); }
  jump() { if (this.over || this.power !== 'jump') return; if (this.y > 0) this.wantJump = .18; else this.leap(13, 'jump'); }  // a slightly early press still counts
  leap(v, type) { this.vy = v; this.y = .01; this.wantJump = 0; this.emit(type); }

  /* ---------- course ---------- */
  // A fixed opening that introduces one idea at a time.
  lesson() {
    this.trail(1, 30, 6); this.add('low', 1, 78); this.trail(2, 66, 5);
    this.add('capsule', 2, 118, { power: 'magnet' }); this.trail(0, 134, 4); this.trail(1, 152, 4);
    this.add('glass', 1, 214); this.trail(1, 224, 5);
    for (const l of [0, 1, 2]) this.add('capsule', l, 268, { power: 'jump' });   // one in every lane: the barriers after it cannot be steered around
    for (const l of [0, 1, 2]) this.add('low', l, 318); this.trail(1, 330, 5);
    this.next = 380; this.path = 1;
  }
  trail(lane, at, n = 5, more) { const trail = ++this.id; this.trails[trail] = n; for (let i = 0; i < n; i++) this.add('spark', lane, at + i * 3.2, { trail, ...more }); }

  // Every row leaves one lane open, never more than one lane away from the last open lane.
  // Uses only the seed, never the player's actions, so a daily course is the same for everyone.
  row() {
    const at = this.next, hard = clamp(at / 4500, 0, 1), pace = 32 + 24 * (1 - Math.exp(-at / 2600)), gap = pace * (1.5 - .55 * hard), old = this.path;
    const z = zoneAt(at), own = ZONES[z % 4].hazard, special = z < 4 ? own : this.pick(['pulse', 'freight', 'pad']);
    this.path = clamp(old + this.pick([-1, 0, 1, old < 1 ? 1 : -1]), 0, 2);
    const shut = [0, 1, 2].filter(l => l !== this.path), roll = this.rnd(); let end = at, spare = true;
    this.sinceCapsule += gap; this.sinceGlass += gap;
    if (this.sinceGlass > 420 && roll < .5) {
      this.sinceGlass = 0; this.add('glass', 1, at); this.path = old; this.trail(old, at + 8, 6); end += gap * .25; spare = false;
    } else if (special && this.rnd() < .42) {
      if (special === 'pulse') {              // a beam that blinks, with gold sparks behind it for the brave
        const l = this.pick(shut), other = shut.find(o => o !== l); this.add('pulse', l, at, { phase: this.rnd() }); this.trail(l, at + 5, 4, { rich: true });
        if (this.rnd() < .7) this.add(this.rnd() < .5 ? 'low' : 'tall', other, at);
      } else if (special === 'freight') {     // a long hauler fills one lane
        this.add('freight', this.pick(shut), at, { len: FREIGHT }); end += FREIGHT; this.trail(this.path, at + 2, 6); spare = false;
      } else {                                // a launch pad, then a barrier across the whole road
        this.trail(this.path, at - 18, 4); this.add('pad', this.path, at); for (const l of [0, 1, 2]) this.add('low', l, at + PAD_GAP); this.trail(this.path, at + 8, 4, { rich: true, y: 1.9 }); end += PAD_GAP + gap * .6; spare = false;   // room to land, even at full boost
      }
    } else if (roll < .14 + .2 * hard && this.path !== 1) {   // a drone patrolling the two closed lanes
      this.add('drone', 1, at, { from: LANES[shut[0]], to: LANES[shut[1]], phase: this.rnd() * 6 });
    } else {
      const both = this.rnd() < .35 + .5 * hard, use = both ? shut : [this.pick(shut)];
      for (const l of use) this.add(this.rnd() < .55 ? 'low' : 'tall', l, at);
    }
    this.next = end + gap;
    if (this.sinceCapsule > 230) { this.sinceCapsule = 0; this.add('capsule', this.path, this.next - gap * .5, { power: this.pick(KINDS) }); }
    else if (spare && this.rnd() < .8) this.trail(this.path, at - 6, 5);
  }

  /* ---------- one tick ---------- */
  step(dt) {
    if (this.over) return;
    this.time += dt; this.safe = Math.max(0, this.safe - dt);
    const from = this.dist, want = this.cruise * (this.boost ? 1.5 : 1);
    if (this.coast) this.speed = Math.max(9, this.speed - 9 * dt); else this.speed += (want - this.speed) * (1 - Math.exp(-dt * (this.speed < want ? 2.4 : 3.5)));
    this.dist += this.speed * dt; const moved = this.dist - from;
    this.x += (LANES[this.lane] - this.x) * (1 - Math.exp(-dt * this.gear.quick));
    this.wantJump = Math.max(0, this.wantJump - dt);
    if (this.y > 0) { this.vy -= 34 * dt; this.y = Math.max(0, this.y + this.vy * dt); if (!this.y) { this.emit('land'); if (this.wantJump) this.jump(); } }
    if (this.power) { this.left -= dt; if (this.left <= 0) { this.emit('powerEnd', { power: this.power }); this.power = null; } }
    if (this.chain && (this.chainLeft -= dt) <= 0) { this.chain = Math.max(0, (this.mult - 2) * LINKS); this.chainLeft = HOLD; this.emit('chainDown'); }

    this.points(moved * (this.boost ? 2 : 1)); if (this.boost) this.stats.boosted += moved;
    this.stats.clean = Math.max(this.stats.clean, this.dist - this.cleanFrom);
    const z = zoneAt(this.dist); if (z !== this.zone) { this.zone = z; this.emit('zone', { zone: z }); }

    while (this.next < this.dist + VIEW) this.row();
    if (!this.coast) this.energy -= (this.boost ? this.gear.boost : this.gear.cruise) * this.wear * dt;
    for (const it of this.items) { this.touch(it, from, dt); if (this.over) return; }
    const keep = i => !i.gone && i.at + (i.len ?? 0) > this.dist - 14; if (!this.items.every(keep)) this.items = this.items.filter(keep);

    // An empty cell coasts for a few seconds. A capsule caught in that time brings it back.
    if (this.energy <= 0) {
      this.energy = 0;
      if (!this.coast) { this.boost = false; this.emit('empty'); }
      if ((this.coast += dt) > COAST) this.end();
    }
  }
  end() { this.energy = 0; this.over = true; this.boost = false; this.emit('over'); }

  link(n = 1) { const was = this.mult; this.chain = Math.min(5 * LINKS - 1, this.chain + n); this.chainLeft = HOLD; this.stats.mult = Math.max(this.stats.mult, this.mult); if (this.mult > was) this.emit('chain', { mult: this.mult }); }

  touch(it, from, dt) {
    if (it.kind === 'drone') it.x = (it.from + it.to) / 2 + (it.to - it.from) / 2 * Math.sin(this.time * 1.7 + it.phase);
    const ahead = it.at - this.dist;
    if (it.kind === 'spark' && !it.gone) {
      const reach = this.power === 'magnet' ? 20 : this.gear.pull && Math.abs(it.x - this.x) < LANE * 1.2 ? this.gear.pull : 0;
      if (ahead < reach && ahead > -3) { const k = 1 - Math.exp(-dt * 10); it.x += (this.x - it.x) * k; it.y += (this.y - it.y) * k; }
    }
    if (it.gone || it.at > this.dist + 1.2) return;
    it.met ??= this.time;                    // when its front reached the ship
    const near = Math.abs(it.x - this.x), end = it.at + (it.len ?? 0);
    if (end < from - 1.2) { if (isHard(it) && !it.passed) { it.passed = true; if (!it.done) this.miss(it, near); } return; }
    if (it.done) return;
    if (it.kind === 'spark') {
      if (near < 1.5 && Math.abs(it.y - this.y) < 2.4) {
        it.gone = true; const worth = it.rich ? 3 : 1; this.sparks += worth; this.points(10 * worth); if (!this.coast) this.charge(.35); this.emit('spark', { x: it.x, rich: it.rich });
        if (--this.trails[it.trail] === 0) { this.stats.trail++; if (this.chain) this.chainLeft = HOLD; this.emit('trail'); }
      }
    } else if (it.kind === 'capsule') {
      if (near < 1.9) {
        it.gone = true; if (this.coast) { this.coast = 0; this.stats.saves++; this.points(150); this.emit('saved'); }
        this.charge(BAR); this.power = it.power; this.left = POWERS[it.power].time * this.gear.power; this.stats.capsule++; this.link(); this.emit('capsule', { power: it.power });
      }
    } else if (it.kind === 'pad') {
      if (near < 1.7 && this.y < .6) { it.done = true; this.stats.pad++; this.speed = Math.max(this.speed, this.cruise * .95); this.link(); this.leap(15, 'pad'); }
    } else if (it.kind === 'glass') {
      it.done = it.gone = true;
      if (this.boost) { this.stats.smash++; this.points(100); this.charge(6); this.link(2); this.emit('smash'); } else this.crash(it);
    } else if (near < 1.75 && !(it.kind === 'low' && this.y > 1.1) && !(it.kind === 'pulse' && !pulseOn(it, this.time))) { it.done = true; this.crash(it); }
  }

  // Dodging at the last moment, leaping a barrier or slipping through a dark beam extends the chain.
  miss(it, near) {
    const lane = LANES.indexOf(it.x), late = lane >= 0 && lane !== this.lane && it.met - this.leftLane[lane] < CLOSE;
    const over = near < 1.75 && (it.kind === 'low' || it.kind === 'pulse');
    if (this.safe || !(late || over || (it.kind === 'drone' && near < 2.5))) return;
    if (over && it.kind === 'low' && this.power !== 'jump') return;     // a launch pad already gave its link
    this.stats.close++; this.points(25); this.link(); this.emit('close', { x: it.x });
  }

  crash(it) {
    if (this.safe > 0) return;
    this.safe = 1.3;
    if (this.power === 'shield') { this.power = null; it.gone = true; this.emit('blocked', { x: it.x }); return; }
    if (it.kind !== 'glass') it.gone = true;
    this.stats.crash++; this.cleanFrom = this.dist; this.chain = 0; this.energy -= this.gear.hit; this.speed *= .45; this.boost = false;
    this.emit('crash', { x: it.x, kind: it.kind });
    if (this.coast) this.end();
  }
}
