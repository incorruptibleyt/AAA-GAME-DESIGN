import * as THREE from 'three';
import { createDevice } from './model.js';

const $ = id => document.getElementById(id), rad = THREE.MathUtils.degToRad;
const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
const el = $('view'), renderer = new THREE.WebGLRenderer({ canvas: el, antialias: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.VSMShadowMap;

const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(34, 1, .5, 200);
const device = createDevice(), S = .1;               // 1 scene unit = 1 cm
const pose = new THREE.Group(), turn = new THREE.Group(); // tilt in view space, then turntable yaw
device.root.scale.setScalar(S); device.root.position.x = .45;  // spin about the middle of the body
turn.add(device.root); pose.add(turn); scene.add(pose);

/* ---------- leather table ---------- */
function leather() {
  // Cracked grain: distance to the edges of a warped, tiling Voronoi pattern.
  const n = 512, G = 26, r = (() => { let s = 9; return () => (s = (s * 16807) % 2147483647) / 2147483647; })();
  const pts = Array.from({ length: G * G }, () => [r(), r()]);
  const c = Object.assign(document.createElement('canvas'), { width: n, height: n }), x = c.getContext('2d'), im = x.createImageData(n, n);
  for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) {
    const w = 2 * Math.PI / n, u = (i / n) * G + .55 * Math.sin(j * w * 5 + Math.sin(i * w * 3)), v = (j / n) * G + .55 * Math.sin(i * w * 4 + Math.cos(j * w * 6));
    let a = 9, b = 9; const cu = Math.floor(u), cv = Math.floor(v);
    for (let q = -1; q < 2; q++) for (let p = -1; p < 2; p++) {
      const s = pts[((cv + q + G) % G) * G + ((cu + p + G) % G)], d = Math.hypot(cu + p + s[0] - u, cv + q + s[1] - v);
      if (d < a) { b = a; a = d; } else if (d < b) b = d;
    }
    const e = Math.min((b - a) * 3.2, 1), h = 255 * (.25 + .7 * e ** .6 - .12 * a + .05 * r()), k = (j * n + i) * 4;
    im.data[k] = im.data[k + 1] = im.data[k + 2] = h; im.data[k + 3] = 255;
  }
  x.putImageData(im, 0, 0);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(13, 13); t.anisotropy = 8;
  return t;
}
const grain = leather();
const table = new THREE.Mesh(new THREE.PlaneGeometry(110, 110), new THREE.MeshPhysicalMaterial({ color: '#0c0a0a', specularIntensity: .5, envMapIntensity: .95, roughness: .4, bumpMap: grain, bumpScale: .3 }));
table.rotation.x = -Math.PI / 2; table.receiveShadow = true; scene.add(table);

// The green bar mat behind it, unbranded. A low-resolution texture gives it the out-of-focus look of the video.
const mat = (() => {
  const c = Object.assign(document.createElement('canvas'), { width: 1024, height: 80 }), x = c.getContext('2d');
  x.fillStyle = '#1d5c14'; x.fillRect(0, 0, 1024, 80);
  for (let j = 0; j < 7; j++) for (let i = -1; i < 86; i++) {
    const u = i * 12 + (j % 2) * 6, v = j * 12 + 2, g = x.createRadialGradient(u + 5, v + 3, 0, u + 6, v + 5, 7);
    g.addColorStop(0, '#8df05c'); g.addColorStop(.6, '#4fbf34'); g.addColorStop(1, 'rgba(29,92,20,0)'); x.fillStyle = g; x.fillRect(u - 1, v - 1, 14, 13);
  }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.generateMipmaps = false; t.minFilter = THREE.LinearFilter;
  const m = new THREE.Mesh(new THREE.BoxGeometry(110, .5, 8.5), [0, 1, 2, 3, 4, 5].map(i => new THREE.MeshStandardMaterial(i === 2 ? { map: t, roughness: .7 } : { color: '#123d0d', roughness: .8 })));
  m.position.set(0, .2, -30); m.rotation.y = -.06; scene.add(m);
  return m;
})();
const sweep = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), new THREE.ShadowMaterial({ opacity: .28 }));
sweep.rotation.x = -Math.PI / 2; sweep.receiveShadow = true; sweep.visible = false; scene.add(sweep);

