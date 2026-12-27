// Ties the rules, the world, the sound and the screens together.
import * as THREE from './lib/three.module.min.js';
import { EffectComposer } from './lib/postprocessing/EffectComposer.js';
import { RenderPass } from './lib/postprocessing/RenderPass.js';
import { UnrealBloomPass } from './lib/postprocessing/UnrealBloomPass.js';
import { OutputPass } from './lib/postprocessing/OutputPass.js';
import { Run, POWERS, ZONES, GEAR } from './rules.js';
import * as P from './progress.js';
import { createWorld } from './world.js';
import { createSound } from './sound.js';
import { HUE } from './cell.js';

const $ = id => document.getElementById(id), fmt = n => Math.floor(n).toLocaleString();
const store = { get(k, d) { try { return JSON.parse(localStorage.getItem('cellrush.' + k)) ?? d; } catch { return d; } }, set(k, v) { try { localStorage.setItem('cellrush.' + k, JSON.stringify(v)); } catch { /* private mode */ } } };
const touchy = matchMedia('(pointer: coarse)').matches;

/* ---------- saved things ---------- */
const save = P.repair(store.get('save', null)); if (!store.get('save', null)) save.best = Math.max(0, Math.floor(+store.get('best', 0)) || 0);   // carry over a best score from the first version
const keep = () => store.set('save', save);
const opt = { sound: store.get('sound', true) !== false, music: true, buzz: true, buttons: false, calm: matchMedia('(prefers-reduced-motion: reduce)').matches, graphics: 'auto', ...store.get('options', {}) };
// A phone that runs out of memory simply closes the page. If that happened last time, open with simple graphics.
const rescued = !!store.get('opening', false); store.set('opening', true); const opened = () => store.set('opening', false); addEventListener('pagehide', opened);
if (rescued) opt.graphics = 'low';
let taught = !!store.get('taught', false); const seen = { ...store.get('seen', {}) };

// Signs and racing numbers are painted once, so wait briefly for the lettering to arrive.
try { await Promise.race([Promise.all(['800 46px Oxanium', 'italic 800 46px Oxanium'].map(f => document.fonts.load(f))), new Promise(r => setTimeout(r, 1500))]); } catch { /* system lettering will do */ }

/* ---------- renderer ---------- */
const canvas = $('view'), renderer = (() => { try { return new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' }); } catch { return new THREE.WebGLRenderer({ canvas, antialias: false }); } })();
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05; renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const world = createWorld(renderer), sound = createSound();
const composer = new EffectComposer(renderer, new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: 4 }));
const bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), .5, .55, .95);
composer.addPass(new RenderPass(world.scene, world.camera)); composer.addPass(bloom); composer.addPass(new OutputPass());

const dpr = devicePixelRatio || 1, LEVELS = [{ s: Math.min(dpr, 1.8), glow: true, shadow: true }, { s: Math.min(dpr, 1.35), glow: true, shadow: true }, { s: Math.min(dpr, 1), glow: true, shadow: false }, { s: Math.min(dpr, 1), glow: false, shadow: false }, { s: .75, glow: false, shadow: false }];
let level = 0, glowOn = true, size = [0, 0];
function resize() { const { s } = LEVELS[level], w = innerWidth, h = innerHeight; size = [w, h]; renderer.setPixelRatio(s); renderer.setSize(w, h, false); composer.setPixelRatio(s); composer.setSize(w, h); bloom.setSize(w * s / 2, h * s / 2); world.resize(w, h); }
function setLevel(n) { level = n; glowOn = LEVELS[n].glow; world.shadows = LEVELS[n].shadow; resize(); }
addEventListener('resize', resize);
// Drops quality only when that really makes the game smoother. A phone held at 30 frames a second by its battery
// saver gains nothing from a blurry picture, so then it goes back to where it started.
const tuner = {
  gaps: [], from: 0, base: 0, settled: false,
  reset() { this.gaps.length = 0; this.base = 0; this.settled = opt.graphics !== 'auto'; },
  add(gap) {
    if (this.settled || gap > 400) return; this.gaps.push(gap); if (this.gaps.length < 60) return;
    const mid = this.gaps.slice(10).sort((a, b) => a - b)[25]; this.gaps.length = 0;
    if (this.base && mid < this.base * .85) this.base = 0;                       // that helped: keep it
    if (mid < 21) { this.base = 0; return; }
    if (level === LEVELS.length - 1) { this.settled = true; if (this.base) setLevel(this.from); return; }
    if (!this.base) { this.base = mid; this.from = level; } setLevel(level + 1);
  },
};

