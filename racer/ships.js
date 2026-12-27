// The four ships. Every hull and wing is a lofted surface with its own painted livery; nothing is imported.
import * as THREE from 'three';
import { createCell, glow, glassMat, HUE } from './cell.js';

/* ---------- geometry ---------- */
// Turns a closed surface the right way out, whichever way its faces were listed.
function outward(g) {
  const p = g.attributes.position, i = g.index.array, at = k => [p.getX(k), p.getY(k), p.getZ(k)]; let v = 0;
  for (let k = 0; k < i.length; k += 3) { const [a, b, c] = [at(i[k]), at(i[k + 1]), at(i[k + 2])]; v += a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0]) + a[2] * (b[0] * c[1] - b[1] * c[0]); }
  if (v < 0) for (let k = 0; k < i.length; k += 3) { const t = i[k]; i[k] = i[k + 1]; i[k + 1] = t; }
  return g;
}
// Smooth curve through (x, y) points that never overshoots them.
function curve(xs, ys) {
  const n = xs.length, d = [], m = []; for (let i = 0; i < n - 1; i++) d.push((ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i] || 1e-6));
  for (let i = 0; i < n; i++) m.push(i === 0 ? d[0] : i === n - 1 ? d[n - 2] : d[i - 1] * d[i] <= 0 ? 0 : 2 / (1 / d[i - 1] + 1 / d[i]));
  return x => { let i = 0; while (i < n - 2 && x > xs[i + 1]) i++; const h = xs[i + 1] - xs[i], t = Math.min(1, Math.max(0, (x - xs[i]) / h)), u = 1 - t; return ys[i] * (1 + 2 * t) * u * u + ys[i + 1] * t * t * (3 - 2 * t) + h * (m[i] * t * u * u - m[i + 1] * t * t * u); };
}
// Skins a grid of points (rows x columns, last column repeating the first) and closes both ends.
function skin(rows, cols, point, facet) {
  const pos = [], uv = [], idx = [];
  for (let i = 0; i <= rows; i++) for (let j = 0; j <= cols; j++) { pos.push(...point(i / rows, j / cols)); uv.push(j / cols, i / rows); }
  const W = cols + 1; for (let i = 0; i < rows; i++) for (let j = 0; j < cols; j++) { const a = i * W + j; idx.push(a, a + 1, a + W, a + 1, a + W + 1, a + W); }
  for (const i of [0, rows]) { const c = pos.length / 3, o = [0, 0, 0]; for (let j = 0; j < cols; j++) for (let k = 0; k < 3; k++) o[k] += pos[(i * W + j) * 3 + k] / cols; pos.push(...o); uv.push(.5, i / rows); const s = c + 1; for (let j = 0; j <= cols; j++) { pos.push(...pos.slice((i * W + j) * 3, (i * W + j) * 3 + 3)); uv.push(j / cols, i / rows); } for (let j = 0; j < cols; j++) i ? idx.push(c, s + j + 1, s + j) : idx.push(c, s + j, s + j + 1); }
  let g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); outward(g);
  if (facet) { g = g.toNonIndexed(); g.computeVertexNormals(); return g; }
  g.computeVertexNormals(); const n = g.attributes.normal;               // hide the seam where the first and last columns meet
  for (let i = 0; i <= rows; i++) { const a = i * W, b = a + cols, v = new THREE.Vector3(n.getX(a) + n.getX(b), n.getY(a) + n.getY(b), n.getZ(a) + n.getZ(b)).normalize(); n.setXYZ(a, v.x, v.y, v.z); n.setXYZ(b, v.x, v.y, v.z); }
  return g;
}
// A body along z. Each section: [z, half width, half height, centre height, squareness, how full the belly is].
// Paint runs from u = 0 under the belly, up the left side to .5 on top and down the right; v = 0 is the nose.
function body(S, { seg = 40, rings = 56, x = 0, facet = 0 } = {}) {
  const t = S.map((_, i) => i), f = [0, 1, 2, 3, 4, 5].map(k => curve(t, S.map(s => s[k] ?? [0, 0, 0, 0, 2.3, .75][k]))), sp = (v, n) => Math.sign(v) * Math.abs(v) ** (2 / n);
  const line = facet ? (q, k) => S[Math.round(q)][k] ?? [0, 0, 0, 0, 2.3, .75][k] : (q, k) => f[k](q), rows = facet ? S.length - 1 : rings, cols = facet || seg;
  const at = (v, u) => { const q = v * (S.length - 1), a = -Math.PI / 2 - (u + (facet ? .5 / facet : 0)) * Math.PI * 2, n = facet ? 2 : line(q, 4), s = Math.sin(a), k = facet ? 1 / Math.cos(Math.PI / facet) : 1; return [x + line(q, 1) * sp(Math.cos(a), n) * k, line(q, 3) + line(q, 2) * sp(s, n) * k * (s < 0 ? line(q, 5) : 1), line(q, 0)]; };
  const g = skin(rows, cols, at, facet); g.at = at; return g;
}
// A wing from root to tip. Each section: [x, y, leading edge z, chord, thickness]. side: 1 right, -1 left.
function wing(S, side = 1, spans = 22) {
  const t = S.map((_, i) => i), f = [0, 1, 2, 3, 4].map(k => curve(t, S.map(s => s[k]))), K = 26, top = S.length - 1;
  const foil = c => 5 * (.2969 * Math.sqrt(c) - .126 * c - .3516 * c * c + .2843 * c ** 3 - .1036 * c ** 4);
  const g = skin(spans, K, (v, u) => {
    const q = v * top, e = .02, c = (1 + Math.cos(u * Math.PI * 2)) / 2, up = u < .5 ? 1 : -1, dx = f[0](Math.min(top, q + e)) - f[0](Math.max(0, q - e)), dy = f[1](Math.min(top, q + e)) - f[1](Math.max(0, q - e)), l = Math.hypot(dx, dy) || 1, y = foil(c) * f[4](q) * up;
    return [side * (f[0](q) - dy / l * y), f[1](q) + dx / l * y, f[2](q) + c * f[3](q)];
  });
  if (side < 0) { const a = g.attributes.uv; for (let i = 0; i < a.count; i++) a.setX(i, 1 - a.getX(i)); }   // so that lettering is not mirrored
  return g;
}
// A thin strip of light that follows a hull at a fixed angle.
const seam = (g, u, v0, v1, r = .018, lift = 1.012) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(Array.from({ length: 22 }, (_, i) => { const p = g.at(v0 + (v1 - v0) * i / 21, u), y = g.at(v0 + (v1 - v0) * i / 21, 0)[1]; return new THREE.Vector3(p[0] * lift, y + (p[1] - y) * lift, p[2]); })), 44, r, 5);
const slab = (pts, d, b = .03) => new THREE.ExtrudeGeometry(new THREE.Shape(pts.map(p => new THREE.Vector2(...p))), { depth: d - b * 2, bevelThickness: b, bevelSize: b, bevelSegments: 2, steps: 1 }).translate(0, 0, -d / 2 + b);
const box = (w, h, d, x, y, z, rx = 0, ry = 0, rz = 0) => new THREE.BoxGeometry(w, h, d).applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz)).setPosition(x, y, z));
const ring = (r, t, x, y, z, seg = 28) => new THREE.TorusGeometry(r, t, 8, seg).translate(x, y, z);
const lathe = (pts, x, y, z, seg = 30) => new THREE.LatheGeometry(pts.map(p => new THREE.Vector2(...p)), seg).rotateX(Math.PI / 2).translate(x, y, z);
const both = f => [f(1), f(-1)].flat();

