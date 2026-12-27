// Everything you see: sky, city, track, obstacles, effects and the camera. Reads a Run, never changes it.
import * as THREE from './lib/three.module.min.js';
import { LANES, LANE, VIEW, ZONE, ZONES, zoneAt } from './rules.js';
import { createCell, glow, HUE, BEND } from './cell.js';
import { createShip } from './ships.js';
import { createObstacles } from './obstacles.js';
import { createCity } from './city.js';
import { bend, slab, box, fuse, tidy } from './shapes.js';

const NIGHT = '#140a33', STEP = 62;
// One look per district: two neon colours, the sky from top to horizon, and the haze.
const LOOK = [
  { a: '#35ffb0', b: '#ff4fd0', top: [.012, .01, .05], mid: [.105, .045, .24], low: [.42, .16, .42], haze: '#33195c' },
  { a: '#a58bff', b: '#4fb8ff', top: [.03, .005, .04], mid: [.17, .03, .2], low: [.62, .1, .24], haze: '#4a1440' },
  { a: '#2fd8ff', b: '#35ffb0', top: [.004, .02, .06], mid: [.02, .1, .24], low: [.05, .36, .46], haze: '#0f3a5c' },
  { a: '#ffe08a', b: '#ff8fd6', top: [.1, .08, .32], mid: [.36, .2, .5], low: [.98, .5, .38], haze: '#8a4a72' },
].map(l => ({ ...l, a: new THREE.Color(l.a), b: new THREE.Color(l.b), top: new THREE.Vector3(...l.top), mid: new THREE.Vector3(...l.mid), low: new THREE.Vector3(...l.low), haze: new THREE.Color(l.haze) }));
const TINT = { uA: { value: LOOK[0].a.clone() }, uB: { value: LOOK[0].b.clone() }, uTop: { value: LOOK[0].top.clone() }, uMid: { value: LOOK[0].mid.clone() }, uLow: { value: LOOK[0].low.clone() } };
const lerp = THREE.MathUtils.lerp, ease = (dt, k) => 1 - Math.exp(-dt * k);

function sky() {
  const m = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { t: { value: 0 }, b: { value: 0 }, ...TINT },
    vertexShader: 'varying vec3 d; void main(){ d=normalize(position); gl_Position=projectionMatrix*vec4(mat3(modelViewMatrix)*position,1.); gl_Position.z=gl_Position.w*.99999; }',
    fragmentShader: `varying vec3 d; uniform float t; uniform float b; uniform vec3 uA,uB,uTop,uMid,uLow;
    float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    void main(){ vec3 v=normalize(d); float y=v.y, a=atan(v.x,-v.z);
      vec3 c=mix(uMid,uTop,smoothstep(0.,.6,y)); c=mix(uLow,c,smoothstep(-.06,.2,y));
      // stars
      vec2 g=vec2(a*60.,y*70.); float s=h(floor(g)); c+=step(.985,s)*smoothstep(.45,.0,length(fract(g)-.5))*smoothstep(.12,.4,y)*(.6+.4*sin(t*2.+s*900.));
      // aurora curtains
      for(int i=0;i<3;i++){ float k=float(i); float w=.17+.09*k+.05*sin(a*2.2+k*2.+t*.13)+.035*n(vec2(a*5.+k*7.,t*.25)); float r=y-w; float cur=smoothstep(-.012,.01,r)*exp(-max(r,0.)*(9.-k*1.5)); float ray=.45+.55*n(vec2(a*34.+k*9.,t*.5)); vec3 col=mix(uA*.9,mix(uB,vec3(.4,.2,.95),.6),clamp(max(r,0.)*4.5+k*.16,0.,1.)); c+=col*cur*ray*(.5-.1*k)*(1.+b*.5); }
      // ringed planet
      vec2 p=vec2((a+.42)*1.05,y-.33)*mat2(.94,-.34,.34,.94); float R=length(p),disc=smoothstep(.092,.089,R); float shade=smoothstep(-.09,.08,dot(p,vec2(.7,.7))); vec3 pc=mix(vec3(.2,.06,.3),vec3(1.,.62,.5),shade)*(.85+.15*sin(p.y*120.+sin(p.x*30.)));
      c=mix(c,pc,disc); float e=length(p*vec2(1.,4.6)); float ring=smoothstep(.125,.135,e)*smoothstep(.2,.185,e)*(.55+.45*sin(e*260.)); c=mix(c,vec3(1.,.8,.75),ring*.6*(1.-disc*step(0.,p.y)));
      for(int j=0;j<2;j++){ float J=float(j),q=a*(46.-J*17.),i=floor(q),b1=h(vec2(i,J*7.+3.)),H=.004+(.05+J*.012)*b1*b1*b1*(.7+.3*sin(a*3.+J))+.012*step(.55,b1),top=smoothstep(H+.002,H-.002,y); vec3 far=mix(uLow,uMid,.12+.34*J)*(.86-.16*J); float win=step(.72,h(floor(vec2(q*9.,y*330.))+J))*step(.3,fract(q*9.))*step(.35,fract(y*330.)); c=mix(c,far+mix(uA,vec3(1.,.8,.6),.5)*win*.035*J,top); }
      c=mix(c,uMid*.75,smoothstep(-.03,-.3,y));   // dark ground beyond the road
      gl_FragColor=vec4(pow(c,vec3(1.75)),1.);
      #include <colorspace_fragment>
    }`,
  });
  const o = new THREE.Mesh(new THREE.SphereGeometry(300, 48, 24), m); o.frustumCulled = false; o.renderOrder = 5;   // last of the solid things, so hidden sky costs nothing
  return o;
}

