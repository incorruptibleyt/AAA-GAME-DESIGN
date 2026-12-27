// Everything you see: sky, city, track, obstacles, effects and the camera. Reads a Run, never changes it.
import * as THREE from 'three';
import { LANES, LANE, VIEW, POWERS } from './rules.js';
import { createShip, createCell, createCapsule, glow, glassMat, HUE, BEND } from './cell.js';

const NIGHT = '#140a33', HAZE = '#33195c';
const lerp = THREE.MathUtils.lerp, ease = (dt, k) => 1 - Math.exp(-dt * k);

// Curve the world away over the horizon. Applied to every material so that nothing floats free of the road.
function bend(m) {
  const before = m.onBeforeCompile;
  m.onBeforeCompile = (s, r) => {
    before?.call(m, s, r); s.uniforms.uBend = BEND;
    s.vertexShader = 'uniform vec2 uBend;\n' + s.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n{ float q=mvPosition.z*mvPosition.z; mvPosition.y-=q*uBend.y; mvPosition.x+=q*uBend.x; gl_Position=projectionMatrix*mvPosition; }');
  };
  return m;
}

function sky() {
  const m = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false, uniforms: { t: { value: 0 }, b: { value: 0 } },
    vertexShader: 'varying vec3 d; void main(){ d=normalize(position); gl_Position=projectionMatrix*vec4(mat3(modelViewMatrix)*position,1.); gl_Position.z=gl_Position.w*.99999; }',
    fragmentShader: `varying vec3 d; uniform float t; uniform float b;
    float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); }
    float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    void main(){ vec3 v=normalize(d); float y=v.y, a=atan(v.x,-v.z);
      vec3 c=mix(vec3(.105,.045,.24),vec3(.012,.01,.05),smoothstep(0.,.6,y)); c=mix(vec3(.42,.16,.42),c,smoothstep(-.06,.2,y));
      // stars
      vec2 g=vec2(a*60.,y*70.); float s=h(floor(g)); c+=step(.985,s)*smoothstep(.45,.0,length(fract(g)-.5))*smoothstep(.12,.4,y)*(.6+.4*sin(t*2.+s*900.));
      // aurora curtains
      for(int i=0;i<3;i++){ float k=float(i); float w=.17+.09*k+.05*sin(a*2.2+k*2.+t*.13)+.035*n(vec2(a*5.+k*7.,t*.25)); float r=y-w; float cur=smoothstep(-.012,.01,r)*exp(-max(r,0.)*(9.-k*1.5)); float ray=.45+.55*n(vec2(a*34.+k*9.,t*.5)); vec3 col=mix(vec3(.08,.95,.55),vec3(.55,.2,.95),clamp(max(r,0.)*4.5+k*.16,0.,1.)); c+=col*cur*ray*(.5-.1*k)*(1.+b*.5); }
      // ringed planet
      vec2 p=vec2((a+.42)*1.05,y-.33)*mat2(.94,-.34,.34,.94); float R=length(p),disc=smoothstep(.092,.089,R); float shade=smoothstep(-.09,.08,dot(p,vec2(.7,.7))); vec3 pc=mix(vec3(.2,.06,.3),vec3(1.,.62,.5),shade)*(.85+.15*sin(p.y*120.+sin(p.x*30.)));
      c=mix(c,pc,disc); float e=length(p*vec2(1.,4.6)); float ring=smoothstep(.125,.135,e)*smoothstep(.2,.185,e)*(.55+.45*sin(e*260.)); c=mix(c,vec3(1.,.8,.75),ring*.6*(1.-disc*step(0.,p.y)));
      c=mix(c,vec3(.075,.04,.2),smoothstep(-.03,-.3,y));   // dark ground beyond the road
      gl_FragColor=vec4(pow(c,vec3(1.75)),1.);
      #include <colorspace_fragment>
    }`,
  });
  const o = new THREE.Mesh(new THREE.SphereGeometry(300, 48, 24), m); o.frustumCulled = false; o.renderOrder = -10;
  return o;
}