/* ---------- screens ---------- */
let keyed = false; addEventListener('keydown', () => { keyed = true; }, true); addEventListener('pointerdown', () => { keyed = false; sound.wake(); }, true);
let state = 'menu', run = idle(), hold = 0, counting = 0, today = null, lastLow = -9, told = [], beat = false;
function idle() { const r = new Run({ seed: 1 }); r.items = []; r.next = 1e9; return r; }     // empty road behind the menus
const fade = () => { const v = $('veil'); v.classList.remove('on'); void v.offsetWidth; v.classList.add('on'); };      // hides the jump between two places
let shut = 0; addEventListener('click', e => { if (state === 'over' && performance.now() < shut && e.isTrusted) { e.stopPropagation(); e.preventDefault(); } }, true);
const SCREENS = { menu: 'menu', race: 'hud', pause: 'rest', over: 'end', cell: 'cellview', garage: 'garage', options: 'options' };
function go(s) {
  if (state === 'over' && s !== 'race') fade();
  state = s; for (const k in SCREENS) $(SCREENS[k]).hidden = k !== s;
  world.stage = s === 'garage' ? 'garage' : s === 'menu' || s === 'options'; world.inspect(s === 'cell'); sound.racing = s === 'race' && !counting;
  if (s !== 'race' && s !== 'pause') { sound.boost = false; sound.zone = 0; if (s !== 'over') run = idle(); }
  if (s === 'menu') $('best').textContent = save.best ? `Best: ${fmt(save.best)}.` : '';
  if (s === 'garage') garage(); else if (s !== 'over') world.setShip(save.ship);
  if (s !== 'race') $('fx').style.opacity = 0;
  if (keyed) ({ menu: $('race'), pause: $('resume'), over: $('again'), cell: $('eject'), garage: $('leave'), options: $('shut') })[s]?.focus({ preventScroll: true });
}
function race(day = null) {
  sound.start(); sound.play('tap'); today = day; counting = 0; hold = 0; spare = 0; lastLow = -9; told = []; beat = false; grabs.clear(); fade();
  run = new Run({ lesson: !taught && !day, gear: P.gearFor(save), ...(day && { seed: P.daySeed(day) }) });
  world.best = day ? 0 : save.far; $('count').hidden = true; hint(''); pop(''); banner(''); world.snap(); tuner.gaps.length = 0; go('race'); canvas.focus({ preventScroll: true });
}
// If the phone closes the page while it is in the background, the race so far still counts.
function bank() { if ((state === 'race' || state === 'pause') && run.dist > 1) { const copy = JSON.parse(JSON.stringify(save)); P.finish(copy, run, today); store.set('save', copy); } }
function results(early = false) {
  if (early) { run.over = true; run.boost = false; }
  const r = P.finish(save, run, today); keep();
  $('verdict').textContent = r.daily ? (r.record ? 'Today’s best!' : 'Daily course') : r.record ? 'New best!' : early ? 'Race ended' : 'Cell empty';
  $('final').textContent = fmt(r.score); $('fDist').textContent = fmt(run.dist) + ' m'; $('fChain').textContent = '×' + run.stats.mult; $('fClose').textContent = run.stats.close; $('fSparks').textContent = '+' + fmt(r.sparks + r.bonus);
  $('fBestName').textContent = r.daily ? 'Today’s best' : 'Best score'; $('fBest').textContent = fmt(r.daily ? save.daily.best : save.best);
  $('extra').innerHTML = r.done.map(m => `<li class="done"><span>Done: ${m.text}</span><b>+${m.reward}</b></li>`).join('') + (r.first ? `<li class="done"><span>First daily course today</span><b>+${P.DAILY_BONUS}</b></li>` : '');
  const next = Object.keys(P.SHIPS).find(k => !save.ships.includes(k)); $('fact').textContent = !next ? `${fmt(save.sparks)} sparks saved.` : save.sparks >= P.SHIPS[next].cost ? `You can unlock ${P.SHIPS[next].name} in the garage.` : `${fmt(save.sparks)} of ${fmt(P.SHIPS[next].cost)} sparks for ${P.SHIPS[next].name}.`;
  go('over'); shut = performance.now() + 600;      // a last tap to boost must not press a button
}
const pause = () => { if (state === 'race' && !run.over) { counting = 0; $('count').hidden = true; missions($('live'), run); go('pause'); } };
const resume = () => { sound.start(); counting = 1.8; $('count').textContent = ''; go('race'); canvas.focus({ preventScroll: true }); };

