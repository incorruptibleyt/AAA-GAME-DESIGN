// The city on both sides of the road. It is laid out from the distance alone, so it never repeats and never jumps.
import * as THREE from './lib/three.module.min.js';
import { glow, BEND } from './cell.js';
import { bend, slab, box, lathe, prism, flat, fuse } from './shapes.js';
import { zoneAt } from './rules.js';

const STEP = 13, BACK = 34, AHEAD = 236, rnd = (a, b, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };

/* ---------- building types ---------- */
// uv.x marks what a face is: 1 for walls with windows, 0 for plain. Neon trims are a second geometry.
const tag = (g, v) => { const u = g.attributes.uv; for (let i = 0; i < u.count; i++) u.setXY(i, v, 0); return g; };
const wall = (w, h, d, x, y, z) => tag(box(w, h, d, x, y + h / 2, z), 1), solid = (w, h, d, x, y, z) => tag(box(w, h, d, x, y + h / 2, z), 0);
const frame = (w, d, y, t = .22) => [box(w + t, t, t, 0, y, d / 2), box(w + t, t, t, 0, y, -d / 2), box(t, t, d + t, w / 2, y, 0), box(t, t, d + t, -w / 2, y, 0)];
const mast = (x, y, z, h) => tag(new THREE.CylinderGeometry(.06, .14, h, 6).translate(x, y + h / 2, z), 0), hoop = (r, y, n = 24, t = .12) => new THREE.TorusGeometry(r, t, 5, n).rotateX(Math.PI / 2).translate(0, y, 0);
const drum = (a, b, h, n, y, v, x = 0, z = 0, turn = 0) => tag(prism(a, b, h, n, x, y + h / 2, z, turn), v);
const TYPES = {
  setback: { g: [wall(10, 20, 10, 0, 0, 0), solid(10.6, .6, 10.6, 0, 20, 0), wall(7.6, 9, 7.6, 0, 20.6, 0), solid(8.1, .5, 8.1, 0, 29.6, 0), wall(5, 6, 5, 0, 30, 0), solid(5.5, .5, 5.5, 0, 36, 0), solid(2, 1.4, 2, 1, 36.5, 1), mast(0, 36.5, 0, 8), solid(2.4, 1.2, 1.6, 3.6, 20.6, 4), ...[-3.4, 0, 3.4].map(x => solid(.4, 20, .5, x, 0, 5.1)), ...[-3.4, 0, 3.4].map(x => solid(.4, 20, .5, x, 0, -5.1))], lit: [...frame(10.6, 10.6, 20.4), ...frame(8.1, 8.1, 29.9), ...frame(5.5, 5.5, 36.3, .16)] },
  drum: { g: [drum(5.4, 5.4, 24, 20, 0, 1), drum(6, 6, .7, 20, 8, 0), drum(6, 6, .7, 20, 16, 0), drum(6, 6, .7, 20, 24, 0), drum(3.6, 4.4, 4, 20, 24.7, 1), drum(.6, 3.8, 2.4, 20, 28.7, 0), mast(0, 31, 0, 6)], lit: [hoop(6.05, 8.4, 28), hoop(6.05, 16.4, 28), hoop(6.05, 24.4, 28)] },
  blade: { g: [wall(13, 25, 5.4, 0, 0, 0), solid(13.5, .6, 5.9, 0, 25, 0), ...[-6.5, -3.25, 0, 3.25, 6.5].flatMap(x => [solid(.35, 27, .9, x, 0, 2.9), solid(.35, 27, .9, x, 0, -2.9)]), solid(3, 1.6, 2.4, -3, 25.6, 0), solid(1.6, 2.6, 1.6, 2.4, 25.6, .4), drum(.9, .9, 1.8, 10, 25.6, 0, 4.8, -.6), mast(-5, 25.6, 0, 5)], lit: [...frame(13.5, 5.9, 25.3), box(.14, 25, .14, 6.75, 12.6, 3.4), box(.14, 25, .14, -6.75, 12.6, 3.4)] },
  spire: { g: [drum(4.2, 7, 32, 4, 0, 1, 0, 0, Math.PI / 4), drum(4.6, 4.6, .6, 4, 32, 0, 0, 0, Math.PI / 4), drum(.1, 4, 8, 4, 32.6, 0, 0, 0, Math.PI / 4), mast(0, 39, 0, 6)], lit: [...frame(6.5, 6.5, 32.3), ...[[1, 1], [1, -1], [-1, 1], [-1, -1]].map(([x, z]) => { const a = new THREE.Vector3(x * 4.98, 0, z * 4.98), b = new THREE.Vector3(x * 3, 32, z * 3), l = a.distanceTo(b); return new THREE.BoxGeometry(.16, l, .16).applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), b.clone().sub(a).normalize())).translate(...a.add(b).multiplyScalar(.5)); })] },
  twins: { g: [wall(5.4, 28, 6.4, -4.2, 0, 0), wall(5.4, 22, 6.4, 4.2, 0, 1), solid(5.9, .5, 6.9, -4.2, 28, 0), solid(5.9, .5, 6.9, 4.2, 22, 1), wall(4, 2.6, 2.6, 0, 13, .5), solid(4, .3, 3, 0, 12.7, .5), solid(4, .3, 3, 0, 15.6, .5), solid(2, 1.4, 2, -4.2, 28.5, 0), mast(4.2, 22.5, 1, 7), solid(16, 2.4, 9, 0, 0, 0)], lit: [box(5.9, .2, .2, -4.2, 28.3, 3.45), box(.2, .2, 6.9, -1.25, 28.3, 0), box(.2, .2, 6.9, -7.15, 28.3, 0), box(5.9, .2, .2, 4.2, 22.3, 4.45), box(.2, .2, 6.9, 1.25, 22.3, 1), box(.2, .2, 6.9, 7.15, 22.3, 1), box(4, .12, .12, 0, 12.8, 2.05)] },
  works: { g: [tag(lathe([[5.6, 0], [4.8, -5], [3.9, -11], [3.9, -14], [4.5, -18], [4.2, -18], [3.6, -14]], 0, 0, 0, 26).rotateX(Math.PI / 2), 0), drum(1, 1.3, 25, 12, 0, 0, 7, 2.5), drum(1, 1.3, 21, 12, 0, 0, 7, -2.5), drum(1.35, 1.35, .6, 12, 24.6, 0, 7, 2.5), drum(1.35, 1.35, .6, 12, 20.6, 0, 7, -2.5), wall(6, 6, 11, -7.5, 0, 0), drum(2, 2, 7, 14, 0, 0, 3.6, 7), solid(12, .5, .5, 2, 9, 2.5), solid(12, .5, .5, 2, 6, -2.5)], lit: [new THREE.TorusGeometry(4.55, .13, 5, 28).rotateX(Math.PI / 2).translate(0, 18, 0), new THREE.TorusGeometry(1.2, .1, 5, 16).rotateX(Math.PI / 2).translate(7, 22, 2.5), new THREE.TorusGeometry(1.2, .1, 5, 16).rotateX(Math.PI / 2).translate(7, 18, -2.5), new THREE.TorusGeometry(2.05, .08, 5, 18).rotateX(Math.PI / 2).translate(3.6, 6.4, 7)] },
  dome: { g: [wall(14, 5, 12, 0, 0, 0), solid(14.6, .5, 12.6, 0, 5, 0), tag(new THREE.SphereGeometry(5, 26, 10, 0, Math.PI * 2, 0, Math.PI / 2).translate(0, 5.4, 0), 0), mast(0, 10, 0, 5), drum(1.2, 1.2, 8, 10, 0, 1, 6, 5), drum(.2, 1.5, 2, 10, 8, 0, 6, 5)], lit: [...frame(14.6, 12.6, 5.3), hoop(5.05, 5.7, 30, .1), new THREE.TorusGeometry(5.05, .07, 5, 26, Math.PI).translate(0, 5.4, 0), new THREE.TorusGeometry(5.05, .07, 5, 26, Math.PI).rotateY(Math.PI / 2).translate(0, 5.4, 0)] },
};
const NAMES = Object.keys(TYPES);
// How each district is built: which types, how tall, how deep the ground lies.
const PLAN = [
  { mix: ['setback', 'blade', 'twins', 'drum', 'setback', 'spire'], tall: 1, base: -7, near: 15.5 },
  { mix: ['works', 'works', 'blade', 'works', 'setback', 'drum'], tall: .95, base: -7, near: 16.5 },
  { mix: ['dome', 'dome', 'twins', 'dome', 'drum'], tall: .72, base: -7, near: 17.5 },
  { mix: ['spire', 'setback', 'drum', 'spire', 'twins'], tall: 1, base: -25, near: 18 },
];

