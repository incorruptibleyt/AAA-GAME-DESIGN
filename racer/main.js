// Ties the rules, the world, the sound and the screens together.
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { Run, POWERS, BAR } from './rules.js';
import { createWorld } from './world.js';
import { createSound } from './sound.js';
import { HUE } from './cell.js';

const $ = id => document.getElementById(id), fmt = n => Math.floor(n).toLocaleString();
const store = { get(k, d) { try { return JSON.parse(localStorage.getItem('cellrush.' + k)) ?? d; } catch { return d; } }, set(k, v) { try { localStorage.setItem('cellrush.' + k, JSON.stringify(v)); } catch { /* private mode */ } } };
const touchy = matchMedia('(pointer: coarse)').matches, calm = matchMedia('(prefers-reduced-motion: reduce)').matches;

/* ---------- renderer ---------- */
const canvas = $('view'), renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05; renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const world = createWorld(renderer), sound = createSound(); world.calm = calm;
const target = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, samples: 4 }), composer = new EffectComposer(renderer, target);
const bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), .55, .55, .82);
composer.addPass(new RenderPass(world.scene, world.camera)); composer.addPass(bloom); composer.addPass(new OutputPass());
let scale = Math.min(devicePixelRatio, 1.8);
function resize() { const w = innerWidth, h = innerHeight; renderer.setPixelRatio(scale); renderer.setSize(w, h, false); composer.setPixelRatio(scale); composer.setSize(w, h); bloom.setSize(w * scale / 2, h * scale / 2); world.resize(w, h); }
addEventListener('resize', resize);

/* ---------- screens ---------- */
let keyed = false; addEventListener('keydown', () => { keyed = true; }, true); addEventListener('pointerdown', () => { keyed = false; }, true);
let state = 'menu', run = idle(), best = store.get('best', 0), taught = store.get('taught', false), hold = 0;
function idle() { const r = new Run({ seed: 1 }); r.items = []; r.next = 1e9; return r; }     // empty road behind the menu
const SCREENS = { menu: 'menu', race: 'hud', pause: 'rest', over: 'end', cell: 'cellview' };
function go(s) {
  state = s; for (const k in SCREENS) $(SCREENS[k]).hidden = k !== s && !(k === 'race' && s === 'pause');
  world.stage = s === 'menu'; world.inspect(s === 'cell'); sound.racing = s === 'race';
  if (s === 'menu') { run = idle(); $('best').textContent = best ? `Best: ${fmt(best)}.` : ''; }
  if (s !== 'race') $('fx').style.opacity = 0;
  if (keyed) ({ menu: $('race'), pause: $('resume'), over: $('again'), cell: $('eject') })[s]?.focus({ preventScroll: true });
}
function race() { sound.start(); sound.play('tap'); run = new Run({ lesson: !taught }); hint(''); pop(''); world.snap(); go('race'); canvas.focus({ preventScroll: true }); }
function finish() {
  const record = run.score > best; if (record) { best = Math.floor(run.score); store.set('best', best); }
  $('verdict').textContent = record ? 'New best!' : 'Cell empty'; $('final').textContent = fmt(run.score); $('fDist').textContent = fmt(run.dist) + ' m'; $('fSparks').textContent = fmt(run.sparks); $('fGlass').textContent = run.smashed; $('fBest').textContent = fmt(best);
  go('over');
}
const pause = () => { if (state === 'race' && !run.over) { go('pause'); } }, resume = () => { sound.start(); go('race'); canvas.focus({ preventScroll: true }); };

