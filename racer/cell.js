// The power cell: an original sci-fi battery. A glowing energy capsule lies across an armoured cradle with
// carry bars, clamps and an angled status panel. Also the hover ship that carries it, and the loose capsules.
import * as THREE from 'three';

export const HUE = { cruise: '#35ffb0', boost: '#ff3d7f', shield: '#38c8ff', magnet: '#ff4fd0', jump: '#c6ff3d' };

/* ---------- helpers ---------- */
const std = o => new THREE.MeshStandardMaterial({ roughness: .5, metalness: .2, ...o });
export const glow = (c, k = 1) => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), toneMapped: false });
const mesh = (parent, geo, mat, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = true; parent.add(m); return m; };

// Extruded polygon with a bevel, centred on its depth.
function plate(pts, depth, bevel = .05) {
  const s = new THREE.Shape(pts.map(p => new THREE.Vector2(...p)));
  return new THREE.ExtrudeGeometry(s, { depth: depth - bevel * 2, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 2, steps: 1 }).translate(0, 0, -depth / 2 + bevel);
}
const octagon = (w, h, c) => [[-w, -h + c], [-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c]];

// Rounded cross-sections skinned along z. Each section: [z, half width, half height, y offset]
function hull(sections, seg = 28, n = 2.7) {
  const pos = [], idx = [], N = sections.length, sp = v => Math.sign(v) * Math.abs(v) ** (2 / n);
  for (const [z, w, h, y] of sections) for (let i = 0; i < seg; i++) { const t = i / seg * Math.PI * 2; pos.push(w * sp(Math.cos(t)), y + h * sp(Math.sin(t)) * (Math.sin(t) < 0 ? .7 : 1), z); }
  for (let i = 0; i < N - 1; i++) for (let j = 0; j < seg; j++) { const a = i * seg + j, b = i * seg + (j + 1) % seg; idx.push(a, a + seg, b, b, a + seg, b + seg); }
  for (const [i, f] of [[0, 1], [N - 1, 0]]) { const c = pos.length / 3; pos.push(0, sections[i][3], sections[i][0]); for (let j = 0; j < seg; j++) { const a = i * seg + j, b = i * seg + (j + 1) % seg; f ? idx.push(c, a, b) : idx.push(c, b, a); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals();
  return g;
}

/* ---------- capsule: glass tube, metal ends, a twisted filament of light ---------- */
const HELIX = [0, Math.PI].map(o => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(Array.from({ length: 41 }, (_, i) => { const t = i / 40, a = t * Math.PI * 5 + o; return new THREE.Vector3((t - .5) * 1.9, Math.cos(a) * .24, Math.sin(a) * .24); })), 70, .055, 6));
const TUBE = new THREE.CylinderGeometry(.5, .5, 2.1, 28, 1, true).rotateZ(Math.PI / 2);
const CAP = new THREE.LatheGeometry([[0, .36], [.3, .36], [.42, .3], [.5, .22], [.58, .2], [.58, .06], [.54, .03], [.58, 0], [.58, -.14], [.5, -.16], [.5, -.2]].map(p => new THREE.Vector2(...p)).reverse(), 28).rotateZ(-Math.PI / 2);
const FRESNEL = {
  vertexShader: `#include <common>
  #include <fog_pars_vertex>
  uniform vec2 uBend; varying vec3 n; varying vec3 v;
  void main(){ vec4 mvPosition=modelViewMatrix*vec4(position,1.); n=normalize(normalMatrix*normal); v=normalize(-mvPosition.xyz); float q=mvPosition.z*mvPosition.z; mvPosition.y-=q*uBend.y; mvPosition.x+=q*uBend.x; gl_Position=projectionMatrix*mvPosition;
  #include <fog_vertex>
  }`,
  fragmentShader: `uniform vec3 c; uniform float k; varying vec3 n; varying vec3 v;
  void main(){ float f=1.-abs(dot(normalize(n),normalize(v))); float s=pow(max(dot(reflect(-normalize(v),normalize(n)),normalize(vec3(-.3,.8,.5))),0.),24.); gl_FragColor=vec4(c*(.16+.95*pow(f,2.))*k+s*.7,.2+.7*pow(f,2.)); }`,
};
export const BEND = { value: new THREE.Vector2(0, 0) };
export function glassMat(c, k = 1) {
  return new THREE.ShaderMaterial({ ...FRESNEL, uniforms: { c: { value: new THREE.Color(c) }, k: { value: k }, uBend: BEND }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide });
}
export function createCapsule(color, metal = std({ color: '#c9ced8', metalness: .85, roughness: .28 })) {
  const g = new THREE.Group(), core = glow(color, 1.5), shell = glassMat(color);
  const spin = new THREE.Group(); for (const h of HELIX) spin.add(new THREE.Mesh(h, core)); g.add(spin);
  mesh(spin, new THREE.CylinderGeometry(.07, .07, 2, 8).rotateZ(Math.PI / 2), glow('#ffffff', 1)).castShadow = false;
  mesh(g, TUBE, shell).castShadow = false; mesh(g, CAP, metal, 1.05); mesh(g, CAP, metal, -1.05).rotation.y = Math.PI;
  return { group: g, spin, tint(c) { core.color.set(c).multiplyScalar(1.5); shell.uniforms.c.value.set(c); } };
}

/* ---------- status panel ---------- */
function createPanel() {
  const W = 512, H = 224, cv = Object.assign(document.createElement('canvas'), { width: W, height: H }), c = cv.getContext('2d');
  const tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 4;
  let last = '';
  const draw = (energy, mode) => {
    const lit = Math.ceil(energy / 25 - 1e-6), key = lit + mode + (Math.ceil(energy) <= 25); if (key === last) return; last = key;
    c.fillStyle = '#060911'; c.fillRect(0, 0, W, H);
    const col = lit <= 1 ? '#ffb020' : HUE[mode];
    for (let i = 0; i < 4; i++) {                      // four slanted charge cells
      const x = 34 + i * 114, on = i < lit;
      c.shadowColor = col; c.shadowBlur = on ? 26 : 0; c.fillStyle = on ? col : '#182033';
      c.beginPath(); c.moveTo(x + 26, 32); c.lineTo(x + 104, 32); c.lineTo(x + 78, 138); c.lineTo(x, 138); c.closePath(); c.fill();
    }
    c.shadowBlur = 12; c.shadowColor = c.fillStyle = col; c.font = 'italic 700 46px Oxanium, "Segoe UI", sans-serif'; c.textAlign = 'center'; c.fillText(mode === 'boost' ? 'BOOST' : 'CRUISE', W / 2, 198); c.shadowBlur = 0;
    tex.needsUpdate = true;
  };
  draw(100, 'cruise');
  return { tex, draw, redraw() { last = ''; } };
}

/* ---------- the cell ---------- */
export function createCell() {
  const root = new THREE.Group(), armour = std({ color: '#2b3242', metalness: .55, roughness: .42 }), trim = std({ color: '#ff7a3c', roughness: .45 }), dark = std({ color: '#11151f', roughness: .6 }), metal = std({ color: '#c9ced8', metalness: .85, roughness: .28 });
  // end housings: chunky octagons that hug the capsule
  for (const s of [-1, 1]) {
    const e = new THREE.Group(); e.position.x = s * 1.62; root.add(e);
    mesh(e, plate(octagon(.86, .92, .34), .5, .07).rotateY(Math.PI / 2), armour, 0, .06, 0);
    mesh(e, plate(octagon(.6, .62, .24), .16, .04).rotateY(Math.PI / 2), trim, s * .28, .06, 0);
    mesh(e, new THREE.CylinderGeometry(.26, .3, .12, 6).rotateZ(Math.PI / 2), metal, s * .4, .06, 0);
    for (const [y, z] of [[.68, .5], [.68, -.5], [-.56, .5], [-.56, -.5]]) mesh(e, new THREE.CylinderGeometry(.07, .07, .56, 8).rotateZ(Math.PI / 2), metal, 0, y, z);
  }
  // frame bars and the cradle under the capsule
  for (const z of [-.62, .62]) mesh(root, new THREE.BoxGeometry(2.9, .16, .18), armour, 0, .78, z);
  mesh(root, plate([[-.78, -.2], [.78, -.2], [.62, .16], [-.62, .16]], 2.9, .05).rotateY(Math.PI / 2), armour, 0, -.66, 0);
  for (const x of [-.62, 0, .62]) mesh(root, new THREE.TorusGeometry(.66, .05, 8, 24, Math.PI).rotateY(Math.PI / 2).rotateX(Math.PI), dark, x, .06, 0);
  // angled status panel on the back
  const p = createPanel(), face = new THREE.Group(); face.position.set(0, -.5, .92); face.rotation.x = -.42; root.add(face);
  mesh(face, plate(octagon(1.34, .58, .18), .18, .05), armour);
  const scr = mesh(face, new THREE.PlaneGeometry(2.24, .98), new THREE.MeshBasicMaterial({ map: p.tex, toneMapped: false }), 0, 0, .1); scr.castShadow = false;
  // removable capsule
  const cap = createCapsule(HUE.cruise, metal); cap.group.position.y = .06; root.add(cap.group);
  let mode = 'cruise', energy = 100;
  return {
    root, capsule: cap, panel: p,
    set(e, m) { energy = e; if (m !== mode) { mode = m; cap.tint(HUE[m]); } p.draw(energy, mode); },
    animate(t, eject = 0) { cap.spin.rotation.x = t * (mode === 'boost' ? 9 : 3); cap.group.position.set(0, .06 + eject * 1.75, 0); cap.group.rotation.y = eject * .5; },
  };
}

/* ---------- the ships ---------- */
// hull: scale of the body. wing and strip: outlines as [out, back]. pod: [out, back, size]. fin: height.
const LOOKS = {
  comet: { shell: '#ece8f5', trim: '#ff7a3c', glass: '#3f6fb8', lit: '#16305e', hull: [1, 1, 1], wing: [[.6, -1.7], [2, .1], [2.1, 1.4], [.6, 1.3]], strip: [[1.35, -.12], [2, .5], [2.05, .8], [1.3, .25]], pod: [1.95, .75, 1], fin: 1 },
  kite: { shell: '#ffd34a', trim: '#3a2fa8', glass: '#7a4dff', lit: '#2a1470', hull: [.8, .85, 1.02], wing: [[.5, -2.5], [2.5, .7], [2.6, 1.3], [.5, .7]], strip: [[1.2, -1], [2.3, .75], [2.4, 1.05], [1.2, -.35]], pod: [2.4, 1, .72], fin: .7 },
  bulwark: { shell: '#7488ad', trim: '#ffcf3d', glass: '#2a9d8f', lit: '#0c4a43', hull: [1.16, 1.2, .9], wing: [[.6, -1.9], [1.9, -1.5], [2.3, 1.5], [.6, 1.5]], strip: [[1.2, -1.45], [1.8, -1.25], [1.95, -.7], [1.2, -.9]], pod: [2, .6, 1.28], fin: .8 },
  volt: { shell: '#2b2550', trim: '#37e6ff', glass: '#ff3d9a', lit: '#7a1048', hull: [.92, .86, 1.14], wing: [[.6, -.2], [2.3, -1.6], [2.35, -.2], [.6, 1.5]], strip: [[1.2, -.45], [2.2, -1.35], [2.25, -.95], [1.2, .1]], pod: [2.05, .5, .95], fin: 1.5 },
};
export function createShip(kind = 'comet') {
  const L = LOOKS[kind], root = new THREE.Group(), body = new THREE.Group(), shell = std({ color: L.shell, roughness: .32, metalness: .1 }), trim = std({ color: L.trim, roughness: .4 }), dark = std({ color: '#1a2030', roughness: .45, metalness: .4 });
  body.scale.set(...L.hull); root.add(body);
  mesh(body, hull([[-4.3, .06, .05, -.04], [-3.8, .28, .14, -.02], [-2.7, .62, .3, .06], [-1.4, .95, .46, .12], [0, 1.12, .52, .1], [1, 1.12, .42, .02], [1.7, .98, .3, -.04]]), shell);
  mesh(body, hull([[-2.5, .06, .03, .3], [-2, .34, .2, .36], [-1.1, .52, .34, .5], [-.2, .46, .3, .56], [.4, .24, .1, .54]], 20, 2.2), std({ color: L.glass, roughness: .12, metalness: .55, emissive: L.lit, emissiveIntensity: .7 }));
  mesh(body, hull([[-3.2, .1, .05, -.16], [-1.5, .62, .16, -.2], [1.4, .84, .18, -.2]], 20), dark);
  mesh(body, hull([[-4.05, .2, .11, -.02], [-3.6, .36, .18, .0], [-3.25, .48, .235, .03]]), trim).scale.set(1.02, 1.04, 1);
  const flames = [];
  for (const s of [-1, 1]) {
    const wing = mesh(root, plate(L.wing.map(([x, z]) => [x * s, -z]), .14, .04).rotateX(-Math.PI / 2), shell, 0, -.05, 0); wing.rotation.z = -s * .1;
    const strip = mesh(root, plate(L.strip.map(([x, z]) => [x * s, -z]), .17, .03).rotateX(-Math.PI / 2), trim, 0, -.05, 0); strip.rotation.z = -s * .1;
    // engine pods
    const pod = new THREE.Group(); pod.position.set(s * L.pod[0], -.22, L.pod[1]); pod.scale.setScalar(L.pod[2]); root.add(pod);
    mesh(pod, hull([[-1.5, .08, .08, 0], [-1.1, .24, .24, 0], [-.2, .34, .34, 0], [.8, .3, .3, 0]], 18, 2.2), shell);
    mesh(pod, new THREE.CylinderGeometry(.33, .27, .3, 18).rotateX(Math.PI / 2), dark, 0, 0, .9);
    const ring = mesh(pod, new THREE.TorusGeometry(.24, .045, 8, 24), glow(HUE.cruise, 1.4), 0, 0, 1.06); ring.castShadow = false;
    const fin = mesh(pod, plate([[-.5, 0], [.6, 0], [.85, .78], [.35, .78]], .08, .025).rotateY(-Math.PI / 2), trim, 0, .2, .1); fin.rotation.z = -s * .22; fin.scale.y = L.fin;
    const flame = new THREE.Mesh(new THREE.ConeGeometry(.2, 1, 14, 1, true).rotateX(Math.PI / 2).translate(0, 0, .5), new THREE.MeshBasicMaterial({ color: HUE.cruise, transparent: true, opacity: .55, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false })); flame.position.z = 1.05; pod.add(flame);
    flames.push({ ring, flame });
  }
  const cell = createCell(); cell.root.scale.setScalar(.47); cell.root.position.set(0, .5, 1.3); root.add(cell.root);
  const shield = new THREE.Mesh(new THREE.SphereGeometry(1, 28, 18), glassMat(HUE.shield, 1.1)); shield.scale.set(3, 1.7, 3.9); shield.visible = false; root.add(shield);
  return {
    root, cell, shield,
    set(energy, mode, t, dead = false) {
      cell.set(energy, mode); cell.animate(t);
      const L = dead ? (Math.sin(t * 60) > .6 ? .5 : .02) : mode === 'boost' ? 3.6 : 1.5;
      for (const { ring, flame } of flames) { ring.material.color.set(HUE[mode]).multiplyScalar(1.4); flame.material.color.set(HUE[mode]); flame.scale.set(1, 1, flame.scale.z + (L * (.9 + .2 * Math.sin(t * 47)) - flame.scale.z) * .2); }
    },
  };
}
