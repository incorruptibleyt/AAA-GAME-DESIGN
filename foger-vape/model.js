// Procedural three.js model of the device in the reference video.
// All geometry is in millimetres. +Y up, +Z the plain gradient side, -Z the logo side,
// -X the screen, +X the pod. Main dimensions were solved from the video frames.
import * as THREE from 'three';

export const DIM = {
  H: 80, xl: -30.8, xr: -5.2, zb: 12.5, chamferTop: 6, chamferBottom: 5.5, chamferX: 5.2,
  px: 5.4, rx: 15.7, rz: 14.8, n: 2.4, baseTop: 35.6, bandBottom: 70.1, rim: 82.2, top: 98,
};
const D = DIM;
const SEG = 112;

/* ---------- geometry helpers ---------- */

const spow = (v, e) => Math.sign(v) * Math.abs(v) ** e;

// One closed superellipse ring around the pod axis.
function ring(y, rx, rz, n = D.n, cx = D.px, seg = SEG) {
  const out = [];
  for (let i = 0; i < seg; i++) {
    const t = (i / seg) * Math.PI * 2;
    out.push([cx + rx * spow(Math.cos(t), 2 / n), y, rz * spow(Math.sin(t), 2 / n)]);
  }
  return out;
}
const podRing = (y, inset = 0) => ring(y, D.rx - inset, D.rz - inset);

// Skin a stack of rings, bottom to top. skip(i, j) leaves a quad out, which is how real holes are cut.
function loft(rings, { capTop = false, capBottom = false, skip = null } = {}) {
  const N = rings[0].length, pos = [], uv = [], idx = [];
  for (const r of rings) for (const p of r) { pos.push(...p); uv.push((p[0] + 40) / 80, p[1] / D.H); }
  for (let i = 0; i < rings.length - 1; i++) for (let j = 0; j < N; j++) {
    if (skip && skip(i, j)) continue;
    const k = (j + 1) % N, a = i * N + j, b = i * N + k, c = a + N, d = b + N;
    idx.push(a, c, b, b, c, d);
  }
  const cap = (r, up) => {
    const o = pos.length / 3, m = [0, 0, 0];
    for (const p of r) { pos.push(...p); uv.push((p[0] + 40) / 80, p[1] / D.H); for (let q = 0; q < 3; q++) m[q] += p[q] / N; }
    pos.push(...m); uv.push((m[0] + 40) / 80, m[1] / D.H);
    for (let j = 0; j < N; j++) { const k = (j + 1) % N; up ? idx.push(o + j, o + N, o + k) : idx.push(o + j, o + k, o + N); }
  };
  if (capBottom) cap(rings[0], false);
  if (capTop) cap(rings.at(-1), true);
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx); g.computeVertexNormals();
  return g;
}

// Flat horizontal face from an outline, with optional holes.
function flat(outline, y, up, holes = []) {
  const v = a => a.map(p => new THREE.Vector2(p[0], p[2]));
  const contour = v(outline), hs = holes.map(v);
  if (THREE.ShapeUtils.isClockWise(contour)) contour.reverse();
  for (const h of hs) if (!THREE.ShapeUtils.isClockWise(h)) h.reverse();
  const tris = THREE.ShapeUtils.triangulateShape(contour, hs), all = [contour, ...hs].flat();
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(all.flatMap(p => [p.x, y, p.y]), 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(all.flatMap(() => [0, up ? 1 : -1, 0]), 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(all.flatMap(p => [(p.x + 40) / 80, y / D.H]), 2));
  g.setIndex(tris.flatMap(t => up ? [t[0], t[2], t[1]] : t));
  return g;
}

// Walls and floor of a rectangular slot.
function slot(corners, dir, depth) {
  const c = corners.map(p => new THREE.Vector3(...p)), f = c.map(p => p.clone().addScaledVector(dir, depth)), pos = [];
  const quad = (a, b, d, e) => { for (const p of [a, b, d, a, d, e]) pos.push(p.x, p.y, p.z); };
  for (let i = 0; i < 4; i++) quad(c[i], c[(i + 1) % 4], f[(i + 1) % 4], f[i]);
  quad(...f);
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.computeVertexNormals();
  return g;
}

// Close a convex ring by zipping its two sides together from top to bottom. A fan or ear-clip would run
// long sliver triangles through the middle of the face, which show up as pinholes.
function zipLid(g, r) {
  const N = r.length, o = g.attributes.position.count, idx = [...g.index.array];
  const pos = [...g.attributes.position.array], nor = [...g.attributes.normal.array], uv = [...g.attributes.uv.array];
  for (const p of r) { pos.push(...p); nor.push(0, 1, 0); uv.push(0, 0); }
  const z = i => r[(i + N) % N][2], tri = (a, b, c) => {
    const [p, q, s] = [a, b, c].map(i => r[(i + N) % N]), up = (q[2] - p[2]) * (s[0] - p[0]) - (q[0] - p[0]) * (s[2] - p[2]) > 0;
    idx.push(...(up ? [a, b, c] : [a, c, b]).map(i => o + (i + N) % N));
  };
  let a = 0; for (let i = 1; i < N; i++) if (z(i) < z(a)) a = i;
  let b = a - 1; // the two chains walk away from the topmost edge
  while (a + 1 < b + N) {
    if (z(a + 1) < z(b - 1)) { tri(a, a + 1, b); a++; } else { tri(a, b, b - 1); b--; }
  }
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
}

function roundedPoly(pts, radii) {
  const s = new THREE.Shape(), n = pts.length, v = pts.map(p => new THREE.Vector2(...p));
  for (let i = 0; i < n; i++) {
    const p = v[i], a = v[(i + n - 1) % n].clone().sub(p).setLength(radii[i]).add(p), b = v[(i + 1) % n].clone().sub(p).setLength(radii[i]).add(p);
    i ? s.lineTo(a.x, a.y) : s.moveTo(a.x, a.y);
    s.quadraticCurveTo(p.x, p.y, b.x, b.y);
  }
  s.closePath();
  return s;
}

// A patch that hugs the pod's front (+1) or back (-1) wall, for printed text.
function podPatch(w, y0, y1, side) {
  const g = new THREE.PlaneGeometry(1, 1, 24, 1), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i) * w * side, y = y0 + (p.getY(i) + .5) * (y1 - y0);
    const z = (D.rz + .06) * (1 - Math.abs(x / D.rx) ** D.n) ** (1 / D.n);
    p.setXYZ(i, D.px + x, y, z * side);
  }
  g.computeVertexNormals();
  return g;
}