$('race').onclick = $('again').onclick = race; $('pause').onclick = pause; $('resume').onclick = resume; $('quit').onclick = $('home').onclick = $('back').onclick = () => { sound.play('tap'); go('menu'); };
$('inspect').onclick = () => { sound.start(); sound.play('tap'); world.view.mode = 'cruise'; press('eject', false); press('mode', false); go('cell'); };
const press = (id, v) => $(id).setAttribute('aria-pressed', v);
$('eject').onclick = () => { const v = !world.view.ejectTo; world.view.ejectTo = v ? 1 : 0; press('eject', v); $('eject').textContent = v ? 'Insert capsule' : 'Eject capsule'; sound.play(v ? 'jump' : 'land'); };
$('mode').onclick = () => { const v = world.view.mode !== 'boost'; world.view.mode = v ? 'boost' : 'cruise'; press('mode', v); sound.play(v ? 'boost' : 'cruise'); };
function setSound(v) { sound.on = v; store.set('sound', v); $('sound').textContent = v ? 'Sound on' : 'Sound off'; }
$('sound').onclick = () => { sound.start(); setSound(!sound.on); sound.play('tap'); }; $('sound').removeAttribute('aria-pressed'); setSound(store.get('sound', true));
$('keys').textContent = touchy ? 'Swipe sideways to steer. Tap to boost or slow down. Swipe up to jump when you have the Jump capsule.' : 'Arrow keys or A and D steer. Space boosts. Up arrow jumps when you have the Jump capsule. You can also swipe and click.';
document.addEventListener('visibilitychange', () => { if (document.hidden) pause(); sound.sleep(document.hidden); });

/* ---------- controls ---------- */
const SWIPE = 26; let grab = null;
canvas.onpointerdown = e => { if (grab) return; try { canvas.setPointerCapture(e.pointerId); } catch { /* already gone */ } grab = { id: e.pointerId, x: e.clientX, y: e.clientY, at: performance.now(), used: false }; };
canvas.onpointermove = e => {
  if (!grab || e.pointerId !== grab.id) return; const dx = e.clientX - grab.x, dy = e.clientY - grab.y;
  if (state === 'cell') { world.view.yaw -= dx * .009; world.view.pitch = Math.min(1.2, Math.max(-.7, world.view.pitch + dy * .007)); grab.x = e.clientX; grab.y = e.clientY; return; }
  if (state !== 'race') return;
  // measured from the last swipe, so one long drag can cross two lanes
  if (Math.abs(dx) > SWIPE * (grab.used ? 1.7 : 1) && Math.abs(dx) > Math.abs(dy)) { run.steer(Math.sign(dx)); grab.used = true; grab.x = e.clientX; grab.y = e.clientY; }
  else if (dy < -SWIPE * 1.3 && -dy > Math.abs(dx)) { run.jump(); grab.used = true; grab.x = e.clientX; grab.y = e.clientY; }
};
canvas.onpointerup = e => { if (grab?.id === e.pointerId) { if (state === 'race' && !grab.used && performance.now() - grab.at < 350) run.toggleBoost(); grab = null; } };
canvas.onpointercancel = () => { grab = null; };
addEventListener('keydown', e => {
  if (e.repeat || e.metaKey || e.ctrlKey) return; const k = e.key.toLowerCase();
  if (state === 'race') { const f = { arrowleft: () => run.steer(-1), a: () => run.steer(-1), arrowright: () => run.steer(1), d: () => run.steer(1), arrowup: () => run.jump(), w: () => run.jump(), ' ': () => run.toggleBoost(), p: pause, escape: pause }[k]; if (f) { e.preventDefault(); f(); } }
  else if (state === 'pause' && (k === 'escape' || k === 'p')) resume(); else if (state === 'cell' && k === 'escape') go('menu');
});