/* ---------- road ---------- */
function road() {
  const c = Object.assign(document.createElement('canvas'), { width: 512, height: 1024 }), x = c.getContext('2d'), e = Object.assign(document.createElement('canvas'), { width: 512, height: 1024 }), y = e.getContext('2d');
  x.fillStyle = '#1b1935'; x.fillRect(0, 0, 512, 1024); y.fillStyle = '#000'; y.fillRect(0, 0, 512, 1024);
  for (let j = 0; j < 4; j++) for (let i = 0; i < 6; i++) { x.fillStyle = `rgba(${150 + i * 6},150,255,${.02 + Math.random() * .05})`; x.fillRect(i * 86 + 2, j * 256 + 2, 81, 252); }
  x.fillStyle = 'rgba(0,0,0,.5)'; for (let j = 0; j < 4; j++) x.fillRect(0, j * 256, 512, 3);
  const px = v => 256 + v / 11.2 * 512;
  for (const v of [-LANE / 2, LANE / 2]) for (let j = 0; j < 4; j++) { y.fillStyle = '#f00'; y.fillRect(px(v) - 3, j * 256 + 40, 6, 120); }
  for (const s of [-1, 1]) { y.fillStyle = '#0f0'; y.fillRect(px(s * 4.95) - 4, 0, 8, 1024); }
  y.globalAlpha = .4; y.strokeStyle = '#00f'; y.lineWidth = 9; for (const v of LANES) { y.beginPath(); y.moveTo(px(v) - 26, 560); y.lineTo(px(v), 530); y.lineTo(px(v) + 26, 560); y.stroke(); }
  const map = new THREE.CanvasTexture(c), emap = new THREE.CanvasTexture(e);
  map.colorSpace = THREE.SRGBColorSpace;   // the second map holds masks: red lanes, green edges, blue arrows
  for (const t of [map, emap]) { t.wrapT = THREE.RepeatWrapping; t.repeat.y = 280 / 32; t.anisotropy = 8; }
  const g = new THREE.PlaneGeometry(11.2, 280, 1, 90).rotateX(-Math.PI / 2).translate(0, 0, -116);
  const rm = bend(new THREE.MeshStandardMaterial({ map, emissiveMap: emap, emissive: '#ffffff', roughness: .38, metalness: .35 })), inner = rm.onBeforeCompile;
  rm.onBeforeCompile = (s, r) => { inner(s, r); s.uniforms.uA = TINT.uA; s.uniforms.uB = TINT.uB; s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform vec3 uA,uB;').replace('#include <emissivemap_fragment>', 'vec3 k=texture2D(emissiveMap,vEmissiveMapUv).rgb; totalEmissiveRadiance=(uA*k.r+mix(uB,vec3(.2,.1,1.),.45)*k.g+uA*k.b*.55)*1.5;'); };
  const o = new THREE.Mesh(g, rm); o.receiveShadow = true; o.frustumCulled = false;
  const G = new THREE.Group(), rails = []; G.add(o);
  for (const s of [-1, 1]) {
    const wall = new THREE.Mesh(new THREE.BoxGeometry(.5, .7, 280, 1, 1, 90).translate(s * 5.85, .1, -116), bend(new THREE.MeshStandardMaterial({ color: '#2a2650', roughness: .5 }))), rail = new THREE.Mesh(new THREE.BoxGeometry(.14, .14, 280, 1, 1, 90).translate(s * 5.8, .52, -116), bend(glow(s < 0 ? '#35ffb0' : '#ff4fd0', 1.3)));
    wall.frustumCulled = rail.frustumCulled = false; G.add(wall, rail); rails.push(rail.material.color);
  }
  return { o: G, update(d) { rails[0].copy(TINT.uA.value).multiplyScalar(1.3); rails[1].copy(TINT.uB.value).multiplyScalar(1.3); map.offset.y = emap.offset.y = (d / 32) % 1; } };
}

/* ---------- things that span the road ---------- */
function makeSpans(scene) {
  const beam = (w, h, d, x, y, z = 0, tilt = 0) => box(w, h, d, x, y, z, 0, 0, tilt), plate = (pts, d, x, y) => slab(pts, d, .06).translate(x, y, 0), both = f => [...f(-1), ...f(1)];
  const arc = (r, t) => new THREE.TorusGeometry(r, t, 6, 40, Math.PI);
  const kinds = [null,
    // Violet Works: a gantry with braces and hanging lamps
    { solid: fuse([...both(s => [plate([[-.6, -8], [.6, -8], [.42, 9.6], [-.42, 9.6]], 1.1, s * 8, 0), beam(.35, 3.6, .5, s * 6.9, 8.4, 0, s * .8), beam(1.5, .5, 1.3, s * 8, 3.2), beam(.8, .5, .8, s * 3.4, 9)]), plate([[-8.8, -.4], [8.8, -.4], [8.2, .4], [-8.2, .4]], 1, 0, 9.8), beam(15.4, .18, .3, 0, 10.9), ...[-6, -3, 0, 3, 6].map(x => beam(.14, 1, .2, x, 10.5))]), lit: fuse([beam(12.6, .1, .16, 0, 9.36, .5), ...both(s => [beam(.1, 8, .16, s * 7.5, 4.6, .56), beam(.6, .1, .6, s * 3.4, 8.7)])]) },
    // Low Tide: ribbed hoops
    { solid: fuse([arc(9.2, .3), arc(10, .14), ...Array.from({ length: 11 }, (_, i) => box(.28, 1.05, .9, 0, 9.6, 0).rotateZ((i - 5) * Math.PI / 11))]), lit: fuse([arc(8.8, .07), ...Array.from({ length: 10 }, (_, i) => box(.8, .07, .5, 0, 8.86, 0).rotateZ((i - 4.5) * Math.PI / 11))]) },
    // Sky Bridge: pylons with cables
    { solid: fuse([...both(s => [plate([[-.75, -26], [.75, -26], [.5, 25], [-.5, 25]], 1.2, s * 8.2, 0), beam(.1, 27, .1, s * 11.8, 14, .3, s * .32), beam(.1, 24, .1, s * 10.6, 12, -.3, s * .24), beam(1.6, 1.2, 1.8, s * 8.2, 1)]), plate([[-8.2, -.5], [8.2, -.5], [7.6, .5], [-7.6, .5]], 1, 0, 15), plate([[-8, -.35], [8, -.35], [7.5, .35], [-7.5, .35]], .9, 0, 22), ...both(s => [beam(.3, 8, .4, s * 4, 18.5, 0, s * .85)])]), lit: fuse([beam(14, .1, .16, 0, 14.4, .52), ...both(s => [beam(.34, .34, .34, s * 8.2, 25.4), beam(.1, 12, .14, s * 7.5, 8, .62)])]) },
  ], solid = bend(new THREE.MeshStandardMaterial({ color: '#2a2650', roughness: .55, metalness: .3 })), lit = bend(glow('#ffffff', 1)), M = new THREE.Matrix4();
  const made = kinds.map(k => k && [k.solid, k.lit].map((g, i) => { const o = new THREE.InstancedMesh(g, i ? lit : solid, 6); o.count = 0; o.frustumCulled = false; scene.add(o); return o; }));

  const sign = (w, h, size) => {        // a glowing banner with text
    const c = Object.assign(document.createElement('canvas'), { width: 1024, height: 160 }), x = c.getContext('2d'), t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; let last;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), bend(new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false, toneMapped: false }))); m.frustumCulled = false;
    return { m, set(text, col) { if (text + col === last) return; last = text + col; x.clearRect(0, 0, 1024, 160); x.fillStyle = 'rgba(12,8,34,.82)'; x.fillRect(0, 0, 1024, 160); x.fillStyle = col; x.fillRect(0, 150, 1024, 10); x.font = `italic 800 ${size}px Oxanium, "Segoe UI", sans-serif`; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(text, 512, 80); t.needsUpdate = true; }, redraw() { last = ''; } };
  };
  const gate = new THREE.Group(), name = sign(12, 1.9, 104), gm = bend(glow('#ffffff', 1.2)); name.m.position.y = 7.2; gate.add(name.m); for (const s of [-1, 1]) { const p = new THREE.Mesh(new THREE.BoxGeometry(.5, 8.6, .5).translate(s * 6.3, 4, 0), gm); p.frustumCulled = false; gate.add(p); } scene.add(gate);
  const mark = new THREE.Group(), flag = sign(5.4, .85, 96), line = new THREE.Mesh(new THREE.PlaneGeometry(10, .5).rotateX(-Math.PI / 2).translate(0, .06, 0), bend(new THREE.MeshBasicMaterial({ color: '#ffffff', transparent: true, opacity: .8, depthWrite: false }))); flag.m.position.set(0, 5.2, 0); mark.add(flag.m, line); line.frustumCulled = false; scene.add(mark);
  let best = 0;
  return {
    set best(m) { best = m; }, redraw() { name.redraw(); flag.redraw(); },
    update(d, playing, stage) {
      lit.color.copy(TINT.uA.value).multiplyScalar(1.25); const n = [0, 0, 0, 0];
      for (let i = Math.ceil((d - 12) / STEP), z; !stage && (z = i * STEP) < d + 230; i++) { const k = zoneAt(z) % 4, edge = z % ZONE; if (!k || z < 0 || edge < 30 || edge > ZONE - 30) continue; M.makeTranslation(0, 0, d - z); for (const o of made[k]) o.setMatrixAt(n[k], M); n[k]++; }
      made.forEach((m, k) => m?.forEach(o => { o.count = n[k]; o.instanceMatrix.needsUpdate = true; }));
      const next = Math.max(1, zoneAt(d - 8) + 1), at = next * ZONE; gate.visible = !stage && at < d + VIEW; if (gate.visible) { gate.position.z = d - at; name.set(ZONES[next % 4].name, '#' + LOOK[next % 4].a.getHexString()); gm.color.copy(LOOK[next % 4].a).multiplyScalar(1.3); }
      mark.visible = playing && best > 300 && best > d - 8 && best < d + VIEW; if (mark.visible) { mark.position.z = d - best; flag.set('Your best', '#ffffff'); }
    },
  };
}