/* ---------- battery outline ---------- */

const SLOT_Z = 3.2, SCREEN_Z = 10.2;
const leftZ = (() => {
  const s = [];
  for (let i = 0; i <= 18; i++) s.push(D.zb * Math.sin((i / 18) * Math.PI / 2));
  s.push(SLOT_Z, SCREEN_Z);
  const h = [...new Set(s)].sort((a, b) => b - a);
  return [...h, ...h.slice(0, -1).reverse().map(z => -z)];
})();
const bulge = (z, A, zb = D.zb) => A * (1 - Math.max(0, 1 - (Math.min(Math.abs(z), zb) / zb) ** 3) ** (1 / 3));

// dx: how far the chamfer has pushed the screen face in; e: edge roundover inset.
function batteryOutline(y, dx = 0, e = 0) {
  const out = [], zb = D.zb - e, A = 4.6 + 1.2 * dx / D.chamferX, r = .7;
  const gap = .35 + e * .25, rx = D.rx + gap, rz = D.rz + gap, zt = zb - r;
  for (let i = 0; i <= 30; i++) {
    const z = zt * Math.sin((i / 30 - .5) * Math.PI);
    out.push([Math.min(D.px - rx * Math.max(0, 1 - (Math.abs(z) / rz) ** D.n) ** (1 / D.n), D.xr - e), y, z]);
  }
  const tip = out.at(-1)[0];
  const round = s => [.3, .6, .85, 1].map(t => [tip - r * (1 - Math.cos(t * Math.PI / 2)), y, s * (zt + r * Math.sin(t * Math.PI / 2))]);
  const L0 = D.xl + dx + e + A;
  out.push(...round(1));
  for (let i = 1; i < 6; i++) out.push([THREE.MathUtils.lerp(tip - r, L0, i / 6), y, zb]);
  for (const z of leftZ) out.push([D.xl + dx + e + bulge(z, A), y, z * zb / D.zb]);
  for (let i = 5; i > 0; i--) out.push([THREE.MathUtils.lerp(tip - r, L0, i / 6), y, -zb]);
  out.push(...round(-1).reverse());
  return out;
}
const chamferAt = y => {
  const t = Math.max((y - (D.H - D.chamferTop)) / D.chamferTop, 0), b = Math.max((D.chamferBottom - y) / D.chamferBottom, 0);
  return D.chamferX * (t + .85 * b);
};

/* ---------- textures ---------- */

function canvas(w, h, draw) {
  const c = Object.assign(document.createElement('canvas'), { width: w, height: h });
  draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return t;
}
const rng = seed => () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };

const gradientTexture = () => canvas(16, 512, (c, w, h) => {
  const g = c.createLinearGradient(0, 0, 0, h);
  for (const [p, col] of [[0, '#f6f5fa'], [.26, '#f0f3f5'], [.42, '#c4e8d6'], [.58, '#74d3a5'], [.74, '#46c088'], [1, '#3cb87c']]) g.addColorStop(p, col);
  c.fillStyle = g; c.fillRect(0, 0, w, h);
});