/* ---------- heads-up display ---------- */
const bars = [...$('bars').querySelectorAll('b')]; let said = '', lastLow = 0, popped = 0;
function hint(t) { if (t !== said) $('hint').textContent = said = t; }
function pop(t, col = '#fff') { $('pop').textContent = t; $('pop').style.color = col; popped = t ? 1 : 0; }
function hud(dt) {
  $('score').textContent = fmt(run.score); $('metres').textContent = fmt(run.dist) + ' m'; $('times').hidden = !run.boost;
  bars.forEach((b, i) => { b.style.transform = `scaleX(${Math.min(1, Math.max(0, run.energy / BAR - i))})`; }); $('bars').className = run.bars <= 1 ? 'low' : run.boost ? 'boost' : '';
  const p = $('power'); p.hidden = !run.power;
  if (run.power) { if (p.dataset.k !== run.power) { p.dataset.k = run.power; p.innerHTML = `${POWERS[run.power].name}<span>${run.power === 'jump' && !touchy ? 'Up arrow leaps low barriers' : POWERS[run.power].tip}</span><u></u>`; p.style.color = HUE[run.power]; } p.lastChild.style.transform = `scaleX(${run.left / POWERS[run.power].time})`; } else p.dataset.k = '';
  popped = Math.max(0, popped - dt * 1.1); $('pop').style.opacity = Math.min(1, popped * 2); $('pop').style.transform = calm ? '' : `translateY(${(1 - popped) * -36}px)`;
  const low = run.energy < BAR * .7; if (low && run.time - lastLow > 1.5) { lastLow = run.time; sound.play('low'); }
  const f = world.flash, fx = $('fx'); fx.style.setProperty('--fx', run.safe > 0 ? '#ff3a2c' : low ? '#ff8a00' : HUE.boost); fx.style.opacity = Math.max(run.safe * .55, f * .5, low ? .28 + .14 * Math.sin(run.time * 7) : 0);
  if (!taught && !run.over) {
    const d = run.dist;
    hint(d < 74 ? (touchy ? 'Swipe sideways to dodge' : 'Left and right arrows to dodge') : d < 116 ? 'Sparks add a little energy' : d < 124 ? 'Capsules refill a whole bar' : d < 150 ? '' : d < 212 ? (run.boost ? 'Hold on…' : touchy ? 'Tap to boost through glass!' : 'Space to boost through glass!') : d < 262 ? (run.boost ? (touchy ? 'Tap again to save energy' : 'Space again to save energy') : 'Boosting drains energy fast') : d < 316 ? (run.power === 'jump' ? (d > 288 ? (touchy ? 'Swipe up to jump!' : 'Up arrow to jump!') : 'You can jump now') : 'Watch out') : d < 400 ? 'You’re on your own. Go!' : '');
    if (d > 420) { taught = true; store.set('taught', true); hint(''); }
  }
}
function hear(e) {
  world.react(e); if (e.type !== 'over') sound.play(e.type);
  if (e.type === 'boost' || e.type === 'cruise' || e.type === 'crash') sound.boost = e.type === 'boost';
  if (e.type === 'smash') pop('Smash! +100', '#ffb3cd'); if (e.type === 'crash') { pop('−1 bar', '#ff9a7a'); navigator.vibrate?.(60); } if (e.type === 'blocked') pop('Shield saved you', HUE.shield);
  if (e.type === 'over') { hold = 1.5; hint(''); sound.play('over'); sound.boost = false; }
}

/* ---------- loop ---------- */
let last = performance.now(), slow = 0, bloomOn = true, spare = 0, held = false;
const draw = () => bloomOn ? composer.render() : renderer.render(world.scene, world.camera);
function tick(now) {
  if (held) return; const gap = now - last, dt = Math.min(gap / 1000, .05); last = now;
  if (state === 'race') {
    for (spare += dt; spare >= 1 / 120; spare -= 1 / 120) run.step(1 / 120);
    for (const e of run.events) hear(e); run.events.length = 0; hud(dt);
    if (run.over && (hold -= dt) <= 0) finish();
  } else if (state === 'menu') { run.dist += 26 * dt; run.time += dt; }
  if (state !== 'pause') world.update(run, dt, state === 'race');
  draw();
  // Keep it smooth on weaker phones: lower the resolution first, then switch the glow off.
  slow = gap > 24 && gap < 400 ? slow + 1 : Math.max(0, slow - .5);
  if (slow > 45) { slow = 0; if (scale > 1.05) { scale = Math.max(1, scale - .4); resize(); } else if (bloomOn) { bloomOn = false; } else if (scale > .7) { scale = .7; resize(); } }
}
resize(); world.warm(); go('menu'); world.snap();
document.fonts?.ready.then(() => world.refreshText()); document.fonts?.load?.('700 46px Oxanium').then(() => world.refreshText()).catch(() => {});
$('load').remove(); renderer.setAnimationLoop(tick);

// For automated checks.
window.game = { world, go, race, hud, get run() { return run; }, set run(r) { run = r; }, get state() { return state; }, hold(v = true) { held = v; }, set taught(v) { taught = v; }, draw, bloom: v => { bloomOn = v; }, hear };