$('race').onclick = () => race(); $('daily').onclick = () => race(P.dayKey()); $('again').onclick = () => race(today && P.dayKey()); $('pause').onpointerdown = e => { e.preventDefault(); pause(); }; $('pause').onclick = pause;   // at first touch: browsers can swallow a tap that follows a fast swipe
 $('resume').onclick = resume;
$('quit').onclick = () => { sound.play('tap'); results(true); };
for (const id of ['home', 'back', 'leave']) $(id).onclick = () => { sound.play('tap'); go('menu'); };
$('toOptions').onclick = () => { sound.start(); sound.play('tap'); options(); go('options'); }; $('shut').onclick = () => { sound.play('tap'); go('menu'); };
for (const id of ['toGarage', 'endGarage']) $(id).onclick = () => { sound.start(); sound.play('tap'); peek = save.ship; go('garage'); };

/* the power cell, up close */
const press = (id, v) => $(id).setAttribute('aria-pressed', v);
function showEject(v) { world.view.ejectTo = v ? 1 : 0; press('eject', v); $('eject').textContent = v ? 'Insert capsule' : 'Eject capsule'; }
$('inspect').onclick = () => { sound.start(); sound.play('tap'); world.view.mode = 'cruise'; press('mode', false); go('cell'); showEject(false); };
$('eject').onclick = () => { const v = !world.view.ejectTo; showEject(v); sound.play(v ? 'jump' : 'land'); };
$('mode').onclick = () => { const v = world.view.mode !== 'boost'; world.view.mode = v ? 'boost' : 'cruise'; press('mode', v); sound.play(v ? 'boost' : 'cruise'); };

/* garage */
const SHIPS = Object.keys(P.SHIPS); let peek = save.ship, tab = 'Ships';
function missions(ul, r) {
  ul.innerHTML = save.active.map(m => { const v = P.mission(save, m, r); return `<li><span>${v.text}</span><b>+${v.reward}</b><div class="bar"><i style="transform:scaleX(${v.have / v.goal})"></i></div>${v.goal > 1 && (r || !v.once) ? `<small>${v.done ? 'Done' : `${fmt(v.have)} of ${fmt(v.goal)}`}</small>` : ''}</li>`; }).join('');
}
function garage() {
  world.setShip(peek); $('wallet').textContent = fmt(save.sparks);
  for (const t of ['Ships', 'Ups', 'Goals']) { $('t' + t).setAttribute('aria-selected', t === tab); $('p' + t).hidden = t !== tab; }
  const s = P.SHIPS[peek], g = { ...GEAR, ...s.gear }, own = save.ships.includes(peek), b = $('sGo');
  $('sName').textContent = s.name; $('sAbout').textContent = s.about;
  $('sStats').innerHTML = [['Handling', g.quick / 26], ['Charge', g.max / 115], ['Boost', 4.6 / g.boost], ['Toughness', 13 / g.hit]].map(([k, v]) => `<dt>${k}</dt><dd><i style="transform:scaleX(${Math.min(1, v)})"></i></dd>`).join('');
  b.disabled = own ? save.ship === peek : save.sparks < s.cost; b.textContent = own ? (save.ship === peek ? 'Your ship' : 'Fly this ship') : `Unlock for ${fmt(s.cost)}`;
  $('pUps').innerHTML = Object.entries(P.UPGRADES).map(([k, u]) => { const at = save.up[k] ?? 0, cost = P.COSTS[at]; return `<div><div><h3>${u.name}</h3><p>${u.about}</p><div class="pips" role="img" aria-label="Level ${at} of 4">${[0, 1, 2, 3].map(i => `<i class="${i < at ? 'on' : ''}"></i>`).join('')}</div></div><button data-up="${k}" aria-label="${cost ? `Upgrade ${u.name} for ${cost} sparks` : `${u.name} is full`}" ${!cost || save.sparks < cost ? 'disabled' : ''}>${cost ? fmt(cost) : 'Full'}</button></div>`; }).join('');
  missions($('pGoals'));
}
for (const t of ['Ships', 'Ups', 'Goals']) $('t' + t).onclick = () => { tab = t; sound.play('tap'); garage(); };
const flick = d => { peek = SHIPS[(SHIPS.indexOf(peek) + d + SHIPS.length) % SHIPS.length]; sound.play('steer'); garage(); }; $('prev').onclick = () => flick(-1); $('nextShip').onclick = () => flick(1);
$('sGo').onclick = () => { if (save.ships.includes(peek)) { save.ship = peek; sound.play('tap'); } else if (P.buyShip(save, peek)) sound.play('buy'); keep(); garage(); };
$('pUps').onclick = e => { const k = e.target.closest('button')?.dataset.up; if (k && P.buyUpgrade(save, k)) { sound.play('buy'); keep(); garage(); if (keyed) $('pUps').querySelector(`[data-up=${k}]`)?.focus(); } };

