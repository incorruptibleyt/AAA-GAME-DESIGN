// Tools shared by everything that is modelled: lofted surfaces, simple solids, painted panels, and the bend of the world.
import * as THREE from './lib/three.module.min.js';
import { BEND } from './cell.js';

// Curve the world away over the horizon. Applied to every material on the road so that nothing floats free of it.
export function bend(m) {
  if (m.userData.bent) return m; m.userData.bent = true;
  const before = m.onBeforeCompile;
  m.onBeforeCompile = (s, r) => {
    before?.call(m, s, r); s.uniforms.uBend = BEND;
    s.vertexShader = 'uniform vec2 uBend;\n' + s.vertexShader.replace('#include <project_vertex>', '#include <project_vertex>\n{ float q=mvPosition.z*mvPosition.z; mvPosition.y-=q*uBend.y; mvPosition.x+=q*uBend.x; gl_Position=projectionMatrix*mvPosition; }');
  };
  return m;
}
// A straight-sided tower or drum with n sides, flat-shaded when it has few.
export function prism(top, bottom, h, n, x = 0, y = 0, z = 0, turn = 0) { let g = new THREE.CylinderGeometry(top, bottom, h, n, 1); if (turn) g.rotateY(turn); if (n < 14) { g = g.toNonIndexed(); g.computeVertexNormals(); } return g.translate(x, y, z); }

/* ---------- geometry ---------- */
// Turns a closed surface the right way out, whichever way its faces were listed.
export function outward(g) {
  const p = g.attributes.position, i = g.index.array, at = k => [p.getX(k), p.getY(k), p.getZ(k)]; let v = 0;
  for (let k = 0; k < i.length; k += 3) { const [a, b, c] = [at(i[k]), at(i[k + 1]), at(i[k + 2])]; v += a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0]) + a[2] * (b[0] * c[1] - b[1] * c[0]); }
  if (v < 0) for (let k = 0; k < i.length; k += 3) { const t = i[k]; i[k] = i[k + 1]; i[k + 1] = t; }
  return g;
}
// Smooth curve through (x, y) points that never overshoots them.
export function curve(xs, ys) {
  const n = xs.length, d = [], m = []; for (let i = 0; i < n - 1; i++) d.push((ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i] || 1e-6));
  for (let i = 0; i < n; i++) m.push(i === 0 ? d[0] : i === n - 1 ? d[n - 2] : d[i - 1] * d[i] <= 0 ? 0 : 2 / (1 / d[i - 1] + 1 / d[i]));
  return x => { let i = 0; while (i < n - 2 && x > xs[i + 1]) i++; const h = xs[i + 1] - xs[i], t = Math.min(1, Math.max(0, (x - xs[i]) / h)), u = 1 - t; return ys[i] * (1 + 2 * t) * u * u + ys[i + 1] * t * t * (3 - 2 * t) + h * (m[i] * t * u * u - m[i + 1] * t * t * u); };
}
// Skins a grid of points (rows x columns, last column repeating the first) and closes both ends.
export function skin(rows, cols, point, facet) {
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
export function body(S, { seg = 40, rings = 56, x = 0, facet = 0 } = {}) {
  const t = S.map((_, i) => i), f = [0, 1, 2, 3, 4, 5].map(k => curve(t, S.map(s => s[k] ?? [0, 0, 0, 0, 2.3, .75][k]))), sp = (v, n) => Math.sign(v) * Math.abs(v) ** (2 / n);
  const line = facet ? (q, k) => S[Math.round(q)][k] ?? [0, 0, 0, 0, 2.3, .75][k] : (q, k) => f[k](q), rows = facet ? S.length - 1 : rings, cols = facet || seg;
  const at = (v, u) => { const q = v * (S.length - 1), a = -Math.PI / 2 - (u + (facet ? .5 / facet : 0)) * Math.PI * 2, n = facet ? 2 : line(q, 4), s = Math.sin(a), k = facet ? 1 / Math.cos(Math.PI / facet) : 1; return [x + line(q, 1) * sp(Math.cos(a), n) * k, line(q, 3) + line(q, 2) * sp(s, n) * k * (s < 0 ? line(q, 5) : 1), line(q, 0)]; };
  const g = skin(rows, cols, at, facet); g.at = at; return g;
}
// A wing from root to tip. Each section: [x, y, leading edge z, chord, thickness]. side: 1 right, -1 left.
export function wing(S, side = 1, spans = 22) {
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
export const seam = (g, u, v0, v1, r = .018, lift = 1.012) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(Array.from({ length: 22 }, (_, i) => { const p = g.at(v0 + (v1 - v0) * i / 21, u), y = g.at(v0 + (v1 - v0) * i / 21, 0)[1]; return new THREE.Vector3(p[0] * lift, y + (p[1] - y) * lift, p[2]); })), 44, r, 5);
export const slab = (pts, d, b = .03) => new THREE.ExtrudeGeometry(new THREE.Shape(pts.map(p => new THREE.Vector2(...p))), { depth: d - b * 2, bevelThickness: b, bevelSize: b, bevelSegments: 2, steps: 1 }).translate(0, 0, -d / 2 + b);
export const box = (w, h, d, x, y, z, rx = 0, ry = 0, rz = 0) => new THREE.BoxGeometry(w, h, d).applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz)).setPosition(x, y, z));
export const ring = (r, t, x, y, z, seg = 28) => new THREE.TorusGeometry(r, t, 8, seg).translate(x, y, z);
export const lathe = (pts, x, y, z, seg = 30) => new THREE.LatheGeometry(pts.map(p => new THREE.Vector2(...p)), seg).rotateX(Math.PI / 2).translate(x, y, z);
export const both = f => [f(1), f(-1)].flat();