/* ---------- city: instanced towers with lit windows drawn in the shader ---------- */
function city() {
  const N = 150, m = bend(new THREE.MeshStandardMaterial({ color: '#171433', roughness: .75 }));
  const inner = m.onBeforeCompile;
  m.onBeforeCompile = (s, r) => {
    inner(s, r);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 aLook; flat varying vec4 vLook; varying vec3 vP; flat varying vec3 vN;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvLook=aLook; vN=normal; vP=position*vec3(length(instanceMatrix[0].xyz),length(instanceMatrix[1].xyz),length(instanceMatrix[2].xyz));');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nflat varying vec4 vLook; varying vec3 vP; flat varying vec3 vN; float hh(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5); }')
      .replace('#include <emissivemap_fragment>', `
      if(abs(vN.y)<.5){ vec2 u=vec2(abs(vN.x)>.5?vP.z:vP.x,vP.y); vec2 cell=vec2(1.5,1.15),i=floor(u/cell),f=fract(u/cell);
        float lit=step(vLook.w,hh(i+vLook.x*97.)),w=step(.18,f.x)*step(f.x,.82)*step(.25,f.y)*step(f.y,.75);
        totalEmissiveRadiance+=mix(vec3(1.,.66,.36),vLook.y>.5?vec3(.35,.95,.85):vec3(.95,.45,.85),step(.62,hh(i.yx+vLook.x*31.)))*lit*w*.85;
        float edge=smoothstep(.5,.0,vLook.z-vP.y); vec3 nc=vLook.y>.5?vec3(.1,1.,.62):vec3(1.,.2,.62); totalEmissiveRadiance+=nc*edge*2.2; }`);
  };
  const g = new THREE.BoxGeometry(1, 1, 1).translate(0, .5, 0), look = new Float32Array(N * 4), o = new THREE.InstancedMesh(g, m, N), towers = [];
  for (let i = 0; i < N; i++) {
    const side = i % 2 ? 1 : -1, row = (i >> 1) % 3, h = 7 + Math.random() * 13 + row * 11, w = 5 + Math.random() * 6;
    towers.push({ x: side * (15 + row * 13 + Math.random() * 6 + w / 2), z: ((i >> 1) / (N / 2)) * 300, w, h, d: 5 + Math.random() * 8 });
    look.set([Math.random(), Math.random() > .5 ? 1 : 0, h, .5 + Math.random() * .35], i * 4);
  }
  // the shader measures height in world units after scaling
  g.setAttribute('aLook', new THREE.InstancedBufferAttribute(look, 4)); o.frustumCulled = false;
  const M = new THREE.Matrix4();
  return { o, update(d) { towers.forEach((t, i) => { const z = (((t.z - d) % 300) + 300) % 300; M.makeScale(t.w, t.h, t.d).setPosition(t.x, -7, 26 - z); o.setMatrixAt(i, M); }); o.instanceMatrix.needsUpdate = true; } };
}