/* settings */
let sure = false;
function apply() {
  sound.on = opt.sound; sound.music = opt.music; world.calm = opt.calm; $('touch').hidden = !opt.buttons; store.set('sound', opt.sound); store.set('options', opt);
  const want = { high: 0, low: 3 }[opt.graphics]; if (want !== undefined && want !== level) setLevel(want); tuner.reset();
}
const YES = v => v ? 'On' : 'Off', LIST = [
  ['Sound', () => YES(opt.sound), () => { opt.sound = !opt.sound; }], ['Music', () => YES(opt.music), () => { opt.music = !opt.music; }],
  ...(navigator.vibrate && touchy ? [['Vibration', () => YES(opt.buzz), () => { opt.buzz = !opt.buzz; }]] : []),
  ['Controls', () => opt.buttons ? 'On‑screen buttons' : touchy ? 'Swipe and tap' : 'Keys or swipe', () => { opt.buttons = !opt.buttons; }],
  ['Graphics', () => ({ auto: 'Automatic', high: 'High', low: 'Low' })[opt.graphics], () => { opt.graphics = { auto: 'high', high: 'low', low: 'auto' }[opt.graphics]; if (opt.graphics === 'auto') setLevel(0); }],
  ['Less motion', () => YES(opt.calm), () => { opt.calm = !opt.calm; }],
  ['Erase progress', () => sure ? 'Tap again to erase' : '', () => { if (sure) { Object.assign(save, P.fresh()); keep(); taught = false; store.set('taught', false); for (const k in seen) delete seen[k]; store.set('seen', seen); store.set('best', 0); peek = save.ship; world.setShip(save.ship); sure = false; } else sure = true; }],
];
function options(focus) {
  if (focus === undefined) sure = false;
  $('opts').innerHTML = LIST.map(([n, v], i) => `<button data-i="${i}">${n}<span>${v()}</span></button>`).join(''); if (focus !== undefined && keyed) $('opts').children[focus].focus();
}
$('opts').onclick = e => { const b = e.target.closest('button'); if (!b) return; const i = +b.dataset.i; if (i !== LIST.length - 1) sure = false; LIST[i][2](); apply(); sound.play('tap'); options(i); };
document.addEventListener('visibilitychange', () => { if (document.hidden) { pause(); bank(); } sound.sleep(document.hidden); tuner.gaps.length = 0; });
addEventListener('blur', () => { if (!touchy) pause(); });       // keys go elsewhere once another window has the focus
canvas.addEventListener('webglcontextlost', () => { pause(); trouble('The graphics stopped working.', true); });
canvas.addEventListener('webglcontextrestored', () => { $('load').hidden = true; });