/* ---------- world ---------- */
export function createWorld(renderer) {
  const scene = new THREE.Scene(); scene.background = new THREE.Color(NIGHT); scene.fog = new THREE.Fog(LOOK[0].haze.clone(), 60, VIEW + 20);
  const camera = new THREE.PerspectiveCamera(64, 1, .1, 420), S = sky(), C = createCity(TINT), R = road(); scene.add(S, C.root, R.o);
  // reflections come from a tiny room of coloured light panels
  const pm = new THREE.PMREMGenerator(renderer), er = new THREE.Scene(); er.background = new THREE.Color('#1a1040');
  for (const [x, y, z, w, h, c, k] of [[0, 9, -2, 9, 5, '#bfffe6', 4], [-9, 2, 0, 3, 7, '#35ffb0', 3], [9, 2, 0, 3, 7, '#ff4fd0', 3], [0, 3, 9, 8, 3, '#ffffff', 2.2]]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: 2 })); p.position.set(x, y, z); p.lookAt(0, 0, 0); er.add(p); }
  scene.environment = pm.fromScene(er, .03).texture; scene.environmentIntensity = .75;
  // the ships get a studio of their own: big soft white lights, so paint keeps its colour and gloss shows
  const st = new THREE.Scene(); st.background = new THREE.Color('#2a2348');
  for (const [x, y, z, w, h, c, k] of [[0, 9, 0, 7, 12, '#ffffff', 4.2], [-9, 3, -2, 5, 3, '#c9ffec', 3], [9, 3, -2, 5, 3, '#ffd0f0', 2.6], [0, 4, 10, 9, 2.4, '#ffffff', 3], [0, 3, -10, 9, 2, '#cfd6ff', 2.4], [0, -8, 0, 9, 9, '#35ffb0', .35]]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: 2 })); p.position.set(x, y, z); p.lookAt(0, 0, 0); st.add(p); }
  const studio = pm.fromScene(st, .02).texture;
  const sun = new THREE.DirectionalLight('#d9ccff', 2.1); sun.position.set(-7, 15, 8); sun.target.position.set(0, 0, -6); sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -9, right: 9, top: 14, bottom: -34, near: 1, far: 60 }); sun.shadow.bias = -.001; sun.shadow.normalBias = .04;
  scene.add(sun, sun.target, new THREE.HemisphereLight('#8f86ff', '#40204f', .9));

  const ships = {}; let ship; const setShip = k => { if (ship) scene.remove(ship.root); ship = ships[k] ??= createShip(k, studio); tidy(); ship.cell.panel.redraw(); scene.add(ship.root); }; setShip('comet');

  /* things that span the road: scenery for three of the districts, a gate at each border, a line at the player's best */
  const P = makeSpans(scene);
  const pads = new THREE.Mesh(new THREE.PlaneGeometry(4.4, 5.6).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color(HUE.cruise) } }, vertexShader: 'varying vec2 u; void main(){ u=uv*2.-1.; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: 'varying vec2 u; uniform vec3 c; void main(){ gl_FragColor=vec4(c,.55*pow(max(0.,1.-length(u)),1.6)); }' })); scene.add(pads);

  /* pools */
  const make = createObstacles(), pool = { low: [], tall: [], drone: [], glass: [], capsule: [], pulse: [], freight: [], pad: [] }, live = new Map();
  const take = k => { const o = pool[k].pop() ?? make[k](); o.traverse(c => { c.frustumCulled = false; }); o.visible = true; scene.add(o); return o; };
  const give = (k, o) => { o.visible = false; scene.remove(o); pool[k].push(o); };
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), V = new THREE.Vector3(), Z = new THREE.Vector3(), E = new THREE.Euler();
  const batch = (geo, mat, n) => { const m = new THREE.InstancedMesh(geo, mat, n); m.count = 0; m.frustumCulled = false; scene.add(m); return m; };
  const sparks = batch(new THREE.OctahedronGeometry(.36), bend(glow('#ffffff', 1)), 160), LIME = new THREE.Color('#b8ff5a').multiplyScalar(1.35), GOLD = new THREE.Color('#ffc23d').multiplyScalar(1.6); sparks.setColorAt(0, LIME);
  const streaks = batch(new THREE.BoxGeometry(.05, .05, 7), new THREE.MeshBasicMaterial({ color: '#c8f7ff', transparent: true, opacity: .55, blending: THREE.AdditiveBlending, depthWrite: false }), 46), lines = Array.from({ length: 46 }, () => ({ x: 0, y: 0, z: -200 }));
  const bits = batch(new THREE.TetrahedronGeometry(.3), new THREE.MeshBasicMaterial({ toneMapped: false }), 90), shards = [];
  const W = new THREE.Color(), burst = (n, x, y, z, color, spread, push) => { for (let i = 0; i < n; i++) { if (shards.length >= 90) shards.shift(); shards.push({ x: x + (Math.random() - .5) * spread, y: y + (Math.random() - .5) * Math.min(spread, 4), z, vx: (Math.random() - .5) * 16, vy: 2 + Math.random() * 9, vz: push + Math.random() * 14, r: Math.random() * 6, s: .4 + Math.random(), life: 1, color }); } };

  const rings = Array.from({ length: 4 }, () => { const o = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, depthTest: false, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color() }, k: { value: 1 } }, vertexShader: 'varying vec2 u; void main(){ u=uv*2.-1.; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: 'varying vec2 u; uniform vec3 c; uniform float k; void main(){ float r=length(u); gl_FragColor=vec4(c*(smoothstep(.09,0.,abs(r-.88))+.2*smoothstep(.85,0.,r)*(1.-k))*(1.-k)*(1.-k)*1.5,1.); }' })); o.visible = false; scene.add(o); return o; }); let nr = 0;
  const boom = (x, y, z, color, size) => { const o = rings[nr = (nr + 1) % 4]; o.position.set(x, y, z); o.material.uniforms.c.value.set(color); o.material.uniforms.k.value = 0; o.userData.size = size; o.visible = true; };
  let short = false, shake = 0, flash = 0, fov = 64, roll = 0, pull = 0, stage = 0, clock = 0, calm = false;
  const look = new THREE.Vector3(), eye = new THREE.Vector3(0, 6, 12);

  /* a separate little stage for looking at the cell up close */
  const showcase = createCell(); showcase.root.visible = false; scene.add(showcase.root);
  const view = { yaw: -.55, pitch: .3, eject: 0, ejectTo: 0, mode: 'cruise' };

  let zone = 0; const paint = k => { const L = LOOK[zone % 4], u = TINT; u.uA.value.lerp(L.a, k); u.uB.value.lerp(L.b, k); u.uTop.value.lerp(L.top, k); u.uMid.value.lerp(L.mid, k); u.uLow.value.lerp(L.low, k); scene.fog.color.lerp(L.haze, k); };
  function react(e) {
    if (e.type === 'crash') { shake = 1; const g = e.kind === 'glass', x = g ? 0 : e.x; burst(16, x, 1.4, 0, g ? HUE.boost : '#ff7a2e', g ? 9 : 2, -4); burst(e.kind === 'freight' ? 40 : 14, x, 1.6, e.kind === 'freight' ? -8 : 0, g ? '#ffd0e2' : '#5a5278', g ? 9 : 2.5, -4); boom(x, 1.5, .5, '#ff7a4c', 3.8); }
    if (e.type === 'smash') { shake = .45; flash = 1; burst(60, 0, 2.2, -2, '#ff9cc0', 9, 2); boom(ship.root.position.x, 1.6, -1.5, HUE.boost, 6.5); }
    if (e.type === 'blocked') { shake = .4; burst(26, e.x, 1.4, 0, HUE.shield, 3, -2); boom(e.x, 1.5, .5, HUE.shield, 4); }
    if (e.type === 'capsule') burst(18, ship.root.position.x, 1, 0, HUE[e.power], 2, -6);
    if (e.type === 'boost') flash = .6;
    if (e.type === 'close') burst(9, (e.x + ship.root.position.x) / 2, 1.3, -.5, '#fff3c4', 1, 6);
    if (e.type === 'pad') { flash = .35; burst(14, ship.root.position.x, .4, 0, '#c6ff3d', 2, 2); }
    if (e.type === 'saved') { flash = 1; burst(30, ship.root.position.x, 1.4, 0, HUE.cruise, 3, -3); }
  }

  function update(run, dt, playing) {
    clock += dt; const t = clock, boost = run.boost && !run.over;
    S.material.uniforms.t.value = t; S.material.uniforms.b.value = lerp(S.material.uniforms.b.value, boost ? 1 : 0, ease(dt, 4));
    BEND.value.set(calm ? 0 : Math.sin(run.dist * .0023) * .00085 + Math.sin(run.dist * .0061) * .0004, .00075);
    zone = zoneAt(run.dist); paint(ease(dt, 1.6)); R.update(run.dist); C.update(run.dist, t, dt, scene.fog, stage); make.tick(t); P.update(run.dist, playing, stage);

    // ship
    const s = ship.root, lean = LANES[run.lane] - run.x;
    s.position.set(run.x, .95 + run.y + Math.sin(t * 2.6) * .06 - (run.over ? Math.min(pull += dt, 1) * .5 : (pull = 0)), 0);
    roll = lerp(roll, -lean * .22, ease(dt, 14)); s.rotation.set(run.y ? -run.vy * .018 : 0, -lean * .07, roll);
    s.visible = calm || !(run.safe > 0 && playing && !run.over && Math.sin(t * 17) > .5);      // under three blinks a second
    ship.set(run.full * 100, boost ? 'boost' : 'cruise', t, run.coast > 0 || run.over); ship.shield.visible = run.power === 'shield'; ship.shield.rotation.y = t;
    pads.position.set(run.x, .04, .1); pads.material.uniforms.c.value.set(HUE[boost ? 'boost' : 'cruise']); pads.scale.setScalar(1 / (1 + run.y * .3));

    // items
    const seen = new Set(); let n = 0;
    for (const it of run.items) {
      const z = run.dist - it.at; if (it.gone) continue;
      if (it.kind === 'spark') { if (n < 160) { const big = it.rich ? 1.3 : .8; E.set(0, t * 3 + it.at, 0); M.compose(V.set(it.x, 1.05 + it.y + Math.sin(t * 4 + it.at) * .1, z), Q.setFromEuler(E), Z.set(big, big * 1.5, big)); sparks.setColorAt(n, it.rich ? GOLD : LIME); sparks.setMatrixAt(n++, M); } continue; }
      seen.add(it); let o = live.get(it);
      if (!o) { o = { kind: it.kind, o: take(it.kind) }; live.set(it, o); o.o.userData.dress?.(it); }
      o.o.position.set(it.x, 0, z); o.o.userData.tick?.(it, run, t);
    }
    // keyed by the item itself: ids start again with every race
    for (const [it, o] of live) if (!seen.has(it)) { give(o.kind, o.o); live.delete(it); }
    sparks.count = n; sparks.instanceMatrix.needsUpdate = true; if (sparks.instanceColor) sparks.instanceColor.needsUpdate = true;

    for (const o of rings) if (o.visible) { const u = o.material.uniforms.k; u.value += dt * 2.4; o.scale.setScalar((.3 + .7 * Math.sqrt(Math.min(1, u.value))) * o.userData.size); o.quaternion.copy(camera.quaternion); if (u.value >= 1) o.visible = false; }

    // speed lines and debris
    const fast = boost && !calm; streaks.count = fast ? lines.length : 0;
    if (fast) { lines.forEach((l, i) => { l.z += (run.speed * 1.7) * dt; if (l.z > 8) { const a = Math.random() * Math.PI, r = 5 + Math.random() * 7; l.x = Math.cos(a) * r; l.y = .6 + Math.sin(a) * r; l.z = -60 - Math.random() * 90; } streaks.setMatrixAt(i, M.makeTranslation(l.x, l.y, l.z)); }); streaks.instanceMatrix.needsUpdate = true; }
    for (let i = shards.length - 1; i >= 0; i--) { const p = shards[i]; p.life -= dt * 1.3; if (p.life <= 0) { shards.splice(i, 1); continue; } p.vy -= 20 * dt; p.x += p.vx * dt; p.y = Math.max(.1, p.y + p.vy * dt); p.z += p.vz * dt; p.r += dt * 9; }
    shards.forEach((p, i) => { E.set(p.r, p.r * .7, 0); bits.setMatrixAt(i, M.compose(V.set(p.x, p.y, p.z), Q.setFromEuler(E), Z.setScalar(p.s * p.life))); bits.setColorAt(i, W.set(p.color)); }); bits.count = shards.length; bits.instanceMatrix.needsUpdate = true; if (bits.instanceColor) bits.instanceColor.needsUpdate = true;

    // on show, a brighter light follows the camera and mist holds the city back
    const show = stage && !showcase.root.visible; if (show) V.copy(eye).setY(0).normalize().multiplyScalar(9).applyAxisAngle(camera.up, .8).setY(12); else V.set(-7, 15, 8);
    const kl = ease(dt, 3); sun.position.lerp(V, kl); sun.intensity = lerp(sun.intensity, show ? 3.1 : 2.1, kl); scene.fog.near = lerp(scene.fog.near, show ? 16 : 60, kl); scene.fog.far = lerp(scene.fog.far, show ? 120 : VIEW + 20, kl);

    // camera
    const a = camera.aspect, tallScreen = a < .8, want = (tallScreen ? 72 : 58) + (boost && !calm ? 13 : 0); fov = lerp(fov, want, ease(dt, 4));
    if (showcase.root.visible) {
      showcase.root.position.set(0, 3.4, -4); view.eject = lerp(view.eject, view.ejectTo, ease(dt, 7)); showcase.set(100, view.mode); showcase.animate(t, view.eject);
      const r = tallScreen ? 9.4 : 8; eye.set(Math.sin(view.yaw) * Math.cos(view.pitch) * r, 3.6 + view.eject * .5 + Math.sin(view.pitch) * r, -4 + Math.cos(view.yaw) * Math.cos(view.pitch) * r); camera.position.copy(eye); camera.up.set(0, 1, 0); camera.lookAt(0, 3.4 + view.eject * .55 - (tallScreen ? .3 : .25), -4); camera.fov = 44; s.visible = pads.visible = false;
    } else {
      pads.visible = true;
      if (stage === 'garage') {   // turntable; the ship sits clear of the panel
        const w = t * .45, r = tallScreen ? 14.5 : short ? 15 : 12; V.set(Math.sin(w) * r, 4.4, Math.cos(w) * r - 1.1); Z.set(0, tallScreen ? -1.9 - Math.max(0, a - .47) * 7 : .6, -1.1); if (a > 1) Z.add(V.clone().setY(0).normalize().cross(camera.up).multiplyScalar(short ? -5.4 : 2.9));
      } else if (stage) { // menu: a slow three-quarter pass around the ship
        const w = Math.sin(t * .22) * .35 + .62, r = tallScreen ? 10.6 : 10.5; V.set(Math.sin(w) * r, 3.7, Math.cos(w) * r); Z.set(0, tallScreen ? 1.2 : 1.7, -.6); if (a > 1) Z.add(eye.clone().setY(0).normalize().cross(camera.up).multiplyScalar(Math.min(3.2, a * 1.7)));
      } else { V.set(run.x * (tallScreen ? .86 : .62), (tallScreen ? 6.3 : 5) + run.y * .35, tallScreen ? 10 : 8.8); Z.set(run.x * (tallScreen ? .74 : .5), 1.15 + run.y * .3, -9); }
      const k = ease(dt, stage === 'garage' ? 7 : stage ? 3 : 9); eye.lerp(V, k); look.lerp(Z, k); shake = Math.max(0, shake - dt * 2.6); const j = calm ? 0 : shake * shake * .5;
      camera.position.set(eye.x + (Math.random() - .5) * j, eye.y + (Math.random() - .5) * j, eye.z); camera.up.set(calm ? 0 : -lean * .012, 1, 0); camera.lookAt(look); camera.fov = fov;
    }
    camera.updateProjectionMatrix(); flash = Math.max(0, flash - dt * 2.4);
  }
  return {
    scene, camera, update, react, view, setShip, get ship() { return ship; }, set best(m) { P.best = m; }, set shadows(v) { sun.castShadow = v; }, get flash() { return flash; },
    set calm(v) { calm = v; }, set stage(v) { stage = v; }, inspect(on) { showcase.root.visible = on; view.ejectTo = view.eject = 0; if (!on) ship.root.visible = true; },
    snap() { eye.set(0, camera.aspect < .8 ? 5.6 : 4.5, 10); look.set(0, 1.15, -9); shake = flash = 0; shards.length = 0; if (!stage) { scene.fog.near = 60; scene.fog.far = VIEW + 20; sun.position.set(-7, 15, 8); sun.intensity = 2.1; } zone = 0; paint(1); }, refreshText() { ship.cell.panel.redraw(); showcase.panel.redraw(); P.redraw(); },
    resize(w, h) { short = h <= 520; camera.aspect = w / h; camera.updateProjectionMatrix(); }, pool, warm() { for (const k in pool) { const o = take(k); o.position.set(0, 0, -30); renderer.compile(scene, camera); give(k, o); } tidy(); },
  };
}