/* ---------- paint ---------- */
// One canvas for colour, one for the panel grooves. `sym` draws on both sides of the ship at once.
function paint(base, draw, { rough = .34, metal = .25, bump = 1.1, size = 512 } = {}) {
  const w = 1024, h = 1024;   // painted large, then stored smaller to spare a phone's memory
  const make = () => { const c = Object.assign(document.createElement('canvas'), { width: w, height: h }); return c.getContext('2d'); }, c = make(), b = make();
  c.fillStyle = base; c.fillRect(0, 0, w, h); b.fillStyle = '#808080'; b.fillRect(0, 0, w, h);
  const P = {
    c, poly(col, pts, sym = true) { for (const m of sym ? [0, 1] : [0]) { c.fillStyle = col; c.beginPath(); for (const [u, v] of pts) c.lineTo((m ? 1 - u : u) * w, v * h); c.closePath(); c.fill(); } },
    band(col, v0, v1, u0 = 0, u1 = 1) { this.poly(col, [[u0, v0], [u1, v0], [u1, v1], [u0, v1]], u0 !== 0 || u1 !== 1); },
    groove(pts, k = 3) { for (const m of [0, 1]) { for (const [ctx, col] of [[c, 'rgba(8,8,26,.5)'], [b, '#000']]) { ctx.strokeStyle = col; ctx.lineWidth = k; ctx.beginPath(); for (const [u, v] of pts) ctx.lineTo((m ? 1 - u : u) * w, v * h); ctx.stroke(); } } },
    rivets(u0, v0, u1, v1, n) { for (const m of [0, 1]) for (let i = 0; i < n; i++) { const u = u0 + (u1 - u0) * i / (n - 1), v = v0 + (v1 - v0) * i / (n - 1); for (const [ctx, col] of [[c, 'rgba(10,10,30,.45)'], [b, '#d0d0d0']]) { ctx.fillStyle = col; ctx.beginPath(); ctx.arc((m ? 1 - u : u) * w, v * h, 2.6, 0, 7); ctx.fill(); } } },
    vents(u, v, du, dv, n) { for (let i = 0; i < n; i++) { const y = v + dv * i / n; this.poly('#0b0d18', [[u, y], [u + du, y], [u + du, y + dv / n * .55], [u, y + dv / n * .55]]); } },
    text(t, u, v, size, col, sym = true, turn = 0) { for (const m of sym ? [0, 1] : [0]) { c.save(); c.translate((m ? 1 - u : u) * w, v * h); c.rotate(m ? -turn : turn); c.fillStyle = col; c.font = `italic 800 ${size}px Oxanium, "Segoe UI", sans-serif`; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText(t, 0, 0); c.restore(); } },
    hazard(u0, u1, v0, v1, a, z, n = 8) { this.poly(a, [[u0, v0], [u1, v0], [u1, v1], [u0, v1]]); const s = (u1 - u0) / n; for (let i = 0; i < n; i++) this.poly(z, [[u0 + s * i, v1], [u0 + s * (i + .5), v1], [u0 + s * (i + 1), v0], [u0 + s * (i + .5), v0]]); },
    // soft shading into the belly and a little wear, so that big areas are not one flat colour
    age(k = .16) { const g = c.createLinearGradient(0, 0, w, 0); g.addColorStop(0, `rgba(10,8,40,${k * 2.4})`); g.addColorStop(.25, 'rgba(10,8,40,0)'); g.addColorStop(.75, 'rgba(10,8,40,0)'); g.addColorStop(1, `rgba(10,8,40,${k * 2.4})`); c.fillStyle = g; c.fillRect(0, 0, w, h); let s = 7; const r = () => (s = s * 16807 % 2147483647) / 2147483647; for (let i = 0; i < 90; i++) { c.fillStyle = `rgba(${r() > .5 ? '255,255,255' : '10,8,40'},${r() * k * .35})`; c.fillRect(r() * w, r() * h, 20 + r() * 130, 8 + r() * 90); } },
  };
  draw(P); const tex = (ctx, srgb, px) => { let o = ctx.canvas; if (px < w) { o = Object.assign(document.createElement('canvas'), { width: px, height: px }); const x = o.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(ctx.canvas, 0, 0, px, px); } const t = new THREE.CanvasTexture(o); t.flipY = false; t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };
  return new THREE.MeshStandardMaterial({ map: tex(c, true, size), bumpMap: tex(b, false, size / 2), bumpScale: bump, roughness: rough, metalness: metal });
}
const flat = (color, o) => new THREE.MeshStandardMaterial({ color, roughness: .45, metalness: .3, ...o });