// The wordmark, drawn as strokes: wide, slanted, square-shouldered letters.
function wordmark(c, x, y, w, h, col, lw) {
  const adv = w / 5, k = adv * .8;
  c.save(); c.strokeStyle = col; c.lineWidth = lw; c.lineJoin = 'round'; c.lineCap = 'butt';
  c.transform(1, 0, -.3, 1, x + h * .3, y);
  const P = (i, pts, close) => { c.beginPath(); pts.forEach(([a, b], j) => c[j ? 'lineTo' : 'moveTo'](i * adv + a * k, b * h)); if (close) c.closePath(); c.stroke(); };
  P(0, [[1, 0], [.2, 0], [.06, .1], [.06, 1.08]]); P(0, [[.06, .52], [.86, .52]]);
  P(1, [[.2, 0], [.86, 0], [1, .14], [1, .86], [.86, 1], [.2, 1], [.06, .86], [.06, .14]], true);
  P(2, [[1.02, 0], [.2, 0], [.06, .14], [.06, .86], [.2, 1], [1, 1], [1, .5], [.5, .5]]);
  P(3, [[1.02, 0], [.2, 0], [.06, .14], [.06, .86], [.2, 1], [1.02, 1]]); P(3, [[.06, .5], [.94, .5]]);
  P(4, [[.06, 1.08], [.06, 0], [.88, 0], [1, .12], [1, .44], [.88, .56], [.34, .56]]); P(4, [[.6, .56], [1, 1.06]]);
  c.restore();
}

const logoTexture = () => canvas(2048, 340, (c, w, h) => {
  const r = rng(77), mid = h * .5;
  c.fillStyle = '#f7f6fc'; c.strokeStyle = '#f7f6fc';
  // Brush stroke: many horizontal bristles with ragged ends, dry on the trailing side.
  for (let i = 0; i < 260; i++) {
    const v = i / 259, y = 16 + v * (h - 32), e = Math.sqrt(1 - Math.abs(v * 2 - 1) ** 2.4);
    const x0 = w * (.02 + .16 * (1 - e)) + r() * 100 + (v > .72 ? 260 * (v - .72) : 0), x1 = w * (.985 - .3 * (1 - e)) - r() * 90 - (v > .6 ? 700 * (v - .6) : 0);
    c.lineWidth = 1.2 + r() * 2.2; c.globalAlpha = .75 + r() * .25;
    c.beginPath(); c.moveTo(x0, y);
    for (let x = x0; x < x1; x += 70) c.lineTo(x, y + Math.sin(x * .004 + v) * 5 + (r() - .5) * 1.4);
    c.stroke();
  }
  c.globalAlpha = 1;
  c.beginPath(); c.ellipse(w * .47, mid - 14, w * .4, h * .3, 0, 0, 7); c.fill();
  c.globalCompositeOperation = 'destination-out';
  for (let i = 0; i < 230; i++) {
    const x = r() * w * .85, low = r() > .3, y = low ? h * (.74 + r() * .24) : h * (.04 + r() * .12);
    c.globalAlpha = .4 + r() * .6; c.fillRect(x, y, 20 + r() * 170, 1 + r() * 3.4);
  }
  c.globalAlpha = 1; c.globalCompositeOperation = 'source-over';
  wordmark(c, w * .19, h * .3, w * .575, h * .37, '#1d6f63', 17);
});
const podLogoTexture = () => canvas(1024, 200, (c, w, h) => wordmark(c, 24, 26, w - 90, h - 62, '#ffe9f8', 25));
const podBackTexture = () => canvas(1024, 256, (c, w) => {
  c.fillStyle = 'rgba(255,214,240,.62)'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.font = '700 96px Arial, Helvetica, sans-serif';
  c.fillText('REPLACEMENT', w / 2, 74, w - 40); c.fillText('CARTRIDGE', w / 2, 186, w - 240);
});

/* ---------- screen ----------
   Laid out on a 480 x 1500 grid measured from straightened photos of the real display. */
const SW = 480, SH = 1500, SY0 = D.chamferBottom + .1, SY1 = D.H - D.chamferTop - .4;
const BTN = { x: 240, y: 110, w: 80, h: 50, r: 30 }, PORT = { x: 238, y: 1408, w: 112, h: 34 };
const boxDist = (x, y, b, r) => { const a = Math.abs(x - b.x) - b.w + r, c = Math.abs(y - b.y) - b.h + r; return Math.hypot(Math.max(a, 0), Math.max(c, 0)) + Math.min(Math.max(a, c), 0) - r; };

