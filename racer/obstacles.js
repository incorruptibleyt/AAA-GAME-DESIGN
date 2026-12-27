// Everything the ship meets on the road. Each kind is modelled once and shared by all its copies.
// Colour rule: orange stripes are solid, red light is about to hurt, green and pink are for you.
import * as THREE from './lib/three.module.min.js';
import { createCapsule, glow, HUE, BEND } from './cell.js';
import { bend, body, slab, box, ring, lathe, prism, paint, flat, fuse } from './shapes.js';
import { pulseOn } from './rules.js';

const clock = { value: 0 }, ORANGE = '#ff7a2e', INK = '#1b1730', PALE = '#ece7f7';
const cyl = (r, h, x, y, z, axis = 'y', n = 14) => { const g = new THREE.CylinderGeometry(r, r, h, n); if (axis === 'x') g.rotateZ(Math.PI / 2); if (axis === 'z') g.rotateX(Math.PI / 2); return g.translate(x, y, z); };
const ball = (r, x, y, z) => new THREE.SphereGeometry(r, 18, 12).translate(x, y, z), side = f => [1, -1].forEach(f);

// Lights that fade along their length: 1 at the source, 0 at the far end (uses uv.y).
function beamMat(color, k = 1, edge = 1.4) {
  return new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Color(color) }, k: { value: k }, t: clock, uBend: BEND },
    vertexShader: 'uniform vec2 uBend; varying vec2 u; varying vec3 n; varying vec3 e; void main(){ u=uv; vec4 p=modelViewMatrix*vec4(position,1.); n=normalize(normalMatrix*normal); e=normalize(-p.xyz); float q=p.z*p.z; p.y-=q*uBend.y; p.x+=q*uBend.x; gl_Position=projectionMatrix*p; }',
    fragmentShader: `varying vec2 u; varying vec3 n; varying vec3 e; uniform vec3 c; uniform float k,t; void main(){ float f=pow(abs(dot(normalize(n),normalize(e))),${edge.toFixed(1)}); gl_FragColor=vec4(c*k*f*pow(u.y,1.5)*(.85+.15*sin(u.y*30.-t*9.)),1.); }`,
  });
}