/* ---------- lighting ---------- */
const pm = new THREE.PMREMGenerator(renderer);
function room(ambient, panels) {
  const s = new THREE.Scene(); s.background = new THREE.Color(ambient);
  for (const [az, elv, w, h, col, k] of panels) {
    const p = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(col).multiplyScalar(k), side: THREE.DoubleSide }));
    p.position.setFromSphericalCoords(10, rad(90 - elv), rad(az)); p.lookAt(0, 0, 0); s.add(p);
  }
  return pm.fromScene(s, .012).texture;
}
const dir = (col, k, az, elv, shadow) => {
  const l = new THREE.DirectionalLight(col, k); l.position.setFromSphericalCoords(40, rad(90 - elv), rad(az));
  if (shadow) { l.castShadow = true; l.shadow.mapSize.set(1024, 1024); l.shadow.radius = 5; l.shadow.blurSamples = 10; l.shadow.intensity = .85; l.shadow.bias = -.0006; l.shadow.normalBias = .03; Object.assign(l.shadow.camera, { left: -11, right: 11, top: 14, bottom: -11, near: 10, far: 70 }); }
  return l;
};
const rigs = {
  bar: {
    env: room('#0b090c', [[160, 62, 9, 5, '#fff1e2', 3], [-64, 20, 2.2, 5, '#4a2cff', 16], [-52, 48, .7, .7, '#8f86ff', 50], [75, 34, 1.1, 6, '#ff6a4a', 4], [180, 8, 20, 2.4, '#4fae35', 1.1], [20, 75, 5, 3, '#ffffff', 3]]),
    lights: [dir('#4a2cff', 4.2, -62, 20), dir('#fff2e6', 1.5, 155, 62, true), dir('#ff8a70', .4, 85, 22), dir('#b7a4ff', 1, 28, 40)],
    exposure: 1, bg: '#0b090a', fog: [34, 74], envk: 1,
  },
  studio: {
    env: room('#b9b6ba', [[-60, 35, 7, 10, '#ffffff', 5], [70, 30, 3, 11, '#ffffff', 6], [0, 88, 12, 12, '#ffffff', 3], [180, 25, 14, 4, '#ffffff', 3], [10, 5, 1.2, 9, '#222222', 1]]),
    lights: [dir('#ffffff', 2.1, -35, 52, true), dir('#ffffff', .9, 50, 25)],
    exposure: .95, bg: '#e9e2e6', fog: null, envk: .62,
  },
};
const rig = new THREE.Group(); scene.add(rig);
let mode = 'bar', dirty = true;
function setLight(name) {
  mode = name; dirty = true; const r = rigs[name], bar = name === 'bar';
  rig.clear(); rig.add(...r.lights); for (const l of r.lights) rig.add(l.target);
  scene.environment = r.env; scene.environmentIntensity = r.envk; scene.background = new THREE.Color(r.bg);
  scene.fog = r.fog ? new THREE.Fog(r.bg, ...r.fog) : null;
  renderer.toneMappingExposure = r.exposure; table.visible = mat.visible = bar; sweep.visible = !bar;
  document.body.classList.toggle('studio', !bar); $('light').setAttribute('aria-pressed', !bar);
}
setLight('bar');