const screenFace = () => canvas(SW, SH, c => {
  c.fillStyle = '#121217'; c.fillRect(0, 0, SW, SH);
  c.strokeStyle = '#000'; c.lineWidth = 7; c.lineCap = 'round'; c.beginPath(); // hinge groove round the button
  c.moveTo(166, 232); c.lineTo(166, 176); c.arcTo(137, 160, 137, 120, 40); c.arcTo(137, 46, 200, 46, 46); c.lineTo(280, 46); c.arcTo(343, 46, 343, 110, 46); c.arcTo(343, 160, 316, 176, 40); c.lineTo(316, 232); c.stroke();
  const pill = (w, h, col) => { c.fillStyle = col; c.beginPath(); c.roundRect(PORT.x - w, PORT.y - h, w * 2, h * 2, h); c.fill(); };
  pill(PORT.w, PORT.h, '#15151a'); pill(PORT.w - 10, PORT.h - 10, '#000'); pill(74, 7, '#34343a');
});

// Normal map for the moulded detail: the button's hinge groove and the lip of the charging port.
const screenRelief = () => {
  const groove = d => -Math.exp(-((d / 5) ** 2));
  const height = (x, y) => {
    let h = 0;
    if (y < 260) {
      const ring = boxDist(x, y, { ...BTN, w: 103, h: 64 }, 46), inGap = y > 160 && x > 176 && x < 304;
      h += inGap ? 0 : groove(ring);
      for (const lx of [166, 316]) h += groove(Math.hypot(x - lx, y - Math.min(Math.max(y, 176), 232)));
    } else if (y > 1340) h -= 3 / (1 + Math.exp((boxDist(x, y, PORT, PORT.h) + 6) / 2.5));
    return h;
  };
  const t = canvas(SW, SH, c => {
    const im = c.createImageData(SW, SH), q = im.data;
    for (let y = 0; y < SH; y++) for (let x = 0; x < SW; x++) {
      const k = (y * SW + x) * 4, busy = y < 260 || y > 1340;
      const gx = busy ? (height(x + 1, y) - height(x - 1, y)) * 3.6 : 0, gy = busy ? (height(x, y + 1) - height(x, y - 1)) * 3.6 : 0, l = Math.hypot(gx, gy, 1);
      q[k] = 127.5 - 127.5 * gx / l; q[k + 1] = 127.5 + 127.5 * gy / l; q[k + 2] = 127.5 + 127.5 / l; q[k + 3] = 255;
    }
    c.putImageData(im, 0, 0);
  });
  t.colorSpace = THREE.NoColorSpace;
  return t;
};

// Seven-segment digits with the wide gaps and pointed ends of the real display.
const DIGITS = ['abcdef', 'bc', 'abged', 'abgcd', 'fgbc', 'afgcd', 'afgedc', 'abc', 'abcdefg', 'abcdfg'];
function digit(c, n, x, y, w, h) {
  const seg = { a: [.5, 0, 0], g: [.5, .5, 0], d: [.5, 1, 0], f: [0, .27, 1], b: [1, .27, 1], e: [0, .73, 1], c: [1, .73, 1] };
  for (const k of DIGITS[n]) {
    const [u, v, up] = seg[k], L = up ? h * .19 : w * .33, t = 10.5;
    c.save(); c.translate(x + u * w, y + v * h); if (up) c.rotate(Math.PI / 2);
    c.beginPath(); c.moveTo(-L, 0); c.lineTo(-L + 9, -t); c.lineTo(L - 9, -t); c.lineTo(L, 0); c.lineTo(L - 9, t); c.lineTo(-L + 9, t); c.closePath(); c.fill(); c.restore();
  }
}

// state: mode 'NORM' | 'BOOST', bars 0-4, count (upper number), value (lower number), labels / digits: shown or not
function drawDisplay(c, { mode, bars, count, value, labels = true, digits = true }) {
  c.shadowBlur = 0; c.fillStyle = '#000'; c.fillRect(0, 0, SW, SH);
  c.textAlign = 'center'; c.textBaseline = 'middle'; c.font = '700 40px Arial, Helvetica, sans-serif';
  const glow = (col, b) => { c.shadowColor = col; c.shadowBlur = b; };
  if (labels) for (const [name, y, col] of [['BOOST', 600, '#ff0f3a'], ['NORM', 700, '#0fe56c']]) {
    if (name !== mode) continue;
    glow(col, 16); c.fillStyle = col; c.beginPath(); c.roundRect(117, y - 35, 238, 70, 9); c.fill();
    glow('transparent', 0); c.fillStyle = '#04100a'; c.save(); c.translate(236, y + 2); c.scale((name === 'NORM' ? 164 : 184) / c.measureText(name).width, .84); c.fillText(name, 0, 0); c.restore();
  }
  glow('#6a6cff', 12); c.strokeStyle = '#9a9cff'; c.lineWidth = 8; c.beginPath(); c.roundRect(118, 776, 234, 296, 30); c.stroke();
  ['#0cf07c', '#06d6ea', '#f208f6', '#ff1238'].forEach((col, i) => {
    if (i >= bars) return;
    const y = 1014 - i * 60, g = c.createLinearGradient(143, 0, 327, 0), hot = ['#5affb4', '#4aeeff', '#ff3cff', '#ff5560'][i];
    for (const [p, k] of [[0, col], [.3, hot], [.5, col], [.7, hot], [1, col]]) g.addColorStop(p, k);
    glow(col, 20); c.fillStyle = g; c.beginPath(); c.roundRect(143, y - 18, 184, 36, 18); c.fill();
  });
  if (!digits) return;
  glow('#7f86ff', 16); c.fillStyle = '#f4f4ff';
  String(count).split('').reverse().forEach((n, i) => digit(c, +n, 284 - i * 98, 409, 68, 108));
  const [a, b] = value.toFixed(1).split('.');
  digit(c, +a.at(-1), 120, 1122, 68, 120); digit(c, +b, 281, 1122, 68, 120);
  c.beginPath(); c.roundRect(225, 1233, 18, 18, 4); c.fill();
}