/* ---------- paint ---------- */
// One canvas for colour, one for the panel grooves. `sym` draws on both sides of the ship at once.
const desk = [0, 1].map(() => Object.assign(document.createElement('canvas'), { width: 1024, height: 1024 }));      // two sheets, used for every painting
export const tidy = () => { for (const c of desk) c.width = c.height = 1; };      // give their memory back
export function paint(base, draw, { rough = .34, metal = .25, bump = 1.1, size = 512, upright = false, shine = 0 } = {}) {
  const w = 1024, h = 1024;   // painted large, then stored smaller to spare a phone's memory
  const [c, b] = desk.map(d => { d.width = w; d.height = h; return d.getContext('2d'); });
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
  draw(P); const tex = (ctx, srgb, px) => { const o = Object.assign(document.createElement('canvas'), { width: px, height: px }), x = o.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(ctx.canvas, 0, 0, px, px); const t = new THREE.CanvasTexture(o); t.flipY = upright; t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };
  const map = tex(c, true, size); return new THREE.MeshStandardMaterial({ map, bumpMap: tex(b, false, size / 2), bumpScale: bump, roughness: rough, metalness: metal, ...(shine && { emissiveMap: map, emissive: '#ffffff', emissiveIntensity: shine }) });
}
export const flat = (color, o) => new THREE.MeshStandardMaterial({ color, roughness: .45, metalness: .3, ...o });

/* ---------- joining ---------- */
// Everything that shares a material becomes one mesh, so a detailed ship costs only a handful of draws.
export function fuse(list) {
  const n = list.map(g => g.index ? g.toNonIndexed() : g), total = n.reduce((s, g) => s + g.attributes.position.count, 0), out = new THREE.BufferGeometry();
  for (const [k, w] of [['position', 3], ['normal', 3], ['uv', 2]]) { const a = new Float32Array(total * w); let o = 0; for (const g of n) { if (g.attributes[k]) a.set(g.attributes[k].array, o); o += g.attributes.position.count * w; } out.setAttribute(k, new THREE.BufferAttribute(a, w)); }
  return out;
}