/* ---------- control: drag spins the device on the table; dragging up past level lifts and tips it ---------- */
const cur = { yaw: 24, pitch: 30, zoom: 1, split: 0 }, goal = { ...cur };
let spin = !still, idle = 0;
const VIEWS = [['Front', 14, 24], ['Logo', 180, 20], ['Screen', 90, 14], ['Pod', -82, 30], ['Top', 20, 74], ['Underside', 14, -62]];
const near = (a, b) => b + Math.round((a - b) / 360) * 360;
const setSpin = on => { spin = on; $('spin').setAttribute('aria-pressed', on); };
$('views').innerHTML = VIEWS.map(([n], i) => `<button data-i="${i}">${n}</button>`).join('');
$('views').onclick = e => { const v = VIEWS[e.target.dataset.i]; if (!v) return; setSpin(false); goal.yaw = near(goal.yaw, v[1]); goal.pitch = v[2]; };
$('spin').onclick = () => setSpin(!spin);
$('split').onclick = () => { goal.split = goal.split ? 0 : 1; $('split').setAttribute('aria-pressed', !!goal.split); };
$('light').onclick = () => setLight(mode === 'bar' ? 'studio' : 'bar');
setSpin(spin);

/* ---------- the screen: on-page buttons, or tap the device itself ---------- */
const lcd = device.screen; let boot = 9, press = 0;
function setScreen(on, mode = lcd.state.mode) {
  const waking = on && !lcd.state.on;
  boot = waking && !still ? 0 : 9;
  lcd.set({ on, mode, bars: boot ? 4 : 0, labels: !!boot, digits: !!boot }); dirty = true;
  $('power').textContent = on ? 'Turn screen off' : 'Turn screen on'; $('power').setAttribute('aria-pressed', on);
  $('mode').disabled = !on; $('mode').setAttribute('aria-pressed', on && mode === 'BOOST');
}
const flip = () => lcd.state.mode === 'BOOST' ? 'NORM' : 'BOOST';
const faceScreen = () => { setSpin(false); goal.yaw = near(goal.yaw, 90); goal.pitch = 14; };
$('power').onclick = () => { const on = !lcd.state.on; if (on) faceScreen(); press = 1; setScreen(on); };
$('mode').onclick = () => { faceScreen(); press = 1; setScreen(true, flip()); };
const ray = new THREE.Raycaster(), at = new THREE.Vector2();
function overScreen(e) {
  at.set(e.clientX / innerWidth * 2 - 1, 1 - e.clientY / innerHeight * 2); ray.setFromCamera(at, camera);
  const hit = ray.intersectObject(device.root, true)[0];
  return !!hit && (hit.object.name === 'screen' || hit.object.name === 'button');
}
// Wake-up: bars fill from the bottom, then the mode label, then the numbers.
function stepScreen(dt) {
  if (boot < 1) {
    boot += dt / .8;
    const bars = Math.min(4, Math.floor(boot * 6)), labels = boot > .75, digits = boot >= 1, s = lcd.state;
    if (bars !== s.bars || labels !== s.labels || digits !== s.digits) { lcd.set({ bars, labels, digits }); dirty = true; }
  }
  if (press > 0) { press = Math.max(0, press - dt / .22); lcd.press(Math.sin(press * Math.PI)); dirty = true; }
}

const touch = new Map(); let down = null, gap = 0;

const zoomBy = k => goal.zoom = THREE.MathUtils.clamp(goal.zoom * k, .42, 1.5);
const nudge = (x, y) => { goal.yaw += x; goal.pitch = THREE.MathUtils.clamp(goal.pitch + y, -85, 86); idle = 1.2; };
el.onpointerdown = e => { el.setPointerCapture(e.pointerId); touch.set(e.pointerId, [e.clientX, e.clientY]); gap = 0; down = touch.size === 1 ? [e.clientX, e.clientY] : null; };
el.onpointerup = el.onpointercancel = e => {
  touch.delete(e.pointerId); gap = 0;
  if (e.type === 'pointerup' && down && Math.hypot(e.clientX - down[0], e.clientY - down[1]) < 7 && overScreen(e)) {
    press = 1; setSpin(false); lcd.state.on ? setScreen(true, flip()) : setScreen(true);
  }
  down = null;
};
el.onpointermove = e => {
  const p = touch.get(e.pointerId);
  if (!p) { if (e.pointerType === 'mouse') el.style.cursor = overScreen(e) ? 'pointer' : ''; return; }
  if (touch.size === 1) nudge((e.clientX - p[0]) * .42, (e.clientY - p[1]) * .32);
  touch.set(e.pointerId, [e.clientX, e.clientY]);
  if (touch.size === 2) { const [a, b] = [...touch.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); if (gap) zoomBy(gap / d); gap = d; idle = 1.2; }
};
el.addEventListener('wheel', e => { e.preventDefault(); zoomBy(Math.exp(e.deltaY * .0011)); }, { passive: false });
el.onkeydown = e => {
  const k = { ArrowLeft: () => nudge(-12, 0), ArrowRight: () => nudge(12, 0), ArrowUp: () => nudge(0, 8), ArrowDown: () => nudge(0, -8), '+': () => zoomBy(.88), '=': () => zoomBy(.88), '-': () => zoomBy(1.14) }[e.key];
  if (k) { e.preventDefault(); k(); }
};