/* ---------- controls ---------- */
// Every finger is followed on its own, so a resting thumb never blocks the other one.
const SWIPE = 26, TAP = 14, grabs = new Map(), live = () => state === 'race' && !counting;
canvas.onpointerdown = e => { try { canvas.setPointerCapture(e.pointerId); } catch { /* already gone */ } grabs.set(e.pointerId, { x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY, at: e.timeStamp, used: false }); };
canvas.onpointermove = e => {
  const g = grabs.get(e.pointerId); if (!g) return; const dx = e.clientX - g.x, dy = e.clientY - g.y;
  if (state === 'cell') { world.view.yaw -= dx * .009; world.view.pitch = Math.min(1.2, Math.max(-.7, world.view.pitch + dy * .007)); g.x = e.clientX; g.y = e.clientY; return; }
  if (!live()) { g.x = e.clientX; g.y = e.clientY; return; }       // moves made during the countdown do not count
  // measured from the last swipe, so one long drag can cross two lanes
  if (Math.abs(dx) > SWIPE * (g.used ? 1.7 : 1) && Math.abs(dx) > Math.abs(dy)) { run.steer(Math.sign(dx)); g.used = true; g.x = e.clientX; g.y = e.clientY; }
  else if (dy < -SWIPE * 1.3 && -dy > Math.abs(dx)) { run.jump(); g.used = true; g.x = e.clientX; g.y = e.clientY; }
};
canvas.onpointerup = e => { const g = grabs.get(e.pointerId); grabs.delete(e.pointerId); if (g && live() && !opt.buttons && !g.used && Math.hypot(e.clientX - g.x0, e.clientY - g.y0) < TAP && e.timeStamp - g.at < 350) run.toggleBoost(); };
canvas.onpointercancel = e => { grabs.delete(e.pointerId); };
for (const [id, f] of [['bLeft', () => run.steer(-1)], ['bRight', () => run.steer(1)], ['bBoost', () => run.toggleBoost()], ['bJump', () => run.jump()]]) { $(id).onpointerdown = e => { e.preventDefault(); if (live()) f(); }; $(id).onclick = e => { if (!e.detail && live()) f(); }; }
addEventListener('keydown', e => {
  if (e.repeat || e.metaKey || e.ctrlKey || e.altKey) return; const k = e.key.toLowerCase();
  if (state === 'race') {
    const f = { arrowleft: () => run.steer(-1), a: () => run.steer(-1), arrowright: () => run.steer(1), d: () => run.steer(1), arrowup: () => run.jump(), w: () => run.jump(), ' ': () => run.toggleBoost(), p: pause, escape: pause }[k];
    if (f && !(k === ' ' && document.activeElement?.closest?.('#hud button'))) { e.preventDefault(); if (f === pause || !counting) f(); }
  } else if (state === 'pause' && (k === 'escape' || k === 'p')) resume(); else if (k === 'escape' && (['cell', 'garage', 'options'].includes(state) || (state === 'over' && performance.now() > shut))) go('menu');
});

