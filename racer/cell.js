// The power cell: an original sci-fi battery. A glowing energy capsule lies across an armoured cradle with
// carry bars, clamps and an angled status panel. Also the loose capsules. The ships that carry it are in ships.js.
import * as THREE from './lib/three.module.min.js';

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