/* ---------- engine flame ---------- */
function flameMat() {
  return new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Color(HUE.cruise) }, k: { value: 1 }, t: { value: 0 } },
    vertexShader: 'varying vec3 n; varying vec3 e; varying float l; void main(){ vec4 p=modelViewMatrix*vec4(position,1.); n=normalize(normalMatrix*normal); e=normalize(-p.xyz); l=uv.y; gl_Position=projectionMatrix*p; }',
    fragmentShader: 'varying vec3 n; varying vec3 e; varying float l; uniform vec3 c; uniform float k,t; void main(){ float f=pow(abs(dot(normalize(n),normalize(e))),1.6), a=pow(1.-l,1.7)*f, d=.82+.18*sin(l*26.-t*60.); gl_FragColor=vec4(mix(c,vec3(1.),pow(1.-l,5.)*f*.8)*a*d*k*1.25,1.); }',
  });
}
const THROAT = (() => { const c = Object.assign(document.createElement('canvas'), { width: 128, height: 128 }), x = c.getContext('2d'), g = x.createRadialGradient(64, 64, 4, 64, 64, 64); for (const [s, v] of [[0, '#fff'], [.35, '#e8e8e8'], [.62, '#8a8a8a'], [.85, '#2c2c2c'], [1, '#0a0a0a']]) g.addColorStop(s, v); x.fillStyle = g; x.fillRect(0, 0, 128, 128); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t; })();
const FLAME = new THREE.CylinderGeometry(.18, 1, 1, 22, 10, true).rotateX(Math.PI / 2).translate(0, 0, .5);
{ const u = FLAME.attributes.uv, z = FLAME.attributes.position; for (let i = 0; i < u.count; i++) u.setY(i, z.getZ(i)); }   // uv.y: 0 at the nozzle, 1 at the tip