const MIN = 9; // lowest camera angle before the device itself tips
const mid = new THREE.Vector3(), axis = new THREE.Vector3(1, 0, 0), centre = new THREE.Vector3(0, 4.9, 0);
function frame() {
  const elv = Math.max(cur.pitch, MIN), tip = Math.min(cur.pitch - MIN, 0), a = camera.aspect;
  const dist = Math.max((18.4 + cur.split * 1.5) / free, (3.9 + cur.split * 2) / (.3057 * a)) * cur.zoom;
  const lift = Math.min(-tip / 40, 1) * 3.2;
  turn.rotation.y = rad(cur.yaw);
  // tip about the middle of the device, then raise it clear of the table
  pose.quaternion.setFromAxisAngle(axis, rad(tip));
  pose.position.copy(centre).sub(mid.copy(centre).applyQuaternion(pose.quaternion)); pose.position.y += lift;
  device.pod.position.x = cur.split * 26; device.battery.position.x = cur.split * -12;
  if (scene.fog) { scene.fog.near = dist + 9; scene.fog.far = dist + 49; }
  const ty = 4.75 + lift * .96;
  camera.position.set(0, ty + dist * Math.sin(rad(elv)), dist * Math.cos(rad(elv))); camera.lookAt(0, ty, 0);
}
let free = 1; // share of the height left between the title and the controls
function resize() {
  const w = innerWidth, h = innerHeight, foot = document.querySelector('nav').offsetHeight + 22, head = 74;
  free = Math.max(.35, (h - foot - head) / h);
  camera.setViewOffset(w, h, 0, (foot - head) / 2, w, h); renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix(); dirty = true;
}
addEventListener('resize', resize); resize();

let last = performance.now(), held = false, slow = 0;
function tick(now) {
  if (held) return;
  const gap = now - last, dt = Math.min(gap / 1000, .05); last = now; idle = Math.max(0, idle - dt);
  if (spin && !idle && !touch.size) goal.yaw += dt * 22;
  const k = still ? 1 : 1 - Math.exp(-dt * 9);
  stepScreen(dt);
  let moving = dirty;
  for (const q in cur) { const d = goal[q] - cur[q]; if (Math.abs(d) > 1e-3) { cur[q] += d * k; moving = true; } }
  if (!moving) { slow = 0; return; }                    // nothing changed: leave the last picture up
  // Drop the resolution a step if frames keep running long, so weaker phones stay smooth.
  slow = gap > 30 && gap < 400 ? slow + 1 : Math.max(0, slow - 1);
  if (slow > 24 && renderer.getPixelRatio() > 1) { renderer.setPixelRatio(Math.max(1, renderer.getPixelRatio() - .35)); slow = 0; }
  dirty = false; frame(); renderer.render(scene, camera);
}
renderer.setAnimationLoop(tick);
$('note').textContent = 'Drag to turn it, scroll or pinch to zoom.';

// Hook for rendering from an exact camera, used to check the model against the video frames.
export const debug = window.viewer = {
  THREE, scene, camera, renderer, device, rig, pose, turn, goal, cur, setLight, setSpin, setScreen, VIEWS,
  hold(v = true) { held = v; }, frame, render: () => renderer.render(scene, camera),
};