/* ---------- road ---------- */
function road() {
  const c = Object.assign(document.createElement('canvas'), { width: 512, height: 1024 }), x = c.getContext('2d'), e = Object.assign(document.createElement('canvas'), { width: 512, height: 1024 }), y = e.getContext('2d');
  x.fillStyle = '#1b1935'; x.fillRect(0, 0, 512, 1024); y.fillStyle = '#000'; y.fillRect(0, 0, 512, 1024);
  for (let j = 0; j < 4; j++) for (let i = 0; i < 6; i++) { x.fillStyle = `rgba(${150 + i * 6},150,255,${.02 + Math.random() * .05})`; x.fillRect(i * 86 + 2, j * 256 + 2, 81, 252); }
  x.fillStyle = 'rgba(0,0,0,.5)'; for (let j = 0; j < 4; j++) x.fillRect(0, j * 256, 512, 3);
  const px = v => 256 + v / 11.2 * 512;
  for (const v of [-LANE / 2, LANE / 2]) for (let j = 0; j < 4; j++) { y.fillStyle = '#35ffb0'; y.fillRect(px(v) - 3, j * 256 + 40, 6, 120); }
  for (const s of [-1, 1]) { y.fillStyle = '#7a4dff'; y.fillRect(px(s * 4.95) - 4, 0, 8, 1024); }
  y.globalAlpha = .28; y.strokeStyle = '#8f7bff'; y.lineWidth = 9; for (const v of LANES) { y.beginPath(); y.moveTo(px(v) - 26, 560); y.lineTo(px(v), 530); y.lineTo(px(v) + 26, 560); y.stroke(); }
  const map = new THREE.CanvasTexture(c), emap = new THREE.CanvasTexture(e);
  for (const t of [map, emap]) { t.colorSpace = THREE.SRGBColorSpace; t.wrapT = THREE.RepeatWrapping; t.repeat.y = 280 / 32; t.anisotropy = 8; }
  const g = new THREE.PlaneGeometry(11.2, 280, 1, 90).rotateX(-Math.PI / 2).translate(0, 0, -116);
  const o = new THREE.Mesh(g, bend(new THREE.MeshStandardMaterial({ map, emissiveMap: emap, emissive: '#ffffff', emissiveIntensity: 1.5, roughness: .38, metalness: .35 }))); o.receiveShadow = true; o.frustumCulled = false;
  const G = new THREE.Group(); G.add(o);
  for (const s of [-1, 1]) {
    const wall = new THREE.Mesh(new THREE.BoxGeometry(.5, .7, 280, 1, 1, 90).translate(s * 5.85, .1, -116), bend(new THREE.MeshStandardMaterial({ color: '#2a2650', roughness: .5 }))), rail = new THREE.Mesh(new THREE.BoxGeometry(.14, .14, 280, 1, 1, 90).translate(s * 5.8, .52, -116), bend(glow(s < 0 ? '#35ffb0' : '#ff4fd0', 1.3)));
    wall.frustumCulled = rail.frustumCulled = false; G.add(wall, rail);
  }
  return { o: G, update(d) { map.offset.y = emap.offset.y = (d / 32) % 1; } };
}