/* ---------- materials ---------- */

export function createMaterials() {
  const grad = gradientTexture(), P = o => new THREE.MeshPhysicalMaterial(o);
  const clear = { roughness: .035, thickness: 1.6, ior: 1.36, side: THREE.DoubleSide, specularIntensity: 1, clearcoat: 1, clearcoatRoughness: .02 };
  const decal = map => P({ map, transparent: true, roughness: .55, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2, depthWrite: false });
  const M = {
    shell: P({ map: grad, roughness: .3, clearcoat: .55, clearcoatRoughness: .18 }),
    panel: P({ map: grad, roughness: .52, sheen: .15 }),
    slot: P({ color: '#3d3a4c', roughness: .75, side: THREE.DoubleSide }),
    screen: P({ color: '#ffffff', map: screenFace(), normalMap: screenRelief(), roughness: .09, specularIntensity: .8, emissive: '#ffffff', emissiveIntensity: 0 }),
    button: P({ color: '#15151a', roughness: .16, specularIntensity: .9 }),
    logo: decal(logoTexture()), podLogo: decal(podLogoTexture()), podBack: decal(podBackTexture()),
    base: P({ color: '#ee5aa4', emissive: '#6a1040', emissiveIntensity: .35, roughness: .38, clearcoat: 1, clearcoatRoughness: .08 }),
    band: P({ color: '#ea2c86', roughness: .42, clearcoat: .4 }),
    disc: P({ color: '#ffe3da', roughness: .3, clearcoat: .5, clearcoatRoughness: .1 }),
    floor: P({ color: '#a8486f', roughness: .3, clearcoat: .6 }),
    core: P({ color: '#22060f', specularIntensity: .6, roughness: .22, clearcoat: 1, clearcoatRoughness: .06 }),
    collar: P({ color: '#5e1030', roughness: .15, clearcoat: 1 }),
    airway: P({ color: '#f2669c', emissive: '#7a1f45', emissiveIntensity: .55, roughness: .16, clearcoat: 1, clearcoatRoughness: .05, side: THREE.DoubleSide }),
    gap: P({ color: '#54162f', roughness: .3, clearcoat: 1 }),
    dark: P({ color: '#14060c', roughness: .7, side: THREE.DoubleSide }),
    plate: P({ color: '#e7a7dd', roughness: .5 }),
    // Slightly milky: a share of diffuse pink stops it going black in front of a dark table.
    // The tank wall is deeply tinted, the mouthpiece much clearer.
    glass: P({ ...clear, color: '#f58fae', emissive: '#4a1226', emissiveIntensity: .5, transmission: .84, attenuationColor: '#ff5f92', attenuationDistance: 5 }),
    mouth: P({ ...clear, color: '#ffb9cb', emissive: '#4a1a28', emissiveIntensity: .4, transmission: .9, attenuationColor: '#ff6a98', attenuationDistance: 9 }),
  };
  // Depth offset: stops edge-on triangles on the pod's silhouette bleeding through the panel in front of them.
  for (const k in M) if (k !== 'panel' && k !== 'screen' && k !== 'button' && !M[k].polygonOffset) Object.assign(M[k], { polygonOffset: true, polygonOffsetFactor: 2, polygonOffsetUnits: 1 });
  return M;
}