/* ---------- shared parts ---------- */
// An engine: painted nacelle, dark petals, a bright throat. at: [x, y, z of the nozzle], r: radius, long: length.
function engine(add, M, [x, y, z], r, long, coils = 0) {
  add(M.pod ?? M.hull, body([[z - long, r * .62, r * .62, y, 2, 1], [z - long * .9, r * .86, r * .86, y, 2, 1], [z - long * .5, r * 1.06, r * 1.06, y, 2.2, 1], [z - long * .15, r, r, y, 2, 1], [z, r * .9, r * .9, y, 2, 1]], { seg: 28, rings: 26, x }));
  add(M.dark, lathe([[0, -.05], [r * .5, -.04], [r * .6, .02]], x, y, z - long - .005));                                       // intake mouth
  add(M.metal, ring(r * .66, r * .09, x, y, z - long + .01));
  add(M.metal, lathe([[r * .72, -.02], [r * .96, 0], [r * .9, .16], [r * .78, .34], [r * .7, .34], [r * .7, .05]], x, y, z));  // nozzle bell
  for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2; add(M.dark, box(r * .1, r * .06, .3, x + Math.cos(a) * r * .87, y + Math.sin(a) * r * .87, z + .17, 0, 0, a + Math.PI / 2)); }
  add(M.lit, ring(r * .66, r * .07, x, y, z + .31)); add(M.core, new THREE.CircleGeometry(r * .62, 24).translate(x, y, z + .2));
  for (let i = 0; i < coils; i++) add(M.lit, ring(r * 1.085, .02, x, y, z - long * (.26 + i * .1)));
}
// The bay that the power cell sits in, with side cheeks so that it looks docked rather than dropped on.
function bay(add, M, y, z) {
  add(M.dark, slab([[-1.02, -.5], [1.02, -.5], [1.02, .42], [.7, .62], [-.7, .62], [-1.02, .42]], .16).rotateX(-Math.PI / 2).translate(0, y - .3, z));
  for (const s of [-1, 1]) { add(M.hull2 ?? M.hull, slab([[-.62, -.3], [.62, -.3], [.62, .02], [.1, .3], [-.62, .16]], .12).rotateY(Math.PI / 2).translate(s * 1.13, y - .03, z)); add(M.lit, box(.03, .035, .8, s * 1.2, y - .12, z)); }
}