/* ---------- obstacle and pick-up models ---------- */
function stripes(a, b) {
  const c = Object.assign(document.createElement('canvas'), { width: 256, height: 64 }), x = c.getContext('2d'); x.fillStyle = a; x.fillRect(0, 0, 256, 64); x.fillStyle = b;
  for (let i = -1; i < 5; i++) { x.beginPath(); x.moveTo(i * 64, 64); x.lineTo(i * 64 + 32, 64); x.lineTo(i * 64 + 64, 0); x.lineTo(i * 64 + 32, 0); x.fill(); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}
function makers() {
  const S = o => bend(new THREE.MeshStandardMaterial({ roughness: .45, metalness: .25, ...o })), body = S({ color: '#39324f' }), warn = S({ map: stripes('#ff7a3c', '#271a2e'), emissive: '#ff7a3c', emissiveIntensity: .18 }), hot = bend(glow('#ff5a3c', 1.5)), pale = S({ color: '#dcd8ea' });
  const add = (g, geo, m, x = 0, y = 0, z = 0) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.castShadow = true; g.add(o); return o; }, B = (w, h, d) => new THREE.BoxGeometry(w, h, d);
  return {
    low() { const g = new THREE.Group(); add(g, B(2.75, .62, .5), warn, 0, .62, 0); add(g, B(2.75, .08, .54), hot, 0, .98, 0); for (const s of [-1, 1]) add(g, B(.34, 1.15, .8), body, s * 1.25, .5, 0); return g; },
    tall() {
      const g = new THREE.Group(); add(g, new THREE.CylinderGeometry(1.25, 1.45, .5, 8), body, 0, .25, 0); add(g, new THREE.CylinderGeometry(.82, 1.12, 3.2, 8), body, 0, 2, 0); add(g, new THREE.CylinderGeometry(1.02, 1.02, .5, 8, 1, false), warn, 0, 1.75, 0);
      for (const y of [1.3, 2.25, 3.65]) add(g, new THREE.CylinderGeometry(1, 1, .09, 8), hot, 0, y, 0); add(g, new THREE.ConeGeometry(.55, .9, 8), pale, 0, 4.1, 0); return g;
    },
    drone() {
      const g = new THREE.Group(), b = add(g, new THREE.SphereGeometry(.85, 20, 14), pale, 0, 1.5, 0); b.scale.y = .72; add(g, new THREE.TorusGeometry(1.02, .13, 8, 28).rotateX(Math.PI / 2), body, 0, 1.5, 0); add(g, new THREE.SphereGeometry(.33, 14, 10), hot, 0, 1.45, .68);
      for (const s of [-1, 1]) { add(g, B(.9, .1, .3), body, s * 1.2, 1.6, 0); add(g, new THREE.TorusGeometry(.4, .07, 6, 20).rotateX(Math.PI / 2), hot, s * 1.5, 1.72, 0); }
      const beam = new THREE.Mesh(new THREE.ConeGeometry(1.1, 1.5, 16, 1, true), bend(new THREE.MeshBasicMaterial({ color: '#ff5a3c', transparent: true, opacity: .2, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }))); beam.position.y = .75; g.add(beam); return g;
    },
    glass() {
      const g = new THREE.Group(); for (const s of [-1, 1]) { add(g, B(.55, 5, .8), body, s * 5.25, 2.4, 0); add(g, B(.12, 4.6, .86), bend(glow(HUE.boost, 1.4)), s * 5.05, 2.4, 0); } add(g, B(11, .5, .8), body, 0, 4.9, 0);
      const c = Object.assign(document.createElement('canvas'), { width: 1024, height: 448 }), x = c.getContext('2d');
      x.fillStyle = 'rgba(255,61,127,.3)'; x.fillRect(0, 0, 1024, 448); x.strokeStyle = 'rgba(255,200,225,.75)'; x.lineWidth = 3;
      for (let j = 0; j < 8; j++) for (let i = 0; i < 16; i++) { const a = i * 70 + (j % 2) * 35, b = j * 61; x.beginPath(); for (let k = 0; k < 6; k++) x.lineTo(a + 38 * Math.cos(k * Math.PI / 3 + .52), b + 38 * Math.sin(k * Math.PI / 3 + .52)); x.closePath(); x.stroke(); }
      x.fillStyle = '#fff'; x.font = 'italic 800 150px Oxanium, sans-serif'; x.textAlign = 'center'; x.shadowColor = HUE.boost; x.shadowBlur = 40; x.fillText('BOOST', 512, 285);
      const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; const p = new THREE.Mesh(new THREE.PlaneGeometry(10, 4.6), bend(new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false, side: THREE.DoubleSide, toneMapped: false }))); p.position.y = 2.35; g.add(p); return g;
    },
    capsule() { const g = new THREE.Group(), c = createCapsule(HUE.shield, S({ color: '#dfe3ee', metalness: .7, roughness: .3 })); c.group.traverse(o => { if (o.material && !o.material.isShaderMaterial && !o.material.userData.bent) { o.material.userData.bent = 1; bend(o.material); } }); c.group.scale.setScalar(1.05); c.group.position.y = 1.35; g.add(c.group);
      const halo = new THREE.Mesh(new THREE.TorusGeometry(1.45, .06, 8, 40), bend(glow(HUE.shield, 1.4))); halo.position.y = 1.35; g.add(halo); g.userData = { cap: c, halo }; return g; },
  };
}