export function createObstacles() {
  const B = m => bend(m), dark = B(flat('#262038', { roughness: .55, metalness: .4 })), steel = B(flat('#a9b0c4', { metalness: .85, roughness: .3 })), pale = B(flat(PALE, { roughness: .4 })), orange = B(flat(ORANGE, { roughness: .4, emissive: ORANGE, emissiveIntensity: .22 }));
  const hot = B(glow('#ff5a35', 1.5)), amber = [B(glow('#ffb52e', 1.6)), B(glow('#ffb52e', 1.6))], red = B(glow('#ff2f4e', 1.6)), lime = B(glow('#c6ff3d', 1.35)), pink = B(glow(HUE.boost, 1.45)), cyan = B(glow('#5fe0ff', 1.3));

  /* ---- paint ---- */
  const board = B(paint(ORANGE, p => {                    // hazard board: arrows pointing out, a round leap sign in the middle
    for (let i = 0; i < 4; i++) { const u = .02 + i * .1; p.poly(INK, [[u, 0], [u + .05, 0], [u + .13, .5], [u + .05, 1], [u, 1], [u + .08, .5]]); }
    p.band(PALE, 0, .07); p.band(PALE, .93, 1); p.c.fillStyle = INK; p.c.fillRect(400, 0, 224, 1024); p.c.fillStyle = PALE; p.c.beginPath(); p.c.moveTo(512, 190); p.c.lineTo(596, 520); p.c.lineTo(548, 520); p.c.lineTo(548, 830); p.c.lineTo(476, 830); p.c.lineTo(476, 520); p.c.lineTo(428, 520); p.c.fill();
    p.groove([[.39, 0], [.39, 1]], 6); p.rivets(.015, .13, .015, .87, 3); p.age(.2);
  }, { upright: true, shine: .3, rough: .5 }));
  const stripe = B(paint(ORANGE, p => { for (let i = 0; i < 8; i++) { p.c.fillStyle = INK; p.c.beginPath(); const x = i * 128; p.c.moveTo(x, 1024); p.c.lineTo(x + 64, 1024); p.c.lineTo(x + 128, 0); p.c.lineTo(x + 64, 0); p.c.fill(); } p.age(.2); }, { upright: true, shine: .3, rough: .5, size: 256 }));
  const tower = B(paint(PALE, p => {
    p.band(INK, 0, .1); for (let i = 0; i < 8; i++) { const u = i / 8, w = 1 / 8; p.c.fillStyle = i % 2 ? '#cfc8e2' : PALE; p.c.fillRect(u * 1024, 102, 128, 700); p.c.fillStyle = INK; p.c.fillRect(u * 1024 + 40, 200, 48, 330); for (const [c, col] of [[p.c, 'rgba(8,8,26,.55)']]) { c.fillStyle = col; c.fillRect(u * 1024 - 3, 0, 6, 1024); } }
    for (const v of [.1, .56, .78]) p.groove([[0, v], [.5, v]], 6); p.band(ORANGE, .8, .97); for (let i = 0; i < 16; i++) { p.c.fillStyle = INK; p.c.beginPath(); const x = i * 64; p.c.moveTo(x, 993); p.c.lineTo(x + 32, 993); p.c.lineTo(x + 64, 819); p.c.lineTo(x + 32, 819); p.c.fill(); } p.rivets(.01, .6, .49, .6, 24); p.age(.22);
  }, { upright: true, shine: .14, rough: .45 }));
  const saucer = B(paint(PALE, p => { p.band('#8d86a8', 0, .3); p.band(ORANGE, .44, .54); p.band(INK, .54, .57); for (let i = 0; i < 6; i++) p.groove([[i / 12 + .04, .57], [i / 12 + .04, 1]], 5); p.groove([[0, .78], [.5, .78]], 5); p.vents(.2, .62, .1, .12, 4); p.rivets(.02, .82, .48, .82, 16); p.age(.2); }, { upright: true, shine: .12, rough: .35 }));
  const crate = (base, light, label) => B(paint(base, p => {          // corrugated steel with a stripe and a number
    for (let i = 0; i < 32; i++) { const g = p.c.createLinearGradient(i * 32, 0, i * 32 + 32, 0); g.addColorStop(0, 'rgba(0,0,0,.34)'); g.addColorStop(.35, 'rgba(255,255,255,.1)'); g.addColorStop(.7, 'rgba(255,255,255,.05)'); g.addColorStop(1, 'rgba(0,0,0,.34)'); p.c.fillStyle = g; p.c.fillRect(i * 32, 0, 32, 1024); }
    p.band(light, .62, .74); p.band('rgba(0,0,0,.4)', 0, .05); p.band('rgba(0,0,0,.4)', .95, 1); p.text(label, .5, .36, 250, light, false); p.age(.34);
  }, { upright: true, shine: .1, rough: .6, metal: .35, size: 512 }));
  const crates = [crate('#2f5c8f', '#ffcf5a', 'LT 07'), crate('#8f3a5f', '#ffd9e8', 'LT 12'), crate('#2f7a70', '#d6fff3', 'LT 31')];
  const doors = B(paint('#3c4a75', p => { p.c.fillStyle = 'rgba(0,0,0,.55)'; p.c.fillRect(506, 0, 12, 1024); for (const u of [.16, .36]) { p.band('#c9cede', .05, .95, u, u + .018); p.band('#ffcf5a', .52, .57, u - .02, u + .1); } p.band(ORANGE, .8, .98); for (let i = 0; i < 6; i++) p.poly(INK, [[i * .09, .98], [i * .09 + .045, .98], [i * .09 + .09, .8], [i * .09 + .045, .8]]); p.text('LONG LOAD', .5, .2, 120, '#ffffff', false); p.age(.25); }, { upright: true, shine: .28, rough: .55 }));
  const sign = B(paint('#2a0b2c', p => { p.c.save(); p.c.scale(1 / 6.6, 1); p.text('BOOST', .5 * 6.6, .54, 620, '#ffffff', false); p.c.restore(); for (let i = 0; i < 3; i++) p.poly('#ff5f98', [[.03 + i * .075, .2], [.06 + i * .075, .2], [.11 + i * .075, .5], [.06 + i * .075, .8], [.03 + i * .075, .8], [.08 + i * .075, .5]]); p.band('#ff3d7f', 0, .07); p.band('#ff3d7f', .93, 1); }, { upright: true, shine: 1.25, rough: .5 }));

  /* ---- shapes, built the first time they are needed ---- */
  const kit = design => { let list; return () => { if (!list) { const parts = new Map(); design((m, g) => { if (!parts.has(m)) parts.set(m, []); parts.get(m).push(g); }); list = [...parts].map(([m, g]) => [fuse(g), m]); } const G = new THREE.Group(); for (const [g, m] of list) { const o = new THREE.Mesh(g, m); o.castShadow = !m.isMeshBasicMaterial && !m.transparent; G.add(o); } return G; }; };
  const extra = (G, g, m, x = 0, y = 0, z = 0) => { const o = new THREE.Mesh(g, m); o.position.set(x, y, z); G.add(o); return o; };

  const low = kit(add => {
    side(s => { add(dark, slab([[-.62, 0], [.62, 0], [.5, .16], [.2, .3], [.13, 1.02], [-.13, 1.02], [-.2, .3], [-.5, .16]], .3, .04).rotateY(Math.PI / 2).translate(s * 1.2, 0, 0)); add(orange, box(.34, .1, .32, s * 1.2, .62, 0)); add(steel, cyl(.05, .4, s * 1.2, .34, 0, 'x', 8)); add(dark, cyl(.13, .08, s * 1.2, 1.05, 0)); });
    add(board, box(2.2, .56, .14, 0, .68, .04)); add(dark, box(2.5, .09, .24, 0, 1, 0)); add(dark, box(2.5, .09, .24, 0, .36, 0)); add(hot, box(2.14, .035, .05, 0, 1.06, .08)); add(hot, box(2.14, .03, .05, 0, .3, .12)); add(steel, box(2.2, .5, .04, 0, .68, -.08));
    add(amber[0], ball(.115, 1.2, 1.14, 0)); add(amber[1], ball(.115, -1.2, 1.14, 0));
  });
  const tall = kit(add => {
    add(dark, prism(1.22, 1.42, .34, 8, 0, .17, 0, .39)); add(hot, prism(1.13, 1.13, .06, 8, 0, .37, 0, .39)); add(dark, prism(1.02, 1.12, .3, 8, 0, .54, 0, .39)); add(tower, prism(.74, 1, 2.5, 8, 0, 1.9, 0, .39));
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; add(dark, slab([[0, 0], [.5, 0], [.42, .5], [.1, 1.3], [0, 1.4]], .14, .03).translate(.86, .36, 0).rotateY(-a)); add(orange, box(.05, .5, .16, 1.33, .62, 0, 0, 0, .16).rotateY(-a)); }
    add(dark, prism(.92, .8, .2, 8, 0, 3.24, 0, .39)); add(steel, prism(.86, .86, .06, 8, 0, 3.37, 0, .39)); for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2; add(dark, box(.1, .66, .1, Math.cos(a) * .62, 3.72, Math.sin(a) * .62)); }
    add(hot, prism(.36, .36, .6, 12, 0, 3.7, 0)); add(steel, ring(.42, .035, 0, 0, 0).rotateX(Math.PI / 2).translate(0, 3.7, 0)); add(dark, prism(.24, .9, .34, 8, 0, 4.2, 0, .39)); add(steel, cyl(.03, .7, 0, 4.7, 0)); add(red, ball(.08, 0, 5.08, 0));
  });
  const halo = fuse([0, 1, 2].map(i => new THREE.TorusGeometry(1.16, .045, 6, 16, 1.25).rotateX(Math.PI / 2).rotateY(i * Math.PI * 2 / 3)));
  const drone = kit(add => {
    add(saucer, new THREE.LatheGeometry([[0, -.4], [.32, -.38], [.66, -.2], [.94, -.02], [.96, .04], [.74, .2], [.46, .32], [.26, .44], [0, .47]].map(p => new THREE.Vector2(...p)), 36)); add(dark, ring(.95, .06, 0, 0, 0, 40).rotateX(Math.PI / 2).translate(0, .01, 0));
    side(s => { add(dark, slab([[-.1, -.09], [.62, -.05], [.62, .05], [-.1, .1]], .26, .03).scale(s, 1, 1).translate(s * .8, .06, 0)); add(orange, ring(.43, .085, 0, 0, 0).rotateX(Math.PI / 2).translate(s * 1.4, .1, 0)); add(hot, ring(.43, .025, 0, 0, 0).rotateX(Math.PI / 2).translate(s * 1.4, .01, 0)); add(dark, cyl(.09, .2, s * 1.4, .1, 0)); add(dark, box(.84, .03, .06, s * 1.4, .04, 0)); add(steel, slab([[-.3, 0], [.12, 0], [.26, .42], [.1, .42]], .05, .015).rotateY(Math.PI / 2).translate(s * .42, .3, -.35)); });
    add(steel, cyl(.018, .5, 0, .68, -.2)); add(red, ball(.05, 0, .94, -.2)); for (let i = 0; i < 3; i++) add(steel, prism(.09, .02, .3, 6, 0, -.5, 0).translate(0, 0, .3).rotateY(i * 2.09));
  });
  const eye = kit(add => { add(dark, lathe([[0, -.1], [.4, -.1], [.42, .02], [.36, .1], [.3, .1], [.28, 0]], 0, 0, 0)); add(red, new THREE.CircleGeometry(.17, 20).translate(0, 0, .06)); add(hot, ring(.25, .025, 0, 0, .05)); add(steel, ring(.37, .03, 0, 0, .09)); });
  const blades = fuse([0, 1, 2].map(i => box(.76, .012, .07, 0, 0, 0, .3).rotateY(i * Math.PI / 3))), cone = new THREE.CylinderGeometry(.16, 1.15, 1.25, 26, 1, true).translate(0, -.95, 0), spot = new THREE.RingGeometry(.98, 1.14, 34).rotateX(-Math.PI / 2), cm = beamMat('#ff5a3c', .75);

  const gate = kit(add => {
    side(s => {
      add(dark, slab([[-.55, 0], [.55, 0], [.42, 1.2], [.3, 5], [-.3, 5], [-.42, 1.2]], .7, .06).rotateY(Math.PI / 2).translate(s * 5.35, -.1, 0)); add(stripe, box(.74, .5, 1, s * 5.35, .45, 0)); add(pink, box(.05, 3.7, .12, s * 4.97, 2.6, .28)); add(pink, box(.05, 3.7, .12, s * 4.97, 2.6, -.28));
      for (const y of [1, 2.35, 3.7]) { add(steel, prism(.2, .3, .28, 10, 0, 0, 0).rotateZ(s * Math.PI / 2).translate(s * 4.96, y, 0)); add(pink, ball(.13, s * 4.78, y, 0)); }
    });
    add(dark, slab([[-5.9, -.3], [5.9, -.3], [5.5, .42], [3.2, .62], [-3.2, .62], [-5.5, .42]], .8, .06).translate(0, 4.95, 0)); add(sign, box(5.4, .82, .1, 0, 5.12, .42)); add(pink, box(9.6, .05, .12, 0, 4.62, .28));
  });
  const words = (() => { const c = Object.assign(document.createElement('canvas'), { width: 1024, height: 470 }), x = c.getContext('2d'); x.font = 'italic 800 230px Oxanium, "Segoe UI", sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillStyle = '#fff'; x.fillText('BOOST', 512, 245); return new THREE.CanvasTexture(c); })();
  const pane = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, side: THREE.DoubleSide, uniforms: { t: clock, uBend: BEND, map: { value: words }, c: { value: new THREE.Color(HUE.boost) } },
    vertexShader: 'uniform vec2 uBend; varying vec2 u; void main(){ u=uv; vec4 p=modelViewMatrix*vec4(position,1.); float q=p.z*p.z; p.y-=q*uBend.y; p.x+=q*uBend.x; gl_Position=projectionMatrix*p; }',
    fragmentShader: `varying vec2 u; uniform float t; uniform vec3 c; uniform sampler2D map;
    float hex(vec2 p){ p=abs(p); return max(dot(p,vec2(.5,.8660254)),p.x); }
    void main(){ vec2 p=u*vec2(9.6,4.4)*1.55, r=vec2(1.,1.7320508), h=r*.5, a=mod(p,r)-h, b=mod(p-h,r)-h, g=dot(a,a)<dot(b,b)?a:b, id=p-g; float e=smoothstep(.40,.48,hex(g)), n=fract(sin(dot(id,vec2(12.9,78.2)))*43758.5);
      float wave=smoothstep(.16,0.,abs(fract(t*.45)*1.5-.25-u.x)), rim=1.-smoothstep(0.,.09,min(min(u.x,1.-u.x)*2.2,min(u.y,1.-u.y))), w=texture2D(map,u).r, tw=.5+.5*sin(t*2.+n*6.3);
      vec3 col=c*(.42+e*.9+rim*1.5+wave*.7+tw*.18)+vec3(1.,.75,.87)*(e*.25+wave*e*.8)+w*vec3(1.5); gl_FragColor=vec4(col,clamp(.2+e*.4+rim*.5+wave*.18+tw*.06+w,0.,.96)); }`,
  }), paneGeo = new THREE.PlaneGeometry(9.6, 4.4);

  const posts = kit(add => side(s => {
    add(dark, prism(.34, .46, .3, 8, s * 1.42, .15, 0)); add(stripe, box(.44, .3, .5, s * 1.42, .46, 0)); add(pale, slab([[-.2, 0], [.2, 0], [.16, 2.3], [-.16, 2.3]], .36, .05).translate(s * 1.46, .6, 0)); add(dark, box(.1, 2.1, .26, s * 1.27, 1.65, 0));
    for (const y of [.85, 1.55, 2.25]) { add(steel, prism(.08, .17, .16, 12, 0, 0, 0).rotateZ(s * Math.PI / 2).translate(s * 1.17, y, 0)); add(dark, ring(.15, .035, 0, 0, 0).rotateY(Math.PI / 2).translate(s * 1.22, y, 0)); } add(dark, prism(.16, .26, .16, 8, s * 1.42, 2.98, 0));
  }));
  const rays = fuse([.85, 1.55, 2.25].map(y => cyl(.045, 2.3, 0, y, 0, 'x', 8))), auras = fuse([.85, 1.55, 2.25].map(y => { const g = cyl(.21, 2.3, 0, y, 0, 'x', 14), u = g.attributes.uv; for (let i = 0; i < u.count; i++) u.setY(i, 1); return g; })), rayMat = B(glow('#ff8a94', 1.5)), auraMat = beamMat('#ff1f45', 1.1, 2.2), lampGeo = fuse([ball(.17, 1.42, 3.16, 0), ball(.17, -1.42, 3.16, 0), box(2.3, .035, .1, 0, .03, .32), box(2.3, .035, .1, 0, .03, -.32)]);

  const hauler = kit(add => {
    add(dark, slab([[-1.2, 0], [1.2, 0], [1.3, .16], [1.3, .42], [-1.3, .42], [-1.3, .16]], 25.6, .05).translate(0, .42, -12.9));
    for (let i = 0; i < 3; i++) { const z = -4.3 - i * 7.6; add(crates[i], box(2.5, 2.5, 7.1, 0, 2.12, z)); for (const e of [-3.5, 3.5]) { side(s => add(dark, box(.14, 2.6, .16, s * 1.24, 2.12, z + e))); add(dark, box(2.6, .14, .16, 0, 3.38, z + e)); } side(s => { add(hot, box(.05, .07, 6.6, s * 1.31, .72, z)); add(steel, box(.05, .08, 7, s * 1.27, 3.36, z)); }); }
    add(doors, box(2.44, 2.44, .1, 0, 2.12, -.62)); add(dark, slab([[-1.36, -.2], [1.36, -.2], [1.36, .16], [1.2, .26], [-1.2, .26], [-1.36, .16]], .5, .05).translate(0, .62, -.36)); add(stripe, box(2.5, .24, .06, 0, .64, -.08));
    side(s => { add(red, box(.34, .13, .06, s * 1, .92, -.12)); add(amber[s > 0 ? 0 : 1], box(.16, .13, .06, s * .7, .92, -.12)); add(red, box(.1, .5, .05, s * 1.24, 2.9, -.55)); for (const z of [-3, -10.5, -18, -24]) add(cyan, box(.5, .05, 1.7, s * .8, .38, z)); });
    add(crates[0], body([[-25.9, .7, .45, 1.1, 3, 1], [-25.6, 1.1, .8, 1.4, 3.4, 1], [-24.6, 1.22, 1.15, 1.85, 3.6, 1], [-23.2, 1.22, 1.15, 1.9, 3.8, 1]], { seg: 24, rings: 10 }));
  });
  const arrows = (() => { const c = Object.assign(document.createElement('canvas'), { width: 128, height: 256 }), x = c.getContext('2d'); for (const y of [0, 128]) { const g = x.createLinearGradient(0, y, 0, y + 110); g.addColorStop(0, '#fff'); g.addColorStop(1, 'rgba(255,255,255,.3)'); x.fillStyle = g; x.beginPath(); x.moveTo(64, y + 8); x.lineTo(118, y + 62); x.lineTo(118, y + 104); x.lineTo(64, y + 50); x.lineTo(10, y + 104); x.lineTo(10, y + 62); x.fill(); } const t = new THREE.CanvasTexture(c); t.wrapT = THREE.RepeatWrapping; return t; })(), arrowMat = B(new THREE.MeshBasicMaterial({ map: arrows, color: '#d4ff5c', transparent: true, depthWrite: false, toneMapped: false }));
  const pad = kit(add => {
    add(dark, slab([[-2.6, 0], [2.6, 0], [2.6, .5], [2.35, .56], [-2.6, .12]].map(([a, b]) => [a, b]), 2.9, .04).rotateY(Math.PI / 2).translate(0, 0, .4)); side(s => { add(steel, slab([[-2.6, 0], [2.6, 0], [2.6, .66], [2.3, .72], [-2.6, .2]], .12, .03).rotateY(Math.PI / 2).translate(s * 1.46, 0, .4)); add(lime, box(.06, .05, 5, s * 1.46, .5, .4, .093)); add(dark, slab([[-.5, 0], [.4, 0], [.9, 1.5], [.62, 1.6]], .13, .035).rotateY(Math.PI / 2).translate(s * 1.52, .5, -1.6)); add(lime, box(.05, 1.55, .06, s * 1.44, 1.28, -1.98, -.42)); });
  });
  const ramp = new THREE.PlaneGeometry(2.5, 4.9).rotateX(-Math.PI / 2), hover = new THREE.PlaneGeometry(1.7, 1.9);
  const ends = B(flat('#dfe3ee', { metalness: .7, roughness: .3 }));

  return {
    // called once a frame for things that every copy shares
    tick(t) { clock.value = t; const on = Math.sin(t * 9) > 0; amber[0].color.set('#ffb52e').multiplyScalar(on ? 1.8 : .25); amber[1].color.set('#ffb52e').multiplyScalar(on ? .25 : 1.8); arrows.offset.y = -(t * 1.5) % 1; },
    materials: [dark, steel, pale, orange, board, stripe, tower, saucer, doors, sign, ends, ...crates],
    low: () => low(),
    tall() { const G = tall(), h = extra(G, halo, hot, 0, 2.45, 0); G.userData.tick = (it, run, t) => { h.rotation.y = t * 2.2; h.position.y = 2.45 + Math.sin(t * 2 + it.at) * .5; }; return G; },
    drone() {
      const G = new THREE.Group(), hull = drone(), look = eye(); hull.position.y = look.position.y = 1.55; look.position.z = .84; G.add(hull, look); const rot = [1, -1].map(s => extra(G, blades, dark, s * 1.4, 1.68, 0)), c = extra(G, cone, cm, 0, 1.55, 0), s = extra(G, spot, hot, 0, .05, 0); s.material = B(new THREE.MeshBasicMaterial({ color: '#ff5a3c', transparent: true, opacity: .7, depthWrite: false, toneMapped: false }));
      G.userData.tick = (it, run, t) => { const bob = Math.sin(t * 5 + it.phase) * .09, tilt = -Math.cos(run.time * 1.7 + it.phase) * .24; for (const o of [hull, look]) { o.position.y = 1.55 + bob; o.rotation.z = tilt; } look.rotation.y = Math.atan2(run.x - it.x, Math.max(4, it.at - run.dist)); rot.forEach((r, i) => { r.rotation.y = t * (i ? -38 : 38); r.position.y = 1.66 + bob + (i ? -1 : 1) * Math.sin(tilt) * 1.4; }); c.position.y = 1.55 + bob; s.scale.setScalar(1 + .08 * Math.sin(t * 8)); }; return G;
    },
    glass() { const G = gate(); extra(G, paneGeo, pane, 0, 2.35, 0); return G; },
    // three beams between two posts; the lamps and the strip on the road warn just before they light
    pulse() {
      const G = posts(), lamp = extra(G, lampGeo, B(glow('#ffffff', 1))), beams = new THREE.Group(); G.add(beams); extra(beams, rays, rayMat); const a = extra(beams, auras, auraMat);
      G.userData.tick = (it, run, t) => { const on = pulseOn(it, run.time), soon = !on && pulseOn(it, run.time + .3); beams.visible = on; a.scale.z = .85 + .3 * Math.random(); lamp.material.color.set(on ? '#ff2f4e' : soon ? '#ffc23d' : '#35ffb0').multiplyScalar(1.4); }; return G;
    },
    freight() { const G = hauler(); G.userData.tick = (it, run, t) => { G.position.y = Math.sin(t * 1.7) * .05; }; return G; },
    pad() { const G = pad(), r = extra(G, ramp, arrowMat, 0, .44, .4), h = extra(G, hover, arrowMat, 0, 2.3, -2); r.rotation.x = .087; G.userData.tick = (it, run, t) => { h.position.y = 2.25 + Math.sin(t * 4) * .15; }; return G; },
    capsule() {
      const G = new THREE.Group(), c = createCapsule(HUE.shield, ends), h = B(glow(HUE.shield, 1.4)); c.group.traverse(o => { if (o.material && !o.material.isShaderMaterial) B(o.material); }); c.group.scale.setScalar(1.05); c.group.position.y = 1.35; G.add(c.group);
      const o = extra(G, fuse([ring(1.45, .055, 0, 0, 0, 44), ring(1.28, .018, 0, 0, 0, 44), ...[0, 1, 2, 3].map(i => box(.09, .34, .12, 0, 1.45, 0).rotateZ(i * Math.PI / 2 + .785))]), h, 0, 1.35, 0), f = extra(G, spot, h, 0, .05, 0);
      G.userData = { dress(it) { c.tint(HUE[it.power]); h.color.set(HUE[it.power]).multiplyScalar(1.4); }, tick(it, run, t) { c.group.rotation.set(.35, t * 1.6, .25); c.spin.rotation.x = t * 5; o.rotation.z = t * .9; o.scale.setScalar(1 + .06 * Math.sin(t * 6)); f.scale.setScalar(1.15 + .1 * Math.sin(t * 6)); } }; return G;
    },
  };
}