/* ---------- the designs ---------- */
const metal = () => flat('#aeb6c6', { metalness: .9, roughness: .26 }), dark = () => flat('#171b28', { roughness: .5, metalness: .5 });
const DESIGNS = {
  // Classic racer: needle nose, side intakes, swept wings with turned-up tips.
  comet(add, lights) {
    const M = { ...lights,
      metal: metal(), dark: dark(), glass: flat('#0e2c66', { roughness: .06, metalness: .9 }), trim: flat('#ff6a2b', { roughness: .3 }),
      hull: paint('#f1eff8', p => {
        p.band('#232a42', 0, 1, 0, .115); p.poly('#ff6a2b', [[.42, 0], [.5, 0], [.5, .2], [.475, .23], [.36, .115], [.3, 0]]); p.poly('#ff6a2b', [[.13, .36], [.2, .33], [.33, .72], [.33, .86], [.22, .86]]); p.poly('#232a42', [[.115, .38], [.13, .36], [.22, .86], [.195, .86]]); p.poly('#ffb547', [[.215, .345], [.23, .345], [.36, .74], [.345, .74]]);
        p.groove([[0, .22], [.5, .22]]); p.groove([[.12, .34], [.36, .3], [.5, .3]]); p.groove([[.115, 0], [.115, 1]], 4); p.groove([[.33, .3], [.38, .62], [.5, .62]]); p.groove([[.38, .62], [.38, 1]]); p.groove([[0, .74], [.5, .74]]); p.groove([[.25, .5], [.35, .5], [.35, .58], [.26, .58], [.25, .5]], 2); p.rivets(.14, .755, .48, .755, 16); p.rivets(.395, .64, .395, .97, 12); p.vents(.4, .8, .07, .12, 5); p.age();
      }, { size: 1024 }),
      wing: paint('#f1eff8', p => {
        p.band('#ff6a2b', .72, 1); p.band('#232a42', .68, .72); p.poly('#232a42', [[0, 0], [.09, 0], [.09, .68], [0, .68]]); p.poly('#ffb547', [[.09, 0], [.115, 0], [.115, .68], [.09, .68]]); p.groove([[.12, .34], [.5, .34]]); p.groove([[.2, 0], [.2, .7]]); p.groove([[.4, 0], [.4, 1]]); p.rivets(.13, .36, .48, .36, 14); p.text('7', .3, .5, 150, '#232a42', true, Math.PI / 2); p.age(.1);
      }),
      pod: paint('#f1eff8', p => { p.band('#ff6a2b', 0, .24); p.band('#232a42', .24, .29); p.band('#232a42', 0, 1, 0, .16); p.groove([[0, .5], [.5, .5]]); p.groove([[0, .78], [.5, .78]]); p.vents(.38, .56, .1, .16, 5); p.age(.1); }),
    };
    const hull = body([[-4.7, .025, .02, -.16, 2], [-4.35, .13, .075, -.14, 2], [-3.4, .31, .18, -.07, 2.1], [-2.3, .5, .32, .02, 2.2], [-1.2, .7, .44, .06, 2.4], [-.1, .84, .48, .04, 2.7], [.9, .88, .42, -.02, 3], [1.7, .78, .32, -.06, 3], [2.15, .6, .22, -.08, 2.8]]); add(M.hull, hull);
    add(M.glass, body([[-2.75, .03, .02, .27, 2], [-2.45, .2, .13, .31, 2], [-1.7, .34, .28, .4, 2], [-.9, .34, .29, .46, 2.1], [-.1, .24, .2, .48, 2.2], [.45, .1, .08, .47, 2]], { seg: 28, rings: 30 }));
    add(M.metal, ring(.36, .022, 0, 0, 0).scale(1, .88, 1).rotateX(-.12).translate(0, .4, -1.35));
    add(M.hull, body([[-.35, .09, .06, .56, 2], [.1, .2, .12, .54, 2.2], [.7, .26, .16, .46, 2.6], [1, .24, .12, .42, 2.6]], { seg: 24, rings: 16 }));
    for (const s of [1, -1]) {
      add(M.pod, body([[-1.25, .2, .22, .02, 3.2, 1], [-1.1, .235, .255, .02, 3.2, 1], [0, .27, .27, -.02, 3, 1], [1.2, .2, .2, -.08, 2.6, 1], [1.9, .08, .1, -.1, 2.2, 1]], { seg: 28, rings: 26, x: s * .86 })); add(M.dark, body([[-1.27, .155, .175, .02, 3.2, 1], [-1.255, .165, .185, .02, 3.2, 1]], { seg: 24, rings: 2, x: s * .86 })); add(M.dark, box(.02, .34, .1, s * .86, .02, -1.26));
      add(M.wing, wing([[.85, -.06, -.55, 2.15, .2], [1.45, -.1, .1, 1.7, .15], [2.05, -.06, .72, 1.28, .11], [2.36, .16, 1.08, .98, .09], [2.5, .62, 1.5, .62, .07]], s));
      add(M.trim, wing([[.24, -.08, -3.35, .74, .09], [.62, -.05, -3.02, .52, .07], [1, .02, -2.72, .3, .05]], s, 8)); add(M.lit, box(.03, .025, .5, s * 2.44, .4, 1.62, .5, 0, 0));
      engine(add, M, [s * 1.5, -.16, 1.75], .33, 2.1); add(M.lit, seam(hull, s > 0 ? .7 : .3, .16, .5));
    }
    bay(add, M, .5, 1.3); return { cell: [.5, 1.3], fires: [[1.5, -.16, 2.05, .24], [-1.5, -.16, 2.05, .24]] };
  },
  // Featherweight: twin prongs joined by a gull wing, with open air down the middle.
  kite(add, lights) {
    const M = { ...lights,
      metal: metal(), dark: dark(), glass: flat('#3a1a9c', { roughness: .06, metalness: .9 }), trim: flat('#4a35d6', { roughness: .3 }),
      hull: paint('#ffcb2e', p => { p.band('#2c2290', 0, .13); p.band('#fff6d8', .13, .155); p.band('#2c2290', 0, 1, 0, .16); p.poly('#2c2290', [[.3, .4], [.5, .34], [.5, .4], [.3, .5]]); p.poly('#fff6d8', [[.3, .53], [.5, .43], [.5, .45], [.3, .56]]); p.groove([[0, .3], [.5, .3]]); p.groove([[0, .62], [.5, .62]]); p.groove([[.16, .13], [.16, 1]], 4); p.groove([[.36, .62], [.36, .95]]); p.vents(.41, .7, .05, .12, 6); p.rivets(.18, .64, .48, .64, 12); p.age(.13); }, { size: 1024, rough: .3 }),
      wing: paint('#ffcb2e', p => { p.band('#2c2290', .82, 1); for (let i = 0; i < 10; i++) for (let j = 0; j < 2; j++) if ((i + j) % 2) p.band('#2c2290', .14 + i * .068, .14 + (i + 1) * .068, j * .055, (j + 1) * .055); else p.band('#fff6d8', .14 + i * .068, .14 + (i + 1) * .068, j * .055, (j + 1) * .055); p.groove([[.115, .14], [.115, .82]]); p.groove([[.12, .5], [.5, .5]]); p.groove([[.36, 0], [.36, .82]]); p.text('22', .24, .66, 120, '#2c2290', true, Math.PI / 2); p.age(.1); }, { rough: .3 }),
    };
    const pod = body([[-2.5, .03, .03, .06, 2], [-2.15, .22, .15, .08, 2.1], [-1.3, .42, .3, .12, 2.2], [-.3, .52, .36, .12, 2.4], [.8, .56, .32, .04, 2.8], [1.7, .5, .24, -.02, 2.8], [2.05, .36, .15, -.04, 2.6]]); add(M.hull, pod);
    add(M.glass, body([[-2.2, .03, .02, .2, 2], [-1.9, .18, .12, .25, 2], [-1.2, .29, .24, .36, 2], [-.5, .28, .23, .42, 2], [.2, .14, .11, .43, 2]], { seg: 28, rings: 26 }));
    for (const s of [1, -1]) {
      const prong = body([[-4.55, .02, .02, -.18, 2, 1], [-4.2, .1, .085, -.17, 2, 1], [-3.2, .19, .17, -.13, 2.2, 1], [-1.6, .25, .22, -.08, 2.4, 1], [0, .27, .24, -.08, 2.5, 1], [1.3, .25, .23, -.1, 2.3, 1], [1.7, .22, .21, -.1, 2, 1]], { x: s * 1.02 }); add(M.hull, prong);
      add(M.wing, wing([[.35, .08, -1.7, 2.5, .16], [.8, .0, -1.4, 2.5, .15], [1.4, .1, -.65, 2.05, .12], [2, .3, .3, 1.45, .09], [2.45, .34, 1.02, .92, .07], [2.62, .1, 1.5, .5, .05]], s, 28));
      add(M.trim, wing([[.98, -.06, .55, 1.15, .1], [1.08, .4, .95, .85, .08], [1.32, .84, 1.4, .5, .05]], s, 12));                       // tail fins
      add(M.lit, seam(prong, s > 0 ? .3 : .7, .1, .62)); add(M.lit, box(.02, .02, .7, s * 2.5, .36, 1.42, 0, s * -.24, 0));
      engine(add, { ...M, pod: M.hull }, [s * 1.02, -.1, 1.85], .23, .9);
    }
    for (const s of [1, -1]) add(M.trim, wing([[0, -.12, -3.75, .5, .08], [.55, -.13, -3.72, .48, .07], [1.02, -.16, -3.6, .44, .06], [1.5, -.12, -3.35, .28, .04]], s, 10));   // front foil
    bay(add, { ...M, hull2: M.trim }, .5, 1.25); return { cell: [.5, 1.25], fires: [[1.02, -.1, 2.15, .17], [-1.02, -.1, 2.15, .17]] };
  },
  // Armoured hauler: faceted plates, a ram on the nose, four engines.
  bulwark(add, lights) {
    const M = { ...lights,
      metal: metal(), dark: dark(), glass: flat('#0d5a52', { roughness: .08, metalness: .8, emissive: '#1fe0c0', emissiveIntensity: .35 }), trim: flat('#ffc42e', { roughness: .38 }),
      hull: paint('#5f76a3', p => { p.band('#33405f', 0, 1, 0, .19); p.band('#ffc42e', .2, .235); p.poly('#4d628c', [[.32, .24], [.5, .24], [.5, .72], [.32, .72]]); p.hazard(.32, .5, .86, .93, '#ffc42e', '#1b2030', 6); for (const v of [.2, .42, .6, .8]) p.groove([[0, v], [.5, v]], 5); p.groove([[.19, 0], [.19, 1]], 5); p.groove([[.32, .2], [.32, 1]], 5); for (const v of [.225, .44, .62, .82]) { p.rivets(.2, v, .31, v, 5); p.rivets(.335, v, .49, v, 6); } p.vents(.36, .64, .12, .12, 5); p.text('04', .255, .52, 84, '#ffc42e', true); p.age(.26); }, { size: 1024, rough: .46, metal: .5, bump: 2 }),
      plate: flat('#8397c0', { roughness: .42, metalness: .55 }), pod: paint('#465880', p => { p.band('#ffc42e', .06, .14); p.groove([[0, .4], [.5, .4]], 5); p.groove([[0, .7], [.5, .7]], 5); p.rivets(.02, .43, .48, .43, 14); p.age(.25); }, { rough: .46, metal: .5 }),
      wing: paint('#5f76a3', p => { p.band('#33405f', .8, 1); p.groove([[.12, 0], [.12, 1]], 5); p.groove([[.12, .4], [.5, .4]], 5); p.rivets(.14, .43, .48, .43, 10); p.age(.2); }, { rough: .46, metal: .5 }),
    };
    add(M.hull, body([[-3.7, .5, .13, -.2, 2, 1], [-3.35, .72, .24, -.14, 2, .9], [-2.2, .92, .42, .0, 2, .8], [-1, 1.04, .56, .08, 2, .7], [.3, 1.08, .56, .06, 2, .7], [1.4, 1.02, .42, -.02, 2, .75], [2.1, .84, .3, -.08, 2, .8]], { facet: 10 }));
    // ram: a blade across the nose on two struts
    add(M.trim, slab([[-1.35, -.12], [-1.1, -.24], [1.1, -.24], [1.35, -.12], [1.35, .1], [1.05, .2], [-1.05, .2], [-1.35, .1]], .2, .05).rotateX(-.25).translate(0, -.2, -4.02)); for (const s of [1, -1]) { add(M.dark, box(.16, .14, .7, s * .42, -.2, -3.65)); for (let i = 0; i < 3; i++) add(M.dark, box(.12, .34, .03, s * (.28 + i * .34), -.2, -4.14, -.25, 0, s * .6)); }
    add(M.glass, slab([[-.66, -.1], [.66, -.1], [.5, .13], [-.5, .13]], .1, .03).rotateX(-1.02).translate(0, .53, -1.78)); add(M.dark, slab([[-.76, -.16], [.76, -.16], [.58, .19], [-.58, .19]], .1, .03).rotateX(-1.02).translate(0, .5, -1.8));
    for (const s of [1, -1]) {
      // shoulder and flank armour, each standing a little off the hull with light in the gap
      add(M.plate, slab([[-1.5, -.24], [1.35, -.3], [1.1, .24], [-1.1, .28]], .1).rotateY(Math.PI / 2).rotateZ(s * .5).translate(s * 1.08, .32, -.5)); add(M.lit, box(.03, .03, 2.1, s * 1.16, .06, -.45));
      add(M.plate, slab([[-1, -.2], [.9, -.2], [.62, .2], [-.72, .2]], .1).rotateY(Math.PI / 2).rotateZ(s * -.32).translate(s * 1.06, -.16, -1.1)); add(M.trim, box(.12, .06, .5, s * 1.2, .44, .3, 0, 0, s * .5));
      for (const z of [-1.55, -.5, .45]) add(M.metal, new THREE.CylinderGeometry(.05, .05, .06, 6).rotateZ(Math.PI / 2 + s * .5).translate(s * 1.18, .34, z));
      // stub wings and tail are cut from flat plate, like the rest of it
      add(M.plate, slab([[.9, 1.35], [1.75, .75], [2.4, -.35], [2.4, -1.35], [.9, -1.6]].map(([a, b]) => [a * s, b]), .2, .05).rotateX(-Math.PI / 2).translate(0, -.16, 0)); add(M.trim, box(.1, .24, .96, s * 2.42, -.16, .86)); add(M.dark, slab([[1.3, .72], [1.72, .42], [2.1, -.2], [1.3, -.2]].map(([a, b]) => [a * s, b]), .04, .015).rotateX(-Math.PI / 2).translate(0, -.045, 0));
      add(M.plate, slab([[-.75, 0], [.55, 0], [.75, .78], [.2, .78]].map(([a, b]) => [-a, b]), .11, .035).rotateY(Math.PI / 2).rotateZ(s * -.3).translate(s * 2.28, -.1, 1.2)); add(M.trim, box(.12, .1, .5, s * 2.51, .62, 1.67, 0, 0, s * -.3));
      engine(add, M, [s * 1.72, -.22, 1.95], .33, 1.75); engine(add, M, [s * .55, -.2, 2.12], .19, 1.1);
      add(M.metal, new THREE.CylinderGeometry(.12, .14, .14, 14).rotateX(Math.PI / 2).translate(s * .56, .02, -3.36)); add(M.white, new THREE.CircleGeometry(.1, 16).rotateY(Math.PI).translate(s * .56, .02, -3.44));
    }
    bay(add, { ...M, hull2: M.plate }, .54, 1.3); return { cell: [.54, 1.3], fires: [[1.72, -.22, 2.25, .24], [-1.72, -.22, 2.25, .24], [.55, -.2, 2.42, .14], [-.55, -.2, 2.42, .14]] };
  },
  // Dark dart: long blade nose, wings swept forwards, charged coils on the engines.
  volt(add, lights) {
    const M = { ...lights,
      metal: flat('#8f96b8', { metalness: .95, roughness: .2 }), dark: dark(), glass: flat('#c2186e', { roughness: .05, metalness: .85, emissive: '#ff2f8e', emissiveIntensity: .1 }), trim: flat('#8a72ff', { roughness: .26, metalness: .4 }), own: glow('#37e6ff', 1.25),
      hull: paint('#6a5ad0', p => { p.band('#2a2358', 0, 1, 0, .2); p.poly('#b7a6ff', [[.2, .1], [.25, .1], [.4, .5], [.4, .62], [.2, .3]]); p.poly('#2a2358', [[.42, .3], [.5, .22], [.5, 1], [.42, 1]]); p.poly('#37e6ff', [[.412, .34], [.42, .32], [.42, .96], [.412, .96]]); p.groove([[.2, 0], [.2, 1]], 4); p.groove([[0, .34], [.41, .34]]); p.groove([[.2, .5], [.3, .56], [.41, .56]]); p.groove([[0, .76], [.41, .76]]); p.vents(.3, .8, .08, .12, 6); p.text('X', .29, .68, 90, '#37e6ff'); p.age(.12); }, { size: 1024, rough: .24, metal: .4 }),
      wing: paint('#6a5ad0', p => { p.band('#ff3d9a', .84, 1); p.band('#37e6ff', .8, .825); p.poly('#b7a6ff', [[.34, 0], [.5, 0], [.5, .74], [.4, .74]]); p.poly('#2a2358', [[0, 0], [.08, 0], [.12, .74], [0, .74]]); p.groove([[.1, .36], [.5, .36]]); p.groove([[.22, 0], [.25, .74]]); p.age(.1); }, { rough: .24, metal: .4 }),
    };
    const hull = body([[-5.1, .015, .015, -.12, 1.6, 1], [-4.5, .13, .07, -.1, 1.6, 1], [-3.3, .3, .17, -.04, 1.65, .9], [-2, .48, .3, .04, 1.7, .8], [-.9, .64, .4, .08, 1.8, .7], [.2, .74, .42, .05, 2, .65], [1.3, .76, .34, -.02, 2.3, .7], [2.1, .5, .2, -.06, 2.3, .8]]); add(M.hull, hull);
    add(M.glass, body([[-3, .015, .015, .16, 1.8], [-2.6, .14, .09, .21, 1.8], [-1.7, .25, .2, .34, 1.8], [-.8, .24, .2, .43, 1.8], [.1, .1, .08, .46, 1.8]], { seg: 28, rings: 28 }));
    for (const s of [1, -1]) {
      add(M.wing, wing([[.62, -.02, -.1, 1.85, .16], [1.25, .06, -.55, 1.45, .12], [1.9, .18, -1.12, 1.02, .08], [2.45, .34, -1.72, .55, .05]], s)); add(M.own, box(.025, .025, .62, s * 2.44, .35, -1.42));
      add(M.wing, wing([[.86, .18, .75, 1.3, .13], [1.1, .7, 1.1, 1.02, .09], [1.42, 1.32, 1.62, .55, .05]], s, 14)); add(M.own, box(.022, .022, .46, s * 1.41, 1.31, 1.92));                  // tall V tail
      add(M.trim, wing([[.2, -.06, -3.9, .8, .07], [.5, -.04, -3.95, .5, .05], [.86, .02, -4.1, .22, .03]], s, 8));
      add(M.own, seam(hull, s > 0 ? .715 : .285, .14, .66, .016)); engine(add, M, [s * 1.28, -.14, 1.85], .28, 2.5, 4);
    }
    bay(add, { ...M, hull2: M.trim }, .5, 1.3); return { cell: [.5, 1.3], fires: [[1.28, -.14, 2.15, .21], [-1.28, -.14, 2.15, .21]] };
  },
};