/* ---------- world ---------- */
export function createWorld(renderer) {
  const scene = new THREE.Scene(); scene.background = new THREE.Color(NIGHT); scene.fog = new THREE.Fog(HAZE, 60, VIEW + 20);
  const camera = new THREE.PerspectiveCamera(64, 1, .1, 420), S = sky(), C = city(), R = road(); scene.add(S, C.o, R.o);
  // reflections come from a tiny room of coloured light panels
  const pm = new THREE.PMREMGenerator(renderer), er = new THREE.Scene(); er.background = new THREE.Color('#1a1040');
  for (const [x, y, z, w, h, c, k] of [[0, 9, -2, 9, 5, '#bfffe6', 4], [-9, 2, 0, 3, 7, '#35ffb0', 3], [9, 2, 0, 3, 7, '#ff4fd0', 3], [0, 3, 9, 8, 3, '#ffffff', 2.2]]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: 2 })); p.position.set(x, y, z); p.lookAt(0, 0, 0); er.add(p); }
  scene.environment = pm.fromScene(er, .03).texture; scene.environmentIntensity = .75;
  const sun = new THREE.DirectionalLight('#d9ccff', 2.1); sun.position.set(-7, 15, 8); sun.target.position.set(0, 0, -6); sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -9, right: 9, top: 14, bottom: -34, near: 1, far: 60 }); sun.shadow.bias = -.001; sun.shadow.normalBias = .04;
  scene.add(sun, sun.target, new THREE.HemisphereLight('#8f86ff', '#40204f', .9));

  const ship = createShip(); scene.add(ship.root);
  const pads = new THREE.Mesh(new THREE.PlaneGeometry(4.4, 5.6).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color(HUE.cruise) } }, vertexShader: 'varying vec2 u; void main(){ u=uv*2.-1.; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }', fragmentShader: 'varying vec2 u; uniform vec3 c; void main(){ gl_FragColor=vec4(c,.55*pow(max(0.,1.-length(u)),1.6)); }' })); scene.add(pads);

  /* pools */
  const make = makers(), pool = { low: [], tall: [], drone: [], glass: [], capsule: [] }, live = new Map();
  const take = k => { const o = pool[k].pop() ?? make[k](); o.traverse(c => { c.frustumCulled = false; }); o.visible = true; scene.add(o); return o; };
  const give = (k, o) => { o.visible = false; scene.remove(o); pool[k].push(o); };
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), V = new THREE.Vector3(), Z = new THREE.Vector3(), E = new THREE.Euler();
  const batch = (geo, mat, n) => { const m = new THREE.InstancedMesh(geo, mat, n); m.count = 0; m.frustumCulled = false; scene.add(m); return m; };
  const sparks = batch(new THREE.OctahedronGeometry(.36), bend(glow('#b8ff5a', 1.35)), 140);
  const streaks = batch(new THREE.BoxGeometry(.05, .05, 7), new THREE.MeshBasicMaterial({ color: '#c8f7ff', transparent: true, opacity: .55, blending: THREE.AdditiveBlending, depthWrite: false }), 46), lines = Array.from({ length: 46 }, () => ({ x: 0, y: 0, z: -200 }));
  const bits = batch(new THREE.TetrahedronGeometry(.3), new THREE.MeshBasicMaterial({ toneMapped: false }), 90), shards = [];
  const W = new THREE.Color(), burst = (n, x, y, z, color, spread, push) => { for (let i = 0; i < n; i++) { if (shards.length >= 90) shards.shift(); shards.push({ x: x + (Math.random() - .5) * spread, y: y + (Math.random() - .5) * Math.min(spread, 4), z, vx: (Math.random() - .5) * 16, vy: 2 + Math.random() * 9, vz: push + Math.random() * 14, r: Math.random() * 6, s: .4 + Math.random(), life: 1, color }); } };

  let shake = 0, flash = 0, fov = 64, roll = 0, pull = 0, stage = 0, clock = 0, calm = false;
  const look = new THREE.Vector3(), eye = new THREE.Vector3(0, 6, 12);

  /* a separate little stage for looking at the cell up close */
  const showcase = createCell(); showcase.root.visible = false; scene.add(showcase.root);
  const view = { yaw: -.55, pitch: .3, eject: 0, ejectTo: 0, mode: 'cruise' };

  function react(e) {
    if (e.type === 'crash') { shake = 1; burst(26, e.kind === 'glass' ? 0 : e.x, 1.4, 0, e.kind === 'glass' ? HUE.boost : '#ff8a4c', e.kind === 'glass' ? 9 : 2, -4); }
    if (e.type === 'smash') { shake = .45; flash = 1; burst(60, 0, 2.2, -2, '#ff9cc0', 9, 2); }
    if (e.type === 'blocked') { shake = .4; burst(26, e.x, 1.4, 0, HUE.shield, 3, -2); }
    if (e.type === 'capsule') burst(18, ship.root.position.x, 1, 0, HUE[e.power], 2, -6);
    if (e.type === 'boost') flash = .6;
  }

  function update(run, dt, playing) {
    clock += dt; const t = clock, boost = run.boost && !run.over;
    S.material.uniforms.t.value = t; S.material.uniforms.b.value = lerp(S.material.uniforms.b.value, boost ? 1 : 0, ease(dt, 4));
    BEND.value.set(calm ? 0 : Math.sin(run.dist * .0023) * .00085 + Math.sin(run.dist * .0061) * .0004, .00075);
    R.update(run.dist); C.update(run.dist);

    // ship
    const s = ship.root, lean = LANES[run.lane] - run.x;
    s.position.set(run.x, .95 + run.y + Math.sin(t * 2.6) * .06 - (run.over ? Math.min(pull += dt, 1) * .5 : (pull = 0)), 0);
    roll = lerp(roll, -lean * .22, ease(dt, 14)); s.rotation.set(run.y ? -run.vy * .018 : 0, -lean * .07, roll);
    s.visible = !(run.safe > 0 && playing && Math.sin(t * 44) > .35);
    ship.set(run.energy, boost ? 'boost' : 'cruise', t); ship.shield.visible = run.power === 'shield'; ship.shield.rotation.y = t;
    pads.position.set(run.x, .04, .1); pads.material.uniforms.c.value.set(HUE[boost ? 'boost' : 'cruise']); pads.scale.setScalar(1 / (1 + run.y * .3));

    // items
    const seen = new Set(); let n = 0;
    for (const it of run.items) {
      const z = run.dist - it.at; if (it.gone) continue;
      if (it.kind === 'spark') { if (n < 140) { E.set(0, t * 3 + it.at, 0); M.compose(V.set(it.x, 1.05 + it.y + Math.sin(t * 4 + it.at) * .1, z), Q.setFromEuler(E), Z.set(.8, 1.2, .8)); sparks.setMatrixAt(n++, M); } continue; }
      seen.add(it.id); let o = live.get(it.id);
      if (!o) { o = { kind: it.kind, o: take(it.kind) }; live.set(it.id, o); if (it.kind === 'capsule') { o.o.userData.cap.tint(HUE[it.power]); o.o.userData.halo.material.color.set(HUE[it.power]).multiplyScalar(1.4); } }
      o.o.position.set(it.x, it.kind === 'drone' ? Math.sin(t * 5) * .1 : 0, z);
      if (it.kind === 'drone') o.o.rotation.z = -Math.cos(run.time * 1.7 + it.phase) * .22;
      if (it.kind === 'capsule') { const { cap, halo } = o.o.userData; cap.group.rotation.set(.35, t * 1.6, .25); cap.spin.rotation.x = t * 5; halo.scale.setScalar(1 + .06 * Math.sin(t * 6)); }
    }
    for (const [id, o] of live) if (!seen.has(id)) { give(o.kind, o.o); live.delete(id); }
    sparks.count = n; sparks.instanceMatrix.needsUpdate = true;

    // speed lines and debris
    const fast = boost && !calm; streaks.count = fast ? lines.length : 0;
    if (fast) { lines.forEach((l, i) => { l.z += (run.speed * 1.7) * dt; if (l.z > 8) { const a = Math.random() * Math.PI, r = 5 + Math.random() * 7; l.x = Math.cos(a) * r; l.y = .6 + Math.sin(a) * r; l.z = -60 - Math.random() * 90; } streaks.setMatrixAt(i, M.makeTranslation(l.x, l.y, l.z)); }); streaks.instanceMatrix.needsUpdate = true; }
    for (let i = shards.length - 1; i >= 0; i--) { const p = shards[i]; p.life -= dt * 1.3; if (p.life <= 0) { shards.splice(i, 1); continue; } p.vy -= 20 * dt; p.x += p.vx * dt; p.y = Math.max(.1, p.y + p.vy * dt); p.z += p.vz * dt; p.r += dt * 9; }
    shards.forEach((p, i) => { E.set(p.r, p.r * .7, 0); bits.setMatrixAt(i, M.compose(V.set(p.x, p.y, p.z), Q.setFromEuler(E), Z.setScalar(p.s * p.life))); bits.setColorAt(i, W.set(p.color)); }); bits.count = shards.length; bits.instanceMatrix.needsUpdate = true; if (bits.instanceColor) bits.instanceColor.needsUpdate = true;

    // camera
    const a = camera.aspect, tallScreen = a < .8, want = (tallScreen ? 72 : 58) + (boost && !calm ? 13 : 0); fov = lerp(fov, want, ease(dt, 4));
    if (showcase.root.visible) {
      showcase.root.position.set(0, 3.4, -4); view.eject = lerp(view.eject, view.ejectTo, ease(dt, 7)); showcase.set(100, view.mode); showcase.animate(t, view.eject);
      const r = tallScreen ? 9.4 : 8; eye.set(Math.sin(view.yaw) * Math.cos(view.pitch) * r, 3.6 + view.eject * .5 + Math.sin(view.pitch) * r, -4 + Math.cos(view.yaw) * Math.cos(view.pitch) * r); camera.position.copy(eye); camera.up.set(0, 1, 0); camera.lookAt(0, 3.4 + view.eject * .55 - (tallScreen ? .3 : .25), -4); camera.fov = 44; s.visible = pads.visible = false;
    } else {
      pads.visible = true;
      if (stage) { // menu: a slow three-quarter pass around the ship
        const w = Math.sin(t * .22) * .35 + .62, r = tallScreen ? 10.6 : 10.5; V.set(Math.sin(w) * r, 3.7, Math.cos(w) * r); Z.set(0, tallScreen ? 1.2 : 1.7, -.6); if (a > 1) Z.add(eye.clone().setY(0).normalize().cross(camera.up).multiplyScalar(Math.min(3.2, a * 1.7)));
      } else { V.set(run.x * .62, (tallScreen ? 6.3 : 5) + run.y * .35, tallScreen ? 10 : 8.8); Z.set(run.x * .5, 1.15 + run.y * .3, -9); }
      const k = ease(dt, stage ? 3 : 9); eye.lerp(V, k); look.lerp(Z, k); shake = Math.max(0, shake - dt * 2.6); const j = calm ? 0 : shake * shake * .5;
      camera.position.set(eye.x + (Math.random() - .5) * j, eye.y + (Math.random() - .5) * j, eye.z); camera.up.set(calm ? 0 : -lean * .012, 1, 0); camera.lookAt(look); camera.fov = fov;
    }
    camera.updateProjectionMatrix(); flash = Math.max(0, flash - dt * 2.4);
  }
  return {
    scene, camera, update, react, view, ship, get flash() { return flash; },
    set calm(v) { calm = v; }, set stage(v) { stage = v; }, inspect(on) { showcase.root.visible = on; view.ejectTo = view.eject = 0; if (!on) ship.root.visible = true; },
    snap() { eye.set(0, camera.aspect < .8 ? 5.6 : 4.5, 10); look.set(0, 1.15, -9); }, refreshText() { ship.cell.panel.redraw(); showcase.panel.redraw(); },
    resize(w, h) { camera.aspect = w / h; camera.updateProjectionMatrix(); }, pool, warm() { for (const k in pool) { const o = take(k); o.position.set(0, 0, -30); renderer.compile(scene, camera); give(k, o); } },
  };
}