// The disc is glossy and mirrors the mouthpiece. The reflection is solved in the shader as a ray against a box.
function reflectMouthpiece(m) {
  m.onBeforeCompile = s => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vObj;varying vec3 vCam;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvObj=position;vCam=(inverse(modelMatrix)*vec4(cameraPosition,1.)).xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vObj;varying vec3 vCam;')
      .replace('#include <color_fragment>', `#include <color_fragment>
      { vec3 d=normalize(vObj-vCam); d.y=abs(d.y)+1e-4; d+=1e-5;
        vec3 lo=vec3(${(D.px - 10.6).toFixed(2)},81.,-4.),hi=vec3(${(D.px + 10.6).toFixed(2)},97.,4.);
        vec3 a=(lo-vObj)/d,b=(hi-vObj)/d,mn=min(a,b),mx=max(a,b);
        float t0=max(max(mn.x,mn.y),mn.z),t1=min(min(mx.x,mx.y),mx.z);
        float len=max(t1-max(t0,0.),0.),mid=1.-smoothstep(3.4,4.2,abs((vObj+d*max(t0,0.)).x-${D.px.toFixed(2)}));
        diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.66,.035,.22),smoothstep(0.,1.4,len)*(.5+.38*mid)); }`);
  };
  return m;
}

// LEDs should keep their pure colour, so their light is added after the scene's tone mapping.
function pureLight(m) {
  m.onBeforeCompile = s => {
    s.fragmentShader = s.fragmentShader.replace('#include <tonemapping_fragment>', 'gl_FragColor.rgb=max(gl_FragColor.rgb-totalEmissiveRadiance,0.);\n#include <tonemapping_fragment>\ngl_FragColor.rgb+=totalEmissiveRadiance;');
  };
}

/* ---------- assembly ---------- */