/* ---------- heads-up display ---------- */
const bars = [...$('bars').querySelectorAll('b')], put = (id, t) => { const el = $(id); if (el.textContent !== t) el.textContent = t; }; let said = '', saidFor = 0, popped = 0, shown = 0;
function hint(t, time = 0) { if (t !== said) $('hint').textContent = said = t; saidFor = time; }
function pop(t, col = '#fff', time = 1) { if (t && popped > 1 && time <= 1) return; $('pop').textContent = t; $('pop').style.color = col; popped = t ? time : 0; }     // long messages are not cut short by quick ones
function banner(t, col = '#fff') { $('banner').textContent = t; $('banner').style.color = col; shown = t ? 2 : 0; }
const FIRST = { pulse: ['Beams blink. Go through while they’re dark'], freight: ['Long hauler! Take another lane'], pad: ['Hit the launch pad!'], drone: ['Drones drift side to side'] };
function once(k, t, time = 2.6) { if (seen[k]) return; seen[k] = 1; store.set('seen', seen); hint(t, time); }
function hud(dt) {
  put('score', fmt(run.score)); put('metres', `${fmt(run.dist)} m`);
  const m = run.mult * (run.boost ? 2 : 1), c = $('chain'); c.hidden = m < 2 && !run.chain; c.className = run.boost ? 'hot' : ''; if (!c.hidden) { const t = '×' + m; if (c.firstChild.textContent !== t) c.firstChild.textContent = t; c.lastChild.style.transform = `scaleX(${run.chain ? Math.max(0, run.chainLeft / 6.5) : 0})`; }
  bars.forEach((b, i) => { b.style.transform = `scaleX(${Math.min(1, Math.max(0, run.full * 4 - i))})`; }); $('bars').className = run.full <= .25 ? 'low' : run.boost ? 'boost' : ''; $('hud').className = run.coast ? 'pad dead' : 'pad';
  const p = $('power'); p.hidden = !run.power;
  if (run.power) { if (p.dataset.k !== run.power) { p.dataset.k = run.power; p.innerHTML = `${POWERS[run.power].name}<span>${run.power !== 'jump' ? POWERS[run.power].tip : opt.buttons ? 'Leaps low barriers' : touchy ? POWERS.jump.tip : 'Up arrow leaps low barriers'}</span><u></u>`; p.style.color = HUE[run.power]; } p.lastChild.style.transform = `scaleX(${Math.min(1, run.left / (POWERS[run.power].time * run.gear.power))})`; } else p.dataset.k = '';
  if (opt.buttons) { $('bJump').hidden = run.power !== 'jump'; if ($('bBoost').getAttribute('aria-pressed') !== String(run.boost)) press('bBoost', run.boost); }
  popped = Math.max(0, popped - dt * 1.1); if (!popped) put('pop', ''); $('pop').style.opacity = Math.min(1, popped * 2); $('pop').style.transform = opt.calm ? '' : `translateY(${(1 - Math.min(1, popped)) * -6}px)`;
  shown = Math.max(0, shown - dt); if (!shown) put('banner', ''); $('banner').style.opacity = Math.min(1, shown * 2, (2 - shown) * 5 + .01);
  const low = run.full < .18 && !run.over; if (low && !run.coast && run.time - lastLow > 1.5) { lastLow = run.time; sound.play('low'); }
  const f = world.flash, fx = $('fx'); fx.style.setProperty('--fx', run.safe > 0 ? '#ff3a2c' : run.coast ? '#0a0618' : low ? '#ff8a00' : HUE.boost); fx.style.opacity = Math.max(run.safe * .55, run.coast ? .8 : 0, f * (opt.calm ? .15 : .5), low ? .28 + (opt.calm ? 0 : .14 * Math.sin(run.time * 7)) : 0);
  if (saidFor && (saidFor -= dt) <= 0) hint('');
  if (run.coast && !run.over) hint('Cell empty! Grab a capsule');
  else if (said.startsWith('Cell empty')) hint('');
  else if (!taught && !today && !run.over) lesson(run.dist);
  else if (!run.over && !taught && run.dist < 60) hint(opt.buttons ? 'Left and right dodge. Boost breaks glass' : touchy ? 'Swipe to dodge. Tap to boost' : 'Arrows dodge. Space boosts', 2.5);
  else if (!run.over && !said && !shown) for (const it of run.items) if (FIRST[it.kind] && !seen[it.kind] && it.at > run.dist + 20 && it.at < run.dist + 95) { once(it.kind, FIRST[it.kind][0]); break; }
  for (const a of save.active) if (!told.includes(a.k) && P.mission(save, a, run).done) { told.push(a.k); pop(`Mission done!\n${P.mission(save, a, run).text}`, '#ffc23d', 2.4); sound.play('zone'); }
  if (!today && save.best && !beat && run.score > save.best) { beat = true; pop('New best!', HUE.cruise, 1.8); sound.play('buy'); }
}
function lesson(d) {
  const b = opt.buttons, say = (t, k, btn) => b ? btn : touchy ? t : k;
  hint(d < 74 ? say('Swipe sideways to dodge', 'Left and right arrows to dodge', 'Left and right buttons dodge') : d < 116 ? 'Sparks add a little energy' : d < 124 ? 'Capsules refill a whole bar' : d < 150 ? '' : d < 212 ? (run.boost ? 'Hold on…' : say('Tap to boost through glass!', 'Space to boost through glass!', 'Press Boost to smash the glass!'))
    : d < 262 ? (run.boost ? say('Tap again to save energy', 'Space again to save energy', 'Press Boost again to save energy') : 'Boosting drains energy fast') : d < 316 ? (run.power === 'jump' ? (d > 288 ? say('Swipe up to jump!', 'Up arrow to jump!', 'Press Jump!') : 'You can jump now') : 'Watch out') : d < 390 ? 'Risky moves build your chain. Go!' : '');
  if (d > 400) { taught = true; store.set('taught', true); hint(''); }
}
const buzz = n => { if (opt.buzz) try { navigator.vibrate?.(n); } catch { /* not allowed */ } };
function hear(e) {
  world.react(e); if (e.type !== 'over') sound.play(e.type);
  if (['boost', 'cruise', 'crash', 'empty'].includes(e.type)) sound.boost = e.type === 'boost';
  if (e.type === 'smash') { pop('Smash! +100', '#ffb3cd'); buzz(25); } if (e.type === 'crash') { pop('Crash!', '#ff9a7a'); buzz(70); } if (e.type === 'blocked') { pop('Shield saved you', HUE.shield); buzz(40); }
  if (e.type === 'close') { pop('Close call! +25', '#ffe08a'); buzz(12); } if (e.type === 'chain') pop(`Chain ×${e.mult}`, '#ffe08a'); if (e.type === 'saved') { pop('Back from empty! +150', HUE.cruise); buzz([20, 40, 20]); }
  if (e.type === 'zone') { sound.zone = e.zone; banner(ZONES[e.zone % 4].name); }
  if (e.type === 'over') { hold = 1.4; hint(''); sound.play('over'); sound.boost = false; }
}