/* ---------- materials ---------- */
function wallMat(TINT) {
  const m = bend(new THREE.MeshLambertMaterial({ color: '#211d45' })), inner = m.onBeforeCompile;
  m.onBeforeCompile = (s, r) => {
    inner(s, r); for (const k of ['uA', 'uB', 'uLow', 'uMid']) s.uniforms[k] = TINT[k];
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec4 aLook; flat varying vec4 vLook; varying vec3 vP; flat varying vec3 vN; flat varying float vWin;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvLook=aLook; vN=normal; vWin=uv.x; vP=position*vec3(length(instanceMatrix[0].xyz),length(instanceMatrix[1].xyz),length(instanceMatrix[2].xyz));');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nflat varying vec4 vLook; varying vec3 vP; flat varying vec3 vN; flat varying float vWin; uniform vec3 uA,uB,uLow,uMid; float hh(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5); }')
      .replace('#include <emissivemap_fragment>', `
      vec3 nn=normalize(vN); float street=exp(-vP.y*.22); totalEmissiveRadiance+=uA*street*.10+uB*street*.05;
      if(vWin>.5&&abs(nn.y)<.6){
        vec2 side=normalize(vec2(nn.z,-nn.x)); float seed=vLook.x*97.; vec2 cell=vLook.y<.34?vec2(1.5,1.3):vLook.y<.67?vec2(2.5,1.15):vec2(.95,1.9);
        vec2 u=vec2(dot(vP.xz,side)+50.,vP.y)/cell,i=floor(u),f=fract(u),w=min(fwidth(u),vec2(.7)); float far=smoothstep(.28,.7,max(w.x,w.y));
        vec2 lo=vec2(.16,.24),hi=vec2(.84,.80); vec2 q=smoothstep(lo-w,lo+w,f)*(1.-smoothstep(hi-w,hi+w,f)); float pane=q.x*q.y;
        float r=hh(i+seed),row=hh(vec2(i.y,seed+3.)),lit=max(step(vLook.w,r),step(.93,row)); float warm=hh(i.yx+seed*1.7);
        vec3 col=mix(vec3(1.,.72,.42),vec3(.72,.86,1.),step(.6,warm)); col=mix(col,vLook.z>.5?uA:uB,step(.82,warm)*.8);
        float level=(.35+.75*hh(i+seed+9.))*(.65+.5*f.y);                              // some rooms are dimmer, all are brighter near the ceiling
        vec3 on=col*lit*pane*level*1.05, mean=mix(vec3(1.,.8,.6),vLook.z>.5?uA:uB,.3)*(1.-vLook.w)*.27;
        totalEmissiveRadiance+=mix(on,mean,far); diffuseColor.rgb*=1.-.45*pane*(1.-far);
        float sheen=pow(1.-abs(dot(normalize(vViewPosition),normal)),2.5); totalEmissiveRadiance+=(uLow*uLow*.5+uMid*.15)*sheen*mix(pane*(1.-lit),.4,far);   // dark glass catches the sky
      }`);
  };
  return m;
}
// Eight made-up signs on one sheet. No real names.
function signSheet() {
  const c = Object.assign(document.createElement('canvas'), { width: 1024, height: 1024 }), x = c.getContext('2d'), S = [
    ['RUSH', '#ff4fd0', '#2a0830'], ['OPEN LATE', '#35ffb0', '#04261e'], ['bars', '#5fe0ff', '#071c38'], ['NIGHT SHIFT', '#ffc23d', '#2b1404'], ['sun', '#ff7a5c', '#2a0a33'], ['arrows', '#c6ff3d', '#132206'], ['CELL 7', '#ff5f8f', '#2a0818'], ['wave', '#a58bff', '#120a38']];
  S.forEach(([t, col, back], i) => {
    const X = (i % 2) * 512, Y = (i >> 1) * 256; x.save(); x.beginPath(); x.rect(X, Y, 512, 256); x.clip(); x.fillStyle = back; x.fillRect(X, Y, 512, 256); x.fillStyle = x.strokeStyle = col; x.lineWidth = 9;
    if (t === 'bars') for (let k = 0; k < 13; k++) { const h = 40 + 150 * Math.abs(Math.sin(k * 1.9 + 1)); for (let y = 0; y < h; y += 20) x.fillRect(X + 40 + k * 34, Y + 218 - y, 25, 13); }
    else if (t === 'sun') { for (let k = 0; k < 8; k++) { x.save(); x.beginPath(); x.rect(X, Y + 30 + k * 25, 512, 25 - k * 2.4); x.clip(); x.beginPath(); x.arc(X + 256, Y + 128, 98, 0, 7); x.fill(); x.restore(); } x.fillRect(X + 30, Y + 214, 452, 6); }
    else if (t === 'arrows') for (let k = 0; k < 4; k++) { x.globalAlpha = .35 + k * .21; x.beginPath(); const a = X + 60 + k * 106; x.moveTo(a, Y + 50); x.lineTo(a + 44, Y + 50); x.lineTo(a + 100, Y + 128); x.lineTo(a + 44, Y + 206); x.lineTo(a, Y + 206); x.lineTo(a + 56, Y + 128); x.fill(); }
    else if (t === 'wave') for (let k = 0; k < 5; k++) { x.globalAlpha = 1 - k * .17; x.beginPath(); for (let a = 0; a <= 512; a += 8) x.lineTo(X + a, Y + 128 + Math.sin(a * .025 + k * .5) * (80 - k * 13)); x.stroke(); }
    else { x.font = `italic 800 ${t.length > 8 ? 78 : t.length > 6 ? 90 : 148}px Oxanium, "Segoe UI", sans-serif`; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(t, X + 256, Y + 134); }
    x.globalAlpha = 1; x.strokeRect(X + 9, Y + 9, 494, 238); x.restore();
  });
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t;
}
// What lies below: lit streets, open water in Low Tide, a sea of cloud under Sky Bridge.
function ground(TINT, clock) {
  const m = new THREE.ShaderMaterial({
    uniforms: { ...TINT, t: clock, d: { value: 0 }, kind: { value: new THREE.Vector2() }, uBend: BEND, fog: { value: new THREE.Color() }, reach: { value: new THREE.Vector2(60, 210) } },
    vertexShader: 'uniform vec2 uBend; varying vec3 w; varying float z; void main(){ vec4 a=modelMatrix*vec4(position,1.); w=a.xyz; vec4 p=viewMatrix*a; z=-p.z; float q=p.z*p.z; p.y-=q*uBend.y; p.x+=q*uBend.x; gl_Position=projectionMatrix*p; }',
    fragmentShader: `varying vec3 w; varying float z; uniform vec3 uA,uB,uLow,uMid,fog; uniform float t,d; uniform vec2 kind,reach;
    float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5); } float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    void main(){ vec2 p=vec2(w.x,w.z-d); vec3 low=uLow*uLow;
      vec2 g=abs(fract(p/26.)-.5)*26.; float r=min(g.x,g.y),a=min(fwidth(r),4.); float curb=1.-smoothstep(.12,.12+a,abs(r-2.4)); bool along=g.x<g.y; float run=(along?p.y:p.x)*.16+t*(h(floor(p/26.))>.5?1.6:-1.6); float car=smoothstep(.12,.0,abs(fract(run)-.5))*(1.-smoothstep(.35,.7,abs(r-1.1)))*step(.45,h(vec2(floor(run),along?1.:2.)));
      vec3 city=uMid*.10+uA*curb*.22+mix(vec3(1.,.75,.45),vec3(1.,.2,.3),step(.5,h(floor(p/26.))))*car*.9+uB*exp(-r*.35)*.05;
      float rip=n(p*vec2(.35,.9)+vec2(0,t*.9))*.6+n(p*vec2(.9,2.3)-vec2(t*.4,t*.7))*.4; vec3 sea=uMid*.22+low*(.18+.55*smoothstep(.45,.8,rip))+uA*smoothstep(.68,.86,rip)*.45*exp(-abs(abs(p.x)-13.)*.10);
      float c=n(p*.035+vec2(t*.05,0.))*.6+n(p*.09-vec2(0.,t*.08))*.4; vec3 mist=mix(uMid*.35,low*.75+uB*.10,smoothstep(.3,.75,c));
      vec3 o=mix(mix(city,sea,kind.x),mist,kind.y); gl_FragColor=vec4(mix(o,fog,smoothstep(reach.x,reach.y,z)),1.);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
    }`,
  });
  const o = new THREE.Mesh(new THREE.PlaneGeometry(420, 290, 40, 70).rotateX(-Math.PI / 2).translate(0, 0, -112), m); o.frustumCulled = false; return o;
}