export function createDevice({ shaderEffects = true } = {}) {
  const M = createMaterials();
  if (shaderEffects) { reflectMouthpiece(M.disc); pureLight(M.screen); }
  const root = new THREE.Group(), battery = new THREE.Group(), pod = new THREE.Group();
  root.name = 'device'; battery.name = 'battery'; pod.name = 'pod';
  root.add(battery, pod);
  const add = (parent, name, geo, mat, shadow = true) => {
    const m = new THREE.Mesh(geo, mat); m.name = name; m.castShadow = shadow; m.receiveShadow = true; parent.add(m); return m;
  };

  /* battery shell, with the lanyard slot cut through the top chamfer */
  const sy = [77, 78.3], hc = D.H - D.chamferTop;
  const ys = [.5, 1.2, 2.5, 4, 5.2, 5.5, 5.8, 9, 20, 40, 60, hc - 3, hc - .3, hc, hc + .3, 75.6, sy[0], sy[1], 79, 79.5];
  const rings = [batteryOutline(0, chamferAt(0), .6), batteryOutline(.17, chamferAt(.17), .2), ...ys.map(y => batteryOutline(y, chamferAt(y))),
    batteryOutline(79.83, chamferAt(79.83), .2), batteryOutline(D.H, chamferAt(D.H), .6)];
  const slotRow = 2 + ys.indexOf(sy[0]), N = rings[0].length;
  add(battery, 'shell', loft(rings, {
    skip: (i, j) => { const a = rings[i][j], b = rings[i][(j + 1) % N]; return i === slotRow && a[0] < -15 && Math.abs(a[2]) < SLOT_Z + .01 && Math.abs(b[2]) < SLOT_Z + .01; },
  }), M.shell);
  const sx = [-23.5, -21.9], topSlot = [[sx[0], D.H, -SLOT_Z], [sx[1], D.H, -SLOT_Z], [sx[1], D.H, SLOT_Z], [sx[0], D.H, SLOT_Z]];
  add(battery, 'top', flat(rings.at(-1), D.H, true, [topSlot]), M.shell);
  add(battery, 'bottom', flat(rings[0], 0, false), M.shell);
  add(battery, 'slot-top', slot(topSlot, new THREE.Vector3(0, -1, 0), 1.8), M.slot, false);
  const cx = y => D.xl + chamferAt(y) + bulge(SLOT_Z, 5.6);
  add(battery, 'slot-face', slot([[cx(sy[0]), sy[0], -SLOT_Z], [cx(sy[1]), sy[1], -SLOT_Z], [cx(sy[1]), sy[1], SLOT_Z], [cx(sy[0]), sy[0], SLOT_Z]],
    new THREE.Vector3(.76, -.65, 0), 1.8), M.slot, false);

  let button;
  /* screen: a sheet of black glass following the curved face */
  {
    const g = new THREE.PlaneGeometry(1, 1, 40, 40), p = g.attributes.position, u = g.attributes.uv, R = 1.7, len = SY1 - SY0;
    for (let i = 0; i < p.count; i++) {
      // rows bunch up near the ends so the corners come out round
      const t = p.getY(i) * 2, d = (1 - Math.abs(t)) ** 2 * len / 2, y = (SY0 + SY1) / 2 + Math.sign(t) * (len / 2 - d);
      const inset = d < R ? R - Math.sqrt(R * R - (R - d) ** 2) : 0, z = p.getX(i) * 2 * (SCREEN_Z - inset);
      p.setXYZ(i, D.xl - .07 + bulge(z, 4.6), y, z); u.setXY(i, z / SCREEN_Z / 2 + .5, (y - SY0) / len);
    }
    g.computeVertexNormals(); add(battery, 'screen', g, M.screen, false);

    // the push button above the display
    const k = 2 * SCREEN_Z / SW, m = len / SH;
    const pad = (h, e) => Array.from({ length: 40 }, (_, i) => { const t = i / 40 * Math.PI * 2; return [(BTN.h * m - e) * spow(Math.cos(t), .5), h, (BTN.w * k - e) * spow(Math.sin(t), .5)]; });
    button = add(battery, 'button', loft([pad(0, 0), pad(.16, .04), pad(.28, .16), pad(.32, .4)], { capTop: true }).rotateZ(Math.PI / 2), M.button, false);
    button.position.set(D.xl - .06, SY1 - BTN.y * m, 0);
  }

  /* side panels: matte skins with a clipped corner top and bottom */
  const outline = [[-7.2, 1], [-7.2, 79], [-20.6, 79], [-27.7, hc - .7], [-27.7, 6.4], [-22.4, 1]];
  const panelGeo = flip => { // lofted flat, then stood up; the back one is mirrored and turned round
    const poly = roundedPoly(outline.map(([x, y]) => [x * flip, y]), [1.6, 1.6, .9, .9, .9, .9]).getPoints(8);
    if (poly[0].distanceTo(poly.at(-1)) < 1e-6) poly.pop();
    if (!THREE.ShapeUtils.isClockWise(poly)) poly.reverse();
    const mx = -17.2 * flip, at = (h, e) => poly.map(p => [mx + (p.x - mx) * (1 - e / 10.5), h, -(40 + (p.y - 40) * (1 - e / 39))]);
    const g = loft([at(0, 0), at(.12, 0), at(.19, .05), at(.22, .15)]);
    zipLid(g, at(.22, .15)); g.rotateX(Math.PI / 2);
    if (flip < 0) g.rotateY(Math.PI);
    for (let i = 0, p = g.attributes.position, u = g.attributes.uv; i < p.count; i++) u.setXY(i, .5, p.getY(i) / D.H);
    return g;
  };
  add(battery, 'panel-front', panelGeo(1), M.panel).position.z = D.zb;
  add(battery, 'panel-back', panelGeo(-1), M.panel).position.z = -D.zb;
  const logo = add(battery, 'logo', new THREE.PlaneGeometry(63, 10.4), M.logo, false);
  logo.position.set(-17.2, 38.5, -D.zb - .27); logo.rotation.set(0, Math.PI, Math.PI / 2);

  /* pod: opaque base */
  const base = [[0, 1.3], [.12, .8], [.45, .35], [1, .08], [1.8, 0], [15, 0], [30.6, 0], [30.75, .1], [30.95, .1], [31.1, 0], [35.2, 0], [35.5, .12], [35.6, .5], [35.6, 1.3]];
  add(pod, 'base', loft(base.map(([y, i]) => podRing(y, i))), M.base);
  const rec = (y, k) => ring(y, 7.9 - k, 4.7 - k, 2.6, D.px + .3);
  add(pod, 'underside', flat(podRing(0, 1.3), 0, false, [rec(0, 0)]), M.plate);
  const inner = M.plate.clone(); inner.side = THREE.BackSide;
  add(pod, 'recess', loft([rec(0, 0), rec(.25, .35), rec(2.1, .9), rec(2.5, 1.3)], { capTop: true }), inner, false);
  const hole = add(pod, 'inlet', new THREE.CircleGeometry(1.35, 32), M.dark, false);
  hole.rotation.x = Math.PI / 2; hole.position.set(D.px - 3.1, 2.44, 0);
  add(pod, 'contact', loft([[1.5, .4], [1.65, .1], [2.5, 0]].map(([y, i]) => ring(y, 1.9 - i, 1.8 - i, 5, D.px + 2.1)), { capBottom: true }), M.plate, false);
  const front = add(pod, 'pod-logo', podPatch(1, 0, 1, 1), M.podLogo, false);
  const text = (side, w, y0, y1) => { // rotate the UVs so the print reads bottom to top
    const g = podPatch(w, y0, y1, side), u = g.attributes.uv;
    for (let i = 0; i < u.count; i++) u.setXY(i, u.getY(i), 1 - u.getX(i));
    return g;
  };
  front.geometry = text(1, 5.4, 6, 30.2);
  add(pod, 'pod-print', text(-1, 5.4, 7, 28.6), M.podBack, false);

  /* pod: internals seen through the clear wall */
  add(pod, 'floor', loft([podRing(35.6, 1.1), podRing(36.1, 1.2), podRing(36.3, 1.6)], { capTop: true }), M.floor);
  const lip = add(pod, 'floor-ring', new THREE.TorusGeometry(10.4, .45, 10, 72), M.floor); lip.rotation.x = Math.PI / 2; lip.position.set(D.px, 36.35, 0);
  add(pod, 'core', loft([[36.3, 6.9], [70.1, 6.9]].map(([y, r]) => ring(y, r, r, 2, D.px, 72))), M.core);
  add(pod, 'core-collar', loft([[36.3, 7.9], [37.6, 7.9], [38.4, 7.6], [38.9, 6.95]].map(([y, r]) => ring(y, r, r, 2, D.px, 72))), M.collar);
  const bandRings = [podRing(70.1, 3), podRing(70.1, 1.3), podRing(70.3, 1.05)];
  for (let y = 71.4; y < 78; y += 1.45) bandRings.push(podRing(y, 1.05), podRing(y + .1, 1.11), podRing(y + .35, 1.11), podRing(y + .45, 1.05));
  bandRings.push(podRing(79, 1.05), podRing(79.2, 1.2));
  add(pod, 'band', loft(bandRings, { capBottom: true }), M.band);
  add(pod, 'rim-gap', loft([podRing(79.2, 1.2), podRing(80.2, 2.2), podRing(80.85, 2.4)]), M.gap);
  add(pod, 'disc', flat(podRing(80.9, 2.4), 80.9, true), M.disc);
  for (const s of [1, -1]) {
    const v = add(pod, 'vent', new THREE.PlaneGeometry(3.4, .75), M.dark, false);
    v.rotation.x = -Math.PI / 2; v.position.set(D.px + s * 1.2, 80.96, s * 4.9);
  }

  /* pod: airway, then one continuous clear moulding from the tank wall up through the mouthpiece */
  const mr = (y, a, b, n = 3.6) => ring(y, a, b, n);
  add(pod, 'airway', loft([mr(80.95, 3.6, 2.9), mr(82, 3.3, 2.5), mr(86, 3.4, 2.3), mr(91, 3.8, 2.2), mr(94.5, 4.4, 2.1), mr(96.4, 5.1, 2), mr(97.5, 5.6, 2)]), M.airway);
  add(pod, 'airway-throat', loft([mr(85, 3, 1.7), mr(85.2, 3.1, 1.8)], { capTop: true }), M.dark, false);
  const g = [];
  for (const y of [35.7, 45, 58, 70, 79.4]) g.push(podRing(y));
  for (let i = 0; i <= 8; i++) { const a = (i / 8) * Math.PI / 2; g.push(podRing(80.4 + 1.8 * Math.sin(a), 1.8 * (1 - Math.cos(a)))); }
  g.push(podRing(82.05, 2.2), podRing(81.7, 2.6), podRing(81.55, 3.1));
  g.push(ring(81.55, 12.4, 7.2, 2.7), ring(81.65, 11.9, 6, 2.9), ring(82, 11.4, 5.3, 3.1), ring(82.7, 11, 4.85, 3.3));
  for (const [y, a, b] of [[84, 10.75, 4.55], [88, 10.45, 4.2], [92, 10.2, 3.9], [94, 10, 3.75], [95.2, 9.7, 3.6], [96.2, 9.2, 3.42], [97, 8.5, 3.2], [97.6, 7.6, 2.9], [97.95, 6.7, 2.55], [97.95, 6, 2.2], [97.5, 5.6, 2]]) g.push(mr(y, a, b));
  const mould = loft(g), rows = g.length - 1, cut = g.findIndex(r => r[0][1] > 82.04 && r[0][0] < D.px + D.rx - 2);
  mould.addGroup(0, cut * SEG * 6, 0); mould.addGroup(cut * SEG * 6, (rows - cut) * SEG * 6, 1);
  add(pod, 'clear-moulding', mould, [M.glass, M.mouth], false);

  /* display control */
  const face = Object.assign(document.createElement('canvas'), { width: SW, height: SH }), ink = face.getContext('2d');
  const tex = new THREE.CanvasTexture(face); tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 8;
  M.screen.emissiveMap = tex;
  const state = { on: false, mode: 'NORM', bars: 4, count: 1, value: 0 };
  const screen = {
    state, button,
    set(next = {}) {
      Object.assign(state, next); M.screen.emissiveIntensity = state.on ? 1 : 0;
      drawDisplay(ink, state); tex.needsUpdate = true;
    },
    press(v) { button.position.x = D.xl - .06 + v * .24; }, // 0 up, 1 pushed in
  };
  screen.set();
  return { root, battery, pod, screen, materials: M };
}