/* ---------- loop ---------- */
let last = performance.now(), spare = 0, held = false;
const draw = () => glowOn ? composer.render() : renderer.render(world.scene, world.camera);
function tick(now) {
  if (held) return; const gap = now - last, dt = Math.min(gap / 1000, .05); last = now;
  if (innerWidth !== size[0] || innerHeight !== size[1]) resize();          // some phones rotate without a resize event
  if (state === 'race' && counting) {
    const was = Math.ceil(counting / .6); counting = Math.max(0, counting - dt); const n = Math.ceil(counting / .6), el = $('count'); el.hidden = !n; if (n && el.textContent !== String(n)) { el.textContent = n; sound.play('count'); } if (!n && was) { sound.racing = true; el.textContent = ''; }
  } else if (state === 'race') {
    for (spare += dt; spare >= 1 / 120; spare -= 1 / 120) run.step(1 / 120);
    const heard = run.events; run.events = []; for (const e of heard) hear(e); hud(dt);
    if (run.over && (hold -= dt) <= 0) results();
  } else if (state === 'menu' || state === 'options' || state === 'garage') { run.dist += (state === 'garage' ? 9 : 26) * dt; run.time += dt; }
  if (state !== 'pause' && !counting) world.update(run, dt, state === 'race');
  draw(); if (state === 'race') tuner.add(gap);
}
setLevel({ high: 0, low: 3 }[opt.graphics] ?? 0); apply(); world.setShip(save.ship); if (glowOn) renderer.setRenderTarget(composer.readBuffer);   // prepare shaders for the way they will be drawn
world.warm(); renderer.setRenderTarget(null); go('menu'); world.snap();
document.fonts?.ready.then(() => world.refreshText()); document.fonts?.load?.('800 46px Oxanium').then(() => world.refreshText()).catch(() => {});
$('load').hidden = true; if (rescued) $('best').textContent += ' Opened with simple graphics because it did not start last time. You can change this in Settings.';
renderer.setAnimationLoop(tick); setTimeout(opened, 4000);

// For automated checks.
window.game = { world, renderer, setLevel, save, opt, tuner, go, race, results, hud, hear, draw, garage, get level() { return level; }, get run() { return run; }, set run(r) { run = r; }, get state() { return state; }, set peek(k) { peek = k; }, set tab(t) { tab = t; }, hold(v = true) { held = v; }, set taught(v) { taught = v; }, bloom: v => { glowOn = v; } };