/* ---------- assembly ---------- */
// Everything that shares a material becomes one mesh, so a detailed ship costs only a handful of draws.
function fuse(list) {
  const n = list.map(g => g.index ? g.toNonIndexed() : g), total = n.reduce((s, g) => s + g.attributes.position.count, 0), out = new THREE.BufferGeometry();
  for (const [k, w] of [['position', 3], ['normal', 3], ['uv', 2]]) { const a = new Float32Array(total * w); let o = 0; for (const g of n) { if (g.attributes[k]) a.set(g.attributes[k].array, o); o += g.attributes.position.count * w; } out.setAttribute(k, new THREE.BufferAttribute(a, w)); }
  return out;
}
const WHITE = new THREE.Color('#ffffff');
export function createShip(kind = 'comet', environment = null) {
  const root = new THREE.Group(), parts = new Map(), lit = glow(HUE.cruise, 1.35), core = Object.assign(glow('#ffffff', 1), { map: THROAT }), white = glow('#fff6d8', 1.2), shared = { lit, core, white };
  const design = DESIGNS[kind] ?? DESIGNS.comet;
  const add = (m, g) => { if (!parts.has(m)) parts.set(m, []); parts.get(m).push(g); };
  const { cell: [cy, cz], fires } = design(add, shared);
  for (const [m, list] of parts) { const o = new THREE.Mesh(fuse(list), m); o.castShadow = !m.isMeshBasicMaterial; o.receiveShadow = !m.isMeshBasicMaterial; if (m.isMeshStandardMaterial && environment) { m.envMap = environment; m.envMapIntensity = .42; } root.add(o); }
  const flames = fires.map(([x, y, z, r]) => { const f = new THREE.Group(), outer = new THREE.Mesh(FLAME, flameMat()), inner = new THREE.Mesh(FLAME, flameMat()); outer.scale.set(r, r, 1); inner.scale.set(r * .55, r * .55, .6); f.add(outer, inner); f.position.set(x, y, z); root.add(f); return { f, outer, inner, r, len: 1 }; });
  const cell = createCell(); cell.root.scale.setScalar(.47); cell.root.position.set(0, cy, cz); root.add(cell.root);
  const shield = new THREE.Mesh(new THREE.SphereGeometry(1, 28, 18), glassMat(HUE.shield, 1.1)); shield.scale.set(3.3, 1.9, 4.3); shield.position.z = -1; shield.visible = false; root.add(shield);
  const tone = new THREE.Color();
  return {
    root, cell, shield,
    set(energy, mode, t, dead = false) {
      cell.set(energy, mode); cell.animate(t); tone.set(HUE[mode]); lit.color.copy(tone).multiplyScalar(dead ? .12 : 1.35); core.color.copy(tone).lerp(WHITE, .5).multiplyScalar(dead ? .1 : mode === 'boost' ? 1.6 : 1.15);
      const want = dead ? (Math.sin(t * 60) > .6 ? .5 : .02) : mode === 'boost' ? 3.6 : 1.9;
      for (const e of flames) { e.len += (want * (.94 + .12 * Math.sin(t * 47 + e.f.position.x)) - e.len) * .2; const k = .6 + e.r * 1.9; e.outer.scale.z = e.len * k; e.inner.scale.z = e.len * k * .62; for (const m of [e.outer.material, e.inner.material]) { m.uniforms.c.value.copy(tone); m.uniforms.t.value = t; m.uniforms.k.value = mode === 'boost' ? 1.6 : 1.5; } }
    },
  };
}