export function createCity(TINT) {
  const root = new THREE.Group(), near = new THREE.Group(); root.add(near);
  const MAX = 46, wm = wallMat(TINT), nm = bend(glow('#ffffff', 1)), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), UP = new THREE.Vector3(0, 1, 0), P = new THREE.Vector3(), S = new THREE.Vector3();
  const sets = NAMES.map(k => { const g = fuse(TYPES[k].g), look = new THREE.InstancedBufferAttribute(new Float32Array(MAX * 4), 4); g.setAttribute('aLook', look); const o = new THREE.InstancedMesh(g, wm, MAX), l = new THREE.InstancedMesh(fuse(TYPES[k].lit), nm, MAX), side = new Uint8Array(MAX); l.setColorAt(0, new THREE.Color()); for (const x of [o, l]) { x.count = 0; x.frustumCulled = false; near.add(x); } return { o, l, look, side, n: 0 }; });
  const clock = { value: 0 }, floor = ground(TINT, clock); root.add(floor);

  // signs hang between the road and the buildings
  const sheet = signSheet(), cells = new THREE.InstancedBufferAttribute(new Float32Array(16), 1), sg = new THREE.PlaneGeometry(6.4, 3.2); sg.setAttribute('aCell', cells);
  const sm = bend(new THREE.MeshBasicMaterial({ map: sheet, toneMapped: false, side: THREE.DoubleSide })), si = sm.onBeforeCompile; sm.onBeforeCompile = (s, r) => { si(s, r); s.uniforms.t = clock; s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute float aCell; flat varying float vCell;').replace('#include <uv_vertex>', '#include <uv_vertex>\nvCell=aCell; vMapUv=(vMapUv+vec2(mod(aCell,2.),3.-floor(aCell/2.)))*vec2(.5,.25);'); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform float t; flat varying float vCell;').replace('#include <map_fragment>', '#include <map_fragment>\ndiffuseColor.rgb*=1.15*(.88+.12*sin(vMapUv.y*900.))*(sin(t*2.3+vCell*9.)>-.985?1.:.25);'); };
  const signs = new THREE.InstancedMesh(sg, sm, 16), arms = new THREE.InstancedMesh(fuse([box(.3, 1, .3, 0, .5, 0)]), bend(flat('#241f40')), 16); for (const o of [signs, arms]) { o.count = 0; o.frustumCulled = false; near.add(o); }

  // street lamps along the road
  const lampBody = fuse([box(.11, 5.2, .16, 0, 2.6, 0), slab([[0, 0], [-1.7, .5], [-1.7, .58], [0, .24]], .12, .02).translate(0, 5, 0), box(.3, .8, .34, 0, .25, 0)]), lampHead = fuse([box(.8, .05, .16, -1.25, 5.33, 0, 0, 0, -.28)]);
  const poles = new THREE.InstancedMesh(lampBody, bend(flat('#2c2650', { roughness: .5 })), 24), heads = new THREE.InstancedMesh(lampHead, nm, 24); heads.setColorAt(0, new THREE.Color()); for (const o of [poles, heads]) { o.count = 0; o.frustumCulled = false; near.add(o); }

  // air traffic: streams of light at three heights
  const CARS = 54, cars = new THREE.InstancedMesh(new THREE.BoxGeometry(.3, .1, 1.5), bend(new THREE.MeshBasicMaterial({ toneMapped: false })), CARS), lane = Array.from({ length: CARS }, (_, i) => ({ x: [-11, 11, -22, 22, -8, 8][i % 6], y: [20, 21.5, 26, 27, 30, 28.5][i % 6], v: i % 2 ? 34 : -18, z: rnd(i, 5) * 260 })); cars.frustumCulled = false; root.add(cars);
  lane.forEach((c, i) => cars.setColorAt(i, new THREE.Color(i % 2 ? '#ff4a5c' : '#fff0c8').multiplyScalar(i % 2 ? 1.5 : 1.3)));

  let first = null;
  function lay(from) {              // place everything for the stretch that starts at block `from`
    for (const s of sets) s.n = 0; let ns = 0, np = 0;
    for (let i = from; i < from + Math.ceil((BACK + AHEAD) / STEP); i++) for (const side of [-1, 1]) {
      const at = i * STEP + STEP / 2, plan = PLAN[zoneAt(at) % 4], z = -(i - from) * STEP;
      for (let row = 0; row < 3; row++) {
        const r = (k) => rnd(i * 2 + (side > 0), row, k); if (row === 1 && i % 2) continue; if (row === 2 && (i + 1) % 2) continue; if (row === 0 && r(1) < .1) continue;
        const kind = plan.mix[(r(2) * plan.mix.length) | 0], s = sets[NAMES.indexOf(kind)]; if (s.n >= MAX) continue;
        const wide = .72 + r(3) * .3 + row * .28, high = (.42 + r(4) * .55 + row * .34) * plan.tall, half = 7.4 * wide;
        P.set(side * (plan.near + half + row * 17 + r(5) * 3), plan.base, z - r(6) * 4); Q.setFromAxisAngle(UP, side > 0 ? Math.PI : 0); S.set(wide, kind === 'dome' || kind === 'works' ? Math.max(.6, high) : high, wide * .92);
        M.compose(P, Q, S); s.o.setMatrixAt(s.n, M); s.l.setMatrixAt(s.n, M); s.look.setXYZW(s.n, r(7), r(8), r(9), (.5 + r(10) * .36)); s.side[s.n] = r(9) > .5 ? 1 : 0; s.n++;
      }
      if (rnd(i, side, 20) < .2 && ns < 16) { const y = 4 + rnd(i, side, 21) * 5, q = plan.base; Q.setFromAxisAngle(UP, -side * .62); M.compose(P.set(side * 13.4, y, z), Q, S.setScalar(1)); signs.setMatrixAt(ns, M); cells.setX(ns, (rnd(i, side, 22) * 8) | 0); M.compose(P.set(side * 14.2, q, z - .5), Q.identity(), S.set(1, y - q - 1, 1)); arms.setMatrixAt(ns, M); ns++; }
      if (i % 2 === 0 && np < 24) { Q.setFromAxisAngle(UP, side > 0 ? 0 : Math.PI); M.compose(P.set(side * 6.75, -.1, z), Q, S.setScalar(1)); poles.setMatrixAt(np, M); heads.setMatrixAt(np, M); np++; }
    }
    for (const s of sets) { s.o.count = s.l.count = s.n; s.o.instanceMatrix.needsUpdate = s.l.instanceMatrix.needsUpdate = s.look.needsUpdate = true; }
    signs.count = arms.count = ns; signs.instanceMatrix.needsUpdate = arms.instanceMatrix.needsUpdate = cells.needsUpdate = true; poles.count = heads.count = np; poles.instanceMatrix.needsUpdate = heads.instanceMatrix.needsUpdate = true;
  }
  const A = new THREE.Color(), B = new THREE.Color(), C = new THREE.Color(), wet = new THREE.Vector2(); let deep = -7;
  return {
    root,
    update(d, t, dt, fog, stage) {
      poles.visible = heads.visible = !stage; signs.visible = arms.visible = stage !== 'garage';      // keep clear of the menu cameras
      clock.value = t; const from = Math.floor((d - BACK) / STEP); if (from !== first) { first = from; lay(from); } near.position.z = d - from * STEP;
      A.copy(TINT.uA.value).multiplyScalar(1.3); B.copy(TINT.uB.value).multiplyScalar(1.3); for (const s of sets) { for (let i = 0; i < s.n; i++) s.l.setColorAt(i, s.side[i] ? A : B); s.l.instanceColor.needsUpdate = true; }
      C.copy(TINT.uA.value).lerp(new THREE.Color('#ffffff'), .5).multiplyScalar(1.25); for (let i = 0; i < heads.count; i++) heads.setColorAt(i, C); heads.instanceColor.needsUpdate = true;
      const zone = zoneAt(d) % 4, k = dt ? 1 - Math.exp(-dt * 1.4) : 1; wet.set(zone === 2 ? 1 : 0, zone === 3 ? 1 : 0); floor.material.uniforms.kind.value.lerp(wet, k); deep += ((zone === 3 ? -17 : -7) - deep) * k; floor.position.y = deep - .1; floor.material.uniforms.d.value = d; floor.material.uniforms.fog.value.copy(fog.color); floor.material.uniforms.reach.value.set(fog.near, fog.far);
      lane.forEach((c, i) => { const z = ((c.z + d + c.v * t) % 260 + 260) % 260; cars.setMatrixAt(i, M.makeTranslation(c.x, c.y, z - 235)); }); cars.instanceMatrix.needsUpdate = true;
    },
  };
}
